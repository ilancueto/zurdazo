class_name Campo
extends LineEdit
## Un renglón para escribir. En la web lleva encima un campo de texto de la página (web/pagina.html):
## los teléfonos sólo abren el teclado cuando el dedo cae sobre uno de verdad.

var _oye: JavaScriptObject
var _dicho := ""


func _init(texto: String, largo: int, ayuda := "Nombre") -> void:
	text = texto
	max_length = largo
	placeholder_text = ayuda
	custom_minimum_size.y = 84
	if OS.has_feature("web"):
		focus_mode = Control.FOCUS_NONE
		_oye = JavaScriptBridge.create_callback(func(a):
			var t := str(a[0]).left(max_length)
			if t != text:
				text = t
				text_changed.emit(t))


func _ready() -> void:
	set_process(OS.has_feature("web"))


func _process(_dt: float) -> void:
	var donde := get_global_rect()
	var ve := is_visible_in_tree()
	var p := get_parent()
	while p is Control:
		# Medio tapado por el borde de una lista: que no se pueda tocar lo que no se ve.
		if p is ScrollContainer and not p.get_global_rect().grow(2).encloses(donde):
			ve = false
		p = p.get_parent()
	var todo := get_viewport().get_visible_rect().size
	var d := [get_instance_id(), ve, donde.position.x / todo.x, donde.position.y / todo.y, donde.size.x / todo.x, donde.size.y / todo.y, max_length, placeholder_text, text]
	var dicho := JSON.stringify(d)
	if dicho != _dicho:
		_dicho = dicho
		JavaScriptBridge.get_interface("window").zurdazoCampo(dicho, _oye)


func _exit_tree() -> void:
	if _oye:
		_dicho = ""
		JavaScriptBridge.get_interface("window").zurdazoCampo(JSON.stringify([get_instance_id()]), null)
