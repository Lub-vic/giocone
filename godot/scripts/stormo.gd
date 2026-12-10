class_name Stormo
extends RefCounted
## LO STORMO a meta' della Via della Cenere: una bolla del Cronotone sospesa in cielo (9 dic, mockup approvato:
## tools/mockup_bolla.html). Kilgore corre e salta come sempre; mouse o levetta destra muovono la bolla, che ingoia le
## creature e cresce. Se non ne prende si consuma e le risputa; quelle troppo grosse la mordono; lo stormo attacca,
## sempre con un preavviso. Dalla bolla sbucano oggetti che cadono con la loro fisica: schiacciano, fanno male, restano,
## e ci si salta sopra come su trampolini. Presi tutti, la bolla implode e scoppia: restano solo gli oggetti.
## Si gioca UNA volta sola. Cadendo si riparte con meta' di quello che la bolla aveva preso.
## Unita': celle lungo la via (x) e altezza dal suolo (h).

const HALF := 12.0                  # mezza larghezza dell'arena
const AT := 0.42                    # dove sta, come parte della Via

const R_MIN := 0.75
const STARVE := 3.2                 # secondi senza prendere nulla prima di consumarsi
const KINDS := {
	"occhio": {"r": 0.45, "need": 0.0, "food": 0.065, "speed": 1.7, "scale": 0.75},
	"bat": {"r": 0.4, "need": 0.0, "food": 0.05, "speed": 3.0, "scale": 0.65, "dive": 0.09},
	"occhio_grosso": {"r": 0.7, "need": 1.4, "food": 0.17, "speed": 1.3, "scale": 0.8},
	"harpy": {"r": 0.85, "need": 2.05, "food": 0.3, "speed": 2.3, "scale": 1.15, "dive": 0.15},
	"teschio": {"r": 1.5, "need": 2.8, "food": 1.3, "speed": 1.45, "scale": 2.1, "dive": 0.2},
}
## ondate mescolate: quante di ogni specie
const SWARM := [
	{"occhio": 24, "bat": 8},
	{"occhio": 18, "bat": 10, "occhio_grosso": 6},
	{"occhio": 16, "bat": 10, "occhio_grosso": 8, "harpy": 3},
	{"occhio": 14, "bat": 8, "occhio_grosso": 4, "harpy": 4},
]
## i grossi che piombano quando la bolla e' ancora piccola: finche' non li puo' ingoiare danno la caccia
## [al posto di quale creatura della fila, chi]
const EARLY := [[5, "occhio_grosso"], [14, "occhio_grosso"], [24, "harpy"]]
const HUNT_EVERY := 3.8
const MAX_ALIVE := 18
const SHOWN_INSIDE := 24            # figure disegnate dentro la bolla: le altre contano soltanto
const TEAR_DMG := 0.08              # parti della vita massima
const THING_DMG := 0.15
const MAX_TEARS := 6                # lacrime in aria insieme, non di piu'
const TEAR_SPEED := 5.5
const DIVE_SPEED := 10.0

const G := 20.0                     # la gravita' degli oggetti
const HERO_HALF := 0.35
const THING_SCALE := 0.8
## poligoni gia' in scala, col centro nell'origine
const THINGS := {
	"auto": {"mass": 3.2, "bounce": 0.22, "col": Color(1.0, 0.85, 0.55), "mid": 0.8, "pts": [[-1.65, -0.64], [1.65, -0.64], [1.65, 0.12], [0.56, 0.64], [-0.96, 0.64], [-1.65, 0.2]]},
	"distributori": {"mass": 2.2, "bounce": 0.18, "col": Color(1.0, 0.4, 0.45), "mid": 1.22, "pts": [[-1.04, -0.98], [1.04, -0.98], [1.04, 0.98], [-1.04, 0.98]]},
	"cabina": {"mass": 1.2, "bounce": 0.28, "col": Color(1.0, 0.92, 0.65), "mid": 1.38, "pts": [[-0.46, -1.1], [0.46, -1.1], [0.46, 1.1], [-0.46, 1.1]]},
	"televisore": {"mass": 0.7, "bounce": 0.35, "col": Color(0.5, 0.85, 0.9), "mid": 0.0, "pts": [[-0.6, -0.45], [0.6, -0.45], [0.6, 0.45], [-0.6, 0.45]]},
}
const SPOTS := 24                   # luci del velo di buio (come nello shader)

var play: SidePlay
var center := 0.0
var state := ""                     # "", "play", "collapse", "burst", "done"
var t := 0.0
var state_t := 0.0

var bubble := Vector2.ZERO          # x, h
var bubble_v := Vector2.ZERO
var area := R_MIN * R_MIN
var radius := R_MIN
var pulse := 0.0
var aim := Vector2.ZERO
var use_mouse := false
var fed := 0.0
var eaten := 0
var kept := 0                       # quanto la bolla conserva dopo una caduta
var queue: Array = []
var foes: Array = []
var held: Array = []
var tears: Array = []
var things: Array = []
var bag: Array = []
var next_thing := 7
var spawn_t := 0.0
var attack_t := 3.0
var hurt_t := 0.0
var skull_out := false
var gloom := 0.0                    # quanto e' calato il buio

var flashes: Array = []             # luci brevi: {at, r, col, life, max}
var rings: Array = []
var globe: Node3D = null
var globe_mats: Array = []
var hands: Array = []
var threads: MeshInstance3D = null
var veil: MeshInstance3D = null
var veil_mat: ShaderMaterial = null
var lamp: OmniLight3D = null
var glow: OmniLight3D = null        # Kilgore non deve perdersi nel buio
var tear_mesh: SphereMesh = null


func setup(p: SidePlay) -> void:
	play = p
	# il tratto piu' piano e dritto li' attorno
	var want := p.start_x + (p.length - p.start_x) * AT
	var best := 1e9
	for i in range(-40, 41, 4):
		var at := want + i
		var low := 1e9
		var high := -1e9
		for k in range(-6, 7):
			var g := p.ground_at(at + k * 2.0)
			low = minf(low, g)
			high = maxf(high, g)
		var turn := absf(p.road.heading((at - HALF) * Game.TS).angle_to(p.road.heading((at + HALF) * Game.TS)))
		var score := high - low + turn * 2.0
		if score < best:
			best = score
			center = at
	bubble = Vector2(center, 5.5)
	aim = bubble


func start_x() -> float:
	return center - 5.0


func active() -> bool:
	return state != "" and state != "done"


## finche' si combatte si resta nell'arena, camera compresa
func penned() -> bool:
	return active()


## l'arena e' sgombra da ostacoli, urne e incontri
func clear_ground() -> void:
	for b: Dictionary in play.blocks.duplicate():
		if absf((float(b["a"]) + float(b["b"])) * 0.5 - center) < HALF + 3.0:
			play._free(b["node"])
			play.blocks.erase(b)
	for u: Dictionary in play.urns.duplicate():
		if absf(float(u["x"]) - center) < HALF + 3.0:
			play._free(u["node"])
			play.urns.erase(u)
	play.meetings = play.meetings.filter(func(m): return absf(float(m["x"]) - center) > HALF + 6.0)


