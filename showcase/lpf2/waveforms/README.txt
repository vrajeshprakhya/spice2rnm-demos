lpf2: the circuit and its model, side by side
============================================================

Each stimulus has four files:
  *.html  the waveforms as a web page: open it in any browser and
          drag across the plot to zoom (nothing to install)
  *.svg   the same comparison as a still picture
  *.fst   the waveforms for a waveform viewer (GTKWave, Surfer)
  *.gtkw  a GTKWave layout that draws them as curves

Open one in GTKWave from this folder:
  gtkwave lpf2_prbs.fst lpf2_prbs.gtkw

Signals (all in volts):
  vin           the stimulus driving the filter input, volts
  vout_circuit  the circuit's output, solved by ngspice, volts
  vout_model    the model's output, simulated by xezim, volts
  error         vout_model - vout_circuit, volts

PRBS7 at 160 Mb/s through the two-pole RC filter
------------------------------------------------
Stimulus: binary data: a PRBS7 bit pattern at 160 Mb/s, which the model was NOT fitted from; the filter's slow edges smear each bit into the next (inter-symbol interference).
Score: rms error 0.75% of the circuit's swing (pass mark 15%), worst single point 2.0%: PASS.
How it was scored: rms of (model - circuit) on 4000 points from 416 ns (10 time constants of the slower pole), divided by the circuit's swing (0.8916 V). Before 416 ns the model is still waking up from rest while ngspice starts already settled, so that stretch compares two starting points, not two filters, and is not scored.
Files: lpf2_prbs.fst, lpf2_prbs.gtkw, lpf2_prbs.svg, lpf2_prbs.html (0.2 MB of waveform; the page opens in any browser and zooms)

Full-range sweep with a chirp on top, through the two-pole RC filter
--------------------------------------------------------------------
Stimulus: the pipeline's own equivalence stimulus: a slow sweep from 0 V up to the top of the range and back, with a small chirp riding on it (a sine whose frequency slides upward through the filter's band), so one run exercises the whole input range and the whole band.
Score: rms error 0.01% of the circuit's swing (pass mark 15%), worst single point 0.0%: PASS.
How it was scored: rms of (model - circuit) over the whole run, divided by the circuit's swing (1.8087846 V), the pipeline's own equivalence check.
Files: lpf2_chirp.fst, lpf2_chirp.gtkw, lpf2_chirp.svg, lpf2_chirp.html (7.8 MB of waveform; the page opens in any browser and zooms)

Every trace and number above comes from one demo run's own output
files; nothing was re-simulated to make this folder.

The UVM-MS run (act 6), as waveforms
------------------------------------
lpf2_uvm.html: open it in any browser. It shows what the UVM-MS environment drove into the model, what came out, and at every scoreboard check what ngspice says the reading should be.
Verdicts: 52 DC checks and 13 AC checks against ngspice, 0 failed. Worst error: 55% of its tolerance.
Recorded by re-running the generated environment with three lines added to a copy of top_rc_lpf2_ms.sv; the checks are that run's own log lines. AC gains re-measured from the recording agree with the scoreboard's to within 1.0e-05 dB.
The bridge measures each AC check as a continuous DFT over whole cycles, so the phases carry no read bias of their own.

Not in this folder (over 1 MB, so kept out of git history): download
them from the repository's Releases page, tag waveforms-lpf2-<date>:
  lpf2_chirp.fst lpf2_chirp.gtkw
