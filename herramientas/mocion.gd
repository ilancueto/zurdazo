extends SceneTree
## Pasa build/mocion/*.json (de mocion.py) a recursos en arte/mocion.   godot --headless --script res://herramientas/mocion.gd

func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://arte/mocion")
	for a in DirAccess.get_files_at("res://build/mocion"):
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://build/mocion/" + a))
		var m: Resource = load("res://escena/mocion.gd").new()
		m.fps = d.fps
		m.cero = int(d.cero)
		var b := PackedByteArray()
		b.resize(d.q.size() * 2)
		for i in d.q.size():
			b.encode_s16(i * 2, int(d.q[i]))
		m.datos = b
		var r := PackedVector4Array()
		for i in d.raiz.size() / 4:
			r.append(Vector4(d.raiz[i * 4], d.raiz[i * 4 + 1], d.raiz[i * 4 + 2], d.raiz[i * 4 + 3]))
		m.raiz = r
		ResourceSaver.save(m, "res://arte/mocion/%s.res" % a.get_basename(), ResourceSaver.FLAG_COMPRESS)
	quit()
