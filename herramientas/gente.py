#!/usr/bin/env python3
"""Modela a la gente del juego con campos de distancia y la guarda en build/gente/*.bin.

Cada parte es una función "distancia a la superficie"; se unen suave, se extrae la malla y se
le calculan huesos y sombra de contacto. Después `herramientas/gente.gd` la pasa a recursos de Godot.
Necesita: numpy scikit-image fast-simplification.   python3 herramientas/gente.py
"""
import os, struct, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from skimage.measure import marching_cubes
import fast_simplification

AQUI = os.path.dirname(os.path.abspath(__file__))
SALE = os.path.join(AQUI, "..", "build", "gente")
# Puntos: (x a su derecha, y arriba, f hacia adelante).
HUESOS = ["cadera", "torso", "cabeza", "bI", "bD", "aI", "aD", "hI", "hD", "mI", "mD", "pI", "pD", "tI", "tD"]
H = {n: i for i, n in enumerate(HUESOS)}
HOMBRO = np.array([0.185, 1.44, 0.0]); BRAZO, ANTE = 0.285, 0.255
MUSLO = np.array([0.095, 0.91, 0.0]); LM, LP = 0.42, 0.41
A_BRAZO, A_PIERNA = 0.65, 0.12
CABEZA = 1.495


def v(*a): return np.array(a, float)
def largo(p): return np.sqrt((p * p).sum(-1))
def une(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)
def resta(a, b, k): return -une(-a, b, k)
def corta(a, b, k=0.004): return -une(-a, -b, k)
def esfera(p, c, r): return largo(p - v(*c)) - r
def elipse(p, c, r):
    r = v(*r); q = p - v(*c)
    k0 = largo(q / r); k1 = largo(q / (r * r))
    return k0 * (k0 - 1) / np.maximum(k1, 1e-6)
def cono(p, a, b, ra, rb):
    a, b = v(*a), v(*b); ab = b - a
    h = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
    return largo(p - a - h[..., None] * ab) - (ra + (rb - ra) * h)
def caja(p, c, m, r):
    q = np.abs(p - v(*c)) - v(*m) + r
    return largo(np.maximum(q, 0)) + np.minimum(q.max(-1), 0) - r
def espejo(p):
    q = p.copy(); q[..., 0] = np.abs(q[..., 0]); return q
def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def gira(p, eje, ang):
    c, s = np.cos(ang), np.sin(ang); i, j = [(1, 2), (2, 0), (0, 1)][eje]
    q = p.copy(); q[..., i] = c * p[..., i] - s * p[..., j]; q[..., j] = s * p[..., i] + c * p[..., j]
    return q
def perfil(p, tabla, n=2.3):
    """Tronco: radios de ancho y de fondo según la altura."""
    t = np.array(tabla); y = p[..., 1]
    rx, rf, cf = (np.interp(y, t[:, 0], t[:, i]) for i in (1, 2, 3))
    k = (np.abs(p[..., 0] / rx) ** n + np.abs((p[..., 2] - cf) / rf) ** n) ** (1 / n)
    d = (k - 1) * np.minimum(rx, rf)
    return np.maximum(d, np.maximum(t[0, 0] - y, y - t[-1, 0]))


# --- Miembros, cada uno en su propio sistema: cuelga hacia -Y desde el origen ---

def brazo(p, guante=False):
    d = une(cono(p, (0, .02, 0), (0, -.13, .004), .052, .047), cono(p, (0, -.13, .004), (0, -BRAZO, 0), .045, .036), .02)
    y0 = -BRAZO
    d = une(d, cono(p, (0, y0, 0), (.002, y0 - .08, .004), .037, .042), .02)
    d = une(d, cono(p, (.002, y0 - .08, .004), (0, y0 - ANTE, 0), .041, .0265), .025)
    d = np.minimum(d, mano(p - v(0, y0 - ANTE, 0), guante))
    return d

