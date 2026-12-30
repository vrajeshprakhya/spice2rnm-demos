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
  input  s2r_nets_pkg::s2r_v in_v,   // V, the voltage on in, read
  output wreal               out_v,   // V, the voltage on out, driven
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

  // DC transfer curve
  localparam int  N_CURVE = 82;  // breakpoints, chosen from a 401-point sweep

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.64;  // V, 10%-90% of the characterized input range, 0.0..3.3 V

  // Edge timing by input slew (see NOTE 6)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real T_JOIN_S        = 8.222033191e-10;  // s, longest input-event gap read as one ramp (see NOTE 7)
  localparam real T_QUIET_S       = 9.43544279e-10;   // s, settle delay for a change that does not cross (see NOTE 8)

  // Time and math constants, defined once in s2r_nets_pkg
  import s2r_nets_pkg::LN2;
  import s2r_nets_pkg::FS_PER_S;

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Load axis (see NOTE 9)
  localparam int  N_LOAD    = 5;  // table entries

  // Load net (see NOTE 4)
  localparam real C_LOAD_DEFAULT_F = 3.966e-14;        // F, C_LOAD_F's default, the measured context load
  localparam real LOAD_ALLOW_S     = 1.246545688e-11;  // s, the load axis's worst interpolation error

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
  real CURVE_IN_V  [0:N_CURVE-1];       // V, breakpoint inputs, ascending (see NOTE 12)
  real CURVE_OUT_V [0:N_CURVE-1];       // V, output at each breakpoint
  bit  curve_loaded = 1'b0;             // set once load_curve() has filled the table

  // edge_event's working values, at module scope: xezim takes a slow path for block locals.
  real    t_now_s, slope, t_cross_s, slew_s, t_pd_s, tau_s;
  bit     above, rising;
  real    t_now_fs, t_seg_s, t_nxt_s, t_cur_s, v_from, v_to, v_k, v_nxt, v_now, dv_k, dt_s;
  longint d_fs;
  int     j;
  bit     in_new, busy, wrote, again, booked, plan_now;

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
          rising = (!above);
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
  // Characterized input range, V; no margin: exact: the characterization ramps stay inside it.
  localparam real DOMAIN_LO  = 0.0;
  localparam real DOMAIN_HI  = 3.3;
  bit domain_reported = 1'b0;

  always @(in_v) begin : domain_check
    if (!domain_reported && ((in_v >= DOMAIN_LO && in_v <= DOMAIN_HI) !== 1'b1)) begin
      a_input_domain: assert (in_v >= DOMAIN_LO && in_v <= DOMAIN_HI)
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

  // DC transfer curve breakpoints: one (input, output) pair per row, volts (see NOTE 12).
  function automatic void load_curve();
    CURVE_IN_V[ 0] = 0.0;  CURVE_OUT_V[ 0] = 3.29999946;
    CURVE_IN_V[ 1] = 0.33;  CURVE_OUT_V[ 1] = 3.29885369;
    CURVE_IN_V[ 2] = 0.4125;  CURVE_OUT_V[ 2] = 3.29505111;
    CURVE_IN_V[ 3] = 0.48675;  CURVE_OUT_V[ 3] = 3.28693705;
    CURVE_IN_V[ 4] = 0.5775;  CURVE_OUT_V[ 4] = 3.27111098;
    CURVE_IN_V[ 5] = 0.68475;  CURVE_OUT_V[ 5] = 3.24683443;
    CURVE_IN_V[ 6] = 0.80025;  CURVE_OUT_V[ 6] = 3.21552319;
    CURVE_IN_V[ 7] = 0.9075;  CURVE_OUT_V[ 7] = 3.18137265;
    CURVE_IN_V[ 8] = 1.0065;  CURVE_OUT_V[ 8] = 3.14466135;
    CURVE_IN_V[ 9] = 1.089;  CURVE_OUT_V[ 9] = 3.10937981;
    CURVE_IN_V[10] = 1.16325;  CURVE_OUT_V[10] = 3.07306453;
    CURVE_IN_V[11] = 1.22925;  CURVE_OUT_V[11] = 3.03620876;
    CURVE_IN_V[12] = 1.287;  CURVE_OUT_V[12] = 2.99946855;
    CURVE_IN_V[13] = 1.3365;  CURVE_OUT_V[13] = 2.96372434;
    CURVE_IN_V[14] = 1.37775;  CURVE_OUT_V[14] = 2.93013083;
    CURVE_IN_V[15] = 1.419;  CURVE_OUT_V[15] = 2.89211854;
    CURVE_IN_V[16] = 1.452;  CURVE_OUT_V[16] = 2.85764197;
    CURVE_IN_V[17] = 1.485;  CURVE_OUT_V[17] = 2.81846095;
    CURVE_IN_V[18] = 1.50975;  CURVE_OUT_V[18] = 2.78507693;
    CURVE_IN_V[19] = 1.5345;  CURVE_OUT_V[19] = 2.74718544;
    CURVE_IN_V[20] = 1.551;  CURVE_OUT_V[20] = 2.71869306;
    CURVE_IN_V[21] = 1.5675;  CURVE_OUT_V[21] = 2.68685318;
    CURVE_IN_V[22] = 1.584;  CURVE_OUT_V[22] = 2.6506693;
    CURVE_IN_V[23] = 1.59225;  CURVE_OUT_V[23] = 2.63049679;
    CURVE_IN_V[24] = 1.6005;  CURVE_OUT_V[24] = 2.60859542;
    CURVE_IN_V[25] = 1.60875;  CURVE_OUT_V[25] = 2.58461349;
    CURVE_IN_V[26] = 1.617;  CURVE_OUT_V[26] = 2.55809249;
    CURVE_IN_V[27] = 1.62525;  CURVE_OUT_V[27] = 2.5284429;
    CURVE_IN_V[28] = 1.6335;  CURVE_OUT_V[28] = 2.49495103;
    CURVE_IN_V[29] = 1.64175;  CURVE_OUT_V[29] = 2.45688609;
    CURVE_IN_V[30] = 1.65;  CURVE_OUT_V[30] = 2.41377246;
    CURVE_IN_V[31] = 1.65825;  CURVE_OUT_V[31] = 2.36567485;
    CURVE_IN_V[32] = 1.6665;  CURVE_OUT_V[32] = 2.3131355;
    CURVE_IN_V[33] = 1.67475;  CURVE_OUT_V[33] = 2.2568284;
    CURVE_IN_V[34] = 1.683;  CURVE_OUT_V[34] = 2.19734597;
    CURVE_IN_V[35] = 1.69125;  CURVE_OUT_V[35] = 2.13518238;
    CURVE_IN_V[36] = 1.6995;  CURVE_OUT_V[36] = 2.07077317;
    CURVE_IN_V[37] = 1.70775;  CURVE_OUT_V[37] = 2.00452514;
    CURVE_IN_V[38] = 1.72425;  CURVE_OUT_V[38] = 1.86807467;
    CURVE_IN_V[39] = 1.749;  CURVE_OUT_V[39] = 1.65918748;
    CURVE_IN_V[40] = 1.7655;  CURVE_OUT_V[40] = 1.52141609;
    CURVE_IN_V[41] = 1.77375;  CURVE_OUT_V[41] = 1.45405347;
    CURVE_IN_V[42] = 1.782;  CURVE_OUT_V[42] = 1.3881713;
    CURVE_IN_V[43] = 1.79025;  CURVE_OUT_V[43] = 1.32410552;
    CURVE_IN_V[44] = 1.7985;  CURVE_OUT_V[44] = 1.26217527;
    CURVE_IN_V[45] = 1.80675;  CURVE_OUT_V[45] = 1.20267522;
    CURVE_IN_V[46] = 1.815;  CURVE_OUT_V[46] = 1.14586648;
    CURVE_IN_V[47] = 1.82325;  CURVE_OUT_V[47] = 1.09196698;
    CURVE_IN_V[48] = 1.8315;  CURVE_OUT_V[48] = 1.04114268;
    CURVE_IN_V[49] = 1.83975;  CURVE_OUT_V[49] = 0.993501364;
    CURVE_IN_V[50] = 1.848;  CURVE_OUT_V[50] = 0.949090458;
    CURVE_IN_V[51] = 1.85625;  CURVE_OUT_V[51] = 0.907899594;
    CURVE_IN_V[52] = 1.8645;  CURVE_OUT_V[52] = 0.869865446;
    CURVE_IN_V[53] = 1.87275;  CURVE_OUT_V[53] = 0.834872892;
    CURVE_IN_V[54] = 1.881;  CURVE_OUT_V[54] = 0.802748567;
    CURVE_IN_V[55] = 1.88925;  CURVE_OUT_V[55] = 0.773256736;
    CURVE_IN_V[56] = 1.8975;  CURVE_OUT_V[56] = 0.746115047;
    CURVE_IN_V[57] = 1.90575;  CURVE_OUT_V[57] = 0.721028608;
    CURVE_IN_V[58] = 1.914;  CURVE_OUT_V[58] = 0.697721772;
    CURVE_IN_V[59] = 1.9305;  CURVE_OUT_V[59] = 0.655525067;
    CURVE_IN_V[60] = 1.947;  CURVE_OUT_V[60] = 0.618040554;
    CURVE_IN_V[61] = 1.9635;  CURVE_OUT_V[61] = 0.584245494;
    CURVE_IN_V[62] = 1.98825;  CURVE_OUT_V[62] = 0.538958673;
    CURVE_IN_V[63] = 2.013;  CURVE_OUT_V[63] = 0.498751806;
    CURVE_IN_V[64] = 2.03775;  CURVE_OUT_V[64] = 0.462539746;
    CURVE_IN_V[65] = 2.07075;  CURVE_OUT_V[65] = 0.419201957;
    CURVE_IN_V[66] = 2.10375;  CURVE_OUT_V[66] = 0.380408765;
    CURVE_IN_V[67] = 2.145;  CURVE_OUT_V[67] = 0.337031228;
    CURVE_IN_V[68] = 2.18625;  CURVE_OUT_V[68] = 0.298274166;
    CURVE_IN_V[69] = 2.23575;  CURVE_OUT_V[69] = 0.256743584;
    CURVE_IN_V[70] = 2.2935;  CURVE_OUT_V[70] = 0.213948618;
    CURVE_IN_V[71] = 2.35125;  CURVE_OUT_V[71] = 0.176242709;
    CURVE_IN_V[72] = 2.41725;  CURVE_OUT_V[72] = 0.138556094;
    CURVE_IN_V[73] = 2.48325;  CURVE_OUT_V[73] = 0.105858257;
    CURVE_IN_V[74] = 2.5575;  CURVE_OUT_V[74] = 0.0742455923;
    CURVE_IN_V[75] = 2.63175;  CURVE_OUT_V[75] = 0.0478093986;
    CURVE_IN_V[76] = 2.69775;  CURVE_OUT_V[76] = 0.0288104161;
    CURVE_IN_V[77] = 2.76375;  CURVE_OUT_V[77] = 0.0146247187;
    CURVE_IN_V[78] = 2.82975;  CURVE_OUT_V[78] = 0.00581085558;
    CURVE_IN_V[79] = 2.904;  CURVE_OUT_V[79] = 0.00148835529;
    CURVE_IN_V[80] = 3.1185;  CURVE_OUT_V[80] = 1.04658627e-05;
    CURVE_IN_V[81] = 3.3;  CURVE_OUT_V[81] = 1.04207381e-07;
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
// NOTE 4. Load net. Under --nets ee (the default) and --nets udn the output
//         has a companion input, a load-capacitance net (s2r_nets_pkg::s2r_c)
//         that sums what each model on the output net publishes: every
//         receiver its own measured input-pin capacitance with a pin count of
//         1, and the parent composition the part no model publishes (explicit
//         capacitors, wire, the channel-off capacitance of other drivers)
//         with a count of 0 and a fixed-part count of 1, even when that part
//         is 0 F. When a pin or a composition publishes, the sum is the load
//         and C_LOAD_F is not used; the model reports this once. With the
//         companion unconnected nothing publishes and the load is C_LOAD_F,
//         as without the net. The rows are picked again whenever the sum
//         changes; there is no polling. When C_LOAD_F was overridden and the
//         published sum gives a delay at the middle slew that differs from
//         C_LOAD_F's by more than LOAD_ALLOW_S, 12.5 ps (the load axis's own
//         worst interpolation error), a warning names both values once. The
//         clamp to the table's load range applies to the sum.
//
// NOTE 5. Threshold and rails. V_HIGH and V_LOW are the static curve's values
//         at the two ends of the characterized input range. V_THRESHOLD is
//         the input where the curve crosses V_MID = (V_HIGH + V_LOW)/2, so
//         the input threshold and the output midpoint describe the same point
//         of the same measurement. The stage is inverting, measured from the
//         static curve, so the model holds only that direction's logic: a
//         rising input gives a falling output.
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
// NOTE 12. DC transfer curve. A piecewise-linear curve on N_CURVE = 82
//          breakpoints, chosen at generation time from an ngspice DC sweep of
//          401 points: dense where the curve bends, sparse on the rails.
//          Linear interpolation between breakpoints stays within 0.0006942 V
//          of every sweep point, the bound the model card states for the DC
//          table (table_interp: 1.1 x the interpolation error of a uniform
//          401-point table). The actual worst error is 0.0006897 V, at 0.957
//          V input. The end points, the sweep point nearest V_THRESHOLD and
//          the one whose output is nearest V_MID are always breakpoints.
//          static_curve() finds the interval by binary search and clamps the
//          input to the sweep range. The table is loaded by static_curve() on
//          first use, so no time-zero ordering between processes is assumed.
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
