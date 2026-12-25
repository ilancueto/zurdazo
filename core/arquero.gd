class_name Arquero
## Arquero por reglas: reacciona, lee el tiro con errores, da pasos si le sobra tiempo y recién al final se tira.


static func nivel(d: float) -> Dictionary:
	d = clampf(d, 0.0, 1.0)
	return {
		reaccion = lerpf(0.29, 0.2, d),
		velocidad = lerpf(5.4, 6.7, d), ## m/s de la estirada
		alcance = lerpf(2.35, 2.92, d), ## lo que cubre una estirada, desde el hombro
		pasos = lerpf(2.3, 3.3, d), ## m/s de costado antes de tirarse
		lectura = lerpf(0.5, 0.86, d),
		error = lerpf(0.55, 0.34, d),
	}


static func lugar(pelota: Vector3, sale := 0.7) -> Vector3:
	var z := minf(sale, pelota.z * 0.4)
	return Vector3(clampf(pelota.x * z / maxf(1.0, pelota.z) * 1.6 + pelota.x * 0.035, -2.4, 2.4), 0, z)


## Decide a dónde manda las manos.
## `real`: por dónde pasa la pelota. `t`: cuándo. `recto`: por dónde pasaría sin efecto.
## Devuelve además desde dónde se tira (`paso`) y cuándo (`t_salto`), para que se vea lo mismo que se calculó.
static func responder(datos: Dictionary, base: Vector3, real: Vector3, recto: Vector3, t: float, azar: RandomNumberGenerator) -> Dictionary:
	var veces := repetidos(datos.get("memoria", []), real)
	var reaccion: float = datos.reaccion - 0.05 * veces
	var tapado: float = datos.get("tapado", 0.0)
	reaccion += tapado
	var creo: Vector3
	if datos.has("adivina"):
		# Penal: elige un palo antes de que salga.
		reaccion = 0.06
		creo = real
		# Con semilla fija (El Camino) también cambia según el tiro: no hay un palo que ande siempre.
		if fposmod(azar.randf() + real.x * 7.3 + real.y * 3.1, 1.0) > float(datos.adivina) + 0.13 * veces:
			var otro := -signf(real.x) if absf(real.x) > 0.7 else (1.0 if azar.randf() < 0.5 else -1.0)
			creo = Vector3(otro * azar.randf_range(1.6, 2.7), azar.randf_range(0.4, 1.5), base.z)
	else:
		# El efecto engaña si viene rápido; con tiempo para mirarla, la termina leyendo. La caída la calcula mejor que la comba.
		var lee := lerpf(minf(1.0, datos.lectura + 0.08 * veces), 1.0, smoothstep(0.6, 1.2, t - tapado * 1.5))
		creo = recto.lerp(real, lee)
		creo.y = lerpf(recto.y, real.y, maxf(lee, 0.85))
	# Lejos del cuerpo y con poco tiempo se equivoca más.
	var lejos := clampf(absf(creo.x - base.x) / 2.4 + absf(creo.y - 1.0) * 0.25, 0.12, 1.0)
	var duda: float = float(datos.error) * lejos * clampf(1.5 - 0.75 * t, 0.3, 1.2)
	creo += Vector3(azar.randfn(0.0, 0.62), azar.randfn(0.0, 0.4), 0) * duda
	creo.y = clampf(creo.y, 0.12, 2.75)
	creo.z = base.z
	var queda := maxf(0.0, t - reaccion)
	var dx := creo.x - base.x
	var vuela: float = datos.alcance / datos.velocidad
	var camina := clampf(absf(dx) - 0.35, 0.0, datos.pasos * maxf(0.0, queda - vuela))
	var paso := Vector3(clampf(base.x + signf(dx) * camina, -3.3, 3.3), 0, base.z)
	var hombro := paso + Vector3(0, 1.05, 0)
	var puede: float = minf(datos.alcance + 0.12 * veces, 0.3 + datos.velocidad * queda)
	var mano := hombro + (creo - hombro).limit_length(puede)
	var cerca := Geometry3D.get_closest_point_to_segment(real, hombro, mano)
	var cuerpo := Geometry3D.get_closest_point_to_segment(real, Vector3(paso.x, 0.2, base.z), hombro)
	var dist_mano := real.distance_to(mano)
	var ataja := dist_mano < 0.36 or real.distance_to(cerca) < 0.3 or real.distance_to(cuerpo) < 0.38
	var salto := clampf(mano.distance_to(hombro) / datos.velocidad, 0.26, 0.56)
	return {mano = mano, ataja = ataja, dist = dist_mano, paso = paso, reaccion = minf(reaccion, t * 0.6), t_salto = maxf(minf(reaccion, t * 0.6), t - salto)}


## Cuántos de los últimos tres tiros fueron al mismo lugar: si repetís, te adivina.
static func repetidos(memoria: Array, real: Vector3) -> int:
	var n := 0
	for m: Vector3 in memoria.slice(-3):
		if Vector2(m.x - real.x, (m.y - real.y) * 0.6).length() < 1.1:
			n += 1
	return n
