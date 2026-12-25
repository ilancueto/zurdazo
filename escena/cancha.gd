class_name Cancha
extends Node3D
## Pasto, arco, red, cielo y luces. Las tribunas las arma Estadio. `nivel` va de 0 (barrio) a 3 (estadio grande).

const TRAPOS := ["SIEMPRE CON VOS", "DEL BARRIO AL CIELO", "EN LAS BUENAS Y EN LAS MALAS", "LOS DE LA ESQUINA", "ACÁ NADIE SE RINDE", "ESTA ES TU GENTE", "DE PIBE TE SIGO", "LA CUNA DEL ZURDAZO"]

var entorno := WorldEnvironment.new()
var sol := DirectionalLight3D.new()
var relleno := DirectionalLight3D.new()
var nivel := -1
var _armado: Node3D
var _clave := 0
var _red: ShaderMaterial
var estadio: Estadio
var _papelitos: CPUParticles3D
var _aliento := 0.0
var aliento := 0.0 ## 0..1: cuánto salta la hinchada mientras canta
var _euforia := 0.0
var sombras := true
var brillo := true ## resplandor de las luces: pide una pasada más
var _humo: Array[CPUParticles3D] = []


func _init() -> void:
	add_child(entorno)
	add_child(sol)
	# Ilumina de frente a quien corre hacia la cámara en los festejos.
	relleno.rotation_degrees = Vector3(-18, 0, 0)
	relleno.light_energy = 0.16
	relleno.light_specular = 0.0
	add_child(relleno)


## `club`: de quién es la cancha (colores, estadio, ciudad, capacidad y forma). `visita` tiene su sector en la tribuna.
func armar(club: Dictionary, hora: int, visita := {}, lleno := 0.94) -> void:
	# Los menús la piden seguido: si es la misma, queda como está.
	var clave := hash([club, hora, visita.get("c1", ""), visita.get("c2", ""), lleno, sombras])
	if _armado and clave == _clave:
		return
	_clave = clave
	nivel = Estadio.nivel_de(club.get("cabe", 40))
	if _armado:
		_armado.queue_free()
	_armado = Node3D.new()
	add_child(_armado)
	_luz(hora)
	_pasto()
	_arco()
	var azar := RandomNumberGenerator.new()
	azar.seed = hash(club.c1 + club.c2) + nivel
	estadio = Estadio.new(club, visita, _noche, _luz_gente, sombras, lleno)
	_armado.add_child(estadio)
	if nivel == 0:
		_barrio(azar)
	_carteles(club.c1, club.c2)
	_trapos(club.c1, club.c2, azar)
	_cotillon(club.c1, club.c2)
	_bengalas(club.c1, club.c2)


## Mañana, atardecer y noche: [cielo alto, cielo bajo, nube, sombra de nube, sol, energía, dirección, ambiente, energía, nubes, luz del público]
const HORAS := [
	["2c69b8", "a9cbe6", "ffffff", "a7b6c8", "fff1d6", 0.98, Vector3(-48, 35, 0), "9db8d6", 0.4, 0.5, "f4f0e6"],
	["3b4f86", "f0a673", "ffc9a0", "8d6a86", "ffc692", 1.1, Vector3(-22, 58, 0), "a08fae", 0.46, 0.58, "e6b79a"],
	["050816", "1a2748", "2a3658", "111a33", "eaf1ff", 0.85, Vector3(-62, -30, 0), "7a8bb8", 0.42, 0.42, "a3abc6"],
]
var _luz_gente := Color.WHITE


func _luz(hora: int) -> void:
	var h: Array = HORAS[hora]
	var e := Environment.new()
	var cielo := ShaderMaterial.new()
	cielo.shader = _segun_calidad(preload("res://escena/sombreado/cielo.gdshader"))
	for i in 4:
		cielo.set_shader_parameter(["alto", "bajo", "nube", "sombra"][i], Color(h[i]))
	cielo.set_shader_parameter("cubierto", h[9])
	cielo.set_shader_parameter("noche", 1.0 if hora == 2 else 0.0)
	cielo.set_shader_parameter("humo", preload("res://arte/nubes.png"))
	var sky := Sky.new()
	sky.sky_material = cielo
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(h[7])
	e.ambient_light_energy = h[8]
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 1.6
	e.fog_enabled = true
	e.fog_light_color = Color(h[1])
	e.fog_density = BRUMA
	e.fog_sky_affect = 0.0
	entorno.environment = e
	sol.light_color = Color(h[4])
	sol.light_energy = h[5]
	sol.rotation_degrees = h[6]
	sol.shadow_enabled = sombras
	sol.shadow_opacity = 0.82 if hora < 2 else 0.6
	sol.shadow_blur = 1.0 if hora < 2 else 2.2
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.directional_shadow_max_distance = 45.0
	_noche = hora == 2
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.06
	e.adjustment_saturation = [1.1, 1.02, 1.14][hora]
	e.glow_intensity = [0.35, 0.5, 0.8][hora]
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = [1.0, 0.95, 0.85][hora]
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	e.glow_enabled = brillo
	var contra: Color = [Color(0.5, 0.56, 0.62), Color(0.95, 0.66, 0.42), Color(0.72, 0.84, 1.05)][hora]
	RenderingServer.global_shader_parameter_set("contraluz_g", Vector4(contra.r, contra.g, contra.b, 1.0 if _noche else 0.0))
	_luz_gente = Color(h[10])
	relleno.rotation_degrees.y = 160 if h[6].y > 0 else 200


