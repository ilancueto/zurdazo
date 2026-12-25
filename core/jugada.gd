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


## Contra qué hombre de la barrera iría la pelota, cuándo y cuánto le falta (en metros) para pasarle por arriba.
## Vacío si no hay barrera en el camino.
static func choca_barrera(tiro: Vuelo.Bola, rivales: Array) -> Dictionary:
	var b := tiro.copia()
	var t := 0.0
	for i in 200:
		Vuelo.paso(b, false)
		t += Vuelo.PASO
		var delante := false
		for r: Dictionary in rivales:
			if not r.get("barrera", false):
				continue
			delante = delante or b.p.z > r.pos.z - 0.4
			if Vector2(b.p.x - r.pos.x, b.p.z - r.pos.z).length() < 0.24 + Vuelo.RADIO + 0.05:
				return {t = t, falta = r.pos.y + salto(t) + 1.78 + Vuelo.RADIO - b.p.y}
		if not delante:
			break
	return {}


## ¿El tiro apunta por encima de la barrera? Arriba, y con ellos en el camino.
static func por_arriba(pelota: Vector3, destino: Vector3, trazo: Dictionary, at: Dictionary, rivales: Array) -> bool:
	if destino.y < ARRIBA or not rivales.any(func(r): return r.get("barrera", false)):
		return false
	return not choca_barrera(lanzar(pelota, destino, trazo, at), rivales).is_empty()


const ARRIBA := 1.1 ## desde esta altura el tiro libre busca pasar por encima de la barrera


## Tiro libre por arriba: más lento y con la pelota girando hacia adelante, para que suba y caiga al arco.
static func _colgada(pelota: Vector3, destino: Vector3, trazo: Dictionary, at: Dictionary, rivales: Array, margen: float) -> Vuelo.Bola:
	var b := lanzar(pelota, destino, trazo, at)
	var rapidez := b.v.length()
	var dir := Vector3(destino.x - pelota.x, 0, destino.z - pelota.z).normalized()
	for k in 9:
		var c := choca_barrera(b, rivales)
		if c.is_empty() or c.falta < -margen:
			break
		rapidez = maxf(15.0, rapidez * 0.955)
		var giro := b.w - dir.cross(Vector3.UP) * 7.0
		b = Vuelo.Bola.new(pelota, Vuelo.apuntar(pelota, destino, rapidez, giro), giro)
	return b


const TAPA := 0.1 ## s que pierde el arquero por tener la barrera adelante


## Remate. `rivales`: Array de {pos: Vector3, salta: bool}.
static func remate(pelota: Vector3, destino: Vector3, trazo: Dictionary, at: Dictionary, arquero: Dictionary, base: Vector3, rivales: Array, azar: RandomNumberGenerator) -> Dictionary:
	# El pie falla en ángulo: el mismo error se abre más cuanto más lejos y más fuerte.
	var dedo := lerpf(0.52, 0.09, clampf(at.precision / 95.0, 0.0, 1.0)) * (0.35 + 0.8 * float(trazo.potencia)) * clampf(pelota.distance_to(destino) / 16.0, 0.7, 2.0)
	if pelota.y > 0.3:
		dedo *= 1.15 # de volea es más difícil acomodar el pie
	var hacia := destino + Vector3(azar.randfn(0, dedo), azar.randfn(0, dedo * 0.6), 0)
	hacia.y = maxf(Vuelo.RADIO, hacia.y)
	var picada := es_vaselina(pelota, destino, trazo)
	if picada:
		# Se le va larga o corta: lo que cuenta es el toque, no la fuerza.
		hacia.y = 1.25 + azar.randfn(0, lerpf(0.75, 0.3, clampf(at.precision / 95.0, 0.0, 1.0)))
	var b := vaselina(pelota, hacia, destino.y) if picada else lanzar(pelota, hacia, trazo, at)
	var colgada := false
	if rivales.any(func(r): return r.get("barrera", false)):
		colgada = por_arriba(pelota, destino, trazo, at, rivales)
		if colgada:
			b = _colgada(pelota, hacia, trazo, at, rivales, azar.randfn(0.2, lerpf(0.2, 0.08, clampf(at.precision / 95.0, 0.0, 1.0))))
		# La barrera le tapa la salida: recién la ve cuando aparece por arriba o por el costado.
		arquero = arquero.duplicate()
		var c := choca_barrera(b, rivales)
		arquero.tapado = TAPA if c.is_empty() else maxf(TAPA, c.t - 0.02)
	if absf(trazo.curva) < 0.15 and trazo.potencia > 0.65 and not colgada:
		# Seco y sin giro: la pelota "baila".
		b.baila = 4.5 * smoothstep(0.65, 1.0, trazo.potencia)
		b.fase = azar.randf() * TAU
		b.w *= 0.4
	if picada:
		base = _retrocede(b, base, float(arquero.velocidad))
	var out := volar(b, arquero, base, rivales, azar)
	out.vaselina = picada
	return out


