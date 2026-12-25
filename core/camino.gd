class_name Camino
## "El Camino": la historia de tu jugador en niveles armados a mano, del potrero a la final del mundo.
## Cada nivel son una o dos jugadas y tres estrellas. La primera es siempre el gol; las otras dos piden hacerlo de cierta forma
## y se juntan en los intentos que hagan falta. Qué club te toca en cada nivel lo resuelve Partida (camino_club, camino_rival).

## Atributos fijos por capítulo: el nivel es igual para todos y no depende de la carrera ni de la tienda.
const CAPITULOS := [
	{nombre = "La prueba", at = 46, hora = 0},
	{nombre = "La Reserva", at = 56, hora = 0},
	{nombre = "La Primera", at = 66, hora = 1},
	{nombre = "El salto", at = 76, hora = 2},
	{nombre = "La selección", at = 86, hora = 2},
]
const POTRERO := {nombre = "Los de la Vía", sigla = "VIA", c1 = "2f8f5b", c2 = "ffffff", dibujo = 0, cabe = 1, forma = "tribunas", estadio = "El potrero", ciudad = "La Vía"}
const ESQUINA := {nombre = "La Esquina", sigla = "ESQ", c1 = "ef6c33", c2 = "1d1d1d", dibujo = 3}
const PECHERAS := {nombre = "Pecheras", sigla = "PEC", c1 = "ff7a1a", c2 = "17181c", dibujo = 0, simbolo = "estrella", marco = 2}

## Momentos de la historia que pasan entre niveles.
const EN_EL_CLUB := 2 ## desde acá te probás en el club que elegiste
const PARTIDOS := 6 ## desde acá cada nivel es un partido con resultado
const SALTO := 18 ## desde acá jugás en el club grande
const SELECCION := 24

## Los momentos en que hay que atajar: antes de qué jugada, en qué minuto, cómo llegan y qué se lee.
const DEFENSAS := {
	11: {antes = 0, minuto = 88, tipo = "jugada", dificultad = 0.1, dice = "Se vienen. Hoy también atajás"},
	17: {antes = 1, minuto = 79, tipo = "mano", dificultad = 0.25, dice = "Quedan mano a mano"},
	23: {antes = 0, minuto = 87, tipo = "penal", dificultad = 0.3, dice = "Penal en contra"},
	29: {antes = 1, minuto = 83, tipo = "mano", dificultad = 0.55, dice = "Si entra, se termina"},
}


static func defensa(n: int) -> Dictionary:
	return DEFENSAS.get(n, {})


