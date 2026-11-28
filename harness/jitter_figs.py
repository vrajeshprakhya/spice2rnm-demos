"""Two pictures of a locked oscillator's timing noise, for the PLL loop page.

  1. How long each cycle lasted: a histogram of the oscillator's periods,
     with a bell curve of the same spread and, when spice2rnm measured it,
     the spread of the transistor oscillator.
  2. Phase noise: each edge's distance from where a perfect clock locked to
     the reference would put it, split by how fast that distance changes.
     Drawn against the line the oscillator would follow on its own, worked
     out from its cycle-to-cycle spread alone.

Both come from edge times in the recording and nothing else. The page is
refused if the wander the spectrum shows disagrees with the wander measured
straight from the edges, or if the oscillator's wander disagrees with the
phase error the detector saw between the divided clock and the reference:
those are the same quantity read from different nets.

Static inline SVG: it follows the page's colours (light and dark) through
its CSS variables, and every bar and point carries a hover label.
"""
import html
import math

import numpy as np

W, H = 1000, 380
ML, MR, MT, MB = 70, 24, 18, 48


def _e(s):
    return html.escape(str(s), quote=True)


def _txt(x, y, s, anchor="start", size=13, fill="var(--muted)", extra=""):
    return ('<text x="%.1f" y="%.1f" text-anchor="%s" font-size="%d" '
            'fill="%s"%s>%s</text>' % (x, y, anchor, size, fill, extra, _e(s)))


def _legend(items):
    out = []
    for kind, color, label in items:
        if kind == "bar":
            sw = ('<b class="dot" style="border-radius: 2px; background: '
                  'var(--%s); opacity: .55"></b>' % color)
        elif kind == "dash":
            sw = ('<i style="border-color: var(--%s); border-top-style: '
                  'dashed"></i>' % color)
        elif kind == "ring":
            sw = ('<b class="dot" style="border: 2px solid var(--%s)"></b>'
                  % color)
        else:
            sw = '<i style="border-color: var(--%s)"></i>' % color
        out.append("<span>%s%s</span>" % (sw, _e(label)))
    return '<div class="legend">%s</div>' % "".join(out)


def _table(head, rows):
    h = "".join("<th>%s</th>" % _e(c) for c in head)
    b = "".join("<tr>%s</tr>" % "".join("<td>%s</td>" % _e(c) for c in r)
                for r in rows)
    return "<table><thead><tr>%s</tr></thead><tbody>%s</tbody></table>" % (h, b)


