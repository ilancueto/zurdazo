class_name Juego
extends Node3D
## Muestra una situación, escucha el trazo y reproduce la acción resuelta.
## Todo lo que se ve durante una acción es función del tiempo `reloj`.

signal aviso(texto: String, tono: String)
signal terminada(resultado: Dictionary)
signal pista(texto: String)

enum {NADA, ESPERA, ACCION, ACOMODA, FESTEJO, REPETICION, ENTRADA}
const LENTO := 0.13 ## a qué velocidad sigue la jugada mientras se dibuja
const ENTRA := 1.7 ## segundos de la entrada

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
var pases := 0 ## pases y corridas que salieron bien en esta jugada
var corridas := 0
var toques_pase := 0
var at_fijo := {} ## atributos del nivel en El Camino; vacío = los de la carrera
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
var _marcas: Array[MeshInstance3D] = []
var _polvo := CPUParticles3D.new()
var _golpe := 0.0 ## sacudida de cámara
var con_entrada := DisplayServer.get_name() != "headless"
var _desde_pelota := Vector3.ZERO
var _desde_ojo := Vector3.ZERO
var _tl := 0.0 ## tiempo de la jugada: corre normal en la acción y lento mientras se dibuja


func _init() -> void:
	azar.randomize()
	add_child(cancha)
	add_child(camara)
	add_child(pelota)
	camara.near = 0.1
	camara.far = 900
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
	mm.instance_count = 26
	_estela.multimesh = mm
	var me := StandardMaterial3D.new()
	me.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	me.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	me.vertex_color_use_as_albedo = true
	_estela.material_override = me
	_estela.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_estela.visible = false
	add_child(_estela)
	# Pasto que salta en cada golpe y cada pique.
	_polvo.emitting = false
	_polvo.one_shot = true
	_polvo.amount = 18
	_polvo.lifetime = 0.55
	_polvo.explosiveness = 0.95
	_polvo.direction = Vector3.UP
	_polvo.spread = 55.0
	_polvo.initial_velocity_min = 0.8
	_polvo.initial_velocity_max = 2.6
	_polvo.scale_amount_min = 0.5
	_polvo.scale_amount_max = 1.3
	var brizna := BoxMesh.new()
	brizna.size = Vector3(0.012, 0.035, 0.012)
	_polvo.mesh = brizna
	_polvo.material_override = Figura.material("4f8a3a")
	_polvo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_polvo)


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


func vestir(mio: Dictionary, otro: Dictionary) -> void:
	equipo = mio
	rival = otro
	var p: Dictionary = Tienda.COSAS[Partida.d.usa.pelotas]
	var m := ShaderMaterial.new()
	m.shader = preload("res://escena/sombreado/pelota.gdshader")
	m.set_shader_parameter("c1", Color(p.c1))
	m.set_shader_parameter("c2", Color(p.c2))
	_pelota_malla.material_override = m


static func ropa(club: Dictionary) -> Dictionary:
	var out := {}
	for k in ["c1", "c2", "c3", "dibujo", "short", "medias", "tinta"]:
		if club.has(k):
			out[k] = club[k]
	out.escudo = club.get("escudo", club)
	return out


static func ropa_mia(club: Dictionary, jugador := {}) -> Dictionary:
	var b: Dictionary = Tienda.COSAS[Partida.d.usa.botines]
	var out := ropa(club)
	out.merge({piel = Partida.PIELES[jugador.get("piel", 1)], pelo = Partida.PELOS[jugador.get("pelo", 0)], numero = jugador.get("numero", 10), bot1 = b.c1, bot2 = b.c2,
		peinado = jugador.get("peinado", "corto"), barba = jugador.get("barba", 0), cara = jugador.get("cara", 0)})
	return out


## Cada número de cada club tiene siempre la misma cara.
func _otro(club: Dictionary, n: int) -> Dictionary:
	var dado := RandomNumberGenerator.new()
	dado.seed = hash("%s %d" % [club.get("nombre", club.c1), n])
	var out := Figura.rostro(dado)
	out.merge(ropa(club))
	out.merge({numero = n, simple = not cancha.sombras, bot1 = ["1b1b1f", "f4f4f0", "e8f048", "ff4b3e", "3dc4ff"][dado.randi() % 5], bot2 = ["ffffff", "1b1b1f", "1b1b1f", "ffffff", "ffffff"][dado.randi() % 5]})
	return out