var _noche := false


func _pasto() -> void:
	var m := ShaderMaterial.new()
	m.shader = _segun_calidad(preload("res://escena/sombreado/pasto.gdshader"))
	m.set_shader_parameter("mata", preload("res://arte/pasto.png"))
	var tonos: Array = [["5f7d38", "4e6a30"], ["547a38", "446a2f"], ["41692f", "32562a"], ["3c6431", "2b4f28"]][nivel]
	m.set_shader_parameter("claro", Color(tonos[0]))
	m.set_shader_parameter("oscuro", Color(tonos[1]))
	m.set_shader_parameter("gasto", [1.0, 0.55, 0.25, 0.0][nivel])
	var plano := PlaneMesh.new()
	plano.size = Vector2(96, 140)
	_malla(plano, m, Vector3(0, 0, 52.5))
	if sombras:
		var b := ShaderMaterial.new()
		b.shader = preload("res://escena/sombreado/matas.gdshader")
		for k in ["mata", "claro", "oscuro", "gasto"]:
			b.set_shader_parameter(k, m.get_shader_parameter(k))
		b.set_shader_parameter("alto", [0.062, 0.056, 0.05, 0.046][nivel])
		var n := MultiMeshInstance3D.new()
		n.multimesh = _briznas()
		n.material_override = b
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb = AABB(Vector3(-60, -1, -20), Vector3(120, 3, 145))
		_armado.add_child(n)


const LADO := 10.0
static var _mm: MultiMesh


## Un cuadrado de matas: el shader lo repite adonde mire la cámara.
static func _briznas() -> MultiMesh:
	if _mm:
		return _mm
	var azar := RandomNumberGenerator.new()
	azar.seed = 7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var p := Vector3(azar.randf_range(-0.07, 0.07), 0, azar.randf_range(-0.07, 0.07))
		var g := azar.randf() * TAU
		var de := Vector3(cos(g), 0, sin(g)) * 0.0065
		var punta := Vector3(azar.randf_range(-0.022, 0.022), azar.randf_range(0.6, 1.1), azar.randf_range(-0.022, 0.022))
		var dado := azar.randf()
		for v: Array in [[p - de, 0.0], [p + de, 0.0], [p + punta, 1.0]]:
			st.set_color(Color(v[1], dado, 0))
			st.set_normal(Vector3.UP)
			st.add_vertex(v[0])
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = st.commit()
	var n := 90
	_mm.instance_count = n * n
	for i in n * n:
		var p := Vector3(i % n + azar.randf_range(-0.5, 0.5), 0, i / n + azar.randf_range(-0.5, 0.5)) * LADO / n
		_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, azar.randf() * TAU), p))
	return _mm


func _malla(malla: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO, sombra := false) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = malla
	n.material_override = mat
	n.position = pos
	n.rotation = rot
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_armado.add_child(n)
	return n


