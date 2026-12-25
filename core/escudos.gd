class_name Escudos
## Escudo de cada equipo: un marco, un diseño y un símbolo, con los colores de la camiseta. Son dibujos propios, no los oficiales.
## Los símbolos salen de game-icons.net (CC BY 3.0) y van en arte/emblemas.png, en este orden (herramientas/emblemas.py).

const SIMBOLOS := {
	abeja = "lorc/bee", aguila = "delapouite/eagle-head", alas = "lorc/feathered-wing", ancla = "lorc/anchor", antorcha = "delapouite/torch", arbol = "delapouite/fruit-tree",
	arce = "lorc/maple-leaf", arpa = "delapouite/harp", ballena = "delapouite/sperm-whale", balanza = "lorc/scales", banana = "delapouite/banana-bunch", barco = "delapouite/sailboat",
	barril = "delapouite/barrel", bota = "lorc/walking-boot", buho = "lorc/owl", caballero = "delapouite/black-knight-helm", caballo = "delapouite/horse-head", cabra = "skoll/goat",
	cactus = "delapouite/cactus", cafe = "delapouite/coffee-beans", calamar = "delapouite/giant-squid", calavera = "lorc/skull-crossed-bones", campana = "lorc/ringing-bell", canguro = "delapouite/kangaroo",
	canon = "lorc/cannon", cana = "delapouite/sugar-cane", casco = "delapouite/spartan-helmet", castillo = "lorc/castle", cereza = "delapouite/cherry", cerveza = "lorc/beer-stein",
	ciervo = "caro-asercion/deer-head", columnas = "delapouite/greek-temple", condor = "lorc/condor-emblem", corazon = "badges/heart", corona = "lorc/queen-crown", cruz = "delapouite/jerusalem-cross",
	cuervo = "lorc/raven", delfin = "delapouite/dolphin", diablo = "delapouite/devil-mask", diamante = "lorc/cut-diamond", dragon = "lorc/dragon-head", elefante = "delapouite/elephant-head",
	engranaje = "darkzaitzev/big-gear", escarabajo = "lorc/scarab-beetle", espadas = "lorc/crossed-swords", estrella = "delapouite/round-star", fabrica = "delapouite/factory", faro = "delapouite/lighthouse",
	farol = "delapouite/old-lantern", flecha = "delapouite/bow-arrow", flor = "delapouite/flower-emblem", foco = "lorc/light-bulb", fuego = "carl-olsen/flame", galeon = "lorc/galleon",
	gallo = "delapouite/rooster", ganso = "delapouite/goose", gato = "lorc/cat", gaviota = "delapouite/seagull", girasol = "delapouite/sunflower", globo = "delapouite/air-balloon",
	halcon = "lorc/hawk-emblem", hoja = "delapouite/oak-leaf", iglesia = "delapouite/church", laurel = "lorc/laurels", leon = "lorc/lion", libro = "lorc/open-book",
	lis = "delapouite/fleur-de-lys", llave = "lorc/key", lobo = "lorc/wolf-head", locomotora = "delapouite/steam-locomotive", loro = "lorc/parrot-head", luna = "lorc/moon",
	manzana = "lorc/shiny-apple", martillo = "delapouite/warhammer", mascara = "delapouite/carnival-mask", minero = "delapouite/mining-helmet", molino = "delapouite/windmill", montana = "lorc/mountains",
	murcielago = "delapouite/bat", naranja = "delapouite/orange", ola = "lorc/big-wave", oliva = "delapouite/olive", oso = "delapouite/bear-head", pajaro = "delapouite/hummingbird",
	palmera = "delapouite/palm-tree", paloma = "lorc/dove", pata = "lorc/paw", perro = "delapouite/jumping-dog", petroleo = "delapouite/oil-pump", pez = "delapouite/tropical-fish",
	pino = "lorc/pine-tree", piramide = "delapouite/mayan-pyramid", pirata = "delapouite/pirate-hat", pluma = "lorc/quill-ink", puente = "delapouite/suspension-bridge", queso = "lorc/cheese-wedge",
	rana = "lorc/frog", rayo = "badges/bolt", roble = "lorc/oak", rosa = "lorc/rose", rueda = "delapouite/ship-wheel", serpiente = "lorc/snake",
	sol = "lorc/sun", sombrero = "delapouite/sombrero", submarino = "delapouite/submarine", taladro = "delapouite/drill", tiburon = "lorc/shark-jaws", tigre = "delapouite/tiger-head",
	tornado = "lorc/tornado", toro = "lorc/bull", torre = "lorc/white-tower", torre_pisa = "delapouite/pisa-tower", tractor = "delapouite/farm-tractor", trebol = "lorc/clover",
	trigo = "lorc/wheat", uvas = "lorc/grapes", vaca = "delapouite/cow", vaquero = "delapouite/lasso", vikingo = "delapouite/viking-helmet", violin = "zajkonur/violin",
	volcan = "lorc/volcano", zorro = "lorc/fox-head",
}
const COLUMNAS := 12

