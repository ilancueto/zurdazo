class_name Arquero
## Arquero por reglas: tarda en reaccionar, lee el tiro con errores y llega hasta donde le da el tiempo.


static func nivel(d: float) -> Dictionary:
	d = clampf(d, 0.0, 1.0)
	return {
		reaccion = lerpf(0.33, 0.335, d),
		velocidad = lerpf(4.6, 4.9, d),
		alcance = lerpf(2.4, 3.2, d),
		lectura = lerpf(0.55, 0.93, d),
		error = lerpf(0.5, 0.36, d),
	}


static func lugar(pelota: Vector3, sale := 0.7) -> Vector3:
	var z := minf(sale, pelota.z * 0.4)
	return Vector3(clampf(pelota.x * z / maxf(1.0, pelota.z) * 1.6 + pelota.x * 0.035, -2.4, 2.4), 0, z)


## Decide a dónde manda las manos.
## `real`: por dónde pasa la pelota. `t`: cuándo. `recto`: por dónde pasaría sin efecto.
static func responder(datos: Dictionary, base: Vector3, real: Vector3, recto: Vector3, t: float, azar: RandomNumberGenerator) -> Dictionary:
	var hombro := Vector3(base.x, 1.05, base.z)
	var creo: Vector3 = recto.lerp(real, datos.lectura)
	creo += Vector3(azar.randfn(0.0, 0.6), azar.randfn(0.0, 0.35), 0) * float(datos.error)
	creo.y = clampf(creo.y, 0.12, 2.7)
	creo.z = base.z
	var va := creo - hombro
	var reaccion: float = datos.reaccion - 0.075 * repetidos(datos.get("memoria", []), real)
	var puede: float = minf(datos.alcance + (0.25 if reaccion < datos.reaccion else 0.0), 0.35 + datos.velocidad * maxf(0.0, t - reaccion))
	var mano := hombro + va.limit_length(puede)
	var cerca := Geometry3D.get_closest_point_to_segment(real, hombro, mano)
	var cuerpo := Geometry3D.get_closest_point_to_segment(real, Vector3(base.x, 0.2, base.z), hombro)
	var dist_mano := real.distance_to(mano)
	var ataja := dist_mano < 0.36 or real.distance_to(cerca) < 0.27 or real.distance_to(cuerpo) < 0.3
	return {mano = mano, ataja = ataja, dist = dist_mano}


## Cuántos de los últimos tres tiros fueron al mismo lugar: si repetís, te adivina.
static func repetidos(memoria: Array, real: Vector3) -> int:
	var n := 0
	for m: Vector3 in memoria.slice(-3):
		if Vector2(m.x - real.x, (m.y - real.y) * 0.6).length() < 1.1:
			n += 1
	return n
