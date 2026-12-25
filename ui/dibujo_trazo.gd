class_name DibujoTrazo
extends Control
## Dibuja el trazo del dedo, qué acción va a salir y la potencia.

const NOMBRES := {remate = "REMATE", pase = "PASE", pase_alto = "PASE POR ARRIBA", conducir = "CONDUCIR", nada = ""}
var puntos := PackedVector2Array()
var guia := PackedVector2Array()
var que := ""
var potencia := 0.0
var apaga := 1.0
var tono := Color("ff4b3e")


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func mostrar(p: PackedVector2Array, q: String, trazo: Dictionary, g: PackedVector2Array) -> void:
	puntos = p
	que = q
	guia = g
	potencia = trazo.potencia
	apaga = 1.0
	tono = {remate = Color("ff4b3e"), pase = Color("3d7bff"), pase_alto = Color("8a5cff"), conducir = Color("d8f34e")}.get(q, Color.WHITE)
	queue_redraw()


func soltar() -> void:
	guia.clear()
	apaga = 0.99


func _process(dt: float) -> void:
	if apaga < 1.0 and apaga > 0.0:
		apaga = maxf(0.0, apaga - dt * 2.6)
		if apaga == 0.0:
			puntos.clear()
		queue_redraw()


func _draw() -> void:
	if puntos.size() < 2:
		return
	var a := apaga if apaga < 1.0 else 1.0
	draw_polyline(puntos, Color(1, 1, 1, 0.9 * a), 15.0, true)
	draw_polyline(puntos, Color(tono, a), 9.0, true)
	var fin := puntos[-1]
	if apaga < 1.0:
		return
	draw_arc(fin, 24, 0, TAU, 32, Color.WHITE, 6.0, true)
	draw_arc(fin, 24, 0, TAU, 32, tono, 3.0, true)
	for i in guia.size():
		draw_circle(guia[i], 5.0, Color(1, 1, 1, 0.85))
	var fuente: Font = preload("res://arte/Anton-Regular.ttf")
	var texto: String = NOMBRES.get(que, "")
	if texto == "":
		return
	var ancho := fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	var x := clampf(fin.x - ancho / 2, 16, size.x - ancho - 16)
	var y := maxf(150.0, fin.y - 52)
	draw_string_outline(fuente, Vector2(x, y), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 12, Color("101a3c"))
	draw_string(fuente, Vector2(x, y), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color.WHITE)
	if que != "conducir":
		var r := Rect2(x, y + 10, ancho, 8)
		draw_rect(r.grow(3), Color("101a3c"))
		draw_rect(Rect2(r.position, Vector2(ancho * potencia, 8)), tono)