## Si las dos camisetas se parecen, el rival usa la alternativa.
static func alternativa(mio: Dictionary, otro: Dictionary) -> Dictionary:
	var a := Color(mio.c1)
	var b := Color(otro.c1)
	if Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length() > 0.45:
		return otro
	var out := otro.duplicate()
	out.escudo = otro # la camiseta cambia; el escudo no
	for k in Liga.EXTRAS:
		out.erase(k)
	var c := Color(otro.c2)
	if Vector3(a.r - c.r, a.g - c.g, a.b - c.b).length() > 0.45:
		out.c1 = otro.c2
		out.c2 = otro.c1
	else:
		out.dibujo = 0
		out.c1 = "f4f4f0" if a.get_luminance() < 0.5 else "20222a"
		out.c2 = otro.c1
	return out


func atributos() -> Dictionary:
	return Partida.atributos() if at_fijo.is_empty() else at_fijo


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
	corridas = 0
	toques_pase = 0
	if s.has("semilla"):
		azar.seed = s.semilla
	cancha.red_quieta()
	pelota.position = s.pelota
	_pelota_malla.quaternion = Quaternion.from_euler(Vector3(0.4, 0.7, 0.2))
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
	var uno := _otro(rival, 1)
	uno.merge({c1 = "f2b705" if Color(rival.c1).get_luminance() < 0.55 else "2a9d5c", c2 = "20222a", c3 = "20222a", dibujo = 0, short = "20222a", medias = "20222a", tinta = "20222a", guantes = "f4f4f0"}, true)
	arquero = Figura.new(uno)
	add_child(arquero)
	base_arquero = Arquero.lugar(s.pelota, s.sale)
	_ubicar_dueno()
	for g in gente + rivales:
		g.fig.visible = true
	_echar_a_correr()
	_a_camara(_camara_juego(), _fov())
	if con_entrada:
		_entrar()
	else:
		_esperar()
		_dibujar_quietos()


# --- La jugada antes de dibujar ---

func _parado() -> bool:
	return sit.get("tipo", "") in ["libre", "penal"]


## A cada uno le toca una corrida: se lo ve llegar hacia el lugar donde la pelota lo va a encontrar.
func _echar_a_correr() -> void:
	for i in gente.size():
		var g: Dictionary = gente[i]
		var al_arco: Vector3 = (Vector3(g.pos.x * 0.35, 0, 0) - g.pos).normalized()
		g.pica = Vector3.ZERO if i == dueno or _parado() else al_arco * 2.3
		g.fase = i * 2.1
	for i in rivales.size():
		var r: Dictionary = rivales[i]
		r.fase = i * 1.7
		r.pica = Vector3.ZERO if r.get("barrera", false) or _parado() else Vector3(0.35 if i % 2 else -0.35, 0, 0.5)


## Dónde se ve a alguien que todavía no llegó. `falta` 1 = recién sale, 0 = ya está en su lugar.
static func _viene(g: Dictionary, falta: float) -> Vector3:
	return g.pos - g.get("pica", Vector3.ZERO) * falta


## La jugada llega en vivo: todos corriendo, la pelota rodando y la cámara que baja a su lugar.
func _entrar() -> void:
	reloj = 0.0
	estado = ENTRADA
	_estela.visible = false
	pista.emit("")
	var a := _atras()
	var der := Vector3(a.z, 0, -a.x)
	var lado := 1.0 if pelota.position.x <= 0.0 else -1.0
	_desde_pelota = pelota.position if _parado() else pelota.position + a * 4.6 + der * 0.5
	# De perfil y a la altura del jugador; en la pelota parada, de frente.
	_desde_ojo = a * 0.9 + der * lado * 4.6 + Vector3(0, 0.35, 0) if not _parado() else a * -4.2 + der * lado * 2.4 + Vector3(0, 0.1, 0)


