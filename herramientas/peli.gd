extends Node
## Una jugada entera cuadro por cuadro en una hoja.
## godot --path . --fixed-fps 60 res://herramientas/peli.tscn -- salida.png caso cada_cuántos_cuadros lado|juego [semilla]
## vista "rep": solo la repetición.
## Casos: atajada, gol, libre, globo, pase, corte, correr, mano, penal, rebobina, espacio, volea, gambeta, ellos, mio,
## ataja, ataja_mano, ataja_penal (se tira solo hacia el aro), nada (no se tira), rebote, vaselina
var j := Juego.new()
var a: PackedStringArray
var caso := ""
var hoja: Image
var n := 0
var k := 0
var jugo := 0
var desde := 0
var lateral: Camera3D
var fallo := false
const COL := 10
const FILAS := 3
const TAM := Vector2i(250, 540)


func _ready() -> void:
	a = OS.get_cmdline_user_args()
	caso = a[1]
	add_child(j)
	Partida.d.ajustes.repeticiones = true
	var mio: Dictionary = Partida.club_libre(24)
	var otro: Dictionary = Partida.club_libre(1)
	j.vestir(Juego.ropa_mia(mio, {numero = 10, peinado = "jopo", barba = 1}), Equipos.alternativa(mio, otro))
	j.cancha.armar(mio, 0, otro)
	var azar := RandomNumberGenerator.new()
	azar.seed = int(a[4]) if a.size() > 4 else 11
	j.azar.seed = 3
	j.rebobinadas = 1 if caso == "rebobina" else 0
	j.fallada.connect(func(_r): fallo = true)
	j.preparar(Jugada.situacion({libre = "libre", colgada = "libre", globo = "libre", pase = "jugada", corte = "jugada", correr = "jugada", espacio = "jugada", volea = "jugada", gambeta = "jugada", mano = "mano", vaselina = "mano", rebote = "jugada", penal = "penal"}.get(caso, "practica"), 0.35, azar))
	if caso in ["ellos", "mio"]:
		j.gol_ajeno(caso == "ellos", azar)
		k = 1
	if caso.begins_with("ataja_") or caso == "nada":
		k = 1
		var d := DibujoTrazo.new()
		d.juego = j
		var capa := CanvasLayer.new()
		add_child(capa)
		capa.add_child(d)
		j.atajada.connect(func(q): print("atajada: ", q))
		j.atajar(caso.trim_prefix("ataja_") if caso != "nada" else "mano", 0.35, azar)
	elif caso == "vaselina":
		j.sit.sale = 5.0
		j.base_arquero = Arquero.lugar(j.pelota.position, 5.0)
	if a[3] == "lado":
		lateral = Camera3D.new()
		add_child(lateral)
		lateral.make_current()
	hoja = Image.create(TAM.x * COL, TAM.y * FILAS, false, Image.FORMAT_RGB8)


func _tirar() -> void:
	var trazo := {curva = 0.0, potencia = 0.6, valido = true}
	var que := {que = "remate", destino = Vector3(2.9, 1.5, 0)}
	match caso:
		"atajada", "rebobina": que.destino = Vector3(2.2, 0.9, 0)
		"globo":
			que.destino = Vector3(3.0, 1.9, 0)
			trazo.potencia = 0.0
			trazo.curva = 0.8
		"libre": trazo.curva = 0.7
		"colgada":
			que.destino = Vector3(signf(j.pelota.position.x) * 2.9, 2.0, 0)
			trazo.potencia = 0.35
		"penal": que.destino = Vector3(2.6, 0.5, 0)
		"correr":
			if jugo == 0:
				que = {que = "conducir", destino = Vector3(j.pelota.position.x, 0, j.pelota.position.z) + Vector3(2, 0, -4)}
		"pase", "corte":
			if jugo == 0:
				que = {que = "pase", a = 1, destino = j.gente[1].pos}
				trazo.potencia = 0.45
	if caso == "vaselina":
		que.destino = Vector3(1.2, 4.0, 0)
		trazo.potencia = 0.2
	if caso == "rebote" and jugo == 0:
		for i in 400:
			que.destino = Vector3(j.azar.randf_range(1.5, 3.3) * (1 if i % 2 else -1), j.azar.randf_range(0.3, 2.0), 0)
			j.jugar(que, trazo)
			if j.acc.rebote.size():
				break
		jugo += 1
		print("rebote ", j.acc.rebote)
		return
	if jugo == 0 and caso in ["espacio", "volea", "gambeta"]:
		_buscar(que, trazo)
		jugo += 1
		return
	var quiere: String = {atajada = "atajada", colgada = "gol", rebobina = "atajada", gol = "gol", corte = "cortado", pase = "pase"}.get(caso, "")
	for i in 60:
		j.jugar(que, trazo)
		if quiere == "" or jugo > 0 or j.acc.resultado == quiere:
			break
		if que.que == "pase":
			que.a = 1 + (i % (j.gente.size() - 1))
			que.destino = j.gente[que.a].pos
			j.azar.randf()
			trazo.potencia = fposmod(trazo.potencia + 0.13, 0.9)
	jugo += 1
	print(caso, " ", que.que, ": ", j.acc.resultado, " tarda ", snappedf(j.acc.t_final, 0.01), " ", j.acc.get("rapidez", 0.0) * 3.6)


