extends Node
## Estado del juego y todas sus reglas de carrera. Se guarda en el dispositivo.

signal cambio

const RUTA := "user://zurdazo.json"
const VERSION := 2
const ATRIBUTOS := {
	potencia = "Potencia", precision = "Precisión", efecto = "Efecto", pase = "Pase", gambeta = "Gambeta",
}
const ZONA_DESDE := 21 ## con esta cantidad de clubes la liga se parte en dos zonas y termina en liguilla
const DE_CLUB := ["nombre", "sigla", "c1", "c2", "dibujo"]
const DE_ESCUDO := ["simbolo", "marco"]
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
		camino = {},
		heroe = {}, ## tu jugador en El Camino: aspecto, país, clubes y lo que ya pasó en la historia
		clubes = Equipos.todos(),
		armario = Tienda.DE_ENTRADA.duplicate(),
		usa = {botines = "b_clasico", pelotas = "p_clasica", festejos = "f_brazos"},
		mejoras = [],
		ajustes = {sonido = 0.8, publico = 0.8, musica = 0.7, calidad = -1, repeticiones = true, atajar = false, relata = true, relator = 0.9},
		record_practica = 0,
		record_arquero = 0,
		carrera = {},
	}


# --- Guardado ---

func guardar() -> void:
	if guarda:
		var f := FileAccess.open(ruta, FileAccess.WRITE)
		if f:
			f.store_string(_texto())
	cambio.emit()


## Lo que se guarda: todo menos los equipos que están igual que en el catálogo.
func _texto() -> String:
	var out := d.duplicate()
	out.erase("clubes")
	out.cambios = {}
	for i in d.clubes.size():
		var a: Dictionary = d.clubes[i]
		var b := Equipos.original(i)
		var x := {}
		if (DE_CLUB + DE_ESCUDO + Liga.EXTRAS).any(func(k): return a.get(k) != b.get(k)):
			for k in DE_CLUB + DE_ESCUDO + Liga.EXTRAS:
				if a.has(k):
					x[k] = a[k]
		if a.fuerza != b.fuerza:
			x.fuerza = a.fuerza
		if not x.is_empty():
			out.cambios[str(i)] = x
	return JSON.stringify(out)


static func _con_cambios(cambios: Dictionary) -> Array:
	var out := Equipos.todos()
	for k: String in cambios:
		var i := int(k)
		if i >= 0 and i < out.size():
			if cambios[k].has("c1"):
				pintar(out[i], cambios[k])
			out[i].fuerza = cambios[k].get("fuerza", out[i].fuerza)
	return out


static func pintar(club: Dictionary, con: Dictionary) -> void:
	for k in Liga.EXTRAS:
		club.erase(k)
	for k in DE_CLUB + DE_ESCUDO + Liga.EXTRAS:
		if con.has(k):
			club[k] = con[k]


func cargar() -> bool:
	if not FileAccess.file_exists(ruta):
		return false
	return leer_texto(FileAccess.get_file_as_string(ruta))


## Una partida de cuando había 39 clubes: conserva jugador, trofeos, armario y clubes editados; la temporada en curso vuelve a empezar.
func _desde_v1(v: Dictionary) -> Variant:
	if not v.get("clubes") is Array or v.clubes.size() != Viejos.CLUBES.size() or not v.get("carrera") is Dictionary:
		return null
	var out := nueva()
	for k in ["camino", "armario", "usa", "mejoras", "ajustes", "record_practica", "record_arquero"]:
		if v.has(k):
			out[k] = v[k]
	var lugar := []
	for i in Viejos.CLUBES.size():
		var fila: Array = Viejos.CLUBES[i]
		var id := Equipos.buscar(fila[0])
		lugar.append(id)
		var c1: Dictionary = v.clubes[i]
		if not c1 is Dictionary or not c1.has_all(DE_CLUB):
			return null
		var datos := [c1.nombre, c1.sigla, c1.c1, c1.c2, c1.dibujo]
		if datos != fila.slice(0, 5) and datos != Viejos.INVENTADOS[i]:
			pintar(out.clubes[id], c1)
	var vieja: Dictionary = v.carrera
	if vieja.is_empty():
		return out
	if not vieja.has_all(["jugador", "club", "divisiones", "total", "historia", "trofeos", "temporada"]):
		return null
	var antes := d
	d = out
	var mio: int = lugar[vieja.club]
	var div := 3
	for i in 4:
		if vieja.club in vieja.divisiones[i]:
			div = i
	vieja.jugador.pais = "Argentina"
	d.carrera = _carrera_nueva(vieja.jugador, mio)
	c.merge({total = vieja.total, historia = vieja.historia, trofeos = vieja.trofeos, temporada = vieja.temporada}, true)
	if vieja.get("cierre", {}).size():
		c.temporada += 1
		c.jugador.edad += 1
	# El club sigue en la categoría a la que había llegado.
	var destino: String = ["arg1", "arg2", "arg3", "arg3"][div]
	var donde := liga(mio).id as String
	if donde != destino:
		var cambia: int = c.ligas[destino][-1]
		c.ligas[destino][-1] = mio
		c.ligas[donde][c.ligas[donde].find(mio)] = cambia
		var f: int = d.clubes[mio].fuerza
		d.clubes[mio].fuerza = d.clubes[cambia].fuerza
		d.clubes[cambia].fuerza = f
	_armar_temporada()
	out = d
	d = antes
	return out


