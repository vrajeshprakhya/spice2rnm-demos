"""Read the time step and slowest pole out of a generated RNM model.

spice2rnm has written these in more than one form over time:

  time step   localparam real DT_SECONDS = 3.04e-10;          (older)
              localparam real TSTEP = 303663.0;               (fs)
              parameter  real TSTEP = 303663.0                (fs, per-instance
                          override; DT_SECONDS is then TSTEP * 1.0e-15)
  slowest     // poles (Hz): [3823382.3, ...]                 (older header)
              localparam real WP_0 = 24023019.55;              (rad/s, the smallest WP_k)
              localparam real P_WP_0 = 24023019.55;            (rad/s)

Matching only the first form of each is what broke prbs_vcd.py once
DT_SECONDS became an expression.
"""
import math
import re

_NUM = r"([-+]?[0-9]*\.?[0-9]+(?:[eE][-+]?[0-9]+)?)"


def tstep_seconds(src):
    m = re.search(r"\b(?:local)?param(?:eter)?\s+real\s+TSTEP\s*=\s*" + _NUM, src)
    if m:
        return float(m.group(1)) * 1e-15
    m = re.search(r"\blocalparam\s+real\s+DT_SECONDS\s*=\s*" + _NUM + r"\s*;", src)
    if m:
        return float(m.group(1))
    raise ValueError("model declares neither TSTEP nor a numeric DT_SECONDS")


def first_pole_hz(src):
    """Slowest pole in Hz: the one that sets the settling time."""
    m = re.search(r"poles \(Hz\): \[\s*" + _NUM, src)
    if m:
        return float(m.group(1))
    wps = [abs(float(v)) for v in re.findall(
        r"\blocalparam\s+real\s+(?:P_)?WP_[0-9]+\s*=\s*" + _NUM, src)]
    wps = [w for w in wps if w > 0]
    if wps:
        return min(wps) / (2 * math.pi)
    raise ValueError("model declares no pole (poles header or WP_k)")
