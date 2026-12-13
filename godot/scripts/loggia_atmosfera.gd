extends SceneTree
## ATMOSFERA DELLA STANZA ROSSA: ritocca scenes/loggia/cutscene.tscn senza rifare la regia (si puo' rilanciare quante volte
## si vuole, toglie e rimette solo i propri pezzi; dopo loggia_costruisci.gd va rilanciato):
##   Godot --headless --path godot --script res://scripts/loggia_atmosfera.gd
## Cosa mette: un ambiente tutto suo per la camera (nel mondo aperto non ci sono SSAO, nebbia volumetrica ne' riflessi:
## "ambiente_stanza" sulla radice, si ritocca in Godot), pavimento lucido con macchie, tende a due file con la mantovana,
## luci radenti che disegnano le pieghe, polvere nel cono di luce.

const SCENA := "res://scenes/loggia/cutscene.tscn"
const MIEI := ["TendeFondo", "Mantovana", "Striscio1", "Striscio2", "Polvere"]

var scene: Node3D
var caso := RandomNumberGenerator.new()


func _initialize() -> void:
	caso.seed = 1990
	scene = (load(SCENA) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	var st := scene.get_node("Stanza") as Node3D
	for n: String in MIEI:
		var v := st.get_node_or_null(n)
		if v != null:
			st.remove_child(v)
			v.free()
	_ambiente()
	_pavimento(st)
	_poltrone(st)
	_tende(st)
	_luci(st)
	_polvere(st)
	var ps := PackedScene.new()
	ps.pack(scene)
	print("ATMOSFERA ", ResourceSaver.save(ps, SCENA))
	quit()


func _metti(n: Node, padre: Node, nome: String) -> Node:
	n.name = nome
	padre.add_child(n, true)
	n.owner = scene
	return n


func _ambiente() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("2a0608")       # un fondo rosso scuro: le ombre non sono nere piatte
	e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.0
	e.ssao_enabled = true
	e.ssao_radius = 1.1
	e.ssao_intensity = 3.0
	e.ssao_power = 1.6
	e.ssr_enabled = true       # il pavimento lucido riflette tende e figure
	e.ssr_max_steps = 48
	e.ssr_fade_in = 0.15
	e.ssr_fade_out = 2.0
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = 0.045
	e.volumetric_fog_albedo = Color(0.85, 0.35, 0.28)
	e.volumetric_fog_emission = Color(0.05, 0.006, 0.006)
	e.volumetric_fog_emission_energy = 1.0
	e.volumetric_fog_anisotropy = 0.55
	e.volumetric_fog_length = 22.0
	e.glow_enabled = true
	e.glow_intensity = 0.7
	e.glow_bloom = 0.08
	e.glow_hdr_threshold = 1.1
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.18
	e.adjustment_saturation = 0.92
	scene.set("ambiente_stanza", e)


## pavimento a zigzag con macchie, usura e riflesso sporco
func _pavimento(st: Node3D) -> void:
	var pav := st.get_node("Pavimento") as MeshInstance3D
	var n := 256
	var rum := FastNoiseLite.new()
	rum.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	rum.frequency = 0.012
	rum.fractal_octaves = 4
	var gr := rum.get_seamless_image(n, n)
	var fin := FastNoiseLite.new()
	fin.frequency = 0.09
	var gf := fin.get_seamless_image(n, n)
	var img := Image.create(n, n, true, Image.FORMAT_RGB8)
	var asp := Image.create(n, n, false, Image.FORMAT_L8)      # quanto e' opaco/ruvido ogni punto
	var banda := n / 4
	for y in n:
		for x in n:
			var u := absi((x % (n / 2)) - n / 4)
			var riga := int(floor(float(y + u) / banda)) % 2
			var macchia := gr.get_pixel(x, y).r        # 0..1
			var grana := gf.get_pixel(x, y).r
			var base := Color(0.9, 0.87, 0.8) if riga == 0 else Color(0.025, 0.022, 0.024)
			var k := (0.72 + 0.28 * macchia) * (0.94 + 0.06 * grana) if riga == 0 else (0.7 + 0.9 * macchia)
			img.set_pixel(x, y, Color(base.r * k, base.g * k, base.b * k))
			asp.set_pixel(x, y, Color(0.25 + 0.6 * macchia, 0, 0))
	img.generate_mipmaps()
	var pm := StandardMaterial3D.new()
	pm.albedo_texture = ImageTexture.create_from_image(img)
	pm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	pm.uv1_scale = Vector3(4, 4, 1)
	pm.roughness = 1.0
	pm.roughness_texture = ImageTexture.create_from_image(asp)
	pm.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	pm.metallic = 0.0
	pm.metallic_specular = 0.8
	pav.material_override = pm


## seconda fila di pieghe dietro, piu' scura e piu' grossa: tra le pieghe davanti si vede il fondo e le ombre hanno profondita'
func _tende(st: Node3D) -> void:
	var fondo := _metti(Node3D.new(), st, "TendeFondo") as Node3D
	var sfumato := GradientTexture2D.new()
	sfumato.fill_from = Vector2(0, 0)
	sfumato.fill_to = Vector2(0, 1)
	sfumato.gradient = Gradient.new()
	sfumato.gradient.colors = PackedColorArray([Color(0.35, 0.35, 0.35), Color(0.8, 0.8, 0.8), Color(0.22, 0.22, 0.22)])
	sfumato.gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.3, 0.02, 0.035)
	m.albedo_texture = sfumato
	m.roughness = 0.9
	var m2 := m.duplicate() as StandardMaterial3D
	m2.albedo_color = Color(0.22, 0.015, 0.03)
	var mant_m := StandardMaterial3D.new()
	mant_m.albedo_color = Color(0.2, 0.012, 0.025)
	mant_m.roughness = 0.8
	var mant := _metti(Node3D.new(), st, "Mantovana") as Node3D
	for lato in 4:
		var p := Node3D.new()
		_metti(p, fondo, "Parete%d" % lato)
		p.rotation.y = lato * PI / 2.0
		for i in 26:
			var c := CylinderMesh.new()
			c.bottom_radius = 0.42 + caso.randf() * 0.1
			c.top_radius = c.bottom_radius
			c.height = 5.2
			c.radial_segments = 10
			c.rings = 1
			var mi := MeshInstance3D.new()
			mi.mesh = c
			mi.material_override = m if i % 2 == 0 else m2
			_metti(mi, p, "Piega")
			mi.position = Vector3(-8.0 + i * (16.0 / 26.0) + caso.randf() * 0.1, 2.6, -8.5 - caso.randf() * 0.25)
		# mantovana: una fascia a festoni in alto, sopra le pieghe
		var q := Node3D.new()
		_metti(q, mant, "Parete%d" % lato)
		q.rotation.y = lato * PI / 2.0
		var fascia := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(16.0, 0.7, 0.5)
		fascia.mesh = bm
		fascia.material_override = mant_m
		_metti(fascia, q, "Fascia")
		fascia.position = Vector3(0, 4.65, -7.72)
		for i in 9:
			var fe := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 1.0
			sm.height = 2.0
			sm.radial_segments = 12
			sm.rings = 6
			fe.mesh = sm
			fe.material_override = mant_m
			_metti(fe, q, "Festone")
			fe.scale = Vector3(1.0, 0.42, 0.32)
			fe.position = Vector3(-7.1 + i * 1.78, 4.2, -7.68)


