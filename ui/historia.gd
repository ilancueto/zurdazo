class_name Historia
extends Pantalla
## Lo que pasa entre nivel y nivel de El Camino: quién sos, de dónde, los clubes que te quieren, la llegada y la firma.

const Z := 14.0 ## dónde se paran, en la cancha
## Cinco para elegir; el aspecto se puede tocar después.
const DISPONIBLES := [
	{piel = 1, pelo = 0, peinado = "jopo", cara = 0, barba = 1},
	{piel = 0, pelo = 4, peinado = "rulos", cara = 4, barba = 0},
	{piel = 3, pelo = 0, peinado = "trencitas", cara = 6, barba = 0},
	{piel = 0, pelo = 3, peinado = "largo", cara = 2, barba = 4},
	{piel = 4, pelo = 0, peinado = "rapado", cara = 3, barba = 2},
]

var _gente: Array = [] ## figuras de la escena que se está viendo
var _t := 0.0
var _va := 0 ## a quién estás mirando
var _x := 0.0
var _borrador := {}
var _luego := Callable()
var _dura := 0.0
var _hizo := false


## Sigue la historia: lo próximo que tenga que pasar o, si no falta nada, el afiche del nivel que viene.
func seguir() -> void:
	match Partida.falta_en_camino():
		"heroe": ir(elegir)
		"ofertas", "salto": ir(ofertas)
		"firma": ir(firma)
		"selección": citado()
		_: ir(m.mapa.camino.bind(Partida.siguiente_nivel()))


func _vaciar() -> void:
	for f in _gente:
		if is_instance_valid(f):
			f.queue_free()
	_gente.clear()


func _poner(ropa: Dictionary, lugar: Vector3, giro: float) -> Figura:
	var f := Figura.new(ropa)
	f.position = lugar
	f.rotation.y = giro
	m.add_child(f)
	_gente.append(f)
	return f


## Prepara una escena propia: la cámara y las figuras quedan a cargo de `cuadro` hasta la próxima pantalla.
func _escena(cuadro: Callable) -> void:
	m.sin_modelo()
	m.juego.cancha.desde_el_aire(false)
	m.juego.cancha.estadio.mostrar_nombre(false)
	m.juego.limpiar()
	m.juego.pelota.visible = false
	m.juego._sombra.visible = false
	_vaciar()
	_t = 0.0
	_hizo = false
	m.cada_cuadro = cuadro
	m.al_irse = func():
		_vaciar()
		m.juego.pelota.visible = true
		m.juego._sombra.visible = true


# --- Quién sos ---

func elegir() -> void:
	m.juego.cancha.armar(Camino.POTRERO, 1, Camino.ESQUINA)
	_escena(_ver_elegir)
	var todos := DISPONIBLES.duplicate(true)
	if Partida.hay_carrera():
		# Si ya tenés un jugador en la carrera, es el primero que se ofrece.
		for k in DISPONIBLES[0]:
			todos[0][k] = Partida.c.jugador.get(k, todos[0][k])
	for i in 5:
		_poner(Juego.ropa_mia(Camino.POTRERO, todos[i].merged({numero = 22 + i})), Vector3((i - 2) * 0.8, 0, Z), PI)
	_va = clampi(_va, 0, 4)
	_x = _gente[_va].position.x
	var c: VBoxContainer = m.bandeja("¿Quién sos?", ir.bind(m.inicio.titulo), 0.27, Camino.POTRERO)
	c.add_child(Kit.parrafo("Tocá a uno. El nombre se lo ponés cuando firmes.", 27))
	m.pie([Kit.boton("Soy yo", func():
		_borrador = todos[_va]
		_borrador.numero = 22 + _va
		_borrador.nombre = Partida.c.jugador.nombre if Partida.hay_carrera() and _va == 0 else ""
		ir(pais), "fuerte", 44)])
	m.pantalla.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			var cual := 0
			for i in 5:
				if absf(m.juego.camara.unproject_position(_gente[i].position).x - e.position.x) < absf(m.juego.camara.unproject_position(_gente[cual].position).x - e.position.x):
					cual = i
			if cual != _va:
				_va = cual
				Sonido.toca("toque", 1.1))


