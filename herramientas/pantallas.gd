extends Node
## Saca fotos de las pantallas: godot --path . --resolution 720x1558 res://herramientas/pantallas.tscn -- carpeta grupo
## Usa una partida propia que no se guarda.


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Partida.guarda = false
	Partida.d = Partida.nueva()
	Partida.d.ajustes.calidad = 1
	var m = load("res://main.tscn").instantiate()
	add_child(m)
	await get_tree().process_frame
	for n in 8:
		Partida.d.camino[str(n)] = [1, n % 2, int(n < 4)]
	if a[1] != "crear":
		Partida.empezar({nombre = "Lauti Bravo", numero = 10, piel = 1, pelo = 0, peinado = "jopo", barba = 1, cara = 0, pais = "Argentina"}, 60)
	var azar := RandomNumberGenerator.new()
	if a[1] == "larga":
		while Partida.c.temporada < 3 or Partida.c.fecha < 9:
			if Partida.proximo().is_empty():
				Partida.seguir(Partida.c.cierre.ofertas[0] if Partida.c.cierre.ofertas.size() else Partida.c.club)
			else:
				Partida.terminar({favor = 2 + azar.randi() % 3, contra = 1, goles = 2, asist = 1, penales = 0})
	var fin := {nivel = 7, estrellas = [1, 1, 1], antes = [1, 0, 0], jugada = {resultado = "gol", kmh = 96}}
	var i: Inicio = m.inicio
	var p: Mapa = m.mapa
	var c: Carrera = m.carrera
	var u: Mundo = m.mundo
	u._liga = "arg1"
	var grupos := {
		crear = [["titulo", i.titulo], ["crear", c.nueva], ["prueba", m.ir_prueba.bind({peinado = "jopo", piel = 1})], ["ofertas", c.fin_prueba.bind({modo = "prueba", puntos = 58, goles = 5, hechas = [10, 10, 4, 0, 10, 4, 10, 10, 0]})], ["ayuda", i.ayuda], ["ajustes", i.ajustes.bind(i.titulo)]],
		carrera = [["titulo2", i.titulo], ["centro", c.centro], ["tabla", c.tabla], ["jugador", c.jugador], ["copas", c.copas]],
		larga = [["centro2", c.centro], ["vitrina", c.vitrina], ["tabla2", c.tabla], ["finpartido", c.fin_partido.bind({favor = 3, contra = 1, goles = 2, asist = 1, xp = 90, fama = 6, gano = true, empato = false, penales = 0, trofeo = "Copa del País", subio = 1, prox = {rival = 3, local = true, mio = 1, tipo = "nacional"}, club = Partida.club(1)})]],
		camino = [["camino", p.camino], ["paso", p.paso.bind(4)], ["fincamino", p.fin_camino.bind(fin)], ["paso25", p.paso.bind(25)]],
		mundo = [["paises", u.paises], ["liga", u.liga], ["club", u.club.bind(1, u.liga)], ["editar", u.editar.bind(38, u.liga)], ["simbolos", u.simbolos.bind(38, u.liga)], ["tienda", m.vestuario.tienda]],
		tiro = [["barrera", m.ir_partido]],
		festejo = [["festejo", m.ir_partido]],
		equipo = [["salida", m.ir_partido], ["espacio", m.ir_partido], ["gambeta", m.ir_partido], ["centro", m.ir_partido], ["foto", c.fin_partido.bind({favor = 2, contra = 1, goles = 1, asist = 1, xp = 60, fama = 4, gano = true, empato = false, penales = 0, trofeo = "", subio = 0, prox = {rival = 3, local = true, mio = 1, tipo = "liga"}, club = Partida.club(1)})]],
		juego = [["nivel5", m.ir_camino.bind(4)], ["nivel25", m.ir_camino.bind(24)], ["partido", m.ir_partido], ["presenta", m.ir_partido], ["gol", m.ir_partido]],
	}
	for x: Array in grupos[a[1]]:
		if x[0] in ["crear", "prueba", "ofertas"]:
			m._sacar_hud()
			m.partido.modo = ""
			x[1].call()
		elif a[1] in ["juego", "equipo", "tiro", "festejo"] and x[0] != "foto":
			m._sacar_hud()
			x[1].call()
		else:
			m.ir(x[1])
		RenderingServer.render_loop_enabled = false # sólo se dibuja el cuadro de la foto
		for k in ({partido = 620, presenta = 60, gol = 640, nivel5 = 130, nivel25 = 130, salida = 250, espacio = 380, gambeta = 380, centro = 380, barrera = 380, festejo = 640}.get(x[0], 45)):
			await get_tree().process_frame
		if x[0] in ["gol", "festejo"]:
			# Un remate que termina en gol, en el momento del cartel.
			var j: Juego = m.juego
			var que := {que = "remate", destino = Vector3(-2.9, 1.7, 0)}
			var dado := RandomNumberGenerator.new()
			dado.seed = 3
			j.preparar(Jugada.situacion("mano", 0.1, dado))
			while j.estado != Juego.ESPERA:
				await get_tree().process_frame
			j.acc = {}
			while j.acc.get("resultado", "") != "gol":
				j.estado = Juego.ESPERA
				j.jugar(que, {curva = -0.5, potencia = 0.7, valido = true})
			while not j.acc.get("dicho", false):
				await get_tree().process_frame
			for k in (32 if x[0] == "gol" else 95):
				await get_tree().process_frame
		if x[0] == "barrera":
			var j: Juego = m.juego
			var dado := RandomNumberGenerator.new()
			dado.seed = 6
			j.preparar(Jugada.situacion("libre", 0.4, dado))
			while j.estado != Juego.ESPERA:
				await get_tree().process_frame
			var de := j.camara.unproject_position(j.pelota.position)
			var hasta := j.camara.unproject_position(Vector3(signf(j.pelota.position.x) * 2.8, 2.0, 0))
			j._dibujando = true
			j._desde_ms = Time.get_ticks_msec() - 600
			j._puntos = PackedVector2Array()
			for k in 21:
				j._puntos.append(de.lerp(hasta, k / 20.0) + Vector2(sin(k / 20.0 * PI) * 40.0, 0))
			j._previa()
		if x[0] in ["espacio", "gambeta", "centro"]:
			var j: Juego = m.juego
			var dado := RandomNumberGenerator.new()
			for n in 200:
				dado.seed = n + 5
				var s := Jugada.situacion("jugada", 0.4, dado)
				if s.has("centro") == (x[0] == "centro"):
					j.preparar(s)
					break
			while j.estado != Juego.ESPERA:
				await get_tree().process_frame
			for k in 14:
				await get_tree().process_frame
			var pies := j.pelota.position
			var meta: Vector3 = pies + (j.rivales[0].pos - pies).normalized() * 5.0 + Vector3(2.0, 0, 0)
			if x[0] != "gambeta":
				meta = j.gente[2].pos + Vector3(2.5, 0, -3.5)
			var de := j.camara.unproject_position(pies)
			var hasta := j.camara.unproject_position(meta * Vector3(1, 0, 1))
			j._dibujando = true
			j._desde_ms = Time.get_ticks_msec() - (150 if x[0] == "centro" else 420)
			j._puntos = PackedVector2Array()
			for k in 21:
				j._puntos.append(de.lerp(hasta, k / 20.0) + Vector2(sin(k / 20.0 * PI) * 26.0, 0))
			j._previa()
		RenderingServer.render_loop_enabled = true
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], x[0]])
	get_tree().quit()
