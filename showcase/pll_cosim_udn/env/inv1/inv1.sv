`timescale 1fs/1fs
// inv1: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 334.3 ps rising, 221.2 ps falling), 0.5x..2x.
// Load: C_LOAD_F, default 40.67 fF measured in the parent netlist (see NOTE 2).
// Supply, ground and body pins are declared but not read (see NOTE 3).
// Time: purely event-driven (10 PWL segments, max deviation 0.477% <= 0.5% of swing, exact T_PD at 50%) (see NOTE 1).

module inv1 #(
  parameter real C_LOAD_F = 4.067e-14  // F, output load (see NOTE 1)
) (
  input  s2r_nets_pkg::s2r_v dd_v,   // unused: not a signal path for this block: the model is from in to out
  input  s2r_nets_pkg::s2r_v ss_v,   // unused: not a signal path for this block: the model is from in to out
  input  s2r_nets_pkg::s2r_v sub_v,   // unused: not a signal path for this block: the model is from in to out
  input  s2r_nets_pkg::s2r_v well_v,   // unused: not a signal path for this block: the model is from in to out
  input  s2r_nets_pkg::s2r_v in_v,
  output wreal               out_v
);

  // A procedure cannot assign a net: the logic writes out_v__d and this assign drives out_v.
  real out_v__d;
  assign out_v = out_v__d;

  // Switching point and rails, from the measured static curve (see NOTE 4)
  localparam real V_THRESHOLD = 1.750094218;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999946;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 4.49987803e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999732;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.8411968;  // V, 10%-90% of the characterized input range, 0.0..3.551496 V

  // Edge timing by input slew (see NOTE 5)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;            // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;   // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 8.358272146e-10;  // s, longest input-event gap read as one ramp (see NOTE 6)
  localparam real T_QUIET_S       = 9.303574167e-10;  // s, settle delay for a change that does not cross (see NOTE 7)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Load axis (see NOTE 8)
  localparam int  N_LOAD    = 5;  // table entries

  // Slew x load tables, set by their initializers and never written (see NOTE 9)
  real SLEW_S [0:N_SLEW-1] = '{1.106070034e-10, 1.734357383e-10, 2.719534424e-10, 4.26432727e-10, 6.686617717e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 2.033e-14, 4.067e-14, 8.134e-14, 1.627e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.382712024e-11, 3.920938582e-11, 4.531359726e-11, 5.212133584e-11, 5.954604119e-11},
    '{6.616356419e-11, 7.824441437e-11, 9.286458645e-11, 1.098326776e-10, 1.292366878e-10},
    '{9.07181731e-11, 1.05937177e-10, 1.259918761e-10, 1.503351087e-10, 1.78653145e-10},
    '{1.40251626e-10, 1.54728036e-10, 1.785106045e-10, 2.129392584e-10, 2.550633589e-10},
    '{2.400193455e-10, 2.537808538e-10, 2.762913256e-10, 3.131571816e-10, 3.712745549e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.115099685e-11, 4.55941494e-11, 5.129845981e-11, 5.802228842e-11, 6.55686449e-11},
    '{8.918760254e-11, 9.858008588e-11, 1.096717324e-10, 1.244110048e-10, 1.429619721e-10},
    '{1.33467671e-10, 1.425531968e-10, 1.580017937e-10, 1.768893834e-10, 2.015480613e-10},
    '{2.227048878e-10, 2.306073451e-10, 2.448481376e-10, 2.69924924e-10, 3.030729521e-10},
    '{4.016711847e-10, 4.08646664e-10, 4.209738351e-10, 4.428260638e-10, 4.811607727e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.444789084e-11, 3.273097086e-11, 4.453823134e-11, 6.13587701e-11, 8.547481892e-11},
    '{4.398256104e-11, 5.326720559e-11, 6.827166894e-11, 9.044786487e-11, 1.220044453e-10},
    '{6.691360359e-11, 7.316544489e-11, 8.705615142e-11, 1.109136863e-10, 1.463596817e-10},
    '{1.181525409e-10, 1.201763001e-10, 1.285319012e-10, 1.48445885e-10, 1.859340449e-10},
    '{2.245470267e-10, 2.245472691e-10, 2.258648406e-10, 2.358344413e-10, 2.629759348e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.907747557e-11, 3.53803388e-11, 4.577343474e-11, 6.131954465e-11, 8.392900708e-11},
    '{6.897190507e-11, 7.535326253e-11, 8.749216107e-11, 1.045542971e-10, 1.31972007e-10},
    '{1.12789571e-10, 1.166693033e-10, 1.260563125e-10, 1.445058246e-10, 1.721711466e-10},
    '{2.053241146e-10, 2.05392957e-10, 2.100623899e-10, 2.231560057e-10, 2.501634281e-10},
    '{3.909376904e-10, 3.909378126e-10, 3.909382789e-10, 3.949176302e-10, 4.120491329e-10}};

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

  // One output edge: N_SEGMENTS PWL segments crossing V_MID at t0_s + tau_s*LN2.
  task automatic run_edge(input int unsigned plan, input bit rising,
                          input real t0_s, input real tau_s);
    real v_from, v_to, t_seg_s, t_nxt_s, t_cur_s, v_k, v_nxt, v_now, dv_k;
    edge_active = 1'b1;
    v_from = rising ? V_LOW : V_HIGH;
    v_to   = rising ? V_HIGH : V_LOW;
    for (int j = 0; j < N_SEGMENTS; j++) begin
      t_seg_s = t0_s + tau_s * SEG_U[j];
      t_nxt_s = t0_s + tau_s * SEG_U[j+1];
      v_k     = v_from + (v_to - v_from) * SEG_Y[j];
      v_nxt   = v_from + (v_to - v_from) * SEG_Y[j+1];
      dv_k    = (t_nxt_s > t_seg_s) ? (v_nxt - v_k) / (t_nxt_s - t_seg_s) : 0.0;
      t_cur_s = $realtime / FS_PER_S;
      if (t_nxt_s <= t_cur_s) begin
        // Slow input: segment already elapsed before crossing (see NOTE 12).
        if (rising ? (v_nxt > out_v__d) : (v_nxt < out_v__d)) out_v__d = v_nxt;
        continue;
      end
      if (t_seg_s < t_cur_s) begin
        v_now = v_k + dv_k * (t_cur_s - t_seg_s);
        if (rising ? (v_now >= out_v__d) : (v_now <= out_v__d)) begin
          out_v__d = v_now;
        end else if (rising ? (v_nxt > out_v__d) : (v_nxt < out_v__d)) begin
        end
        continue;
      end
      wait_until(t_seg_s);
      if (plan != plan_id) return;
      // Segments never move the output away from v_to (see NOTE 13).
      if (rising ? (v_k >= out_v__d) : (v_k <= out_v__d)) begin
        out_v__d = v_k;
      end else if (rising ? (v_nxt > out_v__d) : (v_nxt < out_v__d)) begin
        t_cur_s = $realtime / FS_PER_S;
      end
    end
    wait_until(t0_s + tau_s * SEG_U[N_SEGMENTS]);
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
      // Time zero is the operating point (see NOTE 14).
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
      edge_active = 1'b1;
      // The exponential may start before the crossing (see NOTE 12).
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
  localparam real DOMAIN_HI  = 3.551496;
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
    CURVE_IN_V[  0] = 0.0;  CURVE_OUT_V[  0] = 3.29999946;
    CURVE_IN_V[  1] = 0.00887874;  CURVE_OUT_V[  1] = 3.29999933;
    CURVE_IN_V[  2] = 0.01775748;  CURVE_OUT_V[  2] = 3.29999916;
    CURVE_IN_V[  3] = 0.02663622;  CURVE_OUT_V[  3] = 3.29999895;
    CURVE_IN_V[  4] = 0.03551496;  CURVE_OUT_V[  4] = 3.2999987;
    CURVE_IN_V[  5] = 0.0443937;  CURVE_OUT_V[  5] = 3.29999837;
    CURVE_IN_V[  6] = 0.05327244;  CURVE_OUT_V[  6] = 3.29999798;
    CURVE_IN_V[  7] = 0.06215118;  CURVE_OUT_V[  7] = 3.29999748;
    CURVE_IN_V[  8] = 0.07102992;  CURVE_OUT_V[  8] = 3.29999686;
    CURVE_IN_V[  9] = 0.07990866;  CURVE_OUT_V[  9] = 3.2999961;
    CURVE_IN_V[ 10] = 0.0887874;  CURVE_OUT_V[ 10] = 3.29999515;
    CURVE_IN_V[ 11] = 0.09766614;  CURVE_OUT_V[ 11] = 3.29999397;
    CURVE_IN_V[ 12] = 0.10654488;  CURVE_OUT_V[ 12] = 3.29999251;
    CURVE_IN_V[ 13] = 0.11542362;  CURVE_OUT_V[ 13] = 3.29999071;
    CURVE_IN_V[ 14] = 0.12430236;  CURVE_OUT_V[ 14] = 3.29998848;
    CURVE_IN_V[ 15] = 0.1331811;  CURVE_OUT_V[ 15] = 3.29998572;
    CURVE_IN_V[ 16] = 0.14205984;  CURVE_OUT_V[ 16] = 3.29998233;
    CURVE_IN_V[ 17] = 0.15093858;  CURVE_OUT_V[ 17] = 3.29997814;
    CURVE_IN_V[ 18] = 0.15981732;  CURVE_OUT_V[ 18] = 3.299973;
    CURVE_IN_V[ 19] = 0.16869606;  CURVE_OUT_V[ 19] = 3.29996668;
    CURVE_IN_V[ 20] = 0.1775748;  CURVE_OUT_V[ 20] = 3.29995893;
    CURVE_IN_V[ 21] = 0.18645354;  CURVE_OUT_V[ 21] = 3.29994945;
    CURVE_IN_V[ 22] = 0.19533228;  CURVE_OUT_V[ 22] = 3.29993786;
    CURVE_IN_V[ 23] = 0.20421102;  CURVE_OUT_V[ 23] = 3.29992372;
    CURVE_IN_V[ 24] = 0.21308976;  CURVE_OUT_V[ 24] = 3.2999065;
    CURVE_IN_V[ 25] = 0.2219685;  CURVE_OUT_V[ 25] = 3.29988558;
    CURVE_IN_V[ 26] = 0.23084724;  CURVE_OUT_V[ 26] = 3.29986021;
    CURVE_IN_V[ 27] = 0.23972598;  CURVE_OUT_V[ 27] = 3.2998295;
    CURVE_IN_V[ 28] = 0.24860472;  CURVE_OUT_V[ 28] = 3.29979241;
    CURVE_IN_V[ 29] = 0.25748346;  CURVE_OUT_V[ 29] = 3.29974771;
    CURVE_IN_V[ 30] = 0.2663622;  CURVE_OUT_V[ 30] = 3.29969396;
    CURVE_IN_V[ 31] = 0.27524094;  CURVE_OUT_V[ 31] = 3.29962949;
    CURVE_IN_V[ 32] = 0.28411968;  CURVE_OUT_V[ 32] = 3.29955233;
    CURVE_IN_V[ 33] = 0.29299842;  CURVE_OUT_V[ 33] = 3.29946027;
    CURVE_IN_V[ 34] = 0.30187716;  CURVE_OUT_V[ 34] = 3.29935075;
    CURVE_IN_V[ 35] = 0.3107559;  CURVE_OUT_V[ 35] = 3.29922087;
    CURVE_IN_V[ 36] = 0.31963464;  CURVE_OUT_V[ 36] = 3.29906742;
    CURVE_IN_V[ 37] = 0.32851338;  CURVE_OUT_V[ 37] = 3.29888684;
    CURVE_IN_V[ 38] = 0.33739212;  CURVE_OUT_V[ 38] = 3.29867527;
    CURVE_IN_V[ 39] = 0.34627086;  CURVE_OUT_V[ 39] = 3.29842859;
    CURVE_IN_V[ 40] = 0.3551496;  CURVE_OUT_V[ 40] = 3.29814248;
    CURVE_IN_V[ 41] = 0.36402834;  CURVE_OUT_V[ 41] = 3.29781249;
    CURVE_IN_V[ 42] = 0.37290708;  CURVE_OUT_V[ 42] = 3.29743418;
    CURVE_IN_V[ 43] = 0.38178582;  CURVE_OUT_V[ 43] = 3.29700319;
    CURVE_IN_V[ 44] = 0.39066456;  CURVE_OUT_V[ 44] = 3.29651538;
    CURVE_IN_V[ 45] = 0.3995433;  CURVE_OUT_V[ 45] = 3.29596697;
    CURVE_IN_V[ 46] = 0.40842204;  CURVE_OUT_V[ 46] = 3.2953546;
    CURVE_IN_V[ 47] = 0.41730078;  CURVE_OUT_V[ 47] = 3.29467546;
    CURVE_IN_V[ 48] = 0.42617952;  CURVE_OUT_V[ 48] = 3.29392737;
    CURVE_IN_V[ 49] = 0.43505826;  CURVE_OUT_V[ 49] = 3.29310878;
    CURVE_IN_V[ 50] = 0.443937;  CURVE_OUT_V[ 50] = 3.29221883;
    CURVE_IN_V[ 51] = 0.45281574;  CURVE_OUT_V[ 51] = 3.29125731;
    CURVE_IN_V[ 52] = 0.46169448;  CURVE_OUT_V[ 52] = 3.29022463;
    CURVE_IN_V[ 53] = 0.47057322;  CURVE_OUT_V[ 53] = 3.28912177;
    CURVE_IN_V[ 54] = 0.47945196;  CURVE_OUT_V[ 54] = 3.2879502;
    CURVE_IN_V[ 55] = 0.4883307;  CURVE_OUT_V[ 55] = 3.28671177;
    CURVE_IN_V[ 56] = 0.49720944;  CURVE_OUT_V[ 56] = 3.28540869;
    CURVE_IN_V[ 57] = 0.50608818;  CURVE_OUT_V[ 57] = 3.28404335;
    CURVE_IN_V[ 58] = 0.51496692;  CURVE_OUT_V[ 58] = 3.28261833;
    CURVE_IN_V[ 59] = 0.52384566;  CURVE_OUT_V[ 59] = 3.28113626;
    CURVE_IN_V[ 60] = 0.5327244;  CURVE_OUT_V[ 60] = 3.27959978;
    CURVE_IN_V[ 61] = 0.54160314;  CURVE_OUT_V[ 61] = 3.27801149;
    CURVE_IN_V[ 62] = 0.55048188;  CURVE_OUT_V[ 62] = 3.27637389;
    CURVE_IN_V[ 63] = 0.55936062;  CURVE_OUT_V[ 63] = 3.27468934;
    CURVE_IN_V[ 64] = 0.56823936;  CURVE_OUT_V[ 64] = 3.27296007;
    CURVE_IN_V[ 65] = 0.5771181;  CURVE_OUT_V[ 65] = 3.27118812;
    CURVE_IN_V[ 66] = 0.58599684;  CURVE_OUT_V[ 66] = 3.26937538;
    CURVE_IN_V[ 67] = 0.59487558;  CURVE_OUT_V[ 67] = 3.26752351;
    CURVE_IN_V[ 68] = 0.60375432;  CURVE_OUT_V[ 68] = 3.26563404;
    CURVE_IN_V[ 69] = 0.61263306;  CURVE_OUT_V[ 69] = 3.26370829;
    CURVE_IN_V[ 70] = 0.6215118;  CURVE_OUT_V[ 70] = 3.26174742;
    CURVE_IN_V[ 71] = 0.63039054;  CURVE_OUT_V[ 71] = 3.25975242;
    CURVE_IN_V[ 72] = 0.63926928;  CURVE_OUT_V[ 72] = 3.25772414;
    CURVE_IN_V[ 73] = 0.64814802;  CURVE_OUT_V[ 73] = 3.2556633;
    CURVE_IN_V[ 74] = 0.65702676;  CURVE_OUT_V[ 74] = 3.25357048;
    CURVE_IN_V[ 75] = 0.6659055;  CURVE_OUT_V[ 75] = 3.25144613;
    CURVE_IN_V[ 76] = 0.67478424;  CURVE_OUT_V[ 76] = 3.24929063;
    CURVE_IN_V[ 77] = 0.68366298;  CURVE_OUT_V[ 77] = 3.24710423;
    CURVE_IN_V[ 78] = 0.69254172;  CURVE_OUT_V[ 78] = 3.24488711;
    CURVE_IN_V[ 79] = 0.70142046;  CURVE_OUT_V[ 79] = 3.24263937;
    CURVE_IN_V[ 80] = 0.7102992;  CURVE_OUT_V[ 80] = 3.24036105;
    CURVE_IN_V[ 81] = 0.71917794;  CURVE_OUT_V[ 81] = 3.23805212;
    CURVE_IN_V[ 82] = 0.72805668;  CURVE_OUT_V[ 82] = 3.23571248;
    CURVE_IN_V[ 83] = 0.73693542;  CURVE_OUT_V[ 83] = 3.23334201;
    CURVE_IN_V[ 84] = 0.74581416;  CURVE_OUT_V[ 84] = 3.23094052;
    CURVE_IN_V[ 85] = 0.7546929;  CURVE_OUT_V[ 85] = 3.22850779;
    CURVE_IN_V[ 86] = 0.76357164;  CURVE_OUT_V[ 86] = 3.22604357;
    CURVE_IN_V[ 87] = 0.77245038;  CURVE_OUT_V[ 87] = 3.22354756;
    CURVE_IN_V[ 88] = 0.78132912;  CURVE_OUT_V[ 88] = 3.22101944;
    CURVE_IN_V[ 89] = 0.79020786;  CURVE_OUT_V[ 89] = 3.21845887;
    CURVE_IN_V[ 90] = 0.7990866;  CURVE_OUT_V[ 90] = 3.21586546;
    CURVE_IN_V[ 91] = 0.80796534;  CURVE_OUT_V[ 91] = 3.21323882;
    CURVE_IN_V[ 92] = 0.81684408;  CURVE_OUT_V[ 92] = 3.21057852;
    CURVE_IN_V[ 93] = 0.82572282;  CURVE_OUT_V[ 93] = 3.2078841;
    CURVE_IN_V[ 94] = 0.83460156;  CURVE_OUT_V[ 94] = 3.20515511;
    CURVE_IN_V[ 95] = 0.8434803;  CURVE_OUT_V[ 95] = 3.20239104;
    CURVE_IN_V[ 96] = 0.85235904;  CURVE_OUT_V[ 96] = 3.19959138;
    CURVE_IN_V[ 97] = 0.86123778;  CURVE_OUT_V[ 97] = 3.19675559;
    CURVE_IN_V[ 98] = 0.87011652;  CURVE_OUT_V[ 98] = 3.19388312;
    CURVE_IN_V[ 99] = 0.87899526;  CURVE_OUT_V[ 99] = 3.19097337;
    CURVE_IN_V[100] = 0.887874;  CURVE_OUT_V[100] = 3.18802576;
    CURVE_IN_V[101] = 0.89675274;  CURVE_OUT_V[101] = 3.18503964;
    CURVE_IN_V[102] = 0.90563148;  CURVE_OUT_V[102] = 3.18201437;
    CURVE_IN_V[103] = 0.91451022;  CURVE_OUT_V[103] = 3.17894926;
    CURVE_IN_V[104] = 0.92338896;  CURVE_OUT_V[104] = 3.17584362;
    CURVE_IN_V[105] = 0.9322677;  CURVE_OUT_V[105] = 3.17269672;
    CURVE_IN_V[106] = 0.94114644;  CURVE_OUT_V[106] = 3.16950778;
    CURVE_IN_V[107] = 0.95002518;  CURVE_OUT_V[107] = 3.16627604;
    CURVE_IN_V[108] = 0.95890392;  CURVE_OUT_V[108] = 3.16300066;
    CURVE_IN_V[109] = 0.96778266;  CURVE_OUT_V[109] = 3.1596808;
    CURVE_IN_V[110] = 0.9766614;  CURVE_OUT_V[110] = 3.15631557;
    CURVE_IN_V[111] = 0.98554014;  CURVE_OUT_V[111] = 3.15290405;
    CURVE_IN_V[112] = 0.99441888;  CURVE_OUT_V[112] = 3.14944529;
    CURVE_IN_V[113] = 1.00329762;  CURVE_OUT_V[113] = 3.14593829;
    CURVE_IN_V[114] = 1.01217636;  CURVE_OUT_V[114] = 3.14238201;
    CURVE_IN_V[115] = 1.0210551;  CURVE_OUT_V[115] = 3.13877538;
    CURVE_IN_V[116] = 1.02993384;  CURVE_OUT_V[116] = 3.13511727;
    CURVE_IN_V[117] = 1.03881258;  CURVE_OUT_V[117] = 3.13140651;
    CURVE_IN_V[118] = 1.04769132;  CURVE_OUT_V[118] = 3.12764188;
    CURVE_IN_V[119] = 1.05657006;  CURVE_OUT_V[119] = 3.1238221;
    CURVE_IN_V[120] = 1.0654488;  CURVE_OUT_V[120] = 3.11994586;
    CURVE_IN_V[121] = 1.07432754;  CURVE_OUT_V[121] = 3.11601176;
    CURVE_IN_V[122] = 1.08320628;  CURVE_OUT_V[122] = 3.11201836;
    CURVE_IN_V[123] = 1.09208502;  CURVE_OUT_V[123] = 3.10796414;
    CURVE_IN_V[124] = 1.10096376;  CURVE_OUT_V[124] = 3.10384753;
    CURVE_IN_V[125] = 1.1098425;  CURVE_OUT_V[125] = 3.09966687;
    CURVE_IN_V[126] = 1.11872124;  CURVE_OUT_V[126] = 3.09542043;
    CURVE_IN_V[127] = 1.12759998;  CURVE_OUT_V[127] = 3.09110641;
    CURVE_IN_V[128] = 1.13647872;  CURVE_OUT_V[128] = 3.08672291;
    CURVE_IN_V[129] = 1.14535746;  CURVE_OUT_V[129] = 3.08226794;
    CURVE_IN_V[130] = 1.1542362;  CURVE_OUT_V[130] = 3.07773942;
    CURVE_IN_V[131] = 1.16311494;  CURVE_OUT_V[131] = 3.07313517;
    CURVE_IN_V[132] = 1.17199368;  CURVE_OUT_V[132] = 3.06845288;
    CURVE_IN_V[133] = 1.18087242;  CURVE_OUT_V[133] = 3.06369015;
    CURVE_IN_V[134] = 1.18975116;  CURVE_OUT_V[134] = 3.05884443;
    CURVE_IN_V[135] = 1.1986299;  CURVE_OUT_V[135] = 3.05391307;
    CURVE_IN_V[136] = 1.20750864;  CURVE_OUT_V[136] = 3.04889325;
    CURVE_IN_V[137] = 1.21638738;  CURVE_OUT_V[137] = 3.043782;
    CURVE_IN_V[138] = 1.22526612;  CURVE_OUT_V[138] = 3.03857619;
    CURVE_IN_V[139] = 1.23414486;  CURVE_OUT_V[139] = 3.03327254;
    CURVE_IN_V[140] = 1.2430236;  CURVE_OUT_V[140] = 3.02786754;
    CURVE_IN_V[141] = 1.25190234;  CURVE_OUT_V[141] = 3.0223575;
    CURVE_IN_V[142] = 1.26078108;  CURVE_OUT_V[142] = 3.01673851;
    CURVE_IN_V[143] = 1.26965982;  CURVE_OUT_V[143] = 3.01100643;
    CURVE_IN_V[144] = 1.27853856;  CURVE_OUT_V[144] = 3.00515684;
    CURVE_IN_V[145] = 1.2874173;  CURVE_OUT_V[145] = 2.99918507;
    CURVE_IN_V[146] = 1.29629604;  CURVE_OUT_V[146] = 2.99308615;
    CURVE_IN_V[147] = 1.30517478;  CURVE_OUT_V[147] = 2.98685475;
    CURVE_IN_V[148] = 1.31405352;  CURVE_OUT_V[148] = 2.98048521;
    CURVE_IN_V[149] = 1.32293226;  CURVE_OUT_V[149] = 2.97397148;
    CURVE_IN_V[150] = 1.331811;  CURVE_OUT_V[150] = 2.96730707;
    CURVE_IN_V[151] = 1.34068974;  CURVE_OUT_V[151] = 2.96048502;
    CURVE_IN_V[152] = 1.34956848;  CURVE_OUT_V[152] = 2.95349788;
    CURVE_IN_V[153] = 1.35844722;  CURVE_OUT_V[153] = 2.9463376;
    CURVE_IN_V[154] = 1.36732596;  CURVE_OUT_V[154] = 2.9389955;
    CURVE_IN_V[155] = 1.3762047;  CURVE_OUT_V[155] = 2.93146223;
    CURVE_IN_V[156] = 1.38508344;  CURVE_OUT_V[156] = 2.92372763;
    CURVE_IN_V[157] = 1.39396218;  CURVE_OUT_V[157] = 2.91578068;
    CURVE_IN_V[158] = 1.40284092;  CURVE_OUT_V[158] = 2.90760939;
    CURVE_IN_V[159] = 1.41171966;  CURVE_OUT_V[159] = 2.89920066;
    CURVE_IN_V[160] = 1.4205984;  CURVE_OUT_V[160] = 2.89054018;
    CURVE_IN_V[161] = 1.42947714;  CURVE_OUT_V[161] = 2.88161219;
    CURVE_IN_V[162] = 1.43835588;  CURVE_OUT_V[162] = 2.87239937;
    CURVE_IN_V[163] = 1.44723462;  CURVE_OUT_V[163] = 2.86288254;
    CURVE_IN_V[164] = 1.45611336;  CURVE_OUT_V[164] = 2.85304042;
    CURVE_IN_V[165] = 1.4649921;  CURVE_OUT_V[165] = 2.84284929;
    CURVE_IN_V[166] = 1.47387084;  CURVE_OUT_V[166] = 2.83228257;
    CURVE_IN_V[167] = 1.48274958;  CURVE_OUT_V[167] = 2.82131037;
    CURVE_IN_V[168] = 1.49162832;  CURVE_OUT_V[168] = 2.80989883;
    CURVE_IN_V[169] = 1.50050706;  CURVE_OUT_V[169] = 2.79800941;
    CURVE_IN_V[170] = 1.5093858;  CURVE_OUT_V[170] = 2.78559796;
    CURVE_IN_V[171] = 1.51826454;  CURVE_OUT_V[171] = 2.77261348;
    CURVE_IN_V[172] = 1.52714328;  CURVE_OUT_V[172] = 2.75899663;
    CURVE_IN_V[173] = 1.53602202;  CURVE_OUT_V[173] = 2.74467771;
    CURVE_IN_V[174] = 1.54490076;  CURVE_OUT_V[174] = 2.72957405;
    CURVE_IN_V[175] = 1.5537795;  CURVE_OUT_V[175] = 2.71358646;
    CURVE_IN_V[176] = 1.56265824;  CURVE_OUT_V[176] = 2.69659446;
    CURVE_IN_V[177] = 1.57153698;  CURVE_OUT_V[177] = 2.67844959;
    CURVE_IN_V[178] = 1.58041572;  CURVE_OUT_V[178] = 2.65896607;
    CURVE_IN_V[179] = 1.58929446;  CURVE_OUT_V[179] = 2.63790738;
    CURVE_IN_V[180] = 1.5981732;  CURVE_OUT_V[180] = 2.61496712;
    CURVE_IN_V[181] = 1.60705194;  CURVE_OUT_V[181] = 2.58974181;
    CURVE_IN_V[182] = 1.61593068;  CURVE_OUT_V[182] = 2.56169504;
    CURVE_IN_V[183] = 1.62480942;  CURVE_OUT_V[183] = 2.53012058;
    CURVE_IN_V[184] = 1.63368816;  CURVE_OUT_V[184] = 2.49414224;
    CURVE_IN_V[185] = 1.6425669;  CURVE_OUT_V[185] = 2.45285356;
    CURVE_IN_V[186] = 1.65144564;  CURVE_OUT_V[186] = 2.40570102;
    CURVE_IN_V[187] = 1.66032438;  CURVE_OUT_V[187] = 2.35286073;
    CURVE_IN_V[188] = 1.66920312;  CURVE_OUT_V[188] = 2.29507301;
    CURVE_IN_V[189] = 1.67808186;  CURVE_OUT_V[189] = 2.23315972;
    CURVE_IN_V[190] = 1.6869606;  CURVE_OUT_V[190] = 2.16781049;
    CURVE_IN_V[191] = 1.69583934;  CURVE_OUT_V[191] = 2.09960362;
    CURVE_IN_V[192] = 1.70471808;  CURVE_OUT_V[192] = 2.02906049;
    CURVE_IN_V[193] = 1.71359682;  CURVE_OUT_V[193] = 1.95667648;
    CURVE_IN_V[194] = 1.72247556;  CURVE_OUT_V[194] = 1.8829336;
    CURVE_IN_V[195] = 1.7313543;  CURVE_OUT_V[195] = 1.80830481;
    CURVE_IN_V[196] = 1.74023304;  CURVE_OUT_V[196] = 1.73325566;
    CURVE_IN_V[197] = 1.74911178;  CURVE_OUT_V[197] = 1.65824524;
    CURVE_IN_V[198] = 1.75799052;  CURVE_OUT_V[198] = 1.58372682;
    CURVE_IN_V[199] = 1.76686926;  CURVE_OUT_V[199] = 1.51014794;
    CURVE_IN_V[200] = 1.775748;  CURVE_OUT_V[200] = 1.4379491;
    CURVE_IN_V[201] = 1.78462674;  CURVE_OUT_V[201] = 1.36756035;
    CURVE_IN_V[202] = 1.79350548;  CURVE_OUT_V[202] = 1.29939524;
    CURVE_IN_V[203] = 1.80238422;  CURVE_OUT_V[203] = 1.23384169;
    CURVE_IN_V[204] = 1.81126296;  CURVE_OUT_V[204] = 1.17125012;
    CURVE_IN_V[205] = 1.8201417;  CURVE_OUT_V[205] = 1.11191986;
    CURVE_IN_V[206] = 1.82902044;  CURVE_OUT_V[206] = 1.05608565;
    CURVE_IN_V[207] = 1.83789918;  CURVE_OUT_V[207] = 1.00390693;
    CURVE_IN_V[208] = 1.84677792;  CURVE_OUT_V[208] = 0.955462568;
    CURVE_IN_V[209] = 1.85565666;  CURVE_OUT_V[209] = 0.910752771;
    CURVE_IN_V[210] = 1.8645354;  CURVE_OUT_V[210] = 0.86970575;
    CURVE_IN_V[211] = 1.87341414;  CURVE_OUT_V[211] = 0.832180167;
    CURVE_IN_V[212] = 1.88229288;  CURVE_OUT_V[212] = 0.797956565;
    CURVE_IN_V[213] = 1.89117162;  CURVE_OUT_V[213] = 0.76673306;
    CURVE_IN_V[214] = 1.90005036;  CURVE_OUT_V[214] = 0.738151828;
    CURVE_IN_V[215] = 1.9089291;  CURVE_OUT_V[215] = 0.711849113;
    CURVE_IN_V[216] = 1.91780784;  CURVE_OUT_V[216] = 0.687495602;
    CURVE_IN_V[217] = 1.92668658;  CURVE_OUT_V[217] = 0.66481252;
    CURVE_IN_V[218] = 1.93556532;  CURVE_OUT_V[218] = 0.643570794;
    CURVE_IN_V[219] = 1.94444406;  CURVE_OUT_V[219] = 0.623583664;
    CURVE_IN_V[220] = 1.9533228;  CURVE_OUT_V[220] = 0.604698394;
    CURVE_IN_V[221] = 1.96220154;  CURVE_OUT_V[221] = 0.5867891;
    CURVE_IN_V[222] = 1.97108028;  CURVE_OUT_V[222] = 0.569751041;
    CURVE_IN_V[223] = 1.97995902;  CURVE_OUT_V[223] = 0.553496218;
    CURVE_IN_V[224] = 1.98883776;  CURVE_OUT_V[224] = 0.537949997;
    CURVE_IN_V[225] = 1.9977165;  CURVE_OUT_V[225] = 0.523048531;
    CURVE_IN_V[226] = 2.00659524;  CURVE_OUT_V[226] = 0.508736751;
    CURVE_IN_V[227] = 2.01547398;  CURVE_OUT_V[227] = 0.494966814;
    CURVE_IN_V[228] = 2.02435272;  CURVE_OUT_V[228] = 0.481696869;
    CURVE_IN_V[229] = 2.03323146;  CURVE_OUT_V[229] = 0.46889008;
    CURVE_IN_V[230] = 2.0421102;  CURVE_OUT_V[230] = 0.456513846;
    CURVE_IN_V[231] = 2.05098894;  CURVE_OUT_V[231] = 0.444539158;
    CURVE_IN_V[232] = 2.05986768;  CURVE_OUT_V[232] = 0.432940086;
    CURVE_IN_V[233] = 2.06874642;  CURVE_OUT_V[233] = 0.421693347;
    CURVE_IN_V[234] = 2.07762516;  CURVE_OUT_V[234] = 0.410777955;
    CURVE_IN_V[235] = 2.0865039;  CURVE_OUT_V[235] = 0.400174917;
    CURVE_IN_V[236] = 2.09538264;  CURVE_OUT_V[236] = 0.389866992;
    CURVE_IN_V[237] = 2.10426138;  CURVE_OUT_V[237] = 0.379838473;
    CURVE_IN_V[238] = 2.11314012;  CURVE_OUT_V[238] = 0.370075014;
    CURVE_IN_V[239] = 2.12201886;  CURVE_OUT_V[239] = 0.360563471;
    CURVE_IN_V[240] = 2.1308976;  CURVE_OUT_V[240] = 0.35129177;
    CURVE_IN_V[241] = 2.13977634;  CURVE_OUT_V[241] = 0.342248799;
    CURVE_IN_V[242] = 2.14865508;  CURVE_OUT_V[242] = 0.333424302;
    CURVE_IN_V[243] = 2.15753382;  CURVE_OUT_V[243] = 0.324808795;
    CURVE_IN_V[244] = 2.16641256;  CURVE_OUT_V[244] = 0.316393493;
    CURVE_IN_V[245] = 2.1752913;  CURVE_OUT_V[245] = 0.30817024;
    CURVE_IN_V[246] = 2.18417004;  CURVE_OUT_V[246] = 0.300131452;
    CURVE_IN_V[247] = 2.19304878;  CURVE_OUT_V[247] = 0.292270068;
    CURVE_IN_V[248] = 2.20192752;  CURVE_OUT_V[248] = 0.284579498;
    CURVE_IN_V[249] = 2.21080626;  CURVE_OUT_V[249] = 0.27705359;
    CURVE_IN_V[250] = 2.219685;  CURVE_OUT_V[250] = 0.269686585;
    CURVE_IN_V[251] = 2.22856374;  CURVE_OUT_V[251] = 0.262473094;
    CURVE_IN_V[252] = 2.23744248;  CURVE_OUT_V[252] = 0.25540806;
    CURVE_IN_V[253] = 2.24632122;  CURVE_OUT_V[253] = 0.248486739;
    CURVE_IN_V[254] = 2.25519996;  CURVE_OUT_V[254] = 0.241704672;
    CURVE_IN_V[255] = 2.2640787;  CURVE_OUT_V[255] = 0.235057666;
    CURVE_IN_V[256] = 2.27295744;  CURVE_OUT_V[256] = 0.228541775;
    CURVE_IN_V[257] = 2.28183618;  CURVE_OUT_V[257] = 0.222153283;
    CURVE_IN_V[258] = 2.29071492;  CURVE_OUT_V[258] = 0.215888692;
    CURVE_IN_V[259] = 2.29959366;  CURVE_OUT_V[259] = 0.209744705;
    CURVE_IN_V[260] = 2.3084724;  CURVE_OUT_V[260] = 0.20371822;
    CURVE_IN_V[261] = 2.31735114;  CURVE_OUT_V[261] = 0.197806324;
    CURVE_IN_V[262] = 2.32622988;  CURVE_OUT_V[262] = 0.19200629;
    CURVE_IN_V[263] = 2.33510862;  CURVE_OUT_V[263] = 0.186315589;
    CURVE_IN_V[264] = 2.34398736;  CURVE_OUT_V[264] = 0.180731909;
    CURVE_IN_V[265] = 2.3528661;  CURVE_OUT_V[265] = 0.175253216;
    CURVE_IN_V[266] = 2.36174484;  CURVE_OUT_V[266] = 0.169877865;
    CURVE_IN_V[267] = 2.37062358;  CURVE_OUT_V[267] = 0.164604791;
    CURVE_IN_V[268] = 2.37950232;  CURVE_OUT_V[268] = 0.159433666;
    CURVE_IN_V[269] = 2.38838106;  CURVE_OUT_V[269] = 0.154364398;
    CURVE_IN_V[270] = 2.3972598;  CURVE_OUT_V[270] = 0.149395475;
    CURVE_IN_V[271] = 2.40613854;  CURVE_OUT_V[271] = 0.144523292;
    CURVE_IN_V[272] = 2.41501728;  CURVE_OUT_V[272] = 0.139743801;
    CURVE_IN_V[273] = 2.42389602;  CURVE_OUT_V[273] = 0.135053762;
    CURVE_IN_V[274] = 2.43277476;  CURVE_OUT_V[274] = 0.130450754;
    CURVE_IN_V[275] = 2.4416535;  CURVE_OUT_V[275] = 0.125932877;
    CURVE_IN_V[276] = 2.45053224;  CURVE_OUT_V[276] = 0.121498546;
    CURVE_IN_V[277] = 2.45941098;  CURVE_OUT_V[277] = 0.117146377;
    CURVE_IN_V[278] = 2.46828972;  CURVE_OUT_V[278] = 0.112875133;
    CURVE_IN_V[279] = 2.47716846;  CURVE_OUT_V[279] = 0.108683691;
    CURVE_IN_V[280] = 2.4860472;  CURVE_OUT_V[280] = 0.104571023;
    CURVE_IN_V[281] = 2.49492594;  CURVE_OUT_V[281] = 0.100536194;
    CURVE_IN_V[282] = 2.50380468;  CURVE_OUT_V[282] = 0.0965783528;
    CURVE_IN_V[283] = 2.51268342;  CURVE_OUT_V[283] = 0.0926967298;
    CURVE_IN_V[284] = 2.52156216;  CURVE_OUT_V[284] = 0.0888906395;
    CURVE_IN_V[285] = 2.5304409;  CURVE_OUT_V[285] = 0.0851594805;
    CURVE_IN_V[286] = 2.53931964;  CURVE_OUT_V[286] = 0.0815027374;
    CURVE_IN_V[287] = 2.54819838;  CURVE_OUT_V[287] = 0.0779199848;
    CURVE_IN_V[288] = 2.55707712;  CURVE_OUT_V[288] = 0.0744108908;
    CURVE_IN_V[289] = 2.56595586;  CURVE_OUT_V[289] = 0.0709752216;
    CURVE_IN_V[290] = 2.5748346;  CURVE_OUT_V[290] = 0.0676128472;
    CURVE_IN_V[291] = 2.58371334;  CURVE_OUT_V[291] = 0.0643237468;
    CURVE_IN_V[292] = 2.59259208;  CURVE_OUT_V[292] = 0.0611080152;
    CURVE_IN_V[293] = 2.60147082;  CURVE_OUT_V[293] = 0.0579658694;
    CURVE_IN_V[294] = 2.61034956;  CURVE_OUT_V[294] = 0.0548976554;
    CURVE_IN_V[295] = 2.6192283;  CURVE_OUT_V[295] = 0.0519038542;
    CURVE_IN_V[296] = 2.62810704;  CURVE_OUT_V[296] = 0.0489850884;
    CURVE_IN_V[297] = 2.63698578;  CURVE_OUT_V[297] = 0.0461421276;
    CURVE_IN_V[298] = 2.64586452;  CURVE_OUT_V[298] = 0.0433758919;
    CURVE_IN_V[299] = 2.65474326;  CURVE_OUT_V[299] = 0.0406874548;
    CURVE_IN_V[300] = 2.663622;  CURVE_OUT_V[300] = 0.0380780427;
    CURVE_IN_V[301] = 2.67250074;  CURVE_OUT_V[301] = 0.035549032;
    CURVE_IN_V[302] = 2.68137948;  CURVE_OUT_V[302] = 0.0331019418;
    CURVE_IN_V[303] = 2.69025822;  CURVE_OUT_V[303] = 0.0307384217;
    CURVE_IN_V[304] = 2.69913696;  CURVE_OUT_V[304] = 0.0284602345;
    CURVE_IN_V[305] = 2.7080157;  CURVE_OUT_V[305] = 0.0262692309;
    CURVE_IN_V[306] = 2.71689444;  CURVE_OUT_V[306] = 0.0241673184;
    CURVE_IN_V[307] = 2.72577318;  CURVE_OUT_V[307] = 0.0221564201;
    CURVE_IN_V[308] = 2.73465192;  CURVE_OUT_V[308] = 0.0202384258;
    CURVE_IN_V[309] = 2.74353066;  CURVE_OUT_V[309] = 0.0184151341;
    CURVE_IN_V[310] = 2.7524094;  CURVE_OUT_V[310] = 0.0166881855;
    CURVE_IN_V[311] = 2.76128814;  CURVE_OUT_V[311] = 0.0150589885;
    CURVE_IN_V[312] = 2.77016688;  CURVE_OUT_V[312] = 0.0135286399;
    CURVE_IN_V[313] = 2.77904562;  CURVE_OUT_V[313] = 0.0120978419;
    CURVE_IN_V[314] = 2.78792436;  CURVE_OUT_V[314] = 0.0107668202;
    CURVE_IN_V[315] = 2.7968031;  CURVE_OUT_V[315] = 0.0095352464;
    CURVE_IN_V[316] = 2.80568184;  CURVE_OUT_V[316] = 0.00840217064;
    CURVE_IN_V[317] = 2.81456058;  CURVE_OUT_V[317] = 0.00736596923;
    CURVE_IN_V[318] = 2.82343932;  CURVE_OUT_V[318] = 0.00642431251;
    CURVE_IN_V[319] = 2.83231806;  CURVE_OUT_V[319] = 0.00557415743;
    CURVE_IN_V[320] = 2.8411968;  CURVE_OUT_V[320] = 0.00481176822;
    CURVE_IN_V[321] = 2.85007554;  CURVE_OUT_V[321] = 0.00413276638;
    CURVE_IN_V[322] = 2.85895428;  CURVE_OUT_V[322] = 0.00353220937;
    CURVE_IN_V[323] = 2.86783302;  CURVE_OUT_V[323] = 0.00300469483;
    CURVE_IN_V[324] = 2.87671176;  CURVE_OUT_V[324] = 0.00254448471;
    CURVE_IN_V[325] = 2.8855905;  CURVE_OUT_V[325] = 0.00214564199;
    CURVE_IN_V[326] = 2.89446924;  CURVE_OUT_V[326] = 0.00180217133;
    CURVE_IN_V[327] = 2.90334798;  CURVE_OUT_V[327] = 0.0015081547;
    CURVE_IN_V[328] = 2.91222672;  CURVE_OUT_V[328] = 0.00125787389;
    CURVE_IN_V[329] = 2.92110546;  CURVE_OUT_V[329] = 0.00104591317;
    CURVE_IN_V[330] = 2.9299842;  CURVE_OUT_V[330] = 0.000867237953;
    CURVE_IN_V[331] = 2.93886294;  CURVE_OUT_V[331] = 0.000717247547;
    CURVE_IN_V[332] = 2.94774168;  CURVE_OUT_V[332] = 0.000591802847;
    CURVE_IN_V[333] = 2.95662042;  CURVE_OUT_V[333] = 0.000487231608;
    CURVE_IN_V[334] = 2.96549916;  CURVE_OUT_V[334] = 0.000400315456;
    CURVE_IN_V[335] = 2.9743779;  CURVE_OUT_V[335] = 0.000328263372;
    CURVE_IN_V[336] = 2.98325664;  CURVE_OUT_V[336] = 0.000268676352;
    CURVE_IN_V[337] = 2.99213538;  CURVE_OUT_V[337] = 0.000219507418;
    CURVE_IN_V[338] = 3.00101412;  CURVE_OUT_V[338] = 0.000179020349;
    CURVE_IN_V[339] = 3.00989286;  CURVE_OUT_V[339] = 0.000145749555;
    CURVE_IN_V[340] = 3.0187716;  CURVE_OUT_V[340] = 0.000118462677;
    CURVE_IN_V[341] = 3.02765034;  CURVE_OUT_V[341] = 9.61267615e-05;
    CURVE_IN_V[342] = 3.03652908;  CURVE_OUT_V[342] = 7.78783491e-05;
    CURVE_IN_V[343] = 3.04540782;  CURVE_OUT_V[343] = 6.2997409e-05;
    CURVE_IN_V[344] = 3.05428656;  CURVE_OUT_V[344] = 5.08848866e-05;
    CURVE_IN_V[345] = 3.0631653;  CURVE_OUT_V[345] = 4.10434941e-05;
    CURVE_IN_V[346] = 3.07204404;  CURVE_OUT_V[346] = 3.30613531e-05;
    CURVE_IN_V[347] = 3.08092278;  CURVE_OUT_V[347] = 2.6598109e-05;
    CURVE_IN_V[348] = 3.08980152;  CURVE_OUT_V[348] = 2.13731686e-05;
    CURVE_IN_V[349] = 3.09868026;  CURVE_OUT_V[349] = 1.71557555e-05;
    CURVE_IN_V[350] = 3.107559;  CURVE_OUT_V[350] = 1.37565162e-05;
    CURVE_IN_V[351] = 3.11643774;  CURVE_OUT_V[351] = 1.10204515e-05;
    CURVE_IN_V[352] = 3.12531648;  CURVE_OUT_V[352] = 8.8209769e-06;
    CURVE_IN_V[353] = 3.13419522;  CURVE_OUT_V[353] = 7.05494532e-06;
    CURVE_IN_V[354] = 3.14307396;  CURVE_OUT_V[354] = 5.63848873e-06;
    CURVE_IN_V[355] = 3.1519527;  CURVE_OUT_V[355] = 4.50355458e-06;
    CURVE_IN_V[356] = 3.16083144;  CURVE_OUT_V[356] = 3.59503037e-06;
    CURVE_IN_V[357] = 3.16971018;  CURVE_OUT_V[357] = 2.8683642e-06;
    CURVE_IN_V[358] = 3.17858892;  CURVE_OUT_V[358] = 2.28760217e-06;
    CURVE_IN_V[359] = 3.18746766;  CURVE_OUT_V[359] = 1.82377458e-06;
    CURVE_IN_V[360] = 3.1963464;  CURVE_OUT_V[360] = 1.45357303e-06;
    CURVE_IN_V[361] = 3.20522514;  CURVE_OUT_V[361] = 1.15826905e-06;
    CURVE_IN_V[362] = 3.21410388;  CURVE_OUT_V[362] = 9.22832479e-07;
    CURVE_IN_V[363] = 3.22298262;  CURVE_OUT_V[363] = 7.35214578e-07;
    CURVE_IN_V[364] = 3.23186136;  CURVE_OUT_V[364] = 5.8576638e-07;
    CURVE_IN_V[365] = 3.2407401;  CURVE_OUT_V[365] = 4.66767817e-07;
    CURVE_IN_V[366] = 3.24961884;  CURVE_OUT_V[366] = 3.72047246e-07;
    CURVE_IN_V[367] = 3.25849758;  CURVE_OUT_V[367] = 2.96674583e-07;
    CURVE_IN_V[368] = 3.26737632;  CURVE_OUT_V[368] = 2.36714204e-07;
    CURVE_IN_V[369] = 3.27625506;  CURVE_OUT_V[369] = 1.89026268e-07;
    CURVE_IN_V[370] = 3.2851338;  CURVE_OUT_V[370] = 1.5110718e-07;
    CURVE_IN_V[371] = 3.29401254;  CURVE_OUT_V[371] = 1.2096165e-07;
    CURVE_IN_V[372] = 3.30289128;  CURVE_OUT_V[372] = 9.70001961e-08;
    CURVE_IN_V[373] = 3.31177002;  CURVE_OUT_V[373] = 7.79571103e-08;
    CURVE_IN_V[374] = 3.32064876;  CURVE_OUT_V[374] = 6.28248653e-08;
    CURVE_IN_V[375] = 3.3295275;  CURVE_OUT_V[375] = 5.08017051e-08;
    CURVE_IN_V[376] = 3.33840624;  CURVE_OUT_V[376] = 4.12498002e-08;
    CURVE_IN_V[377] = 3.34728498;  CURVE_OUT_V[377] = 3.36618607e-08;
    CURVE_IN_V[378] = 3.35616372;  CURVE_OUT_V[378] = 2.76345106e-08;
    CURVE_IN_V[379] = 3.36504246;  CURVE_OUT_V[379] = 2.28470674e-08;
    CURVE_IN_V[380] = 3.3739212;  CURVE_OUT_V[380] = 1.90446348e-08;
    CURVE_IN_V[381] = 3.38279994;  CURVE_OUT_V[381] = 1.60246402e-08;
    CURVE_IN_V[382] = 3.39167868;  CURVE_OUT_V[382] = 1.36261174e-08;
    CURVE_IN_V[383] = 3.40055742;  CURVE_OUT_V[383] = 1.17211755e-08;
    CURVE_IN_V[384] = 3.40943616;  CURVE_OUT_V[384] = 1.02082165e-08;
    CURVE_IN_V[385] = 3.4183149;  CURVE_OUT_V[385] = 9.00653604e-09;
    CURVE_IN_V[386] = 3.42719364;  CURVE_OUT_V[386] = 8.05203308e-09;
    CURVE_IN_V[387] = 3.43607238;  CURVE_OUT_V[387] = 7.29379837e-09;
    CURVE_IN_V[388] = 3.44495112;  CURVE_OUT_V[388] = 6.69140129e-09;
    CURVE_IN_V[389] = 3.45382986;  CURVE_OUT_V[389] = 6.21273714e-09;
    CURVE_IN_V[390] = 3.4627086;  CURVE_OUT_V[390] = 5.83231167e-09;
    CURVE_IN_V[391] = 3.47158734;  CURVE_OUT_V[391] = 5.52988214e-09;
    CURVE_IN_V[392] = 3.48046608;  CURVE_OUT_V[392] = 5.28937663e-09;
    CURVE_IN_V[393] = 3.48934482;  CURVE_OUT_V[393] = 5.09803406e-09;
    CURVE_IN_V[394] = 3.49822356;  CURVE_OUT_V[394] = 4.94572322e-09;
    CURVE_IN_V[395] = 3.5071023;  CURVE_OUT_V[395] = 4.82440124e-09;
    CURVE_IN_V[396] = 3.51598104;  CURVE_OUT_V[396] = 4.72768201e-09;
    CURVE_IN_V[397] = 3.52485978;  CURVE_OUT_V[397] = 4.6504967e-09;
    CURVE_IN_V[398] = 3.53373852;  CURVE_OUT_V[398] = 4.58882092e-09;
    CURVE_IN_V[399] = 3.54261726;  CURVE_OUT_V[399] = 4.53946013e-09;
    CURVE_IN_V[400] = 3.551496;  CURVE_OUT_V[400] = 4.49987803e-09;
    curve_loaded = 1'b1;
  endfunction

endmodule

// NOTES
//
// NOTE 1. Output transition. The output follows an exponential with time
//         constant TAU toward the new rail, started at t_cross + T_PD -
//         TAU*ln(2) so that it crosses V_MID exactly T_PD after the input
//         crossing. It is represented as N_SEGMENTS = 10 piecewise-linear
//         segments (value and slope) chosen at generation time for a maximum
//         deviation <= 0.5% of swing (actual worst deviation 0.477% of swing,
//         bound <= 0.01573 V on 3.3 V swing). Knot at 50% sits at (u = ln(2),
//         y = 0.5), so T_PD at the 50% crossing is exact with zero
//         quantization error.
//
// NOTE 2. Load. The output drives C_LOAD_F farads to ground. Its default,
//         40.67 fF, is the load on net outm2 at instance ro_vco/xinv11 of the
//         parent netlist: device capacitance 40.67 fF (xinv2 gaincell.out-,
//         xinv3 gaincell.in+, xinv12 inv2.in). It was measured in ngspice
//         with those cards alone on the node, the node driven rail to rail
//         and back by a ramp of 272 ps 10%-90%, as (charge in on the rise -
//         charge in on the fall) / (2 x swing), which cancels static
//         conduction. xinv2 (gaincell.out-) also drives this net; the
//         measurement holds its gates at the rail that turns its channels
//         off, so its capacitance is included and its drive is not modelled.
//         Override per instance, e.g. #(.C_LOAD_F(8.134e-14)) for twice the
//         default; 0.0 is the block's own deck with nothing attached.
//
// NOTE 3. Supply. The supply, ground and body pins are not read. Delay, time
//         constant and rails were measured at the deck's own supply and hold
//         only there.
//
// NOTE 4. Threshold and rails. V_HIGH and V_LOW are the static curve's values
//         at the two ends of the characterized input range. V_THRESHOLD is
//         the input where the curve crosses V_MID = (V_HIGH + V_LOW)/2, so
//         the input threshold and the output midpoint describe the same point
//         of the same measurement.
//
// NOTE 5. Delay table. Each entry is one ngspice transient: the input ramps
//         linearly across its range with the given 10%-90% time, and T_PD
//         runs from the input crossing V_THRESHOLD to the output crossing
//         V_MID. RISE and FALL name the output's direction. TAU is the
//         output's 20%-80% time divided by ln(4), the time constant of an
//         exponential with the same 20%-80% time. Between entries both are
//         interpolated linearly in log(slew), the spacing they were measured
//         at; outside the table they are held at the nearest end and a
//         warning is given once.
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
//         (930.4 ps, the longest edge in the table). The DC transfer is
//         therefore the measured one, while an input ramping toward the
//         threshold keeps postponing the update and the output does not move
//         ahead of its delay.
//
// NOTE 8. Load axis. Measured at 0 fF, 20.33 fF, 40.67 fF, 81.34 fF, 162.7
//         fF, that is 0, 0.5, 1, 2, 4 times the default: zero is the unloaded
//         deck, and 0.5x to 4x spans a factor of 8 around the default for an
//         instance whose fan-out differs from the one measured. Between
//         points delay and time constant are interpolated linearly in load:
//         predicting each interior point from its neighbours, the worst error
//         is 12.2 ps linear in load and 48.4 ps linear in log(load). Outside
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
// NOTE 12. Slow inputs. Where T_PD is shorter than TAU*ln(2) the exponential
//          would start before the crossing; the portion already due is
//          written at the crossing.
//
// NOTE 13. Monotone steps. A segment that would move the output away from the
//          edge's target is skipped, so an edge that starts from a partly
//          moved output continues from where the output is.
//
// NOTE 14. Event-driven. Nothing runs between input events except a sleeping
//          edge, crossing predictor, or settle process; an edge wakes 11
//          times. Time zero is the operating point, where the output rests on
//          the static curve with zero slope.
