extends SceneTree
## godot --headless --script res://tests/correr.gd

var fallos := 0
var hechos := 0


func ok(cond: bool, que: String) -> void:
	hechos += 1
	if not cond:
		fallos += 1
		printerr("FALLA: ", que)


func _init() -> void:
	_trazo()
	_vuelo()
	_arquero()
	_acciones()
	_liga()
	_carrera()
	_guardado()
	print("%d pruebas, %d fallas" % [hechos, fallos])
	quit(1 if fallos else 0)


func _azar(n: int) -> RandomNumberGenerator:
	var a := RandomNumberGenerator.new()
	a.seed = n
	return a


func _trazo() -> void:
	var recto := Trazo.leer(PackedVector2Array([Vector2(360, 900), Vector2(360, 700), Vector2(360, 500)]), 0.25, 1280)
	ok(recto.valido and recto.curva == 0.0, "trazo recto no tiene curva")
	var der := Trazo.leer(PackedVector2Array([Vector2(360, 900), Vector2(440, 700), Vector2(360, 500)]), 0.25, 1280)
	ok(der.curva > 0.3, "panza a la derecha da curva positiva")
	var izq := Trazo.leer(PackedVector2Array([Vector2(360, 900), Vector2(280, 700), Vector2(360, 500)]), 0.25, 1280)
	ok(is_equal_approx(izq.curva, -der.curva), "la curva es simétrica")
	var lento := Trazo.leer(PackedVector2Array([Vector2(360, 900), Vector2(360, 500)]), 0.8, 1280)
	ok(lento.potencia < recto.potencia, "más rápido es más potencia")
	ok(not Trazo.leer(PackedVector2Array([Vector2(360, 900), Vector2(362, 890)]), 0.1, 1280).valido, "un toque no patea")
	ok(not Trazo.leer(PackedVector2Array([Vector2(360, 500), Vector2(360, 900)]), 0.3, 1280).valido, "hacia atrás no patea")


func _vuelo() -> void:
	var desde := Vector3(3, 0.11, 20)
	for giro in [Vector3.ZERO, Vector3(0, 80, 0), Vector3(0, -80, 0)]:
		var meta := Vector3(-3, 2.0, 0)
		var v := Vuelo.apuntar(desde, meta, giro, 0.9)
		var p := desde
		for i in roundi(0.9 / Vuelo.PASO):
			var s := Vuelo.paso(p, v, giro)
			p = s[0]
			v = s[1]
		ok(p.distance_to(meta) < 0.02, "llega al destino con giro %s (error %f)" % [giro, p.distance_to(meta)])
	# Curva positiva: sale por la derecha y vuelve.
	var v := Vuelo.apuntar(desde, Vector3(3, 1, 0), Vector3(0, 80, 0), 0.9)
	ok(v.x > 1.0, "curva positiva sale hacia la derecha")
	ok(Vuelo.palos(Vector3(3.72, 1, 0.05), Vector3(0, 0, -20))[2], "el palo rebota")
	ok(Vuelo.palos(Vector3(3.72, 1, 0.05), Vector3(0, 0, -20))[1].z > 0, "el palo devuelve")
	ok(not Vuelo.palos(Vector3(0, 1, 0), Vector3(0, 0, -20))[2], "el medio del arco está libre")


## Tiros de alguien que apunta bien pero no perfecto.
func _tasa(dif: float, n: int, tipo := "practica", at := {}) -> Dictionary:
	if at.is_empty():
		at = {potencia = 40, precision = 40, efecto = 40, pase = 40, gambeta = 40}
	var azar := _azar(77)
	var cuenta := {gol = 0, atajada = 0, afuera = 0, palo = 0, bloqueado = 0}
	for i in n:
		var s := Jugada.situacion(tipo, dif, azar)
		var lado := 1.0 if azar.randf() < 0.5 else -1.0
		var destino := Vector3(lado * absf(azar.randfn(2.5, 0.8)), clampf(azar.randfn(1.15, 0.6), 0.15, 3.2), 0)
		var trazo := {curva = clampf(azar.randfn(0, 0.4), -1, 1), potencia = clampf(azar.randfn(0.6, 0.2), 0, 1)}
		var r := Jugada.remate(s.pelota, destino, trazo, at, s.arquero, Arquero.lugar(s.pelota, s.sale), s.rivales, azar)
		cuenta[r.resultado] += 1
	cuenta.ataja = float(cuenta.atajada) / maxi(1, cuenta.atajada + cuenta.gol)
	return cuenta


