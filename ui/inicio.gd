class_name Inicio
extends Pantalla
## Portada, ayuda y ajustes.


func titulo() -> void:
	m.escenario()
	m.posar("quieto")
	var p: Control = m.nueva()
	var v: bool = m.vertical()
	m.franja = Vector2(0.25, 0.67) if v else Vector2(0.06, 0.94)
	var hay := Partida.hay_carrera()
	var arriba := Kit.fila(12)
	if hay:
		var j: Dictionary = Partida.c.jugador
		var quien := Kit.fila(12, [Kit.escudo(Partida.club(), 56), Kit.colm(0, [Kit.renglon(j.nombre, 27, Kit.TINTA, true), Kit.texto("Nivel %d" % j.nivel, 23, Kit.GRIS)])])
		var b := Kit.tocable("Perfil", quien, ir.bind(m.carrera.jugador), "claro", 92)
		b.custom_minimum_size.x = 300
		arriba.add_child(b)
	arriba.add_child(Kit.crece(Kit.hueco()))
	arriba.add_child(m.estrellas_juntas())
	arriba.add_child(Kit.boton_icono("ajustes", ir.bind(ajustes.bind(titulo)), "claro"))
	p.add_child(arriba)
	arriba.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	arriba.offset_left = 24
	arriba.offset_right = -24
	arriba.offset_top = 24
	var marca := Kit.col(-8)
	var t := Kit.contorno(Kit.cifra("Zurdazo", 170, Color.WHITE), 34)
	t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	marca.add_child(t)
	var cinta := Kit.franja(m.club_de_la_casa(), 20)
	cinta.custom_minimum_size.x = 430
	cinta.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	marca.add_child(cinta)
	p.add_child(marca)
	marca.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	marca.offset_top = 118
	var menu := Kit.col(14)
	var n := Partida.siguiente_nivel()
	var jugar := Kit.fila(16, [
		Kit.crece(Kit.colm(-2, [Kit.texto("El Camino, nivel %d" % (n + 1), 26, Kit.TINTA, true), _titulo_corto(Camino.NIVELES[n][1])])),
		Kit.icono("jugar", 62),
	])
	menu.add_child(Kit.tocable("Jugar nivel", jugar, m.historia.seguir, "fuerte", 142))
	if hay and Partida.c.cierre.is_empty():
		var x := Partida.proximo()
		var rival := Partida.club(x.rival)
		menu.add_child(Kit.tocable("Seguir carrera", Kit.fila(14, [
			Kit.escudo(Partida.club(x.mio), 66), Kit.crece(Kit.colm(0, [Kit.renglon("Contra %s" % rival.nombre, 30, Kit.TINTA, true), Kit.renglon("%s, %s" % [x.titulo, x.ronda.to_lower()], 24, Kit.GRIS)])), Kit.escudo(rival, 66),
		]), ir.bind(m.carrera.centro), "claro", 116))
	else:
		menu.add_child(Kit.tocable("Seguir carrera" if hay else "Empezar carrera", Kit.fila(16, [
			Kit.icono("copa", 56), Kit.crece(Kit.colm(0, [Kit.texto("Seguir carrera" if hay else "Empezar carrera", 32, Kit.TINTA, true), Kit.renglon("Terminó la temporada" if hay else "400 equipos en 18 países", 24, Kit.GRIS)])), Kit.icono("sigue", 34),
		]), ir.bind(m.carrera.centro) if hay else m.carrera.nueva, "claro", 116))
	menu.add_child(Kit.fila(12, [
		Kit.crece(Kit.tocable("Práctica", _con_icono("pelota", "Práctica", Color.WHITE), m.carrera.ir_practica, "azul", 88)),
		Kit.crece(Kit.tocable("Cómo se juega", _con_icono("duda", "Ayuda", Color.WHITE), ir.bind(ayuda), "azul", 88)),
	]))
	p.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	menu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	menu.offset_left = 24
	menu.offset_right = -24
	menu.offset_bottom = -152
	if not v:
		for x: Control in [marca, menu]:
			x.anchor_left = 0.52
		marca.anchor_right = 1.0
		menu.offset_right = -40
	m.navegar(p, "casa")


func _titulo_corto(t: String) -> Label:
	var l := Kit.titulo(t, 46)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