func _ver_elegir(dt: float) -> void:
	_t += dt
	var cam: Camera3D = m.juego.camara
	_x = lerpf(_x, _gente[_va].position.x, 1.0 - exp(-dt * 7.0))
	for i in 5:
		var f: Figura = _gente[i]
		f.position.z = move_toward(f.position.z, Z + (1.15 if i == _va else 0.0), dt * 3.4)
		f.poner(Figura.quieto(_t + i * 1.7))
		f.rotation.y = PI + (sin(_t * 0.7) * 0.18 if i == _va else -f.position.x * 0.12)
		f.ojear(cam.position, 0.7)
		f.gesto("sonrisa" if i == _va else "normal")
	cam.keep_aspect = Camera3D.KEEP_WIDTH if m.vertical() else Camera3D.KEEP_HEIGHT
	cam.fov = 30.0 if m.vertical() else 34.0
	var ojo := Vector3(_x * 0.1, 1.5, Z + (8.4 if m.vertical() else 8.8))
	cam.transform = Transform3D(Basis(), ojo).looking_at(Vector3(_x * 0.1, 0.35 if m.vertical() else 0.95, Z))
	cam.h_offset = 0.0 if m.vertical() else 2.05
	cam.v_offset = 0.0


## De dónde sos: decide tus primeras ofertas y con qué selección terminás.
func pais() -> void:
	m.sin_modelo()
	var c: VBoxContainer = m.hoja("¿De dónde sos?", ir.bind(elegir))
	c.add_child(Kit.parrafo("De ahí van a ser tus primeras ofertas, y esa camiseta te espera al final.", 27, Color.WHITE))
	var ids: Array = Equipos.de_liga("sel")
	ids.sort_custom(func(a, b):
		var x: String = Equipos.original(a).nombre
		var y: String = Equipos.original(b).nombre
		return x == "Argentina" or (y != "Argentina" and x.naturalnocasecmp_to(y) < 0))
	var g := Kit.grilla(2 if m.vertical() else 4, 12)
	for id: int in ids:
		var q := Partida.club_libre(id)
		var nombre: String = Equipos.original(id).nombre
		g.add_child(Kit.crece(Kit.tocable("país " + nombre, Kit.fila(14, [Kit.escudo(q, 64), Kit.crece(_al_medio(Kit.renglon(nombre, 28, Kit.TINTA, true)))]), func(): _nacer(nombre), "claro", 98)))
	c.add_child(g)


static func _al_medio(l: Control) -> Control:
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func _nacer(nombre: String) -> void:
	_borrador.pais = nombre
	Partida.empezar_camino(_borrador)
	# El primero se juega ya; el mapa viene después.
	if Partida.siguiente_nivel() == 0:
		m.ir_camino(0)
	else:
		seguir()


# --- Los clubes ---

var _oferta := -1