func _arquero() -> void:
	var facil := _tasa(0.0, 1000)
	var dificil := _tasa(1.0, 1000)
	print("práctica fácil ", facil, "\npráctica difícil ", dificil)
	ok(facil.ataja > 0.25 and facil.ataja < 0.35, "al empezar ataja 25-35%%: %.2f" % facil.ataja)
	ok(dificil.ataja > 0.6 and dificil.ataja < 0.7, "al máximo ataja 60-70%%: %.2f" % dificil.ataja)
	var pen := _tasa(0.5, 1000, "penal")
	var libre := _tasa(0.5, 1000, "libre")
	print("penal ", pen, "\nlibre ", libre)
	ok(pen.ataja > 0.12 and pen.ataja < 0.35, "penales atajados 12-35%%: %.2f" % pen.ataja)
	ok(libre.bloqueado > 40, "la barrera sirve de algo")
	ok(_tasa(0.7, 300) == _tasa(0.7, 300), "mismo azar, mismo resultado")
	# Siempre hay un tiro que entra, aun contra el mejor arquero; repetirlo ya no alcanza.
	ok(_angulo(false) > 150, "al ángulo con efecto entra")
	var repetido := _angulo(true)
	print("repitiendo el mismo ángulo contra el mejor: ", repetido, "/200")
	ok(repetido < 110, "si repetís el mismo tiro, te lo saca más de la mitad")


func _angulo(repite: bool) -> int:
	var azar := _azar(5)
	var at := {potencia = 80, precision = 80, efecto = 80, pase = 80, gambeta = 80}
	var goles := 0
	for i in 200:
		var datos := Arquero.nivel(1.0)
		var lado := 1.0 if i % 2 else -1.0
		if repite:
			datos.memoria = [Vector3(lado * 3.3, 1.9, 0), Vector3(lado * 3.3, 1.9, 0), Vector3(lado * 3.3, 1.9, 0)]
		var r := Jugada.remate(Vector3(0, 0.11, 18), Vector3(3.3 * lado, 2.0, 0), {curva = 0.8 * lado, potencia = 0.75}, at, datos, Arquero.lugar(Vector3(0, 0, 18)), [], azar)
		goles += int(r.resultado == "gol")
	return goles


func _acciones() -> void:
	var at := {potencia = 40, precision = 40, efecto = 40, pase = 40, gambeta = 40}
	var a := Vector3(0, 0.11, 22)
	var b := Vector3(6, 0, 12)
	var recto := {curva = 0.0, potencia = 0.6}
	ok(Jugada.pase(a, b, recto, at, [], 0.2).corta == -1, "pase libre llega")
	var medio := [{pos = Vector3(3, 0, 17)}]
	ok(Jugada.pase(a, b, recto, at, medio, 0.2).corta == 0, "pase por el medio lo cortan")
	ok(Jugada.pase(a, b, {curva = 1.0, potencia = 0.8}, at, medio, 0.3).corta == -1, "con comba lo esquiva")
	ok(Jugada.conducir(a, Vector3(0, 0, 17), at, [{pos = Vector3(0, 0, 18)}]).corta == 0, "conducir contra un rival la pierde")
	ok(Jugada.conducir(a, Vector3(0, 0, 17), at, [{pos = Vector3(4, 0, 18)}]).corta == -1, "conducir libre funciona")
	var azar := _azar(9)
	for tipo in ["jugada", "libre", "penal", "mano", "practica"]:
		for i in 200:
			var s := Jugada.situacion(tipo, azar.randf(), azar)
			ok(s.pelota.z > 10 and absf(s.pelota.x) < 20, "situación %s dentro de la cancha" % tipo)
			if tipo == "jugada":
				ok(s.amigos.size() >= 1, "la jugada tiene compañeros")
				ok(Jugada.presion(s.pelota, s.rivales) > 2.0, "no empieza ya presionado: %.2f" % Jugada.presion(s.pelota, s.rivales))


