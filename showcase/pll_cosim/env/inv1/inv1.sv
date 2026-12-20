`timescale 1fs/1fs
// inv1: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 335.4 ps rising, 221.9 ps falling), 0.5x..2x.
// Load: C_LOAD_F, default 40.72 fF measured in the parent netlist (see NOTE 2).
// Supply, ground and body pins are declared but not read (see NOTE 3).
// Time: purely event-driven (10 PWL segments, max deviation 0.477% <= 0.5% of swing, exact T_PD at 50%) (see NOTE 1).

module inv1 #(
  parameter real C_LOAD_F = 4.072e-14  // F, output load (see NOTE 1)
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
  localparam real V_THRESHOLD = 1.750096202;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999946;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 4.60053723e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999732;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.825513712;  // V, 10%-90% of the characterized input range, 0.0..3.53189214 V

  // Edge timing by input slew (see NOTE 5)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;            // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;   // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 8.384408639e-10;  // s, longest input-event gap read as one ramp (see NOTE 6)
  localparam real T_QUIET_S       = 9.344539095e-10;  // s, settle delay for a change that does not cross (see NOTE 7)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Load axis (see NOTE 8)
  localparam int  N_LOAD    = 5;  // table entries

  // Slew x load tables, set by their initializers and never written (see NOTE 9)
  real SLEW_S [0:N_SLEW-1] = '{1.109278594e-10, 1.739486571e-10, 2.727730929e-10, 4.27742079e-10, 6.707526911e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 2.036e-14, 4.072e-14, 8.144e-14, 1.629e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.392088783e-11, 3.931681438e-11, 4.544002074e-11, 5.226480173e-11, 5.968944971e-11},
    '{6.640161147e-11, 7.854141908e-11, 9.322170241e-11, 1.102469936e-10, 1.297138391e-10},
    '{9.099181845e-11, 1.063357256e-10, 1.264857447e-10, 1.509292331e-10, 1.793495781e-10},
    '{1.405695587e-10, 1.551869524e-10, 1.791987316e-10, 2.138040071e-10, 2.561080448e-10},
    '{2.404455925e-10, 2.54339093e-10, 2.770653389e-10, 3.142831281e-10, 3.728101484e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.122278247e-11, 4.569023962e-11, 5.141701837e-11, 5.8156766e-11, 6.571981984e-11},
    '{8.943939035e-11, 9.883610435e-11, 1.09989668e-10, 1.248152825e-10, 1.434480574e-10},
    '{1.339920844e-10, 1.430038504e-10, 1.584388316e-10, 1.774206387e-10, 2.022246715e-10},
    '{2.238225113e-10, 2.316263639e-10, 2.457474439e-10, 2.707066042e-10, 3.040134249e-10},
    '{4.039989086e-10, 4.108546826e-10, 4.230215588e-10, 4.446716747e-10, 4.827771935e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.457320279e-11, 3.291244813e-11, 4.48105623e-11, 6.172858286e-11, 8.600557424e-11},
    '{4.41373896e-11, 5.353457393e-11, 6.864405151e-11, 9.098235005e-11, 1.227660506e-10},
    '{6.704489067e-11, 7.339991636e-11, 8.746966829e-11, 1.115170736e-10, 1.472265032e-10},
    '{1.182832067e-10, 1.203870953e-10, 1.28898893e-10, 1.490867665e-10, 1.869254157e-10},
    '{2.248083384e-10, 2.248088456e-10, 2.262036525e-10, 2.363910633e-10, 2.639428802e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.916418996e-11, 3.553578424e-11, 4.602153753e-11, 6.170348717e-11, 8.449868618e-11},
    '{6.927455234e-11, 7.562735999e-11, 8.781308449e-11, 1.050265877e-10, 1.327088101e-10},
    '{1.133654736e-10, 1.171950728e-10, 1.265384628e-10, 1.450077004e-10, 1.7292924e-10},
    '{2.064388941e-10, 2.064885457e-10, 2.110776583e-10, 2.240860975e-10, 2.510759833e-10},
    '{3.930872806e-10, 3.930874138e-10, 3.93087999e-10, 3.969450075e-10, 4.139115674e-10}};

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
  localparam real DOMAIN_HI  = 3.53189214;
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
    CURVE_IN_V[  1] = 0.00882973035;  CURVE_OUT_V[  1] = 3.29999933;
    CURVE_IN_V[  2] = 0.0176594607;  CURVE_OUT_V[  2] = 3.299999161;
    CURVE_IN_V[  3] = 0.02648919105;  CURVE_OUT_V[  3] = 3.299998962;
    CURVE_IN_V[  4] = 0.0353189214;  CURVE_OUT_V[  4] = 3.299998703;
    CURVE_IN_V[  5] = 0.04414865175;  CURVE_OUT_V[  5] = 3.299998384;
    CURVE_IN_V[  6] = 0.0529783821;  CURVE_OUT_V[  6] = 3.299997986;
    CURVE_IN_V[  7] = 0.06180811245;  CURVE_OUT_V[  7] = 3.299997499;
    CURVE_IN_V[  8] = 0.0706378428;  CURVE_OUT_V[  8] = 3.299996892;
    CURVE_IN_V[  9] = 0.07946757315;  CURVE_OUT_V[  9] = 3.299996137;
    CURVE_IN_V[ 10] = 0.0882973035;  CURVE_OUT_V[ 10] = 3.299995203;
    CURVE_IN_V[ 11] = 0.09712703385;  CURVE_OUT_V[ 11] = 3.299994042;
    CURVE_IN_V[ 12] = 0.1059567642;  CURVE_OUT_V[ 12] = 3.299992613;
    CURVE_IN_V[ 13] = 0.1147864946;  CURVE_OUT_V[ 13] = 3.299990848;
    CURVE_IN_V[ 14] = 0.1236162249;  CURVE_OUT_V[ 14] = 3.299988657;
    CURVE_IN_V[ 15] = 0.1324459552;  CURVE_OUT_V[ 15] = 3.299985962;
    CURVE_IN_V[ 16] = 0.1412756856;  CURVE_OUT_V[ 16] = 3.299982644;
    CURVE_IN_V[ 17] = 0.150105416;  CURVE_OUT_V[ 17] = 3.299978556;
    CURVE_IN_V[ 18] = 0.1589351463;  CURVE_OUT_V[ 18] = 3.299973538;
    CURVE_IN_V[ 19] = 0.1677648767;  CURVE_OUT_V[ 19] = 3.299967376;
    CURVE_IN_V[ 20] = 0.176594607;  CURVE_OUT_V[ 20] = 3.299959831;
    CURVE_IN_V[ 21] = 0.1854243373;  CURVE_OUT_V[ 21] = 3.2999506;
    CURVE_IN_V[ 22] = 0.1942540677;  CURVE_OUT_V[ 22] = 3.299939328;
    CURVE_IN_V[ 23] = 0.2030837981;  CURVE_OUT_V[ 23] = 3.299925599;
    CURVE_IN_V[ 24] = 0.2119135284;  CURVE_OUT_V[ 24] = 3.299908886;
    CURVE_IN_V[ 25] = 0.2207432588;  CURVE_OUT_V[ 25] = 3.299888595;
    CURVE_IN_V[ 26] = 0.2295729891;  CURVE_OUT_V[ 26] = 3.29986401;
    CURVE_IN_V[ 27] = 0.2384027195;  CURVE_OUT_V[ 27] = 3.299834275;
    CURVE_IN_V[ 28] = 0.2472324498;  CURVE_OUT_V[ 28] = 3.299798388;
    CURVE_IN_V[ 29] = 0.2560621801;  CURVE_OUT_V[ 29] = 3.29975516;
    CURVE_IN_V[ 30] = 0.2648919105;  CURVE_OUT_V[ 30] = 3.299703214;
    CURVE_IN_V[ 31] = 0.2737216409;  CURVE_OUT_V[ 31] = 3.29964094;
    CURVE_IN_V[ 32] = 0.2825513712;  CURVE_OUT_V[ 32] = 3.29956647;
    CURVE_IN_V[ 33] = 0.2913811016;  CURVE_OUT_V[ 33] = 3.299477652;
    CURVE_IN_V[ 34] = 0.3002108319;  CURVE_OUT_V[ 34] = 3.299372031;
    CURVE_IN_V[ 35] = 0.3090405623;  CURVE_OUT_V[ 35] = 3.299246822;
    CURVE_IN_V[ 36] = 0.3178702926;  CURVE_OUT_V[ 36] = 3.299098917;
    CURVE_IN_V[ 37] = 0.326700023;  CURVE_OUT_V[ 37] = 3.298924899;
    CURVE_IN_V[ 38] = 0.3355297533;  CURVE_OUT_V[ 38] = 3.298721006;
    CURVE_IN_V[ 39] = 0.3443594837;  CURVE_OUT_V[ 39] = 3.298483249;
    CURVE_IN_V[ 40] = 0.353189214;  CURVE_OUT_V[ 40] = 3.298207402;
    CURVE_IN_V[ 41] = 0.3620189444;  CURVE_OUT_V[ 41] = 3.297889136;
    CURVE_IN_V[ 42] = 0.3708486747;  CURVE_OUT_V[ 42] = 3.297524061;
    CURVE_IN_V[ 43] = 0.3796784051;  CURVE_OUT_V[ 43] = 3.297107869;
    CURVE_IN_V[ 44] = 0.3885081354;  CURVE_OUT_V[ 44] = 3.296636432;
    CURVE_IN_V[ 45] = 0.3973378658;  CURVE_OUT_V[ 45] = 3.29610595;
    CURVE_IN_V[ 46] = 0.4061675961;  CURVE_OUT_V[ 46] = 3.295512999;
    CURVE_IN_V[ 47] = 0.4149973265;  CURVE_OUT_V[ 47] = 3.294854698;
    CURVE_IN_V[ 48] = 0.4238270568;  CURVE_OUT_V[ 48] = 3.29412873;
    CURVE_IN_V[ 49] = 0.4326567871;  CURVE_OUT_V[ 49] = 3.293333411;
    CURVE_IN_V[ 50] = 0.4414865175;  CURVE_OUT_V[ 50] = 3.292467711;
    CURVE_IN_V[ 51] = 0.4503162479;  CURVE_OUT_V[ 51] = 3.291531263;
    CURVE_IN_V[ 52] = 0.4591459782;  CURVE_OUT_V[ 52] = 3.2905243;
    CURVE_IN_V[ 53] = 0.4679757086;  CURVE_OUT_V[ 53] = 3.289447634;
    CURVE_IN_V[ 54] = 0.4768054389;  CURVE_OUT_V[ 54] = 3.288302562;
    CURVE_IN_V[ 55] = 0.4856351692;  CURVE_OUT_V[ 55] = 3.287090807;
    CURVE_IN_V[ 56] = 0.4944648996;  CURVE_OUT_V[ 56] = 3.285814446;
    CURVE_IN_V[ 57] = 0.50329463;  CURVE_OUT_V[ 57] = 3.284475775;
    CURVE_IN_V[ 58] = 0.5121243603;  CURVE_OUT_V[ 58] = 3.283077287;
    CURVE_IN_V[ 59] = 0.5209540906;  CURVE_OUT_V[ 59] = 3.281621537;
    CURVE_IN_V[ 60] = 0.529783821;  CURVE_OUT_V[ 60] = 3.280111146;
    CURVE_IN_V[ 61] = 0.5386135513;  CURVE_OUT_V[ 61] = 3.278548659;
    CURVE_IN_V[ 62] = 0.5474432817;  CURVE_OUT_V[ 62] = 3.276936589;
    CURVE_IN_V[ 63] = 0.5562730121;  CURVE_OUT_V[ 63] = 3.275277296;
    CURVE_IN_V[ 64] = 0.5651027424;  CURVE_OUT_V[ 64] = 3.273573021;
    CURVE_IN_V[ 65] = 0.5739324728;  CURVE_OUT_V[ 65] = 3.271825843;
    CURVE_IN_V[ 66] = 0.5827622031;  CURVE_OUT_V[ 66] = 3.270037651;
    CURVE_IN_V[ 67] = 0.5915919335;  CURVE_OUT_V[ 67] = 3.268210184;
    CURVE_IN_V[ 68] = 0.6004216638;  CURVE_OUT_V[ 68] = 3.266344984;
    CURVE_IN_V[ 69] = 0.6092513942;  CURVE_OUT_V[ 69] = 3.26444342;
    CURVE_IN_V[ 70] = 0.6180811245;  CURVE_OUT_V[ 70] = 3.26250669;
    CURVE_IN_V[ 71] = 0.6269108548;  CURVE_OUT_V[ 71] = 3.260535844;
    CURVE_IN_V[ 72] = 0.6357405852;  CURVE_OUT_V[ 72] = 3.258531764;
    CURVE_IN_V[ 73] = 0.6445703155;  CURVE_OUT_V[ 73] = 3.256495204;
    CURVE_IN_V[ 74] = 0.6534000459;  CURVE_OUT_V[ 74] = 3.254426786;
    CURVE_IN_V[ 75] = 0.6622297763;  CURVE_OUT_V[ 75] = 3.252327016;
    CURVE_IN_V[ 76] = 0.6710595066;  CURVE_OUT_V[ 76] = 3.250196291;
    CURVE_IN_V[ 77] = 0.679889237;  CURVE_OUT_V[ 77] = 3.248034899;
    CURVE_IN_V[ 78] = 0.6887189673;  CURVE_OUT_V[ 78] = 3.24584306;
    CURVE_IN_V[ 79] = 0.6975486977;  CURVE_OUT_V[ 79] = 3.243620894;
    CURVE_IN_V[ 80] = 0.706378428;  CURVE_OUT_V[ 80] = 3.241368476;
    CURVE_IN_V[ 81] = 0.7152081584;  CURVE_OUT_V[ 81] = 3.239085796;
    CURVE_IN_V[ 82] = 0.7240378887;  CURVE_OUT_V[ 82] = 3.236772793;
    CURVE_IN_V[ 83] = 0.7328676191;  CURVE_OUT_V[ 83] = 3.234429357;
    CURVE_IN_V[ 84] = 0.7416973494;  CURVE_OUT_V[ 84] = 3.232055322;
    CURVE_IN_V[ 85] = 0.7505270797;  CURVE_OUT_V[ 85] = 3.229650501;
    CURVE_IN_V[ 86] = 0.7593568101;  CURVE_OUT_V[ 86] = 3.227214651;
    CURVE_IN_V[ 87] = 0.7681865405;  CURVE_OUT_V[ 87] = 3.224747506;
    CURVE_IN_V[ 88] = 0.7770162708;  CURVE_OUT_V[ 88] = 3.222248759;
    CURVE_IN_V[ 89] = 0.7858460012;  CURVE_OUT_V[ 89] = 3.219718077;
    CURVE_IN_V[ 90] = 0.7946757315;  CURVE_OUT_V[ 90] = 3.217155114;
    CURVE_IN_V[ 91] = 0.8035054619;  CURVE_OUT_V[ 91] = 3.214559477;
    CURVE_IN_V[ 92] = 0.8123351922;  CURVE_OUT_V[ 92] = 3.211930759;
    CURVE_IN_V[ 93] = 0.8211649226;  CURVE_OUT_V[ 93] = 3.20926853;
    CURVE_IN_V[ 94] = 0.8299946529;  CURVE_OUT_V[ 94] = 3.206572346;
    CURVE_IN_V[ 95] = 0.8388243833;  CURVE_OUT_V[ 95] = 3.203841722;
    CURVE_IN_V[ 96] = 0.8476541136;  CURVE_OUT_V[ 96] = 3.201076169;
    CURVE_IN_V[ 97] = 0.8564838439;  CURVE_OUT_V[ 97] = 3.19827517;
    CURVE_IN_V[ 98] = 0.8653135743;  CURVE_OUT_V[ 98] = 3.195438178;
    CURVE_IN_V[ 99] = 0.8741433047;  CURVE_OUT_V[ 99] = 3.192564643;
    CURVE_IN_V[100] = 0.882973035;  CURVE_OUT_V[100] = 3.189653982;
    CURVE_IN_V[101] = 0.8918027654;  CURVE_OUT_V[101] = 3.186705586;
    CURVE_IN_V[102] = 0.9006324957;  CURVE_OUT_V[102] = 3.183718823;
    CURVE_IN_V[103] = 0.9094622261;  CURVE_OUT_V[103] = 3.180693043;
    CURVE_IN_V[104] = 0.9182919564;  CURVE_OUT_V[104] = 3.177627577;
    CURVE_IN_V[105] = 0.9271216868;  CURVE_OUT_V[105] = 3.174521706;
    CURVE_IN_V[106] = 0.9359514171;  CURVE_OUT_V[106] = 3.17137471;
    CURVE_IN_V[107] = 0.9447811475;  CURVE_OUT_V[107] = 3.168185829;
    CURVE_IN_V[108] = 0.9536108778;  CURVE_OUT_V[108] = 3.164954277;
    CURVE_IN_V[109] = 0.9624406081;  CURVE_OUT_V[109] = 3.161679228;
    CURVE_IN_V[110] = 0.9712703385;  CURVE_OUT_V[110] = 3.158359843;
    CURVE_IN_V[111] = 0.9801000689;  CURVE_OUT_V[111] = 3.154995228;
    CURVE_IN_V[112] = 0.9889297992;  CURVE_OUT_V[112] = 3.151584468;
    CURVE_IN_V[113] = 0.9977595296;  CURVE_OUT_V[113] = 3.148126609;
    CURVE_IN_V[114] = 1.00658926;  CURVE_OUT_V[114] = 3.144620655;
    CURVE_IN_V[115] = 1.01541899;  CURVE_OUT_V[115] = 3.14106557;
    CURVE_IN_V[116] = 1.024248721;  CURVE_OUT_V[116] = 3.137460278;
    CURVE_IN_V[117] = 1.033078451;  CURVE_OUT_V[117] = 3.133803657;
    CURVE_IN_V[118] = 1.041908181;  CURVE_OUT_V[118] = 3.130094544;
    CURVE_IN_V[119] = 1.050737912;  CURVE_OUT_V[119] = 3.126331711;
    CURVE_IN_V[120] = 1.059567642;  CURVE_OUT_V[120] = 3.122513894;
    CURVE_IN_V[121] = 1.068397372;  CURVE_OUT_V[121] = 3.118639759;
    CURVE_IN_V[122] = 1.077227103;  CURVE_OUT_V[122] = 3.114707934;
    CURVE_IN_V[123] = 1.086056833;  CURVE_OUT_V[123] = 3.110716969;
    CURVE_IN_V[124] = 1.094886563;  CURVE_OUT_V[124] = 3.106665357;
    CURVE_IN_V[125] = 1.103716294;  CURVE_OUT_V[125] = 3.102551519;
    CURVE_IN_V[126] = 1.112546024;  CURVE_OUT_V[126] = 3.098373812;
    CURVE_IN_V[127] = 1.121375754;  CURVE_OUT_V[127] = 3.094130503;
    CURVE_IN_V[128] = 1.130205485;  CURVE_OUT_V[128] = 3.089819793;
    CURVE_IN_V[129] = 1.139035215;  CURVE_OUT_V[129] = 3.08543979;
    CURVE_IN_V[130] = 1.147864946;  CURVE_OUT_V[130] = 3.080988508;
    CURVE_IN_V[131] = 1.156694676;  CURVE_OUT_V[131] = 3.076463879;
    CURVE_IN_V[132] = 1.165524406;  CURVE_OUT_V[132] = 3.071863714;
    CURVE_IN_V[133] = 1.174354137;  CURVE_OUT_V[133] = 3.06718572;
    CURVE_IN_V[134] = 1.183183867;  CURVE_OUT_V[134] = 3.062427502;
    CURVE_IN_V[135] = 1.192013597;  CURVE_OUT_V[135] = 3.057586529;
    CURVE_IN_V[136] = 1.200843328;  CURVE_OUT_V[136] = 3.052660134;
    CURVE_IN_V[137] = 1.209673058;  CURVE_OUT_V[137] = 3.047645516;
    CURVE_IN_V[138] = 1.218502788;  CURVE_OUT_V[138] = 3.042539721;
    CURVE_IN_V[139] = 1.227332519;  CURVE_OUT_V[139] = 3.037339632;
    CURVE_IN_V[140] = 1.236162249;  CURVE_OUT_V[140] = 3.032041955;
    CURVE_IN_V[141] = 1.244991979;  CURVE_OUT_V[141] = 3.026643213;
    CURVE_IN_V[142] = 1.25382171;  CURVE_OUT_V[142] = 3.021139727;
    CURVE_IN_V[143] = 1.26265144;  CURVE_OUT_V[143] = 3.015527591;
    CURVE_IN_V[144] = 1.27148117;  CURVE_OUT_V[144] = 3.009802681;
    CURVE_IN_V[145] = 1.280310901;  CURVE_OUT_V[145] = 3.003960601;
    CURVE_IN_V[146] = 1.289140631;  CURVE_OUT_V[146] = 2.997996693;
    CURVE_IN_V[147] = 1.297970361;  CURVE_OUT_V[147] = 2.99190599;
    CURVE_IN_V[148] = 1.306800092;  CURVE_OUT_V[148] = 2.985683195;
    CURVE_IN_V[149] = 1.315629822;  CURVE_OUT_V[149] = 2.979322674;
    CURVE_IN_V[150] = 1.324459553;  CURVE_OUT_V[150] = 2.972818389;
    CURVE_IN_V[151] = 1.333289283;  CURVE_OUT_V[151] = 2.966163876;
    CURVE_IN_V[152] = 1.342119013;  CURVE_OUT_V[152] = 2.959352205;
    CURVE_IN_V[153] = 1.350948744;  CURVE_OUT_V[153] = 2.952375945;
    CURVE_IN_V[154] = 1.359778474;  CURVE_OUT_V[154] = 2.945227086;
    CURVE_IN_V[155] = 1.368608204;  CURVE_OUT_V[155] = 2.937896989;
    CURVE_IN_V[156] = 1.377437935;  CURVE_OUT_V[156] = 2.930376318;
    CURVE_IN_V[157] = 1.386267665;  CURVE_OUT_V[157] = 2.922654965;
    CURVE_IN_V[158] = 1.395097395;  CURVE_OUT_V[158] = 2.914721964;
    CURVE_IN_V[159] = 1.403927126;  CURVE_OUT_V[159] = 2.906565368;
    CURVE_IN_V[160] = 1.412756856;  CURVE_OUT_V[160] = 2.89817213;
    CURVE_IN_V[161] = 1.421586586;  CURVE_OUT_V[161] = 2.889527987;
    CURVE_IN_V[162] = 1.430416317;  CURVE_OUT_V[162] = 2.880617273;
    CURVE_IN_V[163] = 1.439246047;  CURVE_OUT_V[163] = 2.871422713;
    CURVE_IN_V[164] = 1.448075777;  CURVE_OUT_V[164] = 2.861925226;
    CURVE_IN_V[165] = 1.456905508;  CURVE_OUT_V[165] = 2.852103622;
    CURVE_IN_V[166] = 1.465735238;  CURVE_OUT_V[166] = 2.841934274;
    CURVE_IN_V[167] = 1.474564968;  CURVE_OUT_V[167] = 2.831390733;
    CURVE_IN_V[168] = 1.483394699;  CURVE_OUT_V[168] = 2.82044322;
    CURVE_IN_V[169] = 1.492224429;  CURVE_OUT_V[169] = 2.809058028;
    CURVE_IN_V[170] = 1.501054159;  CURVE_OUT_V[170] = 2.797196792;
    CURVE_IN_V[171] = 1.50988389;  CURVE_OUT_V[171] = 2.784815535;
    CURVE_IN_V[172] = 1.51871362;  CURVE_OUT_V[172] = 2.771863489;
    CURVE_IN_V[173] = 1.527543351;  CURVE_OUT_V[173] = 2.758281552;
    CURVE_IN_V[174] = 1.536373081;  CURVE_OUT_V[174] = 2.74400032;
    CURVE_IN_V[175] = 1.545202811;  CURVE_OUT_V[175] = 2.728937442;
    CURVE_IN_V[176] = 1.554032542;  CURVE_OUT_V[176] = 2.71299412;
    CURVE_IN_V[177] = 1.562862272;  CURVE_OUT_V[177] = 2.696050305;
    CURVE_IN_V[178] = 1.571692002;  CURVE_OUT_V[178] = 2.677958048;
    CURVE_IN_V[179] = 1.580521733;  CURVE_OUT_V[179] = 2.658532158;
    CURVE_IN_V[180] = 1.589351463;  CURVE_OUT_V[180] = 2.637536883;
    CURVE_IN_V[181] = 1.598181193;  CURVE_OUT_V[181] = 2.614666865;
    CURVE_IN_V[182] = 1.607010924;  CURVE_OUT_V[182] = 2.589520503;
    CURVE_IN_V[183] = 1.615840654;  CURVE_OUT_V[183] = 2.561565736;
    CURVE_IN_V[184] = 1.624670384;  CURVE_OUT_V[184] = 2.53010812;
    CURVE_IN_V[185] = 1.633500115;  CURVE_OUT_V[185] = 2.494302236;
    CURVE_IN_V[186] = 1.642329845;  CURVE_OUT_V[186] = 2.453300974;
    CURVE_IN_V[187] = 1.651159575;  CURVE_OUT_V[187] = 2.406599381;
    CURVE_IN_V[188] = 1.659989306;  CURVE_OUT_V[188] = 2.354330952;
    CURVE_IN_V[189] = 1.668819036;  CURVE_OUT_V[189] = 2.297147935;
    CURVE_IN_V[190] = 1.677648767;  CURVE_OUT_V[190] = 2.235834454;
    CURVE_IN_V[191] = 1.686478497;  CURVE_OUT_V[191] = 2.171078522;
    CURVE_IN_V[192] = 1.695308227;  CURVE_OUT_V[192] = 2.103460146;
    CURVE_IN_V[193] = 1.704137958;  CURVE_OUT_V[193] = 2.033498151;
    CURVE_IN_V[194] = 1.712967688;  CURVE_OUT_V[194] = 1.961682422;
    CURVE_IN_V[195] = 1.721797418;  CURVE_OUT_V[195] = 1.888488251;
    CURVE_IN_V[196] = 1.730627149;  CURVE_OUT_V[196] = 1.814381588;
    CURVE_IN_V[197] = 1.739456879;  CURVE_OUT_V[197] = 1.739820966;
    CURVE_IN_V[198] = 1.748286609;  CURVE_OUT_V[198] = 1.665258494;
    CURVE_IN_V[199] = 1.75711634;  CURVE_OUT_V[199] = 1.591140504;
    CURVE_IN_V[200] = 1.76594607;  CURVE_OUT_V[200] = 1.51790759;
    CURVE_IN_V[201] = 1.7747758;  CURVE_OUT_V[201] = 1.445993414;
    CURVE_IN_V[202] = 1.783605531;  CURVE_OUT_V[202] = 1.37582158;
    CURVE_IN_V[203] = 1.792435261;  CURVE_OUT_V[203] = 1.307799966;
    CURVE_IN_V[204] = 1.801264991;  CURVE_OUT_V[204] = 1.242312208;
    CURVE_IN_V[205] = 1.810094722;  CURVE_OUT_V[205] = 1.179706556;
    CURVE_IN_V[206] = 1.818924452;  CURVE_OUT_V[206] = 1.120282975;
    CURVE_IN_V[207] = 1.827754182;  CURVE_OUT_V[207] = 1.064280201;
    CURVE_IN_V[208] = 1.836583913;  CURVE_OUT_V[208] = 1.011865105;
    CURVE_IN_V[209] = 1.845413643;  CURVE_OUT_V[209] = 0.963126956;
    CURVE_IN_V[210] = 1.854243374;  CURVE_OUT_V[210] = 0.9180781214;
    CURVE_IN_V[211] = 1.863073104;  CURVE_OUT_V[211] = 0.8766592191;
    CURVE_IN_V[212] = 1.871902834;  CURVE_OUT_V[212] = 0.8387416837;
    CURVE_IN_V[213] = 1.880732565;  CURVE_OUT_V[213] = 0.8041222371;
    CURVE_IN_V[214] = 1.889562295;  CURVE_OUT_V[214] = 0.7725197253;
    CURVE_IN_V[215] = 1.898392025;  CURVE_OUT_V[215] = 0.7435948695;
    CURVE_IN_V[216] = 1.907221756;  CURVE_OUT_V[216] = 0.7169927808;
    CURVE_IN_V[217] = 1.916051486;  CURVE_OUT_V[217] = 0.692383569;
    CURVE_IN_V[218] = 1.924881216;  CURVE_OUT_V[218] = 0.6694831096;
    CURVE_IN_V[219] = 1.933710947;  CURVE_OUT_V[219] = 0.6480559055;
    CURVE_IN_V[220] = 1.942540677;  CURVE_OUT_V[220] = 0.6279093437;
    CURVE_IN_V[221] = 1.951370407;  CURVE_OUT_V[221] = 0.608885854;
    CURVE_IN_V[222] = 1.960200138;  CURVE_OUT_V[222] = 0.5908556935;
    CURVE_IN_V[223] = 1.969029868;  CURVE_OUT_V[223] = 0.5737110722;
    CURVE_IN_V[224] = 1.977859598;  CURVE_OUT_V[224] = 0.5573615777;
    CURVE_IN_V[225] = 1.986689329;  CURVE_OUT_V[225] = 0.5417306591;
    CURVE_IN_V[226] = 1.995519059;  CURVE_OUT_V[226] = 0.5267529247;
    CURVE_IN_V[227] = 2.004348789;  CURVE_OUT_V[227] = 0.51237206;
    CURVE_IN_V[228] = 2.01317852;  CURVE_OUT_V[228] = 0.4985391996;
    CURVE_IN_V[229] = 2.02200825;  CURVE_OUT_V[229] = 0.4852116501;
    CURVE_IN_V[230] = 2.030837981;  CURVE_OUT_V[230] = 0.4723518769;
    CURVE_IN_V[231] = 2.039667711;  CURVE_OUT_V[231] = 0.4599266896;
    CURVE_IN_V[232] = 2.048497441;  CURVE_OUT_V[232] = 0.4479065839;
    CURVE_IN_V[233] = 2.057327172;  CURVE_OUT_V[233] = 0.4362652076;
    CURVE_IN_V[234] = 2.066156902;  CURVE_OUT_V[234] = 0.4249789177;
    CURVE_IN_V[235] = 2.074986632;  CURVE_OUT_V[235] = 0.4140264144;
    CURVE_IN_V[236] = 2.083816363;  CURVE_OUT_V[236] = 0.4033884375;
    CURVE_IN_V[237] = 2.092646093;  CURVE_OUT_V[237] = 0.3930475097;
    CURVE_IN_V[238] = 2.101475823;  CURVE_OUT_V[238] = 0.3829877192;
    CURVE_IN_V[239] = 2.110305554;  CURVE_OUT_V[239] = 0.3731945381;
    CURVE_IN_V[240] = 2.119135284;  CURVE_OUT_V[240] = 0.3636546628;
    CURVE_IN_V[241] = 2.127965014;  CURVE_OUT_V[241] = 0.3543558786;
    CURVE_IN_V[242] = 2.136794745;  CURVE_OUT_V[242] = 0.3452869445;
    CURVE_IN_V[243] = 2.145624475;  CURVE_OUT_V[243] = 0.3364374928;
    CURVE_IN_V[244] = 2.154454205;  CURVE_OUT_V[244] = 0.3277979386;
    CURVE_IN_V[245] = 2.163283936;  CURVE_OUT_V[245] = 0.3193594036;
    CURVE_IN_V[246] = 2.172113666;  CURVE_OUT_V[246] = 0.3111136491;
    CURVE_IN_V[247] = 2.180943396;  CURVE_OUT_V[247] = 0.3030530172;
    CURVE_IN_V[248] = 2.189773127;  CURVE_OUT_V[248] = 0.2951703762;
    CURVE_IN_V[249] = 2.198602857;  CURVE_OUT_V[249] = 0.2874590756;
    CURVE_IN_V[250] = 2.207432588;  CURVE_OUT_V[250] = 0.2799129036;
    CURVE_IN_V[251] = 2.216262318;  CURVE_OUT_V[251] = 0.2725260507;
    CURVE_IN_V[252] = 2.225092048;  CURVE_OUT_V[252] = 0.265293077;
    CURVE_IN_V[253] = 2.233921779;  CURVE_OUT_V[253] = 0.2582088822;
    CURVE_IN_V[254] = 2.242751509;  CURVE_OUT_V[254] = 0.2512686793;
    CURVE_IN_V[255] = 2.251581239;  CURVE_OUT_V[255] = 0.2444679705;
    CURVE_IN_V[256] = 2.26041097;  CURVE_OUT_V[256] = 0.2378025256;
    CURVE_IN_V[257] = 2.2692407;  CURVE_OUT_V[257] = 0.2312683642;
    CURVE_IN_V[258] = 2.27807043;  CURVE_OUT_V[258] = 0.2248617377;
    CURVE_IN_V[259] = 2.286900161;  CURVE_OUT_V[259] = 0.2185791151;
    CURVE_IN_V[260] = 2.295729891;  CURVE_OUT_V[260] = 0.2124171693;
    CURVE_IN_V[261] = 2.304559621;  CURVE_OUT_V[261] = 0.2063727663;
    CURVE_IN_V[262] = 2.313389352;  CURVE_OUT_V[262] = 0.2004429603;
    CURVE_IN_V[263] = 2.322219082;  CURVE_OUT_V[263] = 0.1946249873;
    CURVE_IN_V[264] = 2.331048812;  CURVE_OUT_V[264] = 0.1889162722;
    CURVE_IN_V[265] = 2.339878543;  CURVE_OUT_V[265] = 0.183314444;
    CURVE_IN_V[266] = 2.348708273;  CURVE_OUT_V[266] = 0.177817377;
    CURVE_IN_V[267] = 2.357538003;  CURVE_OUT_V[267] = 0.1724232728;
    CURVE_IN_V[268] = 2.366367734;  CURVE_OUT_V[268] = 0.1671308109;
    CURVE_IN_V[269] = 2.375197464;  CURVE_OUT_V[269] = 0.1619393133;
    CURVE_IN_V[270] = 2.384027195;  CURVE_OUT_V[270] = 0.156848575;
    CURVE_IN_V[271] = 2.392856925;  CURVE_OUT_V[271] = 0.1518578395;
    CURVE_IN_V[272] = 2.401686655;  CURVE_OUT_V[272] = 0.146964603;
    CURVE_IN_V[273] = 2.410516386;  CURVE_OUT_V[273] = 0.1421650541;
    CURVE_IN_V[274] = 2.419346116;  CURVE_OUT_V[274] = 0.1374555813;
    CURVE_IN_V[275] = 2.428175846;  CURVE_OUT_V[275] = 0.1328333944;
    CURVE_IN_V[276] = 2.437005577;  CURVE_OUT_V[276] = 0.1282963651;
    CURVE_IN_V[277] = 2.445835307;  CURVE_OUT_V[277] = 0.1238427781;
    CURVE_IN_V[278] = 2.454665037;  CURVE_OUT_V[278] = 0.119471169;
    CURVE_IN_V[279] = 2.463494768;  CURVE_OUT_V[279] = 0.115180247;
    CURVE_IN_V[280] = 2.472324498;  CURVE_OUT_V[280] = 0.1109688456;
    CURVE_IN_V[281] = 2.481154228;  CURVE_OUT_V[281] = 0.1068359043;
    CURVE_IN_V[282] = 2.489983959;  CURVE_OUT_V[282] = 0.1027804541;
    CURVE_IN_V[283] = 2.498813689;  CURVE_OUT_V[283] = 0.09880161074;
    CURVE_IN_V[284] = 2.507643419;  CURVE_OUT_V[284] = 0.0948985728;
    CURVE_IN_V[285] = 2.51647315;  CURVE_OUT_V[285] = 0.09107061952;
    CURVE_IN_V[286] = 2.52530288;  CURVE_OUT_V[286] = 0.08731711195;
    CURVE_IN_V[287] = 2.53413261;  CURVE_OUT_V[287] = 0.08363749425;
    CURVE_IN_V[288] = 2.542962341;  CURVE_OUT_V[288] = 0.08003129635;
    CURVE_IN_V[289] = 2.551792071;  CURVE_OUT_V[289] = 0.07649813758;
    CURVE_IN_V[290] = 2.560621801;  CURVE_OUT_V[290] = 0.07303773066;
    CURVE_IN_V[291] = 2.569451532;  CURVE_OUT_V[291] = 0.06964988629;
    CURVE_IN_V[292] = 2.578281262;  CURVE_OUT_V[292] = 0.06633451892;
    CURVE_IN_V[293] = 2.587110993;  CURVE_OUT_V[293] = 0.06309165227;
    CURVE_IN_V[294] = 2.595940723;  CURVE_OUT_V[294] = 0.05992142547;
    CURVE_IN_V[295] = 2.604770453;  CURVE_OUT_V[295] = 0.05682409978;
    CURVE_IN_V[296] = 2.613600184;  CURVE_OUT_V[296] = 0.05380006489;
    CURVE_IN_V[297] = 2.622429914;  CURVE_OUT_V[297] = 0.05084984484;
    CURVE_IN_V[298] = 2.631259644;  CURVE_OUT_V[298] = 0.04797410423;
    CURVE_IN_V[299] = 2.640089375;  CURVE_OUT_V[299] = 0.04517365232;
    CURVE_IN_V[300] = 2.648919105;  CURVE_OUT_V[300] = 0.04244944703;
    CURVE_IN_V[301] = 2.657748835;  CURVE_OUT_V[301] = 0.03980259602;
    CURVE_IN_V[302] = 2.666578566;  CURVE_OUT_V[302] = 0.03723435567;
    CURVE_IN_V[303] = 2.675408296;  CURVE_OUT_V[303] = 0.03474612667;
    CURVE_IN_V[304] = 2.684238026;  CURVE_OUT_V[304] = 0.03233944539;
    CURVE_IN_V[305] = 2.693067757;  CURVE_OUT_V[305] = 0.03001597065;
    CURVE_IN_V[306] = 2.701897487;  CURVE_OUT_V[306] = 0.02777746404;
    CURVE_IN_V[307] = 2.710727217;  CURVE_OUT_V[307] = 0.02562576377;
    CURVE_IN_V[308] = 2.719556948;  CURVE_OUT_V[308] = 0.02356275126;
    CURVE_IN_V[309] = 2.728386678;  CURVE_OUT_V[309] = 0.02159030913;
    CURVE_IN_V[310] = 2.737216409;  CURVE_OUT_V[310] = 0.01971027055;
    CURVE_IN_V[311] = 2.746046139;  CURVE_OUT_V[311] = 0.01792436062;
    CURVE_IN_V[312] = 2.754875869;  CURVE_OUT_V[312] = 0.01623412914;
    CURVE_IN_V[313] = 2.7637056;  CURVE_OUT_V[313] = 0.01464087734;
    CURVE_IN_V[314] = 2.77253533;  CURVE_OUT_V[314] = 0.01314557935;
    CURVE_IN_V[315] = 2.78136506;  CURVE_OUT_V[315] = 0.01174880173;
    CURVE_IN_V[316] = 2.790194791;  CURVE_OUT_V[316] = 0.01045062476;
    CURVE_IN_V[317] = 2.799024521;  CURVE_OUT_V[317] = 0.009250569735;
    CURVE_IN_V[318] = 2.807854251;  CURVE_OUT_V[318] = 0.008147536883;
    CURVE_IN_V[319] = 2.816683982;  CURVE_OUT_V[319] = 0.007139759365;
    CURVE_IN_V[320] = 2.825513712;  CURVE_OUT_V[320] = 0.00622477776;
    CURVE_IN_V[321] = 2.834343442;  CURVE_OUT_V[321] = 0.005399439386;
    CURVE_IN_V[322] = 2.843173173;  CURVE_OUT_V[322] = 0.004659924962;
    CURVE_IN_V[323] = 2.852002903;  CURVE_OUT_V[323] = 0.004001803597;
    CURVE_IN_V[324] = 2.860832633;  CURVE_OUT_V[324] = 0.003420114923;
    CURVE_IN_V[325] = 2.869662364;  CURVE_OUT_V[325] = 0.002909474607;
    CURVE_IN_V[326] = 2.878492094;  CURVE_OUT_V[326] = 0.002464197816;
    CURVE_IN_V[327] = 2.887321824;  CURVE_OUT_V[327] = 0.002078432991;
    CURVE_IN_V[328] = 2.896151555;  CURVE_OUT_V[328] = 0.001746297756;
    CURVE_IN_V[329] = 2.904981285;  CURVE_OUT_V[329] = 0.001462008432;
    CURVE_IN_V[330] = 2.913811016;  CURVE_OUT_V[330] = 0.001219995543;
    CURVE_IN_V[331] = 2.922640746;  CURVE_OUT_V[331] = 0.001014999462;
    CURVE_IN_V[332] = 2.931470476;  CURVE_OUT_V[332] = 0.000842142447;
    CURVE_IN_V[333] = 2.940300207;  CURVE_OUT_V[333] = 0.0006969757604;
    CURVE_IN_V[334] = 2.949129937;  CURVE_OUT_V[334] = 0.0005755029918;
    CURVE_IN_V[335] = 2.957959667;  CURVE_OUT_V[335] = 0.0004741823234;
    CURVE_IN_V[336] = 2.966789398;  CURVE_OUT_V[336] = 0.0003899118691;
    CURVE_IN_V[337] = 2.975619128;  CURVE_OUT_V[337] = 0.0003200026084;
    CURVE_IN_V[338] = 2.984448858;  CURVE_OUT_V[338] = 0.0002621433725;
    CURVE_IN_V[339] = 2.993278589;  CURVE_OUT_V[339] = 0.0002143617928;
    CURVE_IN_V[340] = 3.002108319;  CURVE_OUT_V[340] = 0.0001749843181;
    CURVE_IN_V[341] = 3.010938049;  CURVE_OUT_V[341] = 0.0001425975306;
    CURVE_IN_V[342] = 3.01976778;  CURVE_OUT_V[342] = 0.0001160121997;
    CURVE_IN_V[343] = 3.02859751;  CURVE_OUT_V[343] = 9.423082329e-05;
    CURVE_IN_V[344] = 3.03742724;  CURVE_OUT_V[344] = 7.641894579e-05;
    CURVE_IN_V[345] = 3.046256971;  CURVE_OUT_V[345] = 6.188017398e-05;
    CURVE_IN_V[346] = 3.055086701;  CURVE_OUT_V[346] = 5.003464605e-05;
    CURVE_IN_V[347] = 3.063916431;  CURVE_OUT_V[347] = 4.040060278e-05;
    CURVE_IN_V[348] = 3.072746162;  CURVE_OUT_V[348] = 3.257868478e-05;
    CURVE_IN_V[349] = 3.081575892;  CURVE_OUT_V[349] = 2.623859157e-05;
    CURVE_IN_V[350] = 3.090405623;  CURVE_OUT_V[350] = 2.110777296e-05;
    CURVE_IN_V[351] = 3.099235353;  CURVE_OUT_V[351] = 1.696185893e-05;
    CURVE_IN_V[352] = 3.108065083;  CURVE_OUT_V[352] = 1.361657694e-05;
    CURVE_IN_V[353] = 3.116894814;  CURVE_OUT_V[353] = 1.092093866e-05;
    CURVE_IN_V[354] = 3.125724544;  CURVE_OUT_V[354] = 8.751510493e-06;
    CURVE_IN_V[355] = 3.134554274;  CURVE_OUT_V[355] = 7.007608824e-06;
    CURVE_IN_V[356] = 3.143384005;  CURVE_OUT_V[356] = 5.607281671e-06;
    CURVE_IN_V[357] = 3.152213735;  CURVE_OUT_V[357] = 4.48395904e-06;
    CURVE_IN_V[358] = 3.161043465;  CURVE_OUT_V[358] = 3.583669416e-06;
    CURVE_IN_V[359] = 3.169873196;  CURVE_OUT_V[359] = 2.862734061e-06;
    CURVE_IN_V[360] = 3.178702926;  CURVE_OUT_V[360] = 2.285863362e-06;
    CURVE_IN_V[361] = 3.187532656;  CURVE_OUT_V[361] = 1.82458985e-06;
    CURVE_IN_V[362] = 3.196362387;  CURVE_OUT_V[362] = 1.455982337e-06;
    CURVE_IN_V[363] = 3.205192117;  CURVE_OUT_V[363] = 1.16159355e-06;
    CURVE_IN_V[364] = 3.214021847;  CURVE_OUT_V[364] = 9.266012993e-07;
    CURVE_IN_V[365] = 3.222851578;  CURVE_OUT_V[365] = 7.391092249e-07;
    CURVE_IN_V[366] = 3.231681308;  CURVE_OUT_V[366] = 5.895788404e-07;
    CURVE_IN_V[367] = 3.240511038;  CURVE_OUT_V[367] = 4.703691693e-07;
    CURVE_IN_V[368] = 3.249340769;  CURVE_OUT_V[368] = 3.753643197e-07;
    CURVE_IN_V[369] = 3.258170499;  CURVE_OUT_V[369] = 2.99672746e-07;
    CURVE_IN_V[370] = 3.26700023;  CURVE_OUT_V[370] = 2.393847817e-07;
    CURVE_IN_V[371] = 3.27582996;  CURVE_OUT_V[371] = 1.913774436e-07;
    CURVE_IN_V[372] = 3.28465969;  CURVE_OUT_V[372] = 1.531575071e-07;
    CURVE_IN_V[373] = 3.293489421;  CURVE_OUT_V[373] = 1.22735489e-07;
    CURVE_IN_V[374] = 3.302319151;  CURVE_OUT_V[374] = 9.852457097e-08;
    CURVE_IN_V[375] = 3.311148881;  CURVE_OUT_V[375] = 7.925960169e-08;
    CURVE_IN_V[376] = 3.319978612;  CURVE_OUT_V[376] = 6.393225129e-08;
    CURVE_IN_V[377] = 3.328808342;  CURVE_OUT_V[377] = 5.17391307e-08;
    CURVE_IN_V[378] = 3.337638072;  CURVE_OUT_V[378] = 4.204032107e-08;
    CURVE_IN_V[379] = 3.346467803;  CURVE_OUT_V[379] = 3.432624031e-08;
    CURVE_IN_V[380] = 3.355297533;  CURVE_OUT_V[380] = 2.819118945e-08;
    CURVE_IN_V[381] = 3.364127263;  CURVE_OUT_V[381] = 2.331223957e-08;
    CURVE_IN_V[382] = 3.372956994;  CURVE_OUT_V[382] = 1.94323926e-08;
    CURVE_IN_V[383] = 3.381786724;  CURVE_OUT_V[383] = 1.634715339e-08;
    CURVE_IN_V[384] = 3.390616454;  CURVE_OUT_V[384] = 1.389382619e-08;
    CURVE_IN_V[385] = 3.399446185;  CURVE_OUT_V[385] = 1.19429887e-08;
    CURVE_IN_V[386] = 3.408275915;  CURVE_OUT_V[386] = 1.039169865e-08;
    CURVE_IN_V[387] = 3.417105645;  CURVE_OUT_V[387] = 9.158082343e-09;
    CURVE_IN_V[388] = 3.425935376;  CURVE_OUT_V[388] = 8.177031828e-09;
    CURVE_IN_V[389] = 3.434765106;  CURVE_OUT_V[389] = 7.39677274e-09;
    CURVE_IN_V[390] = 3.443594836;  CURVE_OUT_V[390] = 6.776139049e-09;
    CURVE_IN_V[391] = 3.452424567;  CURVE_OUT_V[391] = 6.282399098e-09;
    CURVE_IN_V[392] = 3.461254297;  CURVE_OUT_V[392] = 5.889531493e-09;
    CURVE_IN_V[393] = 3.470084028;  CURVE_OUT_V[393] = 5.576848144e-09;
    CURVE_IN_V[394] = 3.478913758;  CURVE_OUT_V[394] = 5.327903995e-09;
    CURVE_IN_V[395] = 3.487743488;  CURVE_OUT_V[395] = 5.129625542e-09;
    CURVE_IN_V[396] = 3.496573219;  CURVE_OUT_V[396] = 4.971620725e-09;
    CURVE_IN_V[397] = 3.505402949;  CURVE_OUT_V[397] = 4.845629479e-09;
    CURVE_IN_V[398] = 3.514232679;  CURVE_OUT_V[398] = 4.745085908e-09;
    CURVE_IN_V[399] = 3.52306241;  CURVE_OUT_V[399] = 4.664771332e-09;
    CURVE_IN_V[400] = 3.53189214;  CURVE_OUT_V[400] = 4.60053723e-09;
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
//         40.72 fF, is the load on net outm2 at instance ro_vco/xinv11 of the
//         parent netlist: device capacitance 40.72 fF (xinv2 gaincell.out-,
//         xinv3 gaincell.in+, xinv12 inv2.in). It was measured in ngspice
//         with those cards alone on the node, the node driven rail to rail
//         and back by a ramp of 272.8 ps 10%-90%, as (charge in on the rise -
//         charge in on the fall) / (2 x swing), which cancels static
//         conduction. xinv2 (gaincell.out-) also drives this net; the
//         measurement holds its gates at the rail that turns its channels
//         off, so its capacitance is included and its drive is not modelled.
//         Override per instance, e.g. #(.C_LOAD_F(8.144e-14)) for twice the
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
//         (934.5 ps, the longest edge in the table). The DC transfer is
//         therefore the measured one, while an input ramping toward the
//         threshold keeps postponing the update and the output does not move
//         ahead of its delay.
//
// NOTE 8. Load axis. Measured at 0 fF, 20.36 fF, 40.72 fF, 81.44 fF, 162.9
//         fF, that is 0, 0.5, 1, 2, 4 times the default: zero is the unloaded
//         deck, and 0.5x to 4x spans a factor of 8 around the default for an
//         instance whose fan-out differs from the one measured. Between
//         points delay and time constant are interpolated linearly in load:
//         predicting each interior point from its neighbours, the worst error
//         is 12.3 ps linear in load and 48.7 ps linear in log(load). Outside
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
