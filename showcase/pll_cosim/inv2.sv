`timescale 1fs/1fs
// inv2: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 192.8 ps rising, 224.3 ps falling), 0.5x..2x.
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
  output s2r_nets_pkg::s2r_v out_v,
  input  s2r_nets_pkg::s2r_c out_c,   // F and pin count, summed load on out_v (see NOTE 4)
  output s2r_nets_pkg::s2r_c in_c   // F, pin capacitance of in_v, published (see NOTE 16)
);

  // A procedure cannot assign a net: the logic writes out_v__d and this assign drives out_v.
  real out_v__d;
  assign out_v = out_v__d;

  // Switching point and rails, from the measured static curve (see NOTE 5)
  localparam real V_THRESHOLD = 1.724864221;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999948;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 2.14989933e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999741;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.7862464;  // V, 10%-90% of the characterized input range, 0.0..3.482808 V

  // Edge timing by input slew (see NOTE 6)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;            // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;   // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 5.608039061e-10;  // s, longest input-event gap read as one ramp (see NOTE 7)
  localparam real T_QUIET_S       = 1.01426474e-09;   // s, settle delay for a change that does not cross (see NOTE 8)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Load axis (see NOTE 9)
  localparam int  N_LOAD    = 5;  // table entries

  // Load net (see NOTE 4)
  localparam real C_LOAD_DEFAULT_F = 1.998e-13;        // F, C_LOAD_F's default, the measured context load
  localparam real LOAD_ALLOW_S     = 7.858099231e-12;  // s, the load axis's worst interpolation error
  localparam bit  LOAD_LOG_INTERP  = 1'b0;             // the load axis is interpolated in log(load)

  // Slew x load tables, set by their initializers and never written (see NOTE 10)
  real SLEW_S [0:N_SLEW-1] = '{9.640286574e-11, 1.415933029e-10, 2.079675045e-10, 3.054557105e-10, 4.486431248e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 9.99e-14, 1.998e-13, 3.996e-13, 7.992e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.587822989e-11, 4.085901539e-11, 4.647314735e-11, 5.273094226e-11, 5.961248685e-11},
    '{7.882041601e-11, 8.966217504e-11, 1.036326236e-10, 1.202309067e-10, 1.393529201e-10},
    '{1.176471221e-10, 1.279212779e-10, 1.437040904e-10, 1.662634847e-10, 1.933692513e-10},
    '{1.958367884e-10, 2.055771171e-10, 2.204762932e-10, 2.432842352e-10, 2.780650728e-10},
    '{3.526618112e-10, 3.619858757e-10, 3.761143174e-10, 3.976132807e-10, 4.304144952e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.438680622e-11, 4.823591654e-11, 5.318376329e-11, 5.911321988e-11, 6.589942081e-11},
    '{1.12677259e-10, 1.191931842e-10, 1.299242722e-10, 1.428081637e-10, 1.587485924e-10},
    '{1.797152473e-10, 1.854257814e-10, 1.949417961e-10, 2.105326408e-10, 2.323470084e-10},
    '{3.140844008e-10, 3.19138775e-10, 3.274141428e-10, 3.409844663e-10, 3.630905907e-10},
    '{5.829202459e-10, 5.875367317e-10, 5.948660435e-10, 6.066436615e-10, 6.25712855e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.47344841e-11, 3.109862957e-11, 3.998438406e-11, 5.197376682e-11, 6.814004522e-11},
    '{5.790414559e-11, 6.237524048e-11, 7.140416309e-11, 8.678666213e-11, 1.083530284e-10},
    '{9.780869153e-11, 9.944855625e-11, 1.048535238e-10, 1.166652878e-10, 1.383892782e-10},
    '{1.812232374e-10, 1.812235026e-10, 1.81969766e-10, 1.874759452e-10, 2.016251008e-10},
    '{3.480522826e-10, 3.480524494e-10, 3.480523028e-10, 3.480530227e-10, 3.516710436e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.033343025e-11, 3.53814923e-11, 4.262775319e-11, 5.345214358e-11, 6.858774881e-11},
    '{9.274703965e-11, 9.553184461e-11, 1.016459819e-10, 1.12989139e-10, 1.305836207e-10},
    '{1.618292503e-10, 1.618670744e-10, 1.648533766e-10, 1.725735353e-10, 1.876989639e-10},
    '{3.00519956e-10, 3.005201146e-10, 3.005204686e-10, 3.022823878e-10, 3.109405693e-10},
    '{5.779012981e-10, 5.779014698e-10, 5.77901503e-10, 5.779020386e-10, 5.779543475e-10}};

  // State
  real         in_prev;                 // V, input at the previous input event
  real         t_prev_s;                // s, time of the previous input event
  bit          in_above;                // input side of V_THRESHOLD
  bit          edge_active;             // an edge process is running
  bit          slew_reported;           // clamp warning already given
  bit          rows_ready = 1'b0;       // the per-slew rows at C_LOAD_F are set
  real t_pd_rise_row_s [0:N_SLEW-1];    // s, T_PD_RISE_S at C_LOAD_F
  real t_pd_fall_row_s [0:N_SLEW-1];    // s, T_PD_FALL_S at C_LOAD_F
  real tau_rise_row_s  [0:N_SLEW-1];    // s, TAU_RISE_S at C_LOAD_F
  real tau_fall_row_s  [0:N_SLEW-1];    // s, TAU_FALL_S at C_LOAD_F
  real         c_load_f;                // F, the load the rows were picked at
  bit          load_clamp_reported;     // load clamp warning already given
  bit          load_said;               // which load is in use, already reported
  bit          load_mismatch_reported;  // C_LOAD_F mismatch warning already given
  int unsigned plan_id;                 // a running process stops when this moves on (see NOTE 11)
  real CURVE_IN_V  [0:400];             // V, DC sweep input points, uniform (see NOTE 12)
  real CURVE_OUT_V [0:400];             // V, output at each point
  bit  curve_loaded = 1'b0;             // set once load_curve() has filled the table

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

  // The load in use: the published sum when a pin or a composition publishes on out_c, else C_LOAD_F (see NOTE 4).
  function automatic real load_in_use();
    if (out_c.n_pub > 0 || out_c.n_fix > 0) return out_c.c_f;
    return C_LOAD_F;
  endfunction

  // Delay at the middle slew and load c, interpolated in load as pick_load_rows does.
  function automatic real t_pd_mid_at(input real c, input bit rising);
    real f;
    int  k, j;
    j = N_SLEW / 2;
    if (c < LOAD_F[0]) c = LOAD_F[0];
    if (c > LOAD_F[N_LOAD-1]) c = LOAD_F[N_LOAD-1];
    k = 0;
    while (k < N_LOAD - 2 && c > LOAD_F[k+1]) k++;
    if (LOAD_F[k] > 0.0 && LOAD_LOG_INTERP)
      f = $ln(c / LOAD_F[k]) / $ln(LOAD_F[k+1] / LOAD_F[k]);
    else
      f = (c - LOAD_F[k]) / (LOAD_F[k+1] - LOAD_F[k]);
    if (rising) return T_PD_RISE_S[k][j] + f * (T_PD_RISE_S[k+1][j] - T_PD_RISE_S[k][j]);
    return T_PD_FALL_S[k][j] + f * (T_PD_FALL_S[k+1][j] - T_PD_FALL_S[k][j]);
  endfunction

  // The per-slew rows at the load in use: linear in load, the load clamped to LOAD_F (see NOTE 9).
  function automatic void pick_load_rows();
    real c, f;
    int  k;
    c = load_in_use();
    c_load_f = c;
    if (c < LOAD_F[0] || c > LOAD_F[N_LOAD-1]) begin
`ifndef SPICE2RNM_NO_ASSERT
      if (!load_clamp_reported) begin
        load_clamp_reported = 1'b1;
        $warning("%m: load %0.4g F is outside the characterized %0.4g..%0.4g F; delay and time constant are held at the nearest table end. Reported once.", c, LOAD_F[0], LOAD_F[N_LOAD-1]);
      end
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
        // Slow input: segment already elapsed before crossing (see NOTE 13).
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
      // Segments never move the output away from v_to (see NOTE 14).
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
      // Time zero is the operating point (see NOTE 15).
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
      // The exponential may start before the crossing (see NOTE 13).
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

  // A change of the published load picks the rows again (see NOTE 4).
  always @(out_c.c_f or out_c.n_pub or out_c.n_fix) begin : on_load
    real d_r, d_f;
    pick_load_rows();
