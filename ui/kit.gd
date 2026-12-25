class_name Kit
## Piezas de interfaz compartidas: colores, textos, botones y paneles.

const AZUL := Color("1437c9")
const NOCHE := Color("0c1a5c")
const TINTA := Color("101a3c")
const CREMA := Color("f4f1ea")
const CORAL := Color("ff4b3e")
const LIMA := Color("d8f34e")
const GRIS := Color("5b6484")

static var _tema: Theme


static func tema() -> Theme:
	if _tema:
		return _tema
	var t := Theme.new()
	t.default_font = preload("res://arte/Barlow-Medium.ttf")
	t.default_font_size = 28
	t.set_color("font_color", "Label", TINTA)
	for estado in ["normal", "focus"]:
		t.set_stylebox(estado, "LineEdit", caja(Color.WHITE, 14, 18, TINTA if estado == "normal" else CORAL, 3))
		t.set_stylebox(estado, "TextEdit", caja(Color.WHITE, 14, 18, TINTA if estado == "normal" else CORAL, 3))
	for clase in ["LineEdit", "TextEdit"]:
		t.set_color("font_color", clase, TINTA)
		t.set_color("caret_color", clase, TINTA)
		t.set_color("font_placeholder_color", clase, Color(GRIS, 0.8))
	t.set_stylebox("slider", "HSlider", caja(Color("c9cee0"), 8, 7))
	t.set_stylebox("grabber_area", "HSlider", caja(AZUL, 8, 7))
	t.set_stylebox("grabber_area_highlight", "HSlider", caja(AZUL, 8, 7))
	var perilla := GradientTexture2D.new()
	perilla.width = 48
	perilla.height = 48
	perilla.fill = GradientTexture2D.FILL_RADIAL
	perilla.fill_from = Vector2(0.5, 0.5)
	perilla.fill_to = Vector2(0.5, 0.0)
	var g := Gradient.new()
	g.set_color(0, CORAL)
	g.set_color(1, Color(CORAL, 0))
	g.add_point(0.9, CORAL)
	perilla.gradient = g
	for i in ["grabber", "grabber_highlight"]:
		t.set_icon(i, "HSlider", perilla)
	var barra := caja(Color(TINTA, 0.25), 5, 0)
	barra.content_margin_left = 4
	barra.content_margin_right = 4
	t.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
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


