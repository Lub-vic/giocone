extends SceneTree
## Foglio di fotogrammi delle mosse della Cosa (scenes/cosa/cosa.tscn), a istanti esatti: per giudicare la fluidita'.
## Ogni mossa e' una riga di 8 fotogrammi da due lati (tre quarti davanti e di fianco).
## Uso: godot --path godot --script res://scripts/cosa_mosse_foglio.gd -- frusta,impennata [uscita.png]
## Uscita di base: user://cosa_mosse_foglio.png

const SCALA := 2.0
const N := 8
const W := 300
const H := 220


func _initialize() -> void:
	await process_frame
	var arg := OS.get_cmdline_user_args()
	var mosse: PackedStringArray = (arg[0] if arg.size() > 0 else "frusta,impennata").split(",")
	var uscita: String = arg[1] if arg.size() > 1 else "user://cosa_mosse_foglio.png"
	var vp := SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.07, 0.08, 0.09)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.52, 0.56)
	e.ambient_light_energy = 0.5
	env.environment = e
	vp.add_child(env)
	var luna := DirectionalLight3D.new()
	luna.rotation = Vector3(-0.8, 2.3, 0)
	luna.light_energy = 1.3
	luna.shadow_enabled = true
	vp.add_child(luna)
	var suolo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	suolo.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.13, 0.15, 0.12)
	suolo.material_override = sm
	vp.add_child(suolo)
	var cosa: Node3D = (load("res://scenes/cosa/cosa.tscn") as PackedScene).instantiate()
	cosa.scale = Vector3.ONE * SCALA
	vp.add_child(cosa)
	var ap: AnimationPlayer = cosa.get_node("Mosse")
	var cam := Camera3D.new()
	cam.fov = 50
	vp.add_child(cam)
	var et := Label.new()
	et.position = Vector2(6, 4)
	et.add_theme_font_size_override("font_size", 13)
	vp.add_child(et)
	var lati := [[Vector3(15, 6, 13), "3/4"], [Vector3(21, 5, 0.5), "fianco"]]
	var foglio := Image.create(W * N, H * mosse.size() * lati.size(), false, Image.FORMAT_RGBA8)
	var riga := 0
	for nome in mosse:
		var an := ap.get_animation(nome)
		var imp: float = an.get_meta("impatto", -1.0)
		for lato: Array in lati:
			cam.position = lato[0]
			cam.look_at(Vector3(0, 4.0, 0.5))
			for k in N:
				var t := an.length * float(k) / float(N - 1)
				ap.play(nome)
				ap.seek(t, true)
				ap.pause()
				et.text = "%s %s  t %.2f%s" % [nome, lato[1], t, "  IMPATTO" if imp >= 0.0 and absf(t - imp) < an.length / float(N - 1) * 0.5 else ""]
				for i in 3:
					await process_frame
				var img := vp.get_texture().get_image()
				img.convert(Image.FORMAT_RGBA8)
				foglio.blit_rect(img, Rect2i(0, 0, W, H), Vector2i(k * W, riga * H))
			riga += 1
	foglio.save_png(uscita)
	print("FOGLIO MOSSE OK ", uscita)
	quit()
