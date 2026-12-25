# Zurdazo

Juego de fútbol 3D: dibujás el tiro, el pase o la corrida con el dedo y hacés carrera desde la Liga Barrial hasta la Copa de Campeones. Todo es gratis: en la tienda, "Conseguir" quiere decir que ya es tuyo. Sin compras, publicidad, energía, cuentas ni servidor.

Hecho en Godot 4.8 con GDScript. Las figuras, estadios, sonidos y clubes son propios.

## Abrirlo y exportarlo

- Editor: abrí `project.godot` con Godot 4.8.
- Web: con las plantillas instaladas, `godot --headless --export-release Web build/web/index.html`. Para probarlo: `python3 -m http.server -d build/web`.

## Dónde está cada cosa

| Carpeta | Qué tiene |
|---|---|
| `core/` | Reglas sin gráficos: vuelo, trazo, arquero, jugadas, ligas, tienda y partida guardada |
| `escena/` | Figuras y poses, cancha, cámara, reproducción y repetición |
| `ui/` y `main.gd` | Pantallas, marcador y desarrollo del partido |
| `sonido/`, `herramientas/` | Efectos y los scripts que los generan, igual que el ícono |
| `web/pagina.html` | Página de carga y cuadro del código de respaldo |

Para ajustar la dificultad: `core/arquero.gd` (`nivel`), `core/partida.gd` (`dificultad`, `suerte`, `falta_xp`). Los clubes iniciales están en `core/liga.gd` y también se editan dentro del juego.

## Pruebas

- Reglas: `godot --headless --script res://tests/correr.gd`
- Un bot que juega temporadas enteras tocando la interfaz: `godot --headless --fixed-fps 60 res://tests/bot.tscn -- temporadas=3` (agregá `sinmejoras` para jugar sin ayudas). **Borra la partida guardada en esa computadora.**

## Licencias

Tipografías Anton y Barlow, bajo SIL Open Font License (`arte/OFL-*.txt`). Godot Engine, licencia MIT.
