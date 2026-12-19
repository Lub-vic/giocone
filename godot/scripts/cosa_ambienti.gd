extends SceneTree
## PROVA (15 dic): dove combattere la Cosa e con che camera. Tre ambienti chiusi (TANA fra le radici, BOSCO fitto,
## GROTTA di roccia) per due camere isometriche ortografiche a 35 gradi (DRITTA verso nord come il gioco, GIRATA di 45).
## Niente nebbia: buio ai bordi, la Cosa con la sua luce (da dietro la camera, di lato) e il verde della frattura da sotto.
## Solo scatti fermi, fuori dal gioco. Foglio: user://cosa_ambienti.png
## Uso: godot --path godot --script res://scripts/cosa_ambienti.gd

const SCALA := 2.0
const W := 640
const HH := 360
const ELEV := 35.0
const AMBIENTI := ["tana", "bosco", "grotta"]
const NOMI := {"tana": "TANA FRA LE RADICI", "bosco": "BOSCO FITTO", "grotta": "GROTTA DI ROCCIA"}
const CAMERE := [[0.0, "dritta"], [45.0, "girata 45"]]

var vp: SubViewport
var set_root: Node3D
var luce: DirectionalLight3D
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
	e.background_color = Color(0.0, 0.0, 0.0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.35, 0.4, 0.5)
	e.ambient_light_energy = 0.18
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = false
	env.environment = e
	vp.add_child(env)
	luce = DirectionalLight3D.new()
	luce.light_color = Color(0.86, 0.88, 1.0)
	luce.light_energy = 1.5
	luce.shadow_enabled = true
	vp.add_child(luce)
	var verde := OmniLight3D.new()       # la frattura: dietro la Cosa, bassa
	verde.position = Vector3(0, 0.6, -10)
	verde.light_color = Color(0.4, 1.0, 0.6)
	verde.light_energy = 5.0
	verde.omni_range = 18
	vp.add_child(verde)
	var cosa: Node3D = (load("res://scenes/cosa/cosa.tscn") as PackedScene).instantiate()
	cosa.scale = Vector3.ONE * SCALA
	cosa.position = Vector3(0, 0, -2.5)
	vp.add_child(cosa)
	var ap: AnimationPlayer = cosa.get_node("Mosse")
	var an := ap.get_animation("corona")
	ap.play("corona")
	ap.seek(float(an.get_meta("impatto", 2.0)) - 0.9, true)
	ap.pause()
	var eroe: Node3D = (load("res://scenes/personaggi/eroe.tscn") as PackedScene).instantiate()
	eroe.position = Vector3(0.5, 0, 7.5)
	eroe.rotation.y = PI
	eroe.scale = Vector3(1.0, Disegni.ALTEZZA, 1.0) * 1.4
	vp.add_child(eroe)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 21.0
	cam.far = 300
	vp.add_child(cam)
	var etichetta := Label.new()
	etichetta.position = Vector2(10, 6)
	etichetta.add_theme_font_size_override("font_size", 18)
	etichetta.add_theme_color_override("font_color", Color(0.95, 0.92, 0.82))
	vp.add_child(etichetta)
	var foglio := Image.create(W * CAMERE.size(), HH * AMBIENTI.size(), false, Image.FORMAT_RGBA8)
	for r in AMBIENTI.size():
		if set_root != null:
			set_root.free()
		set_root = Node3D.new()
		vp.add_child(set_root)
		rng.seed = 7 + r
		call("_set_" + str(AMBIENTI[r]))
		for c in CAMERE.size():
			var yaw := deg_to_rad(float(CAMERE[c][0]))
			var el := deg_to_rad(ELEV)
			var mira := Vector3(0, 3.5, 0.5)
			cam.position = mira + Vector3(sin(yaw) * cos(el), sin(el), cos(yaw) * cos(el)) * 80.0
			cam.look_at(mira)
			luce.rotation = Vector3(deg_to_rad(-42), yaw + deg_to_rad(40), 0)     # dalla parte della camera, di lato
			etichetta.text = "%s  -  camera %s" % [NOMI[AMBIENTI[r]], CAMERE[c][1]]
			for i in 5:
				await process_frame
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			foglio.blit_rect(img, Rect2i(0, 0, W, HH), Vector2i(c * W, r * HH))
	foglio.save_png("user://cosa_ambienti.png")
	print("AMBIENTI OK")
	quit()


