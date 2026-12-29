class_name ClimbTower
extends CanvasLayer
## LA SCALATA DEL CAMPANILE CADUTO (tappa a2_fulmine). Usa lo stesso aggancio di auto e ufo (main.ufo): il mondo si
## ferma e la camera passa qui. Regole in climb_rules.gd, scenografia in climb_set.gd. Si gioca con la vita, la stamina
## e le fiale dell'eroe, e si combatte sempre con gli incantesimi; morendo le anime restano a terra, e si riparte dalla rampa piu' alta raggiunta.

const V := ClimbSet.V
const Summit := preload("res://scripts/climb_summit.gd")
const HEIGHT := 420.0          # il campanile della scalata sta in alto, fuori dalla vista del mondo
const CAM_DIST := 36.0
# la fotografia della torre: ombre piu' profonde e tutto un poco piu' scuro (scelta dell'utente)
const PHOTO_CONTRAST := 1.48
const PHOTO_LIGHT := 0.84
const CAM_RISE := 3.6
const FLASK_TIME := 0.7
const DEAD_TIME := 2.2
const WIN_TIME := 3.2
const OUT_WALL := 7.0           # quanto Kilgore sta staccato dal muro; nel vento si allarga, davanti alle passerelle
const OUT_WIND := 14.0
const HINTS_KEYS := [["A D", "CORRI"], ["W S", "SCALE"], ["SPAZIO", "SALTA"], ["J / CLICK", "MAGIA"], ["Q", "FIALA"], ["BACKSPACE", "SCENDI"]]
const HINTS_PAD := [["LS", "CORRI E SALI"], ["A", "SALTA"], ["RB", "MAGIA"], ["X", "FIALA"], ["SELECT", "SCENDI"]]
const CLOUD_BANDS := [[-4.0, 0.07, 6], [0.36, 0.035, 4], [0.68, 0.045, 5], [1.1, 0.03, 4]]

# l'aggancio dei mezzi (main.ufo)
var view_radius := 140.0
var at := Vector2.ZERO
var start_pos := Vector2.ZERO

var main: Node2D
var sk: W3DSkin
var rules := ClimbRules.new()
var set_builder := ClimbSet.new()
var practice := false          # prova dal menu debug: alla fine tutto torna com'era
var saved := {}
var root: Node3D
var base := Vector3.ZERO
var ctl: Control
var cam_yaw := 0.0
var cam_y := 40.0
var cam_set := false
var shake := 0.0
var hero: SideRigs.Rig
var climber: Node3D
var climber_ap: AnimationPlayer = null      # il personaggio disegnato sulla scala
var climber_walk := 0.0
var climber_arms: Array = []
var fig_mat: ShaderMaterial
var torches: Array = []         # {node, flame, light, u, y, phase}
var moon: DirectionalLight3D
var platforms: Array = []       # {gap, nodes}
var hud_clock := 0.0           # per i comandi, che all'inizio compaiono come nello scorrimento
var puzzle_view: ClimbPuzzleView
var hero_out := OUT_WALL
var from_section := 0           # prova dal menu debug: da quale tratto si parte (0 = dall'inizio)
var use_held := false
var _chime_sound: AudioStreamPlayer
var foe_nodes := {}            # id -> rig
var bell_nodes := {}           # id -> mesh
var bolt_nodes: Array = []
var sparks: Array = []         # {node, u, y, vu, vy, life}
var bell_meshes := {}
var goal: Node3D
var goal_bolt: MeshInstance3D
var summit                      # la vetta col Campanaro (climb_summit.gd)
var dash_held := false
var chain_nodes: Array = []
var stain_node: Node3D
var clouds: Array = []         # [nodo, materiale, azimut, quota, raggio, velocita', forza, davanti]
var over := ""                 # "", "dead", "won"
var fade := 0.0                # dal nero all'inizio dello scontro (1 = tutto nero)
var edit_intro := false        # dal menu debug: le schermate si aprono nell'editor delle cutscene
var scala: Node                 # la scala della vetta mentre va in scena (scenes/torre/scala_vetta.tscn)
var scala_nodo: Node3D
var scala_da := 0.0             # dove stava Kilgore quando e' scesa
var over_t := 0.0
var drink := 0.0
var note := ""
var note_t := 0.0
var floating: Array = []       # scritte "+90": [testo, u, y, tempo]
var jump_held := false
var bot: Callable              # nelle prove sostituisce i comandi
var frozen: Array = []
var _bell_sound: AudioStreamPlayer
var finished := false


func setup(m, _with_device: bool) -> void:
	main = m
	sk = m.skin as W3DSkin
	start_pos = m.player.position
	layer = 70
	rules.intro_needed = not m.testing      # nelle prove automatiche non c'e'
	fade = 1.0      # la scalata comincia con un fade in dal nero


func _ready() -> void:
	var p: Player = main.player
	sk.night_contour(1.0)
	sk.photo(PHOTO_CONTRAST, PHOTO_LIGHT)
	saved = {"visible": p.visible, "process": p.is_processing(), "physics": p.is_physics_processing(), "shadows": sk.sun.shadow_enabled,
			"curve": sk.curve, "hp": p.hp, "st": p.st, "mana": p.mana, "flasks": p.flasks, "souls": p.souls, "inv": p.inv}
	at = p.position / 16.0
	p.visible = false
	p.set_process(false)
	p.set_physics_process(false)
	p.hp = p.max_hp
	p.st = p.max_st
	p.mana = p.max_mana
	p.flasks = p.max_flasks
	for e in main.enemies:      # il mondo di sotto aspetta
		if is_instance_valid(e) and e.is_processing():
			frozen.append([e, e.is_physics_processing()])
			e.set_process(false)
			e.set_physics_process(false)
	base = Vector3(at.x, HEIGHT, at.y)
	root = Node3D.new()
	root.name = "Scalata"
	sk.vp.add_child(root)
	root.position = base
	set_builder.build(root, rules, sk)
	fig_mat = sk.stand_material()      # figure e oggetti con il materiale dei personaggi del gioco
	_make_figures()
	_make_things()
	_make_lights()
	_make_platforms()
	_resume()
	puzzle_view = ClimbPuzzleView.new(self)
	puzzle_view.make()
	_make_clouds()
	ctl = Control.new()
	ctl.set_anchors_preset(Control.PRESET_FULL_RECT)
	ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ctl.draw.connect(_draw_hud)
	add_child(ctl)
	_bell_sound = AudioStreamPlayer.new()
	if ResourceLoader.exists("res://audio/sogno/campana.wav"):
		_bell_sound.stream = load("res://audio/sogno/campana.wav")
	_bell_sound.volume_db = -16.0
	add_child(_bell_sound)
	_chime_sound = AudioStreamPlayer.new()
	_chime_sound.stream = _bell_sound.stream
	_chime_sound.volume_db = -11.0
	add_child(_chime_sound)
	say("SALI FINO AL FULMINE: GIRA ATTORNO ALLA TORRE")
	hud_clock = 0.0


## prova dal menu debug: enigmi risolti e Kilgore sulla soglia della cella campanaria, cosi' il duello parte subito
func jump_to_summit() -> void:
	rules.puzzles.solve_all()
	rules.no_bells = true
	rules.checkpoint = ClimbPuzzles.SECTION_STARTS[ClimbPuzzles.SECTION_STARTS.size() - 1]
	rules.reached = rules.top
	var u := float(rules.floors[rules.top]["a"]) + 28.0
	rules.h["f"] = rules.top
	rules.h["u"] = u
	rules.h["y"] = rules.floor_y(rules.top, u)
	rules.h["state"] = "walk"
	cam_set = false


## chi era sceso a meta' riparte dal tratto raggiunto (nella prova si parte dal tratto scelto)
func _resume() -> void:
	var start := 0
	if practice:
		if from_section > 0:
			start = ClimbPuzzles.SECTION_STARTS[clampi(from_section - 1, 0, ClimbPuzzles.SECTION_STARTS.size() - 1)]
	else:
		start = int(main.persist.get("torre", 0))
	if start <= 0 or not start in ClimbPuzzles.SECTION_STARTS:
		return
	rules.puzzles.solve_before(start / 2)
	rules.checkpoint = start
	rules.reached = start
	rules.restart(start)


## rimette tutto com'era (si chiama sempre, comunque finisca)
func shutdown() -> void:
	if summit != null:
		summit.restore_style()      # lo stile nitido del duello non resta addosso al mondo
	sk.night_contour(0.0)
	sk.photo(1.0, 1.0)
	if root != null and is_instance_valid(root):
		root.queue_free()
	root = null
	for row: Array in frozen:
		if is_instance_valid(row[0]):
			row[0].set_process(true)
			row[0].set_physics_process(row[1])
	frozen.clear()
	var p: Player = main.player
	p.visible = bool(saved["visible"])
	p.set_process(bool(saved["process"]))
	p.set_physics_process(bool(saved["physics"]))
	p.position = start_pos
	p.hp = float(saved["hp"])
	p.st = float(saved["st"])
	p.mana = float(saved["mana"])
	p.flasks = int(saved["flasks"])
	p.inv = 1.5
	if practice:
		p.souls = int(saved["souls"])
	sk.sun.shadow_enabled = bool(saved["shadows"])
	sk.curve = float(saved["curve"])
	sk.cam.fov = 38.6
	sk.cam.near = 2.0
	sk.cam.far = 120.0
	sk.cam.rotation_degrees = Vector3(-90, 0, 0)


func say(text: String) -> void:
	note = text
	note_t = 3.4
	main.say(text)


# ------------------------------------------------------------------ figure e oggetti
func _dress(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).material_override = fig_mat
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_dress(child)


