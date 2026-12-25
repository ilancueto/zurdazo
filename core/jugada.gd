class_name Jugada
## Resuelve cada acción entera antes de mostrarla: remate, pase o conducción.

const IMPULSO := 0.45 ## segundos de carrera antes de tocar la pelota


static func velocidad_tiro(potencia: float, at: Dictionary) -> float:
	return lerpf(15.0, 25.0 + 0.085 * at.potencia, potencia)


## Remate. `rivales`: Array de {pos: Vector3, salta: bool}.
static func remate(pelota: Vector3, destino: Vector3, trazo: Dictionary, at: Dictionary, arquero: Dictionary, base: Vector3, rivales: Array, azar: RandomNumberGenerator) -> Dictionary:
	var rapidez := velocidad_tiro(trazo.potencia, at)
	# Pegarle con todo levanta la pelota; la precisión lo controla.
	var exceso: float = maxf(0.0, trazo.potencia - 0.8) / 0.2
	destino.y += exceso * lerpf(0.55, 0.0, clampf(at.precision / 90.0, 0.0, 1.0))
	var tiempo := pelota.distance_to(destino) / rapidez * 1.08
	var giro := Vector3(0, trazo.curva * lerpf(38.0, 92.0, at.efecto / 99.0), 0)
	var v := Vuelo.apuntar(pelota, destino, giro, tiempo)
	return _volar(pelota, v, giro, arquero, base, rivales, azar)


static func _cruce(p: Vector3, v: Vector3, giro: Vector3, z: float) -> Array:
	var t := 0.0
	for i in 480:
		var s := Vuelo.paso(p, v, giro)
		p = s[0]
		v = s[1]
		if p.y < Vuelo.RADIO:
			p.y = Vuelo.RADIO
			v = Vuelo.pique(v)
		t += Vuelo.PASO
		if p.z <= z:
			return [p, t]
	return []


static func _volar(p: Vector3, v: Vector3, giro: Vector3, arquero: Dictionary, base: Vector3, rivales: Array, azar: RandomNumberGenerator) -> Dictionary:
	var camino := PackedVector3Array([p])
	var out := {
		camino = camino, resultado = "", palo = -1.0, red = -1.0, golpe_red = Vector3.ZERO,
		mano = Vector3(base.x, 1.05, base.z), t_mano = 99.0, atajo = false, agarra = false,
		bloqueo = -1, t_bloqueo = -1.0, t_final = 0.0, cruce = Vector3.ZERO,
	}
	var real := _cruce(p, v, giro, base.z)
	var plan := {ataja = false, dist = 9.0}
	if not real.is_empty():
		var recto := _cruce(p, v, Vector3.ZERO, base.z)
		var sin_efecto: Vector3 = recto[0] if not recto.is_empty() else real[0]
		plan = Arquero.responder(arquero, base, real[0], sin_efecto, real[1], azar)
		out.mano = plan.mano
		out.t_mano = real[1]
		out.cruce = real[0]
	var t := 0.0
	var adentro := false
	var libre := true ## nadie la tocó todavía
	var pegado := false
	for i in 540:
		var antes := p
		if pegado:
			camino.append(p)
			t += Vuelo.PASO
			if t > out.t_final + 1.2:
				break
			continue
		var s := Vuelo.paso(p, v, giro)
		p = s[0]
		v = s[1]
		t += Vuelo.PASO
		if p.y < Vuelo.RADIO:
			p.y = Vuelo.RADIO
			v = Vuelo.pique(v)
			giro *= 0.7
		if libre and out.resultado == "":
			for j in rivales.size():
				var r: Dictionary = rivales[j]
				var q: Vector3 = r.pos
				if antes.z > q.z and p.z <= q.z:
					var alto: float = 1.8 + (0.3 if r.get("salta", false) else 0.0)
					var piso: float = 0.3 if r.get("salta", false) else -1.0
					if absf(p.x - q.x) < 0.36 and p.y < alto and p.y > piso:
						out.bloqueo = j
						out.t_bloqueo = t
						out.resultado = "bloqueado"
						out.t_final = t
						v = Vector3(azar.randf_range(-5, 5), azar.randf_range(1, 4), absf(v.z) * 0.3)
						giro = Vector3.ZERO
						libre = false
						break
		if libre and plan.ataja and antes.z > base.z and p.z <= base.z:
			libre = false
			out.atajo = true
			out.resultado = "atajada"
			out.t_final = t
			giro = Vector3.ZERO
			if plan.dist < 0.24 and v.length() < 22.0:
				out.agarra = true
				pegado = true
			else:
				var afuera := signf(p.x - base.x) if absf(p.x - base.x) > 0.1 else 1.0
				v = Vector3(afuera * azar.randf_range(4, 8), azar.randf_range(1.5, 4), absf(v.z) * azar.randf_range(0.12, 0.3))
		if not adentro:
			var golpe := Vuelo.palos(p, v)
			p = golpe[0]
			v = golpe[1]
			if golpe[2]:
				giro *= 0.3
				if out.palo < 0.0:
					out.palo = t
			if p.z < -Vuelo.RADIO and antes.z >= -Vuelo.RADIO:
				if Vuelo.en_arco(p) and libre:
					adentro = true
					out.resultado = "gol"
					out.t_final = t
				elif out.resultado == "":
					out.resultado = "palo" if out.palo >= 0.0 else "afuera"
					out.t_final = t
		else:
			var malla := Vuelo.red(p, v)
			p = malla[0]
			v = malla[1]
			if malla[2]:
				giro = Vector3.ZERO
				if out.red < 0.0:
					out.red = t
					out.golpe_red = p
		camino.append(p)
		if out.resultado == "" and out.palo >= 0.0 and t > out.palo + 0.9:
			out.resultado = "palo"
			out.t_final = t
		if out.resultado != "" and t > out.t_final + 1.6:
			break
	if out.resultado == "":
		out.resultado = "palo" if out.palo >= 0.0 else "afuera"
		out.t_final = t
	out.camino = camino
	return out


