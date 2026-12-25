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
	_clubes()
	_camino()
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


func _rueda_hasta(b: Vuelo.Bola, seg: float) -> void:
	for i in roundi(seg / Vuelo.PASO):
		Vuelo.paso(b)


func _vuelo() -> void:
	var desde := Vector3(3, 0.11, 20)
	for rapidez in [14.0, 22.0, 31.0]:
		for giro in [Vector3.ZERO, Vector3(0, 80, 0), Vector3(0, -80, 0), Vector3(30, 40, 0)]:
			for meta in [Vector3(-3, 2.0, 0), Vector3(3.3, 0.3, 0)]:
				var b := Vuelo.Bola.new(desde, Vuelo.apuntar(desde, meta, rapidez, giro), giro)
				var cerca := 99.0
				for i in 480:
					Vuelo.paso(b, false)
					cerca = minf(cerca, b.p.distance_to(meta))
				ok(cerca < 0.2, "pasa por el destino a %d con giro %s (error %.3f)" % [rapidez, giro, cerca])
	# Curva positiva: sale por la derecha y vuelve.
	var v := Vuelo.apuntar(desde, Vector3(3, 1, 0), 25.0, Vector3(0, 60, 0))
	ok(v.x > 0.8, "curva positiva sale hacia la derecha")
	# Un tiro libre real a 25 m/s con 8 vueltas por segundo se desvía entre 1 y 4 metros en 20.
	var recta := Vuelo.Bola.new(desde, Vector3(0, 6, -25), Vector3(0, 50, 0))
	while recta.p.z > 0.0:
		Vuelo.paso(recta, false)
	var comba := absf(recta.p.x - 3.0)
	print("comba en 20 m: %.2f m, llega a %.1f m/s" % [comba, recta.v.length()])
	ok(comba > 1.0 and comba < 4.0, "la comba es creíble: %.2f" % comba)
	ok(recta.v.length() > 17.0 and recta.v.length() < 24.0, "el aire la frena algo: %.1f" % recta.v.length())
	# Pique reglamentario: soltada de 2 m vuelve a subir entre 60 y 75% en piso duro, menos en pasto.
	var cae := Vuelo.Bola.new(Vector3(0, 2.11, 0))
	var toco := false
	var sube := 0.0
	for i in 240:
		toco = Vuelo.paso(cae) > 0.0 or toco
		if toco:
			sube = maxf(sube, cae.p.y - Vuelo.RADIO)
	print("pique desde 2 m: %.2f m" % sube)
	ok(sube > 0.55 and sube < 1.1, "pica como en el pasto: %.2f" % sube)
	# Patina, agarra y rueda sin resbalar.
	var r := Vuelo.Bola.new(Vector3(0, 0.11, 0), Vector3(0, 0, -10))
	_rueda_hasta(r, 1.2)
	ok(absf(r.w.length() * Vuelo.RADIO - r.v.length()) < 0.1, "termina rodando")
	ok(r.v.length() < 7.5 and r.v.length() > 3.5, "pierde velocidad al empezar a rodar: %.1f" % r.v.length())
	_rueda_hasta(r, 12.0)
	ok(r.v.length() < 0.05, "se detiene")
	# El giro hacia atrás frena el pique y el giro hacia adelante lo acelera.
	var hacia_atras := Vuelo.Bola.new(Vector3(0, 0.12, 0), Vector3(0, -5, -12), Vector3(60, 0, 0))
	var adelante := Vuelo.Bola.new(Vector3(0, 0.12, 0), Vector3(0, -5, -12), Vector3(-160, 0, 0))
	_rueda_hasta(hacia_atras, 0.1)
	_rueda_hasta(adelante, 0.1)
	ok(-hacia_atras.v.z < -adelante.v.z - 1.0, "el giro cambia el pique")
	# Energía: ningún choque la inventa.
	for i in 200:
		var az := _azar(i)
		var c := Vuelo.Bola.new(Vector3.ZERO, Vector3(az.randf_range(-20, 20), az.randf_range(-20, 20), az.randf_range(-20, 20)), Vector3(az.randf_range(-90, 90), az.randf_range(-90, 90), az.randf_range(-90, 90)))
		var n := Vector3(az.randfn(), az.randfn(), az.randfn()).normalized()
		var antes := _energia(c)
		Vuelo.contacto(c, n, 0.7, 0.5)
		ok(_energia(c) <= antes + 0.001, "un choque no crea energía")
	var palo := Vuelo.Bola.new(Vector3(3.72, 1, 0.05), Vector3(0, 0, -20))
	ok(Vuelo.palos(palo) and palo.v.z > 0, "el palo devuelve")
	ok(not Vuelo.palos(Vuelo.Bola.new(Vector3(0, 1, 0), Vector3(0, 0, -20))), "el medio del arco está libre")
	# La red la frena y la deja caer adentro.
	var g := Vuelo.Bola.new(Vector3(1, 1.6, -0.2), Vector3(2, 1, -27))
	var estira := 0.0
	for i in 360:
		Vuelo.paso(g)
		estira = maxf(estira, Vuelo.red(g).length())
	print("la red se estira %.2f m; la pelota queda en %s" % [estira, g.p])
	ok(estira > 0.25 and estira < 1.4, "la red cede: %.2f" % estira)
	ok(g.p.y < 0.3 and g.p.z < -0.3 and g.p.z > -2.2, "la pelota cae adentro del arco")


