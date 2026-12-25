#!/usr/bin/env python3
"""Arma a la gente del juego sobre la malla humana de MakeHuman (CC0) y la guarda en build/gente/*.bin.

El cuerpo, las caras y los gestos salen de sus "targets"; la camiseta, el short y las medias se cortan de ese
mismo cuerpo, se separan y se alisan; el pelo son capas de hebras. Después `gente.gd` lo pasa a recursos de Godot.
Los datos (build/humano: 3dobjs, rigs, targets y máscaras) se copian de makehumancommunity/makehuman y mpfb2.
Necesita: numpy scipy trimesh embreex pillow scikit-image fast-simplification.   python3 herramientas/personas.py
"""
import json, os, struct, sys
import numpy as np
from concurrent.futures import ProcessPoolExecutor
from scipy.spatial import cKDTree
from PIL import Image, ImageDraw, ImageFilter

AQUI = os.path.dirname(os.path.abspath(__file__))
DATOS = os.path.join(AQUI, "..", "build", "humano"); SALE = os.path.join(AQUI, "..", "build", "gente"); ARTE = os.path.join(AQUI, "..", "arte")
HUESOS = ["cadera", "torso", "cabeza", "bI", "bD", "aI", "aD", "hI", "hD", "mI", "mD", "pI", "pD", "tI", "tD", "pecho", "cuello", "kI", "kD"]
PADRES = [-1, 0, 16, 17, 18, 3, 4, 5, 6, 0, 0, 9, 10, 11, 12, 1, 15, 15, 15]
H = {n: i for i, n in enumerate(HUESOS)}
SUELA, CABEZON, ALTO = 0.012, 1.06, 1.80
def v(*a): return np.array(a, float)
def largo(p): return np.sqrt((p * p).sum(-1))
def uni(p): return p / np.maximum(largo(p), 1e-9)[..., None]
def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


# --- La malla de partida ---
def lee():
    V, UV, F, FT, FG = [], [], [], [], []; g = None
    for l in open(f"{DATOS}/3dobjs/base.obj"):
        a = l.split()
        if not a: continue
        if a[0] == "v": V.append([float(x) for x in a[1:4]])
        elif a[0] == "vt": UV.append([float(x) for x in a[1:3]])
        elif a[0] == "g": g = a[1]
        elif a[0] == "f":
            q = [[int(z or 0) - 1 for z in x.split("/")[:2]] for x in a[1:]]
            F.append([x[0] for x in q]); FT.append([x[1] for x in q]); FG.append(g)
    # Al pasar a "su derecha" se espeja X: los cuadrados se dan vuelta para que sigan mirando afuera.
    return np.array(V), np.array(UV), np.array(F)[:, ::-1], np.array(FT)[:, ::-1], np.array(FG)
def blanco(nombre):
    d = np.zeros((len(V0), 3))
    for l in open(f"{DATOS}/targets/{nombre}.target"):
        a = l.split()
        if len(a) == 4 and a[0][0] != "#": d[int(a[0])] = [float(x) for x in a[1:]]
    return d
def suma(**k): return sum(w * blanco(n) for n, w in k.items())

V0, UV0, F0, FT0, G0 = lee()
CUERPO = G0 == "body"
MAC = "macrodetails/"
def fisico(musculo=.55):
    b = blanco(MAC + "universal-male-young-averagemuscle-averageweight") * (1 - musculo) + blanco(MAC + "universal-male-young-maxmuscle-averageweight") * musculo
    return b + blanco(MAC + "proportions/male-young-averagemuscle-averageweight-idealproportions") * .6
def etnia(cau, afr, asi): return cau * blanco(MAC + "caucasian-male-young") + afr * blanco(MAC + "african-male-young") + asi * blanco(MAC + "asian-male-young")

_esq = json.load(open(f"{DATOS}/rigs/default.mhskel")); _pes = json.load(open(f"{DATOS}/rigs/default_weights.mhw"))["weights"]
def destino(n):
    s = "D" if n.endswith(".R") else "I"
    for k, d in (("upperarm", "b"), ("lowerarm", "a"), ("wrist", "h"), ("finger", "h"), ("metacarpal", "h"), ("clavicle", "k"), ("shoulder", "k"), ("upperleg", "m"), ("lowerleg", "p"), ("foot", "t"), ("toe", "t")):
        if n.startswith(k): return d + s
    if n in ("root", "spine05") or n.startswith("pelvis"): return "cadera"
    if n in ("spine04", "spine03"): return "torso"
    if n in ("spine02", "spine01") or n.startswith("breast"): return "pecho"
    if n.startswith("neck"): return "cuello"
    return "cabeza"
PESO = np.zeros((len(V0), len(HUESOS)))
for n, l in _pes.items():
    for i, w in l: PESO[int(i), H[destino(n)]] += w
PESO /= np.maximum(PESO.sum(1, keepdims=True), 1e-9)
for i in range(13380, len(V0)):
    if PESO[i].sum() < .5: PESO[i] = 0; PESO[i, H["cabeza"]] = 1

def suma_de(d):
    x = np.zeros_like(V0)
    for n, w in d.items():
        if n != "e":
            if os.path.exists(f"{DATOS}/targets/{n}.target"): x += w * blanco(n)
            else: print("falta", n)
    return x
_grande = {f"eyes/{l}-eye-{n}": w for l in "lr" for n, w in (("scale-incr", .55), ("height2-incr", .35), ("eyefold-up", .2))}
BASE = V0 + fisico() + etnia(.75, .15, .1) + suma_de(_grande)
_y0 = BASE[:13380, 1].min(); _k = ALTO / (BASE[:13380, 1].max() - _y0)
_w = PESO[:, H["cabeza"]] + .5 * PESO[:, H["cuello"]]
_ej = lambda B, n: B[_esq["joints"][_esq["bones"][n]["head"]]].mean(0)
def lugar(B):
    """De las unidades de MakeHuman a (derecha, arriba, adelante) en metros, con la cabeza apenas más grande."""
    p = (B - [0, _y0, 0]) * _k * v(-1, 1, 1)
    c = (_ej(BASE, "neck02") - [0, _y0, 0]) * _k * v(-1, 1, 1)
    return c + (p - c) * (1 + (CABEZON - 1) * _w[:, None]) + v(0, SUELA, 0)

def _rota(eje, grados, o):
    """Giro de `grados` alrededor de una recta que pasa por `o`."""
    a = np.radians(grados); K = np.array([[0, -eje[2], eje[1]], [eje[2], 0, -eje[0]], [-eje[1], eje[0], 0]])
    T = np.eye(4); T[:3, :3] = np.eye(3) + np.sin(a) * K + (1 - np.cos(a)) * K @ K; T[:3, 3] = o - T[:3, :3] @ o
    return T
