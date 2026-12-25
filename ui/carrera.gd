class_name Carrera
extends Pantalla
## Crear jugador, centro de la carrera, tabla, copas, jugador, vitrina, y los resúmenes de partido y temporada.

var _borrador := {}
var _pose := "quieto"
var _zona := -1


static func _nombre_al_azar() -> String:
	var n := ["Nico", "Tomi", "Lauti", "Bruno", "Santi", "Fede", "Joaco", "Mateo", "Luca", "Cami", "Juli", "Sol", "Mili", "Abril", "Ro"]
	var a := ["Paredón", "Luján", "Quiroz", "Bravo", "Ledesma", "Funes", "Roldán", "Arce", "Vidal", "Peralta", "Sosa", "Molina"]
	return n[randi() % n.size()] + " " + a[randi() % a.size()]


func nueva() -> void:
	_borrador = {nombre = _nombre_al_azar(), numero = 10, piel = 1, pelo = 0, peinado = "jopo", cara = 0, barba = 0, pais = "Argentina", donde = "Argentina"}
	ir(crear)


func _posar_borrador() -> void:
	m.posar(_pose, Juego.ropa_mia(Partido.PREDIO, _borrador))


func crear() -> void:
	_pose = "quieto"
	_posar_borrador()
	var c: VBoxContainer = m.bandeja("Tu jugador", ir.bind(m.inicio.titulo), 0.62, Partido.PREDIO)
	var nombre := Campo.new(_borrador.nombre, 18, "Tu nombre")
	nombre.text_changed.connect(func(t): _borrador.nombre = t)
	var otro := Kit.boton("Otro", func():
		_borrador.nombre = _nombre_al_azar()
		nombre.text = _borrador.nombre, "nube", 28)
	otro.custom_minimum_size.x = 120
	c.add_child(Kit.fila(12, [Kit.crece(nombre), otro]))
	c.add_child(opcion("Número", flechas(range(2, 100), _borrador.numero - 2, func(i):
		_borrador.numero = i + 2
		_pose = "espalda"
		_posar_borrador(), 90)))
	var naciones: Array = Equipos.de_liga("sel").map(func(id): return Equipos.original(id).nombre)
	naciones.sort()
	c.add_child(opcion("Selección", flechas(naciones, naciones.find(_borrador.pais), func(i): _borrador.pais = naciones[i])))
	var paises := Equipos.paises()
	c.add_child(opcion("Te probás en", flechas(paises, paises.find(_borrador.donde), func(i): _borrador.donde = paises[i])))
	_rasgos(c, _borrador, crear, _posar_borrador)
	m.pie([Kit.medio(Kit.texto("Tres ejercicios. Según cómo te vaya, te llaman tres clubes.", 25, Kit.GRIS)), Kit.boton("Ir a la prueba", _probarse, "fuerte", 42)])


func _probarse() -> void:
	var n: String = _borrador.nombre.strip_edges()
	_borrador.nombre = n if n != "" else "Zurdo"
	m.ir_prueba(_borrador)


func fin_prueba(r: Dictionary) -> void:
	var dado := RandomNumberGenerator.new()
	dado.randomize()
	# Con 80 de 90 ya es una prueba perfecta.
	_borrador.prueba = r
	_borrador.ofertas = Partida.ofertas_de_prueba(_borrador.donde, r.puntos / (Partido.maximo_prueba() - 10.0), dado)
	_borrador.club = _borrador.ofertas[0]
	ir(ofertas)