## capítulo, nombre, historia, jugadas, estrella 2, estrella 3, partido
## jugada: tipo, pelota [x, z], compañeros, rivales (o cuántos en la barrera), cuánto sale el arquero, dificultad, lección
## lección: por cada toque [qué decir, hacia dónde ([x, y, z] o qué compañero), comba, potencia]
## partido: [minuto de cada jugada, goles a favor, goles en contra, si se ve el gol de ellos]
const NIVELES := [
	[0, "El de la planilla", "Atrás del alambrado hay alguien que anota todo. Mostrale la zurda.", [
		["practica", [-2.2, 13.5], [], [], 0.7, 0.0, [["Dibujá desde la pelota hasta el arco", [-2.7, 0.35, 0], 0.0, 0.6]]],
		["practica", [2.6, 14.5], [], [], 0.7, 0.0, [["Ahora más arriba: colgala del ángulo", [2.8, 1.85, 0], 0.0, 0.55]]],
	], ["ras", 0], ["angulo", 0], []],
	[0, "La pared con Nelly", "Nelly la devuelve siempre redonda. Que anoten también eso.", [
		["jugada", [0, 20], [[-3.5, 12]], [[0.6, 14]], 0.7, 0.0, [["Terminá el trazo sobre Nelly y se la pasás", 0, 0.0, 0.35], ["Ahora dibujá el tiro", [2.6, 0.5, 0], 0.0, 0.6]]],
		["jugada", [4, 22], [[-3.4, 16]], [[-0.4, 12.6]], 0.7, 0.05, [["Ahora al hueco: soltala adelante de Nelly y la va a buscar", [-3.6, 0, 11.5], 0.0, 0.4], ["Sin marca. Definí", [-2.6, 0.5, 0], 0.0, 0.6]]],
	], ["otro", 0], ["ras", 0], []],
	[0, "Que te vean encarar", "Primer día en el club. El central te mira de arriba abajo.", [
		["mano", [-3, 21], [], [[-2.2, 15.4]], 1.2, 0.1, [["Un trazo corto al costado del defensor y lo dejás pagando", [0.0, 0, 14.8], 0.0, 0.4], ["Quedaste mano a mano. Pegale", [-2.6, 0.5, 0], 0.0, 0.6]]],
	], ["corre", 1], ["lado", 1], []],
	[0, "Centro y gol", "El entrenador pide centros. Vos pensás en la volea.", [
		["jugada", [15.5, 11], [[-1.5, 8.5], [3, 14.5]], [[1.6, 5.2]], 0.7, 0.1, [["Un trazo rápido la levanta: tirá el centro", 0, 0.0, 0.75], ["¡Te cae de volea! Pegale antes de que pique", [2.4, 0.6, 0], 0.0, 0.6]]],
	], ["volea", 0], ["alta", 0], []],
	[0, "La última pelota de la práctica", "Se están yendo todos. Queda una pelota y queda el de la planilla.", [
		["practica", [2, 19.5], [], [[0.9, 11]], 0.7, 0.15],
	], ["alta", 0], ["rincon", 0], []],
	[0, "Firmar", "El contrato está sobre la mesa. Falta una jugada.", [
		["libre", [-4, 19.5], [], 3, 0.7, 0.1, [["Curvá el trazo: la pelota sale hacia ese lado y vuelve", [-2.7, 1.7, 0], -0.6, 0.55]]],
	], ["comba", 0.4], ["angulo", 0], []],

	[1, "Botines prestados", "Dos números más grandes, pero son botines. Que se note la zurda.", [
		["practica", [-6, 17], [], [], 0.7, 0.2],
	], ["comba", 0.4], ["rincon", 0], [[70], 0, 0, false]],
	[1, "La bocha dormida", "Cancha seca, todo rebota. Despacio, como con la mano.", [
		["mano", [3, 16], [], [], 1.6, 0.15],
	], ["ras", 0], ["lado", -1], [[81], 1, 1, false]],
	[1, "Dos para darlo vuelta", "Te dormiste en la marca y estás abajo. Hay tiempo.", [
		["mano", [-2, 15], [], [[-4.6, 17]], 2.6, 0.1],
		["jugada", [3, 21], [[-3, 12]], [[1.8, 14], [-2.0, 9]], 0.7, 0.15],
	], ["otro", 0], ["ras", 0], [[58, 84], 0, 1, true]],
	[1, "El arquero que habla", "Te canta el palo antes de que patees. Hacelo callar.", [
		["penal", [0, 11], [], [], 0.15, 0.2],
	], ["lado", 1], ["angulo", 0], [[89], 0, 0, false]],
	[1, "Contra todos", "Nadie para tocar. Corré, acomodate y pegale.", [
		["mano", [-5, 20], [], [[-3.0, 14.5]], 1.4, 0.2],
	], ["corre", 1], ["lado", 1], [[76], 1, 1, false]],
	[1, "Te miran desde el banco", "En la platea está el técnico de Primera. Tiro libre, última bola.", [
		["libre", [6, 20], [], 4, 0.7, 0.25],
	], ["comba", 0.5], ["alta", 0], [[90], 2, 2, false]],

	[2, "Con el número en la espalda", "Ropa nueva, tribuna llena. Entrás faltando veinte.", [
		["practica", [8, 16], [], [[4.6, 10.5]], 0.7, 0.35],
	], ["comba", 0.4], ["angulo", 0], [[72], 0, 0, false]],
	[2, "Levantar la cabeza", "El técnico no quiere un gol lindo: quiere que juegues con los demás.", [
		["practica", [-7, 16], [], [], 0.7, 0.2],
		["jugada", [-2, 22], [[3.5, 14], [-4, 9.5]], [[-1.2, 15], [2.4, 10.8]], 0.7, 0.3],
	], ["pases", 2], ["otro", 0], [[52, 79], 0, 1, true]],
	[2, "El uno de selección", "Ataja todo lo que ve. Que no la vea.", [
		["practica", [0, 21], [], [[-0.6, 12], [1.2, 10]], 0.7, 0.45],
	], ["comba", 0.4], ["rincon", 0], [[86], 1, 1, false]],
	[2, "De ida y de vuelta", "Tocá, buscá el hueco y pedila de nuevo.", [
		["jugada", [4, 21], [[-0.5, 13.5]], [[2.6, 14.5]], 0.7, 0.3],
	], ["mio", 0], ["ras", 0], [[64], 0, 0, false]],
	[2, "Besar el palo", "En la práctica le pegabas a una moneda. Hoy la moneda es el palo.", [
		["practica", [-4, 14], [], [], 0.7, 0.35],
	], ["rincon", 0], ["palo", 0], [[83], 2, 2, false]],
	[2, "La última con esta camiseta", "Hay gente de un club grande en la platea. Y hay un tiro libre.", [
		["mano", [4, 15], [], [[6.8, 17]], 3.0, 0.3],
		["libre", [-7, 21], [], 4, 0.7, 0.45],
	], ["comba", 0.6], ["angulo", 0], [[61, 90], 0, 1, true]],

	[3, "Otra vez debutante", "Vestuario nuevo, nadie te saluda. La primera que tocás.", [
		["mano", [5, 15], [], [[2.4, 17]], 3.2, 0.70],
	], ["primera", 0], ["ras", 0], [[74], 1, 1, false]],
	[3, "La tribuna de enfrente", "Cuarenta mil silban. Desde lejos y sin pensarlo.", [
		["practica", [-2, 26], [], [[-1.2, 15]], 0.7, 0.70],
	], ["alta", 0], ["lado", 1], [[67], 0, 0, false]],
	[3, "Es tuya", "Barrera cerrada, arquero al medio. El capitán te da la pelota.", [
		["libre", [2, 20], [], 5, 0.7, 0.70],
	], ["comba", 0.5], ["rincon", 0], [[88], 1, 1, false]],
	[3, "Triángulo", "Tres toques y adentro. Ensayado toda la semana.", [
		["practica", [6, 15], [], [], 0.7, 0.4],
		["jugada", [-4, 23], [[2, 17], [-2.5, 10]], [[-2.4, 16.5], [0.6, 11.5], [-0.4, 8]], 0.7, 0.65],
	], ["pases", 2], ["ras", 0], [[55, 82], 0, 1, true]],
	[3, "Desde los doce pasos", "Ganás y sos campeón. Al ángulo no llega nadie.", [
		["penal", [0, 11], [], [], 0.15, 0.75],
	], ["angulo", 0], ["lado", -1], [[90], 1, 1, false]],
	[3, "Vuelta olímpica", "Descuento, un pase largo y una sola oportunidad.", [
		["jugada", [7, 25], [[-1.5, 12]], [[5, 17.5], [-0.8, 9.2]], 0.7, 0.70],
	], ["otro", 0], ["primera", 1], [[90], 2, 2, false]],

	[4, "El himno", "Se te cierra la garganta. A los cinco minutos te queda una.", [
		["practica", [-9, 18], [], [[-5.4, 11.5]], 0.7, 0.83],
	], ["comba", 0.6], ["lado", 1], [[5], 0, 0, false]],
	[4, "Octavos de final", "Nadie se anima de lejos. Con todo.", [
		["practica", [4, 23], [], [], 0.7, 0.85],
	], ["comba", 0.5], ["rincon", 0], [[78], 1, 1, false]],
	[4, "Caño y gol", "Dos centrales, medio metro. Encarar también es jugar.", [
		["mano", [-4, 15], [], [[-6.6, 17]], 3.0, 0.5],
		["mano", [0, 23], [], [[-1.4, 17], [1.9, 15]], 1.2, 0.78],
	], ["corre", 1], ["lado", -1], [[63, 87], 0, 1, true]],
	[4, "Todo el país mira", "Cuartos de final, tiro libre de lejos.", [
		["libre", [-5, 22.5], [], 4, 0.7, 0.72],
	], ["comba", 0.5], ["angulo", 0], [[85], 0, 0, false]],
	[4, "La devolución", "Diez años después, Nelly te la vuelve a dar redonda.", [
		["jugada", [-3, 23], [[1.5, 14.5]], [[-2, 16], [2.4, 11]], 0.7, 0.83],
	], ["mio", 0], ["rincon", 0], [[89], 1, 1, false]],
	[4, "La final del mundo", "Abajo en el resultado. El potrero entero está en tu zurda.", [
		["mano", [-3, 16], [], [[-0.4, 18.2]], 2.6, 0.6],
		["libre", [4, 22], [], 5, 0.7, 0.90],
	], ["comba", 0.6], ["angulo", 0], [[71, 90], 0, 1, true]],
]


