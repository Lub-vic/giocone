extends SceneTree
## crea scenes/luci/cutscene.tscn (rilanciarlo cancella i ritocchi fatti in Godot):
##   Godot --headless --path godot --script res://scripts/luci_costruisci.gd
## LE LUCI SUL VILLAGGIO (Atto I): appena fuori dalle celle Kilgore vede in lontananza bagliori, fumo e lampi sul villaggio
## assaltato, e in alto tre luci ferme. In gioco la scena sta sul villaggio (nodo "Villaggio", origine = falo') e la camera
## ("Quota/Camera") alle spalle dell'eroe guarda verso di lui; da sola (F6) la camera sta a 40 m dal villaggio.

const DURATA := 12.0
## fuochi: [posizione nel villaggio, quando si accende, quanto e' grande]
const FUOCHI := [[Vector3(-9, 0, -6), 1.2, 1.0], [Vector3(7, 0, -11), 2.0, 1.2], [Vector3(2, 0, 9), 4.4, 0.9], [Vector3(-12, 0, 8), 5.2, 1.1],
		[Vector3(13, 0, 3), 6.0, 0.9], [Vector3(-3, 0, -1), 7.0, 1.3]]
const ESPLOSIONE := 6.0          # un botto lontano: lampo bianco e rombo

var radice: Node3D
var anim := Animation.new()
var caso := RandomNumberGenerator.new()
var chiavi := {}


func _initialize() -> void:
	_run.call_deferred()


func _metti(n: Node, padre: Node, nome: String) -> Node:
	n.name = nome
	padre.add_child(n, true)
	n.owner = radice
	return n


func _k(nodo: Node, prop: String, t: float, v: Variant) -> void:
	var path := "%s:%s" % [radice.get_path_to(nodo), prop]
	if not chiavi.has(path):
		chiavi[path] = []
	(chiavi[path] as Array).append([t, v])


## macchia di luce morbida (centro pieno, bordo trasparente)
func _alone_tex() -> GradientTexture2D:
	var t := GradientTexture2D.new()
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	t.gradient = Gradient.new()
	t.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	t.gradient.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	return t


func _mat_luce(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = _alone_tex()
	m.albedo_color = c
	m.no_depth_test = false
	return m


func _quad(padre: Node, nome: String, lato: float, c: Color, p: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(lato, lato)
	mi.mesh = q
	mi.material_override = _mat_luce(c)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_metti(mi, padre, nome)
	mi.position = p
	return mi


func _particelle(padre: Node, nome: String, quanti: int, vita: float, quad: float, mat: StandardMaterial3D, pm: ParticleProcessMaterial, p: Vector3) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = quanti
	g.lifetime = vita
	g.preprocess = vita
	g.visibility_aabb = AABB(Vector3(-30, -5, -30), Vector3(60, 80, 60))
	g.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(quad, quad)
	q.material = mat
	g.draw_pass_1 = q
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_metti(g, padre, nome)
	g.position = p
	return g


func _fuoco(padre: Node, i: int, d: Array) -> void:
	var f := Node3D.new()
	_metti(f, padre, "Fuoco%d" % (i + 1))
	f.position = d[0]
	var t0: float = d[1]
	var gr: float = d[2]
	# bagliore: macchia arancio sul fuoco, che cresce e trema
	var al := _quad(f, "Alone", 20.0 * gr, Color(1.0, 0.45, 0.12, 0.0), Vector3(0, 6.0 * gr, 0))
	var nucleo := _quad(f, "Nucleo", 7.0 * gr, Color(1.0, 0.8, 0.4, 0.0), Vector3(0, 3.0 * gr, 0))
	var luce := OmniLight3D.new()
	luce.light_color = Color("ff8a3a")
	luce.omni_range = 16.0
	luce.light_energy = 0.0
	luce.shadow_enabled = false
	_metti(luce, f, "Luce")
	luce.position = Vector3(0, 3.0, 0)
	var tt := 0.0
	while tt < DURATA:
		var on := tt >= t0
		_k(luce, "light_energy", tt, caso.randf_range(2.2, 4.8) * gr if on else 0.0)
		_k(al, "material_override:albedo_color", tt, Color(1.0, 0.42, 0.1, caso.randf_range(0.55, 0.95)) if on else Color(1.0, 0.42, 0.1, 0.0))
		_k(nucleo, "material_override:albedo_color", tt, Color(1.0, 0.8, 0.45, caso.randf_range(0.6, 1.0)) if on else Color(1.0, 0.8, 0.45, 0.0))
		_k(al, "scale", tt, Vector3.ONE * caso.randf_range(0.85, 1.2))
		tt += 0.14
	# fumo: nuvole scure che salgono e il vento porta via
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.15, 1, 0)
	pm.spread = 14.0
	pm.initial_velocity_min = 2.4
	pm.initial_velocity_max = 4.2
	pm.gravity = Vector3(1.4, 0.5, 0.3)
	pm.scale_min = 1.8
	pm.scale_max = 3.4
	var cu := Curve.new()
	cu.add_point(Vector2(0, 0.35))
	cu.add_point(Vector2(1, 1.6))
	var cut := CurveTexture.new()
	cut.curve = cu
	pm.scale_curve = cut
	var gr2 := Gradient.new()
	gr2.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.0)])
	gr2.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	var gt := GradientTexture1D.new()
	gt.gradient = gr2
	pm.color_ramp = gt
	var mf := StandardMaterial3D.new()
	mf.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mf.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mf.vertex_color_use_as_albedo = true
	mf.albedo_texture = _alone_tex()
	mf.albedo_color = Color(0.1, 0.085, 0.09)
	var fumo := _particelle(f, "Fumo", 26, 9.0, 7.0 * gr, mf, pm, Vector3(0, 2.0, 0))
	_k(fumo, "emitting", 0.0, false)
	_k(fumo, "emitting", t0, true)
	# scintille che salgono
	var ps := ParticleProcessMaterial.new()
	ps.direction = Vector3(0, 1, 0)
	ps.spread = 30.0
	ps.initial_velocity_min = 3.0
	ps.initial_velocity_max = 8.0
	ps.gravity = Vector3(0.6, -2.0, 0)
	ps.scale_min = 0.5
	ps.scale_max = 1.2
	var ms := _mat_luce(Color(1.0, 0.7, 0.25, 1.0))
	ms.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var sc := _particelle(f, "Scintille", 18, 2.2, 0.28, ms, ps, Vector3(0, 1.5, 0))
	_k(sc, "emitting", 0.0, false)
	_k(sc, "emitting", t0 + 0.3, true)


