class_name Jugada
## Resuelve cada acción entera antes de mostrarla: remate, pase o conducción.

const IMPULSO := 0.45 ## segundos de carrera antes de tocar la pelota


## De lejos nadie la acaricia: el piso de velocidad sube con la distancia, para que ningún remate quede flotando.
static func velocidad_tiro(potencia: float, at: Dictionary, largo := 16.0) -> float:
	return lerpf(lerpf(17.0, 23.5, clampf((largo - 12.0) / 12.0, 0.0, 1.0)), 26.0 + 0.1 * at.potencia, potencia)


## Arma el tiro que quiso el trazo, todavía sin errores de ejecución.
static func lanzar(pelota: Vector3, destino: Vector3, trazo: Dictionary, at: Dictionary) -> Vuelo.Bola:
	var potencia: float = trazo.potencia
	var curva: float = trazo.curva
	# Pegarle con todo levanta la pelota; la precisión lo controla.
	destino.y += maxf(0.0, potencia - 0.8) / 0.2 * lerpf(0.55, 0.0, clampf(at.precision / 90.0, 0.0, 1.0))
	var dir := Vector3(destino.x - pelota.x, 0, destino.z - pelota.z).normalized()
	var derecha := dir.cross(Vector3.UP)
	# Suave: con la cara interna, algo de giro hacia atrás. Fuerte y con comba: también cae.
	var atras := lerpf(24.0, 4.0, smoothstep(0.2, 0.7, potencia)) - 34.0 * absf(curva) * smoothstep(0.3, 0.8, potencia)
	var giro := Vector3.UP * curva * lerpf(34.0, 82.0, at.efecto / 99.0) + derecha * atras
	return Vuelo.Bola.new(pelota, Vuelo.apuntar(pelota, destino, velocidad_tiro(potencia, at, pelota.distance_to(destino)), giro), giro)


## Remate. `rivales`: Array de {pos: Vector3, salta: bool}.
static func remate(pelota: Vector3, destino: Vector3, trazo: Dictionary, at: Dictionary, arquero: Dictionary, base: Vector3, rivales: Array, azar: RandomNumberGenerator) -> Dictionary:
	# El pie falla en ángulo: el mismo error se abre más cuanto más lejos y más fuerte.
	var dedo := lerpf(0.52, 0.09, clampf(at.precision / 95.0, 0.0, 1.0)) * (0.35 + 0.8 * float(trazo.potencia)) * clampf(pelota.distance_to(destino) / 16.0, 0.7, 2.0)
	var hacia := destino + Vector3(azar.randfn(0, dedo), azar.randfn(0, dedo * 0.6), 0)
	hacia.y = maxf(Vuelo.RADIO, hacia.y)
	var b := lanzar(pelota, hacia, trazo, at)
	if absf(trazo.curva) < 0.15 and trazo.potencia > 0.65:
		# Seco y sin giro: la pelota "baila".
		b.baila = 4.5 * smoothstep(0.65, 1.0, trazo.potencia)
		b.fase = azar.randf() * TAU
		b.w *= 0.4
	return _volar(b, arquero, base, rivales, azar)


## Por dónde y cuándo cruza el plano `z`. [] si no llega.
static func _cruce(desde: Vuelo.Bola, z: float) -> Array:
	var b := desde.copia()
	for i in 480:
		var antes := b.p
		Vuelo.paso(b)
		if b.p.z <= z:
			var u := clampf((antes.z - z) / maxf(0.0001, antes.z - b.p.z), 0.0, 1.0)
			return [antes.lerp(b.p, u), (i + u) * Vuelo.PASO]
	return []


static func _plan(out: Dictionary, b: Vuelo.Bola, t: float, arquero: Dictionary, base: Vector3, azar: RandomNumberGenerator) -> Dictionary:
	var real := _cruce(b, base.z)
	if real.is_empty():
		return {ataja = false, dist = 9.0}
	var liso := b.copia()
	liso.w = Vector3.ZERO
	liso.baila = 0.0
	var recto := _cruce(liso, base.z)
	var plan := Arquero.responder(arquero, base, real[0], recto[0] if not recto.is_empty() else real[0], real[1], azar)
	out.mano = plan.mano
	out.paso = plan.paso
	out.t_reaccion = t + plan.reaccion
	out.t_salto = t + plan.t_salto
	out.t_mano = t + real[1]
	out.cruce = real[0]
	# Muy afuera: el arquero la deja ir.
	out.sigue = not plan.ataja and (absf(real[0].x) > 4.5 or real[0].y > 3.2)
	return plan