func _begin() -> void:
	state = "play"
	state_t = 0.0
	play.checkpoint = start_x() - 1.0
	queue = []
	for wave: Dictionary in SWARM:
		var mix: Array = []
		for kind: String in wave:
			for i in int(wave[kind]):
				mix.insert(play.rng.randi_range(0, mix.size()), kind)
		queue.append_array(mix)
	for row: Array in EARLY:
		queue.insert(int(row[0]), row[1])
	# dopo una caduta la bolla ha ancora meta' di quel che aveva
	eaten = 0
	area = R_MIN * R_MIN
	for i in mini(kept, queue.size() - 1):
		var kind: String = queue.pop_front()
		area += float(KINDS[kind]["food"])
		eaten += 1
		_hold(kind)
	radius = sqrt(area)
	fed = 0.0
	spawn_t = 0.4
	attack_t = 3.0
	next_thing = 7
	skull_out = false
	bubble_v = Vector2.ZERO
	aim = bubble
	use_mouse = false
	play.main.snd("roar")


## si ricade al falo': tutto sparisce, e la bolla ricordera' meta' del pasto
func reset() -> void:
	if not active():
		return
	kept = int(eaten * 0.5)
	state = ""
	_clear_creatures()
	for o: Dictionary in things:
		_drop(o["node"])
	things.clear()
	flashes.clear()
	rings.clear()
	bubble = Vector2(center, 5.5)
	radius = R_MIN


func shutdown() -> void:
	_clear_creatures()
	for n in [globe, glow, threads, veil]:
		_drop(n)
	glow = null
	globe = null
	threads = null
	veil = null


func _drop(n) -> void:
	if n != null and is_instance_valid(n):
		play._free(n)


func _clear_creatures() -> void:
	for list: Array in [foes, held, tears]:
		for f: Dictionary in list:
			_drop(f["node"])
		list.clear()


func _p() -> Player:
	return play.main.player


func _way() -> Vector3:
	var w := play.road.heading(center * Game.TS)
	return Vector3(w.x, 0.0, w.y)


func _toward() -> Vector3:
	var w := play.road.toward()
	return Vector3(w.x, 0.0, w.y)


func _pos(at: Vector2, aside := 0.0) -> Vector3:
	return play.node_pos(at.x, at.y) + _toward() * aside


# ------------------------------------------------------------------ il passo
func step(dt: float) -> void:
	t += dt
	var near := absf(play.x - center) < SidePlay.SIGHT + HALF
	if near and state != "done":
		play.main.dry_until = Time.get_ticks_msec() + 400      # sotto la pioggia la bolla non si legge
	if state == "done":
		gloom = move_toward(gloom, 0.0, dt * 0.6)
		_step_things(dt)
		_step_hero()
		_show(dt, near)
		return
	if not near and state == "":
		if globe != null:
			_show(dt, false)
		return
	if globe == null:
		_build_looks()
	state_t += dt
	pulse *= exp(-dt * 6.0)
	hurt_t -= dt
	match state:
		"":
			# la bolla aspetta, sospesa: si vede da lontano
			bubble = Vector2(center + sin(t * 0.5) * 1.2, 5.5 + sin(t * 0.9) * 0.5)
			radius = R_MIN + 0.1 * sin(t * 2.0)
			gloom = move_toward(gloom, clampf(1.0 - (center - play.x - 5.0) / 18.0, 0.0, 0.7), dt)
			if not play.quiet and play.x >= start_x() and play.x < start_x() + 4.0:
				_begin()
		"play":
			gloom = move_toward(gloom, 1.0, dt)
			_fight(dt)
		"collapse":
			radius = maxf(0.1, radius - dt * radius * 2.6)
			play.shake = maxf(play.shake, 0.2 * state_t)
			if state_t > 1.7:
				_burst()
		"burst":
			if state_t > 2.6:
				_finish()
	if play.over != "":
		return
	_step_things(dt)
	_step_hero()
	if play.over != "":
		return
	_step_held(dt)
	_show(dt, true)


func _fight(dt: float) -> void:
	_steer(dt)
	# il digiuno la consuma, e perdendo corpo risputa chi aveva preso
	fed += dt
	if fed > STARVE and radius > R_MIN + 0.02:
		area = maxf(R_MIN * R_MIN, area - 0.17 * dt)
		if not held.is_empty() and fed > STARVE + 1.0:
			fed = STARVE + 0.3
			_spit()
	radius += (sqrt(area) - radius) * minf(1.0, dt * 8.0)

	spawn_t -= dt
	if spawn_t <= 0.0 and not queue.is_empty() and foes.size() < MAX_ALIVE:
		_spawn(queue.pop_front())
		spawn_t = 0.15 if foes.size() < 8 else 0.45
	if queue.is_empty() and not skull_out and foes.is_empty():
		skull_out = true
		_spawn("teschio")
		play.shake = 0.6
		play.main.snd("roar")
	# il teschio chiede una bolla grossa: se si e' consumata, arrivano altri occhi a nutrirla
	if skull_out and radius < float(KINDS["teschio"]["need"]) and queue.is_empty() and foes.size() < 6:
		queue.append_array(["occhio", "occhio", "occhio_grosso"])

	_attacks(dt)
	for f: Dictionary in foes.duplicate():
		if play.over != "":
			return
		if foes.has(f):
			_drive(f, dt)
	if play.over == "" and skull_out and foes.is_empty() and queue.is_empty():
		state = "collapse"
		state_t = 0.0
		for k: Dictionary in tears:
			_drop(k["node"])
		tears.clear()
		play.main.snd("roar")


## mouse o levetta destra: la bolla segue, piu' pesante quando e' grossa
func _steer(dt: float) -> void:
	if play.use_auto:
		aim = play.auto_bubble
	else:
		var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
		if stick.length() > 0.2:
			use_mouse = false
			aim += Vector2(stick.x, -stick.y) * 13.0 * dt
		elif Input.get_last_mouse_velocity().length() > 20.0 or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			use_mouse = true
		if use_mouse:
			aim = _mouse_point()
	aim = Vector2(clampf(aim.x, center - HALF, center + HALF), clampf(aim.y, 1.2, 9.0))
	var step_t := minf(dt, 0.03)
	var stiff := maxf(30.0, 90.0 - radius * 19.0)
	bubble_v += ((aim - bubble) * stiff - bubble_v * 13.0) * step_t
	bubble += bubble_v * step_t