const SUAVE := 0.42 ## hasta esta potencia el trazo es un toque

## Despacio y por arriba del travesaño: no es un tiro alto, es una vaselina.
static func es_vaselina(pelota: Vector3, destino: Vector3, trazo: Dictionary) -> bool:
	var largo := pelota.distance_to(destino)
	return trazo.potencia < SUAVE and destino.y > 2.95 and pelota.y < 0.3 and largo > 6.0 and largo < 27.0


## Pica la pelota para que pase por arriba del arquero y caiga en `destino`. Cuanto más arriba el trazo (`alto`), más sube.
static func vaselina(pelota: Vector3, destino: Vector3, alto: float) -> Vuelo.Bola:
	var va := (destino - pelota) * Vector3(1, 0, 1)
	var largo := va.length()
	var dir := va / largo
	var alza := lerpf(0.72, 0.95, clampf((alto - 2.95) / 3.0, 0.0, 1.0))
	var giro := dir.cross(Vector3.UP) * 14.0
	var a := 5.0
	var b := 32.0
	for i in 18:
		var m := (a + b) / 2.0
		var x := Vuelo.Bola.new(pelota, (dir * cos(alza) + Vector3.UP * sin(alza)) * m, giro)
		while (x.p - pelota).dot(dir) < largo and x.p.y > -3.0:
			Vuelo.paso(x, false)
		if x.p.y < destino.y:
			a = m
		else:
			b = m
	return Vuelo.Bola.new(pelota, (dir * cos(alza) + Vector3.UP * sin(alza)) * b, giro)


## Una pelota picada tarda: el arquero corre para atrás hasta donde la pueda alcanzar, si le da el tiempo.
static func _retrocede(b: Vuelo.Bola, base: Vector3, agil: float) -> Vector3:
	var va := remap(agil, 5.4, 6.7, 1.7, 2.6) # m/s de espaldas al arco
	for k in 24:
		var z := lerpf(base.z, minf(0.25, base.z), k / 23.0)
		var c := cruce(b, z)
		if c.is_empty():
			break
		if (base.z - z) / va > c[1] - 0.5:
			return Vector3(base.x, 0, minf(base.z, z + 0.15)) # hasta acá llegó
		if c[0].y < 2.35:
			return Vector3(base.x * z / maxf(0.3, base.z), 0, z)
	return Vector3(base.x, 0, minf(0.25, base.z))


