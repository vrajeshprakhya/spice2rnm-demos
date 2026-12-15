`timescale 1fs/1fs
// inv1: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 336.9 ps rising, 222.1 ps falling), 0.5x..2x.
// Load: C_LOAD_F, default 40.72 fF measured in the parent netlist (see NOTE 1).
// Supply, ground and body pins are declared but not read (see NOTE 2).

module inv1 #(
  parameter real C_LOAD_F = 4.072e-14  // F, output load (see NOTE 1)
) (
  input  wreal dd_v,   // unused: not a signal path for this block: the model is from in to out
  input  wreal ss_v,   // unused: not a signal path for this block: the model is from in to out
  input  wreal sub_v,   // unused: not a signal path for this block: the model is from in to out
  input  wreal well_v,   // unused: not a signal path for this block: the model is from in to out
  input  wreal in_v,
  output wreal out_v
);

  // A procedure cannot assign a net: the logic writes out_v__d and this assign drives out_v.
  real out_v__d;
  assign out_v = out_v__d;

  // Switching point and rails, from the measured static curve (see NOTE 3)
  localparam real V_THRESHOLD = 1.750091783;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999946;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 4.53294985e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999732;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.835159936;  // V, 10%-90% of the characterized input range, 0.0..3.54394992 V

  // Edge timing by input slew (see NOTE 4)
  localparam int  N_SLEW    = 5;                // table entries
  localparam int  N_LEVELS  = 8;                // output steps per edge (see NOTE 5)
  localparam real T_JOIN_S  = 8.422802757e-10;  // s, longest input-event gap read as one ramp (see NOTE 6)
  localparam real T_QUIET_S = 4.796976313e-10;  // s, settle delay for a change that does not cross (see NOTE 7)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Load axis (see NOTE 8)
  localparam int  N_LOAD    = 5;  // table entries

  // Slew x load tables, set by their initializers and never written (see NOTE 9)
  real SLEW_S [0:N_SLEW-1] = '{1.110699997e-10, 1.743147881e-10, 2.735720307e-10, 4.293477149e-10, 6.738242205e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 2.036e-14, 4.072e-14, 8.144e-14, 1.629e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.38969079e-11, 3.93005751e-11, 4.542987412e-11, 5.226576313e-11, 5.971757154e-11},
    '{6.635261652e-11, 7.850350082e-11, 9.320366905e-11, 1.10261762e-10, 1.297651675e-10},
    '{9.094081053e-11, 1.062859267e-10, 1.264629701e-10, 1.509505454e-10, 1.794248362e-10},
    '{1.405252053e-10, 1.551392553e-10, 1.791694414e-10, 2.138341939e-10, 2.562266397e-10},
    '{2.404070565e-10, 2.542980499e-10, 2.770418621e-10, 3.143233876e-10, 3.729846215e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.120449258e-11, 4.567609363e-11, 5.141014413e-11, 5.816821203e-11, 6.574643149e-11},
    '{8.937531217e-11, 9.880767485e-11, 1.099760768e-10, 1.248290525e-10, 1.434993552e-10},
    '{1.337810827e-10, 1.4289733e-10, 1.58420907e-10, 1.774368614e-10, 2.022974641e-10},
    '{2.23308042e-10, 2.312237255e-10, 2.455244138e-10, 2.707487634e-10, 3.041084989e-10},
    '{4.028700135e-10, 4.09843068e-10, 4.22199427e-10, 4.441582485e-10, 4.827600144e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.454279872e-11, 3.288862114e-11, 4.479812158e-11, 6.176132748e-11, 8.608536991e-11},
    '{4.410532012e-11, 5.349654973e-11, 6.862645554e-11, 9.09935876e-11, 1.228568449e-10},
    '{6.70257285e-11, 7.337122767e-11, 8.744876955e-11, 1.115355318e-10, 1.473418614e-10},
    '{1.182833741e-10, 1.203728583e-10, 1.288817189e-10, 1.491074167e-10, 1.870423039e-10},
    '{2.248085804e-10, 2.248086381e-10, 2.261992694e-10, 2.364028924e-10, 2.640465014e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.91433548e-11, 3.551249313e-11, 4.600300129e-11, 6.169381221e-11, 8.453519196e-11},
    '{6.915545274e-11, 7.557240381e-11, 8.779495419e-11, 1.050390465e-10, 1.327819865e-10},
    '{1.130909716e-10, 1.169890051e-10, 1.264420492e-10, 1.450599683e-10, 1.730143484e-10},
    '{2.058916755e-10, 2.05964499e-10, 2.106698843e-10, 2.238731115e-10, 2.51159946e-10},
    '{3.920425084e-10, 3.920427185e-10, 3.920428895e-10, 3.960854215e-10, 4.133931298e-10}};

  // State
  real         in_prev;               // V, input at the previous input event
  real         t_prev_s;              // s, time of the previous input event
  bit          in_above;              // input side of V_THRESHOLD
  bit          edge_active;           // an edge process is running
  bit          slew_reported;         // clamp warning already given
  bit          rows_ready = 1'b0;     // the per-slew rows at C_LOAD_F are set
  real t_pd_rise_row_s [0:N_SLEW-1];  // s, T_PD_RISE_S at C_LOAD_F
  real t_pd_fall_row_s [0:N_SLEW-1];  // s, T_PD_FALL_S at C_LOAD_F
  real tau_rise_row_s  [0:N_SLEW-1];  // s, TAU_RISE_S at C_LOAD_F
  real tau_fall_row_s  [0:N_SLEW-1];  // s, TAU_FALL_S at C_LOAD_F
  int unsigned plan_id;               // a running process stops when this moves on (see NOTE 10)
  real CURVE_IN_V  [0:400];           // V, DC sweep input points, uniform (see NOTE 11)
  real CURVE_OUT_V [0:400];           // V, output at each point
  bit  curve_loaded = 1'b0;           // set once load_curve() has filled the table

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

  // The per-slew rows at C_LOAD_F: linear in load, C_LOAD_F clamped to LOAD_F (see NOTE 8).
  function automatic void pick_load_rows();
    real c, f;
    int  k;
    c = C_LOAD_F;
    if (c < LOAD_F[0] || c > LOAD_F[N_LOAD-1]) begin
`ifndef SPICE2RNM_NO_ASSERT
      $warning("%m: C_LOAD_F = %0.4g F is outside the characterized %0.4g..%0.4g F; delay and time constant are held at the nearest table end. Reported once.", c, LOAD_F[0], LOAD_F[N_LOAD-1]);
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

  // Wait until absolute time t_s; no wait if it has passed.
  task automatic wait_until(input real t_s);
    real dt_s;
    dt_s = t_s - $realtime / FS_PER_S;
    if (dt_s > 0.0) #(dt_s * FS_PER_S);
  endtask

  // One output edge: N_LEVELS steps along an exponential that crosses V_MID at t0_s + tau_s*LN2.
  task automatic run_edge(input int unsigned plan, input bit rising,
                          input real t0_s, input real tau_s);
    real v_from, v_to, v_level;
    edge_active = 1'b1;
    v_from = rising ? V_LOW : V_HIGH;
    v_to   = rising ? V_HIGH : V_LOW;
    for (int j = 0; j < N_LEVELS; j++) begin
      wait_until(t0_s + tau_s * $ln(real'(N_LEVELS) / (N_LEVELS - j)));
      if (plan != plan_id) return;
      v_level = v_from + (v_to - v_from) * (j + 0.5) / N_LEVELS;
      // Steps never move the output away from v_to (see NOTE 12).
      if (rising ? (v_level > out_v__d) : (v_level < out_v__d)) out_v__d = v_level;
    end
    wait_until(t0_s + tau_s * $ln(2.0 * N_LEVELS));
    if (plan != plan_id) return;
    out_v__d = static_curve(in_v);
    edge_active = 1'b0;
  endtask

  // A change that does not cross V_THRESHOLD: settle on the static curve once the input is quiet.
  task automatic settle(input int unsigned plan);
    #(T_QUIET_S * FS_PER_S);
    if (plan != plan_id) return;
    out_v__d = static_curve(in_v);
  endtask

  // Rest at the operating point: the static curve's value at the present input.
  function automatic void rest_at_operating_point();
    if (!rows_ready) pick_load_rows();
    in_above = (in_v > V_THRESHOLD);
    out_v__d = static_curve(in_v);
  endfunction

  always @(in_v) begin : on_input
    real t_now_s, slope, t_cross_s, slew_s, t_pd_s, tau_s;
    bit  above, rising;
    t_now_s = $realtime / FS_PER_S;
    above = (in_v > V_THRESHOLD);
    if (t_now_s == 0.0) begin
      // Time zero is the operating point (see NOTE 13).
      rest_at_operating_point();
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
      plan_id++;
      // The exponential may start before the crossing (see NOTE 14).
      fork run_edge(plan_id, rising, t_cross_s + t_pd_s - tau_s * LN2, tau_s); join_none
    end else if (!edge_active) begin
      plan_id++;
      fork settle(plan_id); join_none
    end
    in_prev = in_v;
    t_prev_s = t_now_s;
  end

  // Before the first input event, rest at the operating point.
  initial rest_at_operating_point();

`ifndef SPICE2RNM_NO_ASSERT
  // Checks: input inside the characterized range, output not NaN; each reports once.
  localparam real DOMAIN_LO  = 0.0;
  localparam real DOMAIN_HI  = 3.54394992;
  localparam real DOMAIN_EPS = 0.0; // exact: the characterization ramps stay inside it
  bit domain_reported = 1'b0;

  always @(in_v) begin : domain_check
    a_input_domain: assert (in_v >= DOMAIN_LO - DOMAIN_EPS && in_v <= DOMAIN_HI + DOMAIN_EPS)
    else if (!domain_reported) begin
      domain_reported = 1'b1;
      $warning("%m: input %0.6g V is outside the characterized range %0.6g..%0.6g V. static_curve clamps there, so this model keeps running and returns the endpoint value -- it is not extrapolating, and it is no longer evidence. Reported once.",
               in_v, DOMAIN_LO, DOMAIN_HI);
    end
  end

  bit nan_reported = 1'b0;

  always @(out_v) begin : output_health
    // NaN is the one value that is not equal to itself.
    a_output_finite: assert (out_v == out_v)
    else if (!nan_reported) begin
      nan_reported = 1'b1;
      $error("%m: output is NaN -- the input that produced it was NaN. Reported once.");
    end
  end
`endif

  // DC transfer curve table: one (input, output) point per row, volts (see NOTE 11).
  function automatic void load_curve();
    CURVE_IN_V[  0] = 0.0;  CURVE_OUT_V[  0] = 3.29999946;
    CURVE_IN_V[  1] = 0.0088598748;  CURVE_OUT_V[  1] = 3.29999933;
    CURVE_IN_V[  2] = 0.0177197496;  CURVE_OUT_V[  2] = 3.299999161;
    CURVE_IN_V[  3] = 0.0265796244;  CURVE_OUT_V[  3] = 3.299998952;
    CURVE_IN_V[  4] = 0.0354394992;  CURVE_OUT_V[  4] = 3.299998693;
    CURVE_IN_V[  5] = 0.044299374;  CURVE_OUT_V[  5] = 3.299998374;
    CURVE_IN_V[  6] = 0.0531592488;  CURVE_OUT_V[  6] = 3.299997976;
    CURVE_IN_V[  7] = 0.0620191236;  CURVE_OUT_V[  7] = 3.299997489;
    CURVE_IN_V[  8] = 0.0708789984;  CURVE_OUT_V[  8] = 3.299996872;
    CURVE_IN_V[  9] = 0.0797388732;  CURVE_OUT_V[  9] = 3.299996117;
    CURVE_IN_V[ 10] = 0.088598748;  CURVE_OUT_V[ 10] = 3.299995164;
    CURVE_IN_V[ 11] = 0.0974586228;  CURVE_OUT_V[ 11] = 3.299994002;
    CURVE_IN_V[ 12] = 0.1063184976;  CURVE_OUT_V[ 12] = 3.299992554;
    CURVE_IN_V[ 13] = 0.1151783724;  CURVE_OUT_V[ 13] = 3.299990759;
    CURVE_IN_V[ 14] = 0.1240382472;  CURVE_OUT_V[ 14] = 3.299988548;
    CURVE_IN_V[ 15] = 0.132898122;  CURVE_OUT_V[ 15] = 3.299985814;
    CURVE_IN_V[ 16] = 0.1417579968;  CURVE_OUT_V[ 16] = 3.299982446;
    CURVE_IN_V[ 17] = 0.1506178716;  CURVE_OUT_V[ 17] = 3.299978289;
    CURVE_IN_V[ 18] = 0.1594777464;  CURVE_OUT_V[ 18] = 3.299973192;
    CURVE_IN_V[ 19] = 0.1683376212;  CURVE_OUT_V[ 19] = 3.299966931;
    CURVE_IN_V[ 20] = 0.177197496;  CURVE_OUT_V[ 20] = 3.299959258;
    CURVE_IN_V[ 21] = 0.1860573708;  CURVE_OUT_V[ 21] = 3.299949859;
    CURVE_IN_V[ 22] = 0.1949172456;  CURVE_OUT_V[ 22] = 3.299938389;
    CURVE_IN_V[ 23] = 0.2037771204;  CURVE_OUT_V[ 23] = 3.299924395;
    CURVE_IN_V[ 24] = 0.2126369952;  CURVE_OUT_V[ 24] = 3.299907365;
    CURVE_IN_V[ 25] = 0.22149687;  CURVE_OUT_V[ 25] = 3.29988668;
    CURVE_IN_V[ 26] = 0.2303567448;  CURVE_OUT_V[ 26] = 3.299861593;
    CURVE_IN_V[ 27] = 0.2392166196;  CURVE_OUT_V[ 27] = 3.299831238;
    CURVE_IN_V[ 28] = 0.2480764944;  CURVE_OUT_V[ 28] = 3.299794592;
    CURVE_IN_V[ 29] = 0.2569363692;  CURVE_OUT_V[ 29] = 3.299750429;
    CURVE_IN_V[ 30] = 0.265796244;  CURVE_OUT_V[ 30] = 3.299697341;
    CURVE_IN_V[ 31] = 0.2746561188;  CURVE_OUT_V[ 31] = 3.29963367;
    CURVE_IN_V[ 32] = 0.2835159936;  CURVE_OUT_V[ 32] = 3.299557507;
    CURVE_IN_V[ 33] = 0.2923758684;  CURVE_OUT_V[ 33] = 3.299466644;
    CURVE_IN_V[ 34] = 0.3012357432;  CURVE_OUT_V[ 34] = 3.299358554;
    CURVE_IN_V[ 35] = 0.310095618;  CURVE_OUT_V[ 35] = 3.299230403;
    CURVE_IN_V[ 36] = 0.3189554928;  CURVE_OUT_V[ 36] = 3.299079006;
    CURVE_IN_V[ 37] = 0.3278153676;  CURVE_OUT_V[ 37] = 3.298900866;
    CURVE_IN_V[ 38] = 0.3366752424;  CURVE_OUT_V[ 38] = 3.298692151;
    CURVE_IN_V[ 39] = 0.3455351172;  CURVE_OUT_V[ 39] = 3.298448803;
    CURVE_IN_V[ 40] = 0.354394992;  CURVE_OUT_V[ 40] = 3.298166534;
    CURVE_IN_V[ 41] = 0.3632548668;  CURVE_OUT_V[ 41] = 3.297840948;
    CURVE_IN_V[ 42] = 0.3721147416;  CURVE_OUT_V[ 42] = 3.297467611;
    CURVE_IN_V[ 43] = 0.3809746164;  CURVE_OUT_V[ 43] = 3.297042203;
    CURVE_IN_V[ 44] = 0.3898344912;  CURVE_OUT_V[ 44] = 3.296560594;
    CURVE_IN_V[ 45] = 0.398694366;  CURVE_OUT_V[ 45] = 3.296018978;
    CURVE_IN_V[ 46] = 0.4075542408;  CURVE_OUT_V[ 46] = 3.295413998;
    CURVE_IN_V[ 47] = 0.4164141156;  CURVE_OUT_V[ 47] = 3.294742808;
    CURVE_IN_V[ 48] = 0.4252739904;  CURVE_OUT_V[ 48] = 3.294003174;
    CURVE_IN_V[ 49] = 0.4341338652;  CURVE_OUT_V[ 49] = 3.293193495;
    CURVE_IN_V[ 50] = 0.44299374;  CURVE_OUT_V[ 50] = 3.292312853;
    CURVE_IN_V[ 51] = 0.4518536148;  CURVE_OUT_V[ 51] = 3.291360982;
    CURVE_IN_V[ 52] = 0.4607134896;  CURVE_OUT_V[ 52] = 3.290338207;
    CURVE_IN_V[ 53] = 0.4695733644;  CURVE_OUT_V[ 53] = 3.289245446;
    CURVE_IN_V[ 54] = 0.4784332392;  CURVE_OUT_V[ 54] = 3.288084106;
    CURVE_IN_V[ 55] = 0.487293114;  CURVE_OUT_V[ 55] = 3.286855993;
    CURVE_IN_V[ 56] = 0.4961529888;  CURVE_OUT_V[ 56] = 3.285563246;
    CURVE_IN_V[ 57] = 0.5050128636;  CURVE_OUT_V[ 57] = 3.284208229;
    CURVE_IN_V[ 58] = 0.5138727384;  CURVE_OUT_V[ 58] = 3.282793479;
    CURVE_IN_V[ 59] = 0.5227326132;  CURVE_OUT_V[ 59] = 3.281321608;
    CURVE_IN_V[ 60] = 0.531592488;  CURVE_OUT_V[ 60] = 3.279795236;
    CURVE_IN_V[ 61] = 0.5404523628;  CURVE_OUT_V[ 61] = 3.278216941;
    CURVE_IN_V[ 62] = 0.5493122376;  CURVE_OUT_V[ 62] = 3.276589218;
    CURVE_IN_V[ 63] = 0.5581721124;  CURVE_OUT_V[ 63] = 3.274914446;
    CURVE_IN_V[ 64] = 0.5670319872;  CURVE_OUT_V[ 64] = 3.273194854;
    CURVE_IN_V[ 65] = 0.575891862;  CURVE_OUT_V[ 65] = 3.271432493;
    CURVE_IN_V[ 66] = 0.5847517368;  CURVE_OUT_V[ 66] = 3.269629248;
    CURVE_IN_V[ 67] = 0.5936116116;  CURVE_OUT_V[ 67] = 3.267786815;
    CURVE_IN_V[ 68] = 0.6024714864;  CURVE_OUT_V[ 68] = 3.26590672;
    CURVE_IN_V[ 69] = 0.6113313612;  CURVE_OUT_V[ 69] = 3.263990307;
    CURVE_IN_V[ 70] = 0.620191236;  CURVE_OUT_V[ 70] = 3.262038759;
    CURVE_IN_V[ 71] = 0.6290511108;  CURVE_OUT_V[ 71] = 3.260053075;
    CURVE_IN_V[ 72] = 0.6379109856;  CURVE_OUT_V[ 72] = 3.258034136;
    CURVE_IN_V[ 73] = 0.6467708604;  CURVE_OUT_V[ 73] = 3.255982664;
    CURVE_IN_V[ 74] = 0.6556307352;  CURVE_OUT_V[ 74] = 3.253899251;
    CURVE_IN_V[ 75] = 0.66449061;  CURVE_OUT_V[ 75] = 3.251784371;
    CURVE_IN_V[ 76] = 0.6733504848;  CURVE_OUT_V[ 76] = 3.249638416;
    CURVE_IN_V[ 77] = 0.6822103596;  CURVE_OUT_V[ 77] = 3.247461651;
    CURVE_IN_V[ 78] = 0.6910702344;  CURVE_OUT_V[ 78] = 3.245254266;
    CURVE_IN_V[ 79] = 0.6999301092;  CURVE_OUT_V[ 79] = 3.243016382;
    CURVE_IN_V[ 80] = 0.708789984;  CURVE_OUT_V[ 80] = 3.24074803;
    CURVE_IN_V[ 81] = 0.7176498588;  CURVE_OUT_V[ 81] = 3.238449203;
    CURVE_IN_V[ 82] = 0.7265097336;  CURVE_OUT_V[ 82] = 3.236119819;
    CURVE_IN_V[ 83] = 0.7353696084;  CURVE_OUT_V[ 83] = 3.233759748;
    CURVE_IN_V[ 84] = 0.7442294832;  CURVE_OUT_V[ 84] = 3.231368828;
    CURVE_IN_V[ 85] = 0.753089358;  CURVE_OUT_V[ 85] = 3.228946841;
    CURVE_IN_V[ 86] = 0.7619492328;  CURVE_OUT_V[ 86] = 3.226493544;
    CURVE_IN_V[ 87] = 0.7708091076;  CURVE_OUT_V[ 87] = 3.224008643;
    CURVE_IN_V[ 88] = 0.7796689824;  CURVE_OUT_V[ 88] = 3.221491829;
    CURVE_IN_V[ 89] = 0.7885288572;  CURVE_OUT_V[ 89] = 3.218942763;
    CURVE_IN_V[ 90] = 0.797388732;  CURVE_OUT_V[ 90] = 3.216361067;
    CURVE_IN_V[ 91] = 0.8062486068;  CURVE_OUT_V[ 91] = 3.213746355;
    CURVE_IN_V[ 92] = 0.8151084816;  CURVE_OUT_V[ 92] = 3.211098208;
    CURVE_IN_V[ 93] = 0.8239683564;  CURVE_OUT_V[ 93] = 3.208416184;
    CURVE_IN_V[ 94] = 0.8328282312;  CURVE_OUT_V[ 94] = 3.205699814;
    CURVE_IN_V[ 95] = 0.841688106;  CURVE_OUT_V[ 95] = 3.202948613;
    CURVE_IN_V[ 96] = 0.8505479808;  CURVE_OUT_V[ 96] = 3.20016208;
    CURVE_IN_V[ 97] = 0.8594078556;  CURVE_OUT_V[ 97] = 3.197339679;
    CURVE_IN_V[ 98] = 0.8682677304;  CURVE_OUT_V[ 98] = 3.194480863;
    CURVE_IN_V[ 99] = 0.8771276052;  CURVE_OUT_V[ 99] = 3.191585057;
    CURVE_IN_V[100] = 0.88598748;  CURVE_OUT_V[100] = 3.188651667;
    CURVE_IN_V[101] = 0.8948473548;  CURVE_OUT_V[101] = 3.185680069;
    CURVE_IN_V[102] = 0.9037072296;  CURVE_OUT_V[102] = 3.18266962;
    CURVE_IN_V[103] = 0.9125671044;  CURVE_OUT_V[103] = 3.179619651;
    CURVE_IN_V[104] = 0.9214269792;  CURVE_OUT_V[104] = 3.176529474;
    CURVE_IN_V[105] = 0.930286854;  CURVE_OUT_V[105] = 3.173398364;
    CURVE_IN_V[106] = 0.9391467288;  CURVE_OUT_V[106] = 3.170225572;
    CURVE_IN_V[107] = 0.9480066036;  CURVE_OUT_V[107] = 3.16701033;
    CURVE_IN_V[108] = 0.9568664784;  CURVE_OUT_V[108] = 3.163751825;
    CURVE_IN_V[109] = 0.9657263532;  CURVE_OUT_V[109] = 3.160449214;
    CURVE_IN_V[110] = 0.974586228;  CURVE_OUT_V[110] = 3.157101635;
    CURVE_IN_V[111] = 0.9834461028;  CURVE_OUT_V[111] = 3.153708173;
    CURVE_IN_V[112] = 0.9923059776;  CURVE_OUT_V[112] = 3.150267897;
    CURVE_IN_V[113] = 1.001165852;  CURVE_OUT_V[113] = 3.146779815;
    CURVE_IN_V[114] = 1.010025727;  CURVE_OUT_V[114] = 3.143242916;
    CURVE_IN_V[115] = 1.018885602;  CURVE_OUT_V[115] = 3.13965613;
    CURVE_IN_V[116] = 1.027745477;  CURVE_OUT_V[116] = 3.136018357;
    CURVE_IN_V[117] = 1.036605352;  CURVE_OUT_V[117] = 3.132328448;
    CURVE_IN_V[118] = 1.045465226;  CURVE_OUT_V[118] = 3.128585196;
    CURVE_IN_V[119] = 1.054325101;  CURVE_OUT_V[119] = 3.124787351;
    CURVE_IN_V[120] = 1.063184976;  CURVE_OUT_V[120] = 3.120933611;
    CURVE_IN_V[121] = 1.072044851;  CURVE_OUT_V[121] = 3.117022608;
    CURVE_IN_V[122] = 1.080904726;  CURVE_OUT_V[122] = 3.113052923;
    CURVE_IN_V[123] = 1.0897646;  CURVE_OUT_V[123] = 3.109023066;
    CURVE_IN_V[124] = 1.098624475;  CURVE_OUT_V[124] = 3.104931491;
    CURVE_IN_V[125] = 1.10748435;  CURVE_OUT_V[125] = 3.100776577;
    CURVE_IN_V[126] = 1.116344225;  CURVE_OUT_V[126] = 3.096556615;
    CURVE_IN_V[127] = 1.1252041;  CURVE_OUT_V[127] = 3.092269841;
    CURVE_IN_V[128] = 1.134063974;  CURVE_OUT_V[128] = 3.087914383;
    CURVE_IN_V[129] = 1.142923849;  CURVE_OUT_V[129] = 3.083488298;
    CURVE_IN_V[130] = 1.151783724;  CURVE_OUT_V[130] = 3.078989545;
    CURVE_IN_V[131] = 1.160643599;  CURVE_OUT_V[131] = 3.07441597;
    CURVE_IN_V[132] = 1.169503474;  CURVE_OUT_V[132] = 3.06976533;
    CURVE_IN_V[133] = 1.178363348;  CURVE_OUT_V[133] = 3.06503526;
    CURVE_IN_V[134] = 1.187223223;  CURVE_OUT_V[134] = 3.060223273;
    CURVE_IN_V[135] = 1.196083098;  CURVE_OUT_V[135] = 3.05532675;
    CURVE_IN_V[136] = 1.204942973;  CURVE_OUT_V[136] = 3.050342942;
    CURVE_IN_V[137] = 1.213802848;  CURVE_OUT_V[137] = 3.045268948;
    CURVE_IN_V[138] = 1.222662722;  CURVE_OUT_V[138] = 3.040101699;
    CURVE_IN_V[139] = 1.231522597;  CURVE_OUT_V[139] = 3.034837977;
    CURVE_IN_V[140] = 1.240382472;  CURVE_OUT_V[140] = 3.029474361;
    CURVE_IN_V[141] = 1.249242347;  CURVE_OUT_V[141] = 3.024007244;
    CURVE_IN_V[142] = 1.258102222;  CURVE_OUT_V[142] = 3.018432802;
    CURVE_IN_V[143] = 1.266962096;  CURVE_OUT_V[143] = 3.01274699;
    CURVE_IN_V[144] = 1.275821971;  CURVE_OUT_V[144] = 3.006945497;
    CURVE_IN_V[145] = 1.284681846;  CURVE_OUT_V[145] = 3.001023766;
    CURVE_IN_V[146] = 1.293541721;  CURVE_OUT_V[146] = 2.994976934;
    CURVE_IN_V[147] = 1.302401596;  CURVE_OUT_V[147] = 2.988799825;
    CURVE_IN_V[148] = 1.31126147;  CURVE_OUT_V[148] = 2.982486925;
    CURVE_IN_V[149] = 1.320121345;  CURVE_OUT_V[149] = 2.97603233;
    CURVE_IN_V[150] = 1.32898122;  CURVE_OUT_V[150] = 2.96942973;
    CURVE_IN_V[151] = 1.337841095;  CURVE_OUT_V[151] = 2.962672371;
    CURVE_IN_V[152] = 1.34670097;  CURVE_OUT_V[152] = 2.95575299;
    CURVE_IN_V[153] = 1.355560844;  CURVE_OUT_V[153] = 2.948663778;
    CURVE_IN_V[154] = 1.364420719;  CURVE_OUT_V[154] = 2.941396321;
    CURVE_IN_V[155] = 1.373280594;  CURVE_OUT_V[155] = 2.933941538;
    CURVE_IN_V[156] = 1.382140469;  CURVE_OUT_V[156] = 2.926289602;
    CURVE_IN_V[157] = 1.391000344;  CURVE_OUT_V[157] = 2.918429843;
    CURVE_IN_V[158] = 1.399860218;  CURVE_OUT_V[158] = 2.910350664;
    CURVE_IN_V[159] = 1.408720093;  CURVE_OUT_V[159] = 2.90203942;
    CURVE_IN_V[160] = 1.417579968;  CURVE_OUT_V[160] = 2.89348228;
    CURVE_IN_V[161] = 1.426439843;  CURVE_OUT_V[161] = 2.884664086;
    CURVE_IN_V[162] = 1.435299718;  CURVE_OUT_V[162] = 2.875568151;
    CURVE_IN_V[163] = 1.444159592;  CURVE_OUT_V[163] = 2.866176046;
    CURVE_IN_V[164] = 1.453019467;  CURVE_OUT_V[164] = 2.856467348;
    CURVE_IN_V[165] = 1.461879342;  CURVE_OUT_V[165] = 2.846419322;
    CURVE_IN_V[166] = 1.470739217;  CURVE_OUT_V[166] = 2.836006542;
    CURVE_IN_V[167] = 1.479599092;  CURVE_OUT_V[167] = 2.825200457;
    CURVE_IN_V[168] = 1.488458966;  CURVE_OUT_V[168] = 2.813968819;
    CURVE_IN_V[169] = 1.497318841;  CURVE_OUT_V[169] = 2.802274974;
    CURVE_IN_V[170] = 1.506178716;  CURVE_OUT_V[170] = 2.790077035;
    CURVE_IN_V[171] = 1.515038591;  CURVE_OUT_V[171] = 2.777326766;
    CURVE_IN_V[172] = 1.523898466;  CURVE_OUT_V[172] = 2.763968186;
    CURVE_IN_V[173] = 1.53275834;  CURVE_OUT_V[173] = 2.749935771;
    CURVE_IN_V[174] = 1.541618215;  CURVE_OUT_V[174] = 2.735152066;
    CURVE_IN_V[175] = 1.55047809;  CURVE_OUT_V[175] = 2.719524525;
    CURVE_IN_V[176] = 1.559337965;  CURVE_OUT_V[176] = 2.702941218;
    CURVE_IN_V[177] = 1.56819784;  CURVE_OUT_V[177] = 2.685264929;
    CURVE_IN_V[178] = 1.577057714;  CURVE_OUT_V[178] = 2.666324847;
    CURVE_IN_V[179] = 1.585917589;  CURVE_OUT_V[179] = 2.645904834;
    CURVE_IN_V[180] = 1.594777464;  CURVE_OUT_V[180] = 2.623726571;
    CURVE_IN_V[181] = 1.603637339;  CURVE_OUT_V[181] = 2.599425657;
    CURVE_IN_V[182] = 1.612497214;  CURVE_OUT_V[182] = 2.572519473;
    CURVE_IN_V[183] = 1.621357088;  CURVE_OUT_V[183] = 2.542371319;
    CURVE_IN_V[184] = 1.630216963;  CURVE_OUT_V[184] = 2.508177097;
    CURVE_IN_V[185] = 1.639076838;  CURVE_OUT_V[185] = 2.46905089;
    CURVE_IN_V[186] = 1.647936713;  CURVE_OUT_V[186] = 2.424307993;
    CURVE_IN_V[187] = 1.656796588;  CURVE_OUT_V[187] = 2.373834708;
    CURVE_IN_V[188] = 1.665656462;  CURVE_OUT_V[188] = 2.318140416;
    CURVE_IN_V[189] = 1.674516337;  CURVE_OUT_V[189] = 2.258009833;
    CURVE_IN_V[190] = 1.683376212;  CURVE_OUT_V[190] = 2.194181895;
    CURVE_IN_V[191] = 1.692236087;  CURVE_OUT_V[191] = 2.127276049;
    CURVE_IN_V[192] = 1.701095962;  CURVE_OUT_V[192] = 2.057833256;
    CURVE_IN_V[193] = 1.709955836;  CURVE_OUT_V[193] = 1.986356225;
    CURVE_IN_V[194] = 1.718815711;  CURVE_OUT_V[194] = 1.9133293;
    CURVE_IN_V[195] = 1.727675586;  CURVE_OUT_V[195] = 1.839226118;
    CURVE_IN_V[196] = 1.736535461;  CURVE_OUT_V[196] = 1.764512304;
    CURVE_IN_V[197] = 1.745395336;  CURVE_OUT_V[197] = 1.689646677;
    CURVE_IN_V[198] = 1.75425521;  CURVE_OUT_V[198] = 1.615082035;
    CURVE_IN_V[199] = 1.763115085;  CURVE_OUT_V[199] = 1.541265449;
    CURVE_IN_V[200] = 1.77197496;  CURVE_OUT_V[200] = 1.468637525;
    CURVE_IN_V[201] = 1.780834835;  CURVE_OUT_V[201] = 1.397629944;
    CURVE_IN_V[202] = 1.78969471;  CURVE_OUT_V[202] = 1.328660565;
    CURVE_IN_V[203] = 1.798554584;  CURVE_OUT_V[203] = 1.262125682;
    CURVE_IN_V[204] = 1.807414459;  CURVE_OUT_V[204] = 1.198389477;
    CURVE_IN_V[205] = 1.816274334;  CURVE_OUT_V[205] = 1.137771287;
    CURVE_IN_V[206] = 1.825134209;  CURVE_OUT_V[206] = 1.080532233;
    CURVE_IN_V[207] = 1.833994084;  CURVE_OUT_V[207] = 1.026863439;
    CURVE_IN_V[208] = 1.842853958;  CURVE_OUT_V[208] = 0.9768784481;
    CURVE_IN_V[209] = 1.851713833;  CURVE_OUT_V[209] = 0.9306119801;
    CURVE_IN_V[210] = 1.860573708;  CURVE_OUT_V[210] = 0.8880243917;
    CURVE_IN_V[211] = 1.869433583;  CURVE_OUT_V[211] = 0.8490059237;
    CURVE_IN_V[212] = 1.878293458;  CURVE_OUT_V[212] = 0.8133732612;
    CURVE_IN_V[213] = 1.887153332;  CURVE_OUT_V[213] = 0.780863517;
    CURVE_IN_V[214] = 1.896013207;  CURVE_OUT_V[214] = 0.7511464632;
    CURVE_IN_V[215] = 1.904873082;  CURVE_OUT_V[215] = 0.7238632808;
    CURVE_IN_V[216] = 1.913732957;  CURVE_OUT_V[216] = 0.698670986;
    CURVE_IN_V[217] = 1.922592832;  CURVE_OUT_V[217] = 0.6752694667;
    CURVE_IN_V[218] = 1.931452706;  CURVE_OUT_V[218] = 0.6534083408;
    CURVE_IN_V[219] = 1.940312581;  CURVE_OUT_V[219] = 0.6328825931;
    CURVE_IN_V[220] = 1.949172456;  CURVE_OUT_V[220] = 0.6135247661;
    CURVE_IN_V[221] = 1.958032331;  CURVE_OUT_V[221] = 0.5951973395;
    CURVE_IN_V[222] = 1.966892206;  CURVE_OUT_V[222] = 0.5777864024;
    CURVE_IN_V[223] = 1.97575208;  CURVE_OUT_V[223] = 0.5611966908;
    CURVE_IN_V[224] = 1.984611955;  CURVE_OUT_V[224] = 0.5453477715;
    CURVE_IN_V[225] = 1.99347183;  CURVE_OUT_V[225] = 0.5301711167;
    CURVE_IN_V[226] = 2.002331705;  CURVE_OUT_V[226] = 0.5156078502;
    CURVE_IN_V[227] = 2.01119158;  CURVE_OUT_V[227] = 0.5016069953;
    CURVE_IN_V[228] = 2.020051454;  CURVE_OUT_V[228] = 0.4881241031;
    CURVE_IN_V[229] = 2.028911329;  CURVE_OUT_V[229] = 0.4751201645;
    CURVE_IN_V[230] = 2.037771204;  CURVE_OUT_V[230] = 0.4625607435;
    CURVE_IN_V[231] = 2.046631079;  CURVE_OUT_V[231] = 0.4504152764;
    CURVE_IN_V[232] = 2.055490954;  CURVE_OUT_V[232] = 0.4386565006;
    CURVE_IN_V[233] = 2.064350828;  CURVE_OUT_V[233] = 0.4272599877;
    CURVE_IN_V[234] = 2.073210703;  CURVE_OUT_V[234] = 0.4162037576;
    CURVE_IN_V[235] = 2.082070578;  CURVE_OUT_V[235] = 0.4054679565;
    CURVE_IN_V[236] = 2.090930453;  CURVE_OUT_V[236] = 0.3950345865;
    CURVE_IN_V[237] = 2.099790328;  CURVE_OUT_V[237] = 0.3848872778;
    CURVE_IN_V[238] = 2.108650202;  CURVE_OUT_V[238] = 0.3750110959;
    CURVE_IN_V[239] = 2.117510077;  CURVE_OUT_V[239] = 0.3653923774;
    CURVE_IN_V[240] = 2.126369952;  CURVE_OUT_V[240] = 0.3560185876;
    CURVE_IN_V[241] = 2.135229827;  CURVE_OUT_V[241] = 0.3468781985;
    CURVE_IN_V[242] = 2.144089702;  CURVE_OUT_V[242] = 0.337960584;
    CURVE_IN_V[243] = 2.152949576;  CURVE_OUT_V[243] = 0.3292559273;
    CURVE_IN_V[244] = 2.161809451;  CURVE_OUT_V[244] = 0.3207551418;
    CURVE_IN_V[245] = 2.170669326;  CURVE_OUT_V[245] = 0.3124497999;
    CURVE_IN_V[246] = 2.179529201;  CURVE_OUT_V[246] = 0.3043320708;
    CURVE_IN_V[247] = 2.188389076;  CURVE_OUT_V[247] = 0.2963946676;
    CURVE_IN_V[248] = 2.19724895;  CURVE_OUT_V[248] = 0.2886307963;
    CURVE_IN_V[249] = 2.206108825;  CURVE_OUT_V[249] = 0.2810341151;
    CURVE_IN_V[250] = 2.2149687;  CURVE_OUT_V[250] = 0.2735986962;
    CURVE_IN_V[251] = 2.223828575;  CURVE_OUT_V[251] = 0.26631899;
    CURVE_IN_V[252] = 2.23268845;  CURVE_OUT_V[252] = 0.2591897953;
    CURVE_IN_V[253] = 2.241548324;  CURVE_OUT_V[253] = 0.252206233;
    CURVE_IN_V[254] = 2.250408199;  CURVE_OUT_V[254] = 0.2453637197;
    CURVE_IN_V[255] = 2.259268074;  CURVE_OUT_V[255] = 0.2386579475;
    CURVE_IN_V[256] = 2.268127949;  CURVE_OUT_V[256] = 0.2320848624;
    CURVE_IN_V[257] = 2.276987824;  CURVE_OUT_V[257] = 0.225640648;
    CURVE_IN_V[258] = 2.285847698;  CURVE_OUT_V[258] = 0.2193217104;
    CURVE_IN_V[259] = 2.294707573;  CURVE_OUT_V[259] = 0.2131246639;
    CURVE_IN_V[260] = 2.303567448;  CURVE_OUT_V[260] = 0.2070463204;
    CURVE_IN_V[261] = 2.312427323;  CURVE_OUT_V[261] = 0.2010836816;
    CURVE_IN_V[262] = 2.321287198;  CURVE_OUT_V[262] = 0.1952339353;
    CURVE_IN_V[263] = 2.330147072;  CURVE_OUT_V[263] = 0.1894944594;
    CURVE_IN_V[264] = 2.339006947;  CURVE_OUT_V[264] = 0.1838628351;
    CURVE_IN_V[265] = 2.347866822;  CURVE_OUT_V[265] = 0.1783368867;
    CURVE_IN_V[266] = 2.356726697;  CURVE_OUT_V[266] = 0.1729147615;
    CURVE_IN_V[267] = 2.365586572;  CURVE_OUT_V[267] = 0.167595072;
    CURVE_IN_V[268] = 2.374446446;  CURVE_OUT_V[268] = 0.1623770723;
    CURVE_IN_V[269] = 2.383306321;  CURVE_OUT_V[269] = 0.1572605388;
    CURVE_IN_V[270] = 2.392166196;  CURVE_OUT_V[270] = 0.1522448069;
    CURVE_IN_V[271] = 2.401026071;  CURVE_OUT_V[271] = 0.1473275021;
    CURVE_IN_V[272] = 2.409885946;  CURVE_OUT_V[272] = 0.1425048216;
    CURVE_IN_V[273] = 2.41874582;  CURVE_OUT_V[273] = 0.137773068;
    CURVE_IN_V[274] = 2.427605695;  CURVE_OUT_V[274] = 0.1331293648;
    CURVE_IN_V[275] = 2.43646557;  CURVE_OUT_V[275] = 0.1285715269;
    CURVE_IN_V[276] = 2.445325445;  CURVE_OUT_V[276] = 0.1240977988;
    CURVE_IN_V[277] = 2.45418532;  CURVE_OUT_V[277] = 0.1197066903;
    CURVE_IN_V[278] = 2.463045194;  CURVE_OUT_V[278] = 0.1153968876;
    CURVE_IN_V[279] = 2.471905069;  CURVE_OUT_V[279] = 0.1111672061;
    CURVE_IN_V[280] = 2.480764944;  CURVE_OUT_V[280] = 0.1070165705;
    CURVE_IN_V[281] = 2.489624819;  CURVE_OUT_V[281] = 0.1029439972;
    CURVE_IN_V[282] = 2.498484694;  CURVE_OUT_V[282] = 0.09894858978;
    CURVE_IN_V[283] = 2.507344568;  CURVE_OUT_V[283] = 0.09502953491;
    CURVE_IN_V[284] = 2.516204443;  CURVE_OUT_V[284] = 0.0911861015;
    CURVE_IN_V[285] = 2.525064318;  CURVE_OUT_V[285] = 0.08741764143;
    CURVE_IN_V[286] = 2.533924193;  CURVE_OUT_V[286] = 0.08372359076;
    CURVE_IN_V[287] = 2.542784068;  CURVE_OUT_V[287] = 0.08010347245;
    CURVE_IN_V[288] = 2.551643942;  CURVE_OUT_V[288] = 0.07655689973;
    CURVE_IN_V[289] = 2.560503817;  CURVE_OUT_V[289] = 0.07308358071;
    CURVE_IN_V[290] = 2.569363692;  CURVE_OUT_V[290] = 0.06968332269;
    CURVE_IN_V[291] = 2.578223567;  CURVE_OUT_V[291] = 0.06635603779;
    CURVE_IN_V[292] = 2.587083442;  CURVE_OUT_V[292] = 0.06310174916;
    CURVE_IN_V[293] = 2.595943316;  CURVE_OUT_V[293] = 0.05992059687;
    CURVE_IN_V[294] = 2.604803191;  CURVE_OUT_V[294] = 0.05681284469;
    CURVE_IN_V[295] = 2.613663066;  CURVE_OUT_V[295] = 0.05377888644;
    CURVE_IN_V[296] = 2.622522941;  CURVE_OUT_V[296] = 0.05081925248;
    CURVE_IN_V[297] = 2.631382816;  CURVE_OUT_V[297] = 0.04793461539;
    CURVE_IN_V[298] = 2.64024269;  CURVE_OUT_V[298] = 0.04512579476;
    CURVE_IN_V[299] = 2.649102565;  CURVE_OUT_V[299] = 0.04239376056;
    CURVE_IN_V[300] = 2.65796244;  CURVE_OUT_V[300] = 0.03973963477;
    CURVE_IN_V[301] = 2.666822315;  CURVE_OUT_V[301] = 0.03716469004;
    CURVE_IN_V[302] = 2.67568219;  CURVE_OUT_V[302] = 0.03467034505;
    CURVE_IN_V[303] = 2.684542064;  CURVE_OUT_V[303] = 0.03225815584;
    CURVE_IN_V[304] = 2.693401939;  CURVE_OUT_V[304] = 0.02992980199;
    CURVE_IN_V[305] = 2.702261814;  CURVE_OUT_V[305] = 0.0276870663;
    CURVE_IN_V[306] = 2.711121689;  CURVE_OUT_V[306] = 0.02553180843;
    CURVE_IN_V[307] = 2.719981564;  CURVE_OUT_V[307] = 0.02346592995;
    CURVE_IN_V[308] = 2.728841438;  CURVE_OUT_V[308] = 0.02149133148;
    CURVE_IN_V[309] = 2.737701313;  CURVE_OUT_V[309] = 0.01960986099;
    CURVE_IN_V[310] = 2.746561188;  CURVE_OUT_V[310] = 0.01782325355;
    CURVE_IN_V[311] = 2.755421063;  CURVE_OUT_V[311] = 0.01613306256;
    CURVE_IN_V[312] = 2.764280938;  CURVE_OUT_V[312] = 0.01454058487;
    CURVE_IN_V[313] = 2.773140812;  CURVE_OUT_V[313] = 0.01304678069;
    CURVE_IN_V[314] = 2.782000687;  CURVE_OUT_V[314] = 0.01165219172;
    CURVE_IN_V[315] = 2.790860562;  CURVE_OUT_V[315] = 0.01035686167;
    CURVE_IN_V[316] = 2.799720437;  CURVE_OUT_V[316] = 0.009160262431;
    CURVE_IN_V[317] = 2.808580312;  CURVE_OUT_V[317] = 0.008061232271;
    CURVE_IN_V[318] = 2.817440186;  CURVE_OUT_V[318] = 0.007057930443;
    CURVE_IN_V[319] = 2.826300061;  CURVE_OUT_V[319] = 0.006147813127;
    CURVE_IN_V[320] = 2.835159936;  CURVE_OUT_V[320] = 0.005327634984;
    CURVE_IN_V[321] = 2.844019811;  CURVE_OUT_V[321] = 0.004593478804;
    CURVE_IN_V[322] = 2.852879686;  CURVE_OUT_V[322] = 0.00394081404;
    CURVE_IN_V[323] = 2.86173956;  CURVE_OUT_V[323] = 0.003364582736;
    CURVE_IN_V[324] = 2.870599435;  CURVE_OUT_V[324] = 0.002859308971;
    CURVE_IN_V[325] = 2.87945931;  CURVE_OUT_V[325] = 0.002419225766;
    CURVE_IN_V[326] = 2.888319185;  CURVE_OUT_V[326] = 0.002038411825;
    CURVE_IN_V[327] = 2.89717906;  CURVE_OUT_V[327] = 0.001710929435;
    CURVE_IN_V[328] = 2.906038934;  CURVE_OUT_V[328] = 0.001430954952;
    CURVE_IN_V[329] = 2.914898809;  CURVE_OUT_V[329] = 0.001192894247;
    CURVE_IN_V[330] = 2.923758684;  CURVE_OUT_V[330] = 0.0009914772938;
    CURVE_IN_V[331] = 2.932618559;  CURVE_OUT_V[331] = 0.0008218283643;
    CURVE_IN_V[332] = 2.941478434;  CURVE_OUT_V[332] = 0.0006795108523;
    CURVE_IN_V[333] = 2.950338308;  CURVE_OUT_V[333] = 0.0005605480573;
    CURVE_IN_V[334] = 2.959198183;  CURVE_OUT_V[334] = 0.0004614229825;
    CURVE_IN_V[335] = 2.968058058;  CURVE_OUT_V[335] = 0.0003790614538;
    CURVE_IN_V[336] = 2.976917933;  CURVE_OUT_V[336] = 0.0003108032195;
    CURVE_IN_V[337] = 2.985777808;  CURVE_OUT_V[337] = 0.0002543655383;
    CURVE_IN_V[338] = 2.994637682;  CURVE_OUT_V[338] = 0.0002078031517;
    CURVE_IN_V[339] = 3.003497557;  CURVE_OUT_V[339] = 0.0001694676927;
    CURVE_IN_V[340] = 3.012357432;  CURVE_OUT_V[340] = 0.0001379686894;
    CURVE_IN_V[341] = 3.021217307;  CURVE_OUT_V[341] = 0.0001121375199;
    CURVE_IN_V[342] = 3.030077182;  CURVE_OUT_V[342] = 9.099500026e-05;
    CURVE_IN_V[343] = 3.038937056;  CURVE_OUT_V[343] = 7.372282883e-05;
    CURVE_IN_V[344] = 3.047796931;  CURVE_OUT_V[344] = 5.963877709e-05;
    CURVE_IN_V[345] = 3.056656806;  CURVE_OUT_V[345] = 4.817534855e-05;
    CURVE_IN_V[346] = 3.065516681;  CURVE_OUT_V[346] = 3.886153807e-05;
    CURVE_IN_V[347] = 3.074376556;  CURVE_OUT_V[347] = 3.130730717e-05;
    CURVE_IN_V[348] = 3.08323643;  CURVE_OUT_V[348] = 2.51904081e-05;
    CURVE_IN_V[349] = 3.092096305;  CURVE_OUT_V[349] = 2.024522428e-05;
    CURVE_IN_V[350] = 3.10095618;  CURVE_OUT_V[350] = 1.625333559e-05;
    CURVE_IN_V[351] = 3.109816055;  CURVE_OUT_V[351] = 1.303555687e-05;
    CURVE_IN_V[352] = 3.11867593;  CURVE_OUT_V[352] = 1.044523384e-05;
    CURVE_IN_V[353] = 3.127535804;  CURVE_OUT_V[353] = 8.362612003e-06;
    CURVE_IN_V[354] = 3.136395679;  CURVE_OUT_V[354] = 6.690119119e-06;
    CURVE_IN_V[355] = 3.145255554;  CURVE_OUT_V[355] = 5.348425248e-06;
    CURVE_IN_V[356] = 3.154115429;  CURVE_OUT_V[356] = 4.273162312e-06;
    CURVE_IN_V[357] = 3.162975304;  CURVE_OUT_V[357] = 3.412201679e-06;
    CURVE_IN_V[358] = 3.171835178;  CURVE_OUT_V[358] = 2.723402153e-06;
    CURVE_IN_V[359] = 3.180695053;  CURVE_OUT_V[359] = 2.17275302e-06;
    CURVE_IN_V[360] = 3.189554928;  CURVE_OUT_V[360] = 1.732847629e-06;
    CURVE_IN_V[361] = 3.198414803;  CURVE_OUT_V[361] = 1.381632328e-06;
    CURVE_IN_V[362] = 3.207274678;  CURVE_OUT_V[362] = 1.101384051e-06;
    CURVE_IN_V[363] = 3.216134552;  CURVE_OUT_V[363] = 8.778768737e-07;
    CURVE_IN_V[364] = 3.224994427;  CURVE_OUT_V[364] = 6.997043951e-07;
    CURVE_IN_V[365] = 3.233854302;  CURVE_OUT_V[365] = 5.577299187e-07;
    CURVE_IN_V[366] = 3.242714177;  CURVE_OUT_V[366] = 4.446413886e-07;
    CURVE_IN_V[367] = 3.251574052;  CURVE_OUT_V[367] = 3.545917448e-07;
    CURVE_IN_V[368] = 3.260433926;  CURVE_OUT_V[368] = 2.829088366e-07;
    CURVE_IN_V[369] = 3.269293801;  CURVE_OUT_V[369] = 2.258618008e-07;
    CURVE_IN_V[370] = 3.278153676;  CURVE_OUT_V[370] = 1.804731986e-07;
    CURVE_IN_V[371] = 3.287013551;  CURVE_OUT_V[371] = 1.443681408e-07;
    CURVE_IN_V[372] = 3.295873426;  CURVE_OUT_V[372] = 1.156532596e-07;
    CURVE_IN_V[373] = 3.3047333;  CURVE_OUT_V[373] = 9.281972968e-08;
    CURVE_IN_V[374] = 3.313593175;  CURVE_OUT_V[374] = 7.466563076e-08;
    CURVE_IN_V[375] = 3.32245305;  CURVE_OUT_V[375] = 6.023385711e-08;
    CURVE_IN_V[376] = 3.331312925;  CURVE_OUT_V[376] = 4.876248626e-08;
    CURVE_IN_V[377] = 3.3401728;  CURVE_OUT_V[377] = 3.964514371e-08;
    CURVE_IN_V[378] = 3.349032674;  CURVE_OUT_V[378] = 3.239936774e-08;
    CURVE_IN_V[379] = 3.357892549;  CURVE_OUT_V[379] = 2.664137223e-08;
    CURVE_IN_V[380] = 3.366752424;  CURVE_OUT_V[380] = 2.206592644e-08;
    CURVE_IN_V[381] = 3.375612299;  CURVE_OUT_V[381] = 1.84303168e-08;
    CURVE_IN_V[382] = 3.384472174;  CURVE_OUT_V[382] = 1.554157447e-08;
    CURVE_IN_V[383] = 3.393332048;  CURVE_OUT_V[383] = 1.32462999e-08;
    CURVE_IN_V[384] = 3.402191923;  CURVE_OUT_V[384] = 1.142256502e-08;
    CURVE_IN_V[385] = 3.411051798;  CURVE_OUT_V[385] = 9.973467271e-09;
    CURVE_IN_V[386] = 3.419911673;  CURVE_OUT_V[386] = 8.822000088e-09;
    CURVE_IN_V[387] = 3.428771548;  CURVE_OUT_V[387] = 7.906974059e-09;
    CURVE_IN_V[388] = 3.437631422;  CURVE_OUT_V[388] = 7.179770856e-09;
    CURVE_IN_V[389] = 3.446491297;  CURVE_OUT_V[389] = 6.601764386e-09;
    CURVE_IN_V[390] = 3.455351172;  CURVE_OUT_V[390] = 6.142267852e-09;
    CURVE_IN_V[391] = 3.464211047;  CURVE_OUT_V[391] = 5.776904485e-09;
    CURVE_IN_V[392] = 3.473070922;  CURVE_OUT_V[392] = 5.486309605e-09;
    CURVE_IN_V[393] = 3.481930796;  CURVE_OUT_V[393] = 5.25510163e-09;
    CURVE_IN_V[394] = 3.490790671;  CURVE_OUT_V[394] = 5.071063135e-09;
    CURVE_IN_V[395] = 3.499650546;  CURVE_OUT_V[395] = 4.924489688e-09;
    CURVE_IN_V[396] = 3.508510421;  CURVE_OUT_V[396] = 4.807673658e-09;
    CURVE_IN_V[397] = 3.517370296;  CURVE_OUT_V[397] = 4.714493966e-09;
    CURVE_IN_V[398] = 3.52623017;  CURVE_OUT_V[398] = 4.640088373e-09;
    CURVE_IN_V[399] = 3.535090045;  CURVE_OUT_V[399] = 4.580595836e-09;
    CURVE_IN_V[400] = 3.54394992;  CURVE_OUT_V[400] = 4.53294985e-09;
    curve_loaded = 1'b1;
  endfunction

endmodule

// NOTES
//
// NOTE 1. Load. The output drives C_LOAD_F farads to ground. Its default,
//         40.72 fF, is the load on net outm2 at instance ro_vco/xinv11 of the
//         parent netlist: device capacitance 40.72 fF (xinv2 gaincell.out-,
//         xinv3 gaincell.in+, xinv12 inv2.in). It was measured in ngspice
//         with those cards alone on the node, the node driven rail to rail
//         and back by a ramp of 273.6 ps 10%-90%, as (charge in on the rise -
//         charge in on the fall) / (2 x swing), which cancels static
//         conduction. xinv2 (gaincell.out-) also drives this net; the
//         measurement holds its gates at the rail that turns its channels
//         off, so its capacitance is included and its drive is not modelled.
//         Override per instance, e.g. #(.C_LOAD_F(8.144e-14)) for twice the
//         default; 0.0 is the block's own deck with nothing attached.
//
// NOTE 2. Supply. The supply, ground and body pins are not read. Delay, time
//         constant and rails were measured at the deck's own supply and hold
//         only there.
//
// NOTE 3. Threshold and rails. V_HIGH and V_LOW are the static curve's values
//         at the two ends of the characterized input range. V_THRESHOLD is
//         the input where the curve crosses V_MID = (V_HIGH + V_LOW)/2, so
//         the input threshold and the output midpoint describe the same point
//         of the same measurement.
//
// NOTE 4. Delay table. Each entry is one ngspice transient: the input ramps
//         linearly across its range with the given 10%-90% time, and T_PD
//         runs from the input crossing V_THRESHOLD to the output crossing
//         V_MID. RISE and FALL name the output's direction. TAU is the
//         output's 20%-80% time divided by ln(4), the time constant of an
//         exponential with the same 20%-80% time. Between entries both are
//         interpolated linearly in log(slew), the spacing they were measured
//         at; outside the table they are held at the nearest end and a
//         warning is given once.
//
// NOTE 5. Output transition. The output follows an exponential with time
//         constant TAU toward the new rail, started at t_cross + T_PD -
//         TAU*ln(2) so that it crosses V_MID exactly T_PD after the input
//         crossing. It is written as N_LEVELS = 8 equal voltage steps, each
//         taken when the exponential reaches the step's lower boundary, and
//         one boundary is V_MID: the output's own midpoint crossing is at the
//         measured delay with no quantization. A testbench sampling every
//         9.77 ps and interpolating sees that crossing within 2.0 ps of an
//         ideal exponential at 8 levels (3.2 ps at 4, 1.7 ps at 16), so more
//         steps buy little; each step is one wake-up.
//
// NOTE 6. Input crossing. The input arrives as events. The crossing time and
//         the slew come from the straight line through the last two events
//         when they are at most T_JOIN_S apart (the slowest characterized
//         ramp); a sampled linear ramp is then reconstructed exactly. A wider
//         gap is a step: the crossing is the current event and the slew is
//         zero, which the table clamps.
//
// NOTE 7. Settling. Each edge ends on static_curve(input), and an input
//         change that does not cross V_THRESHOLD sets the output to
//         static_curve(input) once the input has been quiet for T_QUIET_S
//         (479.7 ps, the longest edge in the table). The DC transfer is
//         therefore the measured one, while an input ramping toward the
//         threshold keeps postponing the update and the output does not move
//         ahead of its delay.
//
// NOTE 8. Load axis. Measured at 0 fF, 20.36 fF, 40.72 fF, 81.44 fF, 162.9
//         fF, that is 0, 0.5, 1, 2, 4 times the default: zero is the unloaded
//         deck, and 0.5x to 4x spans a factor of 8 around the default for an
//         instance whose fan-out differs from the one measured. Between
//         points delay and time constant are interpolated linearly in load:
//         predicting each interior point from its neighbours, the worst error
//         is 12.3 ps linear in load and 48.6 ps linear in log(load). Outside
//         the axis C_LOAD_F is held at the nearest end and a warning is given
//         once.
//
// NOTE 9. Table storage. The tables are variables set by their initializers
//         and never written, rather than localparam arrays, because some
//         simulators read real parameter arrays as zero inside an
//         instantiated module. The per-slew rows at C_LOAD_F are computed
//         from them once, at time zero, so an edge costs the same as in a 1-D
//         table.
//
// NOTE 10. Inertial delay. Every crossing starts a new plan and stops any
//          running edge. An input that crosses back before the pending edge
//          completes therefore cancels it, and a pulse shorter than the delay
//          never reaches the output.
//
// NOTE 11. DC transfer table. The measured static curve on 401 points uniform
//          in input volts, interpolated linearly and clamped at the
//          characterized range. It is loaded by static_curve() on first use,
//          so no time-zero ordering between processes is assumed.
//
// NOTE 12. Monotone steps. A step that would move the output away from the
//          edge's target is skipped, so an edge that starts from a partly
//          moved output continues from where the output is.
//
// NOTE 13. Event-driven. Nothing runs between input events except a sleeping
//          edge or settle process; an edge wakes 9 times. Time zero is the
//          operating point, where the output is the static curve's value.
//
// NOTE 14. Slow inputs. Where T_PD is shorter than TAU*ln(2) the exponential
//          would start before the crossing; the steps already due are written
//          at the crossing.
