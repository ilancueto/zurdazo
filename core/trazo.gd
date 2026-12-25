class_name Trazo
## Convierte lo que dibuja el dedo en curva y potencia. No sabe nada de 3D.

const MINIMO := 0.06


## `puntos` en píxeles, `segundos` que duró, `alto` de la pantalla.
## curva: -1..1 (positiva si la panza del trazo queda a la derecha). potencia: 0..1
static func leer(puntos: PackedVector2Array, segundos: float, alto: float) -> Dictionary:
	if puntos.size() < 2 or alto <= 0.0:
		return {valido = false, curva = 0.0, potencia = 0.0}
	var a := puntos[0]
	var b := puntos[-1]
	var recta := b - a
	var largo := recta.length()
	if largo < alto * MINIMO or recta.y > -alto * 0.02:
		return {valido = false, curva = 0.0, potencia = 0.0}
	var lado := Vector2(-recta.y, recta.x) / largo
	var panza := 0.0
	var recorrido := 0.0
	for i in range(1, puntos.size()):
		recorrido += puntos[i].distance_to(puntos[i - 1])
		var d := (puntos[i] - a).dot(lado)
		if absf(d) > absf(panza):
			panza = d
	var curva := panza / largo / 0.28
	if absf(curva) < 0.12:
		curva = 0.0
	var ritmo := recorrido / alto / maxf(0.05, segundos)
	return {
		valido = true,
		curva = clampf(curva, -1.0, 1.0),
		potencia = clampf((ritmo - 0.2) / 1.35, 0.0, 1.0),
	}
