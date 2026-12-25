extends Node3D
## Une la escena 3D con las pantallas.

var juego := Juego.new()
var partido: Partido
var capa := CanvasLayer.new()
var raiz := Control.new()
var pantalla: Control
var hud: Hud
var modelo: Figura
var actual := Callable()
var _pose := "quieto"
var _t := 0.0
var _franja := Vector2(0.27, 0.62)
var _era_vertical := true
var _borrador := {}
var _rubro := "botines"
var _tab_div := -1


func _ready() -> void:
	get_window().min_size = Vector2i(320, 480)
	add_child(juego)
	partido = Partido.new(juego)
	add_child(partido)
	add_child(capa)
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.theme = Kit.tema()
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(raiz)
	calidad()
	_escenario()
	partido.termino.connect(_resumen)
	get_viewport().size_changed.connect(_cambio_tamaño)
	_era_vertical = vertical()
	ir(titulo)


func vertical() -> bool:
	var s := get_viewport().get_visible_rect().size
	return s.y > s.x


func _cambio_tamaño() -> void:
	calidad()
	if juego.estado == Juego.ESPERA:
		juego._a_camara(juego._camara_juego(), juego._fov())
	if vertical() != _era_vertical:
		_era_vertical = vertical()
		if pantalla and not actual.is_null():
			ir(actual)


## En automático, si el equipo no llega a 40 cuadros por segundo baja de a poco la resolución de la escena.
var _ahorro := 1.0
var _lento := 0.0


func _cuidar_fluidez(dt: float) -> void:
	if Partida.d.ajustes.calidad >= 0 or _t < 6.0 or _ahorro <= 0.5:
		return
	_lento = _lento + dt if Engine.get_frames_per_second() < 40.0 else 0.0
	if _lento > 2.5:
		_lento = 0.0
		_ahorro *= 0.84
		calidad()


func calidad() -> void:
	var q: int = Partida.d.ajustes.calidad
	if q < 0:
		q = 0 if OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile") else 1
	juego.cancha.sombras = q == 1
	juego.cancha.sol.shadow_enabled = q == 1
	var alto := maxf(1.0, get_window().size.y)
	get_viewport().scaling_3d_scale = clampf((1500.0 if q == 1 else 900.0) / alto * _ahorro, 0.35, 1.0)
	get_viewport().msaa_3d = Viewport.MSAA_2X if q == 1 else Viewport.MSAA_DISABLED


func _escenario() -> void:
	if Partida.hay_carrera():
		var c := Partida.club()
		juego.vestir(Juego.ropa_mia(c, Partida.c.jugador), c)
		juego.cancha.armar(3 - Partida.division(), 1, c.c1, c.c2)
	else:
		juego.vestir({c1 = "1437c9", c2 = "f4f1ea", dibujo = 2, piel = Partida.PIELES[1], pelo = Partida.PELOS[0], numero = 11, bot1 = "ff4b3e", bot2 = "ffffff"}, {c1 = "ff4b3e", c2 = "f4f1ea", dibujo = 0})
		juego.cancha.armar(1, 1, "1437c9", "ff4b3e")


# --- Modelo 3D detrás de los menús ---

func posar(pose := "quieto", ropa := {}) -> void:
	_pose = pose
	if modelo:
		modelo.queue_free()
	if ropa.is_empty():
		ropa = juego.equipo
	modelo = Figura.new(ropa)
	modelo.position = Vector3(0, 0, 14)
	add_child(modelo)
	juego.pelota.position = Vector3(-0.42, 0.11, 14.35)
	juego._pone_pelota(juego.pelota.position)


func _process(dt: float) -> void:
	_t += dt
	_cuidar_fluidez(dt)
	if OS.is_debug_build() and OS.has_feature("web"):
		_espiar()
	if not modelo:
		return
	match _pose:
		"quieto":
			modelo.poner(Figura.quieto(_t))
		"espalda":
			modelo.poner(Figura.quieto(_t))
		_:
			modelo.poner(Figura.festejo(_pose, fmod(_t, 3.0)))
	modelo.rotation.y = PI + 0.35 + sin(_t * 0.5) * 0.3 + (PI if _pose == "espalda" else 0.0)
	var cam := juego.camara
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.fov = 40.0
	# El jugador entra justo en la franja libre de la pantalla.
	var franja := _franja if vertical() else Vector2(0.06, 0.94)
	var lejos := 2.15 / (0.728 * (franja.y - franja.x))
	var alto := 0.728 * lejos
	var centro_y := 0.95 - (0.5 - (franja.x + franja.y) / 2.0) * alto
	cam.transform = Transform3D(Basis(), Vector3(sin(_t * 0.12) * 0.5, maxf(0.75, centro_y + 0.12 * lejos), 14 + lejos)).looking_at(Vector3(0, centro_y, 14))
	cam.h_offset = 0.0 if vertical() else 1.4


func _sin_modelo() -> void:
	juego.camara.h_offset = 0.0
	if modelo:
		modelo.queue_free()
		modelo = null


# --- Armado de pantallas ---

func ir(cual: Callable) -> void:
	var igual: bool = not actual.is_null() and actual.get_method() == cual.get_method()
	var bajado := 0
	if igual and pantalla and pantalla.has_meta("lista"):
		bajado = pantalla.get_meta("lista").scroll_vertical
	actual = cual
	if pantalla:
		pantalla.queue_free()
		pantalla = null
	cual.call()
	if bajado and pantalla and pantalla.has_meta("lista"):
		# Se rehízo la misma pantalla: queda donde estaba.
		var s: ScrollContainer = pantalla.get_meta("lista")
		await get_tree().process_frame
		if is_instance_valid(s):
			s.scroll_vertical = bajado


func _nueva(modal := false) -> Control:
	var p := Control.new()
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.mouse_filter = Control.MOUSE_FILTER_STOP if modal else Control.MOUSE_FILTER_IGNORE
	raiz.add_child(p)
	pantalla = p
	return p