static func _volar(b: Vuelo.Bola, arquero: Dictionary, base: Vector3, rivales: Array, azar: RandomNumberGenerator) -> Dictionary:
	var camino := PackedVector3Array([b.p])
	var giros := PackedVector4Array([_v4(b.q)])
	var malla := PackedVector3Array([Vector3.ZERO])
	var out := {
		resultado = "", palo = -1.0, red = -1.0, rapidez = b.v.length(),
		mano = Vector3(base.x, 1.05, base.z), t_mano = 99.0, paso = base, t_reaccion = 99.0, t_salto = 99.0, sigue = false, atajo = false, agarra = false,
		bloqueo = -1, t_bloqueo = -1.0, t_final = 0.0, cruce = Vector3.ZERO, piques = [],
	}
	var plan := _plan(out, b, 0.0, arquero, base, azar)
	var t := 0.0
	var adentro := false
	var libre := true ## el arquero todavía no la tocó
	for i in 600:
		if out.agarra:
			camino.append(b.p)
			giros.append(giros[-1])
			malla.append(Vector3.ZERO)
			t += Vuelo.PASO
			if t > out.t_final + 1.2:
				break
			continue
		var antes := b.p
		var golpe := Vuelo.paso(b)
		t += Vuelo.PASO
		if golpe > 1.2:
			out.piques.append([t, golpe])
		if libre and out.bloqueo < 0:
			for j in rivales.size():
				var r: Dictionary = rivales[j]
				var salta: float = salto(t) if r.get("barrera", false) else 0.0
				# El que no está en la barrera estira la pierna: tapa más ancho por abajo, si le da el tiempo.
				var pierna: float = 0.0 if r.get("barrera", false) or b.p.y > 0.8 else clampf((t - 0.12) * 1.5, 0.0, 0.5)
				if Vuelo.cuerpo(b, r.pos + Vector3(0, salta, 0), 1.78, 0.0, 0.24 + pierna):
					out.bloqueo = j
					out.t_bloqueo = t
					b.baila = 0.0
					if b.v.z > -4.0:
						out.resultado = "bloqueado"
						out.t_final = t
					else:
						# Desvío: sigue hacia el arco y el arquero tiene que corregir.
						plan = _plan(out, b, t, arquero, base, azar)
					break
		if libre and plan.ataja and antes.z > base.z and b.p.z <= base.z:
			libre = false
			out.atajo = true
			if out.resultado == "":
				out.resultado = "atajada"
				out.t_final = t
			b.baila = 0.0
			if plan.dist < 0.24 and b.v.length() < 23.0:
				out.agarra = true
			else:
				# Rebota en las manos: sale según dónde le pegó.
				var fuera := signf(b.p.x - base.x) if absf(b.p.x - base.x) > 0.1 else (1.0 if azar.randf() < 0.5 else -1.0)
				var n: Vector3 = ((b.p - out.mano) * 1.5 + Vector3(fuera * 0.35, 0.18, 0.6)).normalized()
				Vuelo.contacto(b, n, 0.18, 0.5)
				b.v = b.v.limit_length(13.0)
				b.v.z = maxf(b.v.z, 1.2)
		var estira := Vector3.ZERO
		if not adentro:
			if Vuelo.palos(b) and out.palo < 0.0:
				out.palo = t
			if b.p.z < -Vuelo.RADIO and antes.z >= -Vuelo.RADIO:
				if Vuelo.en_arco(b.p) and out.resultado == "":
					adentro = true
					out.resultado = "gol"
					out.t_final = t
				elif out.resultado == "":
					out.resultado = "palo" if out.palo >= 0.0 else "afuera"
					out.t_final = t
		else:
			estira = Vuelo.red(b)
			if estira != Vector3.ZERO and out.red < 0.0:
				out.red = t
		camino.append(b.p)
		giros.append(_v4(b.q))
		malla.append(estira)
		if out.resultado == "" and ((out.palo >= 0.0 and t > out.palo + 0.9) or (out.bloqueo >= 0 and t > out.t_bloqueo + 1.4)):
			out.resultado = "palo" if out.palo >= 0.0 else "bloqueado"
			out.t_final = t
		if out.resultado != "" and t > out.t_final + 2.2:
			break
	if out.resultado == "":
		out.resultado = "palo" if out.palo >= 0.0 else ("bloqueado" if out.bloqueo >= 0 else "afuera")
		out.t_final = t
	out.camino = camino
	out.giros = giros
	out.malla = malla
	return out


