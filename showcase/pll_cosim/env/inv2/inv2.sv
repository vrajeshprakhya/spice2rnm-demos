`timescale 1fs/1fs
// inv2: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 193.2 ps rising, 225.3 ps falling), 0.5x..2x.
// Load: C_LOAD_F, default 199.6 fF measured in the parent netlist (see NOTE 1).
// Supply, ground and body pins are declared but not read (see NOTE 2).

module inv2 #(
  parameter real C_LOAD_F = 1.996e-13  // F, output load (see NOTE 1)
) (
  input  wreal dd_v,   // unused: not a signal path for this block: the model is from in to out
  input  wreal ss_v,   // unused: not a signal path for this block: the model is from in to out
  input  wreal sub_v,   // unused: not a signal path for this block: the model is from in to out
  input  wreal well_v,   // unused: not a signal path for this block: the model is from in to out
  input  wreal in_v,
  output wreal out_v
);

  // A procedure cannot assign a net: the logic writes out_v__d and this assign drives out_v.
  real out_v__d;
  assign out_v = out_v__d;

  // Switching point and rails, from the measured static curve (see NOTE 3)
  localparam real V_THRESHOLD = 1.72486682;      // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999948;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 2.71885887e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999741;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.7703712;  // V, 10%-90% of the characterized input range, 0.0..3.462964 V

  // Edge timing by input slew (see NOTE 4)
  localparam int  N_SLEW    = 5;                // table entries
  localparam int  N_LEVELS  = 8;                // output steps per edge (see NOTE 5)
  localparam real T_JOIN_S  = 5.632809517e-10;  // s, longest input-event gap read as one ramp (see NOTE 6)
  localparam real T_QUIET_S = 5.219393948e-10;  // s, settle delay for a change that does not cross (see NOTE 7)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Load axis (see NOTE 8)
  localparam int  N_LOAD    = 5;  // table entries

  // Slew x load tables, set by their initializers and never written (see NOTE 9)
  real SLEW_S [0:N_SLEW-1] = '{9.660683446e-11, 1.419742724e-10, 2.086466672e-10, 3.066290179e-10, 4.506247614e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 9.98e-14, 1.996e-13, 3.992e-13, 7.984e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.59723461e-11, 4.097582778e-11, 4.661131432e-11, 5.289141335e-11, 5.980578952e-11},
    '{7.895091724e-11, 8.99117481e-11, 1.039404505e-10, 1.206236692e-10, 1.3982536e-10},
    '{1.177229153e-10, 1.281118628e-10, 1.440770698e-10, 1.667911542e-10, 1.940505858e-10},
    '{1.958197711e-10, 2.056668526e-10, 2.207381114e-10, 2.438215941e-10, 2.79009862e-10},
    '{3.524769664e-10, 3.61899866e-10, 3.761881842e-10, 3.979449351e-10, 4.311602005e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.445418926e-11, 4.833104598e-11, 5.331354697e-11, 5.927500711e-11, 6.608191526e-11},
    '{1.129539187e-10, 1.194208997e-10, 1.301356576e-10, 1.430860076e-10, 1.591430765e-10},
    '{1.803043744e-10, 1.859478618e-10, 1.953942111e-10, 2.109297666e-10, 2.328213222e-10},
    '{3.153162406e-10, 3.202870036e-10, 3.284637498e-10, 3.419300599e-10, 3.639470801e-10},
    '{5.854510195e-10, 5.899717471e-10, 5.971782817e-10, 6.088074561e-10, 6.277125332e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.484163501e-11, 3.126695506e-11, 4.022907107e-11, 5.23260511e-11, 6.863395023e-11},
    '{5.79264828e-11, 6.24843868e-11, 7.166257492e-11, 8.720415353e-11, 1.089986512e-10},
    '{9.772534432e-11, 9.944284836e-11, 1.049760086e-10, 1.170067005e-10, 1.39080793e-10},
    '{1.810562285e-10, 1.810561871e-10, 1.818719148e-10, 1.87553809e-10, 2.020299814e-10},
    '{3.477183346e-10, 3.477184506e-10, 3.477187656e-10, 3.477192687e-10, 3.515744914e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.03848576e-11, 3.550621566e-11, 4.28360845e-11, 5.378344313e-11, 6.908101447e-11},
    '{9.307731371e-11, 9.583055428e-11, 1.019260357e-10, 1.132924406e-10, 1.310585273e-10},
    '{1.62428033e-10, 1.624526405e-10, 1.65396867e-10, 1.730857267e-10, 1.882498441e-10},
    '{3.016166956e-10, 3.016169076e-10, 3.016169842e-10, 3.033338008e-10, 3.119358091e-10},
    '{5.799942402e-10, 5.799942016e-10, 5.799943988e-10, 5.799946811e-10, 5.80035485e-10}};

  // State
  real         in_prev;               // V, input at the previous input event
  real         t_prev_s;              // s, time of the previous input event
  bit          in_above;              // input side of V_THRESHOLD
  bit          edge_active;           // an edge process is running
  bit          slew_reported;         // clamp warning already given
  bit          rows_ready = 1'b0;     // the per-slew rows at C_LOAD_F are set
  real t_pd_rise_row_s [0:N_SLEW-1];  // s, T_PD_RISE_S at C_LOAD_F
  real t_pd_fall_row_s [0:N_SLEW-1];  // s, T_PD_FALL_S at C_LOAD_F
  real tau_rise_row_s  [0:N_SLEW-1];  // s, TAU_RISE_S at C_LOAD_F
  real tau_fall_row_s  [0:N_SLEW-1];  // s, TAU_FALL_S at C_LOAD_F
  int unsigned plan_id;               // a running process stops when this moves on (see NOTE 10)
  real CURVE_IN_V  [0:400];           // V, DC sweep input points, uniform (see NOTE 11)
  real CURVE_OUT_V [0:400];           // V, output at each point
  bit  curve_loaded = 1'b0;           // set once load_curve() has filled the table

  // DC transfer curve: linear interpolation on the uniform table, input clamped to it.
  function automatic real static_curve(input real v_in);
    real pos, frac;
    int  i;
    if (!curve_loaded) load_curve();
    pos = (v_in - CURVE_IN_V[0]) / (CURVE_IN_V[1] - CURVE_IN_V[0]);
    if (pos <= 0.0) return CURVE_OUT_V[0];
    if (pos >= 400) return CURVE_OUT_V[400];
    i = int'($floor(pos));
    frac = pos - i;
    return CURVE_OUT_V[i] + frac * (CURVE_OUT_V[i+1] - CURVE_OUT_V[i]);
  endfunction

  // Delay and time constant for one edge, interpolated in log(slew), clamped at the table ends.
  function automatic void edge_timing(input bit rising, input real slew_s,
                                      output real t_pd_s, output real tau_s);
    real s, f;
    int  i;
    if (!rows_ready) pick_load_rows();
    s = slew_s;
    if (s < SLEW_S[0] || s > SLEW_S[N_SLEW-1]) begin
`ifndef SPICE2RNM_NO_ASSERT
      if (!slew_reported) begin
        slew_reported = 1'b1;
        $warning("%m: input slew %0.4g s is outside the characterized %0.4g..%0.4g s; delay and time constant are held at the nearest table end. Reported once.", s, SLEW_S[0], SLEW_S[N_SLEW-1]);
      end
`endif
      s = (s < SLEW_S[0]) ? SLEW_S[0] : SLEW_S[N_SLEW-1];
    end
    i = 0;
    while (i < N_SLEW - 2 && s > SLEW_S[i+1]) i++;
    f = $ln(s / SLEW_S[i]) / $ln(SLEW_S[i+1] / SLEW_S[i]);
    if (rising) begin
      t_pd_s = t_pd_rise_row_s[i] + f * (t_pd_rise_row_s[i+1] - t_pd_rise_row_s[i]);
      tau_s  = tau_rise_row_s[i]  + f * (tau_rise_row_s[i+1]  - tau_rise_row_s[i]);
    end else begin
      t_pd_s = t_pd_fall_row_s[i] + f * (t_pd_fall_row_s[i+1] - t_pd_fall_row_s[i]);
      tau_s  = tau_fall_row_s[i]  + f * (tau_fall_row_s[i+1]  - tau_fall_row_s[i]);
    end
    if (t_pd_s < 0.0) t_pd_s = 0.0;
  endfunction

  // The per-slew rows at C_LOAD_F: linear in load, C_LOAD_F clamped to LOAD_F (see NOTE 8).
  function automatic void pick_load_rows();
    real c, f;
    int  k;
    c = C_LOAD_F;
    if (c < LOAD_F[0] || c > LOAD_F[N_LOAD-1]) begin
`ifndef SPICE2RNM_NO_ASSERT
      $warning("%m: C_LOAD_F = %0.4g F is outside the characterized %0.4g..%0.4g F; delay and time constant are held at the nearest table end. Reported once.", c, LOAD_F[0], LOAD_F[N_LOAD-1]);
