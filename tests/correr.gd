extends SceneTree
## godot --headless --script res://tests/correr.gd

var fallos := 0
var hechos := 0


func ok(cond: bool, que: String) -> void:
	hechos += 1
	if not cond:
		fallos += 1
		printerr("FALLA: ", que)


## Sin argumentos corre todo; `-- fisica`, `-- carrera` o `-- datos` corre un grupo (para hacerlos a la vez: sh tests/todo.sh).
const GRUPOS := {fisica = ["_red", "_trazo", "_vuelo", "_arquero", "_acciones", "_atajadas", "_segundas"], carrera = ["_liga", "_carrera"], datos = ["_guardado", "_clubes", "_escudos", "_prueba", "_camino", "_mocion", "_relator"]}


func _init() -> void:
	var pide := OS.get_cmdline_user_args()
	for g: String in GRUPOS:
		if pide.is_empty() or g in pide:
			for f: String in GRUPOS[g]:
				call(f)
	print("%s: %d pruebas, %d fallas" % [" ".join(pide) if pide.size() else "todo", hechos, fallos])
	quit(1 if fallos else 0)


func _azar(n: int) -> RandomNumberGenerator:
	var a := RandomNumberGenerator.new()
	a.seed = n
	return a


## En los bordes, donde la red está atada, la pelota no puede verse del otro lado.
func _red() -> void:
	var peor := 0.0
	var medio := 0.0
	for i in 300:
		var azar := _azar(i)
		var b := Vuelo.Bola.new(Vector3(azar.randf_range(-3.4, 3.4), azar.randf_range(0.2, 2.2), -0.2), Vector3(azar.randf_range(-14, 14), azar.randf_range(-4, 5), azar.randf_range(-30, -10)), Vector3.ZERO)
		for k in 200:
			Vuelo.paso(b)
			var e := Vuelo.red(b)
			var u := (b.p.x + Vuelo.ARCO_MEDIO) / (2.0 * Vuelo.ARCO_MEDIO)
			var baja := 1.0 - b.p.y / Vuelo.ARCO_ALTO
			peor = maxf(peor, absf(e.z) - Vuelo.holgura(u, baja, true))
			peor = maxf(peor, absf(e.x) - Vuelo.holgura(-b.p.z / Vuelo.ARCO_FONDO, baja, true))
			medio = maxf(medio, absf(e.z))
	ok(peor < 0.12, "la pelota no pasa del otro lado de la red: %.2f" % peor)
	ok(medio > 0.3 and medio <= 1.05, "en el medio la red hace bolsa: %.2f" % medio)


func _trazo() -> void:
	var recto := Trazo.leer(PackedVector2Array([Vector2(360, 900), Vector2(360, 700), Vector2(360, 500)]), 0.25, 1280)
	ok(recto.valido and recto.curva == 0.0, "trazo recto no tiene curva")
	var der := Trazo.leer(PackedVector2Array([Vector2(360, 900), Vector2(440, 700), Vector2(360, 500)]), 0.25, 1280)
	ok(der.curva > 0.3, "panza a la derecha da curva positiva")
	var izq := Trazo.leer(PackedVector2Array([Vector2(360, 900), Vector2(280, 700), Vector2(360, 500)]), 0.25, 1280)
	ok(is_equal_approx(izq.curva, -der.curva), "la curva es simétrica")
	var lento := Trazo.leer(PackedVector2Array([Vector2(360, 900), Vector2(360, 500)]), 0.8, 1280)
	ok(lento.potencia < recto.potencia, "más rápido es más potencia")
	ok(not Trazo.leer(PackedVector2Array([Vector2(360, 900), Vector2(362, 890)]), 0.1, 1280).valido, "un toque no patea")
	ok(not Trazo.leer(PackedVector2Array([Vector2(360, 500), Vector2(360, 900)]), 0.3, 1280).valido, "hacia atrás no patea")


func _rueda_hasta(b: Vuelo.Bola, seg: float) -> void:
	for i in roundi(seg / Vuelo.PASO):
		Vuelo.paso(b)


