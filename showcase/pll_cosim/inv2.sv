`timescale 1fs/1fs
// inv2: edge-placement model of a switching stage.
// Method: each output edge is placed by measured propagation delay, indexed by input slew; between edges the output rests on the measured static curve.
// Measured in ngspice on the block's own deck.
// Input slew table: centred on the golden co-simulation's measured input edges (10-90 median 193.5 ps rising, 225 ps falling), 0.5x..2x.
// Load: C_LOAD_F, default 199.8 fF measured in the parent netlist (see NOTE 1).
// Supply, ground and body pins are declared but not read (see NOTE 2).

module inv2 #(
  parameter real C_LOAD_F = 1.998e-13  // F, output load (see NOTE 1)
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
  localparam real V_THRESHOLD = 1.724867177;     // V, input where the static curve crosses V_MID
  localparam real V_HIGH      = 3.29999948;      // V, static curve at the input range end giving the high output
  localparam real V_LOW       = 2.37069707e-09;  // V, static curve at the input range end giving the low output
  localparam real V_MID       = 1.649999741;     // V, (V_HIGH + V_LOW)/2
  localparam bit  INVERTING   = 1'b1;            // a rising input gives a falling output

  // Input slew measure
  localparam real IN_SLEW_SPAN_V = 2.779088;  // V, 10%-90% of the characterized input range, 0.0..3.47386 V

  // Edge timing by input slew (see NOTE 4)
  localparam int  N_SLEW    = 5;                // table entries
  localparam int  N_LEVELS  = 8;                // output steps per edge (see NOTE 5)
  localparam real T_JOIN_S  = 5.624576e-10;     // s, longest input-event gap read as one ramp (see NOTE 6)
  localparam real T_QUIET_S = 5.213812661e-10;  // s, settle delay for a change that does not cross (see NOTE 7)

  // Time and math constants
  localparam real LN2       = 0.6931471806;  // ln(2)
  localparam real FS_PER_S  = 1.0e15;        // the timescale is 1 fs

  // Load axis (see NOTE 8)
  localparam int  N_LOAD    = 5;  // table entries

  // Slew x load tables, set by their initializers and never written (see NOTE 9)
  real SLEW_S [0:N_SLEW-1] = '{9.676140857e-11, 1.420926391e-10, 2.086608533e-10, 3.064152513e-10, 4.4996608e-10};  // s, input 10%-90% time
  real LOAD_F [0:N_LOAD-1] = '{0.0, 9.99e-14, 1.998e-13, 3.996e-13, 7.992e-13};  // F, output load
  // s, delay to a rising output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.595393983e-11, 4.094326571e-11, 4.656522548e-11, 5.282700026e-11, 5.971501751e-11},
    '{7.895899724e-11, 8.987202645e-11, 1.038652111e-10, 1.204979638e-10, 1.396454667e-10},
    '{1.1777549e-10, 1.281182917e-10, 1.440005052e-10, 1.666295379e-10, 1.937944793e-10},
    '{1.959560766e-10, 2.057597011e-10, 2.207527622e-10, 2.436981791e-10, 2.786655721e-10},
    '{3.527743036e-10, 3.621568935e-10, 3.76372078e-10, 3.979986149e-10, 4.309896271e-10}};
  // s, delay to a falling output; one row per LOAD_F entry, one column per SLEW_S entry
  real T_PD_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{4.444083315e-11, 4.830491105e-11, 5.326776197e-11, 5.92084498e-11, 6.599729544e-11},
    '{1.128670863e-10, 1.193750454e-10, 1.301072352e-10, 1.430176187e-10, 1.590055538e-10},
    '{1.800715848e-10, 1.857640251e-10, 1.952628106e-10, 2.108406825e-10, 2.326811639e-10},
    '{3.147869651e-10, 3.198137047e-10, 3.280565349e-10, 3.415910041e-10, 3.636616669e-10},
    '{5.843256224e-10, 5.889072491e-10, 5.961908809e-10, 6.079108715e-10, 6.26910511e-10}};
  // s, rising output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_RISE_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{2.481870809e-11, 3.122181968e-11, 4.014420545e-11, 5.217725976e-11, 6.842120873e-11},
    '{5.795195549e-11, 6.247829947e-11, 7.159348719e-11, 8.704594095e-11, 1.08726807e-10},
    '{9.780883206e-11, 9.950025407e-11, 1.0498119e-10, 1.169087509e-10, 1.387957881e-10},
    '{1.812233009e-10, 1.812233768e-10, 1.820109946e-10, 1.876117907e-10, 2.019198768e-10},
    '{3.480522034e-10, 3.480522851e-10, 3.480526408e-10, 3.480526599e-10, 3.517902251e-10}};
  // s, falling output time constant; one row per LOAD_F entry, one column per SLEW_S entry
  real TAU_FALL_S [0:N_LOAD-1][0:N_SLEW-1] = '{
    '{3.039553192e-11, 3.547107109e-11, 4.276612854e-11, 5.364557841e-11, 6.885541031e-11},
    '{9.293625579e-11, 9.571993958e-11, 1.018398623e-10, 1.132061041e-10, 1.308712353e-10},
    '{1.621606928e-10, 1.621985859e-10, 1.651809135e-10, 1.728998267e-10, 1.880485417e-10},
    '{3.011373587e-10, 3.011375776e-10, 3.011374778e-10, 3.028929072e-10, 3.11535652e-10},
    '{5.790911417e-10, 5.790911194e-10, 5.790913571e-10, 5.790915448e-10, 5.791415298e-10}};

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
  localparam real DOMAIN_HI  = 3.47386;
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
    CURVE_IN_V[  1] = 0.00868465;  CURVE_OUT_V[  1] = 3.29999936;
    CURVE_IN_V[  2] = 0.0173693;  CURVE_OUT_V[  2] = 3.2999992;
    CURVE_IN_V[  3] = 0.02605395;  CURVE_OUT_V[  3] = 3.29999901;
    CURVE_IN_V[  4] = 0.0347386;  CURVE_OUT_V[  4] = 3.29999877;
    CURVE_IN_V[  5] = 0.04342325;  CURVE_OUT_V[  5] = 3.29999848;
    CURVE_IN_V[  6] = 0.0521079;  CURVE_OUT_V[  6] = 3.29999811;
    CURVE_IN_V[  7] = 0.06079255;  CURVE_OUT_V[  7] = 3.29999766;
    CURVE_IN_V[  8] = 0.0694772;  CURVE_OUT_V[  8] = 3.2999971;
    CURVE_IN_V[  9] = 0.07816185;  CURVE_OUT_V[  9] = 3.29999641;
    CURVE_IN_V[ 10] = 0.0868465;  CURVE_OUT_V[ 10] = 3.29999555;
    CURVE_IN_V[ 11] = 0.09553115;  CURVE_OUT_V[ 11] = 3.2999945;
    CURVE_IN_V[ 12] = 0.1042158;  CURVE_OUT_V[ 12] = 3.29999319;
    CURVE_IN_V[ 13] = 0.11290045;  CURVE_OUT_V[ 13] = 3.29999159;
    CURVE_IN_V[ 14] = 0.1215851;  CURVE_OUT_V[ 14] = 3.29998961;
    CURVE_IN_V[ 15] = 0.13026975;  CURVE_OUT_V[ 15] = 3.29998718;
    CURVE_IN_V[ 16] = 0.1389544;  CURVE_OUT_V[ 16] = 3.29998419;
    CURVE_IN_V[ 17] = 0.14763905;  CURVE_OUT_V[ 17] = 3.29998052;
    CURVE_IN_V[ 18] = 0.1563237;  CURVE_OUT_V[ 18] = 3.29997603;
    CURVE_IN_V[ 19] = 0.16500835;  CURVE_OUT_V[ 19] = 3.29997053;
    CURVE_IN_V[ 20] = 0.173693;  CURVE_OUT_V[ 20] = 3.2999638;
    CURVE_IN_V[ 21] = 0.18237765;  CURVE_OUT_V[ 21] = 3.29995559;
    CURVE_IN_V[ 22] = 0.1910623;  CURVE_OUT_V[ 22] = 3.29994558;
    CURVE_IN_V[ 23] = 0.19974695;  CURVE_OUT_V[ 23] = 3.29993341;
    CURVE_IN_V[ 24] = 0.2084316;  CURVE_OUT_V[ 24] = 3.29991863;
    CURVE_IN_V[ 25] = 0.21711625;  CURVE_OUT_V[ 25] = 3.29990071;
    CURVE_IN_V[ 26] = 0.2258009;  CURVE_OUT_V[ 26] = 3.29987902;
    CURVE_IN_V[ 27] = 0.23448555;  CURVE_OUT_V[ 27] = 3.29985283;
    CURVE_IN_V[ 28] = 0.2431702;  CURVE_OUT_V[ 28] = 3.29982125;
    CURVE_IN_V[ 29] = 0.25185485;  CURVE_OUT_V[ 29] = 3.29978326;
    CURVE_IN_V[ 30] = 0.2605395;  CURVE_OUT_V[ 30] = 3.29973766;
    CURVE_IN_V[ 31] = 0.26922415;  CURVE_OUT_V[ 31] = 3.29968302;
    CURVE_IN_V[ 32] = 0.2779088;  CURVE_OUT_V[ 32] = 3.29961772;
    CURVE_IN_V[ 33] = 0.28659345;  CURVE_OUT_V[ 33] = 3.29953985;
    CURVE_IN_V[ 34] = 0.2952781;  CURVE_OUT_V[ 34] = 3.29944724;
    CURVE_IN_V[ 35] = 0.30396275;  CURVE_OUT_V[ 35] = 3.29933741;
    CURVE_IN_V[ 36] = 0.3126474;  CURVE_OUT_V[ 36] = 3.29920754;
    CURVE_IN_V[ 37] = 0.32133205;  CURVE_OUT_V[ 37] = 3.29905452;
    CURVE_IN_V[ 38] = 0.3300167;  CURVE_OUT_V[ 38] = 3.29887487;
    CURVE_IN_V[ 39] = 0.33870135;  CURVE_OUT_V[ 39] = 3.29866484;
    CURVE_IN_V[ 40] = 0.347386;  CURVE_OUT_V[ 40] = 3.29842038;
    CURVE_IN_V[ 41] = 0.35607065;  CURVE_OUT_V[ 41] = 3.29813723;
    CURVE_IN_V[ 42] = 0.3647553;  CURVE_OUT_V[ 42] = 3.29781101;
    CURVE_IN_V[ 43] = 0.37343995;  CURVE_OUT_V[ 43] = 3.29743725;
    CURVE_IN_V[ 44] = 0.3821246;  CURVE_OUT_V[ 44] = 3.29701156;
    CURVE_IN_V[ 45] = 0.39080925;  CURVE_OUT_V[ 45] = 3.2965297;
    CURVE_IN_V[ 46] = 0.3994939;  CURVE_OUT_V[ 46] = 3.29598771;
    CURVE_IN_V[ 47] = 0.40817855;  CURVE_OUT_V[ 47] = 3.29538204;
    CURVE_IN_V[ 48] = 0.4168632;  CURVE_OUT_V[ 48] = 3.2947096;
    CURVE_IN_V[ 49] = 0.42554785;  CURVE_OUT_V[ 49] = 3.29396788;
    CURVE_IN_V[ 50] = 0.4342325;  CURVE_OUT_V[ 50] = 3.29315498;
    CURVE_IN_V[ 51] = 0.44291715;  CURVE_OUT_V[ 51] = 3.29226966;
    CURVE_IN_V[ 52] = 0.4516018;  CURVE_OUT_V[ 52] = 3.29131133;
    CURVE_IN_V[ 53] = 0.46028645;  CURVE_OUT_V[ 53] = 3.29028002;
    CURVE_IN_V[ 54] = 0.4689711;  CURVE_OUT_V[ 54] = 3.28917636;
    CURVE_IN_V[ 55] = 0.47765575;  CURVE_OUT_V[ 55] = 3.28800149;
    CURVE_IN_V[ 56] = 0.4863404;  CURVE_OUT_V[ 56] = 3.286757;
    CURVE_IN_V[ 57] = 0.49502505;  CURVE_OUT_V[ 57] = 3.28544485;
    CURVE_IN_V[ 58] = 0.5037097;  CURVE_OUT_V[ 58] = 3.28406728;
    CURVE_IN_V[ 59] = 0.51239435;  CURVE_OUT_V[ 59] = 3.28262674;
    CURVE_IN_V[ 60] = 0.521079;  CURVE_OUT_V[ 60] = 3.28112578;
    CURVE_IN_V[ 61] = 0.52976365;  CURVE_OUT_V[ 61] = 3.27956704;
    CURVE_IN_V[ 62] = 0.5384483;  CURVE_OUT_V[ 62] = 3.27795311;
    CURVE_IN_V[ 63] = 0.54713295;  CURVE_OUT_V[ 63] = 3.27628657;
    CURVE_IN_V[ 64] = 0.5558176;  CURVE_OUT_V[ 64] = 3.27456988;
    CURVE_IN_V[ 65] = 0.56450225;  CURVE_OUT_V[ 65] = 3.27280535;
    CURVE_IN_V[ 66] = 0.5731869;  CURVE_OUT_V[ 66] = 3.27099519;
    CURVE_IN_V[ 67] = 0.58187155;  CURVE_OUT_V[ 67] = 3.26914139;
    CURVE_IN_V[ 68] = 0.5905562;  CURVE_OUT_V[ 68] = 3.26724579;
    CURVE_IN_V[ 69] = 0.59924085;  CURVE_OUT_V[ 69] = 3.26531007;
    CURVE_IN_V[ 70] = 0.6079255;  CURVE_OUT_V[ 70] = 3.2633357;
    CURVE_IN_V[ 71] = 0.61661015;  CURVE_OUT_V[ 71] = 3.26132399;
    CURVE_IN_V[ 72] = 0.6252948;  CURVE_OUT_V[ 72] = 3.25927608;
    CURVE_IN_V[ 73] = 0.63397945;  CURVE_OUT_V[ 73] = 3.25719297;
    CURVE_IN_V[ 74] = 0.6426641;  CURVE_OUT_V[ 74] = 3.2550755;
    CURVE_IN_V[ 75] = 0.65134875;  CURVE_OUT_V[ 75] = 3.25292436;
    CURVE_IN_V[ 76] = 0.6600334;  CURVE_OUT_V[ 76] = 3.25074015;
    CURVE_IN_V[ 77] = 0.66871805;  CURVE_OUT_V[ 77] = 3.24852332;
    CURVE_IN_V[ 78] = 0.6774027;  CURVE_OUT_V[ 78] = 3.24627423;
    CURVE_IN_V[ 79] = 0.68608735;  CURVE_OUT_V[ 79] = 3.24399314;
    CURVE_IN_V[ 80] = 0.694772;  CURVE_OUT_V[ 80] = 3.24168024;
    CURVE_IN_V[ 81] = 0.70345665;  CURVE_OUT_V[ 81] = 3.23933562;
    CURVE_IN_V[ 82] = 0.7121413;  CURVE_OUT_V[ 82] = 3.23695931;
    CURVE_IN_V[ 83] = 0.72082595;  CURVE_OUT_V[ 83] = 3.23455129;
    CURVE_IN_V[ 84] = 0.7295106;  CURVE_OUT_V[ 84] = 3.23211145;
    CURVE_IN_V[ 85] = 0.73819525;  CURVE_OUT_V[ 85] = 3.22963967;
    CURVE_IN_V[ 86] = 0.7468799;  CURVE_OUT_V[ 86] = 3.22713576;
    CURVE_IN_V[ 87] = 0.75556455;  CURVE_OUT_V[ 87] = 3.22459949;
    CURVE_IN_V[ 88] = 0.7642492;  CURVE_OUT_V[ 88] = 3.22203059;
    CURVE_IN_V[ 89] = 0.77293385;  CURVE_OUT_V[ 89] = 3.21942877;
    CURVE_IN_V[ 90] = 0.7816185;  CURVE_OUT_V[ 90] = 3.21679369;
    CURVE_IN_V[ 91] = 0.79030315;  CURVE_OUT_V[ 91] = 3.21412499;
    CURVE_IN_V[ 92] = 0.7989878;  CURVE_OUT_V[ 92] = 3.21142229;
    CURVE_IN_V[ 93] = 0.80767245;  CURVE_OUT_V[ 93] = 3.20868517;
    CURVE_IN_V[ 94] = 0.8163571;  CURVE_OUT_V[ 94] = 3.20591318;
    CURVE_IN_V[ 95] = 0.82504175;  CURVE_OUT_V[ 95] = 3.20310587;
    CURVE_IN_V[ 96] = 0.8337264;  CURVE_OUT_V[ 96] = 3.20026274;
    CURVE_IN_V[ 97] = 0.84241105;  CURVE_OUT_V[ 97] = 3.19738328;
    CURVE_IN_V[ 98] = 0.8510957;  CURVE_OUT_V[ 98] = 3.19446697;
    CURVE_IN_V[ 99] = 0.85978035;  CURVE_OUT_V[ 99] = 3.19151324;
    CURVE_IN_V[100] = 0.868465;  CURVE_OUT_V[100] = 3.18852151;
    CURVE_IN_V[101] = 0.87714965;  CURVE_OUT_V[101] = 3.18549118;
    CURVE_IN_V[102] = 0.8858343;  CURVE_OUT_V[102] = 3.18242162;
    CURVE_IN_V[103] = 0.89451895;  CURVE_OUT_V[103] = 3.17931218;
    CURVE_IN_V[104] = 0.9032036;  CURVE_OUT_V[104] = 3.17616219;
    CURVE_IN_V[105] = 0.91188825;  CURVE_OUT_V[105] = 3.17297093;
    CURVE_IN_V[106] = 0.9205729;  CURVE_OUT_V[106] = 3.16973769;
    CURVE_IN_V[107] = 0.92925755;  CURVE_OUT_V[107] = 3.1664617;
    CURVE_IN_V[108] = 0.9379422;  CURVE_OUT_V[108] = 3.16314217;
    CURVE_IN_V[109] = 0.94662685;  CURVE_OUT_V[109] = 3.15977829;
    CURVE_IN_V[110] = 0.9553115;  CURVE_OUT_V[110] = 3.15636921;
    CURVE_IN_V[111] = 0.96399615;  CURVE_OUT_V[111] = 3.15291405;
    CURVE_IN_V[112] = 0.9726808;  CURVE_OUT_V[112] = 3.14941189;
    CURVE_IN_V[113] = 0.98136545;  CURVE_OUT_V[113] = 3.14586177;
    CURVE_IN_V[114] = 0.9900501;  CURVE_OUT_V[114] = 3.1422627;
    CURVE_IN_V[115] = 0.99873475;  CURVE_OUT_V[115] = 3.13861366;
    CURVE_IN_V[116] = 1.0074194;  CURVE_OUT_V[116] = 3.13491357;
    CURVE_IN_V[117] = 1.01610405;  CURVE_OUT_V[117] = 3.13116131;
    CURVE_IN_V[118] = 1.0247887;  CURVE_OUT_V[118] = 3.12735572;
    CURVE_IN_V[119] = 1.03347335;  CURVE_OUT_V[119] = 3.12349559;
    CURVE_IN_V[120] = 1.042158;  CURVE_OUT_V[120] = 3.11957964;
    CURVE_IN_V[121] = 1.05084265;  CURVE_OUT_V[121] = 3.11560657;
    CURVE_IN_V[122] = 1.0595273;  CURVE_OUT_V[122] = 3.111575;
    CURVE_IN_V[123] = 1.06821195;  CURVE_OUT_V[123] = 3.10748349;
    CURVE_IN_V[124] = 1.0768966;  CURVE_OUT_V[124] = 3.10333054;
    CURVE_IN_V[125] = 1.08558125;  CURVE_OUT_V[125] = 3.09911459;
    CURVE_IN_V[126] = 1.0942659;  CURVE_OUT_V[126] = 3.09483401;
    CURVE_IN_V[127] = 1.10295055;  CURVE_OUT_V[127] = 3.09048707;
    CURVE_IN_V[128] = 1.1116352;  CURVE_OUT_V[128] = 3.086072;
    CURVE_IN_V[129] = 1.12031985;  CURVE_OUT_V[129] = 3.08158691;
    CURVE_IN_V[130] = 1.1290045;  CURVE_OUT_V[130] = 3.07702985;
    CURVE_IN_V[131] = 1.13768915;  CURVE_OUT_V[131] = 3.07239875;
    CURVE_IN_V[132] = 1.1463738;  CURVE_OUT_V[132] = 3.06769145;
    CURVE_IN_V[133] = 1.15505845;  CURVE_OUT_V[133] = 3.0629057;
    CURVE_IN_V[134] = 1.1637431;  CURVE_OUT_V[134] = 3.05803911;
    CURVE_IN_V[135] = 1.17242775;  CURVE_OUT_V[135] = 3.05308918;
    CURVE_IN_V[136] = 1.1811124;  CURVE_OUT_V[136] = 3.04805328;
    CURVE_IN_V[137] = 1.18979705;  CURVE_OUT_V[137] = 3.04292864;
    CURVE_IN_V[138] = 1.1984817;  CURVE_OUT_V[138] = 3.03771235;
    CURVE_IN_V[139] = 1.20716635;  CURVE_OUT_V[139] = 3.03240133;
    CURVE_IN_V[140] = 1.215851;  CURVE_OUT_V[140] = 3.02699234;
    CURVE_IN_V[141] = 1.22453565;  CURVE_OUT_V[141] = 3.02148195;
    CURVE_IN_V[142] = 1.2332203;  CURVE_OUT_V[142] = 3.01586653;
    CURVE_IN_V[143] = 1.24190495;  CURVE_OUT_V[143] = 3.01014226;
    CURVE_IN_V[144] = 1.2505896;  CURVE_OUT_V[144] = 3.00430505;
    CURVE_IN_V[145] = 1.25927425;  CURVE_OUT_V[145] = 2.99835061;
    CURVE_IN_V[146] = 1.2679589;  CURVE_OUT_V[146] = 2.99227436;
    CURVE_IN_V[147] = 1.27664355;  CURVE_OUT_V[147] = 2.98607142;
    CURVE_IN_V[148] = 1.2853282;  CURVE_OUT_V[148] = 2.97973661;
    CURVE_IN_V[149] = 1.29401285;  CURVE_OUT_V[149] = 2.9732644;
    CURVE_IN_V[150] = 1.3026975;  CURVE_OUT_V[150] = 2.96664889;
    CURVE_IN_V[151] = 1.31138215;  CURVE_OUT_V[151] = 2.95988376;
    CURVE_IN_V[152] = 1.3200668;  CURVE_OUT_V[152] = 2.95296226;
    CURVE_IN_V[153] = 1.32875145;  CURVE_OUT_V[153] = 2.94587712;
    CURVE_IN_V[154] = 1.3374361;  CURVE_OUT_V[154] = 2.93862055;
    CURVE_IN_V[155] = 1.34612075;  CURVE_OUT_V[155] = 2.93118415;
    CURVE_IN_V[156] = 1.3548054;  CURVE_OUT_V[156] = 2.92355884;
    CURVE_IN_V[157] = 1.36349005;  CURVE_OUT_V[157] = 2.91573481;
    CURVE_IN_V[158] = 1.3721747;  CURVE_OUT_V[158] = 2.90770144;
    CURVE_IN_V[159] = 1.38085935;  CURVE_OUT_V[159] = 2.89944718;
    CURVE_IN_V[160] = 1.389544;  CURVE_OUT_V[160] = 2.89095942;
    CURVE_IN_V[161] = 1.39822865;  CURVE_OUT_V[161] = 2.88222441;
    CURVE_IN_V[162] = 1.4069133;  CURVE_OUT_V[162] = 2.87322708;
    CURVE_IN_V[163] = 1.41559795;  CURVE_OUT_V[163] = 2.86395085;
    CURVE_IN_V[164] = 1.4242826;  CURVE_OUT_V[164] = 2.85437742;
    CURVE_IN_V[165] = 1.43296725;  CURVE_OUT_V[165] = 2.84448656;
    CURVE_IN_V[166] = 1.4416519;  CURVE_OUT_V[166] = 2.83425573;
    CURVE_IN_V[167] = 1.45033655;  CURVE_OUT_V[167] = 2.82365979;
    CURVE_IN_V[168] = 1.4590212;  CURVE_OUT_V[168] = 2.81267051;
    CURVE_IN_V[169] = 1.46770585;  CURVE_OUT_V[169] = 2.80125608;
    CURVE_IN_V[170] = 1.4763905;  CURVE_OUT_V[170] = 2.78938038;
    CURVE_IN_V[171] = 1.48507515;  CURVE_OUT_V[171] = 2.77700221;
    CURVE_IN_V[172] = 1.4937598;  CURVE_OUT_V[172] = 2.76407419;
    CURVE_IN_V[173] = 1.50244445;  CURVE_OUT_V[173] = 2.75054149;
    CURVE_IN_V[174] = 1.5111291;  CURVE_OUT_V[174] = 2.73634005;
    CURVE_IN_V[175] = 1.51981375;  CURVE_OUT_V[175] = 2.72139437;
    CURVE_IN_V[176] = 1.5284984;  CURVE_OUT_V[176] = 2.70561453;
    CURVE_IN_V[177] = 1.53718305;  CURVE_OUT_V[177] = 2.68889216;
    CURVE_IN_V[178] = 1.5458677;  CURVE_OUT_V[178] = 2.67109497;
    CURVE_IN_V[179] = 1.55455235;  CURVE_OUT_V[179] = 2.65205912;
    CURVE_IN_V[180] = 1.563237;  CURVE_OUT_V[180] = 2.63157853;
    CURVE_IN_V[181] = 1.57192165;  CURVE_OUT_V[181] = 2.60938962;
    CURVE_IN_V[182] = 1.5806063;  CURVE_OUT_V[182] = 2.58514997;
    CURVE_IN_V[183] = 1.58929095;  CURVE_OUT_V[183] = 2.55840955;
    CURVE_IN_V[184] = 1.5979756;  CURVE_OUT_V[184] = 2.5285777;
    CURVE_IN_V[185] = 1.60666025;  CURVE_OUT_V[185] = 2.49490568;
    CURVE_IN_V[186] = 1.6153449;  CURVE_OUT_V[186] = 2.45654761;
    CURVE_IN_V[187] = 1.62402955;  CURVE_OUT_V[187] = 2.41280632;
    CURVE_IN_V[188] = 1.6327142;  CURVE_OUT_V[188] = 2.36352071;
    CURVE_IN_V[189] = 1.64139885;  CURVE_OUT_V[189] = 2.30916995;
    CURVE_IN_V[190] = 1.6500835;  CURVE_OUT_V[190] = 2.25051043;
    CURVE_IN_V[191] = 1.65876815;  CURVE_OUT_V[191] = 2.18824373;
    CURVE_IN_V[192] = 1.6674528;  CURVE_OUT_V[192] = 2.12295458;
    CURVE_IN_V[193] = 1.67613745;  CURVE_OUT_V[193] = 2.05515471;
    CURVE_IN_V[194] = 1.6848221;  CURVE_OUT_V[194] = 1.98532124;
    CURVE_IN_V[195] = 1.69350675;  CURVE_OUT_V[195] = 1.91391529;
    CURVE_IN_V[196] = 1.7021914;  CURVE_OUT_V[196] = 1.84138893;
    CURVE_IN_V[197] = 1.71087605;  CURVE_OUT_V[197] = 1.76818745;
    CURVE_IN_V[198] = 1.7195607;  CURVE_OUT_V[198] = 1.69475019;
    CURVE_IN_V[199] = 1.72824535;  CURVE_OUT_V[199] = 1.62151102;
    CURVE_IN_V[200] = 1.73693;  CURVE_OUT_V[200] = 1.54889857;
    CURVE_IN_V[201] = 1.74561465;  CURVE_OUT_V[201] = 1.47733565;
    CURVE_IN_V[202] = 1.7542993;  CURVE_OUT_V[202] = 1.40723725;
    CURVE_IN_V[203] = 1.76298395;  CURVE_OUT_V[203] = 1.33900653;
    CURVE_IN_V[204] = 1.7716686;  CURVE_OUT_V[204] = 1.27302831;
    CURVE_IN_V[205] = 1.78035325;  CURVE_OUT_V[205] = 1.20965994;
    CURVE_IN_V[206] = 1.7890379;  CURVE_OUT_V[206] = 1.14922004;
    CURVE_IN_V[207] = 1.79772255;  CURVE_OUT_V[207] = 1.0919761;
    CURVE_IN_V[208] = 1.8064072;  CURVE_OUT_V[208] = 1.03813293;
    CURVE_IN_V[209] = 1.81509185;  CURVE_OUT_V[209] = 0.987824049;
    CURVE_IN_V[210] = 1.8237765;  CURVE_OUT_V[210] = 0.941108544;
    CURVE_IN_V[211] = 1.83246115;  CURVE_OUT_V[211] = 0.897974157;
    CURVE_IN_V[212] = 1.8411458;  CURVE_OUT_V[212] = 0.858344131;
    CURVE_IN_V[213] = 1.84983045;  CURVE_OUT_V[213] = 0.822079699;
    CURVE_IN_V[214] = 1.8585151;  CURVE_OUT_V[214] = 0.78897257;
    CURVE_IN_V[215] = 1.86719975;  CURVE_OUT_V[215] = 0.758740663;
    CURVE_IN_V[216] = 1.8758844;  CURVE_OUT_V[216] = 0.731050104;
    CURVE_IN_V[217] = 1.88456905;  CURVE_OUT_V[217] = 0.70555894;
    CURVE_IN_V[218] = 1.8932537;  CURVE_OUT_V[218] = 0.681954438;
    CURVE_IN_V[219] = 1.90193835;  CURVE_OUT_V[219] = 0.659969506;
    CURVE_IN_V[220] = 1.910623;  CURVE_OUT_V[220] = 0.639383278;
    CURVE_IN_V[221] = 1.91930765;  CURVE_OUT_V[221] = 0.620014943;
    CURVE_IN_V[222] = 1.9279923;  CURVE_OUT_V[222] = 0.601716266;
    CURVE_IN_V[223] = 1.93667695;  CURVE_OUT_V[223] = 0.584364892;
    CURVE_IN_V[224] = 1.9453616;  CURVE_OUT_V[224] = 0.567858928;
    CURVE_IN_V[225] = 1.95404625;  CURVE_OUT_V[225] = 0.552112733;
    CURVE_IN_V[226] = 1.9627309;  CURVE_OUT_V[226] = 0.537053658;
    CURVE_IN_V[227] = 1.97141555;  CURVE_OUT_V[227] = 0.522619548;
    CURVE_IN_V[228] = 1.9801002;  CURVE_OUT_V[228] = 0.508756799;
    CURVE_IN_V[229] = 1.98878485;  CURVE_OUT_V[229] = 0.49541884;
    CURVE_IN_V[230] = 1.9974695;  CURVE_OUT_V[230] = 0.48256494;
    CURVE_IN_V[231] = 2.00615415;  CURVE_OUT_V[231] = 0.470159254;
    CURVE_IN_V[232] = 2.0148388;  CURVE_OUT_V[232] = 0.458170058;
    CURVE_IN_V[233] = 2.02352345;  CURVE_OUT_V[233] = 0.446569131;
    CURVE_IN_V[234] = 2.0322081;  CURVE_OUT_V[234] = 0.435331246;
    CURVE_IN_V[235] = 2.04089275;  CURVE_OUT_V[235] = 0.424433759;
    CURVE_IN_V[236] = 2.0495774;  CURVE_OUT_V[236] = 0.413856254;
    CURVE_IN_V[237] = 2.05826205;  CURVE_OUT_V[237] = 0.403580261;
    CURVE_IN_V[238] = 2.0669467;  CURVE_OUT_V[238] = 0.393589012;
    CURVE_IN_V[239] = 2.07563135;  CURVE_OUT_V[239] = 0.383867233;
    CURVE_IN_V[240] = 2.084316;  CURVE_OUT_V[240] = 0.37440097;
    CURVE_IN_V[241] = 2.09300065;  CURVE_OUT_V[241] = 0.36517744;
    CURVE_IN_V[242] = 2.1016853;  CURVE_OUT_V[242] = 0.356184902;
    CURVE_IN_V[243] = 2.11036995;  CURVE_OUT_V[243] = 0.347412546;
    CURVE_IN_V[244] = 2.1190546;  CURVE_OUT_V[244] = 0.338850397;
    CURVE_IN_V[245] = 2.12773925;  CURVE_OUT_V[245] = 0.330489228;
    CURVE_IN_V[246] = 2.1364239;  CURVE_OUT_V[246] = 0.322320492;
    CURVE_IN_V[247] = 2.14510855;  CURVE_OUT_V[247] = 0.314336253;
    CURVE_IN_V[248] = 2.1537932;  CURVE_OUT_V[248] = 0.30652913;
    CURVE_IN_V[249] = 2.16247785;  CURVE_OUT_V[249] = 0.298892248;
    CURVE_IN_V[250] = 2.1711625;  CURVE_OUT_V[250] = 0.291419192;
    CURVE_IN_V[251] = 2.17984715;  CURVE_OUT_V[251] = 0.284103968;
    CURVE_IN_V[252] = 2.1885318;  CURVE_OUT_V[252] = 0.276940968;
    CURVE_IN_V[253] = 2.19721645;  CURVE_OUT_V[253] = 0.269924938;
    CURVE_IN_V[254] = 2.2059011;  CURVE_OUT_V[254] = 0.263050948;
    CURVE_IN_V[255] = 2.21458575;  CURVE_OUT_V[255] = 0.256314371;
    CURVE_IN_V[256] = 2.2232704;  CURVE_OUT_V[256] = 0.249710854;
    CURVE_IN_V[257] = 2.23195505;  CURVE_OUT_V[257] = 0.243236301;
    CURVE_IN_V[258] = 2.2406397;  CURVE_OUT_V[258] = 0.236886855;
    CURVE_IN_V[259] = 2.24932435;  CURVE_OUT_V[259] = 0.230658879;
    CURVE_IN_V[260] = 2.258009;  CURVE_OUT_V[260] = 0.224548941;
    CURVE_IN_V[261] = 2.26669365;  CURVE_OUT_V[261] = 0.218553801;
    CURVE_IN_V[262] = 2.2753783;  CURVE_OUT_V[262] = 0.212670398;
    CURVE_IN_V[263] = 2.28406295;  CURVE_OUT_V[263] = 0.206895839;
    CURVE_IN_V[264] = 2.2927476;  CURVE_OUT_V[264] = 0.201227393;
    CURVE_IN_V[265] = 2.30143225;  CURVE_OUT_V[265] = 0.195662475;
    CURVE_IN_V[266] = 2.3101169;  CURVE_OUT_V[266] = 0.19019865;
    CURVE_IN_V[267] = 2.31880155;  CURVE_OUT_V[267] = 0.18483362;
    CURVE_IN_V[268] = 2.3274862;  CURVE_OUT_V[268] = 0.179565233;
    CURVE_IN_V[269] = 2.33617085;  CURVE_OUT_V[269] = 0.174391484;
    CURVE_IN_V[270] = 2.3448555;  CURVE_OUT_V[270] = 0.169310542;
    CURVE_IN_V[271] = 2.35354015;  CURVE_OUT_V[271] = 0.164320788;
    CURVE_IN_V[272] = 2.3622248;  CURVE_OUT_V[272] = 0.159420906;
    CURVE_IN_V[273] = 2.37090945;  CURVE_OUT_V[273] = 0.154610037;
    CURVE_IN_V[274] = 2.3795941;  CURVE_OUT_V[274] = 0.14988794;
    CURVE_IN_V[275] = 2.38827875;  CURVE_OUT_V[275] = 0.145254756;
    CURVE_IN_V[276] = 2.3969634;  CURVE_OUT_V[276] = 0.140709746;
    CURVE_IN_V[277] = 2.40564805;  CURVE_OUT_V[277] = 0.136250263;
    CURVE_IN_V[278] = 2.4143327;  CURVE_OUT_V[278] = 0.131872817;
    CURVE_IN_V[279] = 2.42301735;  CURVE_OUT_V[279] = 0.127574449;
    CURVE_IN_V[280] = 2.431702;  CURVE_OUT_V[280] = 0.12335295;
    CURVE_IN_V[281] = 2.44038665;  CURVE_OUT_V[281] = 0.119206636;
    CURVE_IN_V[282] = 2.4490713;  CURVE_OUT_V[282] = 0.115134133;
    CURVE_IN_V[283] = 2.45775595;  CURVE_OUT_V[283] = 0.111134266;
    CURVE_IN_V[284] = 2.4664406;  CURVE_OUT_V[284] = 0.107205993;
    CURVE_IN_V[285] = 2.47512525;  CURVE_OUT_V[285] = 0.103348373;
    CURVE_IN_V[286] = 2.4838099;  CURVE_OUT_V[286] = 0.099560551;
    CURVE_IN_V[287] = 2.49249455;  CURVE_OUT_V[287] = 0.0958417468;
    CURVE_IN_V[288] = 2.5011792;  CURVE_OUT_V[288] = 0.0921912504;
    CURVE_IN_V[289] = 2.50986385;  CURVE_OUT_V[289] = 0.0886084201;
    CURVE_IN_V[290] = 2.5185485;  CURVE_OUT_V[290] = 0.085092682;
    CURVE_IN_V[291] = 2.52723315;  CURVE_OUT_V[291] = 0.0816435306;
    CURVE_IN_V[292] = 2.5359178;  CURVE_OUT_V[292] = 0.0782605306;
    CURVE_IN_V[293] = 2.54460245;  CURVE_OUT_V[293] = 0.0749433194;
    CURVE_IN_V[294] = 2.5532871;  CURVE_OUT_V[294] = 0.0716916103;
    CURVE_IN_V[295] = 2.56197175;  CURVE_OUT_V[295] = 0.0685051959;
    CURVE_IN_V[296] = 2.5706564;  CURVE_OUT_V[296] = 0.0653839531;
    CURVE_IN_V[297] = 2.57934105;  CURVE_OUT_V[297] = 0.0623278473;
    CURVE_IN_V[298] = 2.5880257;  CURVE_OUT_V[298] = 0.0593369378;
    CURVE_IN_V[299] = 2.59671035;  CURVE_OUT_V[299] = 0.0564113834;
    CURVE_IN_V[300] = 2.605395;  CURVE_OUT_V[300] = 0.0535514479;
    CURVE_IN_V[301] = 2.61407965;  CURVE_OUT_V[301] = 0.0507575059;
    CURVE_IN_V[302] = 2.6227643;  CURVE_OUT_V[302] = 0.0480300483;
    CURVE_IN_V[303] = 2.63144895;  CURVE_OUT_V[303] = 0.0453696875;
    CURVE_IN_V[304] = 2.6401336;  CURVE_OUT_V[304] = 0.0427771618;
    CURVE_IN_V[305] = 2.64881825;  CURVE_OUT_V[305] = 0.0402533383;
    CURVE_IN_V[306] = 2.6575029;  CURVE_OUT_V[306] = 0.0377992151;
    CURVE_IN_V[307] = 2.66618755;  CURVE_OUT_V[307] = 0.0354159203;
    CURVE_IN_V[308] = 2.6748722;  CURVE_OUT_V[308] = 0.0331047093;
    CURVE_IN_V[309] = 2.68355685;  CURVE_OUT_V[309] = 0.0308669581;
    CURVE_IN_V[310] = 2.6922415;  CURVE_OUT_V[310] = 0.0287041528;
    CURVE_IN_V[311] = 2.70092615;  CURVE_OUT_V[311] = 0.0266178739;
    CURVE_IN_V[312] = 2.7096108;  CURVE_OUT_V[312] = 0.0246097755;
    CURVE_IN_V[313] = 2.71829545;  CURVE_OUT_V[313] = 0.0226815576;
    CURVE_IN_V[314] = 2.7269801;  CURVE_OUT_V[314] = 0.0208349323;
    CURVE_IN_V[315] = 2.73566475;  CURVE_OUT_V[315] = 0.0190715817;
    CURVE_IN_V[316] = 2.7443494;  CURVE_OUT_V[316] = 0.0173931096;
    CURVE_IN_V[317] = 2.75303405;  CURVE_OUT_V[317] = 0.0158009851;
    CURVE_IN_V[318] = 2.7617187;  CURVE_OUT_V[318] = 0.0142964808;
    CURVE_IN_V[319] = 2.77040335;  CURVE_OUT_V[319] = 0.0128806059;
    CURVE_IN_V[320] = 2.779088;  CURVE_OUT_V[320] = 0.0115540365;
    CURVE_IN_V[321] = 2.78777265;  CURVE_OUT_V[321] = 0.0103170465;
    CURVE_IN_V[322] = 2.7964573;  CURVE_OUT_V[322] = 0.00916944127;
    CURVE_IN_V[323] = 2.80514195;  CURVE_OUT_V[323] = 0.00811049958;
    CURVE_IN_V[324] = 2.8138266;  CURVE_OUT_V[324] = 0.00713892684;
    CURVE_IN_V[325] = 2.82251125;  CURVE_OUT_V[325] = 0.00625282433;
    CURVE_IN_V[326] = 2.8311959;  CURVE_OUT_V[326] = 0.0054496781;
    CURVE_IN_V[327] = 2.83988055;  CURVE_OUT_V[327] = 0.00472637047;
    CURVE_IN_V[328] = 2.8485652;  CURVE_OUT_V[328] = 0.00407921555;
    CURVE_IN_V[329] = 2.85724985;  CURVE_OUT_V[329] = 0.0035040188;
    CURVE_IN_V[330] = 2.8659345;  CURVE_OUT_V[330] = 0.00299615845;
    CURVE_IN_V[331] = 2.87461915;  CURVE_OUT_V[331] = 0.00255068515;
    CURVE_IN_V[332] = 2.8833038;  CURVE_OUT_V[332] = 0.00216243408;
    CURVE_IN_V[333] = 2.89198845;  CURVE_OUT_V[333] = 0.00182614298;
    CURVE_IN_V[334] = 2.9006731;  CURVE_OUT_V[334] = 0.00153656889;
    CURVE_IN_V[335] = 2.90935775;  CURVE_OUT_V[335] = 0.00128859665;
    CURVE_IN_V[336] = 2.9180424;  CURVE_OUT_V[336] = 0.00107733332;
    CURVE_IN_V[337] = 2.92672705;  CURVE_OUT_V[337] = 0.000898183996;
    CURVE_IN_V[338] = 2.9354117;  CURVE_OUT_V[338] = 0.000746906956;
    CURVE_IN_V[339] = 2.94409635;  CURVE_OUT_V[339] = 0.000619647451;
    CURVE_IN_V[340] = 2.952781;  CURVE_OUT_V[340] = 0.000512951803;
    CURVE_IN_V[341] = 2.96146565;  CURVE_OUT_V[341] = 0.000423764504;
    CURVE_IN_V[342] = 2.9701503;  CURVE_OUT_V[342] = 0.000349411954;
    CURVE_IN_V[343] = 2.97883495;  CURVE_OUT_V[343] = 0.000287576704;
    CURVE_IN_V[344] = 2.9875196;  CURVE_OUT_V[344] = 0.000236265866;
    CURVE_IN_V[345] = 2.99620425;  CURVE_OUT_V[345] = 0.000193776799;
    CURVE_IN_V[346] = 3.0048889;  CURVE_OUT_V[346] = 0.00015866254;
    CURVE_IN_V[347] = 3.01357355;  CURVE_OUT_V[347] = 0.000129698665;
    CURVE_IN_V[348] = 3.0222582;  CURVE_OUT_V[348] = 0.000105852675;
    CURVE_IN_V[349] = 3.03094285;  CURVE_OUT_V[349] = 8.62564319e-05;
    CURVE_IN_V[350] = 3.0396275;  CURVE_OUT_V[350] = 7.01818289e-05;
    CURVE_IN_V[351] = 3.04831215;  CURVE_OUT_V[351] = 5.70195924e-05;
    CURVE_IN_V[352] = 3.0569968;  CURVE_OUT_V[352] = 4.62609935e-05;
    CURVE_IN_V[353] = 3.06568145;  CURVE_OUT_V[353] = 3.74821649e-05;
    CURVE_IN_V[354] = 3.0743661;  CURVE_OUT_V[354] = 3.03307084e-05;
    CURVE_IN_V[355] = 3.08305075;  CURVE_OUT_V[355] = 2.45142898e-05;
    CURVE_IN_V[356] = 3.0917354;  CURVE_OUT_V[356] = 1.9790945e-05;
    CURVE_IN_V[357] = 3.10042005;  CURVE_OUT_V[357] = 1.59608559e-05;
    CURVE_IN_V[358] = 3.1091047;  CURVE_OUT_V[358] = 1.2859384e-05;
    CURVE_IN_V[359] = 3.11778935;  CURVE_OUT_V[359] = 1.03511827e-05;
    CURVE_IN_V[360] = 3.126474;  CURVE_OUT_V[360] = 8.32523184e-06;
    CURVE_IN_V[361] = 3.13515865;  CURVE_OUT_V[361] = 6.69066035e-06;
    CURVE_IN_V[362] = 3.1438433;  CURVE_OUT_V[362] = 5.37324323e-06;
    CURVE_IN_V[363] = 3.15252795;  CURVE_OUT_V[363] = 4.31247125e-06;
    CURVE_IN_V[364] = 3.1612126;  CURVE_OUT_V[364] = 3.45910833e-06;
    CURVE_IN_V[365] = 3.16989725;  CURVE_OUT_V[365] = 2.77316124e-06;
    CURVE_IN_V[366] = 3.1785819;  CURVE_OUT_V[366] = 2.22219759e-06;
    CURVE_IN_V[367] = 3.18726655;  CURVE_OUT_V[367] = 1.77995625e-06;
    CURVE_IN_V[368] = 3.1959512;  CURVE_OUT_V[368] = 1.42520295e-06;
    CURVE_IN_V[369] = 3.20463585;  CURVE_OUT_V[369] = 1.14079019e-06;
    CURVE_IN_V[370] = 3.2133205;  CURVE_OUT_V[370] = 9.12887144e-07;
    CURVE_IN_V[371] = 3.22200515;  CURVE_OUT_V[371] = 7.30350194e-07;
    CURVE_IN_V[372] = 3.2306898;  CURVE_OUT_V[372] = 5.84209749e-07;
    CURVE_IN_V[373] = 3.23937445;  CURVE_OUT_V[373] = 4.67252589e-07;
    CURVE_IN_V[374] = 3.2480591;  CURVE_OUT_V[374] = 3.73682687e-07;
    CURVE_IN_V[375] = 3.25674375;  CURVE_OUT_V[375] = 2.9884622e-07;
    CURVE_IN_V[376] = 3.2654284;  CURVE_OUT_V[376] = 2.39008978e-07;
    CURVE_IN_V[377] = 3.27411305;  CURVE_OUT_V[377] = 1.91176461e-07;
    CURVE_IN_V[378] = 3.2827977;  CURVE_OUT_V[378] = 1.52948655e-07;
    CURVE_IN_V[379] = 3.29148235;  CURVE_OUT_V[379] = 1.22402964e-07;
    CURVE_IN_V[380] = 3.300167;  CURVE_OUT_V[380] = 9.79999161e-08;
    CURVE_IN_V[381] = 3.30885165;  CURVE_OUT_V[381] = 7.8507307e-08;
    CURVE_IN_V[382] = 3.3175363;  CURVE_OUT_V[382] = 6.29392273e-08;
    CURVE_IN_V[383] = 3.32622095;  CURVE_OUT_V[383] = 5.05070816e-08;
    CURVE_IN_V[384] = 3.3349056;  CURVE_OUT_V[384] = 4.0580283e-08;
    CURVE_IN_V[385] = 3.34359025;  CURVE_OUT_V[385] = 3.26547222e-08;
    CURVE_IN_V[386] = 3.3522749;  CURVE_OUT_V[386] = 2.63274923e-08;
    CURVE_IN_V[387] = 3.36095955;  CURVE_OUT_V[387] = 2.1276639e-08;
    CURVE_IN_V[388] = 3.3696442;  CURVE_OUT_V[388] = 1.7244943e-08;
    CURVE_IN_V[389] = 3.37832885;  CURVE_OUT_V[389] = 1.40269367e-08;
    CURVE_IN_V[390] = 3.3870135;  CURVE_OUT_V[390] = 1.14585168e-08;
    CURVE_IN_V[391] = 3.39569815;  CURVE_OUT_V[391] = 9.40863417e-09;
    CURVE_IN_V[392] = 3.4043828;  CURVE_OUT_V[392] = 7.77264789e-09;
    CURVE_IN_V[393] = 3.41306745;  CURVE_OUT_V[393] = 6.46701302e-09;
    CURVE_IN_V[394] = 3.4217521;  CURVE_OUT_V[394] = 5.42503249e-09;
    CURVE_IN_V[395] = 3.43043675;  CURVE_OUT_V[395] = 4.59346528e-09;
    CURVE_IN_V[396] = 3.4391214;  CURVE_OUT_V[396] = 3.92981437e-09;
    CURVE_IN_V[397] = 3.44780605;  CURVE_OUT_V[397] = 3.40015996e-09;
    CURVE_IN_V[398] = 3.4564907;  CURVE_OUT_V[398] = 2.97743148e-09;
    CURVE_IN_V[399] = 3.46517535;  CURVE_OUT_V[399] = 2.640024e-09;
    CURVE_IN_V[400] = 3.47386;  CURVE_OUT_V[400] = 2.37069707e-09;
    curve_loaded = 1'b1;
  endfunction

endmodule

// NOTES
//
// NOTE 1. Load. The output drives C_LOAD_F farads to ground. Its default,
//         199.8 fF, is the load on net aout at instance ro_vco/xinv12 of the
//         parent netlist: explicit capacitance 200 fF (cout 200 fF). It was
//         measured in ngspice with those cards alone on the node, the node
//         driven rail to rail and back by a ramp of 208.7 ps 10%-90%, as
//         (charge in on the rise - charge in on the fall) / (2 x swing),
//         which cancels static conduction. Override per instance, e.g.
//         #(.C_LOAD_F(3.996e-13)) for twice the default; 0.0 is the block's
//         own deck with nothing attached.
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
//         (521.4 ps, the longest edge in the table). The DC transfer is
//         therefore the measured one, while an input ramping toward the
//         threshold keeps postponing the update and the output does not move
//         ahead of its delay.
//
// NOTE 8. Load axis. Measured at 0 fF, 99.9 fF, 199.8 fF, 399.6 fF, 799.2 fF,
//         that is 0, 0.5, 1, 2, 4 times the default: zero is the unloaded
//         deck, and 0.5x to 4x spans a factor of 8 around the default for an
//         instance whose fan-out differs from the one measured. Between
//         points delay and time constant are interpolated linearly in load:
//         predicting each interior point from its neighbours, the worst error
//         is 7.87 ps linear in load and 73.1 ps linear in log(load). Outside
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
