extends SceneTree
## Banco di prova dei modelli degli eventi, col materiale del gioco e senza caricare il mondo (pochi secondi):
## godot --path godot --script res://scripts/sorprese_foglio.gd -- C:/uscita.png aereo locomotiva ...


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var arg := OS.get_cmdline_user_args()
	var L := Vector2i(960, 540)
	W3D.add_globals()
	RenderingServer.global_shader_parameter_set("w3d_player", Vector3(0, 0, 500))
	RenderingServer.global_shader_parameter_set("w3d_elev_info", Vector4.ZERO)
	var mat := LabOggetti.materiale()
	for k: Array in [["curve", 0.0], ["fade_a", 90000.0], ["fade_b", 99000.0], ["hero_see", 0.0], ["ground_follow", 0.0]]:
		mat.set_shader_parameter(k[0], k[1])
	var vp := SubViewport.new()
	vp.size = L
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.13, 0.14, 0.19)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.6, 0.68, 0.9)
	we.environment.ambient_light_energy = 0.7
	vp.add_child(we)
	var sole := DirectionalLight3D.new()
	sole.rotation = Vector3(-0.7, 0.9, 0)
	sole.light_energy = 1.6
	sole.shadow_enabled = true
	vp.add_child(sole)
	var cam := Camera3D.new()
	cam.fov = 35.0
	cam.far = 400.0
	vp.add_child(cam)
	var chi := arg.slice(1)
	var viste := [Vector3(-1.05, 0, 0), Vector3(-0.84, 0.6, 0), Vector3(-0.30, -0.6, 0), Vector3(-0.5, 2.6, 0)]      # 60 e 48 gradi come nel gioco, poi da vicino e da dietro
	var foglio := Image.create(L.x * viste.size(), L.y * chi.size(), false, Image.FORMAT_RGB8)
	for i in chi.size():
		var mi := MeshInstance3D.new()
		mi.mesh = SorpreseModelli.maglia(chi[i])
		mi.material_override = mat
		vp.add_child(mi)
		var bb := mi.get_aabb()
		print("FOGLIO %s  triangoli=%d  misure=%s" % [chi[i], mi.mesh.surface_get_array_len(0) / 3, bb.size])
		for r in viste.size():
			cam.rotation = viste[r]
			cam.position = bb.get_center() + cam.basis.z * bb.size.length() * 1.7
			for k in 3:
				await process_frame
			var im := vp.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			foglio.blit_rect(im, Rect2i(Vector2i.ZERO, L), Vector2i(r * L.x, i * L.y))
		mi.queue_free()
	foglio.save_png(arg[0])
	quit()
