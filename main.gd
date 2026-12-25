extends Node3D
## Une la escena 3D con las pantallas (ui/): arma las hojas, lleva de una a otra y mueve la cámara de los menús.

var juego := Juego.new()
var partido: Partido
var capa := CanvasLayer.new()
var raiz := Control.new()
var pantalla: Control
var hud: Hud
var modelo: Figura
var actual := Callable()
var franja := Vector2(0.27, 0.62) ## qué parte de la pantalla ocupa el jugador en vertical
var baja_a := Callable() ## lo llama `ir` cuando la pantalla ya tiene tamaño

var inicio := Inicio.new(self)
var mapa := Mapa.new(self)
var carrera := Carrera.new(self)
var mundo := Mundo.new(self)
var vestuario := Vestuario.new(self)
var historia := Historia.new(self)
var cada_cuadro := Callable() ## la escena propia de una pantalla: mueve sus figuras y la cámara
var al_irse := Callable() ## lo que hay que levantar al dejarla

var _vista := "jugador" ## "jugador", "aire" o "" (la cámara la maneja otro)
var _pose := "quieto"
var _t := 0.0
var _era_vertical := true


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
	# La vez pasada se quedó en un escalón: prueba uno mejor, por si aquel día el teléfono estaba exigido.
	_escalon = clampi(int(Partida.d.ajustes.get("paso", 0)) - 1, 0, ESCALONES.size() - 1)
	calidad()
	escenario()
	partido.termino.connect(_resumen)
	get_viewport().size_changed.connect(_cambio_tamaño)
	_era_vertical = vertical()
	Sonido.ambiente(true, 0.8, true)
	ir(inicio.titulo)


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


## De mejor a más liviano: [líneas de la escena 3D, sombras, suavizado de bordes, resplandor, Figura.tolerancia].
const ESCALONES := [[1500, true, true, true, 1.6], [1300, true, true, false, 1.6], [1080, true, true, false, 1.8], [900, true, false, false, 2.2], [900, false, false, false, 2.6], [820, false, false, false, 3.2], [740, false, false, false, 4.0]]
const LIVIANO := 4
var _escalon := 0
var _cuadros := PackedFloat32Array() ## cuánto tardó cada cuadro, en segundos
var _medidas := [] ## lo que tardaba un cuadro cuando empezó a bajar
var _pausa := 6.0
var _origen := 0 ## el escalón desde donde empezó a bajar
var _tope := 0.0 ## lo que tarda un cuadro cuando se comprobó que bajar no cambia nada
var va := 0.0 ## cuadros por segundo, sin contar los tirones


## En automático arranca con todo y, si no llega a 45 cuadros por segundo, baja de a un escalón.
## Mira el cuadro del medio de cada tanda: un tirón al cargar un estadio no dice nada del teléfono.
func _cuidar_fluidez(dt: float) -> void:
	if _pausa > 0.0:
		_pausa -= minf(dt, 0.05)
		return
	_cuadros.append(dt)
	if _cuadros.size() < 180:
		return
	_cuadros.sort()
	var medio := _cuadros[90]
	_cuadros.clear()
	va = 1.0 / maxf(medio, 0.001)
	if va >= 45.0:
		_medidas.clear()
	if Partida.d.ajustes.calidad >= 0 or va >= 45.0 or medio < _tope * 1.15:
		return
	if _tope > 0.0 or _medidas.is_empty():
		_tope = 0.0
		_medidas = [medio]
		_origen = _escalon
	_pausa = 4.0 # al cambiar, el teléfono prepara todo de nuevo
	if _escalon >= LIVIANO and _escalon > _origen and medio > _medidas[0] * 0.88:
		# Ni con lo más liviano mejora: el límite no son los gráficos (ahorro de batería, por ejemplo).
		# Vuelve a donde estaba y sólo prueba de nuevo si se pone más lento que esto.
		_escalon = _origen
		_tope = medio
	elif _escalon >= LIVIANO and (va >= 28.0 or _escalon == ESCALONES.size() - 1):
		return
	else:
		_escalon += 1
	Partida.d.ajustes.paso = _escalon
	calidad()