func _vuelo() -> void:
	var desde := Vector3(3, 0.11, 20)
	for rapidez in [14.0, 22.0, 31.0]:
		for giro in [Vector3.ZERO, Vector3(0, 80, 0), Vector3(0, -80, 0), Vector3(30, 40, 0)]:
			for meta in [Vector3(-3, 2.0, 0), Vector3(3.3, 0.3, 0)]:
				var b := Vuelo.Bola.new(desde, Vuelo.apuntar(desde, meta, rapidez, giro), giro)
				var cerca := 99.0
				for i in 480:
					Vuelo.paso(b, false)
					cerca = minf(cerca, b.p.distance_to(meta))
				ok(cerca < 0.2, "pasa por el destino a %d con giro %s (error %.3f)" % [rapidez, giro, cerca])
	# Curva positiva: sale por la derecha y vuelve.
	var v := Vuelo.apuntar(desde, Vector3(3, 1, 0), 25.0, Vector3(0, 60, 0))
	ok(v.x > 0.8, "curva positiva sale hacia la derecha")
	# Un tiro libre real a 25 m/s con 8 vueltas por segundo se desvía entre 1 y 4 metros en 20.
	var recta := Vuelo.Bola.new(desde, Vector3(0, 6, -25), Vector3(0, 50, 0))
	while recta.p.z > 0.0:
		Vuelo.paso(recta, false)
	var comba := absf(recta.p.x - 3.0)
	print("comba en 20 m: %.2f m, llega a %.1f m/s" % [comba, recta.v.length()])
	ok(comba > 1.0 and comba < 4.0, "la comba es creíble: %.2f" % comba)
	ok(recta.v.length() > 17.0 and recta.v.length() < 24.0, "el aire la frena algo: %.1f" % recta.v.length())
	# Pique reglamentario: soltada de 2 m vuelve a subir entre 60 y 75% en piso duro, menos en pasto.
	var cae := Vuelo.Bola.new(Vector3(0, 2.11, 0))
	var toco := false
	var sube := 0.0
	for i in 240:
		toco = Vuelo.paso(cae) > 0.0 or toco
		if toco:
			sube = maxf(sube, cae.p.y - Vuelo.RADIO)
	print("pique desde 2 m: %.2f m" % sube)
	ok(sube > 0.55 and sube < 1.1, "pica como en el pasto: %.2f" % sube)
	# Patina, agarra y rueda sin resbalar.
	var r := Vuelo.Bola.new(Vector3(0, 0.11, 0), Vector3(0, 0, -10))
	_rueda_hasta(r, 1.2)
	ok(absf(r.w.length() * Vuelo.RADIO - r.v.length()) < 0.1, "termina rodando")
	ok(r.v.length() < 7.5 and r.v.length() > 3.5, "pierde velocidad al empezar a rodar: %.1f" % r.v.length())
	_rueda_hasta(r, 12.0)
	ok(r.v.length() < 0.05, "se detiene")
	# El giro hacia atrás frena el pique y el giro hacia adelante lo acelera.
	var hacia_atras := Vuelo.Bola.new(Vector3(0, 0.12, 0), Vector3(0, -5, -12), Vector3(60, 0, 0))
	var adelante := Vuelo.Bola.new(Vector3(0, 0.12, 0), Vector3(0, -5, -12), Vector3(-160, 0, 0))
	_rueda_hasta(hacia_atras, 0.1)
	_rueda_hasta(adelante, 0.1)
	ok(-hacia_atras.v.z < -adelante.v.z - 1.0, "el giro cambia el pique")
	# Energía: ningún choque la inventa.
	for i in 200:
		var az := _azar(i)
		var c := Vuelo.Bola.new(Vector3.ZERO, Vector3(az.randf_range(-20, 20), az.randf_range(-20, 20), az.randf_range(-20, 20)), Vector3(az.randf_range(-90, 90), az.randf_range(-90, 90), az.randf_range(-90, 90)))
		var n := Vector3(az.randfn(), az.randfn(), az.randfn()).normalized()
		var antes := _energia(c)
		Vuelo.contacto(c, n, 0.7, 0.5)
		ok(_energia(c) <= antes + 0.001, "un choque no crea energía")
	var palo := Vuelo.Bola.new(Vector3(3.72, 1, 0.05), Vector3(0, 0, -20))
	ok(Vuelo.palos(palo) and palo.v.z > 0, "el palo devuelve")
	ok(not Vuelo.palos(Vuelo.Bola.new(Vector3(0, 1, 0), Vector3(0, 0, -20))), "el medio del arco está libre")
	# La red la frena y la deja caer adentro.
	var g := Vuelo.Bola.new(Vector3(1, 1.6, -0.2), Vector3(2, 1, -27))
	var estira := 0.0
	for i in 360:
		Vuelo.paso(g)
		estira = maxf(estira, Vuelo.red(g).length())
	print("la red se estira %.2f m; la pelota queda en %s" % [estira, g.p])
	ok(estira > 0.25 and estira < 1.4, "la red cede: %.2f" % estira)
	ok(g.p.y < 0.3 and g.p.z < -0.3 and g.p.z > -2.2, "la pelota cae adentro del arco")


func _energia(b: Vuelo.Bola) -> float:
	return 0.5 * b.v.length_squared() + 0.5 * (2.0 / 3.0) * Vuelo.RADIO * Vuelo.RADIO * b.w.length_squared()


## Tiros de alguien que apunta bien pero no perfecto.
func _tasa(dif: float, n: int, tipo := "practica", at := {}) -> Dictionary:
	if at.is_empty():
		at = {potencia = 40, precision = 40, efecto = 40, pase = 40, gambeta = 40}
	var azar := _azar(77)
	var cuenta := {gol = 0, atajada = 0, afuera = 0, palo = 0, bloqueado = 0}
	for i in n:
		var s := Jugada.situacion(tipo, dif, azar)
		var lado := 1.0 if azar.randf() < 0.5 else -1.0
		var destino := Vector3(lado * absf(azar.randfn(2.5, 0.8)), clampf(azar.randfn(1.15, 0.6), 0.15, 3.2), 0)
		var trazo := {curva = clampf(azar.randfn(0, 0.4), -1, 1), potencia = clampf(azar.randfn(0.6, 0.2), 0, 1)}
		var r := Jugada.remate(s.pelota, destino, trazo, at, s.arquero, Arquero.lugar(s.pelota, s.sale), s.rivales, azar)
		cuenta[r.resultado] += 1
	cuenta.ataja = float(cuenta.atajada) / maxi(1, cuenta.atajada + cuenta.gol)
	return cuenta


func _arquero() -> void:
	var facil := _tasa(0.0, 1000)
	var dificil := _tasa(1.0, 1000, "practica", {potencia = 80, precision = 80, efecto = 80, pase = 80, gambeta = 80})
	print("práctica fácil ", facil, "\npráctica difícil ", dificil)
	ok(facil.ataja > 0.25 and facil.ataja < 0.42, "al empezar ataja 25-42%%: %.2f" % facil.ataja)
	ok(dificil.ataja > 0.62 and dificil.ataja < 0.85, "al máximo ataja 62-85%%: %.2f" % dificil.ataja)
	_distancias()
	var pen := _tasa(0.5, 1000, "penal")
	var libre := _tasa(0.5, 1000, "libre")
	print("penal ", pen, "\nlibre ", libre)
	ok(pen.ataja > 0.12 and pen.ataja < 0.35, "penales atajados 12-35%%: %.2f" % pen.ataja)
	ok(libre.bloqueado > 40, "la barrera sirve de algo")
	# Un tiro libre bien dibujado, contra un rival parejo y con los atributos del comienzo.
	# Apuntar al ángulo justo, con el dedo que tapa el arco, tiene que valer; de cerca y muy afuera no se toca.
	var angulo := Jugada.afinar(Vector3(3.6, 2.4, 0), 24.0)
	ok(absf(angulo.x) < 3.3 and angulo.y < 2.15, "la ayuda mete el ángulo adentro")
	ok(is_equal_approx(Jugada.afinar(Vector3(-4.2, 1.0, 0), 24.0).x, -3.2), "por poco afuera vale como el palo")
	ok(Jugada.afinar(Vector3(5.5, 1.0, 0), 24.0).x == 5.5, "lo que va lejos sigue afuera")
	ok(Jugada.afinar(Vector3(3.6, 2.4, 0), 8.0).is_equal_approx(Vector3(3.6, 2.4, 0)), "de cerca no hay ayuda")
	ok(Jugada.afinar(Vector3(1.0, 0.5, 0), 24.0).is_equal_approx(Vector3(1.0, 0.5, 0)), "lo que ya va adentro queda igual")
	# La primera fila de cada estadio queda afuera del córner, y la cámara nunca pasa de ahí.
	for forma: String in Estadio.FORMAS:
		for lado in [-1.0, 1.0]:
			var corner := Vector3(34.0 * lado, 0, 0)
			ok(Estadio.acotar(forma, corner, 0.5).distance_to(corner) < 0.01, "el córner está adentro: " + forma)
			var lejos := Estadio.acotar(forma, Vector3(60.0 * lado, 1.5, -40), 1.0)
			ok(lejos.is_equal_approx(Estadio.acotar(forma, lejos, 1.0)) and absf(lejos.x) < 50.0, "acotar deja el punto quieto: " + forma)
	var costado := _libres(2.1, -1.0, 0.6, 0.35)
	var arriba := _libres(2.1, 1.0, 0.6, 0.35)
	var medio := _libres(1.0, -1.0, 0.0, 0.2)
	var bajo := _libres(0.4, 1.0, 0.0, 0.35)
	print("tiros libres de cada 100: costado %d, por arriba %d, a media altura %d, bajo a la barrera %d" % [costado, arriba, medio, bajo])
	ok(costado > 45 and costado < 88, "bien puesto por el costado entra seguido: %d" % costado)
	ok(arriba > 30 and arriba < 75, "por arriba de la barrera se puede: %d" % arriba)
	ok(medio < 35, "mal puesto lo ataja: %d" % medio)
	ok(bajo < 12, "bajo a la barrera no pasa: %d" % bajo)
	ok(_tasa(0.7, 300) == _tasa(0.7, 300), "mismo azar, mismo resultado")
	# Siempre hay un tiro que entra, aun contra el mejor arquero; repetirlo ya no alcanza.
	var fresco := _angulo(false)
	print("al ángulo con efecto, contra el mejor: ", fresco, "/200")
	ok(fresco > 110, "al ángulo con efecto entra")
	var repetido := _angulo(true)
	print("repitiendo el mismo ángulo contra el mejor: ", repetido, "/200")
	ok(repetido < 110, "si repetís el mismo tiro, te lo saca más de la mitad")


