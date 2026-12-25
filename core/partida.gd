extends Node
## Estado del juego y todas sus reglas de carrera. Se guarda en el dispositivo.

signal cambio

const RUTA := "user://zurdazo.json"
const VERSION := 1
const ATRIBUTOS := {
	potencia = "Potencia", precision = "Precisión", efecto = "Efecto", pase = "Pase", gambeta = "Gambeta",
}
const FECHAS := 14
## Después de qué fecha de liga se juega cada copa.
const CALENDARIO := {nacional = [2, 5, 9, 13], campeones = [3, 7, 11]}
const PIELES := ["f3cfb0", "dca57d", "b97a50", "8a5433", "5a3520"]
const PELOS := ["17120f", "4a2c1a", "8c5a2b", "d8b15a", "b5432a", "d9d9d9"]

var d := {}
var ruta := RUTA
var guarda := true
var azar := RandomNumberGenerator.new()


func _ready() -> void:
	azar.randomize()
	if not cargar():
		d = nueva()


static func nueva() -> Dictionary:
	return {
		version = VERSION,
		equipos = 2,
		camino = {},
		clubes = Liga.clubes_nuevos(),
		armario = Tienda.DE_ENTRADA.duplicate(),
		usa = {botines = "b_clasico", pelotas = "p_clasica", festejos = "f_brazos"},
		mejoras = [],
		ajustes = {sonido = 0.8, publico = 0.6, calidad = -1, repeticiones = true},
		record_practica = 0,
		carrera = {},
	}


# --- Guardado ---

func guardar() -> void:
	if guarda:
		var f := FileAccess.open(ruta, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(d))
	cambio.emit()


func cargar() -> bool:
	if not FileAccess.file_exists(ruta):
		return false
	return leer_texto(FileAccess.get_file_as_string(ruta))


func leer_texto(texto: String) -> bool:
	var json := JSON.new()
	if json.parse(texto) != OK:
		return false
	var dato = _enteros(json.data)
	if not _valida(dato):
		return false
	if dato.get("equipos", 1) < 2:
		Liga.actualizar(dato.clubes)
		dato.equipos = 2
	var base := nueva()
	for k in base:
		if not dato.has(k):
			dato[k] = base[k]
	for k in base.ajustes:
		if not dato.ajustes.has(k):
			dato.ajustes[k] = base.ajustes[k]
	d = dato
	return true


## JSON convierte todo en decimales; acá vuelven a ser enteros.
static func _enteros(v: Variant) -> Variant:
	if v is float and v == floorf(v) and absf(v) < 1e15:
		return int(v)
	if v is Array:
		return v.map(_enteros)
	if v is Dictionary:
		var out := {}
		for k in v:
			out[k] = _enteros(v[k])
		return out
	return v


static func _valida(v: Variant) -> bool:
	if not v is Dictionary or v.get("version") != VERSION:
		return false
	if not v.get("clubes") is Array or v.clubes.size() != Liga.CLUBES.size():
		return false
	for c in v.clubes:
		if not c is Dictionary or not c.has_all(["nombre", "sigla", "c1", "c2", "dibujo", "fuerza"]):
			return false
	if not v.get("usa") is Dictionary or not v.usa.has_all(["botines", "pelotas", "festejos"]):
		return false
	for k in v.usa.values():
		if not Tienda.COSAS.has(k):
			return false
	if not v.get("armario") is Array or not v.get("mejoras") is Array or not v.get("ajustes") is Dictionary:
		return false
	if not v.get("camino", {}) is Dictionary:
		return false
	for e in v.get("camino", {}).values():
		if not e is Array or e.size() != 3 or not e.all(func(x): return x is int):
			return false
	var c = v.get("carrera")
	return c is Dictionary and (c.is_empty() or c.has_all(["jugador", "club", "divisiones", "fixture", "fecha", "partidos", "copas", "stats", "historia"]))


func codigo() -> String:
	return Marshalls.raw_to_base64(JSON.stringify(d).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))


func usar_codigo(texto: String) -> bool:
	var limpio := texto.strip_edges().replace("\n", "").replace(" ", "")
	if limpio.length() < 40 or limpio.length() % 4 or not RegEx.create_from_string("^[A-Za-z0-9+/]+=*$").search(limpio):
		return false
	var crudo := Marshalls.base64_to_raw(limpio)
	if crudo.size() < 20 or crudo[0] != 0x1f or crudo[1] != 0x8b:
		return false
	var bytes := crudo.decompress_dynamic(4 << 20, FileAccess.COMPRESSION_GZIP)
	if bytes.is_empty() or not leer_texto(bytes.get_string_from_utf8()):
		return false
	guardar()
	return true


func borrar_todo() -> void:
	d = nueva()
	guardar()


