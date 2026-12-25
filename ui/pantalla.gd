class_name Pantalla
extends RefCounted
## Base de las pantallas: `m` es main, que arma las hojas y lleva de una a otra.

var m: Node


func _init(main: Node) -> void:
	m = main


func ir(cual: Callable) -> void:
	m.ir(cual)


## Fila de tabla o de lista dentro de una caja clara.
static func renglon_dato(nombre: String, valor: String, color := Kit.AZUL) -> Control:
	return Kit.fila(10, [Kit.crece(Kit.texto(nombre, 28, Kit.TINTA, true)), Kit.cifra(valor, 34, color)])


static func opcion(t: String, cosas: Array) -> Control:
	var f := Kit.fila(10)
	var l := Kit.crece(Kit.texto(t, 29, Kit.TINTA, true))
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	f.add_child(l)
	for x in cosas:
		f.add_child(x)
	return f


static func cuadrado(t: String, cb: Callable) -> Button:
	var b := Kit.boton(t, cb, "nube", 38)
	b.custom_minimum_size = Vector2(80, 80)
	return b


## Elige entre valores con dos flechas. `cambia` recibe el índice nuevo.
static func flechas(valores: Array, va: int, cambia: Callable, ancho := 230.0) -> Array:
	var l := Kit.medio(Kit.renglon(str(valores[va]), 27, Kit.TINTA, true))
	l.custom_minimum_size.x = ancho
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# Una lista de un elemento: las lambdas de GDScript copian los enteros.
	var lugar := [va]
	var mueve := func(d: int):
		lugar[0] = wrapi(lugar[0] + d, 0, valores.size())
		l.text = str(valores[lugar[0]])
		cambia.call(lugar[0])
	return [cuadrado("−", mueve.bind(-1)), l, cuadrado("+", mueve.bind(1))]


static func muestra(hex: String, puesta: bool, cb: Callable, tam := 68.0) -> Button:
	var b := Kit.boton("", cb, "claro")
	b.custom_minimum_size = Vector2(tam, tam)
	for e in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(e, Kit.caja(Color(hex), int(tam / 2), 0, Kit.SOL if puesta else Color(Kit.TINTA, 0.25), 8 if puesta else 2))
	return b
