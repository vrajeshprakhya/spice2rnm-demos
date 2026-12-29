`timescale 1fs/1fs
// inv2: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 192.5 ps rising, 223.5 ps falling), 0.5x..2x.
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
  localparam real V_THRESHOLD = 1.724865689;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999948;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 2.17499439e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999741;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.785344;  // V, 10%-90% of the characterized input range, 0.0..3.48168 V

  // Edge timing by input slew (see NOTE 6)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real MAX_EDGE_ERR    = 0.005;            // stated max fractional deviation from exponential
  localparam real ACTUAL_EDGE_ERR = 0.004768126259;   // generation-time worst fractional deviation
  localparam real T_JOIN_S        = 5.588487282e-10;  // s, longest input-event gap read as one ramp (see NOTE 7)
  localparam real T_QUIET_S       = 1.013432414e-09;  // s, settle delay for a change that does not cross (see NOTE 8)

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
  localparam real LOAD_ALLOW_S     = 7.850218102e-12;  // s, the load axis's worst interpolation error
  localparam bit  LOAD_LOG_INTERP  = 1'b0;             // the load axis is interpolated in log(load)

  // Slew x load tables, set by their initializers and never written (see NOTE 10)
  real SLEW_S [0:N_SLEW-1] = '{9.623949049e-11, 1.412898779e-10, 2.074286708e-10, 3.045275014e-10, 4.470789825e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 9.99e-14, 1.998e-13, 3.996e-13, 7.992e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.586150067e-11, 4.083405965e-11, 4.643803351e-11, 5.268419335e-11, 5.955383987e-11},
    '{7.878913133e-11, 8.959873081e-11, 1.035426736e-10, 1.201043311e-10, 1.391846469e-10},
    '{1.176169248e-10, 1.278611854e-10, 1.435900177e-10, 1.660888015e-10, 1.931260621e-10},
    '{1.958076726e-10, 2.05519655e-10, 2.203680015e-10, 2.43086228e-10, 2.777153463e-10},
    '{3.526336049e-10, 3.619307774e-10, 3.760114459e-10, 3.974263416e-10, 4.300838421e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.437493893e-11, 4.821486645e-11, 5.315141305e-11, 5.906819166e-11, 6.583782337e-11},
    '{1.126731821e-10, 1.191600227e-10, 1.298538039e-10, 1.427082466e-10, 1.585999426e-10},
    '{1.797355569e-10, 1.854193052e-10, 1.948871755e-10, 2.103961469e-10, 2.321549515e-10},
    '{3.14150664e-10, 3.191805644e-10, 3.274126622e-10, 3.409074805e-10, 3.628841108e-10},
    '{5.830763801e-10, 5.876703124e-10, 5.949607113e-10, 6.066706312e-10, 6.256223141e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.471623601e-11, 3.106246539e-11, 3.992275784e-11, 5.187751739e-11, 6.798464646e-11},
    '{5.789419398e-11, 6.234531411e-11, 7.13348397e-11, 8.666093326e-11, 1.081416605e-10},
    '{9.780883477e-11, 9.943355222e-11, 1.048057924e-10, 1.165498157e-10, 1.38158855e-10},
    '{1.812233074e-10, 1.812235166e-10, 1.819539557e-10, 1.874127569e-10, 2.014567801e-10},
    '{3.480523154e-10, 3.480522829e-10, 3.480525911e-10, 3.480529262e-10, 3.516032844e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.031043556e-11, 3.535461925e-11, 4.257542865e-11, 5.335986422e-11, 6.844387027e-11},
    '{9.2762172e-11, 9.552656009e-11, 1.016044744e-10, 1.128811217e-10, 1.304152779e-10},
    '{1.61870871e-10, 1.619012087e-10, 1.648542597e-10, 1.725164958e-10, 1.875449344e-10},
    '{3.005974857e-10, 3.005975697e-10, 3.005980433e-10, 3.02315985e-10, 3.108831666e-10},
    '{5.780508552e-10, 5.780509082e-10, 5.780511134e-10, 5.780514493e-10, 5.780905871e-10}};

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
  localparam real DOMAIN_HI  = 3.48168;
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
    CURVE_IN_V[  1] = 0.0087042;  CURVE_OUT_V[  1] = 3.29999936;
    CURVE_IN_V[  2] = 0.0174084;  CURVE_OUT_V[  2] = 3.2999992;
    CURVE_IN_V[  3] = 0.0261126;  CURVE_OUT_V[  3] = 3.29999901;
    CURVE_IN_V[  4] = 0.0348168;  CURVE_OUT_V[  4] = 3.29999877;
    CURVE_IN_V[  5] = 0.043521;  CURVE_OUT_V[  5] = 3.29999847;
    CURVE_IN_V[  6] = 0.0522252;  CURVE_OUT_V[  6] = 3.29999811;
    CURVE_IN_V[  7] = 0.0609294;  CURVE_OUT_V[  7] = 3.29999765;
    CURVE_IN_V[  8] = 0.0696336;  CURVE_OUT_V[  8] = 3.29999709;
    CURVE_IN_V[  9] = 0.0783378;  CURVE_OUT_V[  9] = 3.29999639;
    CURVE_IN_V[ 10] = 0.087042;  CURVE_OUT_V[ 10] = 3.29999553;
    CURVE_IN_V[ 11] = 0.0957462;  CURVE_OUT_V[ 11] = 3.29999447;
    CURVE_IN_V[ 12] = 0.1044504;  CURVE_OUT_V[ 12] = 3.29999315;
    CURVE_IN_V[ 13] = 0.1131546;  CURVE_OUT_V[ 13] = 3.29999154;
    CURVE_IN_V[ 14] = 0.1218588;  CURVE_OUT_V[ 14] = 3.29998954;
    CURVE_IN_V[ 15] = 0.130563;  CURVE_OUT_V[ 15] = 3.29998709;
    CURVE_IN_V[ 16] = 0.1392672;  CURVE_OUT_V[ 16] = 3.29998407;
    CURVE_IN_V[ 17] = 0.1479714;  CURVE_OUT_V[ 17] = 3.29998037;
    CURVE_IN_V[ 18] = 0.1566756;  CURVE_OUT_V[ 18] = 3.29997583;
    CURVE_IN_V[ 19] = 0.1653798;  CURVE_OUT_V[ 19] = 3.29997027;
    CURVE_IN_V[ 20] = 0.174084;  CURVE_OUT_V[ 20] = 3.29996346;
    CURVE_IN_V[ 21] = 0.1827882;  CURVE_OUT_V[ 21] = 3.29995516;
    CURVE_IN_V[ 22] = 0.1914924;  CURVE_OUT_V[ 22] = 3.29994504;
    CURVE_IN_V[ 23] = 0.2001966;  CURVE_OUT_V[ 23] = 3.29993271;
    CURVE_IN_V[ 24] = 0.2089008;  CURVE_OUT_V[ 24] = 3.29991775;
    CURVE_IN_V[ 25] = 0.217605;  CURVE_OUT_V[ 25] = 3.29989959;
    CURVE_IN_V[ 26] = 0.2263092;  CURVE_OUT_V[ 26] = 3.29987762;
    CURVE_IN_V[ 27] = 0.2350134;  CURVE_OUT_V[ 27] = 3.29985107;
    CURVE_IN_V[ 28] = 0.2437176;  CURVE_OUT_V[ 28] = 3.29981906;
    CURVE_IN_V[ 29] = 0.2524218;  CURVE_OUT_V[ 29] = 3.29978053;
    CURVE_IN_V[ 30] = 0.261126;  CURVE_OUT_V[ 30] = 3.29973427;
    CURVE_IN_V[ 31] = 0.2698302;  CURVE_OUT_V[ 31] = 3.29967883;
    CURVE_IN_V[ 32] = 0.2785344;  CURVE_OUT_V[ 32] = 3.29961255;
    CURVE_IN_V[ 33] = 0.2872386;  CURVE_OUT_V[ 33] = 3.29953351;
    CURVE_IN_V[ 34] = 0.2959428;  CURVE_OUT_V[ 34] = 3.29943948;
    CURVE_IN_V[ 35] = 0.304647;  CURVE_OUT_V[ 35] = 3.29932794;
    CURVE_IN_V[ 36] = 0.3133512;  CURVE_OUT_V[ 36] = 3.29919605;
    CURVE_IN_V[ 37] = 0.3220554;  CURVE_OUT_V[ 37] = 3.29904062;
    CURVE_IN_V[ 38] = 0.3307596;  CURVE_OUT_V[ 38] = 3.29885815;
    CURVE_IN_V[ 39] = 0.3394638;  CURVE_OUT_V[ 39] = 3.29864482;
    CURVE_IN_V[ 40] = 0.348168;  CURVE_OUT_V[ 40] = 3.29839653;
    CURVE_IN_V[ 41] = 0.3568722;  CURVE_OUT_V[ 41] = 3.298109;
    CURVE_IN_V[ 42] = 0.3655764;  CURVE_OUT_V[ 42] = 3.29777777;
    CURVE_IN_V[ 43] = 0.3742806;  CURVE_OUT_V[ 43] = 3.29739838;
    CURVE_IN_V[ 44] = 0.3829848;  CURVE_OUT_V[ 44] = 3.2969664;
    CURVE_IN_V[ 45] = 0.391689;  CURVE_OUT_V[ 45] = 3.29647759;
    CURVE_IN_V[ 46] = 0.4003932;  CURVE_OUT_V[ 46] = 3.29592801;
    CURVE_IN_V[ 47] = 0.4090974;  CURVE_OUT_V[ 47] = 3.2953141;
    CURVE_IN_V[ 48] = 0.4178016;  CURVE_OUT_V[ 48] = 3.29463283;
    CURVE_IN_V[ 49] = 0.4265058;  CURVE_OUT_V[ 49] = 3.29388173;
    CURVE_IN_V[ 50] = 0.43521;  CURVE_OUT_V[ 50] = 3.29305896;
    CURVE_IN_V[ 51] = 0.4439142;  CURVE_OUT_V[ 51] = 3.29216335;
    CURVE_IN_V[ 52] = 0.4526184;  CURVE_OUT_V[ 52] = 3.29119437;
    CURVE_IN_V[ 53] = 0.4613226;  CURVE_OUT_V[ 53] = 3.29015213;
    CURVE_IN_V[ 54] = 0.4700268;  CURVE_OUT_V[ 54] = 3.28903732;
    CURVE_IN_V[ 55] = 0.478731;  CURVE_OUT_V[ 55] = 3.28785115;
    CURVE_IN_V[ 56] = 0.4874352;  CURVE_OUT_V[ 56] = 3.28659527;
    CURVE_IN_V[ 57] = 0.4961394;  CURVE_OUT_V[ 57] = 3.2852717;
    CURVE_IN_V[ 58] = 0.5048436;  CURVE_OUT_V[ 58] = 3.28388272;
    CURVE_IN_V[ 59] = 0.5135478;  CURVE_OUT_V[ 59] = 3.28243081;
    CURVE_IN_V[ 60] = 0.522252;  CURVE_OUT_V[ 60] = 3.28091857;
    CURVE_IN_V[ 61] = 0.5309562;  CURVE_OUT_V[ 61] = 3.27934863;
    CURVE_IN_V[ 62] = 0.5396604;  CURVE_OUT_V[ 62] = 3.27772362;
    CURVE_IN_V[ 63] = 0.5483646;  CURVE_OUT_V[ 63] = 3.27604611;
    CURVE_IN_V[ 64] = 0.5570688;  CURVE_OUT_V[ 64] = 3.27431856;
    CURVE_IN_V[ 65] = 0.565773;  CURVE_OUT_V[ 65] = 3.27254329;
    CURVE_IN_V[ 66] = 0.5744772;  CURVE_OUT_V[ 66] = 3.27072248;
    CURVE_IN_V[ 67] = 0.5831814;  CURVE_OUT_V[ 67] = 3.26885812;
    CURVE_IN_V[ 68] = 0.5918856;  CURVE_OUT_V[ 68] = 3.26695205;
    CURVE_IN_V[ 69] = 0.6005898;  CURVE_OUT_V[ 69] = 3.2650059;
    CURVE_IN_V[ 70] = 0.609294;  CURVE_OUT_V[ 70] = 3.26302115;
    CURVE_IN_V[ 71] = 0.6179982;  CURVE_OUT_V[ 71] = 3.26099908;
    CURVE_IN_V[ 72] = 0.6267024;  CURVE_OUT_V[ 72] = 3.25894082;
    CURVE_IN_V[ 73] = 0.6354066;  CURVE_OUT_V[ 73] = 3.25684735;
    CURVE_IN_V[ 74] = 0.6441108;  CURVE_OUT_V[ 74] = 3.25471948;
    CURVE_IN_V[ 75] = 0.652815;  CURVE_OUT_V[ 75] = 3.25255791;
    CURVE_IN_V[ 76] = 0.6615192;  CURVE_OUT_V[ 76] = 3.25036319;
    CURVE_IN_V[ 77] = 0.6702234;  CURVE_OUT_V[ 77] = 3.24813578;
    CURVE_IN_V[ 78] = 0.6789276;  CURVE_OUT_V[ 78] = 3.24587601;
    CURVE_IN_V[ 79] = 0.6876318;  CURVE_OUT_V[ 79] = 3.24358415;
    CURVE_IN_V[ 80] = 0.696336;  CURVE_OUT_V[ 80] = 3.24126034;
    CURVE_IN_V[ 81] = 0.7050402;  CURVE_OUT_V[ 81] = 3.23890469;
    CURVE_IN_V[ 82] = 0.7137444;  CURVE_OUT_V[ 82] = 3.2365172;
    CURVE_IN_V[ 83] = 0.7224486;  CURVE_OUT_V[ 83] = 3.23409785;
    CURVE_IN_V[ 84] = 0.7311528;  CURVE_OUT_V[ 84] = 3.23164651;
    CURVE_IN_V[ 85] = 0.739857;  CURVE_OUT_V[ 85] = 3.22916306;
    CURVE_IN_V[ 86] = 0.7485612;  CURVE_OUT_V[ 86] = 3.22664729;
    CURVE_IN_V[ 87] = 0.7572654;  CURVE_OUT_V[ 87] = 3.22409896;
    CURVE_IN_V[ 88] = 0.7659696;  CURVE_OUT_V[ 88] = 3.2215178;
    CURVE_IN_V[ 89] = 0.7746738;  CURVE_OUT_V[ 89] = 3.21890351;
    CURVE_IN_V[ 90] = 0.783378;  CURVE_OUT_V[ 90] = 3.21625574;
    CURVE_IN_V[ 91] = 0.7920822;  CURVE_OUT_V[ 91] = 3.21357413;
    CURVE_IN_V[ 92] = 0.8007864;  CURVE_OUT_V[ 92] = 3.21085827;
    CURVE_IN_V[ 93] = 0.8094906;  CURVE_OUT_V[ 93] = 3.20810774;
    CURVE_IN_V[ 94] = 0.8181948;  CURVE_OUT_V[ 94] = 3.20532211;
    CURVE_IN_V[ 95] = 0.826899;  CURVE_OUT_V[ 95] = 3.20250088;
    CURVE_IN_V[ 96] = 0.8356032;  CURVE_OUT_V[ 96] = 3.19964357;
    CURVE_IN_V[ 97] = 0.8443074;  CURVE_OUT_V[ 97] = 3.19674965;
    CURVE_IN_V[ 98] = 0.8530116;  CURVE_OUT_V[ 98] = 3.19381859;
    CURVE_IN_V[ 99] = 0.8617158;  CURVE_OUT_V[ 99] = 3.19084982;
    CURVE_IN_V[100] = 0.87042;  CURVE_OUT_V[100] = 3.18784274;
    CURVE_IN_V[101] = 0.8791242;  CURVE_OUT_V[101] = 3.18479675;
    CURVE_IN_V[102] = 0.8878284;  CURVE_OUT_V[102] = 3.18171121;
    CURVE_IN_V[103] = 0.8965326;  CURVE_OUT_V[103] = 3.17858545;
    CURVE_IN_V[104] = 0.9052368;  CURVE_OUT_V[104] = 3.1754188;
    CURVE_IN_V[105] = 0.913941;  CURVE_OUT_V[105] = 3.17221052;
    CURVE_IN_V[106] = 0.9226452;  CURVE_OUT_V[106] = 3.1689599;
    CURVE_IN_V[107] = 0.9313494;  CURVE_OUT_V[107] = 3.16566614;
    CURVE_IN_V[108] = 0.9400536;  CURVE_OUT_V[108] = 3.16232846;
    CURVE_IN_V[109] = 0.9487578;  CURVE_OUT_V[109] = 3.15894603;
    CURVE_IN_V[110] = 0.957462;  CURVE_OUT_V[110] = 3.15551797;
    CURVE_IN_V[111] = 0.9661662;  CURVE_OUT_V[111] = 3.1520434;
    CURVE_IN_V[112] = 0.9748704;  CURVE_OUT_V[112] = 3.14852138;
    CURVE_IN_V[113] = 0.9835746;  CURVE_OUT_V[113] = 3.14495094;
    CURVE_IN_V[114] = 0.9922788;  CURVE_OUT_V[114] = 3.14133108;
    CURVE_IN_V[115] = 1.000983;  CURVE_OUT_V[115] = 3.13766074;
    CURVE_IN_V[116] = 1.0096872;  CURVE_OUT_V[116] = 3.13393883;
    CURVE_IN_V[117] = 1.0183914;  CURVE_OUT_V[117] = 3.13016422;
    CURVE_IN_V[118] = 1.0270956;  CURVE_OUT_V[118] = 3.12633573;
    CURVE_IN_V[119] = 1.0357998;  CURVE_OUT_V[119] = 3.12245211;
    CURVE_IN_V[120] = 1.044504;  CURVE_OUT_V[120] = 3.11851208;
    CURVE_IN_V[121] = 1.0532082;  CURVE_OUT_V[121] = 3.1145143;
    CURVE_IN_V[122] = 1.0619124;  CURVE_OUT_V[122] = 3.11045736;
    CURVE_IN_V[123] = 1.0706166;  CURVE_OUT_V[123] = 3.10633981;
    CURVE_IN_V[124] = 1.0793208;  CURVE_OUT_V[124] = 3.10216012;
    CURVE_IN_V[125] = 1.088025;  CURVE_OUT_V[125] = 3.0979167;
    CURVE_IN_V[126] = 1.0967292;  CURVE_OUT_V[126] = 3.09360787;
    CURVE_IN_V[127] = 1.1054334;  CURVE_OUT_V[127] = 3.08923189;
    CURVE_IN_V[128] = 1.1141376;  CURVE_OUT_V[128] = 3.08478693;
    CURVE_IN_V[129] = 1.1228418;  CURVE_OUT_V[129] = 3.08027108;
    CURVE_IN_V[130] = 1.131546;  CURVE_OUT_V[130] = 3.07568235;
    CURVE_IN_V[131] = 1.1402502;  CURVE_OUT_V[131] = 3.07101862;
    CURVE_IN_V[132] = 1.1489544;  CURVE_OUT_V[132] = 3.06627769;
    CURVE_IN_V[133] = 1.1576586;  CURVE_OUT_V[133] = 3.06145725;
    CURVE_IN_V[134] = 1.1663628;  CURVE_OUT_V[134] = 3.05655487;
    CURVE_IN_V[135] = 1.175067;  CURVE_OUT_V[135] = 3.05156799;
    CURVE_IN_V[136] = 1.1837712;  CURVE_OUT_V[136] = 3.04649393;
    CURVE_IN_V[137] = 1.1924754;  CURVE_OUT_V[137] = 3.04132985;
    CURVE_IN_V[138] = 1.2011796;  CURVE_OUT_V[138] = 3.03607277;
    CURVE_IN_V[139] = 1.2098838;  CURVE_OUT_V[139] = 3.03071954;
    CURVE_IN_V[140] = 1.218588;  CURVE_OUT_V[140] = 3.02526683;
    CURVE_IN_V[141] = 1.2272922;  CURVE_OUT_V[141] = 3.01971115;
    CURVE_IN_V[142] = 1.2359964;  CURVE_OUT_V[142] = 3.01404876;
    CURVE_IN_V[143] = 1.2447006;  CURVE_OUT_V[143] = 3.00827575;
    CURVE_IN_V[144] = 1.2534048;  CURVE_OUT_V[144] = 3.00238793;
    CURVE_IN_V[145] = 1.262109;  CURVE_OUT_V[145] = 2.99638089;
    CURVE_IN_V[146] = 1.2708132;  CURVE_OUT_V[146] = 2.99024992;
    CURVE_IN_V[147] = 1.2795174;  CURVE_OUT_V[147] = 2.98399002;
    CURVE_IN_V[148] = 1.2882216;  CURVE_OUT_V[148] = 2.97759585;
    CURVE_IN_V[149] = 1.2969258;  CURVE_OUT_V[149] = 2.97106174;
    CURVE_IN_V[150] = 1.30563;  CURVE_OUT_V[150] = 2.9643816;
    CURVE_IN_V[151] = 1.3143342;  CURVE_OUT_V[151] = 2.95754893;
    CURVE_IN_V[152] = 1.3230384;  CURVE_OUT_V[152] = 2.95055676;
    CURVE_IN_V[153] = 1.3317426;  CURVE_OUT_V[153] = 2.9433976;
    CURVE_IN_V[154] = 1.3404468;  CURVE_OUT_V[154] = 2.93606339;
    CURVE_IN_V[155] = 1.349151;  CURVE_OUT_V[155] = 2.92854546;
    CURVE_IN_V[156] = 1.3578552;  CURVE_OUT_V[156] = 2.92083443;
    CURVE_IN_V[157] = 1.3665594;  CURVE_OUT_V[157] = 2.91292014;
    CURVE_IN_V[158] = 1.3752636;  CURVE_OUT_V[158] = 2.90479156;
    CURVE_IN_V[159] = 1.3839678;  CURVE_OUT_V[159] = 2.89643672;
    CURVE_IN_V[160] = 1.392672;  CURVE_OUT_V[160] = 2.88784253;
    CURVE_IN_V[161] = 1.4013762;  CURVE_OUT_V[161] = 2.87899468;
    CURVE_IN_V[162] = 1.4100804;  CURVE_OUT_V[162] = 2.86987748;
    CURVE_IN_V[163] = 1.4187846;  CURVE_OUT_V[163] = 2.86047362;
    CURVE_IN_V[164] = 1.4274888;  CURVE_OUT_V[164] = 2.85076402;
    CURVE_IN_V[165] = 1.436193;  CURVE_OUT_V[165] = 2.84072748;
    CURVE_IN_V[166] = 1.4448972;  CURVE_OUT_V[166] = 2.83034038;
    CURVE_IN_V[167] = 1.4536014;  CURVE_OUT_V[167] = 2.81957632;
    CURVE_IN_V[168] = 1.4623056;  CURVE_OUT_V[168] = 2.80840559;
    CURVE_IN_V[169] = 1.4710098;  CURVE_OUT_V[169] = 2.79679462;
    CURVE_IN_V[170] = 1.479714;  CURVE_OUT_V[170] = 2.7847052;
    CURVE_IN_V[171] = 1.4884182;  CURVE_OUT_V[171] = 2.77209363;
    CURVE_IN_V[172] = 1.4971224;  CURVE_OUT_V[172] = 2.75890951;
    CURVE_IN_V[173] = 1.5058266;  CURVE_OUT_V[173] = 2.74509426;
    CURVE_IN_V[174] = 1.5145308;  CURVE_OUT_V[174] = 2.73057924;
    CURVE_IN_V[175] = 1.523235;  CURVE_OUT_V[175] = 2.71528316;
    CURVE_IN_V[176] = 1.5319392;  CURVE_OUT_V[176] = 2.69910874;
    CURVE_IN_V[177] = 1.5406434;  CURVE_OUT_V[177] = 2.68193813;
    CURVE_IN_V[178] = 1.5493476;  CURVE_OUT_V[178] = 2.66362659;
    CURVE_IN_V[179] = 1.5580518;  CURVE_OUT_V[179] = 2.64399368;
    CURVE_IN_V[180] = 1.566756;  CURVE_OUT_V[180] = 2.6228108;
    CURVE_IN_V[181] = 1.5754602;  CURVE_OUT_V[181] = 2.5997835;
    CURVE_IN_V[182] = 1.5841644;  CURVE_OUT_V[182] = 2.57452691;
    CURVE_IN_V[183] = 1.5928686;  CURVE_OUT_V[183] = 2.54653399;
    CURVE_IN_V[184] = 1.6015728;  CURVE_OUT_V[184] = 2.51514444;
    CURVE_IN_V[185] = 1.610277;  CURVE_OUT_V[185] = 2.47954849;
    CURVE_IN_V[186] = 1.6189812;  CURVE_OUT_V[186] = 2.43891356;
    CURVE_IN_V[187] = 1.6276854;  CURVE_OUT_V[187] = 2.39271957;
    CURVE_IN_V[188] = 1.6363896;  CURVE_OUT_V[188] = 2.3410949;
    CURVE_IN_V[189] = 1.6450938;  CURVE_OUT_V[189] = 2.28469586;
    CURVE_IN_V[190] = 1.653798;  CURVE_OUT_V[190] = 2.22428361;
    CURVE_IN_V[191] = 1.6625022;  CURVE_OUT_V[191] = 2.16051141;
    CURVE_IN_V[192] = 1.6712064;  CURVE_OUT_V[192] = 2.09393037;
    CURVE_IN_V[193] = 1.6799106;  CURVE_OUT_V[193] = 2.02503722;
    CURVE_IN_V[194] = 1.6886148;  CURVE_OUT_V[194] = 1.95430395;
    CURVE_IN_V[195] = 1.697319;  CURVE_OUT_V[195] = 1.88219034;
    CURVE_IN_V[196] = 1.7060232;  CURVE_OUT_V[196] = 1.8091484;
    CURVE_IN_V[197] = 1.7147274;  CURVE_OUT_V[197] = 1.73562371;
    CURVE_IN_V[198] = 1.7234316;  CURVE_OUT_V[198] = 1.6620561;
    CURVE_IN_V[199] = 1.7321358;  CURVE_OUT_V[199] = 1.58888005;
    CURVE_IN_V[200] = 1.74084;  CURVE_OUT_V[200] = 1.5165246;
    CURVE_IN_V[201] = 1.7495442;  CURVE_OUT_V[201] = 1.44541225;
    CURVE_IN_V[202] = 1.7582484;  CURVE_OUT_V[202] = 1.37595605;
    CURVE_IN_V[203] = 1.7669526;  CURVE_OUT_V[203] = 1.30855449;
    CURVE_IN_V[204] = 1.7756568;  CURVE_OUT_V[204] = 1.24358367;
    CURVE_IN_V[205] = 1.784361;  CURVE_OUT_V[205] = 1.181387;
    CURVE_IN_V[206] = 1.7930652;  CURVE_OUT_V[206] = 1.12226309;
    CURVE_IN_V[207] = 1.8017694;  CURVE_OUT_V[207] = 1.06645338;
    CURVE_IN_V[208] = 1.8104736;  CURVE_OUT_V[208] = 1.01413148;
    CURVE_IN_V[209] = 1.8191778;  CURVE_OUT_V[209] = 0.965396836;
    CURVE_IN_V[210] = 1.827882;  CURVE_OUT_V[210] = 0.920274464;
    CURVE_IN_V[211] = 1.8365862;  CURVE_OUT_V[211] = 0.878720585;
    CURVE_IN_V[212] = 1.8452904;  CURVE_OUT_V[212] = 0.840628657;
    CURVE_IN_V[213] = 1.8539946;  CURVE_OUT_V[213] = 0.805826984;
    CURVE_IN_V[214] = 1.8626988;  CURVE_OUT_V[214] = 0.774069622;
    CURVE_IN_V[215] = 1.871403;  CURVE_OUT_V[215] = 0.745042855;
    CURVE_IN_V[216] = 1.8801072;  CURVE_OUT_V[216] = 0.718400902;
    CURVE_IN_V[217] = 1.8888114;  CURVE_OUT_V[217] = 0.693810348;
    CURVE_IN_V[218] = 1.8975156;  CURVE_OUT_V[218] = 0.670977896;
    CURVE_IN_V[219] = 1.9062198;  CURVE_OUT_V[219] = 0.64965796;
    CURVE_IN_V[220] = 1.914924;  CURVE_OUT_V[220] = 0.629648947;
    CURVE_IN_V[221] = 1.9236282;  CURVE_OUT_V[221] = 0.61078594;
    CURVE_IN_V[222] = 1.9323324;  CURVE_OUT_V[222] = 0.592933394;
    CURVE_IN_V[223] = 1.9410366;  CURVE_OUT_V[223] = 0.575978999;
    CURVE_IN_V[224] = 1.9497408;  CURVE_OUT_V[224] = 0.559828828;
    CURVE_IN_V[225] = 1.958445;  CURVE_OUT_V[225] = 0.544403597;
    CURVE_IN_V[226] = 1.9671492;  CURVE_OUT_V[226] = 0.52963578;
    CURVE_IN_V[227] = 1.9758534;  CURVE_OUT_V[227] = 0.515467385;
    CURVE_IN_V[228] = 1.9845576;  CURVE_OUT_V[228] = 0.501848222;
    CURVE_IN_V[229] = 1.9932618;  CURVE_OUT_V[229] = 0.48873455;
    CURVE_IN_V[230] = 2.001966;  CURVE_OUT_V[230] = 0.476087998;
    CURVE_IN_V[231] = 2.0106702;  CURVE_OUT_V[231] = 0.463874708;
    CURVE_IN_V[232] = 2.0193744;  CURVE_OUT_V[232] = 0.452064641;
    CURVE_IN_V[233] = 2.0280786;  CURVE_OUT_V[233] = 0.440631013;
    CURVE_IN_V[234] = 2.0367828;  CURVE_OUT_V[234] = 0.429549834;
    CURVE_IN_V[235] = 2.045487;  CURVE_OUT_V[235] = 0.418799524;
    CURVE_IN_V[236] = 2.0541912;  CURVE_OUT_V[236] = 0.408360599;
    CURVE_IN_V[237] = 2.0628954;  CURVE_OUT_V[237] = 0.398215398;
    CURVE_IN_V[238] = 2.0715996;  CURVE_OUT_V[238] = 0.388347864;
    CURVE_IN_V[239] = 2.0803038;  CURVE_OUT_V[239] = 0.37874335;
    CURVE_IN_V[240] = 2.089008;  CURVE_OUT_V[240] = 0.369388459;
    CURVE_IN_V[241] = 2.0977122;  CURVE_OUT_V[241] = 0.360270901;
    CURVE_IN_V[242] = 2.1064164;  CURVE_OUT_V[242] = 0.351379376;
    CURVE_IN_V[243] = 2.1151206;  CURVE_OUT_V[243] = 0.342703468;
    CURVE_IN_V[244] = 2.1238248;  CURVE_OUT_V[244] = 0.334233557;
    CURVE_IN_V[245] = 2.132529;  CURVE_OUT_V[245] = 0.325960737;
    CURVE_IN_V[246] = 2.1412332;  CURVE_OUT_V[246] = 0.317876748;
    CURVE_IN_V[247] = 2.1499374;  CURVE_OUT_V[247] = 0.309973916;
    CURVE_IN_V[248] = 2.1586416;  CURVE_OUT_V[248] = 0.3022451;
    CURVE_IN_V[249] = 2.1673458;  CURVE_OUT_V[249] = 0.294683639;
    CURVE_IN_V[250] = 2.17605;  CURVE_OUT_V[250] = 0.287283319;
    CURVE_IN_V[251] = 2.1847542;  CURVE_OUT_V[251] = 0.280038327;
    CURVE_IN_V[252] = 2.1934584;  CURVE_OUT_V[252] = 0.272943222;
    CURVE_IN_V[253] = 2.2021626;  CURVE_OUT_V[253] = 0.265992901;
    CURVE_IN_V[254] = 2.2108668;  CURVE_OUT_V[254] = 0.259182578;
    CURVE_IN_V[255] = 2.219571;  CURVE_OUT_V[255] = 0.252507754;
    CURVE_IN_V[256] = 2.2282752;  CURVE_OUT_V[256] = 0.245964198;
    CURVE_IN_V[257] = 2.2369794;  CURVE_OUT_V[257] = 0.239547928;
    CURVE_IN_V[258] = 2.2456836;  CURVE_OUT_V[258] = 0.233255188;
    CURVE_IN_V[259] = 2.2543878;  CURVE_OUT_V[259] = 0.227082439;
    CURVE_IN_V[260] = 2.263092;  CURVE_OUT_V[260] = 0.22102634;
    CURVE_IN_V[261] = 2.2717962;  CURVE_OUT_V[261] = 0.215083736;
    CURVE_IN_V[262] = 2.2805004;  CURVE_OUT_V[262] = 0.209251646;
    CURVE_IN_V[263] = 2.2892046;  CURVE_OUT_V[263] = 0.203527253;
    CURVE_IN_V[264] = 2.2979088;  CURVE_OUT_V[264] = 0.197907897;
    CURVE_IN_V[265] = 2.306613;  CURVE_OUT_V[265] = 0.192391064;
    CURVE_IN_V[266] = 2.3153172;  CURVE_OUT_V[266] = 0.186974386;
    CURVE_IN_V[267] = 2.3240214;  CURVE_OUT_V[267] = 0.181655636;
    CURVE_IN_V[268] = 2.3327256;  CURVE_OUT_V[268] = 0.176432736;
    CURVE_IN_V[269] = 2.3414298;  CURVE_OUT_V[269] = 0.171303768;
    CURVE_IN_V[270] = 2.350134;  CURVE_OUT_V[270] = 0.166267011;
    CURVE_IN_V[271] = 2.3588382;  CURVE_OUT_V[271] = 0.161321004;
    CURVE_IN_V[272] = 2.3675424;  CURVE_OUT_V[272] = 0.156464682;
    CURVE_IN_V[273] = 2.3762466;  CURVE_OUT_V[273] = 0.151697549;
    CURVE_IN_V[274] = 2.3849508;  CURVE_OUT_V[274] = 0.147019688;
    CURVE_IN_V[275] = 2.393655;  CURVE_OUT_V[275] = 0.142430892;
    CURVE_IN_V[276] = 2.4023592;  CURVE_OUT_V[276] = 0.137929218;
    CURVE_IN_V[277] = 2.4110634;  CURVE_OUT_V[277] = 0.133511266;
    CURVE_IN_V[278] = 2.4197676;  CURVE_OUT_V[278] = 0.129173771;
    CURVE_IN_V[279] = 2.4284718;  CURVE_OUT_V[279] = 0.124914246;
    CURVE_IN_V[280] = 2.437176;  CURVE_OUT_V[280] = 0.120730829;
    CURVE_IN_V[281] = 2.4458802;  CURVE_OUT_V[281] = 0.116622039;
    CURVE_IN_V[282] = 2.4545844;  CURVE_OUT_V[282] = 0.112586627;
    CURVE_IN_V[283] = 2.4632886;  CURVE_OUT_V[283] = 0.108623502;
    CURVE_IN_V[284] = 2.4719928;  CURVE_OUT_V[284] = 0.10473168;
    CURVE_IN_V[285] = 2.480697;  CURVE_OUT_V[285] = 0.100910272;
    CURVE_IN_V[286] = 2.4894012;  CURVE_OUT_V[286] = 0.097158465;
    CURVE_IN_V[287] = 2.4981054;  CURVE_OUT_V[287] = 0.09347552;
    CURVE_IN_V[288] = 2.5068096;  CURVE_OUT_V[288] = 0.0898607665;
    CURVE_IN_V[289] = 2.5155138;  CURVE_OUT_V[289] = 0.0863136026;
    CURVE_IN_V[290] = 2.524218;  CURVE_OUT_V[290] = 0.0828334951;
    CURVE_IN_V[291] = 2.5329222;  CURVE_OUT_V[291] = 0.0794199808;
    CURVE_IN_V[292] = 2.5416264;  CURVE_OUT_V[292] = 0.0760726691;
    CURVE_IN_V[293] = 2.5503306;  CURVE_OUT_V[293] = 0.0727912446;
    CURVE_IN_V[294] = 2.5590348;  CURVE_OUT_V[294] = 0.0695754708;
    CURVE_IN_V[295] = 2.567739;  CURVE_OUT_V[295] = 0.0664251946;
    CURVE_IN_V[296] = 2.5764432;  CURVE_OUT_V[296] = 0.0633403503;
    CURVE_IN_V[297] = 2.5851474;  CURVE_OUT_V[297] = 0.0603209656;
    CURVE_IN_V[298] = 2.5938516;  CURVE_OUT_V[298] = 0.0573671663;
    CURVE_IN_V[299] = 2.6025558;  CURVE_OUT_V[299] = 0.0544791825;
    CURVE_IN_V[300] = 2.61126;  CURVE_OUT_V[300] = 0.051657354;
    CURVE_IN_V[301] = 2.6199642;  CURVE_OUT_V[301] = 0.0489021365;
    CURVE_IN_V[302] = 2.6286684;  CURVE_OUT_V[302] = 0.0462141062;
    CURVE_IN_V[303] = 2.6373726;  CURVE_OUT_V[303] = 0.0435939654;
    CURVE_IN_V[304] = 2.6460768;  CURVE_OUT_V[304] = 0.0410425455;
    CURVE_IN_V[305] = 2.654781;  CURVE_OUT_V[305] = 0.0385608093;
    CURVE_IN_V[306] = 2.6634852;  CURVE_OUT_V[306] = 0.0361498517;
    CURVE_IN_V[307] = 2.6721894;  CURVE_OUT_V[307] = 0.0338108971;
    CURVE_IN_V[308] = 2.6808936;  CURVE_OUT_V[308] = 0.0315452941;
    CURVE_IN_V[309] = 2.6895978;  CURVE_OUT_V[309] = 0.0293545062;
    CURVE_IN_V[310] = 2.698302;  CURVE_OUT_V[310] = 0.0272400973;
    CURVE_IN_V[311] = 2.7070062;  CURVE_OUT_V[311] = 0.0252037131;
    CURVE_IN_V[312] = 2.7157104;  CURVE_OUT_V[312] = 0.0232470543;
    CURVE_IN_V[313] = 2.7244146;  CURVE_OUT_V[313] = 0.021371845;
    CURVE_IN_V[314] = 2.7331188;  CURVE_OUT_V[314] = 0.0195797925;
    CURVE_IN_V[315] = 2.741823;  CURVE_OUT_V[315] = 0.0178725401;
    CURVE_IN_V[316] = 2.7505272;  CURVE_OUT_V[316] = 0.0162516126;
    CURVE_IN_V[317] = 2.7592314;  CURVE_OUT_V[317] = 0.0147183553;
    CURVE_IN_V[318] = 2.7679356;  CURVE_OUT_V[318] = 0.0132738675;
    CURVE_IN_V[319] = 2.7766398;  CURVE_OUT_V[319] = 0.0119189328;
    CURVE_IN_V[320] = 2.785344;  CURVE_OUT_V[320] = 0.0106539483;
    CURVE_IN_V[321] = 2.7940482;  CURVE_OUT_V[321] = 0.00947885683;
    CURVE_IN_V[322] = 2.8027524;  CURVE_OUT_V[322] = 0.00839308532;
    CURVE_IN_V[323] = 2.8114566;  CURVE_OUT_V[323] = 0.00739549368;
    CURVE_IN_V[324] = 2.8201608;  CURVE_OUT_V[324] = 0.00648433899;
    CURVE_IN_V[325] = 2.828865;  CURVE_OUT_V[325] = 0.00565725847;
    CURVE_IN_V[326] = 2.8375692;  CURVE_OUT_V[326] = 0.00491127469;
    CURVE_IN_V[327] = 2.8462734;  CURVE_OUT_V[327] = 0.00424282484;
    CURVE_IN_V[328] = 2.8549776;  CURVE_OUT_V[328] = 0.00364781458;
    CURVE_IN_V[329] = 2.8636818;  CURVE_OUT_V[329] = 0.00312169491;
    CURVE_IN_V[330] = 2.872386;  CURVE_OUT_V[330] = 0.00265955848;
    CURVE_IN_V[331] = 2.8810902;  CURVE_OUT_V[331] = 0.00225625033;
    CURVE_IN_V[332] = 2.8897944;  CURVE_OUT_V[332] = 0.00190648639;
    CURVE_IN_V[333] = 2.8984986;  CURVE_OUT_V[333] = 0.00160497257;
    CURVE_IN_V[334] = 2.9072028;  CURVE_OUT_V[334] = 0.00134651719;
    CURVE_IN_V[335] = 2.915907;  CURVE_OUT_V[335] = 0.00112613053;
    CURVE_IN_V[336] = 2.9246112;  CURVE_OUT_V[336] = 0.000939106533;
    CURVE_IN_V[337] = 2.9333154;  CURVE_OUT_V[337] = 0.000781083795;
    CURVE_IN_V[338] = 2.9420196;  CURVE_OUT_V[338] = 0.000648084989;
    CURVE_IN_V[339] = 2.9507238;  CURVE_OUT_V[339] = 0.000536535728;
    CURVE_IN_V[340] = 2.959428;  CURVE_OUT_V[340] = 0.000443265454;
    CURVE_IN_V[341] = 2.9681322;  CURVE_OUT_V[341] = 0.000365493855;
    CURVE_IN_V[342] = 2.9768364;  CURVE_OUT_V[342] = 0.000300806741;
    CURVE_IN_V[343] = 2.9855406;  CURVE_OUT_V[343] = 0.000247125169;
    CURVE_IN_V[344] = 2.9942448;  CURVE_OUT_V[344] = 0.000202671133;
    CURVE_IN_V[345] = 3.002949;  CURVE_OUT_V[345] = 0.000165932488;
    CURVE_IN_V[346] = 3.0116532;  CURVE_OUT_V[346] = 0.000135628993;
    CURVE_IN_V[347] = 3.0203574;  CURVE_OUT_V[347] = 0.000110680713;
    CURVE_IN_V[348] = 3.0290616;  CURVE_OUT_V[348] = 9.01794301e-05;
    CURVE_IN_V[349] = 3.0377658;  CURVE_OUT_V[349] = 7.33633246e-05;
    CURVE_IN_V[350] = 3.04647;  CURVE_OUT_V[350] = 5.95948594e-05;
    CURVE_IN_V[351] = 3.0551742;  CURVE_OUT_V[351] = 4.83416764e-05;
    CURVE_IN_V[352] = 3.0638784;  CURVE_OUT_V[352] = 3.91602002e-05;
    CURVE_IN_V[353] = 3.0725826;  CURVE_OUT_V[353] = 3.1681632e-05;
    CURVE_IN_V[354] = 3.0812868;  CURVE_OUT_V[354] = 2.56000191e-05;
    CURVE_IN_V[355] = 3.089991;  CURVE_OUT_V[355] = 2.06621159e-05;
    CURVE_IN_V[356] = 3.0986952;  CURVE_OUT_V[356] = 1.66587804e-05;
    CURVE_IN_V[357] = 3.1073994;  CURVE_OUT_V[357] = 1.34176881e-05;
    CURVE_IN_V[358] = 3.1161036;  CURVE_OUT_V[358] = 1.07971733e-05;
    CURVE_IN_V[359] = 3.1248078;  CURVE_OUT_V[359] = 8.68103367e-06;
    CURVE_IN_V[360] = 3.133512;  CURVE_OUT_V[360] = 6.97416065e-06;
    CURVE_IN_V[361] = 3.1422162;  CURVE_OUT_V[361] = 5.59887276e-06;
    CURVE_IN_V[362] = 3.1509204;  CURVE_OUT_V[362] = 4.49184899e-06;
    CURVE_IN_V[363] = 3.1596246;  CURVE_OUT_V[363] = 3.60157161e-06;
    CURVE_IN_V[364] = 3.1683288;  CURVE_OUT_V[364] = 2.88620044e-06;
    CURVE_IN_V[365] = 3.177033;  CURVE_OUT_V[365] = 2.31181141e-06;
    CURVE_IN_V[366] = 3.1857372;  CURVE_OUT_V[366] = 1.8509413e-06;
    CURVE_IN_V[367] = 3.1944414;  CURVE_OUT_V[367] = 1.48138904e-06;
    CURVE_IN_V[368] = 3.2031456;  CURVE_OUT_V[368] = 1.18523113e-06;
    CURVE_IN_V[369] = 3.2118498;  CURVE_OUT_V[369] = 9.48014878e-07;
    CURVE_IN_V[370] = 3.220554;  CURVE_OUT_V[370] = 7.58099246e-07;
    CURVE_IN_V[371] = 3.2292582;  CURVE_OUT_V[371] = 6.06117304e-07;
    CURVE_IN_V[372] = 3.2379624;  CURVE_OUT_V[372] = 4.84538903e-07;
    CURVE_IN_V[373] = 3.2466666;  CURVE_OUT_V[373] = 3.87315547e-07;
    CURVE_IN_V[374] = 3.2553708;  CURVE_OUT_V[374] = 3.09592533e-07;
    CURVE_IN_V[375] = 3.264075;  CURVE_OUT_V[375] = 2.47475995e-07;
    CURVE_IN_V[376] = 3.2727792;  CURVE_OUT_V[376] = 1.97844665e-07;
    CURVE_IN_V[377] = 3.2814834;  CURVE_OUT_V[377] = 1.58197974e-07;
    CURVE_IN_V[378] = 3.2901876;  CURVE_OUT_V[378] = 1.26533623e-07;
    CURVE_IN_V[379] = 3.2988918;  CURVE_OUT_V[379] = 1.01249022e-07;
    CURVE_IN_V[380] = 3.307596;  CURVE_OUT_V[380] = 8.10620154e-08;
    CURVE_IN_V[381] = 3.3163002;  CURVE_OUT_V[381] = 6.49471901e-08;
    CURVE_IN_V[382] = 3.3250044;  CURVE_OUT_V[382] = 5.20847298e-08;
    CURVE_IN_V[383] = 3.3337086;  CURVE_OUT_V[383] = 4.18193847e-08;
    CURVE_IN_V[384] = 3.3424128;  CURVE_OUT_V[384] = 3.36275765e-08;
    CURVE_IN_V[385] = 3.351117;  CURVE_OUT_V[385] = 2.70910361e-08;
    CURVE_IN_V[386] = 3.3598212;  CURVE_OUT_V[386] = 2.18756928e-08;
    CURVE_IN_V[387] = 3.3685254;  CURVE_OUT_V[387] = 1.77147756e-08;
    CURVE_IN_V[388] = 3.3772296;  CURVE_OUT_V[388] = 1.4395291e-08;
    CURVE_IN_V[389] = 3.3859338;  CURVE_OUT_V[389] = 1.17472075e-08;
    CURVE_IN_V[390] = 3.394638;  CURVE_OUT_V[390] = 9.63480851e-09;
    CURVE_IN_V[391] = 3.4033422;  CURVE_OUT_V[391] = 7.94977924e-09;
    CURVE_IN_V[392] = 3.4120464;  CURVE_OUT_V[392] = 6.60568445e-09;
    CURVE_IN_V[393] = 3.4207506;  CURVE_OUT_V[393] = 5.53355434e-09;
    CURVE_IN_V[394] = 3.4294548;  CURVE_OUT_V[394] = 4.67836086e-09;
    CURVE_IN_V[395] = 3.438159;  CURVE_OUT_V[395] = 3.99620183e-09;
    CURVE_IN_V[396] = 3.4468632;  CURVE_OUT_V[396] = 3.45205451e-09;
    CURVE_IN_V[397] = 3.4555674;  CURVE_OUT_V[397] = 3.01798135e-09;
    CURVE_IN_V[398] = 3.4642716;  CURVE_OUT_V[398] = 2.6716972e-09;
    CURVE_IN_V[399] = 3.4729758;  CURVE_OUT_V[399] = 2.39542736e-09;
    CURVE_IN_V[400] = 3.48168;  CURVE_OUT_V[400] = 2.17499439e-09;
    curve_loaded = 1'b1;
  endfunction


  // Pin capacitance of in_v, published on in_c with a pin count of 1 (see NOTE 16).
  localparam real C_PIN_IN = 2.402259492e-14;  // F, measured (see NOTE 16)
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
//         driven rail to rail and back by a ramp of 207.4 ps 10%-90%, as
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
// NOTE 9. Load axis. Measured at 0 fF, 99.9 fF, 199.8 fF, 399.6 fF, 799.2 fF,
//         that is 0, 0.5, 1, 2, 4 times the default: zero is the unloaded
//         deck, and 0.5x to 4x spans a factor of 8 around the default for an
//         instance whose fan-out differs from the one measured. Between
//         points delay and time constant are interpolated linearly in load:
//         predicting each interior point from its neighbours, the worst error
//         is 7.85 ps linear in load and 73 ps linear in log(load). Outside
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
// NOTE 16. Pin capacitance of in: 24.02 fF. Measured in ngspice on the block
//          alone at instance ro_vco/xinv12 of the parent netlist, its
//          supplies at their DC levels, the pin driven 2.175e-09 V to 3.3 V
//          and back by a ramp of 207.4 ps 10%-90%, as (charge in on the rise
//          - charge in on the fall) / (2 x swing), which cancels static
//          conduction (residual 0.063% of the capacitive charge). The block's
//          own output is at the load the parent puts on it (ro_vco/aout 199.8
//          fF): the Miller charge through the gate-drain capacitance depends
//          on how far the output moves during the input ramp.
//
// NOTE 17. Superposition. No receiver on aout publishes a pin capacitance, so
//          the load net carries only what a composition publishes and
//          C_LOAD_F stays the load.
