`timescale 1fs/1fs
// dcc_rnm: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: DEFAULT, no measured input edge: centred on the block's own full-swing output transition (10-90 1063 ps rising, 850.8 ps falling), 0.25x..4x.
// Load: the characterized deck connects CL to the output node (see NOTE 2).
// Supply, ground and body pins are declared but not read (see NOTE 3).
// Time: purely event-driven (10 PWL segments, max deviation 0.477% <= 0.5% of swing, exact T_PD at 50%) (see NOTE 1).

module dcc_rnm(input wreal in_val, output wreal out_val, input wreal in_val_slope, output wreal out_val_slope);

  // A procedure cannot assign a net: the logic writes each <port>__d and an assign drives the port.
  real out_val__d;
  real out_val_slope__d;
  assign out_val = out_val__d;
  assign out_val_slope = out_val_slope__d;

  // Switching point and rails, from the measured static curve (see NOTE 4)
  localparam real V_THRESHOLD = 0.8971316756;      // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 1.799941366;       // V, static curve at the input range end giving the high output
  localparam real V_LOW       = -1.515096299e-06;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 0.8999699256;      // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;              // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 1.44;  // V, 10%-90% of the characterized input range, 0.0..1.8 V

  // Edge timing by input slew (see NOTE 5)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;            // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;   // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 5.31419012e-09;   // s, longest input-event gap read as one ramp (see NOTE 6)
  localparam real T_QUIET_S       = 2.923700253e-10;  // s, settle delay for a change that does not cross (see NOTE 7)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs
  localparam real EPS_SLOPE = 1.0e-6;        // V/s, slope threshold for PWL crossing prediction

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Per-slew tables, set by their initializers and never written (see NOTE 8)
  real SLEW_S      [0:N_SLEW-1] = '{2.127040485e-10, 4.497421439e-10, 9.509362768e-10, 2.010662809e-09, 4.251352096e-09};  // s, input 10%-90% time
  real T_PD_RISE_S [0:N_SLEW-1] = '{3.267510014e-10, 3.30024357e-10, 3.53824961e-10, 4.212489263e-10, 5.418633268e-10};  // s, delay to a rising output
  real T_PD_FALL_S [0:N_SLEW-1] = '{2.34317109e-10, 2.31613284e-10, 2.689898575e-10, 3.475020902e-10, 4.655372016e-10};  // s, delay to a falling output
  real TAU_RISE_S  [0:N_SLEW-1] = '{4.009062171e-11, 4.058621299e-11, 3.992523122e-11, 4.216752478e-11, 5.410574644e-11};  // s, rising output time constant
  real TAU_FALL_S  [0:N_SLEW-1] = '{2.925828307e-11, 2.839999195e-11, 3.017629103e-11, 3.743720942e-11, 5.127702068e-11};  // s, falling output time constant

  // State
  real         in_prev;               // V, input at the previous input event
  real         t_prev_s;              // s, time of the previous input event
  bit          in_above;              // input side of V_THRESHOLD
  bit          edge_active;           // an edge process is running
  bit          slew_reported;         // clamp warning already given
  int unsigned plan_id;               // a running process stops when this moves on (see NOTE 9)
  int unsigned cross_gen;             // cancels stale PWL threshold-crossing predictions
  int unsigned edge_req;              // edges on_input has asked edge_start for
  int unsigned edge_seen;             // edges edge_start has forked
  int unsigned ed_plan;               // the asked edge's plan
  bit          ed_rising;             // its output direction
  real         ed_t0_s;               // s, start of its exponential
  real         ed_tau_s;              // s, its time constant
  int unsigned cross_req;             // crossing predictions on_input has asked cross_start for
  int unsigned cross_seen;            // crossing predictions cross_start has forked
  int unsigned cr_gen;                // the asked prediction's cross_gen
  bit          cr_above;              // the input side it predicts
  real         cr_t_s;                // s, the crossing time it predicts
  real         cr_slope;              // V/s, the input slope it was predicted from
  real         settle_due_fs = -1.0;  // fs, the pending settle; negative: none (see NOTE 7)
  int unsigned settle_plan;           // plan_id when the settle was booked; it is void once plan_id moves on
  real         arm_fs = -1.0;         // fs, when the latest booked tick lands
  int unsigned tick_seq;              // value of the latest booked tick
  int unsigned tick;                  // a delayed nonblocking update moves it at each settle wake
  real CURVE_IN_V  [0:400];           // V, DC sweep input points, uniform (see NOTE 10)
  real CURVE_OUT_V [0:400];           // V, output at each point
  bit  curve_loaded = 1'b0;           // set once load_curve() has filled the table

  // on_input's and settle_wake's working values, at module scope: xezim takes a slow path for block locals.
  real t_now_s, t_now_fs, slope, in_sl, t_cross_s, slew_s, t_pd_s, tau_s, t_wake_fs;
  bit  above, rising, at_thr_cross;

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
      t_pd_s = T_PD_RISE_S[i] + f * (T_PD_RISE_S[i+1] - T_PD_RISE_S[i]);
      tau_s  = TAU_RISE_S[i]  + f * (TAU_RISE_S[i+1]  - TAU_RISE_S[i]);
    end else begin
      t_pd_s = T_PD_FALL_S[i] + f * (T_PD_FALL_S[i+1] - T_PD_FALL_S[i]);
      tau_s  = TAU_FALL_S[i]  + f * (TAU_FALL_S[i+1]  - TAU_FALL_S[i]);
    end
    if (t_pd_s < 0.0) t_pd_s = 0.0;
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
        // Slow input: segment already elapsed before crossing (see NOTE 11).
        if (rising ? (v_nxt > out_val__d) : (v_nxt < out_val__d)) out_val__d = v_nxt;
        continue;
      end
      if (t_seg_s < t_cur_s) begin
        v_now = v_k + dv_k * (t_cur_s - t_seg_s);
        if (rising ? (v_now >= out_val__d) : (v_now <= out_val__d)) begin
          out_val__d = v_now;
          out_val_slope__d = dv_k;
        end else if (rising ? (v_nxt > out_val__d) : (v_nxt < out_val__d)) begin
          out_val_slope__d = (v_nxt - out_val__d) / (t_nxt_s - t_cur_s);
        end
        continue;
      end
      wait_until(t_seg_s);
      if (plan != plan_id) return;
      // Segments never move the output away from v_to (see NOTE 12).
      if (rising ? (v_k >= out_val__d) : (v_k <= out_val__d)) begin
        out_val__d = v_k;
        out_val_slope__d = dv_k;
      end else if (rising ? (v_nxt > out_val__d) : (v_nxt < out_val__d)) begin
        t_cur_s = $realtime / FS_PER_S;
        out_val_slope__d = (t_nxt_s > t_cur_s) ? (v_nxt - out_val__d) / (t_nxt_s - t_cur_s) : 0.0;
      end
    end
    wait_until(t0_s + tau_s * SEG_U[N_SEGMENTS]);
    if (plan != plan_id) return;
    out_val__d = static_curve(in_val);
    out_val_slope__d = 0.0;
    edge_active = 1'b0;
  endtask

  // Schedule a threshold crossing predicted from a non-zero input slope (see NOTE 6).
  task automatic predict_cross(input int unsigned gen, input real t_cross_s,
                               input bit new_above, input real slope_in);
    real slew_s, t_pd_s, tau_s;
    bit  rising;
    wait_until(t_cross_s);
    if (gen != cross_gen || new_above == in_above) return;
    in_above = new_above;
    slew_s = IN_SLEW_SPAN_V / ((slope_in < 0.0) ? -slope_in : slope_in);
    rising = (new_above != INVERTING);
    edge_timing(rising, slew_s, t_pd_s, tau_s);
    plan_id++;
    edge_active = 1'b1;
    out_val_slope__d = 0.0;
    fork run_edge(plan_id, rising, t_cross_s + t_pd_s - tau_s * LN2, tau_s); join_none
  endtask

  // Rest at the operating point: the static curve's value at the present input.
  function automatic void rest_at_operating_point();
    in_above = (in_val > V_THRESHOLD);
    out_val__d = static_curve(in_val);
    out_val_slope__d = 0.0;
  endfunction

  localparam real T_QUIET_FS = real'(longint'(T_QUIET_S * FS_PER_S));  // fs, T_QUIET_S on the time grid

  // Edges and crossing predictions run as forked processes, asked for by on_input, which
  // has no fork of its own so that it compiles (see NOTE 13).
  always begin : edge_start
    wait (edge_req != edge_seen);
    edge_seen = edge_req;
    fork run_edge(ed_plan, ed_rising, ed_t0_s, ed_tau_s); join_none
  end

  always begin : cross_start
    wait (cross_req != cross_seen);
    cross_seen = cross_req;
    fork predict_cross(cr_gen, cr_t_s, cr_above, cr_slope); join_none
  end

  // A nonblocking update in each block a delayed update wakes: xezim then moves
  // that block's writes to the ports in the same time step (sv_style.nba_published).
  bit pub_flush = 1'b0;

  // A change that does not cross V_THRESHOLD: settle on the static curve once the input
  // is quiet. A tick lands at the settle's femtosecond, or earlier and books the next (see NOTE 7).
  always @(tick) begin : settle_wake
    pub_flush <= ~pub_flush;
    t_wake_fs = $realtime;
    if (settle_due_fs == t_wake_fs) begin
      settle_due_fs = -1.0;
      if (settle_plan == plan_id) begin
        out_val__d = static_curve(in_val);
        out_val_slope__d = 0.0;
      end
    end else if (settle_due_fs > t_wake_fs && !(arm_fs > t_wake_fs && arm_fs <= settle_due_fs)) begin
      tick_seq++;
      arm_fs = settle_due_fs;
      tick <= #(longint'(settle_due_fs - t_wake_fs)) tick_seq;
    end
  end

  always @(in_val or in_val_slope) begin : on_input
    // The flush (sv_style.nba_published): without it xezim can drop a second change of
    // this output within one time step from a downstream compiled block's event list.
    pub_flush <= ~pub_flush;
    t_now_fs = $realtime;
    // A settle due now runs before this event is taken, as its process did.
    if (settle_due_fs == t_now_fs) begin
      settle_due_fs = -1.0;
      if (settle_plan == plan_id) begin
        out_val__d = static_curve(in_val);
        out_val_slope__d = 0.0;
      end
    end
    t_now_s = $realtime / FS_PER_S;
    in_sl = in_val_slope;
    above = (in_val > V_THRESHOLD);
    cross_gen++;
    if (t_now_s == 0.0) begin
      // Time zero is the operating point (see NOTE 13).
      rest_at_operating_point();
      if ((!in_above && in_sl > EPS_SLOPE) || (in_above && in_sl < -EPS_SLOPE)) begin
        t_cross_s = t_now_s + (V_THRESHOLD - in_val) / in_sl;
        cr_gen = cross_gen;
        cr_t_s = t_cross_s;
        cr_above = !in_above;
        cr_slope = in_sl;
        cross_req++;
      end
    end else begin
      at_thr_cross = (in_val == V_THRESHOLD) && ((!in_above && in_sl > EPS_SLOPE) || (in_above && in_sl < -EPS_SLOPE));
      if (above != in_above || at_thr_cross) begin
        in_above = at_thr_cross ? (in_sl > 0.0) : above;
        if (at_thr_cross) begin
          t_cross_s = t_now_s;
          slew_s = IN_SLEW_SPAN_V / ((in_sl < 0.0) ? -in_sl : in_sl);
        end else if (t_now_s - t_prev_s <= T_JOIN_S && in_val != in_prev) begin
          slope = (in_val - in_prev) / (t_now_s - t_prev_s);
          t_cross_s = t_prev_s + (V_THRESHOLD - in_prev) / slope;
          slew_s = IN_SLEW_SPAN_V / ((slope < 0.0) ? -slope : slope);
        end else begin
          t_cross_s = t_now_s;
          slew_s = 0.0;
        end
        rising = (in_above != INVERTING);
        edge_timing(rising, slew_s, t_pd_s, tau_s);
        plan_id++;
        edge_active = 1'b1;
        out_val_slope__d = 0.0;
        // The exponential may start before the crossing (see NOTE 11).
        ed_plan = plan_id;
        ed_rising = rising;
        ed_t0_s = t_cross_s + t_pd_s - tau_s * LN2;
        ed_tau_s = tau_s;
        edge_req++;
      end else if ((!in_above && in_sl > EPS_SLOPE) || (in_above && in_sl < -EPS_SLOPE)) begin
        t_cross_s = t_now_s + (V_THRESHOLD - in_val) / in_sl;
        cr_gen = cross_gen;
        cr_t_s = t_cross_s;
        cr_above = !in_above;
        cr_slope = in_sl;
        cross_req++;
      end else if (!edge_active) begin
        plan_id++;
        settle_plan = plan_id;
        settle_due_fs = t_now_fs + T_QUIET_FS;
        if (!(arm_fs > t_now_fs && arm_fs <= settle_due_fs)) begin
          tick_seq++;
          arm_fs = settle_due_fs;
          tick <= #(longint'(T_QUIET_FS)) tick_seq;
        end
      end
    end
    in_prev = in_val;
    t_prev_s = t_now_s;
  end

  // Before the first input event, rest at the operating point.
  initial rest_at_operating_point();

`ifndef SPICE2RNM_NO_ASSERT
  // Checks: input inside the characterized range, output not NaN; each reports once.
  localparam real DOMAIN_LO  = 0.0;
  localparam real DOMAIN_HI  = 1.8;
  localparam real DOMAIN_EPS = 0.0; // exact: the characterization ramps stay inside it
  bit domain_reported = 1'b0;

  always @(in_val) begin : domain_check
    if (!domain_reported && ((in_val >= DOMAIN_LO - DOMAIN_EPS && in_val <= DOMAIN_HI + DOMAIN_EPS) !== 1'b1)) begin
      a_input_domain: assert (in_val >= DOMAIN_LO - DOMAIN_EPS && in_val <= DOMAIN_HI + DOMAIN_EPS)
      else begin
        domain_reported = 1'b1;
        $warning("%m: input %0.6g V is outside the characterized range %0.6g..%0.6g V. static_curve clamps there, so this model keeps running and returns the endpoint value -- it is not extrapolating, and it is no longer evidence. Reported once.",
                 in_val, DOMAIN_LO, DOMAIN_HI);
      end
    end
  end

  bit nan_reported = 1'b0;

  always @(out_val) begin : output_health
    // NaN is the one value that is not equal to itself.
    if (!nan_reported && ((out_val == out_val) !== 1'b1)) begin
      a_output_finite: assert (out_val == out_val)
      else begin
        nan_reported = 1'b1;
        $error("%m: output is NaN -- the input that produced it was NaN. Reported once.");
      end
    end
  end
`endif

  // DC transfer curve table: one (input, output) point per row, volts (see NOTE 10).
  function automatic void load_curve();
    CURVE_IN_V[  0] = 0.0;  CURVE_OUT_V[  0] = 1.799941366;
    CURVE_IN_V[  1] = 0.0045;  CURVE_OUT_V[  1] = 1.799941366;
    CURVE_IN_V[  2] = 0.009;  CURVE_OUT_V[  2] = 1.799941366;
    CURVE_IN_V[  3] = 0.0135;  CURVE_OUT_V[  3] = 1.799941366;
    CURVE_IN_V[  4] = 0.018;  CURVE_OUT_V[  4] = 1.799941366;
    CURVE_IN_V[  5] = 0.0225;  CURVE_OUT_V[  5] = 1.799941366;
    CURVE_IN_V[  6] = 0.027;  CURVE_OUT_V[  6] = 1.799941366;
    CURVE_IN_V[  7] = 0.0315;  CURVE_OUT_V[  7] = 1.799941366;
    CURVE_IN_V[  8] = 0.036;  CURVE_OUT_V[  8] = 1.799941366;
    CURVE_IN_V[  9] = 0.0405;  CURVE_OUT_V[  9] = 1.799941366;
    CURVE_IN_V[ 10] = 0.045;  CURVE_OUT_V[ 10] = 1.799941366;
    CURVE_IN_V[ 11] = 0.0495;  CURVE_OUT_V[ 11] = 1.799941366;
    CURVE_IN_V[ 12] = 0.054;  CURVE_OUT_V[ 12] = 1.799941366;
    CURVE_IN_V[ 13] = 0.0585;  CURVE_OUT_V[ 13] = 1.799941366;
    CURVE_IN_V[ 14] = 0.063;  CURVE_OUT_V[ 14] = 1.799941366;
    CURVE_IN_V[ 15] = 0.0675;  CURVE_OUT_V[ 15] = 1.799941366;
    CURVE_IN_V[ 16] = 0.072;  CURVE_OUT_V[ 16] = 1.799941366;
    CURVE_IN_V[ 17] = 0.0765;  CURVE_OUT_V[ 17] = 1.799941366;
    CURVE_IN_V[ 18] = 0.081;  CURVE_OUT_V[ 18] = 1.799941366;
    CURVE_IN_V[ 19] = 0.0855;  CURVE_OUT_V[ 19] = 1.799941366;
    CURVE_IN_V[ 20] = 0.09;  CURVE_OUT_V[ 20] = 1.799941366;
    CURVE_IN_V[ 21] = 0.0945;  CURVE_OUT_V[ 21] = 1.799941366;
    CURVE_IN_V[ 22] = 0.099;  CURVE_OUT_V[ 22] = 1.799941366;
    CURVE_IN_V[ 23] = 0.1035;  CURVE_OUT_V[ 23] = 1.799941366;
    CURVE_IN_V[ 24] = 0.108;  CURVE_OUT_V[ 24] = 1.799941366;
    CURVE_IN_V[ 25] = 0.1125;  CURVE_OUT_V[ 25] = 1.799941366;
    CURVE_IN_V[ 26] = 0.117;  CURVE_OUT_V[ 26] = 1.799941366;
    CURVE_IN_V[ 27] = 0.1215;  CURVE_OUT_V[ 27] = 1.799941366;
    CURVE_IN_V[ 28] = 0.126;  CURVE_OUT_V[ 28] = 1.799941366;
    CURVE_IN_V[ 29] = 0.1305;  CURVE_OUT_V[ 29] = 1.799941366;
    CURVE_IN_V[ 30] = 0.135;  CURVE_OUT_V[ 30] = 1.799941366;
    CURVE_IN_V[ 31] = 0.1395;  CURVE_OUT_V[ 31] = 1.799941366;
    CURVE_IN_V[ 32] = 0.144;  CURVE_OUT_V[ 32] = 1.799941366;
    CURVE_IN_V[ 33] = 0.1485;  CURVE_OUT_V[ 33] = 1.799941366;
    CURVE_IN_V[ 34] = 0.153;  CURVE_OUT_V[ 34] = 1.799941366;
    CURVE_IN_V[ 35] = 0.1575;  CURVE_OUT_V[ 35] = 1.799941366;
    CURVE_IN_V[ 36] = 0.162;  CURVE_OUT_V[ 36] = 1.799941366;
    CURVE_IN_V[ 37] = 0.1665;  CURVE_OUT_V[ 37] = 1.799941366;
    CURVE_IN_V[ 38] = 0.171;  CURVE_OUT_V[ 38] = 1.799941366;
    CURVE_IN_V[ 39] = 0.1755;  CURVE_OUT_V[ 39] = 1.799941366;
    CURVE_IN_V[ 40] = 0.18;  CURVE_OUT_V[ 40] = 1.799941366;
    CURVE_IN_V[ 41] = 0.1845;  CURVE_OUT_V[ 41] = 1.799941366;
    CURVE_IN_V[ 42] = 0.189;  CURVE_OUT_V[ 42] = 1.799941366;
    CURVE_IN_V[ 43] = 0.1935;  CURVE_OUT_V[ 43] = 1.799941366;
    CURVE_IN_V[ 44] = 0.198;  CURVE_OUT_V[ 44] = 1.799941366;
    CURVE_IN_V[ 45] = 0.2025;  CURVE_OUT_V[ 45] = 1.799941366;
    CURVE_IN_V[ 46] = 0.207;  CURVE_OUT_V[ 46] = 1.799941366;
    CURVE_IN_V[ 47] = 0.2115;  CURVE_OUT_V[ 47] = 1.799941366;
    CURVE_IN_V[ 48] = 0.216;  CURVE_OUT_V[ 48] = 1.799941366;
    CURVE_IN_V[ 49] = 0.2205;  CURVE_OUT_V[ 49] = 1.799941366;
    CURVE_IN_V[ 50] = 0.225;  CURVE_OUT_V[ 50] = 1.799941366;
    CURVE_IN_V[ 51] = 0.2295;  CURVE_OUT_V[ 51] = 1.799941366;
    CURVE_IN_V[ 52] = 0.234;  CURVE_OUT_V[ 52] = 1.799941366;
    CURVE_IN_V[ 53] = 0.2385;  CURVE_OUT_V[ 53] = 1.799941366;
    CURVE_IN_V[ 54] = 0.243;  CURVE_OUT_V[ 54] = 1.799941366;
    CURVE_IN_V[ 55] = 0.2475;  CURVE_OUT_V[ 55] = 1.799941366;
    CURVE_IN_V[ 56] = 0.252;  CURVE_OUT_V[ 56] = 1.799941366;
    CURVE_IN_V[ 57] = 0.2565;  CURVE_OUT_V[ 57] = 1.799941366;
    CURVE_IN_V[ 58] = 0.261;  CURVE_OUT_V[ 58] = 1.799941366;
    CURVE_IN_V[ 59] = 0.2655;  CURVE_OUT_V[ 59] = 1.799941366;
    CURVE_IN_V[ 60] = 0.27;  CURVE_OUT_V[ 60] = 1.799941366;
    CURVE_IN_V[ 61] = 0.2745;  CURVE_OUT_V[ 61] = 1.799941366;
    CURVE_IN_V[ 62] = 0.279;  CURVE_OUT_V[ 62] = 1.799941366;
    CURVE_IN_V[ 63] = 0.2835;  CURVE_OUT_V[ 63] = 1.799941366;
    CURVE_IN_V[ 64] = 0.288;  CURVE_OUT_V[ 64] = 1.799941366;
    CURVE_IN_V[ 65] = 0.2925;  CURVE_OUT_V[ 65] = 1.799941366;
    CURVE_IN_V[ 66] = 0.297;  CURVE_OUT_V[ 66] = 1.799941366;
    CURVE_IN_V[ 67] = 0.3015;  CURVE_OUT_V[ 67] = 1.799941366;
    CURVE_IN_V[ 68] = 0.306;  CURVE_OUT_V[ 68] = 1.799941366;
    CURVE_IN_V[ 69] = 0.3105;  CURVE_OUT_V[ 69] = 1.799941366;
    CURVE_IN_V[ 70] = 0.315;  CURVE_OUT_V[ 70] = 1.799941366;
    CURVE_IN_V[ 71] = 0.3195;  CURVE_OUT_V[ 71] = 1.799941366;
    CURVE_IN_V[ 72] = 0.324;  CURVE_OUT_V[ 72] = 1.799941366;
    CURVE_IN_V[ 73] = 0.3285;  CURVE_OUT_V[ 73] = 1.799941366;
    CURVE_IN_V[ 74] = 0.333;  CURVE_OUT_V[ 74] = 1.799941366;
    CURVE_IN_V[ 75] = 0.3375;  CURVE_OUT_V[ 75] = 1.799941366;
    CURVE_IN_V[ 76] = 0.342;  CURVE_OUT_V[ 76] = 1.799941366;
    CURVE_IN_V[ 77] = 0.3465;  CURVE_OUT_V[ 77] = 1.799941366;
    CURVE_IN_V[ 78] = 0.351;  CURVE_OUT_V[ 78] = 1.799941366;
    CURVE_IN_V[ 79] = 0.3555;  CURVE_OUT_V[ 79] = 1.799941366;
    CURVE_IN_V[ 80] = 0.36;  CURVE_OUT_V[ 80] = 1.799941366;
    CURVE_IN_V[ 81] = 0.3645;  CURVE_OUT_V[ 81] = 1.799941366;
    CURVE_IN_V[ 82] = 0.369;  CURVE_OUT_V[ 82] = 1.799941366;
    CURVE_IN_V[ 83] = 0.3735;  CURVE_OUT_V[ 83] = 1.799941366;
    CURVE_IN_V[ 84] = 0.378;  CURVE_OUT_V[ 84] = 1.799941366;
    CURVE_IN_V[ 85] = 0.3825;  CURVE_OUT_V[ 85] = 1.799941366;
    CURVE_IN_V[ 86] = 0.387;  CURVE_OUT_V[ 86] = 1.799941366;
    CURVE_IN_V[ 87] = 0.3915;  CURVE_OUT_V[ 87] = 1.799941366;
    CURVE_IN_V[ 88] = 0.396;  CURVE_OUT_V[ 88] = 1.799941366;
    CURVE_IN_V[ 89] = 0.4005;  CURVE_OUT_V[ 89] = 1.799941366;
    CURVE_IN_V[ 90] = 0.405;  CURVE_OUT_V[ 90] = 1.799941366;
    CURVE_IN_V[ 91] = 0.4095;  CURVE_OUT_V[ 91] = 1.799941366;
    CURVE_IN_V[ 92] = 0.414;  CURVE_OUT_V[ 92] = 1.799941366;
    CURVE_IN_V[ 93] = 0.4185;  CURVE_OUT_V[ 93] = 1.799941366;
    CURVE_IN_V[ 94] = 0.423;  CURVE_OUT_V[ 94] = 1.799941366;
    CURVE_IN_V[ 95] = 0.4275;  CURVE_OUT_V[ 95] = 1.799941366;
    CURVE_IN_V[ 96] = 0.432;  CURVE_OUT_V[ 96] = 1.799941366;
    CURVE_IN_V[ 97] = 0.4365;  CURVE_OUT_V[ 97] = 1.799941366;
    CURVE_IN_V[ 98] = 0.441;  CURVE_OUT_V[ 98] = 1.799941366;
    CURVE_IN_V[ 99] = 0.4455;  CURVE_OUT_V[ 99] = 1.799941366;
    CURVE_IN_V[100] = 0.45;  CURVE_OUT_V[100] = 1.799941366;
    CURVE_IN_V[101] = 0.4545;  CURVE_OUT_V[101] = 1.799941366;
    CURVE_IN_V[102] = 0.459;  CURVE_OUT_V[102] = 1.799941366;
    CURVE_IN_V[103] = 0.4635;  CURVE_OUT_V[103] = 1.799941366;
    CURVE_IN_V[104] = 0.468;  CURVE_OUT_V[104] = 1.799941366;
    CURVE_IN_V[105] = 0.4725;  CURVE_OUT_V[105] = 1.799941366;
    CURVE_IN_V[106] = 0.477;  CURVE_OUT_V[106] = 1.799941366;
    CURVE_IN_V[107] = 0.4815;  CURVE_OUT_V[107] = 1.799941366;
    CURVE_IN_V[108] = 0.486;  CURVE_OUT_V[108] = 1.799941366;
    CURVE_IN_V[109] = 0.4905;  CURVE_OUT_V[109] = 1.799941366;
    CURVE_IN_V[110] = 0.495;  CURVE_OUT_V[110] = 1.799941366;
    CURVE_IN_V[111] = 0.4995;  CURVE_OUT_V[111] = 1.799941366;
    CURVE_IN_V[112] = 0.504;  CURVE_OUT_V[112] = 1.799941366;
    CURVE_IN_V[113] = 0.5085;  CURVE_OUT_V[113] = 1.799941366;
    CURVE_IN_V[114] = 0.513;  CURVE_OUT_V[114] = 1.799941366;
    CURVE_IN_V[115] = 0.5175;  CURVE_OUT_V[115] = 1.799941366;
    CURVE_IN_V[116] = 0.522;  CURVE_OUT_V[116] = 1.799941366;
    CURVE_IN_V[117] = 0.5265;  CURVE_OUT_V[117] = 1.799941366;
    CURVE_IN_V[118] = 0.531;  CURVE_OUT_V[118] = 1.799941366;
    CURVE_IN_V[119] = 0.5355;  CURVE_OUT_V[119] = 1.799941366;
    CURVE_IN_V[120] = 0.54;  CURVE_OUT_V[120] = 1.799941366;
    CURVE_IN_V[121] = 0.5445;  CURVE_OUT_V[121] = 1.799941366;
    CURVE_IN_V[122] = 0.549;  CURVE_OUT_V[122] = 1.799941366;
    CURVE_IN_V[123] = 0.5535;  CURVE_OUT_V[123] = 1.799941366;
    CURVE_IN_V[124] = 0.558;  CURVE_OUT_V[124] = 1.799941366;
    CURVE_IN_V[125] = 0.5625;  CURVE_OUT_V[125] = 1.799941366;
    CURVE_IN_V[126] = 0.567;  CURVE_OUT_V[126] = 1.799941366;
    CURVE_IN_V[127] = 0.5715;  CURVE_OUT_V[127] = 1.799941366;
    CURVE_IN_V[128] = 0.576;  CURVE_OUT_V[128] = 1.799941366;
    CURVE_IN_V[129] = 0.5805;  CURVE_OUT_V[129] = 1.799941366;
    CURVE_IN_V[130] = 0.585;  CURVE_OUT_V[130] = 1.799941366;
    CURVE_IN_V[131] = 0.5895;  CURVE_OUT_V[131] = 1.799941366;
    CURVE_IN_V[132] = 0.594;  CURVE_OUT_V[132] = 1.799941366;
    CURVE_IN_V[133] = 0.5985;  CURVE_OUT_V[133] = 1.799941366;
    CURVE_IN_V[134] = 0.603;  CURVE_OUT_V[134] = 1.799941366;
    CURVE_IN_V[135] = 0.6075;  CURVE_OUT_V[135] = 1.799941366;
    CURVE_IN_V[136] = 0.612;  CURVE_OUT_V[136] = 1.799941366;
    CURVE_IN_V[137] = 0.6165;  CURVE_OUT_V[137] = 1.799941366;
    CURVE_IN_V[138] = 0.621;  CURVE_OUT_V[138] = 1.799941366;
    CURVE_IN_V[139] = 0.6255;  CURVE_OUT_V[139] = 1.799941366;
    CURVE_IN_V[140] = 0.63;  CURVE_OUT_V[140] = 1.799941366;
    CURVE_IN_V[141] = 0.6345;  CURVE_OUT_V[141] = 1.799941366;
    CURVE_IN_V[142] = 0.639;  CURVE_OUT_V[142] = 1.799941366;
    CURVE_IN_V[143] = 0.6435;  CURVE_OUT_V[143] = 1.799941366;
    CURVE_IN_V[144] = 0.648;  CURVE_OUT_V[144] = 1.799941366;
    CURVE_IN_V[145] = 0.6525;  CURVE_OUT_V[145] = 1.799941366;
    CURVE_IN_V[146] = 0.657;  CURVE_OUT_V[146] = 1.799941366;
    CURVE_IN_V[147] = 0.6615;  CURVE_OUT_V[147] = 1.799941366;
    CURVE_IN_V[148] = 0.666;  CURVE_OUT_V[148] = 1.799941366;
    CURVE_IN_V[149] = 0.6705;  CURVE_OUT_V[149] = 1.799941366;
    CURVE_IN_V[150] = 0.675;  CURVE_OUT_V[150] = 1.799941366;
    CURVE_IN_V[151] = 0.6795;  CURVE_OUT_V[151] = 1.799941366;
    CURVE_IN_V[152] = 0.684;  CURVE_OUT_V[152] = 1.799941366;
    CURVE_IN_V[153] = 0.6885;  CURVE_OUT_V[153] = 1.799941366;
    CURVE_IN_V[154] = 0.693;  CURVE_OUT_V[154] = 1.799941366;
    CURVE_IN_V[155] = 0.6975;  CURVE_OUT_V[155] = 1.799941366;
    CURVE_IN_V[156] = 0.702;  CURVE_OUT_V[156] = 1.799941366;
    CURVE_IN_V[157] = 0.7065;  CURVE_OUT_V[157] = 1.799941366;
    CURVE_IN_V[158] = 0.711;  CURVE_OUT_V[158] = 1.799941366;
    CURVE_IN_V[159] = 0.7155;  CURVE_OUT_V[159] = 1.799941366;
    CURVE_IN_V[160] = 0.72;  CURVE_OUT_V[160] = 1.799941366;
    CURVE_IN_V[161] = 0.7245;  CURVE_OUT_V[161] = 1.799941366;
    CURVE_IN_V[162] = 0.729;  CURVE_OUT_V[162] = 1.799941366;
    CURVE_IN_V[163] = 0.7335;  CURVE_OUT_V[163] = 1.799941366;
    CURVE_IN_V[164] = 0.738;  CURVE_OUT_V[164] = 1.799941366;
    CURVE_IN_V[165] = 0.7425;  CURVE_OUT_V[165] = 1.799941366;
    CURVE_IN_V[166] = 0.747;  CURVE_OUT_V[166] = 1.799941366;
    CURVE_IN_V[167] = 0.7515;  CURVE_OUT_V[167] = 1.799941366;
    CURVE_IN_V[168] = 0.756;  CURVE_OUT_V[168] = 1.799941366;
    CURVE_IN_V[169] = 0.7605;  CURVE_OUT_V[169] = 1.799941366;
    CURVE_IN_V[170] = 0.765;  CURVE_OUT_V[170] = 1.799941366;
    CURVE_IN_V[171] = 0.7695;  CURVE_OUT_V[171] = 1.799941366;
    CURVE_IN_V[172] = 0.774;  CURVE_OUT_V[172] = 1.799941366;
    CURVE_IN_V[173] = 0.7785;  CURVE_OUT_V[173] = 1.799941366;
    CURVE_IN_V[174] = 0.783;  CURVE_OUT_V[174] = 1.799941366;
    CURVE_IN_V[175] = 0.7875;  CURVE_OUT_V[175] = 1.799941366;
    CURVE_IN_V[176] = 0.792;  CURVE_OUT_V[176] = 1.799941366;
    CURVE_IN_V[177] = 0.7965;  CURVE_OUT_V[177] = 1.799941366;
    CURVE_IN_V[178] = 0.801;  CURVE_OUT_V[178] = 1.799941366;
    CURVE_IN_V[179] = 0.8055;  CURVE_OUT_V[179] = 1.799941366;
    CURVE_IN_V[180] = 0.81;  CURVE_OUT_V[180] = 1.799941366;
    CURVE_IN_V[181] = 0.8145;  CURVE_OUT_V[181] = 1.799941366;
    CURVE_IN_V[182] = 0.819;  CURVE_OUT_V[182] = 1.799941366;
    CURVE_IN_V[183] = 0.8235;  CURVE_OUT_V[183] = 1.799941366;
    CURVE_IN_V[184] = 0.828;  CURVE_OUT_V[184] = 1.799941366;
    CURVE_IN_V[185] = 0.8325;  CURVE_OUT_V[185] = 1.799941366;
    CURVE_IN_V[186] = 0.837;  CURVE_OUT_V[186] = 1.799941366;
    CURVE_IN_V[187] = 0.8415;  CURVE_OUT_V[187] = 1.799941366;
    CURVE_IN_V[188] = 0.846;  CURVE_OUT_V[188] = 1.799941366;
    CURVE_IN_V[189] = 0.8505;  CURVE_OUT_V[189] = 1.799941366;
    CURVE_IN_V[190] = 0.855;  CURVE_OUT_V[190] = 1.799941366;
    CURVE_IN_V[191] = 0.8595;  CURVE_OUT_V[191] = 1.799941366;
    CURVE_IN_V[192] = 0.864;  CURVE_OUT_V[192] = 1.799941366;
    CURVE_IN_V[193] = 0.8685;  CURVE_OUT_V[193] = 1.799941366;
    CURVE_IN_V[194] = 0.873;  CURVE_OUT_V[194] = 1.799941366;
    CURVE_IN_V[195] = 0.8775;  CURVE_OUT_V[195] = 1.799941366;
    CURVE_IN_V[196] = 0.882;  CURVE_OUT_V[196] = 1.799941357;
    CURVE_IN_V[197] = 0.8865;  CURVE_OUT_V[197] = 1.799938679;
    CURVE_IN_V[198] = 0.891;  CURVE_OUT_V[198] = 1.799156384;
    CURVE_IN_V[199] = 0.8955;  CURVE_OUT_V[199] = 1.596387345;
    CURVE_IN_V[200] = 0.9;  CURVE_OUT_V[200] = 0.04703841121;
    CURVE_IN_V[201] = 0.9045;  CURVE_OUT_V[201] = 0.0001637485628;
    CURVE_IN_V[202] = 0.909;  CURVE_OUT_V[202] = -9.495516949e-07;
    CURVE_IN_V[203] = 0.9135;  CURVE_OUT_V[203] = -1.513161139e-06;
    CURVE_IN_V[204] = 0.918;  CURVE_OUT_V[204] = -1.515089677e-06;
    CURVE_IN_V[205] = 0.9225;  CURVE_OUT_V[205] = -1.515096276e-06;
    CURVE_IN_V[206] = 0.927;  CURVE_OUT_V[206] = -1.515096299e-06;
    CURVE_IN_V[207] = 0.9315;  CURVE_OUT_V[207] = -1.515096299e-06;
    CURVE_IN_V[208] = 0.936;  CURVE_OUT_V[208] = -1.515096299e-06;
    CURVE_IN_V[209] = 0.9405;  CURVE_OUT_V[209] = -1.515096299e-06;
    CURVE_IN_V[210] = 0.945;  CURVE_OUT_V[210] = -1.515096299e-06;
    CURVE_IN_V[211] = 0.9495;  CURVE_OUT_V[211] = -1.515096299e-06;
    CURVE_IN_V[212] = 0.954;  CURVE_OUT_V[212] = -1.515096299e-06;
    CURVE_IN_V[213] = 0.9585;  CURVE_OUT_V[213] = -1.515096299e-06;
    CURVE_IN_V[214] = 0.963;  CURVE_OUT_V[214] = -1.515096299e-06;
    CURVE_IN_V[215] = 0.9675;  CURVE_OUT_V[215] = -1.515096299e-06;
    CURVE_IN_V[216] = 0.972;  CURVE_OUT_V[216] = -1.515096299e-06;
    CURVE_IN_V[217] = 0.9765;  CURVE_OUT_V[217] = -1.515096299e-06;
    CURVE_IN_V[218] = 0.981;  CURVE_OUT_V[218] = -1.515096299e-06;
    CURVE_IN_V[219] = 0.9855;  CURVE_OUT_V[219] = -1.515096299e-06;
    CURVE_IN_V[220] = 0.99;  CURVE_OUT_V[220] = -1.515096299e-06;
    CURVE_IN_V[221] = 0.9945;  CURVE_OUT_V[221] = -1.515096299e-06;
    CURVE_IN_V[222] = 0.999;  CURVE_OUT_V[222] = -1.515096299e-06;
    CURVE_IN_V[223] = 1.0035;  CURVE_OUT_V[223] = -1.515096299e-06;
    CURVE_IN_V[224] = 1.008;  CURVE_OUT_V[224] = -1.515096299e-06;
    CURVE_IN_V[225] = 1.0125;  CURVE_OUT_V[225] = -1.515096299e-06;
    CURVE_IN_V[226] = 1.017;  CURVE_OUT_V[226] = -1.515096299e-06;
    CURVE_IN_V[227] = 1.0215;  CURVE_OUT_V[227] = -1.515096299e-06;
    CURVE_IN_V[228] = 1.026;  CURVE_OUT_V[228] = -1.515096299e-06;
    CURVE_IN_V[229] = 1.0305;  CURVE_OUT_V[229] = -1.515096299e-06;
    CURVE_IN_V[230] = 1.035;  CURVE_OUT_V[230] = -1.515096299e-06;
    CURVE_IN_V[231] = 1.0395;  CURVE_OUT_V[231] = -1.515096299e-06;
    CURVE_IN_V[232] = 1.044;  CURVE_OUT_V[232] = -1.515096299e-06;
    CURVE_IN_V[233] = 1.0485;  CURVE_OUT_V[233] = -1.515096299e-06;
    CURVE_IN_V[234] = 1.053;  CURVE_OUT_V[234] = -1.515096299e-06;
    CURVE_IN_V[235] = 1.0575;  CURVE_OUT_V[235] = -1.515096299e-06;
    CURVE_IN_V[236] = 1.062;  CURVE_OUT_V[236] = -1.515096299e-06;
    CURVE_IN_V[237] = 1.0665;  CURVE_OUT_V[237] = -1.515096299e-06;
    CURVE_IN_V[238] = 1.071;  CURVE_OUT_V[238] = -1.515096299e-06;
    CURVE_IN_V[239] = 1.0755;  CURVE_OUT_V[239] = -1.515096299e-06;
    CURVE_IN_V[240] = 1.08;  CURVE_OUT_V[240] = -1.515096299e-06;
    CURVE_IN_V[241] = 1.0845;  CURVE_OUT_V[241] = -1.515096299e-06;
    CURVE_IN_V[242] = 1.089;  CURVE_OUT_V[242] = -1.515096299e-06;
    CURVE_IN_V[243] = 1.0935;  CURVE_OUT_V[243] = -1.515096299e-06;
    CURVE_IN_V[244] = 1.098;  CURVE_OUT_V[244] = -1.515096299e-06;
    CURVE_IN_V[245] = 1.1025;  CURVE_OUT_V[245] = -1.515096299e-06;
    CURVE_IN_V[246] = 1.107;  CURVE_OUT_V[246] = -1.515096299e-06;
    CURVE_IN_V[247] = 1.1115;  CURVE_OUT_V[247] = -1.515096299e-06;
    CURVE_IN_V[248] = 1.116;  CURVE_OUT_V[248] = -1.515096299e-06;
    CURVE_IN_V[249] = 1.1205;  CURVE_OUT_V[249] = -1.515096299e-06;
    CURVE_IN_V[250] = 1.125;  CURVE_OUT_V[250] = -1.515096299e-06;
    CURVE_IN_V[251] = 1.1295;  CURVE_OUT_V[251] = -1.515096299e-06;
    CURVE_IN_V[252] = 1.134;  CURVE_OUT_V[252] = -1.515096299e-06;
    CURVE_IN_V[253] = 1.1385;  CURVE_OUT_V[253] = -1.515096299e-06;
    CURVE_IN_V[254] = 1.143;  CURVE_OUT_V[254] = -1.515096299e-06;
    CURVE_IN_V[255] = 1.1475;  CURVE_OUT_V[255] = -1.515096299e-06;
    CURVE_IN_V[256] = 1.152;  CURVE_OUT_V[256] = -1.515096299e-06;
    CURVE_IN_V[257] = 1.1565;  CURVE_OUT_V[257] = -1.515096299e-06;
    CURVE_IN_V[258] = 1.161;  CURVE_OUT_V[258] = -1.515096299e-06;
    CURVE_IN_V[259] = 1.1655;  CURVE_OUT_V[259] = -1.515096299e-06;
    CURVE_IN_V[260] = 1.17;  CURVE_OUT_V[260] = -1.515096299e-06;
    CURVE_IN_V[261] = 1.1745;  CURVE_OUT_V[261] = -1.515096299e-06;
    CURVE_IN_V[262] = 1.179;  CURVE_OUT_V[262] = -1.515096299e-06;
    CURVE_IN_V[263] = 1.1835;  CURVE_OUT_V[263] = -1.515096299e-06;
    CURVE_IN_V[264] = 1.188;  CURVE_OUT_V[264] = -1.515096299e-06;
    CURVE_IN_V[265] = 1.1925;  CURVE_OUT_V[265] = -1.515096299e-06;
    CURVE_IN_V[266] = 1.197;  CURVE_OUT_V[266] = -1.515096299e-06;
    CURVE_IN_V[267] = 1.2015;  CURVE_OUT_V[267] = -1.515096299e-06;
    CURVE_IN_V[268] = 1.206;  CURVE_OUT_V[268] = -1.515096299e-06;
    CURVE_IN_V[269] = 1.2105;  CURVE_OUT_V[269] = -1.515096299e-06;
    CURVE_IN_V[270] = 1.215;  CURVE_OUT_V[270] = -1.515096299e-06;
    CURVE_IN_V[271] = 1.2195;  CURVE_OUT_V[271] = -1.515096299e-06;
    CURVE_IN_V[272] = 1.224;  CURVE_OUT_V[272] = -1.515096299e-06;
    CURVE_IN_V[273] = 1.2285;  CURVE_OUT_V[273] = -1.515096299e-06;
    CURVE_IN_V[274] = 1.233;  CURVE_OUT_V[274] = -1.515096299e-06;
    CURVE_IN_V[275] = 1.2375;  CURVE_OUT_V[275] = -1.515096299e-06;
    CURVE_IN_V[276] = 1.242;  CURVE_OUT_V[276] = -1.515096299e-06;
    CURVE_IN_V[277] = 1.2465;  CURVE_OUT_V[277] = -1.515096299e-06;
    CURVE_IN_V[278] = 1.251;  CURVE_OUT_V[278] = -1.515096299e-06;
    CURVE_IN_V[279] = 1.2555;  CURVE_OUT_V[279] = -1.515096299e-06;
    CURVE_IN_V[280] = 1.26;  CURVE_OUT_V[280] = -1.515096299e-06;
    CURVE_IN_V[281] = 1.2645;  CURVE_OUT_V[281] = -1.515096299e-06;
    CURVE_IN_V[282] = 1.269;  CURVE_OUT_V[282] = -1.515096299e-06;
    CURVE_IN_V[283] = 1.2735;  CURVE_OUT_V[283] = -1.515096299e-06;
    CURVE_IN_V[284] = 1.278;  CURVE_OUT_V[284] = -1.515096299e-06;
    CURVE_IN_V[285] = 1.2825;  CURVE_OUT_V[285] = -1.515096299e-06;
    CURVE_IN_V[286] = 1.287;  CURVE_OUT_V[286] = -1.515096299e-06;
    CURVE_IN_V[287] = 1.2915;  CURVE_OUT_V[287] = -1.515096299e-06;
    CURVE_IN_V[288] = 1.296;  CURVE_OUT_V[288] = -1.515096299e-06;
    CURVE_IN_V[289] = 1.3005;  CURVE_OUT_V[289] = -1.515096299e-06;
    CURVE_IN_V[290] = 1.305;  CURVE_OUT_V[290] = -1.515096299e-06;
    CURVE_IN_V[291] = 1.3095;  CURVE_OUT_V[291] = -1.515096299e-06;
    CURVE_IN_V[292] = 1.314;  CURVE_OUT_V[292] = -1.515096299e-06;
    CURVE_IN_V[293] = 1.3185;  CURVE_OUT_V[293] = -1.515096299e-06;
    CURVE_IN_V[294] = 1.323;  CURVE_OUT_V[294] = -1.515096299e-06;
    CURVE_IN_V[295] = 1.3275;  CURVE_OUT_V[295] = -1.515096299e-06;
    CURVE_IN_V[296] = 1.332;  CURVE_OUT_V[296] = -1.515096299e-06;
    CURVE_IN_V[297] = 1.3365;  CURVE_OUT_V[297] = -1.515096299e-06;
    CURVE_IN_V[298] = 1.341;  CURVE_OUT_V[298] = -1.515096299e-06;
    CURVE_IN_V[299] = 1.3455;  CURVE_OUT_V[299] = -1.515096299e-06;
    CURVE_IN_V[300] = 1.35;  CURVE_OUT_V[300] = -1.515096299e-06;
    CURVE_IN_V[301] = 1.3545;  CURVE_OUT_V[301] = -1.515096299e-06;
    CURVE_IN_V[302] = 1.359;  CURVE_OUT_V[302] = -1.515096299e-06;
    CURVE_IN_V[303] = 1.3635;  CURVE_OUT_V[303] = -1.515096299e-06;
    CURVE_IN_V[304] = 1.368;  CURVE_OUT_V[304] = -1.515096299e-06;
    CURVE_IN_V[305] = 1.3725;  CURVE_OUT_V[305] = -1.515096299e-06;
    CURVE_IN_V[306] = 1.377;  CURVE_OUT_V[306] = -1.515096299e-06;
    CURVE_IN_V[307] = 1.3815;  CURVE_OUT_V[307] = -1.515096299e-06;
    CURVE_IN_V[308] = 1.386;  CURVE_OUT_V[308] = -1.515096299e-06;
    CURVE_IN_V[309] = 1.3905;  CURVE_OUT_V[309] = -1.515096299e-06;
    CURVE_IN_V[310] = 1.395;  CURVE_OUT_V[310] = -1.515096299e-06;
    CURVE_IN_V[311] = 1.3995;  CURVE_OUT_V[311] = -1.515096299e-06;
    CURVE_IN_V[312] = 1.404;  CURVE_OUT_V[312] = -1.515096299e-06;
    CURVE_IN_V[313] = 1.4085;  CURVE_OUT_V[313] = -1.515096299e-06;
    CURVE_IN_V[314] = 1.413;  CURVE_OUT_V[314] = -1.515096299e-06;
    CURVE_IN_V[315] = 1.4175;  CURVE_OUT_V[315] = -1.515096299e-06;
    CURVE_IN_V[316] = 1.422;  CURVE_OUT_V[316] = -1.515096299e-06;
    CURVE_IN_V[317] = 1.4265;  CURVE_OUT_V[317] = -1.515096299e-06;
    CURVE_IN_V[318] = 1.431;  CURVE_OUT_V[318] = -1.515096299e-06;
    CURVE_IN_V[319] = 1.4355;  CURVE_OUT_V[319] = -1.515096299e-06;
    CURVE_IN_V[320] = 1.44;  CURVE_OUT_V[320] = -1.515096299e-06;
    CURVE_IN_V[321] = 1.4445;  CURVE_OUT_V[321] = -1.515096299e-06;
    CURVE_IN_V[322] = 1.449;  CURVE_OUT_V[322] = -1.515096299e-06;
    CURVE_IN_V[323] = 1.4535;  CURVE_OUT_V[323] = -1.515096299e-06;
    CURVE_IN_V[324] = 1.458;  CURVE_OUT_V[324] = -1.515096299e-06;
    CURVE_IN_V[325] = 1.4625;  CURVE_OUT_V[325] = -1.515096299e-06;
    CURVE_IN_V[326] = 1.467;  CURVE_OUT_V[326] = -1.515096299e-06;
    CURVE_IN_V[327] = 1.4715;  CURVE_OUT_V[327] = -1.515096299e-06;
    CURVE_IN_V[328] = 1.476;  CURVE_OUT_V[328] = -1.515096299e-06;
    CURVE_IN_V[329] = 1.4805;  CURVE_OUT_V[329] = -1.515096299e-06;
    CURVE_IN_V[330] = 1.485;  CURVE_OUT_V[330] = -1.515096299e-06;
    CURVE_IN_V[331] = 1.4895;  CURVE_OUT_V[331] = -1.515096299e-06;
    CURVE_IN_V[332] = 1.494;  CURVE_OUT_V[332] = -1.515096299e-06;
    CURVE_IN_V[333] = 1.4985;  CURVE_OUT_V[333] = -1.515096299e-06;
    CURVE_IN_V[334] = 1.503;  CURVE_OUT_V[334] = -1.515096299e-06;
    CURVE_IN_V[335] = 1.5075;  CURVE_OUT_V[335] = -1.515096299e-06;
    CURVE_IN_V[336] = 1.512;  CURVE_OUT_V[336] = -1.515096299e-06;
    CURVE_IN_V[337] = 1.5165;  CURVE_OUT_V[337] = -1.515096299e-06;
    CURVE_IN_V[338] = 1.521;  CURVE_OUT_V[338] = -1.515096299e-06;
    CURVE_IN_V[339] = 1.5255;  CURVE_OUT_V[339] = -1.515096299e-06;
    CURVE_IN_V[340] = 1.53;  CURVE_OUT_V[340] = -1.515096299e-06;
    CURVE_IN_V[341] = 1.5345;  CURVE_OUT_V[341] = -1.515096299e-06;
    CURVE_IN_V[342] = 1.539;  CURVE_OUT_V[342] = -1.515096299e-06;
    CURVE_IN_V[343] = 1.5435;  CURVE_OUT_V[343] = -1.515096299e-06;
    CURVE_IN_V[344] = 1.548;  CURVE_OUT_V[344] = -1.515096299e-06;
    CURVE_IN_V[345] = 1.5525;  CURVE_OUT_V[345] = -1.515096299e-06;
    CURVE_IN_V[346] = 1.557;  CURVE_OUT_V[346] = -1.515096299e-06;
    CURVE_IN_V[347] = 1.5615;  CURVE_OUT_V[347] = -1.515096299e-06;
    CURVE_IN_V[348] = 1.566;  CURVE_OUT_V[348] = -1.515096299e-06;
    CURVE_IN_V[349] = 1.5705;  CURVE_OUT_V[349] = -1.515096299e-06;
    CURVE_IN_V[350] = 1.575;  CURVE_OUT_V[350] = -1.515096299e-06;
    CURVE_IN_V[351] = 1.5795;  CURVE_OUT_V[351] = -1.515096299e-06;
    CURVE_IN_V[352] = 1.584;  CURVE_OUT_V[352] = -1.515096299e-06;
    CURVE_IN_V[353] = 1.5885;  CURVE_OUT_V[353] = -1.515096299e-06;
    CURVE_IN_V[354] = 1.593;  CURVE_OUT_V[354] = -1.515096299e-06;
    CURVE_IN_V[355] = 1.5975;  CURVE_OUT_V[355] = -1.515096299e-06;
    CURVE_IN_V[356] = 1.602;  CURVE_OUT_V[356] = -1.515096299e-06;
    CURVE_IN_V[357] = 1.6065;  CURVE_OUT_V[357] = -1.515096299e-06;
    CURVE_IN_V[358] = 1.611;  CURVE_OUT_V[358] = -1.515096299e-06;
    CURVE_IN_V[359] = 1.6155;  CURVE_OUT_V[359] = -1.515096299e-06;
    CURVE_IN_V[360] = 1.62;  CURVE_OUT_V[360] = -1.515096299e-06;
    CURVE_IN_V[361] = 1.6245;  CURVE_OUT_V[361] = -1.515096299e-06;
    CURVE_IN_V[362] = 1.629;  CURVE_OUT_V[362] = -1.515096299e-06;
    CURVE_IN_V[363] = 1.6335;  CURVE_OUT_V[363] = -1.515096299e-06;
    CURVE_IN_V[364] = 1.638;  CURVE_OUT_V[364] = -1.515096299e-06;
    CURVE_IN_V[365] = 1.6425;  CURVE_OUT_V[365] = -1.515096299e-06;
    CURVE_IN_V[366] = 1.647;  CURVE_OUT_V[366] = -1.515096299e-06;
    CURVE_IN_V[367] = 1.6515;  CURVE_OUT_V[367] = -1.515096299e-06;
    CURVE_IN_V[368] = 1.656;  CURVE_OUT_V[368] = -1.515096299e-06;
    CURVE_IN_V[369] = 1.6605;  CURVE_OUT_V[369] = -1.515096299e-06;
    CURVE_IN_V[370] = 1.665;  CURVE_OUT_V[370] = -1.515096299e-06;
    CURVE_IN_V[371] = 1.6695;  CURVE_OUT_V[371] = -1.515096299e-06;
    CURVE_IN_V[372] = 1.674;  CURVE_OUT_V[372] = -1.515096299e-06;
    CURVE_IN_V[373] = 1.6785;  CURVE_OUT_V[373] = -1.515096299e-06;
    CURVE_IN_V[374] = 1.683;  CURVE_OUT_V[374] = -1.515096299e-06;
    CURVE_IN_V[375] = 1.6875;  CURVE_OUT_V[375] = -1.515096299e-06;
    CURVE_IN_V[376] = 1.692;  CURVE_OUT_V[376] = -1.515096299e-06;
    CURVE_IN_V[377] = 1.6965;  CURVE_OUT_V[377] = -1.515096299e-06;
    CURVE_IN_V[378] = 1.701;  CURVE_OUT_V[378] = -1.515096299e-06;
    CURVE_IN_V[379] = 1.7055;  CURVE_OUT_V[379] = -1.515096299e-06;
    CURVE_IN_V[380] = 1.71;  CURVE_OUT_V[380] = -1.515096299e-06;
    CURVE_IN_V[381] = 1.7145;  CURVE_OUT_V[381] = -1.515096299e-06;
    CURVE_IN_V[382] = 1.719;  CURVE_OUT_V[382] = -1.515096299e-06;
    CURVE_IN_V[383] = 1.7235;  CURVE_OUT_V[383] = -1.515096299e-06;
    CURVE_IN_V[384] = 1.728;  CURVE_OUT_V[384] = -1.515096299e-06;
    CURVE_IN_V[385] = 1.7325;  CURVE_OUT_V[385] = -1.515096299e-06;
    CURVE_IN_V[386] = 1.737;  CURVE_OUT_V[386] = -1.515096299e-06;
    CURVE_IN_V[387] = 1.7415;  CURVE_OUT_V[387] = -1.515096299e-06;
    CURVE_IN_V[388] = 1.746;  CURVE_OUT_V[388] = -1.515096299e-06;
    CURVE_IN_V[389] = 1.7505;  CURVE_OUT_V[389] = -1.515096299e-06;
    CURVE_IN_V[390] = 1.755;  CURVE_OUT_V[390] = -1.515096299e-06;
    CURVE_IN_V[391] = 1.7595;  CURVE_OUT_V[391] = -1.515096299e-06;
    CURVE_IN_V[392] = 1.764;  CURVE_OUT_V[392] = -1.515096299e-06;
    CURVE_IN_V[393] = 1.7685;  CURVE_OUT_V[393] = -1.515096299e-06;
    CURVE_IN_V[394] = 1.773;  CURVE_OUT_V[394] = -1.515096299e-06;
    CURVE_IN_V[395] = 1.7775;  CURVE_OUT_V[395] = -1.515096299e-06;
    CURVE_IN_V[396] = 1.782;  CURVE_OUT_V[396] = -1.515096299e-06;
    CURVE_IN_V[397] = 1.7865;  CURVE_OUT_V[397] = -1.515096299e-06;
    CURVE_IN_V[398] = 1.791;  CURVE_OUT_V[398] = -1.515096299e-06;
    CURVE_IN_V[399] = 1.7955;  CURVE_OUT_V[399] = -1.515096299e-06;
    CURVE_IN_V[400] = 1.8;  CURVE_OUT_V[400] = -1.515096299e-06;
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
//         bound <= 0.008582 V on 1.8 V swing). Knot at 50% sits at (u =
//         ln(2), y = 0.5), so T_PD at the 50% crossing is exact with zero
//         quantization error.
//
// NOTE 2. Load. The characterized deck connects CL to the output node. Delay
//         and time constant depend on the load; a different load needs a new
//         characterization. No parent netlist was given to measure the load
//         in, so this model has no C_LOAD_F parameter.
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
// NOTE 6. Input crossing. The input arrives as events (with optional
//         piecewise-linear slope on in_val_slope). When the slope points
//         toward V_THRESHOLD, the exact crossing time t_cross = t_now +
//         (V_THRESHOLD - in_val) / slope is scheduled immediately so the
//         output edge is placed without waiting for the next input knot; when
//         slope is zero, the crossing time and the slew come from the
//         straight line through the last two events when they are at most
//         T_JOIN_S apart (the slowest characterized ramp); a sampled linear
//         ramp is then reconstructed exactly. A wider gap is a step: the
//         crossing is the current event and the slew is zero, which the table
//         clamps.
//
// NOTE 7. Settling. Each edge ends on static_curve(input), and an input
//         change that does not cross V_THRESHOLD sets the output to
//         static_curve(input) once the input has been quiet for T_QUIET_S
//         (292.4 ps, the longest edge in the table). The DC transfer is
//         therefore the measured one, while an input ramping toward the
//         threshold keeps postponing the update and the output does not move
//         ahead of its delay. The settle is one booked time, settle_due_fs,
//         woken by a delayed nonblocking update of tick for the femtosecond a
//         settle process would have woken at (longint' rounds as a real delay
//         does), and void once a later input event or crossing moves plan_id
//         on. A settle due when an input event arrives runs before that event
//         is taken. Being nonblocking, a settle in a femtosecond with no
//         input event runs after every process due then: a testbench sampling
//         the output in exactly that femtosecond reads the value from before
//         it.
//
// NOTE 8. Table storage. The tables are variables set by their initializers
//         and never written, rather than localparam arrays, because some
//         simulators read real parameter arrays as zero inside an
//         instantiated module.
//
// NOTE 9. Inertial delay. Every crossing starts a new plan and stops any
//         running edge. An input that crosses back before the pending edge
//         completes therefore cancels it, and a pulse shorter than the delay
//         never reaches the output.
//
// NOTE 10. DC transfer table. The measured static curve on 401 points uniform
//          in input volts, interpolated linearly and clamped at the
//          characterized range. It is loaded by static_curve() on first use,
//          so no time-zero ordering between processes is assumed.
//
// NOTE 11. Slow inputs. Where T_PD is shorter than TAU*ln(2) the exponential
//          would start before the crossing; the portion already due is
//          written at the crossing.
//
// NOTE 12. Monotone steps. A segment that would move the output away from the
//          edge's target is skipped, so an edge that starts from a partly
//          moved output continues from where the output is.
//
// NOTE 13. Event-driven. on_input runs at each input event; it has no fork,
//          so it compiles, and hands each edge and crossing prediction to
//          edge_start and cross_start, which fork them as processes
//          (run_edge, predict_cross). Nothing runs between input events
//          except a sleeping edge or crossing predictor, or a booked settle;
//          an edge wakes 11 times. Time zero is the operating point, where
//          the output rests on the static curve with zero slope.
