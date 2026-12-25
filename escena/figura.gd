class_name Figura
extends Node3D
## Una persona: malla continua con esqueleto, ropa y cara pintadas por shader.
## Las poses son funciones del tiempo. Mira hacia -Z; su derecha es +X. Ángulo X positivo = hacia adelante.

const HUESOS := Medidas.HUESOS
const PADRES := Medidas.PADRES
const LUGARES := Medidas.LUGARES
const TOBILLO := Medidas.TOBILLO

const PEINADOS := {
	pelado = "Pelado", rapado = "Al ras", corto = "Corto", jopo = "Jopo", raya = "Raya al costado", rulos = "Rulos", afro = "Afro",
	largo = "Largo", vincha = "Largo con vincha", cresta = "Cresta", rodete = "Rodete", trencitas = "Trencitas",
}
const BARBAS := ["Sin barba", "De dos días", "Bigote", "Candado", "Tupida"]
const CARAS := 8
const OJOS := ["3a2214", "5a3a1c", "2b1a10", "4f6b3a", "4a7296"]
## Cuánto de cada deformación de la cara: boca, sonrisa, enojo, pena, párpado.
const GESTOS := {
	normal = [0.0, 0.0, 0.0, 0.0, 0.0], foco = [0.0, 0.0, 0.7, 0.0, 0.0], grito = [1.0, 0.75, 0.35, 0.0, 0.1], sonrisa = [0.12, 1.0, 0.0, 0.0, 0.0],
	bronca = [0.35, 0.0, 1.0, 0.35, 0.0], pena = [0.1, 0.0, 0.0, 1.0, 0.15], esfuerzo = [0.45, 0.0, 0.9, 0.1, 0.2],
}

static var _materiales := {}
static var _piel: Skin
static var _codigo := {}
static var _plano: PlaneMesh
## Cuántos puntos de la pantalla puede correrse el contorno al usar un cuerpo con menos detalle. Lo sube main.calidad().
static var tolerancia := 1.6
const NIVELES := [["", 0.0], ["media/", 0.0076], ["lejos/", 0.0154]] ## [carpeta, cuánto se aparta de la original, en metros]

var cuerpo := Node3D.new()
var huella := MeshInstance3D.new()
var esqueleto := Skeleton3D.new()
var _mat_cuerpo := ShaderMaterial.new()
var _mat_cara := ShaderMaterial.new()
var _gesto := PackedFloat32Array([0, 0, 0, 0, 0])
var _cara: MeshInstance3D
var _partes := [] ## [material, [malla por nivel], [nodo por nivel, o null si todavía no hizo falta], proyecta sombra]
var _nivel := 1
var _pestaneo := randf() * 4.0


static func material(hex: String) -> StandardMaterial3D:
	if not _materiales.has(hex):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(hex)
		m.roughness = 0.9
		m.metallic_specular = 0.1
		_materiales[hex] = m
	return _materiales[hex]


static func contraste(hex: String) -> Color:
	return Color("17181c") if Color(hex).get_luminance() > 0.5 else Color("ffffff")


## Una cara cualquiera, siempre la misma para el mismo azar.
static func rostro(azar: RandomNumberGenerator) -> Dictionary:
	var pieles := [0, 0, 1, 1, 1, 2, 2, 3, 4]
	var piel: int = pieles[azar.randi() % pieles.size()]
	var pelos := [0, 0, 0, 1, 1, 2, 3] if piel < 2 else [0, 0, 0, 1]
	var cortes := ["corto", "corto", "corto", "jopo", "jopo", "raya", "raya", "rapado", "rapado", "rulos", "largo", "vincha", "rodete", "cresta", "pelado"]
	if piel > 2:
		cortes = ["rapado", "rapado", "corto", "afro", "trencitas", "trencitas", "rulos", "pelado", "cresta"]
	return {
		piel = Partida.PIELES[piel], pelo = Partida.PELOS[pelos[azar.randi() % pelos.size()]], peinado = cortes[azar.randi() % cortes.size()],
		barba = [0, 0, 0, 1, 1, 1, 2, 3, 4, 4][azar.randi() % 10], cara = ([0, 2, 4, 5, 7] if piel < 2 else ([1, 2, 7, 6] if piel < 3 else [3, 6, 1, 3]))[azar.randi() % 4],
		ojos = OJOS[azar.randi() % (5 if piel < 2 else 3)], cejas = azar.randf_range(0.8, 1.3), alto = azar.randf_range(0.965, 1.04), ancho = azar.randf_range(0.96, 1.06),
	}


func _process(_dt: float) -> void:
	var c := hueso("cadera")
	huella.global_transform = Transform3D(Basis(), Vector3(c.x, 0.02, c.z))
	huella.material_override.set_shader_parameter("alza", maxf(0.0, c.y - 1.05))
	var camara := get_viewport().get_camera_3d()
	if camara:
		detallar(nivel_para(puntos_por_metro(camara, global_position), _nivel))


## Cuántos puntos de la pantalla ocupa un metro puesto ahí.
static func puntos_por_metro(camara: Camera3D, donde: Vector3) -> float:
	var v := camara.get_viewport()
	return v.size.y * v.scaling_3d_scale / (2.0 * maxf(0.3, camara.global_position.distance_to(donde) - 1.0) * tan(deg_to_rad(camara.fov) * 0.5))


## El cuerpo más liviano que no se distingue del original. El que ya tiene puesto lo suelta un poco más tarde, para no ir y venir.
static func nivel_para(puntos: float, ahora: int) -> int:
	for n in range(NIVELES.size() - 1, 0, -1):
		if NIVELES[n][1] * puntos < tolerancia * (1.15 if n <= ahora else 1.0):
			return n
	return 0


func detallar(n: int) -> void:
	if n == _nivel:
		return
	for p in _partes:
		p[2][_nivel].visible = false
		_nodo(p, n).visible = true
		if p[2][_nivel] == _cara:
			_cara = p[2][n]
	_nivel = n
	for i in 5:
		_cara.set_blend_shape_value(i, _gesto[i] if n < 2 else 0.0)


static func _shader(nombre: String) -> Shader:
	if not _codigo.has(nombre):
		_codigo[nombre] = load("res://escena/sombreado/%s.gdshader" % nombre)
	return _codigo[nombre]


