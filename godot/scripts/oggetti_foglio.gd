extends SceneTree
## Tavola degli oggetti del mondo col materiale del gioco: per ognuno di tre quarti e dall'alto, inquadrato su misura.
## godot --path godot --script res://scripts/oggetti_foglio.gd -- <uscita> [tipo | tipo:variante ...]   (nessuno = tutti)
##   -> user://oggetti_<uscita>.png ; stampa anche i vertici di ogni variante
var L := 250


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var arg := OS.get_cmdline_user_args()
	var chi: Array = arg.slice(1)
	if not chi.is_empty() and str(chi[0]).begins_with("lato="):      # lato=600: riquadri piu' grandi
		L = int(str(chi.pop_front()).trim_prefix("lato="))
	if chi.is_empty():
		chi = OggettiScene.TIPI.keys()
	W3D.add_globals()
	RenderingServer.global_shader_parameter_set("disegno_oggetti", 1.0)
	RenderingServer.global_shader_parameter_set("w3d_player", Vector3(0, 0, 500))
	RenderingServer.global_shader_parameter_set("w3d_elev_info", Vector4.ZERO)
	var mat := LabOggetti.materiale()
	mat.set_shader_parameter("curve", 0.0)
	mat.set_shader_parameter("fade_a", 90000.0)
	mat.set_shader_parameter("fade_b", 99000.0)
	mat.set_shader_parameter("hero_see", 0.0)
	var vp := SubViewport.new()
	vp.size = Vector2i(L, L)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.2, 0.21, 0.2)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.75, 0.8, 0.95)
	we.environment.ambient_light_energy = 0.9
	vp.add_child(we)
	var sole := DirectionalLight3D.new()
	sole.rotation = Vector3(-0.9, 0.7, 0)
	sole.light_energy = 1.5
	vp.add_child(sole)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.far = 400.0
	vp.add_child(cam)
	var et := Label.new()
	et.add_theme_font_size_override("font_size", 12)
	vp.add_child(et)
	var col := mini(chi.size(), 10)
	var righe := ceili(chi.size() / float(col))
	var foglio := Image.create(L * col, L * 2 * righe, false, Image.FORMAT_RGBA8)
	for i in chi.size():
		var nm := str(chi[i]).split(":")
		var vs := OggettiScene.varianti(nm[0])
		if vs.is_empty():
			print("FOGLIO manca ", nm[0])
			continue
		var kv := clampi((int(nm[1]) - 1) if nm.size() > 1 else 0, 0, vs.size() - 1)
		var o := W3DBuilder.new()
		OggettiScene.metti_dati(o, OggettiScene.dati_file(vs[kv]), Transform3D.IDENTITY, [], [])
		var mi := MeshInstance3D.new()
		mi.mesh = o.mesh()
		mi.material_override = mat
		vp.add_child(mi)
		var bb := mi.get_aabb()
		var c := bb.get_center()
		var g := bb.size.length()
		et.text = "%s %d  (%d)  %.1f" % [nm[0], kv + 1, o.v.size(), maxf(bb.size.x, bb.size.z)]
		print("FOGLIO ", et.text)
		for r in 2:
			cam.size = maxf(g * 0.86, 0.3) if r == 0 else maxf(bb.size.x, bb.size.z) * 1.12
			cam.rotation = Vector3(-0.5, 0.6, 0) if r == 0 else Vector3(-PI / 2, 0, 0)
			cam.position = c + cam.basis.z * 100.0
			await process_frame
			await process_frame
			var im := vp.get_texture().get_image()
			im.convert(Image.FORMAT_RGBA8)
			foglio.blit_rect(im, Rect2i(0, 0, L, L), Vector2i((i % col) * L, (i / col) * L * 2 + r * L))
		mi.queue_free()
	foglio.save_png("user://oggetti_%s.png" % arg[0])
	print("OGGETTI FOGLIO OK")
	quit()
