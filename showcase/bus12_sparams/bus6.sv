`timescale 1ps/1fs
// bus6: 12-port S-parameter model (exact PWL recursive convolution on pole-residue form (see NOTE 2); nets s2r_nets_pkg::s2r_ee).
// Time: Norton relaxation coupling step TSTEP = 5 ps (coupling choice) (see NOTE 1).
// source: bus6.s12p (sha256 a1db8fd81003d7cf5c46707ffb0899f9b96fd9e1fe26cba2e66ba0c2a0e1f2e0)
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
  localparam real dR0_0 = -8.19864119852258683e-02;
  real rR1_1_r[0:20], rR1_1_i[0:20];
  localparam real dR1_1 = -9.36543265744928105e-02;
  real rR2_2_r[0:20], rR2_2_i[0:20];
  localparam real dR2_2 = -8.80849748155308337e-02;
  real rR3_3_r[0:20], rR3_3_i[0:20];
  localparam real dR3_3 = -8.68048446048361871e-02;
  real rR4_4_r[0:20], rR4_4_i[0:20];
  localparam real dR4_4 = -9.41351754574077243e-02;
  real rR5_5_r[0:20], rR5_5_i[0:20];
  localparam real dR5_5 = -8.26063317962423271e-02;
  real rR6_6_r[0:20], rR6_6_i[0:20];
  localparam real dR6_6 = -8.20461835930219180e-02;
  real rR7_7_r[0:20], rR7_7_i[0:20];
  localparam real dR7_7 = -9.45642460383678829e-02;
  real rR8_8_r[0:20], rR8_8_i[0:20];
  localparam real dR8_8 = -8.77643022166634812e-02;
  real rR9_9_r[0:20], rR9_9_i[0:20];
  localparam real dR9_9 = -8.67176486692429055e-02;
  real rR10_10_r[0:20], rR10_10_i[0:20];
  localparam real dR10_10 = -9.39343386262568164e-02;
  real rR11_11_r[0:20], rR11_11_i[0:20];
  localparam real dR11_11 = -8.26501373688012936e-02;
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
  localparam real dX0_1 = 3.42461696821682815e-01;
  real b0_1[0:4095], b1_0[0:4095];
  real s0_1, s1_0;
  real rX0_2_r[0:28], rX0_2_i[0:28];
  localparam real dX0_2 = 6.38203135213490230e-02;
  real b0_2[0:4095], b2_0[0:4095];
  real s0_2, s2_0;
  real rX0_3_r[0:28], rX0_3_i[0:28];
  localparam real dX0_3 = -2.18193827361236291e-02;
  real b0_3[0:4095], b3_0[0:4095];
  real s0_3, s3_0;
  real rX0_4_r[0:28], rX0_4_i[0:28];
  localparam real dX0_4 = -5.85243643440346972e-03;
  real b0_4[0:4095], b4_0[0:4095];
  real s0_4, s4_0;
  real rX0_5_r[0:28], rX0_5_i[0:28];
  localparam real dX0_5 = 1.09662579521606976e-02;
  real b0_5[0:4095], b5_0[0:4095];
  real s0_5, s5_0;
  real rX1_2_r[0:28], rX1_2_i[0:28];
  localparam real dX1_2 = 3.04431826673225492e-01;
  real b1_2[0:4095], b2_1[0:4095];
  real s1_2, s2_1;
  real rX1_3_r[0:28], rX1_3_i[0:28];
  localparam real dX1_3 = 4.63308981707371212e-02;
  real b1_3[0:4095], b3_1[0:4095];
  real s1_3, s3_1;
  real rX1_4_r[0:28], rX1_4_i[0:28];
  localparam real dX1_4 = -9.22832825996300517e-03;
  real b1_4[0:4095], b4_1[0:4095];
  real s1_4, s4_1;
  real rX1_5_r[0:28], rX1_5_i[0:28];
  localparam real dX1_5 = -6.58249837462325689e-03;
  real b1_5[0:4095], b5_1[0:4095];
  real s1_5, s5_1;
  real rX2_3_r[0:28], rX2_3_i[0:28];
  localparam real dX2_3 = 3.23344721837405036e-01;
  real b2_3[0:4095], b3_2[0:4095];
  real s2_3, s3_2;
  real rX2_4_r[0:28], rX2_4_i[0:28];
  localparam real dX2_4 = 4.55371141414661548e-02;
  real b2_4[0:4095], b4_2[0:4095];
  real s2_4, s4_2;
  real rX2_5_r[0:28], rX2_5_i[0:28];
  localparam real dX2_5 = -2.08124726450755922e-02;
  real b2_5[0:4095], b5_2[0:4095];
  real s2_5, s5_2;
  real rX3_4_r[0:28], rX3_4_i[0:28];
  localparam real dX3_4 = 3.03196354621476816e-01;
  real b3_4[0:4095], b4_3[0:4095];
  real s3_4, s4_3;
  real rX3_5_r[0:28], rX3_5_i[0:28];
  localparam real dX3_5 = 6.37049993377688945e-02;
  real b3_5[0:4095], b5_3[0:4095];
  real s3_5, s5_3;
  real rX4_5_r[0:28], rX4_5_i[0:28];
  localparam real dX4_5 = 3.41408997531169323e-01;
  real b4_5[0:4095], b5_4[0:4095];
  real s4_5, s5_4;
  real rX6_7_r[0:28], rX6_7_i[0:28];
  localparam real dX6_7 = 3.45484055562254921e-01;
  real b6_7[0:4095], b7_6[0:4095];
  real s6_7, s7_6;
  real rX6_8_r[0:28], rX6_8_i[0:28];
  localparam real dX6_8 = 6.40881209690637027e-02;
  real b6_8[0:4095], b8_6[0:4095];
  real s6_8, s8_6;
  real rX6_9_r[0:28], rX6_9_i[0:28];
  localparam real dX6_9 = -2.02651645318380307e-02;
  real b6_9[0:4095], b9_6[0:4095];
  real s6_9, s9_6;
  real rX6_10_r[0:28], rX6_10_i[0:28];
  localparam real dX6_10 = -5.71283541234449653e-03;
  real b6_10[0:4095], b10_6[0:4095];
  real s6_10, s10_6;
  real rX6_11_r[0:28], rX6_11_i[0:28];
  localparam real dX6_11 = 8.64537647687258631e-03;
  real b6_11[0:4095], b11_6[0:4095];
  real s6_11, s11_6;
  real rX7_8_r[0:28], rX7_8_i[0:28];
  localparam real dX7_8 = 3.04162000631907126e-01;
  real b7_8[0:4095], b8_7[0:4095];
  real s7_8, s8_7;
  real rX7_9_r[0:28], rX7_9_i[0:28];
  localparam real dX7_9 = 4.40128012334663199e-02;
  real b7_9[0:4095], b9_7[0:4095];
  real s7_9, s9_7;
  real rX7_10_r[0:28], rX7_10_i[0:28];
  localparam real dX7_10 = -5.73919832497065980e-03;
  real b7_10[0:4095], b10_7[0:4095];
  real s7_10, s10_7;
  real rX7_11_r[0:28], rX7_11_i[0:28];
  localparam real dX7_11 = -6.11522600227553444e-03;
  real b7_11[0:4095], b11_7[0:4095];
  real s7_11, s11_7;
  real rX8_9_r[0:28], rX8_9_i[0:28];
  localparam real dX8_9 = 3.19449208917312599e-01;
  real b8_9[0:4095], b9_8[0:4095];
  real s8_9, s9_8;
  real rX8_10_r[0:28], rX8_10_i[0:28];
  localparam real dX8_10 = 4.55310979057561502e-02;
  real b8_10[0:4095], b10_8[0:4095];
  real s8_10, s10_8;
  real rX8_11_r[0:28], rX8_11_i[0:28];
  localparam real dX8_11 = -1.71688351668918895e-02;
  real b8_11[0:4095], b11_8[0:4095];
  real s8_11, s11_8;
  real rX9_10_r[0:28], rX9_10_i[0:28];
  localparam real dX9_10 = 3.03835543526271012e-01;
  real b9_10[0:4095], b10_9[0:4095];
  real s9_10, s10_9;
  real rX9_11_r[0:28], rX9_11_i[0:28];
  localparam real dX9_11 = 6.37907841636447537e-02;
  real b9_11[0:4095], b11_9[0:4095];
  real s9_11, s11_9;
  real rX10_11_r[0:28], rX10_11_i[0:28];
  localparam real dX10_11 = 3.43260582347859666e-01;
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
  localparam real dT0_6 = -7.77682419532334940e-03;
  real b0_6[0:4095], b6_0[0:4095];
  real s0_6, s6_0;
  real rT1_7_r[0:16], rT1_7_i[0:16];
  localparam real dT1_7 = -1.77646152754086517e-03;
  real b1_7[0:4095], b7_1[0:4095];
  real s1_7, s7_1;
  real rT2_8_r[0:16], rT2_8_i[0:16];
  localparam real dT2_8 = -3.17561008113768431e-02;
  real b2_8[0:4095], b8_2[0:4095];
  real s2_8, s8_2;
  real rT3_9_r[0:16], rT3_9_i[0:16];
  localparam real dT3_9 = -3.18864042768209413e-02;
  real b3_9[0:4095], b9_3[0:4095];
  real s3_9, s9_3;
  real rT4_10_r[0:16], rT4_10_i[0:16];
  localparam real dT4_10 = -1.18473219571563204e-03;
  real b4_10[0:4095], b10_4[0:4095];
  real s4_10, s10_4;
  real rT5_11_r[0:16], rT5_11_i[0:16];
  localparam real dT5_11 = -7.91800635082236248e-03;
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
  localparam real dF0_7 = 1.06750270002123164e-02;
  real b0_7[0:4095], b7_0[0:4095];
  real s0_7, s7_0;
  real rF0_8_r[0:20], rF0_8_i[0:20];
  localparam real dF0_8 = 1.51138866619874059e-02;
  real b0_8[0:4095], b8_0[0:4095];
  real s0_8, s8_0;
  real rF0_9_r[0:20], rF0_9_i[0:20];
  localparam real dF0_9 = 1.21396397828933116e-02;
  real b0_9[0:4095], b9_0[0:4095];
  real s0_9, s9_0;
  real rF0_10_r[0:20], rF0_10_i[0:20];
  localparam real dF0_10 = -2.34794788424398312e-02;
  real b0_10[0:4095], b10_0[0:4095];
  real s0_10, s10_0;
  real rF0_11_r[0:20], rF0_11_i[0:20];
  localparam real dF0_11 = 4.55420393208598451e-03;
  real b0_11[0:4095], b11_0[0:4095];
  real s0_11, s11_0;
  real rF1_6_r[0:20], rF1_6_i[0:20];
  localparam real dF1_6 = 1.27510467627910268e-02;
  real b1_6[0:4095], b6_1[0:4095];
  real s1_6, s6_1;
  real rF1_8_r[0:20], rF1_8_i[0:20];
  localparam real dF1_8 = 5.05686838654911385e-03;
  real b1_8[0:4095], b8_1[0:4095];
  real s1_8, s8_1;
  real rF1_9_r[0:20], rF1_9_i[0:20];
  localparam real dF1_9 = -2.27898680456769254e-02;
  real b1_9[0:4095], b9_1[0:4095];
  real s1_9, s9_1;
  real rF1_10_r[0:20], rF1_10_i[0:20];
  localparam real dF1_10 = 3.56671328341992833e-02;
  real b1_10[0:4095], b10_1[0:4095];
  real s1_10, s10_1;
  real rF1_11_r[0:20], rF1_11_i[0:20];
  localparam real dF1_11 = -2.19830421377499516e-02;
  real b1_11[0:4095], b11_1[0:4095];
  real s1_11, s11_1;
  real rF2_6_r[0:20], rF2_6_i[0:20];
  localparam real dF2_6 = 8.81197969215379191e-03;
  real b2_6[0:4095], b6_2[0:4095];
  real s2_6, s6_2;
  real rF2_7_r[0:20], rF2_7_i[0:20];
  localparam real dF2_7 = 2.26959525624904380e-03;
  real b2_7[0:4095], b7_2[0:4095];
  real s2_7, s7_2;
  real rF2_9_r[0:20], rF2_9_i[0:20];
  localparam real dF2_9 = 3.05026802276269909e-02;
  real b2_9[0:4095], b9_2[0:4095];
  real s2_9, s9_2;
  real rF2_10_r[0:20], rF2_10_i[0:20];
  localparam real dF2_10 = -2.28514841084477491e-02;
  real b2_10[0:4095], b10_2[0:4095];
  real s2_10, s10_2;
  real rF2_11_r[0:20], rF2_11_i[0:20];
  localparam real dF2_11 = 8.68755415184015688e-03;
  real b2_11[0:4095], b11_2[0:4095];
  real s2_11, s11_2;
  real rF3_6_r[0:20], rF3_6_i[0:20];
  localparam real dF3_6 = 1.09272383262298736e-02;
  real b3_6[0:4095], b6_3[0:4095];
  real s3_6, s6_3;
  real rF3_7_r[0:20], rF3_7_i[0:20];
  localparam real dF3_7 = -2.26262257191826681e-02;
  real b3_7[0:4095], b7_3[0:4095];
  real s3_7, s7_3;
  real rF3_8_r[0:20], rF3_8_i[0:20];
  localparam real dF3_8 = 2.68861874390514052e-02;
  real b3_8[0:4095], b8_3[0:4095];
  real s3_8, s8_3;
  real rF3_10_r[0:20], rF3_10_i[0:20];
  localparam real dF3_10 = 5.84127948969315192e-03;
  real b3_10[0:4095], b10_3[0:4095];
  real s3_10, s10_3;
  real rF3_11_r[0:20], rF3_11_i[0:20];
  localparam real dF3_11 = 1.14343511834075137e-02;
  real b3_11[0:4095], b11_3[0:4095];
  real s3_11, s11_3;
  real rF4_6_r[0:20], rF4_6_i[0:20];
  localparam real dF4_6 = -2.04251799343308851e-02;
  real b4_6[0:4095], b6_4[0:4095];
  real s4_6, s6_4;
  real rF4_7_r[0:20], rF4_7_i[0:20];
  localparam real dF4_7 = 3.57407366230032969e-02;
  real b4_7[0:4095], b7_4[0:4095];
  real s4_7, s7_4;
  real rF4_8_r[0:20], rF4_8_i[0:20];
  localparam real dF4_8 = -2.25462268656575066e-02;
  real b4_8[0:4095], b8_4[0:4095];
  real s4_8, s8_4;
  real rF4_9_r[0:20], rF4_9_i[0:20];
  localparam real dF4_9 = 5.89583603354217403e-03;
  real b4_9[0:4095], b9_4[0:4095];
  real s4_9, s9_4;
  real rF4_11_r[0:20], rF4_11_i[0:20];
  localparam real dF4_11 = 1.02309294508537638e-02;
  real b4_11[0:4095], b11_4[0:4095];
  real s4_11, s11_4;
  real rF5_6_r[0:20], rF5_6_i[0:20];
  localparam real dF5_6 = 7.14523240604923726e-03;
  real b5_6[0:4095], b6_5[0:4095];
  real s5_6, s6_5;
  real rF5_7_r[0:20], rF5_7_i[0:20];
  localparam real dF5_7 = -1.99982618868629544e-02;
  real b5_7[0:4095], b7_5[0:4095];
  real s5_7, s7_5;
  real rF5_8_r[0:20], rF5_8_i[0:20];
  localparam real dF5_8 = 1.04997234038695497e-02;
  real b5_8[0:4095], b8_5[0:4095];
  real s5_8, s8_5;
  real rF5_9_r[0:20], rF5_9_i[0:20];
  localparam real dF5_9 = 1.54853107434828191e-02;
  real b5_9[0:4095], b9_5[0:4095];
  real s5_9, s9_5;
  real rF5_10_r[0:20], rF5_10_i[0:20];
  localparam real dF5_10 = 1.04286225606400173e-02;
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
    qR_r[0]=7.34613389529121141e-01; qR_i[0]=0.00000000000000000e+00; rR0_0_r[0]=-1.60895488981522838e-01; rR0_0_i[0]=0.00000000000000000e+00; rR1_1_r[0]=3.65169242533058755e-02; rR1_1_i[0]=0.00000000000000000e+00; rR2_2_r[0]=-1.30458217884360461e-01; rR2_2_i[0]=0.00000000000000000e+00; rR3_3_r[0]=-1.42105161097418470e-01; rR3_3_i[0]=0.00000000000000000e+00; rR4_4_r[0]=3.83115554913885589e-02; rR4_4_i[0]=0.00000000000000000e+00; rR5_5_r[0]=-1.55052769041435806e-01; rR5_5_i[0]=0.00000000000000000e+00; rR6_6_r[0]=-1.61933615149852522e-01; rR6_6_i[0]=0.00000000000000000e+00; rR7_7_r[0]=4.37359860410579671e-02; rR7_7_i[0]=0.00000000000000000e+00; rR8_8_r[0]=-1.37339151092764816e-01; rR8_8_i[0]=0.00000000000000000e+00; rR9_9_r[0]=-1.49350957574636095e-01; rR9_9_i[0]=0.00000000000000000e+00; rR10_10_r[0]=3.52735905289146071e-02; rR10_10_i[0]=0.00000000000000000e+00; rR11_11_r[0]=-1.53834494769558128e-01; rR11_11_i[0]=0.00000000000000000e+00;
    qR_r[1]=9.99685890077495753e-01; qR_i[1]=0.00000000000000000e+00; rR0_0_r[1]=-7.09611538051165244e-08; rR0_0_i[1]=0.00000000000000000e+00; rR1_1_r[1]=-1.12005430205646511e-07; rR1_1_i[1]=0.00000000000000000e+00; rR2_2_r[1]=-1.01671305603931003e-07; rR2_2_i[1]=0.00000000000000000e+00; rR3_3_r[1]=-9.73477616385267603e-08; rR3_3_i[1]=0.00000000000000000e+00; rR4_4_r[1]=-1.06987648771777099e-07; rR4_4_i[1]=0.00000000000000000e+00; rR5_5_r[1]=-7.06953322319379882e-08; rR5_5_i[1]=0.00000000000000000e+00; rR6_6_r[1]=-6.84789431512794812e-08; rR6_6_i[1]=0.00000000000000000e+00; rR7_7_r[1]=-1.11712282443060599e-07; rR7_7_i[1]=0.00000000000000000e+00; rR8_8_r[1]=-9.49176650287756075e-08; rR8_8_i[1]=0.00000000000000000e+00; rR9_9_r[1]=-8.82841481685763176e-08; rR9_9_i[1]=0.00000000000000000e+00; rR10_10_r[1]=-1.05487234131725520e-07; rR10_10_i[1]=0.00000000000000000e+00; rR11_11_r[1]=-7.08620438599832472e-08; rR11_11_i[1]=0.00000000000000000e+00;
    qR_r[2]=9.54692240707910589e-01; qR_i[2]=8.07132689990239000e-04; rR0_0_r[2]=3.12207738304978062e-02; rR0_0_i[2]=1.72901826635128125e-01; rR1_1_r[2]=1.54783476847143685e-02; rR1_1_i[2]=-1.35679857994998650e-02; rR2_2_r[2]=2.43817599296486283e-02; rR2_2_i[2]=1.18005737853599441e-01; rR3_3_r[2]=2.47993385282176508e-02; rR3_3_i[2]=1.24547036922767251e-01; rR4_4_r[2]=1.54518638968895970e-02; rR4_4_i[2]=-1.39183837615148836e-02; rR5_5_r[2]=3.10212418699863310e-02; rR5_5_i[2]=1.69873178140262676e-01; rR6_6_r[2]=3.12584189327854770e-02; rR6_6_i[2]=1.73460290962469871e-01; rR7_7_r[2]=1.52240116853726258e-02; rR7_7_i[2]=-1.75398731502982227e-02; rR8_8_r[2]=2.46495368348898410e-02; rR8_8_i[2]=1.22137562700271485e-01; rR9_9_r[2]=2.51173305141352138e-02; rR9_9_i[2]=1.29478023387569696e-01; rR10_10_r[2]=1.55743767903958399e-02; rR10_10_i[2]=-1.20078623298052693e-02; rR11_11_r[2]=3.09581234194976733e-02; rR11_11_i[2]=1.68869383778607218e-01;
    qR_r[3]=9.49460858366487859e-01; qR_i[3]=8.21468703076568829e-02; rR0_0_r[3]=7.44171544820613953e-03; rR0_0_i[3]=2.32336756733638947e-03; rR1_1_r[3]=-2.54791507445452266e-02; rR1_1_i[3]=8.58520639630242464e-03; rR2_2_r[3]=-2.22436966320390082e-02; rR2_2_i[3]=-5.12736889817677621e-03; rR3_3_r[3]=-2.23745992861094922e-02; rR3_3_i[3]=-5.85246656938067170e-03; rR4_4_r[3]=-2.54385156761195545e-02; rR4_4_i[3]=8.62963468771643302e-03; rR5_5_r[3]=7.52145467327249451e-03; rR5_5_i[3]=2.68708499552903742e-03; rR6_6_r[3]=7.42494791629214664e-03; rR6_6_i[3]=2.25142774994277484e-03; rR7_7_r[3]=-2.53944781702796669e-02; rR7_7_i[3]=9.02772683787294444e-03; rR8_8_r[3]=-2.23237667224304888e-02; rR8_8_i[3]=-5.61447133803110159e-03; rR9_9_r[3]=-2.24443958783483270e-02; rR9_9_i[3]=-6.43942083780820775e-03; rR10_10_r[3]=-2.54706642805638192e-02; rR10_10_i[3]=8.40960808370959205e-03; rR11_11_r[3]=7.52772757005073460e-03; rR11_11_i[3]=2.80142519125574103e-03;
    qR_r[4]=9.47498294495270676e-01; qR_i[4]=9.86904977707121350e-02; rR0_0_r[4]=4.74551492589551718e-02; rR0_0_i[4]=6.46917418282436270e-03; rR1_1_r[4]=5.62709153889473720e-02; rR1_1_i[4]=1.54125529650724451e-02; rR2_2_r[4]=6.84569618306486022e-02; rR2_2_i[4]=1.93070336284132324e-02; rR3_3_r[4]=6.92197121827811401e-02; rR3_3_i[4]=1.93859415364495760e-02; rR4_4_r[4]=5.62122279571024216e-02; rR4_4_i[4]=1.54452213711340127e-02; rR5_5_r[4]=4.70664405672337749e-02; rR5_5_i[4]=6.44088378978855021e-03; rR6_6_r[4]=4.75328702711909495e-02; rR6_6_i[4]=6.47437752444076850e-03; rR7_7_r[4]=5.58034557171007972e-02; rR7_7_i[4]=1.53696110419300133e-02; rR8_8_r[4]=6.89682757746754166e-02; rR8_8_i[4]=1.93748512541418692e-02; rR9_9_r[4]=6.98262525825844999e-02; rR9_9_i[4]=1.95002828446757120e-02; rR10_10_r[4]=5.64416138705734760e-02; rR10_10_i[4]=1.54796679720909224e-02; rR11_11_r[4]=4.69509940772468229e-02; rR11_11_i[4]=6.41084028538716540e-03;
    qR_r[5]=9.35678038057815575e-01; qR_i[5]=1.72400767923890808e-01; rR0_0_r[5]=1.69606052459273307e-02; rR0_0_i[5]=3.68174118716237397e-02; rR1_1_r[5]=-1.95522913345709849e-02; rR1_1_i[5]=6.90648800219031828e-02; rR2_2_r[5]=-1.89345258783747139e-02; rR2_2_i[5]=6.41560141650688032e-02; rR3_3_r[5]=-1.94575389849648492e-02; rR3_3_i[5]=6.34860557339566728e-02; rR4_4_r[5]=-1.94555159791063373e-02; rR4_4_i[5]=6.90791308415952821e-02; rR5_5_r[5]=1.72309932603661037e-02; rR5_5_i[5]=3.71582467268759403e-02; rR6_6_r[5]=1.69066048698120058e-02; rR6_6_i[5]=3.67455355177767826e-02; rR7_7_r[5]=-1.92245172930693535e-02; rR7_7_i[5]=6.94719857628813969e-02; rR8_8_r[5]=-1.92491568525562720e-02; rR8_8_i[5]=6.36740073742463192e-02; rR9_9_r[5]=-1.97749098542991490e-02; rR9_9_i[5]=6.28793387968472617e-02; rR10_10_r[5]=-1.95934471012509798e-02; rR10_10_i[5]=6.88607607500471008e-02; rR11_11_r[5]=1.72809926953667176e-02; rR11_11_i[5]=3.72809586902860882e-02;
    qR_r[6]=9.43032529395164243e-01; qR_i[6]=1.92693750653115725e-01; rR0_0_r[6]=5.85846529654711345e-03; rR0_0_i[6]=5.36700801503877268e-03; rR1_1_r[6]=-2.87965298953343817e-03; rR1_1_i[6]=1.43988961249095111e-02; rR2_2_r[6]=-3.83608542728215447e-03; rR2_2_i[6]=8.07755847383972818e-03; rR3_3_r[6]=-3.58135121521000735e-03; rR3_3_i[6]=7.79585949967598335e-03; rR4_4_r[6]=-2.87564845377350983e-03; rR4_4_i[6]=1.44441686515406967e-02; rR5_5_r[6]=5.72837443670478133e-03; rR5_5_i[6]=5.51185611467957040e-03; rR6_6_r[6]=5.88671172340130954e-03; rR6_6_i[6]=5.33747889588356405e-03; rR7_7_r[6]=-3.03349107602555535e-03; rR7_7_i[6]=1.45745773036431506e-02; rR8_8_r[6]=-3.64386013053763589e-03; rR8_8_i[6]=7.90315521367002463e-03; rR9_9_r[6]=-3.33111104891909999e-03; rR9_9_i[6]=7.61309659128677277e-03; rR10_10_r[6]=-2.78844703309819074e-03; rR10_10_i[6]=1.43670215810041500e-02; rR11_11_r[6]=5.67633557997407508e-03; rR11_11_i[6]=5.54232958361347734e-03;
    qR_r[7]=9.14755375642223867e-01; qR_i[7]=2.30199290375080523e-01; rR0_0_r[7]=-5.55206214179105526e-02; rR0_0_i[7]=-2.10945164931896460e-02; rR1_1_r[7]=-8.41884370233645929e-02; rR1_1_i[7]=-5.85817412849873043e-02; rR2_2_r[7]=-9.70595628219472206e-02; rR2_2_i[7]=-7.61702010219719727e-02; rR3_3_r[7]=-9.70165672427548420e-02; rR3_3_i[7]=-7.73984966065658087e-02; rR4_4_r[7]=-8.40646993031994166e-02; rR4_4_i[7]=-5.84593144716814006e-02; rR5_5_r[7]=-5.55441005799497262e-02; rR5_5_i[7]=-2.04674186746745708e-02; rR6_6_r[7]=-5.55077747617991613e-02; rR6_6_i[7]=-2.12261668563521223e-02; rR7_7_r[7]=-8.42001629302069066e-02; rR7_7_i[7]=-5.78226654182913691e-02; rR8_8_r[7]=-9.69243890869526531e-02; rR8_8_i[7]=-7.69845111381238512e-02; rR9_9_r[7]=-9.67368673289846492e-02; rR9_9_i[7]=-7.83330224193561075e-02; rR10_10_r[7]=-8.39982310201280447e-02; rR10_10_i[7]=-5.88265873052996949e-02; rR11_11_r[7]=-5.56198284681894833e-02; rR11_11_i[7]=-2.02934135843458423e-02;
    qR_r[8]=9.04152908801539312e-01; qR_i[8]=2.78094871771853658e-01; rR0_0_r[8]=3.47230554191658783e-02; rR0_0_i[8]=-2.36216921807999927e-02; rR1_1_r[8]=7.89543885072255258e-04; rR1_1_i[8]=1.92854310876031214e-02; rR2_2_r[8]=5.08532673610722144e-03; rR2_2_i[8]=-4.70624500377222893e-02; rR3_3_r[8]=4.89145916732685281e-03; rR3_3_i[8]=-4.84625907836298900e-02; rR4_4_r[8]=9.88084740353907705e-04; rR4_4_i[8]=1.94102385274807394e-02; rR5_5_r[8]=3.48122113338581174e-02; rR5_5_i[8]=-2.29070534080656647e-02; rR6_6_r[8]=3.47151874740503630e-02; rR6_6_i[8]=-2.37780921448050818e-02; rR7_7_r[8]=9.27766673062471216e-04; rR7_7_i[8]=2.01554371455523566e-02; rR8_8_r[8]=5.11454362379096597e-03; rR8_8_i[8]=-4.80097788186922420e-02; rR9_9_r[8]=5.09207287950838063e-03; rR9_9_i[8]=-4.95696319359882551e-02; rR10_10_r[8]=1.00902392975237357e-03; rR10_10_i[8]=1.89771883178873162e-02; rR11_11_r[8]=3.47439290971506970e-02; rR11_11_i[8]=-2.26962362714448716e-02;
    qR_r[9]=9.02276534061058455e-01; qR_i[9]=3.06259101404001921e-01; rR0_0_r[9]=1.59931884378369978e-03; rR0_0_i[9]=-2.94336739438847521e-02; rR1_1_r[9]=1.74349375652040825e-02; rR1_1_i[9]=-5.55626758375388635e-02; rR2_2_r[9]=3.40249605630589397e-02; rR2_2_i[9]=-5.69456887873055484e-02; rR3_3_r[9]=3.45993292479300080e-02; rR3_3_i[9]=-5.74797439392690165e-02; rR4_4_r[9]=1.74461933075377058e-02; rR4_4_i[9]=-5.54205384211054128e-02; rR5_5_r[9]=1.30280491725943536e-03; rR5_5_i[9]=-2.91690756517547153e-02; rR6_6_r[9]=1.67037134279519970e-03; rR6_6_i[9]=-2.94872686663391302e-02; rR7_7_r[9]=1.70812372135904431e-02; rR7_7_i[9]=-5.52226514203278743e-02; rR8_8_r[9]=3.44704431478798715e-02; rR8_8_i[9]=-5.72222806430389003e-02; rR9_9_r[9]=3.51828714354997588e-02; rR9_9_i[9]=-5.77197794651442483e-02; rR10_10_r[9]=1.76554181884837590e-02; rR10_10_i[9]=-5.55437129319608369e-02; rR11_11_r[9]=1.18023675121951919e-03; rR11_11_i[9]=-2.91371749676892361e-02;
    qR_r[10]=8.56142900578772292e-01; qR_i[10]=3.45498059377631062e-01; rR0_0_r[10]=1.12011455155929682e-01; rR0_0_i[10]=6.44480064257703378e-02; rR1_1_r[10]=-3.09552186457646115e-03; rR1_1_i[10]=3.61843482830532040e-02; rR2_2_r[10]=1.57427512594874280e-01; rR2_2_i[10]=7.15206952061791384e-03; rR3_3_r[10]=1.59795778968763874e-01; rR3_3_i[10]=4.01987120271974502e-03; rR4_4_r[10]=-2.97127250835256713e-03; rR4_4_i[10]=3.69969996682058822e-02; rR5_5_r[10]=1.10800719052700489e-01; rR5_5_i[10]=6.59950964958805619e-02; rR6_6_r[10]=1.12338247289930485e-01; rR6_6_i[10]=6.41389964562443238e-02; rR7_7_r[10]=-4.55478016519154233e-03; rR7_7_i[10]=3.81579113314850227e-02; rR8_8_r[10]=1.59358888459565862e-01; rR8_8_i[10]=5.51201607513008424e-03; rR9_9_r[10]=1.62416414299957457e-01; rR9_9_i[10]=2.61393862689196510e-03; rR10_10_r[10]=-2.04526334525277978e-03; rR10_10_i[10]=3.62862404518465159e-02; rR11_11_r[10]=1.10220357555349244e-01; rR11_11_i[10]=6.61775788322248038e-02;
    qR_r[11]=8.84741039830538534e-01; qR_i[11]=3.97838540119047401e-01; rR0_0_r[11]=-1.09676446672288253e-05; rR0_0_i[11]=3.97157011519386118e-04; rR1_1_r[11]=-4.93168685694986663e-05; rR1_1_i[11]=7.54291989387342730e-05; rR2_2_r[11]=-8.08510041571211232e-04; rR2_2_i[11]=1.02669158832097325e-03; rR3_3_r[11]=-8.30257738955175739e-04; rR3_3_i[11]=8.72153779057483532e-04; rR4_4_r[11]=-1.77384344532195431e-05; rR4_4_i[11]=9.43870601463254094e-05; rR5_5_r[11]=-2.19204764559453695e-06; rR5_5_i[11]=4.74310432376897880e-04; rR6_6_r[11]=-1.04876115674981912e-05; rR6_6_i[11]=3.77981018323505526e-04; rR7_7_r[11]=-3.47293285673103009e-05; rR7_7_i[11]=1.72645199662037254e-04; rR8_8_r[11]=-7.96661208975879293e-04; rR8_8_i[11]=9.24410106611938645e-04; rR9_9_r[11]=-7.85869854799474388e-04; rR9_9_i[11]=7.55471215120960831e-04; rR10_10_r[11]=-9.22365742908569680e-06; rR10_10_i[11]=4.66517212526910396e-05; rR11_11_r[11]=-1.62186932588086218e-05; rR11_11_i[11]=4.97422264343274668e-04;
    qR_r[12]=8.56850503275649600e-01; qR_i[12]=3.94290707561805176e-01; rR0_0_r[12]=-4.41965213577836663e-02; rR0_0_i[12]=1.24664308628257559e-02; rR1_1_r[12]=1.53582592106229852e-02; rR1_1_i[12]=-2.57035399570621596e-02; rR2_2_r[12]=-1.74443162123815755e-03; rR2_2_i[12]=4.51662063882039000e-02; rR3_3_r[12]=-1.86721101431999020e-04; rR3_3_i[12]=4.60639541754882392e-02; rR4_4_r[12]=1.49534119822887293e-02; rR4_4_i[12]=-2.55792900310553226e-02; rR5_5_r[12]=-4.49596942683437514e-02; rR5_5_i[12]=1.20044356433749409e-02; rR6_6_r[12]=-4.40333379549079362e-02; rR6_6_i[12]=1.26089401434344994e-02; rR7_7_r[12]=1.43774229847153396e-02; rR7_7_i[12]=-2.62609098955590668e-02; rR8_8_r[12]=-9.16057146426497299e-04; rR8_8_i[12]=4.59812606748684558e-02; rR9_9_r[12]=5.25158187612784211e-04; rR9_9_i[12]=4.72430939998583557e-02; rR10_10_r[12]=1.53128097772804207e-02; rR10_10_i[12]=-2.51747593357627836e-02; rR11_11_r[12]=-4.50570824079154636e-02; rR11_11_i[12]=1.17262829298602246e-02;
    qR_r[13]=8.44097418648901976e-01; qR_i[13]=4.58877662243522833e-01; rR0_0_r[13]=-1.02227908844666933e-03; rR0_0_i[13]=-7.01125278410297086e-03; rR1_1_r[13]=-6.21641002315450903e-03; rR1_1_i[13]=-4.25548852320514499e-03; rR2_2_r[13]=1.24032375751447974e-03; rR2_2_i[13]=-1.23680389016986320e-02; rR3_3_r[13]=1.47354807205893248e-03; rR3_3_i[13]=-1.25361661839040357e-02; rR4_4_r[13]=-6.22906815989596966e-03; rR4_4_i[13]=-4.17745004653277512e-03; rR5_5_r[13]=-1.13862241027482165e-03; rR5_5_i[13]=-6.93278958559683314e-03; rR6_6_r[13]=-9.87569964290028243e-04; rR6_6_i[13]=-7.02443115601686027e-03; rR7_7_r[13]=-6.36422649497192690e-03; rR7_7_i[13]=-4.15138478682836303e-03; rR8_8_r[13]=1.41571246908381992e-03; rR8_8_i[13]=-1.24256920930835152e-02; rR9_9_r[13]=1.69282394666612265e-03; rR9_9_i[13]=-1.25390079475050792e-02; rR10_10_r[13]=-6.14397858848679448e-03; rR10_10_i[13]=-4.19587438925518499e-03; rR11_11_r[13]=-1.18759086705099099e-03; rR11_11_i[13]=-6.94351567591833946e-03;
    qR_r[14]=8.19821689828185485e-01; qR_i[14]=4.81997450356629720e-01; rR0_0_r[14]=4.78495890674442148e-03; rR0_0_i[14]=1.17012214736341054e-02; rR1_1_r[14]=2.99566012089737162e-02; rR1_1_i[14]=1.78542572510413840e-02; rR2_2_r[14]=2.33495669838240869e-02; rR2_2_i[14]=5.48896010758437858e-02; rR3_3_r[14]=2.39372600818044644e-02; rR3_3_i[14]=5.48822856275074239e-02; rR4_4_r[14]=2.98339675756401947e-02; rR4_4_i[14]=1.79638047422537445e-02; rR5_5_r[14]=4.50424420105478927e-03; rR5_5_i[14]=1.16969902195075068e-02; rR6_6_r[14]=4.85726205262821103e-03; rR6_6_i[14]=1.17231673328872035e-02; rR7_7_r[14]=2.95920754526602901e-02; rR7_7_i[14]=1.78523188663558888e-02; rR8_8_r[14]=2.37000887505449433e-02; rR8_8_i[14]=5.50037424041633499e-02; rR9_9_r[14]=2.42829272846555588e-02; rR9_9_i[14]=5.51411123128072861e-02; rR10_10_r[14]=2.99882684389800036e-02; rR10_10_i[14]=1.80370669545438268e-02; rR11_11_r[14]=4.44022846575332746e-03; rR11_11_i[14]=1.16158527410892484e-02;
    qR_r[15]=7.86309266048524802e-01; qR_i[15]=5.36054895700605272e-01; rR0_0_r[15]=-1.45329324410032878e-02; rR0_0_i[15]=-2.90124320198588675e-03; rR1_1_r[15]=-3.99307541457295384e-02; rR1_1_i[15]=1.08849387237002371e-02; rR2_2_r[15]=-2.96339085469367290e-02; rR2_2_i[15]=5.21023818478537522e-03; rR3_3_r[15]=-2.93857339765375425e-02; rR3_3_i[15]=4.54829034020255187e-03; rR4_4_r[15]=-3.98454411236295464e-02; rR4_4_i[15]=1.10771062330633566e-02; rR5_5_r[15]=-1.46375597305214693e-02; rR5_5_i[15]=-2.59830770657688490e-03; rR6_6_r[15]=-1.44694002195355567e-02; rR6_6_i[15]=-2.97514120710427789e-03; rR7_7_r[15]=-4.00812672225202490e-02; rR7_7_i[15]=1.12837454670351705e-02; rR8_8_r[15]=-2.93535108414774114e-02; rR8_8_i[15]=4.88333649748856798e-03; rR9_9_r[15]=-2.89385510389483652e-02; rR9_9_i[15]=4.32279409816793692e-03; rR10_10_r[15]=-3.96982889819978424e-02; rR10_10_i[15]=1.09485948553509314e-02; rR11_11_r[15]=-1.47732567895233861e-02; rR11_11_i[15]=-2.58373349978843932e-03;
    qR_r[16]=7.66808200694655273e-01; qR_i[16]=5.62577005890688597e-01; rR0_0_r[16]=1.63851879391490249e-02; rR0_0_i[16]=7.64895904492233006e-03; rR1_1_r[16]=1.80716600010763992e-02; rR1_1_i[16]=6.38210422849636114e-03; rR2_2_r[16]=-1.32271816775995574e-03; rR2_2_i[16]=3.74271370343785964e-02; rR3_3_r[16]=-2.62784170810926448e-04; rR3_3_i[16]=3.70735233911741388e-02; rR4_4_r[16]=1.78817003712347343e-02; rR4_4_i[16]=6.72740029956252553e-03; rR5_5_r[16]=1.59156185313382090e-02; rR5_5_i[16]=7.85520885414263577e-03; rR6_6_r[16]=1.65486804755520522e-02; rR6_6_i[16]=7.66457193257208142e-03; rR7_7_r[16]=1.74235676122686950e-02; rR7_7_i[16]=6.60528959410773900e-03; rR8_8_r[16]=-6.32856924253435288e-04; rR8_8_i[16]=3.74646197347952570e-02; rR9_9_r[16]=4.31071129931938357e-04; rR9_9_i[16]=3.74454846747525813e-02; rR10_10_r[16]=1.81900775385786043e-02; rR10_10_i[16]=6.79253261314013024e-03; rR11_11_r[16]=1.57782526856987682e-02; rR11_11_i[16]=7.66932505586366033e-03;
    qR_r[17]=7.49053627618580853e-01; qR_i[17]=5.89817966921918124e-01; rR0_0_r[17]=-1.01608396170248094e-02; rR0_0_i[17]=-8.22614393669018722e-03; rR1_1_r[17]=-1.23552376640848321e-02; rR1_1_i[17]=-3.19011179171628176e-02; rR2_2_r[17]=-1.54464583350177494e-02; rR2_2_i[17]=-3.61581665556382631e-02; rR3_3_r[17]=-1.47783950794663638e-02; rR3_3_i[17]=-3.57264985897708873e-02; rR4_4_r[17]=-1.26663608975975204e-02; rR4_4_i[17]=-3.18952555162529822e-02; rR5_5_r[17]=-1.05099113899191372e-02; rR5_5_i[17]=-8.39418708451493065e-03; rR6_6_r[17]=-1.01024505242659577e-02; rR6_6_i[17]=-8.11745355214375970e-03; rR7_7_r[17]=-1.27652419371069095e-02; rR7_7_i[17]=-3.21760066955915150e-02; rR8_8_r[17]=-1.51917109604222493e-02; rR8_8_i[17]=-3.57426471828616518e-02; rR9_9_r[17]=-1.47346764055506108e-02; rR9_9_i[17]=-3.51857832161793019e-02; rR10_10_r[17]=-1.25846248418628615e-02; rR10_10_i[17]=-3.16791916508254584e-02; rR11_11_r[17]=-1.04322224963366936e-02; rR11_11_i[17]=-8.54944638451463242e-03;
    qR_r[18]=7.16892921832920749e-01; qR_i[18]=6.32241495219032945e-01; rR0_0_r[18]=1.08395427723347818e-02; rR0_0_i[18]=1.12503532130617551e-02; rR1_1_r[18]=1.49897726854741828e-02; rR1_1_i[18]=1.89992490236512122e-02; rR2_2_r[18]=1.27339611916665700e-03; rR2_2_i[18]=8.83161862025851757e-03; rR3_3_r[18]=1.95939861275408597e-03; rR3_3_i[18]=8.86407896727625655e-03; rR4_4_r[18]=1.47508115767151469e-02; rR4_4_i[18]=1.90914095813346299e-02; rR5_5_r[18]=1.04877060130933800e-02; rR5_5_i[18]=1.12729786562123964e-02; rR6_6_r[18]=1.09238678294632553e-02; rR6_6_i[18]=1.13252506573676658e-02; rR7_7_r[18]=1.45893406836449697e-02; rR7_7_i[18]=1.89581459781101858e-02; rR8_8_r[18]=1.59940661385703361e-03; rR8_8_i[18]=9.02744391970455168e-03; rR9_9_r[18]=2.15260584138270844e-03; rR9_9_i[18]=9.23141940963318267e-03; rR10_10_r[18]=1.48555614940474971e-02; rR10_10_i[18]=1.92325374900510770e-02; rR11_11_r[18]=1.05342099508749405e-02; rR11_11_i[18]=1.11295725287145052e-02;
    qR_r[19]=6.96350651604072834e-01; qR_i[19]=6.61461022958331091e-01; rR0_0_r[19]=-1.02443777716355894e-02; rR0_0_i[19]=-3.86951049828028514e-03; rR1_1_r[19]=-6.44384735019226662e-03; rR1_1_i[19]=-9.10468434774738995e-03; rR2_2_r[19]=-3.48667591241553533e-04; rR2_2_i[19]=-5.16134935533672616e-03; rR3_3_r[19]=1.15372305190214984e-04; rR3_3_i[19]=-4.64257338872386092e-03; rR4_4_r[19]=-6.66430080133967404e-03; rR4_4_i[19]=-9.21877249509045829e-03; rR5_5_r[19]=-1.05212957365601288e-02; rR5_5_i[19]=-4.11592700100125303e-03; rR6_6_r[19]=-1.02558065247544267e-02; rR6_6_i[19]=-3.75206144033574758e-03; rR7_7_r[19]=-6.68567882654265942e-03; rR7_7_i[19]=-9.39344036834535018e-03; rR8_8_r[19]=-2.59484172701089470e-04; rR8_8_i[19]=-4.80019650550031225e-03; rR9_9_r[19]=-2.94665264759961729e-05; rR9_9_i[19]=-4.28603163669577687e-03; rR10_10_r[19]=-6.70848935488475417e-03; rR10_10_i[19]=-9.07988242782371835e-03; rR11_11_r[19]=-1.03708598494355268e-02; rR11_11_i[19]=-4.13739424157220752e-03;
    qR_r[20]=6.78050597091693685e-01; qR_i[20]=7.02525769784830056e-01; rR0_0_r[20]=1.81540841711066428e-03; rR0_0_i[20]=9.21799608444396484e-04; rR1_1_r[20]=-3.99178427036186827e-04; rR1_1_i[20]=2.02574918383873880e-03; rR2_2_r[20]=6.84827480001735456e-05; rR2_2_i[20]=-7.84979987273847629e-04; rR3_3_r[20]=1.90840661060555968e-04; rR3_3_i[20]=-3.47200529645837858e-04; rR4_4_r[20]=-4.90330178800840212e-04; rR4_4_i[20]=1.89981995553868016e-03; rR5_5_r[20]=1.72697789166859831e-03; rR5_5_i[20]=6.75108550447828595e-04; rR6_6_r[20]=1.75739069113134351e-03; rR6_6_i[20]=9.75279307974383529e-04; rR7_7_r[20]=-4.88824570553532487e-04; rR7_7_i[20]=1.80913450804350180e-03; rR8_8_r[20]=3.82329870855888532e-06; rR8_8_i[20]=-5.48906020403403406e-04; rR9_9_r[20]=1.16386212422747720e-05; rR9_9_i[20]=-2.21120274099552812e-04; rR10_10_r[20]=-5.35055023025804346e-04; rR10_10_i[20]=1.93685419677388322e-03; rR11_11_r[20]=1.78239651754827019e-03; rR11_11_i[20]=7.47138503130898544e-04;
    qX_r[0]=9.48519454009687624e-01; qX_i[0]=0.00000000000000000e+00; rX0_1_r[0]=-1.65918262175164283e-01; rX0_1_i[0]=0.00000000000000000e+00; rX0_2_r[0]=-1.69598879788064344e-01; rX0_2_i[0]=0.00000000000000000e+00; rX0_3_r[0]=-2.97304423506874194e-01; rX0_3_i[0]=0.00000000000000000e+00; rX0_4_r[0]=-7.02022121177003244e-01; rX0_4_i[0]=0.00000000000000000e+00; rX0_5_r[0]=-7.22980260425273635e-01; rX0_5_i[0]=0.00000000000000000e+00; rX1_2_r[0]=-4.47530846252827186e-01; rX1_2_i[0]=0.00000000000000000e+00; rX1_3_r[0]=-4.96191763908720829e-01; rX1_3_i[0]=0.00000000000000000e+00; rX1_4_r[0]=-8.45747217190493616e-01; rX1_4_i[0]=0.00000000000000000e+00; rX1_5_r[0]=-6.82428143837101264e-01; rX1_5_i[0]=0.00000000000000000e+00; rX2_3_r[0]=-7.87354919272330811e-01; rX2_3_i[0]=0.00000000000000000e+00; rX2_4_r[0]=-5.28777323128477361e-01; rX2_4_i[0]=0.00000000000000000e+00; rX2_5_r[0]=-4.44049649944646019e-01; rX2_5_i[0]=0.00000000000000000e+00; rX3_4_r[0]=-4.71863353715818112e-01; rX3_4_i[0]=0.00000000000000000e+00; rX3_5_r[0]=-1.19221216594461596e-01; rX3_5_i[0]=0.00000000000000000e+00; rX4_5_r[0]=-2.09046036543746705e-01; rX4_5_i[0]=0.00000000000000000e+00; rX6_7_r[0]=-1.56493366251937216e-01; rX6_7_i[0]=0.00000000000000000e+00; rX6_8_r[0]=-8.84812993007195875e-02; rX6_8_i[0]=0.00000000000000000e+00; rX6_9_r[0]=-4.44630216336934059e-01; rX6_9_i[0]=0.00000000000000000e+00; rX6_10_r[0]=-6.48246699578189478e-01; rX6_10_i[0]=0.00000000000000000e+00; rX6_11_r[0]=-7.44270433649251606e-01; rX6_11_i[0]=0.00000000000000000e+00; rX7_8_r[0]=-4.93480541370539538e-01; rX7_8_i[0]=0.00000000000000000e+00; rX7_9_r[0]=-4.78513326505716374e-01; rX7_9_i[0]=0.00000000000000000e+00; rX7_10_r[0]=-8.42643270981155990e-01; rX7_10_i[0]=0.00000000000000000e+00; rX7_11_r[0]=-6.95802282742298384e-01; rX7_11_i[0]=0.00000000000000000e+00; rX8_9_r[0]=-8.44977167003113094e-01; rX8_9_i[0]=0.00000000000000000e+00; rX8_10_r[0]=-4.75898783809036885e-01; rX8_10_i[0]=0.00000000000000000e+00; rX8_11_r[0]=-4.46603223891080037e-01; rX8_11_i[0]=0.00000000000000000e+00; rX9_10_r[0]=-4.68890785948273436e-01; rX9_10_i[0]=0.00000000000000000e+00; rX9_11_r[0]=-1.88208155574221464e-01; rX9_11_i[0]=0.00000000000000000e+00; rX10_11_r[0]=-2.09770428075166354e-01; rX10_11_i[0]=0.00000000000000000e+00;
    qX_r[1]=9.53510492267522491e-01; qX_i[1]=0.00000000000000000e+00; rX0_1_r[1]=6.19724997981876344e-02; rX0_1_i[1]=0.00000000000000000e+00; rX0_2_r[1]=8.23884096200039051e-02; rX0_2_i[1]=0.00000000000000000e+00; rX0_3_r[1]=1.36277748604661214e-01; rX0_3_i[1]=0.00000000000000000e+00; rX0_4_r[1]=3.22204083564045118e-01; rX0_4_i[1]=0.00000000000000000e+00; rX0_5_r[1]=3.28997142561126332e-01; rX0_5_i[1]=0.00000000000000000e+00; rX1_2_r[1]=1.90414100950186876e-01; rX1_2_i[1]=0.00000000000000000e+00; rX1_3_r[1]=2.33256582457921746e-01; rX1_3_i[1]=0.00000000000000000e+00; rX1_4_r[1]=3.85629890347151616e-01; rX1_4_i[1]=0.00000000000000000e+00; rX1_5_r[1]=3.13195766018588673e-01; rX1_5_i[1]=0.00000000000000000e+00; rX2_3_r[1]=3.42439202375825202e-01; rX2_3_i[1]=0.00000000000000000e+00; rX2_4_r[1]=2.48429319322945152e-01; rX2_4_i[1]=0.00000000000000000e+00; rX2_5_r[1]=2.04282959108813889e-01; rX2_5_i[1]=0.00000000000000000e+00; rX3_4_r[1]=2.01920911616891907e-01; rX3_4_i[1]=0.00000000000000000e+00; rX3_5_r[1]=5.90607348956998651e-02; rX3_5_i[1]=0.00000000000000000e+00; rX4_5_r[1]=8.22199569269084218e-02; rX4_5_i[1]=0.00000000000000000e+00; rX6_7_r[1]=5.75828934080817936e-02; rX6_7_i[1]=0.00000000000000000e+00; rX6_8_r[1]=4.47655529145384451e-02; rX6_8_i[1]=0.00000000000000000e+00; rX6_9_r[1]=2.04517310247427558e-01; rX6_9_i[1]=0.00000000000000000e+00; rX6_10_r[1]=2.97265396744189503e-01; rX6_10_i[1]=0.00000000000000000e+00; rX6_11_r[1]=3.38921420416962993e-01; rX6_11_i[1]=0.00000000000000000e+00; rX7_8_r[1]=2.11719269608248079e-01; rX7_8_i[1]=0.00000000000000000e+00; rX7_9_r[1]=2.25076825858632174e-01; rX7_9_i[1]=0.00000000000000000e+00; rX7_10_r[1]=3.84022654575550237e-01; rX7_10_i[1]=0.00000000000000000e+00; rX7_11_r[1]=3.19476083206855721e-01; rX7_11_i[1]=0.00000000000000000e+00; rX8_9_r[1]=3.69255974370644613e-01; rX8_9_i[1]=0.00000000000000000e+00; rX8_10_r[1]=2.23892743700369351e-01; rX8_10_i[1]=0.00000000000000000e+00; rX8_11_r[1]=2.05181261826623745e-01; rX8_11_i[1]=0.00000000000000000e+00; rX9_10_r[1]=2.00386511426818598e-01; rX9_10_i[1]=0.00000000000000000e+00; rX9_11_r[1]=9.11885325055559331e-02; rX9_11_i[1]=0.00000000000000000e+00; rX10_11_r[1]=8.25305919841414076e-02; rX10_11_i[1]=0.00000000000000000e+00;
    qX_r[2]=9.14873262095471596e-01; qX_i[2]=1.55964266998277895e-02; rX0_1_r[2]=1.42744219437895614e-01; rX0_1_i[2]=-2.33696298469012437e-01; rX0_2_r[2]=4.19449499129732686e-02; rX0_2_i[2]=-3.40598413274380396e-01; rX0_3_r[2]=-3.20774234929549817e-01; rX0_3_i[2]=-1.47631946761227395e+00; rX0_4_r[2]=-1.01952235885887577e+00; rX0_4_i[2]=-3.92888728019327305e+00; rX0_5_r[2]=-1.22193115505390759e+00; rX0_5_i[2]=-4.28657605322329438e+00; rX1_2_r[2]=-2.37700463257380146e-01; rX1_2_i[2]=-1.79931505179946560e+00; rX1_3_r[2]=-3.75579807798309739e-01; rX1_3_i[2]=-2.11690205527278330e+00; rX1_4_r[2]=-1.27970715663661649e+00; rX1_4_i[2]=-4.77416726595769614e+00; rX1_5_r[2]=-9.83459652749580471e-01; rX1_5_i[2]=-3.81210816090162874e+00; rX2_3_r[2]=-8.92931234879755675e-01; rX2_3_i[2]=-3.94915332108348194e+00; rX2_4_r[2]=-4.23613431882191971e-01; rX2_4_i[2]=-2.29731581762184600e+00; rX2_5_r[2]=-5.57785100362486408e-01; rX2_5_i[2]=-2.31255751208829263e+00; rX3_4_r[2]=-2.66542292530218661e-01; rX3_4_i[2]=-1.92437358068831488e+00; rX3_5_r[2]=1.25260411370707869e-01; rX3_5_i[2]=-5.15336088793561589e-02; rX4_5_r[2]=8.19787480222817361e-02; rX4_5_i[2]=-4.66318571416405814e-01; rX6_7_r[2]=1.61803003020305036e-01; rX6_7_i[2]=-1.77430236138577696e-01; rX6_8_r[2]=1.67913872712776607e-01; rX6_8_i[2]=1.17070816512133441e-01; rX6_9_r[2]=-5.53740437308853806e-01; rX6_9_i[2]=-2.31283791127927119e+00; rX6_10_r[2]=-9.34586406058889319e-01; rX6_10_i[2]=-3.62434003420521433e+00; rX6_11_r[2]=-1.25013699124123501e+00; rX6_11_i[2]=-4.40177836166066339e+00; rX7_8_r[2]=-3.06664660865905825e-01; rX7_8_i[2]=-2.05682626250107603e+00; rX7_9_r[2]=-3.48940993129854549e-01; rX7_9_i[2]=-2.01743995553332978e+00; rX7_10_r[2]=-1.27931049237234995e+00; rX7_10_i[2]=-4.76395125497485239e+00; rX7_11_r[2]=-1.00083983657099385e+00; rX7_11_i[2]=-3.88302641662050396e+00; rX8_9_r[2]=-9.75576751295871958e-01; rX8_9_i[2]=-4.26682968877550728e+00; rX8_10_r[2]=-3.42884900981505591e-01; rX8_10_i[2]=-2.00036036526063343e+00; rX8_11_r[2]=-5.71141806016798426e-01; rX8_11_i[2]=-2.34100718183120282e+00; rX9_10_r[2]=-2.67682461685566808e-01; rX9_10_i[2]=-1.91574527590290944e+00; rX9_11_r[2]=1.77749976300759401e-02; rX9_11_i[2]=-4.37787642859278070e-01; rX10_11_r[2]=8.71896090015542025e-02; rX10_11_i[2]=-4.66033187254719539e-01;
    qX_r[3]=9.46806994712875105e-01; qX_i[3]=8.04737297866460199e-02; rX0_1_r[3]=-1.98486425065284890e-02; rX0_1_i[3]=-5.58056775918412268e-02; rX0_2_r[3]=-6.33462680657869565e-02; rX0_2_i[3]=-4.37414787220480675e-02; rX0_3_r[3]=-1.18240613220791782e-01; rX0_3_i[3]=-4.60481749527451370e-02; rX0_4_r[3]=-2.35710419362714502e-01; rX0_4_i[3]=-8.00190399610615638e-02; rX0_5_r[3]=-2.55427200389381770e-01; rX0_5_i[3]=-6.24871233699931250e-02; rX1_2_r[3]=-1.28403030018512027e-01; rX1_2_i[3]=-9.29343484871355402e-02; rX1_3_r[3]=-1.53204817807105931e-01; rX1_3_i[3]=-9.53209483133896085e-02; rX1_4_r[3]=-3.15564944940001313e-01; rX1_4_i[3]=-9.06150744459080781e-02; rX1_5_r[3]=-2.28820106985777566e-01; rX1_5_i[3]=-7.96310780750748015e-02; rX2_3_r[3]=-2.55834667506526114e-01; rX2_3_i[3]=-1.18933655104571850e-01; rX2_4_r[3]=-1.64257371044880751e-01; rX2_4_i[3]=-9.82251442017030157e-02; rX2_5_r[3]=-1.68696890180085879e-01; rX2_5_i[3]=-5.51245628591147813e-02; rX3_4_r[3]=-1.35936437577214769e-01; rX3_4_i[3]=-9.61514465074295166e-02; rX3_5_r[3]=-4.60277599449875618e-02; rX3_5_i[3]=-4.10830148556799307e-02; rX4_5_r[3]=-3.34683220196644940e-02; rX4_5_i[3]=-5.96537234298461227e-02; rX6_7_r[3]=-1.70156715900163825e-02; rX6_7_i[3]=-5.64167385915062963e-02; rX6_8_r[3]=-3.52173377503717799e-02; rX6_8_i[3]=-3.75777364891411864e-02; rX6_9_r[3]=-1.69569202145899545e-01; rX6_9_i[3]=-5.66340348304248536e-02; rX6_10_r[3]=-2.17180758070487506e-01; rX6_10_i[3]=-7.62795163164235873e-02; rX6_11_r[3]=-2.62860080251140604e-01; rX6_11_i[3]=-6.51345185409460681e-02; rX7_8_r[3]=-1.44550003125108018e-01; rX7_8_i[3]=-9.71187035867511345e-02; rX7_9_r[3]=-1.46940838355210684e-01; rX7_9_i[3]=-9.35829456882662641e-02; rX7_10_r[3]=-3.15271127719357558e-01; rX7_10_i[3]=-9.00713964416448298e-02; rX7_11_r[3]=-2.33121449325218194e-01; rX7_11_i[3]=-8.12430339900717807e-02; rX8_9_r[3]=-2.75732475013445666e-01; rX8_9_i[3]=-1.24669553765859642e-01; rX8_10_r[3]=-1.45918635234800365e-01; rX8_10_i[3]=-9.38556383620227780e-02; rX8_11_r[3]=-1.70871528769689585e-01; rX8_11_i[3]=-5.41821953411996543e-02; rX9_10_r[3]=-1.35551054755554401e-01; rX9_10_i[3]=-9.51357036242574949e-02; rX9_11_r[3]=-6.88677252953637103e-02; rX9_11_i[3]=-4.57180410708830642e-02; rX10_11_r[3]=-3.43846901046906614e-02; rX10_11_i[3]=-6.15504716030112545e-02;
    qX_r[4]=9.49241676559713699e-01; qX_i[4]=9.85325363328244108e-02; rX0_1_r[4]=2.98903708374636951e-02; rX0_1_i[4]=-5.61599881149808453e-02; rX0_2_r[4]=9.81798505529050784e-03; rX0_2_i[4]=-5.13703899732106117e-02; rX0_3_r[4]=-5.67144916313379877e-02; rX0_3_i[4]=-1.40726311181907537e-01; rX0_4_r[4]=-2.07959581317738812e-01; rX0_4_i[4]=-2.68698216493733488e-01; rX0_5_r[4]=-2.55441280442620267e-01; rX0_5_i[4]=-2.50599441460326366e-01; rX1_2_r[4]=-3.90072744801159832e-02; rX1_2_i[4]=-1.95519018138894107e-01; rX1_3_r[4]=-6.35167958341155831e-02; rX1_3_i[4]=-1.74684277328078896e-01; rX1_4_r[4]=-2.60380436723975595e-01; rX1_4_i[4]=-3.28816114855476349e-01; rX1_5_r[4]=-1.99930235981062854e-01; rX1_5_i[4]=-2.63211829090948535e-01; rX2_3_r[4]=-1.74433754846468364e-01; rX2_3_i[4]=-3.07019882056244642e-01; rX2_4_r[4]=-7.42858180375521593e-02; rX2_4_i[4]=-1.86810508377575124e-01; rX2_5_r[4]=-1.09790139042575521e-01; rX2_5_i[4]=-1.89979782998366625e-01; rX3_4_r[4]=-4.52125241393627197e-02; rX3_4_i[4]=-2.05421208864263294e-01; rX3_5_r[4]=2.84885801543965748e-02; rX3_5_i[4]=-3.51560282577586189e-02; rX4_5_r[4]=1.68547842431989031e-02; rX4_5_i[4]=-7.11766698337448628e-02; rX6_7_r[4]=3.40063833626876380e-02; rX6_7_i[4]=-5.52189964382362661e-02; rX6_8_r[4]=3.84064330016712502e-02; rX6_8_i[4]=-2.21564657266531545e-02; rX6_9_r[4]=-1.09416616669113023e-01; rX6_9_i[4]=-1.93097215527268246e-01; rX6_10_r[4]=-1.88839273414164704e-01; rX6_10_i[4]=-2.49980167442999612e-01; rX6_11_r[4]=-2.62054600152254458e-01; rX6_11_i[4]=-2.59871574519012327e-01; rX7_8_r[4]=-5.47727425399527068e-02; rX7_8_i[4]=-2.13328683495927707e-01; rX7_9_r[4]=-5.75759618264148759e-02; rX7_9_i[4]=-1.67586725758714139e-01; rX7_10_r[4]=-2.60418868955284488e-01; rX7_10_i[4]=-3.28031925119420531e-01; rX7_11_r[4]=-2.03639136014236333e-01; rX7_11_i[4]=-2.68581339823365794e-01; rX8_9_r[4]=-1.93391762552292512e-01; rX8_9_i[4]=-3.29736134169542394e-01; rX8_10_r[4]=-5.60077561935823365e-02; rX8_10_i[4]=-1.67233057189345974e-01; rX8_11_r[4]=-1.13247719753479442e-01; rX8_11_i[4]=-1.90498696365642234e-01; rX9_10_r[4]=-4.56488662669456285e-02; rX9_10_i[4]=-2.03812927004680955e-01; rX9_11_r[4]=4.96873754336306112e-03; rX9_11_i[4]=-5.79585075839323741e-02; rX10_11_r[4]=1.75858196710443962e-02; rX10_11_i[4]=-7.49053797080554556e-02;
    qX_r[5]=9.43333993975319141e-01; qX_i[5]=1.06638147426685356e-01; rX0_1_r[5]=2.04454465900931678e-02; rX0_1_i[5]=1.00384694815203221e-01; rX0_2_r[5]=7.13003745305122866e-02; rX0_2_i[5]=4.16486624887704160e-02; rX0_3_r[5]=1.94602788429453888e-01; rX0_3_i[5]=-1.23308050772452278e-02; rX0_4_r[5]=4.35846347277307922e-01; rX0_4_i[5]=-1.44165775826505999e-01; rX0_5_r[5]=4.39032302175031919e-01; rX0_5_i[5]=-2.21917378415073502e-01; rX1_2_r[5]=2.14567993656080591e-01; rX1_2_i[5]=6.99919752431458070e-02; rX1_3_r[5]=2.64120228964528636e-01; rX1_3_i[5]=3.19211556743787678e-03; rX1_4_r[5]=5.30710977741640222e-01; rX1_4_i[5]=-1.94944103782739936e-01; rX1_5_r[5]=4.25234845646686510e-01; rX1_5_i[5]=-1.36267719504540696e-01; rX2_3_r[5]=4.22548737948918285e-01; rX2_3_i[5]=-6.18851854158374154e-02; rX2_4_r[5]=2.84368351563192567e-01; rX2_4_i[5]=-4.75751921854887516e-03; rX2_5_r[5]=2.81170356063708993e-01; rX2_5_i[5]=-5.73538380730174019e-02; rX3_4_r[5]=2.29874380494277719e-01; rX3_4_i[5]=6.69352987707963754e-02; rX3_5_r[5]=4.22329977433385378e-02; rX3_5_i[5]=5.81227395152220452e-02; rX4_5_r[5]=4.53041737147885579e-02; rX4_5_i[5]=9.07742525842960557e-02; rX6_7_r[5]=1.73372494600525610e-02; rX6_7_i[5]=1.05596061569030522e-01; rX6_8_r[5]=2.12262671644412315e-02; rX6_8_i[5]=6.43351326876139690e-02; rX6_9_r[5]=2.84983089842402004e-01; rX6_9_i[5]=-5.49499367580481568e-02; rX6_10_r[5]=4.03416160363600118e-01; rX6_10_i[5]=-1.28506722403191553e-01; rX6_11_r[5]=4.53810457841255066e-01; rX6_11_i[5]=-2.25735815012873986e-01; rX7_8_r[5]=2.44316071915760519e-01; rX7_8_i[5]=5.84857559614847672e-02; rX7_9_r[5]=2.52472947632024325e-01; rX7_9_i[5]=7.28531544786671995e-03; rX7_10_r[5]=5.29712503684784508e-01; rX7_10_i[5]=-1.95290828057571614e-01; rX7_11_r[5]=4.33669352871733527e-01; rX7_11_i[5]=-1.38363946677907246e-01; rX8_9_r[5]=4.59995793140044240e-01; rX8_9_i[5]=-7.50525500459281042e-02; rX8_10_r[5]=2.51241200757299499e-01; rX8_10_i[5]=9.22878881332836118e-03; rX8_11_r[5]=2.83458613200781750e-01; rX8_11_i[5]=-6.15826245522224786e-02; rX9_10_r[5]=2.28058545958262804e-01; rX9_10_i[5]=6.55340272149403102e-02; rX9_11_r[5]=8.17378315756785156e-02; rX9_11_i[5]=3.85756502177312943e-02; rX10_11_r[5]=4.96844341335499623e-02; rX10_11_i[5]=9.40234664350082516e-02;
    qX_r[6]=9.37137292875793171e-01; qX_i[6]=1.58107472729835608e-01; rX0_1_r[6]=-2.59858463077854845e-03; rX0_1_i[6]=-2.82280467894333448e-02; rX0_2_r[6]=-2.05965543836190181e-02; rX0_2_i[6]=-4.33515440577275299e-02; rX0_3_r[6]=-4.63612082198047587e-02; rX0_3_i[6]=-5.06634364230921300e-02; rX0_4_r[6]=-8.39934538833327082e-02; rX0_4_i[6]=-6.84998420400870500e-02; rX0_5_r[6]=-9.20693029183987377e-02; rX0_5_i[6]=-5.18385629149399410e-02; rX1_2_r[6]=-4.47432700577911208e-02; rX1_2_i[6]=-6.94504858854070456e-02; rX1_3_r[6]=-4.86905762300654521e-02; rX1_3_i[6]=-7.48683469962728720e-02; rX1_4_r[6]=-1.15522664651693002e-01; rX1_4_i[6]=-8.80905602908511609e-02; rX1_5_r[6]=-8.11984776517197665e-02; rX1_5_i[6]=-6.77385684421013823e-02; rX2_3_r[6]=-8.99948673396885890e-02; rX2_3_i[6]=-8.85423011067893173e-02; rX2_4_r[6]=-5.24107551763149035e-02; rX2_4_i[6]=-7.77626929480358109e-02; rX2_5_r[6]=-6.48307033331343430e-02; rX2_5_i[6]=-6.08255215227725479e-02; rX3_4_r[6]=-4.68980607748969713e-02; rX3_4_i[6]=-7.21488323490254296e-02; rX3_5_r[6]=-1.40494887969362034e-02; rX3_5_i[6]=-4.02127429717018467e-02; rX4_5_r[6]=-7.14651114430242627e-03; rX4_5_i[6]=-3.16416899073626232e-02; rX6_7_r[6]=-1.00097494872414348e-03; rX6_7_i[6]=-2.86547027650320973e-02; rX6_8_r[6]=-1.06515661596351483e-02; rX6_8_i[6]=-3.66982259809751563e-02; rX6_9_r[6]=-6.46082925666524449e-02; rX6_9_i[6]=-6.23069346428576296e-02; rX6_10_r[6]=-7.73435384101570506e-02; rX6_10_i[6]=-6.44234303999710878e-02; rX6_11_r[6]=-9.43610638756704201e-02; rX6_11_i[6]=-5.44097205267397160e-02; rX7_8_r[6]=-5.01529158175641754e-02; rX7_8_i[6]=-7.38266352781603158e-02; rX7_9_r[6]=-4.67535048927152710e-02; rX7_9_i[6]=-7.30839778031028564e-02; rX7_10_r[6]=-1.15375867081399797e-01; rX7_10_i[6]=-8.78717746153876711e-02; rX7_11_r[6]=-8.24266571583062158e-02; rX7_11_i[6]=-6.91475185288607658e-02; rX8_9_r[6]=-9.65895481331825873e-02; rX8_9_i[6]=-9.43025134563354461e-02; rX8_10_r[6]=-4.61095166069224599e-02; rX8_10_i[6]=-7.31574265989722999e-02; rX8_11_r[6]=-6.59399479397660970e-02; rX8_11_i[6]=-6.06342502231441635e-02; rX9_10_r[6]=-4.70060938673158291e-02; rX9_10_i[6]=-7.15198310344441340e-02; rX9_11_r[6]=-2.22255797863741382e-02; rX9_11_i[6]=-4.48990351494881201e-02; rX10_11_r[6]=-6.71947624375632963e-03; rX10_11_i[6]=-3.34039166798052109e-02;
    qX_r[7]=9.32015436634542227e-01; qX_i[7]=1.88498422520345127e-01; rX0_1_r[7]=1.76012581295353458e-02; rX0_1_i[7]=-5.38577612554693927e-02; rX0_2_r[7]=-8.88211017659080310e-03; rX0_2_i[7]=-3.65465667190423976e-02; rX0_3_r[7]=-2.14822330158215904e-02; rX0_3_i[7]=-6.94864409351829693e-02; rX0_4_r[7]=-1.27218287798506774e-01; rX0_4_i[7]=-1.45633401592522804e-01; rX0_5_r[7]=-2.01614776852906935e-01; rX0_5_i[7]=-1.01257937064945541e-01; rX1_2_r[7]=-6.92783555044142532e-03; rX1_2_i[7]=-1.19149171518549063e-01; rX1_3_r[7]=-4.74112785439637432e-02; rX1_3_i[7]=-1.21091284331771715e-01; rX1_4_r[7]=-1.92641376941413367e-01; rX1_4_i[7]=-1.39125535426896263e-01; rX1_5_r[7]=-1.21397745570018104e-01; rX1_5_i[7]=-1.44610617465296853e-01; rX2_3_r[7]=-1.28215352663894250e-01; rX2_3_i[7]=-1.52500104061992353e-01; rX2_4_r[7]=-5.50091955972552837e-02; rX2_4_i[7]=-1.26829632795191632e-01; rX2_5_r[7]=-5.96379710962886556e-02; rX2_5_i[7]=-8.82718316240686390e-02; rX3_4_r[7]=-1.12580160184523222e-02; rX3_4_i[7]=-1.24790533514067242e-01; rX3_5_r[7]=4.73364018850784898e-03; rX3_5_i[7]=-3.09450357128501843e-02; rX4_5_r[7]=8.30786667481916291e-03; rX4_5_i[7]=-6.04582763051700889e-02; rX6_7_r[7]=2.11683076757643515e-02; rX6_7_i[7]=-5.52762611737883380e-02; rX6_8_r[7]=1.16152521278721048e-02; rX6_8_i[7]=-2.35872173847146253e-02; rX6_9_r[7]=-5.90275227573344718e-02; rX6_9_i[7]=-9.18902389442107226e-02; rX6_10_r[7]=-1.13504507883128769e-01; rX6_10_i[7]=-1.37872742395717507e-01; rX6_11_r[7]=-2.06293300874421381e-01; rX6_11_i[7]=-1.06681935716001333e-01; rX7_8_r[7]=-1.79643094755090431e-02; rX7_8_i[7]=-1.27958303887075520e-01; rX7_9_r[7]=-4.36234810796620465e-02; rX7_9_i[7]=-1.17466407937759920e-01; rX7_10_r[7]=-1.92163971969311453e-01; rX7_10_i[7]=-1.38648001280299693e-01; rX7_11_r[7]=-1.23792907121540730e-01; rX7_11_i[7]=-1.47509279190956299e-01; rX8_9_r[7]=-1.41760661580591141e-01; rX8_9_i[7]=-1.64264779613831374e-01; rX8_10_r[7]=-4.21271335565507818e-02; rX8_10_i[7]=-1.17727942692405871e-01; rX8_11_r[7]=-6.19251125318237283e-02; rX8_11_i[7]=-8.76194947186478279e-02; rX9_10_r[7]=-1.14956263547564899e-02; rX9_10_i[7]=-1.23312214908389575e-01; rX9_11_r[7]=-1.20809404524019406e-02; rX9_11_i[7]=-3.95650087997391278e-02; rX10_11_r[7]=9.47913894941290573e-03; rX10_11_i[7]=-6.47300423087603660e-02;
    qX_r[8]=9.35274412814506850e-01; qX_i[8]=2.03979476519086600e-01; rX0_1_r[8]=9.56720812240105176e-03; rX0_1_i[8]=1.30781352558356108e-02; rX0_2_r[8]=3.33077862511584194e-02; rX0_2_i[8]=3.31341373149011140e-03; rX0_3_r[8]=2.90622136051336029e-02; rX0_3_i[8]=-2.69181961738942446e-02; rX0_4_r[8]=4.66872456002892511e-02; rX0_4_i[8]=-6.53878344523463606e-02; rX0_5_r[8]=3.06010862882381482e-02; rX0_5_i[8]=-9.75349302574570060e-02; rX1_2_r[8]=3.07908659713327960e-02; rX1_2_i[8]=-1.89609445281810132e-02; rX1_3_r[8]=5.87306372337538379e-02; rX1_3_i[8]=-1.32549384176370664e-02; rX1_4_r[8]=5.14579842022797329e-02; rX1_4_i[8]=-1.09167851522335047e-01; rX1_5_r[8]=4.67298070890840855e-02; rX1_5_i[8]=-6.27103111922986955e-02; rX2_3_r[8]=4.01730862643681352e-02; rX2_3_i[8]=-7.60923348799654731e-02; rX2_4_r[8]=6.08040471508427688e-02; rX2_4_i[8]=-1.70865133935355143e-02; rX2_5_r[8]=3.46408514083137789e-02; rX2_5_i[8]=-4.54245200138073540e-02; rX3_4_r[8]=3.31094846917668259e-02; rX3_4_i[8]=-2.13248251316422686e-02; rX3_5_r[8]=3.18521325669668259e-02; rX3_5_i[8]=9.84713794857361956e-03; rX4_5_r[8]=1.18841780588125959e-02; rX4_5_i[8]=8.43807396797851758e-03; rX6_7_r[8]=1.06008081543797830e-02; rX6_7_i[8]=1.46030205968969255e-02; rX6_8_r[8]=2.89152257857687479e-02; rX6_8_i[8]=1.34952657228746050e-02; rX6_9_r[8]=3.64714296083533396e-02; rX6_9_i[8]=-4.54369340405910080e-02; rX6_10_r[8]=4.41917130332818778e-02; rX6_10_i[8]=-5.86548473806686455e-02; rX6_11_r[8]=3.27957865125093756e-02; rX6_11_i[8]=-1.00059525554926920e-01; rX7_8_r[8]=3.40488438666927198e-02; rX7_8_i[8]=-2.45732046637839284e-02; rX7_9_r[8]=5.73089587281085944e-02; rX7_9_i[8]=-1.13252140345027758e-02; rX7_10_r[8]=5.12872854959655067e-02; rX7_10_i[8]=-1.08873268388385458e-01; rX7_11_r[8]=4.79114187418734905e-02; rX7_11_i[8]=-6.39775818339416713e-02; rX8_9_r[8]=4.46283532941268504e-02; rX8_9_i[8]=-8.30870918995154500e-02; rX8_10_r[8]=5.75742620899556967e-02; rX8_10_i[8]=-1.06352250534350445e-02; rX8_11_r[8]=3.41354937572382194e-02; rX8_11_i[8]=-4.63923487767411158e-02; rX9_10_r[8]=3.23769360930813432e-02; rX9_10_i[8]=-2.13105860149351498e-02; rX9_11_r[8]=3.44622572720936562e-02; rX9_11_i[8]=1.69467384415527157e-03; rX10_11_r[8]=1.40811944163225199e-02; rX10_11_i[8]=8.65981379819166439e-03;
    qX_r[9]=9.21226716718089200e-01; qX_i[9]=2.34334112233758884e-01; rX0_1_r[9]=1.30076171146574701e-02; rX0_1_i[9]=-2.49443916879599839e-02; rX0_2_r[9]=5.08937371405428739e-03; rX0_2_i[9]=-4.69318618586423847e-02; rX0_3_r[9]=-1.19213630656628891e-02; rX0_3_i[9]=-6.43886282325580178e-02; rX0_4_r[9]=-4.80239872348519128e-02; rX0_4_i[9]=-9.00290595381846998e-02; rX0_5_r[9]=-8.15799916169760719e-02; rX0_5_i[9]=-7.63662727959766446e-02; rX1_2_r[9]=3.27613703883615492e-05; rX1_2_i[9]=-7.97793525632548850e-02; rX1_3_r[9]=-7.97112037913380936e-03; rX1_3_i[9]=-8.48113238913642542e-02; rX1_4_r[9]=-7.71897038462637797e-02; rX1_4_i[9]=-1.21599729952499125e-01; rX1_5_r[9]=-4.54281332844461080e-02; rX1_5_i[9]=-8.87283407276213271e-02; rX2_3_r[9]=-5.02427985848256028e-02; rX2_3_i[9]=-1.11110468561719106e-01; rX2_4_r[9]=-1.02265613797397556e-02; rX2_4_i[9]=-8.87869144236254210e-02; rX2_5_r[9]=-2.58319168845648726e-02; rX2_5_i[9]=-7.92502128801216288e-02; rX3_4_r[9]=-6.55612587844640882e-04; rX3_4_i[9]=-8.32623374814716460e-02; rX3_5_r[9]=1.03759923378428237e-02; rX3_5_i[9]=-4.21629298557017543e-02; rX4_5_r[9]=1.01325524250445477e-02; rX4_5_i[9]=-2.95200407764955944e-02; rX6_7_r[9]=1.52553133528182984e-02; rX6_7_i[9]=-2.51241758369691037e-02; rX6_8_r[9]=1.18483615933018347e-02; rX6_8_i[9]=-3.73802106192849398e-02; rX6_9_r[9]=-2.45444152035660217e-02; rX6_9_i[9]=-8.11031662658889263e-02; rX6_10_r[9]=-4.32781720289121402e-02; rX6_10_i[9]=-8.41450089879839658e-02; rX6_11_r[9]=-8.25137009199805732e-02; rX6_11_i[9]=-7.98501374830679900e-02; rX7_8_r[9]=-3.08692929087496168e-03; rX7_8_i[9]=-8.58492728482342510e-02; rX7_9_r[9]=-7.16424149265945664e-03; rX7_9_i[9]=-8.25217094389021077e-02; rX7_10_r[9]=-7.69480957384136854e-02; rX7_10_i[9]=-1.21193301675071086e-01; rX7_11_r[9]=-4.58078765043514607e-02; rX7_11_i[9]=-9.04814349247696492e-02; rX8_9_r[9]=-5.38973047421911211e-02; rX8_9_i[9]=-1.19133999884619701e-01; rX8_10_r[9]=-6.28195777511544873e-03; rX8_10_i[9]=-8.23397044911175907e-02; rX8_11_r[9]=-2.70595932454141194e-02; rX8_11_i[9]=-7.92339588187863791e-02; rX9_10_r[9]=-1.12624370197538654e-03; rX9_10_i[9]=-8.25111978367960158e-02; rX9_11_r[9]=4.35744084916353178e-03; rX9_11_i[9]=-4.87844156697188544e-02; rX10_11_r[9]=1.19146948297256527e-02; rX10_11_i[9]=-3.15428561041900465e-02;
    qX_r[10]=9.00496180660708578e-01; qX_i[10]=2.75373442084170972e-01; rX0_1_r[10]=7.66572285871977427e-02; rX0_1_i[10]=-1.70317448716239161e-01; rX0_2_r[10]=-3.34426806410268590e-02; rX0_2_i[10]=-1.48083866452714041e-01; rX0_3_r[10]=-8.29662878867705178e-02; rX0_3_i[10]=-1.06268998441713697e-01; rX0_4_r[10]=-2.77201283118981068e-01; rX0_4_i[10]=-1.82135161321063721e-01; rX0_5_r[10]=-4.73098465880442187e-01; rX0_5_i[10]=-1.27187818250609347e-01; rX1_2_r[10]=-1.09306757907754043e-02; rX1_2_i[10]=-2.40137814165450325e-01; rX1_3_r[10]=-9.85679833268542499e-02; rX1_3_i[10]=-2.78051048647067978e-01; rX1_4_r[10]=-4.90269431862297989e-01; rX1_4_i[10]=-2.09288745267039222e-01; rX1_5_r[10]=-2.64977240905815148e-01; rX1_5_i[10]=-1.86077946073246903e-01; rX2_3_r[10]=-2.96758376949974090e-01; rX2_3_i[10]=-2.97038928245775602e-01; rX2_4_r[10]=-1.16500886359071118e-01; rX2_4_i[10]=-2.85211117388216473e-01; rX2_5_r[10]=-1.68912561658787180e-01; rX2_5_i[10]=-1.14603817528483837e-01; rX3_4_r[10]=-2.21164398374740917e-02; rX3_4_i[10]=-2.50867969355861586e-01; rX3_5_r[10]=-2.71866194149465029e-03; rX3_5_i[10]=-1.48042902414286248e-01; rX4_5_r[10]=5.52861200549573523e-02; rX4_5_i[10]=-1.77333818317311098e-01; rX6_7_r[10]=8.47319547530633599e-02; rX6_7_i[10]=-1.78503992598382177e-01; rX6_8_r[10]=1.46017565782812254e-02; rX6_8_i[10]=-1.34902996754345500e-01; rX6_9_r[10]=-1.69073044429545516e-01; rX6_9_i[10]=-1.26248814258837466e-01; rX6_10_r[10]=-2.45721213725411891e-01; rX6_10_i[10]=-1.76102600761999128e-01; rX6_11_r[10]=-4.85540667261888714e-01; rX6_11_i[10]=-1.37168198582468731e-01; rX7_8_r[10]=-3.70866075153348934e-02; rX7_8_i[10]=-2.52418783527815771e-01; rX7_9_r[10]=-9.06985693536382365e-02; rX7_9_i[10]=-2.72375997900115630e-01; rX7_10_r[10]=-4.87547840985180392e-01; rX7_10_i[10]=-2.08370086459346904e-01; rX7_11_r[10]=-2.70354369970714548e-01; rX7_11_i[10]=-1.91220589388725826e-01; rX8_9_r[10]=-3.30245364365006067e-01; rX8_9_i[10]=-3.14999648611695382e-01; rX8_10_r[10]=-8.66213627265786379e-02; rX8_10_i[10]=-2.74378213436026919e-01; rX8_11_r[10]=-1.72900962497618826e-01; rX8_11_i[10]=-1.10470060662316349e-01; rX9_10_r[10]=-2.16560397870768501e-02; rX9_10_i[10]=-2.46286222672515237e-01; rX9_11_r[10]=-3.99994592458246256e-02; rX9_11_i[10]=-1.52068571954594250e-01; rX10_11_r[10]=5.67586093013967008e-02; rX10_11_i[10]=-1.91010020943794434e-01;
    qX_r[11]=9.10863751077656825e-01; qX_i[11]=2.96036579248001808e-01; rX0_1_r[11]=5.92681127639869409e-02; rX0_1_i[11]=-4.04580033619069551e-03; rX0_2_r[11]=7.56930011672893727e-02; rX0_2_i[11]=-3.62252259407327276e-02; rX0_3_r[11]=2.76575952549754298e-02; rX0_3_i[11]=-8.85128554588446304e-02; rX0_4_r[11]=-1.42574041368979318e-02; rX0_4_i[11]=-1.64840682958156043e-01; rX0_5_r[11]=-5.64160677460004631e-02; rX0_5_i[11]=-1.94223171727297611e-01; rX1_2_r[11]=6.53201309047565792e-02; rX1_2_i[11]=-9.26598857984503310e-02; rX1_3_r[11]=8.49663632140944536e-02; rX1_3_i[11]=-9.23001771175913782e-02; rX1_4_r[11]=-1.39217293670098746e-02; rX1_4_i[11]=-2.46786379667480599e-01; rX1_5_r[11]=-9.89522617787202963e-03; rX1_5_i[11]=-1.60903951021289487e-01; rX2_3_r[11]=3.16812727117745732e-02; rX2_3_i[11]=-1.90196545717723653e-01; rX2_4_r[11]=8.40237300436385282e-02; rX2_4_i[11]=-1.01369949794339373e-01; rX2_5_r[11]=1.21313760400182449e-02; rX2_5_i[11]=-1.25307361362710451e-01; rX3_4_r[11]=6.74822414288369088e-02; rX3_4_i[11]=-9.99121834946580384e-02; rX3_5_r[11]=8.25487211374902885e-02; rX3_5_i[11]=-2.37491279137419936e-02; rX4_5_r[11]=5.75623477773416353e-02; rX4_5_i[11]=-1.43694821988516984e-02; rX6_7_r[11]=6.47672411844843893e-02; rX6_7_i[11]=-2.81319790830475078e-03; rX6_8_r[11]=8.07774035099598359e-02; rX6_8_i[11]=-1.33745554529084675e-02; rX6_9_r[11]=1.71657071738636272e-02; rX6_9_i[11]=-1.28403054297015373e-01; rX6_10_r[11]=-9.85401924817461833e-03; rX6_10_i[11]=-1.50563076137681717e-01; rX6_11_r[11]=-5.49806984786691960e-02; rX6_11_i[11]=-2.01831336086065044e-01; rX7_8_r[11]=6.48286321618749134e-02; rX7_8_i[11]=-1.06383355280617889e-01; rX7_9_r[11]=8.40433591488289888e-02; rX7_9_i[11]=-8.77254190674929407e-02; rX7_10_r[11]=-1.34971593455010669e-02; rX7_10_i[11]=-2.45364912169424604e-01; rX7_11_r[11]=-8.76470210105101399e-03; rX7_11_i[11]=-1.64359376560812231e-01; rX8_9_r[11]=3.18595092639901642e-02; rX8_9_i[11]=-2.08380509134596020e-01; rX8_10_r[11]=8.59546261330726424e-02; rX8_10_i[11]=-8.65470305551266084e-02; rX8_11_r[11]=9.55038578225170590e-03; rX8_11_i[11]=-1.25898256968224931e-01; rX9_10_r[11]=6.56332812810047211e-02; rX9_10_i[11]=-9.84904561091314579e-02; rX9_11_r[11]=7.61144054083921218e-02; rX9_11_i[11]=-3.97494073380090102e-02; rX10_11_r[11]=6.38903374678541081e-02; rX10_11_i[11]=-1.72742703718916785e-02;
    qX_r[12]=9.11023972029190277e-01; qX_i[12]=3.06079920474533806e-01; rX0_1_r[12]=-3.35629487857394288e-03; rX0_1_i[12]=2.80110743658608108e-02; rX0_2_r[12]=2.13330596782277046e-02; rX0_2_i[12]=3.74350913674418584e-02; rX0_3_r[12]=4.41531829183900368e-02; rX0_3_i[12]=1.55595362292731670e-02; rX0_4_r[12]=8.89990223730034030e-02; rX0_4_i[12]=1.01476622843525953e-02; rX0_5_r[12]=1.06462865099522463e-01; rX0_5_i[12]=-2.02052010384691123e-02; rX1_2_r[12]=3.97141502034263696e-02; rX1_2_i[12]=3.47524010420229845e-02; rX1_3_r[12]=5.28459305019918224e-02; rX1_3_i[12]=5.28313863284914365e-02; rX1_4_r[12]=1.30601764145211463e-01; rX1_4_i[12]=-4.25256852825052489e-04; rX1_5_r[12]=8.66220388105857775e-02; rX1_5_i[12]=1.20377342085851834e-02; rX2_3_r[12]=9.37978271532058233e-02; rX2_3_i[12]=1.68693732085120791e-02; rX2_4_r[12]=5.75843248635685839e-02; rX2_4_i[12]=5.32269631414614697e-02; rX2_5_r[12]=6.43133176918923438e-02; rX2_5_i[12]=1.10199810706488096e-02; rX3_4_r[12]=4.32346017821102560e-02; rX3_4_i[12]=3.66100926078474775e-02; rX3_5_r[12]=1.43477060212940394e-02; rX3_5_i[12]=3.98033811864427975e-02; rX4_5_r[12]=2.05886657519610723e-03; rX4_5_i[12]=2.81230612465387178e-02; rX6_7_r[12]=-4.49165649917062856e-03; rX6_7_i[12]=3.08041329257599111e-02; rX6_8_r[12]=9.17369218698502187e-03; rX6_8_i[12]=3.78572763168612755e-02; rX6_9_r[12]=6.54626387644860197e-02; rX6_9_i[12]=1.39903027361871456e-02; rX6_10_r[12]=8.13111416547353388e-02; rX6_10_i[12]=1.10495475133856220e-02; rX6_11_r[12]=1.10253063495898362e-01; rX6_11_i[12]=-1.87105713268707931e-02; rX7_8_r[12]=4.67781817529043312e-02; rX7_8_i[12]=3.58614645535060977e-02; rX7_9_r[12]=5.06308817533536321e-02; rX7_9_i[12]=5.18540447460599310e-02; rX7_10_r[12]=1.29793350376131211e-01; rX7_10_i[12]=-3.14617525140767351e-04; rX7_11_r[12]=8.82731935006060842e-02; rX7_11_i[12]=1.29944950195905080e-02; rX8_9_r[12]=1.03118853775174588e-01; rX8_9_i[12]=1.87489190671881328e-02; rX8_10_r[12]=4.98386145209668910e-02; rX8_10_i[12]=5.27744462592523930e-02; rX8_11_r[12]=6.48262465843233299e-02; rX8_11_i[12]=9.74912738737812416e-03; rX9_10_r[12]=4.26518925914824779e-02; rX9_10_i[12]=3.54896460400816738e-02; rX9_11_r[12]=2.30535670995225886e-02; rX9_11_i[12]=3.80154632522035699e-02; rX10_11_r[12]=2.99117433816447481e-03; rX10_11_i[12]=3.17628914803476103e-02;
    qX_r[13]=8.66277642583553442e-01; qX_i[13]=3.42366508702016181e-01; rX0_1_r[13]=3.69127934872551133e-01; rX0_1_i[13]=-3.13954640472129953e-02; rX0_2_r[13]=1.91471677581664723e-01; rX0_2_i[13]=-1.73966537479823269e-01; rX0_3_r[13]=1.95581280438111016e-02; rX0_3_i[13]=-2.61212316002613132e-01; rX0_4_r[13]=-8.99100086972582091e-02; rX0_4_i[13]=-4.84234496784731017e-01; rX0_5_r[13]=-3.72178183040727306e-01; rX0_5_i[13]=-6.02794257589192695e-01; rX1_2_r[13]=3.24440483842511396e-01; rX1_2_i[13]=-2.72478216293776665e-01; rX1_3_r[13]=2.88033626885325522e-01; rX1_3_i[13]=-3.49057285460637634e-01; rX1_4_r[13]=-3.03308655732800136e-01; rX1_4_i[13]=-7.77284435003663843e-01; rX1_5_r[13]=-6.89836180595463089e-02; rX1_5_i[13]=-4.77447742039949219e-01; rX2_3_r[13]=8.49341037970006568e-02; rX2_3_i[13]=-5.83783282331070463e-01; rX2_4_r[13]=2.76678391913171395e-01; rX2_4_i[13]=-3.78100275788970097e-01; rX2_5_r[13]=-7.51929724628289942e-02; rX2_5_i[13]=-3.63204576694176495e-01; rX3_4_r[13]=3.27031305384762994e-01; rX3_4_i[13]=-2.98913646699201396e-01; rX3_5_r[13]=2.29934798557866693e-01; rX3_5_i[13]=-1.40831837903767743e-01; rX4_5_r[13]=3.52985910842454564e-01; rX4_5_i[13]=-6.26503107387624825e-02; rX6_7_r[13]=3.93215934521978561e-01; rX6_7_i[13]=-3.23281552117339610e-02; rX6_8_r[13]=2.31400740232918151e-01; rX6_8_i[13]=-1.03430547796581673e-01; rX6_9_r[13]=-5.70056675234549420e-02; rX6_9_i[13]=-3.79710577461034204e-01; rX6_10_r[13]=-5.98956334148847691e-02; rX6_10_i[13]=-4.42443475303762268e-01; rX6_11_r[13]=-3.73355398741216093e-01; rX6_11_i[13]=-6.30874143528031173e-01; rX7_8_r[13]=3.10938854571582324e-01; rX7_8_i[13]=-3.16976581008067804e-01; rX7_9_r[13]=2.87502904871501042e-01; rX7_9_i[13]=-3.35510902617444540e-01; rX7_10_r[13]=-2.99667070431660520e-01; rX7_10_i[13]=-7.70518395361201036e-01; rX7_11_r[13]=-6.68720097593343277e-02; rX7_11_i[13]=-4.88851560553297482e-01; rX8_9_r[13]=6.98596369858438537e-02; rX8_9_i[13]=-6.45669843044290315e-01; rX8_10_r[13]=2.96932888395325278e-01; rX8_10_i[13]=-3.31866092540871738e-01; rX8_11_r[13]=-8.56113543580013930e-02; rX8_11_i[13]=-3.60939751036420287e-01; rX9_10_r[13]=3.20340238188066007e-01; rX9_10_i[13]=-2.91373010833193780e-01; rX9_11_r[13]=1.90049793856325699e-01; rX9_11_i[13]=-1.83747760283977463e-01; rX10_11_r[13]=3.76943559286428698e-01; rX10_11_i[13]=-7.91281234031333824e-02;
    qX_r[14]=8.83088907156561187e-01; qX_i[14]=3.62912742693199009e-01; rX0_1_r[14]=-1.50298119322700256e-03; rX0_1_i[14]=3.94643997591014525e-02; rX0_2_r[14]=1.07915768277360886e-02; rX0_2_i[14]=2.96674161763865150e-02; rX0_3_r[14]=4.46662671853822676e-02; rX0_3_i[14]=2.20845868834775652e-02; rX0_4_r[14]=7.54605083057799525e-02; rX0_4_i[14]=8.32367580275050756e-03; rX0_5_r[14]=7.09448372851917697e-02; rX0_5_i[14]=-4.84470544939438891e-02; rX1_2_r[14]=4.53176026760064229e-02; rX1_2_i[14]=5.39715143392954025e-02; rX1_3_r[14]=3.76135739783773904e-02; rX1_3_i[14]=4.75793456593725655e-02; rX1_4_r[14]=1.00489087794842849e-01; rX1_4_i[14]=-2.61432132643789825e-02; rX1_5_r[14]=7.41196964404754050e-02; rX1_5_i[14]=1.07810549029675566e-02; rX2_3_r[14]=7.14877913302104095e-02; rX2_3_i[14]=1.14521830367932727e-02; rX2_4_r[14]=4.17923312944500774e-02; rX2_4_i[14]=4.70203625488672255e-02; rX2_5_r[14]=6.04246464763862207e-02; rX2_5_i[14]=1.29787637711274006e-02; rX3_4_r[14]=4.88356994550719140e-02; rX3_4_i[14]=5.51424060347616568e-02; rX3_5_r[14]=5.50855108650571967e-03; rX3_5_i[14]=3.36616705329262078e-02; rX4_5_r[14]=3.03683340553915007e-03; rX4_5_i[14]=3.83917661956703071e-02; rX6_7_r[14]=-1.86132898070431180e-03; rX6_7_i[14]=4.27496073774358484e-02; rX6_8_r[14]=3.81338440066766177e-04; rX6_8_i[14]=3.27315069931312791e-02; rX6_9_r[14]=6.22936313297490357e-02; rX6_9_i[14]=1.58441896771828392e-02; rX6_10_r[14]=6.91797018045465784e-02; rX6_10_i[14]=1.09250412510628354e-02; rX6_11_r[14]=7.47447173576526042e-02; rX6_11_i[14]=-4.78141475092349749e-02; rX7_8_r[14]=5.16166280183705181e-02; rX7_8_i[14]=5.36191185753982016e-02; rX7_9_r[14]=3.58044886050820424e-02; rX7_9_i[14]=4.69118719312319604e-02; rX7_10_r[14]=9.95010263987816806e-02; rX7_10_i[14]=-2.56997002792379650e-02; rX7_11_r[14]=7.56173746201442842e-02; rX7_11_i[14]=1.15122476128868209e-02; rX8_9_r[14]=8.01717554901417162e-02; rX8_9_i[14]=1.13173138933842302e-02; rX8_10_r[14]=3.51005010667416115e-02; rX8_10_i[14]=4.81775987948906276e-02; rX8_11_r[14]=6.03319952842618495e-02; rX8_11_i[14]=1.16212525225108509e-02; rX9_10_r[14]=4.79260185396295779e-02; rX9_10_i[14]=5.40670946230416630e-02; rX9_11_r[14]=1.21061463479509371e-02; rX9_11_i[14]=2.99375414290396352e-02; rX10_11_r[14]=4.78180411297923075e-03; rX10_11_i[14]=4.20910790770016793e-02;
    qX_r[15]=8.69606687581319537e-01; qX_i[15]=3.91537650506107560e-01; rX0_1_r[15]=1.02824330059712397e-02; rX0_1_i[15]=4.61988541508922927e-03; rX0_2_r[15]=3.20269444008514856e-02; rX0_2_i[15]=8.95402782095398864e-04; rX0_3_r[15]=2.48135048761994499e-02; rX0_3_i[15]=-4.89888180738080256e-02; rX0_4_r[15]=-4.42456014129120195e-03; rX0_4_i[15]=-4.82766852041867089e-02; rX0_5_r[15]=-2.30836342908053577e-03; rX0_5_i[15]=-8.91374985171995426e-02; rX1_2_r[15]=3.05640118805767663e-02; rX1_2_i[15]=-5.10799829925742410e-02; rX1_3_r[15]=2.43145278094785838e-02; rX1_3_i[15]=3.02067683813390074e-03; rX1_4_r[15]=3.75385391853181594e-02; rX1_4_i[15]=-1.28684672813342060e-01; rX1_5_r[15]=-2.69725392486009838e-03; rX1_5_i[15]=-4.64022102870573425e-02; rX2_3_r[15]=3.32238316680840765e-02; rX2_3_i[15]=-1.04798938467381739e-01; rX2_4_r[15]=2.53835768890997016e-02; rX2_4_i[15]=-5.52015920079486008e-04; rX2_5_r[15]=2.24747414091909618e-02; rX2_5_i[15]=-6.49006884100040149e-02; rX3_4_r[15]=3.29261206606885556e-02; rX3_4_i[15]=-5.35286648796761133e-02; rX3_5_r[15]=3.36569367571504102e-02; rX3_5_i[15]=6.60227982982976563e-03; rX4_5_r[15]=1.09829409675318117e-02; rX4_5_i[15]=6.24896549719438157e-04; rX6_7_r[15]=1.31360760074538466e-02; rX6_7_i[15]=6.17822865219759629e-03; rX6_8_r[15]=3.08638094832109286e-02; rX6_8_i[15]=1.05084988548372789e-02; rX6_9_r[15]=2.57685071406028067e-02; rX6_9_i[15]=-6.54625865053124478e-02; rX6_10_r[15]=-4.42580326247952668e-03; rX6_10_i[15]=-4.22682459307679240e-02; rX6_11_r[15]=-3.61050793884425125e-04; rX6_11_i[15]=-9.21159038748396303e-02; rX7_8_r[15]=3.25905233499812902e-02; rX7_8_i[15]=-5.63118984236441744e-02; rX7_9_r[15]=2.30451888550100119e-02; rX7_9_i[15]=4.06082609579712806e-03; rX7_10_r[15]=3.75837814209995374e-02; rX7_10_i[15]=-1.27517983871807405e-01; rX7_11_r[15]=-1.47629868514440044e-03; rX7_11_i[15]=-4.72521223964203277e-02; rX8_9_r[15]=3.63280300561778235e-02; rX8_9_i[15]=-1.12032042393499079e-01; rX8_10_r[15]=2.39082397487159065e-02; rX8_10_i[15]=5.24894014496290421e-03; rX8_11_r[15]=2.12117356080566734e-02; rX8_11_i[15]=-6.52188634499435704e-02; rX9_10_r[15]=3.15816247722357224e-02; rX9_10_i[15]=-5.31168906932709267e-02; rX9_11_r[15]=3.27228290084982457e-02; rX9_11_i[15]=9.93403182555311487e-05; rX10_11_r[15]=1.49819802988115716e-02; rX10_11_i[15]=5.51308607138840424e-04;
    qX_r[16]=8.36629166406719360e-01; qX_i[16]=4.06220196310882020e-01; rX0_1_r[16]=1.40847186554862530e-01; rX0_1_i[16]=3.03401723493516351e-01; rX0_2_r[16]=2.24385237911271490e-01; rX0_2_i[16]=7.20841269908845395e-02; rX0_3_r[16]=2.23928686257830634e-01; rX0_3_i[16]=-8.21817118573676536e-02; rX0_4_r[16]=2.65064073566649849e-01; rX0_4_i[16]=-2.12530482682626531e-01; rX0_5_r[16]=2.85671617463884808e-01; rX0_5_i[16]=-4.20626085495671764e-01; rX1_2_r[16]=3.19060568727079552e-01; rX1_2_i[16]=1.91162381223103833e-01; rX1_3_r[16]=3.37359795810183050e-01; rX1_3_i[16]=8.47943786652274878e-02; rX1_4_r[16]=4.82911148348654451e-01; rX1_4_i[16]=-4.24471721907012378e-01; rX1_5_r[16]=2.70253537366885177e-01; rX1_5_i[16]=-1.96326155018226034e-01; rX2_3_r[16]=4.61472680974944927e-01; rX2_3_i[16]=-3.71416328143832630e-02; rX2_4_r[16]=3.53200933492103464e-01; rX2_4_i[16]=6.89157798282714062e-02; rX2_5_r[16]=2.54314692421918565e-01; rX2_5_i[16]=-1.77810345494025746e-01; rX3_4_r[16]=3.39250149584375660e-01; rX3_4_i[16]=1.85803357626776411e-01; rX3_5_r[16]=2.17597863392355206e-01; rX3_5_i[16]=1.09189136623731600e-01; rX4_5_r[16]=1.55310846272374126e-01; rX4_5_i[16]=2.83779190352354660e-01; rX6_7_r[16]=1.51877444200704259e-01; rX6_7_i[16]=3.22435777123524669e-01; rX6_8_r[16]=1.90311991229415195e-01; rX6_8_i[16]=1.20919093451742010e-01; rX6_9_r[16]=2.74998348558755379e-01; rX6_9_i[16]=-1.69476329116726110e-01; rX6_10_r[16]=2.48366647009950980e-01; rX6_10_i[16]=-1.79469140792040377e-01; rX6_11_r[16]=3.05833382372657558e-01; rX6_11_i[16]=-4.30932559756905753e-01; rX7_8_r[16]=3.45059387786306515e-01; rX7_8_i[16]=1.69347201908358808e-01; rX7_9_r[16]=3.28781045678475548e-01; rX7_9_i[16]=8.56286149167541366e-02; rX7_10_r[16]=4.78334796090041259e-01; rX7_10_i[16]=-4.17197866530484796e-01; rX7_11_r[16]=2.78681246590551046e-01; rX7_11_i[16]=-1.96443585032140822e-01; rX8_9_r[16]=5.00180516086406013e-01; rX8_9_i[16]=-6.67268673427657832e-02; rX8_10_r[16]=3.29004549524487655e-01; rX8_10_i[16]=9.55027493523901566e-02; rX8_11_r[16]=2.47456946051017812e-01; rX8_11_i[16]=-1.83744432181276479e-01; rX9_10_r[16]=3.30029899526340986e-01; rX9_10_i[16]=1.83233707653225025e-01; rX9_11_r[16]=2.29077965764289321e-01; rX9_11_i[16]=7.02968824142759935e-02; rX10_11_r[16]=1.77902936666404110e-01; rX10_11_i[16]=2.97476297208639606e-01;
    qX_r[17]=8.39724196786649446e-01; qX_i[17]=4.46682523650987984e-01; rX0_1_r[17]=9.32593467923621862e-03; rX0_1_i[17]=3.26285158770995495e-02; rX0_2_r[17]=3.15955154183877596e-02; rX0_2_i[17]=1.72806460093853503e-02; rX0_3_r[17]=6.38286325257508003e-02; rX0_3_i[17]=2.12936982930957454e-02; rX0_4_r[17]=6.63662465166626192e-02; rX0_4_i[17]=-1.79212192337524154e-03; rX0_5_r[17]=4.17374687347116802e-02; rX0_5_i[17]=-7.34595511745995133e-02; rX1_2_r[17]=6.81520570204645348e-02; rX1_2_i[17]=5.23400299326532356e-02; rX1_3_r[17]=5.43307555547430446e-02; rX1_3_i[17]=3.09081236743763144e-02; rX1_4_r[17]=9.14433457724236481e-02; rX1_4_i[17]=-4.95035431632921408e-02; rX1_5_r[17]=6.64578276701092430e-02; rX1_5_i[17]=8.51147159311161500e-04; rX2_3_r[17]=7.30796650005205578e-02; rX2_3_i[17]=-6.70790909052632750e-03; rX2_4_r[17]=5.76368733421747728e-02; rX2_4_i[17]=2.96332879584186339e-02; rX2_5_r[17]=7.33878987213752443e-02; rX2_5_i[17]=9.15006534020331927e-03; rX3_4_r[17]=7.16382773006284390e-02; rX3_4_i[17]=5.28629671432900711e-02; rX3_5_r[17]=2.86418514496668587e-02; rX3_5_i[17]=2.23928027077580569e-02; rX4_5_r[17]=1.25233309660415116e-02; rX4_5_i[17]=3.07508333812254835e-02; rX6_7_r[17]=1.01520038776315644e-02; rX6_7_i[17]=3.64018898836552043e-02; rX6_8_r[17]=2.35998564954023292e-02; rX6_8_i[17]=2.24255028597797265e-02; rX6_9_r[17]=7.63640303733373882e-02; rX6_9_i[17]=1.16802380324782865e-02; rX6_10_r[17]=6.20455547325971454e-02; rX6_10_i[17]=2.03272420875242818e-03; rX6_11_r[17]=4.54819852660828874e-02; rX6_11_i[17]=-7.39035075646929940e-02; rX7_8_r[17]=7.34021499119777016e-02; rX7_8_i[17]=5.08010147810546153e-02; rX7_9_r[17]=5.30188535275244108e-02; rX7_9_i[17]=3.01559664952086477e-02; rX7_10_r[17]=9.02653212312357345e-02; rX7_10_i[17]=-4.83640277296852050e-02; rX7_11_r[17]=6.77611318598690116e-02; rX7_11_i[17]=1.57978671784586924e-03; rX8_9_r[17]=8.07971334992610701e-02; rX8_9_i[17]=-8.79843595342660878e-03; rX8_10_r[17]=5.24426104859197356e-02; rX8_10_i[17]=3.19147329281737058e-02; rX8_11_r[17]=7.25457136287682158e-02; rX8_11_i[17]=7.92795163674039557e-03; rX9_10_r[17]=7.01972965271390331e-02; rX9_10_i[17]=5.19145950577866722e-02; rX9_11_r[17]=3.22789861739607234e-02; rX9_11_i[17]=1.75848172156452751e-02; rX10_11_r[17]=1.54795413485039647e-02; rX10_11_i[17]=3.43550400661915972e-02;
    qX_r[18]=2.84241334622553965e-01; qX_i[18]=1.57126819874300105e-01; rX0_1_r[18]=-9.15621447742178463e-01; rX0_1_i[18]=-1.74085603697820307e-01; rX0_2_r[18]=-6.05275951777574095e-01; rX0_2_i[18]=2.22995883067860490e+00; rX0_3_r[18]=5.96351170261700814e-02; rX0_3_i[18]=1.94702727286614441e+00; rX0_4_r[18]=1.34812892294592079e+00; rX0_4_i[18]=-2.25879602814815073e+00; rX0_5_r[18]=1.93018050644320738e+00; rX0_5_i[18]=-3.74631437466045236e+00; rX1_2_r[18]=-6.66926402648662986e-01; rX1_2_i[18]=9.76080177540466942e-01; rX1_3_r[18]=-1.27151869155781749e-01; rX1_3_i[18]=1.56139722284567561e+00; rX1_4_r[18]=1.51898841825405984e+00; rX1_4_i[18]=-9.18424584982881376e-01; rX1_5_r[18]=1.25251831639763345e+00; rX1_5_i[18]=-1.99578623211636641e+00; rX2_3_r[18]=4.44157351776945652e-01; rX2_3_i[18]=-1.78770566344736737e+00; rX2_4_r[18]=-6.63111489428778733e-02; rX2_4_i[18]=1.50753271988782611e+00; rX2_5_r[18]=4.91124609582753391e-01; rX2_5_i[18]=1.05959135708881469e+00; rX3_4_r[18]=-6.62785877331635520e-01; rX3_4_i[18]=1.06396632870291596e+00; rX3_5_r[18]=-7.70288255481487716e-01; rX3_5_i[18]=2.56673314649017081e+00; rX4_5_r[18]=-8.23805849073795948e-01; rX4_5_i[18]=-3.14541120948704733e-01; rX6_7_r[18]=-9.98580103919009421e-01; rX6_7_i[18]=-9.40729187917893617e-02; rX6_8_r[18]=-7.82758335177700104e-01; rX6_8_i[18]=2.47794893890389289e+00; rX6_9_r[18]=4.17359465450505118e-01; rX6_9_i[18]=1.29606692313680649e+00; rX6_10_r[18]=1.20925272632773440e+00; rX6_10_i[18]=-2.01737854070852807e+00; rX6_11_r[18]=1.93255823856055509e+00; rX6_11_i[18]=-3.55358715368872691e+00; rX7_8_r[18]=-5.92384386915777550e-01; rX7_8_i[18]=9.22301078732392088e-01; rX7_9_r[18]=-1.56321233721095021e-01; rX7_9_i[18]=1.72053220399575180e+00; rX7_10_r[18]=1.52699107531717182e+00; rX7_10_i[18]=-1.11337419865917564e+00; rX7_11_r[18]=1.26578162929535365e+00; rX7_11_i[18]=-2.05072757998646082e+00; rX8_9_r[18]=5.18350545001250218e-01; rX8_9_i[18]=-1.63485518040015898e+00; rX8_10_r[18]=-1.73687136819721033e-01; rX8_10_i[18]=1.66956719463008785e+00; rX8_11_r[18]=5.33271224108613273e-01; rX8_11_i[18]=8.38820725247784171e-01; rX9_10_r[18]=-6.34825389498334558e-01; rX9_10_i[18]=9.71659382278243222e-01; rX9_11_r[18]=-5.66270199521807793e-01; rX9_11_i[18]=2.10365777487333316e+00; rX10_11_r[18]=-9.10067999278427631e-01; rX10_11_i[18]=-1.14546299117193190e-01;
    qX_r[19]=8.24231897851336104e-01; qX_i[19]=4.77206115727384583e-01; rX0_1_r[19]=2.48174225743433112e-02; rX0_1_i[19]=5.59640431211638617e-02; rX0_2_r[19]=6.22644651877316824e-02; rX0_2_i[19]=3.37130087610295753e-02; rX0_3_r[19]=6.59607090413912578e-02; rX0_3_i[19]=-1.07053439666535861e-02; rX0_4_r[19]=8.77824089684089634e-03; rX0_4_i[19]=-3.76474746304527388e-02; rX0_5_r[19]=2.04687581462405267e-02; rX0_5_i[19]=-8.32838549829342106e-02; rX1_2_r[19]=7.60912849118992457e-02; rX1_2_i[19]=2.57850384511379843e-02; rX1_3_r[19]=4.64548017282266565e-02; rX1_3_i[19]=4.01220707312355540e-02; rX1_4_r[19]=1.02827662040260392e-01; rX1_4_i[19]=-8.67243852692977657e-02; rX1_5_r[19]=1.16092888780329369e-02; rX1_5_i[19]=-3.51904634909120106e-02; rX2_3_r[19]=9.09184793779013872e-02; rX2_3_i[19]=-1.47674021695265376e-02; rX2_4_r[19]=4.86937330604850713e-02; rX2_4_i[19]=3.60104193351463084e-02; rX2_5_r[19]=6.40589937167543588e-02; rX2_5_i[19]=-3.14243614077983485e-02; rX3_4_r[19]=8.03457559783357228e-02; rX3_4_i[19]=2.32383774846450994e-02; rX3_5_r[19]=6.41602671314985135e-02; rX3_5_i[19]=4.15970792861860769e-02; rX4_5_r[19]=2.62583699351652926e-02; rX4_5_i[19]=5.13841206672940587e-02; rX6_7_r[19]=2.95822603999188333e-02; rX6_7_i[19]=5.93823920775765554e-02; rX6_8_r[19]=5.86341297636749775e-02; rX6_8_i[19]=4.62178681007300585e-02; rX6_9_r[19]=6.99417760614931133e-02; rX6_9_i[19]=-3.15747784890681171e-02; rX6_10_r[19]=7.92649098947722022e-03; rX6_10_i[19]=-2.99102400266282459e-02; rX6_11_r[19]=2.40073085337520233e-02; rX6_11_i[19]=-8.73426617025185453e-02; rX7_8_r[19]=8.02561070808304328e-02; rX7_8_i[19]=1.95884291270717291e-02; rX7_9_r[19]=4.43339474245607462e-02; rX7_9_i[19]=4.00622667257147375e-02; rX7_10_r[19]=1.02685326452473691e-01; rX7_10_i[19]=-8.40121369874367030e-02; rX7_11_r[19]=1.37257937483054142e-02; rX7_11_i[19]=-3.53018115762283105e-02; rX8_9_r[19]=9.72053432320438004e-02; rX8_9_i[19]=-2.40023928219509977e-02; rX8_10_r[19]=4.53475004426619269e-02; rX8_10_i[19]=4.28009594013754463e-02; rX8_11_r[19]=6.18879216952450475e-02; rX8_11_i[19]=-3.17829554351127530e-02; rX9_10_r[19]=7.77095263482509152e-02; rX9_10_i[19]=2.36193909958647696e-02; rX9_11_r[19]=6.31467870978139889e-02; rX9_11_i[19]=3.38164742369527552e-02; rX10_11_r[19]=3.31302877527217543e-02; rX10_11_i[19]=5.25775233184294227e-02;
    qX_r[20]=8.06479311642162133e-01; qX_i[20]=4.90422066925088829e-01; rX0_1_r[20]=-9.81184640382734008e-02; rX0_1_i[20]=1.33204425389885861e-01; rX0_2_r[20]=7.53983161883266251e-03; rX0_2_i[20]=1.26657118332411250e-01; rX0_3_r[20]=2.73841077169310158e-02; rX0_3_i[20]=6.73226846423387038e-02; rX0_4_r[20]=9.92892843931109520e-02; rX0_4_i[20]=3.61279256596500412e-02; rX0_5_r[20]=2.03935284794071192e-01; rX0_5_i[20]=-2.19183675086183360e-02; rX1_2_r[20]=-6.20197522978730292e-02; rX1_2_i[20]=1.68643093662118798e-01; rX1_3_r[20]=1.88612883009253024e-02; rX1_3_i[20]=1.61392834738010749e-01; rX1_4_r[20]=2.10042004352642836e-01; rX1_4_i[20]=6.68539641893952374e-02; rX1_5_r[20]=9.61431716978870671e-02; rX1_5_i[20]=4.33521892588035335e-02; rX2_3_r[20]=4.78027778896132002e-02; rX2_3_i[20]=1.45429199824338773e-01; rX2_4_r[20]=2.77239312631267221e-02; rX2_4_i[20]=1.63447919352670307e-01; rX2_5_r[20]=6.58299044420626728e-02; rX2_5_i[20]=5.19886207217277185e-02; rX3_4_r[20]=-5.50218224503904799e-02; rX3_4_i[20]=1.75764605272580532e-01; rX3_5_r[20]=-6.62613291066981719e-03; rX3_5_i[20]=1.34749694537235370e-01; rX4_5_r[20]=-8.88177491611265302e-02; rX4_5_i[20]=1.33331600070662137e-01; rX6_7_r[20]=-1.02787203009040914e-01; rX6_7_i[20]=1.44690667369670983e-01; rX6_8_r[20]=-1.82723818997328272e-02; rX6_8_i[20]=1.25944218699583776e-01; rX6_9_r[20]=6.90377342760026269e-02; rX6_9_i[20]=6.39614998017798281e-02; rX6_10_r[20]=8.41202389946617973e-02; rX6_10_i[20]=3.86075631680381365e-02; rX6_11_r[20]=2.13878233016138952e-01; rX6_11_i[20]=-1.70586452480756129e-02; rX7_8_r[20]=-4.82537542250191173e-02; rX7_8_i[20]=1.73652294538649804e-01; rX7_9_r[20]=1.85823346315528576e-02; rX7_9_i[20]=1.57318572188277300e-01; rX7_10_r[20]=2.04057219730005374e-01; rX7_10_i[20]=6.78563660653806466e-02; rX7_11_r[20]=9.69761178851497319e-02; rX7_11_i[20]=4.73820190932403018e-02; rX8_9_r[20]=6.87771114908179299e-02; rX8_9_i[20]=1.53125263377501541e-01; rX8_10_r[20]=1.33376355707720273e-02; rX8_10_i[20]=1.60463748901728542e-01; rX8_11_r[20]=6.52991450467762524e-02; rX8_11_i[20]=4.73219715019242773e-02; rX9_10_r[20]=-5.70919861334001771e-02; rX9_10_i[20]=1.70445724331450221e-01; rX9_11_r[20]=7.28588773049738958e-03; rX9_11_i[20]=1.28135384708384759e-01; rX10_11_r[20]=-8.79446753991269675e-02; rX10_11_i[20]=1.47819402247590465e-01;
    qX_r[21]=8.36560438354343017e-01; qX_i[21]=5.21917017848168241e-01; rX0_1_r[21]=-3.97526579148851098e-05; rX0_1_i[21]=-1.69512949762417014e-04; rX0_2_r[21]=-1.26235186264564577e-04; rX0_2_i[21]=-1.16697418701766574e-04; rX0_3_r[21]=-1.24153006467527742e-04; rX0_3_i[21]=1.11646548100745882e-06; rX0_4_r[21]=-1.49058064786561459e-04; rX0_4_i[21]=5.94836878156086268e-05; rX0_5_r[21]=-6.54928774316834922e-05; rX0_5_i[21]=2.85245402535983222e-04; rX1_2_r[21]=-1.54343868836712410e-04; rX1_2_i[21]=-1.19697777186595505e-04; rX1_3_r[21]=-1.88610549437105945e-04; rX1_3_i[21]=-1.68603098009217819e-04; rX1_4_r[21]=-1.96934350316288031e-04; rX1_4_i[21]=2.54117916334860739e-04; rX1_5_r[21]=-1.56145288011850212e-04; rX1_5_i[21]=5.04402180930765758e-05; rX2_3_r[21]=-1.32537960328263154e-04; rX2_3_i[21]=6.45903771578677929e-05; rX2_4_r[21]=-1.98754930839459292e-04; rX2_4_i[21]=-1.59698926065615171e-04; rX2_5_r[21]=-1.40199115134058080e-04; rX2_5_i[21]=6.02624559272602536e-05; rX3_4_r[21]=-1.69984696624291568e-04; rX3_4_i[21]=-1.16280229878835766e-04; rX3_5_r[21]=-1.24206340611601935e-04; rX3_5_i[21]=-1.40508374835596282e-04; rX4_5_r[21]=-4.85748525441356764e-05; rX4_5_i[21]=-1.58676166014595039e-04; rX6_7_r[21]=-5.19322601463342333e-05; rX6_7_i[21]=-1.85078909710731203e-04; rX6_8_r[21]=-1.00814135990048175e-04; rX6_8_i[21]=-1.48803889253810106e-04; rX6_9_r[21]=-1.59432507578098544e-04; rX6_9_i[21]=5.50400731633024986e-05; rX6_10_r[21]=-1.37552999856184759e-04; rX6_10_i[21]=3.85492547553270562e-05; rX6_11_r[21]=-7.94518398836704736e-05; rX6_11_i[21]=2.94000124138468430e-04; rX7_8_r[21]=-1.74582263677635095e-04; rX7_8_i[21]=-1.07026993125110701e-04; rX7_9_r[21]=-1.81262330455399495e-04; rX7_9_i[21]=-1.64120932928881114e-04; rX7_10_r[21]=-1.94335489307739145e-04; rX7_10_i[21]=2.44082903380946938e-04; rX7_11_r[21]=-1.62862254987698708e-04; rX7_11_i[21]=4.71711440464707551e-05; rX8_9_r[21]=-1.62681359390235748e-04; rX8_9_i[21]=8.45681739461875937e-05; rX8_10_r[21]=-1.80436386819651172e-04; rX8_10_i[21]=-1.74930044873945170e-04; rX8_11_r[21]=-1.33233828520996401e-04; rX8_11_i[21]=6.29877207501095503e-05; rX9_10_r[21]=-1.60692875074778087e-04; rX9_10_i[21]=-1.15656666678565277e-04; rX9_11_r[21]=-1.28972101747231095e-04; rX9_11_i[21]=-1.19484157663826083e-04; rX10_11_r[21]=-6.88952108304870443e-05; rX10_11_i[21]=-1.69796362801886595e-04;
    qX_r[22]=7.90591462371516451e-01; qX_i[22]=5.31596163201019656e-01; rX0_1_r[22]=-3.25255092701458304e-02; rX0_1_i[22]=1.01352951165863750e-02; rX0_2_r[22]=-1.60666956299299508e-02; rX0_2_i[22]=4.71048882684484225e-03; rX0_3_r[22]=2.31870727671488475e-02; rX0_3_i[22]=8.25455047570682401e-03; rX0_4_r[22]=2.20831398417120107e-02; rX0_4_i[22]=4.72077808010924922e-03; rX0_5_r[22]=1.46945096676194455e-02; rX0_5_i[22]=-4.42651578901828990e-02; rX1_2_r[22]=4.71862285571221507e-03; rX1_2_i[22]=2.11377281151069012e-02; rX1_3_r[22]=-1.64962558247979882e-02; rX1_3_i[22]=1.38610758971407910e-02; rX1_4_r[22]=3.37402005903937388e-02; rX1_4_i[22]=-3.15099117144897883e-02; rX1_5_r[22]=2.19486200664295791e-02; rX1_5_i[22]=6.72966351526798831e-03; rX2_3_r[22]=2.12703029418970582e-04; rX2_3_i[22]=-2.24962507568622939e-02; rX2_4_r[22]=-1.43531785814102631e-02; rX2_4_i[22]=1.38668204052542453e-02; rX2_5_r[22]=3.08905301538771951e-02; rX2_5_i[22]=2.27819883708393206e-03; rX3_4_r[22]=6.87066905030646151e-03; rX3_4_i[22]=2.25971562125539538e-02; rX3_5_r[22]=-1.88294516905532783e-02; rX3_5_i[22]=7.54497349997315398e-03; rX4_5_r[22]=-3.05016889032949379e-02; rX4_5_i[22]=9.63344194171419400e-03; rX6_7_r[22]=-3.29696219336311006e-02; rX6_7_i[22]=1.35446301980980104e-02; rX6_8_r[22]=-2.22437041889867147e-02; rX6_8_i[22]=5.85690307800862051e-03; rX6_9_r[22]=3.25422056537709864e-02; rX6_9_i[22]=5.26209947400351798e-03; rX6_10_r[22]=1.87645765178931674e-02; rX6_10_i[22]=6.12084372672371153e-03; rX6_11_r[22]=1.75306453632144456e-02; rX6_11_i[22]=-4.37810935713412869e-02; rX7_8_r[22]=8.17792169347555248e-03; rX7_8_i[22]=2.17456839381977435e-02; rX7_9_r[22]=-1.65034011870381428e-02; rX7_9_i[22]=1.26640587385146407e-02; rX7_10_r[22]=3.20743129440605734e-02; rX7_10_i[22]=-3.07082665706347388e-02; rX7_11_r[22]=2.22156454144947675e-02; rX7_11_i[22]=7.82175217543035900e-03; rX8_9_r[22]=5.64144452292946342e-03; rX8_9_i[22]=-2.17274305277861887e-02; rX8_10_r[22]=-1.77743557849455794e-02; rX8_10_i[22]=1.37763770830896890e-02; rX8_11_r[22]=3.03847915612302094e-02; rX8_11_i[22]=1.13254000633485237e-03; rX9_10_r[22]=5.92143682446169030e-03; rX9_10_i[22]=2.12444439177578437e-02; rX9_11_r[22]=-1.63454180049223442e-02; rX9_11_i[22]=5.16970692532693100e-03; rX10_11_r[22]=-2.93297375998905485e-02; rX10_11_i[22]=1.33663826510470735e-02;
    qX_r[23]=7.68989518975118469e-01; qX_i[23]=5.60106449496836412e-01; rX0_1_r[23]=-2.13182380770145577e-02; rX0_1_i[23]=3.53330513944968214e-02; rX0_2_r[23]=2.69641347732259146e-02; rX0_2_i[23]=3.30548599296823925e-02; rX0_3_r[23]=5.57943415637523893e-02; rX0_3_i[23]=-3.53879081052703437e-03; rX0_4_r[23]=2.10259771234266261e-03; rX0_4_i[23]=-1.83489608712895831e-02; rX0_5_r[23]=5.92885759312525157e-02; rX0_5_i[23]=-3.18258258016468690e-02; rX1_2_r[23]=3.22335665950413755e-02; rX1_2_i[23]=2.20872029299842183e-02; rX1_3_r[23]=-5.83298641948807629e-03; rX1_3_i[23]=3.29959963989357175e-02; rX1_4_r[23]=1.23517682904729573e-01; rX1_4_i[23]=-2.09342255236134728e-02; rX1_5_r[23]=3.01770876306539475e-03; rX1_5_i[23]=-1.57727992024097111e-02; rX2_3_r[23]=7.78742662137395097e-02; rX2_3_i[23]=1.24666860948018758e-02; rX2_4_r[23]=-3.32584002794351040e-03; rX2_4_i[23]=3.21713253679676986e-02; rX2_5_r[23]=6.21134964002656859e-02; rX2_5_i[23]=-1.41097042726763336e-02; rX3_4_r[23]=3.54858924522056876e-02; rX3_4_i[23]=2.31784675936749333e-02; rX3_5_r[23]=2.48888092915063447e-02; rX3_5_i[23]=3.76910477226215582e-02; rX4_5_r[23]=-1.93197168221927972e-02; rX4_5_i[23]=3.38673717095069812e-02; rX6_7_r[23]=-2.04595691253387363e-02; rX6_7_i[23]=4.01867104783210916e-02; rX6_8_r[23]=1.98577662481262511e-02; rX6_8_i[23]=3.67452996542585938e-02; rX6_9_r[23]=6.55446917194759671e-02; rX6_9_i[23]=-1.07802091888243474e-02; rX6_10_r[23]=-1.18454447525374613e-03; rX6_10_i[23]=-1.53493917996295956e-02; rX6_11_r[23]=6.32108225373533145e-02; rX6_11_i[23]=-3.25694074056485997e-02; rX7_8_r[23]=3.64786680247551065e-02; rX7_8_i[23]=2.16243883402363370e-02; rX7_9_r[23]=-6.02206317544349765e-03; rX7_9_i[23]=3.12131431803323728e-02; rX7_10_r[23]=1.21422883875418705e-01; rX7_10_i[23]=-1.89216144535933606e-02; rX7_11_r[23]=3.58755722094369813e-03; rX7_11_i[23]=-1.42872235693128746e-02; rX8_9_r[23]=8.46722698926793416e-02; rX8_9_i[23]=1.12133994194508063e-02; rX8_10_r[23]=-7.32567546715804513e-03; rX8_10_i[23]=3.32228582153961463e-02; rX8_11_r[23]=6.09296968744111600e-02; rX8_11_i[23]=-1.53430931107445163e-02; rX9_10_r[23]=3.35822904439907061e-02; rX9_10_i[23]=2.16565113290667979e-02; rX9_11_r[23]=2.64281924498610023e-02; rX9_11_i[23]=3.38276919505366841e-02; rX10_11_r[23]=-1.61275811705418222e-02; rX10_11_i[23]=3.83691902212682234e-02;
    qX_r[24]=7.54496311986977641e-01; qX_i[24]=5.82390300894014223e-01; rX0_1_r[24]=-1.76523740703464979e-02; rX0_1_i[24]=2.44705263278304358e-02; rX0_2_r[24]=2.31632924907981888e-02; rX0_2_i[24]=3.43437180789712138e-02; rX0_3_r[24]=1.95549450188918332e-02; rX0_3_i[24]=2.00865833509942457e-02; rX0_4_r[24]=2.98313801083181229e-02; rX0_4_i[24]=1.13579455825144754e-03; rX0_5_r[24]=6.49056571911450220e-02; rX0_5_i[24]=-1.78194216897767516e-02; rX1_2_r[24]=-2.80153346677804171e-03; rX1_2_i[24]=4.20327707832013064e-02; rX1_3_r[24]=2.79920723054632205e-02; rX1_3_i[24]=3.62830201197196292e-02; rX1_4_r[24]=7.56355121857842649e-02; rX1_4_i[24]=1.42928451268399745e-02; rX1_5_r[24]=2.94156197176002020e-02; rX1_5_i[24]=3.67088398832816215e-03; rX2_3_r[24]=3.35083339015832052e-02; rX2_3_i[24]=3.11042674647171342e-02; rX2_4_r[24]=3.02550035300174110e-02; rX2_4_i[24]=3.68819396754591564e-02; rX2_5_r[24]=2.92743513761980212e-02; rX2_5_i[24]=1.48494151405489556e-02; rX3_4_r[24]=-8.23298347356660881e-04; rX3_4_i[24]=4.45919593572082357e-02; rX3_5_r[24]=1.94536523567867548e-02; rX3_5_i[24]=3.68866612948725442e-02; rX4_5_r[24]=-1.54703502605438095e-02; rX4_5_i[24]=2.41887004221882952e-02; rX6_7_r[24]=-1.95735555702159017e-02; rX6_7_i[24]=2.89138742124755918e-02; rX6_8_r[24]=1.60421866049547390e-02; rX6_8_i[24]=3.34167735567139773e-02; rX6_9_r[24]=3.02108395585981675e-02; rX6_9_i[24]=1.93615521486328705e-02; rX6_10_r[24]=2.59958779588678433e-02; rX6_10_i[24]=1.80710455011570334e-03; rX6_11_r[24]=6.85166196574061720e-02; rX6_11_i[24]=-1.64692463259333115e-02; rX7_8_r[24]=4.74813475971894855e-04; rX7_8_i[24]=4.37129821911486360e-02; rX7_9_r[24]=2.91348312332427029e-02; rX7_9_i[24]=3.47012638025598966e-02; rX7_10_r[24]=7.26126685477479217e-02; rX7_10_i[24]=1.48292482887401947e-02; rX7_11_r[24]=2.88400365545351048e-02; rX7_11_i[24]=5.17009712964379593e-03; rX8_9_r[24]=3.92689976676037431e-02; rX8_9_i[24]=3.33184021967645669e-02; rX8_10_r[24]=2.69385799673389770e-02; rX8_10_i[24]=3.55798002724567186e-02; rX8_11_r[24]=2.89201030598852625e-02; rX8_11_i[24]=1.32738638387186712e-02; rX9_10_r[24]=-1.52590935927473734e-03; rX9_10_i[24]=4.21922481374785024e-02; rX9_11_r[24]=2.21372955105423215e-02; rX9_11_i[24]=3.45653182590427849e-02; rX10_11_r[24]=-1.53205141270300917e-02; rX10_11_i[24]=2.95801525056821890e-02;
    qX_r[25]=7.35882247909214304e-01; qX_i[25]=6.02982316840539156e-01; rX0_1_r[25]=-4.82509185972299637e-02; rX0_1_i[25]=-2.35980415574060104e-03; rX0_2_r[25]=-2.86444543557751070e-02; rX0_2_i[25]=1.50352808853283365e-02; rX0_3_r[25]=4.00430055735509494e-03; rX0_3_i[25]=4.54704541219408814e-02; rX0_4_r[25]=2.85483614345620820e-03; rX0_4_i[25]=2.60123593724629551e-02; rX0_5_r[25]=3.09392334599906949e-02; rX0_5_i[25]=-6.20014953849600155e-03; rX1_2_r[25]=-3.28583126419283028e-02; rX1_2_i[25]=4.62949531129165717e-02; rX1_3_r[25]=-4.15590340017426702e-02; rX1_3_i[25]=1.86973131528686623e-02; rX1_4_r[25]=2.91667056233285427e-02; rX1_4_i[25]=3.62400428704959740e-02; rX1_5_r[25]=1.57518695494395650e-03; rX1_5_i[25]=2.79238765945896937e-02; rX2_3_r[25]=-1.87515876739732974e-02; rX2_3_i[25]=2.08516161434455644e-02; rX2_4_r[25]=-4.02590358547477642e-02; rX2_4_i[25]=2.00292821820408432e-02; rX2_5_r[25]=1.31712704644454531e-02; rX2_5_i[25]=4.53557141672610506e-02; rX3_4_r[25]=-3.26175367200015262e-02; rX3_4_i[25]=4.91444545580251857e-02; rX3_5_r[25]=-3.23185809483104505e-02; rX3_5_i[25]=1.55775455004681807e-02; rX4_5_r[25]=-4.65451521856727474e-02; rX4_5_i[25]=-1.70989271708611723e-03; rX6_7_r[25]=-5.18327767148547211e-02; rX6_7_i[25]=2.34535244738265369e-04; rX6_8_r[25]=-3.31552878331097881e-02; rX6_8_i[25]=1.13773047863219637e-02; rX6_9_r[25]=1.18141746064174581e-02; rX6_9_i[25]=4.91521349562942661e-02; rX6_10_r[25]=-7.36679476478346862e-05; rX6_10_i[25]=2.50330790136671782e-02; rX6_11_r[25]=3.32503893158272654e-02; rX6_11_i[25]=-3.58528179758071421e-03; rX7_8_r[25]=-3.11992999258274076e-02; rX7_8_i[25]=4.87608279542326162e-02; rX7_9_r[25]=-3.96953851946446751e-02; rX7_9_i[25]=1.82779676830579704e-02; rX7_10_r[25]=2.64188039185079861e-02; rX7_10_i[25]=3.51274207593679361e-02; rX7_11_r[25]=2.80258550621571151e-04; rX7_11_i[25]=2.86135722148725125e-02; rX8_9_r[25]=-1.52987600547454545e-02; rX8_9_i[25]=2.47265547830483844e-02; rX8_10_r[25]=-4.17865085660716062e-02; rX8_10_i[25]=1.78681031005355692e-02; rX8_11_r[25]=1.35783421076654288e-02; rX8_11_i[25]=4.39917385104209996e-02; rX9_10_r[25]=-3.18842193602571558e-02; rX9_10_i[25]=4.69244882258861434e-02; rX9_11_r[25]=-2.96295125229407152e-02; rX9_11_i[25]=1.46077036545470846e-02; rX10_11_r[25]=-4.89321213348342665e-02; rX10_11_i[25]=2.48200293072171549e-03;
    qX_r[26]=7.10329793602442972e-01; qX_i[26]=6.32471908639721914e-01; rX0_1_r[26]=-1.49739927724187386e-02; rX0_1_i[26]=-1.43390949010028645e-03; rX0_2_r[26]=-2.59000531949145005e-03; rX0_2_i[26]=2.83720455290393664e-02; rX0_3_r[26]=1.29876209107232243e-02; rX0_3_i[26]=2.02348011784445683e-02; rX0_4_r[26]=-5.15068585771227654e-03; rX0_4_i[26]=-2.30387537364687700e-02; rX0_5_r[26]=4.68404091356786831e-02; rX0_5_i[26]=3.06014644671414177e-02; rX1_2_r[26]=-3.86730841425035957e-03; rX1_2_i[26]=1.49218550724304882e-02; rX1_3_r[26]=-2.30113857624299825e-02; rX1_3_i[26]=-2.44878580131386268e-03; rX1_4_r[26]=5.86728518631737458e-02; rX1_4_i[26]=6.66313689995502029e-02; rX1_5_r[26]=-5.77920011675916827e-03; rX1_5_i[26]=-2.11947822671441216e-02; rX2_3_r[26]=3.14862511210433488e-02; rX2_3_i[26]=5.34695337907182960e-02; rX2_4_r[26]=-2.20660587379922918e-02; rX2_4_i[26]=-1.80842850642402332e-03; rX2_5_r[26]=1.92914992433603980e-02; rX2_5_i[26]=1.87870879491455339e-02; rX3_4_r[26]=-3.59237427532760074e-03; rX3_4_i[26]=1.70540987791904901e-02; rX3_5_r[26]=-5.13205970216678437e-03; rX3_5_i[26]=2.94462425757508611e-02; rX4_5_r[26]=-1.37897560659882082e-02; rX4_5_i[26]=-1.23982485639091700e-03; rX6_7_r[26]=-1.76896951730317817e-02; rX6_7_i[26]=1.09434198854215306e-03; rX6_8_r[26]=-5.89016125039908307e-03; rX6_8_i[26]=2.62939504946083785e-02; rX6_9_r[26]=1.86668302726142807e-02; rX6_9_i[26]=2.17924198496202599e-02; rX6_10_r[26]=-7.16621733622139177e-03; rX6_10_i[26]=-2.32086527949353603e-02; rX6_11_r[26]=4.91882731727894054e-02; rX6_11_i[26]=3.23792909468850684e-02; rX7_8_r[26]=-2.45879067667717326e-03; rX7_8_i[26]=1.63879023975358161e-02; rX7_9_r[26]=-2.13380502036875225e-02; rX7_9_i[26]=-2.64336724200658034e-03; rX7_10_r[26]=5.61123765752842424e-02; rX7_10_i[26]=6.58768904915735254e-02; rX7_11_r[26]=-6.91300103184261296e-03; rX7_11_i[26]=-2.07642096600559253e-02; rX8_9_r[26]=3.46456746922832529e-02; rX8_9_i[26]=5.56160643047364026e-02; rX8_10_r[26]=-2.30363314755317183e-02; rX8_10_i[26]=-2.83911804887344160e-03; rX8_11_r[26]=1.94623347721476110e-02; rX8_11_i[26]=1.77414549059236454e-02; rX9_10_r[26]=-3.01181073845841613e-03; rX9_10_i[26]=1.51976286831022496e-02; rX9_11_r[26]=-3.61933705071389687e-03; rX9_11_i[26]=2.79700396249091474e-02; rX10_11_r[26]=-1.52630077528358304e-02; rX10_11_i[26]=2.33027935265905928e-03;
    qX_r[27]=6.93054223532868607e-01; qX_i[27]=6.59770920257495175e-01; rX0_1_r[27]=-8.34477848497041687e-03; rX0_1_i[27]=-1.70961807684524465e-02; rX0_2_r[27]=-7.65316747465019285e-04; rX0_2_i[27]=2.29376698474206961e-03; rX0_3_r[27]=-2.09518938811604424e-02; rX0_3_i[27]=-2.33480810443756175e-03; rX0_4_r[27]=-3.75431554706724636e-03; rX0_4_i[27]=-3.21002473424492497e-03; rX0_5_r[27]=1.70212131238442060e-02; rX0_5_i[27]=-1.70825396197584606e-04; rX1_2_r[27]=-3.12644163133638034e-02; rX1_2_i[27]=-1.57708832444250976e-02; rX1_3_r[27]=2.66305477670051270e-03; rX1_3_i[27]=-2.20924499842374165e-03; rX1_4_r[27]=-5.01733847595113233e-03; rX1_4_i[27]=3.93198571530928905e-04; rX1_5_r[27]=-4.66748958901654337e-03; rX1_5_i[27]=-2.34839926248214294e-03; rX2_3_r[27]=-1.43632385035072085e-02; rX2_3_i[27]=-1.98958760115430650e-02; rX2_4_r[27]=2.99830720447166440e-03; rX2_4_i[27]=-1.78723957458905031e-03; rX2_5_r[27]=-1.76563506590267059e-02; rX2_5_i[27]=-1.47051085129916610e-03; rX3_4_r[27]=-3.18547029945901936e-02; rX3_4_i[27]=-1.47367883913555875e-02; rX3_5_r[27]=-2.34857764405852756e-03; rX3_5_i[27]=2.18097894732266961e-03; rX4_5_r[27]=-7.88286978091110556e-03; rX4_5_i[27]=-1.67713625172137767e-02; rX6_7_r[27]=-1.06899202485888981e-02; rX6_7_i[27]=-1.66945691669107103e-02; rX6_8_r[27]=-1.62393894556273977e-03; rX6_8_i[27]=5.31205917865539955e-04; rX6_9_r[27]=-1.88293821476311213e-02; rX6_9_i[27]=-1.57477297079239298e-04; rX6_10_r[27]=-4.66262034102679634e-03; rX6_10_i[27]=-3.68106788625820799e-03; rX6_11_r[27]=1.77769097210808448e-02; rX6_11_i[27]=1.59770020875268405e-03; rX7_8_r[27]=-3.09667521167929227e-02; rX7_8_i[27]=-1.47751424858426558e-02; rX7_9_r[27]=3.56814412814068652e-03; rX7_9_i[27]=-1.58923823045862330e-03; rX7_10_r[27]=-6.14603048874352333e-03; rX7_10_i[27]=-1.02379264489606010e-03; rX7_11_r[27]=-5.37257150304366882e-03; rX7_11_i[27]=-2.65581926533113143e-03; rX8_9_r[27]=-1.31445037245627346e-02; rX8_9_i[27]=-1.80448935354375721e-02; rX8_10_r[27]=2.79234201652754773e-03; rX8_10_i[27]=-2.25427537081952225e-03; rX8_11_r[27]=-1.72686211401017510e-02; rX8_11_i[27]=-1.87011810590393453e-03; rX9_10_r[27]=-3.08356986119311324e-02; rX9_10_i[27]=-1.54062255658800572e-02; rX9_11_r[27]=-1.22204341880683440e-03; rX9_11_i[27]=1.59588457669732693e-03; rX10_11_r[27]=-9.80439134023861764e-03; rX10_11_i[27]=-1.54046037759720932e-02;
    qX_r[28]=6.66121816757405560e-01; qX_i[28]=6.95930961201561615e-01; rX0_1_r[28]=6.72543530192764270e-03; rX0_1_i[28]=4.02671743712101730e-03; rX0_2_r[28]=-5.43926486791740729e-03; rX0_2_i[28]=7.18752700513039348e-03; rX0_3_r[28]=1.33906385016220007e-02; rX0_3_i[28]=1.32618802578874598e-03; rX0_4_r[28]=1.69421500440607130e-02; rX0_4_i[28]=-1.16942730863480622e-02; rX0_5_r[28]=7.62806049888338673e-04; rX0_5_i[28]=1.45415413124364533e-02; rX1_2_r[28]=1.80052202099330455e-02; rX1_2_i[28]=4.10223367930142961e-03; rX1_3_r[28]=4.03559567886666633e-03; rX1_3_i[28]=-5.06445929174608768e-03; rX1_4_r[28]=3.95785087503069954e-03; rX1_4_i[28]=2.11339757101811215e-02; rX1_5_r[28]=1.61874584346512682e-02; rX1_5_i[28]=-1.10025431105364169e-02; rX2_3_r[28]=6.31696804480508679e-03; rX2_3_i[28]=2.07623458938690740e-02; rX2_4_r[28]=4.47690404786638477e-03; rX2_4_i[28]=-4.78777444757185963e-03; rX2_5_r[28]=1.56099210323230788e-02; rX2_5_i[28]=1.39148791253771668e-03; rX3_4_r[28]=1.76064335136836420e-02; rX3_4_i[28]=4.70667038392080014e-03; rX3_5_r[28]=-6.58485614003854330e-03; rX3_5_i[28]=7.20515651290867202e-03; rX4_5_r[28]=7.07639404907962205e-03; rX4_5_i[28]=4.04227859768513213e-03; rX6_7_r[28]=4.81814655235942354e-03; rX6_7_i[28]=4.11890202335152885e-03; rX6_8_r[28]=-6.11117674407863059e-03; rX6_8_i[28]=6.19025276160440566e-03; rX6_9_r[28]=1.48209087437501594e-02; rX6_9_i[28]=2.48647879404138589e-03; rX6_10_r[28]=1.61610104714754489e-02; rX6_10_i[28]=-1.18425358519763414e-02; rX6_11_r[28]=1.31391443654735492e-03; rX6_11_i[28]=1.60724094942622554e-02; rX7_8_r[28]=1.84143813364962688e-02; rX7_8_i[28]=4.79864756431835210e-03; rX7_9_r[28]=4.64107834115117229e-03; rX7_9_i[28]=-4.45476837313214802e-03; rX7_10_r[28]=3.28538366027279934e-03; rX7_10_i[28]=1.98527092829091818e-02; rX7_11_r[28]=1.57521196850817918e-02; rX7_11_i[28]=-1.13817258023091328e-02; rX8_9_r[28]=7.71934584775083900e-03; rX8_9_i[28]=2.23134478204083317e-02; rX8_10_r[28]=4.05268014341002465e-03; rX8_10_i[28]=-4.96052967799108166e-03; rX8_11_r[28]=1.57687111512653522e-02; rX8_11_i[28]=1.23910257397693777e-03; rX9_10_r[28]=1.84251193189429244e-02; rX9_10_i[28]=4.44598315854268390e-03; rX9_11_r[28]=-5.73211060190445456e-03; rX9_11_i[28]=6.39677246012123994e-03; rX10_11_r[28]=5.53702313012961744e-03; rX10_11_i[28]=5.04414703458112672e-03;
    qT_r[0]=6.02075224101094042e-01; qT_i[0]=0.00000000000000000e+00; rT0_6_r[0]=7.49384021719347260e-01; rT0_6_i[0]=0.00000000000000000e+00; rT1_7_r[0]=1.68041971969553811e-01; rT1_7_i[0]=0.00000000000000000e+00; rT2_8_r[0]=1.81055031315397991e-01; rT2_8_i[0]=0.00000000000000000e+00; rT3_9_r[0]=1.80056317845920216e-01; rT3_9_i[0]=0.00000000000000000e+00; rT4_10_r[0]=1.51568524479214845e-01; rT4_10_i[0]=0.00000000000000000e+00; rT5_11_r[0]=7.49167366956059566e-01; rT5_11_i[0]=0.00000000000000000e+00;
    qT_r[1]=9.54878864389772208e-01; qT_i[1]=0.00000000000000000e+00; rT0_6_r[1]=7.19962606256167263e-03; rT0_6_i[1]=0.00000000000000000e+00; rT1_7_r[1]=1.21155405328997410e-02; rT1_7_i[1]=0.00000000000000000e+00; rT2_8_r[1]=1.25635521889076018e-02; rT2_8_i[1]=0.00000000000000000e+00; rT3_9_r[1]=1.25734430232641390e-02; rT3_9_i[1]=0.00000000000000000e+00; rT4_10_r[1]=1.21799799364687138e-02; rT4_10_i[1]=0.00000000000000000e+00; rT5_11_r[1]=7.19788908861566934e-03; rT5_11_i[1]=0.00000000000000000e+00;
    qT_r[2]=9.48102373131483489e-01; qT_i[2]=5.78477457831954658e-02; rT0_6_r[2]=-1.23343154743715518e-03; rT0_6_i[2]=5.64476978385258701e-03; rT1_7_r[2]=2.06749999848572464e-03; rT1_7_i[2]=4.30883781386028498e-03; rT2_8_r[2]=2.69281121966511621e-03; rT2_8_i[2]=7.28039368330642925e-03; rT3_9_r[2]=2.72178801841358375e-03; rT3_9_i[2]=7.26104135993086569e-03; rT4_10_r[2]=2.23002964362514853e-03; rT4_10_i[2]=4.19733721799616603e-03; rT5_11_r[2]=-1.23705009098882342e-03; rT5_11_i[2]=5.64358516635232125e-03;
    qT_r[3]=9.48138155730994359e-01; qT_i[3]=1.06975649403948686e-01; rT0_6_r[3]=-5.80626582717682803e-04; rT0_6_i[3]=-9.18053674097806839e-03; rT1_7_r[3]=6.21397502193416114e-03; rT1_7_i[3]=-1.23323517074767335e-02; rT2_8_r[3]=3.17696647452585419e-03; rT2_8_i[3]=-1.02706404784362586e-02; rT3_9_r[3]=3.19928335922475739e-03; rT3_9_i[3]=-1.02805279309383605e-02; rT4_10_r[3]=6.32569594273791475e-03; rT4_10_i[3]=-1.23983740483778367e-02; rT5_11_r[3]=-5.82534553047012920e-04; rT5_11_i[3]=-9.18217222453583150e-03;
    qT_r[4]=9.42068523706486194e-01; qT_i[4]=1.84313234811538773e-01; rT0_6_r[4]=1.05698020661553383e-03; rT0_6_i[4]=-3.88669380534074969e-04; rT1_7_r[4]=6.08524486910117738e-05; rT1_7_i[4]=5.20270973319369306e-03; rT2_8_r[4]=-2.81085508758711390e-03; rT2_8_i[4]=5.21166692184834874e-03; rT3_9_r[4]=-2.82201834282184462e-03; rT3_9_i[4]=5.20041894585104598e-03; rT4_10_r[4]=-7.19702294667051625e-06; rT4_10_i[4]=5.16335342093310855e-03; rT5_11_r[4]=1.05610595862330780e-03; rT5_11_i[4]=-3.87027071238630845e-04;
    qT_r[5]=9.06115307195646369e-01; qT_i[5]=2.36005037886057534e-01; rT0_6_r[5]=-1.19219499546037080e-02; rT0_6_i[5]=1.22003033356031174e-02; rT1_7_r[5]=-5.03430160591802067e-02; rT1_7_i[5]=6.51855693849606038e-03; rT2_8_r[5]=-4.63168713379960573e-02; rT2_8_i[5]=4.14205891379923821e-04; rT3_9_r[5]=-4.63902670886513074e-02; rT3_9_i[5]=3.66014178075217342e-04; rT4_10_r[5]=-5.07687876861580636e-02; rT4_10_i[5]=6.44232619541897610e-03; rT5_11_r[5]=-1.19256534340896163e-02; rT5_11_i[5]=1.22111328546882728e-02;
    qT_r[6]=9.14544270612214771e-01; qT_i[6]=3.09108828646806832e-01; rT0_6_r[6]=-3.80825596743165841e-04; rT0_6_i[6]=9.08595419952217096e-04; rT1_7_r[6]=-2.59639281245000646e-03; rT1_7_i[6]=2.13921717265417449e-03; rT2_8_r[6]=-6.37073655596689719e-04; rT2_8_i[6]=1.10595241834362222e-03; rT3_9_r[6]=-6.47572502295737026e-04; rT3_9_i[6]=1.14006278541103358e-03; rT4_10_r[6]=-2.55742268895971930e-03; rT4_10_i[6]=2.29186032101507189e-03; rT5_11_r[6]=-3.74466528553702815e-04; rT5_11_i[6]=9.07736663111488053e-04;
    qT_r[7]=7.43046548673004570e-01; qT_i[7]=2.52862191750093168e-01; rT0_6_r[7]=-6.75065598468210237e-01; rT0_6_i[7]=-2.08242155768046805e-01; rT1_7_r[7]=-8.93412738291334968e-02; rT1_7_i[7]=-3.16903691810808075e-01; rT2_8_r[7]=-8.62430615950743190e-02; rT2_8_i[7]=-3.42561337223369233e-01; rT3_9_r[7]=-8.43136298568683967e-02; rT3_9_i[7]=-3.42420738106885114e-01; rT4_10_r[7]=-7.89858953991607188e-02; rT4_10_i[7]=-3.24513541099727465e-01; rT5_11_r[7]=-6.74966434524246095e-01; rT5_11_i[7]=-2.08556114467891435e-01;
    qT_r[8]=8.99227661317554050e-01; qT_i[8]=3.20756481452350084e-01; rT0_6_r[8]=-4.77266315359688859e-03; rT0_6_i[8]=3.04466198200104184e-03; rT1_7_r[8]=-1.80591594156132330e-02; rT1_7_i[8]=-3.58274278929875904e-03; rT2_8_r[8]=-1.41591243319877935e-02; rT2_8_i[8]=-3.39747911230859484e-04; rT3_9_r[8]=-1.42234744885768784e-02; rT3_9_i[8]=-3.86929225542701968e-04; rT4_10_r[8]=-1.84164922981543688e-02; rT4_10_i[8]=-3.60369387832232182e-03; rT5_11_r[8]=-4.77713946840388221e-03; rT5_11_i[8]=3.05896747343749331e-03;
    qT_r[9]=8.74845636646363278e-01; qT_i[9]=3.88435022884820846e-01; rT0_6_r[9]=-1.84997308344614906e-03; rT0_6_i[9]=1.48416384948936182e-03; rT1_7_r[9]=2.02440860554200809e-04; rT1_7_i[9]=5.80718078860577172e-04; rT2_8_r[9]=1.89043628711517246e-03; rT2_8_i[9]=7.02356033559802927e-03; rT3_9_r[9]=1.87344258543956869e-03; rT3_9_i[9]=7.03923858545689798e-03; rT4_10_r[9]=1.88274192937093053e-04; rT4_10_i[9]=6.76361596965722187e-04; rT5_11_r[9]=-1.84576256349818337e-03; rT5_11_i[9]=1.48720628319764332e-03;
    qT_r[10]=8.23434200225858670e-01; qT_i[10]=4.69396553372665337e-01; rT0_6_r[10]=8.51072577759867319e-03; rT0_6_i[10]=-3.44312667843662580e-04; rT1_7_r[10]=2.27999368634396044e-02; rT1_7_i[10]=-1.82170002779806842e-02; rT2_8_r[10]=3.13774072043171495e-02; rT2_8_i[10]=4.43911636206372265e-03; rT3_9_r[10]=3.14655015605887212e-02; rT3_9_i[10]=4.41151644099728804e-03; rT4_10_r[10]=2.29407119152951686e-02; rT4_10_i[10]=-1.85267077585512425e-02; rT5_11_r[10]=8.50166205420035959e-03; rT5_11_i[10]=-3.66907513658473045e-04;
    qT_r[11]=8.10254505229897060e-01; qT_i[11]=5.16220555168159123e-01; rT0_6_r[11]=4.91208369774130183e-04; rT0_6_i[11]=-2.91171157679112266e-03; rT1_7_r[11]=-6.70381762960377964e-03; rT1_7_i[11]=-5.64167298673059776e-03; rT2_8_r[11]=-1.58492740461228581e-03; rT2_8_i[11]=-3.53910786494194803e-03; rT3_9_r[11]=-1.55997455933010697e-03; rT3_9_i[11]=-3.60817142127836579e-03; rT4_10_r[11]=-6.82801092415079129e-03; rT4_10_i[11]=-5.83808655941974071e-03; rT5_11_r[11]=4.71270730670009068e-04; rT5_11_i[11]=-2.91909547885991398e-03;
    qT_r[12]=7.80246575515012641e-01; qT_i[12]=5.01479361300148585e-01; rT0_6_r[12]=9.49048972616943660e-03; rT0_6_i[12]=3.64582743890588465e-02; rT1_7_r[12]=7.71180916212999140e-02; rT1_7_i[12]=6.29546843225270436e-02; rT2_8_r[12]=1.42362919363903523e-02; rT2_8_i[12]=6.81321480263568646e-02; rT3_9_r[12]=1.42539741735080751e-02; rT3_9_i[12]=6.85997584113574171e-02; rT4_10_r[12]=7.84986762339247718e-02; rT4_10_i[12]=6.37817964896995188e-02; rT5_11_r[12]=9.61725853324264628e-03; rT5_11_i[12]=3.64555314518201154e-02;
    qT_r[13]=7.70331306711062536e-01; qT_i[13]=5.76986102320352190e-01; rT0_6_r[13]=7.52694096903609093e-04; rT0_6_i[13]=2.35367435649178666e-03; rT1_7_r[13]=9.78361750906221392e-05; rT1_7_i[13]=4.18867629176136215e-03; rT2_8_r[13]=9.74161955124537376e-04; rT2_8_i[13]=1.04979526398062063e-03; rT3_9_r[13]=9.58069232253547752e-04; rT3_9_i[13]=1.08284766440041452e-03; rT4_10_r[13]=1.57770714936339949e-04; rT4_10_i[13]=4.26667618628316994e-03; rT5_11_r[13]=7.60462066031034750e-04; rT5_11_i[13]=2.35738171732021492e-03;
    qT_r[14]=7.23560775176864679e-01; qT_i[14]=6.24802942775988801e-01; rT0_6_r[14]=3.41178742652077172e-03; rT0_6_i[14]=1.24272619690699287e-03; rT1_7_r[14]=5.69651327641789579e-03; rT1_7_i[14]=-4.20491176332120527e-03; rT2_8_r[14]=4.16285532889825935e-03; rT2_8_i[14]=6.04434522368996977e-03; rT3_9_r[14]=4.21704740206943398e-03; rT3_9_i[14]=6.11079354614237936e-03; rT4_10_r[14]=5.86776959702421316e-03; rT4_10_i[14]=-4.28961370998012098e-03; rT5_11_r[14]=3.43128115579776098e-03; rT5_11_i[14]=1.22204409933061257e-03;
    qT_r[15]=6.93307574626933820e-01; qT_i[15]=6.64657915157380597e-01; rT0_6_r[15]=-1.07763636000972590e-03; rT0_6_i[15]=-1.51559011659392292e-03; rT1_7_r[15]=1.26978976201222536e-03; rT1_7_i[15]=-3.26297362149244362e-03; rT2_8_r[15]=-3.81882312058621012e-03; rT2_8_i[15]=-4.47756229393985860e-03; rT3_9_r[15]=-3.78684961120437326e-03; rT3_9_i[15]=-4.37362679708406914e-03; rT4_10_r[15]=1.45519611996482818e-03; rT4_10_i[15]=-3.34600798197284052e-03; rT5_11_r[15]=-1.03999427154850290e-03; rT5_11_i[15]=-1.53034233662684236e-03;
    qT_r[16]=5.49466038880747853e-01; qT_i[16]=6.86051946958110448e-01; rT0_6_r[16]=-6.72649819246260994e-02; rT0_6_i[16]=-4.84703435254450823e-02; rT1_7_r[16]=-1.57733351741260464e-01; rT1_7_i[16]=2.44632812683250045e-03; rT2_8_r[16]=-6.55438761661930880e-02; rT2_8_i[16]=-9.81028205296625294e-03; rT3_9_r[16]=-6.61720895756339605e-02; rT3_9_i[16]=-9.25820828427572490e-03; rT4_10_r[16]=-1.54916915365323010e-01; rT4_10_i[16]=3.31764723020619434e-03; rT5_11_r[16]=-6.71044082775862777e-02; rT5_11_i[16]=-4.81729987064642984e-02;
    qF_r[0]=3.34637937581645450e-01; qF_i[0]=0.00000000000000000e+00; rF0_7_r[0]=3.27825615771179135e-01; rF0_7_i[0]=0.00000000000000000e+00; rF0_8_r[0]=-9.27759749729503008e-02; rF0_8_i[0]=0.00000000000000000e+00; rF0_9_r[0]=-3.01514200994926707e-01; rF0_9_i[0]=0.00000000000000000e+00; rF0_10_r[0]=-1.76053071739790845e-01; rF0_10_i[0]=0.00000000000000000e+00; rF0_11_r[0]=-3.22712844426709167e-01; rF0_11_i[0]=0.00000000000000000e+00; rF1_6_r[0]=2.52987420298217969e-01; rF1_6_i[0]=0.00000000000000000e+00; rF1_8_r[0]=3.91957410277789173e-02; rF1_8_i[0]=0.00000000000000000e+00; rF1_9_r[0]=9.86152404764997492e-02; rF1_9_i[0]=0.00000000000000000e+00; rF1_10_r[0]=-4.91471857651548050e-01; rF1_10_i[0]=0.00000000000000000e+00; rF1_11_r[0]=-1.91605437899537490e-01; rF1_11_i[0]=0.00000000000000000e+00; rF2_6_r[0]=-6.45042296912960167e-02; rF2_6_i[0]=0.00000000000000000e+00; rF2_7_r[0]=-1.97417490971880660e-02; rF2_7_i[0]=0.00000000000000000e+00; rF2_9_r[0]=-4.02080840175593757e-01; rF2_9_i[0]=0.00000000000000000e+00; rF2_10_r[0]=7.50237365945652795e-02; rF2_10_i[0]=0.00000000000000000e+00; rF2_11_r[0]=-3.73434468228434235e-01; rF2_11_i[0]=0.00000000000000000e+00; rF3_6_r[0]=-3.02337153034100303e-01; rF3_6_i[0]=0.00000000000000000e+00; rF3_7_r[0]=4.14197168628760160e-02; rF3_7_i[0]=0.00000000000000000e+00; rF3_8_r[0]=-2.14089630829458644e-01; rF3_8_i[0]=0.00000000000000000e+00; rF3_10_r[0]=-1.04597724344848111e-01; rF3_10_i[0]=0.00000000000000000e+00; rF3_11_r[0]=-4.57677364541971693e-02; rF3_11_i[0]=0.00000000000000000e+00; rF4_6_r[0]=-3.37943231143970513e-01; rF4_6_i[0]=0.00000000000000000e+00; rF4_7_r[0]=-4.88059792634318645e-01; rF4_7_i[0]=0.00000000000000000e+00; rF4_8_r[0]=4.74253429222831757e-02; rF4_8_i[0]=0.00000000000000000e+00; rF4_9_r[0]=3.29581299461980393e-02; rF4_9_i[0]=0.00000000000000000e+00; rF4_11_r[0]=4.26231395840918348e-01; rF4_11_i[0]=0.00000000000000000e+00; rF5_6_r[0]=-3.71431229410030039e-01; rF5_6_i[0]=0.00000000000000000e+00; rF5_7_r[0]=-2.36811971642163194e-01; rF5_7_i[0]=0.00000000000000000e+00; rF5_8_r[0]=-1.97713050704228122e-01; rF5_8_i[0]=0.00000000000000000e+00; rF5_9_r[0]=-1.83009750239698371e-02; rF5_9_i[0]=0.00000000000000000e+00; rF5_10_r[0]=3.98369801686746239e-01; rF5_10_i[0]=0.00000000000000000e+00;
    qF_r[1]=9.51983465534833484e-01; qF_i[1]=0.00000000000000000e+00; rF0_7_r[1]=-5.02963768708448652e-03; rF0_7_i[1]=0.00000000000000000e+00; rF0_8_r[1]=5.00060902868410071e-03; rF0_8_i[1]=0.00000000000000000e+00; rF0_9_r[1]=4.34905085031266157e-03; rF0_9_i[1]=0.00000000000000000e+00; rF0_10_r[1]=1.94527503966311285e-03; rF0_10_i[1]=0.00000000000000000e+00; rF0_11_r[1]=2.14227034389397573e-03; rF0_11_i[1]=0.00000000000000000e+00; rF1_6_r[1]=-4.95414661519780544e-03; rF1_6_i[1]=0.00000000000000000e+00; rF1_8_r[1]=-2.22307877615853487e-03; rF1_8_i[1]=0.00000000000000000e+00; rF1_9_r[1]=5.14018493692353518e-03; rF1_9_i[1]=0.00000000000000000e+00; rF1_10_r[1]=5.53911602679581921e-03; rF1_10_i[1]=0.00000000000000000e+00; rF1_11_r[1]=1.90257661072521628e-03; rF1_11_i[1]=0.00000000000000000e+00; rF2_6_r[1]=4.99703514525218825e-03; rF2_6_i[1]=0.00000000000000000e+00; rF2_7_r[1]=-2.07445498065514811e-03; rF2_7_i[1]=0.00000000000000000e+00; rF2_9_r[1]=-7.23631501202073955e-04; rF2_9_i[1]=0.00000000000000000e+00; rF2_10_r[1]=5.19961411020588345e-03; rF2_10_i[1]=0.00000000000000000e+00; rF2_11_r[1]=4.59587113825108123e-03; rF2_11_i[1]=0.00000000000000000e+00; rF3_6_r[1]=4.40549588530686313e-03; rF3_6_i[1]=0.00000000000000000e+00; rF3_7_r[1]=5.21590873774476459e-03; rF3_7_i[1]=0.00000000000000000e+00; rF3_8_r[1]=-9.31123181436062960e-04; rF3_8_i[1]=0.00000000000000000e+00; rF3_10_r[1]=-2.06969110664680447e-03; rF3_10_i[1]=0.00000000000000000e+00; rF3_11_r[1]=4.93997339366160880e-03; rF3_11_i[1]=0.00000000000000000e+00; rF4_6_r[1]=2.07465723208960463e-03; rF4_6_i[1]=0.00000000000000000e+00; rF4_7_r[1]=5.56913320933658407e-03; rF4_7_i[1]=0.00000000000000000e+00; rF4_8_r[1]=5.21036798055660340e-03; rF4_8_i[1]=0.00000000000000000e+00; rF4_9_r[1]=-2.22929647619645810e-03; rF4_9_i[1]=0.00000000000000000e+00; rF4_11_r[1]=-5.08867258329474305e-03; rF4_11_i[1]=0.00000000000000000e+00; rF5_6_r[1]=2.11589925002908302e-03; rF5_6_i[1]=0.00000000000000000e+00; rF5_7_r[1]=1.94888776356927666e-03; rF5_7_i[1]=0.00000000000000000e+00; rF5_8_r[1]=4.29595187944772049e-03; rF5_8_i[1]=0.00000000000000000e+00; rF5_9_r[1]=4.90170706879897167e-03; rF5_9_i[1]=0.00000000000000000e+00; rF5_10_r[1]=-5.04268499072833051e-03; rF5_10_i[1]=0.00000000000000000e+00;
    qF_r[2]=9.43752670329204513e-01; qF_i[2]=7.33426681915643613e-02; rF0_7_r[2]=1.17636289696114397e-02; rF0_7_i[2]=3.09950071822820460e-03; rF0_8_r[2]=4.01553142674939269e-04; rF0_8_i[2]=-1.45963254912641824e-02; rF0_9_r[2]=3.00630653760880539e-03; rF0_9_i[2]=-4.87270293236449488e-04; rF0_10_r[2]=1.01719220529290864e-02; rF0_10_i[2]=4.02948129392042241e-03; rF0_11_r[2]=1.10770087462656224e-03; rF0_11_i[2]=-7.89894121489681696e-03; rF1_6_r[2]=1.14019631028926070e-02; rF1_6_i[2]=2.62098379118761923e-03; rF1_8_r[2]=1.40819974653792791e-02; rF1_8_i[2]=6.98749518436676126e-03; rF1_9_r[2]=1.15078611801698056e-02; rF1_9_i[2]=-7.89170326629971310e-03; rF1_10_r[2]=1.65898342094590915e-03; rF1_10_i[2]=-7.94679873731952459e-03; rF1_11_r[2]=1.03349509103329174e-02; rF1_11_i[2]=4.32237018204153362e-03; rF2_6_r[2]=4.32309585570934702e-04; rF2_6_i[2]=-1.45332970885447658e-02; rF2_7_r[2]=1.35295433997273586e-02; rF2_7_i[2]=6.05908742712846921e-03; rF2_9_r[2]=1.13013301024691634e-02; rF2_9_i[2]=-2.38063896801878885e-03; rF2_10_r[2]=1.12584971873292694e-02; rF2_10_i[2]=-8.26144564638819044e-03; rF2_11_r[2]=2.01976352130249070e-03; rF2_11_i[2]=-2.08027907735655040e-03; rF3_6_r[2]=2.82802796787927704e-03; rF3_6_i[2]=-8.58308758236950775e-04; rF3_7_r[2]=1.11364649560575079e-02; rF3_7_i[2]=-8.35554239098762995e-03; rF3_8_r[2]=1.22554586034386674e-02; rF3_8_i[2]=-1.08743787326194552e-03; rF3_10_r[2]=1.34391400501440092e-02; rF3_10_i[2]=6.06798279372036242e-03; rF3_11_r[2]=6.94981301056495711e-04; rF3_11_i[2]=-1.41863651061284179e-02; rF4_6_r[2]=9.55294975159494929e-03; rF4_6_i[2]=3.25293803600262658e-03; rF4_7_r[2]=1.55600130145565406e-03; rF4_7_i[2]=-8.15668008868698953e-03; rF4_8_r[2]=1.11779697154007138e-02; rF4_8_i[2]=-8.32742915348498591e-03; rF4_9_r[2]=1.41196040189436583e-02; rF4_9_i[2]=7.03366476935773054e-03; rF4_11_r[2]=1.20840077525524725e-02; rF4_11_i[2]=3.43362491187675827e-03; rF5_6_r[2]=1.15745393832973479e-03; rF5_6_i[2]=-7.70923052117423579e-03; rF5_7_r[2]=1.01038701249112871e-02; rF5_7_i[2]=4.01032716922105747e-03; rF5_8_r[2]=3.29424271444510872e-03; rF5_8_i[2]=-1.94492362880066593e-04; rF5_9_r[2]=8.36611881047745086e-04; rF5_9_i[2]=-1.39913071412442937e-02; rF5_10_r[2]=1.18556205495198817e-02; rF5_10_i[2]=3.14655256362471715e-03;
    qF_r[3]=9.40403831256381495e-01; qF_i[3]=9.72768770195354959e-02; rF0_7_r[3]=-2.81294439039407283e-02; rF0_7_i[3]=1.16787723512124641e-02; rF0_8_r[3]=1.68602820407640040e-02; rF0_8_i[3]=-1.20728111734408664e-03; rF0_9_r[3]=-2.41588044376208266e-04; rF0_9_i[3]=-1.05334140808357717e-02; rF0_10_r[3]=-9.88036865925340929e-03; rF0_10_i[3]=4.15095939820449202e-03; rF0_11_r[3]=5.70673403814165366e-03; rF0_11_i[3]=-2.56889569310956960e-03; rF1_6_r[3]=-2.76051272607911562e-02; rF1_6_i[3]=1.11586260083023393e-02; rF1_8_r[3]=-3.31886224438953034e-02; rF1_8_i[3]=4.39786169319464001e-04; rF1_9_r[3]=4.30914475977959861e-03; rF1_9_i[3]=9.10367240856261271e-03; rF1_10_r[3]=6.98968876075789503e-03; rF1_10_i[3]=-1.30723540739821724e-02; rF1_11_r[3]=-1.02226930815436188e-02; rF1_11_i[3]=4.38500787924527534e-03; rF2_6_r[3]=1.67728905183358035e-02; rF2_6_i[3]=-1.17326140793584145e-03; rF2_7_r[3]=-3.21473343834694780e-02; rF2_7_i[3]=-3.63639013016738965e-04; rF2_9_r[3]=-2.38444925150762474e-02; rF2_9_i[3]=-4.18929219663354002e-03; rF2_10_r[3]=4.71837359308722830e-03; rF2_10_i[3]=8.74043906311176670e-03; rF2_11_r[3]=1.55993798822637460e-03; rF2_11_i[3]=-1.19585482821994386e-02; rF3_6_r[3]=1.89996322109150986e-04; rF3_6_i[3]=-1.07904623876726377e-02; rF3_7_r[3]=4.80840414265173988e-03; rF3_7_i[3]=8.56395394813888253e-03; rF3_8_r[3]=-2.52581551831815750e-02; rF3_8_i[3]=-2.81027152620402223e-03; rF3_10_r[3]=-3.21924133055600942e-02; rF3_10_i[3]=-4.96658054795237006e-04; rF3_11_r[3]=1.63970825160098255e-02; rF3_11_i[3]=-7.89161900982403948e-04; rF4_6_r[3]=-9.05324542850709582e-03; rF4_6_i[3]=3.25331320833050245e-03; rF4_7_r[3]=7.23857707218560336e-03; rF4_7_i[3]=-1.32187241421763448e-02; rF4_8_r[3]=4.78360165167022663e-03; rF4_8_i[3]=8.62566041586804860e-03; rF4_9_r[3]=-3.32422165907522715e-02; rF4_9_i[3]=4.93755684410419633e-04; rF4_11_r[3]=-2.84664301940775605e-02; rF4_11_i[3]=1.21454793352139059e-02; rF5_6_r[3]=5.47049403504333565e-03; rF5_6_i[3]=-2.49656981330576358e-03; rF5_7_r[3]=-9.87277856297701616e-03; rF5_7_i[3]=4.05696711990095448e-03; rF5_8_r[3]=-5.31276934964129352e-04; rF5_8_i[3]=-1.01137568675297215e-02; rF5_9_r[3]=1.62012817364616743e-02; rF5_9_i[3]=-5.75148213365951578e-04; rF5_10_r[3]=-2.81541616696960664e-02; rF5_10_i[3]=1.18136382467884347e-02;
    qF_r[4]=9.41027447092535052e-01; qF_i[4]=1.63780192373780636e-01; rF0_7_r[4]=-1.37508077246304133e-03; rF0_7_i[4]=-3.40607798656935527e-03; rF0_8_r[4]=-7.41586292210420512e-03; rF0_8_i[4]=-7.17652799036769089e-03; rF0_9_r[4]=-4.44067252689217106e-03; rF0_9_i[4]=-2.33548024342433930e-03; rF0_10_r[4]=1.51191578784894490e-03; rF0_10_i[4]=-1.99541523509667775e-03; rF0_11_r[4]=-4.83396253520139429e-03; rF0_11_i[4]=-5.88412756136076458e-03; rF1_6_r[4]=-1.62993376645827323e-03; rF1_6_i[4]=-3.50746626006496033e-03; rF1_8_r[4]=-3.49953071979889696e-03; rF1_8_i[4]=-3.51887008163075934e-03; rF1_9_r[4]=-2.81716690119128508e-03; rF1_9_i[4]=-7.97675046602436266e-03; rF1_10_r[4]=-8.81809643204163086e-03; rF1_10_i[4]=-7.26485372439149291e-03; rF1_11_r[4]=1.63888519909165383e-03; rF1_11_i[4]=-1.89544470103031565e-03; rF2_6_r[4]=-7.40102782844363673e-03; rF2_6_i[4]=-7.13273940838880620e-03; rF2_7_r[4]=-3.91510709959192078e-03; rF2_7_i[4]=-3.77195397999490313e-03; rF2_9_r[4]=-8.88840292325278336e-03; rF2_9_i[4]=-8.83105997830655604e-03; rF2_10_r[4]=-3.00314571775138614e-03; rF2_10_i[4]=-8.06389944627594960e-03; rF2_11_r[4]=-5.17772520355460394e-03; rF2_11_i[4]=-2.78277330935002270e-03; rF3_6_r[4]=-4.58048159876198180e-03; rF3_6_i[4]=-2.46539815848649362e-03; rF3_7_r[4]=-3.08417860650216612e-03; rF3_7_i[4]=-8.05701749671922096e-03; rF3_8_r[4]=-8.20702813420614435e-03; rF3_8_i[4]=-8.55889747304669143e-03; rF3_10_r[4]=-3.96347259551282482e-03; rF3_10_i[4]=-3.70619529458576531e-03; rF3_11_r[4]=-7.20682889702434996e-03; rF3_11_i[4]=-7.06758434354550890e-03; rF4_6_r[4]=1.07764024357608914e-03; rF4_6_i[4]=-2.12187362896313226e-03; rF4_7_r[4]=-8.89840355571912614e-03; rF4_7_i[4]=-7.34452571298151342e-03; rF4_8_r[4]=-3.05435589175988027e-03; rF4_8_i[4]=-8.06340219191214840e-03; rF4_9_r[4]=-3.47069222007548566e-03; rF4_9_i[4]=-3.50581511992340954e-03; rF4_11_r[4]=-1.15609603650002925e-03; rF4_11_i[4]=-3.38685294087753396e-03; rF5_6_r[4]=-4.78128020250484856e-03; rF5_6_i[4]=-5.79069967071017128e-03; rF5_7_r[4]=1.47868021756613548e-03; rF5_7_i[4]=-1.97397094009832148e-03; rF5_8_r[4]=-4.24696179562273832e-03; rF5_8_i[4]=-2.32714252087798954e-03; rF5_9_r[4]=-7.10118447746118688e-03; rF5_9_i[4]=-7.05133457922808068e-03; rF5_10_r[4]=-1.32264852607766326e-03; rF5_10_i[4]=-3.44118759655205435e-03;
    qF_r[5]=9.26619956682937174e-01; qF_i[5]=2.04485946797901219e-01; rF0_7_r[5]=2.75605584638873979e-03; rF0_7_i[5]=1.71210892348943634e-02; rF0_8_r[5]=1.35508796744388850e-03; rF0_8_i[5]=-1.03298143422227047e-02; rF0_9_r[5]=-1.42485604625441475e-02; rF0_9_i[5]=-2.62679190073650736e-03; rF0_10_r[5]=4.42548186187772565e-03; rF0_10_i[5]=7.43947596674893533e-03; rF0_11_r[5]=-5.10994396036263537e-03; rF0_11_i[5]=-6.04728255008332456e-03; rF1_6_r[5]=2.09255244841932610e-03; rF1_6_i[5]=1.71055508578714655e-02; rF1_8_r[5]=-1.35371486481175758e-02; rF1_8_i[5]=1.77517843718143845e-02; rF1_9_r[5]=1.40640929792102149e-02; rF1_9_i[5]=-1.32640284475182314e-03; rF1_10_r[5]=-1.85590081927730841e-02; rF1_10_i[5]=-1.09850699905115583e-02; rF1_11_r[5]=4.79538818862508542e-03; rF1_11_i[5]=7.58929692878105265e-03; rF2_6_r[5]=1.40393357638230951e-03; rF2_6_i[5]=-1.02142730477471078e-02; rF2_7_r[5]=-1.46800010847226263e-02; rF2_7_i[5]=1.74937423091737800e-02; rF2_9_r[5]=-2.06013821256035984e-02; rF2_9_i[5]=9.31884123982486268e-03; rF2_10_r[5]=1.35606115707067737e-02; rF2_10_i[5]=-1.37087931658968609e-03; rF2_11_r[5]=-1.62833375364808061e-02; rF2_11_i[5]=-3.09924447906876179e-03; rF3_6_r[5]=-1.46574818679689658e-02; rF3_6_i[5]=-2.84054625675212238e-03; rF3_7_r[5]=1.33698328590420960e-02; rF3_7_i[5]=-1.26807093398922282e-03; rF3_8_r[5]=-1.88175785231437000e-02; rF3_8_i[5]=9.35731465534173600e-03; rF3_10_r[5]=-1.47491253777277519e-02; rF3_10_i[5]=1.77334496839892178e-02; rF3_11_r[5]=1.91733681683390754e-03; rF3_11_i[5]=-1.02379177127238305e-02; rF4_6_r[5]=3.32183455645095656e-03; rF4_6_i[5]=7.55132800866450179e-03; rF4_7_r[5]=-1.87987386706103196e-02; rF4_7_i[5]=-1.11257704910060484e-02; rF4_8_r[5]=1.34424077401182288e-02; rF4_8_i[5]=-1.31688476278382042e-03; rF4_9_r[5]=-1.34564987679002719e-02; rF4_9_i[5]=1.77620674417523494e-02; rF4_11_r[5]=3.28649424281232628e-03; rF4_11_i[5]=1.69383157575132490e-02; rF5_6_r[5]=-4.91901981562144902e-03; rF5_6_i[5]=-5.83942329351751308e-03; rF5_7_r[5]=4.37327596546936530e-03; rF5_7_i[5]=7.53491886050164025e-03; rF5_8_r[5]=-1.37890662960160042e-02; rF5_8_i[5]=-2.81639028861180134e-03; rF5_9_r[5]=2.18120083582724108e-03; rF5_9_i[5]=-1.03177220521386212e-02; rF5_10_r[5]=2.84686064666476437e-03; rF5_10_i[5]=1.69583888696598628e-02;
    qF_r[6]=9.16075276901412439e-01; qF_i[6]=2.41767447735911967e-01; rF0_7_r[6]=-2.38047199853553193e-03; rF0_7_i[6]=2.10580331454124055e-03; rF0_8_r[6]=-1.72543407378080993e-02; rF0_8_i[6]=-8.54850627956521038e-03; rF0_9_r[6]=-1.78167805823589917e-02; rF0_9_i[6]=1.35732444604170447e-03; rF0_10_r[6]=-7.67385987939808831e-04; rF0_10_i[6]=6.16542913687114467e-03; rF0_11_r[6]=-1.12488995825993175e-02; rF0_11_i[6]=-1.16647151763300087e-02; rF1_6_r[6]=-3.08376712158073361e-03; rF1_6_i[6]=2.02469241408959749e-03; rF1_8_r[6]=-1.55183313741500805e-02; rF1_8_i[6]=5.62471958172263125e-03; rF1_9_r[6]=-8.04031295476279571e-03; rF1_9_i[6]=-2.78282617700806572e-03; rF1_10_r[6]=-2.60896018122625806e-02; rF1_10_i[6]=-1.26161291422156076e-02; rF1_11_r[6]=-3.90166782499817280e-04; rF1_11_i[6]=6.39230364285604639e-03; rF2_6_r[6]=-1.72394922008449990e-02; rF2_6_i[6]=-8.39378534104709938e-03; rF2_7_r[6]=-1.66958461124782180e-02; rF2_7_i[6]=5.20062227757302036e-03; rF2_9_r[6]=-2.66727343968766080e-02; rF2_9_i[6]=-8.54179283662971633e-03; rF2_10_r[6]=-8.58301974888506583e-03; rF2_10_i[6]=-2.88514284503700764e-03; rF2_11_r[6]=-1.99219038532180252e-02; rF2_11_i[6]=5.74761402441277373e-04; rF3_6_r[6]=-1.82112301807514330e-02; rF3_6_i[6]=1.05360328790543144e-03; rF3_7_r[6]=-8.81012674277210223e-03; rF3_7_i[6]=-2.77633210971315247e-03; rF3_8_r[6]=-2.47693756427931656e-02; rF3_8_i[6]=-8.32713678900274396e-03; rF3_10_r[6]=-1.68075475609330144e-02; rF3_10_i[6]=5.49631943347758493e-03; rF3_11_r[6]=-1.66694450460635087e-02; rF3_11_i[6]=-8.37544217692871330e-03; rF4_6_r[6]=-1.96454035720654936e-03; rF4_6_i[6]=6.20684860328970384e-03; rF4_7_r[6]=-2.63202797814200626e-02; rF4_7_i[6]=-1.28175715983056410e-02; rF4_8_r[6]=-8.71547447191218030e-03; rF4_8_i[6]=-2.82844264431791198e-03; rF4_9_r[6]=-1.54277204763482428e-02; rF4_9_i[6]=5.64683214883326349e-03; rF4_11_r[6]=-1.77868334977562262e-03; rF4_11_i[6]=1.92310561375745679e-03; rF5_6_r[6]=-1.10723685166368244e-02; rF5_6_i[6]=-1.13838714835543600e-02; rF5_7_r[6]=-8.24323739739552777e-04; rF5_7_i[6]=6.28234523565886650e-03; rF5_8_r[6]=-1.72949723260923949e-02; rF5_8_i[6]=1.15702441815036632e-03; rF5_9_r[6]=-1.63671791869189377e-02; rF5_9_i[6]=-8.46088691681729996e-03; rF5_10_r[6]=-2.26653798886820856e-03; rF5_10_i[6]=1.90171055560541501e-03;
    qF_r[7]=7.58919840292903713e-01; qF_i[7]=2.06691261462051051e-01; rF0_7_r[7]=-7.72349018198906556e-01; rF0_7_i[7]=-4.48816914674659173e-01; rF0_8_r[7]=2.51016764732335362e-01; rF0_8_i[7]=4.25027409213680096e-01; rF0_9_r[7]=8.00601954020156437e-01; rF0_9_i[7]=2.99285836474784572e-01; rF0_10_r[7]=1.70965612151086022e-01; rF0_10_i[7]=-1.12432296690967937e-01; rF0_11_r[7]=3.76673161461030803e-01; rF0_11_i[7]=1.85421658769624520e-01; rF1_6_r[7]=-7.26392545046739446e-01; rF1_6_i[7]=-4.51985170723258056e-01; rF1_8_r[7]=3.55484918223650734e-02; rF1_8_i[7]=-2.74506299801738629e-01; rF1_9_r[7]=-6.36778258524347829e-02; rF1_9_i[7]=1.95510982235595238e-01; rF1_10_r[7]=9.64342798241564436e-01; rF1_10_i[7]=5.03276985249795805e-01; rF1_11_r[7]=1.53527615140573420e-01; rF1_11_i[7]=-1.23374089203783441e-01; rF2_6_r[7]=2.54276209115936069e-01; rF2_6_i[7]=4.22253640622044402e-01; rF2_7_r[7]=1.04279148397994556e-01; rF2_7_i[7]=-2.63212321317986886e-01; rF2_9_r[7]=3.87940554693944617e-01; rF2_9_i[7]=-7.52288864433306032e-02; rF2_10_r[7]=-3.09321788303145058e-02; rF2_10_i[7]=1.99154505297049617e-01; rF2_11_r[7]=9.19320669742711538e-01; rF2_11_i[7]=3.25139429663305224e-01; rF3_6_r[7]=8.19136024263874107e-01; rF3_6_i[7]=3.10373982717830621e-01; rF3_7_r[7]=-1.27212306052022009e-02; rF3_7_i[7]=1.92518796054624824e-01; rF3_8_r[7]=2.64407976164806713e-01; rF3_8_i[7]=-6.88028583277011108e-02; rF3_10_r[7]=1.21903552808920887e-01; rF3_10_i[7]=-2.82155988167130001e-01; rF3_11_r[7]=2.17417224233945744e-01; rF3_11_i[7]=4.21487778565130589e-01; rF4_6_r[7]=2.55162688980465735e-01; rF4_6_i[7]=-1.27545015276447571e-01; rF4_7_r[7]=9.73594187167219460e-01; rF4_7_i[7]=5.11451841186565392e-01; rF4_8_r[7]=-1.97208142653588596e-02; rF4_8_i[7]=1.94117228203419007e-01; rF4_9_r[7]=3.11975541981039869e-02; rF4_9_i[7]=-2.76619757133181987e-01; rF4_11_r[7]=-8.19598881804517898e-01; rF4_11_i[7]=-4.33510391605942957e-01; rF5_6_r[7]=3.74563294021900584e-01; rF5_6_i[7]=1.69490082383077389e-01; rF5_7_r[7]=1.80328388028697217e-01; rF5_7_i[7]=-1.23534385744926534e-01; rF5_8_r[7]=7.57327784074130927e-01; rF5_8_i[7]=3.16289504482815842e-01; rF5_9_r[7]=1.92915410541271398e-01; rF5_9_i[7]=4.27313326454392017e-01; rF5_10_r[7]=-7.89047531955398229e-01; rF5_10_i[7]=-4.33227310404395938e-01;
    qF_r[8]=9.05518624454101584e-01; qF_i[8]=3.04910759231327710e-01; rF0_7_r[8]=6.64935007411738177e-04; rF0_7_i[8]=-2.55355893190072417e-03; rF0_8_r[8]=-3.58870122758191536e-04; rF0_8_i[8]=-9.88479036909645269e-04; rF0_9_r[8]=-3.43974364987873187e-04; rF0_9_i[8]=7.94457689773648244e-03; rF0_10_r[8]=4.72476970895672251e-03; rF0_10_i[8]=-1.74456041471118752e-03; rF0_11_r[8]=-2.24650864534300899e-03; rF0_11_i[8]=1.83343824049374271e-03; rF1_6_r[8]=1.15896080578864794e-03; rF1_6_i[8]=-2.24392004420926250e-03; rF1_8_r[8]=1.22514589637550786e-03; rF1_8_i[8]=6.55573986074391678e-03; rF1_9_r[8]=2.88407206891518617e-03; rF1_9_i[8]=-7.45327157133863962e-03; rF1_10_r[8]=-5.50308046477097045e-03; rF1_10_i[8]=8.45997718992101168e-03; rF1_11_r[8]=4.54097899130486999e-03; rF1_11_i[8]=-2.09073680734067884e-03; rF2_6_r[8]=-2.59767385420264600e-04; rF2_6_i[8]=-1.13453354838373194e-03; rF2_7_r[8]=1.91565542223561328e-03; rF2_7_i[8]=7.33488514973863921e-03; rF2_9_r[8]=-2.08506028124681893e-03; rF2_9_i[8]=8.65919636945371683e-03; rF2_10_r[8]=3.27281668444042795e-03; rF2_10_i[8]=-7.16646594195633532e-03; rF2_11_r[8]=8.98075034811844728e-04; rF2_11_i[8]=9.38522693448235606e-03; rF3_6_r[8]=-2.04410240311819411e-04; rF3_6_i[8]=8.35209167500408634e-03; rF3_7_r[8]=3.50553081893029920e-03; rF3_7_i[8]=-7.18469864544594560e-03; rF3_8_r[8]=-3.44307938573685211e-03; rF3_8_i[8]=7.81996856932232545e-03; rF3_10_r[8]=2.14230700227332604e-03; rF3_10_i[8]=7.09722687427839262e-03; rF3_11_r[8]=-7.17178143467683002e-04; rF3_11_i[8]=-1.35424332453483909e-03; rF4_6_r[8]=5.66181864870340772e-03; rF4_6_i[8]=-1.38304223441436977e-03; rF4_7_r[8]=-5.43181834410468543e-03; rF4_7_i[8]=8.72551230836693392e-03; rF4_8_r[8]=3.39691533686160710e-03; rF4_8_i[8]=-7.17501205436097376e-03; rF4_9_r[8]=1.15657555815872970e-03; rF4_9_i[8]=6.49236666756987900e-03; rF4_11_r[8]=1.08179104537670318e-04; rF4_11_i[8]=-2.58772788060749074e-03; rF5_6_r[8]=-2.25254244660747904e-03; rF5_6_i[8]=1.50454729730282143e-03; rF5_7_r[8]=4.80464355969960084e-03; rF5_7_i[8]=-1.84917321201904963e-03; rF5_8_r[8]=-8.39577914190290514e-04; rF5_8_i[8]=7.96089270195426621e-03; rF5_9_r[8]=-1.00558069129300966e-03; rF5_9_i[8]=-1.37348240034919572e-03; rF5_10_r[8]=4.93142310254381447e-04; rF5_10_i[8]=-2.38824494568335788e-03;
    qF_r[9]=8.86256133733940743e-01; qF_i[9]=3.13386500378648292e-01; rF0_7_r[9]=1.44096983296100548e-02; rF0_7_i[9]=9.24709501401377830e-03; rF0_8_r[9]=-2.59297506285241820e-02; rF0_8_i[9]=-5.49873370428838326e-03; rF0_9_r[9]=-3.85434749034322122e-02; rF0_9_i[9]=2.12612285468901513e-02; rF0_10_r[9]=3.13379799115948328e-03; rF0_10_i[9]=2.16398363636586405e-02; rF0_11_r[9]=-1.50207888387142996e-02; rF0_11_i[9]=-1.46551410400341132e-02; rF1_6_r[9]=1.28281666535006011e-02; rF1_6_i[9]=1.03672829219966824e-02; rF1_8_r[9]=-1.96348504115150743e-02; rF1_8_i[9]=3.34407446288096169e-02; rF1_9_r[9]=-8.01618240695960160e-04; rF1_9_i[9]=3.93315514982199663e-03; rF1_10_r[9]=-4.77367769615388432e-02; rF1_10_i[9]=-4.52940653501997942e-03; rF1_11_r[9]=4.42316229735909006e-03; rF1_11_i[9]=2.15712690949232434e-02; rF2_6_r[9]=-2.56746340004332593e-02; rF2_6_i[9]=-4.96799425510543666e-03; rF2_7_r[9]=-2.28829033434450220e-02; rF2_7_i[9]=3.44997751156579935e-02; rF2_9_r[9]=-3.55586739951909703e-02; rF2_9_i[9]=1.22546629068038572e-02; rF2_10_r[9]=-2.20961916617699698e-03; rF2_10_i[9]=4.73405409712217631e-03; rF2_11_r[9]=-4.45263081885812068e-02; rF2_11_i[9]=2.30839308535968415e-02; rF3_6_r[9]=-3.99251491809671233e-02; rF3_6_i[9]=2.11132217105089830e-02; rF3_7_r[9]=-2.47848900735878801e-03; rF3_7_i[9]=5.50298826245027364e-03; rF3_8_r[9]=-3.12152127940852515e-02; rF3_8_i[9]=9.17050723533382149e-03; rF3_10_r[9]=-2.24728072757952799e-02; rF3_10_i[9]=3.55735712873853915e-02; rF3_11_r[9]=-2.43622950513269799e-02; rF3_11_i[9]=-6.09300508428560136e-03; rF4_6_r[9]=7.95509294852851136e-04; rF4_6_i[9]=2.40930266699972556e-02; rF4_7_r[9]=-4.86170661872171658e-02; rF4_7_i[9]=-4.69584922923044039e-03; rF4_8_r[9]=-2.34136059900879592e-03; rF4_8_i[9]=5.14517735436617347e-03; rF4_9_r[9]=-1.93440079337004224e-02; rF4_9_i[9]=3.33276174941372696e-02; rF4_11_r[9]=1.52694868323454535e-02; rF4_11_i[9]=7.52168347231354281e-03; rF5_6_r[9]=-1.40219099321981441e-02; rF5_6_i[9]=-1.41808180972534774e-02; rF5_7_r[9]=3.36438644418432780e-03; rF5_7_i[9]=2.20616119442363992e-02; rF5_8_r[9]=-3.79292750242774188e-02; rF5_8_i[9]=1.96477365768900104e-02; rF5_9_r[9]=-2.39049872488256814e-02; rF5_9_i[9]=-6.98889193631139528e-03; rF5_10_r[9]=1.41220652028825125e-02; rF5_10_i[9]=8.43747806619227214e-03;
    qF_r[10]=8.75835185436592889e-01; qF_i[10]=3.91641961324084853e-01; rF0_7_r[10]=-2.42720183354023632e-03; rF0_7_i[10]=3.04847928821022846e-03; rF0_8_r[10]=4.76373600408955440e-03; rF0_8_i[10]=1.67047730491199308e-03; rF0_9_r[10]=7.23789314780386248e-03; rF0_9_i[10]=2.55814081386925843e-03; rF0_10_r[10]=3.17221925997316148e-03; rF0_10_i[10]=5.92017608143323264e-03; rF0_11_r[10]=3.82629385420378120e-04; rF0_11_i[10]=-2.55533850358423019e-03; rF1_6_r[10]=-2.07869164339464585e-03; rF1_6_i[10]=2.76140549396322686e-03; rF1_8_r[10]=3.42530984638007331e-03; rF1_8_i[10]=4.69210316988519574e-03; rF1_9_r[10]=3.31089797017388972e-03; rF1_9_i[10]=7.45574801348925474e-03; rF1_10_r[10]=4.75211945323382196e-03; rF1_10_i[10]=-2.44929760266441145e-03; rF1_11_r[10]=2.83181931906199792e-03; rF1_11_i[10]=5.92968356028958712e-03; rF2_6_r[10]=4.69415809742616472e-03; rF2_6_i[10]=1.47282845694769087e-03; rF2_7_r[10]=4.20422111354513354e-03; rF2_7_i[10]=4.44675576723849511e-03; rF2_9_r[10]=2.53444546973826280e-03; rF2_9_i[10]=-7.42831626334132999e-04; rF2_10_r[10]=3.65940256410742307e-03; rF2_10_i[10]=7.23015770844798959e-03; rF2_11_r[10]=8.70651816494482506e-03; rF2_11_i[10]=2.12152729318418592e-03; rF3_6_r[10]=7.58375671523548595e-03; rF3_6_i[10]=2.63381884501370182e-03; rF3_7_r[10]=3.69955142374224109e-03; rF3_7_i[10]=7.00490037901658168e-03; rF3_8_r[10]=1.54791393216340348e-03; rF3_8_i[10]=6.23538966228735130e-05; rF3_10_r[10]=4.04224110959791431e-03; rF3_10_i[10]=4.14758586665902717e-03; rF3_11_r[10]=4.38181656103926471e-03; rF3_11_i[10]=1.80836692111179865e-03; rF4_6_r[10]=3.65806761371355576e-03; rF4_6_i[10]=5.26968545282395680e-03; rF4_7_r[10]=4.98711070521173742e-03; rF4_7_i[10]=-2.38141509642253446e-03; rF4_8_r[10]=3.66350913654031347e-03; rF4_8_i[10]=7.12254902635693719e-03; rF4_9_r[10]=3.34143507938239716e-03; rF4_9_i[10]=4.72713457060209771e-03; rF4_11_r[10]=-2.57029569144517824e-03; rF4_11_i[10]=3.52840058518164241e-03; rF5_6_r[10]=9.00863206380471101e-05; rF5_6_i[10]=-2.69331026722013488e-03; rF5_7_r[10]=3.06842771450969651e-03; rF5_7_i[10]=5.82291407644252180e-03; rF5_8_r[10]=7.16773179488353063e-03; rF5_8_i[10]=3.00305138967958728e-03; rF5_9_r[10]=4.31099555331638032e-03; rF5_9_i[10]=2.07004842013328591e-03; rF5_10_r[10]=-2.28377772829339897e-03; rF5_10_i[10]=3.26473860358456611e-03;
    qF_r[11]=8.60146461374872051e-01; qF_i[11]=3.94913703426397700e-01; rF0_7_r[11]=7.56706889288558289e-03; rF0_7_i[11]=5.04671930876563271e-06; rF0_8_r[11]=-1.10002007589339815e-02; rF0_8_i[11]=4.18448272200132049e-03; rF0_9_r[11]=-2.12130451867161805e-02; rF0_9_i[11]=2.97979294124195541e-02; rF0_10_r[11]=-6.45309669842804214e-04; rF0_10_i[11]=4.49073302116311402e-03; rF0_11_r[11]=-2.53260151659954677e-03; rF0_11_i[11]=-1.52596385959210081e-03; rF1_6_r[11]=7.47160294659413981e-03; rF1_6_i[11]=1.32326117105495216e-03; rF1_8_r[11]=-1.14925669572874256e-02; rF1_8_i[11]=3.05833835880977983e-02; rF1_9_r[11]=-1.87727786688332825e-03; rF1_9_i[11]=-8.41099394988008807e-03; rF1_10_r[11]=-2.09369271827488102e-02; rF1_10_i[11]=2.22869531074583946e-02; rF1_11_r[11]=3.93281780526814721e-05; rF1_11_i[11]=3.77745207449103892e-03; rF2_6_r[11]=-1.04633688571737302e-02; rF2_6_i[11]=4.48584851500599419e-03; rF2_7_r[11]=-1.25525718147301187e-02; rF2_7_i[11]=3.26843283381266364e-02; rF2_9_r[11]=-1.21698672098114920e-02; rF2_9_i[11]=2.83500439092628925e-02; rF2_10_r[11]=-2.12961563821135883e-03; rF2_10_i[11]=-7.21537505409466928e-03; rF2_11_r[11]=-2.32925107225814380e-02; rF2_11_i[11]=3.37122101820374331e-02; rF3_6_r[11]=-2.20652755602141516e-02; rF3_6_i[11]=3.03340648867012376e-02; rF3_7_r[11]=-1.74188585579502630e-03; rF3_7_i[11]=-6.64797919353385218e-03; rF3_8_r[11]=-1.18615920663043238e-02; rF3_8_i[11]=2.46352996847040082e-02; rF3_10_r[11]=-1.15785215568297590e-02; rF3_10_i[11]=3.29898985528925548e-02; rF3_11_r[11]=-1.05104706503679826e-02; rF3_11_i[11]=3.12066771829600225e-03; rF4_6_r[11]=-2.50991145210696220e-04; rF4_6_i[11]=6.85983830410190169e-03; rF4_7_r[11]=-2.15591246944603632e-02; rF4_7_i[11]=2.26133646199317417e-02; rF4_8_r[11]=-1.90000980776848733e-03; rF4_8_i[11]=-6.97769626078374033e-03; rF4_9_r[11]=-1.13832957160124974e-02; rF4_9_i[11]=3.03378004893753023e-02; rF4_11_r[11]=6.84217074890769092e-03; rF4_11_i[11]=-1.31148453855412005e-03; rF5_6_r[11]=-1.62999605264459451e-03; rF5_6_i[11]=-1.82804325238746651e-03; rF5_7_r[11]=-2.02418059061172618e-04; rF5_7_i[11]=4.47913477707178719e-03; rF5_8_r[11]=-2.20241783321553086e-02; rF5_8_i[11]=2.87035979456310153e-02; rF5_9_r[11]=-1.09214808432566250e-02; rF5_9_i[11]=2.40734329525898929e-03; rF5_10_r[11]=6.78965461696195288e-03; rF5_10_i[11]=-1.64088241887477664e-04;
    qF_r[12]=8.34946927680554674e-01; qF_i[12]=4.63885360196430174e-01; rF0_7_r[12]=-3.72303879422595553e-05; rF0_7_i[12]=1.89110758604027788e-03; rF0_8_r[12]=1.06708664656729475e-02; rF0_8_i[12]=3.30733079286376838e-03; rF0_9_r[12]=8.82224658551086782e-03; rF0_9_i[12]=9.75449141859013533e-03; rF0_10_r[12]=-2.92573529687080534e-03; rF0_10_i[12]=7.66850757729324508e-03; rF0_11_r[12]=8.87379554522823438e-03; rF0_11_i[12]=-4.36497388588320476e-03; rF1_6_r[12]=3.08535001068561228e-04; rF1_6_i[12]=1.72567323642945180e-03; rF1_8_r[12]=4.59416501467511604e-03; rF1_8_i[12]=1.06067470897903190e-02; rF1_9_r[12]=2.56042129767870483e-03; rF1_9_i[12]=7.77928365089775378e-03; rF1_10_r[12]=1.77664639863484991e-02; rF1_10_i[12]=2.05048759337820956e-03; rF1_11_r[12]=-3.22623305815691961e-03; rF1_11_i[12]=7.55845178741769257e-03; rF2_6_r[12]=1.07103125356094054e-02; rF2_6_i[12]=3.05288788884412613e-03; rF2_7_r[12]=5.27607206689061341e-03; rF2_7_i[12]=1.06371022657798346e-02; rF2_9_r[12]=1.49177782881989539e-02; rF2_9_i[12]=3.36519080422910746e-03; rF2_10_r[12]=2.93937472969160035e-03; rF2_10_i[12]=7.66779162510993709e-03; rF2_11_r[12]=1.01522091166113583e-02; rF2_11_i[12]=9.83080578996931714e-03; rF3_6_r[12]=9.06106372665525274e-03; rF3_6_i[12]=9.95454263288089031e-03; rF3_7_r[12]=3.04713847784525817e-03; rF3_7_i[12]=7.45091402145418424e-03; rF3_8_r[12]=1.39033187250102684e-02; rF3_8_i[12]=3.81388122976467287e-03; rF3_10_r[12]=5.19753181700719803e-03; rF3_10_i[12]=1.02827070285164621e-02; rF3_11_r[12]=1.03161199676066479e-02; rF3_11_i[12]=3.29735098790163474e-03; rF4_6_r[12]=-2.37683223019434509e-03; rF4_6_i[12]=7.19529353278198450e-03; rF4_7_r[12]=1.79395235665992525e-02; rF4_7_i[12]=2.21232322762943221e-03; rF4_8_r[12]=2.95138367996209241e-03; rF4_8_i[12]=7.55658520322541501e-03; rF4_9_r[12]=4.49322156226841102e-03; rF4_9_i[12]=1.06034345275631582e-02; rF4_11_r[12]=-2.76629178966995544e-04; rF4_11_i[12]=2.32281593352302385e-03; rF5_6_r[12]=8.64252863476281177e-03; rF5_6_i[12]=-4.60660474177235213e-03; rF5_7_r[12]=-3.03392038042265850e-03; rF5_7_i[12]=7.53967897149063204e-03; rF5_8_r[12]=8.67234408286346806e-03; rF5_8_i[12]=1.01862205476731370e-02; rF5_9_r[12]=1.01927825360188240e-02; rF5_9_i[12]=3.55785767170086918e-03; rF5_10_r[12]=7.35562957372336507e-05; rF5_10_i[12]=2.16612002197949689e-03;
    qF_r[13]=8.16787690070938210e-01; qF_i[13]=4.86079503052900208e-01; rF0_7_r[13]=1.66054034940908506e-03; rF0_7_i[13]=-3.09328567551552143e-03; rF0_8_r[13]=3.00867000370291012e-03; rF0_8_i[13]=3.11762582914842587e-03; rF0_9_r[13]=-1.45830204059811848e-03; rF0_9_i[13]=1.70461791395053255e-02; rF0_10_r[13]=1.06819695367690068e-03; rF0_10_i[13]=-5.49863702064369315e-03; rF0_11_r[13]=-1.01015088398417603e-03; rF0_11_i[13]=4.79104084785699370e-03; rF1_6_r[13]=2.22632091804823721e-03; rF1_6_i[13]=-2.86079725113739733e-03; rF1_8_r[13]=-1.59291602918492682e-04; rF1_8_i[13]=1.39119006799689610e-02; rF1_9_r[13]=2.59997116161449432e-03; rF1_9_i[13]=-1.07607610368702037e-02; rF1_10_r[13]=-4.42556419744387190e-03; rF1_10_i[13]=2.28087235069008160e-02; rF1_11_r[13]=8.96860663954954576e-04; rF1_11_i[13]=-5.99458246938106270e-03; rF2_6_r[13]=3.42018458842738944e-03; rF2_6_i[13]=2.89959210861784160e-03; rF2_7_r[13]=4.90488191289059974e-04; rF2_7_i[13]=1.47624526980695836e-02; rF2_9_r[13]=-8.04245275685150363e-04; rF2_9_i[13]=2.01890957679085672e-02; rF2_10_r[13]=3.16059411921724509e-03; rF2_10_i[13]=-1.04061996936092790e-02; rF2_11_r[13]=-1.86616853284514786e-04; rF2_11_i[13]=1.87531670516464175e-02; rF3_6_r[13]=-1.48552234005219514e-03; rF3_6_i[13]=1.75405189052576307e-02; rF3_7_r[13]=3.55749899525314517e-03; rF3_7_i[13]=-1.04989656571828991e-02; rF3_8_r[13]=-2.42163314722217311e-03; rF3_8_i[13]=1.94392616338608243e-02; rF3_10_r[13]=8.67656959500313907e-04; rF3_10_i[13]=1.42652919865682397e-02; rF3_11_r[13]=2.66829772162508524e-03; rF3_11_i[13]=2.66338794365184126e-03; rF4_6_r[13]=2.23679029351514730e-03; rF4_6_i[13]=-5.35224748289608605e-03; rF4_7_r[13]=-4.46772449853020167e-03; rF4_7_i[13]=2.32019066593638183e-02; rF4_8_r[13]=3.31318445856753924e-03; rF4_8_i[13]=-1.05257551234736665e-02; rF4_9_r[13]=-2.53064540706977349e-04; rF4_9_i[13]=1.37695112505813282e-02; rF4_11_r[13]=8.58909481137212143e-04; rF4_11_i[13]=-2.91160952745585233e-03; rF5_6_r[13]=-9.41584047163781428e-04; rF5_6_i[13]=4.22838374438245894e-03; rF5_7_r[13]=1.10293242675977643e-03; rF5_7_i[13]=-5.79682477255785006e-03; rF5_8_r[13]=-2.17372013264462496e-03; rF5_8_i[13]=1.73525703378377971e-02; rF5_9_r[13]=2.18619956019972840e-03; rF5_9_i[13]=2.81186610115018339e-03; rF5_10_r[13]=1.43225453269532426e-03; rF5_10_i[13]=-2.62545617350341560e-03;
    qF_r[14]=7.87609777920199150e-01; qF_i[14]=5.31859879886069975e-01; rF0_7_r[14]=2.37644133734667400e-03; rF0_7_i[14]=-7.45909627549982621e-03; rF0_8_r[14]=2.04937367853336647e-02; rF0_8_i[14]=1.50314787489980693e-03; rF0_9_r[14]=1.16998167673815958e-02; rF0_9_i[14]=7.76796372897522232e-03; rF0_10_r[14]=-4.79990313552574287e-03; rF0_10_i[14]=-1.05538591014286303e-03; rF0_11_r[14]=1.50195823997399999e-02; rF0_11_i[14]=-5.23914433439112096e-03; rF1_6_r[14]=2.75678394833613668e-03; rF1_6_i[14]=-7.76917675232094256e-03; rF1_8_r[14]=6.49590053161846169e-03; rF1_8_i[14]=4.41784702620092069e-04; rF1_9_r[14]=9.64363311406445795e-03; rF1_9_i[14]=-9.83750614998395341e-04; rF1_10_r[14]=2.74125302061879531e-02; rF1_10_i[14]=3.62065761322453820e-03; rF1_11_r[14]=-5.24140364055800979e-03; rF1_11_i[14]=-1.16254376804751994e-03; rF2_6_r[14]=2.05676140210465791e-02; rF2_6_i[14]=1.02401644279356656e-03; rF2_7_r[14]=7.32804626114336947e-03; rF2_7_i[14]=3.77049103038552911e-04; rF2_9_r[14]=2.46250317935670336e-02; rF2_9_i[14]=-3.63059217844151697e-03; rF2_10_r[14]=1.02016729075215720e-02; rF2_10_i[14]=-1.27065399262380006e-03; rF2_11_r[14]=1.34235309804375622e-02; rF2_11_i[14]=7.63342347481957544e-03; rF3_6_r[14]=1.20008078045412657e-02; rF3_6_i[14]=8.04284670777050126e-03; rF3_7_r[14]=1.03045746963305943e-02; rF3_7_i[14]=-1.60875313126832616e-03; rF3_8_r[14]=2.34309486847486120e-02; rF3_8_i[14]=-2.79531492929359013e-03; rF3_10_r[14]=7.12617499032623496e-03; rF3_10_i[14]=-1.53606198010141845e-04; rF3_11_r[14]=2.00301039106437415e-02; rF3_11_i[14]=1.51239842514645263e-03; rF4_6_r[14]=-4.22929079817627347e-03; rF4_6_i[14]=-1.83932219185758690e-03; rF4_7_r[14]=2.76706826619267515e-02; rF4_7_i[14]=3.87667114729537028e-03; rF4_8_r[14]=1.01438366289628851e-02; rF4_8_i[14]=-1.44262308454210647e-03; rF4_9_r[14]=6.35664546874377661e-03; rF4_9_i[14]=4.27325810839884485e-04; rF4_11_r[14]=2.19526401394161581e-03; rF4_11_i[14]=-6.76938666440868048e-03; rF5_6_r[14]=1.46191509389873298e-02; rF5_6_i[14]=-5.56542292569286393e-03; rF5_7_r[14]=-5.06625977151891043e-03; rF5_7_i[14]=-1.21103471745345184e-03; rF5_8_r[14]=1.16429938807302239e-02; rF5_8_i[14]=8.47155880202146369e-03; rF5_9_r[14]=1.99392293498635680e-02; rF5_9_i[14]=1.98831610383362611e-03; rF5_10_r[14]=2.68251460655071633e-03; rF5_10_i[14]=-7.05991947634185615e-03;
    qF_r[15]=7.61711326327791260e-01; qF_i[15]=5.71318695743651350e-01; rF0_7_r[15]=-3.34322495330142445e-03; rF0_7_i[15]=-2.49274499630535926e-03; rF0_8_r[15]=1.21073341184919879e-02; rF0_8_i[15]=-3.77385364806001600e-03; rF0_9_r[15]=9.84975879543840277e-03; rF0_9_i[15]=4.87344749581307499e-03; rF0_10_r[15]=1.73131027122935995e-03; rF0_10_i[15]=-4.15787621499369257e-03; rF0_11_r[15]=4.75598432623456323e-03; rF0_11_i[15]=1.26933279621454218e-03; rF1_6_r[15]=-3.23836036314556876e-03; rF1_6_i[15]=-3.12216683502870721e-03; rF1_8_r[15]=2.62964044177946060e-03; rF1_8_i[15]=2.96189938197792720e-03; rF1_9_r[15]=8.35456462968148413e-03; rF1_9_i[15]=-7.43680587973232117e-03; rF1_10_r[15]=1.31704054739085735e-02; rF1_10_i[15]=1.03787860960619996e-02; rF1_11_r[15]=1.14957254769470487e-03; rF1_11_i[15]=-3.92251098468917540e-03; rF2_6_r[15]=1.17624815729617492e-02; rF2_6_i[15]=-4.47342460897078107e-03; rF2_7_r[15]=3.42181111640077170e-03; rF2_7_i[15]=2.30375969163508932e-03; rF2_9_r[15]=6.36436227584877712e-03; rF2_9_i[15]=5.42022967183612443e-03; rF2_10_r[15]=8.78964182692577693e-03; rF2_10_i[15]=-8.30281660120843826e-03; rF2_11_r[15]=1.15270522649289654e-02; rF2_11_i[15]=3.33684449782711574e-03; rF3_6_r[15]=1.03692917290535355e-02; rF3_6_i[15]=5.00768583738168092e-03; rF3_7_r[15]=8.57200148171690171e-03; rF3_7_i[15]=-8.75284964955122015e-03; rF3_8_r[15]=5.80603868879591214e-03; rF3_8_i[15]=7.27388288186499050e-03; rF3_10_r[15]=2.75401329289234453e-03; rF3_10_i[15]=1.88263013391593600e-03; rF3_11_r[15]=1.16085335013841121e-02; rF3_11_i[15]=-3.42210862314148729e-03; rF4_6_r[15]=1.64397393575827422e-03; rF4_6_i[15]=-5.41839364277039819e-03; rF4_7_r[15]=1.36920917856539516e-02; rF4_7_i[15]=1.05246690475269602e-02; rF4_8_r[15]=8.49538358413518511e-03; rF4_8_i[15]=-8.41948590979764606e-03; rF4_9_r[15]=2.49162939495961794e-03; rF4_9_i[15]=3.05583572887576250e-03; rF4_11_r[15]=-2.87436611923828304e-03; rF4_11_i[15]=-1.61775681318265417e-03; rF5_6_r[15]=3.99994295336037614e-03; rF5_6_i[15]=1.25421563280956813e-03; rF5_7_r[15]=1.22943581552851676e-03; rF5_7_i[15]=-4.06223724217655551e-03; rF5_8_r[15]=1.04516278453237240e-02; rF5_8_i[15]=5.67933467383123589e-03; rF5_9_r[15]=1.19858592417505204e-02; rF5_9_i[15]=-2.79550996101499832e-03; rF5_10_r[15]=-2.56102661233585010e-03; rF5_10_i[15]=-2.37665664814312207e-03;
    qF_r[16]=7.40070071105845884e-01; qF_i[16]=5.92192135966479460e-01; rF0_7_r[16]=6.70101423494006559e-03; rF0_7_i[16]=-1.54283296854842190e-02; rF0_8_r[16]=2.24285997246177343e-02; rF0_8_i[16]=1.34638406202475715e-02; rF0_9_r[16]=1.23863084144004345e-02; rF0_9_i[16]=8.43681498912652456e-03; rF0_10_r[16]=-4.01076643612665110e-03; rF0_10_i[16]=-1.02846005951058445e-02; rF0_11_r[16]=1.68628611211048447e-02; rF0_11_i[16]=2.00551183784828790e-03; rF1_6_r[16]=7.38643515493106299e-03; rF1_6_i[16]=-1.59188042919780788e-02; rF1_8_r[16]=1.18855493919738115e-02; rF1_8_i[16]=-1.14001729707477999e-02; rF1_9_r[16]=1.11717864099439203e-02; rF1_9_i[16]=1.84090798281623738e-03; rF1_10_r[16]=2.83697345716170564e-02; rF1_10_i[16]=1.65872754162122889e-02; rF1_11_r[16]=-4.74435725530476804e-03; rF1_11_i[16]=-1.06443879082844424e-02; rF2_6_r[16]=2.28888674402505932e-02; rF2_6_i[16]=1.23936393068447177e-02; rF2_7_r[16]=1.30991313654530983e-02; rF2_7_i[16]=-1.12234064342093005e-02; rF2_9_r[16]=3.21410312778505625e-02; rF2_9_i[16]=-3.59975167684161226e-03; rF2_10_r[16]=1.25373492576475298e-02; rF2_10_i[16]=1.53980247833050959e-03; rF2_11_r[16]=1.53492465747202406e-02; rF2_11_i[16]=8.67905896909314245e-03; rF3_6_r[16]=1.26243728983569219e-02; rF3_6_i[16]=9.04793253119729954e-03; rF3_7_r[16]=1.27819046343673245e-02; rF3_7_i[16]=8.48138379778844674e-04; rF3_8_r[16]=2.98724874540911844e-02; rF3_8_i[16]=-2.52150589427537278e-03; rF3_10_r[16]=1.29104582571176758e-02; rF3_10_i[16]=-1.22367317576274667e-02; rF3_11_r[16]=2.16397918023038364e-02; rF3_11_i[16]=1.32759196935799996e-02; rF4_6_r[16]=-2.91955467838851852e-03; rF4_6_i[16]=-1.14990629678516885e-02; rF4_7_r[16]=2.86158277165870084e-02; rF4_7_i[16]=1.72850792493875714e-02; rF4_8_r[16]=1.23482844221515977e-02; rF4_8_i[16]=1.05466461040523100e-03; rF4_9_r[16]=1.16444954811650535e-02; rF4_9_i[16]=-1.14165184185642532e-02; rF4_11_r[16]=6.30693957059472784e-03; rF4_11_i[16]=-1.40818169773773878e-02; rF5_6_r[16]=1.61779517834864175e-02; rF5_6_i[16]=1.19723957188940834e-03; rF5_7_r[16]=-4.60677022908363362e-03; rF5_7_i[16]=-1.07396282452423102e-02; rF5_8_r[16]=1.21814626569287151e-02; rF5_8_i[16]=9.83756484106712223e-03; rF5_9_r[16]=2.13795916508576211e-02; rF5_9_i[16]=1.43192922458068687e-02; rF5_10_r[16]=7.40069799032694667e-03; rF5_10_i[16]=-1.44315072625305872e-02;
    qF_r[17]=7.10938369705398476e-01; qF_i[17]=6.47785023368622204e-01; rF0_7_r[17]=1.86604504900975111e-03; rF0_7_i[17]=1.14720002566286606e-04; rF0_8_r[17]=7.63795633410407817e-03; rF0_8_i[17]=-8.06139433457451690e-03; rF0_9_r[17]=2.09231322411415968e-03; rF0_9_i[17]=-8.73170097647017057e-03; rF0_10_r[17]=2.99372587758917150e-03; rF0_10_i[17]=-2.33982738376956783e-03; rF0_11_r[17]=1.23800455939950460e-03; rF0_11_i[17]=-3.84710471200448451e-03; rF1_6_r[17]=1.55901963476270857e-03; rF1_6_i[17]=-3.19608990613158865e-05; rF1_8_r[17]=8.07530901981748719e-04; rF1_8_i[17]=-5.32432062296993563e-03; rF1_9_r[17]=1.08516014134698423e-02; rF1_9_i[17]=-5.13201854011861511e-03; rF1_10_r[17]=4.31501172821888157e-03; rF1_10_i[17]=-1.04941032577592439e-02; rF1_11_r[17]=3.02141152092113511e-03; rF1_11_i[17]=-2.06528853809150688e-03; rF2_6_r[17]=7.01123111200170710e-03; rF2_6_i[17]=-8.01700737946564254e-03; rF2_7_r[17]=7.31549369117351876e-04; rF2_7_i[17]=-5.61608151150694724e-03; rF2_9_r[17]=1.64544839756687426e-03; rF2_9_i[17]=-7.55401163633241061e-03; rF2_10_r[17]=1.04774779959996654e-02; rF2_10_i[17]=-5.76296393942209682e-03; rF2_11_r[17]=1.65060704208695036e-03; rF2_11_i[17]=-9.74129946867673992e-03; rF3_6_r[17]=2.29072419358436518e-03; rF3_6_i[17]=-8.83024405252832989e-03; rF3_7_r[17]=1.01165735134356952e-02; rF3_7_i[17]=-5.70243207714879116e-03; rF3_8_r[17]=2.33957276331902891e-03; rF3_8_i[17]=-6.91982981745573652e-03; rF3_10_r[17]=4.40393833586644017e-04; rF3_10_i[17]=-5.38051881207846344e-03; rF3_11_r[17]=7.71151491274839600e-03; rF3_11_i[17]=-7.67548178034091564e-03; rF4_6_r[17]=2.46963403351917882e-03; rF4_6_i[17]=-2.51317383341271910e-03; rF4_7_r[17]=4.62096760922219019e-03; rF4_7_i[17]=-1.06412197366884658e-02; rF4_8_r[17]=1.02539717545028861e-02; rF4_8_i[17]=-5.50886537393039961e-03; rF4_9_r[17]=8.50726624921051538e-04; rF4_9_i[17]=-5.19368684090335073e-03; rF4_11_r[17]=2.47179841996196352e-03; rF4_11_i[17]=-4.35500526669908329e-05; rF5_6_r[17]=1.04128204902898197e-03; rF5_6_i[17]=-3.42494091743062064e-03; rF5_7_r[17]=2.94760049706881914e-03; rF5_7_i[17]=-1.99490358761795789e-03; rF5_8_r[17]=2.70897967976191801e-03; rF5_8_i[17]=-8.95991951794973887e-03; rF5_9_r[17]=8.23177582971406849e-03; rF5_9_i[17]=-7.87227746472249357e-03; rF5_10_r[17]=2.15628566968774187e-03; rF5_10_i[17]=-4.47950457606498720e-04;
    qF_r[18]=5.73806721837083367e-01; qF_i[18]=5.38585550418176129e-01; rF0_7_r[18]=4.36075611372933436e-01; rF0_7_i[18]=-3.84543647228937024e-01; rF0_8_r[18]=-3.25631613992331870e-01; rF0_8_i[18]=-2.58845979844965879e-01; rF0_9_r[18]=-5.26722802991807515e-01; rF0_9_i[18]=2.97027172274769102e-01; rF0_10_r[18]=5.61970963532992251e-02; rF0_10_i[18]=3.09842390477084284e-01; rF0_11_r[18]=-4.27681899938940624e-02; rF0_11_i[18]=3.68444566541356600e-01; rF1_6_r[18]=4.63162786087081169e-01; rF1_6_i[18]=-3.63245790639841970e-01; rF1_8_r[18]=4.39906343025340471e-02; rF1_8_i[18]=1.14222374548175659e-01; rF1_9_r[18]=-1.33701003341102659e-01; rF1_9_i[18]=-1.53942966655225305e-01; rF1_10_r[18]=-6.33438944816001381e-01; rF1_10_i[18]=3.78731337503545151e-01; rF1_11_r[18]=7.18854573051370960e-02; rF1_11_i[18]=2.81450739054827537e-01; rF2_6_r[18]=-3.07066085404446021e-01; rF2_6_i[18]=-2.18652846653563382e-01; rF2_7_r[18]=6.13891442298816689e-02; rF2_7_i[18]=1.61429680616722249e-01; rF2_9_r[18]=2.35431972647064947e-02; rF2_9_i[18]=3.10366592484178860e-01; rF2_10_r[18]=-1.35545564849880229e-01; rF2_10_i[18]=-1.18052784929411708e-01; rF2_11_r[18]=-5.23155785929843131e-01; rF2_11_i[18]=4.03063144338547286e-01; rF3_6_r[18]=-5.36613690263589183e-01; rF3_6_i[18]=3.08041136597919540e-01; rF3_7_r[18]=-1.11789749958106699e-01; rF3_7_i[18]=-1.02607601891867559e-01; rF3_8_r[18]=-4.14348835167018259e-02; rF3_8_i[18]=2.47272881289664737e-01; rF3_10_r[18]=1.07730119641978248e-01; rF3_10_i[18]=1.48235024809882432e-01; rF3_11_r[18]=-3.22880970033442849e-01; rF3_11_i[18]=-2.72597468471544202e-01; rF4_6_r[18]=1.26642044727552527e-01; rF4_6_i[18]=3.37903024205434555e-01; rF4_7_r[18]=-6.47687604507527936e-01; rF4_7_i[18]=3.81826020575345204e-01; rF4_8_r[18]=-1.14171885998758882e-01; rF4_8_i[18]=-1.13821667923562964e-01; rF4_9_r[18]=4.75910512479492953e-02; rF4_9_i[18]=1.04608378516745898e-01; rF4_11_r[18]=3.76639994916253773e-01; rF4_11_i[18]=-4.06216929111022529e-01; rF5_6_r[18]=-7.76513790253430258e-03; rF5_6_i[18]=3.47570857235465658e-01; rF5_7_r[18]=8.66511910258016133e-02; rF5_7_i[18]=2.88897740585547791e-01; rF5_8_r[18]=-5.87895783613045508e-01; rF5_8_i[18]=2.83406217256799597e-01; rF5_9_r[18]=-3.60312426393000040e-01; rF5_9_i[18]=-3.02387268505865003e-01; rF5_10_r[18]=3.82849351881422273e-01; rF5_10_i[18]=-3.74019975721926912e-01;
    qF_r[19]=6.92019438543540533e-01; qF_i[19]=6.59811140302538290e-01; rF0_7_r[19]=-3.83291901560817768e-04; rF0_7_i[19]=-2.51022145525096625e-03; rF0_8_r[19]=1.54324714228785114e-02; rF0_8_i[19]=1.02798660120227113e-02; rF0_9_r[19]=1.50354704305773225e-02; rF0_9_i[19]=2.60104631246139886e-03; rF0_10_r[19]=-4.82241639888735842e-03; rF0_10_i[19]=-6.25480990606885109e-03; rF0_11_r[19]=9.09992969600473267e-03; rF0_11_i[19]=2.55749105565896079e-03; rF1_6_r[19]=-2.67147653962380690e-04; rF1_6_i[19]=-3.05687438991569371e-03; rF1_8_r[19]=8.51433790666045881e-03; rF1_8_i[19]=-4.53436810305836609e-03; rF1_9_r[19]=3.26398994246360208e-03; rF1_9_i[19]=5.08765402836513364e-03; rF1_10_r[19]=2.53711423611053775e-02; rF1_10_i[19]=1.15452242226197176e-02; rF1_11_r[19]=-5.23113217845524742e-03; rF1_11_i[19]=-5.99890922675056469e-03; rF2_6_r[19]=1.51056428549535063e-02; rF2_6_i[19]=9.16605993786531216e-03; rF2_7_r[19]=8.77255334421092083e-03; rF2_7_i[19]=-4.82637219177012994e-03; rF2_9_r[19]=1.99540989837700966e-02; rF2_9_i[19]=2.36132388269780225e-03; rF2_10_r[19]=4.27940103052743340e-03; rF2_10_i[19]=4.33374881968793570e-03; rF2_11_r[19]=1.63953418178483072e-02; rF2_11_i[19]=1.38049122390379326e-03; rF3_6_r[19]=1.52091193458725408e-02; rF3_6_i[19]=2.84390532485119182e-03; rF3_7_r[19]=4.03717336343902607e-03; rF3_7_i[19]=3.71901505721225403e-03; rF3_8_r[19]=1.92481864795422883e-02; rF3_8_i[19]=3.62055582026772540e-03; rF3_10_r[19]=8.28168802418309882e-03; rF3_10_i[19]=-5.13177235808807974e-03; rF3_11_r[19]=1.47452919013140379e-02; rF3_11_i[19]=1.05209113836760206e-02; rF4_6_r[19]=-4.82887349908851966e-03; rF4_6_i[19]=-7.01884346250631307e-03; rF4_7_r[19]=2.56332499822284135e-02; rF4_7_i[19]=1.19858279788567692e-02; rF4_8_r[19]=3.76476265451781847e-03; rF4_8_i[19]=3.96084839314037214e-03; rF4_9_r[19]=8.32019664342890236e-03; rF4_9_i[19]=-4.43816037369238522e-03; rF4_11_r[19]=1.45839562934194198e-04; rF4_11_i[19]=-1.57069069425906801e-03; rF5_6_r[19]=8.34163273881676978e-03; rF5_6_i[19]=2.40180391199530099e-03; rF5_7_r[19]=-5.41768671067079099e-03; rF5_7_i[19]=-6.17269747415061590e-03; rF5_8_r[19]=1.56320268848483580e-02; rF5_8_i[19]=3.52626371270544151e-03; rF5_9_r[19]=1.53394276775124499e-02; rF5_9_i[19]=1.13902250980151953e-02; rF5_10_r[19]=6.97937243207968124e-04; rF5_10_i[19]=-2.22757826847088010e-03;
    qF_r[20]=4.81617847308103531e-01; qF_i[20]=6.98203215432964597e-01; rF0_7_r[20]=-1.49444270211892202e-02; rF0_7_i[20]=1.15444248584647316e-01; rF0_8_r[20]=4.83749159595709619e-02; rF0_8_i[20]=4.17148657615010535e-02; rF0_9_r[20]=4.96287816286535080e-02; rF0_9_i[20]=-9.73392179564903925e-03; rF0_10_r[20]=1.42977893486211094e-04; rF0_10_i[20]=-4.22546178434878017e-02; rF0_11_r[20]=-6.75963570371116013e-02; rF0_11_i[20]=-1.79180494002350338e-01; rF1_6_r[20]=-1.92843584597476303e-02; rF1_6_i[20]=1.24074027817914254e-01; rF1_8_r[20]=-3.73624576022976995e-02; rF1_8_i[20]=8.67592456965544795e-02; rF1_9_r[20]=4.65740862371096936e-02; rF1_9_i[20]=-1.31514634050481933e-02; rF1_10_r[20]=6.97573306261860537e-02; rF1_10_i[20]=-1.65559317605416645e-01; rF1_11_r[20]=1.23336812172714447e-02; rF1_11_i[20]=-3.05313794385962713e-02; rF2_6_r[20]=1.55881990663115401e-02; rF2_6_i[20]=4.25057780934192386e-02; rF2_7_r[20]=-5.76974306775265428e-02; rF2_7_i[20]=9.34676543714035302e-02; rF2_9_r[20]=-5.05230952576150721e-02; rF2_9_i[20]=-4.64814085698826707e-02; rF2_10_r[20]=3.76983367799473765e-02; rF2_10_i[20]=-2.09273261684738907e-02; rF2_11_r[20]=9.04922034180833355e-03; rF2_11_i[20]=-2.04160894278534247e-02; rF3_6_r[20]=4.57683828496123213e-02; rF3_6_i[20]=-1.23683362583463033e-02; rF3_7_r[20]=2.87690507530725254e-02; rF3_7_i[20]=-1.44830039379150195e-02; rF3_8_r[20]=-3.66900767091340035e-02; rF3_8_i[20]=-6.81242114120052672e-02; rF3_10_r[20]=-4.86154383207858948e-02; rF3_10_i[20]=1.15318692128586836e-01; rF3_11_r[20]=4.25422317659581925e-02; rF3_11_i[20]=4.65907289402955199e-02; rF4_6_r[20]=-4.58197610721503348e-03; rF4_6_i[20]=-1.19770867552286553e-02; rF4_7_r[20]=7.13373603341320162e-02; rF4_7_i[20]=-1.70044318512907494e-01; rF4_8_r[20]=3.27665309888253778e-02; rF4_8_i[20]=-1.29604827928333586e-02; rF4_9_r[20]=-3.26312362106761650e-02; rF4_9_i[20]=8.95939789835259737e-02; rF4_11_r[20]=-3.60560595299815045e-03; rF4_11_i[20]=9.18573779842795091e-02; rF5_6_r[20]=-5.93342178307159004e-02; rF5_6_i[20]=-1.61873322419379795e-01; rF5_7_r[20]=1.16328292950677297e-02; rF5_7_i[20]=-2.53513799196910597e-02; rF5_8_r[20]=5.62165816058612933e-02; rF5_8_i[20]=-3.45110781691314872e-02; rF5_9_r[20]=6.63971301703062122e-02; rF5_9_i[20]=3.33134330917819882e-02; rF5_10_r[20]=-1.40554336143746059e-02; rF5_10_i[20]=8.78637120791027348e-02;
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
