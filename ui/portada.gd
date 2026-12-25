class_name Portada
extends Control
## La tapa del diario: sube sobre el festejo, prende las estrellas de a una y deja los botones a mano.

const ALTO := 640.0
var _hoja := Control.new()
var _botones: Control
var _estrellas: Array = []
var _listo := false


## `r`: el resumen del nivel (ver Partido._termino_camino). `botones`: [[ícono o texto, qué hace]].
func _init(r: Dictionary, foto: Texture2D, botones: Control) -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var n: int = r.nivel
	var mio := Partida.camino_club(n)
	var otro := Partida.camino_rival(n)
	var ancho := 720.0
	_hoja.size = Vector2(ancho + 60, ALTO + 80)
	_hoja.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_hoja)
	var papel := Panel.new()
	var s := Kit.caja(Color("f6f7fa"), 0, 0)
	s.shadow_color = Color(0, 0, 0, 0.4)
	s.shadow_size = 22
	papel.add_theme_stylebox_override("panel", s)
	papel.size = _hoja.size
	papel.mouse_filter = MOUSE_FILTER_IGNORE
	_hoja.add_child(papel)
	var c := Kit.col(8)
	c.position = Vector2(52, 14)
	c.size = Vector2(ancho - 44, ALTO)
	c.custom_minimum_size.x = ancho - 44
	_hoja.add_child(c)
	# Cabezal: el nombre del diario sobre la franja del club.
	var cabeza := Kit.fila(14, [Kit.crece(Kit.cifra("La Redonda", 44, Kit.AZUL)), Kit.pastilla("Nivel %d" % (n + 1), Kit.SOL if r.estrellas.count(1) == 3 else Kit.NUBE, Kit.TINTA, 26)])
	c.add_child(cabeza)
	c.add_child(Kit.franja(mio, 12))
	var t := Camino.tapa(n, _quien(), mio.nombre, otro.nombre)
	var titular := Kit.titulo_en(t[0], ancho - 60)
	c.add_child(titular)
	var bajada: String = t[1]
	if r.equipos.size():
		var x: Dictionary = r.equipos
		bajada = ("%s %d, %s %d. " % ([mio.nombre, r.favor, otro.nombre, r.contra] if x.local else [otro.nombre, r.contra, mio.nombre, r.favor])) + bajada
	c.add_child(Kit.parrafo(bajada, 25, Kit.TINTA))
	var marco := Control.new()
	marco.custom_minimum_size = Vector2(272, 204)
	marco.mouse_filter = MOUSE_FILTER_IGNORE
	marco.size_flags_vertical = SIZE_SHRINK_BEGIN
	var fondo := Kit.escudo(mio, 130)
	marco.add_child(fondo)
	fondo.position = Vector2(71, 24)
	fondo.size = fondo.custom_minimum_size
	if foto:
		var f := TextureRect.new()
		f.texture = foto
		f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		f.size = marco.custom_minimum_size
		f.mouse_filter = MOUSE_FILTER_IGNORE
		marco.add_child(f)
	var lista := Kit.col(10)
	var pide := Camino.objetivos(n)
	for i in 3:
		# Ya ganadas antes: prendidas de entrada. Las de hoy caen de a una.
		var e := Kit.estrella(r.antes[i] > 0, 46)
		_estrellas.append([e, r.estrellas[i] > 0, r.antes[i] > 0])
		var dice := Kit.parrafo(Camino.texto(pide[i]), 26, Kit.TINTA if r.estrellas[i] or r.antes[i] else Kit.GRIS)
		dice.size_flags_vertical = SIZE_SHRINK_CENTER
		lista.add_child(Kit.fila(12, [e, dice]))
	c.add_child(Kit.fila(20, [marco, Kit.crece(lista)]))
	_botones = botones
	add_child(botones)
	botones.modulate.a = 0.0


static func _quien() -> String:
	var a := Juego.apellido(Partida.h.get("nombre", ""))
	return a.capitalize() if a != "" else "La zurda"


func _ready() -> void:
	resized.connect(_ubicar)
	_ubicar()
	var va := _hoja.position
	_hoja.position = va + Vector2(-60, ALTO + 160)
	_hoja.rotation = 0.05
	Sonido.toca("aplauso")
	var t := create_tween()
	t.set_parallel()
	t.tween_property(_hoja, "position", va, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_hoja, "rotation", -0.022, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.chain().tween_interval(0.05)
	for x: Array in _estrellas:
		if not x[1]:
			continue
		t.chain().tween_callback(_prender.bind(x[0]))
		t.chain().tween_interval(0.2)
	t.chain().tween_property(_botones, "modulate:a", 1.0, 0.15)
	t.chain().tween_callback(func(): _listo = true)


func _prender(e: Kit.Estrella) -> void:
	e.prendida = true
	e.queue_redraw()
	Sonido.toca("control", 1.3)
	e.pivot_offset = e.size / 2
	e.scale = Vector2(1.9, 1.9)
	e.create_tween().tween_property(e, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _ubicar() -> void:
	var acostado := size.x > size.y
	var k := minf(1.0, size.x / 720.0) if not acostado else minf(1.0, size.y / (ALTO + 40.0))
	_hoja.scale = Vector2(k, k)
	_hoja.position = Vector2(-30.0 * k, size.y - ALTO * k) if not acostado else Vector2(size.x - 730.0 * k, size.y - ALTO * k)
	if not acostado and size.x > 730.0:
		_hoja.position.x = (size.x - 780.0) / 2
	_botones.reset_size()
	_botones.position = Vector2(_hoja.position.x + (_hoja.size.x * k - _botones.size.x) / 2, size.y - _botones.size.y - 22)
