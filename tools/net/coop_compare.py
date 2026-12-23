"""How far apart the two copies' views of one battle are: python3 coop_compare.py <dir with host.log and guest.log>"""
import json, math, sys
d = sys.argv[1]
R = {w: [json.loads(l) for l in open(f"{d}/{w}.log")] for w in ("host", "guest")}
pos, life, only_h, only_g, both, mate = [], [], 0, 0, 0, []
for h in R["host"]:
    g = min(R["guest"], key=lambda r: abs(r["t"] - h["t"]))
    if abs(g["t"] - h["t"]) > 0.05: continue
    H, G = h["foes"], g["foes"]
    k = H.keys() & G.keys(); both += len(k); only_h += len(H.keys() - G.keys()); only_g += len(G.keys() - H.keys())
    for u in k:
        pos.append(math.dist(H[u][:2], G[u][:2])); life.append(abs(H[u][2] - G[u][2]))
    mate.append(math.dist(h["me"], g["mate"])); mate.append(math.dist(g["me"], h["mate"]))
def q(a, p): a = sorted(a); return a[min(len(a) - 1, int(len(a) * p))] if a else float("nan")
print(f"foes seen by both {both}, only host {only_h}, only guest {only_g}")
print(f"place apart: median {q(pos,.5):.2f} m, 95% {q(pos,.95):.2f} m, worst {q(pos,1):.2f} m | life apart: median {q(life,.5)*100:.1f}%, 95% {q(life,.95)*100:.1f}%")
print(f"captain apart (where he is / where the other sees him): median {q(mate,.5):.2f} m, 95% {q(mate,.95):.2f} m")
print("last:", {w: {k: v for k, v in R[w][-1].items() if k not in ("foes", "me", "mate", "wall")} for w in R})