## Goles de cada 100 tiros libres. `lado`: 1 al palo que tapa la barrera, -1 al otro.
func _libres(alto: float, lado: float, comba: float, potencia: float) -> int:
	var azar := _azar(5)
	var at := {potencia = 36, precision = 36, efecto = 36, pase = 36, gambeta = 36}
	var goles := 0
	for i in 100:
		var s := Jugada.situacion("libre", 0.4, azar)
		var x := signf(s.pelota.x) * lado * 3.0
		goles += int(Jugada.remate(s.pelota, Vector3(x, alto, 0), {curva = comba * signf(x), potencia = potencia}, at, s.arquero, Arquero.lugar(s.pelota, s.sale), s.rivales, azar).resultado == "gol")
	return goles


## Goles de cada 100 tiros a `donde` desde `z` metros.
func _entran(z: float, donde: Vector2, potencia: float, dif := 0.1, v := 45) -> int:
	var azar := _azar(int(z * 10))
	var at := {potencia = v, precision = v, efecto = v, pase = v, gambeta = v}
	var goles := 0
	for i in 200:
		var p := Vector3(3, Vuelo.RADIO, z)
		var lado := 1.0 if i % 2 else -1.0
		goles += int(Jugada.remate(p, Vector3(donde.x * lado, donde.y, 0), {curva = 0.6 * lado * float(i % 3 > 0), potencia = potencia}, at, Arquero.nivel(dif), Arquero.lugar(p), [], azar).resultado == "gol")
	return goles / 2


## No vale patear de cualquier lado: importan la distancia, la colocación y la potencia.
func _distancias() -> void:
	var palo := Vector2(3.05, 0.5)
	var cerca := _entran(11, palo, 0.6)
	var media := _entran(17, palo, 0.6)
	var lejos := _entran(23, palo, 0.6)
	var lejisimos := _entran(30, palo, 0.6)
	print("al palo desde 11, 17, 23 y 30 m: %d, %d, %d, %d de 100" % [cerca, media, lejos, lejisimos])
	ok(cerca > 85, "de cerca y al palo es gol")
	ok(media < cerca and media > 60, "de 17 m entra bastante")
	ok(lejos < media and lejos > 20 and lejos < 65, "de 23 m entra la mitad o menos")
	ok(lejisimos < 20, "de 30 m casi nunca")
	ok(_entran(17, Vector2(0.4, 1.0), 0.6) < 8, "al cuerpo del arquero no es gol")
	ok(_entran(20, Vector2(1.6, 1.0), 0.6) < 30, "a media altura y cerca del arquero ataja")
	ok(_entran(26, Vector2(3.05, 1.9), 0.0) < 45, "un globo de lejos no es gol seguro")
	ok(_entran(22, palo, 0.85, 0.9, 85) < _entran(22, palo, 0.85, 0.1, 85), "un arquero mejor ataja más")


func _angulo(repite: bool) -> int:
	var azar := _azar(5)
	var at := {potencia = 80, precision = 80, efecto = 80, pase = 80, gambeta = 80}
	var goles := 0
	for i in 200:
		var datos := Arquero.nivel(1.0)
		var lado := 1.0 if i % 2 else -1.0
		if repite:
			datos.memoria = [Vector3(lado * 3.3, 1.9, 0), Vector3(lado * 3.3, 1.9, 0), Vector3(lado * 3.3, 1.9, 0)]
		var r := Jugada.remate(Vector3(0, 0.11, 18), Vector3(3.3 * lado, 2.0, 0), {curva = 0.8 * lado, potencia = 0.75}, at, datos, Arquero.lugar(Vector3(0, 0, 18)), [], azar)
		goles += int(r.resultado == "gol")
	return goles


