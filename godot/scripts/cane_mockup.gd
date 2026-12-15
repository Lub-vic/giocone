extends SceneTree
## Mockup: husky di profilo in 6 pose (galoppo e trotto) su un unico foglio user://cane_mockup.png
## Uso: godot --path godot --script res://scripts/cane_mockup.gd

func _initialize() -> void:
	var anime := ["corre", "corre", "corre", "corre", "corre", "corre", "cammina", "cammina", "cammina"]
	var tempi := [0.0, 0.07, 0.14, 0.21, 0.28, 0.35, 0.0, 0.17, 0.34]
	var foglio := Image.create(1800, 900, false, Image.FORMAT_RGBA8)
	foglio.fill(Color(0.35, 0.4, 0.5))
	for k in 9:
		var vp := SubViewport.new()
		vp.size = Vector2i(600, 400)
		vp.own_world_3d = true
		vp.transparent_bg = false
		root.add_child(vp)
		var env := WorldEnvironment.new()
		var e := Environment.new()
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color(0.35, 0.4, 0.5)
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color(0.8, 0.8, 0.85)
		env.environment = e
		vp.add_child(env)
		var sole := DirectionalLight3D.new()
		sole.rotation = Vector3(-0.8, 0.6, 0)
		vp.add_child(sole)
		var fig := (load("res://scenes/personaggi/husky.tscn") as PackedScene).instantiate()
		vp.add_child(fig)
		fig.rotation.y = PI * 0.5      # di profilo: il muso verso destra
		var ap := fig.find_child("Mosse", true, false) as AnimationPlayer
		ap.play(anime[k])
		ap.seek(tempi[k], true)
		ap.pause()
		var cam := Camera3D.new()
		vp.add_child(cam)
		cam.position = Vector3(0, 0.4, 1.8)
		cam.look_at(Vector3(0, 0.36, 0))
		cam.fov = 40
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		await process_frame
		await process_frame
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		foglio.blit_rect(img, Rect2i(0, 0, 600, 300), Vector2i((k % 3) * 600, (k / 3) * 300))
		vp.queue_free()
	foglio.save_png("user://cane_mockup.png")
	print("MOCKUP OK")
	quit()
