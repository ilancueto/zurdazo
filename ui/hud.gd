class_name Hud
extends Control
## Marcador, avisos y pausa durante el juego.

signal salir

var juego: Juego
var partido: Partido
var _marcador := HBoxContainer.new()
var _puntos := Puntos.new()
var _pista := Label.new()
var _grande := Label.new()
var _relato := PanelContainer.new()
var _pausa: Control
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
	var arriba := Kit.fila(14)
	arriba.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	arriba.offset_left = 24
	arriba.offset_right = -24
	arriba.offset_top = 24
	add_child(arriba)
	var caja := Kit.panel(Kit.TINTA, 12, 18)
	caja.mouse_filter = MOUSE_FILTER_IGNORE
	var c := Kit.col(8, [_marcador, _puntos])
	_marcador.add_theme_constant_override("separation", 12)
	_marcador.alignment = BoxContainer.ALIGNMENT_CENTER
	caja.add_child(c)
	var hueco := Control.new()
	hueco.custom_minimum_size.x = 84
	hueco.mouse_filter = MOUSE_FILTER_IGNORE
	arriba.add_child(hueco)
	arriba.add_child(Kit.crece(_nada()))
	arriba.add_child(caja)
	arriba.add_child(Kit.crece(_nada()))
	var b := Kit.boton("II", _pausar, "claro", 34)
	b.custom_minimum_size = Vector2(84, 84)
	b.size_flags_vertical = SIZE_SHRINK_BEGIN
	arriba.add_child(b)
	_texto(_pista, 30, "res://arte/Barlow-Bold.ttf")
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
	_texto(_grande, 124, "res://arte/Anton-Regular.ttf")
	_grande.set_anchors_and_offsets_preset(PRESET_HCENTER_WIDE)
	_grande.anchor_top = 0.27
	_grande.anchor_bottom = 0.27
	_grande.grow_vertical = GROW_DIRECTION_BOTH
	_grande.modulate.a = 0
	_relato.mouse_filter = MOUSE_FILTER_IGNORE
	_relato.set_anchors_and_offsets_preset(PRESET_CENTER)
	_relato.grow_horizontal = GROW_DIRECTION_BOTH
	_relato.grow_vertical = GROW_DIRECTION_BOTH
	_relato.anchor_top = 0.3
	_relato.anchor_bottom = 0.3
	_relato.visible = false
	add_child(_relato)
	juego.pista.connect(func(t): _pista.text = t)
	juego.aviso.connect(_aviso)
	partido.cambio.connect(actualizar)
	partido.relato.connect(_contar)
	actualizar()


func _nada() -> Control:
	var c := Control.new()
	c.mouse_filter = MOUSE_FILTER_IGNORE
	return c


func _texto(l: Label, tam: int, fuente: String) -> void:
	l.add_theme_font_override("font", load(fuente))
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", Kit.TINTA)
	l.add_theme_constant_override("outline_size", maxi(12, tam / 6))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(l)


func actualizar() -> void:
	for h in _marcador.get_children():
		h.queue_free()
	if partido.modo == "practica":
		_marcador.add_child(_num(str(partido.goles + partido.adelanto), Kit.LIMA))
		_marcador.add_child(Kit.texto("goles · récord %d" % maxi(partido.goles + partido.adelanto, Partida.d.record_practica), 28, Color.WHITE, true))
		_puntos.poner([partido.fallos, 3], "fallos")
		return
	if partido.modo == "camino":
		_marcador.add_child(_num(str(partido.paso + 1), Kit.LIMA))
		var col := Kit.col(2)
		var tiene := Partida.estrellas(partido.paso)
		var pide := Camino.objetivos(partido.paso)
		for i in 3:
			col.add_child(Kit.fila(8, [Kit.estrella(tiene[i] > 0, 26), Kit.texto(Camino.texto(pide[i]), 24, Color.WHITE, true)]))
		_marcador.add_child(col)
		_puntos.visible = false
		return
	if partido.prox.is_empty():
		return
	var mio := Partida.club()
	var otro := Partida.club(partido.prox.rival)
	var l: bool = partido.prox.local
	_marcador.add_child(Kit.escudo(mio if l else otro, 50))
	_marcador.add_child(_num("%d - %d" % ([partido.favor + partido.adelanto, partido.contra] if l else [partido.contra, partido.favor + partido.adelanto]), Color.WHITE))
	_marcador.add_child(Kit.escudo(otro if l else mio, 50))
	if partido.tanda.is_empty():
		_marcador.add_child(Kit.texto("%d'" % partido.minuto, 30, Kit.LIMA, true))
		_puntos.poner([partido.hechas, partido.total], "chances")
	else:
		_puntos.poner([partido.tanda.mios, partido.tanda.suyos], "tanda")


