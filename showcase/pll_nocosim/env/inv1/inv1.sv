`timescale 1fs/1fs
// inv1: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: DEFAULT, no measured input edge or step response: centred on the fastest fitted pole's 10-90 time (164.4 ps), 0.25x..4x.
// Load: C_LOAD_F, default 39.66 fF measured in the parent netlist (see NOTE 2).
// Supply, ground and body pins are declared but not read (see NOTE 3).
// Time: purely event-driven (10 PWL segments, max deviation 0.477% <= 0.5% of swing, exact T_PD at 50%) (see NOTE 1).

module inv1 #(
  parameter real C_LOAD_F = 3.966e-14  // F, output load (see NOTE 1)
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
  localparam real V_THRESHOLD = 1.750094163;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999946;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 1.04207381e-07;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999782;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.64;  // V, 10%-90% of the characterized input range, 0.0..3.3 V

  // Edge timing by input slew (see NOTE 6)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;            // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;   // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 8.222033191e-10;  // s, longest input-event gap read as one ramp (see NOTE 7)
  localparam real T_QUIET_S       = 9.43544279e-10;   // s, settle delay for a change that does not cross (see NOTE 8)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Load axis (see NOTE 9)
  localparam int  N_LOAD    = 5;  // table entries

  // Load net (see NOTE 4)
  localparam real C_LOAD_DEFAULT_F = 3.966e-14;        // F, C_LOAD_F's default, the measured context load
  localparam real LOAD_ALLOW_S     = 1.246545688e-11;  // s, the load axis's worst interpolation error
  localparam bit  LOAD_LOG_INTERP  = 1'b0;             // the load axis is interpolated in log(load)

  // Slew x load tables, set by their initializers and never written (see NOTE 10)
  real SLEW_S [0:N_SLEW-1] = '{4.111016595e-11, 8.222033191e-11, 1.644406638e-10, 3.288813276e-10, 6.577626553e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 1.983e-14, 3.966e-14, 7.932e-14, 1.586e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.511235689e-11, 3.141485845e-11, 3.946746048e-11, 4.922154144e-11, 6.052477941e-11},
    '{4.982588283e-11, 6.019197951e-11, 7.804795692e-11, 1.014642911e-10, 1.304584098e-10},
    '{7.428818495e-11, 8.417718662e-11, 1.054177212e-10, 1.380854662e-10, 1.802668027e-10},
    '{1.231678691e-10, 1.326458387e-10, 1.529860579e-10, 1.951608962e-10, 2.57464188e-10},
    '{2.208156696e-10, 2.299905899e-10, 2.493435434e-10, 2.906074797e-10, 3.743973011e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.481270341e-11, 3.94199388e-11, 4.582565389e-11, 5.512460845e-11, 6.657427924e-11},
    '{8.298474027e-11, 8.663259665e-11, 9.779641095e-11, 1.164748984e-10, 1.439364942e-10},
    '{1.306095131e-10, 1.336050676e-10, 1.429138885e-10, 1.661475665e-10, 2.024128505e-10},
    '{2.252525117e-10, 2.278159878e-10, 2.353438635e-10, 2.561135776e-10, 3.029120609e-10},
    '{4.138100033e-10, 4.161469265e-10, 4.223250541e-10, 4.390273167e-10, 4.827871171e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{1.448530904e-11, 2.141381003e-11, 3.317566418e-11, 5.366232985e-11, 8.91918587e-11},
    '{3.771548161e-11, 4.087544242e-11, 5.34500484e-11, 7.973479687e-11, 1.261131166e-10},
    '{6.364721102e-11, 6.432891822e-11, 7.257413884e-11, 9.90454147e-11, 1.507327209e-10},
    '{1.1551064e-10, 1.155106929e-10, 1.179594322e-10, 1.363711623e-10, 1.900497525e-10},
    '{2.191852045e-10, 2.191852542e-10, 2.191857555e-10, 2.253091805e-10, 2.641266264e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.128168416e-11, 2.610433898e-11, 3.575218227e-11, 5.416740766e-11, 8.746961042e-11},
    '{6.892001643e-11, 6.922546925e-11, 7.573270374e-11, 9.554350719e-11, 1.353895322e-10},
    '{1.169434584e-10, 1.169436111e-10, 1.193446375e-10, 1.343501897e-10, 1.74611496e-10},
    '{2.129903556e-10, 2.129904756e-10, 2.129908989e-10, 2.197548259e-10, 2.519527688e-10},
    '{4.049872918e-10, 4.049873072e-10, 4.049875364e-10, 4.049877047e-10, 4.20563733e-10}};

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
  localparam real DOMAIN_HI  = 3.3;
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
    CURVE_IN_V[  1] = 0.00825;  CURVE_OUT_V[  1] = 3.29999934;
    CURVE_IN_V[  2] = 0.0165;  CURVE_OUT_V[  2] = 3.29999919;
    CURVE_IN_V[  3] = 0.02475;  CURVE_OUT_V[  3] = 3.299999;
    CURVE_IN_V[  4] = 0.033;  CURVE_OUT_V[  4] = 3.29999877;
    CURVE_IN_V[  5] = 0.04125;  CURVE_OUT_V[  5] = 3.2999985;
    CURVE_IN_V[  6] = 0.0495;  CURVE_OUT_V[  6] = 3.29999816;
    CURVE_IN_V[  7] = 0.05775;  CURVE_OUT_V[  7] = 3.29999774;
    CURVE_IN_V[  8] = 0.066;  CURVE_OUT_V[  8] = 3.29999723;
    CURVE_IN_V[  9] = 0.07425;  CURVE_OUT_V[  9] = 3.2999966;
    CURVE_IN_V[ 10] = 0.0825;  CURVE_OUT_V[ 10] = 3.29999584;
    CURVE_IN_V[ 11] = 0.09075;  CURVE_OUT_V[ 11] = 3.29999491;
    CURVE_IN_V[ 12] = 0.099;  CURVE_OUT_V[ 12] = 3.29999377;
    CURVE_IN_V[ 13] = 0.10725;  CURVE_OUT_V[ 13] = 3.29999238;
    CURVE_IN_V[ 14] = 0.1155;  CURVE_OUT_V[ 14] = 3.29999069;
    CURVE_IN_V[ 15] = 0.12375;  CURVE_OUT_V[ 15] = 3.29998863;
    CURVE_IN_V[ 16] = 0.132;  CURVE_OUT_V[ 16] = 3.29998612;
    CURVE_IN_V[ 17] = 0.14025;  CURVE_OUT_V[ 17] = 3.29998308;
    CURVE_IN_V[ 18] = 0.1485;  CURVE_OUT_V[ 18] = 3.29997938;
    CURVE_IN_V[ 19] = 0.15675;  CURVE_OUT_V[ 19] = 3.2999749;
    CURVE_IN_V[ 20] = 0.165;  CURVE_OUT_V[ 20] = 3.29996947;
    CURVE_IN_V[ 21] = 0.17325;  CURVE_OUT_V[ 21] = 3.2999629;
    CURVE_IN_V[ 22] = 0.1815;  CURVE_OUT_V[ 22] = 3.29995497;
    CURVE_IN_V[ 23] = 0.18975;  CURVE_OUT_V[ 23] = 3.29994541;
    CURVE_IN_V[ 24] = 0.198;  CURVE_OUT_V[ 24] = 3.2999339;
    CURVE_IN_V[ 25] = 0.20625;  CURVE_OUT_V[ 25] = 3.29992006;
    CURVE_IN_V[ 26] = 0.2145;  CURVE_OUT_V[ 26] = 3.29990345;
    CURVE_IN_V[ 27] = 0.22275;  CURVE_OUT_V[ 27] = 3.29988354;
    CURVE_IN_V[ 28] = 0.231;  CURVE_OUT_V[ 28] = 3.29985973;
    CURVE_IN_V[ 29] = 0.23925;  CURVE_OUT_V[ 29] = 3.2998313;
    CURVE_IN_V[ 30] = 0.2475;  CURVE_OUT_V[ 30] = 3.29979742;
    CURVE_IN_V[ 31] = 0.25575;  CURVE_OUT_V[ 31] = 3.2997571;
    CURVE_IN_V[ 32] = 0.264;  CURVE_OUT_V[ 32] = 3.29970924;
    CURVE_IN_V[ 33] = 0.27225;  CURVE_OUT_V[ 33] = 3.29965252;
    CURVE_IN_V[ 34] = 0.2805;  CURVE_OUT_V[ 34] = 3.29958545;
    CURVE_IN_V[ 35] = 0.28875;  CURVE_OUT_V[ 35] = 3.29950634;
    CURVE_IN_V[ 36] = 0.297;  CURVE_OUT_V[ 36] = 3.29941324;
    CURVE_IN_V[ 37] = 0.30525;  CURVE_OUT_V[ 37] = 3.29930397;
    CURVE_IN_V[ 38] = 0.3135;  CURVE_OUT_V[ 38] = 3.29917612;
    CURVE_IN_V[ 39] = 0.32175;  CURVE_OUT_V[ 39] = 3.299027;
    CURVE_IN_V[ 40] = 0.33;  CURVE_OUT_V[ 40] = 3.29885369;
    CURVE_IN_V[ 41] = 0.33825;  CURVE_OUT_V[ 41] = 3.29865304;
    CURVE_IN_V[ 42] = 0.3465;  CURVE_OUT_V[ 42] = 3.29842172;
    CURVE_IN_V[ 43] = 0.35475;  CURVE_OUT_V[ 43] = 3.29815627;
    CURVE_IN_V[ 44] = 0.363;  CURVE_OUT_V[ 44] = 3.2978531;
    CURVE_IN_V[ 45] = 0.37125;  CURVE_OUT_V[ 45] = 3.29750866;
    CURVE_IN_V[ 46] = 0.3795;  CURVE_OUT_V[ 46] = 3.29711942;
    CURVE_IN_V[ 47] = 0.38775;  CURVE_OUT_V[ 47] = 3.29668202;
    CURVE_IN_V[ 48] = 0.396;  CURVE_OUT_V[ 48] = 3.29619332;
    CURVE_IN_V[ 49] = 0.40425;  CURVE_OUT_V[ 49] = 3.2956505;
    CURVE_IN_V[ 50] = 0.4125;  CURVE_OUT_V[ 50] = 3.29505111;
    CURVE_IN_V[ 51] = 0.42075;  CURVE_OUT_V[ 51] = 3.29439313;
    CURVE_IN_V[ 52] = 0.429;  CURVE_OUT_V[ 52] = 3.29367502;
    CURVE_IN_V[ 53] = 0.43725;  CURVE_OUT_V[ 53] = 3.29289575;
    CURVE_IN_V[ 54] = 0.4455;  CURVE_OUT_V[ 54] = 3.29205475;
    CURVE_IN_V[ 55] = 0.45375;  CURVE_OUT_V[ 55] = 3.29115198;
    CURVE_IN_V[ 56] = 0.462;  CURVE_OUT_V[ 56] = 3.29018784;
    CURVE_IN_V[ 57] = 0.47025;  CURVE_OUT_V[ 57] = 3.28916314;
    CURVE_IN_V[ 58] = 0.4785;  CURVE_OUT_V[ 58] = 3.28807905;
    CURVE_IN_V[ 59] = 0.48675;  CURVE_OUT_V[ 59] = 3.28693705;
    CURVE_IN_V[ 60] = 0.495;  CURVE_OUT_V[ 60] = 3.28573887;
    CURVE_IN_V[ 61] = 0.50325;  CURVE_OUT_V[ 61] = 3.28448641;
    CURVE_IN_V[ 62] = 0.5115;  CURVE_OUT_V[ 62] = 3.2831817;
    CURVE_IN_V[ 63] = 0.51975;  CURVE_OUT_V[ 63] = 3.28182684;
    CURVE_IN_V[ 64] = 0.528;  CURVE_OUT_V[ 64] = 3.28042396;
    CURVE_IN_V[ 65] = 0.53625;  CURVE_OUT_V[ 65] = 3.27897516;
    CURVE_IN_V[ 66] = 0.5445;  CURVE_OUT_V[ 66] = 3.27748249;
    CURVE_IN_V[ 67] = 0.55275;  CURVE_OUT_V[ 67] = 3.27594793;
    CURVE_IN_V[ 68] = 0.561;  CURVE_OUT_V[ 68] = 3.27437335;
    CURVE_IN_V[ 69] = 0.56925;  CURVE_OUT_V[ 69] = 3.27276049;
    CURVE_IN_V[ 70] = 0.5775;  CURVE_OUT_V[ 70] = 3.27111098;
    CURVE_IN_V[ 71] = 0.58575;  CURVE_OUT_V[ 71] = 3.26942631;
    CURVE_IN_V[ 72] = 0.594;  CURVE_OUT_V[ 72] = 3.26770783;
    CURVE_IN_V[ 73] = 0.60225;  CURVE_OUT_V[ 73] = 3.26595676;
    CURVE_IN_V[ 74] = 0.6105;  CURVE_OUT_V[ 74] = 3.26417419;
    CURVE_IN_V[ 75] = 0.61875;  CURVE_OUT_V[ 75] = 3.26236106;
    CURVE_IN_V[ 76] = 0.627;  CURVE_OUT_V[ 76] = 3.26051822;
    CURVE_IN_V[ 77] = 0.63525;  CURVE_OUT_V[ 77] = 3.25864639;
    CURVE_IN_V[ 78] = 0.6435;  CURVE_OUT_V[ 78] = 3.25674618;
    CURVE_IN_V[ 79] = 0.65175;  CURVE_OUT_V[ 79] = 3.2548181;
    CURVE_IN_V[ 80] = 0.66;  CURVE_OUT_V[ 80] = 3.25286259;
    CURVE_IN_V[ 81] = 0.66825;  CURVE_OUT_V[ 81] = 3.25087997;
    CURVE_IN_V[ 82] = 0.6765;  CURVE_OUT_V[ 82] = 3.24887052;
    CURVE_IN_V[ 83] = 0.68475;  CURVE_OUT_V[ 83] = 3.24683443;
    CURVE_IN_V[ 84] = 0.693;  CURVE_OUT_V[ 84] = 3.24477184;
    CURVE_IN_V[ 85] = 0.70125;  CURVE_OUT_V[ 85] = 3.24268281;
    CURVE_IN_V[ 86] = 0.7095;  CURVE_OUT_V[ 86] = 3.24056738;
    CURVE_IN_V[ 87] = 0.71775;  CURVE_OUT_V[ 87] = 3.23842552;
    CURVE_IN_V[ 88] = 0.726;  CURVE_OUT_V[ 88] = 3.23625717;
    CURVE_IN_V[ 89] = 0.73425;  CURVE_OUT_V[ 89] = 3.23406223;
    CURVE_IN_V[ 90] = 0.7425;  CURVE_OUT_V[ 90] = 3.23184056;
    CURVE_IN_V[ 91] = 0.75075;  CURVE_OUT_V[ 91] = 3.22959199;
    CURVE_IN_V[ 92] = 0.759;  CURVE_OUT_V[ 92] = 3.22731634;
    CURVE_IN_V[ 93] = 0.76725;  CURVE_OUT_V[ 93] = 3.22501337;
    CURVE_IN_V[ 94] = 0.7755;  CURVE_OUT_V[ 94] = 3.22268285;
    CURVE_IN_V[ 95] = 0.78375;  CURVE_OUT_V[ 95] = 3.22032451;
    CURVE_IN_V[ 96] = 0.792;  CURVE_OUT_V[ 96] = 3.21793806;
    CURVE_IN_V[ 97] = 0.80025;  CURVE_OUT_V[ 97] = 3.21552319;
    CURVE_IN_V[ 98] = 0.8085;  CURVE_OUT_V[ 98] = 3.21307958;
    CURVE_IN_V[ 99] = 0.81675;  CURVE_OUT_V[ 99] = 3.21060688;
    CURVE_IN_V[100] = 0.825;  CURVE_OUT_V[100] = 3.20810474;
    CURVE_IN_V[101] = 0.83325;  CURVE_OUT_V[101] = 3.20557278;
    CURVE_IN_V[102] = 0.8415;  CURVE_OUT_V[102] = 3.2030106;
    CURVE_IN_V[103] = 0.84975;  CURVE_OUT_V[103] = 3.20041779;
    CURVE_IN_V[104] = 0.858;  CURVE_OUT_V[104] = 3.19779393;
    CURVE_IN_V[105] = 0.86625;  CURVE_OUT_V[105] = 3.19513857;
    CURVE_IN_V[106] = 0.8745;  CURVE_OUT_V[106] = 3.19245125;
    CURVE_IN_V[107] = 0.88275;  CURVE_OUT_V[107] = 3.18973151;
    CURVE_IN_V[108] = 0.891;  CURVE_OUT_V[108] = 3.18697884;
    CURVE_IN_V[109] = 0.89925;  CURVE_OUT_V[109] = 3.18419273;
    CURVE_IN_V[110] = 0.9075;  CURVE_OUT_V[110] = 3.18137265;
    CURVE_IN_V[111] = 0.91575;  CURVE_OUT_V[111] = 3.17851806;
    CURVE_IN_V[112] = 0.924;  CURVE_OUT_V[112] = 3.17562838;
    CURVE_IN_V[113] = 0.93225;  CURVE_OUT_V[113] = 3.17270303;
    CURVE_IN_V[114] = 0.9405;  CURVE_OUT_V[114] = 3.1697414;
    CURVE_IN_V[115] = 0.94875;  CURVE_OUT_V[115] = 3.16674285;
    CURVE_IN_V[116] = 0.957;  CURVE_OUT_V[116] = 3.16370674;
    CURVE_IN_V[117] = 0.96525;  CURVE_OUT_V[117] = 3.16063238;
    CURVE_IN_V[118] = 0.9735;  CURVE_OUT_V[118] = 3.15751907;
    CURVE_IN_V[119] = 0.98175;  CURVE_OUT_V[119] = 3.15436608;
    CURVE_IN_V[120] = 0.99;  CURVE_OUT_V[120] = 3.15117266;
    CURVE_IN_V[121] = 0.99825;  CURVE_OUT_V[121] = 3.14793802;
    CURVE_IN_V[122] = 1.0065;  CURVE_OUT_V[122] = 3.14466135;
    CURVE_IN_V[123] = 1.01475;  CURVE_OUT_V[123] = 3.14134181;
    CURVE_IN_V[124] = 1.023;  CURVE_OUT_V[124] = 3.13797851;
    CURVE_IN_V[125] = 1.03125;  CURVE_OUT_V[125] = 3.13457055;
    CURVE_IN_V[126] = 1.0395;  CURVE_OUT_V[126] = 3.13111698;
    CURVE_IN_V[127] = 1.04775;  CURVE_OUT_V[127] = 3.12761681;
    CURVE_IN_V[128] = 1.056;  CURVE_OUT_V[128] = 3.12406903;
    CURVE_IN_V[129] = 1.06425;  CURVE_OUT_V[129] = 3.12047257;
    CURVE_IN_V[130] = 1.0725;  CURVE_OUT_V[130] = 3.11682633;
    CURVE_IN_V[131] = 1.08075;  CURVE_OUT_V[131] = 3.11312914;
    CURVE_IN_V[132] = 1.089;  CURVE_OUT_V[132] = 3.10937981;
    CURVE_IN_V[133] = 1.09725;  CURVE_OUT_V[133] = 3.1055771;
    CURVE_IN_V[134] = 1.1055;  CURVE_OUT_V[134] = 3.10171969;
    CURVE_IN_V[135] = 1.11375;  CURVE_OUT_V[135] = 3.09780624;
    CURVE_IN_V[136] = 1.122;  CURVE_OUT_V[136] = 3.09383531;
    CURVE_IN_V[137] = 1.13025;  CURVE_OUT_V[137] = 3.08980544;
    CURVE_IN_V[138] = 1.1385;  CURVE_OUT_V[138] = 3.08571507;
    CURVE_IN_V[139] = 1.14675;  CURVE_OUT_V[139] = 3.08156261;
    CURVE_IN_V[140] = 1.155;  CURVE_OUT_V[140] = 3.07734635;
    CURVE_IN_V[141] = 1.16325;  CURVE_OUT_V[141] = 3.07306453;
    CURVE_IN_V[142] = 1.1715;  CURVE_OUT_V[142] = 3.06871531;
    CURVE_IN_V[143] = 1.17975;  CURVE_OUT_V[143] = 3.06429676;
    CURVE_IN_V[144] = 1.188;  CURVE_OUT_V[144] = 3.05980685;
    CURVE_IN_V[145] = 1.19625;  CURVE_OUT_V[145] = 3.05524346;
    CURVE_IN_V[146] = 1.2045;  CURVE_OUT_V[146] = 3.05060435;
    CURVE_IN_V[147] = 1.21275;  CURVE_OUT_V[147] = 3.04588719;
    CURVE_IN_V[148] = 1.221;  CURVE_OUT_V[148] = 3.04108952;
    CURVE_IN_V[149] = 1.22925;  CURVE_OUT_V[149] = 3.03620876;
    CURVE_IN_V[150] = 1.2375;  CURVE_OUT_V[150] = 3.03124218;
    CURVE_IN_V[151] = 1.24575;  CURVE_OUT_V[151] = 3.02618692;
    CURVE_IN_V[152] = 1.254;  CURVE_OUT_V[152] = 3.02103995;
    CURVE_IN_V[153] = 1.26225;  CURVE_OUT_V[153] = 3.0157981;
    CURVE_IN_V[154] = 1.2705;  CURVE_OUT_V[154] = 3.01045799;
    CURVE_IN_V[155] = 1.27875;  CURVE_OUT_V[155] = 3.00501607;
    CURVE_IN_V[156] = 1.287;  CURVE_OUT_V[156] = 2.99946855;
    CURVE_IN_V[157] = 1.29525;  CURVE_OUT_V[157] = 2.99381146;
    CURVE_IN_V[158] = 1.3035;  CURVE_OUT_V[158] = 2.98804055;
    CURVE_IN_V[159] = 1.31175;  CURVE_OUT_V[159] = 2.98215133;
    CURVE_IN_V[160] = 1.32;  CURVE_OUT_V[160] = 2.97613901;
    CURVE_IN_V[161] = 1.32825;  CURVE_OUT_V[161] = 2.96999849;
    CURVE_IN_V[162] = 1.3365;  CURVE_OUT_V[162] = 2.96372434;
    CURVE_IN_V[163] = 1.34475;  CURVE_OUT_V[163] = 2.95731075;
    CURVE_IN_V[164] = 1.353;  CURVE_OUT_V[164] = 2.95075151;
    CURVE_IN_V[165] = 1.36125;  CURVE_OUT_V[165] = 2.94403996;
    CURVE_IN_V[166] = 1.3695;  CURVE_OUT_V[166] = 2.93716896;
    CURVE_IN_V[167] = 1.37775;  CURVE_OUT_V[167] = 2.93013083;
    CURVE_IN_V[168] = 1.386;  CURVE_OUT_V[168] = 2.92291728;
    CURVE_IN_V[169] = 1.39425;  CURVE_OUT_V[169] = 2.91551937;
    CURVE_IN_V[170] = 1.4025;  CURVE_OUT_V[170] = 2.90792743;
    CURVE_IN_V[171] = 1.41075;  CURVE_OUT_V[171] = 2.90013096;
    CURVE_IN_V[172] = 1.419;  CURVE_OUT_V[172] = 2.89211854;
    CURVE_IN_V[173] = 1.42725;  CURVE_OUT_V[173] = 2.88387772;
    CURVE_IN_V[174] = 1.4355;  CURVE_OUT_V[174] = 2.8753949;
    CURVE_IN_V[175] = 1.44375;  CURVE_OUT_V[175] = 2.86665512;
    CURVE_IN_V[176] = 1.452;  CURVE_OUT_V[176] = 2.85764197;
    CURVE_IN_V[177] = 1.46025;  CURVE_OUT_V[177] = 2.84833728;
    CURVE_IN_V[178] = 1.4685;  CURVE_OUT_V[178] = 2.83872092;
    CURVE_IN_V[179] = 1.47675;  CURVE_OUT_V[179] = 2.8287705;
    CURVE_IN_V[180] = 1.485;  CURVE_OUT_V[180] = 2.81846095;
    CURVE_IN_V[181] = 1.49325;  CURVE_OUT_V[181] = 2.8077641;
    CURVE_IN_V[182] = 1.5015;  CURVE_OUT_V[182] = 2.79664815;
    CURVE_IN_V[183] = 1.50975;  CURVE_OUT_V[183] = 2.78507693;
    CURVE_IN_V[184] = 1.518;  CURVE_OUT_V[184] = 2.7730091;
    CURVE_IN_V[185] = 1.52625;  CURVE_OUT_V[185] = 2.76039703;
    CURVE_IN_V[186] = 1.5345;  CURVE_OUT_V[186] = 2.74718544;
    CURVE_IN_V[187] = 1.54275;  CURVE_OUT_V[187] = 2.73330962;
    CURVE_IN_V[188] = 1.551;  CURVE_OUT_V[188] = 2.71869306;
    CURVE_IN_V[189] = 1.55925;  CURVE_OUT_V[189] = 2.7032444;
    CURVE_IN_V[190] = 1.5675;  CURVE_OUT_V[190] = 2.68685318;
    CURVE_IN_V[191] = 1.57575;  CURVE_OUT_V[191] = 2.66938415;
    CURVE_IN_V[192] = 1.584;  CURVE_OUT_V[192] = 2.6506693;
    CURVE_IN_V[193] = 1.59225;  CURVE_OUT_V[193] = 2.63049679;
    CURVE_IN_V[194] = 1.6005;  CURVE_OUT_V[194] = 2.60859542;
    CURVE_IN_V[195] = 1.60875;  CURVE_OUT_V[195] = 2.58461349;
    CURVE_IN_V[196] = 1.617;  CURVE_OUT_V[196] = 2.55809249;
    CURVE_IN_V[197] = 1.62525;  CURVE_OUT_V[197] = 2.5284429;
    CURVE_IN_V[198] = 1.6335;  CURVE_OUT_V[198] = 2.49495103;
    CURVE_IN_V[199] = 1.64175;  CURVE_OUT_V[199] = 2.45688609;
    CURVE_IN_V[200] = 1.65;  CURVE_OUT_V[200] = 2.41377246;
    CURVE_IN_V[201] = 1.65825;  CURVE_OUT_V[201] = 2.36567485;
    CURVE_IN_V[202] = 1.6665;  CURVE_OUT_V[202] = 2.3131355;
    CURVE_IN_V[203] = 1.67475;  CURVE_OUT_V[203] = 2.2568284;
    CURVE_IN_V[204] = 1.683;  CURVE_OUT_V[204] = 2.19734597;
    CURVE_IN_V[205] = 1.69125;  CURVE_OUT_V[205] = 2.13518238;
    CURVE_IN_V[206] = 1.6995;  CURVE_OUT_V[206] = 2.07077317;
    CURVE_IN_V[207] = 1.70775;  CURVE_OUT_V[207] = 2.00452514;
    CURVE_IN_V[208] = 1.716;  CURVE_OUT_V[208] = 1.93683089;
    CURVE_IN_V[209] = 1.72425;  CURVE_OUT_V[209] = 1.86807467;
    CURVE_IN_V[210] = 1.7325;  CURVE_OUT_V[210] = 1.79863442;
    CURVE_IN_V[211] = 1.74075;  CURVE_OUT_V[211] = 1.72888275;
    CURVE_IN_V[212] = 1.749;  CURVE_OUT_V[212] = 1.65918748;
    CURVE_IN_V[213] = 1.75725;  CURVE_OUT_V[213] = 1.58991216;
    CURVE_IN_V[214] = 1.7655;  CURVE_OUT_V[214] = 1.52141609;
    CURVE_IN_V[215] = 1.77375;  CURVE_OUT_V[215] = 1.45405347;
    CURVE_IN_V[216] = 1.782;  CURVE_OUT_V[216] = 1.3881713;
    CURVE_IN_V[217] = 1.79025;  CURVE_OUT_V[217] = 1.32410552;
    CURVE_IN_V[218] = 1.7985;  CURVE_OUT_V[218] = 1.26217527;
    CURVE_IN_V[219] = 1.80675;  CURVE_OUT_V[219] = 1.20267522;
    CURVE_IN_V[220] = 1.815;  CURVE_OUT_V[220] = 1.14586648;
    CURVE_IN_V[221] = 1.82325;  CURVE_OUT_V[221] = 1.09196698;
    CURVE_IN_V[222] = 1.8315;  CURVE_OUT_V[222] = 1.04114268;
    CURVE_IN_V[223] = 1.83975;  CURVE_OUT_V[223] = 0.993501364;
    CURVE_IN_V[224] = 1.848;  CURVE_OUT_V[224] = 0.949090458;
    CURVE_IN_V[225] = 1.85625;  CURVE_OUT_V[225] = 0.907899594;
    CURVE_IN_V[226] = 1.8645;  CURVE_OUT_V[226] = 0.869865446;
    CURVE_IN_V[227] = 1.87275;  CURVE_OUT_V[227] = 0.834872892;
    CURVE_IN_V[228] = 1.881;  CURVE_OUT_V[228] = 0.802748567;
    CURVE_IN_V[229] = 1.88925;  CURVE_OUT_V[229] = 0.773256736;
    CURVE_IN_V[230] = 1.8975;  CURVE_OUT_V[230] = 0.746115047;
    CURVE_IN_V[231] = 1.90575;  CURVE_OUT_V[231] = 0.721028608;
    CURVE_IN_V[232] = 1.914;  CURVE_OUT_V[232] = 0.697721772;
    CURVE_IN_V[233] = 1.92225;  CURVE_OUT_V[233] = 0.675954472;
    CURVE_IN_V[234] = 1.9305;  CURVE_OUT_V[234] = 0.655525067;
    CURVE_IN_V[235] = 1.93875;  CURVE_OUT_V[235] = 0.636266502;
    CURVE_IN_V[236] = 1.947;  CURVE_OUT_V[236] = 0.618040554;
    CURVE_IN_V[237] = 1.95525;  CURVE_OUT_V[237] = 0.600732304;
    CURVE_IN_V[238] = 1.9635;  CURVE_OUT_V[238] = 0.584245494;
    CURVE_IN_V[239] = 1.97175;  CURVE_OUT_V[239] = 0.56849882;
    CURVE_IN_V[240] = 1.98;  CURVE_OUT_V[240] = 0.553423033;
    CURVE_IN_V[241] = 1.98825;  CURVE_OUT_V[241] = 0.538958673;
    CURVE_IN_V[242] = 1.9965;  CURVE_OUT_V[242] = 0.525054302;
    CURVE_IN_V[243] = 2.00475;  CURVE_OUT_V[243] = 0.511665109;
    CURVE_IN_V[244] = 2.013;  CURVE_OUT_V[244] = 0.498751806;
    CURVE_IN_V[245] = 2.02125;  CURVE_OUT_V[245] = 0.48627974;
    CURVE_IN_V[246] = 2.0295;  CURVE_OUT_V[246] = 0.474218182;
    CURVE_IN_V[247] = 2.03775;  CURVE_OUT_V[247] = 0.462539746;
    CURVE_IN_V[248] = 2.046;  CURVE_OUT_V[248] = 0.451219909;
    CURVE_IN_V[249] = 2.05425;  CURVE_OUT_V[249] = 0.440236623;
    CURVE_IN_V[250] = 2.0625;  CURVE_OUT_V[250] = 0.429569984;
    CURVE_IN_V[251] = 2.07075;  CURVE_OUT_V[251] = 0.419201957;
    CURVE_IN_V[252] = 2.079;  CURVE_OUT_V[252] = 0.409116149;
    CURVE_IN_V[253] = 2.08725;  CURVE_OUT_V[253] = 0.399297608;
    CURVE_IN_V[254] = 2.0955;  CURVE_OUT_V[254] = 0.389732661;
    CURVE_IN_V[255] = 2.10375;  CURVE_OUT_V[255] = 0.380408765;
    CURVE_IN_V[256] = 2.112;  CURVE_OUT_V[256] = 0.371314391;
    CURVE_IN_V[257] = 2.12025;  CURVE_OUT_V[257] = 0.36243891;
    CURVE_IN_V[258] = 2.1285;  CURVE_OUT_V[258] = 0.353772505;
    CURVE_IN_V[259] = 2.13675;  CURVE_OUT_V[259] = 0.345306087;
    CURVE_IN_V[260] = 2.145;  CURVE_OUT_V[260] = 0.337031228;
    CURVE_IN_V[261] = 2.15325;  CURVE_OUT_V[261] = 0.328940097;
    CURVE_IN_V[262] = 2.1615;  CURVE_OUT_V[262] = 0.321025401;
    CURVE_IN_V[263] = 2.16975;  CURVE_OUT_V[263] = 0.313280344;
    CURVE_IN_V[264] = 2.178;  CURVE_OUT_V[264] = 0.305698578;
    CURVE_IN_V[265] = 2.18625;  CURVE_OUT_V[265] = 0.298274166;
    CURVE_IN_V[266] = 2.1945;  CURVE_OUT_V[266] = 0.291001548;
    CURVE_IN_V[267] = 2.20275;  CURVE_OUT_V[267] = 0.283875513;
    CURVE_IN_V[268] = 2.211;  CURVE_OUT_V[268] = 0.276891165;
    CURVE_IN_V[269] = 2.21925;  CURVE_OUT_V[269] = 0.270043905;
    CURVE_IN_V[270] = 2.2275;  CURVE_OUT_V[270] = 0.263329404;
    CURVE_IN_V[271] = 2.23575;  CURVE_OUT_V[271] = 0.256743584;
    CURVE_IN_V[272] = 2.244;  CURVE_OUT_V[272] = 0.250282603;
    CURVE_IN_V[273] = 2.25225;  CURVE_OUT_V[273] = 0.243942832;
    CURVE_IN_V[274] = 2.2605;  CURVE_OUT_V[274] = 0.237720847;
    CURVE_IN_V[275] = 2.26875;  CURVE_OUT_V[275] = 0.231613411;
    CURVE_IN_V[276] = 2.277;  CURVE_OUT_V[276] = 0.225617464;
    CURVE_IN_V[277] = 2.28525;  CURVE_OUT_V[277] = 0.219730113;
    CURVE_IN_V[278] = 2.2935;  CURVE_OUT_V[278] = 0.213948618;
    CURVE_IN_V[279] = 2.30175;  CURVE_OUT_V[279] = 0.208270392;
    CURVE_IN_V[280] = 2.31;  CURVE_OUT_V[280] = 0.202692988;
    CURVE_IN_V[281] = 2.31825;  CURVE_OUT_V[281] = 0.197214101;
    CURVE_IN_V[282] = 2.3265;  CURVE_OUT_V[282] = 0.191831563;
    CURVE_IN_V[283] = 2.33475;  CURVE_OUT_V[283] = 0.186543354;
    CURVE_IN_V[284] = 2.343;  CURVE_OUT_V[284] = 0.181347621;
    CURVE_IN_V[285] = 2.35125;  CURVE_OUT_V[285] = 0.176242709;
    CURVE_IN_V[286] = 2.3595;  CURVE_OUT_V[286] = 0.171227244;
    CURVE_IN_V[287] = 2.36775;  CURVE_OUT_V[287] = 0.166300249;
    CURVE_IN_V[288] = 2.376;  CURVE_OUT_V[288] = 0.161461297;
    CURVE_IN_V[289] = 2.38425;  CURVE_OUT_V[289] = 0.156710375;
    CURVE_IN_V[290] = 2.3925;  CURVE_OUT_V[290] = 0.152046969;
    CURVE_IN_V[291] = 2.40075;  CURVE_OUT_V[291] = 0.147468935;
    CURVE_IN_V[292] = 2.409;  CURVE_OUT_V[292] = 0.142973001;
    CURVE_IN_V[293] = 2.41725;  CURVE_OUT_V[293] = 0.138556094;
    CURVE_IN_V[294] = 2.4255;  CURVE_OUT_V[294] = 0.134215831;
    CURVE_IN_V[295] = 2.43375;  CURVE_OUT_V[295] = 0.129950381;
    CURVE_IN_V[296] = 2.442;  CURVE_OUT_V[296] = 0.125758268;
    CURVE_IN_V[297] = 2.45025;  CURVE_OUT_V[297] = 0.121638235;
    CURVE_IN_V[298] = 2.4585;  CURVE_OUT_V[298] = 0.117589176;
    CURVE_IN_V[299] = 2.46675;  CURVE_OUT_V[299] = 0.113610089;
    CURVE_IN_V[300] = 2.475;  CURVE_OUT_V[300] = 0.109700062;
    CURVE_IN_V[301] = 2.48325;  CURVE_OUT_V[301] = 0.105858257;
    CURVE_IN_V[302] = 2.4915;  CURVE_OUT_V[302] = 0.102083903;
    CURVE_IN_V[303] = 2.49975;  CURVE_OUT_V[303] = 0.0983762924;
    CURVE_IN_V[304] = 2.508;  CURVE_OUT_V[304] = 0.0947347816;
    CURVE_IN_V[305] = 2.51625;  CURVE_OUT_V[305] = 0.0911587873;
    CURVE_IN_V[306] = 2.5245;  CURVE_OUT_V[306] = 0.0876477887;
    CURVE_IN_V[307] = 2.53275;  CURVE_OUT_V[307] = 0.0842013282;
    CURVE_IN_V[308] = 2.541;  CURVE_OUT_V[308] = 0.0808190135;
    CURVE_IN_V[309] = 2.54925;  CURVE_OUT_V[309] = 0.0775005197;
    CURVE_IN_V[310] = 2.5575;  CURVE_OUT_V[310] = 0.0742455923;
    CURVE_IN_V[311] = 2.56575;  CURVE_OUT_V[311] = 0.0710540505;
    CURVE_IN_V[312] = 2.574;  CURVE_OUT_V[312] = 0.0679257909;
    CURVE_IN_V[313] = 2.58225;  CURVE_OUT_V[313] = 0.0648607914;
    CURVE_IN_V[314] = 2.5905;  CURVE_OUT_V[314] = 0.0618591158;
    CURVE_IN_V[315] = 2.59875;  CURVE_OUT_V[315] = 0.058920918;
    CURVE_IN_V[316] = 2.607;  CURVE_OUT_V[316] = 0.0560464468;
    CURVE_IN_V[317] = 2.61525;  CURVE_OUT_V[317] = 0.0532360506;
    CURVE_IN_V[318] = 2.6235;  CURVE_OUT_V[318] = 0.0504901812;
    CURVE_IN_V[319] = 2.63175;  CURVE_OUT_V[319] = 0.0478093986;
    CURVE_IN_V[320] = 2.64;  CURVE_OUT_V[320] = 0.0451943735;
    CURVE_IN_V[321] = 2.64825;  CURVE_OUT_V[321] = 0.04264589;
    CURVE_IN_V[322] = 2.6565;  CURVE_OUT_V[322] = 0.0401648468;
    CURVE_IN_V[323] = 2.66475;  CURVE_OUT_V[323] = 0.0377522564;
    CURVE_IN_V[324] = 2.673;  CURVE_OUT_V[324] = 0.035409242;
    CURVE_IN_V[325] = 2.68125;  CURVE_OUT_V[325] = 0.0331370325;
    CURVE_IN_V[326] = 2.6895;  CURVE_OUT_V[326] = 0.0309369538;
    CURVE_IN_V[327] = 2.69775;  CURVE_OUT_V[327] = 0.0288104161;
    CURVE_IN_V[328] = 2.706;  CURVE_OUT_V[328] = 0.0267588973;
    CURVE_IN_V[329] = 2.71425;  CURVE_OUT_V[329] = 0.0247839219;
    CURVE_IN_V[330] = 2.7225;  CURVE_OUT_V[330] = 0.0228870334;
    CURVE_IN_V[331] = 2.73075;  CURVE_OUT_V[331] = 0.0210697625;
    CURVE_IN_V[332] = 2.739;  CURVE_OUT_V[332] = 0.0193335886;
    CURVE_IN_V[333] = 2.74725;  CURVE_OUT_V[333] = 0.0176798961;
    CURVE_IN_V[334] = 2.7555;  CURVE_OUT_V[334] = 0.0161099251;
    CURVE_IN_V[335] = 2.76375;  CURVE_OUT_V[335] = 0.0146247187;
    CURVE_IN_V[336] = 2.772;  CURVE_OUT_V[336] = 0.013225066;
    CURVE_IN_V[337] = 2.78025;  CURVE_OUT_V[337] = 0.0119114451;
    CURVE_IN_V[338] = 2.7885;  CURVE_OUT_V[338] = 0.0106839662;
    CURVE_IN_V[339] = 2.79675;  CURVE_OUT_V[339] = 0.009542319;
    CURVE_IN_V[340] = 2.805;  CURVE_OUT_V[340] = 0.00848572695;
    CURVE_IN_V[341] = 2.81325;  CURVE_OUT_V[341] = 0.00751291087;
    CURVE_IN_V[342] = 2.8215;  CURVE_OUT_V[342] = 0.00662206617;
    CURVE_IN_V[343] = 2.82975;  CURVE_OUT_V[343] = 0.00581085558;
    CURVE_IN_V[344] = 2.838;  CURVE_OUT_V[344] = 0.00507641969;
    CURVE_IN_V[345] = 2.84625;  CURVE_OUT_V[345] = 0.00441540648;
    CURVE_IN_V[346] = 2.8545;  CURVE_OUT_V[346] = 0.0038240195;
    CURVE_IN_V[347] = 2.86275;  CURVE_OUT_V[347] = 0.00329808362;
    CURVE_IN_V[348] = 2.871;  CURVE_OUT_V[348] = 0.00283312519;
    CURVE_IN_V[349] = 2.87925;  CURVE_OUT_V[349] = 0.00242446296;
    CURVE_IN_V[350] = 2.8875;  CURVE_OUT_V[350] = 0.00206730478;
    CURVE_IN_V[351] = 2.89575;  CURVE_OUT_V[351] = 0.00175684469;
    CURVE_IN_V[352] = 2.904;  CURVE_OUT_V[352] = 0.00148835529;
    CURVE_IN_V[353] = 2.91225;  CURVE_OUT_V[353] = 0.00125727053;
    CURVE_IN_V[354] = 2.9205;  CURVE_OUT_V[354] = 0.00105925521;
    CURVE_IN_V[355] = 2.92875;  CURVE_OUT_V[355] = 0.00089025878;
    CURVE_IN_V[356] = 2.937;  CURVE_OUT_V[356] = 0.000746552535;
    CURVE_IN_V[357] = 2.94525;  CURVE_OUT_V[357] = 0.000624750412;
    CURVE_IN_V[358] = 2.9535;  CURVE_OUT_V[358] = 0.000521815111;
    CURVE_IN_V[359] = 2.96175;  CURVE_OUT_V[359] = 0.000435051806;
    CURVE_IN_V[360] = 2.97;  CURVE_OUT_V[360] = 0.000362092286;
    CURVE_IN_V[361] = 2.97825;  CURVE_OUT_V[361] = 0.000300872381;
    CURVE_IN_V[362] = 2.9865;  CURVE_OUT_V[362] = 0.000249605339;
    CURVE_IN_V[363] = 2.99475;  CURVE_OUT_V[363] = 0.000206753402;
    CURVE_IN_V[364] = 3.003;  CURVE_OUT_V[364] = 0.000170999326;
    CURVE_IN_V[365] = 3.01125;  CURVE_OUT_V[365] = 0.000141219095;
    CURVE_IN_V[366] = 3.0195;  CURVE_OUT_V[366] = 0.000116456602;
    CURVE_IN_V[367] = 3.02775;  CURVE_OUT_V[367] = 9.59007222e-05;
    CURVE_IN_V[368] = 3.036;  CURVE_OUT_V[368] = 7.88649075e-05;
    CURVE_IN_V[369] = 3.04425;  CURVE_OUT_V[369] = 6.47692652e-05;
    CURVE_IN_V[370] = 3.0525;  CURVE_OUT_V[370] = 5.31249538e-05;
    CURVE_IN_V[371] = 3.06075;  CURVE_OUT_V[371] = 4.35206836e-05;
    CURVE_IN_V[372] = 3.069;  CURVE_OUT_V[372] = 3.56110854e-05;
    CURVE_IN_V[373] = 3.07725;  CURVE_OUT_V[373] = 2.91067178e-05;
    CURVE_IN_V[374] = 3.0855;  CURVE_OUT_V[374] = 2.37654979e-05;
    CURVE_IN_V[375] = 3.09375;  CURVE_OUT_V[375] = 1.93853655e-05;
    CURVE_IN_V[376] = 3.102;  CURVE_OUT_V[376] = 1.57980126e-05;
    CURVE_IN_V[377] = 3.11025;  CURVE_OUT_V[377] = 1.28635326e-05;
    CURVE_IN_V[378] = 3.1185;  CURVE_OUT_V[378] = 1.04658627e-05;
    CURVE_IN_V[379] = 3.12675;  CURVE_OUT_V[379] = 8.50891092e-06;
    CURVE_IN_V[380] = 3.135;  CURVE_OUT_V[380] = 6.91327237e-06;
    CURVE_IN_V[381] = 3.14325;  CURVE_OUT_V[381] = 5.61345218e-06;
    CURVE_IN_V[382] = 3.1515;  CURVE_OUT_V[382] = 4.5555239e-06;
    CURVE_IN_V[383] = 3.15975;  CURVE_OUT_V[383] = 3.69516016e-06;
    CURVE_IN_V[384] = 3.168;  CURVE_OUT_V[384] = 2.99598116e-06;
    CURVE_IN_V[385] = 3.17625;  CURVE_OUT_V[385] = 2.42817368e-06;
    CURVE_IN_V[386] = 3.1845;  CURVE_OUT_V[386] = 1.96733928e-06;
    CURVE_IN_V[387] = 3.19275;  CURVE_OUT_V[387] = 1.59353631e-06;
    CURVE_IN_V[388] = 3.201;  CURVE_OUT_V[388] = 1.29048497e-06;
    CURVE_IN_V[389] = 3.20925;  CURVE_OUT_V[389] = 1.04490933e-06;
    CURVE_IN_V[390] = 3.2175;  CURVE_OUT_V[390] = 8.45993897e-07;
    CURVE_IN_V[391] = 3.22575;  CURVE_OUT_V[391] = 6.84935672e-07;
    CURVE_IN_V[392] = 3.234;  CURVE_OUT_V[392] = 5.54575682e-07;
    CURVE_IN_V[393] = 3.24225;  CURVE_OUT_V[393] = 4.49096394e-07;
    CURVE_IN_V[394] = 3.2505;  CURVE_OUT_V[394] = 3.63773655e-07;
    CURVE_IN_V[395] = 3.25875;  CURVE_OUT_V[395] = 2.94773626e-07;
    CURVE_IN_V[396] = 3.267;  CURVE_OUT_V[396] = 2.38986788e-07;
    CURVE_IN_V[397] = 3.27525;  CURVE_OUT_V[397] = 1.93892412e-07;
    CURVE_IN_V[398] = 3.2835;  CURVE_OUT_V[398] = 1.5744804e-07;
    CURVE_IN_V[399] = 3.29175;  CURVE_OUT_V[399] = 1.27999451e-07;
    CURVE_IN_V[400] = 3.3;  CURVE_OUT_V[400] = 1.04207381e-07;
    curve_loaded = 1'b1;
  endfunction


  // Pin capacitance of in_v, published on in_c with a pin count of 1 (see NOTE 16).
  localparam real C_PIN_IN = 7.878882051e-15;  // F, measured (see NOTE 16)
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
//         39.66 fF, is the load on net outm2 at instance ro_vco/xinv11 of the
//         parent netlist: device capacitance 39.66 fF (xinv2 gaincell.out-,
//         xinv3 gaincell.in+, xinv12 inv2.in). It was measured in ngspice
//         with those cards alone on the node, the node driven rail to rail
//         and back by a ramp of 164.4 ps 10%-90%, as (charge in on the rise -
//         charge in on the fall) / (2 x swing), which cancels static
//         conduction. xinv2 (gaincell.out-) also drives this net; the
//         measurement holds its gates at the rail that turns its channels
//         off, so its capacitance is included and its drive is not modelled.
//         Override per instance, e.g. #(.C_LOAD_F(7.932e-14)) for twice the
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
//         slew that differs from C_LOAD_F's by more than LOAD_ALLOW_S, 12.5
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
//         (943.5 ps, the longest edge in the table). The DC transfer is
//         therefore the measured one, while an input ramping toward the
//         threshold keeps postponing the update and the output does not move
//         ahead of its delay.
//
// NOTE 9. Load axis. Measured at 0 fF, 19.83 fF, 39.66 fF, 79.32 fF, 158.6
//         fF, that is 0, 0.5, 1, 2, 4 times the default: zero is the unloaded
//         deck, and 0.5x to 4x spans a factor of 8 around the default for an
//         instance whose fan-out differs from the one measured. Between
//         points delay and time constant are interpolated linearly in load:
//         predicting each interior point from its neighbours, the worst error
//         is 12.5 ps linear in load and 49.9 ps linear in log(load). Outside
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
// NOTE 16. Pin capacitance of in: 7.879 fF. Measured in ngspice on the block
//          alone at instance ro_vco/xinv11 of the parent netlist, its
//          supplies at their DC levels, the pin driven 1.042e-07 V to 3.3 V
//          and back by a ramp of 164.4 ps 10%-90%, as (charge in on the rise
//          - charge in on the fall) / (2 x swing), which cancels static
//          conduction (residual 0.6% of the capacitive charge). The block's
//          own output is at the load the parent puts on it (ro_vco/outm2
//          39.66 fF): the Miller charge through the gate-drain capacitance
//          depends on how far the output moves during the input ramp.
//
// NOTE 17. Superposition. On net outm2 at ro_vco/xinv11 the published pin
//          capacitances (xinv12 inv2.in 23.98 fF; 23.98 fF, each measured on
//          its own block at its own centred slew) plus the fixed part no
//          model publishes (16.05 fF: ro_vco/xinv2 (driver gaincell.out-),
//          ro_vco/xinv3 (input pin gaincell.in+); measured as C_EFF with only
//          those cards attached) come to 40.03 fF, against 39.66 fF for the
//          whole node: +0.95%. The bound is 5%: the two measurements repeat
//          to 0.1% between step sizes, and C_EFF moves about 1.2% for a 25%
//          change of slew, so 5% admits a receiver centred within about 2x of
//          this driver's slew.
