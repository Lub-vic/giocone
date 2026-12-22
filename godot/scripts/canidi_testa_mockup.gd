extends SceneTree
## Mockup: husky e volpe da vicino (profilo, tre quarti, davanti) su user://canidi_testa.png
## Uso: godot --path godot --script res://scripts/canidi_testa_mockup.gd

func _initialize() -> void:
	var foglio := Image.create(1800, 800, false, Image.FORMAT_RGBA8)
	var nomi := ["husky", "volpe"]
	var angoli := [PI * 0.5, PI * 0.25, 0.0]
	for r in 2:
		for k in 3:
			var vp := SubViewport.new()
			vp.size = Vector2i(600, 400)
			vp.own_world_3d = true
			root.add_child(vp)
			var env := WorldEnvironment.new()
			var e := Environment.new()
			e.background_mode = Environment.BG_COLOR
			e.background_color = Color(0.35, 0.4, 0.5)
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color(0.7, 0.7, 0.75)
			env.environment = e
			vp.add_child(env)
			var sole := DirectionalLight3D.new()
			sole.rotation = Vector3(-0.8, 0.6, 0)
			vp.add_child(sole)
			var fig := (load("res://scenes/personaggi/%s.tscn" % nomi[r]) as PackedScene).instantiate()
			var perno := Node3D.new()
			vp.add_child(perno)
			perno.add_child(fig)
			var tp: Vector3 = [Vector3(0, 0.42, 0.72), Vector3(0, 0.36, 0.58)][r]
			fig.position = -tp
			perno.rotation.y = angoli[k]
			var cam := Camera3D.new()
			vp.add_child(cam)
			cam.position = Vector3(0, 0.1, 0.95)
			cam.fov = 30
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			await process_frame
			cam.look_at(Vector3(0, 0.0, 0))
			await process_frame
			await process_frame
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			foglio.blit_rect(img, Rect2i(0, 0, 600, 400), Vector2i(k * 600, r * 400))
			vp.queue_free()
	foglio.save_png("user://canidi_testa.png")
	print("TESTA OK")
	quit()
