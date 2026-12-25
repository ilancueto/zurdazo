class_name Estadio
extends Node3D
## Tribunas, techo, fachada, torres, túnel, bancos y ciudad de un club. Todo sale de su forma, su capacidad y su nombre.
## El perímetro es una lista de puntos {p, n}: `p` sobre el piso y `n` hacia afuera. Cada piso se extruye corriéndose por `n`.

const CENTRO := Vector2(0, 52.5)
const BORDE_X := 41.0
const BORDE_Z := 61.5

## Radio de las esquinas, pisos, inclinación, techo (0 sin techo, 1 algunas tribunas, 2 todo) y fachada (0 columnas, 1 paneles).
const FORMAS := {
	tribunas = {radio = 0.0, sube = 0.5, techo = 1, piel = 0},
	ovalo = {radio = 27.0, aire = 2.0, sube = 0.47, techo = 0, piel = 0},
	cilindro = {radio = 39.0, aire = 7.0, sube = 0.55, techo = 2, piel = 0},
	anillo = {radio = 13.0, sube = 0.55, techo = 2, piel = 1},
	caja = {radio = 5.0, sube = 0.74, techo = 0, piel = 0},
	herradura = {radio = 20.0, sube = 0.5, techo = 0, piel = 0},
	dos = {radio = 0.0, sube = 0.62, techo = 1, piel = 1},
}

var club := {}
var nivel := 3
var noche := false
var completo := true ## con calidad completa
var luz := Color.WHITE
var gente: ShaderMaterial
var gradas: ShaderMaterial
var telas: ShaderMaterial
var led: ShaderMaterial
var tope := 10.0 ## altura de la tribuna más alta
var ancho := 30.0 ## hasta dónde hay figuras sueltas atrás del arco
var azar := RandomNumberGenerator.new()
var _puestos := []
var _banderas := []
var _pantallas: Array[Label3D] = []
var _nombre := []
var _cemento := Color("8f949c")


static func nivel_de(cabe: int) -> int:
	return 0 if cabe < 4 else (1 if cabe < 13 else (2 if cabe < 34 else 3))


static func filas_de(cabe: int) -> int:
	return clampi(roundi(4.0 + pow(cabe, 0.88) * 0.92), 5, 52)


func _init(de: Dictionary, visita: Dictionary, es_noche: bool, luz_gente: Color, calidad: bool, lleno: float) -> void:
	club = de
	noche = es_noche
	luz = luz_gente
	completo = calidad
	nivel = nivel_de(club.get("cabe", 40))
	azar.seed = hash(club.get("estadio", "") + club.get("ciudad", ""))
	_cemento = Color(["6f747c", "7f786a", "777d86", "686c75", "857e70"][azar.randi() % 5])
	_materiales(visita, lleno)
	_tribunas()
	_figuras()
	_alrededores()
	_cancha()


func _materiales(visita: Dictionary, lleno: float) -> void:
	var plancha := preload("res://arte/publico.png")
	gente = ShaderMaterial.new()
	gente.shader = preload("res://escena/sombreado/publico.gdshader")
	gradas = ShaderMaterial.new()
	gradas.shader = preload("res://escena/sombreado/tribuna.gdshader")
	telas = ShaderMaterial.new()
	telas.shader = preload("res://escena/sombreado/bandera.gdshader")
	led = ShaderMaterial.new()
	led.shader = preload("res://escena/sombreado/led.gdshader")
	for m in [gradas, telas, led]:
		m.set_shader_parameter("c1", Color(club.c1))
		m.set_shader_parameter("c2", Color(club.c2))
	for m in [gente, gradas]:
		m.set_shader_parameter("plancha", plancha)
		m.set_shader_parameter("fotos", 1.0 if noche else 0.0)
	for m in [gente, gradas, telas]:
		m.set_shader_parameter("luz", luz)
	led.set_shader_parameter("brillo", 1.0 if noche else 0.8)
	gradas.set_shader_parameter("cemento", _cemento)
	gradas.set_shader_parameter("lleno", lleno)
	ancho = 30.0 if completo else 22.0
	gradas.set_shader_parameter("ancho_sueltas", ancho)
	if not visita.is_empty():
		gradas.set_shader_parameter("v1", Color(visita.c1))
		gradas.set_shader_parameter("v2", Color(visita.c2))
		gradas.set_shader_parameter("visita", Vector4(78, 112, -1, 1))