## una figura snodata del gioco, con la luce della scalata
func _rig(kind: String) -> SideRigs.Rig:
	var r := SideRigs.Rig.new()
	r.setup(sk, kind)
	root.add_child(r)
	return r


func _part(parent: Node3D, pos: Vector3, size: Vector3, col: Color, material: Material = null) -> MeshInstance3D:
	var legno: bool = set_builder.nuova and material == set_builder.wood_mat
	var m := ClimbSet.Mesher.new(legno)
	if legno and col.r > col.b * 1.4:      # l'arancio delle assi diventa legno vecchio
		var l := minf(col.get_luminance(), 0.10 + col.get_luminance() * 0.42)
		col = Color(l * 0.98, l * 0.76, l * 0.60, col.a)
	m.box(Vector3.ZERO, Basis.IDENTITY, size, col)
	var mi := MeshInstance3D.new()
	mi.mesh = m.mesh()
	mi.material_override = material if material != null else fig_mat
	mi.position = pos * V
	parent.add_child(mi)
	return mi


func _make_figures() -> void:
	var p: Player = main.player
	var model: String = sk._rig_name(p, sk._td_name(p, true))
	hero = _rig(model if model != "" else "hero_hero")
	# di spalle, aggrappato: sulle scale la figura di profilo non va bene
	climber = Node3D.new()
	root.add_child(climber)
	var hem := Color.html("#2c2438")
	var cape := Color.html("#7a2e38")
	for i in 8:
		var k := i / 7.0
		var w := lerpf(3.9, 2.7, k) * 1.7
		_part(climber, Vector3(0, i * 1.05 + 0.5, 0), Vector3(w, 1.2, w * 0.65), ClimbSet.tone("#2c2438", 0.8 + k * 0.3))
	for i2 in 6:
		_part(climber, Vector3(0, 14.2 - i2 * 1.9, 2.6), Vector3(5.4 + i2 * 0.55, 2.2, 1.1), ClimbSet.tone("#7a2e38", 1.05 - i2 * 0.06))
	_part(climber, Vector3(0, 11.6, 0), Vector3(6, 6.4, 3.6), hem)
	_part(climber, Vector3(0, 17.6, 0), Vector3(5.4, 5.2, 5.0), Color.html("#6e666e"))
	_part(climber, Vector3(0, 20.4, 0.8), Vector3(3.4, 1.8, 3.2), cape)
	for side: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		climber.add_child(arm)
		_part(arm, Vector3(side * 4.2, 16.0, -0.8), Vector3(1.7, 4.8, 1.7), Color.html("#3a2e48"))
		_part(arm, Vector3(side * 4.2, 19.6, -2.4), Vector3(1.5, 4.4, 1.5), Color.html("#3a2e48"))
		_part(arm, Vector3(side * 3.9, 22.2, -3.4), Vector3(1.5, 1.5, 1.5), Color.html("#c8a080"))
		climber_arms.append(arm)
	# il personaggio disegnato, se c'e': di spalle sulla scala (i cubi restano nascosti, le braccia servono solo al conto)
	var dn := SideRigs.disegno_di(sk, "hero_x")
	if dn != "":
		for c in climber.get_children():
			(c as Node3D).visible = false
		var fig := sk.disegno_figura(dn)
		fig.scale = Vector3.ONE * W3DSkin.DISEGNO_SCALA * Vector3(1.0, fig.scale.y, 1.0)
		climber.add_child(fig)
		climber_ap = fig.find_child("Mosse", true, false) as AnimationPlayer
	climber.visible = false


func _bell_mesh(hex: String) -> ArrayMesh:
	var v := SideRigs.Vox.new()
	var col := Color.html(hex)
	for row: Array in [[-4, 4.7], [-3, 3.9], [-2, 3.1], [-1, 2.8], [0, 2.7], [1, 2.6], [2, 2.2], [3, 1.4]]:
		var y: int = row[0]
		for x in range(-5, 5):
			for z in range(-4, 4):
				if Vector2(x + 0.5, z + 0.5).length() <= float(row[1]):
					var k := 1.22 if y == -4 else (0.82 if y == -2 else 0.94 + 0.04 * y)
					v.put(Vector3i(x, y, z), SideRigs.mul(col, k + 0.07 * posmod(x + z, 2)))
	v.box(-1, 4, -1, 2, 1, 2, SideRigs.mul(col, 0.65))
	v.box(-1, -6, 1, 2, 2, 2, Color.html("#2a2428"))
	return v.mesh()


func _make_things() -> void:
	bell_meshes = {false: _bell_mesh("#b08a3a"), true: _bell_mesh("#cc5c22")}
	# il fulmine nel barattolo di bronzo
	goal = Node3D.new()
	root.add_child(goal)
	var gy := rules.floor_y(rules.top, rules.goal_u)
	var gs := ClimbSet.on_tower(rules.goal_u, gy, 6.0)
	goal.position = (gs[0] as Vector3) * V
	goal.basis = Basis(Vector3.UP, gs[1])
	_part(goal, Vector3(0, 1.0, 0), Vector3(7, 2, 7), Color.html("#6a4c24"))
	_part(goal, Vector3(0, 10.0, 0), Vector3(7, 2, 7), Color.html("#8a6a34"))
	for corner: Vector2 in [Vector2(-3, -3), Vector2(3, -3), Vector2(-3, 3), Vector2(3, 3)]:
		_part(goal, Vector3(corner.x, 5.5, corner.y), Vector3(0.9, 7.2, 0.9), Color.html("#a8884a"))
	goal_bolt = MeshInstance3D.new()
	goal_bolt.material_override = fig_mat
	goal.add_child(goal_bolt)
	var halo := ClimbSet.soft_quad(goal, Vector2(5.0, 5.0), Color(0.55, 0.85, 1.0, 0.45), true)
	(halo[0] as MeshInstance3D).position = Vector3(0, 6.0, 1.0) * V
	# le catene in cima si tendono quando parte una campana; il loro padrone veglia sul barattolo
	for n2 in 4:
		var u := float(rules.floors[rules.top]["a"]) + 10.0 + n2 * 22.0
		var chain := Node3D.new()
		root.add_child(chain)
		var cs := ClimbSet.on_tower(u, 0.0, 4.5)
		chain.position = (cs[0] as Vector3) * V
		chain.basis = Basis(Vector3.UP, cs[1])
		var links: Array = []
		for i in (20 if n2 % 2 else 13):
			var link := _part(chain, Vector3(0, float(rules.floors[rules.top]["y"]) + 70.0 - i * 3.1, 0), Vector3(2.6, 3.6, 0.7), Color.html("#77727e"))
			if i % 2:
				link.rotation.y = PI * 0.5
			links.append(link)
		chain_nodes.append(links)
	# la macchia di anime
	stain_node = Node3D.new()
	root.add_child(stain_node)
	for k in 5:
		var s := 4.4 - k * 0.7
		var col := Color(0.25, 1.0, 0.65, 0.55 + k * 0.08)
		_part(stain_node, Vector3(0, 2.0 + k * 2.2, 0), Vector3(s, 1.8, s), col).rotation.y = k * 0.6
	stain_node.visible = false
	summit = Summit.new(self)


# ------------------------------------------------------------------ le luci: torce vere sui muri e la luna di lato
const TORCH_EVERY := 78.0       # unita' di strada fra una torcia e la successiva
const TORCH_HIGH := 27.0        # quanto stanno sopra la passerella
const TORCH_ENERGY := 4.2
const SHADOW_TORCHES := 3       # quante, le piu' vicine, fanno anche le ombre (le altre fanno solo luce)


func _make_lights() -> void:
	moon = DirectionalLight3D.new()
	moon.light_color = Color(0.52, 0.65, 1.0)
	moon.light_energy = 0.75
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 80.0
	root.add_child(moon)
	var dark: Dictionary = rules.puzzles.of("buio")
	var unlit_from := float(rules.floors[dark["f"]]["a"]) - 8.0
	var unlit_to := float(rules.floors[dark["f"]]["b"]) + 8.0
	for f in rules.floors.size():
		if f == int(dark["f"]):
			continue
		var fl: Dictionary = rules.floors[f]
		var u := float(fl["a"]) + 34.0
		while u < float(fl["b"]) - 12.0:
			var in_dark: bool = u > unlit_from and u < unlit_to and absi(f - int(dark["f"])) == 1
			if fposmod(u, ClimbRules.SIDE) < ClimbRules.FACE - 6.0 and not in_dark:
				_torch(u, rules.floor_y(f, u) + TORCH_HIGH)
			u += TORCH_EVERY


## una torcia nel suo anello di ferro: bastone, stracci, fiamma, alone e la luce
func _torch(u: float, y: float) -> void:
	var s := ClimbSet.on_tower(u, y, 0.0)
	var node := Node3D.new()
	root.add_child(node)
	node.position = (s[0] as Vector3) * V
	node.basis = Basis(Vector3.UP, s[1])
	if set_builder.nuova:
		_torch_new(node, u, y)
		return
	_part(node, Vector3(0, -3.0, 1.6), Vector3(2.4, 1.4, 3.2), Color.html("#23222a"))        # la staffa
	var stick := _part(node, Vector3(0, -1.2, 4.2), Vector3(1.2, 7.4, 1.2), Color.html("#3b2a1d"))
	stick.rotation.x = 0.32
	_part(node, Vector3(0, 2.2, 5.4), Vector3(2.2, 1.8, 2.2), Color.html("#2a1a12"))
	var flame := Node3D.new()
	node.add_child(flame)
	flame.position = Vector3(0, 4.2, 5.6) * V
	_part(flame, Vector3(0, 0.4, 0), Vector3(2.4, 2.4, 2.4), Color(1.0, 0.45, 0.1, 0.1))
	_part(flame, Vector3(0.2, 2.2, 0), Vector3(1.5, 2.0, 1.5), Color(1.0, 0.7, 0.2, 0.08))
	_part(flame, Vector3(-0.2, 3.8, 0), Vector3(0.7, 1.4, 0.7), Color(1.0, 0.9, 0.5, 0.05))
	_torch_light(node, flame, u, y)


