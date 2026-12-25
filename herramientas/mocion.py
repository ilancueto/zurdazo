#!/usr/bin/env python3
"""Pasa capturas de movimiento (BVH de la base de CMU, de uso libre) al esqueleto del juego: build/mocion/*.json."""
import json, os, sys
import numpy as np
from scipy.spatial.transform import Rotation as R
AQUI = os.path.dirname(os.path.abspath(__file__)); BVH = os.path.join(AQUI, "..", "build", "bvh"); SALE = os.path.join(AQUI, "..", "build", "mocion")
HUESOS = ["cadera", "torso", "cabeza", "bI", "bD", "aI", "aD", "hI", "hD", "mI", "mD", "pI", "pD", "tI", "tD", "pecho", "cuello", "kI", "kD"]
PADRES = [-1, 0, 16, 17, 18, 3, 4, 5, 6, 0, 0, 9, 10, 11, 12, 1, 15, 15, 15]
DE = dict(cadera="Hips", torso="LowerBack", pecho="Spine1", cuello="Neck1", cabeza="Head", kI="LeftShoulder", bI="LeftArm", aI="LeftForeArm", hI="LeftHand", kD="RightShoulder", bD="RightArm", aD="RightForeArm", hD="RightHand",
          mI="LeftUpLeg", pI="LeftLeg", tI="LeftFoot", mD="RightUpLeg", pD="RightLeg", tD="RightFoot")
def lee(f):
    nom, pad, off, can = [], [], [], []; pila = []; L = open(f).read().split("\n"); i = 0; fin = False
    while not L[i].startswith("MOTION"):
        a = L[i].split(); i += 1
        if not a: continue
        if a[0] in ("ROOT", "JOINT"): nom.append(a[1]); pad.append(pila[-1] if pila else -1); off.append([0, 0, 0]); can.append([]); act = len(nom) - 1; fin = False
        elif a[0] == "End": fin = True
        elif a[0] == "{": pila.append(-9 if fin else act)
        elif a[0] == "}": pila.pop(); fin = False
        elif a[0] == "OFFSET" and not fin: off[act] = [float(x) for x in a[1:]]
        elif a[0] == "CHANNELS": can[act] = a[2:]
    n = int(L[i + 1].split()[1]); dt = float(L[i + 2].split()[2]); D = np.array([[float(x) for x in l.split()] for l in L[i + 3:i + 3 + n]])
    G, P, c = {}, {}, 0
    for j, nm in enumerate(nom):
        k = can[j]; rot = [x[0] for x in k if x.endswith("rotation")]; ini = c; c += len(k); q = R.from_euler("".join(rot), D[:, ini + len(k) - 3:ini + len(k)], degrees=True)
        t = D[:, ini:ini + 3] if len(k) == 6 else np.tile(off[j], (n, 1))
        if pad[j] < 0: G[nm], P[nm] = q, t
        else: p = nom[pad[j]]; G[nm] = G[p] * q; P[nm] = P[p] + G[p].apply(np.tile(off[j], (n, 1)))
    return dt, G, P
Y = R.from_euler("y", 180, degrees=True)
def pasa(f, espejo=False, fps=60):
    """Rotaciones globales de mis huesos y puntos clave en metros, mirando hacia -Z."""
    dt, G, P = lee(f"{BVH}/{f}.bvh"); s = 0.0254 / 0.45 # las capturas de CMU vienen en esta unidad
    T = {n: R.identity() for n in HUESOS}
    for l, g in (("I", -90), ("D", 90)):
        for h in "bah": T[h + l] = R.from_euler("z", g, degrees=True)
    M = {n: Y * G[DE[n]] * G[DE[n]][0].inv() * Y.inv() * T[n] for n in HUESOS}
    Q = {n: Y.apply(P[DE[n]]) * s for n in HUESOS}; Q["dI"], Q["dD"] = Y.apply(P["LeftToeBase"]) * s, Y.apply(P["RightToeBase"]) * s
    paso = max(1, round(1 / fps / dt)); M = {n: q[1::paso] for n, q in M.items()}; Q = {n: q[1::paso] for n, q in Q.items()}
    if espejo:
        otro = lambda n: n[0] + {"I": "D", "D": "I"}[n[1]] if n[-1] in "ID" and len(n) == 2 else n
        M = {n: R.from_quat(M[otro(n)].as_quat() * [1, -1, -1, 1]) for n in M}; Q = {n: Q[otro(n)] * [-1, 1, 1] for n in Q}
    return 1 / (dt * paso), M, Q