## `a`: rostro() más ropa: c1, c2, c3, dibujo, short, medias, numero, bot1, bot2, guantes, simple.
func _init(a: Dictionary) -> void:
	add_child(cuerpo)
	cuerpo.add_child(esqueleto)
	for i in HUESOS.size():
		esqueleto.add_bone(HUESOS[i])
	for i in HUESOS.size():
		if PADRES[i] >= 0:
			esqueleto.set_bone_parent(i, PADRES[i])
		esqueleto.set_bone_rest(i, Transform3D(Basis(), LUGARES[i]))
		esqueleto.set_bone_pose_position(i, LUGARES[i])
	if not _piel:
		_piel = Skin.new()
		for i in HUESOS.size():
			_piel.add_bind(i, Medidas.MODELADO[i].affine_inverse())
	var arquero: bool = a.has("guantes")
	var piel := Color(a.get("piel", "dca57d"))
	var pelo := Color(a.get("pelo", "17120f"))
	_mat_cuerpo.shader = _shader("cuerpo")
	var c3: String = a.get("c3", a.c2)
	for par in [["piel", piel], ["c1", Color(a.c1)], ["c2", Color(a.c2)], ["c3", Color(c3)], ["pantalon", Color(a.get("short", a.c2))], ["medias", Color(a.get("medias", a.c1))],
			["bot1", Color(a.get("bot1", "1b1b1f"))], ["bot2", Color(a.get("bot2", "ffffff"))], ["guantes", Color(a.get("guantes", "ffffff"))],
			["dibujo", int(a.get("dibujo", 0))], ["numero", int(a.get("numero", 0))], ["larga", arquero], ["tinta", tinta(a)], ["digitos", preload("res://arte/numeros.png")]]:
		_mat_cuerpo.set_shader_parameter(par[0], par[1])
	_mat_cuerpo.set_shader_parameter("traje", a.has("traje"))
	if a.get("apellido", "") != "":
		_mat_cuerpo.set_shader_parameter("con_nombre", true)
		_mat_cuerpo.set_shader_parameter("nombre", Letras.de(a.apellido))
	_mat_cuerpo.set_shader_parameter("con_escudo", a.has("escudo"))
	if a.has("escudo"):
		Escudos.vestir(_mat_cuerpo, a.escudo)
		if Escudos.diseno(a.escudo) != 1:
			_mat_cuerpo.set_shader_parameter("esc_diseno", 2) # en la tela no entran las siglas: símbolo grande
	_parte("arquero" if arquero else "jugador", _mat_cuerpo)
	var peinado: String = a.get("peinado", "corto")
	var barba: int = a.get("barba", 0)
	var cara: int = a.get("cara", 0)
	_mat_cara.shader = _shader("cara")
	for par in [["piel", piel], ["pelo", pelo], ["iris", Color(a.get("ojos", OJOS[0]))], ["cejas", a.get("cejas", 1.0)], ["barba", barba],
			["rapado", {pelado = 0.12, rapado = 0.8, cresta = 0.75, trencitas = 0.35}.get(peinado, 0.95)], ["pinta_a", preload("res://arte/cara_a.png")], ["pinta_b", preload("res://arte/cara_b.png")]]:
		_mat_cara.set_shader_parameter(par[0], par[1])
	_cara = _parte("cara%d" % (cara % CARAS), _mat_cara)
	if not peinado in ["pelado", "rapado"]:
		_parte("pelo_" + ("largo" if peinado == "vincha" else peinado), _mata(pelo, peinado))
	if peinado == "vincha":
		_parte("pelo_vincha", _mata(Color(a.c2 if a.c2 != a.get("pelo", "") else a.c1), "vincha"))
	if barba == 4:
		_parte("pelo_barba", _mata(pelo, "barba"))
	if not _plano:
		_plano = PlaneMesh.new()
		_plano.size = Vector2(4, 4)
	var hm := ShaderMaterial.new()
	hm.shader = preload("res://escena/sombreado/huella.gdshader")
	hm.render_priority = -1
	huella.mesh = _plano
	huella.material_override = hm
	huella.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	huella.top_level = true
	add_child(huella)
	cuerpo.scale = Vector3(a.get("ancho", 1.0), a.get("alto", 1.0), a.get("ancho", 1.0))


## Color del número: el que mejor se lee sobre la camiseta.
static func tinta(a: Dictionary) -> Color:
	if a.has("tinta"):
		return Color(a.tinta)
	var c1 := Color(a.c1)
	var c2 := Color(a.c2)
	if int(a.get("dibujo", 0)) in [0, 9]:
		return c2 if absf(c1.get_luminance() - c2.get_luminance()) > 0.3 else contraste(a.c1)
	var medio := (c1.get_luminance() + c2.get_luminance()) * 0.5
	return Color("111318") if medio > 0.5 else Color.WHITE


