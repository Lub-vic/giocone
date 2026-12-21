extends Node3D
## MOCKUP del Falciatore: la scena scenes/falciatore/mockup.tscn (F6) lo mostra accanto a Kilgore e lo fa girare piano.
## Con -- --foglio salva user://falciatore_*.png (quattro lati e il volto) ed esce.

const MOSSE := ["attesa", "cammina", "taglio", "salto", "cartelle", "morte"]
const TITOLI := {"attesa": "ATTESA", "cammina": "CAMMINA", "taglio": "MEZZALUNA (ci si butta a terra)", "salto": "SALTO NEL TEMPO", "cartelle": "LE CARTELLE (fase finale)", "morte": "LA FINE"}
var fig: Node3D
var ap: AnimationPlayer
var scritta: Label
var sola := ""
var giro := 0
var t := 0.0


func _ready() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = Vector2i(1280, 720)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.07, 0.07, 0.10)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.4, 0.44, 0.6)
	e.ambient_light_energy = 0.4
	e.fog_enabled = true
	e.fog_light_color = Color(0.12, 0.10, 0.12)
	e.fog_density = 0.02
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.8
	e.glow_bloom = 0.05
	e.glow_hdr_threshold = 0.85
	env.environment = e
	add_child(env)
	var luna := DirectionalLight3D.new()
	luna.rotation = Vector3(-0.75, PI + 0.85, 0)
	luna.light_color = Color(0.75, 0.8, 1.0)
	luna.light_energy = 2.4
	luna.shadow_enabled = true
	add_child(luna)
	var taglio := DirectionalLight3D.new()
	taglio.rotation = Vector3(-0.35, -0.7, 0)
	taglio.light_color = Color(0.6, 0.66, 0.82)
	taglio.light_energy = 0.6
	add_child(taglio)
	var suolo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 30)
	suolo.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.09, 0.08, 0.08)
	sm.roughness = 1.0
	suolo.material_override = sm
	add_child(suolo)
	fig = (load("res://scenes/falciatore/falciatore.tscn") as PackedScene).instantiate()
	fig.position = Vector3(1.6, 0, 0)
	fig.rotation.y = PI + 0.55
	add_child(fig)
	ap = fig.get_node("Mosse")
	scritta = Label.new()
	scritta.position = Vector2(14, 10)
	var cl := CanvasLayer.new()
	cl.add_child(scritta)
	add_child(cl)
	var eroe: Node3D = (load("res://scenes/personaggi/eroe.tscn") as PackedScene).instantiate()
	eroe.position = Vector3(-2.6, 0, 0)
	eroe.rotation.y = PI * 0.5
	eroe.scale = Vector3(1.0, Disegni.ALTEZZA, 1.0) * 1.4
	add_child(eroe)
	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(Vector3(-0.4, 2.4, 9.5), Vector3(-0.2, 1.9, 0))
	cam.fov = 40
	cam.current = true
	if OS.get_cmdline_user_args().has("--foglio"):
		_foglio()
	else:
		_suona(MOSSE[0])


func _suona(nome: String) -> void:
	ap.play(nome, 0.0)
	ap.seek(0.0, true)
	t = 0.0
	scritta.text = "IL FALCIATORE  -  %s\n1-6 una mossa, 0 tutte" % TITOLI[nome]


func _process(dt: float) -> void:
	if OS.get_cmdline_user_args().has("--foglio"):
		return
	t += dt
	var nome := sola if sola != "" else str(MOSSE[giro])
	var lung := ap.get_animation(nome).length
	var giri := 2.0 if ap.get_animation(nome).loop_mode != Animation.LOOP_NONE else 1.0
	fig.rotation.y = PI * 0.5 + 0.5
	if t >= lung * giri + 0.5:
		if sola == "":
			giro = (giro + 1) % MOSSE.size()
		_suona(sola if sola != "" else str(MOSSE[giro]))


func _unhandled_key_input(ev: InputEvent) -> void:
	if not ev.pressed:
		return
	var k: int = (ev as InputEventKey).keycode - KEY_0
	if k == 0:
		sola = ""
		giro = 0
		_suona(MOSSE[0])
	elif k >= 1 and k <= MOSSE.size():
		sola = MOSSE[k - 1]
		_suona(sola)


func _foglio() -> void:
	var cam := get_viewport().get_camera_3d()
	fig.position = Vector3.ZERO
	get_child(get_child_count() - 2).visible = false      # Kilgore resta fuori: qui conta solo la figura
	fig.rotation.y = PI
	var istanti := {"attesa": [0.0, 0.7, 1.4, 2.1], "cammina": [0.0, 0.35, 0.7, 1.05], "taglio": [0.0, 0.6, 0.9, 1.05, 1.3, 1.9], "salto": [0.0, 0.45, 0.62, 0.9, 1.3, 1.7], "cartelle": [0.0, 0.3, 0.6, 0.9], "morte": [0.0, 0.5, 1.3, 2.3, 3.4]}
	for nome: String in istanti:
		var lista: Array = istanti[nome]
		var tela: Image = null
		for i in lista.size():
			ap.play(nome)
			ap.seek(lista[i], true)
			ap.pause()
			scritta.text = "%s  %.2f s" % [TITOLI[nome], lista[i]]
			cam.fov = 44
			cam.look_at_from_position(Vector3(0, 2.3, 9.5), Vector3(-0.3, 1.9, 0))
			for f in 4:
				await get_tree().process_frame
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGBA8)
			im = im.get_region(Rect2i(240, 60, 800, 600))
			im.resize(400, 300)
			if tela == null:
				tela = Image.create(1200, 300 * ((lista.size() + 2) / 3), false, Image.FORMAT_RGBA8)
			tela.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i((i % 3) * 400, (i / 3) * 300))
		tela.save_png("user://falciatore_mossa_%s.png" % nome)
	ap.stop()
	scritta.text = ""
	var angoli := {"fronte": 0.0, "tre_quarti": 0.8, "lato": PI * 0.5, "retro": PI + 0.4}
	var foglio := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	var i := 0
	for nome: String in angoli:
		fig.rotation.y = float(angoli[nome]) + PI * 0.5
		cam.look_at_from_position(Vector3(0, 2.4, 8.2), Vector3(0, 2.0, 0))
		for f in 5:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		print("VIEW ", img.get_size())
		img.convert(Image.FORMAT_RGBA8)
		img.save_png("user://falciatore_%s.png" % nome)
		i += 1
	fig.rotation.y = PI * 0.5 + 0.8
	var testa: Node3D = fig.get_node("Bacino/Vita/Torace/Collo/Testa")
	cam.fov = 18
	var avanti := Vector3(cos(fig.rotation.y), 0, -sin(fig.rotation.y))
	var latoc := Vector3(avanti.z, 0, -avanti.x)
	cam.look_at_from_position(testa.global_position + avanti * 3.0 + latoc * 0.9 + Vector3(0, -0.5, 0), testa.global_position + avanti * 0.3 + Vector3(0, -0.1, 0))
	for f in 5:
		await get_tree().process_frame
	var v := get_viewport().get_texture().get_image()
	v.save_png("user://falciatore_volto.png")
	print("FALCIATORE FOGLI OK")
	get_tree().quit()
