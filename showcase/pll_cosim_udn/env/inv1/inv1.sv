`timescale 1fs/1fs
// inv1: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 338.1 ps rising, 222.9 ps falling), 0.5x..2x.
// Load: C_LOAD_F, default 40.65 fF measured in the parent netlist (see NOTE 2).
// Supply, ground and body pins are declared but not read (see NOTE 3).
// Time: purely event-driven (10 PWL segments, max deviation 0.477% <= 0.5% of swing, exact T_PD at 50%) (see NOTE 1).

module inv1 #(
  parameter real C_LOAD_F = 4.065e-14  // F, output load (see NOTE 1)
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
  localparam real V_THRESHOLD = 1.750093265;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999946;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 4.51909212e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999732;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.837553936;  // V, 10%-90% of the characterized input range, 0.0..3.54694242 V

  // Edge timing by input slew (see NOTE 6)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;            // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;   // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 8.452251232e-10;  // s, longest input-event gap read as one ramp (see NOTE 7)
  localparam real T_QUIET_S       = 9.352253041e-10;  // s, settle delay for a change that does not cross (see NOTE 8)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Load axis (see NOTE 9)
  localparam int  N_LOAD    = 5;  // table entries

  // Load net (see NOTE 4)
  localparam real C_LOAD_DEFAULT_F = 4.065e-14;      // F, C_LOAD_F's default, the measured context load
  localparam real LOAD_ALLOW_S     = 1.2298582e-11;  // s, the load axis's worst interpolation error
  localparam bit  LOAD_LOG_INTERP  = 1'b0;           // the load axis is interpolated in log(load)

  // Slew x load tables, set by their initializers and never written (see NOTE 10)
  real SLEW_S [0:N_SLEW-1] = '{1.11435958e-10, 1.748979057e-10, 2.7450096e-10, 4.308272115e-10, 6.761800986e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 2.033e-14, 4.065e-14, 8.13e-14, 1.626e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.392434652e-11, 3.933256923e-11, 4.546657544e-11, 5.230668686e-11, 5.976560945e-11},
    '{6.637380954e-11, 7.85326713e-11, 9.323818253e-11, 1.102983926e-10, 1.298043237e-10},
    '{9.092210686e-11, 1.063005406e-10, 1.264871772e-10, 1.509771398e-10, 1.794519117e-10},
    '{1.404176516e-10, 1.550748314e-10, 1.791761588e-10, 2.138632372e-10, 2.56265089e-10},
    '{2.401003417e-10, 2.540314566e-10, 2.768435183e-10, 3.142400884e-10, 3.729956976e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.122519775e-11, 4.570553243e-11, 5.144672658e-11, 5.820606224e-11, 6.578765981e-11},
    '{8.934506543e-11, 9.879288458e-11, 1.099725904e-10, 1.248423308e-10, 1.435264029e-10},
    '{1.336196699e-10, 1.427967856e-10, 1.583605965e-10, 1.773884423e-10, 2.022784005e-10},
    '{2.229114534e-10, 2.308852198e-10, 2.452815112e-10, 2.706263824e-10, 3.039917048e-10},
    '{4.019649175e-10, 4.089921357e-10, 4.214392362e-10, 4.435478755e-10, 4.823902311e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.457963214e-11, 3.294332496e-11, 4.487844996e-11, 6.187800085e-11, 8.626422389e-11},
    '{4.410878516e-11, 5.354018656e-11, 6.86976869e-11, 9.111598104e-11, 1.230336993e-10},
    '{6.696201701e-11, 7.334932532e-11, 8.749197994e-11, 1.116365788e-10, 1.475152148e-10},
    '{1.181001798e-10, 1.202271468e-10, 1.2880265e-10, 1.49134515e-10, 1.871797166e-10},
    '{2.244162083e-10, 2.244165766e-10, 2.258489143e-10, 2.361547224e-10, 2.639766409e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.916894192e-11, 3.555447981e-11, 4.607577467e-11, 6.180437439e-11, 8.469025103e-11},
    '{6.909185936e-11, 7.55561989e-11, 8.781650225e-11, 1.05100966e-10, 1.32927718e-10},
    '{1.128803066e-10, 1.168298849e-10, 1.263606647e-10, 1.450908602e-10, 1.730719936e-10},
    '{2.054370675e-10, 2.055298711e-10, 2.103219128e-10, 2.236451828e-10, 2.511093559e-10},
    '{3.910997513e-10, 3.91099878e-10, 3.911002469e-10, 3.952747426e-10, 4.127788902e-10}};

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
  localparam real DOMAIN_HI  = 3.54694242;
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
    CURVE_IN_V[  1] = 0.00886735605;  CURVE_OUT_V[  1] = 3.29999933;
    CURVE_IN_V[  2] = 0.0177347121;  CURVE_OUT_V[  2] = 3.299999161;
    CURVE_IN_V[  3] = 0.02660206815;  CURVE_OUT_V[  3] = 3.299998952;
    CURVE_IN_V[  4] = 0.0354694242;  CURVE_OUT_V[  4] = 3.299998693;
    CURVE_IN_V[  5] = 0.04433678025;  CURVE_OUT_V[  5] = 3.299998374;
    CURVE_IN_V[  6] = 0.0532041363;  CURVE_OUT_V[  6] = 3.299997976;
    CURVE_IN_V[  7] = 0.06207149235;  CURVE_OUT_V[  7] = 3.299997489;
    CURVE_IN_V[  8] = 0.0709388484;  CURVE_OUT_V[  8] = 3.299996872;
    CURVE_IN_V[  9] = 0.07980620445;  CURVE_OUT_V[  9] = 3.299996107;
    CURVE_IN_V[ 10] = 0.0886735605;  CURVE_OUT_V[ 10] = 3.299995164;
    CURVE_IN_V[ 11] = 0.09754091655;  CURVE_OUT_V[ 11] = 3.299993983;
    CURVE_IN_V[ 12] = 0.1064082726;  CURVE_OUT_V[ 12] = 3.299992534;
    CURVE_IN_V[ 13] = 0.1152756287;  CURVE_OUT_V[ 13] = 3.299990739;
    CURVE_IN_V[ 14] = 0.1241429847;  CURVE_OUT_V[ 14] = 3.299988518;
    CURVE_IN_V[ 15] = 0.1330103408;  CURVE_OUT_V[ 15] = 3.299985774;
    CURVE_IN_V[ 16] = 0.1418776968;  CURVE_OUT_V[ 16] = 3.299982387;
    CURVE_IN_V[ 17] = 0.1507450529;  CURVE_OUT_V[ 17] = 3.299978229;
    CURVE_IN_V[ 18] = 0.1596124089;  CURVE_OUT_V[ 18] = 3.299973103;
    CURVE_IN_V[ 19] = 0.1684797649;  CURVE_OUT_V[ 19] = 3.299966822;
    CURVE_IN_V[ 20] = 0.177347121;  CURVE_OUT_V[ 20] = 3.29995911;
    CURVE_IN_V[ 21] = 0.1862144771;  CURVE_OUT_V[ 21] = 3.299949681;
    CURVE_IN_V[ 22] = 0.1950818331;  CURVE_OUT_V[ 22] = 3.299938152;
    CURVE_IN_V[ 23] = 0.2039491892;  CURVE_OUT_V[ 23] = 3.299924098;
    CURVE_IN_V[ 24] = 0.2128165452;  CURVE_OUT_V[ 24] = 3.29990699;
    CURVE_IN_V[ 25] = 0.2216839013;  CURVE_OUT_V[ 25] = 3.299886197;
    CURVE_IN_V[ 26] = 0.2305512573;  CURVE_OUT_V[ 26] = 3.299860991;
    CURVE_IN_V[ 27] = 0.2394186134;  CURVE_OUT_V[ 27] = 3.299830478;
    CURVE_IN_V[ 28] = 0.2482859694;  CURVE_OUT_V[ 28] = 3.299793636;
    CURVE_IN_V[ 29] = 0.2571533255;  CURVE_OUT_V[ 29] = 3.299749245;
    CURVE_IN_V[ 30] = 0.2660206815;  CURVE_OUT_V[ 30] = 3.299695864;
    CURVE_IN_V[ 31] = 0.2748880376;  CURVE_OUT_V[ 31] = 3.299631847;
    CURVE_IN_V[ 32] = 0.2837553936;  CURVE_OUT_V[ 32] = 3.299555252;
    CURVE_IN_V[ 33] = 0.2926227497;  CURVE_OUT_V[ 33] = 3.299463877;
    CURVE_IN_V[ 34] = 0.3014901057;  CURVE_OUT_V[ 34] = 3.299355167;
    CURVE_IN_V[ 35] = 0.3103574618;  CURVE_OUT_V[ 35] = 3.299226279;
    CURVE_IN_V[ 36] = 0.3192248178;  CURVE_OUT_V[ 36] = 3.299074007;
    CURVE_IN_V[ 37] = 0.3280921739;  CURVE_OUT_V[ 37] = 3.298894824;
    CURVE_IN_V[ 38] = 0.3369595299;  CURVE_OUT_V[ 38] = 3.298684907;
    CURVE_IN_V[ 39] = 0.3458268859;  CURVE_OUT_V[ 39] = 3.298440152;
    CURVE_IN_V[ 40] = 0.354694242;  CURVE_OUT_V[ 40] = 3.298156268;
    CURVE_IN_V[ 41] = 0.3635615981;  CURVE_OUT_V[ 41] = 3.29782884;
    CURVE_IN_V[ 42] = 0.3724289541;  CURVE_OUT_V[ 42] = 3.297453441;
    CURVE_IN_V[ 43] = 0.3812963102;  CURVE_OUT_V[ 43] = 3.297025725;
    CURVE_IN_V[ 44] = 0.3901636662;  CURVE_OUT_V[ 44] = 3.296541568;
    CURVE_IN_V[ 45] = 0.3990310223;  CURVE_OUT_V[ 45] = 3.295997165;
    CURVE_IN_V[ 46] = 0.4078983783;  CURVE_OUT_V[ 46] = 3.295389177;
    CURVE_IN_V[ 47] = 0.4167657344;  CURVE_OUT_V[ 47] = 3.29471477;
    CURVE_IN_V[ 48] = 0.4256330904;  CURVE_OUT_V[ 48] = 3.293971718;
    CURVE_IN_V[ 49] = 0.4345004465;  CURVE_OUT_V[ 49] = 3.293158465;
    CURVE_IN_V[ 50] = 0.4433678025;  CURVE_OUT_V[ 50] = 3.292274101;
    CURVE_IN_V[ 51] = 0.4522351586;  CURVE_OUT_V[ 51] = 3.291318385;
    CURVE_IN_V[ 52] = 0.4611025146;  CURVE_OUT_V[ 52] = 3.290291681;
    CURVE_IN_V[ 53] = 0.4699698707;  CURVE_OUT_V[ 53] = 3.289194927;
    CURVE_IN_V[ 54] = 0.4788372267;  CURVE_OUT_V[ 54] = 3.288029544;
    CURVE_IN_V[ 55] = 0.4877045828;  CURVE_OUT_V[ 55] = 3.286797364;
    CURVE_IN_V[ 56] = 0.4965719388;  CURVE_OUT_V[ 56] = 3.285500547;
    CURVE_IN_V[ 57] = 0.5054392949;  CURVE_OUT_V[ 57] = 3.284141477;
    CURVE_IN_V[ 58] = 0.5143066509;  CURVE_OUT_V[ 58] = 3.282722703;
    CURVE_IN_V[ 59] = 0.523174007;  CURVE_OUT_V[ 59] = 3.281246829;
    CURVE_IN_V[ 60] = 0.532041363;  CURVE_OUT_V[ 60] = 3.279716491;
    CURVE_IN_V[ 61] = 0.5409087191;  CURVE_OUT_V[ 61] = 3.278134279;
    CURVE_IN_V[ 62] = 0.5497760751;  CURVE_OUT_V[ 62] = 3.276502688;
    CURVE_IN_V[ 63] = 0.5586434312;  CURVE_OUT_V[ 63] = 3.274824081;
    CURVE_IN_V[ 64] = 0.5675107872;  CURVE_OUT_V[ 64] = 3.273100683;
    CURVE_IN_V[ 65] = 0.5763781433;  CURVE_OUT_V[ 65] = 3.271334556;
    CURVE_IN_V[ 66] = 0.5852454993;  CURVE_OUT_V[ 66] = 3.269527575;
    CURVE_IN_V[ 67] = 0.5941128554;  CURVE_OUT_V[ 67] = 3.267681436;
    CURVE_IN_V[ 68] = 0.6029802114;  CURVE_OUT_V[ 68] = 3.265797649;
    CURVE_IN_V[ 69] = 0.6118475675;  CURVE_OUT_V[ 69] = 3.263877553;
    CURVE_IN_V[ 70] = 0.6207149235;  CURVE_OUT_V[ 70] = 3.261922325;
    CURVE_IN_V[ 71] = 0.6295822796;  CURVE_OUT_V[ 71] = 3.259932969;
    CURVE_IN_V[ 72] = 0.6384496356;  CURVE_OUT_V[ 72] = 3.257910333;
    CURVE_IN_V[ 73] = 0.6473169917;  CURVE_OUT_V[ 73] = 3.255855153;
    CURVE_IN_V[ 74] = 0.6561843477;  CURVE_OUT_V[ 74] = 3.253768013;
    CURVE_IN_V[ 75] = 0.6650517038;  CURVE_OUT_V[ 75] = 3.251649386;
    CURVE_IN_V[ 76] = 0.6739190598;  CURVE_OUT_V[ 76] = 3.24949964;
    CURVE_IN_V[ 77] = 0.6827864158;  CURVE_OUT_V[ 77] = 3.24731905;
    CURVE_IN_V[ 78] = 0.6916537719;  CURVE_OUT_V[ 78] = 3.245107802;
    CURVE_IN_V[ 79] = 0.7005211279;  CURVE_OUT_V[ 79] = 3.242866008;
    CURVE_IN_V[ 80] = 0.709388484;  CURVE_OUT_V[ 80] = 3.240593696;
    CURVE_IN_V[ 81] = 0.7182558401;  CURVE_OUT_V[ 81] = 3.238290851;
    CURVE_IN_V[ 82] = 0.7271231961;  CURVE_OUT_V[ 82] = 3.23595739;
    CURVE_IN_V[ 83] = 0.7359905522;  CURVE_OUT_V[ 83] = 3.23359319;
    CURVE_IN_V[ 84] = 0.7448579082;  CURVE_OUT_V[ 84] = 3.231198066;
    CURVE_IN_V[ 85] = 0.7537252643;  CURVE_OUT_V[ 85] = 3.228771805;
    CURVE_IN_V[ 86] = 0.7625926203;  CURVE_OUT_V[ 86] = 3.226314156;
    CURVE_IN_V[ 87] = 0.7714599764;  CURVE_OUT_V[ 87] = 3.223824839;
    CURVE_IN_V[ 88] = 0.7803273324;  CURVE_OUT_V[ 88] = 3.221303525;
    CURVE_IN_V[ 89] = 0.7891946885;  CURVE_OUT_V[ 89] = 3.218749879;
    CURVE_IN_V[ 90] = 0.7980620445;  CURVE_OUT_V[ 90] = 3.216163523;
    CURVE_IN_V[ 91] = 0.8069294006;  CURVE_OUT_V[ 91] = 3.213544063;
    CURVE_IN_V[ 92] = 0.8157967566;  CURVE_OUT_V[ 92] = 3.210891071;
    CURVE_IN_V[ 93] = 0.8246641127;  CURVE_OUT_V[ 93] = 3.20820411;
    CURVE_IN_V[ 94] = 0.8335314687;  CURVE_OUT_V[ 94] = 3.205482713;
    CURVE_IN_V[ 95] = 0.8423988248;  CURVE_OUT_V[ 95] = 3.202726388;
    CURVE_IN_V[ 96] = 0.8512661808;  CURVE_OUT_V[ 96] = 3.199934632;
    CURVE_IN_V[ 97] = 0.8601335369;  CURVE_OUT_V[ 97] = 3.197106901;
    CURVE_IN_V[ 98] = 0.8690008929;  CURVE_OUT_V[ 98] = 3.194242646;
    CURVE_IN_V[ 99] = 0.877868249;  CURVE_OUT_V[ 99] = 3.191341283;
    CURVE_IN_V[100] = 0.886735605;  CURVE_OUT_V[100] = 3.188402225;
    CURVE_IN_V[101] = 0.8956029611;  CURVE_OUT_V[101] = 3.185424841;
    CURVE_IN_V[102] = 0.9044703171;  CURVE_OUT_V[102] = 3.182408487;
    CURVE_IN_V[103] = 0.9133376732;  CURVE_OUT_V[103] = 3.179352487;
    CURVE_IN_V[104] = 0.9222050292;  CURVE_OUT_V[104] = 3.176256149;
    CURVE_IN_V[105] = 0.9310723853;  CURVE_OUT_V[105] = 3.173118748;
    CURVE_IN_V[106] = 0.9399397413;  CURVE_OUT_V[106] = 3.16993953;
    CURVE_IN_V[107] = 0.9488070974;  CURVE_OUT_V[107] = 3.166717706;
    CURVE_IN_V[108] = 0.9576744534;  CURVE_OUT_V[108] = 3.163452476;
    CURVE_IN_V[109] = 0.9665418095;  CURVE_OUT_V[109] = 3.160142992;
    CURVE_IN_V[110] = 0.9754091655;  CURVE_OUT_V[110] = 3.156788377;
    CURVE_IN_V[111] = 0.9842765216;  CURVE_OUT_V[111] = 3.153387725;
    CURVE_IN_V[112] = 0.9931438776;  CURVE_OUT_V[112] = 3.14994008;
    CURVE_IN_V[113] = 1.002011234;  CURVE_OUT_V[113] = 3.146444455;
    CURVE_IN_V[114] = 1.01087859;  CURVE_OUT_V[114] = 3.142899829;
    CURVE_IN_V[115] = 1.019745946;  CURVE_OUT_V[115] = 3.139305127;
    CURVE_IN_V[116] = 1.028613302;  CURVE_OUT_V[116] = 3.135659243;
    CURVE_IN_V[117] = 1.037480658;  CURVE_OUT_V[117] = 3.131961022;
    CURVE_IN_V[118] = 1.046348014;  CURVE_OUT_V[118] = 3.128209246;
    CURVE_IN_V[119] = 1.05521537;  CURVE_OUT_V[119] = 3.124402658;
    CURVE_IN_V[120] = 1.064082726;  CURVE_OUT_V[120] = 3.120539942;
    CURVE_IN_V[121] = 1.072950082;  CURVE_OUT_V[121] = 3.116619724;
    CURVE_IN_V[122] = 1.081817438;  CURVE_OUT_V[122] = 3.112640579;
    CURVE_IN_V[123] = 1.090684794;  CURVE_OUT_V[123] = 3.108601006;
    CURVE_IN_V[124] = 1.09955215;  CURVE_OUT_V[124] = 3.104499442;
    CURVE_IN_V[125] = 1.108419506;  CURVE_OUT_V[125] = 3.100334254;
    CURVE_IN_V[126] = 1.117286862;  CURVE_OUT_V[126] = 3.096103729;
    CURVE_IN_V[127] = 1.126154218;  CURVE_OUT_V[127] = 3.091806076;
    CURVE_IN_V[128] = 1.135021574;  CURVE_OUT_V[128] = 3.087439432;
    CURVE_IN_V[129] = 1.14388893;  CURVE_OUT_V[129] = 3.083001822;
    CURVE_IN_V[130] = 1.152756287;  CURVE_OUT_V[130] = 3.078491184;
    CURVE_IN_V[131] = 1.161623643;  CURVE_OUT_V[131] = 3.073905361;
    CURVE_IN_V[132] = 1.170490999;  CURVE_OUT_V[132] = 3.069242084;
    CURVE_IN_V[133] = 1.179358355;  CURVE_OUT_V[133] = 3.064498972;
    CURVE_IN_V[134] = 1.188225711;  CURVE_OUT_V[134] = 3.059673516;
    CURVE_IN_V[135] = 1.197093067;  CURVE_OUT_V[135] = 3.054763079;
    CURVE_IN_V[136] = 1.205960423;  CURVE_OUT_V[136] = 3.049764883;
    CURVE_IN_V[137] = 1.214827779;  CURVE_OUT_V[137] = 3.044676;
    CURVE_IN_V[138] = 1.223695135;  CURVE_OUT_V[138] = 3.039493348;
    CURVE_IN_V[139] = 1.232562491;  CURVE_OUT_V[139] = 3.034213666;
    CURVE_IN_V[140] = 1.241429847;  CURVE_OUT_V[140] = 3.028833514;
    CURVE_IN_V[141] = 1.250297203;  CURVE_OUT_V[141] = 3.023349244;
    CURVE_IN_V[142] = 1.259164559;  CURVE_OUT_V[142] = 3.017756994;
    CURVE_IN_V[143] = 1.268031915;  CURVE_OUT_V[143] = 3.012052675;
    CURVE_IN_V[144] = 1.276899271;  CURVE_OUT_V[144] = 3.006231952;
    CURVE_IN_V[145] = 1.285766627;  CURVE_OUT_V[145] = 3.000290207;
    CURVE_IN_V[146] = 1.294633983;  CURVE_OUT_V[146] = 2.994222538;
    CURVE_IN_V[147] = 1.303501339;  CURVE_OUT_V[147] = 2.98802371;
    CURVE_IN_V[148] = 1.312368695;  CURVE_OUT_V[148] = 2.981688138;
    CURVE_IN_V[149] = 1.321236051;  CURVE_OUT_V[149] = 2.975209871;
    CURVE_IN_V[150] = 1.330103408;  CURVE_OUT_V[150] = 2.968582528;
    CURVE_IN_V[151] = 1.338970764;  CURVE_OUT_V[151] = 2.961799264;
    CURVE_IN_V[152] = 1.34783812;  CURVE_OUT_V[152] = 2.954852742;
    CURVE_IN_V[153] = 1.356705476;  CURVE_OUT_V[153] = 2.947735057;
    CURVE_IN_V[154] = 1.365572832;  CURVE_OUT_V[154] = 2.940437693;
    CURVE_IN_V[155] = 1.374440188;  CURVE_OUT_V[155] = 2.932951444;
    CURVE_IN_V[156] = 1.383307544;  CURVE_OUT_V[156] = 2.925266357;
    CURVE_IN_V[157] = 1.3921749;  CURVE_OUT_V[157] = 2.917371624;
    CURVE_IN_V[158] = 1.401042256;  CURVE_OUT_V[158] = 2.909255482;
    CURVE_IN_V[159] = 1.409909612;  CURVE_OUT_V[159] = 2.900905107;
    CURVE_IN_V[160] = 1.418776968;  CURVE_OUT_V[160] = 2.892306472;
    CURVE_IN_V[161] = 1.427644324;  CURVE_OUT_V[161] = 2.883444173;
    CURVE_IN_V[162] = 1.43651168;  CURVE_OUT_V[162] = 2.874301257;
    CURVE_IN_V[163] = 1.445379036;  CURVE_OUT_V[163] = 2.864858995;
    CURVE_IN_V[164] = 1.454246392;  CURVE_OUT_V[164] = 2.855096613;
    CURVE_IN_V[165] = 1.463113748;  CURVE_OUT_V[165] = 2.844990975;
    CURVE_IN_V[166] = 1.471981104;  CURVE_OUT_V[166] = 2.834516185;
    CURVE_IN_V[167] = 1.48084846;  CURVE_OUT_V[167] = 2.823643134;
    CURVE_IN_V[168] = 1.489715816;  CURVE_OUT_V[168] = 2.812338908;
    CURVE_IN_V[169] = 1.498583172;  CURVE_OUT_V[169] = 2.800566088;
    CURVE_IN_V[170] = 1.507450529;  CURVE_OUT_V[170] = 2.788281842;
    CURVE_IN_V[171] = 1.516317885;  CURVE_OUT_V[171] = 2.775436793;
    CURVE_IN_V[172] = 1.525185241;  CURVE_OUT_V[172] = 2.761973565;
    CURVE_IN_V[173] = 1.534052597;  CURVE_OUT_V[173] = 2.747824901;
    CURVE_IN_V[174] = 1.542919953;  CURVE_OUT_V[174] = 2.732911157;
    CURVE_IN_V[175] = 1.551787309;  CURVE_OUT_V[175] = 2.717137014;
    CURVE_IN_V[176] = 1.560654665;  CURVE_OUT_V[176] = 2.700386942;
    CURVE_IN_V[177] = 1.569522021;  CURVE_OUT_V[177] = 2.682518958;
    CURVE_IN_V[178] = 1.578389377;  CURVE_OUT_V[178] = 2.663355908;
    CURVE_IN_V[179] = 1.587256733;  CURVE_OUT_V[179] = 2.642672983;
    CURVE_IN_V[180] = 1.596124089;  CURVE_OUT_V[180] = 2.620179865;
    CURVE_IN_V[181] = 1.604991445;  CURVE_OUT_V[181] = 2.595495522;
    CURVE_IN_V[182] = 1.613858801;  CURVE_OUT_V[182] = 2.568114794;
    CURVE_IN_V[183] = 1.622726157;  CURVE_OUT_V[183] = 2.537373237;
    CURVE_IN_V[184] = 1.631593513;  CURVE_OUT_V[184] = 2.502442465;
    CURVE_IN_V[185] = 1.640460869;  CURVE_OUT_V[185] = 2.462441656;
    CURVE_IN_V[186] = 1.649328225;  CURVE_OUT_V[186] = 2.416752221;
    CURVE_IN_V[187] = 1.658195581;  CURVE_OUT_V[187] = 2.365367492;
    CURVE_IN_V[188] = 1.667062937;  CURVE_OUT_V[188] = 2.30886976;
    CURVE_IN_V[189] = 1.675930293;  CURVE_OUT_V[189] = 2.248053352;
    CURVE_IN_V[190] = 1.68479765;  CURVE_OUT_V[190] = 2.183639745;
    CURVE_IN_V[191] = 1.693665006;  CURVE_OUT_V[191] = 2.116233933;
    CURVE_IN_V[192] = 1.702532362;  CURVE_OUT_V[192] = 2.046369946;
    CURVE_IN_V[193] = 1.711399718;  CURVE_OUT_V[193] = 1.974547891;
    CURVE_IN_V[194] = 1.720267074;  CURVE_OUT_V[194] = 1.901251267;
    CURVE_IN_V[195] = 1.72913443;  CURVE_OUT_V[195] = 1.826953473;
    CURVE_IN_V[196] = 1.738001786;  CURVE_OUT_V[196] = 1.752120135;
    CURVE_IN_V[197] = 1.746869142;  CURVE_OUT_V[197] = 1.677210203;
    CURVE_IN_V[198] = 1.755736498;  CURVE_OUT_V[198] = 1.602676659;
    CURVE_IN_V[199] = 1.764603854;  CURVE_OUT_V[199] = 1.528966705;
    CURVE_IN_V[200] = 1.77347121;  CURVE_OUT_V[200] = 1.456520805;
    CURVE_IN_V[201] = 1.782338566;  CURVE_OUT_V[201] = 1.385769818;
    CURVE_IN_V[202] = 1.791205922;  CURVE_OUT_V[202] = 1.317129619;
    CURVE_IN_V[203] = 1.800073278;  CURVE_OUT_V[203] = 1.25099285;
    CURVE_IN_V[204] = 1.808940634;  CURVE_OUT_V[204] = 1.187717864;
    CURVE_IN_V[205] = 1.81780799;  CURVE_OUT_V[205] = 1.127615715;
    CURVE_IN_V[206] = 1.826675346;  CURVE_OUT_V[206] = 1.070936825;
    CURVE_IN_V[207] = 1.835542702;  CURVE_OUT_V[207] = 1.017859687;
    CURVE_IN_V[208] = 1.844410058;  CURVE_OUT_V[208] = 0.9684842518;
    CURVE_IN_V[209] = 1.853277414;  CURVE_OUT_V[209] = 0.9228318405;
    CURVE_IN_V[210] = 1.862144771;  CURVE_OUT_V[210] = 0.8808501727;
    CURVE_IN_V[211] = 1.871012127;  CURVE_OUT_V[211] = 0.8424166777;
    CURVE_IN_V[212] = 1.879879483;  CURVE_OUT_V[212] = 0.8073336149;
    CURVE_IN_V[213] = 1.888746839;  CURVE_OUT_V[213] = 0.7753236398;
    CURVE_IN_V[214] = 1.897614195;  CURVE_OUT_V[214] = 0.7460471417;
    CURVE_IN_V[215] = 1.906481551;  CURVE_OUT_V[215] = 0.7191442849;
    CURVE_IN_V[216] = 1.915348907;  CURVE_OUT_V[216] = 0.6942776697;
    CURVE_IN_V[217] = 1.924216263;  CURVE_OUT_V[217] = 0.6711554495;
    CURVE_IN_V[218] = 1.933083619;  CURVE_OUT_V[218] = 0.6495354266;
    CURVE_IN_V[219] = 1.941950975;  CURVE_OUT_V[219] = 0.6292195877;
    CURVE_IN_V[220] = 1.950818331;  CURVE_OUT_V[220] = 0.6100461268;
    CURVE_IN_V[221] = 1.959685687;  CURVE_OUT_V[221] = 0.5918819965;
    CURVE_IN_V[222] = 1.968553043;  CURVE_OUT_V[222] = 0.5746168137;
    CURVE_IN_V[223] = 1.977420399;  CURVE_OUT_V[223] = 0.5581581129;
    CURVE_IN_V[224] = 1.986287755;  CURVE_OUT_V[224] = 0.5424276996;
    CURVE_IN_V[225] = 1.995155111;  CURVE_OUT_V[225] = 0.5273588533;
    CURVE_IN_V[226] = 2.004022467;  CURVE_OUT_V[226] = 0.5128941707;
    CURVE_IN_V[227] = 2.012889823;  CURVE_OUT_V[227] = 0.4989838872;
    CURVE_IN_V[228] = 2.021757179;  CURVE_OUT_V[228] = 0.4855845611;
    CURVE_IN_V[229] = 2.030624535;  CURVE_OUT_V[229] = 0.4726580266;
    CURVE_IN_V[230] = 2.039491891;  CURVE_OUT_V[230] = 0.4601705588;
    CURVE_IN_V[231] = 2.048359248;  CURVE_OUT_V[231] = 0.4480921985;
    CURVE_IN_V[232] = 2.057226604;  CURVE_OUT_V[232] = 0.4363962009;
    CURVE_IN_V[233] = 2.06609396;  CURVE_OUT_V[233] = 0.4250585843;
    CURVE_IN_V[234] = 2.074961316;  CURVE_OUT_V[234] = 0.4140577548;
    CURVE_IN_V[235] = 2.083828672;  CURVE_OUT_V[235] = 0.4033741942;
    CURVE_IN_V[236] = 2.092696028;  CURVE_OUT_V[236] = 0.3929901987;
    CURVE_IN_V[237] = 2.101563384;  CURVE_OUT_V[237] = 0.3828896588;
    CURVE_IN_V[238] = 2.11043074;  CURVE_OUT_V[238] = 0.3730578679;
    CURVE_IN_V[239] = 2.119298096;  CURVE_OUT_V[239] = 0.3634813655;
    CURVE_IN_V[240] = 2.128165452;  CURVE_OUT_V[240] = 0.3541477982;
    CURVE_IN_V[241] = 2.137032808;  CURVE_OUT_V[241] = 0.3450457995;
    CURVE_IN_V[242] = 2.145900164;  CURVE_OUT_V[242] = 0.3361648879;
    CURVE_IN_V[243] = 2.15476752;  CURVE_OUT_V[243] = 0.3274953772;
    CURVE_IN_V[244] = 2.163634876;  CURVE_OUT_V[244] = 0.3190282991;
    CURVE_IN_V[245] = 2.172502232;  CURVE_OUT_V[245] = 0.3107553316;
    CURVE_IN_V[246] = 2.181369588;  CURVE_OUT_V[246] = 0.3026687407;
    CURVE_IN_V[247] = 2.190236944;  CURVE_OUT_V[247] = 0.2947613277;
    CURVE_IN_V[248] = 2.1991043;  CURVE_OUT_V[248] = 0.2870263794;
    CURVE_IN_V[249] = 2.207971656;  CURVE_OUT_V[249] = 0.2794576275;
    CURVE_IN_V[250] = 2.216839012;  CURVE_OUT_V[250] = 0.272049211;
    CURVE_IN_V[251] = 2.225706369;  CURVE_OUT_V[251] = 0.2647956425;
    CURVE_IN_V[252] = 2.234573725;  CURVE_OUT_V[252] = 0.2576917778;
    CURVE_IN_V[253] = 2.243441081;  CURVE_OUT_V[253] = 0.2507327908;
    CURVE_IN_V[254] = 2.252308437;  CURVE_OUT_V[254] = 0.2439141475;
    CURVE_IN_V[255] = 2.261175793;  CURVE_OUT_V[255] = 0.2372315836;
    CURVE_IN_V[256] = 2.270043149;  CURVE_OUT_V[256] = 0.2306810885;
    CURVE_IN_V[257] = 2.278910505;  CURVE_OUT_V[257] = 0.224258886;
    CURVE_IN_V[258] = 2.287777861;  CURVE_OUT_V[258] = 0.2179614181;
    CURVE_IN_V[259] = 2.296645217;  CURVE_OUT_V[259] = 0.2117853354;
    CURVE_IN_V[260] = 2.305512573;  CURVE_OUT_V[260] = 0.2057274836;
    CURVE_IN_V[261] = 2.314379929;  CURVE_OUT_V[261] = 0.1997848976;
    CURVE_IN_V[262] = 2.323247285;  CURVE_OUT_V[262] = 0.1939547992;
    CURVE_IN_V[263] = 2.332114641;  CURVE_OUT_V[263] = 0.1882346032;
    CURVE_IN_V[264] = 2.340981997;  CURVE_OUT_V[264] = 0.1826219345;
    CURVE_IN_V[265] = 2.349849353;  CURVE_OUT_V[265] = 0.1771146744;
    CURVE_IN_V[266] = 2.358716709;  CURVE_OUT_V[266] = 0.1717110549;
    CURVE_IN_V[267] = 2.367584065;  CURVE_OUT_V[267] = 0.1664098159;
    CURVE_IN_V[268] = 2.376451421;  CURVE_OUT_V[268] = 0.161210361;
    CURVE_IN_V[269] = 2.385318777;  CURVE_OUT_V[269] = 0.1561124847;
    CURVE_IN_V[270] = 2.394186134;  CURVE_OUT_V[270] = 0.1511152155;
    CURVE_IN_V[271] = 2.40305349;  CURVE_OUT_V[271] = 0.1462157435;
    CURVE_IN_V[272] = 2.411920846;  CURVE_OUT_V[272] = 0.1414101524;
    CURVE_IN_V[273] = 2.420788202;  CURVE_OUT_V[273] = 0.1366949045;
    CURVE_IN_V[274] = 2.429655558;  CURVE_OUT_V[274] = 0.1320673012;
    CURVE_IN_V[275] = 2.438522914;  CURVE_OUT_V[275] = 0.1275252709;
    CURVE_IN_V[276] = 2.44739027;  CURVE_OUT_V[276] = 0.123067127;
    CURVE_IN_V[277] = 2.456257626;  CURVE_OUT_V[277] = 0.1186914216;
    CURVE_IN_V[278] = 2.465124982;  CURVE_OUT_V[278] = 0.114396871;
    CURVE_IN_V[279] = 2.473992338;  CURVE_OUT_V[279] = 0.1101823153;
    CURVE_IN_V[280] = 2.482859694;  CURVE_OUT_V[280] = 0.1060466991;
    CURVE_IN_V[281] = 2.49172705;  CURVE_OUT_V[281] = 0.1019890574;
    CURVE_IN_V[282] = 2.500594406;  CURVE_OUT_V[282] = 0.09800851053;
    CURVE_IN_V[283] = 2.509461762;  CURVE_OUT_V[283] = 0.09410426359;
    CURVE_IN_V[284] = 2.518329118;  CURVE_OUT_V[284] = 0.0902756034;
    CURVE_IN_V[285] = 2.527196474;  CURVE_OUT_V[285] = 0.08652189996;
    CURVE_IN_V[286] = 2.53606383;  CURVE_OUT_V[286] = 0.08284260856;
    CURVE_IN_V[287] = 2.544931186;  CURVE_OUT_V[287] = 0.0792372725;
    CURVE_IN_V[288] = 2.553798542;  CURVE_OUT_V[288] = 0.07570552662;
    CURVE_IN_V[289] = 2.562665898;  CURVE_OUT_V[289] = 0.07224710182;
    CURVE_IN_V[290] = 2.571533255;  CURVE_OUT_V[290] = 0.06886183021;
    CURVE_IN_V[291] = 2.580400611;  CURVE_OUT_V[291] = 0.06554965028;
    CURVE_IN_V[292] = 2.589267967;  CURVE_OUT_V[292] = 0.06231061328;
    CURVE_IN_V[293] = 2.598135323;  CURVE_OUT_V[293] = 0.05914488967;
    CURVE_IN_V[294] = 2.607002679;  CURVE_OUT_V[294] = 0.05605277544;
    CURVE_IN_V[295] = 2.615870035;  CURVE_OUT_V[295] = 0.05303469881;
    CURVE_IN_V[296] = 2.624737391;  CURVE_OUT_V[296] = 0.05009122639;
    CURVE_IN_V[297] = 2.633604747;  CURVE_OUT_V[297] = 0.04722306884;
    CURVE_IN_V[298] = 2.642472103;  CURVE_OUT_V[298] = 0.04443108526;
    CURVE_IN_V[299] = 2.651339459;  CURVE_OUT_V[299] = 0.04171628644;
    CURVE_IN_V[300] = 2.660206815;  CURVE_OUT_V[300] = 0.0390798355;
    CURVE_IN_V[301] = 2.669074171;  CURVE_OUT_V[301] = 0.03652304585;
    CURVE_IN_V[302] = 2.677941527;  CURVE_OUT_V[302] = 0.03404737576;
    CURVE_IN_V[303] = 2.686808883;  CURVE_OUT_V[303] = 0.0316544183;
    CURVE_IN_V[304] = 2.695676239;  CURVE_OUT_V[304] = 0.02934588579;
    CURVE_IN_V[305] = 2.704543595;  CURVE_OUT_V[305] = 0.02712358828;
    CURVE_IN_V[306] = 2.713410951;  CURVE_OUT_V[306] = 0.0249894045;
    CURVE_IN_V[307] = 2.722278307;  CURVE_OUT_V[307] = 0.02294524502;
    CURVE_IN_V[308] = 2.731145663;  CURVE_OUT_V[308] = 0.02099300696;
    CURVE_IN_V[309] = 2.740013019;  CURVE_OUT_V[309] = 0.01913451976;
    CURVE_IN_V[310] = 2.748880376;  CURVE_OUT_V[310] = 0.01737148218;
    CURVE_IN_V[311] = 2.757747732;  CURVE_OUT_V[311] = 0.01570539196;
    CURVE_IN_V[312] = 2.766615088;  CURVE_OUT_V[312] = 0.01413746851;
    CURVE_IN_V[313] = 2.775482444;  CURVE_OUT_V[313] = 0.01266857201;
    CURVE_IN_V[314] = 2.7843498;  CURVE_OUT_V[314] = 0.01129912136;
    CURVE_IN_V[315] = 2.793217156;  CURVE_OUT_V[315] = 0.01002901529;
    CURVE_IN_V[316] = 2.802084512;  CURVE_OUT_V[316] = 0.008857561232;
    CURVE_IN_V[317] = 2.810951868;  CURVE_OUT_V[317] = 0.00778341671;
    CURVE_IN_V[318] = 2.819819224;  CURVE_OUT_V[318] = 0.006804549283;
    CURVE_IN_V[319] = 2.82868658;  CURVE_OUT_V[319] = 0.005918218858;
    CURVE_IN_V[320] = 2.837553936;  CURVE_OUT_V[320] = 0.005120986606;
    CURVE_IN_V[321] = 2.846421292;  CURVE_OUT_V[321] = 0.004408752559;
    CURVE_IN_V[322] = 2.855288648;  CURVE_OUT_V[322] = 0.003776822069;
    CURVE_IN_V[323] = 2.864156004;  CURVE_OUT_V[323] = 0.003219998956;
    CURVE_IN_V[324] = 2.87302336;  CURVE_OUT_V[324] = 0.002732700844;
    CURVE_IN_V[325] = 2.881890716;  CURVE_OUT_V[325] = 0.002309090142;
    CURVE_IN_V[326] = 2.890758072;  CURVE_OUT_V[326] = 0.00194321251;
    CURVE_IN_V[327] = 2.899625428;  CURVE_OUT_V[327] = 0.001629134172;
    CURVE_IN_V[328] = 2.908492784;  CURVE_OUT_V[328] = 0.001361069445;
    CURVE_IN_V[329] = 2.91736014;  CURVE_OUT_V[329] = 0.001133491456;
    CURVE_IN_V[330] = 2.926227497;  CURVE_OUT_V[330] = 0.0009412205093;
    CURVE_IN_V[331] = 2.935094853;  CURVE_OUT_V[331] = 0.0007794875975;
    CURVE_IN_V[332] = 2.943962209;  CURVE_OUT_V[332] = 0.0006439724243;
    CURVE_IN_V[333] = 2.952829565;  CURVE_OUT_V[333] = 0.0005308180317;
    CURVE_IN_V[334] = 2.961696921;  CURVE_OUT_V[334] = 0.0004366254532;
    CURVE_IN_V[335] = 2.970564277;  CURVE_OUT_V[335] = 0.0003584328989;
    CURVE_IN_V[336] = 2.979431633;  CURVE_OUT_V[336] = 0.0002936841713;
    CURVE_IN_V[337] = 2.988298989;  CURVE_OUT_V[337] = 0.0002401907176;
    CURVE_IN_V[338] = 2.997166345;  CURVE_OUT_V[338] = 0.0001960909994;
    CURVE_IN_V[339] = 3.006033701;  CURVE_OUT_V[339] = 0.0001598100042;
    CURVE_IN_V[340] = 3.014901057;  CURVE_OUT_V[340] = 0.0001300208262;
    CURVE_IN_V[341] = 3.023768413;  CURVE_OUT_V[341] = 0.0001056094604;
    CURVE_IN_V[342] = 3.032635769;  CURVE_OUT_V[342] = 8.56433618e-05;
    CURVE_IN_V[343] = 3.041503125;  CURVE_OUT_V[343] = 6.934387195e-05;
    CURVE_IN_V[344] = 3.050370481;  CURVE_OUT_V[344] = 5.606234093e-05;
    CURVE_IN_V[345] = 3.059237837;  CURVE_OUT_V[345] = 4.525963726e-05;
    CURVE_IN_V[346] = 3.068105193;  CURVE_OUT_V[346] = 3.648866005e-05;
    CURVE_IN_V[347] = 3.076972549;  CURVE_OUT_V[347] = 2.937947104e-05;
    CURVE_IN_V[348] = 3.085839905;  CURVE_OUT_V[348] = 2.362668665e-05;
    CURVE_IN_V[349] = 3.094707261;  CURVE_OUT_V[349] = 1.897880567e-05;
    CURVE_IN_V[350] = 3.103574618;  CURVE_OUT_V[350] = 1.522919366e-05;
    CURVE_IN_V[351] = 3.112441974;  CURVE_OUT_V[351] = 1.220847975e-05;
    CURVE_IN_V[352] = 3.12130933;  CURVE_OUT_V[352] = 9.77816043e-06;
    CURVE_IN_V[353] = 3.130176686;  CURVE_OUT_V[353] = 7.825231604e-06;
    CURVE_IN_V[354] = 3.139044042;  CURVE_OUT_V[354] = 6.257696013e-06;
    CURVE_IN_V[355] = 3.147911398;  CURVE_OUT_V[355] = 5.000815343e-06;
    CURVE_IN_V[356] = 3.156778754;  CURVE_OUT_V[356] = 3.993993108e-06;
    CURVE_IN_V[357] = 3.16564611;  CURVE_OUT_V[357] = 3.188190767e-06;
    CURVE_IN_V[358] = 3.174513466;  CURVE_OUT_V[358] = 2.543792567e-06;
    CURVE_IN_V[359] = 3.183380822;  CURVE_OUT_V[359] = 2.028847021e-06;
    CURVE_IN_V[360] = 3.192248178;  CURVE_OUT_V[360] = 1.617622908e-06;
    CURVE_IN_V[361] = 3.201115534;  CURVE_OUT_V[361] = 1.289426974e-06;
    CURVE_IN_V[362] = 3.20998289;  CURVE_OUT_V[362] = 1.027638714e-06;
    CURVE_IN_V[363] = 3.218850246;  CURVE_OUT_V[363] = 8.189242284e-07;
    CURVE_IN_V[364] = 3.227717602;  CURVE_OUT_V[364] = 6.525976809e-07;
    CURVE_IN_V[365] = 3.236584958;  CURVE_OUT_V[365] = 5.201035915e-07;
    CURVE_IN_V[366] = 3.245452314;  CURVE_OUT_V[366] = 4.145981028e-07;
    CURVE_IN_V[367] = 3.25431967;  CURVE_OUT_V[367] = 3.306108633e-07;
    CURVE_IN_V[368] = 3.263187026;  CURVE_OUT_V[368] = 2.637724868e-07;
    CURVE_IN_V[369] = 3.272054382;  CURVE_OUT_V[369] = 2.105952062e-07;
    CURVE_IN_V[370] = 3.280921739;  CURVE_OUT_V[370] = 1.682966008e-07;
    CURVE_IN_V[371] = 3.289789095;  CURVE_OUT_V[371] = 1.346581006e-07;
    CURVE_IN_V[372] = 3.298656451;  CURVE_OUT_V[372] = 1.079115471e-07;
    CURVE_IN_V[373] = 3.307523807;  CURVE_OUT_V[373] = 8.664834142e-08;
    CURVE_IN_V[374] = 3.316391163;  CURVE_OUT_V[374] = 6.974674885e-08;
    CURVE_IN_V[375] = 3.325258519;  CURVE_OUT_V[375] = 5.631377525e-08;
    CURVE_IN_V[376] = 3.334125875;  CURVE_OUT_V[376] = 4.56387381e-08;
    CURVE_IN_V[377] = 3.342993231;  CURVE_OUT_V[377] = 3.715619785e-08;
    CURVE_IN_V[378] = 3.351860587;  CURVE_OUT_V[378] = 3.041638186e-08;
    CURVE_IN_V[379] = 3.360727943;  CURVE_OUT_V[379] = 2.506159989e-08;
    CURVE_IN_V[380] = 3.369595299;  CURVE_OUT_V[380] = 2.080744697e-08;
    CURVE_IN_V[381] = 3.378462655;  CURVE_OUT_V[381] = 1.742782592e-08;
    CURVE_IN_V[382] = 3.387330011;  CURVE_OUT_V[382] = 1.474302095e-08;
    CURVE_IN_V[383] = 3.396197367;  CURVE_OUT_V[383] = 1.261020275e-08;
    CURVE_IN_V[384] = 3.405064723;  CURVE_OUT_V[384] = 1.091587036e-08;
    CURVE_IN_V[385] = 3.413932079;  CURVE_OUT_V[385] = 9.569839406e-09;
    CURVE_IN_V[386] = 3.422799435;  CURVE_OUT_V[386] = 8.500458338e-09;
    CURVE_IN_V[387] = 3.431666791;  CURVE_OUT_V[387] = 7.650804715e-09;
    CURVE_IN_V[388] = 3.440534147;  CURVE_OUT_V[388] = 6.975661201e-09;
    CURVE_IN_V[389] = 3.449401503;  CURVE_OUT_V[389] = 6.439110836e-09;
    CURVE_IN_V[390] = 3.45826886;  CURVE_OUT_V[390] = 6.012625748e-09;
    CURVE_IN_V[391] = 3.467136216;  CURVE_OUT_V[391] = 5.673548031e-09;
    CURVE_IN_V[392] = 3.476003572;  CURVE_OUT_V[392] = 5.403883182e-09;
    CURVE_IN_V[393] = 3.484870928;  CURVE_OUT_V[393] = 5.189340187e-09;
    CURVE_IN_V[394] = 3.493738284;  CURVE_OUT_V[394] = 5.018570701e-09;
    CURVE_IN_V[395] = 3.50260564;  CURVE_OUT_V[395] = 4.88256206e-09;
    CURVE_IN_V[396] = 3.511472996;  CURVE_OUT_V[396] = 4.774158145e-09;
    CURVE_IN_V[397] = 3.520340352;  CURVE_OUT_V[397] = 4.687676104e-09;
    CURVE_IN_V[398] = 3.529207708;  CURVE_OUT_V[398] = 4.618603378e-09;
    CURVE_IN_V[399] = 3.538075064;  CURVE_OUT_V[399] = 4.56335714e-09;
    CURVE_IN_V[400] = 3.54694242;  CURVE_OUT_V[400] = 4.51909212e-09;
    curve_loaded = 1'b1;
  endfunction


  // Pin capacitance of in_v, published on in_c with a pin count of 1 (see NOTE 16).
  localparam real C_PIN_IN = 8.312249991e-15;  // F, measured (see NOTE 16)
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
//         40.65 fF, is the load on net outm2 at instance ro_vco/xinv11 of the
//         parent netlist: device capacitance 40.65 fF (xinv2 gaincell.out-,
//         xinv3 gaincell.in+, xinv12 inv2.in). It was measured in ngspice
//         with those cards alone on the node, the node driven rail to rail
//         and back by a ramp of 274.5 ps 10%-90%, as (charge in on the rise -
//         charge in on the fall) / (2 x swing), which cancels static
//         conduction. xinv2 (gaincell.out-) also drives this net; the
//         measurement holds its gates at the rail that turns its channels
//         off, so its capacitance is included and its drive is not modelled.
//         Override per instance, e.g. #(.C_LOAD_F(8.13e-14)) for twice the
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
//         (935.2 ps, the longest edge in the table). The DC transfer is
//         therefore the measured one, while an input ramping toward the
//         threshold keeps postponing the update and the output does not move
//         ahead of its delay.
//
// NOTE 9. Load axis. Measured at 0 fF, 20.33 fF, 40.65 fF, 81.3 fF, 162.6 fF,
//         that is 0, 0.5, 1, 2, 4 times the default: zero is the unloaded
//         deck, and 0.5x to 4x spans a factor of 8 around the default for an
//         instance whose fan-out differs from the one measured. Between
//         points delay and time constant are interpolated linearly in load:
//         predicting each interior point from its neighbours, the worst error
//         is 12.3 ps linear in load and 48.4 ps linear in log(load). Outside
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
// NOTE 16. Pin capacitance of in: 8.312 fF. Measured in ngspice on the block
//          alone at instance ro_vco/xinv11 of the parent netlist, its
//          supplies at their DC levels, the pin driven 4.519e-09 V to 3.3 V
//          and back by a ramp of 274.5 ps 10%-90%, as (charge in on the rise
//          - charge in on the fall) / (2 x swing), which cancels static
//          conduction (residual 1.8% of the capacitive charge). The block's
//          own output is at the load the parent puts on it (ro_vco/outm2
//          40.65 fF): the Miller charge through the gate-drain capacitance
//          depends on how far the output moves during the input ramp.
//
// NOTE 17. Superposition. On net outm2 at ro_vco/xinv11 the published pin
//          capacitances (xinv12 inv2.in 24.01 fF; 24.01 fF, each measured on
//          its own block at its own centred slew) plus the fixed part no
//          model publishes (16.06 fF: ro_vco/xinv2 (driver gaincell.out-),
//          ro_vco/xinv3 (input pin gaincell.in+); measured as C_EFF with only
//          those cards attached) come to 40.07 fF, against 40.65 fF for the
//          whole node: -1.43%. The bound is 5%: the two measurements repeat
//          to 0.1% between step sizes, and C_EFF moves about 1.2% for a 25%
//          change of slew, so 5% admits a receiver centred within about 2x of
//          this driver's slew.
