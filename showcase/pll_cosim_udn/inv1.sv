`timescale 1fs/1fs
// inv1: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 338.2 ps rising, 222.4 ps falling), 0.5x..2x.
// Load: C_LOAD_F, default 40.69 fF measured in the parent netlist (see NOTE 2).
// Supply, ground and body pins are declared but not read (see NOTE 3).
// Time: purely event-driven (10 PWL segments, max deviation 0.477% <= 0.5% of swing, exact T_PD at 50%) (see NOTE 1).

module inv1 #(
  parameter real C_LOAD_F = 4.069e-14  // F, output load (see NOTE 1)
) (
  input  s2r_nets_pkg::s2r_v dd_v,   // unused: not a signal path for this block: the model is from in to out
  input  s2r_nets_pkg::s2r_v ss_v,   // unused: not a signal path for this block: the model is from in to out
  input  s2r_nets_pkg::s2r_v sub_v,   // unused: not a signal path for this block: the model is from in to out
  input  s2r_nets_pkg::s2r_v well_v,   // unused: not a signal path for this block: the model is from in to out
  input  s2r_nets_pkg::s2r_v in_v,
  output wreal               out_v,
  input  s2r_nets_pkg::s2r_c out_c,   // F and pin count, summed load on out_v (see NOTE 4)
  output s2r_nets_pkg::s2r_c in_c   // F, pin capacitance of in_v, published (see NOTE 16)
);

  // A procedure cannot assign a net: the logic writes out_v__d and this assign drives out_v.
  real out_v__d;
  assign out_v = out_v__d;

  // Switching point and rails, from the measured static curve (see NOTE 5)
  localparam real V_THRESHOLD = 1.750098433;    // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999946;     // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 4.5648498e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999732;    // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;           // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.830244256;  // V, 10%-90% of the characterized input range, 0.0..3.53780532 V

  // Edge timing by input slew (see NOTE 6)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;            // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;   // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 8.454387203e-10;  // s, longest input-event gap read as one ramp (see NOTE 7)
  localparam real T_QUIET_S       = 9.368647442e-10;  // s, settle delay for a change that does not cross (see NOTE 8)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Load axis (see NOTE 9)
  localparam int  N_LOAD    = 5;  // table entries

  // Load net (see NOTE 4)
  localparam real C_LOAD_DEFAULT_F = 4.069e-14;        // F, C_LOAD_F's default, the measured context load
  localparam real LOAD_ALLOW_S     = 1.232901728e-11;  // s, the load axis's worst interpolation error
  localparam bit  LOAD_LOG_INTERP  = 1'b0;             // the load axis is interpolated in log(load)

  // Slew x load tables, set by their initializers and never written (see NOTE 10)
  real SLEW_S [0:N_SLEW-1] = '{1.111825268e-10, 1.746105318e-10, 2.742232859e-10, 4.306636589e-10, 6.763509762e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 2.035e-14, 4.069e-14, 8.138e-14, 1.628e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.392791122e-11, 3.93442287e-11, 4.54917873e-11, 5.23481411e-11, 5.98048504e-11},
    '{6.640514457e-11, 7.859048945e-11, 9.333190607e-11, 1.104325348e-10, 1.299928807e-10},
    '{9.097467732e-11, 1.063858983e-10, 1.26623209e-10, 1.51176999e-10, 1.797363664e-10},
    '{1.405162833e-10, 1.552055907e-10, 1.7937473e-10, 2.141608069e-10, 2.566898322e-10},
    '{2.403438902e-10, 2.543051826e-10, 2.77181234e-10, 3.147070671e-10, 3.736732405e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.122766777e-11, 4.571458043e-11, 5.146638814e-11, 5.824351287e-11, 6.584702619e-11},
    '{8.941367377e-11, 9.885967027e-11, 1.100671866e-10, 1.24981059e-10, 1.437130028e-10},
    '{1.338465673e-10, 1.42960647e-10, 1.585098206e-10, 1.775905235e-10, 2.025596848e-10},
    '{2.234581468e-10, 2.313609999e-10, 2.456692541e-10, 2.709471973e-10, 3.044112677e-10},
    '{4.032418461e-10, 4.101924769e-10, 4.225365929e-10, 4.445191766e-10, 4.832298425e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.458253738e-11, 3.296059017e-11, 4.492684218e-11, 6.196392338e-11, 8.643444585e-11},
    '{4.413511692e-11, 5.35853622e-11, 6.878160997e-11, 9.127811565e-11, 1.233014292e-10},
    '{6.701353151e-11, 7.34126388e-11, 8.759508786e-11, 1.118207809e-10, 1.47833831e-10},
    '{1.182045813e-10, 1.203352053e-10, 1.289388321e-10, 1.49349368e-10, 1.875488008e-10},
    '{2.246778152e-10, 2.246779271e-10, 2.261173419e-10, 2.364729373e-10, 2.644354926e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.917145448e-11, 3.557663824e-11, 4.612006131e-11, 6.190707978e-11, 8.489003694e-11},
    '{6.921100124e-11, 7.563569357e-11, 8.790239338e-11, 1.052524895e-10, 1.331828447e-10},
    '{1.131705642e-10, 1.170681463e-10, 1.265443134e-10, 1.452473597e-10, 1.73375387e-10},
    '{2.060324977e-10, 2.061047612e-10, 2.108198779e-10, 2.240687125e-10, 2.515015666e-10},
    '{3.923447609e-10, 3.923447288e-10, 3.923454722e-10, 3.964120895e-10, 4.137942317e-10}};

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
  localparam real DOMAIN_HI  = 3.53780532;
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
    CURVE_IN_V[  0] = 0.0;  CURVE_OUT_V[  0] = 3.29999946;
    CURVE_IN_V[  1] = 0.0088445133;  CURVE_OUT_V[  1] = 3.29999933;
    CURVE_IN_V[  2] = 0.0176890266;  CURVE_OUT_V[  2] = 3.299999161;
    CURVE_IN_V[  3] = 0.0265335399;  CURVE_OUT_V[  3] = 3.299998952;
    CURVE_IN_V[  4] = 0.0353780532;  CURVE_OUT_V[  4] = 3.299998703;
    CURVE_IN_V[  5] = 0.0442225665;  CURVE_OUT_V[  5] = 3.299998384;
    CURVE_IN_V[  6] = 0.0530670798;  CURVE_OUT_V[  6] = 3.299997986;
    CURVE_IN_V[  7] = 0.0619115931;  CURVE_OUT_V[  7] = 3.299997489;
    CURVE_IN_V[  8] = 0.0707561064;  CURVE_OUT_V[  8] = 3.299996882;
    CURVE_IN_V[  9] = 0.0796006197;  CURVE_OUT_V[  9] = 3.299996127;
    CURVE_IN_V[ 10] = 0.088445133;  CURVE_OUT_V[ 10] = 3.299995184;
    CURVE_IN_V[ 11] = 0.0972896463;  CURVE_OUT_V[ 11] = 3.299994022;
    CURVE_IN_V[ 12] = 0.1061341596;  CURVE_OUT_V[ 12] = 3.299992583;
    CURVE_IN_V[ 13] = 0.1149786729;  CURVE_OUT_V[ 13] = 3.299990799;
    CURVE_IN_V[ 14] = 0.1238231862;  CURVE_OUT_V[ 14] = 3.299988607;
    CURVE_IN_V[ 15] = 0.1326676995;  CURVE_OUT_V[ 15] = 3.299985893;
    CURVE_IN_V[ 16] = 0.1415122128;  CURVE_OUT_V[ 16] = 3.299982545;
    CURVE_IN_V[ 17] = 0.1503567261;  CURVE_OUT_V[ 17] = 3.299978427;
    CURVE_IN_V[ 18] = 0.1592012394;  CURVE_OUT_V[ 18] = 3.29997337;
    CURVE_IN_V[ 19] = 0.1680457527;  CURVE_OUT_V[ 19] = 3.299967158;
    CURVE_IN_V[ 20] = 0.176890266;  CURVE_OUT_V[ 20] = 3.299959545;
    CURVE_IN_V[ 21] = 0.1857347793;  CURVE_OUT_V[ 21] = 3.299950244;
    CURVE_IN_V[ 22] = 0.1945792926;  CURVE_OUT_V[ 22] = 3.299938873;
    CURVE_IN_V[ 23] = 0.2034238059;  CURVE_OUT_V[ 23] = 3.299925007;
    CURVE_IN_V[ 24] = 0.2122683192;  CURVE_OUT_V[ 24] = 3.299908145;
    CURVE_IN_V[ 25] = 0.2211128325;  CURVE_OUT_V[ 25] = 3.299887657;
    CURVE_IN_V[ 26] = 0.2299573458;  CURVE_OUT_V[ 26] = 3.299862826;
    CURVE_IN_V[ 27] = 0.2388018591;  CURVE_OUT_V[ 27] = 3.299832795;
    CURVE_IN_V[ 28] = 0.2476463724;  CURVE_OUT_V[ 28] = 3.299796535;
    CURVE_IN_V[ 29] = 0.2564908857;  CURVE_OUT_V[ 29] = 3.299752853;
    CURVE_IN_V[ 30] = 0.265335399;  CURVE_OUT_V[ 30] = 3.299700347;
    CURVE_IN_V[ 31] = 0.2741799123;  CURVE_OUT_V[ 31] = 3.299637393;
    CURVE_IN_V[ 32] = 0.2830244256;  CURVE_OUT_V[ 32] = 3.299562097;
    CURVE_IN_V[ 33] = 0.2918689389;  CURVE_OUT_V[ 33] = 3.299472276;
    CURVE_IN_V[ 34] = 0.3007134522;  CURVE_OUT_V[ 34] = 3.299365454;
    CURVE_IN_V[ 35] = 0.3095579655;  CURVE_OUT_V[ 35] = 3.299238809;
    CURVE_IN_V[ 36] = 0.3184024788;  CURVE_OUT_V[ 36] = 3.299089203;
    CURVE_IN_V[ 37] = 0.3272469921;  CURVE_OUT_V[ 37] = 3.298913168;
    CURVE_IN_V[ 38] = 0.3360915054;  CURVE_OUT_V[ 38] = 3.298706932;
    CURVE_IN_V[ 39] = 0.3449360187;  CURVE_OUT_V[ 39] = 3.29846644;
    CURVE_IN_V[ 40] = 0.353780532;  CURVE_OUT_V[ 40] = 3.29818746;
    CURVE_IN_V[ 41] = 0.3626250453;  CURVE_OUT_V[ 41] = 3.297865619;
    CURVE_IN_V[ 42] = 0.3714695586;  CURVE_OUT_V[ 42] = 3.297496511;
    CURVE_IN_V[ 43] = 0.3803140719;  CURVE_OUT_V[ 43] = 3.29707581;
    CURVE_IN_V[ 44] = 0.3891585852;  CURVE_OUT_V[ 44] = 3.296599405;
    CURVE_IN_V[ 45] = 0.3980030985;  CURVE_OUT_V[ 45] = 3.29606348;
    CURVE_IN_V[ 46] = 0.4068476118;  CURVE_OUT_V[ 46] = 3.295464653;
    CURVE_IN_V[ 47] = 0.4156921251;  CURVE_OUT_V[ 47] = 3.294800047;
    CURVE_IN_V[ 48] = 0.4245366384;  CURVE_OUT_V[ 48] = 3.29406739;
    CURVE_IN_V[ 49] = 0.4333811517;  CURVE_OUT_V[ 49] = 3.293265039;
    CURVE_IN_V[ 50] = 0.442225665;  CURVE_OUT_V[ 50] = 3.292392031;
    CURVE_IN_V[ 51] = 0.4510701783;  CURVE_OUT_V[ 51] = 3.291448023;
    CURVE_IN_V[ 52] = 0.4599146916;  CURVE_OUT_V[ 52] = 3.290433313;
    CURVE_IN_V[ 53] = 0.4687592049;  CURVE_OUT_V[ 53] = 3.289348754;
    CURVE_IN_V[ 54] = 0.4776037182;  CURVE_OUT_V[ 54] = 3.288195712;
    CURVE_IN_V[ 55] = 0.4864482315;  CURVE_OUT_V[ 55] = 3.286975942;
    CURVE_IN_V[ 56] = 0.4952927448;  CURVE_OUT_V[ 56] = 3.285691536;
    CURVE_IN_V[ 57] = 0.5041372581;  CURVE_OUT_V[ 57] = 3.284344849;
    CURVE_IN_V[ 58] = 0.5129817714;  CURVE_OUT_V[ 58] = 3.282938385;
    CURVE_IN_V[ 59] = 0.5218262847;  CURVE_OUT_V[ 59] = 3.281474725;
    CURVE_IN_V[ 60] = 0.530670798;  CURVE_OUT_V[ 60] = 3.279956493;
    CURVE_IN_V[ 61] = 0.5395153113;  CURVE_OUT_V[ 61] = 3.278386252;
    CURVE_IN_V[ 62] = 0.5483598246;  CURVE_OUT_V[ 62] = 3.276766501;
    CURVE_IN_V[ 63] = 0.5572043379;  CURVE_OUT_V[ 63] = 3.275099613;
    CURVE_IN_V[ 64] = 0.5660488512;  CURVE_OUT_V[ 64] = 3.273387824;
    CURVE_IN_V[ 65] = 0.5748933645;  CURVE_OUT_V[ 65] = 3.271633196;
    CURVE_IN_V[ 66] = 0.5837378778;  CURVE_OUT_V[ 66] = 3.26983762;
    CURVE_IN_V[ 67] = 0.5925823911;  CURVE_OUT_V[ 67] = 3.268002807;
    CURVE_IN_V[ 68] = 0.6014269044;  CURVE_OUT_V[ 68] = 3.266130298;
    CURVE_IN_V[ 69] = 0.6102714177;  CURVE_OUT_V[ 69] = 3.264221457;
    CURVE_IN_V[ 70] = 0.619115931;  CURVE_OUT_V[ 70] = 3.262277456;
    CURVE_IN_V[ 71] = 0.6279604443;  CURVE_OUT_V[ 71] = 3.260299338;
    CURVE_IN_V[ 72] = 0.6368049576;  CURVE_OUT_V[ 72] = 3.258287969;
    CURVE_IN_V[ 73] = 0.6456494709;  CURVE_OUT_V[ 73] = 3.256244102;
    CURVE_IN_V[ 74] = 0.6544939842;  CURVE_OUT_V[ 74] = 3.254168332;
    CURVE_IN_V[ 75] = 0.6633384975;  CURVE_OUT_V[ 75] = 3.252061159;
    CURVE_IN_V[ 76] = 0.6721830108;  CURVE_OUT_V[ 76] = 3.249922966;
    CURVE_IN_V[ 77] = 0.6810275241;  CURVE_OUT_V[ 77] = 3.247754036;
    CURVE_IN_V[ 78] = 0.6898720374;  CURVE_OUT_V[ 78] = 3.245554582;
    CURVE_IN_V[ 79] = 0.6987165507;  CURVE_OUT_V[ 79] = 3.243324712;
    CURVE_IN_V[ 80] = 0.707561064;  CURVE_OUT_V[ 80] = 3.241064486;
    CURVE_IN_V[ 81] = 0.7164055773;  CURVE_OUT_V[ 81] = 3.238773896;
    CURVE_IN_V[ 82] = 0.7252500906;  CURVE_OUT_V[ 82] = 3.236452867;
    CURVE_IN_V[ 83] = 0.7340946039;  CURVE_OUT_V[ 83] = 3.234101286;
    CURVE_IN_V[ 84] = 0.7429391172;  CURVE_OUT_V[ 84] = 3.231718979;
    CURVE_IN_V[ 85] = 0.7517836305;  CURVE_OUT_V[ 85] = 3.229305749;
    CURVE_IN_V[ 86] = 0.7606281438;  CURVE_OUT_V[ 86] = 3.22686135;
    CURVE_IN_V[ 87] = 0.7694726571;  CURVE_OUT_V[ 87] = 3.224385509;
    CURVE_IN_V[ 88] = 0.7783171704;  CURVE_OUT_V[ 88] = 3.221877917;
    CURVE_IN_V[ 89] = 0.7871616837;  CURVE_OUT_V[ 89] = 3.219338233;
    CURVE_IN_V[ 90] = 0.796006197;  CURVE_OUT_V[ 90] = 3.216766093;
    CURVE_IN_V[ 91] = 0.8048507103;  CURVE_OUT_V[ 91] = 3.214161116;
    CURVE_IN_V[ 92] = 0.8136952236;  CURVE_OUT_V[ 92] = 3.211522883;
    CURVE_IN_V[ 93] = 0.8225397369;  CURVE_OUT_V[ 93] = 3.208850967;
    CURVE_IN_V[ 94] = 0.8313842502;  CURVE_OUT_V[ 94] = 3.206144897;
    CURVE_IN_V[ 95] = 0.8402287635;  CURVE_OUT_V[ 95] = 3.2034042;
    CURVE_IN_V[ 96] = 0.8490732768;  CURVE_OUT_V[ 96] = 3.200628373;
    CURVE_IN_V[ 97] = 0.8579177901;  CURVE_OUT_V[ 97] = 3.197816899;
    CURVE_IN_V[ 98] = 0.8667623034;  CURVE_OUT_V[ 98] = 3.194969224;
    CURVE_IN_V[ 99] = 0.8756068167;  CURVE_OUT_V[ 99] = 3.192084783;
    CURVE_IN_V[100] = 0.88445133;  CURVE_OUT_V[100] = 3.189162995;
    CURVE_IN_V[101] = 0.8932958433;  CURVE_OUT_V[101] = 3.186203237;
    CURVE_IN_V[102] = 0.9021403566;  CURVE_OUT_V[102] = 3.183204881;
    CURVE_IN_V[103] = 0.9109848699;  CURVE_OUT_V[103] = 3.180167265;
    CURVE_IN_V[104] = 0.9198293832;  CURVE_OUT_V[104] = 3.177089699;
    CURVE_IN_V[105] = 0.9286738965;  CURVE_OUT_V[105] = 3.173971474;
    CURVE_IN_V[106] = 0.9375184098;  CURVE_OUT_V[106] = 3.17081186;
    CURVE_IN_V[107] = 0.9463629231;  CURVE_OUT_V[107] = 3.167610072;
    CURVE_IN_V[108] = 0.9552074364;  CURVE_OUT_V[108] = 3.164365328;
    CURVE_IN_V[109] = 0.9640519497;  CURVE_OUT_V[109] = 3.161076794;
    CURVE_IN_V[110] = 0.972896463;  CURVE_OUT_V[110] = 3.157743611;
    CURVE_IN_V[111] = 0.9817409763;  CURVE_OUT_V[111] = 3.154364879;
    CURVE_IN_V[112] = 0.9905854896;  CURVE_OUT_V[112] = 3.150939678;
    CURVE_IN_V[113] = 0.9994300029;  CURVE_OUT_V[113] = 3.147467034;
    CURVE_IN_V[114] = 1.008274516;  CURVE_OUT_V[114] = 3.14394594;
    CURVE_IN_V[115] = 1.01711903;  CURVE_OUT_V[115] = 3.140375349;
    CURVE_IN_V[116] = 1.025963543;  CURVE_OUT_V[116] = 3.13675417;
    CURVE_IN_V[117] = 1.034808056;  CURVE_OUT_V[117] = 3.133081259;
    CURVE_IN_V[118] = 1.043652569;  CURVE_OUT_V[118] = 3.129355448;
    CURVE_IN_V[119] = 1.052497083;  CURVE_OUT_V[119] = 3.125575488;
    CURVE_IN_V[120] = 1.061341596;  CURVE_OUT_V[120] = 3.121740099;
    CURVE_IN_V[121] = 1.070186109;  CURVE_OUT_V[121] = 3.117847938;
    CURVE_IN_V[122] = 1.079030623;  CURVE_OUT_V[122] = 3.1138976;
    CURVE_IN_V[123] = 1.087875136;  CURVE_OUT_V[123] = 3.109887619;
    CURVE_IN_V[124] = 1.096719649;  CURVE_OUT_V[124] = 3.105816463;
    CURVE_IN_V[125] = 1.105564163;  CURVE_OUT_V[125] = 3.101682543;
    CURVE_IN_V[126] = 1.114408676;  CURVE_OUT_V[126] = 3.097484175;
    CURVE_IN_V[127] = 1.123253189;  CURVE_OUT_V[127] = 3.093219617;
    CURVE_IN_V[128] = 1.132097702;  CURVE_OUT_V[128] = 3.088887035;
    CURVE_IN_V[129] = 1.140942216;  CURVE_OUT_V[129] = 3.08448451;
    CURVE_IN_V[130] = 1.149786729;  CURVE_OUT_V[130] = 3.080010029;
    CURVE_IN_V[131] = 1.158631242;  CURVE_OUT_V[131] = 3.075461481;
    CURVE_IN_V[132] = 1.167475756;  CURVE_OUT_V[132] = 3.070836647;
    CURVE_IN_V[133] = 1.176320269;  CURVE_OUT_V[133] = 3.066133209;
    CURVE_IN_V[134] = 1.185164782;  CURVE_OUT_V[134] = 3.06134872;
    CURVE_IN_V[135] = 1.194009296;  CURVE_OUT_V[135] = 3.05648061;
    CURVE_IN_V[136] = 1.202853809;  CURVE_OUT_V[136] = 3.05152617;
    CURVE_IN_V[137] = 1.211698322;  CURVE_OUT_V[137] = 3.046482549;
    CURVE_IN_V[138] = 1.220542835;  CURVE_OUT_V[138] = 3.041346743;
    CURVE_IN_V[139] = 1.229387349;  CURVE_OUT_V[139] = 3.036115579;
    CURVE_IN_V[140] = 1.238231862;  CURVE_OUT_V[140] = 3.030785703;
    CURVE_IN_V[141] = 1.247076375;  CURVE_OUT_V[141] = 3.02535358;
    CURVE_IN_V[142] = 1.255920889;  CURVE_OUT_V[142] = 3.019815456;
    CURVE_IN_V[143] = 1.264765402;  CURVE_OUT_V[143] = 3.014167361;
    CURVE_IN_V[144] = 1.273609915;  CURVE_OUT_V[144] = 3.008405078;
    CURVE_IN_V[145] = 1.282454429;  CURVE_OUT_V[145] = 3.002524133;
    CURVE_IN_V[146] = 1.291298942;  CURVE_OUT_V[146] = 2.996519766;
    CURVE_IN_V[147] = 1.300143455;  CURVE_OUT_V[147] = 2.990386912;
    CURVE_IN_V[148] = 1.308987968;  CURVE_OUT_V[148] = 2.984120175;
    CURVE_IN_V[149] = 1.317832482;  CURVE_OUT_V[149] = 2.977713774;
    CURVE_IN_V[150] = 1.326676995;  CURVE_OUT_V[150] = 2.971161554;
    CURVE_IN_V[151] = 1.335521508;  CURVE_OUT_V[151] = 2.964456904;
    CURVE_IN_V[152] = 1.344366022;  CURVE_OUT_V[152] = 2.95759274;
    CURVE_IN_V[153] = 1.353210535;  CURVE_OUT_V[153] = 2.950561444;
    CURVE_IN_V[154] = 1.362055048;  CURVE_OUT_V[154] = 2.943354805;
    CURVE_IN_V[155] = 1.370899562;  CURVE_OUT_V[155] = 2.935963977;
    CURVE_IN_V[156] = 1.379744075;  CURVE_OUT_V[156] = 2.928379389;
    CURVE_IN_V[157] = 1.388588588;  CURVE_OUT_V[157] = 2.920590658;
    CURVE_IN_V[158] = 1.397433101;  CURVE_OUT_V[158] = 2.912586514;
    CURVE_IN_V[159] = 1.406277615;  CURVE_OUT_V[159] = 2.904354673;
    CURVE_IN_V[160] = 1.415122128;  CURVE_OUT_V[160] = 2.895881718;
    CURVE_IN_V[161] = 1.423966641;  CURVE_OUT_V[161] = 2.887152945;
    CURVE_IN_V[162] = 1.432811155;  CURVE_OUT_V[162] = 2.878152204;
    CURVE_IN_V[163] = 1.441655668;  CURVE_OUT_V[163] = 2.86886167;
    CURVE_IN_V[164] = 1.450500181;  CURVE_OUT_V[164] = 2.859261606;
    CURVE_IN_V[165] = 1.459344695;  CURVE_OUT_V[165] = 2.849330083;
    CURVE_IN_V[166] = 1.468189208;  CURVE_OUT_V[166] = 2.839042627;
    CURVE_IN_V[167] = 1.477033721;  CURVE_OUT_V[167] = 2.828371769;
    CURVE_IN_V[168] = 1.485878234;  CURVE_OUT_V[168] = 2.817286554;
    CURVE_IN_V[169] = 1.494722748;  CURVE_OUT_V[169] = 2.805751876;
    CURVE_IN_V[170] = 1.503567261;  CURVE_OUT_V[170] = 2.793727692;
    CURVE_IN_V[171] = 1.512411774;  CURVE_OUT_V[171] = 2.781167996;
    CURVE_IN_V[172] = 1.521256288;  CURVE_OUT_V[172] = 2.768019539;
    CURVE_IN_V[173] = 1.530100801;  CURVE_OUT_V[173] = 2.754220184;
    CURVE_IN_V[174] = 1.538945314;  CURVE_OUT_V[174] = 2.739696721;
    CURVE_IN_V[175] = 1.547789828;  CURVE_OUT_V[175] = 2.724361995;
    CURVE_IN_V[176] = 1.556634341;  CURVE_OUT_V[176] = 2.708111034;
    CURVE_IN_V[177] = 1.565478854;  CURVE_OUT_V[177] = 2.690815729;
    CURVE_IN_V[178] = 1.574323367;  CURVE_OUT_V[178] = 2.672317458;
    CURVE_IN_V[179] = 1.583167881;  CURVE_OUT_V[179] = 2.652416605;
    CURVE_IN_V[180] = 1.592012394;  CURVE_OUT_V[180] = 2.630857618;
    CURVE_IN_V[181] = 1.600856907;  CURVE_OUT_V[181] = 2.607307723;
    CURVE_IN_V[182] = 1.609701421;  CURVE_OUT_V[182] = 2.581327516;
    CURVE_IN_V[183] = 1.618545934;  CURVE_OUT_V[183] = 2.552335276;
    CURVE_IN_V[184] = 1.627390447;  CURVE_OUT_V[184] = 2.519581434;
    CURVE_IN_V[185] = 1.636234961;  CURVE_OUT_V[185] = 2.482190427;
    CURVE_IN_V[186] = 1.645079474;  CURVE_OUT_V[186] = 2.439374241;
    CURVE_IN_V[187] = 1.653923987;  CURVE_OUT_V[187] = 2.390807918;
    CURVE_IN_V[188] = 1.6627685;  CURVE_OUT_V[188] = 2.336822832;
    CURVE_IN_V[189] = 1.671613014;  CURVE_OUT_V[189] = 2.278156543;
    CURVE_IN_V[190] = 1.680457527;  CURVE_OUT_V[190] = 2.215578108;
    CURVE_IN_V[191] = 1.68930204;  CURVE_OUT_V[191] = 2.149740285;
    CURVE_IN_V[192] = 1.698146554;  CURVE_OUT_V[192] = 2.081201544;
    CURVE_IN_V[193] = 1.706991067;  CURVE_OUT_V[193] = 2.010471521;
    CURVE_IN_V[194] = 1.71583558;  CURVE_OUT_V[194] = 1.938036877;
    CURVE_IN_V[195] = 1.724680094;  CURVE_OUT_V[195] = 1.86437192;
    CURVE_IN_V[196] = 1.733524607;  CURVE_OUT_V[196] = 1.789942367;
    CURVE_IN_V[197] = 1.74236912;  CURVE_OUT_V[197] = 1.715206864;
    CURVE_IN_V[198] = 1.751213633;  CURVE_OUT_V[198] = 1.640617824;
    CURVE_IN_V[199] = 1.760058147;  CURVE_OUT_V[199] = 1.566621956;
    CURVE_IN_V[200] = 1.76890266;  CURVE_OUT_V[200] = 1.49365998;
    CURVE_IN_V[201] = 1.777747173;  CURVE_OUT_V[201] = 1.422164823;
    CURVE_IN_V[202] = 1.786591687;  CURVE_OUT_V[202] = 1.352557681;
    CURVE_IN_V[203] = 1.7954362;  CURVE_OUT_V[203] = 1.285241355;
    CURVE_IN_V[204] = 1.804280713;  CURVE_OUT_V[204] = 1.220590715;
    CURVE_IN_V[205] = 1.813125227;  CURVE_OUT_V[205] = 1.158940716;
    CURVE_IN_V[206] = 1.82196974;  CURVE_OUT_V[206] = 1.10057315;
    CURVE_IN_V[207] = 1.830814253;  CURVE_OUT_V[207] = 1.045704111;
    CURVE_IN_V[208] = 1.839658766;  CURVE_OUT_V[208] = 0.9944746787;
    CURVE_IN_V[209] = 1.84850328;  CURVE_OUT_V[209] = 0.9469473187;
    CURVE_IN_V[210] = 1.857347793;  CURVE_OUT_V[210] = 0.9031086483;
    CURVE_IN_V[211] = 1.866192306;  CURVE_OUT_V[211] = 0.8628747098;
    CURVE_IN_V[212] = 1.87503682;  CURVE_OUT_V[212] = 0.8260907663;
    CURVE_IN_V[213] = 1.883881333;  CURVE_OUT_V[213] = 0.7925243466;
    CURVE_IN_V[214] = 1.892725846;  CURVE_OUT_V[214] = 0.7618683118;
    CURVE_IN_V[215] = 1.90157036;  CURVE_OUT_V[215] = 0.7337706908;
    CURVE_IN_V[216] = 1.910414873;  CURVE_OUT_V[216] = 0.7078800456;
    CURVE_IN_V[217] = 1.919259386;  CURVE_OUT_V[217] = 0.6838801553;
    CURVE_IN_V[218] = 1.928103899;  CURVE_OUT_V[218] = 0.6615034918;
    CURVE_IN_V[219] = 1.936948413;  CURVE_OUT_V[219] = 0.6405299363;
    CURVE_IN_V[220] = 1.945792926;  CURVE_OUT_V[220] = 0.6207796966;
    CURVE_IN_V[221] = 1.954637439;  CURVE_OUT_V[221] = 0.6021054567;
    CURVE_IN_V[222] = 1.963481953;  CURVE_OUT_V[222] = 0.5843855758;
    CURVE_IN_V[223] = 1.972326466;  CURVE_OUT_V[223] = 0.5675186689;
    CURVE_IN_V[224] = 1.981170979;  CURVE_OUT_V[224] = 0.5514194199;
    CURVE_IN_V[225] = 1.990015493;  CURVE_OUT_V[225] = 0.5360153678;
    CURVE_IN_V[226] = 1.998860006;  CURVE_OUT_V[226] = 0.5212444386;
    CURVE_IN_V[227] = 2.007704519;  CURVE_OUT_V[227] = 0.5070530292;
    CURVE_IN_V[228] = 2.016549032;  CURVE_OUT_V[228] = 0.4933945152;
    CURVE_IN_V[229] = 2.025393546;  CURVE_OUT_V[229] = 0.4802280715;
    CURVE_IN_V[230] = 2.034238059;  CURVE_OUT_V[230] = 0.4675177302;
    CURVE_IN_V[231] = 2.043082572;  CURVE_OUT_V[231] = 0.4552316278;
    CURVE_IN_V[232] = 2.051927086;  CURVE_OUT_V[232] = 0.4433413924;
    CURVE_IN_V[233] = 2.060771599;  CURVE_OUT_V[233] = 0.4318216419;
    CURVE_IN_V[234] = 2.069616112;  CURVE_OUT_V[234] = 0.4206495709;
    CURVE_IN_V[235] = 2.078460625;  CURVE_OUT_V[235] = 0.4098046073;
    CURVE_IN_V[236] = 2.087305139;  CURVE_OUT_V[236] = 0.3992681256;
    CURVE_IN_V[237] = 2.096149652;  CURVE_OUT_V[237] = 0.3890232048;
    CURVE_IN_V[238] = 2.104994165;  CURVE_OUT_V[238] = 0.3790544237;
    CURVE_IN_V[239] = 2.113838679;  CURVE_OUT_V[239] = 0.3693476883;
    CURVE_IN_V[240] = 2.122683192;  CURVE_OUT_V[240] = 0.3598900796;
    CURVE_IN_V[241] = 2.131527705;  CURVE_OUT_V[241] = 0.3506697281;
    CURVE_IN_V[242] = 2.140372219;  CURVE_OUT_V[242] = 0.3416757004;
    CURVE_IN_V[243] = 2.149216732;  CURVE_OUT_V[243] = 0.3328979038;
    CURVE_IN_V[244] = 2.158061245;  CURVE_OUT_V[244] = 0.3243270029;
    CURVE_IN_V[245] = 2.166905759;  CURVE_OUT_V[245] = 0.3159543444;
    CURVE_IN_V[246] = 2.175750272;  CURVE_OUT_V[246] = 0.3077718945;
    CURVE_IN_V[247] = 2.184594785;  CURVE_OUT_V[247] = 0.29977218;
    CURVE_IN_V[248] = 2.193439298;  CURVE_OUT_V[248] = 0.2919482371;
    CURVE_IN_V[249] = 2.202283812;  CURVE_OUT_V[249] = 0.2842935697;
    CURVE_IN_V[250] = 2.211128325;  CURVE_OUT_V[250] = 0.2768021079;
    CURVE_IN_V[251] = 2.219972838;  CURVE_OUT_V[251] = 0.2694681722;
    CURVE_IN_V[252] = 2.228817352;  CURVE_OUT_V[252] = 0.262286441;
    CURVE_IN_V[253] = 2.237661865;  CURVE_OUT_V[253] = 0.2552519239;
    CURVE_IN_V[254] = 2.246506378;  CURVE_OUT_V[254] = 0.2483599357;
    CURVE_IN_V[255] = 2.255350892;  CURVE_OUT_V[255] = 0.2416060724;
    CURVE_IN_V[256] = 2.264195405;  CURVE_OUT_V[256] = 0.234986192;
    CURVE_IN_V[257] = 2.273039918;  CURVE_OUT_V[257] = 0.2284963958;
    CURVE_IN_V[258] = 2.281884431;  CURVE_OUT_V[258] = 0.2221330122;
    CURVE_IN_V[259] = 2.290728945;  CURVE_OUT_V[259] = 0.2158925813;
    CURVE_IN_V[260] = 2.299573458;  CURVE_OUT_V[260] = 0.2097718447;
    CURVE_IN_V[261] = 2.308417971;  CURVE_OUT_V[261] = 0.2037677358;
    CURVE_IN_V[262] = 2.317262485;  CURVE_OUT_V[262] = 0.1978773738;
    CURVE_IN_V[263] = 2.326106998;  CURVE_OUT_V[263] = 0.1920980624;
    CURVE_IN_V[264] = 2.334951511;  CURVE_OUT_V[264] = 0.1864273007;
    CURVE_IN_V[265] = 2.343796025;  CURVE_OUT_V[265] = 0.1808628077;
    CURVE_IN_V[266] = 2.352640538;  CURVE_OUT_V[266] = 0.1754025785;
    CURVE_IN_V[267] = 2.361485051;  CURVE_OUT_V[267] = 0.1700449977;
    CURVE_IN_V[268] = 2.370329564;  CURVE_OUT_V[268] = 0.1647890123;
    CURVE_IN_V[269] = 2.379174078;  CURVE_OUT_V[269] = 0.1596342173;
    CURVE_IN_V[270] = 2.388018591;  CURVE_OUT_V[270] = 0.1545803344;
    CURVE_IN_V[271] = 2.396863104;  CURVE_OUT_V[271] = 0.1496258942;
    CURVE_IN_V[272] = 2.405707618;  CURVE_OUT_V[272] = 0.1447676114;
    CURVE_IN_V[273] = 2.414552131;  CURVE_OUT_V[273] = 0.1400015886;
    CURVE_IN_V[274] = 2.423396644;  CURVE_OUT_V[274] = 0.1353245643;
    CURVE_IN_V[275] = 2.432241158;  CURVE_OUT_V[275] = 0.1307340745;
    CURVE_IN_V[276] = 2.441085671;  CURVE_OUT_V[276] = 0.126228196;
    CURVE_IN_V[277] = 2.449930184;  CURVE_OUT_V[277] = 0.1218053358;
    CURVE_IN_V[278] = 2.458774697;  CURVE_OUT_V[278] = 0.1174641094;
    CURVE_IN_V[279] = 2.467619211;  CURVE_OUT_V[279] = 0.1132032813;
    CURVE_IN_V[280] = 2.476463724;  CURVE_OUT_V[280] = 0.1090217314;
    CURVE_IN_V[281] = 2.485308237;  CURVE_OUT_V[281] = 0.1049184382;
    CURVE_IN_V[282] = 2.494152751;  CURVE_OUT_V[282] = 0.1008924676;
    CURVE_IN_V[283] = 2.502997264;  CURVE_OUT_V[283] = 0.09694297117;
    CURVE_IN_V[284] = 2.511841777;  CURVE_OUT_V[284] = 0.09306918138;
    CURVE_IN_V[285] = 2.520686291;  CURVE_OUT_V[285] = 0.08927041287;
    CURVE_IN_V[286] = 2.529530804;  CURVE_OUT_V[286] = 0.08554606291;
    CURVE_IN_V[287] = 2.538375317;  CURVE_OUT_V[287] = 0.08189561376;
    CURVE_IN_V[288] = 2.54721983;  CURVE_OUT_V[288] = 0.07831863566;
    CURVE_IN_V[289] = 2.556064344;  CURVE_OUT_V[289] = 0.07481479049;
    CURVE_IN_V[290] = 2.564908857;  CURVE_OUT_V[290] = 0.0713838366;
    CURVE_IN_V[291] = 2.57375337;  CURVE_OUT_V[291] = 0.0680256335;
    CURVE_IN_V[292] = 2.582597884;  CURVE_OUT_V[292] = 0.06474014794;
    CURVE_IN_V[293] = 2.591442397;  CURVE_OUT_V[293] = 0.06152745951;
    CURVE_IN_V[294] = 2.60028691;  CURVE_OUT_V[294] = 0.0583877674;
    CURVE_IN_V[295] = 2.609131424;  CURVE_OUT_V[295] = 0.05532139673;
    CURVE_IN_V[296] = 2.617975937;  CURVE_OUT_V[296] = 0.05232880511;
    CURVE_IN_V[297] = 2.62682045;  CURVE_OUT_V[297] = 0.04941058833;
    CURVE_IN_V[298] = 2.635664963;  CURVE_OUT_V[298] = 0.04656748607;
    CURVE_IN_V[299] = 2.644509477;  CURVE_OUT_V[299] = 0.04380038579;
    CURVE_IN_V[300] = 2.65335399;  CURVE_OUT_V[300] = 0.0411103253;
    CURVE_IN_V[301] = 2.662198503;  CURVE_OUT_V[301] = 0.03849849313;
    CURVE_IN_V[302] = 2.671043017;  CURVE_OUT_V[302] = 0.03596622578;
    CURVE_IN_V[303] = 2.67988753;  CURVE_OUT_V[303] = 0.03351500124;
    CURVE_IN_V[304] = 2.688732043;  CURVE_OUT_V[304] = 0.03114642783;
    CURVE_IN_V[305] = 2.697576557;  CURVE_OUT_V[305] = 0.02886222796;
    CURVE_IN_V[306] = 2.70642107;  CURVE_OUT_V[306] = 0.02666421525;
    CURVE_IN_V[307] = 2.715265583;  CURVE_OUT_V[307] = 0.02455426401;
    CURVE_IN_V[308] = 2.724110096;  CURVE_OUT_V[308] = 0.02253427141;
    CURVE_IN_V[309] = 2.73295461;  CURVE_OUT_V[309] = 0.02060611082;
    CURVE_IN_V[310] = 2.741799123;  CURVE_OUT_V[310] = 0.01877157636;
    CURVE_IN_V[311] = 2.750643636;  CURVE_OUT_V[311] = 0.01703231934;
    CURVE_IN_V[312] = 2.75948815;  CURVE_OUT_V[312] = 0.01538977699;
    CURVE_IN_V[313] = 2.768332663;  CURVE_OUT_V[313] = 0.01384509561;
    CURVE_IN_V[314] = 2.777177176;  CURVE_OUT_V[314] = 0.01239904978;
    CURVE_IN_V[315] = 2.78602169;  CURVE_OUT_V[315] = 0.01105196195;
    CURVE_IN_V[316] = 2.794866203;  CURVE_OUT_V[316] = 0.009803625558;
    CURVE_IN_V[317] = 2.803710716;  CURVE_OUT_V[317] = 0.008653236485;
    CURVE_IN_V[318] = 2.812555229;  CURVE_OUT_V[318] = 0.007599338735;
    CURVE_IN_V[319] = 2.821399743;  CURVE_OUT_V[319] = 0.006639788227;
    CURVE_IN_V[320] = 2.830244256;  CURVE_OUT_V[320] = 0.005771740034;
    CURVE_IN_V[321] = 2.839088769;  CURVE_OUT_V[321] = 0.004991662133;
    CURVE_IN_V[322] = 2.847933283;  CURVE_OUT_V[322] = 0.004295377611;
    CURVE_IN_V[323] = 2.856777796;  CURVE_OUT_V[323] = 0.003678135097;
    CURVE_IN_V[324] = 2.865622309;  CURVE_OUT_V[324] = 0.003134704835;
    CURVE_IN_V[325] = 2.874466823;  CURVE_OUT_V[325] = 0.002659495744;
    CURVE_IN_V[326] = 2.883311336;  CURVE_OUT_V[326] = 0.002246686481;
    CURVE_IN_V[327] = 2.892155849;  CURVE_OUT_V[327] = 0.001890362596;
    CURVE_IN_V[328] = 2.901000362;  CURVE_OUT_V[328] = 0.00158465109;
    CURVE_IN_V[329] = 2.909844876;  CURVE_OUT_V[329] = 0.001323844134;
    CURVE_IN_V[330] = 2.918689389;  CURVE_OUT_V[330] = 0.001102505144;
    CURVE_IN_V[331] = 2.927533902;  CURVE_OUT_V[331] = 0.0009155524826;
    CURVE_IN_V[332] = 2.936378416;  CURVE_OUT_V[332] = 0.000758318207;
    CURVE_IN_V[333] = 2.945222929;  CURVE_OUT_V[333] = 0.0006265820644;
    CURVE_IN_V[334] = 2.954067442;  CURVE_OUT_V[334] = 0.0005165827731;
    CURVE_IN_V[335] = 2.962911956;  CURVE_OUT_V[335] = 0.0004250102676;
    CURVE_IN_V[336] = 2.971756469;  CURVE_OUT_V[336] = 0.0003489833624;
    CURVE_IN_V[337] = 2.980600982;  CURVE_OUT_V[337] = 0.0002860174478;
    CURVE_IN_V[338] = 2.989445495;  CURVE_OUT_V[338] = 0.0002339864653;
    CURVE_IN_V[339] = 2.998290009;  CURVE_OUT_V[339] = 0.0001910826732;
    CURVE_IN_V[340] = 3.007134522;  CURVE_OUT_V[340] = 0.0001557768458;
    CURVE_IN_V[341] = 3.015979035;  CURVE_OUT_V[341] = 0.0001267807024;
    CURVE_IN_V[342] = 3.024823549;  CURVE_OUT_V[342] = 0.0001030126028;
    CURVE_IN_V[343] = 3.033668062;  CURVE_OUT_V[343] = 8.356697348e-05;
    CURVE_IN_V[344] = 3.042512575;  CURVE_OUT_V[344] = 6.768754351e-05;
    CURVE_IN_V[345] = 3.051357089;  CURVE_OUT_V[345] = 5.474418342e-05;
    CURVE_IN_V[346] = 3.060201602;  CURVE_OUT_V[346] = 4.421303943e-05;
    CURVE_IN_V[347] = 3.069046115;  CURVE_OUT_V[347] = 3.565958014e-05;
    CURVE_IN_V[348] = 3.077890628;  CURVE_OUT_V[348] = 2.872418242e-05;
    CURVE_IN_V[349] = 3.086735142;  CURVE_OUT_V[349] = 2.310990498e-05;
    CURVE_IN_V[350] = 3.095579655;  CURVE_OUT_V[350] = 1.85721373e-05;
    CURVE_IN_V[351] = 3.104424168;  CURVE_OUT_V[351] = 1.490985288e-05;
    CURVE_IN_V[352] = 3.113268682;  CURVE_OUT_V[352] = 1.195823152e-05;
    CURVE_IN_V[353] = 3.122113195;  CURVE_OUT_V[353] = 9.582451193e-06;
    CURVE_IN_V[354] = 3.130957708;  CURVE_OUT_V[354] = 7.672476702e-06;
    CURVE_IN_V[355] = 3.139802222;  CURVE_OUT_V[355] = 6.138697947e-06;
    CURVE_IN_V[356] = 3.148646735;  CURVE_OUT_V[356] = 4.908290151e-06;
    CURVE_IN_V[357] = 3.157491248;  CURVE_OUT_V[357] = 3.922186212e-06;
    CURVE_IN_V[358] = 3.166335761;  CURVE_OUT_V[358] = 3.132566379e-06;
    CURVE_IN_V[359] = 3.175180275;  CURVE_OUT_V[359] = 2.500783571e-06;
    CURVE_IN_V[360] = 3.184024788;  CURVE_OUT_V[360] = 1.99565412e-06;
    CURVE_IN_V[361] = 3.192869301;  CURVE_OUT_V[361] = 1.592053855e-06;
    CURVE_IN_V[362] = 3.201713815;  CURVE_OUT_V[362] = 1.269768366e-06;
    CURVE_IN_V[363] = 3.210558328;  CURVE_OUT_V[363] = 1.012553953e-06;
    CURVE_IN_V[364] = 3.219402841;  CURVE_OUT_V[364] = 8.073726273e-07;
    CURVE_IN_V[365] = 3.228247355;  CURVE_OUT_V[365] = 6.437703856e-07;
    CURVE_IN_V[366] = 3.237091868;  CURVE_OUT_V[366] = 5.13373076e-07;
    CURVE_IN_V[367] = 3.245936381;  CURVE_OUT_V[367] = 4.094783688e-07;
    CURVE_IN_V[368] = 3.254780894;  CURVE_OUT_V[368] = 3.267261779e-07;
    CURVE_IN_V[369] = 3.263625408;  CURVE_OUT_V[369] = 2.608328683e-07;
    CURVE_IN_V[370] = 3.272469921;  CURVE_OUT_V[370] = 2.083772528e-07;
    CURVE_IN_V[371] = 3.281314434;  CURVE_OUT_V[371] = 1.666285068e-07;
    CURVE_IN_V[372] = 3.290158948;  CURVE_OUT_V[372] = 1.334079827e-07;
    CURVE_IN_V[373] = 3.299003461;  CURVE_OUT_V[373] = 1.069783604e-07;
    CURVE_IN_V[374] = 3.307847974;  CURVE_OUT_V[374] = 8.595481975e-08;
    CURVE_IN_V[375] = 3.316692488;  CURVE_OUT_V[375] = 6.923393009e-08;
    CURVE_IN_V[376] = 3.325537001;  CURVE_OUT_V[376] = 5.593676471e-08;
    CURVE_IN_V[377] = 3.334381514;  CURVE_OUT_V[377] = 4.53634312e-08;
    CURVE_IN_V[378] = 3.343226027;  CURVE_OUT_V[378] = 3.695675121e-08;
    CURVE_IN_V[379] = 3.352070541;  CURVE_OUT_V[379] = 3.02732656e-08;
    CURVE_IN_V[380] = 3.360915054;  CURVE_OUT_V[380] = 2.496009903e-08;
    CURVE_IN_V[381] = 3.369759567;  CURVE_OUT_V[381] = 2.07365097e-08;
    CURVE_IN_V[382] = 3.378604081;  CURVE_OUT_V[382] = 1.737918161e-08;
    CURVE_IN_V[383] = 3.387448594;  CURVE_OUT_V[383] = 1.471050622e-08;
    CURVE_IN_V[384] = 3.396293107;  CURVE_OUT_V[384] = 1.258924415e-08;
    CURVE_IN_V[385] = 3.405137621;  CURVE_OUT_V[385] = 1.090309287e-08;
    CURVE_IN_V[386] = 3.413982134;  CURVE_OUT_V[386] = 9.562766463e-09;
    CURVE_IN_V[387] = 3.422826647;  CURVE_OUT_V[387] = 8.497285921e-09;
    CURVE_IN_V[388] = 3.43167116;  CURVE_OUT_V[388] = 7.65022953e-09;
    CURVE_IN_V[389] = 3.440515674;  CURVE_OUT_V[389] = 6.976751123e-09;
    CURVE_IN_V[390] = 3.449360187;  CURVE_OUT_V[390] = 6.441207221e-09;
    CURVE_IN_V[391] = 3.4582047;  CURVE_OUT_V[391] = 6.015270998e-09;
    CURVE_IN_V[392] = 3.467049214;  CURVE_OUT_V[392] = 5.676430007e-09;
    CURVE_IN_V[393] = 3.475893727;  CURVE_OUT_V[393] = 5.406795257e-09;
    CURVE_IN_V[394] = 3.48473824;  CURVE_OUT_V[394] = 5.192151102e-09;
    CURVE_IN_V[395] = 3.493582754;  CURVE_OUT_V[395] = 5.021201837e-09;
    CURVE_IN_V[396] = 3.502427267;  CURVE_OUT_V[396] = 4.884971789e-09;
    CURVE_IN_V[397] = 3.51127178;  CURVE_OUT_V[397] = 4.776329827e-09;
    CURVE_IN_V[398] = 3.520116293;  CURVE_OUT_V[398] = 4.689609242e-09;
    CURVE_IN_V[399] = 3.528960807;  CURVE_OUT_V[399] = 4.620308226e-09;
    CURVE_IN_V[400] = 3.53780532;  CURVE_OUT_V[400] = 4.5648498e-09;
    curve_loaded = 1'b1;
  endfunction


  // Pin capacitance of in_v, published on in_c with a pin count of 1 (see NOTE 16).
  localparam real C_PIN_IN = 8.320837167e-15;  // F, measured (see NOTE 16)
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
//         40.69 fF, is the load on net outm2 at instance ro_vco/xinv11 of the
//         parent netlist: device capacitance 40.69 fF (xinv2 gaincell.out-,
//         xinv3 gaincell.in+, xinv12 inv2.in). It was measured in ngspice
//         with those cards alone on the node, the node driven rail to rail
//         and back by a ramp of 274.2 ps 10%-90%, as (charge in on the rise -
//         charge in on the fall) / (2 x swing), which cancels static
//         conduction. xinv2 (gaincell.out-) also drives this net; the
//         measurement holds its gates at the rail that turns its channels
//         off, so its capacitance is included and its drive is not modelled.
//         Override per instance, e.g. #(.C_LOAD_F(8.138e-14)) for twice the
//         default; 0.0 is the block's own deck with nothing attached.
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
//         slew that differs from C_LOAD_F's by more than LOAD_ALLOW_S, 12.3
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
//         (936.9 ps, the longest edge in the table). The DC transfer is
//         therefore the measured one, while an input ramping toward the
//         threshold keeps postponing the update and the output does not move
//         ahead of its delay.
//
// NOTE 9. Load axis. Measured at 0 fF, 20.35 fF, 40.69 fF, 81.38 fF, 162.8
//         fF, that is 0, 0.5, 1, 2, 4 times the default: zero is the unloaded
//         deck, and 0.5x to 4x spans a factor of 8 around the default for an
//         instance whose fan-out differs from the one measured. Between
//         points delay and time constant are interpolated linearly in load:
//         predicting each interior point from its neighbours, the worst error
//         is 12.3 ps linear in load and 48.6 ps linear in log(load). Outside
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
// NOTE 16. Pin capacitance of in: 8.321 fF. Measured in ngspice on the block
//          alone at instance ro_vco/xinv11 of the parent netlist, its
//          supplies at their DC levels, the pin driven 4.565e-09 V to 3.3 V
//          and back by a ramp of 274.2 ps 10%-90%, as (charge in on the rise
//          - charge in on the fall) / (2 x swing), which cancels static
//          conduction (residual 1.9% of the capacitive charge). The block's
//          own output is at the load the parent puts on it (ro_vco/outm2
//          40.69 fF): the Miller charge through the gate-drain capacitance
//          depends on how far the output moves during the input ramp.
//
// NOTE 17. Superposition. On net outm2 at ro_vco/xinv11 the published pin
//          capacitances (xinv12 inv2.in 24.02 fF; 24.02 fF, each measured on
//          its own block at its own centred slew) plus the fixed part no
//          model publishes (16.07 fF: ro_vco/xinv2 (driver gaincell.out-),
//          ro_vco/xinv3 (input pin gaincell.in+); measured as C_EFF with only
//          those cards attached) come to 40.1 fF, against 40.69 fF for the
//          whole node: -1.46%. The bound is 5%: the two measurements repeat
//          to 0.1% between step sizes, and C_EFF moves about 1.2% for a 25%
//          change of slew, so 5% admits a receiver centred within about 2x of
//          this driver's slew.
