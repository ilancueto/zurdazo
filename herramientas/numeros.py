#!/usr/bin/env python3
"""Los números de las camisetas, en una tira de diez dígitos (tipografía Anton, licencia OFL)."""
import os
from PIL import Image, ImageDraw, ImageFont
aqui = os.path.dirname(os.path.abspath(__file__))
W, A = 96, 144
tira = Image.new("L", (W * 10, A), 0)
f = ImageFont.truetype(os.path.join(aqui, "../arte/Anton-Regular.ttf"), 128)
d = ImageDraw.Draw(tira)
for i in range(10):
    x0, y0, x1, y1 = d.textbbox((0, 0), str(i), font=f)
    d.text((i * W + (W - x1 + x0) / 2 - x0, (A - y1 + y0) / 2 - y0), str(i), 255, font=f)
tira.save(os.path.join(aqui, "../arte/numeros.png"), optimize=True)
