class_name Retrato
extends TextureRect
## Una foto de estudio: jugadores en 3D sobre fondo transparente, para afiches y para el mapa.

var _vista := SubViewport.new()
var _quienes: Array
var _ojo: Vector3
var _mira: Vector3
var _fov: float


## `quienes`: [{ropa, pose, lugar, giro, gesto}]. Miran a la cámara, que está en +Z.
func _init(quienes: Array, tam: Vector2, ojo: Vector3, mira: Vector3, fov := 30.0) -> void:
	_quienes = quienes
	_ojo = ojo
	_mira = mira
	_fov = fov
	custom_minimum_size = tam
	size = tam
	mouse_filter = MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_vista.size = Vector2i(tam * 1.5)
	_vista.own_world_3d = true
	_vista.transparent_bg = true
	_vista.msaa_3d = Viewport.MSAA_4X
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vista)
	texture = _vista.get_texture()


func _ready() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("b9c6e6")
	e.ambient_light_energy = 0.55
	var w := WorldEnvironment.new()
	w.environment = e
	_vista.add_child(w)
	for x: Array in [[Vector3(-32, -38, 0), "fff0d8", 1.05], [Vector3(-20, 150, 0), "9fc0ff", 0.9]]:
		var luz := DirectionalLight3D.new()
		luz.rotation_degrees = x[0]
		luz.light_color = Color(x[1])
		luz.light_energy = x[2]
		_vista.add_child(luz)
	var cam := Camera3D.new()
	_vista.add_child(cam)
	cam.fov = _fov
	cam.look_at_from_position(_ojo, _mira)
	for q: Dictionary in _quienes:
		var f := Figura.new(q.ropa)
		_vista.add_child(f)
		f.position = q.get("lugar", Vector3.ZERO)
		f.rotation.y = PI + q.get("giro", 0.0)
		f.poner(q.pose)
		f.gesto(q.get("gesto", "normal"))
		if q.get("mira", true):
			for i in 3: # cada pasada corrige parte del giro
				f.ojear(_ojo)
	# Alcanza con unos cuadros: después queda la imagen y no gasta más.
	for i in 6:
		await RenderingServer.frame_post_draw
	_vista.render_target_update_mode = SubViewport.UPDATE_DISABLED


## La cara en un círculo.
static func cara(ropa: Dictionary, tam: float) -> Retrato:
	var r := Retrato.new([{ropa = ropa, pose = Figura.quieto(0.4), giro = 0.25}], Vector2(tam, tam), Vector3(0, 1.72, 1.5), Vector3(0, 1.66, 0), 19.0)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type canvas_item; void fragment(){ vec4 c = texture(TEXTURE, UV); float d = length(UV - 0.5); float b = fwidth(d); vec3 f = mix(vec3(0.12,0.28,0.9), c.rgb, c.a); f = mix(f, vec3(1.0), smoothstep(0.44 - b, 0.44, d)); COLOR = vec4(f, 1.0 - smoothstep(0.5 - b, 0.5, d)); }"
	r.material = m
	return r
