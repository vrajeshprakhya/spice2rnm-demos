`timescale 1fs/1fs
// inv2: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 194.6 ps rising, 226.3 ps falling), 0.5x..2x.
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
  input  wreal               in_v,   // V, the voltage on in, read
  output s2r_nets_pkg::s2r_v out_v,   // V, the voltage on out, driven
  input  s2r_nets_pkg::s2r_c out_c,   // F and pin count, summed load on out_v (see NOTE 4)
  output s2r_nets_pkg::s2r_c in_c   // F, pin capacitance of in_v, published (see NOTE 16)
);

  // A procedure cannot assign a net: the logic writes out_v__d and this assign drives out_v.
  real out_v__d;
  assign out_v = out_v__d;

  // Switching point and rails, from the measured static curve (see NOTE 5)
  localparam real V_THRESHOLD = 1.724863492;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999948;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 2.25931036e-09;  // V, static curve at the input range end giving the low output

  // DC transfer curve
  localparam int  N_CURVE = 58;  // breakpoints, chosen from a 400-point sweep

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.782491936;  // V, 10%-90% of the characterized input range, 0.0..3.47811492 V

  // Edge timing by input slew (see NOTE 6)
  localparam int  N_SLEW          = 5;                // table entries
  localparam int  N_SEGMENTS      = 10;               // PWL segments per edge (see NOTE 1)
  localparam real T_JOIN_S        = 5.657917921e-10;  // s, longest input-event gap read as one ramp (see NOTE 7)
  localparam real T_QUIET_S       = 1.017333589e-09;  // s, settle delay for a change that does not cross (see NOTE 8)

  // Time and math constants, defined once in s2r_nets_pkg
  import s2r_nets_pkg::LN2;
  import s2r_nets_pkg::FS_PER_S;

  // Normalized PWL exponential knots (exact 50% knot at u = ln 2) (see NOTE 1)
  real SEG_U [0:N_SEGMENTS] = '{0.0, 0.205463665, 0.4344774033, 0.6931471806, 0.9700731592, 1.291601567, 1.674910752, 2.149527729, 2.773018758, 3.68382289, 5.403677882};  // tau-normalized knot times
  real SEG_Y [0:N_SEGMENTS] = '{0.0, 0.1857303195, 0.3523969861, 0.5, 0.6209446943, 0.7251697286, 0.8126751029, 0.8834608172, 0.9375268715, 0.9748732657, 1.0};  // swing-normalized knot levels

  // Load axis (see NOTE 9)
  localparam int  N_LOAD    = 5;  // table entries

  // Load net (see NOTE 4)
  localparam real C_LOAD_DEFAULT_F = 1.998e-13;        // F, C_LOAD_F's default, the measured context load
  localparam real LOAD_ALLOW_S     = 7.889878074e-12;  // s, the load axis's worst interpolation error

  // Slew x load tables, set by their initializers and never written (see NOTE 10)
  real SLEW_S [0:N_SLEW-1] = '{9.73008971e-11, 1.428973881e-10, 2.098609996e-10, 3.082046477e-10, 4.526334337e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 9.99e-14, 1.998e-13, 3.996e-13, 7.992e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.600672346e-11, 4.100436967e-11, 4.663452148e-11, 5.290542569e-11, 5.980200039e-11},
    '{7.905945682e-11, 9.002710297e-11, 1.04044492e-10, 1.207131722e-10, 1.398927388e-10},
    '{1.178720582e-10, 1.282668987e-10, 1.442309374e-10, 1.669268672e-10, 1.941557772e-10},
    '{1.960493929e-10, 2.059019865e-10, 2.209718133e-10, 2.440364923e-10, 2.791754315e-10},
    '{3.528652769e-10, 3.622937663e-10, 3.765807384e-10, 3.983197908e-10, 4.314857839e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.447853637e-11, 4.835573982e-11, 5.333247523e-11, 5.928454862e-11, 6.6090328e-11},
    '{1.12871547e-10, 1.19448316e-10, 1.302478381e-10, 1.431879423e-10, 1.592273993e-10},
    '{1.799853347e-10, 1.857429369e-10, 1.953414893e-10, 2.110694363e-10, 2.329671015e-10},
    '{3.145272579e-10, 3.196145924e-10, 3.279511928e-10, 3.416304178e-10, 3.639221899e-10},
    '{5.837259487e-10, 5.883642976e-10, 5.957352772e-10, 6.075904854e-10, 6.267994469e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.487886778e-11, 3.130911239e-11, 4.026542776e-11, 5.234677181e-11, 6.864917753e-11},
    '{5.798409696e-11, 6.255163356e-11, 7.173675919e-11, 8.726574847e-11, 1.090385861e-10},
    '{9.780863068e-11, 9.953748716e-11, 1.050778088e-10, 1.171028832e-10, 1.391449209e-10},
    '{1.812232408e-10, 1.812234871e-10, 1.820425324e-10, 1.87721375e-10, 2.021710106e-10},
    '{3.48052372e-10, 3.480524045e-10, 3.480526671e-10, 3.480532333e-10, 3.518928242e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.046838578e-11, 3.553993223e-11, 4.28694724e-11, 5.379967058e-11, 6.906253459e-11},
    '{9.2875338e-11, 9.571044588e-11, 1.019075058e-10, 1.133841178e-10, 1.31118944e-10},
    '{1.620027603e-10, 1.620632101e-10, 1.651216947e-10, 1.729509911e-10, 1.882668825e-10},
    '{3.008431797e-10, 3.008433992e-10, 3.008435566e-10, 3.026939338e-10, 3.114988934e-10},
    '{5.785242579e-10, 5.785243282e-10, 5.785243221e-10, 5.785249073e-10, 5.78604802e-10}};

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
  localparam real DOMAIN_HI  = 3.47811492;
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
    CURVE_IN_V[ 0] = 0.0;  CURVE_OUT_V[ 0] = 3.29999948;
    CURVE_IN_V[ 1] = 0.36611736;  CURVE_OUT_V[ 1] = 3.29775565;
    CURVE_IN_V[ 2] = 0.47072232;  CURVE_OUT_V[ 2] = 3.28894514;
    CURVE_IN_V[ 3] = 0.59276144;  CURVE_OUT_V[ 3] = 3.26675801;
    CURVE_IN_V[ 4] = 0.74966888;  CURVE_OUT_V[ 4] = 3.2263248;
    CURVE_IN_V[ 5] = 0.89785924;  CURVE_OUT_V[ 5] = 3.17810547;
    CURVE_IN_V[ 6] = 1.02861544;  CURVE_OUT_V[ 6] = 3.12566162;
    CURVE_IN_V[ 7] = 1.14193748;  CURVE_OUT_V[ 7] = 3.07010571;
    CURVE_IN_V[ 8] = 1.23782536;  CURVE_OUT_V[ 8] = 3.01284503;
    CURVE_IN_V[ 9] = 1.31627908;  CURVE_OUT_V[ 9] = 2.95600068;
    CURVE_IN_V[10] = 1.37729864;  CURVE_OUT_V[10] = 2.90285893;
    CURVE_IN_V[11] = 1.42960112;  CURVE_OUT_V[11] = 2.84835927;
    CURVE_IN_V[12] = 1.47318652;  CURVE_OUT_V[12] = 2.7938178;
    CURVE_IN_V[13] = 1.50805484;  CURVE_OUT_V[13] = 2.74144812;
    CURVE_IN_V[14] = 1.53420608;  CURVE_OUT_V[14] = 2.69473818;
    CURVE_IN_V[15] = 1.56035732;  CURVE_OUT_V[15] = 2.63854453;
    CURVE_IN_V[16] = 1.57779148;  CURVE_OUT_V[16] = 2.59325607;
    CURVE_IN_V[17] = 1.58650856;  CURVE_OUT_V[17] = 2.56728184;
    CURVE_IN_V[18] = 1.59522564;  CURVE_OUT_V[18] = 2.53840085;
    CURVE_IN_V[19] = 1.60394272;  CURVE_OUT_V[19] = 2.50590595;
    CURVE_IN_V[20] = 1.6126598;  CURVE_OUT_V[20] = 2.46895687;
    CURVE_IN_V[21] = 1.62137688;  CURVE_OUT_V[21] = 2.4267618;
    CURVE_IN_V[22] = 1.63009396;  CURVE_OUT_V[22] = 2.37895615;
    CURVE_IN_V[23] = 1.63881104;  CURVE_OUT_V[23] = 2.3258509;
    CURVE_IN_V[24] = 1.64752812;  CURVE_OUT_V[24] = 2.2681741;
    CURVE_IN_V[25] = 1.6562452;  CURVE_OUT_V[25] = 2.20666828;
    CURVE_IN_V[26] = 1.67367936;  CURVE_OUT_V[26] = 2.07457135;
    CURVE_IN_V[27] = 1.69111352;  CURVE_OUT_V[27] = 1.93372353;
    CURVE_IN_V[28] = 1.72598184;  CURVE_OUT_V[28] = 1.64055647;
    CURVE_IN_V[29] = 1.75213308;  CURVE_OUT_V[29] = 1.42456258;
    CURVE_IN_V[30] = 1.76956724;  CURVE_OUT_V[30] = 1.28876622;
    CURVE_IN_V[31] = 1.77828432;  CURVE_OUT_V[31] = 1.22450152;
    CURVE_IN_V[32] = 1.7870014;  CURVE_OUT_V[32] = 1.16311489;
    CURVE_IN_V[33] = 1.79571848;  CURVE_OUT_V[33] = 1.10489017;
    CURVE_IN_V[34] = 1.80443556;  CURVE_OUT_V[34] = 1.05005013;
    CURVE_IN_V[35] = 1.81315264;  CURVE_OUT_V[35] = 0.998746815;
    CURVE_IN_V[36] = 1.82186972;  CURVE_OUT_V[36] = 0.951056858;
    CURVE_IN_V[37] = 1.8305868;  CURVE_OUT_V[37] = 0.906983296;
    CURVE_IN_V[38] = 1.83930388;  CURVE_OUT_V[38] = 0.866462193;
    CURVE_IN_V[39] = 1.84802096;  CURVE_OUT_V[39] = 0.829366962;
    CURVE_IN_V[40] = 1.85673804;  CURVE_OUT_V[40] = 0.795502612;
    CURVE_IN_V[41] = 1.8741722;  CURVE_OUT_V[41] = 0.736324618;
    CURVE_IN_V[42] = 1.89160636;  CURVE_OUT_V[42] = 0.686299824;
    CURVE_IN_V[43] = 1.9177576;  CURVE_OUT_V[43] = 0.623389494;
    CURVE_IN_V[44] = 1.94390884;  CURVE_OUT_V[44] = 0.570564958;
    CURVE_IN_V[45] = 1.97877716;  CURVE_OUT_V[45] = 0.510833711;
    CURVE_IN_V[46] = 2.02236256;  CURVE_OUT_V[46] = 0.448098297;
    CURVE_IN_V[47] = 2.07466504;  CURVE_OUT_V[47] = 0.384936062;
    CURVE_IN_V[48] = 2.1356846;  CURVE_OUT_V[48] = 0.323008581;
    CURVE_IN_V[49] = 2.20542124;  CURVE_OUT_V[49] = 0.263427134;
    CURVE_IN_V[50] = 2.28387496;  CURVE_OUT_V[50] = 0.207019704;
    CURVE_IN_V[51] = 2.37976284;  CURVE_OUT_V[51] = 0.149797072;
    CURVE_IN_V[52] = 2.4843678;  CURVE_OUT_V[52] = 0.0993195893;
    CURVE_IN_V[53] = 2.59768984;  CURVE_OUT_V[53] = 0.0560855393;
    CURVE_IN_V[54] = 2.7022948;  CURVE_OUT_V[54] = 0.0262961766;
    CURVE_IN_V[55] = 2.79818268;  CURVE_OUT_V[55] = 0.00895203628;
    CURVE_IN_V[56] = 2.90278764;  CURVE_OUT_V[56] = 0.00147255222;
    CURVE_IN_V[57] = 3.47811492;  CURVE_OUT_V[57] = 2.25931036e-09;
    curve_loaded = 1'b1;
  endfunction


  // Pin capacitance of in_v, published on in_c with a pin count of 1 (see NOTE 16).
  localparam real C_PIN_IN = 2.405079935e-14;  // F, measured (see NOTE 16)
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
//         driven rail to rail and back by a ramp of 209.9 ps 10%-90%, as
//         (charge in on the rise - charge in on the fall) / (2 x swing),
//         which cancels static conduction. Override per instance, e.g.
//         #(.C_LOAD_F(3.996e-13)) for twice the default; 0.0 is the block's
//         own deck with nothing attached.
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
//         C_LOAD_F's by more than LOAD_ALLOW_S, 7.89 ps (the load axis's own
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
//         (1017 ps, the longest edge in the table). The DC transfer is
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
//         is 7.89 ps linear in load and 73 ps linear in log(load). Outside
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
// NOTE 12. DC transfer curve. A piecewise-linear curve on N_CURVE = 58
//          breakpoints, chosen at generation time from an ngspice DC sweep of
//          400 points: dense where the curve bends, sparse on the rails.
//          Linear interpolation between breakpoints stays within 0.001435 V
//          of every sweep point, the bound the model card states for the DC
//          table (table_interp: 1.1 x the interpolation error of a uniform
//          401-point table). The actual worst error is 0.001429 V, at 2.327 V
//          input. The end points, the sweep point nearest V_THRESHOLD and the
//          one whose output is nearest V_MID are always breakpoints.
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
// NOTE 16. Pin capacitance of in: 24.05 fF. Measured in ngspice on the block
//          alone at instance ro_vco/xinv12 of the parent netlist, its
//          supplies at their DC levels, the pin driven 2.259e-09 V to 3.3 V
//          and back by a ramp of 209.9 ps 10%-90%, as (charge in on the rise
//          - charge in on the fall) / (2 x swing), which cancels static
//          conduction (residual 0.26% of the capacitive charge). The block's
//          own output is at the load the parent puts on it (ro_vco/aout 199.8
//          fF): the Miller charge through the gate-drain capacitance depends
//          on how far the output moves during the input ramp.
//
// NOTE 17. Superposition. No receiver on aout publishes a pin capacitance, so
//          the load net carries only what a composition publishes and
//          C_LOAD_F stays the load.
