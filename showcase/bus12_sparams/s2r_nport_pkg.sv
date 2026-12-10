`timescale 1ps/1fs
// The summing nettype the spice2rnm four-port models use. Every
// node is a pair: <node>_g carries the sum of conductances (S),
// <node>_j the sum of Norton currents (A); a part reads the node
// voltage as <node>_j / <node>_g. Parts drive on the first half
// of each step and read on the second (see nport_sv.py).
package s2r_nport_pkg;
  function automatic real add_up(input real drivers[]);
    real t;
    t = 0.0;
    foreach (drivers[i]) t += drivers[i];
    return t;
  endfunction
  nettype real sum_net with add_up;
endpackage

// A voltage source vs behind R.
module s2r_nport_pkg_src #(parameter real R=25.0, parameter real TSTEP=5.0)
  (inout s2r_nport_pkg::sum_net p_g, inout s2r_nport_pkg::sum_net p_j, input real vs);
  real p_dg, p_dj;
  assign p_g = p_dg;
  assign p_j = p_dj;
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
module s2r_nport_pkg_res #(parameter real R=50.0)(inout s2r_nport_pkg::sum_net p_g, inout s2r_nport_pkg::sum_net p_j);
  real p_dg, p_dj;
  assign p_g = p_dg;
  assign p_j = p_dj;
  initial begin p_dg = 1.0/R; p_dj = 0.0; end
endmodule
