#!/usr/bin/env python3
"""Streckengenerator für Kurvenfieber.

Strecken werden als "Schildkröten-Pfad" beschrieben (Gerade, Links-/Rechtsbogen mit Radius und Winkel).
Das Skript schließt den Rundkurs, berechnet Bereiche (Untergrund, Begrenzung, Tunnel, Wasser, Kanonen ...)
als Anteile der Runde und schreibt data/tracks.json, das track.gd beim Start lädt.
Aufruf:  python3 tools/trackgen.py [--plot DIR]
"""
import json, math, sys, os, re

STEP = 2.5          # Abstand der Mittellinienpunkte (m)
CLEAR = 25.0        # Mindestabstand zweier Streckenteile ohne Höhenunterschied (Wand zu Wand)
BRIDGE_DH = 6.0     # ab diesem Höhenunterschied darf sich die Strecke kreuzen (Brücke)
RANGE_KEYS = ["surf", "bounds", "tunnel", "water", "cannon"]



def _prof_h(prof, f):
    """Höhe an Anteil f wie Track._profile (Smoothstep zwischen Stützpunkten)."""
    f = f % 1.0
    for a, b in zip(prof, prof[1:]):
        if a[0] <= f <= b[0]:
            u = (f - a[0]) / max(1e-4, b[0] - a[0])
            return a[1] + (b[1] - a[1]) * u * u * (3 - 2 * u)
    return prof[-1][1] if prof else 0.0


def _extend_water(w, prof):
    """Wasserabschnitt bis dorthin ausdehnen, wo die Straße über den höchsten Wasserstand
    steigt: so endet das Wasser an einem Ufer statt mitten in der Luft (08.12.)."""
    top = max([w[2]] + (list(w[3]) if len(w) > 3 else []))
    f0, f1 = w[0], w[1]
    step = 0.001
    for _ in range(50):
        if _prof_h(prof, f0 - step) < top - 0.05:
            f0 -= step
        else:
            break
    for _ in range(50):
        if _prof_h(prof, f1 + step) < top - 0.05:
            f1 += step
        else:
            break
    return [round(f0, 5), round(f1, 5)] + w[2:]

def S(length, **o):  # noqa
    return ("S", float(length), 0.0, o)


def L(r, ang, **o):
    return ("L", float(r), float(ang), o)


def R(r, ang, **o):
    return ("R", float(r), float(ang), o)


def AUTO(r, **o):
    """Schließt den Pfad automatisch: Gerade, Bogen mit Radius r, Gerade bis zum Ziel."""
    return ("AUTO", float(r), 0.0, o)


def P(x, y, r=20.0, **o):
    """Wegpunkt für poly(): Ecke mit Radius r, Optionen gelten für Ecke und das folgende Teilstück."""
    return (float(x), float(y), float(r), o)


def poly(pts):
    """Rundkurs aus Wegpunkten: gerade Teilstücke, an jedem Punkt ein Bogen mit Radius r (tangential).
    Punkt 0 ist der Start (keine Ecke): der letzte Punkt, Punkt 0 und Punkt 1 müssen auf einer Linie liegen.
    Gibt Schildkröten-Segmente zurück, Start bei (x0, y0) mit Richtung zu Punkt 1 (siehe start_of)."""
    n = len(pts)
    segs = []
    def dirv(a, b):
        dx, dy = b[0] - a[0], b[1] - a[1]
        l = math.hypot(dx, dy)
        return dx / l, dy / l, l
    tl = [0.0] * n
    turn = [0.0] * n
    for i in range(1, n):
        a, b, c = pts[i - 1], pts[i], pts[(i + 1) % n]
        d0 = dirv(a, b)
        d1 = dirv(b, c)
        cr = d0[0] * d1[1] - d0[1] * d1[0]
        dt = math.atan2(cr, d0[0] * d1[0] + d0[1] * d1[1])
        turn[i] = dt
        tl[i] = b[2] * math.tan(abs(dt) / 2)
    for i in range(n):
        a, b = pts[i], pts[(i + 1) % n]
        l = dirv(a, b)[2] - tl[i] - (tl[(i + 1) % n] if (i + 1) % n != 0 else 0.0)
        if l < -0.01:
            raise ValueError("Wegpunkte %d-%d zu nah für die Radien (%.1f m fehlen)" % (i, (i + 1) % n, -l))
        o = dict(a[3])
        o.pop("corner", None)
        oc = dict(a[3].get("corner", {}))
        if i > 0 and abs(turn[i]) > 1e-4:
            co = {k: v for k, v in a[3].items() if k not in ("mark", "mark0", "corner", "h")}
            co.update(oc)
            segs.append(("R" if turn[i] > 0 else "L", a[2], math.degrees(abs(turn[i])), co))
        if l > 0.01:
            segs.append(("S", l, 0.0, o))
    return segs


