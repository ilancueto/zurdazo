class_name Liga
## Fixture, tabla y simulación de los demás partidos. Los equipos están en Equipos.

const COPAS := {nacional = "Copa del País", continental = "Copa Continental", liguilla = "Liguilla", mundial = "Mundial de Selecciones"}
const RONDAS := {16: "Octavos", 8: "Cuartos", 4: "Semifinal", 2: "Final"}
const EXTRAS := ["c3", "short", "medias", "tinta"]


## Todos contra todos, a una rueda. Devuelve fechas con pares [local, visita]; si son impares, cada fecha queda uno libre.
static func fixture(ids: Array) -> Array:
	var rueda := ids.duplicate()
	if rueda.size() % 2:
		rueda.append(-1)
	var n := rueda.size()
	var ida := []
	for f in n - 1:
		var fecha := []
		for i in n / 2:
			var a = rueda[i]
			var b = rueda[n - 1 - i]
			if a >= 0 and b >= 0:
				fecha.append([a, b] if (f + i) % 2 == 0 else [b, a])
		ida.append(fecha)
		rueda.insert(1, rueda.pop_back())
	return ida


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
		if filas.has(int(m[0])):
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
