class_name Juego
extends Node3D
## Muestra una situación, escucha el trazo y reproduce la acción resuelta.
## Todo lo que se ve durante una acción es función del tiempo `reloj`.

signal aviso(texto: String, tono: String)
signal terminada(resultado: Dictionary)
signal pista(texto: String)

enum {NADA, ESPERA, ACCION, ACOMODA, FESTEJO, REPETICION}

var cancha := Cancha.new()
var camara := Camera3D.new()
var dibujo: DibujoTrazo
var estado := NADA
var pausa := false

var sit := {}
var gente: Array = [] ## los tuyos: {fig, pos}
var rivales: Array = [] ## {fig, pos, salta?}
var arquero: Figura
var base_arquero := Vector3.ZERO
var memoria: Array = []
var pelota := Node3D.new()
var _pelota_malla := MeshInstance3D.new()
var _sombra := MeshInstance3D.new()
var _estela := MultiMeshInstance3D.new()
var dueno := 0
var ultimo_pase := -1
var pases := 0
var azar := RandomNumberGenerator.new()

var reloj := 0.0
var acc := {}
var _avisos: Array = []
var _puntos := PackedVector2Array()
var _desde_ms := 0
var _dibujando := false
var _cam_a := Transform3D()
var _cam_b := Transform3D()
var _fov_a := 45.0
var _fov_b := 45.0
var _angulo_rep := 0
var _mover_a: Array = []
var _t := 0.0
var equipo := {}
var rival := {}
var _rueda := Basis()
var _marcas: Array[MeshInstance3D] = []
var _pelota_antes := Vector3.ZERO


func _init() -> void:
	azar.randomize()
	add_child(cancha)
	add_child(camara)
	add_child(pelota)
	camara.near = 0.1
	camara.far = 260
	var esfera := SphereMesh.new()
	esfera.radius = Vuelo.RADIO
	esfera.height = Vuelo.RADIO * 2
	esfera.radial_segments = 24
	esfera.rings = 12
	_pelota_malla.mesh = esfera
	pelota.add_child(_pelota_malla)
	var disco := PlaneMesh.new()
	disco.size = Vector2(0.42, 0.42)
	_sombra.mesh = disco
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial; render_mode unshaded; uniform float a = 0.5; void fragment(){ ALBEDO = vec3(0.02,0.05,0.02); ALPHA = a * smoothstep(0.5, 0.15, length(UV - 0.5)); }"
	_sombra.material_override = m
	add_child(_sombra)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var bolita := SphereMesh.new()
	bolita.radius = 0.09
	bolita.height = 0.18
	bolita.radial_segments = 8
	bolita.rings = 4
	mm.mesh = bolita
	mm.instance_count = 22
	_estela.multimesh = mm
	var me := StandardMaterial3D.new()
	me.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	me.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	me.vertex_color_use_as_albedo = true
	_estela.material_override = me
	_estela.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_estela.visible = false
	add_child(_estela)


func _marcar() -> void:
	for i in 3:
		if _marcas.size() <= i:
			var aro := TorusMesh.new()
			aro.inner_radius = 0.46
			aro.outer_radius = 0.6
			aro.rings = 24
			aro.ring_segments = 4
			var m := MeshInstance3D.new()
			m.mesh = aro
			m.scale.y = 0.15
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color("d8f34e")
			m.material_override = mat
			add_child(m)
			_marcas.append(m)
	var n := 0
	for i in gente.size():
		if i != dueno and n < 3:
			_marcas[n].position = gente[i].pos + Vector3(0, 0.03, 0)
			_marcas[n].visible = estado == ESPERA
			n += 1
	while n < 3:
		_marcas[n].visible = false
		n += 1


