extends SceneTree
## Immagini di controllo della scena del sogno, senza l'effetto del nastro.
## Uso: Godot --path godot --script res://scripts/sogno_vista.gd -- <cartella di uscita>

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var out_dir: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://"
	root.add_child((load("res://scenes/sogno/scenario.tscn") as PackedScene).instantiate())
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	for row: Array in [["sogno_fronte", Vector3(0, 1.7, 15.0), Vector3(0, 6.5, -2), 50.0],
			["sogno_tre_quarti", Vector3(-9.5, 2.5, 9.0), Vector3(0, 6.0, -3), 50.0],
			["sogno_portale", Vector3(0.85, 1.75, 7.7), Vector3(0, 1.7, -0.2), 25.0],
			["sogno_croce", Vector3(-2.6, 1.7, 9.2), Vector3(-0.35, 18.25, -1.72), 15.0]]:
		cam.fov = row[3]
		cam.look_at_from_position(row[1], row[2])
		for k in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png(out_dir.path_join(str(row[0]) + ".png"))
	quit(0)