## grafica nuova: anelli di ferro, bastone, gabbietta attorno alla fiamma (scenes/torre/torcia_gotica.tscn)
func _torch_new(node: Node3D, u: float, y: float) -> void:
	var t: Node3D = (load("res://scenes/torre/torcia_gotica.tscn") as PackedScene).instantiate()
	node.add_child(t)
	SceneBake.live_materials(t, {"wood": set_builder.wood_mat})
	var flame := Node3D.new()
	node.add_child(flame)
	flame.position = Vector3(0, 0.46, 0.64)
	var fuoco: Node3D = t.get_node("Fuoco")
	t.remove_child(fuoco)
	flame.add_child(fuoco)
	(fuoco as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_torch_light(node, flame, u, y)


func _torch_light(node: Node3D, flame: Node3D, u: float, y: float) -> void:
	var halo := ClimbSet.soft_quad(flame, Vector2(1.7, 2.0), Color(1.0, 0.55, 0.18, 0.3), true)
	(halo[0] as Node3D).position = Vector3(0, 1.8, 1.0) * V
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.26)
	light.omni_range = 9.5
	light.omni_attenuation = 1.15
	light.light_energy = TORCH_ENERGY
	light.shadow_bias = 0.06
	node.add_child(light)
	light.position = Vector3(0, 6.5, 12.0) * V      # staccata dal muro: cosi' le ombre si allungano sulla pietra
	var front := ClimbSet.on_tower(u, y + 4.0, 11.0)
	set_builder.flames.append((front[0] as Vector3) * V)
	torches.append({"node": node, "flame": flame, "light": light, "u": u, "y": y, "phase": u * 0.37})


## le fiamme tremolano; si accendono solo le luci vicine alla quota della camera e le piu' vicine fanno ombra
func _view_lights() -> void:
	if moon == null:
		return
	# la luna arriva sempre di sbieco da destra, cosi' girando attorno alla torre le ombre restano leggibili
	moon.rotation = Vector3(-0.62, cam_yaw + 0.95, 0.0)
	var lit: Array = []
	for tc: Dictionary in torches:
		var light: OmniLight3D = tc["light"]
		var far: float = absf(float(tc["y"]) - cam_y) * V
		var shown := far < 15.0 and _facing(tc["u"]) > -0.35
		light.visible = shown
		if shown:
			lit.append([far + (1.0 - _facing(tc["u"])) * 9.0, light])
		var flick := 1.0 + 0.13 * sin(rules.t * 13.0 + float(tc["phase"])) + 0.07 * sin(rules.t * 29.0 + float(tc["phase"]) * 2.3)
		light.light_energy = TORCH_ENERGY * flick
		(tc["flame"] as Node3D).scale = Vector3(1.0, flick, 1.0)
	lit.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	for i in lit.size():
		(lit[i][1] as OmniLight3D).shadow_enabled = i < SHADOW_TORCHES


# ------------------------------------------------------------------ le passerelle che si muovono
## un nodo posato sul muro in (u, y), orientato come le assi: x lungo la strada, y in su, z verso fuori
func _on_wall(u: float, y: float, o := 5.6) -> Node3D:
	var n := Node3D.new()
	root.add_child(n)
	_set_on_wall(n, u, y, o)
	return n


func _set_on_wall(n: Node3D, u: float, y: float, o := 5.6) -> void:
	var s := ClimbSet.on_tower(u, y, o)
	n.position = (s[0] as Vector3) * V
	n.basis = Basis(Vector3.UP, s[1])


## un tratto di tavolato: assi di legno una accanto all'altra, con i bordi di ferro
func _deck(parent: Node3D, from_x: float, wide: float, col: Color, iron := true) -> void:
	var wood: Material = set_builder.wood_mat
	var many := maxi(1, int(round(wide / 5.2)))
	for i in many:
		var w := wide / many
		_part(parent, Vector3(from_x + w * (i + 0.5), -1.5, 0.0), Vector3(w - 0.5, 2.6, 10.4), ClimbSet.tone("#5a3e28", 0.85 + 0.25 * ClimbSet.hash3(i, wide)) * col, wood)
	if iron:
		for z: float in [-4.6, 4.6]:
			_part(parent, Vector3(from_x + wide * 0.5, -3.1, z), Vector3(wide, 1.0, 1.0), Color(0.16, 0.16, 0.2), wood)


func _make_platforms() -> void:
	var wood: Material = set_builder.wood_mat
	for g: Dictionary in rules.gaps:
		var f: int = g["f"]
		var a: float = g["a"]
		var b: float = g["b"]
		var wide := b - a
		var nodes: Array = []
		match str(g["kind"]):
			"botola":      # due ante incernierate ai bordi, con le piastre di ferro sui cardini
				for side: float in [1.0, -1.0]:
					var hinge := _on_wall(a if side > 0.0 else b, rules.floor_y(f, a if side > 0.0 else b))
					var leaf := Node3D.new()
					hinge.add_child(leaf)
					_deck(leaf, 0.0 if side > 0.0 else -wide * 0.5, wide * 0.5, Color(1.15, 1.0, 0.85))
					_part(hinge, Vector3(0, -1.0, 0.0), Vector3(2.2, 2.2, 11.4), Color(0.45, 0.34, 0.14), wood)
					nodes.append(leaf)
			"ruota":      # il trave che gira sul suo perno
				var mid := (a + b) * 0.5
				var pivot := _on_wall(mid, rules.floor_y(f, mid))
				var beam := Node3D.new()
				pivot.add_child(beam)
				_deck(beam, -wide * 0.5, wide, Color(0.9, 0.95, 1.05))
				beam.position.y = -1.5 * V
				for child in beam.get_children():
					(child as Node3D).position.y += 1.5 * V
				_part(pivot, Vector3(0, -1.5, 5.8), Vector3(4.6, 4.6, 1.6), Color(0.55, 0.42, 0.16), wood)
				_part(pivot, Vector3(0, -1.5, -4.0), Vector3(2.0, 2.0, 11.0), Color(0.18, 0.18, 0.22), wood)
				nodes.append(beam)
			"scorre":      # la piattaforma appesa alle catene, sulla sua rotaia
				var cart := _on_wall(a, rules.floor_y(f, a))
				_deck(cart, 0.0, ClimbRules.SLIDE_PLANK, Color(1.05, 1.1, 0.95))
				for x: float in [2.0, ClimbRules.SLIDE_PLANK - 2.0]:
					for link in 9:
						_part(cart, Vector3(x, 2.0 + link * 3.0, -3.6), Vector3(1.1 if link % 2 else 0.6, 2.4, 0.6 if link % 2 else 1.1), Color(0.5, 0.5, 0.58), wood)
				var steps := int(wide / 6.0)
				for i in steps:
					var u := a + wide * (i + 0.5) / steps
					var rail := _on_wall(u, rules.floor_y(f, u), 1.6)
					_part(rail, Vector3(0, -5.4, 0), Vector3(wide / steps + 0.6, 1.4, 1.4), Color(0.2, 0.2, 0.25), wood)
					# il binario in alto, a cui sono appese le catene (prima pendevano nel vuoto)
					var alto := _on_wall(u, rules.floor_y(f, u), 2.0)
					_part(alto, Vector3(0, 29.8, 0), Vector3(wide / steps + 0.6, 1.8, 1.8), Color(0.2, 0.2, 0.25), wood)
					_part(alto, Vector3(0, 28.6, 0), Vector3(wide / steps + 0.6, 0.5, 3.0), Color(0.34, 0.34, 0.4), wood)
				nodes.append(cart)
			"marcia":      # assi annerite e storte
				for i2 in ClimbRules.ROT_PLANKS:
					var w2 := wide / ClimbRules.ROT_PLANKS
					var from := a + w2 * i2
					var plank := _on_wall(from + w2 * 0.5, rules.floor_y(f, from + w2 * 0.5))
					var board := Node3D.new()
					plank.add_child(board)
					# nere di marcio, strette e storte, col muschio e le spaccature chiare: si devono riconoscere prima di metterci il piede
					_deck(board, -w2 * 0.5 + 1.1, w2 - 2.2, Color(0.42, 0.5, 0.34), false)
					_part(board, Vector3(w2 * 0.1, 0.05, 1.8), Vector3(w2 * 0.55, 0.5, 3.0), Color(0.16, 0.27, 0.1), wood)
					for crack in 3:
						var splinter := _part(board, Vector3((crack - 1) * w2 * 0.22, 0.15, -1.5 + crack * 1.6), Vector3(0.45, 0.35, 5.2), Color(0.62, 0.5, 0.3), wood)
						splinter.rotation.y = (ClimbSet.hash3(crack, i2, a) - 0.5) * 1.3
					board.rotation.z = (ClimbSet.hash3(i2, a) - 0.5) * 0.2
					nodes.append(board)
		platforms.append({"gap": g, "nodes": nodes})