## La segunda pelota: si quedó viva después de la atajada, el palo o el bloqueo, quién de los tuyos llega antes que ellos.
## Sale de la misma simulación del tiro y de dónde estaba parado cada uno: no depende de cómo se dibujó.
## Devuelve {} o {a, t, p, toque}: quién, en qué segundo del vuelo, dónde, y cuándo la dieron.
static func rebote(acc: Dictionary, amigos: Array, dueno: int, rivales: Array) -> Dictionary:
	if acc.agarra or not acc.resultado in ["atajada", "palo", "bloqueado"]:
		return {}
	var toque: float = acc.t_final
	if acc.resultado == "palo":
		toque = acc.palo
	elif acc.resultado == "bloqueado":
		toque = acc.t_bloqueo
	var desde: Vector3 = acc.camino[0] * Vector3(1, 0, 1)
	var va: Vector3 = (acc.camino[mini(8, acc.camino.size() - 1)] - acc.camino[0]) * Vector3(1, 0, 1)
	var tumbado: bool = acc.t_mano < 50.0
	var guante: Vector3 = (acc.mano if tumbado else acc.paso) * Vector3(1, 0, 1)
	var k := int((toque + 0.4) / Vuelo.PASO)
	while k < acc.camino.size():
		var t: float = k * Vuelo.PASO
		if t > toque + 1.95:
			break
		var p: Vector3 = acc.camino[k]
		var q := p * Vector3(1, 0, 1)
		k += 6
		if q.z < 0.6 or q.z > 18.0 or absf(q.x) > 14.0:
			return {} # se fue
		if p.y > 0.75 or p.distance_to(acc.camino[maxi(0, k - 12)]) / (6.0 * Vuelo.PASO) > 11.0:
			continue
		if t < toque + 1.0 and q.distance_to(guante) < (1.5 if tumbado else 2.6):
			return {} # el arquero se le tira encima
		var mejor := -1
		var menor := 99.0
		for i in amigos.size():
			# El que pateó sigue de largo; los otros ya venían corriendo al arco.
			var ahi: Vector3 = desde + va.normalized() * 1.6 if i == dueno else amigos[i] + (Vector3(amigos[i].x * 0.35, 0, 0) - amigos[i]).normalized() * 1.2
			var llega: float = toque + 0.3 + maxf(0.0, ahi.distance_to(q) - 0.7) / 6.2
			if llega < menor:
				menor = llega
				mejor = i
		var ellos := 99.0
		for r: Dictionary in rivales:
			if not r.get("fuera", false):
				ellos = minf(ellos, toque + (0.7 if r.get("barrera", false) else 0.34) + maxf(0.0, (r.pos as Vector3).distance_to(q) - 0.8) / 5.8)
		if ellos <= t and ellos <= menor:
			return {} # la sacan ellos
		if menor <= t:
			return {a = mejor, t = t, p = p, toque = toque}
	return {}


## Dónde quedan los rivales cuando la pelota suelta la agarra uno tuyo en `p`, `seg` segundos después del toque.
static func tras_rebote(p: Vector3, rivales: Array, seg: float) -> void:
	for r: Dictionary in rivales:
		r.barrera = false
		if r.get("fuera", false):
			continue
		var va: Vector3 = (p - r.pos) * Vector3(1, 0, 1)
		var falta := maxf(0.0, va.length() - 1.7)
		r.pos += va.normalized() * minf(falta, 4.4 * maxf(0.0, seg - 0.45))


## El arquero que ya se jugó en el primer tiro: tarda más, llega menos y está donde cayó.
static func arquero_caido(arquero: Dictionary, acc: Dictionary, base: Vector3) -> Dictionary:
	var a := arquero.duplicate()
	a.erase("adivina")
	a.erase("tapado")
	if acc.t_mano > 50.0:
		return {arquero = a, base = base}
	a.reaccion += 0.07
	a.alcance *= 0.9
	a.pasos *= 0.55
	return {arquero = a, base = Vector3(clampf(lerpf(acc.paso.x, acc.mano.x, 0.55), -2.7, 2.7), 0, base.z)}


## De lejos el arco es más chico que el dedo: apuntar al palo o al ángulo, o errarle por poco, vale como apuntar adentro.
## La ayuda crece con la distancia; de cerca hay que afinar, y lo que va claramente afuera sigue afuera.
static func afinar(destino: Vector3, lejos: float) -> Vector3:
	var k := smoothstep(9.0, 20.0, lejos)
	var x := absf(destino.x)
	if x > 3.66 + 0.75 * k or destino.y > 2.44 + 0.7 * k:
		return destino
	return Vector3(signf(destino.x) * minf(x, lerpf(x, 3.2, k)), minf(destino.y, lerpf(destino.y, 2.05, k)), destino.z)