def analyse(osc, ref, fb, ratio, t_from, meas=None):
    """osc, ref, fb: rising-edge times (s) of the oscillator, the reference
    and the divided clock. ratio: the divider. t_from: ignore edges before
    this. meas: (sigma_s, uncertainty_frac, cycles) from spice2rnm's
    transistor measurement, or None."""
    e = np.array([t for t in osc if t >= t_from])
    per = np.diff(e)
    pm, sig = per.mean(), per.std()
    d = per - pm
    skew = (d ** 3).mean() / sig ** 3
    kurt = (d ** 4).mean() / sig ** 4 - 3
    lag1 = (d[:-1] * d[1:]).sum() / (d * d).sum()

    rf = np.array(ref)
    rp = np.diff(rf)
    t_ref = rp.mean()
    if rp.std() > 1e-6 * t_ref:
        raise SystemExit("the reference clock's own period varies (%.3g s rms): "
                         "the phase-noise chart assumes an ideal reference"
                         % rp.std())
    T = t_ref / ratio                       # the period the reference asks for
    n = np.arange(len(e))
    tie = e - (e[0] + n * T)
    drift = np.polyfit(n, tie, 1)[0] * len(e)
    tie = tie - tie.mean()
    tie_rms = tie.std()

    # the same wander, as the detector saw it: divided-clock edge minus the
    # nearest reference edge
    f_e = np.array([t for t in fb if t >= t_from])
    j = np.clip(np.searchsorted(rf, f_e), 1, len(rf) - 1)
    near = np.where(abs(rf[j] - f_e) < abs(rf[j - 1] - f_e), rf[j], rf[j - 1])
    pe = f_e - near
    pe_rms = pe.std()
    if abs(tie_rms - pe_rms) > 0.10 * pe_rms:
        raise SystemExit("the oscillator wanders %.1f ps rms from the reference's "
                         "timeline but the detector saw %.1f ps rms: the same "
                         "thing read from two nets must agree"
                         % (tie_rms * 1e12, pe_rms * 1e12))

    # phase noise: Hann periodogram of the wander, sampled once per cycle.
    # Sx is the two-sided density of the wander (s^2/Hz); L(f) = S_phi
    # two-sided = (2 pi f0)^2 Sx, in 1/Hz (dBc/Hz once in dB).
    win = np.hanning(len(tie))
    u = (win ** 2).sum()
    sx = np.abs(np.fft.rfft(tie * win)) ** 2 * T / u
    f = np.fft.rfftfreq(len(tie), T)
    lf = (2 * math.pi / T) ** 2 * sx
    # The chart's scale, checked against the histogram: a cycle's length is
    # the change in the wander from one edge to the next, so weighting the
    # spectrum by what one cycle sees, 4 sin^2(pi f T), must give back the
    # cycle spread measured straight from the edges. (Summing the spectrum
    # unweighted is not a check: most of the wander is slow, and the window
    # that keeps the spectrum clean also mutes the run's two ends.)
    sig_spec = math.sqrt(2 * (sx[1:] * 4 * np.sin(math.pi * f[1:] * T) ** 2)
                         .sum() * (f[1] - f[0]))
    if abs(sig_spec - sig) > 0.05 * sig:
        raise SystemExit("the phase-noise spectrum gives back a cycle spread of "
                         "%.2f ps, the edges %.2f ps: its scale is wrong"
                         % (sig_spec * 1e12, sig * 1e12))

    def free(fr, s=sig):
        # the oscillator left alone: each cycle's error independent, so the
        # wander is their running sum; its spectrum, sampled once per cycle
        return (2 * math.pi / T) ** 2 * s ** 2 * T / (
            4 * np.sin(math.pi * fr * T) ** 2)

    # log-spaced points, 10 per decade, at least 3 spectral samples each,
    # starting clear of the window's own lowest bins
    lo = 3
    edges = np.logspace(math.log10(f[lo]), math.log10(f[-1]), 1 + int(
        10 * math.log10(f[-1] / f[lo])))
    pts, cur = [], []
    k = lo
    for b in edges[1:]:
        while k < len(f) and f[k] <= b:
            cur.append(k)
            k += 1
        if len(cur) >= 3:
            fc = math.exp(np.log(f[cur]).mean())
            pts.append((fc, 10 * math.log10(lf[cur].mean()),
                        10 * math.log10(free(fc)), len(cur)))
            cur = []
    if cur:
        fc = math.exp(np.log(f[cur]).mean())
        pts.append((fc, 10 * math.log10(lf[cur].mean()),
                    10 * math.log10(free(fc)), len(cur)))

    diffs = [(fc, l - fr, c) for fc, l, fr, c in pts]
    pk = max(diffs, key=lambda x: x[1])
    after = [x for x in diffs if x[0] > pk[0]]
    fx = next((x[0] for x in after if abs(x[1]) < 2.0), None)
    hi_band = [x[1] for x in diffs if fx and x[0] >= fx]

    # the reference rate: a once-per-cycle kick would show as a spike there
    f_ref = 1 / t_ref
    i = int(np.argmin(abs(f - f_ref)))
    nb = [x for x in range(i - 20, i + 21) if abs(x - i) > 2 and 0 < x < len(f)]
    spur_db = 10 * math.log10(lf[i] / np.median(lf[nb]))

    return {
        "n": len(per), "pm": pm, "sig": sig, "skew": skew, "kurt": kurt,
        "lag1": lag1, "per": per, "T": T, "f0": 1 / T, "f_ref": f_ref,
        "tie_rms": tie_rms, "tie_pp": np.ptp(tie), "pe_rms": pe_rms,
        "pe_mean": pe.mean(), "n_pe": len(pe), "drift": drift,
        "sig_spec": sig_spec, "span": e[-1] - e[0], "df": f[1] - f[0],
        "pts": pts, "peak": pk, "fx": fx,
        "hi_mean": float(np.mean(hi_band)) if hi_band else None,
        "hi_max": float(np.max(np.abs(hi_band))) if hi_band else None,
        "low": diffs[0], "spur_db": spur_db, "meas": meas, "free": free,
        "nyq": f[-1],
    }


