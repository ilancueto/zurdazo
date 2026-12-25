extends Node
## Mezcla la tribuna en vivo con grabaciones de hinchadas reales (herramientas/hinchada.py) y pone la canción de los menús (herramientas/cancion.py).
##
## Tres capas: el `mar` de gente no para nunca, el `ataque` crece cuando la jugada se arrima al arco
## y los `bombos` arrancan, cantan un rato y se apagan. Los gritos (gol, uh…) van sueltos por encima.
## Mientras habla el relator, todo lo de la tribuna baja.

const EFECTOS := ["patada", "pase", "palo", "red", "guantes", "silbato", "final", "toque", "logro", "pique", "control", "rebobina"]
const PUBLICO := ["gol", "gol_2", "uh", "uh_2", "bronca", "aplauso", "barrio", "recibimiento"]
const VARIANTES := {gol = ["gol", "gol_2"], uh = ["uh", "uh_2"]}
const BOMBOS := ["bombos_1", "bombos_2", "bombos_3"]
const MARGEN := 0.3 ## los que dan la vuelta repiten al final este pedazo del comienzo
## Segundos de murmullo entre un canto y otro, y con cuántas ganas cantan, según cómo va el partido.
const GANAS := {arriba = [2.0, 6.0, 1.0], parejo = [4.0, 10.0, 0.85], abajo = [9.0, 18.0, 0.6]}

var aliento := 0.0 ## 0..1: cuánto se está cantando ahora. La tribuna salta con esto.
var animo := "parejo"
var peligro := 0.0 ## 0..1: qué tan cerca está el gol. Lo dice juego.gd en cada cuadro.
var cantando := ""
var _gente := 0.0
var _menu := true
var _prendido := false
var _emocion := 0.0
var _euforia := 0.0 ## después de un grito quedan todos hablando
var _tapa := 0.0 ## y el canto se corta un momento
var _faltan := 0.0
var _quedan := 0.0
var _nivel := 0.0
var _ultimo := ""
var _sonidos := {}
var _voces: Array[AudioStreamPlayer] = []
var _por_preparar := []
var _cada := 0.0
var _cintas := {} ## nombre: {dura, vuelta, va, vol, suena, voz}
var _web: JavaScriptObject
var _boca := AudioStreamPlayer.new()
var _frases := {} ## momento: [grabaciones]
var _oidas := {} ## grabación: cuándo sonó
var _dira := "" ## lo que está por decir, dentro de _espera segundos
var _espera := 0.0
var _habla := 0.0 ## 0..1: cuánto se corrió la tribuna para que se oiga al relator
var _azar := RandomNumberGenerator.new()


func _ready() -> void:
	for n in EFECTOS:
		_sonidos[n] = load("res://sonido/%s.wav" % n)
	for n in PUBLICO:
		_sonidos[n] = load("res://sonido/%s.ogg" % n)
	_frases = Relator.frases()
	for momento in _frases:
		for n in _frases[momento]:
			_sonidos[n] = load(Relator.CARPETA + n + ".ogg")
	add_child(_boca)
	_por_preparar = _sonidos.values()
	for i in 12:
		var v := AudioStreamPlayer.new()
		add_child(v)
		_voces.append(v)
	if OS.has_feature("web"):
		_web = JavaScriptBridge.get_interface("zurdazoCinta")
	for n: String in ["cancion", "mar", "ataque"] + BOMBOS:
		var s: AudioStreamMP3 = load("res://sonido/%s.mp3" % n)
		var x := {dura = s.get_length(), vuelta = not n in BOMBOS, va = 0.0, vol = 0.0, suena = false, voz = null}
		if _web:
			_web.carga(n, Marshalls.raw_to_base64(s.data), x.dura - MARGEN if x.vuelta else 0.0)
		else:
			s.loop = x.vuelta
			s.loop_offset = MARGEN
			x.voz = AudioStreamPlayer.new()
			x.voz.stream = s
			add_child(x.voz)
		_cintas[n] = x


# --- Lo largo: en la web lo toca el navegador (web/pagina.html), que lo descomprime sin frenar el juego ---

func _poner(n: String, vol: float) -> void:
	var x: Dictionary = _cintas[n]
	if vol < 0.004:
		if x.suena:
			x.suena = false
			x.vol = 0.0
			if _web:
				_web.para(n)
			else:
				x.voz.stop()
		return
	if not x.suena:
		x.suena = true
		x.vol = vol
		if _web:
			_web.toca(n, vol)
		else:
			x.voz.volume_db = linear_to_db(vol)
			x.voz.play()
	elif absf(vol - x.vol) > 0.012:
		x.vol = vol
		if _web:
			_web.nivel(n, vol)
		else:
			x.voz.volume_db = linear_to_db(vol)


func toca(nombre: String, tono := 1.0) -> void:
	var gente := nombre in PUBLICO
	var vol: float = Partida.d.ajustes.publico if gente else Partida.d.ajustes.sonido
	if gente:
		# En el potrero miran cuatro gatos: no puede rugir un estadio.
		if _gente < 0.3 and nombre in ["gol", "aplauso", "recibimiento"]:
			nombre = "barrio"
		elif _gente < 0.3:
			vol *= 0.3
		else:
			vol *= lerpf(0.65, 1.0, _gente)
		_euforia = maxf(_euforia, 1.0 if nombre in ["gol", "recibimiento"] else 0.5)
		_tapa = maxf(_tapa, 1.0 if nombre in ["gol", "bronca"] else 0.45)
		if VARIANTES.has(nombre):
			nombre = VARIANTES[nombre].pick_random()
	if nombre == "rebobina":
		_enmudecer()
	if vol <= 0.01:
		return
	for v in _voces:
		if not v.playing:
			v.stream = _sonidos[nombre]
			v.set_meta("gente", vol if gente else 0.0)
			v.volume_db = linear_to_db(vol * (_corrida() if gente else 1.0))
			v.pitch_scale = tono * randf_range(0.97, 1.03)
			v.play()
			return