## La tapa del diario después de cada nivel: titular y bajada. {A} apellido, {C} tu club, {R} el rival.
const TAPAS := [
	["¿De quién es esa zurda?", "Dos pelotas, dos goles y una planilla llena de anotaciones"],
	["El barrio juega de memoria", "La sociedad con Nelly ya tiene pretendientes"],
	["Encaró y no pidió permiso", "Primer día de prueba en {C}, primer central sentado"],
	["Sin dejarla picar", "La volea que frenó la práctica de {C}"],
	["Se quedó a apagar la luz", "La última pelota de la tarde fue la mejor"],
	["La rosca que hizo falta", "En {C} ya preparan la lapicera"],
	["{A} pide pista", "Con botines prestados, el gol de la Reserva"],
	["Con la mano no se puede", "{A} la acomodó como quien guarda un vuelto"],
	["Lo dieron vuelta", "{C} perdía y apareció {A}, dos veces"],
	["Silencio, arquero", "{A} la puso donde había dicho que no"],
	["Contra todos", "Corrió solo la zurda, y alcanzó"],
	["Anoten: {A}", "El técnico de Primera dejó la platea antes del final. Sonreía"],
	["Bienvenida a la Primera", "Veinte minutos le bastaron a {A}"],
	["Levantó la cabeza", "{C} remontó tocando, y {A} manejó los hilos"],
	["Ni la vio", "El arquero de {R} todavía pregunta por dónde pasó"],
	["De ida y de vuelta", "Una pared de libro para romper el cero"],
	["Palo, y adentro", "{A} dice que apuntó ahí. Le creemos"],
	["Se va por la puerta grande", "Dos goles, remontada y un avión que espera"],
	["Ya saben cómo se llama", "Debut de {A} en {C} y gol a la primera"],
	["Cuarenta mil callados", "Desde lejos y sin pedir permiso"],
	["La pelota tiene dueño", "Barrera cerrada, arquero al medio y {A} con la zurda"],
	["Triángulo perfecto", "{C} lo ensayó toda la semana. Se notó"],
	["¡Campeones!", "{A} no tembló desde los doce pasos"],
	["Vuelta olímpica", "En el descuento, {C} gritó por última vez"],
	["Cinco minutos y gol", "El himno todavía sonaba en la tribuna"],
	["A cuartos, de un zapatazo", "Nadie se animaba de lejos. {A} sí"],
	["Medio metro de cancha", "Le alcanzó para meter a {C} entre los cuatro"],
	["Un país sin uñas", "Tiro libre de {A} y a semifinales"],
	["Redonda, como en el potrero", "La pared con Nelly llegó a una final del mundo"],
	["Campeones del mundo", "Del potrero de La Vía a la copa. {A}, en la tapa para siempre"],
]