## Por dónde y cuándo cruza el plano `z`. [] si no llega.
static func cruce(desde: Vuelo.Bola, z: float) -> Array:
	var b := desde.copia()
	for i in 480:
		var antes := b.p
		Vuelo.paso(b)
		if b.p.z <= z:
			var u := clampf((antes.z - z) / maxf(0.0001, antes.z - b.p.z), 0.0, 1.0)
			return [antes.lerp(b.p, u), (i + u) * Vuelo.PASO]
	return []


static func _plan(out: Dictionary, b: Vuelo.Bola, t: float, arquero: Dictionary, base: Vector3, azar: RandomNumberGenerator) -> Dictionary:
	var real := cruce(b, base.z)
	if real.is_empty() or arquero.has("nadie"):
		return {ataja = false, dist = 9.0}
	if arquero.has("plan"):
		# La estirada ya está decidida: la dibujó el que juega.
		var p: Dictionary = arquero.plan
		for k in ["mano", "paso", "t_salto", "t_mano"]:
			out[k] = p[k]
		out.t_reaccion = p.reaccion
		out.cruce = real[0]
		return p
	var liso := b.copia()
	liso.w = Vector3.ZERO
	liso.baila = 0.0
	var recto := cruce(liso, base.z)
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


static func volar(b: Vuelo.Bola, arquero: Dictionary, base: Vector3, rivales: Array, azar: RandomNumberGenerator) -> Dictionary:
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


## Pase: por abajo rueda de verdad; por arriba pasa sobre los rivales. Devuelve quién corta (-1 si llega, -2 si se va larga).
## Con `receptor` es una carrera: la pelota sigue hasta que alguno la alcanza.
static func pase(pelota: Vector3, destino: Vector3, trazo: Dictionary, at: Dictionary, rivales: Array, reaccion: float, receptor := Vector3.INF) -> Dictionary:
	var recta := Vector3(destino.x - pelota.x, 0, destino.z - pelota.z)
	var largo := maxf(0.6, recta.length())
	var dir := recta.normalized()
	var alto := es_alto(largo, trazo.potencia)
	var derecha := dir.cross(Vector3.UP)
	var giro := Vector3.UP * float(trazo.curva) * 80.0 + derecha * (30.0 if alto else 0.0)
	var alza := lerpf(0.74, 0.44, clampf((largo - 11.0) / 20.0, 0.0, 1.0)) if alto else 0.0
	# Al pie y a buena velocidad: llega todavía a 25-50 km/h.
	var llega: float = lerpf(7.0, 11.0 + 0.04 * at.pase, trazo.potencia)
	var necesita := 0.0
	if receptor != Vector3.INF:
		necesita = tarda_amigo(Vector2(receptor.x - destino.x, receptor.z - destino.z).length())
	var tiro := {}
	for freno: float in [1.0, 0.75, 0.55, 0.38]:
		# Al espacio se le baja la fuerza para que el compañero la alcance.
		tiro = _apuntar_pase(pelota, dir, derecha, largo, alto, alza, llega * freno, giro)
		if alto or tiro.pasos * Vuelo.PASO >= necesita:
			break
	var b := _pelota_pase(pelota, dir, tiro.desvio, alza, tiro.rapidez, giro)
	var camino := PackedVector3Array([b.p])
	var giros := PackedVector4Array([_v4(b.q)])
	var corta := -1
	var pasos: int = tiro.pasos
	var tope := pasos if receptor == Vector3.INF else pasos + 300
	var i := 0
	while i < tope:
		i += 1
		Vuelo.paso(b)
		camino.append(b.p)
		giros.append(_v4(b.q))
		var u := (b.p - pelota).dot(dir) / largo
		if b.p.y < 1.95:
			for j in rivales.size():
				if rivales[j].get("fuera", false):
					continue
				var puede := llega_rival(b.t, reaccion, 2.6 if i <= pasos else 6.0)
				var q: Vector3 = rivales[j].pos
				if Vector2(q.x - b.p.x, q.z - b.p.z).length() < puede and u > 0.06 and (u < 0.93 or i > pasos):
					corta = j
					break
		if corta >= 0:
			break
		if receptor != Vector3.INF and i >= pasos * 0.96:
			var falta := Vector2(receptor.x - b.p.x, receptor.z - b.p.z).length()
			if falta <= llega_amigo(b.t) and b.p.y < 1.0:
				break
			if b.p.z < 0.3 or absf(b.p.x) > 34.0 or i == tope:
				corta = -2
				break
	return {camino = camino, giros = giros, corta = corta, alto = alto, t_final = (camino.size() - 1) * Vuelo.PASO, resultado = "pase" if corta == -1 else ("cortado" if corta >= 0 else "larga")}


