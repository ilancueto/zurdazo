class_name Figura
extends Node3D
## Una persona: malla continua con esqueleto, ropa y cara pintadas por shader.
## Las poses son funciones del tiempo. Mira hacia -Z; su derecha es +X. Ángulo X positivo = hacia adelante.

const HUESOS := ["cadera", "torso", "cabeza", "bI", "bD", "aI", "aD", "hI", "hD", "mI", "mD", "pI", "pD", "tI", "tD"]
const PADRES := [-1, 0, 1, 1, 1, 3, 4, 5, 6, 0, 0, 9, 10, 11, 12]
const LUGARES := [Vector3(0, 0.93, 0), Vector3(0, 0.09, 0), Vector3(0, 0.475, 0), Vector3(-0.185, 0.42, 0), Vector3(0.185, 0.42, 0),
	Vector3(0, -0.285, 0), Vector3(0, -0.285, 0), Vector3(0, -0.255, 0), Vector3(0, -0.255, 0), Vector3(-0.095, -0.02, 0), Vector3(0.095, -0.02, 0),
	Vector3(0, -0.42, 0), Vector3(0, -0.42, 0), Vector3(0, -0.41, 0), Vector3(0, -0.41, 0)]
## Pose en la que se modeló la malla (ver herramientas/gente.py).
const MODELADO := {bI = Vector3(0, 0, -0.65), bD = Vector3(0, 0, 0.65), mI = Vector3(0, 0, -0.12), mD = Vector3(0, 0, 0.12)}

const PEINADOS := {
	pelado = "Pelado", rapado = "Al ras", corto = "Corto", jopo = "Jopo", raya = "Raya al costado", rulos = "Rulos", afro = "Afro",
	largo = "Largo", vincha = "Largo con vincha", cresta = "Cresta", rodete = "Rodete", trencitas = "Trencitas",
}
const BARBAS := ["Sin barba", "De dos días", "Bigote", "Candado", "Tupida"]
const CARAS := 5
const CORRE_BOCA := [0.0, 0.004, -0.004, 0.0, 0.008]
const OJOS := ["3a2214", "5a3a1c", "2b1a10", "4f6b3a", "4a7296"]
const GESTOS := {
	normal = [0.0, 0.0, 0.0], foco = [0.0, 0.0, 0.75], grito = [0.5, 1.0, 0.35], sonrisa = [1.0, 0.25, 0.0], bronca = [-1.0, 0.0, 1.0],
	pena = [-0.9, 0.12, -0.7], esfuerzo = [-0.2, 0.5, 0.9],
}

static var _materiales := {}
static var _piel: Skin
static var _codigo := {}

var cuerpo := Node3D.new()
var esqueleto := Skeleton3D.new()
var _mat_cuerpo := ShaderMaterial.new()
var _mat_cara := ShaderMaterial.new()
var _gesto := Vector3.ZERO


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
		barba = [0, 0, 0, 1, 1, 1, 2, 3, 4, 4][azar.randi() % 10], cara = azar.randi() % CARAS,
		ojos = OJOS[azar.randi() % (5 if piel < 2 else 3)], cejas = azar.randf_range(0.8, 1.3), alto = azar.randf_range(0.965, 1.04), ancho = azar.randf_range(0.96, 1.06),
	}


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
		if PADRES[i] >= 0:
			esqueleto.set_bone_parent(i, PADRES[i])
		esqueleto.set_bone_rest(i, Transform3D(Basis(), LUGARES[i]))
		esqueleto.set_bone_pose_position(i, LUGARES[i])
	if not _piel:
		_piel = Skin.new()
		var g: Array[Transform3D] = []
		for i in HUESOS.size():
			var l := Transform3D(Basis.from_euler(MODELADO.get(HUESOS[i], Vector3.ZERO)), LUGARES[i])
			g.append(l if PADRES[i] < 0 else g[PADRES[i]] * l)
			_piel.add_bind(i, g[i].affine_inverse())
	var suf := "_l" if a.get("simple", false) else ""
	var arquero: bool = a.has("guantes")
	var piel := Color(a.get("piel", "dca57d"))
	var pelo := Color(a.get("pelo", "17120f"))
	_mat_cuerpo.shader = _shader("cuerpo")
	var c3: String = a.get("c3", a.c2)
	for par in [["piel", piel], ["c1", Color(a.c1)], ["c2", Color(a.c2)], ["c3", Color(c3)], ["pantalon", Color(a.get("short", a.c2))], ["medias", Color(a.get("medias", a.c1))],
			["bot1", Color(a.get("bot1", "1b1b1f"))], ["bot2", Color(a.get("bot2", "ffffff"))], ["guantes", Color(a.get("guantes", "ffffff"))],
			["dibujo", int(a.get("dibujo", 0))], ["numero", int(a.get("numero", 0))], ["larga", arquero], ["tinta", tinta(a)], ["digitos", preload("res://arte/numeros.png")]]:
		_mat_cuerpo.set_shader_parameter(par[0], par[1])
	_parte(("arquero" if arquero else "jugador") + suf, _mat_cuerpo)
	var peinado: String = a.get("peinado", "corto")
	var barba: int = a.get("barba", 0)
	var cara: int = a.get("cara", 0)
	_mat_cara.shader = _shader("cara")
	for par in [["piel", piel], ["pelo", pelo], ["iris", Color(a.get("ojos", OJOS[0]))], ["cejas", a.get("cejas", 1.0)], ["barba", barba],
			["rapado", {pelado = 0.0, rapado = 0.82}.get(peinado, 1.0)], ["largo", CORRE_BOCA[cara]], ["azar", randf()]]:
		_mat_cara.set_shader_parameter(par[0], par[1])
	_parte("cara%d%s" % [cara, suf], _mat_cara)
	if not peinado in ["pelado", "rapado"]:
		_parte("pelo_%s%s" % ["largo" if peinado == "vincha" else peinado, suf], _mata(pelo))
	if peinado == "vincha":
		_parte("pelo_vincha" + suf, _mata(Color(a.c2 if a.c2 != a.get("pelo", "") else a.c1), 0.0))
	if barba == 4:
		_parte("pelo_barba" + suf, _mata(pelo))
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


