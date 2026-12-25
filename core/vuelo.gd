class_name Vuelo
## Física de la pelota: gravedad, resistencia del aire, efecto y piques.
## Las constantes salen de una pelota reglamentaria (430 g, 22 cm) y de fórmulas de manual.

const PASO := 1.0 / 120.0
const RADIO := 0.11
const G := 9.81
const MASA := 0.43
const AIRE := 1.2
const AREA := PI * RADIO * RADIO
const FRENO := 0.5 * AIRE * AREA * 0.24 / MASA
const MAGNUS := 0.5 * AIRE * AREA * RADIO / MASA

const ARCO_MEDIO := 3.66
const ARCO_ALTO := 2.44
const ARCO_FONDO := 1.9
const PALO := 0.06


static func aceleracion(v: Vector3, giro: Vector3) -> Vector3:
	return Vector3(0, -G, 0) - v * v.length() * FRENO + giro.cross(v) * MAGNUS


## Avanza un paso (Euler semi-implícito con punto medio).
static func paso(p: Vector3, v: Vector3, giro: Vector3) -> Array:
	var medio := v + aceleracion(v, giro) * PASO * 0.5
	return [p + medio * PASO, v + aceleracion(medio, giro) * PASO]


## Velocidad inicial para que la pelota pase por `destino` a los `tiempo` segundos.
static func apuntar(desde: Vector3, destino: Vector3, giro: Vector3, tiempo: float) -> Vector3:
	var pasos := maxi(2, roundi(tiempo / PASO))
	var t := pasos * PASO
	var v := (destino - desde) / t + Vector3(0, G * t * 0.5, 0)
	for intento in 14:
		var p := desde
		var u := v
		for i in pasos:
			var s := paso(p, u, giro)
			p = s[0]
			u = s[1]
		var falta := destino - p
		v += falta / t
		if falta.length() < 0.002:
			break
	return v


## Pique contra el piso. Devuelve la velocidad nueva.
static func pique(v: Vector3) -> Vector3:
	if v.y > -0.6:
		var rueda := Vector3(v.x, 0, v.z)
		return rueda.move_toward(Vector3.ZERO, 1.8 * PASO)
	return Vector3(v.x * 0.82, -v.y * 0.6, v.z * 0.82)


## Choque con los palos. Devuelve [posición, velocidad, tocó].
static func palos(p: Vector3, v: Vector3) -> Array:
	var tope := RADIO + PALO
	for lado: float in [-1.0, 1.0]:
		var eje := Vector3(lado * (ARCO_MEDIO + PALO), p.y, 0)
		if p.y < ARCO_ALTO + PALO:
			var d := p - eje
			if d.length() < tope:
				return _rebote(eje, d, v, tope)
	if absf(p.x) < ARCO_MEDIO + PALO:
		var barra := Vector3(p.x, ARCO_ALTO + PALO, 0)
		var d := p - barra
		if d.length() < tope:
			return _rebote(barra, d, v, tope)
	return [p, v, false]


static func _rebote(eje: Vector3, d: Vector3, v: Vector3, tope: float) -> Array:
	var n := d.normalized() if d.length() > 0.0001 else Vector3(0, 0, 1)
	var hacia := v.dot(n)
	if hacia < 0.0:
		v -= n * hacia * 1.62
	return [eje + n * tope, v, true]


## Dentro del arco la red frena la pelota.
static func red(p: Vector3, v: Vector3) -> Array:
	var tocó := false
	var tope := ARCO_MEDIO - RADIO
	if p.z < -ARCO_FONDO + 0.35 * (p.y / ARCO_ALTO):
		p.z = -ARCO_FONDO + 0.35 * (p.y / ARCO_ALTO)
		v = Vector3(v.x * 0.2, v.y * 0.25, absf(v.z) * 0.06)
		tocó = true
	if absf(p.x) > tope:
		p.x = signf(p.x) * tope
		v = Vector3(-v.x * 0.08, v.y * 0.4, v.z * 0.3)
		tocó = true
	if p.y > ARCO_ALTO - RADIO:
		p.y = ARCO_ALTO - RADIO
		v = Vector3(v.x * 0.4, -absf(v.y) * 0.1, v.z * 0.4)
		tocó = true
	return [p, v, tocó]


static func en_arco(p: Vector3) -> bool:
	return absf(p.x) < ARCO_MEDIO and p.y < ARCO_ALTO
