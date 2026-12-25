extends SceneTree
## Primi piani della Cosa mentre si muove, col materiale del gioco: per vedere se la pelle si strappa o si schiaccia nelle pose.
## Uso: godot --path godot --script res://scripts/cosa_primopiano.gd -- <uscita.png>

const W := 460
const H := 400
const POSE := [["attesa", 0.3], ["corona", 0.45], ["morso", 0.4], ["morso", 0.6], ["frusta", 0.55], ["urlo", 0.55], ["impennata", 0.45], ["cammina", 0.4]]
const VISTE := [[Vector3(9, 5.5, 11), Vector3(0, 4.4, 1.5), 52.0], [Vector3(-10, 5, 7), Vector3(0, 4.4, 0.5), 52.0], [Vector3(8.0, 5.0, 5.0), Vector3(1.8, 5.6, 1.7), 34.0]]


func _initialize() -> void:
	await process_frame
	var vp := SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.2, 0.17, 0.2)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.8, 0.9)
	e.ambient_light_energy = 0.8
	env.environment = e
	vp.add_child(env)
	var luna := DirectionalLight3D.new()
	luna.rotation = Vector3(-0.8, 0.9, 0)
	luna.light_energy = 2.4
	luna.shadow_enabled = true
	vp.add_child(luna)
	var cosa: Node3D = (load("res://scenes/cosa/cosa.tscn") as PackedScene).instantiate()
	cosa.scale = Vector3.ONE * 2.0
	vp.add_child(cosa)
	var mt := ShaderMaterial.new()
	mt.shader = load("res://shaders/disegno.gdshader")
	for k: Array in [["colori_vertici", true], ["boil", 0.0], ["mondo", 1.0], ["luce_k", CosaBoss.LUCE_COSA], ["colori_propri", CosaBoss.COLORI_PROPRI], ["trama", 1.0], ["trama_viva", 1.0]]:
		mt.set_shader_parameter(k[0], k[1])
	(cosa.find_child("Carne", true, false) as MeshInstance3D).material_override = mt
	var ap: AnimationPlayer = cosa.get_node("Mosse")
	var cam := Camera3D.new()
	vp.add_child(cam)
	var foglio := Image.create(W * 4, H * 6, false, Image.FORMAT_RGBA8)
	for i in POSE.size():
		ap.play(POSE[i][0])
		ap.seek(ap.get_animation(POSE[i][0]).length * float(POSE[i][1]), true)
		ap.pause()
		for k in VISTE.size():
			cam.position = VISTE[k][0]
			cam.look_at(VISTE[k][1])
			cam.fov = VISTE[k][2]
			for f in 3:
				await process_frame
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			foglio.blit_rect(img, Rect2i(0, 0, W, H), Vector2i((i % 4) * W, (int(i / 4) * 3 + k) * H))
	foglio.save_png(OS.get_cmdline_user_args()[0])
	print("PRIMOPIANO OK")
	quit()