## Un símbolo por equipo, en el orden del catálogo: por el apodo, la ciudad o la historia del club.
const DE_CADA_UNO := {
	arg1 = "corona barco columnas castillo leon ancla diablo engranaje escarabajo diamante cuervo globo halcon libro pirata uvas tigre calamar puente lobo taladro laurel cana locomotora fabrica rayo pluma tiburon montana leon",
	arg2 = "barril pez antorcha cerveza locomotora sol lobo ballena violin calavera gallo toro estrella farol columnas montana vaca ancla iglesia fuego flecha arbol trigo pluma dragon tractor uvas sol caballo farol alas libro cuervo locomotora aguila roble",
	arg3 = "canon antorcha engranaje hoja sombrero cerveza pajaro bota paloma libro barco ancla rayo engranaje estrella fuego castillo caballero manzana pluma toro corona",
	bra = "palmera aguila estrella zorro flor ancla iglesia gallo fuego caballero faro galeon ballena toro castillo leon barco leon uvas girasol",
	uru = "locomotora arbol faro barco puente ola engranaje columnas montana bota castillo corona faro gaviota antorcha uvas",
	chi = "flecha buho cruz pirata oliva alas castillo fabrica trebol ola minero diablo montana iglesia hoja dragon",
	col = "montana corona tiburon diablo fuego leon arpa cana cafe tigre lobo volcan aguila castillo petroleo balanza naranja caballero caballo barco",
	par = "laurel tornado gallo flecha arpa caballo estrella arbol pajaro caballero gallo espadas",
	per = "buho corazon cerveza volcan sol piramide flor flor pluma barco ancla montana balanza halcon puente cruz",
	ecu = "rosa montana toro rayo espadas petroleo iglesia cruz delfin banana loro trigo engranaje antorcha",
	mex = "aguila diablo tigre locomotora montana cabra pata minero leon caballero zorro rayo perro cactus gallo iglesia caballo ola",
	esp = "dragon corona oso leon submarino trebol ola murcielago torre barco rayo toro castillo loro molino buho zorro rana palmera montana",
	ing = "barco gaviota canon leon diablo gallo castillo leon gaviota aguila roble cereza torre puente martillo abeja rosa lobo gato fabrica",
	ita = "serpiente volcan caballo diablo lobo laurel aguila torre lis ola toro castillo faro cruz torre corazon lobo engranaje torre_pisa violin",
	ale = "montana leon abeja toro aguila ciervo buho mascara caballo lobo llave trigo martillo pino ancla cabra calavera castillo",
	fra = "lis galeon corona perro leon minero aguila ganso ciervo pirata flor uvas pajaro castillo ancla pez dragon puente",
	por = "leon aguila dragon canon castillo trigo arbol barco volcan sol gallo ganso flor lobo estrella alas uvas pajaro",
	hol = "foco casco ancla queso caballo iglesia corazon aguila torre castillo puente trebol espadas leon corona estrella pez luna",
	sel = "sol toro gallo rosa loro galeon leon aguila lobo diablo delfin sol cafe leon montana flor cactus aguila arbol corona condor vikingo luna violin arpa tigre aguila piramide zorro elefante trigo aguila ciervo espadas flor dragon condor sol canguro arce tigre estrella leon aguila arpa condor volcan palmera",
}

const MARCOS := ["Clásico", "Con puntas", "Redondo", "Óvalo", "Cuadrado", "Triangular", "Hexágono", "Gótico"]
const OSCURO := Color("101a3c")

static var _propios := {}
static var _atlas: Texture2D


## Los que faltan (clubes de El Camino) reciben siempre el mismo, según el nombre.
static func simbolo(club: Dictionary) -> String:
	var s: String = club.get("simbolo", "")
	return s if SIMBOLOS.has(s) else SIMBOLOS.keys()[absi(hash(club.get("nombre", ""))) % SIMBOLOS.size()]


