class_name Mocion
extends Resource
## Un movimiento capturado: rotaciones por cuadro (cuaterniones en enteros de 16 bits) y el recorrido de la cadera.
## `t` = 0 es el cuadro `cero` (en las patadas, el contacto con la pelota, que está en el origen y sale hacia -Z).

@export var fps := 60.0
@export var cero := 0
@export var datos: PackedByteArray
@export var raiz: PackedVector4Array ## x, z, rumbo, altura

static var _guardadas := {}


static func de(nombre: String) -> Mocion:
	if not _guardadas.has(nombre):
		_guardadas[nombre] = load("res://arte/mocion/%s.res" % nombre)
	return _guardadas[nombre]


func dura() -> float:
	return raiz.size() / fps


func _cuadro(t: float, ciclo: bool) -> Vector3:
	var n := raiz.size()
	var f := t * fps + cero
	if ciclo:
		f = fposmod(f, n)
		# Con un tiempo apenas negativo, fposmod redondea a n justo.
		return Vector3(int(f) % n, (int(f) + 1) % n, f - int(f))
	f = clampf(f, 0.0, n - 1.001)
	return Vector3(int(f), int(f) + 1, f - int(f))


func _q(i: int) -> Quaternion:
	return Quaternion(datos.decode_s16(i), datos.decode_s16(i + 2), datos.decode_s16(i + 4), datos.decode_s16(i + 6)).normalized()


## La pose en el segundo `t`, con las mismas claves que las poses a mano.
func pose(t: float, ciclo := false) -> Dictionary:
	var c := _cuadro(t, ciclo)
	var h := Medidas.HUESOS.size()
	var out := {}
	for i in h:
		out[Medidas.HUESOS[i]] = _q((int(c.x) * h + i) * 8).slerp(_q((int(c.y) * h + i) * 8), c.z)
	out.aire = Vector3(0, lerpf(raiz[int(c.x)].w, raiz[int(c.y)].w, c.z), 0)
	return out


## Dónde está la cadera en el piso (y el rumbo en z) respecto del origen del movimiento.
func lugar(t: float) -> Vector3:
	var c := _cuadro(t, false)
	var r := raiz[int(c.x)].lerp(raiz[int(c.y)], c.z)
	return Vector3(r.x, 0, r.y)