func _num(t: String, color: Color) -> Label:
	var n := Kit.titulo(t, 46, color)
	n.autowrap_mode = TextServer.AUTOWRAP_OFF
	return n


func _aviso(t: String, tono: String) -> void:
	_grande.text = t
	_grande.add_theme_font_size_override("font_size", 72 if tono == "rep" else (150 if t.length() < 8 else 100))
	_grande.add_theme_color_override("font_color", {bien = Kit.LIMA, mal = Color.WHITE, rep = Color.WHITE}[tono])
	if _anim:
		_anim.kill()
	_grande.pivot_offset = _grande.size / 2
	_grande.modulate.a = 1.0
	_grande.scale = Vector2.ONE * 0.6
	_anim = create_tween()
	_anim.tween_property(_grande, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_anim.tween_interval(0.85)
	_anim.tween_property(_grande, "modulate:a", 0.0, 0.25)


func _contar(t: String, minuto: int, tono: String) -> void:
	for h in _relato.get_children():
		h.queue_free()
	var fondo: Color = {bien = Kit.LIMA, mal = Kit.CORAL, rep = Kit.AZUL}[tono]
	var letra := Kit.TINTA if tono == "bien" else Color.WHITE
	_relato.add_theme_stylebox_override("panel", Kit.caja(fondo, 22, 28))
	var l := Kit.medio(Kit.titulo(t, 46, letra))
	l.custom_minimum_size.x = 540
	var c := Kit.col(2, [l])
	if minuto < 90:
		c.add_child(Kit.medio(Kit.texto("Minuto %d" % minuto, 28, letra, true)))
	_relato.add_child(c)
	_relato.visible = true
	var tw := create_tween()
	tw.tween_interval(1.35)
	tw.tween_callback(func(): _relato.visible = false)


func _pausar() -> void:
	if _pausa:
		return
	get_tree().paused = false
	juego.pausa = true
	_pausa = ColorRect.new()
	_pausa.color = Color(Kit.NOCHE, 0.8)
	_pausa.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_pausa)
	var c := Kit.col(16, [
		Kit.medio(Kit.titulo("Pausa", 72, Color.WHITE)),
		Kit.boton("Seguir", _seguir, "fuerte", 38),
		Kit.boton("Salir", func():
			juego.pausa = false
			salir.emit(), "claro"),
	])
	if partido.modo == "carrera":
		c.add_child(Kit.medio(Kit.parrafo("Si salís, este partido vuelve a empezar.", 27, Color.WHITE)))
	c.custom_minimum_size.x = 480
	c.set_anchors_and_offsets_preset(PRESET_CENTER)
	c.grow_horizontal = GROW_DIRECTION_BOTH
	c.grow_vertical = GROW_DIRECTION_BOTH
	_pausa.add_child(c)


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
		custom_minimum_size = Vector2(200, 46 if que == "tanda" else 22)
		queue_redraw()

	func _draw() -> void:
		match _que:
			"fallos":
				_hilera(range(_dato[1]).map(func(i): return 0 if i < _dato[0] else -1), 11, _dato[1])
			"chances":
				_hilera(_dato[0], 11, _dato[1])
			"tanda":
				_hilera(_dato[0], 11, maxi(5, _dato[0].size()))
				_hilera(_dato[1], 35, maxi(5, _dato[1].size()))

	func _hilera(v: Array, y: float, n: int) -> void:
		var paso := minf(30.0, size.x / n)
		var x := size.x / 2 - paso * (n - 1) / 2
		for i in n:
			var p := Vector2(x + i * paso, y)
			var q: int = v[i] if i < v.size() else -1
			if q < 0:
				draw_arc(p, 8, 0, TAU, 20, Color(1, 1, 1, 0.55), 2.5, true)
			else:
				draw_circle(p, 9, Kit.LIMA if q else Kit.CORAL, true, -1, true)
