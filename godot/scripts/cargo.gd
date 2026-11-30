class_name Cargo
extends RefCounted
## LA FUGA COL CARICO (tappa "carico" di atti.json): il cuore del motore e' pesante. Preso nelle fonderie, va portato al
## ponte. Mentre lo si ha sulle spalle si cammina piano e non si puo' attaccare, lanciare magie o schivare: per
## combattere bisogna POSARLO (basta provare ad attaccare o a schivare), e per riprenderlo andarci sopra e INTERAGIRE.
## I custodi delle fonderie inseguono a ondate. Si salva in persist "carico": {"stato": "spalle"|"terra", "pos": [x, y]}.

const KEY := "carico"
const SLOW := 0.56              # quanto si va piano col peso addosso
const WAVE_EVERY := 8.5         # secondi fra un'ondata di inseguitori e la successiva
const MAX_FOES := 6
const GRAB := 1.7               # celle: da quanto vicino si riprende
const DELIVER := 3.6            # celle dal punto di consegna
const JUMP := 6.0               # uno spostamento di colpo cosi' (rinascita, viaggio, interni): il cuore resta indietro
const BLOCKED := ["attack", "heavy", "dash", "spell1", "spell2", "summon"]

static var node: Node3D
static var core: MeshInstance3D
static var beacon: Node3D
static var wave_t := 3.0
static var last_pos := Vector2.INF
static var regrab_t := 0.0          # appena posato non lo si riprende per sbaglio
static var clock := 0.0
static var told_near := false


static func data(m) -> Dictionary:
	return m.persist.get(KEY, {})


## il cuore e' sulle spalle in questo momento?
static func holding(m) -> bool:
	if not m.persist.has(KEY) or str(data(m).get("stato", "")) != "spalle" or m.area != "world":
		return false
	return str(Campaign.step(m).get("tipo", "")) == "carico"


## un comando proibito col peso addosso: lo si posa (e quel colpo non parte)
static func refuses(m, action: String) -> bool:
	if not BLOCKED.has(action) or not holding(m):
		return false
	drop(m)
	return true


static func drop(m) -> void:
	if str(data(m).get("stato", "")) != "spalle":
		return
	_set_on_ground(m, m.player.position)
	regrab_t = 0.8
	m.snd("slam")
	m.shake(3.0)
	m.say("HAI POSATO IL CUORE: ADESSO PUOI COMBATTERE. PER RIPRENDERLO VACCI SOPRA E INTERAGISCI")


static func _set_on_ground(m, at: Vector2) -> void:
	m.persist[KEY] = {"stato": "terra", "pos": [at.x, at.y]}


static func pick_up(m) -> void:
	var first: bool = not m.persist.has(KEY)
	m.persist[KEY] = {"stato": "spalle", "pos": [m.player.position.x, m.player.position.y]}
	last_pos = m.player.position
	m.player.dash_t = 0.0
	m.player.heavy_t = 0.0
	m.player.atk_t = 0.0
	m.snd("level")
	m.shake(3.0)
	if first:
		wave_t = 2.5
		m.say("IL CUORE E' SULLE SPALLE: PORTALO AL PONTE. NON PUOI ATTACCARE NE' SCHIVARE (PROVACI E LO POSI)")
		m.save_game()
	else:
		m.say("IL CUORE E' DI NUOVO SULLE SPALLE")


static func ground_pos(m) -> Vector2:
	var p: Array = data(m).get("pos", [0, 0])
	return Vector2(float(p[0]), float(p[1]))


## dove va consegnato: sulla via del cancello, appena passato il ponte dalla parte delle fonderie
static func goal_cell(m, s: Dictionary) -> Vector2i:
	var gid := str(s.get("consegna", "g_forge"))
	if m.gate_cell.has(gid):
		var gate: Vector2i = m.gate_cell[gid]
		for gd: Dictionary in m.GATE_DEF:
			if str(gd["id"]) != gid or not m.road_paths.has(int(gd["road"])):
				continue
			for c: Vector2i in m.road_paths[int(gd["road"])]:
				# solo dati che non cambiano caricando il terreno: il punto deve restare sempre lo stesso
				if c.x >= gate.x + 6 and m.bridge[m.idx(c)] == 0:
					return c
	return m.SEEDS[int(s["luogo"]["bioma"])]