static func tapa(n: int, apellido: String, club: String, rival: String) -> Array:
	return TAPAS[n].map(func(t: String): return t.format({A = apellido, C = club, R = rival}))


static func de(capitulo: int) -> Array:
	return range(NIVELES.size()).filter(func(i): return NIVELES[i][0] == capitulo)


static func capitulo(n: int) -> Dictionary:
	return CAPITULOS[NIVELES[n][0]]


static func jugadas(n: int) -> int:
	return NIVELES[n][3].size()


## {minutos, favor, contra, visto} o vacío si todavía no son partidos.
static func partido(n: int) -> Dictionary:
	var p: Array = NIVELES[n][6]
	return {} if p.is_empty() else {minutos = p[0], favor = p[1], contra = p[2], visto = p[3]}


static func atributos(n: int) -> Dictionary:
	var v: int = capitulo(n).at
	return {potencia = v, precision = v, efecto = v, pase = v, gambeta = v}


## Copia lista para jugar. La semilla fija hace que el mismo trazo dé siempre lo mismo.
static func situacion(n: int, jugada := 0) -> Dictionary:
	var x: Array = NIVELES[n][3][jugada]
	var s := {tipo = x[0], pelota = Vector3(x[1][0], Vuelo.RADIO, x[1][1]), amigos = [], rivales = [], sale = float(x[4]), dificultad = float(x[5]), arquero = Arquero.nivel(x[5]),
		semilla = 7000 + n * 13 + jugada * 101, leccion = x[6] if x.size() > 6 else []}
	for a in x[2]:
		s.amigos.append(Vector3(a[0], 0, a[1]))
	if absf(s.pelota.x) > 14.0:
		s.centro = true
	if x[3] is int:
		s.rivales = Jugada.barrera(s.pelota, x[3])
	else:
		for r in x[3]:
			s.rivales.append({pos = Vector3(r[0], 0, r[1])})
	if x[0] == "penal":
		s.arquero.adivina = lerpf(0.36, 0.62, x[5])
	if n >= PARTIDOS:
		var dado := RandomNumberGenerator.new()
		dado.seed = s.semilla
		s.fondo = Jugada.fondo(s, dado)
	return s