func _caja(tam: Vector3, color: String, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = tam
	return _malla(b, Figura.material(color), pos, rot)


func _tubo(a: Vector3, b: Vector3, r: float, color: String) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = a.distance_to(b)
	c.radial_segments = 10
	c.rings = 1
	var n := _malla(c, Figura.material(color), (a + b) * 0.5, Vector3.ZERO, true)
	var d := (b - a).normalized()
	if absf(d.y) < 0.999:
		n.quaternion = Quaternion(Vector3.UP, d)


func _arco() -> void:
	var x := Vuelo.ARCO_MEDIO + Vuelo.PALO
	var y := Vuelo.ARCO_ALTO + Vuelo.PALO
	var f := -Vuelo.ARCO_FONDO
	for s: float in [-1.0, 1.0]:
		_tubo(Vector3(s * x, 0, 0), Vector3(s * x, y, 0), Vuelo.PALO, "fafafa")
		_tubo(Vector3(s * x, y, 0), Vector3(s * x, y, f + 0.35), 0.025, "d0d4d8")
		_tubo(Vector3(s * x, y, f + 0.35), Vector3(s * x, 0, f), 0.025, "d0d4d8")
	_tubo(Vector3(-x, y, 0), Vector3(x, y, 0), Vuelo.PALO, "fafafa")
	_red = ShaderMaterial.new()
	_red.shader = preload("res://escena/sombreado/red.gdshader")
	_red.set_shader_parameter("luz", 0.8 if _noche else 1.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_paño(st, Vector3(-x, y, f + 0.35), Vector3(x, y, f + 0.35), Vector3(-x, 0, f), Vector3(x, 0, f), 36, 14, true)
	_paño(st, Vector3(-x, y, 0), Vector3(x, y, 0), Vector3(-x, y, f + 0.35), Vector3(x, y, f + 0.35), 30, 6)
	for s: float in [-1.0, 1.0]:
		_paño(st, Vector3(s * x, y, 0), Vector3(s * x, y, f + 0.35), Vector3(s * x, 0, 0), Vector3(s * x, 0, f), 9, 12, true)
	_malla(st.commit(), _red, Vector3.ZERO)
	red_quieta()
	# Banderines del córner.
	for s: float in [-1.0, 1.0]:
		_tubo(Vector3(s * 34, 0, 0), Vector3(s * 34, 1.5, 0), 0.02, "f0f0ea")
		_caja(Vector3(0.36, 0.26, 0.01), "e23b2e", Vector3(s * 33.8, 1.36, 0))


func _paño(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, nx: int, ny: int, al_piso := false) -> void:
	var celda := 0.15
	var ux := a.distance_to(b) / celda
	var uy := a.distance_to(c) / celda
	for i in nx:
		for j in ny:
			for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var u := (i + q.x) / nx
				var v := (j + q.y) / ny
				st.set_uv(Vector2(u * ux, v * uy))
				st.set_color(Color(Vuelo.holgura(u, v, al_piso), 0, 0))
				st.add_vertex(a.lerp(b, u).lerp(c.lerp(d, u), v))


func red_quieta() -> void:
	if _red:
		_red.set_shader_parameter("fuerza", 0.0)


## `estira`: cuánto empuja la pelota ahora. `t`: segundos desde que la tocó; después queda vibrando.
## Cuánto se ve la red: desde atrás del arco no tiene que tapar la jugada.
func velar_red(cuanto: float) -> void:
	if _red:
		_red.set_shader_parameter("visible", cuanto)


func mover_red(golpe: Vector3, estira: Vector3, t: float) -> void:
	var queda := Vector3(0, 0.05, -0.3) * exp(-t * 2.4) * sin(t * 15.0) * smoothstep(0.12, 0.3, t)
	_red.set_shader_parameter("golpe", golpe)
	_red.set_shader_parameter("empuje", estira + queda)
	_red.set_shader_parameter("fuerza", 1.0)


func _barrio(azar: RandomNumberGenerator) -> void:
	# Medianeras, casas bajas y árboles atrás del arco.
	var frentes := ["b0573d", "c2a05c", "5f8a7c", "98a3ad", "8c6284", "b9773a", "6d8248"]
	var x := -44.0
	while x < 44.0:
		var w := azar.randf_range(6, 10)
		var h := azar.randf_range(3.4, 7.5)
		var z := -17.0 - azar.randf_range(0, 4)
		var tono: String = frentes[azar.randi() % frentes.size()]
		_caja(Vector3(w - 0.4, h, 6), tono, Vector3(x + w / 2, h / 2, z))
		_caja(Vector3(w - 0.1, 0.3, 6.3), "6b4a3a", Vector3(x + w / 2, h + 0.1, z))
		for i in int(w / 2.6):
			for piso in int(h / 3.0):
				_caja(Vector3(1.1, 1.2, 0.1), "ffe9a8" if _noche and azar.randf() < 0.6 else "3b4a5c", Vector3(x + 1.6 + i * 2.5, 1.8 + piso * 3.0, z + 3.05))
		if azar.randf() < 0.45:
			_caja(Vector3(1.3, 1.6, 1.3), "2f5f8a", Vector3(x + w * 0.7, h + 1.0, z))
		x += w
	for i in 7:
		var p := Vector3(azar.randf_range(-34, 34), 0, azar.randf_range(-16.0, -14.6))
		_tubo(p, p + Vector3(0, 2.6, 0), 0.16, "5a4030")
		var copa := SphereMesh.new()
		copa.radius = azar.randf_range(1.3, 2.0)
		copa.height = copa.radius * 1.8
		copa.radial_segments = 10
		copa.rings = 6
		_malla(copa, Figura.material(["4c7a34", "5f8f3c", "3f6b34"][i % 3]), p + Vector3(0, 3.5, 0))
		_malla(copa, Figura.material("5f8f3c"), Vector3(-30 + i * 10, 3.0, 62))
		_caja(Vector3(9, 4.5 + i % 3, 5), frentes[i], Vector3(-34 + i * 11, 2.2, 67))
	_caja(Vector3(80, 1.5, 0.25), "cdbfa6", Vector3(0, 0.75, -9.5))
	_caja(Vector3(80, 1.5, 0.25), "cdbfa6", Vector3(0, 0.75, 60))
	for s: float in [-1.0, 1.0]:
		_caja(Vector3(0.25, 1.5, 70), "cdbfa6", Vector3(s * 39, 0.75, 25))


static var _livianos := {}


## En "Livianos" los shaders grandes leen menos texturas.
func _segun_calidad(s: Shader) -> Shader:
	if sombras:
		return s
	if not _livianos.has(s):
		var otro := Shader.new()
		var corte := s.code.find(";") + 1
		otro.code = s.code.left(corte) + "\n#define LIVIANO\n" + s.code.substr(corte)
		_livianos[s] = otro
	return _livianos[s]


const BRUMA := 0.001

## Desde el aire hay cientos de metros de por medio: con la bruma del pasto se lavaría todo.
func desde_el_aire(si: bool) -> void:
	entorno.environment.fog_density = BRUMA * (0.3 if si else 1.0)


static func resplandor() -> Material:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, fog_disabled; void vertex(){ MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); } void fragment(){ float d = length(UV - 0.5) * 2.0; ALBEDO = vec3(0.75, 0.85, 1.0) * (pow(max(0.0, 1.0 - d), 3.0) * 0.5); }"
	return m


func _letrero(texto: String, tam: float, color: Color, pos: Vector3, giro := 0.0) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font = preload("res://arte/Anton-Regular.ttf")
	l.font_size = 72
	l.pixel_size = tam / 72.0
	l.modulate = color
	l.shaded = false
	l.outline_size = 0
	l.position = pos
	l.rotation.y = giro
	_armado.add_child(l)


## Banderas largas pintadas a mano, colgadas de la baranda.
func _trapos(c1: String, c2: String, azar: RandomNumberGenerator) -> void:
	if nivel == 0:
		return
	var frases := TRAPOS.duplicate()
	var luz := 0.62 if _noche else 0.92
	for i in 5:
		var x := (i - 2) * 11.0 + azar.randf_range(-1.0, 1.0)
		var texto: String = frases.pop_at(azar.randi() % frases.size())
		var fondo := c2 if i % 2 else c1
		var ancho := 1.6 + texto.length() * 0.3
		_caja(Vector3(ancho, 1.0, 0.04), fondo, Vector3(x, 1.72, -8.84), Vector3(0, 0, azar.randf_range(-0.015, 0.015)))
		var tinta := Color(c1 if i % 2 else c2)
		if absf(tinta.get_luminance() - Color(fondo).get_luminance()) < 0.25:
			tinta = Figura.contraste(fondo)
		_letrero(texto, 0.62, Color(tinta.r * luz, tinta.g * luz, tinta.b * luz), Vector3(x, 1.7, -8.8))


## Papelitos para los goles.
func _cotillon(c1: String, c2: String) -> void:
	_papelitos = CPUParticles3D.new()
	_papelitos.emitting = false
	_papelitos.one_shot = true
	_papelitos.amount = 260 if sombras else 110
	_papelitos.lifetime = 4.5
	_papelitos.explosiveness = 0.7
	_papelitos.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_papelitos.emission_box_extents = Vector3(17, 1.5, 3.5)
	_papelitos.position = Vector3(0, 5.5 + nivel, -7)
	_papelitos.direction = Vector3(0, 1, 0.7)
	_papelitos.spread = 35
	_papelitos.initial_velocity_min = 3.0
	_papelitos.initial_velocity_max = 8.0
	_papelitos.gravity = Vector3(0, -3.2, 0)
	_papelitos.damping_min = 1.2
	_papelitos.damping_max = 2.4
	_papelitos.angular_velocity_min = -500
	_papelitos.angular_velocity_max = 500
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.1)
	_papelitos.mesh = q
	var g := Gradient.new()
	g.colors = PackedColorArray([Color.WHITE, Color(c1), Color(c2), Color.WHITE])
	g.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0])
	_papelitos.color_initial_ramp = g
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	_papelitos.material_override = m
	_papelitos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_armado.add_child(_papelitos)


