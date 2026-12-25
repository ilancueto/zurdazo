class_name DibujoTrazo
extends Control
## Dibuja el trazo del dedo, qué acción va a salir y la potencia.

const NOMBRES := {remate = "Remate", pase = "Pase", pase_alto = "Pase por arriba", conducir = "Conducir", nada = ""}
var puntos := PackedVector2Array()
var guia := PackedVector2Array()
var que := ""
var potencia := 0.0
var apaga := 1.0
var tono := Kit.SOL
var rotulo := ""
var juego: Juego
var recibe := -1 ## a quién le va el pase que se está dibujando
var cita := Vector3.INF ## dónde la va a buscar, si el pase es al espacio


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func mostrar(p: PackedVector2Array, q: String, trazo: Dictionary, g: PackedVector2Array, dice := "") -> void:
	puntos = p
	que = q
	rotulo = dice
	guia = g
	potencia = trazo.potencia
	apaga = 1.0
	tono = {remate = Kit.SOL, pase = Color("4db8ff"), pase_alto = Color("b48cff"), conducir = Color("6fe08e")}.get(q, Color.WHITE)
	queue_redraw()


func soltar() -> void:
	recibe = -1
	guia.clear()
	apaga = 0.99


func _process(dt: float) -> void:
	var antes := _numerados
	_numerados = juego != null and juego.estado == Juego.ESPERA and juego.sit.get("tipo", "") == "jugada"
	if _numerados or antes:
		queue_redraw()
	if apaga < 1.0 and apaga > 0.0:
		apaga = maxf(0.0, apaga - dt * 2.6)
		if apaga == 0.0:
			puntos.clear()
		queue_redraw()


var _numerados := false


## El número de cada compañero sobre su cabeza, y por dónde corre el que va a recibir.
func _compañeros() -> void:
	var cam := juego.camara
	var fuente := Kit.letra()
	for i in juego.gente.size():
		var g: Dictionary = juego.gente[i]
		if i == juego.dueno or cam.is_position_behind(g.fig.position):
			continue
		var elegido := i == recibe
		if elegido and cita != Vector3.INF:
			var a := cam.unproject_position(g.fig.position)
			var b := cam.unproject_position(cita)
			draw_dashed_line(a, b, Kit.NOCHE, 11.0, 20.0)
			draw_dashed_line(a, b, Kit.SOL, 6.0, 20.0)
		var p := cam.unproject_position(g.fig.position + Vector3(0, 2.25, 0))
		var r := 23.0 if elegido else 17.0
		draw_circle(p, r + 3.0, Kit.NOCHE, true, -1, true)
		draw_circle(p, r, Kit.SOL if elegido else Color.WHITE, true, -1, true)
		var tam := 32 if elegido else 24
		var t := str(g.numero)
		var ancho := fuente.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		draw_string(fuente, p + Vector2(-ancho / 2, tam * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Kit.TINTA)


## Con la cámara abierta los jugadores se ven chicos: el trazo también.
func _grueso() -> float:
	return 0.62 if _numerados else 1.0


func _draw() -> void:
	if _numerados:
		_compañeros()
	if puntos.size() < 2:
		return
	var a := apaga if apaga < 1.0 else 1.0
	# La cinta nace fina en la pelota y se ensancha hasta la flecha.
	var n := puntos.size()
	var izq := PackedVector2Array()
	var der := PackedVector2Array()
	var hasta := 0
	for i in n:
		var d := (puntos[mini(i + 2, n - 1)] - puntos[maxi(i - 2, 0)]).normalized().orthogonal()
		var g := _grueso() * lerpf(5.0, 13.0, float(i) / (n - 1))
		izq.append(puntos[i] + d * g)
		der.append(puntos[i] - d * g)
		hasta = i
	for capa: Array in [[Color(Kit.NOCHE, 0.45 * a), 5.0], [Color(tono, a), 0.0]]:
		for i in hasta:
			var e: float = capa[1]
			var p := puntos[i]
			var q := puntos[i + 1]
			if p.distance_squared_to(q) < 0.5:
				continue
			var g0 := _grueso() * lerpf(5.0, 13.0, float(i) / (n - 1)) + e
			draw_line(p, q, capa[0], g0 * 2.0, true)
			if capa[0].a > 0.95:
				draw_circle(q, g0, capa[0], true, -1, true)
	draw_polyline(izq, Color(1, 1, 1, 0.75 * a), 3.0, true)
	var fin := puntos[-1]
	var dir := (fin - puntos[maxi(0, n - 6)]).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.UP
	var ala := dir.orthogonal()
	var k := _grueso()
	for capa: Array in [[Kit.NOCHE, 7.0], [tono, 0.0]]:
		var g: float = capa[1]
		draw_colored_polygon(PackedVector2Array([fin + dir * (38 * k + g * 1.6), fin + ala * (30 * k + g * 1.4) - dir * (8 * k + g), fin - ala * (30 * k + g * 1.4) - dir * (8 * k + g)]), Color(capa[0], a))
	if apaga < 1.0:
		return
	for i in guia.size():
		draw_circle(guia[i], 6.0, Color(Kit.NOCHE, 0.5), true, -1, true)
		draw_circle(guia[i], 4.5, Color(1, 1, 1, 0.95), true, -1, true)
	var texto: String = rotulo if rotulo != "" else NOMBRES.get(que, "")
	if texto == "":
		return
	var fuente := Kit.letra()
	var ancho := fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x
	var x := clampf(fin.x - ancho / 2, 30, size.x - ancho - 30)
	var y := maxf(190.0, fin.y - 84)
	draw_style_box(Kit.caja(Kit.NOCHE, 14, 0), Rect2(x - 20, y - 42, ancho + 40, 72 if que != "conducir" else 56))
	draw_string(fuente, Vector2(x, y), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color.WHITE)
	if que != "conducir":
		# Potencia: verde, amarilla y roja cuando se va a levantar.
		var r := Rect2(x, y + 10, ancho, 10)
		draw_style_box(Kit.caja(Color(1, 1, 1, 0.25), 5, 0), r)
		var c := Color("6fe08e").lerp(Kit.SOL, clampf(potencia * 2.0, 0, 1)).lerp(Kit.CORAL, clampf(potencia * 2.4 - 1.4, 0, 1))
		draw_style_box(Kit.caja(c, 5, 0), Rect2(r.position, Vector2(maxf(10, ancho * potencia), 10)))