## Hoja con encabezado y contenido con desplazamiento. `alto`: qué parte de la pantalla tapa en vertical.
func hoja(tit: String, volver := Callable(), alto := 1.0) -> VBoxContainer:
	var p := _nueva(true)
	_franja = Vector2(0.03, maxf(0.3, 1.0 - alto - 0.01))
	var fondo := Panel.new()
	var estilo := Kit.caja(Kit.CREMA, 0, 0)
	if alto < 1.0 and vertical():
		estilo.corner_radius_top_left = 34
		estilo.corner_radius_top_right = 34
	fondo.add_theme_stylebox_override("panel", estilo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if alto < 1.0:
		if vertical():
			fondo.anchor_top = 1.0 - alto
		else:
			fondo.anchor_left = 0.5
	p.add_child(fondo)
	var ancho := get_viewport().get_visible_rect().size.x * (0.5 if alto < 1.0 and not vertical() else 1.0)
	var lado := maxf(28.0, (ancho - (760.0 if alto < 1.0 or vertical() else 900.0)) / 2.0)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for l: String in ["left", "right"]:
		m.add_theme_constant_override("margin_" + l, int(lado))
	m.add_theme_constant_override("margin_top", 26)
	m.add_theme_constant_override("margin_bottom", 20)
	fondo.add_child(m)
	var c := Kit.col(18)
	m.add_child(c)
	var cab := Kit.fila(18)
	if not volver.is_null():
		var b := Kit.boton("‹", volver, "claro", 48)
		b.custom_minimum_size = Vector2(84, 84)
		cab.add_child(b)
	if tit != "":
		var l := Kit.titulo(tit, 50)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cab.add_child(Kit.crece(l))
	if cab.get_child_count():
		c.add_child(cab)
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.scroll_deadzone = 14
	c.add_child(s)
	var dentro := Kit.col(16)
	s.add_child(dentro)
	pantalla.set_meta("columna", c)
	pantalla.set_meta("lista", s)
	return dentro


## Botones fijos debajo de la lista.
func pie(botones: Array) -> void:
	var c: VBoxContainer = pantalla.get_meta("columna")
	for b in botones:
		c.add_child(b)


# --- Título ---

func titulo() -> void:
	Sonido.ambiente(false)
	_escenario()
	posar("quieto")
	_franja = Vector2(0.27, 0.62)
	var p := _nueva()
	var v := vertical()
	var marca := Kit.col(0)
	var t := Kit.titulo("ZURDAZO", 150 if v else 128, Color.WHITE)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.add_theme_constant_override("outline_size", 26)
	t.add_theme_color_override("font_outline_color", Kit.TINTA)
	var s := Kit.texto("Dibujá el tiro. Hacé carrera.", 34, Color.WHITE, true)
	s.add_theme_constant_override("outline_size", 12)
	s.add_theme_color_override("font_outline_color", Kit.TINTA)
	marca.add_child(Kit.medio(t))
	marca.add_child(Kit.medio(s))
	p.add_child(marca)
	marca.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	marca.offset_top = 60
	var menu := Kit.col(16)
	if Partida.hay_carrera():
		menu.add_child(Kit.boton("Seguir carrera", ir.bind(centro), "fuerte", 40))
	else:
		menu.add_child(Kit.boton("Empezar carrera", _crear, "fuerte", 40))
	menu.add_child(Kit.boton("El Camino · %d de %d estrellas" % [Partida.total_estrellas(), Camino.NIVELES.size() * 3] if Partida.total_estrellas() else "El Camino", ir.bind(camino), "lima", 34))
	menu.add_child(Kit.boton("Práctica", _ir_practica, "azul"))
	menu.add_child(Kit.fila(16, [Kit.crece(Kit.boton("Tienda", ir.bind(tienda.bind(titulo)), "claro")), Kit.crece(Kit.boton("Ajustes", ir.bind(ajustes.bind(titulo)), "claro"))]))
	menu.add_child(Kit.boton("Cómo se juega", ir.bind(ayuda), "claro"))
	p.add_child(menu)
	if v:
		menu.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		menu.offset_left = 48
		menu.offset_right = -48
	else:
		marca.anchor_left = 0.5
		menu.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		menu.anchor_left = 0.55
		menu.anchor_right = 0.95
	menu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	menu.offset_bottom = -44


func ayuda() -> void:
	var c := hoja("Cómo se juega", ir.bind(titulo))
	for x: Array in [
		["Patear", "Apoyá el dedo en la pelota y dibujá hasta el arco. Donde termina el trazo, ahí va."],
		["Dar efecto", "Dibujá una curva: la pelota sale hacia ese lado y vuelve. Sirve para esquivar la barrera."],
		["Potencia", "Cuanto más rápido dibujás, más fuerte sale. Si te pasás, se levanta."],
		["Pasar", "Terminá el trazo sobre un compañero. Si después es gol, sumás una asistencia."],
		["Conducir", "Terminá el trazo en el pasto libre y corrés con la pelota hasta ahí. Si un rival está cerca, te la saca."],
		["El Camino", "Treinta jugadas armadas, del potrero a la final. Cada una tiene tres estrellas y se repite las veces que quieras."],
		["El arquero", "Tarda en reaccionar y se confunde con el efecto. Pero si repetís el mismo lugar, te estudia."],
	]:
		var p := Kit.panel()
		p.add_child(Kit.col(6, [Kit.titulo(x[0], 36, Kit.AZUL), Kit.parrafo(x[1], 29, Kit.TINTA)]))
		c.add_child(p)


# --- El Camino ---

func camino() -> void:
	_sin_modelo()
	var c := hoja("El Camino", ir.bind(titulo))
	c.add_child(Kit.parrafo("Del potrero a la final. Cada nivel es una jugada con tres estrellas: el gol abre el que sigue y las otras las podés juntar en varios intentos, sin límite."))
	for k in Camino.CAPITULOS.size():
		var cap: Dictionary = Camino.CAPITULOS[k]
		var ids := Camino.de(k)
		var suma := 0
		for n in ids:
			suma += Partida.estrellas(n).reduce(func(a, b): return a + b)
		var caja := Kit.panel()
		var v := Kit.col(14)
		caja.add_child(v)
		v.add_child(Kit.fila(14, [Kit.escudo(cap.club, 62), Kit.crece(_centrado(Kit.col(0, [Kit.titulo(cap.nombre, 38, Kit.AZUL), Kit.texto("%d de %d estrellas" % [suma, ids.size() * 3], 25, Kit.GRIS)])))]))
		var g := GridContainer.new()
		g.columns = 3
		g.add_theme_constant_override("h_separation", 12)
		g.add_theme_constant_override("v_separation", 12)
		v.add_child(g)
		for n: int in ids:
			var abierto := Partida.nivel_abierto(n)
			var e := Partida.estrellas(n)
			var b := Kit.boton("", ir.bind(paso.bind(n)), "lima" if abierto and e[0] == 0 else "claro")
			b.name = "nivel%d" % (n + 1)
			b.disabled = not abierto
			b.custom_minimum_size.y = 128
			var fondo := Kit.caja(Kit.CREMA if abierto and e[0] else (Kit.LIMA if abierto else Color("d5d9e6")), 16, 10)
			for x in ["normal", "hover", "disabled"]:
				b.add_theme_stylebox_override(x, fondo)
			var filas := Kit.fila(4)
			filas.alignment = BoxContainer.ALIGNMENT_CENTER
			for i in 3:
				filas.add_child(Kit.estrella(e[i] > 0, 34))
			var d := Kit.col(2, [Kit.medio(Kit.titulo(str(n + 1), 48, Kit.TINTA if abierto else Color(Kit.TINTA, 0.4))), filas])
			d.alignment = BoxContainer.ALIGNMENT_CENTER
			d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			b.add_child(d)
			g.add_child(Kit.crece(b))
		c.add_child(caja)


func _estrellas_nivel(n: int, prendidas: Array) -> Control:
	var p := Kit.panel()
	var v := Kit.col(12)
	var pide := Camino.objetivos(n)
	for i in 3:
		var t := Kit.parrafo(Camino.texto(pide[i]), 31, Kit.TINTA)
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		v.add_child(Kit.fila(16, [Kit.estrella(prendidas[i] > 0, 50), t]))
	p.add_child(v)
	return p


func _ropa_camino(n: int) -> Dictionary:
	return Juego.ropa_mia(Camino.capitulo(n).club, Partida.c.jugador if Partida.hay_carrera() else {peinado = "jopo"})


func paso(n: int) -> void:
	var cap := Camino.capitulo(n)
	juego.cancha.armar(cap.cancha, cap.hora, cap.club.c1, cap.club.c2)
	posar("espalda" if n % 2 else "quieto", _ropa_camino(n))
	var c := hoja("", Callable(), 0.6)
	c.add_child(Kit.texto("%s · nivel %d" % [cap.nombre, n + 1], 27, Kit.GRIS, true))
	c.add_child(Kit.titulo(Camino.NIVELES[n][1], 54))
	c.add_child(Kit.parrafo(Camino.NIVELES[n][2], 31, Kit.TINTA))
	c.add_child(_estrellas_nivel(n, Partida.estrellas(n)))
	pie([Kit.boton("Jugar", _ir_camino.bind(n), "fuerte", 40), Kit.boton("Niveles", ir.bind(camino), "claro")])


func _ir_camino(n: int) -> void:
	if pantalla:
		pantalla.queue_free()
		pantalla = null
	actual = Callable()
	_sin_modelo()
	_poner_hud()
	partido.arrancar_camino(n)
	if not Sonido.sonando():
		Sonido.ambiente(true, juego.cancha.nivel / 3.0)


func fin_camino(r: Dictionary) -> void:
	var n: int = r.nivel
	var gol: bool = r.jugada.resultado == "gol"
	var nuevas := 0
	for i in 3:
		nuevas += int(r.estrellas[i] > r.antes[i])
	if nuevas:
		Sonido.toca("logro")
	posar("brazos" if gol else "quieto", _ropa_camino(n))
	var c := hoja("", Callable(), 0.64)
	var tiene := Partida.estrellas(n)
	c.add_child(Kit.medio(Kit.titulo("¡Gol!" if gol else {atajada = "La atajó", palo = "¡Palo!", afuera = "Afuera", bloqueado = "La taparon", cortado = "Cortaron el pase", robada = "Te la sacaron"}.get(r.jugada.resultado, "Casi"), 72, Kit.CORAL if gol else Kit.TINTA)))
	var dice := "%d km/h" % r.jugada.kmh if gol else "Probá de nuevo: los intentos no se gastan."
	if nuevas:
		dice += " · %d %s" % [nuevas, "estrella nueva" if nuevas == 1 else "estrellas nuevas"]
	c.add_child(Kit.medio(Kit.texto(dice, 28, Kit.GRIS, true)))
	c.add_child(_estrellas_nivel(n, tiene))
	var ultimo := n + 1 >= Camino.NIVELES.size()
	if ultimo and gol:
		c.add_child(Kit.medio(Kit.parrafo("Del potrero a campeón del mundo. Juntaste %d de %d estrellas." % [Partida.total_estrellas(), Camino.NIVELES.size() * 3], 30, Kit.AZUL)))
	var abajo := []
	if tiene[0] and not ultimo:
		abajo.append(Kit.boton("Siguiente nivel", ir.bind(paso.bind(n + 1)), "fuerte", 38))
	abajo.append(Kit.boton("Otra vez", _ir_camino.bind(n), "azul" if tiene[0] else "fuerte", 34))
	abajo.append(Kit.boton("Niveles", ir.bind(camino), "claro"))
	pie(abajo)


# --- Crear jugador ---

func _crear() -> void:
	_borrador = {nombre = _nombre_al_azar(), numero = 10, piel = 1, pelo = 0, peinado = "jopo", cara = 0, barba = 0, club = 24 + randi() % 8}
	ir(crear)


static func _nombre_al_azar() -> String:
	var n := ["Nico", "Tomi", "Lauti", "Bruno", "Santi", "Fede", "Joaco", "Mateo", "Luca", "Cami", "Juli", "Sol", "Mili", "Abril", "Ro"]
	var a := ["Paredón", "Luján", "Quiroz", "Bravo", "Ledesma", "Funes", "Roldán", "Arce", "Vidal", "Peralta", "Sosa", "Molina"]
	return n[randi() % n.size()] + " " + a[randi() % a.size()]


func _posar_borrador() -> void:
	var r := Juego.ropa_mia(Partida.club_libre(_borrador.club), _borrador)
	posar(_pose, r)


func crear() -> void:
	_pose = "quieto"
	_posar_borrador()
	var c := hoja("Tu jugador", ir.bind(titulo), 0.62)
	var nombre := LineEdit.new()
	nombre.text = _borrador.nombre
	nombre.max_length = 18
	nombre.placeholder_text = "Nombre"
	nombre.custom_minimum_size.y = 84
	nombre.text_changed.connect(func(t): _borrador.nombre = t)
	var otro := Kit.boton("Otro", func():
		_borrador.nombre = _nombre_al_azar()
		nombre.text = _borrador.nombre, "claro")
	otro.custom_minimum_size.x = 130
	c.add_child(Kit.fila(12, [Kit.crece(nombre), otro]))
	var num := Kit.titulo(str(_borrador.numero), 46)
	num.custom_minimum_size.x = 90
	var suma := func(d: int):
		_borrador.numero = wrapi(_borrador.numero + d, 2, 100)
		num.text = str(_borrador.numero)
		_pose = "espalda"
		_posar_borrador()
	c.add_child(_renglon("Número", [_cuadrado("−", suma.bind(-1)), Kit.medio(num), _cuadrado("+", suma.bind(1))]))
	c.add_child(Kit.texto("Tu primer club, en la Metropolitana", 28, Kit.GRIS, true))
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	for id in range(24, 32):
		var b := Kit.boton("", func():
			_borrador.club = id
			_pose = "quieto"
			ir(crear), "lima" if id == _borrador.club else "claro")
		b.custom_minimum_size = Vector2(0, 128)
		var e := Kit.escudo(Partida.club_libre(id), 78)
		e.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		e.position = -e.custom_minimum_size / 2
		b.add_child(e)
		g.add_child(Kit.crece(b))
	c.add_child(g)
	c.add_child(Kit.medio(Kit.texto(Partida.club_libre(_borrador.club).nombre, 30, Kit.TINTA, true)))
	_rasgos(c, _borrador, crear, _posar_borrador)
	pie([Kit.boton("Firmar", func():
		var n: String = _borrador.nombre.strip_edges()
		var j := _borrador.duplicate()
		j.erase("club")
		j.nombre = n if n != "" else "Zurdo"
		Partida.empezar(j, _borrador.club)
		_escenario()
		ir(centro), "fuerte", 38)])


func _cuadrado(t: String, cb: Callable) -> Button:
	var b := Kit.boton(t, cb, "claro", 40)
	b.custom_minimum_size = Vector2(84, 84)
	return b


func _renglon(t: String, cosas: Array) -> Control:
	var f := Kit.fila(10)
	f.add_child(Kit.crece(Kit.texto(t, 30, Kit.TINTA, true)))
	for x in cosas:
		f.add_child(x)
	return f


## Piel, pelo, peinado, cara y barba. Sirve para crear y para cambiar después.
func _rasgos(c: Control, quien: Dictionary, pantalla_: Callable, posar_: Callable) -> void:
	for x: Array in [["Piel", Partida.PIELES, "piel"], ["Pelo", Partida.PELOS, "pelo"]]:
		var botones := []
		for i in x[1].size():
			botones.append(_muestra(x[1][i], i == quien.get(x[2], 0), func():
				quien[x[2]] = i
				_pose = "quieto"
				ir(pantalla_)))
		c.add_child(_renglon(x[0], botones))
	var cortes: Array = Figura.PEINADOS.keys()
	for x: Array in [
		["Peinado", "peinado", cortes, Figura.PEINADOS.values()],
		["Cara", "cara", range(Figura.CARAS), range(Figura.CARAS).map(func(i): return "Cara %d" % (i + 1))],
		["Barba", "barba", range(Figura.BARBAS.size()), Figura.BARBAS],
	]:
		var va: int = maxi(0, x[2].find(quien.get(x[1], "corto" if x[1] == "peinado" else 0)))
		var l := Kit.medio(Kit.texto(x[3][va], 27, Kit.TINTA, true))
		l.custom_minimum_size.x = 210
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		# Una lista de un elemento: las lambdas de GDScript copian los enteros.
		var lugar := [va]
		var mueve := func(d: int):
			lugar[0] = wrapi(lugar[0] + d, 0, x[2].size())
			quien[x[1]] = x[2][lugar[0]]
			l.text = x[3][lugar[0]]
			_pose = "quieto"
			posar_.call()
		c.add_child(_renglon(x[0], [_cuadrado("‹", mueve.bind(-1)), l, _cuadrado("›", mueve.bind(1))]))


func aspecto() -> void:
	var j: Dictionary = Partida.c.jugador
	var viste := func(): posar("quieto", Juego.ropa_mia(Partida.club(), j))
	viste.call()
	var c := hoja("Tu aspecto", func():
		Partida.guardar()
		_escenario()
		ir(jugador), 0.6)
	_rasgos(c, j, aspecto, viste)


func _muestra(hex: String, puesta: bool, cb: Callable) -> Button:
	var b := Kit.boton("", cb, "claro")
	b.custom_minimum_size = Vector2(72, 72)
	for e in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(e, Kit.caja(Color(hex), 36, 0, Kit.CORAL if puesta else Color(Kit.TINTA, 0.25), 7 if puesta else 2))
	return b


# --- Centro de la carrera ---

func centro() -> void:
	Sonido.ambiente(false)
	if not Partida.hay_carrera():
		ir(titulo)
		return
	if not Partida.c.cierre.is_empty():
		ir(cierre)
		return
	_escenario()
	posar("quieto")
	var j: Dictionary = Partida.c.jugador
	var club := Partida.club()
	var c := hoja("", Callable(), 0.68)
	var cab := Kit.fila(16, [Kit.escudo(club, 84)])
	cab.add_child(Kit.crece(Kit.col(0, [Kit.titulo(j.nombre, 40), Kit.texto("%s · temporada %d" % [club.nombre, Partida.c.temporada], 26, Kit.GRIS)])))
	var salir := Kit.boton("Menú", ir.bind(titulo), "claro", 26)
	cab.add_child(salir)
	c.add_child(cab)
	var p := Partida.proximo()
	var rival := Partida.club(p.rival)
	var caja := Kit.panel(Kit.AZUL, 24)
	var lin := Kit.fila(12)
	for x: Array in ([[club, "Local"], [rival, "Visita"]] if p.local else [[rival, "Local"], [club, "Visita"]]):
		var n := Kit.medio(Kit.texto(x[0].nombre, 27, Color.WHITE, true))
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lin.add_child(Kit.crece(Kit.col(8, [Kit.escudo(x[0], 104), n, Kit.medio(Kit.texto(x[1], 24, Color("c5d0ff")))])))
		if lin.get_child_count() == 1:
			var vs := Kit.titulo("VS", 46, Kit.LIMA)
			vs.autowrap_mode = TextServer.AUTOWRAP_OFF
			vs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			lin.add_child(vs)
	caja.add_child(Kit.col(14, [Kit.medio(Kit.texto("%s · %s" % [p.titulo, p.ronda], 28, Color.WHITE, true)), lin, Kit.boton("Jugar", _ir_partido, "fuerte", 40)]))
	c.add_child(caja)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 14)
	var puntos: int = j.puntos
	for x: Array in [
		["Tabla · %dº" % Partida.posicion(), tabla], ["Copas", copas],
		["Jugador" + (" · %d para sumar" % puntos if puntos else ""), jugador], ["Tienda", tienda.bind(centro)],
		["Vitrina", vitrina], ["Editar clubes", clubes], ["Práctica", _ir_practica], ["Ajustes", ajustes.bind(centro)],
	]:
		var cb: Callable = x[1] if x[0] == "Práctica" else ir.bind(x[1])
		g.add_child(Kit.crece(Kit.boton(x[0], cb, "lima" if x[0].begins_with("Jugador") and puntos else "claro", 28)))
	c.add_child(g)