def dedos(P, curva, junta=.0, pulgar=(8, 14, 16)):
    """Cierra los dedos hacia la palma, cada falange alrededor del eje de los nudillos. `junta`: cuánto se arriman al mayor (0 a 1)."""
    P0 = P; P = P.copy(); J = lambda n, q="head": P0[_esq["joints"][_esq["bones"][n][q]]].mean(0)
    for s in ".L", ".R":
        nud = uni(J("finger2-1" + s) - J("finger5-1" + s)); mayor = uni(J("finger3-3" + s) - J("finger3-1" + s))
        palma = uni(np.cross(nud, mayor)); palma *= -np.sign(palma[1])  # en la pose original las palmas miran al piso
        for d in range(1, 6):
            o = J(f"finger{d}-1{s}"); hacia = uni(J(f"finger{d}-3{s}") - o); M = np.eye(4)
            if d > 1:
                # Primero se arrima, en el plano de la mano; después se dobla.
                plano = uni(hacia - palma * (hacia @ palma)); m = uni(mayor - palma * (mayor @ palma))
                M = _rota(palma, junta * np.degrees(np.arctan2(np.cross(plano, m) @ palma, plano @ m)), o); ang = np.array(curva) * (1 + .12 * (d - 2)); eje = uni(np.cross(hacia, palma))
            else: ang = np.array(pulgar); eje = uni(np.cross(hacia, uni(palma + mayor * .3 - nud * .5)))
            for f in range(1, 4):
                n = f"finger{d}-{f}{s}"; M = M @ _rota(eje, ang[f - 1], J(n))
                for i, w in _pes.get(n, []): P[int(i)] += w * ((M[:3, :3] @ P0[int(i)] + M[:3, 3]) - P0[int(i)])
            if d > 1 and sum(curva) > 0:
                yema = [int(i) for i, w in _pes[f"finger{d}-3{s}"] if w > .5]
                assert ((P - P0)[yema].mean(0) @ palma) > .01, f"finger{d}{s} se dobla para atrás"
    return P

MUNDO = lugar(BASE)
def ju(n, q="head"): return MUNDO[_esq["joints"][_esq["bones"][n][q]]].mean(0)

# --- Esqueleto propio: reposo con los miembros colgando ---
def _huesos():
    m = lambda p: p * v(0, 1, 1)
    G = {"cadera": m(ju("root")) * v(0, 0, 1) + v(0, (ju("upperleg01.R"))[1] + .015, 0), "torso": m(ju("spine04")), "pecho": m(ju("spine02")), "cuello": m(ju("neck01")), "cabeza": m(ju("head"))}
    for a, b in (("k", "clavicle"), ("b", "upperarm01"), ("a", "lowerarm01"), ("h", "wrist"), ("m", "upperleg01"), ("p", "lowerleg01"), ("t", "foot")):
        G[a + "D"] = ju(b + ".R"); G[a + "I"] = G[a + "D"] * v(-1, 1, 1)
    G["cadera"][2] = G["mD"][2]
    return G
GLOBAL = _huesos()
def _gira_a(d):
    """Rotación mínima que lleva (0,-1,0) a d."""
    a = v(0, -1, 0); d = uni(d); c = a @ d; k = np.cross(a, d)
    K = np.array([[0, -k[2], k[1]], [k[2], 0, -k[0]], [-k[1], k[0], 0]])
    return np.eye(3) + K + K @ K / (1 + c)
GIRO = {n: np.eye(3) for n in HUESOS}
for s in "ID":
    GIRO["b" + s] = _gira_a(GLOBAL["a" + s] - GLOBAL["b" + s]); GIRO["a" + s] = GIRO["h" + s] = _gira_a(GLOBAL["h" + s] - GLOBAL["a" + s])
    GIRO["m" + s] = _gira_a(GLOBAL["p" + s] - GLOBAL["m" + s]); GIRO["p" + s] = _gira_a(GLOBAL["t" + s] - GLOBAL["p" + s])
_d = (ju("toe2-1.R") - ju("foot.R")) if "toe2-1.R" in _esq["bones"] else (ju("toe1-1.R") - ju("foot.R")); _yaw = np.arctan2(_d[0], _d[2])
for s, g in (("D", _yaw), ("I", -_yaw)): GIRO["t" + s] = np.array([[np.cos(g), 0, np.sin(g)], [0, 1, 0], [-np.sin(g), 0, np.cos(g)]])
def local(p, h): return (p - GLOBAL[h]) @ GIRO[h]
def medidas():
    z = np.diag([1., 1., -1.]); f = lambda x: "Vector3(%s)" % ", ".join("%.4f" % c for c in x)
    lug, bind = [], []
    for i, n in enumerate(HUESOS):
        q = GLOBAL[n] if PADRES[i] < 0 else GIRO[HUESOS[PADRES[i]]].T @ (GLOBAL[n] - GLOBAL[HUESOS[PADRES[i]]])
        lug.append(f(z @ q)); R = z @ GIRO[n] @ z
        bind.append("Transform3D(%s, %s, %s, %s)" % (f(R[:, 0]), f(R[:, 1]), f(R[:, 2]), f(z @ GLOBAL[n])))
    ojo = z @ (local(MUNDO[14598:14670].mean(0)[None], "cabeza")[0])
    open(os.path.join(AQUI, "..", "escena", "medidas.gd"), "w").write(
        "class_name Medidas\n## Generado por herramientas/personas.py: no editar a mano.\n\nconst HUESOS := %s\nconst PADRES := %s\nconst LUGARES: Array[Vector3] = [%s]\nconst MODELADO: Array[Transform3D] = [%s]\nconst TOBILLO := %.4f\nconst OJO := %s\n"
        % (json.dumps(HUESOS), PADRES, ",\n\t".join(lug), ",\n\t".join(bind), GLOBAL["tD"][1], f(ojo)))


