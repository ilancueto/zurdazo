class_name Vuelo
## Física de la pelota: aire, efecto, piques con fricción, rodadura, palos, cuerpos y red.
## Unidades del sistema internacional; pelota reglamentaria (430 g, 22 cm).
## El mismo giro que curva la trayectoria es el que se ve y el que manda en cada pique.

const PASO := 1.0 / 120.0
const RADIO := 0.11
const G := 9.81
const MASA := 0.43
const AIRE := 1.2
const AREA := PI * RADIO * RADIO
const EMPUJE := 0.5 * AIRE * AREA / MASA
## Esfera hueca: I = 2/3 m r². De ahí salen estos dos factores.
const INERCIA := 1.5 / (RADIO * RADIO)
const FRENAR_ROCE := 2.5

const ROCE_PASTO := 0.5
const RODAR := 0.95 ## m/s² que pierde rodando por el pasto

const ARCO_MEDIO := 3.66
const ARCO_ALTO := 2.44
const ARCO_FONDO := 1.9
const PALO := 0.06


class Bola:
	var p: Vector3
	var v: Vector3
	var w: Vector3 ## giro, en radianes por segundo
	var q := Quaternion.IDENTITY ## cómo está orientada
	var baila := 0.0 ## fuerza lateral de un tiro sin giro ("folha seca")
	var fase := 0.0
	var t := 0.0

	func _init(pos: Vector3, vel := Vector3.ZERO, giro := Vector3.ZERO) -> void:
		p = pos
		v = vel
		w = giro

	func copia() -> Bola:
		var b := Bola.new(p, v, w)
		b.q = q
		b.baila = baila
		b.fase = fase
		b.t = t
		return b


## Resistencia del aire: baja de golpe cuando la pelota va rápido (crisis de arrastre).
static func arrastre(rapidez: float) -> float:
	return lerpf(0.42, 0.2, smoothstep(9.0, 17.0, rapidez))


static func aceleracion(v: Vector3, w: Vector3) -> Vector3:
	var a := Vector3(0, -G, 0)
	var r := v.length()
	if r < 0.01:
		return a
	a -= v * r * EMPUJE * arrastre(r)
	var lado := w.cross(v)
	var fuerza := lado.length()
	if fuerza > 0.01:
		# Efecto Magnus. Se satura: girar el doble no curva el doble.
		var s := RADIO * w.length() / r
		a += lado / fuerza * (r * r * EMPUJE / (2.32 + 0.4 / s) * (fuerza / (w.length() * r)))
	return a


## Avanza un paso. Devuelve con cuánta fuerza picó (0 si no picó).
static func paso(b: Bola, piso := true) -> float:
	var a := aceleracion(b.v, b.w)
	var medio := b.v + a * PASO * 0.5
	a = aceleracion(medio, b.w)
	if b.baila > 0.0 and b.p.y > RADIO + 0.02:
		var lado := Vector3(-b.v.z, 0, b.v.x).normalized()
		a += (lado * sin(b.fase + b.t * 6.5) + Vector3.UP * 0.5 * sin(b.fase * 1.7 + b.t * 5.2)) * b.baila
	b.p += medio * PASO
	b.v += a * PASO
	b.w *= 1.0 - 0.12 * PASO
	b.t += PASO
	var golpe := 0.0
	if piso and b.p.y <= RADIO:
		golpe = _piso(b)
	var g := b.w.length()
	if g > 0.001:
		b.q = (Quaternion(b.w / g, g * PASO) * b.q).normalized()
	return golpe


static func _piso(b: Bola) -> float:
	b.p.y = RADIO
	var caida := -b.v.y
	if caida > 0.55:
		contacto(b, Vector3.UP, clampf(0.68 - caida * 0.012, 0.45, 0.68), ROCE_PASTO)
		return caida
	b.v.y = 0.0
	# Primero patina y después rueda.
	var patina := b.v + b.w.cross(Vector3(0, -RADIO, 0))
	patina.y = 0.0
	if patina.length() > ROCE_PASTO * G * PASO * FRENAR_ROCE:
		var dv := -patina.normalized() * ROCE_PASTO * G * PASO
		b.v += dv
		b.w += Vector3(0, -RADIO, 0).cross(dv) * INERCIA
	else:
		b.v = b.v.move_toward(Vector3.ZERO, RODAR * PASO)
		var rueda := Vector3.UP.cross(b.v) / RADIO
		b.w = Vector3(rueda.x, move_toward(b.w.y, 0.0, 6.0 * PASO), rueda.z)
	return 0.0


## Choque contra una superficie de normal `n`: rebote más fricción, que cambia el giro.
static func contacto(b: Bola, n: Vector3, rebote: float, roce: float) -> void:
	var hacia := b.v.dot(n)
	if hacia >= 0.0:
		return
	var normal := -(1.0 + rebote) * hacia
	b.v += n * normal
	var brazo := -n * RADIO
	var patina := b.v + b.w.cross(brazo)
	patina -= n * patina.dot(n)
	if patina.length() > 0.001:
		var j := -patina.normalized() * minf(patina.length() / FRENAR_ROCE, roce * normal)
		b.v += j
		b.w += brazo.cross(j) * INERCIA