func tabla() -> void:
	var c := hoja("Tabla", ir.bind(centro))
	var mia := Partida.division()
	if _tab_div < 0:
		_tab_div = mia
	var tabs := Kit.fila(8)
	for i in 4:
		var b := Kit.boton(Liga.DIVISIONES[i].replace("politana", ""), func():
			_tab_div = i
			ir(tabla), "azul" if i == _tab_div else "claro", 25)
		tabs.add_child(Kit.crece(b))
	c.add_child(tabs)
	var p := Kit.panel(Color.WHITE, 16)
	var filas := Kit.col(4)
	p.add_child(filas)
	if _tab_div == mia:
		filas.add_child(_fila_tabla(["", "", "PJ", "DIF", "PTS"], Kit.GRIS, null, Color.TRANSPARENT))
		var t := Partida.tabla()
		for i in t.size():
			var f: Dictionary = t[i]
			var fondo := Color.TRANSPARENT
			if f.id == Partida.c.club:
				fondo = Kit.LIMA
			filas.add_child(_fila_tabla([str(i + 1), Partida.club(f.id).nombre, str(f.pj), "%+d" % (f.gf - f.gc), str(f.pts)], Kit.TINTA, Partida.club(f.id), fondo))
			if (i == 1 and mia > 0) or (i == 1 and mia == 0) or (i == 5 and mia < 3):
				var r := ColorRect.new()
				r.color = Kit.CORAL if i == 5 else Color("2f9e5b")
				r.custom_minimum_size.y = 4
				filas.add_child(r)
		c.add_child(p)
		c.add_child(Kit.parrafo("Los dos primeros " + ("juegan la Copa de Campeones" if mia == 0 else "ascienden") + ("." if mia == 3 else ". Los dos últimos descienden.")))
	else:
		var ids: Array = Partida.c.divisiones[_tab_div].duplicate()
		ids.sort_custom(func(a, b): return Partida.club(a).fuerza > Partida.club(b).fuerza)
		for id in ids:
			filas.add_child(_fila_tabla(["", Partida.club(id).nombre, "", "", str(Partida.club(id).fuerza)], Kit.TINTA, Partida.club(id), Color.TRANSPARENT))
		c.add_child(p)
		c.add_child(Kit.parrafo("El número es la fuerza de cada plantel. La tabla de esta división se define al cerrar la temporada."))


