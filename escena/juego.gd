class_name Juego
extends Node3D
## Muestra una situación, escucha el trazo y reproduce la acción resuelta.
## Todo lo que se ve durante una acción es función del tiempo `reloj`.

signal aviso(texto: String, tono: String)
signal terminada(resultado: Dictionary)
signal pista(texto: String)
signal fallada(resultado: String) ## se puede rebobinar: espera a rebobinar() o seguir()
signal rebobinando(empieza: bool)
signal elogio(texto: String, lugar: Vector3) ## una jugada bien hecha, para decirlo ahí mismo
signal atajada(que: String) ## terminó una llegada del rival: "gol", "atajada", "palo" o "afuera"
signal escena(que: String) ## un gol de otro: "gol" cuando entra, "fin" cuando termina

enum {NADA, ESPERA, ACCION, ACOMODA, FESTEJO, REPETICION, ENTRADA, DECIDE, REBOBINA, ESCENA, ATAJA}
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
var fondo: Array = [] ## los que completan los equipos lejos de la jugada: {fig, pos, mio}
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
var _pico := 0.0 ## la potencia más alta del trazo: frenar al final para apuntar casi no la baja
var _dibujando := false
var _cam_a := Transform3D()
var _cam_b := Transform3D()
var _fov_a := 45.0
var _fov_b := 45.0
var _angulo_rep := 0
var _t := 0.0
var equipo := {}
var rival := {}
var _marcas: Array[MeshInstance3D] = []
var _acecha: MeshInstance3D ## el aro del que te viene a marcar
var _polvo := CPUParticles3D.new()
var _golpe := 0.0 ## sacudida de cámara
var con_entrada := DisplayServer.get_name() != "headless"
var _desde_pelota := Vector3.ZERO
var _desde_ojo := Vector3.ZERO
var _tl := 0.0 ## tiempo de la jugada: corre normal en la acción y lento mientras se dibuja
var _dj := 0.0 ## cuánto avanzó ese tiempo en este cuadro
var rebobinadas := 0 ## cuántas quedan; -1 = las que quieras
var _cinta: Array = [] ## cada cuadro desde el último trazo: para la repetición y para rebobinar
var _antes_del_trazo := {}
var _desde_toque := Vector3.ZERO
var _toque_final := Vector3.ZERO
var volea := false ## la pelota viene en el aire y se pega sin que pique
var _tarda_acomodo := ACOMODARSE
var _paneo := 0.0 ## cuánto giró la vista el dedo mientras se decide
var _paneando := false
var _foco := Vector3.ZERO
var _cuadros := 0
var tras_gol := "" ## qué sigue al gol: "" festejo y repetición; "corto" medio festejo; "portada" avisa enseguida y repite hasta cortar()
var foto: ImageTexture ## tu último gol, para la tapa del diario
var _sube := 0.0 ## cuánto se corre el cuadro porque la tapa del diario ocupa una parte
var _fuera_de_escena := {} ## lo que se guarda mientras se muestra un gol de otro
var con_rebote := true ## si el arquero la da, la jugada sigue
var con_apuro := false ## mientras pensás, la marca se acerca y el arquero achica (en El Camino, nunca)
var caido := {} ## el arquero en el piso después del primer tiro: {paso, mano, s}
var _ataja := {} ## la llegada del rival que hay que atajar: {tipo, dificultad, extra, listo, engaño}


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
	for i in 5:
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
		if i != dueno and n < 5:
			_marcas[n].position = gente[i].fig.position * Vector3(1, 0, 1) + Vector3(0, 0.03, 0)
			_marcas[n].visible = estado == ESPERA and _abierta()
			n += 1
	while n < 5:
		_marcas[n].visible = false
		n += 1
	if _acecha == null:
		_acecha = _marcas[0].duplicate()
		_acecha.material_override = _marcas[0].material_override.duplicate()
		_acecha.material_override.albedo_color = Color("ff5a45")
		add_child(_acecha)
	_acecha.visible = estado == ESPERA and _aprieta >= 0 and _aprieta < rivales.size()
	if _acecha.visible:
		_acecha.position = rivales[_aprieta].fig.position * Vector3(1, 0, 1) + Vector3(0, 0.03, 0)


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
		apellido = apellido(jugador.get("nombre", "")), peinado = jugador.get("peinado", "corto"), barba = jugador.get("barba", 0), cara = jugador.get("cara", 0)})
	return out


## Lo que va en la espalda: la última palabra del nombre.
static func apellido(nombre: String) -> String:
	var partes := nombre.strip_edges().split(" ", false)
	return partes[-1].to_upper().left(12) if partes.size() else ""


## Cada número de cada club tiene siempre la misma cara.
func _otro(club: Dictionary, n: int) -> Dictionary:
	var dado := RandomNumberGenerator.new()
	dado.seed = hash("%s %d" % [club.get("nombre", club.c1), n])
	var out := Figura.rostro(dado)
	out.merge(ropa(club))
	out.merge({numero = n, simple = not cancha.sombras, bot1 = ["1b1b1f", "f4f4f0", "e8f048", "ff4b3e", "3dc4ff"][dado.randi() % 5], bot2 = ["ffffff", "1b1b1f", "1b1b1f", "ffffff", "ffffff"][dado.randi() % 5]})
	return out


func atributos() -> Dictionary:
	return Partida.atributos() if at_fijo.is_empty() else at_fijo


## Deja la cancha vacía, esté pasando lo que esté pasando.
func cortar() -> void:
	estado = NADA
	_volver_a_casa()
	tras_gol = ""
	_estela.visible = false
	_avisos.clear()
	_sube = 0.0
	limpiar()


func limpiar() -> void:
	for g in gente + rivales + fondo:
		g.fig.queue_free()
	fondo.clear()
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
	volea = false
	_paneo = 0.0
	caido = {}
	if s.has("semilla"):
		azar.seed = s.semilla
	cancha.red_quieta()
	pelota.position = s.pelota
	_pelota_malla.quaternion = Quaternion.from_euler(Vector3(0.4, 0.7, 0.2))
	var yo := Figura.new(equipo if _fuera_de_escena.is_empty() else _otro(equipo, 9))
	add_child(yo)
	gente.append({fig = yo, pos = Vector3.ZERO, numero = equipo.get("numero", 10)})
	for i in s.amigos.size():
		var f := Figura.new(_otro(equipo, _numeros()[i]))
		add_child(f)
		gente.append({fig = f, pos = s.amigos[i], numero = _numeros()[i]})
	for i in s.rivales.size():
		var f := Figura.new(_otro(rival, 2 + i))
		add_child(f)
		var r: Dictionary = s.rivales[i]
		r.fig = f
		rivales.append(r)
	for i in s.get("fondo", []).size():
		var q: Dictionary = s.fondo[i]
		var f := Figura.new(_otro(equipo if q.mio else rival, (_numeros()[4 + i / 2 % 5] if q.mio else 9 + i / 2)))
		add_child(f)
		fondo.append({fig = f, pos = q.pos, mio = q.mio})
	var uno := _otro(rival, 1)
	uno.merge({c1 = _de_arquero(), c2 = "20222a", c3 = "20222a", dibujo = 0, short = "20222a", medias = "20222a", tinta = "20222a", guantes = "f4f4f0"}, true)
	arquero = Figura.new(uno)
	add_child(arquero)
	base_arquero = Arquero.lugar(s.pelota, s.sale)
	for g in gente + rivales + fondo:
		g.fig.position = g.pos * Vector3(1, 0, 1)
	_ubicar_dueno()
	_echar_a_correr()
	if _ataja.size():
		_tras_el_arco(true)
		_a_camara(_camara_arco(), _fov_arco())
		if con_entrada:
			_entrar()
			pista.emit(CONSEJO)
		else:
			_largar()
		return
	_a_camara(_camara_juego(), _fov())
	if con_entrada:
		_entrar()
	else:
		_esperar()
		_dibujar_quietos()


## El buzo que menos se parece a las dos camisetas.
func _de_arquero() -> String:
	var mejor := ""
	var mayor := -1.0
	for k in ["f2b705", "2a9d5c", "ff7a1a", "3dc4ff", "d64ba0"]:
		var c := Color(k)
		var cerca := 9.0
		for x: String in [equipo.c1, rival.c1, equipo.c2]:
			var d := Color(x)
			cerca = minf(cerca, Vector3(c.r - d.r, c.g - d.g, c.b - d.b).length())
		if cerca > mayor + 0.12:
			mayor = cerca
			mejor = k
	return mejor


## Los números de los compañeros, sin repetir el tuyo.
func _numeros() -> Array:
	return [7, 9, 11, 8, 5, 6, 3, 2, 4, 14].filter(func(n): return n != int(equipo.get("numero", 10)))


# --- La jugada antes de dibujar ---

func _parado() -> bool:
	return sit.get("tipo", "") in ["libre", "penal"]


## A cada uno le toca una corrida: se lo ve llegar hacia el lugar donde la pelota lo va a encontrar.
func _echar_a_correr() -> void:
	for i in gente.size():
		var g: Dictionary = gente[i]
		var al_arco: Vector3 = (Vector3(g.pos.x * 0.35, 0, 0) - g.pos).normalized()
		g.pica = Vector3.ZERO if i == dueno or _parado() else al_arco * 2.6
	for i in rivales.size():
		var r: Dictionary = rivales[i]
		# Retroceden mirando la pelota.
		r.pica = Vector3.ZERO if r.get("barrera", false) or _parado() else Vector3(0.4 if i % 2 else -0.4, 0, -0.9)


## Lleva a alguien hacia `meta` con aceleración de persona. `tarda`: en cuánto querría llegar.
func _ir(g: Dictionary, meta: Vector3, tarda: float, tope := 5.6, fuerza := 11.0) -> void:
	var falta: Vector3 = (meta - g.fig.position) * Vector3(1, 0, 1)
	var quiere := (falta / maxf(0.09, tarda)).limit_length(tope)
	g.v = (g.get("v", Vector3.ZERO) as Vector3).move_toward(quiere, fuerza * _dj)
	g.fig.position += g.v * _dj


## La jugada llega en vivo: todos corriendo, la pelota rodando y la cámara que baja a su lugar.
func _entrar() -> void:
	reloj = 0.0
	estado = ENTRADA
	_estela.visible = false
	pista.emit("")
	var a := _atras()
	var der := Vector3(a.z, 0, -a.x)
	var lado := 1.0 if pelota.position.x <= 0.0 else -1.0
	# Del lado donde no haya un rival que tape.
	var tapan := func(s: float) -> int:
		return rivales.filter(func(r): return (r.pos + r.pica * -1.0 - pelota.position - a * 2.0).dot(der * s) > 0.5 and r.pos.distance_to(pelota.position) < 9.0).size()
	if tapan.call(lado) > tapan.call(-lado):
		lado = -lado
	_desde_pelota = pelota.position if _parado() else pelota.position + a * 4.6 + der * 0.5
	# De perfil y a la altura del jugador; en la pelota parada, de frente.
	_desde_ojo = a * 0.9 + der * lado * 4.6 + Vector3(0, 0.35, 0) if not _parado() else a * -4.2 + der * lado * 2.4 + Vector3(0, 0.1, 0)


const VIENE := 3.4 ## m/s a los que llegan los compañeros
const FRENTE := -0.15 ## en qué punto de su carrera queda el que patea cuando el tiempo se frena


