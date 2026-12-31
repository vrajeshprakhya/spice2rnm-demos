`timescale 1fs/1fs
// s2r_ee_pkg: helpers for blocks on an electrical node, in {V, I, R} form.
//
// A driver on an s2r_ee node is a voltage V behind a resistance R, with a
// current I in parallel; R = 0 is an ideal voltage source and R = R_OPEN a
// current source (open when I is also 0). These helpers let a model work
// with drivers in that form only; the conductance arithmetic the resolver
// needs stays inside s2r_nets_pkg, except for the few lines s2r_ee_rest
// does in place (see NOTE 1).
package s2r_ee_pkg;
  import s2r_nets_pkg::*;

  // The rest of a node, without one block's own drive, as {V, I, R} (see NOTE 1)
  function automatic s2r_ee_t s2r_ee_rest(input s2r_ee_t node, input s2r_ee_t own);
    real g_node, g, j;                                // S, S, A: the node's conductance, and the rest's g and j
    if (node.R == 0.0 || node.R == R_CONFLICT)
      return '{V: node.V, I: 0.0, R: 0.0};            // an ideal source holds the node
    g_node = (s2r_ee_is_open(node.R) || node.R <= 0.0) ? 0.0 : 1.0 / node.R;
    g = g_node - ((s2r_ee_is_open(own.R) || own.R <= 0.0) ? 0.0 : 1.0 / own.R);
    if (g <= 1.0e-14 * (g_node + 1.0e-300)) g = 0.0;  // rounding of the difference
    j = node.I - ((s2r_ee_is_open(own.R) || own.R <= 0.0) ? own.I : own.V / own.R + own.I);
    if (g > 0.0) return '{V: j / g, I: 0.0, R: 1.0 / g};  // a voltage behind a resistance
    return '{V: 0.0, I: j, R: R_OPEN};                // a current source, or open
  endfunction

  // A, current a driver {V, I, R} pushes into a node at voltage v
  function automatic real s2r_ee_current(input s2r_ee_t d, input real v);
    if (s2r_ee_is_open(d.R)) return d.I;              // a current source
    if (d.R == 0.0)          return 0.0;              // an ideal source: set by the rest of the circuit
    return (d.V - v) / d.R + d.I;                     // a voltage behind a resistance
  endfunction

  // The driver d seen through a series resistance r (ohm) (see NOTE 2)
  function automatic s2r_ee_t s2r_ee_series(input s2r_ee_t d, input real r);
    if (s2r_ee_is_open(d.R)) return d;                // a current source stays a current source
    return '{V: d.V + d.I * d.R, I: 0.0, R: d.R + r}; // the same source, behind more resistance
  endfunction

endpackage : s2r_ee_pkg

// NOTES
//
// NOTE 1. The rest of the node. The resolved node holds every driver, the
//         block's own drive included. s2r_ee_rest takes the block's own
//         drive out and returns what is left as a voltage behind a
//         resistance, a current source, or open. Where an ideal source
//         holds the node it returns that voltage with R = 0.
//
//         It does the arithmetic of s2r_nets_pkg's s2r_ee_rest_g,
//         s2r_ee_rest_j and s2r_ee_drive in place, operation for operation,
//         so the result is the same to the bit. Every block on the node
//         calls it at every event, and a simulator that interprets function
//         calls runs it several times faster without the nested calls.
//
// NOTE 2. Series resistance. A voltage V behind R with a parallel current
//         I is the same source as V + I * R behind R. Adding r in series
//         gives V + I * R behind R + r. A current source is unchanged by a
//         series resistance: it pushes the same current through it.
//
//         Example: the charge pump's line 3.365 V behind 171 ohm, seen
//         through the loop filter's R1 = 300 ohm, is 3.365 V behind 471 ohm.
