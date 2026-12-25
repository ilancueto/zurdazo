"""Genera todos los sonidos desde cero. Uso: python3 herramientas/sonidos.py"""
import wave, os
import numpy as np
R = 22050
rng = np.random.default_rng(7)
D = os.path.join(os.path.dirname(__file__), "..", "sonido")

def t(s): return np.arange(int(R * s)) / R
def banda(n, a, b):
    f = np.fft.rfft(rng.standard_normal(n)); h = np.fft.rfftfreq(n, 1 / R)
    f *= np.exp(-((np.log2(np.maximum(h, 1)) - np.log2((a * b) ** .5)) / (np.log2(b / a) / 1.6)) ** 2)
    x = np.fft.irfft(f, n); return x / np.abs(x).max()
def guardar(nombre, x, pico=.85):
    x = x / np.abs(x).max() * pico
    with wave.open(os.path.join(D, nombre + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
def voces(s, base, sube, n=26):
    x = np.zeros(int(R * s)); k = t(s)
    for _ in range(n):
        f = base * rng.uniform(.75, 1.5) * (1 + sube * np.minimum(1, k / .35)) * (1 + .012 * np.sin(k * rng.uniform(20, 34) + rng.uniform(0, 6)))
        ph = np.cumsum(f) / R * 2 * np.pi + rng.uniform(0, 6)
        d = int(rng.uniform(0, .12) * R)
        v = sum(np.sin(ph * h) * a for h, a in [(1, .5), (2, .8), (3, .75), (4, .35), (5, .18)])
        x[d:] += v[:len(x) - d]
    return x / np.abs(x).max()

k = t(.22); guardar("patada", np.sin(2*np.pi*(95*k + 9*(1-np.exp(-k*38)))) * np.exp(-k*24) + banda(len(k), 900, 5000)*np.exp(-k*75)*.55)
k = t(.16); guardar("pase", np.sin(2*np.pi*(130*k + 5*(1-np.exp(-k*45)))) * np.exp(-k*34) + banda(len(k), 900, 4000)*np.exp(-k*95)*.4, .6)
k = t(.9); guardar("palo", sum(np.sin(2*np.pi*f*k)*np.exp(-k*d)*a for f, d, a in [(412, 6, 1), (1130, 9, .6), (2215, 13, .4), (3610, 20, .25)]) + banda(len(k), 500, 5000)*np.exp(-k*90)*.6)
k = t(.6); guardar("red", banda(len(k), 1400, 7000) * np.minimum(1, k/.02) * np.exp(-k*8), .55)
k = t(.18); guardar("guantes", banda(len(k), 250, 2200)*np.exp(-k*32), .8)
k = t(.6); guardar("silbato", (np.sin(2*np.pi*2850*k + 7*np.sin(2*np.pi*38*k)) + .25*banda(len(k), 2000, 5000)) * np.minimum(1, k/.015) * np.minimum(1, (0.6-k)/.05), .45)
k = t(1.6); s = np.sin(2*np.pi*2850*k + 7*np.sin(2*np.pi*38*k)); guardar("final", s * ((k < .3) | ((k > .42) & (k < .72)) | (k > .84)) * np.minimum(1, (1.6-k)/.1), .45)
k = t(3.6); env = np.minimum(1, k/.16) * np.exp(-np.maximum(0, k-1.3)*1.25)
guardar("gol", (voces(3.6, 215, .3, 34)*.6 + banda(len(k), 350, 2600)*.9) * env, .95)
k = t(1.5); guardar("uh", (voces(1.5, 230, -.3)*.75 + banda(len(k), 300, 1500)*.45) * np.minimum(1, k/.1) * np.exp(-np.maximum(0, k-.3)*3.1), .75)
n = int(R * 6); x = banda(n, 220, 1500) * (1 + .22*np.sin(np.arange(n)/n*2*np.pi*3) + .12*np.sin(np.arange(n)/n*2*np.pi*7)); guardar("ambiente", x, .5)
k = t(.07); guardar("toque", np.sin(2*np.pi*620*k)*np.exp(-k*70), .4)
k = t(.5); guardar("logro", sum(np.sin(2*np.pi*f*np.maximum(0, k-d))*np.exp(-np.maximum(0, k-d)*9)*(k > d) for f, d in [(523, 0), (659, .08), (784, .16), (1047, .24)]), .5)
