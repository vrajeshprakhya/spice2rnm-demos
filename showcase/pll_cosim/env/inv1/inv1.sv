`timescale 1fs/1fs
// inv1: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 338 ps rising, 222.1 ps falling), 0.5x..2x.
// Load: C_LOAD_F, default 40.68 fF measured in the parent netlist (see NOTE 2).
// Supply, ground and body pins are declared but not read (see NOTE 3).
// Time: purely event-driven (10 PWL segments, max deviation 0.477% <= 0.5% of swing, exact T_PD at 50%) (see NOTE 1).

module inv1 #(
  parameter real C_LOAD_F = 4.068e-14  // F, output load (see NOTE 1)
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
  localparam real V_THRESHOLD = 1.750098501;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999946;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 4.57378146e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999732;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.828992992;  // V, 10%-90% of the characterized input range, 0.0..3.53624124 V

  // Edge timing by input slew (see NOTE 5)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;            // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;   // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 8.450286517e-10;  // s, longest input-event gap read as one ramp (see NOTE 6)
  localparam real T_QUIET_S       = 9.367559063e-10;  // s, settle delay for a change that does not cross (see NOTE 7)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Load axis (see NOTE 8)
  localparam int  N_LOAD    = 5;  // table entries

  // Slew x load tables, set by their initializers and never written (see NOTE 9)
  real SLEW_S [0:N_SLEW-1] = '{1.110292267e-10, 1.744087789e-10, 2.739677028e-10, 4.303585096e-10, 6.760229214e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 2.034e-14, 4.068e-14, 8.136e-14, 1.627e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.391739176e-11, 3.933507946e-11, 4.548502672e-11, 5.234359415e-11, 5.980323647e-11},
    '{6.636914928e-11, 7.855367061e-11, 9.329604563e-11, 1.103988752e-10, 1.299638321e-10},
    '{9.093711407e-11, 1.063442825e-10, 1.265839347e-10, 1.511432779e-10, 1.797123319e-10},
    '{1.404670216e-10, 1.551509823e-10, 1.793173554e-10, 2.141101601e-10, 2.566522502e-10},
    '{2.40196989e-10, 2.541536658e-10, 2.770276621e-10, 3.145591098e-10, 3.735380971e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.121987701e-11, 4.570623105e-11, 5.145953541e-11, 5.823783646e-11, 6.58435147e-11},
    '{8.938011087e-11, 9.882069295e-11, 1.100280526e-10, 1.249439878e-10, 1.436791803e-10},
    '{1.338343366e-10, 1.429292446e-10, 1.584686687e-10, 1.775531412e-10, 2.025298793e-10},
    '{2.234653418e-10, 2.313488616e-10, 2.456316662e-10, 2.708861218e-10, 3.043601589e-10},
    '{4.03153426e-10, 4.100855147e-10, 4.224045738e-10, 4.443553467e-10, 4.830318956e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.456838692e-11, 3.294466514e-11, 4.491078362e-11, 6.194910692e-11, 8.642921186e-11},
    '{4.411160994e-11, 5.355618192e-11, 6.875174632e-11, 9.125213178e-11, 1.232830941e-10},
    '{6.699417818e-11, 7.338715311e-11, 8.756524763e-11, 1.117944253e-10, 1.478189596e-10},
    '{1.181786733e-10, 1.203038683e-10, 1.289019812e-10, 1.493134694e-10, 1.875260657e-10},
    '{2.24546905e-10, 2.245473131e-10, 2.259865805e-10, 2.36347712e-10, 2.643290739e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.916042601e-11, 3.556361297e-11, 4.610706117e-11, 6.190001318e-11, 8.489297743e-11},
    '{6.919392989e-11, 7.560502502e-11, 8.786911836e-11, 1.052213978e-10, 1.331634514e-10},
    '{1.131789679e-10, 1.17062273e-10, 1.265210051e-10, 1.452087864e-10, 1.733552456e-10},
    '{2.060577829e-10, 2.061242824e-10, 2.108189891e-10, 2.24046237e-10, 2.514646106e-10},
    '{3.922514297e-10, 3.922516208e-10, 3.922516447e-10, 3.962994269e-10, 4.136602948e-10}};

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
  localparam real DOMAIN_HI  = 3.53624124;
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
    CURVE_IN_V[  1] = 0.0088406031;  CURVE_OUT_V[  1] = 3.29999933;
    CURVE_IN_V[  2] = 0.0176812062;  CURVE_OUT_V[  2] = 3.299999161;
    CURVE_IN_V[  3] = 0.0265218093;  CURVE_OUT_V[  3] = 3.299998952;
    CURVE_IN_V[  4] = 0.0353624124;  CURVE_OUT_V[  4] = 3.299998703;
    CURVE_IN_V[  5] = 0.0442030155;  CURVE_OUT_V[  5] = 3.299998384;
    CURVE_IN_V[  6] = 0.0530436186;  CURVE_OUT_V[  6] = 3.299997986;
    CURVE_IN_V[  7] = 0.0618842217;  CURVE_OUT_V[  7] = 3.299997499;
    CURVE_IN_V[  8] = 0.0707248248;  CURVE_OUT_V[  8] = 3.299996882;
    CURVE_IN_V[  9] = 0.0795654279;  CURVE_OUT_V[  9] = 3.299996127;
    CURVE_IN_V[ 10] = 0.088406031;  CURVE_OUT_V[ 10] = 3.299995194;
    CURVE_IN_V[ 11] = 0.0972466341;  CURVE_OUT_V[ 11] = 3.299994032;
    CURVE_IN_V[ 12] = 0.1060872372;  CURVE_OUT_V[ 12] = 3.299992593;
    CURVE_IN_V[ 13] = 0.1149278403;  CURVE_OUT_V[ 13] = 3.299990818;
    CURVE_IN_V[ 14] = 0.1237684434;  CURVE_OUT_V[ 14] = 3.299988618;
    CURVE_IN_V[ 15] = 0.1326090465;  CURVE_OUT_V[ 15] = 3.299985912;
    CURVE_IN_V[ 16] = 0.1414496496;  CURVE_OUT_V[ 16] = 3.299982575;
    CURVE_IN_V[ 17] = 0.1502902527;  CURVE_OUT_V[ 17] = 3.299978466;
    CURVE_IN_V[ 18] = 0.1591308558;  CURVE_OUT_V[ 18] = 3.29997341;
    CURVE_IN_V[ 19] = 0.1679714589;  CURVE_OUT_V[ 19] = 3.299967217;
    CURVE_IN_V[ 20] = 0.176812062;  CURVE_OUT_V[ 20] = 3.299959624;
    CURVE_IN_V[ 21] = 0.1856526651;  CURVE_OUT_V[ 21] = 3.299950333;
    CURVE_IN_V[ 22] = 0.1944932682;  CURVE_OUT_V[ 22] = 3.299938991;
    CURVE_IN_V[ 23] = 0.2033338713;  CURVE_OUT_V[ 23] = 3.299925165;
    CURVE_IN_V[ 24] = 0.2121744744;  CURVE_OUT_V[ 24] = 3.299908342;
    CURVE_IN_V[ 25] = 0.2210150775;  CURVE_OUT_V[ 25] = 3.299887914;
    CURVE_IN_V[ 26] = 0.2298556806;  CURVE_OUT_V[ 26] = 3.299863142;
    CURVE_IN_V[ 27] = 0.2386962837;  CURVE_OUT_V[ 27] = 3.29983319;
    CURVE_IN_V[ 28] = 0.2475368868;  CURVE_OUT_V[ 28] = 3.299797028;
    CURVE_IN_V[ 29] = 0.2563774899;  CURVE_OUT_V[ 29] = 3.299753465;
    CURVE_IN_V[ 30] = 0.265218093;  CURVE_OUT_V[ 30] = 3.299701105;
    CURVE_IN_V[ 31] = 0.2740586961;  CURVE_OUT_V[ 31] = 3.299638338;
    CURVE_IN_V[ 32] = 0.2828992992;  CURVE_OUT_V[ 32] = 3.299563259;
    CURVE_IN_V[ 33] = 0.2917399023;  CURVE_OUT_V[ 33] = 3.299473704;
    CURVE_IN_V[ 34] = 0.3005805054;  CURVE_OUT_V[ 34] = 3.299367197;
    CURVE_IN_V[ 35] = 0.3094211085;  CURVE_OUT_V[ 35] = 3.299240935;
    CURVE_IN_V[ 36] = 0.3182617116;  CURVE_OUT_V[ 36] = 3.299091781;
    CURVE_IN_V[ 37] = 0.3271023147;  CURVE_OUT_V[ 37] = 3.298916278;
    CURVE_IN_V[ 38] = 0.3359429178;  CURVE_OUT_V[ 38] = 3.298710662;
    CURVE_IN_V[ 39] = 0.3447835209;  CURVE_OUT_V[ 39] = 3.298470898;
    CURVE_IN_V[ 40] = 0.353624124;  CURVE_OUT_V[ 40] = 3.298192755;
    CURVE_IN_V[ 41] = 0.3624647271;  CURVE_OUT_V[ 41] = 3.29787186;
    CURVE_IN_V[ 42] = 0.3713053302;  CURVE_OUT_V[ 42] = 3.297503817;
    CURVE_IN_V[ 43] = 0.3801459333;  CURVE_OUT_V[ 43] = 3.297084319;
    CURVE_IN_V[ 44] = 0.3889865364;  CURVE_OUT_V[ 44] = 3.296609237;
    CURVE_IN_V[ 45] = 0.3978271395;  CURVE_OUT_V[ 45] = 3.296074747;
    CURVE_IN_V[ 46] = 0.4066677426;  CURVE_OUT_V[ 46] = 3.295477481;
    CURVE_IN_V[ 47] = 0.4155083457;  CURVE_OUT_V[ 47] = 3.294814539;
    CURVE_IN_V[ 48] = 0.4243489488;  CURVE_OUT_V[ 48] = 3.294083655;
    CURVE_IN_V[ 49] = 0.4331895519;  CURVE_OUT_V[ 49] = 3.293283169;
    CURVE_IN_V[ 50] = 0.442030155;  CURVE_OUT_V[ 50] = 3.292412097;
    CURVE_IN_V[ 51] = 0.4508707581;  CURVE_OUT_V[ 51] = 3.291470087;
    CURVE_IN_V[ 52] = 0.4597113612;  CURVE_OUT_V[ 52] = 3.290457434;
    CURVE_IN_V[ 53] = 0.4685519643;  CURVE_OUT_V[ 53] = 3.289374966;
    CURVE_IN_V[ 54] = 0.4773925674;  CURVE_OUT_V[ 54] = 3.288224027;
    CURVE_IN_V[ 55] = 0.4862331705;  CURVE_OUT_V[ 55] = 3.287006379;
    CURVE_IN_V[ 56] = 0.4950737736;  CURVE_OUT_V[ 56] = 3.285724106;
    CURVE_IN_V[ 57] = 0.5039143767;  CURVE_OUT_V[ 57] = 3.284379537;
    CURVE_IN_V[ 58] = 0.5127549798;  CURVE_OUT_V[ 58] = 3.282975179;
    CURVE_IN_V[ 59] = 0.5215955829;  CURVE_OUT_V[ 59] = 3.281513616;
    CURVE_IN_V[ 60] = 0.530436186;  CURVE_OUT_V[ 60] = 3.279997453;
    CURVE_IN_V[ 61] = 0.5392767891;  CURVE_OUT_V[ 61] = 3.278429259;
    CURVE_IN_V[ 62] = 0.5481173922;  CURVE_OUT_V[ 62] = 3.276811536;
    CURVE_IN_V[ 63] = 0.5569579953;  CURVE_OUT_V[ 63] = 3.275146657;
    CURVE_IN_V[ 64] = 0.5657985984;  CURVE_OUT_V[ 64] = 3.273436856;
    CURVE_IN_V[ 65] = 0.5746392015;  CURVE_OUT_V[ 65] = 3.271684195;
    CURVE_IN_V[ 66] = 0.5834798046;  CURVE_OUT_V[ 66] = 3.269890577;
    CURVE_IN_V[ 67] = 0.5923204077;  CURVE_OUT_V[ 67] = 3.26805771;
    CURVE_IN_V[ 68] = 0.6011610108;  CURVE_OUT_V[ 68] = 3.26618713;
    CURVE_IN_V[ 69] = 0.6100016139;  CURVE_OUT_V[ 69] = 3.264280214;
    CURVE_IN_V[ 70] = 0.618842217;  CURVE_OUT_V[ 70] = 3.262338139;
    CURVE_IN_V[ 71] = 0.6276828201;  CURVE_OUT_V[ 71] = 3.260361937;
    CURVE_IN_V[ 72] = 0.6365234232;  CURVE_OUT_V[ 72] = 3.2583525;
    CURVE_IN_V[ 73] = 0.6453640263;  CURVE_OUT_V[ 73] = 3.256310568;
    CURVE_IN_V[ 74] = 0.6542046294;  CURVE_OUT_V[ 74] = 3.254236741;
    CURVE_IN_V[ 75] = 0.6630452325;  CURVE_OUT_V[ 75] = 3.252131522;
    CURVE_IN_V[ 76] = 0.6718858356;  CURVE_OUT_V[ 76] = 3.249995308;
    CURVE_IN_V[ 77] = 0.6807264387;  CURVE_OUT_V[ 77] = 3.247828379;
    CURVE_IN_V[ 78] = 0.6895670418;  CURVE_OUT_V[ 78] = 3.245630938;
    CURVE_IN_V[ 79] = 0.6984076449;  CURVE_OUT_V[ 79] = 3.243403108;
    CURVE_IN_V[ 80] = 0.707248248;  CURVE_OUT_V[ 80] = 3.24114495;
    CURVE_IN_V[ 81] = 0.7160888511;  CURVE_OUT_V[ 81] = 3.238856451;
    CURVE_IN_V[ 82] = 0.7249294542;  CURVE_OUT_V[ 82] = 3.236537549;
    CURVE_IN_V[ 83] = 0.7337700573;  CURVE_OUT_V[ 83] = 3.234188118;
    CURVE_IN_V[ 84] = 0.7426106604;  CURVE_OUT_V[ 84] = 3.231808005;
    CURVE_IN_V[ 85] = 0.7514512635;  CURVE_OUT_V[ 85] = 3.229397003;
    CURVE_IN_V[ 86] = 0.7602918666;  CURVE_OUT_V[ 86] = 3.22695487;
    CURVE_IN_V[ 87] = 0.7691324697;  CURVE_OUT_V[ 87] = 3.224481327;
    CURVE_IN_V[ 88] = 0.7779730728;  CURVE_OUT_V[ 88] = 3.221976078;
    CURVE_IN_V[ 89] = 0.7868136759;  CURVE_OUT_V[ 89] = 3.219438779;
    CURVE_IN_V[ 90] = 0.795654279;  CURVE_OUT_V[ 90] = 3.216869064;
    CURVE_IN_V[ 91] = 0.8044948821;  CURVE_OUT_V[ 91] = 3.214266559;
    CURVE_IN_V[ 92] = 0.8133354852;  CURVE_OUT_V[ 92] = 3.211630849;
    CURVE_IN_V[ 93] = 0.8221760883;  CURVE_OUT_V[ 93] = 3.208961497;
    CURVE_IN_V[ 94] = 0.8310166914;  CURVE_OUT_V[ 94] = 3.206258046;
    CURVE_IN_V[ 95] = 0.8398572945;  CURVE_OUT_V[ 95] = 3.203520014;
    CURVE_IN_V[ 96] = 0.8486978976;  CURVE_OUT_V[ 96] = 3.200746905;
    CURVE_IN_V[ 97] = 0.8575385007;  CURVE_OUT_V[ 97] = 3.197938202;
    CURVE_IN_V[ 98] = 0.8663791038;  CURVE_OUT_V[ 98] = 3.195093363;
    CURVE_IN_V[ 99] = 0.8752197069;  CURVE_OUT_V[ 99] = 3.192211813;
    CURVE_IN_V[100] = 0.88406031;  CURVE_OUT_V[100] = 3.189292965;
    CURVE_IN_V[101] = 0.8929009131;  CURVE_OUT_V[101] = 3.186336219;
    CURVE_IN_V[102] = 0.9017415162;  CURVE_OUT_V[102] = 3.183340933;
    CURVE_IN_V[103] = 0.9105821193;  CURVE_OUT_V[103] = 3.180306451;
    CURVE_IN_V[104] = 0.9194227224;  CURVE_OUT_V[104] = 3.17723209;
    CURVE_IN_V[105] = 0.9282633255;  CURVE_OUT_V[105] = 3.174117138;
    CURVE_IN_V[106] = 0.9371039286;  CURVE_OUT_V[106] = 3.170960867;
    CURVE_IN_V[107] = 0.9459445317;  CURVE_OUT_V[107] = 3.167762499;
    CURVE_IN_V[108] = 0.9547851348;  CURVE_OUT_V[108] = 3.164521247;
    CURVE_IN_V[109] = 0.9636257379;  CURVE_OUT_V[109] = 3.161236291;
    CURVE_IN_V[110] = 0.972466341;  CURVE_OUT_V[110] = 3.157906759;
    CURVE_IN_V[111] = 0.9813069441;  CURVE_OUT_V[111] = 3.154531771;
    CURVE_IN_V[112] = 0.9901475472;  CURVE_OUT_V[112] = 3.15111039;
    CURVE_IN_V[113] = 0.9989881503;  CURVE_OUT_V[113] = 3.147641665;
    CURVE_IN_V[114] = 1.007828753;  CURVE_OUT_V[114] = 3.144124579;
    CURVE_IN_V[115] = 1.016669357;  CURVE_OUT_V[115] = 3.140558096;
    CURVE_IN_V[116] = 1.02550996;  CURVE_OUT_V[116] = 3.136941128;
    CURVE_IN_V[117] = 1.034350563;  CURVE_OUT_V[117] = 3.133272541;
    CURVE_IN_V[118] = 1.043191166;  CURVE_OUT_V[118] = 3.129551152;
    CURVE_IN_V[119] = 1.052031769;  CURVE_OUT_V[119] = 3.125775732;
    CURVE_IN_V[120] = 1.060872372;  CURVE_OUT_V[120] = 3.121944999;
    CURVE_IN_V[121] = 1.069712975;  CURVE_OUT_V[121] = 3.11805761;
    CURVE_IN_V[122] = 1.078553578;  CURVE_OUT_V[122] = 3.114112178;
    CURVE_IN_V[123] = 1.087394181;  CURVE_OUT_V[123] = 3.110107241;
    CURVE_IN_V[124] = 1.096234784;  CURVE_OUT_V[124] = 3.106041268;
    CURVE_IN_V[125] = 1.105075388;  CURVE_OUT_V[125] = 3.101912671;
    CURVE_IN_V[126] = 1.113915991;  CURVE_OUT_V[126] = 3.09771978;
    CURVE_IN_V[127] = 1.122756594;  CURVE_OUT_V[127] = 3.093460857;
    CURVE_IN_V[128] = 1.131597197;  CURVE_OUT_V[128] = 3.08913407;
    CURVE_IN_V[129] = 1.1404378;  CURVE_OUT_V[129] = 3.084737512;
    CURVE_IN_V[130] = 1.149278403;  CURVE_OUT_V[130] = 3.080269185;
    CURVE_IN_V[131] = 1.158119006;  CURVE_OUT_V[131] = 3.075726978;
    CURVE_IN_V[132] = 1.166959609;  CURVE_OUT_V[132] = 3.071108683;
    CURVE_IN_V[133] = 1.175800212;  CURVE_OUT_V[133] = 3.066411994;
    CURVE_IN_V[134] = 1.184640815;  CURVE_OUT_V[134] = 3.061634475;
    CURVE_IN_V[135] = 1.193481419;  CURVE_OUT_V[135] = 3.05677356;
    CURVE_IN_V[136] = 1.202322022;  CURVE_OUT_V[136] = 3.051826557;
    CURVE_IN_V[137] = 1.211162625;  CURVE_OUT_V[137] = 3.046790627;
    CURVE_IN_V[138] = 1.220003228;  CURVE_OUT_V[138] = 3.041662786;
    CURVE_IN_V[139] = 1.228843831;  CURVE_OUT_V[139] = 3.036439864;
    CURVE_IN_V[140] = 1.237684434;  CURVE_OUT_V[140] = 3.031118536;
    CURVE_IN_V[141] = 1.246525037;  CURVE_OUT_V[141] = 3.025695271;
    CURVE_IN_V[142] = 1.25536564;  CURVE_OUT_V[142] = 3.02016634;
    CURVE_IN_V[143] = 1.264206243;  CURVE_OUT_V[143] = 3.014527787;
    CURVE_IN_V[144] = 1.273046846;  CURVE_OUT_V[144] = 3.008775419;
    CURVE_IN_V[145] = 1.28188745;  CURVE_OUT_V[145] = 3.002904791;
    CURVE_IN_V[146] = 1.290728053;  CURVE_OUT_V[146] = 2.996911167;
    CURVE_IN_V[147] = 1.299568656;  CURVE_OUT_V[147] = 2.990789507;
    CURVE_IN_V[148] = 1.308409259;  CURVE_OUT_V[148] = 2.984534433;
    CURVE_IN_V[149] = 1.317249862;  CURVE_OUT_V[149] = 2.978140218;
    CURVE_IN_V[150] = 1.326090465;  CURVE_OUT_V[150] = 2.97160073;
    CURVE_IN_V[151] = 1.334931068;  CURVE_OUT_V[151] = 2.964909397;
    CURVE_IN_V[152] = 1.343771671;  CURVE_OUT_V[152] = 2.958059177;
    CURVE_IN_V[153] = 1.352612274;  CURVE_OUT_V[153] = 2.951042503;
    CURVE_IN_V[154] = 1.361452877;  CURVE_OUT_V[154] = 2.943851218;
    CURVE_IN_V[155] = 1.37029348;  CURVE_OUT_V[155] = 2.936476527;
    CURVE_IN_V[156] = 1.379134084;  CURVE_OUT_V[156] = 2.92890893;
    CURVE_IN_V[157] = 1.387974687;  CURVE_OUT_V[157] = 2.921138114;
    CURVE_IN_V[158] = 1.39681529;  CURVE_OUT_V[158] = 2.913152889;
    CURVE_IN_V[159] = 1.405655893;  CURVE_OUT_V[159] = 2.904941061;
    CURVE_IN_V[160] = 1.414496496;  CURVE_OUT_V[160] = 2.896489314;
    CURVE_IN_V[161] = 1.423337099;  CURVE_OUT_V[161] = 2.887783065;
    CURVE_IN_V[162] = 1.432177702;  CURVE_OUT_V[162] = 2.878806283;
    CURVE_IN_V[163] = 1.441018305;  CURVE_OUT_V[163] = 2.869541296;
    CURVE_IN_V[164] = 1.449858908;  CURVE_OUT_V[164] = 2.859968549;
    CURVE_IN_V[165] = 1.458699512;  CURVE_OUT_V[165] = 2.850066312;
    CURVE_IN_V[166] = 1.467540115;  CURVE_OUT_V[166] = 2.83981033;
    CURVE_IN_V[167] = 1.476380718;  CURVE_OUT_V[167] = 2.829173416;
    CURVE_IN_V[168] = 1.485221321;  CURVE_OUT_V[168] = 2.818124927;
    CURVE_IN_V[169] = 1.494061924;  CURVE_OUT_V[169] = 2.806630135;
    CURVE_IN_V[170] = 1.502902527;  CURVE_OUT_V[170] = 2.794649449;
    CURVE_IN_V[171] = 1.51174313;  CURVE_OUT_V[171] = 2.782137412;
    CURVE_IN_V[172] = 1.520583733;  CURVE_OUT_V[172] = 2.769041454;
    CURVE_IN_V[173] = 1.529424336;  CURVE_OUT_V[173] = 2.75530025;
    CURVE_IN_V[174] = 1.538264939;  CURVE_OUT_V[174] = 2.740841625;
    CURVE_IN_V[175] = 1.547105542;  CURVE_OUT_V[175] = 2.725579729;
    CURVE_IN_V[176] = 1.555946146;  CURVE_OUT_V[176] = 2.709411275;
    CURVE_IN_V[177] = 1.564786749;  CURVE_OUT_V[177] = 2.69221035;
    CURVE_IN_V[178] = 1.573627352;  CURVE_OUT_V[178] = 2.67382124;
    CURVE_IN_V[179] = 1.582467955;  CURVE_OUT_V[179] = 2.654048291;
    CURVE_IN_V[180] = 1.591308558;  CURVE_OUT_V[180] = 2.632641383;
    CURVE_IN_V[181] = 1.600149161;  CURVE_OUT_V[181] = 2.609275255;
    CURVE_IN_V[182] = 1.608989764;  CURVE_OUT_V[182] = 2.583520866;
    CURVE_IN_V[183] = 1.617830367;  CURVE_OUT_V[183] = 2.554809972;
    CURVE_IN_V[184] = 1.62667097;  CURVE_OUT_V[184] = 2.522407452;
    CURVE_IN_V[185] = 1.635511574;  CURVE_OUT_V[185] = 2.485444099;
    CURVE_IN_V[186] = 1.644352177;  CURVE_OUT_V[186] = 2.443112545;
    CURVE_IN_V[187] = 1.65319278;  CURVE_OUT_V[187] = 2.395037457;
    CURVE_IN_V[188] = 1.662033383;  CURVE_OUT_V[188] = 2.341499846;
    CURVE_IN_V[189] = 1.670873986;  CURVE_OUT_V[189] = 2.283218692;
    CURVE_IN_V[190] = 1.679714589;  CURVE_OUT_V[190] = 2.220968733;
    CURVE_IN_V[191] = 1.688555192;  CURVE_OUT_V[191] = 2.155411837;
    CURVE_IN_V[192] = 1.697395795;  CURVE_OUT_V[192] = 2.0871117;
    CURVE_IN_V[193] = 1.706236398;  CURVE_OUT_V[193] = 2.016580127;
    CURVE_IN_V[194] = 1.715077001;  CURVE_OUT_V[194] = 1.944304523;
    CURVE_IN_V[195] = 1.723917604;  CURVE_OUT_V[195] = 1.870759407;
    CURVE_IN_V[196] = 1.732758208;  CURVE_OUT_V[196] = 1.796410554;
    CURVE_IN_V[197] = 1.741598811;  CURVE_OUT_V[197] = 1.721716571;
    CURVE_IN_V[198] = 1.750439414;  CURVE_OUT_V[198] = 1.647129788;
    CURVE_IN_V[199] = 1.759280017;  CURVE_OUT_V[199] = 1.573096814;
    CURVE_IN_V[200] = 1.76812062;  CURVE_OUT_V[200] = 1.500058345;
    CURVE_IN_V[201] = 1.776961223;  CURVE_OUT_V[201] = 1.428447552;
    CURVE_IN_V[202] = 1.785801826;  CURVE_OUT_V[202] = 1.358686339;
    CURVE_IN_V[203] = 1.794642429;  CURVE_OUT_V[203] = 1.291178954;
    CURVE_IN_V[204] = 1.803483032;  CURVE_OUT_V[204] = 1.22630273;
    CURVE_IN_V[205] = 1.812323636;  CURVE_OUT_V[205] = 1.164396303;
    CURVE_IN_V[206] = 1.821164239;  CURVE_OUT_V[206] = 1.105746438;
    CURVE_IN_V[207] = 1.830004842;  CURVE_OUT_V[207] = 1.050575349;
    CURVE_IN_V[208] = 1.838845445;  CURVE_OUT_V[208] = 0.9990310223;
    CURVE_IN_V[209] = 1.847686048;  CURVE_OUT_V[209] = 0.9511830234;
    CURVE_IN_V[210] = 1.856526651;  CURVE_OUT_V[210] = 0.9070247216;
    CURVE_IN_V[211] = 1.865367254;  CURVE_OUT_V[211] = 0.8664786691;
    CURVE_IN_V[212] = 1.874207857;  CURVE_OUT_V[212] = 0.8293971723;
    CURVE_IN_V[213] = 1.88304846;  CURVE_OUT_V[213] = 0.7955555324;
    CURVE_IN_V[214] = 1.891889063;  CURVE_OUT_V[214] = 0.7646531823;
    CURVE_IN_V[215] = 1.900729666;  CURVE_OUT_V[215] = 0.7363409332;
    CURVE_IN_V[216] = 1.90957027;  CURVE_OUT_V[216] = 0.7102659478;
    CURVE_IN_V[217] = 1.918410873;  CURVE_OUT_V[217] = 0.6861081754;
    CURVE_IN_V[218] = 1.927251476;  CURVE_OUT_V[218] = 0.6635956887;
    CURVE_IN_V[219] = 1.936092079;  CURVE_OUT_V[219] = 0.6425043763;
    CURVE_IN_V[220] = 1.944932682;  CURVE_OUT_V[220] = 0.6226511458;
    CURVE_IN_V[221] = 1.953773285;  CURVE_OUT_V[221] = 0.6038860499;
    CURVE_IN_V[222] = 1.962613888;  CURVE_OUT_V[222] = 0.5860853706;
    CURVE_IN_V[223] = 1.971454491;  CURVE_OUT_V[223] = 0.5691460801;
    CURVE_IN_V[224] = 1.980295094;  CURVE_OUT_V[224] = 0.552981554;
    CURVE_IN_V[225] = 1.989135698;  CURVE_OUT_V[225] = 0.5375182794;
    CURVE_IN_V[226] = 1.997976301;  CURVE_OUT_V[226] = 0.5226933284;
    CURVE_IN_V[227] = 2.006816904;  CURVE_OUT_V[227] = 0.5084524002;
    CURVE_IN_V[228] = 2.015657507;  CURVE_OUT_V[228] = 0.4947482907;
    CURVE_IN_V[229] = 2.02449811;  CURVE_OUT_V[229] = 0.4815396924;
    CURVE_IN_V[230] = 2.033338713;  CURVE_OUT_V[230] = 0.4687902336;
    CURVE_IN_V[231] = 2.042179316;  CURVE_OUT_V[231] = 0.4564677069;
    CURVE_IN_V[232] = 2.051019919;  CURVE_OUT_V[232] = 0.4445434467;
    CURVE_IN_V[233] = 2.059860522;  CURVE_OUT_V[233] = 0.4329918197;
    CURVE_IN_V[234] = 2.068701125;  CURVE_OUT_V[234] = 0.4217898031;
    CURVE_IN_V[235] = 2.077541728;  CURVE_OUT_V[235] = 0.4109166357;
    CURVE_IN_V[236] = 2.086382332;  CURVE_OUT_V[236] = 0.4003535273;
    CURVE_IN_V[237] = 2.095222935;  CURVE_OUT_V[237] = 0.3900834126;
    CURVE_IN_V[238] = 2.104063538;  CURVE_OUT_V[238] = 0.3800907429;
    CURVE_IN_V[239] = 2.112904141;  CURVE_OUT_V[239] = 0.3703613107;
    CURVE_IN_V[240] = 2.121744744;  CURVE_OUT_V[240] = 0.3608820976;
    CURVE_IN_V[241] = 2.130585347;  CURVE_OUT_V[241] = 0.3516411433;
    CURVE_IN_V[242] = 2.13942595;  CURVE_OUT_V[242] = 0.3426274346;
    CURVE_IN_V[243] = 2.148266553;  CURVE_OUT_V[243] = 0.3338308077;
    CURVE_IN_V[244] = 2.157107156;  CURVE_OUT_V[244] = 0.3252418614;
    CURVE_IN_V[245] = 2.16594776;  CURVE_OUT_V[245] = 0.3168518847;
    CURVE_IN_V[246] = 2.174788363;  CURVE_OUT_V[246] = 0.3086527891;
    CURVE_IN_V[247] = 2.183628966;  CURVE_OUT_V[247] = 0.3006370528;
    CURVE_IN_V[248] = 2.192469569;  CURVE_OUT_V[248] = 0.2927976695;
    CURVE_IN_V[249] = 2.201310172;  CURVE_OUT_V[249] = 0.2851281029;
    CURVE_IN_V[250] = 2.210150775;  CURVE_OUT_V[250] = 0.2776222451;
    CURVE_IN_V[251] = 2.218991378;  CURVE_OUT_V[251] = 0.2702743828;
    CURVE_IN_V[252] = 2.227831981;  CURVE_OUT_V[252] = 0.2630791633;
    CURVE_IN_V[253] = 2.236672584;  CURVE_OUT_V[253] = 0.2560315682;
    CURVE_IN_V[254] = 2.245513187;  CURVE_OUT_V[254] = 0.2491268851;
    CURVE_IN_V[255] = 2.254353791;  CURVE_OUT_V[255] = 0.2423606858;
    CURVE_IN_V[256] = 2.263194394;  CURVE_OUT_V[256] = 0.2357288044;
    CURVE_IN_V[257] = 2.272034997;  CURVE_OUT_V[257] = 0.2292273217;
    CURVE_IN_V[258] = 2.2808756;  CURVE_OUT_V[258] = 0.2228525457;
    CURVE_IN_V[259] = 2.289716203;  CURVE_OUT_V[259] = 0.2166009979;
    CURVE_IN_V[260] = 2.298556806;  CURVE_OUT_V[260] = 0.2104694009;
    CURVE_IN_V[261] = 2.307397409;  CURVE_OUT_V[261] = 0.2044546708;
    CURVE_IN_V[262] = 2.316238012;  CURVE_OUT_V[262] = 0.1985539101;
    CURVE_IN_V[263] = 2.325078615;  CURVE_OUT_V[263] = 0.1927644046;
    CURVE_IN_V[264] = 2.333919218;  CURVE_OUT_V[264] = 0.1870836325;
    CURVE_IN_V[265] = 2.342759822;  CURVE_OUT_V[265] = 0.181509288;
    CURVE_IN_V[266] = 2.351600425;  CURVE_OUT_V[266] = 0.1760393327;
    CURVE_IN_V[267] = 2.360441028;  CURVE_OUT_V[267] = 0.1706720994;
    CURVE_IN_V[268] = 2.369281631;  CURVE_OUT_V[268] = 0.1654064604;
    CURVE_IN_V[269] = 2.378122234;  CURVE_OUT_V[269] = 0.1602419445;
    CURVE_IN_V[270] = 2.386962837;  CURVE_OUT_V[270] = 0.1551783192;
    CURVE_IN_V[271] = 2.39580344;  CURVE_OUT_V[271] = 0.1502143253;
    CURVE_IN_V[272] = 2.404644043;  CURVE_OUT_V[272] = 0.1453468642;
    CURVE_IN_V[273] = 2.413484646;  CURVE_OUT_V[273] = 0.1405720295;
    CURVE_IN_V[274] = 2.422325249;  CURVE_OUT_V[274] = 0.1358864614;
    CURVE_IN_V[275] = 2.431165852;  CURVE_OUT_V[275] = 0.1312876149;
    CURVE_IN_V[276] = 2.440006456;  CURVE_OUT_V[276] = 0.1267735184;
    CURVE_IN_V[277] = 2.448847059;  CURVE_OUT_V[277] = 0.1223425472;
    CURVE_IN_V[278] = 2.457687662;  CURVE_OUT_V[278] = 0.117993298;
    CURVE_IN_V[279] = 2.466528265;  CURVE_OUT_V[279] = 0.1137245219;
    CURVE_IN_V[280] = 2.475368868;  CURVE_OUT_V[280] = 0.1095350863;
    CURVE_IN_V[281] = 2.484209471;  CURVE_OUT_V[281] = 0.1054239594;
    CURVE_IN_V[282] = 2.493050074;  CURVE_OUT_V[282] = 0.1013901982;
    CURVE_IN_V[283] = 2.501890677;  CURVE_OUT_V[283] = 0.09743294446;
    CURVE_IN_V[284] = 2.51073128;  CURVE_OUT_V[284] = 0.09355142198;
    CURVE_IN_V[285] = 2.519571884;  CURVE_OUT_V[285] = 0.08974493594;
    CURVE_IN_V[286] = 2.528412487;  CURVE_OUT_V[286] = 0.08601287392;
    CURVE_IN_V[287] = 2.53725309;  CURVE_OUT_V[287] = 0.08235470797;
    CURVE_IN_V[288] = 2.546093693;  CURVE_OUT_V[288] = 0.07876999752;
    CURVE_IN_V[289] = 2.554934296;  CURVE_OUT_V[289] = 0.07525839314;
    CURVE_IN_V[290] = 2.563774899;  CURVE_OUT_V[290] = 0.07181964092;
    CURVE_IN_V[291] = 2.572615502;  CURVE_OUT_V[291] = 0.06845358737;
    CURVE_IN_V[292] = 2.581456105;  CURVE_OUT_V[292] = 0.065160185;
    CURVE_IN_V[293] = 2.590296708;  CURVE_OUT_V[293] = 0.06193949852;
    CURVE_IN_V[294] = 2.599137311;  CURVE_OUT_V[294] = 0.05879171115;
    CURVE_IN_V[295] = 2.607977915;  CURVE_OUT_V[295] = 0.05571713084;
    CURVE_IN_V[296] = 2.616818518;  CURVE_OUT_V[296] = 0.05271619686;
    CURVE_IN_V[297] = 2.625659121;  CURVE_OUT_V[297] = 0.04978948606;
    CURVE_IN_V[298] = 2.634499724;  CURVE_OUT_V[298] = 0.04693771793;
    CURVE_IN_V[299] = 2.643340327;  CURVE_OUT_V[299] = 0.04416175919;
    CURVE_IN_V[300] = 2.65218093;  CURVE_OUT_V[300] = 0.04146262635;
    CURVE_IN_V[301] = 2.661021533;  CURVE_OUT_V[301] = 0.03884148661;
    CURVE_IN_V[302] = 2.669862136;  CURVE_OUT_V[302] = 0.0362996552;
    CURVE_IN_V[303] = 2.678702739;  CURVE_OUT_V[303] = 0.03383858994;
    CURVE_IN_V[304] = 2.687543342;  CURVE_OUT_V[304] = 0.03145988042;
    CURVE_IN_V[305] = 2.696383946;  CURVE_OUT_V[305] = 0.02916523282;
    CURVE_IN_V[306] = 2.705224549;  CURVE_OUT_V[306] = 0.0269564474;
    CURVE_IN_V[307] = 2.714065152;  CURVE_OUT_V[307] = 0.02483538997;
    CURVE_IN_V[308] = 2.722905755;  CURVE_OUT_V[308] = 0.02280395474;
    CURVE_IN_V[309] = 2.731746358;  CURVE_OUT_V[309] = 0.02086401883;
    CURVE_IN_V[310] = 2.740586961;  CURVE_OUT_V[310] = 0.01901738827;
    CURVE_IN_V[311] = 2.749427564;  CURVE_OUT_V[311] = 0.01726573592;
    CURVE_IN_V[312] = 2.758268167;  CURVE_OUT_V[312] = 0.01561053079;
    CURVE_IN_V[313] = 2.76710877;  CURVE_OUT_V[313] = 0.01405296249;
    CURVE_IN_V[314] = 2.775949373;  CURVE_OUT_V[314] = 0.01259386067;
    CURVE_IN_V[315] = 2.784789976;  CURVE_OUT_V[315] = 0.01123361482;
    CURVE_IN_V[316] = 2.79363058;  CURVE_OUT_V[316] = 0.009972096207;
    CURVE_IN_V[317] = 2.802471183;  CURVE_OUT_V[317] = 0.008808588814;
    CURVE_IN_V[318] = 2.811311786;  CURVE_OUT_V[318] = 0.007741732342;
    CURVE_IN_V[319] = 2.820152389;  CURVE_OUT_V[319] = 0.006769483336;
    CURVE_IN_V[320] = 2.828992992;  CURVE_OUT_V[320] = 0.005889099006;
    CURVE_IN_V[321] = 2.837833595;  CURVE_OUT_V[321] = 0.005097147023;
    CURVE_IN_V[322] = 2.846674198;  CURVE_OUT_V[322] = 0.004389543615;
    CURVE_IN_V[323] = 2.855514801;  CURVE_OUT_V[323] = 0.003761619922;
    CURVE_IN_V[324] = 2.864355404;  CURVE_OUT_V[324] = 0.003208214495;
    CURVE_IN_V[325] = 2.873196008;  CURVE_OUT_V[325] = 0.00272378745;
    CURVE_IN_V[326] = 2.882036611;  CURVE_OUT_V[326] = 0.002302549732;
    CURVE_IN_V[327] = 2.890877214;  CURVE_OUT_V[327] = 0.001938599662;
    CURVE_IN_V[328] = 2.899717817;  CURVE_OUT_V[328] = 0.001626058045;
    CURVE_IN_V[329] = 2.90855842;  CURVE_OUT_V[329] = 0.00135919365;
    CURVE_IN_V[330] = 2.917399023;  CURVE_OUT_V[330] = 0.001132531993;
    CURVE_IN_V[331] = 2.926239626;  CURVE_OUT_V[331] = 0.0009409422582;
    CURVE_IN_V[332] = 2.935080229;  CURVE_OUT_V[332] = 0.0007796996207;
    CURVE_IN_V[333] = 2.943920832;  CURVE_OUT_V[333] = 0.0006445226804;
    CURVE_IN_V[334] = 2.952761435;  CURVE_OUT_V[334] = 0.0005315878417;
    CURVE_IN_V[335] = 2.961602039;  CURVE_OUT_V[335] = 0.0004375240991;
    CURVE_IN_V[336] = 2.970442642;  CURVE_OUT_V[336] = 0.0003593925962;
    CURVE_IN_V[337] = 2.979283245;  CURVE_OUT_V[337] = 0.000294655587;
    CURVE_IN_V[338] = 2.988123848;  CURVE_OUT_V[338] = 0.0002411390979;
    CURVE_IN_V[339] = 2.996964451;  CURVE_OUT_V[339] = 0.00019699292;
    CURVE_IN_V[340] = 3.005805054;  CURVE_OUT_V[340] = 0.0001606506964;
    CURVE_IN_V[341] = 3.014645657;  CURVE_OUT_V[341] = 0.0001307920209;
    CURVE_IN_V[342] = 3.02348626;  CURVE_OUT_V[342] = 0.0001063076758;
    CURVE_IN_V[343] = 3.032326863;  CURVE_OUT_V[343] = 8.626855526e-05;
    CURVE_IN_V[344] = 3.041167466;  CURVE_OUT_V[344] = 6.989839071e-05;
    CURVE_IN_V[345] = 3.05000807;  CURVE_OUT_V[345] = 5.655011829e-05;
    CURVE_IN_V[346] = 3.058848673;  CURVE_OUT_V[346] = 4.568557952e-05;
    CURVE_IN_V[347] = 3.067689276;  CURVE_OUT_V[347] = 3.685818804e-05;
    CURVE_IN_V[348] = 3.076529879;  CURVE_OUT_V[348] = 2.96981838e-05;
    CURVE_IN_V[349] = 3.085370482;  CURVE_OUT_V[349] = 2.39001206e-05;
    CURVE_IN_V[350] = 3.094211085;  CURVE_OUT_V[350] = 1.92122692e-05;
    CURVE_IN_V[351] = 3.103051688;  CURVE_OUT_V[351] = 1.542765957e-05;
    CURVE_IN_V[352] = 3.111892291;  CURVE_OUT_V[352] = 1.237652213e-05;
    CURVE_IN_V[353] = 3.120732894;  CURVE_OUT_V[353] = 9.919924439e-06;
    CURVE_IN_V[354] = 3.129573497;  CURVE_OUT_V[354] = 7.944427221e-06;
    CURVE_IN_V[355] = 3.1384141;  CURVE_OUT_V[355] = 6.357608955e-06;
    CURVE_IN_V[356] = 3.147254704;  CURVE_OUT_V[356] = 5.084329347e-06;
    CURVE_IN_V[357] = 3.156095307;  CURVE_OUT_V[357] = 4.063619159e-06;
    CURVE_IN_V[358] = 3.16493591;  CURVE_OUT_V[358] = 3.24610013e-06;
    CURVE_IN_V[359] = 3.173776513;  CURVE_OUT_V[359] = 2.591851271e-06;
    CURVE_IN_V[360] = 3.182617116;  CURVE_OUT_V[360] = 2.068650039e-06;
    CURVE_IN_V[361] = 3.191457719;  CURVE_OUT_V[361] = 1.65052687e-06;
    CURVE_IN_V[362] = 3.200298322;  CURVE_OUT_V[362] = 1.316580769e-06;
    CURVE_IN_V[363] = 3.209138925;  CURVE_OUT_V[363] = 1.050011447e-06;
    CURVE_IN_V[364] = 3.217979528;  CURVE_OUT_V[364] = 8.373304762e-07;
    CURVE_IN_V[365] = 3.226820132;  CURVE_OUT_V[365] = 6.677199139e-07;
    CURVE_IN_V[366] = 3.235660735;  CURVE_OUT_V[366] = 5.325119325e-07;
    CURVE_IN_V[367] = 3.244501338;  CURVE_OUT_V[367] = 4.247675581e-07;
    CURVE_IN_V[368] = 3.253341941;  CURVE_OUT_V[368] = 3.389362322e-07;
    CURVE_IN_V[369] = 3.262182544;  CURVE_OUT_V[369] = 2.705811777e-07;
    CURVE_IN_V[370] = 3.271023147;  CURVE_OUT_V[370] = 2.161581931e-07;
    CURVE_IN_V[371] = 3.27986375;  CURVE_OUT_V[371] = 1.728377329e-07;
    CURVE_IN_V[372] = 3.288704353;  CURVE_OUT_V[372] = 1.383619804e-07;
    CURVE_IN_V[373] = 3.297544956;  CURVE_OUT_V[373] = 1.109301743e-07;
    CURVE_IN_V[374] = 3.306385559;  CURVE_OUT_V[374] = 8.910668894e-08;
    CURVE_IN_V[375] = 3.315226163;  CURVE_OUT_V[375] = 7.174742994e-08;
    CURVE_IN_V[376] = 3.324066766;  CURVE_OUT_V[376] = 5.79409402e-08;
    CURVE_IN_V[377] = 3.332907369;  CURVE_OUT_V[377] = 4.696131673e-08;
    CURVE_IN_V[378] = 3.341747972;  CURVE_OUT_V[378] = 3.823059189e-08;
    CURVE_IN_V[379] = 3.350588575;  CURVE_OUT_V[379] = 3.128869579e-08;
    CURVE_IN_V[380] = 3.359429178;  CURVE_OUT_V[380] = 2.576948667e-08;
    CURVE_IN_V[381] = 3.368269781;  CURVE_OUT_V[381] = 2.138162923e-08;
    CURVE_IN_V[382] = 3.377110384;  CURVE_OUT_V[382] = 1.789335257e-08;
    CURVE_IN_V[383] = 3.385950987;  CURVE_OUT_V[383] = 1.512029927e-08;
    CURVE_IN_V[384] = 3.39479159;  CURVE_OUT_V[384] = 1.291584579e-08;
    CURVE_IN_V[385] = 3.403632194;  CURVE_OUT_V[385] = 1.116339399e-08;
    CURVE_IN_V[386] = 3.412472797;  CURVE_OUT_V[386] = 9.770232042e-09;
    CURVE_IN_V[387] = 3.4213134;  CURVE_OUT_V[387] = 8.662649115e-09;
    CURVE_IN_V[388] = 3.430154003;  CURVE_OUT_V[388] = 7.78204478e-09;
    CURVE_IN_V[389] = 3.438994606;  CURVE_OUT_V[389] = 7.081836018e-09;
    CURVE_IN_V[390] = 3.447835209;  CURVE_OUT_V[390] = 6.52499487e-09;
    CURVE_IN_V[391] = 3.456675812;  CURVE_OUT_V[391] = 6.082090475e-09;
    CURVE_IN_V[392] = 3.465516415;  CURVE_OUT_V[392] = 5.729731259e-09;
    CURVE_IN_V[393] = 3.474357018;  CURVE_OUT_V[393] = 5.4493268e-09;
    CURVE_IN_V[394] = 3.483197621;  CURVE_OUT_V[394] = 5.226102794e-09;
    CURVE_IN_V[395] = 3.492038224;  CURVE_OUT_V[395] = 5.048318333e-09;
    CURVE_IN_V[396] = 3.500878828;  CURVE_OUT_V[396] = 4.906643224e-09;
    CURVE_IN_V[397] = 3.509719431;  CURVE_OUT_V[397] = 4.793663269e-09;
    CURVE_IN_V[398] = 3.518560034;  CURVE_OUT_V[398] = 4.703487095e-09;
    CURVE_IN_V[399] = 3.527400637;  CURVE_OUT_V[399] = 4.63143305e-09;
    CURVE_IN_V[400] = 3.53624124;  CURVE_OUT_V[400] = 4.57378146e-09;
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
//         40.68 fF, is the load on net outm2 at instance ro_vco/xinv11 of the
//         parent netlist: device capacitance 40.68 fF (xinv2 gaincell.out-,
//         xinv3 gaincell.in+, xinv12 inv2.in). It was measured in ngspice
//         with those cards alone on the node, the node driven rail to rail
//         and back by a ramp of 274 ps 10%-90%, as (charge in on the rise -
//         charge in on the fall) / (2 x swing), which cancels static
//         conduction. xinv2 (gaincell.out-) also drives this net; the
//         measurement holds its gates at the rail that turns its channels
//         off, so its capacitance is included and its drive is not modelled.
//         Override per instance, e.g. #(.C_LOAD_F(8.136e-14)) for twice the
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
//         (936.8 ps, the longest edge in the table). The DC transfer is
//         therefore the measured one, while an input ramping toward the
//         threshold keeps postponing the update and the output does not move
//         ahead of its delay.
//
// NOTE 8. Load axis. Measured at 0 fF, 20.34 fF, 40.68 fF, 81.36 fF, 162.7
//         fF, that is 0, 0.5, 1, 2, 4 times the default: zero is the unloaded
//         deck, and 0.5x to 4x spans a factor of 8 around the default for an
//         instance whose fan-out differs from the one measured. Between
//         points delay and time constant are interpolated linearly in load:
//         predicting each interior point from its neighbours, the worst error
//         is 12.3 ps linear in load and 48.6 ps linear in log(load). Outside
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
