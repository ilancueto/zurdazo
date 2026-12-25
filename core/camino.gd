class_name Camino
## "El Camino": niveles armados a mano, del potrero a la final. Cada uno es una jugada con tres estrellas.
## La primera estrella es siempre el gol; las otras dos piden hacerlo de cierta forma y se juntan en los intentos que hagan falta.

## Atributos fijos por capítulo: el nivel es igual para todos y no depende de la carrera ni de la tienda.
const CAPITULOS := [
	{nombre = "El potrero", at = 46, hora = 1, club = {nombre = "Los de la Vía", sigla = "VIA", c1 = "2f8f5b", c2 = "ffffff", dibujo = 0, cabe = 1, forma = "tribunas", estadio = "El potrero", ciudad = "La Vía"}, otro = {nombre = "La Esquina", sigla = "ESQ", c1 = "ef6c33", c2 = "1d1d1d", dibujo = 3}},
	{nombre = "El club del barrio", at = 56, hora = 0, club = {nombre = "Social Farolito", sigla = "FTO", c1 = "ffe14d", c2 = "1c3f94", dibujo = 2, tinta = "17181c", cabe = 9, forma = "tribunas", estadio = "El Farolito", ciudad = "Villa Farol"}, otro = {nombre = "Defensores del Puente", sigla = "DPU", c1 = "264653", c2 = "f4a261", dibujo = 5}},
	{nombre = "La prueba", at = 66, hora = 1, club = {nombre = "Atlético Cumbre", sigla = "CUM", c1 = "7b1e3a", c2 = "ffffff", dibujo = 11, cabe = 27, forma = "herradura", estadio = "La Cumbre", ciudad = "Cumbre"}, otro = {nombre = "Molino Azul", sigla = "MOL", c1 = "1f4fd8", c2 = "ffffff", dibujo = 1}},
	{nombre = "Noches de Primera", at = 76, hora = 2, club = {nombre = "Atlético Cumbre", sigla = "CUM", c1 = "7b1e3a", c2 = "ffffff", dibujo = 11, cabe = 52, forma = "cilindro", estadio = "Coloso de la Cumbre", ciudad = "Cumbre"}, otro = {nombre = "Puerto Bravo", sigla = "PBR", c1 = "0b6e8a", c2 = "ffd23f", dibujo = 2}},
	{nombre = "La celeste y blanca", at = 86, hora = 0, club = {nombre = "Argentina", sigla = "ARG", c1 = "ffffff", c2 = "78bbe6", dibujo = 1, short = "17181c", medias = "ffffff", tinta = "17181c", cabe = 84, forma = "ovalo", estadio = "Olímpico del Sur", ciudad = "La final"}, otro = {nombre = "Resto del Mundo", sigla = "RDM", c1 = "5b2a86", c2 = "ffd60a", dibujo = 9, short = "2a1445"}},
]

