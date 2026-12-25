class_name Mapa
extends Pantalla
## El Camino: el mapa de niveles, la previa de cada uno y el resultado.


func camino() -> void:
	m.sin_modelo()
	var c: VBoxContainer = m.hoja("El Camino", Callable(), "mapa", m.estrellas_juntas())
	var caja: ScrollContainer = m.pantalla.get_meta("lista")
	var t := Tablero.new()
	t.toca = func(n: int): ir(paso.bind(n))
	c.add_child(t)
	var margen: MarginContainer = m.pantalla.get_meta("margen")
	margen.add_theme_constant_override("margin_left", 0)
	margen.add_theme_constant_override("margin_right", 0)
	m.baja_a = func(): caja.scroll_vertical = int(t.lugar(Partida.siguiente_nivel()).y - caja.size.y * 0.55)


## Cada capítulo es una cancha vista desde arriba; los niveles son los toques que van de un arco al otro.
class Tablero extends Control:
	const ALTO := 1540.0
	const PASTOS := [["9a7a4a", "8f7043"], ["6f9a45", "648d3d"], ["3f9a4c", "378c43"], ["1f6f4f", "1a6346"], ["37a05a", "2f9250"]]
	const LADO := [-0.2, 0.17, 0.25, -0.08, -0.25, 0.05]
	var toca: Callable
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

	func _ready() -> void:
		var sigue := Partida.siguiente_nivel()
		for k in Camino.CAPITULOS.size():
			var cap: Dictionary = Camino.CAPITULOS[k]
			var suma := 0
			for n in Camino.de(k):
				suma += Partida.estrellas(n).reduce(func(a, b): return a + b)
			var cartel := Kit.panel(Kit.BLANCO, 16)
			cartel.name = "cartel%d" % k
			cartel.add_child(Kit.fila(14, [Kit.escudo(cap.club, 66), Kit.colm(-2, [Kit.cifra(cap.nombre, 38), Kit.fila(8, [Kit.estrella(true, 28), Kit.texto("%d de %d" % [suma, Camino.de(k).size() * 3], 25, Kit.GRIS, true)])])]))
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
		_acomodar()

	func _acomodar() -> void:
		for h in get_children():
			var nombre := String(h.name)
			if nombre.begins_with("nivel"):
				h.position = lugar(int(nombre.trim_prefix("nivel")) - 1) - h.custom_minimum_size / 2
			elif nombre.begins_with("cartel"):
				h.reset_size()
				h.position = Vector2((size.x - h.size.x) / 2, custom_minimum_size.y - int(nombre.trim_prefix("cartel")) * ALTO - 236)
		queue_redraw()

	func _process(dt: float) -> void:
		_t += dt
		if _boton_actual:
			_boton_actual.scale = Vector2.ONE * (1.0 + 0.05 * sin(_t * 4.2))

	func _draw() -> void:
		var azar := RandomNumberGenerator.new()
		var sigue := Partida.siguiente_nivel()
		for k in Camino.CAPITULOS.size():
			var cap: Dictionary = Camino.CAPITULOS[k]
			var abajo := custom_minimum_size.y - k * ALTO
			var c1 := Color(cap.club.c1)
			var c2 := Color(cap.club.c2)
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


func _pedidos(n: int, prendidas: Array, nuevas := []) -> Control:
	var v := Kit.col(10)
	var pide := Camino.objetivos(n)
	for i in 3:
		var t := Kit.parrafo(Camino.texto(pide[i]), 30, Kit.TINTA)
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var f := Kit.fila(16, [Kit.estrella(prendidas[i] > 0, 48), t])
		if i in nuevas:
			f.add_child(Kit.pastilla("Nueva", Kit.SOL, Kit.TINTA, 23))
		var p := Kit.panel(Kit.NUBE, 14, 16)
		p.add_child(f)
		v.add_child(p)
	return v


func _ropa(n: int) -> Dictionary:
	return Juego.ropa_mia(Camino.capitulo(n).club, Partida.c.jugador if Partida.hay_carrera() else {peinado = "jopo"})


func paso(n: int) -> void:
	var cap := Camino.capitulo(n)
	m.juego.cancha.armar(cap.club, cap.hora, cap.otro)
	m.posar("espalda" if n % 2 else "quieto", _ropa(n))
	var c: VBoxContainer = m.bandeja("", Callable(), 0.56, cap.club)
	c.add_child(Kit.fila(16, [Kit.escudo(cap.club, 88), Kit.crece(Kit.colm(-2, [Kit.texto("%s, nivel %d" % [cap.nombre, n + 1], 26, Kit.GRIS, true), Kit.titulo(Camino.NIVELES[n][1], 48)]))]))
	c.add_child(Kit.parrafo(Camino.NIVELES[n][2], 29, Kit.TINTA))
	c.add_child(_pedidos(n, Partida.estrellas(n)))
	m.pie([Kit.fila(12, [Kit.boton_icono("mapa", ir.bind(camino), "nube", 112), Kit.crece(Kit.boton("Jugar", m.ir_camino.bind(n), "fuerte", 46))])])


func fin_camino(r: Dictionary) -> void:
	var n: int = r.nivel
	var gol: bool = r.jugada.resultado == "gol"
	var nuevas := range(3).filter(func(i): return r.estrellas[i] > r.antes[i])
	if nuevas.size():
		Sonido.toca("logro")
	m.posar("brazos" if gol else "quieto", _ropa(n))
	var c: VBoxContainer = m.bandeja("", Callable(), 0.6, Camino.capitulo(n).club)
	var tiene := Partida.estrellas(n)
	c.add_child(Kit.medio(Kit.titulo("¡Golazo!" if gol and r.estrellas.count(1) == 3 else ("¡Gol!" if gol else {atajada = "La atajó", palo = "¡Palo!", afuera = "Afuera", bloqueado = "La taparon", cortado = "Cortaron el pase", robada = "Te la sacaron"}.get(r.jugada.resultado, "Casi")), 78, Kit.AZUL if gol else Kit.CORAL)))
	var f := Kit.fila(6)
	f.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in 3:
		var e := Kit.estrella(tiene[i] > 0, 118 if i != 1 else 146)
		f.add_child(e)
		if i in nuevas:
			# Las estrellas nuevas caen de a una.
			e.pivot_offset = e.custom_minimum_size / 2
			e.scale = Vector2.ZERO
			var tw := e.create_tween()
			tw.tween_interval(0.25 + 0.28 * nuevas.find(i))
			tw.tween_property(e, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	c.add_child(f)
	c.add_child(Kit.medio(Kit.parrafo("La pelota entró a %d km/h." % r.jugada.kmh if gol else "Probá de nuevo: los intentos no se gastan.", 28)))
	c.add_child(_pedidos(n, tiene, nuevas))
	var ultimo := n + 1 >= Camino.NIVELES.size()
	if ultimo and gol:
		c.add_child(Kit.medio(Kit.parrafo("Del potrero a campeón del mundo. Juntaste %d de %d estrellas." % [Partida.total_estrellas(), Camino.NIVELES.size() * 3], 30, Kit.AZUL)))
	var sigue: bool = tiene[0] and not ultimo
	m.pie([Kit.fila(12, [
		Kit.boton_icono("mapa", ir.bind(camino), "nube", 112),
		Kit.boton_icono("otra", m.ir_camino.bind(n), "nube", 112) if sigue else Kit.crece(Kit.boton("Otra vez", m.ir_camino.bind(n), "fuerte", 42)),
	] + ([Kit.crece(Kit.boton("Siguiente", ir.bind(paso.bind(n + 1)), "fuerte", 42))] if sigue else []))])
