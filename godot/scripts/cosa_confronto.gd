extends SceneTree
## Tavola prima/dopo della Cosa nella luce del gioco: a sinistra la mesh data (o quella di ora), a destra cosa_carne.gd.
## Uso: godot --path godot --script res://scripts/cosa_confronto.gd -- <vecchia.res> <uscita.png> [zoom]

const W := 800
const HH := 520


func _initialize() -> void:
	await process_frame
	var l: Array = CosaBoss.LUCI_CIELO[CosaBoss.cielo]
	var arg := OS.get_cmdline_user_args()
	var vecchia: ArrayMesh = load(arg[0])
	var nuova := CosaCarne.crea().mesh()
	var viste := [
		[Vector3(7.0, 3.0, 11.0), Vector3(0, 3.0, 1.5), 50.0],       # davanti, un po' di lato, dal basso
		[Vector3(1.6, 3.2, 6.2), Vector3(0.2, 3.0, 2.6), 34.0],      # la testa da vicino
		[Vector3(-9.0, 4.5, 3.0), Vector3(0, 2.8, 0.2), 48.0],       # di fianco, dal lato opposto
	]
	if arg.has("zoom"):
		viste = [
			[Vector3(3.4, 5.6, 4.6), Vector3(1.4, 4.9, 1.3), 40.0],      # la testa capovolta
			[Vector3(-4.6, 4.8, 3.4), Vector3(-0.6, 4.1, 0.7), 44.0],      # il fianco e l uomo assimilato
			[Vector3(-2.6, 2.6, 6.6), Vector3(0.2, 3.0, 3.6), 44.0],      # la testa del cane dall altro lato
			[Vector3(5.0, 8.6, 2.6), Vector3(0.4, 6.6, 0.6), 46.0],      # le braccia
		]
	var foglio := Image.create(W * 2, HH * viste.size(), false, Image.FORMAT_RGBA8)
	for col in 2:
		var mesh: ArrayMesh = nuova if col == 1 else vecchia
		print("COSA ", "nuova" if col == 1 else "di ora", " triangoli ", mesh.surface_get_array_len(0) / 3)
		for k in viste.size():
			var vp := SubViewport.new()
			vp.size = Vector2i(W, HH)
			vp.own_world_3d = true
			vp.msaa_3d = Viewport.MSAA_4X
			root.add_child(vp)
			var sky := Sky.new()
			var sm := ShaderMaterial.new()
			sm.shader = load("res://shaders/cielo_conca.gdshader")
			sm.set_shader_parameter("tipo", CosaBoss.cielo)
			sm.set_shader_parameter("alto", l[6] as Color)
			sm.set_shader_parameter("orizzonte", l[7] as Color)
			sky.sky_material = sm
			sky.process_mode = Sky.PROCESS_MODE_REALTIME
			var env := WorldEnvironment.new()
			var e := Environment.new()
			e.background_mode = Environment.BG_SKY
			e.sky = sky
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color(0.3, 0.3, 0.45)
			e.ambient_light_energy = 0.25
			e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
			env.environment = e
			vp.add_child(env)
			var sole := DirectionalLight3D.new()
			sole.rotation_degrees = Vector3(float(l[0]), float(l[1]), 0)
			sole.light_color = l[2] as Color
			sole.light_energy = float(l[3])
			sole.shadow_enabled = true
			vp.add_child(sole)
			var riemp := DirectionalLight3D.new()
			riemp.rotation_degrees = Vector3(-38, 0, 0)
			riemp.light_color = l[4] as Color
			riemp.light_energy = float(l[5])
			vp.add_child(riemp)
			var suolo := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(120, 120)
			suolo.mesh = pm
			var gm := StandardMaterial3D.new()
			gm.albedo_color = Color(0.05, 0.04, 0.05)
			gm.roughness = 1.0
			suolo.material_override = gm
			vp.add_child(suolo)
			var cosa := MeshInstance3D.new()
			cosa.mesh = mesh
			var mt := ShaderMaterial.new()
			mt.shader = load("res://shaders/disegno.gdshader")
			mt.set_shader_parameter("colori_vertici", true)
			mt.set_shader_parameter("boil", 0.0)
			mt.set_shader_parameter("mondo", 1.0)
			mt.set_shader_parameter("luce_k", CosaBoss.LUCE_COSA)
			mt.set_shader_parameter("bordo_luce", CosaBoss.BORDO)
			mt.set_shader_parameter("colori_propri", CosaBoss.COLORI_PROPRI)
			mt.set_shader_parameter("dramma", CosaBoss.DRAMMA)
			mt.set_shader_parameter("trama", 1.0)
			mt.set_shader_parameter("trama_viva", 1.0 if col == 1 else 0.0)
			cosa.material_override = mt
			cosa.scale = Vector3.ONE * 1.6
			vp.add_child(cosa)
			if arg.has("chiara"):
				e.ambient_light_energy = 1.6
				e.ambient_light_color = Color(0.8, 0.8, 0.85)
				riemp.light_color = Color.WHITE
				riemp.light_energy = 1.3
				riemp.rotation_degrees = Vector3(-35, 40, 0)
			var eroe: Node3D = (load("res://scenes/personaggi/eroe.tscn") as PackedScene).instantiate()
			eroe.position = Vector3(2.6, 0, 8.2)
			eroe.rotation.y = PI * 1.1
			eroe.scale = Vector3(1.0, Disegni.ALTEZZA, 1.0) * 1.4
			vp.add_child(eroe)
			var cam := Camera3D.new()
			vp.add_child(cam)
			cam.position = viste[k][0]
			cam.look_at(viste[k][1])
			cam.fov = viste[k][2]
			cam.far = 300
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			for i in 5:
				await process_frame
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			foglio.blit_rect(img, Rect2i(0, 0, W, HH), Vector2i(col * W, k * HH))
			vp.queue_free()
	foglio.save_png(arg[1])
	print("CONFRONTO OK")
	quit()
