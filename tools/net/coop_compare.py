"""How far apart the two copies' views of one battle are: python3 coop_compare.py <dir with host.log and guest.log>"""
import json, math, sys
d = sys.argv[1]
R = {w: [json.loads(l) for l in open(f"{d}/{w}.log")] for w in ("host", "guest")}
pos, life, only_h, only_g, both, mate = [], [], 0, 0, 0, []
def mix(a, b, k): return [x + (y - x) * k for x, y in zip(a, b)]
for h in R["host"]:   # by the wall clock: the guest between his two samples around the host's one
    a = [g for g in R["guest"] if g["wall"] <= h["wall"]]; b = [g for g in R["guest"] if g["wall"] > h["wall"]]
    if not a or not b: continue
    a, b = a[-1], b[0]; k = (h["wall"] - a["wall"]) / (b["wall"] - a["wall"])
    H = h["foes"]; G = {u: mix(a["foes"][u], b["foes"][u], k) for u in a["foes"].keys() & b["foes"].keys()}
    c = H.keys() & G.keys(); both += len(c); only_h += len(H.keys() - a["foes"].keys() - b["foes"].keys()); only_g += len(G.keys() - H.keys())
    for u in c:
        pos.append(math.dist(H[u][:2], G[u][:2])); life.append(abs(H[u][2] - G[u][2]))
    mate.append(math.dist(h["me"], mix(a["mate"], b["mate"], k))); mate.append(math.dist(h["mate"], mix(a["me"], b["me"], k)))
def q(a, p): a = sorted(a); return a[min(len(a) - 1, int(len(a) * p))] if a else float("nan")
print(f"foes seen by both {both}, only host {only_h}, only guest {only_g}")
print(f"place apart: median {q(pos,.5):.2f} m, 95% {q(pos,.95):.2f} m, worst {q(pos,1):.2f} m | life apart: median {q(life,.5)*100:.1f}%, 95% {q(life,.95)*100:.1f}%")
print(f"captain apart (where he is / where the other sees him): median {q(mate,.5):.2f} m, 95% {q(mate,.95):.2f} m")
print("last:", {w: {k: v for k, v in R[w][-1].items() if k not in ("foes", "me", "mate", "wall")} for w in R})