func _fila_tabla(d: Array, color: Color, club: Variant, fondo: Color) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.caja(fondo, 10, 8))
	var f := Kit.fila(10)
	p.add_child(f)
	var anchos := [34, 0, 56, 70, 64]
	for i in d.size():
		if i == 1:
			if club:
				f.add_child(Kit.escudo(club, 40))
			else:
				var hueco := Control.new()
				hueco.custom_minimum_size.x = 40
				f.add_child(hueco)
		var l := Kit.texto(d[i], 28 if club else 24, color, i in [1, 4])
		if i == 1:
			l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			Kit.crece(l)
		else:
			l.custom_minimum_size.x = anchos[i]
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		f.add_child(l)
	return p


func copas() -> void:
	var c := hoja("Copas", ir.bind(centro))
	for k: String in Partida.c.copas:
		var copa: Dictionary = Partida.c.copas[k]
		var caja := Kit.panel()
		var v := Kit.col(8, [Kit.titulo(Liga.COPAS[k], 40, Kit.AZUL)])
		caja.add_child(v)
		if copa.campeon >= 0:
			v.add_child(Kit.texto("Campeón: " + Partida.club(copa.campeon).nombre, 29, Kit.CORAL, true))
		else:
			v.add_child(Kit.texto(Liga.RONDAS[copa.vivos.size()], 28, Kit.GRIS, true))
			for i in range(0, copa.vivos.size(), 2):
				v.add_child(_cruce(copa.vivos[i], copa.vivos[i + 1], -1))
		for r in range(copa.rondas.size() - 1, -1, -1):
			var cruces: Array = copa.rondas[r]
			v.add_child(Kit.texto(Liga.RONDAS[cruces.size() * 2], 28, Kit.GRIS, true))
			for x in cruces:
				v.add_child(_cruce(x[0], x[1], x[2]))
		c.add_child(caja)
	if not Partida.c.copas.has("campeones"):
		c.add_child(Kit.parrafo("Terminá entre los dos mejores de Primera para jugar la Copa de Campeones."))


