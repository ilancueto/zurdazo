class_name Hud
extends Control
## Marcador, avisos y pausa durante el juego.

signal salir

var juego: Juego
var partido: Partido
var _marcador := HBoxContainer.new()
var _puntos := Puntos.new()
var _pide := Kit.col(0) ## las dos estrellas difíciles, debajo del marcador
var _pista := Label.new()
var _cinta := Control.new() ## la banda que cruza la pantalla con goles y relatos
var _pausa: Control
var _otra: Control ## los botones de rebobinar o seguir
var _vhs := ColorRect.new()
var _anim: Tween


func _init(j: Juego, p: Partido) -> void:
	juego = j
	partido = p
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	var dibujo := DibujoTrazo.new()
	add_child(dibujo)
	juego.dibujo = dibujo
	dibujo.juego = juego
	var arriba := Kit.fila(12)
	arriba.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	arriba.offset_left = 20
	arriba.offset_right = -20
	arriba.offset_top = 20
	add_child(arriba)
	_marcador.add_theme_constant_override("separation", 0)
	_marcador.alignment = BoxContainer.ALIGNMENT_CENTER
	arriba.add_child(Kit.hueco(84))
	var medio := Kit.crece(Kit.col(6, [_marcador, _puntos, _pide]))
	_puntos.size_flags_horizontal = SIZE_SHRINK_CENTER
	arriba.add_child(medio)
	var b := Kit.boton_icono("pausa", _pausar, "claro", 84)
	b.set_meta("clave", "II")
	b.size_flags_vertical = SIZE_SHRINK_BEGIN
	arriba.add_child(b)
	_texto(_pista, 31, preload("res://arte/Barlow-Bold.ttf"))
	_pista.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_pista.grow_vertical = GROW_DIRECTION_BEGIN
	_pista.offset_left = 40
	_pista.offset_right = -40
	_pista.offset_bottom = -36
	if get_viewport_rect().size.x > get_viewport_rect().size.y:
		# En horizontal abajo está el jugador: la ayuda va debajo del marcador.
		_pista.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
		_pista.grow_vertical = GROW_DIRECTION_END
		_pista.offset_top = 170
	_pista.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_vhs.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_vhs.mouse_filter = MOUSE_FILTER_IGNORE
	_vhs.visible = false
	var m := ShaderMaterial.new()
	m.shader = preload("res://escena/sombreado/rebobina.gdshader")
	_vhs.material = m
	add_child(_vhs)
	move_child(_vhs, 0)
	var flechas := Kit.icono("rebobina", 190, Color.WHITE)
	flechas.set_anchors_and_offsets_preset(PRESET_CENTER)
	flechas.offset_left = -95
	flechas.offset_right = 95
	flechas.offset_top = -95
	flechas.offset_bottom = 95
	_vhs.add_child(flechas)
	_cinta.mouse_filter = MOUSE_FILTER_IGNORE
	_cinta.visible = false
	add_child(_cinta)
	juego.pista.connect(func(t): _pista.text = t)
	juego.aviso.connect(_aviso)
	juego.elogio.connect(_elogiar)
	juego.fallada.connect(_ofrecer)
	juego.rebobinando.connect(func(si): _vhs.visible = si)
	partido.cambio.connect(actualizar)
	partido.relato.connect(_contar)
	actualizar()


func _texto(l: Label, tam: int, fuente: Font) -> void:
	l.add_theme_font_override("font", fuente)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", Kit.NOCHE)
	l.add_theme_constant_override("outline_size", maxi(12, tam / 6))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(l)