def mano(p, guante=False):
    g = 1.32 if guante else 1.0
    q = p / g
    # Palma hacia adentro; dedos apenas cerrados.
    d = caja(q, (-.002, -.052, .002), (.0135, .046, .038), .013)
    d = une(d, cono(q, (0, .01, 0), (0, -.03, 0), .025, .022), .02)
    for i, (f, l) in enumerate([(.029, .066), (.0105, .075), (-.0085, .069), (-.0265, .054)]):
        a = (-.002, -.092, f); b = (-.008, -.092 - l * .5, f * 1.06); c = (-.024, -.092 - l * .9, f * 1.06)
        r = .0088 if i < 3 else .0078
        d = une(d, np.minimum(cono(q, a, b, r, r * .95), cono(q, b, c, r * .95, r * .8)), .006)
    d = une(d, np.minimum(cono(q, (-.004, -.03, .03), (-.014, -.062, .055), .013, .0105), cono(q, (-.014, -.062, .055), (-.02, -.092, .058), .0105, .0085)), .012)
    d = d * g
    if guante:
        d = np.minimum(d, cono(p, (0, .035, 0), (0, -.01, 0), .037, .036))
    return d

def pierna(p):
    y1 = -LM
    d = une(cono(p, (0, 0, 0), (.0, -.2, .006), .088, .07), cono(p, (0, -.2, .006), (0, y1, .004), .07, .05), .03)
    d = une(d, elipse(p, (0, y1 + .005, .022), (.034, .045, .034)), .025)
    d = une(d, cono(p, (0, y1, 0), (0, y1 - .13, -.018), .049, .053), .03)
    d = une(d, cono(p, (0, y1 - .13, -.018), (0, y1 - LP, -.004), .051, .034), .04)
    return d

def media(p):
    d = pierna(p) - .0045
    d = une(d, elipse(p, (0, -LM - .2, .03), (.036, .11, .022)), .02)  # canillera
    y = p[..., 1]
    puño = np.abs(y + LM + .065) - .017
    d = np.where(puño < 0, d - .003, d)
    return np.maximum(d, y + LM + .048)

def botin(p):
    q = p - v(0, -LM - LP, 0)
    d = cono(q, (0, .012, -.012), (0, -.03, -.022), .041, .04)
    d = une(d, cono(q, (0, -.035, -.02), (.004, -.043, .1), .04, .037), .03)
    d = une(d, elipse(q, (.003, -.047, .13), (.043, .034, .07)), .03)
    d = une(d, cono(q, (0, .0, .02), (.002, -.02, .08), .03, .028), .03)
    d = corta(d, -(q[..., 1] + .072), .006)
    d = np.maximum(d, q[..., 1] - .032)
    # Suela y tapones.
    suela = corta(corta(une(cono(q, (0, -.06, -.03), (.003, -.06, .13), .037, .042), elipse(q, (.003, -.06, .13), (.045, .03, .07)), .02), -(q[..., 1] + .073), .003), q[..., 1] + .06, .003)
    d = np.minimum(d, suela)
    for x, f in [(.02, .15), (-.02, .15), (.027, .1), (-.024, .1), (.02, -.02), (-.02, -.02), (.02, -.045), (-.02, -.045)]:
        d = np.minimum(d, cono(q, (x, -.07, f), (x, -.079, f), .0075, .005))
    return d


# --- Ropa y tronco, en la pose de modelado ---

def eje(ang): return v(np.sin(ang), -np.cos(ang), 0)
def al_miembro(p, origen, ang):
    """Del modelo al sistema del miembro derecho (cuelga en -Y)."""
    q = p - origen; c, s = np.cos(ang), np.sin(ang); o = q.copy()
    o[..., 0] = c * q[..., 0] + s * q[..., 1]; o[..., 1] = -s * q[..., 0] + c * q[..., 1]
    return o
def del_miembro(p, origen, ang):
    c, s = np.cos(ang), np.sin(ang); o = p.copy()
    o[..., 0] = c * p[..., 0] - s * p[..., 1]; o[..., 1] = s * p[..., 0] + c * p[..., 1]
    return o + origen