func _ver_entrada(t: float) -> void:
	var u := clampf(t / ENTRA, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - u, 2.2)
	var resta := maxf(0.0, ENTRA - t)
	var p: Vector3 = _desde_pelota.lerp(sit.pelota, e)
	for i in gente.size():
		var g: Dictionary = gente[i]
		if i == dueno:
			_ver_llegada(t - ENTRA + FRENTE)
			continue
		var dir: Vector3 = g.pica.normalized()
		g.v = dir * VIENE
		g.fig.position = g.pos - g.pica - dir * VIENE * resta
		g.fig.andar(_dj, p if _parado() else g.fig.position + dir, 0.0, _t + i * 1.7)
		g.fig.ojear(p)
	for i in rivales.size():
		var r: Dictionary = rivales[i]
		r.v = r.pica.normalized() * 1.7
		r.fig.position = r.pos - r.pica - r.v * resta
		_pose_rival(r, i, p)
	_ver_fondo(p)
	arquero.position = base_arquero + Vector3(0, 0, -resta * 0.2)
	arquero.guardia(_dj, p, _t)
	arquero.ojear(p)
	var rueda := p - pelota.position
	_pone_pelota(p)
	_rodar(rueda)
	if _ataja.size():
		# Se los ve venir desde el arco.
		camara.transform = _cam_a.translated_local(Vector3(0, 0.0, 1.6) * (1.0 - smoothstep(0.0, 0.9, u)))
		return
	# Sigue al jugador y termina exactamente en la cámara de dibujar, sin torcer el horizonte.
	var c := smoothstep(0.15, 0.95, u)
	var gira := smoothstep(0.5, 1.0, u) # la mira se queda con el jugador hasta el final del recorrido
	var foco: Vector3 = gente[dueno].fig.position.lerp(p, 0.35) * Vector3(1, 0, 1) + Vector3(0, 0.95, 0)
	var ojo := (foco + _desde_ojo).lerp(_cam_a.origin, c) + Vector3(_desde_ojo.x, 0, _desde_ojo.z).normalized() * sin(PI * c)
	camara.transform = Transform3D(Basis(), ojo).looking_at(foco.lerp(_cam_a.origin - _cam_a.basis.z * 9.0, gira))
	camara.fov = lerpf(_fov_a * 0.92, _fov_a, c)
	if _parado():
		# Pelota parada: primero la cara del que va a patear; después, corte a la cámara de juego.
		if u < 0.55:
			camara.transform = Transform3D(Basis(), foco + _desde_ojo * (1.0 - u * 0.25)).looking_at(foco)
			camara.fov = _fov_a * 0.85
		else:
			camara.transform = _cam_a.translated_local(Vector3(0, 0.25, 0.9) * (1.0 - smoothstep(0.55, 1.0, u)))
			camara.fov = _fov_a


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
		yo.poner(Figura.mezcla(m.pose(t), Figura.correr((t - ini) * TAU / Figura.CICLO), smoothstep(ini + 0.25, ini, t)))
	yo.gesto("foco")
	gente[dueno].pos = yo.position


## La pelota de la próxima acción (en la entrada todavía viene rodando).
func sit_pelota() -> Vector3:
	return sit.pelota if estado == ENTRADA else pelota.position


func _golpe_de(que: String, fuerza: float) -> Mocion:
	return Figura.golpe(que, fuerza, _parado())


func _arranque(que: String) -> float:
	if que == "conducir":
		return 0.3
	if sit.get("tipo", "") == "rebote":
		return 0.42
	if volea:
		return 0.24
	return 1.15 if _parado() else (0.5 if que == "remate" else 0.42)


## Un rival mientras no pasa nada con él: en guardia, acomodándose con pasos cortos y mirando la pelota.
func _pose_rival(r: Dictionary, i: int, bola: Vector3) -> void:
	if r.get("fuera", false):
		_ver_gambeteado(r, i, 0.0, bola)
		return
	if r.get("barrera", false):
		r.fig.andar(_dj, bola, 0.0, _t + i, Figura.barrera(_t + i), 1.0)
	else:
		r.fig.andar(_dj, bola, 0.0 if _parado() else 0.7, _t + i)
	r.fig.ojear(bola)


func _esperar() -> void:
	estado = ESPERA
	_aprieta = -1
	reloj = 0.0
	_estela.visible = false
	_dibujando = false
	_puntos.clear()
	_paneo = 0.0
	_paneando = false
	pista.emit(_consigna())


## Qué se puede hacer ahora, en pocas palabras.
func _consigna() -> String:
	if leccion().size():
		return leccion()[0]
	match sit.tipo:
		"libre": return "Tiro libre: por arriba de la barrera o con comba"
		"penal": return "Penal: elegí el palo"
		"rebote": return "¡Quedó viva! Pegale"
		"mano": return "Mano a mano: definí" if base_arquero.z < SALIDO else PICALA
		"jugada":
			if volea:
				return "¡Te cae de volea! Pegale"
			if pases == 0 and sit.has("centro"):
				return "Tirá el centro al área"
			if Vector2(pelota.position.x, pelota.position.z).length() < 15.0:
				return "Pateá o buscá el pase"
			if pases > 0:
				return "Seguila: pase, gambeta o tiro"
			return "Pase, gambeta o tiro"
	return "Dibujá el tiro desde la pelota"


## Lo que enseña este toque, si el nivel enseña algo: [qué decir, hacia dónde, comba, potencia].
func leccion() -> Array:
	var l: Array = sit.get("leccion", []) if sit.tipo != "rebote" else []
	return l[pases] if pases < l.size() else []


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


func _abierta() -> bool:
	return sit.get("tipo", "") == "jugada"


## Para decidir: abierta y alta, lo justo para que entren el arco y todos los que pueden recibir.
func _camara_juego() -> Transform3D:
	if not _abierta():
		return _camara_cerca(pelota.position)
	var a := _atras()
	var suelo := pelota.position * Vector3(1, 0, 1)
	var entran: Array = [Vector3(-3.7, 0, 0), Vector3(3.7, 0, 0)]
	for i in gente.size():
		if i != dueno:
			entran.append_array([gente[i].pos, gente[i].pos - gente[i].get("pica", Vector3.ZERO)])
	var medio := tan(deg_to_rad(_fov()) * 0.5) * (1.0 if _vertical() else get_viewport().get_visible_rect().size.aspect())
	var tr := Transform3D()
	for k in 13:
		var lejos := 8.0 + k * 0.5
		var ojo := suelo + a * lejos + Vector3(0, lejos * (0.95 if _vertical() else 0.6), 0)
		tr = Transform3D(Basis(), ojo).looking_at(suelo.lerp(Vector3.ZERO, 0.4))
		var inv := tr.affine_inverse()
		if entran.all(func(p: Vector3):
				var l: Vector3 = inv * p
				return absf(l.x) + 0.8 < -l.z * medio):
			break
	return tr


## De cerca, atrás del que la tiene. En vertical el arco va arriba y la pelota abajo: deja lugar para dibujar.
func _camara_cerca(p: Vector3) -> Transform3D:
	var a := Vector3(p.x, 0, p.z).normalized()
	var ojo := p * Vector3(1, 0, 1) + a * (6.2 if _vertical() else 8.2) + Vector3(0, 3.6 if _vertical() else 3.1, 0)
	var tr := Transform3D(Basis(), ojo).looking_at(Vector3(p.x * 0.12, -0.4 if _vertical() else 0.9, 0))
	return tr.rotated_local(Vector3.RIGHT, -0.085) if _vertical() else tr


func _fov() -> float:
	if not _vertical():
		return 38.0
	return {mano = 44.0, penal = 42.0, jugada = 43.0}.get(sit.get("tipo", ""), clampf(rad_to_deg(2.0 * atan(6.0 / (pelota.position.length() + 5.0))), 30.0, 46.0))


## Gira la vista alrededor de la pelota para mirar a los costados antes de decidir.
func _panear(dx: float) -> void:
	_paneo = clampf(_paneo + dx * 0.0022, -0.7, 0.7)
	var b := pelota.position
	var q := Basis(Vector3.UP, _paneo)
	camara.transform = Transform3D(q * _cam_a.basis, b + q * (_cam_a.origin - b))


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
			if _ataja.size() and estado in [ENTRADA, ATAJA]:
				if estado == ATAJA and reloj > acc.arranque + acc.t_final + 0.6:
					_fin_atajada()
				elif not _ataja.listo:
					_dibujando = true
					_puntos = PackedVector2Array([e.position])
				return
			if estado == ENTRADA and reloj > 0.2:
				_fin_entrada()
			if estado == ESPERA:
				if e.position.distance_to(camara.unproject_position(pelota.position)) < 120.0:
					_dibujando = true
					_puntos = PackedVector2Array([e.position])
					_desde_ms = Time.get_ticks_msec()
					_pico = 0.0
				else:
					_paneando = _abierta()
			elif estado == ESCENA:
				if reloj > 0.3:
					_fin_escena()
			elif estado == FESTEJO or estado == REPETICION:
				_saltear()
		elif _paneando:
			_paneando = false
		elif _dibujando:
			_dibujando = false
			_puntos.append(e.position)
			if _ataja.size():
				_tirarse(_punto_arco(_puntos[0], e.position))
			else:
				_soltar()
	elif e is InputEventMouseMotion and _paneando and estado == ESPERA:
		_panear(e.relative.x)
	elif e is InputEventMouseMotion and _dibujando:
		if e.position.distance_to(_puntos[-1]) > 3.0:
			_puntos.append(e.position)
			if _ataja.is_empty():
				_previa()


func _fin_entrada() -> void:
	_pone_pelota(sit.pelota)
	if _ataja.size():
		_largar()
		return
	_a_camara(_cam_a, _fov_a)
	_esperar()
	_dibujar_quietos()


func _alto() -> float:
	return get_viewport().get_visible_rect().size.y


func _leer() -> Dictionary:
	var seg := (Time.get_ticks_msec() - _desde_ms) / 1000.0
	var t := Trazo.leer(_puntos, seg, _alto())
	if t.valido and seg > 0.12:
		if _puntos[0].distance_to(_puntos[-1]) > _alto() * 0.12:
			_pico = maxf(_pico, t.potencia)
		t.potencia = maxf(t.potencia, _pico * 0.9)
	return t


## Qué quiso hacer el trazo que termina en `fin`: en el arco es tiro; cerca de los pies, gambeta; en el resto de la cancha, pase.
func clasificar(fin: Vector2) -> Dictionary:
	var pelea: bool = sit.tipo == "jugada"
	if pelea:
		var mejor := -1
		var menor := 52.0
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
			return {que = "pase", a = mejor, destino = gente[mejor].pos, espacio = false}
	var o := camara.project_ray_origin(fin)
	var dir := camara.project_ray_normal(fin)
	if dir.y < -0.001:
		var g := o + dir * (-o.y / dir.y)
		var pies := pelota.position * Vector3(1, 0, 1)
		var al_ras := g.z > 0.0 and g.z < 2.6 and absf(g.x) < 4.6
		if sit.tipo in ["jugada", "mano"] and g.z > (0.6 if pelea else 3.0) and not al_ras:
			var d := g.distance_to(pies)
			var tope := Jugada.alcance_conduccion(atributos())
			if d < tope + (1.0 if pelea else 2.5) and g.z < pies.z + 1.0 and pases < 5 and not volea:
				return {que = "conducir", destino = pies + (g - pies).limit_length(tope)}
			if pelea and absf(g.x) < 32.0:
				var quien := Jugada.quien_llega(g, gente.map(func(x): return x.pos), dueno)
				if quien >= 0:
					return {que = "pase", a = quien, destino = g, espacio = true}
				return {que = "nada"}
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
	return {que = "remate", destino = Jugada.afinar(Vector3(clampf(q.x, -14, 14), clampf(q.y, 0.16, 8.0), 0), pelota.position.distance_to(q))}


