extends Node3D
## Movimientos cuadro por cuadro en una sola imagen, para revisar arquero y carreras.
## godot --path . --fixed-fps 60 res://herramientas/tira.tscn -- salida.png arquero|andar

const ATAJADAS := [[0.0, 0.0, 2.6, 1.9], [0.0, 1.0, 3.3, 0.35], [0.0, -0.4, -1.9, 1.1], [0.0, 0.0, 0.3, 1.2], [0.0, 0.3, 0.5, 2.35], [0.0, 0.0, -1.2, 0.2]] ## base, paso, mano x, mano y
var f: Figura
var cam := Camera3D.new()
var hoja: Image
var pelota := MeshInstance3D.new()
var n := -3
var sale := ""
var que := "arquero"
const COL := 9
const W := 300
const H := 230


func _ready() -> void:
	sale = OS.get_cmdline_user_args()[0]
	que = OS.get_cmdline_user_args()[1]
	get_window().size = Vector2i(W, H)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	add_child(cam)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("7fb3d9")
	amb.environment.ambient_light_color = Color.WHITE
	amb.environment.ambient_light_energy = 0.6
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-1.0, 0.5, 0)
	sol.shadow_enabled = true
	add_child(sol)
	var piso := MeshInstance3D.new()
	piso.mesh = PlaneMesh.new()
	piso.mesh.size = Vector2(40, 40)
	piso.material_override = Figura.material("4f8a3a")
	add_child(piso)
	for i in range(-20, 21):
		var raya := MeshInstance3D.new()
		raya.mesh = BoxMesh.new()
		raya.mesh.size = Vector3(0.03, 0.01, 40) if que == "arquero" else Vector3(40, 0.01, 0.03)
		raya.position = Vector3(i, 0.005, 0) if que == "arquero" else Vector3(0, 0.005, i)
		add_child(raya)
	var azar := RandomNumberGenerator.new()
	azar.seed = 4
	var r := Figura.rostro(azar)
	r.merge({c1 = "f2b705", c2 = "20222a", medias = "20222a", numero = 1})
	if que == "arquero":
		r.guantes = "f4f4f0"
	f = Figura.new(r)
	add_child(f)
	pelota.mesh = SphereMesh.new()
	pelota.mesh.radius = 0.11
	pelota.mesh.height = 0.22
	add_child(pelota)
	hoja = Image.create(W * COL, H * filas(), false, Image.FORMAT_RGB8)


func filas() -> int:
	return ATAJADAS.size() if que == "arquero" else 6


func _process(_dt: float) -> void:
	if n >= 0:
		var v := get_viewport().get_texture().get_image()
		v.convert(Image.FORMAT_RGB8)
		hoja.blit_rect(v, Rect2i(0, 0, W, H), Vector2i(n % COL * W, n / COL * H))
	n += 1
	if n >= COL * filas():
		hoja.save_png(sale)
		get_tree().quit()
		return
	if n >= 0:
		call("_" + que, n / COL, n % COL)


func _arquero(k: int, c: int) -> void:
	var x: Array = ATAJADAS[k]
	var base := Vector3(x[0], 0, 0)
	var paso := Vector3(x[1], 0, 0)
	var mano := Vector3(x[2], x[3], 0)
	cam.position = Vector3(1.0 if x[2] > 0 else -1.0, 1.5, 6.4)
	cam.look_at(Vector3(1.0 if x[2] > 0 else -1.0, 0.95, 0))
	cam.fov = 40
	var mira := Vector3(0, 0, 15)
	var t := [-0.75, -0.55, -0.4, -0.28, -0.14, 0.0, 0.16, 0.45, 1.5][c] as float
	# Llega caminando a `paso` y a los -0,45 s empuja.
	f.position = base
	f.rotation.y = PI
	f.plantar()
	for i in 30:
		f.position = base.lerp(paso, i / 29.0 * clampf((t + 0.95) / 0.5, 0.0, 1.0))
		f.guardia(1.0 / 60.0, mira, 1.0, 0.5)
	pelota.position = mano + Vector3(0, 0, maxf(0.05, -t * 18.0))
	if t > -0.45 and t <= 0.0:
		f.estirada(paso, mano, (t + 0.45) / 0.45, 1.0)
	elif t > 0.0:
		f.caida(paso, mano, t, k in [0, 3, 5], 1.0)
	if t >= 0.0 and k in [0, 3, 5]:
		pelota.position = f.manos() + Vector3(0, 0, 0.05)


## Filas: arranque de parado a pique, frenada, hacia atrás, de costado, en diagonal mirando la pelota, vuelta en U.
func _andar(k: int, c: int) -> void:
	cam.position = Vector3(7.0, 1.3, 0)
	cam.look_at(Vector3(0, 0.95, 0))
	cam.fov = 24
	f.position = Vector3.ZERO
	f.rotation.y = 0
	f._antes = Vector3.INF
	f.fase = 0.0
	f.vel = Vector3.ZERO
	var v := Vector3.ZERO
	var mira := Vector3(0, 0, -30)
	for i in 14 + c * 7:
		var t := i / 60.0
		match k:
			0: v = Vector3(0, 0, -minf(6.0, t * 6.0))
			1: v = Vector3(0, 0, -maxf(0.0, 5.0 - t * 5.0))
			2: v = Vector3(0, 0, minf(2.6, t * 5.0))
			3: v = Vector3(0, 0, -minf(2.4, t * 5.0))
			4: v = Vector3(0, 0, -minf(3.0, t * 5.0))
			5: v = Vector3(0, 0, -5.0 if t < 0.35 else minf(5.0, -5.0 + (t - 0.35) * 14.0))
		if k == 3:
			mira = f.position + Vector3(20, 0, 0)
		elif k == 4:
			mira = f.position + Vector3(14, 0, -14)
		elif k == 5:
			mira = f.position + v
		f.position += v / 60.0
		f.andar(1.0 / 60.0, mira, 1.0 if k == 3 else 0.0, t)
	cam.position.z = f.position.z
	cam.look_at(f.position + Vector3(0, 0.95, 0))