## Prueba lugares hasta que sale lo que se quiere ver.
func _buscar(que: Dictionary, trazo: Dictionary) -> void:
	var p := j.pelota.position * Vector3(1, 0, 1)
	var dado := RandomNumberGenerator.new()
	for i in 400:
		trazo.potencia = 0.9 if caso == "volea" else 0.4
		if caso == "gambeta":
			que.que = "conducir"
			que.destino = p + Vector3(dado.randf_range(-6, 6), 0, dado.randf_range(-6, -2)).limit_length(6.5)
		else:
			que.que = "pase"
			que.destino = Vector3(dado.randf_range(-14, 14), 0, dado.randf_range(5, p.z - 3))
			que.a = Jugada.quien_llega(que.destino, j.gente.map(func(g): return g.pos), 0)
			if que.a < 0 or j.gente[que.a].pos.distance_to(que.destino) < 4.0:
				continue
		var antes: Array = j.gente.map(func(g): return g.pos)
		j.jugar(que, trazo)
		if j.acc.corta == -1 and (caso == "espacio" or (caso == "volea" and Jugada.es_volea(j.acc)) or j.acc.get("pasados", {}).size() > 0):
			print(caso, " ", j.acc.t_final, " ", que)
			return
		for g in j.gente.size():
			j.gente[g].pos = antes[g]


func _process(_dt: float) -> void:
	n += 1
	if n > 1500:
		hoja.save_png(a[0])
		get_tree().quit()
	RenderingServer.render_loop_enabled = false # solo se dibuja lo que se guarda
	if lateral:
		var foco := j.pelota.position * Vector3(1, 0, 1) + Vector3(0, 1.0, 0)
		if caso in ["atajada", "gol", "globo", "libre", "penal"]:
			foco = Vector3(j.arquero.position.x * 0.4, 1.0, 0.5)
			lateral.position = Vector3(1.5, 1.7, 8.5)
			lateral.fov = 52
		else:
			lateral.position = foco + Vector3(-8.5, 3.0, 3.0)
			lateral.fov = 60
		lateral.look_at(foco)
	if j.estado == Juego.ESPERA:
		desde += 1
		if desde == (3 if a[3] == "lado" else 20) and jugo < (2 if caso in ["pase", "correr", "espacio", "volea", "gambeta", "rebote"] else 1):
			desde = 0
			_tirar()
	elif j.estado == Juego.ATAJA and caso.begins_with("ataja_") and not j._ataja.listo:
		var x := j.aro()
		if x.size() and x.r < 0.72:
			j._tirarse(x.p)
	elif j.estado == Juego.DECIDE and caso == "rebobina" and fallo:
		fallo = false
		j.rebobinar()
	var arranca: bool = j.estado == Juego.REPETICION if a[3] == "rep" else (j.estado != Juego.ENTRADA or a[3] == "juego")
	if a[3] == "rep" and k > 0:
		arranca = true
	if arranca:
		if k % int(a[2]) == 0:
			_foto(k / int(a[2]))
		k += 1


func _foto(i: int) -> void:
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	var v := get_viewport().get_texture().get_image()
	v.convert(Image.FORMAT_RGB8)
	v.resize(TAM.x, TAM.y)
	hoja.blit_rect(v, Rect2i(Vector2i.ZERO, TAM), Vector2i(i % COL * TAM.x, i / COL * TAM.y))
	if i == COL * FILAS - 1:
		hoja.save_png(a[0])
		get_tree().quit()