## Los tres clubes que te vieron en la prueba. Tocar uno te pone su camiseta.
func ofertas() -> void:
	var r: Dictionary = _borrador.prueba
	var suyo := Partida.club_libre(_borrador.club)
	m.posar("brazos" if r.puntos >= 60 else "quieto", Juego.ropa_mia(suyo, _borrador))
	var c: VBoxContainer = m.bandeja("Tres clubes te quieren", Callable(), 0.63, suyo)
	var partes := Kit.fila(10)
	for i in Partido.PRUEBA.size():
		var suma: int = r.hechas.slice(i * 3, i * 3 + 3).reduce(func(a, b): return a + b, 0)
		var p := Kit.panel(Kit.NUBE, 10, 14)
		p.add_child(Kit.colm(-4, [Kit.medio(Kit.cifra(str(suma), 38, Kit.AZUL)), Kit.medio(Kit.texto(Partido.PRUEBA[i].nombre, 23, Kit.TINTA))]))
		partes.add_child(Kit.crece(p))
	c.add_child(Kit.medio(Kit.texto("Hiciste %d de %d puntos en la prueba" % [r.puntos, Partido.maximo_prueba()], 27, Kit.GRIS, true)))
	c.add_child(partes)
	for id: int in _borrador.ofertas:
		var club := Partida.club_libre(id)
		var este: bool = id == _borrador.club
		var tono := Kit.TINTA if este else Kit.GRIS
		c.add_child(Kit.tocable("oferta%d" % id, Kit.fila(18, [Kit.escudo(club, 96), Kit.crece(Kit.colm(0, [Kit.renglon(club.nombre, 32, Kit.TINTA, true), Kit.renglon("%s, fuerza %d" % [Equipos.liga(club.liga).nombre, Equipos.original(id).fuerza], 25, tono), Kit.renglon("%s, %s" % [club.estadio, club.ciudad], 23, tono)]))]), func():
			_borrador.club = id
			ir(ofertas), "fuerte" if este else "nube", 142))
	m.pie([Kit.fila(12, [Kit.boton_icono("otra", _probarse, "nube", 112), Kit.crece(Kit.boton("Firmar", _firmar, "fuerte", 42))])])


func _firmar() -> void:
	var j := _borrador.duplicate()
	for k in ["club", "donde", "ofertas", "prueba"]:
		j.erase(k)
	Partida.empezar(j, _borrador.club)
	ir(centro)


static func _al_medio(x: Control) -> CenterContainer:
	var c := CenterContainer.new()
	c.add_child(x)
	return c


## Piel, pelo, peinado, cara y barba. Sirve para crear y para cambiar después.
func _rasgos(c: Control, quien: Dictionary, pantalla: Callable, viste: Callable) -> void:
	for x: Array in [["Piel", Partida.PIELES, "piel"], ["Pelo", Partida.PELOS, "pelo"]]:
		var botones := []
		for i in x[1].size():
			botones.append(muestra(x[1][i], i == quien.get(x[2], 0), func():
				quien[x[2]] = i
				_pose = "quieto"
				ir(pantalla)))
		c.add_child(opcion(x[0], botones))
	var cortes: Array = Figura.PEINADOS.keys()
	for x: Array in [
		["Peinado", "peinado", cortes, Figura.PEINADOS.values()],
		["Cara", "cara", range(Figura.CARAS), range(Figura.CARAS).map(func(i): return "Cara %d" % (i + 1))],
		["Barba", "barba", range(Figura.BARBAS.size()), Figura.BARBAS],
	]:
		var va: int = maxi(0, x[2].find(quien.get(x[1], "corto" if x[1] == "peinado" else 0)))
		c.add_child(opcion(x[0], flechas(x[3], va, func(i):
			quien[x[1]] = x[2][i]
			_pose = "quieto"
			viste.call())))


func aspecto() -> void:
	var j: Dictionary = Partida.c.jugador
	var viste := func(): m.posar("quieto", Juego.ropa_mia(Partida.club(), j))
	viste.call()
	var c: VBoxContainer = m.bandeja("Tu aspecto", func():
		Partida.guardar()
		ir(jugador), 0.6)
	_rasgos(c, j, aspecto, viste)


# --- Centro ---