`endif
      c = (c < LOAD_F[0]) ? LOAD_F[0] : LOAD_F[N_LOAD-1];
    end
    k = 0;
    while (k < N_LOAD - 2 && c > LOAD_F[k+1]) k++;
    f = (c - LOAD_F[k]) / (LOAD_F[k+1] - LOAD_F[k]);
    for (int j = 0; j < N_SLEW; j++) begin
      t_pd_rise_row_s[j] = T_PD_RISE_S[k][j] + f * (T_PD_RISE_S[k+1][j] - T_PD_RISE_S[k][j]);
      t_pd_fall_row_s[j] = T_PD_FALL_S[k][j] + f * (T_PD_FALL_S[k+1][j] - T_PD_FALL_S[k][j]);
      tau_rise_row_s [j] = TAU_RISE_S [k][j] + f * (TAU_RISE_S [k+1][j] - TAU_RISE_S [k][j]);
      tau_fall_row_s [j] = TAU_FALL_S [k][j] + f * (TAU_FALL_S [k+1][j] - TAU_FALL_S [k][j]);
    end
    rows_ready = 1'b1;
  endfunction

  // Wait until absolute time t_s; no wait if it has passed.
  task automatic wait_until(input real t_s);
    real dt_s;
    dt_s = t_s - $realtime / FS_PER_S;
    if (dt_s > 0.0) #(dt_s * FS_PER_S);
  endtask

  // One output edge: N_LEVELS steps along an exponential that crosses V_MID at t0_s + tau_s*LN2.
  task automatic run_edge(input int unsigned plan, input bit rising,
                          input real t0_s, input real tau_s);
    real v_from, v_to, v_level;
    edge_active = 1'b1;
    v_from = rising ? V_LOW : V_HIGH;
    v_to   = rising ? V_HIGH : V_LOW;
    for (int j = 0; j < N_LEVELS; j++) begin
      wait_until(t0_s + tau_s * $ln(real'(N_LEVELS) / (N_LEVELS - j)));
      if (plan != plan_id) return;
      v_level = v_from + (v_to - v_from) * (j + 0.5) / N_LEVELS;
      // Steps never move the output away from v_to (see NOTE 12).
      if (rising ? (v_level > out_v__d) : (v_level < out_v__d)) out_v__d = v_level;
    end
    wait_until(t0_s + tau_s * $ln(2.0 * N_LEVELS));
    if (plan != plan_id) return;
    out_v__d = static_curve(in_v);
    edge_active = 1'b0;
  endtask

  // A change that does not cross V_THRESHOLD: settle on the static curve once the input is quiet.
  task automatic settle(input int unsigned plan);
    #(T_QUIET_S * FS_PER_S);
    if (plan != plan_id) return;
    out_v__d = static_curve(in_v);
  endtask

  // Rest at the operating point: the static curve's value at the present input.
  function automatic void rest_at_operating_point();
    if (!rows_ready) pick_load_rows();
    in_above = (in_v > V_THRESHOLD);
    out_v__d = static_curve(in_v);
  endfunction

  always @(in_v) begin : on_input
    real t_now_s, slope, t_cross_s, slew_s, t_pd_s, tau_s;
    bit  above, rising;
    t_now_s = $realtime / FS_PER_S;
    above = (in_v > V_THRESHOLD);
    if (t_now_s == 0.0) begin
      // Time zero is the operating point (see NOTE 13).
      rest_at_operating_point();
    end else if (above != in_above) begin
      in_above = above;
      // Crossing time and slew from the last two input events.
      if (t_now_s - t_prev_s <= T_JOIN_S && in_v != in_prev) begin
        slope = (in_v - in_prev) / (t_now_s - t_prev_s);
        t_cross_s = t_prev_s + (V_THRESHOLD - in_prev) / slope;
        slew_s = IN_SLEW_SPAN_V / ((slope < 0.0) ? -slope : slope);
      end else begin
        t_cross_s = t_now_s;
        slew_s = 0.0;
      end
      rising = (above != INVERTING);
      edge_timing(rising, slew_s, t_pd_s, tau_s);
      plan_id++;
      // The exponential may start before the crossing (see NOTE 14).
      fork run_edge(plan_id, rising, t_cross_s + t_pd_s - tau_s * LN2, tau_s); join_none
    end else if (!edge_active) begin
      plan_id++;
      fork settle(plan_id); join_none
    end
    in_prev = in_v;
    t_prev_s = t_now_s;
  end

  // Before the first input event, rest at the operating point.
  initial rest_at_operating_point();

`ifndef SPICE2RNM_NO_ASSERT
  // Checks: input inside the characterized range, output not NaN; each reports once.
  localparam real DOMAIN_LO  = 0.0;
  localparam real DOMAIN_HI  = 3.462964;
  localparam real DOMAIN_EPS = 0.0; // exact: the characterization ramps stay inside it
  bit domain_reported = 1'b0;

  always @(in_v) begin : domain_check
    a_input_domain: assert (in_v >= DOMAIN_LO - DOMAIN_EPS && in_v <= DOMAIN_HI + DOMAIN_EPS)
    else if (!domain_reported) begin
      domain_reported = 1'b1;
      $warning("%m: input %0.6g V is outside the characterized range %0.6g..%0.6g V. static_curve clamps there, so this model keeps running and returns the endpoint value -- it is not extrapolating, and it is no longer evidence. Reported once.",
               in_v, DOMAIN_LO, DOMAIN_HI);
    end
  end

  bit nan_reported = 1'b0;

  always @(out_v) begin : output_health
    // NaN is the one value that is not equal to itself.
    a_output_finite: assert (out_v == out_v)
    else if (!nan_reported) begin
      nan_reported = 1'b1;
      $error("%m: output is NaN -- the input that produced it was NaN. Reported once.");
    end
  end