def start_of(pts):
    d = math.degrees(math.atan2(pts[1][1] - pts[0][1], pts[1][0] - pts[0][0]))
    return (pts[0][0], pts[0][1], d)


def resolve_auto(x, y, hdg_deg, segs, tx, ty, thdg):
    """Ersetzt ein AUTO-Segment durch Gerade + Bogen + Gerade, sodass Ziel-Pose erreicht wird."""
    k = [i for i, sg in enumerate(segs) if sg[0] == "AUTO"]
    if not k:
        return segs
    k = k[0]
    pre, post = segs[:k], segs[k + 1:]
    if post:
        raise ValueError("AUTO muss das letzte Segment sein")
    pts, bb = integrate(x, y, hdg_deg, pre)
    px, py, ph = pts[-1]
    if os.environ.get("POSES"):
        for idx, o in bb:
            p = pts[idx]
            print("      seg-ende (%.0f, %.0f) hdg %.0f  %s" % (p[0], p[1], math.degrees(p[2]) % 360, o.get("mark", "")))
    r = segs[k][1]
    o = segs[k][3]
    dth = math.atan2(math.sin(thdg - ph), math.cos(thdg - ph))
    # Bogenverschiebung bei Start-Heading ph
    sign = 1.0 if dth >= 0 else -1.0
    th = abs(dth)
    # Mittelpunkt relativ: rechts (sign=1) -> Normale (-sin, cos)
    nx, ny = -math.sin(ph) * sign, math.cos(ph) * sign
    cx, cy = nx * r, ny * r
    ex = cx + (-nx) * r * math.cos(th) + math.cos(ph) * r * math.sin(th)
    ey = cy + (-ny) * r * math.cos(th) + math.sin(ph) * r * math.sin(th)
    u0 = (math.cos(ph), math.sin(ph))
    u1 = (math.cos(thdg), math.sin(thdg))
    bx, by = tx - px - ex, ty - py - ey
    det = u0[0] * u1[1] - u0[1] * u1[0]
    if abs(det) < 1e-6:
        a = (bx * u0[0] + by * u0[1]) / 2
        b = a
    else:
        a = (bx * u1[1] - by * u1[0]) / det
        b = (u0[0] * by - u0[1] * bx) / det
    print("    AUTO: Gerade %.1f m, Bogen r=%.0f %.0f°, Gerade %.1f m" % (a, r, math.degrees(dth), b))
    if a < 0 or b < 0:
        print("    WARNUNG: AUTO braucht negative Gerade, Entwurf anpassen")
    seq = []
    o1 = dict(o)
    mk = o1.pop("mark", None)
    if a > 0.5:
        seq.append(("S", a, 0.0, dict(o1)))
    seq.append(("R" if sign > 0 else "L", r, math.degrees(th), dict(o1)))
    if b > 0.5:
        seq.append(("S", b, 0.0, dict(o1)))
    if mk:
        seq[-1][3]["mark"] = mk
    if "h" in o:
        for sg in seq[:-1]:
            sg[3].pop("h", None)
    return pre + seq


