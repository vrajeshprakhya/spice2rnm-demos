`timescale 1fs/1fs
// inv1: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 334.9 ps rising, 221.3 ps falling), 0.5x..2x.
// Load: C_LOAD_F, default 40.67 fF measured in the parent netlist (see NOTE 2).
// Supply, ground and body pins are declared but not read (see NOTE 3).
// Time: purely event-driven (10 PWL segments, max deviation 0.477% <= 0.5% of swing, exact T_PD at 50%) (see NOTE 1).

module inv1 #(
  parameter real C_LOAD_F = 4.067e-14  // F, output load (see NOTE 1)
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
  localparam real V_THRESHOLD = 1.750096756;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999946;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 4.54951406e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999732;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.832513768;  // V, 10%-90% of the characterized input range, 0.0..3.54064221 V

  // Edge timing by input slew (see NOTE 5)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;            // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;   // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 8.37176334e-10;   // s, longest input-event gap read as one ramp (see NOTE 6)
  localparam real T_QUIET_S       = 9.323120747e-10;  // s, settle delay for a change that does not cross (see NOTE 7)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Load axis (see NOTE 8)
  localparam int  N_LOAD    = 5;  // table entries

  // Slew x load tables, set by their initializers and never written (see NOTE 9)
  real SLEW_S [0:N_SLEW-1] = '{1.106393767e-10, 1.73543768e-10, 2.722126636e-10, 4.26980093e-10, 6.697410672e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 2.033e-14, 4.067e-14, 8.134e-14, 1.627e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.386410427e-11, 3.925627558e-11, 4.537205911e-11, 5.219373033e-11, 5.96295168e-11},
    '{6.624204472e-11, 7.835325571e-11, 9.300566142e-11, 1.10008869e-10, 1.29446889e-10},
    '{9.080119302e-11, 1.060825453e-10, 1.261891117e-10, 1.50591581e-10, 1.789684809e-10},
    '{1.403270483e-10, 1.548733458e-10, 1.787773506e-10, 2.133058125e-10, 2.555363366e-10},
    '{2.400877805e-10, 2.539147682e-10, 2.765395461e-10, 3.136040541e-10, 3.719648187e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.117962269e-11, 4.563515063e-11, 5.135291694e-11, 5.809242312e-11, 6.56592027e-11},
    '{8.926880061e-11, 9.866079406e-11, 1.09785304e-10, 1.245747778e-10, 1.43170183e-10},
    '{1.336773399e-10, 1.427152501e-10, 1.58154048e-10, 1.77094814e-10, 2.01839089e-10},
    '{2.231829712e-10, 2.310254316e-10, 2.451962403e-10, 2.702146304e-10, 3.03451827e-10},
    '{4.026965378e-10, 4.096012755e-10, 4.21836669e-10, 4.435802562e-10, 4.818074044e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.449829559e-11, 3.281209798e-11, 4.467027623e-11, 6.155604615e-11, 8.575808226e-11},
    '{4.403197681e-11, 5.337193723e-11, 6.843505269e-11, 9.069137474e-11, 1.223890729e-10},
    '{6.694174672e-11, 7.324343179e-11, 8.723082887e-11, 1.111897334e-10, 1.468051182e-10},
    '{1.181525409e-10, 1.202151267e-10, 1.286518016e-10, 1.487212371e-10, 1.864209162e-10},
    '{2.245468569e-10, 2.245472155e-10, 2.259065449e-10, 2.359980059e-10, 2.633822181e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.91110959e-11, 3.544935545e-11, 4.588758977e-11, 6.151878526e-11, 8.42487405e-11},
    '{6.909162044e-11, 7.545254783e-11, 8.761610142e-11, 1.047648135e-10, 1.323411488e-10},
    '{1.130405111e-10, 1.168866209e-10, 1.262449547e-10, 1.447103479e-10, 1.725328739e-10},
    '{2.058125012e-10, 2.058686962e-10, 2.10490372e-10, 2.235417948e-10, 2.505569564e-10},
    '{3.918706325e-10, 3.918707366e-10, 3.918708962e-10, 3.957864592e-10, 4.128427134e-10}};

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
  localparam real DOMAIN_HI  = 3.54064221;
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
    CURVE_IN_V[  1] = 0.008851605525;  CURVE_OUT_V[  1] = 3.29999933;
    CURVE_IN_V[  2] = 0.01770321105;  CURVE_OUT_V[  2] = 3.299999161;
    CURVE_IN_V[  3] = 0.02655481658;  CURVE_OUT_V[  3] = 3.299998952;
    CURVE_IN_V[  4] = 0.0354064221;  CURVE_OUT_V[  4] = 3.299998703;
    CURVE_IN_V[  5] = 0.04425802763;  CURVE_OUT_V[  5] = 3.299998384;
    CURVE_IN_V[  6] = 0.05310963315;  CURVE_OUT_V[  6] = 3.299997986;
    CURVE_IN_V[  7] = 0.06196123868;  CURVE_OUT_V[  7] = 3.299997489;
    CURVE_IN_V[  8] = 0.0708128442;  CURVE_OUT_V[  8] = 3.299996882;
    CURVE_IN_V[  9] = 0.07966444973;  CURVE_OUT_V[  9] = 3.299996117;
    CURVE_IN_V[ 10] = 0.08851605525;  CURVE_OUT_V[ 10] = 3.299995174;
    CURVE_IN_V[ 11] = 0.09736766078;  CURVE_OUT_V[ 11] = 3.299994012;
    CURVE_IN_V[ 12] = 0.1062192663;  CURVE_OUT_V[ 12] = 3.299992564;
    CURVE_IN_V[ 13] = 0.1150708718;  CURVE_OUT_V[ 13] = 3.299990778;
    CURVE_IN_V[ 14] = 0.1239224774;  CURVE_OUT_V[ 14] = 3.299988578;
    CURVE_IN_V[ 15] = 0.1327740829;  CURVE_OUT_V[ 15] = 3.299985853;
    CURVE_IN_V[ 16] = 0.1416256884;  CURVE_OUT_V[ 16] = 3.299982496;
    CURVE_IN_V[ 17] = 0.1504772939;  CURVE_OUT_V[ 17] = 3.299978367;
    CURVE_IN_V[ 18] = 0.1593288995;  CURVE_OUT_V[ 18] = 3.299973291;
    CURVE_IN_V[ 19] = 0.168180505;  CURVE_OUT_V[ 19] = 3.29996705;
    CURVE_IN_V[ 20] = 0.1770321105;  CURVE_OUT_V[ 20] = 3.299959416;
    CURVE_IN_V[ 21] = 0.185883716;  CURVE_OUT_V[ 21] = 3.299950067;
    CURVE_IN_V[ 22] = 0.1947353216;  CURVE_OUT_V[ 22] = 3.299938646;
    CURVE_IN_V[ 23] = 0.2035869271;  CURVE_OUT_V[ 23] = 3.29992473;
    CURVE_IN_V[ 24] = 0.2124385326;  CURVE_OUT_V[ 24] = 3.29990779;
    CURVE_IN_V[ 25] = 0.2212901381;  CURVE_OUT_V[ 25] = 3.299887213;
    CURVE_IN_V[ 26] = 0.2301417437;  CURVE_OUT_V[ 26] = 3.299862264;
    CURVE_IN_V[ 27] = 0.2389933492;  CURVE_OUT_V[ 27] = 3.299832076;
    CURVE_IN_V[ 28] = 0.2478449547;  CURVE_OUT_V[ 28] = 3.299795637;
    CURVE_IN_V[ 29] = 0.2566965602;  CURVE_OUT_V[ 29] = 3.299751739;
    CURVE_IN_V[ 30] = 0.2655481658;  CURVE_OUT_V[ 30] = 3.299698967;
    CURVE_IN_V[ 31] = 0.2743997713;  CURVE_OUT_V[ 31] = 3.299635679;
    CURVE_IN_V[ 32] = 0.2832513768;  CURVE_OUT_V[ 32] = 3.29955998;
    CURVE_IN_V[ 33] = 0.2921029823;  CURVE_OUT_V[ 33] = 3.299469686;
    CURVE_IN_V[ 34] = 0.3009545879;  CURVE_OUT_V[ 34] = 3.299362275;
    CURVE_IN_V[ 35] = 0.3098061934;  CURVE_OUT_V[ 35] = 3.299234941;
    CURVE_IN_V[ 36] = 0.3186577989;  CURVE_OUT_V[ 36] = 3.299084508;
    CURVE_IN_V[ 37] = 0.3275094044;  CURVE_OUT_V[ 37] = 3.2989075;
    CURVE_IN_V[ 38] = 0.33636101;  CURVE_OUT_V[ 38] = 3.298700122;
    CURVE_IN_V[ 39] = 0.3452126155;  CURVE_OUT_V[ 39] = 3.29845832;
    CURVE_IN_V[ 40] = 0.354064221;  CURVE_OUT_V[ 40] = 3.298177824;
    CURVE_IN_V[ 41] = 0.3629158265;  CURVE_OUT_V[ 41] = 3.297854258;
    CURVE_IN_V[ 42] = 0.3717674321;  CURVE_OUT_V[ 42] = 3.297483199;
    CURVE_IN_V[ 43] = 0.3806190376;  CURVE_OUT_V[ 43] = 3.297060336;
    CURVE_IN_V[ 44] = 0.3894706431;  CURVE_OUT_V[ 44] = 3.296581532;
    CURVE_IN_V[ 45] = 0.3983222486;  CURVE_OUT_V[ 45] = 3.296042988;
    CURVE_IN_V[ 46] = 0.4071738542;  CURVE_OUT_V[ 46] = 3.295441314;
    CURVE_IN_V[ 47] = 0.4160254597;  CURVE_OUT_V[ 47] = 3.294773676;
    CURVE_IN_V[ 48] = 0.4248770652;  CURVE_OUT_V[ 48] = 3.2940378;
    CURVE_IN_V[ 49] = 0.4337286707;  CURVE_OUT_V[ 49] = 3.293232076;
    CURVE_IN_V[ 50] = 0.4425802763;  CURVE_OUT_V[ 50] = 3.292355545;
    CURVE_IN_V[ 51] = 0.4514318818;  CURVE_OUT_V[ 51] = 3.291407909;
    CURVE_IN_V[ 52] = 0.4602834873;  CURVE_OUT_V[ 52] = 3.29038947;
    CURVE_IN_V[ 53] = 0.4691350928;  CURVE_OUT_V[ 53] = 3.289301137;
    CURVE_IN_V[ 54] = 0.4779866984;  CURVE_OUT_V[ 54] = 3.288144261;
    CURVE_IN_V[ 55] = 0.4868383039;  CURVE_OUT_V[ 55] = 3.286920634;
    CURVE_IN_V[ 56] = 0.4956899094;  CURVE_OUT_V[ 56] = 3.285632376;
    CURVE_IN_V[ 57] = 0.5045415149;  CURVE_OUT_V[ 57] = 3.284281848;
    CURVE_IN_V[ 58] = 0.5133931204;  CURVE_OUT_V[ 58] = 3.282871561;
    CURVE_IN_V[ 59] = 0.522244726;  CURVE_OUT_V[ 59] = 3.281404106;
    CURVE_IN_V[ 60] = 0.5310963315;  CURVE_OUT_V[ 60] = 3.279882109;
    CURVE_IN_V[ 61] = 0.539947937;  CURVE_OUT_V[ 61] = 3.278308149;
    CURVE_IN_V[ 62] = 0.5487995426;  CURVE_OUT_V[ 62] = 3.276684721;
    CURVE_IN_V[ 63] = 0.5576511481;  CURVE_OUT_V[ 63] = 3.275014188;
    CURVE_IN_V[ 64] = 0.5665027536;  CURVE_OUT_V[ 64] = 3.273298792;
    CURVE_IN_V[ 65] = 0.5753543591;  CURVE_OUT_V[ 65] = 3.271540596;
    CURVE_IN_V[ 66] = 0.5842059646;  CURVE_OUT_V[ 66] = 3.269741476;
    CURVE_IN_V[ 67] = 0.5930575702;  CURVE_OUT_V[ 67] = 3.267903146;
    CURVE_IN_V[ 68] = 0.6019091757;  CURVE_OUT_V[ 68] = 3.266027135;
    CURVE_IN_V[ 69] = 0.6107607812;  CURVE_OUT_V[ 69] = 3.264114801;
    CURVE_IN_V[ 70] = 0.6196123868;  CURVE_OUT_V[ 70] = 3.262167317;
    CURVE_IN_V[ 71] = 0.6284639923;  CURVE_OUT_V[ 71] = 3.260185701;
    CURVE_IN_V[ 72] = 0.6373155978;  CURVE_OUT_V[ 72] = 3.258170839;
    CURVE_IN_V[ 73] = 0.6461672033;  CURVE_OUT_V[ 73] = 3.256123456;
    CURVE_IN_V[ 74] = 0.6550188088;  CURVE_OUT_V[ 74] = 3.254044165;
    CURVE_IN_V[ 75] = 0.6638704144;  CURVE_OUT_V[ 75] = 3.251933439;
    CURVE_IN_V[ 76] = 0.6727220199;  CURVE_OUT_V[ 76] = 3.24979166;
    CURVE_IN_V[ 77] = 0.6815736254;  CURVE_OUT_V[ 77] = 3.247619115;
    CURVE_IN_V[ 78] = 0.690425231;  CURVE_OUT_V[ 78] = 3.245415999;
    CURVE_IN_V[ 79] = 0.6992768365;  CURVE_OUT_V[ 79] = 3.243182427;
    CURVE_IN_V[ 80] = 0.708128442;  CURVE_OUT_V[ 80] = 3.240918458;
    CURVE_IN_V[ 81] = 0.7169800475;  CURVE_OUT_V[ 81] = 3.238624062;
    CURVE_IN_V[ 82] = 0.725831653;  CURVE_OUT_V[ 82] = 3.236299181;
    CURVE_IN_V[ 83] = 0.7346832586;  CURVE_OUT_V[ 83] = 3.233943684;
    CURVE_IN_V[ 84] = 0.7435348641;  CURVE_OUT_V[ 84] = 3.231557399;
    CURVE_IN_V[ 85] = 0.7523864696;  CURVE_OUT_V[ 85] = 3.229140132;
    CURVE_IN_V[ 86] = 0.7612380752;  CURVE_OUT_V[ 86] = 3.226691628;
    CURVE_IN_V[ 87] = 0.7700896807;  CURVE_OUT_V[ 87] = 3.224211605;
    CURVE_IN_V[ 88] = 0.7789412862;  CURVE_OUT_V[ 88] = 3.221699759;
    CURVE_IN_V[ 89] = 0.7877928917;  CURVE_OUT_V[ 89] = 3.219155743;
    CURVE_IN_V[ 90] = 0.7966444972;  CURVE_OUT_V[ 90] = 3.2165792;
    CURVE_IN_V[ 91] = 0.8054961028;  CURVE_OUT_V[ 91] = 3.213969734;
    CURVE_IN_V[ 92] = 0.8143477083;  CURVE_OUT_V[ 92] = 3.211326923;
    CURVE_IN_V[ 93] = 0.8231993138;  CURVE_OUT_V[ 93] = 3.20865034;
    CURVE_IN_V[ 94] = 0.8320509194;  CURVE_OUT_V[ 94] = 3.20593952;
    CURVE_IN_V[ 95] = 0.8409025249;  CURVE_OUT_V[ 95] = 3.203193979;
    CURVE_IN_V[ 96] = 0.8497541304;  CURVE_OUT_V[ 96] = 3.200413216;
    CURVE_IN_V[ 97] = 0.8586057359;  CURVE_OUT_V[ 97] = 3.197596701;
    CURVE_IN_V[ 98] = 0.8674573414;  CURVE_OUT_V[ 98] = 3.194743883;
    CURVE_IN_V[ 99] = 0.876308947;  CURVE_OUT_V[ 99] = 3.1918542;
    CURVE_IN_V[100] = 0.8851605525;  CURVE_OUT_V[100] = 3.188927062;
    CURVE_IN_V[101] = 0.894012158;  CURVE_OUT_V[101] = 3.185961846;
    CURVE_IN_V[102] = 0.9028637636;  CURVE_OUT_V[102] = 3.182957907;
    CURVE_IN_V[103] = 0.9117153691;  CURVE_OUT_V[103] = 3.179914593;
    CURVE_IN_V[104] = 0.9205669746;  CURVE_OUT_V[104] = 3.176831213;
    CURVE_IN_V[105] = 0.9294185801;  CURVE_OUT_V[105] = 3.173707047;
    CURVE_IN_V[106] = 0.9382701856;  CURVE_OUT_V[106] = 3.170541355;
    CURVE_IN_V[107] = 0.9471217912;  CURVE_OUT_V[107] = 3.167333364;
    CURVE_IN_V[108] = 0.9559733967;  CURVE_OUT_V[108] = 3.164082276;
    CURVE_IN_V[109] = 0.9648250022;  CURVE_OUT_V[109] = 3.160787249;
    CURVE_IN_V[110] = 0.9736766078;  CURVE_OUT_V[110] = 3.157447424;
    CURVE_IN_V[111] = 0.9825282133;  CURVE_OUT_V[111] = 3.1540619;
    CURVE_IN_V[112] = 0.9913798188;  CURVE_OUT_V[112] = 3.150629744;
    CURVE_IN_V[113] = 1.000231424;  CURVE_OUT_V[113] = 3.147149982;
    CURVE_IN_V[114] = 1.00908303;  CURVE_OUT_V[114] = 3.143621598;
    CURVE_IN_V[115] = 1.017934635;  CURVE_OUT_V[115] = 3.140043544;
    CURVE_IN_V[116] = 1.026786241;  CURVE_OUT_V[116] = 3.136414712;
    CURVE_IN_V[117] = 1.035637846;  CURVE_OUT_V[117] = 3.13273397;
    CURVE_IN_V[118] = 1.044489452;  CURVE_OUT_V[118] = 3.129000116;
    CURVE_IN_V[119] = 1.053341057;  CURVE_OUT_V[119] = 3.125211913;
    CURVE_IN_V[120] = 1.062192663;  CURVE_OUT_V[120] = 3.121368064;
    CURVE_IN_V[121] = 1.071044269;  CURVE_OUT_V[121] = 3.117467214;
    CURVE_IN_V[122] = 1.079895874;  CURVE_OUT_V[122] = 3.113507952;
    CURVE_IN_V[123] = 1.08874748;  CURVE_OUT_V[123] = 3.109488813;
    CURVE_IN_V[124] = 1.097599085;  CURVE_OUT_V[124] = 3.105408251;
    CURVE_IN_V[125] = 1.106450691;  CURVE_OUT_V[125] = 3.101264645;
    CURVE_IN_V[126] = 1.115302296;  CURVE_OUT_V[126] = 3.097056324;
    CURVE_IN_V[127] = 1.124153902;  CURVE_OUT_V[127] = 3.092781526;
    CURVE_IN_V[128] = 1.133005507;  CURVE_OUT_V[128] = 3.088438406;
    CURVE_IN_V[129] = 1.141857113;  CURVE_OUT_V[129] = 3.084025024;
    CURVE_IN_V[130] = 1.150708718;  CURVE_OUT_V[130] = 3.079539351;
    CURVE_IN_V[131] = 1.159560324;  CURVE_OUT_V[131] = 3.074979273;
    CURVE_IN_V[132] = 1.168411929;  CURVE_OUT_V[132] = 3.07034255;
    CURVE_IN_V[133] = 1.177263535;  CURVE_OUT_V[133] = 3.065626842;
    CURVE_IN_V[134] = 1.18611514;  CURVE_OUT_V[134] = 3.060829681;
    CURVE_IN_V[135] = 1.194966746;  CURVE_OUT_V[135] = 3.055948479;
    CURVE_IN_V[136] = 1.203818351;  CURVE_OUT_V[136] = 3.050980505;
    CURVE_IN_V[137] = 1.212669957;  CURVE_OUT_V[137] = 3.045922889;
    CURVE_IN_V[138] = 1.221521562;  CURVE_OUT_V[138] = 3.040772601;
    CURVE_IN_V[139] = 1.230373168;  CURVE_OUT_V[139] = 3.035526444;
    CURVE_IN_V[140] = 1.239224774;  CURVE_OUT_V[140] = 3.030181033;
    CURVE_IN_V[141] = 1.248076379;  CURVE_OUT_V[141] = 3.02473279;
    CURVE_IN_V[142] = 1.256927985;  CURVE_OUT_V[142] = 3.019177938;
    CURVE_IN_V[143] = 1.26577959;  CURVE_OUT_V[143] = 3.013512471;
    CURVE_IN_V[144] = 1.274631196;  CURVE_OUT_V[144] = 3.007732134;
    CURVE_IN_V[145] = 1.283482801;  CURVE_OUT_V[145] = 3.001832407;
    CURVE_IN_V[146] = 1.292334407;  CURVE_OUT_V[146] = 2.995808492;
    CURVE_IN_V[147] = 1.301186012;  CURVE_OUT_V[147] = 2.989655264;
    CURVE_IN_V[148] = 1.310037618;  CURVE_OUT_V[148] = 2.983367272;
    CURVE_IN_V[149] = 1.318889223;  CURVE_OUT_V[149] = 2.976938689;
    CURVE_IN_V[150] = 1.327740829;  CURVE_OUT_V[150] = 2.970363285;
    CURVE_IN_V[151] = 1.336592434;  CURVE_OUT_V[151] = 2.963634379;
    CURVE_IN_V[152] = 1.34544404;  CURVE_OUT_V[152] = 2.956744804;
    CURVE_IN_V[153] = 1.354295645;  CURVE_OUT_V[153] = 2.949686858;
    CURVE_IN_V[154] = 1.363147251;  CURVE_OUT_V[154] = 2.942452245;
    CURVE_IN_V[155] = 1.371998856;  CURVE_OUT_V[155] = 2.935031999;
    CURVE_IN_V[156] = 1.380850462;  CURVE_OUT_V[156] = 2.927416434;
    CURVE_IN_V[157] = 1.389702067;  CURVE_OUT_V[157] = 2.919595039;
    CURVE_IN_V[158] = 1.398553673;  CURVE_OUT_V[158] = 2.911556393;
    CURVE_IN_V[159] = 1.407405278;  CURVE_OUT_V[159] = 2.903288048;
    CURVE_IN_V[160] = 1.416256884;  CURVE_OUT_V[160] = 2.894776398;
    CURVE_IN_V[161] = 1.42510849;  CURVE_OUT_V[161] = 2.886006536;
    CURVE_IN_V[162] = 1.433960095;  CURVE_OUT_V[162] = 2.876962057;
    CURVE_IN_V[163] = 1.442811701;  CURVE_OUT_V[163] = 2.867624858;
    CURVE_IN_V[164] = 1.451663306;  CURVE_OUT_V[164] = 2.8579749;
    CURVE_IN_V[165] = 1.460514912;  CURVE_OUT_V[165] = 2.847989885;
    CURVE_IN_V[166] = 1.469366517;  CURVE_OUT_V[166] = 2.837644901;
    CURVE_IN_V[167] = 1.478218123;  CURVE_OUT_V[167] = 2.826911988;
    CURVE_IN_V[168] = 1.487069728;  CURVE_OUT_V[168] = 2.8157596;
    CURVE_IN_V[169] = 1.495921334;  CURVE_OUT_V[169] = 2.804151935;
    CURVE_IN_V[170] = 1.504772939;  CURVE_OUT_V[170] = 2.792048103;
    CURVE_IN_V[171] = 1.513624545;  CURVE_OUT_V[171] = 2.779401087;
    CURVE_IN_V[172] = 1.52247615;  CURVE_OUT_V[172] = 2.7661564;
    CURVE_IN_V[173] = 1.531327756;  CURVE_OUT_V[173] = 2.752250369;
    CURVE_IN_V[174] = 1.540179361;  CURVE_OUT_V[174] = 2.737607863;
    CURVE_IN_V[175] = 1.549030967;  CURVE_OUT_V[175] = 2.722139291;
    CURVE_IN_V[176] = 1.557882572;  CURVE_OUT_V[176] = 2.705736539;
    CURVE_IN_V[177] = 1.566734178;  CURVE_OUT_V[177] = 2.688267395;
    CURVE_IN_V[178] = 1.575585783;  CURVE_OUT_V[178] = 2.669567758;
    CURVE_IN_V[179] = 1.584437389;  CURVE_OUT_V[179] = 2.649430581;
    CURVE_IN_V[180] = 1.593288994;  CURVE_OUT_V[180] = 2.627590097;
    CURVE_IN_V[181] = 1.6021406;  CURVE_OUT_V[181] = 2.603699346;
    CURVE_IN_V[182] = 1.610992206;  CURVE_OUT_V[182] = 2.577299482;
    CURVE_IN_V[183] = 1.619843811;  CURVE_OUT_V[183] = 2.547783777;
    CURVE_IN_V[184] = 1.628695417;  CURVE_OUT_V[184] = 2.514376914;
    CURVE_IN_V[185] = 1.637547022;  CURVE_OUT_V[185] = 2.476195423;
    CURVE_IN_V[186] = 1.646398628;  CURVE_OUT_V[186] = 2.432493529;
    CURVE_IN_V[187] = 1.655250233;  CURVE_OUT_V[187] = 2.383041645;
    CURVE_IN_V[188] = 1.664101839;  CURVE_OUT_V[188] = 2.328257634;
    CURVE_IN_V[189] = 1.672953444;  CURVE_OUT_V[189] = 2.26890575;
    CURVE_IN_V[190] = 1.68180505;  CURVE_OUT_V[190] = 2.205742441;
    CURVE_IN_V[191] = 1.690656655;  CURVE_OUT_V[191] = 2.139404529;
    CURVE_IN_V[192] = 1.699508261;  CURVE_OUT_V[192] = 2.070441816;
    CURVE_IN_V[193] = 1.708359866;  CURVE_OUT_V[193] = 1.999360454;
    CURVE_IN_V[194] = 1.717211472;  CURVE_OUT_V[194] = 1.926645922;
    CURVE_IN_V[195] = 1.726063077;  CURVE_OUT_V[195] = 1.852772182;
    CURVE_IN_V[196] = 1.734914683;  CURVE_OUT_V[196] = 1.778204901;
    CURVE_IN_V[197] = 1.743766288;  CURVE_OUT_V[197] = 1.703402782;
    CURVE_IN_V[198] = 1.752617894;  CURVE_OUT_V[198] = 1.628818415;
    CURVE_IN_V[199] = 1.761469499;  CURVE_OUT_V[199] = 1.554898691;
    CURVE_IN_V[200] = 1.770321105;  CURVE_OUT_V[200] = 1.4820843;
    CURVE_IN_V[201] = 1.779172711;  CURVE_OUT_V[201] = 1.410807662;
    CURVE_IN_V[202] = 1.788024316;  CURVE_OUT_V[202] = 1.341488553;
    CURVE_IN_V[203] = 1.796875922;  CURVE_OUT_V[203] = 1.274526935;
    CURVE_IN_V[204] = 1.805727527;  CURVE_OUT_V[204] = 1.210292942;
    CURVE_IN_V[205] = 1.814579133;  CURVE_OUT_V[205] = 1.149114555;
    CURVE_IN_V[206] = 1.823430738;  CURVE_OUT_V[206] = 1.09126425;
    CURVE_IN_V[207] = 1.832282344;  CURVE_OUT_V[207] = 1.036946756;
    CURVE_IN_V[208] = 1.841133949;  CURVE_OUT_V[208] = 0.9862905159;
    CURVE_IN_V[209] = 1.849985555;  CURVE_OUT_V[209] = 0.9393451561;
    CURVE_IN_V[210] = 1.85883716;  CURVE_OUT_V[210] = 0.8960851096;
    CURVE_IN_V[211] = 1.867688766;  CURVE_OUT_V[211] = 0.8564145699;
    CURVE_IN_V[212] = 1.876540371;  CURVE_OUT_V[212] = 0.8201657871;
    CURVE_IN_V[213] = 1.885391977;  CURVE_OUT_V[213] = 0.7870921857;
    CURVE_IN_V[214] = 1.894243582;  CURVE_OUT_V[214] = 0.7568753828;
    CURVE_IN_V[215] = 1.903095188;  CURVE_OUT_V[215] = 0.7291594386;
    CURVE_IN_V[216] = 1.911946793;  CURVE_OUT_V[216] = 0.7035962658;
    CURVE_IN_V[217] = 1.920798399;  CURVE_OUT_V[217] = 0.6798768972;
    CURVE_IN_V[218] = 1.929650004;  CURVE_OUT_V[218] = 0.6577417627;
    CURVE_IN_V[219] = 1.93850161;  CURVE_OUT_V[219] = 0.6369778358;
    CURVE_IN_V[220] = 1.947353216;  CURVE_OUT_V[220] = 0.6174111417;
    CURVE_IN_V[221] = 1.956204821;  CURVE_OUT_V[221] = 0.5988989926;
    CURVE_IN_V[222] = 1.965056427;  CURVE_OUT_V[222] = 0.5813233997;
    CURVE_IN_V[223] = 1.973908032;  CURVE_OUT_V[223] = 0.5645858684;
    CURVE_IN_V[224] = 1.982759638;  CURVE_OUT_V[224] = 0.5486033875;
    CURVE_IN_V[225] = 1.991611243;  CURVE_OUT_V[225] = 0.5333053501;
    CURVE_IN_V[226] = 2.000462849;  CURVE_OUT_V[226] = 0.5186311883;
    CURVE_IN_V[227] = 2.009314454;  CURVE_OUT_V[227] = 0.5045285354;
    CURVE_IN_V[228] = 2.01816606;  CURVE_OUT_V[228] = 0.4909517899;
    CURVE_IN_V[229] = 2.027017665;  CURVE_OUT_V[229] = 0.4778609795;
    CURVE_IN_V[230] = 2.035869271;  CURVE_OUT_V[230] = 0.4652208558;
    CURVE_IN_V[231] = 2.044720876;  CURVE_OUT_V[231] = 0.4530001656;
    CURVE_IN_V[232] = 2.053572482;  CURVE_OUT_V[232] = 0.4411710567;
    CURVE_IN_V[233] = 2.062424087;  CURVE_OUT_V[233] = 0.4297085943;
    CURVE_IN_V[234] = 2.071275693;  CURVE_OUT_V[234] = 0.4185903597;
    CURVE_IN_V[235] = 2.080127298;  CURVE_OUT_V[235] = 0.4077961164;
    CURVE_IN_V[236] = 2.088978904;  CURVE_OUT_V[236] = 0.3973075328;
    CURVE_IN_V[237] = 2.097830509;  CURVE_OUT_V[237] = 0.3871079461;
    CURVE_IN_V[238] = 2.106682115;  CURVE_OUT_V[238] = 0.3771821622;
    CURVE_IN_V[239] = 2.11553372;  CURVE_OUT_V[239] = 0.3675162885;
    CURVE_IN_V[240] = 2.124385326;  CURVE_OUT_V[240] = 0.358097586;
    CURVE_IN_V[241] = 2.133236932;  CURVE_OUT_V[241] = 0.3489143437;
    CURVE_IN_V[242] = 2.142088537;  CURVE_OUT_V[242] = 0.3399557722;
    CURVE_IN_V[243] = 2.150940143;  CURVE_OUT_V[243] = 0.3312119085;
    CURVE_IN_V[244] = 2.159791748;  CURVE_OUT_V[244] = 0.3226735316;
    CURVE_IN_V[245] = 2.168643354;  CURVE_OUT_V[245] = 0.3143320945;
    CURVE_IN_V[246] = 2.177494959;  CURVE_OUT_V[246] = 0.3061796583;
    CURVE_IN_V[247] = 2.186346565;  CURVE_OUT_V[247] = 0.2982088351;
    CURVE_IN_V[248] = 2.19519817;  CURVE_OUT_V[248] = 0.2904127421;
    CURVE_IN_V[249] = 2.204049776;  CURVE_OUT_V[249] = 0.2827849542;
    CURVE_IN_V[250] = 2.212901381;  CURVE_OUT_V[250] = 0.2753194676;
    CURVE_IN_V[251] = 2.221752987;  CURVE_OUT_V[251] = 0.2680106637;
    CURVE_IN_V[252] = 2.230604592;  CURVE_OUT_V[252] = 0.2608532768;
    CURVE_IN_V[253] = 2.239456198;  CURVE_OUT_V[253] = 0.2538423683;
    CURVE_IN_V[254] = 2.248307803;  CURVE_OUT_V[254] = 0.2469733;
    CURVE_IN_V[255] = 2.257159409;  CURVE_OUT_V[255] = 0.240241713;
    CURVE_IN_V[256] = 2.266011014;  CURVE_OUT_V[256] = 0.2336435069;
    CURVE_IN_V[257] = 2.27486262;  CURVE_OUT_V[257] = 0.2271748205;
    CURVE_IN_V[258] = 2.283714225;  CURVE_OUT_V[258] = 0.2208320179;
    CURVE_IN_V[259] = 2.292565831;  CURVE_OUT_V[259] = 0.2146116744;
    CURVE_IN_V[260] = 2.301417436;  CURVE_OUT_V[260] = 0.2085105635;
    CURVE_IN_V[261] = 2.310269042;  CURVE_OUT_V[261] = 0.202525651;
    CURVE_IN_V[262] = 2.319120648;  CURVE_OUT_V[262] = 0.1966540867;
    CURVE_IN_V[263] = 2.327972253;  CURVE_OUT_V[263] = 0.1908932088;
    CURVE_IN_V[264] = 2.336823859;  CURVE_OUT_V[264] = 0.1852405537;
    CURVE_IN_V[265] = 2.345675464;  CURVE_OUT_V[265] = 0.1796938865;
    CURVE_IN_V[266] = 2.35452707;  CURVE_OUT_V[266] = 0.1742512691;
    CURVE_IN_V[267] = 2.363378675;  CURVE_OUT_V[267] = 0.1689111864;
    CURVE_IN_V[268] = 2.372230281;  CURVE_OUT_V[268] = 0.1636727245;
    CURVE_IN_V[269] = 2.381081886;  CURVE_OUT_V[269] = 0.1585355816;
    CURVE_IN_V[270] = 2.389933492;  CURVE_OUT_V[270] = 0.1534993436;
    CURVE_IN_V[271] = 2.398785097;  CURVE_OUT_V[271] = 0.1485621309;
    CURVE_IN_V[272] = 2.407636703;  CURVE_OUT_V[272] = 0.1437203742;
    CURVE_IN_V[273] = 2.416488308;  CURVE_OUT_V[273] = 0.1389702395;
    CURVE_IN_V[274] = 2.425339914;  CURVE_OUT_V[274] = 0.1343086458;
    CURVE_IN_V[275] = 2.434191519;  CURVE_OUT_V[275] = 0.1297332646;
    CURVE_IN_V[276] = 2.443043125;  CURVE_OUT_V[276] = 0.1252422561;
    CURVE_IN_V[277] = 2.45189473;  CURVE_OUT_V[277] = 0.1208340765;
    CURVE_IN_V[278] = 2.460746336;  CURVE_OUT_V[278] = 0.1165073758;
    CURVE_IN_V[279] = 2.469597941;  CURVE_OUT_V[279] = 0.1122609435;
    CURVE_IN_V[280] = 2.478449547;  CURVE_OUT_V[280] = 0.1080936793;
    CURVE_IN_V[281] = 2.487301153;  CURVE_OUT_V[281] = 0.1040045796;
    CURVE_IN_V[282] = 2.496152758;  CURVE_OUT_V[282] = 0.09999272807;
    CURVE_IN_V[283] = 2.505004364;  CURVE_OUT_V[283] = 0.0960572925;
    CURVE_IN_V[284] = 2.513855969;  CURVE_OUT_V[284] = 0.09219752197;
    CURVE_IN_V[285] = 2.522707575;  CURVE_OUT_V[285] = 0.08841274833;
    CURVE_IN_V[286] = 2.53155918;  CURVE_OUT_V[286] = 0.08470238657;
    CURVE_IN_V[287] = 2.540410786;  CURVE_OUT_V[287] = 0.08106593756;
    CURVE_IN_V[288] = 2.549262391;  CURVE_OUT_V[288] = 0.07750299125;
    CURVE_IN_V[289] = 2.558113997;  CURVE_OUT_V[289] = 0.07401323065;
    CURVE_IN_V[290] = 2.566965602;  CURVE_OUT_V[290] = 0.07059643646;
    CURVE_IN_V[291] = 2.575817208;  CURVE_OUT_V[291] = 0.06725249231;
    CURVE_IN_V[292] = 2.584668813;  CURVE_OUT_V[292] = 0.06398139066;
    CURVE_IN_V[293] = 2.593520419;  CURVE_OUT_V[293] = 0.06078323867;
    CURVE_IN_V[294] = 2.602372024;  CURVE_OUT_V[294] = 0.0576582652;
    CURVE_IN_V[295] = 2.61122363;  CURVE_OUT_V[295] = 0.05460682678;
    CURVE_IN_V[296] = 2.620075235;  CURVE_OUT_V[296] = 0.05162941423;
    CURVE_IN_V[297] = 2.628926841;  CURVE_OUT_V[297] = 0.04872665856;
    CURVE_IN_V[298] = 2.637778446;  CURVE_OUT_V[298] = 0.04589933604;
    CURVE_IN_V[299] = 2.646630052;  CURVE_OUT_V[299] = 0.04314837215;
    CURVE_IN_V[300] = 2.655481658;  CURVE_OUT_V[300] = 0.04047484357;
    CURVE_IN_V[301] = 2.664333263;  CURVE_OUT_V[301] = 0.03787997749;
    CURVE_IN_V[302] = 2.673184869;  CURVE_OUT_V[302] = 0.03536514855;
    CURVE_IN_V[303] = 2.682036474;  CURVE_OUT_V[303] = 0.03293187119;
    CURVE_IN_V[304] = 2.69088808;  CURVE_OUT_V[304] = 0.03058178708;
    CURVE_IN_V[305] = 2.699739685;  CURVE_OUT_V[305] = 0.02831664734;
    CURVE_IN_V[306] = 2.708591291;  CURVE_OUT_V[306] = 0.02613828788;
    CURVE_IN_V[307] = 2.717442896;  CURVE_OUT_V[307] = 0.02404859699;
    CURVE_IN_V[308] = 2.726294502;  CURVE_OUT_V[308] = 0.02204947516;
    CURVE_IN_V[309] = 2.735146107;  CURVE_OUT_V[309] = 0.02014278622;
    CURVE_IN_V[310] = 2.743997713;  CURVE_OUT_V[310] = 0.01833029926;
    CURVE_IN_V[311] = 2.752849318;  CURVE_OUT_V[311] = 0.0166136233;
    CURVE_IN_V[312] = 2.761700924;  CURVE_OUT_V[312] = 0.01499413382;
    CURVE_IN_V[313] = 2.770552529;  CURVE_OUT_V[313] = 0.01347289427;
    CURVE_IN_V[314] = 2.779404135;  CURVE_OUT_V[314] = 0.01205057513;
    CURVE_IN_V[315] = 2.78825574;  CURVE_OUT_V[315] = 0.01072737318;
    CURVE_IN_V[316] = 2.797107346;  CURVE_OUT_V[316] = 0.009502936235;
    CURVE_IN_V[317] = 2.805958951;  CURVE_OUT_V[317] = 0.008376297516;
    CURVE_IN_V[318] = 2.814810557;  CURVE_OUT_V[318] = 0.007345824984;
    CURVE_IN_V[319] = 2.823662162;  CURVE_OUT_V[319] = 0.00640919074;
    CURVE_IN_V[320] = 2.832513768;  CURVE_OUT_V[320] = 0.005563364686;
    CURVE_IN_V[321] = 2.841365374;  CURVE_OUT_V[321] = 0.004804635514;
    CURVE_IN_V[322] = 2.850216979;  CURVE_OUT_V[322] = 0.004128660476;
    CURVE_IN_V[323] = 2.859068585;  CURVE_OUT_V[323] = 0.003530543027;
    CURVE_IN_V[324] = 2.86792019;  CURVE_OUT_V[324] = 0.003004935287;
    CURVE_IN_V[325] = 2.876771796;  CURVE_OUT_V[325] = 0.002546159867;
    CURVE_IN_V[326] = 2.885623401;  CURVE_OUT_V[326] = 0.002148343936;
    CURVE_IN_V[327] = 2.894475007;  CURVE_OUT_V[327] = 0.001805557012;
    CURVE_IN_V[328] = 2.903326612;  CURVE_OUT_V[328] = 0.001511943997;
    CURVE_IN_V[329] = 2.912178218;  CURVE_OUT_V[329] = 0.001261845317;
    CURVE_IN_V[330] = 2.921029823;  CURVE_OUT_V[330] = 0.001049897945;
    CURVE_IN_V[331] = 2.929881429;  CURVE_OUT_V[331] = 0.0008711129036;
    CURVE_IN_V[332] = 2.938733034;  CURVE_OUT_V[332] = 0.0007209276317;
    CURVE_IN_V[333] = 2.94758464;  CURVE_OUT_V[333] = 0.0005952337728;
    CURVE_IN_V[334] = 2.956436245;  CURVE_OUT_V[334] = 0.0004903830277;
    CURVE_IN_V[335] = 2.965287851;  CURVE_OUT_V[335] = 0.0004031750056;
    CURVE_IN_V[336] = 2.974139456;  CURVE_OUT_V[336] = 0.0003308316824;
    CURVE_IN_V[337] = 2.982991062;  CURVE_OUT_V[337] = 0.0002709630365;
    CURVE_IN_V[338] = 2.991842667;  CURVE_OUT_V[338] = 0.0002215279636;
    CURVE_IN_V[339] = 3.000694273;  CURVE_OUT_V[339] = 0.0001807937768;
    CURVE_IN_V[340] = 3.009545878;  CURVE_OUT_V[340] = 0.0001472967085;
    CURVE_IN_V[341] = 3.018397484;  CURVE_OUT_V[341] = 0.0001198050031;
    CURVE_IN_V[342] = 3.02724909;  CURVE_OUT_V[342] = 9.728546998e-05;
    CURVE_IN_V[343] = 3.036100695;  CURVE_OUT_V[343] = 7.887383531e-05;
    CURVE_IN_V[344] = 3.044952301;  CURVE_OUT_V[344] = 6.384888929e-05;
    CURVE_IN_V[345] = 3.053803906;  CURVE_OUT_V[345] = 5.16101753e-05;
    CURVE_IN_V[346] = 3.062655512;  CURVE_OUT_V[346] = 4.16588882e-05;
    CURVE_IN_V[347] = 3.071507117;  CURVE_OUT_V[347] = 3.358159389e-05;
    CURVE_IN_V[348] = 3.080358723;  CURVE_OUT_V[348] = 2.703639916e-05;
    CURVE_IN_V[349] = 3.089210328;  CURVE_OUT_V[349] = 2.174122905e-05;
    CURVE_IN_V[350] = 3.098061934;  CURVE_OUT_V[350] = 1.746390871e-05;
    CURVE_IN_V[351] = 3.106913539;  CURVE_OUT_V[351] = 1.401378733e-05;
    CURVE_IN_V[352] = 3.115765145;  CURVE_OUT_V[352] = 1.1234679e-05;
    CURVE_IN_V[353] = 3.12461675;  CURVE_OUT_V[353] = 8.998926967e-06;
    CURVE_IN_V[354] = 3.133468356;  CURVE_OUT_V[354] = 7.202425955e-06;
    CURVE_IN_V[355] = 3.142319961;  CURVE_OUT_V[355] = 5.760459721e-06;
    CURVE_IN_V[356] = 3.151171567;  CURVE_OUT_V[356] = 4.604231402e-06;
    CURVE_IN_V[357] = 3.160023172;  CURVE_OUT_V[357] = 3.677980319e-06;
    CURVE_IN_V[358] = 3.168874778;  CURVE_OUT_V[358] = 2.93659409e-06;
    CURVE_IN_V[359] = 3.177726383;  CURVE_OUT_V[359] = 2.343637113e-06;
    CURVE_IN_V[360] = 3.186577989;  CURVE_OUT_V[360] = 1.86972813e-06;
    CURVE_IN_V[361] = 3.195429595;  CURVE_OUT_V[361] = 1.491208845e-06;
    CURVE_IN_V[362] = 3.2042812;  CURVE_OUT_V[362] = 1.189054692e-06;
    CURVE_IN_V[363] = 3.213132806;  CURVE_OUT_V[363] = 9.479860101e-07;
    CURVE_IN_V[364] = 3.221984411;  CURVE_OUT_V[364] = 7.557446044e-07;
    CURVE_IN_V[365] = 3.230836017;  CURVE_OUT_V[365] = 6.025062835e-07;
    CURVE_IN_V[366] = 3.239687622;  CURVE_OUT_V[366] = 4.804048387e-07;
    CURVE_IN_V[367] = 3.248539228;  CURVE_OUT_V[367] = 3.831470942e-07;
    CURVE_IN_V[368] = 3.257390833;  CURVE_OUT_V[368] = 3.057021544e-07;
    CURVE_IN_V[369] = 3.266242439;  CURVE_OUT_V[369] = 2.440509685e-07;
    CURVE_IN_V[370] = 3.275094044;  CURVE_OUT_V[370] = 1.949848e-07;
    CURVE_IN_V[371] = 3.28394565;  CURVE_OUT_V[371] = 1.55943273e-07;
    CURVE_IN_V[372] = 3.292797255;  CURVE_OUT_V[372] = 1.248843838e-07;
    CURVE_IN_V[373] = 3.301648861;  CURVE_OUT_V[373] = 1.001802799e-07;
    CURVE_IN_V[374] = 3.310500466;  CURVE_OUT_V[374] = 8.053378119e-08;
    CURVE_IN_V[375] = 3.319352072;  CURVE_OUT_V[375] = 6.491158671e-08;
    CURVE_IN_V[376] = 3.328203677;  CURVE_OUT_V[376] = 5.249085553e-08;
    CURVE_IN_V[377] = 3.337055283;  CURVE_OUT_V[377] = 4.261653086e-08;
    CURVE_IN_V[378] = 3.345906888;  CURVE_OUT_V[378] = 3.476726215e-08;
    CURVE_IN_V[379] = 3.354758494;  CURVE_OUT_V[379] = 2.852820877e-08;
    CURVE_IN_V[380] = 3.3636101;  CURVE_OUT_V[380] = 2.356934827e-08;
    CURVE_IN_V[381] = 3.372461705;  CURVE_OUT_V[381] = 1.962818315e-08;
    CURVE_IN_V[382] = 3.381313311;  CURVE_OUT_V[382] = 1.649595733e-08;
    CURVE_IN_V[383] = 3.390164916;  CURVE_OUT_V[383] = 1.400667954e-08;
    CURVE_IN_V[384] = 3.399016522;  CURVE_OUT_V[384] = 1.202837879e-08;
    CURVE_IN_V[385] = 3.407868127;  CURVE_OUT_V[385] = 1.045614442e-08;
    CURVE_IN_V[386] = 3.416719733;  CURVE_OUT_V[386] = 9.206584893e-09;
    CURVE_IN_V[387] = 3.425571338;  CURVE_OUT_V[387] = 8.213421828e-09;
    CURVE_IN_V[388] = 3.434422944;  CURVE_OUT_V[388] = 7.423980511e-09;
    CURVE_IN_V[389] = 3.443274549;  CURVE_OUT_V[389] = 6.796401797e-09;
    CURVE_IN_V[390] = 3.452126155;  CURVE_OUT_V[390] = 6.297423266e-09;
    CURVE_IN_V[391] = 3.46097776;  CURVE_OUT_V[391] = 5.900614559e-09;
    CURVE_IN_V[392] = 3.469829366;  CURVE_OUT_V[392] = 5.584976392e-09;
    CURVE_IN_V[393] = 3.478680971;  CURVE_OUT_V[393] = 5.333823582e-09;
    CURVE_IN_V[394] = 3.487532577;  CURVE_OUT_V[394] = 5.133901463e-09;
    CURVE_IN_V[395] = 3.496384182;  CURVE_OUT_V[395] = 4.974678787e-09;
    CURVE_IN_V[396] = 3.505235788;  CURVE_OUT_V[396] = 4.847789378e-09;
    CURVE_IN_V[397] = 3.514087393;  CURVE_OUT_V[397] = 4.746587191e-09;
    CURVE_IN_V[398] = 3.522938999;  CURVE_OUT_V[398] = 4.665792886e-09;
    CURVE_IN_V[399] = 3.531790604;  CURVE_OUT_V[399] = 4.60121236e-09;
    CURVE_IN_V[400] = 3.54064221;  CURVE_OUT_V[400] = 4.54951406e-09;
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
//         and back by a ramp of 272.2 ps 10%-90%, as (charge in on the rise -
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
//         (932.3 ps, the longest edge in the table). The DC transfer is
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
//         is 12.2 ps linear in load and 48.6 ps linear in log(load). Outside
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
