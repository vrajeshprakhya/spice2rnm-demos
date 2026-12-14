`timescale 1fs/1fs
// inv1: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 334.7 ps rising, 221.6 ps falling), 0.5x..2x.
// Load: no load beyond the block's own devices: the characterized deck connects nothing else to the output node (see NOTE 1).
// Supply, ground and body pins are declared but not read (see NOTE 2).

module inv1 (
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
  localparam real V_THRESHOLD = 1.750095407;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999946;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 4.54352359e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999732;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.833445832;  // V, 10%-90% of the characterized input range, 0.0..3.54180729 V

  // Edge timing by input slew (see NOTE 4)
  localparam int  N_SLEW    = 5;                // table entries
  localparam int  N_LEVELS  = 8;                // output steps per edge (see NOTE 5)
  localparam real T_JOIN_S  = 8.367766871e-10;  // s, longest input-event gap read as one ramp (see NOTE 6)
  localparam real T_QUIET_S = 2.376237846e-10;  // s, settle delay for a change that does not cross (see NOTE 7)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Per-slew tables, set by their initializers and never written (see NOTE 8)
  real SLEW_S      [0:N_SLEW-1] = '{1.107783732e-10, 1.736865253e-10, 2.723185783e-10, 4.269612046e-10, 6.694213496e-10};  // s, input 10%-90% time
  real T_PD_RISE_S [0:N_SLEW-1] = '{3.387440828e-11, 3.926255045e-11, 4.537264355e-11, 5.21870183e-11, 5.961727358e-11};  // s, delay to a rising output
  real T_PD_FALL_S [0:N_SLEW-1] = '{4.11873668e-11, 4.564095637e-11, 5.135386422e-11, 5.80874761e-11, 6.564690041e-11};  // s, delay to a falling output
  real TAU_RISE_S  [0:N_SLEW-1] = '{2.451229254e-11, 3.282299633e-11, 4.467194746e-11, 6.154023361e-11, 8.570466389e-11};  // s, rising output time constant
  real TAU_FALL_S  [0:N_SLEW-1] = '{2.9120694e-11, 3.545851475e-11, 4.588924383e-11, 6.150103466e-11, 8.419693181e-11};  // s, falling output time constant

  // State
  real         in_prev;        // V, input at the previous input event
  real         t_prev_s;       // s, time of the previous input event
  bit          in_above;       // input side of V_THRESHOLD
  bit          edge_active;    // an edge process is running
  bit          slew_reported;  // clamp warning already given
  int unsigned plan_id;        // a running process stops when this moves on (see NOTE 9)
  real CURVE_IN_V  [0:400];    // V, DC sweep input points, uniform (see NOTE 10)
  real CURVE_OUT_V [0:400];    // V, output at each point
  bit  curve_loaded = 1'b0;    // set once load_curve() has filled the table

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
      t_pd_s = T_PD_RISE_S[i] + f * (T_PD_RISE_S[i+1] - T_PD_RISE_S[i]);
      tau_s  = TAU_RISE_S[i]  + f * (TAU_RISE_S[i+1]  - TAU_RISE_S[i]);
    end else begin
      t_pd_s = T_PD_FALL_S[i] + f * (T_PD_FALL_S[i+1] - T_PD_FALL_S[i]);
      tau_s  = TAU_FALL_S[i]  + f * (TAU_FALL_S[i+1]  - TAU_FALL_S[i]);
    end
    if (t_pd_s < 0.0) t_pd_s = 0.0;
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
      // Steps never move the output away from v_to (see NOTE 11).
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
    in_above = (in_v > V_THRESHOLD);
    out_v__d = static_curve(in_v);
  endfunction

  always @(in_v) begin : on_input
    real t_now_s, slope, t_cross_s, slew_s, t_pd_s, tau_s;
    bit  above, rising;
    t_now_s = $realtime / FS_PER_S;
    above = (in_v > V_THRESHOLD);
    if (t_now_s == 0.0) begin
      // Time zero is the operating point (see NOTE 12).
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
      // The exponential may start before the crossing (see NOTE 13).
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
  localparam real DOMAIN_HI  = 3.54180729;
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

  // DC transfer curve table: one (input, output) point per row, volts (see NOTE 10).
  function automatic void load_curve();
    CURVE_IN_V[  0] = 0.0;  CURVE_OUT_V[  0] = 3.29999946;
    CURVE_IN_V[  1] = 0.008854518225;  CURVE_OUT_V[  1] = 3.29999933;
    CURVE_IN_V[  2] = 0.01770903645;  CURVE_OUT_V[  2] = 3.299999161;
    CURVE_IN_V[  3] = 0.02656355467;  CURVE_OUT_V[  3] = 3.299998952;
    CURVE_IN_V[  4] = 0.0354180729;  CURVE_OUT_V[  4] = 3.299998703;
    CURVE_IN_V[  5] = 0.04427259112;  CURVE_OUT_V[  5] = 3.299998384;
    CURVE_IN_V[  6] = 0.05312710935;  CURVE_OUT_V[  6] = 3.299997986;
    CURVE_IN_V[  7] = 0.06198162758;  CURVE_OUT_V[  7] = 3.299997489;
    CURVE_IN_V[  8] = 0.0708361458;  CURVE_OUT_V[  8] = 3.299996872;
    CURVE_IN_V[  9] = 0.07969066402;  CURVE_OUT_V[  9] = 3.299996117;
    CURVE_IN_V[ 10] = 0.08854518225;  CURVE_OUT_V[ 10] = 3.299995174;
    CURVE_IN_V[ 11] = 0.09739970048;  CURVE_OUT_V[ 11] = 3.299994002;
    CURVE_IN_V[ 12] = 0.1062542187;  CURVE_OUT_V[ 12] = 3.299992564;
    CURVE_IN_V[ 13] = 0.1151087369;  CURVE_OUT_V[ 13] = 3.299990769;
    CURVE_IN_V[ 14] = 0.1239632552;  CURVE_OUT_V[ 14] = 3.299988568;
    CURVE_IN_V[ 15] = 0.1328177734;  CURVE_OUT_V[ 15] = 3.299985834;
    CURVE_IN_V[ 16] = 0.1416722916;  CURVE_OUT_V[ 16] = 3.299982476;
    CURVE_IN_V[ 17] = 0.1505268098;  CURVE_OUT_V[ 17] = 3.299978338;
    CURVE_IN_V[ 18] = 0.159381328;  CURVE_OUT_V[ 18] = 3.299973251;
    CURVE_IN_V[ 19] = 0.1682358463;  CURVE_OUT_V[ 19] = 3.29996701;
    CURVE_IN_V[ 20] = 0.1770903645;  CURVE_OUT_V[ 20] = 3.299959357;
    CURVE_IN_V[ 21] = 0.1859448827;  CURVE_OUT_V[ 21] = 3.299949997;
    CURVE_IN_V[ 22] = 0.194799401;  CURVE_OUT_V[ 22] = 3.299938557;
    CURVE_IN_V[ 23] = 0.2036539192;  CURVE_OUT_V[ 23] = 3.299924612;
    CURVE_IN_V[ 24] = 0.2125084374;  CURVE_OUT_V[ 24] = 3.299907641;
    CURVE_IN_V[ 25] = 0.2213629556;  CURVE_OUT_V[ 25] = 3.299887026;
    CURVE_IN_V[ 26] = 0.2302174738;  CURVE_OUT_V[ 26] = 3.299862027;
    CURVE_IN_V[ 27] = 0.2390719921;  CURVE_OUT_V[ 27] = 3.29983178;
    CURVE_IN_V[ 28] = 0.2479265103;  CURVE_OUT_V[ 28] = 3.299795272;
    CURVE_IN_V[ 29] = 0.2567810285;  CURVE_OUT_V[ 29] = 3.299751276;
    CURVE_IN_V[ 30] = 0.2656355468;  CURVE_OUT_V[ 30] = 3.299698395;
    CURVE_IN_V[ 31] = 0.274490065;  CURVE_OUT_V[ 31] = 3.299634979;
    CURVE_IN_V[ 32] = 0.2833445832;  CURVE_OUT_V[ 32] = 3.299559113;
    CURVE_IN_V[ 33] = 0.2921991014;  CURVE_OUT_V[ 33] = 3.299468613;
    CURVE_IN_V[ 34] = 0.3010536196;  CURVE_OUT_V[ 34] = 3.299360966;
    CURVE_IN_V[ 35] = 0.3099081379;  CURVE_OUT_V[ 35] = 3.299233346;
    CURVE_IN_V[ 36] = 0.3187626561;  CURVE_OUT_V[ 36] = 3.299082579;
    CURVE_IN_V[ 37] = 0.3276171743;  CURVE_OUT_V[ 37] = 3.298905168;
    CURVE_IN_V[ 38] = 0.3364716925;  CURVE_OUT_V[ 38] = 3.298697327;
    CURVE_IN_V[ 39] = 0.3453262108;  CURVE_OUT_V[ 39] = 3.298454974;
    CURVE_IN_V[ 40] = 0.354180729;  CURVE_OUT_V[ 40] = 3.298173857;
    CURVE_IN_V[ 41] = 0.3630352472;  CURVE_OUT_V[ 41] = 3.297849573;
    CURVE_IN_V[ 42] = 0.3718897655;  CURVE_OUT_V[ 42] = 3.297477723;
    CURVE_IN_V[ 43] = 0.3807442837;  CURVE_OUT_V[ 43] = 3.297053964;
    CURVE_IN_V[ 44] = 0.3895988019;  CURVE_OUT_V[ 44] = 3.296574172;
    CURVE_IN_V[ 45] = 0.3984533201;  CURVE_OUT_V[ 45] = 3.296034542;
    CURVE_IN_V[ 46] = 0.4073078384;  CURVE_OUT_V[ 46] = 3.295431708;
    CURVE_IN_V[ 47] = 0.4161623566;  CURVE_OUT_V[ 47] = 3.294762816;
    CURVE_IN_V[ 48] = 0.4250168748;  CURVE_OUT_V[ 48] = 3.294025619;
    CURVE_IN_V[ 49] = 0.433871393;  CURVE_OUT_V[ 49] = 3.293218507;
    CURVE_IN_V[ 50] = 0.4427259112;  CURVE_OUT_V[ 50] = 3.292340527;
    CURVE_IN_V[ 51] = 0.4515804295;  CURVE_OUT_V[ 51] = 3.291391391;
    CURVE_IN_V[ 52] = 0.4604349477;  CURVE_OUT_V[ 52] = 3.290371438;
    CURVE_IN_V[ 53] = 0.4692894659;  CURVE_OUT_V[ 53] = 3.289281536;
    CURVE_IN_V[ 54] = 0.4781439841;  CURVE_OUT_V[ 54] = 3.288123093;
    CURVE_IN_V[ 55] = 0.4869985024;  CURVE_OUT_V[ 55] = 3.286897883;
    CURVE_IN_V[ 56] = 0.4958530206;  CURVE_OUT_V[ 56] = 3.285608047;
    CURVE_IN_V[ 57] = 0.5047075388;  CURVE_OUT_V[ 57] = 3.284255934;
    CURVE_IN_V[ 58] = 0.5135620571;  CURVE_OUT_V[ 58] = 3.282844078;
    CURVE_IN_V[ 59] = 0.5224165753;  CURVE_OUT_V[ 59] = 3.281375066;
    CURVE_IN_V[ 60] = 0.5312710935;  CURVE_OUT_V[ 60] = 3.27985153;
    CURVE_IN_V[ 61] = 0.5401256117;  CURVE_OUT_V[ 61] = 3.278276043;
    CURVE_IN_V[ 62] = 0.54898013;  CURVE_OUT_V[ 62] = 3.276651097;
    CURVE_IN_V[ 63] = 0.5578346482;  CURVE_OUT_V[ 63] = 3.274979073;
    CURVE_IN_V[ 64] = 0.5666891664;  CURVE_OUT_V[ 64] = 3.273262198;
    CURVE_IN_V[ 65] = 0.5755436846;  CURVE_OUT_V[ 65] = 3.271502534;
    CURVE_IN_V[ 66] = 0.5843982028;  CURVE_OUT_V[ 66] = 3.269701965;
    CURVE_IN_V[ 67] = 0.5932527211;  CURVE_OUT_V[ 67] = 3.267862189;
    CURVE_IN_V[ 68] = 0.6021072393;  CURVE_OUT_V[ 68] = 3.26598474;
    CURVE_IN_V[ 69] = 0.6109617575;  CURVE_OUT_V[ 69] = 3.264070969;
    CURVE_IN_V[ 70] = 0.6198162757;  CURVE_OUT_V[ 70] = 3.262122049;
    CURVE_IN_V[ 71] = 0.628670794;  CURVE_OUT_V[ 71] = 3.260139005;
    CURVE_IN_V[ 72] = 0.6375253122;  CURVE_OUT_V[ 72] = 3.258122709;
    CURVE_IN_V[ 73] = 0.6463798304;  CURVE_OUT_V[ 73] = 3.256073881;
    CURVE_IN_V[ 74] = 0.6552343486;  CURVE_OUT_V[ 74] = 3.253993135;
    CURVE_IN_V[ 75] = 0.6640888669;  CURVE_OUT_V[ 75] = 3.251880944;
    CURVE_IN_V[ 76] = 0.6729433851;  CURVE_OUT_V[ 76] = 3.249737699;
    CURVE_IN_V[ 77] = 0.6817979033;  CURVE_OUT_V[ 77] = 3.247563664;
    CURVE_IN_V[ 78] = 0.6906524215;  CURVE_OUT_V[ 78] = 3.245359052;
    CURVE_IN_V[ 79] = 0.6995069398;  CURVE_OUT_V[ 79] = 3.243123959;
    CURVE_IN_V[ 80] = 0.708361458;  CURVE_OUT_V[ 80] = 3.240858448;
    CURVE_IN_V[ 81] = 0.7172159762;  CURVE_OUT_V[ 81] = 3.23856249;
    CURVE_IN_V[ 82] = 0.7260704945;  CURVE_OUT_V[ 82] = 3.236236027;
    CURVE_IN_V[ 83] = 0.7349250127;  CURVE_OUT_V[ 83] = 3.23387892;
    CURVE_IN_V[ 84] = 0.7437795309;  CURVE_OUT_V[ 84] = 3.231491003;
    CURVE_IN_V[ 85] = 0.7526340491;  CURVE_OUT_V[ 85] = 3.229072069;
    CURVE_IN_V[ 86] = 0.7614885674;  CURVE_OUT_V[ 86] = 3.226621874;
    CURVE_IN_V[ 87] = 0.7703430856;  CURVE_OUT_V[ 87] = 3.224140139;
    CURVE_IN_V[ 88] = 0.7791976038;  CURVE_OUT_V[ 88] = 3.221626546;
    CURVE_IN_V[ 89] = 0.788052122;  CURVE_OUT_V[ 89] = 3.219080751;
    CURVE_IN_V[ 90] = 0.7969066403;  CURVE_OUT_V[ 90] = 3.216502391;
    CURVE_IN_V[ 91] = 0.8057611585;  CURVE_OUT_V[ 91] = 3.213891077;
    CURVE_IN_V[ 92] = 0.8146156767;  CURVE_OUT_V[ 92] = 3.211246388;
    CURVE_IN_V[ 93] = 0.8234701949;  CURVE_OUT_V[ 93] = 3.208567889;
    CURVE_IN_V[ 94] = 0.8323247132;  CURVE_OUT_V[ 94] = 3.205855121;
    CURVE_IN_V[ 95] = 0.8411792314;  CURVE_OUT_V[ 95] = 3.203107586;
    CURVE_IN_V[ 96] = 0.8500337496;  CURVE_OUT_V[ 96] = 3.200324788;
    CURVE_IN_V[ 97] = 0.8588882678;  CURVE_OUT_V[ 97] = 3.197506205;
    CURVE_IN_V[ 98] = 0.867742786;  CURVE_OUT_V[ 98] = 3.194651275;
    CURVE_IN_V[ 99] = 0.8765973043;  CURVE_OUT_V[ 99] = 3.191759437;
    CURVE_IN_V[100] = 0.8854518225;  CURVE_OUT_V[100] = 3.188830097;
    CURVE_IN_V[101] = 0.8943063407;  CURVE_OUT_V[101] = 3.185862629;
    CURVE_IN_V[102] = 0.9031608589;  CURVE_OUT_V[102] = 3.182856403;
    CURVE_IN_V[103] = 0.9120153772;  CURVE_OUT_V[103] = 3.179810751;
    CURVE_IN_V[104] = 0.9208698954;  CURVE_OUT_V[104] = 3.176724972;
    CURVE_IN_V[105] = 0.9297244136;  CURVE_OUT_V[105] = 3.173598362;
    CURVE_IN_V[106] = 0.9385789318;  CURVE_OUT_V[106] = 3.170430173;
    CURVE_IN_V[107] = 0.9474334501;  CURVE_OUT_V[107] = 3.167219632;
    CURVE_IN_V[108] = 0.9562879683;  CURVE_OUT_V[108] = 3.163965929;
    CURVE_IN_V[109] = 0.9651424865;  CURVE_OUT_V[109] = 3.160668232;
    CURVE_IN_V[110] = 0.9739970047;  CURVE_OUT_V[110] = 3.15732568;
    CURVE_IN_V[111] = 0.982851523;  CURVE_OUT_V[111] = 3.153937363;
    CURVE_IN_V[112] = 0.9917060412;  CURVE_OUT_V[112] = 3.15050235;
    CURVE_IN_V[113] = 1.000560559;  CURVE_OUT_V[113] = 3.147019658;
    CURVE_IN_V[114] = 1.009415078;  CURVE_OUT_V[114] = 3.143488278;
    CURVE_IN_V[115] = 1.018269596;  CURVE_OUT_V[115] = 3.139907148;
    CURVE_IN_V[116] = 1.027124114;  CURVE_OUT_V[116] = 3.136275171;
    CURVE_IN_V[117] = 1.035978632;  CURVE_OUT_V[117] = 3.132591203;
    CURVE_IN_V[118] = 1.044833151;  CURVE_OUT_V[118] = 3.128854041;
    CURVE_IN_V[119] = 1.053687669;  CURVE_OUT_V[119] = 3.125062444;
    CURVE_IN_V[120] = 1.062542187;  CURVE_OUT_V[120] = 3.121215117;
    CURVE_IN_V[121] = 1.071396705;  CURVE_OUT_V[121] = 3.117310696;
    CURVE_IN_V[122] = 1.080251223;  CURVE_OUT_V[122] = 3.113347763;
    CURVE_IN_V[123] = 1.089105742;  CURVE_OUT_V[123] = 3.109324855;
    CURVE_IN_V[124] = 1.09796026;  CURVE_OUT_V[124] = 3.105240416;
    CURVE_IN_V[125] = 1.106814778;  CURVE_OUT_V[125] = 3.101092831;
    CURVE_IN_V[126] = 1.115669296;  CURVE_OUT_V[126] = 3.096880418;
    CURVE_IN_V[127] = 1.124523815;  CURVE_OUT_V[127] = 3.092601408;
    CURVE_IN_V[128] = 1.133378333;  CURVE_OUT_V[128] = 3.088253944;
    CURVE_IN_V[129] = 1.142232851;  CURVE_OUT_V[129] = 3.083836092;
    CURVE_IN_V[130] = 1.151087369;  CURVE_OUT_V[130] = 3.079345816;
    CURVE_IN_V[131] = 1.159941887;  CURVE_OUT_V[131] = 3.074780988;
    CURVE_IN_V[132] = 1.168796406;  CURVE_OUT_V[132] = 3.070139374;
    CURVE_IN_V[133] = 1.177650924;  CURVE_OUT_V[133] = 3.065418614;
    CURVE_IN_V[134] = 1.186505442;  CURVE_OUT_V[134] = 3.060616233;
    CURVE_IN_V[135] = 1.19535996;  CURVE_OUT_V[135] = 3.055729642;
    CURVE_IN_V[136] = 1.204214479;  CURVE_OUT_V[136] = 3.050756103;
    CURVE_IN_V[137] = 1.213068997;  CURVE_OUT_V[137] = 3.045692723;
    CURVE_IN_V[138] = 1.221923515;  CURVE_OUT_V[138] = 3.040536469;
    CURVE_IN_V[139] = 1.230778033;  CURVE_OUT_V[139] = 3.035284133;
    CURVE_IN_V[140] = 1.239632551;  CURVE_OUT_V[140] = 3.029932318;
    CURVE_IN_V[141] = 1.24848707;  CURVE_OUT_V[141] = 3.024477442;
    CURVE_IN_V[142] = 1.257341588;  CURVE_OUT_V[142] = 3.018915703;
    CURVE_IN_V[143] = 1.266196106;  CURVE_OUT_V[143] = 3.01324308;
    CURVE_IN_V[144] = 1.275050624;  CURVE_OUT_V[144] = 3.007455305;
    CURVE_IN_V[145] = 1.283905143;  CURVE_OUT_V[145] = 3.00154784;
    CURVE_IN_V[146] = 1.292759661;  CURVE_OUT_V[146] = 2.995515865;
    CURVE_IN_V[147] = 1.301614179;  CURVE_OUT_V[147] = 2.989354243;
    CURVE_IN_V[148] = 1.310468697;  CURVE_OUT_V[148] = 2.983057492;
    CURVE_IN_V[149] = 1.319323216;  CURVE_OUT_V[149] = 2.976619767;
    CURVE_IN_V[150] = 1.328177734;  CURVE_OUT_V[150] = 2.970034801;
    CURVE_IN_V[151] = 1.337032252;  CURVE_OUT_V[151] = 2.963295896;
    CURVE_IN_V[152] = 1.34588677;  CURVE_OUT_V[152] = 2.956395846;
    CURVE_IN_V[153] = 1.354741288;  CURVE_OUT_V[153] = 2.94932691;
    CURVE_IN_V[154] = 1.363595807;  CURVE_OUT_V[154] = 2.942080754;
    CURVE_IN_V[155] = 1.372450325;  CURVE_OUT_V[155] = 2.934648374;
    CURVE_IN_V[156] = 1.381304843;  CURVE_OUT_V[156] = 2.927020025;
    CURVE_IN_V[157] = 1.390159361;  CURVE_OUT_V[157] = 2.919185152;
    CURVE_IN_V[158] = 1.39901388;  CURVE_OUT_V[158] = 2.911132266;
    CURVE_IN_V[159] = 1.407868398;  CURVE_OUT_V[159] = 2.902848855;
    CURVE_IN_V[160] = 1.416722916;  CURVE_OUT_V[160] = 2.894321228;
    CURVE_IN_V[161] = 1.425577434;  CURVE_OUT_V[161] = 2.885534392;
    CURVE_IN_V[162] = 1.434431952;  CURVE_OUT_V[162] = 2.876471847;
    CURVE_IN_V[163] = 1.443286471;  CURVE_OUT_V[163] = 2.867115373;
    CURVE_IN_V[164] = 1.452140989;  CURVE_OUT_V[164] = 2.857444793;
    CURVE_IN_V[165] = 1.460995507;  CURVE_OUT_V[165] = 2.847437664;
    CURVE_IN_V[166] = 1.469850025;  CURVE_OUT_V[166] = 2.837068892;
    CURVE_IN_V[167] = 1.478704544;  CURVE_OUT_V[167] = 2.826310307;
    CURVE_IN_V[168] = 1.487559062;  CURVE_OUT_V[168] = 2.815130121;
    CURVE_IN_V[169] = 1.49641358;  CURVE_OUT_V[169] = 2.803492233;
    CURVE_IN_V[170] = 1.505268098;  CURVE_OUT_V[170] = 2.791355403;
    CURVE_IN_V[171] = 1.514122616;  CURVE_OUT_V[171] = 2.778672196;
    CURVE_IN_V[172] = 1.522977135;  CURVE_OUT_V[172] = 2.765387605;
    CURVE_IN_V[173] = 1.531831653;  CURVE_OUT_V[173] = 2.751437301;
    CURVE_IN_V[174] = 1.540686171;  CURVE_OUT_V[174] = 2.736745354;
    CURVE_IN_V[175] = 1.549540689;  CURVE_OUT_V[175] = 2.721221153;
    CURVE_IN_V[176] = 1.558395208;  CURVE_OUT_V[176] = 2.704755255;
    CURVE_IN_V[177] = 1.567249726;  CURVE_OUT_V[177] = 2.687213703;
    CURVE_IN_V[178] = 1.576104244;  CURVE_OUT_V[178] = 2.66843008;
    CURVE_IN_V[179] = 1.584958762;  CURVE_OUT_V[179] = 2.648194192;
    CURVE_IN_V[180] = 1.593813281;  CURVE_OUT_V[180] = 2.626235928;
    CURVE_IN_V[181] = 1.602667799;  CURVE_OUT_V[181] = 2.6022023;
    CURVE_IN_V[182] = 1.611522317;  CURVE_OUT_V[182] = 2.575626222;
    CURVE_IN_V[183] = 1.620376835;  CURVE_OUT_V[183] = 2.545890509;
    CURVE_IN_V[184] = 1.629231353;  CURVE_OUT_V[184] = 2.512209513;
    CURVE_IN_V[185] = 1.638085872;  CURVE_OUT_V[185] = 2.473698014;
    CURVE_IN_V[186] = 1.64694039;  CURVE_OUT_V[186] = 2.429630295;
    CURVE_IN_V[187] = 1.655794908;  CURVE_OUT_V[187] = 2.379817134;
    CURVE_IN_V[188] = 1.664649426;  CURVE_OUT_V[188] = 2.324709854;
    CURVE_IN_V[189] = 1.673503945;  CURVE_OUT_V[189] = 2.265081178;
    CURVE_IN_V[190] = 1.682358463;  CURVE_OUT_V[190] = 2.201681664;
    CURVE_IN_V[191] = 1.691212981;  CURVE_OUT_V[191] = 2.135141861;
    CURVE_IN_V[192] = 1.700067499;  CURVE_OUT_V[192] = 2.066008305;
    CURVE_IN_V[193] = 1.708922017;  CURVE_OUT_V[193] = 1.994785863;
    CURVE_IN_V[194] = 1.717776536;  CURVE_OUT_V[194] = 1.921959585;
    CURVE_IN_V[195] = 1.726631054;  CURVE_OUT_V[195] = 1.848003306;
    CURVE_IN_V[196] = 1.735485572;  CURVE_OUT_V[196] = 1.773382679;
    CURVE_IN_V[197] = 1.74434009;  CURVE_OUT_V[197] = 1.698556454;
    CURVE_IN_V[198] = 1.753194609;  CURVE_OUT_V[198] = 1.623977289;
    CURVE_IN_V[199] = 1.762049127;  CURVE_OUT_V[199] = 1.550092124;
    CURVE_IN_V[200] = 1.770903645;  CURVE_OUT_V[200] = 1.477341645;
    CURVE_IN_V[201] = 1.779758163;  CURVE_OUT_V[201] = 1.406158032;
    CURVE_IN_V[202] = 1.788612681;  CURVE_OUT_V[202] = 1.336960409;
    CURVE_IN_V[203] = 1.7974672;  CURVE_OUT_V[203] = 1.270147491;
    CURVE_IN_V[204] = 1.806321718;  CURVE_OUT_V[204] = 1.206087376;
    CURVE_IN_V[205] = 1.815176236;  CURVE_OUT_V[205] = 1.145105062;
    CURVE_IN_V[206] = 1.824030754;  CURVE_OUT_V[206] = 1.087469083;
    CURVE_IN_V[207] = 1.832885273;  CURVE_OUT_V[207] = 1.033379416;
    CURVE_IN_V[208] = 1.841739791;  CURVE_OUT_V[208] = 0.9829592733;
    CURVE_IN_V[209] = 1.850594309;  CURVE_OUT_V[209] = 0.9362530287;
    CURVE_IN_V[210] = 1.859448827;  CURVE_OUT_V[210] = 0.8932301367;
    CURVE_IN_V[211] = 1.868303345;  CURVE_OUT_V[211] = 0.8537898979;
    CURVE_IN_V[212] = 1.877157864;  CURVE_OUT_V[212] = 0.8177591275;
    CURVE_IN_V[213] = 1.886012382;  CURVE_OUT_V[213] = 0.7848854783;
    CURVE_IN_V[214] = 1.8948669;  CURVE_OUT_V[214] = 0.7548462297;
    CURVE_IN_V[215] = 1.903721418;  CURVE_OUT_V[215] = 0.7272842138;
    CURVE_IN_V[216] = 1.912575937;  CURVE_OUT_V[216] = 0.701853003;
    CURVE_IN_V[217] = 1.921430455;  CURVE_OUT_V[217] = 0.678246707;
    CURVE_IN_V[218] = 1.930284973;  CURVE_OUT_V[218] = 0.6562090059;
    CURVE_IN_V[219] = 1.939139491;  CURVE_OUT_V[219] = 0.6355297274;
    CURVE_IN_V[220] = 1.947994009;  CURVE_OUT_V[220] = 0.6160372239;
    CURVE_IN_V[221] = 1.956848528;  CURVE_OUT_V[221] = 0.5975906561;
    CURVE_IN_V[222] = 1.965703046;  CURVE_OUT_V[222] = 0.5800734933;
    CURVE_IN_V[223] = 1.974557564;  CURVE_OUT_V[223] = 0.5633883957;
    CURVE_IN_V[224] = 1.983412082;  CURVE_OUT_V[224] = 0.5474532727;
    CURVE_IN_V[225] = 1.992266601;  CURVE_OUT_V[225] = 0.5321982601;
    CURVE_IN_V[226] = 2.001121119;  CURVE_OUT_V[226] = 0.5175633935;
    CURVE_IN_V[227] = 2.009975637;  CURVE_OUT_V[227] = 0.5034968018;
    CURVE_IN_V[228] = 2.018830155;  CURVE_OUT_V[228] = 0.4899532945;
    CURVE_IN_V[229] = 2.027684674;  CURVE_OUT_V[229] = 0.4768932427;
    CURVE_IN_V[230] = 2.036539192;  CURVE_OUT_V[230] = 0.4642816876;
    CURVE_IN_V[231] = 2.04539371;  CURVE_OUT_V[231] = 0.4520876206;
    CURVE_IN_V[232] = 2.054248228;  CURVE_OUT_V[232] = 0.4402833994;
    CURVE_IN_V[233] = 2.063102746;  CURVE_OUT_V[233] = 0.4288442694;
    CURVE_IN_V[234] = 2.071957265;  CURVE_OUT_V[234] = 0.4177479683;
    CURVE_IN_V[235] = 2.080811783;  CURVE_OUT_V[235] = 0.4069743947;
    CURVE_IN_V[236] = 2.089666301;  CURVE_OUT_V[236] = 0.3965053362;
    CURVE_IN_V[237] = 2.098520819;  CURVE_OUT_V[237] = 0.3863242341;
    CURVE_IN_V[238] = 2.107375338;  CURVE_OUT_V[238] = 0.3764159865;
    CURVE_IN_V[239] = 2.116229856;  CURVE_OUT_V[239] = 0.3667667822;
    CURVE_IN_V[240] = 2.125084374;  CURVE_OUT_V[240] = 0.357363954;
    CURVE_IN_V[241] = 2.133938892;  CURVE_OUT_V[241] = 0.3481958564;
    CURVE_IN_V[242] = 2.14279341;  CURVE_OUT_V[242] = 0.339251758;
    CURVE_IN_V[243] = 2.151647929;  CURVE_OUT_V[243] = 0.3305217476;
    CURVE_IN_V[244] = 2.160502447;  CURVE_OUT_V[244] = 0.3219966522;
    CURVE_IN_V[245] = 2.169356965;  CURVE_OUT_V[245] = 0.3136679664;
    CURVE_IN_V[246] = 2.178211483;  CURVE_OUT_V[246] = 0.30552779;
    CURVE_IN_V[247] = 2.187066002;  CURVE_OUT_V[247] = 0.297568771;
    CURVE_IN_V[248] = 2.19592052;  CURVE_OUT_V[248] = 0.2897840573;
    CURVE_IN_V[249] = 2.204775038;  CURVE_OUT_V[249] = 0.2821672549;
    CURVE_IN_V[250] = 2.213629556;  CURVE_OUT_V[250] = 0.2747123862;
    CURVE_IN_V[251] = 2.222484074;  CURVE_OUT_V[251] = 0.2674138564;
    CURVE_IN_V[252] = 2.231338593;  CURVE_OUT_V[252] = 0.2602664232;
    CURVE_IN_V[253] = 2.240193111;  CURVE_OUT_V[253] = 0.2532651691;
    CURVE_IN_V[254] = 2.249047629;  CURVE_OUT_V[254] = 0.2464054748;
    CURVE_IN_V[255] = 2.257902147;  CURVE_OUT_V[255] = 0.239683;
    CURVE_IN_V[256] = 2.266756666;  CURVE_OUT_V[256] = 0.2330936606;
    CURVE_IN_V[257] = 2.275611184;  CURVE_OUT_V[257] = 0.2266336113;
    CURVE_IN_V[258] = 2.284465702;  CURVE_OUT_V[258] = 0.2202992309;
    CURVE_IN_V[259] = 2.29332022;  CURVE_OUT_V[259] = 0.2140871086;
    CURVE_IN_V[260] = 2.302174739;  CURVE_OUT_V[260] = 0.2079940311;
    CURVE_IN_V[261] = 2.311029257;  CURVE_OUT_V[261] = 0.2020169771;
    CURVE_IN_V[262] = 2.319883775;  CURVE_OUT_V[262] = 0.1961531103;
    CURVE_IN_V[263] = 2.328738293;  CURVE_OUT_V[263] = 0.1903997816;
    CURVE_IN_V[264] = 2.337592811;  CURVE_OUT_V[264] = 0.1847545437;
    CURVE_IN_V[265] = 2.34644733;  CURVE_OUT_V[265] = 0.1792151821;
    CURVE_IN_V[266] = 2.355301848;  CURVE_OUT_V[266] = 0.1737797877;
    CURVE_IN_V[267] = 2.364156366;  CURVE_OUT_V[267] = 0.1684468887;
    CURVE_IN_V[268] = 2.373010884;  CURVE_OUT_V[268] = 0.1632156303;
    CURVE_IN_V[269] = 2.381865403;  CURVE_OUT_V[269] = 0.1580857443;
    CURVE_IN_V[270] = 2.390719921;  CURVE_OUT_V[270] = 0.1530567393;
    CURVE_IN_V[271] = 2.399574439;  CURVE_OUT_V[271] = 0.1481265614;
    CURVE_IN_V[272] = 2.408428957;  CURVE_OUT_V[272] = 0.143291547;
    CURVE_IN_V[273] = 2.417283475;  CURVE_OUT_V[273] = 0.1385479039;
    CURVE_IN_V[274] = 2.426137994;  CURVE_OUT_V[274] = 0.1338926238;
    CURVE_IN_V[275] = 2.434992512;  CURVE_OUT_V[275] = 0.1293234305;
    CURVE_IN_V[276] = 2.44384703;  CURVE_OUT_V[276] = 0.1248385155;
    CURVE_IN_V[277] = 2.452701548;  CURVE_OUT_V[277] = 0.1204363541;
    CURVE_IN_V[278] = 2.461556067;  CURVE_OUT_V[278] = 0.1161156104;
    CURVE_IN_V[279] = 2.470410585;  CURVE_OUT_V[279] = 0.1118750823;
    CURVE_IN_V[280] = 2.479265103;  CURVE_OUT_V[280] = 0.1077136787;
    CURVE_IN_V[281] = 2.488119621;  CURVE_OUT_V[281] = 0.1036304029;
    CURVE_IN_V[282] = 2.496974139;  CURVE_OUT_V[282] = 0.09962434541;
    CURVE_IN_V[283] = 2.505828658;  CURVE_OUT_V[283] = 0.09569468116;
    CURVE_IN_V[284] = 2.514683176;  CURVE_OUT_V[284] = 0.09184066615;
    CURVE_IN_V[285] = 2.523537694;  CURVE_OUT_V[285] = 0.08806163904;
    CURVE_IN_V[286] = 2.532392212;  CURVE_OUT_V[286] = 0.08435702229;
    CURVE_IN_V[287] = 2.541246731;  CURVE_OUT_V[287] = 0.0807263245;
    CURVE_IN_V[288] = 2.550101249;  CURVE_OUT_V[288] = 0.07716914385;
    CURVE_IN_V[289] = 2.558955767;  CURVE_OUT_V[289] = 0.07368517203;
    CURVE_IN_V[290] = 2.567810285;  CURVE_OUT_V[290] = 0.07027419905;
    CURVE_IN_V[291] = 2.576664803;  CURVE_OUT_V[291] = 0.06693611859;
    CURVE_IN_V[292] = 2.585519322;  CURVE_OUT_V[292] = 0.06367093369;
    CURVE_IN_V[293] = 2.59437384;  CURVE_OUT_V[293] = 0.06047876328;
    CURVE_IN_V[294] = 2.603228358;  CURVE_OUT_V[294] = 0.05735984818;
    CURVE_IN_V[295] = 2.612082876;  CURVE_OUT_V[295] = 0.0543145581;
    CURVE_IN_V[296] = 2.620937395;  CURVE_OUT_V[296] = 0.05134339768;
    CURVE_IN_V[297] = 2.629791913;  CURVE_OUT_V[297] = 0.04844701256;
    CURVE_IN_V[298] = 2.638646431;  CURVE_OUT_V[298] = 0.04562619416;
    CURVE_IN_V[299] = 2.647500949;  CURVE_OUT_V[299] = 0.04288188363;
    CURVE_IN_V[300] = 2.656355468;  CURVE_OUT_V[300] = 0.04021517345;
    CURVE_IN_V[301] = 2.665209986;  CURVE_OUT_V[301] = 0.03762730706;
    CURVE_IN_V[302] = 2.674064504;  CURVE_OUT_V[302] = 0.03511967452;
    CURVE_IN_V[303] = 2.682919022;  CURVE_OUT_V[303] = 0.03269380495;
    CURVE_IN_V[304] = 2.69177354;  CURVE_OUT_V[304] = 0.03035135363;
    CURVE_IN_V[305] = 2.700628059;  CURVE_OUT_V[305] = 0.02809408303;
    CURVE_IN_V[306] = 2.709482577;  CURVE_OUT_V[306] = 0.02592383764;
    CURVE_IN_V[307] = 2.718337095;  CURVE_OUT_V[307] = 0.0238425109;
    CURVE_IN_V[308] = 2.727191613;  CURVE_OUT_V[308] = 0.0218520039;
    CURVE_IN_V[309] = 2.736046132;  CURVE_OUT_V[309] = 0.01995417531;
    CURVE_IN_V[310] = 2.74490065;  CURVE_OUT_V[310] = 0.01815078288;
    CURVE_IN_V[311] = 2.753755168;  CURVE_OUT_V[311] = 0.0164434169;
    CURVE_IN_V[312] = 2.762609686;  CURVE_OUT_V[312] = 0.01483342589;
    CURVE_IN_V[313] = 2.771464204;  CURVE_OUT_V[313] = 0.01332183776;
    CURVE_IN_V[314] = 2.780318723;  CURVE_OUT_V[314] = 0.01190927855;
    CURVE_IN_V[315] = 2.789173241;  CURVE_OUT_V[315] = 0.01059589198;
    CURVE_IN_V[316] = 2.798027759;  CURVE_OUT_V[316] = 0.009381264613;
    CURVE_IN_V[317] = 2.806882277;  CURVE_OUT_V[317] = 0.008264361594;
    CURVE_IN_V[318] = 2.815736796;  CURVE_OUT_V[318] = 0.007243477782;
    CURVE_IN_V[319] = 2.824591314;  CURVE_OUT_V[319] = 0.006316209407;
    CURVE_IN_V[320] = 2.833445832;  CURVE_OUT_V[320] = 0.005479450428;
    CURVE_IN_V[321] = 2.84230035;  CURVE_OUT_V[321] = 0.004729416589;
    CURVE_IN_V[322] = 2.851154868;  CURVE_OUT_V[322] = 0.004061698273;
    CURVE_IN_V[323] = 2.860009387;  CURVE_OUT_V[323] = 0.003471341104;
    CURVE_IN_V[324] = 2.868863905;  CURVE_OUT_V[324] = 0.002952950857;
    CURVE_IN_V[325] = 2.877718423;  CURVE_OUT_V[325] = 0.002500817236;
    CURVE_IN_V[326] = 2.886572941;  CURVE_OUT_V[326] = 0.002109048902;
    CURVE_IN_V[327] = 2.89542746;  CURVE_OUT_V[327] = 0.001771711445;
    CURVE_IN_V[328] = 2.904281978;  CURVE_OUT_V[328] = 0.00148295954;
    CURVE_IN_V[329] = 2.913136496;  CURVE_OUT_V[329] = 0.001237155587;
    CURVE_IN_V[330] = 2.921991014;  CURVE_OUT_V[330] = 0.001028968447;
    CURVE_IN_V[331] = 2.930845532;  CURVE_OUT_V[331] = 0.0008534484183;
    CURVE_IN_V[332] = 2.939700051;  CURVE_OUT_V[332] = 0.000706076964;
    CURVE_IN_V[333] = 2.948554569;  CURVE_OUT_V[333] = 0.0005827919819;
    CURVE_IN_V[334] = 2.957409087;  CURVE_OUT_V[334] = 0.0004799914949;
    CURVE_IN_V[335] = 2.966263605;  CURVE_OUT_V[335] = 0.0003945197911;
    CURVE_IN_V[336] = 2.975118124;  CURVE_OUT_V[336] = 0.0003236406474;
    CURVE_IN_V[337] = 2.983972642;  CURVE_OUT_V[337] = 0.0002650022042;
    CURVE_IN_V[338] = 2.99282716;  CURVE_OUT_V[338] = 0.0002165975122;
    CURVE_IN_V[339] = 3.001681678;  CURVE_OUT_V[339] = 0.000176723974;
    CURVE_IN_V[340] = 3.010536196;  CURVE_OUT_V[340] = 0.0001439440101;
    CURVE_IN_V[341] = 3.019390715;  CURVE_OUT_V[341] = 0.0001170484371;
    CURVE_IN_V[342] = 3.028245233;  CURVE_OUT_V[342] = 9.502338709e-05;
    CURVE_IN_V[343] = 3.037099751;  CURVE_OUT_V[343] = 7.702104394e-05;
    CURVE_IN_V[344] = 3.045954269;  CURVE_OUT_V[344] = 6.233415653e-05;
    CURVE_IN_V[345] = 3.054808788;  CURVE_OUT_V[345] = 5.037407534e-05;
    CURVE_IN_V[346] = 3.063663306;  CURVE_OUT_V[346] = 4.065195641e-05;
    CURVE_IN_V[347] = 3.072517824;  CURVE_OUT_V[347] = 3.276275121e-05;
    CURVE_IN_V[348] = 3.081372342;  CURVE_OUT_V[348] = 2.637160984e-05;
    CURVE_IN_V[349] = 3.090226861;  CURVE_OUT_V[349] = 2.12023597e-05;
    CURVE_IN_V[350] = 3.099081379;  CURVE_OUT_V[350] = 1.702776046e-05;
    CURVE_IN_V[351] = 3.107935897;  CURVE_OUT_V[351] = 1.366127587e-05;
    CURVE_IN_V[352] = 3.116790415;  CURVE_OUT_V[352] = 1.09501416e-05;
    CURVE_IN_V[353] = 3.125644933;  CURVE_OUT_V[353] = 8.769538832e-06;
    CURVE_IN_V[354] = 3.134499452;  CURVE_OUT_V[354] = 7.017708999e-06;
    CURVE_IN_V[355] = 3.14335397;  CURVE_OUT_V[355] = 5.611871523e-06;
    CURVE_IN_V[356] = 3.152208488;  CURVE_OUT_V[356] = 4.484821583e-06;
    CURVE_IN_V[357] = 3.161063006;  CURVE_OUT_V[357] = 3.582104572e-06;
    CURVE_IN_V[358] = 3.169917525;  CURVE_OUT_V[358] = 2.859676866e-06;
    CURVE_IN_V[359] = 3.178772043;  CURVE_OUT_V[359] = 2.281975413e-06;
    CURVE_IN_V[360] = 3.187626561;  CURVE_OUT_V[360] = 1.820329637e-06;
    CURVE_IN_V[361] = 3.196481079;  CURVE_OUT_V[361] = 1.451658949e-06;
    CURVE_IN_V[362] = 3.205335597;  CURVE_OUT_V[362] = 1.157407497e-06;
    CURVE_IN_V[363] = 3.214190116;  CURVE_OUT_V[363] = 9.226751619e-07;
    CURVE_IN_V[364] = 3.223044634;  CURVE_OUT_V[364] = 7.355106498e-07;
    CURVE_IN_V[365] = 3.231899152;  CURVE_OUT_V[365] = 5.863375159e-07;
    CURVE_IN_V[366] = 3.24075367;  CURVE_OUT_V[366] = 4.674892907e-07;
    CURVE_IN_V[367] = 3.249608189;  CURVE_OUT_V[367] = 3.728336285e-07;
    CURVE_IN_V[368] = 3.258462707;  CURVE_OUT_V[368] = 2.974689854e-07;
    CURVE_IN_V[369] = 3.267317225;  CURVE_OUT_V[369] = 2.374802427e-07;
    CURVE_IN_V[370] = 3.276171743;  CURVE_OUT_V[370] = 1.897420919e-07;
    CURVE_IN_V[371] = 3.285026261;  CURVE_OUT_V[371] = 1.517610711e-07;
    CURVE_IN_V[372] = 3.29388078;  CURVE_OUT_V[372] = 1.215488043e-07;
    CURVE_IN_V[373] = 3.302735298;  CURVE_OUT_V[373] = 9.752038862e-08;
    CURVE_IN_V[374] = 3.311589816;  CURVE_OUT_V[374] = 7.841302496e-08;
    CURVE_IN_V[375] = 3.320444334;  CURVE_OUT_V[375] = 6.322091278e-08;
    CURVE_IN_V[376] = 3.329298853;  CURVE_OUT_V[376] = 5.114320235e-08;
    CURVE_IN_V[377] = 3.338153371;  CURVE_OUT_V[377] = 4.15424123e-08;
    CURVE_IN_V[378] = 3.347007889;  CURVE_OUT_V[378] = 3.391123322e-08;
    CURVE_IN_V[379] = 3.355862407;  CURVE_OUT_V[379] = 2.784603842e-08;
    CURVE_IN_V[380] = 3.364716925;  CURVE_OUT_V[380] = 2.302575869e-08;
    CURVE_IN_V[381] = 3.373571444;  CURVE_OUT_V[381] = 1.919504163e-08;
    CURVE_IN_V[382] = 3.382425962;  CURVE_OUT_V[382] = 1.615083378e-08;
    CURVE_IN_V[383] = 3.39128048;  CURVE_OUT_V[383] = 1.373169274e-08;
    CURVE_IN_V[384] = 3.400134998;  CURVE_OUT_V[384] = 1.180927526e-08;
    CURVE_IN_V[385] = 3.408989517;  CURVE_OUT_V[385] = 1.028156412e-08;
    CURVE_IN_V[386] = 3.417844035;  CURVE_OUT_V[386] = 9.06747553e-09;
    CURVE_IN_V[387] = 3.426698553;  CURVE_OUT_V[387] = 8.102569043e-09;
    CURVE_IN_V[388] = 3.435553071;  CURVE_OUT_V[388] = 7.33563658e-09;
    CURVE_IN_V[389] = 3.44440759;  CURVE_OUT_V[389] = 6.725987314e-09;
    CURVE_IN_V[390] = 3.453262108;  CURVE_OUT_V[390] = 6.241289902e-09;
    CURVE_IN_V[391] = 3.462116626;  CURVE_OUT_V[391] = 5.855855864e-09;
    CURVE_IN_V[392] = 3.470971144;  CURVE_OUT_V[392] = 5.5492775e-09;
    CURVE_IN_V[393] = 3.479825662;  CURVE_OUT_V[393] = 5.305340512e-09;
    CURVE_IN_V[394] = 3.488680181;  CURVE_OUT_V[394] = 5.111165108e-09;
    CURVE_IN_V[395] = 3.497534699;  CURVE_OUT_V[395] = 4.956519499e-09;
    CURVE_IN_V[396] = 3.506389217;  CURVE_OUT_V[396] = 4.833275248e-09;
    CURVE_IN_V[397] = 3.515243735;  CURVE_OUT_V[397] = 4.734976324e-09;
    CURVE_IN_V[398] = 3.524098254;  CURVE_OUT_V[398] = 4.65649421e-09;
    CURVE_IN_V[399] = 3.532952772;  CURVE_OUT_V[399] = 4.593755047e-09;
    CURVE_IN_V[400] = 3.54180729;  CURVE_OUT_V[400] = 4.54352359e-09;
    curve_loaded = 1'b1;
  endfunction

endmodule

// NOTES
//
// NOTE 1. Load. No load beyond the block's own devices: the characterized
//         deck connects nothing else to the output node. Delay and time
//         constant depend on the load; a different load needs a new
//         characterization.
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
//         (237.6 ps, the longest edge in the table). The DC transfer is
//         therefore the measured one, while an input ramping toward the
//         threshold keeps postponing the update and the output does not move
//         ahead of its delay.
//
// NOTE 8. Table storage. The per-slew tables are variables set by their
//         initializers and never written, rather than localparam arrays,
//         because some simulators read real parameter arrays as zero inside
//         an instantiated module.
//
// NOTE 9. Inertial delay. Every crossing starts a new plan and stops any
//         running edge. An input that crosses back before the pending edge
//         completes therefore cancels it, and a pulse shorter than the delay
//         never reaches the output.
//
// NOTE 10. DC transfer table. The measured static curve on 401 points uniform
//          in input volts, interpolated linearly and clamped at the
//          characterized range. It is loaded by static_curve() on first use,
//          so no time-zero ordering between processes is assumed.
//
// NOTE 11. Monotone steps. A step that would move the output away from the
//          edge's target is skipped, so an edge that starts from a partly
//          moved output continues from where the output is.
//
// NOTE 12. Event-driven. Nothing runs between input events except a sleeping
//          edge or settle process; an edge wakes 9 times. Time zero is the
//          operating point, where the output is the static curve's value.
//
// NOTE 13. Slow inputs. Where T_PD is shorter than TAU*ln(2) the exponential
//          would start before the crossing; the steps already due are written
//          at the crossing.