## il punto sotto il mouse sul piano verticale della via
func _mouse_point() -> Vector2:
	var vp: Viewport = play.main.get_viewport()
	var px := vp.get_mouse_position() / vp.get_visible_rect().size * Vector2(play.sk.vp.size)
	var cam: Camera3D = play.sk.cam
	var from := cam.project_ray_origin(px)
	var dir := cam.project_ray_normal(px)
	var n := _toward()
	var base := play.node_pos(center, 0.0)
	var den := dir.dot(n)
	if absf(den) < 0.001:
		return aim
	var hit := from + dir * ((base - from).dot(n) / den)
	var at := center + (hit - base).dot(_way())
	return Vector2(at, hit.y - play.ground_at(at))


# ------------------------------------------------------------------ le creature
func _figure(kind: String, size: float) -> SideRigs.Rig:
	var node := SideRigs.make(play.sk, play._look_of(kind))
	play.nodes.append(node)
	node.scale = Vector3.ONE * size
	return node


## mette la figura col suo centro in "at", di tre quarti verso chi gioca
func _pose(f: Dictionary, at: Vector2, size: float, roll: float, aside := 0.0) -> void:
	var node: SideRigs.Rig = f["node"]
	var spec: Dictionary = SidePlay.FOES[f["kind"]]
	var mid := (float(spec["low"]) + float(spec["high"])) * 0.5
	var face := signf(play.x - at.x) if absf(play.x - at.x) > 0.3 else 1.0
	var look := (play.road.toward() + play.road.heading(at.x * Game.TS) * face * 0.45).normalized()
	var turn := Basis(_toward(), roll) * Basis(Vector3.UP, atan2(-look.x, -look.y))
	node.drive({"x": at.x, "t": f["life"], "face": face, "state": "idle"})
	var scaled := turn * Basis.from_scale(Vector3.ONE * size)
	node.transform = Transform3D(scaled, _pos(at, aside) - scaled * Vector3(0.0, mid, 0.0))


func _spawn(kind: String) -> Dictionary:
	var rng := play.rng
	var side := rng.randf()
	var at := Vector2(center - HALF - 2.0, rng.randf_range(3.0, 8.0))
	if side > 0.8:
		at = Vector2(center + rng.randf_range(-HALF, HALF), 12.5)
	elif side > 0.4:
		at.x = center + HALF + 2.0
	var f := {"kind": kind, "at": at, "v": Vector2.ZERO, "turn": 0.0, "to": at, "wait": 0.0, "warn": 0.0, "dive": 0.0, "rage": 1.5,
			"life": rng.randf() * 7.0, "node": _figure(kind, float(KINDS[kind]["scale"]))}
	_pose(f, at, float(KINDS[kind]["scale"]), 0.0)
	foes.append(f)
	return f


func _drive(f: Dictionary, dt: float) -> void:
	var rng := play.rng
	var spec: Dictionary = KINDS[f["kind"]]
	var at: Vector2 = f["at"]
	var v: Vector2 = f["v"]
	f["life"] = float(f["life"]) + dt
	f["wait"] = float(f["wait"]) - dt
	f["turn"] = float(f["turn"]) - dt
	if float(f["turn"]) <= 0.0:
		f["turn"] = rng.randf_range(1.2, 3.0)
		f["to"] = Vector2(center + rng.randf_range(-HALF + 1.5, HALF - 1.5), rng.randf_range(2.6, 8.8))
		# il televisore acceso li attira
		var tv := _resting("televisore")
		if not tv.is_empty() and rng.randf() < 0.5:
			f["to"] = (tv["at"] as Vector2) + Vector2(rng.randf_range(-1.6, 1.6), rng.randf_range(0.8, 2.4))
	var d := maxf(0.01, at.distance_to(bubble))
	var dir := (bubble - at) / d
	var small := radius >= float(spec["need"])
	var jitter := Vector2.ZERO
	if float(f["warn"]) > 0.0:
		# il preavviso: si ferma, trema e si accende di rosso
		f["warn"] = float(f["warn"]) - dt
		v *= maxf(0.0, 1.0 - dt * 6.0)
		jitter = Vector2(rng.randf_range(-0.07, 0.07), 0.0)
		if float(f["warn"]) <= 0.0:
			f["warn"] = 0.0
			v = _strike(f, v)
	elif float(f["dive"]) > 0.0:
		f["dive"] = maxf(0.0, float(f["dive"]) - dt)
		if at.distance_to(Vector2(play.x, play.h + 1.0)) < float(spec["r"]) * 0.7 + 0.45:
			_hurt(float(spec["dive"]), signf(v.x))
			f["dive"] = 0.0
			f["turn"] = 0.0
			v.y = 4.5
			if play.over != "":
				return
		if at.y < float(spec["r"]):
			at.y = float(spec["r"])
			v.y = 4.5
			f["dive"] = 0.0
	elif float(f["wait"]) <= 0.0:
		var want: Vector2 = ((f["to"] as Vector2) - at).normalized() * float(spec["speed"])
		want.y += sin(t * 4.0 + float(f["life"])) * 0.7
		v += (want - v) * minf(1.0, dt * 2.0)
	# il risucchio: tira da lontano, tanto piu' forte quanto piu' si e' vicini; chi attacca non si lascia prendere
	var angry := float(f["warn"]) > 0.0 or float(f["dive"]) > 0.0
	var reach := radius * 1.5 + 1.45
	if small and d < reach and float(f["wait"]) <= 0.0 and not angry:
		var pull := pow(1.0 - d / reach, 0.6) * 47.0
		v += (dir + Vector2(-dir.y, dir.x) * 0.35) * pull * dt
	at += v * dt
	if float(f["wait"]) > 0.0 and at.y < float(spec["r"]):
		at.y = float(spec["r"])
		v = Vector2(v.x * 0.9, 0.0)
	f["at"] = at
	f["v"] = v
	_pose(f, at + jitter, float(spec["scale"]), 0.0)
	if small and d < radius + float(spec["r"]) * 0.25 and float(f["wait"]) <= 0.4:
		_swallow(f)
	elif not small and d < radius + float(spec["r"]) * 0.8 and float(f["wait"]) <= 0.0:
		# troppo grosso: ci rimbalza sopra e ne strappa un morso
		f["v"] = -dir * 7.5
		f["wait"] = 0.9
		play.shake = maxf(play.shake, 0.4)
		play.main.snd("slam")
		_flash(at.lerp(bubble, 0.4), 3.0, Color(0.7, 0.4, 1.0), 0.3)
		_spit()
		_spit()


func _hold(kind: String, from := Vector2.ZERO) -> void:
	var a := play.rng.randf() * TAU
	var far := play.rng.randf_range(0.2, 0.8)
	if from != Vector2.ZERO:
		a = from.angle()
		far = clampf(from.length() / maxf(radius, 0.1), 0.2, 0.85)
	held.append({"kind": kind, "a": a, "d": far, "spin": play.rng.randf_range(1.4, 3.2) * (1.0 if play.rng.randf() < 0.5 else -1.0),
			"age": 0.0, "life": play.rng.randf() * 7.0, "bone": false, "node": null})


