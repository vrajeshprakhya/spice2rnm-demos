`timescale 1fs/1fs
// inv1: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 338.7 ps rising, 222.6 ps falling), 0.5x..2x.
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
  localparam real V_THRESHOLD = 1.75009087;    // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999946;    // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 4.492995e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999732;   // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;          // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.842608;  // V, 10%-90% of the characterized input range, 0.0..3.55326 V

  // Edge timing by input slew (see NOTE 6)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;            // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;   // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 8.467008927e-10;  // s, longest input-event gap read as one ramp (see NOTE 7)
  localparam real T_QUIET_S       = 9.361105308e-10;  // s, settle delay for a change that does not cross (see NOTE 8)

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
  localparam real LOAD_ALLOW_S     = 1.231009045e-11;  // s, the load axis's worst interpolation error
  localparam bit  LOAD_LOG_INTERP  = 1'b0;             // the load axis is interpolated in log(load)

  // Slew x load tables, set by their initializers and never written (see NOTE 10)
  real SLEW_S [0:N_SLEW-1] = '{1.113125563e-10, 1.748288572e-10, 2.745883331e-10, 4.312717814e-10, 6.773607142e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 2.037e-14, 4.073e-14, 8.146e-14, 1.629e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.389214677e-11, 3.930567045e-11, 4.544470773e-11, 5.229255288e-11, 5.976093255e-11},
    '{6.635694409e-11, 7.852945319e-11, 9.326030613e-11, 1.103609945e-10, 1.299140481e-10},
    '{9.094535629e-11, 1.063135849e-10, 1.26532677e-10, 1.510768669e-10, 1.796227199e-10},
    '{1.405454469e-10, 1.551812498e-10, 1.792692415e-10, 2.140206934e-10, 2.565276272e-10},
    '{2.404062222e-10, 2.543185234e-10, 2.77117253e-10, 3.14521369e-10, 3.73375452e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.120093331e-11, 4.567978507e-11, 5.142828561e-11, 5.81919446e-11, 6.578408132e-11},
    '{8.936900981e-11, 9.883791549e-11, 1.100325273e-10, 1.24925531e-10, 1.436542199e-10},
    '{1.336596758e-10, 1.428738475e-10, 1.584847296e-10, 1.775499457e-10, 2.024897276e-10},
    '{2.229741073e-10, 2.309912443e-10, 2.454600326e-10, 2.709180173e-10, 3.043696992e-10},
    '{4.020198543e-10, 4.090966797e-10, 4.216253941e-10, 4.438720347e-10, 4.829482758e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.45368692e-11, 3.289633228e-11, 4.482890199e-11, 6.18439339e-11, 8.627748723e-11},
    '{4.410804922e-11, 5.351422184e-11, 6.867934773e-11, 9.112089156e-11, 1.230942925e-10},
    '{6.703279071e-11, 7.338773174e-11, 8.750294927e-11, 1.116674427e-10, 1.475980862e-10},
    '{1.183093067e-10, 1.203996253e-10, 1.289323745e-10, 1.492411561e-10, 1.873251991e-10},
    '{2.24808523e-10, 2.248087907e-10, 2.262092941e-10, 2.364721376e-10, 2.642776801e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.913784587e-11, 3.55146029e-11, 4.604031903e-11, 6.178598814e-11, 8.469788481e-11},
    '{6.909672633e-11, 7.557519074e-11, 8.785242549e-11, 1.051530958e-10, 1.330065127e-10},
    '{1.129079544e-10, 1.168713924e-10, 1.264348279e-10, 1.452177663e-10, 1.73235813e-10},
    '{2.055187525e-10, 2.056131508e-10, 2.10431981e-10, 2.238244962e-10, 2.513966812e-10},
    '{3.91242879e-10, 3.912429858e-10, 3.912435519e-10, 3.954655313e-10, 4.130981513e-10}};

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
  localparam real DOMAIN_HI  = 3.55326;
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
    CURVE_IN_V[  0] = 0.0;  CURVE_OUT_V[  0] = 3.29999946;
    CURVE_IN_V[  1] = 0.00888315;  CURVE_OUT_V[  1] = 3.29999933;
    CURVE_IN_V[  2] = 0.0177663;  CURVE_OUT_V[  2] = 3.29999916;
    CURVE_IN_V[  3] = 0.02664945;  CURVE_OUT_V[  3] = 3.29999895;
    CURVE_IN_V[  4] = 0.0355326;  CURVE_OUT_V[  4] = 3.29999869;
    CURVE_IN_V[  5] = 0.04441575;  CURVE_OUT_V[  5] = 3.29999837;
    CURVE_IN_V[  6] = 0.0532989;  CURVE_OUT_V[  6] = 3.29999797;
    CURVE_IN_V[  7] = 0.06218205;  CURVE_OUT_V[  7] = 3.29999748;
    CURVE_IN_V[  8] = 0.0710652;  CURVE_OUT_V[  8] = 3.29999686;
    CURVE_IN_V[  9] = 0.07994835;  CURVE_OUT_V[  9] = 3.29999609;
    CURVE_IN_V[ 10] = 0.0888315;  CURVE_OUT_V[ 10] = 3.29999514;
    CURVE_IN_V[ 11] = 0.09771465;  CURVE_OUT_V[ 11] = 3.29999396;
    CURVE_IN_V[ 12] = 0.1065978;  CURVE_OUT_V[ 12] = 3.2999925;
    CURVE_IN_V[ 13] = 0.11548095;  CURVE_OUT_V[ 13] = 3.2999907;
    CURVE_IN_V[ 14] = 0.1243641;  CURVE_OUT_V[ 14] = 3.29998846;
    CURVE_IN_V[ 15] = 0.13324725;  CURVE_OUT_V[ 15] = 3.2999857;
    CURVE_IN_V[ 16] = 0.1421304;  CURVE_OUT_V[ 16] = 3.2999823;
    CURVE_IN_V[ 17] = 0.15101355;  CURVE_OUT_V[ 17] = 3.29997811;
    CURVE_IN_V[ 18] = 0.1598967;  CURVE_OUT_V[ 18] = 3.29997295;
    CURVE_IN_V[ 19] = 0.16877985;  CURVE_OUT_V[ 19] = 3.29996661;
    CURVE_IN_V[ 20] = 0.177663;  CURVE_OUT_V[ 20] = 3.29995885;
    CURVE_IN_V[ 21] = 0.18654615;  CURVE_OUT_V[ 21] = 3.29994934;
    CURVE_IN_V[ 22] = 0.1954293;  CURVE_OUT_V[ 22] = 3.29993772;
    CURVE_IN_V[ 23] = 0.20431245;  CURVE_OUT_V[ 23] = 3.29992354;
    CURVE_IN_V[ 24] = 0.2131956;  CURVE_OUT_V[ 24] = 3.29990628;
    CURVE_IN_V[ 25] = 0.22207875;  CURVE_OUT_V[ 25] = 3.2998853;
    CURVE_IN_V[ 26] = 0.2309619;  CURVE_OUT_V[ 26] = 3.29985985;
    CURVE_IN_V[ 27] = 0.23984505;  CURVE_OUT_V[ 27] = 3.29982905;
    CURVE_IN_V[ 28] = 0.2487282;  CURVE_OUT_V[ 28] = 3.29979185;
    CURVE_IN_V[ 29] = 0.25761135;  CURVE_OUT_V[ 29] = 3.29974701;
    CURVE_IN_V[ 30] = 0.2664945;  CURVE_OUT_V[ 30] = 3.29969309;
    CURVE_IN_V[ 31] = 0.27537765;  CURVE_OUT_V[ 31] = 3.2996284;
    CURVE_IN_V[ 32] = 0.2842608;  CURVE_OUT_V[ 32] = 3.29955099;
    CURVE_IN_V[ 33] = 0.29314395;  CURVE_OUT_V[ 33] = 3.29945863;
    CURVE_IN_V[ 34] = 0.3020271;  CURVE_OUT_V[ 34] = 3.29934873;
    CURVE_IN_V[ 35] = 0.31091025;  CURVE_OUT_V[ 35] = 3.29921841;
    CURVE_IN_V[ 36] = 0.3197934;  CURVE_OUT_V[ 36] = 3.29906444;
    CURVE_IN_V[ 37] = 0.32867655;  CURVE_OUT_V[ 37] = 3.29888324;
    CURVE_IN_V[ 38] = 0.3375597;  CURVE_OUT_V[ 38] = 3.29867096;
    CURVE_IN_V[ 39] = 0.34644285;  CURVE_OUT_V[ 39] = 3.29842344;
    CURVE_IN_V[ 40] = 0.355326;  CURVE_OUT_V[ 40] = 3.29813637;
    CURVE_IN_V[ 41] = 0.36420915;  CURVE_OUT_V[ 41] = 3.29780529;
    CURVE_IN_V[ 42] = 0.3730923;  CURVE_OUT_V[ 42] = 3.29742574;
    CURVE_IN_V[ 43] = 0.38197545;  CURVE_OUT_V[ 43] = 3.29699338;
    CURVE_IN_V[ 44] = 0.3908586;  CURVE_OUT_V[ 44] = 3.29650406;
    CURVE_IN_V[ 45] = 0.39974175;  CURVE_OUT_V[ 45] = 3.29595399;
    CURVE_IN_V[ 46] = 0.4086249;  CURVE_OUT_V[ 46] = 3.29533983;
    CURVE_IN_V[ 47] = 0.41750805;  CURVE_OUT_V[ 47] = 3.29465879;
    CURVE_IN_V[ 48] = 0.4263912;  CURVE_OUT_V[ 48] = 3.29390868;
    CURVE_IN_V[ 49] = 0.43527435;  CURVE_OUT_V[ 49] = 3.29308797;
    CURVE_IN_V[ 50] = 0.4441575;  CURVE_OUT_V[ 50] = 3.29219582;
    CURVE_IN_V[ 51] = 0.45304065;  CURVE_OUT_V[ 51] = 3.29123203;
    CURVE_IN_V[ 52] = 0.4619238;  CURVE_OUT_V[ 52] = 3.29019703;
    CURVE_IN_V[ 53] = 0.47080695;  CURVE_OUT_V[ 53] = 3.28909181;
    CURVE_IN_V[ 54] = 0.4796901;  CURVE_OUT_V[ 54] = 3.28791785;
    CURVE_IN_V[ 55] = 0.48857325;  CURVE_OUT_V[ 55] = 3.28667702;
    CURVE_IN_V[ 56] = 0.4974564;  CURVE_OUT_V[ 56] = 3.28537154;
    CURVE_IN_V[ 57] = 0.50633955;  CURVE_OUT_V[ 57] = 3.28400381;
    CURVE_IN_V[ 58] = 0.5152227;  CURVE_OUT_V[ 58] = 3.28257642;
    CURVE_IN_V[ 59] = 0.52410585;  CURVE_OUT_V[ 59] = 3.28109199;
    CURVE_IN_V[ 60] = 0.532989;  CURVE_OUT_V[ 60] = 3.27955319;
    CURVE_IN_V[ 61] = 0.54187215;  CURVE_OUT_V[ 61] = 3.27796259;
    CURVE_IN_V[ 62] = 0.5507553;  CURVE_OUT_V[ 62] = 3.2763227;
    CURVE_IN_V[ 63] = 0.55963845;  CURVE_OUT_V[ 63] = 3.27463589;
    CURVE_IN_V[ 64] = 0.5685216;  CURVE_OUT_V[ 64] = 3.27290439;
    CURVE_IN_V[ 65] = 0.57740475;  CURVE_OUT_V[ 65] = 3.27113023;
    CURVE_IN_V[ 66] = 0.5862879;  CURVE_OUT_V[ 66] = 3.26931528;
    CURVE_IN_V[ 67] = 0.59517105;  CURVE_OUT_V[ 67] = 3.26746123;
    CURVE_IN_V[ 68] = 0.6040542;  CURVE_OUT_V[ 68] = 3.26556959;
    CURVE_IN_V[ 69] = 0.61293735;  CURVE_OUT_V[ 69] = 3.26364166;
    CURVE_IN_V[ 70] = 0.6218205;  CURVE_OUT_V[ 70] = 3.26167862;
    CURVE_IN_V[ 71] = 0.63070365;  CURVE_OUT_V[ 71] = 3.25968145;
    CURVE_IN_V[ 72] = 0.6395868;  CURVE_OUT_V[ 72] = 3.257651;
    CURVE_IN_V[ 73] = 0.64846995;  CURVE_OUT_V[ 73] = 3.25558798;
    CURVE_IN_V[ 74] = 0.6573531;  CURVE_OUT_V[ 74] = 3.25349295;
    CURVE_IN_V[ 75] = 0.66623625;  CURVE_OUT_V[ 75] = 3.25136639;
    CURVE_IN_V[ 76] = 0.6751194;  CURVE_OUT_V[ 76] = 3.24920865;
    CURVE_IN_V[ 77] = 0.68400255;  CURVE_OUT_V[ 77] = 3.24702;
    CURVE_IN_V[ 78] = 0.6928857;  CURVE_OUT_V[ 78] = 3.2448006;
    CURVE_IN_V[ 79] = 0.70176885;  CURVE_OUT_V[ 79] = 3.24255055;
    CURVE_IN_V[ 80] = 0.710652;  CURVE_OUT_V[ 80] = 3.24026989;
    CURVE_IN_V[ 81] = 0.71953515;  CURVE_OUT_V[ 81] = 3.23795858;
    CURVE_IN_V[ 82] = 0.7284183;  CURVE_OUT_V[ 82] = 3.23561654;
    CURVE_IN_V[ 83] = 0.73730145;  CURVE_OUT_V[ 83] = 3.23324362;
    CURVE_IN_V[ 84] = 0.7461846;  CURVE_OUT_V[ 84] = 3.23083964;
    CURVE_IN_V[ 85] = 0.75506775;  CURVE_OUT_V[ 85] = 3.22840439;
    CURVE_IN_V[ 86] = 0.7639509;  CURVE_OUT_V[ 86] = 3.2259376;
    CURVE_IN_V[ 87] = 0.77283405;  CURVE_OUT_V[ 87] = 3.22343898;
    CURVE_IN_V[ 88] = 0.7817172;  CURVE_OUT_V[ 88] = 3.2209082;
    CURVE_IN_V[ 89] = 0.79060035;  CURVE_OUT_V[ 89] = 3.21834492;
    CURVE_IN_V[ 90] = 0.7994835;  CURVE_OUT_V[ 90] = 3.21574876;
    CURVE_IN_V[ 91] = 0.80836665;  CURVE_OUT_V[ 91] = 3.21311931;
    CURVE_IN_V[ 92] = 0.8172498;  CURVE_OUT_V[ 92] = 3.21045614;
    CURVE_IN_V[ 93] = 0.82613295;  CURVE_OUT_V[ 93] = 3.20775881;
    CURVE_IN_V[ 94] = 0.8350161;  CURVE_OUT_V[ 94] = 3.20502684;
    CURVE_IN_V[ 95] = 0.84389925;  CURVE_OUT_V[ 95] = 3.20225974;
    CURVE_IN_V[ 96] = 0.8527824;  CURVE_OUT_V[ 96] = 3.19945698;
    CURVE_IN_V[ 97] = 0.86166555;  CURVE_OUT_V[ 97] = 3.19661804;
    CURVE_IN_V[ 98] = 0.8705487;  CURVE_OUT_V[ 98] = 3.19374235;
    CURVE_IN_V[ 99] = 0.87943185;  CURVE_OUT_V[ 99] = 3.19082932;
    CURVE_IN_V[100] = 0.888315;  CURVE_OUT_V[100] = 3.18787835;
    CURVE_IN_V[101] = 0.89719815;  CURVE_OUT_V[101] = 3.18488881;
    CURVE_IN_V[102] = 0.9060813;  CURVE_OUT_V[102] = 3.18186004;
    CURVE_IN_V[103] = 0.91496445;  CURVE_OUT_V[103] = 3.17879137;
    CURVE_IN_V[104] = 0.9238476;  CURVE_OUT_V[104] = 3.17568208;
    CURVE_IN_V[105] = 0.93273075;  CURVE_OUT_V[105] = 3.17253145;
    CURVE_IN_V[106] = 0.9416139;  CURVE_OUT_V[106] = 3.16933871;
    CURVE_IN_V[107] = 0.95049705;  CURVE_OUT_V[107] = 3.16610307;
    CURVE_IN_V[108] = 0.9593802;  CURVE_OUT_V[108] = 3.16282371;
    CURVE_IN_V[109] = 0.96826335;  CURVE_OUT_V[109] = 3.15949978;
    CURVE_IN_V[110] = 0.9771465;  CURVE_OUT_V[110] = 3.15613038;
    CURVE_IN_V[111] = 0.98602965;  CURVE_OUT_V[111] = 3.1527146;
    CURVE_IN_V[112] = 0.9949128;  CURVE_OUT_V[112] = 3.14925148;
    CURVE_IN_V[113] = 1.00379595;  CURVE_OUT_V[113] = 3.14574001;
    CURVE_IN_V[114] = 1.0126791;  CURVE_OUT_V[114] = 3.14217915;
    CURVE_IN_V[115] = 1.02156225;  CURVE_OUT_V[115] = 3.13856783;
    CURVE_IN_V[116] = 1.0304454;  CURVE_OUT_V[116] = 3.13490491;
    CURVE_IN_V[117] = 1.03932855;  CURVE_OUT_V[117] = 3.13118922;
    CURVE_IN_V[118] = 1.0482117;  CURVE_OUT_V[118] = 3.12741954;
    CURVE_IN_V[119] = 1.05709485;  CURVE_OUT_V[119] = 3.12359458;
    CURVE_IN_V[120] = 1.065978;  CURVE_OUT_V[120] = 3.11971301;
    CURVE_IN_V[121] = 1.07486115;  CURVE_OUT_V[121] = 3.11577345;
    CURVE_IN_V[122] = 1.0837443;  CURVE_OUT_V[122] = 3.11177443;
    CURVE_IN_V[123] = 1.09262745;  CURVE_OUT_V[123] = 3.10771445;
    CURVE_IN_V[124] = 1.1015106;  CURVE_OUT_V[124] = 3.10359191;
    CURVE_IN_V[125] = 1.11039375;  CURVE_OUT_V[125] = 3.09940515;
    CURVE_IN_V[126] = 1.1192769;  CURVE_OUT_V[126] = 3.09515245;
    CURVE_IN_V[127] = 1.12816005;  CURVE_OUT_V[127] = 3.09083197;
    CURVE_IN_V[128] = 1.1370432;  CURVE_OUT_V[128] = 3.08644183;
    CURVE_IN_V[129] = 1.14592635;  CURVE_OUT_V[129] = 3.08198001;
    CURVE_IN_V[130] = 1.1548095;  CURVE_OUT_V[130] = 3.07744444;
    CURVE_IN_V[131] = 1.16369265;  CURVE_OUT_V[131] = 3.07283291;
    CURVE_IN_V[132] = 1.1725758;  CURVE_OUT_V[132] = 3.06814311;
    CURVE_IN_V[133] = 1.18145895;  CURVE_OUT_V[133] = 3.06337263;
    CURVE_IN_V[134] = 1.1903421;  CURVE_OUT_V[134] = 3.05851891;
    CURVE_IN_V[135] = 1.19922525;  CURVE_OUT_V[135] = 3.05357927;
    CURVE_IN_V[136] = 1.2081084;  CURVE_OUT_V[136] = 3.04855089;
    CURVE_IN_V[137] = 1.21699155;  CURVE_OUT_V[137] = 3.04343079;
    CURVE_IN_V[138] = 1.2258747;  CURVE_OUT_V[138] = 3.03821583;
    CURVE_IN_V[139] = 1.23475785;  CURVE_OUT_V[139] = 3.03290267;
    CURVE_IN_V[140] = 1.243641;  CURVE_OUT_V[140] = 3.02748783;
    CURVE_IN_V[141] = 1.25252415;  CURVE_OUT_V[141] = 3.02196757;
    CURVE_IN_V[142] = 1.2614073;  CURVE_OUT_V[142] = 3.01633798;
    CURVE_IN_V[143] = 1.27029045;  CURVE_OUT_V[143] = 3.01059488;
    CURVE_IN_V[144] = 1.2791736;  CURVE_OUT_V[144] = 3.00473383;
    CURVE_IN_V[145] = 1.28805675;  CURVE_OUT_V[145] = 2.99875014;
    CURVE_IN_V[146] = 1.2969399;  CURVE_OUT_V[146] = 2.99263878;
    CURVE_IN_V[147] = 1.30582305;  CURVE_OUT_V[147] = 2.98639443;
    CURVE_IN_V[148] = 1.3147062;  CURVE_OUT_V[148] = 2.98001137;
    CURVE_IN_V[149] = 1.32358935;  CURVE_OUT_V[149] = 2.97348351;
    CURVE_IN_V[150] = 1.3324725;  CURVE_OUT_V[150] = 2.96680432;
    CURVE_IN_V[151] = 1.34135565;  CURVE_OUT_V[151] = 2.95996681;
    CURVE_IN_V[152] = 1.3502388;  CURVE_OUT_V[152] = 2.95296345;
    CURVE_IN_V[153] = 1.35912195;  CURVE_OUT_V[153] = 2.94578614;
    CURVE_IN_V[154] = 1.3680051;  CURVE_OUT_V[154] = 2.93842616;
    CURVE_IN_V[155] = 1.37688825;  CURVE_OUT_V[155] = 2.93087405;
    CURVE_IN_V[156] = 1.3857714;  CURVE_OUT_V[156] = 2.92311961;
    CURVE_IN_V[157] = 1.39465455;  CURVE_OUT_V[157] = 2.9151517;
    CURVE_IN_V[158] = 1.4035377;  CURVE_OUT_V[158] = 2.90695826;
    CURVE_IN_V[159] = 1.41242085;  CURVE_OUT_V[159] = 2.89852606;
    CURVE_IN_V[160] = 1.421304;  CURVE_OUT_V[160] = 2.88984066;
    CURVE_IN_V[161] = 1.43018715;  CURVE_OUT_V[161] = 2.88088618;
    CURVE_IN_V[162] = 1.4390703;  CURVE_OUT_V[162] = 2.87164512;
    CURVE_IN_V[163] = 1.44795345;  CURVE_OUT_V[163] = 2.86209811;
    CURVE_IN_V[164] = 1.4568366;  CURVE_OUT_V[164] = 2.85222367;
    CURVE_IN_V[165] = 1.46571975;  CURVE_OUT_V[165] = 2.84199781;
    CURVE_IN_V[166] = 1.4746029;  CURVE_OUT_V[166] = 2.83139368;
    CURVE_IN_V[167] = 1.48348605;  CURVE_OUT_V[167] = 2.82038101;
    CURVE_IN_V[168] = 1.4923692;  CURVE_OUT_V[168] = 2.80892557;
    CURVE_IN_V[169] = 1.50125235;  CURVE_OUT_V[169] = 2.79698832;
    CURVE_IN_V[170] = 1.5101355;  CURVE_OUT_V[170] = 2.7845245;
    CURVE_IN_V[171] = 1.51901865;  CURVE_OUT_V[171] = 2.77148242;
    CURVE_IN_V[172] = 1.5279018;  CURVE_OUT_V[172] = 2.75780185;
    CURVE_IN_V[173] = 1.53678495;  CURVE_OUT_V[173] = 2.74341199;
    CURVE_IN_V[174] = 1.5456681;  CURVE_OUT_V[174] = 2.72822879;
    CURVE_IN_V[175] = 1.55455125;  CURVE_OUT_V[175] = 2.71215128;
    CURVE_IN_V[176] = 1.5634344;  CURVE_OUT_V[176] = 2.69505666;
    CURVE_IN_V[177] = 1.57231755;  CURVE_OUT_V[177] = 2.67679342;
    CURVE_IN_V[178] = 1.5812007;  CURVE_OUT_V[178] = 2.65717165;
    CURVE_IN_V[179] = 1.59008385;  CURVE_OUT_V[179] = 2.63594917;
    CURVE_IN_V[180] = 1.598967;  CURVE_OUT_V[180] = 2.61281175;
    CURVE_IN_V[181] = 1.60785015;  CURVE_OUT_V[181] = 2.587345;
    CURVE_IN_V[182] = 1.6167333;  CURVE_OUT_V[182] = 2.55899783;
    CURVE_IN_V[183] = 1.62561645;  CURVE_OUT_V[183] = 2.52704649;
    CURVE_IN_V[184] = 1.6344996;  CURVE_OUT_V[184] = 2.49060176;
    CURVE_IN_V[185] = 1.64338275;  CURVE_OUT_V[185] = 2.44876867;
    CURVE_IN_V[186] = 1.6522659;  CURVE_OUT_V[186] = 2.40104918;
    CURVE_IN_V[187] = 1.66114905;  CURVE_OUT_V[187] = 2.34768855;
    CURVE_IN_V[188] = 1.6700322;  CURVE_OUT_V[188] = 2.2894546;
    CURVE_IN_V[189] = 1.67891535;  CURVE_OUT_V[189] = 2.22716163;
    CURVE_IN_V[190] = 1.6877985;  CURVE_OUT_V[190] = 2.16148741;
    CURVE_IN_V[191] = 1.69668165;  CURVE_OUT_V[191] = 2.09300373;
    CURVE_IN_V[192] = 1.7055648;  CURVE_OUT_V[192] = 2.02222933;
    CURVE_IN_V[193] = 1.71444795;  CURVE_OUT_V[193] = 1.94965872;
    CURVE_IN_V[194] = 1.7233311;  CURVE_OUT_V[194] = 1.87577361;
    CURVE_IN_V[195] = 1.73221425;  CURVE_OUT_V[195] = 1.80104692;
    CURVE_IN_V[196] = 1.7410974;  CURVE_OUT_V[196] = 1.72594424;
    CURVE_IN_V[197] = 1.74998055;  CURVE_OUT_V[197] = 1.65092474;
    CURVE_IN_V[198] = 1.7588637;  CURVE_OUT_V[198] = 1.57644183;
    CURVE_IN_V[199] = 1.76774685;  CURVE_OUT_V[199] = 1.50294311;
    CURVE_IN_V[200] = 1.77663;  CURVE_OUT_V[200] = 1.43086888;
    CURVE_IN_V[201] = 1.78551315;  CURVE_OUT_V[201] = 1.36064853;
    CURVE_IN_V[202] = 1.7943963;  CURVE_OUT_V[202] = 1.29269413;
    CURVE_IN_V[203] = 1.80327945;  CURVE_OUT_V[203] = 1.22739097;
    CURVE_IN_V[204] = 1.8121626;  CURVE_OUT_V[204] = 1.1650855;
    CURVE_IN_V[205] = 1.82104575;  CURVE_OUT_V[205] = 1.10607153;
    CURVE_IN_V[206] = 1.8299289;  CURVE_OUT_V[206] = 1.05057693;
    CURVE_IN_V[207] = 1.83881205;  CURVE_OUT_V[207] = 0.998753244;
    CURVE_IN_V[208] = 1.8476952;  CURVE_OUT_V[208] = 0.950671174;
    CURVE_IN_V[209] = 1.85657835;  CURVE_OUT_V[209] = 0.906323178;
    CURVE_IN_V[210] = 1.8654615;  CURVE_OUT_V[210] = 0.865630203;
    CURVE_IN_V[211] = 1.87434465;  CURVE_OUT_V[211] = 0.828443112;
    CURVE_IN_V[212] = 1.8832278;  CURVE_OUT_V[212] = 0.794533332;
    CURVE_IN_V[213] = 1.89211095;  CURVE_OUT_V[213] = 0.763590765;
    CURVE_IN_V[214] = 1.9009941;  CURVE_OUT_V[214] = 0.735253968;
    CURVE_IN_V[215] = 1.90987725;  CURVE_OUT_V[215] = 0.709160799;
    CURVE_IN_V[216] = 1.9187604;  CURVE_OUT_V[216] = 0.684986478;
    CURVE_IN_V[217] = 1.92764355;  CURVE_OUT_V[217] = 0.662457371;
    CURVE_IN_V[218] = 1.9365267;  CURVE_OUT_V[218] = 0.641349021;
    CURVE_IN_V[219] = 1.94540985;  CURVE_OUT_V[219] = 0.621478455;
    CURVE_IN_V[220] = 1.954293;  CURVE_OUT_V[220] = 0.602695952;
    CURVE_IN_V[221] = 1.96317615;  CURVE_OUT_V[221] = 0.584877999;
    CURVE_IN_V[222] = 1.9720593;  CURVE_OUT_V[222] = 0.56792173;
    CURVE_IN_V[223] = 1.98094245;  CURVE_OUT_V[223] = 0.551740633;
    CURVE_IN_V[224] = 1.9898256;  CURVE_OUT_V[224] = 0.536261275;
    CURVE_IN_V[225] = 1.99870875;  CURVE_OUT_V[225] = 0.521420776;
    CURVE_IN_V[226] = 2.0075919;  CURVE_OUT_V[226] = 0.507164865;
    CURVE_IN_V[227] = 2.01647505;  CURVE_OUT_V[227] = 0.493446354;
    CURVE_IN_V[228] = 2.0253582;  CURVE_OUT_V[228] = 0.48022394;
    CURVE_IN_V[229] = 2.03424135;  CURVE_OUT_V[229] = 0.467461248;
    CURVE_IN_V[230] = 2.0431245;  CURVE_OUT_V[230] = 0.455126064;
    CURVE_IN_V[231] = 2.05200765;  CURVE_OUT_V[231] = 0.443189714;
    CURVE_IN_V[232] = 2.0608908;  CURVE_OUT_V[232] = 0.431626551;
    CURVE_IN_V[233] = 2.06977395;  CURVE_OUT_V[233] = 0.420413541;
    CURVE_IN_V[234] = 2.0786571;  CURVE_OUT_V[234] = 0.409529908;
    CURVE_IN_V[235] = 2.08754025;  CURVE_OUT_V[235] = 0.39895685;
    CURVE_IN_V[236] = 2.0964234;  CURVE_OUT_V[236] = 0.388677287;
    CURVE_IN_V[237] = 2.10530655;  CURVE_OUT_V[237] = 0.378675658;
    CURVE_IN_V[238] = 2.1141897;  CURVE_OUT_V[238] = 0.368937743;
    CURVE_IN_V[239] = 2.12307285;  CURVE_OUT_V[239] = 0.359450512;
    CURVE_IN_V[240] = 2.131956;  CURVE_OUT_V[240] = 0.350201994;
    CURVE_IN_V[241] = 2.14083915;  CURVE_OUT_V[241] = 0.341181165;
    CURVE_IN_V[242] = 2.1497223;  CURVE_OUT_V[242] = 0.332377852;
    CURVE_IN_V[243] = 2.15860545;  CURVE_OUT_V[243] = 0.323782644;
    CURVE_IN_V[244] = 2.1674886;  CURVE_OUT_V[244] = 0.315386822;
    CURVE_IN_V[245] = 2.17637175;  CURVE_OUT_V[245] = 0.307182291;
    CURVE_IN_V[246] = 2.1852549;  CURVE_OUT_V[246] = 0.299161522;
    CURVE_IN_V[247] = 2.19413805;  CURVE_OUT_V[247] = 0.291317502;
    CURVE_IN_V[248] = 2.2030212;  CURVE_OUT_V[248] = 0.283643687;
    CURVE_IN_V[249] = 2.21190435;  CURVE_OUT_V[249] = 0.276133967;
    CURVE_IN_V[250] = 2.2207875;  CURVE_OUT_V[250] = 0.268782623;
    CURVE_IN_V[251] = 2.22967065;  CURVE_OUT_V[251] = 0.261584298;
    CURVE_IN_V[252] = 2.2385538;  CURVE_OUT_V[252] = 0.254533969;
    CURVE_IN_V[253] = 2.24743695;  CURVE_OUT_V[253] = 0.247626922;
    CURVE_IN_V[254] = 2.2563201;  CURVE_OUT_V[254] = 0.240858726;
    CURVE_IN_V[255] = 2.26520325;  CURVE_OUT_V[255] = 0.234225213;
    CURVE_IN_V[256] = 2.2740864;  CURVE_OUT_V[256] = 0.227722463;
    CURVE_IN_V[257] = 2.28296955;  CURVE_OUT_V[257] = 0.221346781;
    CURVE_IN_V[258] = 2.2918527;  CURVE_OUT_V[258] = 0.215094691;
    CURVE_IN_V[259] = 2.30073585;  CURVE_OUT_V[259] = 0.208962916;
    CURVE_IN_V[260] = 2.309619;  CURVE_OUT_V[260] = 0.202948374;
    CURVE_IN_V[261] = 2.31850215;  CURVE_OUT_V[261] = 0.197048172;
    CURVE_IN_V[262] = 2.3273853;  CURVE_OUT_V[262] = 0.191259604;
    CURVE_IN_V[263] = 2.33626845;  CURVE_OUT_V[263] = 0.185580162;
    CURVE_IN_V[264] = 2.3451516;  CURVE_OUT_V[264] = 0.180007565;
    CURVE_IN_V[265] = 2.35403475;  CURVE_OUT_V[265] = 0.174539818;
    CURVE_IN_V[266] = 2.3629179;  CURVE_OUT_V[266] = 0.169175337;
    CURVE_IN_V[267] = 2.37180105;  CURVE_OUT_V[267] = 0.163913149;
    CURVE_IN_V[268] = 2.3806842;  CURVE_OUT_V[268] = 0.158753011;
    CURVE_IN_V[269] = 2.38956735;  CURVE_OUT_V[269] = 0.153694753;
    CURVE_IN_V[270] = 2.3984505;  CURVE_OUT_V[270] = 0.148736559;
    CURVE_IN_V[271] = 2.40733365;  CURVE_OUT_V[271] = 0.143874638;
    CURVE_IN_V[272] = 2.4162168;  CURVE_OUT_V[272] = 0.13910501;
    CURVE_IN_V[273] = 2.42509995;  CURVE_OUT_V[273] = 0.134424554;
    CURVE_IN_V[274] = 2.4339831;  CURVE_OUT_V[274] = 0.129830933;
    CURVE_IN_V[275] = 2.44286625;  CURVE_OUT_V[275] = 0.125322297;
    CURVE_IN_V[276] = 2.4517494;  CURVE_OUT_V[276] = 0.120897089;
    CURVE_IN_V[277] = 2.46063255;  CURVE_OUT_V[277] = 0.116553949;
    CURVE_IN_V[278] = 2.4695157;  CURVE_OUT_V[278] = 0.112291653;
    CURVE_IN_V[279] = 2.47839885;  CURVE_OUT_V[279] = 0.108109089;
    CURVE_IN_V[280] = 2.487282;  CURVE_OUT_V[280] = 0.104005245;
    CURVE_IN_V[281] = 2.49616515;  CURVE_OUT_V[281] = 0.0999791922;
    CURVE_IN_V[282] = 2.5050483;  CURVE_OUT_V[282] = 0.0960300912;
    CURVE_IN_V[283] = 2.51393145;  CURVE_OUT_V[283] = 0.0921571834;
    CURVE_IN_V[284] = 2.5228146;  CURVE_OUT_V[284] = 0.0883597935;
    CURVE_IN_V[285] = 2.53169775;  CURVE_OUT_V[285] = 0.0846373313;
    CURVE_IN_V[286] = 2.5405809;  CURVE_OUT_V[286] = 0.0809892932;
    CURVE_IN_V[287] = 2.54946405;  CURVE_OUT_V[287] = 0.0774152661;
    CURVE_IN_V[288] = 2.5583472;  CURVE_OUT_V[288] = 0.0739149313;
    CURVE_IN_V[289] = 2.56723035;  CURVE_OUT_V[289] = 0.0704880692;
    CURVE_IN_V[290] = 2.5761135;  CURVE_OUT_V[290] = 0.0671345648;
    CURVE_IN_V[291] = 2.58499665;  CURVE_OUT_V[291] = 0.0638544136;
    CURVE_IN_V[292] = 2.5938798;  CURVE_OUT_V[292] = 0.0606477279;
    CURVE_IN_V[293] = 2.60276295;  CURVE_OUT_V[293] = 0.0575147431;
    CURVE_IN_V[294] = 2.6116461;  CURVE_OUT_V[294] = 0.0544558251;
    CURVE_IN_V[295] = 2.62052925;  CURVE_OUT_V[295] = 0.0514714759;
    CURVE_IN_V[296] = 2.6294124;  CURVE_OUT_V[296] = 0.0485623403;
    CURVE_IN_V[297] = 2.63829555;  CURVE_OUT_V[297] = 0.0457292109;
    CURVE_IN_V[298] = 2.6471787;  CURVE_OUT_V[298] = 0.0429730316;
    CURVE_IN_V[299] = 2.65606185;  CURVE_OUT_V[299] = 0.0402949003;
    CURVE_IN_V[300] = 2.664945;  CURVE_OUT_V[300] = 0.0376960678;
    CURVE_IN_V[301] = 2.67382815;  CURVE_OUT_V[301] = 0.0351779344;
    CURVE_IN_V[302] = 2.6827113;  CURVE_OUT_V[302] = 0.0327420418;
    CURVE_IN_V[303] = 2.69159445;  CURVE_OUT_V[303] = 0.0303900604;
    CURVE_IN_V[304] = 2.7004776;  CURVE_OUT_V[304] = 0.0281237705;
    CURVE_IN_V[305] = 2.70936075;  CURVE_OUT_V[305] = 0.0259450365;
    CURVE_IN_V[306] = 2.7182439;  CURVE_OUT_V[306] = 0.0238557737;
    CURVE_IN_V[307] = 2.72712705;  CURVE_OUT_V[307] = 0.0218579066;
    CURVE_IN_V[308] = 2.7360102;  CURVE_OUT_V[308] = 0.0199533178;
    CURVE_IN_V[309] = 2.74489335;  CURVE_OUT_V[309] = 0.0181437889;
    CURVE_IN_V[310] = 2.7537765;  CURVE_OUT_V[310] = 0.0164309322;
    CURVE_IN_V[311] = 2.76265965;  CURVE_OUT_V[311] = 0.0148161157;
    CURVE_IN_V[312] = 2.7715428;  CURVE_OUT_V[312] = 0.0133003822;
    CURVE_IN_V[313] = 2.78042595;  CURVE_OUT_V[313] = 0.0118843665;
    CURVE_IN_V[314] = 2.7893091;  CURVE_OUT_V[314] = 0.0105682133;
    CURVE_IN_V[315] = 2.79819225;  CURVE_OUT_V[315] = 0.00935150096;
    CURVE_IN_V[316] = 2.8070754;  CURVE_OUT_V[316] = 0.00823317578;
    CURVE_IN_V[317] = 2.81595855;  CURVE_OUT_V[317] = 0.00721150239;
    CURVE_IN_V[318] = 2.8248417;  CURVE_OUT_V[318] = 0.00628403513;
    CURVE_IN_V[319] = 2.83372485;  CURVE_OUT_V[319] = 0.00544761492;
    CURVE_IN_V[320] = 2.842608;  CURVE_OUT_V[320] = 0.00469839449;
    CURVE_IN_V[321] = 2.85149115;  CURVE_OUT_V[321] = 0.0040318932;
    CURVE_IN_V[322] = 2.8603743;  CURVE_OUT_V[322] = 0.00344308028;
    CURVE_IN_V[323] = 2.86925745;  CURVE_OUT_V[323] = 0.00292648288;
    CURVE_IN_V[324] = 2.8781406;  CURVE_OUT_V[324] = 0.00247631308;
    CURVE_IN_V[325] = 2.88702375;  CURVE_OUT_V[325] = 0.00208660617;
    CURVE_IN_V[326] = 2.8959069;  CURVE_OUT_V[326] = 0.00175136142;
    CURVE_IN_V[327] = 2.90479005;  CURVE_OUT_V[327] = 0.00146467651;
    CURVE_IN_V[328] = 2.9136732;  CURVE_OUT_V[328] = 0.00122086742;
    CURVE_IN_V[329] = 2.92255635;  CURVE_OUT_V[329] = 0.00101456779;
    CURVE_IN_V[330] = 2.9314395;  CURVE_OUT_V[330] = 0.000840803494;
    CURVE_IN_V[331] = 2.94032265;  CURVE_OUT_V[331] = 0.00069504139;
    CURVE_IN_V[332] = 2.9492058;  CURVE_OUT_V[332] = 0.000573213132;
    CURVE_IN_V[333] = 2.95808895;  CURVE_OUT_V[333] = 0.000471717156;
    CURVE_IN_V[334] = 2.9669721;  CURVE_OUT_V[334] = 0.000387403096;
    CURVE_IN_V[335] = 2.97585525;  CURVE_OUT_V[335] = 0.000317543415;
    CURVE_IN_V[336] = 2.9847384;  CURVE_OUT_V[336] = 0.000259796949;
    CURVE_IN_V[337] = 2.99362155;  CURVE_OUT_V[337] = 0.000212168389;
    CURVE_IN_V[338] = 3.0025047;  CURVE_OUT_V[338] = 0.000172966958;
    CURVE_IN_V[339] = 3.01138785;  CURVE_OUT_V[339] = 0.000140766556;
    CURVE_IN_V[340] = 3.020271;  CURVE_OUT_V[340] = 0.000114368822;
    CURVE_IN_V[341] = 3.02915415;  CURVE_OUT_V[341] = 9.2769877e-05;
    CURVE_IN_V[342] = 3.0380373;  CURVE_OUT_V[342] = 7.51309938e-05;
    CURVE_IN_V[343] = 3.04692045;  CURVE_OUT_V[343] = 6.07531061e-05;
    CURVE_IN_V[344] = 3.0558036;  CURVE_OUT_V[344] = 4.90548765e-05;
    CURVE_IN_V[345] = 3.06468675;  CURVE_OUT_V[345] = 3.95539536e-05;
    CURVE_IN_V[346] = 3.0735699;  CURVE_OUT_V[346] = 3.18510232e-05;
    CURVE_IN_V[347] = 3.08245305;  CURVE_OUT_V[347] = 2.56162756e-05;
    CURVE_IN_V[348] = 3.0913362;  CURVE_OUT_V[348] = 2.05779478e-05;
    CURVE_IN_V[349] = 3.10021935;  CURVE_OUT_V[349] = 1.6512639e-05;
    CURVE_IN_V[350] = 3.1091025;  CURVE_OUT_V[350] = 1.32371408e-05;
    CURVE_IN_V[351] = 3.11798565;  CURVE_OUT_V[351] = 1.06015599e-05;
    CURVE_IN_V[352] = 3.1268688;  CURVE_OUT_V[352] = 8.4835422e-06;
    CURVE_IN_V[353] = 3.13575195;  CURVE_OUT_V[353] = 6.78343628e-06;
    CURVE_IN_V[354] = 3.1446351;  CURVE_OUT_V[354] = 5.42025433e-06;
    CURVE_IN_V[355] = 3.15351825;  CURVE_OUT_V[355] = 4.32831065e-06;
    CURVE_IN_V[356] = 3.1624014;  CURVE_OUT_V[356] = 3.45443257e-06;
    CURVE_IN_V[357] = 3.17128455;  CURVE_OUT_V[357] = 2.75565408e-06;
    CURVE_IN_V[358] = 3.1801677;  CURVE_OUT_V[358] = 2.19731475e-06;
    CURVE_IN_V[359] = 3.18905085;  CURVE_OUT_V[359] = 1.7514975e-06;
    CURVE_IN_V[360] = 3.197934;  CURVE_OUT_V[360] = 1.3957488e-06;
    CURVE_IN_V[361] = 3.20681715;  CURVE_OUT_V[361] = 1.11203307e-06;
    CURVE_IN_V[362] = 3.2157003;  CURVE_OUT_V[362] = 8.85880798e-07;
    CURVE_IN_V[363] = 3.22458345;  CURVE_OUT_V[363] = 7.05696146e-07;
    CURVE_IN_V[364] = 3.2334666;  CURVE_OUT_V[364] = 5.62195457e-07;
    CURVE_IN_V[365] = 3.24234975;  CURVE_OUT_V[365] = 4.47952925e-07;
    CURVE_IN_V[366] = 3.2512329;  CURVE_OUT_V[366] = 3.5703365e-07;
    CURVE_IN_V[367] = 3.26011605;  CURVE_OUT_V[367] = 2.84697802e-07;
    CURVE_IN_V[368] = 3.2689992;  CURVE_OUT_V[368] = 2.27162495e-07;
    CURVE_IN_V[369] = 3.27788235;  CURVE_OUT_V[369] = 1.81410395e-07;
    CURVE_IN_V[370] = 3.2867655;  CURVE_OUT_V[370] = 1.45036088e-07;
    CURVE_IN_V[371] = 3.29564865;  CURVE_OUT_V[371] = 1.16122909e-07;
    CURVE_IN_V[372] = 3.3045318;  CURVE_OUT_V[372] = 9.31442995e-08;
    CURVE_IN_V[373] = 3.31341495;  CURVE_OUT_V[373] = 7.48848778e-08;
    CURVE_IN_V[374] = 3.3222981;  CURVE_OUT_V[374] = 6.03773463e-08;
    CURVE_IN_V[375] = 3.33118125;  CURVE_OUT_V[375] = 4.88520918e-08;
    CURVE_IN_V[376] = 3.3400644;  CURVE_OUT_V[376] = 3.96969562e-08;
    CURVE_IN_V[377] = 3.34894755;  CURVE_OUT_V[377] = 3.24251433e-08;
    CURVE_IN_V[378] = 3.3578307;  CURVE_OUT_V[378] = 2.66496327e-08;
    CURVE_IN_V[379] = 3.36671385;  CURVE_OUT_V[379] = 2.20627901e-08;
    CURVE_IN_V[380] = 3.375597;  CURVE_OUT_V[380] = 1.84201267e-08;
    CURVE_IN_V[381] = 3.38448015;  CURVE_OUT_V[381] = 1.55273683e-08;
    CURVE_IN_V[382] = 3.3933633;  CURVE_OUT_V[382] = 1.32301636e-08;
    CURVE_IN_V[383] = 3.40224645;  CURVE_OUT_V[383] = 1.14058957e-08;
    CURVE_IN_V[384] = 3.4111296;  CURVE_OUT_V[384] = 9.95716783e-09;
    CURVE_IN_V[385] = 3.42001275;  CURVE_OUT_V[385] = 8.80662368e-09;
    CURVE_IN_V[386] = 3.4288959;  CURVE_OUT_V[386] = 7.89283007e-09;
    CURVE_IN_V[387] = 3.43777905;  CURVE_OUT_V[387] = 7.16700221e-09;
    CURVE_IN_V[388] = 3.4466622;  CURVE_OUT_V[388] = 6.59040145e-09;
    CURVE_IN_V[389] = 3.45554535;  CURVE_OUT_V[389] = 6.13227079e-09;
    CURVE_IN_V[390] = 3.4644285;  CURVE_OUT_V[390] = 5.76818917e-09;
    CURVE_IN_V[391] = 3.47331165;  CURVE_OUT_V[391] = 5.47876865e-09;
    CURVE_IN_V[392] = 3.4821948;  CURVE_OUT_V[392] = 5.24861713e-09;
    CURVE_IN_V[393] = 3.49107795;  CURVE_OUT_V[393] = 5.06551529e-09;
    CURVE_IN_V[394] = 3.4999611;  CURVE_OUT_V[394] = 4.9197635e-09;
    CURVE_IN_V[395] = 3.50884425;  CURVE_OUT_V[395] = 4.80366155e-09;
    CURVE_IN_V[396] = 3.5177274;  CURVE_OUT_V[396] = 4.71109729e-09;
    CURVE_IN_V[397] = 3.52661055;  CURVE_OUT_V[397] = 4.63721887e-09;
    CURVE_IN_V[398] = 3.5354937;  CURVE_OUT_V[398] = 4.5781751e-09;
    CURVE_IN_V[399] = 3.54437685;  CURVE_OUT_V[399] = 4.53090943e-09;
    CURVE_IN_V[400] = 3.55326;  CURVE_OUT_V[400] = 4.492995e-09;
    curve_loaded = 1'b1;
  endfunction


  // Pin capacitance of in_v, published on in_c with a pin count of 1 (see NOTE 16).
  localparam real C_PIN_IN = 8.328982979e-15;  // F, measured (see NOTE 16)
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
//         and back by a ramp of 274.6 ps 10%-90%, as (charge in on the rise -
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
//         (936.1 ps, the longest edge in the table). The DC transfer is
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
//         is 12.3 ps linear in load and 48.5 ps linear in log(load). Outside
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
// NOTE 16. Pin capacitance of in: 8.329 fF. Measured in ngspice on the block
//          alone at instance ro_vco/xinv11 of the parent netlist, its
//          supplies at their DC levels, the pin driven 4.493e-09 V to 3.3 V
//          and back by a ramp of 274.6 ps 10%-90%, as (charge in on the rise
//          - charge in on the fall) / (2 x swing), which cancels static
//          conduction (residual 1.8% of the capacitive charge). The block's
//          own output is at the load the parent puts on it (ro_vco/outm2
//          40.73 fF): the Miller charge through the gate-drain capacitance
//          depends on how far the output moves during the input ramp.
//
// NOTE 17. Superposition. On net outm2 at ro_vco/xinv11 the published pin
//          capacitances (xinv12 inv2.in 24.01 fF; 24.01 fF, each measured on
//          its own block at its own centred slew) plus the fixed part no
//          model publishes (16.09 fF: ro_vco/xinv2 (driver gaincell.out-),
//          ro_vco/xinv3 (input pin gaincell.in+); measured as C_EFF with only
//          those cards attached) come to 40.1 fF, against 40.73 fF for the
//          whole node: -1.55%. The bound is 5%: the two measurements repeat
//          to 0.1% between step sizes, and C_EFF moves about 1.2% for a 25%
//          change of slew, so 5% admits a receiver centred within about 2x of
//          this driver's slew.
