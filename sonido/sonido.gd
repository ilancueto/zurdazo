extends Node
## Reproduce los efectos. Todos salen de herramientas/sonidos.py.

const NOMBRES := ["patada", "pase", "palo", "red", "guantes", "silbato", "final", "gol", "uh", "toque", "logro"]
const PUBLICO := ["gol", "uh"]
var _efectos := {}
var _voces: Array[AudioStreamPlayer] = []
var _ambiente := AudioStreamPlayer.new()


func _ready() -> void:
	for n in NOMBRES:
		_efectos[n] = load("res://sonido/%s.wav" % n)
	for i in 8:
		var v := AudioStreamPlayer.new()
		add_child(v)
		_voces.append(v)
	var a: AudioStreamWAV = load("res://sonido/ambiente.wav").duplicate()
	a.loop_mode = AudioStreamWAV.LOOP_FORWARD
	a.loop_begin = 0
	a.loop_end = int(a.get_length() * a.mix_rate)
	_ambiente.stream = a
	add_child(_ambiente)


func toca(nombre: String, tono := 1.0) -> void:
	var vol: float = Partida.d.ajustes.publico if nombre in PUBLICO else Partida.d.ajustes.sonido
	if vol <= 0.01:
		return
	for v in _voces:
		if not v.playing:
			v.stream = _efectos[nombre]
			v.volume_db = linear_to_db(vol)
			v.pitch_scale = tono
			v.play()
			return


func ambiente(prendido: bool) -> void:
	var vol: float = Partida.d.ajustes.publico * 0.5
	if not prendido or vol <= 0.01:
		_ambiente.stop()
		return
	_ambiente.volume_db = linear_to_db(vol)
	if not _ambiente.playing:
		_ambiente.play()