# ------------------------------------------------------------------ pezzi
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


func _suolo(col: Color, r: float) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.05
	cm.radial_segments = 40
	mi.mesh = cm
	mi.position.y = -0.03
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 1.0
	mi.material_override = m
	set_root.add_child(mi)


func _oggetto(tipo: String, p: Vector3, sc: float, yaw: float, inclina := 0.0) -> void:
	var files: Array = []
	var dir := "res://scenes/oggetti/%s/" % tipo
	for fn in DirAccess.get_files_at(dir):
		if fn.ends_with(".tscn"):
			files.append(dir + fn)
	if files.is_empty():
		return
	var n := (load(files[rng.randi() % files.size()]) as PackedScene).instantiate() as Node3D
	n.position = p
	n.rotation = Vector3(0, yaw, inclina)
	n.scale = Vector3.ONE * sc
	set_root.add_child(n)


## i corpi che il cane aveva preso, stretti fra le radici o le rocce: grumi pallidi con un braccio fuori
func _corpi(b: W3DBuilder, n: int, r0: float, r1: float) -> void:
	for i in n:
		var a := rng.randf_range(-PI * 0.95, -PI * 0.05)      # dalla parte lontana, dietro la Cosa
		var p := Vector3(cos(a) * rng.randf_range(r0, r1), rng.randf_range(0.4, 1.6), sin(a) * rng.randf_range(r0, r1) * 0.8)
		b.palla(p, Vector3(0.55, 0.4, 0.45), Color(0.5, 0.46, 0.4))
		b.tubo([p, p + Vector3(rng.randf_range(-0.8, 0.8), 0.5, 0.6)], [0.13, 0.08], 5, Color(0.48, 0.44, 0.38))


# ------------------------------------------------------------------ i tre ambienti
## radici grosse che salgono dal bordo, si piegano verso il centro e ricadono: pareti e un tetto basso solo in fondo
## (dalla parte della camera restano basse, se no coprono); alcune spezzate vicino alla Cosa
func _set_tana() -> void:
	_suolo(Color(0.045, 0.04, 0.032), 17.0)
	var b := W3DBuilder.new()
	var legno := Color(0.075, 0.058, 0.042)
	for i in 46:
		var a := TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / 46.0
		var verso_camera := sin(a) > 0.35          # a sud (z positivo): basse
		var R := rng.randf_range(12.5, 15.0)
		var h := rng.randf_range(1.0, 2.2) if verso_camera else rng.randf_range(4.0, 8.5)
		var dentro := rng.randf_range(0.55, 0.75) if not verso_camera else 0.85
		var a2 := a + rng.randf_range(-0.35, 0.35)
		var p0 := Vector3(cos(a) * R, 0, sin(a) * R)
		var p1 := Vector3(cos(a) * R * 0.95, h * 0.7, sin(a) * R * 0.95)
		var p2 := Vector3(cos((a + a2) * 0.5) * R * dentro, h, sin((a + a2) * 0.5) * R * dentro)
		var p3 := Vector3(cos(a2) * R * (dentro + 0.1), h * 0.5, sin(a2) * R * (dentro + 0.1))
		var p4 := Vector3(cos(a2) * R * (dentro + 0.05), 0, sin(a2) * R * (dentro + 0.05))
		var g := rng.randf_range(0.35, 0.85)
		b.tubo([p0, p1, p2, p3, p4], [g * 1.3, g, g * 0.8, g * 0.65, g * 0.5], 7, legno.lightened(rng.randf_range(0.0, 0.06)))
	# radici spezzate davanti alla Cosa: monconi con la punta scheggiata
	for i in 7:
		var p := Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-1, 3))
		var top := p + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(1.0, 2.6), rng.randf_range(-0.6, 0.6))
		b.tubo([p, top], [0.45, 0.3], 6, legno)
		b.shard(top, top + Vector3(0.1, 0.6, 0.05), 0.25, 0.04, Color(0.32, 0.26, 0.18))
	_corpi(b, 6, 9.0, 12.0)
	_metti_mesh(b)
	_oggetto("pozza_di_fango", Vector3(-5, 0, 4), 1.4, 0.4)
	_oggetto("canneto", Vector3(7, 0, 5), 1.0, 1.0)