# --- Perímetros ---

## Lleva un punto adentro de la cancha, a `margen` metros de la primera fila.
func meter(p: Vector3, margen := 1.5) -> Vector3:
	return acotar(club.get("forma", "tribunas"), p, margen)


static func acotar(forma: String, p: Vector3, margen := 1.5) -> Vector3:
	var f: Dictionary = FORMAS[forma]
	var aire: float = f.get("aire", 0.0)
	var x := BORDE_X + aire - margen
	var z := BORDE_Z + aire - margen
	var q := Vector2(clampf(p.x, -x, x), clampf(p.z - CENTRO.y, -z, z))
	var r := maxf(0.0, float(f.radio) - margen)
	var c := Vector2(x - r, z - r)
	if absf(q.x) > c.x and absf(q.y) > c.y:
		var e := Vector2(signf(q.x) * c.x, signf(q.y) * c.y)
		q = e + (q - e).limit_length(r)
	return Vector3(q.x, p.y, q.y + CENTRO.y)


## Rectángulo de esquinas redondeadas, desde el medio de atrás del arco y dando toda la vuelta.
## `aire`: cuánto más lejos va la tribuna, para que las esquinas muy redondas no pisen el córner.
static func _anillo(radio: float, aire := 0.0) -> Array:
	var out := []
	var cx := BORDE_X + aire - radio
	var cz := BORDE_Z + aire - radio
	out.append({p = CENTRO + Vector2(0, -BORDE_Z - aire), n = Vector2(0, -1)})
	for e: Array in [[Vector2(cx, -cz), -PI / 2], [Vector2(cx, cz), 0.0], [Vector2(-cx, cz), PI / 2], [Vector2(-cx, -cz), PI]]:
		var pasos := 1 if radio < 1.0 else (10 if radio > 15.0 else 7)
		for i in pasos + 1:
			var a: float = e[1] + PI / 2 * i / pasos
			var n := Vector2(cos(a), sin(a))
			out.append({p = CENTRO + e[0] + n * radio, n = n})
	out.append(out[0])
	return out


static func _recta(a: Vector2, b: Vector2, n: Vector2) -> Array:
	return [{p = a, n = n}, {p = a.lerp(b, 0.5), n = n}, {p = b, n = n}]


## Los cuatro costados por separado: fondo, derecha, enfrente, izquierda.
static func _costado(i: int, recorte := 0.0) -> Array:
	var x := BORDE_X - 7.0 - recorte
	var z := BORDE_Z - 6.0 - recorte
	match i:
		0: return _recta(CENTRO + Vector2(-x, -BORDE_Z), CENTRO + Vector2(x, -BORDE_Z), Vector2(0, -1))
		1: return _recta(CENTRO + Vector2(BORDE_X, -z), CENTRO + Vector2(BORDE_X, z), Vector2(1, 0))
		2: return _recta(CENTRO + Vector2(x, BORDE_Z), CENTRO + Vector2(-x, BORDE_Z), Vector2(0, 1))
	return _recta(CENTRO + Vector2(-BORDE_X, z), CENTRO + Vector2(-BORDE_X, -z), Vector2(-1, 0))


static func _largos(cam: Array, lejos: float) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0])
	for i in range(1, cam.size()):
		out.append(out[-1] + (cam[i].p + cam[i].n * lejos).distance_to(cam[i - 1].p + cam[i - 1].n * lejos))
	return out


## Una franja entre dos alturas y dos distancias del perímetro. `v0` y `v1` van a UV.y.
func _franja(cam: Array, mat: Material, d0: float, h0: float, d1: float, h1: float, v0 := 0.0, v1 := 1.0, afuera := false, sombra := false, sueltas := 0) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s := _largos(cam, (d0 + d1) * 0.5)
	var semilla := sueltas + azar.randf() * 0.99
	for i in cam.size() - 1:
		for c: Array in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 0], [i + 1, 1], [i, 1]]:
			var x: Dictionary = cam[c[0]]
			var d := d1 if c[1] else d0
			var h := h1 if c[1] else h0
			var q: Vector2 = x.p + x.n * d
			var normal := Vector3(-x.n.x * (h1 - h0), d1 - d0, -x.n.y * (h1 - h0)).normalized()
			if absf(d1 - d0) < 0.001:
				normal = Vector3(x.n.x, 0, x.n.y) * (1.0 if afuera else -1.0)
			st.set_normal(normal)
			st.set_uv(Vector2(s[c[0]], v1 if c[1] else v0))
			st.set_uv2(Vector2(h, semilla))
			st.add_vertex(Vector3(q.x, h, q.y))
	_pone(st.commit(), mat, Transform3D(), sombra)


