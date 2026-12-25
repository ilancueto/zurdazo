class_name Kit
## Piezas de interfaz: colores, textos, botones, paneles, íconos y la franja con la camiseta del club.

const AZUL := Color("1f47e6")
const HONDO := Color("112a9c")
const NOCHE := Color("0b1b52")
const TINTA := Color("0e1a47")
const BLANCO := Color("ffffff")
const NUBE := Color("e9effc")
const SOL := Color("ffd028")
const CORAL := Color("f0442e")
const VERDE := Color("17a35b")
const CIELO := Color("a9c8ff")
const GRIS := Color("5a6690")

static var _tema: Theme
static var _anton: FontVariation


## Anton inclinada: la letra de los títulos y los números.
static func letra() -> Font:
	if not _anton:
		_anton = FontVariation.new()
		_anton.base_font = preload("res://arte/Anton-Regular.ttf")
		_anton.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.16, 1), Vector2.ZERO)
	return _anton


static func tema() -> Theme:
	if _tema:
		return _tema
	var t := Theme.new()
	t.default_font = preload("res://arte/Barlow-Medium.ttf")
	t.default_font_size = 28
	t.set_color("font_color", "Label", TINTA)
	for estado in ["normal", "focus"]:
		for clase in ["LineEdit", "TextEdit"]:
			t.set_stylebox(estado, clase, caja(BLANCO, 14, 18, GRIS if estado == "normal" else AZUL, 3))
	for clase in ["LineEdit", "TextEdit"]:
		t.set_color("font_color", clase, TINTA)
		t.set_color("caret_color", clase, TINTA)
		t.set_color("font_placeholder_color", clase, Color(GRIS, 0.8))
	t.set_stylebox("slider", "HSlider", caja(Color("c9d3ee"), 8, 7))
	t.set_stylebox("grabber_area", "HSlider", caja(AZUL, 8, 7))
	t.set_stylebox("grabber_area_highlight", "HSlider", caja(AZUL, 8, 7))
	var perilla := GradientTexture2D.new()
	perilla.width = 52
	perilla.height = 52
	perilla.fill = GradientTexture2D.FILL_RADIAL
	perilla.fill_from = Vector2(0.5, 0.5)
	perilla.fill_to = Vector2(0.5, 0.0)
	var g := Gradient.new()
	g.set_color(0, SOL)
	g.set_color(1, Color(TINTA, 0))
	g.add_point(0.72, SOL)
	g.add_point(0.78, TINTA)
	g.add_point(0.92, TINTA)
	perilla.gradient = g
	for i in ["grabber", "grabber_highlight"]:
		t.set_icon(i, "HSlider", perilla)
	t.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
	var barra := caja(Color(TINTA, 0.25), 5, 0)
	barra.content_margin_left = 4
	barra.content_margin_right = 4
	for n in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(n, "VScrollBar", barra)
	_tema = t
	return t


static func caja(color: Color, radio := 18, margen := 20, borde := Color.TRANSPARENT, grosor := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radio)
	s.set_content_margin_all(margen)
	s.border_color = borde
	s.set_border_width_all(grosor)
	s.anti_aliasing_size = 0.8
	return s


## Caja con canto abajo, como una tecla.
static func tecla(color: Color, radio := 20, canto := 8, margen := 18) -> StyleBoxFlat:
	var s := caja(color, radio, margen, color.darkened(0.3))
	s.border_width_bottom = canto
	s.content_margin_bottom = margen + canto
	return s


static func titulo(t: String, tam := 52, color := TINTA) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", letra())
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## Título en un renglón que entra en `ancho`: la letra se achica lo que haga falta.
static func titulo_en(t: String, ancho: float, tam := 74, color := TINTA) -> Label:
	while tam > 26 and letra().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > ancho:
		tam -= 2
	var l := titulo(t, tam, color)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l


## Título de una sola línea, del ancho de su texto.
static func cifra(t: String, tam := 40, color := TINTA) -> Label:
	var l := titulo(t, tam, color)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


