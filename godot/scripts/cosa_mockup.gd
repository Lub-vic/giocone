extends SceneTree
## Mockup della COSA (cosa_scultura.gd): quattro vedute su un foglio, con Kilgore accanto per la scala.
## Salva anche la mesh in res://assets/boss/cosa_lowpoly.res. Foglio: user://cosa_mockup.png
## Uso: godot --path godot --script res://scripts/cosa_mockup.gd

const SCALA := 2.2
const W := 900
const HH := 560


func _initialize() -> void:
	await process_frame       # le camere si orientano solo dentro l'albero
	var t0 := Time.get_ticks_msec()
	var liscia := OS.get_cmdline_user_args().has("--liscia")      # prova senza facce: stessa forma, luce morbida
	var pezzi := OS.get_cmdline_user_args().has("--pezzi")        # prova a pezzi netti (cosa_pezzi.gd)
	var mesh: ArrayMesh = CosaPezzi.costruisci() if pezzi else CosaScultura.costruisci(liscia)
	print("COSA costruita in ", Time.get_ticks_msec() - t0, " ms, triangoli ", mesh.surface_get_array_len(0) / 3)
	if not liscia and not pezzi:
		ResourceSaver.save(mesh, "res://assets/boss/cosa_lowpoly.res")
	# camera: [posizione, guarda, fov]
	var viste := [
		[Vector3(13, 3.5, 17), Vector3(0, 5.2, 1.5), 50.0],      # tre quarti davanti, dal basso: come la vede Kilgore
		[Vector3(24, 5.5, 1.0), Vector3(0, 5.2, 0.5), 42.0],     # di fianco
		[Vector3(-16, 10, -15), Vector3(0, 5.0, -0.5), 45.0],    # da dietro, dall'altro lato
		[Vector3(0.01, 36, 7), Vector3(0, 0, 0.8), 36.0],        # dall'alto, come in gioco
	]
	var foglio := Image.create(W * 2, HH * 2, false, Image.FORMAT_RGBA8)
	for k in viste.size():
		var vp := SubViewport.new()
		vp.size = Vector2i(W, HH)
		vp.own_world_3d = true
		vp.msaa_3d = Viewport.MSAA_4X
		root.add_child(vp)
		var env := WorldEnvironment.new()
		var e := Environment.new()
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color(0.07, 0.08, 0.09)
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color(0.45, 0.5, 0.55)
		e.ambient_light_energy = 0.28
		e.fog_enabled = true
		e.fog_light_color = Color(0.12, 0.15, 0.14)
		e.fog_density = 0.02
		e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.environment = e
		vp.add_child(env)
		var luna := DirectionalLight3D.new()
		luna.rotation = Vector3(-0.55, 2.6, 0)      # di controluce: il bordo della sagoma
		luna.light_color = Color(0.75, 0.82, 1.0)
		luna.light_energy = 1.6
		luna.shadow_enabled = true
		vp.add_child(luna)
		var fuoco := OmniLight3D.new()       # una torcia della palude, di lato
		fuoco.position = Vector3(5, 1.2, 8)
		fuoco.light_color = Color(1.0, 0.55, 0.25)
		fuoco.light_energy = 4.0
		fuoco.omni_range = 20
		fuoco.shadow_enabled = true
		vp.add_child(fuoco)
		var suolo := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(80, 80)
		suolo.mesh = pm
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.13, 0.16, 0.12)
		sm.roughness = 1.0
		suolo.material_override = sm
		vp.add_child(suolo)
		var cosa := MeshInstance3D.new()
		cosa.mesh = mesh
		var mm := StandardMaterial3D.new()
		mm.vertex_color_use_as_albedo = true
		mm.vertex_color_is_srgb = true
		mm.roughness = 0.95
		mm.cull_mode = BaseMaterial3D.CULL_DISABLED
		cosa.material_override = mm
		cosa.scale = Vector3.ONE * SCALA
		vp.add_child(cosa)
		var eroe: Node3D = (load("res://scenes/personaggi/eroe.tscn") as PackedScene).instantiate()
		eroe.position = Vector3(3.5, 0, 6.5)
		eroe.rotation.y = PI * 1.15
		eroe.scale = Vector3(1.0, Disegni.ALTEZZA, 1.0) * 1.4
		vp.add_child(eroe)
		var cam := Camera3D.new()
		vp.add_child(cam)
		cam.position = viste[k][0]
		cam.look_at(viste[k][1])
		cam.fov = viste[k][2]
		cam.far = 200
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for i in 4:
			await process_frame
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		foglio.blit_rect(img, Rect2i(0, 0, W, HH), Vector2i((k % 2) * W, (k / 2) * HH))
		vp.queue_free()
	foglio.save_png("user://cosa_mockup_pezzi.png" if pezzi else ("user://cosa_mockup_liscia.png" if liscia else "user://cosa_mockup.png"))
	print("MOCKUP OK")
	quit()
