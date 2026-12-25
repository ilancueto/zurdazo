# Zurdazo

Juego de fútbol 3D: dibujás el tiro, el pase (al pie o al espacio), la volea o la gambeta con el dedo. Tiene dos modos: **Carrera**, con 400 equipos en 18 países, ascensos, copas y Mundial, y **El Camino**, la historia de tu jugador en 30 niveles con tres estrellas cada uno: elegís quién sos y de dónde, te ven en el potrero, te prueba un club, firmás, debutás y terminás en la selección. Después de cada gol sale la tapa del diario. La carrera empieza con una prueba de jugadores, y según el puntaje te ofrecen contrato tres clubes. Cada club tiene su estadio y su escudo. Si errás, rebobinás la jugada hasta antes de patear: 3 por partido (5 con la mejora Cinta larga), sin límite en El Camino. Todo es gratis: en la tienda, "Conseguir" quiere decir que ya es tuyo. Sin compras, publicidad, energía, cuentas ni servidor.

Hecho en Godot 4.8 con GDScript. Texturas, estadios, escudos y sonidos salen de los scripts de `herramientas/`. Lo que viene de afuera es libre:

- Cuerpos y caras: malla de [MakeHuman](http://www.makehumancommunity.org) (CC0).
- Movimientos: base de capturas de [Carnegie Mellon](http://mocap.cs.cmu.edu), de uso libre. Los datos se obtuvieron de mocap.cs.cmu.edu, creada con fondos de NSF EIA-0196217.
- Símbolos de los escudos: [game-icons.net](https://game-icons.net), de Lorc, Delapouite, Skoll, Caro Asercion, Carl Olsen, DarkZaitzev y Zajkonur, y de la serie "badges" ([CC BY 3.0](https://creativecommons.org/licenses/by/3.0/)). `herramientas/emblemas.py` los convierte en un campo de distancias.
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
| `sonido/` | Efectos (`herramientas/sonidos.py`). Los cánticos (`herramientas/canticos.py`, voz de espeak-ng) están apagados y no van en la versión web: se prenden con `CANTAN` en `sonido.gd` |
| `arte/` | Mallas de las personas (`herramientas/gente.py` y `gente.gd`), números y texturas (`numeros.py`, `texturas.py`) |
| `herramientas/foto.tscn`, `pantallas.tscn` | Capturas de jugadas y de pantallas |
| `web/pagina.html` | Página de carga y cuadro del código de respaldo |

Para ajustar la dificultad: `core/arquero.gd` (`nivel`), `core/partida.gd` (`dificultad`, `suerte`, `falta_xp`). Los equipos están en `core/equipos.gd` y también se editan dentro del juego. Los niveles de El Camino son la tabla `NIVELES` de `core/camino.gd` (jugadas, lecciones con la mano, minuto y resultado de cada partido) y los titulares del diario, `TAPAS`; qué pasa entre nivel y nivel está en `falta_en_camino` (`core/partida.gd`) y en `ui/historia.gd`. La física de la pelota está en `core/vuelo.gd`.

## Pruebas

- Reglas: `godot --headless --script res://tests/correr.gd`
- Gráficos: en automático arranca con todo y baja de a un escalón si no llega a 45 cuadros por segundo (`ESCALONES` en `main.gd`). `herramientas/costo.tscn` mide cuánto cuesta cada mejora.
- Teclado en la web: los campos de texto (`ui/campo.gd`) llevan encima un campo real de la página, porque los teléfonos sólo abren el teclado si el dedo toca uno (`web/pagina.html`).
- Niveles de El Camino: `godot --headless --script res://tests/camino.gd` busca en cada uno un intento que gane las tres estrellas (agregá `-- 2` para probar un solo capítulo, de 0 a 4).
- Un bot que juega temporadas enteras tocando la interfaz: `godot --headless --fixed-fps 60 res://tests/bot.tscn -- temporadas=3` (agregá `sinmejoras` para jugar sin ayudas). **Borra la partida guardada en esa computadora.**

- Una jugada cuadro por cuadro en una hoja, para revisar animaciones: `godot --path . --fixed-fps 60 res://herramientas/peli.tscn -- salida.png atajada 4 lado`. `herramientas/tira.tscn` hace lo mismo con el arquero y el andar sueltos.

## De dónde sale cada dato

Nombres de los clubes: [openfootball](https://github.com/openfootball) (dominio público, CC0). Colores: los tradicionales, cargados a mano. Los escudos son dibujos propios, no los oficiales: marco, símbolo y colores de `core/escudos.gd`. En Equipos se puede cargar una imagen para cada club; queda sólo en ese dispositivo y no va en el código de respaldo. El reparto en divisiones y la fuerza de cada plantel son inventados. Los clubes son marcas de sus dueños y este juego no tiene relación con ellos: alcanza para uso personal, pero publicarlo en una tienda necesitaría permisos.

## Licencias

Tipografías Anton y Barlow, bajo SIL Open Font License (`arte/OFL-*.txt`). Godot Engine, licencia MIT.
