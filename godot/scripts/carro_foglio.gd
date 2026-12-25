extends SceneTree
## Fotografa il Carro d'Argento da quattro lati: godot --path . -s res://scripts/carro_foglio.gd -- <file.png>

func _init() -> void:
	_vai.call_deferred()


func _vai() -> void:
	var w := Node3D.new()
	root.add_child(w)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.2, 0.2, 0.24)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.62, 0.7)
	w.add_child(env)
	var sole := DirectionalLight3D.new()
	sole.rotation_degrees = Vector3(-50, 35, 0)
	w.add_child(sole)
	var mi := MeshInstance3D.new()
	mi.mesh = load("res://scenes/carro/delorean.res")
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	w.add_child(mi)
	var cam := Camera3D.new()
	cam.fov = 32
	w.add_child(cam)
	cam.make_current()
	var out := Image.create(1920, 1080, false, Image.FORMAT_RGB8)
	root.size = Vector2i(960, 540)
	var viste := [Vector3(3.6, 1.9, 5.4), Vector3(-3.6, 2.2, -5.4), Vector3(7, 0.8, 0), Vector3(2.5, 6.5, 1)]
	for i in 4:
		cam.look_at_from_position(viste[i], Vector3(0, 0.6, 0))
		for k in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(960, 540)
		out.blit_rect(im, Rect2i(0, 0, 960, 540), Vector2i((i % 2) * 960, (i / 2) * 540))
	out.save_png(OS.get_cmdline_user_args()[0])
	quit()