## Para Ajustes: con qué calidad está dibujando y a cuánto va.
func como_va() -> String:
	var q: int = Partida.d.ajustes.calidad
	var e: int = [LIVIANO, 0][q] if q >= 0 else _escalon
	return "Ahora: %s, %s." % ["completos" if e == 0 else ("casi completos" if e < 3 else ("medianos" if e < LIVIANO else "livianos")), "%d cuadros por segundo" % roundi(va) if va > 0.0 else "midiendo la velocidad"]


func calidad() -> void:
	var q: int = Partida.d.ajustes.calidad
	var e: Array = ESCALONES[[LIVIANO, 0][q] if q >= 0 else _escalon]
	Figura.tolerancia = e[4]
	juego.cancha.sombras = e[1]
	juego.cancha.sol.shadow_enabled = e[1]
	juego.cancha.brillo = e[3]
	if juego.cancha.entorno.environment:
		juego.cancha.entorno.environment.glow_enabled = e[3]
	get_viewport().scaling_3d_scale = clampf(e[0] / maxf(1.0, get_window().size.y), 0.3, 1.0)
	get_viewport().msaa_3d = Viewport.MSAA_2X if e[2] else Viewport.MSAA_DISABLED


## El club que viste la interfaz: el tuyo, o el del capítulo donde vas en El Camino.
func club_de_la_casa() -> Dictionary:
	return Partida.club() if Partida.hay_carrera() else Partida.camino_club(Partida.siguiente_nivel())


func escenario() -> void:
	var c := club_de_la_casa()
	juego.vestir(Juego.ropa_mia(c, Partida.yo()), c)
	juego.cancha.armar(c, 1)


# --- Lo que se ve detrás de los menús ---

func posar(pose := "quieto", ropa := {}) -> void:
	_vista = "jugador"
	_pose = pose
	juego.cancha.desde_el_aire(false)
	_sacar_plantel()
	if modelo:
		modelo.queue_free()
	if ropa.is_empty():
		ropa = juego.equipo
	juego.cancha.estadio.mostrar_nombre(false)
	modelo = Figura.new(ropa)
	modelo.position = Vector3(0, 0, 14)
	add_child(modelo)
	juego.pelota.position = Vector3(-0.42, 0.11, 14.35)
	juego._pone_pelota(juego.pelota.position)


func sin_modelo() -> void:
	_vista = ""
	juego.camara.h_offset = 0.0
	juego.camara.v_offset = 0.0
	juego.cancha.estadio.mostrar_nombre(true)
	_sacar_plantel()
	if modelo:
		modelo.queue_free()
		modelo = null


func ver_estadio() -> void:
	sin_modelo()
	_vista = "aire"
	juego.cancha.desde_el_aire(true)


func _process(dt: float) -> void:
	_t += dt
	_cuidar_fluidez(dt)
	if OS.is_debug_build() and OS.has_feature("web"):
		_espiar()
	var cam := juego.camara
	if _presenta >= 0.0:
		_ver_presentacion(dt)
	elif not cada_cuadro.is_null():
		cada_cuadro.call(dt)
	elif _vista == "aire":
		cam.keep_aspect = Camera3D.KEEP_WIDTH if vertical() else Camera3D.KEEP_HEIGHT
		cam.fov = 40.0 if vertical() else 44.0
		var a := _t * 0.13 + 0.6
		cam.transform = Transform3D(Basis(), Vector3(sin(a) * 235, 150, 52.5 + cos(a) * 255))
		# Apunta más acá del centro: el estadio queda en la parte de arriba, que es la que deja libre la bandeja.
		var cerca := 78.0 if vertical() else 0.0
		cam.transform = cam.transform.looking_at(Vector3(sin(a) * cerca, 0, 52.5 + cos(a) * cerca))
		cam.v_offset = 0.0
		cam.h_offset = 0.0 if vertical() else 75.0
	elif _vista == "jugador" and modelo:
		_ver_modelo(cam)