## capítulo, nombre, historia, tipo, pelota [x, z], compañeros, rivales (o cuántos en la barrera), cuánto sale el arquero, dificultad, estrella 2, estrella 3
const NIVELES := [
	[0, "Descalzo", "Dos buzos eran el arco. Hoy hay palos de verdad: estrenalos.", "practica", [0, 12], [], [], 0.7, 0.0, ["fuerte", 70], ["rincon", 0]],
	[0, "La medianera", "Desde el costado, con la pared encima. Mandala al palo más lejano.", "practica", [6.5, 13], [], [], 0.7, 0.05, ["lado", -1], ["ras", 0]],
	[0, "El más alto de la cuadra", "Fideo se planta delante del arco y no salta. Que la pelota vuele alto.", "practica", [-3, 15], [], [[-1.8, 9.5]], 0.7, 0.05, ["alta", 0], ["fuerte", 80]],
	[0, "Mano a mano con Tito", "Tito sale con todo y se tira a los pies. Definí tranquilo.", "mano", [2, 14], [], [], 3.4, 0.1, ["suave", 75], ["lado", 1]],
	[0, "La pared con Nelly", "Nelly la devuelve siempre redonda. Tocá y pasá.", "jugada", [0, 20], [[-3.5, 12]], [[0.6, 14]], 0.7, 0.05, ["otro", 0], ["pases", 1]],
	[0, "El clásico de la vía", "El tren pasa a las siete y el partido termina ahí. Tiro libre, última bola.", "libre", [-3, 19], [], 3, 0.7, 0.1, ["comba", 0.4], ["rincon", 0]],

	[1, "Botines prestados", "Dos números más grandes, pero son botines. Que se note la zurda.", "practica", [-6, 17], [], [], 0.7, 0.2, ["comba", 0.4], ["fuerte", 85]],
	[1, "La bocha dormida", "La cancha está pelada y todo rebota. Despacio, como con la mano.", "practica", [3, 16], [], [], 0.7, 0.2, ["suave", 80], ["lado", -1]],
	[1, "Dos contra dos", "Cacho te la pide por afuera y arrastra la marca.", "jugada", [3, 21], [[-3, 12]], [[1.8, 14], [-2.0, 9]], 0.7, 0.15, ["otro", 0], ["ras", 0]],
	[1, "El arquero que habla", "Te canta el palo antes de que patees. Hacelo callar.", "penal", [0, 11], [], [], 0.15, 0.2, ["fuerte", 95], ["angulo", 0]],
	[1, "Sola contra el mundo", "Nadie para tocar. Corré, acomodate y pegale.", "mano", [-5, 20], [], [[-3.0, 14.5]], 1.4, 0.2, ["corre", 1], ["lado", 1]],
	[1, "Final del barrio", "Todo el barrio atrás del alambrado. Tiro libre en el último minuto.", "libre", [6, 20], [], 4, 0.7, 0.25, ["comba", 0.5], ["alta", 0]],

	[2, "Con el número en la espalda", "Trescientos pibes y una planilla. Que anoten tu nombre.", "practica", [8, 16], [], [[4.6, 10.5]], 0.7, 0.35, ["comba", 0.4], ["fuerte", 90]],
	[2, "La mira el entrenador", "No quiere un gol: quiere ver si levantás la cabeza.", "jugada", [-2, 22], [[3.5, 14], [-4, 9.5]], [[-1.2, 15], [2.4, 10.8]], 0.7, 0.3, ["pases", 2], ["otro", 0]],
	[2, "El uno de selección", "Ataja todo lo que ve. Que no la vea.", "practica", [0, 21], [], [[-0.6, 12], [1.2, 10]], 0.7, 0.45, ["fuerte", 95], ["rincon", 0]],
	[2, "De ida y de vuelta", "Tocá, buscá el hueco y pedila de nuevo.", "jugada", [4, 21], [[-0.5, 13.5]], [[2.6, 14.5]], 0.7, 0.3, ["mio", 0], ["ras", 0]],
	[2, "Besar el palo", "El entrenador puso una moneda contra el palo: \"Ahí\".", "practica", [-4, 14], [], [], 0.7, 0.35, ["rincon", 0], ["palo", 0]],
	[2, "Firmar", "La lapicera está sobre la mesa. Falta una jugada.", "libre", [-7, 21], [], 4, 0.7, 0.45, ["comba", 0.6], ["angulo", 0]],

	[3, "Debut", "Entrás faltando diez. La primera que tocás.", "mano", [5, 15], [], [[2.4, 17]], 3.2, 0.70, ["primera", 0], ["ras", 0]],
	[3, "La tribuna de enfrente", "Cuarenta mil silban. Desde lejos y sin pensarlo.", "practica", [-2, 26], [], [[-1.2, 15]], 0.7, 0.70, ["fuerte", 100], ["lado", 1]],
	[3, "El capitán te la da", "Barrera cerrada, arquero al medio. \"Es tuya\", te dice.", "libre", [2, 20], [], 5, 0.7, 0.70, ["comba", 0.5], ["rincon", 0]],
	[3, "Triángulo", "Tres toques y adentro. Ensayado toda la semana.", "jugada", [-4, 23], [[2, 17], [-2.5, 10]], [[-2.4, 16.5], [0.6, 11.5], [-0.4, 8]], 0.7, 0.65, ["pases", 2], ["ras", 0]],
	[3, "Desde los doce pasos", "Ganás y sos campeón. Al ángulo no llega nadie.", "penal", [0, 11], [], [], 0.15, 0.75, ["angulo", 0], ["fuerte", 100]],
	[3, "Vuelta olímpica", "Descuento, un pase largo y una sola oportunidad.", "jugada", [7, 25], [[-1.5, 12]], [[5, 17.5], [-0.8, 9.2]], 0.7, 0.70, ["otro", 0], ["primera", 1]],

	[4, "El himno", "Se te cierra la garganta. A los cinco minutos te queda una.", "practica", [-9, 18], [], [[-5.4, 11.5]], 0.7, 0.83, ["comba", 0.6], ["lado", 1]],
	[4, "Lluvia en octavos", "La pelota pesa el doble y nadie se anima de lejos. Con todo.", "practica", [4, 23], [], [], 0.7, 0.85, ["fuerte", 105], ["rincon", 0]],
	[4, "Caño y gol", "Dos centrales, medio metro. Encarar también es jugar.", "mano", [0, 23], [], [[-1.4, 17], [1.9, 15]], 1.2, 0.78, ["corre", 1], ["lado", -1]],
	[4, "Toda la cancha mira", "Cuartos de final, tiro libre de lejos.", "libre", [-5, 22.5], [], 4, 0.7, 0.72, ["fuerte", 95], ["angulo", 0]],
	[4, "La devolución", "Diez años después, Nelly te la vuelve a dar redonda.", "jugada", [-3, 23], [[1.5, 14.5]], [[-2, 16], [2.4, 11]], 0.7, 0.83, ["mio", 0], ["rincon", 0]],
	[4, "La final", "Último minuto. El potrero entero está en tu zurda.", "libre", [4, 22], [], 5, 0.7, 0.98, ["comba", 0.6], ["angulo", 0]],
]


