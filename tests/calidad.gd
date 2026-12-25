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
		["muy lento", func(e, _i): return [0.12, 0.1, 0.085, 0.07, 0.055, 0.045, 0.04][e], [5, 6]],
	]:
		m._escalon = 0
		m._medidas = []
		m._cuadros.clear()
		m._firme = false
		m._pausa = 6.0
		for i in 9000:
			m._cuidar_fluidez(x[1].call(m._escalon, i))
		var ok: bool = m._escalon in x[2]
		fallas += int(not ok)
		print("%s %s: escalón %d" % ["ok " if ok else "MAL", x[0], m._escalon])
	print("calidad: %d fallas" % fallas)
	m.free()
	quit(fallas)
	return true
