`timescale 1fs/1fs
// inv2: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 192.6 ps rising, 224 ps falling), 0.5x..2x.
// Load: C_LOAD_F, default 199.6 fF measured in the parent netlist (see NOTE 2).
// Supply, ground and body pins are declared but not read (see NOTE 3).
// Time: purely event-driven (10 PWL segments, max deviation 0.477% <= 0.5% of swing, exact T_PD at 50%) (see NOTE 1).

module inv2 #(
  parameter real C_LOAD_F = 1.996e-13  // F, output load (see NOTE 1)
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
  localparam real V_THRESHOLD = 1.7248679;       // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999948;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 2.48675865e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999741;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.775900456;  // V, 10%-90% of the characterized input range, 0.0..3.46987557 V

  // Edge timing by input slew (see NOTE 5)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;            // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;   // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 5.598774254e-10;  // s, longest input-event gap read as one ramp (see NOTE 6)
  localparam real T_QUIET_S       = 1.014721107e-09;  // s, settle delay for a change that does not cross (see NOTE 7)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Load axis (see NOTE 8)
  localparam int  N_LOAD    = 5;  // table entries

  // Slew x load tables, set by their initializers and never written (see NOTE 9)
  real SLEW_S [0:N_SLEW-1] = '{9.63174187e-11, 1.414406887e-10, 2.077035356e-10, 3.050095353e-10, 4.479019403e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 9.98e-14, 1.996e-13, 3.992e-13, 7.984e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.591193021e-11, 4.089559464e-11, 4.651201545e-11, 5.276783388e-11, 5.965088954e-11},
    '{7.884019599e-11, 8.971307085e-11, 1.036832627e-10, 1.202842086e-10, 1.394009621e-10},
    '{1.176205956e-10, 1.279247969e-10, 1.437482181e-10, 1.663228958e-10, 1.934318111e-10},
    '{1.957245834e-10, 2.054926236e-10, 2.204300281e-10, 2.432909789e-10, 2.781377662e-10},
    '{3.523871941e-10, 3.617361432e-10, 3.758996499e-10, 3.974474871e-10, 4.303163444e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.441102162e-11, 4.82652023e-11, 5.321976721e-11, 5.915367904e-11, 6.59311484e-11},
    '{1.128047014e-10, 1.192570452e-10, 1.299329483e-10, 1.428176643e-10, 1.587655242e-10},
    '{1.800256387e-10, 1.856650306e-10, 1.950837651e-10, 2.105449981e-10, 2.323322708e-10},
    '{3.147680656e-10, 3.19744707e-10, 3.279113899e-10, 3.413307992e-10, 3.632311384e-10},
    '{5.843556172e-10, 5.88889487e-10, 5.961010912e-10, 6.077119857e-10, 6.265467678e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.477096222e-11, 3.115364637e-11, 4.005180199e-11, 5.205143244e-11, 6.82534514e-11},
    '{5.788908245e-11, 6.238578166e-11, 7.145314052e-11, 8.68572021e-11, 1.084655261e-10},
    '{9.77253284e-11, 9.939329232e-11, 1.048369302e-10, 1.16700428e-10, 1.384842334e-10},
    '{1.810562996e-10, 1.810564648e-10, 1.818249791e-10, 1.873780609e-10, 2.016016743e-10},
    '{3.477183441e-10, 3.477184829e-10, 3.477184356e-10, 3.477189003e-10, 3.514003123e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.033449739e-11, 3.542110344e-11, 4.268461658e-11, 5.353796424e-11, 6.87070269e-11},
    '{9.292956518e-11, 9.567303742e-11, 1.017334872e-10, 1.130147847e-10, 1.306296012e-10},
    '{1.621697116e-10, 1.621914698e-10, 1.651168639e-10, 1.727519359e-10, 1.877834188e-10},
    '{3.011354032e-10, 3.01135582e-10, 3.011354429e-10, 3.028224508e-10, 3.113454239e-10},
    '{5.790668695e-10, 5.790669117e-10, 5.79066845e-10, 5.790674158e-10, 5.79098529e-10}};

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
  localparam real DOMAIN_HI  = 3.46987557;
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
    CURVE_IN_V[  1] = 0.008674688925;  CURVE_OUT_V[  1] = 3.29999936;
    CURVE_IN_V[  2] = 0.01734937785;  CURVE_OUT_V[  2] = 3.299999201;
    CURVE_IN_V[  3] = 0.02602406678;  CURVE_OUT_V[  3] = 3.299999011;
    CURVE_IN_V[  4] = 0.0346987557;  CURVE_OUT_V[  4] = 3.299998772;
    CURVE_IN_V[  5] = 0.04337344463;  CURVE_OUT_V[  5] = 3.299998474;
    CURVE_IN_V[  6] = 0.05204813355;  CURVE_OUT_V[  6] = 3.299998115;
    CURVE_IN_V[  7] = 0.06072282248;  CURVE_OUT_V[  7] = 3.299997658;
    CURVE_IN_V[  8] = 0.0693975114;  CURVE_OUT_V[  8] = 3.299997101;
    CURVE_IN_V[  9] = 0.07807220033;  CURVE_OUT_V[  9] = 3.299996416;
    CURVE_IN_V[ 10] = 0.08674688925;  CURVE_OUT_V[ 10] = 3.299995561;
    CURVE_IN_V[ 11] = 0.09542157817;  CURVE_OUT_V[ 11] = 3.299994509;
    CURVE_IN_V[ 12] = 0.1040962671;  CURVE_OUT_V[ 12] = 3.299993209;
    CURVE_IN_V[ 13] = 0.112770956;  CURVE_OUT_V[ 13] = 3.299991612;
    CURVE_IN_V[ 14] = 0.121445645;  CURVE_OUT_V[ 14] = 3.29998964;
    CURVE_IN_V[ 15] = 0.1301203339;  CURVE_OUT_V[ 15] = 3.299987221;
    CURVE_IN_V[ 16] = 0.1387950228;  CURVE_OUT_V[ 16] = 3.29998424;
    CURVE_IN_V[ 17] = 0.1474697117;  CURVE_OUT_V[ 17] = 3.299980587;
    CURVE_IN_V[ 18] = 0.1561444007;  CURVE_OUT_V[ 18] = 3.299976113;
    CURVE_IN_V[ 19] = 0.1648190896;  CURVE_OUT_V[ 19] = 3.299970633;
    CURVE_IN_V[ 20] = 0.1734937785;  CURVE_OUT_V[ 20] = 3.299963938;
    CURVE_IN_V[ 21] = 0.1821684674;  CURVE_OUT_V[ 21] = 3.299955764;
    CURVE_IN_V[ 22] = 0.1908431563;  CURVE_OUT_V[ 22] = 3.299945804;
    CURVE_IN_V[ 23] = 0.1995178453;  CURVE_OUT_V[ 23] = 3.299933695;
    CURVE_IN_V[ 24] = 0.2081925342;  CURVE_OUT_V[ 24] = 3.299918993;
    CURVE_IN_V[ 25] = 0.2168672231;  CURVE_OUT_V[ 25] = 3.299901169;
    CURVE_IN_V[ 26] = 0.2255419121;  CURVE_OUT_V[ 26] = 3.299879601;
    CURVE_IN_V[ 27] = 0.234216601;  CURVE_OUT_V[ 27] = 3.299853553;
    CURVE_IN_V[ 28] = 0.2428912899;  CURVE_OUT_V[ 28] = 3.299822159;
    CURVE_IN_V[ 29] = 0.2515659788;  CURVE_OUT_V[ 29] = 3.299784397;
    CURVE_IN_V[ 30] = 0.2602406677;  CURVE_OUT_V[ 30] = 3.29973907;
    CURVE_IN_V[ 31] = 0.2689153567;  CURVE_OUT_V[ 31] = 3.299684772;
    CURVE_IN_V[ 32] = 0.2775900456;  CURVE_OUT_V[ 32] = 3.29961989;
    CURVE_IN_V[ 33] = 0.2862647345;  CURVE_OUT_V[ 33] = 3.299542523;
    CURVE_IN_V[ 34] = 0.2949394235;  CURVE_OUT_V[ 34] = 3.299450524;
    CURVE_IN_V[ 35] = 0.3036141124;  CURVE_OUT_V[ 35] = 3.29934142;
    CURVE_IN_V[ 36] = 0.3122888013;  CURVE_OUT_V[ 36] = 3.299212437;
    CURVE_IN_V[ 37] = 0.3209634902;  CURVE_OUT_V[ 37] = 3.299060458;
    CURVE_IN_V[ 38] = 0.3296381791;  CURVE_OUT_V[ 38] = 3.298882048;
    CURVE_IN_V[ 39] = 0.3383128681;  CURVE_OUT_V[ 39] = 3.298673481;
    CURVE_IN_V[ 40] = 0.346987557;  CURVE_OUT_V[ 40] = 3.298430726;
    CURVE_IN_V[ 41] = 0.3556622459;  CURVE_OUT_V[ 41] = 3.298149553;
    CURVE_IN_V[ 42] = 0.3643369349;  CURVE_OUT_V[ 42] = 3.297825599;
    CURVE_IN_V[ 43] = 0.3730116238;  CURVE_OUT_V[ 43] = 3.297454433;
    CURVE_IN_V[ 44] = 0.3816863127;  CURVE_OUT_V[ 44] = 3.297031662;
    CURVE_IN_V[ 45] = 0.3903610016;  CURVE_OUT_V[ 45] = 3.296553059;
    CURVE_IN_V[ 46] = 0.3990356905;  CURVE_OUT_V[ 46] = 3.296014674;
    CURVE_IN_V[ 47] = 0.4077103795;  CURVE_OUT_V[ 47] = 3.295412939;
    CURVE_IN_V[ 48] = 0.4163850684;  CURVE_OUT_V[ 48] = 3.29474477;
    CURVE_IN_V[ 49] = 0.4250597573;  CURVE_OUT_V[ 49] = 3.294007623;
    CURVE_IN_V[ 50] = 0.4337344463;  CURVE_OUT_V[ 50] = 3.293199585;
    CURVE_IN_V[ 51] = 0.4424091352;  CURVE_OUT_V[ 51] = 3.292319388;
    CURVE_IN_V[ 52] = 0.4510838241;  CURVE_OUT_V[ 52] = 3.291366396;
    CURVE_IN_V[ 53] = 0.459758513;  CURVE_OUT_V[ 53] = 3.29034061;
    CURVE_IN_V[ 54] = 0.4684332019;  CURVE_OUT_V[ 54] = 3.289242611;
    CURVE_IN_V[ 55] = 0.4771078909;  CURVE_OUT_V[ 55] = 3.288073511;
    CURVE_IN_V[ 56] = 0.4857825798;  CURVE_OUT_V[ 56] = 3.286834869;
    CURVE_IN_V[ 57] = 0.4944572687;  CURVE_OUT_V[ 57] = 3.285528612;
    CURVE_IN_V[ 58] = 0.5031319576;  CURVE_OUT_V[ 58] = 3.284156945;
    CURVE_IN_V[ 59] = 0.5118066466;  CURVE_OUT_V[ 59] = 3.2827223;
    CURVE_IN_V[ 60] = 0.5204813355;  CURVE_OUT_V[ 60] = 3.281227214;
    CURVE_IN_V[ 61] = 0.5291560244;  CURVE_OUT_V[ 61] = 3.279674297;
    CURVE_IN_V[ 62] = 0.5378307133;  CURVE_OUT_V[ 62] = 3.278066145;
    CURVE_IN_V[ 63] = 0.5465054023;  CURVE_OUT_V[ 63] = 3.276405321;
    CURVE_IN_V[ 64] = 0.5551800912;  CURVE_OUT_V[ 64] = 3.274694278;
    CURVE_IN_V[ 65] = 0.5638547801;  CURVE_OUT_V[ 65] = 3.272935347;
    CURVE_IN_V[ 66] = 0.5725294691;  CURVE_OUT_V[ 66] = 3.271130716;
    CURVE_IN_V[ 67] = 0.581204158;  CURVE_OUT_V[ 67] = 3.269282397;
    CURVE_IN_V[ 68] = 0.5898788469;  CURVE_OUT_V[ 68] = 3.267392235;
    CURVE_IN_V[ 69] = 0.5985535358;  CURVE_OUT_V[ 69] = 3.265461897;
    CURVE_IN_V[ 70] = 0.6072282248;  CURVE_OUT_V[ 70] = 3.26349288;
    CURVE_IN_V[ 71] = 0.6159029137;  CURVE_OUT_V[ 71] = 3.261486506;
    CURVE_IN_V[ 72] = 0.6245776026;  CURVE_OUT_V[ 72] = 3.259443925;
    CURVE_IN_V[ 73] = 0.6332522915;  CURVE_OUT_V[ 73] = 3.257366128;
    CURVE_IN_V[ 74] = 0.6419269804;  CURVE_OUT_V[ 74] = 3.25525398;
    CURVE_IN_V[ 75] = 0.6506016694;  CURVE_OUT_V[ 75] = 3.253108178;
    CURVE_IN_V[ 76] = 0.6592763583;  CURVE_OUT_V[ 76] = 3.250929323;
    CURVE_IN_V[ 77] = 0.6679510472;  CURVE_OUT_V[ 77] = 3.248717886;
    CURVE_IN_V[ 78] = 0.6766257361;  CURVE_OUT_V[ 78] = 3.246474226;
    CURVE_IN_V[ 79] = 0.6853004251;  CURVE_OUT_V[ 79] = 3.244198617;
    CURVE_IN_V[ 80] = 0.693975114;  CURVE_OUT_V[ 80] = 3.241891244;
    CURVE_IN_V[ 81] = 0.7026498029;  CURVE_OUT_V[ 81] = 3.239552212;
    CURVE_IN_V[ 82] = 0.7113244919;  CURVE_OUT_V[ 82] = 3.237181571;
    CURVE_IN_V[ 83] = 0.7199991808;  CURVE_OUT_V[ 83] = 3.234779281;
    CURVE_IN_V[ 84] = 0.7286738697;  CURVE_OUT_V[ 84] = 3.23234526;
    CURVE_IN_V[ 85] = 0.7373485586;  CURVE_OUT_V[ 85] = 3.229879377;
    CURVE_IN_V[ 86] = 0.7460232476;  CURVE_OUT_V[ 86] = 3.227381448;
    CURVE_IN_V[ 87] = 0.7546979365;  CURVE_OUT_V[ 87] = 3.224851258;
    CURVE_IN_V[ 88] = 0.7633726254;  CURVE_OUT_V[ 88] = 3.222288542;
    CURVE_IN_V[ 89] = 0.7720473143;  CURVE_OUT_V[ 89] = 3.219693006;
    CURVE_IN_V[ 90] = 0.7807220032;  CURVE_OUT_V[ 90] = 3.217064322;
    CURVE_IN_V[ 91] = 0.7893966922;  CURVE_OUT_V[ 91] = 3.214402137;
    CURVE_IN_V[ 92] = 0.7980713811;  CURVE_OUT_V[ 92] = 3.211706055;
    CURVE_IN_V[ 93] = 0.80674607;  CURVE_OUT_V[ 93] = 3.208975677;
    CURVE_IN_V[ 94] = 0.8154207589;  CURVE_OUT_V[ 94] = 3.206210559;
    CURVE_IN_V[ 95] = 0.8240954479;  CURVE_OUT_V[ 95] = 3.203410246;
    CURVE_IN_V[ 96] = 0.8327701368;  CURVE_OUT_V[ 96] = 3.200574251;
    CURVE_IN_V[ 97] = 0.8414448257;  CURVE_OUT_V[ 97] = 3.197702069;
    CURVE_IN_V[ 98] = 0.8501195147;  CURVE_OUT_V[ 98] = 3.194793172;
    CURVE_IN_V[ 99] = 0.8587942036;  CURVE_OUT_V[ 99] = 3.191847001;
    CURVE_IN_V[100] = 0.8674688925;  CURVE_OUT_V[100] = 3.18886299;
    CURVE_IN_V[101] = 0.8761435814;  CURVE_OUT_V[101] = 3.185840529;
    CURVE_IN_V[102] = 0.8848182704;  CURVE_OUT_V[102] = 3.182779001;
    CURVE_IN_V[103] = 0.8934929593;  CURVE_OUT_V[103] = 3.179677759;
    CURVE_IN_V[104] = 0.9021676482;  CURVE_OUT_V[104] = 3.176536128;
    CURVE_IN_V[105] = 0.9108423371;  CURVE_OUT_V[105] = 3.173353414;
    CURVE_IN_V[106] = 0.919517026;  CURVE_OUT_V[106] = 3.1701289;
    CURVE_IN_V[107] = 0.928191715;  CURVE_OUT_V[107] = 3.16686182;
    CURVE_IN_V[108] = 0.9368664039;  CURVE_OUT_V[108] = 3.163551401;
    CURVE_IN_V[109] = 0.9455410928;  CURVE_OUT_V[109] = 3.160196831;
    CURVE_IN_V[110] = 0.9542157817;  CURVE_OUT_V[110] = 3.156797268;
    CURVE_IN_V[111] = 0.9628904707;  CURVE_OUT_V[111] = 3.153351831;
    CURVE_IN_V[112] = 0.9715651596;  CURVE_OUT_V[112] = 3.149859621;
    CURVE_IN_V[113] = 0.9802398485;  CURVE_OUT_V[113] = 3.146319684;
    CURVE_IN_V[114] = 0.9889145375;  CURVE_OUT_V[114] = 3.14273104;
    CURVE_IN_V[115] = 0.9975892264;  CURVE_OUT_V[115] = 3.139092665;
    CURVE_IN_V[116] = 1.006263915;  CURVE_OUT_V[116] = 3.135403494;
    CURVE_IN_V[117] = 1.014938604;  CURVE_OUT_V[117] = 3.13166242;
    CURVE_IN_V[118] = 1.023613293;  CURVE_OUT_V[118] = 3.127868294;
    CURVE_IN_V[119] = 1.032287982;  CURVE_OUT_V[119] = 3.124019905;
    CURVE_IN_V[120] = 1.040962671;  CURVE_OUT_V[120] = 3.120116002;
    CURVE_IN_V[121] = 1.04963736;  CURVE_OUT_V[121] = 3.116155282;
    CURVE_IN_V[122] = 1.058312049;  CURVE_OUT_V[122] = 3.112136383;
    CURVE_IN_V[123] = 1.066986738;  CURVE_OUT_V[123] = 3.108057878;
    CURVE_IN_V[124] = 1.075661427;  CURVE_OUT_V[124] = 3.103918289;
    CURVE_IN_V[125] = 1.084336116;  CURVE_OUT_V[125] = 3.09971606;
    CURVE_IN_V[126] = 1.093010805;  CURVE_OUT_V[126] = 3.095449568;
    CURVE_IN_V[127] = 1.101685493;  CURVE_OUT_V[127] = 3.09111712;
    CURVE_IN_V[128] = 1.110360182;  CURVE_OUT_V[128] = 3.086716946;
    CURVE_IN_V[129] = 1.119034871;  CURVE_OUT_V[129] = 3.082247188;
    CURVE_IN_V[130] = 1.12770956;  CURVE_OUT_V[130] = 3.077705899;
    CURVE_IN_V[131] = 1.136384249;  CURVE_OUT_V[131] = 3.073091051;
    CURVE_IN_V[132] = 1.145058938;  CURVE_OUT_V[132] = 3.068400495;
    CURVE_IN_V[133] = 1.153733627;  CURVE_OUT_V[133] = 3.063631998;
    CURVE_IN_V[134] = 1.162408316;  CURVE_OUT_V[134] = 3.0587832;
    CURVE_IN_V[135] = 1.171083005;  CURVE_OUT_V[135] = 3.053851631;
    CURVE_IN_V[136] = 1.179757694;  CURVE_OUT_V[136] = 3.048834689;
    CURVE_IN_V[137] = 1.188432383;  CURVE_OUT_V[137] = 3.04372964;
    CURVE_IN_V[138] = 1.197107072;  CURVE_OUT_V[138] = 3.038533593;
    CURVE_IN_V[139] = 1.205781761;  CURVE_OUT_V[139] = 3.033243509;
    CURVE_IN_V[140] = 1.21445645;  CURVE_OUT_V[140] = 3.027856185;
    CURVE_IN_V[141] = 1.223131138;  CURVE_OUT_V[141] = 3.022368225;
    CURVE_IN_V[142] = 1.231805827;  CURVE_OUT_V[142] = 3.016776056;
    CURVE_IN_V[143] = 1.240480516;  CURVE_OUT_V[143] = 3.011075891;
    CURVE_IN_V[144] = 1.249155205;  CURVE_OUT_V[144] = 3.005263707;
    CURVE_IN_V[145] = 1.257829894;  CURVE_OUT_V[145] = 2.999335253;
    CURVE_IN_V[146] = 1.266504583;  CURVE_OUT_V[146] = 2.993286006;
    CURVE_IN_V[147] = 1.275179272;  CURVE_OUT_V[147] = 2.987111154;
    CURVE_IN_V[148] = 1.283853961;  CURVE_OUT_V[148] = 2.980805594;
    CURVE_IN_V[149] = 1.29252865;  CURVE_OUT_V[149] = 2.974363865;
    CURVE_IN_V[150] = 1.301203339;  CURVE_OUT_V[150] = 2.967780148;
    CURVE_IN_V[151] = 1.309878028;  CURVE_OUT_V[151] = 2.961048222;
    CURVE_IN_V[152] = 1.318552717;  CURVE_OUT_V[152] = 2.954161421;
    CURVE_IN_V[153] = 1.327227406;  CURVE_OUT_V[153] = 2.947112592;
    CURVE_IN_V[154] = 1.335902094;  CURVE_OUT_V[154] = 2.939894058;
    CURVE_IN_V[155] = 1.344576783;  CURVE_OUT_V[155] = 2.932497547;
    CURVE_IN_V[156] = 1.353251472;  CURVE_OUT_V[156] = 2.924914134;
    CURVE_IN_V[157] = 1.361926161;  CURVE_OUT_V[157] = 2.917134171;
    CURVE_IN_V[158] = 1.37060085;  CURVE_OUT_V[158] = 2.909147205;
    CURVE_IN_V[159] = 1.379275539;  CURVE_OUT_V[159] = 2.900941885;
    CURVE_IN_V[160] = 1.387950228;  CURVE_OUT_V[160] = 2.892505842;
    CURVE_IN_V[161] = 1.396624917;  CURVE_OUT_V[161] = 2.883825577;
    CURVE_IN_V[162] = 1.405299606;  CURVE_OUT_V[162] = 2.874886286;
    CURVE_IN_V[163] = 1.413974295;  CURVE_OUT_V[163] = 2.865671724;
    CURVE_IN_V[164] = 1.422648984;  CURVE_OUT_V[164] = 2.856163973;
    CURVE_IN_V[165] = 1.431323673;  CURVE_OUT_V[165] = 2.846343197;
    CURVE_IN_V[166] = 1.439998362;  CURVE_OUT_V[166] = 2.836187363;
    CURVE_IN_V[167] = 1.44867305;  CURVE_OUT_V[167] = 2.825671884;
    CURVE_IN_V[168] = 1.457347739;  CURVE_OUT_V[168] = 2.814769197;
    CURVE_IN_V[169] = 1.466022428;  CURVE_OUT_V[169] = 2.803448245;
    CURVE_IN_V[170] = 1.474697117;  CURVE_OUT_V[170] = 2.791673827;
    CURVE_IN_V[171] = 1.483371806;  CURVE_OUT_V[171] = 2.779405817;
    CURVE_IN_V[172] = 1.492046495;  CURVE_OUT_V[172] = 2.766598156;
    CURVE_IN_V[173] = 1.500721184;  CURVE_OUT_V[173] = 2.753197565;
    CURVE_IN_V[174] = 1.509395873;  CURVE_OUT_V[174] = 2.739141932;
    CURVE_IN_V[175] = 1.518070562;  CURVE_OUT_V[175] = 2.724358157;
    CURVE_IN_V[176] = 1.526745251;  CURVE_OUT_V[176] = 2.708759312;
    CURVE_IN_V[177] = 1.53541994;  CURVE_OUT_V[177] = 2.692240861;
    CURVE_IN_V[178] = 1.544094629;  CURVE_OUT_V[178] = 2.674675458;
    CURVE_IN_V[179] = 1.552769318;  CURVE_OUT_V[179] = 2.655905755;
    CURVE_IN_V[180] = 1.561444006;  CURVE_OUT_V[180] = 2.635734326;
    CURVE_IN_V[181] = 1.570118695;  CURVE_OUT_V[181] = 2.61390936;
    CURVE_IN_V[182] = 1.578793384;  CURVE_OUT_V[182] = 2.590104607;
    CURVE_IN_V[183] = 1.587468073;  CURVE_OUT_V[183] = 2.563892411;
    CURVE_IN_V[184] = 1.596142762;  CURVE_OUT_V[184] = 2.534712538;
    CURVE_IN_V[185] = 1.604817451;  CURVE_OUT_V[185] = 2.501854235;
    CURVE_IN_V[186] = 1.61349214;  CURVE_OUT_V[186] = 2.464505809;
    CURVE_IN_V[187] = 1.622166829;  CURVE_OUT_V[187] = 2.421959712;
    CURVE_IN_V[188] = 1.630841518;  CURVE_OUT_V[188] = 2.373945606;
    CURVE_IN_V[189] = 1.639516207;  CURVE_OUT_V[189] = 2.320783802;
    CURVE_IN_V[190] = 1.648190896;  CURVE_OUT_V[190] = 2.263154444;
    CURVE_IN_V[191] = 1.656865585;  CURVE_OUT_V[191] = 2.201768562;
    CURVE_IN_V[192] = 1.665540274;  CURVE_OUT_V[192] = 2.137236908;
    CURVE_IN_V[193] = 1.674214963;  CURVE_OUT_V[193] = 2.070086857;
    CURVE_IN_V[194] = 1.682889651;  CURVE_OUT_V[194] = 2.000802065;
    CURVE_IN_V[195] = 1.69156434;  CURVE_OUT_V[195] = 1.929845775;
    CURVE_IN_V[196] = 1.700239029;  CURVE_OUT_V[196] = 1.857670559;
    CURVE_IN_V[197] = 1.708913718;  CURVE_OUT_V[197] = 1.784721697;
    CURVE_IN_V[198] = 1.717588407;  CURVE_OUT_V[198] = 1.711438365;
    CURVE_IN_V[199] = 1.726263096;  CURVE_OUT_V[199] = 1.638254186;
    CURVE_IN_V[200] = 1.734937785;  CURVE_OUT_V[200] = 1.565597465;
    CURVE_IN_V[201] = 1.743612474;  CURVE_OUT_V[201] = 1.49389079;
    CURVE_IN_V[202] = 1.752287163;  CURVE_OUT_V[202] = 1.423549354;
    CURVE_IN_V[203] = 1.760961852;  CURVE_OUT_V[203] = 1.354977393;
    CURVE_IN_V[204] = 1.769636541;  CURVE_OUT_V[204] = 1.288562281;
    CURVE_IN_V[205] = 1.77831123;  CURVE_OUT_V[205] = 1.224666101;
    CURVE_IN_V[206] = 1.786985919;  CURVE_OUT_V[206] = 1.163614968;
    CURVE_IN_V[207] = 1.795660607;  CURVE_OUT_V[207] = 1.105687056;
    CURVE_IN_V[208] = 1.804335296;  CURVE_OUT_V[208] = 1.051100983;
    CURVE_IN_V[209] = 1.813009985;  CURVE_OUT_V[209] = 1.00000668;
    CURVE_IN_V[210] = 1.821684674;  CURVE_OUT_V[210] = 0.9524809442;
    CURVE_IN_V[211] = 1.830359363;  CURVE_OUT_V[211] = 0.908528953;
    CURVE_IN_V[212] = 1.839034052;  CURVE_OUT_V[212] = 0.8680898062;
    CURVE_IN_V[213] = 1.847708741;  CURVE_OUT_V[213] = 0.831039813;
    CURVE_IN_V[214] = 1.85638343;  CURVE_OUT_V[214] = 0.7971881239;
    CURVE_IN_V[215] = 1.865058119;  CURVE_OUT_V[215] = 0.7662727151;
    CURVE_IN_V[216] = 1.873732808;  CURVE_OUT_V[216] = 0.7379753105;
    CURVE_IN_V[217] = 1.882407497;  CURVE_OUT_V[217] = 0.7119582265;
    CURVE_IN_V[218] = 1.891082186;  CURVE_OUT_V[218] = 0.6879028048;
    CURVE_IN_V[219] = 1.899756875;  CURVE_OUT_V[219] = 0.6655313353;
    CURVE_IN_V[220] = 1.908431563;  CURVE_OUT_V[220] = 0.6446118868;
    CURVE_IN_V[221] = 1.917106252;  CURVE_OUT_V[221] = 0.6249539723;
    CURVE_IN_V[222] = 1.925780941;  CURVE_OUT_V[222] = 0.6064014603;
    CURVE_IN_V[223] = 1.93445563;  CURVE_OUT_V[223] = 0.5888257133;
    CURVE_IN_V[224] = 1.943130319;  CURVE_OUT_V[224] = 0.5721198737;
    CURVE_IN_V[225] = 1.951805008;  CURVE_OUT_V[225] = 0.5561943569;
    CURVE_IN_V[226] = 1.960479697;  CURVE_OUT_V[226] = 0.5409733657;
    CURVE_IN_V[227] = 1.969154386;  CURVE_OUT_V[227] = 0.5263922042;
    CURVE_IN_V[228] = 1.977829075;  CURVE_OUT_V[228] = 0.5123952;
    CURVE_IN_V[229] = 1.986503764;  CURVE_OUT_V[229] = 0.4989340841;
    CURVE_IN_V[230] = 1.995178453;  CURVE_OUT_V[230] = 0.4859667161;
    CURVE_IN_V[231] = 2.003853142;  CURVE_OUT_V[231] = 0.4734560727;
    CURVE_IN_V[232] = 2.012527831;  CURVE_OUT_V[232] = 0.4613694381;
    CURVE_IN_V[233] = 2.02120252;  CURVE_OUT_V[233] = 0.4496777497;
    CURVE_IN_V[234] = 2.029877208;  CURVE_OUT_V[234] = 0.4383550621;
    CURVE_IN_V[235] = 2.038551897;  CURVE_OUT_V[235] = 0.4273781095;
    CURVE_IN_V[236] = 2.047226586;  CURVE_OUT_V[236] = 0.4167259427;
    CURVE_IN_V[237] = 2.055901275;  CURVE_OUT_V[237] = 0.4063796263;
    CURVE_IN_V[238] = 2.064575964;  CURVE_OUT_V[238] = 0.3963219844;
    CURVE_IN_V[239] = 2.073250653;  CURVE_OUT_V[239] = 0.3865373852;
    CURVE_IN_V[240] = 2.081925342;  CURVE_OUT_V[240] = 0.3770115602;
    CURVE_IN_V[241] = 2.090600031;  CURVE_OUT_V[241] = 0.3677314466;
    CURVE_IN_V[242] = 2.09927472;  CURVE_OUT_V[242] = 0.3586850546;
    CURVE_IN_V[243] = 2.107949409;  CURVE_OUT_V[243] = 0.3498613527;
    CURVE_IN_V[244] = 2.116624098;  CURVE_OUT_V[244] = 0.3412501657;
    CURVE_IN_V[245] = 2.125298787;  CURVE_OUT_V[245] = 0.3328420903;
    CURVE_IN_V[246] = 2.133973476;  CURVE_OUT_V[246] = 0.3246284164;
    CURVE_IN_V[247] = 2.142648164;  CURVE_OUT_V[247] = 0.3166010618;
    CURVE_IN_V[248] = 2.151322853;  CURVE_OUT_V[248] = 0.3087525148;
    CURVE_IN_V[249] = 2.159997542;  CURVE_OUT_V[249] = 0.3010757791;
    CURVE_IN_V[250] = 2.168672231;  CURVE_OUT_V[250] = 0.2935643308;
    CURVE_IN_V[251] = 2.17734692;  CURVE_OUT_V[251] = 0.2862120752;
    CURVE_IN_V[252] = 2.186021609;  CURVE_OUT_V[252] = 0.2790133123;
    CURVE_IN_V[253] = 2.194696298;  CURVE_OUT_V[253] = 0.2719627043;
    CURVE_IN_V[254] = 2.203370987;  CURVE_OUT_V[254] = 0.2650552444;
    CURVE_IN_V[255] = 2.212045676;  CURVE_OUT_V[255] = 0.2582862321;
    CURVE_IN_V[256] = 2.220720365;  CURVE_OUT_V[256] = 0.2516512499;
    CURVE_IN_V[257] = 2.229395054;  CURVE_OUT_V[257] = 0.245146141;
    CURVE_IN_V[258] = 2.238069743;  CURVE_OUT_V[258] = 0.2387669903;
    CURVE_IN_V[259] = 2.246744432;  CURVE_OUT_V[259] = 0.2325101089;
    CURVE_IN_V[260] = 2.255419121;  CURVE_OUT_V[260] = 0.226372015;
    CURVE_IN_V[261] = 2.264093809;  CURVE_OUT_V[261] = 0.2203494229;
    CURVE_IN_V[262] = 2.272768498;  CURVE_OUT_V[262] = 0.2144392287;
    CURVE_IN_V[263] = 2.281443187;  CURVE_OUT_V[263] = 0.2086384997;
    CURVE_IN_V[264] = 2.290117876;  CURVE_OUT_V[264] = 0.2029444644;
    CURVE_IN_V[265] = 2.298792565;  CURVE_OUT_V[265] = 0.1973545035;
    CURVE_IN_V[266] = 2.307467254;  CURVE_OUT_V[266] = 0.1918661437;
    CURVE_IN_V[267] = 2.316141943;  CURVE_OUT_V[267] = 0.1864770536;
    CURVE_IN_V[268] = 2.324816632;  CURVE_OUT_V[268] = 0.1811850451;
    CURVE_IN_V[269] = 2.333491321;  CURVE_OUT_V[269] = 0.1759880759;
    CURVE_IN_V[270] = 2.34216601;  CURVE_OUT_V[270] = 0.1708842667;
    CURVE_IN_V[271] = 2.350840699;  CURVE_OUT_V[271] = 0.1658719405;
    CURVE_IN_V[272] = 2.359515388;  CURVE_OUT_V[272] = 0.1609496951;
    CURVE_IN_V[273] = 2.368190077;  CURVE_OUT_V[273] = 0.1561165313;
    CURVE_IN_V[274] = 2.376864765;  CURVE_OUT_V[274] = 0.1513720041;
    CURVE_IN_V[275] = 2.385539454;  CURVE_OUT_V[275] = 0.1467160985;
    CURVE_IN_V[276] = 2.394214143;  CURVE_OUT_V[276] = 0.1421483727;
    CURVE_IN_V[277] = 2.402888832;  CURVE_OUT_V[277] = 0.1376668631;
    CURVE_IN_V[278] = 2.411563521;  CURVE_OUT_V[278] = 0.1332683444;
    CURVE_IN_V[279] = 2.42023821;  CURVE_OUT_V[279] = 0.128949663;
    CURVE_IN_V[280] = 2.428912899;  CURVE_OUT_V[280] = 0.1247083718;
    CURVE_IN_V[281] = 2.437587588;  CURVE_OUT_V[281] = 0.1205426278;
    CURVE_IN_V[282] = 2.446262277;  CURVE_OUT_V[282] = 0.1164509644;
    CURVE_IN_V[283] = 2.454936966;  CURVE_OUT_V[283] = 0.1124321486;
    CURVE_IN_V[284] = 2.463611655;  CURVE_OUT_V[284] = 0.1084850992;
    CURVE_IN_V[285] = 2.472286344;  CURVE_OUT_V[285] = 0.1046088461;
    CURVE_IN_V[286] = 2.480961033;  CURVE_OUT_V[286] = 0.1008025096;
    CURVE_IN_V[287] = 2.489635721;  CURVE_OUT_V[287] = 0.09706528801;
    CURVE_IN_V[288] = 2.49831041;  CURVE_OUT_V[288] = 0.0933964502;
    CURVE_IN_V[289] = 2.506985099;  CURVE_OUT_V[289] = 0.08979533444;
    CURVE_IN_V[290] = 2.515659788;  CURVE_OUT_V[290] = 0.08626134634;
    CURVE_IN_V[291] = 2.524334477;  CURVE_OUT_V[291] = 0.08279395952;
    CURVE_IN_V[292] = 2.533009166;  CURVE_OUT_V[292] = 0.07939271664;
    CURVE_IN_V[293] = 2.541683855;  CURVE_OUT_V[293] = 0.07605723205;
    CURVE_IN_V[294] = 2.550358544;  CURVE_OUT_V[294] = 0.07278719448;
    CURVE_IN_V[295] = 2.559033233;  CURVE_OUT_V[295] = 0.06958237051;
    CURVE_IN_V[296] = 2.567707922;  CURVE_OUT_V[296] = 0.06644260881;
    CURVE_IN_V[297] = 2.576382611;  CURVE_OUT_V[297] = 0.06336784482;
    CURVE_IN_V[298] = 2.5850573;  CURVE_OUT_V[298] = 0.06035810554;
    CURVE_IN_V[299] = 2.593731989;  CURVE_OUT_V[299] = 0.05741351508;
    CURVE_IN_V[300] = 2.602406677;  CURVE_OUT_V[300] = 0.0545343003;
    CURVE_IN_V[301] = 2.611081366;  CURVE_OUT_V[301] = 0.0517207962;
    CURVE_IN_V[302] = 2.619756055;  CURVE_OUT_V[302] = 0.04897345171;
    CURVE_IN_V[303] = 2.628430744;  CURVE_OUT_V[303] = 0.04629283486;
    CURVE_IN_V[304] = 2.637105433;  CURVE_OUT_V[304] = 0.04367963754;
    CURVE_IN_V[305] = 2.645780122;  CURVE_OUT_V[305] = 0.04113467883;
    CURVE_IN_V[306] = 2.654454811;  CURVE_OUT_V[306] = 0.03865890742;
    CURVE_IN_V[307] = 2.6631295;  CURVE_OUT_V[307] = 0.0362534019;
    CURVE_IN_V[308] = 2.671804189;  CURVE_OUT_V[308] = 0.03391936847;
    CURVE_IN_V[309] = 2.680478878;  CURVE_OUT_V[309] = 0.03165813591;
    CURVE_IN_V[310] = 2.689153567;  CURVE_OUT_V[310] = 0.02947114631;
    CURVE_IN_V[311] = 2.697828256;  CURVE_OUT_V[311] = 0.02735994138;
    CURVE_IN_V[312] = 2.706502945;  CURVE_OUT_V[312] = 0.0253261439;
    CURVE_IN_V[313] = 2.715177634;  CURVE_OUT_V[313] = 0.02337143226;
    CURVE_IN_V[314] = 2.723852322;  CURVE_OUT_V[314] = 0.02149750923;
    CURVE_IN_V[315] = 2.732527011;  CURVE_OUT_V[315] = 0.01970606317;
    CURVE_IN_V[316] = 2.7412017;  CURVE_OUT_V[316] = 0.01799872208;
    CURVE_IN_V[317] = 2.749876389;  CURVE_OUT_V[317] = 0.01637700065;
    CURVE_IN_V[318] = 2.758551078;  CURVE_OUT_V[318] = 0.01484224077;
    CURVE_IN_V[319] = 2.767225767;  CURVE_OUT_V[319] = 0.01339554646;
    CURVE_IN_V[320] = 2.775900456;  CURVE_OUT_V[320] = 0.01203771616;
    CURVE_IN_V[321] = 2.784575145;  CURVE_OUT_V[321] = 0.01076917302;
    CURVE_IN_V[322] = 2.793249834;  CURVE_OUT_V[322] = 0.009589898272;
    CURVE_IN_V[323] = 2.801924523;  CURVE_OUT_V[323] = 0.008499370261;
    CURVE_IN_V[324] = 2.810599212;  CURVE_OUT_V[324] = 0.007496513409;
    CURVE_IN_V[325] = 2.819273901;  CURVE_OUT_V[325] = 0.006579661611;
    CURVE_IN_V[326] = 2.82794859;  CURVE_OUT_V[326] = 0.005746539734;
    CURVE_IN_V[327] = 2.836623278;  CURVE_OUT_V[327] = 0.004994266446;
    CURVE_IN_V[328] = 2.845297967;  CURVE_OUT_V[328] = 0.004319380458;
    CURVE_IN_V[329] = 2.853972656;  CURVE_OUT_V[329] = 0.003717890688;
    CURVE_IN_V[330] = 2.862647345;  CURVE_OUT_V[330] = 0.003185349065;
    CURVE_IN_V[331] = 2.871322034;  CURVE_OUT_V[331] = 0.002716942899;
    CURVE_IN_V[332] = 2.879996723;  CURVE_OUT_V[332] = 0.002307601824;
    CURVE_IN_V[333] = 2.888671412;  CURVE_OUT_V[333] = 0.001952113273;
    CURVE_IN_V[334] = 2.897346101;  CURVE_OUT_V[334] = 0.001645239328;
    CURVE_IN_V[335] = 2.90602079;  CURVE_OUT_V[335] = 0.001381828151;
    CURVE_IN_V[336] = 2.914695479;  CURVE_OUT_V[336] = 0.0011569135;
    CURVE_IN_V[337] = 2.923370168;  CURVE_OUT_V[337] = 0.0009657975559;
    CURVE_IN_V[338] = 2.932044857;  CURVE_OUT_V[338] = 0.0008041138038;
    CURVE_IN_V[339] = 2.940719546;  CURVE_OUT_V[339] = 0.0006678689318;
    CURVE_IN_V[340] = 2.949394235;  CURVE_OUT_V[340] = 0.0005534644152;
    CURVE_IN_V[341] = 2.958068923;  CURVE_OUT_V[341] = 0.0004577000973;
    CURVE_IN_V[342] = 2.966743612;  CURVE_OUT_V[342] = 0.000377763043;
    CURVE_IN_V[343] = 2.975418301;  CURVE_OUT_V[343] = 0.0003112054361;
    CURVE_IN_V[344] = 2.98409299;  CURVE_OUT_V[344] = 0.0002559152593;
    CURVE_IN_V[345] = 2.992767679;  CURVE_OUT_V[345] = 0.0002100830816;
    CURVE_IN_V[346] = 3.001442368;  CURVE_OUT_V[346] = 0.0001721676531;
    CURVE_IN_V[347] = 3.010117057;  CURVE_OUT_V[347] = 0.0001408622952;
    CURVE_IN_V[348] = 3.018791746;  CURVE_OUT_V[348] = 0.0001150634038;
    CURVE_IN_V[349] = 3.027466435;  CURVE_OUT_V[349] = 9.384179597e-05;
    CURVE_IN_V[350] = 3.036141124;  CURVE_OUT_V[350] = 7.641722345e-05;
    CURVE_IN_V[351] = 3.044815813;  CURVE_OUT_V[351] = 6.213604449e-05;
    CURVE_IN_V[352] = 3.053490502;  CURVE_OUT_V[352] = 5.045188731e-05;
    CURVE_IN_V[353] = 3.062165191;  CURVE_OUT_V[353] = 4.090902414e-05;
    CURVE_IN_V[354] = 3.070839879;  CURVE_OUT_V[354] = 3.312814935e-05;
    CURVE_IN_V[355] = 3.079514568;  CURVE_OUT_V[355] = 2.679425239e-05;
    CURVE_IN_V[356] = 3.088189257;  CURVE_OUT_V[356] = 2.164630042e-05;
    CURVE_IN_V[357] = 3.096863946;  CURVE_OUT_V[357] = 1.7468477e-05;
    CURVE_IN_V[358] = 3.105538635;  CURVE_OUT_V[358] = 1.408275491e-05;
    CURVE_IN_V[359] = 3.114213324;  CURVE_OUT_V[359] = 1.134261074e-05;
    CURVE_IN_V[360] = 3.122888013;  CURVE_OUT_V[360] = 9.127718966e-06;
    CURVE_IN_V[361] = 3.131562702;  CURVE_OUT_V[361] = 7.339482283e-06;
    CURVE_IN_V[362] = 3.140237391;  CURVE_OUT_V[362] = 5.897277292e-06;
    CURVE_IN_V[363] = 3.14891208;  CURVE_OUT_V[363] = 4.735310255e-06;
    CURVE_IN_V[364] = 3.157586769;  CURVE_OUT_V[364] = 3.799991579e-06;
    CURVE_IN_V[365] = 3.166261458;  CURVE_OUT_V[365] = 3.047750393e-06;
    CURVE_IN_V[366] = 3.174936147;  CURVE_OUT_V[366] = 2.443221047e-06;
    CURVE_IN_V[367] = 3.183610835;  CURVE_OUT_V[367] = 1.957742838e-06;
    CURVE_IN_V[368] = 3.192285524;  CURVE_OUT_V[368] = 1.568122525e-06;
    CURVE_IN_V[369] = 3.200960213;  CURVE_OUT_V[369] = 1.255616406e-06;
    CURVE_IN_V[370] = 3.209634902;  CURVE_OUT_V[370] = 1.00509537e-06;
    CURVE_IN_V[371] = 3.218309591;  CURVE_OUT_V[371] = 8.043615734e-07;
    CURVE_IN_V[372] = 3.22698428;  CURVE_OUT_V[372] = 6.435906309e-07;
    CURVE_IN_V[373] = 3.235658969;  CURVE_OUT_V[373] = 5.148772232e-07;
    CURVE_IN_V[374] = 3.244333658;  CURVE_OUT_V[374] = 4.118656403e-07;
    CURVE_IN_V[375] = 3.253008347;  CURVE_OUT_V[375] = 3.29449979e-07;
    CURVE_IN_V[376] = 3.261683036;  CURVE_OUT_V[376] = 2.635312473e-07;
    CURVE_IN_V[377] = 3.270357725;  CURVE_OUT_V[377] = 2.108208789e-07;
    CURVE_IN_V[378] = 3.279032414;  CURVE_OUT_V[378] = 1.686820067e-07;
    CURVE_IN_V[379] = 3.287707103;  CURVE_OUT_V[379] = 1.350014013e-07;
    CURVE_IN_V[380] = 3.296381791;  CURVE_OUT_V[380] = 1.080862743e-07;
    CURVE_IN_V[381] = 3.30505648;  CURVE_OUT_V[381] = 8.658119087e-08;
    CURVE_IN_V[382] = 3.313731169;  CURVE_OUT_V[382] = 6.940124721e-08;
    CURVE_IN_V[383] = 3.322405858;  CURVE_OUT_V[383] = 5.567836633e-08;
    CURVE_IN_V[384] = 3.331080547;  CURVE_OUT_V[384] = 4.471817363e-08;
    CURVE_IN_V[385] = 3.339755236;  CURVE_OUT_V[385] = 3.596538848e-08;
    CURVE_IN_V[386] = 3.348429925;  CURVE_OUT_V[386] = 2.897607058e-08;
    CURVE_IN_V[387] = 3.357104614;  CURVE_OUT_V[387] = 2.339537033e-08;
    CURVE_IN_V[388] = 3.365779303;  CURVE_OUT_V[388] = 1.893970582e-08;
    CURVE_IN_V[389] = 3.374453992;  CURVE_OUT_V[389] = 1.538248809e-08;
    CURVE_IN_V[390] = 3.383128681;  CURVE_OUT_V[390] = 1.254269632e-08;
    CURVE_IN_V[391] = 3.39180337;  CURVE_OUT_V[391] = 1.027573256e-08;
    CURVE_IN_V[392] = 3.400478059;  CURVE_OUT_V[392] = 8.466107665e-09;
    CURVE_IN_V[393] = 3.409152748;  CURVE_OUT_V[393] = 7.021592519e-09;
    CURVE_IN_V[394] = 3.417827436;  CURVE_OUT_V[394] = 5.868539468e-09;
    CURVE_IN_V[395] = 3.426502125;  CURVE_OUT_V[395] = 4.948144408e-09;
    CURVE_IN_V[396] = 3.435176814;  CURVE_OUT_V[396] = 4.213458077e-09;
    CURVE_IN_V[397] = 3.443851503;  CURVE_OUT_V[397] = 3.627000548e-09;
    CURVE_IN_V[398] = 3.452526192;  CURVE_OUT_V[398] = 3.158850808e-09;
    CURVE_IN_V[399] = 3.461200881;  CURVE_OUT_V[399] = 2.785124955e-09;
    CURVE_IN_V[400] = 3.46987557;  CURVE_OUT_V[400] = 2.48675865e-09;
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
//         199.6 fF, is the load on net aout at instance ro_vco/xinv12 of the
//         parent netlist: explicit capacitance 200 fF (cout 200 fF). It was
//         measured in ngspice with those cards alone on the node, the node
//         driven rail to rail and back by a ramp of 207.7 ps 10%-90%, as
//         (charge in on the rise - charge in on the fall) / (2 x swing),
//         which cancels static conduction. Override per instance, e.g.
//         #(.C_LOAD_F(3.992e-13)) for twice the default; 0.0 is the block's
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
// NOTE 8. Load axis. Measured at 0 fF, 99.8 fF, 199.6 fF, 399.2 fF, 798.4 fF,
//         that is 0, 0.5, 1, 2, 4 times the default: zero is the unloaded
//         deck, and 0.5x to 4x spans a factor of 8 around the default for an
//         instance whose fan-out differs from the one measured. Between
//         points delay and time constant are interpolated linearly in load:
//         predicting each interior point from its neighbours, the worst error
//         is 7.85 ps linear in load and 73.1 ps linear in log(load). Outside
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
