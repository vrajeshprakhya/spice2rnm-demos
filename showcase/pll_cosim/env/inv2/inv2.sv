`timescale 1fs/1fs
// inv2: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 193.7 ps rising, 224.8 ps falling), 0.5x..2x.
// Load: no load beyond the block's own devices: the characterized deck connects nothing else to the output node (see NOTE 1).
// Supply, ground and body pins are declared but not read (see NOTE 2).

module inv2 (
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
  localparam real V_THRESHOLD = 1.724862084;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999948;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 2.29626513e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999741;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.781320472;  // V, 10%-90% of the characterized input range, 0.0..3.47665059 V

  // Edge timing by input slew (see NOTE 4)
  localparam int  N_SLEW    = 5;                // table entries
  localparam int  N_LEVELS  = 8;                // output steps per edge (see NOTE 5)
  localparam real T_JOIN_S  = 5.619674945e-10;  // s, longest input-event gap read as one ramp (see NOTE 6)
  localparam real T_QUIET_S = 1.906762419e-10;  // s, settle delay for a change that does not cross (see NOTE 7)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Per-slew tables, set by their initializers and never written (see NOTE 8)
  real SLEW_S      [0:N_SLEW-1] = '{9.683447707e-11, 1.421421252e-10, 2.086486587e-10, 3.062727725e-10, 4.495739956e-10};  // s, input 10%-90% time
  real T_PD_RISE_S [0:N_SLEW-1] = '{3.595329208e-11, 4.093664543e-11, 4.655216298e-11, 5.280567285e-11, 5.968266642e-11};  // s, delay to a rising output
  real T_PD_FALL_S [0:N_SLEW-1] = '{4.44406444e-11, 4.830019487e-11, 5.325570787e-11, 5.918748716e-11, 6.596800414e-11};  // s, delay to a falling output
  real TAU_RISE_S  [0:N_SLEW-1] = '{2.481773211e-11, 3.121252214e-11, 4.01193853e-11, 5.21315491e-11, 6.833804163e-11};  // s, rising output time constant
  real TAU_FALL_S  [0:N_SLEW-1] = '{3.040316608e-11, 3.546541512e-11, 4.274514426e-11, 5.360015428e-11, 6.877191716e-11};  // s, falling output time constant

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
  localparam real DOMAIN_HI  = 3.47665059;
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
    CURVE_IN_V[  0] = 0.0;  CURVE_OUT_V[  0] = 3.29999948;
    CURVE_IN_V[  1] = 0.008691626475;  CURVE_OUT_V[  1] = 3.29999936;
    CURVE_IN_V[  2] = 0.01738325295;  CURVE_OUT_V[  2] = 3.299999201;
    CURVE_IN_V[  3] = 0.02607487943;  CURVE_OUT_V[  3] = 3.299999011;
    CURVE_IN_V[  4] = 0.0347665059;  CURVE_OUT_V[  4] = 3.299998772;
    CURVE_IN_V[  5] = 0.04345813237;  CURVE_OUT_V[  5] = 3.299998474;
    CURVE_IN_V[  6] = 0.05214975885;  CURVE_OUT_V[  6] = 3.299998106;
    CURVE_IN_V[  7] = 0.06084138533;  CURVE_OUT_V[  7] = 3.299997658;
    CURVE_IN_V[  8] = 0.0695330118;  CURVE_OUT_V[  8] = 3.299997091;
    CURVE_IN_V[  9] = 0.07822463828;  CURVE_OUT_V[  9] = 3.299996396;
    CURVE_IN_V[ 10] = 0.08691626475;  CURVE_OUT_V[ 10] = 3.299995541;
    CURVE_IN_V[ 11] = 0.09560789123;  CURVE_OUT_V[ 11] = 3.299994479;
    CURVE_IN_V[ 12] = 0.1042995177;  CURVE_OUT_V[ 12] = 3.299993179;
    CURVE_IN_V[ 13] = 0.1129911442;  CURVE_OUT_V[ 13] = 3.299991563;
    CURVE_IN_V[ 14] = 0.1216827707;  CURVE_OUT_V[ 14] = 3.29998958;
    CURVE_IN_V[ 15] = 0.1303743971;  CURVE_OUT_V[ 15] = 3.299987142;
    CURVE_IN_V[ 16] = 0.1390660236;  CURVE_OUT_V[ 16] = 3.299984141;
    CURVE_IN_V[ 17] = 0.1477576501;  CURVE_OUT_V[ 17] = 3.299980458;
    CURVE_IN_V[ 18] = 0.1564492766;  CURVE_OUT_V[ 18] = 3.299975936;
    CURVE_IN_V[ 19] = 0.165140903;  CURVE_OUT_V[ 19] = 3.299970406;
    CURVE_IN_V[ 20] = 0.1738325295;  CURVE_OUT_V[ 20] = 3.299963642;
    CURVE_IN_V[ 21] = 0.182524156;  CURVE_OUT_V[ 21] = 3.299955398;
    CURVE_IN_V[ 22] = 0.1912157825;  CURVE_OUT_V[ 22] = 3.29994534;
    CURVE_IN_V[ 23] = 0.1999074089;  CURVE_OUT_V[ 23] = 3.299933093;
    CURVE_IN_V[ 24] = 0.2085990354;  CURVE_OUT_V[ 24] = 3.299918233;
    CURVE_IN_V[ 25] = 0.2172906619;  CURVE_OUT_V[ 25] = 3.299900202;
    CURVE_IN_V[ 26] = 0.2259822884;  CURVE_OUT_V[ 26] = 3.299878387;
    CURVE_IN_V[ 27] = 0.2346739148;  CURVE_OUT_V[ 27] = 3.299852043;
    CURVE_IN_V[ 28] = 0.2433655413;  CURVE_OUT_V[ 28] = 3.299820275;
    CURVE_IN_V[ 29] = 0.2520571678;  CURVE_OUT_V[ 29] = 3.299782052;
    CURVE_IN_V[ 30] = 0.2607487943;  CURVE_OUT_V[ 30] = 3.299736154;
    CURVE_IN_V[ 31] = 0.2694404207;  CURVE_OUT_V[ 31] = 3.299681166;
    CURVE_IN_V[ 32] = 0.2781320472;  CURVE_OUT_V[ 32] = 3.299615439;
    CURVE_IN_V[ 33] = 0.2868236737;  CURVE_OUT_V[ 33] = 3.299537058;
    CURVE_IN_V[ 34] = 0.2955153001;  CURVE_OUT_V[ 34] = 3.29944383;
    CURVE_IN_V[ 35] = 0.3042069266;  CURVE_OUT_V[ 35] = 3.29933327;
    CURVE_IN_V[ 36] = 0.3128985531;  CURVE_OUT_V[ 36] = 3.299202537;
    CURVE_IN_V[ 37] = 0.3215901796;  CURVE_OUT_V[ 37] = 3.299048493;
    CURVE_IN_V[ 38] = 0.3302818061;  CURVE_OUT_V[ 38] = 3.298867653;
    CURVE_IN_V[ 39] = 0.3389734325;  CURVE_OUT_V[ 39] = 3.298656243;
    CURVE_IN_V[ 40] = 0.347665059;  CURVE_OUT_V[ 40] = 3.2984102;
    CURVE_IN_V[ 41] = 0.3563566855;  CURVE_OUT_V[ 41] = 3.298125256;
    CURVE_IN_V[ 42] = 0.365048312;  CURVE_OUT_V[ 42] = 3.297796998;
    CURVE_IN_V[ 43] = 0.3737399384;  CURVE_OUT_V[ 43] = 3.297420973;
    CURVE_IN_V[ 44] = 0.3824315649;  CURVE_OUT_V[ 44] = 3.296992786;
    CURVE_IN_V[ 45] = 0.3911231914;  CURVE_OUT_V[ 45] = 3.296508192;
    CURVE_IN_V[ 46] = 0.3998148179;  CURVE_OUT_V[ 46] = 3.295963257;
    CURVE_IN_V[ 47] = 0.4085064443;  CURVE_OUT_V[ 47] = 3.295354431;
    CURVE_IN_V[ 48] = 0.4171980708;  CURVE_OUT_V[ 48] = 3.294678635;
    CURVE_IN_V[ 49] = 0.4258896973;  CURVE_OUT_V[ 49] = 3.293933402;
    CURVE_IN_V[ 50] = 0.4345813238;  CURVE_OUT_V[ 50] = 3.29311684;
    CURVE_IN_V[ 51] = 0.4432729502;  CURVE_OUT_V[ 51] = 3.29222775;
    CURVE_IN_V[ 52] = 0.4519645767;  CURVE_OUT_V[ 52] = 3.291265551;
    CURVE_IN_V[ 53] = 0.4606562032;  CURVE_OUT_V[ 53] = 3.290230311;
    CURVE_IN_V[ 54] = 0.4693478296;  CURVE_OUT_V[ 54] = 3.289122661;
    CURVE_IN_V[ 55] = 0.4780394561;  CURVE_OUT_V[ 55] = 3.28794379;
    CURVE_IN_V[ 56] = 0.4867310826;  CURVE_OUT_V[ 56] = 3.286695285;
    CURVE_IN_V[ 57] = 0.4954227091;  CURVE_OUT_V[ 57] = 3.285379135;
    CURVE_IN_V[ 58] = 0.5041143356;  CURVE_OUT_V[ 58] = 3.283997582;
    CURVE_IN_V[ 59] = 0.512805962;  CURVE_OUT_V[ 59] = 3.282553086;
    CURVE_IN_V[ 60] = 0.5214975885;  CURVE_OUT_V[ 60] = 3.281048214;
    CURVE_IN_V[ 61] = 0.530189215;  CURVE_OUT_V[ 61] = 3.279485598;
    CURVE_IN_V[ 62] = 0.5388808415;  CURVE_OUT_V[ 62] = 3.277867836;
    CURVE_IN_V[ 63] = 0.5475724679;  CURVE_OUT_V[ 63] = 3.276197501;
    CURVE_IN_V[ 64] = 0.5562640944;  CURVE_OUT_V[ 64] = 3.274477046;
    CURVE_IN_V[ 65] = 0.5649557209;  CURVE_OUT_V[ 65] = 3.272708794;
    CURVE_IN_V[ 66] = 0.5736473474;  CURVE_OUT_V[ 66] = 3.27089493;
    CURVE_IN_V[ 67] = 0.5823389738;  CURVE_OUT_V[ 67] = 3.269037461;
    CURVE_IN_V[ 68] = 0.5910306003;  CURVE_OUT_V[ 68] = 3.267138212;
    CURVE_IN_V[ 69] = 0.5997222268;  CURVE_OUT_V[ 69] = 3.265198838;
    CURVE_IN_V[ 70] = 0.6084138532;  CURVE_OUT_V[ 70] = 3.263220827;
    CURVE_IN_V[ 71] = 0.6171054797;  CURVE_OUT_V[ 71] = 3.261205474;
    CURVE_IN_V[ 72] = 0.6257971062;  CURVE_OUT_V[ 72] = 3.259153923;
    CURVE_IN_V[ 73] = 0.6344887327;  CURVE_OUT_V[ 73] = 3.257067151;
    CURVE_IN_V[ 74] = 0.6431803592;  CURVE_OUT_V[ 74] = 3.254946001;
    CURVE_IN_V[ 75] = 0.6518719856;  CURVE_OUT_V[ 75] = 3.252791159;
    CURVE_IN_V[ 76] = 0.6605636121;  CURVE_OUT_V[ 76] = 3.250603207;
    CURVE_IN_V[ 77] = 0.6692552386;  CURVE_OUT_V[ 77] = 3.248382607;
    CURVE_IN_V[ 78] = 0.6779468651;  CURVE_OUT_V[ 78] = 3.246129706;
    CURVE_IN_V[ 79] = 0.6866384915;  CURVE_OUT_V[ 79] = 3.243844768;
    CURVE_IN_V[ 80] = 0.695330118;  CURVE_OUT_V[ 80] = 3.24152796;
    CURVE_IN_V[ 81] = 0.7040217445;  CURVE_OUT_V[ 81] = 3.239179384;
    CURVE_IN_V[ 82] = 0.7127133709;  CURVE_OUT_V[ 82] = 3.236799066;
    CURVE_IN_V[ 83] = 0.7214049974;  CURVE_OUT_V[ 83] = 3.234386967;
    CURVE_IN_V[ 84] = 0.7300966239;  CURVE_OUT_V[ 84] = 3.231943;
    CURVE_IN_V[ 85] = 0.7387882504;  CURVE_OUT_V[ 85] = 3.229467024;
    CURVE_IN_V[ 86] = 0.7474798769;  CURVE_OUT_V[ 86] = 3.226958837;
    CURVE_IN_V[ 87] = 0.7561715033;  CURVE_OUT_V[ 87] = 3.224418227;
    CURVE_IN_V[ 88] = 0.7648631298;  CURVE_OUT_V[ 88] = 3.221844909;
    CURVE_IN_V[ 89] = 0.7735547563;  CURVE_OUT_V[ 89] = 3.21923859;
    CURVE_IN_V[ 90] = 0.7822463828;  CURVE_OUT_V[ 90] = 3.216598936;
    CURVE_IN_V[ 91] = 0.7909380092;  CURVE_OUT_V[ 91] = 3.213925576;
    CURVE_IN_V[ 92] = 0.7996296357;  CURVE_OUT_V[ 92] = 3.211218126;
    CURVE_IN_V[ 93] = 0.8083212622;  CURVE_OUT_V[ 93] = 3.20847616;
    CURVE_IN_V[ 94] = 0.8170128886;  CURVE_OUT_V[ 94] = 3.205699241;
    CURVE_IN_V[ 95] = 0.8257045151;  CURVE_OUT_V[ 95] = 3.202886903;
    CURVE_IN_V[ 96] = 0.8343961416;  CURVE_OUT_V[ 96] = 3.200038652;
    CURVE_IN_V[ 97] = 0.8430877681;  CURVE_OUT_V[ 97] = 3.197153972;
    CURVE_IN_V[ 98] = 0.8517793946;  CURVE_OUT_V[ 98] = 3.194232327;
    CURVE_IN_V[ 99] = 0.860471021;  CURVE_OUT_V[ 99] = 3.191273153;
    CURVE_IN_V[100] = 0.8691626475;  CURVE_OUT_V[100] = 3.188275872;
    CURVE_IN_V[101] = 0.877854274;  CURVE_OUT_V[101] = 3.185239881;
    CURVE_IN_V[102] = 0.8865459005;  CURVE_OUT_V[102] = 3.182164541;
    CURVE_IN_V[103] = 0.8952375269;  CURVE_OUT_V[103] = 3.179049199;
    CURVE_IN_V[104] = 0.9039291534;  CURVE_OUT_V[104] = 3.175893178;
    CURVE_IN_V[105] = 0.9126207799;  CURVE_OUT_V[105] = 3.172695764;
    CURVE_IN_V[106] = 0.9213124064;  CURVE_OUT_V[106] = 3.169456225;
    CURVE_IN_V[107] = 0.9300040328;  CURVE_OUT_V[107] = 3.166173805;
    CURVE_IN_V[108] = 0.9386956593;  CURVE_OUT_V[108] = 3.162847703;
    CURVE_IN_V[109] = 0.9473872858;  CURVE_OUT_V[109] = 3.159477105;
    CURVE_IN_V[110] = 0.9560789123;  CURVE_OUT_V[110] = 3.156061153;
    CURVE_IN_V[111] = 0.9647705387;  CURVE_OUT_V[111] = 3.152598953;
    CURVE_IN_V[112] = 0.9734621652;  CURVE_OUT_V[112] = 3.149089595;
    CURVE_IN_V[113] = 0.9821537917;  CURVE_OUT_V[113] = 3.145532114;
    CURVE_IN_V[114] = 0.9908454182;  CURVE_OUT_V[114] = 3.141925507;
    CURVE_IN_V[115] = 0.9995370446;  CURVE_OUT_V[115] = 3.138268748;
    CURVE_IN_V[116] = 1.008228671;  CURVE_OUT_V[116] = 3.134560747;
    CURVE_IN_V[117] = 1.016920298;  CURVE_OUT_V[117] = 3.130800378;
    CURVE_IN_V[118] = 1.025611924;  CURVE_OUT_V[118] = 3.126986475;
    CURVE_IN_V[119] = 1.034303551;  CURVE_OUT_V[119] = 3.123117815;
    CURVE_IN_V[120] = 1.042995177;  CURVE_OUT_V[120] = 3.119193129;
    CURVE_IN_V[121] = 1.051686803;  CURVE_OUT_V[121] = 3.115211081;
    CURVE_IN_V[122] = 1.06037843;  CURVE_OUT_V[122] = 3.111170297;
    CURVE_IN_V[123] = 1.069070056;  CURVE_OUT_V[123] = 3.107069328;
    CURVE_IN_V[124] = 1.077761683;  CURVE_OUT_V[124] = 3.102906662;
    CURVE_IN_V[125] = 1.086453309;  CURVE_OUT_V[125] = 3.098680728;
    CURVE_IN_V[126] = 1.095144936;  CURVE_OUT_V[126] = 3.094389869;
    CURVE_IN_V[127] = 1.103836562;  CURVE_OUT_V[127] = 3.090032372;
    CURVE_IN_V[128] = 1.112528189;  CURVE_OUT_V[128] = 3.085606428;
    CURVE_IN_V[129] = 1.121219815;  CURVE_OUT_V[129] = 3.081110144;
    CURVE_IN_V[130] = 1.129911442;  CURVE_OUT_V[130] = 3.076541549;
    CURVE_IN_V[131] = 1.138603068;  CURVE_OUT_V[131] = 3.071898568;
    CURVE_IN_V[132] = 1.147294695;  CURVE_OUT_V[132] = 3.06717902;
    CURVE_IN_V[133] = 1.155986321;  CURVE_OUT_V[133] = 3.062380626;
    CURVE_IN_V[134] = 1.164677948;  CURVE_OUT_V[134] = 3.057500986;
    CURVE_IN_V[135] = 1.173369574;  CURVE_OUT_V[135] = 3.052537578;
    CURVE_IN_V[136] = 1.182061201;  CURVE_OUT_V[136] = 3.047487758;
    CURVE_IN_V[137] = 1.190752827;  CURVE_OUT_V[137] = 3.042348722;
    CURVE_IN_V[138] = 1.199444454;  CURVE_OUT_V[138] = 3.037117542;
    CURVE_IN_V[139] = 1.20813608;  CURVE_OUT_V[139] = 3.031791105;
    CURVE_IN_V[140] = 1.216827706;  CURVE_OUT_V[140] = 3.026366134;
    CURVE_IN_V[141] = 1.225519333;  CURVE_OUT_V[141] = 3.020839183;
    CURVE_IN_V[142] = 1.234210959;  CURVE_OUT_V[142] = 3.015206588;
    CURVE_IN_V[143] = 1.242902586;  CURVE_OUT_V[143] = 3.009464474;
    CURVE_IN_V[144] = 1.251594212;  CURVE_OUT_V[144] = 3.003608737;
    CURVE_IN_V[145] = 1.260285839;  CURVE_OUT_V[145] = 2.997635028;
    CURVE_IN_V[146] = 1.268977465;  CURVE_OUT_V[146] = 2.991538715;
    CURVE_IN_V[147] = 1.277669092;  CURVE_OUT_V[147] = 2.985314882;
    CURVE_IN_V[148] = 1.286360718;  CURVE_OUT_V[148] = 2.978958292;
    CURVE_IN_V[149] = 1.295052345;  CURVE_OUT_V[149] = 2.972463354;
    CURVE_IN_V[150] = 1.303743971;  CURVE_OUT_V[150] = 2.965824095;
    CURVE_IN_V[151] = 1.312435598;  CURVE_OUT_V[151] = 2.959034131;
    CURVE_IN_V[152] = 1.321127224;  CURVE_OUT_V[152] = 2.952086623;
    CURVE_IN_V[153] = 1.329818851;  CURVE_OUT_V[153] = 2.944974227;
    CURVE_IN_V[154] = 1.338510477;  CURVE_OUT_V[154] = 2.937689044;
    CURVE_IN_V[155] = 1.347202104;  CURVE_OUT_V[155] = 2.930222568;
    CURVE_IN_V[156] = 1.35589373;  CURVE_OUT_V[156] = 2.92256561;
    CURVE_IN_V[157] = 1.364585357;  CURVE_OUT_V[157] = 2.914708223;
    CURVE_IN_V[158] = 1.373276983;  CURVE_OUT_V[158] = 2.906639634;
    CURVE_IN_V[159] = 1.38196861;  CURVE_OUT_V[159] = 2.898348121;
    CURVE_IN_V[160] = 1.390660236;  CURVE_OUT_V[160] = 2.8898209;
    CURVE_IN_V[161] = 1.399351862;  CURVE_OUT_V[161] = 2.881043999;
    CURVE_IN_V[162] = 1.408043489;  CURVE_OUT_V[162] = 2.872002107;
    CURVE_IN_V[163] = 1.416735115;  CURVE_OUT_V[163] = 2.862678366;
    CURVE_IN_V[164] = 1.425426742;  CURVE_OUT_V[164] = 2.853054167;
    CURVE_IN_V[165] = 1.434118368;  CURVE_OUT_V[165] = 2.843108899;
    CURVE_IN_V[166] = 1.442809995;  CURVE_OUT_V[166] = 2.832819605;
    CURVE_IN_V[167] = 1.451501621;  CURVE_OUT_V[167] = 2.82216064;
    CURVE_IN_V[168] = 1.460193248;  CURVE_OUT_V[168] = 2.811103198;
    CURVE_IN_V[169] = 1.468884874;  CURVE_OUT_V[169] = 2.799614752;
    CURVE_IN_V[170] = 1.477576501;  CURVE_OUT_V[170] = 2.787658368;
    CURVE_IN_V[171] = 1.486268127;  CURVE_OUT_V[171] = 2.775191828;
    CURVE_IN_V[172] = 1.494959754;  CURVE_OUT_V[172] = 2.762166537;
    CURVE_IN_V[173] = 1.50365138;  CURVE_OUT_V[173] = 2.748526137;
    CURVE_IN_V[174] = 1.512343007;  CURVE_OUT_V[174] = 2.734204693;
    CURVE_IN_V[175] = 1.521034633;  CURVE_OUT_V[175] = 2.719124323;
    CURVE_IN_V[176] = 1.52972626;  CURVE_OUT_V[176] = 2.703192044;
    CURVE_IN_V[177] = 1.538417886;  CURVE_OUT_V[177] = 2.686295511;
    CURVE_IN_V[178] = 1.547109513;  CURVE_OUT_V[178] = 2.668297167;
    CURVE_IN_V[179] = 1.555801139;  CURVE_OUT_V[179] = 2.649026085;
    CURVE_IN_V[180] = 1.564492766;  CURVE_OUT_V[180] = 2.628266497;
    CURVE_IN_V[181] = 1.573184392;  CURVE_OUT_V[181] = 2.605741504;
    CURVE_IN_V[182] = 1.581876018;  CURVE_OUT_V[182] = 2.58109041;
    CURVE_IN_V[183] = 1.590567645;  CURVE_OUT_V[183] = 2.553839275;
    CURVE_IN_V[184] = 1.599259271;  CURVE_OUT_V[184] = 2.523370842;
    CURVE_IN_V[185] = 1.607950898;  CURVE_OUT_V[185] = 2.488921873;
    CURVE_IN_V[186] = 1.616642524;  CURVE_OUT_V[186] = 2.449680007;
    CURVE_IN_V[187] = 1.625334151;  CURVE_OUT_V[187] = 2.405055097;
    CURVE_IN_V[188] = 1.634025777;  CURVE_OUT_V[188] = 2.354994887;
    CURVE_IN_V[189] = 1.642717404;  CURVE_OUT_V[189] = 2.299995709;
    CURVE_IN_V[190] = 1.65140903;  CURVE_OUT_V[190] = 2.240783301;
    CURVE_IN_V[191] = 1.660100657;  CURVE_OUT_V[191] = 2.17803948;
    CURVE_IN_V[192] = 1.668792283;  CURVE_OUT_V[192] = 2.1123424;
    CURVE_IN_V[193] = 1.67748391;  CURVE_OUT_V[193] = 2.044202182;
    CURVE_IN_V[194] = 1.686175536;  CURVE_OUT_V[194] = 1.974095792;
    CURVE_IN_V[195] = 1.694867163;  CURVE_OUT_V[195] = 1.902484461;
    CURVE_IN_V[196] = 1.703558789;  CURVE_OUT_V[196] = 1.829820409;
    CURVE_IN_V[197] = 1.712250416;  CURVE_OUT_V[197] = 1.756549109;
    CURVE_IN_V[198] = 1.720942042;  CURVE_OUT_V[198] = 1.683110109;
    CURVE_IN_V[199] = 1.729633669;  CURVE_OUT_V[199] = 1.609937504;
    CURVE_IN_V[200] = 1.738325295;  CURVE_OUT_V[200] = 1.53746;
    CURVE_IN_V[201] = 1.747016921;  CURVE_OUT_V[201] = 1.466100055;
    CURVE_IN_V[202] = 1.755708548;  CURVE_OUT_V[202] = 1.39627152;
    CURVE_IN_V[203] = 1.764400174;  CURVE_OUT_V[203] = 1.328375182;
    CURVE_IN_V[204] = 1.773091801;  CURVE_OUT_V[204] = 1.262791773;
    CURVE_IN_V[205] = 1.781783427;  CURVE_OUT_V[205] = 1.19987249;
    CURVE_IN_V[206] = 1.790475054;  CURVE_OUT_V[206] = 1.139927571;
    CURVE_IN_V[207] = 1.79916668;  CURVE_OUT_V[207] = 1.083214093;
    CURVE_IN_V[208] = 1.807858307;  CURVE_OUT_V[208] = 1.029924969;
    CURVE_IN_V[209] = 1.816549933;  CURVE_OUT_V[209] = 0.9801814118;
    CURVE_IN_V[210] = 1.82524156;  CURVE_OUT_V[210] = 0.9340308464;
    CURVE_IN_V[211] = 1.833933186;  CURVE_OUT_V[211] = 0.8914505686;
    CURVE_IN_V[212] = 1.842624813;  CURVE_OUT_V[212] = 0.8523533689;
    CURVE_IN_V[213] = 1.851316439;  CURVE_OUT_V[213] = 0.8165878258;
    CURVE_IN_V[214] = 1.860008066;  CURVE_OUT_V[214] = 0.7839320572;
    CURVE_IN_V[215] = 1.868699692;  CURVE_OUT_V[215] = 0.7540955877;
    CURVE_IN_V[216] = 1.877391319;  CURVE_OUT_V[216] = 0.7267449478;
    CURVE_IN_V[217] = 1.886082945;  CURVE_OUT_V[217] = 0.701544589;
    CURVE_IN_V[218] = 1.894774572;  CURVE_OUT_V[218] = 0.6781898592;
    CURVE_IN_V[219] = 1.903466198;  CURVE_OUT_V[219] = 0.6564211057;
    CURVE_IN_V[220] = 1.912157825;  CURVE_OUT_V[220] = 0.6360236149;
    CURVE_IN_V[221] = 1.920849451;  CURVE_OUT_V[221] = 0.616821483;
    CURVE_IN_V[222] = 1.929541077;  CURVE_OUT_V[222] = 0.5986703486;
    CURVE_IN_V[223] = 1.938232704;  CURVE_OUT_V[223] = 0.5814509205;
    CURVE_IN_V[224] = 1.94692433;  CURVE_OUT_V[224] = 0.56506375;
    CURVE_IN_V[225] = 1.955615957;  CURVE_OUT_V[225] = 0.5494251544;
    CURVE_IN_V[226] = 1.964307583;  CURVE_OUT_V[226] = 0.5344640761;
    CURVE_IN_V[227] = 1.97299921;  CURVE_OUT_V[227] = 0.5201196617;
    CURVE_IN_V[228] = 1.981690836;  CURVE_OUT_V[228] = 0.5063393819;
    CURVE_IN_V[229] = 1.990382463;  CURVE_OUT_V[229] = 0.4930775622;
    CURVE_IN_V[230] = 1.999074089;  CURVE_OUT_V[230] = 0.4802942235;
    CURVE_IN_V[231] = 2.007765716;  CURVE_OUT_V[231] = 0.467954156;
    CURVE_IN_V[232] = 2.016457342;  CURVE_OUT_V[232] = 0.4560261789;
    CURVE_IN_V[233] = 2.025148969;  CURVE_OUT_V[233] = 0.4444825362;
    CURVE_IN_V[234] = 2.033840595;  CURVE_OUT_V[234] = 0.4332984022;
    CURVE_IN_V[235] = 2.042532222;  CURVE_OUT_V[235] = 0.4224514787;
    CURVE_IN_V[236] = 2.051223848;  CURVE_OUT_V[236] = 0.4119216554;
    CURVE_IN_V[237] = 2.059915475;  CURVE_OUT_V[237] = 0.4016907284;
    CURVE_IN_V[238] = 2.068607101;  CURVE_OUT_V[238] = 0.3917421632;
    CURVE_IN_V[239] = 2.077298728;  CURVE_OUT_V[239] = 0.3820608922;
    CURVE_IN_V[240] = 2.085990354;  CURVE_OUT_V[240] = 0.3726331456;
    CURVE_IN_V[241] = 2.09468198;  CURVE_OUT_V[241] = 0.3634463049;
    CURVE_IN_V[242] = 2.103373607;  CURVE_OUT_V[242] = 0.3544887761;
    CURVE_IN_V[243] = 2.112065233;  CURVE_OUT_V[243] = 0.3457498799;
    CURVE_IN_V[244] = 2.12075686;  CURVE_OUT_V[244] = 0.3372197595;
    CURVE_IN_V[245] = 2.129448486;  CURVE_OUT_V[245] = 0.3288892966;
    CURVE_IN_V[246] = 2.138140113;  CURVE_OUT_V[246] = 0.3207500396;
    CURVE_IN_V[247] = 2.146831739;  CURVE_OUT_V[247] = 0.3127941407;
    CURVE_IN_V[248] = 2.155523366;  CURVE_OUT_V[248] = 0.3050142989;
    CURVE_IN_V[249] = 2.164214992;  CURVE_OUT_V[249] = 0.297403713;
    CURVE_IN_V[250] = 2.172906619;  CURVE_OUT_V[250] = 0.2899560344;
    CURVE_IN_V[251] = 2.181598245;  CURVE_OUT_V[251] = 0.2826653314;
    CURVE_IN_V[252] = 2.190289872;  CURVE_OUT_V[252] = 0.2755260512;
    CURVE_IN_V[253] = 2.198981498;  CURVE_OUT_V[253] = 0.2685329917;
    CURVE_IN_V[254] = 2.207673125;  CURVE_OUT_V[254] = 0.2616812727;
    CURVE_IN_V[255] = 2.216364751;  CURVE_OUT_V[255] = 0.2549663089;
    CURVE_IN_V[256] = 2.225056378;  CURVE_OUT_V[256] = 0.2483837904;
    CURVE_IN_V[257] = 2.233748004;  CURVE_OUT_V[257] = 0.2419296592;
    CURVE_IN_V[258] = 2.242439631;  CURVE_OUT_V[258] = 0.2356000936;
    CURVE_IN_V[259] = 2.251131257;  CURVE_OUT_V[259] = 0.2293914885;
    CURVE_IN_V[260] = 2.259822884;  CURVE_OUT_V[260] = 0.2233004436;
    CURVE_IN_V[261] = 2.26851451;  CURVE_OUT_V[261] = 0.2173237488;
    CURVE_IN_V[262] = 2.277206136;  CURVE_OUT_V[262] = 0.2114583705;
    CURVE_IN_V[263] = 2.285897763;  CURVE_OUT_V[263] = 0.205701442;
    CURVE_IN_V[264] = 2.294589389;  CURVE_OUT_V[264] = 0.2000502551;
    CURVE_IN_V[265] = 2.303281016;  CURVE_OUT_V[265] = 0.1945022514;
    CURVE_IN_V[266] = 2.311972642;  CURVE_OUT_V[266] = 0.1890550179;
    CURVE_IN_V[267] = 2.320664269;  CURVE_OUT_V[267] = 0.1837062839;
    CURVE_IN_V[268] = 2.329355895;  CURVE_OUT_V[268] = 0.1784539227;
    CURVE_IN_V[269] = 2.338047522;  CURVE_OUT_V[269] = 0.1732959627;
    CURVE_IN_V[270] = 2.346739148;  CURVE_OUT_V[270] = 0.1682306147;
    CURVE_IN_V[271] = 2.355430775;  CURVE_OUT_V[271] = 0.1632563234;
    CURVE_IN_V[272] = 2.364122401;  CURVE_OUT_V[272] = 0.1583718742;
    CURVE_IN_V[273] = 2.372814028;  CURVE_OUT_V[273] = 0.1535765448;
    CURVE_IN_V[274] = 2.381505654;  CURVE_OUT_V[274] = 0.1488701708;
    CURVE_IN_V[275] = 2.390197281;  CURVE_OUT_V[275] = 0.1442526629;
    CURVE_IN_V[276] = 2.398888907;  CURVE_OUT_V[276] = 0.1397228385;
    CURVE_IN_V[277] = 2.407580534;  CURVE_OUT_V[277] = 0.1352778926;
    CURVE_IN_V[278] = 2.41627216;  CURVE_OUT_V[278] = 0.130914475;
    CURVE_IN_V[279] = 2.424963787;  CURVE_OUT_V[279] = 0.1266297851;
    CURVE_IN_V[280] = 2.433655413;  CURVE_OUT_V[280] = 0.1224217206;
    CURVE_IN_V[281] = 2.442347039;  CURVE_OUT_V[281] = 0.1182886588;
    CURVE_IN_V[282] = 2.451038666;  CURVE_OUT_V[282] = 0.1142292654;
    CURVE_IN_V[283] = 2.459730292;  CURVE_OUT_V[283] = 0.1102423909;
    CURVE_IN_V[284] = 2.468421919;  CURVE_OUT_V[284] = 0.1063270135;
    CURVE_IN_V[285] = 2.477113545;  CURVE_OUT_V[285] = 0.1024822093;
    CURVE_IN_V[286] = 2.485805172;  CURVE_OUT_V[286] = 0.09870713734;
    CURVE_IN_V[287] = 2.494496798;  CURVE_OUT_V[287] = 0.09500103234;
    CURVE_IN_V[288] = 2.503188425;  CURVE_OUT_V[288] = 0.09136319806;
    CURVE_IN_V[289] = 2.511880051;  CURVE_OUT_V[289] = 0.08779300671;
    CURVE_IN_V[290] = 2.520571678;  CURVE_OUT_V[290] = 0.08428989886;
    CURVE_IN_V[291] = 2.529263304;  CURVE_OUT_V[291] = 0.08085338402;
    CURVE_IN_V[292] = 2.537954931;  CURVE_OUT_V[292] = 0.07748304285;
    CURVE_IN_V[293] = 2.546646557;  CURVE_OUT_V[293] = 0.07417852949;
    CURVE_IN_V[294] = 2.555338184;  CURVE_OUT_V[294] = 0.07093957512;
    CURVE_IN_V[295] = 2.56402981;  CURVE_OUT_V[295] = 0.0677659919;
    CURVE_IN_V[296] = 2.572721437;  CURVE_OUT_V[296] = 0.06465767703;
    CURVE_IN_V[297] = 2.581413063;  CURVE_OUT_V[297] = 0.06161461817;
    CURVE_IN_V[298] = 2.59010469;  CURVE_OUT_V[298] = 0.05863689833;
    CURVE_IN_V[299] = 2.598796316;  CURVE_OUT_V[299] = 0.05572470171;
    CURVE_IN_V[300] = 2.607487943;  CURVE_OUT_V[300] = 0.05287831917;
    CURVE_IN_V[301] = 2.616179569;  CURVE_OUT_V[301] = 0.05009815401;
    CURVE_IN_V[302] = 2.624871195;  CURVE_OUT_V[302] = 0.04738472763;
    CURVE_IN_V[303] = 2.633562822;  CURVE_OUT_V[303] = 0.04473868418;
    CURVE_IN_V[304] = 2.642254448;  CURVE_OUT_V[304] = 0.04216079474;
    CURVE_IN_V[305] = 2.650946075;  CURVE_OUT_V[305] = 0.03965196029;
    CURVE_IN_V[306] = 2.659637701;  CURVE_OUT_V[306] = 0.03721321299;
    CURVE_IN_V[307] = 2.668329328;  CURVE_OUT_V[307] = 0.03484571468;
    CURVE_IN_V[308] = 2.677020954;  CURVE_OUT_V[308] = 0.03255075338;
    CURVE_IN_V[309] = 2.685712581;  CURVE_OUT_V[309] = 0.03032973531;
    CURVE_IN_V[310] = 2.694404207;  CURVE_OUT_V[310] = 0.02818417347;
    CURVE_IN_V[311] = 2.703095834;  CURVE_OUT_V[311] = 0.02611567048;
    CURVE_IN_V[312] = 2.71178746;  CURVE_OUT_V[312] = 0.02412589589;
    CURVE_IN_V[313] = 2.720479087;  CURVE_OUT_V[313] = 0.022216557;
    CURVE_IN_V[314] = 2.729170713;  CURVE_OUT_V[314] = 0.02038936284;
    CURVE_IN_V[315] = 2.73786234;  CURVE_OUT_V[315] = 0.01864598043;
    CURVE_IN_V[316] = 2.746553966;  CURVE_OUT_V[316] = 0.01698798401;
    CURVE_IN_V[317] = 2.755245593;  CURVE_OUT_V[317] = 0.01541679735;
    CURVE_IN_V[318] = 2.763937219;  CURVE_OUT_V[318] = 0.0139336304;
    CURVE_IN_V[319] = 2.772628846;  CURVE_OUT_V[319] = 0.01253941099;
    CURVE_IN_V[320] = 2.781320472;  CURVE_OUT_V[320] = 0.01123471568;
    CURVE_IN_V[321] = 2.790012098;  CURVE_OUT_V[321] = 0.01001970031;
    CURVE_IN_V[322] = 2.798703725;  CURVE_OUT_V[322] = 0.008894036037;
    CURVE_IN_V[323] = 2.807395351;  CURVE_OUT_V[323] = 0.007856853411;
    CURVE_IN_V[324] = 2.816086978;  CURVE_OUT_V[324] = 0.006906699739;
    CURVE_IN_V[325] = 2.824778604;  CURVE_OUT_V[325] = 0.006041513041;
    CURVE_IN_V[326] = 2.833470231;  CURVE_OUT_V[326] = 0.005258616732;
    CURVE_IN_V[327] = 2.842161857;  CURVE_OUT_V[327] = 0.004554737286;
    CURVE_IN_V[328] = 2.850853484;  CURVE_OUT_V[328] = 0.003926046135;
    CURVE_IN_V[329] = 2.85954511;  CURVE_OUT_V[329] = 0.003368225176;
    CURVE_IN_V[330] = 2.868236737;  CURVE_OUT_V[330] = 0.002876553402;
    CURVE_IN_V[331] = 2.876928363;  CURVE_OUT_V[331] = 0.002446010248;
    CURVE_IN_V[332] = 2.88561999;  CURVE_OUT_V[332] = 0.002071389914;
    CURVE_IN_V[333] = 2.894311616;  CURVE_OUT_V[333] = 0.001747419658;
    CURVE_IN_V[334] = 2.903003243;  CURVE_OUT_V[334] = 0.001468875034;
    CURVE_IN_V[335] = 2.911694869;  CURVE_OUT_V[335] = 0.001230685258;
    CURVE_IN_V[336] = 2.920386496;  CURVE_OUT_V[336] = 0.001028023138;
    CURVE_IN_V[337] = 2.929078122;  CURVE_OUT_V[337] = 0.0008563758092;
    CURVE_IN_V[338] = 2.937769749;  CURVE_OUT_V[338] = 0.0007115943762;
    CURVE_IN_V[339] = 2.946461375;  CURVE_OUT_V[339] = 0.0005899225316;
    CURVE_IN_V[340] = 2.955153002;  CURVE_OUT_V[340] = 0.0004880060519;
    CURVE_IN_V[341] = 2.963844628;  CURVE_OUT_V[341] = 0.0004028861784;
    CURVE_IN_V[342] = 2.972536254;  CURVE_OUT_V[342] = 0.000331980599;
    CURVE_IN_V[343] = 2.981227881;  CURVE_OUT_V[343] = 0.0002730558913;
    CURVE_IN_V[344] = 2.989919507;  CURVE_OUT_V[344] = 0.0002241949593;
    CURVE_IN_V[345] = 2.998611134;  CURVE_OUT_V[345] = 0.0001837624373;
    CURVE_IN_V[346] = 3.00730276;  CURVE_OUT_V[346] = 0.0001503703091;
    CURVE_IN_V[347] = 3.015994387;  CURVE_OUT_V[347] = 0.000122845298;
    CURVE_IN_V[348] = 3.024686013;  CURVE_OUT_V[348] = 0.000100198948;
    CURVE_IN_V[349] = 3.03337764;  CURVE_OUT_V[349] = 8.160083672e-05;
    CURVE_IN_V[350] = 3.042069266;  CURVE_OUT_V[350] = 6.635502074e-05;
    CURVE_IN_V[351] = 3.050760893;  CURVE_OUT_V[351] = 5.387956681e-05;
    CURVE_IN_V[352] = 3.059452519;  CURVE_OUT_V[352] = 4.368892752e-05;
    CURVE_IN_V[353] = 3.068144146;  CURVE_OUT_V[353] = 3.537884794e-05;
    CURVE_IN_V[354] = 3.076835772;  CURVE_OUT_V[354] = 2.861348707e-05;
    CURVE_IN_V[355] = 3.085527399;  CURVE_OUT_V[355] = 2.311445939e-05;
    CURVE_IN_V[356] = 3.094219025;  CURVE_OUT_V[356] = 1.865152519e-05;
    CURVE_IN_V[357] = 3.102910652;  CURVE_OUT_V[357] = 1.503469771e-05;
    CURVE_IN_V[358] = 3.111602278;  CURVE_OUT_V[358] = 1.210756244e-05;
    CURVE_IN_V[359] = 3.120293905;  CURVE_OUT_V[359] = 9.741633626e-06;
    CURVE_IN_V[360] = 3.128985531;  CURVE_OUT_V[360] = 7.831600147e-06;
    CURVE_IN_V[361] = 3.137677157;  CURVE_OUT_V[361] = 6.291328923e-06;
    CURVE_IN_V[362] = 3.146368784;  CURVE_OUT_V[362] = 5.050516516e-06;
    CURVE_IN_V[363] = 3.15506041;  CURVE_OUT_V[363] = 4.051891335e-06;
    CURVE_IN_V[364] = 3.163752037;  CURVE_OUT_V[364] = 3.248883645e-06;
    CURVE_IN_V[365] = 3.172443663;  CURVE_OUT_V[365] = 2.603690903e-06;
    CURVE_IN_V[366] = 3.18113529;  CURVE_OUT_V[366] = 2.085676538e-06;
    CURVE_IN_V[367] = 3.189826916;  CURVE_OUT_V[367] = 1.670048508e-06;
    CURVE_IN_V[368] = 3.198518543;  CURVE_OUT_V[368] = 1.336771913e-06;
    CURVE_IN_V[369] = 3.207210169;  CURVE_OUT_V[369] = 1.069676693e-06;
    CURVE_IN_V[370] = 3.215901796;  CURVE_OUT_V[370] = 8.557272177e-07;
    CURVE_IN_V[371] = 3.224593422;  CURVE_OUT_V[371] = 6.844258296e-07;
    CURVE_IN_V[372] = 3.233285049;  CURVE_OUT_V[372] = 5.473268939e-07;
    CURVE_IN_V[373] = 3.241976675;  CURVE_OUT_V[373] = 4.376416459e-07;
    CURVE_IN_V[374] = 3.250668302;  CURVE_OUT_V[374] = 3.499174988e-07;
    CURVE_IN_V[375] = 3.259359928;  CURVE_OUT_V[375] = 2.797782147e-07;
    CURVE_IN_V[376] = 3.268051555;  CURVE_OUT_V[376] = 2.237137259e-07;
    CURVE_IN_V[377] = 3.276743181;  CURVE_OUT_V[377] = 1.789103554e-07;
    CURVE_IN_V[378] = 3.285434808;  CURVE_OUT_V[378] = 1.431138555e-07;
    CURVE_IN_V[379] = 3.294126434;  CURVE_OUT_V[379] = 1.145190407e-07;
    CURVE_IN_V[380] = 3.30281806;  CURVE_OUT_V[380] = 9.168095333e-08;
    CURVE_IN_V[381] = 3.311509687;  CURVE_OUT_V[381] = 7.344342974e-08;
    CURVE_IN_V[382] = 3.320201313;  CURVE_OUT_V[382] = 5.888169932e-08;
    CURVE_IN_V[383] = 3.32889294;  CURVE_OUT_V[383] = 4.725630602e-08;
    CURVE_IN_V[384] = 3.337584566;  CURVE_OUT_V[384] = 3.797613698e-08;
    CURVE_IN_V[385] = 3.346276193;  CURVE_OUT_V[385] = 3.056878215e-08;
    CURVE_IN_V[386] = 3.354967819;  CURVE_OUT_V[386] = 2.465678206e-08;
    CURVE_IN_V[387] = 3.363659446;  CURVE_OUT_V[387] = 1.993860316e-08;
    CURVE_IN_V[388] = 3.372351072;  CURVE_OUT_V[388] = 1.617340889e-08;
    CURVE_IN_V[389] = 3.381042699;  CURVE_OUT_V[389] = 1.31688724e-08;
    CURVE_IN_V[390] = 3.389734325;  CURVE_OUT_V[390] = 1.077142798e-08;
    CURVE_IN_V[391] = 3.398425952;  CURVE_OUT_V[391] = 8.858474154e-09;
    CURVE_IN_V[392] = 3.407117578;  CURVE_OUT_V[392] = 7.332141683e-09;
    CURVE_IN_V[393] = 3.415809205;  CURVE_OUT_V[393] = 6.114312533e-09;
    CURVE_IN_V[394] = 3.424500831;  CURVE_OUT_V[394] = 5.142638593e-09;
    CURVE_IN_V[395] = 3.433192458;  CURVE_OUT_V[395] = 4.367363311e-09;
    CURVE_IN_V[396] = 3.441884084;  CURVE_OUT_V[396] = 3.748780749e-09;
    CURVE_IN_V[397] = 3.450575711;  CURVE_OUT_V[397] = 3.255208055e-09;
    CURVE_IN_V[398] = 3.459267337;  CURVE_OUT_V[398] = 2.861364795e-09;
    CURVE_IN_V[399] = 3.467958964;  CURVE_OUT_V[399] = 2.547081348e-09;
    CURVE_IN_V[400] = 3.47665059;  CURVE_OUT_V[400] = 2.29626513e-09;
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
//         (190.7 ps, the longest edge in the table). The DC transfer is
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