func _ver_entrada(t: float) -> void:
	var u := clampf(t / ENTRA, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - u, 2.2)
	var falta := 1.0 - e
	for i in gente.size():
		var g: Dictionary = gente[i]
		if i == dueno:
			_ver_llegada(t - ENTRA)
			continue
		var dir: Vector3 = g.pica.normalized() if g.pica != Vector3.ZERO else -_atras()
		g.fig.position = _viene(g, 1.0) - dir * falta * (0.0 if _parado() else 4.6)
		if _parado():
			g.fig.mirar(pelota.position)
			g.fig.poner(Figura.quieto(_t + i * 1.7))
		else:
			g.fig.mirar(g.fig.position + dir)
			g.fig.poner(Figura.correr(_tl * TAU / Figura.CICLO + g.fase))
			g.fig.ojear(pelota.position)
	for i in rivales.size():
		var r: Dictionary = rivales[i]
		_ver_rival_suelto(r, i, 1.0, Vector3(0, 0, 0 if r.get("barrera", false) or _parado() else falta * 2.6))
	arquero.position = base_arquero + Vector3(0, 0, -falta * 0.3)
	arquero.rotation.y = PI
	arquero.poner(Figura.mezcla(Figura.quieto(_t), Figura.alerta(_t), smoothstep(0.5, 1.0, u)))
	arquero.ojear(pelota.position)
	var p: Vector3 = _desde_pelota.lerp(sit.pelota, e)
	var rueda := p - pelota.position
	_pone_pelota(p)
	_rodar(rueda)
	# Sigue al jugador y termina exactamente en la cámara de dibujar, sin torcer el horizonte.
	var c := smoothstep(0.15, 0.95, u)
	var gira := smoothstep(0.5, 1.0, u) # la mira se queda con el jugador hasta el final del recorrido
	var foco: Vector3 = gente[dueno].fig.position.lerp(p, 0.35) * Vector3(1, 0, 1) + Vector3(0, 0.95, 0)
	var ojo := (foco + _desde_ojo).lerp(_cam_a.origin, c) + Vector3(_desde_ojo.x, 0, _desde_ojo.z).normalized() * sin(PI * c) * (3.2 if _parado() else 1.0)
	camara.transform = Transform3D(Basis(), ojo).looking_at(foco.lerp(_cam_a.origin - _cam_a.basis.z * 9.0, gira))
	camara.fov = lerpf(_fov_a * 0.92, _fov_a, c)


func _rodar(paso: Vector3) -> void:
	if paso.length() > 0.0001:
		var eje := Vector3.UP.cross(paso).normalized()
		_pelota_malla.quaternion = Quaternion(eje, paso.length() / Vuelo.RADIO) * _pelota_malla.quaternion


## El que va a pegarle, en el último tramo de su carrera. `antes` va de -ENTRA a 0; mientras se dibuja casi no avanza.
func _ver_llegada(antes: float) -> void:
	var yo: Figura = gente[dueno].fig
	var m := _golpe_de("remate", 0.7)
	var t := -_arranque("remate") + antes
	var perfil := atan2(_atras().x, _atras().z)
	yo.rotation.y = perfil
	yo.position = Vector3(sit_pelota().x, 0, sit_pelota().z) + m.lugar(t).rotated(Vector3.UP, perfil)
	if _parado():
		yo.poner(Figura.quieto(_t))
	else:
		# Antes de que empiece la captura, viene corriendo derecho.
		var ini := -m.cero / m.fps
		if t < ini:
			yo.position -= Vector3(0, 0, -1).rotated(Vector3.UP, perfil) * (ini - t) * Figura.CORRE
		yo.poner(Figura.mezcla(m.pose(t), Figura.correr(t * TAU / Figura.CICLO), smoothstep(ini + 0.25, ini, t)))
	yo.gesto("foco")
	gente[dueno].pos = yo.position


## La pelota de la próxima acción (en la entrada todavía viene rodando).
func sit_pelota() -> Vector3:
	return sit.pelota if estado == ENTRADA else pelota.position


func _golpe_de(que: String, fuerza: float) -> Mocion:
	return Figura.golpe(que, fuerza, _parado())


func _arranque(que: String) -> float:
	if que == "conducir":
		return 0.16
	return 1.15 if _parado() else (0.5 if que == "remate" else 0.42)


func _ver_rival_suelto(r: Dictionary, i: int, falta: float, corre := Vector3.ZERO) -> void:
	var f: Figura = r.fig
	f.position = _viene(r, falta) - corre
	f.mirar(pelota.position)
	if r.get("barrera", false):
		f.poner(Figura.barrera(_t + i))
	elif _parado():
		f.poner(Figura.quieto(_t + i))
	else:
		f.poner(Figura.mezcla(Figura.mezcla(Figura.costado(_tl + r.fase), Figura.trotar(_tl * 7.0 + r.fase), clampf(corre.length(), 0.0, 1.0)), Figura.alerta(_t + i), 0.45))
	f.ojear(pelota.position)


func _esperar() -> void:
	estado = ESPERA
	reloj = 0.0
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
	var m := _golpe_de("remate", 0.7)
	gente[dueno].pos = Vector3(pelota.position.x, 0, pelota.position.z) + m.lugar(-_arranque("remate")).rotated(Vector3.UP, atan2(_atras().x, _atras().z))


# --- Cámara ---

func _vertical() -> bool:
	var v := get_viewport().get_visible_rect().size
	return v.y > v.x


