class_name Stormo
extends RefCounted
## LO STORMO a meta' della Via della Cenere (8 dic): richiama Space Invaders senza copiarlo. Kilgore ha i suoi soliti
## comandi; cinque ondate di creature volanti entrano ed escono dallo schermo, poi il teschio, poi cadono una balena e
## un vaso di petunie. Si gioca UNA volta sola; dopo, una dissolvenza porta piu' avanti sulla Via.
## Mockup approvato: tools/mockup_invasori.html.

const HALF := 12.0                  # celle: mezza larghezza dell'arena
const AT := 0.42                    # dove sta lo stormo, come parte della Via
const RESUME := 0.69                # dove si riprende a camminare
const WAVES := [
	["bat", "bat", "bat", "occhio", "occhio", "occhio"],
	["bat", "bat", "bat", "occhio", "occhio", "occhio", "occhio_grosso"],
	["harpy", "bat", "bat", "bat", "occhio", "occhio", "occhio", "occhio_grosso", "occhio_grosso"],
	["harpy", "bat", "bat", "occhio", "occhio", "occhio", "occhio", "occhio_grosso", "occhio_grosso", "occhio_grosso"],
	["harpy", "bat", "bat", "bat", "occhio", "occhio", "occhio", "occhio_grosso", "occhio_grosso", "occhio_grosso"],
]

var play: SidePlay
var center := 0.0
var state := ""                     # "", "waves", "skull", "fall", "out", "done"
var wave := 0
var t := 0.0
var pause := 0.0
var fire_t := 2.0
var dive_t := 4.0
var ship_t := 14.0
var ship: Node3D = null
var ship_x := 0.0
var whale: Node3D = null
var pot: Node3D = null
var landed := false
var veil: CanvasLayer = null
var walls: Array = []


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


func start_x() -> float:
	return center - 5.0


func active() -> bool:
	return state != "" and state != "done"


## finche' si combatte (e fino alla dissolvenza) si resta nell'arena, camera compresa
func penned() -> bool:
	return active() and (state != "out" or landed)


## l'arena e' sgombra: solo i suoi ripari. Gli incontri del tratto saltato non ci sono
func clear_ground() -> void:
	for b: Dictionary in play.blocks.duplicate():
		if absf((float(b["a"]) + float(b["b"])) * 0.5 - center) < HALF + 3.0:
			play._free(b["node"])
			play.blocks.erase(b)
	for u: Dictionary in play.urns.duplicate():
		if absf(float(u["x"]) - center) < HALF + 3.0:
			play._free(u["node"])
			play.urns.erase(u)
	var to := play.start_x + (play.length - play.start_x) * RESUME + 6.0
	play.meetings = play.meetings.filter(func(m): return float(m["x"]) < center - HALF - 6.0 or float(m["x"]) > to)
	_lay_walls()


func _lay_walls() -> void:
	for b: Dictionary in walls:
		if play.blocks.has(b):
			play._free(b["node"])
			play.blocks.erase(b)
	walls.clear()
	for row: Array in [["wall", -7.5], ["tomb", -2.5], ["wall", 3.5], ["tomb", 8.0]]:
		play._add_block(row[0], center + float(row[1]))
		var b: Dictionary = play.blocks.back()
		b["hp"] = 7
		walls.append(b)


func _begin() -> void:
	state = "waves"
	wave = 0
	t = 0.0
	pause = 0.0
	ship_t = 14.0
	play.checkpoint = start_x() - 1.0
	play.main.snd("roar")
	_spawn_wave()


## si ricade qui: si ricomincia dalla prima ondata
func reset() -> void:
	if not active():
		return
	state = ""
	_drop(ship)
	ship = null
	_drop(whale)
	_drop(pot)
	whale = null
	pot = null
	_unveil()
	_lay_walls()


func _drop(n: Node3D) -> void:
	if n != null:
		play._free(n)


func _spawn_wave() -> void:
	var i := 0
	for kind: String in WAVES[wave]:
		var f := play.add_foe(kind, center, 20.0)
		f["stormo"] = true
		f["state"] = "gone"
		f["wait"] = 0.3 + i * 0.3 + play.rng.randf() * 0.6
		f["vx"] = 0.0
		f["vh"] = 0.0
		f["turn"] = 0.0
		f["dive"] = 0.0
		f["dodge"] = 0.0
		f["next_dive"] = 2.5
		f["phase"] = play.rng.randf() * 7.0
		i += 1


func _flock() -> Array:
	return play.foes.filter(func(f): return f.has("stormo"))


