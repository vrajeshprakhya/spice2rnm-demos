"""Read the time step and slowest pole out of a generated RNM model.

spice2rnm has written these in more than one form over time:

  time step   localparam real DT_SECONDS = 3.04e-10;          (older)
              localparam real TSTEP = 303663.0;               (fs)
              parameter  real TSTEP = 303663.0                (fs, per-instance
                          override; DT_SECONDS is then TSTEP * 1.0e-15)
  slowest     // poles (Hz): [3823382.3, ...]                 (older header)
              localparam real WP_0 = 24023019.55;              (rad/s, the smallest WP_k)
              localparam real P_WP_0 = 24023019.55;            (rad/s)

Under --nets udn (spice2rnm's default from load-sum on) a passive RC block
is the two-port Norton model instead: its ports are s2r_g/s2r_j pairs, its
time step is `parameter real DT = 5e-10` (seconds, a publish interval), and
its modes are solved at run time, so the source names no pole at all. For
that model the pole comes from the run's result.json (tf.poles_hz), and a
testbench drives and reads it the way spice2rnm's own tb_equiv.sv does:
see dut_lines() and compile_first(). Under --nets ee (the default since
spice2rnm #153) each port is one s2r_ee electrical net {V, I, R} instead,
with the same DT and the same pole lookup; dut_lines() wires that too.

Matching only the first form of each is what broke prbs_vcd.py once
DT_SECONDS became an expression.
"""
import json
import math
import re
from pathlib import Path

_NUM = r"([-+]?[0-9]*\.?[0-9]+(?:[eE][-+]?[0-9]+)?)"


def tstep_seconds(src):
    m = re.search(r"\b(?:local)?param(?:eter)?\s+real\s+TSTEP\s*=\s*" + _NUM, src)
    if m:
        return float(m.group(1)) * 1e-15
    m = re.search(r"\blocalparam\s+real\s+DT_SECONDS\s*=\s*" + _NUM + r"\s*;", src)
    if m:
        return float(m.group(1))
    m = re.search(r"\bparameter\s+real\s+DT\s*=\s*" + _NUM, src)
    if m:   # the udn Norton model: seconds already
        return float(m.group(1))
    raise ValueError("model declares none of TSTEP, a numeric DT_SECONDS or DT")


def first_pole_hz(src, result_json=None):
    """Slowest pole in Hz: the one that sets the settling time. A model that
    names none (the udn Norton model) is answered from its run's
    result.json, the fit spice2rnm characterized it with."""
    m = re.search(r"poles \(Hz\): \[\s*" + _NUM, src)
    if m:
        return float(m.group(1))
    wps = [abs(float(v)) for v in re.findall(
        r"\blocalparam\s+real\s+(?:P_)?WP_[0-9]+\s*=\s*" + _NUM, src)]
    wps = [w for w in wps if w > 0]
    if wps:
        return min(wps) / (2 * math.pi)
    if result_json and Path(result_json).is_file():
        res = json.loads(Path(result_json).read_text()).get("result", {})
        poles = [abs(float(p)) for p in (res.get("tf") or {}).get("poles_hz") or []]
        poles = [p for p in poles if p > 0]
        if poles:
            return min(poles)
    raise ValueError("model declares no pole (poles header or WP_k), and %s gives none"
                     % (result_json or "no result.json was given"))


# The input source's conductance in spice2rnm's own equivalence testbench
# (tb_equiv.sv): stiff enough that the driven node is the stimulus voltage.
G_TB_IN = 1.0e4


def is_norton(src, port="in_val"):
    """True when `port` is an s2r_g/s2r_j pair (the udn Norton model)."""
    return re.search(r"\bs2r_g\s+%s_g\b" % re.escape(port), src) is not None


def is_ee(src, port="in_val"):
    """True when `port` is one s2r_ee electrical net (spice2rnm --nets ee,
    the default since its #153)."""
    return re.search(r"\bs2r_ee\s+%s\b" % re.escape(port), src) is not None


