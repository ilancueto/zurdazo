extends Node
## Juega solo, con la interfaz real: toca botones y manda trazos como eventos de entrada.
## Uso: godot --headless res://tests/bot.tscn -- temporadas=2
## Ojo: borra la partida guardada de esta máquina.

var main: Node
var P := Partida
var visto := {}
var quieto := 0.0
var ultimo := ""
var temporadas := 2
var partidos := 0
var azar := RandomNumberGenerator.new()
var errores := 0
var mejoras := true


var con_arquero := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("temporadas="):
			temporadas = int(a.split("=")[1])
		elif a == "atajar":
			con_arquero = true
		elif a == "sinmejoras":
			mejoras = false
	azar.seed = 11
	_correr.call_deferred()


func _correr() -> void:
	await get_tree().process_frame
	P.borrar_todo()
	get_window().size = Vector2i(720, 1558)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	Engine.time_scale = 12.0
	await get_tree().process_frame
	# Recorre las pantallas sin carrera.
	for t in ["Cómo se juega", "volver", "ajustes", "Repetición de los goles: sí", "Livianos", "Completos", "Automático", "volver", "Ir a Equipos", "Brasil", "Flamengo", "Editar club", "Aros", "Cambiar símbolo", "simbolo leon", "volver", "volver", "volver", "Ir a Tienda"]:
		await tocar(t)
	await tienda_entera()
	if not mejoras:
		while botones().any(func(b): return b.text == "Apagar"):
			await tocar("Apagar")
		await tocar("Botines")
		await tocar("Usar")
	await tocar("Ir a Inicio")
	if con_arquero:
		await tocar("ajustes")
		await tocar("Atajar yo: no")
		await tocar("volver")
		await practica_de_arquero()
	await el_camino()
	await tocar("Empezar carrera")
	await tocar("Otro")
	await tocar("+")
	await tocar("Ir a la prueba")
	while main.actual.is_null() or main.actual.get_method() != "ofertas":
		await jugar()
	var tres := botones().filter(func(b): return clave(b).begins_with("oferta"))
	revisar(tres.size() == 3, "la prueba dio %d ofertas" % tres.size())
	print("prueba: %d puntos, %s" % [main.carrera._borrador.prueba.puntos, main.carrera._borrador.ofertas.map(func(i): return P.club(i).nombre)])
	await tocar(clave(tres[2]))
	await tocar("Firmar")
	revisar(P.hay_carrera(), "no empezó la carrera")
	var antes := Time.get_ticks_msec()
	while P.c.temporada <= temporadas and Time.get_ticks_msec() - antes < 900000:
		var pant: String = main.actual.get_method() if not main.actual.is_null() else ""
		match pant:
			"centro":
				if P.c.jugador.puntos > 0:
					await tocar("Jugador")
					var n := 0
					while P.c.jugador.puntos > 0 and n < 60:
						await tocar(["+", "++", "+++", "++++"][n % 4])
						n += 1
					await tocar("volver")
				if partidos % 9 == 0:
					for t in ["Tabla", "volver", "Copas", "volver", "Vitrina", "volver", "Mi club", "Editar club", "volver", "volver", "Ir a Equipos", "Italia", "volver", "Ir a Inicio", "Perfil", "volver"]:
						await tocar(t)
				await tocar("Jugar")
			"fin_partido":
				partidos += 1
				if partidos % 5 == 1:
					print("%d s: %d partidos, temporada %d" % [(Time.get_ticks_msec() - antes) / 1000, partidos, P.c.temporada])
				await tocar("Seguir")
			"cierre":
				var x: Dictionary = P.c.cierre
				if P.c.temporada == 1:
					FileAccess.open("user://cierre.txt", FileAccess.WRITE).store_string(P.codigo())
				print("temporada %d: puesto %d en %s, %s, ofertas %s, stats %s" % [P.c.temporada, x.puesto, x.liga, x.pasa, x.ofertas.map(func(i): return P.club(i).nombre), P.c.stats])
				var ops := botones().filter(func(b): return clave(b).begins_with("seguir"))
				ops[azar.randi() % ops.size()].pressed.emit()
				await get_tree().process_frame
			"":
				await jugar()
			_:
				revisar(false, "pantalla inesperada " + pant)
				break
		var ahora := "%s %s %s %s" % [pant, partidos, main.juego.estado, main.partido.hechas.size()]
		if ahora == ultimo:
			quieto += 1
			if quieto > 4000:
				revisar(false, "se trabó en " + ahora)
				break
		else:
			quieto = 0
			ultimo = ahora
	print("vistos: ", visto)
	print("total: ", P.c.total, " nivel ", P.c.jugador.nivel, " trofeos ", P.c.trofeos.size(), " partidos ", partidos)
	revisar(P.c.total.pj == partidos, "partidos contados %d y jugados %d" % [P.c.total.pj, partidos])
	print("BOT ", "OK" if errores == 0 else "CON %d ERRORES" % errores)
	get_tree().quit(1 if errores else 0)


