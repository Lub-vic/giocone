extends SceneTree
## Immagini di controllo della scena della vetta (con i colori dell'editor), da due angolazioni laterali.
## Uso: Godot --path godot --script res://scripts/vetta_vista.gd -- <cartella di uscita>

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var out_dir: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://"
	var scene: Node3D = (load("res://scenes/vetta/scenario.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	var V := ClimbSet.V
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.1, 0.12, 0.18)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0.0)
	root.add_child(sun)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	cam.fov = 50.0
	for row: Array in [["vetta_lato", Vector3(420, 120, -260), Vector3(120, -10, -80)], ["vetta_sotto", Vector3(330, -160, 60), Vector3(130, -10, -80)]]:
		cam.look_at_from_position((row[1] as Vector3) * V, (row[2] as Vector3) * V)
		for k in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png(out_dir.path_join(str(row[0]) + ".png"))
		print("VISTA ", row[0])
	quit(0)
