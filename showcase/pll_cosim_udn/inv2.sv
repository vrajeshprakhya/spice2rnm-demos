`timescale 1fs/1fs
// inv2: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 193.5 ps rising, 225.1 ps falling), 0.5x..2x.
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
  localparam real V_THRESHOLD = 1.724864594;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999948;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 2.15561864e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999741;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.7860384;  // V, 10%-90% of the characterized input range, 0.0..3.482548 V

  // Edge timing by input slew (see NOTE 6)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;            // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;   // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 5.628274577e-10;  // s, longest input-event gap read as one ramp (see NOTE 7)
  localparam real T_QUIET_S       = 1.014697205e-09;  // s, settle delay for a change that does not cross (see NOTE 8)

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
  localparam real LOAD_ALLOW_S     = 7.863898966e-12;  // s, the load axis's worst interpolation error
  localparam bit  LOAD_LOG_INTERP  = 1'b0;             // the load axis is interpolated in log(load)

  // Slew x load tables, set by their initializers and never written (see NOTE 10)
  real SLEW_S [0:N_SLEW-1] = '{9.672993027e-11, 1.420813163e-10, 2.086954925e-10, 3.06541421e-10, 4.502619661e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 9.98e-14, 1.996e-13, 3.992e-13, 7.984e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.592001715e-11, 4.090741e-11, 4.652890371e-11, 5.279413699e-11, 5.968060186e-11},
    '{7.885978457e-11, 8.974651332e-11, 1.037292127e-10, 1.203479224e-10, 1.394875601e-10},
    '{1.176429208e-10, 1.279602439e-10, 1.438090402e-10, 1.664129027e-10, 1.935560317e-10},
    '{1.957502702e-10, 2.055303047e-10, 2.204918047e-10, 2.43396261e-10, 2.783151493e-10},
    '{3.524153153e-10, 3.617762142e-10, 3.759623166e-10, 3.975506831e-10, 4.304928604e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.44166689e-11, 4.827586211e-11, 5.323468485e-11, 5.917334261e-11, 6.596948221e-11},
    '{1.126580746e-10, 1.192052948e-10, 1.299679334e-10, 1.428682236e-10, 1.588429313e-10},
    '{1.79628441e-10, 1.853659527e-10, 1.949264652e-10, 2.10590057e-10, 2.3243034e-10},
    '{3.138691643e-10, 3.189456866e-10, 3.272589987e-10, 3.408932698e-10, 3.631037248e-10},
    '{5.824539556e-10, 5.870887372e-10, 5.94449166e-10, 6.062794563e-10, 6.254375793e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.478008882e-11, 3.116899285e-11, 4.008086223e-11, 5.210079584e-11, 6.83231347e-11},
    '{5.789225216e-11, 6.239954059e-11, 7.14872727e-11, 8.692192558e-11, 1.085686172e-10},
    '{9.772532954e-11, 9.939991686e-11, 1.048581588e-10, 1.167545899e-10, 1.38602003e-10},
    '{1.810562869e-10, 1.810562105e-10, 1.818320741e-10, 1.874090353e-10, 2.016819727e-10},
    '{3.47718362e-10, 3.477184327e-10, 3.477183976e-10, 3.477190225e-10, 3.51433609e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.038128061e-11, 3.543497677e-11, 4.271081605e-11, 5.357391251e-11, 6.87607148e-11},
    '{9.269844009e-11, 9.55099062e-11, 1.01663333e-10, 1.130723789e-10, 1.307154096e-10},
    '{1.616999771e-10, 1.617503158e-10, 1.647772272e-10, 1.725542258e-10, 1.877789956e-10},
    '{3.002601712e-10, 3.002602346e-10, 3.002606291e-10, 3.020757712e-10, 3.108209041e-10},
    '{5.773804638e-10, 5.773806105e-10, 5.773807079e-10, 5.773808574e-10, 5.774510891e-10}};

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
  localparam real DOMAIN_HI  = 3.482548;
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
    CURVE_IN_V[  1] = 0.00870637;  CURVE_OUT_V[  1] = 3.29999936;
    CURVE_IN_V[  2] = 0.01741274;  CURVE_OUT_V[  2] = 3.2999992;
    CURVE_IN_V[  3] = 0.02611911;  CURVE_OUT_V[  3] = 3.29999901;
    CURVE_IN_V[  4] = 0.03482548;  CURVE_OUT_V[  4] = 3.29999877;
    CURVE_IN_V[  5] = 0.04353185;  CURVE_OUT_V[  5] = 3.29999847;
    CURVE_IN_V[  6] = 0.05223822;  CURVE_OUT_V[  6] = 3.29999811;
    CURVE_IN_V[  7] = 0.06094459;  CURVE_OUT_V[  7] = 3.29999765;
    CURVE_IN_V[  8] = 0.06965096;  CURVE_OUT_V[  8] = 3.29999709;
    CURVE_IN_V[  9] = 0.07835733;  CURVE_OUT_V[  9] = 3.29999639;
    CURVE_IN_V[ 10] = 0.0870637;  CURVE_OUT_V[ 10] = 3.29999553;
    CURVE_IN_V[ 11] = 0.09577007;  CURVE_OUT_V[ 11] = 3.29999446;
    CURVE_IN_V[ 12] = 0.10447644;  CURVE_OUT_V[ 12] = 3.29999315;
    CURVE_IN_V[ 13] = 0.11318281;  CURVE_OUT_V[ 13] = 3.29999153;
    CURVE_IN_V[ 14] = 0.12188918;  CURVE_OUT_V[ 14] = 3.29998954;
    CURVE_IN_V[ 15] = 0.13059555;  CURVE_OUT_V[ 15] = 3.29998708;
    CURVE_IN_V[ 16] = 0.13930192;  CURVE_OUT_V[ 16] = 3.29998406;
    CURVE_IN_V[ 17] = 0.14800829;  CURVE_OUT_V[ 17] = 3.29998035;
    CURVE_IN_V[ 18] = 0.15671466;  CURVE_OUT_V[ 18] = 3.2999758;
    CURVE_IN_V[ 19] = 0.16542103;  CURVE_OUT_V[ 19] = 3.29997024;
    CURVE_IN_V[ 20] = 0.1741274;  CURVE_OUT_V[ 20] = 3.29996343;
    CURVE_IN_V[ 21] = 0.18283377;  CURVE_OUT_V[ 21] = 3.29995511;
    CURVE_IN_V[ 22] = 0.19154014;  CURVE_OUT_V[ 22] = 3.29994497;
    CURVE_IN_V[ 23] = 0.20024651;  CURVE_OUT_V[ 23] = 3.29993264;
    CURVE_IN_V[ 24] = 0.20895288;  CURVE_OUT_V[ 24] = 3.29991765;
    CURVE_IN_V[ 25] = 0.21765925;  CURVE_OUT_V[ 25] = 3.29989947;
    CURVE_IN_V[ 26] = 0.22636562;  CURVE_OUT_V[ 26] = 3.29987746;
    CURVE_IN_V[ 27] = 0.23507199;  CURVE_OUT_V[ 27] = 3.29985087;
    CURVE_IN_V[ 28] = 0.24377836;  CURVE_OUT_V[ 28] = 3.29981881;
    CURVE_IN_V[ 29] = 0.25248473;  CURVE_OUT_V[ 29] = 3.29978023;
    CURVE_IN_V[ 30] = 0.2611911;  CURVE_OUT_V[ 30] = 3.29973389;
    CURVE_IN_V[ 31] = 0.26989747;  CURVE_OUT_V[ 31] = 3.29967836;
    CURVE_IN_V[ 32] = 0.27860384;  CURVE_OUT_V[ 32] = 3.29961198;
    CURVE_IN_V[ 33] = 0.28731021;  CURVE_OUT_V[ 33] = 3.2995328;
    CURVE_IN_V[ 34] = 0.29601658;  CURVE_OUT_V[ 34] = 3.29943861;
    CURVE_IN_V[ 35] = 0.30472295;  CURVE_OUT_V[ 35] = 3.29932688;
    CURVE_IN_V[ 36] = 0.31342932;  CURVE_OUT_V[ 36] = 3.29919476;
    CURVE_IN_V[ 37] = 0.32213569;  CURVE_OUT_V[ 37] = 3.29903907;
    CURVE_IN_V[ 38] = 0.33084206;  CURVE_OUT_V[ 38] = 3.29885628;
    CURVE_IN_V[ 39] = 0.33954843;  CURVE_OUT_V[ 39] = 3.29864258;
    CURVE_IN_V[ 40] = 0.3482548;  CURVE_OUT_V[ 40] = 3.29839387;
    CURVE_IN_V[ 41] = 0.35696117;  CURVE_OUT_V[ 41] = 3.29810584;
    CURVE_IN_V[ 42] = 0.36566754;  CURVE_OUT_V[ 42] = 3.29777406;
    CURVE_IN_V[ 43] = 0.37437391;  CURVE_OUT_V[ 43] = 3.29739404;
    CURVE_IN_V[ 44] = 0.38308028;  CURVE_OUT_V[ 44] = 3.29696136;
    CURVE_IN_V[ 45] = 0.39178665;  CURVE_OUT_V[ 45] = 3.29647177;
    CURVE_IN_V[ 46] = 0.40049302;  CURVE_OUT_V[ 46] = 3.29592134;
    CURVE_IN_V[ 47] = 0.40919939;  CURVE_OUT_V[ 47] = 3.29530651;
    CURVE_IN_V[ 48] = 0.41790576;  CURVE_OUT_V[ 48] = 3.29462426;
    CURVE_IN_V[ 49] = 0.42661213;  CURVE_OUT_V[ 49] = 3.29387212;
    CURVE_IN_V[ 50] = 0.4353185;  CURVE_OUT_V[ 50] = 3.29304825;
    CURVE_IN_V[ 51] = 0.44402487;  CURVE_OUT_V[ 51] = 3.29215149;
    CURVE_IN_V[ 52] = 0.45273124;  CURVE_OUT_V[ 52] = 3.29118133;
    CURVE_IN_V[ 53] = 0.46143761;  CURVE_OUT_V[ 53] = 3.29013787;
    CURVE_IN_V[ 54] = 0.47014398;  CURVE_OUT_V[ 54] = 3.28902182;
    CURVE_IN_V[ 55] = 0.47885035;  CURVE_OUT_V[ 55] = 3.2878344;
    CURVE_IN_V[ 56] = 0.48755672;  CURVE_OUT_V[ 56] = 3.28657726;
    CURVE_IN_V[ 57] = 0.49626309;  CURVE_OUT_V[ 57] = 3.28525242;
    CURVE_IN_V[ 58] = 0.50496946;  CURVE_OUT_V[ 58] = 3.28386217;
    CURVE_IN_V[ 59] = 0.51367583;  CURVE_OUT_V[ 59] = 3.282409;
    CURVE_IN_V[ 60] = 0.5223822;  CURVE_OUT_V[ 60] = 3.2808955;
    CURVE_IN_V[ 61] = 0.53108857;  CURVE_OUT_V[ 61] = 3.27932432;
    CURVE_IN_V[ 62] = 0.53979494;  CURVE_OUT_V[ 62] = 3.27769809;
    CURVE_IN_V[ 63] = 0.54850131;  CURVE_OUT_V[ 63] = 3.27601936;
    CURVE_IN_V[ 64] = 0.55720768;  CURVE_OUT_V[ 64] = 3.2742906;
    CURVE_IN_V[ 65] = 0.56591405;  CURVE_OUT_V[ 65] = 3.27251414;
    CURVE_IN_V[ 66] = 0.57462042;  CURVE_OUT_V[ 66] = 3.27069215;
    CURVE_IN_V[ 67] = 0.58332679;  CURVE_OUT_V[ 67] = 3.26882662;
    CURVE_IN_V[ 68] = 0.59203316;  CURVE_OUT_V[ 68] = 3.26691938;
    CURVE_IN_V[ 69] = 0.60073953;  CURVE_OUT_V[ 69] = 3.26497208;
    CURVE_IN_V[ 70] = 0.6094459;  CURVE_OUT_V[ 70] = 3.26298617;
    CURVE_IN_V[ 71] = 0.61815227;  CURVE_OUT_V[ 71] = 3.26096296;
    CURVE_IN_V[ 72] = 0.62685864;  CURVE_OUT_V[ 72] = 3.25890355;
    CURVE_IN_V[ 73] = 0.63556501;  CURVE_OUT_V[ 73] = 3.25680893;
    CURVE_IN_V[ 74] = 0.64427138;  CURVE_OUT_V[ 74] = 3.2546799;
    CURVE_IN_V[ 75] = 0.65297775;  CURVE_OUT_V[ 75] = 3.25251717;
    CURVE_IN_V[ 76] = 0.66168412;  CURVE_OUT_V[ 76] = 3.25032129;
    CURVE_IN_V[ 77] = 0.67039049;  CURVE_OUT_V[ 77] = 3.2480927;
    CURVE_IN_V[ 78] = 0.67909686;  CURVE_OUT_V[ 78] = 3.24583175;
    CURVE_IN_V[ 79] = 0.68780323;  CURVE_OUT_V[ 79] = 3.24353869;
    CURVE_IN_V[ 80] = 0.6965096;  CURVE_OUT_V[ 80] = 3.24121367;
    CURVE_IN_V[ 81] = 0.70521597;  CURVE_OUT_V[ 81] = 3.23885679;
    CURVE_IN_V[ 82] = 0.71392234;  CURVE_OUT_V[ 82] = 3.23646806;
    CURVE_IN_V[ 83] = 0.72262871;  CURVE_OUT_V[ 83] = 3.23404745;
    CURVE_IN_V[ 84] = 0.73133508;  CURVE_OUT_V[ 84] = 3.23159484;
    CURVE_IN_V[ 85] = 0.74004145;  CURVE_OUT_V[ 85] = 3.22911008;
    CURVE_IN_V[ 86] = 0.74874782;  CURVE_OUT_V[ 86] = 3.22659299;
    CURVE_IN_V[ 87] = 0.75745419;  CURVE_OUT_V[ 87] = 3.22404332;
    CURVE_IN_V[ 88] = 0.76616056;  CURVE_OUT_V[ 88] = 3.2214608;
    CURVE_IN_V[ 89] = 0.77486693;  CURVE_OUT_V[ 89] = 3.21884513;
    CURVE_IN_V[ 90] = 0.7835733;  CURVE_OUT_V[ 90] = 3.21619595;
    CURVE_IN_V[ 91] = 0.79227967;  CURVE_OUT_V[ 91] = 3.21351289;
    CURVE_IN_V[ 92] = 0.80098604;  CURVE_OUT_V[ 92] = 3.21079557;
    CURVE_IN_V[ 93] = 0.80969241;  CURVE_OUT_V[ 93] = 3.20804356;
    CURVE_IN_V[ 94] = 0.81839878;  CURVE_OUT_V[ 94] = 3.2052564;
    CURVE_IN_V[ 95] = 0.82710515;  CURVE_OUT_V[ 95] = 3.20243362;
    CURVE_IN_V[ 96] = 0.83581152;  CURVE_OUT_V[ 96] = 3.19957474;
    CURVE_IN_V[ 97] = 0.84451789;  CURVE_OUT_V[ 97] = 3.19667921;
    CURVE_IN_V[ 98] = 0.85322426;  CURVE_OUT_V[ 98] = 3.19374651;
    CURVE_IN_V[ 99] = 0.86193063;  CURVE_OUT_V[ 99] = 3.19077606;
    CURVE_IN_V[100] = 0.870637;  CURVE_OUT_V[100] = 3.18776728;
    CURVE_IN_V[101] = 0.87934337;  CURVE_OUT_V[101] = 3.18471954;
    CURVE_IN_V[102] = 0.88804974;  CURVE_OUT_V[102] = 3.18163222;
    CURVE_IN_V[103] = 0.89675611;  CURVE_OUT_V[103] = 3.17850465;
    CURVE_IN_V[104] = 0.90546248;  CURVE_OUT_V[104] = 3.17533614;
    CURVE_IN_V[105] = 0.91416885;  CURVE_OUT_V[105] = 3.17212598;
    CURVE_IN_V[106] = 0.92287522;  CURVE_OUT_V[106] = 3.16887341;
    CURVE_IN_V[107] = 0.93158159;  CURVE_OUT_V[107] = 3.16557768;
    CURVE_IN_V[108] = 0.94028796;  CURVE_OUT_V[108] = 3.16223798;
    CURVE_IN_V[109] = 0.94899433;  CURVE_OUT_V[109] = 3.15885348;
    CURVE_IN_V[110] = 0.9577007;  CURVE_OUT_V[110] = 3.15542331;
    CURVE_IN_V[111] = 0.96640707;  CURVE_OUT_V[111] = 3.15194658;
    CURVE_IN_V[112] = 0.97511344;  CURVE_OUT_V[112] = 3.14842235;
    CURVE_IN_V[113] = 0.98381981;  CURVE_OUT_V[113] = 3.14484965;
    CURVE_IN_V[114] = 0.99252618;  CURVE_OUT_V[114] = 3.14122747;
    CURVE_IN_V[115] = 1.00123255;  CURVE_OUT_V[115] = 3.13755476;
    CURVE_IN_V[116] = 1.00993892;  CURVE_OUT_V[116] = 3.13383042;
    CURVE_IN_V[117] = 1.01864529;  CURVE_OUT_V[117] = 3.13005332;
    CURVE_IN_V[118] = 1.02735166;  CURVE_OUT_V[118] = 3.12622227;
    CURVE_IN_V[119] = 1.03605803;  CURVE_OUT_V[119] = 3.12233604;
    CURVE_IN_V[120] = 1.0447644;  CURVE_OUT_V[120] = 3.11839332;
    CURVE_IN_V[121] = 1.05347077;  CURVE_OUT_V[121] = 3.11439279;
    CURVE_IN_V[122] = 1.06217714;  CURVE_OUT_V[122] = 3.11033303;
    CURVE_IN_V[123] = 1.07088351;  CURVE_OUT_V[123] = 3.10621258;
    CURVE_IN_V[124] = 1.07958988;  CURVE_OUT_V[124] = 3.10202991;
    CURVE_IN_V[125] = 1.08829625;  CURVE_OUT_V[125] = 3.09778342;
    CURVE_IN_V[126] = 1.09700262;  CURVE_OUT_V[126] = 3.09347144;
    CURVE_IN_V[127] = 1.10570899;  CURVE_OUT_V[127] = 3.08909222;
    CURVE_IN_V[128] = 1.11441536;  CURVE_OUT_V[128] = 3.08464393;
    CURVE_IN_V[129] = 1.12312173;  CURVE_OUT_V[129] = 3.08012465;
    CURVE_IN_V[130] = 1.1318281;  CURVE_OUT_V[130] = 3.07553238;
    CURVE_IN_V[131] = 1.14053447;  CURVE_OUT_V[131] = 3.07086501;
    CURVE_IN_V[132] = 1.14924084;  CURVE_OUT_V[132] = 3.06612034;
    CURVE_IN_V[133] = 1.15794721;  CURVE_OUT_V[133] = 3.06129603;
    CURVE_IN_V[134] = 1.16665358;  CURVE_OUT_V[134] = 3.05638965;
    CURVE_IN_V[135] = 1.17535995;  CURVE_OUT_V[135] = 3.05139865;
    CURVE_IN_V[136] = 1.18406632;  CURVE_OUT_V[136] = 3.04632033;
    CURVE_IN_V[137] = 1.19277269;  CURVE_OUT_V[137] = 3.04115185;
    CURVE_IN_V[138] = 1.20147906;  CURVE_OUT_V[138] = 3.03589021;
    CURVE_IN_V[139] = 1.21018543;  CURVE_OUT_V[139] = 3.03053226;
    CURVE_IN_V[140] = 1.2188918;  CURVE_OUT_V[140] = 3.02507468;
    CURVE_IN_V[141] = 1.22759817;  CURVE_OUT_V[141] = 3.01951393;
    CURVE_IN_V[142] = 1.23630454;  CURVE_OUT_V[142] = 3.0138463;
    CURVE_IN_V[143] = 1.24501091;  CURVE_OUT_V[143] = 3.00806784;
    CURVE_IN_V[144] = 1.25371728;  CURVE_OUT_V[144] = 3.00217437;
    CURVE_IN_V[145] = 1.26242365;  CURVE_OUT_V[145] = 2.99616145;
    CURVE_IN_V[146] = 1.27113002;  CURVE_OUT_V[146] = 2.99002436;
    CURVE_IN_V[147] = 1.27983639;  CURVE_OUT_V[147] = 2.98375809;
    CURVE_IN_V[148] = 1.28854276;  CURVE_OUT_V[148] = 2.97735729;
    CURVE_IN_V[149] = 1.29724913;  CURVE_OUT_V[149] = 2.97081625;
    CURVE_IN_V[150] = 1.3059555;  CURVE_OUT_V[150] = 2.96412887;
    CURVE_IN_V[151] = 1.31466187;  CURVE_OUT_V[151] = 2.95728864;
    CURVE_IN_V[152] = 1.32336824;  CURVE_OUT_V[152] = 2.95028856;
    CURVE_IN_V[153] = 1.33207461;  CURVE_OUT_V[153] = 2.94312111;
    CURVE_IN_V[154] = 1.34078098;  CURVE_OUT_V[154] = 2.93577821;
    CURVE_IN_V[155] = 1.34948735;  CURVE_OUT_V[155] = 2.92825114;
    CURVE_IN_V[156] = 1.35819372;  CURVE_OUT_V[156] = 2.9205305;
    CURVE_IN_V[157] = 1.36690009;  CURVE_OUT_V[157] = 2.91260608;
    CURVE_IN_V[158] = 1.37560646;  CURVE_OUT_V[158] = 2.90446683;
    CURVE_IN_V[159] = 1.38431283;  CURVE_OUT_V[159] = 2.89610069;
    CURVE_IN_V[160] = 1.3930192;  CURVE_OUT_V[160] = 2.88749455;
    CURVE_IN_V[161] = 1.40172557;  CURVE_OUT_V[161] = 2.87863403;
    CURVE_IN_V[162] = 1.41043194;  CURVE_OUT_V[162] = 2.86950336;
    CURVE_IN_V[163] = 1.41913831;  CURVE_OUT_V[163] = 2.86008515;
    CURVE_IN_V[164] = 1.42784468;  CURVE_OUT_V[164] = 2.85036023;
    CURVE_IN_V[165] = 1.43655105;  CURVE_OUT_V[165] = 2.84030728;
    CURVE_IN_V[166] = 1.44525742;  CURVE_OUT_V[166] = 2.82990258;
    CURVE_IN_V[167] = 1.45396379;  CURVE_OUT_V[167] = 2.81911957;
    CURVE_IN_V[168] = 1.46267016;  CURVE_OUT_V[168] = 2.80792837;
    CURVE_IN_V[169] = 1.47137653;  CURVE_OUT_V[169] = 2.7962952;
    CURVE_IN_V[170] = 1.4800829;  CURVE_OUT_V[170] = 2.78418163;
    CURVE_IN_V[171] = 1.48878927;  CURVE_OUT_V[171] = 2.77154365;
    CURVE_IN_V[172] = 1.49749564;  CURVE_OUT_V[172] = 2.75833051;
    CURVE_IN_V[173] = 1.50620201;  CURVE_OUT_V[173] = 2.74448321;
    CURVE_IN_V[174] = 1.51490838;  CURVE_OUT_V[174] = 2.72993256;
    CURVE_IN_V[175] = 1.52361475;  CURVE_OUT_V[175] = 2.71459659;
    CURVE_IN_V[176] = 1.53232112;  CURVE_OUT_V[176] = 2.69837718;
    CURVE_IN_V[177] = 1.54102749;  CURVE_OUT_V[177] = 2.68115535;
    CURVE_IN_V[178] = 1.54973386;  CURVE_OUT_V[178] = 2.66278487;
    CURVE_IN_V[179] = 1.55844023;  CURVE_OUT_V[179] = 2.64308334;
    CURVE_IN_V[180] = 1.5671466;  CURVE_OUT_V[180] = 2.62181948;
    CURVE_IN_V[181] = 1.57585297;  CURVE_OUT_V[181] = 2.59869516;
    CURVE_IN_V[182] = 1.58455934;  CURVE_OUT_V[182] = 2.57332042;
    CURVE_IN_V[183] = 1.59326571;  CURVE_OUT_V[183] = 2.54518152;
    CURVE_IN_V[184] = 1.60197208;  CURVE_OUT_V[184] = 2.51361026;
    CURVE_IN_V[185] = 1.61067845;  CURVE_OUT_V[185] = 2.47779104;
    CURVE_IN_V[186] = 1.61938482;  CURVE_OUT_V[186] = 2.43689618;
    CURVE_IN_V[187] = 1.62809119;  CURVE_OUT_V[187] = 2.39042981;
    CURVE_IN_V[188] = 1.63679756;  CURVE_OUT_V[188] = 2.33855206;
    CURVE_IN_V[189] = 1.64550393;  CURVE_OUT_V[189] = 2.2819338;
    CURVE_IN_V[190] = 1.6542103;  CURVE_OUT_V[190] = 2.22133401;
    CURVE_IN_V[191] = 1.66291667;  CURVE_OUT_V[191] = 2.15740062;
    CURVE_IN_V[192] = 1.67162304;  CURVE_OUT_V[192] = 2.09068156;
    CURVE_IN_V[193] = 1.68032941;  CURVE_OUT_V[193] = 2.02167226;
    CURVE_IN_V[194] = 1.68903578;  CURVE_OUT_V[194] = 1.95084427;
    CURVE_IN_V[195] = 1.69774215;  CURVE_OUT_V[195] = 1.87865729;
    CURVE_IN_V[196] = 1.70644852;  CURVE_OUT_V[196] = 1.80556333;
    CURVE_IN_V[197] = 1.71515489;  CURVE_OUT_V[197] = 1.73200801;
    CURVE_IN_V[198] = 1.72386126;  CURVE_OUT_V[198] = 1.65843123;
    CURVE_IN_V[199] = 1.73256763;  CURVE_OUT_V[199] = 1.58526752;
    CURVE_IN_V[200] = 1.741274;  CURVE_OUT_V[200] = 1.51294596;
    CURVE_IN_V[201] = 1.74998037;  CURVE_OUT_V[201] = 1.44188897;
    CURVE_IN_V[202] = 1.75868674;  CURVE_OUT_V[202] = 1.37250935;
    CURVE_IN_V[203] = 1.76739311;  CURVE_OUT_V[203] = 1.30520495;
    CURVE_IN_V[204] = 1.77609948;  CURVE_OUT_V[204] = 1.24035077;
    CURVE_IN_V[205] = 1.78480585;  CURVE_OUT_V[205] = 1.17828851;
    CURVE_IN_V[206] = 1.79351222;  CURVE_OUT_V[206] = 1.11931437;
    CURVE_IN_V[207] = 1.80221859;  CURVE_OUT_V[207] = 1.06366672;
    CURVE_IN_V[208] = 1.81092496;  CURVE_OUT_V[208] = 1.01151561;
    CURVE_IN_V[209] = 1.81963133;  CURVE_OUT_V[209] = 0.962956636;
    CURVE_IN_V[210] = 1.8283377;  CURVE_OUT_V[210] = 0.918011086;
    CURVE_IN_V[211] = 1.83704407;  CURVE_OUT_V[211] = 0.876631754;
    CURVE_IN_V[212] = 1.84575044;  CURVE_OUT_V[212] = 0.838708761;
    CURVE_IN_V[213] = 1.85445681;  CURVE_OUT_V[213] = 0.804066574;
    CURVE_IN_V[214] = 1.86316318;  CURVE_OUT_V[214] = 0.772455054;
    CURVE_IN_V[215] = 1.87186955;  CURVE_OUT_V[215] = 0.743557427;
    CURVE_IN_V[216] = 1.88057592;  CURVE_OUT_V[216] = 0.717027266;
    CURVE_IN_V[217] = 1.88928229;  CURVE_OUT_V[217] = 0.692532559;
    CURVE_IN_V[218] = 1.89798866;  CURVE_OUT_V[218] = 0.669782321;
    CURVE_IN_V[219] = 1.90669503;  CURVE_OUT_V[219] = 0.648533321;
    CURVE_IN_V[220] = 1.9154014;  CURVE_OUT_V[220] = 0.628586013;
    CURVE_IN_V[221] = 1.92410777;  CURVE_OUT_V[221] = 0.609777147;
    CURVE_IN_V[222] = 1.93281414;  CURVE_OUT_V[222] = 0.5919725;
    CURVE_IN_V[223] = 1.94152051;  CURVE_OUT_V[223] = 0.575060809;
    CURVE_IN_V[224] = 1.95022688;  CURVE_OUT_V[224] = 0.558948979;
    CURVE_IN_V[225] = 1.95893325;  CURVE_OUT_V[225] = 0.543558392;
    CURVE_IN_V[226] = 1.96763962;  CURVE_OUT_V[226] = 0.528822058;
    CURVE_IN_V[227] = 1.97634599;  CURVE_OUT_V[227] = 0.514682422;
    CURVE_IN_V[228] = 1.98505236;  CURVE_OUT_V[228] = 0.501089656;
    CURVE_IN_V[229] = 1.99375873;  CURVE_OUT_V[229] = 0.488000315;
    CURVE_IN_V[230] = 2.0024651;  CURVE_OUT_V[230] = 0.47537628;
    CURVE_IN_V[231] = 2.01117147;  CURVE_OUT_V[231] = 0.463183901;
    CURVE_IN_V[232] = 2.01987784;  CURVE_OUT_V[232] = 0.45139332;
    CURVE_IN_V[233] = 2.02858421;  CURVE_OUT_V[233] = 0.439977905;
    CURVE_IN_V[234] = 2.03729058;  CURVE_OUT_V[234] = 0.428913799;
    CURVE_IN_V[235] = 2.04599695;  CURVE_OUT_V[235] = 0.418179535;
    CURVE_IN_V[236] = 2.05470332;  CURVE_OUT_V[236] = 0.407755728;
    CURVE_IN_V[237] = 2.06340969;  CURVE_OUT_V[237] = 0.397624804;
    CURVE_IN_V[238] = 2.07211606;  CURVE_OUT_V[238] = 0.387770782;
    CURVE_IN_V[239] = 2.08082243;  CURVE_OUT_V[239] = 0.378179083;
    CURVE_IN_V[240] = 2.0895288;  CURVE_OUT_V[240] = 0.368836368;
    CURVE_IN_V[241] = 2.09823517;  CURVE_OUT_V[241] = 0.359730402;
    CURVE_IN_V[242] = 2.10694154;  CURVE_OUT_V[242] = 0.350849931;
    CURVE_IN_V[243] = 2.11564791;  CURVE_OUT_V[243] = 0.342184583;
    CURVE_IN_V[244] = 2.12435428;  CURVE_OUT_V[244] = 0.333724774;
    CURVE_IN_V[245] = 2.13306065;  CURVE_OUT_V[245] = 0.325461635;
    CURVE_IN_V[246] = 2.14176702;  CURVE_OUT_V[246] = 0.317386936;
    CURVE_IN_V[247] = 2.15047339;  CURVE_OUT_V[247] = 0.309493031;
    CURVE_IN_V[248] = 2.15917976;  CURVE_OUT_V[248] = 0.301772805;
    CURVE_IN_V[249] = 2.16788613;  CURVE_OUT_V[249] = 0.294219621;
    CURVE_IN_V[250] = 2.1765925;  CURVE_OUT_V[250] = 0.286827286;
    CURVE_IN_V[251] = 2.18529887;  CURVE_OUT_V[251] = 0.279590006;
    CURVE_IN_V[252] = 2.19400524;  CURVE_OUT_V[252] = 0.272502358;
    CURVE_IN_V[253] = 2.20271161;  CURVE_OUT_V[253] = 0.265559257;
    CURVE_IN_V[254] = 2.21141798;  CURVE_OUT_V[254] = 0.258755932;
    CURVE_IN_V[255] = 2.22012435;  CURVE_OUT_V[255] = 0.252087898;
    CURVE_IN_V[256] = 2.22883072;  CURVE_OUT_V[256] = 0.245550937;
    CURVE_IN_V[257] = 2.23753709;  CURVE_OUT_V[257] = 0.239141078;
    CURVE_IN_V[258] = 2.24624346;  CURVE_OUT_V[258] = 0.232854578;
    CURVE_IN_V[259] = 2.25494983;  CURVE_OUT_V[259] = 0.226687909;
    CURVE_IN_V[260] = 2.2636562;  CURVE_OUT_V[260] = 0.220637738;
    CURVE_IN_V[261] = 2.27236257;  CURVE_OUT_V[261] = 0.21470092;
    CURVE_IN_V[262] = 2.28106894;  CURVE_OUT_V[262] = 0.208874483;
    CURVE_IN_V[263] = 2.28977531;  CURVE_OUT_V[263] = 0.203155618;
    CURVE_IN_V[264] = 2.29848168;  CURVE_OUT_V[264] = 0.197541673;
    CURVE_IN_V[265] = 2.30718805;  CURVE_OUT_V[265] = 0.192030142;
    CURVE_IN_V[266] = 2.31589442;  CURVE_OUT_V[266] = 0.186618664;
    CURVE_IN_V[267] = 2.32460079;  CURVE_OUT_V[267] = 0.181305021;
    CURVE_IN_V[268] = 2.33330716;  CURVE_OUT_V[268] = 0.176087142;
    CURVE_IN_V[269] = 2.34201353;  CURVE_OUT_V[269] = 0.170963121;
    CURVE_IN_V[270] = 2.3507199;  CURVE_OUT_V[270] = 0.165931249;
    CURVE_IN_V[271] = 2.35942627;  CURVE_OUT_V[271] = 0.160990087;
    CURVE_IN_V[272] = 2.36813264;  CURVE_OUT_V[272] = 0.156138601;
    CURVE_IN_V[273] = 2.37683901;  CURVE_OUT_V[273] = 0.151376339;
    CURVE_IN_V[274] = 2.38554538;  CURVE_OUT_V[274] = 0.146703405;
    CURVE_IN_V[275] = 2.39425175;  CURVE_OUT_V[275] = 0.142119515;
    CURVE_IN_V[276] = 2.40295812;  CURVE_OUT_V[276] = 0.137622586;
    CURVE_IN_V[277] = 2.41166449;  CURVE_OUT_V[277] = 0.133209176;
    CURVE_IN_V[278] = 2.42037086;  CURVE_OUT_V[278] = 0.128876066;
    CURVE_IN_V[279] = 2.42907723;  CURVE_OUT_V[279] = 0.12462082;
    CURVE_IN_V[280] = 2.4377836;  CURVE_OUT_V[280] = 0.120441606;
    CURVE_IN_V[281] = 2.44648997;  CURVE_OUT_V[281] = 0.116336962;
    CURVE_IN_V[282] = 2.45519634;  CURVE_OUT_V[282] = 0.112305654;
    CURVE_IN_V[283] = 2.46390271;  CURVE_OUT_V[283] = 0.108346594;
    CURVE_IN_V[284] = 2.47260908;  CURVE_OUT_V[284] = 0.104458808;
    CURVE_IN_V[285] = 2.48131545;  CURVE_OUT_V[285] = 0.100641411;
    CURVE_IN_V[286] = 2.49002182;  CURVE_OUT_V[286] = 0.096893595;
    CURVE_IN_V[287] = 2.49872819;  CURVE_OUT_V[287] = 0.0932146251;
    CURVE_IN_V[288] = 2.50743456;  CURVE_OUT_V[288] = 0.0896038353;
    CURVE_IN_V[289] = 2.51614093;  CURVE_OUT_V[289] = 0.0860606282;
    CURVE_IN_V[290] = 2.5248473;  CURVE_OUT_V[290] = 0.0825844752;
    CURVE_IN_V[291] = 2.53355367;  CURVE_OUT_V[291] = 0.079174918;
    CURVE_IN_V[292] = 2.54226004;  CURVE_OUT_V[292] = 0.0758315708;
    CURVE_IN_V[293] = 2.55096641;  CURVE_OUT_V[293] = 0.0725541238;
    CURVE_IN_V[294] = 2.55967278;  CURVE_OUT_V[294] = 0.0693423462;
    CURVE_IN_V[295] = 2.56837915;  CURVE_OUT_V[295] = 0.0661960909;
    CURVE_IN_V[296] = 2.57708552;  CURVE_OUT_V[296] = 0.0631152991;
    CURVE_IN_V[297] = 2.58579189;  CURVE_OUT_V[297] = 0.0601000053;
    CURVE_IN_V[298] = 2.59449826;  CURVE_OUT_V[298] = 0.057150343;
    CURVE_IN_V[299] = 2.60320463;  CURVE_OUT_V[299] = 0.0542665505;
    CURVE_IN_V[300] = 2.611911;  CURVE_OUT_V[300] = 0.0514489762;
    CURVE_IN_V[301] = 2.62061737;  CURVE_OUT_V[301] = 0.0486980849;
    CURVE_IN_V[302] = 2.62932374;  CURVE_OUT_V[302] = 0.0460144627;
    CURVE_IN_V[303] = 2.63803011;  CURVE_OUT_V[303] = 0.043398822;
    CURVE_IN_V[304] = 2.64673648;  CURVE_OUT_V[304] = 0.0408520045;
    CURVE_IN_V[305] = 2.65544285;  CURVE_OUT_V[305] = 0.0383749839;
    CURVE_IN_V[306] = 2.66414922;  CURVE_OUT_V[306] = 0.0359688659;
    CURVE_IN_V[307] = 2.67285559;  CURVE_OUT_V[307] = 0.0336348854;
    CURVE_IN_V[308] = 2.68156196;  CURVE_OUT_V[308] = 0.0313744013;
    CURVE_IN_V[309] = 2.69026833;  CURVE_OUT_V[309] = 0.0291888863;
    CURVE_IN_V[310] = 2.6989747;  CURVE_OUT_V[310] = 0.0270799128;
    CURVE_IN_V[311] = 2.70768107;  CURVE_OUT_V[311] = 0.0250491326;
    CURVE_IN_V[312] = 2.71638744;  CURVE_OUT_V[312] = 0.0230982511;
    CURVE_IN_V[313] = 2.72509381;  CURVE_OUT_V[313] = 0.0212289937;
    CURVE_IN_V[314] = 2.73380018;  CURVE_OUT_V[314] = 0.0194430658;
    CURVE_IN_V[315] = 2.74250655;  CURVE_OUT_V[315] = 0.0177421048;
    CURVE_IN_V[316] = 2.75121292;  CURVE_OUT_V[316] = 0.0161276247;
    CURVE_IN_V[317] = 2.75991929;  CURVE_OUT_V[317] = 0.014600955;
    CURVE_IN_V[318] = 2.76862566;  CURVE_OUT_V[318] = 0.0131631734;
    CURVE_IN_V[319] = 2.77733203;  CURVE_OUT_V[319] = 0.0118150361;
    CURVE_IN_V[320] = 2.7860384;  CURVE_OUT_V[320] = 0.0105569068;
    CURVE_IN_V[321] = 2.79474477;  CURVE_OUT_V[321] = 0.00938868932;
    CURVE_IN_V[322] = 2.80345114;  CURVE_OUT_V[322] = 0.00830976647;
    CURVE_IN_V[323] = 2.81215751;  CURVE_OUT_V[323] = 0.00731895007;
    CURVE_IN_V[324] = 2.82086388;  CURVE_OUT_V[324] = 0.00641444638;
    CURVE_IN_V[325] = 2.82957025;  CURVE_OUT_V[325] = 0.00559384075;
    CURVE_IN_V[326] = 2.83827662;  CURVE_OUT_V[326] = 0.00485410468;
    CURVE_IN_V[327] = 2.84698299;  CURVE_OUT_V[327] = 0.00419162721;
    CURVE_IN_V[328] = 2.85568936;  CURVE_OUT_V[328] = 0.00360227077;
    CURVE_IN_V[329] = 2.86439573;  CURVE_OUT_V[329] = 0.0030814498;
    CURVE_IN_V[330] = 2.8731021;  CURVE_OUT_V[330] = 0.00262422868;
    CURVE_IN_V[331] = 2.88180847;  CURVE_OUT_V[331] = 0.00222543348;
    CURVE_IN_V[332] = 2.89051484;  CURVE_OUT_V[332] = 0.00187977088;
    CURVE_IN_V[333] = 2.89922121;  CURVE_OUT_V[333] = 0.00158194718;
    CURVE_IN_V[334] = 2.90792758;  CURVE_OUT_V[334] = 0.00132678002;
    CURVE_IN_V[335] = 2.91663395;  CURVE_OUT_V[335] = 0.0011092967;
    CURVE_IN_V[336] = 2.92534032;  CURVE_OUT_V[336] = 0.000924814377;
    CURVE_IN_V[337] = 2.93404669;  CURVE_OUT_V[337] = 0.000768999319;
    CURVE_IN_V[338] = 2.94275306;  CURVE_OUT_V[338] = 0.000637904599;
    CURVE_IN_V[339] = 2.95145943;  CURVE_OUT_V[339] = 0.000527987353;
    CURVE_IN_V[340] = 2.9601658;  CURVE_OUT_V[340] = 0.000436108303;
    CURVE_IN_V[341] = 2.96887217;  CURVE_OUT_V[341] = 0.000359517124;
    CURVE_IN_V[342] = 2.97757854;  CURVE_OUT_V[342] = 0.000295827568;
    CURVE_IN_V[343] = 2.98628491;  CURVE_OUT_V[343] = 0.000242986135;
    CURVE_IN_V[344] = 2.99499128;  CURVE_OUT_V[344] = 0.000199237573;
    CURVE_IN_V[345] = 3.00369765;  CURVE_OUT_V[345] = 0.000163089781;
    CURVE_IN_V[346] = 3.01240402;  CURVE_OUT_V[346] = 0.000133279977;
    CURVE_IN_V[347] = 3.02111039;  CURVE_OUT_V[347] = 0.000108743296;
    CURVE_IN_V[348] = 3.02981676;  CURVE_OUT_V[348] = 8.85844496e-05;
    CURVE_IN_V[349] = 3.03852313;  CURVE_OUT_V[349] = 7.20526527e-05;
    CURVE_IN_V[350] = 3.0472295;  CURVE_OUT_V[350] = 5.85197521e-05;
    CURVE_IN_V[351] = 3.05593587;  CURVE_OUT_V[351] = 4.7461348e-05;
    CURVE_IN_V[352] = 3.06464224;  CURVE_OUT_V[352] = 3.8440598e-05;
    CURVE_IN_V[353] = 3.07334861;  CURVE_OUT_V[353] = 3.10943875e-05;
    CURVE_IN_V[354] = 3.08205498;  CURVE_OUT_V[354] = 2.51215523e-05;
    CURVE_IN_V[355] = 3.09076135;  CURVE_OUT_V[355] = 2.02728717e-05;
    CURVE_IN_V[356] = 3.09946772;  CURVE_OUT_V[356] = 1.63425792e-05;
    CURVE_IN_V[357] = 3.10817409;  CURVE_OUT_V[357] = 1.31611742e-05;
    CURVE_IN_V[358] = 3.11688046;  CURVE_OUT_V[358] = 1.05893466e-05;
    CURVE_IN_V[359] = 3.12558683;  CURVE_OUT_V[359] = 8.51285492e-06;
    CURVE_IN_V[360] = 3.1342932;  CURVE_OUT_V[360] = 6.83821754e-06;
    CURVE_IN_V[361] = 3.14299957;  CURVE_OUT_V[361] = 5.48909978e-06;
    CURVE_IN_V[362] = 3.15170594;  CURVE_OUT_V[362] = 4.40329247e-06;
    CURVE_IN_V[363] = 3.16041231;  CURVE_OUT_V[363] = 3.53019336e-06;
    CURVE_IN_V[364] = 3.16911868;  CURVE_OUT_V[364] = 2.82871428e-06;
    CURVE_IN_V[365] = 3.17782505;  CURVE_OUT_V[365] = 2.26554747e-06;
    CURVE_IN_V[366] = 3.18653142;  CURVE_OUT_V[366] = 1.81373367e-06;
    CURVE_IN_V[367] = 3.19523779;  CURVE_OUT_V[367] = 1.4514831e-06;
    CURVE_IN_V[368] = 3.20394416;  CURVE_OUT_V[368] = 1.16120724e-06;
    CURVE_IN_V[369] = 3.21265053;  CURVE_OUT_V[369] = 9.28725773e-07;
    CURVE_IN_V[370] = 3.2213569;  CURVE_OUT_V[370] = 7.42618776e-07;
    CURVE_IN_V[371] = 3.23006327;  CURVE_OUT_V[371] = 5.93698535e-07;
    CURVE_IN_V[372] = 3.23876964;  CURVE_OUT_V[372] = 4.74579976e-07;
    CURVE_IN_V[373] = 3.24747601;  CURVE_OUT_V[373] = 3.79331891e-07;
    CURVE_IN_V[374] = 3.25618238;  CURVE_OUT_V[374] = 3.03194289e-07;
    CURVE_IN_V[375] = 3.26488875;  CURVE_OUT_V[375] = 2.42349713e-07;
    CURVE_IN_V[376] = 3.27359512;  CURVE_OUT_V[376] = 1.93738479e-07;
    CURVE_IN_V[377] = 3.28230149;  CURVE_OUT_V[377] = 1.54909609e-07;
    CURVE_IN_V[378] = 3.29100786;  CURVE_OUT_V[378] = 1.23900711e-07;
    CURVE_IN_V[379] = 3.29971423;  CURVE_OUT_V[379] = 9.9141285e-08;
    CURVE_IN_V[380] = 3.3084206;  CURVE_OUT_V[380] = 7.93749648e-08;
    CURVE_IN_V[381] = 3.31712697;  CURVE_OUT_V[381] = 6.35970505e-08;
    CURVE_IN_V[382] = 3.32583334;  CURVE_OUT_V[382] = 5.10043543e-08;
    CURVE_IN_V[383] = 3.33453971;  CURVE_OUT_V[383] = 4.09549701e-08;
    CURVE_IN_V[384] = 3.34324608;  CURVE_OUT_V[384] = 3.29360226e-08;
    CURVE_IN_V[385] = 3.35195245;  CURVE_OUT_V[385] = 2.65378234e-08;
    CURVE_IN_V[386] = 3.36065882;  CURVE_OUT_V[386] = 2.14331815e-08;
    CURVE_IN_V[387] = 3.36936519;  CURVE_OUT_V[387] = 1.73608374e-08;
    CURVE_IN_V[388] = 3.37807156;  CURVE_OUT_V[388] = 1.41122136e-08;
    CURVE_IN_V[389] = 3.38677793;  CURVE_OUT_V[389] = 1.15208151e-08;
    CURVE_IN_V[390] = 3.3954843;  CURVE_OUT_V[390] = 9.45375733e-09;
    CURVE_IN_V[391] = 3.40419067;  CURVE_OUT_V[391] = 7.80499304e-09;
    CURVE_IN_V[392] = 3.41289704;  CURVE_OUT_V[392] = 6.48990185e-09;
    CURVE_IN_V[393] = 3.42160341;  CURVE_OUT_V[393] = 5.44096663e-09;
    CURVE_IN_V[394] = 3.43030978;  CURVE_OUT_V[394] = 4.60432129e-09;
    CURVE_IN_V[395] = 3.43901615;  CURVE_OUT_V[395] = 3.93699394e-09;
    CURVE_IN_V[396] = 3.44772252;  CURVE_OUT_V[396] = 3.40470627e-09;
    CURVE_IN_V[397] = 3.45642889;  CURVE_OUT_V[397] = 2.9801157e-09;
    CURVE_IN_V[398] = 3.46513526;  CURVE_OUT_V[398] = 2.64141334e-09;
    CURVE_IN_V[399] = 3.47384163;  CURVE_OUT_V[399] = 2.37120531e-09;
    CURVE_IN_V[400] = 3.482548;  CURVE_OUT_V[400] = 2.15561864e-09;
    curve_loaded = 1'b1;
  endfunction


  // Pin capacitance of in_v, published on in_c with a pin count of 1 (see NOTE 16).
  localparam real C_PIN_IN = 2.401372794e-14;  // F, measured (see NOTE 16)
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
//         driven rail to rail and back by a ramp of 208.7 ps 10%-90%, as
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
//         (1015 ps, the longest edge in the table). The DC transfer is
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
//         is 7.86 ps linear in load and 72.9 ps linear in log(load). Outside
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
//          supplies at their DC levels, the pin driven 2.156e-09 V to 3.3 V
//          and back by a ramp of 208.7 ps 10%-90%, as (charge in on the rise
//          - charge in on the fall) / (2 x swing), which cancels static
//          conduction (residual 0.15% of the capacitive charge). The block's
//          own output is at the load the parent puts on it (ro_vco/aout 199.6
//          fF): the Miller charge through the gate-drain capacitance depends
//          on how far the output moves during the input ramp.
//
// NOTE 17. Superposition. No receiver on aout publishes a pin capacitance, so
//          the load net carries only what a composition publishes and
//          C_LOAD_F stays the load.