# --- Mallas de cuadrados ---
class Malla:
    """Vértices, cuadrados y atributos por vértice."""
    def __init__(s, P, F, **a): s.P, s.F, s.a = P, F, a
    def recorta(s, F, **mas):
        i = np.unique(F); r = np.full(len(s.P), -1); r[i] = np.arange(len(i))
        return Malla(s.P[i], r[F], **{k: x[i] for k, x in {**s.a, **mas}.items()})
    def aristas(s):
        e = np.concatenate([s.F[:, [i, (i + 1) % 4]] for i in range(4)]); o = np.sort(e, 1)
        u, inv, n = np.unique(o, axis=0, return_inverse=True, return_counts=True); return u, inv.ravel(), n, e
    def borde(s):
        u, inv, n, e = s.aristas(); return e[n[inv] == 1]
    def alisa(s, x, veces, fuerza=.5, fijo=None):
        u, *_ = s.aristas(); n = np.zeros(len(s.P)); np.add.at(n, u.ravel(), 1); x = x.copy()
        n = n.reshape((-1,) + (1,) * (x.ndim - 1))
        for _ in range(veces):
            m = np.zeros_like(x); np.add.at(m, u[:, 0], x[u[:, 1]]); np.add.at(m, u[:, 1], x[u[:, 0]])
            y = x + fuerza * (m / np.maximum(n, 1) - x)
            if fijo is not None: y[fijo] = x[fijo]
            x = y
        return x
    def normal(s, P=None):
        P = s.P if P is None else P; q = P[s.F]; c = np.cross(q[:, 2] - q[:, 0], q[:, 3] - q[:, 1]); n = np.zeros_like(P)
        for i in range(4): np.add.at(n, s.F[:, i], c)
        return uni(n)
    def divide(s):
        """Catmull-Clark, con los bordes como curva."""
        u, inv, n, _ = s.aristas(); nv, nf = len(s.P), len(s.F); b = n == 1
        def pasa(x):
            fc = x[s.F].mean(1); me = x[u].mean(1); suma = np.zeros_like(me); np.add.at(suma, inv, np.tile(fc, (4,) + (1,) * (x.ndim - 1)))
            ep = np.where(b.reshape((-1,) + (1,) * (x.ndim - 1)), me, (me * 2 + suma) / 4)
            val = np.zeros(nv); np.add.at(val, u.ravel(), 1); val = val.reshape((-1,) + (1,) * (x.ndim - 1))
            fa = np.zeros_like(x); cf = np.zeros(nv)
            for i in range(4): np.add.at(fa, s.F[:, i], fc); np.add.at(cf, s.F[:, i], 1)
            em = np.zeros_like(x); np.add.at(em, u[:, 0], me); np.add.at(em, u[:, 1], me)
            y = (fa / cf.reshape(val.shape) + 2 * em / val + (val - 3) * x) / val
            be = u[b]; m = np.zeros_like(x); np.add.at(m, be[:, 0], x[be[:, 1]]); np.add.at(m, be[:, 1], x[be[:, 0]])
            bi = np.unique(be); y[bi] = x[bi] * .75 + m[bi] * .125
            return np.concatenate([y, ep, fc])
        E = inv.reshape(4, nf) + nv; c = np.arange(nf) + nv + len(u)
        F = np.concatenate([np.stack([s.F[:, i], E[i], c, E[(i + 3) % 4]], 1) for i in range(4)])
        return Malla(pasa(s.P), F, **{k: pasa(x) for k, x in s.a.items()})
    def dobladillo(s, hondo=.012):
        """Mete para adentro el borde, así la tela tiene espesor."""
        b = s.borde(); i = np.unique(b); r = np.full(len(s.P), -1); r[i] = np.arange(len(i)) + len(s.P)
        n = s.normal(); vec = np.zeros_like(s.P)
        for k in range(4): np.add.at(vec, s.F[:, k], s.P[s.F].mean(1) - s.P[s.F[:, k]])
        nuevo = s.P[i] - n[i] * .005 + uni(vec[i]) * hondo
        F = np.stack([b[:, 1], b[:, 0], r[b[:, 0]], r[b[:, 1]]], 1)
        return Malla(np.concatenate([s.P, nuevo]), np.concatenate([s.F, F]), **{k: np.concatenate([x, x[i]]) for k, x in s.a.items()})
    def tri(s): return np.concatenate([s.F[:, [0, 1, 2]], s.F[:, [0, 2, 3]]])


def _escena(P, T):
    from embreex import rtcore_scene
    from embreex.mesh_construction import TriangleMesh
    e = rtcore_scene.EmbreeScene(); m = TriangleMesh(e, P[T].astype(np.float32)); return e, m
def contacto(P, N, esc, lejos=.22, rayos=72):
    az = np.random.default_rng(3); d = uni(az.normal(size=(rayos, 3))).astype(np.float32); t = np.zeros(len(P)); w = np.zeros(len(P))
    for r in d:
        c = N @ r; ok = c > .05
        o = (P[ok] + N[ok] * .003).astype(np.float32); D = np.tile(r, (len(o), 1)).astype(np.float32)
        q = np.asarray(esc.run(o, D, dists=np.full(len(o), lejos, np.float32), query="OCCLUDED")); t[ok] += c[ok] * (q < 0); w[ok] += c[ok]
    return np.clip(t / np.maximum(w, 1e-6), 0, 1)


def guarda(nombre, P, N, T, W, E, A, U, formas={}):
    i = np.argsort(-W, 1)[:, :4]; val = np.take_along_axis(W, i, 1); val /= np.maximum(val.sum(1, keepdims=True), 1e-9)
    f = lambda x: (x * v(1, 1, -1)).astype("<f4")  # en Godot se mira hacia -Z
    c = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    if (c * N[T].mean(1)).sum() < 0: T = T[:, ::-1]
    os.makedirs(SALE, exist_ok=True)
    with open(f"{SALE}/{nombre}.bin", "wb") as o:
        o.write(struct.pack("<III", len(P), len(T), len(formas)))
        for x in (f(P), f(N), U.astype("<f4"), np.stack([E, A], -1).astype("<f4"), i.astype("<i4"), val.astype("<f4"), T.astype("<i4")): o.write(x.tobytes())
        for dp, dn in formas.values(): o.write(f(dp).tobytes()); o.write(f(dn).tobytes())
    print(f"{nombre}: {len(P)} vértices, {len(T)} triángulos", flush=True)


# --- Ropa ---
def _alma(P, F): return Malla(P, F, W=PESO)
BR = GLOBAL["bD"]; LB = largo(GLOBAL["aD"] - GLOBAL["bD"]); LM = largo(GLOBAL["pD"] - GLOBAL["mD"]); LP = largo(GLOBAL["tD"] - GLOBAL["pD"]); LA = largo(GLOBAL["hD"] - GLOBAL["aD"])
def espejo(p): return p * v(1, 1, 1) if p.ndim < 2 else np.stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]], 1)
def brazo_w(W): return W[:, [H["bI"], H["bD"], H["aI"], H["aD"], H["hI"], H["hD"]]].sum(1)
def pierna_w(W): return W[:, [H["mI"], H["mD"], H["pI"], H["pD"], H["tI"], H["tD"]]].sum(1)

def afloja(P, eje, r_min, cual, arriba, paso=.008, nb=48, baja=.35):
    """Tela que cuelga: cada altura es al menos tan ancha como lo que tiene arriba. `eje(y)` -> centro (x, z)."""
    p = P[cual]; y = p[:, 1]; c = eje(y); d = p[:, [0, 2]] - c; r = largo(d); th = np.arctan2(d[:, 1], d[:, 0])
    ys = np.arange(y.max(), y.min() - paso, -paso); R = np.zeros((len(ys), nb))
    a = np.clip(((y.max() - y) / paso).round().astype(int), 0, len(ys) - 1); b = ((th + np.pi) / (2 * np.pi) * nb).astype(int) % nb
    np.maximum.at(R, (a, b), r)
    for _ in range(12): R = np.where(R > 0, R, np.maximum(np.roll(R, 1, 1), np.roll(R, -1, 1)))
    for i in range(1, len(ys)):
        if R[i].max() == 0: R[i] = R[i - 1]
        if ys[i] < arriba: R[i] = np.maximum(R[i], R[i - 1] - paso * baja)
    from scipy.ndimage import gaussian_filter
    R = np.maximum(R, gaussian_filter(R, (2.5, 2.0), mode=("nearest", "wrap")))
    R = np.maximum(gaussian_filter(R, (2.0, 1.6), mode=("nearest", "wrap")), 0)
    fb = (th + np.pi) / (2 * np.pi) * nb - .5; i0 = np.floor(fb).astype(int); t = fb - i0
    q = R[a, i0 % nb] * (1 - t) + R[a, (i0 + 1) % nb] * t
    nr = np.maximum(r + r_min, q + r_min); out = P.copy(); k = (nr / np.maximum(r, 1e-6))[:, None]
    out[np.where(cual)[0][:, None], [0, 2]] = c + d * k
    return out