func _camara_juego() -> Transform3D:
	var a := _atras()
	var abierta: bool = sit.get("tipo", "") == "jugada"
	var lejos := (6.9 if abierta else 6.2) if _vertical() else 8.2
	var ojo := pelota.position + a * lejos + Vector3(0, (4.7 if abierta else 3.5) if _vertical() else 3.0, 0)
	# En vertical el arco va arriba y la pelota abajo: deja lugar para dibujar.
	var mira := Vector3(pelota.position.x * 0.12, -0.4 if _vertical() else 0.9, 0)
	var tr := Transform3D(Basis(), ojo).looking_at(mira)
	return tr.rotated_local(Vector3.RIGHT, -0.12 if abierta else -0.085) if _vertical() else tr


func _fov() -> float:
	var ancho: float = {mano = 44.0, penal = 42.0}.get(sit.get("tipo", ""), 0.0)
	if sit.get("tipo", "") == "jugada":
		# Lo más cerrado posible sin dejar afuera el arco ni a un compañero.
		var inv := _camara_juego().affine_inverse()
		ancho = 30.0
		for p: Vector3 in gente.map(func(g): return g.pos + Vector3(signf(g.pos.x) * 0.9, 0, 0)) + [Vector3(-3.7, 0, 0), Vector3(3.7, 0, 0)]:
			var l := inv * p
			if l.z < -1.0:
				ancho = maxf(ancho, rad_to_deg(2.0 * atan((absf(l.x) + 0.7) / -l.z)))
		ancho = minf(ancho, 70.0)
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
			if estado == ENTRADA and reloj > 0.2:
				_fin_entrada()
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


func _fin_entrada() -> void:
	_pone_pelota(sit.pelota)
	_a_camara(_cam_a, _fov_a)
	_esperar()
	_dibujar_quietos()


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
			# También vale soltarla sobre el que viene corriendo.
			var c := camara.unproject_position(gente[i].fig.position + Vector3(0, 0.9, 0))
			dist = minf(dist, Geometry2D.get_closest_point_to_segment(fin, a, c).distance_to(fin) + 8.0)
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
			var tope := Jugada.alcance_conduccion(atributos())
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
		var at := atributos()
		var b := Jugada.lanzar(pelota.position, que.destino, trazo, at)
		for i in 300:
			Vuelo.paso(b)
			if b.p.z < 0.0:
				break
			if i % 6 == 0:
				guia.append(camara.unproject_position(b.p))
	var nombre: String = que.que
	if nombre == "pase" and Jugada.es_alto(pelota.position.distance_to(que.destino), trazo.potencia):
		nombre = "pase_alto"
	if dibujo:
		dibujo.mostrar(_puntos, nombre, trazo, guia)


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
	var at := atributos()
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
	acc.curva = trazo.curva
	acc.desde = pelota.position
	acc.pateador = gente[dueno].pos
	acc.arranque = _arranque(que.que)
	acc.fuerza = trazo.potencia if que.que == "remate" else trazo.potencia * 0.35
	var sale: Vector3 = acc.camino[mini(4, acc.camino.size() - 1)] - acc.camino[0]
	acc.rumbo = Vector3(sale.x, 0, sale.z).normalized() if Vector2(sale.x, sale.z).length() > 0.001 else -_atras()
	acc.falta = maxf(0.0, 1.0 - reloj * LENTO * 0.6) if estado == ESPERA else 0.0
	acc.giro = gente[dueno].fig.rotation.y
	if acc.que == "remate" and acc.red >= 0.0:
		acc.golpe_red = acc.camino[mini(int(acc.red / Vuelo.PASO) + 4, acc.camino.size() - 1)]
	acc.tl = _tl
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
		var out := [[i, "pase", 1.0]]
		if acc.que == "conducir":
			out.clear()
			for k in acc.toques:
				var cuando: float = i + acc.t_final * k / acc.toques
				if acc.corta < 0 or k == 0:
					out.append([cuando, "control", 1.0 + 0.1 * (k % 2)])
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
	for q in acc.piques:
		if q[0] < acc.t_final + 1.4:
			out.append([i + q[0], "pique", clampf(1.25 - q[1] * 0.04, 0.8, 1.2)])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out


# --- Reproducción ---