static func _v4(q: Quaternion) -> Vector4:
	return Vector4(q.x, q.y, q.z, q.w)


## Altura del salto de la barrera a los `t` segundos del remate.
static func salto(t: float) -> float:
	var s := clampf((t - 0.08) / 0.62, 0.0, 1.0)
	return 4.0 * s * (1.0 - s) * 0.42


## Los pases largos o dibujados muy rápido van por arriba.
static func es_alto(largo: float, potencia: float) -> bool:
	return largo > 21.0 or (largo > 11.0 and potencia > 0.72)


## Pase: por abajo rueda de verdad; por arriba pasa sobre los rivales. Devuelve quién corta (-1 si llega).
static func pase(pelota: Vector3, destino: Vector3, trazo: Dictionary, at: Dictionary, rivales: Array, reaccion: float) -> Dictionary:
	var recta := Vector3(destino.x - pelota.x, 0, destino.z - pelota.z)
	var largo := maxf(0.6, recta.length())
	var dir := recta.normalized()
	var alto := es_alto(largo, trazo.potencia)
	var derecha := dir.cross(Vector3.UP)
	var giro := Vector3.UP * float(trazo.curva) * 80.0 + derecha * (30.0 if alto else 0.0)
	var alza := lerpf(0.74, 0.44, clampf((largo - 11.0) / 20.0, 0.0, 1.0)) if alto else 0.0
	# Al pie y a buena velocidad: llega todavía a 25-50 km/h.
	var llega: float = lerpf(7.0, 11.0 + 0.04 * at.pase, trazo.potencia)
	# Tiro de prueba: corrige rumbo y fuerza hasta llegar justo.
	var rapidez := sqrt(largo * G_PASE / sin(2.0 * alza)) if alto else sqrt(llega * llega + 2.0 * 2.2 * largo)
	var desvio := 0.0
	var b: Vuelo.Bola
	var pasos := 0
	for intento in 14:
		b = _pelota_pase(pelota, dir, desvio, alza, rapidez, giro)
		pasos = 0
		while pasos < 600 and (b.p - pelota).dot(dir) < largo and not (alto and pasos > 12 and b.p.y <= Vuelo.RADIO + 0.01):
			Vuelo.paso(b)
			pasos += 1
		var hecho := (b.p - pelota).dot(dir)
		desvio += (b.p - pelota).dot(derecha) / largo
		if alto:
			rapidez *= clampf(sqrt(largo / maxf(0.5, hecho + b.p.y * 1.2)), 0.8, 1.25)
		elif hecho < largo:
			rapidez *= 1.12
		else:
			rapidez += (llega - b.v.length()) * 0.5
	b = _pelota_pase(pelota, dir, desvio, alza, rapidez, giro)
	var camino := PackedVector3Array([b.p])
	var giros := PackedVector4Array([_v4(b.q)])
	var corta := -1
	for i in pasos:
		Vuelo.paso(b)
		camino.append(b.p)
		giros.append(_v4(b.q))
		var u := (b.p - pelota).dot(dir) / largo
		if b.p.y < 1.95:
			for j in rivales.size():
				var puede := llega_rival(b.t, reaccion)
				var q: Vector3 = rivales[j].pos
				if Vector2(q.x - b.p.x, q.z - b.p.z).length() < puede and u > 0.06 and u < 0.93:
					corta = j
					break
		if corta >= 0:
			break
	return {camino = camino, giros = giros, corta = corta, alto = alto, t_final = (camino.size() - 1) * Vuelo.PASO, resultado = "pase" if corta < 0 else "cortado"}


const G_PASE := 11.5


static func reaccion_rival(dificultad: float) -> float:
	return lerpf(0.38, 0.18, dificultad)


## Cuánto cubre un rival a los `t` segundos: la pierna, y después de reaccionar arranca a correr hacia el cruce.
static func llega_rival(t: float, reaccion: float, tope := 2.6) -> float:
	var s := maxf(0.0, t - reaccion)
	return 0.7 + minf(tope, 4.0 * s * s if s < 0.7 else 1.96 + 5.6 * (s - 0.7))


static func _pelota_pase(pelota: Vector3, dir: Vector3, desvio: float, alza: float, rapidez: float, giro: Vector3) -> Vuelo.Bola:
	# Rotar +Y lleva la dirección hacia la izquierda, que es lo que corrige un desvío a la derecha.
	var d := dir.rotated(Vector3.UP, desvio)
	return Vuelo.Bola.new(pelota, (d * cos(alza) + Vector3.UP * sin(alza)) * rapidez, giro)