func leer_texto(texto: String) -> bool:
	var json := JSON.new()
	if json.parse(texto) != OK:
		return false
	var dato = _enteros(json.data)
	if dato is Dictionary and dato.get("version") == 1:
		dato = _desde_v1(dato)
	elif dato is Dictionary and dato.get("cambios") is Dictionary:
		dato.clubes = _con_cambios(dato.cambios)
		dato.erase("cambios")
	if not _valida(dato):
		return false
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
	if not v.get("clubes") is Array or v.clubes.size() != Equipos.cuantos():
		return false
	for c in v.clubes:
		if not c is Dictionary or not c.has_all(["nombre", "sigla", "c1", "c2", "dibujo", "fuerza"]):
			return false
	if not v.get("usa") is Dictionary or not v.usa.has_all(["botines", "pelotas", "festejos"]):
		return false
	if v.has("heroe") and not _heroe_sano(v.heroe):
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
	return c is Dictionary and (c.is_empty() or c.has_all(["jugador", "club", "ligas", "zonas", "fixture", "fecha", "partidos", "copas", "stats", "historia", "cierre"]))


static func _heroe_sano(x: Variant) -> bool:
	if not x is Dictionary:
		return false
	for k in ["clubes", "ofertas"]:
		if not x.get(k, []) is Array or x.get(k, []).any(func(id): return not id is int or id < 0 or id >= Equipos.cuantos()):
			return false
	return x.is_empty() or (x.has_all(["nombre", "pais"]) and x.nombre is String and x.pais is String)


func codigo() -> String:
	return Marshalls.raw_to_base64(_texto().to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))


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
	for i in 2:
		if FileAccess.file_exists("user://firma%d.jpg" % i):
			DirAccess.remove_absolute("user://firma%d.jpg" % i)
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


## El primer nivel abierto sin gol (o el último, si ya están todos).
func siguiente_nivel() -> int:
	for n in Camino.NIVELES.size():
		if estrellas(n)[0] == 0:
			return n
	return Camino.NIVELES.size() - 1


var h: Dictionary:
	get:
		return d.heroe


func hay_heroe() -> bool:
	return not d.heroe.is_empty()


## Tu jugador, para la ropa de los menús: el de la carrera o el de El Camino.
func yo() -> Dictionary:
	if hay_carrera():
		return c.jugador
	return h if hay_heroe() else {peinado = "jopo"}


## El club de un capítulo, o {} si la historia todavía no llegó.
func camino_capitulo(k: int) -> Dictionary:
	var faltan: int = [0, 1, 1, 2, 0][k] - h.get("clubes", []).size()
	return {} if faltan > 0 else camino_club([0, Camino.PARTIDOS, Camino.PARTIDOS, Camino.SALTO, Camino.SELECCION][k])


func empezar_camino(jugador: Dictionary) -> void:
	var x := {clubes = [], ofertas = [], suerte = randi() % 1000000}
	for k in ["nombre", "numero", "piel", "pelo", "peinado", "cara", "barba", "pais"]:
		if jugador.has(k):
			x[k] = jugador[k]
	d.heroe = x
	guardar()


