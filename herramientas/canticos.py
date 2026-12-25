#!/usr/bin/env python3
"""La hinchada, desde cero: letras y melodías propias cantadas por un coro sintetizado.

Cada sílaba la dice espeak-ng; WORLD separa altura, timbre y soplido, y de ahí salen las notas y
las voces: cada una con otro timbre, un poco tarde y un poco desafinada. Encima van bombo, platillo
y palmas, y todo pasa por el eco del estadio.
Necesita numpy, pyworld, espeak-ng y ffmpeg.   python3 herramientas/canticos.py [cuál…]
Los nombres de los clubes salen de sonido/nombres.txt (herramientas/nombres.gd):   … nombres
"""
import os, re, subprocess, sys, unicodedata
from concurrent.futures import ProcessPoolExecutor
import numpy as np, pyworld
R = 32000; C = 160  # muestras por segundo y por paso de control
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sonido")
VOCAL = dict(a=(780, 1280, 2600, 1.0), e=(500, 1820, 2560, .9), i=(320, 2150, 2900, .72), o=(510, 900, 2500, .95), u=(350, 760, 2400, .72))
NASAL = dict(m=(260, 1050, 2200, .32), n=(270, 1500, 2500, .34), l=(360, 1250, 2600, .5), r=(450, 1300, 2300, .4), b=(260, 900, 2300, .1), d=(280, 1600, 2600, .1), g=(280, 1400, 2300, .1), y=(300, 2000, 2700, .45), v=(280, 900, 2300, .14))
RUIDO = dict(s=(5200, .05), t=(3800, .035), k=(2200, .04), p=(1300, .035), j=(1900, .05), f=(4200, .035), c=(3400, .06))

# (sílaba, semitonos sobre la tónica, tiempos). "_" es silencio. Letras y melodías hechas para el juego.
def L(texto): return [(a, int(b), float(c)) for a, b, c in (x.split(":") for x in texto.split())]
CANTOS = {
    "marcha": dict(bpm=132, tonica=147, compas=32, notas=L("""
        va:7:1 mos:7:.5 los:9:.5 del:7:1 ba:4:1 rrio:2:1.5 _:0:.5 que:0:1 hoy:2:1 te:4:.5 ven:4:.5 go:5:1 a:4:.5 len:2:.5 tar:4:2 _:0:1
        con:4:1 el:5:1 bom:7:1 boy:7:.5 la:9:.5 ban:11:1 de:9:1 ra:7:1.5 _:0:.5 no:5:1 pa:4:.5 ra:5:.5 mos:4:1 de:2:1 can:-1:.5 tar:0:2.5 _:0:3"""),
        bombo="x...x...x...x.x.", palmas="..x...x...x...x."),
    "saltando": dict(bpm=148, tonica=165, compas=32, notas=L("""
        o:0:1 o:4:1 o:5:1 o:7:2 o:5:1 o:4:1 _:0:1 o:2:1 o:5:1 o:4:1 o:2:2 o:0:1 o:-3:1 _:0:1
        o:0:1 o:4:1 o:7:1 o:9:2 o:7:1 o:5:1 _:0:1 ga:5:.5 na:5:.5 mos:4:1 to:2:.5 dos:2:.5 jun:4:1 tos:0:2 _:0:2"""),
        bombo="x.x.x.x.x.x.x.xx", palmas="x.x.x.x.x.x.x.x."),
    "querer": dict(bpm=104, tonica=139, compas=32, notas=L("""
        en:0:.5 la:2:.5 llu:4:1.5 viay:4:.5 con:2:.5 el:4:.5 sol:7:3 _:0:1 siem:9:1 preal:7:.5 la:5:.5 do:4:1.5 de:2:.5 tua:4:1 mor:2:2 _:0:1
        no:0:.5 me:2:.5 pi:4:1.5 das:4:.5 que:5:.5 me:7:.5 va:9:1.5 ya:7:1.5 _:0:1 quea:5:.5 quí:4:.5 na:2:1 cí:4:1 yo:2:.5 a:-1:.5 quí:0:2.5 _:0:1.5"""),
        bombo="x.....x.x.......", palmas=""),
    "dale": dict(bpm=126, tonica=175, compas=16, grito=True, notas=L("""
        da:5:.5 le:5:.5 da:5:.5 le:5:.5 _:0:2 da:5:.5 le:5:.5 da:7:.5 le:4:.5 _:0:2
        da:5:.5 le:5:.5 da:5:.5 le:5:.5 _:0:2 que:4:.5 se:5:.5 vie:7:1 ne:5:.5 el:4:.5 gol:0:1"""),
        bombo="x...x...x.x.x...", palmas="........x.x.xxx."),
    "temporal": dict(bpm=140, tonica=156, compas=32, notas=L("""
        que:0:.5 se:0:.5 pren:4:1 da:4:.5 la:2:.5 tri:4:.5 bu:5:1.5 na:4:1 _:0:2 que:2:.5 se:2:.5 ven:5:1 gael:5:.5 tem:4:.5 po:2:1 ral:-1:2 _:0:1.5
        es:0:.5 tahin:0:.5 cha:4:1 da:4:.5 no:5:.5 se:7:1 ca:9:1.5 lla:7:1 _:0:1.5 ni:5:.5 des:5:.5 pués:7:1 del:5:.5 pi:4:.5 ta:2:1 zo:2:1 fi:-1:.5 nal:0:2 _:0:1"""),
        bombo="x..x..x.x..x..x.", palmas="x...x...x...x..."),
    "buenas": dict(bpm=116, tonica=147, compas=32, notas=L("""
        cuan:4:.5 do:4:.5 la:5:.5 pe:7:.5 lo:7:1 ta:5:.5 rue:4:1.5 da:2:1 _:0:2 se:2:.5 me:2:.5 va:4:1 to:5:.5 da:4:.5 la:2:1 voz:0:2.5 _:0:1.5
        yo:4:.5 te:4:.5 si:5:.5 goen:7:.5 las:7:.5 bue:9:1.5 nas:7:1 _:0:1 yen:7:.5 las:5:.5 ma:4:1.5 las:2:1 _:0:.5 vos:4:1.5 y:2:1 yo:0:2.5 _:0:1"""),
        bombo="x...x.x.x...x...", palmas="....x.......x..."),
    "zurdazo": dict(bpm=120, tonica=185, compas=16, grito=True, notas=L("""
        zur:4:1 da:7:1 zo:4:1 _:0:5 zur:4:1 da:7:1 zo:4:1 _:0:1 qué:7:.5 zur:7:.5 da:9:1 zo:5:1 _:0:1"""),
        bombo="x...x...x.......", palmas="............x.x.xxx.x..........."),
}

