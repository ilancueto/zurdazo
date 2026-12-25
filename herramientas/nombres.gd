extends SceneTree
## Escribe sonido/nombres.txt: cómo grita la hinchada a cada club de habla hispana y a cada selección.
##   godot --headless --script res://herramientas/nombres.gd

func _init() -> void:
	var van := {}
	for pais: String in Equipos.paises():
		if pais in ["Brasil", "Inglaterra", "Italia", "Alemania", "Francia", "Portugal", "Países Bajos"]:
			continue
		for l: Dictionary in Equipos.ligas_de(pais):
			for id: int in Equipos.de_liga(l.id):
				van[Equipos.grito(Equipos.original(id).nombre)] = true
	for id: int in Equipos.de_liga("sel"):
		van[Equipos.grito(Equipos.original(id).nombre)] = true
	for x: Dictionary in Camino.CAPITULOS:
		van[Equipos.grito(x.club.nombre)] = true
	var lista := van.keys()
	lista.sort()
	FileAccess.open("res://sonido/nombres.txt", FileAccess.WRITE).store_string("\n".join(lista) + "\n")
	print(lista.size(), " ", ", ".join(lista))
	quit()
