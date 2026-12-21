`timescale 1fs/1fs
// inv1: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 337.9 ps rising, 222.2 ps falling), 0.5x..2x.
// Load: C_LOAD_F, default 40.73 fF measured in the parent netlist (see NOTE 2).
// Supply, ground and body pins are declared but not read (see NOTE 3).
// Time: purely event-driven (10 PWL segments, max deviation 0.477% <= 0.5% of swing, exact T_PD at 50%) (see NOTE 1).

module inv1 #(
  parameter real C_LOAD_F = 4.073e-14  // F, output load (see NOTE 1)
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
  localparam real V_THRESHOLD = 1.75009819;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999946;     // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 4.5810483e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999732;    // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;           // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.828009856;  // V, 10%-90% of the characterized input range, 0.0..3.53501232 V

  // Edge timing by input slew (see NOTE 6)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;            // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;   // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 8.446349104e-10;  // s, longest input-event gap read as one ramp (see NOTE 7)
  localparam real T_QUIET_S       = 9.372582153e-10;  // s, settle delay for a change that does not cross (see NOTE 8)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Load axis (see NOTE 9)
  localparam int  N_LOAD    = 5;  // table entries

  // Load net (see NOTE 4)
  localparam real C_LOAD_DEFAULT_F = 4.073e-14;        // F, C_LOAD_F's default, the measured context load
  localparam real LOAD_ALLOW_S     = 1.232772325e-11;  // s, the load axis's worst interpolation error
  localparam bit  LOAD_LOG_INTERP  = 1'b0;             // the load axis is interpolated in log(load)

  // Slew x load tables, set by their initializers and never written (see NOTE 10)
  real SLEW_S [0:N_SLEW-1] = '{1.110780564e-10, 1.744459767e-10, 2.739640914e-10, 4.302553993e-10, 6.757079283e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 2.037e-14, 4.073e-14, 8.146e-14, 1.629e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.392622691e-11, 3.934218931e-11, 4.549026987e-11, 5.234434037e-11, 5.980062429e-11},
    '{6.642665701e-11, 7.86161628e-11, 9.33635663e-11, 1.104715522e-10, 1.300414663e-10},
    '{9.101781724e-11, 1.064286318e-10, 1.266737906e-10, 1.512390402e-10, 1.798134783e-10},
    '{1.406080563e-10, 1.552942551e-10, 1.794583741e-10, 2.142570983e-10, 2.568062405e-10},
    '{2.404601504e-10, 2.54418958e-10, 2.772906876e-10, 3.148084651e-10, 3.73776842e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.122660624e-11, 4.571265405e-11, 5.146427654e-11, 5.823874007e-11, 6.58395127e-11},
    '{8.946132137e-11, 9.890269622e-11, 1.101134846e-10, 1.250317596e-10, 1.437692645e-10},
    '{1.339740671e-10, 1.430591439e-10, 1.585937298e-10, 1.776814867e-10, 2.02656551e-10},
    '{2.237458474e-10, 2.31618538e-10, 2.458814384e-10, 2.711076967e-10, 3.045883928e-10},
    '{4.037171762e-10, 4.106380143e-10, 4.229363594e-10, 4.448478582e-10, 4.834543931e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.457997233e-11, 3.295601519e-11, 4.492051764e-11, 6.195096582e-11, 8.641922148e-11},
    '{4.415412446e-11, 5.359852675e-11, 6.879416228e-11, 9.129193571e-11, 1.233157328e-10},
    '{6.706037346e-11, 7.345226015e-11, 8.762555658e-11, 1.118495836e-10, 1.478602532e-10},
    '{1.183094783e-10, 1.204319766e-10, 1.290216686e-10, 1.494173799e-10, 1.876047528e-10},
    '{2.248085571e-10, 2.248088129e-10, 2.262404997e-10, 2.365818148e-10, 2.645247826e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.916854655e-11, 3.557387856e-11, 4.611791048e-11, 6.190683701e-11, 8.488914461e-11},
    '{6.927394428e-11, 7.567718713e-11, 8.793949166e-11, 1.052880822e-10, 1.332195149e-10},
    '{1.133202386e-10, 1.171946577e-10, 1.266382288e-10, 1.453024923e-10, 1.734482025e-10},
    '{2.063425962e-10, 2.064049948e-10, 2.110804032e-10, 2.242751528e-10, 2.516477395e-10},
    '{3.928159349e-10, 3.928161385e-10, 3.928166112e-10, 3.968275378e-10, 4.141323381e-10}};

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
  localparam real DOMAIN_HI  = 3.53501232;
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
    CURVE_IN_V[  1] = 0.0088375308;  CURVE_OUT_V[  1] = 3.29999933;
    CURVE_IN_V[  2] = 0.0176750616;  CURVE_OUT_V[  2] = 3.299999161;
    CURVE_IN_V[  3] = 0.0265125924;  CURVE_OUT_V[  3] = 3.299998952;
    CURVE_IN_V[  4] = 0.0353501232;  CURVE_OUT_V[  4] = 3.299998703;
    CURVE_IN_V[  5] = 0.044187654;  CURVE_OUT_V[  5] = 3.299998384;
    CURVE_IN_V[  6] = 0.0530251848;  CURVE_OUT_V[  6] = 3.299997986;
    CURVE_IN_V[  7] = 0.0618627156;  CURVE_OUT_V[  7] = 3.299997499;
    CURVE_IN_V[  8] = 0.0707002464;  CURVE_OUT_V[  8] = 3.299996892;
    CURVE_IN_V[  9] = 0.0795377772;  CURVE_OUT_V[  9] = 3.299996127;
    CURVE_IN_V[ 10] = 0.088375308;  CURVE_OUT_V[ 10] = 3.299995194;
    CURVE_IN_V[ 11] = 0.0972128388;  CURVE_OUT_V[ 11] = 3.299994032;
    CURVE_IN_V[ 12] = 0.1060503696;  CURVE_OUT_V[ 12] = 3.299992593;
    CURVE_IN_V[ 13] = 0.1148879004;  CURVE_OUT_V[ 13] = 3.299990818;
    CURVE_IN_V[ 14] = 0.1237254312;  CURVE_OUT_V[ 14] = 3.299988627;
    CURVE_IN_V[ 15] = 0.132562962;  CURVE_OUT_V[ 15] = 3.299985922;
    CURVE_IN_V[ 16] = 0.1414004928;  CURVE_OUT_V[ 16] = 3.299982594;
    CURVE_IN_V[ 17] = 0.1502380236;  CURVE_OUT_V[ 17] = 3.299978486;
    CURVE_IN_V[ 18] = 0.1590755544;  CURVE_OUT_V[ 18] = 3.299973449;
    CURVE_IN_V[ 19] = 0.1679130852;  CURVE_OUT_V[ 19] = 3.299967257;
    CURVE_IN_V[ 20] = 0.176750616;  CURVE_OUT_V[ 20] = 3.299959683;
    CURVE_IN_V[ 21] = 0.1855881468;  CURVE_OUT_V[ 21] = 3.299950412;
    CURVE_IN_V[ 22] = 0.1944256776;  CURVE_OUT_V[ 22] = 3.29993909;
    CURVE_IN_V[ 23] = 0.2032632084;  CURVE_OUT_V[ 23] = 3.299925284;
    CURVE_IN_V[ 24] = 0.2121007392;  CURVE_OUT_V[ 24] = 3.2999085;
    CURVE_IN_V[ 25] = 0.22093827;  CURVE_OUT_V[ 25] = 3.299888102;
    CURVE_IN_V[ 26] = 0.2297758008;  CURVE_OUT_V[ 26] = 3.299863388;
    CURVE_IN_V[ 27] = 0.2386133316;  CURVE_OUT_V[ 27] = 3.299833496;
    CURVE_IN_V[ 28] = 0.2474508624;  CURVE_OUT_V[ 28] = 3.299797412;
    CURVE_IN_V[ 29] = 0.2562883932;  CURVE_OUT_V[ 29] = 3.299753947;
    CURVE_IN_V[ 30] = 0.265125924;  CURVE_OUT_V[ 30] = 3.299701707;
    CURVE_IN_V[ 31] = 0.2739634548;  CURVE_OUT_V[ 31] = 3.299639077;
    CURVE_IN_V[ 32] = 0.2828009856;  CURVE_OUT_V[ 32] = 3.299564166;
    CURVE_IN_V[ 33] = 0.2916385164;  CURVE_OUT_V[ 33] = 3.299474826;
    CURVE_IN_V[ 34] = 0.3004760472;  CURVE_OUT_V[ 34] = 3.299368566;
    CURVE_IN_V[ 35] = 0.309313578;  CURVE_OUT_V[ 35] = 3.299242599;
    CURVE_IN_V[ 36] = 0.3181511088;  CURVE_OUT_V[ 36] = 3.299093808;
    CURVE_IN_V[ 37] = 0.3269886396;  CURVE_OUT_V[ 37] = 3.298918719;
    CURVE_IN_V[ 38] = 0.3358261704;  CURVE_OUT_V[ 38] = 3.298713595;
    CURVE_IN_V[ 39] = 0.3446637012;  CURVE_OUT_V[ 39] = 3.298474401;
    CURVE_IN_V[ 40] = 0.353501232;  CURVE_OUT_V[ 40] = 3.298196909;
    CURVE_IN_V[ 41] = 0.3623387628;  CURVE_OUT_V[ 41] = 3.297876753;
    CURVE_IN_V[ 42] = 0.3711762936;  CURVE_OUT_V[ 42] = 3.297509557;
    CURVE_IN_V[ 43] = 0.3800138244;  CURVE_OUT_V[ 43] = 3.297090988;
    CURVE_IN_V[ 44] = 0.3888513552;  CURVE_OUT_V[ 44] = 3.296616933;
    CURVE_IN_V[ 45] = 0.397688886;  CURVE_OUT_V[ 45] = 3.296083586;
    CURVE_IN_V[ 46] = 0.4065264168;  CURVE_OUT_V[ 46] = 3.295487539;
    CURVE_IN_V[ 47] = 0.4153639476;  CURVE_OUT_V[ 47] = 3.294825913;
    CURVE_IN_V[ 48] = 0.4242014784;  CURVE_OUT_V[ 48] = 3.294096417;
    CURVE_IN_V[ 49] = 0.4330390092;  CURVE_OUT_V[ 49] = 3.293297389;
    CURVE_IN_V[ 50] = 0.44187654;  CURVE_OUT_V[ 50] = 3.292427836;
    CURVE_IN_V[ 51] = 0.4507140708;  CURVE_OUT_V[ 51] = 3.291487404;
    CURVE_IN_V[ 52] = 0.4595516016;  CURVE_OUT_V[ 52] = 3.290476354;
    CURVE_IN_V[ 53] = 0.4683891324;  CURVE_OUT_V[ 53] = 3.289395527;
    CURVE_IN_V[ 54] = 0.4772266632;  CURVE_OUT_V[ 54] = 3.288246243;
    CURVE_IN_V[ 55] = 0.486064194;  CURVE_OUT_V[ 55] = 3.28703026;
    CURVE_IN_V[ 56] = 0.4949017248;  CURVE_OUT_V[ 56] = 3.285749661;
    CURVE_IN_V[ 57] = 0.5037392556;  CURVE_OUT_V[ 57] = 3.284406759;
    CURVE_IN_V[ 58] = 0.5125767864;  CURVE_OUT_V[ 58] = 3.283004059;
    CURVE_IN_V[ 59] = 0.5214143172;  CURVE_OUT_V[ 59] = 3.281544142;
    CURVE_IN_V[ 60] = 0.530251848;  CURVE_OUT_V[ 60] = 3.280029609;
    CURVE_IN_V[ 61] = 0.5390893788;  CURVE_OUT_V[ 61] = 3.278463024;
    CURVE_IN_V[ 62] = 0.5479269096;  CURVE_OUT_V[ 62] = 3.276846898;
    CURVE_IN_V[ 63] = 0.5567644404;  CURVE_OUT_V[ 63] = 3.275183598;
    CURVE_IN_V[ 64] = 0.5656019712;  CURVE_OUT_V[ 64] = 3.273475356;
    CURVE_IN_V[ 65] = 0.574439502;  CURVE_OUT_V[ 65] = 3.271724244;
    CURVE_IN_V[ 66] = 0.5832770328;  CURVE_OUT_V[ 66] = 3.269932163;
    CURVE_IN_V[ 67] = 0.5921145636;  CURVE_OUT_V[ 67] = 3.268100824;
    CURVE_IN_V[ 68] = 0.6009520944;  CURVE_OUT_V[ 68] = 3.266231762;
    CURVE_IN_V[ 69] = 0.6097896252;  CURVE_OUT_V[ 69] = 3.264326354;
    CURVE_IN_V[ 70] = 0.618627156;  CURVE_OUT_V[ 70] = 3.262385792;
    CURVE_IN_V[ 71] = 0.6274646868;  CURVE_OUT_V[ 71] = 3.260411108;
    CURVE_IN_V[ 72] = 0.6363022176;  CURVE_OUT_V[ 72] = 3.258403178;
    CURVE_IN_V[ 73] = 0.6451397484;  CURVE_OUT_V[ 73] = 3.25636276;
    CURVE_IN_V[ 74] = 0.6539772792;  CURVE_OUT_V[ 74] = 3.254290466;
    CURVE_IN_V[ 75] = 0.66281481;  CURVE_OUT_V[ 75] = 3.252186791;
    CURVE_IN_V[ 76] = 0.6716523408;  CURVE_OUT_V[ 76] = 3.250052123;
    CURVE_IN_V[ 77] = 0.6804898716;  CURVE_OUT_V[ 77] = 3.247886757;
    CURVE_IN_V[ 78] = 0.6893274024;  CURVE_OUT_V[ 78] = 3.245690898;
    CURVE_IN_V[ 79] = 0.6981649332;  CURVE_OUT_V[ 79] = 3.243464678;
    CURVE_IN_V[ 80] = 0.707002464;  CURVE_OUT_V[ 80] = 3.241208144;
    CURVE_IN_V[ 81] = 0.7158399948;  CURVE_OUT_V[ 81] = 3.238921287;
    CURVE_IN_V[ 82] = 0.7246775256;  CURVE_OUT_V[ 82] = 3.236604054;
    CURVE_IN_V[ 83] = 0.7335150564;  CURVE_OUT_V[ 83] = 3.234256315;
    CURVE_IN_V[ 84] = 0.7423525872;  CURVE_OUT_V[ 84] = 3.231877922;
    CURVE_IN_V[ 85] = 0.751190118;  CURVE_OUT_V[ 85] = 3.229468669;
    CURVE_IN_V[ 86] = 0.7600276488;  CURVE_OUT_V[ 86] = 3.227028307;
    CURVE_IN_V[ 87] = 0.7688651796;  CURVE_OUT_V[ 87] = 3.224556579;
    CURVE_IN_V[ 88] = 0.7777027104;  CURVE_OUT_V[ 88] = 3.222053163;
    CURVE_IN_V[ 89] = 0.7865402412;  CURVE_OUT_V[ 89] = 3.219517738;
    CURVE_IN_V[ 90] = 0.795377772;  CURVE_OUT_V[ 90] = 3.216949932;
    CURVE_IN_V[ 91] = 0.8042153028;  CURVE_OUT_V[ 91] = 3.214349373;
    CURVE_IN_V[ 92] = 0.8130528336;  CURVE_OUT_V[ 92] = 3.211715641;
    CURVE_IN_V[ 93] = 0.8218903644;  CURVE_OUT_V[ 93] = 3.209048298;
    CURVE_IN_V[ 94] = 0.8307278952;  CURVE_OUT_V[ 94] = 3.2063469;
    CURVE_IN_V[ 95] = 0.839565426;  CURVE_OUT_V[ 95] = 3.203610962;
    CURVE_IN_V[ 96] = 0.8484029568;  CURVE_OUT_V[ 96] = 3.200839997;
    CURVE_IN_V[ 97] = 0.8572404876;  CURVE_OUT_V[ 97] = 3.198033471;
    CURVE_IN_V[ 98] = 0.8660780184;  CURVE_OUT_V[ 98] = 3.195190847;
    CURVE_IN_V[ 99] = 0.8749155492;  CURVE_OUT_V[ 99] = 3.192311566;
    CURVE_IN_V[100] = 0.88375308;  CURVE_OUT_V[100] = 3.189395033;
    CURVE_IN_V[101] = 0.8925906108;  CURVE_OUT_V[101] = 3.186440648;
    CURVE_IN_V[102] = 0.9014281416;  CURVE_OUT_V[102] = 3.183447774;
    CURVE_IN_V[103] = 0.9102656724;  CURVE_OUT_V[103] = 3.180415753;
    CURVE_IN_V[104] = 0.9191032032;  CURVE_OUT_V[104] = 3.177343909;
    CURVE_IN_V[105] = 0.927940734;  CURVE_OUT_V[105] = 3.174231528;
    CURVE_IN_V[106] = 0.9367782648;  CURVE_OUT_V[106] = 3.171077878;
    CURVE_IN_V[107] = 0.9456157956;  CURVE_OUT_V[107] = 3.167882194;
    CURVE_IN_V[108] = 0.9544533264;  CURVE_OUT_V[108] = 3.164643689;
    CURVE_IN_V[109] = 0.9632908572;  CURVE_OUT_V[109] = 3.161361532;
    CURVE_IN_V[110] = 0.972128388;  CURVE_OUT_V[110] = 3.158034872;
    CURVE_IN_V[111] = 0.9809659188;  CURVE_OUT_V[111] = 3.154662819;
    CURVE_IN_V[112] = 0.9898034496;  CURVE_OUT_V[112] = 3.151244442;
    CURVE_IN_V[113] = 0.9986409804;  CURVE_OUT_V[113] = 3.147778789;
    CURVE_IN_V[114] = 1.007478511;  CURVE_OUT_V[114] = 3.144264852;
    CURVE_IN_V[115] = 1.016316042;  CURVE_OUT_V[115] = 3.140701592;
    CURVE_IN_V[116] = 1.025153573;  CURVE_OUT_V[116] = 3.137087929;
    CURVE_IN_V[117] = 1.033991104;  CURVE_OUT_V[117] = 3.133422723;
    CURVE_IN_V[118] = 1.042828634;  CURVE_OUT_V[118] = 3.129704807;
    CURVE_IN_V[119] = 1.051666165;  CURVE_OUT_V[119] = 3.125932951;
    CURVE_IN_V[120] = 1.060503696;  CURVE_OUT_V[120] = 3.122105872;
    CURVE_IN_V[121] = 1.069341227;  CURVE_OUT_V[121] = 3.11822224;
    CURVE_IN_V[122] = 1.078178758;  CURVE_OUT_V[122] = 3.114280654;
    CURVE_IN_V[123] = 1.087016288;  CURVE_OUT_V[123] = 3.11027967;
    CURVE_IN_V[124] = 1.095853819;  CURVE_OUT_V[124] = 3.106217764;
    CURVE_IN_V[125] = 1.10469135;  CURVE_OUT_V[125] = 3.102093343;
    CURVE_IN_V[126] = 1.113528881;  CURVE_OUT_V[126] = 3.09790475;
    CURVE_IN_V[127] = 1.122366412;  CURVE_OUT_V[127] = 3.093650248;
    CURVE_IN_V[128] = 1.131203942;  CURVE_OUT_V[128] = 3.089328008;
    CURVE_IN_V[129] = 1.140041473;  CURVE_OUT_V[129] = 3.084936133;
    CURVE_IN_V[130] = 1.148879004;  CURVE_OUT_V[130] = 3.080472628;
    CURVE_IN_V[131] = 1.157716535;  CURVE_OUT_V[131] = 3.075935398;
    CURVE_IN_V[132] = 1.166554066;  CURVE_OUT_V[132] = 3.071322237;
    CURVE_IN_V[133] = 1.175391596;  CURVE_OUT_V[133] = 3.066630842;
    CURVE_IN_V[134] = 1.184229127;  CURVE_OUT_V[134] = 3.061858789;
    CURVE_IN_V[135] = 1.193066658;  CURVE_OUT_V[135] = 3.057003519;
    CURVE_IN_V[136] = 1.201904189;  CURVE_OUT_V[136] = 3.052062354;
    CURVE_IN_V[137] = 1.21074172;  CURVE_OUT_V[137] = 3.047032461;
    CURVE_IN_V[138] = 1.21957925;  CURVE_OUT_V[138] = 3.041910855;
    CURVE_IN_V[139] = 1.228416781;  CURVE_OUT_V[139] = 3.036694401;
    CURVE_IN_V[140] = 1.237254312;  CURVE_OUT_V[140] = 3.031379769;
    CURVE_IN_V[141] = 1.246091843;  CURVE_OUT_V[141] = 3.025963452;
    CURVE_IN_V[142] = 1.254929374;  CURVE_OUT_V[142] = 3.020441725;
    CURVE_IN_V[143] = 1.263766904;  CURVE_OUT_V[143] = 3.014810656;
    CURVE_IN_V[144] = 1.272604435;  CURVE_OUT_V[144] = 3.009066071;
    CURVE_IN_V[145] = 1.281441966;  CURVE_OUT_V[145] = 3.003203531;
    CURVE_IN_V[146] = 1.290279497;  CURVE_OUT_V[146] = 2.997218322;
    CURVE_IN_V[147] = 1.299117028;  CURVE_OUT_V[147] = 2.991105429;
    CURVE_IN_V[148] = 1.307954558;  CURVE_OUT_V[148] = 2.984859505;
    CURVE_IN_V[149] = 1.316792089;  CURVE_OUT_V[149] = 2.978474837;
    CURVE_IN_V[150] = 1.32562962;  CURVE_OUT_V[150] = 2.97194532;
    CURVE_IN_V[151] = 1.334467151;  CURVE_OUT_V[151] = 2.965264421;
    CURVE_IN_V[152] = 1.343304682;  CURVE_OUT_V[152] = 2.95842513;
    CURVE_IN_V[153] = 1.352142212;  CURVE_OUT_V[153] = 2.951419912;
    CURVE_IN_V[154] = 1.360979743;  CURVE_OUT_V[154] = 2.944240657;
    CURVE_IN_V[155] = 1.369817274;  CURVE_OUT_V[155] = 2.936878611;
    CURVE_IN_V[156] = 1.378654805;  CURVE_OUT_V[156] = 2.929324322;
    CURVE_IN_V[157] = 1.387492336;  CURVE_OUT_V[157] = 2.921567537;
    CURVE_IN_V[158] = 1.396329866;  CURVE_OUT_V[158] = 2.913597127;
    CURVE_IN_V[159] = 1.405167397;  CURVE_OUT_V[159] = 2.905400967;
    CURVE_IN_V[160] = 1.414004928;  CURVE_OUT_V[160] = 2.896965822;
    CURVE_IN_V[161] = 1.422842459;  CURVE_OUT_V[161] = 2.888277193;
    CURVE_IN_V[162] = 1.43167999;  CURVE_OUT_V[162] = 2.879319164;
    CURVE_IN_V[163] = 1.44051752;  CURVE_OUT_V[163] = 2.870074174;
    CURVE_IN_V[164] = 1.449355051;  CURVE_OUT_V[164] = 2.860522801;
    CURVE_IN_V[165] = 1.458192582;  CURVE_OUT_V[165] = 2.850643463;
    CURVE_IN_V[166] = 1.467030113;  CURVE_OUT_V[166] = 2.840412091;
    CURVE_IN_V[167] = 1.475867644;  CURVE_OUT_V[167] = 2.82980171;
    CURVE_IN_V[168] = 1.484705174;  CURVE_OUT_V[168] = 2.818781921;
    CURVE_IN_V[169] = 1.493542705;  CURVE_OUT_V[169] = 2.807318291;
    CURVE_IN_V[170] = 1.502380236;  CURVE_OUT_V[170] = 2.795371584;
    CURVE_IN_V[171] = 1.511217767;  CURVE_OUT_V[171] = 2.782896763;
    CURVE_IN_V[172] = 1.520055298;  CURVE_OUT_V[172] = 2.769841768;
    CURVE_IN_V[173] = 1.528892828;  CURVE_OUT_V[173] = 2.756145928;
    CURVE_IN_V[174] = 1.537730359;  CURVE_OUT_V[174] = 2.741737856;
    CURVE_IN_V[175] = 1.54656789;  CURVE_OUT_V[175] = 2.726532714;
    CURVE_IN_V[176] = 1.555405421;  CURVE_OUT_V[176] = 2.710428509;
    CURVE_IN_V[177] = 1.564242952;  CURVE_OUT_V[177] = 2.693301019;
    CURVE_IN_V[178] = 1.573080482;  CURVE_OUT_V[178] = 2.674996778;
    CURVE_IN_V[179] = 1.581918013;  CURVE_OUT_V[179] = 2.65532316;
    CURVE_IN_V[180] = 1.590755544;  CURVE_OUT_V[180] = 2.63403422;
    CURVE_IN_V[181] = 1.599593075;  CURVE_OUT_V[181] = 2.61081047;
    CURVE_IN_V[182] = 1.608430606;  CURVE_OUT_V[182] = 2.585230812;
    CURVE_IN_V[183] = 1.617268136;  CURVE_OUT_V[183] = 2.556737431;
    CURVE_IN_V[184] = 1.626105667;  CURVE_OUT_V[184] = 2.52460666;
    CURVE_IN_V[185] = 1.634943198;  CURVE_OUT_V[185] = 2.487975137;
    CURVE_IN_V[186] = 1.643780729;  CURVE_OUT_V[186] = 2.44602222;
    CURVE_IN_V[187] = 1.65261826;  CURVE_OUT_V[187] = 2.398334292;
    CURVE_IN_V[188] = 1.66145579;  CURVE_OUT_V[188] = 2.345151662;
    CURVE_IN_V[189] = 1.670293321;  CURVE_OUT_V[189] = 2.287176727;
    CURVE_IN_V[190] = 1.679130852;  CURVE_OUT_V[190] = 2.225187905;
    CURVE_IN_V[191] = 1.687968383;  CURVE_OUT_V[191] = 2.159854365;
    CURVE_IN_V[192] = 1.696805914;  CURVE_OUT_V[192] = 2.091744139;
    CURVE_IN_V[193] = 1.705643444;  CURVE_OUT_V[193] = 2.021370861;
    CURVE_IN_V[194] = 1.714480975;  CURVE_OUT_V[194] = 1.949222567;
    CURVE_IN_V[195] = 1.723318506;  CURVE_OUT_V[195] = 1.875773974;
    CURVE_IN_V[196] = 1.732156037;  CURVE_OUT_V[196] = 1.801490908;
    CURVE_IN_V[197] = 1.740993568;  CURVE_OUT_V[197] = 1.726831941;
    CURVE_IN_V[198] = 1.749831098;  CURVE_OUT_V[198] = 1.652249337;
    CURVE_IN_V[199] = 1.758668629;  CURVE_OUT_V[199] = 1.578189628;
    CURVE_IN_V[200] = 1.76750616;  CURVE_OUT_V[200] = 1.505093495;
    CURVE_IN_V[201] = 1.776343691;  CURVE_OUT_V[201] = 1.433394267;
    CURVE_IN_V[202] = 1.785181222;  CURVE_OUT_V[202] = 1.363514364;
    CURVE_IN_V[203] = 1.794018752;  CURVE_OUT_V[203] = 1.295859129;
    CURVE_IN_V[204] = 1.802856283;  CURVE_OUT_V[204] = 1.230807745;
    CURVE_IN_V[205] = 1.811693814;  CURVE_OUT_V[205] = 1.168701656;
    CURVE_IN_V[206] = 1.820531345;  CURVE_OUT_V[206] = 1.109831464;
    CURVE_IN_V[207] = 1.829368876;  CURVE_OUT_V[207] = 1.054424124;
    CURVE_IN_V[208] = 1.838206406;  CURVE_OUT_V[208] = 1.002633;
    CURVE_IN_V[209] = 1.847043937;  CURVE_OUT_V[209] = 0.95453323;
    CURVE_IN_V[210] = 1.855881468;  CURVE_OUT_V[210] = 0.9101235277;
    CURVE_IN_V[211] = 1.864718999;  CURVE_OUT_V[211] = 0.8693315494;
    CURVE_IN_V[212] = 1.87355653;  CURVE_OUT_V[212] = 0.832015073;
    CURVE_IN_V[213] = 1.88239406;  CURVE_OUT_V[213] = 0.7979554877;
    CURVE_IN_V[214] = 1.891231591;  CURVE_OUT_V[214] = 0.7668575545;
    CURVE_IN_V[215] = 1.900069122;  CURVE_OUT_V[215] = 0.7383745638;
    CURVE_IN_V[216] = 1.908906653;  CURVE_OUT_V[216] = 0.7121528175;
    CURVE_IN_V[217] = 1.917744184;  CURVE_OUT_V[217] = 0.6878693557;
    CURVE_IN_V[218] = 1.926581714;  CURVE_OUT_V[218] = 0.6652487932;
    CURVE_IN_V[219] = 1.935419245;  CURVE_OUT_V[219] = 0.6440638429;
    CURVE_IN_V[220] = 1.944256776;  CURVE_OUT_V[220] = 0.6241287742;
    CURVE_IN_V[221] = 1.953094307;  CURVE_OUT_V[221] = 0.6052915326;
    CURVE_IN_V[222] = 1.961931838;  CURVE_OUT_V[222] = 0.5874267344;
    CURVE_IN_V[223] = 1.970769368;  CURVE_OUT_V[223] = 0.5704300352;
    CURVE_IN_V[224] = 1.979606899;  CURVE_OUT_V[224] = 0.554213763;
    CURVE_IN_V[225] = 1.98844443;  CURVE_OUT_V[225] = 0.5387035642;
    CURVE_IN_V[226] = 1.997281961;  CURVE_OUT_V[226] = 0.5238358285;
    CURVE_IN_V[227] = 2.006119492;  CURVE_OUT_V[227] = 0.5095556955;
    CURVE_IN_V[228] = 2.014957022;  CURVE_OUT_V[228] = 0.4958155005;
    CURVE_IN_V[229] = 2.023794553;  CURVE_OUT_V[229] = 0.4825735518;
    CURVE_IN_V[230] = 2.032632084;  CURVE_OUT_V[230] = 0.4697931534;
    CURVE_IN_V[231] = 2.041469615;  CURVE_OUT_V[231] = 0.4574418247;
    CURVE_IN_V[232] = 2.050307146;  CURVE_OUT_V[232] = 0.4454906669;
    CURVE_IN_V[233] = 2.059144676;  CURVE_OUT_V[233] = 0.4339138468;
    CURVE_IN_V[234] = 2.067982207;  CURVE_OUT_V[234] = 0.4226881682;
    CURVE_IN_V[235] = 2.076819738;  CURVE_OUT_V[235] = 0.4117927201;
    CURVE_IN_V[236] = 2.085657269;  CURVE_OUT_V[236] = 0.4012085806;
    CURVE_IN_V[237] = 2.0944948;  CURVE_OUT_V[237] = 0.3909185696;
    CURVE_IN_V[238] = 2.10333233;  CURVE_OUT_V[238] = 0.3809070382;
    CURVE_IN_V[239] = 2.112169861;  CURVE_OUT_V[239] = 0.3711596888;
    CURVE_IN_V[240] = 2.121007392;  CURVE_OUT_V[240] = 0.3616634224;
    CURVE_IN_V[241] = 2.129844923;  CURVE_OUT_V[241] = 0.3524062084;
    CURVE_IN_V[242] = 2.138682454;  CURVE_OUT_V[242] = 0.3433769701;
    CURVE_IN_V[243] = 2.147519984;  CURVE_OUT_V[243] = 0.3345654859;
    CURVE_IN_V[244] = 2.156357515;  CURVE_OUT_V[244] = 0.3259623035;
    CURVE_IN_V[245] = 2.165195046;  CURVE_OUT_V[245] = 0.3175586654;
    CURVE_IN_V[246] = 2.174032577;  CURVE_OUT_V[246] = 0.3093464416;
    CURVE_IN_V[247] = 2.182870108;  CURVE_OUT_V[247] = 0.3013180715;
    CURVE_IN_V[248] = 2.191707638;  CURVE_OUT_V[248] = 0.293466514;
    CURVE_IN_V[249] = 2.200545169;  CURVE_OUT_V[249] = 0.2857851997;
    CURVE_IN_V[250] = 2.2093827;  CURVE_OUT_V[250] = 0.278267993;
    CURVE_IN_V[251] = 2.218220231;  CURVE_OUT_V[251] = 0.2709091528;
    CURVE_IN_V[252] = 2.227057762;  CURVE_OUT_V[252] = 0.2637033029;
    CURVE_IN_V[253] = 2.235895292;  CURVE_OUT_V[253] = 0.2566454012;
    CURVE_IN_V[254] = 2.244732823;  CURVE_OUT_V[254] = 0.249730714;
    CURVE_IN_V[255] = 2.253570354;  CURVE_OUT_V[255] = 0.2429547943;
    CURVE_IN_V[256] = 2.262407885;  CURVE_OUT_V[256] = 0.236313458;
    CURVE_IN_V[257] = 2.271245416;  CURVE_OUT_V[257] = 0.229802769;
    CURVE_IN_V[258] = 2.280082946;  CURVE_OUT_V[258] = 0.2234190189;
    CURVE_IN_V[259] = 2.288920477;  CURVE_OUT_V[259] = 0.2171587143;
    CURVE_IN_V[260] = 2.297758008;  CURVE_OUT_V[260] = 0.2110185644;
    CURVE_IN_V[261] = 2.306595539;  CURVE_OUT_V[261] = 0.204995471;
    CURVE_IN_V[262] = 2.31543307;  CURVE_OUT_V[262] = 0.1990865219;
    CURVE_IN_V[263] = 2.3242706;  CURVE_OUT_V[263] = 0.1932889904;
    CURVE_IN_V[264] = 2.333108131;  CURVE_OUT_V[264] = 0.1876003391;
    CURVE_IN_V[265] = 2.341945662;  CURVE_OUT_V[265] = 0.1820182422;
    CURVE_IN_V[266] = 2.350783193;  CURVE_OUT_V[266] = 0.1765406363;
    CURVE_IN_V[267] = 2.359620724;  CURVE_OUT_V[267] = 0.1711658154;
    CURVE_IN_V[268] = 2.368458254;  CURVE_OUT_V[268] = 0.1658925945;
    CURVE_IN_V[269] = 2.377295785;  CURVE_OUT_V[269] = 0.1607204474;
    CURVE_IN_V[270] = 2.386133316;  CURVE_OUT_V[270] = 0.1556491629;
    CURVE_IN_V[271] = 2.394970847;  CURVE_OUT_V[271] = 0.1506776374;
    CURVE_IN_V[272] = 2.403808378;  CURVE_OUT_V[272] = 0.1458029304;
    CURVE_IN_V[273] = 2.412645908;  CURVE_OUT_V[273] = 0.1410211446;
    CURVE_IN_V[274] = 2.421483439;  CURVE_OUT_V[274] = 0.136328844;
    CURVE_IN_V[275] = 2.43032097;  CURVE_OUT_V[275] = 0.1317234186;
    CURVE_IN_V[276] = 2.439158501;  CURVE_OUT_V[276] = 0.1272028542;
    CURVE_IN_V[277] = 2.447996032;  CURVE_OUT_V[277] = 0.1227655021;
    CURVE_IN_V[278] = 2.456833562;  CURVE_OUT_V[278] = 0.118409943;
    CURVE_IN_V[279] = 2.465671093;  CURVE_OUT_V[279] = 0.1141349163;
    CURVE_IN_V[280] = 2.474508624;  CURVE_OUT_V[280] = 0.1099392795;
    CURVE_IN_V[281] = 2.483346155;  CURVE_OUT_V[281] = 0.1058219931;
    CURVE_IN_V[282] = 2.492183686;  CURVE_OUT_V[282] = 0.1017821069;
    CURVE_IN_V[283] = 2.501021216;  CURVE_OUT_V[283] = 0.09781875569;
    CURVE_IN_V[284] = 2.509858747;  CURVE_OUT_V[284] = 0.09393115578;
    CURVE_IN_V[285] = 2.518696278;  CURVE_OUT_V[285] = 0.09011860496;
    CURVE_IN_V[286] = 2.527533809;  CURVE_OUT_V[286] = 0.08638048332;
    CURVE_IN_V[287] = 2.53637134;  CURVE_OUT_V[287] = 0.08271625499;
    CURVE_IN_V[288] = 2.54520887;  CURVE_OUT_V[288] = 0.07912547106;
    CURVE_IN_V[289] = 2.554046401;  CURVE_OUT_V[289] = 0.07560777311;
    CURVE_IN_V[290] = 2.562883932;  CURVE_OUT_V[290] = 0.07216289761;
    CURVE_IN_V[291] = 2.571721463;  CURVE_OUT_V[291] = 0.06879068097;
    CURVE_IN_V[292] = 2.580558994;  CURVE_OUT_V[292] = 0.0654910649;
    CURVE_IN_V[293] = 2.589396524;  CURVE_OUT_V[293] = 0.0622641023;
    CURVE_IN_V[294] = 2.598234055;  CURVE_OUT_V[294] = 0.05910996386;
    CURVE_IN_V[295] = 2.607071586;  CURVE_OUT_V[295] = 0.05602894427;
    CURVE_IN_V[296] = 2.615909117;  CURVE_OUT_V[296] = 0.05302146864;
    CURVE_IN_V[297] = 2.624746648;  CURVE_OUT_V[297] = 0.05008809867;
    CURVE_IN_V[298] = 2.633584178;  CURVE_OUT_V[298] = 0.04722953829;
    CURVE_IN_V[299] = 2.642421709;  CURVE_OUT_V[299] = 0.04444663802;
    CURVE_IN_V[300] = 2.65125924;  CURVE_OUT_V[300] = 0.04174039767;
    CURVE_IN_V[301] = 2.660096771;  CURVE_OUT_V[301] = 0.0391119676;
    CURVE_IN_V[302] = 2.668934302;  CURVE_OUT_V[302] = 0.0365626465;
    CURVE_IN_V[303] = 2.677771832;  CURVE_OUT_V[303] = 0.03409387607;
    CURVE_IN_V[304] = 2.686609363;  CURVE_OUT_V[304] = 0.03170723101;
    CURVE_IN_V[305] = 2.695446894;  CURVE_OUT_V[305] = 0.0294044044;
    CURVE_IN_V[306] = 2.704284425;  CURVE_OUT_V[306] = 0.02718718599;
    CURVE_IN_V[307] = 2.713121956;  CURVE_OUT_V[307] = 0.02505743427;
    CURVE_IN_V[308] = 2.721959486;  CURVE_OUT_V[308] = 0.02301704042;
    CURVE_IN_V[309] = 2.730797017;  CURVE_OUT_V[309] = 0.02106788391;
    CURVE_IN_V[310] = 2.739634548;  CURVE_OUT_V[310] = 0.01921177939;
    CURVE_IN_V[311] = 2.748472079;  CURVE_OUT_V[311] = 0.01745041539;
    CURVE_IN_V[312] = 2.75730961;  CURVE_OUT_V[312] = 0.01578528512;
    CURVE_IN_V[313] = 2.76614714;  CURVE_OUT_V[313] = 0.01421761094;
    CURVE_IN_V[314] = 2.774984671;  CURVE_OUT_V[314] = 0.01274826466;
    CURVE_IN_V[315] = 2.783822202;  CURVE_OUT_V[315] = 0.011377687;
    CURVE_IN_V[316] = 2.792659733;  CURVE_OUT_V[316] = 0.01010580964;
    CURVE_IN_V[317] = 2.801497264;  CURVE_OUT_V[317] = 0.00893198477;
    CURVE_IN_V[318] = 2.810334794;  CURVE_OUT_V[318] = 0.007854926409;
    CURVE_IN_V[319] = 2.819172325;  CURVE_OUT_V[319] = 0.006872669848;
    CURVE_IN_V[320] = 2.828009856;  CURVE_OUT_V[320] = 0.005982552496;
    CURVE_IN_V[321] = 2.836847387;  CURVE_OUT_V[321] = 0.005181220718;
    CURVE_IN_V[322] = 2.845684918;  CURVE_OUT_V[322] = 0.004464664698;
    CURVE_IN_V[323] = 2.854522448;  CURVE_OUT_V[323] = 0.003828281583;
    CURVE_IN_V[324] = 2.863359979;  CURVE_OUT_V[324] = 0.003266965109;
    CURVE_IN_V[325] = 2.87219751;  CURVE_OUT_V[325] = 0.002775217396;
    CURVE_IN_V[326] = 2.881035041;  CURVE_OUT_V[326] = 0.002347276721;
    CURVE_IN_V[327] = 2.889872572;  CURVE_OUT_V[327] = 0.001977253364;
    CURVE_IN_V[328] = 2.898710102;  CURVE_OUT_V[328] = 0.001659265115;
    CURVE_IN_V[329] = 2.907547633;  CURVE_OUT_V[329] = 0.001387564049;
    CURVE_IN_V[330] = 2.916385164;  CURVE_OUT_V[330] = 0.001156647235;
    CURVE_IN_V[331] = 2.925222695;  CURVE_OUT_V[331] = 0.0009613462484;
    CURVE_IN_V[332] = 2.934060226;  CURVE_OUT_V[332] = 0.0007968922413;
    CURVE_IN_V[333] = 2.942897756;  CURVE_OUT_V[333] = 0.0006589560953;
    CURVE_IN_V[334] = 2.951735287;  CURVE_OUT_V[334] = 0.0005436652875;
    CURVE_IN_V[335] = 2.960572818;  CURVE_OUT_V[335] = 0.0004476007272;
    CURVE_IN_V[336] = 2.969410349;  CURVE_OUT_V[336] = 0.0003677778772;
    CURVE_IN_V[337] = 2.97824788;  CURVE_OUT_V[337] = 0.000301616762;
    CURVE_IN_V[338] = 2.98708541;  CURVE_OUT_V[338] = 0.0002469052277;
    CURVE_IN_V[339] = 2.995922941;  CURVE_OUT_V[339] = 0.0002017591538;
    CURVE_IN_V[340] = 3.004760472;  CURVE_OUT_V[340] = 0.0001645824864;
    CURVE_IN_V[341] = 3.013598003;  CURVE_OUT_V[341] = 0.0001340290901;
    CURVE_IN_V[342] = 3.022435534;  CURVE_OUT_V[342] = 0.0001089676388;
    CURVE_IN_V[343] = 3.031273064;  CURVE_OUT_V[343] = 8.845014548e-05;
    CURVE_IN_V[344] = 3.040110595;  CURVE_OUT_V[344] = 7.168429127e-05;
    CURVE_IN_V[345] = 3.048948126;  CURVE_OUT_V[345] = 5.800941121e-05;
    CURVE_IN_V[346] = 3.057785657;  CURVE_OUT_V[346] = 4.687585409e-05;
    CURVE_IN_V[347] = 3.066623188;  CURVE_OUT_V[347] = 3.782734459e-05;
    CURVE_IN_V[348] = 3.075460718;  CURVE_OUT_V[348] = 3.048597251e-05;
    CURVE_IN_V[349] = 3.084298249;  CURVE_OUT_V[349] = 2.453945071e-05;
    CURVE_IN_V[350] = 3.09313578;  CURVE_OUT_V[350] = 1.973032222e-05;
    CURVE_IN_V[351] = 3.101973311;  CURVE_OUT_V[351] = 1.584683218e-05;
    CURVE_IN_V[352] = 3.110810842;  CURVE_OUT_V[352] = 1.271522506e-05;
    CURVE_IN_V[353] = 3.119648372;  CURVE_OUT_V[353] = 1.01932567e-05;
    CURVE_IN_V[354] = 3.128485903;  CURVE_OUT_V[354] = 8.164743804e-06;
    CURVE_IN_V[355] = 3.137323434;  CURVE_OUT_V[355] = 6.534997617e-06;
    CURVE_IN_V[356] = 3.146160965;  CURVE_OUT_V[356] = 5.227009577e-06;
    CURVE_IN_V[357] = 3.154998496;  CURVE_OUT_V[357] = 4.178275122e-06;
    CURVE_IN_V[358] = 3.163836026;  CURVE_OUT_V[358] = 3.338157453e-06;
    CURVE_IN_V[359] = 3.172673557;  CURVE_OUT_V[359] = 2.665706441e-06;
    CURVE_IN_V[360] = 3.181511088;  CURVE_OUT_V[360] = 2.127859952e-06;
    CURVE_IN_V[361] = 3.190348619;  CURVE_OUT_V[361] = 1.697964948e-06;
    CURVE_IN_V[362] = 3.19918615;  CURVE_OUT_V[362] = 1.354565132e-06;
    CURVE_IN_V[363] = 3.20802368;  CURVE_OUT_V[363] = 1.080409922e-06;
    CURVE_IN_V[364] = 3.216861211;  CURVE_OUT_V[364] = 8.616463763e-07;
    CURVE_IN_V[365] = 3.225698742;  CURVE_OUT_V[365] = 6.871618938e-07;
    CURVE_IN_V[366] = 3.234536273;  CURVE_OUT_V[366] = 5.480508553e-07;
    CURVE_IN_V[367] = 3.243373804;  CURVE_OUT_V[367] = 4.371826115e-07;
    CURVE_IN_V[368] = 3.252211334;  CURVE_OUT_V[368] = 3.488522875e-07;
    CURVE_IN_V[369] = 3.261048865;  CURVE_OUT_V[369] = 2.784990042e-07;
    CURVE_IN_V[370] = 3.269886396;  CURVE_OUT_V[370] = 2.224788536e-07;
    CURVE_IN_V[371] = 3.278723927;  CURVE_OUT_V[371] = 1.778822552e-07;
    CURVE_IN_V[372] = 3.287561458;  CURVE_OUT_V[372] = 1.423871957e-07;
    CURVE_IN_V[373] = 3.296398988;  CURVE_OUT_V[373] = 1.141414624e-07;
    CURVE_IN_V[374] = 3.305236519;  CURVE_OUT_V[374] = 9.166821867e-08;
    CURVE_IN_V[375] = 3.31407405;  CURVE_OUT_V[375] = 7.379037794e-08;
    CURVE_IN_V[376] = 3.322911581;  CURVE_OUT_V[376] = 5.957008817e-08;
    CURVE_IN_V[377] = 3.331749112;  CURVE_OUT_V[377] = 4.826033686e-08;
    CURVE_IN_V[378] = 3.340586642;  CURVE_OUT_V[378] = 3.92662815e-08;
    CURVE_IN_V[379] = 3.349424173;  CURVE_OUT_V[379] = 3.2114369e-08;
    CURVE_IN_V[380] = 3.358261704;  CURVE_OUT_V[380] = 2.642768542e-08;
    CURVE_IN_V[381] = 3.367099235;  CURVE_OUT_V[381] = 2.190629534e-08;
    CURVE_IN_V[382] = 3.375936766;  CURVE_OUT_V[382] = 1.831155955e-08;
    CURVE_IN_V[383] = 3.384774296;  CURVE_OUT_V[383] = 1.545363967e-08;
    CURVE_IN_V[384] = 3.393611827;  CURVE_OUT_V[384] = 1.318153902e-08;
    CURVE_IN_V[385] = 3.402449358;  CURVE_OUT_V[385] = 1.137516959e-08;
    CURVE_IN_V[386] = 3.411286889;  CURVE_OUT_V[386] = 9.939035951e-09;
    CURVE_IN_V[387] = 3.42012442;  CURVE_OUT_V[387] = 8.797207399e-09;
    CURVE_IN_V[388] = 3.42896195;  CURVE_OUT_V[388] = 7.889312727e-09;
    CURVE_IN_V[389] = 3.437799481;  CURVE_OUT_V[389] = 7.167357412e-09;
    CURVE_IN_V[390] = 3.446637012;  CURVE_OUT_V[390] = 6.593188215e-09;
    CURVE_IN_V[391] = 3.455474543;  CURVE_OUT_V[391] = 6.136476885e-09;
    CURVE_IN_V[392] = 3.464312074;  CURVE_OUT_V[392] = 5.773116659e-09;
    CURVE_IN_V[393] = 3.473149604;  CURVE_OUT_V[393] = 5.483947176e-09;
    CURVE_IN_V[394] = 3.481987135;  CURVE_OUT_V[394] = 5.253739664e-09;
    CURVE_IN_V[395] = 3.490824666;  CURVE_OUT_V[395] = 5.070391421e-09;
    CURVE_IN_V[396] = 3.499662197;  CURVE_OUT_V[396] = 4.924283575e-09;
    CURVE_IN_V[397] = 3.508499728;  CURVE_OUT_V[397] = 4.807771961e-09;
    CURVE_IN_V[398] = 3.517337258;  CURVE_OUT_V[398] = 4.714782023e-09;
    CURVE_IN_V[399] = 3.526174789;  CURVE_OUT_V[399] = 4.640486183e-09;
    CURVE_IN_V[400] = 3.53501232;  CURVE_OUT_V[400] = 4.5810483e-09;
    curve_loaded = 1'b1;
  endfunction


  // Pin capacitance of in_v, published on in_c with a pin count of 1 (see NOTE 16).
  localparam real C_PIN_IN = 8.326745187e-15;  // F, measured (see NOTE 16)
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
//         40.73 fF, is the load on net outm2 at instance ro_vco/xinv11 of the
//         parent netlist: device capacitance 40.73 fF (xinv2 gaincell.out-,
//         xinv3 gaincell.in+, xinv12 inv2.in). It was measured in ngspice
//         with those cards alone on the node, the node driven rail to rail
//         and back by a ramp of 274 ps 10%-90%, as (charge in on the rise -
//         charge in on the fall) / (2 x swing), which cancels static
//         conduction. xinv2 (gaincell.out-) also drives this net; the
//         measurement holds its gates at the rail that turns its channels
//         off, so its capacitance is included and its drive is not modelled.
//         Override per instance, e.g. #(.C_LOAD_F(8.146e-14)) for twice the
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
//         (937.3 ps, the longest edge in the table). The DC transfer is
//         therefore the measured one, while an input ramping toward the
//         threshold keeps postponing the update and the output does not move
//         ahead of its delay.
//
// NOTE 9. Load axis. Measured at 0 fF, 20.37 fF, 40.73 fF, 81.46 fF, 162.9
//         fF, that is 0, 0.5, 1, 2, 4 times the default: zero is the unloaded
//         deck, and 0.5x to 4x spans a factor of 8 around the default for an
//         instance whose fan-out differs from the one measured. Between
//         points delay and time constant are interpolated linearly in load:
//         predicting each interior point from its neighbours, the worst error
//         is 12.3 ps linear in load and 48.7 ps linear in log(load). Outside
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
// NOTE 16. Pin capacitance of in: 8.327 fF. Measured in ngspice on the block
//          alone at instance ro_vco/xinv11 of the parent netlist, its
//          supplies at their DC levels, the pin driven 4.581e-09 V to 3.3 V
//          and back by a ramp of 274 ps 10%-90%, as (charge in on the rise -
//          charge in on the fall) / (2 x swing), which cancels static
//          conduction (residual 1.8% of the capacitive charge). The block's
//          own output is at the load the parent puts on it (ro_vco/outm2
//          40.73 fF): the Miller charge through the gate-drain capacitance
//          depends on how far the output moves during the input ramp.
//
// NOTE 17. Superposition. On net outm2 at ro_vco/xinv11 the published pin
//          capacitances (xinv12 inv2.in 24.03 fF; 24.03 fF, each measured on
//          its own block at its own centred slew) plus the fixed part no
//          model publishes (16.09 fF: ro_vco/xinv2 (driver gaincell.out-),
//          ro_vco/xinv3 (input pin gaincell.in+); measured as C_EFF with only
//          those cards attached) come to 40.12 fF, against 40.73 fF for the
//          whole node: -1.50%. The bound is 5%: the two measurements repeat
//          to 0.1% between step sizes, and C_EFF moves about 1.2% for a 25%
//          change of slew, so 5% admits a receiver centred within about 2x of
//          this driver's slew.