func _swallow(f: Dictionary) -> void:
	var spec: Dictionary = KINDS[f["kind"]]
	var at: Vector2 = f["at"]
	foes.erase(f)
	_drop(f["node"])
	_hold(f["kind"], at - bubble)
	area += float(spec["food"])
	pulse = 1.0
	fed = 0.0
	eaten += 1
	play.main.snd("hit")
	play.burst(at.x, at.y, Color(0.55, 0.65, 0.9, 0.2), 6, 0.4, 0.1)
	_flash(at, 2.0 + float(spec["r"]), Color(0.55, 0.65, 1.0), 0.3)
	play.shake = maxf(play.shake, 0.08 + float(spec["r"]) * 0.1)
	next_thing -= 1
	if next_thing <= 0:
		next_thing = play.rng.randi_range(14, 21)
		_emerge()


func _spit() -> void:
	if held.is_empty():
		return
	var h: Dictionary = held.pop_back()
	_drop(h["node"])
	area = maxf(R_MIN * R_MIN, area - float(KINDS[h["kind"]]["food"]))
	var out := Vector2.from_angle(float(h["a"]))
	var f := _spawn(h["kind"])
	f["at"] = bubble + out * (radius + float(KINDS[h["kind"]]["r"]) + 0.15)
	f["v"] = out * 5.8
	f["wait"] = 0.8
	eaten -= 1


## chi e' dentro gira in tondo e invecchia in fretta, fino alle ossa
func _step_held(dt: float) -> void:
	var shown := 0
	for i in range(held.size() - 1, -1, -1):
		var h: Dictionary = held[i]
		h["age"] = float(h["age"]) + dt
		h["life"] = float(h["life"]) + dt
		h["a"] = float(h["a"]) + float(h["spin"]) * dt
		h["d"] = maxf(0.12, float(h["d"]) - dt * 0.02)
		shown += 1
		if shown > SHOWN_INSIDE or state == "burst":
			_drop(h["node"])
			h["node"] = null
			continue
		var bone: bool = float(h["age"]) > 4.0 and h["kind"] != "teschio"
		var look := "teschio" if bone else str(h["kind"])
		if h["node"] == null or bone != bool(h["bone"]):
			_drop(h["node"])
			h["bone"] = bone
			h["node"] = _figure(look, 0.4)
		var size := clampf(radius / 2.4, 0.4, 0.75) * float(KINDS[h["kind"]]["scale"]) * (0.65 if bone else 1.0)
		_pose({"kind": look, "node": h["node"], "life": h["life"]}, bubble + Vector2.from_angle(float(h["a"])) * float(h["d"]) * radius,
				size, float(h["a"]), sin(float(h["a"]) * 1.7) * 0.3 * radius)


# ------------------------------------------------------------------ gli attacchi: sempre piu' feroci, sempre annunciati
func _attacks(dt: float) -> void:
	var rng := play.rng
	attack_t -= dt
	if attack_t <= 0.0:
		var fury := clampf(eaten / 120.0, 0.0, 1.0)
		attack_t = rng.randf_range(1.7, 2.3) - fury * 0.6
		var ready := foes.filter(func(f):
			var at: Vector2 = f["at"]
			return absf(at.x - center) < HALF and at.y < 10.0 and float(f["wait"]) <= 0.0 and float(f["warn"]) <= 0.0 \
					and float(f["dive"]) <= 0.0 and at.distance_to(bubble) > radius + 1.1)
		for i in 1 + int(fury):
			if ready.is_empty():
				break
			var f: Dictionary = ready.pop_at(rng.randi() % ready.size())
			f["warn"] = 0.9 if f["kind"] == "teschio" else 0.65
			play.main.snd("swing")
	# chi e' troppo grosso per la bolla (e il teschio, sempre) attacca per conto suo
	for f: Dictionary in foes:
		var hunts: bool = f["kind"] == "teschio" or radius < float(KINDS[f["kind"]]["need"])
		if hunts and float(f["warn"]) <= 0.0 and float(f["dive"]) <= 0.0 and float(f["wait"]) <= 0.0 and absf((f["at"] as Vector2).x - center) < HALF:
			f["rage"] = float(f["rage"]) - dt
			if float(f["rage"]) <= 0.0:
				f["rage"] = 2.8 if f["kind"] == "teschio" else HUNT_EVERY
				f["warn"] = 0.8
	for k: Dictionary in tears.duplicate():
		if play.over != "":
			return
		if not tears.has(k):
			continue
		var at: Vector2 = (k["at"] as Vector2) + (k["v"] as Vector2) * dt
		k["at"] = at
		(k["node"] as Node3D).position = _pos(at)
		var gone := at.distance_to(bubble) < radius      # la bolla le ingoia: metterla in mezzo e' la difesa
		if not gone and absf(at.x - play.x) < HERO_HALF + 0.12 and at.y > play.h and at.y < play._hero_top() and hurt_t <= 0.0 and _p().inv <= 0.0:
			gone = true
			_hurt(TEAR_DMG, signf((k["v"] as Vector2).x))
		if not gone and (at.y <= 0.0 or _in_thing(at)):
			gone = true
			play.burst(at.x, maxf(at.y, 0.1), Color(0.4, 0.9, 0.8, 0.2), 6, 0.45, 0.09)
		if gone and tears.has(k):
			_drop(k["node"])
			tears.erase(k)


## il tuffo o le lacrime, a seconda di chi e': ritorna la nuova velocita'
func _strike(f: Dictionary, v: Vector2) -> Vector2:
	var kind: String = f["kind"]
	var at: Vector2 = f["at"]
	var d := Vector2(play.x + play.vx * 0.25, play.h + 1.0) - at
	var way := d.normalized()
	if KINDS[kind].has("dive"):
		v = way * DIVE_SPEED
		f["dive"] = minf(1.6, d.length() / DIVE_SPEED + 0.25)
		play.main.snd("roar" if kind == "teschio" else "swing")
	var shots: Array = {"occhio": [0.0], "occhio_grosso": [0.0, 0.3], "teschio": [-0.36, 0.0, 0.36]}.get(kind, [])
	for off: float in shots.slice(0, maxi(0, MAX_TEARS - tears.size())):
		_tear(at + Vector2(0.0, -float(KINDS[kind]["r"]) * 0.5), way.rotated(off) * TEAR_SPEED)
	if not shots.is_empty():
		play.main.snd("shot")
	return v


func _tear(at: Vector2, v: Vector2) -> void:
	if tear_mesh == null:
		tear_mesh = SphereMesh.new()
		tear_mesh.radius = 0.14
		tear_mesh.height = 0.36
	var mi := MeshInstance3D.new()
	mi.mesh = tear_mesh
	mi.material_override = _unshaded(Color(0.55, 1.0, 0.9))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	play.sk.vp.add_child(mi)
	play.nodes.append(mi)
	mi.position = _pos(at)
	tears.append({"at": at, "v": v, "node": mi})