func _process(dt: float) -> void:
	_t += dt
	_tl += dt * (LENTO if estado == ESPERA else (0.42 if estado == REPETICION else 1.0))
	cancha.aliento = Sonido.aliento
	dt = minf(dt, 0.1)
	if pausa or estado == NADA:
		if estado == NADA:
			for m in _marcas:
				m.visible = false
		return
	_marcar()
	match estado:
		ENTRADA:
			reloj += dt
			_ver_entrada(reloj)
			if reloj >= ENTRA:
				_fin_entrada()
		ESPERA:
			reloj += dt
			_dibujar_quietos()
		ACCION:
			reloj += dt
			_ver(reloj)
			_camara_accion()
			while _avisos.size() and _avisos[0][0] <= reloj:
				var a: Array = _avisos.pop_front()
				Sonido.toca(a[1], a[2])
				if a[1] in ["patada", "pique"]:
					_volar_pasto()
				if a[1] == "patada":
					_golpe = 0.4 + 0.6 * acc.fuerza
				if a[1] == "gol":
					cancha.euforia(1.4)
					Sonido.callar(3.2)
					Sonido.proximo = "nombre"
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
				if a[1] in ["patada", "red", "palo", "pique"]:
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
		toques_pase += 1
	else:
		ultimo_pase = -1
		corridas += 1
	_mover_a = (gente + rivales).map(func(g): return g.fig.position)
	var amigos := gente.map(func(g): return g.pos)
	Jugada.reacomodar(pelota.position, amigos, rivales, dueno, sit.dificultad, azar)
	for i in gente.size():
		gente[i].pos = amigos[i]
	_echar_a_correr()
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
		var meta := _viene(g, 1.0)
		g.fig.position = a.lerp(meta, e)
		if i == dueno:
			# Deja correr la pelota y se acomoda para pegarle.
			g.fig.rotation.y = lerp_angle(g.fig.rotation.y, atan2(_atras().x, _atras().z), 0.18)
			g.fig.poner(Figura.mezcla(Figura.trotar(_tl * 7.8), _golpe_de("remate", 0.7).pose(-_arranque("remate")), smoothstep(0.55, 1.0, u)))
			g.fig.ojear(pelota.position)
			continue
		var lejos := a.distance_to(meta)
		if i < gente.size():
			var dir: Vector3 = g.pica.normalized() if g.pica != Vector3.ZERO else -_atras()
			g.fig.mirar(g.fig.position + (dir if lejos < 0.4 else (meta - a).normalized().lerp(dir, e)))
			g.fig.poner(Figura.correr(_tl * TAU / Figura.CICLO + g.fase))
			g.fig.ojear(pelota.position)
		else:
			_ver_rival_suelto(g, i - gente.size(), 1.0, (meta - g.fig.position))
	arquero.position = arquero.position.lerp(base_arquero, e)
	arquero.poner(Figura.alerta(_t))
	camara.transform = _cam_a.interpolate_with(_cam_b, e)
	camara.fov = lerpf(_fov_a, _fov_b, e)
	_pone_pelota(pelota.position)
	if u >= 1.0:
		if Jugada.presion(pelota.position, rivales) < lerpf(1.35, 0.8, atributos().gambeta / 99.0):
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
	var falta := maxf(0.0, 1.0 - reloj * LENTO * 0.6)
	for i in gente.size():
		var g: Dictionary = gente[i]
		if i == dueno:
			_ver_llegada(-0.1 * exp(-reloj * 0.8) if not _parado() else 0.0)
			g.fig.ojear(pelota.position if fmod(_t, 2.6) < 1.5 or not _parado() else Vector3(0, 1.2, 0))
			continue
		g.fig.position = _viene(g, falta)
		if _parado():
			g.fig.mirar(pelota.position.lerp(Vector3.ZERO, 0.5))
			g.fig.poner(Figura.quieto(_t + i * 1.7))
		else:
			g.fig.mirar(g.pos + g.pica)
			g.fig.poner(Figura.correr(_tl * TAU / Figura.CICLO + g.fase))
		g.fig.ojear(pelota.position)
	for i in rivales.size():
		_ver_rival_suelto(rivales[i], i, falta)
	arquero.position = base_arquero + Vector3(sin(_tl * 5.0) * 0.08, 0, 0)
	arquero.rotation.y = PI
	arquero.poner(Figura.alerta(_t))
	arquero.ojear(pelota.position)
	arquero.gesto("foco")
	_pone_pelota(pelota.position)


func _volar_pasto() -> void:
	_polvo.position = Vector3(pelota.position.x, 0.03, pelota.position.z)
	_polvo.restart()


func _pone_pelota(p: Vector3) -> void:
	pelota.position = p
	_sombra.position = Vector3(p.x, 0.02, p.z)
	_sombra.scale = Vector3.ONE * (1.0 + p.y * 0.35)
	_sombra.material_override.set_shader_parameter("a", clampf(0.6 - p.y * 0.14, 0.12, 0.6))


## La pelota se ve con el giro que tuvo en la simulación.
func _orienta_pelota(t: float) -> void:
	var g: PackedVector4Array = acc.get("giros", PackedVector4Array())
	if g.is_empty():
		return
	var f := clampf(t / Vuelo.PASO, 0.0, g.size() - 1.0)
	var i := int(f)
	var a := g[i]
	var b := g[mini(i + 1, g.size() - 1)]
	_pelota_malla.quaternion = Quaternion(a.x, a.y, a.z, a.w).normalized().slerp(Quaternion(b.x, b.y, b.z, b.w).normalized(), f - i)


