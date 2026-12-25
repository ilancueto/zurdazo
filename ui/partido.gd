class_name Partido
extends Node
## Lleva un partido de carrera, la tanda de penales o una ronda de práctica.

signal cambio
signal relato(texto: String, minuto: int, tono: String, detalle: String)
signal termino(resumen: Dictionary)

var juego: Juego
var modo := "" ## "carrera", "practica", "arquero", "prueba" o "camino"
var paso := 0 ## nivel de El Camino
var prox := {}
var favor := 0
var contra := 0
var goles := 0
var asist := 0
var atajadas := 0
var hechas: Array = [] ## 1 gol, 0 falló
var total := 5
var minuto := 0
var fallos := 0
var puntos := 0 ## los de la prueba de jugadores
var tanda := {} ## {mios: [], suyos: []}
var azar := RandomNumberGenerator.new()
var _sit := {}
var adelanto := 0 ## el gol que ya se vio pero todavía se está festejando


func _init(j: Juego) -> void:
	juego = j
	azar.randomize()
	juego.terminada.connect(_termino_chance)
	cambio.connect(_pantalla_gigante)
	juego.aviso.connect(func(_texto, tono):
		if tono == "bien" and tanda.is_empty():
			adelanto = 1
			cambio.emit())


func _pantalla_gigante() -> void:
	var x := equipos()
	if not x.is_empty():
		var a: Dictionary = x.mio
		var b: Dictionary = x.otro
		var yo := favor + adelanto
		juego.cancha.estadio.marcador("%s %d-%d %s" % ([a.sigla, yo, contra, b.sigla] if x.local else [b.sigla, contra, yo, a.sigla]))


## {mio, otro, local}: los dos equipos del partido, sea de la carrera o de El Camino. Vacío si no es un partido.
func equipos() -> Dictionary:
	if modo == "camino" and not Camino.partido(paso).is_empty():
		return {mio = Partida.camino_club(paso), otro = Partida.camino_rival(paso), local = Partida.camino_local(paso)}
	if modo == "carrera" and not prox.is_empty():
		return {mio = Partida.club(prox.mio), otro = Partida.club(prox.rival), local = prox.local}
	return {}


func vivo() -> bool:
	return modo != ""


func arrancar_carrera() -> void:
	modo = "carrera"
	prox = Partida.proximo()
	atajadas = 0
	juego.con_rebote = true
	juego.con_apuro = true
	favor = 0
	contra = 0
	goles = 0
	asist = 0
	hechas = []
	tanda = {}
	minuto = 0
	total = Partida.chances()
	juego.rebobinadas = 5 if Partida.mejora("m_revancha") else 3
	juego.memoria = []
	vestir_carrera(juego, prox)


## Dónde se juega: la cancha del local, o una grande y neutral en las finales y el Mundial.
static func sede(p: Dictionary) -> Dictionary:
	var dueno := Partida.club(p.mio if p.local else p.rival)
	if p.tipo != "mundial" and not p.final:
		return dueno
	var pais := Partida.liga().pais as String
	var grandes: Array = []
	if p.tipo == "mundial":
		grandes = Equipos.de_liga("sel").filter(func(id): return Equipos.original(id).cabe >= 60)
	else:
		for id: int in Equipos.de_liga("sel"):
			if Equipos.original(id).nombre == pais:
				grandes.append(id)
	if grandes.is_empty():
		return dueno
	var x: Dictionary = Equipos.original(grandes[Partida.c.temporada % grandes.size()])
	# El estadio es ajeno; los colores de las tribunas, los del que hace de local.
	var out := dueno.duplicate()
	for k in ["estadio", "ciudad", "cabe", "forma"]:
		out[k] = x[k]
	return out


static func vestir_carrera(j: Juego, p: Dictionary) -> void:
	var mio := Partida.club(p.mio)
	var otro := Partida.club(p.rival)
	var hora := 2 if p.tipo != "liga" else absi(hash([Partida.c.temporada, Partida.c.fecha])) % 3
	j.vestir(Juego.ropa_mia(mio, Partida.c.jugador), Equipos.alternativa(mio, otro))
	j.cancha.armar(sede(p), hora, otro if p.local else mio)