func _run() -> void:
	caso.seed = 1985
	radice = Node3D.new()
	radice.name = "Luci"
	root.add_child(radice)
	radice.set_script(load("res://scripts/luci_cine.gd"))
	radice.set_process(false)

	# notte (in gioco si tolgono cielo e terreno: ci sono quelli veri)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("070912")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("20283a")
	e.ambient_light_energy = 0.5
	e.fog_enabled = true
	e.fog_light_color = Color("0c0f18")
	e.fog_density = 0.01
	e.glow_enabled = true
	we.environment = e
	_metti(we, radice, "Cielo")
	var suolo := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(300, 300)
	suolo.mesh = pl
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color("1c1f26")
	sm.roughness = 1.0
	suolo.material_override = sm
	_metti(suolo, radice, "Suolo")

	# ------------------------------------------------------------ il villaggio che brucia
	var vil := Node3D.new()
	_metti(vil, radice, "Villaggio")
	for i in FUOCHI.size():
		_fuoco(vil, i, FUOCHI[i])
	# bagliore alto sopra il paese: il cielo si tinge
	var cielo := _quad(vil, "CieloRosso", 130.0, Color(1.0, 0.3, 0.1, 0.0), Vector3(0, 26, -10))
	for s: Array in [[0.0, 0.0], [1.0, 0.0], [3.0, 0.22], [DURATA, 0.4]]:
		_k(cielo, "material_override:albedo_color", s[0], Color(1.0, 0.3, 0.1, s[1]))
	# il botto: lampo bianco, una luce forte che illumina tutto, e poi rombo
	var botto := _quad(vil, "Botto", 48.0, Color(1.0, 0.9, 0.7, 0.0), Vector3(-1, 5, -3))
	for s: Array in [[0.0, 0.0], [ESPLOSIONE - 0.02, 0.0], [ESPLOSIONE + 0.04, 1.0], [ESPLOSIONE + 0.5, 0.35], [ESPLOSIONE + 1.6, 0.0]]:
		_k(botto, "material_override:albedo_color", s[0], Color(1.0, 0.9, 0.7, s[1]))
	for s: Array in [[0.0, 1.0], [ESPLOSIONE, 1.0], [ESPLOSIONE + 1.6, 2.6]]:
		_k(botto, "scale", s[0], Vector3.ONE * s[1])
	var lampo := OmniLight3D.new()
	lampo.light_color = Color("ffc890")
	lampo.omni_range = 110.0
	lampo.light_energy = 0.0
	_metti(lampo, vil, "Lampo")
	lampo.position = Vector3(0, 14, 0)
	for s: Array in [[0.0, 0.0], [ESPLOSIONE - 0.02, 0.0], [ESPLOSIONE + 0.04, 9.0], [ESPLOSIONE + 0.9, 1.0], [ESPLOSIONE + 2.2, 0.0]]:
		_k(lampo, "light_energy", s[0], s[1])

	# tre luci ferme in alto, fredde: nessuno sa cosa siano
	var tre := Node3D.new()
	_metti(tre, vil, "TreLuci")
	tre.position = Vector3(0, 30, -4)
	var pos3 := [Vector3(-14, 2, 0), Vector3(4, 7, -6), Vector3(18, -1, 3)]
	for i in 3:
		var l := _quad(tre, "Luce%d" % (i + 1), 3.2, Color(0.75, 0.95, 1.0, 0.0), pos3[i])
		var t0 := 7.6 + i * 0.7
		for s: Array in [[0.0, 0.0], [t0, 0.0], [t0 + 1.0, 0.9], [DURATA, 0.9]]:
			_k(l, "material_override:albedo_color", s[0], Color(0.75, 0.95, 1.0, s[1]))
		# respirano piano
		var tp := t0 + 1.0
		while tp < DURATA:
			_k(l, "scale", tp, Vector3.ONE * 1.0)
			_k(l, "scale", tp + 0.9, Vector3.ONE * 1.25)
			tp += 1.8

	# ------------------------------------------------------------ camera: alle spalle dell'eroe, che guarda verso il villaggio (-Z)
	var quota := Node3D.new()
	_metti(quota, radice, "Quota")
	quota.position = Vector3(0, 0, 40)
	var cam := Camera3D.new()
	_metti(cam, quota, "Camera")
	cam.far = 300.0
	cam.fov = 52.0
	# dal bosco la camera sale piano sopra le chiome: i bagliori sul villaggio compaiono oltre gli alberi
	var scatti := [
		[0.0, 3.5, Vector3(0.2, 1.9, 0.6), Vector3(0, 4.0, -30), 55.0, Vector3(0.1, 3.2, 0.6), Vector3(0, 5.0, -30), 52.0],
		[3.5, DURATA, Vector3(0.1, 3.2, 0.6), Vector3(0, 5.0, -30), 52.0, Vector3(0, 19.0, 3.0), Vector3(0, 10.0, -30), 46.0],
	]
	for s: Array in scatti:
		for fine in 2:
			var tt: float = s[1] - 0.01 if fine == 1 else s[0]
			var p: Vector3 = s[5] if fine == 1 else s[2]
			var mira: Vector3 = s[6] if fine == 1 else s[3]
			_k(cam, "position", tt, p)
			_k(cam, "rotation", tt, Transform3D(Basis.IDENTITY, p).looking_at(mira, Vector3.UP).basis.get_euler())
			_k(cam, "fov", tt, s[7] if fine == 1 else s[4])
	cam.position = scatti[0][2]
	cam.look_at(scatti[0][3])

	# ------------------------------------------------------------ schermo: barre del cinema e nero
	var schermo := CanvasLayer.new()
	_metti(schermo, radice, "Schermo")
	for b in 2:
		var barra := ColorRect.new()
		barra.color = Color.BLACK
		_metti(barra, schermo, "Barra%d" % b)
		barra.anchor_right = 1.0
		barra.anchor_top = 0.0 if b == 0 else 0.903
		barra.anchor_bottom = 0.097 if b == 0 else 1.0
	var nero := ColorRect.new()
	nero.color = Color.BLACK
	_metti(nero, schermo, "NeroSchermo")
	nero.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	nero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nero.modulate.a = 0.0
	for s: Array in [[0.0, 1.0], [1.4, 0.0], [DURATA - 1.2, 0.0], [DURATA - 0.05, 1.0]]:
		_k(nero, "modulate:a", s[0], s[1])

	# ------------------------------------------------------------ tracce
	anim.length = DURATA
	for path: String in chiavi:
		var tr := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(tr, NodePath(path))
		var discreta := path.ends_with(":emitting")
		anim.value_track_set_update_mode(tr, Animation.UPDATE_DISCRETE if discreta else Animation.UPDATE_CONTINUOUS)
		for k: Array in chiavi[path]:
			anim.track_insert_key(tr, k[0], k[1])
	var met := anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(met, NodePath("."))
	for s: Array in [[0.4, "rumble"], [ESPLOSIONE, "boom_big"], [ESPLOSIONE + 1.1, "rumble"], [8.0, "time_open"]]:
		anim.track_insert_key(met, s[0], {"method": &"suono", "args": [s[1]]})

	var lib := AnimationLibrary.new()
	lib.add_animation("entrata", anim)
	var regia := AnimationPlayer.new()
	_metti(regia, radice, "Regia")
	regia.add_animation_library("", lib)

	var ps := PackedScene.new()
	ps.pack(radice)
	DirAccess.make_dir_recursive_absolute("res://scenes/luci")
	print("LUCI ", ResourceSaver.save(ps, "res://scenes/luci/cutscene.tscn"))
	quit()