func centro() -> void:
	if not Partida.hay_carrera():
		ir(m.inicio.titulo)
		return
	if not Partida.c.cierre.is_empty():
		ir(cierre)
		return
	m.escenario()
	m.posar("quieto")
	_zona = -1
	var j: Dictionary = Partida.c.jugador
	var club := Partida.club()
	var c: VBoxContainer = m.bandeja("", Callable(), 0.66, {}, "copa")
	c.add_child(Kit.fila(16, [Kit.escudo(club, 80), Kit.crece(Kit.colm(4, [
		Kit.titulo(j.nombre, 38), Kit.renglon("%s, temporada %d" % [club.nombre, Partida.c.temporada], 25, Kit.GRIS),
		Kit.barra(float(j.xp) / Partida.falta_xp(j.nivel), Kit.SOL, 14)])), Kit.colm(-6, [Kit.medio(Kit.cifra(str(j.nivel), 50, Kit.AZUL)), Kit.medio(Kit.texto("nivel", 22, Kit.GRIS))])]))
	c.add_child(_entrada(Partida.proximo()))
	c.add_child(Kit.boton("Jugar", m.ir_partido, "fuerte", 46))
	var g := Kit.grilla(3, 12)
	var puntos: int = j.puntos
	for x: Array in [
		["tabla", "Tabla", "%dº puesto" % Partida.posicion(), tabla], ["copa", "Copas", "%d en juego" % Partida.c.copas.values().filter(func(k): return k.campeon < 0 and k.mio in k.vivos).size(), copas],
		["persona", "Jugador", "%d para sumar" % puntos if puntos else "Tus números", jugador],
		["camiseta", "Mi club", club.estadio, m.mundo.club.bind(Partida.c.club, centro)], ["medalla", "Vitrina", "%d copas" % Partida.c.trofeos.size(), vitrina], ["pelota", "Práctica", "Patear o atajar" if Partida.ataja() else "Récord %d" % Partida.d.record_practica, null],
	]:
		var v := Kit.colm(-1, [_solo(Kit.icono(x[0], 44, Kit.TINTA if x[1] == "Jugador" and puntos else Kit.AZUL)), Kit.medio(Kit.texto(x[1], 28, Kit.TINTA, true)), Kit.medio(Kit.renglon(x[2], 21, Kit.GRIS))])
		g.add_child(Kit.crece(Kit.tocable(x[1], v, ir_practica if x[3] == null else ir.bind(x[3]), "fuerte" if x[1] == "Jugador" and puntos else "nube", 150)))
	c.add_child(g)


static func _solo(x: Control) -> Control:
	x.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return x


## La entrada del partido: talón con la ronda, los dos equipos y el estadio.
func _entrada(p: Dictionary) -> Control:
	var mio := Partida.club(p.mio)
	var rival := Partida.club(p.rival)
	var dueno: Dictionary = mio if p.local else rival
	var caja := Entrada.new()
	caja.color = Kit.HONDO
	var lin := Kit.fila(6)
	for x: Dictionary in ([mio, rival] if p.local else [rival, mio]):
		var n := Kit.medio(Kit.renglon(x.nombre, 27, Color.WHITE, true))
		lin.add_child(Kit.crece(Kit.col(8, [Kit.escudo(x, 112), n])))
		if lin.get_child_count() == 1:
			lin.add_child(Kit.cifra("vs", 48, Kit.SOL))
	caja.add_child(Kit.col(16, [Kit.fila(8, [Kit.crece(Kit.renglon(p.titulo, 28, Color.WHITE, true)), Kit.texto(p.ronda, 26, Kit.CIELO)]), lin,
		Kit.fila(12, [Kit.icono("estadio", 34, Kit.CIELO), Kit.crece(Kit.renglon("%s, %s" % [_sede(p, dueno).estadio, _sede(p, dueno).ciudad], 25, Kit.CIELO))])]))
	return caja


static func _sede(p: Dictionary, dueno: Dictionary) -> Dictionary:
	return Partido.sede(p) if p.final or p.tipo == "mundial" else dueno


class Entrada extends PanelContainer:
	var color := Color.WHITE

	func _init() -> void:
		var s := StyleBoxEmpty.new()
		s.set_content_margin_all(24)
		add_theme_stylebox_override("panel", s)
		mouse_filter = MOUSE_FILTER_PASS

	func _draw() -> void:
		var corte := size.y - 72.0
		draw_style_box(Kit.caja(color, 22, 0), Rect2(Vector2.ZERO, size))
		var x := 26.0
		while x < size.x - 20:
			draw_line(Vector2(x, corte), Vector2(x + 10, corte), Color(1, 1, 1, 0.4), 3)
			x += 20
		for lado in [0.0, size.x]:
			draw_circle(Vector2(lado, corte), 15, Kit.BLANCO, true, -1, true)


