extends Node3D
## Estudio para mirar figuras: godot --path . res://herramientas/galeria.tscn -- salida.png modo
var q := 0
var modo := "caras"
var sale := "user://g.png"

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	sale = a[0]; modo = a[1]
	var cam := Camera3D.new(); add_child(cam)
	var e := WorldEnvironment.new(); e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("6f8fae")
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("a9c4dc"); e.environment.ambient_light_energy = 0.6
	add_child(e)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-42, 35, 0); s.shadow_enabled = true; s.light_energy = 1.1; s.light_color = Color("fff4dd"); add_child(s)
	s.directional_shadow_max_distance = 30.0
	var piso := MeshInstance3D.new(); piso.mesh = PlaneMesh.new(); piso.mesh.size = Vector2(40, 40); piso.material_override = Figura.material("3a6a28"); add_child(piso)
	var azar := RandomNumberGenerator.new(); azar.seed = int(a[2]) if a.size() > 2 else 5
	match modo:
		"caras":
			for i in 10:
				var r := Figura.rostro(azar)
				if i < 5: r.cara = i
				r.merge({c1 = ["ffffff", "1c3f94", "d22630", "f2c230", "111111"][i % 5], c2 = ["d22630", "f2c230", "ffffff", "1c3f94", "ffffff"][i % 5], dibujo = i, numero = i + 1})
				var f := Figura.new(r); add_child(f); f.position = Vector3((i % 5 - 2) * 0.62, 0 if i < 5 else -0.62, 0 if i < 5 else -0.8); f.rotation.y = [0.0, 0.5, -0.4, 0.9, 0.25][i % 5]
				f.poner(Figura.quieto(i)); f.gesto(Figura.GESTOS.keys()[i % 7])
			cam.position = Vector3(0, 1.55, -4.2); cam.rotation = Vector3(0, PI, 0); cam.look_at(Vector3(0, 1.28, 0)); cam.fov = 26
		"peinados":
			var k := Figura.PEINADOS.keys()
			for i in k.size():
				var r := {piel = Partida.PIELES[i % 5], pelo = Partida.PELOS[i % 5], peinado = k[i], barba = i % 5, cara = i % 5, c1 = "8fd0f0", c2 = "ffffff", dibujo = 1, numero = 10}
				var f := Figura.new(r); add_child(f); f.position = Vector3((i % 6 - 2.5) * 0.5, 0.0 if i < 6 else -0.5, 0 if i < 6 else -0.5); f.rotation.y = 0.5; f.poner(Figura.quieto(0))
			cam.position = Vector3(0, 1.5, -4.0); cam.look_at(Vector3(0, 1.4, 0)); cam.fov = 24
		"boca":
			for i in 3:
				var r := {piel = Partida.PIELES[[1, 3, 0][i]], pelo = Partida.PELOS[[0, 0, 1][i]], peinado = ["corto", "trencitas", "raya"][i], barba = [1, 0, 4][i], cara = [0, 3, 4][i], c1 = "ffffff", c2 = "d22630", dibujo = 2, numero = 10}
				var f := Figura.new(r); add_child(f); f.position = Vector3((i - 1) * 0.3, 0, 0); f.rotation.y = [0.3, 0.0, -0.4][i]; f.poner({}); f.gesto(["grito", "sonrisa", "bronca"][i])
			cam.position = Vector3(0, 1.68, -3.0); cam.look_at(Vector3(0, 1.68, 0)); cam.fov = 9
		"mocion":
			# a[3]: movimiento; seis momentos seguidos.
			var nombre: String = a[3] if a.size() > 3 else "remate"
			var m := Mocion.de(nombre)
			var c := nombre in ["correr", "trotar", "quieto", "saltos", "baile", "costado"]
			for i in 7:
				var t: float = (m.dura() * i / 7.0) if c else ([-0.7, -0.35, -0.12, 0.0, 0.08, 0.25, 0.6][i] if m.cero > 5 else m.dura() * i / 7.0)
				var r := Figura.rostro(azar)
				r.merge({c1 = "0c2a6b", c2 = "f5c518", short = "0c2a6b", medias = "0c2a6b", dibujo = 5, numero = 10})
				var f := Figura.new(r); add_child(f); f.poner(m.pose(t, c)); f.position = Vector3((i - 3) * 1.25, 0, 0) + m.lugar(t).rotated(Vector3.UP, -PI / 2) * (0.35 if not c else 0.0); f.rotation.y = -PI / 2
			cam.position = Vector3(0, 1.4, 8.4); cam.look_at(Vector3(0, 0.95, 0)); cam.fov = 34
		"uno":
			var poses := [Figura.quieto(0), Figura.correr(1.2), Figura.patear(0.15)]
			for i in 3:
				var r := Figura.rostro(azar)
				r.merge({c1 = "0c2a6b", c2 = "f5c518", short = "0c2a6b", medias = "0c2a6b", dibujo = 5, numero = 10})
				var f := Figura.new(r); add_child(f); f.position = Vector3((i - 1) * 1.1, 0, 0); f.rotation.y = [0.5, 1.2, 2.6][i]; f.poner(poses[i]); f.gesto(["normal", "foco", "esfuerzo"][i])
			cam.position = Vector3(0, 1.3, -4.2); cam.look_at(Vector3(0, 0.95, 0)); cam.fov = 32
		"publico":
			# Plancha de hinchas: fila 0 tranquilos, fila 1 festejando. Se saca dos veces (remera blanca y negra) para separar la tela.
			get_window().transparent_bg = true
			get_viewport().transparent_bg = true
			e.environment.background_mode = Environment.BG_CLEAR_COLOR
			RenderingServer.set_default_clear_color(Color(0, 0, 0, 0))
			e.environment.ambient_light_energy = 0.8
			piso.visible = false
			s.rotation_degrees = Vector3(-50, 20, 0)
			for i in 16:
				azar.seed = 40 + i % 8
				var r := Figura.rostro(azar)
				var tela: String = "ffffff" if a[2] == "1" else "000000"
				r.merge({c1 = tela, c2 = tela, c3 = tela, tinta = tela, short = ["2c3e5c", "3a3a40", "6b5a45"][i % 3], medias = r.piel, numero = 0})
				var f := Figura.new(r); add_child(f)
				f.position = Vector3((i % 8 - 3.5) * 1.5, 0.15 if i < 8 else -2.1, 0); f.rotation.y = sin(i * 2.3) * 0.35
				if i < 8:
					f.poner([Figura.quieto(i), Figura.barrera(i), Figura.festejo("estatua", 1)][i % 3]); f.gesto("normal")
				else:
					var p := Figura.festejo("brazos", 0.4 + i * 0.13); p.mI = Vector3.ZERO; p.mD = Vector3.ZERO; p.pI = Vector3.ZERO; p.pD = Vector3.ZERO; p.erase("aire")
					if i % 3 == 1: p.bI = Vector3(0.6, 0, -0.5); p.aI = Vector3(1.6, 0, 0)
					f.poner(p); f.gesto("grito")
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 4.5; cam.position = Vector3(0, 0.15, -6); cam.look_at(Vector3(0, 0.15, 0))
		"primer":
			var g := ["normal", "grito", "sonrisa", "bronca", "pena", "foco"]
			for i in 6:
				var r := {piel = Partida.PIELES[[1, 3, 0, 2, 4, 1][i]], pelo = Partida.PELOS[[0, 0, 2, 1, 0, 3][i]], peinado = ["jopo", "trencitas", "raya", "rulos", "rapado", "corto"][i], barba = [1, 0, 0, 4, 3, 2][i], cara = i % 5, c1 = "8fd0f0", c2 = "ffffff", dibujo = 1, numero = 10}
				var f := Figura.new(r); add_child(f); f.position = Vector3((i % 3 - 1) * 0.42, 0.0 if i < 3 else -0.42, 0); f.rotation.y = [0.3, -0.3, 0.0][i % 3]; f.poner({}); f.gesto(g[i])
			cam.position = Vector3(0, 1.46, -3.2); cam.look_at(Vector3(0, 1.46, 0)); cam.fov = 16
		"cuerpos":
			var poses := [Figura.quieto(0), Figura.correr(1.2), Figura.correr(2.8), Figura.patear(-0.1), Figura.patear(0.0), Figura.patear(0.15), Figura.alerta(0), Figura.festejo("brazos", 0.5), Figura.festejo("rodillas", 1.0), Figura.bajon(1.0), Figura.barrera(0), Figura.festejo("estatua", 1)]
			for i in 12:
				var r := Figura.rostro(azar)
				r.merge({c1 = ["fdfdfd", "0c2a6b", "7ec3ee", "d22630"][i % 4], c2 = ["d22630", "f5c518", "ffffff", "1b3a8c"][i % 4], short = ["111111", "0c2a6b", "111111", "1b3a8c"][i % 4], dibujo = [2, 5, 1, 1][i % 4], numero = i + 1})
				if i == 6: r.guantes = "f4f4f0"
				var f := Figura.new(r); add_child(f); f.position = Vector3((i % 6 - 2.5) * 1.15, 0, 0 if i < 6 else 2.2); f.rotation.y = 0.6 if i != 2 else PI + 0.5
				f.poner(poses[i])
			cam.position = Vector3(0, 2.6, -7.5); cam.look_at(Vector3(0, 0.95, 0.9)); cam.fov = 44
		"arquero":
			for i in 6:
				var r := Figura.rostro(azar); r.merge({c1 = "f2b705", c2 = "20222a", medias = "20222a", guantes = "f4f4f0", numero = 1})
				var f := Figura.new(r); add_child(f)
				var x := (i % 3 - 1) * 3.4
				var mano: Vector3 = [Vector3(x + 1.4, 2.1, 0), Vector3(x - 1.5, 0.5, 0), Vector3(x + 0.2, 1.3, 0), Vector3(x + 1.2, 1.2, 2), Vector3(x, 0.3, 2), Vector3(x + 0.9, 2.3, 2)][i]
				var h := f.volar(Vector3(x, 0, 0 if i < 3 else 2), mano, [1.0, 1.0, 1.0, 0.5, 1.0, 1.0][i], [0.0, 0.0, 0.0, 0.0, 0.0, 1.0][i], 0.0)
				var b := MeshInstance3D.new(); b.mesh = SphereMesh.new(); b.mesh.radius = 0.11; b.mesh.height = 0.22; add_child(b); b.position = mano + Vector3(0, 0, 0.1)
				if i == 5: b.position = h
			cam.position = Vector3(0, 2.4, 9); cam.look_at(Vector3(0, 1.0, 0.9)); cam.fov = 50

func _process(_d: float) -> void:
	q += 1
	if q == 4:
		get_viewport().get_texture().get_image().save_png(sale)
		get_tree().quit()
