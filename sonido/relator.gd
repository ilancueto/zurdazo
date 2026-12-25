class_name Relator
## Qué dice el relator en cada jugada. Las frases son archivos `sonido/relator/<momento>_<número>.ogg`
## (los corta herramientas/relator.py): agregar una es agregar el archivo.

const CARPETA := "res://sonido/relator/"
const REPITE := 20.0 ## segundos que tienen que pasar para volver a oír la misma grabación


## Las grabaciones que hay: {momento: [nombre, …]}.
static func frases() -> Dictionary:
	var out := {}
	for f in ResourceLoader.list_directory(CARPETA):
		if f.get_extension() == "ogg":
			var nombre := f.get_basename()
			out.get_or_add(nombre.rsplit("_", true, 1)[0], []).append(nombre)
	return out


## Para una jugada tuya terminada: los momentos que le van, del más particular al más general.
static func momentos(acc: Dictionary, tipo := "", volea := false) -> Array:
	match acc.get("resultado", ""):
		"gol":
			var out := []
			if acc.get("vaselina", false):
				out.append("vaselina")
			if acc.get("palo", -1.0) >= 0.0 and acc.palo < acc.t_final:
				out.append("palo_y_gol")
			if volea:
				out.append("volea")
			if tipo in ["libre", "penal", "rebote"]:
				out.append("gol_" + tipo)
			return out + ["gol"]
		"palo":
			return ["palo", "afuera"]
		"afuera", "atajada":
			return [acc.resultado]
		"robada", "cortado":
			return ["robada"]
	return []


## Una grabación para el primer momento que tenga alguna, o "" si no hay o si la única es la que se acaba de oír.
## `oidas`: {nombre: hace cuántos segundos}.
static func elegir(hay: Dictionary, pide: Array, oidas: Dictionary, azar: RandomNumberGenerator) -> String:
	for momento in pide:
		if not hay.has(momento):
			continue
		var quedan: Array = hay[momento].filter(func(n): return oidas.get(n, INF) >= REPITE)
		if quedan.size():
			return quedan[azar.randi() % quedan.size()]
	return ""