P = 5.0; PASO = P / 1000  # ms por cuadro de WORLD
def decir(texto, vel=125):
    """Una toma hablada, separada en altura, timbre y soplido, sin los silencios."""
    d = subprocess.run(["espeak-ng", "-v", "es-419", "-s", str(vel), "-p", "35", "-a", "120", "--stdout", texto], capture_output=True, check=True).stdout
    d = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", "-", "-ar", str(R), "-ac", "1", "-f", "s16le", "-"], input=d, capture_output=True, check=True).stdout
    x = np.frombuffer(d, "<i2").astype(float) / 32768; f0, t = pyworld.harvest(x, R, f0_floor=60, f0_ceil=350, frame_period=P)
    sp = pyworld.cheaptrick(x, f0, t, R); ap = pyworld.d4c(x, f0, t, R)
    e = np.sqrt(sp.sum(1)); ok = np.nonzero(e > e.max() * .02)[0]; a, b = ok[0], ok[-1] + 1
    return f0[a:b], sp[a:b], ap[a:b], e[a:b]

def estirar(cuadros, desde, hasta, largo):
    """Índices que alargan sólo la vocal: [desde, hasta) ocupa lo que haga falta."""
    cola = cuadros - hasta; medio = max(4, largo - desde - cola)
    if desde + cola + 4 > largo:  # nota corta: se aprieta todo parejo
        return np.linspace(0, cuadros - 1, largo)
    return np.concatenate([np.arange(desde), np.linspace(desde, hasta, medio, endpoint=False), np.arange(hasta, cuadros)])[:largo]

def toma(m, idx):
    a = np.clip(np.floor(idx).astype(int), 0, len(m) - 1); b = np.minimum(a + 1, len(m) - 1); w = idx - a
    return m[a] * (1 - w[:, None]) + m[b] * w[:, None]

