extends SceneTree
## Versiones con menos vértices de arte/gente/*.res, para los que se ven chicos: arte/gente/media y arte/gente/lejos.
## El detalle automático de Godot dibuja menos triángulos, pero el esqueleto mueve igual todos los vértices; acá se sacan.
## godot --headless --script res://herramientas/livianas.gd      (después de gente.gd)
const DE := "res://arte/gente/"
const NIVELES := {media = [1, 3], lejos = [2, 5]} ## [detalle de Godot que se copia, una de cada cuántas capas de pelo queda]


func _init() -> void:
	for nivel: String in NIVELES:
		DirAccess.make_dir_recursive_absolute(DE + nivel)
		for viejo in DirAccess.get_files_at(DE + nivel):
			DirAccess.remove_absolute(DE + nivel + "/" + viejo)
		for f in DirAccess.get_files_at(DE):
			if f.ends_with(".res"):
				var m: ArrayMesh = load(DE + f)
				var a := m.surface_get_arrays(0)
				var usa := _capas(a, NIVELES[nivel][1]) if f.begins_with("pelo") else _detalle(m, NIVELES[nivel][0])
				var n := _compacta(m, a, usa)
				ResourceSaver.save(n, DE + nivel + "/" + f, ResourceSaver.FLAG_COMPRESS)
				print("%s/%s: %d -> %d vértices" % [nivel, f, a[0].size(), n.surface_get_array_len(0)])
	quit()


static func _detalle(m: ArrayMesh, cual: int) -> PackedInt32Array:
	var b: PackedByteArray = RenderingServer.mesh_get_surface(m.get_rid(), 0).lods[cual].index_data
	var out := PackedInt32Array()
	for i in range(0, b.size(), 2):
		out.append(b.decode_u16(i))
	return out


## El pelo son capas a distintas alturas (UV2.y). Quedan una de cada `cada`, contando desde la de afuera.
static func _capas(a: Array, cada: int) -> PackedInt32Array:
	var uv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var maciza: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var alturas := {}
	for i in uv2.size():
		if maciza[i].g < 0.5:
			alturas[roundi(uv2[i].y * 1000.0)] = true
	var orden := alturas.keys()
	orden.sort()
	orden.reverse()
	var queda := {}
	for i in range(1, orden.size(), cada):
		queda[orden[i]] = true
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var out := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		if maciza[ix[t]].g > 0.5 or queda.has(roundi(uv2[ix[t]].y * 1000.0)):
			out.append_array(ix.slice(t, t + 3))
	return out


static func _compacta(m: ArrayMesh, a: Array, usa: PackedInt32Array) -> ArrayMesh:
	var nuevo := {}
	var viejos := PackedInt32Array()
	var ix := PackedInt32Array()
	for v in usa:
		if not nuevo.has(v):
			nuevo[v] = viejos.size()
			viejos.append(v)
		ix.append(nuevo[v])
	var out := ArrayMesh.new()
	out.blend_shape_mode = m.blend_shape_mode
	for i in m.get_blend_shape_count():
		out.add_blend_shape(m.get_blend_shape_name(i))
	var b := _elige(a, viejos)
	b[Mesh.ARRAY_INDEX] = ix
	var formas: Array[Array] = []
	for s in m.surface_get_blend_shape_arrays(0):
		var f := _elige(s, viejos)
		f.resize(Mesh.ARRAY_MAX)
		formas.append(f)
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, formas)
	out.custom_aabb = m.custom_aabb
	return out


static func _elige(a: Array, viejos: PackedInt32Array) -> Array:
	var n: int = a[0].size()
	var out := []
	out.resize(a.size())
	for k in a.size():
		if a[k] == null or k == Mesh.ARRAY_INDEX:
			continue
		var de: int = a[k].size() / n
		var p: Variant = a[k].duplicate()
		p.resize(viejos.size() * de)
		for i in viejos.size():
			for d in de:
				p[i * de + d] = a[k][viejos[i] * de + d]
		out[k] = p
	return out