## A quién deja pagando una corrida: [rival, lado] o [] si no hay nadie cerca.
func _gambetea(destino: Vector3) -> Array:
	var p := pelota.position * Vector3(1, 0, 1)
	for r in rivales:
		if r.get("fuera", false):
			continue
		var q: Vector3 = Geometry3D.get_closest_point_to_segment(r.pos, p, destino)
		if q.distance_to(r.pos) < Jugada.GAMBETA and q.distance_to(p) > 0.5:
			var der := (camara.global_basis.x * Vector3(1, 0, 1)).normalized()
			return [r, "derecha" if (q - r.pos).dot(der) > 0.0 else "izquierda"]
	return []


func _previa() -> void:
	var trazo := _leer()
	var que := clasificar(_puntos[-1])
	var guia := PackedVector2Array()
	if que.que == "remate" and Partida.mejora("m_ojo") and trazo.valido:
		var at := atributos()
		var b := Jugada.vaselina(pelota.position, que.destino * Vector3(1, 0, 1) + Vector3(0, 1.25, 0), que.destino.y) if Jugada.es_vaselina(pelota.position, que.destino, trazo) else Jugada.lanzar(pelota.position, que.destino, trazo, at)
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
		var rotulo := ""
		dibujo.recibe = -1
		if que.que == "pase":
			dibujo.recibe = que.a
			dibujo.cita = que.destino if que.espacio else Vector3.INF
			rotulo = ("Al espacio para el %d" if que.espacio else "Pase al %d") % gente[que.a].numero
			if nombre == "pase_alto":
				rotulo = "Centro al %d" % gente[que.a].numero if absf(pelota.position.x) > 12.0 else rotulo + ", por arriba"
		elif que.que == "conducir":
			var g := _gambetea(que.destino)
			rotulo = "Gambeta por la " + g[1] if g.size() else "Conducir"
			if Jugada.conducir(pelota.position, que.destino, atributos(), rivales).corta >= 0:
				rotulo = "Ahí te la saca"
		elif que.que == "remate" and volea:
			rotulo = "Volea"
		elif que.que == "remate" and Jugada.es_vaselina(pelota.position, que.destino, trazo):
			rotulo = "Vaselina"
		elif que.que == "remate" and sit.tipo == "libre":
			if not Jugada.choca_barrera(Jugada.lanzar(pelota.position, que.destino, trazo, atributos()), rivales).is_empty():
				rotulo = "Por arriba de la barrera" if que.destino.y >= Jugada.ARRIBA else "Va a la barrera"
		dibujo.mostrar(_puntos, nombre, trazo, guia, rotulo)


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
	_guardar_momento()
	var at := atributos()
	match que.que:
		"remate":
			var datos: Dictionary = sit.arquero.duplicate()
			datos.memoria = memoria
			acc = Jugada.remate(pelota.position, que.destino, trazo, at, datos, base_arquero, rivales, azar)
			acc.rebote = Jugada.rebote(acc, gente.map(func(g): return g.pos), dueno, rivales) if con_rebote and sit.tipo != "rebote" else {}
			if acc.t_mano < 50.0:
				memoria.append(acc.cruce)
		"pase":
			acc = Jugada.pase(pelota.position, que.destino + _atras_de(que.destino) * -0.45, trazo, at, rivales, Jugada.reaccion_rival(sit.dificultad), gente[que.a].pos)
			acc.a = que.a
			if acc.corta == -1:
				# Ahí la va a encontrar: de volea, llega ya perfilado para pegarle.
				var fin: Vector3 = acc.camino[-1] * Vector3(1, 0, 1)
				var va: Vector3 = (fin - gente[que.a].pos) * Vector3(1, 0, 1)
				gente[que.a].pos = fin + _perfilado(fin, 0.24 - FRENTE) if Jugada.es_volea(acc) else fin + (-va.normalized() * 0.35 if va.length() > 1.0 else -_dir(fin) * -0.4)
				gente[que.a].pica = va.limit_length(2.6) if va.length() > 1.5 else gente[que.a].pica
			acc.reac = Jugada.reaccion_rival(sit.dificultad)
		"conducir":
			acc = Jugada.conducir(pelota.position, que.destino, at, rivales)
	_alistar(que.que, trazo)
	reloj = 0.0
	estado = ACCION
	_avisos = _armar_avisos()
	_cam_a = camara.transform
	_fov_a = camara.fov


## Lo que hace falta para mostrar la acción ya resuelta en `acc`.
func _alistar(que: String, trazo: Dictionary) -> void:
	acc.que = que
	acc.curva = trazo.curva
	acc.desde = pelota.position
	acc.pateador = gente[dueno].pos
	acc.arranque = _arranque(que)
	acc.fuerza = trazo.potencia if que == "remate" else trazo.potencia * 0.35
	var sale: Vector3 = acc.camino[mini(4, acc.camino.size() - 1)] - acc.camino[0]
	acc.rumbo = Vector3(sale.x, 0, sale.z).normalized() if Vector2(sale.x, sale.z).length() > 0.001 else -_atras()
	acc.giro = gente[dueno].fig.rotation.y
	if acc.que == "remate" and acc.red >= 0.0:
		acc.golpe_red = acc.camino[mini(int(acc.red / Vuelo.PASO) + 4, acc.camino.size() - 1)]


## Dónde está parado, respecto de la pelota, el que le va a pegar dentro de `falta` segundos.
func _perfilado(p: Vector3, falta: float) -> Vector3:
	return Figura.golpe("remate", 0.7).lugar(-falta).rotated(Vector3.UP, atan2(_dir(p).x, _dir(p).z)) * Vector3(1, 0, 1)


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
		if acc.corta != -1:
			out.append([i + acc.t_final, "uh", 1.1])
		elif acc.get("pasados", {}).size():
			out.append([i + acc.pasados.values().min() + 0.25, "ole", 1.0])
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

## Cuánto levanta a la gente lo que está pasando: 0 en el medio, 1 con la pelota viajando al arco.
func _peligro() -> float:
	var cerca := 1.0 - smoothstep(8.0, 34.0, pelota.position.z)
	match estado:
		ESPERA, DECIDE, ACOMODA:
			return 0.25 + 0.5 * cerca
		ATAJA:
			return 1.0
		ACCION, ESCENA:
			return 1.0 if acc.get("que", "") == "remate" and reloj >= acc.get("arranque", 0.0) else 0.35 + 0.5 * cerca
	return 0.0

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	_t += dt
	var ritmo: float = {ESPERA: lerpf(1.0, LENTO, smoothstep(0.0, 0.4, reloj)), DECIDE: 0.3}.get(estado, 1.0) if estado != ATAJA else _ritmo_ataja()
	_dj = dt * ritmo
	cancha.aliento = Sonido.aliento
	Sonido.peligro = _peligro()
	if pausa or estado == NADA:
		if estado == NADA:
			for m in _marcas:
				m.visible = false
			if _acecha:
				_acecha.visible = false
		return
	_tl += _dj
	_cuadros += 1
	_marcar()
	if estado in [ESPERA, ACCION, ACOMODA, FESTEJO, ESCENA, ATAJA]:
		_ver_fondo(pelota.position)
	match estado:
		ENTRADA:
			reloj += dt
			_ver_entrada(reloj)
			if reloj >= ENTRA:
				_fin_entrada()
		ESPERA:
			reloj += dt
			if con_apuro and not _parado():
				_apurar(dt)
			_dibujar_quietos()
		ACCION:
			reloj += dt
			_ver(reloj)
			_camara_accion()
			_grabar(dt)
			while _avisos.size() and _avisos[0][0] <= reloj:
				var a: Array = _avisos.pop_front()
				if a[1] == "ole":
					cancha.euforia(0.5)
					Sonido.toca("aplauso", 1.15)
					continue
				Sonido.toca(a[1], a[2])
				if a[1] in ["patada", "pique"]:
					_volar_pasto()
				if a[1] == "patada":
					_golpe = 0.4 + 0.6 * acc.fuerza
				if a[1] == "palo" and acc.resultado == "palo":
					Sonido.relata(Relator.momentos(acc), 0.35)
				if a[1] == "gol":
					if tras_gol == "portada":
						_sacar_foto()
					cancha.euforia(1.4)
					Sonido.callar(3.2)
					_anunciar()
			if acc.get("rebote", {}).size():
				if reloj >= acc.arranque + acc.rebote.t:
					_agarrar_rebote()
			elif reloj >= acc.arranque + acc.t_final:
				if not acc.get("dicho", false) and acc.get("resultado") != "gol":
					_anunciar()
				_cerrar_accion()
		ACOMODA:
			reloj += dt
			_acomodar(clampf(reloj / _tarda_acomodo, 0.0, 1.0))
			_grabar(dt)
		FESTEJO:
			reloj += dt
			_ver(acc.arranque + acc.t_final + 1.0 + reloj)
			_festejar(reloj)
			_correr_cuadro(0.58)
			if reloj > (1.5 if tras_gol == "corto" else 3.0):
				_despues_del_festejo()
		REPETICION:
			reloj += dt * 0.42
			_pasar_cinta(_cuadro_en(1, reloj))
			_camara_repeticion()
			_correr_cuadro(0.34)
			if _avisos.size() and _avisos[0][0] <= reloj:
				var a: Array = _avisos.pop_front()
				if a[1] in ["patada", "red", "palo", "pique"]:
					Sonido.toca(a[1], 0.6)
			if reloj > acc.arranque + acc.t_final + 0.75 or _cinta.is_empty() or reloj >= _cinta[-1][1]:
				if tras_gol == "portada" and _cinta.size():
					_angulo_rep = (_angulo_rep + 1) % 3
					reloj = maxf(0.0, acc.arranque - 0.3)
				else:
					_fin()
		ATAJA:
			reloj += _dj
			_atajando()
		DECIDE:
			if acc.que != "marca":
				reloj += _dj
				_ver(reloj)
		REBOBINA:
			_rebobinar_cuadro(dt)
		ESCENA:
			reloj += dt
			_ver(reloj)
			_camara_escena()
			while _avisos.size() and _avisos[0][0] <= reloj:
				var a: Array = _avisos.pop_front()
				if a[1] == "gol":
					escena.emit("gol")
				elif a[1] != "uh":
					Sonido.toca(a[1], a[2])
			if reloj > acc.arranque + acc.t_final + 2.4:
				_fin_escena()


# --- Cinta ---

## Cada cuadro: [segundo de cinta, reloj de la acción, pelota, giro de la pelota, cámara, fov, fotos de todos].
func _grabar(dt: float) -> void:
	if _cinta.size() > 1500:
		return
	var fotos := []
	for f: Figura in _todos():
		fotos.append(f.foto())
	_cinta.append([(_cinta[-1][0] + dt) if _cinta.size() else 0.0, reloj, pelota.position, _pelota_malla.quaternion, camara.transform, camara.fov, fotos])


func _todos() -> Array:
	return (gente + rivales + fondo).map(func(g): return g.fig) + [arquero]


## En qué cuadro (con decimales) está el valor `x` de la columna `col`.
func _cuadro_en(col: int, x: float) -> float:
	var a := 0
	var b := _cinta.size() - 1
	while b - a > 1:
		var m := (a + b) / 2
		if _cinta[m][col] <= x:
			a = m
		else:
			b = m
	if b <= a:
		return a
	return a + clampf((x - _cinta[a][col]) / maxf(0.0001, _cinta[b][col] - _cinta[a][col]), 0.0, 1.0)