## Tiro de prueba: corrige rumbo y fuerza hasta llegar justo.
static func _apuntar_pase(pelota: Vector3, dir: Vector3, derecha: Vector3, largo: float, alto: bool, alza: float, llega: float, giro: Vector3) -> Dictionary:
	var rapidez := sqrt(largo * G_PASE / sin(2.0 * alza)) if alto else sqrt(llega * llega + 2.0 * 2.2 * largo)
	var desvio := 0.0
	var pasos := 0
	for intento in 14:
		var b := _pelota_pase(pelota, dir, desvio, alza, rapidez, giro)
		pasos = 0
		# Los centros bajan hasta la altura del botín: quedan para la volea.
		while pasos < 600 and (b.p - pelota).dot(dir) < largo and not (alto and b.v.y < 0.0 and b.p.y <= VOLEA):
			Vuelo.paso(b)
			pasos += 1
		var hecho := (b.p - pelota).dot(dir)
		desvio += (b.p - pelota).dot(derecha) / largo
		if alto:
			rapidez *= clampf(sqrt(largo / maxf(0.5, hecho + maxf(0.0, b.p.y - VOLEA) * 1.2)), 0.8, 1.25)
		elif hecho < largo:
			rapidez *= 1.12
		else:
			rapidez += (llega - b.v.length()) * 0.5
	return {desvio = desvio, rapidez = rapidez, pasos = pasos}


const VOLEA := 0.55 ## a qué altura queda un centro para pegarle sin que pique


## Cuánto recorre un compañero que ya viene en movimiento.
static func llega_amigo(t: float) -> float:
	return 0.5 + (4.0 * t + 1.5 * t * t if t < 1.0 else 5.5 + 7.0 * (t - 1.0))


static func tarda_amigo(largo: float) -> float:
	var d := maxf(0.0, largo - 0.5)
	return (sqrt(16.0 + 6.0 * d) - 4.0) / 3.0 if d < 5.5 else 1.0 + (d - 5.5) / 7.0


## Qué compañero (sin contar a `dueno`) llega antes a un lugar. -1 si a todos les queda lejos.
static func quien_llega(destino: Vector3, amigos: Array, dueno: int) -> int:
	var mejor := -1
	var menor := 15.0
	for i in amigos.size():
		if i == dueno:
			continue
		var d := Vector2(amigos[i].x - destino.x, amigos[i].z - destino.z).length()
		# Los que tienen que volver arrancan de espaldas.
		d += 3.0 if destino.z > amigos[i].z + 2.0 else 0.0
		if d < menor:
			menor = d
			mejor = i
	return mejor


## Cómo queda la pelota después de recibir: la volea se pega en el aire; si no, el primer toque la acomoda.
static func recibir(r: Dictionary) -> Vector3:
	var p: Vector3 = r.camino[-1]
	if es_volea(r):
		return p
	return primer_toque(p)


