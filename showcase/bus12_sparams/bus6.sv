`timescale 1ps/1fs
// bus6: 12-port S-parameter model (exact PWL recursive convolution on pole-residue form (see NOTE 2); nets s2r_nets_pkg::s2r_ee).
// Time: Norton relaxation coupling step TSTEP = 5 ps (coupling choice) (see NOTE 1).
// source: bus6.s12p (sha256 1ea1d69405bb4032c33e30309cdf2a4337f642b42051e45eba9fe969f6a2ed98)
// model p1 = file port 1
// model p2 = file port 2
// model p3 = file port 3
// model p4 = file port 4
// model p5 = file port 5
// model p6 = file port 6
// model p7 = file port 7
// model p8 = file port 8
// model p9 = file port 9
// model p10 = file port 10
// model p11 = file port 11
// model p12 = file port 12
// verdict, rules 1-4: PASS
// through delay 0.154 ns; 0 Hz point from physics
// nets: s2r_nets_pkg::s2r_ee, from ~/s2r_runs/bus12_sparams/fit/touchstone/s2r_nets_pkg.sv; compile that file first, then s2r_nport_terms.sv for the terminations
module bus6 #(
  parameter real Z = 50.0,       // ohm, reference port impedance
  parameter real TSTEP = 5     // ps, Norton relaxation coupling step (see NOTE 1)
) (inout s2r_nets_pkg::s2r_ee p1, inout s2r_nets_pkg::s2r_ee p2, inout s2r_nets_pkg::s2r_ee p3, inout s2r_nets_pkg::s2r_ee p4, inout s2r_nets_pkg::s2r_ee p5, inout s2r_nets_pkg::s2r_ee p6, inout s2r_nets_pkg::s2r_ee p7, inout s2r_nets_pkg::s2r_ee p8, inout s2r_nets_pkg::s2r_ee p9, inout s2r_nets_pkg::s2r_ee p10, inout s2r_nets_pkg::s2r_ee p11, inout s2r_nets_pkg::s2r_ee p12);
  real p1_dg, p1_dj;  // S, A: this part's own Norton drive
  assign p1 = s2r_nets_pkg::s2r_ee_drive(p1_dg, p1_dj);  // V behind R, or I with R open
  real p2_dg, p2_dj;  // S, A: this part's own Norton drive
  assign p2 = s2r_nets_pkg::s2r_ee_drive(p2_dg, p2_dj);  // V behind R, or I with R open
  real p3_dg, p3_dj;  // S, A: this part's own Norton drive
  assign p3 = s2r_nets_pkg::s2r_ee_drive(p3_dg, p3_dj);  // V behind R, or I with R open
  real p4_dg, p4_dj;  // S, A: this part's own Norton drive
  assign p4 = s2r_nets_pkg::s2r_ee_drive(p4_dg, p4_dj);  // V behind R, or I with R open
  real p5_dg, p5_dj;  // S, A: this part's own Norton drive
  assign p5 = s2r_nets_pkg::s2r_ee_drive(p5_dg, p5_dj);  // V behind R, or I with R open
  real p6_dg, p6_dj;  // S, A: this part's own Norton drive
  assign p6 = s2r_nets_pkg::s2r_ee_drive(p6_dg, p6_dj);  // V behind R, or I with R open
  real p7_dg, p7_dj;  // S, A: this part's own Norton drive
  assign p7 = s2r_nets_pkg::s2r_ee_drive(p7_dg, p7_dj);  // V behind R, or I with R open
  real p8_dg, p8_dj;  // S, A: this part's own Norton drive
  assign p8 = s2r_nets_pkg::s2r_ee_drive(p8_dg, p8_dj);  // V behind R, or I with R open
  real p9_dg, p9_dj;  // S, A: this part's own Norton drive
  assign p9 = s2r_nets_pkg::s2r_ee_drive(p9_dg, p9_dj);  // V behind R, or I with R open
  real p10_dg, p10_dj;  // S, A: this part's own Norton drive
  assign p10 = s2r_nets_pkg::s2r_ee_drive(p10_dg, p10_dj);  // V behind R, or I with R open
  real p11_dg, p11_dj;  // S, A: this part's own Norton drive
  assign p11 = s2r_nets_pkg::s2r_ee_drive(p11_dg, p11_dj);  // V behind R, or I with R open
  real p12_dg, p12_dj;  // S, A: this part's own Norton drive
  assign p12 = s2r_nets_pkg::s2r_ee_drive(p12_dg, p12_dj);  // V behind R, or I with R open
  integer n, k, quiet_n;
  real h0, h1, h2, h3, h4, h5, h6, h7, h8, h9, h10, h11, a0, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, ap0, ap1, ap2, ap3, ap4, ap5, ap6, ap7, ap8, ap9, ap10, ap11, hp0, hp1, hp2, hp3, hp4, hp5, hp6, hp7, hp8, hp9, hp10, hp11, tmp, dw;
  bit step_quiet;
  localparam integer NR = 0, MR = 21;
  real qR_r[0:20], qR_i[0:20];
  real wR0_r[0:20], wR0_i[0:20];
  real wR1_r[0:20], wR1_i[0:20];
  real wR2_r[0:20], wR2_i[0:20];
  real wR3_r[0:20], wR3_i[0:20];
  real wR4_r[0:20], wR4_i[0:20];
  real wR5_r[0:20], wR5_i[0:20];
  real wR6_r[0:20], wR6_i[0:20];
  real wR7_r[0:20], wR7_i[0:20];
  real wR8_r[0:20], wR8_i[0:20];
  real wR9_r[0:20], wR9_i[0:20];
  real wR10_r[0:20], wR10_i[0:20];
  real wR11_r[0:20], wR11_i[0:20];
  real rR0_0_r[0:20], rR0_0_i[0:20];
  localparam real dR0_0 = -8.18581975026927700e-02;
  real rR1_1_r[0:20], rR1_1_i[0:20];
  localparam real dR1_1 = -9.48087277902936593e-02;
  real rR2_2_r[0:20], rR2_2_i[0:20];
  localparam real dR2_2 = -8.72947920839727415e-02;
  real rR3_3_r[0:20], rR3_3_i[0:20];
  localparam real dR3_3 = -8.79958241920531375e-02;
  real rR4_4_r[0:20], rR4_4_i[0:20];
  localparam real dR4_4 = -9.33776876554284485e-02;
  real rR5_5_r[0:20], rR5_5_i[0:20];
  localparam real dR5_5 = -8.21487071194012541e-02;
  real rR6_6_r[0:20], rR6_6_i[0:20];
  localparam real dR6_6 = -8.20691236398703866e-02;
  real rR7_7_r[0:20], rR7_7_i[0:20];
  localparam real dR7_7 = -9.34277118248203198e-02;
  real rR8_8_r[0:20], rR8_8_i[0:20];
  localparam real dR8_8 = -8.82023745868455999e-02;
  real rR9_9_r[0:20], rR9_9_i[0:20];
  localparam real dR9_9 = -8.85021300157355778e-02;
  real rR10_10_r[0:20], rR10_10_i[0:20];
  localparam real dR10_10 = -9.36903989009794796e-02;
  real rR11_11_r[0:20], rR11_11_i[0:20];
  localparam real dR11_11 = -8.18959023521003832e-02;
  localparam integer NX = 1, MX = 29;
  real qX_r[0:28], qX_i[0:28];
  real wX0_r[0:28], wX0_i[0:28];
  real wX1_r[0:28], wX1_i[0:28];
  real wX2_r[0:28], wX2_i[0:28];
  real wX3_r[0:28], wX3_i[0:28];
  real wX4_r[0:28], wX4_i[0:28];
  real wX5_r[0:28], wX5_i[0:28];
  real wX6_r[0:28], wX6_i[0:28];
  real wX7_r[0:28], wX7_i[0:28];
  real wX8_r[0:28], wX8_i[0:28];
  real wX9_r[0:28], wX9_i[0:28];
  real wX10_r[0:28], wX10_i[0:28];
  real wX11_r[0:28], wX11_i[0:28];
  real rX0_1_r[0:28], rX0_1_i[0:28];
  localparam real dX0_1 = 3.43821608197964701e-01;
  real b0_1[0:4095], b1_0[0:4095];
  real s0_1, s1_0;
  real rX0_2_r[0:28], rX0_2_i[0:28];
  localparam real dX0_2 = 6.27572719569096382e-02;
  real b0_2[0:4095], b2_0[0:4095];
  real s0_2, s2_0;
  real rX0_3_r[0:28], rX0_3_i[0:28];
  localparam real dX0_3 = -2.20771392264418193e-02;
  real b0_3[0:4095], b3_0[0:4095];
  real s0_3, s3_0;
  real rX0_4_r[0:28], rX0_4_i[0:28];
  localparam real dX0_4 = -7.78311125221307562e-03;
  real b0_4[0:4095], b4_0[0:4095];
  real s0_4, s4_0;
  real rX0_5_r[0:28], rX0_5_i[0:28];
  localparam real dX0_5 = 1.03760835435525549e-02;
  real b0_5[0:4095], b5_0[0:4095];
  real s0_5, s5_0;
  real rX1_2_r[0:28], rX1_2_i[0:28];
  localparam real dX1_2 = 3.05274432638259319e-01;
  real b1_2[0:4095], b2_1[0:4095];
  real s1_2, s2_1;
  real rX1_3_r[0:28], rX1_3_i[0:28];
  localparam real dX1_3 = 4.69482245544973129e-02;
  real b1_3[0:4095], b3_1[0:4095];
  real s1_3, s3_1;
  real rX1_4_r[0:28], rX1_4_i[0:28];
  localparam real dX1_4 = -7.68188706894998297e-03;
  real b1_4[0:4095], b4_1[0:4095];
  real s1_4, s4_1;
  real rX1_5_r[0:28], rX1_5_i[0:28];
  localparam real dX1_5 = -7.42053861041200909e-03;
  real b1_5[0:4095], b5_1[0:4095];
  real s1_5, s5_1;
  real rX2_3_r[0:28], rX2_3_i[0:28];
  localparam real dX2_3 = 3.21383098542352197e-01;
  real b2_3[0:4095], b3_2[0:4095];
  real s2_3, s3_2;
  real rX2_4_r[0:28], rX2_4_i[0:28];
  localparam real dX2_4 = 4.80509006939565039e-02;
  real b2_4[0:4095], b4_2[0:4095];
  real s2_4, s4_2;
  real rX2_5_r[0:28], rX2_5_i[0:28];
  localparam real dX2_5 = -2.20118581908114869e-02;
  real b2_5[0:4095], b5_2[0:4095];
  real s2_5, s5_2;
  real rX3_4_r[0:28], rX3_4_i[0:28];
  localparam real dX3_4 = 3.04713717361582870e-01;
  real b3_4[0:4095], b4_3[0:4095];
  real s3_4, s4_3;
  real rX3_5_r[0:28], rX3_5_i[0:28];
  localparam real dX3_5 = 6.17263724617461151e-02;
  real b3_5[0:4095], b5_3[0:4095];
  real s3_5, s5_3;
  real rX4_5_r[0:28], rX4_5_i[0:28];
  localparam real dX4_5 = 3.44362716309240036e-01;
  real b4_5[0:4095], b5_4[0:4095];
  real s4_5, s5_4;
  real rX6_7_r[0:28], rX6_7_i[0:28];
  localparam real dX6_7 = 3.44906853443976591e-01;
  real b6_7[0:4095], b7_6[0:4095];
  real s6_7, s7_6;
  real rX6_8_r[0:28], rX6_8_i[0:28];
  localparam real dX6_8 = 6.43069032847540939e-02;
  real b6_8[0:4095], b8_6[0:4095];
  real s6_8, s8_6;
  real rX6_9_r[0:28], rX6_9_i[0:28];
  localparam real dX6_9 = -2.11167336059366433e-02;
  real b6_9[0:4095], b9_6[0:4095];
  real s6_9, s9_6;
  real rX6_10_r[0:28], rX6_10_i[0:28];
  localparam real dX6_10 = -8.14598408866163901e-03;
  real b6_10[0:4095], b10_6[0:4095];
  real s6_10, s10_6;
  real rX6_11_r[0:28], rX6_11_i[0:28];
  localparam real dX6_11 = 1.09734626335821813e-02;
  real b6_11[0:4095], b11_6[0:4095];
  real s6_11, s11_6;
  real rX7_8_r[0:28], rX7_8_i[0:28];
  localparam real dX7_8 = 3.03377428745419453e-01;
  real b7_8[0:4095], b8_7[0:4095];
  real s7_8, s8_7;
  real rX7_9_r[0:28], rX7_9_i[0:28];
  localparam real dX7_9 = 4.60389607858686239e-02;
  real b7_9[0:4095], b9_7[0:4095];
  real s7_9, s9_7;
  real rX7_10_r[0:28], rX7_10_i[0:28];
  localparam real dX7_10 = -8.24160961440670303e-03;
  real b7_10[0:4095], b10_7[0:4095];
  real s7_10, s10_7;
  real rX7_11_r[0:28], rX7_11_i[0:28];
  localparam real dX7_11 = -6.28304916529072010e-03;
  real b7_11[0:4095], b11_7[0:4095];
  real s7_11, s11_7;
  real rX8_9_r[0:28], rX8_9_i[0:28];
  localparam real dX8_9 = 3.22208962432636470e-01;
  real b8_9[0:4095], b9_8[0:4095];
  real s8_9, s9_8;
  real rX8_10_r[0:28], rX8_10_i[0:28];
  localparam real dX8_10 = 4.68473757796733364e-02;
  real b8_10[0:4095], b10_8[0:4095];
  real s8_10, s10_8;
  real rX8_11_r[0:28], rX8_11_i[0:28];
  localparam real dX8_11 = -2.10431119551453341e-02;
  real b8_11[0:4095], b11_8[0:4095];
  real s8_11, s11_8;
  real rX9_10_r[0:28], rX9_10_i[0:28];
  localparam real dX9_10 = 3.05615129368423943e-01;
  real b9_10[0:4095], b10_9[0:4095];
  real s9_10, s10_9;
  real rX9_11_r[0:28], rX9_11_i[0:28];
  localparam real dX9_11 = 6.29500834436974022e-02;
  real b9_11[0:4095], b11_9[0:4095];
  real s9_11, s11_9;
  real rX10_11_r[0:28], rX10_11_i[0:28];
  localparam real dX10_11 = 3.44354043776543162e-01;
  real b10_11[0:4095], b11_10[0:4095];
  real s10_11, s11_10;
  localparam integer NT = 26, MT = 17;
  real qT_r[0:16], qT_i[0:16];
  real wT0_r[0:16], wT0_i[0:16];
  real wT1_r[0:16], wT1_i[0:16];
  real wT2_r[0:16], wT2_i[0:16];
  real wT3_r[0:16], wT3_i[0:16];
  real wT4_r[0:16], wT4_i[0:16];
  real wT5_r[0:16], wT5_i[0:16];
  real wT6_r[0:16], wT6_i[0:16];
  real wT7_r[0:16], wT7_i[0:16];
  real wT8_r[0:16], wT8_i[0:16];
  real wT9_r[0:16], wT9_i[0:16];
  real wT10_r[0:16], wT10_i[0:16];
  real wT11_r[0:16], wT11_i[0:16];
  real rT0_6_r[0:16], rT0_6_i[0:16];
  localparam real dT0_6 = -7.73227299280633551e-03;
  real b0_6[0:4095], b6_0[0:4095];
  real s0_6, s6_0;
  real rT1_7_r[0:16], rT1_7_i[0:16];
  localparam real dT1_7 = -2.89048031806045380e-03;
  real b1_7[0:4095], b7_1[0:4095];
  real s1_7, s7_1;
  real rT2_8_r[0:16], rT2_8_i[0:16];
  localparam real dT2_8 = -3.35776086810183685e-02;
  real b2_8[0:4095], b8_2[0:4095];
  real s2_8, s8_2;
  real rT3_9_r[0:16], rT3_9_i[0:16];
  localparam real dT3_9 = -3.31437181609647302e-02;
  real b3_9[0:4095], b9_3[0:4095];
  real s3_9, s9_3;
  real rT4_10_r[0:16], rT4_10_i[0:16];
  localparam real dT4_10 = -3.56129860694873179e-03;
  real b4_10[0:4095], b10_4[0:4095];
  real s4_10, s10_4;
  real rT5_11_r[0:16], rT5_11_i[0:16];
  localparam real dT5_11 = -7.88680553829512743e-03;
  real b5_11[0:4095], b11_5[0:4095];
  real s5_11, s11_5;
  localparam integer NF = 26, MF = 21;
  real qF_r[0:20], qF_i[0:20];
  real wF0_r[0:20], wF0_i[0:20];
  real wF1_r[0:20], wF1_i[0:20];
  real wF2_r[0:20], wF2_i[0:20];
  real wF3_r[0:20], wF3_i[0:20];
  real wF4_r[0:20], wF4_i[0:20];
  real wF5_r[0:20], wF5_i[0:20];
  real wF6_r[0:20], wF6_i[0:20];
  real wF7_r[0:20], wF7_i[0:20];
  real wF8_r[0:20], wF8_i[0:20];
  real wF9_r[0:20], wF9_i[0:20];
  real wF10_r[0:20], wF10_i[0:20];
  real wF11_r[0:20], wF11_i[0:20];
  real rF0_7_r[0:20], rF0_7_i[0:20];
  localparam real dF0_7 = 1.38182099292955898e-02;
  real b0_7[0:4095], b7_0[0:4095];
  real s0_7, s7_0;
  real rF0_8_r[0:20], rF0_8_i[0:20];
  localparam real dF0_8 = 1.28085968565092509e-02;
  real b0_8[0:4095], b8_0[0:4095];
  real s0_8, s8_0;
  real rF0_9_r[0:20], rF0_9_i[0:20];
  localparam real dF0_9 = 1.14978572780551416e-02;
  real b0_9[0:4095], b9_0[0:4095];
  real s0_9, s9_0;
  real rF0_10_r[0:20], rF0_10_i[0:20];
  localparam real dF0_10 = -2.13810858913286161e-02;
  real b0_10[0:4095], b10_0[0:4095];
  real s0_10, s10_0;
  real rF0_11_r[0:20], rF0_11_i[0:20];
  localparam real dF0_11 = 4.98669066167956032e-03;
  real b0_11[0:4095], b11_0[0:4095];
  real s0_11, s11_0;
  real rF1_6_r[0:20], rF1_6_i[0:20];
  localparam real dF1_6 = 1.01494051877882054e-02;
  real b1_6[0:4095], b6_1[0:4095];
  real s1_6, s6_1;
  real rF1_8_r[0:20], rF1_8_i[0:20];
  localparam real dF1_8 = 3.49559680768271597e-03;
  real b1_8[0:4095], b8_1[0:4095];
  real s1_8, s8_1;
  real rF1_9_r[0:20], rF1_9_i[0:20];
  localparam real dF1_9 = -2.18641848208509376e-02;
  real b1_9[0:4095], b9_1[0:4095];
  real s1_9, s9_1;
  real rF1_10_r[0:20], rF1_10_i[0:20];
  localparam real dF1_10 = 3.68305701086230827e-02;
  real b1_10[0:4095], b10_1[0:4095];
  real s1_10, s10_1;
  real rF1_11_r[0:20], rF1_11_i[0:20];
  localparam real dF1_11 = -2.11594522278185995e-02;
  real b1_11[0:4095], b11_1[0:4095];
  real s1_11, s11_1;
  real rF2_6_r[0:20], rF2_6_i[0:20];
  localparam real dF2_6 = 1.28257585447369184e-02;
  real b2_6[0:4095], b6_2[0:4095];
  real s2_6, s6_2;
  real rF2_7_r[0:20], rF2_7_i[0:20];
  localparam real dF2_7 = 4.47620625145388716e-03;
  real b2_7[0:4095], b7_2[0:4095];
  real s2_7, s7_2;
  real rF2_9_r[0:20], rF2_9_i[0:20];
  localparam real dF2_9 = 2.47696514715245314e-02;
  real b2_9[0:4095], b9_2[0:4095];
  real s2_9, s9_2;
  real rF2_10_r[0:20], rF2_10_i[0:20];
  localparam real dF2_10 = -1.93477867590995181e-02;
  real b2_10[0:4095], b10_2[0:4095];
  real s2_10, s10_2;
  real rF2_11_r[0:20], rF2_11_i[0:20];
  localparam real dF2_11 = 1.01147399335928985e-02;
  real b2_11[0:4095], b11_2[0:4095];
  real s2_11, s11_2;
  real rF3_6_r[0:20], rF3_6_i[0:20];
  localparam real dF3_6 = 1.02722306906712357e-02;
  real b3_6[0:4095], b6_3[0:4095];
  real s3_6, s6_3;
  real rF3_7_r[0:20], rF3_7_i[0:20];
  localparam real dF3_7 = -2.19256390210663260e-02;
  real b3_7[0:4095], b7_3[0:4095];
  real s3_7, s7_3;
  real rF3_8_r[0:20], rF3_8_i[0:20];
  localparam real dF3_8 = 2.91941652714189648e-02;
  real b3_8[0:4095], b8_3[0:4095];
  real s3_8, s8_3;
  real rF3_10_r[0:20], rF3_10_i[0:20];
  localparam real dF3_10 = 2.68025315532059369e-03;
  real b3_10[0:4095], b10_3[0:4095];
  real s3_10, s10_3;
  real rF3_11_r[0:20], rF3_11_i[0:20];
  localparam real dF3_11 = 1.22432896714013591e-02;
  real b3_11[0:4095], b11_3[0:4095];
  real s3_11, s11_3;
  real rF4_6_r[0:20], rF4_6_i[0:20];
  localparam real dF4_6 = -2.32430962331235426e-02;
  real b4_6[0:4095], b6_4[0:4095];
  real s4_6, s6_4;
  real rF4_7_r[0:20], rF4_7_i[0:20];
  localparam real dF4_7 = 3.67858841921841623e-02;
  real b4_7[0:4095], b7_4[0:4095];
  real s4_7, s7_4;
  real rF4_8_r[0:20], rF4_8_i[0:20];
  localparam real dF4_8 = -2.12311749892970143e-02;
  real b4_8[0:4095], b8_4[0:4095];
  real s4_8, s8_4;
  real rF4_9_r[0:20], rF4_9_i[0:20];
  localparam real dF4_9 = 4.32792055265056319e-03;
  real b4_9[0:4095], b9_4[0:4095];
  real s4_9, s9_4;
  real rF4_11_r[0:20], rF4_11_i[0:20];
  localparam real dF4_11 = 1.17380057273536210e-02;
  real b4_11[0:4095], b11_4[0:4095];
  real s4_11, s11_4;
  real rF5_6_r[0:20], rF5_6_i[0:20];
  localparam real dF5_6 = 3.17950706138125927e-03;
  real b5_6[0:4095], b6_5[0:4095];
  real s5_6, s6_5;
  real rF5_7_r[0:20], rF5_7_i[0:20];
  localparam real dF5_7 = -2.34667083573437546e-02;
  real b5_7[0:4095], b7_5[0:4095];
  real s5_7, s7_5;
  real rF5_8_r[0:20], rF5_8_i[0:20];
  localparam real dF5_8 = 1.06340041827812561e-02;
  real b5_8[0:4095], b8_5[0:4095];
  real s5_8, s8_5;
  real rF5_9_r[0:20], rF5_9_i[0:20];
  localparam real dF5_9 = 1.34378812077383114e-02;
  real b5_9[0:4095], b9_5[0:4095];
  real s5_9, s9_5;
  real rF5_10_r[0:20], rF5_10_i[0:20];
  localparam real dF5_10 = 1.37292109307064238e-02;
  real b5_10[0:4095], b10_5[0:4095];
  real s5_10, s10_5;
  // Initialize state and load pole-residue coefficients (see NOTE 4).
  initial begin
    load_coeffs();
    n = 0;
    quiet_n = 0;
    ap0 = 0.0; hp0 = 0.0;
    ap1 = 0.0; hp1 = 0.0;
    ap2 = 0.0; hp2 = 0.0;
    ap3 = 0.0; hp3 = 0.0;
    ap4 = 0.0; hp4 = 0.0;
    ap5 = 0.0; hp5 = 0.0;
    ap6 = 0.0; hp6 = 0.0;
    ap7 = 0.0; hp7 = 0.0;
    ap8 = 0.0; hp8 = 0.0;
    ap9 = 0.0; hp9 = 0.0;
    ap10 = 0.0; hp10 = 0.0;
    ap11 = 0.0; hp11 = 0.0;
    for (k=0;k<21;k=k+1) begin
      wR0_r[k]=0.0; wR0_i[k]=0.0;
      wR1_r[k]=0.0; wR1_i[k]=0.0;
      wR2_r[k]=0.0; wR2_i[k]=0.0;
      wR3_r[k]=0.0; wR3_i[k]=0.0;
      wR4_r[k]=0.0; wR4_i[k]=0.0;
      wR5_r[k]=0.0; wR5_i[k]=0.0;
      wR6_r[k]=0.0; wR6_i[k]=0.0;
      wR7_r[k]=0.0; wR7_i[k]=0.0;
      wR8_r[k]=0.0; wR8_i[k]=0.0;
      wR9_r[k]=0.0; wR9_i[k]=0.0;
      wR10_r[k]=0.0; wR10_i[k]=0.0;
      wR11_r[k]=0.0; wR11_i[k]=0.0;
    end
    for (k=0;k<29;k=k+1) begin
      wX0_r[k]=0.0; wX0_i[k]=0.0;
      wX1_r[k]=0.0; wX1_i[k]=0.0;
      wX2_r[k]=0.0; wX2_i[k]=0.0;
      wX3_r[k]=0.0; wX3_i[k]=0.0;
      wX4_r[k]=0.0; wX4_i[k]=0.0;
      wX5_r[k]=0.0; wX5_i[k]=0.0;
      wX6_r[k]=0.0; wX6_i[k]=0.0;
      wX7_r[k]=0.0; wX7_i[k]=0.0;
      wX8_r[k]=0.0; wX8_i[k]=0.0;
      wX9_r[k]=0.0; wX9_i[k]=0.0;
      wX10_r[k]=0.0; wX10_i[k]=0.0;
      wX11_r[k]=0.0; wX11_i[k]=0.0;
    end
    for (k=0;k<4096;k=k+1) begin b0_1[k]=0.0; b1_0[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b0_2[k]=0.0; b2_0[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b0_3[k]=0.0; b3_0[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b0_4[k]=0.0; b4_0[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b0_5[k]=0.0; b5_0[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b1_2[k]=0.0; b2_1[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b1_3[k]=0.0; b3_1[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b1_4[k]=0.0; b4_1[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b1_5[k]=0.0; b5_1[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b2_3[k]=0.0; b3_2[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b2_4[k]=0.0; b4_2[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b2_5[k]=0.0; b5_2[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b3_4[k]=0.0; b4_3[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b3_5[k]=0.0; b5_3[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b4_5[k]=0.0; b5_4[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b6_7[k]=0.0; b7_6[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b6_8[k]=0.0; b8_6[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b6_9[k]=0.0; b9_6[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b6_10[k]=0.0; b10_6[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b6_11[k]=0.0; b11_6[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b7_8[k]=0.0; b8_7[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b7_9[k]=0.0; b9_7[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b7_10[k]=0.0; b10_7[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b7_11[k]=0.0; b11_7[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b8_9[k]=0.0; b9_8[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b8_10[k]=0.0; b10_8[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b8_11[k]=0.0; b11_8[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b9_10[k]=0.0; b10_9[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b9_11[k]=0.0; b11_9[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b10_11[k]=0.0; b11_10[k]=0.0; end
    for (k=0;k<17;k=k+1) begin
      wT0_r[k]=0.0; wT0_i[k]=0.0;
      wT1_r[k]=0.0; wT1_i[k]=0.0;
      wT2_r[k]=0.0; wT2_i[k]=0.0;
      wT3_r[k]=0.0; wT3_i[k]=0.0;
      wT4_r[k]=0.0; wT4_i[k]=0.0;
      wT5_r[k]=0.0; wT5_i[k]=0.0;
      wT6_r[k]=0.0; wT6_i[k]=0.0;
      wT7_r[k]=0.0; wT7_i[k]=0.0;
      wT8_r[k]=0.0; wT8_i[k]=0.0;
      wT9_r[k]=0.0; wT9_i[k]=0.0;
      wT10_r[k]=0.0; wT10_i[k]=0.0;
      wT11_r[k]=0.0; wT11_i[k]=0.0;
    end
    for (k=0;k<4096;k=k+1) begin b0_6[k]=0.0; b6_0[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b1_7[k]=0.0; b7_1[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b2_8[k]=0.0; b8_2[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b3_9[k]=0.0; b9_3[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b4_10[k]=0.0; b10_4[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b5_11[k]=0.0; b11_5[k]=0.0; end
    for (k=0;k<21;k=k+1) begin
      wF0_r[k]=0.0; wF0_i[k]=0.0;
      wF1_r[k]=0.0; wF1_i[k]=0.0;
      wF2_r[k]=0.0; wF2_i[k]=0.0;
      wF3_r[k]=0.0; wF3_i[k]=0.0;
      wF4_r[k]=0.0; wF4_i[k]=0.0;
      wF5_r[k]=0.0; wF5_i[k]=0.0;
      wF6_r[k]=0.0; wF6_i[k]=0.0;
      wF7_r[k]=0.0; wF7_i[k]=0.0;
      wF8_r[k]=0.0; wF8_i[k]=0.0;
      wF9_r[k]=0.0; wF9_i[k]=0.0;
      wF10_r[k]=0.0; wF10_i[k]=0.0;
      wF11_r[k]=0.0; wF11_i[k]=0.0;
    end
    for (k=0;k<4096;k=k+1) begin b0_7[k]=0.0; b7_0[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b0_8[k]=0.0; b8_0[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b0_9[k]=0.0; b9_0[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b0_10[k]=0.0; b10_0[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b0_11[k]=0.0; b11_0[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b1_6[k]=0.0; b6_1[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b1_8[k]=0.0; b8_1[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b1_9[k]=0.0; b9_1[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b1_10[k]=0.0; b10_1[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b1_11[k]=0.0; b11_1[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b2_6[k]=0.0; b6_2[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b2_7[k]=0.0; b7_2[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b2_9[k]=0.0; b9_2[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b2_10[k]=0.0; b10_2[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b2_11[k]=0.0; b11_2[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b3_6[k]=0.0; b6_3[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b3_7[k]=0.0; b7_3[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b3_8[k]=0.0; b8_3[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b3_10[k]=0.0; b10_3[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b3_11[k]=0.0; b11_3[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b4_6[k]=0.0; b6_4[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b4_7[k]=0.0; b7_4[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b4_8[k]=0.0; b8_4[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b4_9[k]=0.0; b9_4[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b4_11[k]=0.0; b11_4[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b5_6[k]=0.0; b6_5[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b5_7[k]=0.0; b7_5[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b5_8[k]=0.0; b8_5[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b5_9[k]=0.0; b9_5[k]=0.0; end
    for (k=0;k<4096;k=k+1) begin b5_10[k]=0.0; b10_5[k]=0.0; end
  end
  // Two-phase Norton relaxation scheduler with sleep-when-quiet (see NOTE 3).
  reg ph;
  bit step_tick = 1'b0;
  bit step_active = 1'b1;
  initial begin
    p1_dg = (1.0-dR0_0)/((1.0+dR0_0)*Z); p2_dg = (1.0-dR1_1)/((1.0+dR1_1)*Z); p3_dg = (1.0-dR2_2)/((1.0+dR2_2)*Z); p4_dg = (1.0-dR3_3)/((1.0+dR3_3)*Z); p5_dg = (1.0-dR4_4)/((1.0+dR4_4)*Z); p6_dg = (1.0-dR5_5)/((1.0+dR5_5)*Z); p7_dg = (1.0-dR6_6)/((1.0+dR6_6)*Z); p8_dg = (1.0-dR7_7)/((1.0+dR7_7)*Z); p9_dg = (1.0-dR8_8)/((1.0+dR8_8)*Z); p10_dg = (1.0-dR9_9)/((1.0+dR9_9)*Z); p11_dg = (1.0-dR10_10)/((1.0+dR10_10)*Z); p12_dg = (1.0-dR11_11)/((1.0+dR11_11)*Z);
    ph = 1'b0;
    step_tick <= #(TSTEP/2.0) ~step_tick;
  end
  always @(p1.V or p1.I or p1.R or p2.V or p2.I or p2.R or p3.V or p3.I or p3.R or p4.V or p4.I or p4.R or p5.V or p5.I or p5.R or p6.V or p6.I or p6.R or p7.V or p7.I or p7.R or p8.V or p8.I or p8.R or p9.V or p9.I or p9.R or p10.V or p10.I or p10.R or p11.V or p11.I or p11.R or p12.V or p12.I or p12.R) begin
    if (!step_active) begin
      step_active = 1'b1;
      quiet_n = 0;
      ph = 1'b1;
      step_tick <= #(TSTEP/2.0) ~step_tick;
    end
  end
  always @(step_tick) begin : nport_step
    if (!ph) begin
    h0 = b0_1[(n - NX) & 4095] + b0_2[(n - NX) & 4095] + b0_3[(n - NX) & 4095] + b0_4[(n - NX) & 4095] + b0_5[(n - NX) & 4095] + b0_6[(n - NT) & 4095] + b0_7[(n - NF) & 4095] + b0_8[(n - NF) & 4095] + b0_9[(n - NF) & 4095] + b0_10[(n - NF) & 4095] + b0_11[(n - NF) & 4095];
    h1 = b1_0[(n - NX) & 4095] + b1_2[(n - NX) & 4095] + b1_3[(n - NX) & 4095] + b1_4[(n - NX) & 4095] + b1_5[(n - NX) & 4095] + b1_7[(n - NT) & 4095] + b1_6[(n - NF) & 4095] + b1_8[(n - NF) & 4095] + b1_9[(n - NF) & 4095] + b1_10[(n - NF) & 4095] + b1_11[(n - NF) & 4095];
    h2 = b2_0[(n - NX) & 4095] + b2_1[(n - NX) & 4095] + b2_3[(n - NX) & 4095] + b2_4[(n - NX) & 4095] + b2_5[(n - NX) & 4095] + b2_8[(n - NT) & 4095] + b2_6[(n - NF) & 4095] + b2_7[(n - NF) & 4095] + b2_9[(n - NF) & 4095] + b2_10[(n - NF) & 4095] + b2_11[(n - NF) & 4095];
    h3 = b3_0[(n - NX) & 4095] + b3_1[(n - NX) & 4095] + b3_2[(n - NX) & 4095] + b3_4[(n - NX) & 4095] + b3_5[(n - NX) & 4095] + b3_9[(n - NT) & 4095] + b3_6[(n - NF) & 4095] + b3_7[(n - NF) & 4095] + b3_8[(n - NF) & 4095] + b3_10[(n - NF) & 4095] + b3_11[(n - NF) & 4095];
    h4 = b4_0[(n - NX) & 4095] + b4_1[(n - NX) & 4095] + b4_2[(n - NX) & 4095] + b4_3[(n - NX) & 4095] + b4_5[(n - NX) & 4095] + b4_10[(n - NT) & 4095] + b4_6[(n - NF) & 4095] + b4_7[(n - NF) & 4095] + b4_8[(n - NF) & 4095] + b4_9[(n - NF) & 4095] + b4_11[(n - NF) & 4095];
    h5 = b5_0[(n - NX) & 4095] + b5_1[(n - NX) & 4095] + b5_2[(n - NX) & 4095] + b5_3[(n - NX) & 4095] + b5_4[(n - NX) & 4095] + b5_11[(n - NT) & 4095] + b5_6[(n - NF) & 4095] + b5_7[(n - NF) & 4095] + b5_8[(n - NF) & 4095] + b5_9[(n - NF) & 4095] + b5_10[(n - NF) & 4095];
    h6 = b6_7[(n - NX) & 4095] + b6_8[(n - NX) & 4095] + b6_9[(n - NX) & 4095] + b6_10[(n - NX) & 4095] + b6_11[(n - NX) & 4095] + b6_0[(n - NT) & 4095] + b6_1[(n - NF) & 4095] + b6_2[(n - NF) & 4095] + b6_3[(n - NF) & 4095] + b6_4[(n - NF) & 4095] + b6_5[(n - NF) & 4095];
    h7 = b7_6[(n - NX) & 4095] + b7_8[(n - NX) & 4095] + b7_9[(n - NX) & 4095] + b7_10[(n - NX) & 4095] + b7_11[(n - NX) & 4095] + b7_1[(n - NT) & 4095] + b7_0[(n - NF) & 4095] + b7_2[(n - NF) & 4095] + b7_3[(n - NF) & 4095] + b7_4[(n - NF) & 4095] + b7_5[(n - NF) & 4095];
    h8 = b8_6[(n - NX) & 4095] + b8_7[(n - NX) & 4095] + b8_9[(n - NX) & 4095] + b8_10[(n - NX) & 4095] + b8_11[(n - NX) & 4095] + b8_2[(n - NT) & 4095] + b8_0[(n - NF) & 4095] + b8_1[(n - NF) & 4095] + b8_3[(n - NF) & 4095] + b8_4[(n - NF) & 4095] + b8_5[(n - NF) & 4095];
    h9 = b9_6[(n - NX) & 4095] + b9_7[(n - NX) & 4095] + b9_8[(n - NX) & 4095] + b9_10[(n - NX) & 4095] + b9_11[(n - NX) & 4095] + b9_3[(n - NT) & 4095] + b9_0[(n - NF) & 4095] + b9_1[(n - NF) & 4095] + b9_2[(n - NF) & 4095] + b9_4[(n - NF) & 4095] + b9_5[(n - NF) & 4095];
    h10 = b10_6[(n - NX) & 4095] + b10_7[(n - NX) & 4095] + b10_8[(n - NX) & 4095] + b10_9[(n - NX) & 4095] + b10_11[(n - NX) & 4095] + b10_4[(n - NT) & 4095] + b10_0[(n - NF) & 4095] + b10_1[(n - NF) & 4095] + b10_2[(n - NF) & 4095] + b10_3[(n - NF) & 4095] + b10_5[(n - NF) & 4095];
    h11 = b11_6[(n - NX) & 4095] + b11_7[(n - NX) & 4095] + b11_8[(n - NX) & 4095] + b11_9[(n - NX) & 4095] + b11_10[(n - NX) & 4095] + b11_5[(n - NT) & 4095] + b11_0[(n - NF) & 4095] + b11_1[(n - NF) & 4095] + b11_2[(n - NF) & 4095] + b11_3[(n - NF) & 4095] + b11_4[(n - NF) & 4095];
    for (k=0;k<MR;k=k+1) begin
      h0 = h0 + rR0_0_r[k]*wR0_r[k] - rR0_0_i[k]*wR0_i[k];
      h1 = h1 + rR1_1_r[k]*wR1_r[k] - rR1_1_i[k]*wR1_i[k];
      h2 = h2 + rR2_2_r[k]*wR2_r[k] - rR2_2_i[k]*wR2_i[k];
      h3 = h3 + rR3_3_r[k]*wR3_r[k] - rR3_3_i[k]*wR3_i[k];
      h4 = h4 + rR4_4_r[k]*wR4_r[k] - rR4_4_i[k]*wR4_i[k];
      h5 = h5 + rR5_5_r[k]*wR5_r[k] - rR5_5_i[k]*wR5_i[k];
      h6 = h6 + rR6_6_r[k]*wR6_r[k] - rR6_6_i[k]*wR6_i[k];
      h7 = h7 + rR7_7_r[k]*wR7_r[k] - rR7_7_i[k]*wR7_i[k];
      h8 = h8 + rR8_8_r[k]*wR8_r[k] - rR8_8_i[k]*wR8_i[k];
      h9 = h9 + rR9_9_r[k]*wR9_r[k] - rR9_9_i[k]*wR9_i[k];
      h10 = h10 + rR10_10_r[k]*wR10_r[k] - rR10_10_i[k]*wR10_i[k];
      h11 = h11 + rR11_11_r[k]*wR11_r[k] - rR11_11_i[k]*wR11_i[k];
    end
    p1_dj = 2.0*h0/((1.0+dR0_0)*Z);
    p2_dj = 2.0*h1/((1.0+dR1_1)*Z);
    p3_dj = 2.0*h2/((1.0+dR2_2)*Z);
    p4_dj = 2.0*h3/((1.0+dR3_3)*Z);
    p5_dj = 2.0*h4/((1.0+dR4_4)*Z);
    p6_dj = 2.0*h5/((1.0+dR5_5)*Z);
    p7_dj = 2.0*h6/((1.0+dR6_6)*Z);
    p8_dj = 2.0*h7/((1.0+dR7_7)*Z);
    p9_dj = 2.0*h8/((1.0+dR8_8)*Z);
    p10_dj = 2.0*h9/((1.0+dR9_9)*Z);
    p11_dj = 2.0*h10/((1.0+dR10_10)*Z);
    p12_dj = 2.0*h11/((1.0+dR11_11)*Z);
      ph = 1'b1;
      step_tick <= #(TSTEP/2.0) ~step_tick;
    end else begin
      step_quiet = 1'b1;
      a0 = (p1.V - h0)/(1.0+dR0_0);
      dw = a0 - ap0; if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0; ap0 = a0;
      dw = h0 - hp0; if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0; hp0 = h0;
      a1 = (p2.V - h1)/(1.0+dR1_1);
      dw = a1 - ap1; if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0; ap1 = a1;
      dw = h1 - hp1; if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0; hp1 = h1;
      a2 = (p3.V - h2)/(1.0+dR2_2);
      dw = a2 - ap2; if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0; ap2 = a2;
      dw = h2 - hp2; if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0; hp2 = h2;
      a3 = (p4.V - h3)/(1.0+dR3_3);
      dw = a3 - ap3; if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0; ap3 = a3;
      dw = h3 - hp3; if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0; hp3 = h3;
      a4 = (p5.V - h4)/(1.0+dR4_4);
      dw = a4 - ap4; if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0; ap4 = a4;
      dw = h4 - hp4; if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0; hp4 = h4;
      a5 = (p6.V - h5)/(1.0+dR5_5);
      dw = a5 - ap5; if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0; ap5 = a5;
      dw = h5 - hp5; if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0; hp5 = h5;
      a6 = (p7.V - h6)/(1.0+dR6_6);
      dw = a6 - ap6; if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0; ap6 = a6;
      dw = h6 - hp6; if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0; hp6 = h6;
      a7 = (p8.V - h7)/(1.0+dR7_7);
      dw = a7 - ap7; if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0; ap7 = a7;
      dw = h7 - hp7; if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0; hp7 = h7;
      a8 = (p9.V - h8)/(1.0+dR8_8);
      dw = a8 - ap8; if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0; ap8 = a8;
      dw = h8 - hp8; if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0; hp8 = h8;
      a9 = (p10.V - h9)/(1.0+dR9_9);
      dw = a9 - ap9; if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0; ap9 = a9;
      dw = h9 - hp9; if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0; hp9 = h9;
      a10 = (p11.V - h10)/(1.0+dR10_10);
      dw = a10 - ap10; if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0; ap10 = a10;
      dw = h10 - hp10; if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0; hp10 = h10;
      a11 = (p12.V - h11)/(1.0+dR11_11);
      dw = a11 - ap11; if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0; ap11 = a11;
      dw = h11 - hp11; if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0; hp11 = h11;
      s0_1 = dX0_1*a1;  s1_0 = dX0_1*a0;
      s0_2 = dX0_2*a2;  s2_0 = dX0_2*a0;
      s0_3 = dX0_3*a3;  s3_0 = dX0_3*a0;
      s0_4 = dX0_4*a4;  s4_0 = dX0_4*a0;
      s0_5 = dX0_5*a5;  s5_0 = dX0_5*a0;
      s1_2 = dX1_2*a2;  s2_1 = dX1_2*a1;
      s1_3 = dX1_3*a3;  s3_1 = dX1_3*a1;
      s1_4 = dX1_4*a4;  s4_1 = dX1_4*a1;
      s1_5 = dX1_5*a5;  s5_1 = dX1_5*a1;
      s2_3 = dX2_3*a3;  s3_2 = dX2_3*a2;
      s2_4 = dX2_4*a4;  s4_2 = dX2_4*a2;
      s2_5 = dX2_5*a5;  s5_2 = dX2_5*a2;
      s3_4 = dX3_4*a4;  s4_3 = dX3_4*a3;
      s3_5 = dX3_5*a5;  s5_3 = dX3_5*a3;
      s4_5 = dX4_5*a5;  s5_4 = dX4_5*a4;
      s6_7 = dX6_7*a7;  s7_6 = dX6_7*a6;
      s6_8 = dX6_8*a8;  s8_6 = dX6_8*a6;
      s6_9 = dX6_9*a9;  s9_6 = dX6_9*a6;
      s6_10 = dX6_10*a10;  s10_6 = dX6_10*a6;
      s6_11 = dX6_11*a11;  s11_6 = dX6_11*a6;
      s7_8 = dX7_8*a8;  s8_7 = dX7_8*a7;
      s7_9 = dX7_9*a9;  s9_7 = dX7_9*a7;
      s7_10 = dX7_10*a10;  s10_7 = dX7_10*a7;
      s7_11 = dX7_11*a11;  s11_7 = dX7_11*a7;
      s8_9 = dX8_9*a9;  s9_8 = dX8_9*a8;
      s8_10 = dX8_10*a10;  s10_8 = dX8_10*a8;
      s8_11 = dX8_11*a11;  s11_8 = dX8_11*a8;
      s9_10 = dX9_10*a10;  s10_9 = dX9_10*a9;
      s9_11 = dX9_11*a11;  s11_9 = dX9_11*a9;
      s10_11 = dX10_11*a11;  s11_10 = dX10_11*a10;
      for (k=0;k<MX;k=k+1) begin
        s0_1 = s0_1 + rX0_1_r[k]*wX1_r[k] - rX0_1_i[k]*wX1_i[k];
        s1_0 = s1_0 + rX0_1_r[k]*wX0_r[k] - rX0_1_i[k]*wX0_i[k];
        s0_2 = s0_2 + rX0_2_r[k]*wX2_r[k] - rX0_2_i[k]*wX2_i[k];
        s2_0 = s2_0 + rX0_2_r[k]*wX0_r[k] - rX0_2_i[k]*wX0_i[k];
        s0_3 = s0_3 + rX0_3_r[k]*wX3_r[k] - rX0_3_i[k]*wX3_i[k];
        s3_0 = s3_0 + rX0_3_r[k]*wX0_r[k] - rX0_3_i[k]*wX0_i[k];
        s0_4 = s0_4 + rX0_4_r[k]*wX4_r[k] - rX0_4_i[k]*wX4_i[k];
        s4_0 = s4_0 + rX0_4_r[k]*wX0_r[k] - rX0_4_i[k]*wX0_i[k];
        s0_5 = s0_5 + rX0_5_r[k]*wX5_r[k] - rX0_5_i[k]*wX5_i[k];
        s5_0 = s5_0 + rX0_5_r[k]*wX0_r[k] - rX0_5_i[k]*wX0_i[k];
        s1_2 = s1_2 + rX1_2_r[k]*wX2_r[k] - rX1_2_i[k]*wX2_i[k];
        s2_1 = s2_1 + rX1_2_r[k]*wX1_r[k] - rX1_2_i[k]*wX1_i[k];
        s1_3 = s1_3 + rX1_3_r[k]*wX3_r[k] - rX1_3_i[k]*wX3_i[k];
        s3_1 = s3_1 + rX1_3_r[k]*wX1_r[k] - rX1_3_i[k]*wX1_i[k];
        s1_4 = s1_4 + rX1_4_r[k]*wX4_r[k] - rX1_4_i[k]*wX4_i[k];
        s4_1 = s4_1 + rX1_4_r[k]*wX1_r[k] - rX1_4_i[k]*wX1_i[k];
        s1_5 = s1_5 + rX1_5_r[k]*wX5_r[k] - rX1_5_i[k]*wX5_i[k];
        s5_1 = s5_1 + rX1_5_r[k]*wX1_r[k] - rX1_5_i[k]*wX1_i[k];
        s2_3 = s2_3 + rX2_3_r[k]*wX3_r[k] - rX2_3_i[k]*wX3_i[k];
        s3_2 = s3_2 + rX2_3_r[k]*wX2_r[k] - rX2_3_i[k]*wX2_i[k];
        s2_4 = s2_4 + rX2_4_r[k]*wX4_r[k] - rX2_4_i[k]*wX4_i[k];
        s4_2 = s4_2 + rX2_4_r[k]*wX2_r[k] - rX2_4_i[k]*wX2_i[k];
        s2_5 = s2_5 + rX2_5_r[k]*wX5_r[k] - rX2_5_i[k]*wX5_i[k];
        s5_2 = s5_2 + rX2_5_r[k]*wX2_r[k] - rX2_5_i[k]*wX2_i[k];
        s3_4 = s3_4 + rX3_4_r[k]*wX4_r[k] - rX3_4_i[k]*wX4_i[k];
        s4_3 = s4_3 + rX3_4_r[k]*wX3_r[k] - rX3_4_i[k]*wX3_i[k];
        s3_5 = s3_5 + rX3_5_r[k]*wX5_r[k] - rX3_5_i[k]*wX5_i[k];
        s5_3 = s5_3 + rX3_5_r[k]*wX3_r[k] - rX3_5_i[k]*wX3_i[k];
        s4_5 = s4_5 + rX4_5_r[k]*wX5_r[k] - rX4_5_i[k]*wX5_i[k];
        s5_4 = s5_4 + rX4_5_r[k]*wX4_r[k] - rX4_5_i[k]*wX4_i[k];
        s6_7 = s6_7 + rX6_7_r[k]*wX7_r[k] - rX6_7_i[k]*wX7_i[k];
        s7_6 = s7_6 + rX6_7_r[k]*wX6_r[k] - rX6_7_i[k]*wX6_i[k];
        s6_8 = s6_8 + rX6_8_r[k]*wX8_r[k] - rX6_8_i[k]*wX8_i[k];
        s8_6 = s8_6 + rX6_8_r[k]*wX6_r[k] - rX6_8_i[k]*wX6_i[k];
        s6_9 = s6_9 + rX6_9_r[k]*wX9_r[k] - rX6_9_i[k]*wX9_i[k];
        s9_6 = s9_6 + rX6_9_r[k]*wX6_r[k] - rX6_9_i[k]*wX6_i[k];
        s6_10 = s6_10 + rX6_10_r[k]*wX10_r[k] - rX6_10_i[k]*wX10_i[k];
        s10_6 = s10_6 + rX6_10_r[k]*wX6_r[k] - rX6_10_i[k]*wX6_i[k];
        s6_11 = s6_11 + rX6_11_r[k]*wX11_r[k] - rX6_11_i[k]*wX11_i[k];
        s11_6 = s11_6 + rX6_11_r[k]*wX6_r[k] - rX6_11_i[k]*wX6_i[k];
        s7_8 = s7_8 + rX7_8_r[k]*wX8_r[k] - rX7_8_i[k]*wX8_i[k];
        s8_7 = s8_7 + rX7_8_r[k]*wX7_r[k] - rX7_8_i[k]*wX7_i[k];
        s7_9 = s7_9 + rX7_9_r[k]*wX9_r[k] - rX7_9_i[k]*wX9_i[k];
        s9_7 = s9_7 + rX7_9_r[k]*wX7_r[k] - rX7_9_i[k]*wX7_i[k];
        s7_10 = s7_10 + rX7_10_r[k]*wX10_r[k] - rX7_10_i[k]*wX10_i[k];
        s10_7 = s10_7 + rX7_10_r[k]*wX7_r[k] - rX7_10_i[k]*wX7_i[k];
        s7_11 = s7_11 + rX7_11_r[k]*wX11_r[k] - rX7_11_i[k]*wX11_i[k];
        s11_7 = s11_7 + rX7_11_r[k]*wX7_r[k] - rX7_11_i[k]*wX7_i[k];
        s8_9 = s8_9 + rX8_9_r[k]*wX9_r[k] - rX8_9_i[k]*wX9_i[k];
        s9_8 = s9_8 + rX8_9_r[k]*wX8_r[k] - rX8_9_i[k]*wX8_i[k];
        s8_10 = s8_10 + rX8_10_r[k]*wX10_r[k] - rX8_10_i[k]*wX10_i[k];
        s10_8 = s10_8 + rX8_10_r[k]*wX8_r[k] - rX8_10_i[k]*wX8_i[k];
        s8_11 = s8_11 + rX8_11_r[k]*wX11_r[k] - rX8_11_i[k]*wX11_i[k];
        s11_8 = s11_8 + rX8_11_r[k]*wX8_r[k] - rX8_11_i[k]*wX8_i[k];
        s9_10 = s9_10 + rX9_10_r[k]*wX10_r[k] - rX9_10_i[k]*wX10_i[k];
        s10_9 = s10_9 + rX9_10_r[k]*wX9_r[k] - rX9_10_i[k]*wX9_i[k];
        s9_11 = s9_11 + rX9_11_r[k]*wX11_r[k] - rX9_11_i[k]*wX11_i[k];
        s11_9 = s11_9 + rX9_11_r[k]*wX9_r[k] - rX9_11_i[k]*wX9_i[k];
        s10_11 = s10_11 + rX10_11_r[k]*wX11_r[k] - rX10_11_i[k]*wX11_i[k];
        s11_10 = s11_10 + rX10_11_r[k]*wX10_r[k] - rX10_11_i[k]*wX10_i[k];
        tmp = qX_r[k]*wX0_r[k] - qX_i[k]*wX0_i[k] + a0;
        wX0_i[k] = qX_r[k]*wX0_i[k] + qX_i[k]*wX0_r[k];
        wX0_r[k] = tmp;
        tmp = qX_r[k]*wX1_r[k] - qX_i[k]*wX1_i[k] + a1;
        wX1_i[k] = qX_r[k]*wX1_i[k] + qX_i[k]*wX1_r[k];
        wX1_r[k] = tmp;
        tmp = qX_r[k]*wX2_r[k] - qX_i[k]*wX2_i[k] + a2;
        wX2_i[k] = qX_r[k]*wX2_i[k] + qX_i[k]*wX2_r[k];
        wX2_r[k] = tmp;
        tmp = qX_r[k]*wX3_r[k] - qX_i[k]*wX3_i[k] + a3;
        wX3_i[k] = qX_r[k]*wX3_i[k] + qX_i[k]*wX3_r[k];
        wX3_r[k] = tmp;
        tmp = qX_r[k]*wX4_r[k] - qX_i[k]*wX4_i[k] + a4;
        wX4_i[k] = qX_r[k]*wX4_i[k] + qX_i[k]*wX4_r[k];
        wX4_r[k] = tmp;
        tmp = qX_r[k]*wX5_r[k] - qX_i[k]*wX5_i[k] + a5;
        wX5_i[k] = qX_r[k]*wX5_i[k] + qX_i[k]*wX5_r[k];
        wX5_r[k] = tmp;
        tmp = qX_r[k]*wX6_r[k] - qX_i[k]*wX6_i[k] + a6;
        wX6_i[k] = qX_r[k]*wX6_i[k] + qX_i[k]*wX6_r[k];
        wX6_r[k] = tmp;
        tmp = qX_r[k]*wX7_r[k] - qX_i[k]*wX7_i[k] + a7;
        wX7_i[k] = qX_r[k]*wX7_i[k] + qX_i[k]*wX7_r[k];
        wX7_r[k] = tmp;
        tmp = qX_r[k]*wX8_r[k] - qX_i[k]*wX8_i[k] + a8;
        wX8_i[k] = qX_r[k]*wX8_i[k] + qX_i[k]*wX8_r[k];
        wX8_r[k] = tmp;
        tmp = qX_r[k]*wX9_r[k] - qX_i[k]*wX9_i[k] + a9;
        wX9_i[k] = qX_r[k]*wX9_i[k] + qX_i[k]*wX9_r[k];
        wX9_r[k] = tmp;
        tmp = qX_r[k]*wX10_r[k] - qX_i[k]*wX10_i[k] + a10;
        wX10_i[k] = qX_r[k]*wX10_i[k] + qX_i[k]*wX10_r[k];
        wX10_r[k] = tmp;
        tmp = qX_r[k]*wX11_r[k] - qX_i[k]*wX11_i[k] + a11;
        wX11_i[k] = qX_r[k]*wX11_i[k] + qX_i[k]*wX11_r[k];
        wX11_r[k] = tmp;
      end
      b0_1[n & 4095] = s0_1;  b1_0[n & 4095] = s1_0;
      b0_2[n & 4095] = s0_2;  b2_0[n & 4095] = s2_0;
      b0_3[n & 4095] = s0_3;  b3_0[n & 4095] = s3_0;
      b0_4[n & 4095] = s0_4;  b4_0[n & 4095] = s4_0;
      b0_5[n & 4095] = s0_5;  b5_0[n & 4095] = s5_0;
      b1_2[n & 4095] = s1_2;  b2_1[n & 4095] = s2_1;
      b1_3[n & 4095] = s1_3;  b3_1[n & 4095] = s3_1;
      b1_4[n & 4095] = s1_4;  b4_1[n & 4095] = s4_1;
      b1_5[n & 4095] = s1_5;  b5_1[n & 4095] = s5_1;
      b2_3[n & 4095] = s2_3;  b3_2[n & 4095] = s3_2;
      b2_4[n & 4095] = s2_4;  b4_2[n & 4095] = s4_2;
      b2_5[n & 4095] = s2_5;  b5_2[n & 4095] = s5_2;
      b3_4[n & 4095] = s3_4;  b4_3[n & 4095] = s4_3;
      b3_5[n & 4095] = s3_5;  b5_3[n & 4095] = s5_3;
      b4_5[n & 4095] = s4_5;  b5_4[n & 4095] = s5_4;
      b6_7[n & 4095] = s6_7;  b7_6[n & 4095] = s7_6;
      b6_8[n & 4095] = s6_8;  b8_6[n & 4095] = s8_6;
      b6_9[n & 4095] = s6_9;  b9_6[n & 4095] = s9_6;
      b6_10[n & 4095] = s6_10;  b10_6[n & 4095] = s10_6;
      b6_11[n & 4095] = s6_11;  b11_6[n & 4095] = s11_6;
      b7_8[n & 4095] = s7_8;  b8_7[n & 4095] = s8_7;
      b7_9[n & 4095] = s7_9;  b9_7[n & 4095] = s9_7;
      b7_10[n & 4095] = s7_10;  b10_7[n & 4095] = s10_7;
      b7_11[n & 4095] = s7_11;  b11_7[n & 4095] = s11_7;
      b8_9[n & 4095] = s8_9;  b9_8[n & 4095] = s9_8;
      b8_10[n & 4095] = s8_10;  b10_8[n & 4095] = s10_8;
      b8_11[n & 4095] = s8_11;  b11_8[n & 4095] = s11_8;
      b9_10[n & 4095] = s9_10;  b10_9[n & 4095] = s10_9;
      b9_11[n & 4095] = s9_11;  b11_9[n & 4095] = s11_9;
      b10_11[n & 4095] = s10_11;  b11_10[n & 4095] = s11_10;
      s0_6 = dT0_6*a6;  s6_0 = dT0_6*a0;
      s1_7 = dT1_7*a7;  s7_1 = dT1_7*a1;
      s2_8 = dT2_8*a8;  s8_2 = dT2_8*a2;
      s3_9 = dT3_9*a9;  s9_3 = dT3_9*a3;
      s4_10 = dT4_10*a10;  s10_4 = dT4_10*a4;
      s5_11 = dT5_11*a11;  s11_5 = dT5_11*a5;
      for (k=0;k<MT;k=k+1) begin
        s0_6 = s0_6 + rT0_6_r[k]*wT6_r[k] - rT0_6_i[k]*wT6_i[k];
        s6_0 = s6_0 + rT0_6_r[k]*wT0_r[k] - rT0_6_i[k]*wT0_i[k];
        s1_7 = s1_7 + rT1_7_r[k]*wT7_r[k] - rT1_7_i[k]*wT7_i[k];
        s7_1 = s7_1 + rT1_7_r[k]*wT1_r[k] - rT1_7_i[k]*wT1_i[k];
        s2_8 = s2_8 + rT2_8_r[k]*wT8_r[k] - rT2_8_i[k]*wT8_i[k];
        s8_2 = s8_2 + rT2_8_r[k]*wT2_r[k] - rT2_8_i[k]*wT2_i[k];
        s3_9 = s3_9 + rT3_9_r[k]*wT9_r[k] - rT3_9_i[k]*wT9_i[k];
        s9_3 = s9_3 + rT3_9_r[k]*wT3_r[k] - rT3_9_i[k]*wT3_i[k];
        s4_10 = s4_10 + rT4_10_r[k]*wT10_r[k] - rT4_10_i[k]*wT10_i[k];
        s10_4 = s10_4 + rT4_10_r[k]*wT4_r[k] - rT4_10_i[k]*wT4_i[k];
        s5_11 = s5_11 + rT5_11_r[k]*wT11_r[k] - rT5_11_i[k]*wT11_i[k];
        s11_5 = s11_5 + rT5_11_r[k]*wT5_r[k] - rT5_11_i[k]*wT5_i[k];
        tmp = qT_r[k]*wT0_r[k] - qT_i[k]*wT0_i[k] + a0;
        wT0_i[k] = qT_r[k]*wT0_i[k] + qT_i[k]*wT0_r[k];
        wT0_r[k] = tmp;
        tmp = qT_r[k]*wT1_r[k] - qT_i[k]*wT1_i[k] + a1;
        wT1_i[k] = qT_r[k]*wT1_i[k] + qT_i[k]*wT1_r[k];
        wT1_r[k] = tmp;
        tmp = qT_r[k]*wT2_r[k] - qT_i[k]*wT2_i[k] + a2;
        wT2_i[k] = qT_r[k]*wT2_i[k] + qT_i[k]*wT2_r[k];
        wT2_r[k] = tmp;
        tmp = qT_r[k]*wT3_r[k] - qT_i[k]*wT3_i[k] + a3;
        wT3_i[k] = qT_r[k]*wT3_i[k] + qT_i[k]*wT3_r[k];
        wT3_r[k] = tmp;
        tmp = qT_r[k]*wT4_r[k] - qT_i[k]*wT4_i[k] + a4;
        wT4_i[k] = qT_r[k]*wT4_i[k] + qT_i[k]*wT4_r[k];
        wT4_r[k] = tmp;
        tmp = qT_r[k]*wT5_r[k] - qT_i[k]*wT5_i[k] + a5;
        wT5_i[k] = qT_r[k]*wT5_i[k] + qT_i[k]*wT5_r[k];
        wT5_r[k] = tmp;
        tmp = qT_r[k]*wT6_r[k] - qT_i[k]*wT6_i[k] + a6;
        wT6_i[k] = qT_r[k]*wT6_i[k] + qT_i[k]*wT6_r[k];
        wT6_r[k] = tmp;
        tmp = qT_r[k]*wT7_r[k] - qT_i[k]*wT7_i[k] + a7;
        wT7_i[k] = qT_r[k]*wT7_i[k] + qT_i[k]*wT7_r[k];
        wT7_r[k] = tmp;
        tmp = qT_r[k]*wT8_r[k] - qT_i[k]*wT8_i[k] + a8;
        wT8_i[k] = qT_r[k]*wT8_i[k] + qT_i[k]*wT8_r[k];
        wT8_r[k] = tmp;
        tmp = qT_r[k]*wT9_r[k] - qT_i[k]*wT9_i[k] + a9;
        wT9_i[k] = qT_r[k]*wT9_i[k] + qT_i[k]*wT9_r[k];
        wT9_r[k] = tmp;
        tmp = qT_r[k]*wT10_r[k] - qT_i[k]*wT10_i[k] + a10;
        wT10_i[k] = qT_r[k]*wT10_i[k] + qT_i[k]*wT10_r[k];
        wT10_r[k] = tmp;
        tmp = qT_r[k]*wT11_r[k] - qT_i[k]*wT11_i[k] + a11;
        wT11_i[k] = qT_r[k]*wT11_i[k] + qT_i[k]*wT11_r[k];
        wT11_r[k] = tmp;
      end
      b0_6[n & 4095] = s0_6;  b6_0[n & 4095] = s6_0;
      b1_7[n & 4095] = s1_7;  b7_1[n & 4095] = s7_1;
      b2_8[n & 4095] = s2_8;  b8_2[n & 4095] = s8_2;
      b3_9[n & 4095] = s3_9;  b9_3[n & 4095] = s9_3;
      b4_10[n & 4095] = s4_10;  b10_4[n & 4095] = s10_4;
      b5_11[n & 4095] = s5_11;  b11_5[n & 4095] = s11_5;
      s0_7 = dF0_7*a7;  s7_0 = dF0_7*a0;
      s0_8 = dF0_8*a8;  s8_0 = dF0_8*a0;
      s0_9 = dF0_9*a9;  s9_0 = dF0_9*a0;
      s0_10 = dF0_10*a10;  s10_0 = dF0_10*a0;
      s0_11 = dF0_11*a11;  s11_0 = dF0_11*a0;
      s1_6 = dF1_6*a6;  s6_1 = dF1_6*a1;
      s1_8 = dF1_8*a8;  s8_1 = dF1_8*a1;
      s1_9 = dF1_9*a9;  s9_1 = dF1_9*a1;
      s1_10 = dF1_10*a10;  s10_1 = dF1_10*a1;
      s1_11 = dF1_11*a11;  s11_1 = dF1_11*a1;
      s2_6 = dF2_6*a6;  s6_2 = dF2_6*a2;
      s2_7 = dF2_7*a7;  s7_2 = dF2_7*a2;
      s2_9 = dF2_9*a9;  s9_2 = dF2_9*a2;
      s2_10 = dF2_10*a10;  s10_2 = dF2_10*a2;
      s2_11 = dF2_11*a11;  s11_2 = dF2_11*a2;
      s3_6 = dF3_6*a6;  s6_3 = dF3_6*a3;
      s3_7 = dF3_7*a7;  s7_3 = dF3_7*a3;
      s3_8 = dF3_8*a8;  s8_3 = dF3_8*a3;
      s3_10 = dF3_10*a10;  s10_3 = dF3_10*a3;
      s3_11 = dF3_11*a11;  s11_3 = dF3_11*a3;
      s4_6 = dF4_6*a6;  s6_4 = dF4_6*a4;
      s4_7 = dF4_7*a7;  s7_4 = dF4_7*a4;
      s4_8 = dF4_8*a8;  s8_4 = dF4_8*a4;
      s4_9 = dF4_9*a9;  s9_4 = dF4_9*a4;
      s4_11 = dF4_11*a11;  s11_4 = dF4_11*a4;
      s5_6 = dF5_6*a6;  s6_5 = dF5_6*a5;
      s5_7 = dF5_7*a7;  s7_5 = dF5_7*a5;
      s5_8 = dF5_8*a8;  s8_5 = dF5_8*a5;
      s5_9 = dF5_9*a9;  s9_5 = dF5_9*a5;
      s5_10 = dF5_10*a10;  s10_5 = dF5_10*a5;
      for (k=0;k<MF;k=k+1) begin
        s0_7 = s0_7 + rF0_7_r[k]*wF7_r[k] - rF0_7_i[k]*wF7_i[k];
        s7_0 = s7_0 + rF0_7_r[k]*wF0_r[k] - rF0_7_i[k]*wF0_i[k];
        s0_8 = s0_8 + rF0_8_r[k]*wF8_r[k] - rF0_8_i[k]*wF8_i[k];
        s8_0 = s8_0 + rF0_8_r[k]*wF0_r[k] - rF0_8_i[k]*wF0_i[k];
        s0_9 = s0_9 + rF0_9_r[k]*wF9_r[k] - rF0_9_i[k]*wF9_i[k];
        s9_0 = s9_0 + rF0_9_r[k]*wF0_r[k] - rF0_9_i[k]*wF0_i[k];
        s0_10 = s0_10 + rF0_10_r[k]*wF10_r[k] - rF0_10_i[k]*wF10_i[k];
        s10_0 = s10_0 + rF0_10_r[k]*wF0_r[k] - rF0_10_i[k]*wF0_i[k];
        s0_11 = s0_11 + rF0_11_r[k]*wF11_r[k] - rF0_11_i[k]*wF11_i[k];
        s11_0 = s11_0 + rF0_11_r[k]*wF0_r[k] - rF0_11_i[k]*wF0_i[k];
        s1_6 = s1_6 + rF1_6_r[k]*wF6_r[k] - rF1_6_i[k]*wF6_i[k];
        s6_1 = s6_1 + rF1_6_r[k]*wF1_r[k] - rF1_6_i[k]*wF1_i[k];
        s1_8 = s1_8 + rF1_8_r[k]*wF8_r[k] - rF1_8_i[k]*wF8_i[k];
        s8_1 = s8_1 + rF1_8_r[k]*wF1_r[k] - rF1_8_i[k]*wF1_i[k];
        s1_9 = s1_9 + rF1_9_r[k]*wF9_r[k] - rF1_9_i[k]*wF9_i[k];
        s9_1 = s9_1 + rF1_9_r[k]*wF1_r[k] - rF1_9_i[k]*wF1_i[k];
        s1_10 = s1_10 + rF1_10_r[k]*wF10_r[k] - rF1_10_i[k]*wF10_i[k];
        s10_1 = s10_1 + rF1_10_r[k]*wF1_r[k] - rF1_10_i[k]*wF1_i[k];
        s1_11 = s1_11 + rF1_11_r[k]*wF11_r[k] - rF1_11_i[k]*wF11_i[k];
        s11_1 = s11_1 + rF1_11_r[k]*wF1_r[k] - rF1_11_i[k]*wF1_i[k];
        s2_6 = s2_6 + rF2_6_r[k]*wF6_r[k] - rF2_6_i[k]*wF6_i[k];
        s6_2 = s6_2 + rF2_6_r[k]*wF2_r[k] - rF2_6_i[k]*wF2_i[k];
        s2_7 = s2_7 + rF2_7_r[k]*wF7_r[k] - rF2_7_i[k]*wF7_i[k];
        s7_2 = s7_2 + rF2_7_r[k]*wF2_r[k] - rF2_7_i[k]*wF2_i[k];
        s2_9 = s2_9 + rF2_9_r[k]*wF9_r[k] - rF2_9_i[k]*wF9_i[k];
        s9_2 = s9_2 + rF2_9_r[k]*wF2_r[k] - rF2_9_i[k]*wF2_i[k];
        s2_10 = s2_10 + rF2_10_r[k]*wF10_r[k] - rF2_10_i[k]*wF10_i[k];
        s10_2 = s10_2 + rF2_10_r[k]*wF2_r[k] - rF2_10_i[k]*wF2_i[k];
        s2_11 = s2_11 + rF2_11_r[k]*wF11_r[k] - rF2_11_i[k]*wF11_i[k];
        s11_2 = s11_2 + rF2_11_r[k]*wF2_r[k] - rF2_11_i[k]*wF2_i[k];
        s3_6 = s3_6 + rF3_6_r[k]*wF6_r[k] - rF3_6_i[k]*wF6_i[k];
        s6_3 = s6_3 + rF3_6_r[k]*wF3_r[k] - rF3_6_i[k]*wF3_i[k];
        s3_7 = s3_7 + rF3_7_r[k]*wF7_r[k] - rF3_7_i[k]*wF7_i[k];
        s7_3 = s7_3 + rF3_7_r[k]*wF3_r[k] - rF3_7_i[k]*wF3_i[k];
        s3_8 = s3_8 + rF3_8_r[k]*wF8_r[k] - rF3_8_i[k]*wF8_i[k];
        s8_3 = s8_3 + rF3_8_r[k]*wF3_r[k] - rF3_8_i[k]*wF3_i[k];
        s3_10 = s3_10 + rF3_10_r[k]*wF10_r[k] - rF3_10_i[k]*wF10_i[k];
        s10_3 = s10_3 + rF3_10_r[k]*wF3_r[k] - rF3_10_i[k]*wF3_i[k];
        s3_11 = s3_11 + rF3_11_r[k]*wF11_r[k] - rF3_11_i[k]*wF11_i[k];
        s11_3 = s11_3 + rF3_11_r[k]*wF3_r[k] - rF3_11_i[k]*wF3_i[k];
        s4_6 = s4_6 + rF4_6_r[k]*wF6_r[k] - rF4_6_i[k]*wF6_i[k];
        s6_4 = s6_4 + rF4_6_r[k]*wF4_r[k] - rF4_6_i[k]*wF4_i[k];
        s4_7 = s4_7 + rF4_7_r[k]*wF7_r[k] - rF4_7_i[k]*wF7_i[k];
        s7_4 = s7_4 + rF4_7_r[k]*wF4_r[k] - rF4_7_i[k]*wF4_i[k];
        s4_8 = s4_8 + rF4_8_r[k]*wF8_r[k] - rF4_8_i[k]*wF8_i[k];
        s8_4 = s8_4 + rF4_8_r[k]*wF4_r[k] - rF4_8_i[k]*wF4_i[k];
        s4_9 = s4_9 + rF4_9_r[k]*wF9_r[k] - rF4_9_i[k]*wF9_i[k];
        s9_4 = s9_4 + rF4_9_r[k]*wF4_r[k] - rF4_9_i[k]*wF4_i[k];
        s4_11 = s4_11 + rF4_11_r[k]*wF11_r[k] - rF4_11_i[k]*wF11_i[k];
        s11_4 = s11_4 + rF4_11_r[k]*wF4_r[k] - rF4_11_i[k]*wF4_i[k];
        s5_6 = s5_6 + rF5_6_r[k]*wF6_r[k] - rF5_6_i[k]*wF6_i[k];
        s6_5 = s6_5 + rF5_6_r[k]*wF5_r[k] - rF5_6_i[k]*wF5_i[k];
        s5_7 = s5_7 + rF5_7_r[k]*wF7_r[k] - rF5_7_i[k]*wF7_i[k];
        s7_5 = s7_5 + rF5_7_r[k]*wF5_r[k] - rF5_7_i[k]*wF5_i[k];
        s5_8 = s5_8 + rF5_8_r[k]*wF8_r[k] - rF5_8_i[k]*wF8_i[k];
        s8_5 = s8_5 + rF5_8_r[k]*wF5_r[k] - rF5_8_i[k]*wF5_i[k];
        s5_9 = s5_9 + rF5_9_r[k]*wF9_r[k] - rF5_9_i[k]*wF9_i[k];
        s9_5 = s9_5 + rF5_9_r[k]*wF5_r[k] - rF5_9_i[k]*wF5_i[k];
        s5_10 = s5_10 + rF5_10_r[k]*wF10_r[k] - rF5_10_i[k]*wF10_i[k];
        s10_5 = s10_5 + rF5_10_r[k]*wF5_r[k] - rF5_10_i[k]*wF5_i[k];
        tmp = qF_r[k]*wF0_r[k] - qF_i[k]*wF0_i[k] + a0;
        wF0_i[k] = qF_r[k]*wF0_i[k] + qF_i[k]*wF0_r[k];
        wF0_r[k] = tmp;
        tmp = qF_r[k]*wF1_r[k] - qF_i[k]*wF1_i[k] + a1;
        wF1_i[k] = qF_r[k]*wF1_i[k] + qF_i[k]*wF1_r[k];
        wF1_r[k] = tmp;
        tmp = qF_r[k]*wF2_r[k] - qF_i[k]*wF2_i[k] + a2;
        wF2_i[k] = qF_r[k]*wF2_i[k] + qF_i[k]*wF2_r[k];
        wF2_r[k] = tmp;
        tmp = qF_r[k]*wF3_r[k] - qF_i[k]*wF3_i[k] + a3;
        wF3_i[k] = qF_r[k]*wF3_i[k] + qF_i[k]*wF3_r[k];
        wF3_r[k] = tmp;
        tmp = qF_r[k]*wF4_r[k] - qF_i[k]*wF4_i[k] + a4;
        wF4_i[k] = qF_r[k]*wF4_i[k] + qF_i[k]*wF4_r[k];
        wF4_r[k] = tmp;
        tmp = qF_r[k]*wF5_r[k] - qF_i[k]*wF5_i[k] + a5;
        wF5_i[k] = qF_r[k]*wF5_i[k] + qF_i[k]*wF5_r[k];
        wF5_r[k] = tmp;
        tmp = qF_r[k]*wF6_r[k] - qF_i[k]*wF6_i[k] + a6;
        wF6_i[k] = qF_r[k]*wF6_i[k] + qF_i[k]*wF6_r[k];
        wF6_r[k] = tmp;
        tmp = qF_r[k]*wF7_r[k] - qF_i[k]*wF7_i[k] + a7;
        wF7_i[k] = qF_r[k]*wF7_i[k] + qF_i[k]*wF7_r[k];
        wF7_r[k] = tmp;
        tmp = qF_r[k]*wF8_r[k] - qF_i[k]*wF8_i[k] + a8;
        wF8_i[k] = qF_r[k]*wF8_i[k] + qF_i[k]*wF8_r[k];
        wF8_r[k] = tmp;
        tmp = qF_r[k]*wF9_r[k] - qF_i[k]*wF9_i[k] + a9;
        wF9_i[k] = qF_r[k]*wF9_i[k] + qF_i[k]*wF9_r[k];
        wF9_r[k] = tmp;
        tmp = qF_r[k]*wF10_r[k] - qF_i[k]*wF10_i[k] + a10;
        wF10_i[k] = qF_r[k]*wF10_i[k] + qF_i[k]*wF10_r[k];
        wF10_r[k] = tmp;
        tmp = qF_r[k]*wF11_r[k] - qF_i[k]*wF11_i[k] + a11;
        wF11_i[k] = qF_r[k]*wF11_i[k] + qF_i[k]*wF11_r[k];
        wF11_r[k] = tmp;
      end
      b0_7[n & 4095] = s0_7;  b7_0[n & 4095] = s7_0;
      b0_8[n & 4095] = s0_8;  b8_0[n & 4095] = s8_0;
      b0_9[n & 4095] = s0_9;  b9_0[n & 4095] = s9_0;
      b0_10[n & 4095] = s0_10;  b10_0[n & 4095] = s10_0;
      b0_11[n & 4095] = s0_11;  b11_0[n & 4095] = s11_0;
      b1_6[n & 4095] = s1_6;  b6_1[n & 4095] = s6_1;
      b1_8[n & 4095] = s1_8;  b8_1[n & 4095] = s8_1;
      b1_9[n & 4095] = s1_9;  b9_1[n & 4095] = s9_1;
      b1_10[n & 4095] = s1_10;  b10_1[n & 4095] = s10_1;
      b1_11[n & 4095] = s1_11;  b11_1[n & 4095] = s11_1;
      b2_6[n & 4095] = s2_6;  b6_2[n & 4095] = s6_2;
      b2_7[n & 4095] = s2_7;  b7_2[n & 4095] = s7_2;
      b2_9[n & 4095] = s2_9;  b9_2[n & 4095] = s9_2;
      b2_10[n & 4095] = s2_10;  b10_2[n & 4095] = s10_2;
      b2_11[n & 4095] = s2_11;  b11_2[n & 4095] = s11_2;
      b3_6[n & 4095] = s3_6;  b6_3[n & 4095] = s6_3;
      b3_7[n & 4095] = s3_7;  b7_3[n & 4095] = s7_3;
      b3_8[n & 4095] = s3_8;  b8_3[n & 4095] = s8_3;
      b3_10[n & 4095] = s3_10;  b10_3[n & 4095] = s10_3;
      b3_11[n & 4095] = s3_11;  b11_3[n & 4095] = s11_3;
      b4_6[n & 4095] = s4_6;  b6_4[n & 4095] = s6_4;
      b4_7[n & 4095] = s4_7;  b7_4[n & 4095] = s7_4;
      b4_8[n & 4095] = s4_8;  b8_4[n & 4095] = s8_4;
      b4_9[n & 4095] = s4_9;  b9_4[n & 4095] = s9_4;
      b4_11[n & 4095] = s4_11;  b11_4[n & 4095] = s11_4;
      b5_6[n & 4095] = s5_6;  b6_5[n & 4095] = s6_5;
      b5_7[n & 4095] = s5_7;  b7_5[n & 4095] = s7_5;
      b5_8[n & 4095] = s5_8;  b8_5[n & 4095] = s8_5;
      b5_9[n & 4095] = s5_9;  b9_5[n & 4095] = s9_5;
      b5_10[n & 4095] = s5_10;  b10_5[n & 4095] = s10_5;
      for (k=0;k<MR;k=k+1) begin
        tmp = qR_r[k]*wR0_r[k] - qR_i[k]*wR0_i[k] + a0;
        wR0_i[k] = qR_r[k]*wR0_i[k] + qR_i[k]*wR0_r[k];
        wR0_r[k] = tmp;
        tmp = qR_r[k]*wR1_r[k] - qR_i[k]*wR1_i[k] + a1;
        wR1_i[k] = qR_r[k]*wR1_i[k] + qR_i[k]*wR1_r[k];
        wR1_r[k] = tmp;
        tmp = qR_r[k]*wR2_r[k] - qR_i[k]*wR2_i[k] + a2;
        wR2_i[k] = qR_r[k]*wR2_i[k] + qR_i[k]*wR2_r[k];
        wR2_r[k] = tmp;
        tmp = qR_r[k]*wR3_r[k] - qR_i[k]*wR3_i[k] + a3;
        wR3_i[k] = qR_r[k]*wR3_i[k] + qR_i[k]*wR3_r[k];
        wR3_r[k] = tmp;
        tmp = qR_r[k]*wR4_r[k] - qR_i[k]*wR4_i[k] + a4;
        wR4_i[k] = qR_r[k]*wR4_i[k] + qR_i[k]*wR4_r[k];
        wR4_r[k] = tmp;
        tmp = qR_r[k]*wR5_r[k] - qR_i[k]*wR5_i[k] + a5;
        wR5_i[k] = qR_r[k]*wR5_i[k] + qR_i[k]*wR5_r[k];
        wR5_r[k] = tmp;
        tmp = qR_r[k]*wR6_r[k] - qR_i[k]*wR6_i[k] + a6;
        wR6_i[k] = qR_r[k]*wR6_i[k] + qR_i[k]*wR6_r[k];
        wR6_r[k] = tmp;
        tmp = qR_r[k]*wR7_r[k] - qR_i[k]*wR7_i[k] + a7;
        wR7_i[k] = qR_r[k]*wR7_i[k] + qR_i[k]*wR7_r[k];
        wR7_r[k] = tmp;
        tmp = qR_r[k]*wR8_r[k] - qR_i[k]*wR8_i[k] + a8;
        wR8_i[k] = qR_r[k]*wR8_i[k] + qR_i[k]*wR8_r[k];
        wR8_r[k] = tmp;
        tmp = qR_r[k]*wR9_r[k] - qR_i[k]*wR9_i[k] + a9;
        wR9_i[k] = qR_r[k]*wR9_i[k] + qR_i[k]*wR9_r[k];
        wR9_r[k] = tmp;
        tmp = qR_r[k]*wR10_r[k] - qR_i[k]*wR10_i[k] + a10;
        wR10_i[k] = qR_r[k]*wR10_i[k] + qR_i[k]*wR10_r[k];
        wR10_r[k] = tmp;
        tmp = qR_r[k]*wR11_r[k] - qR_i[k]*wR11_i[k] + a11;
        wR11_i[k] = qR_r[k]*wR11_i[k] + qR_i[k]*wR11_r[k];
        wR11_r[k] = tmp;
      end
      if (step_quiet) begin
        for (k=0;k<MR;k=k+1) begin
          dw = (qR_r[k]-1.0)*wR0_r[k] - qR_i[k]*wR0_i[k] + a0;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qR_r[k]-1.0)*wR0_i[k] + qR_i[k]*wR0_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qR_r[k]-1.0)*wR1_r[k] - qR_i[k]*wR1_i[k] + a1;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qR_r[k]-1.0)*wR1_i[k] + qR_i[k]*wR1_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qR_r[k]-1.0)*wR2_r[k] - qR_i[k]*wR2_i[k] + a2;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qR_r[k]-1.0)*wR2_i[k] + qR_i[k]*wR2_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qR_r[k]-1.0)*wR3_r[k] - qR_i[k]*wR3_i[k] + a3;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qR_r[k]-1.0)*wR3_i[k] + qR_i[k]*wR3_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qR_r[k]-1.0)*wR4_r[k] - qR_i[k]*wR4_i[k] + a4;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qR_r[k]-1.0)*wR4_i[k] + qR_i[k]*wR4_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qR_r[k]-1.0)*wR5_r[k] - qR_i[k]*wR5_i[k] + a5;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qR_r[k]-1.0)*wR5_i[k] + qR_i[k]*wR5_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qR_r[k]-1.0)*wR6_r[k] - qR_i[k]*wR6_i[k] + a6;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qR_r[k]-1.0)*wR6_i[k] + qR_i[k]*wR6_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qR_r[k]-1.0)*wR7_r[k] - qR_i[k]*wR7_i[k] + a7;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qR_r[k]-1.0)*wR7_i[k] + qR_i[k]*wR7_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qR_r[k]-1.0)*wR8_r[k] - qR_i[k]*wR8_i[k] + a8;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qR_r[k]-1.0)*wR8_i[k] + qR_i[k]*wR8_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qR_r[k]-1.0)*wR9_r[k] - qR_i[k]*wR9_i[k] + a9;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qR_r[k]-1.0)*wR9_i[k] + qR_i[k]*wR9_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qR_r[k]-1.0)*wR10_r[k] - qR_i[k]*wR10_i[k] + a10;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qR_r[k]-1.0)*wR10_i[k] + qR_i[k]*wR10_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qR_r[k]-1.0)*wR11_r[k] - qR_i[k]*wR11_i[k] + a11;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qR_r[k]-1.0)*wR11_i[k] + qR_i[k]*wR11_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
        end
        for (k=0;k<MX;k=k+1) begin
          dw = (qX_r[k]-1.0)*wX0_r[k] - qX_i[k]*wX0_i[k] + a0;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qX_r[k]-1.0)*wX0_i[k] + qX_i[k]*wX0_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qX_r[k]-1.0)*wX1_r[k] - qX_i[k]*wX1_i[k] + a1;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qX_r[k]-1.0)*wX1_i[k] + qX_i[k]*wX1_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qX_r[k]-1.0)*wX2_r[k] - qX_i[k]*wX2_i[k] + a2;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qX_r[k]-1.0)*wX2_i[k] + qX_i[k]*wX2_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qX_r[k]-1.0)*wX3_r[k] - qX_i[k]*wX3_i[k] + a3;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qX_r[k]-1.0)*wX3_i[k] + qX_i[k]*wX3_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qX_r[k]-1.0)*wX4_r[k] - qX_i[k]*wX4_i[k] + a4;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qX_r[k]-1.0)*wX4_i[k] + qX_i[k]*wX4_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qX_r[k]-1.0)*wX5_r[k] - qX_i[k]*wX5_i[k] + a5;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qX_r[k]-1.0)*wX5_i[k] + qX_i[k]*wX5_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qX_r[k]-1.0)*wX6_r[k] - qX_i[k]*wX6_i[k] + a6;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qX_r[k]-1.0)*wX6_i[k] + qX_i[k]*wX6_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qX_r[k]-1.0)*wX7_r[k] - qX_i[k]*wX7_i[k] + a7;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qX_r[k]-1.0)*wX7_i[k] + qX_i[k]*wX7_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qX_r[k]-1.0)*wX8_r[k] - qX_i[k]*wX8_i[k] + a8;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qX_r[k]-1.0)*wX8_i[k] + qX_i[k]*wX8_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qX_r[k]-1.0)*wX9_r[k] - qX_i[k]*wX9_i[k] + a9;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qX_r[k]-1.0)*wX9_i[k] + qX_i[k]*wX9_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qX_r[k]-1.0)*wX10_r[k] - qX_i[k]*wX10_i[k] + a10;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qX_r[k]-1.0)*wX10_i[k] + qX_i[k]*wX10_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qX_r[k]-1.0)*wX11_r[k] - qX_i[k]*wX11_i[k] + a11;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qX_r[k]-1.0)*wX11_i[k] + qX_i[k]*wX11_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
        end
        for (k=0;k<MT;k=k+1) begin
          dw = (qT_r[k]-1.0)*wT0_r[k] - qT_i[k]*wT0_i[k] + a0;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qT_r[k]-1.0)*wT0_i[k] + qT_i[k]*wT0_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qT_r[k]-1.0)*wT1_r[k] - qT_i[k]*wT1_i[k] + a1;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qT_r[k]-1.0)*wT1_i[k] + qT_i[k]*wT1_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qT_r[k]-1.0)*wT2_r[k] - qT_i[k]*wT2_i[k] + a2;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qT_r[k]-1.0)*wT2_i[k] + qT_i[k]*wT2_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qT_r[k]-1.0)*wT3_r[k] - qT_i[k]*wT3_i[k] + a3;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qT_r[k]-1.0)*wT3_i[k] + qT_i[k]*wT3_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qT_r[k]-1.0)*wT4_r[k] - qT_i[k]*wT4_i[k] + a4;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qT_r[k]-1.0)*wT4_i[k] + qT_i[k]*wT4_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qT_r[k]-1.0)*wT5_r[k] - qT_i[k]*wT5_i[k] + a5;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qT_r[k]-1.0)*wT5_i[k] + qT_i[k]*wT5_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qT_r[k]-1.0)*wT6_r[k] - qT_i[k]*wT6_i[k] + a6;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qT_r[k]-1.0)*wT6_i[k] + qT_i[k]*wT6_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qT_r[k]-1.0)*wT7_r[k] - qT_i[k]*wT7_i[k] + a7;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qT_r[k]-1.0)*wT7_i[k] + qT_i[k]*wT7_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qT_r[k]-1.0)*wT8_r[k] - qT_i[k]*wT8_i[k] + a8;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qT_r[k]-1.0)*wT8_i[k] + qT_i[k]*wT8_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qT_r[k]-1.0)*wT9_r[k] - qT_i[k]*wT9_i[k] + a9;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qT_r[k]-1.0)*wT9_i[k] + qT_i[k]*wT9_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qT_r[k]-1.0)*wT10_r[k] - qT_i[k]*wT10_i[k] + a10;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qT_r[k]-1.0)*wT10_i[k] + qT_i[k]*wT10_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qT_r[k]-1.0)*wT11_r[k] - qT_i[k]*wT11_i[k] + a11;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qT_r[k]-1.0)*wT11_i[k] + qT_i[k]*wT11_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
        end
        for (k=0;k<MF;k=k+1) begin
          dw = (qF_r[k]-1.0)*wF0_r[k] - qF_i[k]*wF0_i[k] + a0;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qF_r[k]-1.0)*wF0_i[k] + qF_i[k]*wF0_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qF_r[k]-1.0)*wF1_r[k] - qF_i[k]*wF1_i[k] + a1;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qF_r[k]-1.0)*wF1_i[k] + qF_i[k]*wF1_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qF_r[k]-1.0)*wF2_r[k] - qF_i[k]*wF2_i[k] + a2;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qF_r[k]-1.0)*wF2_i[k] + qF_i[k]*wF2_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qF_r[k]-1.0)*wF3_r[k] - qF_i[k]*wF3_i[k] + a3;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qF_r[k]-1.0)*wF3_i[k] + qF_i[k]*wF3_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qF_r[k]-1.0)*wF4_r[k] - qF_i[k]*wF4_i[k] + a4;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qF_r[k]-1.0)*wF4_i[k] + qF_i[k]*wF4_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qF_r[k]-1.0)*wF5_r[k] - qF_i[k]*wF5_i[k] + a5;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qF_r[k]-1.0)*wF5_i[k] + qF_i[k]*wF5_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qF_r[k]-1.0)*wF6_r[k] - qF_i[k]*wF6_i[k] + a6;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qF_r[k]-1.0)*wF6_i[k] + qF_i[k]*wF6_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qF_r[k]-1.0)*wF7_r[k] - qF_i[k]*wF7_i[k] + a7;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qF_r[k]-1.0)*wF7_i[k] + qF_i[k]*wF7_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qF_r[k]-1.0)*wF8_r[k] - qF_i[k]*wF8_i[k] + a8;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qF_r[k]-1.0)*wF8_i[k] + qF_i[k]*wF8_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qF_r[k]-1.0)*wF9_r[k] - qF_i[k]*wF9_i[k] + a9;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qF_r[k]-1.0)*wF9_i[k] + qF_i[k]*wF9_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qF_r[k]-1.0)*wF10_r[k] - qF_i[k]*wF10_i[k] + a10;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qF_r[k]-1.0)*wF10_i[k] + qF_i[k]*wF10_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qF_r[k]-1.0)*wF11_r[k] - qF_i[k]*wF11_i[k] + a11;
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
          dw = (qF_r[k]-1.0)*wF11_i[k] + qF_i[k]*wF11_r[k];
          if (dw > 1.0e-11 || dw < -1.0e-11) step_quiet = 1'b0;
        end
      end
      n = n + 1;
      if (step_quiet) quiet_n = quiet_n + 1; else quiet_n = 0;
      ph = 1'b0;
      if (quiet_n >= 28) begin
        step_active = 1'b0;
      end else begin
        step_tick <= #(TSTEP/2.0) ~step_tick;
      end
    end
  end

  // Pole-residue coefficients loaded once at time zero (see NOTE 4).
  function automatic void load_coeffs();
    qR_r[0]=7.34613389499373270e-01; qR_i[0]=0.00000000000000000e+00; rR0_0_r[0]=-1.63221145107541515e-01; rR0_0_i[0]=0.00000000000000000e+00; rR1_1_r[0]=4.26169120247105876e-02; rR1_1_i[0]=0.00000000000000000e+00; rR2_2_r[0]=-1.36104252022664352e-01; rR2_2_i[0]=0.00000000000000000e+00; rR3_3_r[0]=-1.37490802852498067e-01; rR3_3_i[0]=0.00000000000000000e+00; rR4_4_r[0]=3.38159351221011262e-02; rR4_4_i[0]=0.00000000000000000e+00; rR5_5_r[0]=-1.60296691137740310e-01; rR5_5_i[0]=0.00000000000000000e+00; rR6_6_r[0]=-1.66498877773553572e-01; rR6_6_i[0]=0.00000000000000000e+00; rR7_7_r[0]=3.14696811190896888e-02; rR7_7_i[0]=0.00000000000000000e+00; rR8_8_r[0]=-1.34566153667655508e-01; rR8_8_i[0]=0.00000000000000000e+00; rR9_9_r[0]=-1.27760121307350344e-01; rR9_9_i[0]=0.00000000000000000e+00; rR10_10_r[0]=3.52331173309919435e-02; rR10_10_i[0]=0.00000000000000000e+00; rR11_11_r[0]=-1.66233341218026048e-01; rR11_11_i[0]=0.00000000000000000e+00;
    qR_r[1]=9.99685890077495753e-01; qR_i[1]=0.00000000000000000e+00; rR0_0_r[1]=-6.83967999857440279e-08; rR0_0_i[1]=0.00000000000000000e+00; rR1_1_r[1]=-1.20931000106416309e-07; rR1_1_i[1]=0.00000000000000000e+00; rR2_2_r[1]=-1.14130731902621782e-07; rR2_2_i[1]=0.00000000000000000e+00; rR3_3_r[1]=-1.04879917082890300e-07; rR3_3_i[1]=0.00000000000000000e+00; rR4_4_r[1]=-1.24556930622151502e-07; rR4_4_i[1]=0.00000000000000000e+00; rR5_5_r[1]=-6.74291092035981856e-08; rR5_5_i[1]=0.00000000000000000e+00; rR6_6_r[1]=-6.09649558173127706e-08; rR6_6_i[1]=0.00000000000000000e+00; rR7_7_r[1]=-1.19788272364662237e-07; rR7_7_i[1]=0.00000000000000000e+00; rR8_8_r[1]=-1.06723690582588027e-07; rR8_8_i[1]=0.00000000000000000e+00; rR9_9_r[1]=-1.13678039297881863e-07; rR9_9_i[1]=0.00000000000000000e+00; rR10_10_r[1]=-1.22540382213677422e-07; rR10_10_i[1]=0.00000000000000000e+00; rR11_11_r[1]=-6.26124182341373363e-08; rR11_11_i[1]=0.00000000000000000e+00;
    qR_r[2]=9.54692240705552253e-01; qR_i[2]=8.07132692648118125e-04; rR0_0_r[2]=3.13289274071140503e-02; rR0_0_i[2]=1.74589711340180587e-01; rR1_1_r[2]=1.52301001104457531e-02; rR1_1_i[2]=-1.77634094934826896e-02; rR2_2_r[2]=2.45292928313914776e-02; rR2_2_i[2]=1.20062632572787639e-01; rR3_3_r[2]=2.46371001974081301e-02; rR3_3_i[2]=1.21691787576279215e-01; rR4_4_r[2]=1.55346466382953775e-02; rR4_4_i[2]=-1.30006249757763058e-02; rR5_5_r[2]=3.12028800631982996e-02; rR5_5_i[2]=1.72593117868876655e-01; rR6_6_r[2]=3.14612001076886166e-02; rR6_6_i[2]=1.76588557519508110e-01; rR7_7_r[2]=1.56142605226619133e-02; rR7_7_i[2]=-1.17942395560687967e-02; rR8_8_r[2]=2.45046584456723587e-02; rR8_8_i[2]=1.19621972491944104e-01; rR9_9_r[2]=2.42083613153487275e-02; rR9_9_i[2]=1.14996847742672742e-01; rR10_10_r[2]=1.54671380788869491e-02; rR10_10_i[2]=-1.40988344421849911e-02; rR11_11_r[2]=3.14353596029499013e-02; rR11_11_i[2]=1.76190540162396242e-01;
    qR_r[3]=9.49460858362788707e-01; qR_i[3]=8.21468703098895831e-02; rR0_0_r[3]=7.42229119045798025e-03; rR0_0_i[3]=2.12360229277402859e-03; rR1_1_r[3]=-2.54625218638867036e-02; rR1_1_i[3]=8.96358169081110275e-03; rR2_2_r[3]=-2.23620028818056378e-02; rR2_2_i[3]=-5.41510091219650665e-03; rR3_3_r[3]=-2.23681777680728583e-02; rR3_3_i[3]=-5.63826739137502156e-03; rR4_4_r[3]=-2.55638976098334740e-02; rR4_4_i[3]=8.43650285426764297e-03; rR5_5_r[3]=7.44590235197797445e-03; rR5_5_i[3]=2.34661860331177464e-03; rR6_6_r[3]=7.37869802580499914e-03; rR6_6_i[3]=1.87298764983251007e-03; rR7_7_r[3]=-2.56003430213044662e-02; rR7_7_i[3]=8.29223664115099311e-03; rR8_8_r[3]=-2.23475985193969384e-02; rR8_8_i[3]=-5.39499296860952021e-03; rR9_9_r[3]=-2.22852298375309683e-02; rR9_9_i[3]=-4.85565261942814443e-03; rR10_10_r[3]=-2.55600877699680290e-02; rR10_10_i[3]=8.55240214680993288e-03; rR11_11_r[3]=7.37742127190598763e-03; rR11_11_i[3]=1.92599483382530209e-03;
    qR_r[4]=9.47498294492813753e-01; qR_i[4]=9.86904977715882120e-02; rR0_0_r[4]=4.76601939668445801e-02; rR0_0_i[4]=6.51299042585740551e-03; rR1_1_r[4]=5.58958497983308641e-02; rR1_1_i[4]=1.53261950604600215e-02; rR2_2_r[4]=6.87871191616367533e-02; rR2_2_i[4]=1.92707115781891695e-02; rR3_3_r[4]=6.90117550675429098e-02; rR3_3_i[4]=1.93433788091630435e-02; rR4_4_r[4]=5.64522319558993235e-02; rR4_4_i[4]=1.53762140029658021e-02; rR5_5_r[4]=4.74312768287973169e-02; rR5_5_i[4]=6.46865765351786401e-03; rR6_6_r[4]=4.79247707149165827e-02; rR6_6_i[4]=6.54760984410012251e-03; rR7_7_r[4]=5.66089156805807889e-02; rR7_7_i[4]=1.53814192137560774e-02; rR8_8_r[4]=6.87642636678696684e-02; rR8_8_i[4]=1.92864723557916173e-02; rR9_9_r[4]=6.82082322094475085e-02; rR9_9_i[4]=1.91812875883581625e-02; rR10_10_r[4]=5.63369450598788443e-02; rR10_10_i[4]=1.53443746203380214e-02; rR11_11_r[4]=4.78723999022201002e-02; rR11_11_i[4]=6.52731676597950727e-03;
    qR_r[5]=9.35678038063070816e-01; qR_i[5]=1.72400767924041659e-01; rR0_0_r[5]=1.68586680380443596e-02; rR0_0_i[5]=3.66035721246144516e-02; rR1_1_r[5]=-1.93387690248283499e-02; rR1_1_i[5]=6.93965246406946651e-02; rR2_2_r[5]=-1.92547946105799464e-02; rR2_2_i[5]=6.38987368739938194e-02; rR3_3_r[5]=-1.93132194252510214e-02; rR3_3_i[5]=6.36314172591394139e-02; rR4_4_r[5]=-1.97298957511419237e-02; rR4_4_i[5]=6.89179932071297130e-02; rR5_5_r[5]=1.69825610412352897e-02; rR5_5_i[5]=3.68284847290737197e-02; rR6_6_r[5]=1.66997135886157583e-02; rR6_6_i[5]=3.63502761493338031e-02; rR7_7_r[5]=-1.98523075208728861e-02; rR7_7_i[5]=6.87800832105876225e-02; rR8_8_r[5]=-1.92032384489920459e-02; rR8_8_i[5]=6.38818134985233432e-02; rR9_9_r[5]=-1.89075961829149007e-02; rR9_9_i[5]=6.44301815072117756e-02; rR10_10_r[5]=-1.96792495213363935e-02; rR10_10_i[5]=6.90348932930015952e-02; rR11_11_r[5]=1.67077644281901638e-02; rR11_11_i[5]=3.64167072124151683e-02;
    qR_r[6]=9.43032529391177543e-01; qR_i[6]=1.92693750643546602e-01; rR0_0_r[6]=5.94906713279622426e-03; rR0_0_i[6]=5.30541744991806438e-03; rR1_1_r[6]=-3.00576233328511385e-03; rR1_1_i[6]=1.45118350807704345e-02; rR2_2_r[6]=-3.74630022638087383e-03; rR2_2_i[6]=7.90698938914625483e-03; rR3_3_r[6]=-3.62693923731386217e-03; rR3_3_i[6]=7.86463965621215892e-03; rR4_4_r[6]=-2.82628853394821826e-03; rR4_4_i[6]=1.43031293492598167e-02; rR5_5_r[6]=5.85748556031708435e-03; rR5_5_i[6]=5.37604637265911775e-03; rR6_6_r[6]=6.05002476271601555e-03; rR6_6_i[6]=5.21635304669029829e-03; rR7_7_r[6]=-2.77366078013538625e-03; rR7_7_i[6]=1.42373625644012531e-02; rR8_8_r[6]=-3.73133282281754844e-03; rR8_8_i[6]=7.92842429707353580e-03; rR9_9_r[6]=-3.95498114035348902e-03; rR9_9_i[6]=8.09760815945431527e-03; rR10_10_r[6]=-2.87431868525696993e-03; rR10_10_i[6]=1.43338724242777597e-02; rR11_11_r[6]=6.01924063400180540e-03; rR11_11_i[6]=5.22360899229235790e-03;
    qR_r[7]=9.14755375640433743e-01; qR_i[7]=2.30199290371539356e-01; rR0_0_r[7]=-5.53859440203428033e-02; rR0_0_i[7]=-2.14130930251160631e-02; rR1_1_r[7]=-8.42011757825392865e-02; rR1_1_i[7]=-5.80439686443799466e-02; rR2_2_r[7]=-9.71304266900469560e-02; rR2_2_i[7]=-7.68015364551919155e-02; rR3_3_r[7]=-9.68952174660802218e-02; rR3_3_i[7]=-7.71256260775623481e-02; rR4_4_r[7]=-8.41980715454520579e-02; rR4_4_i[7]=-5.89402255651178889e-02; rR5_5_r[7]=-5.54786781487714292e-02; rR5_5_i[7]=-2.10586932680573366e-02; rR6_6_r[7]=-5.53072315637243503e-02; rR6_6_i[7]=-2.18442186601588220e-02; rR7_7_r[7]=-8.41968332787384616e-02; rR7_7_i[7]=-5.92132910154544514e-02; rR8_8_r[7]=-9.70263832259030817e-02; rR8_8_i[7]=-7.67741842087276971e-02; rR9_9_r[7]=-9.72537446496672398e-02; rR9_9_i[7]=-7.59158416069107139e-02; rR10_10_r[7]=-8.42671298978155542e-02; rR10_10_i[7]=-5.87675805131237100e-02; rR11_11_r[7]=-5.53766184510724527e-02; rR11_11_i[7]=-2.17748358264400060e-02;
    qR_r[8]=9.04152908792702825e-01; qR_i[8]=2.78094871770907859e-01; rR0_0_r[8]=3.48639036692938997e-02; rR0_0_i[8]=-2.39750520107076225e-02; rR1_1_r[8]=9.19082905996555224e-04; rR1_1_i[8]=1.99201961995241518e-02; rR2_2_r[8]=4.91711350499193702e-03; rR2_2_i[8]=-4.77316418759170039e-02; rR3_3_r[8]=5.16012478117308746e-03; rR3_3_i[8]=-4.81705838644226683e-02; rR4_4_r[8]=7.52018827547338187e-04; rR4_4_i[8]=1.89051050805198427e-02; rR5_5_r[8]=3.48017473295311741e-02; rR5_5_i[8]=-2.35647242347355075e-02; rR6_6_r[8]=3.48864784983641818e-02; rR6_6_i[8]=-2.44959219057048483e-02; rR7_7_r[8]=7.03009996097273340e-04; rR7_7_i[8]=1.85934839365100892e-02; rR8_8_r[8]=5.05628693441888006e-03; rR8_8_i[8]=-4.77592910160674552e-02; rR9_9_r[8]=4.93319047234456586e-03; rR9_9_i[8]=-4.67276876797068294e-02; rR10_10_r[8]=6.73617909849084907e-04; rR10_10_i[8]=1.90976209040589415e-02; rR11_11_r[8]=3.48054765702523264e-02; rR11_11_i[8]=-2.44086818263102787e-02;
    qR_r[9]=9.02276534060854729e-01; qR_i[9]=3.06259101401349709e-01; rR0_0_r[9]=1.79510744684568718e-03; rR0_0_i[9]=-2.94669858724548074e-02; rR1_1_r[9]=1.71784589135516898e-02; rR1_1_i[9]=-5.53030768004163995e-02; rR2_2_r[9]=3.42487300329919822e-02; rR2_2_i[9]=-5.72332829772604218e-02; rR3_3_r[9]=3.45632323879989239e-02; rR3_3_i[9]=-5.72536684237317170e-02; rR4_4_r[9]=1.75822796786242359e-02; rR4_4_i[9]=-5.56956006351588609e-02; rR5_5_r[9]=1.58944279284232233e-03; rR5_5_i[9]=-2.93722647391643360e-02; rR6_6_r[9]=2.05277811673058906e-03; rR6_6_i[9]=-2.96208504268037805e-02; rR7_7_r[9]=1.77047270860534803e-02; rR7_7_i[9]=-5.58189364499442203e-02; rR8_8_r[9]=3.43378820994943226e-02; rR8_8_i[9]=-5.71800181936193350e-02; rR9_9_r[9]=3.37990481196390607e-02; rR9_9_i[9]=-5.69147097774871727e-02; rR10_10_r[9]=1.74761453325074367e-02; rR10_10_i[9]=-5.56826720934837024e-02; rR11_11_r[9]=1.98544446312087352e-03; rR11_11_i[9]=-2.96343619083924599e-02;
    qR_r[10]=8.56142900564561216e-01; qR_i[10]=3.45498059360668019e-01; rR0_0_r[10]=1.12870690366260976e-01; rR0_0_i[10]=6.41509570751375019e-02; rR1_1_r[10]=-4.06193957396859453e-03; rR1_1_i[10]=3.76485211300779180e-02; rR2_2_r[10]=1.58294553469845889e-01; rR2_2_i[10]=5.33597141318407041e-03; rR3_3_r[10]=1.59888552576251924e-01; rR3_3_i[10]=5.36545542474184140e-03; rR4_4_r[10]=-2.47746837223801171e-03; rR4_4_i[10]=3.53407162650456394e-02; rR5_5_r[10]=1.11957836887932330e-01; rR5_5_i[10]=6.47376393768454850e-02; rR6_6_r[10]=1.14065297514430841e-01; rR6_6_i[10]=6.32964349931619680e-02; rR7_7_r[10]=-1.93494163292593576e-03; rR7_7_i[10]=3.45765018097142149e-02; rR8_8_r[10]=1.58907191473263015e-01; rR8_8_i[10]=5.78962693366717393e-03; rR9_9_r[10]=1.56436625400215829e-01; rR9_9_i[10]=7.21229330724614762e-03; rR10_10_r[10]=-2.90803178431689414e-03; rR10_10_i[10]=3.54712913570129559e-02; rR11_11_r[10]=1.13727261729993118e-01; rR11_11_i[10]=6.32341073313077012e-02;
    qR_r[11]=8.84741039830136300e-01; qR_i[11]=3.97838540118659767e-01; rR0_0_r[11]=8.17397119430804419e-06; rR0_0_i[11]=3.64212456613595664e-04; rR1_1_r[11]=-3.69300705930437266e-05; rR1_1_i[11]=1.39594413494144786e-04; rR2_2_r[11]=-8.41938969692097210e-04; rR2_2_i[11]=9.49303560304076114e-04; rR3_3_r[11]=-7.83725035554964228e-04; rR3_3_i[11]=8.98962870075702245e-04; rR4_4_r[11]=-5.71789765785299373e-05; rR4_4_i[11]=3.20370766790790325e-05; rR5_5_r[11]=-3.84981493384369038e-06; rR5_5_i[11]=4.07982104740458966e-04; rR6_6_r[11]=2.06467334610139178e-05; rR6_6_i[11]=3.02901006651646579e-04; rR7_7_r[11]=-6.63415977004783245e-05; rR7_7_i[11]=-6.96486984199428813e-06; rR8_8_r[11]=-8.05898285991023711e-04; rR8_8_i[11]=9.37790501825175793e-04; rR9_9_r[11]=-8.46956940890361879e-04; rR9_9_i[11]=1.05243374815309023e-03; rR10_10_r[11]=-6.83560345934029653e-05; rR10_10_i[11]=4.68755245370964846e-05; rR11_11_r[11]=7.27555281034868194e-06; rR11_11_i[11]=3.11817065535289041e-04;
    qR_r[12]=8.56850503281497922e-01; qR_i[12]=3.94290707555613851e-01; rR0_0_r[12]=-4.40429311938471194e-02; rR0_0_i[12]=1.28543304657611525e-02; rR1_1_r[12]=1.46656473547760458e-02; rR1_1_i[12]=-2.60314740263371432e-02; rR2_2_r[12]=-8.14030757929331910e-04; rR2_2_i[12]=4.54481173982812653e-02; rR3_3_r[12]=-8.18061517382291984e-04; rR3_3_i[12]=4.62750454124141522e-02; rR4_4_r[12]=1.57929465658652457e-02; rR4_4_i[12]=-2.54580821145241748e-02; rR5_5_r[12]=-4.43405085093650161e-02; rR5_5_i[12]=1.24493386224066079e-02; rR6_6_r[12]=-4.35981881649398356e-02; rR6_6_i[12]=1.33921429306004935e-02; rR7_7_r[12]=1.62015376831168637e-02; rR7_7_i[12]=-2.52449253162684642e-02; rR8_8_r[12]=-1.00912474768231138e-03; rR8_8_i[12]=4.58370749623267376e-02; rR9_9_r[12]=-1.71730390977927892e-03; rR9_9_i[12]=4.47077217737117880e-02; rR10_10_r[12]=1.57378743572532294e-02; rR10_10_i[12]=-2.56468195638422831e-02; rR11_11_r[12]=-4.35747136831548323e-02; rR11_11_i[12]=1.32174621276045460e-02;
    qR_r[13]=8.44097418647721254e-01; qR_i[13]=4.58877662243607098e-01; rR0_0_r[13]=-9.58311908263585646e-04; rR0_0_i[13]=-6.99796035432578758e-03; rR1_1_r[13]=-6.30246237152714845e-03; rR1_1_i[13]=-4.17464389514780009e-03; rR2_2_r[13]=1.35022634945739092e-03; rR2_2_i[13]=-1.24898590415158384e-02; rR3_3_r[13]=1.47436751249134979e-03; rR3_3_i[13]=-1.24064116074167948e-02; rR4_4_r[13]=-6.14851928926364848e-03; rR4_4_i[13]=-4.29853136675607383e-03; rR5_5_r[13]=-1.03883240179790718e-03; rR5_5_i[13]=-6.98994803912897453e-03; rR6_6_r[13]=-8.44762504017198082e-04; rR6_6_i[13]=-7.01918442206354940e-03; rR7_7_r[13]=-6.08176396557266394e-03; rR7_7_i[13]=-4.34766920748487062e-03; rR8_8_r[13]=1.40613032833220345e-03; rR8_8_i[13]=-1.24215909093514116e-02; rR9_9_r[13]=1.19229755098130630e-03; rR9_9_i[13]=-1.24189703091974069e-02; rR10_10_r[13]=-6.17516460205282114e-03; rR10_10_i[13]=-4.30986767906120505e-03; rR11_11_r[13]=-8.69916373553262525e-04; rR11_11_i[13]=-7.03974690582397002e-03;
    qR_r[14]=8.19821689826702560e-01; qR_i[14]=4.81997450355015622e-01; rR0_0_r[14]=4.86648743703003896e-03; rR0_0_i[14]=1.17906725668356915e-02; rR1_1_r[14]=2.97262411800558596e-02; rR1_1_i[14]=1.78794138991966549e-02; rR2_2_r[14]=2.36855657005934500e-02; rR2_2_i[14]=5.48050524229933000e-02; rR3_3_r[14]=2.37667188305227851e-02; rR3_3_i[14]=5.50988030172089374e-02; rR4_4_r[14]=3.01190787185953435e-02; rR4_4_i[14]=1.78482357251880212e-02; rR5_5_r[14]=4.73311466750893622e-03; rR5_5_i[14]=1.17038034394247280e-02; rR6_6_r[14]=5.07383656230032780e-03; rR6_6_i[14]=1.18943534023642494e-02; rR7_7_r[14]=3.02930777401661244e-02; rR7_7_i[14]=1.78553996600310724e-02; rR8_8_r[14]=2.36911621818518478e-02; rR8_8_i[14]=5.50029852255014690e-02; rR9_9_r[14]=2.33567692788469901e-02; rR9_9_i[14]=5.47466186336888899e-02; rR10_10_r[14]=3.00983401848406197e-02; rR10_10_i[14]=1.78022006225905423e-02; rR11_11_r[14]=5.06295295986449161e-03; rR11_11_i[14]=1.18280628895639298e-02;
    qR_r[15]=7.86309266047383160e-01; qR_i[15]=5.36054895703383050e-01; rR0_0_r[15]=-1.43646777564786290e-02; rR0_0_i[15]=-2.94885665091779462e-03; rR1_1_r[15]=-3.98796987952861060e-02; rR1_1_i[15]=1.10933264223199088e-02; rR2_2_r[15]=-2.94913138846809933e-02; rR2_2_i[15]=4.75885738634650689e-03; rR3_3_r[15]=-2.91171393784556351e-02; rR3_3_i[15]=4.83683462490661943e-03; rR4_4_r[15]=-3.97812661826493774e-02; rR4_4_i[15]=1.06544309461109755e-02; rR5_5_r[15]=-1.45223530462089898e-02; rR5_5_i[15]=-2.87070143249622657e-03; rR6_6_r[15]=-1.41436867341259084e-02; rR6_6_i[15]=-3.14030484559633385e-03; rR7_7_r[15]=-3.96809515379309349e-02; rR7_7_i[15]=1.04557586294929169e-02; rR8_8_r[15]=-2.92032238175291420e-02; rR8_8_i[15]=4.86326166254006341e-03; rR9_9_r[15]=-2.96586807030351091e-02; rR9_9_i[15]=5.05949995820915380e-03; rR10_10_r[15]=-3.98251361282106198e-02; rR10_10_i[15]=1.06410036580332247e-02; rR11_11_r[15]=-1.42183918336226990e-02; rR11_11_i[15]=-3.16568452546933882e-03;
    qR_r[16]=7.66808200693331665e-01; qR_i[16]=5.62577005890887771e-01; rR0_0_r[16]=1.65528629759899570e-02; rR0_0_i[16]=7.87412001882990299e-03; rR1_1_r[16]=1.78160663593719786e-02; rR1_1_i[16]=6.79153820381669070e-03; rR2_2_r[16]=-6.89244207891226359e-04; rR2_2_i[16]=3.72168233568609189e-02; rR3_3_r[16]=-4.05471482325551319e-04; rR3_3_i[16]=3.78167403454555198e-02; rR4_4_r[16]=1.84341069882515661e-02; rR4_4_i[16]=6.44421943982819139e-03; rR5_5_r[16]=1.63284059425772982e-02; rR5_5_i[16]=7.74041923610895802e-03; rR6_6_r[16]=1.70337284514464303e-02; rR6_6_i[16]=7.98315839486970179e-03; rR7_7_r[16]=1.88130201056800964e-02; rR7_7_i[16]=6.38503335474660799e-03; rR8_8_r[16]=-5.21311404353460217e-04; rR8_8_i[16]=3.77608511231735458e-02; rR9_9_r[16]=-1.16652362947316027e-03; rR9_9_i[16]=3.73428443670788535e-02; rR10_10_r[16]=1.84336486040133501e-02; rR10_10_i[16]=6.37403057581068574e-03; rR11_11_r[16]=1.69843093441603213e-02; rR11_11_i[16]=7.86170130106478814e-03;
    qR_r[17]=7.49053627615954620e-01; qR_i[17]=5.89817966921521997e-01; rR0_0_r[17]=-1.02590569312992329e-02; rR0_0_i[17]=-8.08068893124086994e-03; rR1_1_r[17]=-1.27437005037311663e-02; rR1_1_i[17]=-3.18811168389586258e-02; rR2_2_r[17]=-1.50511617904522527e-02; rR2_2_i[17]=-3.59218951167872280e-02; rR3_3_r[17]=-1.53352343655802480e-02; rR3_3_i[17]=-3.54652051725625125e-02; rR4_4_r[17]=-1.22633240139194775e-02; rR4_4_i[17]=-3.17180441153849316e-02; rR5_5_r[17]=-1.02582612549546801e-02; rR5_5_i[17]=-8.24698872533653066e-03; rR6_6_r[17]=-1.01187012118898155e-02; rR6_6_i[17]=-7.72956343408555055e-03; rR7_7_r[17]=-1.20689183906835494e-02; rR7_7_i[17]=-3.15041433780898633e-02; rR8_8_r[17]=-1.53546716837396711e-02; rR8_8_i[17]=-3.55326831952171157e-02; rR9_9_r[17]=-1.53378153817724586e-02; rR9_9_i[17]=-3.60819819321216359e-02; rR10_10_r[17]=-1.22105098271985419e-02; rR10_10_i[17]=-3.17270609495761829e-02; rR11_11_r[17]=-1.00647061908503716e-02; rR11_11_i[17]=-7.82272871556806935e-03;
    qR_r[18]=7.16892921832927965e-01; qR_i[18]=6.32241495220354333e-01; rR0_0_r[18]=1.07882318466867994e-02; rR0_0_i[18]=1.13270941348690233e-02; rR1_1_r[18]=1.46914414148481935e-02; rR1_1_i[18]=1.91809910742649498e-02; rR2_2_r[18]=1.67900491702610436e-03; rR2_2_i[18]=8.81831231353233380e-03; rR3_3_r[18]=1.53276862522244337e-03; rR3_3_i[18]=9.31399448268239137e-03; rR4_4_r[18]=1.51262539567954962e-02; rR4_4_i[18]=1.90600135859720771e-02; rR5_5_r[18]=1.07556982742611287e-02; rR5_5_i[18]=1.12219479615162741e-02; rR6_6_r[18]=1.10211840306422733e-02; rR6_6_i[18]=1.15985820500113870e-02; rR7_7_r[18]=1.53670285163071321e-02; rR7_7_i[18]=1.91857228851857291e-02; rR8_8_r[18]=1.47151816809731450e-03; rR8_8_i[18]=9.30756372315254092e-03; rR9_9_r[18]=1.41609716048351130e-03; rR9_9_i[18]=8.89814861066910018e-03; rR10_10_r[18]=1.51989278107729549e-02; rR10_10_i[18]=1.90749830801345832e-02; rR11_11_r[18]=1.10401904340638388e-02; rR11_11_i[18]=1.14870711689119640e-02;
    qR_r[19]=6.96350651602085646e-01; qR_i[19]=6.61461022958691025e-01; rR0_0_r[19]=-1.03013271710928733e-02; rR0_0_i[19]=-3.88826093544266185e-03; rR1_1_r[19]=-6.81294008971650069e-03; rR1_1_i[19]=-9.15759093564729593e-03; rR2_2_r[19]=-5.11251385253392327e-05; rR2_2_i[19]=-4.84453784761132000e-03; rR3_3_r[19]=-5.67878832850259312e-04; rR3_3_i[19]=-4.68632006094812925e-03; rR4_4_r[19]=-6.39286743903931445e-03; rR4_4_i[19]=-8.96098417861718698e-03; rR5_5_r[19]=-1.02424902487388125e-02; rR5_5_i[19]=-3.93848793946503708e-03; rR6_6_r[19]=-1.03945620021906656e-02; rR6_6_i[19]=-3.52383134064187175e-03; rR7_7_r[19]=-6.36013571877360080e-03; rR7_7_i[19]=-8.67563206188916476e-03; rR8_8_r[19]=-6.28684310529096916e-04; rR8_8_i[19]=-4.73781144191295217e-03; rR9_9_r[19]=-3.60740835588487798e-04; rR9_9_i[19]=-4.91911558016303995e-03; rR10_10_r[19]=-6.38842732833131734e-03; rR10_10_i[19]=-8.85237877291996690e-03; rR11_11_r[19]=-1.02771339006237430e-02; rR11_11_i[19]=-3.57873158526518997e-03;
    qR_r[20]=6.78050597090951723e-01; qR_i[20]=7.02525769790909416e-01; rR0_0_r[20]=1.83755869547776933e-03; rR0_0_i[20]=9.08935398666084883e-04; rR1_1_r[20]=-6.72706542523505958e-04; rR1_1_i[20]=1.86726397390699636e-03; rR2_2_r[20]=1.07141015072108908e-04; rR2_2_i[20]=-5.26610258942740352e-04; rR3_3_r[20]=-2.04752827438032609e-04; rR3_3_i[20]=-6.61608369419763387e-04; rR4_4_r[20]=-4.10566828473999594e-04; rR4_4_i[20]=2.10529383182967962e-03; rR5_5_r[20]=1.83261774063791963e-03; rR5_5_i[20]=9.23840814911885467e-04; rR6_6_r[20]=1.62270054709329897e-03; rR6_6_i[20]=1.04395613393903908e-03; rR7_7_r[20]=-5.21250011116286180e-04; rR7_7_i[20]=2.24755602400351050e-03; rR8_8_r[20]=-2.25767994539197939e-04; rR8_8_i[20]=-7.27208552390982586e-04; rR9_9_r[20]=-1.52518346754269997e-04; rR9_9_i[20]=-7.00617442278810855e-04; rR10_10_r[20]=-5.02404880048519542e-04; rR10_10_i[20]=2.15735209553338022e-03; rR11_11_r[20]=1.70989956547917127e-03; rR11_11_i[20]=1.07493302869399372e-03;
    qX_r[0]=9.47627728449420448e-01; qX_i[0]=0.00000000000000000e+00; rX0_1_r[0]=-1.42686390964632870e-01; rX0_1_i[0]=0.00000000000000000e+00; rX0_2_r[0]=-1.24629616280104549e-01; rX0_2_i[0]=0.00000000000000000e+00; rX0_3_r[0]=-3.82929526443352541e-01; rX0_3_i[0]=0.00000000000000000e+00; rX0_4_r[0]=-7.23882811223999223e-01; rX0_4_i[0]=0.00000000000000000e+00; rX0_5_r[0]=-6.21037374380900564e-01; rX0_5_i[0]=0.00000000000000000e+00; rX1_2_r[0]=-4.45719668452469298e-01; rX1_2_i[0]=0.00000000000000000e+00; rX1_3_r[0]=-6.35507851730714668e-01; rX1_3_i[0]=0.00000000000000000e+00; rX1_4_r[0]=-6.81189763462224041e-01; rX1_4_i[0]=0.00000000000000000e+00; rX1_5_r[0]=-7.54984067250948021e-01; rX1_5_i[0]=0.00000000000000000e+00; rX2_3_r[0]=-8.52843883357378596e-01; rX2_3_i[0]=0.00000000000000000e+00; rX2_4_r[0]=-5.62457079818808547e-01; rX2_4_i[0]=0.00000000000000000e+00; rX2_5_r[0]=-3.95244339322080362e-01; rX2_5_i[0]=0.00000000000000000e+00; rX3_4_r[0]=-4.93632780376248581e-01; rX3_4_i[0]=0.00000000000000000e+00; rX3_5_r[0]=-1.96279560859481894e-01; rX3_5_i[0]=0.00000000000000000e+00; rX4_5_r[0]=-1.47102176551064168e-01; rX4_5_i[0]=0.00000000000000000e+00; rX6_7_r[0]=-1.22423969843613256e-01; rX6_7_i[0]=0.00000000000000000e+00; rX6_8_r[0]=-2.32941021191724357e-01; rX6_8_i[0]=0.00000000000000000e+00; rX6_9_r[0]=-3.62373090660329411e-01; rX6_9_i[0]=0.00000000000000000e+00; rX6_10_r[0]=-7.47098094957052261e-01; rX6_10_i[0]=0.00000000000000000e+00; rX6_11_r[0]=-5.90956326339009186e-01; rX6_11_i[0]=0.00000000000000000e+00; rX7_8_r[0]=-4.57141534902124447e-01; rX7_8_i[0]=0.00000000000000000e+00; rX7_9_r[0]=-6.60772916684442380e-01; rX7_9_i[0]=0.00000000000000000e+00; rX7_10_r[0]=-8.29503035929872401e-01; rX7_10_i[0]=0.00000000000000000e+00; rX7_11_r[0]=-7.68470377864312604e-01; rX7_11_i[0]=0.00000000000000000e+00; rX8_9_r[0]=-8.37539471209529873e-01; rX8_9_i[0]=0.00000000000000000e+00; rX8_10_r[0]=-5.51763375030132952e-01; rX8_10_i[0]=0.00000000000000000e+00; rX8_11_r[0]=-3.75743730016688704e-01; rX8_11_i[0]=0.00000000000000000e+00; rX9_10_r[0]=-5.01794266982077075e-01; rX9_10_i[0]=0.00000000000000000e+00; rX9_11_r[0]=-1.34078858241857835e-01; rX9_11_i[0]=0.00000000000000000e+00; rX10_11_r[0]=-2.05216522686643504e-01; rX10_11_i[0]=0.00000000000000000e+00;
    qX_r[1]=9.53700764501778764e-01; qX_i[1]=0.00000000000000000e+00; rX0_1_r[1]=4.07404296862328985e-02; rX0_1_i[1]=0.00000000000000000e+00; rX0_2_r[1]=5.22363923051592030e-02; rX0_2_i[1]=0.00000000000000000e+00; rX0_3_r[1]=1.45915370184177939e-01; rX0_3_i[1]=0.00000000000000000e+00; rX0_4_r[1]=2.75509332054864664e-01; rX0_4_i[1]=0.00000000000000000e+00; rX0_5_r[1]=2.32930522123434403e-01; rX0_5_i[1]=0.00000000000000000e+00; rX1_2_r[1]=1.55186979302453204e-01; rX1_2_i[1]=0.00000000000000000e+00; rX1_3_r[1]=2.47862133476038721e-01; rX1_3_i[1]=0.00000000000000000e+00; rX1_4_r[1]=2.55576658583055338e-01; rX1_4_i[1]=0.00000000000000000e+00; rX1_5_r[1]=2.87646133316034280e-01; rX1_5_i[1]=0.00000000000000000e+00; rX2_3_r[1]=3.06511091188809981e-01; rX2_3_i[1]=0.00000000000000000e+00; rX2_4_r[1]=2.19660834999071714e-01; rX2_4_i[1]=0.00000000000000000e+00; rX2_5_r[1]=1.50735408072468630e-01; rX2_5_i[1]=0.00000000000000000e+00; rX3_4_r[1]=1.73659577065526621e-01; rX3_4_i[1]=0.00000000000000000e+00; rX3_5_r[1]=7.99372208595146294e-02; rX3_5_i[1]=0.00000000000000000e+00; rX4_5_r[1]=4.23800875929527601e-02; rX4_5_i[1]=0.00000000000000000e+00; rX6_7_r[1]=3.29119059898023772e-02; rX6_7_i[1]=0.00000000000000000e+00; rX6_8_r[1]=9.38781124184338289e-02; rX6_8_i[1]=0.00000000000000000e+00; rX6_9_r[1]=1.37928204837994839e-01; rX6_9_i[1]=0.00000000000000000e+00; rX6_10_r[1]=2.84532522957332779e-01; rX6_10_i[1]=0.00000000000000000e+00; rX6_11_r[1]=2.21324054009696319e-01; rX6_11_i[1]=0.00000000000000000e+00; rX7_8_r[1]=1.59712136241450503e-01; rX7_8_i[1]=0.00000000000000000e+00; rX7_9_r[1]=2.57541139869750357e-01; rX7_9_i[1]=0.00000000000000000e+00; rX7_10_r[1]=3.12735340524360583e-01; rX7_10_i[1]=0.00000000000000000e+00; rX7_11_r[1]=2.92746130993102094e-01; rX7_11_i[1]=0.00000000000000000e+00; rX8_9_r[1]=3.00632119142062226e-01; rX8_9_i[1]=0.00000000000000000e+00; rX8_10_r[1]=2.15446087494065769e-01; rX8_10_i[1]=0.00000000000000000e+00; rX8_11_r[1]=1.43214568357021871e-01; rX8_11_i[1]=0.00000000000000000e+00; rX9_10_r[1]=1.76785959235259166e-01; rX9_10_i[1]=0.00000000000000000e+00; rX9_11_r[1]=5.58568663166278540e-02; rX9_11_i[1]=0.00000000000000000e+00; rX10_11_r[1]=6.48833917706581609e-02; rX10_11_i[1]=0.00000000000000000e+00;
    qX_r[2]=9.12399496870847648e-01; qX_i[2]=7.94628439899311076e-03; rX0_1_r[2]=2.08173886508002948e-01; rX0_1_i[2]=-1.84797251417386760e-01; rX0_2_r[2]=1.34368724560139624e-01; rX0_2_i[2]=-1.81062325180701367e-01; rX0_3_r[2]=-5.09099315556625132e-01; rX0_3_i[2]=-4.63483956907662886e+00; rX0_4_r[2]=-1.15212766692404700e+00; rX0_4_i[2]=-9.53474042070872585e+00; rX0_5_r[2]=-1.17566311482338803e+00; rX0_5_i[2]=-8.78602441608048501e+00; rX1_2_r[2]=-2.51422692852952268e-01; rX1_2_i[2]=-4.15884179354645678e+00; rX1_3_r[2]=-6.52290344165110780e-01; rX1_3_i[2]=-6.85738364546163393e+00; rX1_4_r[2]=-1.14857009840965785e+00; rX1_4_i[2]=-9.13351861179796387e+00; rX1_5_r[2]=-1.19956698144605012e+00; rX1_5_i[2]=-9.93068835578553966e+00; rX2_3_r[2]=-1.10351966789067557e+00; rX2_3_i[2]=-1.01780741318657757e+01; rX2_4_r[2]=-5.26152957054305648e-01; rX2_4_i[2]=-5.88238613923793530e+00; rX2_5_r[2]=-5.24114721732284017e-01; rX2_5_i[2]=-4.78316118960882708e+00; rX3_4_r[2]=-3.33809174951839815e-01; rX3_4_i[2]=-4.79867605511469275e+00; rX3_5_r[2]=1.14226156882686770e-02; rX3_5_i[2]=-1.13404772828897293e+00; rX4_5_r[2]=2.03604285749286656e-01; rX4_5_i[2]=-2.40513545471023465e-01; rX6_7_r[2]=2.44560090964454829e-01; rX6_7_i[2]=8.84493372030325659e-02; rX6_8_r[2]=-5.89192459310670796e-02; rX6_8_i[2]=-1.64787860866032942e+00; rX6_9_r[2]=-4.74994035280308147e-01; rX6_9_i[2]=-4.36558404493337004e+00; rX6_10_r[2]=-1.18990414667008526e+00; rX6_10_i[2]=-9.83693565140963955e+00; rX6_11_r[2]=-1.12543409881290279e+00; rX6_11_i[2]=-8.38765010281246504e+00; rX7_8_r[2]=-2.65844172961489822e-01; rX7_8_i[2]=-4.29485178319129535e+00; rX7_9_r[2]=-6.97685066385569153e-01; rX7_9_i[2]=-7.20184907838983701e+00; rX7_10_r[2]=-1.40561062941911219e+00; rX7_10_i[2]=-1.11198140925801212e+01; rX7_11_r[2]=-1.22632663279847809e+00; rX7_11_i[2]=-1.01227580560946677e+01; rX8_9_r[2]=-1.07328374409708371e+00; rX8_9_i[2]=-9.96442313515217748e+00; rX8_10_r[2]=-5.11113762453458409e-01; rX8_10_i[2]=-5.75099799601460848e+00; rX8_11_r[2]=-4.89049243902304753e-01; rX8_11_i[2]=-4.51957643336644832e+00; rX9_10_r[2]=-3.44528603713066262e-01; rX9_10_i[2]=-4.90177971627942810e+00; rX9_11_r[2]=1.19698874522185264e-01; rX9_11_i[2]=-3.05088052082500394e-01; rX10_11_r[2]=1.04294191801663300e-01; rX10_11_i[2]=-1.01064229239695158e+00;
    qX_r[3]=9.46647334589553080e-01; qX_i[3]=8.04698471607227517e-02; rX0_1_r[3]=-1.12295095880147154e-02; rX0_1_i[3]=-5.50100551933680043e-02; rX0_2_r[3]=-4.79054023333057785e-02; rX0_2_i[3]=-4.27199480624210343e-02; rX0_3_r[3]=-1.48943153260736122e-01; rX0_3_i[3]=-5.70071090041414652e-02; rX0_4_r[3]=-2.44908436216323022e-01; rX0_4_i[3]=-9.64291045402934088e-02; rX0_5_r[3]=-2.21923932236564314e-01; rX0_5_i[3]=-6.72642189812708013e-02; rX1_2_r[3]=-1.28146104585556919e-01; rX1_2_i[3]=-9.82999670918121571e-02; rX1_3_r[3]=-2.04956586063380575e-01; rX1_3_i[3]=-1.16587639750032293e-01; rX1_4_r[3]=-2.61612660184545875e-01; rX1_4_i[3]=-8.81453226019350972e-02; rX1_5_r[3]=-2.55005926333252309e-01; rX1_5_i[3]=-1.00084171183149717e-01; rX2_3_r[3]=-2.79263491355789595e-01; rX2_3_i[3]=-1.35345913456369843e-01; rX2_4_r[3]=-1.79874721838590129e-01; rX2_4_i[3]=-1.10053946683134257e-01; rX2_5_r[3]=-1.53048372935340599e-01; rX2_5_i[3]=-5.92239480800514639e-02; rX3_4_r[3]=-1.44753347106277880e-01; rX3_4_i[3]=-1.02807058459532738e-01; rX3_5_r[3]=-7.23332060992499665e-02; rX3_5_i[3]=-4.90637721075742883e-02; rX4_5_r[3]=-1.33790657558723030e-02; rX4_5_i[3]=-5.63893734112263720e-02; rX6_7_r[3]=-4.32055163029844685e-03; rX6_7_i[3]=-5.36206964325310689e-02; rX6_8_r[3]=-8.60003671063611502e-02; rX6_8_i[3]=-5.17243151072459065e-02; rX6_9_r[3]=-1.42098969887736210e-01; rX6_9_i[3]=-5.51532384731395903e-02; rX6_10_r[3]=-2.52583020955138016e-01; rX6_10_i[3]=-9.87645316748208824e-02; rX6_11_r[3]=-2.11414449548785077e-01; rX6_11_i[3]=-6.42067397411729412e-02; rX7_8_r[3]=-1.31540073910977329e-01; rX7_8_i[3]=-1.00008079694264715e-01; rX7_9_r[3]=-2.14072750928511357e-01; rX7_9_i[3]=-1.18744982071182711e-01; rX7_10_r[3]=-3.13237495514104625e-01; rX7_10_i[3]=-1.01567170849656455e-01; rX7_11_r[3]=-2.60138597318137099e-01; rX7_11_i[3]=-1.01030982671886732e-01; rX8_9_r[3]=-2.73965775867689387e-01; rX8_9_i[3]=-1.34751201800217185e-01; rX8_10_r[3]=-1.76680727708336455e-01; rX8_10_i[3]=-1.08637865601651215e-01; rX8_11_r[3]=-1.46351509055241552e-01; rX8_11_i[3]=-5.77958429137313198e-02; rX9_10_r[3]=-1.47908382736216787e-01; rX9_10_i[3]=-1.04407251366212761e-01; rX9_11_r[3]=-5.14350241152113571e-02; rX9_11_i[3]=-4.40530558506694106e-02; rX10_11_r[3]=-3.28614044433914662e-02; rX10_11_i[3]=-6.15866572660431350e-02;
    qX_r[4]=9.49177323801022155e-01; qX_i[4]=9.87577977519007028e-02; rX0_1_r[4]=3.83637495799316122e-02; rX0_1_i[4]=-5.27415808120631352e-02; rX0_2_r[4]=2.65177445491978289e-02; rX0_2_i[4]=-3.99993689602980082e-02; rX0_3_r[4]=-9.84207420807173133e-02; rX0_3_i[4]=-1.74711520686458982e-01; rX0_4_r[4]=-2.31939516513048033e-01; rX0_4_i[4]=-2.88549447770925283e-01; rX0_5_r[4]=-2.33983402824363002e-01; rX0_5_i[4]=-2.20773485579111334e-01; rX1_2_r[4]=-4.75431043121880559e-02; rX1_2_i[4]=-2.04069831899449938e-01; rX1_3_r[4]=-1.27411776097787061e-01; rX1_3_i[4]=-2.37842604717196787e-01; rX1_4_r[4]=-2.23047438265291359e-01; rX1_4_i[4]=-2.75344443094157509e-01; rX1_5_r[4]=-2.41995767803957401e-01; rX1_5_i[4]=-3.00482146074122769e-01; rX2_3_r[4]=-2.17358089023727469e-01; rX2_3_i[4]=-3.38390430362940475e-01; rX2_4_r[4]=-1.00146507896034520e-01; rX2_4_i[4]=-2.11843786706862880e-01; rX2_5_r[4]=-1.01863636783486727e-01; rX2_5_i[4]=-1.80784275842507169e-01; rX3_4_r[4]=-6.53958084993857963e-02; rX3_4_i[4]=-2.21630399954182766e-01; rX3_5_r[4]=-1.14248916234314325e-04; rX3_5_i[4]=-6.52332555379441931e-02; rX4_5_r[4]=3.67843634215755250e-02; rX4_5_i[4]=-5.65280074624469886e-02; rX6_7_r[4]=4.63115733604897301e-02; rX6_7_i[4]=-4.62615279121592685e-02; rX6_8_r[4]=-1.57139993060142757e-02; rX6_8_i[4]=-7.83201409644499053e-02; rX6_9_r[4]=-9.09717393941326252e-02; rX6_9_i[4]=-1.67572024147542270e-01; rX6_10_r[4]=-2.39989812751169068e-01; rX6_10_i[4]=-2.96951671105487147e-01; rX6_11_r[4]=-2.22810544451792408e-01; rX6_11_i[4]=-2.09298244082174262e-01; rX7_8_r[4]=-5.05068397836806182e-02; rX7_8_i[4]=-2.08734978613509786e-01; rX7_9_r[4]=-1.37520670182659621e-01; rX7_9_i[4]=-2.47082730549038593e-01; rX7_10_r[4]=-2.79219664013766744e-01; rX7_10_i[4]=-3.29059396391647496e-01; rX7_11_r[4]=-2.47855733814441648e-01; rX7_11_i[4]=-3.05339322260269386e-01; rX8_9_r[4]=-2.10856801442448033e-01; rX8_9_i[4]=-3.34153139070215932e-01; rX8_10_r[4]=-9.72399926695034639e-02; rX8_10_i[4]=-2.07755843300998888e-01; rX8_11_r[4]=-9.42731389719531493e-02; rX8_11_i[4]=-1.74360172728599522e-01; rX9_10_r[4]=-6.81162068632904655e-02; rX9_10_i[4]=-2.26285148025572092e-01; rX9_11_r[4]=2.30600178593692480e-02; rX9_11_i[4]=-4.44296515900745662e-02; rX10_11_r[4]=1.57560793610408457e-02; rX10_11_i[4]=-7.67553393067736123e-02;
    qX_r[5]=9.43241784148915241e-01; qX_i[5]=1.06235935363488479e-01; rX0_1_r[5]=6.10775214521121386e-03; rX0_1_i[5]=1.14761323779003055e-01; rX0_2_r[5]=4.65654112339218759e-02; rX0_2_i[5]=6.22931092264140951e-02; rX0_3_r[5]=2.68409447508851040e-01; rX0_3_i[5]=-3.32361040028425342e-02; rX0_4_r[5]=4.99215343743398765e-01; rX0_4_i[5]=-1.36480777051862456e-01; rX0_5_r[5]=4.19087788771388359e-01; rX0_5_i[5]=-1.87109686739895920e-01; rX1_2_r[5]=2.33330646214748944e-01; rX1_2_i[5]=8.25139993503546665e-02; rX1_3_r[5]=3.89009133112283745e-01; rX1_3_i[5]=-2.38001269280656846e-02; rX1_4_r[5]=4.72612553786360301e-01; rX1_4_i[5]=-1.46634473681577449e-01; rX1_5_r[5]=5.19992665405401011e-01; rX1_5_i[5]=-1.42422793511006673e-01; rX2_3_r[5]=5.05969565151314082e-01; rX2_3_i[5]=-7.03740604253758478e-02; rX2_4_r[5]=3.40534136251484376e-01; rX2_4_i[5]=-3.66962541741111276e-03; rX2_5_r[5]=2.78030769538623546e-01; rX2_5_i[5]=-3.39158675384829619e-02; rX3_4_r[5]=2.65725316462883721e-01; rX3_4_i[5]=6.97275290898896200e-02; rX3_5_r[5]=9.37490370446983912e-02; rX3_5_i[5]=4.24856622149358404e-02; rX4_5_r[5]=1.18073659406570074e-02; rX4_5_i[5]=1.15262594623259843e-01; rX6_7_r[5]=-6.69722348433260915e-03; rX6_7_i[5]=1.21388757381422005e-01; rX6_8_r[5]=1.19267664706084089e-01; rX6_8_i[5]=2.99673506990720054e-02; rX6_9_r[5]=2.55075262821833737e-01; rX6_9_i[5]=-2.77169367113147581e-02; rX6_10_r[5]=5.14425351145322285e-01; rX6_10_i[5]=-1.41984913201464752e-01; rX6_11_r[5]=3.98149889426906989e-01; rX6_11_i[5]=-1.79443873779098734e-01; rX7_8_r[5]=2.40878507231935601e-01; rX7_8_i[5]=8.14653682737665058e-02; rX7_9_r[5]=4.06515256485238397e-01; rX7_9_i[5]=-3.14636474588688153e-02; rX7_10_r[5]=5.72748975993097598e-01; rX7_10_i[5]=-1.87881676564539996e-01; rX7_11_r[5]=5.29473177513670290e-01; rX7_11_i[5]=-1.47147799575712945e-01; rX8_9_r[5]=4.96838144952286731e-01; rX8_9_i[5]=-6.42551918215643336e-02; rX8_10_r[5]=3.33784556019460332e-01; rX8_10_i[5]=-2.32725958087850147e-03; rX8_11_r[5]=2.65534997405447615e-01; rX8_11_i[5]=-2.77534547403391237e-02; rX9_10_r[5]=2.73165791556726212e-01; rX9_10_i[5]=6.91769906913894117e-02; rX9_11_r[5]=5.41486891308246565e-02; rX9_11_i[5]=6.05608341608359843e-02; rX10_11_r[5]=4.93457095240127167e-02; rX10_11_i[5]=9.97719183556696476e-02;
    qX_r[6]=9.37097094923785567e-01; qX_i[6]=1.58094226621662254e-01; rX0_1_r[6]=3.34882051765672203e-04; rX0_1_i[6]=-2.63750163192580309e-02; rX0_2_r[6]=-1.43480489082600891e-02; rX0_2_i[6]=-4.01201570343157274e-02; rX0_3_r[6]=-5.68168384080895983e-02; rX0_3_i[6]=-5.72506161448063863e-02; rX0_4_r[6]=-8.45287150326322345e-02; rX0_4_i[6]=-7.47054627923197101e-02; rX0_5_r[6]=-7.78745110318671413e-02; rX0_5_i[6]=-4.70313993651823095e-02; rX1_2_r[6]=-4.41399701726850960e-02; rX1_2_i[6]=-6.98994937398875055e-02; rX1_3_r[6]=-6.50064592686205034e-02; rX1_3_i[6]=-8.92519320683747980e-02; rX1_4_r[6]=-9.51470215575332123e-02; rX1_4_i[6]=-7.58646690970790349e-02; rX1_5_r[6]=-8.76455315220581177e-02; rX1_5_i[6]=-7.76497121317835381e-02; rX2_3_r[6]=-9.71022707452416228e-02; rX2_3_i[6]=-9.45663848730623480e-02; rX2_4_r[6]=-5.63005674858002292e-02; rX2_4_i[6]=-8.33861384095787306e-02; rX2_5_r[6]=-5.78071848683490638e-02; rX2_5_i[6]=-5.90438516950808345e-02; rX3_4_r[6]=-4.97619539839005351e-02; rX3_4_i[6]=-7.39562477100194487e-02; rX3_5_r[6]=-2.29400455060723291e-02; rX3_5_i[6]=-4.57870317603018204e-02; rX4_5_r[6]=-7.50817890796046442e-06; rX4_5_i[6]=-2.77285498572298825e-02; rX6_7_r[6]=3.01799543587085274e-03; rX6_7_i[6]=-2.50576645409295272e-02; rX6_8_r[6]=-2.78816474416148444e-02; rX6_8_i[6]=-4.86586661455532393e-02; rX6_9_r[6]=-5.43393116207722057e-02; rX6_9_i[6]=-5.56288460229709403e-02; rX6_10_r[6]=-8.70803590735950150e-02; rX6_10_i[6]=-7.66651341076558662e-02; rX6_11_r[6]=-7.42940100399383796e-02; rX6_11_i[6]=-4.42506400814032044e-02; rX7_8_r[6]=-4.50437790765102278e-02; rX7_8_i[6]=-7.11244331043623529e-02; rX7_9_r[6]=-6.82675157955501821e-02; rX7_9_i[6]=-9.13518231042010215e-02; rX7_10_r[6]=-1.13111271324049495e-01; rX7_10_i[6]=-8.81763038940715504e-02; rX7_11_r[6]=-8.94473687858265282e-02; rX7_11_i[6]=-7.86863137343970787e-02; rX8_9_r[6]=-9.48956303325240724e-02; rX8_9_i[6]=-9.38812975684380630e-02; rX8_10_r[6]=-5.54674972895244020e-02; rX8_10_i[6]=-8.23924649449249563e-02; rX8_11_r[6]=-5.52951350576659714e-02; rX8_11_i[6]=-5.77135581501806300e-02; rX9_10_r[6]=-5.05210784112181538e-02; rX9_10_i[6]=-7.54068930783952929e-02; rX9_11_r[6]=-1.53721998923496486e-02; rX9_11_i[6]=-4.13535236483166951e-02; rX10_11_r[6]=-6.67852229981635414e-03; rX10_11_i[6]=-3.21856988933886951e-02;
    qX_r[7]=9.31907773032020881e-01; qX_i[7]=1.88781336679419237e-01; rX0_1_r[7]=2.25783288364792452e-02; rX0_1_i[7]=-5.22574090772220667e-02; rX0_2_r[7]=2.56874066970770761e-03; rX0_2_i[7]=-3.08455661663202887e-02; rX0_3_r[7]=-4.69582783559110012e-02; rX0_3_i[7]=-7.98712206147529774e-02; rX0_4_r[7]=-1.36261838561231668e-01; rX0_4_i[7]=-1.55373312579367678e-01; rX0_5_r[7]=-1.79021368264838054e-01; rX0_5_i[7]=-8.64642759719460030e-02; rX1_2_r[7]=-9.64592422318986953e-03; rX1_2_i[7]=-1.20621270869005356e-01; rX1_3_r[7]=-8.81672026856753360e-02; rX1_3_i[7]=-1.48230155696596755e-01; rX1_4_r[7]=-1.58047288077447723e-01; rX1_4_i[7]=-1.08991347865022126e-01; rX1_5_r[7]=-1.42881133099612034e-01; rX1_5_i[7]=-1.61091828454470370e-01; rX2_3_r[7]=-1.51473003170292164e-01; rX2_3_i[7]=-1.58847410902318353e-01; rX2_4_r[7]=-6.94840484888051418e-02; rX2_4_i[7]=-1.37595584031179663e-01; rX2_5_r[7]=-4.90666911040313208e-02; rX2_5_i[7]=-8.37137547262967185e-02; rX3_4_r[7]=-2.16198322170024493e-02; rX3_4_i[7]=-1.28095471462368077e-01; rX3_5_r[7]=-1.59865147934908775e-02; rX3_5_i[7]=-4.10817609415703860e-02; rX4_5_r[7]=2.19105887306266338e-02; rX4_5_i[7]=-5.53774380152895276e-02; rX6_7_r[7]=2.85117106659729079e-02; rX6_7_i[7]=-5.00638540815723926e-02; rX6_8_r[7]=-2.65404658414619410e-02; rX6_8_i[7]=-4.61187239575674215e-02; rX6_9_r[7]=-4.15020666077482378e-02; rX6_9_i[7]=-7.68893161446927015e-02; rX6_10_r[7]=-1.41707721474359616e-01; rX6_10_i[7]=-1.59029311307492510e-01; rX6_11_r[7]=-1.71229615225739290e-01; rX6_11_i[7]=-8.11417416691267712e-02; rX7_8_r[7]=-1.15738653627065480e-02; rX7_8_i[7]=-1.23097069026081779e-01; rX7_9_r[7]=-9.52819855530508686e-02; rX7_9_i[7]=-1.52037875620061436e-01; rX7_10_r[7]=-1.96764260976707572e-01; rX7_10_i[7]=-1.31567436935077775e-01; rX7_11_r[7]=-1.46649948625835691e-01; rX7_11_i[7]=-1.62842904602180982e-01; rX8_9_r[7]=-1.46654302686862137e-01; rX8_9_i[7]=-1.57980238432126191e-01; rX8_10_r[7]=-6.78169215292200728e-02; rX8_10_i[7]=-1.35696424488913114e-01; rX8_11_r[7]=-4.35576583120536598e-02; rX8_11_i[7]=-8.14401723402667088e-02; rX9_10_r[7]=-2.32506583255236536e-02; rX9_10_i[7]=-1.31294280814466258e-01; rX9_11_r[7]=4.13156767028525519e-04; rX9_11_i[7]=-3.33568087874518415e-02; rX10_11_r[7]=7.69932152421394685e-03; rX10_11_i[7]=-6.33163793605058395e-02;
    qX_r[8]=9.35012897916697838e-01; qX_i[8]=2.04120465390251693e-01; rX0_1_r[8]=9.45731586889481807e-03; rX0_1_i[8]=1.65509714667030280e-02; rX0_2_r[8]=3.26541676563861238e-02; rX0_2_i[8]=8.98671783403837826e-03; rX0_3_r[8]=3.25803594929453266e-02; rX0_3_i[8]=-3.97686488327029103e-02; rX0_4_r[8]=5.28820157290603443e-02; rX0_4_i[8]=-7.10406846675997738e-02; rX0_5_r[8]=2.74225419942690056e-02; rX0_5_i[8]=-8.82815914602546187e-02; rX1_2_r[8]=3.18421373087176066e-02; rX1_2_i[8]=-1.96429260977417641e-02; rX1_3_r[8]=7.09672090122555749e-02; rX1_3_i[8]=-3.37416146085663046e-02; rX1_4_r[8]=4.18560843513023501e-02; rX1_4_i[8]=-9.34633095921746510e-02; rX1_5_r[8]=5.51474096867202376e-02; rX1_5_i[8]=-7.44786735475368861e-02; rX2_3_r[8]=4.29064243973089690e-02; rX2_3_i[8]=-8.81888846741960691e-02; rX2_4_r[8]=6.73105893485492907e-02; rX2_4_i[8]=-2.43684248417323120e-02; rX2_5_r[8]=3.43085605352939291e-02; rX2_5_i[8]=-4.10133219903635396e-02; rX3_4_r[8]=3.45136978778133319e-02; rX3_4_i[8]=-2.56647978818105894e-02; rX3_5_r[8]=3.61156204615807538e-02; rX3_5_i[8]=-3.31953366987529027e-04; rX4_5_r[8]=1.09675261481365863e-02; rX4_5_i[8]=1.60318150149327716e-02; rX6_7_r[8]=8.88740842320698970e-03; rX6_7_i[8]=1.94980048903506502e-02; rX6_8_r[8]=3.77030987372196716e-02; rX6_8_i[8]=-5.55401978618979761e-03; rX6_9_r[8]=3.15690433401680653e-02; rX6_9_i[8]=-3.69974577500538013e-02; rX6_10_r[8]=5.42232688808022695e-02; rX6_10_i[8]=-7.37997764619948288e-02; rX6_11_r[8]=2.54418508573655347e-02; rX6_11_i[8]=-8.42691170592230199e-02; rX7_8_r[8]=3.28970664804847171e-02; rX7_8_i[8]=-2.06974580653460395e-02; rX7_9_r[8]=7.22374750602028798e-02; rX7_9_i[8]=-3.73360982035788463e-02; rX7_10_r[8]=4.97133660827451182e-02; rX7_10_i[8]=-1.12987629639389131e-01; rX7_11_r[8]=5.56801288135776382e-02; rX7_11_i[8]=-7.63125030483639694e-02; rX8_9_r[8]=4.28986144836916161e-02; rX8_9_i[8]=-8.58836355572511478e-02; rX8_10_r[8]=6.65334204486857927e-02; rX8_10_i[8]=-2.35087339436802212e-02; rX8_11_r[8]=3.36493852836475468e-02; rX8_11_i[8]=-3.82723945471237434e-02; rX9_10_r[8]=3.59856718804043643e-02; rX9_10_i[8]=-2.66567869971889998e-02; rX9_11_r[8]=3.37028501934751173e-02; rX9_11_i[8]=7.82654492094160895e-03; rX10_11_r[8]=1.36575980599759009e-02; rX10_11_i[8]=8.95273769023297201e-03;
    qX_r[9]=9.21168718383210794e-01; qX_i[9]=2.34366801056848734e-01; rX0_1_r[9]=1.48533864503425164e-02; rX0_1_i[9]=-2.22266475106564880e-02; rX0_2_r[9]=9.85911620307527471e-03; rX0_2_i[9]=-4.17139743703838980e-02; rX0_3_r[9]=-2.02506880055063759e-02; rX0_3_i[9]=-7.34239720196243062e-02; rX0_4_r[9]=-4.61205076100829059e-02; rX0_4_i[9]=-9.66474003549015193e-02; rX0_5_r[9]=-7.05359275601931818e-02; rX0_5_i[9]=-6.75905226152632016e-02; rX1_2_r[9]=4.15814536231436669e-05; rX1_2_i[9]=-7.98051862388333144e-02; rX1_3_r[9]=-1.75485814962532613e-02; rX1_3_i[9]=-1.03670080437360437e-01; rX1_4_r[9]=-6.43819065091034287e-02; rX1_4_i[9]=-1.03026276373867853e-01; rX1_5_r[9]=-4.76410409474350149e-02; rX1_5_i[9]=-1.00468358910895200e-01; rX2_3_r[9]=-5.65816767350334413e-02; rX2_3_i[9]=-1.18476899796464197e-01; rX2_4_r[9]=-1.15734710374974983e-02; rX2_4_i[9]=-9.54599289453453848e-02; rX2_5_r[9]=-2.01783235848430574e-02; rX2_5_i[9]=-7.56719305427095701e-02; rX3_4_r[9]=-3.57950195767022883e-03; rX3_4_i[9]=-8.53040046034484606e-02; rX3_5_r[9]=3.74964012193295402e-03; rX3_5_i[9]=-4.97867453395134801e-02; rX4_5_r[9]=1.54564624886914977e-02; rX4_5_i[9]=-2.38764325783296510e-02; rX6_7_r[9]=1.71723220759573206e-02; rX6_7_i[9]=-2.00642926303270970e-02; rX6_8_r[9]=9.39791607989683272e-05; rX6_8_i[9]=-5.39726691192700947e-02; rX6_9_r[9]=-1.84195988264320501e-02; rX6_9_i[9]=-7.09723940961634048e-02; rX6_10_r[9]=-4.76919545983723672e-02; rX6_10_i[9]=-9.92817757732831485e-02; rX6_11_r[9]=-6.82728607527119252e-02; rX6_11_i[9]=-6.36093046870248452e-02; rX7_8_r[9]=-1.89396257397221254e-04; rX7_8_i[9]=-8.12855998253136924e-02; rX7_9_r[9]=-1.99770642280892620e-02; rX7_9_i[9]=-1.06797608771403249e-01; rX7_10_r[9]=-7.67136738880277724e-02; rX7_10_i[9]=-1.20504493206415292e-01; rX7_11_r[9]=-4.89582445706980146e-02; rX7_11_i[9]=-1.01860332064286491e-01; rX8_9_r[9]=-5.44548588120138746e-02; rX8_9_i[9]=-1.17231716547396309e-01; rX8_10_r[9]=-1.12920793799864295e-02; rX8_10_i[9]=-9.43698052999762255e-02; rX8_11_r[9]=-1.81476668420817930e-02; rX8_11_i[9]=-7.35821381129157098e-02; rX9_10_r[9]=-3.40818007180089273e-03; rX9_10_i[9]=-8.71987109153960216e-02; rX9_11_r[9]=9.49823068613114135e-03; rX9_11_i[9]=-4.32699997943157416e-02; rX10_11_r[9]=1.08782342906103158e-02; rX10_11_i[9]=-2.99323710131714077e-02;
    qX_r[10]=9.01263240323996739e-01; qX_i[10]=2.76223405650848908e-01; rX0_1_r[10]=6.68425224934005996e-02; rX0_1_i[10]=-1.68721008123458194e-01; rX0_2_r[10]=-2.11380534674826086e-02; rX0_2_i[10]=-1.37191817688174511e-01; rX0_3_r[10]=-1.37977127068176081e-01; rX0_3_i[10]=-8.71245402985724587e-02; rX0_4_r[10]=-2.90360772446338899e-01; rX0_4_i[10]=-1.65303841146517111e-01; rX0_5_r[10]=-4.00761303243950651e-01; rX0_5_i[10]=-7.67225641656455182e-02; rX1_2_r[10]=-3.41617005508465313e-02; rX1_2_i[10]=-2.23272477420483229e-01; rX1_3_r[10]=-2.02667027215879203e-01; rX1_3_i[10]=-2.77086151335920461e-01; rX1_4_r[10]=-3.93749581126824122e-01; rX1_4_i[10]=-1.25176653285201195e-01; rX1_5_r[10]=-3.04778199467006017e-01; rX1_5_i[10]=-1.71777303158058448e-01; rX2_3_r[10]=-3.48566902469118978e-01; rX2_3_i[10]=-2.45704423711963132e-01; rX2_4_r[10]=-1.63026973762031402e-01; rX2_4_i[10]=-2.72723125945459111e-01; rX2_5_r[10]=-1.43988694596077632e-01; rX2_5_i[10]=-9.46387207360265686e-02; rX3_4_r[10]=-5.95123277550363289e-02; rX3_4_i[10]=-2.27378043137117292e-01; rX3_5_r[10]=-6.14999036748574285e-02; rX3_5_i[10]=-1.40849302914282742e-01; rX4_5_r[10]=6.41230002407727623e-02; rX4_5_i[10]=-1.76060789286656139e-01; rX6_7_r[10]=8.01962673694192052e-02; rX6_7_i[10]=-1.69856022857923478e-01; rX6_8_r[10]=-8.36486492176903851e-02; rX6_8_i[10]=-1.41402105944138295e-01; rX6_9_r[10]=-1.25473096508582738e-01; rX6_9_i[10]=-8.56735372089761776e-02; rX6_10_r[10]=-3.01924582391308705e-01; rX6_10_i[10]=-1.67823728216784623e-01; rX6_11_r[10]=-3.82849612617106427e-01; rX6_11_i[10]=-7.18718172221336493e-02; rX7_8_r[10]=-3.87842304250352113e-02; rX7_8_i[10]=-2.26863400785798891e-01; rX7_9_r[10]=-2.19124789686968746e-01; rX7_9_i[10]=-2.79052579163039993e-01; rX7_10_r[10]=-4.78383866983855377e-01; rX7_10_i[10]=-1.37197560252497880e-01; rX7_11_r[10]=-3.12269616694751562e-01; rX7_11_i[10]=-1.71501572594195739e-01; rX8_9_r[10]=-3.38620849127195589e-01; rX8_9_i[10]=-2.49187476205659592e-01; rX8_10_r[10]=-1.59379057631855031e-01; rX8_10_i[10]=-2.70004136130202854e-01; rX8_11_r[10]=-1.31939722844454432e-01; rX8_11_i[10]=-9.49418690825682560e-02; rX9_10_r[10]=-6.41851791849538389e-02; rX9_10_i[10]=-2.34202114982835913e-01; rX9_11_r[10]=-2.65648912825792588e-02; rX9_11_i[10]=-1.40623779295766110e-01; rX10_11_r[10]=3.47245944712736149e-02; rX10_11_i[10]=-1.78661917609606202e-01;
    qX_r[11]=9.10762858319871582e-01; qX_i[11]=2.97064111185369906e-01; rX0_1_r[11]=7.05752654963204273e-02; rX0_1_i[11]=-1.13036342421027752e-02; rX0_2_r[11]=8.65184770797271518e-02; rX0_2_i[11]=-4.32358743519752620e-02; rX0_3_r[11]=-2.83078295706850366e-04; rX0_3_i[11]=-1.27720861366870470e-01; rX0_4_r[11]=-3.74731526084889147e-02; rX0_4_i[11]=-1.99456637494673267e-01; rX0_5_r[11]=-8.24314353854487813e-02; rX0_5_i[11]=-1.85017444624187927e-01; rX1_2_r[11]=5.85553194831376703e-02; rX1_2_i[11]=-1.17691288382975240e-01; rX1_3_r[11]=6.80625499452555127e-02; rX1_3_i[11]=-1.70218877753548326e-01; rX1_4_r[11]=-4.73463102920378340e-02; rX1_4_i[11]=-2.27456913801086014e-01; rX1_5_r[11]=-3.83574710686607548e-02; rX1_5_i[11]=-2.08448818803420477e-01; rX2_3_r[11]=-1.32208017723319561e-02; rX2_3_i[11]=-2.40611287924710898e-01; rX2_4_r[11]=7.76075801302544971e-02; rX2_4_i[11]=-1.49952045173806892e-01; rX2_5_r[11]=1.78754216405885877e-03; rX2_5_i[11]=-1.33243091679375703e-01; rX3_4_r[11]=5.31752224291512920e-02; rX3_4_i[11]=-1.31118382921441401e-01; rX3_5_r[11]=7.61936436372276094e-02; rX3_5_i[11]=-6.37951967114944729e-02; rX4_5_r[11]=7.34762633277883104e-02; rX4_5_i[11]=-1.50926444135163328e-02; rX6_7_r[11]=7.52955082177847318e-02; rX6_7_i[11]=-5.15708862802868786e-03; rX6_8_r[11]=7.00362545187466767e-02; rX6_8_i[11]=-7.47000420769279305e-02; rX6_9_r[11]=2.81226423544486638e-03; rX6_9_i[11]=-1.21166931472561523e-01; rX6_10_r[11]=-3.96180452355319804e-02; rX6_10_i[11]=-2.05720028192235643e-01; rX6_11_r[11]=-7.95519876914777407e-02; rX6_11_i[11]=-1.74608034005597879e-01; rX7_8_r[11]=5.90267765768488772e-02; rX7_8_i[11]=-1.21053375224121532e-01; rX7_9_r[11]=6.42700789878117573e-02; rX7_9_i[11]=-1.79255717637071738e-01; rX7_10_r[11]=-6.62426662469540184e-02; rX7_10_i[11]=-2.72470274781053290e-01; rX7_11_r[11]=-4.05512727468543693e-02; rX7_11_i[11]=-2.11973756583409778e-01; rX8_9_r[11]=-8.44176814920567613e-03; rX8_9_i[11]=-2.36995623074418460e-01; rX8_10_r[11]=7.69632093543907714e-02; rX8_10_i[11]=-1.47070003063305477e-01; rX8_11_r[11]=5.51433304595158862e-03; rX8_11_i[11]=-1.27342368911422144e-01; rX9_10_r[11]=5.53366793489769790e-02; rX9_10_i[11]=-1.35790102057517015e-01; rX9_11_r[11]=8.65328280271755179e-02; rX9_11_i[11]=-4.69142067309502239e-02; rX10_11_r[11]=6.63219661912614888e-02; rX10_11_i[11]=-2.99555158051551737e-02;
    qX_r[12]=9.11054109822306057e-01; qX_i[12]=3.05501713458650126e-01; rX0_1_r[12]=-9.97253627876421717e-03; rX0_1_i[12]=3.55461906626235377e-02; rX0_2_r[12]=1.28281759414572722e-02; rX0_2_i[12]=5.02981561379485034e-02; rX0_3_r[12]=6.75072394211273102e-02; rX0_3_i[12]=2.18956947444858309e-02; rX0_4_r[12]=1.13572616408643579e-01; rX0_4_i[12]=2.83169014098881948e-02; rX0_5_r[12]=1.15407194592872756e-01; rX0_5_i[12]=-9.74254800718964316e-03; rX1_2_r[12]=4.60088654853399517e-02; rX1_2_i[12]=4.86112906383358787e-02; rX1_3_r[12]=8.50664232997962594e-02; rX1_3_i[12]=7.52194638825294387e-02; rX1_4_r[12]=1.31183424311400676e-01; rX1_4_i[12]=1.07621455397099285e-02; rX1_5_r[12]=1.18350283652503718e-01; rX1_5_i[12]=2.99308520345002230e-02; rX2_3_r[12]=1.26483727067939394e-01; rX2_3_i[12]=2.97904999145845450e-02; rX2_4_r[12]=7.25954773002634723e-02; rX2_4_i[12]=7.55789369433501473e-02; rX2_5_r[12]=6.98771911347753488e-02; rX2_5_i[12]=2.42942460489795238e-02; rX3_4_r[12]=5.40519565366755078e-02; rX3_4_i[12]=4.88934040164882913e-02; rX3_5_r[12]=2.56794428298685144e-02; rX3_5_i[12]=4.96119074453914358e-02; rX4_5_r[12]=-8.66467836617906134e-03; rX4_5_i[12]=3.79477891283167418e-02; rX6_7_r[12]=-1.42054401430784707e-02; rX6_7_i[12]=3.66003035105132990e-02; rX6_8_r[12]=3.25971104495110658e-02; rX6_8_i[12]=4.89460108617674333e-02; rX6_9_r[12]=6.34415582179921056e-02; rX6_9_i[12]=2.20100928191507977e-02; rX6_10_r[12]=1.17246133331364313e-01; rX6_10_i[12]=2.86121405987489578e-02; rX6_11_r[12]=1.09428051261959994e-01; rX6_11_i[12]=-1.06847542759203572e-02; rX7_8_r[12]=4.76126211142363365e-02; rX7_8_i[12]=4.96341270546772073e-02; rX7_9_r[12]=9.05280141688911272e-02; rX7_9_i[12]=7.54598218795961700e-02; rX7_10_r[12]=1.58384838191246380e-01; rX7_10_i[12]=1.13901357052583457e-02; rX7_11_r[12]=1.20597377572542797e-01; rX7_11_i[12]=2.96323954381856880e-02; rX8_9_r[12]=1.23570009725278568e-01; rX8_9_i[12]=3.14719383043687087e-02; rX8_10_r[12]=7.13321733311691741e-02; rX8_10_i[12]=7.44644341987328040e-02; rX8_11_r[12]=6.60227308954715875e-02; rX8_11_i[12]=2.48237176936107265e-02; rX9_10_r[12]=5.59563427923603432e-02; rX9_10_i[12]=5.11551771529783067e-02; rX9_11_r[12]=1.47296171985737447e-02; rX9_11_i[12]=5.11237831758771313e-02; rX10_11_r[12]=4.60829040291109101e-04; rX10_11_i[12]=3.76563745593469015e-02;
    qX_r[13]=8.66746642735038542e-01; qX_i[13]=3.46633947192545089e-01; rX0_1_r[13]=3.70502823113885549e-01; rX0_1_i[13]=-1.27289018895092032e-01; rX0_2_r[13]=1.80632049492993607e-01; rX0_2_i[13]=-2.05421867103941252e-01; rX0_3_r[13]=-1.37769471633961499e-01; rX0_3_i[13]=-3.02333431553569953e-01; rX0_4_r[13]=-2.22333421459027403e-01; rX0_4_i[13]=-4.90346951647406437e-01; rX0_5_r[13]=-4.55790560539125644e-01; rX0_5_i[13]=-4.23473592815595379e-01; rX1_2_r[13]=2.35241736039247751e-01; rX1_2_i[13]=-3.61101109096297002e-01; rX1_3_r[13]=9.03145629418489054e-02; rX1_3_i[13]=-5.41174603167448920e-01; rX1_4_r[13]=-4.27810321791812775e-01; rX1_4_i[13]=-5.46173809170606983e-01; rX1_5_r[13]=-2.34520438700541373e-01; rX1_5_i[13]=-5.14118327266696373e-01; rX2_3_r[13]=-1.61252458165899670e-01; rX2_3_i[13]=-6.18926119978465361e-01; rX2_4_r[13]=1.45842261790334271e-01; rX2_4_i[13]=-4.98110586677742384e-01; rX2_5_r[13]=-1.35912369088802026e-01; rX2_5_i[13]=-3.21630611888961193e-01; rX3_4_r[13]=2.02250702718331204e-01; rX3_4_i[13]=-3.90211408033305396e-01; rX3_5_r[13]=1.22072862604481400e-01; rX3_5_i[13]=-2.50176168889966410e-01; rX4_5_r[13]=3.76457858709624449e-01; rX4_5_i[13]=-1.43282919190821034e-01; rX6_7_r[13]=3.93953770660965485e-01; rX6_7_i[13]=-1.15114951612126828e-01; rX6_8_r[13]=8.99831777224230633e-02; rX6_8_i[13]=-2.71002169538457904e-01; rX6_9_r[13]=-1.19430719820605033e-01; rX6_9_i[13]=-2.86767787309111288e-01; rX6_10_r[13]=-2.36826310345580576e-01; rX6_10_i[13]=-5.04995007856962164e-01; rX6_11_r[13]=-4.35068884335438999e-01; rX6_11_i[13]=-3.97431308739630729e-01; rX7_8_r[13]=2.32872244604471951e-01; rX7_8_i[13]=-3.70861042760348369e-01; rX7_9_r[13]=6.94500333789399293e-02; rX7_9_i[13]=-5.60422126531531783e-01; rX7_10_r[13]=-5.40059278941028009e-01; rX7_10_i[13]=-6.45414835283167343e-01; rX7_11_r[13]=-2.45273584012106194e-01; rX7_11_i[13]=-5.18880116204441855e-01; rX8_9_r[13]=-1.40312988240505615e-01; rX8_9_i[13]=-6.15423778747558270e-01; rX8_10_r[13]=1.44436993175312306e-01; rX8_10_i[13]=-4.91952941793966148e-01; rX8_11_r[13]=-1.17641644019390951e-01; rX8_11_i[13]=-3.10520054868631601e-01; rX9_10_r[13]=2.05479386407114994e-01; rX9_10_i[13]=-4.06752987916952691e-01; rX9_11_r[13]=1.75817326232659360e-01; rX9_11_i[13]=-2.16995190531591026e-01; rX10_11_r[13]=3.36558790305947431e-01; rX10_11_i[13]=-1.72074857835353340e-01;
    qX_r[14]=8.83510694366621108e-01; qX_i[14]=3.62499904580939669e-01; rX0_1_r[14]=-6.93495961282923363e-03; rX0_1_i[14]=4.61499349039557472e-02; rX0_2_r[14]=5.66328196558637132e-03; rX0_2_i[14]=3.67917647041456353e-02; rX0_3_r[14]=5.71550271327293108e-02; rX0_3_i[14]=1.80170810059383998e-02; rX0_4_r[14]=8.64699284613373170e-02; rX0_4_i[14]=1.64234499544683513e-02; rX0_5_r[14]=6.96064070560559051e-02; rX0_5_i[14]=-4.10671942474941584e-02; rX1_2_r[14]=4.44821301919628154e-02; rX1_2_i[14]=6.07355854205140905e-02; rX1_3_r[14]=6.06104487817830107e-02; rX1_3_i[14]=5.22054625150265642e-02; rX1_4_r[14]=8.99431347551167548e-02; rX1_4_i[14]=-2.05399727274604010e-02; rX1_5_r[14]=9.04246291246903477e-02; rX1_5_i[14]=1.68573091930546010e-02; rX2_3_r[14]=8.62657980160607407e-02; rX2_3_i[14]=1.14131927056467814e-02; rX2_4_r[14]=5.11576233195228519e-02; rX2_4_i[14]=5.56592590311733165e-02; rX2_5_r[14]=5.95291150537219302e-02; rX2_5_i[14]=1.97661950574754067e-02; rX3_4_r[14]=5.05292086078497904e-02; rX3_4_i[14]=5.90195200748613660e-02; rX3_5_r[14]=1.55689886113641856e-02; rX3_5_i[14]=3.29927490426947870e-02; rX4_5_r[14]=-5.27712001359166571e-03; rX4_5_i[14]=4.81240117030473091e-02; rX6_7_r[14]=-1.01627240153000040e-02; rX6_7_i[14]=4.82065452478403697e-02; rX6_8_r[14]=2.05091178648404565e-02; rX6_8_i[14]=3.07165711555170973e-02; rX6_9_r[14]=5.38415075093041720e-02; rX6_9_i[14]=1.91627811749836077e-02; rX6_10_r[14]=8.93956551757015688e-02; rX6_10_i[14]=1.57926531948519855e-02; rX6_11_r[14]=6.47956617088377984e-02; rX6_11_i[14]=-4.05170715154878139e-02; rX7_8_r[14]=4.58664514558996886e-02; rX7_8_i[14]=6.12317716960355668e-02; rX7_9_r[14]=6.45020294322774246e-02; rX7_9_i[14]=5.11744975564921781e-02; rX7_10_r[14]=1.10582631079118018e-01; rX7_10_i[14]=-2.65869980834141859e-02; rX7_11_r[14]=9.17434873420353847e-02; rX7_11_i[14]=1.59960133526119326e-02; rX8_9_r[14]=8.43443909687932175e-02; rX8_9_i[14]=1.37789406752909585e-02; rX8_10_r[14]=5.05029065623006437e-02; rX8_10_i[14]=5.48296705385033639e-02; rX8_11_r[14]=5.68241731056373864e-02; rX8_11_i[14]=2.11439455137017590e-02; rX9_10_r[14]=5.24341309167222352e-02; rX9_10_i[14]=6.07363507138593828e-02; rX9_11_r[14]=7.49047193902402462e-03; rX9_11_i[14]=3.70515940800289836e-02; rX10_11_r[14]=1.20706744703963777e-03; rX10_11_i[14]=4.56167113246711137e-02;
    qX_r[15]=8.69488984378867458e-01; qX_i[15]=3.91700711101966359e-01; rX0_1_r[15]=1.52232445924029847e-02; rX0_1_i[15]=5.00881803409422110e-04; rX0_2_r[15]=3.48088582961660620e-02; rX0_2_i[15]=-3.67233940000877442e-04; rX0_3_r[15]=1.48034384231790061e-02; rX0_3_i[15]=-6.41042875890198011e-02; rX0_4_r[15]=-9.93097026022611226e-03; rX0_4_i[15]=-5.76396404976962304e-02; rX0_5_r[15]=-1.51538953380496964e-02; rX0_5_i[15]=-7.84232981756991243e-02; rX1_2_r[15]=2.78246129327068790e-02; rX1_2_i[15]=-6.16194797576175568e-02; rX1_3_r[15]=2.49675448504616294e-02; rX1_3_i[15]=-2.53470360110480721e-02; rX1_4_r[15]=1.61151754965588034e-02; rX1_4_i[15]=-1.15861406234304548e-01; rX1_5_r[15]=-8.84370992599280842e-03; rX1_5_i[15]=-6.07567852963351723e-02; rX2_3_r[15]=1.66942893128937606e-02; rX2_3_i[15]=-1.22161085509803632e-01; rX2_4_r[15]=2.65690144704523422e-02; rX2_4_i[15]=-1.70806928553058381e-02; rX2_5_r[15]=1.67797802782774577e-02; rX2_5_i[15]=-6.58163645384375606e-02; rX3_4_r[15]=2.72184064867848595e-02; rX3_4_i[15]=-6.67606866566374801e-02; rX3_5_r[15]=3.29687055293115192e-02; rX3_5_i[15]=-9.19694077172194743e-03; rX4_5_r[15]=1.72810657060061927e-02; rX4_5_i[15]=-6.04611395288847677e-04; rX6_7_r[15]=1.65777649285132229e-02; rX6_7_i[15]=3.61699708948025290e-03; rX6_8_r[15]=3.17085762038176872e-02; rX6_8_i[15]=-1.35512058341544003e-02; rX6_9_r[15]=1.53028033638381907e-02; rX6_9_i[15]=-6.10631780743758346e-02; rX6_10_r[15]=-9.99883069862092522e-03; rX6_10_i[15]=-6.01346106655737539e-02; rX6_11_r[15]=-1.54046726146723871e-02; rX6_11_i[15]=-7.43158741823300856e-02; rX7_8_r[15]=2.84398919176616569e-02; rX7_8_i[15]=-6.26514096437628260e-02; rX7_9_r[15]=2.45642265857416511e-02; rX7_9_i[15]=-2.86820044383067629e-02; rX7_10_r[15]=1.38746672849535228e-02; rX7_10_i[15]=-1.33772443007483088e-01; rX7_11_r[15]=-9.46775286629466216e-03; rX7_11_i[15]=-6.18491611148716952e-02; rX8_9_r[15]=1.85297304768416125e-02; rX8_9_i[15]=-1.20162589719027699e-01; rX8_10_r[15]=2.57432491722007807e-02; rX8_10_i[15]=-1.68631032370221770e-02; rX8_11_r[15]=1.76155302383752162e-02; rX8_11_i[15]=-6.33801871498189950e-02; rX9_10_r[15]=2.90666191956148630e-02; rX9_10_i[15]=-6.80713879022418061e-02; rX9_11_r[15]=3.53163657006960105e-02; rX9_11_i[15]=-1.89606186295519525e-03; rX10_11_r[15]=1.60428659561818836e-02; rX10_11_i[15]=-6.11754783607918514e-03;
    qX_r[16]=8.32300264873862661e-01; qX_i[16]=4.08575940972272900e-01; rX0_1_r[16]=3.21590949311437779e-01; rX0_1_i[16]=3.27173418368837177e-01; rX0_2_r[16]=3.45373367879018123e-01; rX0_2_i[16]=3.54124790627357300e-02; rX0_3_r[16]=2.34181006608112308e-01; rX0_3_i[16]=-3.09188820493495331e-01; rX0_4_r[16]=2.67962388596785506e-01; rX0_4_i[16]=-4.34811764122831790e-01; rX0_5_r[16]=1.12832608620417163e-01; rX0_5_i[16]=-5.70547973856165291e-01; rX1_2_r[16]=4.87978937865686524e-01; rX1_2_i[16]=6.63482963844482521e-02; rX1_3_r[16]=5.38581286304585904e-01; rX1_3_i[16]=-1.99810986145680658e-01; rX1_4_r[16]=3.09169891215833881e-01; rX1_4_i[16]=-6.31026749621590000e-01; rX1_5_r[16]=2.83384383176994270e-01; rX1_5_i[16]=-4.54674436324652098e-01; rX2_3_r[16]=4.95770111380847145e-01; rX2_3_i[16]=-3.57396106662976165e-01; rX2_4_r[16]=5.34177412685328146e-01; rX2_4_i[16]=-1.30804091155907687e-01; rX2_5_r[16]=2.54751586030159349e-01; rX2_5_i[16]=-3.16570681601799464e-01; rX3_4_r[16]=4.93129394144703193e-01; rX3_4_i[16]=2.47512939343619877e-02; rX3_5_r[16]=3.50547882828595447e-01; rX3_5_i[16]=-3.96470100872665376e-02; rX4_5_r[16]=3.41535283413535395e-01; rX4_5_i[16]=3.24497289999002625e-01; rX6_7_r[16]=3.24444190979849167e-01; rX6_7_i[16]=3.56661200091693054e-01; rX6_8_r[16]=3.49258856502343396e-01; rX6_8_i[16]=-7.69387203073264719e-02; rX6_9_r[16]=2.30106284921169579e-01; rX6_9_i[16]=-2.83183759244403421e-01; rX6_10_r[16]=2.72882114464193304e-01; rX6_10_i[16]=-4.54014305056081091e-01; rX6_11_r[16]=1.01017765931519024e-01; rX6_11_i[16]=-5.38613660950972739e-01; rX7_8_r[16]=4.94727073361275305e-01; rX7_8_i[16]=5.97398171901513744e-02; rX7_9_r[16]=5.42208460957399829e-01; rX7_9_i[16]=-2.27884177290503642e-01; rX7_10_r[16]=3.30055106602110182e-01; rX7_10_i[16]=-7.78296997338438268e-01; rX7_11_r[16]=2.79153638909164781e-01; rX7_11_i[16]=-4.64898995468229825e-01; rX8_9_r[16]=5.06078063628670360e-01; rX8_9_i[16]=-3.35932903579892805e-01; rX8_10_r[16]=5.28746920732902637e-01; rX8_10_i[16]=-1.32689428561780259e-01; rX8_11_r[16]=2.56265202890465005e-01; rX8_11_i[16]=-2.94839514276596604e-01; rX9_10_r[16]=5.11489139486242972e-01; rX9_10_i[16]=1.99796900958935757e-02; rX9_11_r[16]=3.53415618754841898e-01; rX9_11_i[16]=2.42458174569801233e-02; rX10_11_r[16]=3.41274627856411050e-01; rX10_11_i[16]=2.79047120086293843e-01;
    qX_r[17]=8.39325776152856862e-01; qX_i[17]=4.46391543074986685e-01; rX0_1_r[17]=1.95703274278765417e-02; rX0_1_i[17]=5.11469379420538967e-02; rX0_2_r[17]=4.81239881541578804e-02; rX0_2_i[17]=3.03750905452173231e-02; rX0_3_r[17]=8.73160976650694393e-02; rX0_3_i[17]=3.23846342997431572e-03; rX0_4_r[17]=9.25511104967740861e-02; rX0_4_i[17]=-1.56440348903680616e-02; rX0_5_r[17]=3.90166573147599019e-02; rX0_5_i[17]=-9.23197032203474932e-02; rX1_2_r[17]=9.29865070158063106e-02; rX1_2_i[17]=5.99505650960693998e-02; rX1_3_r[17]=1.03431925873334662e-01; rX1_3_i[17]=2.42175648141580574e-02; rX1_4_r[17]=9.25344628721252865e-02; rX1_4_i[17]=-6.88660437773049999e-02; rX1_5_r[17]=9.66611955624091107e-02; rX1_5_i[17]=-1.64905806435365031e-02; rX2_3_r[17]=9.92086156166910177e-02; rX2_3_i[17]=-2.92171422170449668e-02; rX2_4_r[17]=9.66394134018815493e-02; rX2_4_i[17]=3.26919673291640941e-02; rX2_5_r[17]=9.10188147569330058e-02; rX2_5_i[17]=4.25402845098026439e-03; rX3_4_r[17]=9.73614585034195679e-02; rX3_4_i[17]=5.52030830987950000e-02; rX3_5_r[17]=5.56395554511988841e-02; rX3_5_i[17]=2.08684400101781797e-02; rX4_5_r[17]=2.27151565840222648e-02; rX4_5_i[17]=5.26801318589466550e-02; rX6_7_r[17]=1.72815086512226046e-02; rX6_7_i[17]=5.56312529556305321e-02; rX6_8_r[17]=5.88131188625974841e-02; rX6_8_i[17]=1.59670148193257165e-02; rX6_9_r[17]=8.42845295528542732e-02; rX6_9_i[17]=6.52834612020697889e-03; rX6_10_r[17]=9.50415525082931589e-02; rX6_10_i[17]=-1.75885831198787750e-02; rX6_11_r[17]=3.44207322613337419e-02; rX6_11_i[17]=-8.91257638500419919e-02; rX7_8_r[17]=9.44288886852872322e-02; rX7_8_i[17]=5.97677985276018758e-02; rX7_9_r[17]=1.06349856548712943e-01; rX7_9_i[17]=2.08028240659072321e-02; rX7_10_r[17]=1.08715518959253271e-01; rX7_10_i[17]=-8.62074184431855239e-02; rX7_11_r[17]=9.68096003902538804e-02; rX7_11_i[17]=-1.80646783739458749e-02; rX8_9_r[17]=9.87541451190596248e-02; rX8_9_i[17]=-2.52996324327132739e-02; rX8_10_r[17]=9.60941473479415137e-02; rX8_10_i[17]=3.15431574352118826e-02; rX8_11_r[17]=8.92906635329880488e-02; rX8_11_i[17]=7.28732916360170114e-03; rX9_10_r[17]=1.00465614898329642e-01; rX9_10_i[17]=5.63430751993637263e-02; rX9_11_r[17]=5.02296245710215430e-02; rX9_11_i[17]=2.95430706409354829e-02; rX10_11_r[17]=2.66590992249252229e-02; rX10_11_i[17]=4.71392350410227284e-02;
    qX_r[18]=2.84771434146563196e-01; qX_i[18]=1.57093600128992705e-01; rX0_1_r[18]=-1.09406093943969385e+00; rX0_1_i[18]=1.68196153311926222e-01; rX0_2_r[18]=-8.14018028058524856e-01; rX0_2_i[18]=2.63331852943279410e+00; rX0_3_r[18]=3.87966865788639481e-01; rX0_3_i[18]=1.39592759475192074e+00; rX0_4_r[18]=1.47052886214833434e+00; rX0_4_i[18]=-2.22876085394393986e+00; rX0_5_r[18]=1.88394191355906626e+00; rX0_5_i[18]=-3.58950693047504732e+00; rX1_2_r[18]=-7.14914219105829307e-01; rX1_2_i[18]=1.14009262367442088e+00; rX1_3_r[18]=1.79854559470590841e-01; rX1_3_i[18]=1.17241309034409902e+00; rX1_4_r[18]=1.41469247292466171e+00; rX1_4_i[18]=-8.21952291769543653e-01; rX1_5_r[18]=1.52696808773655079e+00; rX1_5_i[18]=-2.37351320861422188e+00; rX2_3_r[18]=8.24002592227676689e-01; rX2_3_i[18]=-2.34219234635302964e+00; rX2_4_r[18]=-3.22415677998321229e-02; rX2_4_i[18]=1.51666324231748795e+00; rX2_5_r[18]=3.69580648304859594e-01; rX2_5_i[18]=1.46945550888962906e+00; rX3_4_r[18]=-5.80813527143889008e-01; rX3_4_i[18]=9.13091327302658740e-01; rX3_5_r[18]=-6.18246179006136876e-01; rX3_5_i[18]=2.35558796139174698e+00; rX4_5_r[18]=-1.13386353228829750e+00; rX4_5_i[18]=3.04672990336659233e-01; rX6_7_r[18]=-1.15691989578788768e+00; rX6_7_i[18]=2.15638654391592549e-01; rX6_8_r[18]=-4.98219166548055870e-01; rX6_8_i[18]=2.05041611530310242e+00; rX6_9_r[18]=3.41615220239431805e-01; rX6_9_i[18]=1.41647573450367448e+00; rX6_10_r[18]=1.52895173074031687e+00; rX6_10_i[18]=-2.34038857719539539e+00; rX6_11_r[18]=1.82565449835330496e+00; rX6_11_i[18]=-3.56319408880193889e+00; rX7_8_r[18]=-7.02122949159261434e-01; rX7_8_i[18]=1.20397676004524223e+00; rX7_9_r[18]=2.49049703901919994e-01; rX7_9_i[18]=1.12120995991641359e+00; rX7_10_r[18]=1.80851716693706432e+00; rX7_10_i[18]=-1.42556216838105354e+00; rX7_11_r[18]=1.58093886595773037e+00; rX7_11_i[18]=-2.51425360663573816e+00; rX8_9_r[18]=7.50462039605415798e-01; rX8_9_i[18]=-2.22821402817924197e+00; rX8_10_r[18]=-5.38669669158138992e-02; rX8_10_i[18]=1.65279313825497165e+00; rX8_11_r[18]=3.02955317545372915e-01; rX8_11_i[18]=1.56359446465671437e+00; rX9_10_r[18]=-6.04742476559983144e-01; rX9_10_i[18]=9.84855865940684971e-01; rX9_11_r[18]=-8.15056630691643358e-01; rX9_11_i[18]=2.70461556328587482e+00; rX10_11_r[18]=-9.51113893666863053e-01; rX10_11_i[18]=-1.01029356842159301e-01;
    qX_r[19]=8.23188146541529386e-01; qX_i[19]=4.77562400059851844e-01; rX0_1_r[19]=8.93135424401478445e-02; rX0_1_i[19]=5.89094840510048859e-02; rX0_2_r[19]=1.22882590533224673e-01; rX0_2_i[19]=1.29459414170103905e-02; rX0_3_r[19]=6.95850131558712198e-02; rX0_3_i[19]=-7.91544555888482326e-02; rX0_4_r[19]=6.44217717728488588e-03; rX0_4_i[19]=-1.06947731047694519e-01; rX0_5_r[19]=-4.11029223225037946e-02; rX0_5_i[19]=-1.20907221639906734e-01; rX1_2_r[19]=1.38613694177382313e-01; rX1_2_i[19]=-2.11649908500031736e-02; rX1_3_r[19]=1.12815973003904335e-01; rX1_3_i[19]=-4.91836142966617304e-02; rX1_4_r[19]=5.85996783565964560e-02; rX1_4_i[19]=-1.48050394092336779e-01; rX1_5_r[19]=9.91778431769670642e-03; rX1_5_i[19]=-1.13432795973831602e-01; rX2_3_r[19]=9.05984036423308908e-02; rX2_3_i[19]=-1.01957329610342678e-01; rX2_4_r[19]=1.18725982671586641e-01; rX2_4_i[19]=-3.12000594114535054e-02; rX2_5_r[19]=7.52858560942334942e-02; rX2_5_i[19]=-8.36963371729474298e-02; rX3_4_r[19]=1.35844815982355233e-01; rX3_4_i[19]=-3.17779648896453840e-02; rX3_5_r[19]=1.16021674844678721e-01; rX3_5_i[19]=-7.71941709169787944e-03; rX4_5_r[19]=9.50963780944848042e-02; rX4_5_i[19]=5.57014968442657923e-02; rX6_7_r[19]=9.39867334890626821e-02; rX6_7_i[19]=6.73727057949013719e-02; rX6_8_r[19]=1.11859015973393414e-01; rX6_8_i[19]=-1.70250615369196279e-02; rX6_9_r[19]=7.13901150176436267e-02; rX6_9_i[19]=-7.08617247976369713e-02; rX6_10_r[19]=6.25200581368153766e-03; rX6_10_i[19]=-1.12358824584529865e-01; rX6_11_r[19]=-4.10374274777942777e-02; rX6_11_i[19]=-1.10692115928575238e-01; rX7_8_r[19]=1.39692213727535652e-01; rX7_8_i[19]=-2.33088398901727528e-02; rX7_9_r[19]=1.10356131272474317e-01; rX7_9_i[19]=-5.69142066054284176e-02; rX7_10_r[19]=4.88298100167660690e-02; rX7_10_i[19]=-1.88970506129084864e-01; rX7_11_r[19]=7.42271858048573503e-03; rX7_11_i[19]=-1.14779969825001896e-01; rX8_9_r[19]=9.62605886821605722e-02; rX8_9_i[19]=-9.72998381105387999e-02; rX8_10_r[19]=1.16199437570200445e-01; rX8_10_i[19]=-3.22293823006999103e-02; rX8_11_r[19]=7.81716069121049378e-02; rX8_11_i[19]=-7.81084334501942756e-02; rX9_10_r[19]=1.41027746475550275e-01; rX9_10_i[19]=-3.53215229538056050e-02; rX9_11_r[19]=1.23576364605865546e-01; rX9_11_i[19]=8.83138333558508397e-03; rX10_11_r[19]=9.07954780155804941e-02; rX10_11_i[19]=4.53086963126274681e-02;
    qX_r[20]=8.05173040792629413e-01; qX_i[20]=4.87889895653448591e-01; rX0_1_r[20]=-1.92397775603950605e-01; rX0_1_i[20]=2.74627543046299438e-01; rX0_2_r[20]=-2.40336666852282999e-02; rX0_2_i[20]=2.97987223490392139e-01; rX0_3_r[20]=1.60968028589355633e-01; rX0_3_i[20]=1.25953986652085653e-01; rX0_4_r[20]=2.65447589333475953e-01; rX0_4_i[20]=1.13047460823133786e-01; rX0_5_r[20]=3.74215287435078092e-01; rX0_5_i[20]=-8.74486769169422196e-02; rX1_2_r[20]=-5.13451143042726252e-02; rX1_2_i[20]=3.55235204948702976e-01; rX1_3_r[20]=1.38613767897100698e-01; rX1_3_i[20]=3.85676513317820602e-01; rX1_4_r[20]=3.85224141441274370e-01; rX1_4_i[20]=7.16061688590148016e-02; rX1_5_r[20]=2.79020798923965585e-01; rX1_5_i[20]=1.24349911473505159e-01; rX2_3_r[20]=2.22775521906497687e-01; rX2_3_i[20]=2.16616041869747616e-01; rX2_4_r[20]=9.24422465763132806e-02; rX2_4_i[20]=3.94496118816689778e-01; rX2_5_r[20]=1.69788708896210921e-01; rX2_5_i[20]=1.42478627311158179e-01; rX3_4_r[20]=-2.46400616653786007e-02; rX3_4_i[20]=3.51384368735347674e-01; rX3_5_r[20]=3.01227144418283466e-02; rX3_5_i[20]=2.88290149570949228e-01; rX4_5_r[20]=-1.86721619719005749e-01; rX4_5_i[20]=2.90625759618543200e-01; rX6_7_r[20]=-2.16121555305519353e-01; rX6_7_i[20]=2.82684211324912393e-01; rX6_8_r[20]=5.44387668716022691e-02; rX6_8_i[20]=2.81020943713868265e-01; rX6_9_r[20]=1.39291417057229389e-01; rX6_9_i[20]=1.26670384104616812e-01; rX6_10_r[20]=2.78453188927985373e-01; rX6_10_i[20]=1.14558918587431155e-01; rX6_11_r[20]=3.48729348752236934e-01; rX6_11_i[20]=-9.14202438365721293e-02; rX7_8_r[20]=-4.65441868931045777e-02; rX7_8_i[20]=3.58304914605079239e-01; rX7_9_r[20]=1.59009056193055526e-01; rX7_9_i[20]=3.82001246259254468e-01; rX7_10_r[20]=4.89947842688035651e-01; rX7_10_i[20]=6.17978962940431975e-02; rX7_11_r[20]=2.83087148091656804e-01; rX7_11_i[20]=1.17754601250419519e-01; rX8_9_r[20]=2.08810095412109292e-01; rX8_9_i[20]=2.29294556104715580e-01; rX8_10_r[20]=9.70610895740236512e-02; rX8_10_i[20]=3.89096859021942187e-01; rX8_11_r[20]=1.54817643355725204e-01; rX8_11_i[20]=1.47708729052486526e-01; rX9_10_r[20]=-1.80468630847992438e-02; rX9_10_i[20]=3.66169698484044015e-01; rX9_11_r[20]=-1.34920146726735680e-02; rX9_11_i[20]=3.01159143994743694e-01; rX10_11_r[20]=-1.60630519809821820e-01; rX10_11_i[20]=2.82703666797428366e-01;
    qX_r[21]=8.24680029763470324e-01; qX_i[21]=5.14389956896592726e-01; rX0_1_r[21]=-1.20720952059176446e-03; rX0_1_i[21]=-4.39296427182933515e-03; rX0_2_r[21]=-3.19797316776047457e-03; rX0_2_i[21]=-3.68550237657463064e-03; rX0_3_r[21]=-3.60970612778454061e-03; rX0_3_i[21]=1.02283258472256854e-03; rX0_4_r[21]=-4.63311054408554242e-03; rX0_4_i[21]=1.59975377301914694e-03; rX0_5_r[21]=-1.50887680227326229e-03; rX0_5_i[21]=5.89410437660832249e-03; rX1_2_r[21]=-4.32445545492704097e-03; rX1_2_i[21]=-3.00480189198840640e-03; rX1_3_r[21]=-6.32054096876868022e-03; rX1_3_i[21]=-3.15429772951985590e-03; rX1_4_r[21]=-3.85826550105283468e-03; rX1_4_i[21]=4.89065679913264651e-03; rX1_5_r[21]=-4.96175364556732633e-03; rX1_5_i[21]=1.64616728339592850e-03; rX2_3_r[21]=-4.07082459244038040e-03; rX2_3_i[21]=2.37163351081397505e-03; rX2_4_r[21]=-5.92905085134276099e-03; rX2_4_i[21]=-3.82083669325349344e-03; rX2_5_r[21]=-3.93623559068107236e-03; rX2_5_i[21]=9.74486209775116108e-04; rX3_4_r[21]=-4.56550589858403279e-03; rX3_4_i[21]=-2.64884523462144503e-03; rX3_5_r[21]=-3.64406045228689909e-03; rX3_5_i[21]=-2.87567010070460339e-03; rX4_5_r[21]=-1.48367675354701056e-03; rX4_5_i[21]=-4.48189349613454472e-03; rX6_7_r[21]=-1.07142429986685690e-03; rX6_7_i[21]=-4.81580014795948089e-03; rX6_8_r[21]=-3.81205906263314262e-03; rX6_8_i[21]=-2.49432850451215653e-03; rX6_9_r[21]=-3.38056289266239467e-03; rX6_9_i[21]=7.09595481712372287e-04; rX6_10_r[21]=-4.80443378821170629e-03; rX6_10_i[21]=1.74740687994527936e-03; rX6_11_r[21]=-1.17697471174178542e-03; rX6_11_i[21]=5.59497222519775902e-03; rX7_8_r[21]=-4.41367465527262807e-03; rX7_8_i[21]=-2.99078430000432370e-03; rX7_9_r[21]=-6.47928137778351967e-03; rX7_9_i[21]=-2.85829941745949874e-03; rX7_10_r[21]=-4.86714308615660268e-03; rX7_10_i[21]=6.33664590701657308e-03; rX7_11_r[21]=-4.91090854812155798e-03; rX7_11_i[21]=1.74275548502674719e-03; rX8_9_r[21]=-4.09560675569611409e-03; rX8_9_i[21]=2.05775403750617890e-03; rX8_10_r[21]=-5.89084769811522128e-03; rX8_10_i[21]=-3.67132262356283882e-03; rX8_11_r[21]=-3.84374914973015843e-03; rX8_11_i[21]=7.24846407597274419e-04; rX9_10_r[21]=-4.84597692089539737e-03; rX9_10_i[21]=-2.71021975008369984e-03; rX9_11_r[21]=-3.33385548123944515e-03; rX9_11_i[21]=-3.57495495466374257e-03; rX10_11_r[21]=-1.68100585620285380e-03; rX10_11_i[21]=-4.10097275305345774e-03;
    qX_r[22]=7.90857401542774174e-01; qX_i[22]=5.31199688571810325e-01; rX0_1_r[22]=-5.52911956611845043e-02; rX0_1_i[22]=9.78287181029395721e-03; rX0_2_r[22]=-4.07977829285986610e-02; rX0_2_i[22]=1.72270554098258380e-02; rX0_3_r[22]=2.93730755431129177e-02; rX0_3_i[22]=2.27527083664382374e-02; rX0_4_r[22]=2.76543687974651065e-02; rX0_4_i[22]=2.97831104831580845e-02; rX0_5_r[22]=3.66257069065325722e-02; rX0_5_i[22]=-2.56327588726205403e-02; rX1_2_r[22]=-1.48376815337673117e-02; rX1_2_i[22]=3.73826547908341425e-02; rX1_3_r[22]=-2.85227313684997090e-02; rX1_3_i[22]=3.79069888905654642e-02; rX1_4_r[22]=4.28339675370300876e-02; rX1_4_i[22]=-6.17012147065957011e-03; rX1_5_r[22]=2.86939435324385546e-02; rX1_5_i[22]=3.25472749838866815e-02; rX2_3_r[22]=1.28304709847667942e-02; rX2_3_i[22]=-4.46072843301241907e-03; rX2_4_r[22]=-3.55534627011942633e-02; rX2_4_i[22]=3.70339566524222133e-02; rX2_5_r[22]=2.98596472716207706e-02; rX2_5_i[22]=2.60623491710446110e-02; rX3_4_r[22]=-1.09824206200485313e-02; rX3_4_i[22]=3.78991662629629272e-02; rX3_5_r[22]=-3.20243845370397559e-02; rX3_5_i[22]=1.84414467070943625e-02; rX4_5_r[22]=-5.52022069785741976e-02; rX4_5_i[22]=1.26570358715750019e-02; rX6_7_r[22]=-5.96927165561222592e-02; rX6_7_i[22]=9.69214637717339018e-03; rX6_8_r[22]=-2.80947867335977521e-02; rX6_8_i[22]=1.85668698029943964e-02; rX6_9_r[22]=2.58741009817121427e-02; rX6_9_i[22]=2.15249461182674857e-02; rX6_10_r[22]=2.93598899142378245e-02; rX6_10_i[22]=3.07914583297808839e-02; rX6_11_r[22]=3.29364362184205658e-02; rX6_11_i[22]=-2.76695926663207345e-02; rX7_8_r[22]=-1.43938763937004818e-02; rX7_8_i[22]=3.78819969825007277e-02; rX7_9_r[22]=-2.52058263116376122e-02; rX7_9_i[22]=3.81380276240336630e-02; rX7_10_r[22]=5.88116374170570555e-02; rX7_10_i[22]=-2.39582974799626685e-03; rX7_11_r[22]=2.94650508885457921e-02; rX7_11_i[22]=3.14101176116514530e-02; rX8_9_r[22]=1.00452936863843368e-02; rX8_9_i[22]=-3.05934436709107572e-03; rX8_10_r[22]=-3.41387133600751722e-02; rX8_10_i[22]=3.65076375949105747e-02; rX8_11_r[22]=2.73813613444368401e-02; rX8_11_i[22]=2.61254115806844496e-02; rX9_10_r[22]=-1.07903465054345442e-02; rX9_10_i[22]=4.07581723823125311e-02; rX9_11_r[22]=-3.90687368724975531e-02; rX9_11_i[22]=1.81212746552001265e-02; rX10_11_r[22]=-5.15406155907535898e-02; rX10_11_i[22]=1.26611765076667191e-02;
    qX_r[23]=7.69037479411957658e-01; qX_i[23]=5.59649313519645419e-01; rX0_1_r[23]=-3.94697694300281884e-02; rX0_1_i[23]=3.93670973444976077e-02; rX0_2_r[23]=7.42423162914029790e-03; rX0_2_i[23]=5.07617983049575769e-02; rX0_3_r[23]=6.36310667112245515e-02; rX0_3_i[23]=4.92424034217454898e-03; rX0_4_r[23]=1.19008696103888763e-02; rX0_4_i[23]=-1.58624730985680519e-03; rX0_5_r[23]=7.85503560972325571e-02; rX0_5_i[23]=-1.55321930722693863e-02; rX1_2_r[23]=1.84247762538946105e-02; rX1_2_i[23]=3.91687422681148284e-02; rX1_3_r[23]=-9.06247322602686534e-03; rX1_3_i[23]=5.08814433352173245e-02; rX1_4_r[23]=1.30223662350038211e-01; rX1_4_i[23]=4.38360677663580250e-03; rX1_5_r[23]=1.35794116379447608e-02; rX1_5_i[23]=1.11362202277883295e-03; rX2_3_r[23]=9.07010510236718748e-02; rX2_3_i[23]=2.53144801560186775e-02; rX2_4_r[23]=-1.57550443663108108e-02; rX2_4_i[23]=5.30157146502421850e-02; rX2_5_r[23]=6.54749307372853168e-02; rX2_5_i[23]=8.28257809134640664e-03; rX3_4_r[23]=2.20660368693654484e-02; rX3_4_i[23]=3.77828154376469230e-02; rX3_5_r[23]=1.65173837089953417e-02; rX3_5_i[23]=4.82430789938482971e-02; rX4_5_r[23]=-3.80756964337167700e-02; rX4_5_i[23]=4.21949600313114570e-02; rX6_7_r[23]=-4.40840618201917278e-02; rX6_7_i[23]=4.09922304987284172e-02; rX6_8_r[23]=2.02453150577259558e-02; rX6_8_i[23]=4.68630434869837381e-02; rX6_9_r[23]=5.95908421296046861e-02; rX6_9_i[23]=5.02192113077419566e-03; rX6_10_r[23]=1.37737413287518321e-02; rX6_10_i[23]=-1.12939376944056749e-03; rX6_11_r[23]=7.41194477753827768e-02; rX6_11_i[23]=-1.60086484217523452e-02; rX7_8_r[23]=1.89712003606906619e-02; rX7_8_i[23]=3.91478360423635208e-02; rX7_9_r[23]=-5.61052378631280487e-03; rX7_9_i[23]=4.93415464011841970e-02; rX7_10_r[23]=1.46905196802402604e-01; rX7_10_i[23]=1.20656850294974835e-03; rX7_11_r[23]=1.37438042071244149e-02; rX7_11_i[23]=-6.73542073458318702e-04; rX8_9_r[23]=8.85385781648304199e-02; rX8_9_i[23]=2.80754140780626119e-02; rX8_10_r[23]=-1.42900960681057176e-02; rX8_10_i[23]=5.19218917941493344e-02; rX8_11_r[23]=6.31476409577167858e-02; rX8_11_i[23]=9.46898096281972336e-03; rX9_10_r[23]=2.33739079891146541e-02; rX9_10_i[23]=4.06585611328684829e-02; rX9_11_r[23]=9.83623512625292525e-03; rX9_11_i[23]=5.08021674219673453e-02; rX10_11_r[23]=-3.53065144655424767e-02; rX10_11_i[23]=4.06500387333307497e-02;
    qX_r[24]=7.54782691461542754e-01; qX_i[24]=5.82008381634718019e-01; rX0_1_r[24]=-2.83633844007983582e-02; rX0_1_i[24]=1.82744486835208116e-02; rX0_2_r[24]=2.72034968427626016e-03; rX0_2_i[24]=3.54102394287075170e-02; rX0_3_r[24]=1.93107341535765052e-02; rX0_3_i[24]=2.53749121084584119e-02; rX0_4_r[24]=2.76899236184469204e-02; rX0_4_i[24]=1.54532785293411273e-02; rX0_5_r[24]=6.61539302211843760e-02; rX0_5_i[24]=1.12274052517314250e-03; rX1_2_r[24]=-1.93982590396791291e-02; rX1_2_i[24]=4.30387135712931440e-02; rX1_3_r[24]=1.92604317723700375e-02; rX1_3_i[24]=4.43874327716083927e-02; rX1_4_r[24]=6.29489138241327156e-02; rX1_4_i[24]=2.95684807235726821e-02; rX1_5_r[24]=2.71984293496344218e-02; rX1_5_i[24]=1.81002738843936452e-02; rX2_3_r[24]=3.41942853288466700e-02; rX2_3_i[24]=3.99653249931693003e-02; rX2_4_r[24]=1.41290747331015727e-02; rX2_4_i[24]=4.33027402877394982e-02; rX2_5_r[24]=1.90590555835869237e-02; rX2_5_i[24]=2.86933744235395478e-02; rX3_4_r[24]=-1.64126102387449901e-02; rX3_4_i[24]=4.34058123709977275e-02; rX3_5_r[24]=1.00779338852788683e-02; rX3_5_i[24]=3.75517160080381385e-02; rX4_5_r[24]=-2.85119017093981367e-02; rX4_5_i[24]=2.09154181466127860e-02; rX6_7_r[24]=-3.23826450198666099e-02; rX6_7_i[24]=1.72780629926465173e-02; rX6_8_r[24]=1.30330955578858206e-02; rX6_8_i[24]=3.82267352491902773e-02; rX6_9_r[24]=1.64381066885845202e-02; rX6_9_i[24]=2.35722950907884636e-02; rX6_10_r[24]=2.85305165113844718e-02; rX6_10_i[24]=1.66113876472537003e-02; rX6_11_r[24]=6.32566120435238410e-02; rX6_11_i[24]=-1.11569280569020178e-03; rX7_8_r[24]=-1.89097780043738332e-02; rX7_8_i[24]=4.30350259251345013e-02; rX7_9_r[24]=2.26064121361741997e-02; rX7_9_i[24]=4.47460351488037922e-02; rX7_10_r[24]=7.56646363658135396e-02; rX7_10_i[24]=3.43439402105719729e-02; rX7_11_r[24]=2.81576899733280671e-02; rX7_11_i[24]=1.67410101495139019e-02; rX8_9_r[24]=3.14332384416623201e-02; rX8_9_i[24]=4.10292213662349636e-02; rX8_10_r[24]=1.57918094662570299e-02; rX8_10_i[24]=4.31838041566926026e-02; rX8_11_r[24]=1.69193880359416252e-02; rX8_11_i[24]=2.85276633384235895e-02; rX9_10_r[24]=-1.67609081056000128e-02; rX9_10_i[24]=4.60307251878864579e-02; rX9_11_r[24]=4.61793105107121456e-03; rX9_11_i[24]=3.65186310720503546e-02; rX10_11_r[24]=-2.64779748006944669e-02; rX10_11_i[24]=2.07365570144136466e-02;
    qX_r[25]=7.36069153028795387e-01; qX_i[25]=6.03493190114293254e-01; rX0_1_r[25]=-5.01299854721896712e-02; rX0_1_i[25]=-5.99459726254206182e-03; rX0_2_r[25]=-3.92044686960054331e-02; rX0_2_i[25]=9.35038796974045280e-03; rX0_3_r[25]=5.69104124833378754e-03; rX0_3_i[25]=4.55604198046129436e-02; rX0_4_r[25]=-1.10831794702997001e-03; rX0_4_i[25]=3.17047728081748179e-02; rX0_5_r[25]=2.39630779300112617e-02; rX0_5_i[25]=2.09559052335001484e-03; rX1_2_r[25]=-3.84964132480299509e-02; rX1_2_i[25]=4.14576575023989716e-02; rX1_3_r[25]=-4.47136611575177159e-02; rX1_3_i[25]=2.07479430776700557e-02; rX1_4_r[25]=1.76611884571598807e-02; rX1_4_i[25]=3.54118048676500194e-02; rX1_5_r[25]=-2.65389342167315218e-03; rX1_5_i[25]=3.32257163240635700e-02; rX2_3_r[25]=-1.65700722320662394e-02; rX2_3_i[25]=2.44012636632397056e-02; rX2_4_r[25]=-4.79726126651765436e-02; rX2_4_i[25]=1.89422435286227785e-02; rX2_5_r[25]=4.31644117576874924e-03; rX2_5_i[25]=4.79931577876109433e-02; rX3_4_r[25]=-3.64672131653005702e-02; rX3_4_i[25]=4.23432531169081125e-02; rX3_5_r[25]=-3.45911723522374925e-02; rX3_5_i[25]=1.30833195881246128e-02; rX4_5_r[25]=-5.09813825330658055e-02; rX4_5_i[25]=-4.00834818737577647e-03; rX6_7_r[25]=-5.27068311161897826e-02; rX6_7_i[25]=-8.12005536734809741e-03; rX6_8_r[25]=-3.28735264541406488e-02; rX6_8_i[25]=1.43088452529757729e-02; rX6_9_r[25]=4.25772833208279064e-03; rX6_9_i[25]=4.32637009544569948e-02; rX6_10_r[25]=-1.07838961017942838e-03; rX6_10_i[25]=3.26218084690952717e-02; rX6_11_r[25]=2.25629381508377289e-02; rX6_11_i[25]=-4.38371207303646804e-04; rX7_8_r[25]=-3.79384600710919451e-02; rX7_8_i[25]=4.14992151721912186e-02; rX7_9_r[25]=-4.23180884000705429e-02; rX7_9_i[25]=2.21528667565148649e-02; rX7_10_r[25]=2.51197797116646249e-02; rX7_10_i[25]=4.23760692856964480e-02; rX7_11_r[25]=-1.43498823699931676e-03; rX7_11_i[25]=3.24266850747800955e-02; rX8_9_r[25]=-1.89327607149938348e-02; rX8_9_i[25]=2.43931954977982778e-02; rX8_10_r[25]=-4.65364365222590073e-02; rX8_10_i[25]=1.94611105018322253e-02; rX8_11_r[25]=2.90152286732579204e-03; rX8_11_i[25]=4.72003378396647286e-02; rX9_10_r[25]=-3.75691424871153062e-02; rX9_10_i[25]=4.41720600902769794e-02; rX9_11_r[25]=-3.79772962810925943e-02; rX9_11_i[25]=1.08808608112754071e-02; rX10_11_r[25]=-4.97704157892466248e-02; rX10_11_i[25]=-4.12898881224419648e-03;
    qX_r[26]=7.10495807735994078e-01; qX_i[26]=6.32311485501724002e-01; rX0_1_r[26]=-1.77757873449145461e-02; rX0_1_i[26]=-2.40974413496245149e-03; rX0_2_r[26]=-1.17431353225889816e-02; rX0_2_i[26]=2.60157966914657639e-02; rX0_3_r[26]=1.50828182894674808e-02; rX0_3_i[26]=2.08803752642403410e-02; rX0_4_r[26]=-5.70506014041944742e-03; rX0_4_i[26]=-1.84165294360421825e-02; rX0_5_r[26]=4.32668788899291043e-02; rX0_5_i[26]=3.59846135435125045e-02; rX1_2_r[26]=-8.33895307397275118e-03; rX1_2_i[26]=1.37542530259594058e-02; rX1_3_r[26]=-2.50866262450647505e-02; rX1_3_i[26]=-6.02757731627524395e-04; rX1_4_r[26]=5.12580629001538821e-02; rX1_4_i[26]=6.70372549050912842e-02; rX1_5_r[26]=-7.26885706284791534e-03; rX1_5_i[26]=-1.73521111300477711e-02; rX2_3_r[26]=3.32134584538110664e-02; rX2_3_i[26]=5.54339886344465890e-02; rX2_4_r[26]=-2.76254114732823741e-02; rX2_4_i[26]=-9.30643247741165026e-04; rX2_5_r[26]=1.40245358341307188e-02; rX2_5_i[26]=2.30354955723597946e-02; rX3_4_r[26]=-6.70404305718691213e-03; rX3_4_i[26]=1.38345296717811463e-02; rX3_5_r[26]=-7.93454054257821534e-03; rX3_5_i[26]=2.82854606011711737e-02; rX4_5_r[26]=-1.80963133860921228e-02; rX4_5_i[26]=-6.24295045376375914e-04; rX6_7_r[26]=-1.98900865169988061e-02; rX6_7_i[26]=-3.92649756170001651e-03; rX6_8_r[26]=-6.68824749291714506e-03; rX6_8_i[26]=2.88431796048331177e-02; rX6_9_r[26]=1.38892708445759738e-02; rX6_9_i[26]=1.91881914038849154e-02; rX6_10_r[26]=-5.84847849431117082e-03; rX6_10_i[26]=-1.79254896613545815e-02; rX6_11_r[26]=4.19668335035226145e-02; rX6_11_i[26]=3.42240600377119522e-02; rX7_8_r[26]=-7.64392907813420900e-03; rX7_8_i[26]=1.35631057160816599e-02; rX7_9_r[26]=-2.30261163159305726e-02; rX7_9_i[26]=2.24919015405256165e-04; rX7_10_r[26]=5.74045443813208725e-02; rX7_10_i[26]=7.09330122479323866e-02; rX7_11_r[26]=-6.23297138383055189e-03; rX7_11_i[26]=-1.82292314180619863e-02; rX8_9_r[26]=3.13098923951059122e-02; rX8_9_i[26]=5.58047943055542534e-02; rX8_10_r[26]=-2.61964354646381133e-02; rX8_10_i[26]=-5.94766939917888249e-04; rX8_11_r[26]=1.30824941099134638e-02; rX8_11_i[26]=2.26417780859742603e-02; rX9_10_r[26]=-7.30820310965079548e-03; rX9_10_i[26]=1.53898056380768079e-02; rX9_11_r[26]=-1.03283512078533746e-02; rX9_11_i[26]=2.72719149567380928e-02; rX10_11_r[26]=-1.75313262007537295e-02; rX10_11_i[26]=-1.64464753354087506e-03;
    qX_r[27]=6.93188329619840671e-01; qX_i[27]=6.59938546204119403e-01; rX0_1_r[27]=-9.50031322179723837e-03; rX0_1_i[27]=-1.70369133243072034e-02; rX0_2_r[27]=-3.74142970198881224e-03; rX0_2_i[27]=-1.14604645532161956e-03; rX0_3_r[27]=-1.91229532120604714e-02; rX0_3_i[27]=-1.68752275107978029e-03; rX0_4_r[27]=-4.86412601017628329e-03; rX0_4_i[27]=-1.37084060248388322e-03; rX0_5_r[27]=1.46093983090387278e-02; rX0_5_i[27]=5.09236597514154299e-04; rX1_2_r[27]=-3.18566900830132699e-02; rX1_2_i[27]=-1.66878153466545713e-02; rX1_3_r[27]=1.82159712055504131e-03; rX1_3_i[27]=-1.95078447610893017e-03; rX1_4_r[27]=-6.69539202589108668e-03; rX1_4_i[27]=-2.05175865357981428e-03; rX1_5_r[27]=-6.10513748662343172e-03; rX1_5_i[27]=-1.67219554504725995e-03; rX2_3_r[27]=-1.24940599662739082e-02; rX2_3_i[27]=-1.85258158114130558e-02; rX2_4_r[27]=5.40292857574509503e-04; rX2_4_i[27]=-2.41612197013117355e-03; rX2_5_r[27]=-2.04250894588780436e-02; rX2_5_i[27]=-1.04013996288348002e-03; rX3_4_r[27]=-3.10162298978224858e-02; rX3_4_i[27]=-1.63578559962760557e-02; rX3_5_r[27]=-2.66197244542830088e-03; rX3_5_i[27]=9.10342786960667821e-04; rX4_5_r[27]=-1.01375735984067274e-02; rX4_5_i[27]=-1.61491781109321317e-02; rX6_7_r[27]=-9.95966229990912812e-03; rX6_7_i[27]=-1.83739388842444999e-02; rX6_8_r[27]=-2.28019809527454237e-03; rX6_8_i[27]=1.41683805060396949e-03; rX6_9_r[27]=-1.91016485355619617e-02; rX6_9_i[27]=-2.78529654897619310e-03; rX6_10_r[27]=-5.17613492043707702e-03; rX6_10_i[27]=-1.39246322358068200e-03; rX6_11_r[27]=1.44764951777495501e-02; rX6_11_i[27]=-6.45491493675613942e-04; rX7_8_r[27]=-3.12594749356053317e-02; rX7_8_i[27]=-1.65593065358406247e-02; rX7_9_r[27]=2.58640650102305320e-03; rX7_9_i[27]=-9.51887423965013814e-04; rX7_10_r[27]=-4.89072034988036631e-03; rX7_10_i[27]=1.15149747774134304e-03; rX7_11_r[27]=-5.25130340332157376e-03; rX7_11_i[27]=-1.74000480812055015e-03; rX8_9_r[27]=-1.35612477797412909e-02; rX8_9_i[27]=-1.88828675786904612e-02; rX8_10_r[27]=1.28213070278007202e-03; rX8_10_i[27]=-1.73207248644652030e-03; rX8_11_r[27]=-2.06446151415502974e-02; rX8_11_i[27]=-1.30585817579465511e-03; rX9_10_r[27]=-3.17107917327903860e-02; rX9_10_i[27]=-1.56889611416706279e-02; rX9_11_r[27]=-3.34445705590677433e-03; rX9_11_i[27]=9.90138545838006249e-05; rX10_11_r[27]=-9.51455740396608962e-03; rX10_11_i[27]=-1.69537226921252747e-02;
    qX_r[28]=6.66218227105170313e-01; qX_i[28]=6.95630052566430623e-01; rX0_1_r[28]=5.03558984850889773e-03; rX0_1_i[28]=4.42662465299946579e-03; rX0_2_r[28]=-7.28981427195059088e-03; rX0_2_i[28]=4.87709097047869626e-03; rX0_3_r[28]=1.47177935097864108e-02; rX0_3_i[28]=1.90309555602751856e-03; rX0_4_r[28]=1.68042933080793343e-02; rX0_4_i[28]=-1.00050212066011644e-02; rX0_5_r[28]=-5.33115720367897624e-04; rX0_5_i[28]=1.51353562233612349e-02; rX1_2_r[28]=1.72351770464343433e-02; rX1_2_i[28]=4.30621823670351150e-03; rX1_3_r[28]=4.30316397364840890e-03; rX1_3_i[28]=-4.69019814378488983e-03; rX1_4_r[28]=2.94821979545160104e-03; rX1_4_i[28]=2.00778353755694527e-02; rX1_5_r[28]=1.60449531831520359e-02; rX1_5_i[28]=-1.07707490668662101e-02; rX2_3_r[28]=7.56539449657278682e-03; rX2_3_i[28]=2.16623946922382231e-02; rX2_4_r[28]=3.02452623157576728e-03; rX2_4_i[28]=-4.83192585152033161e-03; rX2_5_r[28]=1.37594875469501093e-02; rX2_5_i[28]=2.06955586264437460e-03; rX3_4_r[28]=1.79443247302112953e-02; rX3_4_i[28]=4.43086262755633831e-03; rX3_5_r[28]=-6.69332707323247629e-03; rX3_5_i[28]=6.10815937977858027e-03; rX4_5_r[28]=4.51655682956102287e-03; rX4_5_i[28]=5.19634685846329450e-03; rX6_7_r[28]=4.86448231607044569e-03; rX6_7_i[28]=3.59187733004268312e-03; rX6_8_r[28]=-6.51985134475988916e-03; rX6_8_i[28]=6.40433767671059247e-03; rX6_9_r[28]=1.48091788430717384e-02; rX6_9_i[28]=1.27765639491043081e-03; rX6_10_r[28]=1.66756502442099233e-02; rX6_10_i[28]=-1.03777623035047183e-02; rX6_11_r[28]=-6.55084064703596760e-04; rX6_11_i[28]=1.43362109945033740e-02; rX7_8_r[28]=1.77993447410032396e-02; rX7_8_i[28]=4.59205685797241768e-03; rX7_9_r[28]=4.84605095309718209e-03; rX7_9_i[28]=-4.00436420254007309e-03; rX7_10_r[28]=4.25856489670350512e-03; rX7_10_i[28]=2.19309374448420601e-02; rX7_11_r[28]=1.66352468174092889e-02; rX7_11_i[28]=-1.06355902962722154e-02; rX8_9_r[28]=6.81318737288140550e-03; rX8_9_i[28]=2.13843202471214050e-02; rX8_10_r[28]=3.63693060076999801e-03; rX8_10_i[28]=-4.03489814719861992e-03; rX8_11_r[28]=1.34681825326258137e-02; rX8_11_i[28]=2.22104953397031903e-03; rX9_10_r[28]=1.73243507325204875e-02; rX9_10_i[28]=5.02452079319213631e-03; rX9_11_r[28]=-7.19460016614410953e-03; rX9_11_i[28]=6.07505202311157781e-03; rX10_11_r[28]=5.28342286555180847e-03; rX10_11_i[28]=4.24284961018242448e-03;
    qT_r[0]=6.02075287113396751e-01; qT_i[0]=0.00000000000000000e+00; rT0_6_r[0]=7.33294267396721100e-01; rT0_6_i[0]=0.00000000000000000e+00; rT1_7_r[0]=1.67029750003328176e-01; rT1_7_i[0]=0.00000000000000000e+00; rT2_8_r[0]=2.17322633278851485e-01; rT2_8_i[0]=0.00000000000000000e+00; rT3_9_r[0]=2.07894633264028739e-01; rT3_9_i[0]=0.00000000000000000e+00; rT4_10_r[0]=1.69937264550843764e-01; rT4_10_i[0]=0.00000000000000000e+00; rT5_11_r[0]=7.35703467802975686e-01; rT5_11_i[0]=0.00000000000000000e+00;
    qT_r[1]=9.54878864137077454e-01; qT_i[1]=0.00000000000000000e+00; rT0_6_r[1]=7.27074485679106604e-03; rT0_6_i[1]=0.00000000000000000e+00; rT1_7_r[1]=1.21580246872499877e-02; rT1_7_i[1]=0.00000000000000000e+00; rT2_8_r[1]=1.24320197931132078e-02; rT2_8_i[1]=0.00000000000000000e+00; rT3_9_r[1]=1.24671614363014212e-02; rT3_9_i[1]=0.00000000000000000e+00; rT4_10_r[1]=1.21554318378439188e-02; rT4_10_i[1]=0.00000000000000000e+00; rT5_11_r[1]=7.26263690194299712e-03; rT5_11_i[1]=0.00000000000000000e+00;
    qT_r[2]=9.48102374074784371e-01; qT_i[2]=5.78477492981536862e-02; rT0_6_r[2]=-1.05708600372734270e-03; rT0_6_i[2]=5.53128416413581868e-03; rT1_7_r[2]=2.16687874624325221e-03; rT1_7_i[2]=4.28064347754951273e-03; rT2_8_r[2]=2.35341934767663210e-03; rT2_8_i[2]=7.52920346538062286e-03; rT3_9_r[2]=2.44123194700714922e-03; rT3_9_i[2]=7.46749518498339426e-03; rT4_10_r[2]=2.15796513503253590e-03; rT4_10_i[2]=4.29528784356041343e-03; rT5_11_r[2]=-1.07724917889315220e-03; rT5_11_i[2]=5.54558889572196942e-03;
    qT_r[3]=9.48138156696332390e-01; qT_i[3]=1.06975649610538764e-01; rT0_6_r[3]=-4.61071464923271503e-04; rT0_6_i[3]=-9.24696729224293301e-03; rT1_7_r[3]=6.27718817229797835e-03; rT1_7_i[3]=-1.23398874540094697e-02; rT2_8_r[3]=2.93928794141769169e-03; rT2_8_i[3]=-1.01216072493738925e-02; rT3_9_r[3]=2.99928908265167287e-03; rT3_9_i[3]=-1.01589939439960756e-02; rT4_10_r[3]=6.26956039091635005e-03; rT4_10_i[3]=-1.23296212260120691e-02; rT5_11_r[3]=-4.74728500488981800e-04; rT5_11_i[3]=-9.23831479722175136e-03;
    qT_r[4]=9.42068523035254568e-01; qT_i[4]=1.84313233675443527e-01; rT0_6_r[4]=9.85850116511525175e-04; rT0_6_i[4]=-4.32316275337683614e-04; rT1_7_r[4]=4.15979013851571362e-05; rT1_7_i[4]=5.16723203263469953e-03; rT2_8_r[4]=-2.66179985671762204e-03; rT2_8_i[4]=5.29196089599042602e-03; rT3_9_r[4]=-2.69991179093699964e-03; rT3_9_i[4]=5.27213033687372670e-03; rT4_10_r[4]=4.97363690085277199e-05; rT4_10_i[4]=5.16793668471446713e-03; rT5_11_r[4]=9.94474055924392470e-04; rT5_11_i[4]=-4.28105932648474422e-04;
    qT_r[5]=9.06115305252121694e-01; qT_i[5]=2.36005036024357573e-01; rT0_6_r[5]=-1.23727152708956734e-02; rT0_6_i[5]=1.21028355046654389e-02; rT1_7_r[5]=-5.04789742847627787e-02; rT1_7_i[5]=6.34948042322396652e-03; rT2_8_r[5]=-4.53766427431620614e-02; rT2_8_i[5]=5.48359240120933986e-04; rT3_9_r[5]=-4.56159741196326060e-02; rT3_9_i[5]=5.19224571578051262e-04; rT4_10_r[5]=-5.04339285467548179e-02; rT4_10_i[5]=6.33448764230455479e-03; rT5_11_r[5]=-1.23182880382536712e-02; rT5_11_i[5]=1.21070322780394441e-02;
    qT_r[6]=9.14544276214551477e-01; qT_i[6]=3.09108826490879729e-01; rT0_6_r[6]=-3.48382787160540633e-04; rT0_6_i[6]=1.07866702310769019e-03; rT1_7_r[6]=-2.65080623877582541e-03; rT1_7_i[6]=2.21790557655929385e-03; rT2_8_r[6]=-7.38329638347006031e-04; rT2_8_i[6]=7.75254248226392309e-04; rT3_9_r[6]=-7.09308485415712908e-04; rT3_9_i[6]=8.59193317267230240e-04; rT4_10_r[6]=-2.66251311729692351e-03; rT4_10_i[6]=2.20519557291234828e-03; rT5_11_r[6]=-3.54215128617143421e-04; rT5_11_i[6]=1.05935716449225025e-03;
    qT_r[7]=7.43046550639194781e-01; qT_i[7]=2.52862211064097453e-01; rT0_6_r[7]=-6.63870659131585272e-01; rT0_6_i[7]=-2.15390085120312269e-01; rT1_7_r[7]=-8.53241638918646739e-02; rT1_7_i[7]=-3.15075265163249629e-01; rT2_8_r[7]=-1.08992842330022377e-01; rT2_8_i[7]=-3.25400949021540487e-01; rT3_9_r[7]=-1.03165238503582238e-01; rT3_9_i[7]=-3.29952857899302843e-01; rT4_10_r[7]=-8.61072112632124687e-02; rT4_10_i[7]=-3.13417872222265137e-01; rT5_11_r[7]=-6.65115731356126672e-01; rT5_11_i[7]=-2.14205039669668335e-01;
    qT_r[8]=8.99227659338809993e-01; qT_i[8]=3.20756473535980802e-01; rT0_6_r[8]=-5.15891253480351211e-03; rT0_6_i[8]=2.99645187163772491e-03; rT1_7_r[8]=-1.81765631418502917e-02; rT1_7_i[8]=-3.75789836285950977e-03; rT2_8_r[8]=-1.33662741983451242e-02; rT2_8_i[8]=-3.30849620656447599e-04; rT3_9_r[8]=-1.35700874002335475e-02; rT3_9_i[8]=-3.26312175764413754e-04; rT4_10_r[8]=-1.81427158716634708e-02; rT4_10_i[8]=-3.77580831338460588e-03; rT5_11_r[8]=-5.11467917664264887e-03; rT5_11_i[8]=2.99637924621528858e-03;
    qT_r[9]=8.74845637460473613e-01; qT_i[9]=3.88435021566344685e-01; rT0_6_r[9]=-1.87353244884854039e-03; rT0_6_i[9]=1.58634710432843293e-03; rT1_7_r[9]=1.44412551665853690e-04; rT1_7_i[9]=5.98864723618682286e-04; rT2_8_r[9]=1.91039896215137658e-03; rT2_8_i[9]=6.80482137090807505e-03; rT3_9_r[9]=1.90705793784152382e-03; rT3_9_i[9]=6.86163002544969754e-03; rT4_10_r[9]=1.38822989081409121e-04; rT4_10_i[9]=5.90667078250790411e-04; rT5_11_r[9]=-1.87326861671056302e-03; rT5_11_i[9]=1.57539625898438685e-03;
    qT_r[10]=8.23434198404789597e-01; qT_i[10]=4.69396553970393815e-01; rT0_6_r[10]=8.69611767392292068e-03; rT0_6_i[10]=-6.57360156719024322e-04; rT1_7_r[10]=2.30159884167639335e-02; rT1_7_i[10]=-1.81290680271407739e-02; rT2_8_r[10]=3.10598733029180014e-02; rT2_8_i[10]=5.22958104846572239e-03; rT3_9_r[10]=3.11342859852509792e-02; rT3_9_i[10]=5.02952214596112668e-03; rT4_10_r[10]=2.30377159775275488e-02; rT4_10_i[10]=-1.80967186223658580e-02; rT5_11_r[10]=8.69025752186734605e-03; rT5_11_i[10]=-6.20401963447408792e-04;
    qT_r[11]=8.10254504433783995e-01; qT_i[11]=5.16220555858468044e-01; rT0_6_r[11]=3.77929124114701311e-04; rT0_6_i[11]=-3.12064587338879143e-03; rT1_7_r[11]=-6.56345542030918345e-03; rT1_7_i[11]=-5.66500306043417941e-03; rT2_8_r[11]=-1.28366080969651367e-03; rT2_8_i[11]=-2.96823436207011883e-03; rT3_9_r[11]=-1.36845353954841826e-03; rT3_9_i[11]=-3.09524240245691610e-03; rT4_10_r[11]=-6.53828941194354880e-03; rT4_10_i[11]=-5.66947558936009392e-03; rT5_11_r[11]=3.96345977051856834e-04; rT5_11_i[11]=-3.10547123345593454e-03;
    qT_r[12]=7.80246577716525835e-01; qT_i[12]=5.01479355073224831e-01; rT0_6_r[12]=1.08983382414031011e-02; rT0_6_i[12]=3.74610516240459213e-02; rT1_7_r[12]=7.65803574124387793e-02; rT1_7_i[12]=6.36001805968375439e-02; rT2_8_r[12]=1.09456696608882346e-02; rT2_8_i[12]=6.58206825676493634e-02; rT3_9_r[12]=1.18290608231323823e-02; rT3_9_i[12]=6.63259245618591231e-02; rT4_10_r[12]=7.64094367996889234e-02; rT4_10_i[12]=6.37219660674281652e-02; rT5_11_r[12]=1.07217295801242830e-02; rT5_11_i[12]=3.74300935380681224e-02;
    qT_r[13]=7.70331308178267338e-01; qT_i[13]=5.76986102442157645e-01; rT0_6_r[13]=8.24578542852236868e-04; rT0_6_i[13]=2.45203418223731255e-03; rT1_7_r[13]=6.92259155449248824e-05; rT1_7_i[13]=4.21172651186091894e-03; rT2_8_r[13]=8.79403077239925891e-04; rT2_8_i[13]=8.42664523699149606e-04; rT3_9_r[13]=9.18326462168348638e-04; rT3_9_i[13]=8.93040041223785780e-04; rT4_10_r[13]=5.67887476283217380e-05; rT4_10_i[13]=4.22077948093628388e-03; rT5_11_r[13]=8.14173115464931737e-04; rT5_11_i[13]=2.44988070885575251e-03;
    qT_r[14]=7.23560774952695884e-01; qT_i[14]=6.24802941682896740e-01; rT0_6_r[14]=3.65190956871050800e-03; rT0_6_i[14]=1.16808236333018384e-03; rT1_7_r[14]=5.74373640277037450e-03; rT1_7_i[14]=-4.13209239919055688e-03; rT2_8_r[14]=3.79180316128333028e-03; rT2_8_i[14]=6.13051343880954922e-03; rT3_9_r[14]=3.91051579736939603e-03; rT3_9_i[14]=6.08396081014616046e-03; rT4_10_r[14]=5.76501593349854763e-03; rT4_10_i[14]=-4.09459345291226899e-03; rT5_11_r[14]=3.64301623715557535e-03; rT5_11_i[14]=1.19461363994536837e-03;
    qT_r[15]=6.93307574707908825e-01; qT_i[15]=6.64657914901813140e-01; rT0_6_r[15]=-8.03101632742616841e-04; rT0_6_i[15]=-1.54650412856211254e-03; rT1_7_r[15]=1.32204623388022498e-03; rT1_7_i[15]=-3.17041632926897332e-03; rT2_8_r[15]=-4.16401138844266997e-03; rT2_8_i[15]=-4.38430009742938210e-03; rT3_9_r[15]=-4.03676225487646558e-03; rT3_9_i[15]=-4.41054313135703403e-03; rT4_10_r[15]=1.34925431172705544e-03; rT4_10_i[15]=-3.11388752951735712e-03; rT5_11_r[15]=-8.16473292928086912e-04; rT5_11_i[15]=-1.50889471567361194e-03;
    qT_r[16]=5.49466038834888537e-01; qT_i[16]=6.86051954503868133e-01; rT0_6_r[16]=-6.48379372686432726e-02; rT0_6_i[16]=-4.65692301602209230e-02; rT1_7_r[16]=-1.58517496508422062e-01; rT1_7_i[16]=4.00228786684325624e-03; rT2_8_r[16]=-7.10918324686834885e-02; rT2_8_i[16]=-1.13147931465560261e-02; rT3_9_r[16]=-6.95979752952000374e-02; rT3_9_i[16]=-1.07753454083088559e-02; rT4_10_r[16]=-1.59276959727778278e-01; rT4_10_i[16]=4.76790835120582349e-03; rT5_11_r[16]=-6.54153343402775755e-02; rT5_11_i[16]=-4.65165751889184131e-02;
    qF_r[0]=3.33856481093145530e-01; qF_i[0]=0.00000000000000000e+00; rF0_7_r[0]=3.04905762562339699e-01; rF0_7_i[0]=0.00000000000000000e+00; rF0_8_r[0]=7.47941317447803691e-03; rF0_8_i[0]=0.00000000000000000e+00; rF0_9_r[0]=-2.14809063272150602e-01; rF0_9_i[0]=0.00000000000000000e+00; rF0_10_r[0]=-1.54458385657120084e-01; rF0_10_i[0]=0.00000000000000000e+00; rF0_11_r[0]=-1.57231974131763069e-01; rF0_11_i[0]=0.00000000000000000e+00; rF1_6_r[0]=2.92376875908736678e-01; rF1_6_i[0]=0.00000000000000000e+00; rF1_8_r[0]=3.71193004820345590e-02; rF1_8_i[0]=0.00000000000000000e+00; rF1_9_r[0]=4.85477227915458165e-02; rF1_9_i[0]=0.00000000000000000e+00; rF1_10_r[0]=-5.13725410648552261e-01; rF1_10_i[0]=0.00000000000000000e+00; rF1_11_r[0]=-1.97081801989565458e-01; rF1_11_i[0]=0.00000000000000000e+00; rF2_6_r[0]=-2.97970772845119677e-02; rF2_6_i[0]=0.00000000000000000e+00; rF2_7_r[0]=3.97926742696093835e-02; rF2_7_i[0]=0.00000000000000000e+00; rF2_9_r[0]=-2.99488672223989061e-01; rF2_9_i[0]=0.00000000000000000e+00; rF2_10_r[0]=1.61761177914987349e-02; rF2_10_i[0]=0.00000000000000000e+00; rF2_11_r[0]=-2.70593584914875673e-01; rF2_11_i[0]=0.00000000000000000e+00; rF3_6_r[0]=-3.39304221731697109e-01; rF3_6_i[0]=0.00000000000000000e+00; rF3_7_r[0]=6.61116597616501350e-02; rF3_7_i[0]=0.00000000000000000e+00; rF3_8_r[0]=-3.17532583888345099e-01; rF3_8_i[0]=0.00000000000000000e+00; rF3_10_r[0]=8.96612790886368305e-02; rF3_10_i[0]=0.00000000000000000e+00; rF3_11_r[0]=-1.15333391598471655e-01; rF3_11_i[0]=0.00000000000000000e+00; rF4_6_r[0]=-2.00451480436142720e-01; rF4_6_i[0]=0.00000000000000000e+00; rF4_7_r[0]=-5.10463794820722350e-01; rF4_7_i[0]=0.00000000000000000e+00; rF4_8_r[0]=2.54414985459370142e-02; rF4_8_i[0]=0.00000000000000000e+00; rF4_9_r[0]=1.38376370720909615e-02; rF4_9_i[0]=0.00000000000000000e+00; rF4_11_r[0]=3.65081938329096689e-01; rF4_11_i[0]=0.00000000000000000e+00; rF5_6_r[0]=-1.90409430395380386e-01; rF5_6_i[0]=0.00000000000000000e+00; rF5_7_r[0]=-1.77486890731201274e-01; rF5_7_i[0]=0.00000000000000000e+00; rF5_8_r[0]=-2.43962926008091635e-01; rF5_8_i[0]=0.00000000000000000e+00; rF5_9_r[0]=2.06023371385158464e-02; rF5_9_i[0]=0.00000000000000000e+00; rF5_10_r[0]=3.89775563100550837e-01; rF5_10_i[0]=0.00000000000000000e+00;
    qF_r[1]=9.51983845696461661e-01; qF_i[1]=0.00000000000000000e+00; rF0_7_r[1]=-5.05983297617728939e-03; rF0_7_i[1]=0.00000000000000000e+00; rF0_8_r[1]=4.74139248310854501e-03; rF0_8_i[1]=0.00000000000000000e+00; rF0_9_r[1]=4.20882061801813173e-03; rF0_9_i[1]=0.00000000000000000e+00; rF0_10_r[1]=1.82067398894728266e-03; rF0_10_i[1]=0.00000000000000000e+00; rF0_11_r[1]=1.86234696391976038e-03; rF0_11_i[1]=0.00000000000000000e+00; rF1_6_r[1]=-4.95497195380359672e-03; rF1_6_i[1]=0.00000000000000000e+00; rF1_8_r[1]=-2.21793974205509135e-03; rF1_8_i[1]=0.00000000000000000e+00; rF1_9_r[1]=5.24120047774490495e-03; rF1_9_i[1]=0.00000000000000000e+00; rF1_10_r[1]=5.44407337632308707e-03; rF1_10_i[1]=0.00000000000000000e+00; rF1_11_r[1]=1.93608651557250922e-03; rF1_11_i[1]=0.00000000000000000e+00; rF2_6_r[1]=4.84194741138338405e-03; rF2_6_i[1]=0.00000000000000000e+00; rF2_7_r[1]=-2.29308690471794006e-03; rF2_7_i[1]=0.00000000000000000e+00; rF2_9_r[1]=-9.12729922172884098e-04; rF2_9_i[1]=0.00000000000000000e+00; rF2_10_r[1]=5.20308908873580705e-03; rF2_10_i[1]=0.00000000000000000e+00; rF2_11_r[1]=4.27627947486588882e-03; rF2_11_i[1]=0.00000000000000000e+00; rF3_6_r[1]=4.45578540459199649e-03; rF3_6_i[1]=0.00000000000000000e+00; rF3_7_r[1]=5.11370792451603523e-03; rF3_7_i[1]=0.00000000000000000e+00; rF3_8_r[1]=-9.05980392811136397e-04; rF3_8_i[1]=0.00000000000000000e+00; rF3_10_r[1]=-2.35997816721612332e-03; rF3_10_i[1]=0.00000000000000000e+00; rF3_11_r[1]=5.01431828195124732e-03; rF3_11_i[1]=0.00000000000000000e+00; rF4_6_r[1]=1.90440673457988106e-03; rF4_6_i[1]=0.00000000000000000e+00; rF4_7_r[1]=5.45708598004962606e-03; rF4_7_i[1]=0.00000000000000000e+00; rF4_8_r[1]=5.25858719460590377e-03; rF4_8_i[1]=0.00000000000000000e+00; rF4_9_r[1]=-2.21293178053829243e-03; rF4_9_i[1]=0.00000000000000000e+00; rF4_11_r[1]=-5.09751426119633456e-03; rF4_11_i[1]=0.00000000000000000e+00; rF5_6_r[1]=1.91781772283681584e-03; rF5_6_i[1]=0.00000000000000000e+00; rF5_7_r[1]=1.77008409846817773e-03; rF5_7_i[1]=0.00000000000000000e+00; rF5_8_r[1]=4.28557815274789415e-03; rF5_8_i[1]=0.00000000000000000e+00; rF5_9_r[1]=4.72989436585684753e-03; rF5_9_i[1]=0.00000000000000000e+00; rF5_10_r[1]=-5.14509861327274408e-03; rF5_10_i[1]=0.00000000000000000e+00;
    qF_r[2]=9.43749347203518552e-01; qF_i[2]=7.33403609075203439e-02; rF0_7_r[2]=1.17818533260638288e-02; rF0_7_i[2]=3.27136353140504562e-03; rF0_8_r[2]=1.41640755297061912e-03; rF0_8_i[2]=-1.29019676725093176e-02; rF0_9_r[2]=3.65347765700790991e-03; rF0_9_i[2]=4.21821284181944048e-04; rF0_10_r[2]=1.06370557111532711e-02; rF0_10_i[2]=4.84027951343797991e-03; rF0_11_r[2]=2.32519383751309460e-03; rF0_11_i[2]=-6.11228380794942832e-03; rF1_6_r[2]=1.14396798207546876e-02; rF1_6_i[2]=2.61124336073375891e-03; rF1_8_r[2]=1.40897599428894630e-02; rF1_8_i[2]=6.97939816081286427e-03; rF1_9_r[2]=1.09570070315498213e-02; rF1_9_i[2]=-8.57991584545554110e-03; rF1_10_r[2]=2.01711498272238304e-03; rF1_10_i[2]=-7.25341659572644425e-03; rF1_11_r[2]=1.01989076882159392e-02; rF1_11_i[2]=4.09775641362515076e-03; rF2_6_r[2]=1.02211123755406672e-03; rF2_6_i[2]=-1.35425015321478433e-02; rF2_7_r[2]=1.43105004036175754e-02; rF2_7_i[2]=7.47765271960190540e-03; rF2_9_r[2]=1.21160913757866699e-02; rF2_9_i[2]=-1.08972218603446865e-03; rF2_10_r[2]=1.10737968726866975e-02; rF2_10_i[2]=-8.33379664503613830e-03; rF2_11_r[2]=3.36637254012939115e-03; rF2_11_i[2]=2.48870103255237958e-05; rF3_6_r[2]=2.61614903658287075e-03; rF3_6_i[2]=-1.13876754013763856e-03; rF3_7_r[2]=1.14128817173505294e-02; rF3_7_i[2]=-7.74539238087850000e-03; rF3_8_r[2]=1.20763596848191997e-02; rF3_8_i[2]=-1.16624817789214496e-03; rF3_10_r[2]=1.45713020179214919e-02; rF3_10_i[2]=7.89047793154556108e-03; rF3_11_r[2]=3.39097242234175490e-04; rF3_11_i[2]=-1.46337802158265137e-02; rF4_6_r[2]=1.03493586496411372e-02; rF4_6_i[2]=4.34287649730610934e-03; rF4_7_r[2]=1.97476768564166204e-03; rF4_7_i[2]=-7.34471904290583729e-03; rF4_8_r[2]=1.08865689899721903e-02; rF4_8_i[2]=-8.68082004634151451e-03; rF4_9_r[2]=1.40065330079619972e-02; rF4_9_i[2]=6.95158308541361011e-03; rF4_11_r[2]=1.20500798288203734e-02; rF4_11_i[2]=3.51558378867061760e-03; rF5_6_r[2]=2.07281662954272817e-03; rF5_6_i[2]=-6.45920266584406634e-03; rF5_7_r[2]=1.08452221751064101e-02; rF5_7_i[2]=5.22723545921529534e-03; rF5_8_r[2]=3.33192370914939294e-03; rF5_8_i[2]=-7.52636484294680390e-05; rF5_9_r[2]=1.50244261327815102e-03; rF5_9_i[2]=-1.28251209166948352e-02; rF5_10_r[2]=1.21832982581227527e-02; rF5_10_i[2]=3.78020653567260343e-03;
    qF_r[3]=9.40404937634906513e-01; qF_i[3]=9.72746547684053553e-02; rF0_7_r[3]=-2.83259245749671422e-02; rF0_7_i[3]=1.17063384603991356e-02; rF0_8_r[3]=1.49231659188978922e-02; rF0_8_i[3]=2.51193350609294885e-04; rF0_9_r[3]=-1.25333275493271531e-03; rF0_9_i[3]=-9.60301895528197468e-03; rF0_10_r[3]=-1.08021842556421735e-02; rF0_10_i[3]=4.81910991664064817e-03; rF0_11_r[3]=3.71371715887525980e-03; rF0_11_i[3]=-8.13641632296702231e-04; rF1_6_r[3]=-2.75738170089626158e-02; rF1_6_i[3]=1.12070980592872561e-02; rF1_8_r[3]=-3.31775266379588998e-02; rF1_8_i[3]=4.39667518719706163e-04; rF1_9_r[3]=5.07603120357967390e-03; rF1_9_i[3]=8.31146813812124428e-03; rF1_10_r[3]=6.15899352116131265e-03; rF1_10_i[3]=-1.25700770150575878e-02; rF1_11_r[3]=-9.96024734849136964e-03; rF1_11_i[3]=4.18623813046473288e-03; rF2_6_r[3]=1.56442504877511122e-02; rF2_6_i[3]=-3.19904508301260869e-04; rF2_7_r[3]=-3.37616513520750602e-02; rF2_7_i[3]=7.56618123311681204e-04; rF2_9_r[3]=-2.53222437719392499e-02; rF2_9_i[3]=-3.03718273298100513e-03; rF2_10_r[3]=4.78956142003901953e-03; rF2_10_i[3]=8.48429222397843220e-03; rF2_11_r[3]=-8.28464236568900322e-04; rF2_11_i[3]=-1.00228040505688596e-02; rF3_6_r[3]=4.84288254779623379e-04; rF3_6_i[3]=-1.11053869848616385e-02; rF3_7_r[3]=4.11628700538732312e-03; rF3_7_i[3]=8.96994886056107395e-03; rF3_8_r[3]=-2.52222857567064064e-02; rF3_8_i[3]=-3.08580981998926411e-03; rF3_10_r[3]=-3.42193774082917637e-02; rF3_10_i[3]=1.13606508722033654e-03; rF3_11_r[3]=1.68675443589541563e-02; rF3_11_i[3]=-1.30895865192070106e-03; rF4_6_r[3]=-1.02540363297148572e-02; rF4_6_i[3]=4.39610654674435671e-03; rF4_7_r[3]=6.26769673893458421e-03; rF4_7_i[3]=-1.26302678347989476e-02; rF4_8_r[3]=5.18389056877284309e-03; rF4_8_i[3]=8.20856911273952668e-03; rF4_9_r[3]=-3.31599607188191037e-02; rF4_9_i[3]=3.19758092833963997e-04; rF4_11_r[3]=-2.85801933668578534e-02; rF4_11_i[3]=1.20899404208337988e-02; rF5_6_r[3]=4.09405755021450841e-03; rF5_6_i[3]=-1.17867542039261906e-03; rF5_7_r[3]=-1.12707711488791648e-02; rF5_7_i[3]=5.11073488118908570e-03; rF5_8_r[3]=-6.93266361980765132e-04; rF5_8_i[3]=-1.00667488088632077e-02; rF5_9_r[3]=1.48422941283703081e-02; rF5_9_i[3]=3.74006512641179259e-04; rF5_10_r[3]=-2.88672965563076186e-02; rF5_10_i[3]=1.22902179031931305e-02;
    qF_r[4]=9.41028732623053643e-01; qF_i[4]=1.63779166072389598e-01; rF0_7_r[4]=-1.34402049816954991e-03; rF0_7_i[4]=-3.33763594748690213e-03; rF0_8_r[4]=-6.66174909426563763e-03; rF0_8_i[4]=-6.66513688929400942e-03; rF0_9_r[4]=-3.97415088084492833e-03; rF0_9_i[4]=-2.11133844529616576e-03; rF0_10_r[4]=1.86336352665081631e-03; rF0_10_i[4]=-1.75100587907106738e-03; rF0_11_r[4]=-3.94861634387599740e-03; rF0_11_i[4]=-5.43689638932107720e-03; rF1_6_r[4]=-1.61142689944927245e-03; rF1_6_i[4]=-3.54209934321730565e-03; rF1_8_r[4]=-3.49786292166408969e-03; rF1_8_i[4]=-3.51754657219532441e-03; rF1_9_r[4]=-3.21368648456401207e-03; rF1_9_i[4]=-8.13138631429287211e-03; rF1_10_r[4]=-8.54738350815300446e-03; rF1_10_i[4]=-6.98893484205734793e-03; rF1_11_r[4]=1.53494357080743754e-03; rF1_11_i[4]=-1.96661958667281077e-03; rF2_6_r[4]=-6.95687198445536000e-03; rF2_6_i[4]=-6.84085923054259231e-03; rF2_7_r[4]=-3.32373654579886215e-03; rF2_7_i[4]=-3.33277035075378722e-03; rF2_9_r[4]=-8.29845419314020200e-03; rF2_9_i[4]=-8.43509021540737869e-03; rF2_10_r[4]=-3.11287488249963528e-03; rF2_10_i[4]=-8.04720466117167695e-03; rF2_11_r[4]=-4.18117210764019052e-03; rF2_11_i[4]=-2.18260328096431169e-03; rF3_6_r[4]=-4.73859825694210399e-03; rF3_6_i[4]=-2.50061309890618451e-03; rF3_7_r[4]=-2.86206241868525255e-03; rF3_7_i[4]=-7.86468575438859646e-03; rF3_8_r[4]=-8.32060690367115649e-03; rF3_8_i[4]=-8.47873072764773229e-03; rF3_10_r[4]=-3.12975356884353075e-03; rF3_10_i[4]=-3.23020763574746001e-03; rF3_11_r[4]=-7.46425712424036124e-03; rF3_11_i[4]=-7.13242339380739439e-03; rF4_6_r[4]=1.64586900828858542e-03; rF4_6_i[4]=-1.87456731206546326e-03; rF4_7_r[4]=-8.58100142138688848e-03; rF4_7_i[4]=-7.02423768584393721e-03; rF4_8_r[4]=-3.26371132827109594e-03; rF4_8_i[4]=-8.15033975070557533e-03; rF4_9_r[4]=-3.55107820553523168e-03; rF4_9_i[4]=-3.49444526448601175e-03; rF4_11_r[4]=-1.16352138387814438e-03; rF4_11_i[4]=-3.31862573893242562e-03; rF5_6_r[4]=-4.13021796217572998e-03; rF5_6_i[4]=-5.51170150775001904e-03; rF5_7_r[4]=2.02442913643591498e-03; rF5_7_i[4]=-1.59407210031887732e-03; rF5_8_r[4]=-4.21203105713230386e-03; rF5_8_i[4]=-2.24605731961879896e-03; rF5_9_r[4]=-6.60380789726704252e-03; rF5_9_i[4]=-6.65834824502233285e-03; rF5_10_r[4]=-1.05940642952891714e-03; rF5_10_i[4]=-3.25623333344678047e-03;
    qF_r[5]=9.26618606794450184e-01; qF_i[5]=2.04485292544812680e-01; rF0_7_r[5]=2.86040747567312169e-03; rF0_7_i[5]=1.72678778057463699e-02; rF0_8_r[5]=3.44076424890218339e-03; rF0_8_i[5]=-9.69133567344305710e-03; rF0_9_r[5]=-1.30147989313674980e-02; rF0_9_i[5]=-2.48537699632924661e-03; rF0_10_r[5]=5.40233598703294526e-03; rF0_10_i[5]=7.74838072059119264e-03; rF0_11_r[5]=-2.73927882463979476e-03; rF0_11_i[5]=-5.72842680068867162e-03; rF1_6_r[5]=2.09826899227562400e-03; rF1_6_i[5]=1.69886819020290090e-02; rF1_8_r[5]=-1.35575251059055560e-02; rF1_8_i[5]=1.77610723150555538e-02; rF1_9_r[5]=1.29866839074647931e-02; rF1_9_i[5]=-1.35844453928849829e-03; rF1_10_r[5]=-1.77737422902114681e-02; rF1_10_i[5]=-1.04849443420533990e-02; rF1_11_r[5]=4.48822336310452166e-03; rF1_11_i[5]=7.49812569797139554e-03; rF2_6_r[5]=2.62765996383583934e-03; rF2_6_i[5]=-9.86638654389339169e-03; rF2_7_r[5]=-1.30399609545524247e-02; rF2_7_i[5]=1.80904098612940413e-02; rF2_9_r[5]=-1.90004827665871748e-02; rF2_9_i[5]=9.82257434923646845e-03; rF2_10_r[5]=1.32942357122578063e-02; rF2_10_i[5]=-1.23019882931816975e-03; rF2_11_r[5]=-1.35512213135700714e-02; rF2_11_i[5]=-2.45393143247560515e-03; rF3_6_r[5]=-1.50807797072951087e-02; rF3_6_i[5]=-2.76230885935490863e-03; rF3_7_r[5]=1.39928612102341136e-02; rF3_7_i[5]=-9.83180847067381680e-04; rF3_8_r[5]=-1.90650975801623900e-02; rF3_8_i[5]=9.71751511045339418e-03; rF3_10_r[5]=-1.25114518982516361e-02; rF3_10_i[5]=1.81675714215960710e-02; rF3_11_r[5]=1.24149085009370771e-03; rF3_11_i[5]=-1.01416845972860537e-02; rF4_6_r[5]=4.81183295749194710e-03; rF4_6_i[5]=7.64977471388584695e-03; rF4_7_r[5]=-1.78770639559560733e-02; rF4_7_i[5]=-1.05471880369698446e-02; rF4_8_r[5]=1.28591709998272640e-02; rF4_8_i[5]=-1.35522852133877249e-03; rF4_9_r[5]=-1.36759348858587568e-02; rF4_9_i[5]=1.78792160960887687e-02; rF4_11_r[5]=3.30504311190422126e-03; rF4_11_i[5]=1.71416462555936192e-02; rF5_6_r[5]=-3.21690886510521672e-03; rF5_6_i[5]=-5.74517690418893928e-03; rF5_7_r[5]=5.88803116537174685e-03; rF5_7_i[5]=8.03445288596861366e-03; rF5_8_r[5]=-1.36659106605874024e-02; rF5_8_i[5]=-2.61388803870490991e-03; rF5_9_r[5]=3.58479208314764573e-03; rF5_9_i[5]=-9.73049126865088536e-03; rF5_10_r[5]=3.58864632032558032e-03; rF5_10_i[5]=1.71862161166549676e-02;
    qF_r[6]=9.16077493700587331e-01; qF_i[6]=2.41768326606666029e-01; rF0_7_r[6]=-2.30146436584424555e-03; rF0_7_i[6]=2.26909339553264247e-03; rF0_8_r[6]=-1.51490099986880938e-02; rF0_8_i[6]=-7.56541039596180138e-03; rF0_9_r[6]=-1.65194266844500004e-02; rF0_9_i[6]=1.63994583508149535e-03; rF0_10_r[6]=2.20684023267557331e-04; rF0_10_i[6]=6.62333217728814337e-03; rF0_11_r[6]=-8.76841357885629023e-03; rF0_11_i[6]=-1.10490542917821670e-02; rF1_6_r[6]=-3.06770380589160147e-03; rF1_6_i[6]=1.85277724638428678e-03; rF1_8_r[6]=-1.55462764278006520e-02; rF1_8_i[6]=5.60236783783480373e-03; rF1_9_r[6]=-9.22666304709009004e-03; rF1_9_i[6]=-2.96907508216767615e-03; rF1_10_r[6]=-2.53501013918544967e-02; rF1_10_i[6]=-1.19263987700354984e-02; rF1_11_r[6]=-7.15810035597057087e-04; rF1_11_i[6]=6.22328775641873590e-03; rF2_6_r[6]=-1.59965682652734725e-02; rF2_6_i[6]=-7.85988783117201086e-03; rF2_7_r[6]=-1.50698648911778074e-02; rF2_7_i[6]=6.05999441509152536e-03; rF2_9_r[6]=-2.50767570187735642e-02; rF2_9_i[6]=-7.78024815432339697e-03; rF2_10_r[6]=-8.90086282516836490e-03; rF2_10_i[6]=-2.77532231838431521e-03; rF2_11_r[6]=-1.71032123803059807e-02; rF2_11_i[6]=1.63394134281520339e-03; rF3_6_r[6]=-1.86964231920537620e-02; rF3_6_i[6]=1.09892468178015516e-03; rF3_7_r[6]=-8.21059975085984203e-03; rF3_7_i[6]=-2.40164142054289211e-03; rF3_8_r[6]=-2.51039708700655749e-02; rF3_8_i[6]=-7.91963569243574715e-03; rF3_10_r[6]=-1.45083060515685310e-02; rF3_10_i[6]=6.20890885235978601e-03; rF3_11_r[6]=-1.74309104439976832e-02; rF3_11_i[6]=-8.33345795835723629e-03; rF4_6_r[6]=-3.94605574041322364e-04; rF4_6_i[6]=6.45370850616084311e-03; rF4_7_r[6]=-2.54559257233676894e-02; rF4_7_i[6]=-1.20155674266588606e-02; rF4_8_r[6]=-9.36092543146072216e-03; rF4_8_i[6]=-2.97488136795803163e-03; rF4_9_r[6]=-1.57084287348513325e-02; rF4_9_i[6]=5.73775428933907122e-03; rF4_11_r[6]=-1.79757034469125976e-03; rF4_11_i[6]=2.15810635636100442e-03; rF5_6_r[6]=-9.27636864887000819e-03; rF5_6_i[6]=-1.11125105642075461e-02; rF5_7_r[6]=6.96666625376537096e-04; rF5_7_i[6]=7.04009278564856830e-03; rF5_8_r[6]=-1.71932986371617982e-02; rF5_8_i[6]=1.41539737300329198e-03; rF5_9_r[6]=-1.49836670601189541e-02; rF5_9_i[6]=-7.59704894514947899e-03; rF5_10_r[6]=-1.49919363389761128e-03; rF5_10_i[6]=2.23072882705407189e-03;
    qF_r[7]=7.58975323359419751e-01; qF_i[7]=2.06667716919242600e-01; rF0_7_r[7]=-7.74894331928727143e-01; rF0_7_i[7]=-4.56982175811657954e-01; rF0_8_r[7]=1.35846015909788898e-01; rF0_8_i[7]=3.94582050896010839e-01; rF0_9_r[7]=7.20098593040925050e-01; rF0_9_i[7]=2.94269191054237933e-01; rF0_10_r[7]=1.16190601476438782e-01; rF0_10_i[7]=-1.28902229632180704e-01; rF0_11_r[7]=2.25658857555231324e-01; rF0_11_i[7]=1.74235384501716495e-01; rF1_6_r[7]=-7.34223624680660492e-01; rF1_6_i[7]=-4.42060455464523272e-01; rF1_8_r[7]=3.55541797586318639e-02; rF1_8_i[7]=-2.74291167842026340e-01; rF1_9_r[7]=3.84410552012869012e-03; rF1_9_i[7]=2.02308673886220175e-01; rF1_10_r[7]=9.33254960044522353e-01; rF1_10_i[7]=4.75244110739095449e-01; rF1_11_r[7]=1.67828979667217604e-01; rF1_11_i[7]=-1.16418191735434537e-01; rF2_6_r[7]=1.84028371092072457e-01; rF2_6_i[7]=4.03954412997958756e-01; rF2_7_r[7]=1.43616942826258788e-02; rF2_7_i[7]=-2.90184111258418864e-01; rF2_9_r[7]=2.99536142378144243e-01; rF2_9_i[7]=-9.54340163689705451e-02; rF2_10_r[7]=-1.00638419868104671e-02; rF2_10_i[7]=1.89980050890068669e-01; rF2_11_r[7]=7.60668808142494046e-01; rF2_11_i[7]=2.89889469544801215e-01; rF3_6_r[7]=8.50800105837226317e-01; rF3_6_i[7]=3.07232296019246010e-01; rF3_7_r[7]=-4.69512427468595853e-02; rF3_7_i[7]=1.80431418378706410e-01; rF3_8_r[7]=2.99156335368385762e-01; rF3_8_i[7]=-9.28524193777149481e-02; rF3_10_r[7]=-1.81906971965242158e-02; rF3_10_i[7]=-2.92553458267067745e-01; rF3_11_r[7]=2.67771259074101209e-01; rF3_11_i[7]=4.15724107918515495e-01; rF4_6_r[7]=1.54717233663317383e-01; rF4_6_i[7]=-1.26583064015524466e-01; rF4_7_r[7]=9.36851251421116027e-01; rF4_7_i[7]=4.79248800078077242e-01; rF4_8_r[7]=1.34619146400926232e-02; rF4_8_i[7]=2.00426591270635474e-01; rF4_9_r[7]=4.86044830630396746e-02; rF4_9_i[7]=-2.79965026588383181e-01; rF4_11_r[7]=-8.11003957170663092e-01; rF4_11_i[7]=-4.48678349211900085e-01; rF5_6_r[7]=2.58840517185317365e-01; rF5_6_i[7]=1.73721808122920984e-01; rF5_7_r[7]=9.95417364602266402e-02; rF5_7_i[7]=-1.48767335408949430e-01; rF5_8_r[7]=7.58968732929089951e-01; rF5_8_i[7]=3.01025746637918201e-01; rF5_9_r[7]=1.24321723501445908e-01; rF5_9_i[7]=3.96681878258003828e-01; rF5_10_r[7]=-8.30924573241272113e-01; rF5_10_i[7]=-4.48850900112572448e-01;
    qF_r[8]=9.05517823778342335e-01; qF_i[8]=3.04910010979721924e-01; rF0_7_r[8]=6.51844742039798804e-04; rF0_7_i[8]=-2.69003737536470085e-03; rF0_8_r[8]=-1.48997853053001259e-03; rF0_8_i[8]=-2.58530449022758950e-03; rF0_9_r[8]=-1.23613956788843531e-03; rF0_9_i[8]=7.26905655086252950e-03; rF0_10_r[8]=4.16514113026233024e-03; rF0_10_i[8]=-2.47963315108880832e-03; rF0_11_r[8]=-3.86932746641579671e-03; rF0_11_i[8]=4.39066849733254626e-04; rF1_6_r[8]=1.03389217300484115e-03; rF1_6_i[8]=-2.06512333336988279e-03; rF1_8_r[8]=1.19561585989577061e-03; rF1_8_i[8]=6.60361740771111400e-03; rF1_9_r[8]=3.70244249011014454e-03; rF1_9_i[8]=-6.80807754399762825e-03; rF1_10_r[8]=-5.73804288277481381e-03; rF1_10_i[8]=7.59126220131129716e-03; rF1_11_r[8]=4.68114662362496652e-03; rF1_11_i[8]=-1.79747744705959314e-03; rF2_6_r[8]=-9.81075894386720373e-04; rF2_6_i[8]=-2.01947367100579036e-03; rF2_7_r[8]=1.07470724994808507e-03; rF2_7_i[8]=6.06383071486423300e-03; rF2_9_r[8]=-2.93393635988121624e-03; rF2_9_i[8]=7.47504984658434440e-03; rF2_10_r[8]=3.52274099416266572e-03; rF2_10_i[8]=-7.11609013301518767e-03; rF2_11_r[8]=-7.83815696461053206e-04; rF2_11_i[8]=7.46035382238035855e-03; rF3_6_r[8]=1.92725567031048345e-04; rF3_6_i[8]=8.50033030640321048e-03; rF3_7_r[8]=3.20340153482055485e-03; rF3_7_i[8]=-7.68679684711190674e-03; rF3_8_r[8]=-2.99926343654668926e-03; rF3_8_i[8]=7.56479956271140230e-03; rF3_10_r[8]=7.33808592260960942e-04; rF3_10_i[8]=5.69724474263800813e-03; rF3_11_r[8]=-1.12291882382909605e-04; rF3_11_i[8]=-1.10705497837136450e-03; rF4_6_r[8]=4.54985704259006692e-03; rF4_6_i[8]=-2.12485914586967852e-03; rF4_7_r[8]=-5.70931094482051218e-03; rF4_7_i[8]=7.73404196981714986e-03; rF4_8_r[8]=3.80181110679323050e-03; rF4_8_i[8]=-6.76604073410880507e-03; rF4_9_r[8]=1.40244732168031110e-03; rF4_9_i[8]=6.57010840757187454e-03; rF4_11_r[8]=2.01785231232381258e-04; rF4_11_i[8]=-2.77721837868918778e-03; rF5_6_r[8]=-3.50488429065600859e-03; rF5_6_i[8]=6.62871264488502487e-04; rF5_7_r[8]=4.00527607703111618e-03; rF5_7_i[8]=-3.04284049630262204e-03; rF5_8_r[8]=-8.19605371981674572e-04; rF5_8_i[8]=7.69196053408462144e-03; rF5_9_r[8]=-1.63332064599836413e-03; rF5_9_i[8]=-2.61452884831744458e-03; rF5_10_r[8]=1.55765527064827557e-05; rF5_10_i[8]=-2.93849470305202788e-03;
    qF_r[9]=8.86255886824170669e-01; qF_i[9]=3.13391721394024991e-01; rF0_7_r[9]=1.48894971268193812e-02; rF0_7_i[9]=9.39860053381965169e-03; rF0_8_r[9]=-1.96417227307988523e-02; rF0_8_i[9]=-6.72609404608459898e-03; rF0_9_r[9]=-3.52460135386606990e-02; rF0_9_i[9]=1.94440718480965724e-02; rF0_10_r[9]=6.12760134897159369e-03; rF0_10_i[9]=2.09451809357914763e-02; rF0_11_r[9]=-8.64649791515402846e-03; rF0_11_i[9]=-1.77474323211519597e-02; rF1_6_r[9]=1.25011052441739521e-02; rF1_6_i[9]=9.70453963575083726e-03; rF1_8_r[9]=-1.96786453902337184e-02; rF1_8_i[9]=3.33006083247640236e-02; rF1_9_r[9]=-3.82524801415102655e-03; rF1_9_i[9]=5.56075885412336650e-03; rF1_10_r[9]=-4.48253298275107237e-02; rF1_10_i[9]=-3.95707258990079993e-03; rF1_11_r[9]=3.39939998424172198e-03; rF1_11_i[9]=2.15851642220738701e-02; rF2_6_r[9]=-2.20182067268137431e-02; rF2_6_i[9]=-5.94153240784646691e-03; rF2_7_r[9]=-1.79102159720834590e-02; rF2_7_i[9]=3.36894913187106779e-02; rF2_9_r[9]=-3.08488716867281638e-02; rF2_9_i[9]=1.13104636971375263e-02; rF2_10_r[9]=-2.63187605795892456e-03; rF2_10_i[9]=5.45993999743990370e-03; rF2_11_r[9]=-3.64435937884969238e-02; rF2_11_i[9]=2.06117699659251162e-02; rF3_6_r[9]=-4.08960827286494466e-02; rF3_6_i[9]=2.21748783282719603e-02; rF3_7_r[9]=-5.39024115225012726e-04; rF3_7_i[9]=5.27696450843613465e-03; rF3_8_r[9]=-3.10405731630761551e-02; rF3_8_i[9]=1.09908860722473366e-02; rF3_10_r[9]=-1.64079949414236217e-02; rF3_10_i[9]=3.31555144735460883e-02; rF3_11_r[9]=-2.59196097714627857e-02; rF3_11_i[9]=-4.52151102408313976e-03; rF4_6_r[9]=4.55887064086657901e-03; rF4_6_i[9]=2.16577357297847231e-02; rF4_7_r[9]=-4.52598076289797147e-02; rF4_7_i[9]=-4.08491267301947132e-03; rF4_8_r[9]=-4.08918040735591678e-03; rF4_8_i[9]=5.81736422255985965e-03; rF4_9_r[9]=-1.98563895722056426e-02; rF4_9_i[9]=3.39831887405461913e-02; rF4_11_r[9]=1.57606166692584627e-02; rF4_11_i[9]=8.10302440476179039e-03; rF5_6_r[9]=-9.81381298417634100e-03; rF5_6_i[9]=-1.69133456559011630e-02; rF5_7_r[9]=8.03130600242057263e-03; rF5_7_i[9]=2.12820812663866710e-02; rF5_8_r[9]=-3.70960749218225763e-02; rF5_8_i[9]=2.01443472777852045e-02; rF5_9_r[9]=-1.93520597470337383e-02; rF5_9_i[9]=-7.14269090232161601e-03; rF5_10_r[9]=1.64776603434632317e-02; rF5_10_i[9]=7.73258329713611813e-03;
    qF_r[10]=8.75834434148378471e-01; qF_i[10]=3.91641742753029320e-01; rF0_7_r[10]=-2.58857794911924967e-03; rF0_7_i[10]=3.01337284865728057e-03; rF0_8_r[10]=3.18144234488422668e-03; rF0_8_i[10]=1.89924630908797488e-03; rF0_9_r[10]=6.42245401321150933e-03; rF0_9_i[10]=3.04524706085212635e-03; rF0_10_r[10]=2.40542174930935028e-03; rF0_10_i[10]=6.08167450297248183e-03; rF0_11_r[10]=-1.14691660839985501e-03; rF0_11_i[10]=-1.77033163970774011e-03; rF1_6_r[10]=-1.98238505490114150e-03; rF1_6_i[10]=2.96368067246243361e-03; rF1_8_r[10]=3.41408071451282033e-03; rF1_8_i[10]=4.74792762934848813e-03; rF1_9_r[10]=4.03340942636300302e-03; rF1_9_i[10]=7.01273570608791294e-03; rF1_10_r[10]=3.96748245248181204e-03; rF1_10_i[10]=-2.67657805756552677e-03; rF1_11_r[10]=3.08242138382864303e-03; rF1_11_i[10]=5.94687813615431011e-03; rF2_6_r[10]=3.76487486920744742e-03; rF2_6_i[10]=1.70617673206552366e-03; rF2_7_r[10]=2.95214936065272757e-03; rF2_7_i[10]=4.58694054694562883e-03; rF2_9_r[10]=1.33782470533734652e-03; rF2_9_i[10]=-5.75380717446671418e-04; rF2_10_r[10]=3.69889142576608617e-03; rF2_10_i[10]=7.05201912998049390e-03; rF2_11_r[10]=6.68014936867531058e-03; rF2_11_i[10]=2.72225533092048657e-03; rF3_6_r[10]=7.79668331756190776e-03; rF3_6_i[10]=2.32906056608265383e-03; rF3_7_r[10]=3.19066737859454320e-03; rF3_7_i[10]=7.04026720577350350e-03; rF3_8_r[10]=1.40274451243473509e-03; rF3_8_i[10]=-4.62519421596729961e-04; rF3_10_r[10]=2.60730715200462254e-03; rF3_10_i[10]=4.69852888502457055e-03; rF3_11_r[10]=4.71801670639634095e-03; rF3_11_i[10]=1.36981167958105123e-03; rF4_6_r[10]=2.76539977074836789e-03; rF4_6_i[10]=5.90967438542930931e-03; rF4_7_r[10]=4.07307782510512098e-03; rF4_7_i[10]=-2.62326690983940344e-03; rF4_8_r[10]=4.09242978245595579e-03; rF4_8_i[10]=6.94869706999389890e-03; rF4_9_r[10]=3.43885600342513226e-03; rF4_9_i[10]=4.54841679125666479e-03; rF4_11_r[10]=-2.76022781108140828e-03; rF4_11_i[10]=3.38012099821466318e-03; rF5_6_r[10]=-8.85432181753208637e-04; rF5_6_i[10]=-1.99352307220375131e-03; rF5_7_r[10]=1.87068681516968207e-03; rF5_7_i[10]=5.96104615195742777e-03; rF5_8_r[10]=6.88718517819332868e-03; rF5_8_i[10]=2.86892655535208067e-03; rF5_9_r[10]=3.11838936354836855e-03; rF5_9_i[10]=2.02136104092862177e-03; rF5_10_r[10]=-2.90788020428406910e-03; rF5_10_i[10]=3.47167302804449532e-03;
    qF_r[11]=8.60146063133369054e-01; qF_i[11]=3.94915074563691404e-01; rF0_7_r[11]=7.99184182856914165e-03; rF0_7_i[11]=-2.44360001579732383e-04; rF0_8_r[11]=-8.25058226985491902e-03; rF0_8_i[11]=5.13552136028953853e-04; rF0_9_r[11]=-2.05418480077851559e-02; rF0_9_i[11]=2.71119710791637540e-02; rF0_10_r[11]=5.96970295725765434e-04; rF0_10_i[11]=2.59458826764756914e-03; rF0_11_r[11]=-1.06102615564702442e-03; rF0_11_i[11]=-6.29556464521468379e-03; rF1_6_r[11]=6.86059667362732065e-03; rF1_6_i[11]=1.08534309831320513e-03; rF1_8_r[11]=-1.15569256858712079e-02; rF1_8_i[11]=3.04421063454478683e-02; rF1_9_r[11]=-2.43389436640410349e-03; rF1_9_i[11]=-5.97972505179006526e-03; rF1_10_r[11]=-1.88512527820905093e-02; rF1_10_i[11]=2.12005951318696775e-02; rF1_11_r[11]=-4.98200849614668624e-04; rF1_11_i[11]=4.24994914289902621e-03; rF2_6_r[11]=-9.03884433887115930e-03; rF2_6_i[11]=2.11064629358410655e-03; rF2_7_r[11]=-1.02934007724035537e-02; rF2_7_i[11]=2.98646171966101999e-02; rF2_9_r[11]=-1.00744158711039093e-02; rF2_9_i[11]=2.56008397445993269e-02; rF2_10_r[11]=-1.80498757159533170e-03; rF2_10_i[11]=-6.75148727964419628e-03; rF2_11_r[11]=-2.03843252376915765e-02; rF2_11_i[11]=2.83282012673480577e-02; rF3_6_r[11]=-2.18589059466184968e-02; rF3_6_i[11]=3.14285062010599067e-02; rF3_7_r[11]=-7.65783212608728715e-04; rF3_7_i[11]=-7.74371326989652803e-03; rF3_8_r[11]=-1.04342507502609306e-02; rF3_8_i[11]=2.54748412514052142e-02; rF3_10_r[11]=-9.83497761005737436e-03; rF3_10_i[11]=2.89297743513709169e-02; rF3_11_r[11]=-1.02734408853884275e-02; rF3_11_i[11]=4.75120758185245285e-03; rF4_6_r[11]=2.37819600024547010e-04; rF4_6_i[11]=3.68975350114540733e-03; rF4_7_r[11]=-1.91726526964754555e-02; rF4_7_i[11]=2.13003548442952315e-02; rF4_8_r[11]=-2.41715612091265419e-03; rF4_8_i[11]=-5.72821542349933981e-03; rF4_9_r[11]=-1.11967145187529225e-02; rF4_9_i[11]=3.09250598298928051e-02; rF4_11_r[11]=7.57420385142855684e-03; rF4_11_i[11]=-1.38367862727367934e-03; rF5_6_r[11]=-1.11915039839135199e-03; rF5_6_i[11]=-5.28600708393068240e-03; rF5_7_r[11]=1.96540183247600597e-03; rF5_7_i[11]=1.77441381789819629e-03; rF5_8_r[11]=-2.11265205479244239e-02; rF5_8_i[11]=2.84270060769890344e-02; rF5_9_r[11]=-8.37401450107973580e-03; rF5_9_i[11]=1.23426512840327869e-04; rF5_10_r[11]=7.66812245489032623e-03; rF5_10_i[11]=-1.88197796687761612e-03;
    qF_r[12]=8.34947062191080391e-01; qF_i[12]=4.63884325501948025e-01; rF0_7_r[12]=-2.08698589795539285e-04; rF0_7_i[12]=1.76760274912625675e-03; rF0_8_r[12]=9.29953111552354883e-03; rF0_8_i[12]=2.90332862022093076e-03; rF0_9_r[12]=7.95854505765599025e-03; rF0_9_i[12]=9.90934923212954087e-03; rF0_10_r[12]=-3.63874123172413253e-03; rF0_10_i[12]=7.52768521361693761e-03; rF0_11_r[12]=7.38966380119915854e-03; rF0_11_i[12]=-4.15076049077369238e-03; rF1_6_r[12]=2.95103676352600022e-04; rF1_6_i[12]=1.94410817144703989e-03; rF1_8_r[12]=4.50123011482348682e-03; rF1_8_i[12]=1.06193239824455901e-02; rF1_9_r[12]=3.29795127983052239e-03; rF1_9_i[12]=7.53271840417267090e-03; rF1_10_r[12]=1.71686710864744733e-02; rF1_10_i[12]=1.48615245213678908e-03; rF1_11_r[12]=-3.05106720808565523e-03; rF1_11_i[12]=7.64174741854285744e-03; rF2_6_r[12]=9.84090909940590897e-03; rF2_6_i[12]=2.91656822840707540e-03; rF2_7_r[12]=4.20799189347822924e-03; rF2_7_i[12]=1.02753327067745849e-02; rF2_9_r[12]=1.38767243561297871e-02; rF2_9_i[12]=3.01215196147210746e-03; rF2_10_r[12]=2.95562690411131559e-03; rF2_10_i[12]=7.45951869323148876e-03; rF2_11_r[12]=8.25221793168902200e-03; rF2_11_i[12]=9.66631992311568246e-03; rF3_6_r[12]=9.32017407873171264e-03; rF3_6_i[12]=9.69030015938978154e-03; rF3_7_r[12]=2.58260163625996650e-03; rF3_7_i[12]=7.25085452495738240e-03; rF3_8_r[12]=1.38702764039585671e-02; rF3_8_i[12]=3.17242180229450853e-03; rF3_10_r[12]=3.90636958914203618e-03; rF3_10_i[12]=1.02574172706564777e-02; rF3_11_r[12]=1.07086397877055612e-02; rF3_11_i[12]=2.93949441237260477e-03; rF4_6_r[12]=-3.32280678279460321e-03; rF4_6_i[12]=7.48240967081951775e-03; rF4_7_r[12]=1.72312499429390815e-02; rF4_7_i[12]=1.57807613765523561e-03; rF4_8_r[12]=3.35700802497756155e-03; rF4_8_i[12]=7.49837262296929215e-03; rF4_9_r[12]=4.59802250930243118e-03; rF4_9_i[12]=1.04212182826670333e-02; rF4_11_r[12]=-4.64668212402371465e-04; rF4_11_i[12]=2.08635296715410428e-03; rF5_6_r[12]=7.65356591602235365e-03; rF5_6_i[12]=-4.28997953906110497e-03; rF5_7_r[12]=-4.08769209798887437e-03; rF5_7_i[12]=7.19200651619426520e-03; rF5_8_r[12]=8.39846389429792055e-03; rF5_8_i[12]=9.90694741499149184e-03; rF5_9_r[12]=9.20549413465988377e-03; rF5_9_i[12]=3.00273186490796840e-03; rF5_10_r[12]=-5.86082405430824577e-04; rF5_10_i[12]=2.13848853074553738e-03;
    qF_r[13]=8.16787133014960309e-01; qF_i[13]=4.86079625260923076e-01; rF0_7_r[13]=1.69963622798602809e-03; rF0_7_i[13]=-3.49207192851866107e-03; rF0_8_r[13]=2.23671556494273432e-03; rF0_8_i[13]=9.52968666045539902e-04; rF0_9_r[13]=-2.48298388803375788e-03; rF0_9_i[13]=1.60922237405087855e-02; rF0_10_r[13]=5.77505436641628203e-04; rF0_10_i[13]=-6.56853290252439222e-03; rF0_11_r[13]=-2.76182390475592475e-03; rF0_11_i[13]=3.17832427716401109e-03; rF1_6_r[13]=1.97521628722678458e-03; rF1_6_i[13]=-2.68823064468321632e-03; rF1_8_r[13]=-1.83152382676328299e-04; rF1_8_i[13]=1.37374841124456252e-02; rF1_9_r[13]=3.81733107947851381e-03; rF1_9_i[13]=-1.01479680854657511e-02; rF1_10_r[13]=-4.18801227301539378e-03; rF1_10_i[13]=2.14159037960690822e-02; rF1_11_r[13]=1.02519490237104626e-03; rF1_11_i[13]=-5.72461386401771320e-03; rF2_6_r[13]=2.77920655372687359e-03; rF2_6_i[13]=1.63388170333090069e-03; rF2_7_r[13]=-8.01541671887624905e-06; rF2_7_i[13]=1.30250382150202751e-02; rF2_9_r[13]=-1.25861351626865240e-03; rF2_9_i[13]=1.84692885249076628e-02; rF2_10_r[13]=3.53642913373027360e-03; rF2_10_i[13]=-1.06785061205417267e-02; rF2_11_r[13]=-1.85579210375840160e-03; rF2_11_i[13]=1.61780157227890305e-02; rF3_6_r[13]=-7.93734734608773159e-04; rF3_6_i[13]=1.75439433680167553e-02; rF3_7_r[13]=3.45208015945614377e-03; rF3_7_i[13]=-1.13495315651337848e-02; rF3_8_r[13]=-1.49836180469986396e-03; rF3_8_i[13]=1.86241801622238808e-02; rF3_10_r[13]=-2.79168066356259349e-04; rF3_10_i[13]=1.26359139108029959e-02; rF3_11_r[13]=3.61997477750247883e-03; rF3_11_i[13]=2.72583914455693877e-03; rF4_6_r[13]=9.51345324561782323e-04; rF4_6_i[13]=-6.25244539353030527e-03; rF4_7_r[13]=-4.25199683650274649e-03; rF4_7_i[13]=2.15856518053998067e-02; rF4_8_r[13]=3.91466101463710213e-03; rF4_8_i[13]=-1.01143278924596871e-02; rF4_9_r[13]=1.87871757120934894e-04; rF4_9_i[13]=1.36509878636503889e-02; rF4_11_r[13]=1.00946606671454024e-03; rF4_11_i[13]=-3.46556445649489524e-03; rF5_6_r[13]=-2.30781654857903839e-03; rF5_6_i[13]=3.33474833077087142e-03; rF5_7_r[13]=5.58885932266135559e-04; rF5_7_i[13]=-7.52240910193187513e-03; rF5_8_r[13]=-2.02856090388208203e-03; rF5_8_i[13]=1.66362295351298387e-02; rF5_9_r[13]=2.01031345568120643e-03; rF5_9_i[13]=9.40647276046561011e-04; rF5_10_r[13]=8.18099026744856196e-04; rF5_10_i[13]=-3.53640804215337888e-03;
    qF_r[14]=7.87611010123880462e-01; qF_i[14]=5.31858915719535030e-01; rF0_7_r[14]=2.25968483507934170e-03; rF0_7_i[14]=-7.77720428567247463e-03; rF0_8_r[14]=1.88820820831131289e-02; rF0_8_i[14]=8.56069960574218358e-04; rF0_9_r[14]=1.07518099951674998e-02; rF0_9_i[14]=7.97198494238414088e-03; rF0_10_r[14]=-5.59073177775055909e-03; rF0_10_i[14]=-1.29267851784152380e-03; rF0_11_r[14]=1.32894734666421394e-02; rF0_11_i[14]=-4.79631206346446595e-03; rF1_6_r[14]=2.92175461659318660e-03; rF1_6_i[14]=-7.56963748127136970e-03; rF1_8_r[14]=6.62632035345939088e-03; rF1_8_i[14]=2.82550247273070411e-04; rF1_9_r[14]=1.09954218153114503e-02; rF1_9_i[14]=-1.74772768397703617e-03; rF1_10_r[14]=2.68461832351381199e-02; rF1_10_i[14]=2.61858618444587047e-03; rF1_11_r[14]=-4.80733337812404900e-03; rF1_11_i[14]=-1.20198523702273003e-03; rF2_6_r[14]=1.96025487173050149e-02; rF2_6_i[14]=7.73238471855861335e-04; rF2_7_r[14]=6.25912340075874055e-03; rF2_7_i[14]=-2.40440530162129524e-04; rF2_9_r[14]=2.35821445007973404e-02; rF2_9_i[14]=-4.31545132767139836e-03; rF2_10_r[14]=1.04262442236145048e-02; rF2_10_i[14]=-1.76893066686285871e-03; rF2_11_r[14]=1.10737927019658039e-02; rF2_11_i[14]=7.52132298952333175e-03; rF3_6_r[14]=1.25190701159845329e-02; rF3_6_i[14]=7.42090574773734187e-03; rF3_7_r[14]=9.95819017025577694e-03; rF3_7_i[14]=-2.09693105426293899e-03; rF3_8_r[14]=2.35481099412282874e-02; rF3_8_i[14]=-4.02970955312883811e-03; rF3_10_r[14]=5.88136654614837117e-03; rF3_10_i[14]=-2.56124629599001612e-04; rF3_11_r[14]=2.07018416060461910e-02; rF3_11_i[14]=7.25380462344484499e-04; rF4_6_r[14]=-5.25181351563261054e-03; rF4_6_i[14]=-1.42850094643636144e-03; rF4_7_r[14]=2.69163083538531932e-02; rF4_7_i[14]=2.74752999287043590e-03; rF4_8_r[14]=1.10519744331899535e-02; rF4_8_i[14]=-1.78556374412053211e-03; rF4_9_r[14]=6.75268750310892632e-03; rF4_9_i[14]=-6.20788100185155846e-05; rF4_11_r[14]=1.97684014411642246e-03; rF4_11_i[14]=-7.22232355351157783e-03; rF5_6_r[14]=1.35600563816262350e-02; rF5_6_i[14]=-5.08178302985828716e-03; rF5_7_r[14]=-6.32489483339601904e-03; rF5_7_i[14]=-1.79926739220660401e-03; rF5_8_r[14]=1.13382689090472978e-02; rF5_8_i[14]=7.91300678157675838e-03; rF5_9_r[14]=1.87777865877325097e-02; rF5_9_i[14]=1.01551117145801508e-03; rF5_10_r[14]=1.87888404388825711e-03; rF5_10_i[14]=-7.09041194460645514e-03;
    qF_r[15]=7.61709845882255210e-01; qF_i[15]=5.71318661416540863e-01; rF0_7_r[15]=-3.48184603954800271e-03; rF0_7_i[15]=-2.70867635914128673e-03; rF0_8_r[15]=1.01121923504456212e-02; rF0_8_i[15]=-3.30043124710825957e-03; rF0_9_r[15]=9.28142035011882659e-03; rF0_9_i[15]=5.92668534357291329e-03; rF0_10_r[15]=9.69043429021833520e-04; rF0_10_i[15]=-3.74232999462426139e-03; rF0_11_r[15]=3.53594773934822609e-03; rF0_11_i[15]=3.11258753338491175e-03; rF1_6_r[15]=-2.60556080043932619e-03; rF1_6_i[15]=-2.93389058110891813e-03; rF1_8_r[15]=3.06698909133576881e-03; rF1_8_i[15]=2.90085196179363895e-03; rF1_9_r[15]=9.71838793496840846e-03; rF1_9_i[15]=-9.39303048798519752e-03; rF1_10_r[15]=1.21494685100277458e-02; rF1_10_i[15]=9.73851248179760133e-03; rF1_11_r[15]=1.92126310914010417e-03; rF1_11_i[15]=-4.23604081172934948e-03; rF2_6_r[15]=1.08275549389734004e-02; rF2_6_i[15]=-3.99385157024799691e-03; rF2_7_r[15]=2.27597774670016415e-03; rF2_7_i[15]=2.47580659879464548e-03; rF2_9_r[15]=5.06834065406352487e-03; rF2_9_i[15]=5.50199501257300338e-03; rF2_10_r[15]=8.99130964165173983e-03; rF2_10_i[15]=-8.85026587467131233e-03; rF2_11_r[15]=9.19840021612850119e-03; rF2_11_i[15]=5.16242309065885387e-03; rF3_6_r[15]=1.07259934010911998e-02; rF3_6_i[15]=3.88558523517832819e-03; rF3_7_r[15]=8.21937102558969145e-03; rF3_7_i[15]=-8.99927754968485490e-03; rF3_8_r[15]=5.24713578734842950e-03; rF3_8_i[15]=5.89838075859085934e-03; rF3_10_r[15]=1.81060163077810424e-03; rF3_10_i[15]=2.69392326465868817e-03; rF3_11_r[15]=1.19723607481207212e-02; rF3_11_i[15]=-4.82601942845925589e-03; rF4_6_r[15]=1.16490197601210781e-03; rF4_6_i[15]=-4.13725059238982847e-03; rF4_7_r[15]=1.23337136277440560e-02; rF4_7_i[15]=9.82997338441347207e-03; rF4_8_r[15]=9.74003428341979616e-03; rF4_8_i[15]=-9.43644151805531940e-03; rF4_9_r[15]=2.93859205897790965e-03; rF4_9_i[15]=2.33797845894449232e-03; rF4_11_r[15]=-3.28157834401121649e-03; rF4_11_i[15]=-1.79835179474055668e-03; rF5_6_r[15]=3.49797111673375537e-03; rF5_6_i[15]=2.57546598049413974e-03; rF5_7_r[15]=-3.65532657413621543e-04; rF5_7_i[15]=-3.75874900075122637e-03; rF5_8_r[15]=9.86821227412017395e-03; rF5_8_i[15]=5.41660052384891188e-03; rF5_9_r[15]=1.01583127273759122e-02; rF5_9_i[15]=-3.06389450001332084e-03; rF5_10_r[15]=-3.22468150592190731e-03; rF5_10_i[15]=-1.58338179890747492e-03;
    qF_r[16]=7.40071880162927687e-01; qF_i[16]=5.92193848685822699e-01; rF0_7_r[16]=6.67310284276899108e-03; rF0_7_i[16]=-1.55836361525101032e-02; rF0_8_r[16]=2.02431173874189976e-02; rF0_8_i[16]=1.19841908997181251e-02; rF0_9_r[16]=1.07165777469169846e-02; rF0_9_i[16]=8.98288692520756923e-03; rF0_10_r[16]=-5.17096574820977671e-03; rF0_10_i[16]=-1.04768612847536118e-02; rF0_11_r[16]=1.39880155136103187e-02; rF0_11_i[16]=2.60195120613546061e-03; rF1_6_r[16]=7.59067358360118131e-03; rF1_6_i[16]=-1.48920257985351804e-02; rF1_8_r[16]=1.20346695906837307e-02; rF1_8_i[16]=-1.07179363013701675e-02; rF1_9_r[16]=1.43420819949219621e-02; rF1_9_i[16]=1.78935079020377859e-03; rF1_10_r[16]=2.80377112998478548e-02; rF1_10_i[16]=1.52269134361866110e-02; rF1_11_r[16]=-3.86117749229185955e-03; rF1_11_i[16]=-9.90869056117618663e-03; rF2_6_r[16]=2.15921167278373405e-02; rF2_6_i[16]=1.20776286182880596e-02; rF2_7_r[16]=1.18879000838921500e-02; rF2_7_i[16]=-1.18955181445859291e-02; rF2_9_r[16]=3.08511851555036201e-02; rF2_9_i[16]=-4.69323895785449859e-03; rF2_10_r[16]=1.30189494341471767e-02; rF2_10_i[16]=1.48383756316800030e-03; rF2_11_r[16]=1.13860405077579711e-02; rF2_11_i[16]=8.14663529034084094e-03; rF3_6_r[16]=1.40334293114519094e-02; rF3_6_i[16]=8.60939640660296664e-03; rF3_7_r[16]=1.26379805372778611e-02; rF3_7_i[16]=5.32972132162210042e-04; rF3_8_r[16]=3.06061124336745594e-02; rF3_8_i[16]=-4.15731825903994500e-03; rF3_10_r[16]=1.13487871637284726e-02; rF3_10_i[16]=-1.22556578567099908e-02; rF3_11_r[16]=2.33040001962649540e-02; rF3_11_i[16]=1.25437220922052870e-02; rF4_6_r[16]=-4.65660644287442960e-03; rF4_6_i[16]=-1.06703071684275241e-02; rF4_7_r[16]=2.80749803825174268e-02; rF4_7_i[16]=1.55105282964359929e-02; rF4_8_r[16]=1.43647073287395226e-02; rF4_8_i[16]=1.77687122672810847e-03; rF4_9_r[16]=1.25450482559133145e-02; rF4_9_i[16]=-1.13423757114878444e-02; rF4_11_r[16]=5.89648224719075374e-03; rF4_11_i[16]=-1.45085998861988700e-02; rF5_6_r[16]=1.44533022376085920e-02; rF5_6_i[16]=1.99203627825399578e-03; rF5_7_r[16]=-6.33556143600616690e-03; rF5_7_i[16]=-1.19423430071837963e-02; rF5_8_r[16]=1.17285301591753856e-02; rF5_8_i[16]=9.13540744257230163e-03; rF5_9_r[16]=2.00923175787991390e-02; rF5_9_i[16]=1.22847311407979030e-02; rF5_10_r[16]=5.77821624043212221e-03; rF5_10_i[16]=-1.42021243796244413e-02;
    qF_r[17]=7.10935941561308460e-01; qF_i[17]=6.47789002810260195e-01; rF0_7_r[17]=1.85835102778217809e-03; rF0_7_i[17]=3.04761724463946154e-04; rF0_8_r[17]=7.33016985741750254e-03; rF0_8_i[17]=-6.96964230110625870e-03; rF0_9_r[17]=2.62184755347808635e-03; rF0_9_i[17]=-8.06740942940913433e-03; rF0_10_r[17]=3.19675818188637712e-03; rF0_10_i[17]=-1.85662320609073688e-03; rF0_11_r[17]=1.93356134107795633e-03; rF0_11_i[17]=-2.93684860466305849e-03; rF1_6_r[17]=2.10223263667031705e-03; rF1_6_i[17]=-7.41916911357131488e-05; rF1_8_r[17]=1.31062395540915036e-03; rF1_8_i[17]=-5.18289721478440175e-03; rF1_9_r[17]=1.04451198170636122e-02; rF1_9_i[17]=-6.45354177643248615e-03; rF1_10_r[17]=3.93458771974334199e-03; rF1_10_i[17]=-1.01326882657428070e-02; rF1_11_r[17]=3.31275070093562740e-03; rF1_11_i[17]=-2.47154257689179407e-03; rF2_6_r[17]=7.12601050997748332e-03; rF2_6_i[17]=-7.56369151216144432e-03; rF2_7_r[17]=7.63769415148863500e-04; rF2_7_i[17]=-5.07713765409416751e-03; rF2_9_r[17]=1.36613355473845402e-03; rF2_9_i[17]=-6.74410428651877215e-03; rF2_10_r[17]=1.05433703329430601e-02; rF2_10_i[17]=-5.75493044376766422e-03; rF2_11_r[17]=2.15638279325246554e-03; rF2_11_i[17]=-8.13166916129320037e-03; rF3_6_r[17]=2.00640004383580367e-03; rF3_6_i[17]=-9.28562293973003369e-03; rF3_7_r[17]=1.01114025889581013e-02; rF3_7_i[17]=-5.53973010563364992e-03; rF3_8_r[17]=1.61785050023749606e-03; rF3_8_i[17]=-6.78412372356314991e-03; rF3_10_r[17]=5.68378980559621915e-04; rF3_10_i[17]=-4.87367547768031897e-03; rF3_11_r[17]=7.21021385224552506e-03; rF3_11_i[17]=-8.16027050866516800e-03; rF4_6_r[17]=3.06992034431574461e-03; rF4_6_i[17]=-1.95721758748152591e-03; rF4_7_r[17]=4.04702038686540876e-03; rF4_7_i[17]=-1.01389425956914421e-02; rF4_8_r[17]=1.04723559018786629e-02; rF4_8_i[17]=-6.43497247665406925e-03; rF4_9_r[17]=9.29562969357140118e-04; rF4_9_i[17]=-5.34567943998561033e-03; rF4_11_r[17]=2.51105529999137928e-03; rF4_11_i[17]=4.22131860469439802e-04; rF5_6_r[17]=1.58017302432222678e-03; rF5_6_i[17]=-2.87197456296449556e-03; rF5_7_r[17]=2.75938328105659013e-03; rF5_7_i[17]=-1.08170123636590451e-03; rF5_8_r[17]=2.61047021314655004e-03; rF5_8_i[17]=-8.43997632139866470e-03; rF5_9_r[17]=7.50912637010988683e-03; rF5_9_i[17]=-7.05154595378008290e-03; rF5_10_r[17]=2.68965015058889555e-03; rF5_10_i[17]=3.47292774926730012e-04;
    qF_r[18]=5.73770670199082566e-01; qF_i[18]=5.38513143009739847e-01; rF0_7_r[18]=4.47489042098043133e-01; rF0_7_i[18]=-3.94261682252004364e-01; rF0_8_r[18]=-3.07908076880171466e-01; rF0_8_i[18]=-3.17285207064617047e-01; rF0_9_r[18]=-5.49110317331872322e-01; rF0_9_i[18]=2.38401850072003763e-01; rF0_10_r[18]=6.20000281459039057e-02; rF0_10_i[18]=2.58857201681514326e-01; rF0_11_r[18]=-9.13037052367932367e-02; rF0_11_i[18]=2.67830145552839849e-01; rF1_6_r[18]=4.41521085333915597e-01; rF1_6_i[18]=-3.63626386094823395e-01; rF1_8_r[18]=4.68820045891681428e-02; rF1_8_i[18]=1.06289207525114712e-01; rF1_9_r[18]=-1.41289892050493054e-01; rF1_9_i[18]=-8.28979644442523617e-02; rF1_10_r[18]=-5.93416258920668516e-01; rF1_10_i[18]=3.55323850089034055e-01; rF1_11_r[18]=5.53472555454732687e-02; rF1_11_i[18]=2.89857602162588712e-01; rF2_6_r[18]=-3.10317563415945463e-01; rF2_6_i[18]=-2.78426471143003507e-01; rF2_7_r[18]=6.45983377617276172e-02; rF2_7_i[18]=1.03925313027497551e-01; rF2_9_r[18]=3.54542269898206683e-02; rF2_9_i[18]=2.84058362423471489e-01; rF2_10_r[18]=-1.13365147973839203e-01; rF2_10_i[18]=-1.19327819884584366e-01; rF2_11_r[18]=-5.15274554659089001e-01; rF2_11_i[18]=2.69421344270292629e-01; rF3_6_r[18]=-5.22239562345487185e-01; rF3_6_i[18]=3.40013563025128862e-01; rF3_7_r[18]=-1.08229690280614729e-01; rF3_7_i[18]=-1.18913850241573013e-01; rF3_8_r[18]=2.23692854614035812e-02; rF3_8_i[18]=2.63043478989393120e-01; rF3_10_r[18]=5.80338150330063501e-02; rF3_10_i[18]=9.80443895318021674e-02; rF3_11_r[18]=-2.96130764069858055e-01; rF3_11_i[18]=-2.30750909149683464e-01; rF4_6_r[18]=8.23751818430084326e-02; rF4_6_i[18]=2.79885629153040105e-01; rF4_7_r[18]=-5.99383924745982455e-01; rF4_7_i[18]=3.56938739372504754e-01; rF4_8_r[18]=-1.33003178976350306e-01; rF4_8_i[18]=-8.48664190317237055e-02; rF4_9_r[18]=5.94480318749923686e-02; rF4_9_i[18]=1.21914899146010877e-01; rF4_11_r[18]=4.16885512373533940e-01; rF4_11_i[18]=-4.24806597042519496e-01; rF5_6_r[18]=-6.54702817583514285e-02; rF5_6_i[18]=2.99309556166094393e-01; rF5_7_r[18]=1.13367447752819331e-01; rF5_7_i[18]=2.41768505118430593e-01; rF5_8_r[18]=-5.45957891829436104e-01; rF5_8_i[18]=2.69055459813632325e-01; rF5_9_r[18]=-3.20405562687043677e-01; rF5_9_i[18]=-3.30086518231282711e-01; rF5_10_r[18]=3.99615821157850992e-01; rF5_10_i[18]=-4.37174708541101020e-01;
    qF_r[19]=6.92024661722968504e-01; qF_i[19]=6.59810067951668633e-01; rF0_7_r[19]=-7.21576549361924039e-04; rF0_7_i[19]=-2.56563794680935656e-03; rF0_8_r[19]=1.36320454301112250e-02; rF0_8_i[19]=1.00563662126322163e-02; rF0_9_r[19]=1.41475725720062451e-02; rF0_9_i[19]=3.61572511124786961e-03; rF0_10_r[19]=-5.48502254788884366e-03; rF0_10_i[19]=-5.69394407408860704e-03; rF0_11_r[19]=8.01293368277569522e-03; rF0_11_i[19]=3.98769602638250793e-03; rF1_6_r[19]=-1.99020821029501169e-04; rF1_6_i[19]=-2.25046934186855880e-03; rF1_8_r[19]=8.20425836789840865e-03; rF1_8_i[19]=-3.72485825120641174e-03; rF1_9_r[19]=5.31612177250019493e-03; rF1_9_i[19]=4.08917243425726412e-03; rF1_10_r[19]=2.46747990864338122e-02; rF1_10_i[19]=1.11131654438020606e-02; rF1_11_r[19]=-4.50753606958731196e-03; rF1_11_i[19]=-5.62633698004171966e-03; rF2_6_r[19]=1.45627464870836561e-02; rF2_6_i[19]=9.56302578802671784e-03; rF2_7_r[19]=7.98709085683138413e-03; rF2_7_i[19]=-4.54662351246192063e-03; rF2_9_r[19]=1.85341685225230250e-02; rF2_9_i[19]=2.02542197066707267e-03; rF2_10_r[19]=4.15198839375130555e-03; rF2_10_i[19]=4.44985595988593718e-03; rF2_11_r[19]=1.40397546707048196e-02; rF2_11_i[19]=2.81294023133791529e-03; rF3_6_r[19]=1.58088483452256019e-02; rF3_6_i[19]=2.27498498137052117e-03; rF3_7_r[19]=3.74626384426369986e-03; rF3_7_i[19]=3.76753727570379058e-03; rF3_8_r[19]=1.87878211447948043e-02; rF3_8_i[19]=2.42425604969598307e-03; rF3_10_r[19]=7.70250830223285273e-03; rF3_10_i[19]=-4.85154184054265025e-03; rF3_11_r[19]=1.53451824172162795e-02; rF3_11_i[19]=9.54578127680572909e-03; rF4_6_r[19]=-5.43903367944195606e-03; rF4_6_i[19]=-5.91437531261442863e-03; rF4_7_r[19]=2.46907089955763631e-02; rF4_7_i[19]=1.12523659408288821e-02; rF4_8_r[19]=5.27399115034391137e-03; rF4_8_i[19]=4.15681904837099121e-03; rF4_9_r[19]=8.40459608929160218e-03; rF4_9_i[19]=-4.38228617862128789e-03; rF4_11_r[19]=-7.43277005149085021e-04; rF4_11_i[19]=-1.39170474913438247e-03; rF5_6_r[19]=7.66315486899454400e-03; rF5_6_i[19]=3.32192469364598741e-03; rF5_7_r[19]=-6.93829355628726874e-03; rF5_7_i[19]=-6.18242088743716466e-03; rF5_8_r[19]=1.46254181620746708e-02; rF5_8_i[19]=3.48955221883966724e-03; rF5_9_r[19]=1.38733451670077675e-02; rF5_9_i[19]=1.04064482902546870e-02; rF5_10_r[19]=-5.39238548710961585e-04; rF5_10_i[19]=-1.08642605343649582e-03;
    qF_r[20]=4.81637657148428988e-01; qF_i[20]=6.98155749306364481e-01; rF0_7_r[20]=-8.84655276693789572e-03; rF0_7_i[20]=1.18393297443922060e-01; rF0_8_r[20]=5.22774778404484358e-02; rF0_8_i[20]=5.03128011884835316e-02; rF0_9_r[20]=6.82031282820810547e-02; rF0_9_i[20]=-1.12468185978580101e-02; rF0_10_r[20]=2.06134119624176750e-02; rF0_10_i[20]=-3.37798105118993011e-02; rF0_11_r[20]=-3.31553615328555526e-02; rF0_11_i[20]=-1.90974305005613160e-01; rF1_6_r[20]=-2.21405660806742698e-02; rF1_6_i[20]=1.18761837416945362e-01; rF1_8_r[20]=-3.60121025266648895e-02; rF1_8_i[20]=9.44974532650657978e-02; rF1_9_r[20]=3.04509239448493285e-02; rF1_9_i[20]=-2.96704402297477236e-02; rF1_10_r[20]=7.60736421356032477e-02; rF1_10_i[20]=-1.47974983694295598e-01; rF1_11_r[20]=1.63187969532933436e-02; rF1_11_i[20]=-3.73034823861832579e-02; rF2_6_r[20]=4.28145658457798478e-02; rF2_6_i[20]=4.41469143242161563e-02; rF2_7_r[20]=-3.82403816490581860e-02; rF2_7_i[20]=9.61027547655654846e-02; rF2_9_r[20]=-6.16795155151784388e-02; rF2_9_i[20]=-4.19402296054465912e-02; rF2_10_r[20]=4.29829150833752685e-02; rF2_10_i[20]=-1.14155446697370138e-02; rF2_11_r[20]=5.22585561176883012e-02; rF2_11_i[20]=-3.03844109138887130e-05; rF3_6_r[20]=3.53580164179659387e-02; rF3_6_i[20]=-1.05974438808574198e-02; rF3_7_r[20]=3.23256588569598088e-02; rF3_7_i[20]=-1.40935141620679872e-02; rF3_8_r[20]=-4.18195561526765874e-02; rF3_8_i[20]=-4.55691377763799491e-02; rF3_10_r[20]=-4.28169338330699409e-02; rF3_10_i[20]=9.11035150766863894e-02; rF3_11_r[20]=2.99365720650474308e-02; rF3_11_i[20]=5.04955850944170739e-02; rF4_6_r[20]=1.12912481137544003e-02; rF4_6_i[20]=-2.34220902981841540e-02; rF4_7_r[20]=7.59224507287980382e-02; rF4_7_i[20]=-1.50251514551648396e-01; rF4_8_r[20]=3.31490901407271513e-02; rF4_8_i[20]=-2.43932222337695723e-02; rF4_9_r[20]=-4.12095885305408735e-02; rF4_9_i[20]=9.45538525762024268e-02; rF4_11_r[20]=2.85829772756805234e-03; rF4_11_i[20]=1.14444803281069110e-01; rF5_6_r[20]=-5.30444344353949854e-02; rF5_6_i[20]=-1.84116586153282830e-01; rF5_7_r[20]=1.42656206095527378e-02; rF5_7_i[20]=-8.41576295131228093e-03; rF5_8_r[20]=5.71025186929482315e-02; rF5_8_i[20]=-1.19353329896796680e-02; rF5_9_r[20]=6.09994525330769949e-02; rF5_9_i[20]=4.72718208238638929e-02; rF5_10_r[20]=1.07967894765944664e-02; rF5_10_i[20]=1.06190063345757618e-01;
  endfunction

endmodule

// NOTES
//
// NOTE 1. Norton relaxation coupling step (TSTEP = 5 ps). TSTEP is retained
//         strictly as a multi-port coupling choice -- alternating drive and
//         read on TSTEP/2 = 2.5 ps half-steps so reflections off arbitrary
//         external terminations resolve without algebraic loops -- not as a
//         pole-integration step. Coupling-step error bound (computed at
//         generation time): <= 0.084% of swing PWL chord deviation on a 30 ps
//         Gaussian edge, <= 3.2% chord deviation on a 16.1 GHz sinusoid, and
//         <= 2.5 ps off-grid coupling latency; pole-residue integration error
//         within each step is 0% for piecewise-linear port waves.
//
// NOTE 2. Exact piecewise-linear recursive convolution. Each pole p over step
//         h = TSTEP advances by the exact exponential recurrence w[n+1] =
//         exp(p*h)*w[n] + a[n] with exact PWL weights mu = h*phi2(p*h) and
//         lam = h*(phi1(p*h) - phi2(p*h)), folded into D_inst and residue rho
//         so each step is exact to machine precision for piecewise-linear
//         port waves.
//
// NOTE 3. Sleep-when-quiet. Once port waves and all pole states settle within
//         1e-11 for N_max + 2 steps, the half-step timer halts until any
//         connected port net changes, then resumes aligned to TSTEP/2.
//
// NOTE 4. Coefficient table. Pole-residue coefficients are loaded once at t=0
//         by load_coeffs() to 17 significant digits so the SystemVerilog
//         reproduces the fitted model to < 1e-12 V.
