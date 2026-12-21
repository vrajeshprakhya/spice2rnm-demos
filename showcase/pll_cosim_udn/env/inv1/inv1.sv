`timescale 1fs/1fs
// inv1: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 333.1 ps rising, 221.1 ps falling), 0.5x..2x.
// Load: C_LOAD_F, default 40.62 fF measured in the parent netlist (see NOTE 2).
// Supply, ground and body pins are declared but not read (see NOTE 3).
// Time: purely event-driven (10 PWL segments, max deviation 0.477% <= 0.5% of swing, exact T_PD at 50%) (see NOTE 1).

module inv1 #(
  parameter real C_LOAD_F = 4.062e-14  // F, output load (see NOTE 1)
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
  localparam real V_THRESHOLD = 1.750097015;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999946;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 4.50912771e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999732;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.839392;  // V, 10%-90% of the characterized input range, 0.0..3.54924 V

  // Edge timing by input slew (see NOTE 5)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;            // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;   // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 8.327269481e-10;  // s, longest input-event gap read as one ramp (see NOTE 6)
  localparam real T_QUIET_S       = 9.286008788e-10;  // s, settle delay for a change that does not cross (see NOTE 7)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Load axis (see NOTE 8)
  localparam int  N_LOAD    = 5;  // table entries

  // Slew x load tables, set by their initializers and never written (see NOTE 9)
  real SLEW_S [0:N_SLEW-1] = '{1.105661585e-10, 1.732266941e-10, 2.713984816e-10, 4.252066126e-10, 6.661815585e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 2.031e-14, 4.062e-14, 8.124e-14, 1.625e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.383007147e-11, 3.920243978e-11, 4.529358214e-11, 5.208619412e-11, 5.949503112e-11},
    '{6.61437625e-11, 7.819691363e-11, 9.277833625e-11, 1.096972537e-10, 1.290411805e-10},
    '{9.066363934e-11, 1.058520147e-10, 1.258491534e-10, 1.501152478e-10, 1.783376556e-10},
    '{1.401344665e-10, 1.545828407e-10, 1.782972451e-10, 2.126120113e-10, 2.545846714e-10},
    '{2.397777618e-10, 2.535124886e-10, 2.759586859e-10, 3.126855321e-10, 3.705643741e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.11531843e-11, 4.558703337e-11, 5.127794837e-11, 5.798884362e-11, 6.551793066e-11},
    '{8.915385486e-11, 9.85210424e-11, 1.095813608e-10, 1.242727193e-10, 1.427581555e-10},
    '{1.333952584e-10, 1.424436706e-10, 1.57836037e-10, 1.766600488e-10, 2.012207349e-10},
    '{2.225783986e-10, 2.304446294e-10, 2.446126882e-10, 2.695558918e-10, 3.025861629e-10},
    '{4.014381392e-10, 4.083782896e-10, 4.206357848e-10, 4.423521743e-10, 4.804266721e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.445201367e-11, 3.271878184e-11, 4.449479694e-11, 6.126016988e-11, 8.527563333e-11},
    '{4.396578278e-11, 5.323391615e-11, 6.819599571e-11, 9.029379328e-11, 1.217200327e-10},
    '{6.685604598e-11, 7.310074702e-11, 8.695107212e-11, 1.10723621e-10, 1.460168967e-10},
    '{1.180217823e-10, 1.200486585e-10, 1.283812238e-10, 1.482124089e-10, 1.855238842e-10},
    '{2.242853576e-10, 2.242857456e-10, 2.255986899e-10, 2.355202562e-10, 2.625022429e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.907976868e-11, 3.537119589e-11, 4.573505283e-11, 6.122949966e-11, 8.375317716e-11},
    '{6.895106113e-11, 7.530847694e-11, 8.741063234e-11, 1.044088369e-10, 1.317040109e-10},
    '{1.127289128e-10, 1.1659104e-10, 1.259293417e-10, 1.442862141e-10, 1.718460832e-10},
    '{2.051970763e-10, 2.052620646e-10, 2.098960678e-10, 2.229044696e-10, 2.497265508e-10},
    '{3.906744186e-10, 3.90674536e-10, 3.906746255e-10, 3.945945275e-10, 4.115706253e-10}};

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
  localparam real DOMAIN_HI  = 3.54924;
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
    CURVE_IN_V[  1] = 0.0088731;  CURVE_OUT_V[  1] = 3.29999933;
    CURVE_IN_V[  2] = 0.0177462;  CURVE_OUT_V[  2] = 3.29999916;
    CURVE_IN_V[  3] = 0.0266193;  CURVE_OUT_V[  3] = 3.29999895;
    CURVE_IN_V[  4] = 0.0354924;  CURVE_OUT_V[  4] = 3.2999987;
    CURVE_IN_V[  5] = 0.0443655;  CURVE_OUT_V[  5] = 3.29999838;
    CURVE_IN_V[  6] = 0.0532386;  CURVE_OUT_V[  6] = 3.29999798;
    CURVE_IN_V[  7] = 0.0621117;  CURVE_OUT_V[  7] = 3.29999748;
    CURVE_IN_V[  8] = 0.0709848;  CURVE_OUT_V[  8] = 3.29999687;
    CURVE_IN_V[  9] = 0.0798579;  CURVE_OUT_V[  9] = 3.2999961;
    CURVE_IN_V[ 10] = 0.088731;  CURVE_OUT_V[ 10] = 3.29999516;
    CURVE_IN_V[ 11] = 0.0976041;  CURVE_OUT_V[ 11] = 3.29999398;
    CURVE_IN_V[ 12] = 0.1064772;  CURVE_OUT_V[ 12] = 3.29999253;
    CURVE_IN_V[ 13] = 0.1153503;  CURVE_OUT_V[ 13] = 3.29999073;
    CURVE_IN_V[ 14] = 0.1242234;  CURVE_OUT_V[ 14] = 3.2999885;
    CURVE_IN_V[ 15] = 0.1330965;  CURVE_OUT_V[ 15] = 3.29998575;
    CURVE_IN_V[ 16] = 0.1419696;  CURVE_OUT_V[ 16] = 3.29998237;
    CURVE_IN_V[ 17] = 0.1508427;  CURVE_OUT_V[ 17] = 3.29997819;
    CURVE_IN_V[ 18] = 0.1597158;  CURVE_OUT_V[ 18] = 3.29997306;
    CURVE_IN_V[ 19] = 0.1685889;  CURVE_OUT_V[ 19] = 3.29996676;
    CURVE_IN_V[ 20] = 0.177462;  CURVE_OUT_V[ 20] = 3.29995904;
    CURVE_IN_V[ 21] = 0.1863351;  CURVE_OUT_V[ 21] = 3.29994959;
    CURVE_IN_V[ 22] = 0.1952082;  CURVE_OUT_V[ 22] = 3.29993804;
    CURVE_IN_V[ 23] = 0.2040813;  CURVE_OUT_V[ 23] = 3.29992395;
    CURVE_IN_V[ 24] = 0.2129544;  CURVE_OUT_V[ 24] = 3.29990679;
    CURVE_IN_V[ 25] = 0.2218275;  CURVE_OUT_V[ 25] = 3.29988595;
    CURVE_IN_V[ 26] = 0.2307006;  CURVE_OUT_V[ 26] = 3.29986067;
    CURVE_IN_V[ 27] = 0.2395737;  CURVE_OUT_V[ 27] = 3.29983008;
    CURVE_IN_V[ 28] = 0.2484468;  CURVE_OUT_V[ 28] = 3.29979314;
    CURVE_IN_V[ 29] = 0.2573199;  CURVE_OUT_V[ 29] = 3.29974862;
    CURVE_IN_V[ 30] = 0.266193;  CURVE_OUT_V[ 30] = 3.29969508;
    CURVE_IN_V[ 31] = 0.2750661;  CURVE_OUT_V[ 31] = 3.29963087;
    CURVE_IN_V[ 32] = 0.2839392;  CURVE_OUT_V[ 32] = 3.29955404;
    CURVE_IN_V[ 33] = 0.2928123;  CURVE_OUT_V[ 33] = 3.29946237;
    CURVE_IN_V[ 34] = 0.3016854;  CURVE_OUT_V[ 34] = 3.29935332;
    CURVE_IN_V[ 35] = 0.3105585;  CURVE_OUT_V[ 35] = 3.299224;
    CURVE_IN_V[ 36] = 0.3194316;  CURVE_OUT_V[ 36] = 3.29907122;
    CURVE_IN_V[ 37] = 0.3283047;  CURVE_OUT_V[ 37] = 3.29889142;
    CURVE_IN_V[ 38] = 0.3371778;  CURVE_OUT_V[ 38] = 3.29868078;
    CURVE_IN_V[ 39] = 0.3460509;  CURVE_OUT_V[ 39] = 3.29843516;
    CURVE_IN_V[ 40] = 0.354924;  CURVE_OUT_V[ 40] = 3.29815027;
    CURVE_IN_V[ 41] = 0.3637971;  CURVE_OUT_V[ 41] = 3.29782168;
    CURVE_IN_V[ 42] = 0.3726702;  CURVE_OUT_V[ 42] = 3.29744494;
    CURVE_IN_V[ 43] = 0.3815433;  CURVE_OUT_V[ 43] = 3.2970157;
    CURVE_IN_V[ 44] = 0.3904164;  CURVE_OUT_V[ 44] = 3.29652982;
    CURVE_IN_V[ 45] = 0.3992895;  CURVE_OUT_V[ 45] = 3.29598352;
    CURVE_IN_V[ 46] = 0.4081626;  CURVE_OUT_V[ 46] = 3.29537343;
    CURVE_IN_V[ 47] = 0.4170357;  CURVE_OUT_V[ 47] = 3.29469673;
    CURVE_IN_V[ 48] = 0.4259088;  CURVE_OUT_V[ 48] = 3.29395121;
    CURVE_IN_V[ 49] = 0.4347819;  CURVE_OUT_V[ 49] = 3.29313533;
    CURVE_IN_V[ 50] = 0.443655;  CURVE_OUT_V[ 50] = 3.2922482;
    CURVE_IN_V[ 51] = 0.4525281;  CURVE_OUT_V[ 51] = 3.29128958;
    CURVE_IN_V[ 52] = 0.4614012;  CURVE_OUT_V[ 52] = 3.29025987;
    CURVE_IN_V[ 53] = 0.4702743;  CURVE_OUT_V[ 53] = 3.28916003;
    CURVE_IN_V[ 54] = 0.4791474;  CURVE_OUT_V[ 54] = 3.28799151;
    CURVE_IN_V[ 55] = 0.4880205;  CURVE_OUT_V[ 55] = 3.28675614;
    CURVE_IN_V[ 56] = 0.4968936;  CURVE_OUT_V[ 56] = 3.28545612;
    CURVE_IN_V[ 57] = 0.5057667;  CURVE_OUT_V[ 57] = 3.28409384;
    CURVE_IN_V[ 58] = 0.5146398;  CURVE_OUT_V[ 58] = 3.28267186;
    CURVE_IN_V[ 59] = 0.5235129;  CURVE_OUT_V[ 59] = 3.2811928;
    CURVE_IN_V[ 60] = 0.532386;  CURVE_OUT_V[ 60] = 3.27965931;
    CURVE_IN_V[ 61] = 0.5412591;  CURVE_OUT_V[ 61] = 3.27807397;
    CURVE_IN_V[ 62] = 0.5501322;  CURVE_OUT_V[ 62] = 3.27643928;
    CURVE_IN_V[ 63] = 0.5590053;  CURVE_OUT_V[ 63] = 3.27475763;
    CURVE_IN_V[ 64] = 0.5678784;  CURVE_OUT_V[ 64] = 3.27303121;
    CURVE_IN_V[ 65] = 0.5767515;  CURVE_OUT_V[ 65] = 3.27126211;
    CURVE_IN_V[ 66] = 0.5856246;  CURVE_OUT_V[ 66] = 3.26945217;
    CURVE_IN_V[ 67] = 0.5944977;  CURVE_OUT_V[ 67] = 3.26760311;
    CURVE_IN_V[ 68] = 0.6033708;  CURVE_OUT_V[ 68] = 3.26571642;
    CURVE_IN_V[ 69] = 0.6122439;  CURVE_OUT_V[ 69] = 3.26379344;
    CURVE_IN_V[ 70] = 0.621117;  CURVE_OUT_V[ 70] = 3.26183534;
    CURVE_IN_V[ 71] = 0.6299901;  CURVE_OUT_V[ 71] = 3.25984312;
    CURVE_IN_V[ 72] = 0.6388632;  CURVE_OUT_V[ 72] = 3.25781763;
    CURVE_IN_V[ 73] = 0.6477363;  CURVE_OUT_V[ 73] = 3.25575958;
    CURVE_IN_V[ 74] = 0.6566094;  CURVE_OUT_V[ 74] = 3.25366956;
    CURVE_IN_V[ 75] = 0.6654825;  CURVE_OUT_V[ 75] = 3.25154805;
    CURVE_IN_V[ 76] = 0.6743556;  CURVE_OUT_V[ 76] = 3.2493954;
    CURVE_IN_V[ 77] = 0.6832287;  CURVE_OUT_V[ 77] = 3.24721188;
    CURVE_IN_V[ 78] = 0.6921018;  CURVE_OUT_V[ 78] = 3.24499768;
    CURVE_IN_V[ 79] = 0.7009749;  CURVE_OUT_V[ 79] = 3.2427529;
    CURVE_IN_V[ 80] = 0.709848;  CURVE_OUT_V[ 80] = 3.24047757;
    CURVE_IN_V[ 81] = 0.7187211;  CURVE_OUT_V[ 81] = 3.23817167;
    CURVE_IN_V[ 82] = 0.7275942;  CURVE_OUT_V[ 82] = 3.23583511;
    CURVE_IN_V[ 83] = 0.7364673;  CURVE_OUT_V[ 83] = 3.23346776;
    CURVE_IN_V[ 84] = 0.7453404;  CURVE_OUT_V[ 84] = 3.23106944;
    CURVE_IN_V[ 85] = 0.7542135;  CURVE_OUT_V[ 85] = 3.22863994;
    CURVE_IN_V[ 86] = 0.7630866;  CURVE_OUT_V[ 86] = 3.226179;
    CURVE_IN_V[ 87] = 0.7719597;  CURVE_OUT_V[ 87] = 3.22368633;
    CURVE_IN_V[ 88] = 0.7808328;  CURVE_OUT_V[ 88] = 3.22116162;
    CURVE_IN_V[ 89] = 0.7897059;  CURVE_OUT_V[ 89] = 3.2186045;
    CURVE_IN_V[ 90] = 0.798579;  CURVE_OUT_V[ 90] = 3.21601462;
    CURVE_IN_V[ 91] = 0.8074521;  CURVE_OUT_V[ 91] = 3.21339157;
    CURVE_IN_V[ 92] = 0.8163252;  CURVE_OUT_V[ 92] = 3.21073492;
    CURVE_IN_V[ 93] = 0.8251983;  CURVE_OUT_V[ 93] = 3.20804423;
    CURVE_IN_V[ 94] = 0.8340714;  CURVE_OUT_V[ 94] = 3.20531904;
    CURVE_IN_V[ 95] = 0.8429445;  CURVE_OUT_V[ 95] = 3.20255884;
    CURVE_IN_V[ 96] = 0.8518176;  CURVE_OUT_V[ 96] = 3.19976313;
    CURVE_IN_V[ 97] = 0.8606907;  CURVE_OUT_V[ 97] = 3.19693138;
    CURVE_IN_V[ 98] = 0.8695638;  CURVE_OUT_V[ 98] = 3.19406301;
    CURVE_IN_V[ 99] = 0.8784369;  CURVE_OUT_V[ 99] = 3.19115747;
    CURVE_IN_V[100] = 0.88731;  CURVE_OUT_V[100] = 3.18821413;
    CURVE_IN_V[101] = 0.8961831;  CURVE_OUT_V[101] = 3.18523239;
    CURVE_IN_V[102] = 0.9050562;  CURVE_OUT_V[102] = 3.18221158;
    CURVE_IN_V[103] = 0.9139293;  CURVE_OUT_V[103] = 3.17915104;
    CURVE_IN_V[104] = 0.9228024;  CURVE_OUT_V[104] = 3.17605006;
    CURVE_IN_V[105] = 0.9316755;  CURVE_OUT_V[105] = 3.17290791;
    CURVE_IN_V[106] = 0.9405486;  CURVE_OUT_V[106] = 3.16972384;
    CURVE_IN_V[107] = 0.9494217;  CURVE_OUT_V[107] = 3.16649707;
    CURVE_IN_V[108] = 0.9582948;  CURVE_OUT_V[108] = 3.16322678;
    CURVE_IN_V[109] = 0.9671679;  CURVE_OUT_V[109] = 3.15991212;
    CURVE_IN_V[110] = 0.976041;  CURVE_OUT_V[110] = 3.15655221;
    CURVE_IN_V[111] = 0.9849141;  CURVE_OUT_V[111] = 3.15314614;
    CURVE_IN_V[112] = 0.9937872;  CURVE_OUT_V[112] = 3.14969295;
    CURVE_IN_V[113] = 1.0026603;  CURVE_OUT_V[113] = 3.14619165;
    CURVE_IN_V[114] = 1.0115334;  CURVE_OUT_V[114] = 3.14264122;
    CURVE_IN_V[115] = 1.0204065;  CURVE_OUT_V[115] = 3.13904058;
    CURVE_IN_V[116] = 1.0292796;  CURVE_OUT_V[116] = 3.1353886;
    CURVE_IN_V[117] = 1.0381527;  CURVE_OUT_V[117] = 3.13168413;
    CURVE_IN_V[118] = 1.0470258;  CURVE_OUT_V[118] = 3.12792596;
    CURVE_IN_V[119] = 1.0558989;  CURVE_OUT_V[119] = 3.1241128;
    CURVE_IN_V[120] = 1.064772;  CURVE_OUT_V[120] = 3.12024335;
    CURVE_IN_V[121] = 1.0736451;  CURVE_OUT_V[121] = 3.11631623;
    CURVE_IN_V[122] = 1.0825182;  CURVE_OUT_V[122] = 3.11232999;
    CURVE_IN_V[123] = 1.0913913;  CURVE_OUT_V[123] = 3.10828313;
    CURVE_IN_V[124] = 1.1002644;  CURVE_OUT_V[124] = 3.10417409;
    CURVE_IN_V[125] = 1.1091375;  CURVE_OUT_V[125] = 3.10000121;
    CURVE_IN_V[126] = 1.1180106;  CURVE_OUT_V[126] = 3.09576277;
    CURVE_IN_V[127] = 1.1268837;  CURVE_OUT_V[127] = 3.09145699;
    CURVE_IN_V[128] = 1.1357568;  CURVE_OUT_V[128] = 3.08708197;
    CURVE_IN_V[129] = 1.1446299;  CURVE_OUT_V[129] = 3.08263574;
    CURVE_IN_V[130] = 1.153503;  CURVE_OUT_V[130] = 3.07811622;
    CURVE_IN_V[131] = 1.1623761;  CURVE_OUT_V[131] = 3.07352125;
    CURVE_IN_V[132] = 1.1712492;  CURVE_OUT_V[132] = 3.06884854;
    CURVE_IN_V[133] = 1.1801223;  CURVE_OUT_V[133] = 3.0640957;
    CURVE_IN_V[134] = 1.1889954;  CURVE_OUT_V[134] = 3.0592602;
    CURVE_IN_V[135] = 1.1978685;  CURVE_OUT_V[135] = 3.05433939;
    CURVE_IN_V[136] = 1.2067416;  CURVE_OUT_V[136] = 3.04933048;
    CURVE_IN_V[137] = 1.2156147;  CURVE_OUT_V[137] = 3.04423052;
    CURVE_IN_V[138] = 1.2244878;  CURVE_OUT_V[138] = 3.0390364;
    CURVE_IN_V[139] = 1.2333609;  CURVE_OUT_V[139] = 3.03374486;
    CURVE_IN_V[140] = 1.242234;  CURVE_OUT_V[140] = 3.02835241;
    CURVE_IN_V[141] = 1.2511071;  CURVE_OUT_V[141] = 3.0228554;
    CURVE_IN_V[142] = 1.2599802;  CURVE_OUT_V[142] = 3.01724993;
    CURVE_IN_V[143] = 1.2688533;  CURVE_OUT_V[143] = 3.0115319;
    CURVE_IN_V[144] = 1.2777264;  CURVE_OUT_V[144] = 3.00569692;
    CURVE_IN_V[145] = 1.2865995;  CURVE_OUT_V[145] = 2.99974036;
    CURVE_IN_V[146] = 1.2954726;  CURVE_OUT_V[146] = 2.99365727;
    CURVE_IN_V[147] = 1.3043457;  CURVE_OUT_V[147] = 2.98744238;
    CURVE_IN_V[148] = 1.3132188;  CURVE_OUT_V[148] = 2.98109007;
    CURVE_IN_V[149] = 1.3220919;  CURVE_OUT_V[149] = 2.97459434;
    CURVE_IN_V[150] = 1.330965;  CURVE_OUT_V[150] = 2.96794876;
    CURVE_IN_V[151] = 1.3398381;  CURVE_OUT_V[151] = 2.96114642;
    CURVE_IN_V[152] = 1.3487112;  CURVE_OUT_V[152] = 2.95417994;
    CURVE_IN_V[153] = 1.3575843;  CURVE_OUT_V[153] = 2.94704133;
    CURVE_IN_V[154] = 1.3664574;  CURVE_OUT_V[154] = 2.93972202;
    CURVE_IN_V[155] = 1.3753305;  CURVE_OUT_V[155] = 2.93221272;
    CURVE_IN_V[156] = 1.3842036;  CURVE_OUT_V[156] = 2.92450338;
    CURVE_IN_V[157] = 1.3930767;  CURVE_OUT_V[157] = 2.9165831;
    CURVE_IN_V[158] = 1.4019498;  CURVE_OUT_V[158] = 2.90844;
    CURVE_IN_V[159] = 1.4108229;  CURVE_OUT_V[159] = 2.90006113;
    CURVE_IN_V[160] = 1.419696;  CURVE_OUT_V[160] = 2.89143233;
    CURVE_IN_V[161] = 1.4285691;  CURVE_OUT_V[161] = 2.88253803;
    CURVE_IN_V[162] = 1.4374422;  CURVE_OUT_V[162] = 2.87336112;
    CURVE_IN_V[163] = 1.4463153;  CURVE_OUT_V[163] = 2.86388264;
    CURVE_IN_V[164] = 1.4551884;  CURVE_OUT_V[164] = 2.8540816;
    CURVE_IN_V[165] = 1.4640615;  CURVE_OUT_V[165] = 2.84393458;
    CURVE_IN_V[166] = 1.4729346;  CURVE_OUT_V[166] = 2.83341538;
    CURVE_IN_V[167] = 1.4818077;  CURVE_OUT_V[167] = 2.82249453;
    CURVE_IN_V[168] = 1.4906808;  CURVE_OUT_V[168] = 2.8111387;
    CURVE_IN_V[169] = 1.4995539;  CURVE_OUT_V[169] = 2.79930996;
    CURVE_IN_V[170] = 1.508427;  CURVE_OUT_V[170] = 2.78696488;
    CURVE_IN_V[171] = 1.5173001;  CURVE_OUT_V[171] = 2.77405338;
    CURVE_IN_V[172] = 1.5261732;  CURVE_OUT_V[172] = 2.7605172;
    CURVE_IN_V[173] = 1.5350463;  CURVE_OUT_V[173] = 2.74628803;
    CURVE_IN_V[174] = 1.5439194;  CURVE_OUT_V[174] = 2.73128492;
    CURVE_IN_V[175] = 1.5527925;  CURVE_OUT_V[175] = 2.71541091;
    CURVE_IN_V[176] = 1.5616656;  CURVE_OUT_V[176] = 2.69854838;
    CURVE_IN_V[177] = 1.5705387;  CURVE_OUT_V[177] = 2.68055268;
    CURVE_IN_V[178] = 1.5794118;  CURVE_OUT_V[178] = 2.66124312;
    CURVE_IN_V[179] = 1.5882849;  CURVE_OUT_V[179] = 2.64039019;
    CURVE_IN_V[180] = 1.597158;  CURVE_OUT_V[180] = 2.61769719;
    CURVE_IN_V[181] = 1.6060311;  CURVE_OUT_V[181] = 2.59277411;
    CURVE_IN_V[182] = 1.6149042;  CURVE_OUT_V[182] = 2.56510279;
    CURVE_IN_V[183] = 1.6237773;  CURVE_OUT_V[183] = 2.53399921;
    CURVE_IN_V[184] = 1.6326504;  CURVE_OUT_V[184] = 2.49860532;
    CURVE_IN_V[185] = 1.6415235;  CURVE_OUT_V[185] = 2.45800481;
    CURVE_IN_V[186] = 1.6503966;  CURVE_OUT_V[186] = 2.41157888;
    CURVE_IN_V[187] = 1.6592697;  CURVE_OUT_V[187] = 2.35941318;
    CURVE_IN_V[188] = 1.6681428;  CURVE_OUT_V[188] = 2.30220611;
    CURVE_IN_V[189] = 1.6770159;  CURVE_OUT_V[189] = 2.24078668;
    CURVE_IN_V[190] = 1.685889;  CURVE_OUT_V[190] = 2.17586006;
    CURVE_IN_V[191] = 1.6947621;  CURVE_OUT_V[191] = 2.10801362;
    CURVE_IN_V[192] = 1.7036352;  CURVE_OUT_V[192] = 2.03777249;
    CURVE_IN_V[193] = 1.7125083;  CURVE_OUT_V[193] = 1.96563334;
    CURVE_IN_V[194] = 1.7213814;  CURVE_OUT_V[194] = 1.89207856;
    CURVE_IN_V[195] = 1.7302545;  CURVE_OUT_V[195] = 1.8175812;
    CURVE_IN_V[196] = 1.7391276;  CURVE_OUT_V[196] = 1.7426068;
    CURVE_IN_V[197] = 1.7480007;  CURVE_OUT_V[197] = 1.66761431;
    CURVE_IN_V[198] = 1.7568738;  CURVE_OUT_V[198] = 1.59305686;
    CURVE_IN_V[199] = 1.7657469;  CURVE_OUT_V[199] = 1.51938189;
    CURVE_IN_V[200] = 1.77462;  CURVE_OUT_V[200] = 1.44703006;
    CURVE_IN_V[201] = 1.7834931;  CURVE_OUT_V[201] = 1.37643222;
    CURVE_IN_V[202] = 1.7923662;  CURVE_OUT_V[202] = 1.30800367;
    CURVE_IN_V[203] = 1.8012393;  CURVE_OUT_V[203] = 1.24213548;
    CURVE_IN_V[204] = 1.8101124;  CURVE_OUT_V[204] = 1.17918296;
    CURVE_IN_V[205] = 1.8189855;  CURVE_OUT_V[205] = 1.11945223;
    CURVE_IN_V[206] = 1.8278586;  CURVE_OUT_V[206] = 1.06318667;
    CURVE_IN_V[207] = 1.8367317;  CURVE_OUT_V[207] = 1.01055567;
    CURVE_IN_V[208] = 1.8456048;  CURVE_OUT_V[208] = 0.96164852;
    CURVE_IN_V[209] = 1.8544779;  CURVE_OUT_V[209] = 0.916475451;
    CURVE_IN_V[210] = 1.863351;  CURVE_OUT_V[210] = 0.874973974;
    CURVE_IN_V[211] = 1.8722241;  CURVE_OUT_V[211] = 0.837012536;
    CURVE_IN_V[212] = 1.8810972;  CURVE_OUT_V[212] = 0.802383185;
    CURVE_IN_V[213] = 1.8899703;  CURVE_OUT_V[213] = 0.770794941;
    CURVE_IN_V[214] = 1.8988434;  CURVE_OUT_V[214] = 0.741895456;
    CURVE_IN_V[215] = 1.9077165;  CURVE_OUT_V[215] = 0.715319601;
    CURVE_IN_V[216] = 1.9165896;  CURVE_OUT_V[216] = 0.690732541;
    CURVE_IN_V[217] = 1.9254627;  CURVE_OUT_V[217] = 0.667848924;
    CURVE_IN_V[218] = 1.9343358;  CURVE_OUT_V[218] = 0.646433664;
    CURVE_IN_V[219] = 1.9432089;  CURVE_OUT_V[219] = 0.626295025;
    CURVE_IN_V[220] = 1.952082;  CURVE_OUT_V[220] = 0.607276312;
    CURVE_IN_V[221] = 1.9609551;  CURVE_OUT_V[221] = 0.589248519;
    CURVE_IN_V[222] = 1.9698282;  CURVE_OUT_V[222] = 0.572104442;
    CURVE_IN_V[223] = 1.9787013;  CURVE_OUT_V[223] = 0.555754121;
    CURVE_IN_V[224] = 1.9875744;  CURVE_OUT_V[224] = 0.540121353;
    CURVE_IN_V[225] = 1.9964475;  CURVE_OUT_V[225] = 0.525141016;
    CURVE_IN_V[226] = 2.0053206;  CURVE_OUT_V[226] = 0.510757003;
    CURVE_IN_V[227] = 2.0141937;  CURVE_OUT_V[227] = 0.49692061;
    CURVE_IN_V[228] = 2.0230668;  CURVE_OUT_V[228] = 0.48358927;
    CURVE_IN_V[229] = 2.0319399;  CURVE_OUT_V[229] = 0.470725549;
    CURVE_IN_V[230] = 2.040813;  CURVE_OUT_V[230] = 0.458296334;
    CURVE_IN_V[231] = 2.0496861;  CURVE_OUT_V[231] = 0.446272185;
    CURVE_IN_V[232] = 2.0585592;  CURVE_OUT_V[232] = 0.434626799;
    CURVE_IN_V[233] = 2.0674323;  CURVE_OUT_V[233] = 0.423336575;
    CURVE_IN_V[234] = 2.0763054;  CURVE_OUT_V[234] = 0.412380245;
    CURVE_IN_V[235] = 2.0851785;  CURVE_OUT_V[235] = 0.401738577;
    CURVE_IN_V[236] = 2.0940516;  CURVE_OUT_V[236] = 0.391394114;
    CURVE_IN_V[237] = 2.1029247;  CURVE_OUT_V[237] = 0.381330965;
    CURVE_IN_V[238] = 2.1117978;  CURVE_OUT_V[238] = 0.371534615;
    CURVE_IN_V[239] = 2.1206709;  CURVE_OUT_V[239] = 0.361991773;
    CURVE_IN_V[240] = 2.129544;  CURVE_OUT_V[240] = 0.352690236;
    CURVE_IN_V[241] = 2.1384171;  CURVE_OUT_V[241] = 0.343618772;
    CURVE_IN_V[242] = 2.1472902;  CURVE_OUT_V[242] = 0.334767021;
    CURVE_IN_V[243] = 2.1561633;  CURVE_OUT_V[243] = 0.326125403;
    CURVE_IN_V[244] = 2.1650364;  CURVE_OUT_V[244] = 0.317685047;
    CURVE_IN_V[245] = 2.1739095;  CURVE_OUT_V[245] = 0.30943772;
    CURVE_IN_V[246] = 2.1827826;  CURVE_OUT_V[246] = 0.301375768;
    CURVE_IN_V[247] = 2.1916557;  CURVE_OUT_V[247] = 0.293492064;
    CURVE_IN_V[248] = 2.2005288;  CURVE_OUT_V[248] = 0.28577996;
    CURVE_IN_V[249] = 2.2094019;  CURVE_OUT_V[249] = 0.278233248;
    CURVE_IN_V[250] = 2.218275;  CURVE_OUT_V[250] = 0.270846124;
    CURVE_IN_V[251] = 2.2271481;  CURVE_OUT_V[251] = 0.263613149;
    CURVE_IN_V[252] = 2.2360212;  CURVE_OUT_V[252] = 0.256529227;
    CURVE_IN_V[253] = 2.2448943;  CURVE_OUT_V[253] = 0.249589574;
    CURVE_IN_V[254] = 2.2537674;  CURVE_OUT_V[254] = 0.242789695;
    CURVE_IN_V[255] = 2.2626405;  CURVE_OUT_V[255] = 0.236125364;
    CURVE_IN_V[256] = 2.2715136;  CURVE_OUT_V[256] = 0.229592604;
    CURVE_IN_V[257] = 2.2803867;  CURVE_OUT_V[257] = 0.22318767;
    CURVE_IN_V[258] = 2.2892598;  CURVE_OUT_V[258] = 0.216907036;
    CURVE_IN_V[259] = 2.2981329;  CURVE_OUT_V[259] = 0.210747378;
    CURVE_IN_V[260] = 2.307006;  CURVE_OUT_V[260] = 0.20470557;
    CURVE_IN_V[261] = 2.3158791;  CURVE_OUT_V[261] = 0.198778673;
    CURVE_IN_V[262] = 2.3247522;  CURVE_OUT_V[262] = 0.192963935;
    CURVE_IN_V[263] = 2.3336253;  CURVE_OUT_V[263] = 0.187258796;
    CURVE_IN_V[264] = 2.3424984;  CURVE_OUT_V[264] = 0.181660911;
    CURVE_IN_V[265] = 2.3513715;  CURVE_OUT_V[265] = 0.176168198;
    CURVE_IN_V[266] = 2.3602446;  CURVE_OUT_V[266] = 0.170778937;
    CURVE_IN_V[267] = 2.3691177;  CURVE_OUT_V[267] = 0.165491953;
    CURVE_IN_V[268] = 2.3779908;  CURVE_OUT_V[268] = 0.160306797;
    CURVE_IN_V[269] = 2.3868639;  CURVE_OUT_V[269] = 0.155223431;
    CURVE_IN_V[270] = 2.395737;  CURVE_OUT_V[270] = 0.150240709;
    CURVE_IN_V[271] = 2.4046101;  CURVE_OUT_V[271] = 0.145355309;
    CURVE_IN_V[272] = 2.4134832;  CURVE_OUT_V[272] = 0.140563136;
    CURVE_IN_V[273] = 2.4223563;  CURVE_OUT_V[273] = 0.135860795;
    CURVE_IN_V[274] = 2.4312294;  CURVE_OUT_V[274] = 0.131245748;
    CURVE_IN_V[275] = 2.4401025;  CURVE_OUT_V[275] = 0.126716027;
    CURVE_IN_V[276] = 2.4489756;  CURVE_OUT_V[276] = 0.122270006;
    CURVE_IN_V[277] = 2.4578487;  CURVE_OUT_V[277] = 0.117906273;
    CURVE_IN_V[278] = 2.4667218;  CURVE_OUT_V[278] = 0.113623571;
    CURVE_IN_V[279] = 2.4755949;  CURVE_OUT_V[279] = 0.109420759;
    CURVE_IN_V[280] = 2.484468;  CURVE_OUT_V[280] = 0.105296798;
    CURVE_IN_V[281] = 2.4933411;  CURVE_OUT_V[281] = 0.101250736;
    CURVE_IN_V[282] = 2.5022142;  CURVE_OUT_V[282] = 0.09728171;
    CURVE_IN_V[283] = 2.5110873;  CURVE_OUT_V[283] = 0.0933889368;
    CURVE_IN_V[284] = 2.5199604;  CURVE_OUT_V[284] = 0.0895717174;
    CURVE_IN_V[285] = 2.5288335;  CURVE_OUT_V[285] = 0.085829436;
    CURVE_IN_V[286] = 2.5377066;  CURVE_OUT_V[286] = 0.0821615628;
    CURVE_IN_V[287] = 2.5465797;  CURVE_OUT_V[287] = 0.0785676565;
    CURVE_IN_V[288] = 2.5554528;  CURVE_OUT_V[288] = 0.0750473684;
    CURVE_IN_V[289] = 2.5643259;  CURVE_OUT_V[289] = 0.0716004471;
    CURVE_IN_V[290] = 2.573199;  CURVE_OUT_V[290] = 0.0682267432;
    CURVE_IN_V[291] = 2.5820721;  CURVE_OUT_V[291] = 0.0649262156;
    CURVE_IN_V[292] = 2.5909452;  CURVE_OUT_V[292] = 0.0616989371;
    CURVE_IN_V[293] = 2.5998183;  CURVE_OUT_V[293] = 0.0585451013;
    CURVE_IN_V[294] = 2.6086914;  CURVE_OUT_V[294] = 0.0554650289;
    CURVE_IN_V[295] = 2.6175645;  CURVE_OUT_V[295] = 0.0524591746;
    CURVE_IN_V[296] = 2.6264376;  CURVE_OUT_V[296] = 0.0495281329;
    CURVE_IN_V[297] = 2.6353107;  CURVE_OUT_V[297] = 0.0466726439;
    CURVE_IN_V[298] = 2.6441838;  CURVE_OUT_V[298] = 0.0438935975;
    CURVE_IN_V[299] = 2.6530569;  CURVE_OUT_V[299] = 0.0411920362;
    CURVE_IN_V[300] = 2.66193;  CURVE_OUT_V[300] = 0.0385691552;
    CURVE_IN_V[301] = 2.6708031;  CURVE_OUT_V[301] = 0.0360263002;
    CURVE_IN_V[302] = 2.6796762;  CURVE_OUT_V[302] = 0.0335649611;
    CURVE_IN_V[303] = 2.6885493;  CURVE_OUT_V[303] = 0.0311867605;
    CURVE_IN_V[304] = 2.6974224;  CURVE_OUT_V[304] = 0.0288934377;
    CURVE_IN_V[305] = 2.7062955;  CURVE_OUT_V[305] = 0.0266868255;
    CURVE_IN_V[306] = 2.7151686;  CURVE_OUT_V[306] = 0.0245688195;
    CURVE_IN_V[307] = 2.7240417;  CURVE_OUT_V[307] = 0.0225413397;
    CURVE_IN_V[308] = 2.7329148;  CURVE_OUT_V[308] = 0.0206062831;
    CURVE_IN_V[309] = 2.7417879;  CURVE_OUT_V[309] = 0.0187654676;
    CURVE_IN_V[310] = 2.750661;  CURVE_OUT_V[310] = 0.0170205671;
    CURVE_IN_V[311] = 2.7595341;  CURVE_OUT_V[311] = 0.0153730391;
    CURVE_IN_V[312] = 2.7684072;  CURVE_OUT_V[312] = 0.0138240462;
    CURVE_IN_V[313] = 2.7772803;  CURVE_OUT_V[313] = 0.0123743739;
    CURVE_IN_V[314] = 2.7861534;  CURVE_OUT_V[314] = 0.011024348;
    CURVE_IN_V[315] = 2.7950265;  CURVE_OUT_V[315] = 0.00977375683;
    CURVE_IN_V[316] = 2.8038996;  CURVE_OUT_V[316] = 0.00862178093;
    CURVE_IN_V[317] = 2.8127727;  CURVE_OUT_V[317] = 0.00756693778;
    CURVE_IN_V[318] = 2.8216458;  CURVE_OUT_V[318] = 0.00660704528;
    CURVE_IN_V[319] = 2.8305189;  CURVE_OUT_V[319] = 0.00573920905;
    CURVE_IN_V[320] = 2.839392;  CURVE_OUT_V[320] = 0.00495983725;
    CURVE_IN_V[321] = 2.8482651;  CURVE_OUT_V[321] = 0.00426468444;
    CURVE_IN_V[322] = 2.8571382;  CURVE_OUT_V[322] = 0.00364892441;
    CURVE_IN_V[323] = 2.8660113;  CURVE_OUT_V[323] = 0.0031072493;
    CURVE_IN_V[324] = 2.8748844;  CURVE_OUT_V[324] = 0.00263398976;
    CURVE_IN_V[325] = 2.8837575;  CURVE_OUT_V[325] = 0.00222324942;
    CURVE_IN_V[326] = 2.8926306;  CURVE_OUT_V[326] = 0.00186904496;
    CURVE_IN_V[327] = 2.9015037;  CURVE_OUT_V[327] = 0.00156544307;
    CURVE_IN_V[328] = 2.9103768;  CURVE_OUT_V[328] = 0.0013066859;
    CURVE_IN_V[329] = 2.9192499;  CURVE_OUT_V[329] = 0.0010872979;
    CURVE_IN_V[330] = 2.928123;  CURVE_OUT_V[330] = 0.00090216947;
    CURVE_IN_V[331] = 2.9369961;  CURVE_OUT_V[331] = 0.000746614941;
    CURVE_IN_V[332] = 2.9458692;  CURVE_OUT_V[332] = 0.000616405237;
    CURVE_IN_V[333] = 2.9547423;  CURVE_OUT_V[333] = 0.00050777752;
    CURVE_IN_V[334] = 2.9636154;  CURVE_OUT_V[334] = 0.000417425692;
    CURVE_IN_V[335] = 2.9724885;  CURVE_OUT_V[335] = 0.000342476408;
    CURVE_IN_V[336] = 2.9813616;  CURVE_OUT_V[336] = 0.00028045534;
    CURVE_IN_V[337] = 2.9902347;  CURVE_OUT_V[337] = 0.000229247988;
    CURVE_IN_V[338] = 2.9991078;  CURVE_OUT_V[338] = 0.00018705858;
    CURVE_IN_V[339] = 3.0079809;  CURVE_OUT_V[339] = 0.000152369667;
    CURVE_IN_V[340] = 3.016854;  CURVE_OUT_V[340] = 0.000123904165;
    CURVE_IN_V[341] = 3.0257271;  CURVE_OUT_V[341] = 0.000100590834;
    CURVE_IN_V[342] = 3.0346002;  CURVE_OUT_V[342] = 8.15336042e-05;
    CURVE_IN_V[343] = 3.0434733;  CURVE_OUT_V[343] = 6.59847883e-05;
    CURVE_IN_V[344] = 3.0523464;  CURVE_OUT_V[344] = 5.33219436e-05;
    CURVE_IN_V[345] = 3.0612195;  CURVE_OUT_V[345] = 4.30280538e-05;
    CURVE_IN_V[346] = 3.0700926;  CURVE_OUT_V[346] = 3.4674637e-05;
    CURVE_IN_V[347] = 3.0789657;  CURVE_OUT_V[347] = 2.79073953e-05;
    CURVE_IN_V[348] = 3.0878388;  CURVE_OUT_V[348] = 2.24340538e-05;
    CURVE_IN_V[349] = 3.0967119;  CURVE_OUT_V[349] = 1.80140721e-05;
    CURVE_IN_V[350] = 3.105585;  CURVE_OUT_V[350] = 1.44499573e-05;
    CURVE_IN_V[351] = 3.1144581;  CURVE_OUT_V[351] = 1.15799426e-05;
    CURVE_IN_V[352] = 3.1233312;  CURVE_OUT_V[352] = 9.27183246e-06;
    CURVE_IN_V[353] = 3.1322043;  CURVE_OUT_V[353] = 7.41784036e-06;
    CURVE_IN_V[354] = 3.1410774;  CURVE_OUT_V[354] = 5.93027309e-06;
    CURVE_IN_V[355] = 3.1499505;  CURVE_OUT_V[355] = 4.73793274e-06;
    CURVE_IN_V[356] = 3.1588236;  CURVE_OUT_V[356] = 3.78312725e-06;
    CURVE_IN_V[357] = 3.1676967;  CURVE_OUT_V[357] = 3.01919457e-06;
    CURVE_IN_V[358] = 3.1765698;  CURVE_OUT_V[358] = 2.40845871e-06;
    CURVE_IN_V[359] = 3.1854429;  CURVE_OUT_V[359] = 1.92054779e-06;
    CURVE_IN_V[360] = 3.194316;  CURVE_OUT_V[360] = 1.53101405e-06;
    CURVE_IN_V[361] = 3.2031891;  CURVE_OUT_V[361] = 1.22020507e-06;
    CURVE_IN_V[362] = 3.2120622;  CURVE_OUT_V[362] = 9.72342724e-07;
    CURVE_IN_V[363] = 3.2209353;  CURVE_OUT_V[363] = 7.74773814e-07;
    CURVE_IN_V[364] = 3.2298084;  CURVE_OUT_V[364] = 6.17361596e-07;
    CURVE_IN_V[365] = 3.2386815;  CURVE_OUT_V[365] = 4.91992939e-07;
    CURVE_IN_V[366] = 3.2475546;  CURVE_OUT_V[366] = 3.92179854e-07;
    CURVE_IN_V[367] = 3.2564277;  CURVE_OUT_V[367] = 3.12737944e-07;
    CURVE_IN_V[368] = 3.2653008;  CURVE_OUT_V[368] = 2.49527355e-07;
    CURVE_IN_V[369] = 3.2741739;  CURVE_OUT_V[369] = 1.99244382e-07;
    CURVE_IN_V[370] = 3.283047;  CURVE_OUT_V[370] = 1.59254072e-07;
    CURVE_IN_V[371] = 3.2919201;  CURVE_OUT_V[371] = 1.27455911e-07;
    CURVE_IN_V[372] = 3.3007932;  CURVE_OUT_V[372] = 1.02176183e-07;
    CURVE_IN_V[373] = 3.3096663;  CURVE_OUT_V[373] = 8.20817954e-08;
    CURVE_IN_V[374] = 3.3185394;  CURVE_OUT_V[374] = 6.61113393e-08;
    CURVE_IN_V[375] = 3.3274125;  CURVE_OUT_V[375] = 5.34200001e-08;
    CURVE_IN_V[376] = 3.3362856;  CURVE_OUT_V[376] = 4.33355519e-08;
    CURVE_IN_V[377] = 3.3451587;  CURVE_OUT_V[377] = 3.53232392e-08;
    CURVE_IN_V[378] = 3.3540318;  CURVE_OUT_V[378] = 2.89577626e-08;
    CURVE_IN_V[379] = 3.3629049;  CURVE_OUT_V[379] = 2.39009459e-08;
    CURVE_IN_V[380] = 3.371778;  CURVE_OUT_V[380] = 1.98839375e-08;
    CURVE_IN_V[381] = 3.3806511;  CURVE_OUT_V[381] = 1.66930351e-08;
    CURVE_IN_V[382] = 3.3895242;  CURVE_OUT_V[382] = 1.41583971e-08;
    CURVE_IN_V[383] = 3.3983973;  CURVE_OUT_V[383] = 1.21450597e-08;
    CURVE_IN_V[384] = 3.4072704;  CURVE_OUT_V[384] = 1.05457853e-08;
    CURVE_IN_V[385] = 3.4161435;  CURVE_OUT_V[385] = 9.27537632e-09;
    CURVE_IN_V[386] = 3.4250166;  CURVE_OUT_V[386] = 8.26615176e-09;
    CURVE_IN_V[387] = 3.4338897;  CURVE_OUT_V[387] = 7.46434953e-09;
    CURVE_IN_V[388] = 3.4427628;  CURVE_OUT_V[388] = 6.82726766e-09;
    CURVE_IN_V[389] = 3.4516359;  CURVE_OUT_V[389] = 6.32099062e-09;
    CURVE_IN_V[390] = 3.460509;  CURVE_OUT_V[390] = 5.91858314e-09;
    CURVE_IN_V[391] = 3.4693821;  CURVE_OUT_V[391] = 5.59865549e-09;
    CURVE_IN_V[392] = 3.4782552;  CURVE_OUT_V[392] = 5.3442204e-09;
    CURVE_IN_V[393] = 3.4871283;  CURVE_OUT_V[393] = 5.14178982e-09;
    CURVE_IN_V[394] = 3.4960014;  CURVE_OUT_V[394] = 4.98065295e-09;
    CURVE_IN_V[395] = 3.5048745;  CURVE_OUT_V[395] = 4.85230491e-09;
    CURVE_IN_V[396] = 3.5137476;  CURVE_OUT_V[396] = 4.74999349e-09;
    CURVE_IN_V[397] = 3.5226207;  CURVE_OUT_V[397] = 4.66835638e-09;
    CURVE_IN_V[398] = 3.5314938;  CURVE_OUT_V[398] = 4.60313702e-09;
    CURVE_IN_V[399] = 3.5403669;  CURVE_OUT_V[399] = 4.55095538e-09;
    CURVE_IN_V[400] = 3.54924;  CURVE_OUT_V[400] = 4.50912771e-09;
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
//         40.62 fF, is the load on net outm2 at instance ro_vco/xinv11 of the
//         parent netlist: device capacitance 40.62 fF (xinv2 gaincell.out-,
//         xinv3 gaincell.in+, xinv12 inv2.in). It was measured in ngspice
//         with those cards alone on the node, the node driven rail to rail
//         and back by a ramp of 271.4 ps 10%-90%, as (charge in on the rise -
//         charge in on the fall) / (2 x swing), which cancels static
//         conduction. xinv2 (gaincell.out-) also drives this net; the
//         measurement holds its gates at the rail that turns its channels
//         off, so its capacitance is included and its drive is not modelled.
//         Override per instance, e.g. #(.C_LOAD_F(8.124e-14)) for twice the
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
//         (928.6 ps, the longest edge in the table). The DC transfer is
//         therefore the measured one, while an input ramping toward the
//         threshold keeps postponing the update and the output does not move
//         ahead of its delay.
//
// NOTE 8. Load axis. Measured at 0 fF, 20.31 fF, 40.62 fF, 81.24 fF, 162.5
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