static func titulo(texto: String, tam := 52, color := TINTA) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", preload("res://arte/Anton-Regular.ttf"))
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func texto(t: String, tam := 28, color := TINTA, fuerte := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	if fuerte:
		l.add_theme_font_override("font", preload("res://arte/Barlow-Bold.ttf"))
	return l


static func parrafo(t: String, tam := 27, color := GRIS) -> Label:
	var l := texto(t, tam, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## estilo: "fuerte" (coral), "azul", "claro", "lima", "borde"
static func boton(t: String, al_tocar: Callable, estilo := "azul", tam := 32) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, 88)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", preload("res://arte/Barlow-Bold.ttf"))
	b.add_theme_font_size_override("font_size", tam)
	var fondo: Color = {fuerte = CORAL, azul = AZUL, claro = Color.WHITE, lima = LIMA, borde = Color(1, 1, 1, 0.0)}[estilo]
	var letra: Color = {fuerte = Color.WHITE, azul = Color.WHITE, claro = TINTA, lima = TINTA, borde = TINTA}[estilo]
	for par: Array in [["normal", 0.0], ["hover", 0.06], ["pressed", 0.16], ["disabled", 0.0]]:
		var c := fondo.darkened(par[1]) if fondo.a > 0 else Color(TINTA, par[1])
		var s := caja(c if par[0] != "disabled" else Color(GRIS, 0.25), 16, 18, Color(TINTA, 0.85) if estilo == "borde" else Color.TRANSPARENT, 3 if estilo == "borde" else 0)
		b.add_theme_stylebox_override(par[0], s)
	for n in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(n, letra)
	b.add_theme_color_override("font_disabled_color", Color(TINTA, 0.5))
	b.pressed.connect(func():
		Sonido.toca("toque")
		al_tocar.call())
	return b


static func panel(color := Color.WHITE, margen := 22, radio := 20) -> PanelContainer:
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


static func fila(sep := 16, hijos: Array = []) -> HBoxContainer:
	var c := HBoxContainer.new()
	c.add_theme_constant_override("separation", sep)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for h in hijos:
		c.add_child(h)
	return c


static func crece(c: Control, peso := 1.0) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = peso
	return c


static func medio(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func estrella(prendida: bool, tam := 40.0) -> Control:
	var e := Estrella.new()
	e.prendida = prendida
	e.custom_minimum_size = Vector2(tam, tam)
	e.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return e


class Estrella extends Control:
	var prendida := false

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var p := PackedVector2Array()
		var r := size.x * 0.5
		for i in 10:
			p.append(size * 0.5 + Vector2.UP.rotated(i * PI / 5) * (r if i % 2 == 0 else r * 0.46))
		draw_colored_polygon(p, Color("ffc21a") if prendida else Color("aab2cc"))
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

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	func _forma(margen: float) -> PackedVector2Array:
		var p := PackedVector2Array()
		var w := size.x - margen * 2
		var h := size.y - margen * 2
		p.append(Vector2(margen, margen + h * 0.06))
		p.append(Vector2(margen + w * 0.5, margen))
		p.append(Vector2(margen + w, margen + h * 0.06))
		for i in 9:
			var u := i / 8.0
			p.append(Vector2(margen + w * (0.5 + 0.5 * cos(u * PI)), margen + h * (0.55 + 0.45 * sin(u * PI))))
		return p

	func _draw() -> void:
		var c1 := Color(club.c1)
		var c2 := Color(club.c2)
		draw_colored_polygon(_forma(0), Color("101a3c"))
		var dentro := _forma(size.x * 0.05)
		draw_colored_polygon(dentro, c1)
		var c3 := Color(club.get("c3", club.c2))
		var bandas := []
		var w := size.x
		var h := size.y
		match int(club.dibujo):
			1:
				for i in 3:
					bandas.append(Rect2(w * (0.14 + i * 0.29), 0, w * 0.14, h))
			3:
				bandas.append(Rect2(w * 0.5, 0, w * 0.5, h))
			5:
				bandas.append(Rect2(0, h * 0.34, w, h * 0.32))
			7:
				bandas.append(Rect2(w * 0.32, 0, w * 0.36, h))
			8:
				for i in 6:
					bandas.append(Rect2(w * (0.13 + i * 0.14), 0, w * 0.03, h))
			9:
				bandas.append(Rect2(0, 0, w * 0.2, h))
				bandas.append(Rect2(w * 0.8, 0, w * 0.2, h))
			10:
				bandas.append(Rect2(w * 0.5, 0, w * 0.5, h * 0.48))
				bandas.append(Rect2(0, h * 0.48, w * 0.5, h * 0.52))
			11:
				bandas.append(Rect2(0, 0, w, h * 0.3))
			4:
				for i in 3:
					bandas.append(Rect2(0, h * (0.1 + i * 0.3), w, h * 0.15))
		for b: Rect2 in bandas:
			for poli in Geometry2D.intersect_polygons(dentro, PackedVector2Array([b.position, b.position + Vector2(b.size.x, 0), b.end, b.position + Vector2(0, b.size.y)])):
				draw_colored_polygon(poli, c2)
		if int(club.dibujo) == 2:
			for poli in Geometry2D.intersect_polygons(dentro, PackedVector2Array([Vector2(0, h * 0.1), Vector2(w * 0.25, 0), Vector2(w, h * 0.75), Vector2(w * 0.8, h)])):
				draw_colored_polygon(poli, c2)
		if int(club.dibujo) == 6:
			var uve := PackedVector2Array([Vector2(0, h * 0.02), Vector2(w * 0.24, h * 0.02), Vector2(w * 0.5, h * 0.6), Vector2(w * 0.76, h * 0.02), Vector2(w, h * 0.02), Vector2(w * 0.5, h * 0.95)])
			for poli in Geometry2D.intersect_polygons(dentro, uve):
				draw_colored_polygon(poli, c2)
		var borde := dentro.duplicate()
		borde.append(dentro[0])
		draw_polyline(borde, c3 if c3 != c1 else c2, maxf(1.5, w * 0.035), true)
		var f: Font = preload("res://arte/Anton-Regular.ttf")
		var t := int(w * 0.36)
		var s := String(club.sigla)
		var ancho := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x
		var p := Vector2((w - ancho) / 2, h * 0.62)
		draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, t, maxi(4, int(w * 0.11)), Color("101a3c"))
		draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, t, Color.WHITE)
