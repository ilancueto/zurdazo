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

var cuerpo := Node3D.new()
var esqueleto := Skeleton3D.new()
var _mat_cuerpo := ShaderMaterial.new()
var _mat_cara := ShaderMaterial.new()
var _gesto := PackedFloat32Array([0, 0, 0, 0, 0])
var _cara: MeshInstance3D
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
	var m := MeshInstance3D.new()
	m.mesh = load("res://arte/gente/%s.res" % nombre)
	m.material_override = mat
	m.skin = _piel
	esqueleto.add_child(m)
	m.skeleton = NodePath("..")
	if nombre.begins_with("pelo"):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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


static func trotar(fase: float) -> Dictionary:
	return Mocion.de("trotar").pose(fase / TAU * 0.8, true)


static func costado(t: float) -> Dictionary:
	return Mocion.de("costado").pose(t, true)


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
			p.merge({kI = Vector3(0, 0, -0.45), kD = Vector3(0, 0, 0.45), bI = Vector3(2.75, 0, 0.2 + sin(t * 9.0) * 0.15), bD = Vector3(2.75, 0, -0.2 - sin(t * 9.0) * 0.15), aI = Vector3(0.35, 0, 0), aD = Vector3(0.35, 0, 0)}, true)
			return p
		"senala":
			return Mocion.de("senala").pose(minf(t, 3.7))
		"estatua":
			return mezcla(quieto(t), {torso = Vector3(0.12, 0, 0), cabeza = Vector3(0.12, 0, 0), bI = Vector3(-0.35, 0, -0.75), bD = Vector3(-0.35, 0, 0.75),
				aI = Vector3(0.2, 0, 1.75), aD = Vector3(0.2, 0, -1.75), mI = Vector3(0, 0, -0.22), mD = Vector3(0, 0, 0.22)}, e)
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
