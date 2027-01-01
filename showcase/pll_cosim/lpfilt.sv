`timescale 1fs/1fs
// lpfilt: real-number model of a passive RC network.
//
// The circuit (.subckt lpfilt dra vout) is a passive RC network: R1 from
// dra to int1, R2 from int1 to c1, R3 from int1 to vout, C1 from c1 to
// ground, C2 from int1 to ground, C3 from vout to ground. The model uses
// the netlist's element values directly.
//
// On dra the block drives what it is, seen from that node: the voltage on
// int1 behind R1. It reads the rest of dra back as a voltage behind a
// resistance, and s2r_rc_pkg solves the network exactly between events,
// with no time step (see NOTE 1).
//
// It publishes vout and its drive on dra whenever dra changes and every
// T_REFRESH, so readers follow the network as it settles (see NOTE 2).
//
// Not modelled: nothing; the network is linear and is solved exactly. The
// only approximation is that published values are held between refreshes.
module lpfilt #(
  parameter real VINIT     = 1.8495,  // V, every capacitor's voltage at time zero
  parameter real T_REFRESH = 10.0e-9  // s, interval between refreshes: half the fastest time constant (see NOTE 2)
) (
  inout  s2r_nets_pkg::s2r_ee   dra,  // V, A, ohm: the electrical node dra
  output wreal   vout_v  // V, the voltage on vout, driven
);
  import s2r_nets_pkg::*;
  import s2r_ee_pkg::*;
  import s2r_rc_pkg::*;

  // The netlist's elements
  localparam real R1 = 300.0;    // ohm, dra to int1
  localparam real R2 = 200.0;    // ohm, int1 to c1
  localparam real R3 = 50.0;     // ohm, int1 to vout
  localparam real C1 = 10.0e-9;  // F, c1 to ground
  localparam real C2 = 5.0e-9;   // F, int1 to ground
  localparam real C3 = 0.5e-9;   // F, vout to ground

  // The network behind R1, as s2r_rc_pkg reads it. Nodes: 0 = int1, 1 = c1, 2 = vout
  localparam int INT1 = 0, VOUT = 2;
  real CAP    [0:2] = '{C2, C1, C3};  // F, capacitance from each node to ground
  real R_OHM  [0:1] = '{R2, R3};      // ohm, the resistors inside the network
  int  R_FROM [0:1] = '{INT1, INT1};  // R2 and R3 both start at int1
  int  R_TO   [0:1] = '{1, VOUT};     // R2 ends at c1, R3 at vout

  // What this block drives and publishes
  s2r_ee_t dra_drv = '{V: VINIT, I: 0.0, R: R1};
  assign dra = dra_drv;
  real vout_pub = VINIT;
  assign vout_v = vout_pub;

  // Network state (module scope: xezim runs block-local variables on a slow path)
  real     v [0:2] = '{VINIT, VINIT, VINIT};    // V, node voltages at t_last
  real     t_last = 0.0;                        // s, time of v
  real     rate [0:2];                          // 1/s, mode rates for the present source
  real     shape [][];                          // the modes, one per column (s2r_rc_modes sizes it)
  s2r_ee_t src = '{V: 0.0, I: 0.0, R: R_OPEN};  // the rest of dra seen at int1, through R1
  s2r_ee_t src_new;
  bit      built = 1'b0;                        // the modes have been built once

  // Refresh clock
  bit  tick = 1'b0;       // toggles every T_REFRESH
  bit  pub_flush = 1'b0;

  always #(T_REFRESH * 1.0e15) tick = ~tick;  // 1 fs time unit

  always @(dra.V or dra.R or dra.I or tick) begin : step
    pub_flush <= ~pub_flush;  // xezim: the drive reaches the net in this time step

    // 1. Bring the network to now, with the source held since the last event
    if (built && $realtime * 1.0e-15 > t_last)  // a wake in the same time step has nothing to advance
      s2r_rc_advance(CAP, rate, shape, src, INT1, $realtime * 1.0e-15 - t_last, v);
    t_last = $realtime * 1.0e-15;

    // 2. The rest of dra, seen at int1 through R1; new modes when its resistance changes
    src_new = s2r_ee_series(s2r_ee_rest(dra, dra_drv), R1);
    if (!built || src_new.R != src.R) s2r_rc_modes(CAP, R_OHM, R_FROM, R_TO, src_new, INT1, rate, shape);
    src = src_new;
    built = 1'b1;

    // 3. Publish int1 (as the drive on dra) and vout
    dra_drv = '{V: v[INT1], I: 0.0, R: R1};
    vout_pub = v[VOUT];
  end

endmodule : lpfilt

// NOTES
//
// NOTE 1. The rest of dra. The node dra has no capacitor on it: its voltage
//         is set at each instant by the other drivers on dra and this
//         block's drive. s2r_ee_rest takes this block's own drive out of
//         the resolved node, leaving the rest: a voltage behind a
//         resistance, a current source, or open. s2r_ee_series adds R1
//         (300 ohm), so the network sees the rest of dra through it at
//         int1. An ideal source on dra is seen as its voltage behind R1.
//
//         s2r_rc_modes builds the network's modes for that resistance
//         (s2r_rc_pkg NOTE 1), and s2r_rc_advance moves the node voltages
//         from one event to the next exactly (NOTE 2 there). The modes are
//         rebuilt only when that resistance changes; a driver whose lines
//         come from a measured table repeats its resistances bit for bit,
//         so the comparison is exact.
//
//         With dra open the network has no path to ground: one mode has
//         rate 0 and the capacitors share their charge without losing it,
//         as the circuit does.
//
// NOTE 2. Refreshing. The network keeps settling after its input stops: its
//         slowest time constant is 6.11 us, and it moves with no event on
//         dra. So the block also wakes every T_REFRESH and publishes again.
//
//         The interval comes from the network. Its time constants are
//         22.6 ns, 542 ns, 6.11 us with dra held at 0 V (the fastest case)
//         and 22.7 ns, 711 ns with dra open (the charge-sharing mode has
//         rate 0); the fastest is 22.6 ns, and T_REFRESH is half of it,
//         rounded down to a 1-2-5 value: 10 ns.
//
//         A published value is held between refreshes. After a 1 V step on
//         dra through R1, from rest, vout moves at most 8.18 mV in one
//         T_REFRESH.
//
//         Publishing changes dra, which wakes this block once more; it
//         finds nothing new to publish.
