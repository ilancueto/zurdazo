class_name Figura
extends Node3D
## Jugador articulado hecho con cápsulas. Las poses son funciones del tiempo, sin animaciones guardadas.
## Mira hacia -Z; su derecha es +X. Ángulo X positivo = hacia adelante.

const TORSO_SHADER := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform vec3 c1 : source_color; uniform vec3 c2 : source_color; uniform int dibujo;
varying vec3 l;
void vertex() { l = VERTEX; }
void fragment() {
	float k = 0.0;
	if (dibujo == 1) k = step(0.5, fract(l.x * 9.0 + 0.25));
	else if (dibujo == 2) k = step(abs(l.x + l.y * 0.75), 0.075);
	else if (dibujo == 3) k = step(0.0, l.x);
	else if (dibujo == 4) k = step(0.5, fract(l.y * 6.5));
	ALBEDO = mix(c1, c2, k);
}
"""

static var _materiales := {}
static var _mallas := {}
static var _torso: Shader

var cuerpo := Node3D.new()
var art := {}
var numero: Label3D


static func material(hex: String) -> StandardMaterial3D:
	if not _materiales.has(hex):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(hex)
		m.roughness = 0.9
		m.metallic_specular = 0.1
		_materiales[hex] = m
	return _materiales[hex]


static func _capsula(r: float, h: float) -> CapsuleMesh:
	var k := "%.3f-%.3f" % [r, h]
	if not _mallas.has(k):
		var m := CapsuleMesh.new()
		m.radius = r
		m.height = h
		m.radial_segments = 12
		m.rings = 3
		_mallas[k] = m
	return _mallas[k]


static func contraste(hex: String) -> Color:
	return Color("17181c") if Color(hex).get_luminance() > 0.5 else Color("ffffff")


func _init(a: Dictionary) -> void:
	add_child(cuerpo)
	var piel := material(a.get("piel", "dca57d"))
	var short := material(a.get("short", a.c2))
	var medias := material(a.get("medias", a.c1))
	var manga := material(a.c1)
	var bot := material(a.get("bot1", "1b1b1f"))
	var bot2 := material(a.get("bot2", "ffffff"))
	var cadera := _nodo("cadera", cuerpo, Vector3(0, 0.92, 0))
	_malla(cadera, _capsula(0.165, 0.36), short, Vector3(0, -0.02, 0), Vector3(0, 0, PI / 2))
	var torso := _nodo("torso", cadera, Vector3(0, 0.08, 0))
	if not _torso:
		_torso = Shader.new()
		_torso.code = TORSO_SHADER
	var tela := ShaderMaterial.new()
	tela.shader = _torso
	tela.set_shader_parameter("c1", Color(a.c1))
	tela.set_shader_parameter("c2", Color(a.c2))
	tela.set_shader_parameter("dibujo", int(a.get("dibujo", 0)))
	var pecho := _malla(torso, _capsula(0.19, 0.6), tela, Vector3(0, 0.25, 0))
	pecho.scale = Vector3(1.12, 1, 0.78)
	var cabeza := _nodo("cabeza", torso, Vector3(0, 0.56, 0))
	_malla(cabeza, _capsula(0.06, 0.18), piel, Vector3(0, 0.02, 0))
	_malla(cabeza, _capsula(0.125, 0.29), piel, Vector3(0, 0.19, 0))
	if a.get("pelo", "") != "":
		var pelo := _malla(cabeza, _capsula(0.133, 0.27), material(a.pelo), Vector3(0, 0.228, 0.028))
		pelo.rotation.x = 0.35
	for lado: float in [-1.0, 1.0]:
		var s := "D" if lado > 0 else "I"
		var brazo := _nodo("b" + s, torso, Vector3(lado * 0.235, 0.46, 0))
		_malla(brazo, _capsula(0.062, 0.32), manga, Vector3(0, -0.12, 0))
		var ante := _nodo("a" + s, brazo, Vector3(0, -0.27, 0))
		_malla(ante, _capsula(0.045, 0.3), piel, Vector3(0, -0.12, 0))
		if a.has("guantes"):
			_malla(ante, _capsula(0.075, 0.2), material(a.guantes), Vector3(0, -0.29, 0))
		else:
			_malla(ante, _capsula(0.05, 0.12), piel, Vector3(0, -0.28, 0))
		var muslo := _nodo("m" + s, cadera, Vector3(lado * 0.1, -0.03, 0))
		_malla(muslo, _capsula(0.092, 0.34), short, Vector3(0, -0.12, 0))
		_malla(muslo, _capsula(0.072, 0.3), piel, Vector3(0, -0.29, 0))
		var pierna := _nodo("p" + s, muslo, Vector3(0, -0.42, 0))
		_malla(pierna, _capsula(0.062, 0.42), medias, Vector3(0, -0.2, 0))
		var pie := _malla(pierna, _capsula(0.055, 0.27), bot, Vector3(0, -0.41, -0.06), Vector3(PI / 2, 0, 0))
		pie.scale = Vector3(1, 1, 0.85)
		_malla(pierna, _capsula(0.045, 0.1), bot2, Vector3(0, -0.375, -0.05), Vector3(PI / 2, 0, 0))
	if a.get("numero", 0) > 0:
		numero = Label3D.new()
		numero.text = str(a.numero)
		numero.font = preload("res://arte/Anton-Regular.ttf")
		numero.font_size = 96
		numero.pixel_size = 0.0026
		numero.outline_size = 14
		numero.modulate = contraste(a.c1)
		numero.outline_modulate = Color(a.c1)
		numero.position = Vector3(0, 0.33, 0.165)
		numero.double_sided = false
		torso.add_child(numero)


func _nodo(nombre: String, padre: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	padre.add_child(n)
	art[nombre] = n
	return n


func _malla(padre: Node3D, malla: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.material_override = mat
	m.position = pos
	m.rotation = rot
	padre.add_child(m)
	return m


func mirar(hacia: Vector3) -> void:
	var d := hacia - position
	if Vector2(d.x, d.z).length() > 0.05:
		rotation.y = atan2(-d.x, -d.z)


func poner(p: Dictionary) -> void:
	for k in art:
		art[k].rotation = p.get(k, Vector3.ZERO)
	art.cadera.position = Vector3(0, 0.92, 0) + p.get("baja", Vector3.ZERO)
	cuerpo.rotation = p.get("cuerpo", Vector3.ZERO)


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
	return {torso = Vector3(-0.05 + r, 0, 0), bI = Vector3(0.1, 0, -0.16 - r), bD = Vector3(0.1, 0, 0.16 + r),
		aI = Vector3(0.35, 0, 0), aD = Vector3(0.35, 0, 0), mI = Vector3(0.06, 0, -0.06), mD = Vector3(0.06, 0, 0.06),
		pI = Vector3(-0.12, 0, 0), pD = Vector3(-0.12, 0, 0)}


static func correr(fase: float) -> Dictionary:
	var s := sin(fase)
	var k := cos(fase)
	return {torso = Vector3(-0.2, s * 0.16, 0), cadera = Vector3(-0.06, -s * 0.1, 0), baja = Vector3(0, absf(k) * 0.05 - 0.03, 0),
		mI = Vector3(s * 0.85 + 0.2, 0, 0), mD = Vector3(-s * 0.85 + 0.2, 0, 0),
		pI = Vector3(-0.35 - maxf(0, -k) * 1.25, 0, 0), pD = Vector3(-0.35 - maxf(0, k) * 1.25, 0, 0),
		bI = Vector3(-s * 0.8, 0, -0.12), bD = Vector3(s * 0.8, 0, 0.12), aI = Vector3(1.35, 0, 0), aD = Vector3(1.35, 0, 0)}


## `t` en segundos, 0 es el contacto. La zurda pega, por algo se llama así.
static func patear(t: float) -> Dictionary:
	var atras := {torso = Vector3(0.12, 0.35, 0.12), mI = Vector3(-0.85, 0, -0.12), pI = Vector3(-1.5, 0, 0), mD = Vector3(0.25, 0, 0.05), pD = Vector3(-0.35, 0, 0),
		bD = Vector3(0.5, 0, 1.15), aD = Vector3(0.3, 0, 0), bI = Vector3(-0.7, 0, -0.5), aI = Vector3(0.5, 0, 0), baja = Vector3(0, -0.04, 0)}
	var toque := {torso = Vector3(-0.12, -0.1, 0.14), mI = Vector3(0.45, 0, -0.05), pI = Vector3(-0.15, 0, 0), mD = Vector3(-0.05, 0, 0.05), pD = Vector3(-0.2, 0, 0),
		bD = Vector3(0, 0, 0.9), aD = Vector3(0.4, 0, 0), bI = Vector3(0.3, 0, -0.5), aI = Vector3(0.4, 0, 0), baja = Vector3(0, -0.03, 0)}
	var sigue := {torso = Vector3(-0.22, -0.4, 0.05), mI = Vector3(1.35, 0, 0.18), pI = Vector3(-0.25, 0, 0), mD = Vector3(-0.15, 0, 0), pD = Vector3(-0.1, 0, 0),
		bD = Vector3(-0.6, 0, 0.7), aD = Vector3(0.4, 0, 0), bI = Vector3(0.8, 0, -0.6), aI = Vector3(0.3, 0, 0)}
	if t < 0.0:
		return mezcla(atras, toque, smoothstep(-0.12, 0.0, t))
	if t < 0.2:
		return mezcla(toque, sigue, smoothstep(0.0, 0.2, t))
	return mezcla(sigue, quieto(t), smoothstep(0.25, 0.7, t))


static func alerta(t: float) -> Dictionary:
	var r := sin(t * 5.0) * 0.04
	return {baja = Vector3(0, -0.13 + r * 0.6, 0), torso = Vector3(-0.42, 0, 0), cabeza = Vector3(0.3, 0, 0),
		mI = Vector3(0.62, 0, -0.26), mD = Vector3(0.62, 0, 0.26), pI = Vector3(-0.95, 0, 0), pD = Vector3(-0.95, 0, 0),
		bI = Vector3(0.45, 0, -0.75 - r), bD = Vector3(0.45, 0, 0.75 + r), aI = Vector3(0.7, 0, 0), aD = Vector3(0.7, 0, 0)}


static func estirado() -> Dictionary:
	return {bI = Vector3(2.95, 0, 0.1), bD = Vector3(2.95, 0, -0.1), aI = Vector3(0.12, 0, 0), aD = Vector3(0.12, 0, 0),
		mI = Vector3(-0.15, 0, -0.1), mD = Vector3(0.45, 0, 0.1), pI = Vector3(-0.35, 0, 0), pD = Vector3(-0.8, 0, 0), torso = Vector3(0.05, 0, 0)}


static func embolsa(alto: float) -> Dictionary:
	# Brazos al frente, a la altura de la pelota.
	var a := clampf((alto - 0.55) * 1.6, 0.35, 2.7)
	var agacha := clampf(1.0 - alto / 0.9, 0.0, 1.0)
	return {bI = Vector3(a, 0, 0.12), bD = Vector3(a, 0, -0.12), aI = Vector3(0.35, 0, 0.25), aD = Vector3(0.35, 0, -0.25),
		baja = Vector3(0, -0.42 * agacha, 0), torso = Vector3(-0.35 - agacha * 0.7, 0, 0), mI = Vector3(0.4 + agacha, 0, -0.2), mD = Vector3(0.4 + agacha, 0, 0.2),
		pI = Vector3(-0.6 - agacha * 1.3, 0, 0), pD = Vector3(-0.6 - agacha * 1.3, 0, 0)}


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
			return {baja = Vector3(0, s * 0.55, 0), torso = Vector3(0.1, 0.2, 0), bD = Vector3(2.9 * s, 0, 0.1), aD = Vector3(0.5, 0, 0), bI = Vector3(0.4, 0, -0.4), aI = Vector3(1.8, 0, 0),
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
	return mezcla(quieto(t), p, e)


static func corre_festejo(cual: String) -> float:
	return {avion = 3.4, rodillas = 3.0, brazos = 2.4}.get(cual, 0.0)


## Arquero: pone las manos en `mano` cuando u = 1. `cae` 0..1 después de la estirada. Devuelve dónde quedan las manos.
func volar(base: Vector3, mano: Vector3, u: float, cae: float, t: float) -> Vector3:
	var dx := mano.x - base.x
	var lado := signf(dx) if absf(dx) > 0.01 else 1.0
	rotation.y = PI
	if absf(dx) < 0.55 and mano.y < 1.95:
		position = Vector3(lerpf(base.x, mano.x, u), 0, base.z)
		poner(mezcla(alerta(t), embolsa(mano.y), u))
		return Vector3(position.x, lerpf(1.0, mano.y, u), base.z + 0.42)
	var largo := 2.18
	var alto := clampf(mano.y, 0.2, largo)
	var a := maxf(acos(clampf(alto / largo, 0.0, 1.0)), clampf(absf(dx) / 2.7, 0.0, 1.0) * 1.25)
	var pies := Vector3(mano.x - lado * sin(a) * largo, maxf(0.0, mano.y - cos(a) * largo), base.z)
	var e := u * u * (3.0 - 2.0 * u)
	var piso := Vector3(pies.x + lado * 0.35, 0.13, base.z)
	position = base.lerp(pies, e).lerp(piso, cae * cae)
	# De frente a la cancha (rotado PI), su X local va al revés que la del mundo.
	var giro := lerpf(a * e, PI / 2 * 0.98, cae)
	var pose := mezcla(alerta(t), estirado(), smoothstep(0.0, 0.7, u))
	pose.cuerpo = Vector3(0, 0, lado * giro)
	poner(pose)
	return position + Vector3(lado * sin(giro) * largo, cos(giro) * largo, 0.12)