static func texto(t: String, tam := 28, color := TINTA, fuerte := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	if fuerte:
		l.add_theme_font_override("font", preload("res://arte/Barlow-Bold.ttf"))
	return l


## Texto de una línea que se corta con puntos suspensivos si no entra.
static func renglon(t: String, tam := 28, color := TINTA, fuerte := false) -> Label:
	var l := texto(t, tam, color, fuerte)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.custom_minimum_size.y = tam * 1.3
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func parrafo(t: String, tam := 27, color := GRIS) -> Label:
	var l := texto(t, tam, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## Contorno para textos que van sobre la escena.
static func contorno(l: Label, grosor := 12) -> Label:
	l.add_theme_constant_override("outline_size", grosor)
	l.add_theme_color_override("font_outline_color", NOCHE)
	return l


const ESTILOS := {fuerte = [SOL, TINTA], azul = [AZUL, BLANCO], claro = [BLANCO, TINTA], nube = [Color("d6e0f8"), TINTA], coral = [CORAL, BLANCO], verde = [VERDE, BLANCO], hondo = [HONDO, BLANCO]}


## estilo: "fuerte" (amarillo, la acción principal), "azul", "claro", "nube", "coral", "verde", "hondo"
static func boton(t: String, al_tocar: Callable, estilo := "azul", tam := 32) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, 92 if tam < 38 else 108)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", letra() if estilo == "fuerte" else preload("res://arte/Barlow-Bold.ttf"))
	b.add_theme_font_size_override("font_size", tam if estilo != "fuerte" else roundi(tam * 1.12))
	pintar(b, ESTILOS[estilo][0], ESTILOS[estilo][1])
	b.pressed.connect(func():
		Sonido.toca("toque")
		al_tocar.call())
	return b


static func pintar(b: Button, fondo: Color, tinta: Color, radio := 20) -> void:
	b.add_theme_stylebox_override("normal", tecla(fondo, radio))
	b.add_theme_stylebox_override("hover", tecla(fondo.lightened(0.08), radio))
	var hundido := tecla(fondo.darkened(0.06), radio, 2)
	hundido.content_margin_top = 24
	b.add_theme_stylebox_override("pressed", hundido)
	b.add_theme_stylebox_override("disabled", tecla(Color("b9c4e2"), radio))
	for n in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(n, tinta)
	b.add_theme_color_override("font_disabled_color", Color(TINTA, 0.5))


## Botón con cualquier cosa adentro. `clave` lo identifica en las pruebas.
static func tocable(clave: String, dentro: Control, al_tocar: Callable, estilo := "claro", alto := 100.0) -> Button:
	var b := boton("", al_tocar, estilo)
	b.set_meta("clave", clave)
	b.custom_minimum_size.y = alto
	dentro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(dentro)
	dentro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dentro.offset_left = 16
	dentro.offset_right = -16
	dentro.offset_top = 8
	dentro.offset_bottom = -14
	return b


static func boton_icono(cual: String, al_tocar: Callable, estilo := "claro", tam := 84.0) -> Button:
	var i := icono(cual, tam * 0.5, ESTILOS[estilo][1])
	i.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var c := CenterContainer.new()
	c.add_child(i)
	var b := tocable(cual, c, al_tocar, estilo, tam)
	b.custom_minimum_size = Vector2(tam, tam)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


static func panel(color := BLANCO, margen := 22, radio := 22) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", caja(color, radio, margen))
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	return p


static func col(sep := 16, hijos: Array = []) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", sep)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for h in hijos:
		c.add_child(h)
	return c


## Columna con el contenido centrado en alto.
static func colm(sep := 0, hijos: Array = []) -> VBoxContainer:
	var c := col(sep, hijos)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	return c


static func fila(sep := 16, hijos: Array = []) -> HBoxContainer:
	var c := HBoxContainer.new()
	c.add_theme_constant_override("separation", sep)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for h in hijos:
		c.add_child(h)
	return c


static func grilla(columnas: int, sep := 12) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columnas
	g.add_theme_constant_override("h_separation", sep)
	g.add_theme_constant_override("v_separation", sep)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return g


static func crece(c: Control, peso := 1.0) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = peso
	return c


static func medio(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func hueco(w := 0.0, h := 0.0) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size = Vector2(w, h)
	return c


static func barra(v: float, color: Color, alto := 18.0, fondo := Color("cdd8f3")) -> Control:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.max_value = 1.0
	p.step = 0.001
	p.value = v
	p.custom_minimum_size.y = alto
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("background", caja(fondo, int(alto / 2), 0))
	p.add_theme_stylebox_override("fill", caja(color, int(alto / 2), 0))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Etiqueta corta con fondo.
static func pastilla(t: String, fondo: Color, tinta: Color, tam := 25) -> Control:
	var p := panel(fondo, 0, 12)
	var s: StyleBoxFlat = p.get_theme_stylebox("panel")
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 3
	s.content_margin_bottom = 4
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(texto(t, tam, tinta, true))
	return p


## Un color del club que se lea sobre blanco.
static func legible(club: Dictionary) -> Color:
	for k in ["c1", "c2"]:
		if Color(club[k]).get_luminance() < 0.5:
			return Color(club[k])
	return TINTA


static func franja(club: Dictionary, alto := 14.0) -> Control:
	var f := Franja.new()
	f.c1 = Color(club.c1)
	f.c2 = Color(club.c2)
	f.custom_minimum_size.y = alto
	return f


## La camiseta del club hecha cinta.
class Franja extends Control:
	var c1 := Color.WHITE
	var c2 := Color.BLACK

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		clip_contents = true

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), c1)
		var w := size.y * 1.7
		var x := -w
		while x < size.x + w:
			draw_colored_polygon(PackedVector2Array([Vector2(x + size.y, 0), Vector2(x + size.y + w, 0), Vector2(x + w, size.y), Vector2(x, size.y)]), c2)
			x += w * 2


