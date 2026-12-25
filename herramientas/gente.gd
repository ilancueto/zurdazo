extends SceneTree
## Pasa build/gente/*.bin (de gente.py) a mallas de Godot en arte/gente/*.res.
## godot --headless --script res://herramientas/gente.gd


func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://arte/gente")
	for archivo in DirAccess.get_files_at("res://build/gente"):
		if not archivo.ends_with(".bin"):
			continue
		var b := FileAccess.get_file_as_bytes("res://build/gente/" + archivo)
		var n := b.decode_u32(0)
		var t := b.decode_u32(4)
		var o := 8
		var p := b.slice(o, o + n * 12).to_vector3_array(); o += n * 12
		var nor := b.slice(o, o + n * 12).to_vector3_array(); o += n * 12
		var u := b.slice(o, o + n * 12).to_vector3_array(); o += n * 12
		var ea := b.slice(o, o + n * 8).to_vector2_array(); o += n * 8
		var hue := b.slice(o, o + n * 16).to_int32_array(); o += n * 16
		var pes := b.slice(o, o + n * 16).to_float32_array(); o += n * 16
		var tri := b.slice(o, o + t * 12).to_int32_array()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		var col := PackedColorArray()
		for i in n:
			uv.append(Vector2(u[i].x, u[i].y))
			uv2.append(Vector2(u[i].z, ea[i].x))
			col.append(Color(ea[i].y, 0, 0))
		# Godot espera los triángulos en sentido horario. Ya vienen dados vuelta al espejar Z.
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = p
		a[Mesh.ARRAY_NORMAL] = nor
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_COLOR] = col
		a[Mesh.ARRAY_BONES] = hue
		a[Mesh.ARRAY_WEIGHTS] = pes
		a[Mesh.ARRAY_INDEX] = tri
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		# Las poses sacan los miembros de la caja original.
		m.custom_aabb = AABB(Vector3(-1.4, -0.6, -1.4), Vector3(2.8, 3.2, 2.8))
		ResourceSaver.save(m, "res://arte/gente/" + archivo.get_basename() + ".res", ResourceSaver.FLAG_COMPRESS)
	quit()