def _histogram(a):
    per, pm, sig, n = a["per"] * 1e12, a["pm"] * 1e12, a["sig"] * 1e12, a["n"]
    bw = 2.0
    x0 = math.floor((per.min() - 2 * bw) / bw) * bw
    x1 = math.ceil((per.max() + 2 * bw) / bw) * bw
    cnt, be = np.histogram(per, bins=np.arange(x0, x1 + bw / 2, bw))
    meas = a["meas"]
    s_t = meas[0] * 1e12 if meas else None
    gauss = lambda x, s: n * bw / (s * math.sqrt(2 * math.pi)) * math.exp(
        -0.5 * ((x - pm) / s) ** 2)
    ymax = max(cnt.max(), gauss(pm, sig), gauss(pm, s_t) if s_t else 0) * 1.12
    step = [10, 20, 25, 50, 100, 200, 250, 500][0]
    for s in (10, 20, 25, 50, 100, 200, 250, 500):
        if ymax / s <= 6:
            step = s
            break
    ymax = math.ceil(ymax / step) * step
    pw, ph = W - ML - MR, H - MT - MB
    X = lambda x: ML + (x - x0) / (x1 - x0) * pw
    Y = lambda y: MT + ph - y / ymax * ph
    g = []
    for k in range(0, int(ymax) + 1, step):
        g.append('<line x1="%d" x2="%d" y1="%.1f" y2="%.1f" stroke="var(--grid)"/>'
                 % (ML, W - MR, Y(k), Y(k)))
        g.append(_txt(ML - 8, Y(k) + 4, "%d" % k, "end", 12))
    xt = 10 if (x1 - x0) < 140 else 20
    for k in range(int(math.ceil(x0 / xt) * xt), int(x1) + 1, xt):
        g.append('<line x1="%.1f" x2="%.1f" y1="%d" y2="%d" stroke="var(--grid)"/>'
                 % (X(k), X(k), MT, MT + ph))
        g.append(_txt(X(k), H - MB + 18, "%d" % k, "middle", 12))
    g.append(_txt(ML + pw / 2, H - 8, "length of one oscillator cycle (ps)",
                  "middle", 13))
    g.append(_txt(16, MT + ph / 2, "cycles", "middle", 13,
                  extra=' transform="rotate(-90 16 %.1f)"' % (MT + ph / 2)))
    bars = []
    for c, a0, a1 in zip(cnt, be[:-1], be[1:]):
        xa, xb = X(a0) + 1, X(a1) - 1
        tip = "%.0f to %.0f ps: %d cycles" % (a0, a1, c)
        if c:
            bars.append('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" '
                        'fill="var(--model)" fill-opacity="0.55"/>'
                        % (xa, Y(c), xb - xa, Y(0) - Y(c)))
        bars.append('<rect class="hit" x="%.1f" y="%d" width="%.1f" height="%d">'
                    '<title>%s</title></rect>' % (X(a0), MT, X(a1) - X(a0), ph,
                                                  _e(tip)))
    xs = np.linspace(x0, x1, 241)

    def curve(s, color, dash):
        p = " ".join("%.1f,%.1f" % (X(x), Y(gauss(x, s))) for x in xs)
        return ('<polyline points="%s" fill="none" stroke="var(--%s)" '
                'stroke-width="2"%s/>' % (p, color,
                                          ' stroke-dasharray="6 4"' if dash else ""))
    lines = [curve(sig, "ink", True)]
    if s_t:
        lines.append(curve(s_t, "circuit", False))
    # the +-1 sigma span, drawn where the model's bell curve crosses it
    yb = Y(gauss(pm + sig, sig))
    lines.append('<line x1="%.1f" x2="%.1f" y1="%.1f" y2="%.1f" '
                 'stroke="var(--ink)" stroke-width="1.5"/>'
                 % (X(pm - sig), X(pm + sig), yb, yb))
    for xx in (pm - sig, pm + sig):
        lines.append('<line x1="%.1f" x2="%.1f" y1="%.1f" y2="%.1f" '
                     'stroke="var(--ink)" stroke-width="1.5"/>'
                     % (X(xx), X(xx), yb - 5, yb + 5))
    lines.append(_txt(X(pm + sig) + 8, yb + 4, "±%.2f ps rms" % sig, "start",
                      13, "var(--ink)"))
    lines.append('<line x1="%.1f" x2="%.1f" y1="%d" y2="%d" stroke="var(--ink)" '
                 'stroke-width="1" stroke-opacity=".5"/>' % (X(pm), X(pm), MT, MT + ph))
    lines.append(_txt(X(pm) + 6, MT + 14, "average %.1f ps" % pm, "start", 13,
                      "var(--ink)"))
    svg = ('<svg viewBox="0 0 %d %d" role="img" aria-label="histogram of %d '
           'oscillator cycle lengths">%s%s%s</svg>'
           % (W, H, n, "".join(g), "".join(bars), "".join(lines)))
    legend = [("bar", "model", "cycles in the recorded run (model)"),
              ("dash", "ink", "bell curve with the same spread, %.2f ps" % sig)]
    if s_t:
        legend.append(("line", "circuit",
                       "bell curve with the transistor oscillator's spread, "
                       "%.2f ps" % s_t))
    rows = [("%.0f to %.0f" % (a0, a1), c) for c, a0, a1 in zip(cnt, be[:-1], be[1:])]
    return svg, _legend(legend), _table(["cycle length (ps)", "cycles"], rows)