`endif

  // DC transfer curve table: one (input, output) point per row, volts (see NOTE 11).
  function automatic void load_curve();
    CURVE_IN_V[  0] = 0.0;  CURVE_OUT_V[  0] = 3.29999948;
    CURVE_IN_V[  1] = 0.00865741;  CURVE_OUT_V[  1] = 3.29999936;
    CURVE_IN_V[  2] = 0.01731482;  CURVE_OUT_V[  2] = 3.2999992;
    CURVE_IN_V[  3] = 0.02597223;  CURVE_OUT_V[  3] = 3.29999901;
    CURVE_IN_V[  4] = 0.03462964;  CURVE_OUT_V[  4] = 3.29999878;
    CURVE_IN_V[  5] = 0.04328705;  CURVE_OUT_V[  5] = 3.29999848;
    CURVE_IN_V[  6] = 0.05194446;  CURVE_OUT_V[  6] = 3.29999812;
    CURVE_IN_V[  7] = 0.06060187;  CURVE_OUT_V[  7] = 3.29999767;
    CURVE_IN_V[  8] = 0.06925928;  CURVE_OUT_V[  8] = 3.29999711;
    CURVE_IN_V[  9] = 0.07791669;  CURVE_OUT_V[  9] = 3.29999643;
    CURVE_IN_V[ 10] = 0.0865741;  CURVE_OUT_V[ 10] = 3.29999558;
    CURVE_IN_V[ 11] = 0.09523151;  CURVE_OUT_V[ 11] = 3.29999454;
    CURVE_IN_V[ 12] = 0.10388892;  CURVE_OUT_V[ 12] = 3.29999325;
    CURVE_IN_V[ 13] = 0.11254633;  CURVE_OUT_V[ 13] = 3.29999166;
    CURVE_IN_V[ 14] = 0.12120374;  CURVE_OUT_V[ 14] = 3.29998971;
    CURVE_IN_V[ 15] = 0.12986115;  CURVE_OUT_V[ 15] = 3.29998731;
    CURVE_IN_V[ 16] = 0.13851856;  CURVE_OUT_V[ 16] = 3.29998436;
    CURVE_IN_V[ 17] = 0.14717597;  CURVE_OUT_V[ 17] = 3.29998074;
    CURVE_IN_V[ 18] = 0.15583338;  CURVE_OUT_V[ 18] = 3.29997631;
    CURVE_IN_V[ 19] = 0.16449079;  CURVE_OUT_V[ 19] = 3.29997089;
    CURVE_IN_V[ 20] = 0.1731482;  CURVE_OUT_V[ 20] = 3.29996426;
    CURVE_IN_V[ 21] = 0.18180561;  CURVE_OUT_V[ 21] = 3.29995618;
    CURVE_IN_V[ 22] = 0.19046302;  CURVE_OUT_V[ 22] = 3.29994634;
    CURVE_IN_V[ 23] = 0.19912043;  CURVE_OUT_V[ 23] = 3.29993437;
    CURVE_IN_V[ 24] = 0.20777784;  CURVE_OUT_V[ 24] = 3.29991984;
    CURVE_IN_V[ 25] = 0.21643525;  CURVE_OUT_V[ 25] = 3.29990224;
    CURVE_IN_V[ 26] = 0.22509266;  CURVE_OUT_V[ 26] = 3.29988095;
    CURVE_IN_V[ 27] = 0.23375007;  CURVE_OUT_V[ 27] = 3.29985524;
    CURVE_IN_V[ 28] = 0.24240748;  CURVE_OUT_V[ 28] = 3.29982427;
    CURVE_IN_V[ 29] = 0.25106489;  CURVE_OUT_V[ 29] = 3.29978702;
    CURVE_IN_V[ 30] = 0.2597223;  CURVE_OUT_V[ 30] = 3.29974231;
    CURVE_IN_V[ 31] = 0.26837971;  CURVE_OUT_V[ 31] = 3.29968878;
    CURVE_IN_V[ 32] = 0.27703712;  CURVE_OUT_V[ 32] = 3.29962481;
    CURVE_IN_V[ 33] = 0.28569453;  CURVE_OUT_V[ 33] = 3.29954856;
    CURVE_IN_V[ 34] = 0.29435194;  CURVE_OUT_V[ 34] = 3.29945789;
    CURVE_IN_V[ 35] = 0.30300935;  CURVE_OUT_V[ 35] = 3.29935039;
    CURVE_IN_V[ 36] = 0.31166676;  CURVE_OUT_V[ 36] = 3.29922331;
    CURVE_IN_V[ 37] = 0.32032417;  CURVE_OUT_V[ 37] = 3.29907357;
    CURVE_IN_V[ 38] = 0.32898158;  CURVE_OUT_V[ 38] = 3.2988978;
    CURVE_IN_V[ 39] = 0.33763899;  CURVE_OUT_V[ 39] = 3.2986923;
    CURVE_IN_V[ 40] = 0.3462964;  CURVE_OUT_V[ 40] = 3.29845308;
    CURVE_IN_V[ 41] = 0.35495381;  CURVE_OUT_V[ 41] = 3.29817597;
    CURVE_IN_V[ 42] = 0.36361122;  CURVE_OUT_V[ 42] = 3.29785661;
    CURVE_IN_V[ 43] = 0.37226863;  CURVE_OUT_V[ 43] = 3.29749059;
    CURVE_IN_V[ 44] = 0.38092604;  CURVE_OUT_V[ 44] = 3.29707355;
    CURVE_IN_V[ 45] = 0.38958345;  CURVE_OUT_V[ 45] = 3.29660127;
    CURVE_IN_V[ 46] = 0.39824086;  CURVE_OUT_V[ 46] = 3.29606976;
    CURVE_IN_V[ 47] = 0.40689827;  CURVE_OUT_V[ 47] = 3.29547545;
    CURVE_IN_V[ 48] = 0.41555568;  CURVE_OUT_V[ 48] = 3.29481521;
    CURVE_IN_V[ 49] = 0.42421309;  CURVE_OUT_V[ 49] = 3.29408646;
    CURVE_IN_V[ 50] = 0.4328705;  CURVE_OUT_V[ 50] = 3.29328723;
    CURVE_IN_V[ 51] = 0.44152791;  CURVE_OUT_V[ 51] = 3.29241618;
    CURVE_IN_V[ 52] = 0.45018532;  CURVE_OUT_V[ 52] = 3.29147262;
    CURVE_IN_V[ 53] = 0.45884273;  CURVE_OUT_V[ 53] = 3.2904565;
    CURVE_IN_V[ 54] = 0.46750014;  CURVE_OUT_V[ 54] = 3.28936834;
    CURVE_IN_V[ 55] = 0.47615755;  CURVE_OUT_V[ 55] = 3.28820919;
    CURVE_IN_V[ 56] = 0.48481496;  CURVE_OUT_V[ 56] = 3.28698055;
    CURVE_IN_V[ 57] = 0.49347237;  CURVE_OUT_V[ 57] = 3.28568431;
    CURVE_IN_V[ 58] = 0.50212978;  CURVE_OUT_V[ 58] = 3.28432265;
    CURVE_IN_V[ 59] = 0.51078719;  CURVE_OUT_V[ 59] = 3.28289796;
    CURVE_IN_V[ 60] = 0.5194446;  CURVE_OUT_V[ 60] = 3.28141275;
    CURVE_IN_V[ 61] = 0.52810201;  CURVE_OUT_V[ 61] = 3.27986962;
    CURVE_IN_V[ 62] = 0.53675942;  CURVE_OUT_V[ 62] = 3.27827117;
    CURVE_IN_V[ 63] = 0.54541683;  CURVE_OUT_V[ 63] = 3.27661994;
    CURVE_IN_V[ 64] = 0.55407424;  CURVE_OUT_V[ 64] = 3.2749184;
    CURVE_IN_V[ 65] = 0.56273165;  CURVE_OUT_V[ 65] = 3.27316887;
    CURVE_IN_V[ 66] = 0.57138906;  CURVE_OUT_V[ 66] = 3.27137356;
    CURVE_IN_V[ 67] = 0.58004647;  CURVE_OUT_V[ 67] = 3.26953449;
    CURVE_IN_V[ 68] = 0.58870388;  CURVE_OUT_V[ 68] = 3.26765352;
    CURVE_IN_V[ 69] = 0.59736129;  CURVE_OUT_V[ 69] = 3.26573233;
    CURVE_IN_V[ 70] = 0.6060187;  CURVE_OUT_V[ 70] = 3.26377243;
    CURVE_IN_V[ 71] = 0.61467611;  CURVE_OUT_V[ 71] = 3.26177516;
    CURVE_IN_V[ 72] = 0.62333352;  CURVE_OUT_V[ 72] = 3.25974168;
    CURVE_IN_V[ 73] = 0.63199093;  CURVE_OUT_V[ 73] = 3.257673;
    CURVE_IN_V[ 74] = 0.64064834;  CURVE_OUT_V[ 74] = 3.25557;
    CURVE_IN_V[ 75] = 0.64930575;  CURVE_OUT_V[ 75] = 3.2534334;
    CURVE_IN_V[ 76] = 0.65796316;  CURVE_OUT_V[ 76] = 3.2512638;
    CURVE_IN_V[ 77] = 0.66662057;  CURVE_OUT_V[ 77] = 3.24906168;
    CURVE_IN_V[ 78] = 0.67527798;  CURVE_OUT_V[ 78] = 3.24682744;
    CURVE_IN_V[ 79] = 0.68393539;  CURVE_OUT_V[ 79] = 3.24456134;
    CURVE_IN_V[ 80] = 0.6925928;  CURVE_OUT_V[ 80] = 3.24226359;
    CURVE_IN_V[ 81] = 0.70125021;  CURVE_OUT_V[ 81] = 3.2399343;
    CURVE_IN_V[ 82] = 0.70990762;  CURVE_OUT_V[ 82] = 3.23757352;
    CURVE_IN_V[ 83] = 0.71856503;  CURVE_OUT_V[ 83] = 3.23518124;
    CURVE_IN_V[ 84] = 0.72722244;  CURVE_OUT_V[ 84] = 3.23275737;
    CURVE_IN_V[ 85] = 0.73587985;  CURVE_OUT_V[ 85] = 3.2303018;
    CURVE_IN_V[ 86] = 0.74453726;  CURVE_OUT_V[ 86] = 3.22781436;
    CURVE_IN_V[ 87] = 0.75319467;  CURVE_OUT_V[ 87] = 3.22529481;
    CURVE_IN_V[ 88] = 0.76185208;  CURVE_OUT_V[ 88] = 3.22274293;
    CURVE_IN_V[ 89] = 0.77050949;  CURVE_OUT_V[ 89] = 3.22015841;
    CURVE_IN_V[ 90] = 0.7791669;  CURVE_OUT_V[ 90] = 3.21754094;
    CURVE_IN_V[ 91] = 0.78782431;  CURVE_OUT_V[ 91] = 3.21489016;
    CURVE_IN_V[ 92] = 0.79648172;  CURVE_OUT_V[ 92] = 3.21220571;
    CURVE_IN_V[ 93] = 0.80513913;  CURVE_OUT_V[ 93] = 3.20948717;
    CURVE_IN_V[ 94] = 0.81379654;  CURVE_OUT_V[ 94] = 3.20673412;
    CURVE_IN_V[ 95] = 0.82245395;  CURVE_OUT_V[ 95] = 3.2039461;
    CURVE_IN_V[ 96] = 0.83111136;  CURVE_OUT_V[ 96] = 3.20112263;
    CURVE_IN_V[ 97] = 0.83976877;  CURVE_OUT_V[ 97] = 3.19826322;
    CURVE_IN_V[ 98] = 0.84842618;  CURVE_OUT_V[ 98] = 3.19536735;
    CURVE_IN_V[ 99] = 0.85708359;  CURVE_OUT_V[ 99] = 3.19243447;
    CURVE_IN_V[100] = 0.865741;  CURVE_OUT_V[100] = 3.18946401;
    CURVE_IN_V[101] = 0.87439841;  CURVE_OUT_V[101] = 3.18645538;
    CURVE_IN_V[102] = 0.88305582;  CURVE_OUT_V[102] = 3.18340797;
    CURVE_IN_V[103] = 0.89171323;  CURVE_OUT_V[103] = 3.18032114;
    CURVE_IN_V[104] = 0.90037064;  CURVE_OUT_V[104] = 3.17719423;
    CURVE_IN_V[105] = 0.90902805;  CURVE_OUT_V[105] = 3.17402654;
    CURVE_IN_V[106] = 0.91768546;  CURVE_OUT_V[106] = 3.17081737;
    CURVE_IN_V[107] = 0.92634287;  CURVE_OUT_V[107] = 3.16756598;
    CURVE_IN_V[108] = 0.93500028;  CURVE_OUT_V[108] = 3.16427158;
    CURVE_IN_V[109] = 0.94365769;  CURVE_OUT_V[109] = 3.1609334;
    CURVE_IN_V[110] = 0.9523151;  CURVE_OUT_V[110] = 3.15755058;
    CURVE_IN_V[111] = 0.96097251;  CURVE_OUT_V[111] = 3.15412228;
    CURVE_IN_V[112] = 0.96962992;  CURVE_OUT_V[112] = 3.15064759;
    CURVE_IN_V[113] = 0.97828733;  CURVE_OUT_V[113] = 3.14712559;
    CURVE_IN_V[114] = 0.98694474;  CURVE_OUT_V[114] = 3.1435553;
    CURVE_IN_V[115] = 0.99560215;  CURVE_OUT_V[115] = 3.13993572;
    CURVE_IN_V[116] = 1.00425956;  CURVE_OUT_V[116] = 3.1362658;
    CURVE_IN_V[117] = 1.01291697;  CURVE_OUT_V[117] = 3.13254444;
    CURVE_IN_V[118] = 1.02157438;  CURVE_OUT_V[118] = 3.12877052;
    CURVE_IN_V[119] = 1.03023179;  CURVE_OUT_V[119] = 3.12494285;
    CURVE_IN_V[120] = 1.0388892;  CURVE_OUT_V[120] = 3.12106019;
    CURVE_IN_V[121] = 1.04754661;  CURVE_OUT_V[121] = 3.11712126;
    CURVE_IN_V[122] = 1.05620402;  CURVE_OUT_V[122] = 3.11312472;
    CURVE_IN_V[123] = 1.06486143;  CURVE_OUT_V[123] = 3.10906918;
    CURVE_IN_V[124] = 1.07351884;  CURVE_OUT_V[124] = 3.10495316;
    CURVE_IN_V[125] = 1.08217625;  CURVE_OUT_V[125] = 3.10077515;
    CURVE_IN_V[126] = 1.09083366;  CURVE_OUT_V[126] = 3.09653356;
    CURVE_IN_V[127] = 1.09949107;  CURVE_OUT_V[127] = 3.09222671;
    CURVE_IN_V[128] = 1.10814848;  CURVE_OUT_V[128] = 3.08785287;
    CURVE_IN_V[129] = 1.11680589;  CURVE_OUT_V[129] = 3.08341021;
    CURVE_IN_V[130] = 1.1254633;  CURVE_OUT_V[130] = 3.07889683;
    CURVE_IN_V[131] = 1.13412071;  CURVE_OUT_V[131] = 3.07431072;
    CURVE_IN_V[132] = 1.14277812;  CURVE_OUT_V[132] = 3.06964979;
    CURVE_IN_V[133] = 1.15143553;  CURVE_OUT_V[133] = 3.06491183;
    CURVE_IN_V[134] = 1.16009294;  CURVE_OUT_V[134] = 3.06009454;
    CURVE_IN_V[135] = 1.16875035;  CURVE_OUT_V[135] = 3.0551955;
    CURVE_IN_V[136] = 1.17740776;  CURVE_OUT_V[136] = 3.05021215;
    CURVE_IN_V[137] = 1.18606517;  CURVE_OUT_V[137] = 3.04514181;
    CURVE_IN_V[138] = 1.19472258;  CURVE_OUT_V[138] = 3.03998165;
    CURVE_IN_V[139] = 1.20337999;  CURVE_OUT_V[139] = 3.0347287;
    CURVE_IN_V[140] = 1.2120374;  CURVE_OUT_V[140] = 3.02937982;
    CURVE_IN_V[141] = 1.22069481;  CURVE_OUT_V[141] = 3.02393169;
    CURVE_IN_V[142] = 1.22935222;  CURVE_OUT_V[142] = 3.01838081;
    CURVE_IN_V[143] = 1.23800963;  CURVE_OUT_V[143] = 3.01272348;
    CURVE_IN_V[144] = 1.24666704;  CURVE_OUT_V[144] = 3.00695577;
    CURVE_IN_V[145] = 1.25532445;  CURVE_OUT_V[145] = 3.00107353;
    CURVE_IN_V[146] = 1.26398186;  CURVE_OUT_V[146] = 2.99507233;
    CURVE_IN_V[147] = 1.27263927;  CURVE_OUT_V[147] = 2.9889475;
    CURVE_IN_V[148] = 1.28129668;  CURVE_OUT_V[148] = 2.98269404;
    CURVE_IN_V[149] = 1.28995409;  CURVE_OUT_V[149] = 2.97630664;
    CURVE_IN_V[150] = 1.2986115;  CURVE_OUT_V[150] = 2.96977963;
    CURVE_IN_V[151] = 1.30726891;  CURVE_OUT_V[151] = 2.96310694;
    CURVE_IN_V[152] = 1.31592632;  CURVE_OUT_V[152] = 2.9562821;
    CURVE_IN_V[153] = 1.32458373;  CURVE_OUT_V[153] = 2.94929815;
    CURVE_IN_V[154] = 1.33324114;  CURVE_OUT_V[154] = 2.94214763;
    CURVE_IN_V[155] = 1.34189855;  CURVE_OUT_V[155] = 2.93482251;
    CURVE_IN_V[156] = 1.35055596;  CURVE_OUT_V[156] = 2.92731414;
    CURVE_IN_V[157] = 1.35921337;  CURVE_OUT_V[157] = 2.91961317;
    CURVE_IN_V[158] = 1.36787078;  CURVE_OUT_V[158] = 2.91170947;
    CURVE_IN_V[159] = 1.37652819;  CURVE_OUT_V[159] = 2.90359207;
    CURVE_IN_V[160] = 1.3851856;  CURVE_OUT_V[160] = 2.89524902;
    CURVE_IN_V[161] = 1.39384301;  CURVE_OUT_V[161] = 2.88666729;
    CURVE_IN_V[162] = 1.40250042;  CURVE_OUT_V[162] = 2.87783261;
    CURVE_IN_V[163] = 1.41115783;  CURVE_OUT_V[163] = 2.86872936;
    CURVE_IN_V[164] = 1.41981524;  CURVE_OUT_V[164] = 2.85934029;
    CURVE_IN_V[165] = 1.42847265;  CURVE_OUT_V[165] = 2.84964638;
    CURVE_IN_V[166] = 1.43713006;  CURVE_OUT_V[166] = 2.83962652;
    CURVE_IN_V[167] = 1.44578747;  CURVE_OUT_V[167] = 2.8292572;
    CURVE_IN_V[168] = 1.45444488;  CURVE_OUT_V[168] = 2.81851212;
    CURVE_IN_V[169] = 1.46310229;  CURVE_OUT_V[169] = 2.80736169;
    CURVE_IN_V[170] = 1.4717597;  CURVE_OUT_V[170] = 2.79577248;
    CURVE_IN_V[171] = 1.48041711;  CURVE_OUT_V[171] = 2.78370647;
    CURVE_IN_V[172] = 1.48907452;  CURVE_OUT_V[172] = 2.77112015;
    CURVE_IN_V[173] = 1.49773193;  CURVE_OUT_V[173] = 2.75796335;
    CURVE_IN_V[174] = 1.50638934;  CURVE_OUT_V[174] = 2.74417779;
    CURVE_IN_V[175] = 1.51504675;  CURVE_OUT_V[175] = 2.72969519;
    CURVE_IN_V[176] = 1.52370416;  CURVE_OUT_V[176] = 2.71443469;
    CURVE_IN_V[177] = 1.53236157;  CURVE_OUT_V[177] = 2.69829957;
    CURVE_IN_V[178] = 1.54101898;  CURVE_OUT_V[178] = 2.68117269;
    CURVE_IN_V[179] = 1.54967639;  CURVE_OUT_V[179] = 2.66291024;
    CURVE_IN_V[180] = 1.5583338;  CURVE_OUT_V[180] = 2.64333304;
    CURVE_IN_V[181] = 1.56699121;  CURVE_OUT_V[181] = 2.62221424;
    CURVE_IN_V[182] = 1.57564862;  CURVE_OUT_V[182] = 2.59926188;
    CURVE_IN_V[183] = 1.58430603;  CURVE_OUT_V[183] = 2.57409478;
    CURVE_IN_V[184] = 1.59296344;  CURVE_OUT_V[184] = 2.54621143;
    CURVE_IN_V[185] = 1.60162085;  CURVE_OUT_V[185] = 2.51495999;
    CURVE_IN_V[186] = 1.61027826;  CURVE_OUT_V[186] = 2.47954255;
    CURVE_IN_V[187] = 1.61893567;  CURVE_OUT_V[187] = 2.43913982;
    CURVE_IN_V[188] = 1.62759308;  CURVE_OUT_V[188] = 2.39323829;
    CURVE_IN_V[189] = 1.63625049;  CURVE_OUT_V[189] = 2.34195919;
    CURVE_IN_V[190] = 1.6449079;  CURVE_OUT_V[190] = 2.28594467;
    CURVE_IN_V[191] = 1.65356531;  CURVE_OUT_V[191] = 2.22594484;
    CURVE_IN_V[192] = 1.66222272;  CURVE_OUT_V[192] = 2.16260539;
    CURVE_IN_V[193] = 1.67088013;  CURVE_OUT_V[193] = 2.09647078;
    CURVE_IN_V[194] = 1.67953754;  CURVE_OUT_V[194] = 2.02803101;
    CURVE_IN_V[195] = 1.68819495;  CURVE_OUT_V[195] = 1.95775112;
    CURVE_IN_V[196] = 1.69685236;  CURVE_OUT_V[196] = 1.88608396;
    CURVE_IN_V[197] = 1.70550977;  CURVE_OUT_V[197] = 1.81347462;
    CURVE_IN_V[198] = 1.71416718;  CURVE_OUT_V[198] = 1.74036187;
    CURVE_IN_V[199] = 1.72282459;  CURVE_OUT_V[199] = 1.66717883;
    CURVE_IN_V[200] = 1.731482;  CURVE_OUT_V[200] = 1.59435334;
    CURVE_IN_V[201] = 1.74013941;  CURVE_OUT_V[201] = 1.52230798;
    CURVE_IN_V[202] = 1.74879682;  CURVE_OUT_V[202] = 1.45145905;
    CURVE_IN_V[203] = 1.75745423;  CURVE_OUT_V[203] = 1.38221393;
    CURVE_IN_V[204] = 1.76611164;  CURVE_OUT_V[204] = 1.31496625;
    CURVE_IN_V[205] = 1.77476905;  CURVE_OUT_V[205] = 1.25008856;
    CURVE_IN_V[206] = 1.78342646;  CURVE_OUT_V[206] = 1.1879225;
    CURVE_IN_V[207] = 1.79208387;  CURVE_OUT_V[207] = 1.12876708;
    CURVE_IN_V[208] = 1.80074128;  CURVE_OUT_V[208] = 1.07286665;
    CURVE_IN_V[209] = 1.80939869;  CURVE_OUT_V[209] = 1.02040018;
    CURVE_IN_V[210] = 1.8180561;  CURVE_OUT_V[210] = 0.971474448;
    CURVE_IN_V[211] = 1.82671351;  CURVE_OUT_V[211] = 0.926123107;
    CURVE_IN_V[212] = 1.83537092;  CURVE_OUT_V[212] = 0.884311552;
    CURVE_IN_V[213] = 1.84402833;  CURVE_OUT_V[213] = 0.845943281;
    CURVE_IN_V[214] = 1.85268574;  CURVE_OUT_V[214] = 0.81085904;
    CURVE_IN_V[215] = 1.86134315;  CURVE_OUT_V[215] = 0.778827883;
    CURVE_IN_V[216] = 1.87000056;  CURVE_OUT_V[216] = 0.749549641;
    CURVE_IN_V[217] = 1.87865797;  CURVE_OUT_V[217] = 0.722685951;
    CURVE_IN_V[218] = 1.88731538;  CURVE_OUT_V[218] = 0.697904257;
    CURVE_IN_V[219] = 1.89597279;  CURVE_OUT_V[219] = 0.674908303;
    CURVE_IN_V[220] = 1.9046302;  CURVE_OUT_V[220] = 0.653448322;
    CURVE_IN_V[221] = 1.91328761;  CURVE_OUT_V[221] = 0.633318671;
    CURVE_IN_V[222] = 1.92194502;  CURVE_OUT_V[222] = 0.614350964;
    CURVE_IN_V[223] = 1.93060243;  CURVE_OUT_V[223] = 0.596406835;
    CURVE_IN_V[224] = 1.93925984;  CURVE_OUT_V[224] = 0.579371709;
    CURVE_IN_V[225] = 1.94791725;  CURVE_OUT_V[225] = 0.563149856;
    CURVE_IN_V[226] = 1.95657466;  CURVE_OUT_V[226] = 0.547660546;
    CURVE_IN_V[227] = 1.96523207;  CURVE_OUT_V[227] = 0.532835085;
    CURVE_IN_V[228] = 1.97388948;  CURVE_OUT_V[228] = 0.518614531;
    CURVE_IN_V[229] = 1.98254689;  CURVE_OUT_V[229] = 0.504947918;
    CURVE_IN_V[230] = 1.9912043;  CURVE_OUT_V[230] = 0.49179086;
    CURVE_IN_V[231] = 1.99986171;  CURVE_OUT_V[231] = 0.479104452;
    CURVE_IN_V[232] = 2.00851912;  CURVE_OUT_V[232] = 0.466854384;
    CURVE_IN_V[233] = 2.01717653;  CURVE_OUT_V[233] = 0.455010237;
    CURVE_IN_V[234] = 2.02583394;  CURVE_OUT_V[234] = 0.443544903;
    CURVE_IN_V[235] = 2.03449135;  CURVE_OUT_V[235] = 0.432434116;
    CURVE_IN_V[236] = 2.04314876;  CURVE_OUT_V[236] = 0.421656056;
    CURVE_IN_V[237] = 2.05180617;  CURVE_OUT_V[237] = 0.411191031;
    CURVE_IN_V[238] = 2.06046358;  CURVE_OUT_V[238] = 0.4010212;
    CURVE_IN_V[239] = 2.06912099;  CURVE_OUT_V[239] = 0.391130348;
    CURVE_IN_V[240] = 2.0777784;  CURVE_OUT_V[240] = 0.381503688;
    CURVE_IN_V[241] = 2.08643581;  CURVE_OUT_V[241] = 0.3721277;
    CURVE_IN_V[242] = 2.09509322;  CURVE_OUT_V[242] = 0.362989985;
    CURVE_IN_V[243] = 2.10375063;  CURVE_OUT_V[243] = 0.354079146;
    CURVE_IN_V[244] = 2.11240804;  CURVE_OUT_V[244] = 0.34538468;
    CURVE_IN_V[245] = 2.12106545;  CURVE_OUT_V[245] = 0.336896888;
    CURVE_IN_V[246] = 2.12972286;  CURVE_OUT_V[246] = 0.328606794;
    CURVE_IN_V[247] = 2.13838027;  CURVE_OUT_V[247] = 0.320506074;
    CURVE_IN_V[248] = 2.14703768;  CURVE_OUT_V[248] = 0.312586997;
    CURVE_IN_V[249] = 2.15569509;  CURVE_OUT_V[249] = 0.304842367;
    CURVE_IN_V[250] = 2.1643525;  CURVE_OUT_V[250] = 0.297265477;
    CURVE_IN_V[251] = 2.17300991;  CURVE_OUT_V[251] = 0.289850067;
    CURVE_IN_V[252] = 2.18166732;  CURVE_OUT_V[252] = 0.282590284;
    CURVE_IN_V[253] = 2.19032473;  CURVE_OUT_V[253] = 0.27548065;
    CURVE_IN_V[254] = 2.19898214;  CURVE_OUT_V[254] = 0.268516027;
    CURVE_IN_V[255] = 2.20763955;  CURVE_OUT_V[255] = 0.261691597;
    CURVE_IN_V[256] = 2.21629696;  CURVE_OUT_V[256] = 0.255002831;
    CURVE_IN_V[257] = 2.22495437;  CURVE_OUT_V[257] = 0.24844547;
    CURVE_IN_V[258] = 2.23361178;  CURVE_OUT_V[258] = 0.242015505;
    CURVE_IN_V[259] = 2.24226919;  CURVE_OUT_V[259] = 0.235709157;
    CURVE_IN_V[260] = 2.2509266;  CURVE_OUT_V[260] = 0.229522863;
    CURVE_IN_V[261] = 2.25958401;  CURVE_OUT_V[261] = 0.223453259;
    CURVE_IN_V[262] = 2.26824142;  CURVE_OUT_V[262] = 0.217497169;
    CURVE_IN_V[263] = 2.27689883;  CURVE_OUT_V[263] = 0.211651593;
    CURVE_IN_V[264] = 2.28555624;  CURVE_OUT_V[264] = 0.205913693;
    CURVE_IN_V[265] = 2.29421365;  CURVE_OUT_V[265] = 0.200280788;
    CURVE_IN_V[266] = 2.30287106;  CURVE_OUT_V[266] = 0.194750345;
    CURVE_IN_V[267] = 2.31152847;  CURVE_OUT_V[267] = 0.189319973;
    CURVE_IN_V[268] = 2.32018588;  CURVE_OUT_V[268] = 0.18398742;
    CURVE_IN_V[269] = 2.32884329;  CURVE_OUT_V[269] = 0.178750577;
    CURVE_IN_V[270] = 2.3375007;  CURVE_OUT_V[270] = 0.173607483;
    CURVE_IN_V[271] = 2.34615811;  CURVE_OUT_V[271] = 0.168556353;
    CURVE_IN_V[272] = 2.35481552;  CURVE_OUT_V[272] = 0.163595621;
    CURVE_IN_V[273] = 2.36347293;  CURVE_OUT_V[273] = 0.158724039;
    CURVE_IN_V[274] = 2.37213034;  CURVE_OUT_V[274] = 0.153940839;
    CURVE_IN_V[275] = 2.38078775;  CURVE_OUT_V[275] = 0.149245868;
    CURVE_IN_V[276] = 2.38944516;  CURVE_OUT_V[276] = 0.144639242;
    CURVE_IN_V[277] = 2.39810257;  CURVE_OUT_V[277] = 0.140119995;
    CURVE_IN_V[278] = 2.40675998;  CURVE_OUT_V[278] = 0.135685292;
    CURVE_IN_V[279] = 2.41541739;  CURVE_OUT_V[279] = 0.131331693;
    CURVE_IN_V[280] = 2.4240748;  CURVE_OUT_V[280] = 0.127056363;
    CURVE_IN_V[281] = 2.43273221;  CURVE_OUT_V[281] = 0.122857195;
    CURVE_IN_V[282] = 2.44138962;  CURVE_OUT_V[282] = 0.118732566;
    CURVE_IN_V[283] = 2.45004703;  CURVE_OUT_V[283] = 0.114681142;
    CURVE_IN_V[284] = 2.45870444;  CURVE_OUT_V[284] = 0.110701777;
    CURVE_IN_V[285] = 2.46736185;  CURVE_OUT_V[285] = 0.10679345;
    CURVE_IN_V[286] = 2.47601926;  CURVE_OUT_V[286] = 0.10295524;
    CURVE_IN_V[287] = 2.48467667;  CURVE_OUT_V[287] = 0.0991863082;
    CURVE_IN_V[288] = 2.49333408;  CURVE_OUT_V[288] = 0.095485888;
    CURVE_IN_V[289] = 2.50199149;  CURVE_OUT_V[289] = 0.0918532831;
    CURVE_IN_V[290] = 2.5106489;  CURVE_OUT_V[290] = 0.0882878643;
    CURVE_IN_V[291] = 2.51930631;  CURVE_OUT_V[291] = 0.0847890692;
    CURVE_IN_V[292] = 2.52796372;  CURVE_OUT_V[292] = 0.0813564032;
    CURVE_IN_V[293] = 2.53662113;  CURVE_OUT_V[293] = 0.077989441;
    CURVE_IN_V[294] = 2.54527854;  CURVE_OUT_V[294] = 0.0746878297;
    CURVE_IN_V[295] = 2.55393595;  CURVE_OUT_V[295] = 0.0714512911;
    CURVE_IN_V[296] = 2.56259336;  CURVE_OUT_V[296] = 0.0682796263;
    CURVE_IN_V[297] = 2.57125077;  CURVE_OUT_V[297] = 0.0651727193;
    CURVE_IN_V[298] = 2.57990818;  CURVE_OUT_V[298] = 0.0621305423;
    CURVE_IN_V[299] = 2.58856559;  CURVE_OUT_V[299] = 0.0591531605;
    CURVE_IN_V[300] = 2.597223;  CURVE_OUT_V[300] = 0.0562407375;
    CURVE_IN_V[301] = 2.60588041;  CURVE_OUT_V[301] = 0.0533935413;
    CURVE_IN_V[302] = 2.61453782;  CURVE_OUT_V[302] = 0.0506119493;
    CURVE_IN_V[303] = 2.62319523;  CURVE_OUT_V[303] = 0.0478964543;
    CURVE_IN_V[304] = 2.63185264;  CURVE_OUT_V[304] = 0.0452476693;
    CURVE_IN_V[305] = 2.64051005;  CURVE_OUT_V[305] = 0.0426663315;
    CURVE_IN_V[306] = 2.64916746;  CURVE_OUT_V[306] = 0.0401533059;
    CURVE_IN_V[307] = 2.65782487;  CURVE_OUT_V[307] = 0.0377095865;
    CURVE_IN_V[308] = 2.66648228;  CURVE_OUT_V[308] = 0.0353362959;
    CURVE_IN_V[309] = 2.67513969;  CURVE_OUT_V[309] = 0.0330346821;
    CURVE_IN_V[310] = 2.6837971;  CURVE_OUT_V[310] = 0.0308061118;
    CURVE_IN_V[311] = 2.69245451;  CURVE_OUT_V[311] = 0.0286520602;
    CURVE_IN_V[312] = 2.70111192;  CURVE_OUT_V[312] = 0.0265740952;
    CURVE_IN_V[313] = 2.70976933;  CURVE_OUT_V[313] = 0.0245738568;
    CURVE_IN_V[314] = 2.71842674;  CURVE_OUT_V[314] = 0.0226530296;
    CURVE_IN_V[315] = 2.72708415;  CURVE_OUT_V[315] = 0.0208133096;
    CURVE_IN_V[316] = 2.73574156;  CURVE_OUT_V[316] = 0.0190563625;
    CURVE_IN_V[317] = 2.74439897;  CURVE_OUT_V[317] = 0.0173837758;
    CURVE_IN_V[318] = 2.75305638;  CURVE_OUT_V[318] = 0.0157970039;
    CURVE_IN_V[319] = 2.76171379;  CURVE_OUT_V[319] = 0.0142973065;
    CURVE_IN_V[320] = 2.7703712;  CURVE_OUT_V[320] = 0.012885683;
    CURVE_IN_V[321] = 2.77902861;  CURVE_OUT_V[321] = 0.0115628042;
    CURVE_IN_V[322] = 2.78768602;  CURVE_OUT_V[322] = 0.0103289435;
    CURVE_IN_V[323] = 2.79634343;  CURVE_OUT_V[323] = 0.00918391248;
    CURVE_IN_V[324] = 2.80500084;  CURVE_OUT_V[324] = 0.00812700296;
    CURVE_IN_V[325] = 2.81365825;  CURVE_OUT_V[325] = 0.00715694114;
    CURVE_IN_V[326] = 2.82231566;  CURVE_OUT_V[326] = 0.00627185691;
    CURVE_IN_V[327] = 2.83097307;  CURVE_OUT_V[327] = 0.00546927266;
    CURVE_IN_V[328] = 2.83963048;  CURVE_OUT_V[328] = 0.00474611401;
    CURVE_IN_V[329] = 2.84828789;  CURVE_OUT_V[329] = 0.00409874424;
    CURVE_IN_V[330] = 2.8569453;  CURVE_OUT_V[330] = 0.0035230223;
    CURVE_IN_V[331] = 2.86560271;  CURVE_OUT_V[331] = 0.00301438238;
    CURVE_IN_V[332] = 2.87426012;  CURVE_OUT_V[332] = 0.00256793145;
    CURVE_IN_V[333] = 2.88291753;  CURVE_OUT_V[333] = 0.00217855931;
    CURVE_IN_V[334] = 2.89157494;  CURVE_OUT_V[334] = 0.00184105471;
    CURVE_IN_V[335] = 2.90023235;  CURVE_OUT_V[335] = 0.00155022045;
    CURVE_IN_V[336] = 2.90888976;  CURVE_OUT_V[336] = 0.00130098075;
    CURVE_IN_V[337] = 2.91754717;  CURVE_OUT_V[337] = 0.00108847492;
    CURVE_IN_V[338] = 2.92620458;  CURVE_OUT_V[338] = 0.000908133144;
    CURVE_IN_V[339] = 2.93486199;  CURVE_OUT_V[339] = 0.000755731827;
    CURVE_IN_V[340] = 2.9435194;  CURVE_OUT_V[340] = 0.000627428112;
    CURVE_IN_V[341] = 2.95217681;  CURVE_OUT_V[341] = 0.000519774871;
    CURVE_IN_V[342] = 2.96083422;  CURVE_OUT_V[342] = 0.000429718829;
    CURVE_IN_V[343] = 2.96949163;  CURVE_OUT_V[343] = 0.000354585323;
    CURVE_IN_V[344] = 2.97814904;  CURVE_OUT_V[344] = 0.00029205349;
    CURVE_IN_V[345] = 2.98680645;  CURVE_OUT_V[345] = 0.000240125467;
    CURVE_IN_V[346] = 2.99546386;  CURVE_OUT_V[346] = 0.00019709273;
    CURVE_IN_V[347] = 3.00412127;  CURVE_OUT_V[347] = 0.000161502005;
    CURVE_IN_V[348] = 3.01277868;  CURVE_OUT_V[348] = 0.000132122482;
    CURVE_IN_V[349] = 3.02143609;  CURVE_OUT_V[349] = 0.00010791543;
    CURVE_IN_V[350] = 3.0300935;  CURVE_OUT_V[350] = 8.80067814e-05;
    CURVE_IN_V[351] = 3.03875091;  CURVE_OUT_V[351] = 7.16628889e-05;
    CURVE_IN_V[352] = 3.04740832;  CURVE_OUT_V[352] = 5.82693667e-05;
    CURVE_IN_V[353] = 3.05606573;  CURVE_OUT_V[353] = 4.73128163e-05;
    CURVE_IN_V[354] = 3.06472314;  CURVE_OUT_V[354] = 3.83651398e-05;
    CURVE_IN_V[355] = 3.07338055;  CURVE_OUT_V[355] = 3.10701328e-05;
    CURVE_IN_V[356] = 3.08203796;  CURVE_OUT_V[356] = 2.51320582e-05;
    CURVE_IN_V[357] = 3.09069537;  CURVE_OUT_V[357] = 2.03059278e-05;
    CURVE_IN_V[358] = 3.09935278;  CURVE_OUT_V[358] = 1.63892508e-05;
    CURVE_IN_V[359] = 3.10801019;  CURVE_OUT_V[359] = 1.32150403e-05;
    CURVE_IN_V[360] = 3.1166676;  CURVE_OUT_V[360] = 1.06458972e-05;
    CURVE_IN_V[361] = 3.12532501;  CURVE_OUT_V[361] = 8.56901653e-06;
    CURVE_IN_V[362] = 3.13398242;  CURVE_OUT_V[362] = 6.89198339e-06;
    CURVE_IN_V[363] = 3.14263983;  CURVE_OUT_V[363] = 5.53924365e-06;
    CURVE_IN_V[364] = 3.15129724;  CURVE_OUT_V[364] = 4.44914916e-06;
    CURVE_IN_V[365] = 3.15995465;  CURVE_OUT_V[365] = 3.57149205e-06;
    CURVE_IN_V[366] = 3.16861206;  CURVE_OUT_V[366] = 2.86545341e-06;
    CURVE_IN_V[367] = 3.17726947;  CURVE_OUT_V[367] = 2.2979019e-06;
    CURVE_IN_V[368] = 3.18592688;  CURVE_OUT_V[368] = 1.84198689e-06;
    CURVE_IN_V[369] = 3.19458429;  CURVE_OUT_V[369] = 1.47597856e-06;
    CURVE_IN_V[370] = 3.2032417;  CURVE_OUT_V[370] = 1.1823141e-06;
    CURVE_IN_V[371] = 3.21189911;  CURVE_OUT_V[371] = 9.46815591e-07;
    CURVE_IN_V[372] = 3.22055652;  CURVE_OUT_V[372] = 7.5805016e-07;
    CURVE_IN_V[373] = 3.22921393;  CURVE_OUT_V[373] = 6.06807666e-07;
    CURVE_IN_V[374] = 3.23787134;  CURVE_OUT_V[374] = 4.85675326e-07;
    CURVE_IN_V[375] = 3.24652875;  CURVE_OUT_V[375] = 3.88691878e-07;
    CURVE_IN_V[376] = 3.25518616;  CURVE_OUT_V[376] = 3.11066944e-07;
    CURVE_IN_V[377] = 3.26384357;  CURVE_OUT_V[377] = 2.48953656e-07;
    CURVE_IN_V[378] = 3.27250098;  CURVE_OUT_V[378] = 1.99264715e-07;
    CURVE_IN_V[379] = 3.28115839;  CURVE_OUT_V[379] = 1.59523781e-07;
    CURVE_IN_V[380] = 3.2898158;  CURVE_OUT_V[380] = 1.27745558e-07;
    CURVE_IN_V[381] = 3.29847321;  CURVE_OUT_V[381] = 1.02339134e-07;
    CURVE_IN_V[382] = 3.30713062;  CURVE_OUT_V[382] = 8.20301541e-08;
    CURVE_IN_V[383] = 3.31578803;  CURVE_OUT_V[383] = 6.57981972e-08;
    CURVE_IN_V[384] = 3.32444544;  CURVE_OUT_V[384] = 5.28264444e-08;
    CURVE_IN_V[385] = 3.33310285;  CURVE_OUT_V[385] = 4.24612463e-08;
    CURVE_IN_V[386] = 3.34176026;  CURVE_OUT_V[386] = 3.41796619e-08;
    CURVE_IN_V[387] = 3.35041767;  CURVE_OUT_V[387] = 2.75634221e-08;
    CURVE_IN_V[388] = 3.35907508;  CURVE_OUT_V[388] = 2.22780469e-08;
    CURVE_IN_V[389] = 3.36773249;  CURVE_OUT_V[389] = 1.80561117e-08;
    CURVE_IN_V[390] = 3.3763899;  CURVE_OUT_V[390] = 1.46838392e-08;
    CURVE_IN_V[391] = 3.38504731;  CURVE_OUT_V[391] = 1.19903637e-08;
    CURVE_IN_V[392] = 3.39370472;  CURVE_OUT_V[392] = 9.83913553e-09;
    CURVE_IN_V[393] = 3.40236213;  CURVE_OUT_V[393] = 8.12104195e-09;
    CURVE_IN_V[394] = 3.41101954;  CURVE_OUT_V[394] = 6.74890352e-09;
    CURVE_IN_V[395] = 3.41967695;  CURVE_OUT_V[395] = 5.65307281e-09;
    CURVE_IN_V[396] = 3.42833436;  CURVE_OUT_V[396] = 4.77791133e-09;
    CURVE_IN_V[397] = 3.43699177;  CURVE_OUT_V[397] = 4.07897712e-09;
    CURVE_IN_V[398] = 3.44564918;  CURVE_OUT_V[398] = 3.52077284e-09;
    CURVE_IN_V[399] = 3.45430659;  CURVE_OUT_V[399] = 3.07494725e-09;
    CURVE_IN_V[400] = 3.462964;  CURVE_OUT_V[400] = 2.71885887e-09;
    curve_loaded = 1'b1;
  endfunction

endmodule

// NOTES
//
// NOTE 1. Load. The output drives C_LOAD_F farads to ground. Its default,
//         199.6 fF, is the load on net aout at instance ro_vco/xinv12 of the
//         parent netlist: explicit capacitance 200 fF (cout 200 fF). It was
//         measured in ngspice with those cards alone on the node, the node
//         driven rail to rail and back by a ramp of 208.6 ps 10%-90%, as
//         (charge in on the rise - charge in on the fall) / (2 x swing),
//         which cancels static conduction. Override per instance, e.g.
//         #(.C_LOAD_F(3.992e-13)) for twice the default; 0.0 is the block's
//         own deck with nothing attached.
//
// NOTE 2. Supply. The supply, ground and body pins are not read. Delay, time
//         constant and rails were measured at the deck's own supply and hold
//         only there.
//
// NOTE 3. Threshold and rails. V_HIGH and V_LOW are the static curve's values
//         at the two ends of the characterized input range. V_THRESHOLD is
//         the input where the curve crosses V_MID = (V_HIGH + V_LOW)/2, so
//         the input threshold and the output midpoint describe the same point
//         of the same measurement.
//
// NOTE 4. Delay table. Each entry is one ngspice transient: the input ramps
//         linearly across its range with the given 10%-90% time, and T_PD
//         runs from the input crossing V_THRESHOLD to the output crossing
//         V_MID. RISE and FALL name the output's direction. TAU is the
//         output's 20%-80% time divided by ln(4), the time constant of an
//         exponential with the same 20%-80% time. Between entries both are
//         interpolated linearly in log(slew), the spacing they were measured
//         at; outside the table they are held at the nearest end and a
//         warning is given once.
//
// NOTE 5. Output transition. The output follows an exponential with time
//         constant TAU toward the new rail, started at t_cross + T_PD -
//         TAU*ln(2) so that it crosses V_MID exactly T_PD after the input
//         crossing. It is written as N_LEVELS = 8 equal voltage steps, each
//         taken when the exponential reaches the step's lower boundary, and
//         one boundary is V_MID: the output's own midpoint crossing is at the
//         measured delay with no quantization. A testbench sampling every
//         9.77 ps and interpolating sees that crossing within 2.0 ps of an
//         ideal exponential at 8 levels (3.2 ps at 4, 1.7 ps at 16), so more
//         steps buy little; each step is one wake-up.
//
// NOTE 6. Input crossing. The input arrives as events. The crossing time and
//         the slew come from the straight line through the last two events
//         when they are at most T_JOIN_S apart (the slowest characterized
//         ramp); a sampled linear ramp is then reconstructed exactly. A wider
//         gap is a step: the crossing is the current event and the slew is
//         zero, which the table clamps.
//
// NOTE 7. Settling. Each edge ends on static_curve(input), and an input
//         change that does not cross V_THRESHOLD sets the output to
//         static_curve(input) once the input has been quiet for T_QUIET_S
//         (521.9 ps, the longest edge in the table). The DC transfer is
//         therefore the measured one, while an input ramping toward the
//         threshold keeps postponing the update and the output does not move
//         ahead of its delay.
//
// NOTE 8. Load axis. Measured at 0 fF, 99.8 fF, 199.6 fF, 399.2 fF, 798.4 fF,
//         that is 0, 0.5, 1, 2, 4 times the default: zero is the unloaded
//         deck, and 0.5x to 4x spans a factor of 8 around the default for an
//         instance whose fan-out differs from the one measured. Between
//         points delay and time constant are interpolated linearly in load:
//         predicting each interior point from its neighbours, the worst error
//         is 7.88 ps linear in load and 73.2 ps linear in log(load). Outside
//         the axis C_LOAD_F is held at the nearest end and a warning is given
//         once.
//
// NOTE 9. Table storage. The tables are variables set by their initializers
//         and never written, rather than localparam arrays, because some
//         simulators read real parameter arrays as zero inside an
//         instantiated module. The per-slew rows at C_LOAD_F are computed
//         from them once, at time zero, so an edge costs the same as in a 1-D
//         table.
//
// NOTE 10. Inertial delay. Every crossing starts a new plan and stops any
//          running edge. An input that crosses back before the pending edge
//          completes therefore cancels it, and a pulse shorter than the delay
//          never reaches the output.
//
// NOTE 11. DC transfer table. The measured static curve on 401 points uniform
//          in input volts, interpolated linearly and clamped at the
//          characterized range. It is loaded by static_curve() on first use,
//          so no time-zero ordering between processes is assumed.
//
// NOTE 12. Monotone steps. A step that would move the output away from the
//          edge's target is skipped, so an edge that starts from a partly
//          moved output continues from where the output is.
//
// NOTE 13. Event-driven. Nothing runs between input events except a sleeping
//          edge or settle process; an edge wakes 9 times. Time zero is the
//          operating point, where the output is the static curve's value.
//
// NOTE 14. Slow inputs. Where T_PD is shorter than TAU*ln(2) the exponential
//          would start before the crossing; the steps already due are written
//          at the crossing.