func _acciones() -> void:
	var at := {potencia = 40, precision = 40, efecto = 40, pase = 40, gambeta = 40}
	var a := Vector3(0, 0.11, 22)
	var b := Vector3(6, 0, 12)
	var recto := {curva = 0.0, potencia = 0.6}
	ok(Jugada.pase(a, b, recto, at, [], 0.2).corta == -1, "pase libre llega")
	var medio := [{pos = Vector3(3, 0, 17)}]
	ok(Jugada.pase(a, b, recto, at, medio, 0.2).corta == 0, "pase por el medio lo cortan")
	var alto := Jugada.pase(a, b, {curva = 0.0, potencia = 0.9}, at, medio, 0.3)
	ok(alto.alto and alto.corta == -1, "dibujado rápido va por arriba")
	for largo: float in [8.0, 14.0, 20.0]:
		var p := Jugada.pase(a, a + Vector3(0.3, 0, -0.954) * largo, {curva = 0.0, potencia = 0.3}, at, [], 0.3)
		ok(largo / p.t_final > 9.0 and largo / p.t_final < 19.0, "un pase de %d m viaja a velocidad de pase: %.1f m/s" % [largo, largo / p.t_final])
	# Un rival a 1 m de la línea estira la pierna y lo corta; a 5 m no llega.
	ok(Jugada.pase(a, Vector3(0, 0, 8), recto, at, [{pos = Vector3(1.0, 0, 13)}], 0.3).corta == 0, "el que está al lado del pase lo corta")
	ok(Jugada.pase(a, Vector3(0, 0, 8), recto, at, [{pos = Vector3(5, 0, 13)}], 0.3).corta == -1, "el que está lejos no llega")
	for largo: float in [4.0, 9.0, 16.0, 26.0, 34.0]:
		for fuerza: float in [0.1, 0.5, 0.9]:
			for curva: float in [-1.0, 0.0, 1.0]:
				var fin := a + Vector3(0.5, 0, -0.866) * largo
				var q := Jugada.pase(a, fin, {curva = curva, potencia = fuerza}, at, [], 0.2)
				var ultimo: Vector3 = q.camino[-1]
				ok(Vector2(ultimo.x - fin.x, ultimo.z - fin.z).length() < 1.0 and ultimo.y < 1.2, "pase de %d m (%.1f, comba %d) llega: %s vs %s" % [largo, fuerza, curva, ultimo, fin])
				ok(q.t_final < 4.0, "pase de %d m no tarda una vida: %.1f" % [largo, q.t_final])
	for r in [Jugada.pase(a, b, recto, at, [], 0.2), Jugada.conducir(a, Vector3(0, 0, 17), at, [])]:
		ok(r.camino.size() == r.giros.size(), "cada punto tiene su orientación")
	var va := Jugada.conducir(a, Vector3(0, 0, 14), at, [])
	ok(va.camino[-1].distance_to(Vector3(0, 0.11, 14)) < 0.05, "conducir termina donde dijiste")
	for i in range(1, va.camino.size()):
		ok(va.camino[i].distance_to(va.camino[i - 1]) < 0.16, "conduciendo la pelota no salta")
	ok(Jugada.conducir(a, Vector3(0, 0, 17), at, [{pos = Vector3(0, 0, 18)}]).corta == 0, "conducir contra un rival la pierde")
	ok(Jugada.conducir(a, Vector3(0, 0, 17), at, [{pos = Vector3(4, 0, 18)}]).corta == -1, "conducir libre funciona")
	# Al espacio: es una carrera entre el compañero y los rivales.
	var corre := Vector3(6, 0, 15)
	var hueco := Vector3(5, 0, 9)
	var esp := Jugada.pase(a, hueco, recto, at, [], 0.2, corre)
	ok(esp.corta == -1 and Vector2(esp.camino[-1].x - corre.x, esp.camino[-1].z - corre.z).length() <= Jugada.llega_amigo(esp.t_final) + 0.01, "el compañero llega a tiempo al pase al espacio")
	ok(Jugada.pase(a, hueco, recto, at, [{pos = Vector3(5, 0, 9.5)}], 0.2, corre).corta == 0, "si en el hueco hay un rival, es de él")
	ok(Jugada.pase(a, Vector3(-20, 0, 3), recto, at, [], 0.2, Vector3(25, 0, 25)).corta == -2, "si no llega nadie, se va larga")
	ok(Jugada.quien_llega(hueco, [Vector3.ZERO, corre, Vector3(-9, 0, 9)], 0) == 1, "va el que está más cerca")
	var cen := Jugada.pase(Vector3(19, 0.11, 11), Vector3(-1, 0, 9), {curva = 0.0, potencia = 0.9}, at, [], 0.2, Vector3(-3, 0, 11))
	ok(Jugada.es_volea(cen) and Jugada.recibir(cen).y > 0.3, "el centro cae para la volea: %.2f" % cen.camino[-1].y)
	var gam := Jugada.conducir(a, Vector3(2, 0, 14), at, [{pos = Vector3(-0.9, 0, 17)}])
	ok(gam.corta == -1 and gam.pasados.has(0), "pasar cerca de un rival es gambeta")
	ok(Jugada.presion(a, [{pos = Vector3(0, 0, 19), fuera = true}]) > 50.0, "el gambeteado no presiona más")
	var boca := {c1 = "003087", c2 = "f9e300", dibujo = 0}
	var tira := {c1 = "ffffff", c2 = "1d9e4b", dibujo = 1}
	ok(Equipos.alternativa({c1 = "ffffff", c2 = "1d9e4b", dibujo = 0}, tira).c1 != "ffffff", "blanca contra bastones blancos: cambia")
	ok(Equipos.alternativa(boca, tira) == tira, "si no se confunden, no cambia nadie")
	var azar := _azar(9)
	for tipo in ["jugada", "libre", "penal", "mano", "practica"]:
		for i in 200:
			var s := Jugada.situacion(tipo, azar.randf(), azar)
			ok(s.pelota.z > 8.5 and absf(s.pelota.x) < 22, "situación %s dentro de la cancha" % tipo)
			if tipo == "jugada":
				ok(s.amigos.size() >= 3 and s.rivales.size() >= 4, "la jugada tiene gente: %d y %d" % [s.amigos.size(), s.rivales.size()])
				ok(Jugada.presion(s.pelota, s.rivales) > 2.0, "no empieza ya presionado: %.2f" % Jugada.presion(s.pelota, s.rivales))


## Atajar: el que llega a tiempo y al lugar la saca; el que no, no.
func _atajadas() -> void:
	var z := _azar(8)
	for tipo: String in Atajada.TIPOS:
		var bien := 0
		var quieto := 0
		var alreves := 0
		var tarde := 0
		var al_arco := 0
		for i in 150:
			var s := Atajada.situacion(tipo, 0.3, z)
			var base := Arquero.lugar(s.pelota, s.sale)
			var a := Atajada.tiro(s.pelota, tipo, 0.3, z, 0.0, s.rivales)
			if a.resultado != "gol":
				continue
			al_arco += 1
			var c := Atajada.cruce(a, base)
			var r := Atajada.resolver(a, base, -0.05, c[0], 0.0, z)
			bien += int(r.resultado != "gol")
			# Hasta el contacto se ve la misma pelota.
			var k := int(c[1] / Vuelo.PASO) - 2
			if r.camino[k].distance_to(a.camino[k]) > 0.001:
				ok(false, "la pelota cambia de camino al tirarse")
			quieto += int(Atajada.resolver(a, base, 99.0, Vector3.INF, 0.0, z).resultado != "gol")
			alreves += int(Atajada.resolver(a, base, -0.05, Vector3(-signf(c[0].x) * 2.5, 1.0, base.z), 0.0, z).resultado != "gol")
			tarde += int(Atajada.resolver(a, base, c[1] - 0.12, c[0], 0.0, z).resultado != "gol")
		ok(al_arco > 100, "%s: la mayoría va al arco (%d)" % [tipo, al_arco])
		ok(bien > al_arco * 0.8, "%s: bien tirado se ataja (%d de %d)" % [tipo, bien, al_arco])
		ok(quieto < al_arco * 0.3, "%s: quieto casi no se ataja (%d de %d)" % [tipo, quieto, al_arco])
		ok(alreves < al_arco * 0.2, "%s: al otro palo no se ataja (%d de %d)" % [tipo, alreves, al_arco])
		ok(tarde < al_arco * 0.45, "%s: tarde no se llega (%d de %d)" % [tipo, tarde, al_arco])
	for i in 40:
		var a := Atajada.tiro(Vector3(0, Vuelo.RADIO, 11), "penal", 0.3, z, 1.0)
		ok(a.cruce.x > -1.2, "te esperó y la cambió de palo")