## El relator dice algo de esa jugada, si tiene una frase para la ocasión. `pide`: ver Relator.momentos.
func relata(pide: Array, espera := 0.0) -> void:
	if not Partida.d.ajustes.relata or float(Partida.d.ajustes.relator) <= 0.01:
		return
	var ahora := Time.get_ticks_msec() / 1000.0
	var hace := {}
	for n in _oidas:
		hace[n] = ahora - _oidas[n]
	var n := Relator.elegir(_frases, pide, hace, _azar)
	if n != "":
		_oidas[n] = ahora
		_dira = n
		_espera = espera


## Para que se oiga cómo queda el volumen, aunque la frase haya sonado recién.
func probar_relator() -> void:
	_enmudecer()
	_oidas.clear()
	relata(["gol"])


func _enmudecer() -> void:
	_dira = ""
	_boca.stop()


func _hablar(dt: float) -> void:
	if _dira != "":
		_espera -= dt
		if _espera <= 0.0:
			_boca.stream = _sonidos[_dira]
			_boca.play()
			_dira = ""
	_boca.volume_db = linear_to_db(maxf(0.001, Partida.d.ajustes.relator))
	var pronto := _boca.playing or (_dira != "" and _espera < 0.15)
	_habla = move_toward(_habla, 1.0 if pronto else 0.0, dt * (5.0 if pronto else 1.3))
	for v in _voces:
		if v.playing and v.get_meta("gente", 0.0) > 0.0:
			v.volume_db = linear_to_db(v.get_meta("gente") * _corrida())


func _corrida() -> float:
	return 1.0 - 0.75 * _habla


## `gente`: 0 potrero … 1 estadio lleno. En los menús suena la canción y la hinchada queda de fondo.
func ambiente(prendido: bool, gente := 1.0, menu := false) -> void:
	_prendido = prendido
	_gente = clampf(gente, 0.0, 1.0)
	_menu = menu
	animo = "parejo"
	peligro = 0.0
	_euforia = 0.0
	callar(1.0)
	_enmudecer()


func sonando() -> bool:
	return _prendido


## Corta el canto; vuelven a cantar después de `segundos`.
func callar(segundos: float) -> void:
	_quedan = minf(_quedan, 0.8)
	_faltan = segundos


func _process(dt: float) -> void:
	_preparar(dt)
	_hablar(dt)
	var publico: float = Partida.d.ajustes.publico if _prendido else 0.0
	_euforia = move_toward(_euforia, 0.0, dt / 9.0)
	_tapa = move_toward(_tapa, 0.0, dt / 4.0)
	_emocion = move_toward(_emocion, 0.0 if _menu else peligro, dt * (1.1 if peligro > _emocion else 0.45))
	_bombear(dt)
	aliento = move_toward(aliento, maxf(_nivel, 0.0 if _menu or not _prendido else {arriba = 0.45, parejo = 0.25, abajo = 0.1}[animo]), dt)
	_poner("cancion", _acercar("cancion", float(Partida.d.ajustes.musica) * 0.9 if _menu and _prendido else 0.0, dt * 0.7))
	_poner("mar", _corrida() * _acercar("mar", publico * lerpf(0.12, 0.85, _gente) * (0.22 if _menu else 1.0 + 0.4 * _euforia), dt * 1.2))
	_poner("ataque", publico * 0.9 * _gente * _emocion * _emocion * _corrida())


func _acercar(n: String, hasta: float, paso: float) -> float:
	_cintas[n].va = move_toward(_cintas[n].va, hasta, paso)
	return _cintas[n].va


func _bombear(dt: float) -> void:
	var hay := _prendido and not _menu and _gente > 0.25
	if cantando == "":
		_faltan -= dt
		_nivel = 0.0
		if hay and _faltan <= 0.0:
			cantando = BOMBOS.filter(func(x): return x != _ultimo).pick_random()
			_ultimo = cantando
			_quedan = _cintas[cantando].dura
			_nivel = 0.05
		return
	_quedan = _quedan - dt if hay else minf(_quedan - dt, 0.8)
	_nivel = move_toward(_nivel, clampf(_quedan / 0.8, 0.0, 1.0), dt * (0.8 if _quedan > 0.8 else 1.5))
	_poner(cantando, float(Partida.d.ajustes.publico) * GANAS[animo][2] * lerpf(0.5, 1.0, _gente) * _nivel * (1.0 - 0.65 * _tapa) * _corrida())
	if _quedan <= 0.0:
		_poner(cantando, 0.0)
		cantando = ""
		_faltan = maxf(_faltan, randf_range(GANAS[animo][0], GANAS[animo][1]))


## En la web cada sonido corto se descomprime la primera vez que suena y eso traba un cuadro: mejor de a uno y antes.
func _preparar(dt: float) -> void:
	_cada += dt
	if _por_preparar.is_empty() or _cada < 0.25 or not OS.has_feature("web"):
		return
	_cada = 0.0
	AudioServer.register_stream_as_sample(_por_preparar.pop_back())
