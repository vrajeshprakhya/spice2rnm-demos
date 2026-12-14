`timescale 1fs/1fs
// inv1: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 334.8 ps rising, 221.8 ps falling), 0.5x..2x.
// Load: C_LOAD_F, default 40.71 fF measured in the parent netlist (see NOTE 1).
// Supply, ground and body pins are declared but not read (see NOTE 2).

module inv1 #(
  parameter real C_LOAD_F = 4.071e-14  // F, output load (see NOTE 1)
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
  localparam real V_THRESHOLD = 1.750098533;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999946;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 4.52588394e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999732;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.8363584;  // V, 10%-90% of the characterized input range, 0.0..3.545448 V

  // Edge timing by input slew (see NOTE 4)
  localparam int  N_SLEW    = 5;                // table entries
  localparam int  N_LEVELS  = 8;                // output steps per edge (see NOTE 5)
  localparam real T_JOIN_S  = 8.370073847e-10;  // s, longest input-event gap read as one ramp (see NOTE 6)
  localparam real T_QUIET_S = 4.782499971e-10;  // s, settle delay for a change that does not cross (see NOTE 7)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Load axis (see NOTE 8)
  localparam int  N_LOAD    = 5;  // table entries

  // Slew x load tables, set by their initializers and never written (see NOTE 9)
  real SLEW_S [0:N_SLEW-1] = '{1.108757462e-10, 1.738129922e-10, 2.724757873e-10, 4.271432979e-10, 6.696059077e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 2.035e-14, 4.071e-14, 8.142e-14, 1.628e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.387294813e-11, 3.925937704e-11, 4.536610214e-11, 5.217660857e-11, 5.960848143e-11},
    '{6.628780409e-11, 7.839027332e-11, 9.302916339e-11, 1.100171186e-10, 1.294322123e-10},
    '{9.087228303e-11, 1.061412217e-10, 1.262293586e-10, 1.506050225e-10, 1.789505171e-10},
    '{1.404479584e-10, 1.549806709e-10, 1.788476542e-10, 2.133343338e-10, 2.55511924e-10},
    '{2.402343089e-10, 2.540488349e-10, 2.766391032e-10, 3.136245197e-10, 3.718630645e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.118582702e-11, 4.563769165e-11, 5.134755462e-11, 5.807931559e-11, 6.562857695e-11},
    '{8.931363198e-11, 9.871133014e-11, 1.098243667e-10, 1.245925585e-10, 1.431629496e-10},
    '{1.337049139e-10, 1.427779831e-10, 1.582287553e-10, 1.77146606e-10, 2.018481288e-10},
    '{2.231757726e-10, 2.310565722e-10, 2.452708898e-10, 2.703247439e-10, 3.035145017e-10},
    '{4.024877823e-10, 4.094341389e-10, 4.217214197e-10, 4.435209233e-10, 4.817873966e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.451038706e-11, 3.28168216e-11, 4.465631038e-11, 6.151422295e-11, 8.566566151e-11},
    '{4.406329753e-11, 5.339477041e-11, 6.84388046e-11, 9.066276405e-11, 1.222856105e-10},
    '{6.69951355e-11, 7.328931987e-11, 8.724959304e-11, 1.111652267e-10, 1.467013e-10},
    '{1.182568953e-10, 1.203142108e-10, 1.287269382e-10, 1.487338972e-10, 1.863305129e-10},
    '{2.246777451e-10, 2.246776357e-10, 2.260280301e-10, 2.360758727e-10, 2.633472491e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.912036696e-11, 3.54524527e-11, 4.587731243e-11, 6.146616653e-11, 8.41354695e-11},
    '{6.910186258e-11, 7.548272634e-11, 8.764216601e-11, 1.047562391e-10, 1.322549646e-10},
    '{1.130271527e-10, 1.168998319e-10, 1.26280322e-10, 1.447431241e-10, 1.724922248e-10},
    '{2.057785877e-10, 2.058440942e-10, 2.104974288e-10, 2.235724556e-10, 2.505752234e-10},
    '{3.916849527e-10, 3.916851684e-10, 3.916856563e-10, 3.956397034e-10, 4.127280176e-10}};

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
  localparam real DOMAIN_HI  = 3.545448;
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
    CURVE_IN_V[  1] = 0.00886362;  CURVE_OUT_V[  1] = 3.29999933;
    CURVE_IN_V[  2] = 0.01772724;  CURVE_OUT_V[  2] = 3.29999916;
    CURVE_IN_V[  3] = 0.02659086;  CURVE_OUT_V[  3] = 3.29999895;
    CURVE_IN_V[  4] = 0.03545448;  CURVE_OUT_V[  4] = 3.2999987;
    CURVE_IN_V[  5] = 0.0443181;  CURVE_OUT_V[  5] = 3.29999838;
    CURVE_IN_V[  6] = 0.05318172;  CURVE_OUT_V[  6] = 3.29999798;
    CURVE_IN_V[  7] = 0.06204534;  CURVE_OUT_V[  7] = 3.29999749;
    CURVE_IN_V[  8] = 0.07090896;  CURVE_OUT_V[  8] = 3.29999687;
    CURVE_IN_V[  9] = 0.07977258;  CURVE_OUT_V[  9] = 3.29999611;
    CURVE_IN_V[ 10] = 0.0886362;  CURVE_OUT_V[ 10] = 3.29999517;
    CURVE_IN_V[ 11] = 0.09749982;  CURVE_OUT_V[ 11] = 3.299994;
    CURVE_IN_V[ 12] = 0.10636344;  CURVE_OUT_V[ 12] = 3.29999255;
    CURVE_IN_V[ 13] = 0.11522706;  CURVE_OUT_V[ 13] = 3.29999075;
    CURVE_IN_V[ 14] = 0.12409068;  CURVE_OUT_V[ 14] = 3.29998854;
    CURVE_IN_V[ 15] = 0.1329543;  CURVE_OUT_V[ 15] = 3.2999858;
    CURVE_IN_V[ 16] = 0.14181792;  CURVE_OUT_V[ 16] = 3.29998243;
    CURVE_IN_V[ 17] = 0.15068154;  CURVE_OUT_V[ 17] = 3.29997828;
    CURVE_IN_V[ 18] = 0.15954516;  CURVE_OUT_V[ 18] = 3.29997317;
    CURVE_IN_V[ 19] = 0.16840878;  CURVE_OUT_V[ 19] = 3.29996691;
    CURVE_IN_V[ 20] = 0.1772724;  CURVE_OUT_V[ 20] = 3.29995922;
    CURVE_IN_V[ 21] = 0.18613602;  CURVE_OUT_V[ 21] = 3.29994982;
    CURVE_IN_V[ 22] = 0.19499964;  CURVE_OUT_V[ 22] = 3.29993833;
    CURVE_IN_V[ 23] = 0.20386326;  CURVE_OUT_V[ 23] = 3.29992433;
    CURVE_IN_V[ 24] = 0.21272688;  CURVE_OUT_V[ 24] = 3.29990728;
    CURVE_IN_V[ 25] = 0.2215905;  CURVE_OUT_V[ 25] = 3.29988656;
    CURVE_IN_V[ 26] = 0.23045412;  CURVE_OUT_V[ 26] = 3.29986144;
    CURVE_IN_V[ 27] = 0.23931774;  CURVE_OUT_V[ 27] = 3.29983105;
    CURVE_IN_V[ 28] = 0.24818136;  CURVE_OUT_V[ 28] = 3.29979435;
    CURVE_IN_V[ 29] = 0.25704498;  CURVE_OUT_V[ 29] = 3.29975012;
    CURVE_IN_V[ 30] = 0.2659086;  CURVE_OUT_V[ 30] = 3.29969696;
    CURVE_IN_V[ 31] = 0.27477222;  CURVE_OUT_V[ 31] = 3.29963319;
    CURVE_IN_V[ 32] = 0.28363584;  CURVE_OUT_V[ 32] = 3.2995569;
    CURVE_IN_V[ 33] = 0.29249946;  CURVE_OUT_V[ 33] = 3.29946588;
    CURVE_IN_V[ 34] = 0.30136308;  CURVE_OUT_V[ 34] = 3.29935761;
    CURVE_IN_V[ 35] = 0.3102267;  CURVE_OUT_V[ 35] = 3.29922924;
    CURVE_IN_V[ 36] = 0.31909032;  CURVE_OUT_V[ 36] = 3.29907757;
    CURVE_IN_V[ 37] = 0.32795394;  CURVE_OUT_V[ 37] = 3.29889909;
    CURVE_IN_V[ 38] = 0.33681756;  CURVE_OUT_V[ 38] = 3.29868998;
    CURVE_IN_V[ 39] = 0.34568118;  CURVE_OUT_V[ 39] = 3.29844615;
    CURVE_IN_V[ 40] = 0.3545448;  CURVE_OUT_V[ 40] = 3.29816331;
    CURVE_IN_V[ 41] = 0.36340842;  CURVE_OUT_V[ 41] = 3.29783705;
    CURVE_IN_V[ 42] = 0.37227204;  CURVE_OUT_V[ 42] = 3.29746294;
    CURVE_IN_V[ 43] = 0.38113566;  CURVE_OUT_V[ 43] = 3.29703663;
    CURVE_IN_V[ 44] = 0.38999928;  CURVE_OUT_V[ 44] = 3.29655399;
    CURVE_IN_V[ 45] = 0.3988629;  CURVE_OUT_V[ 45] = 3.29601122;
    CURVE_IN_V[ 46] = 0.40772652;  CURVE_OUT_V[ 46] = 3.29540494;
    CURVE_IN_V[ 47] = 0.41659014;  CURVE_OUT_V[ 47] = 3.29473233;
    CURVE_IN_V[ 48] = 0.42545376;  CURVE_OUT_V[ 48] = 3.29399115;
    CURVE_IN_V[ 49] = 0.43431738;  CURVE_OUT_V[ 49] = 3.29317981;
    CURVE_IN_V[ 50] = 0.443181;  CURVE_OUT_V[ 50] = 3.2922974;
    CURVE_IN_V[ 51] = 0.45204462;  CURVE_OUT_V[ 51] = 3.29134365;
    CURVE_IN_V[ 52] = 0.46090824;  CURVE_OUT_V[ 52] = 3.29031893;
    CURVE_IN_V[ 53] = 0.46977186;  CURVE_OUT_V[ 53] = 3.28922416;
    CURVE_IN_V[ 54] = 0.47863548;  CURVE_OUT_V[ 54] = 3.28806076;
    CURVE_IN_V[ 55] = 0.4874991;  CURVE_OUT_V[ 55] = 3.28683055;
    CURVE_IN_V[ 56] = 0.49636272;  CURVE_OUT_V[ 56] = 3.28553568;
    CURVE_IN_V[ 57] = 0.50522634;  CURVE_OUT_V[ 57] = 3.28417854;
    CURVE_IN_V[ 58] = 0.51408996;  CURVE_OUT_V[ 58] = 3.28276166;
    CURVE_IN_V[ 59] = 0.52295358;  CURVE_OUT_V[ 59] = 3.28128767;
    CURVE_IN_V[ 60] = 0.5318172;  CURVE_OUT_V[ 60] = 3.27975919;
    CURVE_IN_V[ 61] = 0.54068082;  CURVE_OUT_V[ 61] = 3.27817882;
    CURVE_IN_V[ 62] = 0.54954444;  CURVE_OUT_V[ 62] = 3.27654904;
    CURVE_IN_V[ 63] = 0.55840806;  CURVE_OUT_V[ 63] = 3.27487224;
    CURVE_IN_V[ 64] = 0.56727168;  CURVE_OUT_V[ 64] = 3.27315064;
    CURVE_IN_V[ 65] = 0.5761353;  CURVE_OUT_V[ 65] = 3.2713863;
    CURVE_IN_V[ 66] = 0.58499892;  CURVE_OUT_V[ 66] = 3.2695811;
    CURVE_IN_V[ 67] = 0.59386254;  CURVE_OUT_V[ 67] = 3.26773673;
    CURVE_IN_V[ 68] = 0.60272616;  CURVE_OUT_V[ 68] = 3.26585473;
    CURVE_IN_V[ 69] = 0.61158978;  CURVE_OUT_V[ 69] = 3.26393642;
    CURVE_IN_V[ 70] = 0.6204534;  CURVE_OUT_V[ 70] = 3.26198297;
    CURVE_IN_V[ 71] = 0.62931702;  CURVE_OUT_V[ 71] = 3.25999542;
    CURVE_IN_V[ 72] = 0.63818064;  CURVE_OUT_V[ 72] = 3.2579746;
    CURVE_IN_V[ 73] = 0.64704426;  CURVE_OUT_V[ 73] = 3.25592125;
    CURVE_IN_V[ 74] = 0.65590788;  CURVE_OUT_V[ 74] = 3.25383596;
    CURVE_IN_V[ 75] = 0.6647715;  CURVE_OUT_V[ 75] = 3.2517192;
    CURVE_IN_V[ 76] = 0.67363512;  CURVE_OUT_V[ 76] = 3.24957135;
    CURVE_IN_V[ 77] = 0.68249874;  CURVE_OUT_V[ 77] = 3.24739268;
    CURVE_IN_V[ 78] = 0.69136236;  CURVE_OUT_V[ 78] = 3.24518337;
    CURVE_IN_V[ 79] = 0.70022598;  CURVE_OUT_V[ 79] = 3.24294355;
    CURVE_IN_V[ 80] = 0.7090896;  CURVE_OUT_V[ 80] = 3.24067324;
    CURVE_IN_V[ 81] = 0.71795322;  CURVE_OUT_V[ 81] = 3.23837243;
    CURVE_IN_V[ 82] = 0.72681684;  CURVE_OUT_V[ 82] = 3.23604104;
    CURVE_IN_V[ 83] = 0.73568046;  CURVE_OUT_V[ 83] = 3.23367894;
    CURVE_IN_V[ 84] = 0.74454408;  CURVE_OUT_V[ 84] = 3.23128595;
    CURVE_IN_V[ 85] = 0.7534077;  CURVE_OUT_V[ 85] = 3.22886187;
    CURVE_IN_V[ 86] = 0.76227132;  CURVE_OUT_V[ 86] = 3.22640644;
    CURVE_IN_V[ 87] = 0.77113494;  CURVE_OUT_V[ 87] = 3.22391937;
    CURVE_IN_V[ 88] = 0.77999856;  CURVE_OUT_V[ 88] = 3.22140036;
    CURVE_IN_V[ 89] = 0.78886218;  CURVE_OUT_V[ 89] = 3.21884906;
    CURVE_IN_V[ 90] = 0.7977258;  CURVE_OUT_V[ 90] = 3.21626509;
    CURVE_IN_V[ 91] = 0.80658942;  CURVE_OUT_V[ 91] = 3.21364806;
    CURVE_IN_V[ 92] = 0.81545304;  CURVE_OUT_V[ 92] = 3.21099755;
    CURVE_IN_V[ 93] = 0.82431666;  CURVE_OUT_V[ 93] = 3.20831312;
    CURVE_IN_V[ 94] = 0.83318028;  CURVE_OUT_V[ 94] = 3.2055943;
    CURVE_IN_V[ 95] = 0.8420439;  CURVE_OUT_V[ 95] = 3.20284061;
    CURVE_IN_V[ 96] = 0.85090752;  CURVE_OUT_V[ 96] = 3.20005153;
    CURVE_IN_V[ 97] = 0.85977114;  CURVE_OUT_V[ 97] = 3.19722654;
    CURVE_IN_V[ 98] = 0.86863476;  CURVE_OUT_V[ 98] = 3.19436507;
    CURVE_IN_V[ 99] = 0.87749838;  CURVE_OUT_V[ 99] = 3.19146657;
    CURVE_IN_V[100] = 0.886362;  CURVE_OUT_V[100] = 3.18853042;
    CURVE_IN_V[101] = 0.89522562;  CURVE_OUT_V[101] = 3.18555601;
    CURVE_IN_V[102] = 0.90408924;  CURVE_OUT_V[102] = 3.1825427;
    CURVE_IN_V[103] = 0.91295286;  CURVE_OUT_V[103] = 3.1794898;
    CURVE_IN_V[104] = 0.92181648;  CURVE_OUT_V[104] = 3.17639664;
    CURVE_IN_V[105] = 0.9306801;  CURVE_OUT_V[105] = 3.17326247;
    CURVE_IN_V[106] = 0.93954372;  CURVE_OUT_V[106] = 3.17008657;
    CURVE_IN_V[107] = 0.94840734;  CURVE_OUT_V[107] = 3.16686814;
    CURVE_IN_V[108] = 0.95727096;  CURVE_OUT_V[108] = 3.16360637;
    CURVE_IN_V[109] = 0.96613458;  CURVE_OUT_V[109] = 3.16030044;
    CURVE_IN_V[110] = 0.9749982;  CURVE_OUT_V[110] = 3.15694945;
    CURVE_IN_V[111] = 0.98386182;  CURVE_OUT_V[111] = 3.15355251;
    CURVE_IN_V[112] = 0.99272544;  CURVE_OUT_V[112] = 3.15010867;
    CURVE_IN_V[113] = 1.00158906;  CURVE_OUT_V[113] = 3.14661695;
    CURVE_IN_V[114] = 1.01045268;  CURVE_OUT_V[114] = 3.14307632;
    CURVE_IN_V[115] = 1.0193163;  CURVE_OUT_V[115] = 3.13948572;
    CURVE_IN_V[116] = 1.02817992;  CURVE_OUT_V[116] = 3.13584403;
    CURVE_IN_V[117] = 1.03704354;  CURVE_OUT_V[117] = 3.13215011;
    CURVE_IN_V[118] = 1.04590716;  CURVE_OUT_V[118] = 3.12840276;
    CURVE_IN_V[119] = 1.05477078;  CURVE_OUT_V[119] = 3.1246007;
    CURVE_IN_V[120] = 1.0636344;  CURVE_OUT_V[120] = 3.12074264;
    CURVE_IN_V[121] = 1.07249802;  CURVE_OUT_V[121] = 3.11682721;
    CURVE_IN_V[122] = 1.08136164;  CURVE_OUT_V[122] = 3.11285298;
    CURVE_IN_V[123] = 1.09022526;  CURVE_OUT_V[123] = 3.10881846;
    CURVE_IN_V[124] = 1.09908888;  CURVE_OUT_V[124] = 3.10472209;
    CURVE_IN_V[125] = 1.1079525;  CURVE_OUT_V[125] = 3.10056225;
    CURVE_IN_V[126] = 1.11681612;  CURVE_OUT_V[126] = 3.09633723;
    CURVE_IN_V[127] = 1.12567974;  CURVE_OUT_V[127] = 3.09204524;
    CURVE_IN_V[128] = 1.13454336;  CURVE_OUT_V[128] = 3.08768443;
    CURVE_IN_V[129] = 1.14340698;  CURVE_OUT_V[129] = 3.08325284;
    CURVE_IN_V[130] = 1.1522706;  CURVE_OUT_V[130] = 3.07874841;
    CURVE_IN_V[131] = 1.16113422;  CURVE_OUT_V[131] = 3.07416899;
    CURVE_IN_V[132] = 1.16999784;  CURVE_OUT_V[132] = 3.06951233;
    CURVE_IN_V[133] = 1.17886146;  CURVE_OUT_V[133] = 3.06477604;
    CURVE_IN_V[134] = 1.18772508;  CURVE_OUT_V[134] = 3.05995764;
    CURVE_IN_V[135] = 1.1965887;  CURVE_OUT_V[135] = 3.05505451;
    CURVE_IN_V[136] = 1.20545232;  CURVE_OUT_V[136] = 3.05006386;
    CURVE_IN_V[137] = 1.21431594;  CURVE_OUT_V[137] = 3.04498281;
    CURVE_IN_V[138] = 1.22317956;  CURVE_OUT_V[138] = 3.03980826;
    CURVE_IN_V[139] = 1.23204318;  CURVE_OUT_V[139] = 3.03453698;
    CURVE_IN_V[140] = 1.2409068;  CURVE_OUT_V[140] = 3.02916555;
    CURVE_IN_V[141] = 1.24977042;  CURVE_OUT_V[141] = 3.02369033;
    CURVE_IN_V[142] = 1.25863404;  CURVE_OUT_V[142] = 3.01810749;
    CURVE_IN_V[143] = 1.26749766;  CURVE_OUT_V[143] = 3.01241296;
    CURVE_IN_V[144] = 1.27636128;  CURVE_OUT_V[144] = 3.00660242;
    CURVE_IN_V[145] = 1.2852249;  CURVE_OUT_V[145] = 3.00067129;
    CURVE_IN_V[146] = 1.29408852;  CURVE_OUT_V[146] = 2.99461468;
    CURVE_IN_V[147] = 1.30295214;  CURVE_OUT_V[147] = 2.9884274;
    CURVE_IN_V[148] = 1.31181576;  CURVE_OUT_V[148] = 2.98210391;
    CURVE_IN_V[149] = 1.32067938;  CURVE_OUT_V[149] = 2.97563826;
    CURVE_IN_V[150] = 1.329543;  CURVE_OUT_V[150] = 2.96902414;
    CURVE_IN_V[151] = 1.33840662;  CURVE_OUT_V[151] = 2.96225474;
    CURVE_IN_V[152] = 1.34727024;  CURVE_OUT_V[152] = 2.95532276;
    CURVE_IN_V[153] = 1.35613386;  CURVE_OUT_V[153] = 2.94822036;
    CURVE_IN_V[154] = 1.36499748;  CURVE_OUT_V[154] = 2.94093909;
    CURVE_IN_V[155] = 1.3738611;  CURVE_OUT_V[155] = 2.93346981;
    CURVE_IN_V[156] = 1.38272472;  CURVE_OUT_V[156] = 2.92580264;
    CURVE_IN_V[157] = 1.39158834;  CURVE_OUT_V[157] = 2.91792685;
    CURVE_IN_V[158] = 1.40045196;  CURVE_OUT_V[158] = 2.90983078;
    CURVE_IN_V[159] = 1.40931558;  CURVE_OUT_V[159] = 2.90150171;
    CURVE_IN_V[160] = 1.4181792;  CURVE_OUT_V[160] = 2.89292573;
    CURVE_IN_V[161] = 1.42704282;  CURVE_OUT_V[161] = 2.88408759;
    CURVE_IN_V[162] = 1.43590644;  CURVE_OUT_V[162] = 2.87497049;
    CURVE_IN_V[163] = 1.44477006;  CURVE_OUT_V[163] = 2.86555588;
    CURVE_IN_V[164] = 1.45363368;  CURVE_OUT_V[164] = 2.85582321;
    CURVE_IN_V[165] = 1.4624973;  CURVE_OUT_V[165] = 2.84574959;
    CURVE_IN_V[166] = 1.47136092;  CURVE_OUT_V[166] = 2.83530941;
    CURVE_IN_V[167] = 1.48022454;  CURVE_OUT_V[167] = 2.82447392;
    CURVE_IN_V[168] = 1.48908816;  CURVE_OUT_V[168] = 2.81321062;
    CURVE_IN_V[169] = 1.49795178;  CURVE_OUT_V[169] = 2.8014826;
    CURVE_IN_V[170] = 1.5068154;  CURVE_OUT_V[170] = 2.78924762;
    CURVE_IN_V[171] = 1.51567902;  CURVE_OUT_V[171] = 2.77645706;
    CURVE_IN_V[172] = 1.52454264;  CURVE_OUT_V[172] = 2.76305446;
    CURVE_IN_V[173] = 1.53340626;  CURVE_OUT_V[173] = 2.74897375;
    CURVE_IN_V[174] = 1.54226988;  CURVE_OUT_V[174] = 2.73413677;
    CURVE_IN_V[175] = 1.5511335;  CURVE_OUT_V[175] = 2.71845014;
    CURVE_IN_V[176] = 1.55999712;  CURVE_OUT_V[176] = 2.70180088;
    CURVE_IN_V[177] = 1.56886074;  CURVE_OUT_V[177] = 2.68405044;
    CURVE_IN_V[178] = 1.57772436;  CURVE_OUT_V[178] = 2.66502634;
    CURVE_IN_V[179] = 1.58658798;  CURVE_OUT_V[179] = 2.64451024;
    CURVE_IN_V[180] = 1.5954516;  CURVE_OUT_V[180] = 2.62222091;
    CURVE_IN_V[181] = 1.60431522;  CURVE_OUT_V[181] = 2.59778987;
    CURVE_IN_V[182] = 1.61317884;  CURVE_OUT_V[182] = 2.5707283;
    CURVE_IN_V[183] = 1.62204246;  CURVE_OUT_V[183] = 2.54038882;
    CURVE_IN_V[184] = 1.63090608;  CURVE_OUT_V[184] = 2.50594668;
    CURVE_IN_V[185] = 1.6397697;  CURVE_OUT_V[185] = 2.4664801;
    CURVE_IN_V[186] = 1.64863332;  CURVE_OUT_V[186] = 2.42127575;
    CURVE_IN_V[187] = 1.65749694;  CURVE_OUT_V[187] = 2.37026544;
    CURVE_IN_V[188] = 1.66636056;  CURVE_OUT_V[188] = 2.31406;
    CURVE_IN_V[189] = 1.67522418;  CURVE_OUT_V[189] = 2.25349217;
    CURVE_IN_V[190] = 1.6840878;  CURVE_OUT_V[190] = 2.1892939;
    CURVE_IN_V[191] = 1.69295142;  CURVE_OUT_V[191] = 2.12206966;
    CURVE_IN_V[192] = 1.70181504;  CURVE_OUT_V[192] = 2.05235196;
    CURVE_IN_V[193] = 1.71067866;  CURVE_OUT_V[193] = 1.98064006;
    CURVE_IN_V[194] = 1.71954228;  CURVE_OUT_V[194] = 1.90741716;
    CURVE_IN_V[195] = 1.7284059;  CURVE_OUT_V[195] = 1.8331565;
    CURVE_IN_V[196] = 1.73726952;  CURVE_OUT_V[196] = 1.75832361;
    CURVE_IN_V[197] = 1.74613314;  CURVE_OUT_V[197] = 1.68337727;
    CURVE_IN_V[198] = 1.75499676;  CURVE_OUT_V[198] = 1.60877034;
    CURVE_IN_V[199] = 1.76386038;  CURVE_OUT_V[199] = 1.53495004;
    CURVE_IN_V[200] = 1.772724;  CURVE_OUT_V[200] = 1.46235727;
    CURVE_IN_V[201] = 1.78158762;  CURVE_OUT_V[201] = 1.39142394;
    CURVE_IN_V[202] = 1.79045124;  CURVE_OUT_V[202] = 1.32256797;
    CURVE_IN_V[203] = 1.79931486;  CURVE_OUT_V[203] = 1.25618527;
    CURVE_IN_V[204] = 1.80817848;  CURVE_OUT_V[204] = 1.19263881;
    CURVE_IN_V[205] = 1.8170421;  CURVE_OUT_V[205] = 1.13224558;
    CURVE_IN_V[206] = 1.82590572;  CURVE_OUT_V[206] = 1.07526293;
    CURVE_IN_V[207] = 1.83476934;  CURVE_OUT_V[207] = 1.02187664;
    CURVE_IN_V[208] = 1.84363296;  CURVE_OUT_V[208] = 0.972193501;
    CURVE_IN_V[209] = 1.85249658;  CURVE_OUT_V[209] = 0.926240743;
    CURVE_IN_V[210] = 1.8613602;  CURVE_OUT_V[210] = 0.883971629;
    CURVE_IN_V[211] = 1.87022382;  CURVE_OUT_V[211] = 0.845270661;
    CURVE_IN_V[212] = 1.87908744;  CURVE_OUT_V[212] = 0.809948726;
    CURVE_IN_V[213] = 1.88795106;  CURVE_OUT_V[213] = 0.777733913;
    CURVE_IN_V[214] = 1.89681468;  CURVE_OUT_V[214] = 0.748285154;
    CURVE_IN_V[215] = 1.9056783;  CURVE_OUT_V[215] = 0.721236895;
    CURVE_IN_V[216] = 1.91454192;  CURVE_OUT_V[216] = 0.696245872;
    CURVE_IN_V[217] = 1.92340554;  CURVE_OUT_V[217] = 0.673015744;
    CURVE_IN_V[218] = 1.93226916;  CURVE_OUT_V[218] = 0.651301063;
    CURVE_IN_V[219] = 1.94113278;  CURVE_OUT_V[219] = 0.630901413;
    CURVE_IN_V[220] = 1.9499964;  CURVE_OUT_V[220] = 0.611653155;
    CURVE_IN_V[221] = 1.95886002;  CURVE_OUT_V[221] = 0.593421805;
    CURVE_IN_V[222] = 1.96772364;  CURVE_OUT_V[222] = 0.576095838;
    CURVE_IN_V[223] = 1.97658726;  CURVE_OUT_V[223] = 0.559581864;
    CURVE_IN_V[224] = 1.98545088;  CURVE_OUT_V[224] = 0.543800933;
    CURVE_IN_V[225] = 1.9943145;  CURVE_OUT_V[225] = 0.528685704;
    CURVE_IN_V[226] = 2.00317812;  CURVE_OUT_V[226] = 0.514178253;
    CURVE_IN_V[227] = 2.01204174;  CURVE_OUT_V[227] = 0.500228382;
    CURVE_IN_V[228] = 2.02090536;  CURVE_OUT_V[228] = 0.486792282;
    CURVE_IN_V[229] = 2.02976898;  CURVE_OUT_V[229] = 0.473831475;
    CURVE_IN_V[230] = 2.0386326;  CURVE_OUT_V[230] = 0.461311969;
    CURVE_IN_V[231] = 2.04749622;  CURVE_OUT_V[231] = 0.449203572;
    CURVE_IN_V[232] = 2.05635984;  CURVE_OUT_V[232] = 0.437479342;
    CURVE_IN_V[233] = 2.06522346;  CURVE_OUT_V[233] = 0.426115122;
    CURVE_IN_V[234] = 2.07408708;  CURVE_OUT_V[234] = 0.415089164;
    CURVE_IN_V[235] = 2.0829507;  CURVE_OUT_V[235] = 0.404381819;
    CURVE_IN_V[236] = 2.09181432;  CURVE_OUT_V[236] = 0.393975263;
    CURVE_IN_V[237] = 2.10067794;  CURVE_OUT_V[237] = 0.383853282;
    CURVE_IN_V[238] = 2.10954156;  CURVE_OUT_V[238] = 0.374001076;
    CURVE_IN_V[239] = 2.11840518;  CURVE_OUT_V[239] = 0.364405101;
    CURVE_IN_V[240] = 2.1272688;  CURVE_OUT_V[240] = 0.355052928;
    CURVE_IN_V[241] = 2.13613242;  CURVE_OUT_V[241] = 0.345933124;
    CURVE_IN_V[242] = 2.14499604;  CURVE_OUT_V[242] = 0.337035147;
    CURVE_IN_V[243] = 2.15385966;  CURVE_OUT_V[243] = 0.328349256;
    CURVE_IN_V[244] = 2.16272328;  CURVE_OUT_V[244] = 0.319866432;
    CURVE_IN_V[245] = 2.1715869;  CURVE_OUT_V[245] = 0.311578307;
    CURVE_IN_V[246] = 2.18045052;  CURVE_OUT_V[246] = 0.303477108;
    CURVE_IN_V[247] = 2.18931414;  CURVE_OUT_V[247] = 0.295555597;
    CURVE_IN_V[248] = 2.19817776;  CURVE_OUT_V[248] = 0.287807026;
    CURVE_IN_V[249] = 2.20704138;  CURVE_OUT_V[249] = 0.280225095;
    CURVE_IN_V[250] = 2.215905;  CURVE_OUT_V[250] = 0.272803914;
    CURVE_IN_V[251] = 2.22476862;  CURVE_OUT_V[251] = 0.265537968;
    CURVE_IN_V[252] = 2.23363224;  CURVE_OUT_V[252] = 0.258422089;
    CURVE_IN_V[253] = 2.24249586;  CURVE_OUT_V[253] = 0.251451427;
    CURVE_IN_V[254] = 2.25135948;  CURVE_OUT_V[254] = 0.244621425;
    CURVE_IN_V[255] = 2.2602231;  CURVE_OUT_V[255] = 0.237927801;
    CURVE_IN_V[256] = 2.26908672;  CURVE_OUT_V[256] = 0.231366525;
    CURVE_IN_V[257] = 2.27795034;  CURVE_OUT_V[257] = 0.224933801;
    CURVE_IN_V[258] = 2.28681396;  CURVE_OUT_V[258] = 0.218626057;
    CURVE_IN_V[259] = 2.29567758;  CURVE_OUT_V[259] = 0.212439925;
    CURVE_IN_V[260] = 2.3045412;  CURVE_OUT_V[260] = 0.206372235;
    CURVE_IN_V[261] = 2.31340482;  CURVE_OUT_V[261] = 0.200420007;
    CURVE_IN_V[262] = 2.32226844;  CURVE_OUT_V[262] = 0.194580446;
    CURVE_IN_V[263] = 2.33113206;  CURVE_OUT_V[263] = 0.188850944;
    CURVE_IN_V[264] = 2.33999568;  CURVE_OUT_V[264] = 0.183229101;
    CURVE_IN_V[265] = 2.3488593;  CURVE_OUT_V[265] = 0.177712759;
    CURVE_IN_V[266] = 2.35772292;  CURVE_OUT_V[266] = 0.17230009;
    CURVE_IN_V[267] = 2.36658654;  CURVE_OUT_V[267] = 0.166989743;
    CURVE_IN_V[268] = 2.37545016;  CURVE_OUT_V[268] = 0.16178106;
    CURVE_IN_V[269] = 2.38431378;  CURVE_OUT_V[269] = 0.156673988;
    CURVE_IN_V[270] = 2.3931774;  CURVE_OUT_V[270] = 0.151667894;
    CURVE_IN_V[271] = 2.40204102;  CURVE_OUT_V[271] = 0.146760044;
    CURVE_IN_V[272] = 2.41090464;  CURVE_OUT_V[272] = 0.14194637;
    CURVE_IN_V[273] = 2.41976826;  CURVE_OUT_V[273] = 0.137223222;
    CURVE_IN_V[274] = 2.42863188;  CURVE_OUT_V[274] = 0.132587848;
    CURVE_IN_V[275] = 2.4374955;  CURVE_OUT_V[275] = 0.128038151;
    CURVE_IN_V[276] = 2.44635912;  CURVE_OUT_V[276] = 0.123572424;
    CURVE_IN_V[277] = 2.45522274;  CURVE_OUT_V[277] = 0.119189207;
    CURVE_IN_V[278] = 2.46408636;  CURVE_OUT_V[278] = 0.114887206;
    CURVE_IN_V[279] = 2.47294998;  CURVE_OUT_V[279] = 0.110665252;
    CURVE_IN_V[280] = 2.4818136;  CURVE_OUT_V[280] = 0.106522279;
    CURVE_IN_V[281] = 2.49067722;  CURVE_OUT_V[281] = 0.102457314;
    CURVE_IN_V[282] = 2.49954084;  CURVE_OUT_V[282] = 0.0984694704;
    CURVE_IN_V[283] = 2.50840446;  CURVE_OUT_V[283] = 0.0945579434;
    CURVE_IN_V[284] = 2.51726808;  CURVE_OUT_V[284] = 0.090722011;
    CURVE_IN_V[285] = 2.5261317;  CURVE_OUT_V[285] = 0.0869610342;
    CURVE_IN_V[286] = 2.53499532;  CURVE_OUT_V[286] = 0.0832744584;
    CURVE_IN_V[287] = 2.54385894;  CURVE_OUT_V[287] = 0.0796618163;
    CURVE_IN_V[288] = 2.55272256;  CURVE_OUT_V[288] = 0.0761227319;
    CURVE_IN_V[289] = 2.56158618;  CURVE_OUT_V[289] = 0.0726569242;
    CURVE_IN_V[290] = 2.5704498;  CURVE_OUT_V[290] = 0.0692642123;
    CURVE_IN_V[291] = 2.57931342;  CURVE_OUT_V[291] = 0.0659445212;
    CURVE_IN_V[292] = 2.58817704;  CURVE_OUT_V[292] = 0.0626978876;
    CURVE_IN_V[293] = 2.59704066;  CURVE_OUT_V[293] = 0.0595244662;
    CURVE_IN_V[294] = 2.60590428;  CURVE_OUT_V[294] = 0.0564245365;
    CURVE_IN_V[295] = 2.6147679;  CURVE_OUT_V[295] = 0.053398509;
    CURVE_IN_V[296] = 2.62363152;  CURVE_OUT_V[296] = 0.0504469319;
    CURVE_IN_V[297] = 2.63249514;  CURVE_OUT_V[297] = 0.0475704966;
    CURVE_IN_V[298] = 2.64135876;  CURVE_OUT_V[298] = 0.0447700424;
    CURVE_IN_V[299] = 2.65022238;  CURVE_OUT_V[299] = 0.04204656;
    CURVE_IN_V[300] = 2.659086;  CURVE_OUT_V[300] = 0.0394011924;
    CURVE_IN_V[301] = 2.66794962;  CURVE_OUT_V[301] = 0.0368352334;
    CURVE_IN_V[302] = 2.67681324;  CURVE_OUT_V[302] = 0.034350123;
    CURVE_IN_V[303] = 2.68567686;  CURVE_OUT_V[303] = 0.0319474374;
    CURVE_IN_V[304] = 2.69454048;  CURVE_OUT_V[304] = 0.0296288751;
    CURVE_IN_V[305] = 2.7034041;  CURVE_OUT_V[305] = 0.0273962357;
    CURVE_IN_V[306] = 2.71226772;  CURVE_OUT_V[306] = 0.0252513921;
    CURVE_IN_V[307] = 2.72113134;  CURVE_OUT_V[307] = 0.023196255;
    CURVE_IN_V[308] = 2.72999496;  CURVE_OUT_V[308] = 0.0212327287;
    CURVE_IN_V[309] = 2.73885858;  CURVE_OUT_V[309] = 0.0193626578;
    CURVE_IN_V[310] = 2.7477222;  CURVE_OUT_V[310] = 0.0175877659;
    CURVE_IN_V[311] = 2.75658582;  CURVE_OUT_V[311] = 0.0159095855;
    CURVE_IN_V[312] = 2.76544944;  CURVE_OUT_V[312] = 0.0143293821;
    CURVE_IN_V[313] = 2.77431306;  CURVE_OUT_V[313] = 0.0128480728;
    CURVE_IN_V[314] = 2.78317668;  CURVE_OUT_V[314] = 0.0114661445;
    CURVE_IN_V[315] = 2.7920403;  CURVE_OUT_V[315] = 0.0101835739;
    CURVE_IN_V[316] = 2.80090392;  CURVE_OUT_V[316] = 0.0089997547;
    CURVE_IN_V[317] = 2.80976754;  CURVE_OUT_V[317] = 0.0079134371;
    CURVE_IN_V[318] = 2.81863116;  CURVE_OUT_V[318] = 0.00692268446;
    CURVE_IN_V[319] = 2.82749478;  CURVE_OUT_V[319] = 0.00602485228;
    CURVE_IN_V[320] = 2.8363584;  CURVE_OUT_V[320] = 0.00521659334;
    CURVE_IN_V[321] = 2.84522202;  CURVE_OUT_V[321] = 0.00449389143;
    CURVE_IN_V[322] = 2.85408564;  CURVE_OUT_V[322] = 0.00385212413;
    CURVE_IN_V[323] = 2.86294926;  CURVE_OUT_V[323] = 0.00328615286;
    CURVE_IN_V[324] = 2.87181288;  CURVE_OUT_V[324] = 0.00279043598;
    CURVE_IN_V[325] = 2.8806765;  CURVE_OUT_V[325] = 0.00235915848;
    CURVE_IN_V[326] = 2.88954012;  CURVE_OUT_V[326] = 0.00198637038;
    CURVE_IN_V[327] = 2.89840374;  CURVE_OUT_V[327] = 0.00166612511;
    CURVE_IN_V[328] = 2.90726736;  CURVE_OUT_V[328] = 0.00139260901;
    CURVE_IN_V[329] = 2.91613098;  CURVE_OUT_V[329] = 0.00116025485;
    CURVE_IN_V[330] = 2.9249946;  CURVE_OUT_V[330] = 0.000963833443;
    CURVE_IN_V[331] = 2.93385822;  CURVE_OUT_V[331] = 0.000798520354;
    CURVE_IN_V[332] = 2.94272184;  CURVE_OUT_V[332] = 0.000659937131;
    CURVE_IN_V[333] = 2.95158546;  CURVE_OUT_V[333] = 0.000544168573;
    CURVE_IN_V[334] = 2.96044908;  CURVE_OUT_V[334] = 0.000447759534;
    CURVE_IN_V[335] = 2.9693127;  CURVE_OUT_V[335] = 0.000367695625;
    CURVE_IN_V[336] = 2.97817632;  CURVE_OUT_V[336] = 0.000301372595;
    CURVE_IN_V[337] = 2.98703994;  CURVE_OUT_V[337] = 0.000246558836;
    CURVE_IN_V[338] = 2.99590356;  CURVE_OUT_V[338] = 0.000201354832;
    CURVE_IN_V[339] = 3.00476718;  CURVE_OUT_V[339] = 0.000164152484;
    CURVE_IN_V[340] = 3.0136308;  CURVE_OUT_V[340] = 0.000133596321;
    CURVE_IN_V[341] = 3.02249442;  CURVE_OUT_V[341] = 0.000108547855;
    CURVE_IN_V[342] = 3.03135804;  CURVE_OUT_V[342] = 8.80536644e-05;
    CURVE_IN_V[343] = 3.04022166;  CURVE_OUT_V[343] = 7.13173538e-05;
    CURVE_IN_V[344] = 3.04908528;  CURVE_OUT_V[344] = 5.76752538e-05;
    CURVE_IN_V[345] = 3.0579489;  CURVE_OUT_V[345] = 4.65755429e-05;
    CURVE_IN_V[346] = 3.06681252;  CURVE_OUT_V[346] = 3.75604232e-05;
    CURVE_IN_V[347] = 3.07567614;  CURVE_OUT_V[347] = 3.02509588e-05;
    CURVE_IN_V[348] = 3.08453976;  CURVE_OUT_V[348] = 2.43342147e-05;
    CURVE_IN_V[349] = 3.09340338;  CURVE_OUT_V[349] = 1.95523678e-05;
    CURVE_IN_V[350] = 3.102267;  CURVE_OUT_V[350] = 1.56935034e-05;
    CURVE_IN_V[351] = 3.11113062;  CURVE_OUT_V[351] = 1.25838528e-05;
    CURVE_IN_V[352] = 3.11999424;  CURVE_OUT_V[352] = 1.00812594e-05;
    CURVE_IN_V[353] = 3.12885786;  CURVE_OUT_V[353] = 8.06969244e-06;
    CURVE_IN_V[354] = 3.13772148;  CURVE_OUT_V[354] = 6.45465453e-06;
    CURVE_IN_V[355] = 3.1465851;  CURVE_OUT_V[355] = 5.15934723e-06;
    CURVE_IN_V[356] = 3.15544872;  CURVE_OUT_V[356] = 4.12148111e-06;
    CURVE_IN_V[357] = 3.16431234;  CURVE_OUT_V[357] = 3.29062978e-06;
    CURVE_IN_V[358] = 3.17317596;  CURVE_OUT_V[358] = 2.62604252e-06;
    CURVE_IN_V[359] = 3.18203958;  CURVE_OUT_V[359] = 2.09484173e-06;
    CURVE_IN_V[360] = 3.1909032;  CURVE_OUT_V[360] = 1.67054201e-06;
    CURVE_IN_V[361] = 3.19976682;  CURVE_OUT_V[361] = 1.33183721e-06;
    CURVE_IN_V[362] = 3.20863044;  CURVE_OUT_V[362] = 1.0616096e-06;
    CURVE_IN_V[363] = 3.21749406;  CURVE_OUT_V[363] = 8.46122547e-07;
    CURVE_IN_V[364] = 3.22635768;  CURVE_OUT_V[364] = 6.74364535e-07;
    CURVE_IN_V[365] = 3.2352213;  CURVE_OUT_V[365] = 5.37517066e-07;
    CURVE_IN_V[366] = 3.24408492;  CURVE_OUT_V[366] = 4.28524139e-07;
    CURVE_IN_V[367] = 3.25294854;  CURVE_OUT_V[367] = 3.41744489e-07;
    CURVE_IN_V[368] = 3.26181216;  CURVE_OUT_V[368] = 2.72671177e-07;
    CURVE_IN_V[369] = 3.27067578;  CURVE_OUT_V[369] = 2.17705838e-07;
    CURVE_IN_V[370] = 3.2795394;  CURVE_OUT_V[370] = 1.73977198e-07;
    CURVE_IN_V[371] = 3.28840302;  CURVE_OUT_V[371] = 1.39195358e-07;
    CURVE_IN_V[372] = 3.29726664;  CURVE_OUT_V[372] = 1.11534943e-07;
    CURVE_IN_V[373] = 3.30613026;  CURVE_OUT_V[373] = 8.95414808e-08;
    CURVE_IN_V[374] = 3.31499388;  CURVE_OUT_V[374] = 7.20564825e-08;
    CURVE_IN_V[375] = 3.3238575;  CURVE_OUT_V[375] = 5.81575188e-08;
    CURVE_IN_V[376] = 3.33272112;  CURVE_OUT_V[376] = 4.71103453e-08;
    CURVE_IN_V[377] = 3.34158474;  CURVE_OUT_V[377] = 3.83306685e-08;
    CURVE_IN_V[378] = 3.35044836;  CURVE_OUT_V[378] = 3.13536361e-08;
    CURVE_IN_V[379] = 3.35931198;  CURVE_OUT_V[379] = 2.58094998e-08;
    CURVE_IN_V[380] = 3.3681756;  CURVE_OUT_V[380] = 2.14042159e-08;
    CURVE_IN_V[381] = 3.37703922;  CURVE_OUT_V[381] = 1.79039844e-08;
    CURVE_IN_V[382] = 3.38590284;  CURVE_OUT_V[382] = 1.51229355e-08;
    CURVE_IN_V[383] = 3.39476646;  CURVE_OUT_V[383] = 1.29133237e-08;
    CURVE_IN_V[384] = 3.40363008;  CURVE_OUT_V[384] = 1.11577223e-08;
    CURVE_IN_V[385] = 3.4124937;  CURVE_OUT_V[385] = 9.76281169e-09;
    CURVE_IN_V[386] = 3.42135732;  CURVE_OUT_V[386] = 8.65443735e-09;
    CURVE_IN_V[387] = 3.43022094;  CURVE_OUT_V[387] = 7.77367915e-09;
    CURVE_IN_V[388] = 3.43908456;  CURVE_OUT_V[388] = 7.07372498e-09;
    CURVE_IN_V[389] = 3.44794818;  CURVE_OUT_V[389] = 6.51738532e-09;
    CURVE_IN_V[390] = 3.4568118;  CURVE_OUT_V[390] = 6.07511653e-09;
    CURVE_IN_V[391] = 3.46567542;  CURVE_OUT_V[391] = 5.7234502e-09;
    CURVE_IN_V[392] = 3.47453904;  CURVE_OUT_V[392] = 5.44374567e-09;
    CURVE_IN_V[393] = 3.48340266;  CURVE_OUT_V[393] = 5.22119575e-09;
    CURVE_IN_V[394] = 3.49226628;  CURVE_OUT_V[394] = 5.04404067e-09;
    CURVE_IN_V[395] = 3.5011299;  CURVE_OUT_V[395] = 4.9029397e-09;
    CURVE_IN_V[396] = 3.50999352;  CURVE_OUT_V[396] = 4.79047434e-09;
    CURVE_IN_V[397] = 3.51885714;  CURVE_OUT_V[397] = 4.70075371e-09;
    CURVE_IN_V[398] = 3.52772076;  CURVE_OUT_V[398] = 4.62909812e-09;
    CURVE_IN_V[399] = 3.53658438;  CURVE_OUT_V[399] = 4.5717919e-09;
    CURVE_IN_V[400] = 3.545448;  CURVE_OUT_V[400] = 4.52588394e-09;
    curve_loaded = 1'b1;
  endfunction

endmodule

// NOTES
//
// NOTE 1. Load. The output drives C_LOAD_F farads to ground. Its default,
//         40.71 fF, is the load on net outm2 at instance ro_vco/xinv11 of the
//         parent netlist: device capacitance 40.71 fF (xinv2 gaincell.out-,
//         xinv3 gaincell.in+, xinv12 inv2.in). It was measured in ngspice
//         with those cards alone on the node, the node driven rail to rail
//         and back by a ramp of 272.5 ps 10%-90%, as (charge in on the rise -
//         charge in on the fall) / (2 x swing), which cancels static
//         conduction. xinv2 (gaincell.out-) also drives this net; the
//         measurement holds its gates at the rail that turns its channels
//         off, so its capacitance is included and its drive is not modelled.
//         Override per instance, e.g. #(.C_LOAD_F(8.142e-14)) for twice the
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
//         (478.2 ps, the longest edge in the table). The DC transfer is
//         therefore the measured one, while an input ramping toward the
//         threshold keeps postponing the update and the output does not move
//         ahead of its delay.
//
// NOTE 8. Load axis. Measured at 0 fF, 20.35 fF, 40.71 fF, 81.42 fF, 162.8
//         fF, that is 0, 0.5, 1, 2, 4 times the default: zero is the unloaded
//         deck, and 0.5x to 4x spans a factor of 8 around the default for an
//         instance whose fan-out differs from the one measured. Between
//         points delay and time constant are interpolated linearly in load:
//         predicting each interior point from its neighbours, the worst error
//         is 12.2 ps linear in load and 48.5 ps linear in log(load). Outside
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
