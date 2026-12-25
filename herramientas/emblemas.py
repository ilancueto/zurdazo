"""Arma arte/emblemas.png, los símbolos de los escudos, como campo de distancias: 0,5 es el borde.
Uso: python3 herramientas/emblemas.py carpeta_de_game-icons   (git clone https://github.com/game-icons/icons)
Necesita numpy, scipy, pillow y resvg_py. Los símbolos son de game-icons.net, CC BY 3.0.
"""
import io, math, re, sys
import numpy as np
import resvg_py
from PIL import Image
from scipy.ndimage import distance_transform_edt as edt

LADO, FINO, ALCANCE = 128, 512, 40  # celda, dibujo grande y cuántos píxeles de ése abarca el campo
base = sys.argv[1]
codigo = open("core/escudos.gd", encoding="utf8").read()
lista = re.findall(r'(\w+) = "([\w-]+/[\w-]+)"', codigo[codigo.index("const SIMBOLOS"):codigo.index("const COLUMNAS")])
cols = int(re.search(r"COLUMNAS := (\d+)", codigo)[1])
faltan = []
hoja = np.zeros((math.ceil(len(lista) / cols) * LADO, cols * LADO), np.uint8)
for n, (nombre, ruta) in enumerate(lista):
    try:
        svg = open(f"{base}/{ruta}.svg", encoding="utf8").read()
    except FileNotFoundError:
        faltan.append(ruta)
        continue
    svg = re.sub(r'<path d="M0 0h512v512H0z"[^>]*/>', "", svg)  # el fondo negro
    a = np.array(Image.open(io.BytesIO(bytes(resvg_py.svg_to_bytes(svg_string=svg, width=FINO, height=FINO)))).convert("RGBA"))
    claro = a[..., 3].astype(float) * a[..., :3].max(-1) / 255 / 255 > 0.5
    y, x = np.nonzero(claro)
    caja = claro[y.min():y.max() + 1, x.min():x.max() + 1]
    util = FINO - 2 * ALCANCE
    k = util / max(caja.shape)
    chico = Image.fromarray(caja.astype(np.uint8) * 255).resize((round(caja.shape[1] * k), round(caja.shape[0] * k)), Image.LANCZOS)
    m = np.zeros((FINO, FINO), bool)
    oy, ox = (FINO - chico.height) // 2, (FINO - chico.width) // 2
    m[oy:oy + chico.height, ox:ox + chico.width] = np.array(chico) > 127
    d = np.clip(0.5 + (edt(m) - edt(~m)) / (2 * ALCANCE), 0, 1)
    celda = d.reshape(LADO, FINO // LADO, LADO, FINO // LADO).mean((1, 3))
    f, c = divmod(n, cols)
    hoja[f * LADO:(f + 1) * LADO, c * LADO:(c + 1) * LADO] = np.round(celda * 255)
if faltan:
    sys.exit("no están: " + " ".join(faltan))
Image.fromarray(hoja).save("arte/emblemas.png", optimize=True)
print(len(lista), "símbolos", hoja.shape)
