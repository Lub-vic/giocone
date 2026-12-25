extends SceneTree
## Tavole del tratto: godot --path godot --script res://scripts/tratto_mockup.gd -- [--stile=N] [--vicino] nomi...
## Senza --stile fa tutti gli stili: user://tratto_<n>.png (oppure tratto_vicino_<n>.png)

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var nomi: Array = []
	var stili: Array = [6, 7, 8]
	var vicino := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--stile="):
			stili = [int(a.get_slice("=", 1))]
		elif a == "--vicino":
			vicino = true
		else:
			nomi.append(a)
	RenderingServer.global_shader_parameter_set("disegno_inquieto", 1.0)
	var vp := SubViewport.new()
	vp.size = Vector2i(1920, 620) if not vicino else Vector2i(1920, 700)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.075, 0.085, 0.12)
	env.environment = e
	vp.add_child(env)
	var passo := 1.45 if not vicino else 0.95
	for i in nomi.size():
		var pth := "res://scenes/personaggi/inquieti/%s.tscn" % nomi[i]
		if not ResourceLoader.exists(pth):
			pth = "res://scenes/personaggi/%s.tscn" % nomi[i]
		var fig := (load(pth) as PackedScene).instantiate() as Node3D
		vp.add_child(fig)
		fig.name = "F%d" % i
		fig.position.x = (i - (nomi.size() - 1) * 0.5) * passo
		fig.rotation.y = 0.45
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.fov = 24
	cam.position = Vector3(0, 1.25, 7.0 if not vicino else 3.4)
	cam.look_at(Vector3(0, 0.88 if not vicino else 1.2, 0))
	cam.current = true
	await process_frame
	if vicino:      # le teste tutte alla stessa altezza
		for i in nomi.size():
			var f := vp.get_node("F%d" % i) as Node3D
			var t := f.find_child("Testa", true, false) as Node3D
			if t != null:
				f.position += Vector3((i - (nomi.size() - 1) * 0.5) * passo, 1.2, 0.0) - t.global_position
	var tr := Tratto.new()
	tr.monta(vp, cam)
	for i in nomi.size():
		tr.vesti(vp.get_node("F%d" % i))
		tr.schizza(vp.get_node("F%d" % i))
	for s in stili:
		tr.stile = s
		tr._s = -1
		for i in 5:
			await process_frame
		vp.get_texture().get_image().save_png("user://tratto_%s%d.png" % ["vicino_" if vicino else "", s])
	print("TRATTO OK")
	quit()
