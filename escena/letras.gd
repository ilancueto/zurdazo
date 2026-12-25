class_name Letras
extends SubViewport
## Dibuja un apellido una sola vez y lo deja como textura para la espalda de la camiseta.

static var _hechas := {}
const TAM := Vector2i(512, 112)


## La textura se puede usar enseguida: se llena sola un par de cuadros después.
static func de(texto: String) -> ImageTexture:
	if _hechas.has(texto):
		return _hechas[texto]
	var img := Image.create_empty(TAM.x, TAM.y, true, Image.FORMAT_RGBA8)
	var t := ImageTexture.create_from_image(img)
	_hechas[texto] = t
	if DisplayServer.get_name() != "headless":
		var v := Letras.new()
		v._escribir(texto, t)
	return t


func _escribir(texto: String, donde: ImageTexture) -> void:
	size = TAM
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	disable_3d = true
	var fondo := ColorRect.new()
	fondo.color = Color.BLACK
	fondo.size = TAM
	add_child(fondo)
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", preload("res://arte/Anton-Regular.ttf"))
	var tam := 90
	while tam > 20 and l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > TAM.x - 20:
		tam -= 2
	l.add_theme_font_size_override("font_size", tam)
	l.size = TAM
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(l)
	var arbol := Engine.get_main_loop() as SceneTree
	arbol.root.add_child.call_deferred(self)
	await tree_entered
	for i in 2:
		await RenderingServer.frame_post_draw
	var img := get_texture().get_image()
	if img and not img.is_empty():
		img.convert(Image.FORMAT_RGBA8)
		img.generate_mipmaps()
		donde.update(img)
	queue_free()