static func marco(club: Dictionary) -> int:
	return clampi(club.get("marco", marco_de(club.get("nombre", ""))), 0, MARCOS.size() - 1)


static func marco_de(nombre: String) -> int:
	return [0, 0, 1, 1, 2, 2, 2, 3, 4, 5, 6, 7][absi(hash(nombre + "marco")) % 12]


## 0: siglas arriba y símbolo en un círculo. 1: anillo con el nombre. 2: símbolo grande. 3: símbolo y cinta con las siglas.
static func diseno(club: Dictionary) -> int:
	return 1 if marco(club) in [2, 3] else [0, 3, 2, 3][absi(hash(club.get("nombre", "") + "diseño")) % 4]


## Contraste como el de las normas de lectura; además uno de los dos tiene que ser claro (rojo sobre negro no se lee).
static func _se_lee(a: Color, b: Color) -> bool:
	var x := a.srgb_to_linear().get_luminance()
	var y := b.srgb_to_linear().get_luminance()
	return maxf(x, y) > 0.25 and (maxf(x, y) + 0.05) / (minf(x, y) + 0.05) > 2.0


## El primero de `quienes` que se distingue de `fondo`.
static func _legible(fondo: Color, quienes: Array) -> Color:
	for c: Color in quienes:
		if _se_lee(fondo, c):
			return c
	return Color.WHITE if fondo.srgb_to_linear().get_luminance() < 0.35 else OSCURO


## Colores de cada parte: campo (c1 y c2), cinta con texto, letra y figura.
static func colores(club: Dictionary) -> Dictionary:
	var c1 := Color(club.c1)
	var c2 := Color(club.c2)
	var c3 := Color(club.get("c3", club.get("tinta", club.c2)))
	var liso := int(club.get("dibujo", 0)) == 0
	var cinta := _legible(c1, [c2, c3]) if liso else _legible(c1.lerp(c2, 0.5), [c3, OSCURO, c1])
	return {c1 = c1, c2 = c2, borde = _legible(OSCURO, [c2, c1, c3]), cinta = cinta, letra = _legible(cinta, [c1, c2, Color.WHITE]), figura = _legible(c1, [c2, c3, Color.WHITE])}


## Los valores que pide escena/sombreado/escudo.gdshaderinc.
static func vestir(m: ShaderMaterial, club: Dictionary) -> void:
	if _atlas == null:
		_atlas = load("res://arte/emblemas.png")
	var c := colores(club)
	for k in ["c1", "c2", "borde", "cinta", "figura"]:
		m.set_shader_parameter("esc_" + k, c[k])
	m.set_shader_parameter("esc_dibujo", int(club.get("dibujo", 0)))
	m.set_shader_parameter("esc_marco", marco(club))
	m.set_shader_parameter("esc_diseno", diseno(club))
	m.set_shader_parameter("esc_simbolo", SIMBOLOS.keys().find(simbolo(club)))
	m.set_shader_parameter("esc_atlas", _atlas)
	var foto := propio(club)
	m.set_shader_parameter("esc_hay_foto", foto != null)
	m.set_shader_parameter("esc_foto", foto)


# --- Imágenes que elige quien juega: quedan sólo en su dispositivo ---

const CARPETA := "user://escudos"
const TAMANO := 192


static func _ruta(id: int) -> String:
	return "%s/%d.png" % [CARPETA, id]


static func propio(club: Dictionary) -> Texture2D:
	var id: int = club.get("id", -1)
	if id < 0:
		return null
	if not _propios.has(id):
		_propios[id] = null
		if FileAccess.file_exists(_ruta(id)):
			var i := Image.new()
			if i.load_png_from_buffer(FileAccess.get_file_as_bytes(_ruta(id))) == OK:
				i.generate_mipmaps()
				_propios[id] = ImageTexture.create_from_image(i)
	return _propios[id]


## Centra la imagen en un cuadrado transparente y la guarda.
static func poner(id: int, img: Image) -> bool:
	if img == null or img.is_empty():
		return false
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var util := img.get_used_rect()
	if util.size.x < 2 or util.size.y < 2:
		return false
	img = img.get_region(util)
	var k := float(TAMANO) / maxi(util.size.x, util.size.y)
	img.resize(maxi(1, roundi(util.size.x * k)), maxi(1, roundi(util.size.y * k)), Image.INTERPOLATE_LANCZOS)
	var out := Image.create(TAMANO, TAMANO, false, Image.FORMAT_RGBA8)
	out.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), (Vector2i(TAMANO, TAMANO) - img.get_size()) / 2)
	DirAccess.make_dir_recursive_absolute(CARPETA)
	if out.save_png(_ruta(id)) != OK:
		return false
	_propios.erase(id)
	return true


