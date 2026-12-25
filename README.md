# Zurdazo

Juego de fútbol 3D: dibujás el tiro, el pase o la corrida con el dedo. Tiene dos modos: **Carrera**, con 400 equipos en 18 países, ascensos, copas y Mundial, y **El Camino**, 30 jugadas armadas a mano con tres estrellas cada una. Cada club juega en su estadio y su hinchada canta. Todo es gratis: en la tienda, "Conseguir" quiere decir que ya es tuyo. Sin compras, publicidad, energía, cuentas ni servidor.

Hecho en Godot 4.8 con GDScript. Texturas, estadios, sonidos y cánticos salen de los scripts de `herramientas/`. Lo que viene de afuera es libre:

- Cuerpos y caras: malla de [MakeHuman](http://www.makehumancommunity.org) (CC0).
- Movimientos: base de capturas de [Carnegie Mellon](http://mocap.cs.cmu.edu), de uso libre. Los datos se obtuvieron de mocap.cs.cmu.edu, creada con fondos de NSF EIA-0196217.
- Voces de la hinchada: cada sílaba la dice espeak-ng y `herramientas/canticos.py` la afina y arma el coro. Letras y melodías son propias.
- Letras: Anton y Barlow (SIL Open Font License).

## Abrirlo y exportarlo

- Editor: abrí `project.godot` con Godot 4.8.
- Web: con las plantillas de exportación instaladas, `sh herramientas/web.sh`. Para probarlo: `python3 -m http.server -d build/web`.

## Dónde está cada cosa

| Carpeta | Qué tiene |
|---|---|
| `core/` | Reglas sin gráficos: vuelo, trazo, arquero, jugadas, ligas, tienda, niveles de El Camino y partida guardada |
| `escena/` | Figuras y poses, cancha, cámara, reproducción y repetición |
| `ui/` y `main.gd` | Pantallas, marcador y desarrollo del partido |
| `sonido/` | Efectos (`herramientas/sonidos.py`) y coro de la hinchada con letras propias (`herramientas/canticos.py`, necesita numpy y ffmpeg) |
| `arte/` | Mallas de las personas (`herramientas/gente.py` y `gente.gd`), números y texturas (`numeros.py`, `texturas.py`) |
| `herramientas/foto.tscn`, `pantallas.tscn` | Capturas de jugadas y de pantallas |
| `web/pagina.html` | Página de carga y cuadro del código de respaldo |

Para ajustar la dificultad: `core/arquero.gd` (`nivel`), `core/partida.gd` (`dificultad`, `suerte`, `falta_xp`). Los equipos están en `core/equipos.gd` y también se editan dentro del juego. Los niveles de El Camino son la tabla `NIVELES` de `core/camino.gd`. La física de la pelota está en `core/vuelo.gd`.

## Pruebas

- Reglas: `godot --headless --script res://tests/correr.gd`
- Niveles de El Camino: `godot --headless --script res://tests/camino.gd` busca en cada uno un intento que gane las tres estrellas (agregá `-- 2` para probar un solo capítulo, de 0 a 4).
- Un bot que juega temporadas enteras tocando la interfaz: `godot --headless --fixed-fps 60 res://tests/bot.tscn -- temporadas=3` (agregá `sinmejoras` para jugar sin ayudas). **Borra la partida guardada en esa computadora.**

## De dónde sale cada dato

Nombres de los clubes: [openfootball](https://github.com/openfootball) (dominio público, CC0). Colores: los tradicionales, cargados a mano. Los escudos son dibujos propios con la sigla, no los oficiales. El reparto en divisiones y la fuerza de cada plantel son inventados. Los clubes son marcas de sus dueños y este juego no tiene relación con ellos: alcanza para uso personal, pero publicarlo en una tienda necesitaría permisos.

## Licencias

Tipografías Anton y Barlow, bajo SIL Open Font License (`arte/OFL-*.txt`). Godot Engine, licencia MIT.
