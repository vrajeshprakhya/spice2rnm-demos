# Case study 8: one inverter at two fan-outs (load nets)

**Netlist** [`../../netlists/inv_fanout.cir`](../../netlists/inv_fanout.cir) ·
**Run it** `./demo_8_load_nets.sh` (needs spice2rnm with load nets, branch
`load-sum`, and the block-function advisor reachable)

An inverter's delay depends on what it drives. spice2rnm's edge-form model
reads its delay from a table over input slew and output load. The usual way
to choose the load is one parameter, `C_LOAD_F`, measured once at one
instance. But one subcircuit is instantiated wherever the design needs it.
Here the same `inv1` drives one `inv2` on net `a` and four on net `b`. One
fixed load cannot be right for both.

With `--nets udn` the load becomes a net. Beside each signal net `<sig>` is a
load net `<sig>_c`. Every receiver drives its own measured pin capacitance
onto it. The composition drives the part no model owns: wire, explicit
capacitors, and other drivers held off. The net's resolution adds them up,
and each driver instance reads the sum at simulation time and picks its
table rows from it.

## Results

The composed netlist on xezim against the deck in ngspice, delay from the
input's mid crossing to each net's mid crossing:

| | Model | ngspice | Error |
|---|---|---|---|
| net `a` (1 receiver), rise | 85.39 ps | 85.59 ps | −0.20 ps |
| net `a`, fall | 122.15 ps | 118.33 ps | +3.82 ps |
| net `b` (4 receivers), rise | 179.48 ps | 180.18 ps | −0.70 ps |
| net `b`, fall | 285.99 ps | 276.38 ps | +9.61 ps |

The tolerance is 20.66 ps. It is the model's own edge delay tolerance, the
bound its UVM-MS edge check uses, not a number chosen for this page.

The same composed top with the load nets removed puts every driver back on
`C_LOAD_F`. Net `a` stays right, because that is the instance the load was
measured at. Net `b` is out of tolerance by −94.6 ps rising and −154.0 ps
falling: it is read as if it drove one gate instead of four.

## What is measured, and where

- **Pin capacitance.** `inv2`'s input publishes 23.52 fF and `inv1`'s
  8.19 fF. Each is measured in ngspice on the block alone, as the charge
  into the pin on a ramp up minus the charge on the ramp down, over twice
  the swing; the subtraction cancels any static conduction. The block's own
  output carries the load it has in the parent while the pin is ramped. That
  matters: the gate–drain capacitance couples the input to the output, so
  the pin's apparent capacitance depends on how far the output moves (the
  Miller effect).
- **Fixed part.** Each composition net gets what no model publishes. Here
  that is 0 F on `a` and `b`, and the 0.2 pF capacitor on each `inv2`
  output. The composition publishes even a 0 F fixed part, with a count of
  one, so a driver can tell "this composition stated the load, and it is the
  pins alone" from "nothing is connected". In the second case it falls back
  to `C_LOAD_F`.
- **Superposition.** The generator checks that the pins plus the fixed part
  add up to the whole node measured at once. On net `a`: 23.52 fF + 0 fF
  against 23.60 fF, −0.35%, within the 5% bound. A run past the bound fails.

## The environment checks it too

`inv1`'s UVM-MS environment has a `load_sum` check. A sixth instance of the
model has its load net driven by 0, 1, 3 or 8 publishers plus a fixed part.
The totals are set inside the characterized load axis and beyond it, and
each is checked against ngspice at that load. This run: 22 checks, 0
failed, worst delay error −1.21 ps. `cg_load_sum` (publishers × region) is
at 100%, and so is every other covergroup (73 of 73 expected bins).

Beyond the axis the model holds the table's last row and warns once. The
check judges it against ngspice at the clamped load, the behaviour the model
states. It also reports how far ngspice at the actual load differs, up to
133 ps here, without judging it: that difference is the clamp itself, and
the warning is what tells a user it happened.

## Scope

- The driver must be an edge-form model with a load axis. Today the
  block-function advisor is what names these cells inverters; without it each
  is fitted as a small-signal pole and nothing is published. The demo stops
  and says so in that case.
- A load net is only generated with `--nets udn`. Legacy runs are unchanged:
  the showcase was regenerated on the branch and compared with master, and
  nothing differed beyond master's own run-to-run noise.
- Transition time is not tracked as closely as delay. Real receivers are
  nonlinear capacitances; a single published value per pin is right for
  delay and only approximate for the 25–75% slope.
