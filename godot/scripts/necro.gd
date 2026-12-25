class_name Necro
extends RefCounted
## L'INCANTESIMO DEL LIBRO (STORIA.md, 11 dic): dalla svolta di fine Atto II i nemici abbattuti restano a terra per un
## poco; tenendo premuto INTERAGISCI accanto a loro si rialzano dalla parte di Kilgore. Ogni morto rialzato aumenta il
## debito (persist["debito"]) e viene annotato (persist["debito_morti"]): nell'Atto V ce lo si ritrovera' contro.

const REACH := 3.0          # celle: quanto vicino bisogna stare a un caduto
const RANGE := 6.5          # celle: quali caduti sentono le parole
const HOLD := 0.8           # secondi di tasto premuto: sono parole da leggere, non si dicono per sbaglio
const LIE := 15.0           # secondi che un caduto resta disponibile
const SERVE := 20.0         # secondi che un rialzato resta in piedi
const REST := 30.0          # secondi prima di poter rileggere le parole
const RATE := 1.4           # secondi fra i loro colpi: lenti e fragili, aiutano ma non vincono da soli
const RISE := 0.9           # secondi per rimettersi in piedi
const VIOLET := Color(0.62, 0.38, 1.0)
const SAID := "necro_detto"

static var fallen: Array = []        # {pos, area, scene, kind, scl, hp, t, node}
static var held := 0.0
static var rest := 0.0
static var _veil: StandardMaterial3D


## quanti ne rialza: cresce col livello (2, poi uno in piu' ogni 6 livelli, al massimo 5)
static func most(m) -> int:
	return clampi(1 + int(m.player.lv) / 6, 2, 5)


static func known(m) -> bool:
	return Story.flags(m).has(SvoltaCine.FLAG)


static func reset() -> void:
	for f: Dictionary in fallen:
		if is_instance_valid(f["node"]):
			(f["node"] as Node).queue_free()
	fallen.clear()
	held = 0.0
	rest = 0.0


## chi cade resta li' (niente scoppio): custodi e campioni no, quelli non obbediscono
static func on_enemy_died(m, e: Enemy) -> void:
	if not known(m) or e.is_boss or e.champ or m.side_road != null or not (m.skin is W3DSkin) or e.has_meta("assimilato") or e.has_meta("debito") or m.area == CastelMalora.AREA:      # a Castel Malora i caduti si rialzano da soli
		return
	var scene := Disegni.scena_nemico(str(e.kind))
	if scene == "":
		return
	var sk: W3DSkin = m.skin
	var holder := Node3D.new()
	holder.add_child(sk.disegno_figura(scene))
	sk.vp.add_child(holder)
	var at := e.position / 16.0
	holder.position = Vector3(at.x, sk._disegno_y(at.x, at.y) + 0.14, at.y)
	holder.scale = Vector3.ONE * e.scl * W3DSkin.DISEGNO_SCALA
	holder.rotation = Vector3(-PI * 0.5, randf() * TAU, 0.0)
	e.set_meta("resta", true)
	fallen.append({"pos": e.position, "area": m.area, "scene": scene, "kind": str(e.kind), "scl": e.scl, "t": 0.0, "node": holder})
	while fallen.size() > 14:
		_drop(0)
	if not Story.flags(m).has(SAID):
		Story.flags(m)[SAID] = true
		m.say("LE PAROLE DEL LIBRO PREMONO: TIENI %s ACCANTO A UN CADUTO" % _key(m))


## ogni fotogramma di gioco: i caduti invecchiano; "free" = nessun'altra cosa chiede il tasto
static func step(m, dt: float, free: bool) -> void:
	rest = maxf(0.0, rest - dt)
	for i in range(fallen.size() - 1, -1, -1):
		var f: Dictionary = fallen[i]
		f["t"] = float(f["t"]) + dt
		if float(f["t"]) >= LIE or f["area"] != m.area or not is_instance_valid(f["node"]):
			_drop(i)
		elif m.skin is W3DSkin:
			# la curvatura si misura dall'eroe: la quota del caduto va rifatta a ogni passo, o resta per aria
			var n3: Node3D = f["node"]
			var giu := maxf(float(f["t"]) - (LIE - 2.0), 0.0) * 0.18      # la terra se lo riprende
			n3.position.y = (m.skin as W3DSkin)._disegno_y(n3.position.x, n3.position.z) + 0.14 - giu
	var near := false
	for f: Dictionary in fallen:
		near = near or (f["pos"] as Vector2).distance_to(m.player.position) < REACH * 16.0
	if not (free and near and known(m)) or rest > 0.0:
		held = 0.0
		return
	if _risen(m).size() >= most(m) or not m.player.forced_w.is_empty() or m.player.disarmed:
		held = 0.0
		return
	m.prompt = "TIENI %s  RIALZA I CADUTI" % _key(m)
	if not Input.is_action_pressed("interact"):
		held = 0.0
		return
	if held == 0.0:
		m.snd("laser_charge")
	held += dt
	m.prompt2 = ".".repeat(1 + int(held / HOLD * 9.0))
	if randf() < dt * 30.0:
		for f: Dictionary in fallen:
			if (f["pos"] as Vector2).distance_to(m.player.position) < RANGE * 16.0:
				m.burst(f["pos"], VIOLET, 2, 20.0, 0.5)
	if held >= HOLD:
		held = 0.0
		raise_dead(m)