`ifndef SPICE2RNM_NO_ASSERT
    if ((out_c.n_pub > 0 || out_c.n_fix > 0) && !load_said) begin
      load_said = 1'b1;
      $info("%m: load %0.4g F on out_c, from %0d published pin(s) and %0d fixed part(s); C_LOAD_F (%0.4g F) is not used while the load is published.", out_c.c_f, out_c.n_pub, out_c.n_fix, C_LOAD_F);
    end
    if ((out_c.n_pub > 0 || out_c.n_fix > 0) && C_LOAD_F != C_LOAD_DEFAULT_F && !load_mismatch_reported) begin
      d_r = t_pd_mid_at(out_c.c_f, 1'b1) - t_pd_mid_at(C_LOAD_F, 1'b1);
      d_f = t_pd_mid_at(out_c.c_f, 1'b0) - t_pd_mid_at(C_LOAD_F, 1'b0);
      if (d_r < 0.0) d_r = -d_r;
      if (d_f < 0.0) d_f = -d_f;
      if (d_r > LOAD_ALLOW_S || d_f > LOAD_ALLOW_S) begin
        load_mismatch_reported = 1'b1;
        $warning("%m: C_LOAD_F = %0.4g F and the published load %0.4g F on out_c give delays %0.3g ps apart at the middle slew, more than the load axis's %0.3g ps interpolation error; the published load is used.", C_LOAD_F, out_c.c_f, ((d_r > d_f) ? d_r : d_f) * 1.0e12, LOAD_ALLOW_S * 1.0e12);
      end
    end
`endif
  end