def _phase_noise(a):
    pts, free, nyq = a["pts"], a["free"], a["nyq"]
    fmin = 10 ** math.floor(math.log10(pts[0][0]))
    fmax = nyq
    lx0, lx1 = math.log10(fmin), math.log10(fmax)
    fr = np.logspace(math.log10(pts[0][0] * 0.8), math.log10(fmax * 0.995), 200)
    fl = 10 * np.log10(free(fr))
    vals = [p[1] for p in pts] + list(fl)
    y0 = math.floor((min(vals) - 3) / 10) * 10
    y1 = math.ceil((max(vals) + 3) / 10) * 10
    pw, ph = W - ML - MR, H - MT - MB
    X = lambda f: ML + (math.log10(f) - lx0) / (lx1 - lx0) * pw
    Y = lambda y: MT + (y1 - y) / (y1 - y0) * ph
    g = []
    for y in range(int(y0), int(y1) + 1, 10):
        g.append('<line x1="%d" x2="%d" y1="%.1f" y2="%.1f" stroke="var(--grid)"/>'
                 % (ML, W - MR, Y(y), Y(y)))
        g.append(_txt(ML - 8, Y(y) + 4, "%d" % y, "end", 12))
    d = 10 ** math.floor(lx0)
    while d <= fmax * 1.0001:
        for m in (1, 2, 5):
            fv = d * m
            if fmin <= fv <= fmax * 1.0001:
                g.append('<line x1="%.1f" x2="%.1f" y1="%d" y2="%d" '
                         'stroke="var(--grid)"%s/>'
                         % (X(fv), X(fv), MT, MT + ph,
                            "" if m == 1 else ' stroke-opacity=".6"'))
                lab = ("%g MHz" % (fv / 1e6)) if m == 1 else "%g" % (fv / 1e6)
                g.append(_txt(X(fv), H - MB + 18, lab, "middle", 12))
        d *= 10
    g.append(_txt(ML + pw / 2, H - 8, "how far from the %.0f MHz tone (offset "
                  "frequency, log scale)" % (a["f0"] / 1e6), "middle", 13))
    g.append(_txt(16, MT + ph / 2, "phase noise (dBc/Hz)", "middle", 13,
                  extra=' transform="rotate(-90 16 %.1f)"' % (MT + ph / 2)))
    # the reference rate
    xr = X(a["f_ref"])
    g.append('<line x1="%.1f" x2="%.1f" y1="%d" y2="%d" stroke="var(--muted)" '
             'stroke-dasharray="2 3"/>' % (xr, xr, MT, MT + ph))
    g.append(_txt(xr + 5, MT + 14, "reference rate, %.1f MHz" % (a["f_ref"] / 1e6),
                  "start", 12))
    line_free = " ".join("%.1f,%.1f" % (X(f), Y(y)) for f, y in zip(fr, fl))
    s = ['<polyline points="%s" fill="none" stroke="var(--vin)" stroke-width="2" '
         'stroke-dasharray="7 5"/>' % line_free]
    s.append('<polyline points="%s" fill="none" stroke="var(--model)" '
             'stroke-width="2"/>'
             % " ".join("%.1f,%.1f" % (X(p[0]), Y(p[1])) for p in pts))
    for fc, l, lfr, c in pts:
        rough = c < 10
        tip = ("%.3g MHz: %.1f dBc/Hz, %+.1f dB against the oscillator alone "
               "(%d spectral samples%s)" % (fc / 1e6, l, l - lfr, c,
                                            ", rough" if rough else ""))
        s.append('<circle cx="%.1f" cy="%.1f" r="4" fill="%s" stroke="var(--model)" '
                 'stroke-width="2"/>' % (X(fc), Y(l),
                                         "var(--bg)" if rough else "var(--model)"))
        s.append('<circle class="hit" cx="%.1f" cy="%.1f" r="11"><title>%s</title>'
                 '</circle>' % (X(fc), Y(l), _e(tip)))
    # direct labels: the peaking point, and the free-running line's end
    pf, pd = a["peak"][0], a["peak"][1]
    pl = next(p[1] for p in pts if p[0] == pf)
    s.append(_txt(X(pf) + 10, Y(pl) - 8, "loop overshoots, %+.1f dB" % pd,
                  "start", 13, "var(--ink)"))
    s.append(_txt(X(fr[-1]) - 4, Y(fl[-1]) + 20, "oscillator left alone",
                  "end", 13, "var(--ink)"))
    svg = ('<svg viewBox="0 0 %d %d" role="img" aria-label="phase noise of the '
           'locked oscillator against the oscillator left alone">%s%s</svg>'
           % (W, H, "".join(g), "".join(s)))
    legend = _legend([
        ("line", "model", "the locked oscillator in the recorded run (model)"),
        ("dash", "vin", "the oscillator left alone, from its %.2f ps cycle spread"
         % (a["sig"] * 1e12)),
        ("ring", "model", "hollow: fewer than 10 spectral samples, read to about "
         "±5 dB")])
    rows = [("%.4g" % (fc / 1e6), "%.1f" % l, "%.1f" % lfr, "%+.1f" % (l - lfr), c)
            for fc, l, lfr, c in pts]
    table = _table(["offset (MHz)", "locked (dBc/Hz)", "left alone (dBc/Hz)",
                    "difference (dB)", "spectral samples"], rows)
    return svg, legend, table


