# Zurdazo

**[Jugar](https://ilancueto.github.io/zurdazo/)** en el teléfono o en la computadora, sin instalar nada.

Juego de fútbol 3D: dibujás el tiro, el pase (al pie o al espacio), la volea o la gambeta con el dedo. Tiene dos modos: **Carrera**, con 400 equipos en 18 países, ascensos, copas y Mundial, y **El Camino**, la historia de tu jugador en 30 niveles con tres estrellas cada uno: elegís quién sos y de dónde, te ven en el potrero, te prueba un club, firmás, debutás y terminás en la selección. Después de cada gol sale la tapa del diario. La carrera empieza con una prueba de jugadores, y según el puntaje te ofrecen contrato tres clubes. Cada club tiene su estadio y su escudo. Si el arquero contrario da rebote, la jugada sigue; si sale a achicar, se la picás. En Ajustes hay una opción a prueba, apagada de entrada, para atajar vos cuando llega el rival (`Partida.ataja()`). Si errás, rebobinás la jugada hasta antes de patear: 3 por partido (5 con la mejora Cinta larga), sin límite en El Camino. Todo es gratis: en la tienda, "Conseguir" quiere decir que ya es tuyo. Sin compras, publicidad, energía, cuentas ni servidor.

Hecho en Godot 4.8 con GDScript. Texturas, estadios, escudos y sonidos salen de los scripts de `herramientas/`. Lo que viene de afuera es libre:

- Cuerpos y caras: malla de [MakeHuman](http://www.makehumancommunity.org) (CC0).
- Movimientos: base de capturas de [Carnegie Mellon](http://mocap.cs.cmu.edu), de uso libre. Los datos se obtuvieron de mocap.cs.cmu.edu, creada con fondos de NSF EIA-0196217.
- Símbolos de los escudos: [game-icons.net](https://game-icons.net), de Lorc, Delapouite, Skoll, Caro Asercion, Carl Olsen, DarkZaitzev y Zajkonur, y de la serie "badges" ([CC BY 3.0](https://creativecommons.org/licenses/by/3.0/)). `herramientas/emblemas.py` los convierte en un campo de distancias.
- Letras: Anton y Barlow (SIL Open Font License).

## Abrirlo y exportarlo

- Editor: abrí `project.godot` con Godot 4.8.
- Web: con las plantillas de exportación instaladas, `sh herramientas/web.sh`. Para probarlo: `python3 -m http.server -d build/web`. Para actualizar la versión en línea: `sh herramientas/subir_web.sh`.

## Dónde está cada cosa

| Carpeta | Qué tiene |
|---|---|
| `core/` | Reglas sin gráficos: vuelo, trazo, arquero, jugadas (`jugada.gd`, con rebotes y vaselina), atajadas (`atajada.gd`), ligas, tienda, niveles de El Camino y partida guardada |
| `escena/` | Figuras y poses, cancha, cámara, reproducción y repetición |
| `ui/` y `main.gd` | Pantallas, marcador y desarrollo del partido |
| `sonido/` | Hinchada y golpes de grabaciones reales (`herramientas/hinchada.py`), la canción del menú (`herramientas/cancion.py`), los sonidos de los botones (`herramientas/sonidos.py`) y el mezclador en vivo (`sonido.gd`). Los audios largos los toca el navegador: `zurdazoCinta` en `web/pagina.html` |
| `arte/` | Mallas de las personas (`herramientas/gente.py` y `gente.gd`; `livianas.gd` saca las versiones para los que se ven de lejos), números y texturas (`numeros.py`, `texturas.py`) |
| `herramientas/foto.tscn`, `pantallas.tscn` | Capturas de jugadas y de pantallas |
| `web/pagina.html` | Página de carga y cuadro del código de respaldo |

Para ajustar la dificultad: `core/arquero.gd` (`nivel`), `core/partida.gd` (`dificultad`, `suerte`: qué parte de las llegadas son del rival, `falta_xp`) y `core/atajada.gd` (`TIEMPO` y `ANTES`: cuánto se frena el tiro para que llegues, y desde cuándo se ve el aro). Los equipos están en `core/equipos.gd` y también se editan dentro del juego. Los niveles de El Camino son la tabla `NIVELES` de `core/camino.gd` (jugadas, lecciones con la mano, minuto y resultado de cada partido) y los titulares del diario, `TAPAS`; qué pasa entre nivel y nivel está en `falta_en_camino` (`core/partida.gd`) y en `ui/historia.gd`. La física de la pelota está en `core/vuelo.gd`.

## Pruebas

- Reglas: `godot --headless --script res://tests/correr.gd`
- Gráficos: en automático arranca con todo y baja de a un escalón si no llega a 45 cuadros por segundo (`ESCALONES` en `main.gd`). `herramientas/costo.tscn` mide cuánto cuesta cada mejora.
- Teclado en la web: los campos de texto (`ui/campo.gd`) llevan encima un campo real de la página, porque los teléfonos sólo abren el teclado si el dedo toca uno (`web/pagina.html`).
- Niveles de El Camino: `godot --headless --script res://tests/camino.gd` busca en cada uno un intento que gane las tres estrellas (agregá `-- 2` para probar un solo capítulo, de 0 a 4).
- Un bot que juega temporadas enteras tocando la interfaz: `godot --headless --fixed-fps 60 res://tests/bot.tscn -- temporadas=3` (agregá `sinmejoras` para jugar sin ayudas y `atajar` para prender el arquero). **Borra la partida guardada en esa computadora.**

- Una jugada cuadro por cuadro en una hoja, para revisar animaciones: `godot --path . --fixed-fps 60 res://herramientas/peli.tscn -- salida.png atajada 4 lado`. `herramientas/tira.tscn` hace lo mismo con el arquero y el andar sueltos.

## De dónde sale cada dato

Nombres de los clubes: [openfootball](https://github.com/openfootball) (dominio público, CC0). Colores: los tradicionales, cargados a mano. Los escudos son dibujos propios, no los oficiales: marco, símbolo y colores de `core/escudos.gd`. En Equipos se puede cargar una imagen para cada club; queda sólo en ese dispositivo y no va en el código de respaldo. El reparto en divisiones y la fuerza de cada plantel son inventados. Los clubes son marcas de sus dueños y este juego no tiene relación con ellos: alcanza para uso personal, pero publicarlo en una tienda necesitaría permisos.

## Licencias

El código y el arte propio: [MIT](LICENSE). No incluye lo que sigue, que conserva su licencia, ni las grabaciones del relator (`sonido/relator/`), que son la voz de una persona y sólo se pueden usar como parte de este juego.

Mallas, movimientos, símbolos de los escudos y sonidos: con la licencia y la autoría que se citan en este archivo. Tipografías Anton y Barlow, bajo SIL Open Font License (`arte/OFL-*.txt`). Godot Engine, licencia MIT.

## Sonido

La canción del menú es propia, instrumental, tocada con las muestras de [FluidR3 GM](https://packages.debian.org/fluid-soundfont-gm) de Frank Wen (licencia MIT). La hinchada y los golpes son grabaciones de freesound.org, todas CC0 (dominio público):

El relator es una voz real, grabada para este juego (`sonido/relator/`). Para sumar frases: `python3 herramientas/relator.py audio.m4a gol gol palo`, un momento por frase; los momentos que conoce están en `sonido/relator.gd`. Se apaga y se regula en Ajustes.

De freesound salen:

- [612131](https://freesound.org/s/612131/), felix.blume: 60.000 personas en el Mineirão, Belo Horizonte.
- [829456](https://freesound.org/s/829456/), itmightgetloud: 29.546 personas en el Millerntor, Hamburgo.
- [500250](https://freesound.org/s/500250/), felix.blume: hinchas con bombos en una cancha de Valparaíso.
- [241630](https://freesound.org/s/241630/), felix.blume: el grito de gol en el Zócalo, México, Mundial 2014.
- [189821](https://freesound.org/s/189821/), blaukreuz: un gol en el estadio de Leipzig.
- [494362](https://freesound.org/s/494362/), Sandermotions: el ¡uh! en la cancha del Cambuur, Leeuwarden.
- [557189](https://freesound.org/s/557189/), Julien_Matthey: abucheo en un partido.
- [455659](https://freesound.org/s/455659/), kyles: aplausos y silbidos al aire libre.
- [555042](https://freesound.org/s/555042/), bittermelonheart: patada a una pelota.
- [261267](https://freesound.org/s/261267/), musita182: patada a una pelota.
- [521825](https://freesound.org/s/521825/), purchasing102: pelota que pica.
- [515908](https://freesound.org/s/515908/), padpad: golpes a una almohada.
- [816989](https://freesound.org/s/816989/), Luisa_Sanchez: red de un arco.
- [813410](https://freesound.org/s/813410/), Luisa_Sanchez: red de un arco.
- [494928](https://freesound.org/s/494928/), yummy9987: dos caños que se golpean.
- [631849](https://freesound.org/s/631849/), Musik-Fan: silbato.