`ifndef SPICE2RNM_NO_ASSERT
  // Checks: input inside the characterized range, output not NaN; each reports once.
  localparam real DOMAIN_LO  = 0.0;
  localparam real DOMAIN_HI  = 3.482808;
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

  // DC transfer curve table: one (input, output) point per row, volts (see NOTE 12).
  function automatic void load_curve();
    CURVE_IN_V[  0] = 0.0;  CURVE_OUT_V[  0] = 3.29999948;
    CURVE_IN_V[  1] = 0.00870702;  CURVE_OUT_V[  1] = 3.29999936;
    CURVE_IN_V[  2] = 0.01741404;  CURVE_OUT_V[  2] = 3.2999992;
    CURVE_IN_V[  3] = 0.02612106;  CURVE_OUT_V[  3] = 3.29999901;
    CURVE_IN_V[  4] = 0.03482808;  CURVE_OUT_V[  4] = 3.29999877;
    CURVE_IN_V[  5] = 0.0435351;  CURVE_OUT_V[  5] = 3.29999847;
    CURVE_IN_V[  6] = 0.05224212;  CURVE_OUT_V[  6] = 3.29999811;
    CURVE_IN_V[  7] = 0.06094914;  CURVE_OUT_V[  7] = 3.29999765;
    CURVE_IN_V[  8] = 0.06965616;  CURVE_OUT_V[  8] = 3.29999709;
    CURVE_IN_V[  9] = 0.07836318;  CURVE_OUT_V[  9] = 3.29999639;
    CURVE_IN_V[ 10] = 0.0870702;  CURVE_OUT_V[ 10] = 3.29999553;
    CURVE_IN_V[ 11] = 0.09577722;  CURVE_OUT_V[ 11] = 3.29999446;
    CURVE_IN_V[ 12] = 0.10448424;  CURVE_OUT_V[ 12] = 3.29999315;
    CURVE_IN_V[ 13] = 0.11319126;  CURVE_OUT_V[ 13] = 3.29999153;
    CURVE_IN_V[ 14] = 0.12189828;  CURVE_OUT_V[ 14] = 3.29998953;
    CURVE_IN_V[ 15] = 0.1306053;  CURVE_OUT_V[ 15] = 3.29998708;
    CURVE_IN_V[ 16] = 0.13931232;  CURVE_OUT_V[ 16] = 3.29998406;
    CURVE_IN_V[ 17] = 0.14801934;  CURVE_OUT_V[ 17] = 3.29998035;
    CURVE_IN_V[ 18] = 0.15672636;  CURVE_OUT_V[ 18] = 3.2999758;
    CURVE_IN_V[ 19] = 0.16543338;  CURVE_OUT_V[ 19] = 3.29997023;
    CURVE_IN_V[ 20] = 0.1741404;  CURVE_OUT_V[ 20] = 3.29996342;
    CURVE_IN_V[ 21] = 0.18284742;  CURVE_OUT_V[ 21] = 3.2999551;
    CURVE_IN_V[ 22] = 0.19155444;  CURVE_OUT_V[ 22] = 3.29994496;
    CURVE_IN_V[ 23] = 0.20026146;  CURVE_OUT_V[ 23] = 3.29993261;
    CURVE_IN_V[ 24] = 0.20896848;  CURVE_OUT_V[ 24] = 3.29991762;
    CURVE_IN_V[ 25] = 0.2176755;  CURVE_OUT_V[ 25] = 3.29989943;
    CURVE_IN_V[ 26] = 0.22638252;  CURVE_OUT_V[ 26] = 3.29987742;
    CURVE_IN_V[ 27] = 0.23508954;  CURVE_OUT_V[ 27] = 3.29985082;
    CURVE_IN_V[ 28] = 0.24379656;  CURVE_OUT_V[ 28] = 3.29981874;
    CURVE_IN_V[ 29] = 0.25250358;  CURVE_OUT_V[ 29] = 3.29978014;
    CURVE_IN_V[ 30] = 0.2612106;  CURVE_OUT_V[ 30] = 3.29973378;
    CURVE_IN_V[ 31] = 0.26991762;  CURVE_OUT_V[ 31] = 3.29967822;
    CURVE_IN_V[ 32] = 0.27862464;  CURVE_OUT_V[ 32] = 3.2996118;
    CURVE_IN_V[ 33] = 0.28733166;  CURVE_OUT_V[ 33] = 3.29953259;
    CURVE_IN_V[ 34] = 0.29603868;  CURVE_OUT_V[ 34] = 3.29943835;
    CURVE_IN_V[ 35] = 0.3047457;  CURVE_OUT_V[ 35] = 3.29932656;
    CURVE_IN_V[ 36] = 0.31345272;  CURVE_OUT_V[ 36] = 3.29919438;
    CURVE_IN_V[ 37] = 0.32215974;  CURVE_OUT_V[ 37] = 3.2990386;
    CURVE_IN_V[ 38] = 0.33086676;  CURVE_OUT_V[ 38] = 3.29885572;
    CURVE_IN_V[ 39] = 0.33957378;  CURVE_OUT_V[ 39] = 3.29864191;
    CURVE_IN_V[ 40] = 0.3482808;  CURVE_OUT_V[ 40] = 3.29839307;
    CURVE_IN_V[ 41] = 0.35698782;  CURVE_OUT_V[ 41] = 3.29810489;
    CURVE_IN_V[ 42] = 0.36569484;  CURVE_OUT_V[ 42] = 3.29777295;
    CURVE_IN_V[ 43] = 0.37440186;  CURVE_OUT_V[ 43] = 3.29739274;
    CURVE_IN_V[ 44] = 0.38310888;  CURVE_OUT_V[ 44] = 3.29695984;
    CURVE_IN_V[ 45] = 0.3918159;  CURVE_OUT_V[ 45] = 3.29647003;
    CURVE_IN_V[ 46] = 0.40052292;  CURVE_OUT_V[ 46] = 3.29591934;
    CURVE_IN_V[ 47] = 0.40922994;  CURVE_OUT_V[ 47] = 3.29530424;
    CURVE_IN_V[ 48] = 0.41793696;  CURVE_OUT_V[ 48] = 3.29462169;
    CURVE_IN_V[ 49] = 0.42664398;  CURVE_OUT_V[ 49] = 3.29386923;
    CURVE_IN_V[ 50] = 0.435351;  CURVE_OUT_V[ 50] = 3.29304504;
    CURVE_IN_V[ 51] = 0.44405802;  CURVE_OUT_V[ 51] = 3.29214794;
    CURVE_IN_V[ 52] = 0.45276504;  CURVE_OUT_V[ 52] = 3.29117742;
    CURVE_IN_V[ 53] = 0.46147206;  CURVE_OUT_V[ 53] = 3.2901336;
    CURVE_IN_V[ 54] = 0.47017908;  CURVE_OUT_V[ 54] = 3.28901718;
    CURVE_IN_V[ 55] = 0.4788861;  CURVE_OUT_V[ 55] = 3.28782938;
    CURVE_IN_V[ 56] = 0.48759312;  CURVE_OUT_V[ 56] = 3.28657186;
    CURVE_IN_V[ 57] = 0.49630014;  CURVE_OUT_V[ 57] = 3.28524664;
    CURVE_IN_V[ 58] = 0.50500716;  CURVE_OUT_V[ 58] = 3.28385601;
    CURVE_IN_V[ 59] = 0.51371418;  CURVE_OUT_V[ 59] = 3.28240246;
    CURVE_IN_V[ 60] = 0.5224212;  CURVE_OUT_V[ 60] = 3.28088859;
    CURVE_IN_V[ 61] = 0.53112822;  CURVE_OUT_V[ 61] = 3.27931704;
    CURVE_IN_V[ 62] = 0.53983524;  CURVE_OUT_V[ 62] = 3.27769043;
    CURVE_IN_V[ 63] = 0.54854226;  CURVE_OUT_V[ 63] = 3.27601134;
    CURVE_IN_V[ 64] = 0.55724928;  CURVE_OUT_V[ 64] = 3.27428222;
    CURVE_IN_V[ 65] = 0.5659563;  CURVE_OUT_V[ 65] = 3.27250541;
    CURVE_IN_V[ 66] = 0.57466332;  CURVE_OUT_V[ 66] = 3.27068306;
    CURVE_IN_V[ 67] = 0.58337034;  CURVE_OUT_V[ 67] = 3.26881718;
    CURVE_IN_V[ 68] = 0.59207736;  CURVE_OUT_V[ 68] = 3.2669096;
    CURVE_IN_V[ 69] = 0.60078438;  CURVE_OUT_V[ 69] = 3.26496195;
    CURVE_IN_V[ 70] = 0.6094914;  CURVE_OUT_V[ 70] = 3.2629757;
    CURVE_IN_V[ 71] = 0.61819842;  CURVE_OUT_V[ 71] = 3.26095213;
    CURVE_IN_V[ 72] = 0.62690544;  CURVE_OUT_V[ 72] = 3.25889238;
    CURVE_IN_V[ 73] = 0.63561246;  CURVE_OUT_V[ 73] = 3.25679742;
    CURVE_IN_V[ 74] = 0.64431948;  CURVE_OUT_V[ 74] = 3.25466805;
    CURVE_IN_V[ 75] = 0.6530265;  CURVE_OUT_V[ 75] = 3.25250497;
    CURVE_IN_V[ 76] = 0.66173352;  CURVE_OUT_V[ 76] = 3.25030873;
    CURVE_IN_V[ 77] = 0.67044054;  CURVE_OUT_V[ 77] = 3.24807979;
    CURVE_IN_V[ 78] = 0.67914756;  CURVE_OUT_V[ 78] = 3.24581849;
    CURVE_IN_V[ 79] = 0.68785458;  CURVE_OUT_V[ 79] = 3.24352507;
    CURVE_IN_V[ 80] = 0.6965616;  CURVE_OUT_V[ 80] = 3.24119969;
    CURVE_IN_V[ 81] = 0.70526862;  CURVE_OUT_V[ 81] = 3.23884244;
    CURVE_IN_V[ 82] = 0.71397564;  CURVE_OUT_V[ 82] = 3.23645334;
    CURVE_IN_V[ 83] = 0.72268266;  CURVE_OUT_V[ 83] = 3.23403235;
    CURVE_IN_V[ 84] = 0.73138968;  CURVE_OUT_V[ 84] = 3.23157935;
    CURVE_IN_V[ 85] = 0.7400967;  CURVE_OUT_V[ 85] = 3.22909421;
    CURVE_IN_V[ 86] = 0.74880372;  CURVE_OUT_V[ 86] = 3.22657673;
    CURVE_IN_V[ 87] = 0.75751074;  CURVE_OUT_V[ 87] = 3.22402666;
    CURVE_IN_V[ 88] = 0.76621776;  CURVE_OUT_V[ 88] = 3.22144373;
    CURVE_IN_V[ 89] = 0.77492478;  CURVE_OUT_V[ 89] = 3.21882763;
    CURVE_IN_V[ 90] = 0.7836318;  CURVE_OUT_V[ 90] = 3.21617803;
    CURVE_IN_V[ 91] = 0.79233882;  CURVE_OUT_V[ 91] = 3.21349455;
    CURVE_IN_V[ 92] = 0.80104584;  CURVE_OUT_V[ 92] = 3.21077679;
    CURVE_IN_V[ 93] = 0.80975286;  CURVE_OUT_V[ 93] = 3.20802433;
    CURVE_IN_V[ 94] = 0.81845988;  CURVE_OUT_V[ 94] = 3.20523671;
    CURVE_IN_V[ 95] = 0.8271669;  CURVE_OUT_V[ 95] = 3.20241348;
    CURVE_IN_V[ 96] = 0.83587392;  CURVE_OUT_V[ 96] = 3.19955411;
    CURVE_IN_V[ 97] = 0.84458094;  CURVE_OUT_V[ 97] = 3.19665811;
    CURVE_IN_V[ 98] = 0.85328796;  CURVE_OUT_V[ 98] = 3.19372491;
    CURVE_IN_V[ 99] = 0.86199498;  CURVE_OUT_V[ 99] = 3.19075396;
    CURVE_IN_V[100] = 0.870702;  CURVE_OUT_V[100] = 3.18774467;
    CURVE_IN_V[101] = 0.87940902;  CURVE_OUT_V[101] = 3.18469641;
    CURVE_IN_V[102] = 0.88811604;  CURVE_OUT_V[102] = 3.18160856;
    CURVE_IN_V[103] = 0.89682306;  CURVE_OUT_V[103] = 3.17848044;
    CURVE_IN_V[104] = 0.90553008;  CURVE_OUT_V[104] = 3.17531138;
    CURVE_IN_V[105] = 0.9142371;  CURVE_OUT_V[105] = 3.17210064;
    CURVE_IN_V[106] = 0.92294412;  CURVE_OUT_V[106] = 3.1688475;
    CURVE_IN_V[107] = 0.93165114;  CURVE_OUT_V[107] = 3.16555118;
    CURVE_IN_V[108] = 0.94035816;  CURVE_OUT_V[108] = 3.16221087;
    CURVE_IN_V[109] = 0.94906518;  CURVE_OUT_V[109] = 3.15882575;
    CURVE_IN_V[110] = 0.9577722;  CURVE_OUT_V[110] = 3.15539495;
    CURVE_IN_V[111] = 0.96647922;  CURVE_OUT_V[111] = 3.15191757;
    CURVE_IN_V[112] = 0.97518624;  CURVE_OUT_V[112] = 3.14839267;
    CURVE_IN_V[113] = 0.98389326;  CURVE_OUT_V[113] = 3.1448193;
    CURVE_IN_V[114] = 0.99260028;  CURVE_OUT_V[114] = 3.14119642;
    CURVE_IN_V[115] = 1.0013073;  CURVE_OUT_V[115] = 3.137523;
    CURVE_IN_V[116] = 1.01001432;  CURVE_OUT_V[116] = 3.13379794;
    CURVE_IN_V[117] = 1.01872134;  CURVE_OUT_V[117] = 3.13002009;
    CURVE_IN_V[118] = 1.02742836;  CURVE_OUT_V[118] = 3.12618828;
    CURVE_IN_V[119] = 1.03613538;  CURVE_OUT_V[119] = 3.12230126;
    CURVE_IN_V[120] = 1.0448424;  CURVE_OUT_V[120] = 3.11835774;
    CURVE_IN_V[121] = 1.05354942;  CURVE_OUT_V[121] = 3.11435638;
    CURVE_IN_V[122] = 1.06225644;  CURVE_OUT_V[122] = 3.11029577;
    CURVE_IN_V[123] = 1.07096346;  CURVE_OUT_V[123] = 3.10617445;
    CURVE_IN_V[124] = 1.07967048;  CURVE_OUT_V[124] = 3.10199089;
    CURVE_IN_V[125] = 1.0883775;  CURVE_OUT_V[125] = 3.09774348;
    CURVE_IN_V[126] = 1.09708452;  CURVE_OUT_V[126] = 3.09343056;
    CURVE_IN_V[127] = 1.10579154;  CURVE_OUT_V[127] = 3.08905037;
    CURVE_IN_V[128] = 1.11449856;  CURVE_OUT_V[128] = 3.08460108;
    CURVE_IN_V[129] = 1.12320558;  CURVE_OUT_V[129] = 3.08008078;
    CURVE_IN_V[130] = 1.1319126;  CURVE_OUT_V[130] = 3.07548745;
    CURVE_IN_V[131] = 1.14061962;  CURVE_OUT_V[131] = 3.07081899;
    CURVE_IN_V[132] = 1.14932664;  CURVE_OUT_V[132] = 3.06607318;
    CURVE_IN_V[133] = 1.15803366;  CURVE_OUT_V[133] = 3.06124772;
    CURVE_IN_V[134] = 1.16674068;  CURVE_OUT_V[134] = 3.05634015;
    CURVE_IN_V[135] = 1.1754477;  CURVE_OUT_V[135] = 3.05134791;
    CURVE_IN_V[136] = 1.18415472;  CURVE_OUT_V[136] = 3.04626831;
    CURVE_IN_V[137] = 1.19286174;  CURVE_OUT_V[137] = 3.04109851;
    CURVE_IN_V[138] = 1.20156876;  CURVE_OUT_V[138] = 3.0358355;
    CURVE_IN_V[139] = 1.21027578;  CURVE_OUT_V[139] = 3.03047615;
    CURVE_IN_V[140] = 1.2189828;  CURVE_OUT_V[140] = 3.0250171;
    CURVE_IN_V[141] = 1.22768982;  CURVE_OUT_V[141] = 3.01945483;
    CURVE_IN_V[142] = 1.23639684;  CURVE_OUT_V[142] = 3.01378563;
    CURVE_IN_V[143] = 1.24510386;  CURVE_OUT_V[143] = 3.00800554;
    CURVE_IN_V[144] = 1.25381088;  CURVE_OUT_V[144] = 3.00211037;
    CURVE_IN_V[145] = 1.2625179;  CURVE_OUT_V[145] = 2.99609568;
    CURVE_IN_V[146] = 1.27122492;  CURVE_OUT_V[146] = 2.98995676;
    CURVE_IN_V[147] = 1.27993194;  CURVE_OUT_V[147] = 2.98368858;
    CURVE_IN_V[148] = 1.28863896;  CURVE_OUT_V[148] = 2.97728579;
    CURVE_IN_V[149] = 1.29734598;  CURVE_OUT_V[149] = 2.97074267;
    CURVE_IN_V[150] = 1.306053;  CURVE_OUT_V[150] = 2.96405313;
    CURVE_IN_V[151] = 1.31476002;  CURVE_OUT_V[151] = 2.95721063;
    CURVE_IN_V[152] = 1.32346704;  CURVE_OUT_V[152] = 2.95020818;
    CURVE_IN_V[153] = 1.33217406;  CURVE_OUT_V[153] = 2.94303824;
    CURVE_IN_V[154] = 1.34088108;  CURVE_OUT_V[154] = 2.93569273;
    CURVE_IN_V[155] = 1.3495881;  CURVE_OUT_V[155] = 2.92816292;
    CURVE_IN_V[156] = 1.35829512;  CURVE_OUT_V[156] = 2.9204394;
    CURVE_IN_V[157] = 1.36700214;  CURVE_OUT_V[157] = 2.91251194;
    CURVE_IN_V[158] = 1.37570916;  CURVE_OUT_V[158] = 2.90436949;
    CURVE_IN_V[159] = 1.38441618;  CURVE_OUT_V[159] = 2.89599997;
    CURVE_IN_V[160] = 1.3931232;  CURVE_OUT_V[160] = 2.88739024;
    CURVE_IN_V[161] = 1.40183022;  CURVE_OUT_V[161] = 2.87852592;
    CURVE_IN_V[162] = 1.41053724;  CURVE_OUT_V[162] = 2.8693912;
    CURVE_IN_V[163] = 1.41924426;  CURVE_OUT_V[163] = 2.85996869;
    CURVE_IN_V[164] = 1.42795128;  CURVE_OUT_V[164] = 2.85023917;
    CURVE_IN_V[165] = 1.4366583;  CURVE_OUT_V[165] = 2.8401813;
    CURVE_IN_V[166] = 1.44536532;  CURVE_OUT_V[166] = 2.82977132;
    CURVE_IN_V[167] = 1.45407234;  CURVE_OUT_V[167] = 2.81898262;
    CURVE_IN_V[168] = 1.46277936;  CURVE_OUT_V[168] = 2.80778527;
    CURVE_IN_V[169] = 1.47148638;  CURVE_OUT_V[169] = 2.79614544;
    CURVE_IN_V[170] = 1.4801934;  CURVE_OUT_V[170] = 2.78402461;
    CURVE_IN_V[171] = 1.48890042;  CURVE_OUT_V[171] = 2.7713787;
    CURVE_IN_V[172] = 1.49760744;  CURVE_OUT_V[172] = 2.75815685;
    CURVE_IN_V[173] = 1.50631446;  CURVE_OUT_V[173] = 2.74429992;
    CURVE_IN_V[174] = 1.51502148;  CURVE_OUT_V[174] = 2.72973856;
    CURVE_IN_V[175] = 1.5237285;  CURVE_OUT_V[175] = 2.71439062;
    CURVE_IN_V[176] = 1.53243552;  CURVE_OUT_V[176] = 2.69815768;
    CURVE_IN_V[177] = 1.54114254;  CURVE_OUT_V[177] = 2.68092044;
    CURVE_IN_V[178] = 1.54984956;  CURVE_OUT_V[178] = 2.66253223;
    CURVE_IN_V[179] = 1.55855658;  CURVE_OUT_V[179] = 2.64281005;
    CURVE_IN_V[180] = 1.5672636;  CURVE_OUT_V[180] = 2.62152181;
    CURVE_IN_V[181] = 1.57597062;  CURVE_OUT_V[181] = 2.59836827;
    CURVE_IN_V[182] = 1.58467764;  CURVE_OUT_V[182] = 2.57295793;
    CURVE_IN_V[183] = 1.59338466;  CURVE_OUT_V[183] = 2.54477502;
    CURVE_IN_V[184] = 1.60209168;  CURVE_OUT_V[184] = 2.51314898;
    CURVE_IN_V[185] = 1.6107987;  CURVE_OUT_V[185] = 2.47726251;
    CURVE_IN_V[186] = 1.61950572;  CURVE_OUT_V[186] = 2.43628954;
    CURVE_IN_V[187] = 1.62821274;  CURVE_OUT_V[187] = 2.38974162;
    CURVE_IN_V[188] = 1.63691976;  CURVE_OUT_V[188] = 2.33778834;
    CURVE_IN_V[189] = 1.64562678;  CURVE_OUT_V[189] = 2.28110474;
    CURVE_IN_V[190] = 1.6543338;  CURVE_OUT_V[190] = 2.22044904;
    CURVE_IN_V[191] = 1.66304082;  CURVE_OUT_V[191] = 2.15646759;
    CURVE_IN_V[192] = 1.67174784;  CURVE_OUT_V[192] = 2.08970739;
    CURVE_IN_V[193] = 1.68045486;  CURVE_OUT_V[193] = 2.0206635;
    CURVE_IN_V[194] = 1.68916188;  CURVE_OUT_V[194] = 1.94980733;
    CURVE_IN_V[195] = 1.6978689;  CURVE_OUT_V[195] = 1.87759858;
    CURVE_IN_V[196] = 1.70657592;  CURVE_OUT_V[196] = 1.80448924;
    CURVE_IN_V[197] = 1.71528294;  CURVE_OUT_V[197] = 1.73092496;
    CURVE_IN_V[198] = 1.72398996;  CURVE_OUT_V[198] = 1.65734563;
    CURVE_IN_V[199] = 1.73269698;  CURVE_OUT_V[199] = 1.58418582;
    CURVE_IN_V[200] = 1.741404;  CURVE_OUT_V[200] = 1.51187462;
    CURVE_IN_V[201] = 1.75011102;  CURVE_OUT_V[201] = 1.44083443;
    CURVE_IN_V[202] = 1.75881804;  CURVE_OUT_V[202] = 1.37147795;
    CURVE_IN_V[203] = 1.76752506;  CURVE_OUT_V[203] = 1.30420285;
    CURVE_IN_V[204] = 1.77623208;  CURVE_OUT_V[204] = 1.2393838;
    CURVE_IN_V[205] = 1.7849391;  CURVE_OUT_V[205] = 1.17736196;
    CURVE_IN_V[206] = 1.79364612;  CURVE_OUT_V[206] = 1.11843282;
    CURVE_IN_V[207] = 1.80235314;  CURVE_OUT_V[207] = 1.06283382;
    CURVE_IN_V[208] = 1.81106016;  CURVE_OUT_V[208] = 1.01073394;
    CURVE_IN_V[209] = 1.81976718;  CURVE_OUT_V[209] = 0.962227612;
    CURVE_IN_V[210] = 1.8284742;  CURVE_OUT_V[210] = 0.91733502;
    CURVE_IN_V[211] = 1.83718122;  CURVE_OUT_V[211] = 0.876007932;
    CURVE_IN_V[212] = 1.84588824;  CURVE_OUT_V[212] = 0.838135464;
    CURVE_IN_V[213] = 1.85459526;  CURVE_OUT_V[213] = 0.80354093;
    CURVE_IN_V[214] = 1.86330228;  CURVE_OUT_V[214] = 0.771972935;
    CURVE_IN_V[215] = 1.8720093;  CURVE_OUT_V[215] = 0.743113809;
    CURVE_IN_V[216] = 1.88071632;  CURVE_OUT_V[216] = 0.716616956;
    CURVE_IN_V[217] = 1.88942334;  CURVE_OUT_V[217] = 0.692150804;
    CURVE_IN_V[218] = 1.89813036;  CURVE_OUT_V[218] = 0.669425061;
    CURVE_IN_V[219] = 1.90683738;  CURVE_OUT_V[219] = 0.648197202;
    CURVE_IN_V[220] = 1.9155444;  CURVE_OUT_V[220] = 0.628268289;
    CURVE_IN_V[221] = 1.92425142;  CURVE_OUT_V[221] = 0.609475566;
    CURVE_IN_V[222] = 1.93295844;  CURVE_OUT_V[222] = 0.591685206;
    CURVE_IN_V[223] = 1.94166546;  CURVE_OUT_V[223] = 0.574786256;
    CURVE_IN_V[224] = 1.95037248;  CURVE_OUT_V[224] = 0.558685868;
    CURVE_IN_V[225] = 1.9590795;  CURVE_OUT_V[225] = 0.543305621;
    CURVE_IN_V[226] = 1.96778652;  CURVE_OUT_V[226] = 0.528578685;
    CURVE_IN_V[227] = 1.97649354;  CURVE_OUT_V[227] = 0.514447636;
    CURVE_IN_V[228] = 1.98520056;  CURVE_OUT_V[228] = 0.500862752;
    CURVE_IN_V[229] = 1.99390758;  CURVE_OUT_V[229] = 0.487780678;
    CURVE_IN_V[230] = 2.0026146;  CURVE_OUT_V[230] = 0.475163368;
    CURVE_IN_V[231] = 2.01132162;  CURVE_OUT_V[231] = 0.462977237;
    CURVE_IN_V[232] = 2.02002864;  CURVE_OUT_V[232] = 0.451192477;
    CURVE_IN_V[233] = 2.02873566;  CURVE_OUT_V[233] = 0.439782505;
    CURVE_IN_V[234] = 2.03744268;  CURVE_OUT_V[234] = 0.4287235;
    CURVE_IN_V[235] = 2.0461497;  CURVE_OUT_V[235] = 0.417994032;
    CURVE_IN_V[236] = 2.05485672;  CURVE_OUT_V[236] = 0.407574743;
    CURVE_IN_V[237] = 2.06356374;  CURVE_OUT_V[237] = 0.397448086;
    CURVE_IN_V[238] = 2.07227076;  CURVE_OUT_V[238] = 0.387598103;
    CURVE_IN_V[239] = 2.08097778;  CURVE_OUT_V[239] = 0.378010234;
    CURVE_IN_V[240] = 2.0896848;  CURVE_OUT_V[240] = 0.36867116;
    CURVE_IN_V[241] = 2.09839182;  CURVE_OUT_V[241] = 0.359568659;
    CURVE_IN_V[242] = 2.10709884;  CURVE_OUT_V[242] = 0.350691494;
    CURVE_IN_V[243] = 2.11580586;  CURVE_OUT_V[243] = 0.342029303;
    CURVE_IN_V[244] = 2.12451288;  CURVE_OUT_V[244] = 0.333572516;
    CURVE_IN_V[245] = 2.1332199;  CURVE_OUT_V[245] = 0.325312271;
    CURVE_IN_V[246] = 2.14192692;  CURVE_OUT_V[246] = 0.31724035;
    CURVE_IN_V[247] = 2.15063394;  CURVE_OUT_V[247] = 0.309349115;
    CURVE_IN_V[248] = 2.15934096;  CURVE_OUT_V[248] = 0.301631458;
    CURVE_IN_V[249] = 2.16804798;  CURVE_OUT_V[249] = 0.29408075;
    CURVE_IN_V[250] = 2.176755;  CURVE_OUT_V[250] = 0.286690803;
    CURVE_IN_V[251] = 2.18546202;  CURVE_OUT_V[251] = 0.27945583;
    CURVE_IN_V[252] = 2.19416904;  CURVE_OUT_V[252] = 0.272370413;
    CURVE_IN_V[253] = 2.20287606;  CURVE_OUT_V[253] = 0.265429472;
    CURVE_IN_V[254] = 2.21158308;  CURVE_OUT_V[254] = 0.258628241;
    CURVE_IN_V[255] = 2.2202901;  CURVE_OUT_V[255] = 0.251962238;
    CURVE_IN_V[256] = 2.22899712;  CURVE_OUT_V[256] = 0.24542725;
    CURVE_IN_V[257] = 2.23770414;  CURVE_OUT_V[257] = 0.239019309;
    CURVE_IN_V[258] = 2.24641116;  CURVE_OUT_V[258] = 0.232734677;
    CURVE_IN_V[259] = 2.25511818;  CURVE_OUT_V[259] = 0.226569826;
    CURVE_IN_V[260] = 2.2638252;  CURVE_OUT_V[260] = 0.220521429;
    CURVE_IN_V[261] = 2.27253222;  CURVE_OUT_V[261] = 0.214586342;
    CURVE_IN_V[262] = 2.28123924;  CURVE_OUT_V[262] = 0.208761597;
    CURVE_IN_V[263] = 2.28994626;  CURVE_OUT_V[263] = 0.203044387;
    CURVE_IN_V[264] = 2.29865328;  CURVE_OUT_V[264] = 0.197432061;
    CURVE_IN_V[265] = 2.3073603;  CURVE_OUT_V[265] = 0.191922117;
    CURVE_IN_V[266] = 2.31606732;  CURVE_OUT_V[266] = 0.186512195;
    CURVE_IN_V[267] = 2.32477434;  CURVE_OUT_V[267] = 0.181200081;
    CURVE_IN_V[268] = 2.33348136;  CURVE_OUT_V[268] = 0.175983705;
    CURVE_IN_V[269] = 2.34218838;  CURVE_OUT_V[269] = 0.170861165;
    CURVE_IN_V[270] = 2.3508954;  CURVE_OUT_V[270] = 0.165830755;
    CURVE_IN_V[271] = 2.35960242;  CURVE_OUT_V[271] = 0.160891044;
    CURVE_IN_V[272] = 2.36830944;  CURVE_OUT_V[272] = 0.156041006;
    CURVE_IN_V[273] = 2.37701646;  CURVE_OUT_V[273] = 0.151280205;
    CURVE_IN_V[274] = 2.38572348;  CURVE_OUT_V[274] = 0.146608747;
    CURVE_IN_V[275] = 2.3944305;  CURVE_OUT_V[275] = 0.142026325;
    CURVE_IN_V[276] = 2.40313752;  CURVE_OUT_V[276] = 0.137530815;
    CURVE_IN_V[277] = 2.41184454;  CURVE_OUT_V[277] = 0.133118763;
    CURVE_IN_V[278] = 2.42055156;  CURVE_OUT_V[278] = 0.128786965;
    CURVE_IN_V[279] = 2.42925858;  CURVE_OUT_V[279] = 0.124532999;
    CURVE_IN_V[280] = 2.4379656;  CURVE_OUT_V[280] = 0.120355043;
    CURVE_IN_V[281] = 2.44667262;  CURVE_OUT_V[281] = 0.116251641;
    CURVE_IN_V[282] = 2.45537964;  CURVE_OUT_V[282] = 0.11222156;
    CURVE_IN_V[283] = 2.46408666;  CURVE_OUT_V[283] = 0.108263718;
    CURVE_IN_V[284] = 2.47279368;  CURVE_OUT_V[284] = 0.104377141;
    CURVE_IN_V[285] = 2.4815007;  CURVE_OUT_V[285] = 0.100560945;
    CURVE_IN_V[286] = 2.49020772;  CURVE_OUT_V[286] = 0.0968143241;
    CURVE_IN_V[287] = 2.49891474;  CURVE_OUT_V[287] = 0.0931365447;
    CURVE_IN_V[288] = 2.50762176;  CURVE_OUT_V[288] = 0.0895269421;
    CURVE_IN_V[289] = 2.51632878;  CURVE_OUT_V[289] = 0.0859849202;
    CURVE_IN_V[290] = 2.5250358;  CURVE_OUT_V[290] = 0.0825099517;
    CURVE_IN_V[291] = 2.53374282;  CURVE_OUT_V[291] = 0.0791015798;
    CURVE_IN_V[292] = 2.54244984;  CURVE_OUT_V[292] = 0.0757594204;
    CURVE_IN_V[293] = 2.55115686;  CURVE_OUT_V[293] = 0.072483165;
    CURVE_IN_V[294] = 2.55986388;  CURVE_OUT_V[294] = 0.0692725847;
    CURVE_IN_V[295] = 2.5685709;  CURVE_OUT_V[295] = 0.0661275343;
    CURVE_IN_V[296] = 2.57727792;  CURVE_OUT_V[296] = 0.0630479568;
    CURVE_IN_V[297] = 2.58598494;  CURVE_OUT_V[297] = 0.060033889;
    CURVE_IN_V[298] = 2.59469196;  CURVE_OUT_V[298] = 0.0570854667;
    CURVE_IN_V[299] = 2.60339898;  CURVE_OUT_V[299] = 0.0542029304;
    CURVE_IN_V[300] = 2.612106;  CURVE_OUT_V[300] = 0.0513866314;
    CURVE_IN_V[301] = 2.62081302;  CURVE_OUT_V[301] = 0.0486370371;
    CURVE_IN_V[302] = 2.62952004;  CURVE_OUT_V[302] = 0.0459547366;
    CURVE_IN_V[303] = 2.63822706;  CURVE_OUT_V[303] = 0.0433404452;
    CURVE_IN_V[304] = 2.64693408;  CURVE_OUT_V[304] = 0.0407950079;
    CURVE_IN_V[305] = 2.6556411;  CURVE_OUT_V[305] = 0.0383194017;
    CURVE_IN_V[306] = 2.66434812;  CURVE_OUT_V[306] = 0.0359147352;
    CURVE_IN_V[307] = 2.67305514;  CURVE_OUT_V[307] = 0.0335822468;
    CURVE_IN_V[308] = 2.68176216;  CURVE_OUT_V[308] = 0.0313232982;
    CURVE_IN_V[309] = 2.69046918;  CURVE_OUT_V[309] = 0.029139365;
    CURVE_IN_V[310] = 2.6991762;  CURVE_OUT_V[310] = 0.0270320221;
    CURVE_IN_V[311] = 2.70788322;  CURVE_OUT_V[311] = 0.0250029231;
    CURVE_IN_V[312] = 2.71659024;  CURVE_OUT_V[312] = 0.0230537748;
    CURVE_IN_V[313] = 2.72529726;  CURVE_OUT_V[313] = 0.0211863028;
    CURVE_IN_V[314] = 2.73400428;  CURVE_OUT_V[314] = 0.0194022121;
    CURVE_IN_V[315] = 2.7427113;  CURVE_OUT_V[315] = 0.017703138;
    CURVE_IN_V[316] = 2.75141832;  CURVE_OUT_V[316] = 0.0160905915;
    CURVE_IN_V[317] = 2.76012534;  CURVE_OUT_V[317] = 0.014565897;
    CURVE_IN_V[318] = 2.76883236;  CURVE_OUT_V[318] = 0.0131301259;
    CURVE_IN_V[319] = 2.77753938;  CURVE_OUT_V[319] = 0.0117840258;
    CURVE_IN_V[320] = 2.7862464;  CURVE_OUT_V[320] = 0.0105279505;
    CURVE_IN_V[321] = 2.79495342;  CURVE_OUT_V[321] = 0.00936179195;
    CURVE_IN_V[322] = 2.80366044;  CURVE_OUT_V[322] = 0.00828491976;
    CURVE_IN_V[323] = 2.81236746;  CURVE_OUT_V[323] = 0.00729613126;
    CURVE_IN_V[324] = 2.82107448;  CURVE_OUT_V[324] = 0.00639361743;
    CURVE_IN_V[325] = 2.8297815;  CURVE_OUT_V[325] = 0.00557494807;
    CURVE_IN_V[326] = 2.83848852;  CURVE_OUT_V[326] = 0.00483707945;
    CURVE_IN_V[327] = 2.84719554;  CURVE_OUT_V[327] = 0.00417638621;
    CURVE_IN_V[328] = 2.85590256;  CURVE_OUT_V[328] = 0.00358871792;
    CURVE_IN_V[329] = 2.86460958;  CURVE_OUT_V[329] = 0.0030694782;
    CURVE_IN_V[330] = 2.8733166;  CURVE_OUT_V[330] = 0.0026137231;
    CURVE_IN_V[331] = 2.88202362;  CURVE_OUT_V[331] = 0.00221627314;
    CURVE_IN_V[332] = 2.89073064;  CURVE_OUT_V[332] = 0.00187183241;
    CURVE_IN_V[333] = 2.89943766;  CURVE_OUT_V[333] = 0.00157510748;
    CURVE_IN_V[334] = 2.90814468;  CURVE_OUT_V[334] = 0.00132091889;
    CURVE_IN_V[335] = 2.9168517;  CURVE_OUT_V[335] = 0.00110429917;
    CURVE_IN_V[336] = 2.92555872;  CURVE_OUT_V[336] = 0.000920572514;
    CURVE_IN_V[337] = 2.93426574;  CURVE_OUT_V[337] = 0.000765413545;
    CURVE_IN_V[338] = 2.94297276;  CURVE_OUT_V[338] = 0.000634884471;
    CURVE_IN_V[339] = 2.95167978;  CURVE_OUT_V[339] = 0.000525451879;
    CURVE_IN_V[340] = 2.9603868;  CURVE_OUT_V[340] = 0.000433985852;
    CURVE_IN_V[341] = 2.96909382;  CURVE_OUT_V[341] = 0.000357745021;
    CURVE_IN_V[342] = 2.97780084;  CURVE_OUT_V[342] = 0.00029435147;
    CURVE_IN_V[343] = 2.98650786;  CURVE_OUT_V[343] = 0.000241759281;
    CURVE_IN_V[344] = 2.99521488;  CURVE_OUT_V[344] = 0.000198219975;
    CURVE_IN_V[345] = 3.0039219;  CURVE_OUT_V[345] = 0.00016224741;
    CURVE_IN_V[346] = 3.01262892;  CURVE_OUT_V[346] = 0.000132583995;
    CURVE_IN_V[347] = 3.02133594;  CURVE_OUT_V[347] = 0.000108169343;
    CURVE_IN_V[348] = 3.03004296;  CURVE_OUT_V[348] = 8.81120069e-05;
    CURVE_IN_V[349] = 3.03874998;  CURVE_OUT_V[349] = 7.1664476e-05;
    CURVE_IN_V[350] = 3.047457;  CURVE_OUT_V[350] = 5.82013841e-05;
    CURVE_IN_V[351] = 3.05616402;  CURVE_OUT_V[351] = 4.72006935e-05;
    CURVE_IN_V[352] = 3.06487104;  CURVE_OUT_V[352] = 3.82275601e-05;
    CURVE_IN_V[353] = 3.07357806;  CURVE_OUT_V[353] = 3.09205559e-05;
    CURVE_IN_V[354] = 3.08228508;  CURVE_OUT_V[354] = 2.49799376e-05;
    CURVE_IN_V[355] = 3.0909921;  CURVE_OUT_V[355] = 2.01576785e-05;
    CURVE_IN_V[356] = 3.09969912;  CURVE_OUT_V[356] = 1.62490132e-05;
    CURVE_IN_V[357] = 3.10840614;  CURVE_OUT_V[357] = 1.30852784e-05;
    CURVE_IN_V[358] = 3.11711316;  CURVE_OUT_V[358] = 1.05278627e-05;
    CURVE_IN_V[359] = 3.12582018;  CURVE_OUT_V[359] = 8.46310554e-06;
    CURVE_IN_V[360] = 3.1345272;  CURVE_OUT_V[360] = 6.79800776e-06;
    CURVE_IN_V[361] = 3.14323422;  CURVE_OUT_V[361] = 5.45663372e-06;
    CURVE_IN_V[362] = 3.15194124;  CURVE_OUT_V[362] = 4.37710362e-06;
    CURVE_IN_V[363] = 3.16064826;  CURVE_OUT_V[363] = 3.50908642e-06;
    CURVE_IN_V[364] = 3.16935528;  CURVE_OUT_V[364] = 2.81171667e-06;
    CURVE_IN_V[365] = 3.1780623;  CURVE_OUT_V[365] = 2.25186911e-06;
    CURVE_IN_V[366] = 3.18676932;  CURVE_OUT_V[366] = 1.8027337e-06;
    CURVE_IN_V[367] = 3.19547634;  CURVE_OUT_V[367] = 1.4426424e-06;
    CURVE_IN_V[368] = 3.20418336;  CURVE_OUT_V[368] = 1.15410584e-06;
    CURVE_IN_V[369] = 3.21289038;  CURVE_OUT_V[369] = 9.23024335e-07;
    CURVE_IN_V[370] = 3.2215974;  CURVE_OUT_V[370] = 7.38043368e-07;
    CURVE_IN_V[371] = 3.23030442;  CURVE_OUT_V[371] = 5.9002826e-07;
    CURVE_IN_V[372] = 3.23901144;  CURVE_OUT_V[372] = 4.71636858e-07;
    CURVE_IN_V[373] = 3.24771846;  CURVE_OUT_V[373] = 3.76972645e-07;
    CURVE_IN_V[374] = 3.25642548;  CURVE_OUT_V[374] = 3.01303648e-07;
    CURVE_IN_V[375] = 3.2651325;  CURVE_OUT_V[375] = 2.40835007e-07;
    CURVE_IN_V[376] = 3.27383952;  CURVE_OUT_V[376] = 1.9252525e-07;
    CURVE_IN_V[377] = 3.28254654;  CURVE_OUT_V[377] = 1.53938064e-07;
    CURVE_IN_V[378] = 3.29125356;  CURVE_OUT_V[378] = 1.23122856e-07;
    CURVE_IN_V[379] = 3.29996058;  CURVE_OUT_V[379] = 9.85186135e-08;
    CURVE_IN_V[380] = 3.3086676;  CURVE_OUT_V[380] = 7.88765961e-08;
    CURVE_IN_V[381] = 3.31737462;  CURVE_OUT_V[381] = 6.31982259e-08;
    CURVE_IN_V[382] = 3.32608164;  CURVE_OUT_V[382] = 5.06852303e-08;
    CURVE_IN_V[383] = 3.33478866;  CURVE_OUT_V[383] = 4.06996485e-08;
    CURVE_IN_V[384] = 3.34349568;  CURVE_OUT_V[384] = 3.27317669e-08;
    CURVE_IN_V[385] = 3.3522027;  CURVE_OUT_V[385] = 2.63744348e-08;
    CURVE_IN_V[386] = 3.36090972;  CURVE_OUT_V[386] = 2.13024933e-08;
    CURVE_IN_V[387] = 3.36961674;  CURVE_OUT_V[387] = 1.72563121e-08;
    CURVE_IN_V[388] = 3.37832376;  CURVE_OUT_V[388] = 1.4028618e-08;
    CURVE_IN_V[389] = 3.38703078;  CURVE_OUT_V[389] = 1.14539618e-08;
    CURVE_IN_V[390] = 3.3957378;  CURVE_OUT_V[390] = 9.40029543e-09;
    CURVE_IN_V[391] = 3.40444482;  CURVE_OUT_V[391] = 7.76224144e-09;
    CURVE_IN_V[392] = 3.41315184;  CURVE_OUT_V[392] = 6.45571569e-09;
    CURVE_IN_V[393] = 3.42185886;  CURVE_OUT_V[393] = 5.41362984e-09;
    CURVE_IN_V[394] = 3.43056588;  CURVE_OUT_V[394] = 4.58246162e-09;
    CURVE_IN_V[395] = 3.4392729;  CURVE_OUT_V[395] = 3.91951391e-09;
    CURVE_IN_V[396] = 3.44797992;  CURVE_OUT_V[396] = 3.39072808e-09;
    CURVE_IN_V[397] = 3.45668694;  CURVE_OUT_V[397] = 2.9689374e-09;
    CURVE_IN_V[398] = 3.46539396;  CURVE_OUT_V[398] = 2.63247336e-09;
    CURVE_IN_V[399] = 3.47410098;  CURVE_OUT_V[399] = 2.36405498e-09;
    CURVE_IN_V[400] = 3.482808;  CURVE_OUT_V[400] = 2.14989933e-09;
    curve_loaded = 1'b1;
  endfunction


  // Pin capacitance of in_v, published on in_c with a pin count of 1 (see NOTE 16).
  localparam real C_PIN_IN = 2.402746082e-14;  // F, measured (see NOTE 16)
  s2r_nets_pkg::s2r_cload_t in_c__d;
  assign in_c = in_c__d;
  initial begin
    in_c__d.c_f   = C_PIN_IN;
    in_c__d.n_pub = 1;
    in_c__d.n_fix = 0;
  end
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
//         driven rail to rail and back by a ramp of 208 ps 10%-90%, as
//         (charge in on the rise - charge in on the fall) / (2 x swing),
//         which cancels static conduction. Override per instance, e.g.
//         #(.C_LOAD_F(3.996e-13)) for twice the default; 0.0 is the block's
//         own deck with nothing attached.
//
// NOTE 3. Supply. The supply, ground and body pins are not read. Delay, time
//         constant and rails were measured at the deck's own supply and hold
//         only there.
//
// NOTE 4. Load net. With --nets udn the output has a companion input, a load-
//         capacitance net (s2r_nets_pkg::s2r_c) that sums what each model on
//         the output net publishes: every receiver its own measured input-pin
//         capacitance with a pin count of 1, and the parent composition the
//         part no model publishes (explicit capacitors, wire, the channel-off
//         capacitance of other drivers) with a count of 0 and a fixed-part
//         count of 1, even when that part is 0 F. When a pin or a composition
//         publishes, the sum is the load and C_LOAD_F is not used; the model
//         reports this once. With the companion unconnected nothing publishes
//         and the load is C_LOAD_F, as without the net. The rows are picked
//         again whenever the sum changes; there is no polling. When C_LOAD_F
//         was overridden and the published sum gives a delay at the middle
//         slew that differs from C_LOAD_F's by more than LOAD_ALLOW_S, 7.86
//         ps (the load axis's own worst interpolation error), a warning names
//         both values once. The clamp to the table's load range applies to
//         the sum.
//
// NOTE 5. Threshold and rails. V_HIGH and V_LOW are the static curve's values
//         at the two ends of the characterized input range. V_THRESHOLD is
//         the input where the curve crosses V_MID = (V_HIGH + V_LOW)/2, so
//         the input threshold and the output midpoint describe the same point
//         of the same measurement.
//
// NOTE 6. Delay table. Each entry is one ngspice transient: the input ramps
//         linearly across its range with the given 10%-90% time, and T_PD
//         runs from the input crossing V_THRESHOLD to the output crossing
//         V_MID. RISE and FALL name the output's direction. TAU is the
//         output's 20%-80% time divided by ln(4), the time constant of an
//         exponential with the same 20%-80% time. Between entries both are
//         interpolated linearly in log(slew), the spacing they were measured
//         at; outside the table they are held at the nearest end and a
//         warning is given once.
//
// NOTE 7. Input crossing. The input arrives as events. The crossing time and
//         the slew come from the straight line through the last two events
//         when they are at most T_JOIN_S apart (the slowest characterized
//         ramp); a sampled linear ramp is then reconstructed exactly. A wider
//         gap is a step: the crossing is the current event and the slew is
//         zero, which the table clamps.
//
// NOTE 8. Settling. Each edge ends on static_curve(input), and an input
//         change that does not cross V_THRESHOLD sets the output to
//         static_curve(input) once the input has been quiet for T_QUIET_S
//         (1014 ps, the longest edge in the table). The DC transfer is
//         therefore the measured one, while an input ramping toward the
//         threshold keeps postponing the update and the output does not move
//         ahead of its delay.
//
// NOTE 9. Load axis. Measured at 0 fF, 99.9 fF, 199.8 fF, 399.6 fF, 799.2 fF,
//         that is 0, 0.5, 1, 2, 4 times the default: zero is the unloaded
//         deck, and 0.5x to 4x spans a factor of 8 around the default for an
//         instance whose fan-out differs from the one measured. Between
//         points delay and time constant are interpolated linearly in load:
//         predicting each interior point from its neighbours, the worst error
//         is 7.86 ps linear in load and 73 ps linear in log(load). Outside
//         the axis C_LOAD_F is held at the nearest end and a warning is given
//         once.
//
// NOTE 10. Table storage. The tables are variables set by their initializers
//          and never written, rather than localparam arrays, because some
//          simulators read real parameter arrays as zero inside an
//          instantiated module. The per-slew rows at C_LOAD_F are computed
//          from them once, at time zero, so an edge costs the same as in a
//          1-D table.
//
// NOTE 11. Inertial delay. Every crossing starts a new plan and stops any
//          running edge. An input that crosses back before the pending edge
//          completes therefore cancels it, and a pulse shorter than the delay
//          never reaches the output.
//
// NOTE 12. DC transfer table. The measured static curve on 401 points uniform
//          in input volts, interpolated linearly and clamped at the
//          characterized range. It is loaded by static_curve() on first use,
//          so no time-zero ordering between processes is assumed.
//
// NOTE 13. Slow inputs. Where T_PD is shorter than TAU*ln(2) the exponential
//          would start before the crossing; the portion already due is
//          written at the crossing.
//
// NOTE 14. Monotone steps. A segment that would move the output away from the
//          edge's target is skipped, so an edge that starts from a partly
//          moved output continues from where the output is.
//
// NOTE 15. Event-driven. Nothing runs between input events except a sleeping
//          edge, crossing predictor, or settle process; an edge wakes 11
//          times. Time zero is the operating point, where the output rests on
//          the static curve with zero slope.
//
// NOTE 16. Pin capacitance of in: 24.03 fF. Measured in ngspice on the block
//          alone at instance ro_vco/xinv12 of the parent netlist, its
//          supplies at their DC levels, the pin driven 2.15e-09 V to 3.3 V
//          and back by a ramp of 208 ps 10%-90%, as (charge in on the rise -
//          charge in on the fall) / (2 x swing), which cancels static
//          conduction (residual 0.066% of the capacitive charge). The block's
//          own output is at the load the parent puts on it (ro_vco/aout 199.8
//          fF): the Miller charge through the gate-drain capacitance depends
//          on how far the output moves during the input ramp.
//
// NOTE 17. Superposition. No receiver on aout publishes a pin capacitance, so
//          the load net carries only what a composition publishes and
//          C_LOAD_F stays the load.
