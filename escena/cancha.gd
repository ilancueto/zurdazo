class_name Cancha
extends Node3D
## Pasto, arco, red, tribunas, cielo y luces. `nivel` va de 0 (barrio) a 3 (estadio grande).

const PASTO := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform vec3 claro : source_color; uniform vec3 oscuro : source_color; uniform float gasto;
varying vec2 p;
float az(vec2 q) { return fract(sin(dot(q, vec2(41.3, 289.1))) * 4375.5); }
float ruido(vec2 q) { vec2 i = floor(q), f = fract(q); f = f*f*(3.0-2.0*f);
	return mix(mix(az(i), az(i+vec2(1,0)), f.x), mix(az(i+vec2(0,1)), az(i+vec2(1,1)), f.x), f.y); }
float raya(float d, float w) { float a = fwidth(d) * 0.8 + 0.001; return 1.0 - smoothstep(w - a, w + a, abs(d)); }
float marco(vec2 q, float mx, float z1) {
	float v = raya(abs(q.x) - mx, 0.06) * step(0.0, q.y) * step(q.y, z1 + 0.06);
	float h = raya(q.y - z1, 0.06) * step(abs(q.x), mx + 0.06);
	return max(v, h);
}
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	float franja = step(0.5, fract(p.y / 11.0));
	vec3 c = mix(claro, oscuro, franja);
	float n = ruido(p * 0.45) * 0.6 + ruido(p * 3.1) * 0.4;
	c *= 0.88 + 0.24 * n;
	float barro = smoothstep(7.5, 1.0, length((p - vec2(0.0, 2.5)) * vec2(0.8, 1.3))) * gasto * n * 1.5;
	c = mix(c, vec3(0.36, 0.25, 0.14), clamp(barro, 0.0, 0.8));
	float l = raya(p.y, 0.06) * step(abs(p.x), 34.0);
	l = max(l, raya(abs(p.x) - 34.0, 0.06) * step(0.0, p.y));
	l = max(l, marco(p, 9.16, 5.5));
	l = max(l, marco(p, 20.16, 16.5));
	float dp = length(p - vec2(0.0, 11.0));
	l = max(l, raya(dp - 9.15, 0.06) * step(16.5, p.y));
	l = max(l, 1.0 - smoothstep(0.1, 0.14, dp));
	l = max(l, raya(p.y - 52.5, 0.06) * step(abs(p.x), 34.0));
	l = max(l, raya(length(p - vec2(0.0, 52.5)) - 9.15, 0.06));
	l = max(l, raya(length(vec2(abs(p.x) - 34.0, p.y)) - 1.0, 0.06) * step(0.0, p.y) * step(abs(p.x), 34.0));
	ALBEDO = mix(c, vec3(0.93, 0.95, 0.9), l * (0.92 - gasto * 0.4 * n));
	ROUGHNESS = 1.0;
}
"""

const RED := """
shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_opaque;
uniform vec3 golpe; uniform float fuerza; uniform vec3 empuje;
void vertex() {
	float d = distance(VERTEX, golpe);
	VERTEX += empuje * fuerza * exp(-d * d * 1.4) * COLOR.r;
}
void fragment() {
	vec2 g = abs(fract(UV) - 0.5);
	float w = fwidth(UV.x) + fwidth(UV.y);
	float h = smoothstep(0.5 - 0.055 - w * 0.6, 0.5 - 0.02, max(g.x, g.y));
	ALBEDO = vec3(0.96);
	ALPHA = clamp(h, 0.0, 1.0) * 0.85 + 0.03;
}
"""

const GENTE := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float euforia; uniform float luz;
varying vec3 tono; varying float azar;
void vertex() {
	azar = fract(float(INSTANCE_ID) * 0.6180339);
	float v = 2.0 + azar * 2.0 + euforia * 7.0;
	VERTEX.y += abs(sin(TIME * v + azar * 40.0)) * (0.03 + euforia * 0.45);
	tono = COLOR.rgb;
}
void fragment() {
	vec2 q = UV * vec2(1.0, 1.5);
	float cabeza = step(length((q - vec2(0.5, 0.3)) * vec2(1.0, 1.0)), 0.2);
	float torso = step(abs(UV.x - 0.5), 0.36 - 0.1 * step(UV.y, 0.42)) * step(0.36, UV.y);
	if (cabeza + torso < 0.5) discard;
	vec3 piel = mix(vec3(0.95, 0.78, 0.64), vec3(0.45, 0.28, 0.18), fract(azar * 7.3));
	ALBEDO = mix(tono, piel, cabeza) * luz;
}
"""

var entorno := WorldEnvironment.new()
var sol := DirectionalLight3D.new()
var relleno := DirectionalLight3D.new()
var nivel := -1
var _armado: Node3D
var _red: ShaderMaterial
var _gente: ShaderMaterial
var _euforia := 0.0
var sombras := true