func _pone(malla: Mesh, mat: Material, tr := Transform3D(), sombra := false) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = malla
	n.material_override = mat
	n.transform = tr
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


static var _planas := {}


## Sin luces: para lo que siempre queda a la sombra.
static func _plana(color: Color) -> Material:
	var k := color.to_html(false)
	if not _planas.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_planas[k] = m
	return _planas[k]


static var _chapas := {}


static func _chapa(color: Color) -> Material:
	var k := color.to_html(false)
	if not _chapas.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 1.0
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_chapas[k] = m
	return _chapas[k]


func _bloque(tam: Vector3, color: Variant, tr: Transform3D) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = tam
	return _pone(b, _chapa(Color(color)), tr)


## Marco apoyado en el perímetro: la z local mira a la cancha.
static func _marco(cam: Array, s: float, atras := 0.0, alto := 0.0) -> Transform3D:
	var l := _largos(cam, 0.0)
	s = clampf(s, 0.0, l[-1] - 0.01)
	var i := 1
	while i < l.size() - 1 and l[i] < s:
		i += 1
	var u := (s - l[i - 1]) / maxf(0.001, l[i] - l[i - 1])
	var p: Vector2 = cam[i - 1].p.lerp(cam[i].p, u)
	var n: Vector2 = cam[i - 1].n.lerp(cam[i].n, u).normalized()
	p += n * atras
	return Transform3D(Basis(Vector3.UP, atan2(-n.x, -n.y)), Vector3(p.x, alto, p.y))


# --- Tribunas ---

func _tribunas() -> void:
	var f: Dictionary = FORMAS[club.get("forma", "tribunas")]
	var filas := filas_de(club.get("cabe", 40))
	var techo: int = f.techo
	match club.get("forma", "tribunas"):
		"tribunas":
			# Cada tribuna es distinta: la platea es la más alta y suele tener techo; las populares quedan abiertas.
			for i in 4:
				var alto: float = [1.0, 1.15, azar.randf_range(0.55, 1.0), azar.randf_range(0.6, 1.0)][i]
				var n := maxi(4, roundi(filas * alto))
				var con := filas >= 14 and (i == 1 or azar.randf() < (0.75 if filas > 24 else 0.3))
				_grada(_costado(i), n, f.sube, con, f.piel, i)
		"dos":
			for i in [1, 3]:
				_grada(_costado(i), roundi(filas * 1.4), f.sube, true, f.piel, i)
			_grada(_costado(0), 9, 0.5, false, 0, 0)
			_roca()
		"caja":
			if filas > 40:
				# Tres bandejas altísimas con techo de vigas y torres en las esquinas.
				_grada(_anillo(f.radio), roundi(filas * 0.9), 0.62, true, 0, 0)
				_torreones()
			else:
				# Tres costados empinados y uno chato, con el edificio de palcos.
				var vuelta := _anillo(f.radio)
				var hasta := 0
				for i in vuelta.size():
					if vuelta[i].p.x < -BORDE_X + 0.5 and vuelta[i].n.x < -0.9:
						hasta = i
						break
				var cierre := vuelta.slice(vuelta.size() - 9)
				_grada(vuelta.slice(0, hasta), roundi(filas * 0.98), f.sube, false, 0, 0)
				_grada(cierre, roundi(filas * 0.98), f.sube, false, 0, 4)
				_palcos()
		"herradura":
			var vuelta := _anillo(f.radio)
			var ini := vuelta.filter(func(x): return x.n.y < 0.4)
			var corte := 0
			for i in vuelta.size():
				if vuelta[i].n.y > 0.4:
					corte = i
					break
			var fin := vuelta.size() - 1
			while vuelta[fin].n.y < 0.4:
				fin -= 1
			_grada(vuelta.slice(0, corte), filas, f.sube, false, 0, 0)
			_grada(vuelta.slice(fin + 1), filas, f.sube, false, 0, 4)
			_grada(_costado(2, 12.0), maxi(4, filas / 3), f.sube, filas > 24, 0, 2)
		_:
			_grada(_anillo(f.radio, f.get("aire", 0.0)), filas, f.sube, techo == 2 and filas >= 9, f.piel, 0)
	var abierta: bool = techo < 2 and not (club.get("forma", "") == "caja" and filas > 40)
	if abierta and nivel > 0:
		_torres()