## Humo de colores atrás del arco: cuando salen los equipos y en los goles.
func _bengalas(c1: String, c2: String) -> void:
	_humo.clear()
	if nivel == 0:
		return
	var viva := Color(c1) if Color(c1).s * Color(c1).v >= Color(c2).s * Color(c2).v else Color(c2)
	var m := ShaderMaterial.new()
	m.shader = preload("res://escena/sombreado/humo.gdshader")
	m.set_shader_parameter("nubes", preload("res://arte/nubes.png"))
	m.set_shader_parameter("luz", 0.8 if _noche else 1.0)
	for lado: float in [-1.0, 1.0]:
		var h := CPUParticles3D.new()
		h.emitting = false
		h.one_shot = true
		h.amount = 22 if sombras else 8
		h.lifetime = 6.5
		h.explosiveness = 0.25
		h.position = Vector3(lado * 11.5, 2.6, -10.5)
		h.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		h.emission_sphere_radius = 1.6
		h.direction = Vector3(-lado * 0.35, 1, 0.1)
		h.spread = 24.0
		h.initial_velocity_min = 1.4
		h.initial_velocity_max = 3.0
		h.gravity = Vector3(-lado * 0.12, 0.05, 0)
		h.damping_min = 0.35
		h.damping_max = 0.7
		h.angle_min = 0.0
		h.angle_max = 360.0
		h.angular_velocity_min = -14.0
		h.angular_velocity_max = 14.0
		h.scale_amount_min = 7.0
		h.scale_amount_max = 12.0
		var crece := Curve.new()
		crece.add_point(Vector2(0, 0.25))
		crece.add_point(Vector2(0.4, 0.8))
		crece.add_point(Vector2(1, 1.0))
		h.scale_amount_curve = crece
		var g := Gradient.new()
		var tono := viva.lerp(Color.WHITE, 0.12)
		g.colors = PackedColorArray([Color(tono, 0.0), Color(tono, 0.8), Color(tono, 0.42), Color(tono, 0.0)])
		g.offsets = PackedFloat32Array([0.0, 0.1, 0.55, 1.0])
		h.color_ramp = g
		var q := QuadMesh.new()
		h.mesh = q
		h.material_override = m
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_armado.add_child(h)
		_humo.append(h)