static func goal_pos(m, s: Dictionary) -> Vector2:
	return m.cell_pos(goal_cell(m, s))


## dove indica la freccia
static func target(m, s: Dictionary) -> Variant:
	match str(data(m).get("stato", "")):
		"spalle":
			return goal_pos(m, s)
		"terra":
			return ground_pos(m)
	return Campaign.site_pos(m, s)


static func text(m, s: Dictionary) -> String:
	match str(data(m).get("stato", "")):
		"spalle":
			return "PORTA IL CUORE AL PONTE (ATTACCA O SCHIVA PER POSARLO)"
		"terra":
			return "RIPRENDI IL CUORE: VACCI SOPRA E PREMI INTERAGISCI"
	return str(s["txt"])


# ------------------------------------------------------------------ la tappa
static func update(m, s: Dictionary, dt: float) -> void:
	clock += dt
	if not m.persist.has(KEY):      # prima si liberano le fonderie, come per le altre mete
		Campaign._meta(m, s)
		return
	regrab_t -= dt
	var state := str(data(m).get("stato", ""))
	if state == "spalle":
		if last_pos != Vector2.INF and last_pos.distance_to(m.player.position) > JUMP * 16.0:
			_set_on_ground(m, last_pos)      # caduto, tornato a un falo' o entrato in un posto: il cuore resta dov'era
			m.say("IL CUORE E' RIMASTO DOVE L'HAI LASCIATO")
			state = "terra"
		else:
			last_pos = m.player.position
			m.persist[KEY]["pos"] = [last_pos.x, last_pos.y]
			m.player.dash_t = 0.0
			if m.player.position.distance_to(goal_pos(m, s)) <= DELIVER * 16.0:
				deliver(m)
				return
	if state == "terra":
		var far: float = m.player.position.distance_to(ground_pos(m)) / 16.0
		if far <= GRAB and regrab_t <= 0.0:
			if not told_near:
				told_near = true
				m.say("PREMI INTERAGISCI PER RIPRENDERE IL CUORE")
			if Input.is_action_just_pressed("interact"):
				pick_up(m)
		elif far > GRAB + 1.0:
			told_near = false
	_chasers(m, s, dt)


## i custodi delle fonderie inseguono: ondate piccole che arrivano da dietro e di lato
static func _chasers(m, s: Dictionary, dt: float) -> void:
	for i in range(Campaign.foes.size() - 1, -1, -1):
		var e = Campaign.foes[i]
		if not is_instance_valid(e) or not m.enemies.has(e) or (not e.dying and e.position.distance_to(m.player.position) > 30.0 * 16.0):
			if is_instance_valid(e) and m.enemies.has(e) and not e.dying:
				m.enemies.erase(e)
				e.queue_free()
			Campaign.foes.remove_at(i)
	wave_t -= dt
	if wave_t > 0.0 or Campaign.foes.size() >= MAX_FOES:
		return
	wave_t = WAVE_EVERY
	var info: Dictionary = m.event_pool(Vector2i((m.player.position / 16.0).floor()))
	var pool: Array = info["pool"]
	var back: Vector2 = (m.player.position - goal_pos(m, s)).normalized()
	var many := mini(2 + (randi() % 2), MAX_FOES - Campaign.foes.size())
	for k in many:
		var way := back.rotated(randf_range(-1.35, 1.35))
		var c: Vector2i = m.free_near(Vector2i((m.player.position / 16.0 + way * randf_range(9.0, 12.0)).floor()))
		var e2: Enemy = m.spawn_enemy(str(pool[randi() % pool.size()]), m.cell_pos(c), float(info["mult"]), false, info["tint"])
		e2.set_meta("tappa", true)
		e2.awake = true
		Campaign.foes.append(e2)
	m.snd("roar")


static func deliver(m) -> void:
	clear(m)
	m.persist.erase(KEY)
	Campaign.complete(m)


## toglie il cuore dalla scena (consegnato, o la tappa e' cambiata)
static func clear(_m) -> void:
	if node != null and is_instance_valid(node):
		node.queue_free()
	node = null
	core = null
	beacon = null
	last_pos = Vector2.INF
	wave_t = 3.0
	told_near = false


