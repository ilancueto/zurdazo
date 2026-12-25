extends Node
## Saca fotos de las pantallas: godot --path . --resolution 720x1558 res://herramientas/pantallas.tscn -- carpeta grupo
## Usa una partida propia que no se guarda.


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Partida.guarda = false
	Partida.d = Partida.nueva()
	Partida.d.ajustes.calidad = int(OS.get_environment("CALIDAD")) if OS.has_environment("CALIDAD") else 1
	var m = load("res://main.tscn").instantiate()
	add_child(m)
	await get_tree().process_frame
	for n in 8:
		Partida.d.camino[str(n)] = [1, n % 2, int(n < 4)]
	if a[1] != "crear":
		Partida.empezar({nombre = "Lauti Bravo", numero = 10, piel = 1, pelo = 0, peinado = "jopo", barba = 1, cara = 0, pais = "Argentina"}, 60)
	Partida.d.ajustes.atajar = a[1] == "arco"
	var azar := RandomNumberGenerator.new()
	if a[1] == "larga":
		while Partida.c.temporada < 3 or Partida.c.fecha < 9:
			if Partida.proximo().is_empty():
				Partida.seguir(Partida.c.cierre.ofertas[0] if Partida.c.cierre.ofertas.size() else Partida.c.club)
			else:
				Partida.terminar({favor = 2 + azar.randi() % 3, contra = 1, goles = 2, asist = 1, penales = 0})
	if a[1] in ["mapa", "historia", "partidos", "portada", "lecciones"]:
		Partida.empezar_camino({nombre = "Lauti Bravo", numero = 31, piel = 1, pelo = 0, peinado = "jopo", barba = 1, cara = 0, pais = "Argentina"})
	if a[1] in ["mapa", "partidos", "portada"]:
		Partida.h.clubes = [60, 200]
		Partida.h.firmado = true
	if a[1] in ["historia", "lecciones"]:
		Partida.d.camino = {}
		if a[1] == "historia":
			Partida.d.carrera = {}
			for n in 2:
				Partida.d.camino[str(n)] = [1, 1, 0]
	var x_partido := {mio = Partida.camino_club(8), otro = Partida.camino_rival(8), local = true}
	var i: Inicio = m.inicio
	var p: Mapa = m.mapa
	var c: Carrera = m.carrera
	var u: Mundo = m.mundo
	u._liga = "arg1"
	var grupos := {
		crear = [["titulo", i.titulo], ["crear", c.nueva], ["prueba", m.ir_prueba.bind({peinado = "jopo", piel = 1})], ["ofertas", c.fin_prueba.bind({modo = "prueba", puntos = 58, goles = 5, hechas = [10, 10, 4, 0, 10, 4, 10, 10, 0]})], ["ayuda", i.ayuda], ["ajustes", i.ajustes.bind(i.titulo)]],
		carrera = [["titulo2", i.titulo], ["centro", c.centro], ["tabla", c.tabla], ["jugador", c.jugador], ["copas", c.copas]],
		larga = [["centro2", c.centro], ["vitrina", c.vitrina], ["tabla2", c.tabla], ["finpartido", c.fin_partido.bind({favor = 3, contra = 1, goles = 2, asist = 1, xp = 90, fama = 6, gano = true, empato = false, penales = 0, trofeo = "Copa del País", subio = 1, prox = {rival = 3, local = true, mio = 1, tipo = "nacional"}, club = Partida.club(1)})]],
		mapa = [["camino", p.camino], ["afiche6", p.camino.bind(5)], ["afiche9", p.camino.bind(8)], ["afiche13", p.camino.bind(12)], ["afiche21", p.camino.bind(20)]],
		historia = [["elegir", m.historia.elegir], ["pais", m.historia.pais], ["cuatro", m.historia.ofertas], ["llegada", m.historia._llegar.bind(Partida.club(60), "Tu nuevo club", Partida.club(60).nombre, func(): pass)], ["firma", m.historia.firma], ["apreton", m.historia.apreton.bind(60)], ["apreton2", m.historia.apreton.bind(60)]],
		portada = [["tapa1", m.historia.portada.bind({nivel = 0, estrellas = [1, 1, 0], antes = [0, 0, 0], equipos = {}, favor = 0, contra = 0})], ["tapa9", m.historia.portada.bind({nivel = 8, estrellas = [1, 1, 1], antes = [0, 0, 0], equipos = x_partido, favor = 2, contra = 1})], ["tapareal", m.ir_camino.bind(8)], ["repe", m.ir_camino.bind(4)]],
		partidos = [["presenta7", m.ir_camino.bind(6)], ["contra9", m.ir_camino.bind(8)], ["nivel9", m.ir_camino.bind(8)], ["elogio", m.ir_camino.bind(1)]],
		lecciones = [["leccion1", m.ir_camino.bind(0)], ["leccion2", m.ir_camino.bind(1)], ["leccion6", m.ir_camino.bind(5)]],
		mundo = [["paises", u.paises], ["liga", u.liga], ["club", u.club.bind(1, u.liga)], ["editar", u.editar.bind(38, u.liga)], ["simbolos", u.simbolos.bind(38, u.liga)], ["tienda", m.vestuario.tienda]],
		arco = [["practica", c.practica], ["aro", m.ir_practica.bind(true)], ["tirado", m.ir_practica.bind(true)], ["finarco", c.fin_practica.bind({modo = "arquero", goles = 7, record = true, xp = 28, subio = 0})]],
		marca = [["marca", m.ir_partido], ["salido", m.ir_partido]],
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
		elif x[0] in ["firma", "apreton", "apreton2"]:
			Partida.h.clubes = [60]
			m.ir(x[1])
		elif a[1] in ["juego", "equipo", "tiro", "festejo", "lecciones", "partidos"] and x[0] != "foto" or x[0] in ["aro", "tirado", "marca", "salido"] or x[0] in ["tapareal", "repe"]:
			m._sacar_hud()
			x[1].call()
		else:
			m.ir(x[1])
		RenderingServer.render_loop_enabled = false # sólo se dibuja el cuadro de la foto
		for k in ({partido = 620, presenta = 60, gol = 640, nivel5 = 130, nivel25 = 130, leccion1 = 160, presenta7 = 270, contra9 = 175, nivel9 = 45, elogio = 45, leccion2 = 175, leccion6 = 165, camino = 60, afiche6 = 90, afiche9 = 90, afiche13 = 90, afiche21 = 90, apreton = 80, apreton2 = 240, llegada = 150, tapa1 = 110, tapa9 = 120, salida = 250, espacio = 380, gambeta = 380, centro = 380, barrera = 380, festejo = 640}.get(x[0], 45)):
			await get_tree().process_frame
		if x[0] in ["nivel9", "elogio"]:
			var j: Juego = m.juego
			while j.estado != Juego.ESPERA:
				await get_tree().process_frame
			if x[0] == "elogio":
				j.jugar({que = "pase", destino = j.gente[1].pos, a = 1}, {curva = 0.0, potencia = 0.35, valido = true})
				await j.elogio
			for k in 22:
				await get_tree().process_frame
		if x[0] in ["tapareal", "repe"]:
			# Hace los goles que pida el nivel hasta que sale el diario.
			var j: Juego = m.juego
			while m.actual.is_null() or m.actual.get_method() != "portada":
				await get_tree().process_frame
				if j.estado == Juego.ESPERA:
					while j.acc.get("resultado", "") != "gol" or j.estado == Juego.ESPERA:
						j.estado = Juego.ESPERA
						j.jugar({que = "remate", destino = Vector3(azar.randf_range(-3.2, 3.2), azar.randf_range(0.3, 2.0), 0)}, {curva = azar.randf_range(-0.6, 0.6), potencia = 0.7, valido = true})
			for k in (100 if x[0] == "tapareal" else 330):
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
		if x[0] in ["aro", "tirado"]:
			var j: Juego = m.juego
			while j.estado != Juego.ATAJA or j.aro().is_empty() or j.aro().r > 0.7:
				await get_tree().process_frame
			var aro: Vector2 = j.camara.unproject_position(j.aro().p)
			j._dibujando = true
			j._puntos = PackedVector2Array([Vector2(360, 1050), aro + Vector2(-14, 10)])
			if x[0] == "tirado":
				j._dibujando = false
				j._tirarse(j.aro().p)
				while j.reloj < j.acc.arranque + j.acc.t_final + 0.12:
					await get_tree().process_frame
			await get_tree().process_frame
		if x[0] in ["marca", "salido"]:
			# Cinco segundos pensando.
			var j: Juego = m.juego
			var dado := RandomNumberGenerator.new()
			dado.seed = 6
			while j.estado != Juego.ESPERA:
				await get_tree().process_frame
			j.preparar(Jugada.situacion("jugada" if x[0] == "marca" else "mano", 0.4, dado))
			while j.estado != Juego.ESPERA:
				await get_tree().process_frame
			for k in 300:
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