func bengalas() -> void:
	for h in _humo:
		h.visible = true
		h.restart()


func _carteles(c1: String, c2: String) -> void:
	var textos := ["PANADERÍA LA ESPIGA", "GOMERÍA EL TÍO", "RADIO DEL SUR", "FERRETERÍA TITO"] if nivel < 2 else ["CAFÉ MARISMA", "BANCO DEL LAGO", "ZAPAS KUMBRE", "AGUA NIEBLA"]
	for i in 7:
		var x := (i - 3) * 7.3
		var z := -5.2
		_caja(Vector3(7.15, 0.95, 0.15), c1 if i % 2 else c2, Vector3(x, 0.5, z))
		var l := Label3D.new()
		l.text = textos[i % 4]
		l.font = preload("res://arte/Barlow-Bold.ttf")
		l.font_size = 88
		l.pixel_size = 0.0066
		l.modulate = Figura.contraste(c1 if i % 2 else c2)
		l.outline_size = 0
		l.position = Vector3(x, 0.5, z + 0.09)
		_armado.add_child(l)


func euforia(v: float) -> void:
	_euforia = maxf(_euforia, v)
	if v > 1.0 and _papelitos:
		_papelitos.visible = true
		_papelitos.restart()
		bengalas()


## En la repetición todavía no fue gol.
func sin_papelitos() -> void:
	if _papelitos:
		_papelitos.visible = false
	for h in _humo:
		h.visible = false


func _process(dt: float) -> void:
	_euforia = move_toward(_euforia, 0.0, dt * 0.28)
	_aliento = move_toward(_aliento, aliento, dt * 0.5)
	if estadio:
		var e := smoothstep(0.0, 0.6, _euforia)
		for m in [estadio.gente, estadio.gradas, estadio.led, estadio.telas] + estadio.get_meta("con_techo", []):
			m.set_shader_parameter("euforia", e)
			m.set_shader_parameter("aliento", _aliento)