func tabla() -> void:
	var l := Partida.liga()
	var c: VBoxContainer = m.hoja(l.nombre, ir.bind(centro))
	var zonas: Array = Partida.c.zonas
	if _zona < 0:
		_zona = Partida.zona()
	if zonas.size() > 1:
		var tabs := Kit.fila(8)
		for i in 2:
			tabs.add_child(Kit.crece(Kit.boton("Zona " + "AB"[i], func():
				_zona = i
				ir(tabla), "claro" if i == _zona else "hondo", 27)))
		c.add_child(tabs)
	var filas := Kit.col(2)
	var p := Kit.panel(Color.WHITE, 12)
	p.add_child(filas)
	filas.add_child(_fila(["", "", "PJ", "DIF", "PTS"], Kit.GRIS, null, Color.TRANSPARENT))
	var t := Partida.tabla(_zona)
	var dos := zonas.size() > 1
	var arriba: int = (4 if dos else 4) if l.nivel == 0 else (1 if dos else 2)
	var hay_abajo: bool = l.nivel < Equipos.ligas_de(l.pais).size() - 1
	for i in t.size():
		var f: Dictionary = t[i]
		var marca := Color.TRANSPARENT
		if i < arriba:
			marca = Kit.AZUL if l.nivel == 0 else Kit.VERDE
		elif hay_abajo and i >= t.size() - (1 if dos else 2):
			marca = Kit.CORAL
		filas.add_child(_fila([str(i + 1), Partida.club(f.id).nombre, str(f.pj), "%+d" % (f.gf - f.gc), str(f.pts)], Kit.TINTA, Partida.club(f.id), Kit.SOL if f.id == Partida.c.club else Color.TRANSPARENT, marca))
	c.add_child(p)
	var dice := []
	if l.nivel == 0:
		dice.append("Los cuatro primeros de cada zona juegan la liguilla por el título." if dos else "El primero es campeón. Los cuatro primeros van a la Copa Continental.")
	else:
		dice.append("Los primeros de cada zona ascienden." if dos else "Los dos primeros ascienden.")
	if hay_abajo:
		dice.append("El último de cada zona desciende." if dos else "Los dos últimos descienden.")
	c.add_child(Kit.parrafo(" ".join(dice), 26, Color.WHITE))


func _fila(d: Array, color: Color, club: Variant, fondo: Color, marca := Color.TRANSPARENT) -> Control:
	var p := PanelContainer.new()
	var s := Kit.caja(fondo, 10, 7)
	if marca.a > 0:
		s.border_color = marca
		s.border_width_left = 7
	s.content_margin_left = 12
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var f := Kit.fila(10)
	p.add_child(f)
	var anchos := [34, 0, 50, 62, 58]
	for i in d.size():
		if i == 1:
			f.add_child(Kit.escudo(club, 38) if club else Kit.hueco(38))
			f.add_child(Kit.renglon(d[1], 27, color, true))
			continue
		var l := Kit.texto(d[i], 27 if club else 23, color, i == 4)
		l.custom_minimum_size.x = anchos[i]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		f.add_child(l)
	return p


func copas() -> void:
	var c: VBoxContainer = m.hoja("Copas", ir.bind(centro))
	for k: String in Partida.c.copas:
		var copa: Dictionary = Partida.c.copas[k]
		var caja := Kit.panel()
		var v := Kit.col(8, [Kit.fila(12, [Kit.icono("copa", 44, Kit.AZUL), Kit.crece(Kit.titulo(Liga.COPAS[k], 38))])])
		caja.add_child(v)
		if copa.campeon >= 0:
			v.add_child(Kit.fila(12, [Kit.escudo(Partida.club(copa.campeon), 60), Kit.crece(Kit.colm(0, [Kit.texto("Campeón", 24, Kit.GRIS), Kit.texto(Partida.club(copa.campeon).nombre, 30, Kit.TINTA, true)]))]))
		else:
			v.add_child(Kit.texto(Liga.RONDAS[copa.vivos.size()], 27, Kit.AZUL, true))
			for i in range(0, copa.vivos.size(), 2):
				v.add_child(_cruce(copa.vivos[i], copa.vivos[i + 1], -1, copa.mio))
		for r in range(copa.rondas.size() - 1, -1, -1):
			var cruces: Array = copa.rondas[r]
			v.add_child(Kit.texto(Liga.RONDAS[cruces.size() * 2], 27, Kit.AZUL, true))
			for x in cruces:
				v.add_child(_cruce(x[0], x[1], x[2], copa.mio))
		c.add_child(caja)
	var falta := []
	if not Partida.c.copas.has("continental"):
		falta.append("A la Copa Continental se llega terminando arriba en una Primera o ganando la Copa del País.")
	if not Partida.c.copas.has("mundial"):
		falta.append("El Mundial se juega al final de cada temporada par. " + ("%s te tiene en la lista." % Partida.club(Partida.seleccion()).nombre if Partida.convocado() else "Para que te llame %s hacen falta más nivel y más fama." % Partida.club(Partida.seleccion()).nombre))
	for t in falta:
		c.add_child(Kit.parrafo(t, 27, Color.WHITE))


