"""Arma la hinchada y los golpes a partir de grabaciones reales, todas CC0 (dominio público) de freesound.org.
Uso: python3 herramientas/hinchada.py carpeta_con_las_grabaciones   (baja las que falten; necesita ffmpeg, numpy y scipy)"""
import os, subprocess, sys, wave
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve, resample
R = 44100
SALE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sonido")
DE = sys.argv[1] if len(sys.argv) > 1 else "grabaciones"
azar = np.random.default_rng(4)
FUENTES = {  # número en freesound: (dirección, autor, qué es)
    612131: ("612/612131_1661766", "felix.blume", "60.000 personas en el Mineirão, Belo Horizonte"),
    829456: ("829/829456_3625328", "itmightgetloud", "29.546 personas en el Millerntor, Hamburgo"),
    500250: ("500/500250_1661766", "felix.blume", "hinchas con bombos en una cancha de Valparaíso"),
    241630: ("241/241630_1661766", "felix.blume", "el grito de gol en el Zócalo, México, Mundial 2014"),
    189821: ("189/189821_623488", "blaukreuz", "un gol en el estadio de Leipzig"),
    494362: ("494/494362_1402315", "Sandermotions", "el ¡uh! en la cancha del Cambuur, Leeuwarden"),
    557189: ("557/557189_1535323", "Julien_Matthey", "abucheo en un partido"),
    455659: ("455/455659_612689", "kyles", "aplausos y silbidos al aire libre"),
    555042: ("555/555042_11910076", "bittermelonheart", "patada a una pelota"),
    261267: ("261/261267_2399519", "musita182", "patada a una pelota"),
    521825: ("521/521825_1171364", "purchasing102", "pelota que pica"),
    515908: ("515/515908_7345129", "padpad", "golpes a una almohada"),
    816989: ("816/816989_17552599", "Luisa_Sanchez", "red de un arco"),
    813410: ("813/813410_17552599", "Luisa_Sanchez", "red de un arco"),
    494928: ("494/494928_10508026", "yummy9987", "dos caños que se golpean"),
    631849: ("631/631849_13817463", "Musik-Fan", "silbato"),
}
guardadas = {}


def toma(cual, a, b, pico=None):
    """Del segundo a al b de una grabación, en estéreo."""
    if cual not in guardadas:
        f = os.path.join(DE, "%d.mp3" % cual)
        if not os.path.exists(f):
            os.makedirs(DE, exist_ok=True)
            subprocess.run(["curl", "-sfL", "--retry", "2", "-o", f, "https://cdn.freesound.org/previews/%s-hq.mp3" % FUENTES[cual][0]], check=True)
        guardadas[cual] = np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-ac", "2", "-ar", str(R), "-f", "f32le", "-"], capture_output=True, check=True).stdout, "<f4").reshape(-1, 2).astype(float)
    return guardadas[cual][int(a * R):int(b * R)].copy()


def filtra(x, tipo, hz, orden=2): return sosfilt(butter(orden, hz, tipo, fs=R, output="sos"), x, axis=0)
def db(x): return 10 ** (x / 20)
def fuerza(x): return np.sqrt((x ** 2).mean())
def a_nivel(x, nivel): return x * db(nivel) / fuerza(x)


def bordes(x, entra, sale):
    n = len(x); k = np.arange(n) / R
    return x * (np.sin(np.clip(k / max(entra, 1e-4), 0, 1) * np.pi / 2) * np.sin(np.clip((n / R - k) / max(sale, 1e-4), 0, 1) * np.pi / 2))[:, None]


def estadio(x, moja, dura=2.2):
    """El eco de un estadio lleno: rebotes sueltos de las tribunas y una cola larga y opaca."""
    k = np.arange(int(dura * R)) / R
    out = []
    for lado in range(2):
        h = filtra(azar.standard_normal(len(k)), "lowpass", 2600, 1) * np.exp(-k * 6.9 / dura) * (k > 0.05)
        h /= np.sqrt((h ** 2).sum())
        for d in (0.061, 0.094, 0.147, 0.21): h[int((d + azar.uniform(0, 0.012)) * R)] += 0.28 * (1 - d * 2)
        out.append(fftconvolve(x[:, lado], h))
    y = np.stack(out, 1)
    return np.pad(x, ((0, len(y) - len(x)), (0, 0))) + y * moja


def pareja(x, cuanto=0.5, ventana=0.8):
    """Acerca lo flojo a lo fuerte, sin aplastar los golpes."""
    n = np.sqrt(np.maximum(1e-9, filtra((x ** 2).mean(1), "lowpass", 1 / ventana, 1)))
    return x * (np.clip(np.median(n) / np.maximum(n, 1e-5), 0.3, 3.5) ** cuanto)[:, None]