## Lo que tiene que pasar en la historia antes de seguir: "heroe", "ofertas", "firma", "salto", "selección" o "" si no falta nada.
func falta_en_camino() -> String:
	if not hay_heroe():
		return "heroe"
	var va := siguiente_nivel()
	if h.clubes.is_empty() and va >= Camino.EN_EL_CLUB:
		return "ofertas"
	if not h.has("firmado") and va >= Camino.PARTIDOS:
		return "firma"
	if h.clubes.size() == 1 and va >= Camino.SALTO:
		return "salto"
	if not h.has("citado") and va >= Camino.SELECCION:
		return "selección"
	return ""


func _nacion() -> int:
	for id: int in Equipos.de_liga("sel"):
		if Equipos.original(id).nombre == h.get("pais", "Argentina"):
			return id
	return Equipos.de_liga("sel")[0]


## Con qué club jugás un nivel; -1 si es en el potrero.
func _club_de_nivel(n: int) -> int:
	if n >= Camino.SELECCION:
		return _nacion()
	var suyos: Array = h.get("clubes", [])
	if n < Camino.EN_EL_CLUB or suyos.is_empty():
		return -1
	return suyos[-1] if n >= Camino.SALTO else suyos[0]


func camino_club(n: int) -> Dictionary:
	var id := _club_de_nivel(n)
	return Camino.POTRERO if id < 0 else club_libre(id)


## Los rivales salen de la liga de tu club, siempre los mismos y cada vez más bravos dentro del capítulo.
func camino_rival(n: int) -> Dictionary:
	var id := _club_de_nivel(n)
	if n < Camino.PARTIDOS or id < 0:
		return Camino.PECHERAS if id >= 0 else Camino.ESQUINA
	var otros: Array = Equipos.de_liga(Equipos.original(id).liga)
	otros.erase(id)
	otros.sort_custom(func(a, b): return Equipos.original(a).fuerza < Equipos.original(b).fuerza)
	var i := Camino.de(Camino.NIVELES[n][0]).find(n)
	var tramo := otros.size() / 6.0
	var dado := RandomNumberGenerator.new()
	dado.seed = hash([id, n])
	# En la final del mundo, la más fuerte de todas.
	var cual := otros.size() - 1 if n == Camino.NIVELES.size() - 1 else mini(otros.size() - 2, int(tramo * (i + dado.randf())))
	return club_libre(otros[cual])


func camino_local(n: int) -> bool:
	return n < Camino.PARTIDOS or n % 3 != 1


func camino_sede(n: int) -> Dictionary:
	return camino_club(n) if camino_local(n) else camino_rival(n)


## Otros cuatro clubes, sin repetir los que se están viendo.
func otras_ofertas() -> void:
	var antes: Array = h.ofertas
	for i in 12:
		h.suerte = randi() % 1000000
		h.ofertas = []
		if not camino_ofertas().any(func(x): return x in antes):
			return


## Cuatro clubes que te quieren: cada jugador tiene los suyos. En el salto, de los grandes.
func camino_ofertas() -> Array:
	var salto: bool = h.clubes.size() > 0
	var guardadas: Array = h.ofertas
	if guardadas.size() == 4 and h.get("ofertas_de", "") == ("salto" if salto else "prueba"):
		return guardadas
	var dado := RandomNumberGenerator.new()
	dado.seed = hash([h.get("suerte", 0), h.nombre, h.pais, h.get("cara", 0), salto])
	var brillo := 0.0
	for n in (Camino.EN_EL_CLUB if not salto else Camino.SALTO):
		brillo += estrellas(n).reduce(func(a, b): return a + b) / 3.0 / (Camino.EN_EL_CLUB if not salto else Camino.SALTO)
	var paises: Array = Equipos.paises().duplicate()
	var out := []
	if salto:
		var grandes := []
		for l: Dictionary in Equipos.LIGAS:
			if l.id != "sel" and l.nivel == 0:
				grandes.append_array(Equipos.de_liga(l.id))
		grandes.erase(h.clubes[0])
		grandes.sort_custom(func(a, b): return Equipos.original(a).fuerza > Equipos.original(b).fuerza)
		grandes = grandes.slice(0, 34 - int(brillo * 14.0))
		var vistas := {}
		while out.size() < 4 and grandes.size():
			var id: int = grandes.pop_at(dado.randi() % grandes.size())
			if not vistas.has(Equipos.original(id).liga):
				vistas[Equipos.original(id).liga] = true
				out.append(id)
	else:
		if h.pais in paises:
			out = ofertas_de_prueba(h.pais, 0.35 + 0.4 * brillo, dado).slice(0, 2)
			paises.erase(h.pais)
		while out.size() < 4:
			out.append(ofertas_de_prueba(paises.pop_at(dado.randi() % paises.size()), 0.35 + 0.4 * brillo, dado)[1])
	h.ofertas = out
	h.ofertas_de = "salto" if salto else "prueba"
	guardar()
	return out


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