## Conducir: el jugador corre y la pelota se adelanta y se frena entre toque y toque.
static func conducir(pelota: Vector3, destino: Vector3, at: Dictionary, rivales: Array) -> Dictionary:
	var largo := pelota.distance_to(destino)
	var dir := (destino - pelota).normalized()
	var tiempo := largo / 6.0 + 0.35
	var toques := maxi(1, roundi(tiempo / 0.44))
	var adelante := lerpf(0.95, 0.5, clampf(at.gambeta / 99.0, 0.0, 1.0))
	var pasos := ceili(tiempo / Vuelo.PASO)
	var camino := PackedVector3Array()
	var corredor := PackedVector3Array()
	var giros := PackedVector4Array()
	var q := Quaternion.IDENTITY
	var corta := -1
	var gambeta := clampf(at.gambeta / 99.0, 0.0, 1.0)
	var margen := lerpf(1.15, 0.6, gambeta)
	for i in pasos + 1:
		var u := float(i) / pasos
		# Arranca y frena suave.
		var s := u - sin(u * TAU) / TAU * 0.55
		var toque := fposmod(u * toques, 1.0) if i < pasos else 0.0
		var gap := adelante * 4.0 * toque * (1.0 - toque)
		var p := pelota + dir * minf(largo, largo * s + gap)
		p.y = Vuelo.RADIO
		corredor.append(Vector3(pelota.x, 0, pelota.z) + dir * (largo * s - 0.45))
		if i > 0:
			var eje := Vector3.UP.cross(p - camino[-1])
			if eje.length() > 0.00001:
				q = (Quaternion(eje.normalized(), eje.length() / Vuelo.RADIO) * q).normalized()
		camino.append(p)
		giros.append(_v4(q))
		for j in rivales.size():
			var r: Vector3 = rivales[j].pos
			if Vector2(r.x - p.x, r.z - p.z).length() < margen + minf(lerpf(1.0, 0.35, gambeta), 1.6 * pow(maxf(0.0, i * Vuelo.PASO - 0.4), 2.0)):
				corta = j
		if corta >= 0:
			break
	return {camino = camino, giros = giros, corredor = corredor, toques = toques, corta = corta, t_final = (camino.size() - 1) * Vuelo.PASO, resultado = "conduce" if corta < 0 else "robada"}


## El primer toque: después de recibir o de correr, la pelota queda adelante, hacia el arco, lista para pegarle.
static func primer_toque(p: Vector3) -> Vector3:
	var q := Vector3(p.x, 0, p.z)
	return q.move_toward(Vector3.ZERO, clampf(q.length() - 7.0, 0.0, 1.5)) + Vector3(0, Vuelo.RADIO, 0)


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
			a.adivina = lerpf(0.36, 0.62, dificultad)
		"libre":
			var x := azar.randf_range(-11, 11)
			s.pelota = Vector3(x, Vuelo.RADIO, azar.randf_range(18, 25))
			s.rivales = barrera(s.pelota, 3 + roundi(dificultad * 2.0))
		"mano":
			s.pelota = Vector3(azar.randf_range(-6, 6), Vuelo.RADIO, azar.randf_range(12, 17))
			s.sale = 3.4
			# Corre de atrás, por el lado donde no tapa la pelota ni al que patea.
			s.rivales = [{pos = Vector3(s.pelota.x - azar.randf_range(2.0, 3.2), 0, s.pelota.z + azar.randf_range(1.6, 2.6))}]
		"practica":
			s.pelota = Vector3(azar.randf_range(-9, 9), Vuelo.RADIO, azar.randf_range(11, 17.0 + 8.0 * dificultad))
		_:
			_jugada(s, dificultad, azar)
	return s


## Entra en una pantalla angosta sin alejar demasiado la cámara.
static func se_ve(p: Vector3, pelota: Vector3) -> bool:
	var a := Vector2(pelota.x, pelota.z).normalized()
	var ojo := Vector2(pelota.x, pelota.z) + a * 6.9
	return absf((Vector2(p.x, p.z) - ojo).angle_to(-a)) < 0.36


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
			if _lejos(p, s.amigos, 5.0) and p.distance_to(s.pelota) > 6.0 and (intento > 24 or se_ve(p, s.pelota)):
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