func _en_linea(c: PackedVector3Array, t: float) -> Vector3:
	var f := clampf(t / Vuelo.PASO, 0.0, c.size() - 1.0)
	var i := int(f)
	return c[i].lerp(c[mini(i + 1, c.size() - 1)], f - i)


func _en_camino(t: float) -> Vector3:
	return _en_linea(acc.camino, t)


## Dibuja la acción en el segundo `t`. Sirve igual para el vivo y la repetición.
func _ver(t: float) -> void:
	var tb: float = t - acc.arranque
	var bola := _en_camino(maxf(0.0, tb))
	_ver_dueno(t, tb, bola)
	var llega: float = acc.t_final
	for i in gente.size():
		if i == dueno:
			continue
		var g: Dictionary = gente[i]
		# Completa su corrida: quien recibe llega justo con la pelota, los demás siguen a su ritmo.
		var recibe: bool = acc.que == "pase" and acc.a == i and acc.corta < 0
		var pica: Vector3 = g.get("pica", Vector3.ZERO)
		var tarda: float = maxf(0.25, acc.arranque + llega if recibe else pica.length() * acc.falta / Figura.CORRE)
		var va := clampf(t / tarda, 0.0, 1.0)
		var ritmo: float = pica.length() * acc.falta / tarda / Figura.CORRE
		g.fig.position = _viene(g, acc.falta * (1.0 - va))
		var pose: Dictionary
		if pica == Vector3.ZERO:
			g.fig.mirar(bola)
			pose = Figura.quieto(_t + i)
		else:
			var paro := smoothstep(tarda - 0.05, tarda + 0.35, t) if not recibe else smoothstep(tarda - 0.12, tarda + 0.2, t)
			g.fig.mirar(g.fig.position + pica.lerp((bola - g.fig.position) * Vector3(1, 0, 1), paro * 0.9).normalized())
			pose = Figura.mezcla(Figura.correr((acc.tl + t * clampf(ritmo, 0.45, 1.25)) * TAU / Figura.CICLO + g.fase), Figura.quieto(_t + i), paro)
		if acc.resultado == "gol" and tb > llega:
			pose = Figura.festejo("brazos", tb - llega + i * 0.13) if tb - llega < 2.0 else Figura.festejo("saltitos", _t + i * 0.2)
			g.fig.gesto("grito")
			g.fig.position += (gente[dueno].fig.position - g.pos).limit_length(minf(maxf(0.0, g.pos.distance_to(gente[dueno].fig.position) - 1.3), maxf(0.0, tb - llega - 0.3) * Figura.CORRE))
			g.fig.mirar(gente[dueno].fig.position)
		g.fig.poner(pose)
		if acc.que == "pase" and acc.a == i and acc.corta < 0 and tb > llega - 0.22:
			g.fig.alcanzar("tI", acc.camino[-1] + (g.pos - acc.camino[-1]).normalized() * 0.16 + Vector3(0, 0.03, 0), smoothstep(llega - 0.22, llega - 0.03, tb))
		if acc.resultado != "gol" or tb < llega:
			g.fig.ojear(bola)
	for i in rivales.size():
		var r: Dictionary = rivales[i]
		var f: Figura = r.fig
		f.position = _viene(r, acc.falta * (1.0 - smoothstep(0.0, 0.35, t)))
		f.mirar(bola if not r.get("barrera", false) else acc.desde)
		if r.get("barrera", false):
			var s := Jugada.salto(tb)
			f.position.y = s
			var pose := Figura.barrera(_t + i)
			f.poner(Figura.mezcla(pose, {tI = Vector3(-0.7, 0, 0), tD = Vector3(-0.7, 0, 0)}, clampf(s * 6.0, 0, 1)) if s > 0.01 else pose)
		elif acc.get("corta", -1) == i:
			var u := smoothstep(acc.t_final - 0.4, acc.t_final, tb)
			var hacia: Vector3 = (Vector3(bola.x, 0, bola.z) - r.pos)
			f.position = r.pos + hacia.normalized() * maxf(0.0, hacia.length() - 0.5) * u
			f.mirar(bola)
			f.poner(Figura.estirar_pierna(u))
			f.alcanzar("tI", bola - hacia.normalized() * 0.14, smoothstep(0.75, 1.0, u))
		elif acc.get("bloqueo", -1) == i:
			f.poner(Figura.estirar_pierna(smoothstep(acc.t_bloqueo - 0.22, acc.t_bloqueo, tb) * (1.0 - smoothstep(acc.t_bloqueo + 0.3, acc.t_bloqueo + 0.7, tb))))
		elif _parado():
			f.poner(Figura.quieto(_t + i))
		else:
			# Los demás salen a presionar hacia donde va la pelota.
			var meta: Vector3 = ((bola - r.pos) * Vector3(1, 0, 1)).limit_length(1.6)
			var sigue := smoothstep(0.35, 1.5, t)
			f.position += meta * sigue
			f.poner(Figura.mezcla(Figura.trotar((acc.tl + t) * 7.4 + r.fase), Figura.alerta(_t + i), 0.35 + 0.45 * smoothstep(1.1, 1.7, t)))
		if acc.resultado == "gol" and tb > llega + 0.15:
			f.poner(Figura.bajon(tb - llega - 0.15 - (i % 3) * 0.12))
			f.gesto("pena")
		else:
			f.ojear(bola)
	if acc.que == "remate" and acc.t_mano < 50.0:
		var sale: float = minf(sit.arquero.reaccion, acc.t_mano * 0.5)
		var u := clampf((tb - sale) / maxf(0.05, acc.t_mano - sale), 0.0, 1.0)
		var cae := clampf((tb - acc.t_mano) / 0.38, 0.0, 1.0)
		var manos := arquero.volar(base_arquero, acc.mano, u, cae, _t)
		arquero.gesto("esfuerzo" if u > 0.2 else "foco")
		if u < 0.6:
			arquero.ojear(bola)
		if acc.agarra and tb >= acc.t_mano:
			bola = bola.lerp(Vector3(manos.x, maxf(0.14, manos.y), manos.z + 0.08), clampf((tb - acc.t_mano) / 0.1, 0.0, 1.0))
	else:
		arquero.position = base_arquero
		arquero.rotation.y = PI
		arquero.poner(Figura.alerta(_t))
	_pone_pelota(bola)
	_orienta_pelota(maxf(0.0, tb))
	_dibujar_estela(tb)
	if acc.que == "remate" and acc.red >= 0.0 and tb >= acc.red:
		cancha.mover_red(acc.golpe_red if tb < acc.red + 0.25 else acc.golpe_red.lerp(bola, 0.35), _en_linea(acc.malla, tb), tb - acc.red)
	else:
		cancha.red_quieta()


