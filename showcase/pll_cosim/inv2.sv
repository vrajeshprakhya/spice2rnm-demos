`timescale 1fs/1fs
// inv2: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 194 ps rising, 226.8 ps falling), 0.5x..2x.
// Load: C_LOAD_F, default 199.8 fF measured in the parent netlist (see NOTE 2).
// Supply, ground and body pins are declared but not read (see NOTE 3).
// Time: purely event-driven (10 PWL segments, max deviation 0.477% <= 0.5% of swing, exact T_PD at 50%) (see NOTE 1).

module inv2 #(
  parameter real C_LOAD_F = 1.998e-13  // F, output load (see NOTE 1)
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

  // Switching point and rails, from the measured static curve (see NOTE 4)
  localparam real V_THRESHOLD = 1.724868128;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999948;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 2.10116705e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999741;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.788077936;  // V, 10%-90% of the characterized input range, 0.0..3.48509742 V

  // Edge timing by input slew (see NOTE 5)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;            // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;   // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 5.669231772e-10;  // s, longest input-event gap read as one ramp (see NOTE 6)
  localparam real T_QUIET_S       = 1.017113444e-09;  // s, settle delay for a change that does not cross (see NOTE 7)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Load axis (see NOTE 8)
  localparam int  N_LOAD    = 5;  // table entries

  // Slew x load tables, set by their initializers and never written (see NOTE 9)
  real SLEW_S [0:N_SLEW-1] = '{9.697570436e-11, 1.426102551e-10, 2.097193829e-10, 3.084085328e-10, 4.535385418e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 9.99e-14, 1.998e-13, 3.996e-13, 7.992e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.59421206e-11, 4.094878671e-11, 4.659395669e-11, 5.288520125e-11, 5.980283539e-11},
    '{7.894062157e-11, 8.988905246e-11, 1.039395308e-10, 1.206507662e-10, 1.398943027e-10},
    '{1.177617892e-10, 1.28137588e-10, 1.440973176e-10, 1.668419505e-10, 1.941569928e-10},
    '{1.959467245e-10, 2.057821671e-10, 2.208474722e-10, 2.439414906e-10, 2.791772661e-10},
    '{3.527683669e-10, 3.621817716e-10, 3.764661071e-10, 3.982327459e-10, 4.314901591e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.443203346e-11, 4.830930601e-11, 5.329469055e-11, 5.926289715e-11, 6.608558426e-11},
    '{1.127176584e-10, 1.19322358e-10, 1.301640565e-10, 1.431375261e-10, 1.592248729e-10},
    '{1.797025721e-10, 1.854934166e-10, 1.951521418e-10, 2.10988215e-10, 2.329654948e-10},
    '{3.139757004e-10, 3.191013896e-10, 3.27503858e-10, 3.412985497e-10, 3.637908751e-10},
    '{5.826276892e-10, 5.873085304e-10, 5.947503755e-10, 6.067251679e-10, 6.261386352e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.480468958e-11, 3.12283007e-11, 4.019358842e-11, 5.229783123e-11, 6.864279033e-11},
    '{5.794310494e-11, 6.248415657e-11, 7.165034968e-11, 8.720212947e-11, 1.090364229e-10},
    '{9.780869889e-11, 9.950216018e-11, 1.050188073e-10, 1.170437864e-10, 1.39143916e-10},
    '{1.81223301e-10, 1.81223222e-10, 1.820233659e-10, 1.876877179e-10, 2.021695185e-10},
    '{3.480522538e-10, 3.480524187e-10, 3.480525406e-10, 3.480531141e-10, 3.518924911e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.041313276e-11, 3.54792549e-11, 4.280572975e-11, 5.376038222e-11, 6.907732612e-11},
    '{9.272647574e-11, 9.557190381e-11, 1.017993633e-10, 1.133349521e-10, 1.311252297e-10},
    '{1.617448063e-10, 1.618079194e-10, 1.64892331e-10, 1.727854094e-10, 1.882261426e-10},
    '{3.003627204e-10, 3.00362825e-10, 3.003631878e-10, 3.022599494e-10, 3.111834507e-10},
    '{5.775983842e-10, 5.775984253e-10, 5.775985122e-10, 5.775986871e-10, 5.777004046e-10}};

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
  localparam real DOMAIN_HI  = 3.48509742;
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
    CURVE_IN_V[  1] = 0.00871274355;  CURVE_OUT_V[  1] = 3.29999936;
    CURVE_IN_V[  2] = 0.0174254871;  CURVE_OUT_V[  2] = 3.299999201;
    CURVE_IN_V[  3] = 0.02613823065;  CURVE_OUT_V[  3] = 3.299999011;
    CURVE_IN_V[  4] = 0.0348509742;  CURVE_OUT_V[  4] = 3.299998772;
    CURVE_IN_V[  5] = 0.04356371775;  CURVE_OUT_V[  5] = 3.299998474;
    CURVE_IN_V[  6] = 0.0522764613;  CURVE_OUT_V[  6] = 3.299998106;
    CURVE_IN_V[  7] = 0.06098920485;  CURVE_OUT_V[  7] = 3.299997648;
    CURVE_IN_V[  8] = 0.0697019484;  CURVE_OUT_V[  8] = 3.299997081;
    CURVE_IN_V[  9] = 0.07841469195;  CURVE_OUT_V[  9] = 3.299996386;
    CURVE_IN_V[ 10] = 0.0871274355;  CURVE_OUT_V[ 10] = 3.299995522;
    CURVE_IN_V[ 11] = 0.09584017905;  CURVE_OUT_V[ 11] = 3.29999445;
    CURVE_IN_V[ 12] = 0.1045529226;  CURVE_OUT_V[ 12] = 3.29999313;
    CURVE_IN_V[ 13] = 0.1132656661;  CURVE_OUT_V[ 13] = 3.299991503;
    CURVE_IN_V[ 14] = 0.1219784097;  CURVE_OUT_V[ 14] = 3.299989501;
    CURVE_IN_V[ 15] = 0.1306911532;  CURVE_OUT_V[ 15] = 3.299987043;
    CURVE_IN_V[ 16] = 0.1394038968;  CURVE_OUT_V[ 16] = 3.299984012;
    CURVE_IN_V[ 17] = 0.1481166403;  CURVE_OUT_V[ 17] = 3.29998028;
    CURVE_IN_V[ 18] = 0.1568293839;  CURVE_OUT_V[ 18] = 3.299975717;
    CURVE_IN_V[ 19] = 0.1655421274;  CURVE_OUT_V[ 19] = 3.299970128;
    CURVE_IN_V[ 20] = 0.174254871;  CURVE_OUT_V[ 20] = 3.299963286;
    CURVE_IN_V[ 21] = 0.1829676145;  CURVE_OUT_V[ 21] = 3.299954924;
    CURVE_IN_V[ 22] = 0.1916803581;  CURVE_OUT_V[ 22] = 3.299944737;
    CURVE_IN_V[ 23] = 0.2003931016;  CURVE_OUT_V[ 23] = 3.299932342;
    CURVE_IN_V[ 24] = 0.2091058452;  CURVE_OUT_V[ 24] = 3.299917276;
    CURVE_IN_V[ 25] = 0.2178185887;  CURVE_OUT_V[ 25] = 3.299898997;
    CURVE_IN_V[ 26] = 0.2265313323;  CURVE_OUT_V[ 26] = 3.299876868;
    CURVE_IN_V[ 27] = 0.2352440758;  CURVE_OUT_V[ 27] = 3.29985013;
    CURVE_IN_V[ 28] = 0.2439568194;  CURVE_OUT_V[ 28] = 3.299817889;
    CURVE_IN_V[ 29] = 0.2526695629;  CURVE_OUT_V[ 29] = 3.299779084;
    CURVE_IN_V[ 30] = 0.2613823065;  CURVE_OUT_V[ 30] = 3.299732468;
    CURVE_IN_V[ 31] = 0.27009505;  CURVE_OUT_V[ 31] = 3.299676614;
    CURVE_IN_V[ 32] = 0.2788077936;  CURVE_OUT_V[ 32] = 3.299609826;
    CURVE_IN_V[ 33] = 0.2875205371;  CURVE_OUT_V[ 33] = 3.299530165;
    CURVE_IN_V[ 34] = 0.2962332807;  CURVE_OUT_V[ 34] = 3.299435394;
    CURVE_IN_V[ 35] = 0.3049460242;  CURVE_OUT_V[ 35] = 3.299322975;
    CURVE_IN_V[ 36] = 0.3136587678;  CURVE_OUT_V[ 36] = 3.299190039;
    CURVE_IN_V[ 37] = 0.3223715113;  CURVE_OUT_V[ 37] = 3.299033388;
    CURVE_IN_V[ 38] = 0.3310842549;  CURVE_OUT_V[ 38] = 3.298849479;
    CURVE_IN_V[ 39] = 0.3397969984;  CURVE_OUT_V[ 39] = 3.298634479;
    CURVE_IN_V[ 40] = 0.348509742;  CURVE_OUT_V[ 40] = 3.298384282;
    CURVE_IN_V[ 41] = 0.3572224855;  CURVE_OUT_V[ 41] = 3.298094563;
    CURVE_IN_V[ 42] = 0.3659352291;  CURVE_OUT_V[ 42] = 3.297760885;
    CURVE_IN_V[ 43] = 0.3746479726;  CURVE_OUT_V[ 43] = 3.297378749;
    CURVE_IN_V[ 44] = 0.3833607162;  CURVE_OUT_V[ 44] = 3.296943737;
    CURVE_IN_V[ 45] = 0.3920734597;  CURVE_OUT_V[ 45] = 3.296451611;
    CURVE_IN_V[ 46] = 0.4007862033;  CURVE_OUT_V[ 46] = 3.295898436;
    CURVE_IN_V[ 47] = 0.4094989468;  CURVE_OUT_V[ 47] = 3.295280691;
    CURVE_IN_V[ 48] = 0.4182116904;  CURVE_OUT_V[ 48] = 3.294595334;
    CURVE_IN_V[ 49] = 0.4269244339;  CURVE_OUT_V[ 49] = 3.293839948;
    CURVE_IN_V[ 50] = 0.4356371775;  CURVE_OUT_V[ 50] = 3.293012715;
    CURVE_IN_V[ 51] = 0.444349921;  CURVE_OUT_V[ 51] = 3.292112482;
    CURVE_IN_V[ 52] = 0.4530626646;  CURVE_OUT_V[ 52] = 3.291138768;
    CURVE_IN_V[ 53] = 0.4617754081;  CURVE_OUT_V[ 53] = 3.290091706;
    CURVE_IN_V[ 54] = 0.4704881517;  CURVE_OUT_V[ 54] = 3.288972014;
    CURVE_IN_V[ 55] = 0.4792008952;  CURVE_OUT_V[ 55] = 3.287780936;
    CURVE_IN_V[ 56] = 0.4879136388;  CURVE_OUT_V[ 56] = 3.286520133;
    CURVE_IN_V[ 57] = 0.4966263823;  CURVE_OUT_V[ 57] = 3.285191648;
    CURVE_IN_V[ 58] = 0.5053391259;  CURVE_OUT_V[ 58] = 3.283797773;
    CURVE_IN_V[ 59] = 0.5140518694;  CURVE_OUT_V[ 59] = 3.282341009;
    CURVE_IN_V[ 60] = 0.522764613;  CURVE_OUT_V[ 60] = 3.280823945;
    CURVE_IN_V[ 61] = 0.5314773565;  CURVE_OUT_V[ 61] = 3.279249243;
    CURVE_IN_V[ 62] = 0.5401901001;  CURVE_OUT_V[ 62] = 3.277619521;
    CURVE_IN_V[ 63] = 0.5489028436;  CURVE_OUT_V[ 63] = 3.275937338;
    CURVE_IN_V[ 64] = 0.5576155872;  CURVE_OUT_V[ 64] = 3.274205162;
    CURVE_IN_V[ 65] = 0.5663283307;  CURVE_OUT_V[ 65] = 3.272425319;
    CURVE_IN_V[ 66] = 0.5750410743;  CURVE_OUT_V[ 66] = 3.270599959;
    CURVE_IN_V[ 67] = 0.5837538178;  CURVE_OUT_V[ 67] = 3.268731084;
    CURVE_IN_V[ 68] = 0.5924665614;  CURVE_OUT_V[ 68] = 3.266820518;
    CURVE_IN_V[ 69] = 0.6011793049;  CURVE_OUT_V[ 69] = 3.264869892;
    CURVE_IN_V[ 70] = 0.6098920485;  CURVE_OUT_V[ 70] = 3.262880664;
    CURVE_IN_V[ 71] = 0.618604792;  CURVE_OUT_V[ 71] = 3.260854123;
    CURVE_IN_V[ 72] = 0.6273175356;  CURVE_OUT_V[ 72] = 3.258791391;
    CURVE_IN_V[ 73] = 0.6360302791;  CURVE_OUT_V[ 73] = 3.25669342;
    CURVE_IN_V[ 74] = 0.6447430227;  CURVE_OUT_V[ 74] = 3.254561036;
    CURVE_IN_V[ 75] = 0.6534557662;  CURVE_OUT_V[ 75] = 3.252394919;
    CURVE_IN_V[ 76] = 0.6621685098;  CURVE_OUT_V[ 76] = 3.250195613;
    CURVE_IN_V[ 77] = 0.6708812533;  CURVE_OUT_V[ 77] = 3.247963577;
    CURVE_IN_V[ 78] = 0.6795939969;  CURVE_OUT_V[ 78] = 3.245699136;
    CURVE_IN_V[ 79] = 0.6883067404;  CURVE_OUT_V[ 79] = 3.24340254;
    CURVE_IN_V[ 80] = 0.697019484;  CURVE_OUT_V[ 80] = 3.241073956;
    CURVE_IN_V[ 81] = 0.7057322275;  CURVE_OUT_V[ 81] = 3.238713452;
    CURVE_IN_V[ 82] = 0.7144449711;  CURVE_OUT_V[ 82] = 3.236321047;
    CURVE_IN_V[ 83] = 0.7231577146;  CURVE_OUT_V[ 83] = 3.233896694;
    CURVE_IN_V[ 84] = 0.7318704582;  CURVE_OUT_V[ 84] = 3.231440287;
    CURVE_IN_V[ 85] = 0.7405832017;  CURVE_OUT_V[ 85] = 3.228951683;
    CURVE_IN_V[ 86] = 0.7492959453;  CURVE_OUT_V[ 86] = 3.22643067;
    CURVE_IN_V[ 87] = 0.7580086888;  CURVE_OUT_V[ 87] = 3.223877021;
    CURVE_IN_V[ 88] = 0.7667214324;  CURVE_OUT_V[ 88] = 3.221290444;
    CURVE_IN_V[ 89] = 0.7754341759;  CURVE_OUT_V[ 89] = 3.218670632;
    CURVE_IN_V[ 90] = 0.7841469195;  CURVE_OUT_V[ 90] = 3.216017253;
    CURVE_IN_V[ 91] = 0.792859663;  CURVE_OUT_V[ 91] = 3.213329917;
    CURVE_IN_V[ 92] = 0.8015724066;  CURVE_OUT_V[ 92] = 3.210608232;
    CURVE_IN_V[ 93] = 0.8102851501;  CURVE_OUT_V[ 93] = 3.207851772;
    CURVE_IN_V[ 94] = 0.8189978937;  CURVE_OUT_V[ 94] = 3.205060086;
    CURVE_IN_V[ 95] = 0.8277106372;  CURVE_OUT_V[ 95] = 3.202232693;
    CURVE_IN_V[ 96] = 0.8364233808;  CURVE_OUT_V[ 96] = 3.199369093;
    CURVE_IN_V[ 97] = 0.8451361243;  CURVE_OUT_V[ 97] = 3.196468764;
    CURVE_IN_V[ 98] = 0.8538488679;  CURVE_OUT_V[ 98] = 3.193531157;
    CURVE_IN_V[ 99] = 0.8625616114;  CURVE_OUT_V[ 99] = 3.190555709;
    CURVE_IN_V[100] = 0.871274355;  CURVE_OUT_V[100] = 3.187541825;
    CURVE_IN_V[101] = 0.8799870985;  CURVE_OUT_V[101] = 3.184488884;
    CURVE_IN_V[102] = 0.8886998421;  CURVE_OUT_V[102] = 3.181396245;
    CURVE_IN_V[103] = 0.8974125856;  CURVE_OUT_V[103] = 3.178263242;
    CURVE_IN_V[104] = 0.9061253292;  CURVE_OUT_V[104] = 3.175089185;
    CURVE_IN_V[105] = 0.9148380727;  CURVE_OUT_V[105] = 3.171873356;
    CURVE_IN_V[106] = 0.9235508163;  CURVE_OUT_V[106] = 3.168615002;
    CURVE_IN_V[107] = 0.9322635598;  CURVE_OUT_V[107] = 3.165313352;
    CURVE_IN_V[108] = 0.9409763034;  CURVE_OUT_V[108] = 3.161967602;
    CURVE_IN_V[109] = 0.9496890469;  CURVE_OUT_V[109] = 3.158576908;
    CURVE_IN_V[110] = 0.9584017905;  CURVE_OUT_V[110] = 3.155140411;
    CURVE_IN_V[111] = 0.967114534;  CURVE_OUT_V[111] = 3.151657204;
    CURVE_IN_V[112] = 0.9758272776;  CURVE_OUT_V[112] = 3.148126348;
    CURVE_IN_V[113] = 0.9845400211;  CURVE_OUT_V[113] = 3.144546866;
    CURVE_IN_V[114] = 0.9932527647;  CURVE_OUT_V[114] = 3.140917735;
    CURVE_IN_V[115] = 1.001965508;  CURVE_OUT_V[115] = 3.137237911;
    CURVE_IN_V[116] = 1.010678252;  CURVE_OUT_V[116] = 3.133506283;
    CURVE_IN_V[117] = 1.019390995;  CURVE_OUT_V[117] = 3.129721707;
    CURVE_IN_V[118] = 1.028103739;  CURVE_OUT_V[118] = 3.125882995;
    CURVE_IN_V[119] = 1.036816482;  CURVE_OUT_V[119] = 3.121988898;
    CURVE_IN_V[120] = 1.045529226;  CURVE_OUT_V[120] = 3.118038124;
    CURVE_IN_V[121] = 1.05424197;  CURVE_OUT_V[121] = 3.11402931;
    CURVE_IN_V[122] = 1.062954713;  CURVE_OUT_V[122] = 3.109961047;
    CURVE_IN_V[123] = 1.071667457;  CURVE_OUT_V[123] = 3.105831865;
    CURVE_IN_V[124] = 1.0803802;  CURVE_OUT_V[124] = 3.101640228;
    CURVE_IN_V[125] = 1.089092944;  CURVE_OUT_V[125] = 3.097384517;
    CURVE_IN_V[126] = 1.097805687;  CURVE_OUT_V[126] = 3.093063049;
    CURVE_IN_V[127] = 1.106518431;  CURVE_OUT_V[127] = 3.088674072;
    CURVE_IN_V[128] = 1.115231174;  CURVE_OUT_V[128] = 3.084215735;
    CURVE_IN_V[129] = 1.123943918;  CURVE_OUT_V[129] = 3.079686112;
    CURVE_IN_V[130] = 1.132656661;  CURVE_OUT_V[130] = 3.075083182;
    CURVE_IN_V[131] = 1.141369405;  CURVE_OUT_V[131] = 3.070404826;
    CURVE_IN_V[132] = 1.150082149;  CURVE_OUT_V[132] = 3.065648814;
    CURVE_IN_V[133] = 1.158794892;  CURVE_OUT_V[133] = 3.060812811;
    CURVE_IN_V[134] = 1.167507636;  CURVE_OUT_V[134] = 3.055894364;
    CURVE_IN_V[135] = 1.176220379;  CURVE_OUT_V[135] = 3.050890891;
    CURVE_IN_V[136] = 1.184933123;  CURVE_OUT_V[136] = 3.045799674;
    CURVE_IN_V[137] = 1.193645866;  CURVE_OUT_V[137] = 3.04061785;
    CURVE_IN_V[138] = 1.20235861;  CURVE_OUT_V[138] = 3.035342409;
    CURVE_IN_V[139] = 1.211071353;  CURVE_OUT_V[139] = 3.02997017;
    CURVE_IN_V[140] = 1.219784097;  CURVE_OUT_V[140] = 3.02449777;
    CURVE_IN_V[141] = 1.228496841;  CURVE_OUT_V[141] = 3.018921656;
    CURVE_IN_V[142] = 1.237209584;  CURVE_OUT_V[142] = 3.013238077;
    CURVE_IN_V[143] = 1.245922328;  CURVE_OUT_V[143] = 3.007443056;
    CURVE_IN_V[144] = 1.254635071;  CURVE_OUT_V[144] = 3.001532369;
    CURVE_IN_V[145] = 1.263347815;  CURVE_OUT_V[145] = 2.995501539;
    CURVE_IN_V[146] = 1.272060558;  CURVE_OUT_V[146] = 2.989345802;
    CURVE_IN_V[147] = 1.280773302;  CURVE_OUT_V[147] = 2.983060097;
    CURVE_IN_V[148] = 1.289486045;  CURVE_OUT_V[148] = 2.976639019;
    CURVE_IN_V[149] = 1.298198789;  CURVE_OUT_V[149] = 2.97007681;
    CURVE_IN_V[150] = 1.306911532;  CURVE_OUT_V[150] = 2.96336731;
    CURVE_IN_V[151] = 1.315624276;  CURVE_OUT_V[151] = 2.956503917;
    CURVE_IN_V[152] = 1.32433702;  CURVE_OUT_V[152] = 2.94947957;
    CURVE_IN_V[153] = 1.333049763;  CURVE_OUT_V[153] = 2.94228667;
    CURVE_IN_V[154] = 1.341762507;  CURVE_OUT_V[154] = 2.934917032;
    CURVE_IN_V[155] = 1.35047525;  CURVE_OUT_V[155] = 2.927361847;
    CURVE_IN_V[156] = 1.359187994;  CURVE_OUT_V[156] = 2.919611589;
    CURVE_IN_V[157] = 1.367900737;  CURVE_OUT_V[157] = 2.911655925;
    CURVE_IN_V[158] = 1.376613481;  CURVE_OUT_V[158] = 2.903483653;
    CURVE_IN_V[159] = 1.385326224;  CURVE_OUT_V[159] = 2.895082574;
    CURVE_IN_V[160] = 1.394038968;  CURVE_OUT_V[160] = 2.886439366;
    CURVE_IN_V[161] = 1.402751712;  CURVE_OUT_V[161] = 2.877539454;
    CURVE_IN_V[162] = 1.411464455;  CURVE_OUT_V[162] = 2.868366833;
    CURVE_IN_V[163] = 1.420177199;  CURVE_OUT_V[163] = 2.85890385;
    CURVE_IN_V[164] = 1.428889942;  CURVE_OUT_V[164] = 2.849130998;
    CURVE_IN_V[165] = 1.437602686;  CURVE_OUT_V[165] = 2.839026617;
    CURVE_IN_V[166] = 1.446315429;  CURVE_OUT_V[166] = 2.828566558;
    CURVE_IN_V[167] = 1.455028173;  CURVE_OUT_V[167] = 2.817723763;
    CURVE_IN_V[168] = 1.463740916;  CURVE_OUT_V[168] = 2.806467775;
    CURVE_IN_V[169] = 1.47245366;  CURVE_OUT_V[169] = 2.79476411;
    CURVE_IN_V[170] = 1.481166403;  CURVE_OUT_V[170] = 2.782573502;
    CURVE_IN_V[171] = 1.489879147;  CURVE_OUT_V[171] = 2.769850933;
    CURVE_IN_V[172] = 1.498591891;  CURVE_OUT_V[172] = 2.756544398;
    CURVE_IN_V[173] = 1.507304634;  CURVE_OUT_V[173] = 2.742593359;
    CURVE_IN_V[174] = 1.516017378;  CURVE_OUT_V[174] = 2.727926682;
    CURVE_IN_V[175] = 1.524730121;  CURVE_OUT_V[175] = 2.712459936;
    CURVE_IN_V[176] = 1.533442865;  CURVE_OUT_V[176] = 2.696091796;
    CURVE_IN_V[177] = 1.542155608;  CURVE_OUT_V[177] = 2.678699092;
    CURVE_IN_V[178] = 1.550868352;  CURVE_OUT_V[178] = 2.660130011;
    CURVE_IN_V[179] = 1.559581095;  CURVE_OUT_V[179] = 2.640194553;
    CURVE_IN_V[180] = 1.568293839;  CURVE_OUT_V[180] = 2.618651002;
    CURVE_IN_V[181] = 1.577006583;  CURVE_OUT_V[181] = 2.595186818;
    CURVE_IN_V[182] = 1.585719326;  CURVE_OUT_V[182] = 2.569392591;
    CURVE_IN_V[183] = 1.59443207;  CURVE_OUT_V[183] = 2.540730387;
    CURVE_IN_V[184] = 1.603144813;  CURVE_OUT_V[184] = 2.508509885;
    CURVE_IN_V[185] = 1.611857557;  CURVE_OUT_V[185] = 2.471918632;
    CURVE_IN_V[186] = 1.6205703;  CURVE_OUT_V[186] = 2.430195531;
    CURVE_IN_V[187] = 1.629283044;  CURVE_OUT_V[187] = 2.382962037;
    CURVE_IN_V[188] = 1.637995787;  CURVE_OUT_V[188] = 2.330440873;
    CURVE_IN_V[189] = 1.646708531;  CURVE_OUT_V[189] = 2.273283025;
    CURVE_IN_V[190] = 1.655421274;  CURVE_OUT_V[190] = 2.212219195;
    CURVE_IN_V[191] = 1.664134018;  CURVE_OUT_V[191] = 2.147886246;
    CURVE_IN_V[192] = 1.672846762;  CURVE_OUT_V[192] = 2.080829452;
    CURVE_IN_V[193] = 1.681559505;  CURVE_OUT_V[193] = 2.01154393;
    CURVE_IN_V[194] = 1.690272249;  CURVE_OUT_V[194] = 1.940501381;
    CURVE_IN_V[195] = 1.698984992;  CURVE_OUT_V[195] = 1.868161692;
    CURVE_IN_V[196] = 1.707697736;  CURVE_OUT_V[196] = 1.794977016;
    CURVE_IN_V[197] = 1.716410479;  CURVE_OUT_V[197] = 1.721393165;
    CURVE_IN_V[198] = 1.725123223;  CURVE_OUT_V[198] = 1.647850246;
    CURVE_IN_V[199] = 1.733835966;  CURVE_OUT_V[199] = 1.574782959;
    CURVE_IN_V[200] = 1.74254871;  CURVE_OUT_V[200] = 1.502620285;
    CURVE_IN_V[201] = 1.751261454;  CURVE_OUT_V[201] = 1.431783971;
    CURVE_IN_V[202] = 1.759974197;  CURVE_OUT_V[202] = 1.36268519;
    CURVE_IN_V[203] = 1.768686941;  CURVE_OUT_V[203] = 1.295718801;
    CURVE_IN_V[204] = 1.777399684;  CURVE_OUT_V[204] = 1.231255003;
    CURVE_IN_V[205] = 1.786112428;  CURVE_OUT_V[205] = 1.169628669;
    CURVE_IN_V[206] = 1.794825171;  CURVE_OUT_V[206] = 1.111127189;
    CURVE_IN_V[207] = 1.803537915;  CURVE_OUT_V[207] = 1.055978466;
    CURVE_IN_V[208] = 1.812250658;  CURVE_OUT_V[208] = 1.004341224;
    CURVE_IN_V[209] = 1.820963402;  CURVE_OUT_V[209] = 0.9562999528;
    CURVE_IN_V[210] = 1.829676145;  CURVE_OUT_V[210] = 0.9118659168;
    CURVE_IN_V[211] = 1.838388889;  CURVE_OUT_V[211] = 0.8709826368;
    CURVE_IN_V[212] = 1.847101633;  CURVE_OUT_V[212] = 0.8335297103;
    CURVE_IN_V[213] = 1.855814376;  CURVE_OUT_V[213] = 0.7993189095;
    CURVE_IN_V[214] = 1.86452712;  CURVE_OUT_V[214] = 0.7680894809;
    CURVE_IN_V[215] = 1.873239863;  CURVE_OUT_V[215] = 0.7395216897;
    CURVE_IN_V[216] = 1.881952607;  CURVE_OUT_V[216] = 0.7132734545;
    CURVE_IN_V[217] = 1.89066535;  CURVE_OUT_V[217] = 0.6890201428;
    CURVE_IN_V[218] = 1.899378094;  CURVE_OUT_V[218] = 0.6664780669;
    CURVE_IN_V[219] = 1.908090837;  CURVE_OUT_V[219] = 0.6454101487;
    CURVE_IN_V[220] = 1.916803581;  CURVE_OUT_V[220] = 0.6256217653;
    CURVE_IN_V[221] = 1.925516325;  CURVE_OUT_V[221] = 0.6069535449;
    CURVE_IN_V[222] = 1.934229068;  CURVE_OUT_V[222] = 0.5892743262;
    CURVE_IN_V[223] = 1.942941812;  CURVE_OUT_V[223] = 0.5724752723;
    CURVE_IN_V[224] = 1.951654555;  CURVE_OUT_V[224] = 0.556465233;
    CURVE_IN_V[225] = 1.960367299;  CURVE_OUT_V[225] = 0.5411671589;
    CURVE_IN_V[226] = 1.969080042;  CURVE_OUT_V[226] = 0.5265153412;
    CURVE_IN_V[227] = 1.977792786;  CURVE_OUT_V[227] = 0.5124532789;
    CURVE_IN_V[228] = 1.986505529;  CURVE_OUT_V[228] = 0.4989320183;
    CURVE_IN_V[229] = 1.995218273;  CURVE_OUT_V[229] = 0.4859088481;
    CURVE_IN_V[230] = 2.003931016;  CURVE_OUT_V[230] = 0.4733462667;
    CURVE_IN_V[231] = 2.01264376;  CURVE_OUT_V[231] = 0.4612111511;
    CURVE_IN_V[232] = 2.021356504;  CURVE_OUT_V[232] = 0.4494740903;
    CURVE_IN_V[233] = 2.030069247;  CURVE_OUT_V[233] = 0.4381088408;
    CURVE_IN_V[234] = 2.038781991;  CURVE_OUT_V[234] = 0.427091879;
    CURVE_IN_V[235] = 2.047494734;  CURVE_OUT_V[235] = 0.4164020312;
    CURVE_IN_V[236] = 2.056207478;  CURVE_OUT_V[236] = 0.4060201653;
    CURVE_IN_V[237] = 2.064920221;  CURVE_OUT_V[237] = 0.395928933;
    CURVE_IN_V[238] = 2.073632965;  CURVE_OUT_V[238] = 0.3861125508;
    CURVE_IN_V[239] = 2.082345708;  CURVE_OUT_V[239] = 0.3765566152;
    CURVE_IN_V[240] = 2.091058452;  CURVE_OUT_V[240] = 0.3672479434;
    CURVE_IN_V[241] = 2.099771196;  CURVE_OUT_V[241] = 0.3581744393;
    CURVE_IN_V[242] = 2.108483939;  CURVE_OUT_V[242] = 0.3493249746;
    CURVE_IN_V[243] = 2.117196683;  CURVE_OUT_V[243] = 0.3406892893;
    CURVE_IN_V[244] = 2.125909426;  CURVE_OUT_V[244] = 0.3322579018;
    CURVE_IN_V[245] = 2.13462217;  CURVE_OUT_V[245] = 0.3240220323;
    CURVE_IN_V[246] = 2.143334913;  CURVE_OUT_V[246] = 0.3159735364;
    CURVE_IN_V[247] = 2.152047657;  CURVE_OUT_V[247] = 0.3081048437;
    CURVE_IN_V[248] = 2.1607604;  CURVE_OUT_V[248] = 0.3004089063;
    CURVE_IN_V[249] = 2.169473144;  CURVE_OUT_V[249] = 0.2928791527;
    CURVE_IN_V[250] = 2.178185887;  CURVE_OUT_V[250] = 0.2855094461;
    CURVE_IN_V[251] = 2.186898631;  CURVE_OUT_V[251] = 0.2782940462;
    CURVE_IN_V[252] = 2.195611375;  CURVE_OUT_V[252] = 0.2712275787;
    CURVE_IN_V[253] = 2.204324118;  CURVE_OUT_V[253] = 0.2643050046;
    CURVE_IN_V[254] = 2.213036862;  CURVE_OUT_V[254] = 0.257521593;
    CURVE_IN_V[255] = 2.221749605;  CURVE_OUT_V[255] = 0.2508728981;
    CURVE_IN_V[256] = 2.230462349;  CURVE_OUT_V[256] = 0.2443547378;
    CURVE_IN_V[257] = 2.239175092;  CURVE_OUT_V[257] = 0.2379631743;
    CURVE_IN_V[258] = 2.247887836;  CURVE_OUT_V[258] = 0.2316944965;
    CURVE_IN_V[259] = 2.256600579;  CURVE_OUT_V[259] = 0.225545203;
    CURVE_IN_V[260] = 2.265313323;  CURVE_OUT_V[260] = 0.2195119905;
    CURVE_IN_V[261] = 2.274026067;  CURVE_OUT_V[261] = 0.2135917387;
    CURVE_IN_V[262] = 2.28273881;  CURVE_OUT_V[262] = 0.2077814998;
    CURVE_IN_V[263] = 2.291451554;  CURVE_OUT_V[263] = 0.202078488;
    CURVE_IN_V[264] = 2.300164297;  CURVE_OUT_V[264] = 0.1964800733;
    CURVE_IN_V[265] = 2.308877041;  CURVE_OUT_V[265] = 0.1909837726;
    CURVE_IN_V[266] = 2.317589784;  CURVE_OUT_V[266] = 0.1855872459;
    CURVE_IN_V[267] = 2.326302528;  CURVE_OUT_V[267] = 0.1802883002;
    CURVE_IN_V[268] = 2.335015271;  CURVE_OUT_V[268] = 0.1750848922;
    CURVE_IN_V[269] = 2.343728015;  CURVE_OUT_V[269] = 0.1699751506;
    CURVE_IN_V[270] = 2.352440758;  CURVE_OUT_V[270] = 0.1649574194;
    CURVE_IN_V[271] = 2.361153502;  CURVE_OUT_V[271] = 0.1600303401;
    CURVE_IN_V[272] = 2.369866246;  CURVE_OUT_V[272] = 0.1551929971;
    CURVE_IN_V[273] = 2.378578989;  CURVE_OUT_V[273] = 0.1504450481;
    CURVE_IN_V[274] = 2.387291733;  CURVE_OUT_V[274] = 0.1457864858;
    CURVE_IN_V[275] = 2.396004476;  CURVE_OUT_V[275] = 0.1412166183;
    CURVE_IN_V[276] = 2.40471722;  CURVE_OUT_V[276] = 0.1367331125;
    CURVE_IN_V[277] = 2.413429963;  CURVE_OUT_V[277] = 0.1323326137;
    CURVE_IN_V[278] = 2.422142707;  CURVE_OUT_V[278] = 0.1280120623;
    CURVE_IN_V[279] = 2.43085545;  CURVE_OUT_V[279] = 0.1237691311;
    CURVE_IN_V[280] = 2.439568194;  CURVE_OUT_V[280] = 0.1196020543;
    CURVE_IN_V[281] = 2.448280938;  CURVE_OUT_V[281] = 0.1155094089;
    CURVE_IN_V[282] = 2.456993681;  CURVE_OUT_V[282] = 0.1114899867;
    CURVE_IN_V[283] = 2.465706425;  CURVE_OUT_V[283] = 0.1075427207;
    CURVE_IN_V[284] = 2.474419168;  CURVE_OUT_V[284] = 0.1036666516;
    CURVE_IN_V[285] = 2.483131912;  CURVE_OUT_V[285] = 0.09986090843;
    CURVE_IN_V[286] = 2.491844655;  CURVE_OUT_V[286] = 0.09612469617;
    CURVE_IN_V[287] = 2.500557399;  CURVE_OUT_V[287] = 0.09245729321;
    CURVE_IN_V[288] = 2.509270142;  CURVE_OUT_V[288] = 0.08885804608;
    CURVE_IN_V[289] = 2.517982886;  CURVE_OUT_V[289] = 0.08532637044;
    CURVE_IN_V[290] = 2.526695629;  CURVE_OUT_V[290] = 0.08186175139;
    CURVE_IN_V[291] = 2.535408373;  CURVE_OUT_V[291] = 0.07846374493;
    CURVE_IN_V[292] = 2.544121117;  CURVE_OUT_V[292] = 0.07513198065;
    CURVE_IN_V[293] = 2.55283386;  CURVE_OUT_V[293] = 0.07186616468;
    CURVE_IN_V[294] = 2.561546604;  CURVE_OUT_V[294] = 0.06866608381;
    CURVE_IN_V[295] = 2.570259347;  CURVE_OUT_V[295] = 0.06553160945;
    CURVE_IN_V[296] = 2.578972091;  CURVE_OUT_V[296] = 0.06246270262;
    CURVE_IN_V[297] = 2.587684834;  CURVE_OUT_V[297] = 0.05945941947;
    CURVE_IN_V[298] = 2.596397578;  CURVE_OUT_V[298] = 0.05652191638;
    CURVE_IN_V[299] = 2.605110321;  CURVE_OUT_V[299] = 0.05365045595;
    CURVE_IN_V[300] = 2.613823065;  CURVE_OUT_V[300] = 0.05084541293;
    CURVE_IN_V[301] = 2.622535809;  CURVE_OUT_V[301] = 0.04810727938;
    CURVE_IN_V[302] = 2.631248552;  CURVE_OUT_V[302] = 0.0454366704;
    CURVE_IN_V[303] = 2.639961296;  CURVE_OUT_V[303] = 0.04283432829;
    CURVE_IN_V[304] = 2.648674039;  CURVE_OUT_V[304] = 0.04030112573;
    CURVE_IN_V[305] = 2.657386783;  CURVE_OUT_V[305] = 0.03783806759;
    CURVE_IN_V[306] = 2.666099526;  CURVE_OUT_V[306] = 0.03544629061;
    CURVE_IN_V[307] = 2.67481227;  CURVE_OUT_V[307] = 0.03312705982;
    CURVE_IN_V[308] = 2.683525013;  CURVE_OUT_V[308] = 0.03088176242;
    CURVE_IN_V[309] = 2.692237757;  CURVE_OUT_V[309] = 0.02871189664;
    CURVE_IN_V[310] = 2.7009505;  CURVE_OUT_V[310] = 0.02661905594;
    CURVE_IN_V[311] = 2.709663244;  CURVE_OUT_V[311] = 0.02460490791;
    CURVE_IN_V[312] = 2.718375988;  CURVE_OUT_V[312] = 0.02267116597;
    CURVE_IN_V[313] = 2.727088731;  CURVE_OUT_V[313] = 0.02081955487;
    CURVE_IN_V[314] = 2.735801475;  CURVE_OUT_V[314] = 0.0190517684;
    CURVE_IN_V[315] = 2.744514218;  CURVE_OUT_V[315] = 0.01736941946;
    CURVE_IN_V[316] = 2.753226962;  CURVE_OUT_V[316] = 0.01577398341;
    CURVE_IN_V[317] = 2.761939705;  CURVE_OUT_V[317] = 0.01426673521;
    CURVE_IN_V[318] = 2.770652449;  CURVE_OUT_V[318] = 0.01284868136;
    CURVE_IN_V[319] = 2.779365192;  CURVE_OUT_V[319] = 0.01152048949;
    CURVE_IN_V[320] = 2.788077936;  CURVE_OUT_V[320] = 0.01028241829;
    CURVE_IN_V[321] = 2.79679068;  CURVE_OUT_V[321] = 0.009134250758;
    CURVE_IN_V[322] = 2.805503423;  CURVE_OUT_V[322] = 0.00807523589;
    CURVE_IN_V[323] = 2.814216167;  CURVE_OUT_V[323] = 0.007104041802;
    CURVE_IN_V[324] = 2.82292891;  CURVE_OUT_V[324] = 0.006218725481;
    CURVE_IN_V[325] = 2.831641654;  CURVE_OUT_V[325] = 0.005416722626;
    CURVE_IN_V[326] = 2.840354397;  CURVE_OUT_V[326] = 0.004694860385;
    CURVE_IN_V[327] = 2.849067141;  CURVE_OUT_V[327] = 0.004049394578;
    CURVE_IN_V[328] = 2.857779884;  CURVE_OUT_V[328] = 0.003476071128;
    CURVE_IN_V[329] = 2.866492628;  CURVE_OUT_V[329] = 0.002970209625;
    CURVE_IN_V[330] = 2.875205371;  CURVE_OUT_V[330] = 0.002526804901;
    CURVE_IN_V[331] = 2.883918115;  CURVE_OUT_V[331] = 0.002140641029;
    CURVE_IN_V[332] = 2.892630859;  CURVE_OUT_V[332] = 0.001806410853;
    CURVE_IN_V[333] = 2.901343602;  CURVE_OUT_V[333] = 0.00151883375;
    CURVE_IN_V[334] = 2.910056346;  CURVE_OUT_V[334] = 0.001272764712;
    CURVE_IN_V[335] = 2.918769089;  CURVE_OUT_V[335] = 0.001063288739;
    CURVE_IN_V[336] = 2.927481833;  CURVE_OUT_V[336] = 0.0008857963311;
    CURVE_IN_V[337] = 2.936194576;  CURVE_OUT_V[337] = 0.0007360377553;
    CURVE_IN_V[338] = 2.94490732;  CURVE_OUT_V[338] = 0.000610155889;
    CURVE_IN_V[339] = 2.953620063;  CURVE_OUT_V[339] = 0.0005046991547;
    CURVE_IN_V[340] = 2.962332807;  CURVE_OUT_V[340] = 0.0004166174976;
    CURVE_IN_V[341] = 2.971045551;  CURVE_OUT_V[341] = 0.0003432450887;
    CURVE_IN_V[342] = 2.979758294;  CURVE_OUT_V[342] = 0.0002822736777;
    CURVE_IN_V[343] = 2.988471038;  CURVE_OUT_V[343] = 0.0002317202815;
    CURVE_IN_V[344] = 2.997183781;  CURVE_OUT_V[344] = 0.0001898923393;
    CURVE_IN_V[345] = 3.005896525;  CURVE_OUT_V[345] = 0.0001553527511;
    CURVE_IN_V[346] = 3.014609268;  CURVE_OUT_V[346] = 0.0001268864934;
    CURVE_IN_V[347] = 3.023322012;  CURVE_OUT_V[347] = 0.0001034698544;
    CURVE_IN_V[348] = 3.032034755;  CURVE_OUT_V[348] = 8.424279165e-05;
    CURVE_IN_V[349] = 3.040747499;  CURVE_OUT_V[349] = 6.848458176e-05;
    CURVE_IN_V[350] = 3.049460242;  CURVE_OUT_V[350] = 5.559262625e-05;
    CURVE_IN_V[351] = 3.058172986;  CURVE_OUT_V[351] = 4.506419131e-05;
    CURVE_IN_V[352] = 3.06688573;  CURVE_OUT_V[352] = 3.648076298e-05;
    CURVE_IN_V[353] = 3.075598473;  CURVE_OUT_V[353] = 2.94946983e-05;
    CURVE_IN_V[354] = 3.084311217;  CURVE_OUT_V[354] = 2.381786572e-05;
    CURVE_IN_V[355] = 3.09302396;  CURVE_OUT_V[355] = 1.921199776e-05;
    CURVE_IN_V[356] = 3.101736704;  CURVE_OUT_V[356] = 1.548051185e-05;
    CURVE_IN_V[357] = 3.110449447;  CURVE_OUT_V[357] = 1.246158862e-05;
    CURVE_IN_V[358] = 3.119162191;  CURVE_OUT_V[358] = 1.002232606e-05;
    CURVE_IN_V[359] = 3.127874934;  CURVE_OUT_V[359] = 8.053813916e-06;
    CURVE_IN_V[360] = 3.136587678;  CURVE_OUT_V[360] = 6.466994542e-06;
    CURVE_IN_V[361] = 3.145300422;  CURVE_OUT_V[361] = 5.189194496e-06;
    CURVE_IN_V[362] = 3.154013165;  CURVE_OUT_V[362] = 4.161226802e-06;
    CURVE_IN_V[363] = 3.162725909;  CURVE_OUT_V[363] = 3.33497772e-06;
    CURVE_IN_V[364] = 3.171438652;  CURVE_OUT_V[364] = 2.671403265e-06;
    CURVE_IN_V[365] = 3.180151396;  CURVE_OUT_V[365] = 2.138871039e-06;
    CURVE_IN_V[366] = 3.188864139;  CURVE_OUT_V[366] = 1.711791973e-06;
    CURVE_IN_V[367] = 3.197576883;  CURVE_OUT_V[367] = 1.369494689e-06;
    CURVE_IN_V[368] = 3.206289626;  CURVE_OUT_V[368] = 1.0953018e-06;
    CURVE_IN_V[369] = 3.21500237;  CURVE_OUT_V[369] = 8.757741064e-07;
    CURVE_IN_V[370] = 3.223715113;  CURVE_OUT_V[370] = 7.000934517e-07;
    CURVE_IN_V[371] = 3.232427857;  CURVE_OUT_V[371] = 5.595601132e-07;
    CURVE_IN_V[372] = 3.241140601;  CURVE_OUT_V[372] = 4.471841942e-07;
    CURVE_IN_V[373] = 3.249853344;  CURVE_OUT_V[373] = 3.573541216e-07;
    CURVE_IN_V[374] = 3.258566088;  CURVE_OUT_V[374] = 2.855681581e-07;
    CURVE_IN_V[375] = 3.267278831;  CURVE_OUT_V[375] = 2.282172966e-07;
    CURVE_IN_V[376] = 3.275991575;  CURVE_OUT_V[376] = 1.824099564e-07;
    CURVE_IN_V[377] = 3.284704318;  CURVE_OUT_V[377] = 1.458306118e-07;
    CURVE_IN_V[378] = 3.293417062;  CURVE_OUT_V[378] = 1.166259364e-07;
    CURVE_IN_V[379] = 3.302129805;  CURVE_OUT_V[379] = 9.331318651e-08;
    CURVE_IN_V[380] = 3.310842549;  CURVE_OUT_V[380] = 7.470657158e-08;
    CURVE_IN_V[381] = 3.319555293;  CURVE_OUT_V[381] = 5.985811286e-08;
    CURVE_IN_V[382] = 3.328268036;  CURVE_OUT_V[382] = 4.801019048e-08;
    CURVE_IN_V[383] = 3.33698078;  CURVE_OUT_V[383] = 3.855748901e-08;
    CURVE_IN_V[384] = 3.345693523;  CURVE_OUT_V[384] = 3.10165035e-08;
    CURVE_IN_V[385] = 3.354406267;  CURVE_OUT_V[385] = 2.500111304e-08;
    CURVE_IN_V[386] = 3.36311901;  CURVE_OUT_V[386] = 2.020302965e-08;
    CURVE_IN_V[387] = 3.371831754;  CURVE_OUT_V[387] = 1.637615447e-08;
    CURVE_IN_V[388] = 3.380544497;  CURVE_OUT_V[388] = 1.332406288e-08;
    CURVE_IN_V[389] = 3.389257241;  CURVE_OUT_V[389] = 1.089000111e-08;
    CURVE_IN_V[390] = 3.397969984;  CURVE_OUT_V[390] = 8.948891506e-09;
    CURVE_IN_V[391] = 3.406682728;  CURVE_OUT_V[391] = 7.400940921e-09;
    CURVE_IN_V[392] = 3.415395472;  CURVE_OUT_V[392] = 6.166539387e-09;
    CURVE_IN_V[393] = 3.424108215;  CURVE_OUT_V[393] = 5.182182785e-09;
    CURVE_IN_V[394] = 3.432820959;  CURVE_OUT_V[394] = 4.397219444e-09;
    CURVE_IN_V[395] = 3.441533702;  CURVE_OUT_V[395] = 3.771251132e-09;
    CURVE_IN_V[396] = 3.450246446;  CURVE_OUT_V[396] = 3.272059202e-09;
    CURVE_IN_V[397] = 3.458959189;  CURVE_OUT_V[397] = 2.873951834e-09;
    CURVE_IN_V[398] = 3.467671933;  CURVE_OUT_V[398] = 2.556439977e-09;
    CURVE_IN_V[399] = 3.476384676;  CURVE_OUT_V[399] = 2.303187164e-09;
    CURVE_IN_V[400] = 3.48509742;  CURVE_OUT_V[400] = 2.10116705e-09;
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
//         199.8 fF, is the load on net aout at instance ro_vco/xinv12 of the
//         parent netlist: explicit capacitance 200 fF (cout 200 fF). It was
//         measured in ngspice with those cards alone on the node, the node
//         driven rail to rail and back by a ramp of 209.7 ps 10%-90%, as
//         (charge in on the rise - charge in on the fall) / (2 x swing),
//         which cancels static conduction. Override per instance, e.g.
//         #(.C_LOAD_F(3.996e-13)) for twice the default; 0.0 is the block's
//         own deck with nothing attached.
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
//         (1017 ps, the longest edge in the table). The DC transfer is
//         therefore the measured one, while an input ramping toward the
//         threshold keeps postponing the update and the output does not move
//         ahead of its delay.
//
// NOTE 8. Load axis. Measured at 0 fF, 99.9 fF, 199.8 fF, 399.6 fF, 799.2 fF,
//         that is 0, 0.5, 1, 2, 4 times the default: zero is the unloaded
//         deck, and 0.5x to 4x spans a factor of 8 around the default for an
//         instance whose fan-out differs from the one measured. Between
//         points delay and time constant are interpolated linearly in load:
//         predicting each interior point from its neighbours, the worst error
//         is 7.89 ps linear in load and 72.9 ps linear in log(load). Outside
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