func _cruce(a: int, b: int, gana: int) -> Control:
	var f := Kit.fila(8)
	for id in [a, b]:
		var mio: bool = id == Partida.c.club
		var l := Kit.texto(Partida.club(id).nombre, 26, Kit.CORAL if mio else (Color(Kit.GRIS, 0.7) if gana >= 0 and gana != id else Kit.TINTA), gana == id or mio)
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.custom_minimum_size.y = 40
		if id == b:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var e := Kit.escudo(Partida.club(id), 34)
		if id == a:
			f.add_child(e)
			f.add_child(Kit.crece(l))
		else:
			f.add_child(Kit.crece(l))
			f.add_child(e)
	return f


func jugador() -> void:
	posar("espalda")
	var j: Dictionary = Partida.c.jugador
	var c := hoja(j.nombre, ir.bind(centro), 0.66)
	var meta := Partida.falta_xp(j.nivel)
	c.add_child(Kit.texto("%d años · nivel %d · fama %d" % [j.edad, j.nivel, j.fama], 28, Kit.GRIS, true))
	c.add_child(_barra(float(j.xp) / meta, Kit.CORAL))
	c.add_child(Kit.texto("Experiencia: %d de %d" % [j.xp, meta], 25, Kit.GRIS))
	c.add_child(Kit.titulo("%d puntos para sumar" % j.puntos if j.puntos else "Atributos", 36, Kit.AZUL))
	var con := Partida.atributos()
	for k: String in Partida.ATRIBUTOS:
		var f := Kit.fila(14)
		var extra: int = con[k] - j.at[k]
		var n := Kit.titulo(str(con[k]), 40)
		n.autowrap_mode = TextServer.AUTOWRAP_OFF
		n.custom_minimum_size.x = 62
		var b := _barra(con[k] / 99.0, Kit.AZUL)
		f.add_child(Kit.crece(Kit.col(4, [Kit.texto(Partida.ATRIBUTOS[k] + (" (+%d botines)" % extra if extra else ""), 28, Kit.TINTA, true), b])))
		f.add_child(n)
		var mas := _cuadrado("+", func():
			if Partida.subir(k):
				ir(jugador))
		mas.disabled = j.puntos < 1 or j.at[k] >= 99
		f.add_child(mas)
		c.add_child(f)
	c.add_child(Kit.boton("Cambiar aspecto", ir.bind(aspecto), "claro", 28))
	var s: Dictionary = Partida.c.stats
	var t: Dictionary = Partida.c.total
	c.add_child(Kit.titulo("Números", 36, Kit.AZUL))
	c.add_child(Kit.parrafo("Temporada: %d partidos, %d goles, %d asistencias." % [s.pj, s.goles, s.asist], 28, Kit.TINTA))
	c.add_child(Kit.parrafo("Carrera: %d partidos, %d goles, %d asistencias. Ganó %d, empató %d y perdió %d." % [t.pj, t.goles, t.asist, t.ganados, t.empatados, t.perdidos], 28, Kit.TINTA))


func _barra(v: float, color: Color) -> Control:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.max_value = 1.0
	p.step = 0.001
	p.value = v
	p.custom_minimum_size.y = 20
	p.add_theme_stylebox_override("background", Kit.caja(Color("d9dcea"), 10, 0))
	p.add_theme_stylebox_override("fill", Kit.caja(color, 10, 0))
	return p


# --- Tienda ---