# --- Tienda ---

func tiene(id: String) -> bool:
	return id in d.armario


func conseguir(id: String) -> void:
	if not Tienda.COSAS.has(id) or tiene(id):
		return
	d.armario.append(id)
	usar(id)


func usar(id: String) -> void:
	if not tiene(id):
		return
	var rubro: String = Tienda.COSAS[id].rubro
	if rubro == "mejoras":
		if id in d.mejoras:
			d.mejoras.erase(id)
		else:
			d.mejoras.append(id)
	else:
		d.usa[rubro] = id
	guardar()


func en_uso(id: String) -> bool:
	return id in d.mejoras or id in d.usa.values()


func mejora(id: String) -> bool:
	return id in d.mejoras


# --- El Camino ---

## Estrellas de un nivel: [0 o 1, 0 o 1, 0 o 1].
func estrellas(n: int) -> Array:
	return d.camino.get(str(n), [0, 0, 0])


func anotar_estrellas(n: int, nuevas: Array) -> void:
	var v := estrellas(n).duplicate()
	for i in 3:
		v[i] = maxi(v[i], nuevas[i])
	if v.max() > 0:
		d.camino[str(n)] = v
		guardar()


func nivel_abierto(n: int) -> bool:
	return n == 0 or estrellas(n - 1)[0] > 0 or estrellas(n)[0] > 0


func total_estrellas() -> int:
	var t := 0
	for v in d.camino.values():
		t += v[0] + v[1] + v[2]
	return t


# --- Carrera ---

var c: Dictionary:
	get:
		return d.carrera


func hay_carrera() -> bool:
	return not d.carrera.is_empty()


func atributos() -> Dictionary:
	var out := {potencia = 40, precision = 40, efecto = 40, pase = 40, gambeta = 40}
	if hay_carrera():
		out = c.jugador.at.duplicate()
	var da: Dictionary = Tienda.COSAS[d.usa.botines].get("da", {})
	for k in da:
		out[k] = mini(99, out[k] + da[k])
	return out


func empezar(jugador: Dictionary, club: int) -> void:
	var divs := []
	for i in 4:
		divs.append(range(i * 8, i * 8 + 8))
	jugador.at = {potencia = 32, precision = 32, efecto = 32, pase = 32, gambeta = 32}
	jugador.edad = 17
	jugador.nivel = 1
	jugador.xp = 0
	jugador.puntos = 4
	jugador.fama = 0
	d.carrera = {
		jugador = jugador, club = club, temporada = 1, divisiones = divs, campeones = false,
		stats = _stats(), total = _stats(), historia = [], trofeos = [],
		fixture = [], fecha = 0, partidos = [], copas = {}, cierre = {},
	}
	_armar_temporada()
	guardar()


static func _stats() -> Dictionary:
	return {pj = 0, goles = 0, asist = 0, ganados = 0, empatados = 0, perdidos = 0}


func _armar_temporada() -> void:
	var ids: Array = c.divisiones[division()].duplicate()
	_mezclar(ids)
	c.fixture = Liga.fixture(ids)
	c.fecha = 0
	c.partidos = []
	c.stats = _stats()
	c.cierre = {}
	c.copas = {nacional = _copa(_cruces_nacional())}
	if c.campeones:
		var quienes := range(32, 39)
		quienes.append(c.club)
		_mezclar(quienes)
		c.copas.campeones = _copa(quienes)


static func _copa(quienes: Array) -> Dictionary:
	return {vivos = quienes, ronda = 0, rondas = [], campeon = -1}


func _cruces_nacional() -> Array:
	var quienes: Array = c.divisiones[0].duplicate()
	for i in 4:
		quienes.append(c.divisiones[1][i])
	for i in 2:
		quienes.append(c.divisiones[2][i])
		quienes.append(c.divisiones[3][i])
	if not c.club in quienes:
		quienes[-1] = c.club
	_mezclar(quienes)
	return quienes