func _pasar_cinta(n: float, con_camara := false) -> void:
	if _cinta.is_empty():
		return
	var a: Array = _cinta[clampi(int(n), 0, _cinta.size() - 1)]
	var b: Array = _cinta[clampi(int(n) + 1, 0, _cinta.size() - 1)]
	var u := n - floorf(n)
	var todos := _todos()
	for i in todos.size():
		todos[i].pasar(a[6][i], b[6][i], u)
	var r := lerpf(a[1], b[1], u)
	if acc.que == "remate" and b[1] >= a[1]:
		# La pelota sale del camino exacto, más fino que la cinta, salvo que ya esté en las manos.
		_pone_pelota(a[2].lerp(b[2], u) if acc.agarra else _en_camino(maxf(0.0, r - acc.arranque)))
		_ver_red(r - acc.arranque)
	else:
		_pone_pelota(a[2].lerp(b[2], u))
	_pelota_malla.quaternion = a[3].slerp(b[3], u)
	if con_camara:
		camara.transform = a[4].interpolate_with(b[4], u)
		camara.fov = lerpf(a[5], b[5], u)


# --- Rebobinar ---

## Lo que hay que recordar para volver al instante anterior al trazo.
func _guardar_momento() -> void:
	_cinta.clear()
	_antes_del_trazo = {
		pelota = pelota.position, giro = _pelota_malla.quaternion, dueno = dueno, ultimo_pase = ultimo_pase, pases = pases, corridas = corridas, toques_pase = toques_pase,
		volea = volea, base = base_arquero, tipo = sit.tipo, sale = sit.sale, arquero = sit.arquero, caido = caido.duplicate(), memoria = memoria.duplicate(), azar = azar.state, camara = _cam_a, fov = _fov_a,
		gente = gente.map(func(g): return [g.pos, g.get("pica", Vector3.ZERO), g.get("v", Vector3.ZERO), false]),
		rivales = rivales.map(func(g): return [g.pos, g.get("pica", Vector3.ZERO), g.get("v", Vector3.ZERO), g.get("fuera", false), g.get("barrera", false)]),
	}


func rebobinar() -> void:
	if estado != DECIDE or rebobinadas == 0:
		return
	rebobinadas = maxi(-1, rebobinadas - 1) if rebobinadas > 0 else -1
	estado = REBOBINA
	reloj = 0.0
	_estela.visible = false
	Sonido.toca("rebobina")
	rebobinando.emit(true)


func seguir() -> void:
	if estado == DECIDE:
		_fin()


func _rebobinar_cuadro(dt: float) -> void:
	reloj += dt
	var largo: float = _cinta[-1][0] if _cinta.size() else 0.0
	var dura := clampf(largo * 0.5, 0.6, 1.5)
	var u := clampf(reloj / dura, 0.0, 1.0)
	_pasar_cinta(_cuadro_en(0, largo * (1.0 - u * u * (3.0 - 2.0 * u))), true)
	if u < 1.0:
		return
	var m := _antes_del_trazo
	for k in ["dueno", "ultimo_pase", "pases", "corridas", "toques_pase", "volea"]:
		set(k, m[k])
	base_arquero = m.base
	caido = m.caido
	for k in ["tipo", "sale", "arquero"]:
		sit[k] = m[k]
	for i in rivales.size():
		rivales[i].barrera = m.rivales[i][4]
	memoria = m.memoria.duplicate()
	if sit.has("semilla"):
		azar.state = m.azar # en El Camino el mismo trazo da siempre lo mismo
	for par in [[gente, m.gente], [rivales, m.rivales]]:
		for i in par[0].size():
			par[0][i].pos = par[1][i][0]
			par[0][i].pica = par[1][i][1]
			par[0][i].v = par[1][i][2]
			par[0][i].fuera = par[1][i][3]
	cancha.red_quieta()
	_pone_pelota(m.pelota)
	_pelota_malla.quaternion = m.giro
	acc = {}
	_a_camara(_camara_juego(), _fov())
	rebobinando.emit(false)
	_esperar()
	reloj = 0.4 # ya en cámara lenta
	_dibujar_quietos()


func _anunciar() -> void:
	acc.dicho = true
	# Primero grita la gente y encima entra el relator.
	if acc.resultado != "palo":
		Sonido.relata(Relator.momentos(acc, sit.tipo, volea), 0.8 if acc.resultado == "gol" else 0.25)
	var texto: String = {gol = "¡GOL!", atajada = "ATAJADA", palo = "¡PALO!", afuera = "AFUERA", bloqueado = "BLOQUEADO", cortado = "CORTADO", larga = "LARGA", robada = "TE LA SACARON"}.get(acc.resultado, "")
	if acc.resultado == "atajada" and Arquero.repetidos(memoria.slice(0, -1), acc.cruce) >= 2:
		texto = "¡TE ESTUDIÓ!"
	if acc.resultado == "gol":
		if acc.palo >= 0.0 and acc.palo < acc.t_final:
			texto = "¡PALO Y GOL!"
		elif acc.get("vaselina", false):
			texto = "¡LA PICÓ!"
		elif sit.tipo == "rebote":
			texto = "¡DE REBOTE!"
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
			_sube = 0.0
			if tras_gol == "portada":
				terminada.emit(_resultado())
				tras_gol = "portada" # el partido ya terminó; esto sigue de fondo
		else:
			_fallo()
		return
	if acc.corta != -1:
		if reloj > acc.arranque + acc.t_final + 0.9:
			_fallo()
		return
	# Llegó: la jugada sigue.
	pases += 1
	_elogiar()
	for j: int in acc.get("pasados", {}):
		rivales[j].fuera = true
	volea = Jugada.es_volea(acc)
	_tarda_acomodo = 0.35 if volea else ACOMODARSE
	_desde_toque = acc.camino[-1]
	_toque_final = Jugada.recibir(acc)
	pelota.position = _toque_final
	if acc.que == "pase":
		ultimo_pase = dueno
		dueno = acc.a
		toques_pase += 1
	else:
		ultimo_pase = -1
		corridas += 1
	var amigos := gente.map(func(g): return g.pos)
	if not volea:
		Jugada.reacomodar(pelota.position, amigos, rivales, dueno, sit.dificultad, azar)
	for i in gente.size():
		gente[i].pos = amigos[i]
	_echar_a_correr()
	_ubicar_dueno()
	# De primera, el arquero todavía viene cruzándose.
	base_arquero = base_arquero.lerp(Arquero.lugar(pelota.position, sit.sale), 0.6 if volea else 1.0)
	_cam_a = camara.transform
	_cam_b = _camara_juego()
	_fov_b = _fov()
	_fov_a = camara.fov
	pelota.position = _desde_toque
	reloj = 0.0
	estado = ACOMODA


const ACOMODARSE := 0.85


## Entre toque y toque: el que la tiene la empuja para adelante y la sigue; los demás se reacomodan corriendo.
func _acomodar(u: float) -> void:
	var toca := 1.0 - pow(1.0 - u, 2.0)
	var bola := _desde_toque.lerp(_toque_final, toca)
	var final := _toque_final
	var resta := (1.0 - u) * _tarda_acomodo
	for i in gente.size():
		var g: Dictionary = gente[i]
		if i == dueno:
			var m := _golpe_de("remate", 0.7)
			var perfil := atan2(_dir(final).x, _dir(final).z)
			var cuando := -_arranque("remate") + FRENTE - resta
			var ahi := Vector3(final.x, 0, final.z) + m.lugar(cuando).rotated(Vector3.UP, perfil)
			_ir(g, ahi, lerpf(0.3, 0.09, u), 6.0, 26.0)
			g.fig.position = g.fig.position.lerp(ahi, smoothstep(0.6, 1.0, u))
			g.fig.andar(_dj, g.fig.position - _dir(final), 0.0, _t, m.pose(cuando), smoothstep(0.35, 0.95, u))
			g.fig.rotation.y = lerp_angle(g.fig.rotation.y, perfil, smoothstep(0.3, 1.0, u))
			g.pos = g.fig.position
		else:
			_ir(g, g.pos - g.pica * 0.7, 0.45, 5.6)
			g.fig.andar(_dj, g.fig.position + (g.pica if g.pica != Vector3.ZERO else -_atras()), 0.0, _t + i)
		g.fig.ojear(bola)
	for i in rivales.size():
		var r: Dictionary = rivales[i]
		if not r.get("fuera", false):
			_ir(r, r.pos - r.pica * 0.5, 0.3, 6.2, 16.0)
		_pose_rival(r, i, bola)
	if caido.size():
		_ver_caido()
	else:
		arquero.position = arquero.position.lerp(base_arquero, 1.0 - exp(-_dj * 5.0))
		arquero.guardia(_dj, bola, _t)
	arquero.ojear(bola)
	var e := u * u * (3.0 - 2.0 * u)
	camara.transform = _cam_a.interpolate_with(_cam_b, e)
	camara.fov = lerpf(_fov_a, _fov_b, e)
	var rueda := bola - pelota.position
	_pone_pelota(bola)
	_rodar(rueda)
	if u >= 1.0:
		_pone_pelota(final)
		if not volea and sit.tipo != "rebote" and Jugada.presion(final, rivales) < lerpf(1.35, 0.8, atributos().gambeta / 99.0):
			acc = {resultado = "robada", que = "marca", camino = PackedVector3Array(), t_final = 0.0, arranque = 0.0}
			Sonido.toca("uh", 1.1)
			_anunciar()
			estado = NADA
			await get_tree().create_timer(0.9).timeout
			if is_inside_tree() and acc.get("que", "") == "marca":
				_fallo()
			return
		_a_camara(_cam_b, _fov_b)
		_esperar()


func _dibujar_quietos() -> void:
	for i in gente.size():
		var g: Dictionary = gente[i]
		if i == dueno:
			_ver_llegada(FRENTE * exp(-reloj * 1.2) if not _parado() else 0.0)
			g.fig.ojear(pelota.position if fmod(_t, 2.6) < 1.5 or not _parado() else Vector3(0, 1.2, 0))
			continue
		if _parado():
			g.fig.andar(_dj, pelota.position.lerp(Vector3.ZERO, 0.5), 0.0, _t + i * 1.7)
		else:
			_ir(g, g.pos, 0.55, VIENE)
			g.fig.andar(_dj, g.fig.position + g.pica, 0.0, _t + i)
		g.fig.ojear(pelota.position)
	for i in rivales.size():
		var r: Dictionary = rivales[i]
		if not r.get("barrera", false) and not r.get("fuera", false):
			_ir(r, r.pos, 0.6, 2.0 if i != _aprieta else 5.0)
		_pose_rival(r, i, pelota.position)
	if caido.size():
		_ver_caido()
	else:
		arquero.position = base_arquero + Vector3(sin(_tl * 3.0) * 0.1, 0, 0)
		arquero.guardia(_dj, pelota.position, _t)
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


## Avanza un cuadro de la acción, que va por el segundo `t`.
func _ver(t: float) -> void:
	var tb: float = t - acc.arranque
	var bola := _en_camino(maxf(0.0, tb))
	var gol: bool = acc.resultado == "gol" and tb > acc.t_final
	_ver_dueno(t, tb, bola)
	for i in gente.size():
		if i != dueno:
			_ver_companero(gente[i], i, tb, bola, gol)
	for i in rivales.size():
		_ver_rival(rivales[i], i, tb, bola, gol)
	_separar()
	bola = _ver_arquero(tb, bola)
	if acc.get("corta", -1) >= 0 and tb > acc.t_final:
		# El que la cortó se la lleva.
		var r: Dictionary = rivales[acc.corta]
		var pie: Vector3 = r.fig.position + r.get("v", Vector3.ZERO).normalized() * 0.55
		bola = bola.lerp(Vector3(pie.x, Vuelo.RADIO, pie.z), smoothstep(0.1, 0.7, tb - acc.t_final))
	_pone_pelota(bola)
	_orienta_pelota(maxf(0.0, tb))
	_dibujar_estela(tb)
	_ver_red(tb)