func _energia(b: Vuelo.Bola) -> float:
	return 0.5 * b.v.length_squared() + 0.5 * (2.0 / 3.0) * Vuelo.RADIO * Vuelo.RADIO * b.w.length_squared()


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
	var alto := Jugada.pase(a, b, {curva = 0.0, potencia = 0.9}, at, medio, 0.3)
	ok(alto.alto and alto.corta == -1, "dibujado rápido va por arriba")
	for largo: float in [4.0, 9.0, 16.0, 26.0, 34.0]:
		for fuerza: float in [0.1, 0.5, 0.9]:
			for curva: float in [-1.0, 0.0, 1.0]:
				var fin := a + Vector3(0.5, 0, -0.866) * largo
				var q := Jugada.pase(a, fin, {curva = curva, potencia = fuerza}, at, [], 0.2)
				var ultimo: Vector3 = q.camino[-1]
				ok(Vector2(ultimo.x - fin.x, ultimo.z - fin.z).length() < 1.0 and ultimo.y < 1.2, "pase de %d m (%.1f, comba %d) llega: %s vs %s" % [largo, fuerza, curva, ultimo, fin])
				ok(q.t_final < 4.0, "pase de %d m no tarda una vida: %.1f" % [largo, q.t_final])
	for r in [Jugada.pase(a, b, recto, at, [], 0.2), Jugada.conducir(a, Vector3(0, 0, 17), at, [])]:
		ok(r.camino.size() == r.giros.size(), "cada punto tiene su orientación")
	var va := Jugada.conducir(a, Vector3(0, 0, 14), at, [])
	ok(va.camino[-1].distance_to(Vector3(0, 0.11, 14)) < 0.05, "conducir termina donde dijiste")
	for i in range(1, va.camino.size()):
		ok(va.camino[i].distance_to(va.camino[i - 1]) < 0.16, "conduciendo la pelota no salta")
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


func _clubes() -> void:
	var nombres := {}
	for f: Array in Liga.CLUBES + Liga.SUPLENTES:
		nombres[f[0]] = 1
		ok(f[1].length() == 3 and f[4] in range(12), "fila bien armada: " + f[0])
		ok(Color.html_is_valid(f[2]) and Color.html_is_valid(f[3]), "colores válidos: " + f[0])
	ok(Liga.CLUBES.size() == 39 and nombres.size() == 39 + Liga.SUPLENTES.size(), "39 clubes y ninguno repetido")
	# Una partida de la versión anterior: recibe los clubes reales y respeta el que se editó.
	var p := _partida("user://vieja.json")
	p.empezar({nombre = "Viejo", numero = 7, piel = 0, pelo = 0}, 24)
	for i in 39:
		Liga.pintar(p.d.clubes[i], Liga.INVENTADOS[i])
		p.d.clubes[i].fuerza = 40 + i
	p.d.clubes[3].nombre = "Mi Club"
	p.d.erase("equipos")
	p.d.erase("camino")
	p.guardar()
	var q := _partida("user://vieja.json")
	ok(q.cargar(), "carga una partida vieja")
	ok(q.d.clubes[0].nombre == "Boca Juniors" and q.d.clubes[0].fuerza == 40, "recibe los clubes reales y conserva la fuerza")
	ok(q.d.clubes[3].nombre == "Mi Club" and q.d.clubes[3].c1 == "f7f7f7", "no pisa un club editado")
	ok(q.c.jugador.nombre == "Viejo" and q.d.equipos == 2 and q.d.camino == {}, "conserva la carrera")
	q.d.clubes[0].nombre = "Otro"
	q.guardar()
	ok(p.cargar() and p.d.clubes[0].nombre == "Otro", "actualiza una sola vez")
	DirAccess.remove_absolute("user://vieja.json")
	p.free()
	q.free()


func _camino() -> void:
	var p := _partida("user://camino.json")
	ok(p.nivel_abierto(0) and not p.nivel_abierto(1), "arranca con un nivel abierto")
	p.anotar_estrellas(0, [0, 0, 0])
	ok(p.d.camino.is_empty(), "sin gol no anota nada")
	p.anotar_estrellas(0, [1, 0, 1])
	p.anotar_estrellas(0, [1, 1, 0])
	ok(p.estrellas(0) == [1, 1, 1] and p.nivel_abierto(1) and p.total_estrellas() == 3, "junta estrellas de varios intentos y abre el que sigue")
	var q := _partida("user://camino.json")
	ok(q.cargar() and q.estrellas(0) == [1, 1, 1], "guarda las estrellas")
	var j := {resultado = "gol", mio = true, pases = 0, corridas = 0, curva = -0.5, kmh = 90, x = -3.0, y = 1.8, palo = false}
	ok(Camino.cumple(["comba", 0.4], j) and Camino.cumple(["angulo", 0], j) and Camino.cumple(["lado", -1], j) and Camino.cumple(["primera", 0], j), "reconoce objetivos cumplidos")
	ok(not Camino.cumple(["fuerte", 95], j) and not Camino.cumple(["ras", 0], j) and not Camino.cumple(["mio", 0], j) and not Camino.cumple(["palo", 0], j), "reconoce los que faltan")
	for n in Camino.NIVELES.size():
		var s := Camino.situacion(n)
		ok(Camino.capitulo(n).has("club") and s.pelota.z > 10.0, "nivel %d armado" % (n + 1))
		for o in Camino.objetivos(n):
			ok(Camino.texto(o) != "", "objetivo con texto en el nivel %d" % (n + 1))
	DirAccess.remove_absolute("user://camino.json")
	p.free()
	q.free()