func _ver_modelo(cam: Camera3D) -> void:
	_ver_plantel()
	modelo.poner(Figura.quieto(_t) if _pose in ["quieto", "espalda"] else Figura.festejo(_pose, fmod(_t, 3.0)))
	modelo.rotation.y = PI + 0.35 + sin(_t * 0.5) * 0.3 + (PI if _pose == "espalda" else 0.0)
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.fov = 40.0
	cam.v_offset = 0.0
	# El jugador entra justo en la franja libre de la pantalla.
	var f := franja if vertical() else Vector2(0.06, 0.94)
	var lejos := 2.15 / (0.728 * (f.y - f.x))
	var alto := 0.728 * lejos
	var centro_y := 0.95 - (0.5 - (f.x + f.y) / 2.0) * alto
	cam.transform = Transform3D(Basis(), Vector3(sin(_t * 0.12) * 0.5, maxf(0.75, centro_y + 0.12 * lejos), 14 + lejos)).looking_at(Vector3(0, centro_y, 14))
	cam.h_offset = 0.0 if vertical() else 1.4


# --- Armado de pantallas ---

func ir(cual: Callable) -> void:
	var igual: bool = not actual.is_null() and actual.get_method() == cual.get_method()
	var bajado := 0
	if igual and pantalla and pantalla.has_meta("lista"):
		bajado = pantalla.get_meta("lista").scroll_vertical
	actual = cual
	baja_a = Callable()
	_dejar_escena()
	if juego.tras_gol == "portada" and cual.get_method() != "portada":
		juego.cortar()
	if pantalla:
		pantalla.queue_free()
		pantalla = null
	cual.call()
	var esta := pantalla
	if (bajado or not baja_a.is_null()) and esta and esta.has_meta("lista"):
		var s: ScrollContainer = esta.get_meta("lista")
		await get_tree().process_frame
		await get_tree().process_frame
		if not is_instance_valid(s):
			return
		if not baja_a.is_null():
			baja_a.call()
		else:
			# Se rehízo la misma pantalla: queda donde estaba.
			s.scroll_vertical = bajado


func _dejar_escena() -> void:
	cada_cuadro = Callable()
	if not al_irse.is_null():
		al_irse.call()
		al_irse = Callable()


func nueva(modal := false) -> Control:
	var p := Control.new()
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.mouse_filter = Control.MOUSE_FILTER_STOP if modal else Control.MOUSE_FILTER_IGNORE
	raiz.add_child(p)
	pantalla = p
	return p


func estrellas_juntas() -> Control:
	var p := Kit.panel(Color.WHITE, 0, 24)
	var s: StyleBoxFlat = p.get_theme_stylebox("panel")
	s.content_margin_left = 14
	s.content_margin_right = 18
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_child(Kit.fila(8, [Kit.estrella(true, 38), Kit.cifra(str(Partida.total_estrellas()), 36)]))
	return p


## Página entera: encabezado con la franja del club y una lista que se desplaza.
func hoja(tit: String, volver := Callable(), nav := "", al_lado: Control = null) -> VBoxContainer:
	var p := nueva(true)
	var fondo := Fondo.new()
	p.add_child(fondo)
	var todo := Kit.col(0)
	todo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.add_child(todo)
	var lado := maxf(24.0, (get_viewport().get_visible_rect().size.x - 900.0) / 2.0)
	var cab := Kit.fila(18)
	cab.custom_minimum_size.y = 96
	if not volver.is_null():
		cab.add_child(Kit.boton_icono("volver", volver, "claro", 80))
	var l := Kit.crece(Kit.titulo(tit, 50, Color.WHITE))
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cab.add_child(l)
	if al_lado:
		cab.add_child(al_lado)
	todo.add_child(_margen(cab, lado, 18, 14))
	todo.add_child(Kit.franja(club_de_la_casa(), 16))
	var s := _lista()
	var dentro := Kit.col(16)
	var m := _margen(dentro, lado, 20 if nav != "mapa" else 0, 24 if nav != "mapa" else 0)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(m)
	todo.add_child(s)
	if nav != "":
		todo.add_child(Kit.hueco(0, 128))
		navegar(p, nav)
	p.set_meta("margen", m)
	p.set_meta("lista", s)
	return dentro


