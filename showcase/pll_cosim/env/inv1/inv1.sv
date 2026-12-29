`timescale 1fs/1fs
// inv1: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 333.9 ps rising, 221.6 ps falling), 0.5x..2x.
// Load: C_LOAD_F, default 40.71 fF measured in the parent netlist (see NOTE 2).
// Supply, ground and body pins are declared but not read (see NOTE 3).
// Time: purely event-driven (10 PWL segments, max deviation 0.477% <= 0.5% of swing, exact T_PD at 50%) (see NOTE 1).

module inv1 #(
  parameter real C_LOAD_F = 4.071e-14  // F, output load (see NOTE 1)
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
  localparam real V_THRESHOLD = 1.750095601;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999946;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 4.50375146e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999732;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.8404288;  // V, 10%-90% of the characterized input range, 0.0..3.550536 V

  // Edge timing by input slew (see NOTE 6)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;            // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;   // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 8.347962938e-10;  // s, longest input-event gap read as one ramp (see NOTE 7)
  localparam real T_QUIET_S       = 9.304146631e-10;  // s, settle delay for a change that does not cross (see NOTE 8)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Load axis (see NOTE 9)
  localparam int  N_LOAD    = 5;  // table entries

  // Load net (see NOTE 4)
  localparam real C_LOAD_DEFAULT_F = 4.071e-14;        // F, C_LOAD_F's default, the measured context load
  localparam real LOAD_ALLOW_S     = 1.220609164e-11;  // s, the load axis's worst interpolation error
  localparam bit  LOAD_LOG_INTERP  = 1'b0;             // the load axis is interpolated in log(load)

  // Slew x load tables, set by their initializers and never written (see NOTE 10)
  real SLEW_S [0:N_SLEW-1] = '{1.10797722e-10, 1.736064068e-10, 2.72019893e-10, 4.262217249e-10, 6.678370351e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 2.035e-14, 4.071e-14, 8.142e-14, 1.628e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.384922813e-11, 3.922580838e-11, 4.532104025e-11, 5.211800245e-11, 5.95304425e-11},
    '{6.623724656e-11, 7.831233732e-11, 9.291981747e-11, 1.098690641e-10, 1.292482731e-10},
    '{9.081827233e-11, 1.060368562e-10, 1.260758201e-10, 1.503931493e-10, 1.786758335e-10},
    '{1.40398399e-10, 1.548756164e-10, 1.786397373e-10, 2.130303124e-10, 2.550975793e-10},
    '{2.401885505e-10, 2.539509613e-10, 2.764446899e-10, 3.132531019e-10, 3.712597002e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.11677963e-11, 4.56083858e-11, 5.13052917e-11, 5.801927997e-11, 6.555277518e-11},
    '{8.926621179e-11, 9.86539e-11, 1.097365995e-10, 1.24458011e-10, 1.429806225e-10},
    '{1.3359846e-10, 1.426780667e-10, 1.581107891e-10, 1.769768274e-10, 2.015939197e-10},
    '{2.22944588e-10, 2.308400509e-10, 2.450569443e-10, 2.700801371e-10, 3.031843441e-10},
    '{4.02001233e-10, 4.089689719e-10, 4.212733287e-10, 4.430688762e-10, 4.812763514e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.447826052e-11, 3.2758902e-11, 4.455349861e-11, 6.13498034e-11, 8.541243134e-11},
    '{4.403135896e-11, 5.332025691e-11, 6.831215927e-11, 9.045692531e-11, 1.219508892e-10},
    '{6.697715456e-11, 7.323430942e-11, 8.711426635e-11, 1.109385759e-10, 1.463111348e-10},
    '{1.182571712e-10, 1.202869437e-10, 1.286359071e-10, 1.485101899e-10, 1.859082493e-10},
    '{2.246777609e-10, 2.246781169e-10, 2.259956811e-10, 2.359426634e-10, 2.629947594e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.909845255e-11, 3.54031361e-11, 4.578838565e-11, 6.130944542e-11, 8.38672078e-11},
    '{6.904021295e-11, 7.541917862e-11, 8.754691485e-11, 1.045829804e-10, 1.319378113e-10},
    '{1.129073083e-10, 1.167852947e-10, 1.261557329e-10, 1.445643508e-10, 1.721817405e-10},
    '{2.055497093e-10, 2.056180079e-10, 2.102739252e-10, 2.233278502e-10, 2.502359764e-10},
    '{3.912480597e-10, 3.912482431e-10, 3.912487358e-10, 3.952004854e-10, 4.122510096e-10}};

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
  localparam real DOMAIN_HI  = 3.550536;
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
    CURVE_IN_V[  1] = 0.00887634;  CURVE_OUT_V[  1] = 3.29999933;
    CURVE_IN_V[  2] = 0.01775268;  CURVE_OUT_V[  2] = 3.29999916;
    CURVE_IN_V[  3] = 0.02662902;  CURVE_OUT_V[  3] = 3.29999895;
    CURVE_IN_V[  4] = 0.03550536;  CURVE_OUT_V[  4] = 3.2999987;
    CURVE_IN_V[  5] = 0.0443817;  CURVE_OUT_V[  5] = 3.29999838;
    CURVE_IN_V[  6] = 0.05325804;  CURVE_OUT_V[  6] = 3.29999798;
    CURVE_IN_V[  7] = 0.06213438;  CURVE_OUT_V[  7] = 3.29999748;
    CURVE_IN_V[  8] = 0.07101072;  CURVE_OUT_V[  8] = 3.29999686;
    CURVE_IN_V[  9] = 0.07988706;  CURVE_OUT_V[  9] = 3.2999961;
    CURVE_IN_V[ 10] = 0.0887634;  CURVE_OUT_V[ 10] = 3.29999515;
    CURVE_IN_V[ 11] = 0.09763974;  CURVE_OUT_V[ 11] = 3.29999398;
    CURVE_IN_V[ 12] = 0.10651608;  CURVE_OUT_V[ 12] = 3.29999252;
    CURVE_IN_V[ 13] = 0.11539242;  CURVE_OUT_V[ 13] = 3.29999072;
    CURVE_IN_V[ 14] = 0.12426876;  CURVE_OUT_V[ 14] = 3.29998849;
    CURVE_IN_V[ 15] = 0.1331451;  CURVE_OUT_V[ 15] = 3.29998574;
    CURVE_IN_V[ 16] = 0.14202144;  CURVE_OUT_V[ 16] = 3.29998234;
    CURVE_IN_V[ 17] = 0.15089778;  CURVE_OUT_V[ 17] = 3.29997817;
    CURVE_IN_V[ 18] = 0.15977412;  CURVE_OUT_V[ 18] = 3.29997303;
    CURVE_IN_V[ 19] = 0.16865046;  CURVE_OUT_V[ 19] = 3.29996672;
    CURVE_IN_V[ 20] = 0.1775268;  CURVE_OUT_V[ 20] = 3.29995898;
    CURVE_IN_V[ 21] = 0.18640314;  CURVE_OUT_V[ 21] = 3.29994951;
    CURVE_IN_V[ 22] = 0.19527948;  CURVE_OUT_V[ 22] = 3.29993793;
    CURVE_IN_V[ 23] = 0.20415582;  CURVE_OUT_V[ 23] = 3.29992382;
    CURVE_IN_V[ 24] = 0.21303216;  CURVE_OUT_V[ 24] = 3.29990663;
    CURVE_IN_V[ 25] = 0.2219085;  CURVE_OUT_V[ 25] = 3.29988574;
    CURVE_IN_V[ 26] = 0.23078484;  CURVE_OUT_V[ 26] = 3.29986041;
    CURVE_IN_V[ 27] = 0.23966118;  CURVE_OUT_V[ 27] = 3.29982975;
    CURVE_IN_V[ 28] = 0.24853752;  CURVE_OUT_V[ 28] = 3.29979272;
    CURVE_IN_V[ 29] = 0.25741386;  CURVE_OUT_V[ 29] = 3.2997481;
    CURVE_IN_V[ 30] = 0.2662902;  CURVE_OUT_V[ 30] = 3.29969444;
    CURVE_IN_V[ 31] = 0.27516654;  CURVE_OUT_V[ 31] = 3.29963008;
    CURVE_IN_V[ 32] = 0.28404288;  CURVE_OUT_V[ 32] = 3.29955306;
    CURVE_IN_V[ 33] = 0.29291922;  CURVE_OUT_V[ 33] = 3.29946117;
    CURVE_IN_V[ 34] = 0.30179556;  CURVE_OUT_V[ 34] = 3.29935184;
    CURVE_IN_V[ 35] = 0.3106719;  CURVE_OUT_V[ 35] = 3.2992222;
    CURVE_IN_V[ 36] = 0.31954824;  CURVE_OUT_V[ 36] = 3.29906904;
    CURVE_IN_V[ 37] = 0.32842458;  CURVE_OUT_V[ 37] = 3.29888879;
    CURVE_IN_V[ 38] = 0.33730092;  CURVE_OUT_V[ 38] = 3.29867762;
    CURVE_IN_V[ 39] = 0.34617726;  CURVE_OUT_V[ 39] = 3.29843139;
    CURVE_IN_V[ 40] = 0.3550536;  CURVE_OUT_V[ 40] = 3.2981458;
    CURVE_IN_V[ 41] = 0.36392994;  CURVE_OUT_V[ 41] = 3.29781641;
    CURVE_IN_V[ 42] = 0.37280628;  CURVE_OUT_V[ 42] = 3.29743876;
    CURVE_IN_V[ 43] = 0.38168262;  CURVE_OUT_V[ 43] = 3.29700852;
    CURVE_IN_V[ 44] = 0.39055896;  CURVE_OUT_V[ 44] = 3.29652153;
    CURVE_IN_V[ 45] = 0.3994353;  CURVE_OUT_V[ 45] = 3.29597402;
    CURVE_IN_V[ 46] = 0.40831164;  CURVE_OUT_V[ 46] = 3.29536262;
    CURVE_IN_V[ 47] = 0.41718798;  CURVE_OUT_V[ 47] = 3.29468452;
    CURVE_IN_V[ 48] = 0.42606432;  CURVE_OUT_V[ 48] = 3.29393752;
    CURVE_IN_V[ 49] = 0.43494066;  CURVE_OUT_V[ 49] = 3.29312009;
    CURVE_IN_V[ 50] = 0.443817;  CURVE_OUT_V[ 50] = 3.29223134;
    CURVE_IN_V[ 51] = 0.45269334;  CURVE_OUT_V[ 51] = 3.29127105;
    CURVE_IN_V[ 52] = 0.46156968;  CURVE_OUT_V[ 52] = 3.29023964;
    CURVE_IN_V[ 53] = 0.47044602;  CURVE_OUT_V[ 53] = 3.28913806;
    CURVE_IN_V[ 54] = 0.47932236;  CURVE_OUT_V[ 54] = 3.28796779;
    CURVE_IN_V[ 55] = 0.4881987;  CURVE_OUT_V[ 55] = 3.28673066;
    CURVE_IN_V[ 56] = 0.49707504;  CURVE_OUT_V[ 56] = 3.28542888;
    CURVE_IN_V[ 57] = 0.50595138;  CURVE_OUT_V[ 57] = 3.28406485;
    CURVE_IN_V[ 58] = 0.51482772;  CURVE_OUT_V[ 58] = 3.28264112;
    CURVE_IN_V[ 59] = 0.52370406;  CURVE_OUT_V[ 59] = 3.28116033;
    CURVE_IN_V[ 60] = 0.5325804;  CURVE_OUT_V[ 60] = 3.27962512;
    CURVE_IN_V[ 61] = 0.54145674;  CURVE_OUT_V[ 61] = 3.27803809;
    CURVE_IN_V[ 62] = 0.55033308;  CURVE_OUT_V[ 62] = 3.27640172;
    CURVE_IN_V[ 63] = 0.55920942;  CURVE_OUT_V[ 63] = 3.2747184;
    CURVE_IN_V[ 64] = 0.56808576;  CURVE_OUT_V[ 64] = 3.27299035;
    CURVE_IN_V[ 65] = 0.5769621;  CURVE_OUT_V[ 65] = 3.27121961;
    CURVE_IN_V[ 66] = 0.58583844;  CURVE_OUT_V[ 66] = 3.26940806;
    CURVE_IN_V[ 67] = 0.59471478;  CURVE_OUT_V[ 67] = 3.26755739;
    CURVE_IN_V[ 68] = 0.60359112;  CURVE_OUT_V[ 68] = 3.2656691;
    CURVE_IN_V[ 69] = 0.61246746;  CURVE_OUT_V[ 69] = 3.26374453;
    CURVE_IN_V[ 70] = 0.6213438;  CURVE_OUT_V[ 70] = 3.26178484;
    CURVE_IN_V[ 71] = 0.63022014;  CURVE_OUT_V[ 71] = 3.25979102;
    CURVE_IN_V[ 72] = 0.63909648;  CURVE_OUT_V[ 72] = 3.25776393;
    CURVE_IN_V[ 73] = 0.64797282;  CURVE_OUT_V[ 73] = 3.25570428;
    CURVE_IN_V[ 74] = 0.65684916;  CURVE_OUT_V[ 74] = 3.25361265;
    CURVE_IN_V[ 75] = 0.6657255;  CURVE_OUT_V[ 75] = 3.25148951;
    CURVE_IN_V[ 76] = 0.67460184;  CURVE_OUT_V[ 76] = 3.24933522;
    CURVE_IN_V[ 77] = 0.68347818;  CURVE_OUT_V[ 77] = 3.24715005;
    CURVE_IN_V[ 78] = 0.69235452;  CURVE_OUT_V[ 78] = 3.24493417;
    CURVE_IN_V[ 79] = 0.70123086;  CURVE_OUT_V[ 79] = 3.24268769;
    CURVE_IN_V[ 80] = 0.7101072;  CURVE_OUT_V[ 80] = 3.24041064;
    CURVE_IN_V[ 81] = 0.71898354;  CURVE_OUT_V[ 81] = 3.238103;
    CURVE_IN_V[ 82] = 0.72785988;  CURVE_OUT_V[ 82] = 3.23576467;
    CURVE_IN_V[ 83] = 0.73673622;  CURVE_OUT_V[ 83] = 3.23339553;
    CURVE_IN_V[ 84] = 0.74561256;  CURVE_OUT_V[ 84] = 3.23099539;
    CURVE_IN_V[ 85] = 0.7544889;  CURVE_OUT_V[ 85] = 3.22856404;
    CURVE_IN_V[ 86] = 0.76336524;  CURVE_OUT_V[ 86] = 3.22610121;
    CURVE_IN_V[ 87] = 0.77224158;  CURVE_OUT_V[ 87] = 3.22360662;
    CURVE_IN_V[ 88] = 0.78111792;  CURVE_OUT_V[ 88] = 3.22107995;
    CURVE_IN_V[ 89] = 0.78999426;  CURVE_OUT_V[ 89] = 3.21852085;
    CURVE_IN_V[ 90] = 0.7988706;  CURVE_OUT_V[ 90] = 3.21592895;
    CURVE_IN_V[ 91] = 0.80774694;  CURVE_OUT_V[ 91] = 3.21330383;
    CURVE_IN_V[ 92] = 0.81662328;  CURVE_OUT_V[ 92] = 3.21064509;
    CURVE_IN_V[ 93] = 0.82549962;  CURVE_OUT_V[ 93] = 3.20795226;
    CURVE_IN_V[ 94] = 0.83437596;  CURVE_OUT_V[ 94] = 3.20522488;
    CURVE_IN_V[ 95] = 0.8432523;  CURVE_OUT_V[ 95] = 3.20246246;
    CURVE_IN_V[ 96] = 0.85212864;  CURVE_OUT_V[ 96] = 3.19966448;
    CURVE_IN_V[ 97] = 0.86100498;  CURVE_OUT_V[ 97] = 3.19683041;
    CURVE_IN_V[ 98] = 0.86988132;  CURVE_OUT_V[ 98] = 3.19395969;
    CURVE_IN_V[ 99] = 0.87875766;  CURVE_OUT_V[ 99] = 3.19105173;
    CURVE_IN_V[100] = 0.887634;  CURVE_OUT_V[100] = 3.18810594;
    CURVE_IN_V[101] = 0.89651034;  CURVE_OUT_V[101] = 3.18512168;
    CURVE_IN_V[102] = 0.90538668;  CURVE_OUT_V[102] = 3.18209831;
    CURVE_IN_V[103] = 0.91426302;  CURVE_OUT_V[103] = 3.17903514;
    CURVE_IN_V[104] = 0.92313936;  CURVE_OUT_V[104] = 3.17593149;
    CURVE_IN_V[105] = 0.9320157;  CURVE_OUT_V[105] = 3.17278661;
    CURVE_IN_V[106] = 0.94089204;  CURVE_OUT_V[106] = 3.16959975;
    CURVE_IN_V[107] = 0.94976838;  CURVE_OUT_V[107] = 3.16637012;
    CURVE_IN_V[108] = 0.95864472;  CURVE_OUT_V[108] = 3.16309691;
    CURVE_IN_V[109] = 0.96752106;  CURVE_OUT_V[109] = 3.15977926;
    CURVE_IN_V[110] = 0.9763974;  CURVE_OUT_V[110] = 3.1564163;
    CURVE_IN_V[111] = 0.98527374;  CURVE_OUT_V[111] = 3.1530071;
    CURVE_IN_V[112] = 0.99415008;  CURVE_OUT_V[112] = 3.14955071;
    CURVE_IN_V[113] = 1.00302642;  CURVE_OUT_V[113] = 3.14604614;
    CURVE_IN_V[114] = 1.01190276;  CURVE_OUT_V[114] = 3.14249235;
    CURVE_IN_V[115] = 1.0207791;  CURVE_OUT_V[115] = 3.13888826;
    CURVE_IN_V[116] = 1.02965544;  CURVE_OUT_V[116] = 3.13523277;
    CURVE_IN_V[117] = 1.03853178;  CURVE_OUT_V[117] = 3.13152468;
    CURVE_IN_V[118] = 1.04740812;  CURVE_OUT_V[118] = 3.1277628;
    CURVE_IN_V[119] = 1.05628446;  CURVE_OUT_V[119] = 3.12394584;
    CURVE_IN_V[120] = 1.0651608;  CURVE_OUT_V[120] = 3.12007249;
    CURVE_IN_V[121] = 1.07403714;  CURVE_OUT_V[121] = 3.11614136;
    CURVE_IN_V[122] = 1.08291348;  CURVE_OUT_V[122] = 3.11215101;
    CURVE_IN_V[123] = 1.09178982;  CURVE_OUT_V[123] = 3.10809993;
    CURVE_IN_V[124] = 1.10066616;  CURVE_OUT_V[124] = 3.10398654;
    CURVE_IN_V[125] = 1.1095425;  CURVE_OUT_V[125] = 3.09980919;
    CURVE_IN_V[126] = 1.11841884;  CURVE_OUT_V[126] = 3.09556616;
    CURVE_IN_V[127] = 1.12729518;  CURVE_OUT_V[127] = 3.09125565;
    CURVE_IN_V[128] = 1.13617152;  CURVE_OUT_V[128] = 3.08687576;
    CURVE_IN_V[129] = 1.14504786;  CURVE_OUT_V[129] = 3.08242451;
    CURVE_IN_V[130] = 1.1539242;  CURVE_OUT_V[130] = 3.07789983;
    CURVE_IN_V[131] = 1.16280054;  CURVE_OUT_V[131] = 3.07329952;
    CURVE_IN_V[132] = 1.17167688;  CURVE_OUT_V[132] = 3.06862132;
    CURVE_IN_V[133] = 1.18055322;  CURVE_OUT_V[133] = 3.0638628;
    CURVE_IN_V[134] = 1.18942956;  CURVE_OUT_V[134] = 3.05902143;
    CURVE_IN_V[135] = 1.1983059;  CURVE_OUT_V[135] = 3.05409456;
    CURVE_IN_V[136] = 1.20718224;  CURVE_OUT_V[136] = 3.04907939;
    CURVE_IN_V[137] = 1.21605858;  CURVE_OUT_V[137] = 3.04397294;
    CURVE_IN_V[138] = 1.22493492;  CURVE_OUT_V[138] = 3.03877212;
    CURVE_IN_V[139] = 1.23381126;  CURVE_OUT_V[139] = 3.03347362;
    CURVE_IN_V[140] = 1.2426876;  CURVE_OUT_V[140] = 3.02807397;
    CURVE_IN_V[141] = 1.25156394;  CURVE_OUT_V[141] = 3.02256948;
    CURVE_IN_V[142] = 1.26044028;  CURVE_OUT_V[142] = 3.01695625;
    CURVE_IN_V[143] = 1.26931662;  CURVE_OUT_V[143] = 3.01123015;
    CURVE_IN_V[144] = 1.27819296;  CURVE_OUT_V[144] = 3.00538679;
    CURVE_IN_V[145] = 1.2870693;  CURVE_OUT_V[145] = 2.9994215;
    CURVE_IN_V[146] = 1.29594564;  CURVE_OUT_V[146] = 2.99332932;
    CURVE_IN_V[147] = 1.30482198;  CURVE_OUT_V[147] = 2.98710495;
    CURVE_IN_V[148] = 1.31369832;  CURVE_OUT_V[148] = 2.98074275;
    CURVE_IN_V[149] = 1.32257466;  CURVE_OUT_V[149] = 2.97423669;
    CURVE_IN_V[150] = 1.331451;  CURVE_OUT_V[150] = 2.9675803;
    CURVE_IN_V[151] = 1.34032734;  CURVE_OUT_V[151] = 2.96076666;
    CURVE_IN_V[152] = 1.34920368;  CURVE_OUT_V[152] = 2.95378831;
    CURVE_IN_V[153] = 1.35808002;  CURVE_OUT_V[153] = 2.94663727;
    CURVE_IN_V[154] = 1.36695636;  CURVE_OUT_V[154] = 2.93930488;
    CURVE_IN_V[155] = 1.3758327;  CURVE_OUT_V[155] = 2.93178183;
    CURVE_IN_V[156] = 1.38470904;  CURVE_OUT_V[156] = 2.92405799;
    CURVE_IN_V[157] = 1.39358538;  CURVE_OUT_V[157] = 2.91612241;
    CURVE_IN_V[158] = 1.40246172;  CURVE_OUT_V[158] = 2.90796313;
    CURVE_IN_V[159] = 1.41133806;  CURVE_OUT_V[159] = 2.89956713;
    CURVE_IN_V[160] = 1.4202144;  CURVE_OUT_V[160] = 2.89092015;
    CURVE_IN_V[161] = 1.42909074;  CURVE_OUT_V[161] = 2.88200653;
    CURVE_IN_V[162] = 1.43796708;  CURVE_OUT_V[162] = 2.87280901;
    CURVE_IN_V[163] = 1.44684342;  CURVE_OUT_V[163] = 2.86330854;
    CURVE_IN_V[164] = 1.45571976;  CURVE_OUT_V[164] = 2.85348393;
    CURVE_IN_V[165] = 1.4645961;  CURVE_OUT_V[165] = 2.84331161;
    CURVE_IN_V[166] = 1.47347244;  CURVE_OUT_V[166] = 2.83276517;
    CURVE_IN_V[167] = 1.48234878;  CURVE_OUT_V[167] = 2.82181487;
    CURVE_IN_V[168] = 1.49122512;  CURVE_OUT_V[168] = 2.81042709;
    CURVE_IN_V[169] = 1.50010146;  CURVE_OUT_V[169] = 2.79856357;
    CURVE_IN_V[170] = 1.5089778;  CURVE_OUT_V[170] = 2.78618044;
    CURVE_IN_V[171] = 1.51785414;  CURVE_OUT_V[171] = 2.77322711;
    CURVE_IN_V[172] = 1.52673048;  CURVE_OUT_V[172] = 2.7596447;
    CURVE_IN_V[173] = 1.53560682;  CURVE_OUT_V[173] = 2.7453641;
    CURVE_IN_V[174] = 1.54448316;  CURVE_OUT_V[174] = 2.73030339;
    CURVE_IN_V[175] = 1.5533595;  CURVE_OUT_V[175] = 2.71436433;
    CURVE_IN_V[176] = 1.56223584;  CURVE_OUT_V[176] = 2.69742766;
    CURVE_IN_V[177] = 1.57111218;  CURVE_OUT_V[177] = 2.67934657;
    CURVE_IN_V[178] = 1.57998852;  CURVE_OUT_V[178] = 2.65993746;
    CURVE_IN_V[179] = 1.58886486;  CURVE_OUT_V[179] = 2.63896683;
    CURVE_IN_V[180] = 1.5977412;  CURVE_OUT_V[180] = 2.61613244;
    CURVE_IN_V[181] = 1.60661754;  CURVE_OUT_V[181] = 2.59103663;
    CURVE_IN_V[182] = 1.61549388;  CURVE_OUT_V[182] = 2.56315082;
    CURVE_IN_V[183] = 1.62437022;  CURVE_OUT_V[183] = 2.53177823;
    CURVE_IN_V[184] = 1.63324656;  CURVE_OUT_V[184] = 2.49605025;
    CURVE_IN_V[185] = 1.6421229;  CURVE_OUT_V[185] = 2.45505557;
    CURVE_IN_V[186] = 1.65099924;  CURVE_OUT_V[186] = 2.40821208;
    CURVE_IN_V[187] = 1.65987558;  CURVE_OUT_V[187] = 2.35565763;
    CURVE_IN_V[188] = 1.66875192;  CURVE_OUT_V[188] = 2.29811561;
    CURVE_IN_V[189] = 1.67762826;  CURVE_OUT_V[189] = 2.23641134;
    CURVE_IN_V[190] = 1.6865046;  CURVE_OUT_V[190] = 2.17124098;
    CURVE_IN_V[191] = 1.69538094;  CURVE_OUT_V[191] = 2.10318659;
    CURVE_IN_V[192] = 1.70425728;  CURVE_OUT_V[192] = 2.03277112;
    CURVE_IN_V[193] = 1.71313362;  CURVE_OUT_V[193] = 1.96049046;
    CURVE_IN_V[194] = 1.72200996;  CURVE_OUT_V[194] = 1.88682677;
    CURVE_IN_V[195] = 1.7308863;  CURVE_OUT_V[195] = 1.81225305;
    CURVE_IN_V[196] = 1.73976264;  CURVE_OUT_V[196] = 1.73723485;
    CURVE_IN_V[197] = 1.74863898;  CURVE_OUT_V[197] = 1.66223119;
    CURVE_IN_V[198] = 1.75751532;  CURVE_OUT_V[198] = 1.58769528;
    CURVE_IN_V[199] = 1.76639166;  CURVE_OUT_V[199] = 1.51407463;
    CURVE_IN_V[200] = 1.775268;  CURVE_OUT_V[200] = 1.44180981;
    CURVE_IN_V[201] = 1.78414434;  CURVE_OUT_V[201] = 1.37133123;
    CURVE_IN_V[202] = 1.79302068;  CURVE_OUT_V[202] = 1.30305319;
    CURVE_IN_V[203] = 1.80189702;  CURVE_OUT_V[203] = 1.23736498;
    CURVE_IN_V[204] = 1.81077336;  CURVE_OUT_V[204] = 1.17461912;
    CURVE_IN_V[205] = 1.8196497;  CURVE_OUT_V[205] = 1.11511789;
    CURVE_IN_V[206] = 1.82852604;  CURVE_OUT_V[206] = 1.05909971;
    CURVE_IN_V[207] = 1.83740238;  CURVE_OUT_V[207] = 1.00672828;
    CURVE_IN_V[208] = 1.84627872;  CURVE_OUT_V[208] = 0.958086902;
    CURVE_IN_V[209] = 1.85515506;  CURVE_OUT_V[209] = 0.913180037;
    CURVE_IN_V[210] = 1.8640314;  CURVE_OUT_V[210] = 0.87193985;
    CURVE_IN_V[211] = 1.87290774;  CURVE_OUT_V[211] = 0.834229192;
    CURVE_IN_V[212] = 1.88178408;  CURVE_OUT_V[212] = 0.799833524;
    CURVE_IN_V[213] = 1.89066042;  CURVE_OUT_V[213] = 0.768455553;
    CURVE_IN_V[214] = 1.89953676;  CURVE_OUT_V[214] = 0.73973967;
    CURVE_IN_V[215] = 1.9084131;  CURVE_OUT_V[215] = 0.713321437;
    CURVE_IN_V[216] = 1.91728944;  CURVE_OUT_V[216] = 0.688869151;
    CURVE_IN_V[217] = 1.92616578;  CURVE_OUT_V[217] = 0.666101236;
    CURVE_IN_V[218] = 1.93504212;  CURVE_OUT_V[218] = 0.644786077;
    CURVE_IN_V[219] = 1.94391846;  CURVE_OUT_V[219] = 0.624734812;
    CURVE_IN_V[220] = 1.9527948;  CURVE_OUT_V[220] = 0.605793036;
    CURVE_IN_V[221] = 1.96167114;  CURVE_OUT_V[221] = 0.58783355;
    CURVE_IN_V[222] = 1.97054748;  CURVE_OUT_V[222] = 0.570750574;
    CURVE_IN_V[223] = 1.97942382;  CURVE_OUT_V[223] = 0.55445528;
    CURVE_IN_V[224] = 1.98830016;  CURVE_OUT_V[224] = 0.538872375;
    CURVE_IN_V[225] = 1.9971765;  CURVE_OUT_V[225] = 0.52393747;
    CURVE_IN_V[226] = 2.00605284;  CURVE_OUT_V[226] = 0.509595061;
    CURVE_IN_V[227] = 2.01492918;  CURVE_OUT_V[227] = 0.49579694;
    CURVE_IN_V[228] = 2.02380552;  CURVE_OUT_V[228] = 0.482500953;
    CURVE_IN_V[229] = 2.03268186;  CURVE_OUT_V[229] = 0.469670013;
    CURVE_IN_V[230] = 2.0415582;  CURVE_OUT_V[230] = 0.457271299;
    CURVE_IN_V[231] = 2.05043454;  CURVE_OUT_V[231] = 0.445275624;
    CURVE_IN_V[232] = 2.05931088;  CURVE_OUT_V[232] = 0.433656897;
    CURVE_IN_V[233] = 2.06818722;  CURVE_OUT_V[233] = 0.422391703;
    CURVE_IN_V[234] = 2.07706356;  CURVE_OUT_V[234] = 0.411458934;
    CURVE_IN_V[235] = 2.0859399;  CURVE_OUT_V[235] = 0.400839497;
    CURVE_IN_V[236] = 2.09481624;  CURVE_OUT_V[236] = 0.390516061;
    CURVE_IN_V[237] = 2.10369258;  CURVE_OUT_V[237] = 0.380472839;
    CURVE_IN_V[238] = 2.11256892;  CURVE_OUT_V[238] = 0.370695415;
    CURVE_IN_V[239] = 2.12144526;  CURVE_OUT_V[239] = 0.361170581;
    CURVE_IN_V[240] = 2.1303216;  CURVE_OUT_V[240] = 0.351886211;
    CURVE_IN_V[241] = 2.13919794;  CURVE_OUT_V[241] = 0.342831139;
    CURVE_IN_V[242] = 2.14807428;  CURVE_OUT_V[242] = 0.333995066;
    CURVE_IN_V[243] = 2.15695062;  CURVE_OUT_V[243] = 0.325368469;
    CURVE_IN_V[244] = 2.16582696;  CURVE_OUT_V[244] = 0.316942525;
    CURVE_IN_V[245] = 2.1747033;  CURVE_OUT_V[245] = 0.308709046;
    CURVE_IN_V[246] = 2.18357964;  CURVE_OUT_V[246] = 0.300660418;
    CURVE_IN_V[247] = 2.19245598;  CURVE_OUT_V[247] = 0.292789551;
    CURVE_IN_V[248] = 2.20133232;  CURVE_OUT_V[248] = 0.285089832;
    CURVE_IN_V[249] = 2.21020866;  CURVE_OUT_V[249] = 0.277555085;
    CURVE_IN_V[250] = 2.219085;  CURVE_OUT_V[250] = 0.270179531;
    CURVE_IN_V[251] = 2.22796134;  CURVE_OUT_V[251] = 0.262957761;
    CURVE_IN_V[252] = 2.23683768;  CURVE_OUT_V[252] = 0.255884701;
    CURVE_IN_V[253] = 2.24571402;  CURVE_OUT_V[253] = 0.24895559;
    CURVE_IN_V[254] = 2.25459036;  CURVE_OUT_V[254] = 0.242165953;
    CURVE_IN_V[255] = 2.2634667;  CURVE_OUT_V[255] = 0.235511584;
    CURVE_IN_V[256] = 2.27234304;  CURVE_OUT_V[256] = 0.228988523;
    CURVE_IN_V[257] = 2.28121938;  CURVE_OUT_V[257] = 0.222593043;
    CURVE_IN_V[258] = 2.29009572;  CURVE_OUT_V[258] = 0.216321633;
    CURVE_IN_V[259] = 2.29897206;  CURVE_OUT_V[259] = 0.210170985;
    CURVE_IN_V[260] = 2.3078484;  CURVE_OUT_V[260] = 0.204137986;
    CURVE_IN_V[261] = 2.31672474;  CURVE_OUT_V[261] = 0.198219713;
    CURVE_IN_V[262] = 2.32560108;  CURVE_OUT_V[262] = 0.192413428;
    CURVE_IN_V[263] = 2.33447742;  CURVE_OUT_V[263] = 0.186716588;
    CURVE_IN_V[264] = 2.34335376;  CURVE_OUT_V[264] = 0.181126868;
    CURVE_IN_V[265] = 2.3522301;  CURVE_OUT_V[265] = 0.175642212;
    CURVE_IN_V[266] = 2.36110644;  CURVE_OUT_V[266] = 0.170260943;
    CURVE_IN_V[267] = 2.36998278;  CURVE_OUT_V[267] = 0.164981948;
    CURVE_IN_V[268] = 2.37885912;  CURVE_OUT_V[268] = 0.15980485;
    CURVE_IN_V[269] = 2.38773546;  CURVE_OUT_V[269] = 0.154729584;
    CURVE_IN_V[270] = 2.3966118;  CURVE_OUT_V[270] = 0.1497548;
    CURVE_IN_V[271] = 2.40548814;  CURVE_OUT_V[271] = 0.144877005;
    CURVE_IN_V[272] = 2.41436448;  CURVE_OUT_V[272] = 0.140092127;
    CURVE_IN_V[273] = 2.42324082;  CURVE_OUT_V[273] = 0.13539686;
    CURVE_IN_V[274] = 2.43211716;  CURVE_OUT_V[274] = 0.130788734;
    CURVE_IN_V[275] = 2.4409935;  CURVE_OUT_V[275] = 0.126265821;
    CURVE_IN_V[276] = 2.44986984;  CURVE_OUT_V[276] = 0.121826518;
    CURVE_IN_V[277] = 2.45874618;  CURVE_OUT_V[277] = 0.117469431;
    CURVE_IN_V[278] = 2.46762252;  CURVE_OUT_V[278] = 0.113193313;
    CURVE_IN_V[279] = 2.47649886;  CURVE_OUT_V[279] = 0.108997034;
    CURVE_IN_V[280] = 2.4853752;  CURVE_OUT_V[280] = 0.104879562;
    CURVE_IN_V[281] = 2.49425154;  CURVE_OUT_V[281] = 0.100839955;
    CURVE_IN_V[282] = 2.50312788;  CURVE_OUT_V[282] = 0.0968773546;
    CURVE_IN_V[283] = 2.51200422;  CURVE_OUT_V[283] = 0.0929909874;
    CURVE_IN_V[284] = 2.52088056;  CURVE_OUT_V[284] = 0.0891801617;
    CURVE_IN_V[285] = 2.5297569;  CURVE_OUT_V[285] = 0.0854442697;
    CURVE_IN_V[286] = 2.53863324;  CURVE_OUT_V[286] = 0.08178279;
    CURVE_IN_V[287] = 2.54750958;  CURVE_OUT_V[287] = 0.0781952905;
    CURVE_IN_V[288] = 2.55638592;  CURVE_OUT_V[288] = 0.0746814319;
    CURVE_IN_V[289] = 2.56526226;  CURVE_OUT_V[289] = 0.0712409731;
    CURVE_IN_V[290] = 2.5741386;  CURVE_OUT_V[290] = 0.0678737757;
    CURVE_IN_V[291] = 2.58301494;  CURVE_OUT_V[291] = 0.0645798102;
    CURVE_IN_V[292] = 2.59189128;  CURVE_OUT_V[292] = 0.061359162;
    CURVE_IN_V[293] = 2.60076762;  CURVE_OUT_V[293] = 0.0582120382;
    CURVE_IN_V[294] = 2.60964396;  CURVE_OUT_V[294] = 0.055138774;
    CURVE_IN_V[295] = 2.6185203;  CURVE_OUT_V[295] = 0.052139839;
    CURVE_IN_V[296] = 2.62739664;  CURVE_OUT_V[296] = 0.049215844;
    CURVE_IN_V[297] = 2.63627298;  CURVE_OUT_V[297] = 0.0463675459;
    CURVE_IN_V[298] = 2.64514932;  CURVE_OUT_V[298] = 0.0435958519;
    CURVE_IN_V[299] = 2.65402566;  CURVE_OUT_V[299] = 0.0409018224;
    CURVE_IN_V[300] = 2.662902;  CURVE_OUT_V[300] = 0.0382866705;
    CURVE_IN_V[301] = 2.67177834;  CURVE_OUT_V[301] = 0.0357517595;
    CURVE_IN_V[302] = 2.68065468;  CURVE_OUT_V[302] = 0.0332985961;
    CURVE_IN_V[303] = 2.68953102;  CURVE_OUT_V[303] = 0.0309288186;
    CURVE_IN_V[304] = 2.69840736;  CURVE_OUT_V[304] = 0.0286441797;
    CURVE_IN_V[305] = 2.7072837;  CURVE_OUT_V[305] = 0.0264465228;
    CURVE_IN_V[306] = 2.71616004;  CURVE_OUT_V[306] = 0.0243377504;
    CURVE_IN_V[307] = 2.72503638;  CURVE_OUT_V[307] = 0.0223197846;
    CURVE_IN_V[308] = 2.73391272;  CURVE_OUT_V[308] = 0.0203945184;
    CURVE_IN_V[309] = 2.74278906;  CURVE_OUT_V[309] = 0.018563759;
    CURVE_IN_V[310] = 2.7516654;  CURVE_OUT_V[310] = 0.0168291616;
    CURVE_IN_V[311] = 2.76054174;  CURVE_OUT_V[311] = 0.0151921558;
    CURVE_IN_V[312] = 2.76941808;  CURVE_OUT_V[312] = 0.0136538668;
    CURVE_IN_V[313] = 2.77829442;  CURVE_OUT_V[313] = 0.0122150327;
    CURVE_IN_V[314] = 2.78717076;  CURVE_OUT_V[314] = 0.0108759224;
    CURVE_IN_V[315] = 2.7960471;  CURVE_OUT_V[315] = 0.00963625732;
    CURVE_IN_V[316] = 2.80492344;  CURVE_OUT_V[316] = 0.00849514353;
    CURVE_IN_V[317] = 2.81379978;  CURVE_OUT_V[317] = 0.00745101764;
    CURVE_IN_V[318] = 2.82267612;  CURVE_OUT_V[318] = 0.00650161288;
    CURVE_IN_V[319] = 2.83155246;  CURVE_OUT_V[319] = 0.00564394946;
    CURVE_IN_V[320] = 2.8404288;  CURVE_OUT_V[320] = 0.00487435268;
    CURVE_IN_V[321] = 2.84930514;  CURVE_OUT_V[321] = 0.00418850032;
    CURVE_IN_V[322] = 2.85818148;  CURVE_OUT_V[322] = 0.00358149891;
    CURVE_IN_V[323] = 2.86705782;  CURVE_OUT_V[323] = 0.00304798569;
    CURVE_IN_V[324] = 2.87593416;  CURVE_OUT_V[324] = 0.00258225118;
    CURVE_IN_V[325] = 2.8848105;  CURVE_OUT_V[325] = 0.00217837494;
    CURVE_IN_V[326] = 2.89368684;  CURVE_OUT_V[326] = 0.00183036604;
    CURVE_IN_V[327] = 2.90256318;  CURVE_OUT_V[327] = 0.0015322993;
    CURVE_IN_V[328] = 2.91143952;  CURVE_OUT_V[328] = 0.00127843903;
    CURVE_IN_V[329] = 2.92031586;  CURVE_OUT_V[329] = 0.00106334362;
    CURVE_IN_V[330] = 2.9291922;  CURVE_OUT_V[330] = 0.000881946217;
    CURVE_IN_V[331] = 2.93806854;  CURVE_OUT_V[331] = 0.000729609764;
    CURVE_IN_V[332] = 2.94694488;  CURVE_OUT_V[332] = 0.000602156793;
    CURVE_IN_V[333] = 2.95582122;  CURVE_OUT_V[333] = 0.000495876526;
    CURVE_IN_V[334] = 2.96469756;  CURVE_OUT_V[334] = 0.000407513359;
    CURVE_IN_V[335] = 2.9735739;  CURVE_OUT_V[335] = 0.000334241391;
    CURVE_IN_V[336] = 2.98245024;  CURVE_OUT_V[336] = 0.00027362975;
    CURVE_IN_V[337] = 2.99132658;  CURVE_OUT_V[337] = 0.000223602922;
    CURVE_IN_V[338] = 3.00020292;  CURVE_OUT_V[338] = 0.000182399544;
    CURVE_IN_V[339] = 3.00907926;  CURVE_OUT_V[339] = 0.000148532143;
    CURVE_IN_V[340] = 3.0179556;  CURVE_OUT_V[340] = 0.0001207495;
    CURVE_IN_V[341] = 3.02683194;  CURVE_OUT_V[341] = 9.80025243e-05;
    CURVE_IN_V[342] = 3.03570828;  CURVE_OUT_V[342] = 7.94140148e-05;
    CURVE_IN_V[343] = 3.04458462;  CURVE_OUT_V[343] = 6.42522892e-05;
    CURVE_IN_V[344] = 3.05346096;  CURVE_OUT_V[344] = 5.1908442e-05;
    CURVE_IN_V[345] = 3.0623373;  CURVE_OUT_V[345] = 4.18768774e-05;
    CURVE_IN_V[346] = 3.07121364;  CURVE_OUT_V[346] = 3.37387259e-05;
    CURVE_IN_V[347] = 3.08008998;  CURVE_OUT_V[347] = 2.71477633e-05;
    CURVE_IN_V[348] = 3.08896632;  CURVE_OUT_V[348] = 2.18184796e-05;
    CURVE_IN_V[349] = 3.09784266;  CURVE_OUT_V[349] = 1.75159895e-05;
    CURVE_IN_V[350] = 3.106719;  CURVE_OUT_V[350] = 1.40475149e-05;
    CURVE_IN_V[351] = 3.11559534;  CURVE_OUT_V[351] = 1.125521e-05;
    CURVE_IN_V[352] = 3.12447168;  CURVE_OUT_V[352] = 9.01013046e-06;
    CURVE_IN_V[353] = 3.13334802;  CURVE_OUT_V[353] = 7.20717853e-06;
    CURVE_IN_V[354] = 3.14222436;  CURVE_OUT_V[354] = 5.76087816e-06;
    CURVE_IN_V[355] = 3.1511007;  CURVE_OUT_V[355] = 4.60185486e-06;
    CURVE_IN_V[356] = 3.15997704;  CURVE_OUT_V[356] = 3.67391221e-06;
    CURVE_IN_V[357] = 3.16885338;  CURVE_OUT_V[357] = 2.93161181e-06;
    CURVE_IN_V[358] = 3.17772972;  CURVE_OUT_V[358] = 2.3382764e-06;
    CURVE_IN_V[359] = 3.18660606;  CURVE_OUT_V[359] = 1.86434744e-06;
    CURVE_IN_V[360] = 3.1954824;  CURVE_OUT_V[360] = 1.48603812e-06;
    CURVE_IN_V[361] = 3.20435874;  CURVE_OUT_V[361] = 1.18423209e-06;
    CURVE_IN_V[362] = 3.21323508;  CURVE_OUT_V[362] = 9.43585216e-07;
    CURVE_IN_V[363] = 3.22211142;  CURVE_OUT_V[363] = 7.51795076e-07;
    CURVE_IN_V[364] = 3.23098776;  CURVE_OUT_V[364] = 5.99008013e-07;
    CURVE_IN_V[365] = 3.2398641;  CURVE_OUT_V[365] = 4.77339037e-07;
    CURVE_IN_V[366] = 3.24874044;  CURVE_OUT_V[366] = 3.80483788e-07;
    CURVE_IN_V[367] = 3.25761678;  CURVE_OUT_V[367] = 3.03405502e-07;
    CURVE_IN_V[368] = 3.26649312;  CURVE_OUT_V[368] = 2.42082893e-07;
    CURVE_IN_V[369] = 3.27536946;  CURVE_OUT_V[369] = 1.93307396e-07;
    CURVE_IN_V[370] = 3.2842458;  CURVE_OUT_V[370] = 1.54520328e-07;
    CURVE_IN_V[371] = 3.29312214;  CURVE_OUT_V[371] = 1.23682279e-07;
    CURVE_IN_V[372] = 3.30199848;  CURVE_OUT_V[372] = 9.91684482e-08;
    CURVE_IN_V[373] = 3.31087482;  CURVE_OUT_V[373] = 7.9684876e-08;
    CURVE_IN_V[374] = 3.31975116;  CURVE_OUT_V[374] = 6.4201448e-08;
    CURVE_IN_V[375] = 3.3286275;  CURVE_OUT_V[375] = 5.18983579e-08;
    CURVE_IN_V[376] = 3.33750384;  CURVE_OUT_V[376] = 4.21233589e-08;
    CURVE_IN_V[377] = 3.34638018;  CURVE_OUT_V[377] = 3.43576494e-08;
    CURVE_IN_V[378] = 3.35525652;  CURVE_OUT_V[378] = 2.81886652e-08;
    CURVE_IN_V[379] = 3.36413286;  CURVE_OUT_V[379] = 2.3288393e-08;
    CURVE_IN_V[380] = 3.3730092;  CURVE_OUT_V[380] = 1.9396088e-08;
    CURVE_IN_V[381] = 3.38188554;  CURVE_OUT_V[381] = 1.63045146e-08;
    CURVE_IN_V[382] = 3.39076188;  CURVE_OUT_V[382] = 1.38489874e-08;
    CURVE_IN_V[383] = 3.39963822;  CURVE_OUT_V[383] = 1.1898652e-08;
    CURVE_IN_V[384] = 3.40851456;  CURVE_OUT_V[384] = 1.03495478e-08;
    CURVE_IN_V[385] = 3.4173909;  CURVE_OUT_V[385] = 9.11908821e-09;
    CURVE_IN_V[386] = 3.42626724;  CURVE_OUT_V[386] = 8.14167245e-09;
    CURVE_IN_V[387] = 3.43514358;  CURVE_OUT_V[387] = 7.36519591e-09;
    CURVE_IN_V[388] = 3.44401992;  CURVE_OUT_V[388] = 6.74827704e-09;
    CURVE_IN_V[389] = 3.45289626;  CURVE_OUT_V[389] = 6.2580524e-09;
    CURVE_IN_V[390] = 3.4617726;  CURVE_OUT_V[390] = 5.86842438e-09;
    CURVE_IN_V[391] = 3.47064894;  CURVE_OUT_V[391] = 5.55866967e-09;
    CURVE_IN_V[392] = 3.47952528;  CURVE_OUT_V[392] = 5.31233334e-09;
    CURVE_IN_V[393] = 3.48840162;  CURVE_OUT_V[393] = 5.11634921e-09;
    CURVE_IN_V[394] = 3.49727796;  CURVE_OUT_V[394] = 4.96034431e-09;
    CURVE_IN_V[395] = 3.5061543;  CURVE_OUT_V[395] = 4.83608134e-09;
    CURVE_IN_V[396] = 3.51503064;  CURVE_OUT_V[396] = 4.73702159e-09;
    CURVE_IN_V[397] = 3.52390698;  CURVE_OUT_V[397] = 4.65797322e-09;
    CURVE_IN_V[398] = 3.53278332;  CURVE_OUT_V[398] = 4.59481437e-09;
    CURVE_IN_V[399] = 3.54165966;  CURVE_OUT_V[399] = 4.54427314e-09;
    CURVE_IN_V[400] = 3.550536;  CURVE_OUT_V[400] = 4.50375146e-09;
    curve_loaded = 1'b1;
  endfunction


  // Pin capacitance of in_v, published on in_c with a pin count of 1 (see NOTE 16).
  localparam real C_PIN_IN = 8.319746946e-15;  // F, measured (see NOTE 16)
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
//         40.71 fF, is the load on net outm2 at instance ro_vco/xinv11 of the
//         parent netlist: device capacitance 40.71 fF (xinv2 gaincell.out-,
//         xinv3 gaincell.in+, xinv12 inv2.in). It was measured in ngspice
//         with those cards alone on the node, the node driven rail to rail
//         and back by a ramp of 272 ps 10%-90%, as (charge in on the rise -
//         charge in on the fall) / (2 x swing), which cancels static
//         conduction. xinv2 (gaincell.out-) also drives this net; the
//         measurement holds its gates at the rail that turns its channels
//         off, so its capacitance is included and its drive is not modelled.
//         Override per instance, e.g. #(.C_LOAD_F(8.142e-14)) for twice the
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
//         slew that differs from C_LOAD_F's by more than LOAD_ALLOW_S, 12.2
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
//         (930.4 ps, the longest edge in the table). The DC transfer is
//         therefore the measured one, while an input ramping toward the
//         threshold keeps postponing the update and the output does not move
//         ahead of its delay.
//
// NOTE 9. Load axis. Measured at 0 fF, 20.35 fF, 40.71 fF, 81.42 fF, 162.8
//         fF, that is 0, 0.5, 1, 2, 4 times the default: zero is the unloaded
//         deck, and 0.5x to 4x spans a factor of 8 around the default for an
//         instance whose fan-out differs from the one measured. Between
//         points delay and time constant are interpolated linearly in load:
//         predicting each interior point from its neighbours, the worst error
//         is 12.2 ps linear in load and 48.5 ps linear in log(load). Outside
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
//          supplies at their DC levels, the pin driven 4.504e-09 V to 3.3 V
//          and back by a ramp of 272 ps 10%-90%, as (charge in on the rise -
//          charge in on the fall) / (2 x swing), which cancels static
//          conduction (residual 1.8% of the capacitive charge). The block's
//          own output is at the load the parent puts on it (ro_vco/outm2
//          40.71 fF): the Miller charge through the gate-drain capacitance
//          depends on how far the output moves during the input ramp.
//
// NOTE 17. Superposition. On net outm2 at ro_vco/xinv11 the published pin
//          capacitances (xinv12 inv2.in 24.04 fF; 24.04 fF, each measured on
//          its own block at its own centred slew) plus the fixed part no
//          model publishes (16.09 fF: ro_vco/xinv2 (driver gaincell.out-),
//          ro_vco/xinv3 (input pin gaincell.in+); measured as C_EFF with only
//          those cards attached) come to 40.13 fF, against 40.71 fF for the
//          whole node: -1.43%. The bound is 5%: the two measurements repeat
//          to 0.1% between step sizes, and C_EFF moves about 1.2% for a 25%
//          change of slew, so 5% admits a receiver centred within about 2x of
//          this driver's slew.
