extends SceneTree
## Video delle mosse della Cosa (scenes/cosa/cosa.tscn): attesa, poi le cinque mosse una dopo l'altra, con Kilgore accanto.
## Salva anche un foglio di fotogrammi intermedi (user://cosa_video_fotogrammi.png) per controllare i passaggi fra le chiavi.
## Uso: godot --path godot --resolution 1280x720 --write-movie <file.avi> --fixed-fps 30 --script res://scripts/cosa_video.gd

const SCALA := 2.2
const MOSSE := ["corona", "morso", "frusta", "urlo", "impennata"]

var ap: AnimationPlayer
var etichetta: Label


func _initialize() -> void:
	await process_frame
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.07, 0.08, 0.09)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.45, 0.5, 0.55)
	e.ambient_light_energy = 0.32
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	root.add_child(env)
	var luna := DirectionalLight3D.new()
	luna.rotation = Vector3(-0.7, 2.3, 0)
	luna.light_color = Color(0.75, 0.82, 1.0)
	luna.light_energy = 1.5
	luna.shadow_enabled = true
	root.add_child(luna)
	var fuoco := OmniLight3D.new()
	fuoco.position = Vector3(6, 1.5, 9)
	fuoco.light_color = Color(1.0, 0.55, 0.25)
	fuoco.light_energy = 4.0
	fuoco.omni_range = 22
	root.add_child(fuoco)
	var suolo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	suolo.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.13, 0.16, 0.12)
	suolo.material_override = sm
	root.add_child(suolo)
	var cosa: Node3D = (load("res://scenes/cosa/cosa.tscn") as PackedScene).instantiate()
	cosa.scale = Vector3.ONE * SCALA
	root.add_child(cosa)
	ap = cosa.get_node("Mosse")
	var eroe: Node3D = (load("res://scenes/personaggi/eroe.tscn") as PackedScene).instantiate()
	eroe.position = Vector3(4.0, 0, 8.5)
	eroe.rotation.y = PI * 1.15
	eroe.scale = Vector3(1.0, Disegni.ALTEZZA, 1.0) * 1.4
	root.add_child(eroe)
	var cam := Camera3D.new()
	cam.fov = 50
	cam.far = 200
	root.add_child(cam)
	cam.position = Vector3(19, 6.5, 13)
	cam.look_at(Vector3(0, 4.6, 0.5))
	etichetta = Label.new()
	etichetta.position = Vector2(20, 14)
	etichetta.add_theme_font_size_override("font_size", 26)
	etichetta.add_theme_color_override("font_color", Color(0.9, 0.88, 0.8))
	root.add_child(etichetta)

	if OS.get_cmdline_user_args().has("--cammina"):
		await _cammina(cosa, cam, eroe)
		quit()
		return
	var foglio := Image.create(320 * 6, 180 * 5, false, Image.FORMAT_RGBA8)
	etichetta.text = "ATTESA"
	ap.play("attesa")
	await create_timer(3.2).timeout
	for m in MOSSE.size():
		etichetta.text = MOSSE[m].to_upper()
		ap.play(MOSSE[m], 0.25)
		var an := ap.get_animation(MOSSE[m])
		var durata := an.length
		var impatto: float = an.get_meta("impatto", -1.0)
		var base := cam.position
		var t := 0.0
		var k := 0
		while t < durata:
			await process_frame
			t += 1.0 / 30.0
			# all'impatto la camera trema, come sara' nello scontro
			var sh := 0.0 if impatto < 0.0 or t < impatto else 0.45 * exp(-(t - impatto) * 6.0)
			cam.position = base + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-0.5, 0.5)) * sh
			if k < 6 and t >= durata * (k + 1) / 6.0:          # sei fotogrammi intermedi per mossa, per il foglio
				var img := root.get_texture().get_image()
				img.resize(320, 180, Image.INTERPOLATE_BILINEAR)
				img.convert(Image.FORMAT_RGBA8)
				foglio.blit_rect(img, Rect2i(0, 0, 320, 180), Vector2i(k * 320, m * 180))
				k += 1
		cam.position = base
		etichetta.text = "ATTESA"
		ap.play("attesa", 0.4)
		await create_timer(1.2).timeout
	foglio.save_png("user://cosa_video_fotogrammi.png")
	print("VIDEO OK")
	quit()


## la camminata: prima un giro sul posto di fianco (foglio di 8 fotogrammi), poi attraversa il campo verso Kilgore
func _cammina(cosa: Node3D, cam: Camera3D, eroe: Node3D) -> void:
	var v: float = cosa.get_meta("velocita_passo", 0.5) * SCALA
	var ciclo := ap.get_animation("cammina").length
	etichetta.text = "CAMMINA"
	cam.position = Vector3(24, 5.0, 1.0)
	cam.look_at(Vector3(0, 4.2, 0.5))
	ap.play("cammina")
	var foglio := Image.create(480 * 4, 270 * 2, false, Image.FORMAT_RGBA8)
	for k in 8:
		await create_timer(ciclo / 8.0).timeout
		var img := root.get_texture().get_image()
		img.resize(480, 270, Image.INTERPOLATE_BILINEAR)
		img.convert(Image.FORMAT_RGBA8)
		foglio.blit_rect(img, Rect2i(0, 0, 480, 270), Vector2i((k % 4) * 480, (k / 4) * 270))
	foglio.save_png("user://cosa_cammina_fotogrammi.png")
	# poi avanza davvero, la camera la segue di tre quarti; Kilgore l'aspetta piu' avanti
	cosa.position = Vector3(0, 0, -16)
	eroe.position = Vector3(5, 0, 14)
	eroe.rotation.y = PI
	var passi := int(ciclo * 4.0 * 30.0)
	for f in passi:
		cosa.position.z += v / 30.0
		cam.position = cosa.position + Vector3(17, 6.0, 9.0)
		cam.look_at(cosa.position + Vector3(0, 4.0, 2.0))
		await process_frame
	print("CAMMINA OK, velocita' ", v, " m/s")