def integrate(x, y, hdg_deg, segs):
    """Gibt fein abgetastete Punkte (x, y, heading) und Segmentgrenzen (Index, opts) zurück."""
    h = math.radians(hdg_deg)
    pts = [(x, y, h)]
    bounds = []
    for kind, a, b, o in segs:
        if kind == "S":
            n = max(1, int(round(a / 0.5)))
            for _ in range(n):
                x += math.cos(h) * a / n
                y += math.sin(h) * a / n
                pts.append((x, y, h))
        else:
            sign = 1.0 if kind == "R" else -1.0   # y nach unten (Godot z): rechts = +Winkel
            arc = a * math.radians(b)
            n = max(2, int(round(arc / 0.5)))
            dh = sign * math.radians(b) / n
            for _ in range(n):
                # Sehne entlang des Bogens
                hm = h + dh / 2
                x += math.cos(hm) * arc / n
                y += math.sin(hm) * arc / n
                h += dh
                pts.append((x, y, h))
        bounds.append((len(pts) - 1, o))
    return pts, bounds


def close_path(pts, target, target_h=None, loop=True):
    """Verteilt den Schließfehler gleichmäßig über die Bogenlänge."""
    ex = target[0] - pts[-1][0]
    ey = target[1] - pts[-1][1]
    d = [0.0]
    for i in range(1, len(pts)):
        d.append(d[-1] + math.hypot(pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1]))
    tot = d[-1]
    out = [(p[0] + ex * d[i] / tot, p[1] + ey * d[i] / tot, p[2]) for i, p in enumerate(pts)]
    herr = 0.0
    if target_h is not None:
        herr = math.degrees(math.atan2(math.sin(target_h - pts[-1][2]), math.cos(target_h - pts[-1][2])))
    return out, math.hypot(ex, ey), herr, d


def resample(pts, d, step=STEP, closed=True):
    tot = d[-1]
    n = max(4, int(round(tot / step)))
    out = []
    j = 0
    for k in range(n + (0 if closed else 1)):
        s = tot * k / n
        while j < len(d) - 2 and d[j + 1] < s:
            j += 1
        u = (s - d[j]) / max(1e-6, d[j + 1] - d[j])
        out.append((pts[j][0] + (pts[j + 1][0] - pts[j][0]) * u, pts[j][1] + (pts[j + 1][1] - pts[j][1]) * u))
    return out


def seg_fracs(bounds, d):
    """Anteil (0..1) jeder Segmentgrenze."""
    tot = d[-1]
    res = []
    prev = 0.0
    for idx, o in bounds:
        f = d[idx] / tot
        res.append((prev, f, o))
        prev = f
    return res


def ranges(fr, key, default=None):
    out = []
    for f0, f1, o in fr:
        v = o.get(key, default)
        if v is None or v is False:
            continue
        if out and out[-1][-1] == v and abs(out[-1][1] - f0) < 1e-6:
            out[-1][1] = f1
        else:
            out.append([f0, f1, v])
    return out


def profile(fr, h0=0.0, h1=None):
    prof = [[0.0, h0]]
    for f0, f1, o in fr:
        if "h" in o:
            prof.append([round(f1, 5), float(o["h"])])
    if prof[-1][0] < 1.0:
        prof.append([1.0, h1 if h1 is not None else h0])
    else:
        prof[-1][1] = h1 if h1 is not None else prof[-1][1]
    return prof


def prof_at(prof, f):
    for k in range(len(prof) - 1):
        a, b = prof[k], prof[k + 1]
        if a[0] <= f <= b[0]:
            u = (f - a[0]) / max(1e-6, b[0] - a[0])
            return a[1] + (b[1] - a[1]) * u * u * (3 - 2 * u)
    return prof[-1][1]


def marks(fr):
    m = {}
    for f0, f1, o in fr:
        if "mark" in o:
            m[o["mark"]] = f1
        if "mark0" in o:
            m[o["mark0"]] = f0
    return m


def plot_raw(t, path):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    x, y, hd = t["start"]
    segs = [sg for sg in t["segs"] if sg[0] != "AUTO"]
    pts, bb = integrate(x, y, hd, segs)
    fig, ax = plt.subplots(figsize=(9, 9))
    ax.plot([p[0] for p in pts], [p[1] for p in pts], "b-", lw=2)
    for k, (idx, o) in enumerate(bb):
        p = pts[idx]
        ax.annotate("%d h%s %s" % (k, o.get("h", ""), o.get("mark", "")), (p[0], p[1]), fontsize=8)
    ax.arrow(x, y, 30 * math.cos(math.radians(hd)), 30 * math.sin(math.radians(hd)), width=4, color="g")
    ax.set_aspect("equal")
    ax.invert_yaxis()
    ax.grid(alpha=0.3)
    fig.savefig(path, dpi=70)
    plt.close(fig)


