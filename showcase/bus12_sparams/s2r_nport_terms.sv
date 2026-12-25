`timescale 1ps/1fs
// Terminations for the spice2rnm full S-parameter models, on s2r_nets_pkg::s2r_ee
// (declared by the package s2r_nets_pkg).

// A voltage source vs behind R.
module s2r_nport_pkg_src #(parameter real R=25.0, parameter real TSTEP=5.0)
  (inout s2r_nets_pkg::s2r_ee p, input real vs);
  real p_dg, p_dj;  // S, A: this part's own Norton drive
  assign p = s2r_nets_pkg::s2r_ee_drive(p_dg, p_dj);  // V behind R, or I with R open
  real vs_prev;
  bit vs_init;
  initial vs_init = 1'b0;
  initial begin p_dg = 1.0/R; end
  reg ph;
  initial ph = 1'b0;
  always #(TSTEP/2.0) begin
    if (!ph) begin
    if (!vs_init || vs != vs_prev) begin p_dj = vs/R; vs_prev = vs; vs_init = 1'b1; end
    end else begin
    end
    ph = ~ph;
  end
endmodule

// A resistor R to ground.
module s2r_nport_pkg_res #(parameter real R=50.0)(inout s2r_nets_pkg::s2r_ee p);
  real p_dg, p_dj;  // S, A: this part's own Norton drive
  assign p = s2r_nets_pkg::s2r_ee_drive(p_dg, p_dj);  // V behind R, or I with R open
  initial begin p_dg = 1.0/R; p_dj = 0.0; end
endmodule