## alberi della palude stretti attorno; la Cosa ne ha gia' abbattuti alcuni (tronchi a terra, uno che cade)
func _set_bosco() -> void:
	_suolo(Color(0.04, 0.045, 0.035), 17.0)
	for i in 34:
		var a := TAU * (float(i) + rng.randf_range(-0.35, 0.35)) / 34.0
		var R := rng.randf_range(10.5, 15.0)
		var tipo: String = ["mangrovia", "salice", "albero_secco", "mangrovia"][rng.randi() % 4]
		var sc := rng.randf_range(1.2, 1.7) * (0.75 if sin(a) > 0.4 else 1.0)
		_oggetto(tipo, Vector3(cos(a) * R, 0, sin(a) * R), sc, rng.randf() * TAU)
	for i in 10:       # qualcuno anche dentro, fra Kilgore e la Cosa
		var p := Vector3(rng.randf_range(-9, 9), 0, rng.randf_range(-8, 4))
		if p.distance_to(Vector3(0, 0, -2.5)) < 5.0 or p.distance_to(Vector3(0.5, 0, 7.5)) < 3.0:
			continue
		_oggetto(["mangrovia", "albero_secco"][rng.randi() % 2], p, rng.randf_range(1.1, 1.5), rng.randf() * TAU)
	_oggetto("tronco_caduto", Vector3(-4.5, 0, 0.5), 1.6, 0.6)
	_oggetto("tronco_caduto", Vector3(4.0, 0, -0.5), 1.5, -0.9)
	_oggetto("albero_secco", Vector3(5.5, 0, -4.0), 1.5, 0.3, 0.7)      # sta cadendo, spinto via
	_oggetto("canneto", Vector3(-6, 0, 5), 1.1, 0.2)


## rocce scure a parete tutt'attorno, stalagmiti e colonne; qualcuna spezzata, con le schegge a terra
func _set_grotta() -> void:
	_suolo(Color(0.045, 0.045, 0.05), 17.0)
	var b := W3DBuilder.new()
	var roccia := Color(0.075, 0.075, 0.082)
	for i in 40:
		var a := TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / 40.0
		var R := rng.randf_range(12.0, 14.5)
		var alto := rng.randf_range(1.2, 2.0) if sin(a) > 0.35 else rng.randf_range(3.5, 7.5)
		b.rock(Vector3(cos(a) * R, alto * 0.45, sin(a) * R), Vector3(rng.randf_range(2.5, 4.0), alto, rng.randf_range(2.5, 4.0)), roccia.lightened(rng.randf_range(0.0, 0.05)), 0.1, 0.3, rng.randf() * TAU)
	for i in 14:       # stalagmiti
		var p := Vector3(rng.randf_range(-10, 10), 0, rng.randf_range(-9, 4))
		if p.distance_to(Vector3(0, 0, -2.5)) < 4.5 or p.distance_to(Vector3(0.5, 0, 7.5)) < 3.0:
			continue
		var h := rng.randf_range(1.5, 4.5)
		b.cyl(Transform3D(Basis.IDENTITY, p), rng.randf_range(0.5, 0.9), 0.05, h, 7, roccia.lightened(0.03))
	for i in 3:        # colonne spezzate e schegge
		var p := Vector3(rng.randf_range(-5, 5), 0, rng.randf_range(-1, 2))
		b.cyl(Transform3D(Basis.IDENTITY, p), 0.9, 0.7, rng.randf_range(1.0, 2.0), 7, roccia)
		for k in 4:
			b.rock(p + Vector3(rng.randf_range(-2, 2), 0.2, rng.randf_range(-2, 2)), Vector3(0.6, 0.4, 0.5), roccia, 0.1, 0.3, rng.randf() * TAU)
	_corpi(b, 4, 10.0, 12.0)
	_metti_mesh(b)
	_oggetto("pozza_acqua", Vector3(-5, 0, 3), 1.6, 0.0)
