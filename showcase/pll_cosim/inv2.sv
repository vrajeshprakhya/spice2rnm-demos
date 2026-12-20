`timescale 1fs/1fs
// inv2: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 192.4 ps rising, 223.8 ps falling), 0.5x..2x.
// Load: C_LOAD_F, default 199.9 fF measured in the parent netlist (see NOTE 2).
// Supply, ground and body pins are declared but not read (see NOTE 3).
// Time: purely event-driven (10 PWL segments, max deviation 0.477% <= 0.5% of swing, exact T_PD at 50%) (see NOTE 1).

module inv2 #(
  parameter real C_LOAD_F = 1.999e-13  // F, output load (see NOTE 1)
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
  localparam real V_THRESHOLD = 1.724865401;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999948;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 2.44187529e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999741;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.7770944;  // V, 10%-90% of the characterized input range, 0.0..3.471368 V

  // Edge timing by input slew (see NOTE 5)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;            // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;   // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 5.594713834e-10;  // s, longest input-event gap read as one ramp (see NOTE 6)
  localparam real T_QUIET_S       = 1.015287102e-09;  // s, settle delay for a change that does not cross (see NOTE 7)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Load axis (see NOTE 8)
  localparam int  N_LOAD    = 5;  // table entries

  // Slew x load tables, set by their initializers and never written (see NOTE 9)
  real SLEW_S [0:N_SLEW-1] = '{9.620473953e-11, 1.412909409e-10, 2.075067203e-10, 3.047544216e-10, 4.475771067e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 9.995e-14, 1.999e-13, 3.998e-13, 7.996e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.589253875e-11, 4.087486181e-11, 4.649108176e-11, 5.274644714e-11, 5.962858009e-11},
    '{7.886271801e-11, 8.971833287e-11, 1.036958966e-10, 1.203029146e-10, 1.394336505e-10},
    '{1.177042192e-10, 1.279919771e-10, 1.437923387e-10, 1.663668062e-10, 1.934868065e-10},
    '{1.959285414e-10, 2.056813109e-10, 2.205975326e-10, 2.434277156e-10, 2.782380105e-10},
    '{3.528287079e-10, 3.621639186e-10, 3.76307806e-10, 3.978273359e-10, 4.306573823e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.43973408e-11, 4.824837575e-11, 5.320020308e-11, 5.913251203e-11, 6.591009818e-11},
    '{1.128667023e-10, 1.193153335e-10, 1.299909296e-10, 1.428811852e-10, 1.588294727e-10},
    '{1.801622224e-10, 1.858003701e-10, 1.952158471e-10, 2.106714289e-10, 2.324722621e-10},
    '{3.150498549e-10, 3.20027755e-10, 3.281945312e-10, 3.416129001e-10, 3.635090912e-10},
    '{5.849250397e-10, 5.894623003e-10, 5.96677515e-10, 6.082921602e-10, 6.271296906e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.475003348e-11, 3.112381802e-11, 4.001355317e-11, 5.200430524e-11, 6.819717097e-11},
    '{5.793364845e-11, 6.241332124e-11, 7.145578498e-11, 8.684559457e-11, 1.084349426e-10},
    '{9.78505718e-11, 9.949840066e-11, 1.04913848e-10, 1.167421611e-10, 1.384863576e-10},
    '{1.813066969e-10, 1.813069454e-10, 1.82058227e-10, 1.875757257e-10, 2.017450702e-10},
    '{3.482192817e-10, 3.482193361e-10, 3.48219426e-10, 3.482196092e-10, 3.518497277e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.031668854e-11, 3.539910884e-11, 4.265271985e-11, 5.349511752e-11, 6.865276339e-11},
    '{9.299668009e-11, 9.57331146e-11, 1.017843828e-10, 1.130521465e-10, 1.306559778e-10},
    '{1.623229297e-10, 1.623403474e-10, 1.652532412e-10, 1.728761509e-10, 1.878881613e-10},
    '{3.014494111e-10, 3.014495131e-10, 3.014497878e-10, 3.031203002e-10, 3.116246279e-10},
    '{5.797024762e-10, 5.797024767e-10, 5.797027414e-10, 5.797030397e-10, 5.797286182e-10}};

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
  localparam real DOMAIN_HI  = 3.471368;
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
    CURVE_IN_V[  1] = 0.00867842;  CURVE_OUT_V[  1] = 3.29999936;
    CURVE_IN_V[  2] = 0.01735684;  CURVE_OUT_V[  2] = 3.2999992;
    CURVE_IN_V[  3] = 0.02603526;  CURVE_OUT_V[  3] = 3.29999901;
    CURVE_IN_V[  4] = 0.03471368;  CURVE_OUT_V[  4] = 3.29999877;
    CURVE_IN_V[  5] = 0.0433921;  CURVE_OUT_V[  5] = 3.29999848;
    CURVE_IN_V[  6] = 0.05207052;  CURVE_OUT_V[  6] = 3.29999811;
    CURVE_IN_V[  7] = 0.06074894;  CURVE_OUT_V[  7] = 3.29999766;
    CURVE_IN_V[  8] = 0.06942736;  CURVE_OUT_V[  8] = 3.2999971;
    CURVE_IN_V[  9] = 0.07810578;  CURVE_OUT_V[  9] = 3.29999641;
    CURVE_IN_V[ 10] = 0.0867842;  CURVE_OUT_V[ 10] = 3.29999556;
    CURVE_IN_V[ 11] = 0.09546262;  CURVE_OUT_V[ 11] = 3.29999451;
    CURVE_IN_V[ 12] = 0.10414104;  CURVE_OUT_V[ 12] = 3.29999321;
    CURVE_IN_V[ 13] = 0.11281946;  CURVE_OUT_V[ 13] = 3.29999161;
    CURVE_IN_V[ 14] = 0.12149788;  CURVE_OUT_V[ 14] = 3.29998963;
    CURVE_IN_V[ 15] = 0.1301763;  CURVE_OUT_V[ 15] = 3.29998721;
    CURVE_IN_V[ 16] = 0.13885472;  CURVE_OUT_V[ 16] = 3.29998423;
    CURVE_IN_V[ 17] = 0.14753314;  CURVE_OUT_V[ 17] = 3.29998057;
    CURVE_IN_V[ 18] = 0.15621156;  CURVE_OUT_V[ 18] = 3.29997609;
    CURVE_IN_V[ 19] = 0.16488998;  CURVE_OUT_V[ 19] = 3.29997061;
    CURVE_IN_V[ 20] = 0.1735684;  CURVE_OUT_V[ 20] = 3.29996391;
    CURVE_IN_V[ 21] = 0.18224682;  CURVE_OUT_V[ 21] = 3.29995573;
    CURVE_IN_V[ 22] = 0.19092524;  CURVE_OUT_V[ 22] = 3.29994576;
    CURVE_IN_V[ 23] = 0.19960366;  CURVE_OUT_V[ 23] = 3.29993363;
    CURVE_IN_V[ 24] = 0.20828208;  CURVE_OUT_V[ 24] = 3.29991891;
    CURVE_IN_V[ 25] = 0.2169605;  CURVE_OUT_V[ 25] = 3.29990106;
    CURVE_IN_V[ 26] = 0.22563892;  CURVE_OUT_V[ 26] = 3.29987946;
    CURVE_IN_V[ 27] = 0.23431734;  CURVE_OUT_V[ 27] = 3.29985338;
    CURVE_IN_V[ 28] = 0.24299576;  CURVE_OUT_V[ 28] = 3.29982195;
    CURVE_IN_V[ 29] = 0.25167418;  CURVE_OUT_V[ 29] = 3.29978413;
    CURVE_IN_V[ 30] = 0.2603526;  CURVE_OUT_V[ 30] = 3.29973873;
    CURVE_IN_V[ 31] = 0.26903102;  CURVE_OUT_V[ 31] = 3.29968435;
    CURVE_IN_V[ 32] = 0.27770944;  CURVE_OUT_V[ 32] = 3.29961935;
    CURVE_IN_V[ 33] = 0.28638786;  CURVE_OUT_V[ 33] = 3.29954186;
    CURVE_IN_V[ 34] = 0.29506628;  CURVE_OUT_V[ 34] = 3.29944969;
    CURVE_IN_V[ 35] = 0.3037447;  CURVE_OUT_V[ 35] = 3.2993404;
    CURVE_IN_V[ 36] = 0.31242312;  CURVE_OUT_V[ 36] = 3.29921117;
    CURVE_IN_V[ 37] = 0.32110154;  CURVE_OUT_V[ 37] = 3.29905891;
    CURVE_IN_V[ 38] = 0.32977996;  CURVE_OUT_V[ 38] = 3.29888015;
    CURVE_IN_V[ 39] = 0.33845838;  CURVE_OUT_V[ 39] = 3.29867116;
    CURVE_IN_V[ 40] = 0.3471368;  CURVE_OUT_V[ 40] = 3.29842791;
    CURVE_IN_V[ 41] = 0.35581522;  CURVE_OUT_V[ 41] = 3.29814615;
    CURVE_IN_V[ 42] = 0.36449364;  CURVE_OUT_V[ 42] = 3.29782151;
    CURVE_IN_V[ 43] = 0.37317206;  CURVE_OUT_V[ 43] = 3.29744953;
    CURVE_IN_V[ 44] = 0.38185048;  CURVE_OUT_V[ 44] = 3.29702583;
    CURVE_IN_V[ 45] = 0.3905289;  CURVE_OUT_V[ 45] = 3.29654617;
    CURVE_IN_V[ 46] = 0.39920732;  CURVE_OUT_V[ 46] = 3.29600659;
    CURVE_IN_V[ 47] = 0.40788574;  CURVE_OUT_V[ 47] = 3.29540353;
    CURVE_IN_V[ 48] = 0.41656416;  CURVE_OUT_V[ 48] = 3.29473389;
    CURVE_IN_V[ 49] = 0.42524258;  CURVE_OUT_V[ 49] = 3.29399515;
    CURVE_IN_V[ 50] = 0.433921;  CURVE_OUT_V[ 50] = 3.29318538;
    CURVE_IN_V[ 51] = 0.44259942;  CURVE_OUT_V[ 51] = 3.29230334;
    CURVE_IN_V[ 52] = 0.45127784;  CURVE_OUT_V[ 52] = 3.29134839;
    CURVE_IN_V[ 53] = 0.45995626;  CURVE_OUT_V[ 53] = 3.29032056;
    CURVE_IN_V[ 54] = 0.46863468;  CURVE_OUT_V[ 54] = 3.28922045;
    CURVE_IN_V[ 55] = 0.4773131;  CURVE_OUT_V[ 55] = 3.28804918;
    CURVE_IN_V[ 56] = 0.48599152;  CURVE_OUT_V[ 56] = 3.28680832;
    CURVE_IN_V[ 57] = 0.49466994;  CURVE_OUT_V[ 57] = 3.2854998;
    CURVE_IN_V[ 58] = 0.50334836;  CURVE_OUT_V[ 58] = 3.28412587;
    CURVE_IN_V[ 59] = 0.51202678;  CURVE_OUT_V[ 59] = 3.28268895;
    CURVE_IN_V[ 60] = 0.5207052;  CURVE_OUT_V[ 60] = 3.2811916;
    CURVE_IN_V[ 61] = 0.52938362;  CURVE_OUT_V[ 61] = 3.27963642;
    CURVE_IN_V[ 62] = 0.53806204;  CURVE_OUT_V[ 62] = 3.27802603;
    CURVE_IN_V[ 63] = 0.54674046;  CURVE_OUT_V[ 63] = 3.27636299;
    CURVE_IN_V[ 64] = 0.55541888;  CURVE_OUT_V[ 64] = 3.27464976;
    CURVE_IN_V[ 65] = 0.5640973;  CURVE_OUT_V[ 65] = 3.27288866;
    CURVE_IN_V[ 66] = 0.57277572;  CURVE_OUT_V[ 66] = 3.27108189;
    CURVE_IN_V[ 67] = 0.58145414;  CURVE_OUT_V[ 67] = 3.26923146;
    CURVE_IN_V[ 68] = 0.59013256;  CURVE_OUT_V[ 68] = 3.26733921;
    CURVE_IN_V[ 69] = 0.59881098;  CURVE_OUT_V[ 69] = 3.2654068;
    CURVE_IN_V[ 70] = 0.6074894;  CURVE_OUT_V[ 70] = 3.26343574;
    CURVE_IN_V[ 71] = 0.61616782;  CURVE_OUT_V[ 71] = 3.26142733;
    CURVE_IN_V[ 72] = 0.62484624;  CURVE_OUT_V[ 72] = 3.25938273;
    CURVE_IN_V[ 73] = 0.63352466;  CURVE_OUT_V[ 73] = 3.25730292;
    CURVE_IN_V[ 74] = 0.64220308;  CURVE_OUT_V[ 74] = 3.25518876;
    CURVE_IN_V[ 75] = 0.6508815;  CURVE_OUT_V[ 75] = 3.25304095;
    CURVE_IN_V[ 76] = 0.65955992;  CURVE_OUT_V[ 76] = 3.25086008;
    CURVE_IN_V[ 77] = 0.66823834;  CURVE_OUT_V[ 77] = 3.24864661;
    CURVE_IN_V[ 78] = 0.67691676;  CURVE_OUT_V[ 78] = 3.24640092;
    CURVE_IN_V[ 79] = 0.68559518;  CURVE_OUT_V[ 79] = 3.24412327;
    CURVE_IN_V[ 80] = 0.6942736;  CURVE_OUT_V[ 80] = 3.24181383;
    CURVE_IN_V[ 81] = 0.70295202;  CURVE_OUT_V[ 81] = 3.23947272;
    CURVE_IN_V[ 82] = 0.71163044;  CURVE_OUT_V[ 82] = 3.23709997;
    CURVE_IN_V[ 83] = 0.72030886;  CURVE_OUT_V[ 83] = 3.23469555;
    CURVE_IN_V[ 84] = 0.72898728;  CURVE_OUT_V[ 84] = 3.23225938;
    CURVE_IN_V[ 85] = 0.7376657;  CURVE_OUT_V[ 85] = 3.22979131;
    CURVE_IN_V[ 86] = 0.74634412;  CURVE_OUT_V[ 86] = 3.22729117;
    CURVE_IN_V[ 87] = 0.75502254;  CURVE_OUT_V[ 87] = 3.22475873;
    CURVE_IN_V[ 88] = 0.76370096;  CURVE_OUT_V[ 88] = 3.22219373;
    CURVE_IN_V[ 89] = 0.77237938;  CURVE_OUT_V[ 89] = 3.21959587;
    CURVE_IN_V[ 90] = 0.7810578;  CURVE_OUT_V[ 90] = 3.21696483;
    CURVE_IN_V[ 91] = 0.78973622;  CURVE_OUT_V[ 91] = 3.21430024;
    CURVE_IN_V[ 92] = 0.79841464;  CURVE_OUT_V[ 92] = 3.21160172;
    CURVE_IN_V[ 93] = 0.80709306;  CURVE_OUT_V[ 93] = 3.20886885;
    CURVE_IN_V[ 94] = 0.81577148;  CURVE_OUT_V[ 94] = 3.2061012;
    CURVE_IN_V[ 95] = 0.8244499;  CURVE_OUT_V[ 95] = 3.20329831;
    CURVE_IN_V[ 96] = 0.83312832;  CURVE_OUT_V[ 96] = 3.20045969;
    CURVE_IN_V[ 97] = 0.84180674;  CURVE_OUT_V[ 97] = 3.19758483;
    CURVE_IN_V[ 98] = 0.85048516;  CURVE_OUT_V[ 98] = 3.1946732;
    CURVE_IN_V[ 99] = 0.85916358;  CURVE_OUT_V[ 99] = 3.19172425;
    CURVE_IN_V[100] = 0.867842;  CURVE_OUT_V[100] = 3.1887374;
    CURVE_IN_V[101] = 0.87652042;  CURVE_OUT_V[101] = 3.18571205;
    CURVE_IN_V[102] = 0.88519884;  CURVE_OUT_V[102] = 3.18264757;
    CURVE_IN_V[103] = 0.89387726;  CURVE_OUT_V[103] = 3.17954331;
    CURVE_IN_V[104] = 0.90255568;  CURVE_OUT_V[104] = 3.17639861;
    CURVE_IN_V[105] = 0.9112341;  CURVE_OUT_V[105] = 3.17321276;
    CURVE_IN_V[106] = 0.91991252;  CURVE_OUT_V[106] = 3.16998504;
    CURVE_IN_V[107] = 0.92859094;  CURVE_OUT_V[107] = 3.16671469;
    CURVE_IN_V[108] = 0.93726936;  CURVE_OUT_V[108] = 3.16340092;
    CURVE_IN_V[109] = 0.94594778;  CURVE_OUT_V[109] = 3.16004294;
    CURVE_IN_V[110] = 0.9546262;  CURVE_OUT_V[110] = 3.15663988;
    CURVE_IN_V[111] = 0.96330462;  CURVE_OUT_V[111] = 3.15319088;
    CURVE_IN_V[112] = 0.97198304;  CURVE_OUT_V[112] = 3.14969502;
    CURVE_IN_V[113] = 0.98066146;  CURVE_OUT_V[113] = 3.14615135;
    CURVE_IN_V[114] = 0.98933988;  CURVE_OUT_V[114] = 3.14255889;
    CURVE_IN_V[115] = 0.9980183;  CURVE_OUT_V[115] = 3.13891661;
    CURVE_IN_V[116] = 1.00669672;  CURVE_OUT_V[116] = 3.13522344;
    CURVE_IN_V[117] = 1.01537514;  CURVE_OUT_V[117] = 3.13147828;
    CURVE_IN_V[118] = 1.02405356;  CURVE_OUT_V[118] = 3.12767995;
    CURVE_IN_V[119] = 1.03273198;  CURVE_OUT_V[119] = 3.12382727;
    CURVE_IN_V[120] = 1.0414104;  CURVE_OUT_V[120] = 3.11991897;
    CURVE_IN_V[121] = 1.05008882;  CURVE_OUT_V[121] = 3.11595373;
    CURVE_IN_V[122] = 1.05876724;  CURVE_OUT_V[122] = 3.1119302;
    CURVE_IN_V[123] = 1.06744566;  CURVE_OUT_V[123] = 3.10784695;
    CURVE_IN_V[124] = 1.07612408;  CURVE_OUT_V[124] = 3.10370248;
    CURVE_IN_V[125] = 1.0848025;  CURVE_OUT_V[125] = 3.09949525;
    CURVE_IN_V[126] = 1.09348092;  CURVE_OUT_V[126] = 3.09522362;
    CURVE_IN_V[127] = 1.10215934;  CURVE_OUT_V[127] = 3.09088589;
    CURVE_IN_V[128] = 1.11083776;  CURVE_OUT_V[128] = 3.08648029;
    CURVE_IN_V[129] = 1.11951618;  CURVE_OUT_V[129] = 3.08200495;
    CURVE_IN_V[130] = 1.1281946;  CURVE_OUT_V[130] = 3.07745792;
    CURVE_IN_V[131] = 1.13687302;  CURVE_OUT_V[131] = 3.07283716;
    CURVE_IN_V[132] = 1.14555144;  CURVE_OUT_V[132] = 3.06814052;
    CURVE_IN_V[133] = 1.15422986;  CURVE_OUT_V[133] = 3.06336575;
    CURVE_IN_V[134] = 1.16290828;  CURVE_OUT_V[134] = 3.05851049;
    CURVE_IN_V[135] = 1.1715867;  CURVE_OUT_V[135] = 3.05357226;
    CURVE_IN_V[136] = 1.18026512;  CURVE_OUT_V[136] = 3.04854845;
    CURVE_IN_V[137] = 1.18894354;  CURVE_OUT_V[137] = 3.04343629;
    CURVE_IN_V[138] = 1.19762196;  CURVE_OUT_V[138] = 3.03823291;
    CURVE_IN_V[139] = 1.20630038;  CURVE_OUT_V[139] = 3.03293525;
    CURVE_IN_V[140] = 1.2149788;  CURVE_OUT_V[140] = 3.02754009;
    CURVE_IN_V[141] = 1.22365722;  CURVE_OUT_V[141] = 3.02204402;
    CURVE_IN_V[142] = 1.23233564;  CURVE_OUT_V[142] = 3.01644346;
    CURVE_IN_V[143] = 1.24101406;  CURVE_OUT_V[143] = 3.01073459;
    CURVE_IN_V[144] = 1.24969248;  CURVE_OUT_V[144] = 3.00491339;
    CURVE_IN_V[145] = 1.2583709;  CURVE_OUT_V[145] = 2.99897557;
    CURVE_IN_V[146] = 1.26704932;  CURVE_OUT_V[146] = 2.9929166;
    CURVE_IN_V[147] = 1.27572774;  CURVE_OUT_V[147] = 2.98673165;
    CURVE_IN_V[148] = 1.28440616;  CURVE_OUT_V[148] = 2.98041558;
    CURVE_IN_V[149] = 1.29308458;  CURVE_OUT_V[149] = 2.97396292;
    CURVE_IN_V[150] = 1.301763;  CURVE_OUT_V[150] = 2.96736781;
    CURVE_IN_V[151] = 1.31044142;  CURVE_OUT_V[151] = 2.96062399;
    CURVE_IN_V[152] = 1.31911984;  CURVE_OUT_V[152] = 2.95372478;
    CURVE_IN_V[153] = 1.32779826;  CURVE_OUT_V[153] = 2.94666299;
    CURVE_IN_V[154] = 1.33647668;  CURVE_OUT_V[154] = 2.93943089;
    CURVE_IN_V[155] = 1.3451551;  CURVE_OUT_V[155] = 2.93202017;
    CURVE_IN_V[156] = 1.35383352;  CURVE_OUT_V[156] = 2.92442186;
    CURVE_IN_V[157] = 1.36251194;  CURVE_OUT_V[157] = 2.91662625;
    CURVE_IN_V[158] = 1.37119036;  CURVE_OUT_V[158] = 2.90862284;
    CURVE_IN_V[159] = 1.37986878;  CURVE_OUT_V[159] = 2.90040021;
    CURVE_IN_V[160] = 1.3885472;  CURVE_OUT_V[160] = 2.89194591;
    CURVE_IN_V[161] = 1.39722562;  CURVE_OUT_V[161] = 2.88324636;
    CURVE_IN_V[162] = 1.40590404;  CURVE_OUT_V[162] = 2.87428667;
    CURVE_IN_V[163] = 1.41458246;  CURVE_OUT_V[163] = 2.86505049;
    CURVE_IN_V[164] = 1.42326088;  CURVE_OUT_V[164] = 2.85551977;
    CURVE_IN_V[165] = 1.4319393;  CURVE_OUT_V[165] = 2.84567456;
    CURVE_IN_V[166] = 1.44061772;  CURVE_OUT_V[166] = 2.83549266;
    CURVE_IN_V[167] = 1.44929614;  CURVE_OUT_V[167] = 2.82494932;
    CURVE_IN_V[168] = 1.45797456;  CURVE_OUT_V[168] = 2.81401676;
    CURVE_IN_V[169] = 1.46665298;  CURVE_OUT_V[169] = 2.8026637;
    CURVE_IN_V[170] = 1.4753314;  CURVE_OUT_V[170] = 2.79085466;
    CURVE_IN_V[171] = 1.48400982;  CURVE_OUT_V[171] = 2.77854918;
    CURVE_IN_V[172] = 1.49268824;  CURVE_OUT_V[172] = 2.76570083;
    CURVE_IN_V[173] = 1.50136666;  CURVE_OUT_V[173] = 2.75225588;
    CURVE_IN_V[174] = 1.51004508;  CURVE_OUT_V[174] = 2.73815165;
    CURVE_IN_V[175] = 1.5187235;  CURVE_OUT_V[175] = 2.72331439;
    CURVE_IN_V[176] = 1.52740192;  CURVE_OUT_V[176] = 2.70765635;
    CURVE_IN_V[177] = 1.53608034;  CURVE_OUT_V[177] = 2.69107198;
    CURVE_IN_V[178] = 1.54475876;  CURVE_OUT_V[178] = 2.67343267;
    CURVE_IN_V[179] = 1.55343718;  CURVE_OUT_V[179] = 2.65457947;
    CURVE_IN_V[180] = 1.5621156;  CURVE_OUT_V[180] = 2.63431286;
    CURVE_IN_V[181] = 1.57079402;  CURVE_OUT_V[181] = 2.61237829;
    CURVE_IN_V[182] = 1.57947244;  CURVE_OUT_V[182] = 2.58844571;
    CURVE_IN_V[183] = 1.58815086;  CURVE_OUT_V[183] = 2.5620819;
    CURVE_IN_V[184] = 1.59682928;  CURVE_OUT_V[184] = 2.53271757;
    CURVE_IN_V[185] = 1.6055077;  CURVE_OUT_V[185] = 2.49962554;
    CURVE_IN_V[186] = 1.61418612;  CURVE_OUT_V[186] = 2.46196543;
    CURVE_IN_V[187] = 1.62286454;  CURVE_OUT_V[187] = 2.41899972;
    CURVE_IN_V[188] = 1.63154296;  CURVE_OUT_V[188] = 2.37047848;
    CURVE_IN_V[189] = 1.64022138;  CURVE_OUT_V[189] = 2.31680832;
    CURVE_IN_V[190] = 1.6488998;  CURVE_OUT_V[190] = 2.2587322;
    CURVE_IN_V[191] = 1.65757822;  CURVE_OUT_V[191] = 2.19696601;
    CURVE_IN_V[192] = 1.66625664;  CURVE_OUT_V[192] = 2.13210715;
    CURVE_IN_V[193] = 1.67493506;  CURVE_OUT_V[193] = 2.06467347;
    CURVE_IN_V[194] = 1.68361348;  CURVE_OUT_V[194] = 1.99514435;
    CURVE_IN_V[195] = 1.6922919;  CURVE_OUT_V[195] = 1.92398155;
    CURVE_IN_V[196] = 1.70097032;  CURVE_OUT_V[196] = 1.85163724;
    CURVE_IN_V[197] = 1.70964874;  CURVE_OUT_V[197] = 1.77855663;
    CURVE_IN_V[198] = 1.71832716;  CURVE_OUT_V[198] = 1.70517892;
    CURVE_IN_V[199] = 1.72700558;  CURVE_OUT_V[199] = 1.6319378;
    CURVE_IN_V[200] = 1.735684;  CURVE_OUT_V[200] = 1.55926173;
    CURVE_IN_V[201] = 1.74436242;  CURVE_OUT_V[201] = 1.48757353;
    CURVE_IN_V[202] = 1.75304084;  CURVE_OUT_V[202] = 1.4172886;
    CURVE_IN_V[203] = 1.76171926;  CURVE_OUT_V[203] = 1.34881129;
    CURVE_IN_V[204] = 1.77039768;  CURVE_OUT_V[204] = 1.28252877;
    CURVE_IN_V[205] = 1.7790761;  CURVE_OUT_V[205] = 1.21880227;
    CURVE_IN_V[206] = 1.78775452;  CURVE_OUT_V[206] = 1.15795615;
    CURVE_IN_V[207] = 1.79643294;  CURVE_OUT_V[207] = 1.10026563;
    CURVE_IN_V[208] = 1.80511136;  CURVE_OUT_V[208] = 1.04594498;
    CURVE_IN_V[209] = 1.81378978;  CURVE_OUT_V[209] = 0.995138389;
    CURVE_IN_V[210] = 1.8224682;  CURVE_OUT_V[210] = 0.947915862;
    CURVE_IN_V[211] = 1.83114662;  CURVE_OUT_V[211] = 0.904275455;
    CURVE_IN_V[212] = 1.83982504;  CURVE_OUT_V[212] = 0.864149917;
    CURVE_IN_V[213] = 1.84850346;  CURVE_OUT_V[213] = 0.827410429;
    CURVE_IN_V[214] = 1.85718188;  CURVE_OUT_V[214] = 0.793860383;
    CURVE_IN_V[215] = 1.8658603;  CURVE_OUT_V[215] = 0.76322896;
    CURVE_IN_V[216] = 1.87453872;  CURVE_OUT_V[216] = 0.735188346;
    CURVE_IN_V[217] = 1.88321714;  CURVE_OUT_V[217] = 0.709395676;
    CURVE_IN_V[218] = 1.89189556;  CURVE_OUT_V[218] = 0.685532755;
    CURVE_IN_V[219] = 1.90057398;  CURVE_OUT_V[219] = 0.663325638;
    CURVE_IN_V[220] = 1.9092524;  CURVE_OUT_V[220] = 0.642547024;
    CURVE_IN_V[221] = 1.91793082;  CURVE_OUT_V[221] = 0.6230107;
    CURVE_IN_V[222] = 1.92660924;  CURVE_OUT_V[222] = 0.604564082;
    CURVE_IN_V[223] = 1.93528766;  CURVE_OUT_V[223] = 0.58708137;
    CURVE_IN_V[224] = 1.94396608;  CURVE_OUT_V[224] = 0.570457945;
    CURVE_IN_V[225] = 1.9526445;  CURVE_OUT_V[225] = 0.554605989;
    CURVE_IN_V[226] = 1.96132292;  CURVE_OUT_V[226] = 0.539451109;
    CURVE_IN_V[227] = 1.97000134;  CURVE_OUT_V[227] = 0.524929734;
    CURVE_IN_V[228] = 1.97867976;  CURVE_OUT_V[228] = 0.510987101;
    CURVE_IN_V[229] = 1.98735818;  CURVE_OUT_V[229] = 0.497575684;
    CURVE_IN_V[230] = 1.9960366;  CURVE_OUT_V[230] = 0.484653955;
    CURVE_IN_V[231] = 2.00471502;  CURVE_OUT_V[231] = 0.4721854;
    CURVE_IN_V[232] = 2.01339344;  CURVE_OUT_V[232] = 0.46013773;
    CURVE_IN_V[233] = 2.02207186;  CURVE_OUT_V[233] = 0.448482242;
    CURVE_IN_V[234] = 2.03075028;  CURVE_OUT_V[234] = 0.437193297;
    CURVE_IN_V[235] = 2.0394287;  CURVE_OUT_V[235] = 0.426247891;
    CURVE_IN_V[236] = 2.04810712;  CURVE_OUT_V[236] = 0.415625302;
    CURVE_IN_V[237] = 2.05678554;  CURVE_OUT_V[237] = 0.40530679;
    CURVE_IN_V[238] = 2.06546396;  CURVE_OUT_V[238] = 0.395275349;
    CURVE_IN_V[239] = 2.07414238;  CURVE_OUT_V[239] = 0.385515498;
    CURVE_IN_V[240] = 2.0828208;  CURVE_OUT_V[240] = 0.376013098;
    CURVE_IN_V[241] = 2.09149922;  CURVE_OUT_V[241] = 0.366755202;
    CURVE_IN_V[242] = 2.10017764;  CURVE_OUT_V[242] = 0.357729925;
    CURVE_IN_V[243] = 2.10885606;  CURVE_OUT_V[243] = 0.348926326;
    CURVE_IN_V[244] = 2.11753448;  CURVE_OUT_V[244] = 0.340334312;
    CURVE_IN_V[245] = 2.1262129;  CURVE_OUT_V[245] = 0.331944553;
    CURVE_IN_V[246] = 2.13489132;  CURVE_OUT_V[246] = 0.323748404;
    CURVE_IN_V[247] = 2.14356974;  CURVE_OUT_V[247] = 0.315737844;
    CURVE_IN_V[248] = 2.15224816;  CURVE_OUT_V[248] = 0.307905414;
    CURVE_IN_V[249] = 2.16092658;  CURVE_OUT_V[249] = 0.300244166;
    CURVE_IN_V[250] = 2.169605;  CURVE_OUT_V[250] = 0.292747622;
    CURVE_IN_V[251] = 2.17828342;  CURVE_OUT_V[251] = 0.285409728;
    CURVE_IN_V[252] = 2.18696184;  CURVE_OUT_V[252] = 0.278224822;
    CURVE_IN_V[253] = 2.19564026;  CURVE_OUT_V[253] = 0.271187597;
    CURVE_IN_V[254] = 2.20431868;  CURVE_OUT_V[254] = 0.26429308;
    CURVE_IN_V[255] = 2.2129971;  CURVE_OUT_V[255] = 0.257536599;
    CURVE_IN_V[256] = 2.22167552;  CURVE_OUT_V[256] = 0.250913762;
    CURVE_IN_V[257] = 2.23035394;  CURVE_OUT_V[257] = 0.244420438;
    CURVE_IN_V[258] = 2.23903236;  CURVE_OUT_V[258] = 0.238052734;
    CURVE_IN_V[259] = 2.24771078;  CURVE_OUT_V[259] = 0.231806982;
    CURVE_IN_V[260] = 2.2563892;  CURVE_OUT_V[260] = 0.22567972;
    CURVE_IN_V[261] = 2.26506762;  CURVE_OUT_V[261] = 0.219667681;
    CURVE_IN_V[262] = 2.27374604;  CURVE_OUT_V[262] = 0.213767778;
    CURVE_IN_V[263] = 2.28242446;  CURVE_OUT_V[263] = 0.207977095;
    CURVE_IN_V[264] = 2.29110288;  CURVE_OUT_V[264] = 0.202292874;
    CURVE_IN_V[265] = 2.2997813;  CURVE_OUT_V[265] = 0.19671251;
    CURVE_IN_V[266] = 2.30845972;  CURVE_OUT_V[266] = 0.191233546;
    CURVE_IN_V[267] = 2.31713814;  CURVE_OUT_V[267] = 0.185853662;
    CURVE_IN_V[268] = 2.32581656;  CURVE_OUT_V[268] = 0.180570682;
    CURVE_IN_V[269] = 2.33449498;  CURVE_OUT_V[269] = 0.175382578;
    CURVE_IN_V[270] = 2.3431734;  CURVE_OUT_V[270] = 0.170287485;
    CURVE_IN_V[271] = 2.35185182;  CURVE_OUT_V[271] = 0.165283743;
    CURVE_IN_V[272] = 2.36053024;  CURVE_OUT_V[272] = 0.160369969;
    CURVE_IN_V[273] = 2.36920866;  CURVE_OUT_V[273] = 0.155545202;
    CURVE_IN_V[274] = 2.37788708;  CURVE_OUT_V[274] = 0.150809079;
    CURVE_IN_V[275] = 2.3865655;  CURVE_OUT_V[275] = 0.146161729;
    CURVE_IN_V[276] = 2.39524392;  CURVE_OUT_V[276] = 0.141602718;
    CURVE_IN_V[277] = 2.40392234;  CURVE_OUT_V[277] = 0.137129758;
    CURVE_IN_V[278] = 2.41260076;  CURVE_OUT_V[278] = 0.132739396;
    CURVE_IN_V[279] = 2.42127918;  CURVE_OUT_V[279] = 0.128428522;
    CURVE_IN_V[280] = 2.4299576;  CURVE_OUT_V[280] = 0.124194798;
    CURVE_IN_V[281] = 2.43863602;  CURVE_OUT_V[281] = 0.120036459;
    CURVE_IN_V[282] = 2.44731444;  CURVE_OUT_V[282] = 0.115952083;
    CURVE_IN_V[283] = 2.45599286;  CURVE_OUT_V[283] = 0.111940464;
    CURVE_IN_V[284] = 2.46467128;  CURVE_OUT_V[284] = 0.108000538;
    CURVE_IN_V[285] = 2.4733497;  CURVE_OUT_V[285] = 0.104131348;
    CURVE_IN_V[286] = 2.48202812;  CURVE_OUT_V[286] = 0.100332025;
    CURVE_IN_V[287] = 2.49070654;  CURVE_OUT_V[287] = 0.096601774;
    CURVE_IN_V[288] = 2.49938496;  CURVE_OUT_V[288] = 0.0929398734;
    CURVE_IN_V[289] = 2.50806338;  CURVE_OUT_V[289] = 0.0893456686;
    CURVE_IN_V[290] = 2.5167418;  CURVE_OUT_V[290] = 0.0858185731;
    CURVE_IN_V[291] = 2.52542022;  CURVE_OUT_V[291] = 0.082358068;
    CURVE_IN_V[292] = 2.53409864;  CURVE_OUT_V[292] = 0.0789637043;
    CURVE_IN_V[293] = 2.54277706;  CURVE_OUT_V[293] = 0.0756351047;
    CURVE_IN_V[294] = 2.55145548;  CURVE_OUT_V[294] = 0.0723719669;
    CURVE_IN_V[295] = 2.5601339;  CURVE_OUT_V[295] = 0.0691740671;
    CURVE_IN_V[296] = 2.56881232;  CURVE_OUT_V[296] = 0.0660412642;
    CURVE_IN_V[297] = 2.57749074;  CURVE_OUT_V[297] = 0.0629735046;
    CURVE_IN_V[298] = 2.58616916;  CURVE_OUT_V[298] = 0.059970827;
    CURVE_IN_V[299] = 2.59484758;  CURVE_OUT_V[299] = 0.0570333682;
    CURVE_IN_V[300] = 2.603526;  CURVE_OUT_V[300] = 0.0541613685;
    CURVE_IN_V[301] = 2.61220442;  CURVE_OUT_V[301] = 0.0513551776;
    CURVE_IN_V[302] = 2.62088284;  CURVE_OUT_V[302] = 0.0486152597;
    CURVE_IN_V[303] = 2.62956126;  CURVE_OUT_V[303] = 0.0459421995;
    CURVE_IN_V[304] = 2.63823968;  CURVE_OUT_V[304] = 0.0433367058;
    CURVE_IN_V[305] = 2.6469181;  CURVE_OUT_V[305] = 0.040799616;
    CURVE_IN_V[306] = 2.65559652;  CURVE_OUT_V[306] = 0.0383318971;
    CURVE_IN_V[307] = 2.66427494;  CURVE_OUT_V[307] = 0.0359346468;
    CURVE_IN_V[308] = 2.67295336;  CURVE_OUT_V[308] = 0.0336090902;
    CURVE_IN_V[309] = 2.68163178;  CURVE_OUT_V[309] = 0.0313565746;
    CURVE_IN_V[310] = 2.6903102;  CURVE_OUT_V[310] = 0.0291785596;
    CURVE_IN_V[311] = 2.69898862;  CURVE_OUT_V[311] = 0.0270766031;
    CURVE_IN_V[312] = 2.70766704;  CURVE_OUT_V[312] = 0.0250523414;
    CURVE_IN_V[313] = 2.71634546;  CURVE_OUT_V[313] = 0.0231074634;
    CURVE_IN_V[314] = 2.72502388;  CURVE_OUT_V[314] = 0.021243678;
    CURVE_IN_V[315] = 2.7337023;  CURVE_OUT_V[315] = 0.0194626746;
    CURVE_IN_V[316] = 2.74238072;  CURVE_OUT_V[316] = 0.0177660757;
    CURVE_IN_V[317] = 2.75105914;  CURVE_OUT_V[317] = 0.016155383;
    CURVE_IN_V[318] = 2.75973756;  CURVE_OUT_V[318] = 0.0146319165;
    CURVE_IN_V[319] = 2.76841598;  CURVE_OUT_V[319] = 0.0131967492;
    CURVE_IN_V[320] = 2.7770944;  CURVE_OUT_V[320] = 0.0118506378;
    CURVE_IN_V[321] = 2.78577282;  CURVE_OUT_V[321] = 0.0105939537;
    CURVE_IN_V[322] = 2.79445124;  CURVE_OUT_V[322] = 0.00942661562;
    CURVE_IN_V[323] = 2.80312966;  CURVE_OUT_V[323] = 0.00834802972;
    CURVE_IN_V[324] = 2.81180808;  CURVE_OUT_V[324] = 0.00735703995;
    CURVE_IN_V[325] = 2.8204865;  CURVE_OUT_V[325] = 0.00645189331;
    CURVE_IN_V[326] = 2.82916492;  CURVE_OUT_V[326] = 0.00563022401;
    CURVE_IN_V[327] = 2.83784334;  CURVE_OUT_V[327] = 0.00488905946;
    CURVE_IN_V[328] = 2.84652176;  CURVE_OUT_V[328] = 0.00422485002;
    CURVE_IN_V[329] = 2.85520018;  CURVE_OUT_V[329] = 0.00363352285;
    CURVE_IN_V[330] = 2.8638786;  CURVE_OUT_V[330] = 0.00311055821;
    CURVE_IN_V[331] = 2.87255702;  CURVE_OUT_V[331] = 0.0026510849;
    CURVE_IN_V[332] = 2.88123544;  CURVE_OUT_V[332] = 0.00224998962;
    CURVE_IN_V[333] = 2.88991386;  CURVE_OUT_V[333] = 0.00190203379;
    CURVE_IN_V[334] = 2.89859228;  CURVE_OUT_V[334] = 0.00160197087;
    CURVE_IN_V[335] = 2.9072707;  CURVE_OUT_V[335] = 0.001344657;
    CURVE_IN_V[336] = 2.91594912;  CURVE_OUT_V[336] = 0.00112514886;
    CURVE_IN_V[337] = 2.92462754;  CURVE_OUT_V[337] = 0.000938784026;
    CURVE_IN_V[338] = 2.93330596;  CURVE_OUT_V[338] = 0.000781240942;
    CURVE_IN_V[339] = 2.94198438;  CURVE_OUT_V[339] = 0.000648577654;
    CURVE_IN_V[340] = 2.9506628;  CURVE_OUT_V[340] = 0.000537250407;
    CURVE_IN_V[341] = 2.95934122;  CURVE_OUT_V[341] = 0.000444114554;
    CURVE_IN_V[342] = 2.96801964;  CURVE_OUT_V[342] = 0.000366411237;
    CURVE_IN_V[343] = 2.97669806;  CURVE_OUT_V[343] = 0.000301743686;
    CURVE_IN_V[344] = 2.98537648;  CURVE_OUT_V[344] = 0.000248046846;
    CURVE_IN_V[345] = 2.9940549;  CURVE_OUT_V[345] = 0.000203553607;
    CURVE_IN_V[346] = 3.00273332;  CURVE_OUT_V[346] = 0.000166760227;
    CURVE_IN_V[347] = 3.01141174;  CURVE_OUT_V[347] = 0.000136392841;
    CURVE_IN_V[348] = 3.02009016;  CURVE_OUT_V[348] = 0.000111376264;
    CURVE_IN_V[349] = 3.02876858;  CURVE_OUT_V[349] = 9.08057445e-05;
    CURVE_IN_V[350] = 3.037447;  CURVE_OUT_V[350] = 7.39219138e-05;
    CURVE_IN_V[351] = 3.04612542;  CURVE_OUT_V[351] = 6.00889059e-05;
    CURVE_IN_V[352] = 3.05480384;  CURVE_OUT_V[352] = 4.87754321e-05;
    CURVE_IN_V[353] = 3.06348226;  CURVE_OUT_V[353] = 3.95385319e-05;
    CURVE_IN_V[354] = 3.07216068;  CURVE_OUT_V[354] = 3.20096819e-05;
    CURVE_IN_V[355] = 3.0808391;  CURVE_OUT_V[355] = 2.58829581e-05;
    CURVE_IN_V[356] = 3.08951752;  CURVE_OUT_V[356] = 2.09049691e-05;
    CURVE_IN_V[357] = 3.09819594;  CURVE_OUT_V[357] = 1.68663097e-05;
    CURVE_IN_V[358] = 3.10687436;  CURVE_OUT_V[358] = 1.35943183e-05;
    CURVE_IN_V[359] = 3.11555278;  CURVE_OUT_V[359] = 1.09469509e-05;
    CURVE_IN_V[360] = 3.1242312;  CURVE_OUT_V[360] = 8.80761177e-06;
    CURVE_IN_V[361] = 3.13290962;  CURVE_OUT_V[361] = 7.08080049e-06;
    CURVE_IN_V[362] = 3.14158804;  CURVE_OUT_V[362] = 5.68845838e-06;
    CURVE_IN_V[363] = 3.15026646;  CURVE_OUT_V[363] = 4.56690991e-06;
    CURVE_IN_V[364] = 3.15894488;  CURVE_OUT_V[364] = 3.6643104e-06;
    CURVE_IN_V[365] = 3.1676233;  CURVE_OUT_V[365] = 2.93852277e-06;
    CURVE_IN_V[366] = 3.17630172;  CURVE_OUT_V[366] = 2.35535672e-06;
    CURVE_IN_V[367] = 3.18498014;  CURVE_OUT_V[367] = 1.88711287e-06;
    CURVE_IN_V[368] = 3.19365856;  CURVE_OUT_V[368] = 1.51138258e-06;
    CURVE_IN_V[369] = 3.20233698;  CURVE_OUT_V[369] = 1.21006125e-06;
    CURVE_IN_V[370] = 3.2110154;  CURVE_OUT_V[370] = 9.68539409e-07;
    CURVE_IN_V[371] = 3.21969382;  CURVE_OUT_V[371] = 7.75040994e-07;
    CURVE_IN_V[372] = 3.22837224;  CURVE_OUT_V[372] = 6.20083471e-07;
    CURVE_IN_V[373] = 3.23705066;  CURVE_OUT_V[373] = 4.96038165e-07;
    CURVE_IN_V[374] = 3.24572908;  CURVE_OUT_V[374] = 3.96772971e-07;
    CURVE_IN_V[375] = 3.2544075;  CURVE_OUT_V[375] = 3.17362498e-07;
    CURVE_IN_V[376] = 3.26308592;  CURVE_OUT_V[376] = 2.53853327e-07;
    CURVE_IN_V[377] = 3.27176434;  CURVE_OUT_V[377] = 2.03074171e-07;
    CURVE_IN_V[378] = 3.28044276;  CURVE_OUT_V[378] = 1.62482566e-07;
    CURVE_IN_V[379] = 3.28912118;  CURVE_OUT_V[379] = 1.30041214e-07;
    CURVE_IN_V[380] = 3.2977996;  CURVE_OUT_V[380] = 1.04118353e-07;
    CURVE_IN_V[381] = 3.30647802;  CURVE_OUT_V[381] = 8.34075639e-08;
    CURVE_IN_V[382] = 3.31515644;  CURVE_OUT_V[382] = 6.68632914e-08;
    CURVE_IN_V[383] = 3.32383486;  CURVE_OUT_V[383] = 5.36490283e-08;
    CURVE_IN_V[384] = 3.33251328;  CURVE_OUT_V[384] = 4.30957168e-08;
    CURVE_IN_V[385] = 3.3411917;  CURVE_OUT_V[385] = 3.46683709e-08;
    CURVE_IN_V[386] = 3.34987012;  CURVE_OUT_V[386] = 2.79393118e-08;
    CURVE_IN_V[387] = 3.35854854;  CURVE_OUT_V[387] = 2.25667151e-08;
    CURVE_IN_V[388] = 3.36722696;  CURVE_OUT_V[388] = 1.82774307e-08;
    CURVE_IN_V[389] = 3.37590538;  CURVE_OUT_V[389] = 1.48532204e-08;
    CURVE_IN_V[390] = 3.3845838;  CURVE_OUT_V[390] = 1.21197463e-08;
    CURVE_IN_V[391] = 3.39326222;  CURVE_OUT_V[391] = 9.93775825e-09;
    CURVE_IN_V[392] = 3.40194064;  CURVE_OUT_V[392] = 8.19604631e-09;
    CURVE_IN_V[393] = 3.41061906;  CURVE_OUT_V[393] = 6.80580332e-09;
    CURVE_IN_V[394] = 3.41929748;  CURVE_OUT_V[394] = 5.69611863e-09;
    CURVE_IN_V[395] = 3.4279759;  CURVE_OUT_V[395] = 4.81037685e-09;
    CURVE_IN_V[396] = 3.43665432;  CURVE_OUT_V[396] = 4.10337892e-09;
    CURVE_IN_V[397] = 3.44533274;  CURVE_OUT_V[397] = 3.53904322e-09;
    CURVE_IN_V[398] = 3.45401116;  CURVE_OUT_V[398] = 3.08856734e-09;
    CURVE_IN_V[399] = 3.46268958;  CURVE_OUT_V[399] = 2.7289614e-09;
    CURVE_IN_V[400] = 3.471368;  CURVE_OUT_V[400] = 2.44187529e-09;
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
//         199.9 fF, is the load on net aout at instance ro_vco/xinv12 of the
//         parent netlist: explicit capacitance 200 fF (cout 200 fF). It was
//         measured in ngspice with those cards alone on the node, the node
//         driven rail to rail and back by a ramp of 207.5 ps 10%-90%, as
//         (charge in on the rise - charge in on the fall) / (2 x swing),
//         which cancels static conduction. Override per instance, e.g.
//         #(.C_LOAD_F(3.998e-13)) for twice the default; 0.0 is the block's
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
//         (1015 ps, the longest edge in the table). The DC transfer is
//         therefore the measured one, while an input ramping toward the
//         threshold keeps postponing the update and the output does not move
//         ahead of its delay.
//
// NOTE 8. Load axis. Measured at 0 fF, 99.95 fF, 199.9 fF, 399.8 fF, 799.6
//         fF, that is 0, 0.5, 1, 2, 4 times the default: zero is the unloaded
//         deck, and 0.5x to 4x spans a factor of 8 around the default for an
//         instance whose fan-out differs from the one measured. Between
//         points delay and time constant are interpolated linearly in load:
//         predicting each interior point from its neighbours, the worst error
//         is 7.86 ps linear in load and 73.2 ps linear in log(load). Outside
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