def arruga(p):
    x, y, f = p[..., 0], p[..., 1], p[..., 2]
    a = np.sin(y * 34 + np.sin(x * 11 + f * 7) * 2.2 + x * 9) * np.sin(x * 17 + f * 21 + 1.3)
    b = np.sin(y * 15 - np.abs(x) * 31 + np.sin(f * 19) * 1.4)
    return a * .0022 * suave(1.35, 1.0, y) + b * .0017 * suave(1.46, 1.3, y)

def camiseta(p, larga=False):
    q = espejo(p)
    d = perfil(q, [(.835, .193, .139, -.004), (.95, .18, .13, -.004), (1.06, .165, .117, 0), (1.2, .176, .127, .006), (1.32, .184, .13, .004),
                   (1.39, .168, .115, -.006), (1.44, .142, .093, -.014), (1.475, .1, .08, -.016), (1.505, .066, .069, -.013), (1.56, .062, .067, -.012)])
    e = eje(A_BRAZO); h = HOMBRO
    fin = .255
    manga = une(cono(q, h - e * .02 + v(-.012, -.014, 0), h + e * .1, .058, .064), cono(q, h + e * .1, h + e * (fin + .05), .064, .077), .03)
    manga = np.maximum(manga, (q - h) @ e - fin)
    d = une(d, manga, .045)
    d = d + arruga(p)
    # Boca del cuello: más baja adelante.
    borde = 1.512 - .34 * q[..., 2]
    d = corta(d, q[..., 1] - borde, .004)
    return resta(d, np.maximum(cono(q, (0, 1.44, -.013), (0, 1.7, -.013), .0565, .0565), borde - .02 - q[..., 1]), .003)

def manga_larga(p):
    q = al_miembro(espejo(p), HOMBRO, A_BRAZO)
    d = une(cono(q, (0, -.2, 0), (0, -BRAZO, 0), .06, .052), cono(q, (0, -BRAZO, 0), (0, -BRAZO - ANTE + .02, 0), .053, .039), .03)
    d = d + np.sin(q[..., 1] * 70 + np.sin(q[..., 2] * 40) * 1.5) * .0022
    return np.maximum(d, -(q[..., 1] + BRAZO + ANTE - .012))

def short_(p):
    q = espejo(p)
    d = perfil(q, [(.80, .165, .115, -.004), (.88, .167, .118, -.006), (.95, .15, .104, -.004), (.99, .13, .09, 0)])
    e = eje(A_PIERNA); m = MUSLO
    fin = .31
    pata = cono(q, m + e * .0, m + e * (fin + .06), .104, .122)
    pata = np.maximum(pata, (q - m) @ e - fin)
    d = une(d, pata, .035)
    x, y, f = p[..., 0], p[..., 1], p[..., 2]
    d = d + (np.sin(x * 38 + y * 12 + np.sin(f * 23)) * .0025 + np.sin(y * 40 + np.abs(x) * 25 + f * 14) * .0015) * suave(.98, .8, y)
    return resta(d, np.maximum(cono(q, m + e * (fin + .015), m + e * (fin + .1), .084, .084), -((q - m) @ e - fin + .02)), .004)


# --- Cabeza: origen en la base del cuello ---

CARAS = [  # quijada, mentón, pómulo, nariz largo, nariz ancho, cara largo, oreja
    dict(q=1.0, m=1.0, p=1.0, nl=1.0, na=1.0, l=0.0, o=1.0),
    dict(q=1.13, m=1.25, p=.9, nl=1.12, na=1.15, l=.004, o=1.1),
    dict(q=.9, m=.85, p=1.12, nl=.88, na=.9, l=-.004, o=.95),
    dict(q=1.02, m=1.0, p=1.18, nl=.92, na=1.38, l=0.0, o=.9),
    dict(q=.94, m=1.1, p=.95, nl=1.3, na=1.0, l=.008, o=1.2),
]