static func objetivos(n: int) -> Array:
	return [["gol", jugadas(n)], NIVELES[n][4], NIVELES[n][5]]


static func texto(o: Array) -> String:
	match o[0]:
		"gol": return "Hacé el gol" if o[1] < 2 else "Hacé los dos goles"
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
		"volea": return "De volea"
	return ""


## `j`: {resultado, mio, pases, corridas, curva, x, y, palo, volea}
static func cumple(o: Array, j: Dictionary) -> bool:
	if j.resultado != "gol":
		return false
	match o[0]:
		"gol": return true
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
		"volea": return j.volea
	return false


## Resume un remate para evaluar las estrellas.
static func resumen(acc: Dictionary, curva: float, mio: bool, pases: int, corridas: int, volea := false) -> Dictionary:
	var c: PackedVector3Array = acc.camino
	var p := c[clampi(roundi(acc.t_final / Vuelo.PASO), 0, c.size() - 1)]
	return {
		resultado = acc.resultado, mio = mio, pases = pases, corridas = corridas, curva = curva, x = p.x, y = p.y,
		volea = volea, palo = acc.palo >= 0.0 and acc.palo <= acc.t_final,
	}


## `js`: el resumen de cada jugada del nivel. El gol pide que entren todas; lo demás, que alguna lo haya cumplido.
static func evaluar(n: int, js: Array) -> Array:
	var todas: bool = js.size() == jugadas(n) and js.all(func(j): return j.resultado == "gol")
	return objetivos(n).map(func(o): return int(todas and js.any(func(j): return cumple(o, j))))
