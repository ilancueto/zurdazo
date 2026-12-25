"""Genera los sonidos de los botones desde cero (la hinchada y los golpes salen de hinchada.py). Uso: python3 herramientas/sonidos.py"""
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

k = t(.07); guardar("toque", np.sin(2*np.pi*620*k)*np.exp(-k*70), .4)
k = t(.5); guardar("logro", sum(np.sin(2*np.pi*f*np.maximum(0, k-d))*np.exp(-np.maximum(0, k-d)*9)*(k > d) for f, d in [(523, 0), (659, .08), (784, .16), (1047, .24)]), .5)
# Cinta que vuelve: siseo que se acelera y frena, con el lloro de los cabezales.
k = t(1.1); u = k / 1.1; f = 380 + 900*np.sin(np.pi*u)**1.5; ph = 2*np.pi*np.cumsum(f)/R; guardar("rebobina", (.35*np.sin(ph + 2.2*np.sin(2*np.pi*23*k)) + .22*np.sin(2.01*ph) + .5*banda(len(k), 1500, 6500)*(.6 + .4*np.sin(2*np.pi*31*k))) * np.minimum(1, k/.05) * np.minimum(1, (1.1-k)/.18), .4)