def build(t):
    x, y, hd = t["start"]
    t["segs"] = resolve_auto(x, y, hd, t["segs"], x, y, math.radians(hd))
    raw, bnd = integrate(x, y, hd, t["segs"])
    turn = math.degrees(raw[-1][2] - raw[0][2])
    pts, err, herr, d = close_path(raw, (x, y), math.radians(hd))
    fr = seg_fracs(bnd, d)
    P = resample(pts, d)
    Lm = d[-1]
    mk = marks(fr)
    out = {k: v for k, v in t.items() if k not in ("segs", "start", "branch_defs", "pit_def", "pads_def", "boxes_def", "obst_def", "jumps_def", "traps_def", "warps_def", "wp")}
    out["pts"] = [[round(p[0], 2), round(p[1], 2)] for p in P]
    out["profile"] = profile(fr)
    out["surface"] = ranges(fr, "surf", "asphalt")
    bl = []
    for f0, f1, o in fr:
        b = o.get("b", None)
        left = o.get("bl", b if b else t.get("bounds_default", "bande"))
        right = o.get("br", b if b else t.get("bounds_default", "bande"))
        if bl and bl[-1][2] == left and bl[-1][3] == right and abs(bl[-1][1] - f0) < 1e-6:
            bl[-1][1] = f1
        else:
            bl.append([f0, f1, left, right])
    out["bounds"] = bl
    out["open"] = [[r[0], r[1]] for r in bl if r[2] == "offen" or r[3] == "offen"]
    out["tunnels"] = [[r[0], r[1]] for r in ranges(fr, "tunnel")]
    out["water"] = []
    for r in ranges(fr, "water"):
        w = [r[0], r[1], float(r[2])]
        for f0, f1, o in fr:
            if "flood" in o and f0 >= r[0] - 1e-6 and f1 <= r[1] + 1e-6:
                w.append([float(v) for v in o["flood"]])
                break
        out["water"].append(_extend_water(w, out["profile"]))
    out["cannons"] = [[r[0], r[1], float(r[2])] for r in ranges(fr, "cannon")]
    def fm(v):
        if isinstance(v, str) and v.startswith("m:"):
            return (float(v[2:]) / Lm) % 1.0
        if isinstance(v, str):
            m = re.match(r"^(\w+)([+-]\d+(?:\.\d+)?)$", v)
            if m and m.group(1) in mk:
                return (mk[m.group(1)] + float(m.group(2)) / Lm) % 1.0
            return mk[v]
        return float(v)
    pit = t.get("pit_def")
    if pit:
        out["pit"] = {"from": fm(pit["from"]), "to": fm(pit["to"]), "side": pit.get("side", 1), "style": pit.get("style", "rennstrecke")}
    out["pads"] = [[fm(p[0]), float(p[1])] for p in t.get("pads_def", [])]
    # Treibsand: Boost-Panel-Kette, von Panel zu Panel (ca. alle 30 m, abwechselnd links/rechts)
    for f0, f1, sname in out["surface"]:
        if sname != "treibsand":
            continue
        ln = (f1 - f0) * Lm
        k = 0
        u = 3.0
        while u < ln - 6.0:
            out["pads"].append([(f0 + u / Lm) % 1.0, 2.6 if k % 2 == 0 else -2.6])
            k += 1
            u += t.get("sand_pad_step", 30.0)
    out["jumps"] = []
    for j in t.get("jumps_def", []):
        jd = {"at": fm(j["at"]), "len": float(j.get("len", 14.0)), "h": float(j.get("h", 3.0))}
        for key in ("lat", "w", "gap"):
            if key in j:
                jd[key] = float(j[key])
        out["jumps"].append(jd)
    # 09.12.: Sonderabschnitte (Looping, Röhre) auf gerader, ebener Strecke
    out["warps"] = []
    for w in t.get("warps_def", []):
        wd = dict(w)
        wd["at"] = fm(w["at"])
        out["warps"].append(wd)
    out["traps"] = []
    for tr in t.get("traps_def", []):
        out["traps"].append({"kind": tr["kind"], "at": fm(tr["at"]), "side": int(tr.get("side", 1))})
    out["boxes"] = [fm(b) for b in t.get("boxes_def", [])]
    obs = []
    for o in t.get("obst_def", []):
        o2 = dict(o)
        o2["at"] = fm(o["at"])
        obs.append(o2)
    out["obstacles"] = obs
    if "traffic" in t:
        out["traffic"] = t["traffic"]
    out["length"] = round(Lm, 1)
    # Abzweigungen
    brs = []
    info = []
    for b in t.get("branch_defs", []):
        f0, f1 = fm(b["from"]), fm(b["to"])
        i0 = min(range(len(d)), key=lambda i: abs(d[i] / Lm - f0))
        i1 = min(range(len(d)), key=lambda i: abs(d[i] / Lm - f1))
        p0, p1 = pts[i0], pts[i1]
        # Ein-/Ausfahrt seitlich versetzt (Abkürzung zweigt am Rand scharf ab statt geradeaus)
        la0, la1 = float(b.get("lat0", 0.0)), float(b.get("lat1", 0.0))
        p0 = (p0[0] - math.sin(p0[2]) * la0, p0[1] + math.cos(p0[2]) * la0, p0[2])
        p1 = (p1[0] - math.sin(p1[2]) * la1, p1[1] + math.cos(p1[2]) * la1, p1[2])
        b["segs"] = resolve_auto(p0[0], p0[1], math.degrees(p0[2]), b["segs"], p1[0], p1[1], p1[2])
        braw, bb = integrate(p0[0], p0[1], math.degrees(p0[2]), b["segs"])
        bp, berr, bherr, bd = close_path(braw, (p1[0], p1[1]), p1[2], loop=False)
        bfr = seg_fracs(bb, bd)
        BP = resample(bp, bd, closed=False)
        h0 = prof_at(out["profile"], f0)
        h1 = prof_at(out["profile"], f1)
        br = {k: v for k, v in b.items() if k not in ("segs", "from", "to", "lat0", "lat1", "boxes_m", "blocks_m")}
        if "boxes_m" in b:   # Überraschungsboxen auf dem Abzweig (Meter ab Abzweig-Beginn)
            br["boxes"] = [round(m / bd[-1], 4) for m in b["boxes_m"]]
        if "blocks_m" in b:  # feste Hindernisse auf dem Abzweig: [Meter, Querlage, Länge, Breite, Art]
            br["blocks"] = [dict({"at": round(x[0] / bd[-1], 4), "lat": x[1], "len": x[2], "w": x[3], "kind": x[4]},
                                 **({"sperre": True} if len(x) > 5 and x[5] == "sperre" else {})) for x in b["blocks_m"]]
        br.update({"from": f0, "to": f1, "pts": [[round(p[0], 2), round(p[1], 2)] for p in BP],
                   "profile": profile(bfr, h0, h1), "surface": ranges(bfr, "surf", "asphalt"),
                   "length": round(bd[-1], 1)})
        bl = []
        for g0, g1, o in bfr:
            bv = o.get("b", None)
            left = o.get("bl", bv if bv else t.get("bounds_default", "bande"))
            right = o.get("br", bv if bv else t.get("bounds_default", "bande"))
            bl.append([g0, g1, left, right])
        br["bounds"] = bl
        br["tunnels"] = [[r[0], r[1]] for r in ranges(bfr, "tunnel")]
        br["water"] = [[r[0], r[1], float(r[2])] for r in ranges(bfr, "water")]
        brs.append(br)
        main_len = ((f1 - f0) % 1.0) * Lm
        info.append("  Abzweig %s: %.0f m statt %.0f m (Schließfehler %.1f m, %.1f°)" % (b.get("kind"), bd[-1], main_len, berr, bherr))
    out["branches"] = brs
    rep = "%s: %.0f m, Drehung %.1f°, Schließfehler %.1f m / %.1f°" % (t["name"], Lm, turn, err, herr)
    return out, rep, info, fr, d


