"""Genera los efectos desde cero (la hinchada sale de canticos.py). Uso: python3 herramientas/sonidos.py"""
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

k = t(.22); guardar("patada", np.sin(2*np.pi*(95*k + 9*(1-np.exp(-k*38)))) * np.exp(-k*24) + banda(len(k), 900, 5000)*np.exp(-k*75)*.55)
k = t(.16); guardar("pase", np.sin(2*np.pi*(130*k + 5*(1-np.exp(-k*45)))) * np.exp(-k*34) + banda(len(k), 900, 4000)*np.exp(-k*95)*.4, .6)
k = t(.9); guardar("palo", sum(np.sin(2*np.pi*f*k)*np.exp(-k*d)*a for f, d, a in [(412, 6, 1), (1130, 9, .6), (2215, 13, .4), (3610, 20, .25)]) + banda(len(k), 500, 5000)*np.exp(-k*90)*.6)
k = t(.6); guardar("red", banda(len(k), 1400, 7000) * np.minimum(1, k/.02) * np.exp(-k*8), .55)
k = t(.18); guardar("guantes", banda(len(k), 250, 2200)*np.exp(-k*32), .8)
k = t(.6); guardar("silbato", (np.sin(2*np.pi*2850*k + 7*np.sin(2*np.pi*38*k)) + .25*banda(len(k), 2000, 5000)) * np.minimum(1, k/.015) * np.minimum(1, (0.6-k)/.05), .45)
k = t(1.6); s = np.sin(2*np.pi*2850*k + 7*np.sin(2*np.pi*38*k)); guardar("final", s * ((k < .3) | ((k > .42) & (k < .72)) | (k > .84)) * np.minimum(1, (1.6-k)/.1), .45)
k = t(.07); guardar("toque", np.sin(2*np.pi*620*k)*np.exp(-k*70), .4)
k = t(.5); guardar("logro", sum(np.sin(2*np.pi*f*np.maximum(0, k-d))*np.exp(-np.maximum(0, k-d)*9)*(k > d) for f, d in [(523, 0), (659, .08), (784, .16), (1047, .24)]), .5)
k = t(.13); guardar("pique", np.sin(2*np.pi*(150*k + 4*(1-np.exp(-k*60)))) * np.exp(-k*42) + banda(len(k), 700, 3200)*np.exp(-k*110)*.5, .55)
k = t(.1); guardar("control", np.sin(2*np.pi*(170*k + 3*(1-np.exp(-k*70)))) * np.exp(-k*55) + banda(len(k), 1200, 4200)*np.exp(-k*130)*.35, .5)
# Cinta que vuelve: siseo que se acelera y frena, con el lloro de los cabezales.
k = t(1.1); u = k / 1.1; f = 380 + 900*np.sin(np.pi*u)**1.5; ph = 2*np.pi*np.cumsum(f)/R; guardar("rebobina", (.35*np.sin(ph + 2.2*np.sin(2*np.pi*23*k)) + .22*np.sin(2.01*ph) + .5*banda(len(k), 1500, 6500)*(.6 + .4*np.sin(2*np.pi*31*k))) * np.minimum(1, k/.05) * np.minimum(1, (1.1-k)/.18), .4)