## Quien tiene la pelota: carrera, pisada, golpe con la zurda e inercia.
func _ver_dueno(t: float, tb: float, bola: Vector3) -> void:
	var yo: Figura = gente[dueno].fig
	var rumbo: Vector3 = acc.rumbo
	yo.gesto("normal")
	if acc.que == "conducir":
		var corredor: Vector3 = _en_linea(acc.corredor, maxf(0.0, tb))
		var u := clampf(t / acc.arranque, 0.0, 1.0)
		yo.position = acc.pateador.lerp(corredor, u)
		yo.rotation.y = lerp_angle(yo.rotation.y, atan2(-rumbo.x, -rumbo.z), 0.35)
		var paso: float = acc.toques * TAU / acc.t_final
		var frena := smoothstep(acc.t_final - 0.2, acc.t_final + 0.05, tb)
		yo.poner(Figura.mezcla(Figura.correr(maxf(0.0, tb) * paso + 1.4 - (1.0 - u) * 2.0), Figura.trotar(_tl * 7.8), frena))
		if tb < acc.t_final:
			var cerca := 1.0 - smoothstep(0.02, 0.09, absf(fposmod(tb / acc.t_final * acc.toques + 0.5, 1.0) - 0.5) * acc.t_final / acc.toques)
			yo.alcanzar("tI", bola - rumbo * 0.17 + Vector3(0, 0.02, 0), cerca)
		yo.ojear(bola, 0.7)
		if acc.corta >= 0 and tb > acc.t_final:
			yo.gesto("bronca")
		return
	# Carrera, pisada, golpe y envión: todo sale de la misma captura, con el contacto en la pelota.
	var m := _golpe_de(acc.que, acc.fuerza)
	var perfil := atan2(-rumbo.x, -rumbo.z)
	var gira := smoothstep(0.0, 0.8, t / maxf(0.01, acc.arranque))
	var p := Vector3(acc.desde.x, 0, acc.desde.z) + m.lugar(tb).rotated(Vector3.UP, perfil)
	yo.position = acc.pateador.lerp(p, gira)
	yo.rotation.y = lerp_angle(acc.giro, perfil, gira)
	var pose := m.pose(tb)
	if _parado():
		pose = Figura.mezcla(Figura.quieto(_t), pose, smoothstep(0.0, 0.3, t))
	var fin := (m.raiz.size() - m.cero) / m.fps
	pose = Figura.mezcla(pose, Figura.quieto(_t), smoothstep(fin - 0.35, fin, tb))
	if acc.que == "remate" and acc.resultado != "gol" and tb > acc.t_final + 0.1:
		pose = Figura.mezcla(pose, Figura.bajon(tb - acc.t_final - 0.1), smoothstep(0.1, 0.4, tb - acc.t_final))
		yo.gesto("pena" if acc.resultado != "palo" else "bronca")
	elif tb < 0.15:
		yo.gesto("foco" if tb < -0.05 else "esfuerzo")
	yo.poner(pose)
	# El empeine acompaña a la pelota mientras la toca.
	var pie: Vector3 = acc.desde - rumbo * 0.17 + rumbo * clampf(tb * 9.0, 0.0, 0.3) + Vector3(0, 0.03 + clampf(tb, 0.0, 0.05) * 2.0, 0)
	yo.alcanzar("tI", pie, smoothstep(-0.05, -0.005, tb) * (1.0 - smoothstep(0.015, 0.07, tb)))
	if tb < acc.t_final:
		yo.ojear(bola, 1.0 if tb < 0.0 else smoothstep(0.1, 0.35, tb))