## Una tribuna de uno, dos o tres pisos, con su muro, cinta de luces, barandas, techo y fachada.
func _grada(cam: Array, filas: int, sube: float, con_techo: bool, piel: int, cual: int) -> void:
	var pisos := 1 if filas < 17 else (2 if filas < 38 else 3)
	var fondo := 0.82
	var d := 0.0
	var h := 1.15
	var mia := gradas
	if con_techo:
		mia = gradas.duplicate()
		mia.set_shader_parameter("sombra", 1.0)
		set_meta("con_techo", get_meta("con_techo", []) + [mia])
	_franja(cam, _chapa(Color(club.c1).darkened(0.2)), -0.1, 0.0, -0.1, h + 0.1)
	_franja(cam, _chapa(Color("d8dce2")), -0.12, h + 0.98, -0.12, h + 1.04)
	for k in pisos:
		var n := filas / pisos + (1 if k < filas % pisos else 0)
		var s := sube * (1.0 + 0.16 * k)
		var sueltas := mini(n, ([14, 8, 0] if completo else [11, 4, 0])[k]) if cual in [0, 4] else 0
		_franja(cam, mia, d, h, d + n * fondo, h + n * s, 0.0, n, false, false, sueltas)
		if sueltas:
			_sentar(cam, d, h, sueltas, fondo, s)
		d += n * fondo
		h += n * s
		if k < pisos - 1:
			# Bandeja: el piso de arriba se adelanta y deja una franja oscura de palcos.
			_franja(cam, _chapa(Color("20242c")), d, h, d, h + 2.6)
			d -= 2.6
			h += 2.6
			_franja(cam, _chapa(_cemento.darkened(0.35)), d, h - 0.1, d + 2.6, h - 0.1)
			_franja(cam, led if nivel == 3 else _chapa(Color(club.c1)), d - 0.05, h - 0.3, d - 0.05, h + 0.75, 0.0, 1.0)
	_franja(cam, _chapa(_cemento.darkened(0.4)), d, h - 0.2, d, h + (5.2 if con_techo else 1.6))
	tope = maxf(tope, h)
	var arriba := h + (5.2 if con_techo else 1.6)
	if con_techo:
		var vuela := minf(d * 0.86, 27.0)
		var chapa := _chapa(Color("dfe4ea") if piel else Color(club.c1).lerp(Color("c9ced6"), 0.72))
		_franja(cam, chapa, d - vuela, arriba + 1.5, d + 0.6, arriba)
		# Por abajo el techo es otra chapa, sin sol.
		_franja(cam, _plana(Color("39414d") if not noche else Color("2a303b")), d - vuela, arriba + 1.3, d + 0.6, arriba - 0.2)
		_franja(cam, led if nivel == 3 else _chapa(Color(club.c1)), d - vuela, arriba + 0.7, d - vuela, arriba + 1.7)
		var largo := _largos(cam, 0.0)[-1]
		var vigas := []
		for i in int(largo / 9.0):
			vigas.append(_marco(cam, 4.5 + i * 9.0, d - vuela * 0.5, arriba + 0.35) * Transform3D(Basis(Vector3.RIGHT, -1.5 / vuela).scaled(Vector3(0.28, 0.7, vuela)), Vector3.ZERO))
		_monton(BoxMesh.new(), _chapa(Color("8d95a1")), vigas, Callable())
		if noche:
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.albedo_color = Color("f4f8ff")
			_franja(cam, m, d - vuela + 0.3, arriba + 0.62, d - vuela + 1.5, arriba + 0.55)
	# Por fuera.
	var f := ShaderMaterial.new()
	f.shader = preload("res://escena/sombreado/fachada.gdshader")
	f.set_shader_parameter("c1", Color(club.c1))
	f.set_shader_parameter("c2", Color(club.c2))
	f.set_shader_parameter("cemento", _cemento)
	f.set_shader_parameter("alto", arriba)
	f.set_shader_parameter("estilo", float(piel))
	f.set_shader_parameter("noche", 1.0 if noche else 0.0)
	_franja(cam, f, d + 0.6, 0.0, d + 0.6, arriba, 0.0, arriba, true)
	# Las puntas de las tribunas sueltas se cierran con un muro.
	if cam[0].p.distance_to(cam[-1].p) > 1.0:
		for x: Dictionary in [cam[0], cam[-1]]:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for v: Array in [[-0.1, 0.0], [-0.1, 2.2], [d + 0.6, 0.0], [-0.1, 2.2], [d + 0.6, 0.0], [d + 0.6, h + 1.4]]:
				var q: Vector2 = x.p + x.n * float(v[0])
				st.set_normal(Vector3(x.n.y, 0, x.n.x))
				st.add_vertex(Vector3(q.x, v[1], q.y))
			_pone(st.commit(), _chapa(_cemento.darkened(0.25)))
	if cual == 0:
		_cartel_y_pantalla(cam, d, h, con_techo)


