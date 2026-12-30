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
  localparam real V_LOW       = -1.515094927e-06;  // V, static curve at the input range end giving the low output

  // DC transfer curve
  localparam int  N_CURVE = 4;  // breakpoints, chosen from a 401-point sweep

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 1.44;  // V, 10%-90% of the characterized input range, 0.0..1.8 V

  // Edge timing by input slew (see NOTE 5)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real T_JOIN_S        = 5.314175417e-09;  // s, longest input-event gap read as one ramp (see NOTE 6)
  localparam real T_QUIET_S       = 2.923631201e-10;  // s, settle delay for a change that does not cross (see NOTE 7)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs
  localparam real EPS_SLOPE = 1.0e-6;        // V/s, slope threshold for PWL crossing prediction

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Per-slew tables, set by their initializers and never written (see NOTE 8)
  real SLEW_S      [0:N_SLEW-1] = '{2.127061781e-10, 4.497452099e-10, 9.509397217e-10, 2.01066367e-09, 4.251340334e-09};  // s, input 10%-90% time
  real T_PD_RISE_S [0:N_SLEW-1] = '{3.267509487e-10, 3.300244505e-10, 3.538251825e-10, 4.212489526e-10, 5.41862126e-10};  // s, delay to a rising output
  real T_PD_FALL_S [0:N_SLEW-1] = '{2.343171258e-10, 2.316135952e-10, 2.68990077e-10, 3.475021536e-10, 4.655373823e-10};  // s, delay to a falling output
  real TAU_RISE_S  [0:N_SLEW-1] = '{4.009063451e-11, 4.05861389e-11, 3.992519327e-11, 4.21674988e-11, 5.410446856e-11};  // s, rising output time constant
  real TAU_FALL_S  [0:N_SLEW-1] = '{2.925830239e-11, 2.840008742e-11, 3.01763612e-11, 3.743712321e-11, 5.127715953e-11};  // s, falling output time constant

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
  real CURVE_IN_V  [0:N_CURVE-1];     // V, breakpoint inputs, ascending (see NOTE 10)
  real CURVE_OUT_V [0:N_CURVE-1];     // V, output at each breakpoint
  bit  curve_loaded = 1'b0;           // set once load_curve() has filled the table

  // on_input's and settle_wake's working values, at module scope: xezim takes a slow path for block locals.
  real t_now_s, t_now_fs, slope, in_sl, t_cross_s, slew_s, t_pd_s, tau_s, t_wake_fs;
  bit  above, rising, at_thr_cross;

  // DC transfer curve: linear interpolation between breakpoints, input clamped to the sweep range.
  function automatic real static_curve(input real v_in);
    real frac;
    int  lo, hi, k;
    if (!curve_loaded) load_curve();
    if (v_in <= CURVE_IN_V[0]) return CURVE_OUT_V[0];
    if (v_in >= CURVE_IN_V[N_CURVE-1]) return CURVE_OUT_V[N_CURVE-1];
    lo = 0;
    hi = N_CURVE - 1;
    // Binary search for the interval with CURVE_IN_V[lo] <= v_in < CURVE_IN_V[hi].
    while (hi - lo > 1) begin
      k = (lo + hi) / 2;
      if (v_in < CURVE_IN_V[k]) hi = k;
      else lo = k;
    end
    frac = (v_in - CURVE_IN_V[lo]) / (CURVE_IN_V[hi] - CURVE_IN_V[lo]);
    return CURVE_OUT_V[lo] + frac * (CURVE_OUT_V[hi] - CURVE_OUT_V[lo]);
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
    rising = (!new_above);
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
        rising = (!in_above);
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
  // Characterized input range, V; no margin: exact: the characterization ramps stay inside it.
  localparam real DOMAIN_LO  = 0.0;
  localparam real DOMAIN_HI  = 1.8;
  bit domain_reported = 1'b0;

  always @(in_val) begin : domain_check
    if (!domain_reported && ((in_val >= DOMAIN_LO && in_val <= DOMAIN_HI) !== 1'b1)) begin
      a_input_domain: assert (in_val >= DOMAIN_LO && in_val <= DOMAIN_HI)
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

  // DC transfer curve breakpoints: one (input, output) pair per row, volts (see NOTE 10).
  function automatic void load_curve();
    CURVE_IN_V[0] = 0.0;  CURVE_OUT_V[0] = 1.799941366;
    CURVE_IN_V[1] = 0.8955;  CURVE_OUT_V[1] = 1.596387345;
    CURVE_IN_V[2] = 0.9;  CURVE_OUT_V[2] = 0.04703841121;
    CURVE_IN_V[3] = 1.8;  CURVE_OUT_V[3] = -1.515094927e-06;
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
//         of the same measurement. The stage is inverting, measured from the
//         static curve, so the model holds only that direction's logic: a
//         rising input gives a falling output.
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
// NOTE 10. DC transfer curve. A piecewise-linear curve on N_CURVE = 4
//          breakpoints, chosen at generation time from an ngspice DC sweep of
//          401 points: dense where the curve bends, sparse on the rails.
//          Linear interpolation between breakpoints stays within 0.2066 V of
//          every sweep point, the bound the model card states for the DC
//          table (table_interp: 1.1 x the interpolation error of a uniform
//          401-point table). The actual worst error is 0.2017 V, at 0.891 V
//          input. The end points, the sweep point nearest V_THRESHOLD and the
//          one whose output is nearest V_MID are always breakpoints.
//          static_curve() finds the interval by binary search and clamps the
//          input to the sweep range. The table is loaded by static_curve() on
//          first use, so no time-zero ordering between processes is assumed.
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
