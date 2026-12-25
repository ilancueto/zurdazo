extends Node
## Saca fotos de las pantallas: godot --path . --resolution 720x1558 res://herramientas/pantallas.tscn -- carpeta grupo
## Usa una partida propia que no se guarda.


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Partida.guarda = false
	Partida.d = Partida.nueva()
	Partida.d.ajustes.calidad = 1
	var m = load("res://main.tscn").instantiate()
	add_child(m)
	await get_tree().process_frame
	for n in 8:
		Partida.d.camino[str(n)] = [1, n % 2, int(n < 4)]
	if a[1] != "crear":
		Partida.empezar({nombre = "Lauti Bravo", numero = 10, piel = 1, pelo = 0, peinado = "jopo", barba = 1, cara = 0}, 25)
	var grupos := {
		crear = [["titulo", m.titulo], ["crear", null], ["ayuda", m.ayuda]],
		carrera = [["centro", m.centro], ["tabla", m.tabla], ["aspecto", m.aspecto], ["editar", m.editar.bind(0)]],
		camino = [["camino", m.camino], ["paso", m.paso.bind(4)], ["fincamino", m.fin_camino.bind({nivel = 7, estrellas = [1, 1, 1], antes = [1, 0, 0], jugada = {resultado = "gol", kmh = 96}})], ["clubes", m.clubes]],
		juego = [["nivel5", m._ir_camino.bind(4)], ["nivel18", m._ir_camino.bind(17)], ["nivel25", m._ir_camino.bind(24)], ["partido", m._ir_partido]],
	}
	for x: Array in grupos[a[1]]:
		if x[0] == "crear":
			m._crear()
		elif a[1] == "juego":
			m._sacar_hud()
			x[1].call()
		else:
			m.ir(x[1])
		for i in (150 if x[0] == "partido" else 8):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], x[0]])
	get_tree().quit()