## Nadie atraviesa a nadie: si dos quedan encimados, se corren.
func _separar() -> void:
	var sueltos := gente.filter(func(g): return g != gente[dueno]) + rivales.filter(func(r): return not r.get("barrera", false))
	for i in sueltos.size():
		var a: Figura = sueltos[i].fig
		for j in range(i + 1, sueltos.size() + 1):
			var b: Figura = sueltos[j].fig if j < sueltos.size() else gente[dueno].fig
			var d := (a.position - b.position) * Vector3(1, 0, 1)
			var falta := 0.72 - d.length()
			if falta > 0.0:
				var va := (d.normalized() if d.length() > 0.01 else Vector3.RIGHT) * minf(falta, 3.0 * _dj)
				a.position += va * (1.0 if j == sueltos.size() else 0.5)
				if j < sueltos.size():
					b.position -= va * 0.5


func _ver_red(tb: float) -> void:
	if acc.que == "remate" and acc.red >= 0.0 and tb >= acc.red:
		# El bolsón va donde está la pelota; cuando ya no empuja, queda temblando donde pegó.
		var estira := _en_linea(acc.malla, tb)
		cancha.mover_red(acc.golpe_red.lerp(_en_camino(tb) - estira, smoothstep(0.0, 0.12, estira.length())), estira, tb - acc.red)
	else:
		cancha.red_quieta()


func _ver_companero(g: Dictionary, i: int, tb: float, bola: Vector3, gol: bool) -> void:
	var f: Figura = g.fig
	var pica: Vector3 = g.get("pica", Vector3.ZERO)
	if gol:
		# Van todos a abrazar al que lo hizo.
		var heroe: Vector3 = gente[dueno].fig.position
		var alrededor := heroe + Vector3(cos(i * 2.2), 0, sin(i * 2.2)) * 1.25
		if tb > acc.t_final + 0.15 + i * 0.1:
			_ir(g, alrededor, 0.4, 6.0)
		var llego := 1.0 - smoothstep(0.6, 2.2, f.position.distance_to(alrededor))
		f.andar(_dj, heroe, 0.0, _t + i, Figura.festejo("saltitos", _t + i * 0.2), smoothstep(0.0, 0.3, tb - acc.t_final - i * 0.08) * maxf(llego, 0.0))
		f.gesto("grito")
		f.ojear(heroe + Vector3(0, 1.6, 0))
		return
	var recibe: bool = acc.que == "pase" and acc.a == i and acc.corta < 0
	if recibe:
		_ir(g, g.pos, maxf(0.1, (acc.t_final - tb) * 0.72), 7.8, 24.0)
		var cerca := smoothstep(0.55, 0.1, acc.t_final - tb)
		f.andar(_dj, (f.position + pica.normalized() * 3.0).lerp(bola, 0.35 + 0.65 * cerca) if pica != Vector3.ZERO else bola, 0.0, _t + i)
		if tb > acc.t_final - 0.22 and not Jugada.es_volea(acc):
			f.alcanzar("tI", acc.camino[-1] + (g.pos - acc.camino[-1]).normalized() * 0.16 + Vector3(0, 0.03, 0), smoothstep(acc.t_final - 0.22, acc.t_final - 0.03, tb))
	elif acc.get("rebote", {}).get("a", -1) == i and tb > acc.rebote.toque + 0.2:
		# La ve picar y va.
		_ir(g, acc.rebote.p * Vector3(1, 0, 1) + _dir(acc.rebote.p) * 0.5, maxf(0.12, (acc.rebote.t - tb) * 0.8), 7.8, 24.0)
		f.andar(_dj, bola, 0.0, _t + i)
	elif pica == Vector3.ZERO:
		f.andar(_dj, bola, 0.0, _t + i)
	else:
		# Sigue su corrida hacia el arco, por si le cae el rebote.
		_ir(g, g.pos + pica.normalized() * 1.6, 0.6, 5.0)
		f.andar(_dj, f.position + (pica if f.vel.length() > 1.2 else bola - f.position), 0.0, _t + i)
	f.ojear(bola)


## Dónde y cuándo le pasa más cerca la pelota a un rival.
func _cruce_con(r: Dictionary) -> Dictionary:
	if r.get("cruce_de") == acc.camino:
		return r.cruce
	var c: PackedVector3Array = acc.camino
	var mejor := {d = 99.0, k = 0}
	var tope := mini(c.size(), int(acc.t_final / Vuelo.PASO) + 1)
	for k in range(0, tope, 3):
		var d := Vector2(c[k].x - r.fig.position.x, c[k].z - r.fig.position.z).length()
		if d < mejor.d and c[k].y < 2.2:
			mejor = {d = d, k = k}
	mejor.t = mejor.k * Vuelo.PASO
	mejor.p = c[mejor.k] * Vector3(1, 0, 1)
	r.cruce_de = c
	r.cruce = mejor
	return mejor


## Sale a barrer, pasa de largo y queda sentado mirando cómo se va la jugada.
func _ver_gambeteado(r: Dictionary, i: int, tb: float, bola: Vector3) -> void:
	var f: Figura = r.fig
	var s := 9.0 # hace rato que está en el piso
	if not r.get("fuera", false):
		s = tb - acc.pasados[i] + 0.3
		if s < 0.0:
			var va: Vector3 = _en_camino(acc.pasados[i]) * Vector3(1, 0, 1)
			_ir(r, r.pos.lerp(va, 0.35), maxf(0.15, -s), 5.0, 14.0)
			f.andar(_dj, bola, 0.7, _t + i)
			f.ojear(bola)
			return
		_ir(r, f.position + -f.basis.z * 1.2 * (1.0 - smoothstep(0.0, 0.7, s)), 0.35, 4.5, 18.0)
		r.pos = f.position * Vector3(1, 0, 1)
	# Después de un rato se levanta.
	var cae := smoothstep(0.0, 0.32, s)
	f.andar(_dj, bola if s > 0.8 else f.position - f.basis.z, 0.0, _t + i, Figura.derribado(s), cae)
	f.ojear(bola)
	f.gesto("pena")


func _ver_rival(r: Dictionary, i: int, tb: float, bola: Vector3, gol: bool) -> void:
	var f: Figura = r.fig
	if gol and tb > acc.t_final + 0.15:
		f.position.y = 0.0
		_ir(r, f.position, 0.3)
		f.andar(_dj, f.position + Vector3(sin(i * 2.4), 0, 1.0 if i % 3 else -0.6), 0.0, _t + i, Figura.lamento(i + int(absf(r.pos.x) * 3.0), tb - acc.t_final - 0.15 - (i % 3) * 0.2), smoothstep(0.0, 0.5, tb - acc.t_final - 0.15 - (i % 3) * 0.2))
		f.gesto("pena")
		return
	if r.get("barrera", false):
		var s := Jugada.salto(tb)
		f.position.y = s
		var paso: bool = bola.z < r.pos.z - 1.0 and tb > 0.0
		var cubre := Figura.barrera(_t + i)
		if s > 0.01:
			cubre = Figura.mezcla(cubre, {tI = Vector3(-0.7, 0, 0), tD = Vector3(-0.7, 0, 0)}, clampf(s * 6.0, 0.0, 1.0))
		f.andar(_dj, bola if paso else acc.desde, 0.0, _t + i, cubre, 1.0 - (smoothstep(0.7, 1.2, tb) if paso else 0.0))
		f.ojear(bola)
		return
	if r.get("fuera", false) or acc.get("pasados", {}).has(i):
		_ver_gambeteado(r, i, tb, bola)
		return
	var x := _cruce_con(r)
	var reac: float = acc.get("reac", 0.25)
	var corta: bool = acc.get("corta", -1) == i
	var tapa: bool = acc.get("bloqueo", -1) == i
	var estira := 0.0
	if tb < reac * 0.8:
		_ir(r, r.pos, 0.5, 3.0)
	elif corta and tb > acc.t_final + 0.12:
		_ir(r, f.position + Vector3(signf(f.position.x + 0.01) * 0.8, 0, 1.6), 0.4, 3.8, 8.0)
		estira = 1.0 - smoothstep(acc.t_final + 0.12, acc.t_final + 0.4, tb)
	elif corta:
		var hacia: Vector3 = (acc.camino[-1] - r.pos) * Vector3(1, 0, 1)
		_ir(r, acc.camino[-1] * Vector3(1, 0, 1) - hacia.limit_length(0.5), maxf(0.09, (acc.t_final - tb) * 0.6), 7.5, 30.0)
		estira = smoothstep(acc.t_final - 0.28, acc.t_final - 0.03, tb) * (1.0 - smoothstep(acc.t_final + 0.25, acc.t_final + 0.6, tb))
	elif tapa:
		_ir(r, r.pos, 0.15, 5.0)
		estira = smoothstep(acc.t_bloqueo - 0.24, acc.t_bloqueo, tb) * (1.0 - smoothstep(acc.t_bloqueo + 0.25, acc.t_bloqueo + 0.6, tb))
	elif x.d < 3.6 and tb < x.t + 0.1:
		# Va a cortar y no llega: se estira igual, tarde.
		var al: Vector3 = (f.position - x.p) * Vector3(1, 0, 1)
		_ir(r, x.p + al.normalized() * 0.95, maxf(0.12, (x.t - tb) * 0.8), 5.6, 14.0)
		estira = 0.85 * smoothstep(x.t - 0.2, x.t + 0.05, tb) if x.d < 2.4 and acc.camino[x.k].y < 1.3 else 0.0
	else:
		# Ya pasó: gira y sale a buscarla, sin meterse en el arco.
		var va: Vector3 = acc.camino[-1] if acc.que != "remate" else bola
		va = Vector3(va.x, 0, maxf(va.z, 5.0))
		var lejos: Vector3 = (f.position - va) * Vector3(1, 0, 1)
		_ir(r, va + lejos.normalized() * (1.6 + 0.8 * i), 0.7, 4.6)
		estira = 0.85 * (1.0 - smoothstep(x.t + 0.1, x.t + 0.45, tb)) if x.d < 2.4 and acc.camino[x.k].y < 1.3 else 0.0
	f.andar(_dj, bola if not (corta and tb > acc.t_final + 0.2) else f.position + r.v, 0.7 * (1.0 - smoothstep(1.0, 1.8, tb)), _t + i, Figura.estirar_pierna(1.0), estira)
	if corta or tapa:
		var cuando: float = acc.t_final if corta else acc.t_bloqueo
		var toque: Vector3 = _en_camino(cuando)
		if toque.y < 0.9:
			f.alcanzar("tI", toque - (toque - f.position).normalized() * 0.15, smoothstep(cuando - 0.12, cuando, tb) * (1.0 - smoothstep(cuando + 0.03, cuando + 0.2, tb)))
	f.ojear(bola)