func _con_icono(cual: String, t: String, color: Color) -> Control:
	var f := Kit.fila(12, [Kit.icono(cual, 38, color), Kit.texto(t, 29, color, true)])
	f.alignment = BoxContainer.ALIGNMENT_CENTER
	return f


func ayuda() -> void:
	var c: VBoxContainer = m.hoja("Cómo se juega", ir.bind(titulo))
	for x: Array in [
		["pelota", "Patear", "Apoyá el dedo en la pelota y dibujá hasta el arco. Donde termina el trazo, ahí va."],
		["otra", "Dar efecto", "Dibujá una curva: la pelota sale hacia ese lado y vuelve. En un tiro libre sirve para rodear la barrera; si apuntás a la mitad de arriba del arco, la pelota les pasa por encima."],
		["mejora", "Potencia", "Cuanto más rápido dibujás, más fuerte sale. Si te pasás, se levanta."],
		["sigue", "Pasar", "Terminá el trazo sobre un compañero, o en el espacio vacío para que corra a buscarla: el número te dice quién va. Si después es gol, sumás una asistencia."],
		["otra", "Volea", "Un pase por arriba cerca del arco le cae en el aire: dibujá el tiro antes de que pique."],
		["botin", "Gambetear", "Un trazo corto, cerca de tus pies, y corrés con la pelota hasta ahí. Si pasás justo al lado de un rival, lo dejás en el piso. Si lo encarás de frente, te la saca."],
		["pelota", "Vaselina", "Si el arquero salió, dibujá despacio y por arriba de su cabeza: la picás y entra atrás de él. Si te quedás pensando en un mano a mano, sale cada vez más."],
		["botin", "Rebotes", "Si el arquero da rebote o pega en el palo, el que llega primero vuelve a jugarla."],
		["guante", "Atajar", "Cuando llegan ellos, te toca el arco. Mirá para dónde sale la pelota, arrastrá hasta el aro y soltá. Si te tirás antes de que pateen, la cambian de palo."],
		["mapa", "Mirar la cancha", "Arrastrá lejos de la pelota para girar la vista y buscar un compañero."],
		["rebobina", "Rebobinar", "¿La erraste? Volvés al momento justo antes de patear. Tenés 3 por partido, y en El Camino las que quieras. Es gratis."],
		["mapa", "El Camino", "La historia de tu jugador en %d niveles: el potrero, la prueba, la firma, la Primera y la selección. Cada uno tiene tres estrellas y se repite las veces que quieras." % Camino.NIVELES.size()],
		["persona", "El arquero rival", "Tarda en reaccionar y se confunde con el efecto: de lejos llega a casi todo, de cerca y al palo no. Si repetís el mismo lugar, te estudia."],
	]:
		if x[1] == "Atajar" and not Partida.ataja():
			continue
		var p := Kit.panel()
		p.add_child(Kit.fila(20, [Kit.icono(x[0], 56, Kit.AZUL), Kit.crece(Kit.col(2, [Kit.titulo(x[1], 34), Kit.parrafo(x[2], 27)]))]))
		c.add_child(p)


