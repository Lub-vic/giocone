extends SceneTree
## Foglio delle pose chiave della Cosa (scenes/cosa/cosa.tscn): riposo, poi carica e colpo di ogni mossa,
## con Kilgore accanto per la scala; l'ultima casella e' il colpo della corona visto dall'alto, come in gioco.
## Foglio: user://cosa_pose.png.  Uso: godot --path godot --script res://scripts/cosa_pose.gd

const SCALA := 2.2
const W := 640
const HH := 420

const FOTO := [
	["riposo", 0.0, "RIPOSO"],
	["corona", 1.9, "CORONA - carica"], ["corona", 2.6, "CORONA - colpo"],
	["morso", 1.4, "MORSO - carica"], ["morso", 2.07, "MORSO - colpo"],
	["frusta", 1.5, "FRUSTA - carica"], ["frusta", 2.21, "FRUSTA - colpo"],
	["urlo", 1.7, "URLO - carica"], ["urlo", 2.45, "URLO - colpo"],
	["impennata", 2.15, "IMPENNATA - carica"], ["impennata", 2.9, "IMPENNATA - colpo"],
	["corona", 2.6, "CORONA - colpo, dall'alto"],
]


func _initialize() -> void:
	await process_frame
	var vp := SubViewport.new()
	vp.size = Vector2i(W, HH)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.07, 0.08, 0.09)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.45, 0.5, 0.55)
	e.ambient_light_energy = 0.32
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	vp.add_child(env)
	var luna := DirectionalLight3D.new()
	luna.rotation = Vector3(-0.7, 2.3, 0)
	luna.light_color = Color(0.75, 0.82, 1.0)
	luna.light_energy = 1.5
	luna.shadow_enabled = true
	vp.add_child(luna)
	var fuoco := OmniLight3D.new()
	fuoco.position = Vector3(6, 1.5, 9)
	fuoco.light_color = Color(1.0, 0.55, 0.25)
	fuoco.light_energy = 4.0
	fuoco.omni_range = 22
	vp.add_child(fuoco)
	var suolo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	suolo.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.13, 0.16, 0.12)
	suolo.material_override = sm
	vp.add_child(suolo)
	var cosa: Node3D = (load("res://scenes/cosa/cosa.tscn") as PackedScene).instantiate()
	cosa.scale = Vector3.ONE * SCALA
	vp.add_child(cosa)
	var ap: AnimationPlayer = cosa.get_node("Mosse")
	var eroe: Node3D = (load("res://scenes/personaggi/eroe.tscn") as PackedScene).instantiate()
	eroe.position = Vector3(4.0, 0, 8.5)
	eroe.rotation.y = PI * 1.15
	eroe.scale = Vector3(1.0, Disegni.ALTEZZA, 1.0) * 1.4
	vp.add_child(eroe)
	var cam := Camera3D.new()
	cam.fov = 50
	cam.far = 200
	vp.add_child(cam)
	var etichetta := Label.new()
	etichetta.position = Vector2(12, 8)
	etichetta.add_theme_font_size_override("font_size", 22)
	etichetta.add_theme_color_override("font_color", Color(0.9, 0.88, 0.8))
	vp.add_child(etichetta)
	var cols := 4
	var foglio := Image.create(W * cols, HH * 3, false, Image.FORMAT_RGBA8)
	for k in FOTO.size():
		var f: Array = FOTO[k]
		ap.play(f[0])
		ap.seek(f[1], true)
		ap.pause()
		etichetta.text = f[2]
		if k == FOTO.size() - 1:
			cam.position = Vector3(0.01, 34, 6)
			cam.look_at(Vector3(0, 0, 1))
		else:
			cam.position = Vector3(19, 6.5, 13)
			cam.look_at(Vector3(0, 4.6, 0.5))
		for i in 4:
			await process_frame
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		foglio.blit_rect(img, Rect2i(0, 0, W, HH), Vector2i((k % cols) * W, (k / cols) * HH))
	foglio.save_png("user://cosa_pose.png")
	print("POSE OK")
	quit()
