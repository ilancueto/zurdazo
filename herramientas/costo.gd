extends Node
## Cuánto cuesta dibujar cada mejora: xvfb-run godot --path . --rendering-driver opengl3 --resolution 540x1170 res://herramientas/costo.tscn


func _ready() -> void:
	Partida.guarda = false
	Partida.d = Partida.nueva()
	Partida.d.ajustes.calidad = 1
	var m = load("res://main.tscn").instantiate()
	add_child(m)
	Partida.empezar({nombre = "Lauti Bravo", numero = 10, piel = 1, pelo = 0, peinado = "jopo", barba = 1, cara = 0, pais = "Argentina"}, 1)
	m._sacar_hud()
	m.ir_partido()
	m._presenta = 100.0
	while m.juego.estado != Juego.ESPERA:
		await get_tree().process_frame
	m.set_process(false)
	var c: Cancha = m.juego.cancha
	var matas: Array = c.find_children("*", "MultiMeshInstance3D", true, false).filter(func(x): return x.custom_aabb.size.x > 100)
	await _mide("todo")
	c.entorno.environment.glow_enabled = false
	await _mide("sin resplandor")
	c.entorno.environment.adjustment_enabled = false
	await _mide("sin ajuste de color")
	for x in matas:
		x.visible = false
	await _mide("sin matas")
	c.sol.shadow_enabled = false
	await _mide("sin sombras")
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	await _mide("sin suavizado")
	get_tree().quit()


func _mide(que: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	var t := Time.get_ticks_usec()
	for i in 12:
		await RenderingServer.frame_post_draw
	print("%-22s %.0f ms" % [que, (Time.get_ticks_usec() - t) / 12000.0])
