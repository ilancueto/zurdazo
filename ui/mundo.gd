class_name Mundo
extends Pantalla
## Todos los equipos: países, ligas, la ficha de cada club con su estadio, y el editor.

var _liga := ""


func paises() -> void:
	m.sin_modelo()
	var c: VBoxContainer = m.hoja("Equipos", Callable(), "mundo")
	c.add_child(Kit.parrafo("%d equipos, cada uno con su estadio. Tocá uno para verlo desde el aire o cambiarle los colores." % Equipos.cuantos(), 27, Color.WHITE))
	c.add_child(Kit.boton("Poner escudos con mis imágenes", _pedir_imagenes.bind(-1, ir.bind(paises)), "claro", 27))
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
	c.add_child(Kit.boton("Poner escudos con mis imágenes", _pedir_imagenes.bind(-1, ir.bind(liga)), "claro", 27))
	c.add_child(_tocar_clubes(ids, func(id): ir(club.bind(id, liga))))


func _tocar_clubes(ids: Array, cb: Callable) -> Control:
	var g := Kit.grilla(3, 12)
	for id: int in ids:
		var x := Partida.club_libre(id)
		g.add_child(Kit.crece(Kit.tocable(x.nombre, Kit.colm(6, [Kit.escudo(x, 96), Kit.medio(Kit.renglon(x.nombre, 24, Kit.TINTA, true))]), cb.bind(id), "claro", 190)))
	return g


var _sueltas := [] ## imágenes que no se supo de quién son


## Una por una: se ve la imagen y se toca de qué club es.
func asignar(listo: Callable) -> void:
	if _sueltas.is_empty():
		listo.call()
		return
	m.sin_modelo()
	if _liga == "":
		_liga = Partida.club().liga if Partida.hay_carrera() else Equipos.ligas_de("Argentina")[0].id
	var sigue := ir.bind(asignar.bind(listo))
	var c: VBoxContainer = m.hoja("¿De quién es?", func():
		_sueltas.clear()
		listo.call())
	var foto := TextureRect.new()
	foto.texture = ImageTexture.create_from_image(_sueltas[0])
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	foto.custom_minimum_size = Vector2(170, 170)
	c.add_child(Kit.fila(18, [foto, Kit.crece(Kit.colm(8, [
		Kit.parrafo("Tocá el club de este escudo." + (" Quedan %d." % _sueltas.size() if _sueltas.size() > 1 else ""), 28, Color.WHITE),
		Kit.boton("Saltear", func():
			_sueltas.pop_front()
			sigue.call(), "hondo", 26)]))]))
	var ligas: Array = Equipos.paises().reduce(func(a, p): return a + Equipos.ligas_de(p), []) + [Equipos.liga("sel")]
	var nombres: Array = ligas.map(func(l): return l.nombre if l.id == "sel" else "%s, %s" % [l.pais, l.nombre])
	var cual: int = maxi(0, ligas.find_custom(func(l): return l.id == _liga))
	var p := Kit.panel(Kit.BLANCO, 18, 10)
	p.add_child(Kit.fila(10, flechas(nombres, cual, func(i):
		_liga = ligas[i].id
		sigue.call(), 420.0)))
	c.add_child(p)
	var ids: Array = Equipos.de_liga(_liga).duplicate()
	ids.sort_custom(func(a, b): return Partida.club_libre(a).nombre.naturalnocasecmp_to(Partida.club_libre(b).nombre) < 0)
	c.add_child(_tocar_clubes(ids, func(id):
		Escudos.poner(id, _sueltas.pop_front())
		Partida.guardar()
		sigue.call()))


func club(id: int, volver: Callable) -> void:
	var x := Partida.club_libre(id)
	m.juego.cancha.armar(x, 0)
	m.ver_estadio()
	var c: VBoxContainer = m.bandeja("", Callable(), 0.4, x)
	c.add_child(Kit.fila(18, [Kit.escudo(x, 118), Kit.crece(Kit.colm(0, [Kit.titulo(x.nombre, 46), Kit.renglon((Partida.liga(id) if Partida.hay_carrera() else Equipos.liga(x.liga)).nombre, 27, Kit.GRIS)]))]))
	var p := Kit.panel(Kit.NUBE, 18, 16)
	p.add_child(Kit.col(4, [renglon_dato("Estadio", x.estadio), renglon_dato("Ciudad", x.ciudad), renglon_dato("Capacidad", "%d.000" % x.cabe), renglon_dato("Fuerza", str(x.fuerza))]))
	c.add_child(p)
	m.pie([Kit.fila(12, [Kit.boton_icono("volver", ir.bind(volver), "nube", 100), Kit.crece(Kit.boton("Poner escudo", _pedir_imagenes.bind(id, ir.bind(club.bind(id, volver))), "nube", 30)), Kit.crece(Kit.boton("Editar club", ir.bind(editar.bind(id, volver)), "azul", 30))])])