static func _mata(tono: Color, cual: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader("pelo")
	m.set_shader_parameter("tono", tono)
	m.set_shader_parameter("hebra", {rulos = 230.0, afro = 330.0, trencitas = 900.0, barba = 780.0}.get(cual, 640.0))
	m.set_shader_parameter("rizo", {rulos = 1.0, afro = 0.7}.get(cual, 0.0))
	return m


func _parte(nombre: String, mat: Material) -> MeshInstance3D:
	var p := [mat, NIVELES.map(func(n): return load("res://arte/gente/%s%s.res" % [n[0], nombre])), [null, null, null], not nombre.begins_with("pelo")]
	_partes.append(p)
	return _nodo(p, _nivel)


func _nodo(p: Array, n: int) -> MeshInstance3D:
	if p[2][n]:
		return p[2][n]
	var m := MeshInstance3D.new()
	m.mesh = p[1][n]
	m.material_override = p[0]
	m.skin = _piel
	esqueleto.add_child(m)
	m.skeleton = NodePath("..")
	if not p[3]:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p[2][n] = m
	return m


func mirar(hacia: Vector3) -> void:
	var d := hacia - position
	if Vector2(d.x, d.z).length() > 0.05:
		rotation.y = atan2(-d.x, -d.z)


## Gira la cabeza (hasta donde da el cuello) y los ojos hacia un punto del mundo.
func ojear(hacia: Vector3, w := 1.0) -> void:
	var g := esqueleto.global_transform * esqueleto.get_bone_global_pose(PADRES[2])
	var d := (g.basis.inverse() * (hacia - g * LUGARES[2])).normalized()
	var giro := atan2(-d.x, -d.z)
	var alza := asin(clampf(d.y, -1.0, 1.0))
	var q := Quaternion.from_euler(Vector3(clampf(alza, -0.8, 0.7), clampf(giro, -1.15, 1.15), 0))
	esqueleto.set_bone_pose_rotation(2, esqueleto.get_bone_pose_rotation(2).slerp(q, w * 0.85))
	_mat_cara.set_shader_parameter("mirada", Vector2(clampf(-giro, -1.0, 1.0) * 0.35, clampf(alza, -1.0, 1.0) * 0.25) * w)


func gesto(cual: String, w := 1.0) -> void:
	var g: Array = GESTOS[cual]
	var t := fmod(Time.get_ticks_msec() / 1000.0 + _pestaneo, 3.7)
	var cierra := 1.0 - smoothstep(0.0, 0.07, absf(t - 0.1))
	for i in 5:
		_gesto[i] = lerpf(_gesto[i], g[i], w)
		if _nivel < 2: # de lejos la cara no se distingue
			_cara.set_blend_shape_value(i, maxf(_gesto[i], cierra) if i == 4 else _gesto[i])


static func giro(x: Variant) -> Quaternion:
	return x if x is Quaternion else Quaternion.from_euler(x)


## Las poses a mano hablan de "torso", "cabeza" y brazos; acá se reparten en la columna, el cuello y los hombros,
## para poder mezclarlas con las capturadas, que traen todos los huesos.
static func completa(p: Dictionary) -> Dictionary:
	if p.has("pecho"):
		return p
	var out := p.duplicate()
	for par in [["torso", "pecho", 0.45], ["cabeza", "cuello", 0.6]]:
		var q := giro(p.get(par[0], Vector3.ZERO))
		out[par[0]] = Quaternion.IDENTITY.slerp(q, par[2])
		out[par[1]] = Quaternion.IDENTITY.slerp(q, 1.0 - par[2])
	for lado in ["I", "D"]:
		# Al levantar el brazo, sube también el hombro.
		var b := giro(p.get("b" + lado, Vector3.ZERO))
		var k := Quaternion(Vector3.BACK, smoothstep(-0.5, 1.0, (b * Vector3.DOWN).y) * (-0.55 if lado == "I" else 0.55))
		out["k" + lado] = k
		out["b" + lado] = k.inverse() * b
	return out


## `libre`: no apoya los pies en el piso (saltos, vuelos).
func poner(p: Dictionary) -> void:
	_antes = position
	p = completa(p)
	for i in HUESOS.size():
		esqueleto.set_bone_pose_rotation(i, giro(p.get(HUESOS[i], Vector3.ZERO)))
	var baja: Vector3 = p.get("baja", Vector3.ZERO)
	esqueleto.set_bone_pose_position(0, LUGARES[0] + baja)
	cuerpo.rotation = p.get("cuerpo", Vector3.ZERO)
	cuerpo.position = Vector3.ZERO
	if p.has("libre"):
		if p.has("aire") and p.aire.y > 0.3:
			esqueleto.set_bone_pose_position(0, Vector3(LUGARES[0].x, p.aire.y * 0.985, LUGARES[0].z))
		return
	# El punto más bajo queda justo en el pasto, y ese pie se apoya plano.
	var alturas := []
	for lado in 2:
		var t := esqueleto.get_bone_global_pose(13 + lado)
		alturas.append(t.origin.y - TOBILLO)
	var piso := minf(alturas[0], alturas[1])
	for lado in 2:
		if not p.has(HUESOS[13 + lado]):
			var padre := esqueleto.get_bone_global_pose(11 + lado).basis.orthonormalized()
			var frente := -padre.z
			var plano := Basis(Vector3.UP, atan2(-frente.x, -frente.z))
			var suelto := Quaternion.from_euler(Vector3(-0.35, 0, 0))
			var apoyado := (padre.inverse() * plano).get_rotation_quaternion()
			esqueleto.set_bone_pose_rotation(13 + lado, apoyado.slerp(suelto, smoothstep(0.03, 0.22, alturas[lado] - piso)))
	for lado in 2:
		var t := esqueleto.get_bone_global_pose(13 + lado)
		piso = minf(piso, minf((t * Vector3(0, 0.004 - TOBILLO, -0.15)).y, (t * Vector3(0, 0.004 - TOBILLO, 0.055)).y))
		piso = minf(piso, esqueleto.get_bone_global_pose(11 + lado).origin.y - 0.06)
	esqueleto.set_bone_pose_position(0, LUGARES[0] + Vector3(baja.x, baja.y - piso + maxf(0.0, p.get("aire", Vector3.ZERO).y), baja.z))


## Lleva el pie (o la mano) a un punto del mundo, doblando rodilla o codo. `w`: cuánto.
func alcanzar(que: String, punto: Vector3, w := 1.0) -> void:
	if w <= 0.0:
		return
	var es_pie := que.begins_with("t")
	var lado := que.right(1)
	var i := HUESOS.find(("m" if es_pie else "b") + lado)
	var j := HUESOS.find(("p" if es_pie else "a") + lado)
	var k := HUESOS.find(que)
	var a := esqueleto.get_bone_global_pose(i)
	var b := esqueleto.get_bone_global_pose(j)
	var c := esqueleto.get_bone_global_pose(k)
	var meta := c.origin.lerp(esqueleto.global_transform.affine_inverse() * punto, clampf(w, 0.0, 1.0))
	var l1 := a.origin.distance_to(b.origin)
	var l2 := b.origin.distance_to(c.origin)
	var recta := meta - a.origin
	var d := clampf(recta.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.002)
	var dir := recta.normalized()
	# La rodilla va para adelante; el codo, para atrás y afuera.
	var polo := Vector3(0, 0, -1) if es_pie else Vector3(-0.7 if lado == "I" else 0.7, -0.5, 0.5)
	polo = polo.lerp(b.origin - a.origin.lerp(c.origin, 0.5), 0.5)
	polo = (polo - dir * polo.dot(dir)).normalized()
	var cose := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var medio := a.origin + dir * l1 * cose + polo * l1 * sqrt(1.0 - cose * cose)
	_orientar(i, medio - a.origin)
	b = esqueleto.get_bone_global_pose(j)
	_orientar(j, a.origin + dir * d - b.origin)


## Gira el hueso lo justo para que apunte (su -Y) hacia `dir`, en el espacio del esqueleto.
func _orientar(i: int, dir: Vector3) -> void:
	var g := esqueleto.get_bone_global_pose(i).basis.orthonormalized()
	var q := Quaternion(-g.y, dir.normalized())
	var padre := esqueleto.get_bone_global_pose(PADRES[i]).basis.orthonormalized()
	esqueleto.set_bone_pose_rotation(i, (padre.inverse() * Basis(q) * g).get_rotation_quaternion())


func hueso(nombre: String) -> Vector3:
	return esqueleto.global_transform * esqueleto.get_bone_global_pose(HUESOS.find(nombre)).origin


static func mezcla(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	if w <= 0.0:
		return a
	if w >= 1.0:
		return b
	if a.has("pecho") != b.has("pecho"):
		a = completa(a)
		b = completa(b)
	var out := {}
	for k in a:
		out[k] = _entre(a[k], b.get(k, Vector3.ZERO), w)
	for k in b:
		if not a.has(k):
			out[k] = _entre(Vector3.ZERO, b[k], w)
	return out


static func _entre(a: Variant, b: Variant, w: float) -> Variant:
	if a is Quaternion or b is Quaternion:
		return giro(a).slerp(giro(b), w)
	return a.lerp(b, w)


static func quieto(t: float) -> Dictionary:
	return Mocion.de("quieto2").pose(t, true)


## Un ciclo (dos pasos) cada TAU. A velocidad real, el ciclo dura CICLO segundos y avanza CORRE metros por segundo.
const CICLO := 0.733
const CORRE := 3.6
static func correr(fase: float) -> Dictionary:
	return Mocion.de("correr").pose(fase / TAU * CICLO, true)


# --- Andar ---

## Marchas: [captura, m/s, metros por ciclo]. Todas empiezan con el pie izquierdo adelante, así se mezclan sin perder el paso.
const MARCHAS := [["caminar", 1.4, 1.51], ["trotar", 2.8, 2.25], ["correr", 3.65, 2.66], ["pique", 5.6, 3.1]]


static func marcha(rapidez: float, fase: float) -> Dictionary:
	var i := 0
	while i < MARCHAS.size() - 2 and rapidez > MARCHAS[i + 1][1]:
		i += 1
	var u := clampf((rapidez - MARCHAS[i][1]) / (MARCHAS[i + 1][1] - MARCHAS[i][1]), 0.0, 1.0)
	var a := Mocion.de(MARCHAS[i][0])
	var b := Mocion.de(MARCHAS[i + 1][0])
	return mezcla(a.pose(fase * a.dura(), true), b.pose(fase * b.dura(), true), u)


static func zancada(rapidez: float) -> float:
	for i in MARCHAS.size() - 1:
		if rapidez <= MARCHAS[i + 1][1]:
			return lerpf(MARCHAS[i][2], MARCHAS[i + 1][2], clampf((rapidez - MARCHAS[i][1]) / (MARCHAS[i + 1][1] - MARCHAS[i][1]), 0.0, 1.0))
	return MARCHAS[-1][2] * (1.0 + 0.09 * (rapidez - MARCHAS[-1][1]))


## Paso lateral de arquero o de marca: un pie abre, el otro cierra. `lado` +1 hacia su derecha.
static func arrastre(fase: float, lado: float, fuerza: float) -> Dictionary:
	var out := alerta(0.0)
	var f := fase * TAU
	var abre := maxf(0.0, sin(f)) * 0.5 * fuerza
	var cierra := maxf(0.0, -sin(f)) * 0.42 * fuerza
	var va := "D" if lado > 0.0 else "I"
	var sigue := "I" if lado > 0.0 else "D"
	out["m" + va] = Vector3(0.62 + 0.25 * maxf(0.0, cos(f)) * fuerza, 0, lado * (0.2 + abre))
	out["p" + va] = Vector3(-0.95 - 0.35 * maxf(0.0, cos(f)) * fuerza, 0, 0)
	out["m" + sigue] = Vector3(0.62 + 0.2 * maxf(0.0, -cos(f)) * fuerza, 0, -lado * (0.3 - cierra + abre * 0.7))
	out["p" + sigue] = Vector3(-0.95 - 0.3 * maxf(0.0, -cos(f)) * fuerza, 0, 0)
	out.torso = Vector3(-0.42, 0, -lado * 0.1 * fuerza)
	out.baja = Vector3(0, -0.13 + absf(sin(f)) * 0.03, 0)
	return out


var vel := Vector3.ZERO ## m/s en el mundo, suavizada
var fase := randf()
var _antes := Vector3.INF
var _cadera := 0.0 ## cuánto giran las piernas respecto del pecho


## Después de cambiar de lugar sin caminar (una jugada nueva).
func plantar() -> void:
	_antes = position
	vel = Vector3.ZERO
	_cadera = 0.0


## Pone la pose que corresponde a lo que se movió desde la última vez: la fase sale de los metros recorridos, así los
## pies no patinan. `mira`: hacia dónde quiere tener el pecho. `atento` 0..1: parado en guardia en vez de relajado.
## `sobre`: una pose que se suma encima con peso `w` (estirar la pierna, festejar, lamentarse).
func andar(dt: float, mira: Vector3, atento := 0.0, t := 0.0, sobre := {}, w := 0.0) -> void:
	if _antes == Vector3.INF or position.distance_to(_antes) > 1.2:
		plantar()
		mirar(mira)
	var d := (position - _antes) * Vector3(1, 0, 1)
	_antes = position
	if dt > 0.00001:
		vel = vel.lerp(d / dt, 1.0 - exp(-dt * 16.0))
	var s := vel.length()
	var hacia := mira - position
	var pecho := atan2(-hacia.x, -hacia.z) if Vector2(hacia.x, hacia.z).length() > 0.05 else rotation.y
	var rumbo := atan2(-vel.x, -vel.z) if s > 0.15 else pecho
	# Corriendo de verdad el cuerpo va para donde corre; más despacio, puede ir mirando la jugada.
	var difiere := angle_difference(pecho, rumbo)
	pecho += difiere * smoothstep(2.2, 3.8, s)
	rotation.y = rotate_toward(rotation.y, pecho, dt * lerpf(5.0, 9.0, clampf(s / 4.0, 0.0, 1.0)))
	var gira := angle_difference(rotation.y, rumbo)
	var atras := absf(gira) > (1.9 if _cadera * gira >= 0.0 else 1.6)
	var mueve := smoothstep(0.12, 0.7, s)
	var quiere := clampf(wrapf(gira + PI, -PI, PI) if atras else gira, -1.15, 1.15) * mueve
	_cadera = lerp_angle(_cadera, quiere, 1.0 - exp(-dt * 10.0))
	fase = fposmod(fase + d.length() / zancada(s) * (-1.0 if atras else 1.0), 1.0)
	var parado := mezcla(quieto(t), alerta(t), atento)
	var out := mezcla(parado, marcha(s, fase), mueve)
	if absf(_cadera) > 0.02:
		out = completa(out).duplicate()
		var q := Quaternion(Vector3.UP, _cadera)
		var vuelve := Quaternion(Vector3.UP, -_cadera * 0.42)
		out.cadera = q * giro(out.get("cadera", Vector3.ZERO))
		out.torso = vuelve * giro(out.torso)
		out.pecho = vuelve * giro(out.pecho)
	poner(mezcla(out, sobre, w) if w > 0.0 else out)


# --- Cinta: lo que se ve en cada cuadro, para repetir y rebobinar ---

func foto() -> Array:
	var q: Array[Quaternion] = []
	for i in HUESOS.size():
		q.append(esqueleto.get_bone_pose_rotation(i))
	return [position, rotation.y, cuerpo.rotation, esqueleto.get_bone_pose_position(0), q, _gesto.duplicate()]


func pasar(a: Array, b: Array, u: float) -> void:
	position = a[0].lerp(b[0], u)
	rotation.y = lerp_angle(a[1], b[1], u)
	cuerpo.rotation = a[2].lerp(b[2], u)
	esqueleto.set_bone_pose_position(0, a[3].lerp(b[3], u))
	for i in HUESOS.size():
		esqueleto.set_bone_pose_rotation(i, a[4][i].slerp(b[4][i], u))
	for i in 5:
		_gesto[i] = a[5][i]
		if _nivel < 2:
			_cara.set_blend_shape_value(i, _gesto[i])
	_antes = position


## Qué captura usa cada golpe. `t` en segundos, 0 es el contacto. La zurda pega, por algo se llama así.
static func golpe(que: String, fuerza: float, larga := false) -> Mocion:
	return Mocion.de("penal" if larga else ("pase" if que == "pase" or fuerza < 0.3 else "remate"))


static func patear(t: float, fuerza := 0.7) -> Dictionary:
	return mezcla(golpe("remate", fuerza).pose(t), quieto(t), smoothstep(0.75, 1.15, t))


static func alerta(t: float) -> Dictionary:
	var r := sin(t * 5.0) * 0.04
	return {baja = Vector3(0, -0.13 + r * 0.6, 0), torso = Vector3(-0.42, 0, 0), cabeza = Vector3(0.3, 0, 0),
		mI = Vector3(0.62, 0, -0.26), mD = Vector3(0.62, 0, 0.26), pI = Vector3(-0.95, 0, 0), pD = Vector3(-0.95, 0, 0),
		bI = Vector3(0.45, 0, -0.75 - r), bD = Vector3(0.45, 0, 0.75 + r), aI = Vector3(0.7, 0, 0), aD = Vector3(0.7, 0, 0)}


static func embolsa(alto: float) -> Dictionary:
	# Brazos al frente, a la altura de la pelota.
	var a := clampf((alto - 0.55) * 1.6, 0.35, 2.7)
	var agacha := clampf(1.0 - alto / 0.9, 0.0, 1.0)
	return {bI = Vector3(a, 0, 0.12), bD = Vector3(a, 0, -0.12), aI = Vector3(0.35, 0, 0.25), aD = Vector3(0.35, 0, -0.25),
		torso = Vector3(-0.3 - agacha * 0.75, 0, 0), cabeza = Vector3(0.1 + agacha * 0.5, 0, 0), mI = Vector3(0.4 + agacha * 1.5, 0, -0.2), mD = Vector3(0.4 + agacha * 1.1, 0, 0.2),
		pI = Vector3(-0.6 - agacha * 1.6, 0, 0), pD = Vector3(-0.6 - agacha * 1.75, 0, 0)}


static func barrera(t: float) -> Dictionary:
	return {bI = Vector3(0.45, 0, 0.22), bD = Vector3(0.45, 0, -0.22), aI = Vector3(0.35, 0, 0.5), aD = Vector3(0.35, 0, -0.5),
		mI = Vector3(sin(t * 2.0) * 0.03, 0, -0.03), mD = Vector3(0, 0, 0.03), torso = Vector3(-0.08, 0, 0)}


static func estirar_pierna(w: float) -> Dictionary:
	return mezcla(quieto(0), {torso = Vector3(0.25, 0, 0), mI = Vector3(1.35, 0, 0), pI = Vector3(-0.1, 0, 0), mD = Vector3(-0.35, 0, 0), pD = Vector3(-1.0, 0, 0),
		bI = Vector3(-0.6, 0, -0.9), bD = Vector3(-0.6, 0, 0.9), baja = Vector3(0, -0.35, 0)}, w)


## El que se tiró a barrer y quedó sentado en el pasto.
static func derribado(t: float) -> Dictionary:
	var mira := smoothstep(0.5, 1.1, t)
	return {libre = Vector3.ONE, baja = Vector3(0, -0.83, 0), torso = Vector3(lerpf(0.75, 0.3, mira), 0, 0.1), cabeza = Vector3(lerpf(-0.5, -0.25, mira), 0, 0),
		mI = Vector3(1.5, 0, -0.16), pI = Vector3(-0.12, 0, 0), mD = Vector3(1.75, 0, 0.3), pD = Vector3(-1.5, 0, 0), tI = Vector3(0.1, 0, 0), tD = Vector3(-0.3, 0, 0),
		bI = Vector3(-0.75, 0, -0.45), bD = Vector3(-0.75, 0, 0.45), aI = Vector3(0.1, 0, 0), aD = Vector3(0.1, 0, 0)}


## Brazos con las manos apoyadas en el cuerpo: [brazo, antebrazo, mano] del lado derecho; el izquierdo es su espejo.
const APOYOS := {
	cintura = [Vector3(3.76, -1.29, 2.27), Vector3(1.63, -0.7, 0), Vector3(0.48, 0, 0.44)],
	rodillas = [Vector3(0.3, 1.08, 0.91), Vector3(0.49, 0.48, -0.2), Vector3(-0.15, 0, 0.67)],
	cabeza = [Vector3(2.61, -0.95, -1.42), Vector3(1.73, -1.03, 0.02), Vector3(-0.26, 0, -0.84)],
}


static func apoyadas(donde: String, resto: Dictionary) -> Dictionary:
	for i in 3:
		var v: Vector3 = APOYOS[donde][i]
		resto["bah"[i] + "D"] = v
		resto["bah"[i] + "I"] = Vector3(v.x, -v.y, -v.z)
	return resto


static func bajon(t: float) -> Dictionary:
	return mezcla(quieto(t), apoyadas("cabeza", {torso = Vector3(-0.35, 0, 0), cabeza = Vector3(-0.5, 0, 0)}), smoothstep(0.0, 0.45, t))


## Distintas maneras de comerse un gol, para que no hagan todos lo mismo.
static func lamento(cual: int, t: float) -> Dictionary:
	var w := smoothstep(0.0, 0.6, t)
	match cual % 4:
		1: # manos en la cintura
			return mezcla(quieto(t), apoyadas("cintura", {torso = Vector3(-0.12, 0, 0), cabeza = Vector3(-0.35, 0, 0), mI = Vector3(0, 0, -0.1), mD = Vector3(0, 0, 0.1)}), w)
		2: # doblado, manos en las rodillas
			return mezcla(quieto(t), apoyadas("rodillas", {torso = Vector3(-0.95, 0, 0), cabeza = Vector3(0.2, 0, 0),
				mI = Vector3(0.35, 0, -0.14), mD = Vector3(0.35, 0, 0.14), pI = Vector3(-0.45, 0, 0), pD = Vector3(-0.45, 0, 0)}), w)
		3: # abre los brazos, reclama
			var s := sin(t * 5.0) * 0.12
			return mezcla(quieto(t), {torso = Vector3(0.08, 0, 0), cabeza = Vector3(0.1, 0, 0), bI = Vector3(0.75 + s, 0, -0.55), bD = Vector3(0.75 + s, 0, 0.55), aI = Vector3(0.65, 0.4, 0), aD = Vector3(0.65, -0.4, 0)}, w)
	return bajon(t)


static func festejo(cual: String, t: float) -> Dictionary:
	var e := smoothstep(0.0, 0.3, t)
	match cual:
		"avion":
			var p := correr(t * TAU / CICLO)
			p.kI = Vector3.ZERO
			p.kD = Vector3.ZERO
			p.bI = Vector3(0, 0, -1.5 + sin(t * 4) * 0.25)
			p.bD = Vector3(0, 0, 1.5 + sin(t * 4) * 0.25)
			p.aI = Vector3.ZERO
			p.aD = Vector3.ZERO
			p.cuerpo = Vector3(0, 0, sin(t * 4) * 0.22)
			return p
		"rodillas":
			return mezcla(correr(t * TAU / CICLO), {baja = Vector3(0, -0.46, 0), torso = Vector3(0.45, 0, 0), cabeza = Vector3(0.3, 0, 0), mI = Vector3(0.1, 0, -0.18), mD = Vector3(0.1, 0, 0.18),
				pI = Vector3(-1.62, 0, 0), pD = Vector3(-1.62, 0, 0), bI = Vector3(0.5, 0, -2.2), bD = Vector3(0.5, 0, 2.2), aI = Vector3(0.6, 0, 0), aD = Vector3(0.6, 0, 0)}, smoothstep(0.35, 0.6, t))
		"salto":
			var p := Mocion.de("salto").pose(minf(t, 1.7))
			var puno := smoothstep(0.35, 0.7, t) * (1.0 - smoothstep(1.2, 1.6, t))
			return mezcla(p, mezcla(p, {kD = Vector3(0, 0, 0.4), bD = Vector3(2.7, 0, -0.1), aD = Vector3(0.6, 0, 0), pecho = p.pecho, torso = p.torso, cadera = p.cadera, cuello = p.cuello, cabeza = p.cabeza, aire = p.aire,
				mI = p.mI, mD = p.mD, pI = p.pI, pD = p.pD, tI = p.tI, tD = p.tD, bI = p.bI, aI = p.aI, kI = p.kI}, puno), 1.0)
		"baile":
			return Mocion.de("baile").pose(t * 1.05, true)
		"medialuna":
			var m := Mocion.de("medialuna")
			return m.pose(minf(t, m.dura() - 0.1)).merged({libre = Vector3.ONE})
		"saltitos":
			var p := Mocion.de("saltos").pose(t, true)
			p.merge({kI = Vector3(0, 0, -0.45), kD = Vector3(0, 0, 0.45), bI = Vector3(2.75, 0, -0.7 + sin(t * 9.0) * 0.15), bD = Vector3(2.75, 0, 0.7 - sin(t * 9.0) * 0.15), aI = Vector3(0.35, 0, 0), aD = Vector3(0.35, 0, 0)}, true)
			return p
		"senala":
			return Mocion.de("senala").pose(minf(t, 3.7))
		"estatua":
			return mezcla(quieto(t), apoyadas("cintura", {torso = Vector3(0.12, 0, 0), cabeza = Vector3(0.12, 0, 0), mI = Vector3(0, 0, -0.22), mD = Vector3(0, 0, 0.22)}), e)
	var p := correr(t * TAU / CICLO)
	p.kI = Vector3.ZERO
	p.kD = Vector3.ZERO
	p.bI = Vector3(2.85, 0, -0.35 + sin(t * 9) * 0.12)
	p.bD = Vector3(2.85, 0, 0.35 + sin(t * 9) * 0.12)
	p.aI = Vector3(0.1, 0, 0)
	p.aD = Vector3(0.1, 0, 0)
	return mezcla(quieto(t), p, e)


static func corre_festejo(cual: String) -> float:
	return {avion = CORRE, rodillas = CORRE, brazos = CORRE}.get(cual, 0.0)


# --- Arquero ---

const CUERPO := 2.12 ## de los pies a las manos, todo estirado


## En guardia o yendo de costado con pasos cortos, siempre de frente a la pelota. `resorte` 0..1: el saltito antes del remate.
func guardia(dt: float, mira: Vector3, t: float, resorte := 0.0) -> void:
	if _antes == Vector3.INF or position.distance_to(_antes) > 1.2:
		plantar()
		mirar(mira)
	var d := (position - _antes) * Vector3(1, 0, 1)
	_antes = position
	if dt > 0.00001:
		vel = vel.lerp(d / dt, 1.0 - exp(-dt * 16.0))
	var hacia := mira - position
	rotation.y = rotate_toward(rotation.y, atan2(-hacia.x, -hacia.z), dt * 6.0)
	var suyo := vel.rotated(Vector3.UP, -rotation.y)
	var mueve := smoothstep(0.15, 1.0, absf(suyo.x))
	fase = fposmod(fase + absf(d.rotated(Vector3.UP, -rotation.y).x) / 0.85, 1.0)
	var pose := mezcla(alerta(t), arrastre(fase, signf(suyo.x), mueve), mueve)
	pose.baja = pose.get("baja", Vector3.ZERO) + Vector3(0, -0.1 * resorte, 0)
	for l in ["I", "D"]:
		pose["m" + l] += Vector3(0.22 * resorte, 0, 0)
		pose["p" + l] -= Vector3(0.45 * resorte, 0, 0)
		pose["b" + l] += Vector3(0.25 * resorte, 0, 0)
	poner(pose)


## ¿Se resuelve parado (embolsar, agacharse) o hay que tirarse?
static func de_pie(paso: Vector3, mano: Vector3) -> bool:
	return absf(mano.x - paso.x) < 0.62 and mano.y < 1.95


## Inclinación y lugar de los pies cuando las manos llegan a `mano`: el cuerpo queda en la línea que va del pie de apoyo a la pelota.
static func _estirado_en(paso: Vector3, mano: Vector3) -> Dictionary:
	var dx := mano.x - paso.x
	var lado := signf(dx) if absf(dx) > 0.01 else 1.0
	var a := minf(atan2(absf(dx), maxf(0.05, mano.y)), 1.46)
	var dir := Vector3(lado * sin(a), cos(a), 0)
	var largo := clampf(Vector2(dx, mano.y).length() + 0.12, 1.45, CUERPO)
	var pies := mano - dir * largo
	pies.y = maxf(pies.y, 0.17 * sin(a))
	pies.z = paso.z
	return {lado = lado, a = a, dir = dir, largo = largo, pies = pies, dobla = (CUERPO - largo) / (CUERPO - 1.45)}


## La pose en el aire: la pierna de abajo empuja y queda atrás, la de arriba sube flexionada, los dos brazos van a la pelota.
static func _en_el_aire(lado: float, dobla: float, estira: float) -> Dictionary:
	var ab := "I" if lado > 0.0 else "D" # la de abajo: el arquero mira a la cancha, su izquierda es la derecha del mundo
	var ar := "D" if lado > 0.0 else "I"
	var z := 1.0 if ab == "D" else -1.0
	return {
		"torso": Vector3(-0.05, 0, z * 0.16), "cabeza": Vector3(0.12, 0, z * 0.12),
		"m" + ab: Vector3(-0.12 + dobla * 0.9, 0, z * 0.1), "p" + ab: Vector3(-0.22 - dobla * 1.2, 0, 0),
		"m" + ar: Vector3(0.95 + dobla * 0.5, 0, -z * 0.28), "p" + ar: Vector3(-1.35 - dobla * 0.4, 0, 0),
		"tI": Vector3(-0.6, 0, 0), "tD": Vector3(-0.6, 0, 0),
		"b" + ab: Vector3(lerpf(1.6, 2.8, estira), 0, z * 0.12), "b" + ar: Vector3(lerpf(1.5, 2.6, estira), 0, -z * 0.02),
		"aI": Vector3(lerpf(0.9, 0.12, estira), 0, 0), "aD": Vector3(lerpf(0.9, 0.12, estira), 0, 0), "libre": Vector3.ONE,
	}


## La estirada: `u` 0 cuando empuja, 1 cuando las manos llegan. Carga la pierna, despega y se estira.
func estirada(paso: Vector3, mano: Vector3, u: float, t: float) -> void:
	_antes = position
	rotation.y = rotate_toward(rotation.y, rotation.y + angle_difference(rotation.y, PI), 0.2)
	if de_pie(paso, mano):
		_atajar_parado(paso, mano, u, 0.0, t)
		return
	var e := _estirado_en(paso, mano)
	var lado: float = e.lado
	# Un tercio del tiempo es el empujón, con el pie clavado; después vuela derecho.
	var vuela := smoothstep(0.3, 1.0, u) * 0.45 + clampf((u - 0.3) / 0.7, 0.0, 1.0) * 0.55
	var giro := lerpf(0.0, float(e.a), 0.38 * smoothstep(0.0, 0.4, u) + 0.62 * smoothstep(0.25, 1.0, u))
	position = paso.lerp(e.pies, vuela)
	var carga := alerta(t)
	var c := sin(clampf(u / 0.45, 0.0, 1.0) * PI)
	carga.baja = Vector3(0, -0.13 - 0.16 * c, 0)
	for l in ["I", "D"]:
		carga["m" + l] += Vector3(0.35 * c, 0, 0)
		carga["p" + l] -= Vector3(0.7 * c, 0, 0)
		carga["b" + l] += Vector3(0.7 * smoothstep(0.0, 0.4, u), 0, 0)
	var pose := mezcla(carga, _en_el_aire(lado, e.dobla, smoothstep(0.35, 1.0, u)), smoothstep(0.2, 0.75, u))
	pose.cuerpo = Vector3(0, 0, lado * giro)
	if u < 0.3:
		pose.erase("libre")
	poner(pose)
	_manos_a(mano, smoothstep(0.45, 1.0, u), e.dir)


## Lo que sigue: cae, resbala y queda en el piso; si la agarró, la abraza. `s` segundos después de la pelota.
func caida(paso: Vector3, mano: Vector3, s: float, agarra: bool, t: float) -> void:
	_antes = position
	if de_pie(paso, mano):
		_atajar_parado(paso, mano, 1.0, s, t)
		return
	var e := _estirado_en(paso, mano)
	var lado: float = e.lado
	if e.a < 0.5:
		# Saltó derecho hacia arriba: cae parado y amortigua.
		var baja := sqrt(2.0 * maxf(0.02, e.pies.y) / 9.8)
		var v := clampf(s / baja, 0.0, 1.0)
		position = Vector3(e.pies.x, e.pies.y * (1.0 - v * v), paso.z)
		var amortigua := alerta(t)
		var k := smoothstep(baja, baja + 0.12, s) * (1.0 - smoothstep(baja + 0.12, baja + 0.6, s))
		for l in ["I", "D"]:
			amortigua["m" + l] += Vector3(0.5 * k, 0, 0)
			amortigua["p" + l] -= Vector3(0.9 * k, 0, 0)
		var pose_alta := mezcla(_en_el_aire(lado, e.dobla, 1.0), amortigua, smoothstep(0.1, baja + 0.15, s))
		pose_alta.cuerpo = Vector3(0, 0, lado * float(e.a) * (1.0 - v))
		if v >= 1.0:
			pose_alta.erase("libre")
		poner(pose_alta)
		if agarra:
			_manos_a(Vector3(position.x, 1.15, paso.z + 0.32), smoothstep(0.1, 0.45, s), Vector3.ZERO)
		return
	var alto: float = e.pies.y + 1.0 * cos(e.a)
	var tarda := clampf(sqrt(2.0 * maxf(0.03, alto - 0.18) / 9.8), 0.1, 0.5)
	var c := clampf(s / tarda, 0.0, 1.0)
	var piso := 0.17
	var sigue: float = clampf(absf(e.pies.x - paso.x) * 2.2, 0.35, 2.2)
	var resbala := sigue * (minf(s, tarda) + (1.0 - exp(-maxf(0.0, s - tarda) * 5.0)) / 5.0)
	# Al quedar acostado, el cuerpo se recuesta desde las manos: los pies no viajan.
	position = Vector3(e.pies.x + lado * resbala * 0.55, lerpf(e.pies.y, piso, c * c), paso.z)
	var giro := lerpf(float(e.a), 1.53, c * c)
	var apoya := smoothstep(tarda * 0.6, tarda + 0.3, s)
	var ab := "I" if lado > 0.0 else "D"
	var ar := "D" if lado > 0.0 else "I"
	var z := 1.0 if ab == "D" else -1.0
	var suelo := {
		"torso": Vector3(-0.3, 0, z * -0.05), "cabeza": Vector3(0.25 if agarra else 0.4, 0, -z * 0.35),
		"m" + ab: Vector3(0.35, 0, 0), "p" + ab: Vector3(-0.6, 0, 0), "m" + ar: Vector3(0.95, 0, -z * 0.1), "p" + ar: Vector3(-1.3, 0, 0),
		"tI": Vector3(-0.4, 0, 0), "tD": Vector3(-0.4, 0, 0),
		"b" + ab: Vector3(1.9, 0, z * 0.1), "b" + ar: Vector3(1.35, 0, -z * 0.25), "aI": Vector3(0.9, 0, 0), "aD": Vector3(0.9, 0, 0), "libre": Vector3.ONE,
	}
	var pose := mezcla(_en_el_aire(lado, e.dobla, 1.0), suelo, apoya)
	pose.cuerpo = Vector3(0, 0, lado * giro)
	# Un segundo después se incorpora y queda de rodillas.
	var sube := 0.0 if agarra else smoothstep(1.0, 1.75, s)
	if sube > 0.0:
		var rodillas := {baja = Vector3(0, -0.46, 0), torso = Vector3(-0.35, 0, 0), cabeza = Vector3(-0.35, 0, 0), mI = Vector3(0.25, 0, -0.16), mD = Vector3(0.25, 0, 0.16),
			pI = Vector3(-1.85, 0, 0), pD = Vector3(-1.85, 0, 0), bI = Vector3(0.45, 0, -0.12), bD = Vector3(0.45, 0, 0.12), aI = Vector3(0.35, 0, 0), aD = Vector3(0.35, 0, 0)}
		pose = mezcla(pose, rodillas, sube)
		pose.cuerpo = Vector3(0, 0, lado * giro * (1.0 - sube))
		position.x += lado * 0.75 * sube
		position.y = lerpf(piso, 0.0, sube)
		if sube > 0.55:
			pose.erase("libre")
	poner(pose)
	if agarra:
		var pecho := esqueleto.global_transform * (esqueleto.get_bone_global_pose(PADRES[2]) * Vector3(0, -0.12, -0.34))
		_manos_a(pecho, smoothstep(0.05, 0.35, s), Vector3.ZERO)
	elif s < 0.15:
		_manos_a(mano + Vector3(lado * s * sigue, 0, 0), 1.0 - s / 0.15, e.dir)


func _atajar_parado(paso: Vector3, mano: Vector3, u: float, s: float, t: float) -> void:
	position = Vector3(lerpf(paso.x, mano.x, smoothstep(0.0, 1.0, u)), 0, paso.z)
	poner(mezcla(alerta(t), embolsa(mano.y), smoothstep(0.0, 1.0, u)))
	var pecho := Vector3(position.x, clampf(mano.y, 0.8, 1.2), paso.z + 0.3)
	_manos_a(Vector3(mano.x, mano.y, paso.z + 0.32).lerp(pecho, smoothstep(0.08, 0.5, s)), smoothstep(0.35, 1.0, u), Vector3.ZERO)


## Las dos manos a los costados de `punto`, un poco antes en la dirección del cuerpo.
func _manos_a(punto: Vector3, w: float, dir: Vector3) -> void:
	var cruz := cuerpo.global_transform.basis.x.normalized() * 0.1
	alcanzar("hD", punto + cruz - dir * 0.09, w)
	alcanzar("hI", punto - cruz - dir * 0.09, w)


## Dónde están las manos ahora mismo.
func manos() -> Vector3:
	return (hueso("hI") + hueso("hD")) * 0.5