static func raise_dead(m) -> int:
	var list := fallen.filter(func(f): return (f["pos"] as Vector2).distance_to(m.player.position) < RANGE * 16.0)
	list.sort_custom(func(a, b): return (a["pos"] as Vector2).distance_to(m.player.position) < (b["pos"] as Vector2).distance_to(m.player.position))
	var room := most(m) - _risen(m).size()
	var n := 0
	for f: Dictionary in list:
		if n >= room:
			break
		var a := Ally.new()
		a.figura = str(f["scene"])
		a.setup(m)
		a.max_hp = 18.0 + 2.0 * m.player.lv
		a.hp = a.max_hp
		a.dmg = 2.0 + m.player.bd() * 0.3
		a.rate = RATE
		a.speed = 56.0
		a.scl = float(f["scl"])
		a.ttl = SERVE
		a.cd = RISE
		a.position = f["pos"]
		a.set_meta("risorto", true)
		a.set_meta("sorge", Time.get_ticks_msec())
		m.ents.add_child(a)
		m.allies.append(a)
		_ring(m, f["pos"])
		m.burst(f["pos"], VIOLET, 20, 55.0, 0.7)
		var debts: Array = m.persist.get("debito_morti", [])
		debts.append(f["kind"])
		if debts.size() > 80:
			debts.pop_front()
		m.persist["debito_morti"] = debts
		_drop(fallen.find(f))
		n += 1
	if n == 0:
		return 0
	rest = REST
	var risen := _risen(m)
	for i in risen.size():
		risen[i].idx = i
		risen[i].count = risen.size()
	var first := int(m.persist.get("debito", 0)) == 0
	m.persist["debito"] = int(m.persist.get("debito", 0)) + n
	m.say("SI RIALZANO. QUALCUNO, DA QUALCHE PARTE, LO STA SEGNANDO" if first else "IL DEBITO CRESCE")
	m.snd("roar")
	m.shake(4.0)
	m.save_game()
	return n


## il velo viola di chi e' tornato
static func veil(model: Node) -> void:
	if _veil == null:
		_veil = StandardMaterial3D.new()
		_veil.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_veil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_veil.albedo_color = Color(VIOLET.r, VIOLET.g, VIOLET.b, 0.32)
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mi.material_overlay = _veil


## il cerchio che resta sotto i piedi: a colpo d'occhio si sa chi sta dalla nostra parte. Sta nel modello (sparisce con
## lui) ma non ne segue giri e scale; la quota del suolo la mette lo shader
static func mark(model: Node3D) -> Node3D:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.5
	torus.outer_radius = 0.66
	torus.rings = 28
	torus.ring_segments = 4
	var mat := W3DFx.glow_mat().duplicate() as ShaderMaterial
	mat.set_shader_parameter("tint", VIOLET)
	mat.set_shader_parameter("fade", 0.55)
	var ring := MeshInstance3D.new()
	ring.mesh = torus
	ring.material_override = mat
	ring.extra_cull_margin = 40.0
	ring.top_level = true
	model.add_child(ring)
	ring.scale = Vector3(1.0, 0.2, 1.0)
	return ring


static func _risen(m) -> Array:
	return m.allies.filter(func(a): return is_instance_valid(a) and a.has_meta("risorto") and not a.is_queued_for_deletion())


static func _key(m) -> String:
	return Keybinds.pad_text("interact") if m.use_pad else Keybinds.key_text("interact")


static func _drop(i: int) -> void:
	if i < 0 or i >= fallen.size():
		return
	if is_instance_valid(fallen[i]["node"]):
		(fallen[i]["node"] as Node).queue_free()
	fallen.remove_at(i)


## un cerchio viola che si allarga sotto chi si rialza, con la sua luce
static func _ring(m, at: Vector2) -> void:
	var sk: W3DSkin = m.skin
	var torus := TorusMesh.new()
	torus.inner_radius = 0.82
	torus.outer_radius = 1.0
	torus.rings = 40
	torus.ring_segments = 4
	var mat := W3DFx.glow_mat().duplicate() as ShaderMaterial
	mat.set_shader_parameter("tint", VIOLET)
	var ring := MeshInstance3D.new()
	ring.mesh = torus
	ring.material_override = mat
	ring.extra_cull_margin = 40.0
	ring.position = Vector3(at.x / 16.0, 0.12, at.y / 16.0)
	ring.scale = Vector3(0.2, 0.2, 0.2)
	sk.vp.add_child(ring)
	var light := OmniLight3D.new()
	light.light_color = VIOLET
	light.omni_range = 6.0
	light.light_energy = 3.0
	light.position = Vector3(at.x / 16.0, sk._disegno_y(at.x / 16.0, at.y / 16.0) + 1.2, at.y / 16.0)
	sk.vp.add_child(light)
	var t := ring.create_tween().set_parallel()
	t.tween_property(ring, "scale", Vector3(1.7, 0.2, 1.7), RISE)
	t.tween_method(func(v: float): mat.set_shader_parameter("fade", v), 1.0, 0.0, RISE)
	t.tween_property(light, "light_energy", 0.0, RISE * 1.4)
	t.chain().tween_interval(RISE * 0.5)
	t.chain().tween_callback(func():
		ring.queue_free()
		light.queue_free())
