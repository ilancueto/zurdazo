"""Dibuja el ícono: una pelota con efecto entrando al ángulo. Uso: python3 herramientas/icono.py"""
import os, zlib, struct
import numpy as np
N, S = 512, 2
g = np.mgrid[0:N*S, 0:N*S].astype(float) / (N*S); y, x = g
im = np.zeros((N*S, N*S, 3)) + np.array([0x14, 0x37, 0xc9])
def pinta(m, c): im[m] = np.array([int(c[i:i+2], 16) for i in (0, 2, 4)])
pinta((x > .16) & (x < .215) & (y > .16) | (y > .16) & (y < .215) & (x > .16), "f4f1ea")
red = ((np.mod(x - y, .09) < .012) | (np.mod(x + y, .09) < .012)) & (x > .215) & (y > .215) & (x + y < .95)
pinta(red, "4d68dd")
for i in np.linspace(0, 1, 300):
    px, py = (1-i)**2*.98 + 2*i*(1-i)*1.02 + i*i*.47, (1-i)**2*1.02 + 2*i*(1-i)*.42 + i*i*.47
    pinta(np.hypot(x-px, y-py) < .018 + .075*i, "ff4b3e")
d = np.hypot(x-.47, y-.47); pinta(d < .2, "101a3c"); pinta(d < .178, "f4f1ea")
a = np.arctan2(y-.47, x-.47) + np.pi/2
def penta(cx, cy, r, giro):
    dx, dy = x-cx, y-cy; t = np.arctan2(dy, dx) - giro
    return np.hypot(dx, dy) * np.cos(np.mod(t + np.pi/5, 2*np.pi/5) - np.pi/5) < r
pinta(penta(.47, .47, .052, np.pi/2 + np.pi/5 - np.pi/2 + np.pi/2), "101a3c")
for k in range(5):
    t = -np.pi/2 + k*2*np.pi/5
    pinta((np.hypot(x-.47-np.cos(t)*.17, y-.47-np.sin(t)*.17) < .05) & (d < .178), "101a3c")
    s = (x-.47)*np.cos(t) + (y-.47)*np.sin(t); w = np.abs(-(x-.47)*np.sin(t) + (y-.47)*np.cos(t))
    pinta((s > .04) & (s < .15) & (w < .008), "101a3c")
im = im.reshape(N, S, N, S, 3).mean((1, 3)).astype(np.uint8)
def ch(t, b): return struct.pack(">I", len(b)) + t + b + struct.pack(">I", zlib.crc32(t + b))
raw = b"".join(b"\0" + im[i].tobytes() for i in range(N))
open(os.path.join(os.path.dirname(__file__), "..", "arte", "icono.png"), "wb").write(b"\x89PNG\r\n\x1a\n" + ch(b"IHDR", struct.pack(">IIBBBBB", N, N, 8, 2, 0, 0, 0)) + ch(b"IDAT", zlib.compress(raw, 9)) + ch(b"IEND", b""))