static func es_volea(r: Dictionary) -> bool:
	var p: Vector3 = r.camino[-1]
	return r.get("alto", false) and r.corta == -1 and p.y > 0.3 and Vector2(p.x, p.z).length() < 19.0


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
	var cerca := {}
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
			if rivales[j].get("fuera", false):
				continue
			var r: Vector3 = rivales[j].pos
			var d := Vector2(r.x - p.x, r.z - p.z).length()
			if d < cerca.get(j, [GAMBETA, 0])[0]:
				cerca[j] = [d, i]
			if d < margen + minf(lerpf(1.0, 0.35, gambeta), 1.6 * pow(maxf(0.0, i * Vuelo.PASO - 0.4), 2.0)):
				corta = j
		if corta >= 0:
			break
	# Los que quedaron pagando: les pasó cerca y ya está más allá.
	var pasados := {}
	for j: int in cerca:
		if corta < 0 and camino[-1].z < rivales[j].pos.z + 0.6:
			pasados[j] = cerca[j][1] * Vuelo.PASO
	return {camino = camino, giros = giros, corredor = corredor, toques = toques, corta = corta, pasados = pasados, t_final = (camino.size() - 1) * Vuelo.PASO, resultado = "conduce" if corta < 0 else "robada"}


const GAMBETA := 2.6 ## a menos de esto de un rival, la corrida es una gambeta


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
	if tipo != "practica":
		s.fondo = fondo(s, azar)
	return s


## Entra en una pantalla angosta sin alejar demasiado la cámara.
static func se_ve(p: Vector3, pelota: Vector3) -> bool:
	var a := Vector2(pelota.x, pelota.z).normalized()
	var ojo := Vector2(pelota.x, pelota.z) + a * LEJOS
	return absf((Vector2(p.x, p.z) - ojo).angle_to(-a)) < 0.35


const LEJOS := 14.0 ## lo más que se abre la cámara para decidir


static func barrera(pelota: Vector3, cantidad: int) -> Array:
	var hacia := (Vector3(signf(pelota.x) * 1.8, 0, 0) - Vector3(pelota.x, 0, pelota.z)).normalized()
	var centro := Vector3(pelota.x, 0, pelota.z) + hacia * 9.15
	var lado := Vector3(-hacia.z, 0, hacia.x)
	var out := []
	for i in cantidad:
		out.append({pos = centro + lado * (i - (cantidad - 1) * 0.5) * 0.56, salta = true, barrera = true})
	return out


## Un ataque de verdad: cuatro compañeros con quien asociarse y una defensa parada, con alguno mal marcado.
static func _jugada(s: Dictionary, dificultad: float, azar: RandomNumberGenerator) -> void:
	var x := azar.randf_range(-13, 13)
	var z := azar.randf_range(20, 29)
	var lado := 1.0 if azar.randf() < 0.5 else -1.0
	var centro := azar.randf() < 0.24
	if centro:
		# Por afuera, para tirar el centro.
		x = lado * azar.randf_range(15, 21)
		z = azar.randf_range(9, 15)
		s.centro = true
	s.pelota = Vector3(x, Vuelo.RADIO, z)
	for i in 4:
		for intento in 60:
			var p := Vector3(azar.randf_range(-17, 17), 0, azar.randf_range(7, z - 3.0))
			if centro:
				p = Vector3(azar.randf_range(-9, 9) if i < 3 else x - lado * 7.0, 0, azar.randf_range(6, 15) if i < 3 else azar.randf_range(16, 20))
			elif i == 0:
				# El apoyo cercano, casi a la misma altura.
				p = Vector3(x + azar.randf_range(6, 9) * (1.0 if azar.randf() < 0.5 else -1.0), 0, z - azar.randf_range(1.5, 6))
			if _lejos(p, s.amigos, 4.4 if intento < 45 else 3.0) and p.distance_to(s.pelota) > 5.5 and se_ve(p, s.pelota):
				s.amigos.append(p)
				break
	var solo := azar.randi() % maxi(1, s.amigos.size()) # el que quedó mal marcado
	var ahi := Vector3(x, 0, z)
	# Uno sale a la pelota, a un costado de la línea del arco.
	var al_arco := (Vector3.ZERO - ahi).normalized()
	s.rivales.append({pos = ahi + al_arco * azar.randf_range(4.0, 6.0) + al_arco.cross(Vector3.UP) * azar.randf_range(-1.8, 1.8)})
	for i in s.amigos.size():
		var a: Vector3 = s.amigos[i]
		var encima := azar.randf_range(4.2, 5.6) if i == solo else azar.randf_range(1.7, 2.6) + (1.0 - dificultad) * azar.randf_range(0.2, 1.6)
		var p := a + (Vector3(0, 0, 1.0) - a).normalized() * encima + Vector3(azar.randf_range(-0.9, 0.9), 0, 0)
		if _lejos(p, s.rivales.map(func(r): return r.pos), 1.6) and p.z > 3.0:
			s.rivales.append({pos = p})
	for intento in 12:
		if s.rivales.size() >= 5 + roundi(dificultad):
			break
		var p := Vector3(azar.randf_range(-7, 7), 0, azar.randf_range(7, 13))
		if _lejos(p, s.rivales.map(func(r): return r.pos), 3.0) and _lejos(p, s.amigos, 1.6) and p.distance_to(ahi) > 5.0:
			s.rivales.append({pos = p})