const PELOTA := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform vec3 c1 : source_color; uniform vec3 c2 : source_color;
varying vec3 n;
void vertex() { n = NORMAL; }
void fragment() {
	vec3 q = normalize(n);
	float f = 1.618034, m = 0.0;
	vec3 v[6] = vec3[](vec3(0,1,f), vec3(0,1,-f), vec3(1,f,0), vec3(-1,f,0), vec3(f,0,1), vec3(f,0,-1));
	for (int i = 0; i < 6; i++) m = max(m, abs(dot(q, normalize(v[i]))));
	ALBEDO = mix(c1, c2, smoothstep(0.925, 0.94, m));
}
"""


func vestir(mio: Dictionary, otro: Dictionary) -> void:
	equipo = mio
	rival = otro
	var p: Dictionary = Tienda.COSAS[Partida.d.usa.pelotas]
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = PELOTA
	m.set_shader_parameter("c1", Color(p.c1))
	m.set_shader_parameter("c2", Color(p.c2))
	_pelota_malla.material_override = m


static func ropa_mia(club: Dictionary, jugador := {}) -> Dictionary:
	var b: Dictionary = Tienda.COSAS[Partida.d.usa.botines]
	return {c1 = club.c1, c2 = club.c2, dibujo = club.dibujo, piel = Partida.PIELES[jugador.get("piel", 1)], pelo = Partida.PELOS[jugador.get("pelo", 0)],
		numero = jugador.get("numero", 10), bot1 = b.c1, bot2 = b.c2}


func _otro(club: Dictionary, n: int) -> Dictionary:
	return {c1 = club.c1, c2 = club.c2, dibujo = club.dibujo, piel = Partida.PIELES[azar.randi() % 5], pelo = Partida.PELOS[azar.randi() % 5], numero = n}


## Si las dos camisetas se parecen, el rival usa la alternativa.
static func alternativa(mio: Dictionary, otro: Dictionary) -> Dictionary:
	var a := Color(mio.c1)
	var b := Color(otro.c1)
	if Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length() > 0.45:
		return otro
	var out := otro.duplicate()
	var c := Color(otro.c2)
	if Vector3(a.r - c.r, a.g - c.g, a.b - c.b).length() > 0.45:
		out.c1 = otro.c2
		out.c2 = otro.c1
	else:
		out.c1 = "f4f4f0" if a.get_luminance() < 0.5 else "20222a"
		out.c2 = otro.c1
	return out


func limpiar() -> void:
	for g in gente + rivales:
		g.fig.queue_free()
	gente.clear()
	rivales.clear()
	if arquero:
		arquero.queue_free()
		arquero = null


func preparar(s: Dictionary) -> void:
	limpiar()
	sit = s
	dueno = 0
	ultimo_pase = -1
	pases = 0
	cancha.red_quieta()
	pelota.position = s.pelota
	_pelota_antes = s.pelota
	var yo := Figura.new(equipo)
	add_child(yo)
	gente.append({fig = yo, pos = Vector3.ZERO})
	for i in s.amigos.size():
		var f := Figura.new(_otro(equipo, [7, 9, 11, 8][i]))
		add_child(f)
		gente.append({fig = f, pos = s.amigos[i]})
	for i in s.rivales.size():
		var f := Figura.new(_otro(rival, 2 + i))
		add_child(f)
		var r: Dictionary = s.rivales[i]
		r.fig = f
		rivales.append(r)
	arquero = Figura.new({c1 = "f2b705" if Color(rival.c1).get_luminance() < 0.55 else "2a9d5c", c2 = "20222a", medias = "20222a", piel = Partida.PIELES[azar.randi() % 5], pelo = Partida.PELOS[azar.randi() % 5], guantes = "f4f4f0", numero = 1})
	add_child(arquero)
	base_arquero = Arquero.lugar(s.pelota, s.sale)
	_ubicar_dueno()
	for g in gente + rivales:
		g.fig.visible = true
	_a_camara(_camara_juego(), _fov())
	_esperar()
	_dibujar_quietos()


func _esperar() -> void:
	estado = ESPERA
	_estela.visible = false
	_dibujando = false
	_puntos.clear()
	match sit.tipo:
		"jugada", "mano":
			pista.emit("Dibujá hacia el arco, un compañero o un espacio libre" if sit.tipo == "jugada" else "Mano a mano: definí")
		"libre":
			pista.emit("Tiro libre: dibujá la comba")
		"penal":
			pista.emit("Penal: elegí el palo")
		_:
			pista.emit("Dibujá el tiro desde la pelota")


func _atras() -> Vector3:
	var p := pelota.position
	return Vector3(p.x, 0, p.z).normalized() if p.length() > 0.5 else Vector3.BACK


func _ubicar_dueno() -> void:
	var a := _atras()
	var der := Vector3(a.z, 0, -a.x)
	gente[dueno].pos = Vector3(pelota.position.x, 0, pelota.position.z) + a * 0.7 + der * 0.42


# --- Cámara ---

func _vertical() -> bool:
	var v := get_viewport().get_visible_rect().size
	return v.y > v.x


func _camara_juego() -> Transform3D:
	var a := _atras()
	var lejos := 6.2 if _vertical() else 8.2
	var ojo := pelota.position + a * lejos + Vector3(0, 3.7 if _vertical() else 3.0, 0)
	# En vertical el arco va arriba y la pelota abajo: deja lugar para dibujar.
	var mira := Vector3(pelota.position.x * 0.12, -0.4 if _vertical() else 0.9, 0)
	var tr := Transform3D(Basis(), ojo).looking_at(mira)
	return tr.rotated_local(Vector3.RIGHT, -0.085) if _vertical() else tr


func _fov() -> float:
	var ancho: float = {mano = 44.0, penal = 42.0}.get(sit.get("tipo", ""), 0.0)
	if sit.get("tipo", "") == "jugada":
		# Lo más cerrado posible sin dejar afuera el arco ni a un compañero.
		var inv := _camara_juego().affine_inverse()
		ancho = 30.0
		for p: Vector3 in gente.map(func(g): return g.pos) + [Vector3(-3.7, 0, 0), Vector3(3.7, 0, 0)]:
			var l := inv * p
			if l.z < -1.0:
				ancho = maxf(ancho, rad_to_deg(2.0 * atan((absf(l.x) + 0.7) / -l.z)))
		ancho = minf(ancho, 58.0)
	if ancho == 0.0:
		ancho = clampf(rad_to_deg(2.0 * atan(6.0 / (pelota.position.length() + 5.0))), 30.0, 46.0)
	return ancho if _vertical() else 38.0


func _a_camara(tr: Transform3D, fov: float) -> void:
	camara.keep_aspect = Camera3D.KEEP_WIDTH if _vertical() else Camera3D.KEEP_HEIGHT
	camara.transform = tr
	camara.fov = fov
	_cam_a = tr
	_fov_a = fov


# --- Trazo ---

func _unhandled_input(e: InputEvent) -> void:
	if pausa:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			if estado == ESPERA:
				if e.position.distance_to(camara.unproject_position(pelota.position)) < 120.0:
					_dibujando = true
					_puntos = PackedVector2Array([e.position])
					_desde_ms = Time.get_ticks_msec()
			elif estado == FESTEJO or estado == REPETICION:
				_saltear()
		elif _dibujando:
			_dibujando = false
			_puntos.append(e.position)
			_soltar()
	elif e is InputEventMouseMotion and _dibujando:
		if e.position.distance_to(_puntos[-1]) > 3.0:
			_puntos.append(e.position)
			_previa()


func _alto() -> float:
	return get_viewport().get_visible_rect().size.y


func _leer() -> Dictionary:
	return Trazo.leer(_puntos, (Time.get_ticks_msec() - _desde_ms) / 1000.0, _alto())


## Qué quiso hacer el trazo que termina en `fin`.
func clasificar(fin: Vector2) -> Dictionary:
	if sit.tipo == "jugada":
		var mejor := -1
		var menor := 62.0
		for i in gente.size():
			if i == dueno or camara.is_position_behind(gente[i].pos):
				continue
			var a := camara.unproject_position(gente[i].pos)
			var b := camara.unproject_position(gente[i].pos + Vector3(0, 1.8, 0))
			var dist := Geometry2D.get_closest_point_to_segment(fin, a, b).distance_to(fin)
			if dist < menor:
				menor = dist
				mejor = i
		if mejor >= 0:
			return {que = "pase", a = mejor, destino = gente[mejor].pos}
	var o := camara.project_ray_origin(fin)
	var dir := camara.project_ray_normal(fin)
	if dir.y < -0.001:
		var g := o + dir * (-o.y / dir.y)
		if sit.tipo in ["jugada", "mano"] and g.z > 3.0:
			var d := g.distance_to(Vector3(pelota.position.x, 0, pelota.position.z))
			var tope := Jugada.alcance_conduccion(Partida.atributos())
			if d < tope + 2.5 and g.z < pelota.position.z + 1.0 and pases < 5:
				var p := Vector3(pelota.position.x, 0, pelota.position.z)
				return {que = "conducir", destino = p + (g - p).limit_length(tope)}
		if g.z > 0.0:
			# Rasante: sigue esa dirección hasta la línea.
			var p := pelota.position
			var h := g - p
			if h.z < -0.5:
				return {que = "remate", destino = Vector3(clampf(p.x + h.x * p.z / -h.z, -14, 14), 0.16, 0)}
			return {que = "nada"}
	if dir.z > -0.01:
		return {que = "nada"}
	var q := o + dir * (-o.z / dir.z)
	return {que = "remate", destino = Vector3(clampf(q.x, -14, 14), clampf(q.y, 0.16, 8.0), 0)}


func _previa() -> void:
	var trazo := _leer()
	var que := clasificar(_puntos[-1])
	var guia := PackedVector2Array()
	if que.que == "remate" and Partida.mejora("m_ojo") and trazo.valido:
		var at := Partida.atributos()
		var giro := Vector3(0, trazo.curva * lerpf(38.0, 92.0, at.efecto / 99.0), 0)
		var t: float = pelota.position.distance_to(que.destino) / Jugada.velocidad_tiro(trazo.potencia, at) * 1.08
		var p := pelota.position
		var v := Vuelo.apuntar(p, que.destino, giro, t)
		for i in int(t / Vuelo.PASO):
			var s := Vuelo.paso(p, v, giro)
			p = s[0]
			v = s[1]
			if i % 6 == 0:
				guia.append(camara.unproject_position(p))
	if dibujo:
		dibujo.mostrar(_puntos, que.que, trazo, guia)


func _soltar() -> void:
	var trazo := _leer()
	var que := clasificar(_puntos[-1])
	if dibujo:
		dibujo.soltar()
	if not trazo.valido or que.que == "nada":
		pista.emit("Muy corto: empezá en la pelota y seguí hasta el destino")
		return
	jugar(que, trazo)


func jugar(que: Dictionary, trazo: Dictionary) -> void:
	pista.emit("")
	var at := Partida.atributos()
	match que.que:
		"remate":
			var datos: Dictionary = sit.arquero.duplicate()
			datos.memoria = memoria
			acc = Jugada.remate(pelota.position, que.destino, trazo, at, datos, base_arquero, rivales, azar)
			if acc.t_mano < 50.0:
				memoria.append(acc.cruce)
		"pase":
			acc = Jugada.pase(pelota.position, que.destino + _atras_de(que.destino) * -0.45, trazo, at, rivales, lerpf(0.42, 0.2, sit.dificultad))
			acc.a = que.a
		"conducir":
			acc = Jugada.conducir(pelota.position, que.destino, at, rivales)
	acc.que = que.que
	acc.desde = pelota.position
	acc.pateador = gente[dueno].pos
	acc.arranque = {remate = Jugada.IMPULSO, pase = 0.22, conducir = 0.0}[que.que]
	reloj = 0.0
	estado = ACCION
	_avisos = _armar_avisos()
	_cam_a = camara.transform
	_fov_a = camara.fov


func _atras_de(p: Vector3) -> Vector3:
	return (p - Vector3(pelota.position.x, 0, pelota.position.z)).normalized()


func _armar_avisos() -> Array:
	var i: float = acc.arranque
	if acc.que != "remate":
		var out := [] if acc.que == "conducir" else [[i, "pase", 1.0]]
		if acc.corta >= 0:
			out.append([i + acc.t_final, "uh", 1.1])
		return out
	var out := [[i, "patada", lerpf(1.15, 0.92, clampf(acc.camino[0].distance_to(acc.camino[mini(10, acc.camino.size() - 1)]) / 3.0, 0, 1))]]
	if acc.palo >= 0.0:
		out.append([i + acc.palo, "palo", 1.0])
	if acc.atajo:
		out.append([i + acc.t_final, "guantes", 1.0])
		out.append([i + acc.t_final + 0.08, "uh", 1.0])
	if acc.bloqueo >= 0:
		out.append([i + acc.t_bloqueo, "pase", 0.8])
	if acc.resultado == "gol":
		out.append([i + acc.t_final + 0.03, "gol", 1.0])
	elif acc.resultado in ["afuera", "palo"]:
		out.append([i + acc.t_final, "uh", 0.95])
	if acc.red >= 0.0:
		out.append([i + acc.red, "red", 1.0])
	return out


# --- Reproducción ---

func _process(dt: float) -> void:
	_t += dt
	dt = minf(dt, 0.1)
	if pausa or estado == NADA:
		if estado == NADA:
			for m in _marcas:
				m.visible = false
		return
	_marcar()
	match estado:
		ESPERA:
			_dibujar_quietos()
		ACCION:
			reloj += dt
			_ver(reloj)
			_camara_accion()
			while _avisos.size() and _avisos[0][0] <= reloj:
				var a: Array = _avisos.pop_front()
				Sonido.toca(a[1], a[2])
				if a[1] == "gol":
					cancha.euforia(1.4)
					_anunciar()
			if reloj >= acc.arranque + acc.t_final:
				if not acc.get("dicho", false) and acc.get("resultado") != "gol":
					_anunciar()
				_cerrar_accion()
		ACOMODA:
			reloj += dt
			_acomodar(clampf(reloj / 0.7, 0.0, 1.0))
		FESTEJO:
			reloj += dt
			_ver(acc.arranque + acc.t_final + 1.0 + reloj)
			_festejar(reloj)
			if reloj > 2.6:
				_despues_del_festejo()
		REPETICION:
			reloj += dt * 0.42
			_ver(reloj)
			_camara_repeticion()
			if _avisos.size() and _avisos[0][0] <= reloj:
				var a: Array = _avisos.pop_front()
				if a[1] in ["patada", "red", "palo"]:
					Sonido.toca(a[1], 0.6)
			if reloj > acc.arranque + acc.t_final + 0.75:
				_fin()


func _anunciar() -> void:
	acc.dicho = true
	var texto: String = {gol = "¡GOL!", atajada = "ATAJADA", palo = "¡PALO!", afuera = "AFUERA", bloqueado = "BLOQUEADO", cortado = "CORTADO", robada = "TE LA SACARON"}.get(acc.resultado, "")
	if acc.resultado == "atajada" and Arquero.repetidos(memoria.slice(0, -1), acc.cruce) >= 2:
		texto = "¡TE ESTUDIÓ!"
	if acc.resultado == "gol" and acc.palo >= 0.0 and acc.palo < acc.t_final:
		texto = "¡PALO Y GOL!"
	if texto != "":
		aviso.emit(texto, "bien" if acc.resultado == "gol" else "mal")


func _cerrar_accion() -> void:
	if acc.que == "remate":
		var espera := 1.0 if acc.resultado == "gol" else 0.95
		if reloj < acc.arranque + acc.t_final + espera:
			return
		if acc.resultado == "gol":
			reloj = 0.0
			estado = FESTEJO
		else:
			_fin()
		return
	if acc.corta >= 0:
		if reloj > acc.arranque + acc.t_final + 0.9:
			_fin()
		return
	# Llegó: la jugada sigue.
	pases += 1
	pelota.position = acc.camino[-1]
	if acc.que == "pase":
		ultimo_pase = dueno
		dueno = acc.a
	else:
		ultimo_pase = -1
	_mover_a = (gente + rivales).map(func(g): return g.fig.position)
	var amigos := gente.map(func(g): return g.pos)
	Jugada.reacomodar(pelota.position, amigos, rivales, dueno, sit.dificultad, azar)
	for i in gente.size():
		gente[i].pos = amigos[i]
	_ubicar_dueno()
	base_arquero = Arquero.lugar(pelota.position, sit.sale)
	_cam_a = camara.transform
	_cam_b = _camara_juego()
	_fov_b = _fov()
	_fov_a = camara.fov
	reloj = 0.0
	estado = ACOMODA


func _acomodar(u: float) -> void:
	var e := u * u * (3.0 - 2.0 * u)
	var todos := gente + rivales
	for i in todos.size():
		var g: Dictionary = todos[i]
		var a: Vector3 = _mover_a[i]
		g.fig.position = a.lerp(g.pos, e)
		var lejos := a.distance_to(g.pos)
		if lejos > 0.3 and u < 0.92:
			g.fig.mirar(g.pos)
			g.fig.poner(Figura.mezcla(Figura.quieto(_t), Figura.correr(_t * 12.0 + i), minf(1.0, lejos)))
		else:
			g.fig.mirar(Vector3.ZERO if i < gente.size() else pelota.position)
			g.fig.poner(Figura.quieto(_t + i))
	arquero.position = arquero.position.lerp(base_arquero, e)
	arquero.poner(Figura.alerta(_t))
	camara.transform = _cam_a.interpolate_with(_cam_b, e)
	camara.fov = lerpf(_fov_a, _fov_b, e)
	_pone_pelota(pelota.position)
	if u >= 1.0:
		if Jugada.presion(pelota.position, rivales) < lerpf(1.35, 0.8, Partida.atributos().gambeta / 99.0):
			acc = {resultado = "robada", que = "marca", camino = PackedVector3Array(), t_final = 0.0, arranque = 0.0}
			Sonido.toca("uh", 1.1)
			_anunciar()
			estado = NADA
			await get_tree().create_timer(0.9).timeout
			if is_inside_tree() and acc.que == "marca":
				_fin()
			return
		_a_camara(_cam_b, _fov_b)
		_esperar()


func _dibujar_quietos() -> void:
	for i in gente.size():
		var g: Dictionary = gente[i]
		g.fig.position = g.pos
		g.fig.mirar(Vector3(0, 0, -1) if i == dueno else pelota.position.lerp(Vector3.ZERO, 0.5))
		g.fig.poner(Figura.quieto(_t + i * 1.7))
	for i in rivales.size():
		var r: Dictionary = rivales[i]
		r.fig.position = r.pos
		r.fig.mirar(pelota.position)
		r.fig.poner(Figura.barrera(_t + i) if r.get("barrera", false) else Figura.mezcla(Figura.quieto(_t + i), Figura.alerta(_t + i), 0.45))
	arquero.position = base_arquero
	arquero.rotation.y = PI
	arquero.poner(Figura.alerta(_t))
	_pone_pelota(pelota.position)


func _pone_pelota(p: Vector3) -> void:
	var d := p - _pelota_antes
	if d.length() > 0.0005 and d.length() < 3.0:
		var eje := Vector3.UP.cross(d)
		if eje.length() > 0.0001:
			_rueda = Basis(eje.normalized(), d.length() / Vuelo.RADIO * 0.7) * _rueda
	_pelota_malla.basis = _rueda.orthonormalized()
	_pelota_antes = p
	pelota.position = p
	_sombra.position = Vector3(p.x, 0.02, p.z)
	_sombra.scale = Vector3.ONE * (1.0 + p.y * 0.35)
	_sombra.material_override.set_shader_parameter("a", clampf(0.6 - p.y * 0.14, 0.12, 0.6))


func _en_camino(t: float) -> Vector3:
	var c: PackedVector3Array = acc.camino
	var f := clampf(t / Vuelo.PASO, 0.0, c.size() - 1.0)
	var i := int(f)
	return c[i].lerp(c[mini(i + 1, c.size() - 1)], f - i)


## Dibuja la acción en el segundo `t`. Sirve igual para el vivo y la repetición.
func _ver(t: float) -> void:
	var tb: float = t - acc.arranque
	var bola := _en_camino(maxf(0.0, tb))
	var yo: Figura = gente[dueno].fig
	var a: Vector3 = (Vector3(acc.desde.x, 0, acc.desde.z)).normalized()
	if acc.que == "conducir":
		yo.position = Vector3(bola.x, 0, bola.z) + a * 0.55
		yo.mirar(acc.camino[-1] if tb < acc.t_final - 0.05 else Vector3.ZERO)
		yo.poner(Figura.correr(t * 13.0))
	else:
		var atras: float = 1.5 if acc.que == "remate" else 0.4
		var u := clampf(t / maxf(0.01, acc.arranque), 0.0, 1.0)
		yo.position = acc.pateador + a * atras * (1.0 - u) * minf(1.0, t * 12.0)
		yo.mirar(Vector3(0, 0, 0))
		var pose := Figura.mezcla(Figura.correr(t * 14.0), Figura.patear(tb), smoothstep(0.35, 0.7, u))
		if acc.resultado in ["afuera", "atajada", "palo", "bloqueado"] and tb > acc.t_final:
			pose = Figura.bajon(tb - acc.t_final)
		yo.poner(pose)
	for i in gente.size():
		if i == dueno:
			continue
		var g: Dictionary = gente[i]
		g.fig.position = g.pos
		g.fig.mirar(bola)
		var pose := Figura.quieto(_t + i)
		if acc.resultado == "gol" and tb > acc.t_final:
			pose = Figura.festejo("brazos", tb - acc.t_final)
		g.fig.poner(pose)
	for i in rivales.size():
		var r: Dictionary = rivales[i]
		var f: Figura = r.fig
		f.position = r.pos
		f.mirar(acc.desde)
		if r.get("barrera", false):
			var s := clampf((tb - 0.08) / 0.62, 0.0, 1.0)
			f.position.y = 4.0 * s * (1.0 - s) * 0.42
			f.poner(Figura.barrera(_t + i))
		elif acc.get("corta", -1) == i:
			var u := smoothstep(acc.t_final - 0.35, acc.t_final, tb)
			f.position = r.pos.lerp(Vector3(bola.x, 0, bola.z) - (bola - r.pos).normalized() * 0.4 * Vector3(1, 0, 1), u)
			f.mirar(bola)
			f.poner(Figura.estirar_pierna(u))
		elif acc.get("bloqueo", -1) == i:
			f.poner(Figura.estirar_pierna(smoothstep(acc.t_bloqueo - 0.22, acc.t_bloqueo, tb) * (1.0 - smoothstep(acc.t_bloqueo + 0.3, acc.t_bloqueo + 0.7, tb))))
		else:
			f.poner(Figura.mezcla(Figura.quieto(_t + i), Figura.alerta(_t + i), 0.45))
	if acc.que == "remate" and acc.t_mano < 50.0:
		var sale: float = minf(sit.arquero.reaccion, acc.t_mano * 0.5)
		var u := clampf((tb - sale) / maxf(0.05, acc.t_mano - sale), 0.0, 1.0)
		var cae := clampf((tb - acc.t_mano) / 0.38, 0.0, 1.0)
		var manos := arquero.volar(base_arquero, acc.mano, u, cae, _t)
		if acc.agarra and tb >= acc.t_mano:
			bola = bola.lerp(Vector3(manos.x, maxf(0.14, manos.y), manos.z + 0.08), clampf((tb - acc.t_mano) / 0.1, 0.0, 1.0))
	else:
		arquero.position = base_arquero
		arquero.rotation.y = PI
		arquero.poner(Figura.alerta(_t))
	_pone_pelota(bola)
	_dibujar_estela(tb)
	if acc.que == "remate":
		cancha.mover_red(acc.golpe_red, tb - acc.red if acc.red >= 0.0 else -1.0)


## La estela son posiciones pasadas del mismo camino: también sale en la repetición.
func _dibujar_estela(tb: float) -> void:
	_estela.visible = acc.que == "remate" and tb > 0.0 and tb < acc.t_final + 0.25
	if not _estela.visible:
		return
	var mm := _estela.multimesh
	for i in mm.instance_count:
		var u := 1.0 - float(i) / mm.instance_count
		var p := _en_camino(clampf(tb - 0.012 * (i + 1), 0.0, acc.t_final))
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * (0.25 + 0.75 * u)), p))
		mm.set_instance_color(i, Color(1, 1, 1, 0.34 * u))


func _camara_accion() -> void:
	var u := smoothstep(0.0, 1.0, clampf((reloj - acc.arranque) / 1.1, 0.0, 1.0))
	if acc.que == "remate":
		camara.fov = lerpf(_fov_a, _fov_a * 0.8, u)
		var mira := Vector3(pelota.position.x * 0.35, 1.2, minf(0.0, pelota.position.z))
		var quiere := _cam_a.looking_at(mira)
		camara.transform = _cam_a.interpolate_with(quiere, u * 0.7)
	else:
		var mira := _cam_a.looking_at(Vector3(pelota.position.x * 0.45, 0.9, pelota.position.z * 0.45))
		camara.transform = _cam_a.interpolate_with(mira, u * 0.6)


func _camara_repeticion() -> void:
	var lado := signf(acc.golpe_red.x) if absf(acc.golpe_red.x) > 0.2 else 1.0
	var ojo: Vector3
	var mira := pelota.position
	match _angulo_rep:
		0:
			ojo = Vector3(lado * 6.5, 1.5, 4.5)
		1:
			ojo = Vector3(-lado * 2.2, 3.1, -5.0)
			mira = pelota.position.lerp(Vector3(0, 1, 6), 0.35)
		_:
			ojo = pelota.position.lerp(acc.desde + _dir(acc.desde) * 3.0, 0.45) + Vector3(-lado * 2.4, 1.3, 1.5)
			mira = pelota.position.lerp(Vector3(0, 1.2, 0), 0.4)
	camara.transform = Transform3D(Basis(), ojo).looking_at(mira)
	camara.fov = 52.0 if _vertical() else 44.0


func _dir(p: Vector3) -> Vector3:
	return Vector3(p.x, 0, p.z).normalized()


func _festejar(t: float) -> void:
	var cual: String = Tienda.COSAS[Partida.d.usa.festejos].pose if dueno == 0 else "brazos"
	var f: Figura = gente[dueno].fig
	var a := _dir(acc.desde)
	var lado := Vector3(a.z, 0, -a.x)
	var corre := Figura.corre_festejo(cual)
	var rec := minf(t, 0.55 + 0.25) * corre + maxf(0.0, t - 0.8) * corre * (0.15 if cual == "rodillas" else 0.7)
	f.position = acc.pateador - a * rec
	f.rotation.y = atan2(a.x, a.z)
	f.poner(Figura.festejo(cual, t))
	var ojo := f.position - a * (3.9 - t * 0.25) + lado * 1.1 + Vector3(0, 0.9, 0)
	camara.transform = Transform3D(Basis(), ojo).looking_at(f.position + Vector3(0, 1.2, 0))
	camara.fov = 36.0 if _vertical() else 36.0


func _saltear() -> void:
	if estado == FESTEJO and reloj > 0.25:
		_despues_del_festejo()
	elif estado == REPETICION and reloj > 0.15:
		_fin()


func _despues_del_festejo() -> void:
	if not Partida.d.ajustes.repeticiones:
		_fin()
		return
	reloj = maxf(0.0, acc.arranque - 0.3)
	_angulo_rep = azar.randi() % 3
	_avisos = _armar_avisos()
	estado = REPETICION
	aviso.emit("REPETICIÓN", "rep")


func _fin() -> void:
	estado = NADA
	_estela.visible = false
	terminada.emit({resultado = acc.resultado, mio = dueno == 0, asistencia = acc.resultado == "gol" and dueno != 0 and ultimo_pase == 0})
