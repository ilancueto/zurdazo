class_name Mapa
extends Pantalla
## El Camino: el mapa de niveles, con tu jugador parado donde va y el afiche de cada uno.


## `abre`: nivel cuyo afiche se abre solo. `desde`: el nivel que acabás de pasar; tu jugador camina de uno al otro.
func camino(abre := -1, desde := -1) -> void:
	if not Partida.hay_heroe():
		ir.call_deferred(m.historia.elegir)
		return
	m.sin_modelo()
	var c: VBoxContainer = m.hoja("El Camino", Callable(), "mapa", m.estrellas_juntas())
	var caja: ScrollContainer = m.pantalla.get_meta("lista")
	var esta: Control = m.pantalla
	var t := Tablero.new()
	t.toca = func(n: int): _tocar_nivel(n)
	t.parado = desde if desde >= 0 else (abre if abre >= 0 else Partida.siguiente_nivel())
	t.mi_cara = func(): ir(aspecto)
	c.add_child(t)
	var margen: MarginContainer = m.pantalla.get_meta("margen")
	margen.add_theme_constant_override("margin_left", 0)
	margen.add_theme_constant_override("margin_right", 0)
	m.baja_a = func():
		var ve := func(n: float): caja.scroll_vertical = int(t.punto(n).y - caja.size.y * 0.55)
		ve.call(float(t.parado))
		if abre < 0:
			return
		var tw := esta.create_tween()
		if desde >= 0 and desde != abre:
			tw.tween_interval(0.35)
			tw.tween_method(func(u: float):
				t.andar(u)
				ve.call(u), float(desde), float(abre), 0.9).set_trans(Tween.TRANS_SINE)
			tw.tween_callback(Sonido.toca.bind("toque"))
		tw.tween_interval(0.25)
		tw.tween_callback(func():
			if m.pantalla == esta:
				afiche(abre))


## Mientras falte algo de la historia, los niveles nuevos esperan.
func _tocar_nivel(n: int) -> void:
	if n == Partida.siguiente_nivel() and Partida.falta_en_camino() != "":
		m.historia.seguir()
	else:
		afiche(n)


func afiche(n: int) -> void:
	var p: Control = m.pantalla
	if p.has_node("afiche"):
		return
	var a := Afiche.new(n, m.ir_camino.bind(n), func():
		p.get_node("afiche").queue_free()
		p.get_node("afiche").name = "viejo")
	a.name = "afiche"
	p.add_child(a)


func aspecto() -> void:
	var club := Partida.camino_club(Partida.siguiente_nivel())
	m.juego.cancha.armar(Camino.POTRERO, 1, Camino.ESQUINA)
	var viste := func(): m.posar("quieto", Juego.ropa_mia(club, Partida.h))
	viste.call()
	var c: VBoxContainer = m.bandeja("Tu jugador", func():
		Partida.guardar()
		ir(camino), 0.6, club)
	m.carrera._rasgos(c, Partida.h, aspecto, viste)