def camiseta(P, larga):
    F = F0[CUERPO]; W = PESO; q = espejo(P); s = local(q, "bD"); bw = brazo_w(W)
    corte = LB * .80; alt_hem = GLOBAL["mD"][1] - .055
    cuello = lambda p: p[:, 1] - (GLOBAL["cuello"][1] - .012 - .62 * (p[:, 2] - GLOBAL["cuello"][2])) # plano del cuello, más bajo adelante
    hasta = -s[:, 1]
    adentro = (cuello(P) < .012) & (P[:, 1] > alt_hem - .02)
    if larga: ok = adentro & ((bw < .5) | (local(q, "aD")[:, 1] > -LA * .985))
    else: ok = adentro & ((bw < .5) | (hasta < corte + .012))
    m = Malla(P, F, W=W).recorta(F[ok[F].all(1)])
    # Solo el pedazo grande: el resto son retazos.
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    u, *_ = m.aristas(); _, c = connected_components(coo_matrix((np.ones(len(u)), (u[:, 0], u[:, 1])), (len(m.P),) * 2)); g = np.bincount(c).argmax(); m = m.recorta(m.F[(c == g)[m.F].all(1)])
    bw = brazo_w(m.a["W"]); q = espejo(m.P); s = local(q, "bD")
    # Emprolija los bordes: cada uno queda sobre su plano.
    b = np.unique(m.borde()); pb = m.P[b]; sb = s[b]
    es_manga = bw[b] > .55; es_hem = ~es_manga & (pb[:, 1] < 1.2); es_cue = ~es_manga & ~es_hem
    m.P[b[es_hem], 1] = alt_hem
    d = cuello(pb[es_cue]); m.P[b[es_cue]] -= d[:, None] * v(0, 1, .62) / (1 + .62 ** 2)
    if not larga:
        x = sb[es_manga]; x[:, 1] = -corte; g = x @ GIRO["bD"].T + BR; g[:, 0] *= np.sign(pb[es_manga][:, 0]); m.P[b[es_manga]] = g
    fijo = np.zeros(len(m.P), bool); fijo[b] = True
    m.P = m.alisa(m.P, 6, .5, fijo)
    n = m.normal(); m.P = m.P + n * (.0075 + .004 * suave(.3, .8, bw))[:, None]
    # El tronco cuelga desde el pecho y los omóplatos.
    tr = (bw < .5) & (m.P[:, 1] < 1.44); cz = lambda y: np.stack([0 * y, np.interp(y, [.9, 1.1, 1.3, 1.45], [.0, .0, .005, .01])], 1)
    m.P = m.P * (1 - 0) ; caida = afloja(m.P, cz, .004, tr, 1.33, baja=.22); k = (1 - suave(.0, .5, bw))[:, None]; m.P = m.P * (1 - k) + caida * k
    # Manga: ancha y recta hasta el dobladillo.
    q = espejo(m.P); s = local(q, "bD"); eje_x, eje_z = 0, 0
    if not larga:
        r = np.sqrt(s[:, 0] ** 2 + s[:, 2] ** 2); t = suave(.05, corte, -s[:, 1]) * suave(.45, .85, bw)
        k = np.maximum(1, (.062 + .012 * t) / np.maximum(r, .02)); k = 1 + (k - 1) * t; s[:, 0] *= k; s[:, 2] *= k
        g = s @ GIRO["bD"].T + BR; g[:, 0] *= np.where(m.P[:, 0] < 0, -1, 1); w = suave(.4, .8, bw)[:, None]; m.P = m.P * (1 - w) + g * w
    m.P = m.alisa(m.P, 5, .5, fijo); m.a["W"] = m.alisa(m.a["W"], 5)
    m = m.divide()
    # Pliegues: diagonales desde la axila, horizontales sobre la cadera y a lo ancho de la manga.
    bw = brazo_w(m.a["W"]); q = espejo(m.P); x, y, z = q.T; s = local(q, "bD"); lado = np.where(m.P[:, 0] < 0, 1.7, 0) + np.where(z < 0, .9, 0)
    pl = np.sin(x * 34 + y * 62 + 5 * np.sin(x * 9 + lado) + lado) * suave(1.40, 1.26, y) * suave(1.0, 1.2, y) * suave(.03, .12, x) * .0034
    pl += np.sin(y * 105 + 3 * np.sin(m.P[:, 0] * 13 + lado)) * suave(1.12, .98, y) * suave(alt_hem + .01, alt_hem + .06, y) * .0032
    ma = (np.sin(s[:, 1] * 78 + 2.4 * np.sin(np.arctan2(s[:, 2], s[:, 0]) * 2 + lado)) * .0034) * (suave(.05, .12, -s[:, 1]))
    m.P += m.normal() * (pl * (1 - suave(.2, .6, bw)) + ma * suave(.3, .7, bw))[:, None]
    q = espejo(m.P); s = local(q, "bD"); bw = brazo_w(m.a["W"])
    al = -s[:, 1] if not larga else np.where(brazo_w(m.a["W"] * 0 + m.a["W"]) > 0, -s[:, 1], 0)
    if larga: al = np.where(m.a["W"][:, [H["aI"], H["aD"], H["hI"], H["hD"]]].sum(1) > .5, LB - local(q, "aD")[:, 1], al)
    # Coordenadas de la tela: tronco (x, alto normalizado), manga (alrededor, a lo largo).
    y = (m.P[:, 1] - alt_hem) / (GLOBAL["cuello"][1] - alt_hem)
    m.a["U"] = np.stack([m.P[:, 0], y, m.P[:, 2]], 1); m.a["S"] = np.stack([np.arctan2(s[:, 0], s[:, 2]), al / (corte if not larga else LB + LA), bw], 1)
    # La costura de la manga.
    sisa = (.148 + .12 * np.clip(BR[1] - q[:, 1], -.1, .2) ** 1.0 * -.3); m.a["C"] = q[:, 0] - sisa
    return m.dobladillo()