def lint(out):
    """Prüft, ob Boxen/Panels/Fallen/Hindernisse auf Schanzen, Lücken, Kanonen oder offenen Kanten liegen."""
    Lm = out["length"]
    msgs = []
    busy = []
    for j in out.get("jumps", []):
        a = j["at"] * Lm
        busy.append((a - 6, a + j["len"] + j.get("gap", 0.0) + 12, "Schanze"))
    for c in out.get("cannons", []):
        busy.append((c[0] * Lm - 10, c[1] * Lm + 10, "Kanone"))
    def near(f, what):
        m = (f * Lm) % Lm
        for a, b, nm in busy:
            for off in (0, Lm, -Lm):
                if a <= m + off <= b:
                    msgs.append("%s bei %.0f m liegt auf %s" % (what, m, nm))
                    return
    for b in out.get("boxes", []):
        near(b, "Geschenke")
    for p in out.get("pads", []):
        near(p[0], "Panel")
    for o in out.get("obstacles", []):
        near(o["at"], o["kind"])
    for tr in out.get("traps", []):
        near(tr["at"], "Falle " + tr["kind"])
        for f0, f1, l, r in out["bounds"]:
            if f0 <= tr["at"] <= f1:
                side = r if tr["side"] > 0 else l
                if side in ("offen", "wasser", "feld", "strand"):
                    msgs.append("Falle %s bei %.0f m an Rand '%s'" % (tr["kind"], tr["at"] * Lm, side))
    st = sorted(set(round(x[0] * Lm) for x in [[j["at"]] for j in out.get("jumps", [])]))
    return msgs