## Tres ofertas según la prueba (`nota` de 0 a 1), de la más grande a la más chica.
## Con cero puntos te quieren los más humildes del país; con una prueba perfecta, equipos de arriba, nunca los mejores.
static func ofertas_de_prueba(pais: String, nota: float, dado: RandomNumberGenerator) -> Array:
	var ids := []
	var ligas := Equipos.ligas_de(pais)
	for l: Dictionary in ligas:
		ids.append_array(Equipos.de_liga(l.id))
	ids.sort_custom(func(a, b): return Equipos.original(a).fuerza < Equipos.original(b).fuerza)
	var techo := 0.8 if ligas.size() > 1 else 0.6
	var ancho := maxi(5, ids.size() / 9)
	var desde := roundi(clampf(nota, 0.0, 1.0) * (ids.size() * techo - ancho))
	var cerca := ids.slice(desde, desde + ancho)
	var out := []
	while out.size() < 3:
		out.append(cerca.pop_at(dado.randi() % cerca.size()))
	out.sort_custom(func(a, b): return Equipos.original(a).fuerza > Equipos.original(b).fuerza)
	return out


func empezar(jugador: Dictionary, club: int) -> void:
	jugador.at = {potencia = 32, precision = 32, efecto = 32, pase = 32, gambeta = 32}
	jugador.edad = 17
	jugador.nivel = 1
	jugador.xp = 0
	jugador.puntos = 4
	jugador.fama = 0
	if not jugador.has("pais"):
		jugador.pais = "Argentina"
	# Las fuerzas vuelven a las del catálogo; los clubes editados quedan editados.
	for i in d.clubes.size():
		d.clubes[i].fuerza = Equipos.original(i).fuerza
	d.carrera = _carrera_nueva(jugador, club)
	_armar_temporada()
	guardar()


static func _carrera_nueva(jugador: Dictionary, club: int) -> Dictionary:
	var ligas := {}
	for l: Dictionary in Equipos.LIGAS:
		if l.id != "sel":
			ligas[l.id] = Equipos.de_liga(l.id)
	return {
		jugador = jugador, club = club, temporada = 1, ligas = ligas, zonas = [], continental = false,
		stats = _stats(), total = _stats(), historia = [], trofeos = [],
		fixture = [], fecha = 0, partidos = [], copas = {}, cierre = {},
	}


static func _stats() -> Dictionary:
	return {pj = 0, goles = 0, asist = 0, ganados = 0, empatados = 0, perdidos = 0}


func _armar_temporada() -> void:
	var l := liga()
	var ids: Array = c.ligas[l.id].duplicate()
	_mezclar(ids)
	c.zonas = [ids]
	if ids.size() >= ZONA_DESDE:
		# Dos zonas parejas: se reparten de a dos por fuerza.
		ids.sort_custom(func(a, b): return d.clubes[a].fuerza > d.clubes[b].fuerza)
		var a := []
		var b := []
		for i in ids.size():
			(a if (i % 4) in [0, 3] else b).append(ids[i])
		if a.size() != b.size():
			var de := a if a.size() > b.size() else b
			(b if a.size() > b.size() else a).append(de.pop_back())
		for z in [a, b]:
			_mezclar(z)
		c.zonas = [a, b]
	c.fixture = Liga.fixture(c.zonas[0])
	if c.zonas.size() == 2:
		var otra := Liga.fixture(c.zonas[1])
		for i in c.fixture.size():
			c.fixture[i].append_array(otra[i])
	c.fecha = 0
	c.partidos = []
	c.stats = _stats()
	c.cierre = {}
	c.copas = {nacional = _copa(_cruces_nacional(), [0.15, 0.4, 0.65, 0.9])}
	if c.continental:
		c.copas.continental = _copa(_cruces_continental(), [0.25, 0.5, 0.75, 1.0])
	_saltar_libres()


## `cuando`: después de qué parte de la liga se juega cada ronda.
func _copa(quienes: Array, cuando: Array, mio := -1) -> Dictionary:
	_mezclar(quienes)
	return {vivos = quienes, ronda = 0, rondas = [], campeon = -1, mio = c.club if mio == -1 else mio, cuando = cuando.map(func(x): return ceili(x * c.fixture.size()))}