func _mezclar(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := azar.randi_range(0, i)
		var x = a[i]
		a[i] = a[j]
		a[j] = x


func division() -> int:
	for i in 4:
		if c.club in c.divisiones[i]:
			return i
	return 3


func club(id := -1) -> Dictionary:
	return d.clubes[c.club if id < 0 else id]


## Sirve antes de tener carrera.
func club_libre(id: int) -> Dictionary:
	return d.clubes[id]


func tabla(div := -1) -> Array:
	return Liga.tabla(c.divisiones[division() if div < 0 else div], c.partidos if div < 0 or div == division() else [])


func posicion() -> int:
	var t := tabla()
	for i in t.size():
		if t[i].id == c.club:
			return i + 1
	return 0


## Próximo partido, o {} si terminó la temporada.
func proximo() -> Dictionary:
	if not hay_carrera():
		return {}
	for k: String in ["nacional", "campeones"]:
		if not c.copas.has(k):
			continue
		var copa: Dictionary = c.copas[k]
		if copa.campeon < 0 and c.club in copa.vivos and copa.ronda < CALENDARIO[k].size() and c.fecha > CALENDARIO[k][copa.ronda]:
			var i: int = copa.vivos.find(c.club)
			var rival: int = copa.vivos[i ^ 1]
			return {tipo = k, titulo = Liga.COPAS[k], ronda = Liga.RONDAS[copa.vivos.size()], rival = rival, local = i % 2 == 0, final = copa.vivos.size() == 2}
	if c.fecha < c.fixture.size():
		for par in c.fixture[c.fecha]:
			if c.club in par:
				var local: bool = par[0] == c.club
				return {tipo = "liga", titulo = Liga.DIVISIONES[division()], ronda = "Fecha %d de %d" % [c.fecha + 1, FECHAS], rival = par[1] if local else par[0], local = local, final = false}
	return {}


func dificultad(rival: int) -> float:
	return clampf((d.clubes[rival].fuerza - 28) / 66.0, 0.04, 0.96)


func chances() -> int:
	return 6 if mejora("m_pulmon") else 5


## Probabilidad de gol rival y de un compañero en cada tramo del partido.
func suerte(rival: int, local: bool) -> Dictionary:
	var dif: float = d.clubes[rival].fuerza - club().fuerza - (3 if local else 0)
	var ellos := clampf(0.34 + dif / 110.0, 0.15, 0.6)
	var nosotros := clampf(0.08 - dif / 260.0, 0.02, 0.2)
	if mejora("m_muralla"):
		ellos *= 0.6
	if mejora("m_capitan"):
		nosotros += 0.09
	return {ellos = ellos, nosotros = nosotros}


## Cierra el partido. `r`: {favor, contra, goles, asist, penales (0 nada, 1 ganó, -1 perdió)}
func terminar(r: Dictionary) -> Dictionary:
	var p := proximo()
	var gano: bool = r.favor > r.contra or r.get("penales", 0) > 0
	var empato: bool = r.favor == r.contra and r.get("penales", 0) == 0
	for s: Dictionary in [c.stats, c.total]:
		s.pj += 1
		s.goles += r.goles
		s.asist += r.asist
		s.ganados += int(gano)
		s.empatados += int(empato)
		s.perdidos += int(not gano and not empato)
	var xp: int = 30 + r.goles * 45 + r.asist * 25 + (50 if gano else (20 if empato else 0))
	if p.final and gano:
		xp += 150
	if mejora("m_maestro"):
		xp *= 2
	var fama: int = r.goles * 2 + r.asist + (3 if gano else 0) + (25 if p.final and gano else 0)
	c.jugador.fama += fama
	var subio := sumar_xp(xp)
	var trofeo := ""
	if p.tipo == "liga":
		_jugar_fecha(p, r)
	else:
		trofeo = _jugar_copa(p, gano)
	if proximo().is_empty():
		var t := _cerrar_temporada()
		if t != "":
			trofeo = t if trofeo == "" else trofeo + " y " + t
	guardar()
	return {xp = xp, subio = subio, fama = fama, trofeo = trofeo, gano = gano, empato = empato}


func sumar_xp(n: int) -> int:
	var j: Dictionary = c.jugador
	j.xp += n
	var subio := 0
	while j.xp >= falta_xp(j.nivel):
		j.xp -= falta_xp(j.nivel)
		j.nivel += 1
		j.puntos += 3
		subio += 1
	return subio


static func falta_xp(nivel: int) -> int:
	return 150 + nivel * 30


func subir(atributo: String) -> bool:
	var j: Dictionary = c.jugador
	if j.puntos < 1 or j.at[atributo] >= 99:
		return false
	j.puntos -= 1
	j.at[atributo] = mini(99, j.at[atributo] + 2)
	guardar()
	return true


func _jugar_fecha(p: Dictionary, r: Dictionary) -> void:
	for par in c.fixture[c.fecha]:
		if c.club in par:
			c.partidos.append([par[0], par[1], r.favor if p.local else r.contra, r.contra if p.local else r.favor])
		else:
			var a: float = d.clubes[par[0]].fuerza
			var b: float = d.clubes[par[1]].fuerza
			c.partidos.append([par[0], par[1], Liga.goles(a, b, true, azar), Liga.goles(b, a, false, azar)])
	c.fecha += 1
	_copas_sin_vos()


## Las copas donde ya no estás siguen solas.
func _copas_sin_vos() -> void:
	for k: String in c.copas:
		var copa: Dictionary = c.copas[k]
		while copa.campeon < 0 and not c.club in copa.vivos and copa.ronda < CALENDARIO[k].size() and c.fecha > CALENDARIO[k][copa.ronda]:
			_ronda(copa, -1, false)


func _jugar_copa(p: Dictionary, gano: bool) -> String:
	var copa: Dictionary = c.copas[p.tipo]
	_ronda(copa, c.club, gano)
	if copa.campeon == c.club:
		_trofeo(p.titulo)
		return p.titulo
	_copas_sin_vos()
	return ""


func _ronda(copa: Dictionary, mio: int, gano: bool) -> void:
	var siguen := []
	var cruces := []
	for i in range(0, copa.vivos.size(), 2):
		var a: int = copa.vivos[i]
		var b: int = copa.vivos[i + 1]
		var pasa: int
		if mio >= 0 and mio in [a, b]:
			pasa = mio if gano else (b if a == mio else a)
		else:
			var ventaja: float = 0.5 + (d.clubes[a].fuerza - d.clubes[b].fuerza) / 70.0
			pasa = a if azar.randf() < clampf(ventaja, 0.1, 0.9) else b
		siguen.append(pasa)
		cruces.append([a, b, pasa])
	copa.rondas.append(cruces)
	copa.vivos = siguen
	copa.ronda += 1
	if siguen.size() == 1:
		copa.campeon = siguen[0]


func _trofeo(nombre: String) -> void:
	c.trofeos.append({nombre = nombre, temporada = c.temporada, club = club().nombre})
	c.jugador.fama += 15


func _cerrar_temporada() -> String:
	var div := division()
	var pos := posicion()
	var t := tabla()
	var trofeo := ""
	if pos == 1:
		trofeo = Liga.DIVISIONES[div]
		_trofeo(trofeo)
	c.historia.append({
		temporada = c.temporada, club = club().nombre, division = Liga.DIVISIONES[div], puesto = pos,
		goles = c.stats.goles, asist = c.stats.asist, pj = c.stats.pj,
	})
	var pasa := "sigue"
	if pos <= 2 and div > 0:
		pasa = "sube"
	elif pos >= 7 and div < 3:
		pasa = "baja"
	c.campeones = div == 0 and pos <= 2
	# Ascensos y descensos de las cuatro divisiones.
	var orden := []
	for i in 4:
		if i == div:
			orden.append(t.map(func(f): return f.id))
		else:
			var ids: Array = c.divisiones[i].duplicate()
			var suerte_ := {}
			for id in ids:
				suerte_[id] = d.clubes[id].fuerza + azar.randfn(0, 6)
			ids.sort_custom(func(a, b): return suerte_[a] > suerte_[b])
			orden.append(ids)
	for i in 3:
		var bajan: Array = orden[i].slice(6 if i == 0 else 8, 8 if i == 0 else 10)
		var suben: Array = orden[i + 1].slice(0, 2)
		# orden[i] ya recibió a los que bajaron de arriba, al final de la lista.
		if i > 0:
			bajan = orden[i].slice(orden[i].size() - 4, orden[i].size() - 2)
		for id in bajan:
			orden[i].erase(id)
		for id in suben:
			orden[i + 1].erase(id)
		orden[i].append_array(suben)
		orden[i + 1].append_array(bajan)
	c.divisiones = orden
	# La fuerza se acomoda a la división donde queda cada uno.
	for i in 4:
		var rango: Array = Liga.FUERZAS[i]
		for id in orden[i]:
			var f: float = d.clubes[id].fuerza
			var meta := clampf(f + azar.randf_range(-2, 2), rango[0] - 2, rango[1] + 2)
			d.clubes[id].fuerza = roundi(lerpf(f, meta, 0.7))
	c.cierre = {puesto = pos, division = div, pasa = pasa, ofertas = _ofertas()}
	return trofeo


func _division_de(id: int) -> int:
	for i in 4:
		if id in c.divisiones[i]:
			return i
	return 0


func _ofertas() -> Array:
	var techo: float = 38.0 + c.jugador.fama * 0.12 + c.jugador.nivel * 0.9
	var mio: int = club().fuerza
	var opciones := range(32).filter(func(id):
		var f: int = d.clubes[id].fuerza
		return id != c.club and f <= techo and f > mio and _division_de(id) in [division(), division() - 1])
	opciones.sort_custom(func(a, b): return d.clubes[a].fuerza > d.clubes[b].fuerza)
	opciones = opciones.slice(0, 6)
	_mezclar(opciones)
	return opciones.slice(0, 3)


func seguir(club_nuevo: int) -> void:
	c.club = club_nuevo
	if division() != 0:
		c.campeones = false
	c.temporada += 1
	c.jugador.edad += 1
	_armar_temporada()
	guardar()