## un colpo: toglie vita come nel resto del gioco, e Kilgore perde la presa sulla bolla
func _hurt(part: float, way: float) -> void:
	if hurt_t > 0.0 or state != "play":
		return
	if not play.strike_hero(_p().max_hp * part, way if way != 0.0 else 1.0):
		return
	hurt_t = 1.25
	_p().inv = maxf(_p().inv, 0.9)
	_flash(Vector2(play.x, play.h + 1.0), 4.0, Color(1.0, 0.2, 0.15), 0.5)
	if play.over != "":
		return
	_spit()
	_spit()
	if part >= 0.14:
		_spit()


# ------------------------------------------------------------------ gli oggetti: poligoni che cadono, ruotano e si accatastano
func _emerge() -> void:
	if bag.is_empty():
		for kind: String in THINGS:
			bag.insert(play.rng.randi_range(0, bag.size()), kind)
	var kind: String = bag.pop_back()
	var rng := play.rng
	_add_thing(kind, Vector2(clampf(bubble.x, center - HALF + 2.0, center + HALF - 2.0), bubble.y),
			Vector2(rng.randf_range(-4.7, 4.7), rng.randf_range(0.7, 5.4)), rng.randf() * TAU, rng.randf_range(-5.0, 5.0))
	play.main.snd("level")
	_ring(bubble, Color(0.75, 0.6, 1.0), 12.0, 0.55)
	_flash(bubble, 7.0, Color(0.75, 0.6, 1.0), 0.45)
	play.burst(bubble.x, bubble.y, Color(0.7, 0.5, 1.0, 0.2), 16, 0.9, 0.14)


func _add_thing(kind: String, at: Vector2, v: Vector2, a: float, va: float) -> void:
	var spec: Dictionary = THINGS[kind]
	var pts := PackedVector2Array()
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for q: Array in spec["pts"]:
		var p := Vector2(q[0], q[1])
		pts.append(p)
		lo = lo.min(p)
		hi = hi.max(p)
	var size := hi - lo
	var m: float = spec["mass"]
	var o := {"kind": kind, "at": at, "v": v, "a": a, "va": va, "pts": pts, "size": size.length(), "im": 1.0 / m,
			"ii": 12.0 / (m * size.length_squared()), "bounce": spec["bounce"], "mass": m, "still": 0.0, "thud": 0.0, "node": _thing_node(kind)}
	things.append(o)
	_place_thing(o)


## i modelli sono quelli del gioco (gli anni Ottanta che il Cronotone si porta dietro); il pivot e' il centro
func _thing_node(kind: String) -> Node3D:
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.material_override = play.sk.stand_material()
	if kind == "televisore":
		var o := W3DBuilder.new()
		o.box(Transform3D.IDENTITY, Vector3(1.2, 0.9, 0.8), Color(0.28, 0.18, 0.11), 0.1, 8)
		o.box(Transform3D(Basis.IDENTITY, Vector3(-0.16, 0.0, 0.42)), Vector3(0.74, 0.66, 0.05), Color(0.3, 0.55, 0.62, 0.3), 0.05, 8)
		for k in 2:
			o.box(Transform3D(Basis.IDENTITY, Vector3(0.42, 0.18 - k * 0.3, 0.42)), Vector3(0.16, 0.16, 0.08), Color(0.7, 0.62, 0.45), 0.05, 8)
		mi.mesh = o.mesh()
	else:
		var old := W3DEighties.new()
		mi.mesh = old._mesh("auto0" if kind == "auto" else kind)
		old.free()
		var turn := Basis(Vector3.UP, PI * 0.5) if kind == "auto" else Basis.IDENTITY      # l'auto di fianco
		var size := turn * Basis.from_scale(Vector3.ONE * THING_SCALE)
		mi.transform = Transform3D(size, Vector3(0.0, -float(THINGS[kind]["mid"]) * THING_SCALE, 0.0))
	root.add_child(mi)
	var light := OmniLight3D.new()
	light.light_color = THINGS[kind]["col"]
	light.light_energy = 1.4
	light.omni_range = 4.5
	light.position = Vector3(1.9 if kind == "auto" else 0.0, 0.0, 0.9)
	root.add_child(light)
	play.sk.vp.add_child(root)
	play.nodes.append(root)
	return root


func _place_thing(o: Dictionary) -> void:
	var at: Vector2 = o["at"]
	(o["node"] as Node3D).transform = Transform3D(play._along(at.x) * Basis(Vector3.BACK, float(o["a"])), _pos(at))


func _poly(o: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in o["pts"]:
		out.append((o["at"] as Vector2) + p.rotated(float(o["a"])))
	return out


## il lato di A da cui B e' piu' fuori (separazione > 0: non si toccano)
func _deepest(a: PackedVector2Array, b: PackedVector2Array) -> Dictionary:
	var best := {"sep": -1e9}
	for i in a.size():
		var v := a[i]
		var w := a[(i + 1) % a.size()]
		var n := Vector2(w.y - v.y, v.x - w.x).normalized()
		var sep := 1e9
		for q in b:
			sep = minf(sep, (q - v).dot(n))
		if sep > float(best["sep"]):
			best = {"sep": sep, "n": n, "v": v, "w": w}
	return best


func _clip(pts: Array, n: Vector2, limit: float) -> Array:
	var out: Array = []
	var d0: float = (pts[0] as Vector2).dot(n) - limit
	var d1: float = (pts[1] as Vector2).dot(n) - limit
	if d0 <= 0.0:
		out.append(pts[0])
	if d1 <= 0.0:
		out.append(pts[1])
	if d0 * d1 < 0.0:
		out.append((pts[0] as Vector2).lerp(pts[1], d0 / (d0 - d1)))
	return out


## contatto fra due poligoni convessi (antiorari): normale da A verso B, punti e profondita'
func _collide(a: PackedVector2Array, b: PackedVector2Array) -> Dictionary:
	var fa := _deepest(a, b)
	if float(fa["sep"]) > 0.0:
		return {}
	var fb := _deepest(b, a)
	if float(fb["sep"]) > 0.0:
		return {}
	var flip := float(fb["sep"]) > float(fa["sep"]) + 0.01
	var ref := fb if flip else fa
	var other := a if flip else b
	var rn: Vector2 = ref["n"]
	var inc: Array = []
	var low := 1e9
	for i in other.size():
		var v := other[i]
		var w := other[(i + 1) % other.size()]
		var d := Vector2(w.y - v.y, v.x - w.x).normalized().dot(rn)
		if d < low:
			low = d
			inc = [v, w]
	var from: Vector2 = ref["v"]
	var to: Vector2 = ref["w"]
	var along := (to - from).normalized()
	var pts := _clip(inc, -along, -from.dot(along))
	if pts.size() < 2:
		return {}
	pts = _clip(pts, along, to.dot(along))
	var out: Array = []
	for q: Vector2 in pts:
		if (q - from).dot(rn) <= 0.0:
			out.append(q)
	if out.is_empty():
		return {}
	return {"n": -rn if flip else rn, "pts": out, "depth": -float(ref["sep"])}


func _rel(a: Dictionary, b: Dictionary, ra: Vector2, rb: Vector2) -> Vector2:
	return (b["v"] as Vector2) + Vector2(-rb.y, rb.x) * float(b["va"]) - (a["v"] as Vector2) - Vector2(-ra.y, ra.x) * float(a["va"])


## un impulso nel punto di contatto: urto e attrito; ritorna la forza della botta
func _impulse(a: Dictionary, b: Dictionary, p: Vector2, n: Vector2, share: float) -> float:
	var ra: Vector2 = p - (a["at"] as Vector2)
	var rb: Vector2 = p - (b["at"] as Vector2)
	var vn := _rel(a, b, ra, rb).dot(n)
	if vn >= 0.0:
		return 0.0
	var mass := float(a["im"]) + float(b["im"])
	var bounce := minf(float(a["bounce"]), float(b["bounce"])) if vn < -1.6 else 0.0
	var kn := mass + pow(ra.cross(n), 2.0) * float(a["ii"]) + pow(rb.cross(n), 2.0) * float(b["ii"])
	var j := -(1.0 + bounce) * vn / kn * share
	_push(a, b, ra, rb, n * j)
	var tg := Vector2(-n.y, n.x)
	var kt := mass + pow(ra.cross(tg), 2.0) * float(a["ii"]) + pow(rb.cross(tg), 2.0) * float(b["ii"])
	_push(a, b, ra, rb, tg * clampf(-_rel(a, b, ra, rb).dot(tg) / kt * share, -j * 0.55, j * 0.55))
	return -vn


func _push(a: Dictionary, b: Dictionary, ra: Vector2, rb: Vector2, imp: Vector2) -> void:
	a["v"] = (a["v"] as Vector2) - imp * float(a["im"])
	a["va"] = float(a["va"]) - ra.cross(imp) * float(a["ii"])
	b["v"] = (b["v"] as Vector2) + imp * float(b["im"])
	b["va"] = float(b["va"]) + rb.cross(imp) * float(b["ii"])


func _box(from: Vector2, to: Vector2) -> PackedVector2Array:
	return PackedVector2Array([from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)])