func actualizar() -> void:
	for h in _marcador.get_children():
		h.queue_free()
	if partido.modo == "arquero":
		_marcador.add_child(_tramo(Kit.SOL, [Kit.cifra(str(partido.atajadas), 52)], 18))
		_marcador.add_child(_tramo(Kit.BLANCO, [Kit.texto("atajadas", 27, Kit.TINTA, true), Kit.texto("récord %d" % maxi(partido.atajadas, Partida.d.record_arquero), 25, Kit.GRIS)], 14))
		_puntos.poner([partido.fallos, 3], "fallos")
		return
	if partido.modo == "practica":
		_marcador.add_child(_tramo(Kit.SOL, [Kit.cifra(str(partido.goles + partido.adelanto), 52)], 18))
		_marcador.add_child(_tramo(Kit.BLANCO, [Kit.texto("goles", 27, Kit.TINTA, true), Kit.texto("récord %d" % maxi(partido.goles + partido.adelanto, Partida.d.record_practica), 25, Kit.GRIS)], 14))
		_puntos.poner([partido.fallos, 3], "fallos")
		return
	if partido.modo == "prueba":
		var va := mini(partido.hechas.size(), partido.total - 1)
		_marcador.add_child(_tramo(Kit.SOL, [Kit.cifra(str(partido.puntos + 10 * partido.adelanto), 52)], 18))
		_marcador.add_child(_tramo(Kit.BLANCO, [Kit.texto(Partido.PRUEBA[va / 3].nombre, 27, Kit.TINTA, true), Kit.texto("%d de 3" % (va % 3 + 1), 25, Kit.GRIS)], 14))
		_puntos.poner([partido.hechas.map(func(x): return int(x == 10)), partido.total], "chances")
		return
	for h in _pide.get_children():
		h.queue_free()
	var x := partido.equipos()
	if partido.modo == "camino" and x.is_empty():
		var col := Kit.col(0)
		var tiene := Partida.estrellas(partido.paso)
		var pide := Camino.objetivos(partido.paso)
		for i in 3:
			var t := Kit.texto(Camino.texto(pide[i]), 25, Kit.TINTA, true)
			col.add_child(Kit.fila(8, [Kit.estrella(tiene[i] > 0, 28), t]))
		_marcador.add_child(_tramo(Kit.SOL, [Kit.cifra(str(partido.paso + 1), 62)], 18))
		_marcador.add_child(_tramo(Kit.BLANCO, [col], 14))
		_puntos.visible = false
		return
	if x.is_empty():
		return
	var mio: Dictionary = x.mio
	var otro: Dictionary = x.otro
	var l: bool = x.local
	var a := mio if l else otro
	var b := otro if l else mio
	_marcador.add_child(_equipo(a, true))
	_marcador.add_child(_tramo(Kit.NOCHE, [Kit.cifra("%d - %d" % ([partido.favor + partido.adelanto, partido.contra] if l else [partido.contra, partido.favor + partido.adelanto]), 50, Color.WHITE)], 16))
	_marcador.add_child(_equipo(b, false))
	if partido.tanda.is_empty():
		_marcador.add_child(_tramo(Kit.SOL, [Kit.texto("%d'" % partido.minuto, 29, Kit.TINTA, true)], 12))
		if partido.modo == "camino":
			_puntos.visible = false
			var tiene := Partida.estrellas(partido.paso)
			for i in [1, 2]:
				var t := Kit.contorno(Kit.texto(Camino.texto(Camino.objetivos(partido.paso)[i]), 27, Color.WHITE, true), 12)
				var f := Kit.fila(8, [Kit.estrella(tiene[i] > 0, 30), t])
				f.alignment = BoxContainer.ALIGNMENT_CENTER
				_pide.add_child(f)
			return
		_puntos.poner([partido.hechas, partido.total], "chances")
	else:
		_puntos.poner([partido.tanda.mios, partido.tanda.suyos], "tanda")


## Un bloque del marcador, con los costados inclinados como los de la tele.
func _tramo(fondo: Color, cosas: Array, lado: int) -> Control:
	var p := PanelContainer.new()
	var s := Kit.caja(fondo, 0, 0)
	s.skew = Vector2(0.16, 0)
	s.content_margin_left = lado
	s.content_margin_right = lado
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.custom_minimum_size.y = 68
	var f := Kit.fila(10, cosas)
	for x: Control in cosas:
		x.size_flags_vertical = SIZE_SHRINK_CENTER
	p.add_child(f)
	return p


func _equipo(club: Dictionary, primero: bool) -> Control:
	var e := Kit.escudo(club, 46)
	var t := Kit.cifra(club.sigla, 34)
	var p := _tramo(Kit.BLANCO, [e, t] if primero else [t, e], 12)
	var s: StyleBoxFlat = p.get_theme_stylebox("panel")
	s.border_color = Kit.legible(club)
	s.border_width_bottom = 7
	return p


