extends SceneTree
## Mockup: una fila di figure inquietanti (nomi dopo --, default: i paesani e i morti viventi) su user://inquieti_fila.png
## Uso: godot --path godot --script res://scripts/inquieti_fila.gd -- zombi ghoul contadino
## Con --dietro le figure sono viste di tre quarti da dietro.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var nomi: Array = []
	var dietro := false
	var vicino := false
	var piedi := false
	for a in OS.get_cmdline_user_args():
		if a == "--dietro":
			dietro = true
		elif a == "--vicino":
			vicino = true
		elif a == "--piedi":
			piedi = true
		else:
			nomi.append(a)
	if nomi.is_empty():
		nomi = ["contadino", "contadina", "fabbro", "guardia", "cacciatore", "zombi", "ghoul", "scheletro"]
	RenderingServer.global_shader_parameter_set("disegno_inquieto", 1.0)
	var vp := SubViewport.new()
	var col := mini(nomi.size(), 4)
	var righe := (nomi.size() + col - 1) / col
	vp.size = Vector2i(380 * col, 520 * righe) if not vicino else Vector2i(900, 700)
	vp.own_world_3d = true
	root.add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.1, 0.12, 0.18)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.55, 0.7)
	e.ambient_light_energy = 0.7
	env.environment = e
	vp.add_child(env)
	var sole := DirectionalLight3D.new()
	sole.rotation = Vector3(-0.6, 0.7, 0)
	vp.add_child(sole)
	for i in nomi.size():
		var pth := "res://scenes/personaggi/inquieti/%s.tscn" % nomi[i]
		if not ResourceLoader.exists(pth):
			pth = "res://scenes/personaggi/%s.tscn" % nomi[i]
		var fig := (load(pth) as PackedScene).instantiate()
		vp.add_child(fig)
		fig.position = Vector3((i % col - (col - 1) * 0.5) * 1.5, -(i / col) * 2.0, 0)
		fig.rotation.y = (PI + 0.6) if dietro else (0.25 if vicino else 0.5)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.position = Vector3(0, 1.0 - (righe - 1.0), 4.0 + col * 1.1 + (righe - 1.0) * 1.6)
	cam.look_at(Vector3(0, 0.85 - (righe - 1.0), 0))
	if vicino:
		var ts := root.find_children("Testa", "Node3D", true, false)
		var tt: Node3D = null
		for t in vp.find_children("Testa", "Node3D", true, false):
			tt = t
			break
		var c0 := tt.global_position + Vector3(0, 0.12, 0) if tt != null else Vector3(0, 1.3, 0)
		cam.position = c0 + Vector3(0.35, 0.05, 1.15)
		cam.look_at(c0)
		cam.fov = 30
	cam.fov = 32
	if piedi:
		cam.position = Vector3(0.6, 0.35, 1.5)
		cam.look_at(Vector3(0, 0.12, 0))
		cam.fov = 30
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in 4:
		await process_frame
	vp.get_texture().get_image().save_png("user://inquieti_fila.png")
	print("FILA OK ", nomi)
	quit()