func tienda(volver: Callable) -> void:
	_escenario()
	posar(Tienda.COSAS[Partida.d.usa.festejos].pose if _rubro == "festejos" else "quieto")
	var c := hoja("Tienda", ir.bind(volver), 0.64)
	var tabs := Kit.fila(8)
	for k: String in Tienda.RUBROS:
		tabs.add_child(Kit.crece(Kit.boton(Tienda.RUBROS[k], func():
			_rubro = k
			ir(tienda.bind(volver)), "azul" if k == _rubro else "claro", 26)))
	c.add_child(tabs)
	if _rubro == "mejoras":
		c.add_child(Kit.parrafo("Tocá una para prenderla o apagarla cuando quieras."))
	for id: String in Tienda.de(_rubro):
		var x: Dictionary = Tienda.COSAS[id]
		var tiene := Partida.tiene(id)
		var usa := Partida.en_uso(id)
		var f := Kit.fila(16)
		if x.has("c1"):
			var d := Muestra.new()
			d.c1 = Color(x.c1)
			d.c2 = Color(x.c2)
			d.redonda = _rubro == "pelotas"
			d.custom_minimum_size = Vector2(84, 72)
			f.add_child(d)
		f.add_child(Kit.crece(Kit.col(0, [Kit.texto(x.nombre, 31, Kit.TINTA, true), Kit.parrafo(x.texto, 26)])))
		var t := "Conseguir"
		if tiene:
			t = ("Apagar" if usa else "Prender") if _rubro == "mejoras" else ("En uso" if usa else "Usar")
		var b := Kit.boton(t, func():
			if tiene:
				Partida.usar(id)
			else:
				Partida.conseguir(id)
				Sonido.toca("logro")
			ir(tienda.bind(volver)), "fuerte" if not tiene else ("lima" if usa else "azul"), 28)
		b.custom_minimum_size.x = 176
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		f.add_child(b)
		var p := Kit.panel(Color.WHITE, 16)
		p.add_child(f)
		c.add_child(p)


class Muestra extends Control:
	var c1 := Color.WHITE
	var c2 := Color.BLACK
	var redonda := false

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		size_flags_vertical = SIZE_SHRINK_CENTER

	func _draw() -> void:
		var m := size / 2
		if redonda:
			draw_circle(m, 34, Kit.TINTA, true, -1, true)
			draw_circle(m, 31, c1, true, -1, true)
			var p := PackedVector2Array()
			for i in 5:
				p.append(m + Vector2.UP.rotated(i * TAU / 5) * 12)
			draw_colored_polygon(p, c2)
			for i in 5:
				var d := Vector2.UP.rotated(i * TAU / 5)
				draw_line(m + d * 12, m + d * 21, c2, 3, true)
				draw_circle(m + d * 25, 5.5, c2, true, -1, true)
		else:
			var s := PackedVector2Array([Vector2(8, 16), Vector2(30, 14), Vector2(36, 30), Vector2(66, 38), Vector2(78, 50), Vector2(76, 58), Vector2(8, 58)])
			draw_colored_polygon(s, c1)
			draw_line(Vector2(34, 44), Vector2(50, 34), c2, 5, true)
			draw_line(Vector2(43, 48), Vector2(59, 38), c2, 5, true)
			s.append(s[0])
			draw_polyline(s, Kit.TINTA, 3, true)
			for i in 4:
				draw_rect(Rect2(12 + i * 18, 59, 8, 7), Kit.TINTA)


# --- Vitrina, clubes, ajustes ---

func vitrina() -> void:
	var c := hoja("Vitrina", ir.bind(centro))
	var tr: Array = Partida.c.trofeos
	if tr.is_empty():
		c.add_child(Kit.parrafo("Todavía no hay copas. Se gana una saliendo primero en la liga o ganando la Copa del País.", 30, Kit.TINTA))
	for x in tr:
		var p := Kit.panel(Kit.AZUL)
		p.add_child(Kit.col(2, [Kit.titulo(x.nombre, 38, Kit.LIMA), Kit.texto("Temporada %d · %s" % [x.temporada, x.club], 27, Color.WHITE)]))
		c.add_child(p)
	if Partida.c.historia.size():
		c.add_child(Kit.titulo("Temporadas", 38, Kit.AZUL))
	for i in range(Partida.c.historia.size() - 1, -1, -1):
		var h: Dictionary = Partida.c.historia[i]
		var p := Kit.panel(Color.WHITE, 18)
		p.add_child(Kit.col(2, [Kit.texto("%d. %s" % [h.temporada, h.club], 30, Kit.TINTA, true), Kit.parrafo("%s, puesto %d · %d goles y %d asistencias en %d partidos" % [h.division, h.puesto, h.goles, h.asist, h.pj], 26)]))
		c.add_child(p)


func clubes() -> void:
	var c := hoja("Editar clubes", ir.bind(centro))
	c.add_child(Kit.parrafo("Cambiá el nombre, la sigla y la camiseta de cualquiera."))
	for i in 5:
		c.add_child(Kit.titulo(Liga.DIVISIONES[i] if i < 4 else "Del exterior", 36, Kit.AZUL))
		for id in (Partida.c.divisiones[i] if i < 4 else range(32, 39)):
			var b := Kit.boton("", ir.bind(editar.bind(id)), "claro")
			var f := Kit.fila(16, [Kit.escudo(Partida.club(id), 56), Kit.texto(Partida.club(id).nombre, 30, Kit.TINTA, true)])
			f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			f.offset_left = 18
			b.add_child(f)
			c.add_child(b)


const PALETA := ["ffffff", "17181c", "8a93a3", "d7263d", "8e1b2c", "ff7a1a", "ffd23f", "87a330", "1b7f3b", "0b6e8a", "59b7e8", "1f4fd8", "14213d", "5b2a86", "f2a7c0", "7a4a2b"]


func editar(id: int) -> void:
	var club: Dictionary = Partida.d.clubes[id]
	var maniqui := {piel = Partida.PIELES[1], pelo = Partida.PELOS[0], numero = 10}
	maniqui.merge(Juego.ropa(club))
	posar("espalda", maniqui)
	var c := hoja("Editar club", func():
		Partida.guardar()
		ir(clubes), 0.64)
	var e := Kit.escudo(club, 92)
	var nombre := LineEdit.new()
	nombre.text = club.nombre
	nombre.max_length = 22
	nombre.custom_minimum_size.y = 84
	nombre.text_changed.connect(func(t: String):
		if t.strip_edges() != "":
			club.nombre = t.strip_edges())
	var sigla := LineEdit.new()
	sigla.text = club.sigla
	sigla.max_length = 3
	sigla.custom_minimum_size = Vector2(120, 84)
	sigla.text_changed.connect(func(t: String):
		if t.strip_edges() != "":
			club.sigla = t.strip_edges().to_upper()
			e.queue_redraw())
	c.add_child(Kit.fila(12, [e, Kit.crece(nombre), sigla]))
	for k: String in ["c1", "c2"]:
		c.add_child(Kit.texto("Color principal" if k == "c1" else "Segundo color", 28, Kit.TINTA, true))
		var g := GridContainer.new()
		g.columns = 8
		g.add_theme_constant_override("h_separation", 8)
		g.add_theme_constant_override("v_separation", 8)
		for hex: String in PALETA:
			g.add_child(_muestra(hex, club[k] == hex, func():
				club[k] = hex
				for x in Liga.EXTRAS:
					club.erase(x)
				ir(editar.bind(id))))
		c.add_child(g)
	c.add_child(Kit.texto("Dibujo", 28, Kit.TINTA, true))
	var f := GridContainer.new()
	f.columns = 3
	f.add_theme_constant_override("h_separation", 8)
	f.add_theme_constant_override("v_separation", 8)
	var nombres := ["Lisa", "Bastones", "Banda cruzada", "Mitades", "Aros", "Franja", "Uve", "Franja al medio", "Rayas finas", "Mangas", "Cuartos", "Hombros"]
	for i in nombres.size():
		f.add_child(Kit.crece(Kit.boton(nombres[i], func():
			club.dibujo = i
			ir(editar.bind(id)), "azul" if club.dibujo == i else "claro", 25)))
	c.add_child(f)
	c.add_child(Kit.titulo("Traer otro club", 36, Kit.AZUL))
	c.add_child(Kit.parrafo("Reemplaza a este con sus colores. La fuerza y la división quedan igual."))
	var estan: Array = Partida.d.clubes.map(func(x): return x.nombre)
	for fila: Array in Liga.SUPLENTES + Liga.CLUBES:
		if fila[0] in estan:
			continue
		var muestra := {}
		Liga.pintar(muestra, fila)
		var b := Kit.boton("", func():
			Liga.pintar(club, fila)
			ir(editar.bind(id)), "claro")
		var r := Kit.fila(16, [Kit.escudo(muestra, 56), Kit.texto(fila[0], 30, Kit.TINTA, true)])
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		r.offset_left = 18
		b.add_child(r)
		c.add_child(b)