def craneo(p, c):
    q = espejo(p)
    d = elipse(q, (0, .186, -.014), (.0765, .087, .096))
    d = une(d, elipse(q, (0, .152, .022), (.0665, .08, .068)), .025)
    return d

def cabeza(p, c):
    q = espejo(p); l = c["l"]; k = c["q"]
    d = craneo(p, c)
    d = une(d, elipse(q, (0, .108 - l, .03), (.054 * k, .06, .056)), .02)
    d = une(d, cono(q, (.052 * k, .1 - l, -.004), (.02, .062 - l, .066), .0165, .0165), .022)
    d = une(d, elipse(q, (0, .0585 - l, .074), (.021 * c["m"], .0165, .0175)), .018)
    d = une(d, elipse(q, (.044, .134, .062), (.021 * c["p"], .015, .021 * c["p"])), .018)      # pómulo
    d = une(d, cono(q, (.01, .174, .0865), (.046, .177, .066), .0085, .0085), .013)              # arco de la ceja
    d = resta(d, elipse(q, (.0325, .1565, .1), (.0195, .0125, .0215)), .011)                     # órbita
    n = 0.106 + .013 * (c["nl"] - 1)
    d = une(d, cono(q, (0, .166, .087), (0, .126, n), .0068, .0098 * c["na"]), .010)              # tabique
    d = une(d, esfera(q, (0, .1225, n + .002), .0118 * (.6 + .4 * c["na"])), .006)
    d = une(d, elipse(q, (.0125 * c["na"], .1185, .0965), (.0082, .0076, .0105)), .005)           # aletas
    d = resta(d, elipse(q, (.0062 * c["na"], .1115, .1035), (.0033, .0032, .0048)), .003)         # fosas
    # Boca: dos labios y la línea entre ellos.
    d = une(d, elipse(q, (0, .087 - l * .6, .083), (.03, .02, .0165)), .012)
    d = une(d, cono(q, (.0, .0925 - l * .6, .1), (.019, .0895 - l * .6, .0905), .0046, .0028), .004)
    d = une(d, cono(q, (.0, .0835 - l * .6, .0985), (.017, .086 - l * .6, .0905), .0052, .003), .004)
    d = resta(d, cono(q, (0, .0885 - l * .6, .1055), (.023, .0878 - l * .6, .0925), .0013, .0011), .003)
    # Ojo y párpados.
    ojo = esfera(q, (.0322, .1555, .0705), .0158)
    parp = resta(esfera(q, (.0322, .1555, .0705), .0176), elipse(q, (.0322, .1548, .0905), (.0158, .0068, .03)), .002)
    d = np.minimum(d, ojo)
    d = une(d, np.maximum(parp, .060 - q[..., 2]), .003)
    # Oreja.
    o = c["o"]; e = gira(q - v(.0755, .1475, -.012), 1, .42); e = gira(e, 0, -.12)
    oreja = elipse(e, (0, 0, 0), (.0085, .0315 * o, .0185 * o))
    oreja = resta(oreja, elipse(e, (.008, .003, .001), (.0065, .0205 * o, .0105 * o)), .004)
    d = une(d, oreja, .005)
    # Cuello.
    d = une(d, cono(q, (0, -.075, -.018), (0, .07, -.014), .054, .05), .018)
    d = une(d, cono(q, (.05, .115, -.02), (.012, -.03, .03), .011, .011), .018)
    return une(d, elipse(q, (0, .028, .036), (.011, .013, .011)), .012)                           # nuez

def nacimiento(p, frente=.222, sien=.176, nuca=.085):
    """Altura donde empieza el pelo según hacia dónde mira el punto."""
    a = np.arctan2(np.abs(p[..., 0]), p[..., 2] + .01)
    return np.interp(a, [0, .5, .85, 1.12, 1.45, 1.75, 2.1, 3.15], [frente, frente - .002, frente - .012, sien, sien - .034, sien - .006, nuca + .035, nuca])