## Bandeja blanca que sube desde abajo y deja ver la escena. `alto`: qué parte de la pantalla tapa en vertical.
func bandeja(tit: String, volver := Callable(), alto := 0.6, club := {}, nav := "") -> VBoxContainer:
	var p := nueva(true)
	var v := vertical()
	franja = Vector2(0.03, maxf(0.3, 1.0 - alto - 0.01))
	var caja := Panel.new()
	var estilo := Kit.caja(Color.WHITE, 0, 0)
	caja.add_theme_stylebox_override("panel", estilo)
	caja.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if v:
		caja.anchor_top = 1.0 - alto
	else:
		caja.anchor_left = 0.5
	p.add_child(caja)
	var todo := Kit.col(0)
	todo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caja.add_child(todo)
	todo.add_child(Kit.franja(club if club.size() else club_de_la_casa(), 20))
	var ancho := get_viewport().get_visible_rect().size.x * (1.0 if v else 0.5)
	var lado := maxf(24.0, (ancho - 760.0) / 2.0)
	var c := Kit.col(16)
	var marco := _margen(c, lado, 18, 20)
	marco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	todo.add_child(marco)
	if tit != "":
		var cab := Kit.fila(18)
		if not volver.is_null():
			cab.add_child(Kit.boton_icono("volver", volver, "nube", 80))
		var l := Kit.crece(Kit.titulo(tit, 46))
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cab.add_child(l)
		c.add_child(cab)
	var s := _lista()
	c.add_child(s)
	var dentro := Kit.col(16)
	s.add_child(dentro)
	if nav != "":
		todo.add_child(Kit.hueco(0, 118))
		navegar(p, nav)
	p.set_meta("columna", c)
	p.set_meta("lista", s)
	if v:
		# Sube de un tirón al abrir.
		caja.offset_top = 90
		caja.offset_bottom = 90
		var tw := caja.create_tween().set_parallel()
		for k in ["offset_top", "offset_bottom"]:
			tw.tween_property(caja, k, 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return dentro


func _lista() -> ScrollContainer:
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.scroll_deadzone = 14
	return s


static func _margen(dentro: Control, lado: float, arriba: int, abajo: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for l: String in ["left", "right"]:
		m.add_theme_constant_override("margin_" + l, int(lado))
	m.add_theme_constant_override("margin_top", arriba)
	m.add_theme_constant_override("margin_bottom", abajo)
	m.add_child(dentro)
	return m


## Botones fijos debajo de la lista.
func pie(botones: Array) -> void:
	var c: VBoxContainer = pantalla.get_meta("columna")
	for b in botones:
		c.add_child(b)


## La barra de abajo, en las pantallas principales.
func navegar(p: Control, aca: String) -> void:
	var barra := PanelContainer.new()
	var s := Kit.caja(Color.WHITE, 0, 8)
	s.border_color = Color("cdd8f3")
	s.border_width_top = 3
	barra.add_theme_stylebox_override("panel", s)
	p.add_child(barra)
	barra.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	barra.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var f := Kit.fila(4)
	barra.add_child(f)
	for x: Array in [["casa", "Inicio", inicio.titulo], ["mapa", "Camino", mapa.camino], ["copa", "Carrera", carrera.centro], ["mundo", "Equipos", mundo.paises], ["camiseta", "Tienda", vestuario.tienda]]:
		var esta: bool = x[0] == aca
		var tono := Kit.TINTA if esta else Kit.GRIS
		var v := Kit.colm(0, [Carrera._solo(Kit.icono(x[0], 46 if esta else 40, tono)), Kit.medio(Kit.texto(x[1], 23, tono, true))])
		var cb: Callable = carrera.nueva if x[0] == "copa" and not Partida.hay_carrera() else ir.bind(x[2])
		var b := Kit.tocable("Ir a " + x[1], v, cb, "claro", 104)
		for e in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(e, Kit.caja(Kit.SOL if esta else Color.WHITE, 20, 0))
		v.offset_bottom = -6
		f.add_child(Kit.crece(b))


## Azul con rayos anchos, como un cartel de cancha.
class Fondo extends Control:
	func _init() -> void:
		set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Kit.AZUL)
		var w := 150.0
		var x := -size.y * 0.35
		while x < size.x:
			draw_colored_polygon(PackedVector2Array([Vector2(x + size.y * 0.35, 0), Vector2(x + size.y * 0.35 + w, 0), Vector2(x + w, size.y), Vector2(x, size.y)]), Color(Kit.HONDO, 0.22))
			x += w * 2


# --- Jugar ---

func _a_la_cancha() -> void:
	_dejar_escena()
	juego.cortar()
	juego.cancha.desde_el_aire(false)
	if pantalla:
		pantalla.queue_free()
		pantalla = null
	actual = Callable()
	sin_modelo()


func ir_practica(al_arco := false) -> void:
	_a_la_cancha()
	escenario()
	_poner_hud()
	Sonido.ambiente(true, juego.cancha.nivel / 3.0)
	if al_arco:
		partido.arrancar_arquero()
	else:
		partido.arrancar_practica()


func ir_prueba(jugador: Dictionary) -> void:
	_a_la_cancha()
	_poner_hud()
	partido.arrancar_prueba(jugador)
	Sonido.ambiente(true, 0.15)


func ir_camino(n: int) -> void:
	_a_la_cancha()
	partido.arrancar_camino(n)
	Sonido.ambiente(true, juego.cancha.nivel / 3.0 if n >= Camino.PARTIDOS else 0.2)
	# Los debuts y la final se presentan como corresponde; una vez alcanza.
	if n in [Camino.PARTIDOS, 12, Camino.SALTO, Camino.SELECCION, Camino.NIVELES.size() - 1] and not Partida.estrellas(n)[0]:
		_presentar("%s, minuto %d" % [Camino.capitulo(n).nombre, partido.minuto], partido.seguir_camino)
	else:
		_poner_hud()
		partido.seguir_camino()


func ir_partido() -> void:
	_a_la_cancha()
	partido.arrancar_carrera()
	Sonido.ambiente(true, juego.cancha.nivel / 3.0)
	_presentar("%s, %s" % [partido.prox.titulo, partido.prox.ronda.to_lower()], partido.tramo)


var _foto: Array = [] ## el plantel detrás tuyo en la pantalla del final


## El equipo entero atrás: a los saltos si ganaron, mirando el piso si no.
func plantel(club: Dictionary, contento: bool) -> void:
	var lugares := [Vector3(-0.95, 0, -0.9), Vector3(0.95, 0, -0.8), Vector3(-0.45, 0, -1.7), Vector3(0.5, 0, -1.8), Vector3(-1.6, 0, -1.9), Vector3(1.65, 0, -1.7)]
	for i in lugares.size():
		var f := Figura.new(juego._otro(club, juego._numeros()[i]))
		f.position = Vector3(0, 0, 14) + lugares[i]
		f.rotation.y = PI - lugares[i].x * 0.25
		f.set_meta("contento", contento)
		add_child(f)
		_foto.append(f)


func _ver_plantel() -> void:
	for i in _foto.size():
		var f: Figura = _foto[i]
		if f.get_meta("contento"):
			f.poner(Figura.festejo(["saltitos", "brazos"][i % 2], _t + i * 0.37))
			f.gesto("grito")
		else:
			f.poner(Figura.lamento([1, 2, 3, 1, 1, 2][i], 1.0 + _t * 0.3))
			f.gesto("pena")


func _sacar_plantel() -> void:
	for f in _foto:
		f.queue_free()
	_foto.clear()


var _presenta := -1.0 ## segundos de la presentación; negativo si no hay
const PRESENTA := 6.0
var _filas: Array = [] ## los equipos saliendo a la cancha


## Vuelo sobre el estadio con el nombre y los dos equipos. Se saltea tocando.
var _tras_presentar := Callable()
var _humeo := false


func _presentar(renglon: String, luego: Callable) -> void:
	_tras_presentar = luego
	var p := nueva(true)
	_presenta = 0.0
	_humeo = false
	juego.cancha.desde_el_aire(true)
	Sonido.toca("recibimiento")
	p.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			_presenta = maxf(_presenta, PRESENTA))
	var x := partido.equipos()
	var sede: Dictionary = juego.cancha.estadio.club
	var mio: Dictionary = x.mio
	var rival: Dictionary = x.otro
	var c := Kit.col(0)
	p.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN
	c.offset_bottom = -90
	if not vertical():
		c.anchor_left = 0.2
		c.anchor_right = 0.8
	var arriba := Kit.panel(Kit.HONDO, 18, 0)
	arriba.add_child(Kit.medio(Kit.texto(renglon, 28, Color.WHITE, true)))
	var lin := Kit.fila(6)
	for q: Dictionary in ([mio, rival] if x.local else [rival, mio]):
		lin.add_child(Kit.crece(Kit.col(8, [Kit.escudo(q, 130), Kit.medio(Kit.renglon(q.nombre, 32, Kit.TINTA, true))])))
		if lin.get_child_count() == 1:
			lin.add_child(Kit.cifra("vs", 60, Kit.AZUL))
	var medio := Kit.panel(Color.WHITE, 24, 0)
	medio.add_child(lin)
	for y in [arriba, Kit.franja(sede, 22), medio]:
		c.add_child(y)
	var lugar := Kit.col(-4, [Kit.medio(Kit.contorno(Kit.titulo(sede.estadio, 78, Color.WHITE), 22)), Kit.medio(Kit.contorno(Kit.texto("%s, %d.000 personas" % [sede.ciudad, sede.cabe], 32, Color.WHITE, true)))])
	p.add_child(lugar)
	lugar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	lugar.offset_top = 90
	for y: Control in p.find_children("*", "Control", true, false):
		y.mouse_filter = Control.MOUSE_FILTER_IGNORE
	juego.soltar_salida(_filas)
	_filas = juego.salida(mio if x.local else juego.rival, juego.rival if x.local else mio, x.local)
	if DisplayServer.get_name() == "headless":
		_presenta = PRESENTA


