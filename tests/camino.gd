extends SceneTree
## Juega los niveles de El Camino con la misma cuenta que el juego y busca las tres estrellas en un solo intento.
## godot --headless --script res://tests/camino.gd -- [capítulo]

var azar := RandomNumberGenerator.new()


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var fallas := 0
	for n in Camino.NIVELES.size():
		if args.size() and int(args[0]) != Camino.NIVELES[n][0]:
			continue
		fallas += int(not _nivel(n))
	print("fallas: ", fallas)
	quit(1 if fallas else 0)


func _nivel(n: int) -> bool:
	azar.seed = n
	var s := Camino.situacion(n)
	for a: Vector3 in s.amigos:
		if not Jugada.se_ve(a, s.pelota):
			print("  compañero fuera de cuadro en ", n + 1)
			return false
	var cuenta := [0, 0, 0]
	var todas := 0
	var prueba := 0
	var ejemplo := {}
	while prueba < 1500 and (todas < 3 or prueba < 300):
		prueba += 1
		var j := _intento(n)
		var e := Camino.evaluar(n, j)
		for i in 3:
			cuenta[i] += e[i]
		if e == [1, 1, 1]:
			todas += 1
			ejemplo = j
	print("%2d %-26s gol %4.1f%%  e2 %4.1f%%  e3 %4.1f%%  las tres %4.2f%%" % [n + 1, Camino.NIVELES[n][1], 100.0 * cuenta[0] / prueba, 100.0 * cuenta[1] / prueba, 100.0 * cuenta[2] / prueba, 100.0 * todas / prueba], "" if todas else "  <<< IMPOSIBLE")
	return todas > 0


func _elige(o: Array) -> float:
	return o[azar.randi() % o.size()]


func _intento(n: int) -> Dictionary:
	var s := Camino.situacion(n)
	var at := Camino.atributos(n)
	var dado := RandomNumberGenerator.new()
	dado.seed = s.semilla
	var pide := Camino.objetivos(n)
	var quiere := {}
	for o in pide:
		quiere[o[0]] = o[1]
	var pelota: Vector3 = s.pelota
	var gente: Array = [_atras(pelota)] + s.amigos
	var dueno := 0
	var pases := 0
	var corridas := 0
	var pasos: Array = []
	if quiere.has("mio"):
		pasos = ["pase", "yo"]
	elif quiere.has("pases") or quiere.has("otro"):
		for i in maxi(1, quiere.get("pases", 1)):
			pasos.append("pase")
	if quiere.has("corre"):
		pasos.append("corre")
	for p: String in pasos:
		var r: Dictionary
		if p == "corre":
			var g := pelota + Vector3(azar.randf_range(-5, 5), 0, azar.randf_range(-7, 0))
			g = pelota + (g - pelota).limit_length(Jugada.alcance_conduccion(at))
			g.y = 0
			r = Jugada.conducir(pelota, g, at, s.rivales)
			corridas += 1
		else:
			var a := 0 if p == "yo" else azar.randi_range(1, gente.size() - 1)
			if a == dueno:
				a = 0
			var piso := Vector3(pelota.x, 0, pelota.z)
			r = Jugada.pase(pelota, gente[a] - (gente[a] - piso).normalized() * 0.45, {potencia = azar.randf_range(0.2, 0.7), curva = _elige([0.0, 0.0, -0.5, 0.5])}, at, s.rivales, Jugada.reaccion_rival(s.dificultad), gente[a])
			dueno = a
			pases += 1
		if r.corta != -1:
			return {resultado = "cortado"}
		for k: int in r.get("pasados", {}):
			s.rivales[k].fuera = true
		var volea := Jugada.es_volea(r)
		pelota = Jugada.recibir(r)
		if not volea:
			Jugada.reacomodar(pelota, gente, s.rivales, dueno, s.dificultad, dado)
		gente[dueno] = _atras(pelota)
		if not volea and Jugada.presion(pelota, s.rivales) < lerpf(1.35, 0.8, at.gambeta / 99.0):
			return {resultado = "robada"}
	var y := azar.randf_range(0.16, 2.3)
	if quiere.has("ras"):
		y = azar.randf_range(0.16, 0.6)
	elif quiere.has("alta") or quiere.has("angulo"):
		y = azar.randf_range(1.4, 2.3)
	var x := azar.randf_range(-3.4, 3.4)
	if quiere.has("lado"):
		x = azar.randf_range(1.3, 3.5) * quiere.lado
	elif quiere.has("palo"):
		x = _elige([-1.0, 1.0]) * azar.randf_range(3.3, 3.75)
	elif quiere.has("rincon") or quiere.has("angulo"):
		x = _elige([-1.0, 1.0]) * azar.randf_range(2.4, 3.5)
	var pot := azar.randf_range(0.15, 1.0)
	if quiere.has("fuerte"):
		pot = azar.randf_range(0.6, 1.0)
	elif quiere.has("suave"):
		pot = azar.randf_range(0.0, 0.5)
	var curva := azar.randf_range(-1.0, 1.0) if azar.randf() < 0.6 else 0.0
	var destino := Vector3(x, y, 0)
	if quiere.has("comba"):
		curva = _elige([-1.0, 1.0]) * azar.randf_range(quiere.comba, 1.0)
	var datos: Dictionary = s.arquero.duplicate()
	datos.memoria = []
	var acc := Jugada.remate(pelota, destino, {valido = true, potencia = pot, curva = curva}, at, datos, Arquero.lugar(pelota, s.sale), s.rivales, dado)
	return Camino.resumen(acc, curva, dueno == 0, pases, corridas)


func _atras(p: Vector3) -> Vector3:
	var a := Vector3(p.x, 0, p.z).normalized()
	return Vector3(p.x, 0, p.z) + a * 1.45 + Vector3(a.z, 0, -a.x) * 0.85
