extends SceneTree
## Mockup: l'husky da vicino su user://husky_mockup.png. Righe 1-2: forma da ogni lato; riga 3: mosse
## Uso: godot --path godot --script res://scripts/husky_mockup.gd

func _initialize() -> void:
	var C := Vector3(0, 0.42, 0.05)
	var T := Vector3(0, 0.6, 0.66)
	# [mossa, tempo, giro, altezza camera, distanza, centro]
	var viste := [["", 0.0, PI * 0.5, 0.1, 2.3, C], ["", 0.0, 0.7, 0.35, 2.3, C], ["", 0.0, PI * 0.8, 0.5, 2.3, C], ["", 0.0, 2.5, 1.9, 1.9, C],
			["", 0.0, PI * 0.5, 0.05, 1.0, T], ["", 0.0, 0.65, 0.1, 1.0, T], ["", 0.0, 0.0, 0.05, 1.0, T], ["", 0.0, -0.8, 0.1, 1.0, T],
			["ringhio", 0.3, 1.0, 0.2, 2.3, C], ["sussulto", 0.15, 1.2, 0.3, 2.3, C], ["guarda", 3.6, 0.3, 0.9, 2.0, Vector3(0, 0.55, 0.2)], ["corre", 0.1, PI * 0.5, 0.1, 2.3, C]]
	var foglio := Image.create(1920, 1080, false, Image.FORMAT_RGBA8)
	for k in viste.size():
		var q: Array = viste[k]
		var vp := SubViewport.new()
		vp.size = Vector2i(480, 360)
		vp.own_world_3d = true
		vp.msaa_3d = Viewport.MSAA_4X
		root.add_child(vp)
		var env := WorldEnvironment.new()
		var e := Environment.new()
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color(0.2, 0.23, 0.3)
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color(0.7, 0.7, 0.75)
		env.environment = e
		vp.add_child(env)
		var sole := DirectionalLight3D.new()
		sole.rotation = Vector3(-0.8, 0.6, 0)
		vp.add_child(sole)
		var suolo := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(3, 3)
		suolo.mesh = pm
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.42, 0.44, 0.5)
		suolo.material_override = sm
		vp.add_child(suolo)
		var fig := (load("res://scenes/personaggi/husky.tscn") as PackedScene).instantiate()
		vp.add_child(fig)
		fig.rotation.y = q[2]
		var ap := fig.find_child("Mosse", true, false) as AnimationPlayer
		ap.stop()
		if q[0] != "":
			ap.play(q[0])
			ap.seek(q[1], true)
			ap.pause()
		for n in fig.find_children("*", "MeshInstance3D", true, false):
			var m := (n as MeshInstance3D).material_override
			if m != null:
				m.next_pass = null
		var cam := Camera3D.new()
		vp.add_child(cam)
		var ce: Vector3 = Basis(Vector3.UP, q[2]) * (q[5] as Vector3)
		cam.fov = 28
		cam.position = ce + Vector3(0, q[3], q[4])
		cam.look_at_from_position(cam.position, ce)
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for w in 3:
			await process_frame
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		foglio.blit_rect(img, Rect2i(0, 0, 480, 360), Vector2i((k % 4) * 480, (k / 4) * 360))
		vp.queue_free()
	foglio.save_png("user://husky_mockup.png")
	print("HUSKY OK")
	quit()
