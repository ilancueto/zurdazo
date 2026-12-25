extends Control
## Lámina con los escudos: godot --path . --resolution 1600x1500 res://herramientas/escudos.tscn -- salida.png liga liga…


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Partida.guarda = false
	var g := GridContainer.new()
	g.columns = 15
	add_child(g)
	for l in a.slice(1):
		for id: int in Equipos.de_liga(l):
			var x := Equipos.original(id)
			var n := Label.new()
			n.text = x.nombre.left(12)
			n.add_theme_font_size_override("font_size", 13)
			g.add_child(Kit.col(0, [Kit.escudo(x, 100), n]))
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
