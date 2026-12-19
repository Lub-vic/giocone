extends SceneTree
## PROVA (15 dic): lo scontro con la Cosa a FASI, dal nascosto al rivelato, nella tana fra le radici.
## 1 NASCOSTA: sta nelle pareti e sotto il fango, escono solo pezzi (braccia dal fango, la testa dalle radici).
## 2 SI FA LARGO: sfonda le radici con mezzo corpo; la si vede a tratti, nel lampo verde della frattura.
## 3 INTERA: fuori tutta, alla luce piena.
## Camera da cinema: prospettica, bassa, orizzonte storto, angolo diverso per scatto, buio vero, la luce attorno a Kilgore. Solo scatti fermi.
## Foglio: user://cosa_fasi.png.  Uso: godot --path godot --script res://scripts/cosa_fasi.gd

const SCALA := 2.0
const W := 640
const HH := 400
const ELEV := 35.0
const YAW := 45.0
const EROE := Vector3(1.0, 0, 5.0)

# [titolo, mossa, istante, posizione Cosa, girata, luna, lampo verde, mira, (non usato), breccia, camera [giro, alzo, distanza, fov, rollio]]
const SCATTI := [
	["1 NASCOSTA - le braccia escono dal fango", "corona", -0.9, Vector3(0.5, -8.0, 1.0), 200.0, 0.45, 0.0, Vector3(1, 1, 3), 14.0, false, [15.0, 12.0, 15.0, 34.0, 9.0]],
	["1 NASCOSTA - la testa sporge dalle radici", "morso", 0.0, Vector3(-11.0, -0.8, -11.0), 45.0, 0.45, 0.8, Vector3(-7.5, 2.5, -7.5), 16.0, false, [75.0, 14.0, 13.0, 36.0, -11.0]],
	["2 SI FA LARGO - sfonda le radici, al buio", "impennata", 0.0, Vector3(-8.6, -0.4, -8.6), 45.0, 0.4, 0.0, Vector3(-4, 2.5, -4), 18.0, true, [25.0, 5.0, 17.0, 42.0, 13.0]],
	["2 SI FA LARGO - nel lampo della frattura", "urlo", 0.0, Vector3(-8.6, -0.4, -8.6), 45.0, 0.4, 7.0, Vector3(-4, 2.5, -4), 18.0, true, [62.0, 9.0, 19.0, 38.0, -8.0]],
	["3 INTERA - fuori tutta", "corona", -0.9, Vector3(-2.0, 0.0, -2.5), 30.0, 1.5, 1.5, Vector3(-0.5, 6.5, 0.5), 21.0, true, [12.0, 20.0, 40.0, 36.0, 7.0]],
	["3 INTERA - l'impennata", "impennata", 0.0, Vector3(-2.0, 0.0, -2.5), 30.0, 1.5, 1.5, Vector3(0, 4, 0), 21.0, true, [40.0, 3.0, 19.0, 46.0, -13.0]],
]

var vp: SubViewport
var set_root: Node3D
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	await process_frame
	vp = SubViewport.new()
	vp.size = Vector2i(W, HH)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.35, 0.4, 0.5)
	e.ambient_light_energy = 0.08
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	vp.add_child(env)
	var luna := DirectionalLight3D.new()
	luna.light_color = Color(0.86, 0.88, 1.0)
	luna.shadow_enabled = true
	luna.rotation = Vector3(deg_to_rad(-42), deg_to_rad(YAW + 40.0), 0)
	vp.add_child(luna)
	var verde := OmniLight3D.new()
	verde.position = Vector3(-6, 0.8, -9)
	verde.light_color = Color(0.4, 1.0, 0.6)
	verde.omni_range = 16
	vp.add_child(verde)
	var alone := OmniLight3D.new()      # la luce attorno a Kilgore
	alone.position = EROE + Vector3(0, 2.2, 0)
	alone.light_color = Color(1.0, 0.82, 0.6)
	alone.light_energy = 3.0
	alone.omni_range = 9.0
	alone.shadow_enabled = true
	vp.add_child(alone)
	set_root = Node3D.new()
	vp.add_child(set_root)
	rng.seed = 7
	var breccia_fatta := -1
	var cosa: Node3D = (load("res://scenes/cosa/cosa.tscn") as PackedScene).instantiate()
	cosa.scale = Vector3.ONE * SCALA
	vp.add_child(cosa)
	var ap: AnimationPlayer = cosa.get_node("Mosse")
	var eroe: Node3D = (load("res://scenes/personaggi/eroe.tscn") as PackedScene).instantiate()
	eroe.position = EROE
	eroe.scale = Vector3(1.0, Disegni.ALTEZZA, 1.0) * 1.4
	vp.add_child(eroe)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.far = 300
	vp.add_child(cam)
	var etichetta := Label.new()
	etichetta.position = Vector2(10, 6)
	etichetta.add_theme_font_size_override("font_size", 18)
	etichetta.add_theme_color_override("font_color", Color(0.95, 0.92, 0.82))
	vp.add_child(etichetta)
	var foglio := Image.create(W * 2, HH * 3, false, Image.FORMAT_RGBA8)
	for k in SCATTI.size():
		var s: Array = SCATTI[k]
		if int(bool(s[9])) != breccia_fatta:      # il muro di radici: intero, poi con la breccia
			breccia_fatta = int(bool(s[9]))
			set_root.free()
			set_root = Node3D.new()
			vp.add_child(set_root)
			rng.seed = 7
			_set_tana(bool(s[9]))
		var an := ap.get_animation(s[1])
		ap.play(s[1])
		ap.seek(clampf(float(an.get_meta("impatto", 2.0)) + float(s[2]), 0.0, an.length), true)
		ap.pause()
		cosa.position = s[3]
		cosa.rotation.y = deg_to_rad(float(s[4]))
		luna.light_energy = s[5]
		verde.light_energy = s[6]
		var verso := cosa.position - EROE
		eroe.rotation.y = atan2(verso.x, verso.z)
		var c: Array = s[10]
		var yaw := deg_to_rad(float(c[0]))
		var el := deg_to_rad(float(c[1]))
		var mira: Vector3 = s[7]
		cam.fov = float(c[3])
		cam.position = mira + Vector3(sin(yaw) * cos(el), sin(el), cos(yaw) * cos(el)) * float(c[2])
		cam.look_at(mira)
		cam.rotate_object_local(Vector3(0, 0, 1), deg_to_rad(float(c[4])))      # orizzonte storto
		etichetta.text = s[0]
		for i in 5:
			await process_frame
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		foglio.blit_rect(img, Rect2i(0, 0, W, HH), Vector2i((k % 2) * W, (k / 2) * HH))
	foglio.save_png("user://cosa_fasi.png")
	print("FASI OK")
	quit()