func _liga() -> void:
	var f := Liga.fixture(range(8))
	ok(f.size() == 14, "14 fechas")
	var pares := {}
	for fecha in f:
		var vistos := {}
		for par in fecha:
			vistos[par[0]] = 1
			vistos[par[1]] = 1
			pares["%d-%d" % par] = 1
		ok(vistos.size() == 8, "todos juegan una vez por fecha")
	ok(pares.size() == 56, "cada cruce, ida y vuelta")
	var t := Liga.tabla([1, 2], [[1, 2, 3, 0], [2, 1, 1, 1]])
	ok(t[0].id == 1 and t[0].pts == 4 and t[1].pts == 1, "la tabla suma bien")


func _partida(nombre := "user://prueba.json") -> Node:
	var p = load("res://core/partida.gd").new()
	p.ruta = nombre
	p.d = p.nueva()
	p.azar.seed = 1234
	return p


func _carrera() -> void:
	var campeones := 0
	var copas := 0
	for semilla in 12:
		var p := _partida()
		p.guarda = false
		p.azar.seed = semilla
		p.empezar({nombre = "Prueba", numero = 10, piel = 1, pelo = 0}, 24 + semilla % 8)
		for temporada in 8:
			var jugados := 0
			while not p.proximo().is_empty():
				var prox: Dictionary = p.proximo()
				ok(prox.rival != p.c.club, "no juega contra sí mismo")
				var favor: int = p.azar.randi_range(0, 4)
				var contra: int = p.azar.randi_range(0, 2)
				var pen := 0
				if prox.tipo != "liga" and favor == contra:
					pen = 1 if p.azar.randf() < 0.5 else -1
				p.terminar({favor = favor, contra = contra, goles = mini(favor, 2), asist = 0, penales = pen})
				jugados += 1
				if jugados > 30:
					ok(false, "temporada infinita")
					break
			ok(jugados >= 15 and jugados <= 21, "partidos por temporada: %d" % jugados)
			ok(p.c.partidos.size() == 56, "se jugó toda la liga")
			for k in p.c.copas:
				ok(p.c.copas[k].campeon >= 0, "la copa %s tiene campeón" % k)
			campeones += int(p.c.copas.has("campeones"))
			var todos := {}
			for div in p.c.divisiones:
				ok(div.size() == 8, "divisiones de 8: %d" % div.size())
				for id in div:
					todos[id] = 1
			ok(todos.size() == 32, "nadie se pierde ni se repite")
			ok(p.c.cierre.has("ofertas"), "hay cierre de temporada")
			var antes: int = p.c.cierre.division
			var esperada: int = antes + {sube = -1, baja = 1, sigue = 0}[p.c.cierre.pasa]
			ok(p.division() == esperada, "asciende o desciende donde corresponde")
			var ofertas: Array = p.c.cierre.ofertas
			p.seguir(ofertas[0] if temporada % 3 == 2 and ofertas.size() else p.c.club)
		copas += p.c.trofeos.size()
		p.free()
	print("copas de campeones jugadas ", campeones, ", trofeos ", copas)
	ok(campeones > 0, "se llega a la Copa de Campeones")


func _guardado() -> void:
	var p := _partida()
	p.empezar({nombre = "Ñandú", numero = 9, piel = 2, pelo = 1}, 25)
	for id in Tienda.COSAS:
		p.conseguir(id)
		ok(p.tiene(id) and p.en_uso(id), "conseguir da y equipa " + id)
	ok(p.mejora("m_ojo"), "la mejora queda prendida")
	p.usar("m_ojo")
	ok(not p.mejora("m_ojo"), "la mejora se apaga")
	ok(p.chances() == 6, "pulmón suma una chance")
	p.terminar({favor = 2, contra = 1, goles = 2, asist = 0, penales = 0})
	var q := _partida()
	ok(q.cargar(), "se vuelve a cargar")
	ok(JSON.stringify(q.d) == JSON.stringify(p.d), "lo cargado es igual")
	ok(q.c.jugador.nombre == "Ñandú", "respeta la eñe")
	ok(q.proximo() == p.proximo(), "sigue en el mismo partido")
	var r := _partida("user://otra.json")
	ok(r.usar_codigo(p.codigo()) and r.c.stats.goles == 2, "el código de respaldo funciona")
	for malo in ["", "hola", "AAAA".repeat(30), p.codigo().left(90), "ñ".repeat(60)]:
		ok(not r.usar_codigo(malo), "rechaza un código roto")
	ok(r.c.stats.goles == 2, "un código roto no pisa nada")
	DirAccess.remove_absolute("user://prueba.json")
	DirAccess.remove_absolute("user://otra.json")
	for x in [p, q, r]:
		x.free()
