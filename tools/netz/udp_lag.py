#!/usr/bin/env python3
"""UDP-Proxy: verzögert, schwankt, verliert. udp_lag.py LISTEN ZIEL base_ms jitter_ms loss_% spike_ms seed"""
import sys, socket, select, heapq, random, time
lp, tp = int(sys.argv[1]), int(sys.argv[2])
base, jit, loss, spike = (float(x) for x in sys.argv[3:7])
R = random.Random(int(sys.argv[7]) if len(sys.argv) > 7 else 1)
front = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); front.bind(("127.0.0.1", lp))
for s in (front,): s.setblocking(False)
up = {}; back = {}; q = []; n = 0
last = {}            # je Richtung: Reihenfolge bleibt erhalten (wie meist im Internet)
sp_until = {}; sp_next = {}
def delay(key, now):
    d = base + R.gammavariate(1.0, jit) if jit > 0 else base
    if spike > 0:                                  # alle ~3 s kurzer Stau (WLAN)
        if now > sp_next.setdefault(key, now + R.expovariate(1/3.0)):
            sp_until[key] = now + spike/1000; sp_next[key] = now + spike/1000 + R.expovariate(1/3.0)
        if now < sp_until.get(key, 0): d += (sp_until[key]-now)*1000
    t = max(now + d/1000, last.get(key, 0) + 0.00005); last[key] = t
    return t
while True:
    now = time.monotonic()
    while q and q[0][0] <= now:
        _, _, s, data, addr = heapq.heappop(q); s.sendto(data, addr)
    to = max(0, q[0][0]-now) if q else 0.5
    r, _, _ = select.select([front]+list(back), [], [], to)
    now = time.monotonic()
    for s in r:
        while True:
            try: data, addr = s.recvfrom(65535)
            except (BlockingIOError, ConnectionError): break
            if s is front:
                if addr not in up:
                    u = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); u.setblocking(False); up[addr] = u; back[u] = addr
                out = (up[addr], ("127.0.0.1", tp)); key = (addr, 0)
            else: out = (front, back[s]); key = (back[s], 1)
            if R.random()*100 < loss: continue
            n += 1; heapq.heappush(q, (delay(key, now), n, out[0], data, out[1]))