## El arquero: saltito antes del golpe, pasos hacia el palo, empujón, vuelo y caída. Devuelve dónde se ve la pelota.
func _ver_arquero(tb: float, bola: Vector3) -> Vector3:
	if acc.que != "remate":
		var va := Arquero.lugar(bola, sit.sale)
		arquero.position = arquero.position.move_toward(va, _dj * 2.6)
		arquero.guardia(_dj, bola, _t)
		arquero.ojear(bola)
		return bola
	if caido.size() and tb < 0.12:
		# Todavía se está levantando del tiro anterior.
		_ver_caido()
		var antes := arquero.foto()
		arquero.position = base_arquero
		arquero.guardia(_dj, bola, _t)
		arquero.pasar(antes, arquero.foto(), smoothstep(-acc.arranque, 0.1, tb))
		arquero.ojear(bola)
		return bola
	if acc.t_mano > 50.0 or acc.sigue or tb < acc.t_salto:
		var u := smoothstep(acc.t_reaccion, maxf(acc.t_reaccion + 0.05, acc.t_salto), tb) if acc.t_mano < 50.0 else 0.0
		var paso: Vector3 = acc.paso
		if acc.sigue:
			# Se va afuera: la acompaña con la vista.
			paso = base_arquero.lerp(acc.paso, 0.5)
		arquero.position = base_arquero.lerp(paso, u) if acc.t_mano < 50.0 else base_arquero
		arquero.guardia(_dj, bola, _t, smoothstep(-0.3, -0.05, tb) * (1.0 - smoothstep(0.05, 0.3, tb)))
		arquero.gesto("foco")
		arquero.ojear(bola)
		return bola
	arquero.gesto("esfuerzo")
	if tb < acc.t_mano:
		arquero.estirada(acc.paso, acc.mano, clampf((tb - acc.t_salto) / maxf(0.05, acc.t_mano - acc.t_salto), 0.0, 1.0), _t)
		arquero.ojear(bola, 0.8)
		return bola
	var s: float = tb - acc.t_mano
	arquero.caida(acc.paso, acc.mano, s, acc.agarra, _t)
	if acc.resultado == "gol" and s > 0.7:
		arquero.gesto("pena")
	if acc.agarra and tb >= acc.t_final:
		return bola.lerp(arquero.manos() + Vector3(0, 0, 0.07), smoothstep(0.0, 0.08, tb - acc.t_final))
	return bola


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
		var rapidez: float = acc.desde.distance_to(acc.camino[-1]) / maxf(0.1, acc.t_final)
		var fase: float = (maxf(0.0, tb) * float(acc.toques) / acc.t_final) - (1.0 - u) * 0.45
		var frena := smoothstep(acc.t_final, acc.t_final + 0.5, tb)
		yo.poner(Figura.mezcla(Figura.marcha(rapidez, fase), Figura.quieto(_t), frena))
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
	if acc.que == "pase" and tb > 0.45 and not _parado():
		# Tocó y sigue: sale a buscar la devolución.
		var g: Dictionary = gente[dueno]
		if not acc.has("sigue_en"):
			acc.sigue_en = yo.position
			g.v = rumbo * 1.2
		yo.position = acc.sigue_en
		_ir(g, yo.position - _dir(yo.position) * 3.0, 0.8, 4.2, 7.0)
		acc.sigue_en = yo.position
		yo.andar(_dj, bola, 0.0, _t, m.pose(tb), 1.0 - smoothstep(0.45, 0.85, tb))
		yo.ojear(bola)
		return
	if acc.get("rebote", {}).get("a", -1) == dueno and tb > maxf(0.5, acc.rebote.toque + 0.1):
		# La siguió: va a buscar su propio rebote.
		var g: Dictionary = gente[dueno]
		if not acc.has("sigue_en"):
			acc.sigue_en = yo.position
			g.v = rumbo * 2.0
		yo.position = acc.sigue_en
		_ir(g, acc.rebote.p * Vector3(1, 0, 1) + _dir(acc.rebote.p) * 0.5, maxf(0.12, (acc.rebote.t - tb) * 0.8), 7.8, 24.0)
		acc.sigue_en = yo.position
		yo.andar(_dj, bola, 0.0, _t, m.pose(tb), 1.0 - smoothstep(acc.rebote.toque + 0.1, acc.rebote.toque + 0.4, tb))
		yo.ojear(bola)
		return
	pose = Figura.mezcla(pose, Figura.quieto(_t), smoothstep(fin - 0.35, fin, tb))
	if acc.que == "remate" and acc.resultado != "gol" and tb > acc.t_final + 0.1 and acc.get("rebote", {}).is_empty():
		pose = Figura.mezcla(pose, Figura.bajon(tb - acc.t_final - 0.1), smoothstep(0.1, 0.4, tb - acc.t_final))
		yo.gesto("pena" if acc.resultado != "palo" else "bronca")
	elif tb < 0.15:
		yo.gesto("foco" if tb < -0.05 else "esfuerzo")
	yo.poner(pose)
	# El empeine acompaña a la pelota mientras la toca.
	var pie: Vector3 = acc.desde * Vector3(1, 0, 1) - rumbo * 0.17 + rumbo * clampf(tb * 9.0, 0.0, 0.3) + Vector3(0, acc.desde.y - 0.08 + clampf(tb, 0.0, 0.05) * 2.0, 0)
	yo.alcanzar("tI", pie, smoothstep(-0.05 if acc.desde.y < 0.3 else -0.16, -0.005, tb) * (1.0 - smoothstep(0.015, 0.07 if acc.desde.y < 0.3 else 0.16, tb)))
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
	var dt := get_process_delta_time()
	var de := _cam_a
	var fov := _fov_a
	if _abierta():
		# Se decidió de lejos: ahora baja y se mete en la jugada.
		if reloj <= dt * 1.5:
			_foco = acc.desde * Vector3(1, 0, 1)
		var entra := smoothstep(0.0, acc.arranque + 0.35, reloj)
		de = _cam_a.interpolate_with(_camara_cerca(acc.desde), entra)
		fov = lerpf(_fov_a, 42.0 if _vertical() else 38.0, entra)
	if acc.que == "remate":
		# Acompaña a la pelota: se adelanta detrás de ella y la mantiene en cuadro.
		var u := smoothstep(0.0, 1.0, clampf(tb / 1.0, 0.0, 1.0))
		var va := Vector3(pelota.position.x - acc.desde.x, 0, minf(0.0, maxf(pelota.position.z, 0.0) - acc.desde.z))
		var ojo := de.origin + (va * 0.34).limit_length(2.6) * u + Vector3(0, -0.5 * u, 0) # sin llevarse puesto al que pateó
		var mira := Vector3(pelota.position.x * 0.45, lerpf(0.9, 1.2, u), minf(0.0, pelota.position.z))
		var quiere := Transform3D(Basis(), ojo).looking_at(mira)
		camara.transform = Transform3D(de.basis.slerp(quiere.basis, u * 0.85), ojo)
		camara.fov = lerpf(fov, fov * 0.8, u)
	elif _abierta():
		# Sigue la pelota con un poco de retraso y deja ver a dónde va.
		_foco = _foco.lerp(pelota.position * Vector3(1, 0, 1), 1.0 - exp(-dt * 6.0))
		var a := _dir(_foco)
		var ojo := _foco + a * 7.6 + Vector3(0, 4.6, 0)
		var cerca := Transform3D(Basis(), ojo).looking_at(_foco - a * 3.0 + Vector3(0, 0.6, 0))
		camara.transform = _cam_a.interpolate_with(cerca, smoothstep(0.0, acc.arranque + 0.45, reloj))
		camara.fov = fov
	else:
		var u := smoothstep(0.0, 1.0, clampf(tb / 1.1, 0.0, 1.0))
		var mira := _cam_a.looking_at(Vector3(pelota.position.x * 0.45, 0.9, pelota.position.z * 0.45))
		camara.transform = _cam_a.interpolate_with(mira, u * 0.6)
	_golpe = move_toward(_golpe, 0.0, dt * 4.0)
	if _golpe > 0.0:
		camara.transform = camara.transform.translated_local(Vector3(sin(reloj * 91.0), cos(reloj * 77.0), 0) * 0.035 * _golpe)


func _camara_repeticion() -> void:
	var lado := signf(acc.cruce.x) if absf(acc.cruce.x) > 0.2 else 1.0
	var ojo: Vector3
	var mira := pelota.position
	var tb: float = reloj - acc.arranque
	if tb < minf(0.32, acc.t_final * 0.35):
		# Primero, la pegada de cerca.
		var a := _dir(acc.desde)
		var der := Vector3(a.z, 0, -a.x)
		ojo = acc.desde - a * 2.2 - der * 2.6 + Vector3(0, 0.9, 0)
		camara.transform = Transform3D(Basis(), ojo).looking_at(gente[dueno].fig.position.lerp(acc.desde, 0.5) * Vector3(1, 0, 1) + Vector3(0, 0.85, 0))
		camara.fov = 34.0 if _vertical() else 40.0
		return
	match _angulo_rep:
		0:
			ojo = Vector3(lado * 6.0, 2.9, 5.0)
		1:
			ojo = Vector3(-lado * 2.2, 3.1, -5.0)
			mira = pelota.position.lerp(Vector3(0, 1, 6), 0.35)
		_:
			ojo = pelota.position.lerp(acc.desde + _dir(acc.desde) * 3.0, 0.45) + Vector3(-lado * 2.4, 1.3, 1.5)
			mira = pelota.position.lerp(Vector3(0, 1.2, 0), 0.4)
	if cancha.estadio:
		ojo = cancha.estadio.meter(ojo, 1.0)
	camara.transform = Transform3D(Basis(), ojo).looking_at(mira)
	camara.fov = 42.0 if _vertical() else 44.0


static func _dir(p: Vector3) -> Vector3:
	return Vector3(p.x, 0, p.z).normalized()


## El gol se grita en el córner, con todos los compañeros llegando de atrás.
func _festejar(t: float) -> void:
	var cual: String = Tienda.COSAS[Partida.d.usa.festejos].pose if dueno == 0 and estado == FESTEJO else "brazos"
	var f: Figura = gente[dueno].fig
	var s := 1.0 if acc.cruce.x + acc.desde.x * 0.1 >= 0.0 else -1.0
	var rumbo := Vector3(s * 0.86, 0, -0.51)
	var lado := Vector3(-rumbo.z, 0, rumbo.x)
	var corre := Figura.corre_festejo(cual)
	var rec := minf(t, 0.8) * corre + maxf(0.0, t - 0.8) * corre * (0.15 if cual == "rodillas" else 0.45)
	var llega := Vector3(s * 32.7, 0, 1.5)
	# En las canchas de esquinas redondas la tribuna está más cerca: festeja un poco antes para que entre la cámara.
	var borde := llega + rumbo * 3.9
	llega += (cancha.estadio.meter(borde) - borde) * Vector3(1, 0, 1) if cancha.estadio else Vector3.ZERO
	var todo := 0.8 * corre + 2.2 * corre * (0.15 if cual == "rodillas" else 0.45)
	f.position = llega - rumbo * (todo - rec)
	f.rotation.y = atan2(-rumbo.x, -rumbo.z)
	f.poner(Figura.festejo(cual, t))
	f.gesto("grito" if cual != "estatua" else "foco")
	if not acc.has("al_corner"):
		acc.al_corner = true
		var n := 0
		for g in gente + fondo.filter(func(x): return x.mio):
			if g.fig != f:
				g.fig.position = f.position - rumbo * (3.6 + 1.5 * n) + lado * (1.1 + 0.5 * (n % 3)) * (1.0 if n % 2 else -1.0)
				g.v = rumbo * 5.0
				g.fig.plantar()
				n += 1
	var n := 0
	for g in gente + fondo.filter(func(x): return x.mio):
		if g.fig == f:
			continue
		var ahi := f.position - rumbo * (1.0 + 0.55 * (n / 2)) + lado * (0.85 + 0.3 * (n / 2)) * (1.0 if n % 2 else -1.0)
		if t > 0.15:
			_ir(g, ahi, 0.45, 6.2, 16.0)
		var cerca := 1.0 - smoothstep(0.5, 1.8, g.fig.position.distance_to(ahi))
		g.fig.andar(_dj, f.position + rumbo * 3.0, 0.0, _t + n, Figura.festejo("saltitos" if n % 3 else "brazos", _t + n * 0.23), cerca)
		g.fig.gesto("grito")
		g.fig.ojear(f.position + Vector3(0, 1.6, 0))
		n += 1
	# La cámara retrocede delante de él hasta el banderín.
	# En vertical el cartel del gol ocupa el tercio de arriba: ellos van en la mitad de abajo.
	var alta := _vertical()
	var ojo := f.position + rumbo * ((3.7 if alta else 3.5) - 0.15 * t) + lado * s * (0.4 + 0.25 * t) + Vector3(0, 1.5, 0)
	if cancha.estadio:
		ojo = cancha.estadio.meter(ojo, 1.0)
	camara.transform = Transform3D(Basis(), ojo).looking_at(f.position + Vector3(0, 1.68 if alta else 0.95, 0))
	camara.fov = 48.0 if alta else 40.0


