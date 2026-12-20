`timescale 1fs/1fs
// inv1: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 334.1 ps rising, 221.7 ps falling), 0.5x..2x.
// Load: C_LOAD_F, default 40.66 fF measured in the parent netlist (see NOTE 2).
// Supply, ground and body pins are declared but not read (see NOTE 3).
// Time: purely event-driven (10 PWL segments, max deviation 0.477% <= 0.5% of swing, exact T_PD at 50%) (see NOTE 1).

module inv1 #(
  parameter real C_LOAD_F = 4.066e-14  // F, output load (see NOTE 1)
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
  localparam real V_THRESHOLD = 1.750092685;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999946;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 4.48525246e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999732;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.844272;  // V, 10%-90% of the characterized input range, 0.0..3.55534 V

  // Edge timing by input slew (see NOTE 5)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;            // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;   // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 8.353234061e-10;  // s, longest input-event gap read as one ramp (see NOTE 6)
  localparam real T_QUIET_S       = 9.295279086e-10;  // s, settle delay for a change that does not cross (see NOTE 7)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Load axis (see NOTE 8)
  localparam int  N_LOAD    = 5;  // table entries

  // Slew x load tables, set by their initializers and never written (see NOTE 9)
  real SLEW_S [0:N_SLEW-1] = '{1.108554348e-10, 1.737016331e-10, 2.721766182e-10, 4.264790731e-10, 6.682587248e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 2.033e-14, 4.066e-14, 8.132e-14, 1.626e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.384011633e-11, 3.921472026e-11, 4.531007691e-11, 5.210593026e-11, 5.9513568e-11},
    '{6.619236392e-11, 7.825813752e-11, 9.285541266e-11, 1.097922152e-10, 1.291626317e-10},
    '{9.073792559e-11, 1.05943765e-10, 1.259645831e-10, 1.502600967e-10, 1.785188834e-10},
    '{1.402589754e-10, 1.547242478e-10, 1.784704909e-10, 2.128299054e-10, 2.548576831e-10},
    '{2.39928058e-10, 2.536793793e-10, 2.761558996e-10, 3.129383407e-10, 3.70898534e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.116092559e-11, 4.55997147e-11, 5.129628411e-11, 5.800506702e-11, 6.553710545e-11},
    '{8.919872617e-11, 9.858999604e-11, 1.096644959e-10, 1.243745105e-10, 1.428882837e-10},
    '{1.334068052e-10, 1.425216386e-10, 1.579695242e-10, 1.76819153e-10, 2.014174039e-10},
    '{2.225229531e-10, 2.304576613e-10, 2.447313981e-10, 2.698162122e-10, 3.02889473e-10},
    '{4.011176123e-10, 4.081271518e-10, 4.204941082e-10, 4.423814441e-10, 4.807185973e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.446544534e-11, 3.274000809e-11, 4.45310053e-11, 6.130852908e-11, 8.536392938e-11},
    '{4.39981145e-11, 5.327972023e-11, 6.825976867e-11, 9.039195357e-11, 1.218637915e-10},
    '{6.691006679e-11, 7.316316964e-11, 8.70350263e-11, 1.108432087e-10, 1.461892338e-10},
    '{1.181260572e-10, 1.201559582e-10, 1.285018354e-10, 1.483649466e-10, 1.85743694e-10},
    '{2.244161664e-10, 2.244160862e-10, 2.257365007e-10, 2.356813653e-10, 2.627270405e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.908969439e-11, 3.53858615e-11, 4.57674016e-11, 6.128793627e-11, 8.383107998e-11},
    '{6.895122528e-11, 7.535411869e-11, 8.748396092e-11, 1.045088565e-10, 1.31844292e-10},
    '{1.126887086e-10, 1.165944857e-10, 1.260050412e-10, 1.444498893e-10, 1.720176385e-10},
    '{2.051064348e-10, 2.051864985e-10, 2.09888742e-10, 2.230032135e-10, 2.499824651e-10},
    '{3.903812683e-10, 3.903813942e-10, 3.903819569e-10, 3.944081373e-10, 4.115627698e-10}};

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
  localparam real DOMAIN_HI  = 3.55534;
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
    CURVE_IN_V[  1] = 0.00888835;  CURVE_OUT_V[  1] = 3.29999933;
    CURVE_IN_V[  2] = 0.0177767;  CURVE_OUT_V[  2] = 3.29999916;
    CURVE_IN_V[  3] = 0.02666505;  CURVE_OUT_V[  3] = 3.29999895;
    CURVE_IN_V[  4] = 0.0355534;  CURVE_OUT_V[  4] = 3.29999869;
    CURVE_IN_V[  5] = 0.04444175;  CURVE_OUT_V[  5] = 3.29999837;
    CURVE_IN_V[  6] = 0.0533301;  CURVE_OUT_V[  6] = 3.29999797;
    CURVE_IN_V[  7] = 0.06221845;  CURVE_OUT_V[  7] = 3.29999748;
    CURVE_IN_V[  8] = 0.0711068;  CURVE_OUT_V[  8] = 3.29999686;
    CURVE_IN_V[  9] = 0.07999515;  CURVE_OUT_V[  9] = 3.29999609;
    CURVE_IN_V[ 10] = 0.0888835;  CURVE_OUT_V[ 10] = 3.29999514;
    CURVE_IN_V[ 11] = 0.09777185;  CURVE_OUT_V[ 11] = 3.29999396;
    CURVE_IN_V[ 12] = 0.1066602;  CURVE_OUT_V[ 12] = 3.29999249;
    CURVE_IN_V[ 13] = 0.11554855;  CURVE_OUT_V[ 13] = 3.29999068;
    CURVE_IN_V[ 14] = 0.1244369;  CURVE_OUT_V[ 14] = 3.29998844;
    CURVE_IN_V[ 15] = 0.13332525;  CURVE_OUT_V[ 15] = 3.29998567;
    CURVE_IN_V[ 16] = 0.1422136;  CURVE_OUT_V[ 16] = 3.29998226;
    CURVE_IN_V[ 17] = 0.15110195;  CURVE_OUT_V[ 17] = 3.29997806;
    CURVE_IN_V[ 18] = 0.1599903;  CURVE_OUT_V[ 18] = 3.29997289;
    CURVE_IN_V[ 19] = 0.16887865;  CURVE_OUT_V[ 19] = 3.29996654;
    CURVE_IN_V[ 20] = 0.177767;  CURVE_OUT_V[ 20] = 3.29995875;
    CURVE_IN_V[ 21] = 0.18665535;  CURVE_OUT_V[ 21] = 3.29994921;
    CURVE_IN_V[ 22] = 0.1955437;  CURVE_OUT_V[ 22] = 3.29993755;
    CURVE_IN_V[ 23] = 0.20443205;  CURVE_OUT_V[ 23] = 3.29992333;
    CURVE_IN_V[ 24] = 0.2133204;  CURVE_OUT_V[ 24] = 3.29990601;
    CURVE_IN_V[ 25] = 0.22220875;  CURVE_OUT_V[ 25] = 3.29988496;
    CURVE_IN_V[ 26] = 0.2310971;  CURVE_OUT_V[ 26] = 3.29985943;
    CURVE_IN_V[ 27] = 0.23998545;  CURVE_OUT_V[ 27] = 3.29982852;
    CURVE_IN_V[ 28] = 0.2488738;  CURVE_OUT_V[ 28] = 3.29979118;
    CURVE_IN_V[ 29] = 0.25776215;  CURVE_OUT_V[ 29] = 3.29974617;
    CURVE_IN_V[ 30] = 0.2666505;  CURVE_OUT_V[ 30] = 3.29969205;
    CURVE_IN_V[ 31] = 0.27553885;  CURVE_OUT_V[ 31] = 3.29962711;
    CURVE_IN_V[ 32] = 0.2844272;  CURVE_OUT_V[ 32] = 3.29954941;
    CURVE_IN_V[ 33] = 0.29331555;  CURVE_OUT_V[ 33] = 3.29945668;
    CURVE_IN_V[ 34] = 0.3022039;  CURVE_OUT_V[ 34] = 3.29934635;
    CURVE_IN_V[ 35] = 0.31109225;  CURVE_OUT_V[ 35] = 3.29921551;
    CURVE_IN_V[ 36] = 0.3199806;  CURVE_OUT_V[ 36] = 3.29906092;
    CURVE_IN_V[ 37] = 0.32886895;  CURVE_OUT_V[ 37] = 3.29887899;
    CURVE_IN_V[ 38] = 0.3377573;  CURVE_OUT_V[ 38] = 3.29866585;
    CURVE_IN_V[ 39] = 0.34664565;  CURVE_OUT_V[ 39] = 3.29841734;
    CURVE_IN_V[ 40] = 0.355534;  CURVE_OUT_V[ 40] = 3.29812913;
    CURVE_IN_V[ 41] = 0.36442235;  CURVE_OUT_V[ 41] = 3.29779676;
    CURVE_IN_V[ 42] = 0.3733107;  CURVE_OUT_V[ 42] = 3.29741576;
    CURVE_IN_V[ 43] = 0.38219905;  CURVE_OUT_V[ 43] = 3.29698178;
    CURVE_IN_V[ 44] = 0.3910874;  CURVE_OUT_V[ 44] = 3.29649067;
    CURVE_IN_V[ 45] = 0.39997575;  CURVE_OUT_V[ 45] = 3.29593865;
    CURVE_IN_V[ 46] = 0.4088641;  CURVE_OUT_V[ 46] = 3.29532238;
    CURVE_IN_V[ 47] = 0.41775245;  CURVE_OUT_V[ 47] = 3.29463909;
    CURVE_IN_V[ 48] = 0.4266408;  CURVE_OUT_V[ 48] = 3.29388659;
    CURVE_IN_V[ 49] = 0.43552915;  CURVE_OUT_V[ 49] = 3.29306338;
    CURVE_IN_V[ 50] = 0.4444175;  CURVE_OUT_V[ 50] = 3.29216863;
    CURVE_IN_V[ 51] = 0.45330585;  CURVE_OUT_V[ 51] = 3.29120215;
    CURVE_IN_V[ 52] = 0.4621942;  CURVE_OUT_V[ 52] = 3.29016441;
    CURVE_IN_V[ 53] = 0.47108255;  CURVE_OUT_V[ 53] = 3.28905641;
    CURVE_IN_V[ 54] = 0.4799709;  CURVE_OUT_V[ 54] = 3.28787964;
    CURVE_IN_V[ 55] = 0.48885925;  CURVE_OUT_V[ 55] = 3.28663599;
    CURVE_IN_V[ 56] = 0.4977476;  CURVE_OUT_V[ 56] = 3.28532768;
    CURVE_IN_V[ 57] = 0.50663595;  CURVE_OUT_V[ 57] = 3.28395713;
    CURVE_IN_V[ 58] = 0.5155243;  CURVE_OUT_V[ 58] = 3.28252694;
    CURVE_IN_V[ 59] = 0.52441265;  CURVE_OUT_V[ 59] = 3.28103974;
    CURVE_IN_V[ 60] = 0.533301;  CURVE_OUT_V[ 60] = 3.27949818;
    CURVE_IN_V[ 61] = 0.54218935;  CURVE_OUT_V[ 61] = 3.27790486;
    CURVE_IN_V[ 62] = 0.5510777;  CURVE_OUT_V[ 62] = 3.27626229;
    CURVE_IN_V[ 63] = 0.55996605;  CURVE_OUT_V[ 63] = 3.27457282;
    CURVE_IN_V[ 64] = 0.5688544;  CURVE_OUT_V[ 64] = 3.27283868;
    CURVE_IN_V[ 65] = 0.57774275;  CURVE_OUT_V[ 65] = 3.2710619;
    CURVE_IN_V[ 66] = 0.5866311;  CURVE_OUT_V[ 66] = 3.26924437;
    CURVE_IN_V[ 67] = 0.59551945;  CURVE_OUT_V[ 67] = 3.26738774;
    CURVE_IN_V[ 68] = 0.6044078;  CURVE_OUT_V[ 68] = 3.26549353;
    CURVE_IN_V[ 69] = 0.61329615;  CURVE_OUT_V[ 69] = 3.26356305;
    CURVE_IN_V[ 70] = 0.6221845;  CURVE_OUT_V[ 70] = 3.26159745;
    CURVE_IN_V[ 71] = 0.63107285;  CURVE_OUT_V[ 71] = 3.25959772;
    CURVE_IN_V[ 72] = 0.6399612;  CURVE_OUT_V[ 72] = 3.2575647;
    CURVE_IN_V[ 73] = 0.64884955;  CURVE_OUT_V[ 73] = 3.2554991;
    CURVE_IN_V[ 74] = 0.6577379;  CURVE_OUT_V[ 74] = 3.25340149;
    CURVE_IN_V[ 75] = 0.66662625;  CURVE_OUT_V[ 75] = 3.25127231;
    CURVE_IN_V[ 76] = 0.6755146;  CURVE_OUT_V[ 76] = 3.24911194;
    CURVE_IN_V[ 77] = 0.68440295;  CURVE_OUT_V[ 77] = 3.24692062;
    CURVE_IN_V[ 78] = 0.6932913;  CURVE_OUT_V[ 78] = 3.24469853;
    CURVE_IN_V[ 79] = 0.70217965;  CURVE_OUT_V[ 79] = 3.24244576;
    CURVE_IN_V[ 80] = 0.711068;  CURVE_OUT_V[ 80] = 3.24016234;
    CURVE_IN_V[ 81] = 0.71995635;  CURVE_OUT_V[ 81] = 3.23784823;
    CURVE_IN_V[ 82] = 0.7288447;  CURVE_OUT_V[ 82] = 3.23550334;
    CURVE_IN_V[ 83] = 0.73773305;  CURVE_OUT_V[ 83] = 3.23312754;
    CURVE_IN_V[ 84] = 0.7466214;  CURVE_OUT_V[ 84] = 3.23072063;
    CURVE_IN_V[ 85] = 0.75550975;  CURVE_OUT_V[ 85] = 3.2282824;
    CURVE_IN_V[ 86] = 0.7643981;  CURVE_OUT_V[ 86] = 3.22581258;
    CURVE_IN_V[ 87] = 0.77328645;  CURVE_OUT_V[ 87] = 3.22331087;
    CURVE_IN_V[ 88] = 0.7821748;  CURVE_OUT_V[ 88] = 3.22077696;
    CURVE_IN_V[ 89] = 0.79106315;  CURVE_OUT_V[ 89] = 3.21821048;
    CURVE_IN_V[ 90] = 0.7999515;  CURVE_OUT_V[ 90] = 3.21561106;
    CURVE_IN_V[ 91] = 0.80883985;  CURVE_OUT_V[ 91] = 3.2129783;
    CURVE_IN_V[ 92] = 0.8177282;  CURVE_OUT_V[ 92] = 3.21031175;
    CURVE_IN_V[ 93] = 0.82661655;  CURVE_OUT_V[ 93] = 3.20761098;
    CURVE_IN_V[ 94] = 0.8355049;  CURVE_OUT_V[ 94] = 3.2048755;
    CURVE_IN_V[ 95] = 0.84439325;  CURVE_OUT_V[ 95] = 3.20210482;
    CURVE_IN_V[ 96] = 0.8532816;  CURVE_OUT_V[ 96] = 3.19929841;
    CURVE_IN_V[ 97] = 0.86216995;  CURVE_OUT_V[ 97] = 3.19645575;
    CURVE_IN_V[ 98] = 0.8710583;  CURVE_OUT_V[ 98] = 3.19357625;
    CURVE_IN_V[ 99] = 0.87994665;  CURVE_OUT_V[ 99] = 3.19065935;
    CURVE_IN_V[100] = 0.888835;  CURVE_OUT_V[100] = 3.18770442;
    CURVE_IN_V[101] = 0.89772335;  CURVE_OUT_V[101] = 3.18471084;
    CURVE_IN_V[102] = 0.9066117;  CURVE_OUT_V[102] = 3.18167794;
    CURVE_IN_V[103] = 0.91550005;  CURVE_OUT_V[103] = 3.17860506;
    CURVE_IN_V[104] = 0.9243884;  CURVE_OUT_V[104] = 3.17549146;
    CURVE_IN_V[105] = 0.93327675;  CURVE_OUT_V[105] = 3.17233643;
    CURVE_IN_V[106] = 0.9421651;  CURVE_OUT_V[106] = 3.16913919;
    CURVE_IN_V[107] = 0.95105345;  CURVE_OUT_V[107] = 3.16589896;
    CURVE_IN_V[108] = 0.9599418;  CURVE_OUT_V[108] = 3.1626149;
    CURVE_IN_V[109] = 0.96883015;  CURVE_OUT_V[109] = 3.15928616;
    CURVE_IN_V[110] = 0.9777185;  CURVE_OUT_V[110] = 3.15591184;
    CURVE_IN_V[111] = 0.98660685;  CURVE_OUT_V[111] = 3.15249103;
    CURVE_IN_V[112] = 0.9954952;  CURVE_OUT_V[112] = 3.14902275;
    CURVE_IN_V[113] = 1.00438355;  CURVE_OUT_V[113] = 3.145506;
    CURVE_IN_V[114] = 1.0132719;  CURVE_OUT_V[114] = 3.14193974;
    CURVE_IN_V[115] = 1.02216025;  CURVE_OUT_V[115] = 3.13832288;
    CURVE_IN_V[116] = 1.0310486;  CURVE_OUT_V[116] = 3.13465428;
    CURVE_IN_V[117] = 1.03993695;  CURVE_OUT_V[117] = 3.13093277;
    CURVE_IN_V[118] = 1.0488253;  CURVE_OUT_V[118] = 3.12715712;
    CURVE_IN_V[119] = 1.05771365;  CURVE_OUT_V[119] = 3.12332604;
    CURVE_IN_V[120] = 1.066602;  CURVE_OUT_V[120] = 3.11943819;
    CURVE_IN_V[121] = 1.07549035;  CURVE_OUT_V[121] = 3.11549217;
    CURVE_IN_V[122] = 1.0843787;  CURVE_OUT_V[122] = 3.11148652;
    CURVE_IN_V[123] = 1.09326705;  CURVE_OUT_V[123] = 3.10741973;
    CURVE_IN_V[124] = 1.1021554;  CURVE_OUT_V[124] = 3.10329019;
    CURVE_IN_V[125] = 1.11104375;  CURVE_OUT_V[125] = 3.09909623;
    CURVE_IN_V[126] = 1.1199321;  CURVE_OUT_V[126] = 3.09483612;
    CURVE_IN_V[127] = 1.12882045;  CURVE_OUT_V[127] = 3.09050802;
    CURVE_IN_V[128] = 1.1377088;  CURVE_OUT_V[128] = 3.08611002;
    CURVE_IN_V[129] = 1.14659715;  CURVE_OUT_V[129] = 3.08164012;
    CURVE_IN_V[130] = 1.1554855;  CURVE_OUT_V[130] = 3.0770962;
    CURVE_IN_V[131] = 1.16437385;  CURVE_OUT_V[131] = 3.07247607;
    CURVE_IN_V[132] = 1.1732622;  CURVE_OUT_V[132] = 3.0677774;
    CURVE_IN_V[133] = 1.18215055;  CURVE_OUT_V[133] = 3.06299776;
    CURVE_IN_V[134] = 1.1910389;  CURVE_OUT_V[134] = 3.05813458;
    CURVE_IN_V[135] = 1.19992725;  CURVE_OUT_V[135] = 3.05318517;
    CURVE_IN_V[136] = 1.2088156;  CURVE_OUT_V[136] = 3.04814668;
    CURVE_IN_V[137] = 1.21770395;  CURVE_OUT_V[137] = 3.04301611;
    CURVE_IN_V[138] = 1.2265923;  CURVE_OUT_V[138] = 3.03779031;
    CURVE_IN_V[139] = 1.23548065;  CURVE_OUT_V[139] = 3.03246593;
    CURVE_IN_V[140] = 1.244369;  CURVE_OUT_V[140] = 3.02703944;
    CURVE_IN_V[141] = 1.25325735;  CURVE_OUT_V[141] = 3.02150711;
    CURVE_IN_V[142] = 1.2621457;  CURVE_OUT_V[142] = 3.01586498;
    CURVE_IN_V[143] = 1.27103405;  CURVE_OUT_V[143] = 3.01010884;
    CURVE_IN_V[144] = 1.2799224;  CURVE_OUT_V[144] = 3.00423424;
    CURVE_IN_V[145] = 1.28881075;  CURVE_OUT_V[145] = 2.99823644;
    CURVE_IN_V[146] = 1.2976991;  CURVE_OUT_V[146] = 2.99211039;
    CURVE_IN_V[147] = 1.30658745;  CURVE_OUT_V[147] = 2.9858507;
    CURVE_IN_V[148] = 1.3154758;  CURVE_OUT_V[148] = 2.97945164;
    CURVE_IN_V[149] = 1.32436415;  CURVE_OUT_V[149] = 2.97290706;
    CURVE_IN_V[150] = 1.3332525;  CURVE_OUT_V[150] = 2.96621039;
    CURVE_IN_V[151] = 1.34214085;  CURVE_OUT_V[151] = 2.95935456;
    CURVE_IN_V[152] = 1.3510292;  CURVE_OUT_V[152] = 2.952332;
    CURVE_IN_V[153] = 1.35991755;  CURVE_OUT_V[153] = 2.94513454;
    CURVE_IN_V[154] = 1.3688059;  CURVE_OUT_V[154] = 2.93775337;
    CURVE_IN_V[155] = 1.37769425;  CURVE_OUT_V[155] = 2.93017897;
    CURVE_IN_V[156] = 1.3865826;  CURVE_OUT_V[156] = 2.92240102;
    CURVE_IN_V[157] = 1.39547095;  CURVE_OUT_V[157] = 2.91440829;
    CURVE_IN_V[158] = 1.4043593;  CURVE_OUT_V[158] = 2.9061886;
    CURVE_IN_V[159] = 1.41324765;  CURVE_OUT_V[159] = 2.89772859;
    CURVE_IN_V[160] = 1.422136;  CURVE_OUT_V[160] = 2.88901366;
    CURVE_IN_V[161] = 1.43102435;  CURVE_OUT_V[161] = 2.88002777;
    CURVE_IN_V[162] = 1.4399127;  CURVE_OUT_V[162] = 2.87075321;
    CURVE_IN_V[163] = 1.44880105;  CURVE_OUT_V[163] = 2.86117042;
    CURVE_IN_V[164] = 1.4576894;  CURVE_OUT_V[164] = 2.85125762;
    CURVE_IN_V[165] = 1.46657775;  CURVE_OUT_V[165] = 2.84099055;
    CURVE_IN_V[166] = 1.4754661;  CURVE_OUT_V[166] = 2.83034198;
    CURVE_IN_V[167] = 1.48435445;  CURVE_OUT_V[167] = 2.81928127;
    CURVE_IN_V[168] = 1.4932428;  CURVE_OUT_V[168] = 2.80777366;
    CURVE_IN_V[169] = 1.50213115;  CURVE_OUT_V[169] = 2.79577954;
    CURVE_IN_V[170] = 1.5110195;  CURVE_OUT_V[170] = 2.78325346;
    CURVE_IN_V[171] = 1.51990785;  CURVE_OUT_V[171] = 2.77014284;
    CURVE_IN_V[172] = 1.5287962;  CURVE_OUT_V[172] = 2.7563864;
    CURVE_IN_V[173] = 1.53768455;  CURVE_OUT_V[173] = 2.74191202;
    CURVE_IN_V[174] = 1.5465729;  CURVE_OUT_V[174] = 2.72663398;
    CURVE_IN_V[175] = 1.55546125;  CURVE_OUT_V[175] = 2.71044915;
    CURVE_IN_V[176] = 1.5643496;  CURVE_OUT_V[176] = 2.69323194;
    CURVE_IN_V[177] = 1.57323795;  CURVE_OUT_V[177] = 2.67482712;
    CURVE_IN_V[178] = 1.5821263;  CURVE_OUT_V[178] = 2.65503976;
    CURVE_IN_V[179] = 1.59101465;  CURVE_OUT_V[179] = 2.63362082;
    CURVE_IN_V[180] = 1.599903;  CURVE_OUT_V[180] = 2.61024648;
    CURVE_IN_V[181] = 1.60879135;  CURVE_OUT_V[181] = 2.58448908;
    CURVE_IN_V[182] = 1.6176797;  CURVE_OUT_V[182] = 2.55577976;
    CURVE_IN_V[183] = 1.62656805;  CURVE_OUT_V[183] = 2.52337407;
    CURVE_IN_V[184] = 1.6354564;  CURVE_OUT_V[184] = 2.48636889;
    CURVE_IN_V[185] = 1.64434475;  CURVE_OUT_V[185] = 2.44388747;
    CURVE_IN_V[186] = 1.6532331;  CURVE_OUT_V[186] = 2.39550175;
    CURVE_IN_V[187] = 1.66212145;  CURVE_OUT_V[187] = 2.34153593;
    CURVE_IN_V[188] = 1.6710098;  CURVE_OUT_V[188] = 2.28278448;
    CURVE_IN_V[189] = 1.67989815;  CURVE_OUT_V[189] = 2.22005093;
    CURVE_IN_V[190] = 1.6887865;  CURVE_OUT_V[190] = 2.15399959;
    CURVE_IN_V[191] = 1.69767485;  CURVE_OUT_V[191] = 2.08519514;
    CURVE_IN_V[192] = 1.7065632;  CURVE_OUT_V[192] = 2.01415353;
    CURVE_IN_V[193] = 1.71545155;  CURVE_OUT_V[193] = 1.94136833;
    CURVE_IN_V[194] = 1.7243399;  CURVE_OUT_V[194] = 1.867321;
    CURVE_IN_V[195] = 1.73322825;  CURVE_OUT_V[195] = 1.79248438;
    CURVE_IN_V[196] = 1.7421166;  CURVE_OUT_V[196] = 1.71732412;
    CURVE_IN_V[197] = 1.75100495;  CURVE_OUT_V[197] = 1.6422995;
    CURVE_IN_V[198] = 1.7598933;  CURVE_OUT_V[198] = 1.56786408;
    CURVE_IN_V[199] = 1.76878165;  CURVE_OUT_V[199] = 1.49446552;
    CURVE_IN_V[200] = 1.77767;  CURVE_OUT_V[200] = 1.42254386;
    CURVE_IN_V[201] = 1.78655835;  CURVE_OUT_V[201] = 1.35252759;
    CURVE_IN_V[202] = 1.7954467;  CURVE_OUT_V[202] = 1.28482691;
    CURVE_IN_V[203] = 1.80433505;  CURVE_OUT_V[203] = 1.21982388;
    CURVE_IN_V[204] = 1.8132234;  CURVE_OUT_V[204] = 1.15786003;
    CURVE_IN_V[205] = 1.82211175;  CURVE_OUT_V[205] = 1.09922248;
    CURVE_IN_V[206] = 1.8310001;  CURVE_OUT_V[206] = 1.04413081;
    CURVE_IN_V[207] = 1.83988845;  CURVE_OUT_V[207] = 0.992727185;
    CURVE_IN_V[208] = 1.8487768;  CURVE_OUT_V[208] = 0.945072686;
    CURVE_IN_V[209] = 1.85766515;  CURVE_OUT_V[209] = 0.901150694;
    CURVE_IN_V[210] = 1.8665535;  CURVE_OUT_V[210] = 0.860873599;
    CURVE_IN_V[211] = 1.87544185;  CURVE_OUT_V[211] = 0.824082885;
    CURVE_IN_V[212] = 1.8843302;  CURVE_OUT_V[212] = 0.790539127;
    CURVE_IN_V[213] = 1.89321855;  CURVE_OUT_V[213] = 0.759922963;
    CURVE_IN_V[214] = 1.9021069;  CURVE_OUT_V[214] = 0.731869444;
    CURVE_IN_V[215] = 1.91099525;  CURVE_OUT_V[215] = 0.7060189;
    CURVE_IN_V[216] = 1.9198836;  CURVE_OUT_V[216] = 0.682052096;
    CURVE_IN_V[217] = 1.92877195;  CURVE_OUT_V[217] = 0.659701439;
    CURVE_IN_V[218] = 1.9376603;  CURVE_OUT_V[218] = 0.638747812;
    CURVE_IN_V[219] = 1.94654865;  CURVE_OUT_V[219] = 0.619012601;
    CURVE_IN_V[220] = 1.955437;  CURVE_OUT_V[220] = 0.600349542;
    CURVE_IN_V[221] = 1.96432535;  CURVE_OUT_V[221] = 0.582637844;
    CURVE_IN_V[222] = 1.9732137;  CURVE_OUT_V[222] = 0.565776791;
    CURVE_IN_V[223] = 1.98210205;  CURVE_OUT_V[223] = 0.549681585;
    CURVE_IN_V[224] = 1.9909904;  CURVE_OUT_V[224] = 0.53428017;
    CURVE_IN_V[225] = 1.99987875;  CURVE_OUT_V[225] = 0.519510785;
    CURVE_IN_V[226] = 2.0087671;  CURVE_OUT_V[226] = 0.505320073;
    CURVE_IN_V[227] = 2.01765545;  CURVE_OUT_V[227] = 0.491661606;
    CURVE_IN_V[228] = 2.0265438;  CURVE_OUT_V[228] = 0.478494711;
    CURVE_IN_V[229] = 2.03543215;  CURVE_OUT_V[229] = 0.465783547;
    CURVE_IN_V[230] = 2.0443205;  CURVE_OUT_V[230] = 0.45349635;
    CURVE_IN_V[231] = 2.05320885;  CURVE_OUT_V[231] = 0.441604831;
    CURVE_IN_V[232] = 2.0620972;  CURVE_OUT_V[232] = 0.430083674;
    CURVE_IN_V[233] = 2.07098555;  CURVE_OUT_V[233] = 0.418910129;
    CURVE_IN_V[234] = 2.0798739;  CURVE_OUT_V[234] = 0.40806367;
    CURVE_IN_V[235] = 2.08876225;  CURVE_OUT_V[235] = 0.397525709;
    CURVE_IN_V[236] = 2.0976506;  CURVE_OUT_V[236] = 0.387279358;
    CURVE_IN_V[237] = 2.10653895;  CURVE_OUT_V[237] = 0.377309225;
    CURVE_IN_V[238] = 2.1154273;  CURVE_OUT_V[238] = 0.367601236;
    CURVE_IN_V[239] = 2.12431565;  CURVE_OUT_V[239] = 0.358142494;
    CURVE_IN_V[240] = 2.133204;  CURVE_OUT_V[240] = 0.348921146;
    CURVE_IN_V[241] = 2.14209235;  CURVE_OUT_V[241] = 0.339926274;
    CURVE_IN_V[242] = 2.1509807;  CURVE_OUT_V[242] = 0.331147798;
    CURVE_IN_V[243] = 2.15986905;  CURVE_OUT_V[243] = 0.322576395;
    CURVE_IN_V[244] = 2.1687574;  CURVE_OUT_V[244] = 0.314203422;
    CURVE_IN_V[245] = 2.17764575;  CURVE_OUT_V[245] = 0.306020854;
    CURVE_IN_V[246] = 2.1865341;  CURVE_OUT_V[246] = 0.298021225;
    CURVE_IN_V[247] = 2.19542245;  CURVE_OUT_V[247] = 0.29019758;
    CURVE_IN_V[248] = 2.2043108;  CURVE_OUT_V[248] = 0.282543431;
    CURVE_IN_V[249] = 2.21319915;  CURVE_OUT_V[249] = 0.275052713;
    CURVE_IN_V[250] = 2.2220875;  CURVE_OUT_V[250] = 0.267719753;
    CURVE_IN_V[251] = 2.23097585;  CURVE_OUT_V[251] = 0.260539235;
    CURVE_IN_V[252] = 2.2398642;  CURVE_OUT_V[252] = 0.253506175;
    CURVE_IN_V[253] = 2.24875255;  CURVE_OUT_V[253] = 0.246615892;
    CURVE_IN_V[254] = 2.2576409;  CURVE_OUT_V[254] = 0.239863989;
    CURVE_IN_V[255] = 2.26652925;  CURVE_OUT_V[255] = 0.233246328;
    CURVE_IN_V[256] = 2.2754176;  CURVE_OUT_V[256] = 0.226759017;
    CURVE_IN_V[257] = 2.28430595;  CURVE_OUT_V[257] = 0.220398388;
    CURVE_IN_V[258] = 2.2931943;  CURVE_OUT_V[258] = 0.214160989;
    CURVE_IN_V[259] = 2.30208265;  CURVE_OUT_V[259] = 0.208043568;
    CURVE_IN_V[260] = 2.310971;  CURVE_OUT_V[260] = 0.202043066;
    CURVE_IN_V[261] = 2.31985935;  CURVE_OUT_V[261] = 0.196156613;
    CURVE_IN_V[262] = 2.3287477;  CURVE_OUT_V[262] = 0.190381528;
    CURVE_IN_V[263] = 2.33763605;  CURVE_OUT_V[263] = 0.184715332;
    CURVE_IN_V[264] = 2.3465244;  CURVE_OUT_V[264] = 0.179155777;
    CURVE_IN_V[265] = 2.35541275;  CURVE_OUT_V[265] = 0.173700918;
    CURVE_IN_V[266] = 2.3643011;  CURVE_OUT_V[266] = 0.16834925;
    CURVE_IN_V[267] = 2.37318945;  CURVE_OUT_V[267] = 0.16309991;
    CURVE_IN_V[268] = 2.3820778;  CURVE_OUT_V[268] = 0.157952745;
    CURVE_IN_V[269] = 2.39096615;  CURVE_OUT_V[269] = 0.152907445;
    CURVE_IN_V[270] = 2.3998545;  CURVE_OUT_V[270] = 0.147961826;
    CURVE_IN_V[271] = 2.40874285;  CURVE_OUT_V[271] = 0.143111929;
    CURVE_IN_V[272] = 2.4176312;  CURVE_OUT_V[272] = 0.138353874;
    CURVE_IN_V[273] = 2.42651955;  CURVE_OUT_V[273] = 0.133684679;
    CURVE_IN_V[274] = 2.4354079;  CURVE_OUT_V[274] = 0.129102098;
    CURVE_IN_V[275] = 2.44429625;  CURVE_OUT_V[275] = 0.124604335;
    CURVE_IN_V[276] = 2.4531846;  CURVE_OUT_V[276] = 0.120189868;
    CURVE_IN_V[277] = 2.46207295;  CURVE_OUT_V[277] = 0.115857358;
    CURVE_IN_V[278] = 2.4709613;  CURVE_OUT_V[278] = 0.111605599;
    CURVE_IN_V[279] = 2.47984965;  CURVE_OUT_V[279] = 0.107433495;
    CURVE_IN_V[280] = 2.488738;  CURVE_OUT_V[280] = 0.103340044;
    CURVE_IN_V[281] = 2.49762635;  CURVE_OUT_V[281] = 0.0993243332;
    CURVE_IN_V[282] = 2.5065147;  CURVE_OUT_V[282] = 0.0953855332;
    CURVE_IN_V[283] = 2.51540305;  CURVE_OUT_V[283] = 0.0915228982;
    CURVE_IN_V[284] = 2.5242914;  CURVE_OUT_V[284] = 0.0877357659;
    CURVE_IN_V[285] = 2.53317975;  CURVE_OUT_V[285] = 0.0840235591;
    CURVE_IN_V[286] = 2.5420681;  CURVE_OUT_V[286] = 0.0803857881;
    CURVE_IN_V[287] = 2.55095645;  CURVE_OUT_V[287] = 0.0768220547;
    CURVE_IN_V[288] = 2.5598448;  CURVE_OUT_V[288] = 0.0733320558;
    CURVE_IN_V[289] = 2.56873315;  CURVE_OUT_V[289] = 0.0699155889;
    CURVE_IN_V[290] = 2.5776215;  CURVE_OUT_V[290] = 0.0665725568;
    CURVE_IN_V[291] = 2.58650985;  CURVE_OUT_V[291] = 0.0633029746;
    CURVE_IN_V[292] = 2.5953982;  CURVE_OUT_V[292] = 0.060106975;
    CURVE_IN_V[293] = 2.60428655;  CURVE_OUT_V[293] = 0.056984816;
    CURVE_IN_V[294] = 2.6131749;  CURVE_OUT_V[294] = 0.0539368868;
    CURVE_IN_V[295] = 2.62206325;  CURVE_OUT_V[295] = 0.0509637145;
    CURVE_IN_V[296] = 2.6309516;  CURVE_OUT_V[296] = 0.0480659703;
    CURVE_IN_V[297] = 2.63983995;  CURVE_OUT_V[297] = 0.045244474;
    CURVE_IN_V[298] = 2.6487283;  CURVE_OUT_V[298] = 0.0425001981;
    CURVE_IN_V[299] = 2.65761665;  CURVE_OUT_V[299] = 0.039834269;
    CURVE_IN_V[300] = 2.666505;  CURVE_OUT_V[300] = 0.0372479664;
    CURVE_IN_V[301] = 2.67539335;  CURVE_OUT_V[301] = 0.0347427185;
    CURVE_IN_V[302] = 2.6842817;  CURVE_OUT_V[302] = 0.0323200935;
    CURVE_IN_V[303] = 2.69317005;  CURVE_OUT_V[303] = 0.0299817856;
    CURVE_IN_V[304] = 2.7020584;  CURVE_OUT_V[304] = 0.0277295954;
    CURVE_IN_V[305] = 2.71094675;  CURVE_OUT_V[305] = 0.0255654023;
    CURVE_IN_V[306] = 2.7198351;  CURVE_OUT_V[306] = 0.0234911298;
    CURVE_IN_V[307] = 2.72872345;  CURVE_OUT_V[307] = 0.0215087023;
    CURVE_IN_V[308] = 2.7376118;  CURVE_OUT_V[308] = 0.0196199922;
    CURVE_IN_V[309] = 2.74650015;  CURVE_OUT_V[309] = 0.0178267591;
    CURVE_IN_V[310] = 2.7553885;  CURVE_OUT_V[310] = 0.0161305794;
    CURVE_IN_V[311] = 2.76427685;  CURVE_OUT_V[311] = 0.0145327708;
    CURVE_IN_V[312] = 2.7731652;  CURVE_OUT_V[312] = 0.0130343097;
    CURVE_IN_V[313] = 2.78205355;  CURVE_OUT_V[313] = 0.0116357487;
    CURVE_IN_V[314] = 2.7909419;  CURVE_OUT_V[314] = 0.0103371342;
    CURVE_IN_V[315] = 2.79983025;  CURVE_OUT_V[315] = 0.00913793218;
    CURVE_IN_V[316] = 2.8087186;  CURVE_OUT_V[316] = 0.00803696463;
    CURVE_IN_V[317] = 2.81760695;  CURVE_OUT_V[317] = 0.00703236313;
    CURVE_IN_V[318] = 2.8264953;  CURVE_OUT_V[318] = 0.00612154474;
    CURVE_IN_V[319] = 2.83538365;  CURVE_OUT_V[319] = 0.00530121388;
    CURVE_IN_V[320] = 2.844272;  CURVE_OUT_V[320] = 0.00456739321;
    CURVE_IN_V[321] = 2.85316035;  CURVE_OUT_V[321] = 0.00391548401;
    CURVE_IN_V[322] = 2.8620487;  CURVE_OUT_V[322] = 0.00334035468;
    CURVE_IN_V[323] = 2.87093705;  CURVE_OUT_V[323] = 0.00283645319;
    CURVE_IN_V[324] = 2.8798254;  CURVE_OUT_V[324] = 0.00239793723;
    CURVE_IN_V[325] = 2.88871375;  CURVE_OUT_V[325] = 0.00201881405;
    CURVE_IN_V[326] = 2.8976021;  CURVE_OUT_V[326] = 0.00169308111;
    CURVE_IN_V[327] = 2.90649045;  CURVE_OUT_V[327] = 0.00141485868;
    CURVE_IN_V[328] = 2.9153788;  CURVE_OUT_V[328] = 0.00117850664;
    CURVE_IN_V[329] = 2.92426715;  CURVE_OUT_V[329] = 0.000978719519;
    CURVE_IN_V[330] = 2.9331555;  CURVE_OUT_V[330] = 0.000810596426;
    CURVE_IN_V[331] = 2.94204385;  CURVE_OUT_V[331] = 0.000669684935;
    CURVE_IN_V[332] = 2.9509322;  CURVE_OUT_V[332] = 0.000552000474;
    CURVE_IN_V[333] = 2.95982055;  CURVE_OUT_V[333] = 0.000454024543;
    CURVE_IN_V[334] = 2.9687089;  CURVE_OUT_V[334] = 0.000372686223;
    CURVE_IN_V[335] = 2.97759725;  CURVE_OUT_V[335] = 0.000305331791;
    CURVE_IN_V[336] = 2.9864856;  CURVE_OUT_V[336] = 0.000249687063;
    CURVE_IN_V[337] = 2.99537395;  CURVE_OUT_V[337] = 0.000203816378;
    CURVE_IN_V[338] = 3.0042623;  CURVE_OUT_V[338] = 0.000166081294;
    CURVE_IN_V[339] = 3.01315065;  CURVE_OUT_V[339] = 0.000135101093;
    CURVE_IN_V[340] = 3.022039;  CURVE_OUT_V[340] = 0.000109716431;
    CURVE_IN_V[341] = 3.03092735;  CURVE_OUT_V[341] = 8.89567549e-05;
    CURVE_IN_V[342] = 3.0398157;  CURVE_OUT_V[342] = 7.20116655e-05;
    CURVE_IN_V[343] = 3.04870405;  CURVE_OUT_V[343] = 5.82060902e-05;
    CURVE_IN_V[344] = 3.0575924;  CURVE_OUT_V[344] = 4.69789575e-05;
    CURVE_IN_V[345] = 3.06648075;  CURVE_OUT_V[345] = 3.78649927e-05;
    CURVE_IN_V[346] = 3.0753691;  CURVE_OUT_V[346] = 3.04792386e-05;
    CURVE_IN_V[347] = 3.08425745;  CURVE_OUT_V[347] = 2.45039292e-05;
    CURVE_IN_V[348] = 3.0931458;  CURVE_OUT_V[348] = 1.96773809e-05;
    CURVE_IN_V[349] = 3.10203415;  CURVE_OUT_V[349] = 1.57846076e-05;
    CURVE_IN_V[350] = 3.1109225;  CURVE_OUT_V[350] = 1.2649407e-05;
    CURVE_IN_V[351] = 3.11981085;  CURVE_OUT_V[351] = 1.01277035e-05;
    CURVE_IN_V[352] = 3.1286992;  CURVE_OUT_V[352] = 8.10196074e-06;
    CURVE_IN_V[353] = 3.13758755;  CURVE_OUT_V[353] = 6.47650503e-06;
    CURVE_IN_V[354] = 3.1464759;  CURVE_OUT_V[354] = 5.17362435e-06;
    CURVE_IN_V[355] = 3.15536425;  CURVE_OUT_V[355] = 4.13032311e-06;
    CURVE_IN_V[356] = 3.1642526;  CURVE_OUT_V[356] = 3.29563212e-06;
    CURVE_IN_V[357] = 3.17314095;  CURVE_OUT_V[357] = 2.62838579e-06;
    CURVE_IN_V[358] = 3.1820293;  CURVE_OUT_V[358] = 2.09539132e-06;
    CURVE_IN_V[359] = 3.19091765;  CURVE_OUT_V[359] = 1.66992534e-06;
    CURVE_IN_V[360] = 3.199806;  CURVE_OUT_V[360] = 1.3305033e-06;
    CURVE_IN_V[361] = 3.20869435;  CURVE_OUT_V[361] = 1.05987465e-06;
    CURVE_IN_V[362] = 3.2175827;  CURVE_OUT_V[362] = 8.44204781e-07;
    CURVE_IN_V[363] = 3.22647105;  CURVE_OUT_V[363] = 6.72410525e-07;
    CURVE_IN_V[364] = 3.2353594;  CURVE_OUT_V[364] = 5.3562159e-07;
    CURVE_IN_V[365] = 3.24424775;  CURVE_OUT_V[365] = 4.26745018e-07;
    CURVE_IN_V[366] = 3.2531361;  CURVE_OUT_V[366] = 3.40113605e-07;
    CURVE_IN_V[367] = 3.26202445;  CURVE_OUT_V[367] = 2.71202576e-07;
    CURVE_IN_V[368] = 3.2709128;  CURVE_OUT_V[368] = 2.16401639e-07;
    CURVE_IN_V[369] = 3.27980115;  CURVE_OUT_V[369] = 1.72831859e-07;
    CURVE_IN_V[370] = 3.2886895;  CURVE_OUT_V[370] = 1.38198702e-07;
    CURVE_IN_V[371] = 3.29757785;  CURVE_OUT_V[371] = 1.10674281e-07;
    CURVE_IN_V[372] = 3.3064662;  CURVE_OUT_V[372] = 8.88030643e-08;
    CURVE_IN_V[373] = 3.31535455;  CURVE_OUT_V[373] = 7.14264661e-08;
    CURVE_IN_V[374] = 3.3242429;  CURVE_OUT_V[374] = 5.76225796e-08;
    CURVE_IN_V[375] = 3.33313125;  CURVE_OUT_V[375] = 4.66580514e-08;
    CURVE_IN_V[376] = 3.3420196;  CURVE_OUT_V[376] = 3.79496757e-08;
    CURVE_IN_V[377] = 3.35090795;  CURVE_OUT_V[377] = 3.10337655e-08;
    CURVE_IN_V[378] = 3.3597963;  CURVE_OUT_V[378] = 2.55417391e-08;
    CURVE_IN_V[379] = 3.36868465;  CURVE_OUT_V[379] = 2.11806707e-08;
    CURVE_IN_V[380] = 3.377573;  CURVE_OUT_V[380] = 1.77177997e-08;
    CURVE_IN_V[381] = 3.38646135;  CURVE_OUT_V[381] = 1.4968203e-08;
    CURVE_IN_V[382] = 3.3953497;  CURVE_OUT_V[382] = 1.27849823e-08;
    CURVE_IN_V[383] = 3.40423805;  CURVE_OUT_V[383] = 1.10514605e-08;
    CURVE_IN_V[384] = 3.4131264;  CURVE_OUT_V[384] = 9.67497349e-09;
    CURVE_IN_V[385] = 3.42201475;  CURVE_OUT_V[385] = 8.58193517e-09;
    CURVE_IN_V[386] = 3.4309031;  CURVE_OUT_V[386] = 7.71391494e-09;
    CURVE_IN_V[387] = 3.43979145;  CURVE_OUT_V[387] = 7.02451995e-09;
    CURVE_IN_V[388] = 3.4486798;  CURVE_OUT_V[388] = 6.47691695e-09;
    CURVE_IN_V[389] = 3.45756815;  CURVE_OUT_V[389] = 6.04186523e-09;
    CURVE_IN_V[390] = 3.4664565;  CURVE_OUT_V[390] = 5.69615089e-09;
    CURVE_IN_V[391] = 3.47534485;  CURVE_OUT_V[391] = 5.42134798e-09;
    CURVE_IN_V[392] = 3.4842332;  CURVE_OUT_V[392] = 5.20282931e-09;
    CURVE_IN_V[393] = 3.49312155;  CURVE_OUT_V[393] = 5.02898517e-09;
    CURVE_IN_V[394] = 3.5020099;  CURVE_OUT_V[394] = 4.89060071e-09;
    CURVE_IN_V[395] = 3.51089825;  CURVE_OUT_V[395] = 4.78036171e-09;
    CURVE_IN_V[396] = 3.5197866;  CURVE_OUT_V[396] = 4.6924633e-09;
    CURVE_IN_V[397] = 3.52867495;  CURVE_OUT_V[397] = 4.62229796e-09;
    CURVE_IN_V[398] = 3.5375633;  CURVE_OUT_V[398] = 4.56620918e-09;
    CURVE_IN_V[399] = 3.54645165;  CURVE_OUT_V[399] = 4.52129518e-09;
    CURVE_IN_V[400] = 3.55534;  CURVE_OUT_V[400] = 4.48525246e-09;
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
//         40.66 fF, is the load on net outm2 at instance ro_vco/xinv11 of the
//         parent netlist: device capacitance 40.66 fF (xinv2 gaincell.out-,
//         xinv3 gaincell.in+, xinv12 inv2.in). It was measured in ngspice
//         with those cards alone on the node, the node driven rail to rail
//         and back by a ramp of 272.2 ps 10%-90%, as (charge in on the rise -
//         charge in on the fall) / (2 x swing), which cancels static
//         conduction. xinv2 (gaincell.out-) also drives this net; the
//         measurement holds its gates at the rail that turns its channels
//         off, so its capacitance is included and its drive is not modelled.
//         Override per instance, e.g. #(.C_LOAD_F(8.132e-14)) for twice the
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
//         (929.5 ps, the longest edge in the table). The DC transfer is
//         therefore the measured one, while an input ramping toward the
//         threshold keeps postponing the update and the output does not move
//         ahead of its delay.
//
// NOTE 8. Load axis. Measured at 0 fF, 20.33 fF, 40.66 fF, 81.32 fF, 162.6
//         fF, that is 0, 0.5, 1, 2, 4 times the default: zero is the unloaded
//         deck, and 0.5x to 4x spans a factor of 8 around the default for an
//         instance whose fan-out differs from the one measured. Between
//         points delay and time constant are interpolated linearly in load:
//         predicting each interior point from its neighbours, the worst error
//         is 12.2 ps linear in load and 48.3 ps linear in log(load). Outside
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