## Cada capítulo es una cancha vista desde arriba; los niveles son los toques que van de un arco al otro.
class Tablero extends Control:
	const ALTO := 1540.0
	const PASTOS := [["9a7a4a", "8f7043"], ["6f9a45", "648d3d"], ["3f9a4c", "378c43"], ["1f6f4f", "1a6346"], ["37a05a", "2f9250"]]
	const LADO := [-0.2, 0.17, 0.25, -0.08, -0.25, 0.05]
	var toca: Callable
	var mi_cara: Callable
	var parado := 0
	var _yo: Button
	var _t := 0.0
	var _boton_actual: Button

	func _init() -> void:
		custom_minimum_size.y = ALTO * Camino.CAPITULOS.size()
		size_flags_horizontal = SIZE_EXPAND_FILL
		mouse_filter = MOUSE_FILTER_PASS
		resized.connect(_acomodar)

	func lugar(n: int) -> Vector2:
		var k: int = Camino.NIVELES[n][0]
		var ids := Camino.de(k)
		var i := ids.find(n)
		var medio := minf(size.x, 900.0)
		return Vector2(size.x / 2 + LADO[(i + k * 2) % LADO.size()] * medio, custom_minimum_size.y - k * ALTO - 420 - i * (ALTO - 640) / (ids.size() - 1))

	## Un lugar entre dos niveles, por la misma curva que dibuja el pase.
	func punto(v: float) -> Vector2:
		var n := int(v)
		if n + 1 >= Camino.NIVELES.size() or is_equal_approx(v, n):
			return lugar(n)
		var u := v - n
		var a := lugar(n)
		var b := lugar(n + 1)
		var medio := (a + b) / 2 + (b - a).orthogonal() * (0.22 if n % 2 else -0.22)
		return a.lerp(medio, u).lerp(medio.lerp(b, u), u)

	func andar(v: float) -> void:
		var u := v - floorf(v)
		_yo.position = punto(v) + Vector2(-54, -168 - sin(u * PI) * 40.0)

	func _ready() -> void:
		var sigue := Partida.siguiente_nivel()
		for k in Camino.CAPITULOS.size():
			var cap: Dictionary = Camino.CAPITULOS[k]
			var suma := 0
			for n in Camino.de(k):
				suma += Partida.estrellas(n).reduce(func(a, b): return a + b)
			var club := Partida.camino_capitulo(k)
			var cartel := Kit.panel(Kit.BLANCO, 16)
			cartel.name = "cartel%d" % k
			cartel.add_child(Kit.fila(14, [Kit.escudo(club, 66) if club.size() else Kit.icono("candado", 50, Kit.GRIS), Kit.colm(-2, [Kit.cifra(cap.nombre, 38), Kit.fila(8, [Kit.estrella(true, 28), Kit.texto("%d de %d" % [suma, Camino.de(k).size() * 3], 25, Kit.GRIS, true)])])]))
			add_child(cartel)
		for n in Camino.NIVELES.size():
			var abierto := Partida.nivel_abierto(n)
			var e := Partida.estrellas(n)
			var grande := n == sigue
			var b := Kit.boton("", func(): toca.call(n), "claro")
			b.name = "nivel%d" % (n + 1)
			b.set_meta("clave", "nivel%d" % (n + 1))
			b.disabled = not abierto
			var tam := 156.0 if grande else 124.0
			b.custom_minimum_size = Vector2(tam, tam)
			var fondo: Color = Kit.SOL if grande else (Kit.BLANCO if abierto else Color("8fa3cf"))
			for x in ["normal", "hover", "pressed", "disabled"]:
				b.add_theme_stylebox_override(x, Kit.tecla(fondo, int(tam / 2), 10, 0))
			var dentro: Control = Kit.cifra(str(n + 1), 64 if grande else 50) if abierto else Kit.icono("candado", 46, Color(Kit.TINTA, 0.55))
			var medio := CenterContainer.new()
			medio.mouse_filter = MOUSE_FILTER_IGNORE
			medio.add_child(dentro)
			b.add_child(medio)
			medio.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			medio.offset_bottom = -10
			if abierto:
				var f := Kit.fila(2)
				for i in 3:
					f.add_child(Kit.estrella(e[i] > 0, 44 if i != 1 else 50))
				b.add_child(f)
				f.position = Vector2(tam / 2 - 71, tam - 18)
			if grande:
				_boton_actual = b
				b.pivot_offset = Vector2(tam, tam) / 2
			add_child(b)
		for i in 2:
			var f := Historia.foto(i)
			if f and Partida.h.clubes.size() > i:
				_pegar_foto(f, i)
		_yo = Button.new()
		_yo.name = "yo"
		_yo.set_meta("clave", "mi jugador")
		_yo.flat = true
		_yo.size = Vector2(108, 108)
		_yo.pressed.connect(func(): mi_cara.call())
		_yo.add_child(Retrato.cara(Juego.ropa_mia(Partida.camino_club(parado), Partida.h), 108.0))
		add_child(_yo)
		_acomodar()

	## La foto de la firma, pegada en el mapa como en un álbum.
	func _pegar_foto(f: Texture2D, i: int) -> void:
		var marco := Panel.new()
		var s := Kit.caja(Color.WHITE, 4, 0)
		s.shadow_color = Color(0, 0, 0, 0.35)
		s.shadow_size = 10
		marco.add_theme_stylebox_override("panel", s)
		marco.mouse_filter = MOUSE_FILTER_IGNORE
		marco.size = Vector2(256, 236)
		marco.rotation = 0.07 if i else -0.08
		marco.name = "foto%d" % i
		var r := TextureRect.new()
		r.texture = f
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.position = Vector2(12, 12)
		r.size = Vector2(232, 174)
		r.mouse_filter = MOUSE_FILTER_IGNORE
		marco.add_child(r)
		var l := Kit.medio(Kit.texto("Mi primer club" if i == 0 else "El gran salto", 26, Kit.TINTA, true))
		l.position = Vector2(0, 190)
		l.size = Vector2(256, 40)
		marco.add_child(l)
		add_child(marco)

	func _acomodar() -> void:
		for h in get_children():
			var nombre := String(h.name)
			if nombre.begins_with("nivel"):
				h.position = lugar(int(nombre.trim_prefix("nivel")) - 1) - h.custom_minimum_size / 2
			elif nombre.begins_with("cartel"):
				h.reset_size()
				h.position = Vector2((size.x - h.size.x) / 2, custom_minimum_size.y - int(nombre.trim_prefix("cartel")) * ALTO - 236)
			elif nombre.begins_with("foto"):
				# Del otro lado del nivel con el que se firmó.
				var n := Camino.PARTIDOS - 1 if nombre == "foto0" else Camino.SALTO - 1
				var p := lugar(n)
				h.position = Vector2(clampf(p.x + (110.0 if p.x < size.x / 2 else -366.0), 40.0, size.x - 296.0), p.y - 90)
		if _yo:
			andar(parado)
		queue_redraw()

	func _process(dt: float) -> void:
		_t += dt
		if _boton_actual:
			_boton_actual.scale = Vector2.ONE * (1.0 + 0.05 * sin(_t * 4.2))

	func _draw() -> void:
		var azar := RandomNumberGenerator.new()
		var sigue := Partida.siguiente_nivel()
		for k in Camino.CAPITULOS.size():
			var club := Partida.camino_capitulo(k)
			var abajo := custom_minimum_size.y - k * ALTO
			var c1 := Color(club.get("c1", "6f80b8"))
			var c2 := Color(club.get("c2", "dfe5f5"))
			azar.seed = 40 + k
			# Tribunas alrededor, con su gente.
			draw_rect(Rect2(0, abajo - ALTO, size.x, ALTO), Color("6b5a43") if k == 0 else Color("2a3357"))
			var ancho := minf(size.x - 96, 820.0)
			var x0 := (size.x - ancho) / 2
			var fila := 0
			var y := abajo - ALTO + 12
			while y < abajo:
				for lado in [-1, 1]:
					for i in int(x0 / 20.0) + 1:
						if azar.randf() < [0.12, 0.6, 0.85, 0.95, 0.95][k]:
							var px: float = x0 - 26 - i * 20 if lado < 0 else x0 + ancho + 26 + i * 20
							var tono: Color = c1 if azar.randf() < 0.5 else (c2 if azar.randf() < 0.6 else Color("e8d9c0"))
							draw_circle(Vector2(px + (10 if fila % 2 else 0) * lado, y), 7.0, tono.darkened(azar.randf() * 0.25), true, -1, true)
				y += 18
				fila += 1
			var campo := Rect2(x0, abajo - ALTO + 70, ancho, ALTO - 104)
			var franjas := 12
			for i in franjas:
				draw_rect(Rect2(campo.position.x, campo.position.y + campo.size.y * i / franjas, ancho, campo.size.y / franjas + 1), Color(PASTOS[k][i % 2]))
			var cal := Color(1, 1, 1, 0.55)
			var linea := campo.grow(-18)
			draw_rect(linea, cal, false, 5.0)
			var centro := linea.get_center()
			draw_line(Vector2(linea.position.x, centro.y), Vector2(linea.end.x, centro.y), cal, 5.0)
			draw_arc(centro, 105, 0, TAU, 64, cal, 5.0, true)
			for s in [0, 1]:
				var yy: float = linea.position.y if s == 0 else linea.end.y
				var dir := 1.0 if s == 0 else -1.0
				for a: Vector2 in [Vector2(0.58, 190), Vector2(0.28, 74)]:
					var w := linea.size.x * a.x
					draw_rect(Rect2(centro.x - w / 2, yy if s == 0 else yy - a.y, w, a.y), cal, false, 5.0)
				var arco := Rect2(centro.x - 78, yy - 34 if s == 0 else yy, 156, 34)
				draw_rect(arco, Color(1, 1, 1, 0.25))
				draw_rect(arco, Color.WHITE, false, 6.0)
				draw_circle(Vector2(centro.x, yy + dir * 130), 6, cal)
		# Los toques, de nivel a nivel; el último de cada capítulo va al arco.
		for n in Camino.NIVELES.size():
			var a := lugar(n)
			var k: int = Camino.NIVELES[n][0]
			var ultimo: bool = n + 1 == Camino.NIVELES.size() or Camino.NIVELES[n + 1][0] != k
			var b := Vector2(size.x / 2, custom_minimum_size.y - (k + 1) * ALTO + 84) if ultimo else lugar(n + 1)
			var medio := (a + b) / 2 + (b - a).orthogonal() * (0.22 if n % 2 else -0.22)
			var puntos := PackedVector2Array()
			for i in 25:
				var u := i / 24.0
				puntos.append(a.lerp(medio, u).lerp(medio.lerp(b, u), u))
			if n < sigue:
				draw_polyline(puntos, Color(Kit.TINTA, 0.35), 20, true)
				draw_polyline(puntos, Kit.SOL, 12, true)
			else:
				for i in range(0, 24, 2):
					draw_line(puntos[i], puntos[i + 1], Color(1, 1, 1, 0.75), 9, true)
