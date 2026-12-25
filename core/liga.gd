class_name Liga
## Clubes inventados, fixture, tabla y simulación de los demás partidos.

const DIVISIONES := ["Primera", "Ascenso", "Regional", "Liga Barrial"]
const FUERZAS := [[68, 86], [55, 68], [42, 55], [30, 42]]
const COPAS := {nacional = "Copa del País", campeones = "Copa de Campeones"}
const RONDAS := {16: "Octavos", 8: "Cuartos", 4: "Semifinal", 2: "Final"}

# nombre, sigla, color 1, color 2, dibujo (0 liso, 1 bastones, 2 banda, 3 mitades, 4 aros)
const CLUBES := [
	["Atlético Cumbre", "CUM", "1f4fd8", "ffffff", 1], ["Real Quebracho", "QUE", "8e1b2c", "f2d9a0", 0],
	["Puerto Bravo", "PBR", "0b6e8a", "ffd23f", 2], ["Deportivo Faro", "FAR", "f7f7f7", "d62828", 4],
	["Unión del Valle", "UDV", "1b7f3b", "ffffff", 3], ["Estrella Austral", "EAU", "59b7e8", "14213d", 0],
	["Ferro Central Sur", "FCS", "2b2b2b", "ff8c1a", 1], ["Club Ombú", "OMB", "5b2a86", "ffffff", 2],
	["Tormenta FC", "TOR", "27324a", "e8f048", 0], ["Molino Rojo", "MRO", "d7263d", "ffffff", 3],
	["Villa Zorzal", "VZO", "c98a2b", "3a2410", 4], ["Sportivo Ceibo", "CEI", "e63956", "0f3d2e", 1],
	["Brisas del Río", "BRI", "8fd3e8", "ffffff", 2], ["Los Halcones", "HAL", "15161a", "f2f2f2", 0],
	["Cantera Norte", "CNO", "9aa3ad", "c1121f", 3], ["Nueva Aurora", "NAU", "ff7f6b", "432371", 0],
	["Barrio Candela", "CAN", "ffb703", "7a1f1f", 1], ["Defensores del Puente", "DPU", "264653", "f4a261", 2],
	["Los Teros", "TER", "e9e4d4", "3d5a80", 0], ["Talleres del Viento", "TVI", "00798c", "edf6f9", 1],
	["Social Laguna", "LAG", "3a86c8", "fdf0d5", 4], ["Juventud Andén", "JAN", "2d6a4f", "ffe66d", 3],
	["Piedra Alta", "PIA", "6c757d", "ffffff", 2], ["Almacén FC", "ALM", "bc4749", "f2e8cf", 0],
	["La Canchita", "CHI", "3f8f3a", "ffffff", 0], ["Pasaje Luna", "PLU", "2a2f5b", "f5f0c9", 2],
	["Los Yuyos", "YUY", "87a330", "2f3e12", 1], ["Esquina Brava", "ESQ", "ef6c33", "1d1d1d", 3],
	["El Galpón", "GAL", "a0522d", "f0e6d6", 4], ["Tierra Colorada", "TCO", "b33a2b", "ffffff", 1],
	["Vereda Sur", "VSU", "f2c6d2", "40304d", 0], ["Club Farolito", "FTO", "ffe14d", "1c3f94", 2],
	["Nordhamn", "NOR", "f0f4f8", "0a3d62", 1], ["Monteluna", "MLU", "7b1e3a", "d4af37", 0],
	["Kasai Torae", "KAS", "ff5a36", "12130f", 4], ["Port Elwick", "ELW", "7a1fa2", "9be7ff", 3],
	["Santa Aurelia", "SAU", "ffd60a", "0b7a4b", 0], ["Zelenka", "ZEL", "0f9d58", "101820", 1],
	["Duna Dorada", "DDO", "e6c15a", "5a3a12", 2],
]


static func clubes_nuevos() -> Array:
	var out := []
	for i in CLUBES.size():
		var c: Array = CLUBES[i]
		var f: int
		if i < 32:
			var rango: Array = FUERZAS[i / 8]
			f = roundi(lerpf(rango[1], rango[0], (i % 8) / 7.0))
		else:
			f = 74 + (i - 32) * 3
		out.append({nombre = c[0], sigla = c[1], c1 = c[2], c2 = c[3], dibujo = c[4], fuerza = f})
	return out


## Todos contra todos, ida y vuelta. Devuelve fechas con pares [local, visita].
static func fixture(ids: Array) -> Array:
	var n := ids.size()
	var rueda := ids.duplicate()
	var ida := []
	for f in n - 1:
		var fecha := []
		for i in n / 2:
			var a = rueda[i]
			var b = rueda[n - 1 - i]
			fecha.append([a, b] if (f + i) % 2 == 0 else [b, a])
		ida.append(fecha)
		rueda.insert(1, rueda.pop_back())
	var todo := ida.duplicate()
	for fecha in ida:
		var vuelta := []
		for par in fecha:
			vuelta.append([par[1], par[0]])
		todo.append(vuelta)
	return todo


static func goles(propia: float, ajena: float, local: bool, azar: RandomNumberGenerator) -> int:
	var media := clampf(1.25 + (propia - ajena) * 0.035 + (0.2 if local else 0.0), 0.25, 3.6)
	var limite := exp(-media)
	var k := 0
	var p := azar.randf()
	while p > limite and k < 8:
		k += 1
		p *= azar.randf()
	return k


## `partidos`: Array de [local, visita, gl, gv]. Devuelve filas ordenadas.
static func tabla(ids: Array, partidos: Array) -> Array:
	var filas := {}
	for id in ids:
		filas[int(id)] = {id = int(id), pj = 0, g = 0, e = 0, p = 0, gf = 0, gc = 0, pts = 0}
	for m in partidos:
		_suma(filas[int(m[0])], m[2], m[3])
		_suma(filas[int(m[1])], m[3], m[2])
	var out := filas.values()
	out.sort_custom(func(a, b):
		if a.pts != b.pts:
			return a.pts > b.pts
		if a.gf - a.gc != b.gf - b.gc:
			return a.gf - a.gc > b.gf - b.gc
		if a.gf != b.gf:
			return a.gf > b.gf
		return a.id < b.id)
	return out


static func _suma(f: Dictionary, a: int, b: int) -> void:
	f.pj += 1
	f.gf += a
	f.gc += b
	if a > b:
		f.g += 1
		f.pts += 3
	elif a == b:
		f.e += 1
		f.pts += 1
	else:
		f.p += 1