STYLE = """<style>
.fig { margin: 30px 0 8px; }
.fig h2 { font-size: 17px; margin: 0 0 4px; }
.fig .lead { color: var(--muted); margin: 0 0 8px; max-width: 78ch; }
.fig svg { display: block; width: 100%; height: auto; margin: 6px 0 4px;
  font-family: inherit; font-variant-numeric: tabular-nums; }
.fig .hit { fill: transparent; }
.fig .hit:hover { fill: var(--sel); }
.fig p.cap { margin: 8px 0; max-width: 78ch; }
.fig details { font-size: 13px; color: var(--muted); margin: 6px 0; }
.fig table { border-collapse: collapse; margin: 6px 0; font-variant-numeric: tabular-nums; }
.fig th, .fig td { text-align: right; padding: 2px 10px; border-bottom: 1px solid var(--grid); }
.fig th { color: var(--ink); font-weight: 600; }
</style>"""


def figures_html(a):
    """The two charts and their words, as one block of HTML for the page."""
    sig, pm, n = a["sig"] * 1e12, a["pm"] * 1e12, a["n"]
    meas = a["meas"]
    h_svg, h_leg, h_tab = _histogram(a)
    p_svg, p_leg, p_tab = _phase_noise(a)

    shape = ("a bell curve with no long tails (lopsidedness %.2f, tail weight "
             "%+.2f against a bell curve's 0)" % (a["skew"], a["kurt"])
             if abs(a["skew"]) < 0.2 and abs(a["kurt"]) < 0.5 else
             "NOT quite a bell curve (lopsidedness %.2f, tail weight %+.2f "
             "against a bell curve's 0)" % (a["skew"], a["kurt"]))
    cap1 = [
        "Every one of the %d oscillator cycles after the first microsecond, "
        "sorted by how long it lasted. On average a cycle lasts %.1f ps. The "
        "noisy supply makes some cycles a little shorter and some a little "
        "longer, by %.2f ps rms (%.2f%% of a cycle). The bars make %s, which "
        "is what many small, unrelated nudges add up to. Each cycle's error "
        "is also almost unrelated to the one before it (correlation %.3f, "
        "where 1 would mean always the same)." % (n, pm, sig, sig / pm * 100,
                                                  shape, a["lag1"]),
    ]
    if meas:
        s_t, unc, cyc = meas[0] * 1e12, meas[1], meas[2]
        rel = (sig - s_t) / s_t
        cap1.append(
            "The solid curve is the spread spice2rnm measured on the transistor "
            "oscillator under the same supply noise: %.2f ps rms over %d cycles, "
            "about %.0f%% uncertain. Only its width was measured, not its shape, "
            "so it is drawn as a bell curve around the same average. The model's "
            "spread is %.1f%% %s, %s that %.0f%%."
            % (s_t, cyc, unc * 100, abs(rel) * 100,
               "narrower" if rel < 0 else "wider",
               "inside" if abs(rel) <= unc else "a little beyond", unc * 100))

    pk_f, pk_d = a["peak"][0], a["peak"][1]
    lo_f, lo_d, lo_c = a["low"]
    cap2 = [
        "Picture each oscillator edge next to where a perfect %.3f MHz clock, "
        "locked to the reference, would put it. The gap wanders. This chart "
        "splits that wander by how fast it comes and goes: slow wander on the "
        "left, fast on the right. The height is how much of it there is, "
        "against the oscillator's own tone (the real name is single-sideband "
        "phase noise, in dBc/Hz)." % (a["f0"] / 1e6),
        "The dashed line is the oscillator left alone, with nothing steering "
        "it. It comes from the %.2f ps cycle spread alone: with each cycle's "
        "error independent (the histogram above), the gap is their running "
        "sum, so it drifts further the longer you wait, and the line rises "
        "toward slow wander.%s"
        % (sig, (" spice2rnm's transistor measurement (%.2f ps) would put this "
                 "line %.1f dB higher." % (meas[0] * 1e12, 20 * math.log10(
                     meas[0] / a["sig"]))) if meas else ""),
    ]
    if a["fx"]:
        cap2.append(
            "Fast wander rides straight through. From %.2g MHz up the points "
            "sit on the dashed line (on average %+.1f dB, never more than "
            "%.1f dB away): the loop corrects only once per reference cycle, "
            "and gently, so it cannot catch anything that quick."
            % (a["fx"] / 1e6, a["hi_mean"], a["hi_max"]))
    if pk_d > 3:
        cap2.append(
            "Near %.2g MHz the points rise %.1f dB ABOVE the line: there the "
            "loop's corrections arrive late enough to push the wrong way for a "
            "while, so it adds noise instead of removing it (the real name is "
            "jitter peaking). It says the loop is lightly damped, and where "
            "its bandwidth is." % (pk_f / 1e6, pk_d))
    if lo_d < 0:
        cap2.append(
            "Slower than that the loop wins: at %.2g MHz the points are %.1f dB "
            "under the line, and the edges do not drift away over the run. Each "
            "sits on "
            "average %.0f ps rms from its ideal place (%.0f%% of one cycle). "
            "The detector sees the same thing between the divided clock and "
            "the reference, %.0f ps rms over %d reference cycles, a separate "
            "reading from separate nets that the page is refused without."
            % (lo_f / 1e6, -lo_d, a["tie_rms"] * 1e12,
               a["tie_rms"] / a["T"] * 100, a["pe_rms"] * 1e12, a["n_pe"]))
    # One spectral sample of noise is exponentially distributed, so it
    # exceeds r times its neighbours' median with odds 2^-r.
    r = 10 ** (a["spur_db"] / 10)
    odds = 2.0 ** -r
    if odds > 0.01:
        verdict = ("no clear spike: that spectral sample sits %+.1f dB from "
                   "its neighbours' middle value, which noise alone does about "
                   "1 time in %.0f" % (a["spur_db"], 1 / odds))
    elif odds > 0.001:
        verdict = ("perhaps a small one: that spectral sample sits %+.1f dB "
                   "over its neighbours' middle value, which noise alone does "
                   "about 1 time in %.0f" % (a["spur_db"], 1 / odds))
    else:
        verdict = ("there IS one: that spectral sample stands %.1f dB over its "
                   "neighbours' middle value, which noise alone almost never "
                   "does" % a["spur_db"])
    cap2.append(
        "At the %.1f MHz reference rate, where a charge pump's once-per-cycle "
        "kick would show as a spike (a reference spur), there is %s."
        % (a["f_ref"] / 1e6, verdict))
    cap2.append(
        "Limits. The run is %s long, so the slowest wander it can show is "
        "about %.2g MHz, and the hollow points rest on few spectral samples "
        "each: read them to about ±5 dB. The only noise anywhere is the "
        "supply noise the netlist states; the transistors' own noise is not "
        "in the run, nor in spice2rnm's measurement. And this is the model "
        "loop: no transistor loop was run long enough to draw the same chart, "
        "so this is not a comparison against the circuit. The chart's scale "
        "is checked: weighted the way a single cycle sees it, it gives back "
        "%.2f ps of cycle spread against the %.2f ps in the histogram (the "
        "page is refused if they differ by more than 5%%)."
        % ("%.1f µs" % (a["span"] * 1e6), a["df"] * 3 / 1e6,
           a["sig_spec"] * 1e12, a["sig"] * 1e12))

    def fig(title, lead, legend, svg, caps, table, tname):
        return ('\n<section class="fig">\n<h2>%s</h2>\n<p class="lead">%s</p>\n'
                '%s\n%s\n%s\n<details><summary>%s</summary>%s</details>\n'
                '</section>' % (_e(title), _e(lead), legend, svg,
                                "\n".join('<p class="cap">%s</p>' % _e(c)
                                          for c in caps), _e(tname), table))
    return (STYLE
            + fig("How long each oscillator cycle lasts",
                  "Cycle-to-cycle jitter, as a histogram. Hover a bar for its "
                  "count.", h_leg, h_svg, cap1, h_tab, "The bars as a table")
            + fig("Phase noise: the same timing errors, slow to fast",
                  "Hover a point for its numbers. Each point averages the "
                  "spectrum over a tenth of a decade.", p_leg, p_svg, cap2,
                  p_tab, "The points as a table"))