func _cruce(a: int, b: int, gana: int, mio: int) -> Control:
	var f := Kit.fila(8)
	for id in [a, b]:
		var l := Kit.renglon(Partida.club(id).nombre, 25, Color(Kit.GRIS, 0.6) if gana >= 0 and gana != id else (Kit.AZUL if id == mio else Kit.TINTA), gana == id or id == mio)
		if id == b:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var e := Kit.escudo(Partida.club(id), 34)
		for x in ([e, l] if id == a else [l, e]):
			f.add_child(x)
	return f


func jugador() -> void:
	m.escenario()
	m.posar("espalda")
	var j: Dictionary = Partida.c.jugador
	var c: VBoxContainer = m.bandeja(j.nombre, ir.bind(centro), 0.64)
	var meta := Partida.falta_xp(j.nivel)
	c.add_child(Kit.fila(8, [Kit.crece(Kit.texto("Nivel %d, %d años" % [j.nivel, j.edad], 27, Kit.TINTA, true)), Kit.texto("Fama %d" % j.fama, 27, Kit.GRIS)]))
	c.add_child(Kit.barra(float(j.xp) / meta, Kit.SOL))
	c.add_child(Kit.texto("%d de %d de experiencia para el nivel %d" % [j.xp, meta, j.nivel + 1], 24, Kit.GRIS))
	c.add_child(Kit.titulo("%d %s para sumar" % [j.puntos, "punto" if j.puntos == 1 else "puntos"] if j.puntos else "Atributos", 34, Kit.AZUL))
	var con := Partida.atributos()
	for k: String in Partida.ATRIBUTOS:
		var extra: int = con[k] - j.at[k]
		var n := Kit.cifra(str(con[k]), 40)
		n.custom_minimum_size.x = 62
		var mas := cuadrado("+", func():
			if Partida.subir(k):
				ir(jugador))
		mas.disabled = j.puntos < 1 or j.at[k] >= 99
		if not mas.disabled:
			Kit.pintar(mas, Kit.SOL, Kit.TINTA)
		c.add_child(Kit.fila(14, [Kit.crece(Kit.colm(4, [Kit.texto(Partida.ATRIBUTOS[k] + (" (+%d de los botines)" % extra if extra else ""), 27, Kit.TINTA, true), Kit.barra(con[k] / 99.0, Kit.AZUL)])), n, mas]))
	c.add_child(Kit.boton("Cambiar aspecto", ir.bind(aspecto), "nube", 28))
	c.add_child(Kit.titulo("Números", 34, Kit.AZUL))
	var s: Dictionary = Partida.c.stats
	var t: Dictionary = Partida.c.total
	for x: Array in [["Partidos", s.pj, t.pj], ["Goles", s.goles, t.goles], ["Asistencias", s.asist, t.asist]]:
		c.add_child(Kit.fila(10, [Kit.crece(Kit.texto(x[0], 28)), Kit.texto("%d esta temporada" % x[1], 26, Kit.GRIS), Kit.cifra(str(x[2]), 34)]))
	c.add_child(Kit.parrafo("Ganó %d, empató %d y perdió %d." % [t.ganados, t.empatados, t.perdidos], 26))