func step(dt: float) -> void:
	match state:
		"":
			if not play.quiet and play.x >= start_x() and play.x < start_x() + 4.0:
				_begin()
		"waves":
			t += dt
			var left := _flock().size()
			if wave < WAVES.size() - 1 and left <= 1:
				pause += dt
				if pause > 1.0:
					wave += 1
					pause = 0.0
					play.main.snd("roar")
					_spawn_wave()
			elif wave == WAVES.size() - 1 and left == 0:
				state = "skull"
				var f := play.add_foe("teschio", center, 11.0)
				f["stormo"] = true
				f["wait"] = 0.0
				for k in ["vx", "vh", "turn", "dive", "dodge", "phase"]:
					f[k] = 0.0
				f["next_dive"] = 2.5
				play.main.snd("roar")
			_attacks(dt)
			_update_ship(dt)
		"skull":
			t += dt
			_attacks(dt)
			_update_ship(dt)
			if _flock().is_empty():
				_start_fall()
		"fall":
			t += dt
			_update_fall()
			if t > 5.0:
				state = "out"
				t = 0.0
				_veil_up()
		"out":
			t += dt
			var cover := veil.get_child(0) as ColorRect
			cover.color.a = clampf(t / 0.7, 0.0, 1.0) if landed else clampf(1.0 - (t - 1.1) / 0.8, 0.0, 1.0)
			if landed and t >= 0.7:
				landed = false
				_move_on()
			elif not landed and t > 1.9:
				state = "done"
				_unveil()


# ------------------------------------------------------------------ come volano
func drive(f: Dictionary, dt: float) -> void:
	var hx: float = play.x
	var kind: String = f["kind"]
	if float(f["wait"]) > 0.0:
		f["wait"] = float(f["wait"]) - dt
		if float(f["wait"]) <= 0.0:
			_enter(f)
		else:
			(f["node"] as Node3D).visible = false
			return
	if float(f["dive"]) > 0.0:
		_dive(f, dt)
	elif kind == "harpy":
		_harpy(f, dt)
	else:
		_wander(f, dt)
	if not play.foes.has(f) or play.over != "":
		return
	# tutti di tre quarti verso chi gioca: di profilo le ali si vedrebbero di taglio
	f["face"] = signf(hx - float(f["x"])) if absf(hx - float(f["x"])) > 0.3 else 1.0
	_pose_eye(f)


func _enter(f: Dictionary) -> void:
	var rng := play.rng
	var side := rng.randf()
	f["state"] = "idle"
	f["turn"] = rng.randf_range(0.6, 1.6)
	if side < 0.7:
		var way := 1.0 if side < 0.35 else -1.0
		f["x"] = center - way * (HALF + 1.5)
		f["h"] = rng.randf_range(2.8, 7.0)
		f["vx"] = way * rng.randf_range(2.5, 5.0)
		f["vh"] = rng.randf_range(-1.5, 0.7)
	else:
		f["x"] = center + rng.randf_range(-HALF + 2.0, HALF - 2.0)
		f["h"] = 11.5
		f["vx"] = rng.randf_range(-2.5, 2.5)
		f["vh"] = rng.randf_range(-4.5, -2.5)


## ognuno vaga a modo suo: cambia idea, scende, esce e ricompare altrove
func _wander(f: Dictionary, dt: float) -> void:
	var rng := play.rng
	var skull: bool = f["kind"] == "teschio"
	f["turn"] = float(f["turn"]) - dt
	if float(f["turn"]) <= 0.0:
		f["turn"] = rng.randf_range(0.6, 1.8)
		f["vx"] = rng.randf_range(-5.0, 5.0)
		f["vh"] = rng.randf_range(-3.0, 2.8)
	if float(f["h"]) < 2.4 and float(f["vh"]) < 0.0:
		f["vh"] = -float(f["vh"])
	if skull:
		if absf(float(f["x"]) - center) > HALF - 1.5:
			f["vx"] = signf(center - float(f["x"])) * absf(float(f["vx"]))
		if float(f["h"]) > 8.0:
			f["vh"] = -absf(float(f["vh"])) - 0.5
		f["next_dive"] = float(f["next_dive"]) - dt
		if float(f["next_dive"]) <= 0.0:
			f["next_dive"] = 2.8
			_aim_dive(f, 1.0)
	var fast := 1.0 + wave * 0.12
	f["x"] = float(f["x"]) + (float(f["vx"]) + sin(t * 2.3 + float(f["phase"])) * 1.3) * fast * dt
	f["h"] = float(f["h"]) + (float(f["vh"]) + cos(t * 3.1 + float(f["phase"])) * 1.0) * fast * dt
	if float(f["h"]) > 7.5 and float(f["vh"]) > 0.0 and not skull:
		f["vh"] = -float(f["vh"])
	if not skull and (absf(float(f["x"]) - center) > HALF + 2.0 or float(f["h"]) > 12.0):
		f["state"] = "gone"
		f["wait"] = rng.randf_range(0.4, 1.4)