def partitura(canto):
    """La canción entera por cuadros: nota, qué partes tienen voz, timbre y soplido."""
    seg = 60 / canto["bpm"]; n = int(round(canto["compas"] * seg / PASO)); nf = pyworld.get_cheaptrick_fft_size(R) // 2 + 1
    nota = np.zeros(n); son = np.zeros(n, bool); SP = np.full((n, nf), 1e-12); AP = np.ones((n, nf)); t0 = 0.; dichas = {}
    assert abs(sum(x[2] for x in canto["notas"]) - canto["compas"]) < 1e-6, sum(x[2] for x in canto["notas"])
    for sil, st, tiempos in canto["notas"]:
        a, b = int(round(t0 * seg / PASO)), min(n, int(round((t0 + tiempos) * seg / PASO))); t0 += tiempos
        if sil == "_": nota[a:b] = nota[a - 1]; continue
        nota[a:b] = st
        if canto.get("grito"): b = a + int((b - a) * .85)
        if sil not in dichas: dichas[sil] = decir(sil)
        f0, sp, ap, e = dichas[sil]
        fuerte = np.nonzero((e > e.max() * .62) & (f0 > 0))[0]; u, w = fuerte[0], fuerte[-1] + 1; u, w = u + (w - u) // 4, w - (w - u) // 4
        idx = estirar(len(f0), u, max(w, u + 1), b - a); k = 1 / np.median(e[fuerte]) ** 2
        env = np.minimum(1, (b - a - np.arange(b - a)) / 5)
        
        # Las consonantes van más fuertes: en un coro son lo primero que se borra.
        d = toma(e[:, None], idx)[:, 0] / np.median(e[fuerte]); env = env * np.where(d < .5, 2.0, 1.0)
        SP[a:b] = np.maximum(toma(sp, idx) * k * env[:, None] ** 2, 1e-12); AP[a:b] = toma(ap, idx); son[a:b] = f0[np.round(idx).astype(int).clip(0, len(f0) - 1)] > 0
    return nota, son, SP, AP, n

def liso(x, k):
    """Suaviza en ronda, para que el final empalme con el principio."""
    v = np.hanning(k + 2)[1:-1]; v /= v.sum()
    p = np.concatenate([x[-k:], x, x[:k]]); return np.convolve(p, v, "same")[k:-k]

def voz(nota, F, S, tonica, r, mujer, grito):
    n = len(nota); N = n * C
    tarde = int(abs(r.normal(0, .032)) * R / C)
    nota, F, S = np.roll(nota, tarde), np.roll(F, tarde, 0), np.roll(S, tarde, 0)
    st = liso(nota, 9) + liso(r.normal(0, 1, n), 60) * .9 + r.normal(0, .16) + .12 * np.sin(np.arange(n) * C / R * 2 * np.pi * r.uniform(4.6, 6) + r.uniform(0, 6))
    if grito: st = st + r.normal(0, .8)
    f0 = tonica * 2 ** (st / 12) * (2 if mujer else 1)
    esc = r.uniform(1.1, 1.2) if mujer else r.uniform(.93, 1.07)
    form = np.stack([liso(F[:, i], 7) for i in range(3)], 1) * esc
    vol = liso(F[:, 3], 5) * (1 + .25 * liso(r.normal(0, 1, n), 40) * 6)
    f0s = np.interp(np.arange(N) / C, np.arange(n), f0); fase = 2 * np.pi * np.cumsum(f0s) / R + r.uniform(0, 6)
    out = np.zeros(N, np.float32); tilt = r.uniform(.45, .75) if grito else r.uniform(.6, .95)
    for h in range(1, int(4600 / f0.mean()) + 1):
        f = f0 * h
        g = sum(a / (1 + ((f - form[:, i]) / b) ** 2) for i, (a, b) in enumerate([(1, 95), (.62, 130), (.34, 210)])) + .02
        a = np.interp(np.arange(N) / C, np.arange(n), vol * g * h ** -tilt)
        out += (a * np.sin(fase * h)).astype(np.float32)
    # Consonantes sopladas.
    ru = r.standard_normal(N); sa = np.interp(np.arange(N) / C, np.arange(n), liso(S[:, 1], 3))
    if S[:, 1].max() > 0:
        fr = np.fft.rfft(ru); q = np.fft.rfftfreq(N, 1 / R); fr *= np.exp(-((q - 3600) / 1900) ** 2); ru = np.fft.irfft(fr, N); out += (ru / ru.std() * sa * .9).astype(np.float32)
    pan = r.uniform(.15, .85); return np.stack([out * np.cos(pan * np.pi / 2), out * np.sin(pan * np.pi / 2)]) * r.uniform(.6, 1.2)