func _ver_presentacion(dt: float) -> void:
	_presenta += dt
	var cam := juego.camara
	var u := clampf(_presenta / PRESENTA, 0.0, 1.0)
	cam.v_offset = 0.0
	cam.h_offset = 0.0
	cam.keep_aspect = Camera3D.KEEP_WIDTH if vertical() else Camera3D.KEEP_HEIGHT
	if u < 0.42:
		# Por afuera, girando y bajando.
		var w := u / 0.42
		var a := lerpf(2.3, 1.25, w)
		cam.fov = 42.0
		cam.transform = Transform3D(Basis(), Vector3(sin(a) * 235, lerpf(150, 95, w), 52.5 + cos(a) * 250)).looking_at(Vector3(0, 6, 52.5))
	else:
		juego.cancha.desde_el_aire(false)
		if not _humeo:
			_humeo = true
			juego.cancha.bengalas()
		if _filas.size():
			juego.caminata(_filas, (u - 0.42) * PRESENTA, dt)
	if u >= 1.0:
		_presenta = -1.0
		juego.soltar_salida(_filas)
		cam.keep_aspect = Camera3D.KEEP_HEIGHT
		if pantalla:
			pantalla.queue_free()
			pantalla = null
		_poner_hud()
		_tras_presentar.call()