## Pase por abajo, con comba. Devuelve camino, y quién corta (-1 si llega).
static func pase(pelota: Vector3, destino: Vector3, trazo: Dictionary, at: Dictionary, rivales: Array, reaccion: float) -> Dictionary:
	var recta := destino - pelota
	recta.y = 0
	var largo := maxf(0.5, recta.length())
	var lado := Vector3(-recta.z, 0, recta.x) / largo
	var control: Vector3 = pelota.lerp(destino, 0.5) + lado * float(trazo.curva) * largo * 0.42
	var rapidez: float = lerpf(9.0, 13.0 + 0.06 * at.pase, trazo.potencia)
	var tiempo := largo * (1.0 + 0.25 * absf(trazo.curva)) / rapidez + 0.12
	var camino := PackedVector3Array()
	var corta := -1
	var pasos := ceili(tiempo / Vuelo.PASO)
	for i in pasos + 1:
		var u := float(i) / pasos
		u = 1.0 - pow(1.0 - u, 1.25)
		var p: Vector3 = pelota.lerp(control, u).lerp(control.lerp(destino, u), u)
		p.y = Vuelo.RADIO
		camino.append(p)
		var t := i * Vuelo.PASO
		for j in rivales.size():
			var puede := 0.42 + minf(1.15, 3.4 * maxf(0.0, t - reaccion))
			var q: Vector3 = rivales[j].pos
			if Vector2(q.x - p.x, q.z - p.z).length() < puede and u > 0.06 and u < 0.97:
				corta = j
				break
		if corta >= 0:
			break
	return {camino = camino, corta = corta, t_final = (camino.size() - 1) * Vuelo.PASO, resultado = "pase" if corta < 0 else "cortado"}


## Conducir la pelota hasta un punto. Un rival la roba si queda muy cerca del camino.
static func conducir(pelota: Vector3, destino: Vector3, at: Dictionary, rivales: Array) -> Dictionary:
	var largo := pelota.distance_to(destino)
	var tiempo := largo / 6.2 + 0.15
	var pasos := ceili(tiempo / Vuelo.PASO)
	var camino := PackedVector3Array()
	var corta := -1
	var margen := lerpf(1.25, 0.62, clampf(at.gambeta / 99.0, 0.0, 1.0))
	for i in pasos + 1:
		var u := float(i) / pasos
		var p := pelota.lerp(destino, u)
		p.y = Vuelo.RADIO
		camino.append(p)
		for j in rivales.size():
			var q: Vector3 = rivales[j].pos
			if Vector2(q.x - p.x, q.z - p.z).length() < margen:
				corta = j
		if corta >= 0:
			break
	return {camino = camino, corta = corta, t_final = (camino.size() - 1) * Vuelo.PASO, resultado = "conduce" if corta < 0 else "robada"}


static func alcance_conduccion(at: Dictionary) -> float:
	return lerpf(5.0, 9.0, clampf(at.gambeta / 99.0, 0.0, 1.0))


# --- Situaciones ---