## La estela son posiciones pasadas del mismo camino: también sale en la repetición.
func _dibujar_estela(tb: float) -> void:
	_estela.visible = acc.que == "remate" and tb > 0.0 and tb < acc.t_final + 0.25
	if not _estela.visible:
		return
	var mm := _estela.multimesh
	for i in mm.instance_count:
		var u := 1.0 - float(i) / mm.instance_count
		var p := _en_camino(clampf(tb - 0.009 * (i + 1), 0.0, acc.t_final))
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * (0.12 + 0.6 * u)), p))
		mm.set_instance_color(i, Color(1, 1, 1, 0.2 * u * u))


func _camara_accion() -> void:
	var tb: float = reloj - acc.arranque
	if acc.que == "remate":
		# Acompaña a la pelota: se adelanta detrás de ella y la mantiene en cuadro.
		var u := smoothstep(0.0, 1.0, clampf(tb / 1.0, 0.0, 1.0))
		var va := Vector3(pelota.position.x - acc.desde.x, 0, minf(0.0, maxf(pelota.position.z, 0.0) - acc.desde.z))
		var ojo := _cam_a.origin + va * 0.34 * u + Vector3(0, -0.9 * u, 0)
		var mira := Vector3(pelota.position.x * 0.45, lerpf(0.9, 1.2, u), minf(0.0, pelota.position.z))
		var quiere := Transform3D(Basis(), ojo).looking_at(mira)
		camara.transform = Transform3D(_cam_a.basis.slerp(quiere.basis, u * 0.85), ojo)
		camara.fov = lerpf(_fov_a, _fov_a * 0.88, u)
	else:
		var u := smoothstep(0.0, 1.0, clampf(tb / 1.1, 0.0, 1.0))
		var mira := _cam_a.looking_at(Vector3(pelota.position.x * 0.45, 0.9, pelota.position.z * 0.45))
		camara.transform = _cam_a.interpolate_with(mira, u * 0.6)
	_golpe = move_toward(_golpe, 0.0, get_process_delta_time() * 4.0)
	if _golpe > 0.0:
		camara.transform = camara.transform.translated_local(Vector3(sin(reloj * 91.0), cos(reloj * 77.0), 0) * 0.035 * _golpe)


func _camara_repeticion() -> void:
	var lado := signf(acc.cruce.x) if absf(acc.cruce.x) > 0.2 else 1.0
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
	if not acc.has("quedo"):
		acc.quedo = f.position
	var a := _dir(acc.desde)
	var lado := Vector3(a.z, 0, -a.x)
	var corre := Figura.corre_festejo(cual)
	var rec := minf(t, 0.55 + 0.25) * corre + maxf(0.0, t - 0.8) * corre * (0.15 if cual == "rodillas" else 0.7)
	f.position = acc.quedo - a * rec
	f.rotation.y = atan2(a.x, a.z)
	f.poner(Figura.festejo(cual, t))
	f.gesto("grito" if cual != "estatua" else "foco")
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
	_angulo_rep = randi() % 3
	_avisos = _armar_avisos()
	estado = REPETICION
	aviso.emit("REPETICIÓN", "rep")


func _fin() -> void:
	estado = NADA
	_estela.visible = false
	terminada.emit({acc = acc, resultado = acc.resultado, mio = dueno == 0, asistencia = acc.resultado == "gol" and dueno != 0 and ultimo_pase == 0})
