extends SceneTree
## Foglio delle mosse dei boss (scenes/personaggi/mosse_boss): una riga per mossa, dieci istanti; ! = il colpo.
## Uso: godot --path godot --script res://scripts/boss_mosse_foglio.gd -- carceriere,vampiro uscita.png [mosse]
func _initialize() -> void:
	await process_frame
	RenderingServer.global_shader_parameter_set("disegno_inquieto", 1.0)
	var arg := OS.get_cmdline_user_args()
	var mosse: PackedStringArray = (arg[2] if arg.size() > 2 else "cammina,anello,ventaglio,scatto,pioggia,richiamo,doppio_ventaglio,firma").split(",")
	var figure := arg[0].split(",")
	var vp := SubViewport.new()
	vp.size = Vector2i(190, 190)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.2, 0.22, 0.28)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.72, 0.8)
	e.ambient_light_energy = 1.0
	we.environment = e
	vp.add_child(we)
	var sole := DirectionalLight3D.new()
	sole.rotation = Vector3(-0.7, 0.9, 0)
	sole.shadow_enabled = true
	vp.add_child(sole)
	var suolo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(20, 20)
	suolo.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.3, 0.3, 0.28)
	suolo.material_override = sm
	vp.add_child(suolo)
	var cam := Camera3D.new()
	cam.fov = 34
	vp.add_child(cam)
	cam.position = Vector3(3.2, 1.5, 2.6)
	cam.look_at(Vector3(0, 0.8, 0.1))
	var et := Label.new()
	et.add_theme_font_size_override("font_size", 12)
	vp.add_child(et)
	var foglio := Image.create(1900, 190 * mosse.size() * figure.size(), false, Image.FORMAT_RGBA8)
	var riga := 0
	for f in figure:
		var pth := "res://scenes/personaggi/inquieti/%s.tscn" % f
		var pre := "inq_"
		if not ResourceLoader.exists(pth):
			pth = "res://scenes/personaggi/%s.tscn" % f
			pre = ""
		var n: Node3D = (load(pth) as PackedScene).instantiate()
		vp.add_child(n)
		var ap: AnimationPlayer = n.find_child("Mosse", true, false)
		ap.add_animation_library("boss", load("res://scenes/personaggi/mosse_boss/%s%s.tres" % [pre, f]))
		for m in mosse:
			var an := ap.get_animation("boss/" + m)
			var tempi: Array = [0.0, 0.25, 0.45, 0.6, 0.72, 0.85, 1.0, 1.2, 1.5, an.length]
			if m in ["cammina", "fermo"]:
				tempi = range(10).map(func(i): return an.length * i / 10.0)
			elif an.length > 2.5:
				tempi = [0.0, 0.45, 0.6, 0.75, 0.95, 1.3, 1.5, 1.6, 1.85, 2.5]
			for k in 10:
				ap.play("boss/" + m)
				ap.seek(tempi[k], true)
				ap.pause()
				et.text = "%s %s %.2f%s" % [f.left(9), m, tempi[k], " !" if absf(tempi[k] - 0.6) < 0.01 else ""]
				await process_frame
				await process_frame
				var img := vp.get_texture().get_image()
				img.convert(Image.FORMAT_RGBA8)
				foglio.blit_rect(img, Rect2i(0, 0, 190, 190), Vector2i(k * 190, riga * 190))
			riga += 1
		n.queue_free()
		await process_frame
	foglio.save_png(arg[1])
	print("FOGLIO BOSS OK")
	quit()