func _step_things(dt: float) -> void:
	if things.is_empty():
		return
	var ground := {"at": Vector2(center, 0.0), "v": Vector2.ZERO, "va": 0.0, "im": 0.0, "ii": 0.0, "bounce": 1.0}
	var edge := HALF + 0.6
	var walls := [_box(Vector2(center - 60.0, -8.0), Vector2(center + 60.0, 0.0)),
			_box(Vector2(center - edge - 8.0, -2.0), Vector2(center - edge, 40.0)),
			_box(Vector2(center + edge, -2.0), Vector2(center + edge + 8.0, 40.0))]
	var h := minf(dt, 0.033) / 4.0
	for sub in 4:
		for o: Dictionary in things:
			if float(o["still"]) > 1.5:
				continue
			o["v"] = (o["v"] as Vector2) + Vector2(0.0, -G * h)
			o["at"] = (o["at"] as Vector2) + (o["v"] as Vector2) * h
			o["a"] = float(o["a"]) + float(o["va"]) * h
			o["va"] = float(o["va"]) * (1.0 - h * 0.5)
		var contacts: Array = []
		for i in things.size():
			var o: Dictionary = things[i]
			var shape := _poly(o)
			if float(o["still"]) <= 1.5:
				for wall: PackedVector2Array in walls:
					var c := _collide(wall, shape)
					if not c.is_empty():
						contacts.append([ground, o, c])
			for k in range(i + 1, things.size()):
				var q: Dictionary = things[k]
				if float(o["still"]) > 1.5 and float(q["still"]) > 1.5:
					continue
				if (q["at"] as Vector2).distance_to(o["at"]) > (float(o["size"]) + float(q["size"])) * 0.55:
					continue
				var c := _collide(shape, _poly(q))
				if not c.is_empty():
					# chi viene urtato si risveglia
					o["still"] = minf(float(o["still"]), 1.0)
					q["still"] = minf(float(q["still"]), 1.0)
					contacts.append([o, q, c])
		for it in 6:
			for row: Array in contacts:
				var c: Dictionary = row[2]
				for p: Vector2 in c["pts"]:
					var force := _impulse(row[0], row[1], p, c["n"], 1.0 / (c["pts"] as Array).size())
					if it == 0:
						_thud(row[1], force, p)
		for row: Array in contacts:
			var a: Dictionary = row[0]
			var b: Dictionary = row[1]
			var c: Dictionary = row[2]
			var fix: float = maxf(0.0, float(c["depth"]) - 0.012) * 0.35 / (float(a["im"]) + float(b["im"]))
			a["at"] = (a["at"] as Vector2) - (c["n"] as Vector2) * fix * float(a["im"])
			b["at"] = (b["at"] as Vector2) + (c["n"] as Vector2) * fix * float(b["im"])
			if (b["v"] as Vector2).length() < 0.4 and absf(float(b["va"])) < 0.25:
				b["v"] = (b["v"] as Vector2) * 0.8
				b["va"] = float(b["va"]) * 0.8
	for o: Dictionary in things:
		o["thud"] = float(o["thud"]) - dt
		var speed := (o["v"] as Vector2).length() + absf(float(o["va"])) * 0.7
		o["still"] = float(o["still"]) + dt if speed < 0.7 else 0.0
		if float(o["still"]) > 1.5:
			o["v"] = Vector2.ZERO
			o["va"] = 0.0
		_place_thing(o)
		# chi sta sotto un oggetto che precipita resta schiacciato a terra, stordito
		if speed > 3.6:
			for f: Dictionary in foes:
				if (f["at"] as Vector2).distance_to(o["at"]) < float(o["size"]) * 0.35 + float(KINDS[f["kind"]]["r"]) and float(f["wait"]) <= 0.0:
					f["v"] = Vector2(0.0, -4.7)
					f["wait"] = 1.4


func _thud(o: Dictionary, force: float, p: Vector2) -> void:
	if force < 4.0 or float(o["thud"]) > 0.0:
		return
	o["thud"] = 0.18
	play.shake = maxf(play.shake, minf(0.6, force * float(o["mass"]) * 0.025))
	play.main.snd("slam")
	play.burst(p.x, maxf(p.y, 0.1), Color(0.35, 0.3, 0.27), int(minf(14.0, force)), 0.5, 0.12)
	if force > 7.5:
		_flash(p, 2.5, Color(1.0, 0.75, 0.45), 0.18)


func _resting(kind: String) -> Dictionary:
	for o: Dictionary in things:
		if o["kind"] == kind and float(o["still"]) > 0.3:
			return o
	return {}


func _in_thing(at: Vector2) -> bool:
	for o: Dictionary in things:
		if Geometry2D.is_point_in_polygon(at, _poly(o)):
			return true
	return false