def gira(M, Q, ang, origen):
    r = R.from_euler("y", ang); return {n: r * q for n, q in M.items()}, {n: r.apply(q - origen) for n, q in Q.items()}
def rumbo(M):
    """Hacia dónde mira la cadera, en el piso, cuadro a cuadro."""
    d = M["cadera"].apply([0, 0, -1]); return np.unwrap(np.arctan2(-d[:, 0], -d[:, 2]))
def guarda(nombre, fps, M, Q, i0, i1, cero, sigue, ciclo=False, gira_ciclo=0):
    """`sigue`: ángulo de rumbo por cuadro; la pose se guarda respecto de él. raiz = x, z, rumbo y alto de la cadera."""
    n = i1 - i0; r = R.from_rotvec(np.outer(sigue[i0:i1], [0, 1, 0])).inv(); g = {h: r * q[i0:i1] for h, q in M.items()}; cols = []
    for i, h in enumerate(HUESOS):
        q = (g[h] if PADRES[i] < 0 else g[HUESOS[PADRES[i]]].inv() * g[h]).as_quat()
        for k in range(1, n):
            if q[k] @ q[k - 1] < 0: q[k] *= -1
        cols.append(q)
    q = np.stack(cols, 1); c = Q["cadera"][i0:i1]; raiz = np.stack([c[:, 0], c[:, 2], sigue[i0:i1], c[:, 1]], 1)
    if ciclo:
        # Cierra la vuelta: reparte la diferencia entre el final y el principio.
        k = 8
        for j in range(k):
            w = .5 * (1 - j / k); a, b = q[j].copy(), q[n - 1 - j].copy(); s = np.sign((a * b).sum(-1, keepdims=True)); q[j] = a * (1 - w) + b * s * w; q[n - 1 - j] = b * (1 - w) + a * s * w
        q /= np.linalg.norm(q, axis=-1, keepdims=True)
    if gira_ciclo: q = np.roll(q, -gira_ciclo, 0); raiz = np.roll(raiz, -gira_ciclo, 0)
    os.makedirs(SALE, exist_ok=True)
    json.dump(dict(fps=fps, cero=cero - i0, q=np.round(q.reshape(-1) * 32767).astype(int).tolist(), raiz=np.round(raiz, 4).reshape(-1).tolist()), open(f"{SALE}/{nombre}.json", "w")); print(f"{nombre}: {n} cuadros a {fps:.0f}, cero en {cero - i0}")
if __name__ == "__main__" and "mira" in sys.argv:
    for f in sorted(os.listdir(BVH)):
        fps, M, Q = pasa(f[:-4]); v = lambda p: np.linalg.norm(np.gradient(Q[p], axis=0), axis=1) * fps; h = Q["cadera"]; a, b = v("dI")[5:-5], v("dD")[5:-5]
        vc = np.linalg.norm(np.gradient(h[:, [0, 2]], axis=0), axis=1) * fps
        print(f"{f[4:-4] if f.startswith('bvh_') else f[:-4]:7} {len(h) / fps:5.1f}s cadera {h[:, 1].min():.2f}-{h[:, 1].max():.2f} pie I {a.max():5.1f} en {a.argmax() / fps:.2f} D {b.max():5.1f} en {b.argmax() / fps:.2f} vel media {vc.mean():.1f} max {vc.max():.1f} giro {np.degrees(np.ptp(rumbo(M))):.0f}")


def rapidez(p, fps): return np.linalg.norm(np.gradient(p, axis=0), axis=1) * fps
def aire(Q):
    """Cuánto se despega el pie más bajo, cuadro a cuadro."""
    a = np.minimum(Q["tI"][:, 1], Q["tD"][:, 1]); return np.maximum(0, a - np.percentile(a, 12))
def patada(nombre, f, antes, despues):
    """Todas son de derechos: se espejan. t = 0 es el contacto y la pelota queda en el origen, con el tiro hacia -Z."""
    fps, M, Q = pasa(f, True); v = rapidez((Q["tI"] + Q["dI"]) / 2, fps); c = int(v.argmax()); k = min(len(v) - 2, c + int(.11 * fps)); c += int(np.minimum(Q["tI"][c:k, 1], Q["dI"][c:k, 1]).argmin())  # el pie abajo, ya pasando la pierna de apoyo
    pie = (Q["tI"] + Q["dI"]) / 2; d = pie[c + 1] - pie[c - 2]; ang = -np.arctan2(-d[0], -d[2]); u = np.array([d[0], 0, d[2]]); u /= np.linalg.norm(u)
    M, Q = gira(M, Q, ang, [pie[c][0] + u[0] * .15, 0, pie[c][2] + u[2] * .15])
    i0, i1 = max(0, c - int(antes * fps)), min(len(v), c + int(despues * fps)); r = np.zeros(len(v)); Q["cadera"][:, 1] = aire(Q); guarda(nombre, fps, M, Q, i0, i1, c, r)