## Los que están en la cancha pero no en la jugada: no la tocan y nunca tapan el camino al arco.
static func fondo(s: Dictionary, azar: RandomNumberGenerator) -> Array:
	var out := []
	var p: Vector3 = s.pelota
	var hay: Array = s.amigos + s.rivales.map(func(r): return r.pos) + [Vector3(p.x, 0, p.z)]
	var cuantos: int = {jugada = 4, libre = 8, penal = 9, mano = 5}.get(s.tipo, 5)
	for i in cuantos:
		for intento in 40:
			var q := Vector3(azar.randf_range(-20, 20), 0, azar.randf_range(6, 24))
			match s.tipo:
				"penal":
					q = Vector3(azar.randf_range(-13, 13), 0, azar.randf_range(17.2, 20.5)) if absf(q.x) < 14.0 else q
					if q.z < 17.0 or (absf(q.x) < 3.5):
						continue
				"libre":
					q = Vector3(azar.randf_range(-12, 12), 0, azar.randf_range(5, 14))
				"jugada":
					q = Vector3((14.0 + azar.randf() * 9.0) * (1.0 if i % 2 else -1.0), 0, azar.randf_range(12, 30))
				"mano":
					# Vienen todos corriendo de atrás.
					q = Vector3(azar.randf_range(-15, 15), 0, p.z + azar.randf_range(2.5, 11.0))
					if absf(q.x - p.x) < 4.5:
						continue
			if not _lejos(q, hay, 2.2):
				continue
			# Ni en el camino al arco ni entre la pelota y la cámara.
			var u := clampf((q.z + 2.0) / (p.z + 2.0), 0.0, 1.0)
			if s.tipo != "penal" and q.z < p.z + 1.0 and absf(q.x - p.x * u) < lerpf(5.6, 2.0, u) + 0.2:
				continue
			var a := Vector2(p.x, p.z).normalized()
			var d := Vector2(q.x - p.x, q.z - p.z)
			if d.dot(a) > 0.0 and absf(d.cross(a)) < 3.0:
				continue
			hay.append(q)
			out.append({pos = q, mio = i % 2 == 0})
			break
	return out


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
		if rivales[j].get("fuera", false):
			continue
		var d: float = rivales[j].pos.distance_to(Vector3(pelota.x, 0, pelota.z))
		if d < menor:
			menor = d
			cerca = j
	for j in rivales.size():
		if rivales[j].get("fuera", false):
			continue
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
		if r.get("fuera", false):
			continue
		menor = minf(menor, r.pos.distance_to(Vector3(pelota.x, 0, pelota.z)))
	return menor
