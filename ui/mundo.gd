class_name Mundo
extends Pantalla
## Todos los equipos: países, ligas, la ficha de cada club con su estadio, y el editor.

var _liga := ""


func paises() -> void:
	m.sin_modelo()
	var c: VBoxContainer = m.hoja("Equipos", Callable(), "mundo")
	c.add_child(Kit.parrafo("%d equipos, cada uno con su estadio. Tocá uno para verlo desde el aire o cambiarle los colores." % Equipos.cuantos(), 27, Color.WHITE))
	var g := Kit.grilla(2, 12)
	for pais: String in Equipos.paises():
		var ligas := Equipos.ligas_de(pais)
		var cuantos := 0
		for l in ligas:
			cuantos += Equipos.de_liga(l.id).size()
		g.add_child(_pais(pais, "%d clubes" % cuantos, func():
			_liga = ligas[0].id
			ir(liga)))
	var sel := _pais("Selecciones", "%d países" % Equipos.de_liga("sel").size(), func():
		_liga = "sel"
		ir(liga))
	g.add_child(sel)
	c.add_child(g)


func _pais(nombre: String, dice: String, cb: Callable) -> Control:
	var id := Equipos.de_liga("sel").filter(func(i): return Equipos.original(i).nombre == nombre)
	var dibujo: Control = Kit.escudo(Partida.club_libre(id[0]), 72) if id.size() else Kit.icono("mundo", 72, Kit.AZUL)
	return Kit.crece(Kit.tocable(nombre, Kit.fila(14, [dibujo, Kit.crece(Kit.colm(-2, [Kit.renglon(nombre, 29, Kit.TINTA, true), Kit.renglon(dice, 24, Kit.GRIS)]))]), cb, "claro", 124))


func liga() -> void:
	m.sin_modelo()
	var l := Equipos.liga(_liga)
	var c: VBoxContainer = m.hoja(l.nombre if _liga == "sel" else l.pais, ir.bind(paises))
	var hermanas := Equipos.ligas_de(l.pais) if _liga != "sel" else []
	if hermanas.size() > 1:
		var tabs := Kit.fila(8)
		for h: Dictionary in hermanas:
			tabs.add_child(Kit.crece(Kit.boton(h.nombre, func():
				_liga = h.id
				ir(liga), "claro" if h.id == _liga else "hondo", 24)))
		c.add_child(tabs)
	var ids: Array = Partida.c.ligas[_liga].duplicate() if Partida.hay_carrera() and _liga != "sel" else Equipos.de_liga(_liga).duplicate()
	ids.sort_custom(func(a, b): return Partida.club_libre(a).nombre.naturalnocasecmp_to(Partida.club_libre(b).nombre) < 0)
	var g := Kit.grilla(3, 12)
	for id: int in ids:
		var x := Partida.club_libre(id)
		g.add_child(Kit.crece(Kit.tocable(x.nombre, Kit.colm(6, [Kit.escudo(x, 96), Kit.medio(Kit.renglon(x.nombre, 24, Kit.TINTA, true))]), ir.bind(club.bind(id, liga)), "claro", 190)))
	c.add_child(g)


func club(id: int, volver: Callable) -> void:
	var x := Partida.club_libre(id)
	m.juego.cancha.armar(x, id % 3)
	m.ver_estadio()
	var c: VBoxContainer = m.bandeja("", Callable(), 0.4, x)
	c.add_child(Kit.fila(18, [Kit.escudo(x, 118), Kit.crece(Kit.colm(0, [Kit.titulo(x.nombre, 46), Kit.renglon((Partida.liga(id) if Partida.hay_carrera() else Equipos.liga(x.liga)).nombre, 27, Kit.GRIS)]))]))
	var p := Kit.panel(Kit.NUBE, 18, 16)
	p.add_child(Kit.col(4, [renglon_dato("Estadio", x.estadio), renglon_dato("Ciudad", x.ciudad), renglon_dato("Capacidad", "%d.000" % x.cabe), renglon_dato("Fuerza", str(x.fuerza))]))
	c.add_child(p)
	m.pie([Kit.fila(12, [Kit.boton_icono("volver", ir.bind(volver), "nube", 100), Kit.crece(Kit.boton("Editar club", ir.bind(editar.bind(id, volver)), "azul", 32))])])


const PALETA := ["ffffff", "17181c", "8a93a3", "d7263d", "8e1b2c", "ff7a1a", "ffd23f", "87a330", "1b7f3b", "0b6e8a", "59b7e8", "1f4fd8", "14213d", "5b2a86", "f2a7c0", "7a4a2b"]
const DIBUJOS := ["Lisa", "Bastones", "Banda cruzada", "Mitades", "Aros", "Franja", "Uve", "Franja al medio", "Rayas finas", "Mangas", "Cuartos", "Hombros", "Diagonal"]


func editar(id: int, volver: Callable) -> void:
	var x: Dictionary = Partida.d.clubes[id]
	var maniqui := {piel = Partida.PIELES[1], pelo = Partida.PELOS[0], numero = 10}
	maniqui.merge(Juego.ropa(x))
	m.posar("espalda", maniqui)
	var c: VBoxContainer = m.bandeja("Editar club", func():
		Partida.guardar()
		ir(club.bind(id, volver)), 0.64, x)
	var e := Kit.escudo(x, 92)
	var nombre := LineEdit.new()
	nombre.text = x.nombre
	nombre.max_length = 22
	nombre.custom_minimum_size.y = 84
	nombre.text_changed.connect(func(t: String):
		if t.strip_edges() != "":
			x.nombre = t.strip_edges())
	var sigla := LineEdit.new()
	sigla.text = x.sigla
	sigla.max_length = 3
	sigla.custom_minimum_size = Vector2(120, 84)
	sigla.text_changed.connect(func(t: String):
		if t.strip_edges() != "":
			x.sigla = t.strip_edges().to_upper()
			e.queue_redraw())
	c.add_child(Kit.fila(12, [e, Kit.crece(nombre), sigla]))
	for k: String in ["c1", "c2"]:
		c.add_child(Kit.texto("Color principal" if k == "c1" else "Segundo color", 28, Kit.TINTA, true))
		var g := Kit.grilla(8, 8)
		for hex: String in PALETA:
			g.add_child(muestra(hex, x[k] == hex, func():
				x[k] = hex
				for y in Liga.EXTRAS:
					x.erase(y)
				ir(editar.bind(id, volver))))
		c.add_child(g)
	c.add_child(Kit.texto("Dibujo", 28, Kit.TINTA, true))
	var f := Kit.grilla(3, 8)
	for i in DIBUJOS.size():
		f.add_child(Kit.crece(Kit.boton(DIBUJOS[i], func():
			x.dibujo = i
			ir(editar.bind(id, volver)), "azul" if x.dibujo == i else "nube", 24)))
	c.add_child(f)
	c.add_child(Kit.boton("Volver a los colores de siempre", func():
		Partida.pintar(x, Equipos.original(id))
		ir(editar.bind(id, volver)), "nube", 27))
