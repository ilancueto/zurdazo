"""La canción del menú: instrumental, con la partitura propia que está acá abajo.
Los instrumentos son las muestras de FluidR3 GM (licencia MIT; en Ubuntu: apt install fluidsynth fluid-soundfont-gm).
Uso: python3 herramientas/cancion.py   (necesita fluidsynth, ffmpeg, numpy y scipy)"""
import os, struct, subprocess, tempfile, wave
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
SF = "/usr/share/sounds/sf2/FluidR3_GM.sf2"
R, BPM = 44100, 126
AQUI = os.path.dirname(os.path.abspath(__file__))
azar = np.random.default_rng(9)
CORCHEA = 60 / BPM / 2
NOTAS = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)


def n(x):
    return NOTAS[x[0]] + (x[1:-1] == "#") - (x[1:-1] == "b") + 12 * (int(x[-1]) + 1)


# Melodías: nota y duración en corcheas; "-" es silencio. Ocho corcheas por compás.
ESTROFA = "-1 A41 D51 E51 F52 E51 D51  A43 F41 A44  -1 Bb41 D51 G51 F52 E51 D51  E53 C#51 E54  -1 A41 D51 E51 F52 G51 A51  Bb53 A51 F52 D52  E51 F51 E51 C#51 A42 C#52  D54 -4"
ESTRIBILLO = "C52 F52 F51 G51 A52  G53 E51 C54  D52 F52 F51 E51 F52  D56 C52  C52 F52 F51 G51 A52  C63 Bb51 G54  Bb52 A51 G51 G51 F51 E52  F55 -3"
# Debajo de la melodía, una tercera o una sexta que cae siempre en el acorde.
ESTROFA_2 = "-1 F41 A41 C51 D52 C51 A41  F43 D41 F44  -1 G41 Bb41 D51 D52 C51 Bb41  C#53 A41 C#54  -1 F41 A41 C51 D52 E51 F51  F53 F51 D52 Bb42  C#51 D51 C#51 A41 E42 A42  F44 -4"
ESTRIBILLO_2 = "A42 C52 C51 E51 F52  E53 C51 G44  A42 D52 D51 C51 D52  Bb46 A42  A42 C52 C51 E51 F52  G53 G51 E54  D52 F51 D51 E51 D51 C52  A45 -3"
AC = dict(Dm="D F A", Gm="G Bb D", A7="A C# G", Bb="Bb D F", F="F A C", C="C E G")
ARMONIA = dict(estrofa=["Dm", "Dm", "Gm", "A7", "Dm", "Bb", "A7", "Dm"], estribillo=["F", "C", "Dm", "Bb", "F", "C", "Bb C", "F"], corte=["Dm", "Dm", "Bb", "A7"])
FORMA = ["entrada", "estrofa", "estribillo", "corte", "estrofa", "estribillo", "estribillo", "salida"]
LARGO = dict(entrada=4, estrofa=8, estribillo=8, corte=4, salida=2)

pistas = {}


def pon(pista, corchea, nota, dura, fuerza):
    """Una nota, con la falta de exactitud de una persona tocando."""
    pistas.setdefault(pista, []).append((max(0.0, corchea * CORCHEA + azar.normal(0, 0.006)), nota, max(0.04, dura * CORCHEA), int(np.clip(fuerza + azar.normal(0, 5), 1, 127))))


def melodia(pista, desde, texto, fuerza, octava=0, corto=0.88):
    c = desde
    for x in texto.split():
        k = int(x[-1]); nota = x[:-1]
        if nota != "-":
            pon(pista, c, n(nota) + 12 * octava, k * corto, fuerza + (7 if (c - desde) % 4 == 0 else 0))
        c += k


def acorde(nombre, piso):
    """Las notas del acorde acomodadas de `piso` para arriba."""
    return sorted(piso + (n(x + "0") - piso) % 12 for x in AC[nombre].split())


def base(que, desde, vuelta):
    for i, nombre in enumerate(ARMONIA[que]):
        for m, ac in enumerate((nombre.split() * 2)[:2]):
            c = desde + i * 8 + m * 4
            raiz = 28 + (n(AC[ac].split()[0] + "0") - 28) % 12
            otra = raiz + (7 if ac != "A7" else 7)
            if que == "estribillo":
                for k in range(4): pon("bajo", c + k, raiz if k != 3 else otra, 0.85, 104 if k == 0 else 90)
                for x in (raiz + 12, raiz + 19, raiz + 24): pon("guitarra", c, x, 3.7, 88)
            else:
                pon("bajo", c, raiz, 1.4, 102); pon("bajo", c + 2, otra, 0.8, 88); pon("bajo", c + 3, raiz + 12, 0.7, 84)
            # El contratiempo: guitarra y acordeón entre pulso y pulso.
            for k in (1, 3):
                for x in acorde(ac, 57): pon("rasguido", c + k, x, 0.34, 82)
                for x in acorde(ac, 60): pon("acordeon", c + k, x, 0.5, 74)
            if que == "estribillo" and vuelta:
                for x in acorde(ac, 60): pon("organo", c, x, 3.8, 66)


