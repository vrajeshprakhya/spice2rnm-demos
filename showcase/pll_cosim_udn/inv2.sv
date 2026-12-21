`timescale 1fs/1fs
// inv2: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 194.2 ps rising, 226.4 ps falling), 0.5x..2x.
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
  output s2r_nets_pkg::s2r_v out_v,
  input  s2r_nets_pkg::s2r_c out_c,   // F and pin count, summed load on out_v (see NOTE 4)
  output s2r_nets_pkg::s2r_c in_c   // F, pin capacitance of in_v, published (see NOTE 16)
);

  // A procedure cannot assign a net: the logic writes out_v__d and this assign drives out_v.
  real out_v__d;
  assign out_v = out_v__d;

  // Switching point and rails, from the measured static curve (see NOTE 5)
  localparam real V_THRESHOLD = 1.724862365;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999948;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 2.28859876e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999741;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.781559872;  // V, 10%-90% of the characterized input range, 0.0..3.47694984 V

  // Edge timing by input slew (see NOTE 6)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;            // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;   // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 5.659407732e-10;  // s, longest input-event gap read as one ramp (see NOTE 7)
  localparam real T_QUIET_S       = 1.016910827e-09;  // s, settle delay for a change that does not cross (see NOTE 8)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Load axis (see NOTE 9)
  localparam int  N_LOAD    = 5;  // table entries

  // Load net (see NOTE 4)
  localparam real C_LOAD_DEFAULT_F = 1.996e-13;        // F, C_LOAD_F's default, the measured context load
  localparam real LOAD_ALLOW_S     = 7.886092213e-12;  // s, the load axis's worst interpolation error
  localparam bit  LOAD_LOG_INTERP  = 1'b0;             // the load axis is interpolated in log(load)

  // Slew x load tables, set by their initializers and never written (see NOTE 10)
  real SLEW_S [0:N_SLEW-1] = '{9.709876081e-11, 1.426840764e-10, 2.096704992e-10, 3.081052864e-10, 4.527526185e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 9.98e-14, 1.996e-13, 3.992e-13, 7.984e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.598539339e-11, 4.098824368e-11, 4.662550509e-11, 5.290528552e-11, 5.981317209e-11},
    '{7.898054242e-11, 8.99484273e-11, 1.039765094e-10, 1.206608587e-10, 1.39861611e-10},
    '{1.177555288e-10, 1.281504175e-10, 1.441253082e-10, 1.66843372e-10, 1.941043008e-10},
    '{1.958554413e-10, 2.057083652e-10, 2.207885575e-10, 2.4388413e-10, 2.790870447e-10},
    '{3.525150049e-10, 3.619440644e-10, 3.762408185e-10, 3.980085744e-10, 4.312407516e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.446353802e-11, 4.83427624e-11, 5.332423344e-11, 5.928484304e-11, 6.610086373e-11},
    '{1.127960567e-10, 1.193635621e-10, 1.301629035e-10, 1.4311524e-10, 1.591772241e-10},
    '{1.798678582e-10, 1.856160764e-10, 1.952092183e-10, 2.109433992e-10, 2.328637705e-10},
    '{3.143230224e-10, 3.194010909e-10, 3.277309262e-10, 3.414124049e-10, 3.637282445e-10},
    '{5.833454314e-10, 5.879748711e-10, 5.953381533e-10, 6.071919123e-10, 6.264167315e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.485464093e-11, 3.128626622e-11, 4.025025784e-11, 5.234678101e-11, 6.867876849e-11},
    '{5.793340691e-11, 6.249807749e-11, 7.168855129e-11, 8.723722203e-11, 1.090461262e-10},
    '{9.772536779e-11, 9.94497159e-11, 1.049938913e-10, 1.170399932e-10, 1.391333544e-10},
    '{1.810561736e-10, 1.810565746e-10, 1.818771179e-10, 1.875711299e-10, 2.020659218e-10},
    '{3.477183168e-10, 3.477184633e-10, 3.477187013e-10, 3.477186681e-10, 3.515893333e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.044086753e-11, 3.552244666e-11, 4.28560352e-11, 5.380023138e-11, 6.909000702e-11},
    '{9.282286597e-11, 9.564960215e-11, 1.018424174e-10, 1.133280221e-10, 1.310920436e-10},
    '{1.619068051e-10, 1.619633658e-10, 1.650155634e-10, 1.728480683e-10, 1.881886465e-10},
    '{3.006456638e-10, 3.00645695e-10, 3.006461084e-10, 3.024960555e-10, 3.113169168e-10},
    '{5.781232141e-10, 5.781232289e-10, 5.78123389e-10, 5.7812381e-10, 5.782065165e-10}};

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
  localparam real DOMAIN_HI  = 3.47694984;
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
    CURVE_IN_V[  1] = 0.0086923746;  CURVE_OUT_V[  1] = 3.29999936;
    CURVE_IN_V[  2] = 0.0173847492;  CURVE_OUT_V[  2] = 3.299999201;
    CURVE_IN_V[  3] = 0.0260771238;  CURVE_OUT_V[  3] = 3.299999011;
    CURVE_IN_V[  4] = 0.0347694984;  CURVE_OUT_V[  4] = 3.299998772;
    CURVE_IN_V[  5] = 0.043461873;  CURVE_OUT_V[  5] = 3.299998474;
    CURVE_IN_V[  6] = 0.0521542476;  CURVE_OUT_V[  6] = 3.299998106;
    CURVE_IN_V[  7] = 0.0608466222;  CURVE_OUT_V[  7] = 3.299997658;
    CURVE_IN_V[  8] = 0.0695389968;  CURVE_OUT_V[  8] = 3.299997091;
    CURVE_IN_V[  9] = 0.0782313714;  CURVE_OUT_V[  9] = 3.299996396;
    CURVE_IN_V[ 10] = 0.086923746;  CURVE_OUT_V[ 10] = 3.299995541;
    CURVE_IN_V[ 11] = 0.0956161206;  CURVE_OUT_V[ 11] = 3.299994479;
    CURVE_IN_V[ 12] = 0.1043084952;  CURVE_OUT_V[ 12] = 3.29999317;
    CURVE_IN_V[ 13] = 0.1130008698;  CURVE_OUT_V[ 13] = 3.299991563;
    CURVE_IN_V[ 14] = 0.1216932444;  CURVE_OUT_V[ 14] = 3.29998958;
    CURVE_IN_V[ 15] = 0.130385619;  CURVE_OUT_V[ 15] = 3.299987133;
    CURVE_IN_V[ 16] = 0.1390779936;  CURVE_OUT_V[ 16] = 3.299984131;
    CURVE_IN_V[ 17] = 0.1477703682;  CURVE_OUT_V[ 17] = 3.299980448;
    CURVE_IN_V[ 18] = 0.1564627428;  CURVE_OUT_V[ 18] = 3.299975926;
    CURVE_IN_V[ 19] = 0.1651551174;  CURVE_OUT_V[ 19] = 3.299970396;
    CURVE_IN_V[ 20] = 0.173847492;  CURVE_OUT_V[ 20] = 3.299963632;
    CURVE_IN_V[ 21] = 0.1825398666;  CURVE_OUT_V[ 21] = 3.299955378;
    CURVE_IN_V[ 22] = 0.1912322412;  CURVE_OUT_V[ 22] = 3.29994531;
    CURVE_IN_V[ 23] = 0.1999246158;  CURVE_OUT_V[ 23] = 3.299933072;
    CURVE_IN_V[ 24] = 0.2086169904;  CURVE_OUT_V[ 24] = 3.299918194;
    CURVE_IN_V[ 25] = 0.217309365;  CURVE_OUT_V[ 25] = 3.299900162;
    CURVE_IN_V[ 26] = 0.2260017396;  CURVE_OUT_V[ 26] = 3.299878338;
    CURVE_IN_V[ 27] = 0.2346941142;  CURVE_OUT_V[ 27] = 3.299851974;
    CURVE_IN_V[ 28] = 0.2433864888;  CURVE_OUT_V[ 28] = 3.299820187;
    CURVE_IN_V[ 29] = 0.2520788634;  CURVE_OUT_V[ 29] = 3.299781943;
    CURVE_IN_V[ 30] = 0.260771238;  CURVE_OUT_V[ 30] = 3.299736025;
    CURVE_IN_V[ 31] = 0.2694636126;  CURVE_OUT_V[ 31] = 3.299681008;
    CURVE_IN_V[ 32] = 0.2781559872;  CURVE_OUT_V[ 32] = 3.299615242;
    CURVE_IN_V[ 33] = 0.2868483618;  CURVE_OUT_V[ 33] = 3.299536812;
    CURVE_IN_V[ 34] = 0.2955407364;  CURVE_OUT_V[ 34] = 3.299443535;
    CURVE_IN_V[ 35] = 0.304233111;  CURVE_OUT_V[ 35] = 3.299332906;
    CURVE_IN_V[ 36] = 0.3129254856;  CURVE_OUT_V[ 36] = 3.299202095;
    CURVE_IN_V[ 37] = 0.3216178602;  CURVE_OUT_V[ 37] = 3.299047961;
    CURVE_IN_V[ 38] = 0.3303102348;  CURVE_OUT_V[ 38] = 3.298867013;
    CURVE_IN_V[ 39] = 0.3390026094;  CURVE_OUT_V[ 39] = 3.298655475;
    CURVE_IN_V[ 40] = 0.347694984;  CURVE_OUT_V[ 40] = 3.298409285;
    CURVE_IN_V[ 41] = 0.3563873586;  CURVE_OUT_V[ 41] = 3.298124173;
    CURVE_IN_V[ 42] = 0.3650797332;  CURVE_OUT_V[ 42] = 3.297795728;
    CURVE_IN_V[ 43] = 0.3737721078;  CURVE_OUT_V[ 43] = 3.297419486;
    CURVE_IN_V[ 44] = 0.3824644824;  CURVE_OUT_V[ 44] = 3.296991053;
    CURVE_IN_V[ 45] = 0.391156857;  CURVE_OUT_V[ 45] = 3.296506202;
    CURVE_IN_V[ 46] = 0.3998492316;  CURVE_OUT_V[ 46] = 3.29596098;
    CURVE_IN_V[ 47] = 0.4085416062;  CURVE_OUT_V[ 47] = 3.29535183;
    CURVE_IN_V[ 48] = 0.4172339808;  CURVE_OUT_V[ 48] = 3.294675705;
    CURVE_IN_V[ 49] = 0.4259263554;  CURVE_OUT_V[ 49] = 3.293930108;
    CURVE_IN_V[ 50] = 0.43461873;  CURVE_OUT_V[ 50] = 3.293113176;
    CURVE_IN_V[ 51] = 0.4433111046;  CURVE_OUT_V[ 51] = 3.292223682;
    CURVE_IN_V[ 52] = 0.4520034792;  CURVE_OUT_V[ 52] = 3.291261075;
    CURVE_IN_V[ 53] = 0.4606958538;  CURVE_OUT_V[ 53] = 3.290225416;
    CURVE_IN_V[ 54] = 0.4693882284;  CURVE_OUT_V[ 54] = 3.289117347;
    CURVE_IN_V[ 55] = 0.478080603;  CURVE_OUT_V[ 55] = 3.28793804;
    CURVE_IN_V[ 56] = 0.4867729776;  CURVE_OUT_V[ 56] = 3.286689105;
    CURVE_IN_V[ 57] = 0.4954653522;  CURVE_OUT_V[ 57] = 3.285372518;
    CURVE_IN_V[ 58] = 0.5041577268;  CURVE_OUT_V[ 58] = 3.283990526;
    CURVE_IN_V[ 59] = 0.5128501014;  CURVE_OUT_V[ 59] = 3.282545599;
    CURVE_IN_V[ 60] = 0.521542476;  CURVE_OUT_V[ 60] = 3.28104029;
    CURVE_IN_V[ 61] = 0.5302348506;  CURVE_OUT_V[ 61] = 3.279477244;
    CURVE_IN_V[ 62] = 0.5389272252;  CURVE_OUT_V[ 62] = 3.277859061;
    CURVE_IN_V[ 63] = 0.5476195998;  CURVE_OUT_V[ 63] = 3.276188307;
    CURVE_IN_V[ 64] = 0.5563119744;  CURVE_OUT_V[ 64] = 3.274467433;
    CURVE_IN_V[ 65] = 0.565004349;  CURVE_OUT_V[ 65] = 3.27269877;
    CURVE_IN_V[ 66] = 0.5736967236;  CURVE_OUT_V[ 66] = 3.270884498;
    CURVE_IN_V[ 67] = 0.5823890982;  CURVE_OUT_V[ 67] = 3.26902662;
    CURVE_IN_V[ 68] = 0.5910814728;  CURVE_OUT_V[ 68] = 3.26712697;
    CURVE_IN_V[ 69] = 0.5997738474;  CURVE_OUT_V[ 69] = 3.265187205;
    CURVE_IN_V[ 70] = 0.608466222;  CURVE_OUT_V[ 70] = 3.263208797;
    CURVE_IN_V[ 71] = 0.6171585966;  CURVE_OUT_V[ 71] = 3.261193045;
    CURVE_IN_V[ 72] = 0.6258509712;  CURVE_OUT_V[ 72] = 3.259141095;
    CURVE_IN_V[ 73] = 0.6345433458;  CURVE_OUT_V[ 73] = 3.257053932;
    CURVE_IN_V[ 74] = 0.6432357204;  CURVE_OUT_V[ 74] = 3.254932376;
    CURVE_IN_V[ 75] = 0.651928095;  CURVE_OUT_V[ 75] = 3.252777142;
    CURVE_IN_V[ 76] = 0.6606204696;  CURVE_OUT_V[ 76] = 3.250588785;
    CURVE_IN_V[ 77] = 0.6693128442;  CURVE_OUT_V[ 77] = 3.248367784;
    CURVE_IN_V[ 78] = 0.6780052188;  CURVE_OUT_V[ 78] = 3.246114476;
    CURVE_IN_V[ 79] = 0.6866975934;  CURVE_OUT_V[ 79] = 3.243829121;
    CURVE_IN_V[ 80] = 0.695389968;  CURVE_OUT_V[ 80] = 3.241511894;
    CURVE_IN_V[ 81] = 0.7040823426;  CURVE_OUT_V[ 81] = 3.239162899;
    CURVE_IN_V[ 82] = 0.7127747172;  CURVE_OUT_V[ 82] = 3.236782154;
    CURVE_IN_V[ 83] = 0.7214670918;  CURVE_OUT_V[ 83] = 3.234369627;
    CURVE_IN_V[ 84] = 0.7301594664;  CURVE_OUT_V[ 84] = 3.231925214;
    CURVE_IN_V[ 85] = 0.738851841;  CURVE_OUT_V[ 85] = 3.22944879;
    CURVE_IN_V[ 86] = 0.7475442156;  CURVE_OUT_V[ 86] = 3.226940153;
    CURVE_IN_V[ 87] = 0.7562365902;  CURVE_OUT_V[ 87] = 3.224399079;
    CURVE_IN_V[ 88] = 0.7649289648;  CURVE_OUT_V[ 88] = 3.221825292;
    CURVE_IN_V[ 89] = 0.7736213394;  CURVE_OUT_V[ 89] = 3.219218497;
    CURVE_IN_V[ 90] = 0.782313714;  CURVE_OUT_V[ 90] = 3.216578356;
    CURVE_IN_V[ 91] = 0.7910060886;  CURVE_OUT_V[ 91] = 3.2139045;
    CURVE_IN_V[ 92] = 0.7996984632;  CURVE_OUT_V[ 92] = 3.211196543;
    CURVE_IN_V[ 93] = 0.8083908378;  CURVE_OUT_V[ 93] = 3.208454069;
    CURVE_IN_V[ 94] = 0.8170832124;  CURVE_OUT_V[ 94] = 3.205676633;
    CURVE_IN_V[ 95] = 0.825775587;  CURVE_OUT_V[ 95] = 3.202863761;
    CURVE_IN_V[ 96] = 0.8344679616;  CURVE_OUT_V[ 96] = 3.200014964;
    CURVE_IN_V[ 97] = 0.8431603362;  CURVE_OUT_V[ 97] = 3.197129728;
    CURVE_IN_V[ 98] = 0.8518527108;  CURVE_OUT_V[ 98] = 3.194207517;
    CURVE_IN_V[ 99] = 0.8605450854;  CURVE_OUT_V[ 99] = 3.191247774;
    CURVE_IN_V[100] = 0.86923746;  CURVE_OUT_V[100] = 3.18824991;
    CURVE_IN_V[101] = 0.8779298346;  CURVE_OUT_V[101] = 3.185213315;
    CURVE_IN_V[102] = 0.8866222092;  CURVE_OUT_V[102] = 3.182137366;
    CURVE_IN_V[103] = 0.8953145838;  CURVE_OUT_V[103] = 3.179021401;
    CURVE_IN_V[104] = 0.9040069584;  CURVE_OUT_V[104] = 3.175864737;
    CURVE_IN_V[105] = 0.912699333;  CURVE_OUT_V[105] = 3.172666675;
    CURVE_IN_V[106] = 0.9213917076;  CURVE_OUT_V[106] = 3.169426473;
    CURVE_IN_V[107] = 0.9300840822;  CURVE_OUT_V[107] = 3.16614337;
    CURVE_IN_V[108] = 0.9387764568;  CURVE_OUT_V[108] = 3.162816579;
    CURVE_IN_V[109] = 0.9474688314;  CURVE_OUT_V[109] = 3.159445271;
    CURVE_IN_V[110] = 0.956161206;  CURVE_OUT_V[110] = 3.156028587;
    CURVE_IN_V[111] = 0.9648535806;  CURVE_OUT_V[111] = 3.152565649;
    CURVE_IN_V[112] = 0.9735459552;  CURVE_OUT_V[112] = 3.14905553;
    CURVE_IN_V[113] = 0.9822383298;  CURVE_OUT_V[113] = 3.145497274;
    CURVE_IN_V[114] = 0.9909307044;  CURVE_OUT_V[114] = 3.141889875;
    CURVE_IN_V[115] = 0.999623079;  CURVE_OUT_V[115] = 3.138232297;
    CURVE_IN_V[116] = 1.008315454;  CURVE_OUT_V[116] = 3.13452346;
    CURVE_IN_V[117] = 1.017007828;  CURVE_OUT_V[117] = 3.13076224;
    CURVE_IN_V[118] = 1.025700203;  CURVE_OUT_V[118] = 3.126947458;
    CURVE_IN_V[119] = 1.034392577;  CURVE_OUT_V[119] = 3.123077903;
    CURVE_IN_V[120] = 1.043084952;  CURVE_OUT_V[120] = 3.119152291;
    CURVE_IN_V[121] = 1.051777327;  CURVE_OUT_V[121] = 3.115169298;
    CURVE_IN_V[122] = 1.060469701;  CURVE_OUT_V[122] = 3.111127546;
    CURVE_IN_V[123] = 1.069162076;  CURVE_OUT_V[123] = 3.107025579;
    CURVE_IN_V[124] = 1.07785445;  CURVE_OUT_V[124] = 3.102861891;
    CURVE_IN_V[125] = 1.086546825;  CURVE_OUT_V[125] = 3.098634909;
    CURVE_IN_V[126] = 1.0952392;  CURVE_OUT_V[126] = 3.094342973;
    CURVE_IN_V[127] = 1.103931574;  CURVE_OUT_V[127] = 3.089984361;
    CURVE_IN_V[128] = 1.112623949;  CURVE_OUT_V[128] = 3.08555727;
    CURVE_IN_V[129] = 1.121316323;  CURVE_OUT_V[129] = 3.081059814;
    CURVE_IN_V[130] = 1.130008698;  CURVE_OUT_V[130] = 3.076490008;
    CURVE_IN_V[131] = 1.138701073;  CURVE_OUT_V[131] = 3.071845781;
    CURVE_IN_V[132] = 1.147393447;  CURVE_OUT_V[132] = 3.067124949;
    CURVE_IN_V[133] = 1.156085822;  CURVE_OUT_V[133] = 3.062325225;
    CURVE_IN_V[134] = 1.164778196;  CURVE_OUT_V[134] = 3.057444218;
    CURVE_IN_V[135] = 1.173470571;  CURVE_OUT_V[135] = 3.052479401;
    CURVE_IN_V[136] = 1.182162946;  CURVE_OUT_V[136] = 3.047428121;
    CURVE_IN_V[137] = 1.19085532;  CURVE_OUT_V[137] = 3.042287583;
    CURVE_IN_V[138] = 1.199547695;  CURVE_OUT_V[138] = 3.037054834;
    CURVE_IN_V[139] = 1.208240069;  CURVE_OUT_V[139] = 3.031726781;
    CURVE_IN_V[140] = 1.216932444;  CURVE_OUT_V[140] = 3.026300146;
    CURVE_IN_V[141] = 1.225624819;  CURVE_OUT_V[141] = 3.020771463;
    CURVE_IN_V[142] = 1.234317193;  CURVE_OUT_V[142] = 3.015137075;
    CURVE_IN_V[143] = 1.243009568;  CURVE_OUT_V[143] = 3.009393094;
    CURVE_IN_V[144] = 1.251701942;  CURVE_OUT_V[144] = 3.003535422;
    CURVE_IN_V[145] = 1.260394317;  CURVE_OUT_V[145] = 2.997559701;
    CURVE_IN_V[146] = 1.269086692;  CURVE_OUT_V[146] = 2.991461299;
    CURVE_IN_V[147] = 1.277779066;  CURVE_OUT_V[147] = 2.985235295;
    CURVE_IN_V[148] = 1.286471441;  CURVE_OUT_V[148] = 2.978876436;
    CURVE_IN_V[149] = 1.295163815;  CURVE_OUT_V[149] = 2.972379131;
    CURVE_IN_V[150] = 1.30385619;  CURVE_OUT_V[150] = 2.9657374;
    CURVE_IN_V[151] = 1.312548565;  CURVE_OUT_V[151] = 2.958944854;
    CURVE_IN_V[152] = 1.321240939;  CURVE_OUT_V[152] = 2.951994648;
    CURVE_IN_V[153] = 1.329933314;  CURVE_OUT_V[153] = 2.944879429;
    CURVE_IN_V[154] = 1.338625688;  CURVE_OUT_V[154] = 2.93759128;
    CURVE_IN_V[155] = 1.347318063;  CURVE_OUT_V[155] = 2.930121684;
    CURVE_IN_V[156] = 1.356010438;  CURVE_OUT_V[156] = 2.922461447;
    CURVE_IN_V[157] = 1.364702812;  CURVE_OUT_V[157] = 2.914600615;
    CURVE_IN_V[158] = 1.373395187;  CURVE_OUT_V[158] = 2.906528393;
    CURVE_IN_V[159] = 1.382087561;  CURVE_OUT_V[159] = 2.898233037;
    CURVE_IN_V[160] = 1.390779936;  CURVE_OUT_V[160] = 2.889701748;
    CURVE_IN_V[161] = 1.399472311;  CURVE_OUT_V[161] = 2.880920538;
    CURVE_IN_V[162] = 1.408164685;  CURVE_OUT_V[162] = 2.871874071;
    CURVE_IN_V[163] = 1.41685706;  CURVE_OUT_V[163] = 2.862545457;
    CURVE_IN_V[164] = 1.425549434;  CURVE_OUT_V[164] = 2.852916061;
    CURVE_IN_V[165] = 1.434241809;  CURVE_OUT_V[165] = 2.842965227;
    CURVE_IN_V[166] = 1.442934184;  CURVE_OUT_V[166] = 2.832669967;
    CURVE_IN_V[167] = 1.451626558;  CURVE_OUT_V[167] = 2.822004588;
    CURVE_IN_V[168] = 1.460318933;  CURVE_OUT_V[168] = 2.810940219;
    CURVE_IN_V[169] = 1.469011307;  CURVE_OUT_V[169] = 2.79944427;
    CURVE_IN_V[170] = 1.477703682;  CURVE_OUT_V[170] = 2.787479728;
    CURVE_IN_V[171] = 1.486396057;  CURVE_OUT_V[171] = 2.775004281;
    CURVE_IN_V[172] = 1.495088431;  CURVE_OUT_V[172] = 2.761969219;
    CURVE_IN_V[173] = 1.503780806;  CURVE_OUT_V[173] = 2.748318041;
    CURVE_IN_V[174] = 1.51247318;  CURVE_OUT_V[174] = 2.733984633;
    CURVE_IN_V[175] = 1.521165555;  CURVE_OUT_V[175] = 2.718890894;
    CURVE_IN_V[176] = 1.52985793;  CURVE_OUT_V[176] = 2.702943566;
    CURVE_IN_V[177] = 1.538550304;  CURVE_OUT_V[177] = 2.686029934;
    CURVE_IN_V[178] = 1.547242679;  CURVE_OUT_V[178] = 2.668011973;
    CURVE_IN_V[179] = 1.555935053;  CURVE_OUT_V[179] = 2.648718125;
    CURVE_IN_V[180] = 1.564627428;  CURVE_OUT_V[180] = 2.627931755;
    CURVE_IN_V[181] = 1.573319803;  CURVE_OUT_V[181] = 2.605374786;
    CURVE_IN_V[182] = 1.582012177;  CURVE_OUT_V[182] = 2.580684919;
    CURVE_IN_V[183] = 1.590704552;  CURVE_OUT_V[183] = 2.553386055;
    CURVE_IN_V[184] = 1.599396926;  CURVE_OUT_V[184] = 2.522858371;
    CURVE_IN_V[185] = 1.608089301;  CURVE_OUT_V[185] = 2.488336507;
    CURVE_IN_V[186] = 1.616781676;  CURVE_OUT_V[186] = 2.449008842;
    CURVE_IN_V[187] = 1.62547405;  CURVE_OUT_V[187] = 2.404291548;
    CURVE_IN_V[188] = 1.634166425;  CURVE_OUT_V[188] = 2.354142253;
    CURVE_IN_V[189] = 1.642858799;  CURVE_OUT_V[189] = 2.299064075;
    CURVE_IN_V[190] = 1.651551174;  CURVE_OUT_V[190] = 2.239783811;
    CURVE_IN_V[191] = 1.660243549;  CURVE_OUT_V[191] = 2.176981756;
    CURVE_IN_V[192] = 1.668935923;  CURVE_OUT_V[192] = 2.111234749;
    CURVE_IN_V[193] = 1.677628298;  CURVE_OUT_V[193] = 2.043052274;
    CURVE_IN_V[194] = 1.686320672;  CURVE_OUT_V[194] = 1.972911052;
    CURVE_IN_V[195] = 1.695013047;  CURVE_OUT_V[195] = 1.901272247;
    CURVE_IN_V[196] = 1.703705422;  CURVE_OUT_V[196] = 1.828588069;
    CURVE_IN_V[197] = 1.712397796;  CURVE_OUT_V[197] = 1.755303995;
    CURVE_IN_V[198] = 1.721090171;  CURVE_OUT_V[198] = 1.681859595;
    CURVE_IN_V[199] = 1.729782545;  CURVE_OUT_V[199] = 1.608688998;
    CURVE_IN_V[200] = 1.73847492;  CURVE_OUT_V[200] = 1.53622092;
    CURVE_IN_V[201] = 1.747167295;  CURVE_OUT_V[201] = 1.464877799;
    CURVE_IN_V[202] = 1.755859669;  CURVE_OUT_V[202] = 1.39507341;
    CURVE_IN_V[203] = 1.764552044;  CURVE_OUT_V[203] = 1.32720836;
    CURVE_IN_V[204] = 1.773244418;  CURVE_OUT_V[204] = 1.261663062;
    CURVE_IN_V[205] = 1.781936793;  CURVE_OUT_V[205] = 1.198788195;
    CURVE_IN_V[206] = 1.790629168;  CURVE_OUT_V[206] = 1.13889323;
    CURVE_IN_V[207] = 1.799321542;  CURVE_OUT_V[207] = 1.082234261;
    CURVE_IN_V[208] = 1.808013917;  CURVE_OUT_V[208] = 1.02900304;
    CURVE_IN_V[209] = 1.816706291;  CURVE_OUT_V[209] = 0.9793194925;
    CURVE_IN_V[210] = 1.825398666;  CURVE_OUT_V[210] = 0.9332297453;
    CURVE_IN_V[211] = 1.834091041;  CURVE_OUT_V[211] = 0.8907098789;
    CURVE_IN_V[212] = 1.842783415;  CURVE_OUT_V[212] = 0.851671523;
    CURVE_IN_V[213] = 1.85147579;  CURVE_OUT_V[213] = 0.8159619964;
    CURVE_IN_V[214] = 1.860168164;  CURVE_OUT_V[214] = 0.7833580294;
    CURVE_IN_V[215] = 1.868860539;  CURVE_OUT_V[215] = 0.7535679744;
    CURVE_IN_V[216] = 1.877552914;  CURVE_OUT_V[216] = 0.7262578584;
    CURVE_IN_V[217] = 1.886245288;  CURVE_OUT_V[217] = 0.7010923744;
    CURVE_IN_V[218] = 1.894937663;  CURVE_OUT_V[218] = 0.6777675597;
    CURVE_IN_V[219] = 1.903630037;  CURVE_OUT_V[219] = 0.6560245666;
    CURVE_IN_V[220] = 1.912322412;  CURVE_OUT_V[220] = 0.6356494213;
    CURVE_IN_V[221] = 1.921014787;  CURVE_OUT_V[221] = 0.6164668369;
    CURVE_IN_V[222] = 1.929707161;  CURVE_OUT_V[222] = 0.5983329464;
    CURVE_IN_V[223] = 1.938399536;  CURVE_OUT_V[223] = 0.5811288519;
    CURVE_IN_V[224] = 1.94709191;  CURVE_OUT_V[224] = 0.5647554152;
    CURVE_IN_V[225] = 1.955784285;  CURVE_OUT_V[225] = 0.5491292019;
    CURVE_IN_V[226] = 1.96447666;  CURVE_OUT_V[226] = 0.5341793541;
    CURVE_IN_V[227] = 1.973169034;  CURVE_OUT_V[227] = 0.5198451802;
    CURVE_IN_V[228] = 1.981861409;  CURVE_OUT_V[228] = 0.506074284;
    CURVE_IN_V[229] = 1.990553783;  CURVE_OUT_V[229] = 0.4928211017;
    CURVE_IN_V[230] = 1.999246158;  CURVE_OUT_V[230] = 0.4800457451;
    CURVE_IN_V[231] = 2.007938533;  CURVE_OUT_V[231] = 0.4677130822;
    CURVE_IN_V[232] = 2.016630907;  CURVE_OUT_V[232] = 0.4557919975;
    CURVE_IN_V[233] = 2.025323282;  CURVE_OUT_V[233] = 0.4442547895;
    CURVE_IN_V[234] = 2.034015656;  CURVE_OUT_V[234] = 0.4330766822;
    CURVE_IN_V[235] = 2.042708031;  CURVE_OUT_V[235] = 0.4222354177;
    CURVE_IN_V[236] = 2.051400406;  CURVE_OUT_V[236] = 0.4117109214;
    CURVE_IN_V[237] = 2.06009278;  CURVE_OUT_V[237] = 0.4014850214;
    CURVE_IN_V[238] = 2.068785155;  CURVE_OUT_V[238] = 0.3915412101;
    CURVE_IN_V[239] = 2.077477529;  CURVE_OUT_V[239] = 0.3818644445;
    CURVE_IN_V[240] = 2.086169904;  CURVE_OUT_V[240] = 0.3724409766;
    CURVE_IN_V[241] = 2.094862279;  CURVE_OUT_V[241] = 0.3632582064;
    CURVE_IN_V[242] = 2.103554653;  CURVE_OUT_V[242] = 0.3543045568;
    CURVE_IN_V[243] = 2.112247028;  CURVE_OUT_V[243] = 0.3455693642;
    CURVE_IN_V[244] = 2.120939402;  CURVE_OUT_V[244] = 0.3370427854;
    CURVE_IN_V[245] = 2.129631777;  CURVE_OUT_V[245] = 0.3287157144;
    CURVE_IN_V[246] = 2.138324152;  CURVE_OUT_V[246] = 0.3205797105;
    CURVE_IN_V[247] = 2.147016526;  CURVE_OUT_V[247] = 0.3126269364;
    CURVE_IN_V[248] = 2.155708901;  CURVE_OUT_V[248] = 0.3048501005;
    CURVE_IN_V[249] = 2.164401275;  CURVE_OUT_V[249] = 0.2972424086;
    CURVE_IN_V[250] = 2.17309365;  CURVE_OUT_V[250] = 0.2897975214;
    CURVE_IN_V[251] = 2.181786025;  CURVE_OUT_V[251] = 0.2825095129;
    CURVE_IN_V[252] = 2.190478399;  CURVE_OUT_V[252] = 0.2753728376;
    CURVE_IN_V[253] = 2.199170774;  CURVE_OUT_V[253] = 0.2683822992;
    CURVE_IN_V[254] = 2.207863148;  CURVE_OUT_V[254] = 0.261533022;
    CURVE_IN_V[255] = 2.216555523;  CURVE_OUT_V[255] = 0.2548204272;
    CURVE_IN_V[256] = 2.225247898;  CURVE_OUT_V[256] = 0.2482402084;
    CURVE_IN_V[257] = 2.233940272;  CURVE_OUT_V[257] = 0.2417883127;
    CURVE_IN_V[258] = 2.242632647;  CURVE_OUT_V[258] = 0.235460921;
    CURVE_IN_V[259] = 2.251325021;  CURVE_OUT_V[259] = 0.2292544335;
    CURVE_IN_V[260] = 2.260017396;  CURVE_OUT_V[260] = 0.2231654532;
    CURVE_IN_V[261] = 2.268709771;  CURVE_OUT_V[261] = 0.2171907726;
    CURVE_IN_V[262] = 2.277402145;  CURVE_OUT_V[262] = 0.2113273615;
    CURVE_IN_V[263] = 2.28609452;  CURVE_OUT_V[263] = 0.2055723557;
    CURVE_IN_V[264] = 2.294786894;  CURVE_OUT_V[264] = 0.1999230508;
    CURVE_IN_V[265] = 2.303479269;  CURVE_OUT_V[265] = 0.1943768907;
    CURVE_IN_V[266] = 2.312171644;  CURVE_OUT_V[266] = 0.1889314642;
    CURVE_IN_V[267] = 2.320864018;  CURVE_OUT_V[267] = 0.1835845038;
    CURVE_IN_V[268] = 2.329556393;  CURVE_OUT_V[268] = 0.1783338853;
    CURVE_IN_V[269] = 2.338248767;  CURVE_OUT_V[269] = 0.1731776414;
    CURVE_IN_V[270] = 2.346941142;  CURVE_OUT_V[270] = 0.1681139864;
    CURVE_IN_V[271] = 2.355633517;  CURVE_OUT_V[271] = 0.1631413717;
    CURVE_IN_V[272] = 2.364325891;  CURVE_OUT_V[272] = 0.1582585906;
    CURVE_IN_V[273] = 2.373018266;  CURVE_OUT_V[273] = 0.1534649348;
    CURVE_IN_V[274] = 2.38171064;  CURVE_OUT_V[274] = 0.1487602505;
    CURVE_IN_V[275] = 2.390403015;  CURVE_OUT_V[275] = 0.1441444381;
    CURVE_IN_V[276] = 2.39909539;  CURVE_OUT_V[276] = 0.1396162737;
    CURVE_IN_V[277] = 2.407787764;  CURVE_OUT_V[277] = 0.1351729235;
    CURVE_IN_V[278] = 2.416480139;  CURVE_OUT_V[278] = 0.1308110407;
    CURVE_IN_V[279] = 2.425172513;  CURVE_OUT_V[279] = 0.1265278411;
    CURVE_IN_V[280] = 2.433864888;  CURVE_OUT_V[280] = 0.1223212367;
    CURVE_IN_V[281] = 2.442557263;  CURVE_OUT_V[281] = 0.1181896127;
    CURVE_IN_V[282] = 2.451249637;  CURVE_OUT_V[282] = 0.1141316398;
    CURVE_IN_V[283] = 2.459942012;  CURVE_OUT_V[283] = 0.110146173;
    CURVE_IN_V[284] = 2.468634386;  CURVE_OUT_V[284] = 0.1062321912;
    CURVE_IN_V[285] = 2.477326761;  CURVE_OUT_V[285] = 0.1023887733;
    CURVE_IN_V[286] = 2.486019136;  CURVE_OUT_V[286] = 0.09861508049;
    CURVE_IN_V[287] = 2.49471151;  CURVE_OUT_V[287] = 0.09491034827;
    CURVE_IN_V[288] = 2.503403885;  CURVE_OUT_V[288] = 0.09127388213;
    CURVE_IN_V[289] = 2.512096259;  CURVE_OUT_V[289] = 0.08770505598;
    CURVE_IN_V[290] = 2.520788634;  CURVE_OUT_V[290] = 0.08420331176;
    CURVE_IN_V[291] = 2.529481009;  CURVE_OUT_V[291] = 0.08076816075;
    CURVE_IN_V[292] = 2.538173383;  CURVE_OUT_V[292] = 0.0773991852;
    CURVE_IN_V[293] = 2.546865758;  CURVE_OUT_V[293] = 0.07409604107;
    CURVE_IN_V[294] = 2.555558132;  CURVE_OUT_V[294] = 0.0708584615;
    CURVE_IN_V[295] = 2.564250507;  CURVE_OUT_V[295] = 0.06768626059;
    CURVE_IN_V[296] = 2.572942882;  CURVE_OUT_V[296] = 0.0645793379;
    CURVE_IN_V[297] = 2.581635256;  CURVE_OUT_V[297] = 0.06153768329;
    CURVE_IN_V[298] = 2.590327631;  CURVE_OUT_V[298] = 0.05856138245;
    CURVE_IN_V[299] = 2.599020005;  CURVE_OUT_V[299] = 0.0556506222;
    CURVE_IN_V[300] = 2.60771238;  CURVE_OUT_V[300] = 0.0528056963;
    CURVE_IN_V[301] = 2.616404755;  CURVE_OUT_V[301] = 0.05002701116;
    CURVE_IN_V[302] = 2.625097129;  CURVE_OUT_V[302] = 0.04731509139;
    CURVE_IN_V[303] = 2.633789504;  CURVE_OUT_V[303] = 0.04467058459;
    CURVE_IN_V[304] = 2.642481878;  CURVE_OUT_V[304] = 0.04209426542;
    CURVE_IN_V[305] = 2.651174253;  CURVE_OUT_V[305] = 0.03958703849;
    CURVE_IN_V[306] = 2.659866628;  CURVE_OUT_V[306] = 0.03714993954;
    CURVE_IN_V[307] = 2.668559002;  CURVE_OUT_V[307] = 0.03478413427;
    CURVE_IN_V[308] = 2.677251377;  CURVE_OUT_V[308] = 0.03249091411;
    CURVE_IN_V[309] = 2.685943751;  CURVE_OUT_V[309] = 0.03027168881;
    CURVE_IN_V[310] = 2.694636126;  CURVE_OUT_V[310] = 0.02812797424;
    CURVE_IN_V[311] = 2.703328501;  CURVE_OUT_V[311] = 0.02606137555;
    CURVE_IN_V[312] = 2.712020875;  CURVE_OUT_V[312] = 0.02407356423;
    CURVE_IN_V[313] = 2.72071325;  CURVE_OUT_V[313] = 0.02216624862;
    CURVE_IN_V[314] = 2.729405624;  CURVE_OUT_V[314] = 0.0203411375;
    CURVE_IN_V[315] = 2.738097999;  CURVE_OUT_V[315] = 0.0185998965;
    CURVE_IN_V[316] = 2.746790374;  CURVE_OUT_V[316] = 0.01694409705;
    CURVE_IN_V[317] = 2.755482748;  CURVE_OUT_V[317] = 0.01537515839;
    CURVE_IN_V[318] = 2.764175123;  CURVE_OUT_V[318] = 0.0138942839;
    CURVE_IN_V[319] = 2.772867497;  CURVE_OUT_V[319] = 0.01250239316;
    CURVE_IN_V[320] = 2.781559872;  CURVE_OUT_V[320] = 0.01120005206;
    CURVE_IN_V[321] = 2.790252247;  CURVE_OUT_V[321] = 0.009987404008;
    CURVE_IN_V[322] = 2.798944621;  CURVE_OUT_V[322] = 0.008864105818;
    CURVE_IN_V[323] = 2.807636996;  CURVE_OUT_V[323] = 0.007829272282;
    CURVE_IN_V[324] = 2.81632937;  CURVE_OUT_V[324] = 0.006881433625;
    CURVE_IN_V[325] = 2.825021745;  CURVE_OUT_V[325] = 0.006018510187;
    CURVE_IN_V[326] = 2.83371412;  CURVE_OUT_V[326] = 0.00523780766;
    CURVE_IN_V[327] = 2.842406494;  CURVE_OUT_V[327] = 0.004536035441;
    CURVE_IN_V[328] = 2.851098869;  CURVE_OUT_V[328] = 0.003909349201;
    CURVE_IN_V[329] = 2.859791243;  CURVE_OUT_V[329] = 0.003353417118;
    CURVE_IN_V[330] = 2.868483618;  CURVE_OUT_V[330] = 0.002863506987;
    CURVE_IN_V[331] = 2.877175993;  CURVE_OUT_V[331] = 0.002434590101;
    CURVE_IN_V[332] = 2.885868367;  CURVE_OUT_V[332] = 0.002061455772;
    CURVE_IN_V[333] = 2.894560742;  CURVE_OUT_V[333] = 0.00173882972;
    CURVE_IN_V[334] = 2.903253116;  CURVE_OUT_V[334] = 0.00146148915;
    CURVE_IN_V[335] = 2.911945491;  CURVE_OUT_V[335] = 0.001224367798;
    CURVE_IN_V[336] = 2.920637866;  CURVE_OUT_V[336] = 0.001022645393;
    CURVE_IN_V[337] = 2.92933024;  CURVE_OUT_V[337] = 0.0008518178291;
    CURVE_IN_V[338] = 2.938022615;  CURVE_OUT_V[338] = 0.0007077462091;
    CURVE_IN_V[339] = 2.946714989;  CURVE_OUT_V[339] = 0.0005866848907;
    CURVE_IN_V[340] = 2.955407364;  CURVE_OUT_V[340] = 0.0004852904728;
    CURVE_IN_V[341] = 2.964099739;  CURVE_OUT_V[341] = 0.0004006147555;
    CURVE_IN_V[342] = 2.972792113;  CURVE_OUT_V[342] = 0.000330085411;
    CURVE_IN_V[343] = 2.981484488;  CURVE_OUT_V[343] = 0.0002714782209;
    CURVE_IN_V[344] = 2.990176862;  CURVE_OUT_V[344] = 0.000222884397;
    CURVE_IN_V[345] = 2.998869237;  CURVE_OUT_V[345] = 0.0001826759523;
    CURVE_IN_V[346] = 3.007561612;  CURVE_OUT_V[346] = 0.0001494713387;
    CURVE_IN_V[347] = 3.016253986;  CURVE_OUT_V[347] = 0.0001221028886;
    CURVE_IN_V[348] = 3.024946361;  CURVE_OUT_V[348] = 9.958697409e-05;
    CURVE_IN_V[349] = 3.033638735;  CURVE_OUT_V[349] = 8.109730842e-05;
    CURVE_IN_V[350] = 3.04233111;  CURVE_OUT_V[350] = 6.594146997e-05;
    CURVE_IN_V[351] = 3.051023485;  CURVE_OUT_V[351] = 5.354051844e-05;
    CURVE_IN_V[352] = 3.059715859;  CURVE_OUT_V[352] = 4.341144244e-05;
    CURVE_IN_V[353] = 3.068408234;  CURVE_OUT_V[353] = 3.515213067e-05;
    CURVE_IN_V[354] = 3.077100608;  CURVE_OUT_V[354] = 2.8428551e-05;
    CURVE_IN_V[355] = 3.085792983;  CURVE_OUT_V[355] = 2.296384022e-05;
    CURVE_IN_V[356] = 3.094485358;  CURVE_OUT_V[356] = 1.852903761e-05;
    CURVE_IN_V[357] = 3.103177732;  CURVE_OUT_V[357] = 1.493522792e-05;
    CURVE_IN_V[358] = 3.111870107;  CURVE_OUT_V[358] = 1.202689198e-05;
    CURVE_IN_V[359] = 3.120562481;  CURVE_OUT_V[359] = 9.676290961e-06;
    CURVE_IN_V[360] = 3.129254856;  CURVE_OUT_V[360] = 7.778734191e-06;
    CURVE_IN_V[361] = 3.137947231;  CURVE_OUT_V[361] = 6.248603333e-06;
    CURVE_IN_V[362] = 3.146639605;  CURVE_OUT_V[362] = 5.016020558e-06;
    CURVE_IN_V[363] = 3.15533198;  CURVE_OUT_V[363] = 4.024065366e-06;
    CURVE_IN_V[364] = 3.164024354;  CURVE_OUT_V[364] = 3.226456843e-06;
    CURVE_IN_V[365] = 3.172716729;  CURVE_OUT_V[365] = 2.585629569e-06;
    CURVE_IN_V[366] = 3.181409104;  CURVE_OUT_V[366] = 2.071141134e-06;
    CURVE_IN_V[367] = 3.190101478;  CURVE_OUT_V[367] = 1.658358192e-06;
    CURVE_IN_V[368] = 3.198793853;  CURVE_OUT_V[368] = 1.32737528e-06;
    CURVE_IN_V[369] = 3.207486227;  CURVE_OUT_V[369] = 1.062127712e-06;
    CURVE_IN_V[370] = 3.216178602;  CURVE_OUT_V[370] = 8.49665482e-07;
    CURVE_IN_V[371] = 3.224870977;  CURVE_OUT_V[371] = 6.795604448e-07;
    CURVE_IN_V[372] = 3.233563351;  CURVE_OUT_V[372] = 5.434232742e-07;
    CURVE_IN_V[373] = 3.242255726;  CURVE_OUT_V[373] = 4.345107821e-07;
    CURVE_IN_V[374] = 3.2509481;  CURVE_OUT_V[374] = 3.474072165e-07;
    CURVE_IN_V[375] = 3.259640475;  CURVE_OUT_V[375] = 2.777660837e-07;
    CURVE_IN_V[376] = 3.26833285;  CURVE_OUT_V[376] = 2.221013079e-07;
    CURVE_IN_V[377] = 3.277025224;  CURVE_OUT_V[377] = 1.776185466e-07;
    CURVE_IN_V[378] = 3.285717599;  CURVE_OUT_V[378] = 1.420791221e-07;
    CURVE_IN_V[379] = 3.294409973;  CURVE_OUT_V[379] = 1.136903791e-07;
    CURVE_IN_V[380] = 3.303102348;  CURVE_OUT_V[380] = 9.101743447e-08;
    CURVE_IN_V[381] = 3.311794723;  CURVE_OUT_V[381] = 7.291222268e-08;
    CURVE_IN_V[382] = 3.320487097;  CURVE_OUT_V[382] = 5.845647714e-08;
    CURVE_IN_V[383] = 3.329179472;  CURVE_OUT_V[383] = 4.691596368e-08;
    CURVE_IN_V[384] = 3.337871846;  CURVE_OUT_V[384] = 3.770376022e-08;
    CURVE_IN_V[385] = 3.346564221;  CURVE_OUT_V[385] = 3.035081945e-08;
    CURVE_IN_V[386] = 3.355256596;  CURVE_OUT_V[386] = 2.448237736e-08;
    CURVE_IN_V[387] = 3.36394897;  CURVE_OUT_V[387] = 1.979906174e-08;
    CURVE_IN_V[388] = 3.372641345;  CURVE_OUT_V[388] = 1.606176893e-08;
    CURVE_IN_V[389] = 3.381333719;  CURVE_OUT_V[389] = 1.307956021e-08;
    CURVE_IN_V[390] = 3.390026094;  CURVE_OUT_V[390] = 1.069998094e-08;
    CURVE_IN_V[391] = 3.398718469;  CURVE_OUT_V[391] = 8.801320626e-09;
    CURVE_IN_V[392] = 3.407410843;  CURVE_OUT_V[392] = 7.286423548e-09;
    CURVE_IN_V[393] = 3.416103218;  CURVE_OUT_V[393] = 6.077742373e-09;
    CURVE_IN_V[394] = 3.424795592;  CURVE_OUT_V[394] = 5.113386197e-09;
    CURVE_IN_V[395] = 3.433487967;  CURVE_OUT_V[395] = 4.343964402e-09;
    CURVE_IN_V[396] = 3.442180342;  CURVE_OUT_V[396] = 3.730063936e-09;
    CURVE_IN_V[397] = 3.450872716;  CURVE_OUT_V[397] = 3.240235877e-09;
    CURVE_IN_V[398] = 3.459565091;  CURVE_OUT_V[398] = 2.849387667e-09;
    CURVE_IN_V[399] = 3.468257465;  CURVE_OUT_V[399] = 2.537499349e-09;
    CURVE_IN_V[400] = 3.47694984;  CURVE_OUT_V[400] = 2.28859876e-09;
    curve_loaded = 1'b1;
  endfunction


  // Pin capacitance of in_v, published on in_c with a pin count of 1 (see NOTE 16).
  localparam real C_PIN_IN = 2.402379876e-14;  // F, measured (see NOTE 16)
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
//         199.6 fF, is the load on net aout at instance ro_vco/xinv12 of the
//         parent netlist: explicit capacitance 200 fF (cout 200 fF). It was
//         measured in ngspice with those cards alone on the node, the node
//         driven rail to rail and back by a ramp of 209.7 ps 10%-90%, as
//         (charge in on the rise - charge in on the fall) / (2 x swing),
//         which cancels static conduction. Override per instance, e.g.
//         #(.C_LOAD_F(3.992e-13)) for twice the default; 0.0 is the block's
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
//         slew that differs from C_LOAD_F's by more than LOAD_ALLOW_S, 7.89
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
//         (1017 ps, the longest edge in the table). The DC transfer is
//         therefore the measured one, while an input ramping toward the
//         threshold keeps postponing the update and the output does not move
//         ahead of its delay.
//
// NOTE 9. Load axis. Measured at 0 fF, 99.8 fF, 199.6 fF, 399.2 fF, 798.4 fF,
//         that is 0, 0.5, 1, 2, 4 times the default: zero is the unloaded
//         deck, and 0.5x to 4x spans a factor of 8 around the default for an
//         instance whose fan-out differs from the one measured. Between
//         points delay and time constant are interpolated linearly in load:
//         predicting each interior point from its neighbours, the worst error
//         is 7.89 ps linear in load and 73 ps linear in log(load). Outside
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
// NOTE 16. Pin capacitance of in: 24.02 fF. Measured in ngspice on the block
//          alone at instance ro_vco/xinv12 of the parent netlist, its
//          supplies at their DC levels, the pin driven 2.289e-09 V to 3.3 V
//          and back by a ramp of 209.7 ps 10%-90%, as (charge in on the rise
//          - charge in on the fall) / (2 x swing), which cancels static
//          conduction (residual 0.15% of the capacitive charge). The block's
//          own output is at the load the parent puts on it (ro_vco/aout 199.6
//          fF): the Miller charge through the gate-drain capacitance depends
//          on how far the output moves during the input ramp.
//
// NOTE 17. Superposition. No receiver on aout publishes a pin capacitance, so
//          the load net carries only what a composition publishes and
//          C_LOAD_F stays the load.