func _mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	return m


func _metti_mesh(b: W3DBuilder) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = b.mesh()
	mi.material_override = _mat()
	set_root.add_child(mi)


func _disco(col: Color, r: float, at: Vector3, alto := 0.05) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = alto
	cm.radial_segments = 40
	mi.mesh = cm
	mi.position = at
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 1.0
	mi.material_override = m
	set_root.add_child(mi)


## la tana: suolo di fango (spesso: sotto si nasconde la Cosa), radici a parete e tetto basso in fondo, una breccia
## a nord-ovest dove la Cosa sfonda, monconi spezzati, i corpi presi dal cane fra le radici, il fango che ribolle
func _set_tana(breccia: bool) -> void:
	_disco(Color(0.045, 0.04, 0.032), 17.0, Vector3(0, -6.0, 0), 12.0)      # il fango e' alto: copre cio' che sta sotto
	var b := W3DBuilder.new()
	var legno := Color(0.075, 0.058, 0.042)
	for i in 50:
		var a := TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / 50.0
		var verso_camera := sin(a + deg_to_rad(YAW)) > 0.3
		var R := rng.randf_range(11.5, 14.0)
		var h := rng.randf_range(1.0, 2.2) if verso_camera else rng.randf_range(4.0, 8.5)
		var dentro := rng.randf_range(0.55, 0.75) if not verso_camera else 0.85
		var a2 := a + rng.randf_range(-0.35, 0.35)
		var pts: Array = []
		var rr: Array = []
		var g := rng.randf_range(0.35, 0.85)
		for q in 7:
			var f := float(q) / 6.0
			var aa := lerpf(a, a2, f)
			var rad := R * lerpf(1.0, dentro, sin(f * PI) * 0.9 + f * 0.1)
			var y := h * sin(f * PI) + rng.randf_range(-0.3, 0.3)
			pts.append(Vector3(cos(aa) * rad + rng.randf_range(-0.3, 0.3), maxf(y, 0.0), sin(aa) * rad + rng.randf_range(-0.3, 0.3)))
			rr.append(g * lerpf(1.3, 0.5, f))
		b.tubo(pts, rr, 7, legno.lightened(rng.randf_range(0.0, 0.06)), 0.18)
	for i in 9:       # monconi spezzati
		var p := Vector3(rng.randf_range(-8, 2), 0, rng.randf_range(-7, -1))
		var top := p + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(0.8, 2.4), rng.randf_range(-0.6, 0.6))
		b.tubo([p, top], [0.45, 0.3], 6, legno)
		b.shard(top, top + Vector3(0.1, 0.6, 0.05), 0.25, 0.04, Color(0.3, 0.24, 0.17))
	for i in 6:       # i corpi presi dal cane
		var a := rng.randf_range(-PI * 0.95, -PI * 0.05)
		var p := Vector3(cos(a) * 11.0, rng.randf_range(0.5, 2.0), sin(a) * 9.0)
		b.palla(p, Vector3(0.55, 0.4, 0.45), Color(0.45, 0.41, 0.36))
		b.tubo([p, p + Vector3(rng.randf_range(-0.8, 0.8), 0.5, 0.6)], [0.13, 0.08], 5, Color(0.43, 0.4, 0.34))
	for i in 3:       # dove esce dal fango: anello di fango smosso e bolle
		var c := Vector3(0.5, 0.0, 1.0) + Vector3(rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-1.5, 1.5))
		for k in 7:
			var a := rng.randf() * TAU
			b.palla(c + Vector3(cos(a) * 1.6, 0.05, sin(a) * 1.6), Vector3(0.35, 0.12, 0.3), Color(0.08, 0.07, 0.05))
	_metti_mesh(b)