func _poner_hud() -> void:
	if hud:
		hud.queue_free()
	hud = Hud.new(juego, partido)
	hud.salir.connect(func():
		var era := partido.modo
		partido.abandonar()
		_sacar_hud()
		_a_los_menus()
		if era in ["camino", ""]:
			ir(mapa.camino)
		elif era == "prueba":
			ir(carrera.crear)
		else:
			ir(carrera.centro if era == "carrera" else inicio.titulo))
	raiz.add_child(hud)


func _sacar_hud() -> void:
	if hud:
		hud.queue_free()
		hud = null
	juego.dibujo = null


## De fondo en los menús la hinchada sigue, más lejos.
func _a_los_menus() -> void:
	Sonido.ambiente(true, 0.8, true)


func _resumen(r: Dictionary) -> void:
	if r.modo == "camino" and not r.salir:
		# El festejo sigue solo; la tapa del diario le sube por encima.
		var esta := hud
		for i in 40:
			await get_tree().process_frame
			while juego.pausa:
				await get_tree().process_frame
		if juego.tras_gol == "portada" and hud == esta:
			_sacar_hud()
			_a_los_menus()
			ir(historia.portada.bind(r))
		return
	_sacar_hud()
	juego.cortar()
	_a_los_menus()
	match r.modo:
		"camino": ir(mapa.camino)
		"practica", "arquero": ir(carrera.fin_practica.bind(r))
		"prueba": carrera.fin_prueba(r)
		_: ir(carrera.fin_partido.bind(r))