func simbolos(id: int, volver: Callable) -> void:
	m.sin_modelo()
	var x: Dictionary = Partida.d.clubes[id]
	var c: VBoxContainer = m.hoja("Símbolo", ir.bind(editar.bind(id, volver)))
	var g := Kit.grilla(5, 10)
	for s: String in Escudos.SIMBOLOS:
		var y := x.duplicate()
		y.simbolo = s
		y.erase("id") # así no aparece la imagen propia
		g.add_child(Kit.crece(Kit.tocable("simbolo " + s, Carrera._al_medio(Kit.escudo(y, 92)), func():
			x.simbolo = s
			ir(editar.bind(id, volver)), "fuerte" if s == x.simbolo else "claro", 128)))
	c.add_child(g)


var _al_llegar: JavaScriptObject


## Escudos con imágenes de quien juega. `id` -1: varias a la vez, y el nombre de cada archivo dice de qué equipo es.
func _pedir_imagenes(id: int, listo: Callable) -> void:
	var van := [0, []]
	var llega := func(archivo: String, bytes: PackedByteArray):
		var de := id if id >= 0 else Escudos.equipo_del_archivo(archivo, Partida.d.clubes, Equipos.de_liga(_liga) if _liga != "" else [])
		var img := Escudos.imagen(bytes)
		if de >= 0 and Escudos.poner(de, img):
			van[0] += 1
		elif de < 0 and img:
			_sueltas.append(img)
		else:
			van[1].append(archivo)
	var fin := func() -> String:
		Partida.guardar()
		var t: String = "Listo: %d %s." % [van[0], "escudo puesto" if van[0] == 1 else "escudos puestos"]
		if _sueltas.size():
			t += " Hay %d que no sé de qué club %s: cerrá esto y tocá de quién %s." % ([1, "es", "es"] if _sueltas.size() == 1 else [_sueltas.size(), "son", "es cada uno"])
			ir(asignar.bind(listo))
		else:
			listo.call()
		if van[1].size():
			t += " No pude usar: " + ", ".join(van[1].slice(0, 6)) + (" y %d más." % (van[1].size() - 6) if van[1].size() > 6 else ".")
		van[0] = 0
		van[1] = []
		return t
	if OS.has_feature("web"):
		_al_llegar = JavaScriptBridge.create_callback(func(a):
			if str(a[0]) == "":
				var bien: bool = id >= 0 and van[0] > 0
				var t: String = fin.call()
				if bien: # uno solo y salió: a verlo
					JavaScriptBridge.get_interface("window").zurdazoCargado(true)
				else:
					JavaScriptBridge.get_interface("window").zurdazoDice(t)
			else:
				llega.call(str(a[0]), Marshalls.base64_to_raw(str(a[1]))))
		JavaScriptBridge.get_interface("window").zurdazoImagenes(id < 0, Partida.club_libre(maxi(id, 0)).nombre, _al_llegar)
		return
	var f := FileDialog.new()
	f.use_native_dialog = true
	f.access = FileDialog.ACCESS_FILESYSTEM
	f.file_mode = FileDialog.FILE_MODE_OPEN_FILES if id < 0 else FileDialog.FILE_MODE_OPEN_FILE
	f.filters = ["*.png,*.jpg,*.jpeg,*.webp;Imágenes"]
	var toma := func(rutas: PackedStringArray):
		for r in rutas:
			llega.call(r.get_file(), FileAccess.get_file_as_bytes(r))
		print(fin.call())
		f.queue_free()
	f.files_selected.connect(toma)
	f.file_selected.connect(func(r): toma.call(PackedStringArray([r])))
	m.add_child(f)
	f.popup_centered_ratio(0.8)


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
	if Escudos.propio(x):
		c.add_child(Kit.boton("Volver al escudo dibujado", func():
			Escudos.sacar(id)
			Partida.guardar()
			ir(editar.bind(id, volver)), "nube", 27))
	else:
		c.add_child(opcion("Forma del escudo", flechas(Escudos.MARCOS, Escudos.marco(x), func(i):
			x.marco = i
			e.queue_redraw())))
		c.add_child(Kit.fila(10, [
			Kit.crece(Kit.boton("Cambiar símbolo", ir.bind(simbolos.bind(id, volver)), "azul", 27)),
			Kit.crece(Kit.boton("Usar una imagen", _pedir_imagenes.bind(id, ir.bind(editar.bind(id, volver))), "nube", 27)),
		]))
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