# --- Lo que hacen los que no están en la jugada ---

func _ver_fondo(bola: Vector3) -> void:
	var gol: bool = estado in [ACCION, FESTEJO, ESCENA, ATAJA] and acc.get("resultado", "") == "gol" and (estado == FESTEJO or reloj > acc.arranque + acc.t_final + 0.2)
	var avanza := clampf(sit.pelota.z - bola.z, 0.0, 14.0) * 0.45 if not _parado() else 0.0
	for i in fondo.size():
		var g: Dictionary = fondo[i]
		if gol and g.mio and acc.has("al_corner"):
			continue # está en el córner
		var f: Figura = g.fig
		if not g.has("puesto"):
			g.puesto = true
			f.position = g.pos + Vector3(0, 0, 0.0 if _parado() else 2.5)
		_ir(g, g.pos - Vector3(0, 0, avanza) if not gol else f.position, 0.9, 3.6, 6.0)
		if (_cuadros + i) % 2:
			continue # de lejos no se nota: la pose se actualiza cuadro por medio
		var sobre := {}
		if gol:
			sobre = Figura.festejo("saltitos", _t + i * 0.3) if g.mio else Figura.lamento(i, 1.0)
		f.andar(_dj * 2.0, bola, 0.0 if _parado() or g.mio else 0.5, _t + i * 1.3, sobre, 1.0 if gol else 0.0)
		f.ojear(bola)


# --- La salida a la cancha y la foto del final ---

## Los dos equipos en fila, con el árbitro adelante. Devuelve las figuras: las maneja `caminata`.
func salida(local: Dictionary, visita: Dictionary, yo_local: bool) -> Array:
	estado = NADA
	limpiar()
	var out := []
	var juez := Figura.rostro(azar)
	juez.merge({c1 = "f2d022", c2 = "17181c", dibujo = 0, short = "17181c", medias = "17181c", numero = 0}, true)
	for i in 11:
		var ropas := juez
		if i > 0:
			var del_local := i % 2 == 1
			var yo: bool = i <= 2 and del_local == yo_local
			ropas = equipo if yo else _otro(local if del_local else visita, [0, 4, 6, 2, 5][(i - 1) / 2] + (10 if i <= 2 else 1))
		var f := Figura.new(ropas)
		add_child(f)
		f.set_meta("fila", Vector3(0.0 if i == 0 else (-1.0 if i % 2 else 1.0) * 1.05, 0, 0.0 if i == 0 else -1.3 - 1.35 * ((i - 1) / 2)))
		out.append(f)
	pelota.visible = false
	_sombra.visible = false
	return out


## Salen caminando hacia la cámara, que retrocede con ellos. `t` va de 0 a `dura`.
func caminata(filas: Array, t: float, dt: float) -> void:
	var z := 30.0 + t * 1.45
	for i in filas.size():
		var f: Figura = filas[i]
		f.position = f.get_meta("fila") + Vector3(0, 0, z)
		f.andar(dt, f.position + Vector3(0, 0, 3), 0.0, t + i)
		f.ojear(f.position + Vector3(sin(i * 2.1 + t * 0.5) * 1.5, 1.7, 4.0))
		f.gesto("foco")
	var ojo := Vector3(lerpf(2.6, -1.6, smoothstep(0.0, 3.4, t)), 1.35, z + lerpf(2.6, 4.2, smoothstep(0.0, 3.0, t)))
	camara.transform = Transform3D(Basis(), ojo).looking_at(Vector3(0, 1.0, z - 1.6))
	camara.fov = 44.0


func soltar_salida(filas: Array) -> void:
	for f: Figura in filas:
		f.queue_free()
	filas.clear()
	pelota.visible = true
	_sombra.visible = true


# --- Los goles de los demás ---

## Muestra un gol que no hacés vos: `de_ellos` o de un compañero. Avisa con `escena`.
func gol_ajeno(de_ellos: bool, dado: RandomNumberGenerator) -> void:
	aviso.emit("", "") # que no quede el cartel de la jugada anterior
	_fuera_de_escena = {equipo = equipo, rival = rival, memoria = memoria, entrada = con_entrada, fijo = at_fijo}
	if de_ellos:
		equipo = _fuera_de_escena.rival
		rival = _fuera_de_escena.equipo
	else:
		equipo = equipo.duplicate()
		equipo.numero = 0 # el diez también puede estar en la foto
	memoria = []
	con_entrada = false
	at_fijo = {potencia = 80, precision = 80, efecto = 70, pase = 70, gambeta = 70}
	var s := Jugada.situacion("mano" if dado.randf() < 0.4 else "jugada", 0.0, dado)
	s.erase("centro")
	s.pelota = Vector3(dado.randf_range(-9, 9), Vuelo.RADIO, dado.randf_range(12, 18))
	s.sale = 0.7
	s.arquero = Arquero.nivel(0.0)
	s.rivales = s.rivales.filter(func(r): return r.pos.distance_to(s.pelota) > 2.5 and absf(r.pos.x - s.pelota.x * r.pos.z / s.pelota.z) > 1.4)
	s.amigos = s.amigos.filter(func(a): return a.distance_to(s.pelota) > 3.0)
	preparar(s)
	for i in 60:
		jugar({que = "remate", destino = Vector3(dado.randf_range(2.0, 3.2) * (1.0 if dado.randf() < 0.5 else -1.0), dado.randf_range(0.3, 1.9), 0)}, {valido = true, curva = dado.randf_range(-0.7, 0.7), potencia = dado.randf_range(0.5, 0.9)})
		if acc.resultado == "gol":
			break
	estado = ESCENA
	reloj = 0.0


# --- Atajar ---

const CONSEJO := "Arrastrá hasta donde va la pelota y soltá"


## Una llegada del rival, vista desde tu arco. Cuando termina avisa con `atajada`.
func atajar(tipo: String, dificultad: float, dado: RandomNumberGenerator, extra := 0.0) -> void:
	aviso.emit("", "")
	_fuera_de_escena = {equipo = equipo, rival = rival, memoria = memoria, entrada = con_entrada, fijo = at_fijo}
	equipo = _fuera_de_escena.rival
	rival = _fuera_de_escena.equipo
	memoria = []
	azar.seed = dado.randi()
	_dibujando = false
	_puntos.clear()
	_ataja = {tipo = tipo, dificultad = dificultad, extra = extra, listo = false, dicho = false,
		engaño = Vector3(azar.randfn(0, 1), azar.randfn(0, 0.5), 0).limit_length(1.6) * lerpf(0.55, 1.1, dificultad)}
	preparar(Atajada.situacion(tipo, dificultad, dado))


## Desde atrás y arriba del arco, con mucho zoom: el que patea se ve grande y el arco queda cerca del pulgar.
## La cámara está metida en la tribuna; lo que hay entre ella y el arco se recorta.
func _camara_arco() -> Transform3D:
	var ojo := Vector3(pelota.position.x * -0.1, 11.0 if _vertical() else 8.6, -13.6)
	return Transform3D(Basis(), ojo).looking_at(Vector3(pelota.position.x * 0.14, 0.0, 8.6))


func _fov_arco() -> float:
	return 34.5 if _vertical() else 36.0


## Pone (o saca) lo que cambia para mirar desde atrás del arco.
func _tras_el_arco(si: bool) -> void:
	camara.near = 9.0 if si else 0.1
	cancha.velar_red(0.42 if si else 1.0)


func _largar() -> void:
	acc = _resuelve(Atajada.tiro(pelota.position, _ataja.tipo, _ataja.dificultad, azar, 0.0, rivales), 99.0, Vector3.INF)
	reloj = 0.0
	estado = ATAJA
	_avisos = _armar_avisos()
	pista.emit(CONSEJO)


func _resuelve(tiro: Dictionary, cuando: float, hasta: Vector3) -> Dictionary:
	var giro: float = acc.get("giro", gente[dueno].fig.rotation.y) if estado == ATAJA else gente[dueno].fig.rotation.y
	acc = Atajada.resolver(tiro, base_arquero, cuando, hasta, _ataja.extra, azar)
	_alistar("remate", {curva = tiro.curva, potencia = tiro.potencia})
	acc.giro = giro
	return acc


func _ritmo_ataja() -> float:
	var tb: float = reloj - acc.arranque
	if tb > acc.t_final:
		return 1.0
	var lento: float = 0.6 if _ataja.listo else Atajada.TIEMPO[_ataja.tipo]
	return lerpf(1.0, lento, smoothstep(-0.32, -0.16, tb))


## A dónde apunta el dedo, en el plano del arquero. Si no terminó sobre el arco, vale la dirección.
func _punto_arco(a: Vector2, b: Vector2) -> Vector3:
	var o := camara.project_ray_origin(b)
	var dir := camara.project_ray_normal(b)
	var q := o + dir * ((base_arquero.z - o.z) / dir.z) if absf(dir.z) > 0.01 else Vector3(99, 0, 0)
	if a.distance_to(b) < 24.0 or (absf(q.x) < 4.7 and q.y > -0.4 and q.y < 3.6):
		return Vector3(q.x, maxf(0.12, q.y), base_arquero.z)
	var hombro := base_arquero + Vector3(0, Atajada.HOMBRO, 0)
	var metro := camara.unproject_position(hombro).distance_to(camara.unproject_position(hombro + Vector3.RIGHT))
	var d := (b - a) / metro
	return hombro + camara.global_basis.x * d.x + Vector3.UP * -d.y


func _tirarse(hasta: Vector3) -> void:
	if estado != ATAJA or _ataja.listo:
		return
	var tb: float = reloj - acc.arranque
	if tb < -0.8 or tb > acc.t_final - 0.03:
		return
	_ataja.listo = true
	pista.emit("")
	var tiro := acc
	if tb < -0.3:
		# Se regaló: el que patea lo ve y la cambia de palo.
		tiro = Atajada.tiro(pelota.position, _ataja.tipo, _ataja.dificultad, azar, -signf(hasta.x - base_arquero.x), rivales)
		tiro.amagado = true
	var amagado := tiro.has("amagado")
	_resuelve(tiro, tb, hasta)
	_ataja.amagado = amagado
	_avisos = _armar_avisos().filter(func(a): return a[0] > reloj)


## El aro que va leyendo el tiro: arranca grande y corrido, y se cierra donde va a pasar la pelota.
func aro() -> Dictionary:
	if estado != ATAJA or _ataja.is_empty():
		return {}
	var tb: float = reloj - acc.arranque
	var antes: float = Atajada.ANTES[_ataja.tipo]
	var c: Array = Atajada.cruce(acc, base_arquero) if not acc.has("cruza") else acc.cruza
	acc.cruza = c
	if c.is_empty() or tb < -antes or tb > c[1]:
		return {}
	var lee := smoothstep(-antes, c[1] * 0.62, tb)
	return {p = c[0] + _ataja.engaño * (1.0 - lee), r = lerpf(1.15, 0.3, lee), a = smoothstep(-antes, -antes + 0.08, tb)}


