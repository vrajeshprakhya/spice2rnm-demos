`timescale 1fs/1fs
// inv2: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 193.1 ps rising, 224.7 ps falling), 0.5x..2x.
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
  localparam real V_THRESHOLD = 1.724865232;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999948;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 2.03048117e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999741;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.790944;  // V, 10%-90% of the characterized input range, 0.0..3.48868 V

  // Edge timing by input slew (see NOTE 6)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;            // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;   // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 5.618256961e-10;  // s, longest input-event gap read as one ramp (see NOTE 7)
  localparam real T_QUIET_S       = 1.013486469e-09;  // s, settle delay for a change that does not cross (see NOTE 8)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Load axis (see NOTE 9)
  localparam int  N_LOAD    = 5;  // table entries

  // Load net (see NOTE 4)
  localparam real C_LOAD_DEFAULT_F = 1.996e-13;      // F, C_LOAD_F's default, the measured context load
  localparam real LOAD_ALLOW_S     = 7.8518067e-12;  // s, the load axis's worst interpolation error
  localparam bit  LOAD_LOG_INTERP  = 1'b0;           // the load axis is interpolated in log(load)

  // Slew x load tables, set by their initializers and never written (see NOTE 10)
  real SLEW_S [0:N_SLEW-1] = '{9.653629102e-11, 1.418047743e-10, 2.083008764e-10, 3.059788031e-10, 4.494605569e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 9.98e-14, 1.996e-13, 3.992e-13, 7.984e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.587462942e-11, 4.085660944e-11, 4.647141075e-11, 5.272991361e-11, 5.961745032e-11},
    '{7.877742968e-11, 8.961925807e-11, 1.035855003e-10, 1.201803801e-10, 1.3929781e-10},
    '{1.175669328e-10, 1.278410561e-10, 1.436261648e-10, 1.661829295e-10, 1.932840746e-10},
    '{1.956797558e-10, 2.054200865e-10, 2.203214957e-10, 2.431364141e-10, 2.77931383e-10},
    '{3.523491451e-10, 3.616732498e-10, 3.75803755e-10, 3.973089755e-10, 4.301250162e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.438424637e-11, 4.823334884e-11, 5.318309371e-11, 5.911427797e-11, 6.589904525e-11},
    '{1.125354942e-10, 1.190911457e-10, 1.298546371e-10, 1.427362365e-10, 1.586765507e-10},
    '{1.793917014e-10, 1.851440666e-10, 1.94719622e-10, 2.103952414e-10, 2.322157911e-10},
    '{3.133960896e-10, 3.184935178e-10, 3.268317085e-10, 3.404935476e-10, 3.627311195e-10},
    '{5.815020068e-10, 5.861622177e-10, 5.935559477e-10, 6.05428063e-10, 6.246360853e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.473054493e-11, 3.109558939e-11, 3.998192804e-11, 5.197847729e-11, 6.814843289e-11},
    '{5.786364257e-11, 6.233626088e-11, 7.137069192e-11, 8.675765056e-11, 1.083333705e-10},
    '{9.772531506e-11, 9.936785e-11, 1.047794077e-10, 1.166017132e-10, 1.383403901e-10},
    '{1.810562354e-10, 1.810562524e-10, 1.818069244e-10, 1.873229034e-10, 2.014937879e-10},
    '{3.477183376e-10, 3.47718326e-10, 3.477184034e-10, 3.477192785e-10, 3.513560036e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.034621193e-11, 3.538004543e-11, 4.262631842e-11, 5.345978339e-11, 6.861057765e-11},
    '{9.257175141e-11, 9.538665125e-11, 1.015405336e-10, 1.129347728e-10, 1.305284446e-10},
    '{1.614745941e-10, 1.615262929e-10, 1.645591339e-10, 1.723415404e-10, 1.875549377e-10},
    '{2.99839869e-10, 2.998399642e-10, 2.998403636e-10, 3.016641733e-10, 3.104232369e-10},
    '{5.765708683e-10, 5.765708352e-10, 5.765709738e-10, 5.765714701e-10, 5.766451997e-10}};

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
  int unsigned in_moves;                // input events, counted as they arrive
  int unsigned in_moves_seen;           // input events edge_event has taken
  real         plan_due_fs = -1.0;      // fs, the pending edge step or settle; negative: none (see NOTE 11)
  bit [1:0]    plan_zero;               // booked with zero delay: 1 in this run, 2 before it
  bit          wake_settle;             // the pending wake settles; clear: it steps the edge
  int          e_j;                     // edge: segment the wake starts; N_SEGMENTS: the edge's end
  bit          e_resume;                // edge: the wake ends a wait; clear: the edge starts
  bit          e_rising;                // edge: output direction
  real         e_t0_s;                  // s, edge: start of the exponential
  real         e_tau_s;                 // s, edge: its time constant
  real         arm_fs = -1.0;           // fs, when the latest booked tick lands
  int unsigned tick_seq;                // value of the latest booked tick
  int unsigned tick;                    // a delayed nonblocking update moves it at each wake
  real CURVE_IN_V  [0:400];             // V, DC sweep input points, uniform (see NOTE 12)
  real CURVE_OUT_V [0:400];             // V, output at each point
  bit  curve_loaded = 1'b0;             // set once load_curve() has filled the table

  // edge_event's working values, at module scope: xezim takes a slow path for block locals.
  real    t_now_s, slope, t_cross_s, slew_s, t_pd_s, tau_s;
  bit     above, rising;
  real    t_now_fs, t_seg_s, t_nxt_s, t_cur_s, v_from, v_to, v_k, v_nxt, v_now, dv_k, dt_s;
  longint d_fs;
  int     j;
  bit     in_new, busy, wrote, again, booked, plan_now;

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

  // Rest at the operating point: the static curve's value at the present input.
  function automatic void rest_at_operating_point();
    if (!rows_ready) pick_load_rows();
    in_above = (in_v > V_THRESHOLD);
    out_v__d = static_curve(in_v);
  endfunction

  localparam real T_QUIET_FS = real'(longint'(T_QUIET_S * FS_PER_S));  // fs, T_QUIET_S on the time grid

  always @(in_v) in_moves++;

  // A nonblocking update in each block a delayed update wakes: xezim then moves
  // that block's writes to the ports in the same time step (sv_style.nba_published).
  bit pub_flush = 1'b0;

  // Input events and booked wakes, in the order the processes this replaces kept: a wake due
  // now, the input event, an edge it started; a zero-delay wait or a step after one that wrote
  // the output runs in the next run.
  always @(in_moves or tick) begin : edge_event
    pub_flush <= ~pub_flush;
    t_now_fs = $realtime;
    if (plan_zero == 2'd1) plan_zero = 2'd2;
    wrote = 1'b0;
    again = 1'b0;
    busy = 1'b1;
    while (busy) begin
      in_new = (in_moves != in_moves_seen);
      plan_now = (plan_due_fs == t_now_fs) && (plan_zero == 2'd0 || (plan_zero == 2'd2 && !in_new));
      if (wrote && (plan_now || in_new)) begin
        busy = 1'b0;
        again = 1'b1;
      end else if (plan_now) begin
        wrote = 1'b1;
        plan_due_fs = -1.0;
        if (wake_settle) begin
          out_v__d = static_curve(in_v);
        end else begin
          // One output edge: N_SEGMENTS PWL segments crossing V_MID at e_t0_s + e_tau_s*LN2.
          v_from = e_rising ? V_LOW : V_HIGH;
          v_to   = e_rising ? V_HIGH : V_LOW;
          j = e_j;
          booked = 1'b0;
          if (e_resume && j < N_SEGMENTS) begin
            v_k = v_from + (v_to - v_from) * SEG_Y[j];
            if (e_rising ? (v_k >= out_v__d) : (v_k <= out_v__d)) out_v__d = v_k;
            j++;
          end
          while (j < N_SEGMENTS && !booked) begin
            t_seg_s = e_t0_s + e_tau_s * SEG_U[j];
            t_nxt_s = e_t0_s + e_tau_s * SEG_U[j+1];
            v_k     = v_from + (v_to - v_from) * SEG_Y[j];
            v_nxt   = v_from + (v_to - v_from) * SEG_Y[j+1];
            dv_k    = (t_nxt_s > t_seg_s) ? (v_nxt - v_k) / (t_nxt_s - t_seg_s) : 0.0;
            t_cur_s = $realtime / FS_PER_S;
            if (t_nxt_s <= t_cur_s) begin
              // Slow input: segment already elapsed before crossing (see NOTE 13).
              if (e_rising ? (v_nxt > out_v__d) : (v_nxt < out_v__d)) out_v__d = v_nxt;
              j++;
            end else if (t_seg_s < t_cur_s) begin
              v_now = v_k + dv_k * (t_cur_s - t_seg_s);
              if (e_rising ? (v_now >= out_v__d) : (v_now <= out_v__d)) out_v__d = v_now;
              j++;
            end else begin
              dt_s = t_seg_s - $realtime / FS_PER_S;
              d_fs = (dt_s > 0.0) ? longint'(dt_s * FS_PER_S) : 0;
              if (dt_s > 0.0) begin
                booked = 1'b1;
              end else begin
                // Segments never move the output away from v_to (see NOTE 14).
                if (e_rising ? (v_k >= out_v__d) : (v_k <= out_v__d)) out_v__d = v_k;
                j++;
              end
            end
          end
          if (!booked && !(e_resume && e_j == N_SEGMENTS)) begin
            dt_s = (e_t0_s + e_tau_s * SEG_U[N_SEGMENTS]) - $realtime / FS_PER_S;
            d_fs = (dt_s > 0.0) ? longint'(dt_s * FS_PER_S) : 0;
            booked = (dt_s > 0.0);
          end
          if (booked) begin
            e_j = j;
            e_resume = 1'b1;
            plan_due_fs = t_now_fs + d_fs;
            plan_zero = (d_fs == 0) ? 2'd1 : 2'd0;
          end else begin
            out_v__d = static_curve(in_v);
            edge_active = 1'b0;
          end
        end
      end else if (in_new) begin
        in_moves_seen = in_moves;
        t_now_s = $realtime / FS_PER_S;
        above = (in_v > V_THRESHOLD);
        if (t_now_s == 0.0) begin
          // Time zero is the operating point (see NOTE 15).
          rest_at_operating_point();
          wrote = 1'b1;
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
          edge_active = 1'b1;
          // The exponential may start before the crossing (see NOTE 13).
          e_rising = rising;
          e_t0_s = t_cross_s + t_pd_s - tau_s * LN2;
          e_tau_s = tau_s;
          e_j = 0;
          e_resume = 1'b0;
          wake_settle = 1'b0;
          plan_due_fs = t_now_fs;
          plan_zero = 2'd0;
        end else if (!edge_active) begin
          wake_settle = 1'b1;
          plan_due_fs = t_now_fs + T_QUIET_FS;
          plan_zero = 2'd0;
        end
        in_prev = in_v;
        t_prev_s = t_now_s;
      end else begin
        busy = 1'b0;
      end
    end
    // Book a tick for the pending wake, unless one already lands by then.
    if (again || plan_due_fs == t_now_fs) begin
      tick_seq++;
      tick <= tick_seq;
    end else if (plan_due_fs > t_now_fs && !(arm_fs > t_now_fs && arm_fs <= plan_due_fs)) begin
      tick_seq++;
      arm_fs = plan_due_fs;
      tick <= #(longint'(plan_due_fs - t_now_fs)) tick_seq;
    end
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
  localparam real DOMAIN_HI  = 3.48868;
  localparam real DOMAIN_EPS = 0.0; // exact: the characterization ramps stay inside it
  bit domain_reported = 1'b0;

  always @(in_v) begin : domain_check
    if (!domain_reported && ((in_v >= DOMAIN_LO - DOMAIN_EPS && in_v <= DOMAIN_HI + DOMAIN_EPS) !== 1'b1)) begin
      a_input_domain: assert (in_v >= DOMAIN_LO - DOMAIN_EPS && in_v <= DOMAIN_HI + DOMAIN_EPS)
      else begin
        domain_reported = 1'b1;
        $warning("%m: input %0.6g V is outside the characterized range %0.6g..%0.6g V. static_curve clamps there, so this model keeps running and returns the endpoint value -- it is not extrapolating, and it is no longer evidence. Reported once.",
                 in_v, DOMAIN_LO, DOMAIN_HI);
      end
    end
  end

  bit nan_reported = 1'b0;

  always @(out_v) begin : output_health
    // NaN is the one value that is not equal to itself.
    if (!nan_reported && ((out_v == out_v) !== 1'b1)) begin
      a_output_finite: assert (out_v == out_v)
      else begin
        nan_reported = 1'b1;
        $error("%m: output is NaN -- the input that produced it was NaN. Reported once.");
      end
    end
  end
`endif

  // DC transfer curve table: one (input, output) point per row, volts (see NOTE 12).
  function automatic void load_curve();
    CURVE_IN_V[  0] = 0.0;  CURVE_OUT_V[  0] = 3.29999948;
    CURVE_IN_V[  1] = 0.0087217;  CURVE_OUT_V[  1] = 3.29999936;
    CURVE_IN_V[  2] = 0.0174434;  CURVE_OUT_V[  2] = 3.2999992;
    CURVE_IN_V[  3] = 0.0261651;  CURVE_OUT_V[  3] = 3.29999901;
    CURVE_IN_V[  4] = 0.0348868;  CURVE_OUT_V[  4] = 3.29999877;
    CURVE_IN_V[  5] = 0.0436085;  CURVE_OUT_V[  5] = 3.29999847;
    CURVE_IN_V[  6] = 0.0523302;  CURVE_OUT_V[  6] = 3.2999981;
    CURVE_IN_V[  7] = 0.0610519;  CURVE_OUT_V[  7] = 3.29999764;
    CURVE_IN_V[  8] = 0.0697736;  CURVE_OUT_V[  8] = 3.29999708;
    CURVE_IN_V[  9] = 0.0784953;  CURVE_OUT_V[  9] = 3.29999638;
    CURVE_IN_V[ 10] = 0.087217;  CURVE_OUT_V[ 10] = 3.29999551;
    CURVE_IN_V[ 11] = 0.0959387;  CURVE_OUT_V[ 11] = 3.29999444;
    CURVE_IN_V[ 12] = 0.1046604;  CURVE_OUT_V[ 12] = 3.29999312;
    CURVE_IN_V[ 13] = 0.1133821;  CURVE_OUT_V[ 13] = 3.29999149;
    CURVE_IN_V[ 14] = 0.1221038;  CURVE_OUT_V[ 14] = 3.29998948;
    CURVE_IN_V[ 15] = 0.1308255;  CURVE_OUT_V[ 15] = 3.29998701;
    CURVE_IN_V[ 16] = 0.1395472;  CURVE_OUT_V[ 16] = 3.29998396;
    CURVE_IN_V[ 17] = 0.1482689;  CURVE_OUT_V[ 17] = 3.29998023;
    CURVE_IN_V[ 18] = 0.1569906;  CURVE_OUT_V[ 18] = 3.29997564;
    CURVE_IN_V[ 19] = 0.1657123;  CURVE_OUT_V[ 19] = 3.29997003;
    CURVE_IN_V[ 20] = 0.174434;  CURVE_OUT_V[ 20] = 3.29996316;
    CURVE_IN_V[ 21] = 0.1831557;  CURVE_OUT_V[ 21] = 3.29995477;
    CURVE_IN_V[ 22] = 0.1918774;  CURVE_OUT_V[ 22] = 3.29994454;
    CURVE_IN_V[ 23] = 0.2005991;  CURVE_OUT_V[ 23] = 3.29993208;
    CURVE_IN_V[ 24] = 0.2093208;  CURVE_OUT_V[ 24] = 3.29991695;
    CURVE_IN_V[ 25] = 0.2180425;  CURVE_OUT_V[ 25] = 3.29989859;
    CURVE_IN_V[ 26] = 0.2267642;  CURVE_OUT_V[ 26] = 3.29987635;
    CURVE_IN_V[ 27] = 0.2354859;  CURVE_OUT_V[ 27] = 3.29984948;
    CURVE_IN_V[ 28] = 0.2442076;  CURVE_OUT_V[ 28] = 3.29981707;
    CURVE_IN_V[ 29] = 0.2529293;  CURVE_OUT_V[ 29] = 3.29977806;
    CURVE_IN_V[ 30] = 0.261651;  CURVE_OUT_V[ 30] = 3.2997312;
    CURVE_IN_V[ 31] = 0.2703727;  CURVE_OUT_V[ 31] = 3.29967504;
    CURVE_IN_V[ 32] = 0.2790944;  CURVE_OUT_V[ 32] = 3.29960788;
    CURVE_IN_V[ 33] = 0.2878161;  CURVE_OUT_V[ 33] = 3.29952776;
    CURVE_IN_V[ 34] = 0.2965378;  CURVE_OUT_V[ 34] = 3.29943244;
    CURVE_IN_V[ 35] = 0.3052595;  CURVE_OUT_V[ 35] = 3.29931936;
    CURVE_IN_V[ 36] = 0.3139812;  CURVE_OUT_V[ 36] = 3.29918563;
    CURVE_IN_V[ 37] = 0.3227029;  CURVE_OUT_V[ 37] = 3.29902802;
    CURVE_IN_V[ 38] = 0.3314246;  CURVE_OUT_V[ 38] = 3.29884299;
    CURVE_IN_V[ 39] = 0.3401463;  CURVE_OUT_V[ 39] = 3.29862667;
    CURVE_IN_V[ 40] = 0.348868;  CURVE_OUT_V[ 40] = 3.29837492;
    CURVE_IN_V[ 41] = 0.3575897;  CURVE_OUT_V[ 41] = 3.29808341;
    CURVE_IN_V[ 42] = 0.3663114;  CURVE_OUT_V[ 42] = 3.29774766;
    CURVE_IN_V[ 43] = 0.3750331;  CURVE_OUT_V[ 43] = 3.29736318;
    CURVE_IN_V[ 44] = 0.3837548;  CURVE_OUT_V[ 44] = 3.29692551;
    CURVE_IN_V[ 45] = 0.3924765;  CURVE_OUT_V[ 45] = 3.29643043;
    CURVE_IN_V[ 46] = 0.4011982;  CURVE_OUT_V[ 46] = 3.29587398;
    CURVE_IN_V[ 47] = 0.4099199;  CURVE_OUT_V[ 47] = 3.29525265;
    CURVE_IN_V[ 48] = 0.4186416;  CURVE_OUT_V[ 48] = 3.29456342;
    CURVE_IN_V[ 49] = 0.4273633;  CURVE_OUT_V[ 49] = 3.29380388;
    CURVE_IN_V[ 50] = 0.436085;  CURVE_OUT_V[ 50] = 3.29297224;
    CURVE_IN_V[ 51] = 0.4448067;  CURVE_OUT_V[ 51] = 3.29206738;
    CURVE_IN_V[ 52] = 0.4535284;  CURVE_OUT_V[ 52] = 3.29108883;
    CURVE_IN_V[ 53] = 0.4622501;  CURVE_OUT_V[ 53] = 3.29003678;
    CURVE_IN_V[ 54] = 0.4709718;  CURVE_OUT_V[ 54] = 3.28891197;
    CURVE_IN_V[ 55] = 0.4796935;  CURVE_OUT_V[ 55] = 3.28771567;
    CURVE_IN_V[ 56] = 0.4884152;  CURVE_OUT_V[ 56] = 3.2864496;
    CURVE_IN_V[ 57] = 0.4971369;  CURVE_OUT_V[ 57] = 3.2851158;
    CURVE_IN_V[ 58] = 0.5058586;  CURVE_OUT_V[ 58] = 3.28371661;
    CURVE_IN_V[ 59] = 0.5145803;  CURVE_OUT_V[ 59] = 3.28225453;
    CURVE_IN_V[ 60] = 0.523302;  CURVE_OUT_V[ 60] = 3.28073219;
    CURVE_IN_V[ 61] = 0.5320237;  CURVE_OUT_V[ 61] = 3.27915224;
    CURVE_IN_V[ 62] = 0.5407454;  CURVE_OUT_V[ 62] = 3.27751733;
    CURVE_IN_V[ 63] = 0.5494671;  CURVE_OUT_V[ 63] = 3.27583001;
    CURVE_IN_V[ 64] = 0.5581888;  CURVE_OUT_V[ 64] = 3.27409276;
    CURVE_IN_V[ 65] = 0.5669105;  CURVE_OUT_V[ 65] = 3.27230788;
    CURVE_IN_V[ 66] = 0.5756322;  CURVE_OUT_V[ 66] = 3.27047755;
    CURVE_IN_V[ 67] = 0.5843539;  CURVE_OUT_V[ 67] = 3.26860376;
    CURVE_IN_V[ 68] = 0.5930756;  CURVE_OUT_V[ 68] = 3.26668831;
    CURVE_IN_V[ 69] = 0.6017973;  CURVE_OUT_V[ 69] = 3.26473284;
    CURVE_IN_V[ 70] = 0.610519;  CURVE_OUT_V[ 70] = 3.26273879;
    CURVE_IN_V[ 71] = 0.6192407;  CURVE_OUT_V[ 71] = 3.26070746;
    CURVE_IN_V[ 72] = 0.6279624;  CURVE_OUT_V[ 72] = 3.25863993;
    CURVE_IN_V[ 73] = 0.6366841;  CURVE_OUT_V[ 73] = 3.25653718;
    CURVE_IN_V[ 74] = 0.6454058;  CURVE_OUT_V[ 74] = 3.2544;
    CURVE_IN_V[ 75] = 0.6541275;  CURVE_OUT_V[ 75] = 3.25222908;
    CURVE_IN_V[ 76] = 0.6628492;  CURVE_OUT_V[ 76] = 3.25002495;
    CURVE_IN_V[ 77] = 0.6715709;  CURVE_OUT_V[ 77] = 3.24778805;
    CURVE_IN_V[ 78] = 0.6802926;  CURVE_OUT_V[ 78] = 3.24551872;
    CURVE_IN_V[ 79] = 0.6890143;  CURVE_OUT_V[ 79] = 3.24321718;
    CURVE_IN_V[ 80] = 0.697736;  CURVE_OUT_V[ 80] = 3.2408836;
    CURVE_IN_V[ 81] = 0.7064577;  CURVE_OUT_V[ 81] = 3.23851805;
    CURVE_IN_V[ 82] = 0.7151794;  CURVE_OUT_V[ 82] = 3.23612054;
    CURVE_IN_V[ 83] = 0.7239011;  CURVE_OUT_V[ 83] = 3.23369101;
    CURVE_IN_V[ 84] = 0.7326228;  CURVE_OUT_V[ 84] = 3.23122936;
    CURVE_IN_V[ 85] = 0.7413445;  CURVE_OUT_V[ 85] = 3.22873542;
    CURVE_IN_V[ 86] = 0.7500662;  CURVE_OUT_V[ 86] = 3.226209;
    CURVE_IN_V[ 87] = 0.7587879;  CURVE_OUT_V[ 87] = 3.22364985;
    CURVE_IN_V[ 88] = 0.7675096;  CURVE_OUT_V[ 88] = 3.22105769;
    CURVE_IN_V[ 89] = 0.7762313;  CURVE_OUT_V[ 89] = 3.2184322;
    CURVE_IN_V[ 90] = 0.784953;  CURVE_OUT_V[ 90] = 3.21577303;
    CURVE_IN_V[ 91] = 0.7936747;  CURVE_OUT_V[ 91] = 3.21307981;
    CURVE_IN_V[ 92] = 0.8023964;  CURVE_OUT_V[ 92] = 3.21035214;
    CURVE_IN_V[ 93] = 0.8111181;  CURVE_OUT_V[ 93] = 3.20758957;
    CURVE_IN_V[ 94] = 0.8198398;  CURVE_OUT_V[ 94] = 3.20479167;
    CURVE_IN_V[ 95] = 0.8285615;  CURVE_OUT_V[ 95] = 3.20195794;
    CURVE_IN_V[ 96] = 0.8372832;  CURVE_OUT_V[ 96] = 3.19908788;
    CURVE_IN_V[ 97] = 0.8460049;  CURVE_OUT_V[ 97] = 3.19618097;
    CURVE_IN_V[ 98] = 0.8547266;  CURVE_OUT_V[ 98] = 3.19323665;
    CURVE_IN_V[ 99] = 0.8634483;  CURVE_OUT_V[ 99] = 3.19025435;
    CURVE_IN_V[100] = 0.87217;  CURVE_OUT_V[100] = 3.18723348;
    CURVE_IN_V[101] = 0.8808917;  CURVE_OUT_V[101] = 3.18417341;
    CURVE_IN_V[102] = 0.8896134;  CURVE_OUT_V[102] = 3.1810735;
    CURVE_IN_V[103] = 0.8983351;  CURVE_OUT_V[103] = 3.17793307;
    CURVE_IN_V[104] = 0.9070568;  CURVE_OUT_V[104] = 3.17475143;
    CURVE_IN_V[105] = 0.9157785;  CURVE_OUT_V[105] = 3.17152785;
    CURVE_IN_V[106] = 0.9245002;  CURVE_OUT_V[106] = 3.16826159;
    CURVE_IN_V[107] = 0.9332219;  CURVE_OUT_V[107] = 3.16495186;
    CURVE_IN_V[108] = 0.9419436;  CURVE_OUT_V[108] = 3.16159785;
    CURVE_IN_V[109] = 0.9506653;  CURVE_OUT_V[109] = 3.15819871;
    CURVE_IN_V[110] = 0.959387;  CURVE_OUT_V[110] = 3.15475358;
    CURVE_IN_V[111] = 0.9681087;  CURVE_OUT_V[111] = 3.15126154;
    CURVE_IN_V[112] = 0.9768304;  CURVE_OUT_V[112] = 3.14772165;
    CURVE_IN_V[113] = 0.9855521;  CURVE_OUT_V[113] = 3.14413292;
    CURVE_IN_V[114] = 0.9942738;  CURVE_OUT_V[114] = 3.14049433;
    CURVE_IN_V[115] = 1.0029955;  CURVE_OUT_V[115] = 3.13680482;
    CURVE_IN_V[116] = 1.0117172;  CURVE_OUT_V[116] = 3.13306327;
    CURVE_IN_V[117] = 1.0204389;  CURVE_OUT_V[117] = 3.12926853;
    CURVE_IN_V[118] = 1.0291606;  CURVE_OUT_V[118] = 3.1254194;
    CURVE_IN_V[119] = 1.0378823;  CURVE_OUT_V[119] = 3.12151463;
    CURVE_IN_V[120] = 1.046604;  CURVE_OUT_V[120] = 3.1175529;
    CURVE_IN_V[121] = 1.0553257;  CURVE_OUT_V[121] = 3.11353285;
    CURVE_IN_V[122] = 1.0640474;  CURVE_OUT_V[122] = 3.10945306;
    CURVE_IN_V[123] = 1.0727691;  CURVE_OUT_V[123] = 3.10531204;
    CURVE_IN_V[124] = 1.0814908;  CURVE_OUT_V[124] = 3.10110825;
    CURVE_IN_V[125] = 1.0902125;  CURVE_OUT_V[125] = 3.09684004;
    CURVE_IN_V[126] = 1.0989342;  CURVE_OUT_V[126] = 3.09250574;
    CURVE_IN_V[127] = 1.1076559;  CURVE_OUT_V[127] = 3.08810356;
    CURVE_IN_V[128] = 1.1163776;  CURVE_OUT_V[128] = 3.08363164;
    CURVE_IN_V[129] = 1.1250993;  CURVE_OUT_V[129] = 3.07908804;
    CURVE_IN_V[130] = 1.133821;  CURVE_OUT_V[130] = 3.07447072;
    CURVE_IN_V[131] = 1.1425427;  CURVE_OUT_V[131] = 3.06977754;
    CURVE_IN_V[132] = 1.1512644;  CURVE_OUT_V[132] = 3.06500625;
    CURVE_IN_V[133] = 1.1599861;  CURVE_OUT_V[133] = 3.06015449;
    CURVE_IN_V[134] = 1.1687078;  CURVE_OUT_V[134] = 3.05521978;
    CURVE_IN_V[135] = 1.1774295;  CURVE_OUT_V[135] = 3.05019953;
    CURVE_IN_V[136] = 1.1861512;  CURVE_OUT_V[136] = 3.04509098;
    CURVE_IN_V[137] = 1.1948729;  CURVE_OUT_V[137] = 3.03989124;
    CURVE_IN_V[138] = 1.2035946;  CURVE_OUT_V[138] = 3.03459728;
    CURVE_IN_V[139] = 1.2123163;  CURVE_OUT_V[139] = 3.02920587;
    CURVE_IN_V[140] = 1.221038;  CURVE_OUT_V[140] = 3.02371363;
    CURVE_IN_V[141] = 1.2297597;  CURVE_OUT_V[141] = 3.01811695;
    CURVE_IN_V[142] = 1.2384814;  CURVE_OUT_V[142] = 3.01241206;
    CURVE_IN_V[143] = 1.2472031;  CURVE_OUT_V[143] = 3.00659492;
    CURVE_IN_V[144] = 1.2559248;  CURVE_OUT_V[144] = 3.00066126;
    CURVE_IN_V[145] = 1.2646465;  CURVE_OUT_V[145] = 2.99460657;
    CURVE_IN_V[146] = 1.2733682;  CURVE_OUT_V[146] = 2.98842601;
    CURVE_IN_V[147] = 1.2820899;  CURVE_OUT_V[147] = 2.98211447;
    CURVE_IN_V[148] = 1.2908116;  CURVE_OUT_V[148] = 2.97566647;
    CURVE_IN_V[149] = 1.2995333;  CURVE_OUT_V[149] = 2.96907619;
    CURVE_IN_V[150] = 1.308255;  CURVE_OUT_V[150] = 2.96233739;
    CURVE_IN_V[151] = 1.3169767;  CURVE_OUT_V[151] = 2.95544338;
    CURVE_IN_V[152] = 1.3256984;  CURVE_OUT_V[152] = 2.948387;
    CURVE_IN_V[153] = 1.3344201;  CURVE_OUT_V[153] = 2.94116055;
    CURVE_IN_V[154] = 1.3431418;  CURVE_OUT_V[154] = 2.93375575;
    CURVE_IN_V[155] = 1.3518635;  CURVE_OUT_V[155] = 2.92616364;
    CURVE_IN_V[156] = 1.3605852;  CURVE_OUT_V[156] = 2.91837456;
    CURVE_IN_V[157] = 1.3693069;  CURVE_OUT_V[157] = 2.91037802;
    CURVE_IN_V[158] = 1.3780286;  CURVE_OUT_V[158] = 2.90216266;
    CURVE_IN_V[159] = 1.3867503;  CURVE_OUT_V[159] = 2.89371607;
    CURVE_IN_V[160] = 1.395472;  CURVE_OUT_V[160] = 2.88502472;
    CURVE_IN_V[161] = 1.4041937;  CURVE_OUT_V[161] = 2.87607378;
    CURVE_IN_V[162] = 1.4129154;  CURVE_OUT_V[162] = 2.86684696;
    CURVE_IN_V[163] = 1.4216371;  CURVE_OUT_V[163] = 2.85732631;
    CURVE_IN_V[164] = 1.4303588;  CURVE_OUT_V[164] = 2.84749195;
    CURVE_IN_V[165] = 1.4390805;  CURVE_OUT_V[165] = 2.83732179;
    CURVE_IN_V[166] = 1.4478022;  CURVE_OUT_V[166] = 2.82679121;
    CURVE_IN_V[167] = 1.4565239;  CURVE_OUT_V[167] = 2.81587259;
    CURVE_IN_V[168] = 1.4652456;  CURVE_OUT_V[168] = 2.80453482;
    CURVE_IN_V[169] = 1.4739673;  CURVE_OUT_V[169] = 2.79274262;
    CURVE_IN_V[170] = 1.482689;  CURVE_OUT_V[170] = 2.78045583;
    CURVE_IN_V[171] = 1.4914107;  CURVE_OUT_V[171] = 2.76762829;
    CURVE_IN_V[172] = 1.5001324;  CURVE_OUT_V[172] = 2.7542067;
    CURVE_IN_V[173] = 1.5088541;  CURVE_OUT_V[173] = 2.74012886;
    CURVE_IN_V[174] = 1.5175758;  CURVE_OUT_V[174] = 2.72532162;
    CURVE_IN_V[175] = 1.5262975;  CURVE_OUT_V[175] = 2.70969805;
    CURVE_IN_V[176] = 1.5350192;  CURVE_OUT_V[176] = 2.6931536;
    CURVE_IN_V[177] = 1.5437409;  CURVE_OUT_V[177] = 2.67556099;
    CURVE_IN_V[178] = 1.5524626;  CURVE_OUT_V[178] = 2.65676304;
    CURVE_IN_V[179] = 1.5611843;  CURVE_OUT_V[179] = 2.6365626;
    CURVE_IN_V[180] = 1.569906;  CURVE_OUT_V[180] = 2.61470827;
    CURVE_IN_V[181] = 1.5786277;  CURVE_OUT_V[181] = 2.59087426;
    CURVE_IN_V[182] = 1.5873494;  CURVE_OUT_V[182] = 2.5646327;
    CURVE_IN_V[183] = 1.5960711;  CURVE_OUT_V[183] = 2.53542018;
    CURVE_IN_V[184] = 1.6047928;  CURVE_OUT_V[184] = 2.50251284;
    CURVE_IN_V[185] = 1.6135145;  CURVE_OUT_V[185] = 2.4650623;
    CURVE_IN_V[186] = 1.6222362;  CURVE_OUT_V[186] = 2.42229867;
    CURVE_IN_V[187] = 1.6309579;  CURVE_OUT_V[187] = 2.37391934;
    CURVE_IN_V[188] = 1.6396796;  CURVE_OUT_V[188] = 2.32029614;
    CURVE_IN_V[189] = 1.6484013;  CURVE_OUT_V[189] = 2.26217448;
    CURVE_IN_V[190] = 1.657123;  CURVE_OUT_V[190] = 2.20028763;
    CURVE_IN_V[191] = 1.6658447;  CURVE_OUT_V[191] = 2.13524796;
    CURVE_IN_V[192] = 1.6745664;  CURVE_OUT_V[192] = 2.067584;
    CURVE_IN_V[193] = 1.6832881;  CURVE_OUT_V[193] = 1.99778354;
    CURVE_IN_V[194] = 1.6920098;  CURVE_OUT_V[194] = 1.92631578;
    CURVE_IN_V[195] = 1.7007315;  CURVE_OUT_V[195] = 1.85363995;
    CURVE_IN_V[196] = 1.7094532;  CURVE_OUT_V[196] = 1.78020818;
    CURVE_IN_V[197] = 1.7181749;  CURVE_OUT_V[197] = 1.70646639;
    CURVE_IN_V[198] = 1.7268966;  CURVE_OUT_V[198] = 1.63285492;
    CURVE_IN_V[199] = 1.7356183;  CURVE_OUT_V[199] = 1.55980874;
    CURVE_IN_V[200] = 1.74434;  CURVE_OUT_V[200] = 1.4877571;
    CURVE_IN_V[201] = 1.7530617;  CURVE_OUT_V[201] = 1.41712167;
    CURVE_IN_V[202] = 1.7617834;  CURVE_OUT_V[202] = 1.34831289;
    CURVE_IN_V[203] = 1.7705051;  CURVE_OUT_V[203] = 1.28172361;
    CURVE_IN_V[204] = 1.7792268;  CURVE_OUT_V[204] = 1.21772019;
    CURVE_IN_V[205] = 1.7879485;  CURVE_OUT_V[205] = 1.15663119;
    CURVE_IN_V[206] = 1.7966702;  CURVE_OUT_V[206] = 1.09873484;
    CURVE_IN_V[207] = 1.8053919;  CURVE_OUT_V[207] = 1.04424694;
    CURVE_IN_V[208] = 1.8141136;  CURVE_OUT_V[208] = 0.99331164;
    CURVE_IN_V[209] = 1.8228353;  CURVE_OUT_V[209] = 0.945997376;
    CURVE_IN_V[210] = 1.831557;  CURVE_OUT_V[210] = 0.902299413;
    CURVE_IN_V[211] = 1.8402787;  CURVE_OUT_V[211] = 0.862146675;
    CURVE_IN_V[212] = 1.8490004;  CURVE_OUT_V[212] = 0.825405209;
    CURVE_IN_V[213] = 1.8577221;  CURVE_OUT_V[213] = 0.791871375;
    CURVE_IN_V[214] = 1.8664438;  CURVE_OUT_V[214] = 0.761266033;
    CURVE_IN_V[215] = 1.8751655;  CURVE_OUT_V[215] = 0.733254076;
    CURVE_IN_V[216] = 1.8838872;  CURVE_OUT_V[216] = 0.707488153;
    CURVE_IN_V[217] = 1.8926089;  CURVE_OUT_V[217] = 0.68364824;
    CURVE_IN_V[218] = 1.9013306;  CURVE_OUT_V[218] = 0.661460116;
    CURVE_IN_V[219] = 1.9100523;  CURVE_OUT_V[219] = 0.640696865;
    CURVE_IN_V[220] = 1.918774;  CURVE_OUT_V[220] = 0.621172834;
    CURVE_IN_V[221] = 1.9274957;  CURVE_OUT_V[221] = 0.602735995;
    CURVE_IN_V[222] = 1.9362174;  CURVE_OUT_V[222] = 0.585261023;
    CURVE_IN_V[223] = 1.9449391;  CURVE_OUT_V[223] = 0.568643697;
    CURVE_IN_V[224] = 1.9536608;  CURVE_OUT_V[224] = 0.552796519;
    CURVE_IN_V[225] = 1.9623825;  CURVE_OUT_V[225] = 0.537645354;
    CURVE_IN_V[226] = 1.9711042;  CURVE_OUT_V[226] = 0.523126841;
    CURVE_IN_V[227] = 1.9798259;  CURVE_OUT_V[227] = 0.509186387;
    CURVE_IN_V[228] = 1.9885476;  CURVE_OUT_V[228] = 0.495776602;
    CURVE_IN_V[229] = 1.9972693;  CURVE_OUT_V[229] = 0.482856071;
    CURVE_IN_V[230] = 2.005991;  CURVE_OUT_V[230] = 0.470388372;
    CURVE_IN_V[231] = 2.0147127;  CURVE_OUT_V[231] = 0.458341295;
    CURVE_IN_V[232] = 2.0234344;  CURVE_OUT_V[232] = 0.446686198;
    CURVE_IN_V[233] = 2.0321561;  CURVE_OUT_V[233] = 0.435397498;
    CURVE_IN_V[234] = 2.0408778;  CURVE_OUT_V[234] = 0.424452236;
    CURVE_IN_V[235] = 2.0495995;  CURVE_OUT_V[235] = 0.413829728;
    CURVE_IN_V[236] = 2.0583212;  CURVE_OUT_V[236] = 0.403511266;
    CURVE_IN_V[237] = 2.0670429;  CURVE_OUT_V[237] = 0.393479874;
    CURVE_IN_V[238] = 2.0757646;  CURVE_OUT_V[238] = 0.383720094;
    CURVE_IN_V[239] = 2.0844863;  CURVE_OUT_V[239] = 0.374217809;
    CURVE_IN_V[240] = 2.093208;  CURVE_OUT_V[240] = 0.364960091;
    CURVE_IN_V[241] = 2.1019297;  CURVE_OUT_V[241] = 0.355935071;
    CURVE_IN_V[242] = 2.1106514;  CURVE_OUT_V[242] = 0.347131821;
    CURVE_IN_V[243] = 2.1193731;  CURVE_OUT_V[243] = 0.338540263;
    CURVE_IN_V[244] = 2.1280948;  CURVE_OUT_V[244] = 0.330151077;
    CURVE_IN_V[245] = 2.1368165;  CURVE_OUT_V[245] = 0.32195563;
    CURVE_IN_V[246] = 2.1455382;  CURVE_OUT_V[246] = 0.31394591;
    CURVE_IN_V[247] = 2.1542599;  CURVE_OUT_V[247] = 0.306114466;
    CURVE_IN_V[248] = 2.1629816;  CURVE_OUT_V[248] = 0.298454359;
    CURVE_IN_V[249] = 2.1717033;  CURVE_OUT_V[249] = 0.290959118;
    CURVE_IN_V[250] = 2.180425;  CURVE_OUT_V[250] = 0.283622696;
    CURVE_IN_V[251] = 2.1891467;  CURVE_OUT_V[251] = 0.276439436;
    CURVE_IN_V[252] = 2.1978684;  CURVE_OUT_V[252] = 0.26940404;
    CURVE_IN_V[253] = 2.2065901;  CURVE_OUT_V[253] = 0.26251154;
    CURVE_IN_V[254] = 2.2153118;  CURVE_OUT_V[254] = 0.255757268;
    CURVE_IN_V[255] = 2.2240335;  CURVE_OUT_V[255] = 0.249136839;
    CURVE_IN_V[256] = 2.2327552;  CURVE_OUT_V[256] = 0.242646127;
    CURVE_IN_V[257] = 2.2414769;  CURVE_OUT_V[257] = 0.236281244;
    CURVE_IN_V[258] = 2.2501986;  CURVE_OUT_V[258] = 0.230038527;
    CURVE_IN_V[259] = 2.2589203;  CURVE_OUT_V[259] = 0.223914521;
    CURVE_IN_V[260] = 2.267642;  CURVE_OUT_V[260] = 0.217905961;
    CURVE_IN_V[261] = 2.2763637;  CURVE_OUT_V[261] = 0.212009768;
    CURVE_IN_V[262] = 2.2850854;  CURVE_OUT_V[262] = 0.206223029;
    CURVE_IN_V[263] = 2.2938071;  CURVE_OUT_V[263] = 0.200542996;
    CURVE_IN_V[264] = 2.3025288;  CURVE_OUT_V[264] = 0.194967069;
    CURVE_IN_V[265] = 2.3112505;  CURVE_OUT_V[265] = 0.189492798;
    CURVE_IN_V[266] = 2.3199722;  CURVE_OUT_V[266] = 0.184117876;
    CURVE_IN_V[267] = 2.3286939;  CURVE_OUT_V[267] = 0.178840142;
    CURVE_IN_V[268] = 2.3374156;  CURVE_OUT_V[268] = 0.173657588;
    CURVE_IN_V[269] = 2.3461373;  CURVE_OUT_V[269] = 0.168568385;
    CURVE_IN_V[270] = 2.354859;  CURVE_OUT_V[270] = 0.163570932;
    CURVE_IN_V[271] = 2.3635807;  CURVE_OUT_V[271] = 0.158663954;
    CURVE_IN_V[272] = 2.3723024;  CURVE_OUT_V[272] = 0.153846669;
    CURVE_IN_V[273] = 2.3810241;  CURVE_OUT_V[273] = 0.149118933;
    CURVE_IN_V[274] = 2.3897458;  CURVE_OUT_V[274] = 0.144480852;
    CURVE_IN_V[275] = 2.3984675;  CURVE_OUT_V[275] = 0.13993138;
    CURVE_IN_V[276] = 2.4071892;  CURVE_OUT_V[276] = 0.135467563;
    CURVE_IN_V[277] = 2.4159109;  CURVE_OUT_V[277] = 0.131085899;
    CURVE_IN_V[278] = 2.4246326;  CURVE_OUT_V[278] = 0.126783533;
    CURVE_IN_V[279] = 2.4333543;  CURVE_OUT_V[279] = 0.122558346;
    CURVE_IN_V[280] = 2.442076;  CURVE_OUT_V[280] = 0.118408703;
    CURVE_IN_V[281] = 2.4507977;  CURVE_OUT_V[281] = 0.11433326;
    CURVE_IN_V[282] = 2.4595194;  CURVE_OUT_V[282] = 0.110330855;
    CURVE_IN_V[283] = 2.4682411;  CURVE_OUT_V[283] = 0.106400456;
    CURVE_IN_V[284] = 2.4769628;  CURVE_OUT_V[284] = 0.102541129;
    CURVE_IN_V[285] = 2.4856845;  CURVE_OUT_V[285] = 0.0987520237;
    CURVE_IN_V[286] = 2.4944062;  CURVE_OUT_V[286] = 0.0950323662;
    CURVE_IN_V[287] = 2.5031279;  CURVE_OUT_V[287] = 0.0913814524;
    CURVE_IN_V[288] = 2.5118496;  CURVE_OUT_V[288] = 0.0877986475;
    CURVE_IN_V[289] = 2.5205713;  CURVE_OUT_V[289] = 0.0842833858;
    CURVE_IN_V[290] = 2.529293;  CURVE_OUT_V[290] = 0.0808351715;
    CURVE_IN_V[291] = 2.5380147;  CURVE_OUT_V[291] = 0.0774535808;
    CURVE_IN_V[292] = 2.5467364;  CURVE_OUT_V[292] = 0.0741382645;
    CURVE_IN_V[293] = 2.5554581;  CURVE_OUT_V[293] = 0.0708889514;
    CURVE_IN_V[294] = 2.5641798;  CURVE_OUT_V[294] = 0.0677054524;
    CURVE_IN_V[295] = 2.5729015;  CURVE_OUT_V[295] = 0.0645876646;
    CURVE_IN_V[296] = 2.5816232;  CURVE_OUT_V[296] = 0.0615355771;
    CURVE_IN_V[297] = 2.5903449;  CURVE_OUT_V[297] = 0.0585492755;
    CURVE_IN_V[298] = 2.5990666;  CURVE_OUT_V[298] = 0.0556289484;
    CURVE_IN_V[299] = 2.6077883;  CURVE_OUT_V[299] = 0.0527748925;
    CURVE_IN_V[300] = 2.61651;  CURVE_OUT_V[300] = 0.0499875189;
    CURVE_IN_V[301] = 2.6252317;  CURVE_OUT_V[301] = 0.0472673587;
    CURVE_IN_V[302] = 2.6339534;  CURVE_OUT_V[302] = 0.0446150675;
    CURVE_IN_V[303] = 2.6426751;  CURVE_OUT_V[303] = 0.0420314303;
    CURVE_IN_V[304] = 2.6513968;  CURVE_OUT_V[304] = 0.0395173637;
    CURVE_IN_V[305] = 2.6601185;  CURVE_OUT_V[305] = 0.0370739176;
    CURVE_IN_V[306] = 2.6688402;  CURVE_OUT_V[306] = 0.0347022738;
    CURVE_IN_V[307] = 2.6775619;  CURVE_OUT_V[307] = 0.0324037415;
    CURVE_IN_V[308] = 2.6862836;  CURVE_OUT_V[308] = 0.0301797502;
    CURVE_IN_V[309] = 2.6950053;  CURVE_OUT_V[309] = 0.0280318368;
    CURVE_IN_V[310] = 2.703727;  CURVE_OUT_V[310] = 0.0259616282;
    CURVE_IN_V[311] = 2.7124487;  CURVE_OUT_V[311] = 0.023970818;
    CURVE_IN_V[312] = 2.7211704;  CURVE_OUT_V[312] = 0.0220611361;
    CURVE_IN_V[313] = 2.7298921;  CURVE_OUT_V[313] = 0.0202343117;
    CURVE_IN_V[314] = 2.7386138;  CURVE_OUT_V[314] = 0.0184920278;
    CURVE_IN_V[315] = 2.7473355;  CURVE_OUT_V[315] = 0.0168358693;
    CURVE_IN_V[316] = 2.7560572;  CURVE_OUT_V[316] = 0.0152672636;
    CURVE_IN_V[317] = 2.7647789;  CURVE_OUT_V[317] = 0.0137874152;
    CURVE_IN_V[318] = 2.7735006;  CURVE_OUT_V[318] = 0.0123972359;
    CURVE_IN_V[319] = 2.7822223;  CURVE_OUT_V[319] = 0.0110972741;
    CURVE_IN_V[320] = 2.790944;  CURVE_OUT_V[320] = 0.00988764412;
    CURVE_IN_V[321] = 2.7996657;  CURVE_OUT_V[321] = 0.00876796157;
    CURVE_IN_V[322] = 2.8083874;  CURVE_OUT_V[322] = 0.0077372873;
    CURVE_IN_V[323] = 2.8171091;  CURVE_OUT_V[323] = 0.00679408534;
    CURVE_IN_V[324] = 2.8258308;  CURVE_OUT_V[324] = 0.0059361985;
    CURVE_IN_V[325] = 2.8345525;  CURVE_OUT_V[325] = 0.00516084545;
    CURVE_IN_V[326] = 2.8432742;  CURVE_OUT_V[326] = 0.00446464167;
    CURVE_IN_V[327] = 2.8519959;  CURVE_OUT_V[327] = 0.0038436453;
    CURVE_IN_V[328] = 2.8607176;  CURVE_OUT_V[328] = 0.00329342699;
    CURVE_IN_V[329] = 2.8694393;  CURVE_OUT_V[329] = 0.002809161;
    CURVE_IN_V[330] = 2.878161;  CURVE_OUT_V[330] = 0.00238573274;
    CURVE_IN_V[331] = 2.8868827;  CURVE_OUT_V[331] = 0.00201785658;
    CURVE_IN_V[332] = 2.8956044;  CURVE_OUT_V[332] = 0.0017001968;
    CURVE_IN_V[333] = 2.9043261;  CURVE_OUT_V[333] = 0.00142748414;
    CURVE_IN_V[334] = 2.9130478;  CURVE_OUT_V[334] = 0.00119462135;
    CURVE_IN_V[335] = 2.9217695;  CURVE_OUT_V[335] = 0.00099677209;
    CURVE_IN_V[336] = 2.9304912;  CURVE_OUT_V[336] = 0.000829429658;
    CURVE_IN_V[337] = 2.9392129;  CURVE_OUT_V[337] = 0.000688463894;
    CURVE_IN_V[338] = 2.9479346;  CURVE_OUT_V[338] = 0.000570146785;
    CURVE_IN_V[339] = 2.9566563;  CURVE_OUT_V[339] = 0.000471158879;
    CURVE_IN_V[340] = 2.965378;  CURVE_OUT_V[340] = 0.000388579846;
    CURVE_IN_V[341] = 2.9740997;  CURVE_OUT_V[341] = 0.000319867089;
    CURVE_IN_V[342] = 2.9828214;  CURVE_OUT_V[342] = 0.000262826323;
    CURVE_IN_V[343] = 2.9915431;  CURVE_OUT_V[343] = 0.000215577697;
    CURVE_IN_V[344] = 3.0002648;  CURVE_OUT_V[344] = 0.000176520369;
    CURVE_IN_V[345] = 3.0089865;  CURVE_OUT_V[345] = 0.000144297686;
    CURVE_IN_V[346] = 3.0177082;  CURVE_OUT_V[346] = 0.000117764441;
    CURVE_IN_V[347] = 3.0264299;  CURVE_OUT_V[347] = 9.5957014e-05;
    CURVE_IN_V[348] = 3.0351516;  CURVE_OUT_V[348] = 7.80667881e-05;
    CURVE_IN_V[349] = 3.0438733;  CURVE_OUT_V[349] = 6.34168402e-05;
    CURVE_IN_V[350] = 3.052595;  CURVE_OUT_V[350] = 5.144176e-05;
    CURVE_IN_V[351] = 3.0613167;  CURVE_OUT_V[351] = 4.16703016e-05;
    CURVE_IN_V[352] = 3.0700384;  CURVE_OUT_V[352] = 3.37105519e-05;
    CURVE_IN_V[353] = 3.0787601;  CURVE_OUT_V[353] = 2.72372921e-05;
    CURVE_IN_V[354] = 3.0874818;  CURVE_OUT_V[354] = 2.19812532e-05;
    CURVE_IN_V[355] = 3.0962035;  CURVE_OUT_V[355] = 1.77199982e-05;
    CURVE_IN_V[356] = 3.1049252;  CURVE_OUT_V[356] = 1.42701982e-05;
    CURVE_IN_V[357] = 3.1136469;  CURVE_OUT_V[357] = 1.14811023e-05;
    CURVE_IN_V[358] = 3.1223686;  CURVE_OUT_V[358] = 9.22902752e-06;
    CURVE_IN_V[359] = 3.1310903;  CURVE_OUT_V[359] = 7.41272154e-06;
    CURVE_IN_V[360] = 3.139812;  CURVE_OUT_V[360] = 5.94947082e-06;
    CURVE_IN_V[361] = 3.1485337;  CURVE_OUT_V[361] = 4.77184336e-06;
    CURVE_IN_V[362] = 3.1572554;  CURVE_OUT_V[362] = 3.82497134e-06;
    CURVE_IN_V[363] = 3.1659771;  CURVE_OUT_V[363] = 3.06429117e-06;
    CURVE_IN_V[364] = 3.1746988;  CURVE_OUT_V[364] = 2.45366988e-06;
    CURVE_IN_V[365] = 3.1834205;  CURVE_OUT_V[365] = 1.96385655e-06;
    CURVE_IN_V[366] = 3.1921422;  CURVE_OUT_V[366] = 1.57120625e-06;
    CURVE_IN_V[367] = 3.2008639;  CURVE_OUT_V[367] = 1.25663147e-06;
    CURVE_IN_V[368] = 3.2095856;  CURVE_OUT_V[368] = 1.00474285e-06;
    CURVE_IN_V[369] = 3.2183073;  CURVE_OUT_V[369] = 8.0314678e-07;
    CURVE_IN_V[370] = 3.227029;  CURVE_OUT_V[370] = 6.418726e-07;
    CURVE_IN_V[371] = 3.2357507;  CURVE_OUT_V[371] = 5.12906495e-07;
    CURVE_IN_V[372] = 3.2444724;  CURVE_OUT_V[372] = 4.0981298e-07;
    CURVE_IN_V[373] = 3.2531941;  CURVE_OUT_V[373] = 3.27428063e-07;
    CURVE_IN_V[374] = 3.2619158;  CURVE_OUT_V[374] = 2.61610949e-07;
    CURVE_IN_V[375] = 3.2706375;  CURVE_OUT_V[375] = 2.0904342e-07;
    CURVE_IN_V[376] = 3.2793592;  CURVE_OUT_V[376] = 1.67067951e-07;
    CURVE_IN_V[377] = 3.2880809;  CURVE_OUT_V[377] = 1.33557259e-07;
    CURVE_IN_V[378] = 3.2968026;  CURVE_OUT_V[378] = 1.06809303e-07;
    CURVE_IN_V[379] = 3.3055243;  CURVE_OUT_V[379] = 8.54628424e-08;
    CURVE_IN_V[380] = 3.314246;  CURVE_OUT_V[380] = 6.8429613e-08;
    CURVE_IN_V[381] = 3.3229677;  CURVE_OUT_V[381] = 5.48398744e-08;
    CURVE_IN_V[382] = 3.3316894;  CURVE_OUT_V[382] = 4.39987429e-08;
    CURVE_IN_V[383] = 3.3404111;  CURVE_OUT_V[383] = 3.53511865e-08;
    CURVE_IN_V[384] = 3.3491328;  CURVE_OUT_V[384] = 2.84539866e-08;
    CURVE_IN_V[385] = 3.3578545;  CURVE_OUT_V[385] = 2.29532888e-08;
    CURVE_IN_V[386] = 3.3665762;  CURVE_OUT_V[386] = 1.85666397e-08;
    CURVE_IN_V[387] = 3.3752979;  CURVE_OUT_V[387] = 1.50686191e-08;
    CURVE_IN_V[388] = 3.3840196;  CURVE_OUT_V[388] = 1.22793507e-08;
    CURVE_IN_V[389] = 3.3927413;  CURVE_OUT_V[389] = 1.00553208e-08;
    CURVE_IN_V[390] = 3.401463;  CURVE_OUT_V[390] = 8.28204126e-09;
    CURVE_IN_V[391] = 3.4101847;  CURVE_OUT_V[391] = 6.86818958e-09;
    CURVE_IN_V[392] = 3.4189064;  CURVE_OUT_V[392] = 5.74092777e-09;
    CURVE_IN_V[393] = 3.4276281;  CURVE_OUT_V[393] = 4.84216715e-09;
    CURVE_IN_V[394] = 3.4363498;  CURVE_OUT_V[394] = 4.12558396e-09;
    CURVE_IN_V[395] = 3.4450715;  CURVE_OUT_V[395] = 3.5542402e-09;
    CURVE_IN_V[396] = 3.4537932;  CURVE_OUT_V[396] = 3.09868301e-09;
    CURVE_IN_V[397] = 3.4625149;  CURVE_OUT_V[397] = 2.73542954e-09;
    CURVE_IN_V[398] = 3.4712366;  CURVE_OUT_V[398] = 2.44575743e-09;
    CURVE_IN_V[399] = 3.4799583;  CURVE_OUT_V[399] = 2.21474118e-09;
    CURVE_IN_V[400] = 3.48868;  CURVE_OUT_V[400] = 2.03048117e-09;
    curve_loaded = 1'b1;
  endfunction


  // Pin capacitance of in_v, published on in_c with a pin count of 1 (see NOTE 16).
  localparam real C_PIN_IN = 2.401121389e-14;  // F, measured (see NOTE 16)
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
//         driven rail to rail and back by a ramp of 208.3 ps 10%-90%, as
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
//         slew that differs from C_LOAD_F's by more than LOAD_ALLOW_S, 7.85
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
//         (1013 ps, the longest edge in the table). The DC transfer is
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
//         is 7.85 ps linear in load and 72.8 ps linear in log(load). Outside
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
// NOTE 11. Inertial delay. Every crossing starts a new edge and replaces the
//          pending wake (the running edge's next step, or a settle). An input
//          that crosses back before the pending edge completes therefore
//          cancels it, and a pulse shorter than the delay never reaches the
//          output. A wake is a delayed nonblocking update of tick, booked for
//          the femtosecond a sleeping process would have woken at (longint'
//          rounds as a real delay does). Being nonblocking, it runs after
//          every process due in its femtosecond: a testbench sampling the
//          output in exactly that femtosecond reads the value from before the
//          step.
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
// NOTE 15. Event-driven. One block, edge_event, runs at each input event and
//          at each wake it has booked (an edge's next step, or a settle);
//          nothing runs in between, and an edge books at most 11 wakes. Time
//          zero is the operating point, where the output rests on the static
//          curve.
//
// NOTE 16. Pin capacitance of in: 24.01 fF. Measured in ngspice on the block
//          alone at instance ro_vco/xinv12 of the parent netlist, its
//          supplies at their DC levels, the pin driven 2.03e-09 V to 3.3 V
//          and back by a ramp of 208.3 ps 10%-90%, as (charge in on the rise
//          - charge in on the fall) / (2 x swing), which cancels static
//          conduction (residual 0.16% of the capacitive charge). The block's
//          own output is at the load the parent puts on it (ro_vco/aout 199.6
//          fF): the Miller charge through the gate-drain capacitance depends
//          on how far the output moves during the input ramp.
//
// NOTE 17. Superposition. No receiver on aout publishes a pin capacitance, so
//          the load net carries only what a composition publishes and
//          C_LOAD_F stays the load.