var _resumenes: Array = [] ## las jugadas de este nivel que ya terminaron en gol


## Viste la cancha y deja todo listo; la primera jugada empieza con `seguir_camino`.
func arrancar_camino(n: int) -> void:
	modo = "camino"
	juego.con_rebote = true
	juego.con_apuro = false
	juego.rebobinadas = -1
	paso = n
	tanda = {}
	prox = {}
	_resumenes = []
	adelanto = 0
	juego.memoria = []
	juego.at_fijo = Camino.atributos(n)
	var p := Camino.partido(n)
	favor = p.get("favor", 0)
	contra = p.get("contra", 0) - int(p.get("visto", false))
	minuto = maxi(1, p.minutos[0] - 14) if p.get("visto", false) else (p.minutos[0] if p.size() else 0)
	var mio := Partida.camino_club(n)
	var otro := Partida.camino_rival(n)
	juego.cancha.armar(Partida.camino_sede(n), Camino.capitulo(n).hora if n >= Camino.EN_EL_CLUB else 1, otro if Partida.camino_local(n) else mio, 0.94 if n < Camino.EN_EL_CLUB or n >= 12 else (0.06 if n < Camino.PARTIDOS else 0.4))
	juego.vestir(Juego.ropa_mia(mio, Partida.h), Equipos.alternativa(mio, otro))
	cambio.emit()


func seguir_camino() -> void:
	Sonido.toca("silbato")
	var p := Camino.partido(paso)
	if _resumenes.is_empty() and p.get("visto", false):
		await _gol_ajeno(true)
		if not vivo():
			return
	var k := _resumenes.size()
	if p.size():
		minuto = p.minutos[k]
	var d := Camino.defensa(paso)
	if Partida.ataja() and d.size() and d.antes == k:
		await _aguantar(d)
		if not vivo():
			return
		if p.size():
			minuto = p.minutos[k]
	juego.tras_gol = "portada" if k == Camino.jugadas(paso) - 1 else "corto"
	juego.memoria = []
	juego.preparar(Camino.situacion(paso, k))
	cambio.emit()


## Una llegada de ellos que hay que sacar sí o sí: si entra, se vuelve atrás y se intenta de nuevo.
func _aguantar(d: Dictionary) -> void:
	minuto = d.minuto
	cambio.emit()
	relato.emit(d.dice, minuto, "mal", "")
	var vez := 0
	while vivo():
		var dado := RandomNumberGenerator.new()
		dado.seed = hash([paso, vez, "ataja"])
		await _pausa(1.1 if vez == 0 else 0.1)
		if not vivo():
			return
		juego.atajar(d.tipo, d.dificultad, dado)
		var que: String = await juego.atajada
		if not vivo() or que != "gol":
			return
		vez += 1
		Sonido.toca("rebobina")
		relato.emit("No, no. De nuevo", minuto, "rep", "Todavía estás a tiempo")


func _termino_camino(r: Dictionary) -> void:
	if r.resultado != "gol":
		# Eligió dejarla así: vuelve al mapa.
		_soltar_camino()
		termino.emit({modo = "camino", nivel = paso, salir = true})
		return
	_resumenes.append(Camino.resumen(r.acc, r.acc.curva, r.mio, juego.toques_pase, juego.corridas, r.volea))
	favor += 1
	cambio.emit()
	if _resumenes.size() < Camino.jugadas(paso):
		seguir_camino()
		return
	var e := Camino.evaluar(paso, _resumenes)
	var antes := Partida.estrellas(paso).duplicate()
	Partida.anotar_estrellas(paso, e)
	var x := equipos()
	_soltar_camino()
	termino.emit({modo = "camino", nivel = paso, estrellas = e, antes = antes, jugadas = _resumenes, favor = favor, contra = contra, equipos = x, salir = false})


func _soltar_camino() -> void:
	modo = ""
	juego.at_fijo = {}
	juego.tras_gol = ""