func ofertas() -> void:
	var salto: bool = Partida.h.clubes.size() > 0
	var cuatro := Partida.camino_ofertas()
	if not _oferta in cuatro:
		_oferta = cuatro[0]
	var suyo := Partida.club_libre(_oferta)
	m.juego.cancha.armar(Camino.POTRERO, 1, Camino.ESQUINA)
	m.posar("brazos", Juego.ropa_mia(suyo, Partida.h))
	var c: VBoxContainer = m.bandeja("Te quieren los grandes" if salto else "¡Te vieron!", Callable(), 0.6, suyo)
	c.add_child(Kit.parrafo("Cuatro clubes preguntaron por vos." if salto else "El de la planilla hizo unas llamadas. Elegí dónde probarte.", 28))
	var g := Kit.grilla(2, 12)
	for id: int in cuatro:
		var q := Partida.club_libre(id)
		g.add_child(Kit.crece(Kit.tocable("oferta%d" % id, Kit.colm(4, [Kit.escudo(q, 92), Kit.medio(Kit.renglon(q.nombre, 29, Kit.TINTA, true)), Kit.medio(Kit.renglon(Equipos.liga(q.liga).nombre, 23, Kit.TINTA if id == _oferta else Kit.GRIS))]), func():
			_oferta = id
			ir(ofertas), "fuerte" if id == _oferta else "nube", 206)))
	c.add_child(g)
	var va := Kit.crece(Kit.boton("Elegir", _elegir_club.bind(_oferta), "fuerte", 44))
	m.pie([Kit.fila(12, [Kit.boton("Me quedo", _elegir_club.bind(Partida.h.clubes[0]), "nube", 30), va])] if salto else [va])


func _elegir_club(id: int) -> void:
	var sigue: bool = Partida.h.clubes.size() > 0 and Partida.h.clubes[0] == id
	var salto: bool = Partida.h.clubes.size() > 0
	Partida.h.clubes.append(id)
	Partida.guardar()
	var q := Partida.club_libre(id)
	Sonido.toca("logro")
	if salto and not sigue:
		ir(apreton.bind(id))
	elif salto:
		llegada(q, "Te quedás en casa", q.nombre, seguir)
	else:
		llegada(q, "Tu nuevo club", q.nombre, seguir)


func citado() -> void:
	Partida.h.citado = true
	Partida.guardar()
	var q := Partida.camino_club(Camino.SELECCION)
	llegada(q, "Te llamó la selección", q.nombre, seguir)


## Entrás caminando y aplaudís a la gente. Se saltea tocando.
func llegada(club: Dictionary, chico: String, grande: String, luego: Callable) -> void:
	ir(_llegar.bind(club, chico, grande, luego))


func _llegar(club: Dictionary, chico: String, grande: String, luego: Callable) -> void:
	m.juego.cancha.armar(club, 1, club)
	Sonido.club = club.nombre
	Sonido.ambiente(true, m.juego.cancha.nivel / 3.0)
	Sonido.toca("aplauso")
	_escena(_ver_llegada)
	_poner(Juego.ropa_mia(club, Partida.h), Vector3(0, 0, 40), PI)
	_cine(club, chico, grande, luego, 5.6)


## Escena de corrido: el cartel abajo y un toque para pasarla.
func _cine(club: Dictionary, chico: String, grande: String, luego: Callable, dura: float) -> void:
	_luego = luego
	_dura = dura
	var p: Control = m.nueva(true)
	p.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and _t > 0.4:
			_t = maxf(_t, _dura))
	var fila := Kit.fila(20, [Kit.escudo(club, 116), Kit.crece(Kit.colm(-4, [Kit.texto(chico, 29, Kit.GRIS, true), Kit.titulo_en(grande, 500, 64)]))])
	var caja := Kit.panel(Color.WHITE, 24, 0)
	caja.add_child(fila)
	var c := Kit.col(0, [Kit.franja(club, 20), caja])
	p.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN
	c.offset_bottom = -110
	if not m.vertical():
		c.anchor_left = 0.25
		c.anchor_right = 0.75
	for x: Control in p.find_children("*", "Control", true, false):
		x.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if DisplayServer.get_name() == "headless":
		_t = dura


func _termina() -> bool:
	if _t < _dura:
		return false
	var va := _luego
	_luego = Callable()
	if not va.is_null():
		va.call_deferred()
	return true