static func de(capitulo: int) -> Array:
	return range(NIVELES.size()).filter(func(i): return NIVELES[i][0] == capitulo)


static func capitulo(n: int) -> Dictionary:
	return CAPITULOS[NIVELES[n][0]]


static func atributos(n: int) -> Dictionary:
	var v: int = capitulo(n).at
	return {potencia = v, precision = v, efecto = v, pase = v, gambeta = v}


## Copia lista para jugar. La semilla fija hace que el mismo trazo dé siempre lo mismo.
static func situacion(n: int) -> Dictionary:
	var x: Array = NIVELES[n]
	var s := {tipo = x[3], pelota = Vector3(x[4][0], Vuelo.RADIO, x[4][1]), amigos = [], rivales = [], sale = float(x[7]), dificultad = float(x[8]), arquero = Arquero.nivel(x[8]), semilla = 7000 + n * 13}
	for a in x[5]:
		s.amigos.append(Vector3(a[0], 0, a[1]))
	if x[6] is int:
		s.rivales = Jugada.barrera(s.pelota, x[6])
	else:
		for r in x[6]:
			s.rivales.append({pos = Vector3(r[0], 0, r[1])})
	if x[3] == "penal":
		s.arquero.adivina = lerpf(0.36, 0.62, x[8])
	if n >= 6: # en el potrero juegan los que hay
		var dado := RandomNumberGenerator.new()
		dado.seed = s.semilla
		s.fondo = Jugada.fondo(s, dado)
	return s


static func objetivos(n: int) -> Array:
	return [["gol", 0], NIVELES[n][9], NIVELES[n][10]]


static func texto(o: Array) -> String:
	match o[0]:
		"gol": return "Hacé el gol"
		"fuerte": return "A %d km/h o más" % o[1]
		"suave": return "Despacio: menos de %d km/h" % o[1]
		"rincon": return "Pegado a un palo"
		"angulo": return "Al ángulo"
		"ras": return "Por abajo"
		"alta": return "En la mitad de arriba"
		"lado": return "Al palo derecho" if o[1] > 0 else "Al palo izquierdo"
		"comba": return "Con mucha comba" if o[1] > 0.5 else "Con comba"
		"primera": return "Con un solo pase, sin correr" if o[1] else "De primera"
		"pases": return "Después de un pase" if o[1] == 1 else "Con %d pases o más" % o[1]
		"otro": return "Que lo haga un compañero"
		"mio": return "Pared: que te la devuelvan"
		"corre": return "Conducí antes de patear"
		"palo": return "Que pegue en el palo y entre"
	return ""


## `j`: {resultado, mio, pases, corridas, curva, kmh, x, y, palo}
static func cumple(o: Array, j: Dictionary) -> bool:
	if j.resultado != "gol":
		return false
	match o[0]:
		"gol": return true
		"fuerte": return j.kmh >= o[1]
		"suave": return j.kmh < o[1]
		"rincon": return absf(j.x) > 2.5
		"angulo": return absf(j.x) > 2.3 and j.y > 1.55
		"ras": return j.y < 0.6
		"alta": return j.y > 1.22
		"lado": return j.x * o[1] > 1.2
		"comba": return absf(j.curva) >= o[1]
		"primera": return j.corridas == 0 and j.pases == o[1]
		"pases": return j.pases >= o[1]
		"otro": return not j.mio
		"mio": return j.mio and j.pases >= 2
		"corre": return j.corridas >= 1
		"palo": return j.palo
	return false


## Resume un remate para evaluar las estrellas.
static func resumen(acc: Dictionary, curva: float, mio: bool, pases: int, corridas: int) -> Dictionary:
	var c: PackedVector3Array = acc.camino
	var p := c[clampi(roundi(acc.t_final / Vuelo.PASO), 0, c.size() - 1)]
	return {
		resultado = acc.resultado, mio = mio, pases = pases, corridas = corridas, curva = curva, kmh = roundi(acc.rapidez * 3.6), x = p.x, y = p.y,
		palo = acc.palo >= 0.0 and acc.palo <= acc.t_final,
	}


static func evaluar(n: int, j: Dictionary) -> Array:
	return objetivos(n).map(func(o): return int(cumple(o, j)))