func _aviso(t: String, tono: String) -> void:
	if t == "":
		if _anim:
			_anim.kill()
		for h in _cinta.get_children():
			h.queue_free()
		return
	if tono == "rep":
		_pasar_cinta(t, "", Kit.HONDO, Color.WHITE, 60, 0.9)
		return
	if tono == "ataja":
		_pasar_cinta(t, "", Kit.SOL, Kit.TINTA, 104, 0.9)
		return
	var gol := tono == "bien"
	if gol:
		await get_tree().process_frame # la foto del diario sale sin la banda
	_pasar_cinta(t, "", Kit.SOL if gol else Kit.BLANCO, Kit.TINTA, 170 if gol and t.length() < 9 else 88, 1.25 if gol else 0.85)


## Una palabra que flota donde pasó la jugada.
func _elogiar(t: String, lugar: Vector3) -> void:
	if juego.camara.is_position_behind(lugar):
		return
	var l := Kit.contorno(Kit.cifra(t, 50, Kit.SOL), 18)
	add_child(l)
	l.reset_size()
	l.pivot_offset = l.size / 2
	l.rotation = -0.06
	l.scale = Vector2(0.3, 0.3)
	# Sigue al punto aunque la cámara se mueva.
	var tw := create_tween()
	tw.tween_method(func(u: float):
		var p := juego.camara.unproject_position(lugar)
		l.position = (p - l.size / 2 - Vector2(0, 60.0 * u)).clamp(Vector2(16, 210), size - l.size - Vector2(16, 200))
		l.scale = Vector2.ONE * (minf(1.0, u * 9.0) + 0.25 * sin(clampf(u * 6.0, 0, 1) * PI))
		l.modulate.a = 1.0 - smoothstep(0.75, 1.0, u), 0.0, 1.0, 1.3)
	tw.tween_callback(l.queue_free)


func _contar(t: String, minuto: int, tono: String, detalle: String) -> void:
	_pasar_cinta(t, detalle if detalle != "" else ("Minuto %d" % minuto if minuto < 90 else ""), {bien = Kit.SOL, mal = Kit.CORAL, rep = Kit.HONDO}[tono], Kit.TINTA if tono == "bien" else Color.WHITE, 56, 1.0)


