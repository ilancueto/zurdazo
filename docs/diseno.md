# Zurdazo: diseño de la etapa 1 (el tiro y el arquero)

"Zurdazo" es un nombre provisional. Estado: **aprobado y construido**.

## Para qué

Un juego de fútbol 3D propio, con modo carrera, para uso personal y para aprender a hacerlo. Está inspirado en Rag Goal, pero con código, arte, sonidos, datos y nombres propios.

La etapa 1 responde una sola pregunta: **¿patear al arco es divertido por sí solo?** Todo lo demás se apoya en eso.

## Mapa del proyecto

Cada etapa se puede jugar y tiene su propio diseño antes de empezar.

1. **El tiro y el arquero** (este documento).
2. **El partido:** chances con compañeros, pases, rivales y resultado.
3. **La carrera:** crear jugador, ligas inventadas y editables, tabla, ascensos y copas.
4. **La tienda:** botines, pelotas, festejos y mejoras. Se toca "Conseguir" y es tuyo.

## Reglas de todo el juego

- Sin pagos, monedas compradas, publicidad, batería ni esperas.
- Sin cuentas ni servidor. El progreso se guarda en el dispositivo.
- Clubes, ligas y jugadores inventados.
- No se usa ningún archivo de Rag Goal: ni código, ni constantes, ni animaciones, ni datos, ni arte. Los valores físicos salen de fuentes públicas y de ajuste propio.

## Qué se ve y qué se hace en la etapa 1

Pantalla vertical, pensada para el pulgar. En computadora se juega con el mouse.

    +----------------------+
    | Goles 3      Fallos 1|
    |   ================   |
    |   |    arquero   |   |
    |   ================   |
    |                      |
    |          /           |
    |         (   trazo    |
    |          \           |
    |           O          |
    +----------------------+

1. Aparece la pelota en un punto al azar, entre 11 y 25 metros, frente al arco.
2. Se dibuja un trazo desde la pelota hacia el arco.
   - El final del trazo marca a dónde va.
   - La curva le da efecto hacia ese lado.
   - La velocidad del dedo da la potencia.
3. Al soltar, el jugador patea. La pelota vuela, pica y puede pegar en los palos.
4. El arquero reacciona y se tira.
5. Se muestra "Gol", "Atajada", "Palo" o "Afuera". Si es gol, hay repetición en cámara lenta que se saltea con un toque.
6. A los tres fallos termina la ronda. Se ven los goles y el récord, y un botón para volver a jugar.

Un trazo muy corto, o que no empieza en la pelota, no patea y no cuenta como fallo.

## Las partes

| Parte | Qué hace | De qué depende |
|---|---|---|
| Trazo | Convierte los puntos del dedo en destino, efecto y potencia | De nada; se prueba sola |
| Vuelo | Calcula la trayectoria: gravedad, aire, efecto y pique | De nada; se prueba sola |
| Arquero | Predice por dónde entra la pelota y elige la estirada | Vuelo |
| Cancha | Escena 3D: pasto, arco, red, luces y cámara | De nada |
| Ronda | Lleva goles, fallos, dificultad y récord | Resultado de cada tiro |
| Repetición | Graba posiciones y las reproduce lento | Cancha |

**El vuelo es determinista:** el mismo trazo da siempre el mismo tiro. Así se puede probar automáticamente y la repetición es exacta.

**El arquero usa reglas, no una red neuronal.** Tiene tiempo de reacción, velocidad de estirada, alcance y error de lectura. Con cada gol, esos valores mejoran hasta un tope, para que siempre exista un tiro que entre.

**Los cuerpos** son figuras simples hechas con cápsulas, con animación por código. El arquero usa la física de Godot al caer. No hay ragdoll completo en esta etapa.

**La red** se mueve con una deformación visual sencilla donde pega la pelota, sin simular cada nudo.

## Cómo sabemos que está bien

- Pruebas automáticas del trazo, el vuelo, el arquero y la ronda.
- Un tiro recto y uno con efecto, con el mismo destino, llegan al mismo lugar por caminos distintos.
- Contra 1.000 tiros simulados, el arquero ataja entre 25% y 35% al comenzar y entre 60% y 70% en la dificultad máxima.
- Corre a 60 cuadros por segundo en una computadora común y a 30 o más en un celular de gama media. El celular lo tiene que probar la persona; acá no hay uno.
- **La prueba que importa:** después de diez minutos, dan ganas de seguir pateando.

## Afuera de la etapa 1

Compañeros, pases, barrera, penales, carrera, tienda, música, ranking, creación de personaje y app instalable.

## Qué la haría un fracaso

- Que el tiro se sienta al azar, o que no haga lo que se dibujó.
- Que el arquero parezca hacer trampa.
- Que haya que esperar entre un tiro y el siguiente más de dos segundos.

## Formas de hacerlo que se consideraron

| Opción | A favor | En contra |
|---|---|---|
| **Godot con GDScript (elegida)** | Editor visual, física, animación y menús incluidos; exporta a web, Android y escritorio | La web tarda más en cargar |
| Three.js con TypeScript | Carga muy rápido | Menús, animación, guardado y carrera se arman a mano |
| Modificar Rag Goal | Ya está hecho | Es el juego de otra persona; descartado |

La persona eligió el modo carrera (opción B), que se le presentó con Godot.

## Decisiones propuestas por Claude, a corregir si hace falta

- Pantalla vertical.
- Tres fallos por ronda.
- Distancia de 11 a 25 metros.
- Porcentajes de atajada.
- Estética simple de formas y colores planos.

## Lo que queda a criterio de quien lo construya

Valores finos de física, cámara, colores, estructura de carpetas y duración exacta de las animaciones.


## Cómo quedó (25/12/2026)

Se construyeron las cuatro etapas: tiro, partido, carrera y tienda. Cambios respecto de este diseño:

- **El arquero te estudia:** recuerda dónde cruzaron los últimos tiros. Repetir el mismo lugar lo hace reaccionar antes. Se agregó porque un tiro perfecto al ángulo entraba siempre.
- **Balance:** un bot que apunta bien, sin mejoras, gana cerca de la mitad de los partidos y sube y baja de división. Con todas las mejoras gana casi siempre.
- **Código de respaldo:** se copia y se pega en un cuadro HTML, porque el campo de Godot no recibía el portapapeles.