func _init() -> void:
	add_child(entorno)
	add_child(sol)
	# Ilumina de frente a quien corre hacia la cámara en los festejos.
	relleno.rotation_degrees = Vector3(-18, 0, 0)
	relleno.light_energy = 0.45
	relleno.light_specular = 0.0
	add_child(relleno)


func armar(nuevo_nivel: int, hora: int, c1: String, c2: String, publico := 1.0) -> void:
	nivel = nuevo_nivel
	if _armado:
		_armado.queue_free()
	_armado = Node3D.new()
	add_child(_armado)
	_luz(hora)
	_pasto()
	_arco()
	var azar := RandomNumberGenerator.new()
	azar.seed = hash(c1 + c2) + nivel
	if nivel == 0:
		_barrio(azar)
	_tribunas(c1, c2, publico, azar)
	_carteles(c1, c2)


func _luz(hora: int) -> void:
	var e := Environment.new()
	var cielo := ProceduralSkyMaterial.new()
	var tonos: Array = [
		["2f7fd6", "b9dcf2", "fff4dd", 1.15, Vector3(-52, 35, 0), "9fc0dc", 0.62],
		["31508f", "ff9e6b", "ffc48f", 1.05, Vector3(-24, 58, 0), "c99a9a", 0.6],
		["060a1f", "1b2a5c", "e8f0ff", 1.0, Vector3(-62, -30, 0), "6f82b8", 0.6],
	][hora]
	cielo.sky_top_color = Color(tonos[0])
	cielo.sky_horizon_color = Color(tonos[1])
	cielo.ground_horizon_color = Color(tonos[1])
	cielo.ground_bottom_color = Color(tonos[0])
	cielo.sun_angle_max = 0.0
	var sky := Sky.new()
	sky.sky_material = cielo
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(tonos[5])
	e.ambient_light_energy = tonos[6]
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	entorno.environment = e
	sol.light_color = Color(tonos[2])
	sol.light_energy = tonos[3]
	sol.rotation_degrees = tonos[4]
	sol.shadow_enabled = sombras
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.directional_shadow_max_distance = 45.0
	_noche = hora == 2
	relleno.rotation_degrees.y = 160 if tonos[4].y > 0 else 200


var _noche := false


func _pasto() -> void:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = PASTO
	var tonos: Array = [["7d9a45", "6f8c3d"], ["5f9e42", "528e3a"], ["4a9b45", "3e8a3c"], ["3f9c4a", "33873f"]][nivel]
	m.set_shader_parameter("claro", Color(tonos[0]))
	m.set_shader_parameter("oscuro", Color(tonos[1]))
	m.set_shader_parameter("gasto", [1.0, 0.55, 0.25, 0.0][nivel])
	var plano := PlaneMesh.new()
	plano.size = Vector2(150, 150)
	_malla(plano, m, Vector3(0, 0, 40))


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
	_red.shader = Shader.new()
	_red.shader.code = RED
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_paño(st, Vector3(-x, y, f + 0.35), Vector3(x, y, f + 0.35), Vector3(-x, 0, f), Vector3(x, 0, f), 24, 9)
	_paño(st, Vector3(-x, y, 0), Vector3(x, y, 0), Vector3(-x, y, f + 0.35), Vector3(x, y, f + 0.35), 24, 5)
	for s: float in [-1.0, 1.0]:
		_paño(st, Vector3(s * x, y, 0), Vector3(s * x, y, f + 0.35), Vector3(s * x, 0, 0), Vector3(s * x, 0, f), 7, 9)
	_malla(st.commit(), _red, Vector3.ZERO)
	red_quieta()


func _paño(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, nx: int, ny: int) -> void:
	var celda := 0.19
	var ux := a.distance_to(b) / celda
	var uy := a.distance_to(c) / celda
	for i in nx:
		for j in ny:
			for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var u := (i + q.x) / nx
				var v := (j + q.y) / ny
				var suelto := sin(u * PI) * sin(v * PI)
				st.set_uv(Vector2(u * ux, v * uy))
				st.set_color(Color(clampf(suelto * 1.6, 0, 1), 0, 0))
				st.add_vertex(a.lerp(b, u).lerp(c.lerp(d, u), v))


func red_quieta() -> void:
	if _red:
		_red.set_shader_parameter("fuerza", 0.0)


## `t`: segundos desde que la pelota tocó la red.
func mover_red(golpe: Vector3, t: float) -> void:
	if t < 0.0:
		red_quieta()
		return
	var onda := smoothstep(0.0, 0.07, t) * exp(-t * 2.6) * (0.45 + 0.55 * cos(t * 13.0))
	_red.set_shader_parameter("golpe", golpe)
	_red.set_shader_parameter("empuje", Vector3(signf(golpe.x) * 0.25, 0.12, -1.0) * 0.75)
	_red.set_shader_parameter("fuerza", onda)


func _barrio(azar: RandomNumberGenerator) -> void:
	# Medianeras, casas bajas y árboles atrás del arco.
	var frentes := ["d9785b", "e6c98a", "8fb3a6", "c9d1d9", "b98cb0", "e2a15e", "93a86b"]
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
		var p := Vector3(azar.randf_range(-34, 34), 0, azar.randf_range(-12.5, -10.5))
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