def cantante(nota, son, SP, AP, tonica, r, mujer, grito, ronda_=True):
    """Una persona del coro: otro timbre, otra afinación, y llega un poco tarde."""
    n = len(nota); t = abs(r.normal(0, .016)); tarde = int(t / PASO)
    st = liso(np.roll(nota, tarde), 11) + liso(r.normal(0, 1, n), 90) * 1.1 + r.normal(0, .2) + .14 * np.sin(np.arange(n) * PASO * 2 * np.pi * r.uniform(4.6, 6) + r.uniform(0, 6))
    if grito: st += r.normal(0, .9)
    f0 = tonica * 2 ** (st / 12) * (2 if mujer else 1) * np.roll(son, tarde)
    nf = SP.shape[1]; q = np.arange(nf) * R / 2 / (nf - 1); esc = r.uniform(1.1, 1.22) if mujer else r.uniform(.9, 1.1)
    i = np.clip(np.arange(nf) / esc, 0, nf - 1); a = i.astype(int); b = np.minimum(a + 1, nf - 1); w = i - a
    # A los gritos hay más brillo entre 1 y 4 kHz.
    brillo = 10 ** ((r.uniform(5, 11) * np.exp(-((np.log2(np.maximum(q, 50)) - 11.2) / 1.1) ** 2)) / 10)
    sp = np.roll((SP[:, a] * (1 - w) + SP[:, b] * w) * brillo, tarde, 0); ap = np.roll(np.clip(AP + r.uniform(0, .12), 0, 1), tarde, 0)
    x = pyworld.synthesize(f0, np.ascontiguousarray(sp), np.ascontiguousarray(ap), R, P)
    N = int(round(n * PASO * R)); y = np.zeros(N); 
    for k in range(0, len(x), N): z = x[k:k + N]; y[:len(z)] += z
    pan = r.uniform(.15, .85); return np.stack([y * np.cos(pan * np.pi / 2), y * np.sin(pan * np.pi / 2)]) * r.uniform(.6, 1.2)

def eco(n, seg, r, brillo=2600):
    t = np.arange(int(seg * R)) / R; x = r.standard_normal((2, len(t))) * np.exp(-t * 6.9 / seg)
    f = np.fft.rfft(x); q = np.fft.rfftfreq(len(t), 1 / R); x = np.fft.irfft(f / (1 + (q / brillo) ** 2), len(t)); x /= np.sqrt((x ** 2).sum(1, keepdims=True))
    y = np.zeros((2, n));
    for i in range(0, len(t), n): p = x[:, i:i + n]; y[:, :p.shape[1]] += p  # la cola da la vuelta
    return y

def ronda(x, imp): return np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(imp), x.shape[-1])

def bombo(r):
    t = np.arange(int(.5 * R)) / R
    return np.sin(2 * np.pi * (58 * t + 5.5 * (1 - np.exp(-t * 26)))) * np.exp(-t * 9) + .22 * r.standard_normal(len(t)) * np.exp(-t * 60)
def platillo(r):
    t = np.arange(int(.35 * R)) / R; f = np.fft.rfft(r.standard_normal(len(t))); q = np.fft.rfftfreq(len(t), 1 / R); x = np.fft.irfft(f * (q > 5200), len(t)); return x / x.std() * np.exp(-t * 14) * .2
def palma(r):
    t = np.arange(int(.09 * R)) / R; f = np.fft.rfft(r.standard_normal(len(t))); q = np.fft.rfftfreq(len(t), 1 / R); fc = r.uniform(1000, 2100); x = np.fft.irfft(f * np.exp(-((q - fc) / 700) ** 2), len(t)); return x / x.std() * np.exp(-t * 62)

def guardar(nombre, x, pico, q=4, mono=False):
    x = np.tanh(x / np.abs(x).max() * 1.6); x = x / np.abs(x).max() * pico
    d = (x.T * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(R), "-ac", "2", "-i", "-", *(["-ac", "1", "-ar", "16000"] if mono else []), "-c:a", "libvorbis", "-q:a", str(q), "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", os.path.join(D, nombre + ".ogg")], input=d, check=True)
    print(nombre, "%.1f s" % (x.shape[1] / R), flush=True)