func _view_platforms() -> void:
	var now := rules.t
	for row: Dictionary in platforms:
		var g: Dictionary = row["gap"]
		var nodes: Array = row["nodes"]
		match str(g["kind"]):
			"botola":
				var c := rules.cycle(g)
				var open := 0.0
				var jitter := 0.0
				if c >= ClimbRules.TRAP_SHUT:
					var k := c - ClimbRules.TRAP_SHUT
					open = clampf(k / 0.18, 0.0, 1.0) * clampf((ClimbRules.TRAP_TIME - c) / 0.22, 0.0, 1.0)
				elif c > ClimbRules.TRAP_SHUT - ClimbRules.TRAP_WARN:
					jitter = sin(now * 60.0) * 0.035
				for i in nodes.size():
					(nodes[i] as Node3D).rotation.z = (-1.0 if i == 0 else 1.0) * open * 1.42 + jitter
			"ruota":
				var c2 := rules.cycle(g)
				var angle := 0.0
				if c2 >= ClimbRules.SPIN_HOLD:
					angle = PI * smoothstep(0.0, 1.0, (c2 - ClimbRules.SPIN_HOLD) / (ClimbRules.SPIN_TIME - ClimbRules.SPIN_HOLD))
				elif c2 > ClimbRules.SPIN_HOLD - 0.55:
					angle = sin(now * 55.0) * 0.03
				(nodes[0] as Node3D).rotation.z = angle
			"scorre":
				var from := rules.slide_at(g)
				_set_on_wall(nodes[0], from, rules.floor_y(g["f"], from))
			"marcia":
				for i2 in nodes.size():
					var board: Node3D = nodes[i2]
					var stepped: float = g["planks"][i2]
					var gone := now - stepped - ClimbRules.ROT_BREAK if stepped >= 0.0 else -1.0
					board.visible = gone < 0.9
					if stepped < 0.0:
						board.position = Vector3(0, (ClimbSet.hash3(i2, g["a"], 3.0) - 0.7) * 1.3 * V, 0)
						board.rotation.x = 0.0
					elif gone < 0.0:      # scricchiola e si piega
						board.position = Vector3(0, sin(now * 70.0) * 0.5 * V, 0)
					else:
						board.position = Vector3(0, -85.0 * gone * gone * V, 0)
						board.rotation.x = gone * 3.0


func _make_clouds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var top_y := float(rules.floors[rules.top]["y"])
	for n in CLOUD_BANDS.size():
		var band: Array = CLOUD_BANDS[n]
		var y: float = float(band[0]) if n == 0 else float(band[0]) * top_y
		for i in int(band[2]):
			for puff in 5:
				var made := ClimbSet.soft_quad(root, Vector2(rng.randf_range(5.5, 12.0), rng.randf_range(0.8, 2.2)), Color(0.6, 0.64, 0.76, 0.0))
				clouds.append([made[0], made[1], i * TAU / int(band[2]) + n * 0.7 + (puff - 2) * 0.12 + rng.randf_range(-0.05, 0.05), y + rng.randf_range(-22.0, 22.0),
						ClimbRules.R + 34.0 + rng.randf_range(-6.0, 14.0), (0.07 + 0.02 * (n % 2)) * (-1.0 if n % 2 else 1.0), float(band[1]), true])
	# nubi basse e lontane, dietro la torre
	for i2 in 70:
		var made2 := ClimbSet.soft_quad(root, Vector2(rng.randf_range(16.0, 34.0), rng.randf_range(3.0, 6.0)), Color(0.5, 0.54, 0.7, 0.0))
		clouds.append([made2[0], made2[1], rng.randf() * TAU, rng.randf_range(-10.0, top_y + 90.0), rng.randf_range(260.0, 520.0),
				rng.randf_range(0.006, 0.02), rng.randf_range(0.05, 0.12), false])


# ------------------------------------------------------------------ comandi
func _input_now() -> Dictionary:
	if bot.is_valid():
		return bot.call(self)
	var held := Input.is_physical_key_pressed(KEY_SPACE)
	var fire := Input.is_physical_key_pressed(KEY_J) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	for pad in Input.get_connected_joypads():
		held = held or Input.is_joy_button_pressed(pad, JOY_BUTTON_A)
		fire = fire or Input.is_joy_button_pressed(pad, JOY_BUTTON_RIGHT_SHOULDER)
	if main.player.st <= 0.5:      # la magia del bastone costa stamina come nel resto del gioco: a secco non parte
		fire = false
	var edge := held and not jump_held
	jump_held = held
	var key_e := Input.is_physical_key_pressed(KEY_E)
	var use := (key_e and not use_held) or Input.is_action_just_pressed("summon")
	use_held = key_e
	if rules.boss.active():
		var roll := Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_physical_key_pressed(KEY_K)
		for pad2 in Input.get_connected_joypads():
			roll = roll or Input.is_joy_button_pressed(pad2, JOY_BUTTON_B)
		var dash := roll and not dash_held
		dash_held = roll
		return {"use": false, "dir": Input.get_axis("move_left", "move_right"), "depth": Input.get_axis("move_up", "move_down"),
				"up": false, "down": false, "jump": edge, "dash": dash, "fire": fire, "flask": Input.is_action_just_pressed("flask")}
	return {"use": use, "dir": Input.get_axis("move_left", "move_right"), "up": Input.get_action_strength("move_up") > 0.45,
			"down": Input.get_action_strength("move_down") > 0.45, "jump": edge, "fire": fire, "flask": Input.is_action_just_pressed("flask")}


# ------------------------------------------------------------------ ciclo
const MAX_STEP := 0.034
const MAX_FRAME := 0.2


func _process(dt: float) -> void:
	if finished or root == null:
		return
	visible = main.state == "play"
	if main.state != "play" or main.ufo != self:
		return
	if rules.intro_wait and scala == null and (sk.cine == null or not sk.cine.active):      # la cutscene e' finita (o chiusa dall'editor)
		if edit_intro:
			finish(false)
			return
		_intro_over()
	# il tempo e' quello vero anche con pochi fotogrammi (oltre il limite, solo dopo uno scatto, si rallenta)
	advance(minf(dt, MAX_FRAME))


## un fotogramma di gioco (le prove lo chiamano con passi fissi)
func advance(dt: float) -> void:
	var p: Player = main.player
	p.inv = 1.0
	p.position = start_pos
	note_t -= dt
	shake = maxf(0.0, shake - dt * 3.0)
	fade = maxf(0.0, fade - dt / 1.3)
	var inp := _input_now()
	if over == "":
		p.tick_vitals(dt)
		p.inv = 1.0
		_flask(dt, bool(inp.get("flask", false)))
		# le regole avanzano a passi corti, per non attraversare le collisioni; i tasti appena premuti valgono una volta
		var steps := maxi(1, ceili(dt / MAX_STEP - 0.001))
		for i in steps:
			if over != "":
				break
			rules.step(dt / steps, inp, p)
			_events()
			inp["jump"] = false
			inp["dash"] = false
			inp["use"] = false
			if over == "" and rules.at_goal():
				over = "won"
				over_t = WIN_TIME
				main.snd("level")
				main.shake(7.0)
				say("HAI PRESO 1,21 GIGOWATT!")
	else:
		over_t -= dt
		if over == "dead" and over_t <= 0.0:
			_rise_again()
		elif over == "won" and over_t <= 0.0:
			finish(true)
			return
	_update_view(dt)
	ctl.queue_redraw()


func _flask(dt: float, pressed: bool) -> void:
	var p: Player = main.player
	if pressed and drink <= 0.0 and p.flasks > 0 and p.hp < p.max_hp:
		p.flasks -= 1
		drink = FLASK_TIME
		main.snd("page")
	if drink > 0.0:
		drink -= dt
		if drink <= 0.0:
			p.hp = minf(p.max_hp, p.hp + p.max_hp * ClimbRules.FLASK_HEAL)
			_float_text("+VITA", rules.h["u"], float(rules.h["y"]) + 24.0)


func _float_text(text: String, u: float, y: float) -> void:
	floating.append([text, u, y, 0.9])


func _spark(u: float, y: float, col: Color, count: int) -> void:
	for i in count:
		var n := Node3D.new()
		root.add_child(n)
		_part(n, Vector3.ZERO, Vector3.ONE * randf_range(1.0, 2.2), col)
		sparks.append({"node": n, "u": u, "y": y, "vu": randf_range(-34.0, 34.0), "vy": randf_range(-10.0, 46.0), "life": randf_range(0.3, 0.65)})


func _souls(n: int, u: float, y: float) -> void:
	if n > 0:
		main.player.add_souls(n)
		_float_text("+%d" % n, u, y)