## Entra por la izquierda, se queda y sale por la derecha.
func _pasar_cinta(t: String, dice: String, fondo: Color, tinta: Color, tam: int, queda: float) -> void:
	for h in _cinta.get_children():
		h.queue_free()
	if _anim:
		_anim.kill()
	var ancho := size.x
	var c := Kit.col(0)
	var titulo := Kit.medio(Kit.titulo(t, tam, tinta))
	var dentro := Kit.col(-8, [titulo])
	if dice != "":
		dentro.add_child(Kit.medio(Kit.texto(dice, 34, tinta, true)))
	var p := Kit.panel(fondo, 14, 0)
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_child(dentro)
	var club := _club_mio()
	for x in [Kit.franja(club, 20), p, Kit.franja(club, 20)]:
		c.add_child(x)
	c.custom_minimum_size.x = ancho + 200
	c.size.x = ancho + 200
	_cinta.add_child(c)
	c.reset_size()
	_cinta.rotation = -0.055
	_cinta.position = Vector2(-ancho - 260, size.y * 0.12)
	_cinta.visible = true
	_anim = create_tween()
	_anim.tween_property(_cinta, "position:x", -100.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_anim.tween_interval(queda)
	_anim.tween_property(_cinta, "position:x", ancho + 60.0, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_anim.tween_callback(func(): _cinta.visible = false)


func _club_mio() -> Dictionary:
	if partido.modo == "prueba":
		return Partido.PREDIO
	if partido.modo == "carrera":
		return Partida.club(partido.prox.mio)
	return Partida.camino_club(partido.paso) if partido.modo == "camino" or not Partida.hay_carrera() else Partida.club()


## Erraste: volver al momento antes de patear, o seguir.
func _ofrecer(_resultado: String) -> void:
	_cerrar_oferta()
	var n := juego.rebobinadas
	var dice := Kit.col(-4, [Kit.titulo("Rebobinar", 50)])
	if n > 0:
		dice.add_child(Kit.texto("Te queda una" if n == 1 else "Te quedan %d" % n, 27, Kit.TINTA, true))
	dice.size_flags_vertical = SIZE_SHRINK_CENTER
	var fila := Kit.fila(20, [Kit.icono("rebobina", 58), dice])
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	var vuelve := Kit.tocable("Rebobinar", fila, func():
		_cerrar_oferta()
		juego.rebobinar(), "fuerte", 128)
	var sigue := Kit.boton("Dejarla así", func():
		_cerrar_oferta()
		juego.seguir(), "claro", 34)
	sigue.set_meta("clave", "Dejarla así")
	_otra = Kit.col(14, [vuelve, sigue])
	_otra.custom_minimum_size.x = 440
	add_child(_otra)
	_otra.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	_otra.grow_horizontal = GROW_DIRECTION_BOTH
	_otra.grow_vertical = GROW_DIRECTION_BEGIN
	_otra.offset_bottom = -64
	_otra.modulate.a = 0.0
	create_tween().tween_property(_otra, "modulate:a", 1.0, 0.18)


func _cerrar_oferta() -> void:
	if _otra:
		_otra.queue_free()
		_otra = null


func _pausar() -> void:
	if _pausa:
		return
	get_tree().paused = false
	juego.pausa = true
	_pausa = ColorRect.new()
	_pausa.color = Color(Kit.NOCHE, 0.72)
	_pausa.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_pausa)
	var a: Dictionary = Partida.d.ajustes
	var mudo := Kit.boton("", func(): pass, "nube", 30)
	var pone := func(): mudo.text = "Hinchada: " + ("sí" if a.publico > 0.01 else "no")
	pone.call()
	mudo.pressed.connect(func():
		a.publico = 0.0 if a.publico > 0.01 else 0.8
		Partida.guardar()
		pone.call())
	var c := Kit.col(16, [
		Kit.medio(Kit.titulo("Pausa", 72)),
		Kit.boton("Seguir", _seguir, "fuerte", 42),
		mudo,
		Kit.boton("Salir", func():
			juego.pausa = false
			salir.emit(), "nube"),
	])
	if partido.modo == "carrera":
		c.add_child(Kit.medio(Kit.parrafo("Si salís, este partido vuelve a empezar.", 26)))
	c.custom_minimum_size.x = 460
	var p := Kit.panel(Kit.BLANCO, 32, 28)
	p.add_child(c)
	p.set_anchors_and_offsets_preset(PRESET_CENTER)
	p.grow_horizontal = GROW_DIRECTION_BOTH
	p.grow_vertical = GROW_DIRECTION_BOTH
	_pausa.add_child(p)


func _seguir() -> void:
	juego.pausa = false
	_pausa.queue_free()
	_pausa = null


## Puntitos de chances, fallos o penales.
class Puntos extends Control:
	var _dato := []
	var _que := ""

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	func poner(dato: Array, que: String) -> void:
		_dato = dato
		_que = que
		custom_minimum_size = Vector2(200, 52 if que == "tanda" else 26)
		queue_redraw()

	func _draw() -> void:
		match _que:
			"fallos":
				_hilera(range(_dato[1]).map(func(i): return 0 if i < _dato[0] else -1), 13, _dato[1])
			"chances":
				_hilera(_dato[0], 13, _dato[1])
			"tanda":
				_hilera(_dato[0], 13, maxi(5, _dato[0].size()))
				_hilera(_dato[1], 39, maxi(5, _dato[1].size()))

	func _hilera(v: Array, y: float, n: int) -> void:
		var paso := minf(34.0, size.x / n)
		var x := size.x / 2 - paso * (n - 1) / 2
		for i in n:
			var p := Vector2(x + i * paso, y)
			var q: int = v[i] if i < v.size() else -1
			draw_circle(p, 12, Kit.NOCHE, true, -1, true)
			draw_circle(p, 9, Color(1, 1, 1, 0.45) if q < 0 else (Kit.VERDE.lightened(0.25) if q else Kit.CORAL), true, -1, true)