static func icono(cual: String, tam := 40.0, color := TINTA) -> Control:
	var i := Icono.new()
	i.cual = cual
	i.color = color
	i.custom_minimum_size = Vector2(tam, tam)
	i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return i


## Íconos dibujados en una cuadrícula de 24.
class Icono extends Control:
	var cual := ""
	var color := Color.WHITE

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	func _p(v: Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		for i in range(0, v.size(), 2):
			out.append(Vector2(v[i], v[i + 1]) * size.x / 24.0)
		return out

	func _raya(v: Array, g := 2.4) -> void:
		draw_polyline(_p(v), color, g * size.x / 24.0, true)

	func _llena(v: Array) -> void:
		draw_colored_polygon(_p(v), color)

	func _bola(x: float, y: float, r: float) -> void:
		draw_circle(Vector2(x, y) * size.x / 24.0, r * size.x / 24.0, color, true, -1, true)

	func _aro(x: float, y: float, r: float, g := 2.4, a := 0.0, b := TAU) -> void:
		draw_arc(Vector2(x, y) * size.x / 24.0, r * size.x / 24.0, a, b, 32, color, g * size.x / 24.0, true)

	func _draw() -> void:
		match cual:
			"volver": _raya([15, 4, 7, 12, 15, 20], 3.2)
			"cerrar":
				_raya([5, 5, 19, 19], 3.4)
				_raya([19, 5, 5, 19], 3.4)
			"sigue": _raya([9, 4, 17, 12, 9, 20], 3.2)
			"jugar": _llena([6, 3, 21, 12, 6, 21])
			"rebobina":
				_llena([12, 4, 12, 20, 1.5, 12])
				_llena([22.5, 4, 22.5, 20, 12, 12])
			"pausa":
				_llena([5, 4, 10, 4, 10, 20, 5, 20])
				_llena([14, 4, 19, 4, 19, 20, 14, 20])
			"otra":
				_aro(12, 12.5, 7.6, 2.8, -PI * 0.32, PI * 1.42)
				_llena([12, 0.8, 19.5, 5.2, 12, 9.4])
			"casa":
				_llena([12, 2.5, 22.5, 12, 19.5, 12, 19.5, 21, 14.6, 21, 14.6, 14.5, 9.4, 14.5, 9.4, 21, 4.5, 21, 4.5, 12, 1.5, 12])
			"mapa":
				_raya([4, 20, 9, 13, 14, 16, 19.5, 8])
				_bola(4, 20, 2.6)
				_aro(19.5, 5.2, 2.6)
			"camiseta": _llena([8, 3, 10, 4.6, 14, 4.6, 16, 3, 23, 7.5, 20, 12.5, 17.5, 11, 17.5, 21.5, 6.5, 21.5, 6.5, 11, 4, 12.5, 1, 7.5])
			"copa":
				_llena([6.5, 3, 17.5, 3, 17, 10, 14, 14, 13.2, 14.4, 13.2, 18, 16.5, 19, 16.5, 21.5, 7.5, 21.5, 7.5, 19, 10.8, 18, 10.8, 14.4, 10, 14, 7, 10])
				_aro(6.2, 7, 3.2, 1.9, PI * 0.5, PI * 1.5)
				_aro(17.8, 7, 3.2, 1.9, -PI * 0.5, PI * 0.5)
			"mundo":
				_aro(12, 12, 9.2, 2.2)
				_raya([3, 12, 21, 12], 2)
				draw_set_transform(Vector2(12, 12) * size.x / 24.0, 0, Vector2(0.45, 1))
				draw_arc(Vector2.ZERO, 9.2 * size.x / 24.0, 0, TAU, 32, color, 3.0 * size.x / 24.0, true)
				draw_set_transform(Vector2.ZERO)
			"medalla":
				_llena([5, 2, 10, 2, 13.5, 9, 9, 11])
				_llena([19, 2, 14, 2, 10.5, 9, 15, 11])
				_aro(12, 15.6, 5.0, 3.4)
				_bola(12, 15.6, 1.9)
			"tabla":
				for i in 4:
					_bola(4.5, 5 + i * 4.8, 1.6)
					_raya([9, 5 + i * 4.8, 21, 5 + i * 4.8], 2.6)
			"persona":
				_bola(12, 7.2, 4.6)
				_llena([3.5, 21.5, 4.5, 17, 8, 14, 16, 14, 19.5, 17, 20.5, 21.5])
			"ajustes":
				for i in 8:
					var d := Vector2.UP.rotated(i * TAU / 8)
					draw_line((Vector2(12, 12) + d * 7) * size.x / 24.0, (Vector2(12, 12) + d * 11) * size.x / 24.0, color, 4.0 * size.x / 24.0, true)
				_aro(12, 12, 5.6, 4.2)
			"duda":
				_aro(12, 8.2, 4.6, 3.0, -PI, PI * 0.42)
				_raya([13.6, 12.4, 12, 13.8, 12, 16.4], 3.0)
				_bola(12, 20.6, 1.9)
			"candado":
				_llena([4.5, 10.5, 19.5, 10.5, 19.5, 21.5, 4.5, 21.5])
				_aro(12, 9.5, 4.6, 2.6, -PI, 0)
			"pelota":
				_aro(12, 12, 9.4, 2.0)
				_llena([12, 7.8, 16, 10.7, 14.5, 15.4, 9.5, 15.4, 8, 10.7])
				for i in 5:
					var d := Vector2.UP.rotated(i * TAU / 5)
					draw_line((Vector2(12, 12) + d * 4) * size.x / 24.0, (Vector2(12, 12) + d * 9.2) * size.x / 24.0, color, 1.7 * size.x / 24.0, true)
			"guante":
				# Cuatro dedos, el pulgar, la palma y el puño.
				for x in [6.6, 10.2, 13.8, 17.4]:
					_raya([x, 4.6 if x in [10.2, 13.8] else 6.2, x, 12], 3.1)
				_raya([3.0, 11.5, 6.6, 15.5], 3.1)
				_llena([5.0, 10.5, 19.0, 10.5, 18.6, 17.0, 5.6, 17.0])
				_llena([6.2, 18.6, 18.0, 18.6, 18.0, 22.0, 6.2, 22.0])
			"botin":
				_llena([2.5, 5.5, 8.5, 5, 10, 9.4, 18.5, 12, 22, 15.4, 21.5, 18, 2.5, 18])
				for x in [4.5, 9.0, 13.5, 18.0]:
					_llena([x, 18, x + 2.2, 18, x + 2.2, 21, x, 21])
			"festejo":
				_bola(12, 5, 3)
				_raya([12, 8.5, 12, 15], 3.6)
				_raya([3.5, 2.5, 12, 10, 20.5, 2.5], 2.6)
				_raya([7.5, 21.5, 12, 15, 16.5, 21.5], 2.8)
			"mejora": _llena([12, 2, 21.5, 12, 15.6, 12, 15.6, 21.5, 8.4, 21.5, 8.4, 12, 2.5, 12])
			"lapiz":
				_llena([4, 20.5, 5, 15.5, 15.5, 5, 19.5, 9, 9, 19.5])
				_llena([16.8, 3.7, 18.6, 2.2, 22, 5.6, 20.6, 7.6])
			"estadio":
				draw_set_transform(Vector2(12, 13) * size.x / 24.0, 0, Vector2(1, 0.62))
				draw_arc(Vector2.ZERO, 9.4 * size.x / 24.0, 0, TAU, 40, color, 4.0 * size.x / 24.0, true)
				draw_set_transform(Vector2.ZERO)
				_llena([8, 11.4, 16, 11.4, 16, 14.6, 8, 14.6])
			"si": _raya([4, 12.5, 10, 18.5, 20.5, 6], 3.6)


static func estrella(prendida: bool, tam := 40.0) -> Control:
	var e := Estrella.new()
	e.prendida = prendida
	e.custom_minimum_size = Vector2(tam, tam)
	e.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return e


class Estrella extends Control:
	var prendida := false
	var tenue := false ## sobre fondos oscuros, la apagada es sólo una sombra

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var p := PackedVector2Array()
		var r := size.x * 0.5
		for i in 10:
			p.append(size * 0.5 + Vector2.UP.rotated(i * PI / 5) * (r if i % 2 == 0 else r * 0.46))
		if tenue and not prendida:
			draw_colored_polygon(p, Color(0, 0, 0, 0.28))
			return
		draw_colored_polygon(p, Color("ffc21a") if prendida else Color("c4cee9"))
		p.append(p[0])
		draw_polyline(p, Color("101a3c"), maxf(1.5, size.x * 0.05), true)


static func escudo(club: Dictionary, tam := 72) -> Control:
	var e := Escudo.new()
	e.club = club
	e.custom_minimum_size = Vector2(tam, tam * 1.12)
	e.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	e.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return e


class Escudo extends Control:
	var club := {}
	var _letras := Control.new()

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		material = ShaderMaterial.new()
		material.shader = preload("res://escena/sombreado/escudo.gdshader")
		_letras.mouse_filter = MOUSE_FILTER_IGNORE
		_letras.set_anchors_preset(PRESET_FULL_RECT)
		_letras.draw.connect(_escribir)
		add_child(_letras)

	func _draw() -> void:
		Escudos.vestir(material, club)
		draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
		_letras.queue_redraw()

	func _escribir() -> void:
		if Escudos.propio(club):
			return
		var u := size.x / 2.0
		match Escudos.diseno(club):
			0: _siglas(-0.71, 0.5 * u)
			3: _siglas(0.43, 0.46 * u)
			1:
				if size.x >= 60:
					_anillo(u)

	func _siglas(y: float, tam: float) -> void:
		var f: Font = preload("res://arte/Anton-Regular.ttf")
		var t := maxi(6, roundi(tam))
		var s: String = club.sigla
		var ancho := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x
		_letras.draw_string(f, Vector2((size.x - ancho) / 2.0, size.y / 2.0 + y * size.x / 2.0 + t * 0.43), s, HORIZONTAL_ALIGNMENT_LEFT, -1, t, Escudos.colores(club).letra)

	## El nombre del club por el anillo, de izquierda a derecha por arriba.
	func _anillo(u: float) -> void:
		var f: Font = preload("res://arte/Anton-Regular.ttf")
		var s: String = club.nombre.to_upper()
		var r := (Vector2(0.72, 0.72) if Escudos.marco(club) == 2 else Vector2(0.58, 0.81)) * u
		var t := maxi(5, roundi(u * 0.23))
		var aire := t * 0.07
		var largo := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x + aire * s.length()
		var tope := (r.x + r.y) / 2.0 * 4.5
		if largo > tope:
			t = maxi(4, floori(t * tope / largo))
			aire = t * 0.07
			largo = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x + aire * s.length()
		var color: Color = Escudos.colores(club).letra
		# Recorre la elipse de a pasitos hasta juntar el largo que ocupa cada letra.
		var ang := -PI / 2.0 - _mitad(r, largo)
		for l in s:
			var w := f.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x + aire
			ang = _andar(ang, r, w / 2.0)
			var p := size / 2.0 + Vector2(cos(ang) * r.x, sin(ang) * r.y)
			_letras.draw_set_transform(p, Vector2(-sin(ang) * r.x, cos(ang) * r.y).angle())
			_letras.draw_string(f, Vector2(-(w - aire) / 2.0, t * 0.43), l, HORIZONTAL_ALIGNMENT_LEFT, -1, t, color)
			ang = _andar(ang, r, w / 2.0)
		_letras.draw_set_transform(Vector2.ZERO)

	func _andar(ang: float, r: Vector2, cuanto: float) -> float:
		for i in 6:
			ang += cuanto / 6.0 / Vector2(sin(ang) * r.x, cos(ang) * r.y).length()
		return ang

	func _mitad(r: Vector2, largo: float) -> float:
		var a := -PI / 2.0
		for i in 8:
			a = _andar(a, r, largo / 16.0)
		return a + PI / 2.0