def ruido(p, f, s=0):
    x, y, z = p[..., 0] * f, p[..., 1] * f, p[..., 2] * f
    return (np.sin(x + 1.7 * np.sin(z * .9 + s)) * np.sin(y * 1.1 + 1.3 * np.sin(x * .8 + s)) + np.sin(z * 1.2 + 1.5 * np.sin(y * .7 + s)) * np.sin(x * .9 + y * .6)) * .5

def pelo(p, cual):
    c = CARAS[0]; q = espejo(p); d0 = craneo(p, c)
    x, y, f = p[..., 0], p[..., 1], p[..., 2]
    def capa(grosor, **k): return corta(d0 - grosor, nacimiento(p, **k) - y, .008)
    if cual == "corto":
        g = .006 + .009 * suave(.2, .27, y)
        return capa(g + .0016 * np.sin(np.arctan2(x, f) * 34 + y * 60) * suave(.18, .24, y))
    if cual == "jopo":
        d = capa(.0055 + .006 * suave(.2, .26, y))
        t = une(cono(q, (0, .252, .068), (.03, .25, .056), .024, .02), cono(q, (0, .282, .03), (.026, .272, -.02), .02, .012), .03)
        return une(d, t, .022) + .0022 * np.sin(x * 260 + f * 60)
    if cual == "raya":
        d = capa(.012 + .006 * suave(.21, .26, y), frente=.214)
        t = une(cono(p, (.035, .262, .05), (-.05, .236, .074), .02, .017), cono(p, (-.05, .236, .074), (-.08, .19, .03), .017, .009), .02)
        d = une(d, t, .02)
        d = resta(d, cono(p, (.04, .283, .06), (.045, .285, -.04), .005, .004), .004)
        return d + .0018 * np.sin((x * .6 + y) * 300 + f * 90)
    if cual == "rulos":
        d = capa(.026, frente=.21, sien=.168, nuca=.075)
        return d - .0085 * ruido(p, 175) - .004 * ruido(p, 300, 2.)
    if cual == "afro":
        d = corta(elipse(p, (0, .215, -.022), (.121, .108, .122)), nacimiento(p, .207, .16, .07) - y, .015)
        return d - .0045 * ruido(p, 240)
    if cual == "largo":
        d = capa(.013, frente=.218, sien=.17, nuca=.02)
        caida = une(cono(q, (.052, .19, -.06), (.05, .01, -.052), .034, .023), cono(q, (0, .19, -.085), (0, -.01, -.075), .034, .03), .03)
        caida = une(caida, cono(q, (.078, .185, -.01), (.071, .06, -.03), .013, .011), .02)
        return une(d, caida, .02) + .0028 * np.sin(np.arctan2(x, f + .02) * 40 + np.sin(y * 30) * .8)
    if cual == "cresta":
        d = capa(.0035)
        z = np.clip((f + .075) / .16, 0, 1)
        t = cono(q, (0, .245, .068), (0, .262, -.03), .019, .021)
        t = une(t, cono(q, (0, .262, -.03), (0, .19, -.105), .021, .015), .02)
        t = une(t, cono(q, (0, .275, .055), (0, .29, -.03), .011, .012), .02)
        return une(d, t, .008) + .0024 * np.sin(f * 210 + y * 60)
    if cual == "rodete":
        d = capa(.007, frente=.224)
        t = esfera(p, (0, .272, -.07), .031) - .003 * np.sin(np.arctan2(x, f + .07) * 9 + y * 160)
        return une(d + .0016 * np.sin((x * 1. + y * .4) * 330), t, .006)
    if cual == "trencitas":
        d = capa(.006)
        s = np.abs(np.sin(np.clip(x / (.08), -1, 1) * 12.5))
        return d - .0052 * s * suave(.17, .2, y) + .0018 * np.sin(f * 420 + y * 200)
    if cual == "barba":
        d = cabeza(p, c) - .0085 + .002 * np.sin(x * 330 + y * 90)
        tope = np.interp(np.abs(x), [0, .02, .032, .05, .075], [.066, .068, .098, .112, .15])
        d = corta(d, y - tope, .006)
        d = corta(d, .036 - y, .01)
        d = corta(d, .004 - f, .008)
        big = np.maximum(cabeza(p, c) - .006, np.maximum(np.abs(y - .1015 + np.abs(x) * .28) - .0055, np.abs(x) - .034))
        return np.minimum(d, np.maximum(big, .06 - f))
    if cual == "vincha":
        d = np.abs(d0 - .0165) - .003
        alt = .212 - (f + .02) * -.12
        return np.maximum(d, np.abs(y - alt) - .012)
    raise KeyError(cual)