func _ver_llegada(dt: float) -> void:
	_t += dt
	var f: Figura = _gente[0]
	var z := 40.0 + minf(_t, 9.0) * 1.35
	f.position = Vector3(0, 0, z)
	f.andar(dt, f.position + Vector3(0, 0, 3), 0.0, _t)
	f.ojear(f.position + Vector3(sin(_t * 0.9) * 3.0, 2.6, 3.0), 0.8)
	f.gesto("sonrisa")
	_aplaudir(f, _t, smoothstep(0.5, 1.0, _t))
	var u := smoothstep(0.0, 5.6, _t)
	var cam: Camera3D = m.juego.camara
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.fov = 46.0
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	cam.transform = Transform3D(Basis(), Vector3(lerpf(2.4, -1.5, u), lerpf(0.5, 1.5, u), z + lerpf(3.0, 4.4, u))).looking_at(Vector3(0, 1.05 if m.vertical() else 1.25, z))
	_termina()


## Las palmas se juntan por encima de la cabeza, para la tribuna.
static func _aplaudir(f: Figura, t: float, w: float, donde := Vector3(0, 1.93, -0.22)) -> void:
	var abre := absf(sin(t * 8.5)) * 0.17 + 0.03
	var frente := f.global_transform.basis
	var medio := f.global_position + frente * donde
	f.alcanzar("hI", medio + frente * Vector3(-abre, 0, 0), w)
	f.alcanzar("hD", medio + frente * Vector3(abre, 0, 0), w)


# --- La firma ---

func firma() -> void:
	var club := Partida.camino_club(Camino.PARTIDOS)
	if _borrador.get("nombre", "") == "":
		_borrador = {nombre = Partida.h.nombre if Partida.h.nombre != "" else Carrera._nombre_al_azar(), numero = Partida.h.get("numero", 22)}
	m.juego.cancha.armar(club, 1, club)
	var viste := func(): m.posar("espalda", Juego.ropa_mia(club, Partida.h.merged(_borrador, true)))
	viste.call()
	var c: VBoxContainer = m.bandeja("¡Contratado!", Callable(), 0.45, club)
	c.add_child(Kit.parrafo("%s te hace contrato. ¿Qué va en la camiseta?" % club.nombre, 28))
	var nombre := LineEdit.new()
	nombre.text = _borrador.nombre
	nombre.max_length = 18
	nombre.placeholder_text = "Tu nombre"
	nombre.custom_minimum_size.y = 84
	nombre.text_changed.connect(func(t: String):
		var antes := Juego.apellido(_borrador.nombre)
		_borrador.nombre = t
		if Juego.apellido(t) != antes:
			viste.call())
	c.add_child(nombre)
	c.add_child(opcion("Número", flechas(range(2, 100), _borrador.numero - 2, func(i):
		_borrador.numero = i + 2
		viste.call(), 90)))
	m.pie([Kit.boton("Firmar", func():
		var n: String = _borrador.nombre.strip_edges()
		Partida.h.nombre = n if n != "" else "Zurdo"
		Partida.h.numero = _borrador.numero
		Partida.h.firmado = true
		Partida.guardar()
		Sonido.toca("logro")
		ir(apreton.bind(Partida.h.clubes[0])), "fuerte", 46)])


## El apretón de manos con el técnico, y la foto que después queda en el mapa.
func apreton(id: int) -> void:
	var club := Partida.club_libre(id)
	m.juego.cancha.armar(club, 1, club)
	Sonido.club = club.nombre
	_escena(_ver_apreton)
	var dado := RandomNumberGenerator.new()
	dado.seed = hash([id, "técnico"])
	var dt := Figura.rostro(dado)
	dt.merge({traje = true, guantes = "1c2338", c1 = "1c2338", c2 = "1c2338", dibujo = 0, short = "1c2338", medias = "1c2338", numero = 0, bot1 = "17181c", bot2 = "17181c", peinado = "raya", barba = 3}, true)
	_poner(Juego.ropa_mia(club, Partida.h), Vector3(-0.4, 0, Z), PI + 0.95)
	_poner(dt, Vector3(0.4, 0, Z), PI - 0.95)
	var destello := ColorRect.new()
	var primero: bool = Partida.h.clubes.size() == 1
	_cine(club, "Mi primer club" if primero else "Mi nuevo club", club.nombre, seguir, 4.6)
	destello.color = Color(1, 1, 1, 0)
	destello.name = "destello"
	destello.mouse_filter = Control.MOUSE_FILTER_IGNORE
	destello.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.pantalla.add_child(destello)