static func _mata(tono: Color, mecha := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader("pelo")
	m.set_shader_parameter("tono", tono)
	m.set_shader_parameter("mecha", mecha)
	return m


func _parte(nombre: String, mat: Material) -> void:
	var m := MeshInstance3D.new()
	m.mesh = load("res://arte/gente/%s.res" % nombre)
	m.material_override = mat
	m.skin = _piel
	esqueleto.add_child(m)
	m.skeleton = NodePath("..")


func mirar(hacia: Vector3) -> void:
	var d := hacia - position
	if Vector2(d.x, d.z).length() > 0.05:
		rotation.y = atan2(-d.x, -d.z)


## Gira la cabeza (hasta donde da el cuello) y los ojos hacia un punto del mundo.
func ojear(hacia: Vector3, w := 1.0) -> void:
	var g := esqueleto.global_transform * esqueleto.get_bone_global_pose(1)
	var d := (g.basis.inverse() * (hacia - g * LUGARES[2])).normalized()
	var giro := atan2(-d.x, -d.z)
	var alza := asin(clampf(d.y, -1.0, 1.0))
	var q := Quaternion.from_euler(Vector3(clampf(alza, -0.8, 0.7), clampf(giro, -1.15, 1.15), 0))
	esqueleto.set_bone_pose_rotation(2, esqueleto.get_bone_pose_rotation(2).slerp(q, w * 0.85))
	_mat_cara.set_shader_parameter("mirada", Vector2(clampf(-giro, -1.0, 1.0) * 0.5, clampf(alza, -1.0, 1.0) * 0.5) * w)


func gesto(cual: String, w := 1.0) -> void:
	var g: Array = GESTOS[cual]
	_gesto = _gesto.lerp(Vector3(g[0], g[1], g[2]), w)
	_mat_cara.set_shader_parameter("sonrisa", _gesto.x)
	_mat_cara.set_shader_parameter("boca", _gesto.y)
	_mat_cara.set_shader_parameter("enojo", _gesto.z)


## `libre`: no apoya los pies en el piso (saltos, vuelos).
func poner(p: Dictionary) -> void:
	for i in HUESOS.size():
		esqueleto.set_bone_pose_rotation(i, Quaternion.from_euler(p.get(HUESOS[i], Vector3.ZERO)))
	var baja: Vector3 = p.get("baja", Vector3.ZERO)
	esqueleto.set_bone_pose_position(0, LUGARES[0] + baja)
	cuerpo.rotation = p.get("cuerpo", Vector3.ZERO)
	cuerpo.position = Vector3.ZERO
	if p.has("libre"):
		return
	# El punto más bajo queda justo en el pasto, y ese pie se apoya plano.
	var alturas := []
	for lado in 2:
		var t := esqueleto.get_bone_global_pose(13 + lado)
		alturas.append(t.origin.y - 0.08)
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
		piso = minf(piso, minf((t * Vector3(0, -0.075, -0.13)).y, (t * Vector3(0, -0.075, 0.05)).y))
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
	w = clampf(w, 0.0, 1.0)
	var out := {}
	for k in a:
		out[k] = a[k].lerp(b.get(k, Vector3.ZERO), w)
	for k in b:
		if not a.has(k):
			out[k] = Vector3.ZERO.lerp(b[k], w)
	return out


static func quieto(t: float) -> Dictionary:
	var r := sin(t * 2.2) * 0.03
	var peso := sin(t * 0.55) * 0.05
	return {cadera = Vector3(0, 0, peso * 0.5), torso = Vector3(-0.06 + r * 0.6, 0, -peso * 0.6), cabeza = Vector3(0.05, 0, 0), bI = Vector3(0.12, 0, -0.2 - r), bD = Vector3(0.12, 0, 0.2 + r),
		aI = Vector3(0.38, 0, 0.05), aD = Vector3(0.38, 0, -0.05), mI = Vector3(0.1, 0.12, -0.1 - peso * 0.5), mD = Vector3(0.06, -0.12, 0.1 - peso * 0.5),
		pI = Vector3(-0.2, 0, 0), pD = Vector3(-0.14, 0, 0)}


## Un ciclo cada TAU. La pierna que vuelve va doblada; los brazos, al revés que las piernas.
static func correr(fase: float) -> Dictionary:
	var out := {torso = Vector3(-0.24, sin(fase) * 0.2, 0), cadera = Vector3(-0.05, -sin(fase) * 0.13, sin(fase) * 0.03), cabeza = Vector3(0.2, -sin(fase) * 0.08, 0),
		aire = Vector3(0, 0.05 * absf(sin(fase)), 0)}
	for lado: float in [-1.0, 1.0]:
		var s := "I" if lado < 0.0 else "D"
		var f := fase + (0.0 if lado < 0.0 else PI)
		var adelante := sin(f)
		var vuelve := maxf(0.0, cos(f + 0.35))
		out["m" + s] = Vector3(0.28 + adelante * 0.82, 0, lado * 0.04)
		out["p" + s] = Vector3(-0.28 - vuelve * 1.45 - maxf(0.0, -adelante) * 0.2, 0, 0)
		out["b" + s] = Vector3(-adelante * 0.85 - 0.05, 0, lado * 0.2)
		out["a" + s] = Vector3(1.45 - adelante * 0.25, 0, -lado * 0.25)
	return out


## `t` en segundos, 0 es el contacto. La zurda pega, por algo se llama así. `fuerza` 0..1.
static func patear(t: float, fuerza := 0.7) -> Dictionary:
	var f := lerpf(0.55, 1.12, fuerza)
	var atras := {cadera = Vector3(0.08, 0.3 * f, 0.05), torso = Vector3(0.12 * f, 0.4 * f, 0.16), cabeza = Vector3(-0.25, -0.35, 0), mI = Vector3(-0.95 * f, 0, -0.14), pI = Vector3(-1.75 * f, 0, 0),
		mD = Vector3(0.42, 0, 0.12), pD = Vector3(-0.5, 0, 0), bD = Vector3(0.55 * f, 0, 1.3 * f), aD = Vector3(0.45, 0, 0), bI = Vector3(-0.85 * f, 0, -0.65), aI = Vector3(0.7, 0, 0)}
	var toque := {cadera = Vector3(-0.02, -0.12 * f, 0.1), torso = Vector3(-0.22, -0.1, 0.2), cabeza = Vector3(-0.35, 0.05, 0), mI = Vector3(0.42, 0, -0.1), pI = Vector3(-0.42, 0, 0),
		mD = Vector3(0.05, 0, 0.16), pD = Vector3(-0.32, 0, 0), bD = Vector3(0.1, 0, 1.15 * f), aD = Vector3(0.5, 0, 0), bI = Vector3(0.35 * f, 0, -0.6), aI = Vector3(0.6, 0, 0)}
	var sigue := {cadera = Vector3(0.1, -0.42 * f, 0.08), torso = Vector3(-0.28 * f, -0.32 * f, 0.08), cabeza = Vector3(0.05, 0.4, 0), mI = Vector3(1.45 * f, 0, 0.22), pI = Vector3(-0.28, 0, 0),
		mD = Vector3(-0.18, 0, 0.08), pD = Vector3(-0.16, 0, 0), tD = Vector3(-0.35 * f, 0, 0), bD = Vector3(-0.75 * f, 0, 0.8), aD = Vector3(0.5, 0, 0), bI = Vector3(1.0 * f, 0, -0.55), aI = Vector3(0.6, 0, 0)}
	if t < 0.0:
		return mezcla(atras, toque, smoothstep(-0.11, 0.0, t))
	if t < 0.17:
		return mezcla(toque, sigue, smoothstep(0.0, 0.17, t))
	return mezcla(sigue, quieto(t), smoothstep(0.24, 0.75, t))


static func alerta(t: float) -> Dictionary:
	var r := sin(t * 5.0) * 0.04
	return {baja = Vector3(0, -0.13 + r * 0.6, 0), torso = Vector3(-0.42, 0, 0), cabeza = Vector3(0.3, 0, 0),
		mI = Vector3(0.62, 0, -0.26), mD = Vector3(0.62, 0, 0.26), pI = Vector3(-0.95, 0, 0), pD = Vector3(-0.95, 0, 0),
		bI = Vector3(0.45, 0, -0.75 - r), bD = Vector3(0.45, 0, 0.75 + r), aI = Vector3(0.7, 0, 0), aD = Vector3(0.7, 0, 0)}


static func estirado() -> Dictionary:
	return {bI = Vector3(2.95, 0, 0.1), bD = Vector3(2.95, 0, -0.1), aI = Vector3(0.12, 0, 0), aD = Vector3(0.12, 0, 0),
		mI = Vector3(-0.15, 0, -0.1), mD = Vector3(0.45, 0, 0.1), pI = Vector3(-0.35, 0, 0), pD = Vector3(-0.8, 0, 0), tI = Vector3(-0.7, 0, 0), tD = Vector3(-0.7, 0, 0), torso = Vector3(0.05, 0, 0), libre = Vector3.ONE}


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


static func bajon(t: float) -> Dictionary:
	return mezcla(quieto(t), {torso = Vector3(-0.35, 0, 0), cabeza = Vector3(-0.5, 0, 0), bI = Vector3(2.5, 0, 0.55), bD = Vector3(2.5, 0, -0.55),
		aI = Vector3(1.9, 0, 0.3), aD = Vector3(1.9, 0, -0.3)}, smoothstep(0.0, 0.45, t))


static func festejo(cual: String, t: float) -> Dictionary:
	var e := smoothstep(0.0, 0.3, t)
	match cual:
		"avion":
			var p := correr(t * 11.0)
			p.bI = Vector3(0, 0, -1.5 + sin(t * 4) * 0.25)
			p.bD = Vector3(0, 0, 1.5 + sin(t * 4) * 0.25)
			p.aI = Vector3.ZERO
			p.aD = Vector3.ZERO
			p.cuerpo = Vector3(0, 0, sin(t * 4) * 0.22)
			return p
		"rodillas":
			return mezcla(correr(t * 11.0), {baja = Vector3(0, -0.46, 0), torso = Vector3(0.45, 0, 0), cabeza = Vector3(0.3, 0, 0), mI = Vector3(0.1, 0, -0.18), mD = Vector3(0.1, 0, 0.18),
				pI = Vector3(-1.62, 0, 0), pD = Vector3(-1.62, 0, 0), bI = Vector3(0.5, 0, -2.2), bD = Vector3(0.5, 0, 2.2), aI = Vector3(0.6, 0, 0), aD = Vector3(0.6, 0, 0)}, smoothstep(0.35, 0.6, t))
		"salto":
			var s := absf(sin(t * 4.2))
			return {aire = Vector3(0, s * 0.55, 0), torso = Vector3(0.1, 0.2, 0), bD = Vector3(2.9 * s, 0, 0.1), aD = Vector3(0.5, 0, 0), bI = Vector3(0.4, 0, -0.4), aI = Vector3(1.8, 0, 0),
				mI = Vector3(0.9 * s, 0, 0), pI = Vector3(-1.4 * s, 0, 0), mD = Vector3(-0.2 * s, 0, 0), pD = Vector3(-0.5 * s, 0, 0)}
		"baile":
			var b := sin(t * 7.5)
			return {cadera = Vector3(0, b * 0.45, b * 0.16), torso = Vector3(-0.05, -b * 0.4, -b * 0.16), baja = Vector3(b * 0.08, -0.06 + absf(b) * 0.03, 0),
				bI = Vector3(1.0 + b * 0.5, 0, -0.5), bD = Vector3(1.0 - b * 0.5, 0, 0.5), aI = Vector3(1.5, 0, 0), aD = Vector3(1.5, 0, 0),
				mI = Vector3(0.3 + maxf(0, b) * 0.4, 0, -0.1), mD = Vector3(0.3 + maxf(0, -b) * 0.4, 0, 0.1), pI = Vector3(-0.5 - maxf(0, b) * 0.6, 0, 0), pD = Vector3(-0.5 - maxf(0, -b) * 0.6, 0, 0)}
		"estatua":
			return mezcla(quieto(t), {torso = Vector3(0.12, 0, 0), cabeza = Vector3(0.12, 0, 0), bI = Vector3(-0.35, 0, -0.75), bD = Vector3(-0.35, 0, 0.75),
				aI = Vector3(0.2, 0, 1.75), aD = Vector3(0.2, 0, -1.75), mI = Vector3(0, 0, -0.22), mD = Vector3(0, 0, 0.22)}, e)
	var p := correr(t * 10.0)
	p.bI = Vector3(2.85, 0, -0.35 + sin(t * 9) * 0.12)
	p.bD = Vector3(2.85, 0, 0.35 + sin(t * 9) * 0.12)
	p.aI = Vector3(0.1, 0, 0)
	p.aD = Vector3(0.1, 0, 0)
	p.torso = Vector3(0.1, 0, 0)
	p.cabeza = Vector3(0.15, 0, 0)
	return mezcla(quieto(t), p, e)


static func corre_festejo(cual: String) -> float:
	return {avion = 3.4, rodillas = 3.0, brazos = 2.4}.get(cual, 0.0)


## Arquero: lleva las manos a `mano` cuando u = 1. `cae` 0..1 después de la estirada. Devuelve dónde quedan las manos.
func volar(base: Vector3, mano: Vector3, u: float, cae: float, t: float) -> Vector3:
	var dx := mano.x - base.x
	var lado := signf(dx) if absf(dx) > 0.01 else 1.0
	rotation.y = PI
	if absf(dx) < 0.55 and mano.y < 2.0:
		position = Vector3(lerpf(base.x, mano.x, u), 0, base.z)
		poner(mezcla(alerta(t), embolsa(mano.y), u))
		var junto := smoothstep(0.55, 1.0, u)
		var pecho := Vector3(position.x, clampf(mano.y, 0.75, 1.15), base.z + 0.3)
		var donde := Vector3(mano.x, mano.y, base.z + 0.3).lerp(pecho, smoothstep(0.1, 0.8, cae))
		for s: float in [-1.0, 1.0]:
			alcanzar("hI" if s > 0.0 else "hD", donde + Vector3(s * 0.1, 0, -0.12), junto)
		return donde
	var largo := 2.12
	var alto := clampf(mano.y, 0.2, largo)
	var a := maxf(acos(clampf(alto / largo, 0.0, 1.0)), clampf(absf(dx) / 2.7, 0.0, 1.0) * 1.25)
	var pies := Vector3(mano.x - lado * sin(a) * largo, maxf(0.0, mano.y - cos(a) * largo), base.z)
	var e := u * u * (3.0 - 2.0 * u)
	var piso := Vector3(pies.x + lado * 0.35, 0.16, base.z)
	position = base.lerp(pies, e).lerp(piso, cae * cae)
	# De frente a la cancha (rotado PI), su X local va al revés que la del mundo.
	var giro := lerpf(a * e, PI / 2 * 0.98, cae)
	# Primero carga las piernas, después se estira.
	var carga := mezcla(alerta(t), alerta(t), 0.0)
	carga.baja = Vector3(0, -0.2 * sin(minf(1.0, u * 3.0) * PI), 0)
	var pose := mezcla(carga, estirado(), smoothstep(0.08, 0.7, u))
	pose.cuerpo = Vector3(0, 0, lado * giro)
	if u < 0.12:
		pose.erase("libre")
	poner(pose)
	var manos := position + Vector3(lado * sin(giro) * largo, cos(giro) * largo, 0.12)
	if u > 0.4 and cae < 0.3:
		var w := smoothstep(0.5, 1.0, u) * (1.0 - smoothstep(0.0, 0.3, cae))
		for s: float in [-1.0, 1.0]:
			alcanzar("hI" if s > 0.0 else "hD", mano + Vector3(s * 0.07, 0, 0) - Vector3(lado * sin(giro), cos(giro), 0) * 0.11, w)
	return manos
