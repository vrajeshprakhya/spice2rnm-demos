`timescale 1fs/1fs
// cpump: real-number model of a charge pump on node dra.
//
// The circuit (pll_analog.cir, .subckt cpump pupb pdn dra dd) is two
// switched transistors on node dra: a PMOS to the supply, on when pupb = 0,
// and an NMOS to ground, on when pdn = 1. ngspice measured the DC current
// into dra at 12 node voltages from 0 to 3.3 V with each transistor on
// alone (see NOTE 1). With both on, the currents add; with both off, the
// pump drives nothing (see NOTE 3).
//
// The pump's current depends on dra, and dra depends on the pump's current.
// The model settles this in one step: it reads the rest of the node
// (lpfilt) as a line, finds the segment of its curve where the two currents
// balance, and drives that segment's line (see NOTE 2).
//
// Not modelled: switching transients (charge injection, clock feedthrough,
// the transistors' own capacitance) and supply dependence (the curves were
// measured at 3.3 V only).
module cpump (
  input  logic                pupb,  // 0: PMOS on, current pushed into dra
  input  logic                pdn,   // 1: NMOS on, current pulled out of dra
  inout  s2r_nets_pkg::s2r_ee dra,   // V, A, ohm: the node shared with lpfilt
  input  s2r_nets_pkg::s2r_v  dd_v   // V, supply pin of the subcircuit; not read (see NOTE 4)
);
  import s2r_nets_pkg::*;
  import s2r_ee_pkg::*;
  import s2r_pwl_pkg::*;

  // Switch settings, numbered {pupb, pdn}
  localparam int ST_PUSH = 0;  // pupb = 0, pdn = 0: PMOS on
  localparam int ST_BOTH = 1;  // pupb = 0, pdn = 1: both on
  localparam int ST_IDLE = 2;  // pupb = 1, pdn = 0: both off
  localparam int ST_PULL = 3;  // pupb = 1, pdn = 1: NMOS on

  // Measured current into dra (A) at V = n * V_STEP, n = 0 .. N_V-1 (see NOTE 1)
  localparam int  N_V    = 12;
  localparam real V_STEP = 0.3;   // V, spacing of the measured points
  real I_PUSH [0:N_V-1] = '{9.175150460e-03, 8.973917270e-03, 8.754516570e-03, 8.506020660e-03,
                            8.207351700e-03, 7.813231610e-03, 7.239005140e-03, 6.416818320e-03,
                            5.313512030e-03, 3.899200870e-03, 2.140666770e-03, -3.960506540e-09};  // PMOS on
  real I_PULL [0:N_V-1] = '{4.988388300e-10, -1.368602440e-03, -2.436154110e-03, -3.241435660e-03,
                            -3.817052900e-03, -4.195177500e-03, -4.441138640e-03, -4.618383360e-03,
                            -4.758362340e-03, -4.876723910e-03, -4.981620670e-03, -5.077638980e-03};  // NMOS on

  // What this block drives on dra
  s2r_ee_t dra_drv = '{V: 0.0, I: 0.0, R: R_OPEN};
  assign dra = dra_drv;

  // Working state (module scope: xezim runs block-local variables on a slow path)
  real curve [0:N_V-1] = '{default: 0.0};  // A, the pump's curve for the present switch setting
  int  state = ST_IDLE;   // present switch setting
  int  new_state;         // switch setting read from pupb and pdn
  int  k;                 // segment of the curve where pump and lpfilt balance
  int  k_drv = S2R_PWL_NONE;  // segment of the line being driven
  s2r_ee_t rest;          // V, A, ohm: the rest of dra (lpfilt), without the pump
  bit  pub_flush = 1'b0;

  // Switches: set the curve, then the state, which wakes the drive block (see NOTE 2)
  always @(pupb or pdn) begin : switches
    new_state = $isunknown({pupb, pdn}) ? ST_IDLE : int'({pupb, pdn});
    if (new_state != state) begin
      foreach (curve[n])
        case (new_state)
          ST_PUSH: curve[n] = I_PUSH[n];
          ST_PULL: curve[n] = I_PULL[n];
          ST_BOTH: curve[n] = I_PUSH[n] + I_PULL[n];
          default: curve[n] = 0.0;             // ST_IDLE: both off (see NOTE 3)
        endcase
      k_drv = S2R_PWL_NONE;                    // the old line belongs to the old curve
      state = new_state;
    end
  end

  // Drive: find where the curve balances the rest of dra and drive that segment's line
  always @(state or dra.V or dra.R or dra.I) begin : drive
    pub_flush <= ~pub_flush;  // xezim: the drive reaches the net in this time step

    // 1. The rest of dra, and the segment where the pump's current balances it
    rest = s2r_ee_rest(dra, dra_drv);
    k = s2r_pwl_crossing(curve, V_STEP, rest);

    // 2. Drive that segment's line, if it is not the one already driven
    if (k != k_drv) begin
      dra_drv = s2r_pwl_drive(curve, V_STEP, k);
      k_drv = k;
    end
  end

  // Range report, once (see NOTE 5)
  bit warned_range = 1'b0;
  always @(dra.V) begin : checks
    if (!warned_range && state != ST_IDLE && (dra.V < 0.0 || dra.V > (N_V - 1) * V_STEP)) begin
      warned_range = 1'b1;
      $warning("%m: dra settles outside the measured 0..3.3 V; the pump current is held at the curve's end value. Reported once.");
    end
  end

endmodule : cpump

// NOTES
//
// NOTE 1. Measurement. ngspice held dra at 0, 0.3, ... 3.3 V with a voltage
//         source and recorded the current into dra, at a 3.3 V supply, with
//         the PMOS on alone (I_PUSH) and with the NMOS on alone (I_PULL).
//         Positive current flows into dra. The PMOS curve runs from 9.18 mA
//         at 0 V to 0 at 3.3 V; the NMOS curve from 0 at 0 V to -5.08 mA at
//         3.3 V. Neither curve rises with voltage, which s2r_pwl_crossing
//         needs (s2r_pwl_pkg NOTE 2).
//
//         With both transistors on, ngspice measured I_PUSH + I_PULL to
//         within 3.96 nA at every point (the leakage, which each single curve
//         contains), inside the check's tolerance of 184 uA (2% of the
//         9.175 mA full scale), so ST_BOTH uses I_PUSH + I_PULL.
//
// NOTE 2. One step. s2r_ee_rest takes the pump's own drive out of the
//         resolved dra and leaves lpfilt: a voltage behind a resistance.
//         s2r_pwl_crossing finds the segment of the pump's curve where pump
//         current and lpfilt current are equal, and s2r_pwl_drive gives that
//         segment's line as a voltage behind a resistance. The resolver then
//         computes the balance point.
//
//         Example, PMOS on with lpfilt at 1.8495 V behind 300 ohm: at 2.7 V
//         the pump pushes 3.899 mA and lpfilt takes 2.835 mA; at 3.0 V the
//         pump pushes 2.141 mA and lpfilt takes 3.835 mA. The balance is in
//         segment 9 (2.7 to 3.0 V), whose line is 3.365 V behind 171 ohm, and
//         dra resolves to 2.816 V with 3.221 mA flowing.
//
//         Driving the new line wakes the drive block once more; it finds the
//         same segment and drives nothing new. Whenever lpfilt's drive moves,
//         the block finds the segment again.
//
//         The switches block fills the curve before it changes state, so the
//         drive block, which wakes on state, always reads the new curve. It
//         also sets k_drv to S2R_PWL_NONE (s2r_pwl_pkg NOTE 3), so the drive
//         block drives the new curve's line even when the balance stays in
//         the same segment.
//
// NOTE 3. Both off. ngspice measured the leakage with both transistors off at
//         499 pA at 0 V to -3.96 nA at 3.3 V (about -1.96 nA at 1.85 V, the
//         node's operating voltage).
//
//         The node sees 15.5 nF (lpfilt's capacitors to ground); the worst
//         leakage over the measured range, 0..3.3 V (no operating band was
//         recorded), 3.96 nA, would move it by one hold tolerance, 0.33 mV
//         (the hold tolerance for the deck's supply span), in t = C x
//         tolerance / |I| = 1.29 ms. That is longer than the longest
//         simulation the checks run (1 ms, --leak-sim-limit), so the model
//         leaves it out: the curve is all zeros, and s2r_pwl_drive gives a
//         segment that is flat at zero as an open driver ({0, 0, R_OPEN}). A
//         run longer than 1.29 ms should store it (--leak-sim-limit above
//         that).
//
// NOTE 4. dd_v is the subcircuit's supply pin, kept so the model has the same
//         pins as .subckt cpump. The curves were measured at one supply
//         voltage, so the model does not read it.
//
// NOTE 5. Outside 0..3.3 V the current is held at the end value and a warning
//         is reported once: extending the curve past the measurement would be
//         a guess.
//
//         The warning reads the node voltage dra.V, not the segment number.
//         At time zero the drive block can wake once on the node's initial
//         value before its own new drive has reached the net; the rest of the
//         node it computes then lies just outside the range for that one
//         wake, and the segment number touches an end for zero time. Reading
//         dra.V reports only a node that is really outside the measured
//         range.
//
// NOTE 6. A second block on dra whose drive also depends on dra (another
//         pump, say) would see this pump as part of its rest of the node, and
//         the two would take turns. The deck has one such block on dra.
