class_name Atajada
## Cuando ataca el rival: arma su tiro y resuelve la estirada que dibujás.
## El tiro se simula entero sin arquero; al tirarte se simula de nuevo la misma pelota con tus manos puestas,
## así que hasta el contacto se ve exactamente lo mismo.

const TIPOS := ["mano", "jugada", "penal"]
const HOMBRO := 1.05
const EMPUJE := 0.07 ## s entre que decide y despega
const VELOCIDAD := 6.6 ## m/s de la estirada
const ALCANCE := 3.05 ## m, con el paso previo incluido
const AIRE := 0.4 ## s que se sostiene estirado antes de caer
const MANOS := 0.44 ## m alrededor de las manos
const TIEMPO := {penal = 0.27, jugada = 0.33, mano = 0.33} ## a qué velocidad corre el tiempo mientras elegís
const ANTES := {penal = 0.14, jugada = 0.1, mano = 0.1} ## s antes del golpe en que el que patea ya mostró el palo


## Desde dónde llega el rival. Usa las mismas situaciones que tus ataques, con tu defensa ya superada.
static func situacion(tipo: String, dificultad: float, azar: RandomNumberGenerator) -> Dictionary:
	var s := Jugada.situacion(tipo, dificultad, azar)
	s.erase("centro")
	if tipo != "penal":
		s.pelota = Vector3(azar.randf_range(-8.5, 8.5), Vuelo.RADIO, azar.randf_range(12.5, 15.0) if tipo == "mano" else azar.randf_range(16.0, 21.0))
		s.sale = 0.5
	else:
		s.sale = 0.2
	s.dificultad = dificultad
	var p: Vector3 = s.pelota
	s.rivales = s.rivales.filter(func(r): return r.pos.distance_to(p) > 2.0 and absf(r.pos.x - p.x * r.pos.z / p.z) > 1.7)
	s.amigos = s.amigos.filter(func(a): return a.distance_to(p) > 3.0 and absf(a.x - p.x * a.z / p.z) > 1.5 and a.z > 4.0)
	for r: Dictionary in s.rivales:
		r.erase("barrera")
	return s


## El remate del rival, sin nadie en el arco. `lado`: obliga a un palo (1 o -1); 0 elige solo.
## Busca el hueco entre `defensa`: ninguno de los tuyos queda en el camino.
static func tiro(pelota: Vector3, tipo: String, dificultad: float, azar: RandomNumberGenerator, lado := 0.0, defensa := []) -> Dictionary:
	var acc := {}
	for intento in 14:
		acc = _patea(pelota, tipo, dificultad, azar, lado, defensa)
		if acc.bloqueo < 0:
			break
	return acc


static func _patea(pelota: Vector3, tipo: String, dificultad: float, azar: RandomNumberGenerator, lado: float, defensa: Array) -> Dictionary:
	var s := lado if lado != 0.0 else (1.0 if azar.randf() < 0.5 else -1.0)
	var x := s * (lerpf(1.7, 3.25, sqrt(azar.randf())) if azar.randf() < 0.86 else azar.randf_range(0.0, 1.0))
	var y := azar.randf_range(0.25, 1.0) if azar.randf() < 0.62 else azar.randf_range(1.0, 2.15)
	if lado == 0.0 and azar.randf() < 0.09:
		# También la erran.
		x = s * azar.randf_range(3.9, 4.8)
	var potencia := clampf(azar.randf_range(0.18, 0.5) + 0.3 * dificultad, 0.0, 0.85)
	var curva := 0.0 if tipo == "penal" or azar.randf() < 0.45 else azar.randf_range(-0.8, 0.8)
	var at := {potencia = 55.0 + 35.0 * dificultad, precision = 90, efecto = 60}
	var trazo := {valido = true, curva = curva, potencia = potencia}
	var b := Jugada.lanzar(pelota, Vector3(x, y, 0), trazo, at)
	var acc := Jugada.volar(b.copia(), {nadie = true}, Vector3(0, 0, 0.5), defensa, azar)
	acc.inicio = b
	acc.potencia = potencia
	acc.curva = curva
	return acc


## Por dónde y cuándo pasa la pelota a la altura del arquero.
static func cruce(acc: Dictionary, base: Vector3) -> Array:
	return Jugada.cruce(acc.inicio, base.z)


## `cuando`: segundos desde el golpe (negativo: antes). `hasta`: a dónde mandás las manos, en el plano del arquero.
## Vacío en `hasta` (INF): no te tiraste; solo cuenta lo que te pega en el cuerpo.
static func resolver(acc: Dictionary, base: Vector3, cuando: float, hasta: Vector3, extra: float, azar: RandomNumberGenerator) -> Dictionary:
	var c := cruce(acc, base)
	var plan := {ataja = false, dist = 9.0, mano = Vector3(base.x, HOMBRO, base.z), paso = base, reaccion = 99.0, t_salto = 99.0, t_mano = 99.0}
	if not c.is_empty():
		plan.merge(estirada(c[0], c[1], base, cuando, hasta, extra), true)
	var out := Jugada.volar(acc.inicio.copia(), {plan = plan}, base, [], azar)
	for k in ["inicio", "potencia", "curva"]:
		out[k] = acc[k]
	return out


## Dónde llegan las manos y si alcanzan la pelota, que pasa por `real` en el segundo `t`.
static func estirada(real: Vector3, t: float, base: Vector3, cuando: float, hasta: Vector3, extra: float) -> Dictionary:
	var hombro := Vector3(base.x, HOMBRO, base.z)
	if hasta == Vector3.INF:
		# Quieto: mete las manos si le viene encima.
		var cerca := hombro + (real - hombro).limit_length(0.45)
		var toca := real.distance_to(cerca) < 0.36
		return {ataja = toca, dist = real.distance_to(cerca), mano = cerca, paso = base, reaccion = maxf(0.0, t - 0.3), t_salto = t - 0.28 if toca else 99.0, t_mano = t if toca else 99.0}
	hasta.z = base.z
	hasta.x = clampf(hasta.x, -3.75, 3.75)
	hasta.y = clampf(hasta.y, 0.12, 2.6)
	var alcance := ALCANCE + extra
	var va := (hasta - hombro).limit_length(alcance)
	var tarda := maxf(0.2, va.length() / VELOCIDAD)
	var sale := cuando + EMPUJE
	var tiene := maxf(0.0, t - sale)
	var llega := hombro + va * clampf(tiene / tarda, 0.0, 1.0)
	# Si se tiró muy temprano, cuando llega la pelota ya viene cayendo.
	var colgado := maxf(0.0, tiene - tarda - AIRE)
	llega.y = maxf(0.12, llega.y - 4.9 * colgado * colgado)
	var paso := Vector3(base.x + signf(va.x) * clampf(absf(va.x) - 2.2, 0.0, 0.7), 0, base.z)
	var brazo := Geometry3D.get_closest_point_to_segment(real, Vector3(paso.x, HOMBRO, base.z).lerp(llega, 0.25), llega)
	var cuerpo := Geometry3D.get_closest_point_to_segment(real, Vector3(paso.x, 0.2, base.z), Vector3(paso.x, HOMBRO, base.z).lerp(llega, 0.35))
	var dist := real.distance_to(llega)
	return {
		ataja = dist < MANOS + extra * 0.2 or real.distance_to(brazo) < 0.32 or real.distance_to(cuerpo) < 0.36,
		dist = dist, mano = llega, paso = paso, reaccion = cuando,
		t_salto = sale, t_mano = minf(t, sale + maxf(0.26, tarda) + 0.1),
	}