def check(out):
    """Mindestabstand nicht benachbarter Abschnitte (gleiche Höhe)."""
    P = out["pts"]
    n = len(P)
    prof = out["profile"]
    H = [prof_at(prof, i / n) for i in range(n)]
    worst = (1e9, 0, 0)
    sep = int(70 / STEP)
    for i in range(0, n, 2):
        for j in range(i + sep, n, 2):
            if min(j - i, n - (j - i)) < sep:
                continue
            if abs(H[i] - H[j]) >= BRIDGE_DH:
                continue
            dd = math.hypot(P[i][0] - P[j][0], P[i][1] - P[j][1])
            if dd < worst[0]:
                worst = (dd, i / n, j / n)
    # Krümmung
    minr = 1e9
    at = 0
    for i in range(n):
        a = P[i - 2]
        b = P[i]
        c = P[(i + 2) % n]
        ab = math.hypot(b[0] - a[0], b[1] - a[1])
        bc = math.hypot(c[0] - b[0], c[1] - b[1])
        ca = math.hypot(a[0] - c[0], a[1] - c[1])
        cr = abs((b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]))
        if cr > 1e-6:
            r = ab * bc * ca / (2 * cr)
            if r < minr:
                minr = r
                at = i / n
    return worst, (minr, at)


def plot(out, path):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    P = out["pts"]
    n = len(P)
    fig, ax = plt.subplots(figsize=(10, 10))
    cols = {"asphalt": "#555", "pflaster": "#a0522d", "erde": "#8b6b3d", "sand": "#e0c070", "schnee": "#9cf", "beton": "#999", "holz": "#c96", "gras": "#5a5", "treibsand": "#a0702a"}
    for f0, f1, s in out["surface"]:
        i0, i1 = int(f0 * n), int(f1 * n)
        seg = P[i0:i1 + 1]
        ax.plot([p[0] for p in seg], [p[1] for p in seg], color=cols.get(s, "#555"), lw=4)
    for f0, f1 in out["tunnels"]:
        seg = P[int(f0 * n):int(f1 * n) + 1]
        ax.plot([p[0] for p in seg], [p[1] for p in seg], color="k", lw=8, alpha=0.4)
    for wd in out["water"]:
        f0, f1 = wd[0], wd[1]
        seg = P[int(f0 * n):int(f1 * n) + 1]
        ax.plot([p[0] for p in seg], [p[1] for p in seg], color="b", lw=10, alpha=0.3)
    for f0, f1, _ in out["cannons"]:
        seg = P[int(f0 * n):int(f1 * n) + 1]
        ax.plot([p[0] for p in seg], [p[1] for p in seg], color="r", lw=10, alpha=0.4)
    for f0, f1, l, r in out["bounds"]:
        if l == "offen" or r == "offen":
            seg = P[int(f0 * n):int(f1 * n) + 1]
            ax.plot([p[0] for p in seg], [p[1] for p in seg], color="orange", lw=1, ls=":")
    for b in out["branches"]:
        bp = b["pts"]
        ax.plot([p[0] for p in bp], [p[1] for p in bp], color="m" if b.get("kind") != "alternativ" else "g", lw=3, ls="--")
    if "pit" in out:
        pf = out["pit"]
        i0, i1 = int(pf["from"] * n), int(pf["to"] * n)
        idx = list(range(i0, i1 + 1)) if i1 >= i0 else list(range(i0, n)) + list(range(0, i1 + 1))
        ax.plot([P[i][0] for i in idx], [P[i][1] for i in idx], color="y", lw=12, alpha=0.4)
    prof = out["profile"]
    for k in range(0, 20):
        i = int(k / 20 * n)
        ax.annotate("%d%%\n%.0fm" % (k * 5, prof_at(prof, k / 20)), (P[i][0], P[i][1]), fontsize=7)
    for o in out["obstacles"]:
        i = int(o["at"] * n) % n
        ax.plot([P[i][0]], [P[i][1]], "rx", ms=12)
    for j in out.get("jumps", []):
        i = int(j["at"] * n) % n
        ax.plot([P[i][0]], [P[i][1]], "g^", ms=12)
    for tr in out.get("traps", []):
        i = int(tr["at"] * n) % n
        ax.plot([P[i][0]], [P[i][1]], "s", color="orange", ms=10)
    for b in out.get("boxes", []):
        i = int(b * n) % n
        ax.plot([P[i][0]], [P[i][1]], "c*", ms=10)
    for pd in out.get("pads", []):
        i = int(pd[0] * n) % n
        ax.plot([P[i][0]], [P[i][1]], ">", color="darkorange", ms=6)
    ax.plot([P[0][0]], [P[0][1]], "go", ms=10)
    ax.set_aspect("equal")
    ax.invert_yaxis()
    ax.set_title("%s  %.0f m" % (out["name"], out["length"]))
    ax.grid(alpha=0.3)
    fig.savefig(path, dpi=80)
    plt.close(fig)