## come il demone rosso di Ghosts 'n Goblins: sta sopra di te, scarta i colpi (non sempre), poi piomba
func _harpy(f: Dictionary, dt: float) -> void:
	f["dodge"] = float(f["dodge"]) - dt
	f["next_dive"] = float(f["next_dive"]) - dt
	if float(f["dodge"]) <= -0.5:
		for s: Dictionary in play.shots:
			var p: Vector2 = s["p"]
			if p.distance_to(Vector2(float(f["x"]), float(f["h"]) + 1.0)) < 3.0:
				f["dodge"] = 0.25
				var way := 1.0 if float(f["x"]) > p.x else -1.0
				if absf(float(f["x"]) - center) > HALF - 3.0:
					way = signf(center - float(f["x"]))
				f["vx"] = way * 13.0
				break
	if float(f["dodge"]) > 0.0:
		f["x"] = float(f["x"]) + float(f["vx"]) * dt
		f["h"] = float(f["h"]) + 2.5 * dt
	else:
		var want := Vector2(play.x + sin(t * 1.3 + float(f["phase"])) * 5.5, 5.2 + sin(t * 2.1) * 1.3)
		var step_x := clampf(want.x - float(f["x"]), -5.0, 5.0) * 1.4
		f["vx"] = step_x
		f["x"] = float(f["x"]) + step_x * dt
		f["h"] = float(f["h"]) + clampf(want.y - float(f["h"]), -5.0, 5.0) * 1.4 * dt
	if float(f["next_dive"]) <= 0.0 and absf(float(f["x"]) - center) < HALF and float(f["h"]) < 9.0:
		f["next_dive"] = play.rng.randf_range(2.8, 4.2)
		_aim_dive(f, 0.85)


func _aim_dive(f: Dictionary, time: float) -> void:
	f["dive"] = time * 1.4
	f["vx"] = (play.x - float(f["x"])) / time
	f["vh"] = (play.h + 0.4 - float(f["h"])) / time
	f["hit_once"] = false
	play.main.snd("swing")


func _dive(f: Dictionary, dt: float) -> void:
	f["dive"] = float(f["dive"]) - dt
	f["x"] = float(f["x"]) + float(f["vx"]) * dt
	f["h"] = float(f["h"]) + float(f["vh"]) * dt
	if f["kind"] == "bat":
		f["vh"] = float(f["vh"]) + 4.0 * dt
	if float(f["h"]) < 0.3:
		f["h"] = 0.3
		f["vh"] = 0.0 if f["kind"] == "teschio" else absf(float(f["vh"])) * 0.7
		if f["kind"] == "teschio":
			f["vx"] = signf(play.x - float(f["x"])) * 3.0
	if not f["hit_once"] and play._touching(f):
		play._bite(f)
		# il pipistrello si schianta addosso
		if f["hit_once"] and f["kind"] == "bat":
			play.hurt_foe(f, 1e9, false)
			return
	if float(f["dive"]) <= 0.0:
		f["dive"] = 0.0
		f["vh"] = 4.0
		f["turn"] = 0.8


func _pose_eye(f: Dictionary) -> void:
	var node: SideRigs.Rig = f["node"]
	node.position = play.node_pos(f["x"], f["h"])
	var look := (play.road.toward() + play.road.heading(float(f["x"]) * Game.TS) * float(f["face"]) * 0.45).normalized()
	node.basis = Basis(Vector3.UP, atan2(-look.x, -look.y))
	node.visible = f["state"] != "gone" and (float(f["flash"]) <= 0.0 or fmod(play.clock, 0.07) < 0.035)
	node.drive({"x": f["x"], "t": f["life"], "face": f["face"], "state": "idle"})


# ------------------------------------------------------------------ tuffi e tiri
func _seen(f: Dictionary) -> bool:
	return f["state"] != "gone" and absf(float(f["x"]) - center) < HALF and float(f["h"]) < 9.5