def suma(*xs):
    n = max(len(x) + d for d, x in xs); out = np.zeros((n, 2))
    for d, x in xs: out[d:d + len(x)] += x
    return out


def guarda(nombre, x, nivel, q=3, mp3=False, monofonico=False):
    x = a_nivel(x, nivel); x = np.tanh(x * 1.1) / 1.1 if np.abs(x).max() > 0.85 else x
    f = os.path.join(SALE, nombre + (".mp3" if mp3 else ".ogg"))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f64le", "-ar", str(R), "-ac", "2", "-i", "-", "-ar", "32000" if mp3 else "44100", "-ac", "1" if monofonico else "2"]
        + (["-c:a", "libmp3lame", "-b:a", "%dk" % q] if mp3 else ["-c:a", "libvorbis", "-q:a", str(q)]) + [f], input=x.astype("<f8").tobytes(), check=True)
    print("%-16s %5.1f s %5d KB" % (nombre, len(x) / R, os.path.getsize(f) // 1024))


MARGEN = 0.3


def en_vuelta(x, cruce=2.5):
    """Lo deja en bucle: el final se funde con el principio y suma un margen que repite el comienzo."""
    n = int(cruce * R); u = np.linspace(0, np.pi / 2, n)[:, None]
    y = x[:-n].copy(); y[:n] = y[:n] * np.sin(u) + x[-n:] * np.cos(u)
    return np.concatenate([y, y[:int(MARGEN * R)]])


# --- Capas largas ---
guarda("mar", en_vuelta(pareja(filtra(toma(612131, 2.0, 29.6), "highpass", 70), 0.6)), -19, 96, True)
guarda("ataque", en_vuelta(pareja(filtra(toma(829456, 26.5, 57.0), "highpass", 90), 0.7, 1.5)), -17, 96, True)
for i, (a, b) in enumerate(((27.5, 60.5), (146.5, 178.5), (108.6, 128.8))):
    x = filtra(filtra(toma(500250, a, b), "highpass", 42), "lowpass", 5200, 1)
    guarda("bombos_%d" % (i + 1), bordes(estadio(pareja(x, 0.35), 0.75), 2.5, 4.0), -16, 80, True, True)

# --- Reacciones ---
rugido = filtra(toma(241630, 0.42, 12.5), "highpass", 90)
leipzig = filtra(toma(189821, 23.15, 32.0), "highpass", 110)
millerntor = filtra(toma(829456, 25.6, 38.0), "highpass", 90)
RETRASO = int(0.16 * R)  # el grito nunca sale junto con la pelota: primero se oye la red
guarda("gol", bordes(estadio(suma((0, a_nivel(rugido, -14)), (int(0.05 * R), a_nivel(leipzig, -19)), (0, a_nivel(millerntor, -19))), 0.4)[:int(11.5 * R)], 0.02, 5.0), -13.5, 3)
guarda("gol_2", np.pad(bordes(estadio(suma((0, a_nivel(leipzig, -14)), (int(0.12 * R), a_nivel(rugido, -17)), (0, a_nivel(millerntor, -17))), 0.5)[:int(11 * R)], 0.02, 5.0), ((RETRASO, 0), (0, 0))), -13.5, 3)
uh = filtra(toma(494362, 2.75, 7.0), "highpass", 110)
grave = filtra(resample(toma(494362, 2.9, 6.8), int(3.9 * R * 1.07)), "highpass", 100)
guarda("uh", bordes(estadio(uh, 0.5)[:int(4.6 * R)], 0.12, 2.0), -14.5, 3)
guarda("uh_2", bordes(estadio(suma((0, grave), (int(0.06 * R), uh * 0.6)), 0.6)[:int(4.8 * R)], 0.12, 2.2), -14.5, 3)
guarda("bronca", bordes(estadio(suma((0, a_nivel(filtra(toma(557189, 1.2, 9.5), "highpass", 120), -14)), (int(0.5 * R), a_nivel(filtra(toma(612131, 31.0, 38.5), "highpass", 120), -20))), 0.5)[:int(8.5 * R)], 0.35, 3.5), -15.5, 3)
aplauso = filtra(toma(455659, 0.2, 6.4), "highpass", 120)
guarda("aplauso", bordes(estadio(suma((0, a_nivel(aplauso, -14)), (0, a_nivel(filtra(toma(829456, 12.0, 18.4), "highpass", 90), -17))), 0.5)[:int(7 * R)], 0.15, 3.0), -15, 3)
guarda("barrio", bordes(aplauso[:int(5.2 * R)], 0.03, 2.4), -15, 3)  # los pocos que miran en el potrero
guarda("recibimiento", bordes(estadio(suma((0, a_nivel(filtra(toma(829456, 39.0, 54.0), "highpass", 90), -14)), (int(1.0 * R), a_nivel(rugido, -20))), 0.4)[:int(14 * R)], 1.2, 6.0), -14, 3)

# --- Golpes: el chasquido real de cada pelota y, abajo, el cuerpo del impacto ---
def seco(x): return x.mean(1)
def desde_golpe(x, antes=0.002):
    i = int(np.argmax(np.abs(x) > np.abs(x).max() * 0.25)); return x[max(0, i - int(antes * R)):]
def cola(x, s, d):
    x = x[:int(s * R)]; k = np.arange(len(x)) / R; return x * np.exp(-k * d) * np.clip((len(x) / R - k) / 0.02, 0, 1)
def pega(*xs):
    out = np.zeros(max(len(x) for x, _ in xs))
    for x, v in xs: out[:len(x)] += x / np.abs(x).max() * v
    return out
def tumba(f, cae, s, d): k = np.arange(int(s * R)) / R; return np.sin(2 * np.pi * (f * k + cae * (1 - np.exp(-k * 40)))) * np.exp(-k * d) * np.clip(k / 0.002, 0, 1)
def mono(x, *f): return filtra(x, *f)
def wav(nombre, x, pico):
    x = x / np.abs(x).max() * pico; x[-200:] *= np.linspace(1, 0, 200)
    with wave.open(os.path.join(SALE, nombre + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
    print("%-16s %5.2f s" % (nombre, len(x) / R))


bota = desde_golpe(seco(toma(555042, 0.06, 0.3))); bota2 = desde_golpe(seco(toma(261267, 0.05, 0.4)))
almohada = desde_golpe(seco(toma(515908, 20.4, 21.4))); suave = desde_golpe(seco(toma(515908, 1.0, 1.9))); firme = desde_golpe(seco(toma(515908, 22.0, 23.0)))
pica = desde_golpe(seco(toma(521825, 7.6, 8.8))); pica2 = desde_golpe(seco(toma(521825, 4.8, 5.8)))
wav("patada", pega((cola(bota, 0.2, 14), 0.8), (cola(almohada, 0.26, 12), 0.9), (cola(bota2, 0.2, 12), 0.5), (tumba(72, 1.6, 0.26, 17), 0.75)), 0.9)
wav("pase", pega((cola(bota2, 0.18, 18), 0.9), (cola(suave, 0.18, 18), 0.7), (tumba(95, 1.0, 0.16, 26), 0.45)), 0.62)
wav("control", pega((cola(mono(suave, "lowpass", 2600), 0.14, 26), 1.0), (cola(mono(pica2, "lowpass", 1800), 0.12, 34), 0.5)), 0.45)
wav("pique", pega((cola(mono(pica, "lowpass", 2400), 0.2, 18), 1.0), (tumba(110, 0.8, 0.14, 30), 0.4)), 0.55)
wav("guantes", pega((cola(firme, 0.2, 18), 1.0), (cola(mono(bota, "highpass", 700), 0.08, 40), 0.35), (tumba(120, 0.6, 0.12, 34), 0.3)), 0.8)
cano = desde_golpe(seco(toma(494928, 0.715, 1.4))); cano = resample(cano, int(len(cano) * 1.55))  # más grave: un palo es más grueso que un caño
wav("palo", pega((cola(cano, 0.85, 4), 1.0), (cola(bota, 0.1, 30), 0.4), (tumba(160, 0.4, 0.2, 22), 0.4)), 0.85)
red1 = seco(toma(816989, 0.13, 0.62)); red2 = seco(toma(813410, 1.36, 1.94))
wav("red", np.tanh(3.5 * pega((mono(red1, "highpass", 130) * np.exp(-np.arange(len(red1)) / R * 3), 1.0), (mono(red2, "highpass", 200), 0.7))), 0.8)
pito = seco(toma(631849, 0.44, 1.1)); k = np.arange(len(pito)) / R
wav("silbato", pito, 0.42)
cuerpo = seco(toma(631849, 0.50, 0.70)); n = int(0.05 * R); u = np.linspace(0, 1, n); largo = cuerpo * np.clip(np.arange(len(cuerpo)) / R / 0.012, 0, 1)
for _ in range(4): largo = np.concatenate([largo[:-n], largo[-n:] * (1 - u) ** 0.5 + cuerpo[:n] * u ** 0.5, cuerpo[n:]])
fin = np.concatenate([largo, seco(toma(631849, 0.70, 1.1))])
corto = pito[:int(0.42 * R)] * np.clip((0.42 - k[:int(0.42 * R)]) / 0.1, 0, 1)
wav("final", np.concatenate([corto, corto, fin]), 0.42)