static func situacion(tipo: String, dificultad: float, azar: RandomNumberGenerator) -> Dictionary:
	var s := {tipo = tipo, dificultad = dificultad, amigos = [], rivales = [], sale = 0.7, arquero = Arquero.nivel(dificultad)}
	match tipo:
		"penal":
			s.pelota = Vector3(0, Vuelo.RADIO, 11)
			s.sale = 0.15
			# Se juega a un lado: a veces adivina, a veces no.
			var a: Dictionary = s.arquero
			a.reaccion = lerpf(0.24, 0.12, dificultad)
			a.lectura = 1.0
			a.error = lerpf(1.9, 1.2, dificultad)
		"libre":
			var x := azar.randf_range(-11, 11)
			s.pelota = Vector3(x, Vuelo.RADIO, azar.randf_range(18, 25))
			s.rivales = barrera(s.pelota, 3 + roundi(dificultad * 2.0))
		"mano":
			s.pelota = Vector3(azar.randf_range(-6, 6), Vuelo.RADIO, azar.randf_range(12, 17))
			s.sale = 3.4
			s.rivales = [{pos = Vector3(s.pelota.x + azar.randf_range(-3, 3), 0, s.pelota.z + 3.0)}]
		"practica":
			s.pelota = Vector3(azar.randf_range(-9, 9), Vuelo.RADIO, azar.randf_range(11, 17.0 + 8.0 * dificultad))
		_:
			_jugada(s, dificultad, azar)
	return s


static func barrera(pelota: Vector3, cantidad: int) -> Array:
	var hacia := (Vector3(signf(pelota.x) * 1.8, 0, 0) - Vector3(pelota.x, 0, pelota.z)).normalized()
	var centro := Vector3(pelota.x, 0, pelota.z) + hacia * 9.15
	var lado := Vector3(-hacia.z, 0, hacia.x)
	var out := []
	for i in cantidad:
		out.append({pos = centro + lado * (i - (cantidad - 1) * 0.5) * 0.56, salta = true, barrera = true})
	return out


static func _jugada(s: Dictionary, dificultad: float, azar: RandomNumberGenerator) -> void:
	var x := azar.randf_range(-13, 13)
	var z := azar.randf_range(19, 28)
	s.pelota = Vector3(x, Vuelo.RADIO, z)
	var cuantos := 2 + int(azar.randf() < 0.55)
	for i in cuantos:
		for intento in 30:
			var p := Vector3(clampf(azar.randf_range(-15, 15), -18, 18), 0, azar.randf_range(8, z - 2.0))
			if _lejos(p, s.amigos, 5.0) and p.distance_to(s.pelota) > 6.0:
				s.amigos.append(p)
				break
	var marcas := 2 + roundi(dificultad * 2.0 + azar.randf() * 0.8)
	for i in marcas:
		var p: Vector3
		if i == 0:
			# Uno siempre entre la pelota y el arco, a un costado de la línea.
			p = Vector3(x, 0, z).lerp(Vector3.ZERO, 0.32) + Vector3(azar.randf_range(-1.6, 1.6), 0, 0)
		elif i <= s.amigos.size():
			var a: Vector3 = s.amigos[i - 1]
			p = a + (Vector3.ZERO - a).normalized() * azar.randf_range(1.7, 2.8) + Vector3(azar.randf_range(-1.2, 1.2), 0, 0)
		else:
			p = Vector3(azar.randf_range(-7, 7), 0, azar.randf_range(7, 14))
		s.rivales.append({pos = p})


static func _lejos(p: Vector3, otros: Array, minimo: float) -> bool:
	for o: Vector3 in otros:
		if o.distance_to(p) < minimo:
			return false
	return true


## Después de un pase o una conducción, todos se mueven.
static func reacomodar(pelota: Vector3, amigos: Array, rivales: Array, dueno: int, dificultad: float, azar: RandomNumberGenerator) -> void:
	var cerca := -1
	var menor := 99.0
	for j in rivales.size():
		var d: float = rivales[j].pos.distance_to(Vector3(pelota.x, 0, pelota.z))
		if d < menor:
			menor = d
			cerca = j
	for j in rivales.size():
		var q: Vector3 = rivales[j].pos
		if j == cerca:
			var meta := Vector3(pelota.x, 0, pelota.z).move_toward(Vector3.ZERO, 1.9)
			q = q.move_toward(meta, lerpf(2.0, 3.6, dificultad))
		else:
			q = q.move_toward(Vector3(pelota.x * 0.3, 0, maxf(4.0, pelota.z - 8.0)), 1.1)
		for otro in j:
			var o: Vector3 = rivales[otro].pos
			if o.distance_to(q) < 0.9:
				q.x += 1.0 if q.x >= o.x else -1.0
		rivales[j].pos = q
	for i in amigos.size():
		if i == dueno:
			continue
		var a: Vector3 = amigos[i]
		a += Vector3(azar.randf_range(-1.8, 1.8), 0, -azar.randf_range(0.6, 2.6))
		a.z = maxf(a.z, 6.0)
		a.x = clampf(a.x, -20, 20)
		amigos[i] = a


static func presion(pelota: Vector3, rivales: Array) -> float:
	var menor := 99.0
	for r in rivales:
		menor = minf(menor, r.pos.distance_to(Vector3(pelota.x, 0, pelota.z)))
	return menor