func _atajando() -> void:
	var tb: float = reloj - acc.arranque
	_ver(reloj)
	_camara_atajada(tb)
	while _avisos.size() and _avisos[0][0] <= reloj:
		var a: Array = _avisos.pop_front()
		if not a[1] in ["gol", "uh"]:
			Sonido.toca(a[1], a[2])
		if a[1] in ["patada", "pique"]:
			_volar_pasto()
		if a[1] == "guantes":
			_golpe = 1.0
		if a[1] == "palo" and acc.resultado == "palo":
			Sonido.relata(["palo"], 0.35)
	if tb < acc.t_final:
		return
	if not _ataja.dicho:
		_ataja.dicho = true
		_dibujando = false
		pista.emit("")
		match acc.resultado:
			"gol":
				Sonido.relata(["gol_rival"], 0.8)
				if _ataja.get("amagado", false):
					aviso.emit("TE ESPERÓ", "mal")
			"atajada":
				cancha.euforia(0.9)
				Sonido.toca("gol_2" if not acc.agarra else "aplauso")
				Sonido.relata(["ataja_el_nuestro", "atajada"], 0.4)
				aviso.emit("¡ES TUYA!" if acc.agarra else "¡LA SACASTE!", "ataja")
			"palo":
				Sonido.toca("uh")
				aviso.emit("¡PALO!", "ataja")
			_:
				Sonido.toca("aplauso")
				aviso.emit("AFUERA", "ataja")
	var queda := 1.5
	if acc.resultado == "gol" and _ataja.tipo != "penal":
		queda = 3.0
		if tb > acc.t_final + 1.0:
			_tras_el_arco(false)
			_festejar(tb - acc.t_final - 1.0)
	if tb > acc.t_final + queda:
		_fin_atajada()


func _camara_atajada(tb: float) -> void:
	# Quieta mientras elegís; después acompaña la estirada.
	var u := smoothstep(0.0, 1.0, clampf((tb - acc.t_final + 0.25) / 0.7, 0.0, 1.0))
	var mira := _cam_a.looking_at(Vector3(pelota.position.x * 0.5, clampf(pelota.position.y, 0.5, 2.0), clampf(pelota.position.z, -1.0, 6.0)))
	camara.transform = _cam_a.interpolate_with(mira, u * 0.4)
	camara.fov = _fov_a
	_golpe = move_toward(_golpe, 0.0, get_process_delta_time() * 4.0)
	if _golpe > 0.0:
		camara.transform = camara.transform.translated_local(Vector3(sin(reloj * 91.0), cos(reloj * 77.0), 0) * 0.05 * _golpe)


func _fin_atajada() -> void:
	if estado != ATAJA:
		return
	var que: String = acc.resultado
	estado = NADA
	_estela.visible = false
	_avisos.clear()
	_volver_a_casa()
	atajada.emit(que)


# --- La segunda pelota ---

const SALIDO := 4.2 ## desde acá el arquero deja lugar para picarla
const PICALA := "El arquero salió: picala, despacio y por arriba"

var _aprieta := -1 ## el rival que se te viene


## Pensar tiene un costo: el que te marca se acerca y, en el mano a mano, el arquero achica.
func _apurar(dt: float) -> void:
	if reloj < 1.4 or _dibujando:
		return
	var ahi := pelota.position * Vector3(1, 0, 1)
	if sit.tipo == "mano":
		var antes := base_arquero.z
		sit.sale = minf(5.4, sit.sale + 0.6 * dt)
		base_arquero = Arquero.lugar(ahi, sit.sale)
		if antes < SALIDO and base_arquero.z >= SALIDO:
			pista.emit(PICALA)
		return
	if sit.tipo != "jugada" or volea:
		return
	_aprieta = -1
	var menor := 99.0
	for i in rivales.size():
		var d: float = (rivales[i].pos as Vector3).distance_to(ahi)
		if not rivales[i].get("fuera", false) and d < menor:
			menor = d
			_aprieta = i
	if _aprieta >= 0 and menor > 2.1:
		rivales[_aprieta].pos = (rivales[_aprieta].pos as Vector3).move_toward(ahi, 0.55 * dt)
		rivales[_aprieta].pica = Vector3.ZERO


## El arquero la dio y llegó uno de los tuyos: el tiempo se frena otra vez y hay que pegarle.
func _agarrar_rebote() -> void:
	var r: Dictionary = acc.rebote
	var x := Jugada.arquero_caido(sit.arquero, acc, base_arquero)
	caido = {paso = acc.paso, mano = acc.mano, s = r.t - acc.t_mano} if acc.t_mano < 50.0 else {}
	Jugada.tras_rebote(r.p, rivales, r.t - r.toque)
	for i in gente.size():
		gente[i].pos = gente[i].pos + (gente[i].pica as Vector3).normalized() * 1.6
	sit.tipo = "rebote"
	sit.arquero = x.arquero
	base_arquero = x.base
	dueno = r.a
	ultimo_pase = -1
	volea = false
	var k := int(r.t / Vuelo.PASO)
	var sigue: Vector3 = (acc.camino[mini(k + 6, acc.camino.size() - 1)] - acc.camino[k]) / (6.0 * Vuelo.PASO)
	_desde_toque = r.p
	_toque_final = Vector3(r.p.x, Vuelo.RADIO, r.p.z) + (sigue * Vector3(1, 0, 1) * 0.2).limit_length(0.9)
	_toque_final.z = maxf(_toque_final.z, 1.4)
	_tarda_acomodo = 0.38
	pelota.position = _toque_final
	_echar_a_correr()
	_ubicar_dueno()
	_avisos.clear()
	_estela.visible = false
	_cam_a = camara.transform
	_cam_b = _camara_juego()
	_fov_b = _fov()
	_fov_a = camara.fov
	pelota.position = _desde_toque
	reloj = 0.0
	estado = ACOMODA
	elogio.emit("¡Dio rebote!", _desde_toque + Vector3(0, 1.6, 0))


func _ver_caido() -> void:
	caido.s += _dj
	arquero.caida(caido.paso, caido.mano, caido.s, false, _t)


func _camara_escena() -> void:
	var tb: float = reloj - acc.arranque
	var s := 1.0 if acc.desde.x >= 0.0 else -1.0
	_foco = pelota.position if reloj < 0.05 else _foco.lerp(pelota.position, 1.0 - exp(-get_process_delta_time() * 9.0))
	if tb < acc.t_final + 0.75:
		# Como en la tele: de costado y siguiendo la pelota.
		var ojo := Vector3(-s * 13.5, 5.2, 13.0).lerp(Vector3(-s * 9.0, 3.4, 9.5), smoothstep(-0.3, 1.0, tb))
		camara.transform = Transform3D(Basis(), ojo).looking_at(_foco.lerp(Vector3(0, 0.6, 3.0), 0.25))
		camara.fov = 29.0 if _vertical() else 36.0
		return
	_festejar(tb - acc.t_final - 0.75)


func _fin_escena() -> void:
	if estado != ESCENA:
		return
	estado = NADA
	_estela.visible = false
	if _avisos.any(func(a): return a[1] == "gol"):
		escena.emit("gol") # se salteó antes de que entrara
	_avisos.clear()
	_volver_a_casa()
	escena.emit("fin")


## Cada uno vuelve a ser el que era después de ver un gol ajeno o de atajar.
func _volver_a_casa() -> void:
	if _ataja.size():
		_tras_el_arco(false)
	_ataja = {}
	if _fuera_de_escena.is_empty():
		return
	var x := _fuera_de_escena
	_fuera_de_escena = {}
	equipo = x.equipo
	rival = x.rival
	memoria = x.memoria
	con_entrada = x.entrada
	at_fijo = x.fijo


func _saltear() -> void:
	if tras_gol == "portada":
		return
	if estado == FESTEJO and reloj > 0.25:
		_despues_del_festejo()
	elif estado == REPETICION and reloj > 0.15:
		_fin()


func _despues_del_festejo() -> void:
	if tras_gol == "corto" or (tras_gol == "" and not Partida.d.ajustes.repeticiones):
		_fin()
		return
	_angulo_rep = randi() % 3
	reloj = maxf(0.0, acc.arranque - 0.3)
	cancha.sin_papelitos()
	estado = REPETICION
	_avisos = _armar_avisos() if tras_gol == "" else []
	if tras_gol == "":
		aviso.emit("REPETICIÓN", "rep")


## No salió: si quedan rebobinadas, se ofrece volver; si no, sigue el partido.
func _fallo() -> void:
	if rebobinadas == 0 or _cinta.is_empty():
		_fin()
		return
	estado = DECIDE
	fallada.emit(acc.resultado)


func _fin() -> void:
	estado = NADA
	_estela.visible = false
	terminada.emit(_resultado())


func _resultado() -> Dictionary:
	return {acc = acc, resultado = acc.resultado, mio = dueno == 0, volea = volea, asistencia = acc.resultado == "gol" and dueno != 0 and ultimo_pase == 0}


## Con la tapa del diario puesta, lo que importa va en la parte libre de la pantalla.
func _correr_cuadro(cuanto: float) -> void:
	if tras_gol != "portada":
		return
	_sube = move_toward(_sube, 1.0, get_process_delta_time() * 2.6)
	var u := smoothstep(0.0, 1.0, _sube)
	camara.transform = camara.transform.rotated_local(Vector3.RIGHT, -cuanto * u) if _vertical() else camara.transform.rotated_local(Vector3.UP, -0.24 * u)


## El cuadro en que entra la pelota, recortado alrededor del arco.
func _sacar_foto() -> void:
	foto = null
	if DisplayServer.get_name() == "headless":
		return
	var centro := camara.unproject_position(Vector3(acc.cruce.x * 0.5, 1.0, 0))
	await RenderingServer.frame_post_draw
	if is_inside_tree():
		var arco := camara.unproject_position(Vector3(3.66, 0, 0)).distance_to(camara.unproject_position(Vector3(-3.66, 0, 0)))
		var visto := get_viewport().get_visible_rect().size
		foto = recorte(get_viewport(), centro, clampf(arco * 1.25 / minf(visto.x, visto.y), 0.35, 1.0))


## Un pedazo de 4:3 de lo que se está viendo. `ancho`: qué parte del lado corto de la pantalla ocupa.
static func recorte(v: Viewport, centro: Vector2, ancho: float) -> ImageTexture:
	var img := v.get_texture().get_image()
	if img == null or img.is_empty():
		return null
	var tam := Vector2(img.get_size())
	var visto := v.get_visible_rect().size
	var w := minf(tam.x, tam.y) * ancho
	var caja := Vector2(w, w * 0.75)
	var p := (centro * tam / visto - caja / 2.0).clamp(Vector2.ZERO, tam - caja)
	img = img.get_region(Rect2i(Vector2i(p), Vector2i(caja)))
	img.resize(560, 420, Image.INTERPOLATE_BILINEAR)
	img.convert(Image.FORMAT_RGB8)
	return ImageTexture.create_from_image(img)


const ELOGIOS := ["¡Bien ahí!", "¡Redonda!", "¡Eso!", "¡Qué clase!"]


func _elogiar() -> void:
	var largo: float = acc.camino[0].distance_to(acc.camino[-1])
	var texto: String = ELOGIOS[pases % ELOGIOS.size()]
	if acc.que == "conducir":
		if acc.get("pasados", {}).is_empty():
			return
		texto = "¡Quedó pagando!"
	elif Jugada.es_volea(acc):
		texto = "¡Servida!"
	elif largo > 15.0:
		texto = "¡Qué pase!"
	elogio.emit(texto, acc.camino[-1] * Vector3(1, 0, 1) + Vector3(0, 2.7, 0))