## Rebotes y vaselinas.
func _segundas() -> void:
	var z := _azar(5)
	var at := {potencia = 60, precision = 60, efecto = 60, pase = 60, gambeta = 60}
	var hubo := 0
	for i in 400:
		var s := Jugada.situacion("jugada", 0.4, z)
		var p := Vector3(z.randf_range(-8, 8), Vuelo.RADIO, z.randf_range(11, 17))
		var amigos: Array = [p * Vector3(1, 0, 1)] + s.amigos
		var r := Jugada.remate(p, Vector3(z.randf_range(1.8, 3.2) * (1 if i % 2 else -1), z.randf_range(0.3, 2.0), 0), {potencia = 0.6, curva = 0.0}, at, s.arquero, Arquero.lugar(p, 0.7), s.rivales.slice(0, 2), z)
		var b := Jugada.rebote(r, amigos, 0, s.rivales.slice(0, 2))
		if b.is_empty():
			continue
		hubo += 1
		ok(r.resultado != "gol" and not r.agarra, "rebote de una pelota muerta")
		ok(b.p.z > 0.5 and b.p.z <= 18.0 and b.t > b.toque and b.a < amigos.size(), "rebote en un lugar jugable")
		ok(b == Jugada.rebote(r, amigos, 0, s.rivales.slice(0, 2)), "el rebote es siempre el mismo")
	ok(hubo > 15 and hubo < 140, "hay rebotes, pero no siempre (%d de 400)" % hubo)
	var goles := {}
	for sale: float in [0.7, 5.2]:
		goles[sale] = 0
		for i in 60:
			var p := Vector3(z.randf_range(-4, 4), Vuelo.RADIO, 14)
			var r := Jugada.remate(p, Vector3(z.randf_range(-2, 2), 4.0, 0), {potencia = 0.2, curva = 0.0}, at, Arquero.nivel(0.4), Arquero.lugar(p, sale), [], z)
			ok(r.vaselina, "despacio y por arriba es vaselina")
			goles[sale] += int(r.resultado == "gol")
	ok(goles[0.7] < 12, "con el arquero en la línea la vaselina se la come (%d de 60)" % goles[0.7])
	ok(goles[5.2] > 40, "con el arquero salido entra (%d de 60)" % goles[5.2])
	ok(not Jugada.es_vaselina(Vector3(0, 0.11, 14), Vector3(0, 4, 0), {potencia = 0.8}), "fuerte y por arriba no es vaselina")


func _relator() -> void:
	var z := _azar(8)
	var hay := {gol = ["gol_1", "gol_2"], palo = ["palo_1"]}
	var pica := Relator.momentos({resultado = "gol", vaselina = true, palo = -1.0, t_final = 1.0}, "mano")
	ok(pica == ["vaselina", "gol"], "la vaselina pide su frase y si no, la de gol")
	ok(Relator.momentos({resultado = "gol", palo = 0.4, t_final = 1.0}, "libre", true) == ["palo_y_gol", "volea", "gol_libre", "gol"], "de lo particular a lo general")
	ok(Relator.momentos({resultado = "palo", palo = 0.4, t_final = 1.0})[0] == "palo", "al palo")
	ok(Relator.momentos({resultado = "larga"}).is_empty() and Relator.momentos({}).is_empty(), "sin nada que decir, se calla")
	ok(Relator.elegir(hay, pica, {}, z) in hay.gol, "sin frase de vaselina usa una de gol")
	for i in 20:
		ok(Relator.elegir(hay, ["gol"], {gol_1 = 3.0}, z) == "gol_2", "no repite la que se acaba de oír")
	ok(Relator.elegir(hay, ["palo"], {palo_1 = 3.0}, z) == "" and Relator.elegir(hay, ["palo"], {palo_1 = 60.0}, z) == "palo_1", "si hay una sola, espera un rato")
	ok(Relator.elegir(hay, ["atajada"], {}, z) == "", "sin grabación se calla")
	var grabadas := Relator.frases()
	ok(grabadas.has("gol") and grabadas.has("palo"), "están las frases de gol y de palo")
	for momento in grabadas:
		for n in grabadas[momento]:
			var s: AudioStream = load(Relator.CARPETA + n + ".ogg")
			ok(s != null and s.get_length() > 0.3 and s.get_length() < 6.0, "%s dura lo que una frase" % n)


func _mocion() -> void:
	var m := Mocion.de("quieto")
	for t: float in [-1e-9, -1e-16, 0.0, 3.3, -50.0]:
		ok(m._cuadro(t, true).x < m.raiz.size() and m._cuadro(t, true).y < m.raiz.size(), "el cuadro se pasa del final con t=%s" % t)


func _liga() -> void:
	for n in [8, 15, 20]:
		var f := Liga.fixture(range(n))
		ok(f.size() == (n if n % 2 else n - 1), "fechas para %d equipos" % n)
		var pares := {}
		for fecha in f:
			var vistos := {}
			for par in fecha:
				vistos[par[0]] = 1
				vistos[par[1]] = 1
				pares["%d-%d" % [mini(par[0], par[1]), maxi(par[0], par[1])]] = 1
			ok(vistos.size() == n - n % 2, "todos juegan una vez por fecha, y uno queda libre si son impares")
		ok(pares.size() == n * (n - 1) / 2, "todos los cruces una vez")
	var t := Liga.tabla([1, 2], [[1, 2, 3, 0], [2, 1, 1, 1]])
	ok(t[0].id == 1 and t[0].pts == 4 and t[1].pts == 1, "la tabla suma bien")


func _partida(nombre := "user://prueba.json") -> Node:
	var p = load("res://core/partida.gd").new()
	p.ruta = nombre
	p.d = p.nueva()
	p.azar.seed = 1234
	return p


