`timescale 1fs/1fs
// inv2: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 193.1 ps rising, 224.3 ps falling), 0.5x..2x.
// Load: C_LOAD_F, default 200 fF measured in the parent netlist (see NOTE 1).
// Supply, ground and body pins are declared but not read (see NOTE 2).

module inv2 #(
  parameter real C_LOAD_F = 2e-13  // F, output load (see NOTE 1)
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
  localparam real V_THRESHOLD = 1.72486216;      // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999948;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 2.09207533e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999741;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.788432;  // V, 10%-90% of the characterized input range, 0.0..3.48554 V

  // Edge timing by input slew (see NOTE 4)
  localparam int  N_SLEW    = 5;                // table entries
  localparam int  N_LEVELS  = 8;                // output steps per edge (see NOTE 5)
  localparam real T_JOIN_S  = 5.608655183e-10;  // s, longest input-event gap read as one ramp (see NOTE 6)
  localparam real T_QUIET_S = 5.205863584e-10;  // s, settle delay for a change that does not cross (see NOTE 7)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Load axis (see NOTE 8)
  localparam int  N_LOAD    = 5;  // table entries

  // Slew x load tables, set by their initializers and never written (see NOTE 9)
  real SLEW_S [0:N_SLEW-1] = '{9.653150518e-11, 1.41738878e-10, 2.08117645e-10, 3.055827362e-10, 4.486924146e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 1e-13, 2e-13, 4e-13, 8e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.588491185e-11, 4.086233071e-11, 4.647175949e-11, 5.272351815e-11, 5.960066153e-11},
    '{7.887247648e-11, 8.970907443e-11, 1.036750664e-10, 1.202657658e-10, 1.393780391e-10},
    '{1.177388167e-10, 1.280078651e-10, 1.437778514e-10, 1.663236815e-10, 1.934135998e-10},
    '{1.960074618e-10, 2.057430191e-10, 2.206298849e-10, 2.434110231e-10, 2.781415206e-10},
    '{3.529901355e-10, 3.623097581e-10, 3.764266713e-10, 3.979007499e-10, 4.306535195e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.439167349e-11, 4.823873634e-11, 5.318319676e-11, 5.910745256e-11, 6.588766162e-11},
    '{1.127181857e-10, 1.192490786e-10, 1.299894863e-10, 1.428680291e-10, 1.58796075e-10},
    '{1.797692629e-10, 1.854961632e-10, 1.950302139e-10, 2.106376586e-10, 2.324461046e-10},
    '{3.14164886e-10, 3.192366522e-10, 3.275327175e-10, 3.41124942e-10, 3.632490383e-10},
    '{5.830543637e-10, 5.876888236e-10, 5.950410141e-10, 6.068453088e-10, 6.25941657e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.474183001e-11, 3.110385563e-11, 3.99827313e-11, 5.196285714e-11, 6.810718474e-11},
    '{5.794596743e-11, 6.241330153e-11, 7.143306696e-11, 8.680014229e-11, 1.08341097e-10},
    '{9.78922731e-11, 9.952840615e-11, 1.04923533e-10, 1.167135311e-10, 1.383954082e-10},
    '{1.813902283e-10, 1.813904637e-10, 1.821309125e-10, 1.876191871e-10, 2.017267951e-10},
    '{3.483863072e-10, 3.483864743e-10, 3.483865838e-10, 3.483873018e-10, 3.519718853e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.034918391e-11, 3.538617924e-11, 4.262707294e-11, 5.344171271e-11, 6.856354103e-11},
    '{9.27663185e-11, 9.556142894e-11, 1.016848751e-10, 1.130323668e-10, 1.306075026e-10},
    '{1.618674134e-10, 1.619096631e-10, 1.649071387e-10, 1.726371367e-10, 1.877618394e-10},
    '{3.006098336e-10, 3.006098206e-10, 3.006101314e-10, 3.023820253e-10, 3.110500277e-10},
    '{5.780948218e-10, 5.780949743e-10, 5.780950495e-10, 5.780955226e-10, 5.781490448e-10}};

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
  localparam real DOMAIN_HI  = 3.48554;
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
    CURVE_IN_V[  0] = 0.0;  CURVE_OUT_V[  0] = 3.29999948;
    CURVE_IN_V[  1] = 0.00871385;  CURVE_OUT_V[  1] = 3.29999936;
    CURVE_IN_V[  2] = 0.0174277;  CURVE_OUT_V[  2] = 3.2999992;
    CURVE_IN_V[  3] = 0.02614155;  CURVE_OUT_V[  3] = 3.29999901;
    CURVE_IN_V[  4] = 0.0348554;  CURVE_OUT_V[  4] = 3.29999877;
    CURVE_IN_V[  5] = 0.04356925;  CURVE_OUT_V[  5] = 3.29999847;
    CURVE_IN_V[  6] = 0.0522831;  CURVE_OUT_V[  6] = 3.2999981;
    CURVE_IN_V[  7] = 0.06099695;  CURVE_OUT_V[  7] = 3.29999765;
    CURVE_IN_V[  8] = 0.0697108;  CURVE_OUT_V[  8] = 3.29999708;
    CURVE_IN_V[  9] = 0.07842465;  CURVE_OUT_V[  9] = 3.29999638;
    CURVE_IN_V[ 10] = 0.0871385;  CURVE_OUT_V[ 10] = 3.29999552;
    CURVE_IN_V[ 11] = 0.09585235;  CURVE_OUT_V[ 11] = 3.29999445;
    CURVE_IN_V[ 12] = 0.1045662;  CURVE_OUT_V[ 12] = 3.29999314;
    CURVE_IN_V[ 13] = 0.11328005;  CURVE_OUT_V[ 13] = 3.29999151;
    CURVE_IN_V[ 14] = 0.1219939;  CURVE_OUT_V[ 14] = 3.29998951;
    CURVE_IN_V[ 15] = 0.13070775;  CURVE_OUT_V[ 15] = 3.29998704;
    CURVE_IN_V[ 16] = 0.1394216;  CURVE_OUT_V[ 16] = 3.29998401;
    CURVE_IN_V[ 17] = 0.14813545;  CURVE_OUT_V[ 17] = 3.29998029;
    CURVE_IN_V[ 18] = 0.1568493;  CURVE_OUT_V[ 18] = 3.29997573;
    CURVE_IN_V[ 19] = 0.16556315;  CURVE_OUT_V[ 19] = 3.29997014;
    CURVE_IN_V[ 20] = 0.174277;  CURVE_OUT_V[ 20] = 3.2999633;
    CURVE_IN_V[ 21] = 0.18299085;  CURVE_OUT_V[ 21] = 3.29995495;
    CURVE_IN_V[ 22] = 0.1917047;  CURVE_OUT_V[ 22] = 3.29994476;
    CURVE_IN_V[ 23] = 0.20041855;  CURVE_OUT_V[ 23] = 3.29993237;
    CURVE_IN_V[ 24] = 0.2091324;  CURVE_OUT_V[ 24] = 3.29991731;
    CURVE_IN_V[ 25] = 0.21784625;  CURVE_OUT_V[ 25] = 3.29989904;
    CURVE_IN_V[ 26] = 0.2265601;  CURVE_OUT_V[ 26] = 3.29987692;
    CURVE_IN_V[ 27] = 0.23527395;  CURVE_OUT_V[ 27] = 3.2998502;
    CURVE_IN_V[ 28] = 0.2439878;  CURVE_OUT_V[ 28] = 3.29981797;
    CURVE_IN_V[ 29] = 0.25270165;  CURVE_OUT_V[ 29] = 3.29977917;
    CURVE_IN_V[ 30] = 0.2614155;  CURVE_OUT_V[ 30] = 3.29973258;
    CURVE_IN_V[ 31] = 0.27012935;  CURVE_OUT_V[ 31] = 3.29967675;
    CURVE_IN_V[ 32] = 0.2788432;  CURVE_OUT_V[ 32] = 3.29960998;
    CURVE_IN_V[ 33] = 0.28755705;  CURVE_OUT_V[ 33] = 3.29953035;
    CURVE_IN_V[ 34] = 0.2962709;  CURVE_OUT_V[ 34] = 3.29943561;
    CURVE_IN_V[ 35] = 0.30498475;  CURVE_OUT_V[ 35] = 3.29932322;
    CURVE_IN_V[ 36] = 0.3136986;  CURVE_OUT_V[ 36] = 3.29919032;
    CURVE_IN_V[ 37] = 0.32241245;  CURVE_OUT_V[ 37] = 3.29903369;
    CURVE_IN_V[ 38] = 0.3311263;  CURVE_OUT_V[ 38] = 3.29884981;
    CURVE_IN_V[ 39] = 0.33984015;  CURVE_OUT_V[ 39] = 3.29863483;
    CURVE_IN_V[ 40] = 0.348554;  CURVE_OUT_V[ 40] = 3.29838464;
    CURVE_IN_V[ 41] = 0.35726785;  CURVE_OUT_V[ 41] = 3.29809492;
    CURVE_IN_V[ 42] = 0.3659817;  CURVE_OUT_V[ 42] = 3.29776121;
    CURVE_IN_V[ 43] = 0.37469555;  CURVE_OUT_V[ 43] = 3.29737902;
    CURVE_IN_V[ 44] = 0.3834094;  CURVE_OUT_V[ 44] = 3.29694391;
    CURVE_IN_V[ 45] = 0.39212325;  CURVE_OUT_V[ 45] = 3.29645165;
    CURVE_IN_V[ 46] = 0.4008371;  CURVE_OUT_V[ 46] = 3.29589828;
    CURVE_IN_V[ 47] = 0.40955095;  CURVE_OUT_V[ 47] = 3.29528029;
    CURVE_IN_V[ 48] = 0.4182648;  CURVE_OUT_V[ 48] = 3.29459464;
    CURVE_IN_V[ 49] = 0.42697865;  CURVE_OUT_V[ 49] = 3.29383889;
    CURVE_IN_V[ 50] = 0.4356925;  CURVE_OUT_V[ 50] = 3.29301123;
    CURVE_IN_V[ 51] = 0.44440635;  CURVE_OUT_V[ 51] = 3.29211052;
    CURVE_IN_V[ 52] = 0.4531202;  CURVE_OUT_V[ 52] = 3.29113627;
    CURVE_IN_V[ 53] = 0.46183405;  CURVE_OUT_V[ 53] = 3.29008862;
    CURVE_IN_V[ 54] = 0.4705479;  CURVE_OUT_V[ 54] = 3.2889683;
    CURVE_IN_V[ 55] = 0.47926175;  CURVE_OUT_V[ 55] = 3.28777655;
    CURVE_IN_V[ 56] = 0.4879756;  CURVE_OUT_V[ 56] = 3.28651505;
    CURVE_IN_V[ 57] = 0.49668945;  CURVE_OUT_V[ 57] = 3.28518584;
    CURVE_IN_V[ 58] = 0.5054033;  CURVE_OUT_V[ 58] = 3.28379123;
    CURVE_IN_V[ 59] = 0.51411715;  CURVE_OUT_V[ 59] = 3.28233371;
    CURVE_IN_V[ 60] = 0.522831;  CURVE_OUT_V[ 60] = 3.2808159;
    CURVE_IN_V[ 61] = 0.53154485;  CURVE_OUT_V[ 61] = 3.27924044;
    CURVE_IN_V[ 62] = 0.5402587;  CURVE_OUT_V[ 62] = 3.27760997;
    CURVE_IN_V[ 63] = 0.54897255;  CURVE_OUT_V[ 63] = 3.27592705;
    CURVE_IN_V[ 64] = 0.5576864;  CURVE_OUT_V[ 64] = 3.27419414;
    CURVE_IN_V[ 65] = 0.56640025;  CURVE_OUT_V[ 65] = 3.27241357;
    CURVE_IN_V[ 66] = 0.5751141;  CURVE_OUT_V[ 66] = 3.27058751;
    CURVE_IN_V[ 67] = 0.58382795;  CURVE_OUT_V[ 67] = 3.26871795;
    CURVE_IN_V[ 68] = 0.5925418;  CURVE_OUT_V[ 68] = 3.26680671;
    CURVE_IN_V[ 69] = 0.60125565;  CURVE_OUT_V[ 69] = 3.26485542;
    CURVE_IN_V[ 70] = 0.6099695;  CURVE_OUT_V[ 70] = 3.26286554;
    CURVE_IN_V[ 71] = 0.61868335;  CURVE_OUT_V[ 71] = 3.26083836;
    CURVE_IN_V[ 72] = 0.6273972;  CURVE_OUT_V[ 72] = 3.25877499;
    CURVE_IN_V[ 73] = 0.63611105;  CURVE_OUT_V[ 73] = 3.2566764;
    CURVE_IN_V[ 74] = 0.6448249;  CURVE_OUT_V[ 74] = 3.2545434;
    CURVE_IN_V[ 75] = 0.65353875;  CURVE_OUT_V[ 75] = 3.25237667;
    CURVE_IN_V[ 76] = 0.6622526;  CURVE_OUT_V[ 76] = 3.25017677;
    CURVE_IN_V[ 77] = 0.67096645;  CURVE_OUT_V[ 77] = 3.24794413;
    CURVE_IN_V[ 78] = 0.6796803;  CURVE_OUT_V[ 78] = 3.24567909;
    CURVE_IN_V[ 79] = 0.68839415;  CURVE_OUT_V[ 79] = 3.24338189;
    CURVE_IN_V[ 80] = 0.697108;  CURVE_OUT_V[ 80] = 3.2410527;
    CURVE_IN_V[ 81] = 0.70582185;  CURVE_OUT_V[ 81] = 3.23869159;
    CURVE_IN_V[ 82] = 0.7145357;  CURVE_OUT_V[ 82] = 3.23629858;
    CURVE_IN_V[ 83] = 0.72324955;  CURVE_OUT_V[ 83] = 3.23387361;
    CURVE_IN_V[ 84] = 0.7319634;  CURVE_OUT_V[ 84] = 3.2314166;
    CURVE_IN_V[ 85] = 0.74067725;  CURVE_OUT_V[ 85] = 3.22892737;
    CURVE_IN_V[ 86] = 0.7493911;  CURVE_OUT_V[ 86] = 3.22640572;
    CURVE_IN_V[ 87] = 0.75810495;  CURVE_OUT_V[ 87] = 3.22385143;
    CURVE_IN_V[ 88] = 0.7668188;  CURVE_OUT_V[ 88] = 3.22126421;
    CURVE_IN_V[ 89] = 0.77553265;  CURVE_OUT_V[ 89] = 3.21864375;
    CURVE_IN_V[ 90] = 0.7842465;  CURVE_OUT_V[ 90] = 3.2159897;
    CURVE_IN_V[ 91] = 0.79296035;  CURVE_OUT_V[ 91] = 3.21330169;
    CURVE_IN_V[ 92] = 0.8016742;  CURVE_OUT_V[ 92] = 3.21057932;
    CURVE_IN_V[ 93] = 0.81038805;  CURVE_OUT_V[ 93] = 3.20782216;
    CURVE_IN_V[ 94] = 0.8191019;  CURVE_OUT_V[ 94] = 3.20502976;
    CURVE_IN_V[ 95] = 0.82781575;  CURVE_OUT_V[ 95] = 3.20220165;
    CURVE_IN_V[ 96] = 0.8365296;  CURVE_OUT_V[ 96] = 3.19933731;
    CURVE_IN_V[ 97] = 0.84524345;  CURVE_OUT_V[ 97] = 3.19643624;
    CURVE_IN_V[ 98] = 0.8539573;  CURVE_OUT_V[ 98] = 3.19349787;
    CURVE_IN_V[ 99] = 0.86267115;  CURVE_OUT_V[ 99] = 3.19052165;
    CURVE_IN_V[100] = 0.871385;  CURVE_OUT_V[100] = 3.18750697;
    CURVE_IN_V[101] = 0.88009885;  CURVE_OUT_V[101] = 3.18445322;
    CURVE_IN_V[102] = 0.8888127;  CURVE_OUT_V[102] = 3.18135977;
    CURVE_IN_V[103] = 0.89752655;  CURVE_OUT_V[103] = 3.17822593;
    CURVE_IN_V[104] = 0.9062404;  CURVE_OUT_V[104] = 3.17505102;
    CURVE_IN_V[105] = 0.91495425;  CURVE_OUT_V[105] = 3.17183431;
    CURVE_IN_V[106] = 0.9236681;  CURVE_OUT_V[106] = 3.16857507;
    CURVE_IN_V[107] = 0.93238195;  CURVE_OUT_V[107] = 3.16527252;
    CURVE_IN_V[108] = 0.9410958;  CURVE_OUT_V[108] = 3.16192584;
    CURVE_IN_V[109] = 0.94980965;  CURVE_OUT_V[109] = 3.15853421;
    CURVE_IN_V[110] = 0.9585235;  CURVE_OUT_V[110] = 3.15509675;
    CURVE_IN_V[111] = 0.96723735;  CURVE_OUT_V[111] = 3.15161255;
    CURVE_IN_V[112] = 0.9759512;  CURVE_OUT_V[112] = 3.14808069;
    CURVE_IN_V[113] = 0.98466505;  CURVE_OUT_V[113] = 3.14450018;
    CURVE_IN_V[114] = 0.9933789;  CURVE_OUT_V[114] = 3.14087;
    CURVE_IN_V[115] = 1.00209275;  CURVE_OUT_V[115] = 3.1371891;
    CURVE_IN_V[116] = 1.0108066;  CURVE_OUT_V[116] = 3.13345638;
    CURVE_IN_V[117] = 1.01952045;  CURVE_OUT_V[117] = 3.12967069;
    CURVE_IN_V[118] = 1.0282343;  CURVE_OUT_V[118] = 3.12583083;
    CURVE_IN_V[119] = 1.03694815;  CURVE_OUT_V[119] = 3.12193556;
    CURVE_IN_V[120] = 1.045662;  CURVE_OUT_V[120] = 3.11798358;
    CURVE_IN_V[121] = 1.05437585;  CURVE_OUT_V[121] = 3.11397353;
    CURVE_IN_V[122] = 1.0630897;  CURVE_OUT_V[122] = 3.10990401;
    CURVE_IN_V[123] = 1.07180355;  CURVE_OUT_V[123] = 3.10577354;
    CURVE_IN_V[124] = 1.0805174;  CURVE_OUT_V[124] = 3.10158058;
    CURVE_IN_V[125] = 1.08923125;  CURVE_OUT_V[125] = 3.09732351;
    CURVE_IN_V[126] = 1.0979451;  CURVE_OUT_V[126] = 3.09300066;
    CURVE_IN_V[127] = 1.10665895;  CURVE_OUT_V[127] = 3.08861025;
    CURVE_IN_V[128] = 1.1153728;  CURVE_OUT_V[128] = 3.08415045;
    CURVE_IN_V[129] = 1.12408665;  CURVE_OUT_V[129] = 3.07961933;
    CURVE_IN_V[130] = 1.1328005;  CURVE_OUT_V[130] = 3.07501486;
    CURVE_IN_V[131] = 1.14151435;  CURVE_OUT_V[131] = 3.07033492;
    CURVE_IN_V[132] = 1.1502282;  CURVE_OUT_V[132] = 3.06557727;
    CURVE_IN_V[133] = 1.15894205;  CURVE_OUT_V[133] = 3.0607396;
    CURVE_IN_V[134] = 1.1676559;  CURVE_OUT_V[134] = 3.05581943;
    CURVE_IN_V[135] = 1.17636975;  CURVE_OUT_V[135] = 3.05081418;
    CURVE_IN_V[136] = 1.1850836;  CURVE_OUT_V[136] = 3.04572114;
    CURVE_IN_V[137] = 1.19379745;  CURVE_OUT_V[137] = 3.04053744;
    CURVE_IN_V[138] = 1.2025113;  CURVE_OUT_V[138] = 3.03526006;
    CURVE_IN_V[139] = 1.21122515;  CURVE_OUT_V[139] = 3.02988582;
    CURVE_IN_V[140] = 1.219939;  CURVE_OUT_V[140] = 3.02441136;
    CURVE_IN_V[141] = 1.22865285;  CURVE_OUT_V[141] = 3.01883313;
    CURVE_IN_V[142] = 1.2373667;  CURVE_OUT_V[142] = 3.01314736;
    CURVE_IN_V[143] = 1.24608055;  CURVE_OUT_V[143] = 3.00735007;
    CURVE_IN_V[144] = 1.2547944;  CURVE_OUT_V[144] = 3.00143704;
    CURVE_IN_V[145] = 1.26350825;  CURVE_OUT_V[145] = 2.99540379;
    CURVE_IN_V[146] = 1.2722221;  CURVE_OUT_V[146] = 2.98924555;
    CURVE_IN_V[147] = 1.28093595;  CURVE_OUT_V[147] = 2.98295724;
    CURVE_IN_V[148] = 1.2896498;  CURVE_OUT_V[148] = 2.97653348;
    CURVE_IN_V[149] = 1.29836365;  CURVE_OUT_V[149] = 2.96996848;
    CURVE_IN_V[150] = 1.3070775;  CURVE_OUT_V[150] = 2.96325609;
    CURVE_IN_V[151] = 1.31579135;  CURVE_OUT_V[151] = 2.9563897;
    CURVE_IN_V[152] = 1.3245052;  CURVE_OUT_V[152] = 2.94936223;
    CURVE_IN_V[153] = 1.33321905;  CURVE_OUT_V[153] = 2.94216609;
    CURVE_IN_V[154] = 1.3419329;  CURVE_OUT_V[154] = 2.93479309;
    CURVE_IN_V[155] = 1.35064675;  CURVE_OUT_V[155] = 2.92723439;
    CURVE_IN_V[156] = 1.3593606;  CURVE_OUT_V[156] = 2.91948048;
    CURVE_IN_V[157] = 1.36807445;  CURVE_OUT_V[157] = 2.91152101;
    CURVE_IN_V[158] = 1.3767883;  CURVE_OUT_V[158] = 2.90334476;
    CURVE_IN_V[159] = 1.38550215;  CURVE_OUT_V[159] = 2.89493953;
    CURVE_IN_V[160] = 1.394216;  CURVE_OUT_V[160] = 2.88629198;
    CURVE_IN_V[161] = 1.40292985;  CURVE_OUT_V[161] = 2.87738754;
    CURVE_IN_V[162] = 1.4116437;  CURVE_OUT_V[162] = 2.86821016;
    CURVE_IN_V[163] = 1.42035755;  CURVE_OUT_V[163] = 2.85874221;
    CURVE_IN_V[164] = 1.4290714;  CURVE_OUT_V[164] = 2.84896415;
    CURVE_IN_V[165] = 1.43778525;  CURVE_OUT_V[165] = 2.83885431;
    CURVE_IN_V[166] = 1.4464991;  CURVE_OUT_V[166] = 2.82838853;
    CURVE_IN_V[167] = 1.45521295;  CURVE_OUT_V[167] = 2.81753972;
    CURVE_IN_V[168] = 1.4639268;  CURVE_OUT_V[168] = 2.80627743;
    CURVE_IN_V[169] = 1.47264065;  CURVE_OUT_V[169] = 2.79456716;
    CURVE_IN_V[170] = 1.4813545;  CURVE_OUT_V[170] = 2.78236963;
    CURVE_IN_V[171] = 1.49006835;  CURVE_OUT_V[171] = 2.76963982;
    CURVE_IN_V[172] = 1.4987822;  CURVE_OUT_V[172] = 2.75632573;
    CURVE_IN_V[173] = 1.50749605;  CURVE_OUT_V[173] = 2.74236685;
    CURVE_IN_V[174] = 1.5162099;  CURVE_OUT_V[174] = 2.72769209;
    CURVE_IN_V[175] = 1.52492375;  CURVE_OUT_V[175] = 2.71221709;
    CURVE_IN_V[176] = 1.5336376;  CURVE_OUT_V[176] = 2.69584067;
    CURVE_IN_V[177] = 1.54235145;  CURVE_OUT_V[177] = 2.67843989;
    CURVE_IN_V[178] = 1.5510653;  CURVE_OUT_V[178] = 2.65986331;
    CURVE_IN_V[179] = 1.55977915;  CURVE_OUT_V[179] = 2.6399215;
    CURVE_IN_V[180] = 1.568493;  CURVE_OUT_V[180] = 2.61837363;
    CURVE_IN_V[181] = 1.57720685;  CURVE_OUT_V[181] = 2.59490842;
    CURVE_IN_V[182] = 1.5859207;  CURVE_OUT_V[182] = 2.56911792;
    CURVE_IN_V[183] = 1.59463455;  CURVE_OUT_V[183] = 2.54046458;
    CURVE_IN_V[184] = 1.6033484;  CURVE_OUT_V[184] = 2.50825298;
    CURVE_IN_V[185] = 1.61206225;  CURVE_OUT_V[185] = 2.4716495;
    CURVE_IN_V[186] = 1.6207761;  CURVE_OUT_V[186] = 2.42984937;
    CURVE_IN_V[187] = 1.62948995;  CURVE_OUT_V[187] = 2.38244647;
    CURVE_IN_V[188] = 1.6382038;  CURVE_OUT_V[188] = 2.32970753;
    CURVE_IN_V[189] = 1.64691765;  CURVE_OUT_V[189] = 2.27234593;
    CURVE_IN_V[190] = 1.6556315;  CURVE_OUT_V[190] = 2.21110997;
    CURVE_IN_V[191] = 1.66434535;  CURVE_OUT_V[191] = 2.14662973;
    CURVE_IN_V[192] = 1.6730592;  CURVE_OUT_V[192] = 2.07944305;
    CURVE_IN_V[193] = 1.68177305;  CURVE_OUT_V[193] = 2.01004128;
    CURVE_IN_V[194] = 1.6904869;  CURVE_OUT_V[194] = 1.9388947;
    CURVE_IN_V[195] = 1.69920075;  CURVE_OUT_V[195] = 1.86646275;
    CURVE_IN_V[196] = 1.7079146;  CURVE_OUT_V[196] = 1.79319747;
    CURVE_IN_V[197] = 1.71662845;  CURVE_OUT_V[197] = 1.71954462;
    CURVE_IN_V[198] = 1.7253423;  CURVE_OUT_V[198] = 1.64594431;
    CURVE_IN_V[199] = 1.73405615;  CURVE_OUT_V[199] = 1.5728313;
    CURVE_IN_V[200] = 1.74277;  CURVE_OUT_V[200] = 1.50063477;
    CURVE_IN_V[201] = 1.75148385;  CURVE_OUT_V[201] = 1.42977683;
    CURVE_IN_V[202] = 1.7601977;  CURVE_OUT_V[202] = 1.36066921;
    CURVE_IN_V[203] = 1.76891155;  CURVE_OUT_V[203] = 1.29370749;
    CURVE_IN_V[204] = 1.7776254;  CURVE_OUT_V[204] = 1.22926261;
    CURVE_IN_V[205] = 1.78633925;  CURVE_OUT_V[205] = 1.16767009;
    CURVE_IN_V[206] = 1.7950531;  CURVE_OUT_V[206] = 1.1092176;
    CURVE_IN_V[207] = 1.80376695;  CURVE_OUT_V[207] = 1.05413268;
    CURVE_IN_V[208] = 1.8124808;  CURVE_OUT_V[208] = 1.00257286;
    CURVE_IN_V[209] = 1.82119465;  CURVE_OUT_V[209] = 0.954620507;
    CURVE_IN_V[210] = 1.8299085;  CURVE_OUT_V[210] = 0.910284125;
    CURVE_IN_V[211] = 1.83862235;  CURVE_OUT_V[211] = 0.869504794;
    CURVE_IN_V[212] = 1.8473362;  CURVE_OUT_V[212] = 0.832161015;
    CURVE_IN_V[213] = 1.85605005;  CURVE_OUT_V[213] = 0.798063755;
    CURVE_IN_V[214] = 1.8647639;  CURVE_OUT_V[214] = 0.766948536;
    CURVE_IN_V[215] = 1.87347775;  CURVE_OUT_V[215] = 0.738488894;
    CURVE_IN_V[216] = 1.8821916;  CURVE_OUT_V[216] = 0.712337166;
    CURVE_IN_V[217] = 1.89090545;  CURVE_OUT_V[217] = 0.688166775;
    CURVE_IN_V[218] = 1.8996193;  CURVE_OUT_V[218] = 0.665694836;
    CURVE_IN_V[219] = 1.90833315;  CURVE_OUT_V[219] = 0.644686161;
    CURVE_IN_V[220] = 1.917047;  CURVE_OUT_V[220] = 0.624948106;
    CURVE_IN_V[221] = 1.92576085;  CURVE_OUT_V[221] = 0.606323015;
    CURVE_IN_V[222] = 1.9344747;  CURVE_OUT_V[222] = 0.588681105;
    CURVE_IN_V[223] = 1.94318855;  CURVE_OUT_V[223] = 0.571914623;
    CURVE_IN_V[224] = 1.9519024;  CURVE_OUT_V[224] = 0.555933267;
    CURVE_IN_V[225] = 1.96061625;  CURVE_OUT_V[225] = 0.540660652;
    CURVE_IN_V[226] = 1.9693301;  CURVE_OUT_V[226] = 0.526031592;
    CURVE_IN_V[227] = 1.97804395;  CURVE_OUT_V[227] = 0.511990006;
    CURVE_IN_V[228] = 1.9867578;  CURVE_OUT_V[228] = 0.498487279;
    CURVE_IN_V[229] = 1.99547165;  CURVE_OUT_V[229] = 0.485480972;
    CURVE_IN_V[230] = 2.0041855;  CURVE_OUT_V[230] = 0.47293381;
    CURVE_IN_V[231] = 2.01289935;  CURVE_OUT_V[231] = 0.460812855;
    CURVE_IN_V[232] = 2.0216132;  CURVE_OUT_V[232] = 0.449088852;
    CURVE_IN_V[233] = 2.03032705;  CURVE_OUT_V[233] = 0.43773569;
    CURVE_IN_V[234] = 2.0390409;  CURVE_OUT_V[234] = 0.426729954;
    CURVE_IN_V[235] = 2.04775475;  CURVE_OUT_V[235] = 0.416050567;
    CURVE_IN_V[236] = 2.0564686;  CURVE_OUT_V[236] = 0.405678477;
    CURVE_IN_V[237] = 2.06518245;  CURVE_OUT_V[237] = 0.395596406;
    CURVE_IN_V[238] = 2.0738963;  CURVE_OUT_V[238] = 0.385788631;
    CURVE_IN_V[239] = 2.08261015;  CURVE_OUT_V[239] = 0.376240802;
    CURVE_IN_V[240] = 2.091324;  CURVE_OUT_V[240] = 0.366939782;
    CURVE_IN_V[241] = 2.10003785;  CURVE_OUT_V[241] = 0.357873517;
    CURVE_IN_V[242] = 2.1087517;  CURVE_OUT_V[242] = 0.349030915;
    CURVE_IN_V[243] = 2.11746555;  CURVE_OUT_V[243] = 0.340401747;
    CURVE_IN_V[244] = 2.1261794;  CURVE_OUT_V[244] = 0.33197656;
    CURVE_IN_V[245] = 2.13489325;  CURVE_OUT_V[245] = 0.323746602;
    CURVE_IN_V[246] = 2.1436071;  CURVE_OUT_V[246] = 0.315703749;
    CURVE_IN_V[247] = 2.15232095;  CURVE_OUT_V[247] = 0.307840452;
    CURVE_IN_V[248] = 2.1610348;  CURVE_OUT_V[248] = 0.300149683;
    CURVE_IN_V[249] = 2.16974865;  CURVE_OUT_V[249] = 0.292624886;
    CURVE_IN_V[250] = 2.1784625;  CURVE_OUT_V[250] = 0.28525994;
    CURVE_IN_V[251] = 2.18717635;  CURVE_OUT_V[251] = 0.278049119;
    CURVE_IN_V[252] = 2.1958902;  CURVE_OUT_V[252] = 0.270987061;
    CURVE_IN_V[253] = 2.20460405;  CURVE_OUT_V[253] = 0.264068738;
    CURVE_IN_V[254] = 2.2133179;  CURVE_OUT_V[254] = 0.257289431;
    CURVE_IN_V[255] = 2.22203175;  CURVE_OUT_V[255] = 0.250644704;
    CURVE_IN_V[256] = 2.2307456;  CURVE_OUT_V[256] = 0.244130383;
    CURVE_IN_V[257] = 2.23945945;  CURVE_OUT_V[257] = 0.237742538;
    CURVE_IN_V[258] = 2.2481733;  CURVE_OUT_V[258] = 0.231477467;
    CURVE_IN_V[259] = 2.25688715;  CURVE_OUT_V[259] = 0.225331676;
    CURVE_IN_V[260] = 2.265601;  CURVE_OUT_V[260] = 0.219301867;
    CURVE_IN_V[261] = 2.27431485;  CURVE_OUT_V[261] = 0.213384925;
    CURVE_IN_V[262] = 2.2830287;  CURVE_OUT_V[262] = 0.20757791;
    CURVE_IN_V[263] = 2.29174255;  CURVE_OUT_V[263] = 0.201878041;
    CURVE_IN_V[264] = 2.3004564;  CURVE_OUT_V[264] = 0.196282692;
    CURVE_IN_V[265] = 2.30917025;  CURVE_OUT_V[265] = 0.190789384;
    CURVE_IN_V[266] = 2.3178841;  CURVE_OUT_V[266] = 0.185395782;
    CURVE_IN_V[267] = 2.32659795;  CURVE_OUT_V[267] = 0.180099696;
    CURVE_IN_V[268] = 2.3353118;  CURVE_OUT_V[268] = 0.174899086;
    CURVE_IN_V[269] = 2.34402565;  CURVE_OUT_V[269] = 0.169792081;
    CURVE_IN_V[270] = 2.3527395;  CURVE_OUT_V[270] = 0.164777022;
    CURVE_IN_V[271] = 2.36145335;  CURVE_OUT_V[271] = 0.159852548;
    CURVE_IN_V[272] = 2.3701672;  CURVE_OUT_V[272] = 0.155017739;
    CURVE_IN_V[273] = 2.37888105;  CURVE_OUT_V[273] = 0.150272297;
    CURVE_IN_V[274] = 2.3875949;  CURVE_OUT_V[274] = 0.145616364;
    CURVE_IN_V[275] = 2.39630875;  CURVE_OUT_V[275] = 0.141049326;
    CURVE_IN_V[276] = 2.4050226;  CURVE_OUT_V[276] = 0.136568643;
    CURVE_IN_V[277] = 2.41373645;  CURVE_OUT_V[277] = 0.132170796;
    CURVE_IN_V[278] = 2.4224503;  CURVE_OUT_V[278] = 0.127852737;
    CURVE_IN_V[279] = 2.43116415;  CURVE_OUT_V[279] = 0.123612193;
    CURVE_IN_V[280] = 2.439878;  CURVE_OUT_V[280] = 0.119447433;
    CURVE_IN_V[281] = 2.44859185;  CURVE_OUT_V[281] = 0.115357057;
    CURVE_IN_V[282] = 2.4573057;  CURVE_OUT_V[282] = 0.111339868;
    CURVE_IN_V[283] = 2.46601955;  CURVE_OUT_V[283] = 0.107394807;
    CURVE_IN_V[284] = 2.4747334;  CURVE_OUT_V[284] = 0.103520918;
    CURVE_IN_V[285] = 2.48344725;  CURVE_OUT_V[285] = 0.0997173352;
    CURVE_IN_V[286] = 2.4921611;  CURVE_OUT_V[286] = 0.0959832662;
    CURVE_IN_V[287] = 2.50087495;  CURVE_OUT_V[287] = 0.0923179912;
    CURVE_IN_V[288] = 2.5095888;  CURVE_OUT_V[288] = 0.0887208596;
    CURVE_IN_V[289] = 2.51830265;  CURVE_OUT_V[289] = 0.0851912895;
    CURVE_IN_V[290] = 2.5270165;  CURVE_OUT_V[290] = 0.081728768;
    CURVE_IN_V[291] = 2.53573035;  CURVE_OUT_V[291] = 0.0783328536;
    CURVE_IN_V[292] = 2.5444442;  CURVE_OUT_V[292] = 0.0750031783;
    CURVE_IN_V[293] = 2.55315805;  CURVE_OUT_V[293] = 0.0717394508;
    CURVE_IN_V[294] = 2.5618719;  CURVE_OUT_V[294] = 0.0685414605;
    CURVE_IN_V[295] = 2.57058575;  CURVE_OUT_V[295] = 0.0654090817;
    CURVE_IN_V[296] = 2.5792996;  CURVE_OUT_V[296] = 0.0623422787;
    CURVE_IN_V[297] = 2.58801345;  CURVE_OUT_V[297] = 0.0593411106;
    CURVE_IN_V[298] = 2.5967273;  CURVE_OUT_V[298] = 0.0564057376;
    CURVE_IN_V[299] = 2.60544115;  CURVE_OUT_V[299] = 0.0535364261;
    CURVE_IN_V[300] = 2.614155;  CURVE_OUT_V[300] = 0.0507335551;
    CURVE_IN_V[301] = 2.62286885;  CURVE_OUT_V[301] = 0.0479976212;
    CURVE_IN_V[302] = 2.6315827;  CURVE_OUT_V[302] = 0.0453292443;
    CURVE_IN_V[303] = 2.64029655;  CURVE_OUT_V[303] = 0.042729172;
    CURVE_IN_V[304] = 2.6490104;  CURVE_OUT_V[304] = 0.0401982823;
    CURVE_IN_V[305] = 2.65772425;  CURVE_OUT_V[305] = 0.0377375862;
    CURVE_IN_V[306] = 2.6664381;  CURVE_OUT_V[306] = 0.0353482263;
    CURVE_IN_V[307] = 2.67515195;  CURVE_OUT_V[307] = 0.0330314741;
    CURVE_IN_V[308] = 2.6838658;  CURVE_OUT_V[308] = 0.0307887232;
    CURVE_IN_V[309] = 2.69257965;  CURVE_OUT_V[309] = 0.028621478;
    CURVE_IN_V[310] = 2.7012935;  CURVE_OUT_V[310] = 0.0265313384;
    CURVE_IN_V[311] = 2.71000735;  CURVE_OUT_V[311] = 0.0245199776;
    CURVE_IN_V[312] = 2.7187212;  CURVE_OUT_V[312] = 0.0225891141;
    CURVE_IN_V[313] = 2.72743505;  CURVE_OUT_V[313] = 0.0207404769;
    CURVE_IN_V[314] = 2.7361489;  CURVE_OUT_V[314] = 0.0189757622;
    CURVE_IN_V[315] = 2.74486275;  CURVE_OUT_V[315] = 0.0172965843;
    CURVE_IN_V[316] = 2.7535766;  CURVE_OUT_V[316] = 0.0157044173;
    CURVE_IN_V[317] = 2.76229045;  CURVE_OUT_V[317] = 0.0142005326;
    CURVE_IN_V[318] = 2.7710043;  CURVE_OUT_V[318] = 0.0127859299;
    CURVE_IN_V[319] = 2.77971815;  CURVE_OUT_V[319] = 0.011461267;
    CURVE_IN_V[320] = 2.788432;  CURVE_OUT_V[320] = 0.010226789;
    CURVE_IN_V[321] = 2.79714585;  CURVE_OUT_V[321] = 0.00908226171;
    CURVE_IN_V[322] = 2.8058597;  CURVE_OUT_V[322] = 0.00802691311;
    CURVE_IN_V[323] = 2.81457355;  CURVE_OUT_V[323] = 0.00705938697;
    CURVE_IN_V[324] = 2.8232874;  CURVE_OUT_V[324] = 0.00617771309;
    CURVE_IN_V[325] = 2.83200125;  CURVE_OUT_V[325] = 0.00537929781;
    CURVE_IN_V[326] = 2.8407151;  CURVE_OUT_V[326] = 0.00466093779;
    CURVE_IN_V[327] = 2.84942895;  CURVE_OUT_V[327] = 0.00401885847;
    CURVE_IN_V[328] = 2.8581428;  CURVE_OUT_V[328] = 0.00344877674;
    CURVE_IN_V[329] = 2.86685665;  CURVE_OUT_V[329] = 0.00294598586;
    CURVE_IN_V[330] = 2.8755705;  CURVE_OUT_V[330] = 0.00250545828;
    CURVE_IN_V[331] = 2.88428435;  CURVE_OUT_V[331] = 0.00212196062;
    CURVE_IN_V[332] = 2.8929982;  CURVE_OUT_V[332] = 0.00179017389;
    CURVE_IN_V[333] = 2.90171205;  CURVE_OUT_V[333] = 0.00150481162;
    CURVE_IN_V[334] = 2.9104259;  CURVE_OUT_V[334] = 0.0012607288;
    CURVE_IN_V[335] = 2.91913975;  CURVE_OUT_V[335] = 0.00105301586;
    CURVE_IN_V[336] = 2.9278536;  CURVE_OUT_V[336] = 0.000877073347;
    CURVE_IN_V[337] = 2.93656745;  CURVE_OUT_V[337] = 0.000728665202;
    CURVE_IN_V[338] = 2.9452813;  CURVE_OUT_V[338] = 0.000603950501;
    CURVE_IN_V[339] = 2.95399515;  CURVE_OUT_V[339] = 0.000499495316;
    CURVE_IN_V[340] = 2.962709;  CURVE_OUT_V[340] = 0.000412267718;
    CURVE_IN_V[341] = 2.97142285;  CURVE_OUT_V[341] = 0.000339619681;
    CURVE_IN_V[342] = 2.9801367;  CURVE_OUT_V[342] = 0.000279259835;
    CURVE_IN_V[343] = 2.98885055;  CURVE_OUT_V[343] = 0.000229220761;
    CURVE_IN_V[344] = 2.9975644;  CURVE_OUT_V[344] = 0.000187823932;
    CURVE_IN_V[345] = 3.00627825;  CURVE_OUT_V[345] = 0.000153644676;
    CURVE_IN_V[346] = 3.0149921;  CURVE_OUT_V[346] = 0.000125478825;
    CURVE_IN_V[347] = 3.02370595;  CURVE_OUT_V[347] = 0.000102312046;
    CURVE_IN_V[348] = 3.0324198;  CURVE_OUT_V[348] = 8.32923462e-05;
    CURVE_IN_V[349] = 3.04113365;  CURVE_OUT_V[349] = 6.77058579e-05;
    CURVE_IN_V[350] = 3.0498475;  CURVE_OUT_V[350] = 5.49558062e-05;
    CURVE_IN_V[351] = 3.05856135;  CURVE_OUT_V[351] = 4.45443856e-05;
    CURVE_IN_V[352] = 3.0672752;  CURVE_OUT_V[352] = 3.60572419e-05;
    CURVE_IN_V[353] = 3.07598905;  CURVE_OUT_V[353] = 2.9150236e-05;
    CURVE_IN_V[354] = 3.0847029;  CURVE_OUT_V[354] = 2.35381811e-05;
    CURVE_IN_V[355] = 3.09341675;  CURVE_OUT_V[355] = 1.89852793e-05;
    CURVE_IN_V[356] = 3.1021306;  CURVE_OUT_V[356] = 1.5297014e-05;
    CURVE_IN_V[357] = 3.11084445;  CURVE_OUT_V[357] = 1.23132899e-05;
    CURVE_IN_V[358] = 3.1195583;  CURVE_OUT_V[358] = 9.90263967e-06;
    CURVE_IN_V[359] = 3.12827215;  CURVE_OUT_V[359] = 7.95734403e-06;
    CURVE_IN_V[360] = 3.136986;  CURVE_OUT_V[360] = 6.38933101e-06;
    CURVE_IN_V[361] = 3.14569985;  CURVE_OUT_V[361] = 5.12674068e-06;
    CURVE_IN_V[362] = 3.1544137;  CURVE_OUT_V[362] = 4.11105561e-06;
    CURVE_IN_V[363] = 3.16312755;  CURVE_OUT_V[363] = 3.29471167e-06;
    CURVE_IN_V[364] = 3.1718414;  CURVE_OUT_V[364] = 2.63911485e-06;
    CURVE_IN_V[365] = 3.18055525;  CURVE_OUT_V[365] = 2.11300025e-06;
    CURVE_IN_V[366] = 3.1892691;  CURVE_OUT_V[366] = 1.69107828e-06;
    CURVE_IN_V[367] = 3.19798295;  CURVE_OUT_V[367] = 1.35292102e-06;
    CURVE_IN_V[368] = 3.2066968;  CURVE_OUT_V[368] = 1.08204867e-06;
    CURVE_IN_V[369] = 3.21541065;  CURVE_OUT_V[369] = 8.65182027e-07;
    CURVE_IN_V[370] = 3.2241245;  CURVE_OUT_V[370] = 6.91632312e-07;
    CURVE_IN_V[371] = 3.23283835;  CURVE_OUT_V[371] = 5.52804241e-07;
    CURVE_IN_V[372] = 3.2415522;  CURVE_OUT_V[372] = 4.41792101e-07;
    CURVE_IN_V[373] = 3.25026605;  CURVE_OUT_V[373] = 3.53052092e-07;
    CURVE_IN_V[374] = 3.2589799;  CURVE_OUT_V[374] = 2.82136969e-07;
    CURVE_IN_V[375] = 3.26769375;  CURVE_OUT_V[375] = 2.25481493e-07;
    CURVE_IN_V[376] = 3.2764076;  CURVE_OUT_V[376] = 1.80229201e-07;
    CURVE_IN_V[377] = 3.28512145;  CURVE_OUT_V[377] = 1.44092725e-07;
    CURVE_IN_V[378] = 3.2938353;  CURVE_OUT_V[378] = 1.15241288e-07;
    CURVE_IN_V[379] = 3.30254915;  CURVE_OUT_V[379] = 9.22102017e-08;
    CURVE_IN_V[380] = 3.311263;  CURVE_OUT_V[380] = 7.38281153e-08;
    CURVE_IN_V[381] = 3.31997685;  CURVE_OUT_V[381] = 5.91585947e-08;
    CURVE_IN_V[382] = 3.3286907;  CURVE_OUT_V[382] = 4.74532451e-08;
    CURVE_IN_V[383] = 3.33740455;  CURVE_OUT_V[383] = 3.8114118e-08;
    CURVE_IN_V[384] = 3.3461184;  CURVE_OUT_V[384] = 3.06635893e-08;
    CURVE_IN_V[385] = 3.35483225;  CURVE_OUT_V[385] = 2.47202317e-08;
    CURVE_IN_V[386] = 3.3635461;  CURVE_OUT_V[386] = 1.99795013e-08;
    CURVE_IN_V[387] = 3.37225995;  CURVE_OUT_V[387] = 1.6198284e-08;
    CURVE_IN_V[388] = 3.3809738;  CURVE_OUT_V[388] = 1.31825353e-08;
    CURVE_IN_V[389] = 3.38968765;  CURVE_OUT_V[389] = 1.07773991e-08;
    CURVE_IN_V[390] = 3.3984015;  CURVE_OUT_V[390] = 8.85930822e-09;
    CURVE_IN_V[391] = 3.40711535;  CURVE_OUT_V[391] = 7.32967486e-09;
    CURVE_IN_V[392] = 3.4158292;  CURVE_OUT_V[392] = 6.10984746e-09;
    CURVE_IN_V[393] = 3.42454305;  CURVE_OUT_V[393] = 5.13708612e-09;
    CURVE_IN_V[394] = 3.4332569;  CURVE_OUT_V[394] = 4.36134702e-09;
    CURVE_IN_V[395] = 3.44197075;  CURVE_OUT_V[395] = 3.74271633e-09;
    CURVE_IN_V[396] = 3.4506846;  CURVE_OUT_V[396] = 3.24936155e-09;
    CURVE_IN_V[397] = 3.45939845;  CURVE_OUT_V[397] = 2.85589605e-09;
    CURVE_IN_V[398] = 3.4681123;  CURVE_OUT_V[398] = 2.54207659e-09;
    CURVE_IN_V[399] = 3.47682615;  CURVE_OUT_V[399] = 2.29176026e-09;
    CURVE_IN_V[400] = 3.48554;  CURVE_OUT_V[400] = 2.09207533e-09;
    curve_loaded = 1'b1;
  endfunction

endmodule

// NOTES
//
// NOTE 1. Load. The output drives C_LOAD_F farads to ground. Its default, 200
//         fF, is the load on net aout at instance ro_vco/xinv12 of the parent
//         netlist: explicit capacitance 200 fF (cout 200 fF). It was measured
//         in ngspice with those cards alone on the node, the node driven rail
//         to rail and back by a ramp of 208.1 ps 10%-90%, as (charge in on
//         the rise - charge in on the fall) / (2 x swing), which cancels
//         static conduction. Override per instance, e.g. #(.C_LOAD_F(4e-13))
//         for twice the default; 0.0 is the block's own deck with nothing
//         attached.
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
//         (520.6 ps, the longest edge in the table). The DC transfer is
//         therefore the measured one, while an input ramping toward the
//         threshold keeps postponing the update and the output does not move
//         ahead of its delay.
//
// NOTE 8. Load axis. Measured at 0 fF, 100 fF, 200 fF, 400 fF, 800 fF, that
//         is 0, 0.5, 1, 2, 4 times the default: zero is the unloaded deck,
//         and 0.5x to 4x spans a factor of 8 around the default for an
//         instance whose fan-out differs from the one measured. Between
//         points delay and time constant are interpolated linearly in load:
//         predicting each interior point from its neighbours, the worst error
//         is 7.86 ps linear in load and 73 ps linear in log(load). Outside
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