# ------------------------------------------------------------------ Kilgore e gli oggetti: urti, appoggi e trampolini
func _step_hero() -> void:
	for o: Dictionary in things:
		if absf((o["at"] as Vector2).x - play.x) > float(o["size"]) + 1.0:
			continue
		var c := _collide(_poly(o), _box(Vector2(play.x - HERO_HALF, play.h), Vector2(play.x + HERO_HALF, play.h + SidePlay.HERO_H)))
		if c.is_empty():
			continue
		var n: Vector2 = c["n"]      # dall'oggetto verso Kilgore
		var p := Vector2.ZERO
		for q: Vector2 in c["pts"]:
			p += q / (c["pts"] as Array).size()
		var ov: float = (o["v"] as Vector2).y + float(o["va"]) * (p.x - (o["at"] as Vector2).x)
		if state == "play" and n.y < -0.35 and ov < -3.5 and p.y > play.h + SidePlay.HERO_H * 0.45 and hurt_t <= 0.0:
			_hurt(THING_DMG, signf(play.x - (o["at"] as Vector2).x))
			o["v"] = (o["v"] as Vector2) * Vector2(1.0, 0.4)
			if play.over != "":
				return
			continue
		var top := n.y > 0.5
		# a scontro finito i rottami non sbarrano il passo: ci si puo' solo salire sopra
		if state == "done" and not top:
			continue
		play.x += n.x * float(c["depth"])
		play.h = maxf(0.0, play.h + n.y * float(c["depth"]))
		if top:
			var down := ov - play.vh
			if down > 5.0:
				# trampolino: piu' forte si cade, piu' in alto si va; tenendo il salto ancora di piu'
				play.vh = clampf(down * 0.75 + (9.0 if play.jump_held() else 4.5), 8.5, 19.0)
				play.grounded = false
				play.jumps = 1
				var j := minf(down, 16.0) * 0.28
				o["v"] = (o["v"] as Vector2) - Vector2(0.0, j * float(o["im"]))
				o["va"] = float(o["va"]) - (p.x - (o["at"] as Vector2).x) * j * float(o["ii"])
				o["still"] = 0.0
				_flash(p, 3.0, Color(0.7, 0.6, 1.0), 0.3)
				_ring(p, Color(0.7, 0.6, 1.0), 7.0, 0.3)
				play.burst(p.x, p.y, Color(0.7, 0.55, 1.0, 0.2), 10, 0.5, 0.09)
				play.main.snd("roll")
			else:
				play.vh = 0.0
				play.grounded = true
				play.jumps = 0
		elif n.y < -0.5:
			play.vh = minf(play.vh, 0.0)
		else:
			o["v"] = (o["v"] as Vector2) - Vector2(n.x * 0.08, 0.0) * float(o["im"])
			o["still"] = minf(float(o["still"]), 1.0)
			play.vx = 0.0


# ------------------------------------------------------------------ lo scoppio
func _burst() -> void:
	state = "burst"
	state_t = 0.0
	play.shake = 1.0
	play.main.snd("death")
	for h: Dictionary in held:
		_drop(h["node"])
	held.clear()
	play.burst(bubble.x, bubble.y, Color(0.8, 0.85, 1.0, 0.2), 90, 1.8, 0.18)
	_ring(bubble, Color(0.9, 0.87, 1.0), 26.0, 1.0)
	_ring(bubble, Color(0.65, 0.5, 1.0), 14.0, 1.5)
	_flash(bubble, 20.0, Color(0.8, 0.7, 1.0), 2.4)


func _finish() -> void:
	state = "done"
	play.main.persist["stormo"] = true
	# gli istanti di tutto lo stormo, in una volta
	var souls := 0
	for wave: Dictionary in SWARM:
		for kind: String in wave:
			var like: Array = SidePlay.LIKE.get(kind, [kind])
			souls += int(Enemy.DEFS[like[0]][5]) * int(wave[kind])
	for row: Array in EARLY:
		souls += int(Enemy.DEFS[SidePlay.LIKE.get(row[1], [row[1]])[0]][5])
	play.earned += souls
	_p().add_souls(souls)
	play.checkpoint = center + 2.0
	play.main.snd("level")


# ------------------------------------------------------------------ quello che si vede: la bolla, il filo, il buio e le luci
func _flash(at: Vector2, r: float, col: Color, life: float) -> void:
	flashes.append({"at": at, "r": r, "col": col, "life": life, "max": life})


func _ring(at: Vector2, col: Color, speed: float, life: float) -> void:
	rings.append({"at": at, "r": 0.2, "col": col, "speed": speed, "life": life, "max": life})