static func sacar(id: int) -> void:
	if FileAccess.file_exists(_ruta(id)):
		DirAccess.remove_absolute(_ruta(id))
	_propios.erase(id)


static func sacar_todos() -> void:
	for f in DirAccess.get_files_at(CARPETA) if DirAccess.dir_exists_absolute(CARPETA) else PackedStringArray():
		DirAccess.remove_absolute(CARPETA + "/" + f)
	_propios = {}


static func imagen(bytes: PackedByteArray) -> Image:
	var i := Image.new()
	if bytes.size() > 8 and bytes.size() < 12 << 20:
		if bytes[0] == 0x89 and i.load_png_from_buffer(bytes) == OK:
			return i
		if bytes[0] == 0xff and i.load_jpg_from_buffer(bytes) == OK:
			return i
		if bytes[0] == 0x52 and i.load_webp_from_buffer(bytes) == OK:
			return i
	return null


const DE_MAS := ["escudo", "escudos", "logo", "logotipo", "crest", "badge", "png", "svg", "jpg", "webp", "oficial", "official", "hd", "vector", "club", "fc", "cf", "ca", "sc", "ac", "cd", "de", "del", "la", "el", "los", "las", "y", "e", "do", "da", "the", "of", "futbol", "football", "soccer"]


## Las palabras que importan de un nombre: sin acentos, sin "escudo", "logo" ni "club", y sin números sueltos.
static func _palabras(t: String) -> Array:
	var junto := ""
	for l in t.to_lower().replace("'", "").replace("’", ""):
		var s := llano(l)
		junto += s if s != "" else " "
	return Array(junto.split(" ", false)).filter(func(p): return p not in DE_MAS and not p.trim_suffix("px").is_valid_int())


## "river-plate.png", "Escudo_del_Club_Atletico_River_Plate.svg.png" o "river.png" son River Plate.
## `cerca`: equipos de la liga que se está mirando; desempatan. -1 si no hay ninguno o si no queda claro.
static func equipo_del_archivo(archivo: String, clubes: Array, cerca := []) -> int:
	var exacto := _exacto(archivo, clubes)
	if exacto >= 0:
		return exacto
	var tiene := _palabras(archivo.get_file().get_basename())
	if tiene.is_empty():
		return -1
	var mejor := []
	var puntos := 0
	for i in clubes.size():
		var suma := 0
		for nombre: String in [clubes[i].nombre, Equipos.original(i).nombre]:
			var pide := _palabras(nombre)
			if pide.size() and pide.all(func(p): return p in tiene):
				suma = maxi(suma, "".join(pide).length())
		if suma > puntos:
			puntos = suma
			mejor = []
		if suma > 0 and suma == puntos:
			mejor.append(i)
	if mejor.is_empty(): # el archivo dice menos que el nombre: "boca"
		for i in clubes.size():
			var pide := _palabras(clubes[i].nombre) + _palabras(Equipos.original(i).nombre)
			if tiene.all(func(p): return p in pide):
				mejor.append(i)
	var propios := mejor.filter(func(i): return i in cerca)
	if propios.size() == 1:
		return propios[0]
	return mejor[0] if mejor.size() == 1 else -1


static func _exacto(archivo: String, clubes: Array) -> int:
	var busca := llano(archivo.get_file().get_basename())
	if busca == "":
		return -1
	for i in clubes.size():
		if llano(clubes[i].nombre) == busca or llano(Equipos.original(i).nombre) == busca:
			return i
	return -1


static func llano(t: String) -> String:
	var out := ""
	for l in t.to_lower():
		l = {"á": "a", "à": "a", "ã": "a", "â": "a", "ä": "a", "é": "e", "ê": "e", "í": "i", "ó": "o", "ô": "o", "õ": "o", "ö": "o", "ú": "u", "ü": "u", "ñ": "n", "ç": "c"}.get(l, l)
		if l in "abcdefghijklmnopqrstuvwxyz0123456789":
			out += l
	return out
