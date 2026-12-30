`timescale 1fs/1fs
// inv1: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 339.3 ps rising, 222.9 ps falling), 0.5x..2x.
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
  input  s2r_nets_pkg::s2r_v in_v,   // V, the voltage on in, read
  output wreal               out_v,   // V, the voltage on out, driven
  input  s2r_nets_pkg::s2r_c out_c,   // F and pin count, summed load on out_v (see NOTE 4)
  output s2r_nets_pkg::s2r_c in_c   // F, pin capacitance of in_v, published (see NOTE 16)
);

  // A procedure cannot assign a net: the logic writes out_v__d and this assign drives out_v.
  real out_v__d;
  assign out_v = out_v__d;

  // Switching point and rails, from the measured static curve (see NOTE 5)
  localparam real V_THRESHOLD = 1.750096535;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999946;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 4.54693333e-09;  // V, static curve at the input range end giving the low output

  // DC transfer curve
  localparam int  N_CURVE = 76;  // breakpoints, chosen from a 401-point sweep

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.832912;  // V, 10%-90% of the characterized input range, 0.0..3.54114 V

  // Edge timing by input slew (see NOTE 6)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real T_JOIN_S        = 8.48353135e-10;   // s, longest input-event gap read as one ramp (see NOTE 7)
  localparam real T_QUIET_S       = 9.374514204e-10;  // s, settle delay for a change that does not cross (see NOTE 8)

  // Time and math constants, defined once in s2r_nets_pkg
  import s2r_nets_pkg::LN2;
  import s2r_nets_pkg::FS_PER_S;

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Load axis (see NOTE 9)
  localparam int  N_LOAD    = 5;  // table entries

  // Load net (see NOTE 4)
  localparam real C_LOAD_DEFAULT_F = 4.065e-14;        // F, C_LOAD_F's default, the measured context load
  localparam real LOAD_ALLOW_S     = 1.233792463e-11;  // s, the load axis's worst interpolation error

  // Slew x load tables, set by their initializers and never written (see NOTE 10)
  real SLEW_S [0:N_SLEW-1] = '{1.114364512e-10, 1.750600785e-10, 2.750090365e-10, 4.320229422e-10, 6.78682508e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 2.033e-14, 4.065e-14, 8.13e-14, 1.626e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.39428645e-11, 3.936501486e-11, 4.551884675e-11, 5.238166656e-11, 5.984865743e-11},
    '{6.641238747e-11, 7.860894202e-11, 9.33620963e-11, 1.104762415e-10, 1.30052267e-10},
    '{9.096303114e-11, 1.064026582e-10, 1.266602907e-10, 1.512348397e-10, 1.798185857e-10},
    '{1.404545816e-10, 1.551781947e-10, 1.794102394e-10, 2.142395777e-10, 2.568133078e-10},
    '{2.401337271e-10, 2.541271217e-10, 2.770642038e-10, 3.147019682e-10, 3.737889782e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.123896952e-11, 4.573402396e-11, 5.149394304e-11, 5.827913363e-11, 6.58854605e-11},
    '{8.938541341e-11, 9.884918246e-11, 1.100714956e-10, 1.250077201e-10, 1.437650393e-10},
    '{1.337292396e-10, 1.428988347e-10, 1.584932822e-10, 1.775981685e-10, 2.026123442e-10},
    '{2.231647847e-10, 2.311219893e-10, 2.455228234e-10, 2.709272169e-10, 3.044262129e-10},
    '{4.02511162e-10, 4.095140242e-10, 4.219479829e-10, 4.440836237e-10, 4.830503468e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.460296789e-11, 3.299686758e-11, 4.498826532e-11, 6.206643091e-11, 8.659645233e-11},
    '{4.41328063e-11, 5.361629071e-11, 6.884167821e-11, 9.138779687e-11, 1.234800645e-10},
    '{6.697658352e-11, 7.340321631e-11, 8.764378589e-11, 1.119244689e-10, 1.480322299e-10},
    '{1.181000145e-10, 1.202545528e-10, 1.289086823e-10, 1.494104742e-10, 1.877386484e-10},
    '{2.244162055e-10, 2.244162924e-10, 2.258865877e-10, 2.363257487e-10, 2.644544545e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.918651052e-11, 3.56047074e-11, 4.617446153e-11, 6.198783443e-11, 8.501991616e-11},
    '{6.915442337e-11, 7.562149091e-11, 8.792170587e-11, 1.053101635e-10, 1.333397605e-10},
    '{1.130136458e-10, 1.169549749e-10, 1.265014367e-10, 1.45312344e-10, 1.734839568e-10},
    '{2.05698641e-10, 2.057863927e-10, 2.105756463e-10, 2.239387867e-10, 2.515574306e-10},
    '{3.915989712e-10, 3.915990956e-10, 3.915997533e-10, 3.957839557e-10, 4.133628283e-10}};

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
  localparam real DOMAIN_HI  = 3.54114;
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
    CURVE_IN_V[ 1] = 0.3364083;  CURVE_OUT_V[ 1] = 3.29870037;
    CURVE_IN_V[ 2] = 0.4249368;  CURVE_OUT_V[ 2] = 3.29403629;
    CURVE_IN_V[ 3] = 0.50461245;  CURVE_OUT_V[ 3] = 3.28427449;
    CURVE_IN_V[ 4] = 0.6019938;  CURVE_OUT_V[ 4] = 3.26601162;
    CURVE_IN_V[ 5] = 0.7259337;  CURVE_OUT_V[ 5] = 3.2362747;
    CURVE_IN_V[ 6] = 0.8498736;  CURVE_OUT_V[ 6] = 3.20037871;
    CURVE_IN_V[ 7] = 0.9561078;  CURVE_OUT_V[ 7] = 3.16403691;
    CURVE_IN_V[ 8] = 1.05348915;  CURVE_OUT_V[ 8] = 3.12515389;
    CURVE_IN_V[ 9] = 1.14201765;  CURVE_OUT_V[ 9] = 3.08395223;
    CURVE_IN_V[10] = 1.21284045;  CURVE_OUT_V[10] = 3.04583503;
    CURVE_IN_V[11] = 1.2748104;  CURVE_OUT_V[11] = 3.00762767;
    CURVE_IN_V[12] = 1.3279275;  CURVE_OUT_V[12] = 2.97024101;
    CURVE_IN_V[13] = 1.3810446;  CURVE_OUT_V[13] = 2.92727166;
    CURVE_IN_V[14] = 1.42530885;  CURVE_OUT_V[14] = 2.88583797;
    CURVE_IN_V[15] = 1.46072025;  CURVE_OUT_V[15] = 2.84779774;
    CURVE_IN_V[16] = 1.4872788;  CURVE_OUT_V[16] = 2.81554631;
    CURVE_IN_V[17] = 1.51383735;  CURVE_OUT_V[17] = 2.77916303;
    CURVE_IN_V[18] = 1.5403959;  CURVE_OUT_V[18] = 2.73734108;
    CURVE_IN_V[19] = 1.5581016;  CURVE_OUT_V[19] = 2.70544879;
    CURVE_IN_V[20] = 1.5758073;  CURVE_OUT_V[20] = 2.66925906;
    CURVE_IN_V[21] = 1.58466015;  CURVE_OUT_V[21] = 2.6491125;
    CURVE_IN_V[22] = 1.593513;  CURVE_OUT_V[22] = 2.62726448;
    CURVE_IN_V[23] = 1.60236585;  CURVE_OUT_V[23] = 2.60336934;
    CURVE_IN_V[24] = 1.6112187;  CURVE_OUT_V[24] = 2.5769696;
    CURVE_IN_V[25] = 1.62007155;  CURVE_OUT_V[25] = 2.54745806;
    CURVE_IN_V[26] = 1.6289244;  CURVE_OUT_V[26] = 2.51405068;
    CURVE_IN_V[27] = 1.63777725;  CURVE_OUT_V[27] = 2.47583364;
    CURVE_IN_V[28] = 1.6466301;  CURVE_OUT_V[28] = 2.43201022;
    CURVE_IN_V[29] = 1.65548295;  CURVE_OUT_V[29] = 2.38234118;
    CURVE_IN_V[30] = 1.6643358;  CURVE_OUT_V[30] = 2.3273131;
    CURVE_IN_V[31] = 1.67318865;  CURVE_OUT_V[31] = 2.26774679;
    CURVE_IN_V[32] = 1.6820415;  CURVE_OUT_V[32] = 2.20440414;
    CURVE_IN_V[33] = 1.69089435;  CURVE_OUT_V[33] = 2.13791201;
    CURVE_IN_V[34] = 1.6997472;  CURVE_OUT_V[34] = 2.06881313;
    CURVE_IN_V[35] = 1.70860005;  CURVE_OUT_V[35] = 1.99761052;
    CURVE_IN_V[36] = 1.72630575;  CURVE_OUT_V[36] = 1.85082082;
    CURVE_IN_V[37] = 1.7528643;  CURVE_OUT_V[37] = 1.62666463;
    CURVE_IN_V[38] = 1.77057;  CURVE_OUT_V[38] = 1.4798621;
    CURVE_IN_V[39] = 1.77942285;  CURVE_OUT_V[39] = 1.40857203;
    CURVE_IN_V[40] = 1.7882757;  CURVE_OUT_V[40] = 1.33925412;
    CURVE_IN_V[41] = 1.79712855;  CURVE_OUT_V[41] = 1.27230913;
    CURVE_IN_V[42] = 1.8059814;  CURVE_OUT_V[42] = 1.20810792;
    CURVE_IN_V[43] = 1.81483425;  CURVE_OUT_V[43] = 1.14697893;
    CURVE_IN_V[44] = 1.8236871;  CURVE_OUT_V[44] = 1.08919459;
    CURVE_IN_V[45] = 1.83253995;  CURVE_OUT_V[45] = 1.0349587;
    CURVE_IN_V[46] = 1.8413928;  CURVE_OUT_V[46] = 0.984397764;
    CURVE_IN_V[47] = 1.85024565;  CURVE_OUT_V[47] = 0.937558558;
    CURVE_IN_V[48] = 1.8590985;  CURVE_OUT_V[48] = 0.894412495;
    CURVE_IN_V[49] = 1.86795135;  CURVE_OUT_V[49] = 0.854861887;
    CURVE_IN_V[50] = 1.8768042;  CURVE_OUT_V[50] = 0.81873815;
    CURVE_IN_V[51] = 1.88565705;  CURVE_OUT_V[51] = 0.785791661;
    CURVE_IN_V[52] = 1.8945099;  CURVE_OUT_V[52] = 0.75569704;
    CURVE_IN_V[53] = 1.90336275;  CURVE_OUT_V[53] = 0.728091354;
    CURVE_IN_V[54] = 1.9122156;  CURVE_OUT_V[54] = 0.702623391;
    CURVE_IN_V[55] = 1.9299213;  CURVE_OUT_V[55] = 0.656917481;
    CURVE_IN_V[56] = 1.947627;  CURVE_OUT_V[56] = 0.616693864;
    CURVE_IN_V[57] = 1.9653327;  CURVE_OUT_V[57] = 0.580685899;
    CURVE_IN_V[58] = 1.99189125;  CURVE_OUT_V[58] = 0.532755445;
    CURVE_IN_V[59] = 2.0184498;  CURVE_OUT_V[59] = 0.490465445;
    CURVE_IN_V[60] = 2.04500835;  CURVE_OUT_V[60] = 0.45256231;
    CURVE_IN_V[61] = 2.08041975;  CURVE_OUT_V[61] = 0.407407804;
    CURVE_IN_V[62] = 2.11583115;  CURVE_OUT_V[62] = 0.367166159;
    CURVE_IN_V[63] = 2.1600954;  CURVE_OUT_V[63] = 0.322360743;
    CURVE_IN_V[64] = 2.2132125;  CURVE_OUT_V[64] = 0.275041583;
    CURVE_IN_V[65] = 2.2663296;  CURVE_OUT_V[65] = 0.233393529;
    CURVE_IN_V[66] = 2.32829955;  CURVE_OUT_V[66] = 0.190670081;
    CURVE_IN_V[67] = 2.3902695;  CURVE_OUT_V[67] = 0.153299241;
    CURVE_IN_V[68] = 2.4610923;  CURVE_OUT_V[68] = 0.116331379;
    CURVE_IN_V[69] = 2.54076795;  CURVE_OUT_V[69] = 0.0809132744;
    CURVE_IN_V[70] = 2.6204436;  CURVE_OUT_V[70] = 0.0514998926;
    CURVE_IN_V[71] = 2.70011925;  CURVE_OUT_V[71] = 0.0282135116;
    CURVE_IN_V[72] = 2.77094205;  CURVE_OUT_V[72] = 0.0133997491;
    CURVE_IN_V[73] = 2.84176485;  CURVE_OUT_V[73] = 0.00476587957;
    CURVE_IN_V[74] = 2.9391462;  CURVE_OUT_V[74] = 0.000712887136;
    CURVE_IN_V[75] = 3.54114;  CURVE_OUT_V[75] = 4.54693333e-09;
    curve_loaded = 1'b1;
  endfunction


  // Pin capacitance of in_v, published on in_c with a pin count of 1 (see NOTE 16).
  localparam real C_PIN_IN = 8.313344367e-15;  // F, measured (see NOTE 16)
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
//         and back by a ramp of 275 ps 10%-90%, as (charge in on the rise -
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
//         C_LOAD_F's by more than LOAD_ALLOW_S, 12.3 ps (the load axis's own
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
//         (937.5 ps, the longest edge in the table). The DC transfer is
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
// NOTE 12. DC transfer curve. A piecewise-linear curve on N_CURVE = 76
//          breakpoints, chosen at generation time from an ngspice DC sweep of
//          401 points: dense where the curve bends, sparse on the rails.
//          Linear interpolation between breakpoints stays within 0.0008038 V
//          of every sweep point, the bound the model card states for the DC
//          table (table_interp: 1.1 x the interpolation error of a uniform
//          401-point table). The actual worst error is 0.0007998 V, at 0.7879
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
// NOTE 16. Pin capacitance of in: 8.313 fF. Measured in ngspice on the block
//          alone at instance ro_vco/xinv11 of the parent netlist, its
//          supplies at their DC levels, the pin driven 4.547e-09 V to 3.3 V
//          and back by a ramp of 275 ps 10%-90%, as (charge in on the rise -
//          charge in on the fall) / (2 x swing), which cancels static
//          conduction (residual 1.8% of the capacitive charge). The block's
//          own output is at the load the parent puts on it (ro_vco/outm2
//          40.65 fF): the Miller charge through the gate-drain capacitance
//          depends on how far the output moves during the input ramp.
//
// NOTE 17. Superposition. On net outm2 at ro_vco/xinv11 the published pin
//          capacitances (xinv12 inv2.in 24.06 fF; 24.06 fF, each measured on
//          its own block at its own centred slew) plus the fixed part no
//          model publishes (16.06 fF: ro_vco/xinv2 (driver gaincell.out-),
//          ro_vco/xinv3 (input pin gaincell.in+); measured as C_EFF with only
//          those cards attached) come to 40.11 fF, against 40.65 fF for the
//          whole node: -1.33%. The bound is 5%: the two measurements repeat
//          to 0.1% between step sizes, and C_EFF moves about 1.2% for a 25%
//          change of slew, so 5% admits a receiver centred within about 2x of
//          this driver's slew.
