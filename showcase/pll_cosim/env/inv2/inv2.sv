`timescale 1fs/1fs
// inv2: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 193 ps rising, 223.9 ps falling), 0.5x..2x.
// Load: C_LOAD_F, default 200 fF measured in the parent netlist (see NOTE 2).
// Supply, ground and body pins are declared but not read (see NOTE 3).
// Time: purely event-driven (10 PWL segments, max deviation 0.477% <= 0.5% of swing, exact T_PD at 50%) (see NOTE 1).

module inv2 #(
  parameter real C_LOAD_F = 2e-13  // F, output load (see NOTE 1)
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
  localparam real V_THRESHOLD = 1.724866398;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999948;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 2.40496871e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999741;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.778112;  // V, 10%-90% of the characterized input range, 0.0..3.47264 V

  // Edge timing by input slew (see NOTE 5)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;            // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;   // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 5.598517967e-10;  // s, longest input-event gap read as one ramp (see NOTE 6)
  localparam real T_QUIET_S       = 1.01564454e-09;   // s, settle delay for a change that does not cross (see NOTE 7)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Load axis (see NOTE 8)
  localparam int  N_LOAD    = 5;  // table entries

  // Slew x load tables, set by their initializers and never written (see NOTE 9)
  real SLEW_S [0:N_SLEW-1] = '{9.647707606e-11, 1.416148724e-10, 2.078708529e-10, 3.051253781e-10, 4.478814373e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 1e-13, 2e-13, 4e-13, 8e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.592242049e-11, 4.090147985e-11, 4.651248937e-11, 5.276122871e-11, 5.963450104e-11},
    '{7.893811125e-11, 8.980443592e-11, 1.037735336e-10, 1.203688598e-10, 1.394817609e-10},
    '{1.177970464e-10, 1.280948e-10, 1.439011031e-10, 1.664636573e-10, 1.935593004e-10},
    '{1.960585959e-10, 2.058205424e-10, 2.207418336e-10, 2.435669631e-10, 2.783484598e-10},
    '{3.530358321e-10, 3.623794585e-10, 3.76527792e-10, 3.980424364e-10, 4.308451576e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.441846866e-11, 4.827028393e-11, 5.321933194e-11, 5.914562855e-11, 6.591606069e-11},
    '{1.129158439e-10, 1.193826417e-10, 1.300674414e-10, 1.429487638e-10, 1.588830355e-10},
    '{1.802162749e-10, 1.85871333e-10, 1.953051897e-10, 2.107760136e-10, 2.325608083e-10},
    '{3.151181333e-10, 3.201116893e-10, 3.282966993e-10, 3.417317827e-10, 3.636365011e-10},
    '{5.85025446e-10, 5.895771555e-10, 5.968098296e-10, 6.084422588e-10, 6.272923167e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.478241988e-11, 3.116199635e-11, 4.005082177e-11, 5.203567491e-11, 6.821207636e-11},
    '{5.797101487e-11, 6.246193362e-11, 7.151359771e-11, 8.690023985e-11, 1.084711106e-10},
    '{9.789230555e-11, 9.955312759e-11, 1.049797622e-10, 1.168100433e-10, 1.385372067e-10},
    '{1.813902562e-10, 1.813904111e-10, 1.821486271e-10, 1.876712948e-10, 2.018300766e-10},
    '{3.483862585e-10, 3.483862551e-10, 3.483867349e-10, 3.483871278e-10, 3.520146923e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.035467431e-11, 3.542769668e-11, 4.268589126e-11, 5.352177426e-11, 6.866507435e-11},
    '{9.301604784e-11, 9.576780865e-11, 1.018342988e-10, 1.13111632e-10, 1.307024806e-10},
    '{1.623452213e-10, 1.62369248e-10, 1.653009311e-10, 1.729383344e-10, 1.879543086e-10},
    '{3.015002826e-10, 3.015004774e-10, 3.015004488e-10, 3.031876428e-10, 3.117046156e-10},
    '{5.79810679e-10, 5.798107981e-10, 5.798108974e-10, 5.798108986e-10, 5.798392495e-10}};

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
  localparam real DOMAIN_HI  = 3.47264;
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
    CURVE_IN_V[  1] = 0.0086816;  CURVE_OUT_V[  1] = 3.29999936;
    CURVE_IN_V[  2] = 0.0173632;  CURVE_OUT_V[  2] = 3.2999992;
    CURVE_IN_V[  3] = 0.0260448;  CURVE_OUT_V[  3] = 3.29999901;
    CURVE_IN_V[  4] = 0.0347264;  CURVE_OUT_V[  4] = 3.29999877;
    CURVE_IN_V[  5] = 0.043408;  CURVE_OUT_V[  5] = 3.29999848;
    CURVE_IN_V[  6] = 0.0520896;  CURVE_OUT_V[  6] = 3.29999811;
    CURVE_IN_V[  7] = 0.0607712;  CURVE_OUT_V[  7] = 3.29999766;
    CURVE_IN_V[  8] = 0.0694528;  CURVE_OUT_V[  8] = 3.2999971;
    CURVE_IN_V[  9] = 0.0781344;  CURVE_OUT_V[  9] = 3.29999641;
    CURVE_IN_V[ 10] = 0.086816;  CURVE_OUT_V[ 10] = 3.29999556;
    CURVE_IN_V[ 11] = 0.0954976;  CURVE_OUT_V[ 11] = 3.2999945;
    CURVE_IN_V[ 12] = 0.1041792;  CURVE_OUT_V[ 12] = 3.2999932;
    CURVE_IN_V[ 13] = 0.1128608;  CURVE_OUT_V[ 13] = 3.2999916;
    CURVE_IN_V[ 14] = 0.1215424;  CURVE_OUT_V[ 14] = 3.29998962;
    CURVE_IN_V[ 15] = 0.130224;  CURVE_OUT_V[ 15] = 3.29998719;
    CURVE_IN_V[ 16] = 0.1389056;  CURVE_OUT_V[ 16] = 3.29998421;
    CURVE_IN_V[ 17] = 0.1475872;  CURVE_OUT_V[ 17] = 3.29998055;
    CURVE_IN_V[ 18] = 0.1562688;  CURVE_OUT_V[ 18] = 3.29997606;
    CURVE_IN_V[ 19] = 0.1649504;  CURVE_OUT_V[ 19] = 3.29997057;
    CURVE_IN_V[ 20] = 0.173632;  CURVE_OUT_V[ 20] = 3.29996385;
    CURVE_IN_V[ 21] = 0.1823136;  CURVE_OUT_V[ 21] = 3.29995566;
    CURVE_IN_V[ 22] = 0.1909952;  CURVE_OUT_V[ 22] = 3.29994567;
    CURVE_IN_V[ 23] = 0.1996768;  CURVE_OUT_V[ 23] = 3.29993352;
    CURVE_IN_V[ 24] = 0.2083584;  CURVE_OUT_V[ 24] = 3.29991877;
    CURVE_IN_V[ 25] = 0.21704;  CURVE_OUT_V[ 25] = 3.29990088;
    CURVE_IN_V[ 26] = 0.2257216;  CURVE_OUT_V[ 26] = 3.29987924;
    CURVE_IN_V[ 27] = 0.2344032;  CURVE_OUT_V[ 27] = 3.2998531;
    CURVE_IN_V[ 28] = 0.2430848;  CURVE_OUT_V[ 28] = 3.29982159;
    CURVE_IN_V[ 29] = 0.2517664;  CURVE_OUT_V[ 29] = 3.29978369;
    CURVE_IN_V[ 30] = 0.260448;  CURVE_OUT_V[ 30] = 3.29973818;
    CURVE_IN_V[ 31] = 0.2691296;  CURVE_OUT_V[ 31] = 3.29968367;
    CURVE_IN_V[ 32] = 0.2778112;  CURVE_OUT_V[ 32] = 3.29961852;
    CURVE_IN_V[ 33] = 0.2864928;  CURVE_OUT_V[ 33] = 3.29954083;
    CURVE_IN_V[ 34] = 0.2951744;  CURVE_OUT_V[ 34] = 3.29944844;
    CURVE_IN_V[ 35] = 0.303856;  CURVE_OUT_V[ 35] = 3.29933887;
    CURVE_IN_V[ 36] = 0.3125376;  CURVE_OUT_V[ 36] = 3.29920932;
    CURVE_IN_V[ 37] = 0.3212192;  CURVE_OUT_V[ 37] = 3.29905667;
    CURVE_IN_V[ 38] = 0.3299008;  CURVE_OUT_V[ 38] = 3.29887746;
    CURVE_IN_V[ 39] = 0.3385824;  CURVE_OUT_V[ 39] = 3.29866794;
    CURVE_IN_V[ 40] = 0.347264;  CURVE_OUT_V[ 40] = 3.29842407;
    CURVE_IN_V[ 41] = 0.3559456;  CURVE_OUT_V[ 41] = 3.29814161;
    CURVE_IN_V[ 42] = 0.3646272;  CURVE_OUT_V[ 42] = 3.29781615;
    CURVE_IN_V[ 43] = 0.3733088;  CURVE_OUT_V[ 43] = 3.29744327;
    CURVE_IN_V[ 44] = 0.3819904;  CURVE_OUT_V[ 44] = 3.29701855;
    CURVE_IN_V[ 45] = 0.390672;  CURVE_OUT_V[ 45] = 3.29653777;
    CURVE_IN_V[ 46] = 0.3993536;  CURVE_OUT_V[ 46] = 3.29599697;
    CURVE_IN_V[ 47] = 0.4080352;  CURVE_OUT_V[ 47] = 3.29539257;
    CURVE_IN_V[ 48] = 0.4167168;  CURVE_OUT_V[ 48] = 3.2947215;
    CURVE_IN_V[ 49] = 0.4253984;  CURVE_OUT_V[ 49] = 3.29398124;
    CURVE_IN_V[ 50] = 0.43408;  CURVE_OUT_V[ 50] = 3.29316987;
    CURVE_IN_V[ 51] = 0.4427616;  CURVE_OUT_V[ 51] = 3.29228616;
    CURVE_IN_V[ 52] = 0.4514432;  CURVE_OUT_V[ 52] = 3.29132949;
    CURVE_IN_V[ 53] = 0.4601248;  CURVE_OUT_V[ 53] = 3.29029988;
    CURVE_IN_V[ 54] = 0.4688064;  CURVE_OUT_V[ 54] = 3.28919796;
    CURVE_IN_V[ 55] = 0.477488;  CURVE_OUT_V[ 55] = 3.28802485;
    CURVE_IN_V[ 56] = 0.4861696;  CURVE_OUT_V[ 56] = 3.28678214;
    CURVE_IN_V[ 57] = 0.4948512;  CURVE_OUT_V[ 57] = 3.28547177;
    CURVE_IN_V[ 58] = 0.5035328;  CURVE_OUT_V[ 58] = 3.28409598;
    CURVE_IN_V[ 59] = 0.5122144;  CURVE_OUT_V[ 59] = 3.28265721;
    CURVE_IN_V[ 60] = 0.520896;  CURVE_OUT_V[ 60] = 3.28115802;
    CURVE_IN_V[ 61] = 0.5295776;  CURVE_OUT_V[ 61] = 3.27960102;
    CURVE_IN_V[ 62] = 0.5382592;  CURVE_OUT_V[ 62] = 3.27798883;
    CURVE_IN_V[ 63] = 0.5469408;  CURVE_OUT_V[ 63] = 3.276324;
    CURVE_IN_V[ 64] = 0.5556224;  CURVE_OUT_V[ 64] = 3.274609;
    CURVE_IN_V[ 65] = 0.564304;  CURVE_OUT_V[ 65] = 3.27284615;
    CURVE_IN_V[ 66] = 0.5729856;  CURVE_OUT_V[ 66] = 3.27103764;
    CURVE_IN_V[ 67] = 0.5816672;  CURVE_OUT_V[ 67] = 3.26918549;
    CURVE_IN_V[ 68] = 0.5903488;  CURVE_OUT_V[ 68] = 3.26729154;
    CURVE_IN_V[ 69] = 0.5990304;  CURVE_OUT_V[ 69] = 3.26535744;
    CURVE_IN_V[ 70] = 0.607712;  CURVE_OUT_V[ 70] = 3.26338469;
    CURVE_IN_V[ 71] = 0.6163936;  CURVE_OUT_V[ 71] = 3.26137459;
    CURVE_IN_V[ 72] = 0.6250752;  CURVE_OUT_V[ 72] = 3.2593283;
    CURVE_IN_V[ 73] = 0.6337568;  CURVE_OUT_V[ 73] = 3.25724681;
    CURVE_IN_V[ 74] = 0.6424384;  CURVE_OUT_V[ 74] = 3.25513096;
    CURVE_IN_V[ 75] = 0.65112;  CURVE_OUT_V[ 75] = 3.25298145;
    CURVE_IN_V[ 76] = 0.6598016;  CURVE_OUT_V[ 76] = 3.25079887;
    CURVE_IN_V[ 77] = 0.6684832;  CURVE_OUT_V[ 77] = 3.24858369;
    CURVE_IN_V[ 78] = 0.6771648;  CURVE_OUT_V[ 78] = 3.24633626;
    CURVE_IN_V[ 79] = 0.6858464;  CURVE_OUT_V[ 79] = 3.24405686;
    CURVE_IN_V[ 80] = 0.694528;  CURVE_OUT_V[ 80] = 3.24174565;
    CURVE_IN_V[ 81] = 0.7032096;  CURVE_OUT_V[ 81] = 3.23940275;
    CURVE_IN_V[ 82] = 0.7118912;  CURVE_OUT_V[ 82] = 3.23702819;
    CURVE_IN_V[ 83] = 0.7205728;  CURVE_OUT_V[ 83] = 3.23462193;
    CURVE_IN_V[ 84] = 0.7292544;  CURVE_OUT_V[ 84] = 3.23218389;
    CURVE_IN_V[ 85] = 0.737936;  CURVE_OUT_V[ 85] = 3.22971392;
    CURVE_IN_V[ 86] = 0.7466176;  CURVE_OUT_V[ 86] = 3.22721186;
    CURVE_IN_V[ 87] = 0.7552992;  CURVE_OUT_V[ 87] = 3.22467746;
    CURVE_IN_V[ 88] = 0.7639808;  CURVE_OUT_V[ 88] = 3.22211047;
    CURVE_IN_V[ 89] = 0.7726624;  CURVE_OUT_V[ 89] = 3.21951059;
    CURVE_IN_V[ 90] = 0.781344;  CURVE_OUT_V[ 90] = 3.21687749;
    CURVE_IN_V[ 91] = 0.7900256;  CURVE_OUT_V[ 91] = 3.2142108;
    CURVE_IN_V[ 92] = 0.7987072;  CURVE_OUT_V[ 92] = 3.21151015;
    CURVE_IN_V[ 93] = 0.8073888;  CURVE_OUT_V[ 93] = 3.20877511;
    CURVE_IN_V[ 94] = 0.8160704;  CURVE_OUT_V[ 94] = 3.20600525;
    CURVE_IN_V[ 95] = 0.824752;  CURVE_OUT_V[ 95] = 3.2032001;
    CURVE_IN_V[ 96] = 0.8334336;  CURVE_OUT_V[ 96] = 3.20035918;
    CURVE_IN_V[ 97] = 0.8421152;  CURVE_OUT_V[ 97] = 3.19748198;
    CURVE_IN_V[ 98] = 0.8507968;  CURVE_OUT_V[ 98] = 3.19456796;
    CURVE_IN_V[ 99] = 0.8594784;  CURVE_OUT_V[ 99] = 3.19161657;
    CURVE_IN_V[100] = 0.86816;  CURVE_OUT_V[100] = 3.18862723;
    CURVE_IN_V[101] = 0.8768416;  CURVE_OUT_V[101] = 3.18559933;
    CURVE_IN_V[102] = 0.8855232;  CURVE_OUT_V[102] = 3.18253226;
    CURVE_IN_V[103] = 0.8942048;  CURVE_OUT_V[103] = 3.17942536;
    CURVE_IN_V[104] = 0.9028864;  CURVE_OUT_V[104] = 3.17627796;
    CURVE_IN_V[105] = 0.911568;  CURVE_OUT_V[105] = 3.17308935;
    CURVE_IN_V[106] = 0.9202496;  CURVE_OUT_V[106] = 3.16985881;
    CURVE_IN_V[107] = 0.9289312;  CURVE_OUT_V[107] = 3.16658558;
    CURVE_IN_V[108] = 0.9376128;  CURVE_OUT_V[108] = 3.16326888;
    CURVE_IN_V[109] = 0.9462944;  CURVE_OUT_V[109] = 3.15990789;
    CURVE_IN_V[110] = 0.954976;  CURVE_OUT_V[110] = 3.15650176;
    CURVE_IN_V[111] = 0.9636576;  CURVE_OUT_V[111] = 3.15304961;
    CURVE_IN_V[112] = 0.9723392;  CURVE_OUT_V[112] = 3.14955054;
    CURVE_IN_V[113] = 0.9810208;  CURVE_OUT_V[113] = 3.14600358;
    CURVE_IN_V[114] = 0.9897024;  CURVE_OUT_V[114] = 3.14240775;
    CURVE_IN_V[115] = 0.998384;  CURVE_OUT_V[115] = 3.13876202;
    CURVE_IN_V[116] = 1.0070656;  CURVE_OUT_V[116] = 3.13506532;
    CURVE_IN_V[117] = 1.0157472;  CURVE_OUT_V[117] = 3.13131654;
    CURVE_IN_V[118] = 1.0244288;  CURVE_OUT_V[118] = 3.1275145;
    CURVE_IN_V[119] = 1.0331104;  CURVE_OUT_V[119] = 3.12365802;
    CURVE_IN_V[120] = 1.041792;  CURVE_OUT_V[120] = 3.11974582;
    CURVE_IN_V[121] = 1.0504736;  CURVE_OUT_V[121] = 3.11577658;
    CURVE_IN_V[122] = 1.0591552;  CURVE_OUT_V[122] = 3.11174895;
    CURVE_IN_V[123] = 1.0678368;  CURVE_OUT_V[123] = 3.10766149;
    CURVE_IN_V[124] = 1.0765184;  CURVE_OUT_V[124] = 3.10351269;
    CURVE_IN_V[125] = 1.0852;  CURVE_OUT_V[125] = 3.09930101;
    CURVE_IN_V[126] = 1.0938816;  CURVE_OUT_V[126] = 3.09502482;
    CURVE_IN_V[127] = 1.1025632;  CURVE_OUT_V[127] = 3.09068239;
    CURVE_IN_V[128] = 1.1112448;  CURVE_OUT_V[128] = 3.08627196;
    CURVE_IN_V[129] = 1.1199264;  CURVE_OUT_V[129] = 3.08179165;
    CURVE_IN_V[130] = 1.128608;  CURVE_OUT_V[130] = 3.0772395;
    CURVE_IN_V[131] = 1.1372896;  CURVE_OUT_V[131] = 3.07261346;
    CURVE_IN_V[132] = 1.1459712;  CURVE_OUT_V[132] = 3.06791139;
    CURVE_IN_V[133] = 1.1546528;  CURVE_OUT_V[133] = 3.06313102;
    CURVE_IN_V[134] = 1.1633344;  CURVE_OUT_V[134] = 3.05826998;
    CURVE_IN_V[135] = 1.172016;  CURVE_OUT_V[135] = 3.05332578;
    CURVE_IN_V[136] = 1.1806976;  CURVE_OUT_V[136] = 3.0482958;
    CURVE_IN_V[137] = 1.1893792;  CURVE_OUT_V[137] = 3.04317728;
    CURVE_IN_V[138] = 1.1980608;  CURVE_OUT_V[138] = 3.03796732;
    CURVE_IN_V[139] = 1.2067424;  CURVE_OUT_V[139] = 3.03266284;
    CURVE_IN_V[140] = 1.215424;  CURVE_OUT_V[140] = 3.02726063;
    CURVE_IN_V[141] = 1.2241056;  CURVE_OUT_V[141] = 3.02175726;
    CURVE_IN_V[142] = 1.2327872;  CURVE_OUT_V[142] = 3.01614912;
    CURVE_IN_V[143] = 1.2414688;  CURVE_OUT_V[143] = 3.01043239;
    CURVE_IN_V[144] = 1.2501504;  CURVE_OUT_V[144] = 3.00460303;
    CURVE_IN_V[145] = 1.258832;  CURVE_OUT_V[145] = 2.99865674;
    CURVE_IN_V[146] = 1.2675136;  CURVE_OUT_V[146] = 2.99258895;
    CURVE_IN_V[147] = 1.2761952;  CURVE_OUT_V[147] = 2.98639483;
    CURVE_IN_V[148] = 1.2848768;  CURVE_OUT_V[148] = 2.9800692;
    CURVE_IN_V[149] = 1.2935584;  CURVE_OUT_V[149] = 2.97360657;
    CURVE_IN_V[150] = 1.30224;  CURVE_OUT_V[150] = 2.96700106;
    CURVE_IN_V[151] = 1.3109216;  CURVE_OUT_V[151] = 2.96024638;
    CURVE_IN_V[152] = 1.3196032;  CURVE_OUT_V[152] = 2.95333581;
    CURVE_IN_V[153] = 1.3282848;  CURVE_OUT_V[153] = 2.94626211;
    CURVE_IN_V[154] = 1.3369664;  CURVE_OUT_V[154] = 2.93901754;
    CURVE_IN_V[155] = 1.345648;  CURVE_OUT_V[155] = 2.93159373;
    CURVE_IN_V[156] = 1.3543296;  CURVE_OUT_V[156] = 2.92398165;
    CURVE_IN_V[157] = 1.3630112;  CURVE_OUT_V[157] = 2.91617156;
    CURVE_IN_V[158] = 1.3716928;  CURVE_OUT_V[158] = 2.90815288;
    CURVE_IN_V[159] = 1.3803744;  CURVE_OUT_V[159] = 2.89991413;
    CURVE_IN_V[160] = 1.389056;  CURVE_OUT_V[160] = 2.89144278;
    CURVE_IN_V[161] = 1.3977376;  CURVE_OUT_V[161] = 2.88272516;
    CURVE_IN_V[162] = 1.4064192;  CURVE_OUT_V[162] = 2.87374629;
    CURVE_IN_V[163] = 1.4151008;  CURVE_OUT_V[163] = 2.8644897;
    CURVE_IN_V[164] = 1.4237824;  CURVE_OUT_V[164] = 2.85493723;
    CURVE_IN_V[165] = 1.432464;  CURVE_OUT_V[165] = 2.84506876;
    CURVE_IN_V[166] = 1.4411456;  CURVE_OUT_V[166] = 2.83486193;
    CURVE_IN_V[167] = 1.4498272;  CURVE_OUT_V[167] = 2.8242918;
    CURVE_IN_V[168] = 1.4585088;  CURVE_OUT_V[168] = 2.81333036;
    CURVE_IN_V[169] = 1.4671904;  CURVE_OUT_V[169] = 2.80194605;
    CURVE_IN_V[170] = 1.475872;  CURVE_OUT_V[170] = 2.79010307;
    CURVE_IN_V[171] = 1.4845536;  CURVE_OUT_V[171] = 2.77776058;
    CURVE_IN_V[172] = 1.4932352;  CURVE_OUT_V[172] = 2.76487168;
    CURVE_IN_V[173] = 1.5019168;  CURVE_OUT_V[173] = 2.75138207;
    CURVE_IN_V[174] = 1.5105984;  CURVE_OUT_V[174] = 2.73722838;
    CURVE_IN_V[175] = 1.51928;  CURVE_OUT_V[175] = 2.72233597;
    CURVE_IN_V[176] = 1.5279616;  CURVE_OUT_V[176] = 2.70661599;
    CURVE_IN_V[177] = 1.5366432;  CURVE_OUT_V[177] = 2.68996147;
    CURVE_IN_V[178] = 1.5453248;  CURVE_OUT_V[178] = 2.67224192;
    CURVE_IN_V[179] = 1.5540064;  CURVE_OUT_V[179] = 2.65329594;
    CURVE_IN_V[180] = 1.562688;  CURVE_OUT_V[180] = 2.63292067;
    CURVE_IN_V[181] = 1.5713696;  CURVE_OUT_V[181] = 2.61085702;
    CURVE_IN_V[182] = 1.5800512;  CURVE_OUT_V[182] = 2.58676868;
    CURVE_IN_V[183] = 1.5887328;  CURVE_OUT_V[183] = 2.56021394;
    CURVE_IN_V[184] = 1.5974144;  CURVE_OUT_V[184] = 2.53061266;
    CURVE_IN_V[185] = 1.606096;  CURVE_OUT_V[185] = 2.49722657;
    CURVE_IN_V[186] = 1.6147776;  CURVE_OUT_V[186] = 2.45921199;
    CURVE_IN_V[187] = 1.6234592;  CURVE_OUT_V[187] = 2.41585103;
    CURVE_IN_V[188] = 1.6321408;  CURVE_OUT_V[188] = 2.36693867;
    CURVE_IN_V[189] = 1.6408224;  CURVE_OUT_V[189] = 2.31291943;
    CURVE_IN_V[190] = 1.649504;  CURVE_OUT_V[190] = 2.25454399;
    CURVE_IN_V[191] = 1.6581856;  CURVE_OUT_V[191] = 2.19252103;
    CURVE_IN_V[192] = 1.6668672;  CURVE_OUT_V[192] = 2.1274414;
    CURVE_IN_V[193] = 1.6755488;  CURVE_OUT_V[193] = 2.05981972;
    CURVE_IN_V[194] = 1.6842304;  CURVE_OUT_V[194] = 1.99013419;
    CURVE_IN_V[195] = 1.692912;  CURVE_OUT_V[195] = 1.91884621;
    CURVE_IN_V[196] = 1.7015936;  CURVE_OUT_V[196] = 1.84640791;
    CURVE_IN_V[197] = 1.7102752;  CURVE_OUT_V[197] = 1.77326452;
    CURVE_IN_V[198] = 1.7189568;  CURVE_OUT_V[198] = 1.69985532;
    CURVE_IN_V[199] = 1.7276384;  CURVE_OUT_V[199] = 1.6266141;
    CURVE_IN_V[200] = 1.73632;  CURVE_OUT_V[200] = 1.5539694;
    CURVE_IN_V[201] = 1.7450016;  CURVE_OUT_V[201] = 1.48234404;
    CURVE_IN_V[202] = 1.7536832;  CURVE_OUT_V[202] = 1.41215322;
    CURVE_IN_V[203] = 1.7623648;  CURVE_OUT_V[203] = 1.34380071;
    CURVE_IN_V[204] = 1.7710464;  CURVE_OUT_V[204] = 1.27767249;
    CURVE_IN_V[205] = 1.779728;  CURVE_OUT_V[205] = 1.21412785;
    CURVE_IN_V[206] = 1.7884096;  CURVE_OUT_V[206] = 1.15348826;
    CURVE_IN_V[207] = 1.7970912;  CURVE_OUT_V[207] = 1.09602503;
    CURVE_IN_V[208] = 1.8057728;  CURVE_OUT_V[208] = 1.04194762;
    CURVE_IN_V[209] = 1.8144544;  CURVE_OUT_V[209] = 0.991394802;
    CURVE_IN_V[210] = 1.823136;  CURVE_OUT_V[210] = 0.944431001;
    CURVE_IN_V[211] = 1.8318176;  CURVE_OUT_V[211] = 0.901048994;
    CURVE_IN_V[212] = 1.8404992;  CURVE_OUT_V[212] = 0.861176671;
    CURVE_IN_V[213] = 1.8491808;  CURVE_OUT_V[213] = 0.824680163;
    CURVE_IN_V[214] = 1.8578624;  CURVE_OUT_V[214] = 0.79135693;
    CURVE_IN_V[215] = 1.866544;  CURVE_OUT_V[215] = 0.760930349;
    CURVE_IN_V[216] = 1.8752256;  CURVE_OUT_V[216] = 0.733069382;
    CURVE_IN_V[217] = 1.8839072;  CURVE_OUT_V[217] = 0.707431508;
    CURVE_IN_V[218] = 1.8925888;  CURVE_OUT_V[218] = 0.683701267;
    CURVE_IN_V[219] = 1.9012704;  CURVE_OUT_V[219] = 0.661608205;
    CURVE_IN_V[220] = 1.909952;  CURVE_OUT_V[220] = 0.640928321;
    CURVE_IN_V[221] = 1.9186336;  CURVE_OUT_V[221] = 0.62147818;
    CURVE_IN_V[222] = 1.9273152;  CURVE_OUT_V[222] = 0.603107437;
    CURVE_IN_V[223] = 1.9359968;  CURVE_OUT_V[223] = 0.585692066;
    CURVE_IN_V[224] = 1.9446784;  CURVE_OUT_V[224] = 0.569128852;
    CURVE_IN_V[225] = 1.95336;  CURVE_OUT_V[225] = 0.553331097;
    CURVE_IN_V[226] = 1.9620416;  CURVE_OUT_V[226] = 0.538225305;
    CURVE_IN_V[227] = 1.9707232;  CURVE_OUT_V[227] = 0.523748633;
    CURVE_IN_V[228] = 1.9794048;  CURVE_OUT_V[228] = 0.509846916;
    CURVE_IN_V[229] = 1.9880864;  CURVE_OUT_V[229] = 0.496473117;
    CURVE_IN_V[230] = 1.996768;  CURVE_OUT_V[230] = 0.483586119;
    CURVE_IN_V[231] = 2.0054496;  CURVE_OUT_V[231] = 0.471149751;
    CURVE_IN_V[232] = 2.0141312;  CURVE_OUT_V[232] = 0.459132014;
    CURVE_IN_V[233] = 2.0228128;  CURVE_OUT_V[233] = 0.447504453;
    CURVE_IN_V[234] = 2.0314944;  CURVE_OUT_V[234] = 0.43624164;
    CURVE_IN_V[235] = 2.040176;  CURVE_OUT_V[235] = 0.425320756;
    CURVE_IN_V[236] = 2.0488576;  CURVE_OUT_V[236] = 0.414721236;
    CURVE_IN_V[237] = 2.0575392;  CURVE_OUT_V[237] = 0.404424479;
    CURVE_IN_V[238] = 2.0662208;  CURVE_OUT_V[238] = 0.394413601;
    CURVE_IN_V[239] = 2.0749024;  CURVE_OUT_V[239] = 0.384673226;
    CURVE_IN_V[240] = 2.083584;  CURVE_OUT_V[240] = 0.375189311;
    CURVE_IN_V[241] = 2.0922656;  CURVE_OUT_V[241] = 0.365948994;
    CURVE_IN_V[242] = 2.1009472;  CURVE_OUT_V[242] = 0.356940462;
    CURVE_IN_V[243] = 2.1096288;  CURVE_OUT_V[243] = 0.348152841;
    CURVE_IN_V[244] = 2.1183104;  CURVE_OUT_V[244] = 0.3395761;
    CURVE_IN_V[245] = 2.126992;  CURVE_OUT_V[245] = 0.331200961;
    CURVE_IN_V[246] = 2.1356736;  CURVE_OUT_V[246] = 0.32301883;
    CURVE_IN_V[247] = 2.1443552;  CURVE_OUT_V[247] = 0.315021728;
    CURVE_IN_V[248] = 2.1530368;  CURVE_OUT_V[248] = 0.307202237;
    CURVE_IN_V[249] = 2.1617184;  CURVE_OUT_V[249] = 0.299553447;
    CURVE_IN_V[250] = 2.1704;  CURVE_OUT_V[250] = 0.292068911;
    CURVE_IN_V[251] = 2.1790816;  CURVE_OUT_V[251] = 0.284742606;
    CURVE_IN_V[252] = 2.1877632;  CURVE_OUT_V[252] = 0.277568898;
    CURVE_IN_V[253] = 2.1964448;  CURVE_OUT_V[253] = 0.270542507;
    CURVE_IN_V[254] = 2.2051264;  CURVE_OUT_V[254] = 0.263658483;
    CURVE_IN_V[255] = 2.213808;  CURVE_OUT_V[255] = 0.256912175;
    CURVE_IN_V[256] = 2.2224896;  CURVE_OUT_V[256] = 0.250299213;
    CURVE_IN_V[257] = 2.2311712;  CURVE_OUT_V[257] = 0.243815482;
    CURVE_IN_V[258] = 2.2398528;  CURVE_OUT_V[258] = 0.237457109;
    CURVE_IN_V[259] = 2.2485344;  CURVE_OUT_V[259] = 0.231220442;
    CURVE_IN_V[260] = 2.257216;  CURVE_OUT_V[260] = 0.225102033;
    CURVE_IN_V[261] = 2.2658976;  CURVE_OUT_V[261] = 0.219098629;
    CURVE_IN_V[262] = 2.2745792;  CURVE_OUT_V[262] = 0.213207157;
    CURVE_IN_V[263] = 2.2832608;  CURVE_OUT_V[263] = 0.207424713;
    CURVE_IN_V[264] = 2.2919424;  CURVE_OUT_V[264] = 0.201748552;
    CURVE_IN_V[265] = 2.300624;  CURVE_OUT_V[265] = 0.19617608;
    CURVE_IN_V[266] = 2.3093056;  CURVE_OUT_V[266] = 0.19070485;
    CURVE_IN_V[267] = 2.3179872;  CURVE_OUT_V[267] = 0.185332554;
    CURVE_IN_V[268] = 2.3266688;  CURVE_OUT_V[268] = 0.180057029;
    CURVE_IN_V[269] = 2.3353504;  CURVE_OUT_V[269] = 0.174876258;
    CURVE_IN_V[270] = 2.344032;  CURVE_OUT_V[270] = 0.169788393;
    CURVE_IN_V[271] = 2.3527136;  CURVE_OUT_V[271] = 0.164791794;
    CURVE_IN_V[272] = 2.3613952;  CURVE_OUT_V[272] = 0.159885112;
    CURVE_IN_V[273] = 2.3700768;  CURVE_OUT_V[273] = 0.155067438;
    CURVE_IN_V[274] = 2.3787584;  CURVE_OUT_V[274] = 0.15033847;
    CURVE_IN_V[275] = 2.38744;  CURVE_OUT_V[275] = 0.145698349;
    CURVE_IN_V[276] = 2.3961216;  CURVE_OUT_V[276] = 0.141146495;
    CURVE_IN_V[277] = 2.4048032;  CURVE_OUT_V[277] = 0.136680428;
    CURVE_IN_V[278] = 2.4134848;  CURVE_OUT_V[278] = 0.132296671;
    CURVE_IN_V[279] = 2.4221664;  CURVE_OUT_V[279] = 0.127992189;
    CURVE_IN_V[280] = 2.430848;  CURVE_OUT_V[280] = 0.123764711;
    CURVE_IN_V[281] = 2.4395296;  CURVE_OUT_V[281] = 0.119612514;
    CURVE_IN_V[282] = 2.4482112;  CURVE_OUT_V[282] = 0.115534202;
    CURVE_IN_V[283] = 2.4568928;  CURVE_OUT_V[283] = 0.111528584;
    CURVE_IN_V[284] = 2.4655744;  CURVE_OUT_V[284] = 0.107594609;
    CURVE_IN_V[285] = 2.474256;  CURVE_OUT_V[285] = 0.103731327;
    CURVE_IN_V[286] = 2.4829376;  CURVE_OUT_V[286] = 0.0999378755;
    CURVE_IN_V[287] = 2.4916192;  CURVE_OUT_V[287] = 0.0962134687;
    CURVE_IN_V[288] = 2.5003008;  CURVE_OUT_V[288] = 0.09255739;
    CURVE_IN_V[289] = 2.5089824;  CURVE_OUT_V[289] = 0.0889689918;
    CURVE_IN_V[290] = 2.517664;  CURVE_OUT_V[290] = 0.0854476938;
    CURVE_IN_V[291] = 2.5263456;  CURVE_OUT_V[291] = 0.0819929839;
    CURVE_IN_V[292] = 2.5350272;  CURVE_OUT_V[292] = 0.0786044202;
    CURVE_IN_V[293] = 2.5437088;  CURVE_OUT_V[293] = 0.0752816328;
    CURVE_IN_V[294] = 2.5523904;  CURVE_OUT_V[294] = 0.0720243272;
    CURVE_IN_V[295] = 2.561072;  CURVE_OUT_V[295] = 0.0688322882;
    CURVE_IN_V[296] = 2.5697536;  CURVE_OUT_V[296] = 0.0657053838;
    CURVE_IN_V[297] = 2.5784352;  CURVE_OUT_V[297] = 0.0626435699;
    CURVE_IN_V[298] = 2.5871168;  CURVE_OUT_V[298] = 0.0596468958;
    CURVE_IN_V[299] = 2.5957984;  CURVE_OUT_V[299] = 0.0567155094;
    CURVE_IN_V[300] = 2.60448;  CURVE_OUT_V[300] = 0.0538496631;
    CURVE_IN_V[301] = 2.6131616;  CURVE_OUT_V[301] = 0.0510497191;
    CURVE_IN_V[302] = 2.6218432;  CURVE_OUT_V[302] = 0.0483161553;
    CURVE_IN_V[303] = 2.6305248;  CURVE_OUT_V[303] = 0.0456495704;
    CURVE_IN_V[304] = 2.6392064;  CURVE_OUT_V[304] = 0.0430506883;
    CURVE_IN_V[305] = 2.647888;  CURVE_OUT_V[305] = 0.0405203615;
    CURVE_IN_V[306] = 2.6565696;  CURVE_OUT_V[306] = 0.0380595729;
    CURVE_IN_V[307] = 2.6652512;  CURVE_OUT_V[307] = 0.0356694356;
    CURVE_IN_V[308] = 2.6739328;  CURVE_OUT_V[308] = 0.0333511903;
    CURVE_IN_V[309] = 2.6826144;  CURVE_OUT_V[309] = 0.031106199;
    CURVE_IN_V[310] = 2.691296;  CURVE_OUT_V[310] = 0.0289359348;
    CURVE_IN_V[311] = 2.6999776;  CURVE_OUT_V[311] = 0.0268419674;
    CURVE_IN_V[312] = 2.7086592;  CURVE_OUT_V[312] = 0.0248259422;
    CURVE_IN_V[313] = 2.7173408;  CURVE_OUT_V[313] = 0.0228895541;
    CURVE_IN_V[314] = 2.7260224;  CURVE_OUT_V[314] = 0.0210345138;
    CURVE_IN_V[315] = 2.734704;  CURVE_OUT_V[315] = 0.0192625073;
    CURVE_IN_V[316] = 2.7433856;  CURVE_OUT_V[316] = 0.0175751479;
    CURVE_IN_V[317] = 2.7520672;  CURVE_OUT_V[317] = 0.015973921;
    CURVE_IN_V[318] = 2.7607488;  CURVE_OUT_V[318] = 0.0144601231;
    CURVE_IN_V[319] = 2.7694304;  CURVE_OUT_V[319] = 0.0130347949;
    CURVE_IN_V[320] = 2.778112;  CURVE_OUT_V[320] = 0.0116986526;
    CURVE_IN_V[321] = 2.7867936;  CURVE_OUT_V[321] = 0.0104520182;
    CURVE_IN_V[322] = 2.7954752;  CURVE_OUT_V[322] = 0.00929475311;
    CURVE_IN_V[323] = 2.8041568;  CURVE_OUT_V[323] = 0.0082261988;
    CURVE_IN_V[324] = 2.8128384;  CURVE_OUT_V[324] = 0.00724512881;
    CURVE_IN_V[325] = 2.82152;  CURVE_OUT_V[325] = 0.00634971593;
    CURVE_IN_V[326] = 2.8302016;  CURVE_OUT_V[326] = 0.00553751879;
    CURVE_IN_V[327] = 2.8388832;  CURVE_OUT_V[327] = 0.00480549056;
    CURVE_IN_V[328] = 2.8475648;  CURVE_OUT_V[328] = 0.00415001176;
    CURVE_IN_V[329] = 2.8562464;  CURVE_OUT_V[329] = 0.00356694693;
    CURVE_IN_V[330] = 2.864928;  CURVE_OUT_V[330] = 0.00305172362;
    CURVE_IN_V[331] = 2.8736096;  CURVE_OUT_V[331] = 0.00259943001;
    CURVE_IN_V[332] = 2.8822912;  CURVE_OUT_V[332] = 0.00220492569;
    CURVE_IN_V[333] = 2.8909728;  CURVE_OUT_V[333] = 0.00186295917;
    CURVE_IN_V[334] = 2.8996544;  CURVE_OUT_V[334] = 0.00156828495;
    CURVE_IN_V[335] = 2.908336;  CURVE_OUT_V[335] = 0.00131577311;
    CURVE_IN_V[336] = 2.9170176;  CURVE_OUT_V[336] = 0.00110050544;
    CURVE_IN_V[337] = 2.9256992;  CURVE_OUT_V[337] = 0.000917853547;
    CURVE_IN_V[338] = 2.9343808;  CURVE_OUT_V[338] = 0.000763536296;
    CURVE_IN_V[339] = 2.9430624;  CURVE_OUT_V[339] = 0.000633656084;
    CURVE_IN_V[340] = 2.951744;  CURVE_OUT_V[340] = 0.000524715093;
    CURVE_IN_V[341] = 2.9604256;  CURVE_OUT_V[341] = 0.000433614236;
    CURVE_IN_V[342] = 2.9691072;  CURVE_OUT_V[342] = 0.000357638315;
    CURVE_IN_V[343] = 2.9777888;  CURVE_OUT_V[343] = 0.000294431238;
    CURVE_IN_V[344] = 2.9864704;  CURVE_OUT_V[344] = 0.000241965003;
    CURVE_IN_V[345] = 2.995152;  CURVE_OUT_V[345] = 0.000198505637;
    CURVE_IN_V[346] = 3.0038336;  CURVE_OUT_V[346] = 0.000162578601;
    CURVE_IN_V[347] = 3.0125152;  CURVE_OUT_V[347] = 0.000132935479;
    CURVE_IN_V[348] = 3.0211968;  CURVE_OUT_V[348] = 0.000108523065;
    CURVE_IN_V[349] = 3.0298784;  CURVE_OUT_V[349] = 8.84554665e-05;
    CURVE_IN_V[350] = 3.03856;  CURVE_OUT_V[350] = 7.19894244e-05;
    CURVE_IN_V[351] = 3.0472416;  CURVE_OUT_V[351] = 5.85027768e-05;
    CURVE_IN_V[352] = 3.0559232;  CURVE_OUT_V[352] = 4.74758639e-05;
    CURVE_IN_V[353] = 3.0646048;  CURVE_OUT_V[353] = 3.84755684e-05;
    CURVE_IN_V[354] = 3.0732864;  CURVE_OUT_V[354] = 3.11416815e-05;
    CURVE_IN_V[355] = 3.081968;  CURVE_OUT_V[355] = 2.51752876e-05;
    CURVE_IN_V[356] = 3.0906496;  CURVE_OUT_V[356] = 2.03288895e-05;
    CURVE_IN_V[357] = 3.0993312;  CURVE_OUT_V[357] = 1.63980279e-05;
    CURVE_IN_V[358] = 3.1080128;  CURVE_OUT_V[358] = 1.32141808e-05;
    CURVE_IN_V[359] = 3.1166944;  CURVE_OUT_V[359] = 1.0638761e-05;
    CURVE_IN_V[360] = 3.125376;  CURVE_OUT_V[360] = 8.55805043e-06;
    CURVE_IN_V[361] = 3.1340576;  CURVE_OUT_V[361] = 6.87893897e-06;
    CURVE_IN_V[362] = 3.1427392;  CURVE_OUT_V[362] = 5.52534755e-06;
    CURVE_IN_V[363] = 3.1514208;  CURVE_OUT_V[363] = 4.43523603e-06;
    CURVE_IN_V[364] = 3.1601024;  CURVE_OUT_V[364] = 3.5581073e-06;
    CURVE_IN_V[365] = 3.168784;  CURVE_OUT_V[365] = 2.85293198e-06;
    CURVE_IN_V[366] = 3.1774656;  CURVE_OUT_V[366] = 2.28642821e-06;
    CURVE_IN_V[367] = 3.1861472;  CURVE_OUT_V[367] = 1.83163999e-06;
    CURVE_IN_V[368] = 3.1948288;  CURVE_OUT_V[368] = 1.46676576e-06;
    CURVE_IN_V[369] = 3.2035104;  CURVE_OUT_V[369] = 1.17419577e-06;
    CURVE_IN_V[370] = 3.212192;  CURVE_OUT_V[370] = 9.39723167e-07;
    CURVE_IN_V[371] = 3.2208736;  CURVE_OUT_V[371] = 7.51898986e-07;
    CURVE_IN_V[372] = 3.2295552;  CURVE_OUT_V[372] = 6.01505996e-07;
    CURVE_IN_V[373] = 3.2382368;  CURVE_OUT_V[373] = 4.81130437e-07;
    CURVE_IN_V[374] = 3.2469184;  CURVE_OUT_V[374] = 3.84814071e-07;
    CURVE_IN_V[375] = 3.2556;  CURVE_OUT_V[375] = 3.07772021e-07;
    CURVE_IN_V[376] = 3.2642816;  CURVE_OUT_V[376] = 2.46164298e-07;
    CURVE_IN_V[377] = 3.2729632;  CURVE_OUT_V[377] = 1.96911104e-07;
    CURVE_IN_V[378] = 3.2816448;  CURVE_OUT_V[378] = 1.57543703e-07;
    CURVE_IN_V[379] = 3.2903264;  CURVE_OUT_V[379] = 1.26084163e-07;
    CURVE_IN_V[380] = 3.299008;  CURVE_OUT_V[380] = 1.00948495e-07;
    CURVE_IN_V[381] = 3.3076896;  CURVE_OUT_V[381] = 8.08687025e-08;
    CURVE_IN_V[382] = 3.3163712;  CURVE_OUT_V[382] = 6.4830107e-08;
    CURVE_IN_V[383] = 3.3250528;  CURVE_OUT_V[383] = 5.2021009e-08;
    CURVE_IN_V[384] = 3.3337344;  CURVE_OUT_V[384] = 4.17922698e-08;
    CURVE_IN_V[385] = 3.342416;  CURVE_OUT_V[385] = 3.36248921e-08;
    CURVE_IN_V[386] = 3.3510976;  CURVE_OUT_V[386] = 2.71040253e-08;
    CURVE_IN_V[387] = 3.3597792;  CURVE_OUT_V[387] = 2.18981356e-08;
    CURVE_IN_V[388] = 3.3684608;  CURVE_OUT_V[388] = 1.7742323e-08;
    CURVE_IN_V[389] = 3.3771424;  CURVE_OUT_V[389] = 1.44249639e-08;
    CURVE_IN_V[390] = 3.385824;  CURVE_OUT_V[390] = 1.1777022e-08;
    CURVE_IN_V[391] = 3.3945056;  CURVE_OUT_V[391] = 9.66349479e-09;
    CURVE_IN_V[392] = 3.4031872;  CURVE_OUT_V[392] = 7.97657539e-09;
    CURVE_IN_V[393] = 3.4118688;  CURVE_OUT_V[393] = 6.63018233e-09;
    CURVE_IN_V[394] = 3.4205504;  CURVE_OUT_V[394] = 5.55558851e-09;
    CURVE_IN_V[395] = 3.429232;  CURVE_OUT_V[395] = 4.69792626e-09;
    CURVE_IN_V[396] = 3.4379136;  CURVE_OUT_V[396] = 4.01339674e-09;
    CURVE_IN_V[397] = 3.4465952;  CURVE_OUT_V[397] = 3.46703853e-09;
    CURVE_IN_V[398] = 3.4552768;  CURVE_OUT_V[398] = 3.03094629e-09;
    CURVE_IN_V[399] = 3.4639584;  CURVE_OUT_V[399] = 2.68284797e-09;
    CURVE_IN_V[400] = 3.47264;  CURVE_OUT_V[400] = 2.40496871e-09;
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
// NOTE 2. Load. The output drives C_LOAD_F farads to ground. Its default, 200
//         fF, is the load on net aout at instance ro_vco/xinv12 of the parent
//         netlist: explicit capacitance 200 fF (cout 200 fF). It was measured
//         in ngspice with those cards alone on the node, the node driven rail
//         to rail and back by a ramp of 207.9 ps 10%-90%, as (charge in on
//         the rise - charge in on the fall) / (2 x swing), which cancels
//         static conduction. Override per instance, e.g. #(.C_LOAD_F(4e-13))
//         for twice the default; 0.0 is the block's own deck with nothing
//         attached.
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
//         (1016 ps, the longest edge in the table). The DC transfer is
//         therefore the measured one, while an input ramping toward the
//         threshold keeps postponing the update and the output does not move
//         ahead of its delay.
//
// NOTE 8. Load axis. Measured at 0 fF, 100 fF, 200 fF, 400 fF, 800 fF, that
//         is 0, 0.5, 1, 2, 4 times the default: zero is the unloaded deck,
//         and 0.5x to 4x spans a factor of 8 around the default for an
//         instance whose fan-out differs from the one measured. Between
//         points delay and time constant are interpolated linearly in load:
//         predicting each interior point from its neighbours, the worst error
//         is 7.87 ps linear in load and 73.2 ps linear in log(load). Outside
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