def canto(nombre):
    c = CANTOS[nombre]; r = np.random.default_rng(sum(map(ord, nombre))); nota, son, SP, AP, n = partitura(c); N = int(round(n * PASO * R))
    coro = np.zeros((2, N))
    for i in range(28): coro += cantante(nota, son, SP, AP, c["tonica"], r, i % 5 == 4, c.get("grito", False))
    coro /= coro.std()
    perc = np.zeros((2, N)); paso = 60 / c["bpm"] / 4 * R
    for k in range(c["compas"] * 4):
        def pon(x, g, d=0):
            i = (int(k * paso + d * R) + np.arange(x.shape[-1])) % N; np.add.at(perc[0], i, x * g * r.uniform(.8, 1)); np.add.at(perc[1], i, x * g * r.uniform(.8, 1))
        if c["bombo"] and c["bombo"][k % 16] == "x": pon(bombo(r), 2.6); pon(platillo(r), .8)
        if c["palmas"] and c["palmas"][k % len(c["palmas"])] == "x":
            for _ in range(26): pon(palma(r), r.uniform(.05, .2), abs(r.normal(0, .017)))
    # Murmullo de fondo.
    f = np.fft.rfft(r.standard_normal((2, N))); q = np.fft.rfftfreq(N, 1 / R); mur = np.fft.irfft(f * np.exp(-((np.log2(np.maximum(q, 1)) - np.log2(650)) / 1.2) ** 2), N); mur /= mur.std()
    seco = coro * 1.25 + perc * .8; x = seco * .9 + ronda(seco, eco(N, 1.3, r)) * .38 + mur * .07
    guardar("canto_" + nombre, x, .8)

def clave(nombre):
    s = unicodedata.normalize("NFD", nombre.lower()); return re.sub(r"[^a-z0-9]+", "_", "".join(c for c in s if not unicodedata.combining(c))).strip("_")

def nombre(cual):
    """El nombre del club gritado dos veces y las palmas atrás: un compás de 4 y otro de 4."""
    r = np.random.default_rng(sum(map(ord, cual))); bpm = 118; seg = 60 / bpm; n = int(8 * seg / PASO); N = int(round(n * PASO * R))
    f0, sp, ap, e = decir(cual, 150); nf = sp.shape[1]; largo = int(np.clip(len(f0) * 1.35, .8 * seg / PASO, 1.85 * seg / PASO))
    idx = np.linspace(0, len(f0) - 1, largo); con = f0 > 0; g = np.interp(np.arange(len(f0)), np.nonzero(con)[0], f0[con]); g = 12 * np.log2(g / np.median(g[con]))
    # La altura la marca el acento: sube donde la palabra tiene más fuerza y cae al final.
    fza = liso(e / e.max(), 15); mel = np.interp(idx, np.arange(len(f0)), g * .4 + fza * 4.5) - 3 * np.linspace(0, 1, largo) ** 2
    nota = np.zeros(n); son = np.zeros(n, bool); SP = np.full((n, nf), 1e-12); AP = np.ones((n, nf)); k = 1 / np.median(e[con]) ** 2
    for v in (0, 1):
        a = int(v * 2 * seg / PASO); nota[a:a + largo] = mel; SP[a:a + largo] = np.maximum(toma(sp, idx) * k, 1e-12); AP[a:a + largo] = toma(ap, idx); son[a:a + largo] = con[np.round(idx).astype(int)]
    x = np.zeros((2, N))
    for i in range(18): x += cantante(nota, son, SP, AP, 178, r, i % 5 == 4, True)
    x /= x.std() * 1.0
    for t in (0, 2): y = bombo(r) * 3.2; a = int(t * seg * R); x[:, a:a + len(y)] += y
    for t in (4, 5, 6, 6.5, 7):
        a = int(t * seg * R); y = bombo(r) * 2.4; m = min(len(y), N - a); x[:, a:a + m] += y[:m]
        for _ in range(22): p = palma(r); d = a + int(abs(r.normal(0, .015)) * R); m = min(len(p), N - d); x[:, d:d + m] += p[:m] * r.uniform(.15, .5) * r.uniform(.5, 1, (2, 1))
    x = x * .8 + ronda(x, eco(N, 1.3, r)) * .5
    os.makedirs(os.path.join(D, "nombres"), exist_ok=True); guardar("nombres/" + clave(cual), x, .8, -1, True)

