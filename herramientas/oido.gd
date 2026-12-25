extends Node
## Graba el sonido del juego: menú, previa y unas jugadas.
##   godot --path . --fixed-fps 30 --write-movie salida.avi --resolution 180x390 res://herramientas/oido.tscn
var m: Node
var t := 0.0
var paso := 0
var mira := 0.0

func _ready() -> void:
	Partida.d = Partida.nueva()
	Partida.empezar({nombre = "Lauti", numero = 10, piel = 1, pelo = 0, peinado = "jopo", barba = 1, cara = 0, pais = "Argentina"}, 1)
	m = load("res://main.tscn").instantiate()
	add_child(m)

func _process(dt: float) -> void:
	t += dt
	if paso == 0 and t > 6:
		paso = 1
		m.ir_partido()
	mira -= dt
	if mira < 0:
		mira = 1.0
		print("%4.1f  %-9s aliento %.2f  mar %.2f  ataque %.2f  canción %.2f  %s" % [t, Sonido.cantando, Sonido.aliento, Sonido._cintas.mar.vol, Sonido._cintas.ataque.vol, Sonido._cintas.cancion.vol, "previa" if m._presenta >= 0 else ("menu" if paso == 0 else "partido")])
	if m.juego.estado == Juego.ESPERA and m.juego.reloj > 3.0:
		m.juego.jugar({que = "remate", destino = Vector3(-2.9, 1.7, 0)}, {curva = -0.5, potencia = 0.7, valido = true})
	if t > 45:
		get_tree().quit()