func revisar(ok: bool, que: String) -> void:
	if not ok:
		errores += 1
		print("ERROR BOT: ", que)


func clave(b: Button) -> String:
	return b.get_meta("clave", b.text)


func botones() -> Array:
	return main.raiz.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and not b.is_queued_for_deletion())


func tocar(texto: String) -> void:
	await get_tree().process_frame
	var n := texto.count("+") if texto.replace("+", "") == "" else 1
	var busco := "+" if texto.replace("+", "") == "" else texto
	for b in botones():
		if clave(b) == busco:
			n -= 1
			if n == 0:
				if not b.disabled:
					b.pressed.emit()
				await get_tree().process_frame
				return
	revisar(false, "no está el botón «%s» en %s: %s" % [texto, main.actual.get_method() if not main.actual.is_null() else "juego", botones().map(clave)])


func tienda_entera() -> void:
	for rubro in ["Botines", "Pelotas", "Festejos", "Mejoras"]:
		await tocar(rubro)
		var vueltas := 0
		while botones().any(func(b): return b.text == "Conseguir") and vueltas < 30:
			await tocar("Conseguir")
			vueltas += 1
	for id in Tienda.COSAS:
		revisar(P.tiene(id), "no quedó conseguida " + id)


## Juega la historia de El Camino por la interfaz, hasta debutar en Primera.
func el_camino() -> void:
	await tocar("Jugar nivel")
	var niveles := {}
	var cuadros := 0
	var pasos := {}
	while cuadros < 90000:
		cuadros += 1
		var pant: String = main.actual.get_method() if not main.actual.is_null() else ""
		if pant != "":
			pasos[pant] = pasos.get(pant, 0) + 1
		match pant:
			"": await jugar()
			"elegir":
				await tocar("Soy yo")
			"pais": await tocar("país Uruguay")
			"ofertas":
				var cuatro := botones().filter(func(b): return clave(b).begins_with("oferta"))
				revisar(cuatro.size() == 4, "deberían ser cuatro ofertas")
				if pasos.ofertas == 1:
					await tocar(clave(cuatro[2]))
				await tocar("Elegir")
			"firma": await tocar("Firmar")
			"portada":
				var n: int = main.partido.paso
				niveles[n] = true
				revisar(P.estrellas(n)[0] == 1, "tapa sin gol en el nivel %d" % (n + 1))
				if n >= 12:
					break
				if n == 3 and not visto.has("otra vez"):
					visto["otra vez"] = true
					await tocar("otra")
				else:
					await tocar("Siguiente")
			"camino":
				if botones().any(func(b): return clave(b) == "Jugar"):
					await tocar("Jugar")
				elif main.partido.modo == "" and cuadros % 40 == 0:
					await tocar("nivel%d" % (P.siguiente_nivel() + 1))
				else:
					await get_tree().process_frame
			_: await get_tree().process_frame
	print("el camino: ", niveles.size(), " niveles, ", P.total_estrellas(), " estrellas, pantallas ", pasos)
	revisar(niveles.size() == 13, "avanzó poco en El Camino: %d" % niveles.size())
	for x in ["elegir", "pais", "ofertas", "firma", "portada", "camino"]:
		revisar(pasos.has(x), "no pasó por " + x)
	revisar(P.h.clubes.size() == 1 and P.h.firmado, "no quedó fichado")
	await tocar("mapa")
	await tocar("mi jugador")
	await tocar("volver")
	# Salir en pleno gol del rival y volver a entrar: el gol se cuenta una sola vez.
	for i in 2:
		main.ir_camino(8)
		for k in 20:
			await get_tree().process_frame
		if i == 0:
			revisar(main.juego.estado == Juego.ESCENA, "el nivel 9 debería empezar con el gol de ellos")
			await tocar("II")
			await tocar("Salir")
	while main.juego.estado != Juego.ESPERA:
		await get_tree().process_frame
	revisar(main.partido.contra == 1, "contó %d goles de ellos" % main.partido.contra)
	await tocar("II")
	await tocar("Salir")
	if con_arquero:
		await defensas()
	await tocar("Ir a Inicio")


## Los niveles que te mandan al arco: salir en plena atajada, y volver a entrar hasta sacarla.
func defensas() -> void:
	var j: Juego = main.juego
	for n: int in Camino.DEFENSAS:
		for salir in [true, false]:
			main.ir_camino(n)
			var cuadros := 0
			var atajo := false
			while cuadros < 9000:
				cuadros += 1
				await get_tree().process_frame
				for t in ["Jugar", "Saltar"]:
					if main._presenta >= 0.0 and botones().any(func(b): return clave(b) == t):
						await tocar(t)
				if j.estado == Juego.ATAJA:
					atajo = true
					if salir:
						break
					await jugar()
				elif not main.actual.is_null() and main.actual.get_method() == "portada" and atajo:
					break # atajar era lo último que faltaba
				elif j.estado == Juego.ESPERA and atajo:
					break
				elif j.estado == Juego.ESPERA:
					await jugar()
				elif j.estado == Juego.DECIDE:
					await jugar()
			revisar(atajo, "el nivel %d no te mandó al arco" % (n + 1))
			if not main.actual.is_null() and main.actual.get_method() == "portada":
				await tocar("mapa")
			else:
				await tocar("II")
				await tocar("Salir")
			await get_tree().process_frame
			revisar(j._ataja.is_empty() and j._fuera_de_escena.is_empty() and j.camara.near < 1.0, "nivel %d: quedó puesto el arquero" % (n + 1))
			revisar(main.partido.modo == "", "nivel %d: el partido sigue" % (n + 1))
	print("defensas de El Camino: ", Camino.DEFENSAS.size())