func partida_nueva() -> void:
	calidad()
	ir(inicio.titulo)


# --- Sólo en depuración: deja ver el estado a las pruebas del navegador ---

func _espiar() -> void:
	var v := get_viewport().get_visible_rect().size
	var o := {estado = juego.estado, modo = partido.modo, w = v.x, h = v.y, goles = partido.goles, fallos = partido.fallos, favor = partido.favor, contra = partido.contra,
		pantalla = actual.get_method() if not actual.is_null() else ("presentacion" if _presenta >= 0.0 else ""), tipo = juego.sit.get("tipo", ""), fps = Engine.get_frames_per_second()}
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
	if juego.estado == Juego.ATAJA and not juego._ataja.listo and not juego.aro().is_empty():
		var a := juego.aro()
		var q := juego.camara.unproject_position(a.p)
		o.aro = [q.x, q.y, a.r]
	o.atajadas = partido.atajadas
	o.canto = Sonido.cantando
	o.botones = {}
	for b: Button in raiz.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.is_queued_for_deletion():
			var r := b.get_global_rect().get_center()
			var clave: String = b.get_meta("clave", b.text)
			while o.botones.has(clave):
				clave += "+"
			o.botones[clave] = [r.x, r.y]
	if str(JavaScriptBridge.eval("window.zurdazo_orden||''", true)) == "partido":
		JavaScriptBridge.eval("window.zurdazo_orden=''", true)
		Partida.empezar({nombre = "Lauti Bravo", numero = 10, piel = 1, pelo = 0, peinado = "jopo", barba = 1, cara = 0, pais = "Argentina"}, 60)
		ir_partido()
	if str(JavaScriptBridge.eval("window.zurdazo_orden||''", true)) == "arquero":
		JavaScriptBridge.eval("window.zurdazo_orden=''", true)
		Partida.empezar({nombre = "Lauti Bravo", numero = 10, piel = 1, pelo = 0, peinado = "jopo", barba = 1, cara = 0, pais = "Argentina"}, 60)
		Partida.d.ajustes.atajar = true
		Engine.time_scale = 0.6 # el navegador de las pruebas dibuja muy pocos cuadros
		ir_practica(true)
	if str(JavaScriptBridge.eval("window.zurdazo_orden||''", true)) == "historia":
		JavaScriptBridge.eval("window.zurdazo_orden=''", true)
		Partida.empezar_camino({nombre = "", numero = 22, piel = 1, pelo = 0, peinado = "jopo", barba = 1, cara = 0, pais = "Argentina"})
		for n in Camino.PARTIDOS:
			Partida.anotar_estrellas(n, [1, 1, 0])
		historia.seguir()
	if str(JavaScriptBridge.eval("window.zurdazo_orden||''", true)) == "tanda" and partido.modo == "carrera":
		JavaScriptBridge.eval("window.zurdazo_orden=''", true)
		partido.prox.tipo = "nacional"
		partido.contra = partido.favor
		partido._final()
	JavaScriptBridge.eval("window.zurdazo=%s" % JSON.stringify(o), true)
