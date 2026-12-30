`timescale 1fs/1fs
// s2r_ee_pkg: reading an electrical node from one block on it.
//
// A block that drives an s2r_ee node needs two things the resolved node
// does not give directly: the rest of the node, without its own drive
// (s2r_ee_rest, see NOTE 1), and the current a driver pushes into the node
// at a given voltage (s2r_ee_current). Every driver passed in or out is an
// s2r_ee_t {V, I, R}, the same form as the node itself.
package s2r_ee_pkg;
  import s2r_nets_pkg::*;

  // The rest of a node, without one block's own drive, as {V, I, R} (see NOTE 1)
  function automatic s2r_ee_t s2r_ee_rest(input s2r_ee_t node, input s2r_ee_t own);
    if (node.R == 0.0 || node.R == R_CONFLICT)
      return '{V: node.V, I: 0.0, R: 0.0};            // an ideal source holds the node
    return s2r_ee_drive(s2r_ee_rest_g(node.R, own.R),
                        s2r_ee_rest_j(node.I, node.R, own.V, own.I, own.R));
  endfunction

  // A, current a driver {V, I, R} pushes into a node at voltage v
  function automatic real s2r_ee_current(input s2r_ee_t d, input real v);
    if (s2r_ee_is_open(d.R)) return d.I;              // a current source
    return (d.V - v) / d.R + d.I;                     // a voltage behind a resistance
  endfunction

endpackage : s2r_ee_pkg

// NOTES
//
// NOTE 1. The rest of the node. The resolved node holds every driver, the
//         block's own drive included. s2r_ee_rest takes the block's own
//         drive out and returns what is left as a voltage behind a
//         resistance, a current source, or open. Where an ideal source holds
//         the node it returns that voltage with R = 0; a measured-curve
//         driver (s2r_pwl_pkg) then takes the segment that holds it.