func ajustes(volver: Callable) -> void:
	var c := hoja("Ajustes", ir.bind(volver))
	var a: Dictionary = Partida.d.ajustes
	for x: Array in [["sonido", "Efectos"], ["publico", "Público"]]:
		var s := HSlider.new()
		s.max_value = 1.0
		s.step = 0.05
		s.value = a[x[0]]
		s.custom_minimum_size = Vector2(0, 60)
		s.value_changed.connect(func(v: float): a[x[0]] = v)
		s.drag_ended.connect(func(_c):
			Partida.guardar()
			Sonido.toca("patada" if x[0] == "sonido" else "gol"))
		c.add_child(Kit.texto(x[1], 30, Kit.TINTA, true))
		c.add_child(s)
	c.add_child(Kit.texto("Gráficos", 30, Kit.TINTA, true))
	var f := Kit.fila(8)
	for x: Array in [["Automático", -1], ["Livianos", 0], ["Completos", 1]]:
		f.add_child(Kit.crece(Kit.boton(x[0], func():
			a.calidad = x[1]
			calidad()
			Partida.guardar()
			ir(ajustes.bind(volver)), "azul" if a.calidad == x[1] else "claro", 26)))
	c.add_child(f)
	c.add_child(Kit.boton("Repetición de los goles: " + ("sí" if a.repeticiones else "no"), func():
		a.repeticiones = not a.repeticiones
		Partida.guardar()
		ir(ajustes.bind(volver)), "claro", 28))
	c.add_child(Kit.titulo("Copia de tu partida", 38, Kit.AZUL))
	c.add_child(Kit.parrafo("Tu progreso queda en este dispositivo. Copiá el código y guardalo para no perderlo o para pasarlo a otro."))
	if not OS.is_userfs_persistent():
		c.add_child(Kit.parrafo("Este navegador no deja guardar: copiá el código antes de cerrar.", 27, Kit.CORAL))
	if OS.has_feature("web"):
		c.add_child(Kit.fila(12, [
			Kit.crece(Kit.boton("Copiar mi código", _cuadro.bind("copiar"), "azul", 28)),
			Kit.crece(Kit.boton("Cargar código", _cuadro.bind("cargar"), "claro", 28)),
		]))
	else:
		_codigo_de_escritorio(c)
	var borrar := Kit.boton("Borrar todo y empezar de cero", Callable(self, "_nada"), "borde", 28)
	borrar.pressed.connect(func():
		if borrar.has_meta("seguro"):
			Partida.borrar_todo()
			ir(titulo)
		else:
			borrar.set_meta("seguro", true)
			borrar.text = "¿Seguro? Tocá de nuevo para borrar")
	c.add_child(borrar)


var _al_cargar: JavaScriptObject


## En la web el código se copia y se pega en un cuadro HTML (web/pagina.html).
func _cuadro(modo: String) -> void:
	_al_cargar = JavaScriptBridge.create_callback(func(args):
		var ok := Partida.usar_codigo(str(args[0]))
		if ok:
			_partida_nueva.call_deferred()
		JavaScriptBridge.get_interface("window").zurdazoCargado(ok))
	JavaScriptBridge.get_interface("window").zurdazoCuadro(modo, Partida.codigo() if modo == "copiar" else "", _al_cargar)


func _partida_nueva() -> void:
	_tab_div = -1
	calidad()
	_escenario()
	ir(titulo)


func _codigo_de_escritorio(c: VBoxContainer) -> void:
	var campo := TextEdit.new()
	campo.custom_minimum_size.y = 150
	campo.placeholder_text = "Pegá acá un código para cargarlo"
	campo.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	var dice := Kit.parrafo("")
	c.add_child(campo)
	c.add_child(Kit.fila(12, [
		Kit.crece(Kit.boton("Copiar mi código", func():
			campo.text = Partida.codigo()
			DisplayServer.clipboard_set(campo.text)
			dice.text = "Copiado.", "azul", 28)),
		Kit.crece(Kit.boton("Cargar código", func():
			if Partida.usar_codigo(campo.text):
				_partida_nueva()
			else:
				dice.text = "Ese código no sirve. Tu partida quedó como estaba.", "claro", 28)),
	]))
	c.add_child(dice)


func _nada() -> void:
	pass


# --- Jugar ---

func _ir_practica() -> void:
	if pantalla:
		pantalla.queue_free()
		pantalla = null
	actual = Callable()
	_sin_modelo()
	_escenario()
	_poner_hud()
	Sonido.ambiente(true, juego.cancha.nivel / 3.0)
	partido.arrancar_practica()


func _ir_partido() -> void:
	if pantalla:
		pantalla.queue_free()
		pantalla = null
	actual = Callable()
	_sin_modelo()
	partido.arrancar_carrera()
	_poner_hud()
	Sonido.ambiente(true, juego.cancha.nivel / 3.0)
	juego.camara.transform = Transform3D(Basis(), Vector3(0, 7, 34)).looking_at(Vector3(0, 3, 0))
	juego.camara.fov = 45
	partido.tramo()


func _poner_hud() -> void:
	if hud:
		hud.queue_free()
	hud = Hud.new(juego, partido)
	hud.salir.connect(func():
		var era := partido.modo
		partido.abandonar()
		_sacar_hud()
		if era == "camino":
			Sonido.ambiente(false)
			ir(camino)
			return
		ir(centro if era == "carrera" else titulo))
	raiz.add_child(hud)


func _sacar_hud() -> void:
	if hud:
		hud.queue_free()
		hud = null
	juego.dibujo = null


func _resumen(r: Dictionary) -> void:
	_sacar_hud()
	juego.estado = Juego.NADA
	juego.limpiar()
	if r.modo == "camino":
		ir(fin_camino.bind(r))
	elif r.modo == "practica":
		ir(fin_practica.bind(r))
	else:
		ir(fin_partido.bind(r))