func _carrera() -> void:
	# En El Camino los clubes no pueden ser siempre los mismos, y "Ver otros" no repite ninguno.
	var salieron := {}
	for i in 20:
		var q := _partida()
		q.guarda = false
		q.empezar_camino({nombre = "", numero = 10, pais = "Argentina", cara = 0})
		var cuatro: Array = q.camino_ofertas()
		ok(cuatro.size() == 4 and cuatro == q.camino_ofertas(), "cuatro ofertas que no cambian solas")
		for id in cuatro:
			salieron[id] = true
		q.otras_ofertas()
		ok(not q.camino_ofertas().any(func(x): return x in cuatro), "ver otros trae otros")
	ok(salieron.size() > 25, "en 20 jugadores salieron sólo %d clubes" % salieron.size())
	print("ofertas de El Camino: %d clubes distintos en 20 jugadores" % salieron.size())
	var vistas := {}
	var paises := Equipos.paises()
	for semilla in 14:
		var p := _partida()
		p.guarda = false
		p.azar.seed = semilla
		var pais: String = "Argentina" if semilla < 6 else paises[semilla % paises.size()]
		var entrada: Array = p.ofertas_de_prueba(pais, semilla / 13.0, p.azar)
		p.empezar({nombre = "Prueba", numero = 10, piel = 1, pelo = 0, pais = pais}, entrada[semilla % entrada.size()])
		for temporada in 8:
			var jugados := 0
			var de_liga := 0
			while not p.proximo().is_empty():
				var prox: Dictionary = p.proximo()
				ok(prox.rival != prox.mio, "no juega contra sí mismo")
				ok(prox.mio == (p.seleccion() if prox.tipo == "mundial" else p.c.club), "juega con quien corresponde")
				vistas[prox.tipo] = vistas.get(prox.tipo, 0) + 1
				de_liga += int(prox.tipo == "liga")
				var favor: int = p.azar.randi_range(0, 4)
				var contra: int = p.azar.randi_range(0, 2)
				var pen := 0
				if prox.tipo != "liga" and favor == contra:
					pen = 1 if p.azar.randf() < 0.5 else -1
				p.terminar({favor = favor, contra = contra, goles = mini(favor, 2), asist = 0, penales = pen})
				jugados += 1
				if jugados > 45:
					ok(false, "temporada infinita")
					break
			ok(de_liga == p.c.zonas[p.zona()].size() - 1, "juega contra todos los de su zona: %d" % de_liga)
			ok(jugados >= de_liga + 1 and jugados <= 36, "partidos por temporada: %d" % jugados)
			var esperados := 0
			for z in p.c.zonas:
				esperados += z.size() * (z.size() - 1) / 2
			ok(p.c.partidos.size() == esperados, "se jugó toda la liga")
			for k in p.c.copas:
				ok(p.c.copas[k].campeon >= 0, "la copa %s tiene campeón" % k)
			ok(p.c.copas.has("liguilla") == (p.c.zonas.size() > 1), "liguilla sólo con zonas")
			var todos := {}
			for l in Equipos.LIGAS:
				if l.id == "sel":
					continue
				ok(p.c.ligas[l.id].size() == Equipos.de_liga(l.id).size(), "la liga %s conserva el tamaño" % l.id)
				for id in p.c.ligas[l.id]:
					todos[id] = 1
			ok(todos.size() == Equipos.cuantos() - Equipos.de_liga("sel").size(), "nadie se pierde ni se repite")
			ok(p.c.cierre.has("ofertas"), "hay cierre de temporada")
			var antes: Dictionary = Equipos.LIGAS.filter(func(l): return l.nombre == p.c.cierre.liga)[0]
			ok(p.division() == antes.nivel + {sube = -1, baja = 1, sigue = 0}[p.c.cierre.pasa], "asciende o desciende donde corresponde")
			var ofertas: Array = p.c.cierre.ofertas
			for id in ofertas:
				ok(p.club(id).fuerza > p.club().fuerza, "las ofertas son de clubes más fuertes")
				vistas.exterior = vistas.get("exterior", 0) + int(p.liga(id).pais != p.liga().pais)
			p.seguir(ofertas[-1] if temporada % 2 and ofertas.size() else p.c.club)
		p.free()
	print("partidos por torneo: ", vistas)
	for k in ["liga", "nacional", "continental", "liguilla", "mundial", "exterior"]:
		ok(vistas.get(k, 0) > 0, "aparece " + k)


func _guardado() -> void:
	var p := _partida()
	p.empezar({nombre = "Ñandú", numero = 9, piel = 2, pelo = 1}, Equipos.de_liga("arg3")[5])
	for id in Tienda.COSAS:
		p.conseguir(id)
		ok(p.tiene(id) and p.en_uso(id), "conseguir da y equipa " + id)
	ok(p.mejora("m_ojo"), "la mejora queda prendida")
	p.usar("m_ojo")
	ok(not p.mejora("m_ojo"), "la mejora se apaga")
	ok(p.chances() == 6, "pulmón suma una chance")
	p.terminar({favor = 2, contra = 1, goles = 2, asist = 0, penales = 0})
	var q := _partida()
	ok(q.cargar(), "se vuelve a cargar")
	ok(q._texto() == p._texto() and q.d.clubes == p.d.clubes, "lo cargado es igual")
	ok(q._texto().length() < 40000, "la partida guardada es chica: %d" % q._texto().length())
	ok(q.c.jugador.nombre == "Ñandú", "respeta la eñe")
	ok(q.proximo() == p.proximo(), "sigue en el mismo partido")
	var r := _partida("user://otra.json")
	ok(r.usar_codigo(p.codigo()) and r.c.stats.goles == 2, "el código de respaldo funciona")
	for malo in ["", "hola", "AAAA".repeat(30), p.codigo().left(90), "ñ".repeat(60)]:
		ok(not r.usar_codigo(malo), "rechaza un código roto")
	ok(r.c.stats.goles == 2, "un código roto no pisa nada")
	DirAccess.remove_absolute("user://prueba.json")
	DirAccess.remove_absolute("user://otra.json")
	for x in [p, q, r]:
		x.free()