def short(P):
    F = F0[CUERPO]; q = espejo(P); s = local(q, "mD"); alto = GLOBAL["mD"][1] + .085; corte = LM * .70
    ok = (P[:, 1] < alto + .012) & (-s[:, 1] < corte + .012) & (brazo_w(PESO) < .3) & (P[:, 1] > .4)
    m = Malla(P, F, W=PESO).recorta(F[ok[F].all(1)])
    b = np.unique(m.borde()); q = espejo(m.P[b]); arriba = m.P[b, 1] > GLOBAL["mD"][1] - .05; m.P[b[arriba], 1] = alto
    x = local(q[~arriba], "mD"); x[:, 1] = -corte; g = x @ GIRO["mD"].T + GLOBAL["mD"]; g[:, 0] *= np.sign(m.P[b[~arriba], 0]); m.P[b[~arriba]] = g
    fijo = np.zeros(len(m.P), bool); fijo[b] = True
    m.P = m.alisa(m.P, 14, .5, fijo); m.P += m.normal() * .009
    q = espejo(m.P); s = local(q, "mD"); lej = -s[:, 1]; c = v(.0, .0)
    t = suave(-.02, corte, lej); r = np.sqrt((s[:, 0]) ** 2 + (s[:, 2]) ** 2); meta = .098 + .020 * t; k = 1 + (np.maximum(1, meta / np.maximum(r, .03)) - 1) * suave(.02, .16, lej)
    s[:, 0] *= k; s[:, 2] *= k; g = s @ GIRO["mD"].T + GLOBAL["mD"]; g[:, 0] = np.maximum(g[:, 0], .0035 * suave(.05, .1, lej)); g[:, 0] *= np.where(m.P[:, 0] < 0, -1, 1); m.P = g
    m.P = m.alisa(m.P, 3, .5, fijo)
    for l in "ID": m.a["W"][:, H["m" + l]] += m.a["W"][:, H["p" + l]]; m.a["W"][:, H["p" + l]] = 0
    m.a["W"] = m.alisa(m.a["W"], 8)
    m = m.divide(); q = espejo(m.P); s = local(q, "mD"); an = np.arctan2(s[:, 0], s[:, 2]); lado = np.where(m.P[:, 0] < 0, 1.1, 0)
    m.P += m.normal() * (np.sin(an * 7 + s[:, 1] * 16 + lado) * suave(.06, .26, -s[:, 1]) * .0042 + np.sin(q[:, 1] * 75 + q[:, 0] * 42 + lado) * suave(.1, .02, -s[:, 1]) * suave(-.09, -.03, -s[:, 1]) * .0026)[:, None]
    m.a["U"] = np.stack([an, -s[:, 1] / corte, m.P[:, 0]], 1)
    return m.dobladillo()

def media(P):
    F = F0[CUERPO]; q = espejo(P); s = local(q, "pD"); arriba = .075
    ok = (-s[:, 1] > arriba - .012) & (-s[:, 1] < LP + .0) & (PESO[:, [H["mI"], H["mD"], H["pI"], H["pD"], H["tI"], H["tD"]]].sum(1) > .5) & (P[:, 1] < .6)
    m = Malla(P, F, W=PESO).recorta(F[ok[F].all(1)])
    b = np.unique(m.borde()); al = m.P[b, 1] > .25; q = espejo(m.P[b[al]]); x = local(q, "pD"); x[:, 1] = -arriba; g = x @ GIRO["pD"].T + GLOBAL["pD"]; g[:, 0] *= np.sign(m.P[b[al], 0]); m.P[b[al]] = g
    fijo = np.zeros(len(m.P), bool); fijo[b] = True
    m.P = m.alisa(m.P, 3, .5, fijo); q = espejo(m.P); s = local(q, "pD"); lej = -s[:, 1]
    can = np.exp(-((lej - LP * .5) / .09) ** 2) * suave(.2, .9, uni(s * v(1, 0, 1))[:, 2]) # canillera
    puno = suave(arriba + .042, arriba + .036, lej)
    m.P += m.normal() * (.0042 + .006 * can + .0035 * puno)[:, None]
    m.a["U"] = np.stack([np.arctan2(s[:, 0], s[:, 2]), (lej - arriba) / (LP - arriba), 0 * lej], 1)
    return m.dobladillo(.006)

def botines():
    import importlib.util
    sp = importlib.util.spec_from_file_location("gente", os.path.join(AQUI, "gente.py")); g = importlib.util.module_from_spec(sp); sp.loader.exec_module(g)
    p, n, t = g.malla(g.botin, (-.07, -.93, -.1), (.07, -.78, .23), .004, 1500); u = p + v(0, g.LM + g.LP, 0)
    esc = GLOBAL["tD"][1] / .079; out = []
    for s in "DI":
        x = u * esc * v(1.0, 1, 1.0) * (1 if s == "D" else v(-1, 1, 1)); nn = n * (1 if s == "D" else v(-1, 1, 1))
        W = np.zeros((len(x), len(HUESOS))); caña = suave(.0, .035, u[:, 1]); W[:, H["t" + s]] = 1 - caña * .6; W[:, H["p" + s]] = caña * .6
        out.append((x @ GIRO["t" + s].T + GLOBAL["t" + s], nn @ GIRO["t" + s].T, t if s == "D" else t[:, ::-1], W, u * (1 if s == "D" else v(-1, 1, 1))))
    return out


# --- Cuerpo entero ---
PIEL_C, ROPA, SHORT, MEDIA, BOTIN, GUANTE = 0., 1., 2., 3., 4., 5.
def cuerpo(arquero):
    P = dedos(MUNDO, (8, 12, 8), .25) if arquero else dedos(MUNDO, (9, 19, 11), .7, (20, 10, 10)); F = F0[CUERPO]; q = espejo(P); W = PESO
    cam, sho, med, bot = camiseta(P, arquero), short(P), media(P), botines()
    s, m, p = local(q, "bD"), local(q, "mD"), local(q, "pD"); bw = brazo_w(W)
    mano = W[:, [H["hI"], H["hD"]]].sum(1) > .5
    piel = ((bw > .5) & (-s[:, 1] > LB * .62)) if not arquero else (bw > .5) & (local(q, "aD")[:, 1] < -LA * .9)
    piel |= (-m[:, 1] > LM * .61) & (-p[:, 1] < .11) & (P[:, 1] > .3) & (bw < .1)
    pm = Malla(P, F, W=W).recorta(F[piel[F].all(1)], U=np.stack([P[:, 0], P[:, 1], P[:, 2]], 1), G=mano.astype(float))
    if arquero:
        g = (pm.a["G"] > .5) | (local(espejo(pm.P), "aD")[:, 1] < -LA * .9); n = pm.normal()
        liso = pm.alisa(pm.P, 6); pm.P = np.where((g & (pm.P[:, 1] > .7))[:, None], pm.P * .55 + liso * .45 + n * .0085, pm.P)
    piezas = []
    def pon(mm, E, U):
        piezas.append((mm.P, mm.normal(), mm.tri(), mm.a["W"], E, U))
    pon(pm, np.where((pm.P[:, 1] > .7) & arquero, GUANTE, PIEL_C), pm.a["U"])
    # Tronco y mangas: la etiqueta 1.5 es manga; se separan las caras de cada lado de la sisa para una costura limpia.
    S, U, C = cam.a["S"], cam.a["U"], cam.a["C"]; fm = (C[cam.F].mean(1) > 0) & (cam.P[cam.F][:, :, 1].mean(1) > 1.17) & (S[cam.F][:, :, 2].mean(1) > .1)
    # Los vértices de la costura se corren hasta la línea exacta de la sisa.
    i = np.intersect1d(np.unique(cam.F[fm]), np.unique(cam.F[~fm])); cam.P[i, 0] -= np.sign(cam.P[i, 0]) * np.clip(C[i], -.02, .02)
    N = cam.normal(); a = cam.recorta(cam.F[~fm], N=N); b = cam.recorta(cam.F[fm], N=N)
    piezas.append((a.P, a.a["N"], a.tri(), a.a["W"], np.full(len(a.P), ROPA), a.a["U"])); piezas.append((b.P, b.a["N"], b.tri(), b.a["W"], np.full(len(b.P), ROPA + .5), b.a["S"]))
    pon(sho, np.full(len(sho.P), SHORT), sho.a["U"]); pon(med, np.full(len(med.P), MEDIA), med.a["U"])
    for x, n, t, w, u in bot: piezas.append((x, n, t, w, np.full(len(x), BOTIN), u))
    base, X = 0, [[] for _ in range(6)]
    for x in piezas:
        for i, y in enumerate(x): X[i].append(y + base if i == 2 else y)
        base += len(x[0])
    Pp, Nn, T, Ww, E, Uu = [np.concatenate(x) for x in X]
    cab = Malla(P, F).recorta(F[(P[F][:, :, 1] > GLOBAL["cuello"][1] - .05).all(1)])
    esc = _escena(np.concatenate([Pp, cab.P]), np.concatenate([T, cab.tri() + len(Pp)])); A = contacto(Pp, Nn, esc[0])
    guarda("arquero" if arquero else "jugador", Pp, Nn, T, Ww, E, A, Uu)


