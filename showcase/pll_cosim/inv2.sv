`timescale 1fs/1fs
// inv2: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 194.6 ps rising, 226.1 ps falling), 0.5x..2x.
// Load: C_LOAD_F, default 199.8 fF measured in the parent netlist (see NOTE 2).
// Supply, ground and body pins are declared but not read (see NOTE 3).
// Time: purely event-driven (10 PWL segments, max deviation 0.477% <= 0.5% of swing, exact T_PD at 50%) (see NOTE 1).

module inv2 #(
  parameter real C_LOAD_F = 1.998e-13  // F, output load (see NOTE 1)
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
  localparam real V_THRESHOLD = 1.724865356;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999948;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 2.16860689e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999741;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.7855712;  // V, 10%-90% of the characterized input range, 0.0..3.481964 V

  // Edge timing by input slew (see NOTE 5)
  localparam int  N_SLEW          = 5;               // table entries
  localparam int  N_SEGMENTS      = 10;              // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;           // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;  // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 5.65265391e-10;  // s, longest input-event gap read as one ramp (see NOTE 6)
  localparam real T_QUIET_S       = 1.01661967e-09;  // s, settle delay for a change that does not cross (see NOTE 7)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Load axis (see NOTE 8)
  localparam int  N_LOAD    = 5;  // table entries

  // Slew x load tables, set by their initializers and never written (see NOTE 9)
  real SLEW_S [0:N_SLEW-1] = '{9.728212483e-11, 1.428434667e-10, 2.097431159e-10, 3.07974706e-10, 4.522123128e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 9.99e-14, 1.998e-13, 3.996e-13, 7.992e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.599109958e-11, 4.098375345e-11, 4.660980951e-11, 5.287529897e-11, 5.976419207e-11},
    '{7.903153742e-11, 8.997640094e-11, 1.039789698e-10, 1.206265824e-10, 1.397862316e-10},
    '{1.178468466e-10, 1.282196174e-10, 1.44147538e-10, 1.668082002e-10, 1.939993501e-10},
    '{1.960266055e-10, 2.058586205e-10, 2.208939658e-10, 2.439026757e-10, 2.789553113e-10},
    '{3.528444331e-10, 3.622538349e-10, 3.765088653e-10, 3.981950293e-10, 4.312724931e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.446717052e-11, 4.833846958e-11, 5.330886761e-11, 5.925385387e-11, 6.605156816e-11},
    '{1.128081196e-10, 1.193948781e-10, 1.30195777e-10, 1.431193072e-10, 1.591308705e-10},
    '{1.798483253e-10, 1.856193628e-10, 1.952310333e-10, 2.109674473e-10, 2.328428613e-10},
    '{3.142399567e-10, 3.193437027e-10, 3.276991504e-10, 3.413968681e-10, 3.637009011e-10},
    '{5.831356906e-10, 5.877926684e-10, 5.951872276e-10, 6.070694922e-10, 6.263058768e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.486042269e-11, 3.127941e-11, 4.02197797e-11, 5.227940701e-11, 6.854620104e-11},
    '{5.797412882e-11, 6.252672604e-11, 7.168323964e-11, 8.717748258e-11, 1.089017751e-10},
    '{9.780874735e-11, 9.952417833e-11, 1.050412482e-10, 1.170219758e-10, 1.389931547e-10},
    '{1.81223204e-10, 1.812235367e-10, 1.820307563e-10, 1.876750515e-10, 2.02060281e-10},
    '{3.480522878e-10, 3.480525064e-10, 3.480523355e-10, 3.480533622e-10, 3.518465362e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.046185332e-11, 3.551730254e-11, 4.283021053e-11, 5.373962662e-11, 6.897328512e-11},
    '{9.279988467e-11, 9.564239504e-11, 1.018437555e-10, 1.1331213e-10, 1.310134636e-10},
    '{1.618604151e-10, 1.619244236e-10, 1.64992635e-10, 1.728284521e-10, 1.881347654e-10},
    '{3.005780166e-10, 3.005780895e-10, 3.00578008e-10, 3.024396659e-10, 3.1125485e-10},
    '{5.780131593e-10, 5.780132908e-10, 5.780134088e-10, 5.780137945e-10, 5.780967328e-10}};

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
  localparam real DOMAIN_HI  = 3.481964;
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
    CURVE_IN_V[  1] = 0.00870491;  CURVE_OUT_V[  1] = 3.29999936;
    CURVE_IN_V[  2] = 0.01740982;  CURVE_OUT_V[  2] = 3.2999992;
    CURVE_IN_V[  3] = 0.02611473;  CURVE_OUT_V[  3] = 3.29999901;
    CURVE_IN_V[  4] = 0.03481964;  CURVE_OUT_V[  4] = 3.29999877;
    CURVE_IN_V[  5] = 0.04352455;  CURVE_OUT_V[  5] = 3.29999847;
    CURVE_IN_V[  6] = 0.05222946;  CURVE_OUT_V[  6] = 3.29999811;
    CURVE_IN_V[  7] = 0.06093437;  CURVE_OUT_V[  7] = 3.29999765;
    CURVE_IN_V[  8] = 0.06963928;  CURVE_OUT_V[  8] = 3.29999709;
    CURVE_IN_V[  9] = 0.07834419;  CURVE_OUT_V[  9] = 3.29999639;
    CURVE_IN_V[ 10] = 0.0870491;  CURVE_OUT_V[ 10] = 3.29999553;
    CURVE_IN_V[ 11] = 0.09575401;  CURVE_OUT_V[ 11] = 3.29999447;
    CURVE_IN_V[ 12] = 0.10445892;  CURVE_OUT_V[ 12] = 3.29999315;
    CURVE_IN_V[ 13] = 0.11316383;  CURVE_OUT_V[ 13] = 3.29999153;
    CURVE_IN_V[ 14] = 0.12186874;  CURVE_OUT_V[ 14] = 3.29998954;
    CURVE_IN_V[ 15] = 0.13057365;  CURVE_OUT_V[ 15] = 3.29998709;
    CURVE_IN_V[ 16] = 0.13927856;  CURVE_OUT_V[ 16] = 3.29998407;
    CURVE_IN_V[ 17] = 0.14798347;  CURVE_OUT_V[ 17] = 3.29998036;
    CURVE_IN_V[ 18] = 0.15668838;  CURVE_OUT_V[ 18] = 3.29997582;
    CURVE_IN_V[ 19] = 0.16539329;  CURVE_OUT_V[ 19] = 3.29997026;
    CURVE_IN_V[ 20] = 0.1740982;  CURVE_OUT_V[ 20] = 3.29996345;
    CURVE_IN_V[ 21] = 0.18280311;  CURVE_OUT_V[ 21] = 3.29995514;
    CURVE_IN_V[ 22] = 0.19150802;  CURVE_OUT_V[ 22] = 3.29994502;
    CURVE_IN_V[ 23] = 0.20021293;  CURVE_OUT_V[ 23] = 3.29993269;
    CURVE_IN_V[ 24] = 0.20891784;  CURVE_OUT_V[ 24] = 3.29991771;
    CURVE_IN_V[ 25] = 0.21762275;  CURVE_OUT_V[ 25] = 3.29989955;
    CURVE_IN_V[ 26] = 0.22632766;  CURVE_OUT_V[ 26] = 3.29987757;
    CURVE_IN_V[ 27] = 0.23503257;  CURVE_OUT_V[ 27] = 3.29985101;
    CURVE_IN_V[ 28] = 0.24373748;  CURVE_OUT_V[ 28] = 3.29981898;
    CURVE_IN_V[ 29] = 0.25244239;  CURVE_OUT_V[ 29] = 3.29978043;
    CURVE_IN_V[ 30] = 0.2611473;  CURVE_OUT_V[ 30] = 3.29973415;
    CURVE_IN_V[ 31] = 0.26985221;  CURVE_OUT_V[ 31] = 3.29967868;
    CURVE_IN_V[ 32] = 0.27855712;  CURVE_OUT_V[ 32] = 3.29961237;
    CURVE_IN_V[ 33] = 0.28726203;  CURVE_OUT_V[ 33] = 3.29953328;
    CURVE_IN_V[ 34] = 0.29596694;  CURVE_OUT_V[ 34] = 3.29943919;
    CURVE_IN_V[ 35] = 0.30467185;  CURVE_OUT_V[ 35] = 3.29932759;
    CURVE_IN_V[ 36] = 0.31337676;  CURVE_OUT_V[ 36] = 3.29919563;
    CURVE_IN_V[ 37] = 0.32208167;  CURVE_OUT_V[ 37] = 3.29904011;
    CURVE_IN_V[ 38] = 0.33078658;  CURVE_OUT_V[ 38] = 3.29885754;
    CURVE_IN_V[ 39] = 0.33949149;  CURVE_OUT_V[ 39] = 3.29864408;
    CURVE_IN_V[ 40] = 0.3481964;  CURVE_OUT_V[ 40] = 3.29839566;
    CURVE_IN_V[ 41] = 0.35690131;  CURVE_OUT_V[ 41] = 3.29810796;
    CURVE_IN_V[ 42] = 0.36560622;  CURVE_OUT_V[ 42] = 3.29777656;
    CURVE_IN_V[ 43] = 0.37431113;  CURVE_OUT_V[ 43] = 3.29739696;
    CURVE_IN_V[ 44] = 0.38301604;  CURVE_OUT_V[ 44] = 3.29696475;
    CURVE_IN_V[ 45] = 0.39172095;  CURVE_OUT_V[ 45] = 3.29647569;
    CURVE_IN_V[ 46] = 0.40042586;  CURVE_OUT_V[ 46] = 3.29592583;
    CURVE_IN_V[ 47] = 0.40913077;  CURVE_OUT_V[ 47] = 3.29531162;
    CURVE_IN_V[ 48] = 0.41783568;  CURVE_OUT_V[ 48] = 3.29463003;
    CURVE_IN_V[ 49] = 0.42654059;  CURVE_OUT_V[ 49] = 3.29387859;
    CURVE_IN_V[ 50] = 0.4352455;  CURVE_OUT_V[ 50] = 3.29305546;
    CURVE_IN_V[ 51] = 0.44395041;  CURVE_OUT_V[ 51] = 3.29215947;
    CURVE_IN_V[ 52] = 0.45265532;  CURVE_OUT_V[ 52] = 3.29119011;
    CURVE_IN_V[ 53] = 0.46136023;  CURVE_OUT_V[ 53] = 3.29014747;
    CURVE_IN_V[ 54] = 0.47006514;  CURVE_OUT_V[ 54] = 3.28903225;
    CURVE_IN_V[ 55] = 0.47877005;  CURVE_OUT_V[ 55] = 3.28784567;
    CURVE_IN_V[ 56] = 0.48747496;  CURVE_OUT_V[ 56] = 3.28658938;
    CURVE_IN_V[ 57] = 0.49617987;  CURVE_OUT_V[ 57] = 3.28526539;
    CURVE_IN_V[ 58] = 0.50488478;  CURVE_OUT_V[ 58] = 3.283876;
    CURVE_IN_V[ 59] = 0.51358969;  CURVE_OUT_V[ 59] = 3.28242368;
    CURVE_IN_V[ 60] = 0.5222946;  CURVE_OUT_V[ 60] = 3.28091102;
    CURVE_IN_V[ 61] = 0.53099951;  CURVE_OUT_V[ 61] = 3.27934068;
    CURVE_IN_V[ 62] = 0.53970442;  CURVE_OUT_V[ 62] = 3.27771527;
    CURVE_IN_V[ 63] = 0.54840933;  CURVE_OUT_V[ 63] = 3.27603736;
    CURVE_IN_V[ 64] = 0.55711424;  CURVE_OUT_V[ 64] = 3.27430941;
    CURVE_IN_V[ 65] = 0.56581915;  CURVE_OUT_V[ 65] = 3.27253375;
    CURVE_IN_V[ 66] = 0.57452406;  CURVE_OUT_V[ 66] = 3.27071255;
    CURVE_IN_V[ 67] = 0.58322897;  CURVE_OUT_V[ 67] = 3.26884781;
    CURVE_IN_V[ 68] = 0.59193388;  CURVE_OUT_V[ 68] = 3.26694136;
    CURVE_IN_V[ 69] = 0.60063879;  CURVE_OUT_V[ 69] = 3.26499484;
    CURVE_IN_V[ 70] = 0.6093437;  CURVE_OUT_V[ 70] = 3.2630097;
    CURVE_IN_V[ 71] = 0.61804861;  CURVE_OUT_V[ 71] = 3.26098726;
    CURVE_IN_V[ 72] = 0.62675352;  CURVE_OUT_V[ 72] = 3.25892863;
    CURVE_IN_V[ 73] = 0.63545843;  CURVE_OUT_V[ 73] = 3.25683478;
    CURVE_IN_V[ 74] = 0.64416334;  CURVE_OUT_V[ 74] = 3.25470653;
    CURVE_IN_V[ 75] = 0.65286825;  CURVE_OUT_V[ 75] = 3.25254458;
    CURVE_IN_V[ 76] = 0.66157316;  CURVE_OUT_V[ 76] = 3.25034948;
    CURVE_IN_V[ 77] = 0.67027807;  CURVE_OUT_V[ 77] = 3.24812168;
    CURVE_IN_V[ 78] = 0.67898298;  CURVE_OUT_V[ 78] = 3.24586153;
    CURVE_IN_V[ 79] = 0.68768789;  CURVE_OUT_V[ 79] = 3.24356927;
    CURVE_IN_V[ 80] = 0.6963928;  CURVE_OUT_V[ 80] = 3.24124507;
    CURVE_IN_V[ 81] = 0.70509771;  CURVE_OUT_V[ 81] = 3.23888902;
    CURVE_IN_V[ 82] = 0.71380262;  CURVE_OUT_V[ 82] = 3.23650113;
    CURVE_IN_V[ 83] = 0.72250753;  CURVE_OUT_V[ 83] = 3.23408136;
    CURVE_IN_V[ 84] = 0.73121244;  CURVE_OUT_V[ 84] = 3.23162961;
    CURVE_IN_V[ 85] = 0.73991735;  CURVE_OUT_V[ 85] = 3.22914573;
    CURVE_IN_V[ 86] = 0.74862226;  CURVE_OUT_V[ 86] = 3.22662952;
    CURVE_IN_V[ 87] = 0.75732717;  CURVE_OUT_V[ 87] = 3.22408076;
    CURVE_IN_V[ 88] = 0.76603208;  CURVE_OUT_V[ 88] = 3.22149916;
    CURVE_IN_V[ 89] = 0.77473699;  CURVE_OUT_V[ 89] = 3.21888441;
    CURVE_IN_V[ 90] = 0.7834419;  CURVE_OUT_V[ 90] = 3.21623618;
    CURVE_IN_V[ 91] = 0.79214681;  CURVE_OUT_V[ 91] = 3.21355409;
    CURVE_IN_V[ 92] = 0.80085172;  CURVE_OUT_V[ 92] = 3.21083776;
    CURVE_IN_V[ 93] = 0.80955663;  CURVE_OUT_V[ 93] = 3.20808675;
    CURVE_IN_V[ 94] = 0.81826154;  CURVE_OUT_V[ 94] = 3.20530061;
    CURVE_IN_V[ 95] = 0.82696645;  CURVE_OUT_V[ 95] = 3.20247888;
    CURVE_IN_V[ 96] = 0.83567136;  CURVE_OUT_V[ 96] = 3.19962105;
    CURVE_IN_V[ 97] = 0.84437627;  CURVE_OUT_V[ 97] = 3.19672661;
    CURVE_IN_V[ 98] = 0.85308118;  CURVE_OUT_V[ 98] = 3.19379501;
    CURVE_IN_V[ 99] = 0.86178609;  CURVE_OUT_V[ 99] = 3.19082569;
    CURVE_IN_V[100] = 0.870491;  CURVE_OUT_V[100] = 3.18781805;
    CURVE_IN_V[101] = 0.87919591;  CURVE_OUT_V[101] = 3.18477149;
    CURVE_IN_V[102] = 0.88790082;  CURVE_OUT_V[102] = 3.18168537;
    CURVE_IN_V[103] = 0.89660573;  CURVE_OUT_V[103] = 3.17855902;
    CURVE_IN_V[104] = 0.90531064;  CURVE_OUT_V[104] = 3.17539175;
    CURVE_IN_V[105] = 0.91401555;  CURVE_OUT_V[105] = 3.17218286;
    CURVE_IN_V[106] = 0.92272046;  CURVE_OUT_V[106] = 3.1689316;
    CURVE_IN_V[107] = 0.93142537;  CURVE_OUT_V[107] = 3.1656372;
    CURVE_IN_V[108] = 0.94013028;  CURVE_OUT_V[108] = 3.16229886;
    CURVE_IN_V[109] = 0.94883519;  CURVE_OUT_V[109] = 3.15891575;
    CURVE_IN_V[110] = 0.9575401;  CURVE_OUT_V[110] = 3.155487;
    CURVE_IN_V[111] = 0.96624501;  CURVE_OUT_V[111] = 3.15201172;
    CURVE_IN_V[112] = 0.97494992;  CURVE_OUT_V[112] = 3.14848898;
    CURVE_IN_V[113] = 0.98365483;  CURVE_OUT_V[113] = 3.1449178;
    CURVE_IN_V[114] = 0.99235974;  CURVE_OUT_V[114] = 3.14129718;
    CURVE_IN_V[115] = 1.00106465;  CURVE_OUT_V[115] = 3.13762607;
    CURVE_IN_V[116] = 1.00976956;  CURVE_OUT_V[116] = 3.13390337;
    CURVE_IN_V[117] = 1.01847447;  CURVE_OUT_V[117] = 3.13012794;
    CURVE_IN_V[118] = 1.02717938;  CURVE_OUT_V[118] = 3.12629861;
    CURVE_IN_V[119] = 1.03588429;  CURVE_OUT_V[119] = 3.12241414;
    CURVE_IN_V[120] = 1.0445892;  CURVE_OUT_V[120] = 3.11847323;
    CURVE_IN_V[121] = 1.05329411;  CURVE_OUT_V[121] = 3.11447455;
    CURVE_IN_V[122] = 1.06199902;  CURVE_OUT_V[122] = 3.11041669;
    CURVE_IN_V[123] = 1.07070393;  CURVE_OUT_V[123] = 3.10629819;
    CURVE_IN_V[124] = 1.07940884;  CURVE_OUT_V[124] = 3.10211753;
    CURVE_IN_V[125] = 1.08811375;  CURVE_OUT_V[125] = 3.0978731;
    CURVE_IN_V[126] = 1.09681866;  CURVE_OUT_V[126] = 3.09356324;
    CURVE_IN_V[127] = 1.10552357;  CURVE_OUT_V[127] = 3.0891862;
    CURVE_IN_V[128] = 1.11422848;  CURVE_OUT_V[128] = 3.08474015;
    CURVE_IN_V[129] = 1.12293339;  CURVE_OUT_V[129] = 3.08022318;
    CURVE_IN_V[130] = 1.1316383;  CURVE_OUT_V[130] = 3.07563329;
    CURVE_IN_V[131] = 1.14034321;  CURVE_OUT_V[131] = 3.07096837;
    CURVE_IN_V[132] = 1.14904812;  CURVE_OUT_V[132] = 3.06622621;
    CURVE_IN_V[133] = 1.15775303;  CURVE_OUT_V[133] = 3.06140451;
    CURVE_IN_V[134] = 1.16645794;  CURVE_OUT_V[134] = 3.05650083;
    CURVE_IN_V[135] = 1.17516285;  CURVE_OUT_V[135] = 3.0515126;
    CURVE_IN_V[136] = 1.18386776;  CURVE_OUT_V[136] = 3.04643714;
    CURVE_IN_V[137] = 1.19257267;  CURVE_OUT_V[137] = 3.04127162;
    CURVE_IN_V[138] = 1.20127758;  CURVE_OUT_V[138] = 3.03601305;
    CURVE_IN_V[139] = 1.20998249;  CURVE_OUT_V[139] = 3.03065828;
    CURVE_IN_V[140] = 1.2186874;  CURVE_OUT_V[140] = 3.02520398;
    CURVE_IN_V[141] = 1.22739231;  CURVE_OUT_V[141] = 3.01964663;
    CURVE_IN_V[142] = 1.23609722;  CURVE_OUT_V[142] = 3.01398253;
    CURVE_IN_V[143] = 1.24480213;  CURVE_OUT_V[143] = 3.00820774;
    CURVE_IN_V[144] = 1.25350704;  CURVE_OUT_V[144] = 3.00231807;
    CURVE_IN_V[145] = 1.26221195;  CURVE_OUT_V[145] = 2.99630911;
    CURVE_IN_V[146] = 1.27091686;  CURVE_OUT_V[146] = 2.99017614;
    CURVE_IN_V[147] = 1.27962177;  CURVE_OUT_V[147] = 2.98391415;
    CURVE_IN_V[148] = 1.28832668;  CURVE_OUT_V[148] = 2.97751782;
    CURVE_IN_V[149] = 1.29703159;  CURVE_OUT_V[149] = 2.97098144;
    CURVE_IN_V[150] = 1.3057365;  CURVE_OUT_V[150] = 2.96429893;
    CURVE_IN_V[151] = 1.31444141;  CURVE_OUT_V[151] = 2.95746379;
    CURVE_IN_V[152] = 1.32314632;  CURVE_OUT_V[152] = 2.95046903;
    CURVE_IN_V[153] = 1.33185123;  CURVE_OUT_V[153] = 2.94330716;
    CURVE_IN_V[154] = 1.34055614;  CURVE_OUT_V[154] = 2.93597011;
    CURVE_IN_V[155] = 1.34926105;  CURVE_OUT_V[155] = 2.9284492;
    CURVE_IN_V[156] = 1.35796596;  CURVE_OUT_V[156] = 2.92073502;
    CURVE_IN_V[157] = 1.36667087;  CURVE_OUT_V[157] = 2.91281742;
    CURVE_IN_V[158] = 1.37537578;  CURVE_OUT_V[158] = 2.90468535;
    CURVE_IN_V[159] = 1.38408069;  CURVE_OUT_V[159] = 2.89632682;
    CURVE_IN_V[160] = 1.3927856;  CURVE_OUT_V[160] = 2.88772872;
    CURVE_IN_V[161] = 1.40149051;  CURVE_OUT_V[161] = 2.87887673;
    CURVE_IN_V[162] = 1.41019542;  CURVE_OUT_V[162] = 2.86975512;
    CURVE_IN_V[163] = 1.41890033;  CURVE_OUT_V[163] = 2.86034658;
    CURVE_IN_V[164] = 1.42760524;  CURVE_OUT_V[164] = 2.85063197;
    CURVE_IN_V[165] = 1.43631015;  CURVE_OUT_V[165] = 2.84059006;
    CURVE_IN_V[166] = 1.44501506;  CURVE_OUT_V[166] = 2.83019721;
    CURVE_IN_V[167] = 1.45371997;  CURVE_OUT_V[167] = 2.81942695;
    CURVE_IN_V[168] = 1.46242488;  CURVE_OUT_V[168] = 2.80824954;
    CURVE_IN_V[169] = 1.47112979;  CURVE_OUT_V[169] = 2.79663131;
    CURVE_IN_V[170] = 1.4798347;  CURVE_OUT_V[170] = 2.784534;
    CURVE_IN_V[171] = 1.48853961;  CURVE_OUT_V[171] = 2.7719138;
    CURVE_IN_V[172] = 1.49724452;  CURVE_OUT_V[172] = 2.75872019;
    CURVE_IN_V[173] = 1.50594943;  CURVE_OUT_V[173] = 2.74489447;
    CURVE_IN_V[174] = 1.51465434;  CURVE_OUT_V[174] = 2.73036781;
    CURVE_IN_V[175] = 1.52335925;  CURVE_OUT_V[175] = 2.71505871;
    CURVE_IN_V[176] = 1.53206416;  CURVE_OUT_V[176] = 2.6988696;
    CURVE_IN_V[177] = 1.54076907;  CURVE_OUT_V[177] = 2.68168226;
    CURVE_IN_V[178] = 1.54947398;  CURVE_OUT_V[178] = 2.66335148;
    CURVE_IN_V[179] = 1.55817889;  CURVE_OUT_V[179] = 2.64369617;
    CURVE_IN_V[180] = 1.5668838;  CURVE_OUT_V[180] = 2.62248686;
    CURVE_IN_V[181] = 1.57558871;  CURVE_OUT_V[181] = 2.59942791;
    CURVE_IN_V[182] = 1.58429362;  CURVE_OUT_V[182] = 2.57413278;
    CURVE_IN_V[183] = 1.59299853;  CURVE_OUT_V[183] = 2.54609225;
    CURVE_IN_V[184] = 1.60170344;  CURVE_OUT_V[184] = 2.51464345;
    CURVE_IN_V[185] = 1.61040835;  CURVE_OUT_V[185] = 2.47897466;
    CURVE_IN_V[186] = 1.61911326;  CURVE_OUT_V[186] = 2.43825483;
    CURVE_IN_V[187] = 1.62781817;  CURVE_OUT_V[187] = 2.39197169;
    CURVE_IN_V[188] = 1.63652308;  CURVE_OUT_V[188] = 2.34026406;
    CURVE_IN_V[189] = 1.64522799;  CURVE_OUT_V[189] = 2.28379312;
    CURVE_IN_V[190] = 1.6539329;  CURVE_OUT_V[190] = 2.22331936;
    CURVE_IN_V[191] = 1.66263781;  CURVE_OUT_V[191] = 2.15949429;
    CURVE_IN_V[192] = 1.67134272;  CURVE_OUT_V[192] = 2.09286798;
    CURVE_IN_V[193] = 1.68004763;  CURVE_OUT_V[193] = 2.02393671;
    CURVE_IN_V[194] = 1.68875254;  CURVE_OUT_V[194] = 1.95317233;
    CURVE_IN_V[195] = 1.69745745;  CURVE_OUT_V[195] = 1.8810346;
    CURVE_IN_V[196] = 1.70616236;  CURVE_OUT_V[196] = 1.80797553;
    CURVE_IN_V[197] = 1.71486727;  CURVE_OUT_V[197] = 1.7344407;
    CURVE_IN_V[198] = 1.72357218;  CURVE_OUT_V[198] = 1.66086998;
    CURVE_IN_V[199] = 1.73227709;  CURVE_OUT_V[199] = 1.58769784;
    CURVE_IN_V[200] = 1.740982;  CURVE_OUT_V[200] = 1.51535337;
    CURVE_IN_V[201] = 1.74968691;  CURVE_OUT_V[201] = 1.44425901;
    CURVE_IN_V[202] = 1.75839182;  CURVE_OUT_V[202] = 1.37482775;
    CURVE_IN_V[203] = 1.76709673;  CURVE_OUT_V[203] = 1.30745787;
    CURVE_IN_V[204] = 1.77580164;  CURVE_OUT_V[204] = 1.24252511;
    CURVE_IN_V[205] = 1.78450655;  CURVE_OUT_V[205] = 1.18037232;
    CURVE_IN_V[206] = 1.79321146;  CURVE_OUT_V[206] = 1.12129734;
    CURVE_IN_V[207] = 1.80191637;  CURVE_OUT_V[207] = 1.06554059;
    CURVE_IN_V[208] = 1.81062128;  CURVE_OUT_V[208] = 1.01327454;
    CURVE_IN_V[209] = 1.81932619;  CURVE_OUT_V[209] = 0.964597349;
    CURVE_IN_V[210] = 1.8280311;  CURVE_OUT_V[210] = 0.919532834;
    CURVE_IN_V[211] = 1.83673601;  CURVE_OUT_V[211] = 0.878036088;
    CURVE_IN_V[212] = 1.84544092;  CURVE_OUT_V[212] = 0.839999476;
    CURVE_IN_V[213] = 1.85414583;  CURVE_OUT_V[213] = 0.805250053;
    CURVE_IN_V[214] = 1.86285074;  CURVE_OUT_V[214] = 0.7735405;
    CURVE_IN_V[215] = 1.87155565;  CURVE_OUT_V[215] = 0.744556088;
    CURVE_IN_V[216] = 1.88026056;  CURVE_OUT_V[216] = 0.717950812;
    CURVE_IN_V[217] = 1.88896547;  CURVE_OUT_V[217] = 0.693391706;
    CURVE_IN_V[218] = 1.89767038;  CURVE_OUT_V[218] = 0.670586229;
    CURVE_IN_V[219] = 1.90637529;  CURVE_OUT_V[219] = 0.649289563;
    CURVE_IN_V[220] = 1.9150802;  CURVE_OUT_V[220] = 0.629300789;
    CURVE_IN_V[221] = 1.92378511;  CURVE_OUT_V[221] = 0.610455538;
    CURVE_IN_V[222] = 1.93249002;  CURVE_OUT_V[222] = 0.592618699;
    CURVE_IN_V[223] = 1.94119493;  CURVE_OUT_V[223] = 0.575678304;
    CURVE_IN_V[224] = 1.94989984;  CURVE_OUT_V[224] = 0.559540703;
    CURVE_IN_V[225] = 1.95860475;  CURVE_OUT_V[225] = 0.544126829;
    CURVE_IN_V[226] = 1.96730966;  CURVE_OUT_V[226] = 0.529369331;
    CURVE_IN_V[227] = 1.97601457;  CURVE_OUT_V[227] = 0.515210361;
    CURVE_IN_V[228] = 1.98471948;  CURVE_OUT_V[228] = 0.501599848;
    CURVE_IN_V[229] = 1.99342439;  CURVE_OUT_V[229] = 0.48849415;
    CURVE_IN_V[230] = 2.0021293;  CURVE_OUT_V[230] = 0.475854976;
    CURVE_IN_V[231] = 2.01083421;  CURVE_OUT_V[231] = 0.463648537;
    CURVE_IN_V[232] = 2.01953912;  CURVE_OUT_V[232] = 0.451844854;
    CURVE_IN_V[233] = 2.02824403;  CURVE_OUT_V[233] = 0.440417193;
    CURVE_IN_V[234] = 2.03694894;  CURVE_OUT_V[234] = 0.429341606;
    CURVE_IN_V[235] = 2.04565385;  CURVE_OUT_V[235] = 0.418596553;
    CURVE_IN_V[236] = 2.05435876;  CURVE_OUT_V[236] = 0.40816258;
    CURVE_IN_V[237] = 2.06306367;  CURVE_OUT_V[237] = 0.398022056;
    CURVE_IN_V[238] = 2.07176858;  CURVE_OUT_V[238] = 0.388158947;
    CURVE_IN_V[239] = 2.08047349;  CURVE_OUT_V[239] = 0.378558631;
    CURVE_IN_V[240] = 2.0891784;  CURVE_OUT_V[240] = 0.369207728;
    CURVE_IN_V[241] = 2.09788331;  CURVE_OUT_V[241] = 0.360093966;
    CURVE_IN_V[242] = 2.10658822;  CURVE_OUT_V[242] = 0.351206061;
    CURVE_IN_V[243] = 2.11529313;  CURVE_OUT_V[243] = 0.342533611;
    CURVE_IN_V[244] = 2.12399804;  CURVE_OUT_V[244] = 0.334067009;
    CURVE_IN_V[245] = 2.13270295;  CURVE_OUT_V[245] = 0.325797359;
    CURVE_IN_V[246] = 2.14140786;  CURVE_OUT_V[246] = 0.317716412;
    CURVE_IN_V[247] = 2.15011277;  CURVE_OUT_V[247] = 0.309816503;
    CURVE_IN_V[248] = 2.15881768;  CURVE_OUT_V[248] = 0.3020905;
    CURVE_IN_V[249] = 2.16752259;  CURVE_OUT_V[249] = 0.29453175;
    CURVE_IN_V[250] = 2.1762275;  CURVE_OUT_V[250] = 0.287134044;
    CURVE_IN_V[251] = 2.18493241;  CURVE_OUT_V[251] = 0.279891577;
    CURVE_IN_V[252] = 2.19363732;  CURVE_OUT_V[252] = 0.272798913;
    CURVE_IN_V[253] = 2.20234223;  CURVE_OUT_V[253] = 0.265850956;
    CURVE_IN_V[254] = 2.21104714;  CURVE_OUT_V[254] = 0.259042924;
    CURVE_IN_V[255] = 2.21975205;  CURVE_OUT_V[255] = 0.252370323;
    CURVE_IN_V[256] = 2.22845696;  CURVE_OUT_V[256] = 0.245828927;
    CURVE_IN_V[257] = 2.23716187;  CURVE_OUT_V[257] = 0.239414755;
    CURVE_IN_V[258] = 2.24586678;  CURVE_OUT_V[258] = 0.233124058;
    CURVE_IN_V[259] = 2.25457169;  CURVE_OUT_V[259] = 0.2269533;
    CURVE_IN_V[260] = 2.2632766;  CURVE_OUT_V[260] = 0.220899141;
    CURVE_IN_V[261] = 2.27198151;  CURVE_OUT_V[261] = 0.214958431;
    CURVE_IN_V[262] = 2.28068642;  CURVE_OUT_V[262] = 0.209128192;
    CURVE_IN_V[263] = 2.28939133;  CURVE_OUT_V[263] = 0.203405609;
    CURVE_IN_V[264] = 2.29809624;  CURVE_OUT_V[264] = 0.197788024;
    CURVE_IN_V[265] = 2.30680115;  CURVE_OUT_V[265] = 0.192272926;
    CURVE_IN_V[266] = 2.31550606;  CURVE_OUT_V[266] = 0.18685795;
    CURVE_IN_V[267] = 2.32421097;  CURVE_OUT_V[267] = 0.181540872;
    CURVE_IN_V[268] = 2.33291588;  CURVE_OUT_V[268] = 0.176319615;
    CURVE_IN_V[269] = 2.34162079;  CURVE_OUT_V[269] = 0.171192267;
    CURVE_IN_V[270] = 2.3503257;  CURVE_OUT_V[270] = 0.166157108;
    CURVE_IN_V[271] = 2.35903061;  CURVE_OUT_V[271] = 0.161212687;
    CURVE_IN_V[272] = 2.36773552;  CURVE_OUT_V[272] = 0.156357946;
    CURVE_IN_V[273] = 2.37644043;  CURVE_OUT_V[273] = 0.151592407;
    CURVE_IN_V[274] = 2.38514534;  CURVE_OUT_V[274] = 0.146916158;
    CURVE_IN_V[275] = 2.39385025;  CURVE_OUT_V[275] = 0.142328968;
    CURVE_IN_V[276] = 2.40255516;  CURVE_OUT_V[276] = 0.137828848;
    CURVE_IN_V[277] = 2.41126007;  CURVE_OUT_V[277] = 0.133412383;
    CURVE_IN_V[278] = 2.41996498;  CURVE_OUT_V[278] = 0.129076324;
    CURVE_IN_V[279] = 2.42866989;  CURVE_OUT_V[279] = 0.1248182;
    CURVE_IN_V[280] = 2.4373748;  CURVE_OUT_V[280] = 0.120636159;
    CURVE_IN_V[281] = 2.44607971;  CURVE_OUT_V[281] = 0.116528725;
    CURVE_IN_V[282] = 2.45478462;  CURVE_OUT_V[282] = 0.112494657;
    CURVE_IN_V[283] = 2.46348953;  CURVE_OUT_V[283] = 0.108532861;
    CURVE_IN_V[284] = 2.47219444;  CURVE_OUT_V[284] = 0.10464236;
    CURVE_IN_V[285] = 2.48089935;  CURVE_OUT_V[285] = 0.100822265;
    CURVE_IN_V[286] = 2.48960426;  CURVE_OUT_V[286] = 0.097071764;
    CURVE_IN_V[287] = 2.49830917;  CURVE_OUT_V[287] = 0.0933901197;
    CURVE_IN_V[288] = 2.50701408;  CURVE_OUT_V[288] = 0.0897766631;
    CURVE_IN_V[289] = 2.51571899;  CURVE_OUT_V[289] = 0.0862307939;
    CURVE_IN_V[290] = 2.5244239;  CURVE_OUT_V[290] = 0.0827519802;
    CURVE_IN_V[291] = 2.53312881;  CURVE_OUT_V[291] = 0.0793397606;
    CURVE_IN_V[292] = 2.54183372;  CURVE_OUT_V[292] = 0.075993746;
    CURVE_IN_V[293] = 2.55053863;  CURVE_OUT_V[293] = 0.0727136227;
    CURVE_IN_V[294] = 2.55924354;  CURVE_OUT_V[294] = 0.0694991563;
    CURVE_IN_V[295] = 2.56794845;  CURVE_OUT_V[295] = 0.0663501954;
    CURVE_IN_V[296] = 2.57665336;  CURVE_OUT_V[296] = 0.0632666768;
    CURVE_IN_V[297] = 2.58535827;  CURVE_OUT_V[297] = 0.0602486303;
    CURVE_IN_V[298] = 2.59406318;  CURVE_OUT_V[298] = 0.0572961842;
    CURVE_IN_V[299] = 2.60276809;  CURVE_OUT_V[299] = 0.0544095712;
    CURVE_IN_V[300] = 2.611473;  CURVE_OUT_V[300] = 0.0515891341;
    CURVE_IN_V[301] = 2.62017791;  CURVE_OUT_V[301] = 0.0488353314;
    CURVE_IN_V[302] = 2.62888282;  CURVE_OUT_V[302] = 0.0461487427;
    CURVE_IN_V[303] = 2.63758773;  CURVE_OUT_V[303] = 0.0435300735;
    CURVE_IN_V[304] = 2.64629264;  CURVE_OUT_V[304] = 0.0409801585;
    CURVE_IN_V[305] = 2.65499755;  CURVE_OUT_V[305] = 0.0384999642;
    CURVE_IN_V[306] = 2.66370246;  CURVE_OUT_V[306] = 0.036090589;
    CURVE_IN_V[307] = 2.67240737;  CURVE_OUT_V[307] = 0.0337532607;
    CURVE_IN_V[308] = 2.68111228;  CURVE_OUT_V[308] = 0.0314893313;
    CURVE_IN_V[309] = 2.68981719;  CURVE_OUT_V[309] = 0.0293002673;
    CURVE_IN_V[310] = 2.6985221;  CURVE_OUT_V[310] = 0.0271876354;
    CURVE_IN_V[311] = 2.70722701;  CURVE_OUT_V[311] = 0.0251530833;
    CURVE_IN_V[312] = 2.71593192;  CURVE_OUT_V[312] = 0.0231983132;
    CURVE_IN_V[313] = 2.72463683;  CURVE_OUT_V[313] = 0.0213250499;
    CURVE_IN_V[314] = 2.73334174;  CURVE_OUT_V[314] = 0.0195349998;
    CURVE_IN_V[315] = 2.74204665;  CURVE_OUT_V[315] = 0.0178298045;
    CURVE_IN_V[316] = 2.75075156;  CURVE_OUT_V[316] = 0.0162109852;
    CURVE_IN_V[317] = 2.75945647;  CURVE_OUT_V[317] = 0.0146798822;
    CURVE_IN_V[318] = 2.76816138;  CURVE_OUT_V[318] = 0.0132375876;
    CURVE_IN_V[319] = 2.77686629;  CURVE_OUT_V[319] = 0.0118848763;
    CURVE_IN_V[320] = 2.7855712;  CURVE_OUT_V[320] = 0.0106221344;
    CURVE_IN_V[321] = 2.79427611;  CURVE_OUT_V[321] = 0.00944929205;
    CURVE_IN_V[322] = 2.80298102;  CURVE_OUT_V[322] = 0.00836576177;
    CURVE_IN_V[323] = 2.81168593;  CURVE_OUT_V[323] = 0.00737038778;
    CURVE_IN_V[324] = 2.82039084;  CURVE_OUT_V[324] = 0.00646141055;
    CURVE_IN_V[325] = 2.82909575;  CURVE_OUT_V[325] = 0.00563645034;
    CURVE_IN_V[326] = 2.83780066;  CURVE_OUT_V[326] = 0.00489251299;
    CURVE_IN_V[327] = 2.84650557;  CURVE_OUT_V[327] = 0.00422601991;
    CURVE_IN_V[328] = 2.85521048;  CURVE_OUT_V[328] = 0.00363286255;
    CURVE_IN_V[329] = 2.86391539;  CURVE_OUT_V[329] = 0.0031084799;
    CURVE_IN_V[330] = 2.8726203;  CURVE_OUT_V[330] = 0.00264795527;
    CURVE_IN_V[331] = 2.88132521;  CURVE_OUT_V[331] = 0.00224612741;
    CURVE_IN_V[332] = 2.89003012;  CURVE_OUT_V[332] = 0.00189770914;
    CURVE_IN_V[333] = 2.89873503;  CURVE_OUT_V[333] = 0.00159740641;
    CURVE_IN_V[334] = 2.90743994;  CURVE_OUT_V[334] = 0.00134003051;
    CURVE_IN_V[335] = 2.91614485;  CURVE_OUT_V[335] = 0.00112059723;
    CURVE_IN_V[336] = 2.92484976;  CURVE_OUT_V[336] = 0.000934408044;
    CURVE_IN_V[337] = 2.93355467;  CURVE_OUT_V[337] = 0.000777110581;
    CURVE_IN_V[338] = 2.94225958;  CURVE_OUT_V[338] = 0.000644737438;
    CURVE_IN_V[339] = 2.95096449;  CURVE_OUT_V[339] = 0.000533724536;
    CURVE_IN_V[340] = 2.9596694;  CURVE_OUT_V[340] = 0.000440911557;
    CURVE_IN_V[341] = 2.96837431;  CURVE_OUT_V[341] = 0.000363528015;
    CURVE_IN_V[342] = 2.97707922;  CURVE_OUT_V[342] = 0.000299168882;
    CURVE_IN_V[343] = 2.98578413;  CURVE_OUT_V[343] = 0.000245763563;
    CURVE_IN_V[344] = 2.99448904;  CURVE_OUT_V[344] = 0.000201541522;
    CURVE_IN_V[345] = 3.00319395;  CURVE_OUT_V[345] = 0.000164997196;
    CURVE_IN_V[346] = 3.01189886;  CURVE_OUT_V[346] = 0.000134856078;
    CURVE_IN_V[347] = 3.02060377;  CURVE_OUT_V[347] = 0.000110043184;
    CURVE_IN_V[348] = 3.02930868;  CURVE_OUT_V[348] = 8.96545476e-05;
    CURVE_IN_V[349] = 3.03801359;  CURVE_OUT_V[349] = 7.29319736e-05;
    CURVE_IN_V[350] = 3.0467185;  CURVE_OUT_V[350] = 5.92410101e-05;
    CURVE_IN_V[351] = 3.05542341;  CURVE_OUT_V[351] = 4.80519149e-05;
    CURVE_IN_V[352] = 3.06412832;  CURVE_OUT_V[352] = 3.89233263e-05;
    CURVE_IN_V[353] = 3.07283323;  CURVE_OUT_V[353] = 3.14883141e-05;
    CURVE_IN_V[354] = 3.08153814;  CURVE_OUT_V[354] = 2.54425003e-05;
    CURVE_IN_V[355] = 3.09024305;  CURVE_OUT_V[355] = 2.05339628e-05;
    CURVE_IN_V[356] = 3.09894796;  CURVE_OUT_V[356] = 1.65546695e-05;
    CURVE_IN_V[357] = 3.10765287;  CURVE_OUT_V[357] = 1.33332247e-05;
    CURVE_IN_V[358] = 3.11635778;  CURVE_OUT_V[358] = 1.07287376e-05;
    CURVE_IN_V[359] = 3.12506269;  CURVE_OUT_V[359] = 8.62565085e-06;
    CURVE_IN_V[360] = 3.1337676;  CURVE_OUT_V[360] = 6.92939109e-06;
    CURVE_IN_V[361] = 3.14247251;  CURVE_OUT_V[361] = 5.56271997e-06;
    CURVE_IN_V[362] = 3.15117742;  CURVE_OUT_V[362] = 4.46268233e-06;
    CURVE_IN_V[363] = 3.15988233;  CURVE_OUT_V[363] = 3.57806171e-06;
    CURVE_IN_V[364] = 3.16858724;  CURVE_OUT_V[364] = 2.8672654e-06;
    CURVE_IN_V[365] = 3.17729215;  CURVE_OUT_V[365] = 2.29657219e-06;
    CURVE_IN_V[366] = 3.18599706;  CURVE_OUT_V[366] = 1.83868474e-06;
    CURVE_IN_V[367] = 3.19470197;  CURVE_OUT_V[367] = 1.47153738e-06;
    CURVE_IN_V[368] = 3.20340688;  CURVE_OUT_V[368] = 1.17731687e-06;
    CURVE_IN_V[369] = 3.21211179;  CURVE_OUT_V[369] = 9.41660203e-07;
    CURVE_IN_V[370] = 3.2208167;  CURVE_OUT_V[370] = 7.52999141e-07;
    CURVE_IN_V[371] = 3.22952161;  CURVE_OUT_V[371] = 6.02025764e-07;
    CURVE_IN_V[372] = 3.23822652;  CURVE_OUT_V[372] = 4.81257697e-07;
    CURVE_IN_V[373] = 3.24693143;  CURVE_OUT_V[373] = 3.84685067e-07;
    CURVE_IN_V[374] = 3.25563634;  CURVE_OUT_V[374] = 3.07484362e-07;
    CURVE_IN_V[375] = 3.26434125;  CURVE_OUT_V[375] = 2.4578688e-07;
    CURVE_IN_V[376] = 3.27304616;  CURVE_OUT_V[376] = 1.96491638e-07;
    CURVE_IN_V[377] = 3.28175107;  CURVE_OUT_V[377] = 1.571144e-07;
    CURVE_IN_V[378] = 3.29045598;  CURVE_OUT_V[378] = 1.25666011e-07;
    CURVE_IN_V[379] = 3.29916089;  CURVE_OUT_V[379] = 1.00554452e-07;
    CURVE_IN_V[380] = 3.3078658;  CURVE_OUT_V[380] = 8.0506063e-08;
    CURVE_IN_V[381] = 3.31657071;  CURVE_OUT_V[381] = 6.45022534e-08;
    CURVE_IN_V[382] = 3.32527562;  CURVE_OUT_V[382] = 5.17286852e-08;
    CURVE_IN_V[383] = 3.33398053;  CURVE_OUT_V[383] = 4.15345052e-08;
    CURVE_IN_V[384] = 3.34268544;  CURVE_OUT_V[384] = 3.33996609e-08;
    CURVE_IN_V[385] = 3.35139035;  CURVE_OUT_V[385] = 2.69087098e-08;
    CURVE_IN_V[386] = 3.36009526;  CURVE_OUT_V[386] = 2.17298479e-08;
    CURVE_IN_V[387] = 3.36880017;  CURVE_OUT_V[387] = 1.75981207e-08;
    CURVE_IN_V[388] = 3.37750508;  CURVE_OUT_V[388] = 1.43019892e-08;
    CURVE_IN_V[389] = 3.38620999;  CURVE_OUT_V[389] = 1.16725877e-08;
    CURVE_IN_V[390] = 3.3949149;  CURVE_OUT_V[390] = 9.57513205e-09;
    CURVE_IN_V[391] = 3.40361981;  CURVE_OUT_V[391] = 7.90205515e-09;
    CURVE_IN_V[392] = 3.41232472;  CURVE_OUT_V[392] = 6.56751974e-09;
    CURVE_IN_V[393] = 3.42102963;  CURVE_OUT_V[393] = 5.50303466e-09;
    CURVE_IN_V[394] = 3.42973454;  CURVE_OUT_V[394] = 4.65395467e-09;
    CURVE_IN_V[395] = 3.43843945;  CURVE_OUT_V[395] = 3.97668432e-09;
    CURVE_IN_V[396] = 3.44714436;  CURVE_OUT_V[396] = 3.43644629e-09;
    CURVE_IN_V[397] = 3.45584927;  CURVE_OUT_V[397] = 3.00549882e-09;
    CURVE_IN_V[398] = 3.46455418;  CURVE_OUT_V[398] = 2.66171383e-09;
    CURVE_IN_V[399] = 3.47325909;  CURVE_OUT_V[399] = 2.38744218e-09;
    CURVE_IN_V[400] = 3.481964;  CURVE_OUT_V[400] = 2.16860689e-09;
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
//         199.8 fF, is the load on net aout at instance ro_vco/xinv12 of the
//         parent netlist: explicit capacitance 200 fF (cout 200 fF). It was
//         measured in ngspice with those cards alone on the node, the node
//         driven rail to rail and back by a ramp of 209.7 ps 10%-90%, as
//         (charge in on the rise - charge in on the fall) / (2 x swing),
//         which cancels static conduction. Override per instance, e.g.
//         #(.C_LOAD_F(3.996e-13)) for twice the default; 0.0 is the block's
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
//         (1017 ps, the longest edge in the table). The DC transfer is
//         therefore the measured one, while an input ramping toward the
//         threshold keeps postponing the update and the output does not move
//         ahead of its delay.
//
// NOTE 8. Load axis. Measured at 0 fF, 99.9 fF, 199.8 fF, 399.6 fF, 799.2 fF,
//         that is 0, 0.5, 1, 2, 4 times the default: zero is the unloaded
//         deck, and 0.5x to 4x spans a factor of 8 around the default for an
//         instance whose fan-out differs from the one measured. Between
//         points delay and time constant are interpolated linearly in load:
//         predicting each interior point from its neighbours, the worst error
//         is 7.88 ps linear in load and 73 ps linear in log(load). Outside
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
