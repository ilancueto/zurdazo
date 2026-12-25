extends SceneTree
## La calidad automática: un tirón no la baja, un tope de 30 cuadros tampoco, y un teléfono que no llega se queda donde anda fluido.
##   godot --headless --script res://tests/calidad.gd
var fallas := 0
var listo := false


func _process(_dt: float) -> bool:
	if listo:
		return true
	listo = true
	var m: Node = load("res://main.gd").new()
	var P: Node = root.get_node("Partida")
	P.d = P.nueva()
	root.add_child(m)
	m.set_process(false)
	# [nombre, cuánto tarda un cuadro según el escalón, dónde tiene que terminar]
	for x: Array in [
		["60 parejo", func(_e, _i): return 0.0167, [0]],
		["60 con un tirón cada segundo", func(_e, i): return 0.4 if i % 60 == 0 else 0.0167, [0]],
		["tope de 30 (ahorro de batería)", func(_e, _i): return 0.0333, [0]],
		["llega recién sin sombras", func(e, _i): return [0.04, 0.034, 0.028, 0.018, 0.0167, 0.0167, 0.0167][e], [3]],
		["se calienta a los dos minutos", func(e, i): return 0.0167 if i < 5000 else [0.04, 0.034, 0.028, 0.02, 0.0167, 0.0167, 0.0167][e], [3, 4]],
		["ahorro de batería y después se calienta", func(e, i): return 0.0333 if i < 4000 else [0.06, 0.05, 0.042, 0.034, 0.0333, 0.0333, 0.0333][e], [4]],
		["baja, anda bien y después se calienta", func(e, i): return ([0.04, 0.034, 0.028, 0.02, 0.0167, 0.0167, 0.0167] if i < 4000 else [0.08, 0.07, 0.06, 0.045, 0.037, 0.034, 0.033])[e], [4, 5]],
		["muy lento", func(e, _i): return [0.12, 0.1, 0.085, 0.07, 0.055, 0.045, 0.04][e], [5, 6]],
	]:
		m._escalon = 0
		m._medidas = []
		m._cuadros.clear()
		m._tope = 0.0
		m._pausa = 6.0
		for i in 9000:
			m._cuidar_fluidez(x[1].call(m._escalon, i))
		var ok: bool = m._escalon in x[2]
		fallas += int(not ok)
		print("%s %s: escalón %d" % ["ok " if ok else "MAL", x[0], m._escalon])
	var otra: int = _figuras()
	fallas += otra
	print("calidad: %d fallas" % fallas)
	m.free()
	quit(fallas)
	return true


## De cerca el cuerpo completo, de lejos uno con muchos menos vértices, sin ir y venir en el borde.
func _figuras() -> int:
	var F: GDScript = load("res://escena/figura.gd")
	F.tolerancia = 1.6
	var mal := 0
	for x in [[600.0, 0], [150.0, 1], [60.0, 2]]:
		mal += int(F.nivel_para(x[0], 0) != x[1])
	var borde: float = 1.6 / F.NIVELES[2][1]
	mal += int(F.nivel_para(borde * 1.05, 2) != 2) + int(F.nivel_para(borde * 1.05, 1) != 1) + int(F.nivel_para(borde * 1.3, 2) != 1)
	for f in DirAccess.get_files_at("res://arte/gente"):
		if f.ends_with(".res"):
			var n := ["", "media/", "lejos/"].map(func(c): return (load("res://arte/gente/" + c + f) as ArrayMesh).surface_get_array_len(0))
			var gestos := ["", "media/", "lejos/"].map(func(c): return (load("res://arte/gente/" + c + f) as ArrayMesh).get_blend_shape_count())
			if n[0] > 1000 and (n[1] > n[0] * 0.4 or n[2] > n[0] * 0.3) or gestos[0] != gestos[2]:
				mal += 1
				print("MAL ", f, n, gestos)
	print("figuras: %d fallas" % mal)
	return mal