# --- Caras ---
# Cada cara: mezcla de rasgos y cuánto de cada "target".
CARAS = [
    dict(e=(.9, .05, .05)),
    dict(e=(.35, .6, .05), **{"head/head-oval": .5, "chin/chin-width-incr": .3}),
    dict(e=(.55, .05, .4), **{"head/head-round": .55, "chin/chin-width-incr": .35, "nose/nose-width1-incr": .3}),
    dict(e=(.0, 1., .0), **{"head/head-rectangular": .5, "chin/chin-prominent-incr": .3}),
    dict(e=(1., .0, .0), **{"head/head-square": .7, "chin/chin-width-incr": .5, "chin/chin-cleft-incr": .7, "eyebrows/eyebrows-trans-forward": .4}),
    dict(e=(.8, .1, .1), **{"head/head-triangular": .5, "chin/chin-triangle": .5, "head/head-fat-decr": .6, "nose/nose-hump-incr": .7}),
    dict(e=(.15, .85, .0), **{"head/head-round": .4, "nose/nose-width1-incr": .4, "head/head-fat-incr": .3}),
    dict(e=(.7, .2, .1), **{"head/head-rectangular": .4, "head/head-fat-decr": .4, "nose/nose-scale-vert-incr": .4, "chin/chin-height-incr": .3, "head/head-age-incr": .25}),
]
OJO_I, OJO_D = slice(14598, 14670), slice(14670, 14742)
UN = "expression/units/caucasian/"
GESTOS = {
    "boca": {UN + "mouth-open": 1.0}, "sonrisa": {UN + "mouth-corner-puller": 1.0, UN + "mouth-elevation": .25, UN + "eye-left-slit": .25, UN + "eye-right-slit": .25},
    "enojo": {UN + "eyebrows-left-down": 1.0, UN + "eyebrows-right-down": 1.0, UN + "eye-left-slit": .3, UN + "eye-right-slit": .3, UN + "mouth-compression": .3},
    "pena": {UN + "mouth-depression": .9, UN + "eyebrows-left-inner-up": 1.0, UN + "eyebrows-right-inner-up": 1.0},
    "parpado": {UN + "eye-left-closure": 1.0, UN + "eye-right-closure": 1.0},
}
def cara_base(c): return V0 + fisico() + etnia(*c["e"]) + suma_de({**_grande, **c})
def caras_de_cabeza():
    y = MUNDO[:, 1]; w = PESO[:, [H["cabeza"], H["cuello"]]].sum(1); ok = (y > GLOBAL["cuello"][1] - .055) & (brazo_w(PESO) < .05) & (np.abs(MUNDO[:, 0]) < .135)
    f = CUERPO & ok[F0].all(1)
    return F0[f], F0[np.isin(G0, ["helper-l-eye", "helper-r-eye"])], F0[np.isin(G0, ["helper-upper-teeth", "helper-lower-teeth"])]
def cara(k):
    B = cara_base(CARAS[k]); P = lugar(B)
    # Que cada cara calce en el mismo cuello.
    w = suave(GLOBAL["cuello"][1] - .01, GLOBAL["cuello"][1] + .06, MUNDO[:, 1])[:, None]; corr = P[:13380][np.abs(MUNDO[:13380, 1] - GLOBAL["cabeza"][1]) < .02].mean(0) - MUNDO[:13380][np.abs(MUNDO[:13380, 1] - GLOBAL["cabeza"][1]) < .02].mean(0)
    P = MUNDO * (1 - w) + (P - corr * v(0, 1, 1)) * w
    f, fo, fd = caras_de_cabeza(); m = Malla(P, F0, W=PESO); X = [[] for _ in range(6)]; forma = {n: [[], []] for n in GESTOS}; base = 0
    d = {n: lugar(B + suma_de(t)) - lugar(B) for n, t in GESTOS.items()}
    canon = MUNDO - GLOBAL["cabeza"]
    for que, (ff, et) in enumerate(((f, 0.), (fo, 1.), (fd, 2.))):
        U = canon.copy()
        if que == 1:
            for sl in (OJO_I, OJO_D):
                c = (P[sl].max(0) + P[sl].min(0)) / 2; U[sl] = (P[sl] - c) / (np.ptp(P[sl], 0).max() / 2); U[sl, 0] += 0
        if que == 0:
            # La bolsa de la boca, más chica: si no, al gritar asoma por los cachetes.
            im = np.asarray(Image.open(f"{DATOS}/mpfb_inside-mouth.jpg").convert("L"), float) / 255; g = np.zeros(len(P))
            uvm = UV0[FT0]; val = im[np.clip(((1 - uvm[..., 1]) * im.shape[0]).astype(int), 0, im.shape[0] - 1), np.clip((uvm[..., 0] * im.shape[1]).astype(int), 0, im.shape[1] - 1)]
            for q in range(4): np.maximum.at(g, F0[CUERPO][:, q], val[CUERPO][:, q])
            bo = (g > .5) & (canon[:, 1] < .02) & (canon[:, 2] < .098); ce = m.P[bo].mean(0) if bo.any() else 0
            if bo.any(): m.P[bo] = ce + (m.P[bo] - ce) * v(.72, .8, .9)
        r = m.recorta(ff, U=U, i=np.arange(len(P))); N = r.normal(); W = r.a["W"].copy()
        if que: W[:] = 0; W[:, H["cabeza"]] = 1
        for i, y in enumerate((r.P, N, r.tri() + base, W, np.full(len(r.P), et), r.a["U"])): X[i].append(y)
        for n in GESTOS:
            dp = d[n][r.a["i"]] if que != 1 else np.zeros_like(r.P); forma[n][0].append(dp); forma[n][1].append(r.normal(r.P + dp) - N)
        base += len(r.P)
    Pp, N, T, W, E, U = [np.concatenate(x) for x in X]; n0 = len(X[0][0])
    # Las escleróticas quedan un pelo más afuera que el párpado base de otras etnias: se hunden apenas.
    piso = v(0, -.4, 0); esc = _escena(Pp, T); A = contacto(Pp, N, esc[0], .10); A[n0:] = np.maximum(A[n0:], .25)
    guarda("cara%d" % k, Pp, N, T, W, E, A, U, {n: (np.concatenate(a), np.concatenate(b)) for n, (a, b) in forma.items()})