func fin_practica(r: Dictionary) -> void:
	Sonido.ambiente(false)
	posar(Tienda.COSAS[Partida.d.usa.festejos].pose if r.record else "quieto")
	var c := hoja("", Callable(), 0.5)
	c.add_child(Kit.medio(Kit.titulo("%d %s" % [r.goles, "gol" if r.goles == 1 else "goles"], 92, Kit.CORAL)))
	c.add_child(Kit.medio(Kit.texto("¡Récord nuevo!" if r.record else "Tu récord es %d" % Partida.d.record_practica, 32, Kit.TINTA, true)))
	if r.xp:
		c.add_child(Kit.medio(Kit.texto("+%d de experiencia" % r.xp + (" · ¡subiste de nivel!" if r.subio else ""), 28, Kit.GRIS)))
	var volver := centro if Partida.hay_carrera() else titulo
	pie([Kit.boton("Otra vez", _ir_practica, "fuerte", 38), Kit.boton("Volver", ir.bind(volver), "claro")])


func fin_partido(r: Dictionary) -> void:
	Sonido.ambiente(false)
	if r.trofeo != "":
		Sonido.toca("logro")
		Sonido.toca("gol")
	posar(Tienda.COSAS[Partida.d.usa.festejos].pose if r.gano else "quieto", Juego.ropa_mia(r.club, Partida.c.jugador))
	var c := hoja("", Callable(), 0.62)
	var rival := Partida.club(r.prox.rival)
	c.add_child(Kit.medio(Kit.titulo("¡Campeón!" if r.trofeo != "" else ("Ganaste" if r.gano else ("Empate" if r.empato else "Perdiste")), 64, Kit.CORAL if r.gano or r.trofeo != "" else Kit.TINTA)))
	if r.trofeo != "":
		c.add_child(Kit.medio(Kit.parrafo(r.trofeo, 32, Kit.AZUL)))
	var marcador := Kit.titulo("%d - %d" % ([r.favor, r.contra] if r.prox.local else [r.contra, r.favor]), 76)
	marcador.autowrap_mode = TextServer.AUTOWRAP_OFF
	var a := Kit.escudo(r.club if r.prox.local else rival, 100)
	var b := Kit.escudo(rival if r.prox.local else r.club, 100)
	var f := Kit.fila(30, [a, marcador, b])
	f.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_child(f)
	if r.penales:
		c.add_child(Kit.medio(Kit.texto("Por penales", 28, Kit.GRIS, true)))
	var p := Kit.panel()
	p.add_child(Kit.col(8, [
		_renglon("Tus goles", [_cifra(r.goles)]), _renglon("Asistencias", [_cifra(r.asist)]),
		_renglon("Experiencia", [Kit.texto("+%d" % r.xp, 32, Kit.AZUL, true)]), _renglon("Fama", [Kit.texto("+%d" % r.fama, 32, Kit.AZUL, true)]),
	]))
	c.add_child(p)
	if r.subio:
		c.add_child(Kit.medio(Kit.texto("¡Nivel %d! Tenés %d puntos para sumar" % [Partida.c.jugador.nivel, Partida.c.jugador.puntos], 29, Kit.CORAL, true)))
	pie([Kit.boton("Seguir", ir.bind(centro), "fuerte", 38)])


func _cifra(n: int) -> Label:
	var l := Kit.titulo(str(n), 38)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l


func cierre() -> void:
	var x: Dictionary = Partida.c.cierre
	posar("brazos" if x.pasa == "sube" or x.puesto == 1 else "quieto")
	var c := hoja("Fin de la temporada %d" % Partida.c.temporada, Callable(), 0.68)
	var que: String = {sube = "¡Ascenso a %s!", baja = "Descenso a %s", sigue = "Seguís en %s"}[x.pasa] % Liga.DIVISIONES[Partida.division()]
	c.add_child(Kit.titulo(que, 46, Kit.CORAL if x.pasa == "sube" else Kit.AZUL))
	c.add_child(Kit.parrafo("Puesto %d en %s. Hiciste %d goles y %d asistencias en %d partidos." % [x.puesto, Liga.DIVISIONES[x.division], Partida.c.stats.goles, Partida.c.stats.asist, Partida.c.stats.pj], 29, Kit.TINTA))
	if Partida.c.campeones:
		c.add_child(Kit.parrafo("Te clasificaste a la Copa de Campeones.", 29, Kit.AZUL))
	c.add_child(Kit.titulo("¿Dónde seguís?", 38))
	for id: int in [Partida.c.club] + x.ofertas:
		var club := Partida.club(id)
		var div := 0
		for i in 4:
			if id in Partida.c.divisiones[i]:
				div = i
		var b := Kit.boton("", func():
			Partida.seguir(id)
			_tab_div = -1
			_escenario()
			ir(centro), "lima" if id == Partida.c.club else "claro")
		b.custom_minimum_size.y = 118
		var f := Kit.fila(18, [Kit.escudo(club, 78), Kit.crece(_centrado(Kit.col(0, [Kit.texto(("Quedarme en " if id == Partida.c.club else "") + club.nombre, 30, Kit.TINTA, true), Kit.texto("%s · fuerza %d" % [Liga.DIVISIONES[div], club.fuerza], 26, Kit.GRIS)])))])
		f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		f.offset_left = 18
		b.add_child(f)
		c.add_child(b)


func _centrado(c: VBoxContainer) -> VBoxContainer:
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	return c


# --- Sólo en depuración: deja ver el estado a las pruebas del navegador ---

func _espiar() -> void:
	var v := get_viewport().get_visible_rect().size
	var o := {estado = juego.estado, modo = partido.modo, w = v.x, h = v.y, goles = partido.goles, fallos = partido.fallos, favor = partido.favor, contra = partido.contra,
		pantalla = actual.get_method() if not actual.is_null() else "", tipo = juego.sit.get("tipo", ""), fps = Engine.get_frames_per_second()}
	if juego.estado == Juego.ESPERA:
		var p := juego.camara.unproject_position(juego.pelota.position)
		o.pelota = [p.x, p.y]
		o.angulos = [-1.0, 1.0].map(func(s):
			var q := juego.camara.unproject_position(Vector3(s * 3.1, 1.75, 0))
			return [q.x, q.y])
		o.arquero = juego.base_arquero.x
		o.amigos = juego.gente.map(func(g):
			var q := juego.camara.unproject_position(g.pos + Vector3(0, 0.9, 0))
			return [q.x, q.y])
	o.canto = Sonido.cantando
	o.botones = {}
	for b: Button in raiz.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.is_queued_for_deletion():
			var r := b.get_global_rect().get_center()
			var clave := b.text if b.text != "" or not String(b.name).begins_with("nivel") else String(b.name)
			while o.botones.has(clave):
				clave += "+"
			o.botones[clave] = [r.x, r.y]
	if str(JavaScriptBridge.eval("window.zurdazo_orden||''", true)) == "tanda" and partido.modo == "carrera":
		JavaScriptBridge.eval("window.zurdazo_orden=''", true)
		partido.prox.tipo = "pais"
		partido.contra = partido.favor
		partido._final()
	JavaScriptBridge.eval("window.zurdazo=%s" % JSON.stringify(o), true)
