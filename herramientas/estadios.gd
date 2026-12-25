extends Node3D
## Fotos de estadios: godot --path . --resolution 1400x800 res://herramientas/estadios.tscn -- carpeta hora "Club A" "Club B" …


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var cancha := Cancha.new()
	add_child(cancha)
	var cam := Camera3D.new()
	cam.far = 900
	add_child(cam)
	get_viewport().msaa_3d = Viewport.MSAA_2X
	for i in range(2, a.size()):
		var id := Equipos.buscar(a[i])
		var club := Equipos.original(id)
		var antes := Time.get_ticks_msec()
		cancha.armar(club, int(a[1]), Equipos.original((id + 3) % 30))
		print(club.nombre, " ", club.estadio, " ", club.cabe, "k ", club.forma, " ", Time.get_ticks_msec() - antes, " ms")
		var n := 0
		for v: Array in [[Vector3(120, 95, 215), Vector3(0, 4, 48), 42.0], [Vector3(5, 1.9, 27), Vector3(0, 5.5, 0), 62.0], [Vector3(-26, 9, 60), Vector3(12, 7, 0), 70.0]]:
			cam.position = v[0]
			cam.look_at(v[1])
			cam.fov = v[2]
			for k in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [a[0], club.sigla, n])
			if i == 2:
				print("  tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " dibujos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			n += 1
	get_tree().quit()
