#!/usr/bin/env python3
"""Texturas propias: pasto, nubes y la plancha de la hinchada (a partir de dos fotos de galeria.tscn)."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../arte")
r = np.random.default_rng(7)

def nube(n, octavas, base=4, caida=.5):
    """Ruido que se repite sin costura."""
    t = np.zeros((n, n)); amp = 1; tot = 0
    x = np.arange(n) / n
    for o in range(octavas):
        k = base * 2 ** o; g = r.random((k, k))
        u = x * k; i = u.astype(int); f = u - i; f = f * f * (3 - 2 * f); j = (i + 1) % k
        fx, fy = f[None, :], f[:, None]
        t += amp * ((g[np.ix_(i, i)] * (1 - fx) + g[np.ix_(i, j)] * fx) * (1 - fy) + (g[np.ix_(j, i)] * (1 - fx) + g[np.ix_(j, j)] * fx) * fy)
        tot += amp; amp *= caida
    return t / tot

def pasto(n=512):
    im = Image.new("L", (n * 2, n * 2), 70); d = ImageDraw.Draw(im)
    for i in range(15000):
        x, y = r.random(2) * n * 2; a = r.normal(-np.pi / 2, .55); l = r.uniform(16, 40)
        t = int(np.clip(60 + 165 * i / 15000 + r.normal(0, 26), 30, 255))
        for ox in (-2 * n, 0, 2 * n):
            for oy in (-2 * n, 0, 2 * n):
                p = (x + ox, y + oy); q = (p[0] + np.cos(a) * l, p[1] + np.sin(a) * l)
                if -50 < p[0] < 2 * n + 50 and -50 < p[1] < 2 * n + 50: d.line([p, q], fill=t, width=3)
    h = np.asarray(im.resize((n, n), Image.LANCZOS), float) / 255
    h = np.clip((h - h.mean()) * 1.0 + .5, 0, 1)
    m = nube(n, 5, 4); m = (m - m.min()) / (m.max() - m.min())
    f = nube(n, 4, 16, .6); f = (f - f.min()) / (f.max() - f.min())
    Image.fromarray((np.stack([h, m, f], -1) * 255).astype(np.uint8)).save(A + "/pasto.png", optimize=True)

def nubes(n=512):
    t = nube(n, 7, 3, .55); t = (t - t.min()) / (t.max() - t.min())
    Image.fromarray((t * 255).astype(np.uint8)).save(A + "/nubes.png", optimize=True)

def publico(claro, oscuro):
    a, b = (np.asarray(Image.open(x).convert("RGBA"), float) / 255 for x in (claro, oscuro))
    m = np.clip((a[..., :3] - b[..., :3]).mean(-1) * 1.5, 0, 1)
    alfa = a[..., 3]
    m = np.where(alfa > .1, m, 0)
    im = np.concatenate([np.concatenate([a[..., :3], alfa[..., None]], -1), np.stack([m, m, m, np.ones_like(m)], -1)], 0)
    Image.fromarray((im * 255).astype(np.uint8)).save(A + "/publico.png", optimize=True)

if len(sys.argv) > 2: publico(sys.argv[1], sys.argv[2])
else: pasto(); nubes()
