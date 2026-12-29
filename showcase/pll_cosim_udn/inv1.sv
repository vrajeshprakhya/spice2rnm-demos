`timescale 1fs/1fs
// inv1: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 339.1 ps rising, 222.9 ps falling), 0.5x..2x.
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
  localparam real V_THRESHOLD = 1.750090923;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999946;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 4.57537798e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999732;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.8287744;  // V, 10%-90% of the characterized input range, 0.0..3.535968 V

  // Edge timing by input slew (see NOTE 6)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;            // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;   // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 8.478120875e-10;  // s, longest input-event gap read as one ramp (see NOTE 7)
  localparam real T_QUIET_S       = 9.382265485e-10;  // s, settle delay for a change that does not cross (see NOTE 8)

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
  localparam real LOAD_ALLOW_S     = 1.235527873e-11;  // s, the load axis's worst interpolation error
  localparam bit  LOAD_LOG_INTERP  = 1'b0;             // the load axis is interpolated in log(load)

  // Slew x load tables, set by their initializers and never written (see NOTE 10)
  real SLEW_S [0:N_SLEW-1] = '{1.114545252e-10, 1.750534512e-10, 2.749436214e-10, 4.31833788e-10, 6.7824967e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 2.035e-14, 4.069e-14, 8.138e-14, 1.628e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.396096e-11, 3.938277961e-11, 4.553777395e-11, 5.239650263e-11, 5.985822823e-11},
    '{6.647618631e-11, 7.868133521e-11, 9.344126999e-11, 1.105624957e-10, 1.301463626e-10},
    '{9.105189517e-11, 1.065081898e-10, 1.267789375e-10, 1.513654222e-10, 1.799611717e-10},
    '{1.405891099e-10, 1.553307908e-10, 1.795860357e-10, 2.144356845e-10, 2.57030253e-10},
    '{2.40412782e-10, 2.54422762e-10, 2.773812716e-10, 3.150457659e-10, 3.741661958e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.125307989e-11, 4.575014571e-11, 5.15109644e-11, 5.829610175e-11, 6.590607235e-11},
    '{8.946790087e-11, 9.892745457e-11, 1.101575716e-10, 1.251036744e-10, 1.438653543e-10},
    '{1.339177434e-10, 1.430538194e-10, 1.58630524e-10, 1.777461796e-10, 2.027710846e-10},
    '{2.235705757e-10, 2.314890134e-10, 2.458323039e-10, 2.711695668e-10, 3.046848106e-10},
    '{4.034443556e-10, 4.104047153e-10, 4.227732158e-10, 4.448082317e-10, 4.836242616e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.462805057e-11, 3.302659601e-11, 4.502374479e-11, 6.209999581e-11, 8.664060912e-11},
    '{4.417721081e-11, 5.367613108e-11, 6.891076036e-11, 9.147405648e-11, 1.235743149e-10},
    '{6.70382691e-11, 7.347670792e-11, 8.773255021e-11, 1.12030391e-10, 1.481525535e-10},
    '{1.182047115e-10, 1.203673036e-10, 1.290341815e-10, 1.49551326e-10, 1.878985013e-10},
    '{2.246776742e-10, 2.246779662e-10, 2.26151036e-10, 2.365984162e-10, 2.647310099e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.920315463e-11, 3.563280421e-11, 4.620986383e-11, 6.204355054e-11, 8.509531714e-11},
    '{6.925373608e-11, 7.570135445e-11, 8.799706915e-11, 1.054072617e-10, 1.334381418e-10},
    '{1.132232122e-10, 1.171393254e-10, 1.266486911e-10, 1.454204414e-10, 1.736274014e-10},
    '{2.061159081e-10, 2.06194235e-10, 2.109378074e-10, 2.242380995e-10, 2.517790739e-10},
    '{3.925040129e-10, 3.925042092e-10, 3.925046349e-10, 3.966130223e-10, 4.140788771e-10}};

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
  localparam real DOMAIN_HI  = 3.535968;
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
    CURVE_IN_V[  1] = 0.00883992;  CURVE_OUT_V[  1] = 3.29999933;
    CURVE_IN_V[  2] = 0.01767984;  CURVE_OUT_V[  2] = 3.29999916;
    CURVE_IN_V[  3] = 0.02651976;  CURVE_OUT_V[  3] = 3.29999896;
    CURVE_IN_V[  4] = 0.03535968;  CURVE_OUT_V[  4] = 3.2999987;
    CURVE_IN_V[  5] = 0.0441996;  CURVE_OUT_V[  5] = 3.29999838;
    CURVE_IN_V[  6] = 0.05303952;  CURVE_OUT_V[  6] = 3.29999799;
    CURVE_IN_V[  7] = 0.06187944;  CURVE_OUT_V[  7] = 3.2999975;
    CURVE_IN_V[  8] = 0.07071936;  CURVE_OUT_V[  8] = 3.29999689;
    CURVE_IN_V[  9] = 0.07955928;  CURVE_OUT_V[  9] = 3.29999613;
    CURVE_IN_V[ 10] = 0.0883992;  CURVE_OUT_V[ 10] = 3.29999519;
    CURVE_IN_V[ 11] = 0.09723912;  CURVE_OUT_V[ 11] = 3.29999403;
    CURVE_IN_V[ 12] = 0.10607904;  CURVE_OUT_V[ 12] = 3.2999926;
    CURVE_IN_V[ 13] = 0.11491896;  CURVE_OUT_V[ 13] = 3.29999082;
    CURVE_IN_V[ 14] = 0.12375888;  CURVE_OUT_V[ 14] = 3.29998863;
    CURVE_IN_V[ 15] = 0.1325988;  CURVE_OUT_V[ 15] = 3.29998592;
    CURVE_IN_V[ 16] = 0.14143872;  CURVE_OUT_V[ 16] = 3.29998259;
    CURVE_IN_V[ 17] = 0.15027864;  CURVE_OUT_V[ 17] = 3.29997849;
    CURVE_IN_V[ 18] = 0.15911856;  CURVE_OUT_V[ 18] = 3.29997344;
    CURVE_IN_V[ 19] = 0.16795848;  CURVE_OUT_V[ 19] = 3.29996726;
    CURVE_IN_V[ 20] = 0.1767984;  CURVE_OUT_V[ 20] = 3.29995967;
    CURVE_IN_V[ 21] = 0.18563832;  CURVE_OUT_V[ 21] = 3.2999504;
    CURVE_IN_V[ 22] = 0.19447824;  CURVE_OUT_V[ 22] = 3.29993908;
    CURVE_IN_V[ 23] = 0.20331816;  CURVE_OUT_V[ 23] = 3.29992527;
    CURVE_IN_V[ 24] = 0.21215808;  CURVE_OUT_V[ 24] = 3.29990847;
    CURVE_IN_V[ 25] = 0.220998;  CURVE_OUT_V[ 25] = 3.29988807;
    CURVE_IN_V[ 26] = 0.22983792;  CURVE_OUT_V[ 26] = 3.29986335;
    CURVE_IN_V[ 27] = 0.23867784;  CURVE_OUT_V[ 27] = 3.29983344;
    CURVE_IN_V[ 28] = 0.24751776;  CURVE_OUT_V[ 28] = 3.29979734;
    CURVE_IN_V[ 29] = 0.25635768;  CURVE_OUT_V[ 29] = 3.29975385;
    CURVE_IN_V[ 30] = 0.2651976;  CURVE_OUT_V[ 30] = 3.29970159;
    CURVE_IN_V[ 31] = 0.27403752;  CURVE_OUT_V[ 31] = 3.29963892;
    CURVE_IN_V[ 32] = 0.28287744;  CURVE_OUT_V[ 32] = 3.29956397;
    CURVE_IN_V[ 33] = 0.29171736;  CURVE_OUT_V[ 33] = 3.29947457;
    CURVE_IN_V[ 34] = 0.30055728;  CURVE_OUT_V[ 34] = 3.29936824;
    CURVE_IN_V[ 35] = 0.3093972;  CURVE_OUT_V[ 35] = 3.29924219;
    CURVE_IN_V[ 36] = 0.31823712;  CURVE_OUT_V[ 36] = 3.29909328;
    CURVE_IN_V[ 37] = 0.32707704;  CURVE_OUT_V[ 37] = 3.29891805;
    CURVE_IN_V[ 38] = 0.33591696;  CURVE_OUT_V[ 38] = 3.29871274;
    CURVE_IN_V[ 39] = 0.34475688;  CURVE_OUT_V[ 39] = 3.29847332;
    CURVE_IN_V[ 40] = 0.3535968;  CURVE_OUT_V[ 40] = 3.29819556;
    CURVE_IN_V[ 41] = 0.36243672;  CURVE_OUT_V[ 41] = 3.29787507;
    CURVE_IN_V[ 42] = 0.37127664;  CURVE_OUT_V[ 42] = 3.29750747;
    CURVE_IN_V[ 43] = 0.38011656;  CURVE_OUT_V[ 43] = 3.29708843;
    CURVE_IN_V[ 44] = 0.38895648;  CURVE_OUT_V[ 44] = 3.29661382;
    CURVE_IN_V[ 45] = 0.3977964;  CURVE_OUT_V[ 45] = 3.29607983;
    CURVE_IN_V[ 46] = 0.40663632;  CURVE_OUT_V[ 46] = 3.29548304;
    CURVE_IN_V[ 47] = 0.41547624;  CURVE_OUT_V[ 47] = 3.29482059;
    CURVE_IN_V[ 48] = 0.42431616;  CURVE_OUT_V[ 48] = 3.29409017;
    CURVE_IN_V[ 49] = 0.43315608;  CURVE_OUT_V[ 49] = 3.29329014;
    CURVE_IN_V[ 50] = 0.441996;  CURVE_OUT_V[ 50] = 3.2924195;
    CURVE_IN_V[ 51] = 0.45083592;  CURVE_OUT_V[ 51] = 3.2914779;
    CURVE_IN_V[ 52] = 0.45967584;  CURVE_OUT_V[ 52] = 3.29046563;
    CURVE_IN_V[ 53] = 0.46851576;  CURVE_OUT_V[ 53] = 3.28938352;
    CURVE_IN_V[ 54] = 0.47735568;  CURVE_OUT_V[ 54] = 3.28823291;
    CURVE_IN_V[ 55] = 0.4861956;  CURVE_OUT_V[ 55] = 3.28701557;
    CURVE_IN_V[ 56] = 0.49503552;  CURVE_OUT_V[ 56] = 3.28573359;
    CURVE_IN_V[ 57] = 0.50387544;  CURVE_OUT_V[ 57] = 3.2843893;
    CURVE_IN_V[ 58] = 0.51271536;  CURVE_OUT_V[ 58] = 3.2829852;
    CURVE_IN_V[ 59] = 0.52155528;  CURVE_OUT_V[ 59] = 3.28152389;
    CURVE_IN_V[ 60] = 0.5303952;  CURVE_OUT_V[ 60] = 3.28000797;
    CURVE_IN_V[ 61] = 0.53923512;  CURVE_OUT_V[ 61] = 3.27844002;
    CURVE_IN_V[ 62] = 0.54807504;  CURVE_OUT_V[ 62] = 3.27682254;
    CURVE_IN_V[ 63] = 0.55691496;  CURVE_OUT_V[ 63] = 3.2751579;
    CURVE_IN_V[ 64] = 0.56575488;  CURVE_OUT_V[ 64] = 3.27344834;
    CURVE_IN_V[ 65] = 0.5745948;  CURVE_OUT_V[ 65] = 3.27169593;
    CURVE_IN_V[ 66] = 0.58343472;  CURVE_OUT_V[ 66] = 3.26990256;
    CURVE_IN_V[ 67] = 0.59227464;  CURVE_OUT_V[ 67] = 3.26806996;
    CURVE_IN_V[ 68] = 0.60111456;  CURVE_OUT_V[ 68] = 3.26619965;
    CURVE_IN_V[ 69] = 0.60995448;  CURVE_OUT_V[ 69] = 3.26429301;
    CURVE_IN_V[ 70] = 0.6187944;  CURVE_OUT_V[ 70] = 3.26235122;
    CURVE_IN_V[ 71] = 0.62763432;  CURVE_OUT_V[ 71] = 3.26037532;
    CURVE_IN_V[ 72] = 0.63647424;  CURVE_OUT_V[ 72] = 3.25836619;
    CURVE_IN_V[ 73] = 0.64531416;  CURVE_OUT_V[ 73] = 3.25632457;
    CURVE_IN_V[ 74] = 0.65415408;  CURVE_OUT_V[ 74] = 3.25425107;
    CURVE_IN_V[ 75] = 0.662994;  CURVE_OUT_V[ 75] = 3.25214619;
    CURVE_IN_V[ 76] = 0.67183392;  CURVE_OUT_V[ 76] = 3.25001032;
    CURVE_IN_V[ 77] = 0.68067384;  CURVE_OUT_V[ 77] = 3.24784374;
    CURVE_IN_V[ 78] = 0.68951376;  CURVE_OUT_V[ 78] = 3.24564667;
    CURVE_IN_V[ 79] = 0.69835368;  CURVE_OUT_V[ 79] = 3.24341921;
    CURVE_IN_V[ 80] = 0.7071936;  CURVE_OUT_V[ 80] = 3.24116144;
    CURVE_IN_V[ 81] = 0.71603352;  CURVE_OUT_V[ 81] = 3.23887333;
    CURVE_IN_V[ 82] = 0.72487344;  CURVE_OUT_V[ 82] = 3.23655483;
    CURVE_IN_V[ 83] = 0.73371336;  CURVE_OUT_V[ 83] = 3.23420582;
    CURVE_IN_V[ 84] = 0.74255328;  CURVE_OUT_V[ 84] = 3.23182612;
    CURVE_IN_V[ 85] = 0.7513932;  CURVE_OUT_V[ 85] = 3.22941555;
    CURVE_IN_V[ 86] = 0.76023312;  CURVE_OUT_V[ 86] = 3.22697386;
    CURVE_IN_V[ 87] = 0.76907304;  CURVE_OUT_V[ 87] = 3.22450077;
    CURVE_IN_V[ 88] = 0.77791296;  CURVE_OUT_V[ 88] = 3.22199597;
    CURVE_IN_V[ 89] = 0.78675288;  CURVE_OUT_V[ 89] = 3.21945915;
    CURVE_IN_V[ 90] = 0.7955928;  CURVE_OUT_V[ 90] = 3.21688992;
    CURVE_IN_V[ 91] = 0.80443272;  CURVE_OUT_V[ 91] = 3.2142879;
    CURVE_IN_V[ 92] = 0.81327264;  CURVE_OUT_V[ 92] = 3.21165269;
    CURVE_IN_V[ 93] = 0.82211256;  CURVE_OUT_V[ 93] = 3.20898385;
    CURVE_IN_V[ 94] = 0.83095248;  CURVE_OUT_V[ 94] = 3.20628092;
    CURVE_IN_V[ 95] = 0.8397924;  CURVE_OUT_V[ 95] = 3.20354342;
    CURVE_IN_V[ 96] = 0.84863232;  CURVE_OUT_V[ 96] = 3.20077086;
    CURVE_IN_V[ 97] = 0.85747224;  CURVE_OUT_V[ 97] = 3.19796272;
    CURVE_IN_V[ 98] = 0.86631216;  CURVE_OUT_V[ 98] = 3.19511844;
    CURVE_IN_V[ 99] = 0.87515208;  CURVE_OUT_V[ 99] = 3.19223747;
    CURVE_IN_V[100] = 0.883992;  CURVE_OUT_V[100] = 3.18931922;
    CURVE_IN_V[101] = 0.89283192;  CURVE_OUT_V[101] = 3.18636309;
    CURVE_IN_V[102] = 0.90167184;  CURVE_OUT_V[102] = 3.18336842;
    CURVE_IN_V[103] = 0.91051176;  CURVE_OUT_V[103] = 3.18033458;
    CURVE_IN_V[104] = 0.91935168;  CURVE_OUT_V[104] = 3.17726087;
    CURVE_IN_V[105] = 0.9281916;  CURVE_OUT_V[105] = 3.17414659;
    CURVE_IN_V[106] = 0.93703152;  CURVE_OUT_V[106] = 3.17099099;
    CURVE_IN_V[107] = 0.94587144;  CURVE_OUT_V[107] = 3.16779333;
    CURVE_IN_V[108] = 0.95471136;  CURVE_OUT_V[108] = 3.16455279;
    CURVE_IN_V[109] = 0.96355128;  CURVE_OUT_V[109] = 3.16126856;
    CURVE_IN_V[110] = 0.9723912;  CURVE_OUT_V[110] = 3.15793979;
    CURVE_IN_V[111] = 0.98123112;  CURVE_OUT_V[111] = 3.15456557;
    CURVE_IN_V[112] = 0.99007104;  CURVE_OUT_V[112] = 3.15114498;
    CURVE_IN_V[113] = 0.99891096;  CURVE_OUT_V[113] = 3.14767707;
    CURVE_IN_V[114] = 1.00775088;  CURVE_OUT_V[114] = 3.14416081;
    CURVE_IN_V[115] = 1.0165908;  CURVE_OUT_V[115] = 3.14059519;
    CURVE_IN_V[116] = 1.02543072;  CURVE_OUT_V[116] = 3.1369791;
    CURVE_IN_V[117] = 1.03427064;  CURVE_OUT_V[117] = 3.13331141;
    CURVE_IN_V[118] = 1.04311056;  CURVE_OUT_V[118] = 3.12959095;
    CURVE_IN_V[119] = 1.05195048;  CURVE_OUT_V[119] = 3.12581648;
    CURVE_IN_V[120] = 1.0607904;  CURVE_OUT_V[120] = 3.12198673;
    CURVE_IN_V[121] = 1.06963032;  CURVE_OUT_V[121] = 3.11810036;
    CURVE_IN_V[122] = 1.07847024;  CURVE_OUT_V[122] = 3.11415596;
    CURVE_IN_V[123] = 1.08731016;  CURVE_OUT_V[123] = 3.11015209;
    CURVE_IN_V[124] = 1.09615008;  CURVE_OUT_V[124] = 3.10608722;
    CURVE_IN_V[125] = 1.10499;  CURVE_OUT_V[125] = 3.10195976;
    CURVE_IN_V[126] = 1.11382992;  CURVE_OUT_V[126] = 3.09776805;
    CURVE_IN_V[127] = 1.12266984;  CURVE_OUT_V[127] = 3.09351033;
    CURVE_IN_V[128] = 1.13150976;  CURVE_OUT_V[128] = 3.0891848;
    CURVE_IN_V[129] = 1.14034968;  CURVE_OUT_V[129] = 3.08478954;
    CURVE_IN_V[130] = 1.1491896;  CURVE_OUT_V[130] = 3.08032254;
    CURVE_IN_V[131] = 1.15802952;  CURVE_OUT_V[131] = 3.07578172;
    CURVE_IN_V[132] = 1.16686944;  CURVE_OUT_V[132] = 3.07116485;
    CURVE_IN_V[133] = 1.17570936;  CURVE_OUT_V[133] = 3.06646965;
    CURVE_IN_V[134] = 1.18454928;  CURVE_OUT_V[134] = 3.06169366;
    CURVE_IN_V[135] = 1.1933892;  CURVE_OUT_V[135] = 3.05683434;
    CURVE_IN_V[136] = 1.20222912;  CURVE_OUT_V[136] = 3.05188899;
    CURVE_IN_V[137] = 1.21106904;  CURVE_OUT_V[137] = 3.04685477;
    CURVE_IN_V[138] = 1.21990896;  CURVE_OUT_V[138] = 3.04172871;
    CURVE_IN_V[139] = 1.22874888;  CURVE_OUT_V[139] = 3.03650764;
    CURVE_IN_V[140] = 1.2375888;  CURVE_OUT_V[140] = 3.03118824;
    CURVE_IN_V[141] = 1.24642872;  CURVE_OUT_V[141] = 3.02576699;
    CURVE_IN_V[142] = 1.25526864;  CURVE_OUT_V[142] = 3.02024015;
    CURVE_IN_V[143] = 1.26410856;  CURVE_OUT_V[143] = 3.01460378;
    CURVE_IN_V[144] = 1.27294848;  CURVE_OUT_V[144] = 3.0088537;
    CURVE_IN_V[145] = 1.2817884;  CURVE_OUT_V[145] = 3.00298546;
    CURVE_IN_V[146] = 1.29062832;  CURVE_OUT_V[146] = 2.99699433;
    CURVE_IN_V[147] = 1.29946824;  CURVE_OUT_V[147] = 2.99087528;
    CURVE_IN_V[148] = 1.30830816;  CURVE_OUT_V[148] = 2.98462296;
    CURVE_IN_V[149] = 1.31714808;  CURVE_OUT_V[149] = 2.97823163;
    CURVE_IN_V[150] = 1.325988;  CURVE_OUT_V[150] = 2.97169517;
    CURVE_IN_V[151] = 1.33482792;  CURVE_OUT_V[151] = 2.96500704;
    CURVE_IN_V[152] = 1.34366784;  CURVE_OUT_V[152] = 2.95816019;
    CURVE_IN_V[153] = 1.35250776;  CURVE_OUT_V[153] = 2.95114707;
    CURVE_IN_V[154] = 1.36134768;  CURVE_OUT_V[154] = 2.94395956;
    CURVE_IN_V[155] = 1.3701876;  CURVE_OUT_V[155] = 2.93658886;
    CURVE_IN_V[156] = 1.37902752;  CURVE_OUT_V[156] = 2.9290255;
    CURVE_IN_V[157] = 1.38786744;  CURVE_OUT_V[157] = 2.9212592;
    CURVE_IN_V[158] = 1.39670736;  CURVE_OUT_V[158] = 2.91327878;
    CURVE_IN_V[159] = 1.40554728;  CURVE_OUT_V[159] = 2.90507209;
    CURVE_IN_V[160] = 1.4143872;  CURVE_OUT_V[160] = 2.89662584;
    CURVE_IN_V[161] = 1.42322712;  CURVE_OUT_V[161] = 2.8879255;
    CURVE_IN_V[162] = 1.43206704;  CURVE_OUT_V[162] = 2.87895508;
    CURVE_IN_V[163] = 1.44090696;  CURVE_OUT_V[163] = 2.86969696;
    CURVE_IN_V[164] = 1.44974688;  CURVE_OUT_V[164] = 2.86013166;
    CURVE_IN_V[165] = 1.4585868;  CURVE_OUT_V[165] = 2.85023752;
    CURVE_IN_V[166] = 1.46742672;  CURVE_OUT_V[166] = 2.83999038;
    CURVE_IN_V[167] = 1.47626664;  CURVE_OUT_V[167] = 2.82936316;
    CURVE_IN_V[168] = 1.48510656;  CURVE_OUT_V[168] = 2.81832535;
    CURVE_IN_V[169] = 1.49394648;  CURVE_OUT_V[169] = 2.80684238;
    CURVE_IN_V[170] = 1.5027864;  CURVE_OUT_V[170] = 2.79487487;
    CURVE_IN_V[171] = 1.51162632;  CURVE_OUT_V[171] = 2.7823776;
    CURVE_IN_V[172] = 1.52046624;  CURVE_OUT_V[172] = 2.76929832;
    CURVE_IN_V[173] = 1.52930616;  CURVE_OUT_V[173] = 2.7555761;
    CURVE_IN_V[174] = 1.53814608;  CURVE_OUT_V[174] = 2.74113929;
    CURVE_IN_V[175] = 1.546986;  CURVE_OUT_V[175] = 2.72590272;
    CURVE_IN_V[176] = 1.55582592;  CURVE_OUT_V[176] = 2.70976401;
    CURVE_IN_V[177] = 1.56466584;  CURVE_OUT_V[177] = 2.69259849;
    CURVE_IN_V[178] = 1.57350576;  CURVE_OUT_V[178] = 2.67425219;
    CURVE_IN_V[179] = 1.58234568;  CURVE_OUT_V[179] = 2.65453186;
    CURVE_IN_V[180] = 1.5911856;  CURVE_OUT_V[180] = 2.63319082;
    CURVE_IN_V[181] = 1.60002552;  CURVE_OUT_V[181] = 2.60990866;
    CURVE_IN_V[182] = 1.60886544;  CURVE_OUT_V[182] = 2.58426273;
    CURVE_IN_V[183] = 1.61770536;  CURVE_OUT_V[183] = 2.55569171;
    CURVE_IN_V[184] = 1.62654528;  CURVE_OUT_V[184] = 2.5234622;
    CURVE_IN_V[185] = 1.6353852;  CURVE_OUT_V[185] = 2.48668555;
    CURVE_IN_V[186] = 1.64422512;  CURVE_OUT_V[186] = 2.44449763;
    CURVE_IN_V[187] = 1.65306504;  CURVE_OUT_V[187] = 2.39646987;
    CURVE_IN_V[188] = 1.66190496;  CURVE_OUT_V[188] = 2.34291031;
    CURVE_IN_V[189] = 1.67074488;  CURVE_OUT_V[189] = 2.2845966;
    CURVE_IN_V[190] = 1.6795848;  CURVE_OUT_V[190] = 2.22232239;
    CURVE_IN_V[191] = 1.68842472;  CURVE_OUT_V[191] = 2.15674536;
    CURVE_IN_V[192] = 1.69726464;  CURVE_OUT_V[192] = 2.08842363;
    CURVE_IN_V[193] = 1.70610456;  CURVE_OUT_V[193] = 2.01786611;
    CURVE_IN_V[194] = 1.71494448;  CURVE_OUT_V[194] = 1.94555911;
    CURVE_IN_V[195] = 1.7237844;  CURVE_OUT_V[195] = 1.87197676;
    CURVE_IN_V[196] = 1.73262432;  CURVE_OUT_V[196] = 1.79758471;
    CURVE_IN_V[197] = 1.74146424;  CURVE_OUT_V[197] = 1.72284144;
    CURVE_IN_V[198] = 1.75030416;  CURVE_OUT_V[198] = 1.64819921;
    CURVE_IN_V[199] = 1.75914408;  CURVE_OUT_V[199] = 1.57410461;
    CURVE_IN_V[200] = 1.767984;  CURVE_OUT_V[200] = 1.50099853;
    CURVE_IN_V[201] = 1.77682392;  CURVE_OUT_V[201] = 1.42931464;
    CURVE_IN_V[202] = 1.78566384;  CURVE_OUT_V[202] = 1.35947577;
    CURVE_IN_V[203] = 1.79450376;  CURVE_OUT_V[203] = 1.29188759;
    CURVE_IN_V[204] = 1.80334368;  CURVE_OUT_V[204] = 1.22692936;
    CURVE_IN_V[205] = 1.8121836;  CURVE_OUT_V[205] = 1.16494207;
    CURVE_IN_V[206] = 1.82102352;  CURVE_OUT_V[206] = 1.10621499;
    CURVE_IN_V[207] = 1.82986344;  CURVE_OUT_V[207] = 1.0509727;
    CURVE_IN_V[208] = 1.83870336;  CURVE_OUT_V[208] = 0.999364944;
    CURVE_IN_V[209] = 1.84754328;  CURVE_OUT_V[209] = 0.951462157;
    CURVE_IN_V[210] = 1.8563832;  CURVE_OUT_V[210] = 0.907257982;
    CURVE_IN_V[211] = 1.86522312;  CURVE_OUT_V[211] = 0.866675835;
    CURVE_IN_V[212] = 1.87406304;  CURVE_OUT_V[212] = 0.82957052;
    CURVE_IN_V[213] = 1.88290296;  CURVE_OUT_V[213] = 0.795719217;
    CURVE_IN_V[214] = 1.89174288;  CURVE_OUT_V[214] = 0.76481875;
    CURVE_IN_V[215] = 1.9005828;  CURVE_OUT_V[215] = 0.736513929;
    CURVE_IN_V[216] = 1.90942272;  CURVE_OUT_V[216] = 0.710446907;
    CURVE_IN_V[217] = 1.91826264;  CURVE_OUT_V[217] = 0.686295326;
    CURVE_IN_V[218] = 1.92710256;  CURVE_OUT_V[218] = 0.663786792;
    CURVE_IN_V[219] = 1.93594248;  CURVE_OUT_V[219] = 0.642697471;
    CURVE_IN_V[220] = 1.9447824;  CURVE_OUT_V[220] = 0.622844715;
    CURVE_IN_V[221] = 1.95362232;  CURVE_OUT_V[221] = 0.604078988;
    CURVE_IN_V[222] = 1.96246224;  CURVE_OUT_V[222] = 0.586276891;
    CURVE_IN_V[223] = 1.97130216;  CURVE_OUT_V[223] = 0.569335639;
    CURVE_IN_V[224] = 1.98014208;  CURVE_OUT_V[224] = 0.553168781;
    CURVE_IN_V[225] = 1.988982;  CURVE_OUT_V[225] = 0.53770293;
    CURVE_IN_V[226] = 1.99782192;  CURVE_OUT_V[226] = 0.522875251;
    CURVE_IN_V[227] = 2.00666184;  CURVE_OUT_V[227] = 0.508631506;
    CURVE_IN_V[228] = 2.01550176;  CURVE_OUT_V[228] = 0.49492454;
    CURVE_IN_V[229] = 2.02434168;  CURVE_OUT_V[229] = 0.481713078;
    CURVE_IN_V[230] = 2.0331816;  CURVE_OUT_V[230] = 0.468960771;
    CURVE_IN_V[231] = 2.04202152;  CURVE_OUT_V[231] = 0.45663543;
    CURVE_IN_V[232] = 2.05086144;  CURVE_OUT_V[232] = 0.444708402;
    CURVE_IN_V[233] = 2.05970136;  CURVE_OUT_V[233] = 0.433154059;
    CURVE_IN_V[234] = 2.06854128;  CURVE_OUT_V[234] = 0.421949385;
    CURVE_IN_V[235] = 2.0773812;  CURVE_OUT_V[235] = 0.411073621;
    CURVE_IN_V[236] = 2.08622112;  CURVE_OUT_V[236] = 0.400507978;
    CURVE_IN_V[237] = 2.09506104;  CURVE_OUT_V[237] = 0.390235392;
    CURVE_IN_V[238] = 2.10390096;  CURVE_OUT_V[238] = 0.380240314;
    CURVE_IN_V[239] = 2.11274088;  CURVE_OUT_V[239] = 0.370508534;
    CURVE_IN_V[240] = 2.1215808;  CURVE_OUT_V[240] = 0.361027033;
    CURVE_IN_V[241] = 2.13042072;  CURVE_OUT_V[241] = 0.351783849;
    CURVE_IN_V[242] = 2.13926064;  CURVE_OUT_V[242] = 0.342767968;
    CURVE_IN_V[243] = 2.14810056;  CURVE_OUT_V[243] = 0.333969222;
    CURVE_IN_V[244] = 2.15694048;  CURVE_OUT_V[244] = 0.325378208;
    CURVE_IN_V[245] = 2.1657804;  CURVE_OUT_V[245] = 0.316986214;
    CURVE_IN_V[246] = 2.17462032;  CURVE_OUT_V[246] = 0.308785149;
    CURVE_IN_V[247] = 2.18346024;  CURVE_OUT_V[247] = 0.300767489;
    CURVE_IN_V[248] = 2.19230016;  CURVE_OUT_V[248] = 0.292926226;
    CURVE_IN_V[249] = 2.20114008;  CURVE_OUT_V[249] = 0.28525482;
    CURVE_IN_V[250] = 2.20998;  CURVE_OUT_V[250] = 0.277747163;
    CURVE_IN_V[251] = 2.21881992;  CURVE_OUT_V[251] = 0.270397539;
    CURVE_IN_V[252] = 2.22765984;  CURVE_OUT_V[252] = 0.263200594;
    CURVE_IN_V[253] = 2.23649976;  CURVE_OUT_V[253] = 0.256151306;
    CURVE_IN_V[254] = 2.24533968;  CURVE_OUT_V[254] = 0.249244962;
    CURVE_IN_V[255] = 2.2541796;  CURVE_OUT_V[255] = 0.242477133;
    CURVE_IN_V[256] = 2.26301952;  CURVE_OUT_V[256] = 0.235843651;
    CURVE_IN_V[257] = 2.27185944;  CURVE_OUT_V[257] = 0.229340594;
    CURVE_IN_V[258] = 2.28069936;  CURVE_OUT_V[258] = 0.222964268;
    CURVE_IN_V[259] = 2.28953928;  CURVE_OUT_V[259] = 0.216711194;
    CURVE_IN_V[260] = 2.2983792;  CURVE_OUT_V[260] = 0.210578093;
    CURVE_IN_V[261] = 2.30721912;  CURVE_OUT_V[261] = 0.204561879;
    CURVE_IN_V[262] = 2.31605904;  CURVE_OUT_V[262] = 0.198659649;
    CURVE_IN_V[263] = 2.32489896;  CURVE_OUT_V[263] = 0.192868688;
    CURVE_IN_V[264] = 2.33373888;  CURVE_OUT_V[264] = 0.187186467;
    CURVE_IN_V[265] = 2.3425788;  CURVE_OUT_V[265] = 0.181610672;
    CURVE_IN_V[266] = 2.35141872;  CURVE_OUT_V[266] = 0.176139245;
    CURVE_IN_V[267] = 2.36025864;  CURVE_OUT_V[267] = 0.170770491;
    CURVE_IN_V[268] = 2.36909856;  CURVE_OUT_V[268] = 0.165503247;
    CURVE_IN_V[269] = 2.37793848;  CURVE_OUT_V[269] = 0.160337072;
    CURVE_IN_V[270] = 2.3867784;  CURVE_OUT_V[270] = 0.15527193;
    CURVE_IN_V[271] = 2.39561832;  CURVE_OUT_V[271] = 0.150306703;
    CURVE_IN_V[272] = 2.40445824;  CURVE_OUT_V[272] = 0.145438126;
    CURVE_IN_V[273] = 2.41329816;  CURVE_OUT_V[273] = 0.140662145;
    CURVE_IN_V[274] = 2.42213808;  CURVE_OUT_V[274] = 0.135975386;
    CURVE_IN_V[275] = 2.430978;  CURVE_OUT_V[275] = 0.131375323;
    CURVE_IN_V[276] = 2.43981792;  CURVE_OUT_V[276] = 0.126859998;
    CURVE_IN_V[277] = 2.44865784;  CURVE_OUT_V[277] = 0.122427796;
    CURVE_IN_V[278] = 2.45749776;  CURVE_OUT_V[278] = 0.118077316;
    CURVE_IN_V[279] = 2.46633768;  CURVE_OUT_V[279] = 0.113807309;
    CURVE_IN_V[280] = 2.4751776;  CURVE_OUT_V[280] = 0.109616642;
    CURVE_IN_V[281] = 2.48401752;  CURVE_OUT_V[281] = 0.105504283;
    CURVE_IN_V[282] = 2.49285744;  CURVE_OUT_V[282] = 0.101469289;
    CURVE_IN_V[283] = 2.50169736;  CURVE_OUT_V[283] = 0.0975107992;
    CURVE_IN_V[284] = 2.51053728;  CURVE_OUT_V[284] = 0.0936280362;
    CURVE_IN_V[285] = 2.5193772;  CURVE_OUT_V[285] = 0.0898203037;
    CURVE_IN_V[286] = 2.52821712;  CURVE_OUT_V[286] = 0.0860869874;
    CURVE_IN_V[287] = 2.53705704;  CURVE_OUT_V[287] = 0.0824275574;
    CURVE_IN_V[288] = 2.54589696;  CURVE_OUT_V[288] = 0.0788415712;
    CURVE_IN_V[289] = 2.55473688;  CURVE_OUT_V[289] = 0.0753286768;
    CURVE_IN_V[290] = 2.5635768;  CURVE_OUT_V[290] = 0.0718886179;
    CURVE_IN_V[291] = 2.57241672;  CURVE_OUT_V[291] = 0.0685212383;
    CURVE_IN_V[292] = 2.58125664;  CURVE_OUT_V[292] = 0.0652264878;
    CURVE_IN_V[293] = 2.59009656;  CURVE_OUT_V[293] = 0.062004428;
    CURVE_IN_V[294] = 2.59893648;  CURVE_OUT_V[294] = 0.0588552388;
    CURVE_IN_V[295] = 2.6077764;  CURVE_OUT_V[295] = 0.0557792248;
    CURVE_IN_V[296] = 2.61661632;  CURVE_OUT_V[296] = 0.052776822;
    CURVE_IN_V[297] = 2.62545624;  CURVE_OUT_V[297] = 0.0498486034;
    CURVE_IN_V[298] = 2.63429616;  CURVE_OUT_V[298] = 0.0469952849;
    CURVE_IN_V[299] = 2.64313608;  CURVE_OUT_V[299] = 0.0442177296;
    CURVE_IN_V[300] = 2.651976;  CURVE_OUT_V[300] = 0.0415169508;
    CURVE_IN_V[301] = 2.66081592;  CURVE_OUT_V[301] = 0.0388941124;
    CURVE_IN_V[302] = 2.66965584;  CURVE_OUT_V[302] = 0.0363505268;
    CURVE_IN_V[303] = 2.67849576;  CURVE_OUT_V[303] = 0.0338876495;
    CURVE_IN_V[304] = 2.68733568;  CURVE_OUT_V[304] = 0.0315070687;
    CURVE_IN_V[305] = 2.6961756;  CURVE_OUT_V[305] = 0.02921049;
    CURVE_IN_V[306] = 2.70501552;  CURVE_OUT_V[306] = 0.0269997143;
    CURVE_IN_V[307] = 2.71385544;  CURVE_OUT_V[307] = 0.0248766095;
    CURVE_IN_V[308] = 2.72269536;  CURVE_OUT_V[308] = 0.0228430732;
    CURVE_IN_V[309] = 2.73153528;  CURVE_OUT_V[309] = 0.0209009882;
    CURVE_IN_V[310] = 2.7403752;  CURVE_OUT_V[310] = 0.0190521681;
    CURVE_IN_V[311] = 2.74921512;  CURVE_OUT_V[311] = 0.017298295;
    CURVE_IN_V[312] = 2.75805504;  CURVE_OUT_V[312] = 0.0156408498;
    CURVE_IN_V[313] = 2.76689496;  CURVE_OUT_V[313] = 0.0140810359;
    CURVE_IN_V[314] = 2.77573488;  CURVE_OUT_V[314] = 0.0126196985;
    CURVE_IN_V[315] = 2.7845748;  CURVE_OUT_V[315] = 0.011257244;
    CURVE_IN_V[316] = 2.79341472;  CURVE_OUT_V[316] = 0.00999356195;
    CURVE_IN_V[317] = 2.80225464;  CURVE_OUT_V[317] = 0.0088279547;
    CURVE_IN_V[318] = 2.81109456;  CURVE_OUT_V[318] = 0.00775908;
    CURVE_IN_V[319] = 2.81993448;  CURVE_OUT_V[319] = 0.0067849114;
    CURVE_IN_V[320] = 2.8287744;  CURVE_OUT_V[320] = 0.00590272112;
    CURVE_IN_V[321] = 2.83761432;  CURVE_OUT_V[321] = 0.00510908923;
    CURVE_IN_V[322] = 2.84645424;  CURVE_OUT_V[322] = 0.00439994111;
    CURVE_IN_V[323] = 2.85529416;  CURVE_OUT_V[323] = 0.00377061342;
    CURVE_IN_V[324] = 2.86413408;  CURVE_OUT_V[324] = 0.00321594647;
    CURVE_IN_V[325] = 2.872974;  CURVE_OUT_V[325] = 0.00273039845;
    CURVE_IN_V[326] = 2.88181392;  CURVE_OUT_V[326] = 0.00230817509;
    CURVE_IN_V[327] = 2.89065384;  CURVE_OUT_V[327] = 0.00194336673;
    CURVE_IN_V[328] = 2.89949376;  CURVE_OUT_V[328] = 0.00163008415;
    CURVE_IN_V[329] = 2.90833368;  CURVE_OUT_V[329] = 0.00136258481;
    CURVE_IN_V[330] = 2.9171736;  CURVE_OUT_V[330] = 0.00113538237;
    CURVE_IN_V[331] = 2.92601352;  CURVE_OUT_V[331] = 0.000943334204;
    CURVE_IN_V[332] = 2.93485344;  CURVE_OUT_V[332] = 0.000781704299;
    CURVE_IN_V[333] = 2.94369336;  CURVE_OUT_V[333] = 0.000646200976;
    CURVE_IN_V[334] = 2.95253328;  CURVE_OUT_V[334] = 0.000532991483;
    CURVE_IN_V[335] = 2.9613732;  CURVE_OUT_V[335] = 0.00043869683;
    CURVE_IN_V[336] = 2.97021312;  CURVE_OUT_V[336] = 0.000360371317;
    CURVE_IN_V[337] = 2.97905304;  CURVE_OUT_V[337] = 0.000295471396;
    CURVE_IN_V[338] = 2.98789296;  CURVE_OUT_V[338] = 0.000241818198;
    CURVE_IN_V[339] = 2.99673288;  CURVE_OUT_V[339] = 0.000197557401;
    CURVE_IN_V[340] = 3.0055728;  CURVE_OUT_V[340] = 0.000161119188;
    CURVE_IN_V[341] = 3.01441272;  CURVE_OUT_V[341] = 0.000131180234;
    CURVE_IN_V[342] = 3.02325264;  CURVE_OUT_V[342] = 0.000106628854;
    CURVE_IN_V[343] = 3.03209256;  CURVE_OUT_V[343] = 8.65338535e-05;
    CURVE_IN_V[344] = 3.04093248;  CURVE_OUT_V[344] = 7.01171921e-05;
    CURVE_IN_V[345] = 3.0497724;  CURVE_OUT_V[345] = 5.67303012e-05;
    CURVE_IN_V[346] = 3.05861232;  CURVE_OUT_V[346] = 4.58337464e-05;
    CURVE_IN_V[347] = 3.06745224;  CURVE_OUT_V[347] = 3.69798602e-05;
    CURVE_IN_V[348] = 3.07629216;  CURVE_OUT_V[348] = 2.97979685e-05;
    CURVE_IN_V[349] = 3.08513208;  CURVE_OUT_V[349] = 2.3981854e-05;
    CURVE_IN_V[350] = 3.093972;  CURVE_OUT_V[350] = 1.92791389e-05;
    CURVE_IN_V[351] = 3.10281192;  CURVE_OUT_V[351] = 1.54823084e-05;
    CURVE_IN_V[352] = 3.11165184;  CURVE_OUT_V[352] = 1.24211373e-05;
    CURVE_IN_V[353] = 3.12049176;  CURVE_OUT_V[353] = 9.95631274e-06;
    CURVE_IN_V[354] = 3.12933168;  CURVE_OUT_V[354] = 7.97407843e-06;
    CURVE_IN_V[355] = 3.1381716;  CURVE_OUT_V[355] = 6.38174963e-06;
    CURVE_IN_V[356] = 3.14701152;  CURVE_OUT_V[356] = 5.10396769e-06;
    CURVE_IN_V[357] = 3.15585144;  CURVE_OUT_V[357] = 4.07958274e-06;
    CURVE_IN_V[358] = 3.16469136;  CURVE_OUT_V[358] = 3.25906731e-06;
    CURVE_IN_V[359] = 3.17353128;  CURVE_OUT_V[359] = 2.60237743e-06;
    CURVE_IN_V[360] = 3.1823712;  CURVE_OUT_V[360] = 2.07718932e-06;
    CURVE_IN_V[361] = 3.19121112;  CURVE_OUT_V[361] = 1.65745022e-06;
    CURVE_IN_V[362] = 3.20005104;  CURVE_OUT_V[362] = 1.32219088e-06;
    CURVE_IN_V[363] = 3.20889096;  CURVE_OUT_V[363] = 1.05455506e-06;
    CURVE_IN_V[364] = 3.21773088;  CURVE_OUT_V[364] = 8.41008541e-07;
    CURVE_IN_V[365] = 3.2265708;  CURVE_OUT_V[365] = 6.70695956e-07;
    CURVE_IN_V[366] = 3.23541072;  CURVE_OUT_V[366] = 5.34918914e-07;
    CURVE_IN_V[367] = 3.24425064;  CURVE_OUT_V[367] = 4.26713509e-07;
    CURVE_IN_V[368] = 3.25309056;  CURVE_OUT_V[368] = 3.40508864e-07;
    CURVE_IN_V[369] = 3.26193048;  CURVE_OUT_V[369] = 2.7185166e-07;
    CURVE_IN_V[370] = 3.2707704;  CURVE_OUT_V[370] = 2.17184236e-07;
    CURVE_IN_V[371] = 3.27961032;  CURVE_OUT_V[371] = 1.73666108e-07;
    CURVE_IN_V[372] = 3.28845024;  CURVE_OUT_V[372] = 1.39030573e-07;
    CURVE_IN_V[373] = 3.29729016;  CURVE_OUT_V[373] = 1.11469655e-07;
    CURVE_IN_V[374] = 3.30613008;  CURVE_OUT_V[374] = 8.95418785e-08;
    CURVE_IN_V[375] = 3.31497;  CURVE_OUT_V[375] = 7.2098404e-08;
    CURVE_IN_V[376] = 3.32380992;  CURVE_OUT_V[376] = 5.82239316e-08;
    CURVE_IN_V[377] = 3.33264984;  CURVE_OUT_V[377] = 4.71894448e-08;
    CURVE_IN_V[378] = 3.34148976;  CURVE_OUT_V[378] = 3.84144563e-08;
    CURVE_IN_V[379] = 3.35032968;  CURVE_OUT_V[379] = 3.14368577e-08;
    CURVE_IN_V[380] = 3.3591696;  CURVE_OUT_V[380] = 2.58888581e-08;
    CURVE_IN_V[381] = 3.36800952;  CURVE_OUT_V[381] = 2.14777898e-08;
    CURVE_IN_V[382] = 3.37684944;  CURVE_OUT_V[382] = 1.79708043e-08;
    CURVE_IN_V[383] = 3.38568936;  CURVE_OUT_V[383] = 1.51826743e-08;
    CURVE_IN_V[384] = 3.39452928;  CURVE_OUT_V[384] = 1.29660731e-08;
    CURVE_IN_V[385] = 3.4033692;  CURVE_OUT_V[385] = 1.12038358e-08;
    CURVE_IN_V[386] = 3.41220912;  CURVE_OUT_V[386] = 9.80279275e-09;
    CURVE_IN_V[387] = 3.42104904;  CURVE_OUT_V[387] = 8.68886295e-09;
    CURVE_IN_V[388] = 3.42988896;  CURVE_OUT_V[388] = 7.80314862e-09;
    CURVE_IN_V[389] = 3.43872888;  CURVE_OUT_V[389] = 7.0988261e-09;
    CURVE_IN_V[390] = 3.4475688;  CURVE_OUT_V[390] = 6.53867398e-09;
    CURVE_IN_V[391] = 3.45640872;  CURVE_OUT_V[391] = 6.09310441e-09;
    CURVE_IN_V[392] = 3.46524864;  CURVE_OUT_V[392] = 5.73860109e-09;
    CURVE_IN_V[393] = 3.47408856;  CURVE_OUT_V[393] = 5.45647129e-09;
    CURVE_IN_V[394] = 3.48292848;  CURVE_OUT_V[394] = 5.23185925e-09;
    CURVE_IN_V[395] = 3.4917684;  CURVE_OUT_V[395] = 5.05295834e-09;
    CURVE_IN_V[396] = 3.50060832;  CURVE_OUT_V[396] = 4.91038539e-09;
    CURVE_IN_V[397] = 3.50944824;  CURVE_OUT_V[397] = 4.79668318e-09;
    CURVE_IN_V[398] = 3.51828816;  CURVE_OUT_V[398] = 4.70592589e-09;
    CURVE_IN_V[399] = 3.52712808;  CURVE_OUT_V[399] = 4.63340504e-09;
    CURVE_IN_V[400] = 3.535968;  CURVE_OUT_V[400] = 4.57537798e-09;
    curve_loaded = 1'b1;
  endfunction


  // Pin capacitance of in_v, published on in_c with a pin count of 1 (see NOTE 16).
  localparam real C_PIN_IN = 8.32035205e-15;  // F, measured (see NOTE 16)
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
//         and back by a ramp of 274.9 ps 10%-90%, as (charge in on the rise -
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
//         slew that differs from C_LOAD_F's by more than LOAD_ALLOW_S, 12.4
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
//         (938.2 ps, the longest edge in the table). The DC transfer is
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
//         is 12.4 ps linear in load and 48.6 ps linear in log(load). Outside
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
// NOTE 16. Pin capacitance of in: 8.32 fF. Measured in ngspice on the block
//          alone at instance ro_vco/xinv11 of the parent netlist, its
//          supplies at their DC levels, the pin driven 4.575e-09 V to 3.3 V
//          and back by a ramp of 274.9 ps 10%-90%, as (charge in on the rise
//          - charge in on the fall) / (2 x swing), which cancels static
//          conduction (residual 1.7% of the capacitive charge). The block's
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
