`timescale 1fs/1fs
// inv2: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 193.5 ps rising, 224.5 ps falling), 0.5x..2x.
// Load: C_LOAD_F, default 199.8 fF measured in the parent netlist (see NOTE 2).
// Supply, ground and body pins are declared but not read (see NOTE 3).
// Time: purely event-driven (10 PWL segments, max deviation 0.477% <= 0.5% of swing, exact T_PD at 50%) (see NOTE 1).

module inv2 #(
  parameter real C_LOAD_F = 1.998e-13  // F, output load (see NOTE 1)
) (
  input  s2r_nets_pkg::s2r_v dd_v,   // unused: not a signal path for this block: the model is from in to out
  input  s2r_nets_pkg::s2r_v ss_v,   // unused: not a signal path for this block: the model is from in to out
  input  s2r_nets_pkg::s2r_v sub_v,   // unused: not a signal path for this block: the model is from in to out
  input  s2r_nets_pkg::s2r_v well_v,   // unused: not a signal path for this block: the model is from in to out
  input  wreal               in_v,
  output s2r_nets_pkg::s2r_v out_v
);

  // A procedure cannot assign a net: the logic writes out_v__d and this assign drives out_v.
  real out_v__d;
  assign out_v = out_v__d;

  // Switching point and rails, from the measured static curve (see NOTE 4)
  localparam real V_THRESHOLD = 1.724863111;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999948;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 2.13469107e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999741;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.7868064;  // V, 10%-90% of the characterized input range, 0.0..3.483508 V

  // Edge timing by input slew (see NOTE 5)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;            // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;   // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 5.611912663e-10;  // s, longest input-event gap read as one ramp (see NOTE 6)
  localparam real T_QUIET_S       = 1.014380835e-09;  // s, settle delay for a change that does not cross (see NOTE 7)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Load axis (see NOTE 8)
  localparam int  N_LOAD    = 5;  // table entries

  // Slew x load tables, set by their initializers and never written (see NOTE 9)
  real SLEW_S [0:N_SLEW-1] = '{9.674297287e-11, 1.419923001e-10, 2.08405972e-10, 3.058831297e-10, 4.48953013e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 9.99e-14, 1.998e-13, 3.996e-13, 7.992e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.591831443e-11, 4.089491583e-11, 4.650269019e-11, 5.27514242e-11, 5.962156969e-11},
    '{7.889547836e-11, 8.97531419e-11, 1.037080934e-10, 1.202866471e-10, 1.393786981e-10},
    '{1.17718653e-10, 1.280080117e-10, 1.438007257e-10, 1.66340479e-10, 1.934067429e-10},
    '{1.95905168e-10, 2.056589912e-10, 2.205675705e-10, 2.433720131e-10, 2.78119152e-10},
    '{3.527278414e-10, 3.620641586e-10, 3.762007434e-10, 3.976959012e-10, 4.304662462e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.441551192e-11, 4.826563669e-11, 5.321107496e-11, 5.913322192e-11, 6.590965994e-11},
    '{1.12711599e-10, 1.192460848e-10, 1.29983461e-10, 1.428522974e-10, 1.587718779e-10},
    '{1.797308486e-10, 1.85458411e-10, 1.949912984e-10, 2.105928566e-10, 2.323768813e-10},
    '{3.140686208e-10, 3.191376868e-10, 3.274286614e-10, 3.410106913e-10, 3.631129548e-10},
    '{5.82847064e-10, 5.874762263e-10, 5.948194371e-10, 6.066083453e-10, 6.25677259e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.477829782e-11, 3.115059076e-11, 4.003604151e-11, 5.201631508e-11, 6.816305159e-11},
    '{5.792910854e-11, 6.241804345e-11, 7.146281953e-11, 8.684181615e-11, 1.083859553e-10},
    '{9.780868278e-11, 9.947020548e-11, 1.048946146e-10, 1.167161203e-10, 1.384245629e-10},
    '{1.812231947e-10, 1.812234519e-10, 1.819822549e-10, 1.875026784e-10, 2.016511331e-10},
    '{3.480523186e-10, 3.480524602e-10, 3.48052317e-10, 3.480529069e-10, 3.516818759e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.038202373e-11, 3.542153283e-11, 4.267235277e-11, 5.349234588e-11, 6.861188242e-11},
    '{9.27475601e-11, 9.555073189e-11, 1.016813166e-10, 1.130359307e-10, 1.30609219e-10},
    '{1.618035091e-10, 1.618504776e-10, 1.648582535e-10, 1.725937404e-10, 1.877204485e-10},
    '{3.004717631e-10, 3.004720059e-10, 3.00472348e-10, 3.022563337e-10, 3.109247306e-10},
    '{5.778086584e-10, 5.778086484e-10, 5.778089037e-10, 5.778092262e-10, 5.778660404e-10}};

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
  localparam real DOMAIN_HI  = 3.483508;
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
    CURVE_IN_V[  1] = 0.00870877;  CURVE_OUT_V[  1] = 3.29999936;
    CURVE_IN_V[  2] = 0.01741754;  CURVE_OUT_V[  2] = 3.2999992;
    CURVE_IN_V[  3] = 0.02612631;  CURVE_OUT_V[  3] = 3.29999901;
    CURVE_IN_V[  4] = 0.03483508;  CURVE_OUT_V[  4] = 3.29999877;
    CURVE_IN_V[  5] = 0.04354385;  CURVE_OUT_V[  5] = 3.29999847;
    CURVE_IN_V[  6] = 0.05225262;  CURVE_OUT_V[  6] = 3.2999981;
    CURVE_IN_V[  7] = 0.06096139;  CURVE_OUT_V[  7] = 3.29999765;
    CURVE_IN_V[  8] = 0.06967016;  CURVE_OUT_V[  8] = 3.29999709;
    CURVE_IN_V[  9] = 0.07837893;  CURVE_OUT_V[  9] = 3.29999639;
    CURVE_IN_V[ 10] = 0.0870877;  CURVE_OUT_V[ 10] = 3.29999553;
    CURVE_IN_V[ 11] = 0.09579647;  CURVE_OUT_V[ 11] = 3.29999446;
    CURVE_IN_V[ 12] = 0.10450524;  CURVE_OUT_V[ 12] = 3.29999315;
    CURVE_IN_V[ 13] = 0.11321401;  CURVE_OUT_V[ 13] = 3.29999152;
    CURVE_IN_V[ 14] = 0.12192278;  CURVE_OUT_V[ 14] = 3.29998953;
    CURVE_IN_V[ 15] = 0.13063155;  CURVE_OUT_V[ 15] = 3.29998707;
    CURVE_IN_V[ 16] = 0.13934032;  CURVE_OUT_V[ 16] = 3.29998404;
    CURVE_IN_V[ 17] = 0.14804909;  CURVE_OUT_V[ 17] = 3.29998033;
    CURVE_IN_V[ 18] = 0.15675786;  CURVE_OUT_V[ 18] = 3.29997578;
    CURVE_IN_V[ 19] = 0.16546663;  CURVE_OUT_V[ 19] = 3.2999702;
    CURVE_IN_V[ 20] = 0.1741754;  CURVE_OUT_V[ 20] = 3.29996338;
    CURVE_IN_V[ 21] = 0.18288417;  CURVE_OUT_V[ 21] = 3.29995506;
    CURVE_IN_V[ 22] = 0.19159294;  CURVE_OUT_V[ 22] = 3.29994491;
    CURVE_IN_V[ 23] = 0.20030171;  CURVE_OUT_V[ 23] = 3.29993255;
    CURVE_IN_V[ 24] = 0.20901048;  CURVE_OUT_V[ 24] = 3.29991754;
    CURVE_IN_V[ 25] = 0.21771925;  CURVE_OUT_V[ 25] = 3.29989933;
    CURVE_IN_V[ 26] = 0.22642802;  CURVE_OUT_V[ 26] = 3.29987729;
    CURVE_IN_V[ 27] = 0.23513679;  CURVE_OUT_V[ 27] = 3.29985066;
    CURVE_IN_V[ 28] = 0.24384556;  CURVE_OUT_V[ 28] = 3.29981854;
    CURVE_IN_V[ 29] = 0.25255433;  CURVE_OUT_V[ 29] = 3.29977989;
    CURVE_IN_V[ 30] = 0.2612631;  CURVE_OUT_V[ 30] = 3.29973347;
    CURVE_IN_V[ 31] = 0.26997187;  CURVE_OUT_V[ 31] = 3.29967785;
    CURVE_IN_V[ 32] = 0.27868064;  CURVE_OUT_V[ 32] = 3.29961134;
    CURVE_IN_V[ 33] = 0.28738941;  CURVE_OUT_V[ 33] = 3.29953201;
    CURVE_IN_V[ 34] = 0.29609818;  CURVE_OUT_V[ 34] = 3.29943765;
    CURVE_IN_V[ 35] = 0.30480695;  CURVE_OUT_V[ 35] = 3.29932571;
    CURVE_IN_V[ 36] = 0.31351572;  CURVE_OUT_V[ 36] = 3.29919334;
    CURVE_IN_V[ 37] = 0.32222449;  CURVE_OUT_V[ 37] = 3.29903735;
    CURVE_IN_V[ 38] = 0.33093326;  CURVE_OUT_V[ 38] = 3.29885421;
    CURVE_IN_V[ 39] = 0.33964203;  CURVE_OUT_V[ 39] = 3.2986401;
    CURVE_IN_V[ 40] = 0.3483508;  CURVE_OUT_V[ 40] = 3.29839091;
    CURVE_IN_V[ 41] = 0.35705957;  CURVE_OUT_V[ 41] = 3.29810234;
    CURVE_IN_V[ 42] = 0.36576834;  CURVE_OUT_V[ 42] = 3.29776994;
    CURVE_IN_V[ 43] = 0.37447711;  CURVE_OUT_V[ 43] = 3.29738923;
    CURVE_IN_V[ 44] = 0.38318588;  CURVE_OUT_V[ 44] = 3.29695577;
    CURVE_IN_V[ 45] = 0.39189465;  CURVE_OUT_V[ 45] = 3.29646532;
    CURVE_IN_V[ 46] = 0.40060342;  CURVE_OUT_V[ 46] = 3.29591395;
    CURVE_IN_V[ 47] = 0.40931219;  CURVE_OUT_V[ 47] = 3.29529811;
    CURVE_IN_V[ 48] = 0.41802096;  CURVE_OUT_V[ 48] = 3.29461477;
    CURVE_IN_V[ 49] = 0.42672973;  CURVE_OUT_V[ 49] = 3.29386147;
    CURVE_IN_V[ 50] = 0.4354385;  CURVE_OUT_V[ 50] = 3.29303639;
    CURVE_IN_V[ 51] = 0.44414727;  CURVE_OUT_V[ 51] = 3.29213836;
    CURVE_IN_V[ 52] = 0.45285604;  CURVE_OUT_V[ 52] = 3.29116689;
    CURVE_IN_V[ 53] = 0.46156481;  CURVE_OUT_V[ 53] = 3.29012209;
    CURVE_IN_V[ 54] = 0.47027358;  CURVE_OUT_V[ 54] = 3.28900467;
    CURVE_IN_V[ 55] = 0.47898235;  CURVE_OUT_V[ 55] = 3.28781585;
    CURVE_IN_V[ 56] = 0.48769112;  CURVE_OUT_V[ 56] = 3.28655731;
    CURVE_IN_V[ 57] = 0.49639989;  CURVE_OUT_V[ 57] = 3.28523107;
    CURVE_IN_V[ 58] = 0.50510866;  CURVE_OUT_V[ 58] = 3.28383942;
    CURVE_IN_V[ 59] = 0.51381743;  CURVE_OUT_V[ 59] = 3.28238486;
    CURVE_IN_V[ 60] = 0.5225262;  CURVE_OUT_V[ 60] = 3.28086998;
    CURVE_IN_V[ 61] = 0.53123497;  CURVE_OUT_V[ 61] = 3.27929742;
    CURVE_IN_V[ 62] = 0.53994374;  CURVE_OUT_V[ 62] = 3.27766983;
    CURVE_IN_V[ 63] = 0.54865251;  CURVE_OUT_V[ 63] = 3.27598976;
    CURVE_IN_V[ 64] = 0.55736128;  CURVE_OUT_V[ 64] = 3.27425967;
    CURVE_IN_V[ 65] = 0.56607005;  CURVE_OUT_V[ 65] = 3.27248189;
    CURVE_IN_V[ 66] = 0.57477882;  CURVE_OUT_V[ 66] = 3.27065859;
    CURVE_IN_V[ 67] = 0.58348759;  CURVE_OUT_V[ 67] = 3.26879177;
    CURVE_IN_V[ 68] = 0.59219636;  CURVE_OUT_V[ 68] = 3.26688325;
    CURVE_IN_V[ 69] = 0.60090513;  CURVE_OUT_V[ 69] = 3.26493466;
    CURVE_IN_V[ 70] = 0.6096139;  CURVE_OUT_V[ 70] = 3.26294748;
    CURVE_IN_V[ 71] = 0.61832267;  CURVE_OUT_V[ 71] = 3.26092299;
    CURVE_IN_V[ 72] = 0.62703144;  CURVE_OUT_V[ 72] = 3.25886232;
    CURVE_IN_V[ 73] = 0.63574021;  CURVE_OUT_V[ 73] = 3.25676642;
    CURVE_IN_V[ 74] = 0.64444898;  CURVE_OUT_V[ 74] = 3.25463612;
    CURVE_IN_V[ 75] = 0.65315775;  CURVE_OUT_V[ 75] = 3.25247211;
    CURVE_IN_V[ 76] = 0.66186652;  CURVE_OUT_V[ 76] = 3.25027493;
    CURVE_IN_V[ 77] = 0.67057529;  CURVE_OUT_V[ 77] = 3.24804504;
    CURVE_IN_V[ 78] = 0.67928406;  CURVE_OUT_V[ 78] = 3.24578278;
    CURVE_IN_V[ 79] = 0.68799283;  CURVE_OUT_V[ 79] = 3.24348839;
    CURVE_IN_V[ 80] = 0.6967016;  CURVE_OUT_V[ 80] = 3.24116204;
    CURVE_IN_V[ 81] = 0.70541037;  CURVE_OUT_V[ 81] = 3.2388038;
    CURVE_IN_V[ 82] = 0.71411914;  CURVE_OUT_V[ 82] = 3.2364137;
    CURVE_IN_V[ 83] = 0.72282791;  CURVE_OUT_V[ 83] = 3.23399169;
    CURVE_IN_V[ 84] = 0.73153668;  CURVE_OUT_V[ 84] = 3.23153766;
    CURVE_IN_V[ 85] = 0.74024545;  CURVE_OUT_V[ 85] = 3.22905148;
    CURVE_IN_V[ 86] = 0.74895422;  CURVE_OUT_V[ 86] = 3.22653293;
    CURVE_IN_V[ 87] = 0.75766299;  CURVE_OUT_V[ 87] = 3.22398177;
    CURVE_IN_V[ 88] = 0.76637176;  CURVE_OUT_V[ 88] = 3.22139775;
    CURVE_IN_V[ 89] = 0.77508053;  CURVE_OUT_V[ 89] = 3.21878053;
    CURVE_IN_V[ 90] = 0.7837893;  CURVE_OUT_V[ 90] = 3.21612979;
    CURVE_IN_V[ 91] = 0.79249807;  CURVE_OUT_V[ 91] = 3.21344515;
    CURVE_IN_V[ 92] = 0.80120684;  CURVE_OUT_V[ 92] = 3.21072621;
    CURVE_IN_V[ 93] = 0.80991561;  CURVE_OUT_V[ 93] = 3.20797255;
    CURVE_IN_V[ 94] = 0.81862438;  CURVE_OUT_V[ 94] = 3.20518371;
    CURVE_IN_V[ 95] = 0.82733315;  CURVE_OUT_V[ 95] = 3.20235922;
    CURVE_IN_V[ 96] = 0.83604192;  CURVE_OUT_V[ 96] = 3.19949858;
    CURVE_IN_V[ 97] = 0.84475069;  CURVE_OUT_V[ 97] = 3.19660128;
    CURVE_IN_V[ 98] = 0.85345946;  CURVE_OUT_V[ 98] = 3.19366676;
    CURVE_IN_V[ 99] = 0.86216823;  CURVE_OUT_V[ 99] = 3.19069446;
    CURVE_IN_V[100] = 0.870877;  CURVE_OUT_V[100] = 3.18768379;
    CURVE_IN_V[101] = 0.87958577;  CURVE_OUT_V[101] = 3.18463413;
    CURVE_IN_V[102] = 0.88829454;  CURVE_OUT_V[102] = 3.18154484;
    CURVE_IN_V[103] = 0.89700331;  CURVE_OUT_V[103] = 3.17841526;
    CURVE_IN_V[104] = 0.90571208;  CURVE_OUT_V[104] = 3.17524469;
    CURVE_IN_V[105] = 0.91442085;  CURVE_OUT_V[105] = 3.17203243;
    CURVE_IN_V[106] = 0.92312962;  CURVE_OUT_V[106] = 3.16877773;
    CURVE_IN_V[107] = 0.93183839;  CURVE_OUT_V[107] = 3.16547981;
    CURVE_IN_V[108] = 0.94054716;  CURVE_OUT_V[108] = 3.16213787;
    CURVE_IN_V[109] = 0.94925593;  CURVE_OUT_V[109] = 3.15875108;
    CURVE_IN_V[110] = 0.9579647;  CURVE_OUT_V[110] = 3.15531858;
    CURVE_IN_V[111] = 0.96667347;  CURVE_OUT_V[111] = 3.15183945;
    CURVE_IN_V[112] = 0.97538224;  CURVE_OUT_V[112] = 3.14831277;
    CURVE_IN_V[113] = 0.98409101;  CURVE_OUT_V[113] = 3.14473757;
    CURVE_IN_V[114] = 0.99279978;  CURVE_OUT_V[114] = 3.14111282;
    CURVE_IN_V[115] = 1.00150855;  CURVE_OUT_V[115] = 3.13743749;
    CURVE_IN_V[116] = 1.01021732;  CURVE_OUT_V[116] = 3.13371046;
    CURVE_IN_V[117] = 1.01892609;  CURVE_OUT_V[117] = 3.12993061;
    CURVE_IN_V[118] = 1.02763486;  CURVE_OUT_V[118] = 3.12609674;
    CURVE_IN_V[119] = 1.03634363;  CURVE_OUT_V[119] = 3.1222076;
    CURVE_IN_V[120] = 1.0450524;  CURVE_OUT_V[120] = 3.11826192;
    CURVE_IN_V[121] = 1.05376117;  CURVE_OUT_V[121] = 3.11425834;
    CURVE_IN_V[122] = 1.06246994;  CURVE_OUT_V[122] = 3.11019545;
    CURVE_IN_V[123] = 1.07117871;  CURVE_OUT_V[123] = 3.10607179;
    CURVE_IN_V[124] = 1.07988748;  CURVE_OUT_V[124] = 3.10188582;
    CURVE_IN_V[125] = 1.08859625;  CURVE_OUT_V[125] = 3.09763594;
    CURVE_IN_V[126] = 1.09730502;  CURVE_OUT_V[126] = 3.09332047;
    CURVE_IN_V[127] = 1.10601379;  CURVE_OUT_V[127] = 3.08893767;
    CURVE_IN_V[128] = 1.11472256;  CURVE_OUT_V[128] = 3.08448569;
    CURVE_IN_V[129] = 1.12343133;  CURVE_OUT_V[129] = 3.07996262;
    CURVE_IN_V[130] = 1.1321401;  CURVE_OUT_V[130] = 3.07536644;
    CURVE_IN_V[131] = 1.14084887;  CURVE_OUT_V[131] = 3.07069504;
    CURVE_IN_V[132] = 1.14955764;  CURVE_OUT_V[132] = 3.0659462;
    CURVE_IN_V[133] = 1.15826641;  CURVE_OUT_V[133] = 3.06111761;
    CURVE_IN_V[134] = 1.16697518;  CURVE_OUT_V[134] = 3.05620682;
    CURVE_IN_V[135] = 1.17568395;  CURVE_OUT_V[135] = 3.05121125;
    CURVE_IN_V[136] = 1.18439272;  CURVE_OUT_V[136] = 3.04612821;
    CURVE_IN_V[137] = 1.19310149;  CURVE_OUT_V[137] = 3.04095485;
    CURVE_IN_V[138] = 1.20181026;  CURVE_OUT_V[138] = 3.03568817;
    CURVE_IN_V[139] = 1.21051903;  CURVE_OUT_V[139] = 3.03032501;
    CURVE_IN_V[140] = 1.2192278;  CURVE_OUT_V[140] = 3.02486201;
    CURVE_IN_V[141] = 1.22793657;  CURVE_OUT_V[141] = 3.01929566;
    CURVE_IN_V[142] = 1.23664534;  CURVE_OUT_V[142] = 3.01362222;
    CURVE_IN_V[143] = 1.24535411;  CURVE_OUT_V[143] = 3.00783773;
    CURVE_IN_V[144] = 1.25406288;  CURVE_OUT_V[144] = 3.00193799;
    CURVE_IN_V[145] = 1.26277165;  CURVE_OUT_V[145] = 2.99591856;
    CURVE_IN_V[146] = 1.27148042;  CURVE_OUT_V[146] = 2.9897747;
    CURVE_IN_V[147] = 1.28018919;  CURVE_OUT_V[147] = 2.98350137;
    CURVE_IN_V[148] = 1.28889796;  CURVE_OUT_V[148] = 2.97709321;
    CURVE_IN_V[149] = 1.29760673;  CURVE_OUT_V[149] = 2.9705445;
    CURVE_IN_V[150] = 1.3063155;  CURVE_OUT_V[150] = 2.96384911;
    CURVE_IN_V[151] = 1.31502427;  CURVE_OUT_V[151] = 2.95700051;
    CURVE_IN_V[152] = 1.32373304;  CURVE_OUT_V[152] = 2.94999165;
    CURVE_IN_V[153] = 1.33244181;  CURVE_OUT_V[153] = 2.94281502;
    CURVE_IN_V[154] = 1.34115058;  CURVE_OUT_V[154] = 2.93546248;
    CURVE_IN_V[155] = 1.34985935;  CURVE_OUT_V[155] = 2.92792529;
    CURVE_IN_V[156] = 1.35856812;  CURVE_OUT_V[156] = 2.92019399;
    CURVE_IN_V[157] = 1.36727689;  CURVE_OUT_V[157] = 2.91225835;
    CURVE_IN_V[158] = 1.37598566;  CURVE_OUT_V[158] = 2.90410726;
    CURVE_IN_V[159] = 1.38469443;  CURVE_OUT_V[159] = 2.89572862;
    CURVE_IN_V[160] = 1.3934032;  CURVE_OUT_V[160] = 2.88710923;
    CURVE_IN_V[161] = 1.40211197;  CURVE_OUT_V[161] = 2.87823465;
    CURVE_IN_V[162] = 1.41082074;  CURVE_OUT_V[162] = 2.86908904;
    CURVE_IN_V[163] = 1.41952951;  CURVE_OUT_V[163] = 2.85965492;
    CURVE_IN_V[164] = 1.42823828;  CURVE_OUT_V[164] = 2.849913;
    CURVE_IN_V[165] = 1.43694705;  CURVE_OUT_V[165] = 2.83984186;
    CURVE_IN_V[166] = 1.44565582;  CURVE_OUT_V[166] = 2.82941763;
    CURVE_IN_V[167] = 1.45436459;  CURVE_OUT_V[167] = 2.81861359;
    CURVE_IN_V[168] = 1.46307336;  CURVE_OUT_V[168] = 2.80739967;
    CURVE_IN_V[169] = 1.47178213;  CURVE_OUT_V[169] = 2.79574186;
    CURVE_IN_V[170] = 1.4804909;  CURVE_OUT_V[170] = 2.78360146;
    CURVE_IN_V[171] = 1.48919967;  CURVE_OUT_V[171] = 2.77093415;
    CURVE_IN_V[172] = 1.49790844;  CURVE_OUT_V[172] = 2.75768878;
    CURVE_IN_V[173] = 1.50661721;  CURVE_OUT_V[173] = 2.74380587;
    CURVE_IN_V[174] = 1.51532598;  CURVE_OUT_V[174] = 2.72921561;
    CURVE_IN_V[175] = 1.52403475;  CURVE_OUT_V[175] = 2.71383531;
    CURVE_IN_V[176] = 1.53274352;  CURVE_OUT_V[176] = 2.69756584;
    CURVE_IN_V[177] = 1.54145229;  CURVE_OUT_V[177] = 2.68028699;
    CURVE_IN_V[178] = 1.55016106;  CURVE_OUT_V[178] = 2.66185088;
    CURVE_IN_V[179] = 1.55886983;  CURVE_OUT_V[179] = 2.6420729;
    CURVE_IN_V[180] = 1.5675786;  CURVE_OUT_V[180] = 2.62071875;
    CURVE_IN_V[181] = 1.57628737;  CURVE_OUT_V[181] = 2.59748614;
    CURVE_IN_V[182] = 1.58499614;  CURVE_OUT_V[182] = 2.57197946;
    CURVE_IN_V[183] = 1.59370491;  CURVE_OUT_V[183] = 2.54367741;
    CURVE_IN_V[184] = 1.60241368;  CURVE_OUT_V[184] = 2.51190307;
    CURVE_IN_V[185] = 1.61112245;  CURVE_OUT_V[185] = 2.47583468;
    CURVE_IN_V[186] = 1.61983122;  CURVE_OUT_V[186] = 2.43465088;
    CURVE_IN_V[187] = 1.62853999;  CURVE_OUT_V[187] = 2.38788355;
    CURVE_IN_V[188] = 1.63724876;  CURVE_OUT_V[188] = 2.33572756;
    CURVE_IN_V[189] = 1.64595753;  CURVE_OUT_V[189] = 2.27886874;
    CURVE_IN_V[190] = 1.6546663;  CURVE_OUT_V[190] = 2.2180631;
    CURVE_IN_V[191] = 1.66337507;  CURVE_OUT_V[191] = 2.15395277;
    CURVE_IN_V[192] = 1.67208384;  CURVE_OUT_V[192] = 2.0870823;
    CURVE_IN_V[193] = 1.68079261;  CURVE_OUT_V[193] = 2.01794574;
    CURVE_IN_V[194] = 1.68950138;  CURVE_OUT_V[194] = 1.94701419;
    CURVE_IN_V[195] = 1.69821015;  CURVE_OUT_V[195] = 1.87474727;
    CURVE_IN_V[196] = 1.70691892;  CURVE_OUT_V[196] = 1.80159699;
    CURVE_IN_V[197] = 1.71562769;  CURVE_OUT_V[197] = 1.72800903;
    CURVE_IN_V[198] = 1.72433646;  CURVE_OUT_V[198] = 1.65442332;
    CURVE_IN_V[199] = 1.73304523;  CURVE_OUT_V[199] = 1.5812745;
    CURVE_IN_V[200] = 1.741754;  CURVE_OUT_V[200] = 1.50899167;
    CURVE_IN_V[201] = 1.75046277;  CURVE_OUT_V[201] = 1.43799717;
    CURVE_IN_V[202] = 1.75917154;  CURVE_OUT_V[202] = 1.36870346;
    CURVE_IN_V[203] = 1.76788031;  CURVE_OUT_V[203] = 1.3015077;
    CURVE_IN_V[204] = 1.77658908;  CURVE_OUT_V[204] = 1.23678363;
    CURVE_IN_V[205] = 1.78529785;  CURVE_OUT_V[205] = 1.17487101;
    CURVE_IN_V[206] = 1.79400662;  CURVE_OUT_V[206] = 1.11606334;
    CURVE_IN_V[207] = 1.80271539;  CURVE_OUT_V[207] = 1.06059557;
    CURVE_IN_V[208] = 1.81142416;  CURVE_OUT_V[208] = 1.00863375;
    CURVE_IN_V[209] = 1.82013293;  CURVE_OUT_V[209] = 0.960269234;
    CURVE_IN_V[210] = 1.8288417;  CURVE_OUT_V[210] = 0.915519204;
    CURVE_IN_V[211] = 1.83755047;  CURVE_OUT_V[211] = 0.874332676;
    CURVE_IN_V[212] = 1.84625924;  CURVE_OUT_V[212] = 0.836596061;
    CURVE_IN_V[213] = 1.85496801;  CURVE_OUT_V[213] = 0.802129543;
    CURVE_IN_V[214] = 1.86367678;  CURVE_OUT_V[214] = 0.770678355;
    CURVE_IN_V[215] = 1.87238555;  CURVE_OUT_V[215] = 0.741922469;
    CURVE_IN_V[216] = 1.88109432;  CURVE_OUT_V[216] = 0.715514893;
    CURVE_IN_V[217] = 1.88980309;  CURVE_OUT_V[217] = 0.691125264;
    CURVE_IN_V[218] = 1.89851186;  CURVE_OUT_V[218] = 0.668465173;
    CURVE_IN_V[219] = 1.90722063;  CURVE_OUT_V[219] = 0.647293985;
    CURVE_IN_V[220] = 1.9159294;  CURVE_OUT_V[220] = 0.627414396;
    CURVE_IN_V[221] = 1.92463817;  CURVE_OUT_V[221] = 0.608664972;
    CURVE_IN_V[222] = 1.93334694;  CURVE_OUT_V[222] = 0.590912937;
    CURVE_IN_V[223] = 1.94205571;  CURVE_OUT_V[223] = 0.574048172;
    CURVE_IN_V[224] = 1.95076448;  CURVE_OUT_V[224] = 0.557978489;
    CURVE_IN_V[225] = 1.95947325;  CURVE_OUT_V[225] = 0.542625997;
    CURVE_IN_V[226] = 1.96818202;  CURVE_OUT_V[226] = 0.527924292;
    CURVE_IN_V[227] = 1.97689079;  CURVE_OUT_V[227] = 0.513816298;
    CURVE_IN_V[228] = 1.98559956;  CURVE_OUT_V[228] = 0.50025258;
    CURVE_IN_V[229] = 1.99430833;  CURVE_OUT_V[229] = 0.487190022;
    CURVE_IN_V[230] = 2.0030171;  CURVE_OUT_V[230] = 0.474590776;
    CURVE_IN_V[231] = 2.01172587;  CURVE_OUT_V[231] = 0.462421425;
    CURVE_IN_V[232] = 2.02043464;  CURVE_OUT_V[232] = 0.450652305;
    CURVE_IN_V[233] = 2.02914341;  CURVE_OUT_V[233] = 0.439256954;
    CURVE_IN_V[234] = 2.03785218;  CURVE_OUT_V[234] = 0.428211656;
    CURVE_IN_V[235] = 2.04656095;  CURVE_OUT_V[235] = 0.417495073;
    CURVE_IN_V[236] = 2.05526972;  CURVE_OUT_V[236] = 0.407087926;
    CURVE_IN_V[237] = 2.06397849;  CURVE_OUT_V[237] = 0.396972737;
    CURVE_IN_V[238] = 2.07268726;  CURVE_OUT_V[238] = 0.387133609;
    CURVE_IN_V[239] = 2.08139603;  CURVE_OUT_V[239] = 0.377556036;
    CURVE_IN_V[240] = 2.0901048;  CURVE_OUT_V[240] = 0.368226746;
    CURVE_IN_V[241] = 2.09881357;  CURVE_OUT_V[241] = 0.359133561;
    CURVE_IN_V[242] = 2.10752234;  CURVE_OUT_V[242] = 0.350265281;
    CURVE_IN_V[243] = 2.11623111;  CURVE_OUT_V[243] = 0.341611578;
    CURVE_IN_V[244] = 2.12493988;  CURVE_OUT_V[244] = 0.333162913;
    CURVE_IN_V[245] = 2.13364865;  CURVE_OUT_V[245] = 0.324910451;
    CURVE_IN_V[246] = 2.14235742;  CURVE_OUT_V[246] = 0.316845999;
    CURVE_IN_V[247] = 2.15106619;  CURVE_OUT_V[247] = 0.308961943;
    CURVE_IN_V[248] = 2.15977496;  CURVE_OUT_V[248] = 0.301251194;
    CURVE_IN_V[249] = 2.16848373;  CURVE_OUT_V[249] = 0.293707142;
    CURVE_IN_V[250] = 2.1771925;  CURVE_OUT_V[250] = 0.286323617;
    CURVE_IN_V[251] = 2.18590127;  CURVE_OUT_V[251] = 0.279094848;
    CURVE_IN_V[252] = 2.19461004;  CURVE_OUT_V[252] = 0.272015431;
    CURVE_IN_V[253] = 2.20331881;  CURVE_OUT_V[253] = 0.265080299;
    CURVE_IN_V[254] = 2.21202758;  CURVE_OUT_V[254] = 0.258284697;
    CURVE_IN_V[255] = 2.22073635;  CURVE_OUT_V[255] = 0.251624158;
    CURVE_IN_V[256] = 2.22944512;  CURVE_OUT_V[256] = 0.245094476;
    CURVE_IN_V[257] = 2.23815389;  CURVE_OUT_V[257] = 0.238691695;
    CURVE_IN_V[258] = 2.24686266;  CURVE_OUT_V[258] = 0.232412085;
    CURVE_IN_V[259] = 2.25557143;  CURVE_OUT_V[259] = 0.226252127;
    CURVE_IN_V[260] = 2.2642802;  CURVE_OUT_V[260] = 0.220208501;
    CURVE_IN_V[261] = 2.27298897;  CURVE_OUT_V[261] = 0.214278072;
    CURVE_IN_V[262] = 2.28169774;  CURVE_OUT_V[262] = 0.208457878;
    CURVE_IN_V[263] = 2.29040651;  CURVE_OUT_V[263] = 0.202745118;
    CURVE_IN_V[264] = 2.29911528;  CURVE_OUT_V[264] = 0.197137149;
    CURVE_IN_V[265] = 2.30782405;  CURVE_OUT_V[265] = 0.191631474;
    CURVE_IN_V[266] = 2.31653282;  CURVE_OUT_V[266] = 0.18622574;
    CURVE_IN_V[267] = 2.32524159;  CURVE_OUT_V[267] = 0.180917738;
    CURVE_IN_V[268] = 2.33395036;  CURVE_OUT_V[268] = 0.175705407;
    CURVE_IN_V[269] = 2.34265913;  CURVE_OUT_V[269] = 0.170586851;
    CURVE_IN_V[270] = 2.3513679;  CURVE_OUT_V[270] = 0.165560378;
    CURVE_IN_V[271] = 2.36007667;  CURVE_OUT_V[271] = 0.160624572;
    CURVE_IN_V[272] = 2.36878544;  CURVE_OUT_V[272] = 0.155778435;
    CURVE_IN_V[273] = 2.37749421;  CURVE_OUT_V[273] = 0.151021565;
    CURVE_IN_V[274] = 2.38620298;  CURVE_OUT_V[274] = 0.146354084;
    CURVE_IN_V[275] = 2.39491175;  CURVE_OUT_V[275] = 0.141775611;
    CURVE_IN_V[276] = 2.40362052;  CURVE_OUT_V[276] = 0.137283913;
    CURVE_IN_V[277] = 2.41232929;  CURVE_OUT_V[277] = 0.132875513;
    CURVE_IN_V[278] = 2.42103806;  CURVE_OUT_V[278] = 0.128547243;
    CURVE_IN_V[279] = 2.42974683;  CURVE_OUT_V[279] = 0.124296722;
    CURVE_IN_V[280] = 2.4384556;  CURVE_OUT_V[280] = 0.120122151;
    CURVE_IN_V[281] = 2.44716437;  CURVE_OUT_V[281] = 0.11602209;
    CURVE_IN_V[282] = 2.45587314;  CURVE_OUT_V[282] = 0.111995315;
    CURVE_IN_V[283] = 2.46458191;  CURVE_OUT_V[283] = 0.108040749;
    CURVE_IN_V[284] = 2.47329068;  CURVE_OUT_V[284] = 0.104157425;
    CURVE_IN_V[285] = 2.48199945;  CURVE_OUT_V[285] = 0.100344462;
    CURVE_IN_V[286] = 2.49070822;  CURVE_OUT_V[286] = 0.0966010585;
    CURVE_IN_V[287] = 2.49941699;  CURVE_OUT_V[287] = 0.0929264839;
    CURVE_IN_V[288] = 2.50812576;  CURVE_OUT_V[288] = 0.0893200772;
    CURVE_IN_V[289] = 2.51683453;  CURVE_OUT_V[289] = 0.085781246;
    CURVE_IN_V[290] = 2.5255433;  CURVE_OUT_V[290] = 0.0823094667;
    CURVE_IN_V[291] = 2.53425207;  CURVE_OUT_V[291] = 0.0789042863;
    CURVE_IN_V[292] = 2.54296084;  CURVE_OUT_V[292] = 0.0755653248;
    CURVE_IN_V[293] = 2.55166961;  CURVE_OUT_V[293] = 0.0722922782;
    CURVE_IN_V[294] = 2.56037838;  CURVE_OUT_V[294] = 0.0690849222;
    CURVE_IN_V[295] = 2.56908715;  CURVE_OUT_V[295] = 0.0659431165;
    CURVE_IN_V[296] = 2.57779592;  CURVE_OUT_V[296] = 0.0628668096;
    CURVE_IN_V[297] = 2.58650469;  CURVE_OUT_V[297] = 0.059856044;
    CURVE_IN_V[298] = 2.59521346;  CURVE_OUT_V[298] = 0.0569109616;
    CURVE_IN_V[299] = 2.60392223;  CURVE_OUT_V[299] = 0.0540318096;
    CURVE_IN_V[300] = 2.612631;  CURVE_OUT_V[300] = 0.0512189463;
    CURVE_IN_V[301] = 2.62133977;  CURVE_OUT_V[301] = 0.0484728466;
    CURVE_IN_V[302] = 2.63004854;  CURVE_OUT_V[302] = 0.0457941074;
    CURVE_IN_V[303] = 2.63875731;  CURVE_OUT_V[303] = 0.0431834522;
    CURVE_IN_V[304] = 2.64746608;  CURVE_OUT_V[304] = 0.0406417345;
    CURVE_IN_V[305] = 2.65617485;  CURVE_OUT_V[305] = 0.0381699399;
    CURVE_IN_V[306] = 2.66488362;  CURVE_OUT_V[306] = 0.0357691859;
    CURVE_IN_V[307] = 2.67359239;  CURVE_OUT_V[307] = 0.0334407193;
    CURVE_IN_V[308] = 2.68230116;  CURVE_OUT_V[308] = 0.03118591;
    CURVE_IN_V[309] = 2.69100993;  CURVE_OUT_V[309] = 0.029006241;
    CURVE_IN_V[310] = 2.6997187;  CURVE_OUT_V[310] = 0.0269032938;
    CURVE_IN_V[311] = 2.70842747;  CURVE_OUT_V[311] = 0.0248787272;
    CURVE_IN_V[312] = 2.71713624;  CURVE_OUT_V[312] = 0.022934251;
    CURVE_IN_V[313] = 2.72584501;  CURVE_OUT_V[313] = 0.0210715922;
    CURVE_IN_V[314] = 2.73455378;  CURVE_OUT_V[314] = 0.0192924536;
    CURVE_IN_V[315] = 2.74326255;  CURVE_OUT_V[315] = 0.0175984654;
    CURVE_IN_V[316] = 2.75197132;  CURVE_OUT_V[316] = 0.0159911297;
    CURVE_IN_V[317] = 2.76068009;  CURVE_OUT_V[317] = 0.0144717578;
    CURVE_IN_V[318] = 2.76938886;  CURVE_OUT_V[318] = 0.0130414029;
    CURVE_IN_V[319] = 2.77809763;  CURVE_OUT_V[319] = 0.0117007903;
    CURVE_IN_V[320] = 2.7868064;  CURVE_OUT_V[320] = 0.0104502462;
    CURVE_IN_V[321] = 2.79551517;  CURVE_OUT_V[321] = 0.00928963089;
    CURVE_IN_V[322] = 2.80422394;  CURVE_OUT_V[322] = 0.00821827785;
    CURVE_IN_V[323] = 2.81293271;  CURVE_OUT_V[323] = 0.00723494538;
    CURVE_IN_V[324] = 2.82164148;  CURVE_OUT_V[324] = 0.00633778332;
    CURVE_IN_V[325] = 2.83035025;  CURVE_OUT_V[325] = 0.0055243196;
    CURVE_IN_V[326] = 2.83905902;  CURVE_OUT_V[326] = 0.00479146945;
    CURVE_IN_V[327] = 2.84776779;  CURVE_OUT_V[327] = 0.00413556897;
    CURVE_IN_V[328] = 2.85647656;  CURVE_OUT_V[328] = 0.00355243329;
    CURVE_IN_V[329] = 2.86518533;  CURVE_OUT_V[329] = 0.00303743716;
    CURVE_IN_V[330] = 2.8738941;  CURVE_OUT_V[330] = 0.00258561452;
    CURVE_IN_V[331] = 2.88260287;  CURVE_OUT_V[331] = 0.00219177135;
    CURVE_IN_V[332] = 2.89131164;  CURVE_OUT_V[332] = 0.00185060505;
    CURVE_IN_V[333] = 2.90002041;  CURVE_OUT_V[333] = 0.00155682327;
    CURVE_IN_V[334] = 2.90872918;  CURVE_OUT_V[334] = 0.00130525472;
    CURVE_IN_V[335] = 2.91743795;  CURVE_OUT_V[335] = 0.00109094624;
    CURVE_IN_V[336] = 2.92614672;  CURVE_OUT_V[336] = 0.000909241168;
    CURVE_IN_V[337] = 2.93485549;  CURVE_OUT_V[337] = 0.000755836746;
    CURVE_IN_V[338] = 2.94356426;  CURVE_OUT_V[338] = 0.00062681986;
    CURVE_IN_V[339] = 2.95227303;  CURVE_OUT_V[339] = 0.00051868256;
    CURVE_IN_V[340] = 2.9609818;  CURVE_OUT_V[340] = 0.000428320102;
    CURVE_IN_V[341] = 2.96969057;  CURVE_OUT_V[341] = 0.000353015164;
    CURVE_IN_V[342] = 2.97839934;  CURVE_OUT_V[342] = 0.000290412188;
    CURVE_IN_V[343] = 2.98710811;  CURVE_OUT_V[343] = 0.00023848557;
    CURVE_IN_V[344] = 2.99581688;  CURVE_OUT_V[344] = 0.000195504963;
    CURVE_IN_V[345] = 3.00452565;  CURVE_OUT_V[345] = 0.000160000181;
    CURVE_IN_V[346] = 3.01323442;  CURVE_OUT_V[346] = 0.000130727511;
    CURVE_IN_V[347] = 3.02194319;  CURVE_OUT_V[347] = 0.000106638541;
    CURVE_IN_V[348] = 3.03065196;  CURVE_OUT_V[348] = 8.68520876e-05;
    CURVE_IN_V[349] = 3.03936073;  CURVE_OUT_V[349] = 7.06293971e-05;
    CURVE_IN_V[350] = 3.0480695;  CURVE_OUT_V[350] = 5.73525468e-05;
    CURVE_IN_V[351] = 3.05677827;  CURVE_OUT_V[351] = 4.65058101e-05;
    CURVE_IN_V[352] = 3.06548704;  CURVE_OUT_V[352] = 3.76596806e-05;
    CURVE_IN_V[353] = 3.07419581;  CURVE_OUT_V[353] = 3.04572354e-05;
    CURVE_IN_V[354] = 3.08290458;  CURVE_OUT_V[354] = 2.46025254e-05;
    CURVE_IN_V[355] = 3.09161335;  CURVE_OUT_V[355] = 1.98507121e-05;
    CURVE_IN_V[356] = 3.10032212;  CURVE_OUT_V[356] = 1.59997031e-05;
    CURVE_IN_V[357] = 3.10903089;  CURVE_OUT_V[357] = 1.28830702e-05;
    CURVE_IN_V[358] = 3.11773966;  CURVE_OUT_V[358] = 1.03640664e-05;
    CURVE_IN_V[359] = 3.12644843;  CURVE_OUT_V[359] = 8.33058213e-06;
    CURVE_IN_V[360] = 3.1351572;  CURVE_OUT_V[360] = 6.69090493e-06;
    CURVE_IN_V[361] = 3.14386597;  CURVE_OUT_V[361] = 5.37016382e-06;
    CURVE_IN_V[362] = 3.15257474;  CURVE_OUT_V[362] = 4.30735762e-06;
    CURVE_IN_V[363] = 3.16128351;  CURVE_OUT_V[363] = 3.45287853e-06;
    CURVE_IN_V[364] = 3.16999228;  CURVE_OUT_V[364] = 2.76645503e-06;
    CURVE_IN_V[365] = 3.17870105;  CURVE_OUT_V[365] = 2.21544841e-06;
    CURVE_IN_V[366] = 3.18740982;  CURVE_OUT_V[366] = 1.77344641e-06;
    CURVE_IN_V[367] = 3.19611859;  CURVE_OUT_V[367] = 1.41910554e-06;
    CURVE_IN_V[368] = 3.20482736;  CURVE_OUT_V[368] = 1.13520066e-06;
    CURVE_IN_V[369] = 3.21353613;  CURVE_OUT_V[369] = 9.07846901e-07;
    CURVE_IN_V[370] = 3.2222449;  CURVE_OUT_V[370] = 7.258641e-07;
    CURVE_IN_V[371] = 3.23095367;  CURVE_OUT_V[371] = 5.80258853e-07;
    CURVE_IN_V[372] = 3.23966244;  CURVE_OUT_V[372] = 4.63803345e-07;
    CURVE_IN_V[373] = 3.24837121;  CURVE_OUT_V[373] = 3.70693481e-07;
    CURVE_IN_V[374] = 3.25707998;  CURVE_OUT_V[374] = 2.96271909e-07;
    CURVE_IN_V[375] = 3.26578875;  CURVE_OUT_V[375] = 2.36803954e-07;
    CURVE_IN_V[376] = 3.27449752;  CURVE_OUT_V[376] = 1.89296647e-07;
    CURVE_IN_V[377] = 3.28320629;  CURVE_OUT_V[377] = 1.51352727e-07;
    CURVE_IN_V[378] = 3.29191506;  CURVE_OUT_V[378] = 1.21053023e-07;
    CURVE_IN_V[379] = 3.30062383;  CURVE_OUT_V[379] = 9.68617827e-08;
    CURVE_IN_V[380] = 3.3093326;  CURVE_OUT_V[380] = 7.75505653e-08;
    CURVE_IN_V[381] = 3.31804137;  CURVE_OUT_V[381] = 6.21370957e-08;
    CURVE_IN_V[382] = 3.32675014;  CURVE_OUT_V[382] = 4.98361874e-08;
    CURVE_IN_V[383] = 3.33545891;  CURVE_OUT_V[383] = 4.00203779e-08;
    CURVE_IN_V[384] = 3.34416768;  CURVE_OUT_V[384] = 3.21883752e-08;
    CURVE_IN_V[385] = 3.35287645;  CURVE_OUT_V[385] = 2.59397787e-08;
    CURVE_IN_V[386] = 3.36158522;  CURVE_OUT_V[386] = 2.09548408e-08;
    CURVE_IN_V[387] = 3.37029399;  CURVE_OUT_V[387] = 1.69782662e-08;
    CURVE_IN_V[388] = 3.37900276;  CURVE_OUT_V[388] = 1.38062551e-08;
    CURVE_IN_V[389] = 3.38771153;  CURVE_OUT_V[389] = 1.1276139e-08;
    CURVE_IN_V[390] = 3.3964203;  CURVE_OUT_V[390] = 9.25809642e-09;
    CURVE_IN_V[391] = 3.40512907;  CURVE_OUT_V[391] = 7.64853337e-09;
    CURVE_IN_V[392] = 3.41383784;  CURVE_OUT_V[392] = 6.36479167e-09;
    CURVE_IN_V[393] = 3.42254661;  CURVE_OUT_V[393] = 5.34092565e-09;
    CURVE_IN_V[394] = 3.43125538;  CURVE_OUT_V[394] = 4.52432636e-09;
    CURVE_IN_V[395] = 3.43996415;  CURVE_OUT_V[395] = 3.87302761e-09;
    CURVE_IN_V[396] = 3.44867292;  CURVE_OUT_V[396] = 3.35355563e-09;
    CURVE_IN_V[397] = 3.45738169;  CURVE_OUT_V[397] = 2.93921113e-09;
    CURVE_IN_V[398] = 3.46609046;  CURVE_OUT_V[398] = 2.60870093e-09;
    CURVE_IN_V[399] = 3.47479923;  CURVE_OUT_V[399] = 2.3450418e-09;
    CURVE_IN_V[400] = 3.483508;  CURVE_OUT_V[400] = 2.13469107e-09;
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
//         driven rail to rail and back by a ramp of 208.4 ps 10%-90%, as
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
//         (1014 ps, the longest edge in the table). The DC transfer is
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
//         is 7.86 ps linear in load and 72.9 ps linear in log(load). Outside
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
