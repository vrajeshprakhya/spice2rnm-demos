`timescale 1fs/1fs
// inv1: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 333.6 ps rising, 221 ps falling), 0.5x..2x.
// Load: C_LOAD_F, default 40.66 fF measured in the parent netlist (see NOTE 1).
// Supply, ground and body pins are declared but not read (see NOTE 2).

module inv1 #(
  parameter real C_LOAD_F = 4.066e-14  // F, output load (see NOTE 1)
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
  localparam real V_THRESHOLD = 1.750098325;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999946;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 4.51853299e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999732;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.8376544;  // V, 10%-90% of the characterized input range, 0.0..3.547068 V

  // Edge timing by input slew (see NOTE 4)
  localparam int  N_SLEW    = 5;                // table entries
  localparam int  N_LEVELS  = 8;                // output steps per edge (see NOTE 5)
  localparam real T_JOIN_S  = 8.341187633e-10;  // s, longest input-event gap read as one ramp (see NOTE 6)
  localparam real T_QUIET_S = 4.771567201e-10;  // s, settle delay for a change that does not cross (see NOTE 7)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Load axis (see NOTE 8)
  localparam int  N_LOAD    = 5;  // table entries

  // Slew x load tables, set by their initializers and never written (see NOTE 9)
  real SLEW_S [0:N_SLEW-1] = '{1.104773492e-10, 1.731946224e-10, 2.715160841e-10, 4.256540006e-10, 6.672950107e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 2.033e-14, 4.066e-14, 8.132e-14, 1.626e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.382790137e-11, 3.920831262e-11, 4.530864231e-11, 5.211306867e-11, 5.953749078e-11},
    '{6.616449709e-11, 7.823994004e-11, 9.285205866e-11, 1.098107363e-10, 1.291992511e-10},
    '{9.070623337e-11, 1.059181508e-10, 1.259592402e-10, 1.502839809e-10, 1.785779226e-10},
    '{1.402258298e-10, 1.546958366e-10, 1.78461549e-10, 2.128624675e-10, 2.549491439e-10},
    '{2.398938493e-10, 2.536496087e-10, 2.761448083e-10, 3.129765406e-10, 3.710287973e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.115161566e-11, 4.559159962e-11, 5.129211337e-11, 5.801658107e-11, 6.555963529e-11},
    '{8.919903261e-11, 9.857667188e-11, 1.096612531e-10, 1.243903044e-10, 1.429234817e-10},
    '{1.335121059e-10, 1.425534363e-10, 1.579651655e-10, 1.768367836e-10, 2.01469696e-10},
    '{2.228387547e-10, 2.30695494e-10, 2.448637987e-10, 2.69836492e-10, 3.029602034e-10},
    '{4.0185315e-10, 4.087821131e-10, 4.210349085e-10, 4.427682305e-10, 4.809146398e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.444913139e-11, 3.272851883e-11, 4.452758393e-11, 6.133696334e-11, 8.541962115e-11},
    '{4.398457237e-11, 5.326342415e-11, 6.82582453e-11, 9.041215739e-11, 1.219356446e-10},
    '{6.690275491e-11, 7.315271787e-11, 8.703240171e-11, 1.108665485e-10, 1.462772449e-10},
    '{1.181261547e-10, 1.201507753e-10, 1.285003219e-10, 1.483929138e-10, 1.858310809e-10},
    '{2.244162787e-10, 2.244162537e-10, 2.25735192e-10, 2.356982058e-10, 2.628033276e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.907686891e-11, 3.537940931e-11, 4.576457466e-11, 6.130324522e-11, 8.389859512e-11},
    '{6.900801706e-11, 7.536166716e-11, 8.748228601e-11, 1.045288277e-10, 1.319198762e-10},
    '{1.12864154e-10, 1.167136689e-10, 1.260536708e-10, 1.444438711e-10, 1.720979085e-10},
    '{2.054771724e-10, 2.05535771e-10, 2.101566668e-10, 2.231759115e-10, 2.500647393e-10},
    '{3.910889418e-10, 3.910889008e-10, 3.910894117e-10, 3.950029409e-10, 4.12012709e-10}};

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
  localparam real DOMAIN_HI  = 3.547068;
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
    CURVE_IN_V[  1] = 0.00886767;  CURVE_OUT_V[  1] = 3.29999933;
    CURVE_IN_V[  2] = 0.01773534;  CURVE_OUT_V[  2] = 3.29999916;
    CURVE_IN_V[  3] = 0.02660301;  CURVE_OUT_V[  3] = 3.29999895;
    CURVE_IN_V[  4] = 0.03547068;  CURVE_OUT_V[  4] = 3.2999987;
    CURVE_IN_V[  5] = 0.04433835;  CURVE_OUT_V[  5] = 3.29999838;
    CURVE_IN_V[  6] = 0.05320602;  CURVE_OUT_V[  6] = 3.29999798;
    CURVE_IN_V[  7] = 0.06207369;  CURVE_OUT_V[  7] = 3.29999748;
    CURVE_IN_V[  8] = 0.07094136;  CURVE_OUT_V[  8] = 3.29999687;
    CURVE_IN_V[  9] = 0.07980903;  CURVE_OUT_V[  9] = 3.29999611;
    CURVE_IN_V[ 10] = 0.0886767;  CURVE_OUT_V[ 10] = 3.29999516;
    CURVE_IN_V[ 11] = 0.09754437;  CURVE_OUT_V[ 11] = 3.29999399;
    CURVE_IN_V[ 12] = 0.10641204;  CURVE_OUT_V[ 12] = 3.29999254;
    CURVE_IN_V[ 13] = 0.11527971;  CURVE_OUT_V[ 13] = 3.29999074;
    CURVE_IN_V[ 14] = 0.12414738;  CURVE_OUT_V[ 14] = 3.29998852;
    CURVE_IN_V[ 15] = 0.13301505;  CURVE_OUT_V[ 15] = 3.29998578;
    CURVE_IN_V[ 16] = 0.14188272;  CURVE_OUT_V[ 16] = 3.2999824;
    CURVE_IN_V[ 17] = 0.15075039;  CURVE_OUT_V[ 17] = 3.29997824;
    CURVE_IN_V[ 18] = 0.15961806;  CURVE_OUT_V[ 18] = 3.29997313;
    CURVE_IN_V[ 19] = 0.16848573;  CURVE_OUT_V[ 19] = 3.29996685;
    CURVE_IN_V[ 20] = 0.1773534;  CURVE_OUT_V[ 20] = 3.29995915;
    CURVE_IN_V[ 21] = 0.18622107;  CURVE_OUT_V[ 21] = 3.29994972;
    CURVE_IN_V[ 22] = 0.19508874;  CURVE_OUT_V[ 22] = 3.29993821;
    CURVE_IN_V[ 23] = 0.20395641;  CURVE_OUT_V[ 23] = 3.29992416;
    CURVE_IN_V[ 24] = 0.21282408;  CURVE_OUT_V[ 24] = 3.29990707;
    CURVE_IN_V[ 25] = 0.22169175;  CURVE_OUT_V[ 25] = 3.2998863;
    CURVE_IN_V[ 26] = 0.23055942;  CURVE_OUT_V[ 26] = 3.29986111;
    CURVE_IN_V[ 27] = 0.23942709;  CURVE_OUT_V[ 27] = 3.29983064;
    CURVE_IN_V[ 28] = 0.24829476;  CURVE_OUT_V[ 28] = 3.29979383;
    CURVE_IN_V[ 29] = 0.25716243;  CURVE_OUT_V[ 29] = 3.29974948;
    CURVE_IN_V[ 30] = 0.2660301;  CURVE_OUT_V[ 30] = 3.29969616;
    CURVE_IN_V[ 31] = 0.27489777;  CURVE_OUT_V[ 31] = 3.2996322;
    CURVE_IN_V[ 32] = 0.28376544;  CURVE_OUT_V[ 32] = 3.29955568;
    CURVE_IN_V[ 33] = 0.29263311;  CURVE_OUT_V[ 33] = 3.29946439;
    CURVE_IN_V[ 34] = 0.30150078;  CURVE_OUT_V[ 34] = 3.29935578;
    CURVE_IN_V[ 35] = 0.31036845;  CURVE_OUT_V[ 35] = 3.299227;
    CURVE_IN_V[ 36] = 0.31923612;  CURVE_OUT_V[ 36] = 3.29907486;
    CURVE_IN_V[ 37] = 0.32810379;  CURVE_OUT_V[ 37] = 3.29889582;
    CURVE_IN_V[ 38] = 0.33697146;  CURVE_OUT_V[ 38] = 3.29868606;
    CURVE_IN_V[ 39] = 0.34583913;  CURVE_OUT_V[ 39] = 3.29844146;
    CURVE_IN_V[ 40] = 0.3547068;  CURVE_OUT_V[ 40] = 3.29815775;
    CURVE_IN_V[ 41] = 0.36357447;  CURVE_OUT_V[ 41] = 3.2978305;
    CURVE_IN_V[ 42] = 0.37244214;  CURVE_OUT_V[ 42] = 3.29745526;
    CURVE_IN_V[ 43] = 0.38130981;  CURVE_OUT_V[ 43] = 3.2970277;
    CURVE_IN_V[ 44] = 0.39017748;  CURVE_OUT_V[ 44] = 3.29654368;
    CURVE_IN_V[ 45] = 0.39904515;  CURVE_OUT_V[ 45] = 3.2959994;
    CURVE_IN_V[ 46] = 0.40791282;  CURVE_OUT_V[ 46] = 3.2953915;
    CURVE_IN_V[ 47] = 0.41678049;  CURVE_OUT_V[ 47] = 3.29471714;
    CURVE_IN_V[ 48] = 0.42564816;  CURVE_OUT_V[ 48] = 3.29397411;
    CURVE_IN_V[ 49] = 0.43451583;  CURVE_OUT_V[ 49] = 3.29316083;
    CURVE_IN_V[ 50] = 0.4433835;  CURVE_OUT_V[ 50] = 3.2922764;
    CURVE_IN_V[ 51] = 0.45225117;  CURVE_OUT_V[ 51] = 3.29132058;
    CURVE_IN_V[ 52] = 0.46111884;  CURVE_OUT_V[ 52] = 3.29029373;
    CURVE_IN_V[ 53] = 0.46998651;  CURVE_OUT_V[ 53] = 3.28919679;
    CURVE_IN_V[ 54] = 0.47885418;  CURVE_OUT_V[ 54] = 3.2880312;
    CURVE_IN_V[ 55] = 0.48772185;  CURVE_OUT_V[ 55] = 3.28679879;
    CURVE_IN_V[ 56] = 0.49658952;  CURVE_OUT_V[ 56] = 3.28550172;
    CURVE_IN_V[ 57] = 0.50545719;  CURVE_OUT_V[ 57] = 3.28414238;
    CURVE_IN_V[ 58] = 0.51432486;  CURVE_OUT_V[ 58] = 3.28272332;
    CURVE_IN_V[ 59] = 0.52319253;  CURVE_OUT_V[ 59] = 3.28124717;
    CURVE_IN_V[ 60] = 0.5320602;  CURVE_OUT_V[ 60] = 3.27971655;
    CURVE_IN_V[ 61] = 0.54092787;  CURVE_OUT_V[ 61] = 3.27813405;
    CURVE_IN_V[ 62] = 0.54979554;  CURVE_OUT_V[ 62] = 3.27650218;
    CURVE_IN_V[ 63] = 0.55866321;  CURVE_OUT_V[ 63] = 3.2748233;
    CURVE_IN_V[ 64] = 0.56753088;  CURVE_OUT_V[ 64] = 3.27309965;
    CURVE_IN_V[ 65] = 0.57639855;  CURVE_OUT_V[ 65] = 3.27133327;
    CURVE_IN_V[ 66] = 0.58526622;  CURVE_OUT_V[ 66] = 3.26952604;
    CURVE_IN_V[ 67] = 0.59413389;  CURVE_OUT_V[ 67] = 3.26767967;
    CURVE_IN_V[ 68] = 0.60300156;  CURVE_OUT_V[ 68] = 3.26579566;
    CURVE_IN_V[ 69] = 0.61186923;  CURVE_OUT_V[ 69] = 3.26387536;
    CURVE_IN_V[ 70] = 0.6207369;  CURVE_OUT_V[ 70] = 3.26191993;
    CURVE_IN_V[ 71] = 0.62960457;  CURVE_OUT_V[ 71] = 3.25993038;
    CURVE_IN_V[ 72] = 0.63847224;  CURVE_OUT_V[ 72] = 3.25790756;
    CURVE_IN_V[ 73] = 0.64733991;  CURVE_OUT_V[ 73] = 3.2558522;
    CURVE_IN_V[ 74] = 0.65620758;  CURVE_OUT_V[ 74] = 3.25376489;
    CURVE_IN_V[ 75] = 0.66507525;  CURVE_OUT_V[ 75] = 3.25164611;
    CURVE_IN_V[ 76] = 0.67394292;  CURVE_OUT_V[ 76] = 3.24949621;
    CURVE_IN_V[ 77] = 0.68281059;  CURVE_OUT_V[ 77] = 3.24731546;
    CURVE_IN_V[ 78] = 0.69167826;  CURVE_OUT_V[ 78] = 3.24510407;
    CURVE_IN_V[ 79] = 0.70054593;  CURVE_OUT_V[ 79] = 3.24286213;
    CURVE_IN_V[ 80] = 0.7094136;  CURVE_OUT_V[ 80] = 3.24058967;
    CURVE_IN_V[ 81] = 0.71828127;  CURVE_OUT_V[ 81] = 3.23828669;
    CURVE_IN_V[ 82] = 0.72714894;  CURVE_OUT_V[ 82] = 3.23595309;
    CURVE_IN_V[ 83] = 0.73601661;  CURVE_OUT_V[ 83] = 3.23358875;
    CURVE_IN_V[ 84] = 0.74488428;  CURVE_OUT_V[ 84] = 3.23119349;
    CURVE_IN_V[ 85] = 0.75375195;  CURVE_OUT_V[ 85] = 3.22876709;
    CURVE_IN_V[ 86] = 0.76261962;  CURVE_OUT_V[ 86] = 3.22630931;
    CURVE_IN_V[ 87] = 0.77148729;  CURVE_OUT_V[ 87] = 3.22381985;
    CURVE_IN_V[ 88] = 0.78035496;  CURVE_OUT_V[ 88] = 3.2212984;
    CURVE_IN_V[ 89] = 0.78922263;  CURVE_OUT_V[ 89] = 3.21874462;
    CURVE_IN_V[ 90] = 0.7980903;  CURVE_OUT_V[ 90] = 3.21615812;
    CURVE_IN_V[ 91] = 0.80695797;  CURVE_OUT_V[ 91] = 3.21353852;
    CURVE_IN_V[ 92] = 0.81582564;  CURVE_OUT_V[ 92] = 3.21088539;
    CURVE_IN_V[ 93] = 0.82469331;  CURVE_OUT_V[ 93] = 3.20819829;
    CURVE_IN_V[ 94] = 0.83356098;  CURVE_OUT_V[ 94] = 3.20547675;
    CURVE_IN_V[ 95] = 0.84242865;  CURVE_OUT_V[ 95] = 3.20272028;
    CURVE_IN_V[ 96] = 0.85129632;  CURVE_OUT_V[ 96] = 3.19992837;
    CURVE_IN_V[ 97] = 0.86016399;  CURVE_OUT_V[ 97] = 3.19710049;
    CURVE_IN_V[ 98] = 0.86903166;  CURVE_OUT_V[ 98] = 3.19423608;
    CURVE_IN_V[ 99] = 0.87789933;  CURVE_OUT_V[ 99] = 3.19133457;
    CURVE_IN_V[100] = 0.886767;  CURVE_OUT_V[100] = 3.18839535;
    CURVE_IN_V[101] = 0.89563467;  CURVE_OUT_V[101] = 3.18541781;
    CURVE_IN_V[102] = 0.90450234;  CURVE_OUT_V[102] = 3.1824013;
    CURVE_IN_V[103] = 0.91337001;  CURVE_OUT_V[103] = 3.17934514;
    CURVE_IN_V[104] = 0.92223768;  CURVE_OUT_V[104] = 3.17624863;
    CURVE_IN_V[105] = 0.93110535;  CURVE_OUT_V[105] = 3.17311106;
    CURVE_IN_V[106] = 0.93997302;  CURVE_OUT_V[106] = 3.16993167;
    CURVE_IN_V[107] = 0.94884069;  CURVE_OUT_V[107] = 3.16670968;
    CURVE_IN_V[108] = 0.95770836;  CURVE_OUT_V[108] = 3.16344428;
    CURVE_IN_V[109] = 0.96657603;  CURVE_OUT_V[109] = 3.16013462;
    CURVE_IN_V[110] = 0.9754437;  CURVE_OUT_V[110] = 3.15677982;
    CURVE_IN_V[111] = 0.98431137;  CURVE_OUT_V[111] = 3.15337899;
    CURVE_IN_V[112] = 0.99317904;  CURVE_OUT_V[112] = 3.14993115;
    CURVE_IN_V[113] = 1.00204671;  CURVE_OUT_V[113] = 3.14643534;
    CURVE_IN_V[114] = 1.01091438;  CURVE_OUT_V[114] = 3.14289053;
    CURVE_IN_V[115] = 1.01978205;  CURVE_OUT_V[115] = 3.13929564;
    CURVE_IN_V[116] = 1.02864972;  CURVE_OUT_V[116] = 3.13564956;
    CURVE_IN_V[117] = 1.03751739;  CURVE_OUT_V[117] = 3.13195114;
    CURVE_IN_V[118] = 1.04638506;  CURVE_OUT_V[118] = 3.12819917;
    CURVE_IN_V[119] = 1.05525273;  CURVE_OUT_V[119] = 3.12439237;
    CURVE_IN_V[120] = 1.0641204;  CURVE_OUT_V[120] = 3.12052945;
    CURVE_IN_V[121] = 1.07298807;  CURVE_OUT_V[121] = 3.11660903;
    CURVE_IN_V[122] = 1.08185574;  CURVE_OUT_V[122] = 3.11262967;
    CURVE_IN_V[123] = 1.09072341;  CURVE_OUT_V[123] = 3.10858989;
    CURVE_IN_V[124] = 1.09959108;  CURVE_OUT_V[124] = 3.10448811;
    CURVE_IN_V[125] = 1.10845875;  CURVE_OUT_V[125] = 3.1003227;
    CURVE_IN_V[126] = 1.11732642;  CURVE_OUT_V[126] = 3.09609196;
    CURVE_IN_V[127] = 1.12619409;  CURVE_OUT_V[127] = 3.09179409;
    CURVE_IN_V[128] = 1.13506176;  CURVE_OUT_V[128] = 3.08742721;
    CURVE_IN_V[129] = 1.14392943;  CURVE_OUT_V[129] = 3.08298937;
    CURVE_IN_V[130] = 1.1527971;  CURVE_OUT_V[130] = 3.07847851;
    CURVE_IN_V[131] = 1.16166477;  CURVE_OUT_V[131] = 3.07389245;
    CURVE_IN_V[132] = 1.17053244;  CURVE_OUT_V[132] = 3.06922894;
    CURVE_IN_V[133] = 1.17940011;  CURVE_OUT_V[133] = 3.06448559;
    CURVE_IN_V[134] = 1.18826778;  CURVE_OUT_V[134] = 3.0596599;
    CURVE_IN_V[135] = 1.19713545;  CURVE_OUT_V[135] = 3.05474922;
    CURVE_IN_V[136] = 1.20600312;  CURVE_OUT_V[136] = 3.04975079;
    CURVE_IN_V[137] = 1.21487079;  CURVE_OUT_V[137] = 3.04466166;
    CURVE_IN_V[138] = 1.22373846;  CURVE_OUT_V[138] = 3.03947877;
    CURVE_IN_V[139] = 1.23260613;  CURVE_OUT_V[139] = 3.03419885;
    CURVE_IN_V[140] = 1.2414738;  CURVE_OUT_V[140] = 3.02881845;
    CURVE_IN_V[141] = 1.25034147;  CURVE_OUT_V[141] = 3.02333393;
    CURVE_IN_V[142] = 1.25920914;  CURVE_OUT_V[142] = 3.01774144;
    CURVE_IN_V[143] = 1.26807681;  CURVE_OUT_V[143] = 3.01203689;
    CURVE_IN_V[144] = 1.27694448;  CURVE_OUT_V[144] = 3.00621593;
    CURVE_IN_V[145] = 1.28581215;  CURVE_OUT_V[145] = 3.00027395;
    CURVE_IN_V[146] = 1.29467982;  CURVE_OUT_V[146] = 2.99420605;
    CURVE_IN_V[147] = 1.30354749;  CURVE_OUT_V[147] = 2.988007;
    CURVE_IN_V[148] = 1.31241516;  CURVE_OUT_V[148] = 2.98167122;
    CURVE_IN_V[149] = 1.32128283;  CURVE_OUT_V[149] = 2.97519275;
    CURVE_IN_V[150] = 1.3301505;  CURVE_OUT_V[150] = 2.96856521;
    CURVE_IN_V[151] = 1.33901817;  CURVE_OUT_V[151] = 2.96178177;
    CURVE_IN_V[152] = 1.34788584;  CURVE_OUT_V[152] = 2.95483508;
    CURVE_IN_V[153] = 1.35675351;  CURVE_OUT_V[153] = 2.94771725;
    CURVE_IN_V[154] = 1.36562118;  CURVE_OUT_V[154] = 2.94041977;
    CURVE_IN_V[155] = 1.37448885;  CURVE_OUT_V[155] = 2.93293343;
    CURVE_IN_V[156] = 1.38335652;  CURVE_OUT_V[156] = 2.92524829;
    CURVE_IN_V[157] = 1.39222419;  CURVE_OUT_V[157] = 2.91735354;
    CURVE_IN_V[158] = 1.40109186;  CURVE_OUT_V[158] = 2.90923743;
    CURVE_IN_V[159] = 1.40995953;  CURVE_OUT_V[159] = 2.90088715;
    CURVE_IN_V[160] = 1.4188272;  CURVE_OUT_V[160] = 2.89228867;
    CURVE_IN_V[161] = 1.42769487;  CURVE_OUT_V[161] = 2.88342661;
    CURVE_IN_V[162] = 1.43656254;  CURVE_OUT_V[162] = 2.87428404;
    CURVE_IN_V[163] = 1.44543021;  CURVE_OUT_V[163] = 2.86484224;
    CURVE_IN_V[164] = 1.45429788;  CURVE_OUT_V[164] = 2.85508046;
    CURVE_IN_V[165] = 1.46316555;  CURVE_OUT_V[165] = 2.84497559;
    CURVE_IN_V[166] = 1.47203322;  CURVE_OUT_V[166] = 2.83450179;
    CURVE_IN_V[167] = 1.48090089;  CURVE_OUT_V[167] = 2.82362998;
    CURVE_IN_V[168] = 1.48976856;  CURVE_OUT_V[168] = 2.81232731;
    CURVE_IN_V[169] = 1.49863623;  CURVE_OUT_V[169] = 2.80055645;
    CURVE_IN_V[170] = 1.5075039;  CURVE_OUT_V[170] = 2.78827466;
    CURVE_IN_V[171] = 1.51637157;  CURVE_OUT_V[171] = 2.77543269;
    CURVE_IN_V[172] = 1.52523924;  CURVE_OUT_V[172] = 2.76197333;
    CURVE_IN_V[173] = 1.53410691;  CURVE_OUT_V[173] = 2.74782956;
    CURVE_IN_V[174] = 1.54297458;  CURVE_OUT_V[174] = 2.73292205;
    CURVE_IN_V[175] = 1.55184225;  CURVE_OUT_V[175] = 2.7171559;
    CURVE_IN_V[176] = 1.56070992;  CURVE_OUT_V[176] = 2.70041619;
    CURVE_IN_V[177] = 1.56957759;  CURVE_OUT_V[177] = 2.68256179;
    CURVE_IN_V[178] = 1.57844526;  CURVE_OUT_V[178] = 2.66341678;
    CURVE_IN_V[179] = 1.58731293;  CURVE_OUT_V[179] = 2.64275815;
    CURVE_IN_V[180] = 1.5961806;  CURVE_OUT_V[180] = 2.62029815;
    CURVE_IN_V[181] = 1.60504827;  CURVE_OUT_V[181] = 2.5956593;
    CURVE_IN_V[182] = 1.61391594;  CURVE_OUT_V[182] = 2.56834044;
    CURVE_IN_V[183] = 1.62278361;  CURVE_OUT_V[183] = 2.53767866;
    CURVE_IN_V[184] = 1.63165128;  CURVE_OUT_V[184] = 2.50283462;
    CURVE_IN_V[185] = 1.64051895;  CURVE_OUT_V[185] = 2.4628873;
    CURVE_IN_V[186] = 1.64938662;  CURVE_OUT_V[186] = 2.41716134;
    CURVE_IN_V[187] = 1.65825429;  CURVE_OUT_V[187] = 2.36565429;
    CURVE_IN_V[188] = 1.66712196;  CURVE_OUT_V[188] = 2.30901698;
    CURVE_IN_V[189] = 1.67598963;  CURVE_OUT_V[189] = 2.24808198;
    CURVE_IN_V[190] = 1.6848573;  CURVE_OUT_V[190] = 2.18356975;
    CURVE_IN_V[191] = 1.69372497;  CURVE_OUT_V[191] = 2.11607717;
    CURVE_IN_V[192] = 1.70259264;  CURVE_OUT_V[192] = 2.04613342;
    CURVE_IN_V[193] = 1.71146031;  CURVE_OUT_V[193] = 1.97423659;
    CURVE_IN_V[194] = 1.72032798;  CURVE_OUT_V[194] = 1.90086949;
    CURVE_IN_V[195] = 1.72919565;  CURVE_OUT_V[195] = 1.8265053;
    CURVE_IN_V[196] = 1.73806332;  CURVE_OUT_V[196] = 1.75160951;
    CURVE_IN_V[197] = 1.74693099;  CURVE_OUT_V[197] = 1.676641;
    CURVE_IN_V[198] = 1.75579866;  CURVE_OUT_V[198] = 1.60205274;
    CURVE_IN_V[199] = 1.76466633;  CURVE_OUT_V[199] = 1.52829204;
    CURVE_IN_V[200] = 1.773534;  CURVE_OUT_V[200] = 1.45579971;
    CURVE_IN_V[201] = 1.78240167;  CURVE_OUT_V[201] = 1.38500726;
    CURVE_IN_V[202] = 1.79126934;  CURVE_OUT_V[202] = 1.31633152;
    CURVE_IN_V[203] = 1.80013701;  CURVE_OUT_V[203] = 1.2501664;
    CURVE_IN_V[204] = 1.80900468;  CURVE_OUT_V[204] = 1.18687169;
    CURVE_IN_V[205] = 1.81787235;  CURVE_OUT_V[205] = 1.12675984;
    CURVE_IN_V[206] = 1.82674002;  CURVE_OUT_V[206] = 1.07008228;
    CURVE_IN_V[207] = 1.83560769;  CURVE_OUT_V[207] = 1.01701786;
    CURVE_IN_V[208] = 1.84447536;  CURVE_OUT_V[208] = 0.96766591;
    CURVE_IN_V[209] = 1.85334303;  CURVE_OUT_V[209] = 0.922046364;
    CURVE_IN_V[210] = 1.8622107;  CURVE_OUT_V[210] = 0.880105735;
    CURVE_IN_V[211] = 1.87107837;  CURVE_OUT_V[211] = 0.841721722;
    CURVE_IN_V[212] = 1.87994604;  CURVE_OUT_V[212] = 0.806697244;
    CURVE_IN_V[213] = 1.88881371;  CURVE_OUT_V[213] = 0.774752155;
    CURVE_IN_V[214] = 1.89768138;  CURVE_OUT_V[214] = 0.745540258;
    CURVE_IN_V[215] = 1.90654905;  CURVE_OUT_V[215] = 0.71869588;
    CURVE_IN_V[216] = 1.91541672;  CURVE_OUT_V[216] = 0.693879214;
    CURVE_IN_V[217] = 1.92428439;  CURVE_OUT_V[217] = 0.670798596;
    CURVE_IN_V[218] = 1.93315206;  CURVE_OUT_V[218] = 0.649213041;
    CURVE_IN_V[219] = 1.94201973;  CURVE_OUT_V[219] = 0.62892589;
    CURVE_IN_V[220] = 1.9508874;  CURVE_OUT_V[220] = 0.609776516;
    CURVE_IN_V[221] = 1.95975507;  CURVE_OUT_V[221] = 0.591632812;
    CURVE_IN_V[222] = 1.96862274;  CURVE_OUT_V[222] = 0.574385126;
    CURVE_IN_V[223] = 1.97749041;  CURVE_OUT_V[223] = 0.557941555;
    CURVE_IN_V[224] = 1.98635808;  CURVE_OUT_V[224] = 0.54222434;
    CURVE_IN_V[225] = 1.99522575;  CURVE_OUT_V[225] = 0.5271671;
    CURVE_IN_V[226] = 2.00409342;  CURVE_OUT_V[226] = 0.512712699;
    CURVE_IN_V[227] = 2.01296109;  CURVE_OUT_V[227] = 0.498811583;
    CURVE_IN_V[228] = 2.02182876;  CURVE_OUT_V[228] = 0.485420482;
    CURVE_IN_V[229] = 2.03069643;  CURVE_OUT_V[229] = 0.472501367;
    CURVE_IN_V[230] = 2.0395641;  CURVE_OUT_V[230] = 0.460020626;
    CURVE_IN_V[231] = 2.04843177;  CURVE_OUT_V[231] = 0.447948394;
    CURVE_IN_V[232] = 2.05729944;  CURVE_OUT_V[232] = 0.436258002;
    CURVE_IN_V[233] = 2.06616711;  CURVE_OUT_V[233] = 0.424925534;
    CURVE_IN_V[234] = 2.07503478;  CURVE_OUT_V[234] = 0.413929449;
    CURVE_IN_V[235] = 2.08390245;  CURVE_OUT_V[235] = 0.403250277;
    CURVE_IN_V[236] = 2.09277012;  CURVE_OUT_V[236] = 0.392870354;
    CURVE_IN_V[237] = 2.10163779;  CURVE_OUT_V[237] = 0.382773603;
    CURVE_IN_V[238] = 2.11050546;  CURVE_OUT_V[238] = 0.372945348;
    CURVE_IN_V[239] = 2.11937313;  CURVE_OUT_V[239] = 0.363372154;
    CURVE_IN_V[240] = 2.1282408;  CURVE_OUT_V[240] = 0.354041688;
    CURVE_IN_V[241] = 2.13710847;  CURVE_OUT_V[241] = 0.344942605;
    CURVE_IN_V[242] = 2.14597614;  CURVE_OUT_V[242] = 0.336064441;
    CURVE_IN_V[243] = 2.15484381;  CURVE_OUT_V[243] = 0.327397523;
    CURVE_IN_V[244] = 2.16371148;  CURVE_OUT_V[244] = 0.318932898;
    CURVE_IN_V[245] = 2.17257915;  CURVE_OUT_V[245] = 0.310662254;
    CURVE_IN_V[246] = 2.18144682;  CURVE_OUT_V[246] = 0.30257787;
    CURVE_IN_V[247] = 2.19031449;  CURVE_OUT_V[247] = 0.294672555;
    CURVE_IN_V[248] = 2.19918216;  CURVE_OUT_V[248] = 0.286939605;
    CURVE_IN_V[249] = 2.20804983;  CURVE_OUT_V[249] = 0.279372759;
    CURVE_IN_V[250] = 2.2169175;  CURVE_OUT_V[250] = 0.271966164;
    CURVE_IN_V[251] = 2.22578517;  CURVE_OUT_V[251] = 0.264714339;
    CURVE_IN_V[252] = 2.23465284;  CURVE_OUT_V[252] = 0.257612145;
    CURVE_IN_V[253] = 2.24352051;  CURVE_OUT_V[253] = 0.25065476;
    CURVE_IN_V[254] = 2.25238818;  CURVE_OUT_V[254] = 0.243837656;
    CURVE_IN_V[255] = 2.26125585;  CURVE_OUT_V[255] = 0.237156573;
    CURVE_IN_V[256] = 2.27012352;  CURVE_OUT_V[256] = 0.230607504;
    CURVE_IN_V[257] = 2.27899119;  CURVE_OUT_V[257] = 0.224186676;
    CURVE_IN_V[258] = 2.28785886;  CURVE_OUT_V[258] = 0.217890536;
    CURVE_IN_V[259] = 2.29672653;  CURVE_OUT_V[259] = 0.211715735;
    CURVE_IN_V[260] = 2.3055942;  CURVE_OUT_V[260] = 0.205659122;
    CURVE_IN_V[261] = 2.31446187;  CURVE_OUT_V[261] = 0.199717734;
    CURVE_IN_V[262] = 2.32332954;  CURVE_OUT_V[262] = 0.193888794;
    CURVE_IN_V[263] = 2.33219721;  CURVE_OUT_V[263] = 0.188169715;
    CURVE_IN_V[264] = 2.34106488;  CURVE_OUT_V[264] = 0.18255812;
    CURVE_IN_V[265] = 2.34993255;  CURVE_OUT_V[265] = 0.177051883;
    CURVE_IN_V[266] = 2.35880022;  CURVE_OUT_V[266] = 0.171649219;
    CURVE_IN_V[267] = 2.36766789;  CURVE_OUT_V[267] = 0.166348851;
    CURVE_IN_V[268] = 2.37653556;  CURVE_OUT_V[268] = 0.161150211;
    CURVE_IN_V[269] = 2.38540323;  CURVE_OUT_V[269] = 0.156053265;
    CURVE_IN_V[270] = 2.3942709;  CURVE_OUT_V[270] = 0.151057181;
    CURVE_IN_V[271] = 2.40313857;  CURVE_OUT_V[271] = 0.146158959;
    CURVE_IN_V[272] = 2.41200624;  CURVE_OUT_V[272] = 0.141354499;
    CURVE_IN_V[273] = 2.42087391;  CURVE_OUT_V[273] = 0.136640261;
    CURVE_IN_V[274] = 2.42974158;  CURVE_OUT_V[274] = 0.132013586;
    CURVE_IN_V[275] = 2.43860925;  CURVE_OUT_V[275] = 0.127472433;
    CURVE_IN_V[276] = 2.44747692;  CURVE_OUT_V[276] = 0.123015133;
    CURVE_IN_V[277] = 2.45634459;  CURVE_OUT_V[277] = 0.118640248;
    CURVE_IN_V[278] = 2.46521226;  CURVE_OUT_V[278] = 0.114346498;
    CURVE_IN_V[279] = 2.47407993;  CURVE_OUT_V[279] = 0.110132727;
    CURVE_IN_V[280] = 2.4829476;  CURVE_OUT_V[280] = 0.10599788;
    CURVE_IN_V[281] = 2.49181527;  CURVE_OUT_V[281] = 0.101940995;
    CURVE_IN_V[282] = 2.50068294;  CURVE_OUT_V[282] = 0.097961193;
    CURVE_IN_V[283] = 2.50955061;  CURVE_OUT_V[283] = 0.0940576798;
    CURVE_IN_V[284] = 2.51841828;  CURVE_OUT_V[284] = 0.090229743;
    CURVE_IN_V[285] = 2.52728595;  CURVE_OUT_V[285] = 0.0864767534;
    CURVE_IN_V[286] = 2.53615362;  CURVE_OUT_V[286] = 0.0827981669;
    CURVE_IN_V[287] = 2.54502129;  CURVE_OUT_V[287] = 0.0791935273;
    CURVE_IN_V[288] = 2.55388896;  CURVE_OUT_V[288] = 0.0756624701;
    CURVE_IN_V[289] = 2.56275663;  CURVE_OUT_V[289] = 0.072204727;
    CURVE_IN_V[290] = 2.5716243;  CURVE_OUT_V[290] = 0.0688201304;
    CURVE_IN_V[291] = 2.58049197;  CURVE_OUT_V[291] = 0.0655086196;
    CURVE_IN_V[292] = 2.58935964;  CURVE_OUT_V[292] = 0.0622702468;
    CURVE_IN_V[293] = 2.59822731;  CURVE_OUT_V[293] = 0.0591051831;
    CURVE_IN_V[294] = 2.60709498;  CURVE_OUT_V[294] = 0.0560137255;
    CURVE_IN_V[295] = 2.61596265;  CURVE_OUT_V[295] = 0.0529963032;
    CURVE_IN_V[296] = 2.62483032;  CURVE_OUT_V[296] = 0.0500534843;
    CURVE_IN_V[297] = 2.63369799;  CURVE_OUT_V[297] = 0.0471859807;
    CURVE_IN_V[298] = 2.64256566;  CURVE_OUT_V[298] = 0.0443946533;
    CURVE_IN_V[299] = 2.65143333;  CURVE_OUT_V[299] = 0.0416805149;
    CURVE_IN_V[300] = 2.660301;  CURVE_OUT_V[300] = 0.0390447307;
    CURVE_IN_V[301] = 2.66916867;  CURVE_OUT_V[301] = 0.0364886169;
    CURVE_IN_V[302] = 2.67803634;  CURVE_OUT_V[302] = 0.0340136346;
    CURVE_IN_V[303] = 2.68690401;  CURVE_OUT_V[303] = 0.0316213804;
    CURVE_IN_V[304] = 2.69577168;  CURVE_OUT_V[304] = 0.0293135701;
    CURVE_IN_V[305] = 2.70463935;  CURVE_OUT_V[305] = 0.027092018;
    CURVE_IN_V[306] = 2.71350702;  CURVE_OUT_V[306] = 0.0249586072;
    CURVE_IN_V[307] = 2.72237469;  CURVE_OUT_V[307] = 0.0229152529;
    CURVE_IN_V[308] = 2.73124236;  CURVE_OUT_V[308] = 0.0209638569;
    CURVE_IN_V[309] = 2.74011003;  CURVE_OUT_V[309] = 0.0191062535;
    CURVE_IN_V[310] = 2.7489777;  CURVE_OUT_V[310] = 0.0173441459;
    CURVE_IN_V[311] = 2.75784537;  CURVE_OUT_V[311] = 0.0156790357;
    CURVE_IN_V[312] = 2.76671304;  CURVE_OUT_V[312] = 0.0141121456;
    CURVE_IN_V[313] = 2.77558071;  CURVE_OUT_V[313] = 0.0126443377;
    CURVE_IN_V[314] = 2.78444838;  CURVE_OUT_V[314] = 0.0112760314;
    CURVE_IN_V[315] = 2.79331605;  CURVE_OUT_V[315] = 0.0100071238;
    CURVE_IN_V[316] = 2.80218372;  CURVE_OUT_V[316] = 0.0088369188;
    CURVE_IN_V[317] = 2.81105139;  CURVE_OUT_V[317] = 0.00776406778;
    CURVE_IN_V[318] = 2.81991906;  CURVE_OUT_V[318] = 0.00678652967;
    CURVE_IN_V[319] = 2.82878673;  CURVE_OUT_V[319] = 0.0059015533;
    CURVE_IN_V[320] = 2.8376544;  CURVE_OUT_V[320] = 0.00510568658;
    CURVE_IN_V[321] = 2.84652207;  CURVE_OUT_V[321] = 0.00439481457;
    CURVE_IN_V[322] = 2.85538974;  CURVE_OUT_V[322] = 0.00376422657;
    CURVE_IN_V[323] = 2.86425741;  CURVE_OUT_V[323] = 0.00320871013;
    CURVE_IN_V[324] = 2.87312508;  CURVE_OUT_V[324] = 0.00272266721;
    CURVE_IN_V[325] = 2.88199275;  CURVE_OUT_V[325] = 0.00230024603;
    CURVE_IN_V[326] = 2.89086042;  CURVE_OUT_V[326] = 0.00193548036;
    CURVE_IN_V[327] = 2.89972809;  CURVE_OUT_V[327] = 0.00162242736;
    CURVE_IN_V[328] = 2.90859576;  CURVE_OUT_V[328] = 0.00135529552;
    CURVE_IN_V[329] = 2.91746343;  CURVE_OUT_V[329] = 0.00112855537;
    CURVE_IN_V[330] = 2.9263311;  CURVE_OUT_V[330] = 0.000937027766;
    CURVE_IN_V[331] = 2.93519877;  CURVE_OUT_V[331] = 0.000775946883;
    CURVE_IN_V[332] = 2.94406644;  CURVE_OUT_V[332] = 0.000640997754;
    CURVE_IN_V[333] = 2.95293411;  CURVE_OUT_V[333] = 0.000528330248;
    CURVE_IN_V[334] = 2.96180178;  CURVE_OUT_V[334] = 0.00043455311;
    CURVE_IN_V[335] = 2.97066945;  CURVE_OUT_V[335] = 0.0003567126;
    CURVE_IN_V[336] = 2.97953712;  CURVE_OUT_V[336] = 0.000292260469;
    CURVE_IN_V[337] = 2.98840479;  CURVE_OUT_V[337] = 0.00023901569;
    CURVE_IN_V[338] = 2.99727246;  CURVE_OUT_V[338] = 0.000195123629;
    CURVE_IN_V[339] = 3.00614013;  CURVE_OUT_V[339] = 0.000159015452;
    CURVE_IN_V[340] = 3.0150078;  CURVE_OUT_V[340] = 0.000129369677;
    CURVE_IN_V[341] = 3.02387547;  CURVE_OUT_V[341] = 0.000105076995;
    CURVE_IN_V[342] = 3.03274314;  CURVE_OUT_V[342] = 8.5208884e-05;
    CURVE_IN_V[343] = 3.04161081;  CURVE_OUT_V[343] = 6.89901042e-05;
    CURVE_IN_V[344] = 3.05047848;  CURVE_OUT_V[344] = 5.57748989e-05;
    CURVE_IN_V[345] = 3.05934615;  CURVE_OUT_V[345] = 4.50265739e-05;
    CURVE_IN_V[346] = 3.06821382;  CURVE_OUT_V[346] = 3.63000761e-05;
    CURVE_IN_V[347] = 3.07708149;  CURVE_OUT_V[347] = 2.92271841e-05;
    CURVE_IN_V[348] = 3.08594916;  CURVE_OUT_V[348] = 2.350395e-05;
    CURVE_IN_V[349] = 3.09481683;  CURVE_OUT_V[349] = 1.88800707e-05;
    CURVE_IN_V[350] = 3.1036845;  CURVE_OUT_V[350] = 1.5149909e-05;
    CURVE_IN_V[351] = 3.11255217;  CURVE_OUT_V[351] = 1.21449223e-05;
    CURVE_IN_V[352] = 3.12141984;  CURVE_OUT_V[352] = 9.72729245e-06;
    CURVE_IN_V[353] = 3.13028751;  CURVE_OUT_V[353] = 7.78458116e-06;
    CURVE_IN_V[354] = 3.13915518;  CURVE_OUT_V[354] = 6.22525673e-06;
    CURVE_IN_V[355] = 3.14802285;  CURVE_OUT_V[355] = 4.97496275e-06;
    CURVE_IN_V[356] = 3.15689052;  CURVE_OUT_V[356] = 3.97341504e-06;
    CURVE_IN_V[357] = 3.16575819;  CURVE_OUT_V[357] = 3.17182969e-06;
    CURVE_IN_V[358] = 3.17462586;  CURVE_OUT_V[358] = 2.53079795e-06;
    CURVE_IN_V[359] = 3.18349353;  CURVE_OUT_V[359] = 2.01853619e-06;
    CURVE_IN_V[360] = 3.1923612;  CURVE_OUT_V[360] = 1.60944887e-06;
    CURVE_IN_V[361] = 3.20122887;  CURVE_OUT_V[361] = 1.28295225e-06;
    CURVE_IN_V[362] = 3.21009654;  CURVE_OUT_V[362] = 1.02251391e-06;
    CURVE_IN_V[363] = 3.21896421;  CURVE_OUT_V[363] = 8.14870739e-07;
    CURVE_IN_V[364] = 3.22783188;  CURVE_OUT_V[364] = 6.49393619e-07;
    CURVE_IN_V[365] = 3.23669955;  CURVE_OUT_V[365] = 5.17572463e-07;
    CURVE_IN_V[366] = 3.24556722;  CURVE_OUT_V[366] = 4.12599677e-07;
    CURVE_IN_V[367] = 3.25443489;  CURVE_OUT_V[367] = 3.29033832e-07;
    CURVE_IN_V[368] = 3.26330256;  CURVE_OUT_V[368] = 2.62528583e-07;
    CURVE_IN_V[369] = 3.27217023;  CURVE_OUT_V[369] = 2.09614495e-07;
    CURVE_IN_V[370] = 3.2810379;  CURVE_OUT_V[370] = 1.67523713e-07;
    CURVE_IN_V[371] = 3.28990557;  CURVE_OUT_V[371] = 1.34049232e-07;
    CURVE_IN_V[372] = 3.29877324;  CURVE_OUT_V[372] = 1.07432065e-07;
    CURVE_IN_V[373] = 3.30764091;  CURVE_OUT_V[373] = 8.62708801e-08;
    CURVE_IN_V[374] = 3.31650858;  CURVE_OUT_V[374] = 6.94496976e-08;
    CURVE_IN_V[375] = 3.32537625;  CURVE_OUT_V[375] = 5.60800769e-08;
    CURVE_IN_V[376] = 3.33424392;  CURVE_OUT_V[376] = 4.54549353e-08;
    CURVE_IN_V[377] = 3.34311159;  CURVE_OUT_V[377] = 3.70116786e-08;
    CURVE_IN_V[378] = 3.35197926;  CURVE_OUT_V[378] = 3.03027807e-08;
    CURVE_IN_V[379] = 3.36084693;  CURVE_OUT_V[379] = 2.49723254e-08;
    CURVE_IN_V[380] = 3.3697146;  CURVE_OUT_V[380] = 2.07373072e-08;
    CURVE_IN_V[381] = 3.37858227;  CURVE_OUT_V[381] = 1.73727327e-08;
    CURVE_IN_V[382] = 3.38744994;  CURVE_OUT_V[382] = 1.46997566e-08;
    CURVE_IN_V[383] = 3.39631761;  CURVE_OUT_V[383] = 1.25762348e-08;
    CURVE_IN_V[384] = 3.40518528;  CURVE_OUT_V[384] = 1.0889207e-08;
    CURVE_IN_V[385] = 3.41405295;  CURVE_OUT_V[385] = 9.54891368e-09;
    CURVE_IN_V[386] = 3.42292062;  CURVE_OUT_V[386] = 8.48403819e-09;
    CURVE_IN_V[387] = 3.43178829;  CURVE_OUT_V[387] = 7.63792218e-09;
    CURVE_IN_V[388] = 3.44065596;  CURVE_OUT_V[388] = 6.96555536e-09;
    CURVE_IN_V[389] = 3.44952363;  CURVE_OUT_V[389] = 6.43118408e-09;
    CURVE_IN_V[390] = 3.4583913;  CURVE_OUT_V[390] = 6.00640835e-09;
    CURVE_IN_V[391] = 3.46725897;  CURVE_OUT_V[391] = 5.66867162e-09;
    CURVE_IN_V[392] = 3.47612664;  CURVE_OUT_V[392] = 5.40005796e-09;
    CURVE_IN_V[393] = 3.48499431;  CURVE_OUT_V[393] = 5.18633926e-09;
    CURVE_IN_V[394] = 3.49386198;  CURVE_OUT_V[394] = 5.01621573e-09;
    CURVE_IN_V[395] = 3.50272965;  CURVE_OUT_V[395] = 4.88071341e-09;
    CURVE_IN_V[396] = 3.51159732;  CURVE_OUT_V[396] = 4.77270576e-09;
    CURVE_IN_V[397] = 3.52046499;  CURVE_OUT_V[397] = 4.68653428e-09;
    CURVE_IN_V[398] = 3.52933266;  CURVE_OUT_V[398] = 4.61770483e-09;
    CURVE_IN_V[399] = 3.53820033;  CURVE_OUT_V[399] = 4.56264869e-09;
    CURVE_IN_V[400] = 3.547068;  CURVE_OUT_V[400] = 4.51853299e-09;
    curve_loaded = 1'b1;
  endfunction

endmodule

// NOTES
//
// NOTE 1. Load. The output drives C_LOAD_F farads to ground. Its default,
//         40.66 fF, is the load on net outm2 at instance ro_vco/xinv11 of the
//         parent netlist: device capacitance 40.66 fF (xinv2 gaincell.out-,
//         xinv3 gaincell.in+, xinv12 inv2.in). It was measured in ngspice
//         with those cards alone on the node, the node driven rail to rail
//         and back by a ramp of 271.5 ps 10%-90%, as (charge in on the rise -
//         charge in on the fall) / (2 x swing), which cancels static
//         conduction. xinv2 (gaincell.out-) also drives this net; the
//         measurement holds its gates at the rail that turns its channels
//         off, so its capacitance is included and its drive is not modelled.
//         Override per instance, e.g. #(.C_LOAD_F(8.132e-14)) for twice the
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
//         (477.2 ps, the longest edge in the table). The DC transfer is
//         therefore the measured one, while an input ramping toward the
//         threshold keeps postponing the update and the output does not move
//         ahead of its delay.
//
// NOTE 8. Load axis. Measured at 0 fF, 20.33 fF, 40.66 fF, 81.32 fF, 162.6
//         fF, that is 0, 0.5, 1, 2, 4 times the default: zero is the unloaded
//         deck, and 0.5x to 4x spans a factor of 8 around the default for an
//         instance whose fan-out differs from the one measured. Between
//         points delay and time constant are interpolated linearly in load:
//         predicting each interior point from its neighbours, the worst error
//         is 12.2 ps linear in load and 48.4 ps linear in log(load). Outside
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