func _cruces_nacional() -> Array:
	var ligas := Equipos.ligas_de(liga().pais)
	var quienes: Array = c.ligas[ligas[0].id].duplicate()
	quienes.sort_custom(func(a, b): return d.clubes[a].fuerza > d.clubes[b].fuerza)
	if ligas.size() > 1:
		quienes = quienes.slice(0, 10) + c.ligas[ligas[1].id].slice(0, 4) + c.ligas[ligas[2].id].slice(0, 2)
	# Ligas chicas: completan los que no son de Primera con los del país vecino de la lista.
	elif quienes.size() < 16:
		quienes.append_array(_vecinos(quienes, 16 - quienes.size()))
	quienes = quienes.slice(0, 16)
	if not c.club in quienes:
		quienes[-1] = c.club
	return quienes


## Clubes de otros países con una fuerza parecida a los más débiles de `ya`.
func _vecinos(ya: Array, n: int) -> Array:
	var f: float = d.clubes[ya[-1]].fuerza
	var zona: String = liga().zona
	var otros := []
	for l: Dictionary in Equipos.LIGAS:
		if l.zona == zona and l.pais != liga().pais:
			otros.append_array(c.ligas[l.id])
	otros.sort_custom(func(a, b): return absf(d.clubes[a].fuerza - f) < absf(d.clubes[b].fuerza - f))
	return otros.slice(0, n)


## Los mejores del continente, hasta tres por país.
func _cruces_continental() -> Array:
	var europa: bool = liga().zona == "europa"
	var todos := []
	for l: Dictionary in Equipos.LIGAS:
		if l.nivel == 0 and l.id != "sel" and (l.zona == "europa") == europa:
			var ids: Array = c.ligas[l.id].duplicate()
			ids.sort_custom(func(a, b): return d.clubes[a].fuerza > d.clubes[b].fuerza)
			todos.append_array(ids.slice(0, 3))
	todos.erase(c.club)
	var suerte_ := {}
	for id in todos:
		suerte_[id] = d.clubes[id].fuerza + azar.randfn(0, 4)
	todos.sort_custom(func(a, b): return suerte_[a] > suerte_[b])
	return todos.slice(0, 15) + [c.club]


func seleccion() -> int:
	var i: int = Equipos.de_liga("sel").filter(func(id): return Equipos.original(id).nombre == c.jugador.get("pais", "Argentina")).front()
	return i


## La selección llama cuando el juego y la fama alcanzan; a las más fuertes cuesta más llegar.
func convocado() -> bool:
	var v := 0.0
	for k in c.jugador.at:
		v += c.jugador.at[k] / 5.0
	return v + c.jugador.fama / 10.0 >= d.clubes[seleccion()].fuerza - 35.0


func _cruces_mundial() -> Array:
	var mia := seleccion()
	var todas := Equipos.de_liga("sel")
	todas.erase(mia)
	var suerte_ := {}
	for id in todas:
		suerte_[id] = d.clubes[id].fuerza + azar.randfn(0, 6)
	todas.sort_custom(func(a, b): return suerte_[a] > suerte_[b])
	return todas.slice(0, 15) + [mia]