BOMBO, REDO, PLATO, CHAPA, CHARLES, ABIERTO, PALMA, CENCERRO, TOM_A, TOM_B, TOM_C = 36, 38, 49, 57, 42, 46, 39, 56, 48, 45, 41


def percusion(que, desde, compases, vuelta):
    for i in range(compases):
        c = desde + i * 8
        if que in ("entrada", "salida", "corte"):
            # Bombo con platillo, como viene la murga por la calle.
            for k, f in ((0, 122), (3, 98), (4, 114), (6, 100)): pon("murga", c + k, 36, 1, f)
            for k in (0, 2, 3, 4, 6, 7): pon("bateria", c + k, ABIERTO, 0.5, 70 if k % 4 else 92)
            if que != "entrada" or i >= 1:
                for k in (2, 6): pon("palmas", c + k, PALMA, 0.5, 108)
            if que != "entrada" or i >= 2:
                for k in np.arange(0, 8, 0.5): pon("redoblante", c + k, REDO, 0.4, 92 if k in (2, 3, 6) else 46)
        elif que == "estrofa":
            for k, f in ((0, 116), (3, 92), (4, 110)): pon("bateria", c + k, BOMBO, 0.6, f)
            for k in (2, 6): pon("bateria", c + k, REDO, 0.6, 104)
            for k in range(8): pon("bateria", c + k, CHARLES, 0.3, 84 if k % 2 else 62)
            for k in (0, 2, 3, 5, 6) if vuelta else (0, 4): pon("bateria", c + k, CENCERRO, 0.3, 66)
            pon("murga", c, 36, 1, 96)
        else:
            for k, f in ((0, 122), (1, 80), (4, 118), (5, 96)): pon("bateria", c + k, BOMBO, 0.6, f)
            for k in (2, 6): pon("bateria", c + k, REDO, 0.6, 118); pon("palmas", c + k, PALMA, 0.5, 100)
            for k in range(0, 8): pon("bateria", c + k, ABIERTO, 0.8, 80 if k % 2 == 0 else 58)
            for k in (0, 3, 4, 6): pon("murga", c + k, 36, 1, 104)
        if i == 0: pon("bateria", c, PLATO, 6, 116)
        if i == 4 and que == "estribillo": pon("bateria", c, CHAPA, 6, 106)
        if i == compases - 1:
            for j, x in enumerate((REDO, REDO, TOM_A, TOM_A, TOM_B, TOM_B, TOM_C, TOM_C)): pon("bateria", c + 4 + j / 2, x, 0.5, 88 + j * 5)


c, visto = 0, {}
for que in FORMA:
    v = visto.get(que, 0); visto[que] = v + 1
    percusion(que, c, LARGO[que], v)
    if que in ARMONIA: base(que, c, v)
    if que == "estrofa":
        melodia("trompeta", c, ESTROFA, 98)
        melodia("saxo", c, ESTROFA_2, 84, 0) if v else None
        for i in (1, 3, 7):  # contestan los trombones
            ac = ARMONIA[que][i].split()[0]
            for k, d in ((5, 0.5), (6, 0.5), (7, 0.9)):
                for x in acorde(ac, 46): pon("trombon", c + i * 8 + k, x, d, 92)
    if que == "estribillo":
        melodia("trompeta", c, ESTRIBILLO, 112, 0, 0.92)
        melodia("trompeta2", c, ESTRIBILLO_2, 98, 0, 0.92)
        melodia("trombon", c, ESTRIBILLO, 98, -1, 0.92)
        melodia("saxo", c, ESTRIBILLO_2, 88, -1, 0.92) if v else None
    if que == "corte":
        for i, ac in enumerate(ARMONIA[que]):
            for k, d in ((0, 0.6), (3, 0.6), (6, 1.4)):
                for x in acorde(ac, 58): pon("trompeta", c + i * 8 + k, x, d, 102)
                for x in acorde(ac, 46): pon("trombon", c + i * 8 + k, x, d, 98)
    if que == "salida":
        for x in acorde("Dm", 58): pon("trompeta", c, x, 1.0, 110)
        for x in acorde("Dm", 46): pon("trombon", c, x, 1.0, 104)
    c += LARGO[que] * 8
TOTAL = c * CORCHEA