func vitrina() -> void:
	var c: VBoxContainer = m.hoja("Vitrina", ir.bind(centro))
	var tr: Array = Partida.c.trofeos
	if tr.is_empty():
		c.add_child(Kit.parrafo("Todavía no hay copas. Se gana una saliendo campeón de tu liga o ganando la Copa del País.", 30, Color.WHITE))
	var g := Kit.grilla(2, 14)
	for x in tr:
		var p := Kit.panel(Kit.HONDO)
		p.add_child(Kit.col(2, [_solo(Kit.icono("copa", 96, Kit.SOL)), Kit.medio(Kit.titulo(x.nombre, 32, Color.WHITE)), Kit.medio(Kit.parrafo("Temporada %d, %s" % [x.temporada, x.club], 24, Kit.CIELO))]))
		g.add_child(Kit.crece(p))
	c.add_child(g)
	if Partida.c.historia.size():
		c.add_child(Kit.titulo("Temporadas", 36, Color.WHITE))
	for i in range(Partida.c.historia.size() - 1, -1, -1):
		var h: Dictionary = Partida.c.historia[i]
		var p := Kit.panel(Color.WHITE, 18)
		p.add_child(Kit.fila(16, [Kit.cifra(str(h.temporada), 48, Kit.AZUL), Kit.crece(Kit.colm(0, [Kit.texto(h.club, 29, Kit.TINTA, true), Kit.parrafo("%s, puesto %d. %d goles y %d asistencias en %d partidos." % [h.division, h.puesto, h.goles, h.asist, h.pj], 25)]))]))
		c.add_child(p)


# --- Resúmenes ---

## Con el arquero apagado en Ajustes hay una sola práctica, y se entra directo.
func ir_practica() -> void:
	if Partida.ataja():
		ir(practica)
	else:
		m.ir_practica()


## Patear o ponerse los guantes.
func practica() -> void:
	m.escenario()
	m.posar("quieto")
	var c: VBoxContainer = m.bandeja("Práctica", ir.bind(centro if Partida.hay_carrera() else m.inicio.titulo), 0.46)
	for x: Array in [["Patear", "Hacé goles hasta errar tres", "Récord %d" % Partida.d.record_practica, false, "fuerte"], ["Atajar", "Ponete los guantes: tres goles y se termina", "Récord %d" % Partida.d.record_arquero, true, "azul"]]:
		var tinta: Color = Color.WHITE if x[3] else Kit.TINTA
		c.add_child(Kit.tocable(x[0], Kit.fila(18, [Kit.icono("pelota" if not x[3] else "guante", 64, tinta), Kit.crece(Kit.colm(0, [Kit.titulo(x[0], 44, tinta), Kit.renglon(x[1], 26, tinta), Kit.renglon(x[2], 24, tinta)]))]), m.ir_practica.bind(x[3]), x[4], 168))


func fin_practica(r: Dictionary) -> void:
	var arco: bool = r.modo == "arquero"
	m.escenario()
	m.posar(Tienda.COSAS[Partida.d.usa.festejos].pose if r.record else "quieto")
	var c: VBoxContainer = m.bandeja("", Callable(), 0.46)
	c.add_child(Kit.medio(Kit.titulo("%d %s" % [r.goles, ("atajada" if arco else "gol") + ("" if r.goles == 1 else ("s" if arco else "es"))], 84 if arco else 110, Kit.AZUL)))
	c.add_child(Kit.medio(Kit.texto("¡Récord nuevo!" if r.record else "Tu récord es %d" % (Partida.d.record_arquero if arco else Partida.d.record_practica), 32, Kit.TINTA, true)))
	if r.xp:
		c.add_child(Kit.medio(Kit.texto("+%d de experiencia" % r.xp + (". ¡Subiste de nivel!" if r.subio else ""), 28, Kit.GRIS)))
	m.pie([Kit.fila(12, [Kit.boton_icono("casa", ir.bind(centro if Partida.hay_carrera() else m.inicio.titulo), "nube", 112), Kit.crece(Kit.boton("Otra vez", m.ir_practica.bind(arco), "fuerte", 44))])])


