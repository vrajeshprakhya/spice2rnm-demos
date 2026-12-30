`timescale 1fs/1fs
// inv2: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 193.4 ps rising, 225.2 ps falling), 0.5x..2x.
// Load: C_LOAD_F, default 199.8 fF measured in the parent netlist (see NOTE 2).
// Supply, ground and body pins are declared but not read (see NOTE 3).
// Time: purely event-driven (10 PWL segments, max deviation 0.477% <= 0.5% of swing, exact T_PD at 50%) (see NOTE 1).

module inv2 #(
  parameter real C_LOAD_F = 1.998e-13  // F, output load (see NOTE 1)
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
  localparam real V_THRESHOLD = 1.724865725;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999948;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 2.20109369e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999741;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.784432672;  // V, 10%-90% of the characterized input range, 0.0..3.48054084 V

  // Edge timing by input slew (see NOTE 6)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;            // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;   // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 5.630454741e-10;  // s, longest input-event gap read as one ramp (see NOTE 7)
  localparam real T_QUIET_S       = 1.015667559e-09;  // s, settle delay for a change that does not cross (see NOTE 8)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Load axis (see NOTE 9)
  localparam int  N_LOAD    = 5;  // table entries

  // Load net (see NOTE 4)
  localparam real C_LOAD_DEFAULT_F = 1.998e-13;        // F, C_LOAD_F's default, the measured context load
  localparam real LOAD_ALLOW_S     = 7.871777995e-12;  // s, the load axis's worst interpolation error
  localparam bit  LOAD_LOG_INTERP  = 1'b0;             // the load axis is interpolated in log(load)

  // Slew x load tables, set by their initializers and never written (see NOTE 10)
  real SLEW_S [0:N_SLEW-1] = '{9.670483479e-11, 1.420674238e-10, 2.087088298e-10, 3.06610583e-10, 4.504363793e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 9.99e-14, 1.998e-13, 3.996e-13, 7.992e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.592379102e-11, 4.091406578e-11, 4.653930185e-11, 5.280699402e-11, 5.969837586e-11},
    '{7.890472286e-11, 8.980055999e-11, 1.037992026e-10, 1.204376633e-10, 1.396005092e-10},
    '{1.177264356e-10, 1.28052255e-10, 1.439167822e-10, 1.665479354e-10, 1.937267749e-10},
    '{1.959115778e-10, 2.056996593e-10, 2.206760428e-10, 2.436069863e-10, 2.785720039e-10},
    '{3.527332139e-10, 3.621019624e-10, 3.763019218e-10, 3.979153523e-10, 4.309011742e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.4419321e-11, 4.828146246e-11, 5.324361691e-11, 5.918647441e-11, 6.598575812e-11},
    '{1.127533913e-10, 1.192922401e-10, 1.300547988e-10, 1.42970667e-10, 1.5896577e-10},
    '{1.798301281e-10, 1.855580687e-10, 1.951083894e-10, 2.107631658e-10, 2.32628307e-10},
    '{3.142843049e-10, 3.193502145e-10, 3.276506428e-10, 3.412712673e-10, 3.634707258e-10},
    '{5.83296267e-10, 5.879198332e-10, 5.952657541e-10, 6.070790123e-10, 6.262184662e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.478410134e-11, 3.117905087e-11, 4.009764972e-11, 5.213092598e-11, 6.837362326e-11},
    '{5.79328758e-11, 6.244206253e-11, 7.153803966e-11, 8.698903158e-11, 1.08665874e-10},
    '{9.780862334e-11, 9.948216153e-11, 1.049441661e-10, 1.168532518e-10, 1.387293804e-10},
    '{1.812231291e-10, 1.812234434e-10, 1.819983106e-10, 1.87579682e-10, 2.018715638e-10},
    '{3.480523024e-10, 3.480524009e-10, 3.480526429e-10, 3.480524132e-10, 3.517712645e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.037996465e-11, 3.544173784e-11, 4.272530445e-11, 5.360105318e-11, 6.880314708e-11},
    '{9.28037564e-11, 9.560583439e-11, 1.017527029e-10, 1.131595904e-10, 1.308264049e-10},
    '{1.619129256e-10, 1.619580739e-10, 1.649716649e-10, 1.727380919e-10, 1.879585685e-10},
    '{3.006758916e-10, 3.006760777e-10, 3.006762605e-10, 3.024743963e-10, 3.112006386e-10},
    '{5.782020244e-10, 5.78202016e-10, 5.782021076e-10, 5.782023114e-10, 5.7826678e-10}};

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
  localparam real DOMAIN_HI  = 3.48054084;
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
    CURVE_IN_V[  1] = 0.0087013521;  CURVE_OUT_V[  1] = 3.29999936;
    CURVE_IN_V[  2] = 0.0174027042;  CURVE_OUT_V[  2] = 3.299999201;
    CURVE_IN_V[  3] = 0.0261040563;  CURVE_OUT_V[  3] = 3.299999011;
    CURVE_IN_V[  4] = 0.0348054084;  CURVE_OUT_V[  4] = 3.299998772;
    CURVE_IN_V[  5] = 0.0435067605;  CURVE_OUT_V[  5] = 3.299998474;
    CURVE_IN_V[  6] = 0.0522081126;  CURVE_OUT_V[  6] = 3.299998106;
    CURVE_IN_V[  7] = 0.0609094647;  CURVE_OUT_V[  7] = 3.299997648;
    CURVE_IN_V[  8] = 0.0696108168;  CURVE_OUT_V[  8] = 3.299997091;
    CURVE_IN_V[  9] = 0.0783121689;  CURVE_OUT_V[  9] = 3.299996396;
    CURVE_IN_V[ 10] = 0.087013521;  CURVE_OUT_V[ 10] = 3.299995532;
    CURVE_IN_V[ 11] = 0.0957148731;  CURVE_OUT_V[ 11] = 3.299994469;
    CURVE_IN_V[ 12] = 0.1044162252;  CURVE_OUT_V[ 12] = 3.29999316;
    CURVE_IN_V[ 13] = 0.1131175773;  CURVE_OUT_V[ 13] = 3.299991543;
    CURVE_IN_V[ 14] = 0.1218189294;  CURVE_OUT_V[ 14] = 3.29998955;
    CURVE_IN_V[ 15] = 0.1305202815;  CURVE_OUT_V[ 15] = 3.299987093;
    CURVE_IN_V[ 16] = 0.1392216336;  CURVE_OUT_V[ 16] = 3.299984082;
    CURVE_IN_V[ 17] = 0.1479229857;  CURVE_OUT_V[ 17] = 3.299980379;
    CURVE_IN_V[ 18] = 0.1566243378;  CURVE_OUT_V[ 18] = 3.299975837;
    CURVE_IN_V[ 19] = 0.1653256899;  CURVE_OUT_V[ 19] = 3.299970277;
    CURVE_IN_V[ 20] = 0.174027042;  CURVE_OUT_V[ 20] = 3.299963484;
    CURVE_IN_V[ 21] = 0.1827283941;  CURVE_OUT_V[ 21] = 3.299955181;
    CURVE_IN_V[ 22] = 0.1914297462;  CURVE_OUT_V[ 22] = 3.299945063;
    CURVE_IN_V[ 23] = 0.2001310983;  CURVE_OUT_V[ 23] = 3.299932747;
    CURVE_IN_V[ 24] = 0.2088324504;  CURVE_OUT_V[ 24] = 3.299917789;
    CURVE_IN_V[ 25] = 0.2175338025;  CURVE_OUT_V[ 25] = 3.299899649;
    CURVE_IN_V[ 26] = 0.2262351546;  CURVE_OUT_V[ 26] = 3.299877696;
    CURVE_IN_V[ 27] = 0.2349365067;  CURVE_OUT_V[ 27] = 3.299851166;
    CURVE_IN_V[ 28] = 0.2436378588;  CURVE_OUT_V[ 28] = 3.299819181;
    CURVE_IN_V[ 29] = 0.2523392109;  CURVE_OUT_V[ 29] = 3.299780682;
    CURVE_IN_V[ 30] = 0.261040563;  CURVE_OUT_V[ 30] = 3.299734458;
    CURVE_IN_V[ 31] = 0.2697419151;  CURVE_OUT_V[ 31] = 3.299679077;
    CURVE_IN_V[ 32] = 0.2784432672;  CURVE_OUT_V[ 32] = 3.299612859;
    CURVE_IN_V[ 33] = 0.2871446193;  CURVE_OUT_V[ 33] = 3.299533896;
    CURVE_IN_V[ 34] = 0.2958459714;  CURVE_OUT_V[ 34] = 3.299439962;
    CURVE_IN_V[ 35] = 0.3045473235;  CURVE_OUT_V[ 35] = 3.299328546;
    CURVE_IN_V[ 36] = 0.3132486756;  CURVE_OUT_V[ 36] = 3.2991968;
    CURVE_IN_V[ 37] = 0.3219500277;  CURVE_OUT_V[ 37] = 3.299041565;
    CURVE_IN_V[ 38] = 0.3306513798;  CURVE_OUT_V[ 38] = 3.298859319;
    CURVE_IN_V[ 39] = 0.3393527319;  CURVE_OUT_V[ 39] = 3.298646257;
    CURVE_IN_V[ 40] = 0.348054084;  CURVE_OUT_V[ 40] = 3.298398304;
    CURVE_IN_V[ 41] = 0.3567554361;  CURVE_OUT_V[ 41] = 3.298111174;
    CURVE_IN_V[ 42] = 0.3654567882;  CURVE_OUT_V[ 42] = 3.297780424;
    CURVE_IN_V[ 43] = 0.3741581403;  CURVE_OUT_V[ 43] = 3.297401598;
    CURVE_IN_V[ 44] = 0.3828594924;  CURVE_OUT_V[ 44] = 3.296970275;
    CURVE_IN_V[ 45] = 0.3915608445;  CURVE_OUT_V[ 45] = 3.296482226;
    CURVE_IN_V[ 46] = 0.4002621966;  CURVE_OUT_V[ 46] = 3.295933507;
    CURVE_IN_V[ 47] = 0.4089635487;  CURVE_OUT_V[ 47] = 3.295320579;
    CURVE_IN_V[ 48] = 0.4176649008;  CURVE_OUT_V[ 48] = 3.294640388;
    CURVE_IN_V[ 49] = 0.4263662529;  CURVE_OUT_V[ 49] = 3.293890489;
    CURVE_IN_V[ 50] = 0.435067605;  CURVE_OUT_V[ 50] = 3.293069019;
    CURVE_IN_V[ 51] = 0.4437689571;  CURVE_OUT_V[ 51] = 3.292174799;
    CURVE_IN_V[ 52] = 0.4524703092;  CURVE_OUT_V[ 52] = 3.291207304;
    CURVE_IN_V[ 53] = 0.4611716613;  CURVE_OUT_V[ 53] = 3.290166625;
    CURVE_IN_V[ 54] = 0.4698730134;  CURVE_OUT_V[ 54] = 3.289053433;
    CURVE_IN_V[ 55] = 0.4785743655;  CURVE_OUT_V[ 55] = 3.287868937;
    CURVE_IN_V[ 56] = 0.4872757176;  CURVE_OUT_V[ 56] = 3.28661477;
    CURVE_IN_V[ 57] = 0.4959770697;  CURVE_OUT_V[ 57] = 3.285292938;
    CURVE_IN_V[ 58] = 0.5046784218;  CURVE_OUT_V[ 58] = 3.283905716;
    CURVE_IN_V[ 59] = 0.5133797739;  CURVE_OUT_V[ 59] = 3.282455571;
    CURVE_IN_V[ 60] = 0.522081126;  CURVE_OUT_V[ 60] = 3.280945078;
    CURVE_IN_V[ 61] = 0.5307824781;  CURVE_OUT_V[ 61] = 3.279376889;
    CURVE_IN_V[ 62] = 0.5394838302;  CURVE_OUT_V[ 62] = 3.27775362;
    CURVE_IN_V[ 63] = 0.5481851823;  CURVE_OUT_V[ 63] = 3.27607783;
    CURVE_IN_V[ 64] = 0.5568865344;  CURVE_OUT_V[ 64] = 3.274351971;
    CURVE_IN_V[ 65] = 0.5655878865;  CURVE_OUT_V[ 65] = 3.272578381;
    CURVE_IN_V[ 66] = 0.5742892386;  CURVE_OUT_V[ 66] = 3.270759216;
    CURVE_IN_V[ 67] = 0.5829905907;  CURVE_OUT_V[ 67] = 3.268896492;
    CURVE_IN_V[ 68] = 0.5916919428;  CURVE_OUT_V[ 68] = 3.266992029;
    CURVE_IN_V[ 69] = 0.6003932949;  CURVE_OUT_V[ 69] = 3.265047473;
    CURVE_IN_V[ 70] = 0.609094647;  CURVE_OUT_V[ 70] = 3.263064302;
    CURVE_IN_V[ 71] = 0.6177959991;  CURVE_OUT_V[ 71] = 3.261043791;
    CURVE_IN_V[ 72] = 0.6264973512;  CURVE_OUT_V[ 72] = 3.258987092;
    CURVE_IN_V[ 73] = 0.6351987033;  CURVE_OUT_V[ 73] = 3.256895164;
    CURVE_IN_V[ 74] = 0.6439000554;  CURVE_OUT_V[ 74] = 3.254768841;
    CURVE_IN_V[ 75] = 0.6526014075;  CURVE_OUT_V[ 75] = 3.252608806;
    CURVE_IN_V[ 76] = 0.6613027596;  CURVE_OUT_V[ 76] = 3.250415625;
    CURVE_IN_V[ 77] = 0.6700041117;  CURVE_OUT_V[ 77] = 3.248189755;
    CURVE_IN_V[ 78] = 0.6787054638;  CURVE_OUT_V[ 78] = 3.245931545;
    CURVE_IN_V[ 79] = 0.6874068159;  CURVE_OUT_V[ 79] = 3.243641242;
    CURVE_IN_V[ 80] = 0.696108168;  CURVE_OUT_V[ 80] = 3.24131901;
    CURVE_IN_V[ 81] = 0.7048095201;  CURVE_OUT_V[ 81] = 3.23896495;
    CURVE_IN_V[ 82] = 0.7135108722;  CURVE_OUT_V[ 82] = 3.236579072;
    CURVE_IN_V[ 83] = 0.7222122243;  CURVE_OUT_V[ 83] = 3.234161334;
    CURVE_IN_V[ 84] = 0.7309135764;  CURVE_OUT_V[ 84] = 3.231711639;
    CURVE_IN_V[ 85] = 0.7396149285;  CURVE_OUT_V[ 85] = 3.229229847;
    CURVE_IN_V[ 86] = 0.7483162806;  CURVE_OUT_V[ 86] = 3.226715762;
    CURVE_IN_V[ 87] = 0.7570176327;  CURVE_OUT_V[ 87] = 3.224169151;
    CURVE_IN_V[ 88] = 0.7657189848;  CURVE_OUT_V[ 88] = 3.22158973;
    CURVE_IN_V[ 89] = 0.7744203369;  CURVE_OUT_V[ 89] = 3.218977208;
    CURVE_IN_V[ 90] = 0.783121689;  CURVE_OUT_V[ 90] = 3.216331237;
    CURVE_IN_V[ 91] = 0.7918230411;  CURVE_OUT_V[ 91] = 3.213651448;
    CURVE_IN_V[ 92] = 0.8005243932;  CURVE_OUT_V[ 92] = 3.210937452;
    CURVE_IN_V[ 93] = 0.8092257453;  CURVE_OUT_V[ 93] = 3.20818882;
    CURVE_IN_V[ 94] = 0.8179270974;  CURVE_OUT_V[ 94] = 3.205405101;
    CURVE_IN_V[ 95] = 0.8266284495;  CURVE_OUT_V[ 95] = 3.202585838;
    CURVE_IN_V[ 96] = 0.8353298016;  CURVE_OUT_V[ 96] = 3.199730529;
    CURVE_IN_V[ 97] = 0.8440311537;  CURVE_OUT_V[ 97] = 3.19683865;
    CURVE_IN_V[ 98] = 0.8527325058;  CURVE_OUT_V[ 98] = 3.19390966;
    CURVE_IN_V[ 99] = 0.8614338579;  CURVE_OUT_V[ 99] = 3.190943006;
    CURVE_IN_V[100] = 0.87013521;  CURVE_OUT_V[100] = 3.187938088;
    CURVE_IN_V[101] = 0.8788365621;  CURVE_OUT_V[101] = 3.184894296;
    CURVE_IN_V[102] = 0.8875379142;  CURVE_OUT_V[102] = 3.181811003;
    CURVE_IN_V[103] = 0.8962392663;  CURVE_OUT_V[103] = 3.178687537;
    CURVE_IN_V[104] = 0.9049406184;  CURVE_OUT_V[104] = 3.175523221;
    CURVE_IN_V[105] = 0.9136419705;  CURVE_OUT_V[105] = 3.172317336;
    CURVE_IN_V[106] = 0.9223433226;  CURVE_OUT_V[106] = 3.169069146;
    CURVE_IN_V[107] = 0.9310446747;  CURVE_OUT_V[107] = 3.165777881;
    CURVE_IN_V[108] = 0.9397460268;  CURVE_OUT_V[108] = 3.16244275;
    CURVE_IN_V[109] = 0.9484473789;  CURVE_OUT_V[109] = 3.159062907;
    CURVE_IN_V[110] = 0.957148731;  CURVE_OUT_V[110] = 3.155637511;
    CURVE_IN_V[111] = 0.9658500831;  CURVE_OUT_V[111] = 3.152165656;
    CURVE_IN_V[112] = 0.9745514352;  CURVE_OUT_V[112] = 3.148646409;
    CURVE_IN_V[113] = 0.9832527873;  CURVE_OUT_V[113] = 3.145078808;
    CURVE_IN_V[114] = 0.9919541394;  CURVE_OUT_V[114] = 3.141461853;
    CURVE_IN_V[115] = 1.000655492;  CURVE_OUT_V[115] = 3.137794487;
    CURVE_IN_V[116] = 1.009356844;  CURVE_OUT_V[116] = 3.134075625;
    CURVE_IN_V[117] = 1.018058196;  CURVE_OUT_V[117] = 3.130304126;
    CURVE_IN_V[118] = 1.026759548;  CURVE_OUT_V[118] = 3.126478821;
    CURVE_IN_V[119] = 1.0354609;  CURVE_OUT_V[119] = 3.122598469;
    CURVE_IN_V[120] = 1.044162252;  CURVE_OUT_V[120] = 3.118661785;
    CURVE_IN_V[121] = 1.052863604;  CURVE_OUT_V[121] = 3.114667438;
    CURVE_IN_V[122] = 1.061564956;  CURVE_OUT_V[122] = 3.110614028;
    CURVE_IN_V[123] = 1.070266308;  CURVE_OUT_V[123] = 3.106500096;
    CURVE_IN_V[124] = 1.07896766;  CURVE_OUT_V[124] = 3.102324114;
    CURVE_IN_V[125] = 1.087669013;  CURVE_OUT_V[125] = 3.098084492;
    CURVE_IN_V[126] = 1.096370365;  CURVE_OUT_V[126] = 3.093779569;
    CURVE_IN_V[127] = 1.105071717;  CURVE_OUT_V[127] = 3.089407607;
    CURVE_IN_V[128] = 1.113773069;  CURVE_OUT_V[128] = 3.084966784;
    CURVE_IN_V[129] = 1.122474421;  CURVE_OUT_V[129] = 3.080455182;
    CURVE_IN_V[130] = 1.131175773;  CURVE_OUT_V[130] = 3.075870816;
    CURVE_IN_V[131] = 1.139877125;  CURVE_OUT_V[131] = 3.071211579;
    CURVE_IN_V[132] = 1.148578477;  CURVE_OUT_V[132] = 3.066475284;
    CURVE_IN_V[133] = 1.157279829;  CURVE_OUT_V[133] = 3.061659615;
    CURVE_IN_V[134] = 1.165981181;  CURVE_OUT_V[134] = 3.056762152;
    CURVE_IN_V[135] = 1.174682533;  CURVE_OUT_V[135] = 3.051780343;
    CURVE_IN_V[136] = 1.183383886;  CURVE_OUT_V[136] = 3.04671151;
    CURVE_IN_V[137] = 1.192085238;  CURVE_OUT_V[137] = 3.041552832;
    CURVE_IN_V[138] = 1.20078659;  CURVE_OUT_V[138] = 3.036301326;
    CURVE_IN_V[139] = 1.209487942;  CURVE_OUT_V[139] = 3.030953857;
    CURVE_IN_V[140] = 1.218189294;  CURVE_OUT_V[140] = 3.025507116;
    CURVE_IN_V[141] = 1.226890646;  CURVE_OUT_V[141] = 3.019957599;
    CURVE_IN_V[142] = 1.235591998;  CURVE_OUT_V[142] = 3.014301603;
    CURVE_IN_V[143] = 1.24429335;  CURVE_OUT_V[143] = 3.00853521;
    CURVE_IN_V[144] = 1.252994702;  CURVE_OUT_V[144] = 3.00265426;
    CURVE_IN_V[145] = 1.261696054;  CURVE_OUT_V[145] = 2.996654339;
    CURVE_IN_V[146] = 1.270397407;  CURVE_OUT_V[146] = 2.990530763;
    CURVE_IN_V[147] = 1.279098759;  CURVE_OUT_V[147] = 2.984278546;
    CURVE_IN_V[148] = 1.287800111;  CURVE_OUT_V[148] = 2.977892372;
    CURVE_IN_V[149] = 1.296501463;  CURVE_OUT_V[149] = 2.971366577;
    CURVE_IN_V[150] = 1.305202815;  CURVE_OUT_V[150] = 2.964695109;
    CURVE_IN_V[151] = 1.313904167;  CURVE_OUT_V[151] = 2.957871477;
    CURVE_IN_V[152] = 1.322605519;  CURVE_OUT_V[152] = 2.950888743;
    CURVE_IN_V[153] = 1.331306871;  CURVE_OUT_V[153] = 2.943739442;
    CURVE_IN_V[154] = 1.340008223;  CURVE_OUT_V[154] = 2.936415555;
    CURVE_IN_V[155] = 1.348709576;  CURVE_OUT_V[155] = 2.928908431;
    CURVE_IN_V[156] = 1.357410928;  CURVE_OUT_V[156] = 2.921208723;
    CURVE_IN_V[157] = 1.36611228;  CURVE_OUT_V[157] = 2.913306318;
    CURVE_IN_V[158] = 1.374813632;  CURVE_OUT_V[158] = 2.905190245;
    CURVE_IN_V[159] = 1.383514984;  CURVE_OUT_V[159] = 2.896848562;
    CURVE_IN_V[160] = 1.392216336;  CURVE_OUT_V[160] = 2.888268246;
    CURVE_IN_V[161] = 1.400917688;  CURVE_OUT_V[161] = 2.879435051;
    CURVE_IN_V[162] = 1.40961904;  CURVE_OUT_V[162] = 2.870333344;
    CURVE_IN_V[163] = 1.418320392;  CURVE_OUT_V[163] = 2.860945913;
    CURVE_IN_V[164] = 1.427021744;  CURVE_OUT_V[164] = 2.851253739;
    CURVE_IN_V[165] = 1.435723097;  CURVE_OUT_V[165] = 2.841235734;
    CURVE_IN_V[166] = 1.444424449;  CURVE_OUT_V[166] = 2.830868405;
    CURVE_IN_V[167] = 1.453125801;  CURVE_OUT_V[167] = 2.820125471;
    CURVE_IN_V[168] = 1.461827153;  CURVE_OUT_V[168] = 2.808977376;
    CURVE_IN_V[169] = 1.470528505;  CURVE_OUT_V[169] = 2.797390716;
    CURVE_IN_V[170] = 1.479229857;  CURVE_OUT_V[170] = 2.785327494;
    CURVE_IN_V[171] = 1.487931209;  CURVE_OUT_V[171] = 2.772744235;
    CURVE_IN_V[172] = 1.496632561;  CURVE_OUT_V[172] = 2.759590821;
    CURVE_IN_V[173] = 1.505333913;  CURVE_OUT_V[173] = 2.745809008;
    CURVE_IN_V[174] = 1.514035265;  CURVE_OUT_V[174] = 2.731330527;
    CURVE_IN_V[175] = 1.522736618;  CURVE_OUT_V[175] = 2.716074576;
    CURVE_IN_V[176] = 1.53143797;  CURVE_OUT_V[176] = 2.699944435;
    CURVE_IN_V[177] = 1.540139322;  CURVE_OUT_V[177] = 2.682822932;
    CURVE_IN_V[178] = 1.548840674;  CURVE_OUT_V[178] = 2.664566171;
    CURVE_IN_V[179] = 1.557542026;  CURVE_OUT_V[179] = 2.644994767;
    CURVE_IN_V[180] = 1.566243378;  CURVE_OUT_V[180] = 2.623881445;
    CURVE_IN_V[181] = 1.57494473;  CURVE_OUT_V[181] = 2.600933519;
    CURVE_IN_V[182] = 1.583646082;  CURVE_OUT_V[182] = 2.575768698;
    CURVE_IN_V[183] = 1.592347434;  CURVE_OUT_V[183] = 2.547884407;
    CURVE_IN_V[184] = 1.601048786;  CURVE_OUT_V[184] = 2.516629762;
    CURVE_IN_V[185] = 1.609750139;  CURVE_OUT_V[185] = 2.481215848;
    CURVE_IN_V[186] = 1.618451491;  CURVE_OUT_V[186] = 2.440845791;
    CURVE_IN_V[187] = 1.627152843;  CURVE_OUT_V[187] = 2.395018607;
    CURVE_IN_V[188] = 1.635854195;  CURVE_OUT_V[188] = 2.343810568;
    CURVE_IN_V[189] = 1.644555547;  CURVE_OUT_V[189] = 2.287798863;
    CURVE_IN_V[190] = 1.653256899;  CURVE_OUT_V[190] = 2.227717464;
    CURVE_IN_V[191] = 1.661958251;  CURVE_OUT_V[191] = 2.164227838;
    CURVE_IN_V[192] = 1.670659603;  CURVE_OUT_V[192] = 2.097891851;
    CURVE_IN_V[193] = 1.679360955;  CURVE_OUT_V[193] = 2.029211925;
    CURVE_IN_V[194] = 1.688062307;  CURVE_OUT_V[194] = 1.95866224;
    CURVE_IN_V[195] = 1.696763659;  CURVE_OUT_V[195] = 1.886703284;
    CURVE_IN_V[196] = 1.705465012;  CURVE_OUT_V[196] = 1.813787208;
    CURVE_IN_V[197] = 1.714166364;  CURVE_OUT_V[197] = 1.740359619;
    CURVE_IN_V[198] = 1.722867716;  CURVE_OUT_V[198] = 1.666860315;
    CURVE_IN_V[199] = 1.731569068;  CURVE_OUT_V[199] = 1.59372368;
    CURVE_IN_V[200] = 1.74027042;  CURVE_OUT_V[200] = 1.52137858;
    CURVE_IN_V[201] = 1.748971772;  CURVE_OUT_V[201] = 1.450247231;
    CURVE_IN_V[202] = 1.757673124;  CURVE_OUT_V[202] = 1.380742408;
    CURVE_IN_V[203] = 1.766374476;  CURVE_OUT_V[203] = 1.313262404;
    CURVE_IN_V[204] = 1.775075828;  CURVE_OUT_V[204] = 1.248183435;
    CURVE_IN_V[205] = 1.783777181;  CURVE_OUT_V[205] = 1.185849577;
    CURVE_IN_V[206] = 1.792478533;  CURVE_OUT_V[206] = 1.126560955;
    CURVE_IN_V[207] = 1.801179885;  CURVE_OUT_V[207] = 1.070561593;
    CURVE_IN_V[208] = 1.809881237;  CURVE_OUT_V[208] = 1.018028932;
    CURVE_IN_V[209] = 1.818582589;  CURVE_OUT_V[209] = 0.9690673528;
    CURVE_IN_V[210] = 1.827283941;  CURVE_OUT_V[210] = 0.9237075305;
    CURVE_IN_V[211] = 1.835985293;  CURVE_OUT_V[211] = 0.8819110811;
    CURVE_IN_V[212] = 1.844686645;  CURVE_OUT_V[212] = 0.8435756304;
    CURVE_IN_V[213] = 1.853387997;  CURVE_OUT_V[213] = 0.8085331264;
    CURVE_IN_V[214] = 1.862089349;  CURVE_OUT_V[214] = 0.7765436522;
    CURVE_IN_V[215] = 1.870790702;  CURVE_OUT_V[215] = 0.7473022056;
    CURVE_IN_V[216] = 1.879492054;  CURVE_OUT_V[216] = 0.7204699092;
    CURVE_IN_V[217] = 1.888193406;  CURVE_OUT_V[217] = 0.6957152384;
    CURVE_IN_V[218] = 1.896894758;  CURVE_OUT_V[218] = 0.672742848;
    CURVE_IN_V[219] = 1.90559611;  CURVE_OUT_V[219] = 0.6513035412;
    CURVE_IN_V[220] = 1.914297462;  CURVE_OUT_V[220] = 0.6311920669;
    CURVE_IN_V[221] = 1.922998814;  CURVE_OUT_V[221] = 0.6122403611;
    CURVE_IN_V[222] = 1.931700166;  CURVE_OUT_V[222] = 0.594310337;
    CURVE_IN_V[223] = 1.940401518;  CURVE_OUT_V[223] = 0.5772876757;
    CURVE_IN_V[224] = 1.94910287;  CURVE_OUT_V[224] = 0.5610768716;
    CURVE_IN_V[225] = 1.957804223;  CURVE_OUT_V[225] = 0.5455973908;
    CURVE_IN_V[226] = 1.966505575;  CURVE_OUT_V[226] = 0.530780713;
    CURVE_IN_V[227] = 1.975206927;  CURVE_OUT_V[227] = 0.5165680463;
    CURVE_IN_V[228] = 1.983908279;  CURVE_OUT_V[228] = 0.5029085529;
    CURVE_IN_V[229] = 1.992609631;  CURVE_OUT_V[229] = 0.4897579589;
    CURVE_IN_V[230] = 2.001310983;  CURVE_OUT_V[230] = 0.4770774535;
    CURVE_IN_V[231] = 2.010012335;  CURVE_OUT_V[231] = 0.4648328124;
    CURVE_IN_V[232] = 2.018713687;  CURVE_OUT_V[232] = 0.452993688;
    CURVE_IN_V[233] = 2.027415039;  CURVE_OUT_V[233] = 0.4415330357;
    CURVE_IN_V[234] = 2.036116391;  CURVE_OUT_V[234] = 0.4304266427;
    CURVE_IN_V[235] = 2.044817743;  CURVE_OUT_V[235] = 0.4196527393;
    CURVE_IN_V[236] = 2.053519096;  CURVE_OUT_V[236] = 0.4091916748;
    CURVE_IN_V[237] = 2.062220448;  CURVE_OUT_V[237] = 0.399025647;
    CURVE_IN_V[238] = 2.0709218;  CURVE_OUT_V[238] = 0.3891384728;
    CURVE_IN_V[239] = 2.079623152;  CURVE_OUT_V[239] = 0.3795153963;
    CURVE_IN_V[240] = 2.088324504;  CURVE_OUT_V[240] = 0.3701429234;
    CURVE_IN_V[241] = 2.097025856;  CURVE_OUT_V[241] = 0.3610086797;
    CURVE_IN_V[242] = 2.105727208;  CURVE_OUT_V[242] = 0.3521012887;
    CURVE_IN_V[243] = 2.11442856;  CURVE_OUT_V[243] = 0.3434102679;
    CURVE_IN_V[244] = 2.123129912;  CURVE_OUT_V[244] = 0.3349259355;
    CURVE_IN_V[245] = 2.131831265;  CURVE_OUT_V[245] = 0.3266393321;
    CURVE_IN_V[246] = 2.140532617;  CURVE_OUT_V[246] = 0.3185421485;
    CURVE_IN_V[247] = 2.149233969;  CURVE_OUT_V[247] = 0.3106266671;
    CURVE_IN_V[248] = 2.157935321;  CURVE_OUT_V[248] = 0.3028857062;
    CURVE_IN_V[249] = 2.166636673;  CURVE_OUT_V[249] = 0.2953125704;
    CURVE_IN_V[250] = 2.175338025;  CURVE_OUT_V[250] = 0.2879010097;
    CURVE_IN_V[251] = 2.184039377;  CURVE_OUT_V[251] = 0.2806451829;
    CURVE_IN_V[252] = 2.192740729;  CURVE_OUT_V[252] = 0.2735396202;
    CURVE_IN_V[253] = 2.201442081;  CURVE_OUT_V[253] = 0.2665791943;
    CURVE_IN_V[254] = 2.210143433;  CURVE_OUT_V[254] = 0.2597590956;
    CURVE_IN_V[255] = 2.218844785;  CURVE_OUT_V[255] = 0.2530748045;
    CURVE_IN_V[256] = 2.227546138;  CURVE_OUT_V[256] = 0.246522069;
    CURVE_IN_V[257] = 2.23624749;  CURVE_OUT_V[257] = 0.2400968875;
    CURVE_IN_V[258] = 2.244948842;  CURVE_OUT_V[258] = 0.2337954902;
    CURVE_IN_V[259] = 2.253650194;  CURVE_OUT_V[259] = 0.2276143209;
    CURVE_IN_V[260] = 2.262351546;  CURVE_OUT_V[260] = 0.2215500236;
    CURVE_IN_V[261] = 2.271052898;  CURVE_OUT_V[261] = 0.2155994294;
    CURVE_IN_V[262] = 2.27975425;  CURVE_OUT_V[262] = 0.2097595452;
    CURVE_IN_V[263] = 2.288455602;  CURVE_OUT_V[263] = 0.2040275424;
    CURVE_IN_V[264] = 2.297156954;  CURVE_OUT_V[264] = 0.1984007485;
    CURVE_IN_V[265] = 2.305858307;  CURVE_OUT_V[265] = 0.1928766392;
    CURVE_IN_V[266] = 2.314559659;  CURVE_OUT_V[266] = 0.1874528359;
    CURVE_IN_V[267] = 2.323261011;  CURVE_OUT_V[267] = 0.1821271026;
    CURVE_IN_V[268] = 2.331962363;  CURVE_OUT_V[268] = 0.176897351;
    CURVE_IN_V[269] = 2.340663715;  CURVE_OUT_V[269] = 0.1717616534;
    CURVE_IN_V[270] = 2.349365067;  CURVE_OUT_V[270] = 0.1667182775;
    CURVE_IN_V[271] = 2.358066419;  CURVE_OUT_V[271] = 0.1617657527;
    CURVE_IN_V[272] = 2.366767771;  CURVE_OUT_V[272] = 0.156902992;
    CURVE_IN_V[273] = 2.375469123;  CURVE_OUT_V[273] = 0.1521294479;
    CURVE_IN_V[274] = 2.384170475;  CURVE_OUT_V[274] = 0.1474450693;
    CURVE_IN_V[275] = 2.392871828;  CURVE_OUT_V[275] = 0.1428495636;
    CURVE_IN_V[276] = 2.40157318;  CURVE_OUT_V[276] = 0.1383412193;
    CURVE_IN_V[277] = 2.410274532;  CURVE_OUT_V[277] = 0.133916896;
    CURVE_IN_V[278] = 2.418975884;  CURVE_OUT_V[278] = 0.129573332;
    CURVE_IN_V[279] = 2.427677236;  CURVE_OUT_V[279] = 0.1253079508;
    CURVE_IN_V[280] = 2.436378588;  CURVE_OUT_V[280] = 0.1211188189;
    CURVE_IN_V[281] = 2.44507994;  CURVE_OUT_V[281] = 0.1170044134;
    CURVE_IN_V[282] = 2.453781292;  CURVE_OUT_V[282] = 0.1129634626;
    CURVE_IN_V[283] = 2.462482644;  CURVE_OUT_V[283] = 0.1089948581;
    CURVE_IN_V[284] = 2.471183996;  CURVE_OUT_V[284] = 0.1050976079;
    CURVE_IN_V[285] = 2.479885349;  CURVE_OUT_V[285] = 0.1012708128;
    CURVE_IN_V[286] = 2.488586701;  CURVE_OUT_V[286] = 0.0975136534;
    CURVE_IN_V[287] = 2.497288053;  CURVE_OUT_V[287] = 0.09382538474;
    CURVE_IN_V[288] = 2.505989405;  CURVE_OUT_V[288] = 0.09020533009;
    CURVE_IN_V[289] = 2.514690757;  CURVE_OUT_V[289] = 0.08665288181;
    CURVE_IN_V[290] = 2.523392109;  CURVE_OUT_V[290] = 0.0831675007;
    CURVE_IN_V[291] = 2.532093461;  CURVE_OUT_V[291] = 0.07974871739;
    CURVE_IN_V[292] = 2.540794813;  CURVE_OUT_V[292] = 0.07639613484;
    CURVE_IN_V[293] = 2.549496165;  CURVE_OUT_V[293] = 0.07310943089;
    CURVE_IN_V[294] = 2.558197517;  CURVE_OUT_V[294] = 0.06988836186;
    CURVE_IN_V[295] = 2.56689887;  CURVE_OUT_V[295] = 0.06673276687;
    CURVE_IN_V[296] = 2.575600222;  CURVE_OUT_V[296] = 0.06364257218;
    CURVE_IN_V[297] = 2.584301574;  CURVE_OUT_V[297] = 0.06061779629;
    CURVE_IN_V[298] = 2.593002926;  CURVE_OUT_V[298] = 0.05765855564;
    CURVE_IN_V[299] = 2.601704278;  CURVE_OUT_V[299] = 0.05476507002;
    CURVE_IN_V[300] = 2.61040563;  CURVE_OUT_V[300] = 0.05193766832;
    CURVE_IN_V[301] = 2.619106982;  CURVE_OUT_V[301] = 0.04917679432;
    CURVE_IN_V[302] = 2.627808334;  CURVE_OUT_V[302] = 0.0464830121;
    CURVE_IN_V[303] = 2.636509686;  CURVE_OUT_V[303] = 0.04385701052;
    CURVE_IN_V[304] = 2.645211038;  CURVE_OUT_V[304] = 0.04129960713;
    CURVE_IN_V[305] = 2.65391239;  CURVE_OUT_V[305] = 0.03881175065;
    CURVE_IN_V[306] = 2.662613743;  CURVE_OUT_V[306] = 0.03639452116;
    CURVE_IN_V[307] = 2.671315095;  CURVE_OUT_V[307] = 0.03404912833;
    CURVE_IN_V[308] = 2.680016447;  CURVE_OUT_V[308] = 0.03177690633;
    CURVE_IN_V[309] = 2.688717799;  CURVE_OUT_V[309] = 0.02957930455;
    CURVE_IN_V[310] = 2.697419151;  CURVE_OUT_V[310] = 0.02745787415;
    CURVE_IN_V[311] = 2.706120503;  CURVE_OUT_V[311] = 0.02541424936;
    CURVE_IN_V[312] = 2.714821855;  CURVE_OUT_V[312] = 0.02345012221;
    CURVE_IN_V[313] = 2.723523207;  CURVE_OUT_V[313] = 0.02156721077;
    CURVE_IN_V[314] = 2.732224559;  CURVE_OUT_V[314] = 0.01976722026;
    CURVE_IN_V[315] = 2.740925912;  CURVE_OUT_V[315] = 0.01805179696;
    CURVE_IN_V[316] = 2.749627264;  CURVE_OUT_V[316] = 0.01642247398;
    CURVE_IN_V[317] = 2.758328616;  CURVE_OUT_V[317] = 0.01488061177;
    CURVE_IN_V[318] = 2.767029968;  CURVE_OUT_V[318] = 0.01342733197;
    CURVE_IN_V[319] = 2.77573132;  CURVE_OUT_V[319] = 0.01206344826;
    CURVE_IN_V[320] = 2.784432672;  CURVE_OUT_V[320] = 0.01078939641;
    CURVE_IN_V[321] = 2.793134024;  CURVE_OUT_V[321] = 0.009605165976;
    CURVE_IN_V[322] = 2.801835376;  CURVE_OUT_V[322] = 0.008510238199;
    CURVE_IN_V[323] = 2.810536728;  CURVE_OUT_V[323] = 0.007503534372;
    CURVE_IN_V[324] = 2.81923808;  CURVE_OUT_V[324] = 0.006583378276;
    CURVE_IN_V[325] = 2.827939433;  CURVE_OUT_V[325] = 0.005747477221;
    CURVE_IN_V[326] = 2.836640785;  CURVE_OUT_V[326] = 0.004992924832;
    CURVE_IN_V[327] = 2.845342137;  CURVE_OUT_V[327] = 0.004316227649;
    CURVE_IN_V[328] = 2.854043489;  CURVE_OUT_V[328] = 0.003713356032;
    CURVE_IN_V[329] = 2.862744841;  CURVE_OUT_V[329] = 0.003179818194;
    CURVE_IN_V[330] = 2.871446193;  CURVE_OUT_V[330] = 0.002710754091;
    CURVE_IN_V[331] = 2.880147545;  CURVE_OUT_V[331] = 0.002301044131;
    CURVE_IN_V[332] = 2.888848897;  CURVE_OUT_V[332] = 0.00194542644;
    CURVE_IN_V[333] = 2.897550249;  CURVE_OUT_V[333] = 0.001638615525;
    CURVE_IN_V[334] = 2.906251601;  CURVE_OUT_V[334] = 0.001375415193;
    CURVE_IN_V[335] = 2.914952954;  CURVE_OUT_V[335] = 0.001150819293;
    CURVE_IN_V[336] = 2.923654306;  CURVE_OUT_V[336] = 0.0009600953152;
    CURVE_IN_V[337] = 2.932355658;  CURVE_OUT_V[337] = 0.0007988476766;
    CURVE_IN_V[338] = 2.94105701;  CURVE_OUT_V[338] = 0.0006630595869;
    CURVE_IN_V[339] = 2.949758362;  CURVE_OUT_V[339] = 0.0005491143058;
    CURVE_IN_V[340] = 2.958459714;  CURVE_OUT_V[340] = 0.0004537981611;
    CURVE_IN_V[341] = 2.967161066;  CURVE_OUT_V[341] = 0.0003742887183;
    CURVE_IN_V[342] = 2.975862418;  CURVE_OUT_V[342] = 0.0003081319467;
    CURVE_IN_V[343] = 2.98456377;  CURVE_OUT_V[343] = 0.0002532122032;
    CURVE_IN_V[344] = 2.993265122;  CURVE_OUT_V[344] = 0.0002077183906;
    CURVE_IN_V[345] = 3.001966475;  CURVE_OUT_V[345] = 0.0001701090248;
    CURVE_IN_V[346] = 3.010667827;  CURVE_OUT_V[346] = 0.0001390782023;
    CURVE_IN_V[347] = 3.019369179;  CURVE_OUT_V[347] = 0.0001135237672;
    CURVE_IN_V[348] = 3.028070531;  CURVE_OUT_V[348] = 9.251841161e-05;
    CURVE_IN_V[349] = 3.036771883;  CURVE_OUT_V[349] = 7.528400762e-05;
    CURVE_IN_V[350] = 3.045473235;  CURVE_OUT_V[350] = 6.116914542e-05;
    CURVE_IN_V[351] = 3.054174587;  CURVE_OUT_V[351] = 4.962970352e-05;
    CURVE_IN_V[352] = 3.062875939;  CURVE_OUT_V[352] = 4.021215733e-05;
    CURVE_IN_V[353] = 3.071577291;  CURVE_OUT_V[353] = 3.253931171e-05;
    CURVE_IN_V[354] = 3.080278643;  CURVE_OUT_V[354] = 2.629814373e-05;
    CURVE_IN_V[355] = 3.088979995;  CURVE_OUT_V[355] = 2.122946675e-05;
    CURVE_IN_V[356] = 3.097681348;  CURVE_OUT_V[356] = 1.711915862e-05;
    CURVE_IN_V[357] = 3.1063827;  CURVE_OUT_V[357] = 1.379073007e-05;
    CURVE_IN_V[358] = 3.115084052;  CURVE_OUT_V[358] = 1.109904148e-05;
    CURVE_IN_V[359] = 3.123785404;  CURVE_OUT_V[359] = 8.925000828e-06;
    CURVE_IN_V[360] = 3.132486756;  CURVE_OUT_V[360] = 7.171102281e-06;
    CURVE_IN_V[361] = 3.141188108;  CURVE_OUT_V[361] = 5.757680969e-06;
    CURVE_IN_V[362] = 3.14988946;  CURVE_OUT_V[362] = 4.619779381e-06;
    CURVE_IN_V[363] = 3.158590812;  CURVE_OUT_V[363] = 3.704533064e-06;
    CURVE_IN_V[364] = 3.167292164;  CURVE_OUT_V[364] = 2.968996355e-06;
    CURVE_IN_V[365] = 3.175993517;  CURVE_OUT_V[365] = 2.378339911e-06;
    CURVE_IN_V[366] = 3.184694869;  CURVE_OUT_V[366] = 1.904360898e-06;
    CURVE_IN_V[367] = 3.193396221;  CURVE_OUT_V[367] = 1.524255261e-06;
    CURVE_IN_V[368] = 3.202097573;  CURVE_OUT_V[368] = 1.219608819e-06;
    CURVE_IN_V[369] = 3.210798925;  CURVE_OUT_V[369] = 9.755704117e-07;
    CURVE_IN_V[370] = 3.219500277;  CURVE_OUT_V[370] = 7.801759041e-07;
    CURVE_IN_V[371] = 3.228201629;  CURVE_OUT_V[371] = 6.237968081e-07;
    CURVE_IN_V[372] = 3.236902981;  CURVE_OUT_V[372] = 4.986915354e-07;
    CURVE_IN_V[373] = 3.245604333;  CURVE_OUT_V[373] = 3.986408919e-07;
    CURVE_IN_V[374] = 3.254305685;  CURVE_OUT_V[374] = 3.186525251e-07;
    CURVE_IN_V[375] = 3.263007037;  CURVE_OUT_V[375] = 2.5472169e-07;
    CURVE_IN_V[376] = 3.27170839;  CURVE_OUT_V[376] = 2.036378933e-07;
    CURVE_IN_V[377] = 3.280409742;  CURVE_OUT_V[377] = 1.628288252e-07;
    CURVE_IN_V[378] = 3.289111094;  CURVE_OUT_V[378] = 1.302345534e-07;
    CURVE_IN_V[379] = 3.297812446;  CURVE_OUT_V[379] = 1.042062162e-07;
    CURVE_IN_V[380] = 3.306513798;  CURVE_OUT_V[380] = 8.342454018e-08;
    CURVE_IN_V[381] = 3.31521515;  CURVE_OUT_V[381] = 6.683434598e-08;
    CURVE_IN_V[382] = 3.323916502;  CURVE_OUT_V[382] = 5.359196445e-08;
    CURVE_IN_V[383] = 3.332617854;  CURVE_OUT_V[383] = 4.302304008e-08;
    CURVE_IN_V[384] = 3.341319206;  CURVE_OUT_V[384] = 3.458869543e-08;
    CURVE_IN_V[385] = 3.350020559;  CURVE_OUT_V[385] = 2.785841717e-08;
    CURVE_IN_V[386] = 3.358721911;  CURVE_OUT_V[386] = 2.24883377e-08;
    CURVE_IN_V[387] = 3.367423263;  CURVE_OUT_V[387] = 1.82038497e-08;
    CURVE_IN_V[388] = 3.376124615;  CURVE_OUT_V[388] = 1.47856939e-08;
    CURVE_IN_V[389] = 3.384825967;  CURVE_OUT_V[389] = 1.205882907e-08;
    CURVE_IN_V[390] = 3.393527319;  CURVE_OUT_V[390] = 9.883535412e-09;
    CURVE_IN_V[391] = 3.402228671;  CURVE_OUT_V[391] = 8.148298371e-09;
    CURVE_IN_V[392] = 3.410930023;  CURVE_OUT_V[392] = 6.764126585e-09;
    CURVE_IN_V[393] = 3.419631375;  CURVE_OUT_V[393] = 5.660008014e-09;
    CURVE_IN_V[394] = 3.428332727;  CURVE_OUT_V[394] = 4.779283461e-09;
    CURVE_IN_V[395] = 3.43703408;  CURVE_OUT_V[395] = 4.076748573e-09;
    CURVE_IN_V[396] = 3.445735432;  CURVE_OUT_V[396] = 3.516340413e-09;
    CURVE_IN_V[397] = 3.454436784;  CURVE_OUT_V[397] = 3.069290988e-09;
    CURVE_IN_V[398] = 3.463138136;  CURVE_OUT_V[398] = 2.712652028e-09;
    CURVE_IN_V[399] = 3.471839488;  CURVE_OUT_V[399] = 2.428119563e-09;
    CURVE_IN_V[400] = 3.48054084;  CURVE_OUT_V[400] = 2.20109369e-09;
    curve_loaded = 1'b1;
  endfunction


  // Pin capacitance of in_v, published on in_c with a pin count of 1 (see NOTE 16).
  localparam real C_PIN_IN = 2.404037962e-14;  // F, measured (see NOTE 16)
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
//         199.8 fF, is the load on net aout at instance ro_vco/xinv12 of the
//         parent netlist: explicit capacitance 200 fF (cout 200 fF). It was
//         measured in ngspice with those cards alone on the node, the node
//         driven rail to rail and back by a ramp of 208.7 ps 10%-90%, as
//         (charge in on the rise - charge in on the fall) / (2 x swing),
//         which cancels static conduction. Override per instance, e.g.
//         #(.C_LOAD_F(3.996e-13)) for twice the default; 0.0 is the block's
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
//         slew that differs from C_LOAD_F's by more than LOAD_ALLOW_S, 7.87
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
//         (1016 ps, the longest edge in the table). The DC transfer is
//         therefore the measured one, while an input ramping toward the
//         threshold keeps postponing the update and the output does not move
//         ahead of its delay.
//
// NOTE 9. Load axis. Measured at 0 fF, 99.9 fF, 199.8 fF, 399.6 fF, 799.2 fF,
//         that is 0, 0.5, 1, 2, 4 times the default: zero is the unloaded
//         deck, and 0.5x to 4x spans a factor of 8 around the default for an
//         instance whose fan-out differs from the one measured. Between
//         points delay and time constant are interpolated linearly in load:
//         predicting each interior point from its neighbours, the worst error
//         is 7.87 ps linear in load and 73 ps linear in log(load). Outside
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
// NOTE 16. Pin capacitance of in: 24.04 fF. Measured in ngspice on the block
//          alone at instance ro_vco/xinv12 of the parent netlist, its
//          supplies at their DC levels, the pin driven 2.201e-09 V to 3.3 V
//          and back by a ramp of 208.7 ps 10%-90%, as (charge in on the rise
//          - charge in on the fall) / (2 x swing), which cancels static
//          conduction (residual 0.26% of the capacitive charge). The block's
//          own output is at the load the parent puts on it (ro_vco/aout 199.8
//          fF): the Miller charge through the gate-drain capacitance depends
//          on how far the output moves during the input ramp.
//
// NOTE 17. Superposition. No receiver on aout publishes a pin capacitance, so
//          the load net carries only what a composition publishes and
//          C_LOAD_F stays the load.