## cio' che e' successo nelle regole: suoni, schegge, anime, ferite
func _events() -> void:
	var p: Player = main.player
	for ev: Array in rules.events:
		var u: float = ev[1]
		var y: float = ev[2]
		var value: int = ev[3]
		if rules.boss.active():
			_summit_event(str(ev[0]), u, y, value)
			continue
		match str(ev[0]):
			"intro_boss":
				if edit_intro:
					_play_intro()
				else:
					_ladder_start()
			"presidio":
				_spark(u, y + 8.0, Color(0.6, 0.4, 0.9, 0.4), 12)
				main.snd("hit")
			"tratto_enigma":
				say(ClimbPuzzles.INTRO[rules.puzzles.list[value]["kind"]])
			"scintilla":
				puzzle_view.spark_to(value, u, y)
				main.snd("page")
			"frattura":
				say("LA FRATTURA SI APRE: RAGGIUNGILA ED EVOCA (%s)" % ("Y" if main.use_pad else "E / N"))
				main.snd("level")
				main.shake(3.0)
			"giro":
				main.snd("bonfire")      # non "laser": dura sei secondi e mezzo e resta sotto tutto l'enigma
			"evocato":
				var good: Dictionary = rules.puzzles.list[value]
				puzzle_view.result(value, true)
				_spark(u, y, Color(0.55, 0.9, 1.0, 0.3), 18)
				say(ClimbPuzzles.USEFUL[good["kind"]][good["item"]])
				main.snd("level")
				main.shake(3.5)
			"inutile":
				var bad: Dictionary = rules.puzzles.list[value]
				puzzle_view.result(value, false)
				_spark(u, y, Color(0.5, 0.3, 0.7, 0.4), 14)
				say("%s... %s FINISCE NELLA FORGIA." % [ClimbPuzzles.item_name(bad["last"]), ClimbPuzzles.MISS[bad["kind"]]])
				if not practice and Chrono.JUNK.has(bad["last"]):      # non va perso: e' un anacronismo come gli altri
					Chrono.owned[bad["last"]] = int(Chrono.owned.get(bad["last"], 0)) + 1
				main.snd("hurt")
			"risolto":
				_souls(value, u, y + 8.0)
				say("PASSAGGIO LIBERO")
				main.snd("level")
				main.shake(4.0)
			"tratto":
				p.hp = p.max_hp
				p.st = p.max_st
				p.flasks = p.max_flasks
				_float_text("VITA E FIALE RIPRISTINATE", u, y + 22.0)
				say("TRATTO SUPERATO: DA QUI SI RIPARTE")
				if not practice:
					main.persist["torre"] = rules.checkpoint
			"montacarichi", "decollo":
				main.snd("level")
				main.shake(3.0)
			"raffica":
				say("IL VENTO TI RIBUTTA INDIETRO")
				main.snd("hurt")
			"soffio":
				_spark(u, y, Color(0.5, 0.7, 0.9, 0.5), 7)
				say("IL VENTO SPEGNE UN BRACIERE")
			"braciere":
				_spark(u, y, Color(0.5, 0.85, 1.0, 0.2), 10)
				main.snd("bonfire")
			"toc":
				_spark(u, y, Color(0.5, 0.45, 0.35), 4)
				puzzle_view.strike(value)
				say("LA CAMPANELLA FA SOLO TOC: PRIMA TROVA L'ORDINE")
				main.snd("hit")
			"rintocco":
				_spark(u, y, Color(0.6, 1.0, 0.6, 0.2), 9)
				puzzle_view.strike(value)
				_ring([1.5, 1.9, 2.4][value])
			"stonata":
				puzzle_view.strike(value)
				say("NOTA SBAGLIATA: SI SVEGLIA IL CAMPANILE")
				_ring(0.62)
				shake = maxf(shake, 0.7)
			"pentola":
				_spark(u, y, Color(0.85, 0.85, 0.95, 0.4), 8)
				puzzle_view.turned(value)
				_ring(2.9 + 0.35 * value)
			"allineate":
				say("IL RAGGIO ARRIVA AL SIGILLO!")
				main.snd("zap")
				shake = 1.0
			"sigillo":
				_spark(u, y, Color(0.75, 0.92, 1.0, 0.15), 40)
				puzzle_view.after_seal()
				main.shake(8.0)
			"scorri":
				pass
			"campana":
				if _bell_sound.stream != null:
					_bell_sound.pitch_scale = randf_range(0.92, 1.1)
					_bell_sound.play()
			"salto":
				main.snd("page")
			"magia":
				main.snd("swing")
				var arma: Dictionary = p.weapon()
				p.spend(float(Rpg.FAM[str(arma["f"])]["lc"]) * Rpg.st_mult(arma))
			"colpito":
				_spark(u, y, Color(0.75, 0.5, 1.0, 0.4), 6)
				main.snd("hit")
			"abbattuto":
				_spark(u, y, Color(0.82, 0.8, 0.72), 10)
				_souls(value, u, y + 10.0)
				main.snd("hit")
			"corvo":
				main.snd("corvo_%d" % randi_range(1, 4))      # arrivano di continuo: col grido della ferita sembrava un urlo senza fine
			"corvo_giu":
				_spark(u, y, Color(0.2, 0.22, 0.3), 12)
				_souls(value, u, y)
			"rimbalzo":
				_spark(u, y, Color(0.9, 0.7, 0.3, 0.5), 5)
			"scavalcata", "rampa":
				_souls(value, u, y + 8.0)
			"tonfo":
				if absf(y - float(rules.h["y"])) < 50.0:
					shake = maxf(shake, 0.35)
			"recupero":
				p.add_souls(value)
				_float_text("+%d ISTANTI RIPRESI" % value, u, y + 20.0)
				main.snd("level")
			"male", "vuoto":
				p.hp -= p.max_hp * value / 100.0
				shake = 1.0
				main.snd("hurt")
				_spark(u, y, Color(0.45, 0.06, 0.06), 3)
				if p.hp <= 0.0:
					die()
				elif str(ev[0]) == "vuoto":      # si torna all'inizio della rampa, i nemici restano come sono
					_back_on_ramp()
	rules.events.clear()


## cio' che succede sulla vetta; qui gli eventi portano la posizione sul piano (x, z)
func _summit_event(what: String, x: float, z: float, value: int) -> void:
	var p: Player = main.player
	var at := Vector3(x, 8.0, z)
	match what:
		"boss_sveglia":      # un rintocco: la campana grande, appesa nel buio, si muove
			main.snd2("gigowatt_sveglia", "")
			shake = 0.5
			_ring(0.42)
		"boss_presa":        # la mano artiglia il tetto
			summit.burst(rules.boss.hands[value] + Vector3(0, 2.0, 6.0), Color(0.52, 0.48, 0.52, 0.4), 30)
			main.snd2("gigowatt_" + what.trim_prefix("boss_"), "slam")
			main.shake(9.0)
			shake = 1.5
		"boss_tira":         # le catene lo calano: le gambe si aprono e artigliano il bordo
			summit.burst(Vector3(0, 2.0, -76.0), Color(0.45, 0.42, 0.46, 0.4), 24)
			main.snd2("gigowatt_" + what.trim_prefix("boss_"), "slam")
			shake = 0.8
			_ring(0.5)
		"boss_urlo":
			say("GIGOWATT SI DESTA")
			main.snd2("gigowatt_" + what.trim_prefix("boss_"), "roar")
			main.shake(12.0)
			shake = 2.0
			_ring(0.38)
		"boss_carica", "boss_carica_spazzata", "boss_carica_rintocco":
			main.snd2("gigowatt_" + what.trim_prefix("boss_"), "page")
		"boss_spazzata":
			main.snd2("gigowatt_" + what.trim_prefix("boss_"), "swing")
			shake = 0.5
		"boss_slam":
			summit.burst(at, Color(0.65, 0.55, 0.7, 0.35), 26)
			main.snd2("gigowatt_" + what.trim_prefix("boss_"), "slam")
			main.shake(8.0)
			shake = 1.3
		"boss_rintocco":
			main.snd2("gigowatt_rintocco", "")
			_ring(0.58)
			main.shake(6.0)
			shake = 0.9
		"boss_aperto":       # si scarica: gli isolatori sono scoperti
			_summit_text("GLI ISOLATORI!", rules.boss.shackle_pos(rules.boss.side) + Vector3(0, 30.0, 0))
			main.snd2("gigowatt_" + what.trim_prefix("boss_"), "level")
			shake = 1.2
		"boss_fulmine":      # il tuono: sul tetto (value 1) o sull'asta
			main.snd2("gigowatt_" + what.trim_prefix("boss_"), "slam")
			main.shake(10.0 if value == 1 else 7.0)
			shake = 1.6 if value == 1 else 1.0
		"boss_corto":        # rotti gli isolatori lo regge solo la corrente
			say("LO REGGE SOLO LA CORRENTE")
			main.snd2("gigowatt_" + what.trim_prefix("boss_"), "roar")
			main.shake(10.0)
			shake = 1.5
		"boss_colpito":
			var weak: Vector3 = rules.boss.weak_point()
			if weak == Vector3.INF:
				weak = rules.boss.face_pos() if value > 1 else rules.boss.shackle_pos(rules.boss.side)
			summit.burst(weak, Color(0.9, 0.45, 0.75, 0.35), 9)
			_summit_text("-%d" % value, weak + Vector3(0, 12.0, 8.0))
			main.snd2("gigowatt_" + what.trim_prefix("boss_"), "hit")
		"boss_parato":
			main.snd2("gigowatt_parato", "")
			summit.burst(Vector3(x, value, z), Color(0.7, 0.68, 0.75, 0.3), 4)
		"boss_manetta":
			summit.burst(rules.boss.shackle_pos(value), Color(0.6, 0.95, 1.0, 0.2), 34)
			say("UNA CATENA CEDE")
			main.snd2("gigowatt_" + what.trim_prefix("boss_"), "slam")
			main.shake(10.0)
			shake = 1.6
		"boss_onda_furia":
			main.snd2("gigowatt_" + what.trim_prefix("boss_"), "level")
			shake = 0.7
		"boss_furia":
			say("GIGOWATT INFURIA")
			main.snd2("gigowatt_" + what.trim_prefix("boss_"), "roar")
			main.shake(10.0)
			shake = 1.5
		"boss_morto":
			summit.burst(rules.boss.face_pos(), Color(0.65, 0.35, 0.8, 0.3), 46)
			main.player.add_souls(value)
			_summit_text("+%d" % value, Vector3(0, 40.0, 0.0))
			say("GIGOWATT PRECIPITA. PRENDI IL FULMINE")
			main.snd2("gigowatt_" + what.trim_prefix("boss_"), "level")
			main.shake(12.0)
			shake = 2.0
		"magia":
			main.snd("swing")
		"male":
			p.hp -= p.max_hp * value / 100.0
			shake = 1.0
			main.snd("hurt")
			summit.burst(at, Color(0.9, 0.2, 0.2), 8)
			if p.hp <= 0.0:
				die()


func _summit_text(text: String, at: Vector3) -> void:
	summit.floating.append([text, at, 0.9])