func _clubes() -> void:
	var nombres := {}
	for i in Equipos.cuantos():
		var e := Equipos.original(i)
		nombres[e.nombre] = 1
		ok(e.sigla.length() == 3 and e.dibujo in range(13) and e.cabe > 0 and e.estadio != "", "equipo bien armado: " + e.nombre)
		for k in ["c1", "c2", "short", "medias", "tinta"]:
			ok(not e.has(k) or Color.html_is_valid(e[k]), "colores válidos: " + e.nombre)
	ok(nombres.size() == Equipos.cuantos() and Equipos.cuantos() >= 400, "400 equipos y ninguno repetido")
	for pais in Equipos.paises():
		ok(Equipos.de_liga("sel").any(func(id): return Equipos.original(id).nombre == pais), "hay selección de " + pais)
	# Una partida de la versión 1, guardada por el juego de entonces.
	var texto := FileAccess.get_file_as_string("res://tests/partida_v1.json")
	var v: Dictionary = JSON.parse_string(texto)
	var p := _partida("user://vieja.json")
	ok(p.leer_texto(texto), "carga una partida vieja")
	ok(p.c.jugador.nombre == "Viejo Zurdo" and p.c.jugador.nivel == int(v.carrera.jugador.nivel) and p.c.total.goles == int(v.carrera.total.goles), "conserva al jugador y sus números")
	ok(p.c.trofeos.size() == v.carrera.trofeos.size() and p.c.historia.size() == v.carrera.historia.size(), "conserva vitrina e historia")
	ok(p.club().nombre == v.clubes[int(v.carrera.club)].nombre, "sigue en su club")
	ok(p.d.usa.botines == "b_rayo" and p.d.record_practica == 9 and p.total_estrellas() == 3, "conserva armario, récord y estrellas")
	ok(p.d.clubes.filter(func(x): return x.nombre == "Mi Club" and x.c1 == "7a4a2b").size() == 1, "conserva el club editado")
	ok(not p.proximo().is_empty(), "tiene partido para jugar")
	p.guardar()
	var q := _partida("user://vieja.json")
	ok(q.cargar() and q._texto() == p._texto(), "después se guarda en el formato nuevo")
	DirAccess.remove_absolute("user://vieja.json")
	p.free()
	q.free()


func _escudos() -> void:
	var vistos := {}
	var atlas: Texture2D = load("res://arte/emblemas.png")
	ok(atlas.get_width() == Escudos.COLUMNAS * 128 and atlas.get_height() * Escudos.COLUMNAS >= Escudos.SIMBOLOS.size() * 128, "el atlas tiene lugar para todos los símbolos")
	for i in Equipos.cuantos():
		var e := Equipos.original(i)
		ok(e.id == i and Escudos.SIMBOLOS.has(e.simbolo) and e.marco in range(Escudos.MARCOS.size()), "escudo bien armado: " + e.nombre)
		var c := Escudos.colores(e)
		ok(Escudos._se_lee(c.cinta, c.letra) and Escudos._se_lee(c.c1, c.figura), "el escudo se lee: " + e.nombre)
		vistos["%s %d %s %s %d" % [e.simbolo, e.marco, e.c1, e.c2, e.dibujo]] = 1
	ok(vistos.size() >= Equipos.cuantos() - 3, "casi todos distintos: %d" % vistos.size())
	var p := _partida("user://escudo.json")
	p.d.clubes[1].simbolo = "leon"
	p.d.clubes[1].marco = 5
	p.guardar()
	var q := _partida("user://escudo.json")
	ok(q.cargar() and q.d.clubes[1].simbolo == "leon" and q.d.clubes[1].marco == 5, "guarda el escudo editado")
	q.pintar(q.d.clubes[1], Equipos.original(1))
	ok(q.d.clubes[1] == Equipos.original(1), "vuelve al escudo de siempre")
	DirAccess.remove_absolute("user://escudo.json")
	for x: Array in [["River-Plate.png", 0], ["atletico tucuman.webp", Equipos.buscar("Atlético Tucumán")], ["cualquiera.png", -1], [".png", -1]]:
		ok(Escudos.equipo_del_archivo(x[0], q.d.clubes) == x[1], "archivo " + x[0])
	# Nombres como los que vienen de internet.
	for x: Array in [["Escudo_del_Club_Atlético_River_Plate.svg.png", "River Plate"], ["escudo-boca-juniors-logo.png", "Boca Juniors"], ["1200px-Racing_Club_logo_(2014).png", "Racing Club"], ["Club-Atletico-Independiente.png", "Independiente"], ["newells-old-boys.png", "Newell's Old Boys"], ["logo independiente rivadavia.webp", "Independiente Rivadavia"]]:
		var va := Escudos.equipo_del_archivo(x[0], q.d.clubes)
		ok(va == Equipos.buscar(x[1]), "%s es %s, no %s" % [x[0], x[1], q.d.clubes[va].nombre if va >= 0 else "nadie"])
	ok(Escudos.equipo_del_archivo("boca.png", q.d.clubes, Equipos.de_liga(q.d.clubes[Equipos.buscar("Boca Juniors")].liga)) == Equipos.buscar("Boca Juniors"), "boca en su liga")
	ok(Escudos.equipo_del_archivo("IMG_1234.png", q.d.clubes) == -1 and Escudos.equipo_del_archivo("escudo.png", q.d.clubes) == -1, "no inventa")
	var mal := []
	for i in Equipos.cuantos():
		var va := Escudos.equipo_del_archivo("escudo-%s-logo.png" % Equipos.original(i).nombre, q.d.clubes)
		if va >= 0 and va != i and Equipos.original(va).nombre != Equipos.original(i).nombre:
			mal.append([Equipos.original(i).nombre, Equipos.original(va).nombre])
	ok(mal.is_empty(), "cada nombre va a su equipo: %s" % str(mal.slice(0, 8)))
	# Una imagen propia, en un equipo que no existe para no pisar nada.
	var img := Image.create(60, 30, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(10, 5, 40, 20), Color.RED)
	ok(Escudos.poner(99999, Escudos.imagen(img.save_png_to_buffer())), "guarda una imagen")
	var t := Escudos.propio({id = 99999})
	ok(t != null and t.get_width() == Escudos.TAMANO and t.get_image().get_pixel(5, 96).r > 0.9 and t.get_image().get_pixel(96, 5).a == 0.0, "la recorta y la centra")
	Escudos.sacar(99999)
	ok(Escudos.propio({id = 99999}) == null, "y la saca")
	ok(Escudos.imagen("no soy una imagen".to_utf8_buffer()) == null and not Escudos.poner(99999, null), "rechaza lo que no es una imagen")
	p.free()
	q.free()