func fin_partido(r: Dictionary) -> void:
	if r.trofeo != "":
		Sonido.toca("logro")
		Sonido.toca("gol")
	m.posar(Tienda.COSAS[Partida.d.usa.festejos].pose if r.gano else "quieto", Juego.ropa_mia(r.club, Partida.c.jugador))
	m.plantel(r.club, r.gano or r.trofeo != "")
	var c: VBoxContainer = m.bandeja("", Callable(), 0.62, r.club)
	var rival := Partida.club(r.prox.rival)
	c.add_child(Kit.medio(Kit.titulo("¡Campeón!" if r.trofeo != "" else ("Ganaste" if r.gano else ("Empate" if r.empato else "Perdiste")), 74, Kit.AZUL if r.gano or r.trofeo != "" else Kit.CORAL)))
	if r.trofeo != "":
		c.add_child(Kit.fila(14, [Kit.icono("copa", 60, Kit.SOL.darkened(0.15)), Kit.crece(Kit.colm(0, [Kit.titulo(r.trofeo, 36)]))]))
	var f := Kit.fila(10, [
		Kit.crece(_equipo(r.club if r.prox.local else rival)),
		Kit.cifra("%d - %d" % ([r.favor, r.contra] if r.prox.local else [r.contra, r.favor]), 96),
		Kit.crece(_equipo(rival if r.prox.local else r.club)),
	])
	c.add_child(f)
	if r.penales:
		c.add_child(Kit.medio(Kit.texto("Se definió por penales", 27, Kit.GRIS, true)))
	var datos := [[str(r.goles), "goles"], [str(r.asist), "asist."], ["+%d" % r.xp, "exp."], ["+%d" % r.fama, "fama"]]
	if Partida.ataja():
		datos.insert(2, [str(r.get("atajadas", 0)), "atajadas"])
	var g := Kit.grilla(datos.size(), 8 if datos.size() > 4 else 10)
	for x: Array in datos:
		var p := Kit.panel(Kit.NUBE, 12, 16)
		p.add_child(Kit.col(-6, [Kit.medio(Kit.cifra(x[0], 46, Kit.AZUL)), Kit.medio(Kit.texto(x[1], 24, Kit.GRIS))]))
		g.add_child(Kit.crece(p))
	c.add_child(g)
	if r.subio:
		var p := Kit.panel(Kit.SOL, 16, 16)
		p.add_child(Kit.medio(Kit.texto("¡Nivel %d! Tenés %d puntos para sumar" % [Partida.c.jugador.nivel, Partida.c.jugador.puntos], 28, Kit.TINTA, true)))
		c.add_child(p)
	m.pie([Kit.boton("Seguir", ir.bind(centro), "fuerte", 44)])


func _equipo(club: Dictionary) -> Control:
	return Kit.col(4, [Kit.escudo(club, 96), Kit.medio(Kit.renglon(club.nombre, 24, Kit.TINTA, true))])


func cierre() -> void:
	var x: Dictionary = Partida.c.cierre
	m.escenario()
	m.posar("brazos" if x.pasa == "sube" or x.campeon == Partida.c.club else "quieto")
	var c: VBoxContainer = m.bandeja("Fin de la temporada %d" % Partida.c.temporada, Callable(), 0.66)
	var que: String = {sube = "¡Ascenso a %s!", baja = "Descenso a %s", sigue = "Seguís en %s"}[x.pasa] % Partida.liga().nombre
	c.add_child(Kit.titulo(que, 44, Kit.VERDE if x.pasa == "sube" else (Kit.CORAL if x.pasa == "baja" else Kit.AZUL)))
	c.add_child(Kit.parrafo("Puesto %d en %s. Hiciste %d goles y %d asistencias en %d partidos." % [x.puesto, x.liga, Partida.c.stats.goles, Partida.c.stats.asist, Partida.c.stats.pj], 28, Kit.TINTA))
	c.add_child(Kit.fila(12, [Kit.icono("copa", 44, Kit.SOL.darkened(0.15)), Kit.crece(Kit.renglon("Campeón: " + Partida.club(x.campeon).nombre, 28, Kit.TINTA, true))]))
	if Partida.c.continental:
		c.add_child(Kit.parrafo("Te clasificaste a la Copa Continental.", 28, Kit.AZUL))
	c.add_child(Kit.titulo("¿Dónde seguís?", 36))
	for id: int in [Partida.c.club] + x.ofertas:
		var club := Partida.club(id)
		var l := Partida.liga(id)
		var mio: bool = id == Partida.c.club
		c.add_child(Kit.tocable("seguir%d" % id, Kit.fila(18, [Kit.escudo(club, 80), Kit.crece(Kit.colm(0, [Kit.renglon(("Quedarme en " if mio else "") + club.nombre, 30, Kit.TINTA, true), Kit.renglon("%s, fuerza %d" % [l.nombre, club.fuerza], 25, Kit.TINTA if mio else Kit.GRIS), Kit.renglon("%s, %s" % [club.estadio, club.ciudad], 23, Kit.TINTA if mio else Kit.GRIS)]))]), func():
			Partida.seguir(id)
			ir(centro), "fuerte" if mio else "nube", 138))