func _ring(pitch: float) -> void:
	if _chime_sound.stream != null:
		_chime_sound.pitch_scale = pitch
		_chime_sound.play()


func _back_on_ramp() -> void:
	var f: int = rules.h["f"]
	var u: float = ClimbRules.START_U if f == 0 else float(rules.good_ladder(f - 1)["u"])
	rules.h["u"] = u
	rules.h["y"] = rules.floor_y(f, u)
	rules.h["state"] = "walk"
	rules.h["umbrella"] = false
	rules.h["inv"] = 1.8


func die() -> void:
	if over != "":
		return
	var p: Player = main.player
	p.hp = 0.0
	var f: int = rules.h["f"]
	var u := clampf(rules.h["u"], float(rules.floors[f]["a"]) + 3.0, float(rules.floors[f]["b"]) - 3.0)
	if rules.boss.active():      # le anime restano all'imbocco della cella, dove ci si puo' tornare prima del duello
		u = float(rules.floors[f]["a"]) + 12.0
	if p.souls > 0:      # una macchia sola: quella di prima si perde
		rules.stain = {"u": u, "y": rules.floor_y(f, u), "f": f, "souls": p.souls}
		p.souls = 0
	over = "dead"
	over_t = DEAD_TIME
	rules.h["state"] = "dead"
	main.shake(6.0)


# ------------------------------------------------------------------ la scala della vetta
const SCALA_ALTA := 120.0      # quanto muro copre (Kilgore e' alto 16)
const SCALA_OLTRE := 10.0      # di fianco al sigillo, che altrimenti ne copre il piede


func _ladder_start() -> void:
	scala = (load("res://scenes/torre/scala_vetta.tscn") as PackedScene).instantiate()
	add_child(scala)
	(scala.get_node("Regia") as AnimationPlayer).play("scala")
	scala_da = float(rules.h["u"])
	scala_nodo = _on_wall(rules.goal_u + SCALA_OLTRE, rules.floor_y(rules.top, rules.goal_u + SCALA_OLTRE))
	var drop := Node3D.new()
	drop.name = "Scala"
	scala_nodo.add_child(drop)
	var wood: Material = set_builder.wood_mat
	for x: float in [-3.4, 3.4]:
		_part(drop, Vector3(x, SCALA_ALTA * 0.5, 0.0), Vector3(1.4, SCALA_ALTA, 1.4), ClimbSet.tone("#6a4a2c", 1.0), wood)
	var y := 2.5
	while y < SCALA_ALTA:
		_part(drop, Vector3(0.0, y, 0.2), Vector3(6.8, 0.9, 1.0), ClimbSet.tone("#8a6438", 0.85 + 0.3 * ClimbSet.hash3(y, 3.0)), wood)
		y += 4.2
	drop.position.y = SCALA_ALTA * V
	main.snd("page")


## muove scala e Kilgore con i valori della scena: le regole sono ferme, qui si tocca solo dov'e' lui
func _ladder_step(dt: float) -> void:
	var u: float = rules.goal_u + SCALA_OLTRE      # al centro della scala, non al sigillo
	var floor_at: float = rules.floor_y(rules.top, u)
	var drop := scala_nodo.get_node("Scala") as Node3D
	var was := drop.position.y
	drop.position.y = (1.0 - float(scala.get("caduta"))) * SCALA_ALTA * V
	if was > 0.05 and drop.position.y <= 0.05:      # tocca terra
		main.shake(7.0)
		main.snd("hit")
		_spark(u, floor_at + 1.0, Color(0.7, 0.66, 0.6, 0.35), 18)
	var passo := float(scala.get("passo"))
	var salita := float(scala.get("salita"))
	var h: Dictionary = rules.h
	h["inv"] = 0.0
	h["cast"] = 0.0
	if salita > 0.0:
		h["state"] = "climb"
		h["u"] = u
		h["y"] = floor_at + salita * float(scala.get("quota_salita"))
		h["walk"] = float(h["walk"]) + dt
	else:
		h["state"] = "walk"
		var at := lerpf(scala_da, u, passo)
		if absf(at - float(h["u"])) > 0.001:
			h["walk"] = float(h["walk"]) + dt
			h["face"] = signf(at - float(h["u"]))
		h["u"] = at
		h["y"] = rules.floor_y(rules.top, at)
	fade = float(scala.get("buio"))
	if not (scala.get_node("Regia") as AnimationPlayer).is_playing():
		_ladder_end()


## al nero: Kilgore torna sul piano (li' comincia il duello) e partono le schermate di Gigowatt
func _ladder_end() -> void:
	scala.queue_free()
	scala = null
	scala_nodo.queue_free()
	scala_nodo = null
	rules.h["state"] = "walk"
	rules.h["y"] = rules.floor_y(rules.top, rules.h["u"])
	_play_intro()


## prima dello scontro: le schermate di titolo (cutscene "gigowatt_intro", modificabile con F6). Poi lo scontro comincia
## con un fade in dal nero
func _play_intro() -> void:
	var c := W3DCine.new()
	c.on_done = _intro_over
	if c.start(sk, "gigowatt_intro", edit_intro):
		sk.cine = c
	else:
		_intro_over()


func _intro_over() -> void:
	rules.intro_done = true
	rules.intro_wait = false
	fade = 1.0
	cam_set = false


func _rise_again() -> void:
	var p: Player = main.player
	over = ""
	p.hp = p.max_hp
	p.st = p.max_st
	p.mana = p.max_mana
	p.flasks = p.max_flasks
	drink = 0.0
	var duel: bool = rules.boss.state != "sleep"      # caduto durante il duello con Gigowatt: si rientra alla soglia della cella, non dieci metri piu' in basso
	rules.restart(rules.checkpoint)
	rules.reached = rules.checkpoint
	if duel:
		rules.h["f"] = rules.top
		rules.h["u"] = float(rules.floors[rules.top]["a"]) + 14.0
		rules.h["y"] = rules.floor_y(rules.top, float(rules.h["u"]))
		rules.reached = rules.top
	summit.node.visible = false
	cam_set = false
	say("RIPARTI DALL'INIZIO DEL TRATTO" + ("" if rules.stain.is_empty() else ": GLI ISTANTI SONO DOVE SEI CADUTO"))


## si scende senza essere arrivati in cima
func leave() -> void:
	finish(false)


func finish(won: bool) -> void:
	if finished:
		return
	finished = true
	set_process(false)
	if won and not practice:
		main.persist.erase("torre")
	if practice:
		main.climb_practice_end.call_deferred(won)
	elif won:
		Campaign.climb_won.call_deferred(main)
	else:
		Campaign.trip_left.call_deferred(main, start_pos)


# ------------------------------------------------------------------ vista
func _angle(u: float) -> float:
	return ClimbSet.on_tower(u, 0.0, 7.0)[1]


## la camera guarda il muro dell'eroe, anticipando un poco quello che sta per arrivare
func _wanted_yaw(u: float) -> float:
	var sum := 0.0
	var n := 0
	var d := -36.0
	while d <= 60.0:
		sum += _angle(maxf(0.0, u + d))
		n += 1
		d += 8.0
	return sum / n + 0.14


## posizione nel riferimento della scalata (in celle) di un punto (u, y) a distanza o dal muro
func spot(u: float, y: float, o: float) -> Vector3:
	return (ClimbSet.on_tower(u, y, o)[0] as Vector3) * V


func _facing(u: float) -> float:
	return cos(_angle(u) - cam_yaw)


## mette una figura sulla passerella, di tre quarti verso chi gioca
func _stand(node: Node3D, u: float, y: float, o: float, face: float) -> void:
	var s := ClimbSet.on_tower(u, y, o)
	node.position = (s[0] as Vector3) * V
	var look := Basis(Vector3.UP, s[1]) * Vector3(face, 0.0, 0.42).normalized()
	node.basis = Basis.looking_at(look, Vector3.UP)


func _update_view(dt: float) -> void:
	sk.stand_material_sync()
	if rules.boss.active():
		_update_summit(dt)
		return
	if scala != null:
		_ladder_step(dt)
		if scala == null:      # finita: da qui la camera e' della cutscene
			return
	_view_lights()
	_view_platforms()
	puzzle_view.update(dt)
	set_builder.follow_world()
	set_builder.set_lamps(base, cam_y * V)
	hud_clock += dt
	var h: Dictionary = rules.h
	var want_yaw := _wanted_yaw(h["u"])
	var want_y: float = float(h["y"]) + 10.0
	if not cam_set:
		cam_yaw = want_yaw
		cam_y = want_y
		cam_set = true
	else:
		cam_yaw += (want_yaw - cam_yaw) * (1.0 - exp(-dt * 4.5))
		cam_y += (want_y - cam_y) * (1.0 - exp(-dt * 5.0))
	_view_hero(dt)
	_view_foes()
	_view_bells()
	_view_bolts(dt)
	var t := rules.t
	# il fulmine non sta mai fermo
	goal_bolt.visible = over != "won" and rules.no_foes
	if goal_bolt.visible:
		var m := ClimbSet.Mesher.new()
		var from := Vector3(0, 2.4, 0)
		for i2 in 5:
			var to := Vector3((1.8 if i2 % 2 else -1.8) * randf_range(0.5, 1.0), from.y + 1.35, randf_range(-1.0, 1.0))
			var d := to - from
			var side := d.normalized().cross(Vector3.BACK).normalized()
			m.box((from + to) * 0.5, Basis(side, d.normalized(), side.cross(d.normalized())), Vector3(0.8, d.length() + 0.3, 0.8), Color(0.8, 0.95, 1.0, 0.2))
			from = to
		goal_bolt.mesh = m.mesh()
	var jerk := sin(rules.throw_t * 30.0) * (0.6 - rules.throw_t) * 9.0 if rules.throw_t < 0.6 else 0.0
	for n in chain_nodes.size():
		var links: Array = chain_nodes[n]
		for i3 in links.size():
			(links[i3] as Node3D).position.x = (sin(t * 1.4 + n * 2 + i3 * 0.15) * i3 * 0.1 + jerk * (i3 / 20.0)) * V
	stain_node.visible = not rules.stain.is_empty()
	if stain_node.visible:
		stain_node.position = spot(rules.stain["u"], float(rules.stain["y"]) + sin(t * 3.0) * 0.8, 7.0)
		stain_node.rotation.y = t * 1.4
	for s: Dictionary in sparks:
		s["life"] = float(s["life"]) - dt
		s["u"] = float(s["u"]) + float(s["vu"]) * dt
		s["vy"] = float(s["vy"]) - 110.0 * dt
		s["y"] = float(s["y"]) + float(s["vy"]) * dt
		var node: Node3D = s["node"]
		node.position = spot(s["u"], s["y"], 8.0)
		node.rotation += Vector3(7.0, 9.0, 5.0) * dt
		if float(s["life"]) <= 0.0:
			node.queue_free()
	sparks = sparks.filter(func(x): return float(x["life"]) > 0.0)
	for f: Array in floating:
		f[2] = float(f[2]) + 12.0 * dt
		f[3] = float(f[3]) - dt
	floating = floating.filter(func(x): return float(x[3]) > 0.0)
	_view_clouds(dt)


