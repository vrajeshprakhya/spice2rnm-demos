#!/usr/bin/env python3
"""model_consts reads both model forms the demos meet: the transfer-function
RNM (TSTEP, WP_k, plain real ports) and the --nets udn two-port Norton model
(DT, no pole in the source, s2r_g/s2r_j ports). No simulator is run.

    python3 harness/test_model_consts.py
"""
import json
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import model_consts as mc  # noqa: E402

FAILS = []


def check(name, ok, detail=""):
    print("  %s %s%s" % ("ok  " if ok else "FAIL", name, "" if ok else "  -- %s" % (detail,)))
    if not ok:
        FAILS.append(name)


TF = """module rc_lpf2_rnm #(
  parameter real TSTEP = 303663.0
) (input real in_val, output real out_val);
  localparam real WP_0 = 24023019.55;
  localparam real WP_1 = 164655000.0;
endmodule
"""
NORTON = """module rc_lpf2_rnm #(
      parameter real DT    = 5e-10,   // output publish refresh interval only (s)
      parameter real VINIT = 0.0
    ) (
      inout  s2r_nets_pkg::s2r_g in_val_g,
      inout  s2r_nets_pkg::s2r_j in_val_j,
      inout  s2r_nets_pkg::s2r_g out_val_g,
      inout  s2r_nets_pkg::s2r_j out_val_j
    );
endmodule
"""

print("transfer-function model: unchanged")
check("TSTEP in fs", abs(mc.tstep_seconds(TF) - 303663e-15) < 1e-24)
check("pole from WP_0", abs(mc.first_pole_hz(TF) - 24023019.55 / (2 * 3.141592653589793)) < 1e-3)
check("not Norton", not mc.is_norton(TF))
lines = mc.dut_lines("rc_lpf2_rnm", TF)
check("plain real ports", lines == ["  real in_val, out_val;",
                                    "  rc_lpf2_rnm dut(.in_val(in_val), .out_val(out_val));"], lines)

print("udn Norton model")
check("DT in seconds", mc.tstep_seconds(NORTON) == 5e-10)
check("Norton", mc.is_norton(NORTON))
try:
    mc.first_pole_hz(NORTON)
    check("no pole without result.json is an error", False)
except ValueError as e:
    check("no pole without result.json is an error, and says so", "result.json" in str(e), e)
with tempfile.TemporaryDirectory() as d:
    d = Path(d)
    (d / "result.json").write_text(json.dumps(
        {"result": {"tf": {"poles_hz": [26205852.2, 3823382.3]}}}))
    check("pole from result.json: the slowest", mc.first_pole_hz(NORTON, d / "result.json") == 3823382.3)
    (d / "rc_lpf2_rnm.sv").write_text(NORTON.replace("module", "import s2r_nets_pkg::*;\nmodule"))
    check("s2r_nets_pkg.sv missing: nothing to add", mc.compile_first(d / "rc_lpf2_rnm.sv") == [])
    (d / "s2r_nets_pkg.sv").write_text("package s2r_nets_pkg; endpackage\n")
    check("s2r_nets_pkg.sv compiled first", mc.compile_first(d / "rc_lpf2_rnm.sv") == [d / "s2r_nets_pkg.sv"])
    (d / "tf.sv").write_text(TF)
    check("a plain model needs no package", mc.compile_first(d / "tf.sv") == [])
txt = "\n".join(mc.dut_lines("rc_lpf2_rnm", NORTON))
check("input: a stiff source, j = g*v", "assign in_val_g = G_TB_IN;" in txt
      and "assign in_val_j = G_TB_IN * in_val;" in txt, txt)
check("output: an open node read with node_v",
      "out_val = s2r_nets_pkg::node_v(out_val_g, out_val_j, out_val);" in txt, txt)
check("in_val and out_val stay plain reals for the testbench",
      "  real in_val = 0.0;" in txt and "  real out_val = 0.0;" in txt, txt)
check("instance wires the pairs",
      ".in_val_g(in_val_g), .in_val_j(in_val_j), .out_val_g(out_val_g), .out_val_j(out_val_j)" in txt, txt)

# --nets ee (spice2rnm's default since #153): one electrical net per port,
# wired as spice2rnm's own tb_equiv.sv wires it.
EE = """module rc_lpf2_rnm #(
  parameter real DT    = 5e-10
) (
  inout  s2r_nets_pkg::s2r_ee in_val,  // electrical node at port vin (V, A, ohm)
  inout  s2r_nets_pkg::s2r_ee out_val   // electrical node at port vout (V, A, ohm)
);
endmodule
"""
print("ee electrical-net model")
check("ee", mc.is_ee(EE) and not mc.is_norton(EE) and not mc.is_ee(NORTON) and not mc.is_ee(TF))
check("DT in seconds", mc.tstep_seconds(EE) == 5e-10)
txt = "\n".join(mc.dut_lines("rc_lpf2_rnm", EE))
check("input: a source behind 1/G_TB_IN",
      "assign in_val_n = '{V: in_val, I: 0.0, R: 1.0 / G_TB_IN};" in txt, txt)
check("output: V read while the node is not open",
      "if (!s2r_nets_pkg::s2r_ee_is_open(out_val_n.R)) out_val = out_val_n.V;" in txt, txt)
check("in_val and out_val stay plain reals for the testbench",
      "  real in_val = 0.0;" in txt and "  real out_val = 0.0;" in txt, txt)
check("instance wires the nets", "rc_lpf2_rnm dut(.in_val(in_val_n), .out_val(out_val_n));" in txt, txt)

print("RESULT: %s" % ("PASS" if not FAILS else "FAIL (%d)" % len(FAILS)))
sys.exit(1 if FAILS else 0)