## Velocidad inicial para que, saliendo a `rapidez` y con ese giro, pase por `destino`.
static func apuntar(desde: Vector3, destino: Vector3, rapidez: float, giro: Vector3) -> Vector3:
	var recta := destino - desde
	var largo := Vector2(recta.x, recta.z).length()
	var rumbo := atan2(recta.x, recta.z)
	var alza := atan2(recta.y, largo) + 0.5 * G * largo / (rapidez * rapidez)
	var v := Vector3.ZERO
	for intento in 16:
		v = Vector3(sin(rumbo) * cos(alza), sin(alza), cos(rumbo) * cos(alza)) * rapidez
		var b := Bola.new(desde, v, giro)
		var dir := Vector3(recta.x, 0, recta.z) / largo
		var antes := b.p
		for i in 600:
			antes = b.p
			paso(b, false)
			if (b.p - desde).dot(dir) >= largo:
				break
		var hecho := (b.p - desde).dot(dir)
		if hecho < largo:
			rapidez *= 1.12
			continue
		var previo := (antes - desde).dot(dir)
		var cruza := antes.lerp(b.p, clampf((largo - previo) / maxf(0.0001, hecho - previo), 0.0, 1.0))
		var falta := destino - cruza
		if falta.length() < 0.004:
			break
		# (z, 0, -x) es hacia donde crece el rumbo.
		rumbo += falta.dot(Vector3(dir.z, 0, -dir.x)) / largo
		alza += falta.y / largo
		if alza > 0.8:
			alza = 0.6
			rapidez *= 1.1
	return v


## Choque con palos y travesaño. Devuelve true si pegó.
static func palos(b: Bola) -> bool:
	var tope := RADIO + PALO
	for lado: float in [-1.0, 1.0]:
		if b.p.y < ARCO_ALTO + PALO:
			if _tubo(b, Vector3(lado * (ARCO_MEDIO + PALO), b.p.y, 0), tope):
				return true
	if absf(b.p.x) < ARCO_MEDIO + PALO:
		return _tubo(b, Vector3(b.p.x, ARCO_ALTO + PALO, 0), tope)
	return false


static func _tubo(b: Bola, eje: Vector3, tope: float) -> bool:
	var d := b.p - eje
	if d.length() >= tope:
		return false
	var n := d.normalized() if d.length() > 0.0001 else Vector3(0, 0, 1)
	b.p = eje + n * tope
	contacto(b, n, 0.7, 0.22)
	return true


## Choque con una persona parada en `pie`. Devuelve true si la tocó.
static func cuerpo(b: Bola, pie: Vector3, alto: float, piso := 0.0, radio := 0.24) -> bool:
	if b.p.y > pie.y + alto + RADIO or b.p.y < pie.y + piso:
		return false
	var eje := Vector3(pie.x, clampf(b.p.y, pie.y + piso, pie.y + alto), pie.z)
	var d := b.p - eje
	if d.length() >= radio + RADIO:
		return false
	var n := d.normalized() if d.length() > 0.001 else Vector3(0, 0, 1)
	b.p = eje + n * (radio + RADIO)
	contacto(b, n, 0.38, 0.4)
	return true


## Cuánto da la red en un punto del paño (0 a 1): atada a los caños, floja en el medio y suelta contra el piso.
## `u` va de costado a costado; `v`, de arriba hacia abajo.
static func holgura(u: float, v: float, al_piso: bool) -> float:
	var alto := sin(clampf(v, 0.0, 1.0) * PI)
	if al_piso and v > 0.5:
		alto = lerpf(1.0, 0.7, clampf(v * 2.0 - 1.0, 0.0, 1.0))
	return clampf(sin(clampf(u, 0.0, 1.0) * PI) * alto * 1.6, 0.0, 1.0)


## La red cede como un resorte, hasta donde da el paño, y casi no devuelve. Devuelve cuánto la estira la pelota.
static func red(b: Bola) -> Vector3:
	var estira := Vector3.ZERO
	var fondo := -ARCO_FONDO + 0.35 * (b.p.y / ARCO_ALTO) + RADIO
	if b.p.z < fondo:
		estira.z = b.p.z - fondo
	var lado := ARCO_MEDIO - RADIO
	if absf(b.p.x) > lado:
		estira.x = b.p.x - signf(b.p.x) * lado
	if b.p.y > ARCO_ALTO - RADIO:
		estira.y = b.p.y - (ARCO_ALTO - RADIO)
	if estira == Vector3.ZERO:
		return estira
	var ancho := (b.p.x + ARCO_MEDIO) / (2.0 * ARCO_MEDIO)
	var hondo := -b.p.z / ARCO_FONDO
	var baja := 1.0 - b.p.y / ARCO_ALTO
	var da := Vector3(holgura(hondo, baja, true), holgura(ancho, hondo, false), holgura(ancho, baja, true))
	for eje in 3:
		if estira[eje] != 0.0:
			var tope := 0.02 + da[eje]
			if absf(estira[eje]) > tope:
				var s := signf(estira[eje])
				b.p[eje] -= estira[eje] - s * tope
				estira[eje] = s * tope
				if b.v[eje] * s > 0.0:
					b.v[eje] *= -0.08
			var sale: bool = b.v[eje] * estira[eje] < 0.0
			var tira := -estira[eje] * (3.0 if sale else 380.0) - b.v[eje] * (3.0 if sale else 13.0)
			b.v[eje] += tira * PASO
		else:
			b.v[eje] *= 1.0 - 5.0 * PASO
	b.w *= 1.0 - 9.0 * PASO
	return estira


static func en_arco(p: Vector3) -> bool:
	return absf(p.x) < ARCO_MEDIO and p.y < ARCO_ALTO
