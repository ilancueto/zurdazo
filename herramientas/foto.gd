extends Node
## Saca fotos de una jugada: godot --path . --fixed-fps 60 res://herramientas/foto.tscn -- carpeta caso nivel hora
var j := Juego.new()
var dir := ""
var caso := "tiro"
var n := 0
var fotos := []
var listo := false
var hecho := false
var espera := 0

const CASOS := {
	tiro = ["practica", "remate", [-0.25, 0.0, 0.2, 0.75]],
	libre = ["libre", "remate", [-0.25, 0.3, 0.6, 0.9]],
	pase = ["jugada", "pase", [0.0, 0.5, 9.0]],
	correr = ["jugada", "conducir", [0.1, 0.35, 0.6, 9.0]],
	gol = ["practica", "remate", [0.0, 0.8, 2.0]],
}


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	dir = a[0]
	caso = a[1]
	add_child(j)
	var mio: Dictionary = Partida.club_libre([24, 60, 5, 1][int(a[2])])
	var otro: Dictionary = Partida.club_libre(1)
	j.vestir(Juego.ropa_mia(mio, {numero = 10, peinado = "jopo", barba = 1}), Equipos.alternativa(mio, otro))
	j.cancha.sombras = a.size() < 5
	j.cancha.armar(mio, int(a[3]), otro)
	var azar := RandomNumberGenerator.new()
	azar.seed = 11
	j.azar.seed = 3
	j.preparar(Jugada.situacion(CASOS[caso][0], 0.3, azar))
	fotos = CASOS[caso][2].duplicate()


func _process(_dt: float) -> void:
	n += 1
	if j.estado == Juego.ENTRADA:
		if n in [12, 40, 60, 80]:
			foto("a%02d" % n)
		return
	if not hecho and espera == 0:
		foto("quieto")
	espera += 1
	if espera == 3:
		hecho = true
		var que := {que = CASOS[caso][1], destino = Vector3(-2.9, 1.7, 0)}
		var trazo := {curva = -0.7, potencia = 0.62, valido = true}
		if que.que == "pase":
			que.a = 1
			que.destino = j.gente[1].pos
			trazo.curva = 0.0
		elif que.que == "conducir":
			que.destino = Vector3(j.pelota.position.x, 0, j.pelota.position.z) + Vector3(2, 0, -4)
		j.jugar(que, trazo)
		if caso == "gol":
			while j.acc.resultado != "gol":
				j.jugar(que, trazo)
		print(caso, ": ", j.acc.resultado, " ", j.acc.t_final)
	if hecho:
		var tb: float = j.reloj - j.acc.arranque
		if j.estado == Juego.FESTEJO:
			if not listo and j.reloj > 0.7:
				listo = true
				foto("festejo")
				get_tree().quit()
		elif j.estado == Juego.ACCION and fotos.size() and tb >= fotos[0]:
			fotos.pop_front()
			foto("%d" % (CASOS[caso][2].size() - fotos.size()))
		elif j.estado in [Juego.ACOMODA, Juego.NADA] or (fotos.is_empty() and caso != "gol"):
			foto("fin")
			get_tree().quit()


func foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [dir, caso, nombre])
