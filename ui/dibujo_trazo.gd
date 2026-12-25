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
	_ensena(dt)
	var ataja := juego != null and juego._ataja.size() > 0
	if ataja or _atajaba:
		queue_redraw()
	_atajaba = ataja
	if _numerados or antes:
		queue_redraw()
	if apaga < 1.0 and apaga > 0.0:
		apaga = maxf(0.0, apaga - dt * 2.6)
		if apaga == 0.0:
			puntos.clear()
		queue_redraw()


var _numerados := false
var _atajaba := false


## Atajando: el aro que se cierra donde va la pelota y el guante que sigue al dedo.
func _atajar() -> void:
	var cam := juego.camara
	var x := juego.aro()
	if x.size() and not juego._ataja.listo:
		var p := cam.unproject_position(x.p)
		var r := maxf(20.0, p.distance_to(cam.unproject_position(x.p + Vector3(x.r, 0, 0))))
		var va: bool = x.p.x > 3.75 or x.p.x < -3.75 or x.p.y > 2.6
		draw_circle(p, r, Color(Kit.SOL, 0.16 * x.a), true, -1, true)
		draw_arc(p, r, 0, TAU, 48, Color(Kit.NOCHE, 0.6 * x.a), 11.0, true)
		draw_arc(p, r, 0, TAU, 48, Color(Color.WHITE if va else Kit.SOL, x.a), 6.0, true)
	if not juego._dibujando or juego._puntos.is_empty():
		return
	var fin: Vector2 = juego._puntos[-1]
	var hasta := cam.unproject_position(juego._punto_arco(juego._puntos[0], fin))
	var hombro := cam.unproject_position(juego.base_arquero + Vector3(0, Atajada.HOMBRO, 0))
	draw_line(hombro, hasta, Color(Kit.NOCHE, 0.5), 17.0, true)
	draw_line(hombro, hasta, Color.WHITE, 9.0, true)
	draw_circle(hasta, 31.0, Kit.NOCHE, true, -1, true)
	draw_circle(hasta, 25.0, Color.WHITE, true, -1, true)
	draw_circle(hasta, 11.0, Kit.CORAL, true, -1, true)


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


# --- La mano que enseña ---

var _camino_mano := PackedVector2Array()
var _mano_t := 0.0


## Mientras no toques nada, una mano repite el trazo que hay que hacer.
func _ensena(dt: float) -> void:
	var l: Array = juego.leccion() if juego and juego.estado == Juego.ESPERA and not juego._dibujando else []
	if l.is_empty():
		if _camino_mano.size():
			_camino_mano.clear()
			queue_redraw()
		_mano_t = 0.0
		return
	_mano_t += dt
	var meta: Vector3 = juego.gente[l[1] + 1].fig.position + Vector3(0, 0.4, 0) if l[1] is int else Vector3(l[1][0], l[1][1], l[1][2])
	var a := juego.camara.unproject_position(juego.pelota.position)
	var b := juego.camara.unproject_position(meta)
	# La misma panza que después lee Trazo: 0,28 del largo es comba entera.
	var lado := Vector2(-(b - a).y, (b - a).x) * 0.56 * float(l[2])
	_camino_mano.clear()
	for i in 21:
		var u := i / 20.0
		_camino_mano.append(a.lerp(b, u) + lado * 2.0 * u * (1.0 - u))
	queue_redraw()


func _dibujar_mano() -> void:
	var l: Array = juego.leccion()
	if l.is_empty():
		return
	var tarda := lerpf(1.3, 0.55, float(l[3])) # más potencia, más rápido
	var v := fmod(_mano_t, tarda + 0.95) - 0.35
	var u := clampf(v / tarda, 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u)
	var n := _camino_mano.size()
	for i in n:
		var ya := float(i) / (n - 1) <= u
		draw_circle(_camino_mano[i], 9.0 if ya else 7.0, Color(Kit.NOCHE, 0.55), true, -1, true)
		draw_circle(_camino_mano[i], 6.5 if ya else 4.5, Kit.SOL if ya else Color(1, 1, 1, 0.9), true, -1, true)
	var i := mini(int(u * (n - 1)), n - 2)
	var p := _camino_mano[i].lerp(_camino_mano[i + 1], u * (n - 1) - i)
	var a := smoothstep(-0.35, -0.1, v) * (1.0 - smoothstep(tarda + 0.35, tarda + 0.6, v))
	var apoya := v > -0.05 and v < tarda + 0.2
	if apoya:
		draw_arc(p, 26.0, 0, TAU, 32, Color(1, 1, 1, 0.8), 5.0, true)
	_mano(p + (Vector2.ZERO if apoya else Vector2(8, 14)), a)


## Una mano con el índice estirado; `p` es la yema.
func _mano(p: Vector2, a: float) -> void:
	draw_set_transform(p, -0.42, Vector2(1.25, 1.25))
	for capa: Array in [[Kit.TINTA, 5.0], [Color.WHITE, 0.0]]:
		var g: float = capa[1]
		var c := Color(capa[0], a)
		# [desde, hasta, grosor]: índice, otros tres dedos doblados, pulgar y palma.
		for x: Array in [[Vector2(0, 9), Vector2(0, 62), 9.0], [Vector2(17, 44), Vector2(17, 72), 8.5], [Vector2(33, 48), Vector2(33, 74), 8.0], [Vector2(47, 55), Vector2(47, 78), 7.0], [Vector2(-24, 62), Vector2(-4, 88), 8.5]]:
			draw_line(x[0], x[1], c, (x[2] + g) * 2.0, true)
			draw_circle(x[0], x[2] + g, c, true, -1, true)
			draw_circle(x[1], x[2] + g, c, true, -1, true)
		draw_style_box(Kit.caja(c, 20, 0), Rect2(-10 - g, 58 - g, 65 + g * 2, 60 + g * 2))
	for x in [9.0, 25.0, 40.0]:
		draw_line(Vector2(x, 62), Vector2(x, 80), Color(Kit.TINTA, 0.35 * a), 2.5, true)
	draw_style_box(Kit.caja(Color(Kit.AZUL, a), 8, 0), Rect2(-13, 116, 71, 26))
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	if juego and juego._ataja.size():
		_atajar()
		return
	if _numerados:
		_compañeros()
	if _camino_mano.size():
		_dibujar_mano()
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