# --- Pelo: capas de hebras sobre el cuero cabelludo ---
def linea(a, frente=.0, sien=.0, nuca=.0):
    """Altura del nacimiento según el ángulo: 0 adelante, pi atrás. Relativa a la articulación de la cabeza."""
    return np.interp(a, [0, .42, .72, 1.0, 1.22, 1.45, 1.62, 1.85, 2.2, 2.7, 3.15], [.128 + frente, .125 + frente, .108 + sien, .082 + sien, .058, .040, .040, .012 + nuca, -.012 + nuca, -.03 + nuca, -.034 + nuca])
def angulo(p): return np.arctan2(np.abs(p[:, 0]), p[:, 2] - .035)
def cuero():
    p = MUNDO - GLOBAL["cabeza"]; ok = (p[:, 1] > linea(angulo(p)) - .02) & (np.arange(len(p)) < 13380); f = F0[CUERPO]; ff = f[ok[f].all(1)]
    return ff
PEINADOS = {
    # hebra (mm entre hebras), capas, largo(p, a), peine(p, a) -> dirección, rizo
    "corto": dict(paso=1.5, capas=12), "jopo": dict(paso=1.7, capas=16), "raya": dict(paso=1.6, capas=14), "rulos": dict(paso=4.2, capas=16), "afro": dict(paso=3.0, capas=20),
    "largo": dict(paso=1.9, capas=16), "cresta": dict(paso=1.6, capas=18), "rodete": dict(paso=1.6, capas=10), "trencitas": dict(paso=1.3, capas=9), "barba": dict(paso=1.5, capas=7),
}
def peina(cual, p, n, a):
    """Largo de la hebra y hacia dónde se peina, por punto del cuero (relativo a la cabeza)."""
    arr = suave(.09, .15, p[:, 1]); fr = suave(1.3, .2, a); at = suave(1.6, 2.6, a); x = p[:, 0]; uno = np.ones(len(p)); s = np.sign(x)
    baja = v(0, -1, 0); o = np.zeros_like(p)
    if cual == "corto": return .004 + .017 * arr, o + v(0, -.35, .0) * (1 - arr)[:, None] + v(.25, .1, .75) * arr[:, None], 0
    if cual == "jopo": return .004 + (.024 + .024 * fr) * arr, o + v(0, -.6, -.15) * (1 - arr)[:, None] + (v(.12, .75, -.55) * fr[:, None] + v(0, .1, -.9) * (1 - fr)[:, None]) * arr[:, None], 0
    if cual == "raya": k = np.where(x > -.032, 1., -1.); return .006 + .026 * arr * suave(.0, .012, np.abs(x + .032)) + .004, o + np.stack([k * .95, -.25 - .6 * (1 - arr), .25 * uno], 1), 0
    if cual == "rulos": return .012 + .026 * arr + .008 * at, o + v(0, -.1, .15), 1
    if cual == "afro": return .046 + .016 * arr, o, 1
    if cual == "largo": return .012 + .030 * arr + .035 * at, o + np.stack([s * .3 * arr, -.7 * uno, -.7 * arr - .3 * at], 1), 0
    if cual == "cresta": c = suave(.036, .02, np.abs(x)); return .003 + .058 * c * arr + .02 * c * at, o + np.stack([-x * 9 * c, .4 * c, -.25 * c], 1), 0
    if cual == "rodete": return .009 * uno, o + np.stack([-x * 5, .25 * uno, -.95 * uno], 1), 0
    if cual == "trencitas": return .006 + .006 * np.clip(np.cos(x / .0165 * np.pi) * 1.6, 0, 1), o + v(0, 0, -1), 0
def pelo(cual):
    c = PEINADOS[cual]; f = cuero() if cual != "barba" else None
    canon = MUNDO - GLOBAL["cabeza"]
    if cual == "barba":
        f = F0[CUERPO]; ok = (canon[:, 1] < .035) & (canon[:, 1] > -.09) & (canon[:, 2] > -.01) & (PESO[:, H["cabeza"]] > .5) & (np.arange(len(canon)) < 13380); f = f[ok[f].all(1)]
    m = Malla(MUNDO, F0, W=PESO, R=canon).recorta(f)
    if cual == 'barba': m = m.divide() if len(m.F) < 900 else m
    p = m.a["R"]; a = angulo(p); n = m.normal(); W = np.zeros((len(p), len(HUESOS))); W[:, H["cabeza"]] = 1
    if cual == "barba":
        dens = suave(.006, -.004, p[:, 1] - np.interp(np.abs(p[:, 0]), [0, .024, .042, .062, .08], [-.020, -.024, -.034, -.006, .045])) * suave(-.085, -.06, p[:, 1]) * suave(.85, 1.15, np.sqrt((p[:, 0] / .029) ** 2 + ((p[:, 1] + .0335) / .0105) ** 2)); L = .010 * np.ones(len(p)); peine, rizo = np.zeros_like(p) + v(0, -.6, .2), 0
        W = m.a["W"]
    else:
        dens = suave(-.004, .007, p[:, 1] - linea(a)); oreja = (np.abs(p[:, 0]) > .074) & (p[:, 1] < .058); dens = dens * ~oreja; L, peine, rizo = peina(cual, p, n, a)
        L = m.alisa(L * suave(-.002, .02, p[:, 1] - linea(a)) + .002, 2)
    peine = peine - n * (peine * n).sum(1)[:, None] * .55
    X = [[] for _ in range(6)]; A = []; base = 0; K = c["capas"]
    dentro = dens[m.F].max(1) > .02; r = m.recorta(m.F[dentro], dens=dens, L=L, pe=peine, n=n, w=W)
    for k in range(K):
        h = (k + .5) / K; e = h ** 1.0
        d = r.a["n"] * (h * (1 - .28 * h)) + r.a["pe"] * h ** 1.6
        if rizo: d = r.a["n"] * h
        P = r.P + d * r.a["L"][:, None] + r.a["n"] * .0008
        for i, y in enumerate((P, uni(r.a["n"] * .8 + r.a["pe"] * h * .5), r.tri() + base, r.a["w"], np.full(len(P), h), r.a["R"])): X[i].append(y)
        A.append(r.a["dens"]); base += len(P)
    Pp, N, T, Wp, E, U = [np.concatenate(x) for x in X]; A = np.concatenate(A)
    if cual in ("rodete", "largo"):
        import trimesh
        esf = trimesh.creation.icosphere(3 if cual == "rodete" else 2)
        if cual == "rodete":
            q = esf.vertices * v(.030, .028, .026) + v(0, .125, -.082); q += esf.vertices * (np.sin(esf.vertices[:, 1] * 9 + np.arctan2(esf.vertices[:, 0], esf.vertices[:, 2]) * 2) * .002)[:, None]
            w = np.zeros((len(q), len(HUESOS))); w[:, H["cabeza"]] = 1
            Pp = np.concatenate([Pp, q + GLOBAL["cabeza"]]); N = np.concatenate([N, uni(esf.vertices)]); T = np.concatenate([T, esf.faces + base]); Wp = np.concatenate([Wp, w]); E = np.concatenate([E, np.zeros(len(q))]); A = np.concatenate([A, np.ones(len(q)) * 2]); U = np.concatenate([U, q])
    guarda("pelo_" + cual, Pp, N, T, Wp, E, A, U)
