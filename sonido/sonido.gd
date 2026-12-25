extends Node
## Efectos (herramientas/sonidos.py) y hinchada (herramientas/canticos.py).

const EFECTOS := ["patada", "pase", "palo", "red", "guantes", "silbato", "final", "toque", "logro", "pique", "control", "rebobina"]
## Los cánticos están apagados: no convencían. Las grabaciones siguen en el proyecto, pero no van en la versión web.
## Para volver a prenderlos: true acá y sacar `sonido/canto_*, sonido/nombres/*` de exclude_filter en export_presets.cfg.
const CANTAN := false
const PUBLICO := ["gol", "uh", "bronca", "aplauso"]
## Qué se canta según cómo viene el partido.
const REPERTORIO := {arriba = ["saltando", "temporal", "marcha", "zurdazo", "nombre"], parejo = ["marcha", "temporal", "dale", "buenas", "nombre", "saltando"], abajo = ["querer", "buenas", "dale", "nombre"]}
const VUELTAS := {marcha = 1, saltando = 2, querer = 1, dale = 2, temporal = 2, buenas = 1, zurdazo = 2, nombre = 3}

var aliento := 0.0 ## 0..1: cuánto se está cantando ahora. La tribuna salta con esto.
var animo := "parejo"
var cantando := ""
var club := "" ## de quién es la hinchada: así la nombra
var proximo := "" ## qué cantar primero, si está pedido
var _ultimo := ""
var _sonidos := {}
var _voces: Array[AudioStreamPlayer] = []
var _ambiente := AudioStreamPlayer.new()
var _coro := AudioStreamPlayer.new()
var _prendido := false
var _faltan := 0.0 ## segundos hasta el próximo cántico
var _quedan := 0.0 ## segundos que le quedan al actual
var _nivel := 0.0
var _tope := 1.0


func _ready() -> void:
	for n in EFECTOS:
		_sonidos[n] = load("res://sonido/%s.wav" % n)
	for n in PUBLICO:
		_sonidos[n] = load("res://sonido/%s.ogg" % n)
	for n: String in VUELTAS:
		if not CANTAN or n == "nombre":
			continue
		_sonidos[n] = load("res://sonido/canto_%s.ogg" % n)
		_sonidos[n].loop = true
	for i in 10:
		var v := AudioStreamPlayer.new()
		add_child(v)
		_voces.append(v)
	_ambiente.stream = load("res://sonido/ambiente.ogg")
	_ambiente.stream.loop = true
	add_child(_ambiente)
	add_child(_coro)


func toca(nombre: String, tono := 1.0) -> void:
	var vol: float = Partida.d.ajustes.publico if nombre in PUBLICO else Partida.d.ajustes.sonido
	if vol <= 0.01:
		return
	for v in _voces:
		if not v.playing:
			v.stream = _sonidos[nombre]
			v.volume_db = linear_to_db(vol)
			v.pitch_scale = tono
			v.play()
			return


## `gente`: 0 potrero … 1 estadio lleno. En el potrero hay pocos y cantan bajito.
func ambiente(prendido: bool, gente := 1.0, menu := false) -> void:
	_prendido = prendido
	_tope = lerpf(0.6, 1.0, gente) * (0.45 if menu else 1.0)
	animo = "parejo"
	if prendido:
		_faltan = 0.2
		if not _ambiente.playing:
			_ambiente.play()
	else:
		_ambiente.stop()
		callar(0.0)


## "¡Boca! ¡Boca!": hay una grabación por cada club de habla hispana y cada selección.
func de_club(nombre: String) -> AudioStream:
	var clave := ""
	for l in Equipos.grito(nombre).to_lower():
		clave += str({"á": "a", "é": "e", "í": "i", "ó": "o", "ú": "u", "ü": "u", "ñ": "n"}.get(l, l if l in "abcdefghijklmnopqrstuvwxyz0123456789" else "_"))
	while clave.contains("__"):
		clave = clave.replace("__", "_")
	var ruta := "res://sonido/nombres/%s.ogg" % clave.trim_suffix("_")
	return load(ruta) if ResourceLoader.exists(ruta) else null


func sonando() -> bool:
	return _prendido


## Corta el cántico; vuelven a cantar después de `segundos`.
func callar(segundos: float) -> void:
	_quedan = minf(_quedan, 0.35)
	_faltan = segundos
	if not _prendido:
		_quedan = 0.0
		_nivel = 0.0
		_coro.stop()
		cantando = ""


func cantar(cual: String) -> void:
	if not CANTAN:
		return
	if cual == "nombre" and de_club(club) == null:
		cual = "marcha"
	cantando = cual
	_ultimo = cual
	_coro.stream = de_club(club) if cual == "nombre" else _sonidos[cual]
	_coro.stream.loop = true
	_coro.volume_db = -60.0
	_nivel = 0.0
	_quedan = _coro.stream.get_length() * VUELTAS[cual]
	_coro.play()


func _process(dt: float) -> void:
	# Sin cánticos la tribuna igual se mueve, más si van ganando.
	aliento = move_toward(aliento, _nivel if cantando != "" else (0.0 if CANTAN or not _prendido else {arriba = 0.6, parejo = 0.3, abajo = 0.12}[animo]), dt)
	if not _prendido:
		return
	var vol: float = Partida.d.ajustes.publico
	_ambiente.volume_db = linear_to_db(maxf(0.0001, vol * (0.4 if CANTAN else 0.6) * _tope))
	if not CANTAN:
		return
	if cantando == "":
		_faltan -= dt
		if _faltan <= 0.0 and vol > 0.01:
			var lista: Array = REPERTORIO[animo].filter(func(x): return x != _ultimo and (x != "nombre" or de_club(club) != null))
			cantar(proximo if proximo != "" else lista[randi() % lista.size()])
			proximo = ""
		return
	_quedan -= dt
	# Arrancan unos pocos, se prende el resto y se van apagando.
	_nivel = move_toward(_nivel, clampf(_quedan / 0.8, 0.0, 1.0), dt * (1.6 if _quedan > 0.8 else 3.0))
	_coro.volume_db = linear_to_db(maxf(0.0001, vol * (0.95 if cantando == "nombre" else 1.3) * _tope * _nivel))
	if _quedan <= 0.0:
		_coro.stop()
		cantando = ""
		_faltan = maxf(_faltan, randf_range(1.2, 3.5))