def suelto(cual):
    """Gritos sin compás: el gol, el uh y el aplauso."""
    r = np.random.default_rng(len(cual) * 31); dur = dict(gol=5.2, uh=2.0, bronca=2.2, aplauso=3.4)[cual]; n = int(dur * R / C); N = n * C; x = np.zeros((2, N))
    t = np.arange(n) * C / R
    if cual == "aplauso":
        for _ in range(900):
            k = int(r.beta(1.4, 2.6) * (N - 4000)); p = palma(r); x[:, k:k + len(p)] += p * r.uniform(.1, .5) * r.uniform(.5, 1, (2, 1))
        cant, voc, pit = 10, "e", 190
    else: cant, voc, pit = dict(gol=(64, "o", 285), uh=(44, "u", 245), bronca=(40, "e", 170))[cual]
    for i in range(cant):
        ini = abs(r.normal(0, dict(gol=.16, uh=.09, bronca=.25, aplauso=.6)[cual])); l = dict(gol=r.uniform(1.6, 4.0), uh=r.uniform(.6, 1.1), bronca=r.uniform(.6, 1.4), aplauso=r.uniform(.5, 1.2))[cual]
        u = t - ini; env = np.clip(u / .07, 0, 1) * np.clip((l - u) / (l * .45), 0, 1); F = np.tile(np.array(VOCAL[voc], float), (n, 1)); F[:, 3] = env
        if cual == "gol":
            F[(u > 0) & (u < .05)] = NASAL["g"]; F[u > l * .93, :3] = NASAL["l"][:3]
            st = 3 * np.clip(u / .35, 0, 1) - 2.2 * np.clip((u - l * .6) / (l * .4), 0, 1)
        elif cual == "uh": st = 2.5 * np.clip(u / .15, 0, 1) - 6 * np.clip(u / l, 0, 1) ** 1.3
        else: st = -2 * np.clip(u / l, 0, 1)
        v = voz(st + r.normal(0, 2.4), F, np.zeros((n, 2)), pit, r, i % 5 == 4, True); x += v
    f = np.fft.rfft(r.standard_normal((2, N))); q = np.fft.rfftfreq(N, 1 / R); mur = np.fft.irfft(f * np.exp(-((np.log2(np.maximum(q, 1)) - np.log2(1100)) / 1.1) ** 2), N); T = np.arange(N) / R
    x = x / x.std() + mur / mur.std() * (.5 if cual != "gol" else .75) * np.clip(T / .12, 0, 1) * np.clip((dur - T) / (dur * .8), 0, 1)
    imp = eco(N, min(1.5, dur * .7), r); y = np.fft.irfft(np.fft.rfft(x, 2 * N) * np.fft.rfft(imp, 2 * N), 2 * N)[:, :N]
    guardar(cual, (x * .55 + y * .8) * np.clip((dur - T) / .35, 0, 1), .9)

def ambiente(_=0):
    r = np.random.default_rng(3); N = R * 12; q = np.fft.rfftfreq(N, 1 / R)
    x = np.fft.irfft(np.fft.rfft(r.standard_normal((2, N))) * np.exp(-((np.log2(np.maximum(q, 1)) - np.log2(520)) / 1.15) ** 2), N); x /= x.std()
    # Voces sueltas que se pierden en el fondo.
    n = N // C
    for i in range(34):
        F = np.zeros((n, 4)); F[:, :3] = VOCAL["a"][:3]; k = r.integers(0, n); 
        for s in range(r.integers(2, 6)): a = (k + s * 34 + np.arange(24)) % n; F[a] = VOCAL["aeiou"[r.integers(0, 5)]]
        x += voz(np.full(n, r.uniform(-3, 8)), F, np.zeros((n, 2)), 150, r, i % 4 == 3, True) * .22
    guardar("ambiente", ronda(x, eco(N, 1.4, r, 1800)) + x * .3, .5, 3)

if __name__ == "__main__":
    tareas = [(canto, k) for k in CANTOS] + [(suelto, k) for k in ("gol", "uh", "bronca", "aplauso")] + [(ambiente, 0)]
    if sys.argv[1:] == ["nombres"]:
        tareas = [(nombre, x) for x in open(os.path.join(D, "nombres.txt")).read().split("\n") if x]
    elif len(sys.argv) > 1: tareas = [t for t in tareas if t[1] in sys.argv[1:]]
    with ProcessPoolExecutor(4) as ex:
        for f in [ex.submit(a, b) for a, b in tareas]: f.result()