## Se tira hacia el aro con algo de apuro y de error, como una persona.
func atajar(j: Juego) -> void:
	var x := j.aro()
	if x.is_empty() or j._ataja.listo or x.r > 0.75:
		return
	var a: Vector2 = j.camara.unproject_position(j.base_arquero + Vector3(0, 0.4, 0))
	var b: Vector2 = j.camara.unproject_position(x.p + Vector3(azar.randfn(0, 0.4), azar.randfn(0, 0.3), 0))
	clic(a, true)
	var m := InputEventMouseMotion.new()
	m.position = b
	j._unhandled_input(m)
	clic(b, false)
	revisar(j._ataja.is_empty() or j._ataja.listo, "no se tiró")


func practica_de_arquero() -> void:
	await tocar("Práctica")
	await tocar("Atajar")
	var n := 0
	while main.actual.is_null() or main.actual.get_method() != "fin_practica":
		await jugar()
		n += 1
		if n > 60000:
			revisar(false, "la práctica de arquero no termina")
			return
	print("práctica de arquero: récord ", P.d.record_arquero)
	revisar(main.juego._ataja.is_empty() and main.juego.camara.near < 1.0, "quedó la cámara del arco")
	await tocar("casa")


func jugar() -> void:
	var j: Juego = main.juego
	await get_tree().process_frame
	if j.estado == Juego.ATAJA:
		revisar(con_arquero, "te mandó al arco con la opción apagada")
		var tb: float = j.reloj - j.acc.arranque
		if j._ataja.dicho and not j._ataja.has("contada"):
			j._ataja.contada = true
			var que := "arquero %s:%s" % [j._ataja.tipo, j.acc.resultado]
			visto[que] = visto.get(que, 0) + 1
		if tb > -0.2:
			atajar(j)
		return
	if j.estado == Juego.FESTEJO or j.estado == Juego.REPETICION:
		if azar.randf() < 0.02:
			clic(Vector2(360, 900), true)
			clic(Vector2(360, 900), false)
		visto["festejo" if j.estado == Juego.FESTEJO else "repeticion"] = true
		return
	if j.estado == Juego.DECIDE:
		var va := "Rebobinar" if azar.randf() < 0.6 else "Dejarla así"
		visto[va] = visto.get(va, 0) + 1
		await tocar(va)
		revisar(j.estado == (Juego.REBOBINA if va == "Rebobinar" else j.estado), "no arrancó a rebobinar")
		return
	if j.estado != Juego.ESPERA:
		if j.acc.has("resultado"):
			visto[j.acc.que + ":" + str(j.acc.resultado)] = visto.get(j.acc.que + ":" + str(j.acc.resultado), 0) + 1
		if not main.partido.tanda.is_empty():
			visto.tanda = true
		return
	visto[j.sit.tipo] = visto.get(j.sit.tipo, 0) + 1
	if main.partido.modo == "carrera":
		visto["torneo " + main.partido.prox.tipo] = true
	var desde: Vector2 = j.camara.unproject_position(j.pelota.position)
	var lado := -1.0 if azar.randf() < 0.5 else 1.0
	var hasta: Vector2 = j.camara.unproject_position(Vector3(lado * azar.randf_range(2.3, 3.3), azar.randf_range(0.4, 2.0), 0))
	var r := azar.randf()
	if j.sit.tipo == "jugada" and j.pases < 3:
		if r < 0.4:
			hasta = j.camara.unproject_position(j.gente[(j.dueno + 1) % j.gente.size()].pos + Vector3(0, 0.9, 0))
		elif r < 0.6:
			hasta = j.camara.unproject_position(j.pelota.position + Vector3(lado * 2, -0.1, -3.5))
	clic(desde, true)
	var comba := azar.randf_range(-80, 80)
	for i in range(1, 9):
		var u := i / 8.0
		var m := InputEventMouseMotion.new()
		m.position = desde.lerp(hasta, u) + Vector2(sin(u * PI) * comba, 0)
		m.global_position = m.position
		j._unhandled_input(m)
	j._desde_ms = Time.get_ticks_msec() - azar.randi_range(110, 420)
	clic(hasta, false)


func clic(p: Vector2, abajo: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = abajo
	e.position = p
	e.global_position = p
	main.juego._unhandled_input(e)
