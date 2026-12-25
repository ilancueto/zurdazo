extends SceneTree
## Pasa build/gente/*.bin (de personas.py) a mallas de Godot en arte/gente/*.res, con gestos y niveles de detalle.
## godot --headless --script res://herramientas/gente.gd
const GESTOS := ["boca", "sonrisa", "enojo", "pena", "parpado"]


## Redondeo a 1/8192 (0,12 mm): no se ve y el archivo comprime mucho más.
func _justo(v: PackedVector3Array, paso := 1.0 / 8192.0) -> PackedVector3Array:
	for i in v.size():
		v[i] = (v[i] / paso).round() * paso
	return v


func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://arte/gente")
	for viejo in DirAccess.get_files_at("res://arte/gente"):
		if not FileAccess.file_exists("res://build/gente/%s.bin" % viejo.get_basename()):
			DirAccess.remove_absolute("res://arte/gente/" + viejo)
	for archivo in DirAccess.get_files_at("res://build/gente"):
		if not archivo.ends_with(".bin"):
			continue
		var b := FileAccess.get_file_as_bytes("res://build/gente/" + archivo)
		var n := b.decode_u32(0)
		var t := b.decode_u32(4)
		var formas := b.decode_u32(8)
		var o := 12
		var p := _justo(b.slice(o, o + n * 12).to_vector3_array()); o += n * 12
		var nor := _justo(b.slice(o, o + n * 12).to_vector3_array(), 1.0 / 128.0); o += n * 12
		var u := _justo(b.slice(o, o + n * 12).to_vector3_array()); o += n * 12
		var ea := b.slice(o, o + n * 8).to_vector2_array(); o += n * 8
		var hue := b.slice(o, o + n * 16).to_int32_array(); o += n * 16
		var pes := b.slice(o, o + n * 16).to_float32_array(); o += n * 16
		for i in pes.size():
			pes[i] = roundf(pes[i] * 255.0) / 255.0
		var tri := b.slice(o, o + t * 12).to_int32_array(); o += t * 12
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		var col := PackedColorArray()
		for i in n:
			uv.append(Vector2(u[i].x, u[i].y))
			uv2.append(Vector2(u[i].z, ea[i].x))
			col.append(Color(minf(ea[i].y, 1.0), 1.0 if ea[i].y > 1.5 else 0.0, 0))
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
		var im := ImporterMesh.new()
		var bs := []
		for f in formas:
			im.add_blend_shape(GESTOS[f])
			var dp := _justo(b.slice(o, o + n * 12).to_vector3_array()); o += n * 12
			var dn := _justo(b.slice(o, o + n * 12).to_vector3_array(), 1.0 / 128.0); o += n * 12
			var vp := PackedVector3Array(); var vn := PackedVector3Array()
			for i in n:
				vp.append(p[i] + dp[i]); vn.append((nor[i] + dn[i]).normalized())
			var s := []; s.resize(Mesh.ARRAY_MAX); s[Mesh.ARRAY_VERTEX] = vp; s[Mesh.ARRAY_NORMAL] = vn
			bs.append(s)
		if formas:
			im.set_blend_shape_mode(Mesh.BLEND_SHAPE_MODE_NORMALIZED)
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, bs)
		if not archivo.begins_with("pelo"):
			im.generate_lods(25.0, 60.0, [])
		var m := im.get_mesh()
		# Las poses sacan los miembros de la caja original.
		m.custom_aabb = AABB(Vector3(-1.4, -0.6, -1.4), Vector3(2.8, 3.2, 2.8))
		ResourceSaver.save(m, "res://arte/gente/" + archivo.get_basename() + ".res", ResourceSaver.FLAG_COMPRESS)
		print(archivo, " detalle: ", im.get_surface_lod_count(0))
	quit()