func arrancar_practica() -> void:
	modo = "practica"
	juego.con_rebote = true
	juego.con_apuro = false
	juego.rebobinadas = 1
	goles = 0
	fallos = 0
	hechas = []
	tanda = {}
	juego.memoria = []
	Sonido.toca("silbato")
	_practica()


## Vos en el arco: atajás hasta que te hagan tres.
func arrancar_arquero() -> void:
	modo = "arquero"
	juego.vestir(juego.equipo, PECHERAS)
	atajadas = 0
	fallos = 0
	tanda = {}
	Sonido.toca("silbato")
	cambio.emit()
	while vivo():
		var n := atajadas + fallos
		var d := clampf(atajadas * 0.05, 0.0, 1.0)
		juego.atajar("penal" if n % 3 == 2 else ("mano" if azar.randf() < 0.5 else "jugada"), d, azar)
		var que: String = await juego.atajada
		if not vivo():
			return
		if que == "gol":
			fallos += 1
		elif que != "afuera":
			atajadas += 1
		cambio.emit()
		if fallos >= 3:
			break
	var record: bool = atajadas > Partida.d.record_arquero
	if record:
		Partida.d.record_arquero = atajadas
	var xp := 0
	var subio := 0
	if Partida.hay_carrera() and atajadas > 0:
		xp = atajadas * 4
		subio = Partida.sumar_xp(xp)
	Partida.guardar()
	Sonido.toca("final")
	modo = ""
	termino.emit({modo = "arquero", goles = atajadas, record = record, xp = xp, subio = subio})


## La prueba de jugadores con la que empieza una carrera: tres ejercicios de tres pelotas.
const PRUEBA := [
	{nombre = "Definición", dice = "Tres remates al arco", tipo = "practica", nivel = [0.05, 0.2, 0.35]},
	{nombre = "Tiro libre", dice = "Tres tiros con barrera", tipo = "libre", nivel = [0.05, 0.2, 0.35]},
	{nombre = "En equipo", dice = "Pasá, conducí o rematá: vale el gol", tipo = "jugada", nivel = [0.05, 0.15, 0.3]},
]
const PUNTOS := {gol = 10, atajada = 4, palo = 4}
const PREDIO := {nombre = "La prueba", sigla = "PRU", c1 = "f4f4f0", c2 = "1f4fd8", dibujo = 9, short = "14213d", medias = "f4f4f0", tinta = "14213d", simbolo = "estrella", marco = 2, cabe = 3, forma = "tribunas", estadio = "Predio Las Palmeras", ciudad = "La prueba"}
const PECHERAS := Camino.PECHERAS


static func maximo_prueba() -> int:
	return PRUEBA.size() * 3 * PUNTOS.gol


func arrancar_prueba(jugador: Dictionary) -> void:
	modo = "prueba"
	juego.con_rebote = true
	juego.con_apuro = false
	juego.rebobinadas = 2
	goles = 0
	puntos = 0
	hechas = []
	tanda = {}
	total = PRUEBA.size() * 3
	juego.memoria = []
	juego.at_fijo = {potencia = 46, precision = 46, efecto = 46, pase = 46, gambeta = 46}
	juego.cancha.armar(PREDIO, 0, PECHERAS)
	juego.vestir(Juego.ropa_mia(PREDIO, jugador), PECHERAS)
	Sonido.toca("silbato")
	cambio.emit()
	_prueba()


func _prueba() -> void:
	var n := hechas.size()
	var x: Dictionary = PRUEBA[n / 3]
	_sit = Jugada.situacion(x.tipo, x.nivel[n % 3], azar)
	juego.preparar(_sit)
	if n % 3 == 0:
		juego.memoria = []
		relato.emit(x.nombre, 0, "rep", x.dice)


func _fin_prueba() -> void:
	juego.at_fijo = {}
	Sonido.toca("final")
	Sonido.toca("aplauso")
	modo = ""
	termino.emit({modo = "prueba", puntos = puntos, goles = goles, hechas = hechas.duplicate()})


func _practica() -> void:
	var d := clampf(goles * 0.055, 0.0, 1.0)
	_sit = Jugada.situacion("libre" if goles >= 4 and goles % 4 == 0 else "practica", d, azar)
	juego.preparar(_sit)
	cambio.emit()