## Los hinchas de atrás del arco son figuras sueltas: se ven de cerca y saltan.
func _sentar(cam: Array, d: float, h: float, filas: int, fondo: float, sube: float) -> void:
	var largo := _largos(cam, 0.0)[-1]
	var lleno: float = gradas.get_shader_parameter("lleno")
	for f in filas:
		var s := 0.4
		while s < largo - 0.3:
			var tr := _marco_rapido(cam, s, d + (f + 0.45) * fondo)
			if tr.origin.z > 0.0 or absf(tr.origin.x) > ancho:
				s += 0.7
				continue
			var pasillo := absf(fposmod(s + 5.5, 13.0) - 5.5) < 0.62
			if not pasillo and azar.randf() < lleno:
				tr.origin += tr.basis.x * azar.randf_range(-0.1, 0.1) + Vector3(0, h + f * sube + 1.1, 0)
				_puestos.append(Transform3D(tr.basis.scaled(Vector3.ONE * azar.randf_range(0.93, 1.06)), tr.origin))
				# Algunos llevan bandera: la sostienen del palo. En las filas de abajo, así no tapan el nombre.
				if f < filas * 0.62 and azar.randf() < 0.05:
					_banderas.append(Transform3D(tr.basis.scaled(Vector3.ONE * azar.randf_range(0.85, 1.15)), tr.origin + tr.basis.z * 0.12 + Vector3(0, 0.15, 0)))
			s += 0.68


var _tramos := {}


func _marco_rapido(cam: Array, s: float, atras: float) -> Transform3D:
	var k := cam[0].p as Vector2 + cam[-1].p as Vector2 + Vector2(cam.size(), 0)
	if not _tramos.has(k):
		_tramos[k] = _largos(cam, 0.0)
	var l: PackedFloat32Array = _tramos[k]
	var i := clampi(l.bsearch(s), 1, l.size() - 1)
	var u := (s - l[i - 1]) / maxf(0.001, l[i] - l[i - 1])
	var n: Vector2 = cam[i - 1].n.lerp(cam[i].n, u).normalized()
	var p: Vector2 = cam[i - 1].p.lerp(cam[i].p, u) + n * atras
	return Transform3D(Basis(Vector3.UP, atan2(-n.x, -n.y)), Vector3(p.x, 0, p.y))


func _figuras() -> void:
	var tonos := [Color(club.c1), Color(club.c1), Color(club.c1), Color(club.c2), Color(club.c2), Color("e9e4d8"), Color("3a4050"), Color("7a4a3a")]
	var quad := QuadMesh.new()
	quad.size = Vector2(1.5, 2.25)
	_monton(quad, gente, _puestos, func():
		var t: Color = tonos[azar.randi() % tonos.size()]
		return Color(t.r, t.g, t.b, azar.randf()).srgb_to_linear())
	for i in _banderas.size():
		var j := azar.randi_range(i, _banderas.size() - 1)
		var x = _banderas[i]
		_banderas[i] = _banderas[j]
		_banderas[j] = x
	_banderas.resize(mini(_banderas.size(), [3, 10, 20, 32][nivel]))
	_monton(_bandera(), telas, _banderas, func(): return Color(azar.randf(), 0, 0, azar.randf()))


