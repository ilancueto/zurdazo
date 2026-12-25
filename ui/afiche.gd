class_name Afiche
extends Control
## La previa de un nivel: un afiche de los que se pegan en la calle, con los colores del partido.

const ANCHO := 610.0
const ALTO := 940.0
## Cómo sale cada foto: [pose, giro, gesto].
const POSES := ["patea", "brazos", "espalda", "senala", "corre", "estatua"]

var _hoja := Control.new()
var _abajo: VBoxContainer
var _n := 0


## `cerrar` y `jugar` son lo que hace cada botón.
func _init(n: int, jugar: Callable, cerrar: Callable) -> void:
	_n = n
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var velo := ColorRect.new()
	velo.color = Color(Kit.NOCHE, 0.72)
	velo.mouse_filter = MOUSE_FILTER_IGNORE
	velo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(velo)
	var mio := Partida.camino_club(n)
	var otro := Partida.camino_rival(n)
	_hoja.size = Vector2(ANCHO, ALTO)
	_hoja.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_hoja)
	var papel := Papel.new()
	papel.c1 = Color(mio.c1)
	papel.c2 = Color(mio.c2)
	if absf(papel.c1.get_luminance() - papel.c2.get_luminance()) < 0.12:
		papel.c2 = papel.c1.lightened(0.45)
	papel.size = _hoja.size
	_hoja.add_child(papel)
	var es_partido := n >= Camino.PARTIDOS
	var recorte := Control.new()
	recorte.clip_contents = true
	recorte.mouse_filter = MOUSE_FILTER_IGNORE
	recorte.position = Vector2(16, 16)
	recorte.size = Vector2(ANCHO - 32, 646)
	_hoja.add_child(recorte)
	var yo := _foto(n, mio)
	var quienes := [yo]
	if es_partido or n == 2:
		var dado := RandomNumberGenerator.new()
		dado.seed = n * 7 + 3
		var rival := Figura.rostro(dado)
		rival.merge(Juego.ropa(otro))
		rival.merge({numero = 2 + n % 5, bot1 = "1b1b1f", bot2 = "ffffff"})
		quienes.push_front({ropa = rival, pose = Figura.lamento(1, 2.0), lugar = Vector3(-0.72, 0, -0.9), giro = 0.35, gesto = "foco"})
	var foto := Retrato.new(quienes, Vector2(ANCHO - 32, 520), Vector3(0, 1.32, 4.3), Vector3(0, 1.16, 0), 27.0)
	foto.position = Vector2(0, 126)
	recorte.add_child(foto)
	# Arriba, el capítulo y el título; el título manda.
	var tit := Kit.contorno(Kit.titulo(Camino.NIVELES[n][1], 92 if Camino.NIVELES[n][1].length() < 17 else 74, Color.WHITE), 26)
	tit.add_theme_constant_override("line_spacing", -22)
	tit.size = Vector2(ANCHO - 80, 200)
	tit.position = Vector2(24, 40)
	var chico := Kit.pastilla("%s, nivel %d" % [Camino.capitulo(n).nombre, n + 1], Kit.TINTA, Color.WHITE, 26)
	chico.position = Vector2(20, 14)
	recorte.add_child(tit)
	recorte.add_child(chico)
	# Abajo, la franja blanca con el partido y las tres estrellas.
	var pie := Kit.panel(Color.WHITE, 0, 0)
	var caja: StyleBoxFlat = pie.get_theme_stylebox("panel")
	caja.set_content_margin_all(18)
	caja.content_margin_top = 12
	pie.position = Vector2(16, 640)
	pie.size = Vector2(ANCHO - 32, ALTO - 656)
	pie.mouse_filter = MOUSE_FILTER_IGNORE
	_hoja.add_child(pie)
	_abajo = Kit.colm(7)
	pie.add_child(_abajo)
	if es_partido:
		var de_local := Partida.camino_local(n)
		var lin := Kit.fila(10)
		for q: Dictionary in ([mio, otro] if de_local else [otro, mio]):
			var nombre := Kit.cifra(q.nombre, 30)
			nombre.clip_text = true
			nombre.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			Kit.crece(nombre)
			var e := Kit.escudo(q, 60)
			if lin.get_child_count() == 0:
				lin.add_child(e)
				lin.add_child(nombre)
				lin.add_child(Kit.cifra("vs", 30, Kit.AZUL))
			else:
				nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				lin.add_child(nombre)
				lin.add_child(e)
		_abajo.add_child(lin)
	else:
		_abajo.add_child(Kit.fila(14, [Kit.escudo(mio, 60), Kit.parrafo(Camino.NIVELES[n][2], 26, Kit.TINTA)]))
	var pide := Camino.objetivos(n)
	var tiene := Partida.estrellas(n)
	for i in 3:
		_abajo.add_child(Kit.fila(12, [Kit.estrella(tiene[i] > 0, 38), Kit.texto(Camino.texto(pide[i]), 28, Kit.TINTA, true)]))
	var b := Kit.boton("Jugar", jugar, "fuerte", 48)
	b.name = "jugar"
	b.size = Vector2(ANCHO - 90, 118)
	add_child(b)
	var x := Kit.boton_icono("cerrar", cerrar, "coral", 84)
	x.set_meta("clave", "cerrar")
	x.name = "x"
	add_child(x)