## Un tramo del partido: quizá pasa algo lejos tuyo y después viene tu chance.
func tramo() -> void:
	if hechas.is_empty():
		Sonido.toca("silbato")
	var s := Partida.suerte(prox.rival, prox.local, prox.mio)
	var tope := 90.0 / (total + 1)
	var hasta := mini(90, roundi(tope * (hechas.size() + 1) + azar.randf_range(-3, 3)))
	if hechas.size() >= total:
		hasta = 90
	var r := azar.randf()
	if r < s.ellos:
		minuto = azar.randi_range(minuto + 1, maxi(minuto + 1, hasta - 1))
		cambio.emit()
		if Partida.ataja():
			await _llegada()
		else:
			await _gol_ajeno(true)
	elif r < s.ellos + s.nosotros:
		minuto = azar.randi_range(minuto + 1, maxi(minuto + 1, hasta - 1))
		cambio.emit()
		await _gol_ajeno(false)
	if not vivo():
		return
	minuto = hasta
	cambio.emit()
	if hechas.size() >= total:
		_final()
		return
	var tipo := "jugada"
	var q := azar.randf()
	if q < 0.2:
		tipo = "libre"
	elif q < 0.42:
		tipo = "mano"
	elif q < 0.51:
		tipo = "penal"
	_sit = Jugada.situacion(tipo, Partida.dificultad(prox.rival), azar)
	if tipo == "mano":
		# Hay arqueros que esperan y arqueros que salen a comerte.
		_sit.sale = azar.randf_range(2.2, 5.0)
	juego.preparar(_sit)


## Vienen ellos: la atajás vos.
func _llegada() -> void:
	var q := azar.randf()
	var tipo := "mano" if q < 0.46 else ("jugada" if q < 0.88 else "penal")
	relato.emit("Penal para " + equipos().otro.nombre if tipo == "penal" else "Se viene " + equipos().otro.nombre, minuto, "mal", "")
	await _pausa(0.9)
	if not vivo():
		return
	juego.atajar(tipo, Partida.dificultad(prox.rival), azar, _guantes())
	var que: String = await juego.atajada
	if not vivo():
		return
	if que == "gol":
		contra += 1
		Sonido.toca("bronca")
		_hinchada(4.0)
		relato.emit("Gol de " + equipos().otro.nombre, minuto, "mal", "")
	elif que == "atajada":
		atajadas += 1
	cambio.emit()


## Metros de más que llega tu arquero.
func _guantes() -> float:
	return 0.3 if Partida.mejora("m_muralla") else 0.0


## Los goles que no hacés vos también se ven.
func _gol_ajeno(de_ellos: bool) -> void:
	juego.gol_ajeno(de_ellos, azar)
	while vivo():
		var que: String = await juego.escena
		if que == "fin":
			return
		if not vivo():
			return
		if de_ellos:
			contra += 1
			Sonido.toca("bronca")
			_hinchada(6.0)
			Sonido.relata(["gol_rival"], 0.8)
			relato.emit("Gol de " + equipos().otro.nombre, minuto, "mal", "")
		else:
			favor += 1
			Sonido.toca("gol")
			Sonido.relata(["gol_companero", "gol"], 0.8)
			juego.cancha.euforia(1.4)
			_hinchada(3.0)
			relato.emit("¡Gol de un compañero!", minuto, "bien", "")
		cambio.emit()


## La tribuna canta según cómo va el partido.
func _hinchada(segundos: float) -> void:
	Sonido.animo = "arriba" if favor > contra else ("abajo" if favor < contra else "parejo")
	Sonido.callar(segundos)