func ajustes(volver: Callable) -> void:
	var c: VBoxContainer = m.hoja("Ajustes", ir.bind(volver))
	var a: Dictionary = Partida.d.ajustes
	var son := Kit.col(8)
	for x: Array in [["musica", "Música"], ["publico", "Hinchada"], ["sonido", "Efectos"], ["relator", "Relator"]]:
		var s := HSlider.new()
		s.max_value = 1.0
		s.step = 0.05
		s.value = a[x[0]]
		s.custom_minimum_size = Vector2(0, 60)
		s.value_changed.connect(func(v: float): a[x[0]] = v)
		s.drag_ended.connect(func(_c):
			Partida.guardar()
			if x[0] == "relator":
				Sonido.probar_relator()
			elif x[0] != "musica":
				Sonido.toca("patada" if x[0] == "sonido" else "aplauso"))
		son.add_child(Kit.texto(x[1], 29, Kit.TINTA, true))
		son.add_child(s)
	son.add_child(Kit.boton("Relator: " + ("sí" if a.relata else "no"), func():
		a.relata = not a.relata
		Partida.guardar()
		Sonido.probar_relator()
		ir(ajustes.bind(volver)), "azul" if a.relata else "nube", 27))
	_caja(c, son)
	var f := Kit.fila(8)
	for x: Array in [["Automático", -1], ["Livianos", 0], ["Completos", 1]]:
		f.add_child(Kit.crece(Kit.boton(x[0], func():
			a.calidad = x[1]
			m.calidad()
			Partida.guardar()
			ir(ajustes.bind(volver)), "azul" if a.calidad == x[1] else "nube", 25)))
	_caja(c, Kit.col(12, [Kit.texto("Gráficos", 29, Kit.TINTA, true), f, Kit.parrafo(m.como_va(), 24), Kit.boton("Repetición de los goles: " + ("sí" if a.repeticiones else "no"), func():
		a.repeticiones = not a.repeticiones
		Partida.guardar()
		ir(ajustes.bind(volver)), "nube", 27)]))
	_caja(c, Kit.col(12, [Kit.texto("Atajar", 29, Kit.TINTA, true), Kit.parrafo("Cuando llega el rival, el arquero lo manejás vos. Está a prueba.", 24), Kit.boton("Atajar yo: " + ("sí" if a.atajar else "no"), func():
		a.atajar = not a.atajar
		Partida.guardar()
		ir(ajustes.bind(volver)), "azul" if a.atajar else "nube", 27)]))
	var copia := Kit.col(12, [Kit.titulo("Copia de tu partida", 34), Kit.parrafo("Tu progreso queda en este dispositivo. Copiá el código y guardalo para no perderlo o para pasarlo a otro.")])
	if not OS.is_userfs_persistent():
		copia.add_child(Kit.parrafo("Este navegador no deja guardar: copiá el código antes de cerrar.", 27, Kit.CORAL))
	if OS.has_feature("web"):
		copia.add_child(Kit.fila(12, [
			Kit.crece(Kit.boton("Copiar mi código", _cuadro.bind("copiar"), "azul", 27)),
			Kit.crece(Kit.boton("Cargar código", _cuadro.bind("cargar"), "nube", 27)),
		]))
	else:
		_codigo_de_escritorio(copia)
	_caja(c, copia)
	var borrar := Kit.boton("Borrar todo y empezar de cero", func(): pass, "coral", 27)
	borrar.pressed.connect(func():
		if borrar.has_meta("seguro"):
			Partida.borrar_todo()
			Escudos.sacar_todos()
			m.partida_nueva()
		else:
			borrar.set_meta("seguro", true)
			borrar.text = "¿Seguro? Tocá de nuevo para borrar")
	c.add_child(borrar)
	c.add_child(Kit.parrafo("La hinchada son grabaciones reales de canchas de Brasil, Chile, México, Alemania y Países Bajos, de dominio público (freesound.org). La canción es propia. Los cuerpos salen de MakeHuman (CC0) y los movimientos, de la base de capturas de Carnegie Mellon. Los símbolos de los escudos son de game-icons.net (CC BY 3.0). Los escudos son dibujos propios, no los oficiales, y los planteles y los avisos son inventados.", 23, Kit.CIELO))


func _caja(c: Control, dentro: Control) -> void:
	var p := Kit.panel()
	p.add_child(dentro)
	c.add_child(p)


var _al_cargar: JavaScriptObject


## En la web el código se copia y se pega en un cuadro HTML (web/pagina.html).
func _cuadro(modo: String) -> void:
	_al_cargar = JavaScriptBridge.create_callback(func(args):
		var ok := Partida.usar_codigo(str(args[0]))
		if ok:
			m.partida_nueva.call_deferred()
		JavaScriptBridge.get_interface("window").zurdazoCargado(ok))
	JavaScriptBridge.get_interface("window").zurdazoCuadro(modo, Partida.codigo() if modo == "copiar" else "", _al_cargar)


func _codigo_de_escritorio(c: VBoxContainer) -> void:
	var campo := TextEdit.new()
	campo.custom_minimum_size.y = 150
	campo.placeholder_text = "Pegá acá un código para cargarlo"
	campo.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	var dice := Kit.parrafo("")
	c.add_child(campo)
	c.add_child(Kit.fila(12, [
		Kit.crece(Kit.boton("Copiar mi código", func():
			campo.text = Partida.codigo()
			DisplayServer.clipboard_set(campo.text)
			dice.text = "Copiado.", "azul", 27)),
		Kit.crece(Kit.boton("Cargar código", func():
			if Partida.usar_codigo(campo.text):
				m.partida_nueva()
			else:
				dice.text = "Ese código no sirve. Tu partida quedó como estaba.", "nube", 27)),
	]))
	c.add_child(dice)