# pista: programa GM (o "kit"), volumen, lugar (-1 izquierda … 1 derecha), eco, corte de graves en Hz
MESA = dict(bateria=("kit", 0, .85, 0, .10, 35), murga=("kit", 48, 1.0, -.1, .22, 30), redoblante=("kit", 0, .55, .25, .18, 150), palmas=("kit", 0, .5, -.3, .35, 300),
    bajo=(33, 0, .82, 0, .02, 35), rasguido=(27, 0, .42, .5, .12, 220), guitarra=(29, 0, .34, -.5, .12, 130), acordeon=(21, 0, .42, -.45, .15, 220), organo=(16, 0, .25, .3, .2, 220),
    trompeta=(56, 0, .86, .12, .24, 200), trompeta2=(56, 0, .62, -.25, .24, 200), trombon=(57, 0, .62, -.3, .24, 110), saxo=(66, 0, .55, .35, .22, 150))


def numero(x):
    b = [x & 127]
    while x > 127: x >>= 7; b.insert(0, (x & 127) | 128)
    return bytes(b)


def grabar(pista):
    prog, kit, vol, lado, eco, graves = MESA[pista]
    canal = 9 if prog == "kit" else 0
    ev = [(0, 0, bytes([0xC0 | canal, kit if canal == 9 else prog]))]
    for t0, nota, d, f in pistas[pista]:
        ev += [(round(t0 * 960), 2, bytes([0x90 | canal, nota, f])), (round((t0 + d) * 960), 1, bytes([0x80 | canal, nota, 0]))]
    ev.sort(key=lambda e: (e[0], e[1])); cuerpo, antes = b"", 0
    for t0, _, b in ev: cuerpo += numero(t0 - antes) + b; antes = t0
    cuerpo += b"\x00\xff\x2f\x00"
    with tempfile.TemporaryDirectory() as d:  # 480 pulsos por negra a 120: 960 por segundo
        open(d + "/p.mid", "wb").write(b"MThd" + struct.pack(">IHHH", 6, 0, 1, 480) + b"MTrk" + struct.pack(">I", len(cuerpo)) + cuerpo)
        subprocess.run(["fluidsynth", "-ni", "-q", "-g", "0.6", "-R", "0", "-C", "0", "-r", str(R), "-F", d + "/p.wav", SF, d + "/p.mid"], check=True, capture_output=True)
        with wave.open(d + "/p.wav") as w: x = np.frombuffer(w.readframes(w.getnframes()), "<i2").reshape(-1, 2).astype(float) / 32768
    x = sosfilt(butter(2, graves, "high", fs=R, output="sos"), x, axis=0)
    x = np.pad(x, ((0, max(0, int((TOTAL + 4) * R) - len(x))), (0, 0)))[:int((TOTAL + 4) * R)]
    fuerte = np.sqrt((x ** 2).mean(1)); fuerte = np.sqrt((fuerte[fuerte > 0.003] ** 2).mean())
    x = x / fuerte * 0.1 * vol * np.array([np.cos((lado + 1) * np.pi / 4), np.sin((lado + 1) * np.pi / 4)]) * 1.41
    return x, x.mean(1) * eco


if __name__ == "__main__":
    with ThreadPoolExecutor(4) as e: partes = list(e.map(grabar, pistas))
    seco = sum(p[0] for p in partes); manda = sum(p[1] for p in partes)
    k = np.arange(int(1.5 * R)) / R
    sala = np.stack([sosfilt(butter(1, [250, 5200], "band", fs=R, output="sos"), azar.standard_normal(len(k))) * np.exp(-k * 4.2) * (k > 0.018) for _ in range(2)], 1)
    sala /= np.sqrt((sala ** 2).sum(0))
    x = seco + np.stack([fftconvolve(manda, sala[:, i])[:len(manda)] for i in range(2)], 1) * 2.2
    # Lo que queda sonando después del final se suma al principio: la vuelta no se nota.
    largo = int(TOTAL * R); cola = x[largo:]; x = x[:largo].copy(); x[:len(cola)] += cola
    # Compresor suave y tope blando, para que en el parlante del teléfono no se pierda nada.
    nivel = np.sqrt(np.maximum(1e-9, sosfilt(butter(1, 6, fs=R, output="sos"), (x ** 2).mean(1))))
    x *= np.minimum(1, (0.16 / np.maximum(nivel, 1e-4)) ** 0.45)[:, None]
    x = np.tanh(x / np.percentile(np.abs(x), 99.7) * 1.05) * 0.8
    x = np.concatenate([x, x[:int(0.3 * R)]])  # el margen para dar la vuelta (ver hinchada.py)
    salida = os.path.join(AQUI, "..", "sonido", "cancion.mp3")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f64le", "-ar", str(R), "-ac", "2", "-i", "-", "-c:a", "libmp3lame", "-b:a", "128k", salida], input=x.astype("<f8").tobytes(), check=True)
    print("%.1f s, %d KB" % (TOTAL, os.path.getsize(salida) // 1024), {p: len(v) for p, v in pistas.items()})