def vincha():
    m = Malla(MUNDO, F0, R=MUNDO - GLOBAL["cabeza"]).recorta(cuero()).divide(); n = m.normal(); p = m.a["R"]; f = p[m.F].mean(1)
    alto = .108 - .35 * (f[:, 2] - .035) * -1 * .35; ok = np.abs(f[:, 1] - alto) < .013; r = m.recorta(m.F[ok], n=n); r.P = r.P + r.a["n"] * .02; N = r.normal()
    W = np.zeros((len(r.P), len(HUESOS))); W[:, H["cabeza"]] = 1
    guarda("pelo_vincha", r.P, N, r.tri(), W, np.zeros(len(r.P)), np.ones(len(r.P)) * 2, r.a["R"])


# --- Pintura de la cara, vista de frente sobre la cara promedio ---
ANCHO, ABAJO, ARRIBA = .11, -.10, .16   # metros que cubre la imagen, respecto de la cabeza
def pintura(tam=1024):
    f = F0[CUERPO]; t = FT0[CUERPO]; ok = (MUNDO[f][:, :, 1] > 1.45).all(1); f, t = f[ok], t[ok]; T = np.concatenate([f[:, [0, 1, 2]], f[:, [0, 2, 3]]]); TT = np.concatenate([t[:, [0, 1, 2]], t[:, [0, 2, 3]]])
    P = MUNDO - GLOBAL["cabeza"]; esc = _escena(P, T); w, h = tam, int(tam * (ARRIBA - ABAJO) / (2 * ANCHO))
    x = (np.arange(w) + .5) / w * 2 * ANCHO - ANCHO; y = ARRIBA - (np.arange(h) + .5) / h * (ARRIBA - ABAJO); X, Y = np.meshgrid(x, y)
    o = np.stack([X.ravel(), Y.ravel(), np.full(w * h, .5)], 1).astype(np.float32); r = esc[0].run(o, np.tile(v(0, 0, -1), (len(o), 1)).astype(np.float32), output=1)
    g = np.asarray(r["primID"]); u, vv = np.asarray(r["u"]), np.asarray(r["v"]); si = g >= 0; g = np.maximum(g, 0)
    uv = UV0[TT[g, 0]] * (1 - u - vv)[:, None] + UV0[TT[g, 1]] * u[:, None] + UV0[TT[g, 2]] * vv[:, None]
    def mascara(n):
        im = np.asarray(Image.open(f"{DATOS}/mpfb_{n}.jpg").convert("L"), float) / 255; a = im[np.clip(((1 - uv[:, 1]) * im.shape[0]).astype(int), 0, im.shape[0] - 1), np.clip((uv[:, 0] * im.shape[1]).astype(int), 0, im.shape[1] - 1)]
        return np.where(si, a, 0).reshape(h, w)
    labio, tapa = mascara("lips"), mascara("eyelids")
    az = np.random.default_rng(8); px = w / (2 * ANCHO); al = lambda x, y: ((x + ANCHO) * px, (ARRIBA - y) * px)
    ojo = (MUNDO[OJO_D].max(0) + MUNDO[OJO_D].min(0)) / 2 - GLOBAL["cabeza"]; ex, ey = abs(ojo[0]), ojo[1]
    # Cejas: hebra por hebra, de adentro hacia la sien.
    ce = Image.new("L", (w * 2, h * 2)); d = ImageDraw.Draw(ce)
    for s in (-1, 1):
        for _ in range(620):
            t = az.random(); cx = ex - .0175 + t * .043; cy = ey + .0195 + .0052 * np.sin(np.clip(t / .72, 0, 1) * np.pi / 2) - .0075 * max(0, t - .66) / .34; gr = (.0044 * (1 - t * .72)) * (.55 + .45 * min(1, t * 6))
            cy += az.normal() * gr * .55; an = 1.15 - 1.1 * min(1, t * 2.2) - .35 * max(0, t - .6) + az.normal() * .14; lg = .0062 * (1 - .35 * t)
            a, b = al(s * cx, cy), al(s * (cx + np.cos(an) * lg), cy + np.sin(an) * lg); d.line([a[0] * 2, a[1] * 2, b[0] * 2, b[1] * 2], fill=int(az.uniform(150, 255)), width=3)
    ceja = np.asarray(ce.filter(ImageFilter.GaussianBlur(1.0)).resize((w, h), Image.LANCZOS), float) / 255
    # Barba de dos días: puntitos con densidad por zona.
    A = np.abs(X); boca_y = (Y * labio).sum() / max(labio.sum(), 1); zona = suave(.012, -.012, Y - np.interp(A, [0, .024, .042, .062, .08], [boca_y + .010, boca_y + .008, boca_y + .001, boca_y + .028, .045])) * suave(-.10, -.082, Y)
    big = suave(.0105, .006, np.abs(Y - (boca_y + .0165 - A * .30))) * suave(.036, .028, A); can = np.maximum(big, suave(.032, .026, np.sqrt(X ** 2 + (Y - boca_y + .012) ** 2)) * (Y < boca_y + .012))
    punto = Image.fromarray((az.random((h // 2, w // 2)) * 255).astype("uint8")).resize((w, h), Image.BICUBIC); punto = suave(.45, .8, np.asarray(punto, float) / 255)
    gris = lambda x: Image.fromarray((np.clip(x, 0, 1) * 255).astype("uint8"))
    bl = lambda x, r: np.asarray(gris(x).filter(ImageFilter.GaussianBlur(r)), float) / 255
    labio = bl(labio, 3); tapa = bl(tapa, 2)
    Image.merge("RGBA", [gris(labio), gris(ceja), gris(tapa), gris(.35 + .65 * punto)]).save(f"{ARTE}/cara_a.png")
    Image.merge("RGB", [gris(bl(zona, 6)), gris(bl(big, 4)), gris(bl(can, 4))]).save(f"{ARTE}/cara_b.png")
    print("ojo", ex, ey, ojo[2], "boca", boca_y)


def tarea(x): return globals()[x[0]](*x[1:])
if __name__ == "__main__":
    medidas(); cosas = [("cuerpo", False), ("cuerpo", True), ("pintura",), ("vincha",)] + [("cara", i) for i in range(len(CARAS))] + [("pelo", p) for p in PEINADOS]
    if len(sys.argv) > 1: cosas = [c for c in cosas if c[0] in sys.argv[1:] or (len(c) > 1 and str(c[1]) in sys.argv[1:])]
    with ProcessPoolExecutor(4) as ex:
        for _ in ex.map(tarea, cosas): pass