func _pausa(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func _termino_chance(r: Dictionary) -> void:
	adelanto = 0
	if modo == "camino":
		_termino_camino(r)
		return
	if modo == "practica":
		if r.resultado == "gol":
			goles += 1
		else:
			fallos += 1
		if fallos >= 3:
			_fin_practica()
		else:
			_practica()
		return
	if modo == "prueba":
		var suma: int = PUNTOS.get(r.resultado, 0)
		puntos += suma
		goles += int(r.resultado == "gol")
		hechas.append(suma)
		cambio.emit()
		if hechas.size() < total:
			_prueba()
		else:
			_fin_prueba()
		return
	if modo != "carrera":
		return
	if not tanda.is_empty():
		_penal(r.resultado == "gol")
		return
	var gol: bool = r.resultado == "gol"
	hechas.append(int(gol))
	if gol:
		favor += 1
		if r.mio:
			goles += 1
		elif r.asistencia:
			asist += 1
		_hinchada(0.5)
	cambio.emit()
	tramo()


func _fin_practica() -> void:
	var record: bool = goles > Partida.d.record_practica
	if record:
		Partida.d.record_practica = goles
	var xp := 0
	var subio := 0
	if Partida.hay_carrera() and goles > 0:
		xp = goles * 4
		subio = Partida.sumar_xp(xp)
	Partida.guardar()
	Sonido.toca("final")
	modo = ""
	termino.emit({modo = "practica", goles = goles, record = record, xp = xp, subio = subio})


func _final() -> void:
	if prox.tipo != "liga" and favor == contra:
		tanda = {mios = [], suyos = []}
		juego.con_rebote = false
		relato.emit("Empate: se define por penales", 90, "rep", "")
		cambio.emit()
		await _pausa(1.8)
		if vivo():
			_patear_penal()
		return
	_cerrar(0)


func _patear_penal() -> void:
	_sit = Jugada.situacion("penal", Partida.dificultad(prox.rival), azar)
	juego.preparar(_sit)
	cambio.emit()


## 1 si ganaste, -1 si perdiste, 0 si sigue.
static func definida(mios: Array, suyos: Array) -> int:
	var a: int = mios.count(1)
	var b: int = suyos.count(1)
	if mios.size() <= 5 and suyos.size() <= 5:
		var me_quedan := 5 - mios.size()
		var le_quedan := 5 - suyos.size()
		if a > b + le_quedan:
			return 1
		if b > a + me_quedan:
			return -1
		return 0
	if mios.size() == suyos.size() and a != b:
		return 1 if a > b else -1
	return 0


func _penal(gol: bool) -> void:
	tanda.mios.append(int(gol))
	cambio.emit()
	var como := definida(tanda.mios, tanda.suyos)
	if como == 0:
		await _pausa(0.4)
		if not vivo():
			return
		var ellos := int(azar.randf() < (0.64 if Partida.mejora("m_muralla") else 0.75))
		if Partida.ataja():
			juego.atajar("penal", Partida.dificultad(prox.rival), azar, _guantes())
			var que: String = await juego.atajada
			if not vivo():
				return
			ellos = int(que == "gol")
			atajadas += int(que == "atajada")
		tanda.suyos.append(ellos)
		cambio.emit()
		Sonido.toca("bronca" if ellos else "gol")
		if ellos or not Partida.ataja():
			relato.emit(Partida.club(prox.rival).nombre + (": gol" if ellos else ": ¡lo erró!"), 90, "mal" if ellos else "bien", "")
		await _pausa(1.0 if Partida.ataja() else 1.5)
		if not vivo():
			return
		como = definida(tanda.mios, tanda.suyos)
	if como == 0:
		_patear_penal()
	else:
		_cerrar(como)


func _cerrar(penales: int) -> void:
	Sonido.toca("final")
	Sonido.toca("aplauso")
	var p := prox
	var club := Partida.club(p.mio).duplicate()
	var r := {favor = favor, contra = contra, goles = goles, asist = asist, atajadas = atajadas, penales = penales}
	var res := Partida.terminar(r)
	modo = ""
	res.merge(r)
	res.modo = "carrera"
	res.prox = p
	res.club = club
	termino.emit(res)


func abandonar() -> void:
	adelanto = 0
	modo = ""
	tanda = {}
	juego._fin_escena()
	juego.at_fijo = {}
	juego.cortar()
	juego.atajada.emit("")
	juego.escena.emit("fin") # si se estaba viendo un gol ajeno, que nadie lo siga esperando