## Palo y paño en una sola malla. El origen es la mano que la sostiene; el palo lleva UV.x negativo.
static func _bandera() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pieza := func(x0: float, x1: float, y0: float, y1: float, u0: float, u1: float) -> void:
		for v: Array in [[x0, y0, u0, 1.0], [x0, y1, u0, 0.0], [x1, y1, u1, 0.0], [x0, y0, u0, 1.0], [x1, y1, u1, 0.0], [x1, y0, u1, 1.0]]:
			st.set_uv(Vector2(v[2], v[3]))
			st.add_vertex(Vector3(v[0], v[1], 0))
	pieza.call(-0.03, 0.03, -0.45, 2.3, -1.0, -1.0)
	for i in 10:
		pieza.call(0.03 + i * 0.15, 0.03 + (i + 1) * 0.15, 1.25, 2.25, i / 10.0, (i + 1) / 10.0)
	return st.commit()


func _monton(malla: Mesh, mat: Material, donde: Array, color: Callable) -> void:
	if donde.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not color.is_null()
	mm.mesh = malla
	mm.instance_count = donde.size()
	for i in donde.size():
		mm.set_instance_transform(i, donde[i])
		if mm.use_colors:
			mm.set_instance_color(i, color.call())
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _letras(texto: String, tam: float, color: Color, tr: Transform3D) -> Label3D:
	var l := Label3D.new()
	l.text = texto
	l.font = preload("res://arte/Anton-Regular.ttf")
	l.font_size = 72
	l.pixel_size = tam / 72.0
	l.modulate = color
	l.shaded = false
	l.outline_size = 0
	l.transform = tr
	add_child(l)
	return l


## El nombre del estadio en lo alto y la pantalla con el resultado.
func _cartel_y_pantalla(cam: Array, d: float, h: float, con_techo: bool) -> void:
	if nivel == 0:
		return
	# Atrás del arco el perímetro puede empezar en el medio (anillos) o en una punta (rectas).
	var medio := 0.0
	var l := _largos(cam, 0.0)
	for i in cam.size():
		if absf(cam[i].p.x) < absf(cam[medio].p.x) and cam[i].p.y < 0.0:
			medio = i
	var s: float = l[int(medio)]
	var fila := Color(club.c1).get_luminance()
	var tinta := Color(club.c2) if absf(Color(club.c2).get_luminance() - fila) > 0.25 else Figura.contraste(club.c1)
	var y := h + (2.4 if con_techo else 1.9)
	var nombre := String(club.get("estadio", "")).to_upper()
	var ancho := nombre.length() * 1.0 + 4.0
	var tr := Transform3D(Basis(), Vector3(0, y, -9.0 - d + 0.25))
	_nombre = [_bloque(Vector3(ancho, 2.7, 0.3), club.c1, tr), null]
	_nombre[1] = _letras(nombre, 2.0, tinta * (0.75 if noche else 1.0), tr * Transform3D(Basis(), Vector3(0, 0, 0.2)))
	if nivel < 2:
		return
	var lado := 1.0 if azar.randf() < 0.5 else -1.0
	var px := lado * minf(23.0, 14.0 + ancho * 0.5)
	var pt := Transform3D(Basis(), Vector3(px, h + (1.0 if con_techo else 4.4), -9.0 - d + 1.0))
	_bloque(Vector3(11.5, 5.4, 0.5), "14171d", pt)
	if not con_techo:
		for q: float in [-3.5, 3.5]:
			_bloque(Vector3(0.4, 4.0, 0.4), "5b626d", pt * Transform3D(Basis(), Vector3(q, -4.0, -0.1)))
	_pantallas.append(_letras("", 2.1, Color("ffe27a"), pt * Transform3D(Basis(), Vector3(0, 0.3, 0.3))))


## Los menús lo esconden para que no se pelee con el título.
func mostrar_nombre(si: bool) -> void:
	for x: Node3D in _nombre:
		x.visible = si