func _unshaded(col: Color, add := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	if add:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _mesh_in(parent: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _build_looks() -> void:
	globe = Node3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 48
	sphere.rings = 24
	globe_mats = []
	for path: String in ["res://shaders/w3d_time_core.gdshader", "res://shaders/w3d_time_bubble.gdshader"]:
		var m := ShaderMaterial.new()
		m.shader = load(path)
		globe_mats.append(m)
		_mesh_in(globe, sphere, m)
	hands = []
	for size: Vector2 in [Vector2(0.55, 0.03), Vector2(0.36, 0.045)]:
		var pivot := Node3D.new()
		globe.add_child(pivot)
		var bar := BoxMesh.new()
		bar.size = Vector3(size.x, size.y, size.y)
		_mesh_in(pivot, bar, _unshaded(Color(0.8, 0.75, 1.0))).position.x = size.x * 0.5
		hands.append(pivot)
	lamp = OmniLight3D.new()
	lamp.light_color = Color(0.6, 0.45, 1.0)
	globe.add_child(lamp)
	play.sk.vp.add_child(globe)
	play.nodes.append(globe)
	glow = OmniLight3D.new()
	glow.light_color = Color(0.75, 0.68, 1.0)
	glow.light_energy = 1.8
	glow.omni_range = 3.2
	play.sk.vp.add_child(glow)
	play.nodes.append(glow)
	threads = MeshInstance3D.new()
	threads.mesh = ImmediateMesh.new()
	threads.material_override = _unshaded(Color.WHITE, true)
	threads.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	play.sk.vp.add_child(threads)
	play.nodes.append(threads)
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	veil_mat = ShaderMaterial.new()
	veil_mat.shader = load("res://shaders/stormo_buio.gdshader")
	veil_mat.render_priority = 127
	veil = MeshInstance3D.new()
	veil.mesh = quad
	veil.material_override = veil_mat
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	veil.extra_cull_margin = 16384.0
	play.sk.vp.add_child(veil)
	play.nodes.append(veil)


## una scarica spezzata fra due punti, come un nastro
func _bolt(mesh: ImmediateMesh, from: Vector3, to: Vector3, width: float, col: Color, jitter: float, parts: int) -> void:
	var side := (to - from).cross(_toward()).normalized()
	var last := from
	for i in range(1, parts + 1):
		var p := from.lerp(to, float(i) / parts)
		if i < parts:
			p += side * randf_range(-jitter, jitter)
		var w := side * width
		for v: Vector3 in [last - w, last + w, p + w, last - w, p + w, p - w]:
			mesh.surface_set_color(col)
			mesh.surface_add_vertex(v)
		last = p


func _show(dt: float, shown: bool) -> void:
	for f: Dictionary in flashes:
		f["life"] = float(f["life"]) - dt
	flashes = flashes.filter(func(f): return float(f["life"]) > 0.0)
	for k: Dictionary in rings:
		k["life"] = float(k["life"]) - dt
		k["r"] = float(k["r"]) + float(k["speed"]) * dt
	rings = rings.filter(func(k): return float(k["life"]) > 0.0)
	if globe == null:
		return
	var alive := state == "" or state == "play" or state == "collapse"
	glow.visible = shown and active()
	glow.position = _pos(Vector2(play.x, play.h + 1.4), 1.2)
	globe.visible = shown and alive
	veil.visible = shown and gloom > 0.01
	threads.visible = shown and alive
	var r := radius * (1.0 + pulse * 0.09)
	var starving := state == "play" and fed > STARVE
	globe.transform = Transform3D(Basis.from_scale(Vector3.ONE * maxf(0.05, r)), _pos(bubble))
	for m: ShaderMaterial in globe_mats:
		m.set_shader_parameter("tm", t)
		var thin := 1.0 if m == globe_mats[0] else 0.32 + pulse * 0.25
		m.set_shader_parameter("alpha", thin * (0.6 + 0.4 * sin(t * 22.0) if starving else 1.0))
		m.set_shader_parameter("power", 0.5 + pulse * 0.5 + (1.0 if state == "collapse" else 0.0))
	var front := play._along(bubble.x)
	for i in hands.size():
		(hands[i] as Node3D).basis = front * Basis(Vector3.BACK, -t * (1.0 if i == 0 else 0.16) * (1.0 + radius * 2.4))
	lamp.omni_range = 4.0
	lamp.light_energy = 0.7 + pulse * 0.8
	var mesh := threads.mesh as ImmediateMesh
	mesh.clear_surfaces()
	if threads.visible and state != "":
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		_bolt(mesh, play.node_pos(play.x, play.h + 1.2), _pos(bubble), 0.025, Color(0.6, 0.45, 1.0, 0.8), 0.12, 14)
		var reach := radius * 1.5 + 1.45
		for f: Dictionary in foes:
			var at: Vector2 = f["at"]
			var d := at.distance_to(bubble)
			if radius >= float(KINDS[f["kind"]]["need"]) and d < reach and d > radius:
				_bolt(mesh, _pos(bubble.move_toward(at, radius)), _pos(at), 0.018, Color(0.7, 0.65, 1.0, 1.0 - d / reach * 0.7), 0.17, 6)
		mesh.surface_end()
	if veil.visible:
		_light_up(alive)


## un alone sullo schermo: dove, quanto grande, quanto apre il buio e di che colore lo tinge
func _spot(spots: PackedVector4Array, tints: PackedVector4Array, world: Vector3, r: float, open: float, col: Color, amount: float) -> void:
	var cam: Camera3D = play.sk.cam
	if spots.size() >= SPOTS or cam.is_position_behind(world):
		return
	var v := _on_screen(world, r)
	spots.append(Vector4(v.x, v.y, v.z, open))
	tints.append(Vector4(col.r, col.g, col.b, amount))


func _on_screen(world: Vector3, r: float) -> Vector3:
	var cam: Camera3D = play.sk.cam
	var view := Vector2(play.sk.vp.size)
	var a := cam.unproject_position(world)
	var size := a.distance_to(cam.unproject_position(world + cam.global_transform.basis.y * r))
	return Vector3(a.x / view.x, a.y / view.y, size / view.y)


## il velo di buio: bucato e tinto da tutto cio' che brilla
func _light_up(alive: bool) -> void:
	var spots := PackedVector4Array()
	var tints := PackedVector4Array()
	var globe_uv := Vector4.ZERO
	if alive:
		_spot(spots, tints, _pos(bubble), 3.5 + radius * 2.4, 1.0, Color(0.55, 0.4, 1.0), 0.08 + pulse * 0.1)
		var v := _on_screen(_pos(bubble), radius)
		globe_uv = Vector4(v.x, v.y, v.z, 0.35 if state == "collapse" else 0.1)
	_spot(spots, tints, play.node_pos(play.x, play.h + 1.0), 2.6, 0.85, Color(0.65, 0.58, 0.9), 0.2)
	for f: Dictionary in foes:
		if float(f["warn"]) > 0.0 or float(f["dive"]) > 0.0:
			_spot(spots, tints, _pos(f["at"]), float(KINDS[f["kind"]]["r"]) * 2.6, 0.9, Color(1.0, 0.15, 0.1), 0.4 + 0.15 * sin(t * 30.0))
	for f: Dictionary in flashes:
		var k := float(f["life"]) / float(f["max"])
		_spot(spots, tints, _pos(f["at"]), f["r"], k, f["col"], 0.45 * k)
	for k: Dictionary in tears:
		_spot(spots, tints, _pos(k["at"]), 0.7, 0.8, Color(0.45, 1.0, 0.85), 0.4)
	for o: Dictionary in things:
		_spot(spots, tints, _pos(o["at"]), 3.2, 0.75, THINGS[o["kind"]]["col"], 0.09)
	var ring_uv := PackedVector4Array()
	var ring_col := PackedVector4Array()
	for k: Dictionary in rings.slice(0, 4):
		var v := _on_screen(_pos(k["at"]), float(k["r"]))
		ring_uv.append(Vector4(v.x, v.y, v.z, float(k["life"]) / float(k["max"])))
		var col: Color = k["col"]
		ring_col.append(Vector4(col.r, col.g, col.b, 1.0))
	var count := spots.size()
	var ring_count := ring_uv.size()
	spots.resize(SPOTS)
	tints.resize(SPOTS)
	ring_uv.resize(4)
	ring_col.resize(4)
	veil_mat.set_shader_parameter("spot", spots)
	veil_mat.set_shader_parameter("tint", tints)
	veil_mat.set_shader_parameter("count", count)
	veil_mat.set_shader_parameter("ring", ring_uv)
	veil_mat.set_shader_parameter("ring_col", ring_col)
	veil_mat.set_shader_parameter("rings", ring_count)
	veil_mat.set_shader_parameter("globe", globe_uv)
	var view := Vector2(play.sk.vp.size)
	veil_mat.set_shader_parameter("aspect", view.x / view.y)
	veil_mat.set_shader_parameter("dark", 0.55 * gloom)
	veil_mat.set_shader_parameter("tm", t)
	veil_mat.set_shader_parameter("white", pow(maxf(0.0, 1.0 - state_t / 1.2), 2.0) if state == "burst" else 0.0)
