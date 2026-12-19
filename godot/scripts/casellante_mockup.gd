extends Node3D
## MOCKUP del Casellante: la scena scenes/casellante/mockup.tscn (F6 in Godot) fa girare le sue mosse accanto a Kilgore.
## Tasti 1-5 = una mossa sola, 0 = tutte di seguito. Con -- --foglio salva i fotogrammi in user://casellante_*.png ed esce.

const MOSSE := ["antico", "trasforma", "attesa", "cammina", "spazzata", "mazzata", "pedaggio", "cannone"]
const TITOLI := {"cannone": "CANNONE (ci si ripara o si salta)", "antico": "IL GABELLIERE", "trasforma": "IL TEMPO LO SOSTITUISCE", "attesa": "ATTESA", "cammina": "CAMMINA", "spazzata": "SPAZZATA BASSA (si salta)",
	"mazzata": "MAZZATA (ci si sposta)", "pedaggio": "PEDAGGIO (biglietti affilati)"}

var ap: AnimationPlayer
var mondo: Environment
var bn: ShaderMaterial
var scritta: Label
var sola := ""
var giro := 0
var t := 0.0


func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.10, 0.09, 0.13)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.45, 0.48, 0.6)
	e.ambient_light_energy = 0.45
	e.fog_enabled = true
	e.fog_light_color = Color(0.14, 0.11, 0.13)
	e.fog_density = 0.012
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	mondo = e
	e.glow_enabled = true
	e.glow_intensity = 0.8
	e.glow_bloom = 0.05
	e.glow_hdr_threshold = 0.85
	add_child(env)
	var luna := DirectionalLight3D.new()
	luna.rotation = Vector3(-0.75, PI + 0.85, 0)
	luna.light_color = Color(0.75, 0.8, 1.0)
	luna.light_energy = 2.4
	luna.shadow_enabled = true
	add_child(luna)
	var taglio := DirectionalLight3D.new()      # il controluce: stacca la sagoma dal fondo
	taglio.rotation = Vector3(-0.35, -0.7, 0)
	taglio.light_color = Color(0.75, 0.62, 0.55)
	taglio.light_energy = 0.9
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

	var c: Node3D = (load("res://scenes/casellante/casellante.tscn") as PackedScene).instantiate()
	c.position = Vector3(2.0, 0, 0)
	c.rotation.y = PI + 0.55       # guarda verso Kilgore, a sinistra, di tre quarti verso la camera
	add_child(c)
	ap = c.get_node("Mosse")
	var eroe: Node3D = (load("res://scenes/personaggi/eroe.tscn") as PackedScene).instantiate()
	eroe.position = Vector3(-3.6, 0, 0)
	eroe.rotation.y = PI * 0.5
	eroe.scale = Vector3(1.0, Disegni.ALTEZZA, 1.0) * 1.4
	add_child(eroe)

	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(Vector3(-0.7, 3.8, 12.6), Vector3(-0.3, 2.95, 0))
	cam.fov = 40
	cam.current = true
	var filtro := CanvasLayer.new()
	filtro.layer = 0
	var velo := ColorRect.new()
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bn = ShaderMaterial.new()
	bn.shader = load("res://shaders/bn_neon.gdshader")
	velo.material = bn
	filtro.add_child(velo)
	add_child(filtro)
	scritta = Label.new()
	scritta.position = Vector2(14, 10)
	var cl := CanvasLayer.new()
	cl.layer = 2
	cl.add_child(scritta)
	add_child(cl)

	if OS.get_cmdline_user_args().has("--foglio"):
		_foglio()
	else:
		_suona(MOSSE[0])


func _suona(nome: String) -> void:
	ap.play(nome, 0.0)
	ap.seek(0.0, true)
	t = 0.0
	scritta.text = "IL CASELLANTE  -  %s\n1-8 una mossa, 0 tutte" % TITOLI[nome]


## lo scontro e' in bianco e nero: i colori se ne vanno con la prima scheggia (e torneranno quando muore)
func _colore(nome: String, a: float) -> void:
	var pieno := nome == "antico" or (nome == "trasforma" and a < 1.2)
	bn.set_shader_parameter("bn", 0.0 if pieno else 1.0)


func _process(dt: float) -> void:
	if ap.current_animation != "":
		_colore(ap.current_animation, ap.current_animation_position)
	if OS.get_cmdline_user_args().has("--foglio"):
		return
	t += dt
	var nome := sola if sola != "" else str(MOSSE[giro])
	var lung := ap.get_animation(nome).length
	var giri := 2.0 if ap.get_animation(nome).loop_mode != Animation.LOOP_NONE else 1.0
	if t >= lung * giri + 0.4:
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


## un foglio per mossa: quattro istanti
func _foglio() -> void:
	var istanti := {"cannone": [0.7, 1.35, 1.55, 1.85], "antico": [0.0, 1.8], "trasforma": [1.0, 1.5, 2.4, 3.25, 3.6, 4.6, 5.35, 7.5], "attesa": [0.0, 1.6], "cammina": [0.0, 0.45, 0.9, 1.35], "spazzata": [0.9, 1.3, 1.38, 1.6],
		"mazzata": [0.9, 1.35, 1.42, 1.8], "pedaggio": [0.8, 1.55, 1.9, 2.15]}
	for nome: String in istanti:
		var foglio: Image = null
		var lista: Array = istanti[nome]
		for i in lista.size():
			ap.play(nome)
			ap.seek(lista[i], true)
			ap.pause()
			_colore(nome, lista[i])
			scritta.text = "%s  %.2f s" % [TITOLI[nome], lista[i]]
			for f in 4:
				await get_tree().process_frame
			var img := get_viewport().get_texture().get_image()
			img = img.get_region(Rect2i(img.get_width() / 10, img.get_height() / 8, img.get_width() * 8 / 10, img.get_height() * 3 / 4))
			img.convert(Image.FORMAT_RGBA8)
			if foglio == null:
				foglio = Image.create(img.get_width() * 2, img.get_height() * ((lista.size() + 1) / 2), false, Image.FORMAT_RGBA8)
			foglio.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i((i % 2) * img.get_width(), (i / 2) * img.get_height()))
		foglio.save_png("user://casellante_%s.png" % nome)
	# i volti da vicino
	var cam := get_viewport().get_camera_3d()
	cam.fov = 16
	var due: Image = null
	for i in 2:
		ap.play(["antico", "attesa"][i])
		ap.seek(1.0, true)
		ap.pause()
		_colore(["antico", "attesa"][i], 1.0)
		scritta.text = ""
		for k in 3:
			await get_tree().process_frame
		var testa: Node3D = ap.get_parent().get_node("Bacino/Vita/Torace/Collo/Testa")
		cam.look_at_from_position(testa.global_position + Vector3(-4.5, 0.4, 8.0), testa.global_position + Vector3(0, 0.3, 0))
		for k in 4:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img = img.get_region(Rect2i(img.get_width() / 4, 0, img.get_width() / 2, img.get_height()))
		img.convert(Image.FORMAT_RGBA8)
		if due == null:
			due = Image.create(img.get_width() * 2, img.get_height(), false, Image.FORMAT_RGBA8)
		due.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(i * img.get_width(), 0))
	due.save_png("user://casellante_volto.png")
	print("CASELLANTE FOGLI OK")
	get_tree().quit()