def main():
    sys.path.insert(0, os.path.dirname(__file__))
    from track_defs import TRACKS
    plotdir = None
    if "--plot" in sys.argv:
        plotdir = sys.argv[sys.argv.index("--plot") + 1]
    only = None
    if "--only" in sys.argv:
        only = sys.argv[sys.argv.index("--only") + 1]
    res = []
    for t in TRACKS:
        if only and t["id"] != only:
            continue
        if plotdir:
            plot_raw(t, os.path.join(plotdir, t["id"] + "_raw.png"))
        out, rep, info, fr, d = build(t)
        w, mr = check(out)
        print(rep)
        for msg in lint(out):
            print("  WARNUNG: " + msg)
        for s in info:
            print(s)
        print("  engster Abstand %.1f m bei %.2f / %.2f, kleinster Radius %.1f m bei %.2f" % (w[0], w[1], w[2], mr[0], mr[1]))
        res.append(out)
        if plotdir:
            plot(out, os.path.join(plotdir, t["id"] + ".png"))
    if not only:
        root = os.path.join(os.path.dirname(__file__), "..", "data")
        os.makedirs(root, exist_ok=True)
        with open(os.path.join(root, "tracks.json"), "w") as f:
            json.dump(res, f, ensure_ascii=False, separators=(",", ":"))
        print("data/tracks.json geschrieben (%d Strecken)" % len(res))


if __name__ == "__main__":
    main()