func _ver_apreton(dt: float) -> void:
	_t += dt
	var yo: Figura = _gente[0]
	var el: Figura = _gente[1]
	var junta := smoothstep(0.2, 0.7, _t)
	var suelta := smoothstep(3.0, 3.5, _t)
	var mano := Vector3(0.0, 1.06 + sin(_t * 9.0) * 0.03 * junta * (1.0 - smoothstep(1.4, 1.9, _t)), Z + 0.2)
	var cam: Camera3D = m.juego.camara
	for x: Array in [[yo, 1.0, -0.035], [el, -1.0, 0.035]]:
		var f: Figura = x[0]
		f.poner(Figura.quieto(_t + x[1]))
		f.alcanzar("hD", mano + Vector3(x[2], 0, 0), junta * (1.0 - suelta))
		f.ojear(cam.position if _t > 1.3 else (el if f == yo else yo).position + Vector3(0, 1.65, 0), 0.9)
		f.gesto("sonrisa")
	_aplaudir(el, _t, suelta, Vector3(0, 1.28, -0.36))
	var u := smoothstep(0.0, 4.6, _t)
	var lejos := 4.7 if m.vertical() else 2.7
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.fov = 42.0
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	cam.transform = Transform3D(Basis(), Vector3(lerpf(0.7, -0.5, u), 1.5, Z + lejos)).looking_at(Vector3(0, 0.95 if m.vertical() else 1.2, Z))
	if _t > 1.9 and not _hizo:
		_hizo = true
		_fotografiar()
	_termina()


func _fotografiar() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var p: Control = m.pantalla
	var centro: Vector2 = m.juego.camara.unproject_position(Vector3(0, 1.3, Z))
	await RenderingServer.frame_post_draw
	if not is_instance_valid(p) or m.pantalla != p:
		return
	var t := Juego.recorte(m.get_viewport(), centro, 0.92 if m.vertical() else 0.8)
	if t:
		t.get_image().save_jpg(ruta_foto(Partida.h.clubes.size() - 1), 0.85)
	Sonido.toca("control", 1.6)
	var d: ColorRect = p.get_node("destello")
	d.color.a = 0.9
	d.create_tween().tween_property(d, "color:a", 0.0, 0.35)


static func ruta_foto(i: int) -> String:
	return "user://firma%d.jpg" % i


static func foto(i: int) -> Texture2D:
	if not FileAccess.file_exists(ruta_foto(i)):
		return null
	var img := Image.load_from_file(ruta_foto(i))
	return ImageTexture.create_from_image(img) if img else null


# --- Después de cada gol ---

## La tapa del diario, sobre el festejo que sigue atrás.
func portada(r: Dictionary) -> void:
	var n: int = r.nivel
	var p: Control = m.nueva(true)
	var ultimo := n + 1 >= Camino.NIVELES.size()
	var f := Kit.fila(12, [Kit.boton_icono("mapa", ir.bind(m.mapa.camino), "nube", 112), Kit.boton_icono("otra", m.ir_camino.bind(n), "nube", 112)])
	var b := Kit.boton("Siguiente" if not ultimo else "Ver el mapa", _pasar.bind(n), "fuerte", 46)
	b.custom_minimum_size = Vector2(320, 112)
	f.add_child(b)
	p.add_child(Portada.new(r, m.juego.foto, f))


func _pasar(n: int) -> void:
	if Partida.falta_en_camino() != "":
		seguir()
	elif n + 1 < Camino.NIVELES.size():
		ir(m.mapa.camino.bind(n + 1, n))
	else:
		ir(m.mapa.camino)
