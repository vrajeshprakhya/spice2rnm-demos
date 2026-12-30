`timescale 1fs/1fs
// s2r_pwl_pkg: measured current curves on an electrical node.
//
// A curve is a list of currents into a node, measured at the node voltages
// 0, v_step, 2 * v_step, ... Between two measured points the curve is the
// straight line through them; outside the measured range it is held flat
// at the end value (see NOTE 1).
//
// A block that drives such a curve onto a node finds the node voltage in
// one step: it reads the rest of the node as a voltage behind a resistance,
// finds the segment of its curve where the two currents balance, and
// drives that segment's line, also a voltage behind a resistance (see
// NOTE 2). The node's resolver then lands on the balance point.
//
// Every driver passed in or out is an s2r_ee_t {V, I, R}, the same form as
// the node itself. Reading the rest of the node (s2r_ee_rest) and a
// driver's current (s2r_ee_current) are in s2r_ee_pkg.
//
// Segments are numbered k: segment k runs from k * v_step to (k + 1) * v_step.
// k = -1 is the flat part below 0 V, k = n - 1 the flat part above the last
// measured point. S2R_PWL_NONE marks that no segment's line is driven yet.
package s2r_pwl_pkg;
  import s2r_nets_pkg::*;
  import s2r_ee_pkg::*;

  // A segment number no function returns: no line driven yet for the present curve (see NOTE 3)
  localparam int S2R_PWL_NONE = -2;

  // Segment of the curve that holds voltage v (V)
  function automatic int s2r_pwl_segment(input real i_tab[], input real v_step, input real v);
    int n, k;
    n = i_tab.size();
    if (v < 0.0)                         k = -1;                    // below the measured range
    else if (v >= (n - 1) * v_step)      k = n - 1;                 // above it
    else                                 k = int'($floor(v / v_step));
    return k;
  endfunction

  // Segment of the curve where its current balances the rest of the node (see NOTE 2)
  function automatic int s2r_pwl_crossing(input real i_tab[], input real v_step, input s2r_ee_t rest);
    int n, k;
    n = i_tab.size();
    if (rest.R == 0.0)
      k = s2r_pwl_segment(i_tab, v_step, rest.V);                   // the rest holds the voltage
    else if (i_tab[0] + s2r_ee_current(rest, 0.0) <= 0.0)
      k = -1;                                                       // balance at or below 0 V
    else if (i_tab[n-1] + s2r_ee_current(rest, (n - 1) * v_step) >= 0.0)
      k = n - 1;                                                    // balance at or above the last point
    else begin
      k = 0;                                                        // walk up to the first point past the balance
      while (i_tab[k+1] + s2r_ee_current(rest, (k + 1) * v_step) > 0.0)
        k = k + 1;
    end
    return k;
  endfunction

  // Segment k's straight line, as the driver {V, I, R} that pushes the same current (see NOTE 4)
  function automatic s2r_ee_t s2r_pwl_drive(input real i_tab[], input real v_step, input int k);
    int      n;
    real     i_lo, i_hi, r;
    s2r_ee_t d;
    n = i_tab.size();
    if (k < 0)
      d = '{V: 0.0, I: i_tab[0], R: R_OPEN};                        // flat below the range: a current source
    else if (k >= n - 1)
      d = '{V: 0.0, I: i_tab[n-1], R: R_OPEN};                      // flat above it
    else begin
      i_lo = i_tab[k];                                              // A, current at the segment's left point
      i_hi = i_tab[k+1];                                            // A, at its right point
      if (i_lo == i_hi)
        d = '{V: 0.0, I: i_lo, R: R_OPEN};                          // a flat segment: a current source
      else begin
        r = v_step / (i_lo - i_hi);                                 // ohm, the line's resistance
        d = '{V: k * v_step + i_lo * r, I: 0.0, R: r};              // V: where the line's current is zero
      end
    end
    return d;
  endfunction

endpackage : s2r_pwl_pkg

// NOTES
//
// NOTE 1. Flat ends. Past the last measured point the true curve is not
//         known, so it is held at the end value rather than extended. A
//         model that lands there should report it.
//
// NOTE 2. Balance in one step. At node voltage v the curve pushes I(v) into
//         the node and the rest of the node pushes (V_rest - v) / R_rest.
//         Kirchhoff's current law asks for the v where the two add to zero.
//         When the curve's current never rises with v (true of a transistor
//         driving a node, and checked for each measured curve), the sum falls
//         as v rises, so it is zero at one voltage only. s2r_pwl_crossing
//         walks the measured points to the first one where the sum is no
//         longer positive; the balance lies in the segment just before it.
//         Within that segment the curve is a straight line, so the node's
//         resolver, given the segment's line, lands on the balance exactly.
//
//         This gives the same answer as Newton-Raphson iteration on the
//         curve (drive the line at the present voltage, let the node move,
//         repeat until the line stops changing), without the repeats.
//
// NOTE 3. S2R_PWL_NONE. A block keeps the number of the segment whose line
//         it drives, and drives again only when the number changes. Setting
//         the kept number to S2R_PWL_NONE, which no function returns, makes
//         the next comparison differ, so the block drives a line: at the
//         start of the simulation, and whenever its curve changes (a switch
//         setting, say), because the same segment number on a new curve is
//         a different line.
//
//         A segment's line depends only on the curve and k, not on the
//         voltage it was found from, so comparing k needs no tolerance.
//
// NOTE 4. A segment as a driver. The line through (k * v_step, i_lo) and
//         ((k + 1) * v_step, i_hi) falls by i_lo - i_hi over v_step, so it
//         is a resistance r = v_step / (i_lo - i_hi), and its current is zero
//         at V = k * v_step + i_lo * r. A voltage V behind r pushes exactly
//         that line's current. A flat segment is a current source; one that
//         is flat at zero is an open driver, since s2r_ee_is_open reads the
//         R_OPEN resistance and the current is zero.
//
//         Example: segment 9 of the charge pump's PMOS curve runs from
//         3.899 mA at 2.7 V to 2.141 mA at 3.0 V, so r = 0.3 / 1.758 mA =
//         171 ohm and V = 2.7 + 3.899 mA * 171 ohm = 3.365 V.
