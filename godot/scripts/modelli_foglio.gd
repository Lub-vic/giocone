extends SceneTree
## Tavola dei modelli inquieti: sopra di tre quarti (braccia piegate a meta' passo), sotto dall'alto come nel gioco.
## godot --path godot --script res://scripts/modelli_foglio.gd -- uscita nomi...   -> user://modelli_<uscita>.png
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var arg := OS.get_cmdline_user_args()
	RenderingServer.global_shader_parameter_set("disegno_inquieto", 1.0)
	var nomi := arg.slice(1)
	var foglio := Image.create(320 * nomi.size(), 860, false, Image.FORMAT_RGBA8)
	for riga in 2:
		var vp := SubViewport.new()
		vp.size = Vector2i(320 * nomi.size(), [520, 340][riga])
		vp.own_world_3d = true
		vp.msaa_3d = Viewport.MSAA_4X
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		var we := WorldEnvironment.new()
		we.environment = Environment.new()
		we.environment.background_mode = Environment.BG_COLOR
		we.environment.background_color = Color(0.1, 0.115, 0.15)
		vp.add_child(we)
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = [2.1, 1.38][riga]
		vp.add_child(cam)
		cam.position = Vector3(0, 0.88, 8) if riga == 0 else Vector3(0, 8, 0.12)
		if riga == 1:
			cam.rotation.x = -PI / 2.0
		for i in nomi.size():
			var f := (load("res://scenes/personaggi/inquieti/%s.tscn" % nomi[i]) as PackedScene).instantiate() as Node3D
			vp.add_child(f)
			f.position.x = (i - (nomi.size() - 1) * 0.5) * 2.1 / 520.0 * 320.0 if riga == 0 else (i - (nomi.size() - 1) * 0.5) * 1.38 / 340.0 * 320.0
			f.rotation.y = 0.5 if riga == 0 else 0.0
			for a: AnimationPlayer in f.find_children("*", "AnimationPlayer", true, false):
				if riga == 0 and OS.get_environment("POSA") != "" and a.has_animation("attacco"):
					a.play("attacco")
					a.seek(a.current_animation_length * float(OS.get_environment("POSA")), true)
					a.pause()
				if riga == 1 and a.has_animation("cammina"):
					a.play("cammina")
					a.seek(0.15, true)
					a.pause()
		for k in 4:
			await process_frame
		var im := vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		foglio.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(0, 520 * riga))
	foglio.save_png("user://modelli_%s.png" % arg[0])
	print("MODELLI OK")
	quit()