func _mezclar(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := azar.randi_range(0, i)
		var x = a[i]
		a[i] = a[j]
		a[j] = x


## Liga donde está hoy un club (el tuyo si no se dice cuál).
func liga(id := -1) -> Dictionary:
	if id < 0:
		id = c.club
	for k: String in c.ligas:
		if id in c.ligas[k]:
			return Equipos.liga(k)
	return Equipos.liga("sel")


func division() -> int:
	return liga().nivel


func zona(id := -1) -> int:
	return 1 if c.zonas.size() > 1 and (c.club if id < 0 else id) in c.zonas[1] else 0


func club(id := -1) -> Dictionary:
	return d.clubes[c.club if id < 0 else id]


## Sirve antes de tener carrera.
func club_libre(id: int) -> Dictionary:
	return d.clubes[id]


func tabla(cual := -1) -> Array:
	return Liga.tabla(c.zonas[zona() if cual < 0 else cual], c.partidos)


## Los clubes de tu liga de mejor a peor, juntando las zonas.
func orden_general() -> Array:
	var filas := []
	for z in c.zonas.size():
		var t := tabla(z)
		for i in t.size():
			filas.append([i, -t[i].pts, -(t[i].gf - t[i].gc), t[i].id])
	filas.sort()
	return filas.map(func(f): return f[3])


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
	for k: String in c.copas:
		var copa: Dictionary = c.copas[k]
		if copa.campeon < 0 and copa.mio in copa.vivos and c.fecha >= copa.cuando[copa.ronda]:
			var i: int = copa.vivos.find(copa.mio)
			return {tipo = k, titulo = Liga.COPAS[k], ronda = Liga.RONDAS[copa.vivos.size()], rival = copa.vivos[i ^ 1], mio = copa.mio, local = i % 2 == 0, final = copa.vivos.size() == 2}
	if c.fecha < c.fixture.size():
		for par in c.fixture[c.fecha]:
			if c.club in par:
				var local: bool = par[0] == c.club
				return {tipo = "liga", titulo = liga().nombre, ronda = "Fecha %d de %d" % [c.fecha + 1, c.fixture.size()], rival = par[1] if local else par[0], mio = c.club, local = local, final = false}
	return {}


func dificultad(rival: int) -> float:
	return clampf((d.clubes[rival].fuerza - 28) / 66.0, 0.04, 0.96)


func chances() -> int:
	return 6 if mejora("m_pulmon") else 5


## ¿Las llegadas del rival las atajás vos? Se prende en Ajustes; viene apagado.
func ataja() -> bool:
	return d.ajustes.get("atajar", false)


## Probabilidad, en cada tramo del partido, de un gol del rival (o de una llegada, si atajás vos) y de un gol de un compañero.
func suerte(rival: int, local: bool, mio := -1) -> Dictionary:
	var dif: float = d.clubes[rival].fuerza - club(mio).fuerza - (3 if local else 0)
	# Sin atajar son goles que no se pueden evitar: uno por partido contra un parejo, dos contra un grande.
	var ellos := clampf(0.2 + dif / 200.0, 0.08, 0.34) * (0.6 if mejora("m_muralla") else 1.0)
	if ataja():
		# Tres llegadas por partido contra un parejo; cuatro o cinco contra un grande.
		ellos = clampf(0.55 + dif / 100.0, 0.3, 0.82)
	var nosotros := clampf(0.08 - dif / 260.0, 0.02, 0.2)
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
	_abrir_copas()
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
			_simular(par)
	c.fecha += 1
	_saltar_libres()
	_copas_sin_vos()


func _simular(par: Array) -> void:
	var a: float = d.clubes[par[0]].fuerza
	var b: float = d.clubes[par[1]].fuerza
	c.partidos.append([par[0], par[1], Liga.goles(a, b, true, azar), Liga.goles(b, a, false, azar)])


## En las zonas impares un equipo queda libre: esa fecha se juega sin vos.
func _saltar_libres() -> void:
	while c.fecha < c.fixture.size() and not c.fixture[c.fecha].any(func(par): return c.club in par):
		for par in c.fixture[c.fecha]:
			_simular(par)
		c.fecha += 1


## Al terminar la liga aparecen la liguilla y, cada dos temporadas, el Mundial.
func _abrir_copas() -> void:
	if c.fecha < c.fixture.size():
		return
	if c.zonas.size() > 1 and not c.copas.has("liguilla"):
		var a := tabla(0)
		var b := tabla(1)
		c.copas.liguilla = _copa([], [1.0, 1.0, 1.0])
		# Primero contra cuarto de la otra zona, y así.
		for x in [[a, 0, b, 3], [b, 1, a, 2], [b, 0, a, 3], [a, 1, b, 2]]:
			c.copas.liguilla.vivos.append_array([x[0][x[1]].id, x[2][x[3]].id])
	if c.temporada % 2 == 0 and not c.copas.has("mundial") and proximo().is_empty():
		c.copas.mundial = _copa(_cruces_mundial(), [1.0, 1.0, 1.0, 1.0], seleccion() if convocado() else -2)
	_copas_sin_vos()


## Las copas donde ya no estás siguen solas.
func _copas_sin_vos() -> void:
	for k: String in c.copas:
		var copa: Dictionary = c.copas[k]
		while copa.campeon < 0 and not copa.mio in copa.vivos and c.fecha >= copa.cuando[copa.ronda]:
			_ronda(copa, -1, false)


func _jugar_copa(p: Dictionary, gano: bool) -> String:
	var copa: Dictionary = c.copas[p.tipo]
	_ronda(copa, copa.mio, gano)
	if copa.campeon == copa.mio and p.tipo != "liguilla":
		_trofeo(p.titulo, copa.mio)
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


func _trofeo(nombre: String, quien := -1) -> void:
	c.trofeos.append({nombre = nombre, temporada = c.temporada, club = club(quien).nombre})
	c.jugador.fama += 15


func _cerrar_temporada() -> String:
	var l := liga()
	var orden := orden_general()
	var lugar: int = orden.find(c.club)
	var pos := posicion()
	var trofeo := ""
	var campeon: int = c.copas.liguilla.campeon if c.copas.has("liguilla") else orden[0]
	if campeon == c.club:
		trofeo = l.nombre
		_trofeo(trofeo)
	c.historia.append({
		temporada = c.temporada, club = club().nombre, division = l.nombre, puesto = pos,
		goles = c.stats.goles, asist = c.stats.asist, pj = c.stats.pj,
	})
	var ligas := Equipos.ligas_de(l.pais)
	var pasa := "sigue"
	if lugar < 2 and l.nivel > 0:
		pasa = "sube"
	elif lugar >= orden.size() - 2 and l.nivel < ligas.size() - 1:
		pasa = "baja"
	c.continental = l.nivel == 0 and (lugar < 4 or campeon == c.club or c.copas.nacional.campeon == c.club)
	_ascensos(l, orden)
	c.cierre = {puesto = pos, liga = l.nombre, pasa = pasa, campeon = campeon, ofertas = _ofertas()}
	return trofeo


## Dos suben y dos bajan entre las categorías de cada país que tiene más de una.
func _ascensos(mia: Dictionary, orden_mio: Array) -> void:
	for pais: String in Equipos.paises():
		var ligas := Equipos.ligas_de(pais)
		if ligas.size() < 2:
			continue
		var orden := []
		for l: Dictionary in ligas:
			if l.id == mia.id:
				orden.append(orden_mio.duplicate())
				continue
			var ids: Array = c.ligas[l.id].duplicate()
			var suerte_ := {}
			for id in ids:
				suerte_[id] = d.clubes[id].fuerza + azar.randfn(0, 6)
			ids.sort_custom(func(a, b): return suerte_[a] > suerte_[b])
			orden.append(ids)
		var suben := orden.map(func(o): return o.slice(0, 2))
		var bajan := orden.map(func(o): return o.slice(-2))
		for i in ligas.size():
			var nuevos: Array = orden[i].filter(func(id): return not (i > 0 and id in suben[i]) and not (i < ligas.size() - 1 and id in bajan[i]))
			if i < ligas.size() - 1:
				nuevos.append_array(suben[i + 1])
			if i > 0:
				nuevos = bajan[i - 1] + nuevos
			c.ligas[ligas[i].id] = nuevos
			# La fuerza se acomoda de a poco a la categoría donde queda cada uno.
			var rango: Array = ligas[i].fuerza
			for id in nuevos:
				var f: float = d.clubes[id].fuerza
				d.clubes[id].fuerza = roundi(lerpf(f, clampf(f + azar.randf_range(-2, 2), rango[0] - 2, rango[1] + 2), 0.7))


## Hasta cuatro clubes un poco más fuertes que el tuyo; los de afuera aparecen cuando la fama cruza la frontera.
func _ofertas() -> Array:
	var techo: float = 38.0 + c.jugador.fama * 0.12 + c.jugador.nivel * 0.9
	var mio: int = club().fuerza
	var pais: String = liga().pais
	var de_casa := []
	var de_afuera := []
	for k: String in c.ligas:
		var casa: bool = Equipos.liga(k).pais == pais
		for id: int in c.ligas[k]:
			var f: int = d.clubes[id].fuerza
			if id != c.club and f <= techo and f > mio and f <= mio + (16 if casa else 22):
				(de_casa if casa else de_afuera).append(id)
	_mezclar(de_casa)
	_mezclar(de_afuera)
	var out := de_casa.slice(0, 2)
	out.append_array(de_afuera.slice(0, 4 - out.size()))
	return out


func seguir(club_nuevo: int) -> void:
	if club_nuevo != c.club:
		c.continental = c.continental and liga(club_nuevo).nivel == 0
	c.club = club_nuevo
	c.temporada += 1
	c.jugador.edad += 1
	_armar_temporada()
	guardar()