def vuelta(nombre, f, lo, hi, espejo=False, tramo=None, marcha=False):
    """Un ciclo que cierra: busca el par de cuadros más parecidos a esa distancia.
    `marcha`: empieza con el pie izquierdo bien adelante, para poder mezclar caminar, trotar y correr sin perder el paso."""
    fps, M, Q = pasa(f, espejo); n = len(Q["cadera"]); X = np.concatenate([M[h].as_matrix().reshape(n, 9) for h in ("mI", "mD", "pI", "pD", "bI", "bD", "aI", "aD", "torso", "pecho")], 1)
    r = range(2, n - 2) if tramo is None else range(int(tramo[0] * fps), min(n - 2, int(tramo[1] * fps))); mejor = (1e9, 0, 0)
    for i in r:
        for j in range(i + int(lo * fps), min(r[-1], i + int(hi * fps))):
            e = np.abs(X[i] - X[j]).sum() + np.abs((X[i + 1] - X[i]) - (X[j + 1] - X[j])).sum() * 4
            if e < mejor[0]: mejor = (e, i, j)
    _, i, j = mejor; d = Q["cadera"][j] - Q["cadera"][i]; vel = np.hypot(d[0], d[2]) / ((j - i) / fps)
    ang = -np.arctan2(-d[0], -d[2]) if vel > .5 else -rumbo(M)[i:j].mean()
    M, Q = gira(M, Q, ang, Q["cadera"][i] * [1, 0, 1]); t = np.linspace(0, 1, j - i, endpoint=False); c = Q["cadera"]; c[i:j, 0] -= t * c[j, 0]; c[i:j, 2] -= t * c[j, 2]; c[:, 1] = aire(Q)
    pie = int((Q["tI"][i:j, 2] - Q["tD"][i:j, 2]).argmin()) if marcha else 0
    guarda(nombre, fps, M, Q, i, j, i, np.zeros(n), True, pie); print("   velocidad %.2f m/s, ciclo %.3f s, zancada %.2f m, error %.1f" % (vel, (j - i) / fps, vel * (j - i) / fps, mejor[0])); return vel
def trozo(nombre, f, a, b, espejo=False, libre=False):
    fps, M, Q = pasa(f, espejo); i0, i1 = int(a * fps), min(len(Q["cadera"]), int(b * fps)); ang = -rumbo(M)[i0:i0 + 6].mean(); M, Q = gira(M, Q, ang, Q["cadera"][i0] * [1, 0, 1])
    if not libre: Q["cadera"][:, 1] = aire(Q)
    guarda(nombre, fps, M, Q, i0, i1, i0, np.zeros(len(Q["cadera"])))
if __name__ == "__main__" and "mira" not in sys.argv:
    patada("remate", "11_01", 1.4, 1.1); patada("remate2", "10_03", 1.0, 1.2); patada("pase", "10_05", 1.4, .9); patada("penal", "10_06", 1.7, 1.2)
    vuelta("caminar", "07_01", .9, 1.3, marcha=True); vuelta("correr", "09_01", .55, .85, marcha=True); vuelta("trotar", "16_35", .55, .95, marcha=True); vuelta("pique", "127_08", .5, .8, marcha=True); vuelta("quieto", "40_10", 3.5, 7.0, tramo=(20, 32)); vuelta("quieto2", "40_10", 3.5, 7.0, tramo=(38, 50)); vuelta("costado", "69_42", .7, 1.6, tramo=(0, 8))
    vuelta("saltos", "49_02", .35, .9, tramo=(.5, 4.5)); vuelta("baile", "60_12", 1.2, 3.0, tramo=(3, 11)); trozo("frenar", "16_08", 0, 1.9); trozo("medialuna", "49_06", .8, 3.4, libre=True); trozo("salto", "16_03", .8, 2.8); trozo("senala", "13_26", 1.0, 5.0)