func _prueba() -> void:
	var p := _partida()
	for pais in Equipos.paises():
		var antes := 0.0
		for paso in 11:
			var suma := 0.0
			for semilla in 6:
				var tres: Array = p.ofertas_de_prueba(pais, paso / 10.0, _azar(semilla))
				ok(tres.size() == 3 and tres[0] != tres[1] and tres[1] != tres[2] and tres[0] != tres[2], "tres clubes distintos en " + pais)
				for id: int in tres:
					ok(Equipos.liga(Equipos.original(id).liga).pais == pais, "son de " + pais)
					suma += Equipos.original(id).fuerza
			ok(suma >= antes - 12.0, "mejor prueba, mejores clubes: " + pais)
			antes = suma
	var peor: Array = p.ofertas_de_prueba("Argentina", 0.0, _azar(1))
	var mejor: Array = p.ofertas_de_prueba("Argentina", 1.0, _azar(1))
	ok(peor.all(func(id): return Equipos.original(id).liga == "arg3"), "con cero puntos, al Ascenso")
	ok(mejor.any(func(id): return Equipos.original(id).liga == "arg1"), "una prueba perfecta llega a Primera")
	p.free()


func _camino() -> void:
	var p := _partida("user://camino.json")
	ok(p.nivel_abierto(0) and not p.nivel_abierto(1), "arranca con un nivel abierto")
	p.anotar_estrellas(0, [0, 0, 0])
	ok(p.d.camino.is_empty(), "sin gol no anota nada")
	p.anotar_estrellas(0, [1, 0, 1])
	p.anotar_estrellas(0, [1, 1, 0])
	ok(p.estrellas(0) == [1, 1, 1] and p.nivel_abierto(1) and p.total_estrellas() == 3, "junta estrellas de varios intentos y abre el que sigue")
	var q := _partida("user://camino.json")
	ok(q.cargar() and q.estrellas(0) == [1, 1, 1], "guarda las estrellas")
	var j := {resultado = "gol", mio = true, pases = 0, corridas = 0, curva = -0.5, x = -3.0, y = 1.8, palo = false, volea = false}
	ok(Camino.cumple(["comba", 0.4], j) and Camino.cumple(["angulo", 0], j) and Camino.cumple(["lado", -1], j) and Camino.cumple(["primera", 0], j), "reconoce objetivos cumplidos")
	ok(not Camino.cumple(["ras", 0], j) and not Camino.cumple(["mio", 0], j) and not Camino.cumple(["palo", 0], j), "reconoce los que faltan")
	ok(Camino.TAPAS.size() == Camino.NIVELES.size(), "una tapa del diario por nivel")
	for n in Camino.NIVELES.size():
		for k in Camino.jugadas(n):
			ok(Camino.situacion(n, k).pelota.z > 10.0, "nivel %d armado" % (n + 1))
		for o in Camino.objetivos(n):
			ok(Camino.texto(o) != "", "objetivo con texto en el nivel %d" % (n + 1))
		ok(not "{" in "".join(Camino.tapa(n, "Bravo", "Uno", "Otro")), "la tapa %d se completa" % (n + 1))
		ok(Camino.partido(n).is_empty() == (n < Camino.PARTIDOS), "desde el %d son partidos" % (Camino.PARTIDOS + 1))
		if n >= Camino.PARTIDOS:
			ok(Camino.partido(n).minutos.size() == Camino.jugadas(n), "un minuto por jugada en el nivel %d" % (n + 1))
	var dos := [j, j.merged({resultado = "palo"}, true)]
	ok(Camino.evaluar(8, dos)[0] == 0 and Camino.evaluar(8, [j])[0] == 0, "con una de dos no alcanza")
	ok(Camino.evaluar(8, [j, j.merged({mio = false, y = 0.2}, true)]) == [1, 1, 1], "cada estrella vale en cualquiera de las jugadas")
	_historia()
	DirAccess.remove_absolute("user://camino.json")
	p.free()
	q.free()


## La historia de El Camino: qué falta en cada momento y con quién se juega.
func _historia() -> void:
	var p := _partida("user://historia.json")
	ok(p.falta_en_camino() == "heroe", "primero, elegir jugador")
	p.empezar_camino({nombre = "", numero = 22, piel = 1, pais = "Uruguay"})
	ok(p.falta_en_camino() == "" and p.camino_club(0) == Camino.POTRERO, "arranca en el potrero")
	var pasa := func(hasta: int):
		for n in hasta:
			p.anotar_estrellas(n, [1, 1, 0])
	pasa.call(Camino.EN_EL_CLUB)
	ok(p.falta_en_camino() == "ofertas", "después del potrero, las ofertas")
	var cuatro: Array = p.camino_ofertas()
	var unicos := {}
	for id in cuatro:
		unicos[id] = true
	ok(unicos.size() == 4 and cuatro == p.camino_ofertas(), "cuatro clubes distintos, siempre los mismos")
	ok(Equipos.liga(Equipos.original(cuatro[0]).liga).pais == "Uruguay", "el primero es de tu país")
	p.h.clubes.append(cuatro[0])
	ok(p.falta_en_camino() == "" and p.camino_club(2).nombre == p.club_libre(cuatro[0]).nombre, "te probás donde elegiste")
	pasa.call(Camino.PARTIDOS)
	ok(p.falta_en_camino() == "firma", "después de la prueba, la firma")
	p.h.firmado = true
	pasa.call(Camino.SALTO)
	ok(p.falta_en_camino() == "salto", "los grandes llaman")
	var grandes: Array = p.camino_ofertas()
	ok(grandes.size() == 4 and not cuatro[0] in grandes, "cuatro grandes, ninguno es el tuyo")
	p.h.clubes.append(grandes[1])
	pasa.call(Camino.SELECCION)
	ok(p.falta_en_camino() == "selección", "te citan")
	p.h.citado = true
	ok(p.falta_en_camino() == "" and p.camino_club(Camino.SELECCION).nombre == "Uruguay", "jugás para tu país")
	for n in range(Camino.PARTIDOS, Camino.NIVELES.size()):
		ok(p.camino_rival(n).nombre != p.camino_club(n).nombre, "el rival del nivel %d es otro" % (n + 1))
	for l in Equipos.LIGAS:
		for id in Equipos.de_liga(l.id).slice(0, 2):
			if l.id != "sel":
				p.h.clubes = [id]
				ok(p.camino_rival(11).nombre != "", "hay rivales en " + l.id)
	p.guardar()
	var q := _partida("user://historia.json")
	ok(q.cargar() and q.h.clubes.size() == 1, "la historia se guarda")
	ok(not p.leer_texto(JSON.stringify(p.d.merged({heroe = {nombre = "x", pais = "y", clubes = [99999]}}, true))), "rechaza un club que no existe")
	DirAccess.remove_absolute("user://historia.json")
	p.free()
	q.free()