func marcador(texto: String) -> void:
	for l in _pantallas:
		l.text = texto


func _torres() -> void:
	for s: float in [-1.0, 1.0]:
		for z: float in [-17.0, 122.0]:
			var p := Vector3(s * 53.0, 0, z)
			var h := maxf(tope + 12.0, [0, 18, 26, 36][nivel])
			var caño := CylinderMesh.new()
			caño.top_radius = 0.35
			caño.bottom_radius = 0.75
			caño.height = h
			caño.radial_segments = 8
			_pone(caño, _chapa(Color("9aa3af")), Transform3D(Basis(), p + Vector3(0, h / 2, 0)))
			var hacia := Transform3D(Basis(), p + Vector3(0, h, 0)).looking_at(Vector3(0, 0, 52.5 + signf(z - 52.5) * 24.0))
			_bloque(Vector3(8, 4.4, 0.5), "20242c", hacia)
			_foco(hacia * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -0.27)), Vector2(7.4, 3.9))


func _foco(tr: Transform3D, tam: Vector2) -> void:
	var q := QuadMesh.new()
	q.size = tam
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color("ffffff") if noche else Color("a8b2be")
	_pone(q, m, tr)
	if noche:
		var halo := QuadMesh.new()
		halo.size = Vector2(28, 28)
		_pone(halo, Cancha.resplandor(), tr * Transform3D(Basis(), Vector3(0, 0, 0.8)))
		_haz(tr.origin)


## La luz que se ve en el aire, de la torre a la cancha.
func _haz(desde: Vector3) -> void:
	if not completo:
		return
	var hasta := Vector3(desde.x * 0.12, 0, 52.5 + (desde.z - 52.5) * 0.62)
	var c := CylinderMesh.new()
	c.top_radius = 2.2
	c.bottom_radius = 17.0
	c.height = desde.distance_to(hasta)
	c.radial_segments = 24
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	var m := ShaderMaterial.new()
	m.shader = preload("res://escena/sombreado/haz.gdshader")
	_pone(c, m, Transform3D(Basis(Quaternion(Vector3.UP, (desde - hasta).normalized())), (desde + hasta) * 0.5))


## El costado chato con palcos vidriados.
func _palcos() -> void:
	var alto := tope * 0.86
	var x := -BORDE_X - 1.5
	_bloque(Vector3(5.0, alto, 92), Color(club.c1).darkened(0.1), Transform3D(Basis(), Vector3(x - 2.5, alto / 2, 52.5)))
	for i in int(alto / 3.6):
		_bloque(Vector3(0.3, 2.1, 90), "26313f" if not noche else "f2cf86", Transform3D(Basis(), Vector3(x + 0.1, 2.6 + i * 3.6, 52.5)))
		_bloque(Vector3(1.0, 0.35, 91), club.c2, Transform3D(Basis(), Vector3(x + 0.4, 1.2 + i * 3.6, 52.5)))
	for z: float in [6.0, 99.0]:
		_bloque(Vector3(6.5, alto + 4.0, 5.0), club.c2, Transform3D(Basis(), Vector3(x - 2.6, alto / 2 + 2.0, z)))


func _torreones() -> void:
	for s: float in [-1.0, 1.0]:
		for z: float in [-26.0, 131.0]:
			var c := CylinderMesh.new()
			c.top_radius = 5.5
			c.bottom_radius = 5.5
			c.height = tope + 12.0
			c.radial_segments = 20
			_pone(c, _chapa(_cemento), Transform3D(Basis(), Vector3(s * 62, tope / 2 + 6.0, z)))
	for z: float in [-30.0, 135.0]:
		_bloque(Vector3(128, 3.4, 3.0), "a8322c", Transform3D(Basis(), Vector3(0, tope + 13.0, z)))


## Un estadio de dos tribunas contra la piedra del cerro.
func _roca() -> void:
	for i in 34:
		var e := SphereMesh.new()
		e.radius = azar.randf_range(5, 13)
		e.height = e.radius * 1.7
		e.radial_segments = 7
		e.rings = 4
		_pone(e, _chapa(Color("57503f").darkened(azar.randf() * 0.3)), Transform3D(Basis(Vector3.UP, azar.randf() * TAU), Vector3(azar.randf_range(-46, 46), azar.randf_range(0, 12), 122 + azar.randf_range(0, 16))))