def dut_lines(module, src, ins=("in_val",), outs=("out_val",), inst="dut"):
    """Declarations and the instance for a testbench that sets `ins` and
    reads `outs` as plain reals, whichever port form the model has. For the
    Norton form this is tb_equiv.sv's own wiring: each input a stiff source
    (g = G_TB_IN, j = g*v), each output an open node read back with
    s2r_nets_pkg::node_v. For the ee form it is tb_equiv.sv's ee wiring:
    each input a source {V: v, I: 0, R: 1/G_TB_IN} on an s2r_ee net, each
    output an s2r_ee net the model alone drives, its V read while the node
    is not open."""
    if is_ee(src, ins[0]):
        out = ["  localparam real G_TB_IN = %.1e;" % G_TB_IN]
        for p in ins:
            out += ["  real %s = 0.0;" % p,
                    "  s2r_nets_pkg::s2r_ee %s_n;" % p,
                    "  assign %s_n = '{V: %s, I: 0.0, R: 1.0 / G_TB_IN};" % (p, p)]
        for p in outs:
            out += ["  real %s = 0.0;" % p,
                    "  s2r_nets_pkg::s2r_ee %s_n;" % p,
                    "  always @(%s_n.V or %s_n.I or %s_n.R) begin" % (p, p, p),
                    "    if (!s2r_nets_pkg::s2r_ee_is_open(%s_n.R)) %s = %s_n.V;" % (p, p, p),
                    "  end"]
        conns = ", ".join(".%s(%s_n)" % (p, p) for p in list(ins) + list(outs))
        return out + ["  %s %s(%s);" % (module, inst, conns)]
    if not is_norton(src, ins[0]):
        conns = ", ".join(".%s(%s)" % (p, p) for p in list(ins) + list(outs))
        return ["  real %s;" % ", ".join(list(ins) + list(outs)),
                "  %s %s(%s);" % (module, inst, conns)]
    out = ["  localparam real G_TB_IN = %.1e;" % G_TB_IN]
    for p in ins:
        out += ["  real %s = 0.0;" % p,
                "  s2r_nets_pkg::s2r_g %s_g;" % p, "  s2r_nets_pkg::s2r_j %s_j;" % p,
                "  assign %s_g = G_TB_IN;" % p, "  assign %s_j = G_TB_IN * %s;" % (p, p)]
    for p in outs:
        out += ["  real %s = 0.0;" % p,
                "  s2r_nets_pkg::s2r_g %s_g;" % p, "  s2r_nets_pkg::s2r_j %s_j;" % p,
                "  assign %s_g = 0.0;" % p, "  assign %s_j = 0.0;" % p,
                "  always @(%s_g or %s_j) begin" % (p, p),
                "    if (%s_g != 0.0 || $realtime > 0.0)" % p,
                "      %s = s2r_nets_pkg::node_v(%s_g, %s_j, %s);" % (p, p, p, p),
                "  end"]
    conns = ", ".join(".%s_g(%s_g), .%s_j(%s_j)" % (p, p, p, p) for p in list(ins) + list(outs))
    return out + ["  %s %s(%s);" % (module, inst, conns)]


def compile_first(model_path):
    """Sources to compile before the model: s2r_nets_pkg.sv when the model
    uses it (any --nets udn or ee model), from beside the model."""
    model_path = Path(model_path)
    pkg = model_path.parent / "s2r_nets_pkg.sv"
    text = model_path.read_text()
    extra = [model_path.parent / n for n, imp in (("s2r_ee_pkg.sv", "s2r_ee_pkg::"),
                                                  ("s2r_pwl_pkg.sv", "s2r_pwl_pkg::"),
                                                  ("s2r_rc_pkg.sv", "s2r_rc_pkg::"))
             if imp in text and (model_path.parent / n).is_file()]
    if extra and pkg.is_file():
        return [pkg] + extra      # the nets package, then the ee, measured-curve and RC packages
    if "s2r_nets_pkg::" in text and pkg.is_file():
        return [pkg]
    return []
