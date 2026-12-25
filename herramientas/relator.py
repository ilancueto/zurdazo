#!/usr/bin/env python3
"""Corta y empareja las grabaciones del relator.
python3 herramientas/relator.py audio.m4a gol gol palo …   un momento por frase, en el orden en que se dicen ("-" descarta una)
python3 herramientas/relator.py audio.m4a                  sólo muestra qué frases encuentra
Entre frase y frase tiene que haber medio segundo de silencio. Los momentos están en sonido/relator.gd. Necesita: numpy y ffmpeg."""
import glob, os, re, subprocess, sys
import numpy as np
SR = 44100; SALE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sonido", "relator")
def pasa(entra, filtro, sale, **k): return subprocess.run(["ffmpeg", "-v", "error", "-y", *entra, "-af", filtro, "-ac", "1", "-ar", str(SR), *sale], capture_output=True, check=True, **k).stdout
CRUDO = ["-f", "f32le", "-"]
def frases(x, hueco=.5, minimo=.25):
    """Tramos con voz: por encima del ruido de fondo y separados por `hueco` segundos."""
    n = SR // 50; e = np.sqrt((x[:len(x) // n * n].reshape(-1, n) ** 2).mean(1)); db = 20 * np.log10(e + 1e-9)
    suena = np.where(db > max(np.percentile(db, 5) + 12, db.max() - 32))[0]; out = []
    for i in suena:
        if out and i - out[-1][1] < hueco * 50: out[-1][1] = i
        else: out.append([i, i])
    return [(max(0, a * n - SR // 25), min(len(x), b * n + SR // 8)) for a, b in out if (b - a) / 50 >= minimo]
def empareja(x):
    # Lo justo: saca graves y soplidos, un poco de presencia, y todas al mismo volumen. La voz queda como es.
    alto = lambda y: np.sqrt((y[np.abs(y) > .02] ** 2).mean())
    x = np.frombuffer(pasa(["-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-"], "highpass=f=95,equalizer=f=280:t=q:w=1:g=-2,equalizer=f=3200:t=q:w=1:g=3", CRUDO, input=(x * .2 / alto(x)).astype("f4").tobytes()), "f4")
    x = np.frombuffer(pasa(["-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-"], "acompressor=threshold=0.14:ratio=2.8:attack=8:release=140,aecho=1:1:43|71:0.09|0.06", CRUDO, input=x.tobytes()), "f4").copy()
    x *= .27 / alto(x); x = np.where(np.abs(x) > .7, np.sign(x) * (.7 + .25 * np.tanh((np.abs(x) - .7) / .25)), x)
    x[:200] *= np.linspace(0, 1, 200); x[-2000:] *= np.linspace(1, 0, 2000); return x
if __name__ == "__main__":
    x = np.frombuffer(pasa(["-i", sys.argv[1]], "anull", CRUDO), "f4"); T = frases(x); para = sys.argv[2:]
    for i, (a, b) in enumerate(T): print("%d: %.2f a %.2f s  %s" % (i + 1, a / SR, b / SR, para[i] if i < len(para) else ""))
    if para and len(para) != len(T): sys.exit("hay %d frases y %d momentos" % (len(T), len(para)))
    os.makedirs(SALE, exist_ok=True)
    for (a, b), m in zip(T, para):
        if m == "-": continue
        k = 1 + max([int(re.search(r"_(\d+)\.ogg$", f)[1]) for f in glob.glob(f"{SALE}/{m}_[0-9]*.ogg")] or [0])
        pasa(["-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-"], "anull", ["-c:a", "libvorbis", "-q:a", "6", f"{SALE}/{m}_{k}.ogg"], input=empareja(x[a:b]).astype("f4").tobytes()); print("  ->", f"{m}_{k}.ogg")
