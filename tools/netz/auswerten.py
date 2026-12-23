#!/usr/bin/env python3
"""Wertet tests/net_mess.gd aus: auswerten.py server.csv client.csv
Ruckler = Bild, in dem ein Auto weniger als halb oder mehr als anderthalbmal so weit rückt, wie es nach
seinem Tempo müsste. Rückstand = wie alt die gezeigte Position gegenüber dem Server ist."""
import sys, bisect
import numpy as np

def lade(p):
    rows = [l.split(",") for l in open(p) if l.count(",") > 6]
    n = min(len(r) for r in rows)
    kopf = np.array([[float(x) for x in r[:6]] for r in rows])
    k = np.array([[[float(v) for v in c.split(";")] for c in r[6:n]] for r in rows])
    return kopf, k

def schritte(h, k, i):
    dt = np.diff(h[:, 0]); d = np.hypot(*np.diff(k[:, i, :2], axis=0).T)
    v = (np.abs(k[1:, i, 2]) + np.abs(k[:-1, i, 2])) / 2
    ok = (v > 12) & (k[1:, i, 3] == 0) & (k[:-1, i, 3] == 0) & (dt > 0.004) & (dt < 0.05)
    return (d[ok] / (v[ok] * dt[ok]))

def rueckstand(hs, ks, hc, kc, i):
    ts = hs[:, 0]; P = ks[:, i, :2]; out = []
    for j in range(0, len(hc), 2):
        if kc[j, i, 2] < 12: continue
        a = bisect.bisect_left(ts, hc[j, 0] - 0.8); b = bisect.bisect_right(ts, hc[j, 0] + 0.1)
        if b - a < 10: continue
        A = P[a:b-1]; D = P[a+1:b] - A; q = kc[j, i, :2] - A
        L = np.maximum((D**2).sum(1), 1e-9); u = np.clip((q*D).sum(1)/L, 0, 1)
        e = np.hypot(*(q - D*u[:, None]).T); m = e.argmin()
        if e[m] < 3: out.append((hc[j, 0] - (ts[a+m] + u[m]*(ts[a+m+1]-ts[a+m])))*1000)
    return np.array(out)

hs, ks = lade(sys.argv[1]); hc, kc = lade(sys.argv[2])
me = int(hc[0, 5]); n = kc.shape[1]
T = hc[-1, 0] - hc[0, 0]
rate = (hc[-1, 2] - hc[0, 2]) / T
print(f"  Snapshots angekommen {rate:.0f}/s | Drossel Server min {hs[:,3].min():.0f} Ø {hs[:,3].mean():.0f} von 32 | RTT {np.median(hs[:,4]):.0f} ms | Bilder/s {len(hc)/T:.0f}")
for name, idx in (("Mitspieler", [i for i in range(n) if i != me]), ("eigenes Auto", [me])):
    r = np.concatenate([schritte(hc, kc, i) for i in idx]); l = np.concatenate([rueckstand(hs, ks, hc, kc, i) for i in idx])
    print(f"  {name:12s} Ruckler {100*np.mean((r<.5)|(r>1.5)):5.1f} % | steht {100*np.mean(r<.15):4.1f} % | Streuung {np.std(np.clip(r,0,4)):.2f} | Rückstand {np.median(l):4.0f} ms (5-95 %: {np.percentile(l,5):.0f} bis {np.percentile(l,95):.0f})")
r = np.concatenate([schritte(hs, ks, i) for i in range(n)])
print(f"  Server selbst Ruckler {100*np.mean((r<.5)|(r>1.5)):5.1f} % | Streuung {np.std(np.clip(r,0,4)):.2f}")