func _foto(n: int, mio: Dictionary) -> Dictionary:
	var yo := {ropa = Juego.ropa_mia(mio, Partida.h), lugar = Vector3(0.28 if n >= Camino.PARTIDOS or n == 2 else 0.0, 0, 0), giro = -0.3, gesto = "foco", pose = Figura.quieto(0.4)}
	match POSES[n % POSES.size()]:
		"patea":
			yo.pose = Figura.patear(-0.1, 0.8)
			yo.giro = 0.75
			yo.gesto = "esfuerzo"
		"brazos":
			yo.pose = Figura.festejo("brazos", 0.5)
			yo.gesto = "grito"
			yo.lugar.z = -0.7
		"espalda":
			yo.giro = PI - 0.35
			yo.mira = false
		"senala":
			yo.pose = Figura.festejo("senala", 1.6)
			yo.gesto = "sonrisa"
		"corre":
			yo.pose = Figura.correr(1.2)
			yo.giro = 0.5
		"estatua": yo.pose = Figura.festejo("estatua", 1.0)
	return yo


func _ready() -> void:
	resized.connect(_ubicar)
	_ubicar()
	Sonido.toca("toque", 0.7)
	# Cae pegado de un golpe.
	var va := _hoja.scale
	_hoja.pivot_offset = _hoja.size / 2
	_hoja.scale = va * 1.25
	_hoja.rotation = 0.05
	modulate.a = 0.0
	var t := create_tween().set_parallel()
	t.tween_property(self, "modulate:a", 1.0, 0.14)
	t.tween_property(_hoja, "scale", va, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_hoja, "rotation", -0.03, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _ubicar() -> void:
	var b: Control = get_node("jugar")
	var x: Control = get_node("x")
	var acostado := size.x > size.y
	var k := minf(1.0, (size.y - (60.0 if acostado else 230.0)) / ALTO)
	_hoja.scale = Vector2(k, k)
	_hoja.pivot_offset = _hoja.size / 2
	var c := Vector2(size.x * (0.36 if acostado else 0.5), (size.y - (0.0 if acostado else 130.0)) / 2)
	_hoja.position = c - _hoja.size / 2
	if acostado:
		b.size.x = 380
		b.position = Vector2(size.x * 0.64, size.y / 2 - 59)
	else:
		b.position = Vector2((size.x - b.size.x) / 2, c.y + ALTO * k / 2 + 22)
	x.position = c + Vector2(ANCHO * k / 2 - 58, -ALTO * k / 2 - 14)


## Papel de afiche: degradé de dos tintas, rayos y trama de puntos.
class Papel extends Control:
	var c1 := Color.WHITE
	var c2 := Color.BLACK

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(Vector2(10, 14), size), Color(0, 0, 0, 0.35))
		draw_rect(Rect2(Vector2.ZERO, size), Color("f4f5f8"))
		var r := Rect2(16, 16, size.x - 32, size.y - 32)
		var arriba := c1
		var abajo := c1.lerp(c2, 0.75)
		draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([arriba, arriba, abajo, abajo]))
		var foco := Vector2(size.x * 0.56, 470)
		var claro := Color(c2 if c2.get_luminance() > c1.get_luminance() else c1.lightened(0.4), 0.3)
		for i in 14:
			var a := i * TAU / 14.0 + 0.1
			var p := PackedVector2Array([foco])
			for d in [0.0, 0.11, 0.22]:
				p.append(_borde(foco, a + d, r))
			draw_colored_polygon(p, claro)
		var y := 300.0
		while y < 640.0:
			var x := r.position.x + (0.0 if int(y / 15.0) % 2 else 7.5)
			while x < r.end.x:
				draw_circle(Vector2(x, y), 5.2 * (y - 300.0) / 340.0, Color(Kit.TINTA, 0.22))
				x += 15.0
			y += 15.0

	func _borde(de: Vector2, a: float, r: Rect2) -> Vector2:
		var d := Vector2.from_angle(a)
		var tx := ((r.end.x if d.x > 0.0 else r.position.x) - de.x) / (d.x if absf(d.x) > 0.001 else 0.001)
		var ty := ((r.end.y if d.y > 0.0 else r.position.y) - de.y) / (d.y if absf(d.y) > 0.001 else 0.001)
		return de + d * minf(tx, ty)
