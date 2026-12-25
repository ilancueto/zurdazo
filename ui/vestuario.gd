class_name Vestuario
extends Pantalla
## La tienda: botines, pelotas, festejos y mejoras. Nada tiene precio.

const ICONOS := {botines = "botin", pelotas = "pelota", festejos = "festejo", mejoras = "mejora"}
var _rubro := "botines"
var _mira := "" ## festejo que se está mostrando


func tienda() -> void:
	m.escenario()
	var pose: String = Tienda.COSAS[_mira if _mira != "" else Partida.d.usa.festejos].pose
	m.posar(pose if _rubro == "festejos" else "quieto")
	var c: VBoxContainer = m.bandeja("Tienda", Callable(), 0.6, {}, "camiseta")
	var tabs := Kit.fila(8)
	for k: String in Tienda.RUBROS:
		var puesto := k == _rubro
		tabs.add_child(Kit.crece(Kit.tocable(Tienda.RUBROS[k], Kit.colm(2, [Carrera._solo(Kit.icono(ICONOS[k], 38, Color.WHITE if puesto else Kit.TINTA)), Kit.medio(Kit.texto(Tienda.RUBROS[k], 22, Color.WHITE if puesto else Kit.TINTA, true))]), func():
			_rubro = k
			_mira = ""
			ir(tienda), "azul" if puesto else "nube", 104)))
	c.add_child(tabs)
	if _rubro == "mejoras":
		c.add_child(Kit.parrafo("Tocá una para prenderla o apagarla cuando quieras.", 26))
	var g := Kit.grilla(2, 12)
	for id: String in Tienda.de(_rubro):
		g.add_child(Kit.crece(_ficha(id)))
	c.add_child(g)


func _ficha(id: String) -> Control:
	var x: Dictionary = Tienda.COSAS[id]
	var tiene := Partida.tiene(id)
	var usa := Partida.en_uso(id)
	var p := Kit.panel(Color("fff3c0") if usa else Kit.NUBE, 14, 18)
	if usa:
		var s: StyleBoxFlat = p.get_theme_stylebox("panel")
		s.border_color = Kit.SOL
		s.set_border_width_all(5)
	var dibujo: Control
	if x.has("c1"):
		var d := Muestra.new()
		d.c1 = Color(x.c1)
		d.c2 = Color(x.c2)
		d.redonda = _rubro == "pelotas"
		dibujo = d
	else:
		dibujo = Kit.icono(ICONOS[_rubro], 84, Kit.AZUL)
	dibujo.custom_minimum_size.y = 104 if x.has("c1") else 84
	var t := "Conseguir"
	if tiene:
		t = ("Apagar" if usa else "Prender") if _rubro == "mejoras" else ("En uso" if usa else "Usar")
	var b := Kit.boton(t, func():
		if tiene:
			Partida.usar(id)
		else:
			Partida.conseguir(id)
			Sonido.toca("logro")
		if x.has("pose"):
			_mira = id
		ir(tienda), "fuerte" if not tiene else ("verde" if usa else "azul"), 27)
	b.custom_minimum_size.y = 80
	var dice := Kit.medio(Kit.parrafo(x.texto, 23))
	dice.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.add_child(Kit.col(4, [Carrera._solo(dibujo), Kit.medio(Kit.titulo(x.nombre, 30)), dice, b]))
	return p


class Muestra extends Control:
	var c1 := Color.WHITE
	var c2 := Color.BLACK
	var redonda := false

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(150, 104)

	func _draw() -> void:
		draw_set_transform(size / 2 - Vector2(42, 36) * 1.45, 0, Vector2.ONE * 1.45)
		var m := Vector2(42, 36)
		if redonda:
			draw_circle(m, 33, Kit.TINTA, true, -1, true)
			draw_circle(m, 31, c1, true, -1, true)
			var p := PackedVector2Array()
			for i in 5:
				p.append(m + Vector2.UP.rotated(i * TAU / 5) * 12)
			draw_colored_polygon(p, c2)
			for i in 5:
				var d := Vector2.UP.rotated(i * TAU / 5)
				draw_line(m + d * 12, m + d * 21, c2, 3, true)
				draw_circle(m + d * 25, 5.5, c2, true, -1, true)
			draw_circle(m + Vector2(-11, -13), 7, Color(1, 1, 1, 0.35), true, -1, true)
		else:
			# Perfil de un botín: capellada, lengua, puntera, suela y tapones.
			var s := PackedVector2Array()
			var c := Curve2D.new()
			c.add_point(Vector2(6, 14), Vector2.ZERO, Vector2(6, -5))
			c.add_point(Vector2(26, 11), Vector2(-6, -1), Vector2(3, 8))
			c.add_point(Vector2(42, 25), Vector2(-8, -3), Vector2(8, 4))
			c.add_point(Vector2(68, 35), Vector2(-9, -2), Vector2(10, 3))
			c.add_point(Vector2(80, 49), Vector2(1, -8), Vector2(0, 5))
			c.add_point(Vector2(74, 55), Vector2(4, 0), Vector2(-20, 1))
			c.add_point(Vector2(8, 55), Vector2(10, 1), Vector2(-5, -8))
			c.add_point(Vector2(6, 14), Vector2(-4, 14), Vector2.ZERO)
			s = c.tessellate(4, 3)
			s.remove_at(s.size() - 1)
			for i in 4:
				draw_rect(Rect2(12 + i * 17, 55, 8, 9), Kit.TINTA)
			draw_colored_polygon(s, c1)
			for i in 3:
				draw_line(Vector2(33 + i * 9, 46 + i), Vector2(43 + i * 9, 30 + i * 3), c2, 4.5, true)
			draw_line(Vector2(9, 51), Vector2(76, 51.5), c2, 3.5, true)
			for i in 4:
				draw_line(Vector2(27 + i * 6.5, 19 + i * 4.4), Vector2(32 + i * 6.5, 14 + i * 4.8), Color.WHITE if c1.get_luminance() < 0.6 else Kit.TINTA, 2, true)
			s.append(s[0])
			draw_polyline(s, Kit.TINTA, 2.5, true)