func _attacks(dt: float) -> void:
	var rng := play.rng
	var flock := _flock()
	dive_t -= dt
	if dive_t <= 0.0:
		dive_t = rng.randf_range(2.2, 4.0)
		var bats := flock.filter(func(f): return f["kind"] == "bat" and _seen(f) and float(f["dive"]) <= 0.0)
		if not bats.is_empty():
			_aim_dive(bats[rng.randi() % bats.size()], 0.9)
	fire_t -= dt
	if fire_t > 0.0:
		return
	fire_t = rng.randf_range(0.6, 1.3) if state == "waves" else 1.0
	var eyes := flock.filter(func(f): return f["kind"] in ["occhio", "occhio_grosso", "teschio"] and _seen(f) and float(f["h"]) > 2.0)
	if eyes.is_empty():
		return
	var f: Dictionary = eyes[rng.randi() % eyes.size()]
	var from := Vector2(float(f["x"]), float(f["h"]) + 0.8)
	if f["kind"] == "occhio_grosso":
		play._shoot("lacrima", from, Vector2(0.0, -4.0), 9.0, f["dmg"])
		return
	var way := play.straight(from, Vector2(play.x, play.h + 1.0)).normalized()
	for a: float in ([-0.25, 0.0, 0.25] if f["kind"] == "teschio" else [0.0]):
		play._shoot("sguardo", from, way.rotated(a) * 6.5, 0.0, f["dmg"])


# ------------------------------------------------------------------ il Millennium Falcon di passaggio: colpirlo vale una fiala
func _update_ship(dt: float) -> void:
	if ship == null:
		ship_t -= dt
		if ship_t > 0.0:
			return
		ship_t = 19.0
		ship_x = center - HALF - 3.0
		ship = play._mesh_node(W3DBuilder.new())
		ship.add_child(play.sk.disegno_figura("falcon"))
	ship_x += 4.0 * dt
	ship.position = play.node_pos(ship_x, 9.0)
	# di fianco e rollato: si vede la pancia, mai il dorso
	var way := play.road.heading(ship_x * Game.TS)
	var toward := play.road.toward()
	var nose := Vector3(way.x, 0.0, way.y)
	var up := Vector3.UP * cos(0.6) - Vector3(toward.x, 0.0, toward.y) * sin(0.6)
	ship.basis = Basis.looking_at(nose, up)
	for s: Dictionary in play.shots:
		var p: Vector2 = s["p"]
		if absf(p.x - ship_x) < 1.8 and absf(p.y - 9.0) < 0.9:
			s["t"] = 0.0
			play.burst(ship_x, 9.0, Color(0.4, 0.5, 0.25), 24, 1.0, 0.2)
			play.main.player.flasks += 1
			play.main.say("UNA FIALA")
			play.main.snd("level")
			_drop(ship)
			ship = null
			return
	if ship_x > center + HALF + 3.0:
		_drop(ship)
		ship = null


# ------------------------------------------------------------------ la balena e le petunie
func _start_fall() -> void:
	state = "fall"
	t = 0.0
	landed = false
	_drop(ship)
	ship = null
	for b: Dictionary in play.bolts:
		b["t"] = 0.0
	whale = play._mesh_node(W3DBuilder.new())
	whale.add_child(play.sk.disegno_figura("balena"))
	pot = play._mesh_node(W3DBuilder.new())
	pot.add_child(play.sk.disegno_figura("petunie"))
	_update_fall()


func _update_fall() -> void:
	var k := clampf(t / 2.8, 0.0, 1.0)
	var wx := center - 2.0
	var px := center + 4.5
	var toward := play.road.toward()
	var way := play.road.heading(wx * Game.TS)
	# la balena di profilo, di tre quarti verso chi gioca
	var look := (way * -1.0 + toward * 0.5).normalized()
	whale.position = play.node_pos(wx, lerpf(15.0, 0.0, k * k))
	whale.basis = Basis(Vector3.UP, atan2(-look.x, -look.y)) * Basis(Vector3.RIGHT, (1.0 - k) * 0.35)
	pot.position = play.node_pos(px, maxf(0.0, lerpf(18.0, 0.0, k * k)))
	pot.basis = Basis(Vector3.UP, atan2(-toward.x, -toward.y)) * Basis(Vector3.FORWARD, (1.0 - k) * 2.5)
	if k >= 1.0 and not landed:
		landed = true
		play.shake = 1.0
		play.burst(wx, 0.4, Color(0.3, 0.25, 0.2), 50, 1.6, 0.25)
		play.burst(px, 0.3, Color(0.6, 0.35, 0.22), 18, 1.0, 0.15)
		play.main.snd("slam")


# ------------------------------------------------------------------ la dissolvenza e il tratto saltato
func _veil_up() -> void:
	landed = true      # in "out": vero = ancora da spostare
	veil = CanvasLayer.new()
	veil.layer = 40
	var r := ColorRect.new()
	r.color = Color(0, 0, 0, 0)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.add_child(r)
	play.main.add_child(veil)


func _unveil() -> void:
	if veil != null:
		veil.queue_free()
		veil = null


func _move_on() -> void:
	_drop(whale)
	_drop(pot)
	whale = null
	pot = null
	play.main.persist["stormo"] = true
	play.jump_to(play.start_x + (play.length - play.start_x) * RESUME)


func shutdown() -> void:
	_unveil()