## sulla vetta si disegna solo il duello: torce, nubi e dardi della salita si spengono
func _update_summit(dt: float) -> void:
	cam_yaw = 0.0
	cam_y = float(rules.floors[rules.top]["y"]) + Summit.LIFT
	cam_set = false
	set_builder.follow_world()
	set_builder.set_lamps(base, cam_y * V)
	moon.rotation = Vector3(-0.75, 0.7, 0.0)
	for torch: Dictionary in torches:
		(torch["light"] as Light3D).visible = false
	for row: Array in clouds:
		(row[0] as Node3D).visible = false
	for bolt in bolt_nodes:
		(bolt as Node3D).visible = false
	hud_clock += dt
	summit.update(dt)
	for f: Array in summit.floating:
		f[1] = (f[1] as Vector3) + Vector3(0, 14.0 * dt, 0)
		f[2] = float(f[2]) - dt
	summit.floating = summit.floating.filter(func(x): return float(x[2]) > 0.0)


func _view_hero(dt: float) -> void:
	var h: Dictionary = rules.h
	var state: String = h["state"]
	var blink: bool = float(h["inv"]) > 0.0 and int(rules.t * 14.0) % 2 == 0 and over == ""
	climber.visible = state == "climb" and not blink
	hero.visible = state != "climb" and not blink
	var t := rules.t + (over_t if over != "" else 0.0)
	if state == "climb":
		var s := ClimbSet.on_tower(h["u"], h["y"], 6.5)
		climber.position = (s[0] as Vector3) * V
		climber.basis = Basis(Vector3.UP, s[1])
		for i in 2:
			(climber_arms[i] as Node3D).position.y = (1.0 if i else -1.0) * sin(float(h["walk"]) * 11.0) * 2.4 * V
		if climber_ap != null:
			var sale := absf(float(h["walk"]) - climber_walk) > 0.0001
			climber_walk = float(h["walk"])
			var want := "cammina" if sale else "fermo"
			if climber_ap.current_animation != want:
				climber_ap.play(want)
	else:
		var air := state == "air"
		var wind: bool = state == "glide" or bool(h.get("umbrella", false))
		air = air or state == "glide"
		hero_out = move_toward(hero_out, OUT_WIND if wind else OUT_WALL, 26.0 * dt)
		_stand(hero, h["u"], h["y"], hero_out, h["face"])
		if state == "dead":
			var k := clampf((DEAD_TIME - over_t) / 0.55, 0.0, 1.0)
			hero.position.y += sin(k * PI) * 6.0 * V
			hero.rotate_object_local(Vector3.BACK, k * 1.5)
		var cast: float = h["cast"]
		hero.drive({"x": float(h["walk"]) * ClimbRules.WALK * V, "t": t, "face": h["face"], "state": "idle", "air": air, "weapon": "staff",
				"aim": Vector2.RIGHT, "wind": 1.0 if cast > 0.12 else 0.0, "strike": 1.0 if cast > 0.0 and cast <= 0.12 else 0.0})


func _view_foes() -> void:
	var live := {}
	for w: Dictionary in rules.foes:
		var id: int = w["id"]
		live[id] = true
		if not foe_nodes.has(id):
			foe_nodes[id] = _rig(str(ClimbRules.KINDS[w["kind"]]["rig"]))
		var rig: SideRigs.Rig = foe_nodes[id]
		var near: bool = absf(float(w["y"]) - cam_y) < 150.0
		rig.visible = near and not (float(w["hurt"]) > 0.0 and int(rules.t * 30.0) % 2 == 0)
		if not near:
			continue
		_stand(rig, w["u"], w["y"], 7.0, w["dir"])
		if float(w["dead"]) > 0.0:
			rig.rotate_object_local(Vector3.BACK, float(w["dead"]) * 4.0)
		var swing: float = fmod(float(w["swing"]), 1.2) if float(w["swing"]) > 0.0 else -1.0
		rig.drive({"x": float(w["walk"]) * V, "t": rules.t + id * 0.37, "face": w["dir"],
				"state": "idle", "wind": clampf(swing / 0.5, 0.0, 1.0) if swing >= 0.0 and swing < 0.55 else 0.0,
				"strike": 1.0 if swing >= 0.55 and swing < 0.9 else 0.0, "aim": Vector2.RIGHT})
	for w2: Dictionary in rules.crows:
		var cid: int = w2["id"]
		live[cid] = true
		if not foe_nodes.has(cid):
			foe_nodes[cid] = _rig("crow")
		var bird: SideRigs.Rig = foe_nodes[cid]
		bird.visible = true
		# la figura del corvo vola una cella sopra il suo punto
		_stand(bird, w2["u"], float(w2["y"]) - 1.0 / V, 9.0, w2.get("dir", -1.0))
		if float(w2["dead"]) > 0.0:
			bird.rotate_object_local(Vector3.BACK, float(w2["dead"]) * 7.0)
		bird.drive({"x": 0.0, "t": float(w2["t"]), "face": float(w2.get("dir", -1.0)), "state": "dive" if w2["state"] == "dive" else "idle"})
	for old in foe_nodes.keys():
		if not live.has(old):
			(foe_nodes[old] as Node).queue_free()
			foe_nodes.erase(old)


func _view_bells() -> void:
	var live := {}
	for b: Dictionary in rules.bells:
		var id: int = b["id"]
		live[id] = true
		if not bell_nodes.has(id):
			var mi := MeshInstance3D.new()
			mi.mesh = bell_meshes[bool(b["hot"])]
			mi.material_override = fig_mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)
			bell_nodes[id] = mi
		var node: MeshInstance3D = bell_nodes[id]
		var s := ClimbSet.on_tower(b["u"], float(b["y"]) + 4.4, 7.0)
		node.position = (s[0] as Vector3) * V
		node.basis = Basis(Vector3.UP, s[1]) * Basis(Vector3.BACK, float(b["a"]))
		if bool(b["hot"]) and randf() < 0.5:
			_spark(float(b["u"]) + randf_range(2.0, 7.0), float(b["y"]) + randf_range(2.0, 9.0), Color(1.0, 0.55, 0.15, 0.2), 1)
	for old in bell_nodes.keys():
		if not live.has(old):
			(bell_nodes[old] as Node).queue_free()
			bell_nodes.erase(old)


func _view_bolts(_dt: float) -> void:
	while bolt_nodes.size() < rules.bolts.size():
		var n := Node3D.new()
		root.add_child(n)
		for i in 4:
			_part(n, Vector3(-i * 2.4, 0, 0), Vector3.ONE * (3.0 - i * 0.55), Color(0.75, 0.5, 1.0, 0.15 + i * 0.12))
		var halo := ClimbSet.soft_quad(n, Vector2(1.5, 1.5), Color(0.65, 0.4, 1.0, 0.55), true)
		(halo[0] as Node3D).position = Vector3.ZERO
		var fire := Node3D.new()      # il colpo di fuoco, quando la frattura ha dato il calore
		fire.name = "Fuoco"
		n.add_child(fire)
		for k2 in 4:
			_part(fire, Vector3(-k2 * 2.8, sin(k2 * 2.1) * 0.7, 0), Vector3.ONE * (3.8 - k2 * 0.7), [Color(1.0, 0.9, 0.5, 0.05), Color(1.0, 0.65, 0.15, 0.08), Color(1.0, 0.42, 0.08, 0.1), Color(0.85, 0.2, 0.05, 0.15)][k2])
		var glow := ClimbSet.soft_quad(fire, Vector2(1.9, 1.9), Color(1.0, 0.55, 0.15, 0.65), true)
		(glow[0] as Node3D).position = Vector3.ZERO
		bolt_nodes.append(n)
	for k in bolt_nodes.size():
		var node: Node3D = bolt_nodes[k]
		node.visible = k < rules.bolts.size()
		if node.visible:
			var burning: bool = puzzle_view.fiery()
			for part in node.get_children():
				(part as Node3D).visible = (part.name == "Fuoco") == burning
			var m: Dictionary = rules.bolts[k]
			var s := ClimbSet.on_tower(m["u"], m["y"], 7.5)
			node.position = (s[0] as Vector3) * V
			node.basis = Basis(Vector3.UP, s[1]) * Basis.from_scale(Vector3(signf(m["v"]), 1.0, 1.0))


