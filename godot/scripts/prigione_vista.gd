extends SceneTree
## Prova (6 dic): i pezzi del kit della prigione in fila su un pavimento scuro, col materiale del mondo.
## Uso: Godot --path godot --script res://scripts/prigione_vista.gd -- <cartella-uscita> [alto|obliquo]

var _out := "."
var _step := 0
var _t := 0.0
var _cam: Camera3D


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		_out = a[0]
	get_root().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_root().size = Vector2i(1600, 900)
	W3D.add_globals()
	OggettiScene.prepara(true)
	var root := Node3D.new()
	get_root().add_child(root)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.03, 0.04)
	env.ambient_light_color = Color(0.55, 0.5, 0.5)
	env.ambient_light_energy = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 30, 0)
	sun.light_energy = 0.6
	root.add_child(sun)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 12)
	fl.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.13, 0.12, 0.12)
	fl.material_override = fm
	root.add_child(fl)
	var mat := LabOggetti.materiale()
	var tipi: Array = PrigionePezzi.TIPI.keys()
	for i in tipi.size():
		var tipo: String = tipi[i]
		var col := i % 5
		var row := i / 5
		for v in 2:
			var o := W3DBuilder.new()
			OggettiScene.metti_variante(o, tipo, v, Transform3D(Basis.IDENTITY, Vector3.ZERO))
			if o.v.is_empty():
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = o.mesh()
			mi.material_override = mat
			mi.position = Vector3(-8.0 + col * 4.0 + v * 1.9, 0, -2.5 + row * 4.2)
			root.add_child(mi)
	_cam = Camera3D.new()
	root.add_child(_cam)
	_cam.current = true


func _process(dt: float) -> bool:
	_t += dt
	var obliquo := OS.get_cmdline_user_args().has("obliquo")
	if obliquo:
		_cam.position = Vector3(0, 6.5, 8.5)
		_cam.rotation_degrees = Vector3(-33, 0, 0)
		_cam.fov = 50
	else:
		_cam.position = Vector3(0, 14, 1.5)
		_cam.rotation_degrees = Vector3(-80, 0, 0)
		_cam.fov = 45
	if _t > 1.5 and _step == 0:
		_step = 1
		root_shot()
		quit()
	return false


func root_shot() -> void:
	get_root().get_viewport().get_texture().get_image().save_png(_out + "/prigione_" + ("obl" if OS.get_cmdline_user_args().has("obliquo") else "alto") + ".png")