func _tribunas(c1: String, c2: String, publico: float, azar: RandomNumberGenerator) -> void:
	var filas: int = [2, 6, 11, 17][nivel]
	var puestos := []
	var cemento: String = ["8d8a80", "9298a0", "7f8794", "6c7484"][nivel]
	# Fondo y laterales: [centro, giro, largo]
	var lados := [[Vector3(0, 0, -9.5 if nivel else -7.6), 0.0, 62.0 if nivel else 20.0]]
	if nivel > 0:
		lados.append([Vector3(-40, 0, 22), PI / 2, 66.0])
		lados.append([Vector3(40, 0, 22), -PI / 2, 66.0])
		lados.append([Vector3(0, 0, 62), PI, 62.0])
	for l in lados:
		var base := Transform3D(Basis(Vector3.UP, l[1]), l[0])
		for f in filas:
			var alto := 0.7 + f * 0.62
			var b := BoxMesh.new()
			b.size = Vector3(l[2], 0.62, 1.0)
			var n := _malla(b, Figura.material(cemento if f % 2 else Color(cemento).darkened(0.08).to_html(false)), Vector3.ZERO)
			n.transform = base * Transform3D(Basis(), Vector3(0, alto - 0.35, -f * 0.95))
			var x: float = -l[2] / 2 + 0.5
			while x < l[2] / 2 - 0.4:
				if azar.randf() < [0.55, 0.62, 0.74, 0.86][nivel] * publico:
					puestos.append(base * Transform3D(Basis().scaled(Vector3.ONE * azar.randf_range(0.9, 1.1)), Vector3(x + azar.randf_range(-0.15, 0.15), alto + 0.45, -f * 0.95)))
				x += 0.82
		if nivel == 3:
			var techo := _caja(Vector3(l[2], 0.35, 9), "e9edf2", Vector3.ZERO)
			techo.transform = base * Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, filas * 0.62 + 6.0, -filas * 0.95 + 3.5))
			var fondo := _caja(Vector3(l[2], 6.5, 0.4), c1, Vector3.ZERO)
			fondo.transform = base * Transform3D(Basis(), Vector3(0, filas * 0.62 + 2.6, -filas * 0.95 - 0.4))
	var tope := 2600 if sombras else 1300
	if puestos.size() > tope:
		for i in tope:
			puestos[i] = puestos[i * puestos.size() / tope]
		puestos.resize(tope)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var quad := QuadMesh.new()
	quad.size = Vector2(0.72, 1.08)
	mm.mesh = quad
	mm.instance_count = puestos.size()
	var tonos := [Color(c1), Color(c1), Color(c2), Color(c1).lerp(Color.WHITE, 0.3), Color("e9e4d8"), Color("3a4050")]
	for i in puestos.size():
		mm.set_instance_transform(i, puestos[i])
		mm.set_instance_color(i, tonos[azar.randi() % tonos.size()])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	_gente = ShaderMaterial.new()
	_gente.shader = Shader.new()
	_gente.shader.code = GENTE
	_gente.set_shader_parameter("luz", 0.62 if _noche else 0.9)
	mi.material_override = _gente
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_armado.add_child(mi)
	if nivel >= 1:
		for s: float in [-1.0, 1.0]:
			var p := Vector3(s * 35.5, 0, -14)
			var h: float = [0, 15, 20, 27][nivel]
			_tubo(p, p + Vector3(0, h, 0), 0.35, "aab2bd")
			var foco := _caja(Vector3(5.5, 3.2, 0.5), "f7fbff", p + Vector3(0, h, 0), Vector3(0, -s * 0.5, 0))
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color("ffffff") if _noche else Color("c4ccd6")
			foco.material_override = m


func _carteles(c1: String, c2: String) -> void:
	var textos := ["PANADERÍA LA ESPIGA", "GOMERÍA EL TÍO", "RADIO DEL SUR", "FERRETERÍA TITO"] if nivel < 2 else ["CAFÉ MARISMA", "BANCO DEL LAGO", "ZAPAS KUMBRE", "AGUA NIEBLA"]
	for i in 4:
		var x := -18.75 + i * 12.5
		var z := -5.2
		_caja(Vector3(12.2, 0.95, 0.15), c1 if i % 2 else c2, Vector3(x, 0.5, z))
		var l := Label3D.new()
		l.text = textos[i]
		l.font = preload("res://arte/Barlow-Bold.ttf")
		l.font_size = 88
		l.pixel_size = 0.0072
		l.modulate = Figura.contraste(c1 if i % 2 else c2)
		l.outline_size = 0
		l.position = Vector3(x, 0.5, z + 0.09)
		_armado.add_child(l)


func euforia(v: float) -> void:
	_euforia = maxf(_euforia, v)


func _process(dt: float) -> void:
	_euforia = move_toward(_euforia, 0.0, dt * 0.28)
	if _gente:
		_gente.set_shader_parameter("euforia", smoothstep(0.0, 0.6, _euforia))