func _luci(st: Node3D) -> void:
	# due luci radenti (da un lato, lungo le tende) che scavano le pieghe in luce e ombra
	var def := [["Striscio1", Vector3(7.4, 2.6, -6.2), Vector3(-7.0, 2.0, -7.9)], ["Striscio2", Vector3(-7.4, 2.4, -2.0), Vector3(-7.9, 2.0, 6.5)]]
	for d: Array in def:
		var l := SpotLight3D.new()
		l.light_color = Color("ff4a2a")
		l.light_energy = 4.0
		l.spot_range = 20.0
		l.spot_angle = 24.0
		l.spot_angle_attenuation = 0.8
		l.shadow_enabled = true
		l.light_specular = 0.0
		_metti(l, st, d[0])
		l.position = d[1]
		l.look_at_from_position(d[1], d[2], Vector3.UP)
	# la luce dall'alto fa anche il cono nella nebbia
	var lume := st.get_node_or_null("Lume") as SpotLight3D
	if lume != null:
		lume.light_volumetric_fog_energy = 2.0
		lume.shadow_blur = 1.5


func _polvere(st: Node3D) -> void:
	var pa := GPUParticles3D.new()
	_metti(pa, st, "Polvere")
	pa.position = Vector3(0, 2.2, -3.0)
	pa.amount = 90
	pa.lifetime = 9.0
	pa.preprocess = 9.0
	pa.visibility_aabb = AABB(Vector3(-6, -3, -6), Vector3(12, 6, 12))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(3.5, 2.2, 3.5)
	pm.gravity = Vector3(0, -0.015, 0)
	pm.initial_velocity_min = 0.02
	pm.initial_velocity_max = 0.1
	pm.direction = Vector3(0.3, 0.2, 0.0)
	pm.spread = 180.0
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.25
	pm.turbulence_noise_scale = 3.0
	pm.scale_min = 0.5
	pm.scale_max = 1.4
	pa.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.025, 0.025)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color(1.0, 0.75, 0.6, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = mat
	pa.draw_pass_1 = q


## le poltrone: pelle scura con una trama a pochi pixel, nitida (stessa grafica a bassa risoluzione del resto), senza rilievo liscio
func _poltrone(st: Node3D) -> void:
	var rum := FastNoiseLite.new()
	rum.frequency = 0.22
	var g := rum.get_seamless_image(12, 12)
	var img := Image.create(12, 12, false, Image.FORMAT_RGB8)
	for y in 12:
		for x in 12:
			var k := 0.62 + 0.55 * g.get_pixel(x, y).r
			img.set_pixel(x, y, Color(0.2 * k, 0.15 * k, 0.17 * k))
	var tx := ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tx
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_scale = Vector3(2, 2, 1)
	m.roughness = 0.6
	m.metallic_specular = 0.4
	for mi: MeshInstance3D in st.find_children("*", "MeshInstance3D", true, false):
		if str(mi.get_parent().name).begins_with("Poltrona"):
			mi.material_override = m