# ------------------------------------------------------------------ il cuore nel mondo
static func _build(sk) -> void:
	node = Node3D.new()
	node.name = "CuoreDelMotore"
	sk.vp.add_child(node)
	var b := W3DBuilder.new()
	var iron := Color(0.3, 0.31, 0.36)
	var dark := Color(0.14, 0.14, 0.17)
	var steel := Color(0.62, 0.65, 0.72)
	var rust := Color(0.45, 0.24, 0.13)
	b.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0)), Vector3(1.15, 0.62, 0.8), iron, 0.05, 0)
	b.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.36, 0)), Vector3(0.95, 0.16, 0.66), dark, 0.04, 0)
	for i in 4:      # le teste dei cilindri
		var x := -0.42 + i * 0.28
		b.cyl(Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(x, 0.3, -0.1)), 0.13, 0.12, 0.3, 8, steel, 0.04)
		b.cyl(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.02, 0.38)), 0.07, 0.07, 0.26, 6, rust, 0.05)
	b.cyl(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(-0.68, 0.02, 0.6)), 0.09, 0.09, 1.3, 8, rust, 0.05)
	for side: float in [-1.0, 1.0]:
		b.cyl(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(side * 0.62 - 0.07, -0.05, 0)), 0.3, 0.3, 0.14, 12, dark, 0.04)
		b.cyl(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(side * 0.72 - 0.05, -0.05, 0)), 0.1, 0.1, 0.1, 8, steel, 0.04)
	var mat0 := sk.mat_prop.duplicate() as ShaderMaterial
	mat0.set_shader_parameter("ground_follow", 0.0)
	mat0.set_shader_parameter("floor_min", 0.7)
	mat0.set_shader_parameter("side_cut_exempt", 1.0)
	node.set_meta("mat", mat0)
	var mi := MeshInstance3D.new()
	mi.mesh = b.mesh()
	mi.material_override = mat0
	node.add_child(mi)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.35, 0.12)
	core = MeshInstance3D.new()
	var ball := BoxMesh.new()
	ball.size = Vector3(0.34, 0.3, 0.1)
	core.mesh = ball
	core.material_override = glow
	core.position = Vector3(0, -0.02, 0.43)
	node.add_child(core)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.4, 0.18)
	light.light_energy = 1.1
	light.omni_range = 4.5
	light.position = Vector3(0, 0.3, 0.7)
	node.add_child(light)


## ogni fotogramma: il cuore segue le spalle di Kilgore o sta posato a terra
static func place(m, dt: float) -> void:
	var s := Campaign.step(m)
	var shown: bool = str(s.get("tipo", "")) == "carico" and m.persist.has(KEY) and m.area == "world" and m.ufo == null and not m.side_scroll_active
	if not shown or not m.skin is W3DSkin or not (m.skin as W3DSkin).world_on:
		if node != null and is_instance_valid(node):
			node.visible = false
		return
	var sk: W3DSkin = m.skin
	if node == null or not is_instance_valid(node):
		_build(sk)
	var mat0 := node.get_meta("mat") as ShaderMaterial
	for key0: String in ["curve", "fade_a", "fade_b", "boost", "sat_k", "patt"]:
		var value: Variant = sk.mat_prop.get_shader_parameter(key0)
		if value != null:
			mat0.set_shader_parameter(key0, value)
	node.visible = true
	var carried := str(data(m).get("stato", "")) == "spalle"
	var at: Vector2 = (m.player.position if carried else ground_pos(m)) / 16.0
	var face: Vector2 = m.player.face if carried and m.player.face != Vector2.ZERO else Vector2.DOWN
	var beat := 1.0 + 0.16 * pow(absf(sin(Time.get_ticks_msec() * 0.0042)), 6.0)
	core.scale = Vector3.ONE * beat
	if carried:
		var back := at - face.normalized() * 0.55
		var step_bob := absf(sin(Time.get_ticks_msec() * 0.007)) * 0.09
		var want := Vector3(back.x, sk.elev_at(at.x, at.y) + 2.15 + step_bob, back.y)
		node.position = want
		node.scale = Vector3.ONE * 1.0
		node.rotation = Vector3(0.0, atan2(-face.x, -face.y), 0.05 * sin(Time.get_ticks_msec() * 0.007))
	else:
		node.position = Vector3(at.x, sk.elev_at(at.x, at.y) + 0.45, at.y)
		node.scale = Vector3.ONE
		node.rotation = Vector3(0.0, 0.5, 0.03 * (beat - 1.0) * 6.0)