## i banchi girano attorno ai muri; attorno a Kilgore e a cio' che va schivato la foschia si apre
func _view_clouds(_dt: float) -> void:
	var keep_clear: Array = [spot(rules.h["u"], float(rules.h["y"]) + 10.0, 7.0)]
	for b: Dictionary in rules.bells:
		keep_clear.append(spot(b["u"], float(b["y"]) + 4.0, 7.0))
	for w: Dictionary in rules.foes:
		if absf(float(w["y"]) - float(rules.h["y"])) < 80.0:
			keep_clear.append(spot(w["u"], float(w["y"]) + 10.0, 7.0))
	for w2: Dictionary in rules.crows:
		keep_clear.append(spot(w2["u"], w2["y"], 9.0))
	var view_dir := Vector3(sin(cam_yaw), 0.0, cos(cam_yaw))
	for row: Array in clouds:
		var node: MeshInstance3D = row[0]
		var a: float = float(row[2]) + rules.t * float(row[5])
		var radius: float = float(row[4]) * V
		var y: float = float(row[3]) * V + sin(rules.t * 0.35 + a * 3.0) * 0.3
		node.position = Vector3(sin(a) * radius, y, cos(a) * radius)
		var front: bool = row[7]
		var alpha: float = row[6]
		var side := cos(a - cam_yaw)
		if front:
			alpha *= clampf((side + 0.15) * 1.5, 0.0, 1.0)
			for c: Vector3 in keep_clear:
				# distanza sullo schermo: si guarda lungo la direzione della camera
				var rel := node.position - c
				var flat := rel - view_dir * rel.dot(view_dir)
				alpha *= clampf((Vector2(flat.x * flat.x + flat.z * flat.z, 0).x ** 0.5 / 5.0 + absf(flat.y) / 3.0) - 0.25, 0.14, 1.0)
		node.visible = alpha > 0.008
		(row[1] as StandardMaterial3D).albedo_color.a = alpha


## chiamata dal motore 3D
func camera(_dt: float) -> void:
	if root == null or (rules.intro_wait and scala == null):      # durante le schermate di titolo la camera e' della cutscene
		return
	sk.curve = 0.0
	if rules.boss.active():
		summit.camera(sk, shake)
		return
	var dir := Vector3(sin(cam_yaw), 0.0, cos(cam_yaw))
	var wall := ClimbRules.R * V
	var look := base + dir * (wall + 0.8) + Vector3(0.0, cam_y * V + 1.5, 0.0)
	var jitter := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * shake * 0.16
	sk.cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	sk.cam.fov = 37.0
	sk.cam.near = 1.0
	sk.cam.far = 260.0
	sk.cam.position = base + dir * (wall + CAM_DIST) + Vector3(0.0, cam_y * V + 1.5 + CAM_RISE, 0.0) + jitter
	sk.cam.look_at(look + jitter, Vector3.UP)


# ------------------------------------------------------------------ interfaccia
func _text(s: String, pos: Vector2, col: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT, size := 9) -> void:
	var f: Font = Game.font()
	var text := Loc.t(s)
	var x := roundf(pos.x)
	if width > 0.0:
		var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		x += roundf((width - w) * (0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else 1.0))
	var p := Vector2(x, roundf(pos.y))
	for o: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		ctl.draw_string(f, p + o, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, col.a))
	ctl.draw_string(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _bar(y: float, wide: float, frac: float, col: Color) -> void:
	ctl.draw_rect(Rect2(6, y, wide + 2, 6), Color(0, 0, 0, 0.75))
	ctl.draw_rect(Rect2(7, y + 1, wide * clampf(frac, 0.0, 1.0), 4), col)


func _screen(p: Vector3) -> Vector2:
	return sk.cam.unproject_position(base + p) * ctl.size / Vector2(sk.vp.size)


## la campana (o il corvo) che arriva da dietro lo spigolo non si vede: un segno al bordo, piu' forte da vicino
func _draw_warnings() -> void:
	var h: Dictionary = rules.h
	var near := INF
	for b: Dictionary in rules.bells:
		var d: float = float(b["u"]) - float(h["u"])
		if int(b["f"]) == int(h["f"]) and d >= 0.0 and d < 170.0 and _facing(b["u"]) <= 0.62:
			near = minf(near, d)
	var size: Vector2 = ctl.size
	if near < INF:
		var k := clampf(1.0 - near / 170.0, 0.0, 1.0)
		var pulse := 0.55 + 0.45 * sin(rules.t * (6.0 + k * 14.0))
		var y := size.y * 0.55
		var alpha := 0.35 + 0.65 * pulse * (0.4 + 0.6 * k)
		var wide := 14.0 + k * 6.0
		ctl.draw_colored_polygon(PackedVector2Array([Vector2(size.x - 4, y), Vector2(size.x - 4 - wide, y - 6 - k * 4), Vector2(size.x - 4 - wide, y + 6 + k * 4)]), Color(1.0, 0.75, 0.3, alpha))
		_text("DONG!", Vector2(0, y - 12), Color(1.0, 0.88, 0.62, alpha), size.x - 8, HORIZONTAL_ALIGNMENT_RIGHT, 9 + int(k * 5.0))
	for c: Dictionary in rules.crows:
		var right: bool = float(c["u"]) > float(h["u"])
		if float(c["dead"]) <= 0.0 and c["state"] == "fly" and _facing(c["u"]) <= 0.62:
			_text("CRA!", Vector2(0 if right else 8, size.y * 0.3), Color(0.82, 0.86, 1.0, 0.6 + 0.4 * sin(rules.t * 13.0)), size.x - 8, HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT, 12)


## l'interfaccia (vita, stamina, fiale, anime, obiettivo, messaggi) e' quella del gioco, la disegna hud.gd; qui
## restano solo i segni legati a cio' che succede sul muro
func _draw_hud() -> void:
	if fade > 0.0:
		ctl.draw_rect(Rect2(Vector2.ZERO, ctl.size), Color(0, 0, 0, clampf(fade * 1.15, 0.0, 1.0)))
	if rules.boss.active():
		for f1: Array in summit.floating:
			var at1 := _screen(summit.world(f1[1]))
			_text(str(f1[0]), at1 - Vector2(30, 0), Color(1.0, 0.9, 0.55, clampf(float(f1[2]) * 2.0, 0.0, 1.0)), 60.0, HORIZONTAL_ALIGNMENT_CENTER)
		if over == "won":
			ctl.draw_rect(Rect2(Vector2.ZERO, ctl.size), Color(0.8, 0.95, 1.0, clampf(over_t - WIN_TIME + 0.5, 0.0, 0.5)))
		return
	_draw_warnings()
	_draw_prompts()
	for f: Array in floating:
		var at2 := _screen(spot(f[1], f[2], 8.0))
		_text(str(f[0]), at2 - Vector2(30, 0), Color(1.0, 0.9, 0.55, clampf(float(f[3]) * 2.0, 0.0, 1.0)), 60.0, HORIZONTAL_ALIGNMENT_CENTER)
	if over == "won":
		ctl.draw_rect(Rect2(Vector2.ZERO, ctl.size), Color(0.8, 0.95, 1.0, clampf(over_t - WIN_TIME + 0.5, 0.0, 0.5)))


## le scritte attaccate alle cose degli enigmi: quanto manca alla frattura, l'oggetto che gira, il tasto da premere
func _draw_prompts() -> void:
	if over != "":
		return
	var h: Dictionary = rules.h
	var g: Dictionary = rules.puzzles.gate_on(h["f"])
	if g.is_empty() or g["solved"] or not g["woken"]:
		return
	var at3 := _screen(spot(g["u"], rules.floor_y(g["f"], g["u"]) + ClimbPuzzleView.RIFT_HIGH + 14.0, 4.0))
	var near: bool = absf(float(h["u"]) - float(g["u"])) < ClimbPuzzles.REACH and h["state"] == "walk"
	match str(g["state"]):
		"spenta":
			_text("%d/%d" % [g["sparks"], g["need"]], at3 - Vector2(30, 0), Color(0.7, 0.9, 1.0), 60.0, HORIZONTAL_ALIGNMENT_CENTER, 9)
		"pronta":
			var label := ("Y  EVOCA" if main.use_pad else "E  EVOCA") if near else "FRATTURA"
			_text(label, at3 - Vector2(40, sin(rules.t * 6.0) * 2.0), Color(0.75, 0.95, 1.0), 80.0, HORIZONTAL_ALIGNMENT_CENTER, 9)
		"estrae":
			_text(ClimbPuzzles.item_name(puzzle_view.roll_name(g)), at3 - Vector2(90, 0), Color(1.0, 0.92, 0.55), 180.0, HORIZONTAL_ALIGNMENT_CENTER, 11)
		"usata":
			if g["kind"] in ["peso", "vento"] and h["state"] == "walk" and absf(float(h["u"]) - rules.puzzles.way_u(g)) < 12.0:
				var key := "SU" if main.use_pad else "W"
				var word := "SALI SULLA PEDANA" if g["kind"] == "peso" else "ENTRA NEL VENTO"
				var at4 := _screen(spot(rules.puzzles.way_u(g), float(h["y"]) + 28.0, 10.0))
				_text("%s  %s" % [key, word], at4 - Vector2(70, 0), Color(1.0, 0.95, 0.7), 140.0, HORIZONTAL_ALIGNMENT_CENTER, 9)


## quanto si e' saliti, da 0 a 1
func climbed() -> float:
	return clampf(float(rules.h["y"]) / float(rules.floors[rules.top]["y"]), 0.0, 1.0)