# --- De campo a malla ---

def malla(fn, lo, hi, paso, caras, corrige=None):
    lo, hi = np.array(lo, float), np.array(hi, float)
    n = np.ceil((hi - lo) / paso).astype(int) + 1
    ejes = [lo[i] + np.arange(n[i]) * paso for i in range(3)]
    g = np.stack(np.meshgrid(*ejes, indexing="ij"), -1)
    campo = np.concatenate([fn(b) for b in np.array_split(g, max(1, n[0] // 12), 0)], 0)
    campo = np.pad(campo, 1, constant_values=1.0)
    pts, tri, _, _ = marching_cubes(campo, 0.0, spacing=(paso,) * 3)
    pts = pts + lo - paso
    # Alisa los escalones de la grilla pegando los vértices al campo.
    for _ in range(2):
        nn = normal(fn, pts, paso * .4)
        pts = pts - nn * np.clip(fn(pts), -paso, paso)[:, None] * .8
    if len(tri) > caras:
        pts, tri = fast_simplification.simplify(pts.astype(np.float32), tri.astype(np.int32), target_count=caras, agg=5)
        pts = pts.astype(float)
    nn = normal(fn, pts, .0025)
    # Que todos los triángulos miren para afuera.
    c = np.cross(pts[tri[:, 1]] - pts[tri[:, 0]], pts[tri[:, 2]] - pts[tri[:, 0]])
    if (c * nn[tri].mean(1)).sum() < 0:
        tri = tri[:, ::-1]
    return pts, nn, tri

def normal(fn, p, e):
    g = np.stack([fn(p + v(*(np.eye(3)[i] * e))) - fn(p - v(*(np.eye(3)[i] * e))) for i in range(3)], -1)
    return g / np.maximum(largo(g), 1e-9)[:, None]

def contacto(todo, p, n):
    s = np.zeros(len(p))
    for h, w in ((.012, .9), (.03, .8), (.065, .6), (.13, .35)):
        s += w * np.clip(1 - todo(p + n * h) / h, 0, 1.4)
    return np.clip(1 - s * .42, .25, 1)

def pesa(n, **k):
    w = np.zeros((n, len(HUESOS)))
    for hueso, val in k.items(): w[:, H[hueso]] = val
    return w

def lado_malla(m, izq):
    if not izq: return m
    p, n, t = m
    return p * v(-1, 1, 1), n * v(-1, 1, 1), t[:, ::-1]


def cuerpo(arquero, escala):
    """Brazos, piernas, medias, botines, camiseta y short: una sola malla con etiquetas."""
    piezas = []
    fb = lambda p: brazo(p, arquero)
    def todo(p):
        q = espejo(p)
        d = np.minimum(camiseta(p), short_(p))
        d = np.minimum(d, fb(al_miembro(q, HOMBRO, A_BRAZO)))
        l = al_miembro(q, MUSLO, A_PIERNA)
        d = np.minimum(d, np.minimum(media(l), np.minimum(pierna(l), botin(l))))
        if arquero: d = np.minimum(d, manga_larga(p))
        return np.minimum(d, cabeza(p - v(0, CABEZA, 0), CARAS[0]))
    def pon(m, etiqueta, w, u=None):
        p, n, t = m
        piezas.append((p, n, t, w, np.full(len(p), etiqueta, float) if np.isscalar(etiqueta) else etiqueta, contacto(todo, p, n), u))
    k = escala
    brz = malla(lambda p: np.maximum(fb(p), p[..., 1] + .12), (-.09, -.80, -.09), (.08, -.1, .11), .0042, int((1500 if not arquero else 1300) * k))
    prn = malla(lambda p: np.maximum(np.maximum(pierna(p), p[..., 1] + .14), -(p[..., 1] + LM + .09)), (-.1, -.54, -.1), (.1, -.12, .1), .006, int(420 * k))
    med = malla(lambda p: np.maximum(media(p), -(p[..., 1] + LM + LP - .02)), (-.08, -.83, -.1), (.08, -.44, .1), .005, int(620 * k))
    bot = malla(botin, (-.07, -.93, -.1), (.07, -.78, .23), .0045, int(760 * k))
    for izq in (False, True):
        s = "I" if izq else "D"
        def llevar(m, origen, ang):
            p, n, t = m
            return lado_malla((del_miembro(p, origen, ang), del_miembro(n, 0 * origen, ang), t), izq)
        y = brz[0][:, 1]
        codo = suave(-BRAZO + .045, -BRAZO - .045, y); mu = suave(-BRAZO - ANTE + .03, -BRAZO - ANTE - .025, y)
        w = pesa(len(y), **{"b" + s: 1 - codo, "a" + s: codo * (1 - mu), "h" + s: mu})
        et = np.where(y < -BRAZO - ANTE + .036, 5.0, 0.0) if arquero else 0.0
        pon(llevar(brz, HOMBRO, A_BRAZO), et, w)
        for m, et in ((prn, 0.0), (med, 3.0), (bot, 4.0)):
            y = m[0][:, 1]
            rod = suave(-LM + .06, -LM - .06, y); tob = suave(-LM - LP + .05, -LM - LP + .0, y)
            w = pesa(len(y), **{"m" + s: 1 - rod, "p" + s: rod * (1 - tob), "t" + s: tob})
            # Para medias y botines la "x" de la tela es la del propio miembro.
            pon(llevar(m, MUSLO, A_PIERNA), et, w, m[0] - v(0, -LM - LP, 0))
    def w_camisa(p, larga=False):
        q = espejo(p); s = al_miembro(q, HOMBRO, A_BRAZO)
        b = suave(.05, -.1, s[:, 1] + np.clip(np.abs(s[:, 2]) - .05, 0, 1)) * suave(.085, .16, q[:, 0]) * suave(-.135, -.07, s[:, 0])
        cad = suave(1.06, .93, p[:, 1]) * (1 - b)
        der = p[:, 0] > 0
        cae = suave(.93, .85, p[:, 1]) * .3 * suave(.01, .07, q[:, 0]) * (1 - b)
        w = pesa(len(p), torso=(1 - b) * (1 - cad / np.maximum(1 - b, 1e-6)), cadera=cad - cae * cad)
        codo = suave(-BRAZO + .06, -BRAZO - .06, s[:, 1]) if larga else 0 * b
        for i, lado in enumerate("DI"):
            si = der if lado == "D" else ~der
            w[:, H["b" + lado]] = np.where(si, b * (1 - codo), 0); w[:, H["a" + lado]] = np.where(si, b * codo, 0)
            w[:, H["m" + lado]] = np.where(si, cae * cad, 0)
        return w, b, s
    cam = malla(camiseta, (-.46, .82, -.17), (.46, 1.58, .17), .0075, int(3200 * k))
    w, b, s = w_camisa(cam[0])
    pon(cam, 1.0, w)
    if arquero:
        ml = malla(lambda p: np.where(p[..., 0] > 0, manga_larga(p), 1.), (.2, .85, -.09), (.72, 1.42, .09), .0065, int(620 * k))
        for izq in (False, True):
            m = lado_malla(ml, izq); w, _, s = w_camisa(m[0], True)
            pon(m, 1.5, w)
    sh = malla(short_, (-.29, .56, -.17), (.29, 1.05, .17), .0085, int(1250 * k))
    p = sh[0]; q = espejo(p); s = al_miembro(q, MUSLO, A_PIERNA)
    m = suave(.03, -.13, s[:, 1]); medio = suave(-.045, .045, p[:, 0])
    pon(sh, 2.0, pesa(len(p), cadera=1 - m, mD=m * medio, mI=m * (1 - medio)), np.stack([s[:, 0], s[:, 1], s[:, 2]], -1))
    return junta(piezas)


def junta(piezas):
    P, N, T, W, E, A, U = [], [], [], [], [], [], []
    base = 0
    for p, n, t, w, e, a, u in piezas:
        P.append(p); N.append(n); T.append(t + base); W.append(w); E.append(e); A.append(a); U.append(p if u is None else u)
        base += len(p)
    return [np.concatenate(x) for x in (P, N, T, W, E, A, U)]


def guarda(nombre, m):
    p, n, t, w, e, a, u = m
    idx = np.argsort(-w, 1)[:, :4]
    val = np.take_along_axis(w, idx, 1); val /= val.sum(1, keepdims=True)
    f = lambda x: (x * v(1, 1, -1)).astype("<f4")  # en Godot se mira hacia -Z
    os.makedirs(SALE, exist_ok=True)
    with open(os.path.join(SALE, nombre + ".bin"), "wb") as o:
        o.write(struct.pack("<II", len(p), len(t)))
        for x in (f(p), f(n), f(u), np.stack([e, a], -1).astype("<f4"), idx.astype("<i4"), val.astype("<f4"), t.astype("<i4")):
            o.write(x.tobytes())
    print(f"{nombre}: {len(p)} vértices, {len(t)} triángulos", flush=True)


def tarea(x):
    tipo, cual, nivel = x
    k = (1.0, .42)[nivel]; suf = ("", "_l")[nivel]
    if tipo == "cuerpo":
        return guarda(("jugador", "arquero")[cual] + suf, cuerpo(bool(cual), k))
    lo, hi = (-.14, -.09, -.16), (.14, .36, .15)
    if tipo == "cara":
        c = CARAS[cual]; fn = lambda p: np.maximum(cabeza(p, c), -.07 - p[..., 1])
        m = malla(fn, lo, hi, .0032, int(4200 * k)); y = m[0][:, 1]
        cu = suave(.055, -.03, y)
        w = pesa(len(y), cabeza=1 - cu, torso=cu); nombre = "cara%d" % cual; et = 0.0
        todo = lambda p: np.minimum(fn(p), camiseta(p + v(0, CABEZA, 0)))
    else:
        fn = lambda p: pelo(p, cual)
        m = malla(fn, lo, hi, .0036 if cual != "vincha" else .003, int({"rulos": 2600, "afro": 2000, "vincha": 700, "barba": 1300}.get(cual, 1700) * k)); y = m[0][:, 1]
        # El pelo largo cae sobre los hombros.
        cu = suave(.03, -.05, y) * .5; w = pesa(len(y), cabeza=1 - cu, torso=cu); nombre = "pelo_" + cual; et = 0.0
        todo = lambda p: np.minimum(fn(p), cabeza(p, CARAS[0]))
    a = contacto(todo, m[0], m[1])
    p = m[0] + v(0, CABEZA, 0)
    guarda(nombre + suf, [p, m[1], m[2], w, np.zeros(len(p)), a, m[0]])


PELOS = ["corto", "jopo", "raya", "rulos", "afro", "largo", "cresta", "rodete", "trencitas", "barba", "vincha"]
if __name__ == "__main__":
    cosas = [("cuerpo", c, n) for c in (0, 1) for n in (0, 1)] + [("cara", c, n) for c in range(len(CARAS)) for n in (0, 1)] + [("pelo", c, n) for c in PELOS for n in (0, 1)]
    if len(sys.argv) > 1: cosas = [c for c in cosas if any(str(c[1]) == a or c[0] == a for a in sys.argv[1:])]
    with ProcessPoolExecutor(4) as ex:
        for _ in ex.map(tarea, cosas): pass
