`timescale 1fs/1fs
// s2r_rc_pkg: exact solution of a linear RC network between events.
//
// A network is described the way the netlist describes it:
//   cap[n]       F, capacitance from node n to ground
//   r_ohm[m]     ohm, resistor m, from node r_from[m] to node r_to[m]
//                (-1 is ground)
//   src, at      the source {V, I, R} that the rest of the circuit presents
//                at node `at`: a voltage behind a resistance, or a current
//                source (R must not be 0)
//
// s2r_rc_modes splits the network into independent modes (see NOTE 1), and
// s2r_rc_advance moves the node voltages forward by any time step exactly
// (see NOTE 2).
package s2r_rc_pkg;
  import s2r_nets_pkg::*;

  localparam int  S2R_RC_SWEEPS = 50;      // Jacobi sweeps allowed; a few suffice for small networks

  // Mode rates (1/s) and shapes of the network with the source's resistance at node `at` (see NOTE 1)
  function automatic void s2r_rc_modes(input  real cap[], input real r_ohm[], input int r_from[], input int r_to[],
                                       input  s2r_ee_t src, input int at,
                                       output real rate[], ref real shape[][]);  // ref: xezim returns an output nested dynamic array empty
    int  n, a, b, i, k, p, q, sweep;
    real m[][];                    // 1/s, the scaled conductance matrix, rotated until diagonal
    real gr, off, diag, largest;
    real theta, t, c, s, x, y;
    bit  done;
    n = cap.size();
    m = new[n];
    shape = new[n];
    rate = new[n];
    for (i = 0; i < n; i = i + 1) begin
      m[i] = new[n];
      shape[i] = new[n];
      for (k = 0; k < n; k = k + 1) begin
        m[i][k] = 0.0;
        shape[i][k] = (i == k) ? 1.0 : 0.0;
      end
    end

    // Conductance matrix of the resistors and the source's resistance
    for (k = 0; k < r_ohm.size(); k = k + 1) begin
      a = r_from[k];
      b = r_to[k];
      gr = 1.0 / r_ohm[k];
      if (a >= 0) m[a][a] = m[a][a] + gr;
      if (b >= 0) m[b][b] = m[b][b] + gr;
      if (a >= 0 && b >= 0) begin
        m[a][b] = m[a][b] - gr;
        m[b][a] = m[b][a] - gr;
      end
    end
    m[at][at] = m[at][at] + s2r_ee_g(src.R);           // 0 for a current source
    for (i = 0; i < n; i = i + 1)                      // scale by the capacitances: symmetric
      for (k = 0; k < n; k = k + 1)
        m[i][k] = m[i][k] / $sqrt(cap[i] * cap[k]);

    // Jacobi rotations until the off-diagonal part is gone
    done = 1'b0;
    sweep = 0;
    while (!done && sweep < S2R_RC_SWEEPS) begin
      off = 0.0;
      diag = 0.0;
      for (i = 0; i < n; i = i + 1) begin
        diag = diag + (m[i][i] < 0.0 ? -m[i][i] : m[i][i]);
        for (k = i + 1; k < n; k = k + 1) off = off + (m[i][k] < 0.0 ? -m[i][k] : m[i][k]);
      end
      if (off <= 1.0e-18 * diag) done = 1'b1;          // converged: slow modes of stiff networks within 1e-12 V
      else begin
        for (p = 0; p < n - 1; p = p + 1)
          for (q = p + 1; q < n; q = q + 1)
            if (m[p][q] != 0.0) begin
              theta = (m[q][q] - m[p][p]) / (2.0 * m[p][q]);   // the rotation that zeroes m[p][q]
              t = (theta >= 0.0 ? 1.0 : -1.0) / ((theta < 0.0 ? -theta : theta) + $sqrt(theta * theta + 1.0));
              c = 1.0 / $sqrt(t * t + 1.0);
              s = t * c;
              for (k = 0; k < n; k = k + 1) begin              // columns p and q
                x = m[k][p];  y = m[k][q];
                m[k][p] = c * x - s * y;  m[k][q] = s * x + c * y;
              end
              for (k = 0; k < n; k = k + 1) begin              // rows p and q
                x = m[p][k];  y = m[q][k];
                m[p][k] = c * x - s * y;  m[q][k] = s * x + c * y;
              end
              for (k = 0; k < n; k = k + 1) begin              // mode shapes
                x = shape[k][p];  y = shape[k][q];
                shape[k][p] = c * x - s * y;  shape[k][q] = s * x + c * y;
              end
            end
        sweep = sweep + 1;
      end
    end

    // The rates are the diagonal; a rate at rounding level is exactly 0 (see NOTE 1)
    largest = 0.0;
    for (i = 0; i < n; i = i + 1) begin
      rate[i] = m[i][i];
      if (rate[i] > largest) largest = rate[i];
    end
    for (i = 0; i < n; i = i + 1)
      if ((rate[i] < 0.0 ? -rate[i] : rate[i]) < 1.0e-12 * largest) rate[i] = 0.0;
  endfunction

  // Node voltages v (V) after h seconds with the source held: exact (see NOTE 2)
  function automatic void s2r_rc_advance(input real cap[], input real rate[], input real shape[][],
                                         input s2r_ee_t src, input int at, input real h,
                                         inout real v[]);
    int  n, i, k;
    real y[], f[];
    real j, e;
    n = cap.size();
    if (h > 0.0) begin
      y = new[n];
      f = new[n];
      j = s2r_ee_j(src.V, src.I, src.R);                // A, the source's current into a node held at 0 V
      for (i = 0; i < n; i = i + 1) begin
        y[i] = 0.0;                                    // mode amplitude now
        for (k = 0; k < n; k = k + 1) y[i] = y[i] + shape[k][i] * $sqrt(cap[k]) * v[k];
        f[i] = shape[at][i] * j / $sqrt(cap[at]);      // how the source drives the mode
        e = $exp(-rate[i] * h);
        y[i] = (rate[i] > 0.0) ? y[i] * e + f[i] * (1.0 - e) / rate[i]   // settles toward f / rate
                               : y[i] + f[i] * h;                        // a rate of 0: ramps
      end
      for (k = 0; k < n; k = k + 1) begin
        v[k] = 0.0;
        for (i = 0; i < n; i = i + 1) v[k] = v[k] + shape[k][i] * y[i];
        v[k] = v[k] / $sqrt(cap[k]);
      end
    end
  endfunction

endpackage : s2r_rc_pkg

// NOTES
//
// NOTE 1. Modes. With node voltages v, capacitances C on a diagonal, the
//         conductance matrix G of the resistors and the source's
//         resistance, and the source's short-circuit current j entering at
//         node `at`, the network is
//             C dv/dt = -G v + e j
//         In the scaled voltages u = C^(1/2) v the matrix
//         C^(-1/2) G C^(-1/2) is symmetric, so Jacobi rotations turn it
//         diagonal. The diagonal holds the mode rates (1/s); the rotations
//         collected in `shape` hold the modes, one per column. A network
//         with no path to ground (a current source or open at `at`) has a
//         rate of exactly 0, which the rotations leave at rounding level:
//         rates below 1e-12 of the largest are set to 0.
//
//         The modes depend on the source's resistance only, not on its
//         voltage, so a block rebuilds them only when that resistance
//         changes.
//
// NOTE 2. Exact step. Each mode amplitude y obeys dy/dt = -rate y + f,
//         where f is the source's share in that mode. With the source held
//             y(t + h) = y(t) exp(-rate h) + f (1 - exp(-rate h)) / rate
//         and y(t + h) = y(t) + f h for a rate of 0: a held current into a
//         network with no path to ground ramps its voltages. There is no
//         time step and no error from h; h is just the time since the last
//         event.