# --- Lo que rodea ---

func _alrededores() -> void:
	if nivel == 0:
		return
	var suelo := PlaneMesh.new()
	suelo.size = Vector2(900, 900)
	_pone(suelo, _chapa(Color("3d4240") if not noche else Color("20242a")), Transform3D(Basis(), Vector3(0, -0.12, 52.5)))
	var casas := []
	var arboles := []
	var grande: bool = club.get("cabe", 40) > 24
	var tonos := [Color("8a7860"), Color("7a4c3b"), Color("938f84"), Color("646d77"), Color("82603e"), Color("a19c8e"), Color("596252")]
	var paso := 21.0
	for i in range(-13, 14):
		for j in range(-13, 14):
			var p := Vector3(i * paso + azar.randf_range(-2, 2), 0, 52.5 + j * paso + azar.randf_range(-2, 2))
			var r := Vector2(p.x / 1.0, (p.z - 52.5) / 1.18).length()
			if r < 104.0 or r > 265.0:
				if r > 88.0 and r < 104.0:
					for k in 2:
						arboles.append(Transform3D(Basis().scaled(Vector3.ONE * azar.randf_range(2.2, 3.8)), p + Vector3(azar.randf_range(-8, 8), 3.0, azar.randf_range(-8, 8))))
				continue
			if azar.randf() < 0.13:
				for k in 3:
					arboles.append(Transform3D(Basis().scaled(Vector3.ONE * azar.randf_range(2.4, 4.2)), p + Vector3(azar.randf_range(-7, 7), 3.0, azar.randf_range(-7, 7))))
				continue
			var h := azar.randf_range(4, 10) if not grande or azar.randf() < 0.55 else azar.randf_range(12, 46)
			casas.append(Transform3D(Basis().scaled(Vector3(azar.randf_range(11, 17), h, azar.randf_range(11, 17))), p + Vector3(0, h / 2, 0)))
	var m := ShaderMaterial.new()
	m.shader = preload("res://escena/sombreado/ciudad.gdshader")
	m.set_shader_parameter("noche", 1.0 if noche else 0.0)
	_monton(BoxMesh.new(), m, casas, func():
		var c: Color = tonos[azar.randi() % tonos.size()].darkened(azar.randf() * 0.2)
		return Color(c.r, c.g, c.b, azar.randf()).srgb_to_linear())
	var copa := SphereMesh.new()
	copa.radius = 1.0
	copa.height = 1.7
	copa.radial_segments = 7
	copa.rings = 4
	_monton(copa, _chapa(Color("2f5226") if not noche else Color("1b301c")), arboles, Callable())


## Bancos, túnel y arco de enfrente.
func _cancha() -> void:
	if nivel == 0:
		return
	for s: float in [-1.0, 1.0]:
		var z := 52.5 + s * 11.0
		_bloque(Vector3(1.6, 0.12, 9.0), "cfe3f2", Transform3D(Basis(Vector3.BACK, -0.12), Vector3(38.9, 2.1, z)))
		_bloque(Vector3(0.12, 2.0, 9.0), "9fb4c6", Transform3D(Basis(), Vector3(39.6, 1.05, z)))
		_bloque(Vector3(0.7, 0.45, 8.6), club.c1, Transform3D(Basis(), Vector3(39.1, 0.5, z)))
	# Manga inflable del túnel, con los colores del club.
	for i in 9:
		var t := TorusMesh.new()
		t.inner_radius = 1.45
		t.outer_radius = 2.15
		t.rings = 16
		t.ring_segments = 8
		_pone(t, _chapa(Color(club.c1 if i % 2 else club.c2)), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(41.0 - i * 0.68, 0.7, 52.5)))
	for s: float in [-1.0, 1.0]:
		_bloque(Vector3(0.12, 2.5, 0.12), "fafafa", Transform3D(Basis(), Vector3(s * 3.72, 1.25, 105)))
		_bloque(Vector3(0.05, 0.05, 2.0), "d0d4d8", Transform3D(Basis(), Vector3(s * 3.72, 2.44, 106)))
	_bloque(Vector3(7.56, 0.12, 0.12), "fafafa", Transform3D(Basis(), Vector3(0, 2.5, 105)))
