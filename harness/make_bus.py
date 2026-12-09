"""Synthetic W-wire coupled bus as a 2W-port Touchstone file: constant R,
no G, L and C with nearest-neighbour coupling falling off with distance,
on spice2rnm's n-port grid (10 MHz to 50 GHz, 10 MHz steps), 50 ohm.

usage: python3 make_bus.py W OUT.sNp     (PYTHONPATH = spice2rnm checkout)
race_w.py imports matrices() and RT from here, so its SPICE ladder is the
same bus."""
import sys
import numpy as np
from scipy.linalg import expm
from spice2rnm import nport_fit as nf

RT = 1.0

def write_snp(path, f_ghz, S):
    n = S.shape[1]
    with open(path, "w") as fh:
        fh.write("! synthetic bus, make_bus.py\n# GHz S RI R 50\n")
        for k, f in enumerate(f_ghz):
            v = []
            for i in range(n):
                for j in range(n):
                    v += [S[k, i, j].real, S[k, i, j].imag]
            fh.write("%.6f " % f + " ".join("%.12e" % x for x in v[:8]) + "\n")
            for i in range(8, len(v), 8):
                fh.write(" ".join("%.12e" % x for x in v[i:i + 8]) + "\n")

def matrices(W):
    d = np.abs(np.subtract.outer(np.arange(W), np.arange(W)))
    L = 7.5 * np.where(d == 0, 1.0, 0.3 * 0.35 ** (d - 1.0))
    C = 0.003 * np.where(d == 0, 1.3, -0.2 * 0.3 ** (d - 1.0))
    C[np.arange(W), np.arange(W)] += 0.003 * 0.06 * (d.max(axis=1) > 0)
    return L, C

def bus_const(f_ghz, W, z0=50.0):
    L, C = matrices(W)
    w = 2 * np.pi * np.asarray(f_ghz)
    S = np.empty((len(w), 2 * W, 2 * W), complex)
    eye, Om = np.eye(2 * W), np.zeros((W, W))
    for k, wk in enumerate(w):
        Z = RT * np.eye(W) + 1j * wk * L
        Y = 1j * wk * C
        Phi = expm(np.block([[Om, -Z], [-Y, Om]]))
        A, B, Cc, D = Phi[:W, :W], Phi[:W, W:], Phi[W:, :W], Phi[W:, W:]
        Bi = np.linalg.inv(B)
        Yp = np.block([[-Bi @ A, Bi], [D @ Bi @ A - Cc, -D @ Bi]])
        S[k] = (eye - z0 * Yp) @ np.linalg.inv(eye + z0 * Yp)
    return S

if __name__ == "__main__":
    W, out = int(sys.argv[1]), sys.argv[2]
    F = nf.GRID.copy()
    S = bus_const(F, W)
    write_snp(out, F, S)
    print("%s written: %d points, largest singular value %.6f"
          % (out, len(F), np.linalg.svd(S, compute_uv=False).max()))
