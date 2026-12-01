class_name ClimbBoss
extends RefCounted
## IL CAMPANARO: il duello in piano sulla vetta del Campanile. Qui ci sono solo le regole (la vista e' climb_summit.gd).
## Il piano ha x da sinistra a destra e z verso chi gioca; il custode sta aggrappato oltre il bordo lontano (z minima).
## Unita' = cubi delle figure. Si rompono le due MANETTE (quando una mano resta piantata a terra), poi crolla e il
## VOLTO si apre. Gli eventi hanno la forma [nome, x, z, valore].

const SHACKLE_HP := 11.0
const FACE_HP := 48.0
const MAX_HP := SHACKLE_HP * 2.0 + FACE_HP
const SOULS := 2600

const LEFT := -104.0
const RIGHT := 104.0
const FAR := -52.0              # piu' in la' c'e' il suo busto
const NEAR := 76.0
const START := Vector2(0.0, 62.0)
const JAR := Vector2(0.0, 8.0)  # dove resta il fulmine quando cade

const RUN := 66.0
const JUMP := 70.0
const GRAV := 170.0
const DASH_SPEED := 160.0
const DASH_TIME := 0.26
const DASH_COST := 22.0
const DASH_WAIT := 0.85
const BOLT_SPEED := 190.0
const CAST_EVERY := 0.34

const SLAM_TEL := 0.92
const SLAM_LOCK := 0.62         # fin qui il cerchio insegue l'eroe (e anticipa dove sta andando), poi si ferma
const SLAM_FALL := 0.13
const SLAM_RADIUS := 25.0
const STUCK_TIME := 1.55
const CHAIN_GAP := 0.22         # fra i due schianti di fila
const SWEEP_TEL := 0.98
const SWEEP_TIME := 0.72
const SWEEP_WIDTH := 15.0
const SWEEP_LOW := 8.0          # sotto questa quota la spazzata prende
const TOLL_TEL := 0.95
const TOLL_TIME := 2.4
const WAVE_SPEED := 122.0
const WAVE_FROM := Vector2(0.0, -66.0)
const COLLAPSE_TIME := 3.5
# l'ingresso: una mano spunta da sotto e si aggrappa, poi l'altra, infine si tira su
const GRIP_AT := [0.8, 2.4]     # quando comincia a salire ciascuna mano
const GRIP_TIME := 1.25
const PULL_AT := 4.2
const ROAR_AT := 6.6
const RISE_TIME := 7.6

const REST := [Vector3(-66.0, 9.0, -20.0), Vector3(74.0, 9.0, -42.0)]      # dove poggiano i palmi
const WRIST := [Vector3(-8.0, 9.0, -11.0), Vector3(10.0, 9.0, -9.0)]
const BELL_AT := Vector3(147.0, 62.0, -59.0)

var r                           # ClimbRules, senza tipo per non chiudere il riferimento circolare
var state := "sleep"            # sleep, rise, idle, slam_tel, slam, stuck, back, sweep_tel, sweep, toll_tel, toll, collapse, dead
var state_t := 0.0
var cool := 0.0
var phase := 1
var pattern := 0
var side := 1                   # la mano che agisce: 0 sinistra, 1 destra
var shackles := [SHACKLE_HP, SHACKLE_HP]
var face_hp := FACE_HP
var hp := MAX_HP
var max_hp := MAX_HP
var hurt_flash := 0.0
var dead_t := 0.0
var since_collapse := 0
var target := Vector2.ZERO      # il punto del prossimo schianto
var hands: Array = [REST[0], REST[1]]
var waves: Array = []           # {r, delay, hit}
var bolts: Array = []           # {p: Vector3, v: Vector3, life}
var swept := false
var chain := 0                  # attacchi ancora da fare di fila
var tel_time := SWEEP_TEL       # la carica della spazzata cambia ogni volta: il salto non si impara a memoria
var since_slam := 0
var last_kind := ""
var hero_vel := Vector2.ZERO
var got_bolt := false
var p := {}                     # l'eroe sulla vetta


func _init(rules) -> void:
	r = rules
	reset()


func reset() -> void:
	state = "sleep"
	state_t = 0.0
	cool = 0.0
	phase = 1
	pattern = 0
	side = 1
	shackles = [SHACKLE_HP, SHACKLE_HP]
	face_hp = FACE_HP
	hp = MAX_HP
	hurt_flash = 0.0
	dead_t = 0.0
	since_collapse = 0
	hands = [REST[0], REST[1]]
	waves.clear()
	bolts.clear()
	swept = false
	got_bolt = false
	chain = 0
	since_slam = 0
	last_kind = ""
	hero_vel = Vector2.ZERO
	p = {"x": START.x, "z": START.y, "y": 0.0, "vy": 0.0, "face": 1.0, "walk": 0.0, "moving": false, "cast": 0.0, "cd": 0.0,
			"dash": 0.0, "dash_cd": 0.0, "dir": Vector2(0, -1)}


## il duello e' in corso (o il custode sta cadendo, e poi resta il fulmine da prendere)
func active() -> bool:
	return state != "sleep"


func engaged() -> bool:
	return state != "sleep" and state != "dead"


func defeated() -> bool:
	return state == "dead" and dead_t >= 2.0


func face_open() -> bool:
	return state == "collapse" and state_t > 0.8 and state_t < COLLAPSE_TIME - 0.5


func face_pos() -> Vector3:
	return Vector3(0.0, 31.0, -24.0)


func wrist_of(i: int) -> Vector3:
	return (hands[i] as Vector3) + (WRIST[i] as Vector3)


func shackle_pos(i: int) -> Vector3:
	return wrist_of(i)


## il palmo durante l'ingresso: sale da dietro il bordo, si inarca e cala ad artigliare il tetto
func _grip(i: int, at: float) -> Vector3:
	var way := -1.0 if i == 0 else 1.0
	var below := Vector3(way * 70.0, -105.0, -112.0)
	var high := Vector3(way * 82.0, 66.0, -70.0)
	var k := (at - float(GRIP_AT[i])) / GRIP_TIME
	if k <= 0.0:
		return below
	if k < 0.66:
		return below.lerp(high, smoothstep(0.0, 1.0, k / 0.66))
	var slap := clampf((k - 0.66) / 0.34, 0.0, 1.0)
	return high.lerp(REST[i], slap * slap)


func _crossed(moment: float, dt: float) -> bool:
	return state_t >= moment and state_t - dt < moment


## quello che si puo' colpire adesso: i dardi lo cercano da soli. INF = niente
func weak_point() -> Vector3:
	if face_open():
		return face_pos()
	if state == "stuck" and float(shackles[side]) > 0.0:
		return shackle_pos(side)
	return Vector3.INF


func start() -> void:
	if state != "sleep":
		return
	_go("rise")
	hands = [_grip(0, 0.0), _grip(1, 0.0)]
	_emit("boss_sveglia", 0.0, FAR)


func force_defeat() -> void:
	hp = 0.0
	face_hp = 0.0
	shackles = [0.0, 0.0]
	state = "dead"
	dead_t = 3.0
	waves.clear()


func _emit(what: String, x: float, z: float, value := 0) -> void:
	r.emit(what, x, z, value)


func _go(next: String) -> void:
	state = next
	state_t = 0.0


func _speed() -> float:
	return 1.0 if phase == 1 else 1.14


func _both_broken() -> bool:
	return float(shackles[0]) <= 0.0 and float(shackles[1]) <= 0.0


# ------------------------------------------------------------------ un passo
## inp: dir e depth (-1..1), jump e dash (appena premuti), fire
func step(dt: float, inp: Dictionary, vitals = null) -> void:
	if state == "sleep":
		return
	hurt_flash = maxf(0.0, hurt_flash - dt)
	state_t += dt
	_hero(dt, inp, vitals)
	_bolts(dt)
	if state == "dead":
		dead_t += dt
		for i in 2:
			hands[i] = (hands[i] as Vector3).lerp((REST[i] as Vector3) + Vector3(0, -90, -30), 1.0 - exp(-dt * 1.6))
		if defeated() and not got_bolt and Vector2(p["x"], p["z"]).distance_to(JAR) < 12.0:
			got_bolt = true
		return
	if r.h["state"] == "dead":
		return
	match state:
		"rise":
			for i0 in 2:
				hands[i0] = _grip(i0, state_t)
				if _crossed(float(GRIP_AT[i0]) + GRIP_TIME, dt):
					_emit("boss_presa", (REST[i0] as Vector3).x, (REST[i0] as Vector3).z, i0)
			if _crossed(PULL_AT, dt):
				_emit("boss_tira", 0.0, FAR)
			if _crossed(ROAR_AT, dt):
				_emit("boss_urlo", 0.0, FAR)
			if state_t >= RISE_TIME:
				_go("idle")
				cool = 0.9
		"idle":
			_settle(dt)
			cool -= dt
			if cool <= 0.0:
				_choose()
		"slam_tel":
			if state_t < SLAM_LOCK / _speed():
				var ahead := Vector2(p["x"], p["z"]) + hero_vel * 0.3
				target = Vector2(clampf(ahead.x, LEFT + 6.0, RIGHT - 6.0), clampf(ahead.y, FAR + 10.0, NEAR - 2.0))
			var k := smoothstep(0.0, 1.0, state_t / (SLAM_TEL / _speed()))
			hands[side] = (REST[side] as Vector3).lerp(_raised(), k)
			_settle_other(dt)
			if state_t >= SLAM_TEL / _speed():
				_go("slam")
		"slam":
			var down := Vector3(target.x, 9.0, target.y)
			hands[side] = _raised().lerp(down, minf(1.0, state_t / SLAM_FALL))
			_settle_other(dt)
			if state_t >= SLAM_FALL:
				hands[side] = down
				_emit("boss_slam", target.x, target.y)
				if Vector2(p["x"], p["z"]).distance_to(target) < SLAM_RADIUS and float(p["y"]) < 14.0:
					_hurt_hero(34)
				_go("stuck")
		"stuck":
			_settle_other(dt)
			var other := 1 - side
			if chain > 0 and state_t >= CHAIN_GAP:      # subito l'altra mano
				chain -= 1
				side = other
				target = Vector2(p["x"], p["z"])
				_go("slam_tel")
				_emit("boss_carica", target.x, target.y)
			elif chain <= 0 and state_t >= STUCK_TIME / _speed():
				_go("back")
		"back":
			_settle(dt)
			if state_t >= 0.45:
				_after_attack(0.3)
		"sweep_tel":
			var k2 := smoothstep(0.0, 1.0, state_t / tel_time)
			hands[side] = (REST[side] as Vector3).lerp(sweep_point(0.0), k2)
			_settle_other(dt)
			if state_t >= tel_time:
				swept = false
				_go("sweep")
				_emit("boss_spazzata", 0.0, 0.0)
		"sweep":
			var k3 := smoothstep(0.0, 1.0, state_t / (SWEEP_TIME / _speed()))
			var at := sweep_point(k3)
			hands[side] = at
			_settle_other(dt)
			var tip := Vector2(at.x, at.z)
			var near := Geometry2D.get_closest_point_to_segment(Vector2(p["x"], p["z"]), SWEEP_PIVOT.lerp(tip, SWEEP_ROOT), tip)
			if not swept and near.distance_to(Vector2(p["x"], p["z"])) < SWEEP_WIDTH and float(p["y"]) < SWEEP_LOW and float(p["dash"]) <= 0.0:
				swept = true
				_hurt_hero(30)
			if state_t >= SWEEP_TIME / _speed():
				if chain > 0:      # il ritorno con l'altra mano
					chain -= 1
					side = 1 - side
					tel_time = rng_range(0.5, 0.75)
					_go("sweep_tel")
					_emit("boss_carica_spazzata", 0.0, 0.0)
				else:
					_go("back")
		"toll_tel":
			var k4 := smoothstep(0.0, 1.0, state_t / (TOLL_TEL / _speed()))
			hands[1] = (REST[1] as Vector3).lerp(BELL_AT + Vector3(-34.0, 44.0, 6.0), k4)
			if state_t >= TOLL_TEL / _speed():
				_go("toll")
				# onde a distanze sempre diverse, ma mai tali da arrivare mentre si sta ancora ricadendo: ognuna ha il suo salto
				waves = [{"r": 0.0, "delay": 0.1, "hit": false}]
				var after := 0.1
				for i3 in (2 if phase == 1 else 3):
					after += rng_range(0.9, 1.22)
					waves.append({"r": 0.0, "delay": after, "hit": false})
				_emit("boss_rintocco", WAVE_FROM.x, WAVE_FROM.y)
		"toll":
			hands[1] = (hands[1] as Vector3).lerp(BELL_AT + Vector3(-7.0, 0.0, 3.0), 1.0 - exp(-dt * 24.0))
			if state_t >= TOLL_TIME and waves.all(func(w5): return float(w5["delay"]) <= 0.0):
				_go("back")
		"collapse":
			for i2 in 2:
				hands[i2] = (hands[i2] as Vector3).lerp(Vector3(-76.0 if i2 == 0 else 76.0, 8.0, -6.0), 1.0 - exp(-dt * 7.0))
			if state_t >= COLLAPSE_TIME:
				since_collapse = 0
				_go("back")
	_waves(dt)


func rng_range(a: float, b: float) -> float:
	return r.rng.randf_range(a, b)


func _raised() -> Vector3:
	return Vector3(target.x * 0.5 + (-25.0 if side == 0 else 25.0), 112.0, -40.0)


## la mano che non attacca torna al suo posto; durante la spazzata si alza per lasciar passare l'altra
func _settle_other(dt: float) -> void:
	var i := 1 - side
	var spot: Vector3 = REST[i]
	if state == "sweep_tel" or state == "sweep":
		spot += Vector3(26.0 if i == 1 else -26.0, 66.0, -24.0)
	hands[i] = (hands[i] as Vector3).lerp(spot, 1.0 - exp(-dt * 9.0))


func _settle(dt: float) -> void:
	for i in 2:
		hands[i] = (hands[i] as Vector3).lerp(REST[i], 1.0 - exp(-dt * 6.0))


const SWEEP_PIVOT := Vector2(0.0, -70.0)
const SWEEP_ROOT := 0.2          # quanta parte del braccio, dalla spalla, non colpisce


## il giro della mano: arriva fino al bordo vicino della piattaforma, non c'e' un posto al riparo
func sweep_point(k: float, which := -1) -> Vector3:
	var a := lerpf(PI * 0.97, 0.06, k)
	var x := cos(a) * 106.0
	return Vector3(x if (side if which < 0 else which) == 0 else -x, 12.0, -55.0 + sin(a) * 134.0)


func _after_attack(pause: float) -> void:
	since_collapse += 1
	if _both_broken() and since_collapse >= 3:
		_collapse()
		return
	_go("idle")
	cool = pause / _speed()


func _collapse() -> void:
	waves.clear()
	_go("collapse")
	_emit("boss_aperto", face_pos().x, face_pos().z)


## a caso, ma lo schianto (l'occasione di colpire le manette) torna almeno ogni tre mosse e il rintocco non si ripete
func _choose() -> void:
	var roll: float = r.rng.randf()
	var kind := "slam" if roll < 0.42 else ("sweep" if roll < 0.75 else "toll")
	if pattern == 0 or since_slam >= 2:
		kind = "slam"
	elif kind == "toll" and last_kind == "toll":
		kind = "sweep"
	pattern += 1
	last_kind = kind
	since_slam = 0 if kind == "slam" else since_slam + 1
	side = 0 if float(p["x"]) < 0.0 else 1
	if kind == "slam" and float(shackles[side]) <= 0.0 and float(shackles[1 - side]) > 0.0:
		side = 1 - side
	chain = 0
	match kind:
		"slam":
			if phase == 2 or r.rng.randf() < 0.35:
				chain = 1
				if float(shackles[1 - side]) > 0.0:      # l'ultima, quella che resta a terra, ha ancora la manetta
					side = side
			target = Vector2(p["x"], p["z"])
			_go("slam_tel")
			_emit("boss_carica", target.x, target.y)
		"sweep":
			if r.rng.randf() < (0.65 if phase == 2 else 0.3):
				chain = 1
			tel_time = rng_range(0.78, 1.2) / _speed()
			_go("sweep_tel")
			_emit("boss_carica_spazzata", 0.0, 0.0)
		"toll":
			_go("toll_tel")
			_emit("boss_carica_rintocco", BELL_AT.x, BELL_AT.z)


func _waves(dt: float) -> void:
	for w: Dictionary in waves:
		if float(w["delay"]) > 0.0:
			w["delay"] = float(w["delay"]) - dt
			continue
		w["r"] = float(w["r"]) + WAVE_SPEED * _speed() * dt
		if not bool(w["hit"]) and absf(Vector2(p["x"], p["z"]).distance_to(WAVE_FROM) - float(w["r"])) < 6.0 and float(p["y"]) < 9.0 and float(p["dash"]) <= 0.0:
			w["hit"] = true
			_hurt_hero(25)
	waves = waves.filter(func(w2): return float(w2["r"]) < 200.0)


func _hurt_hero(percent: int) -> void:
	if r.h["state"] == "dead" or float(r.h["inv"]) > 0.0 or float(p["dash"]) > 0.0:
		return
	r.h["inv"] = 0.75
	_emit("male", p["x"], p["z"], percent)


# ------------------------------------------------------------------ l'eroe sulla vetta
func _hero(dt: float, inp: Dictionary, vitals) -> void:
	r.h["inv"] = maxf(0.0, float(r.h["inv"]) - dt)
	if r.h["state"] == "dead":
		return
	var move := Vector2(float(inp.get("dir", 0.0)), float(inp.get("depth", 0.0)))
	if move.length() > 1.0:
		move = move.normalized()
	if move.length() < 0.25:
		move = Vector2.ZERO
	p["moving"] = move != Vector2.ZERO
	if move != Vector2.ZERO:
		p["dir"] = move.normalized()
		if absf(move.x) > 0.2:
			p["face"] = signf(move.x)
	p["dash_cd"] = maxf(0.0, float(p["dash_cd"]) - dt)
	p["dash"] = maxf(0.0, float(p["dash"]) - dt)
	if bool(inp.get("dash", false)) and float(p["dash_cd"]) <= 0.0 and float(p["y"]) <= 0.0 and (vitals == null or vitals.spend(DASH_COST)):
		p["dash"] = DASH_TIME
		p["dash_cd"] = DASH_WAIT
	var speed: Vector2 = (p["dir"] as Vector2) * DASH_SPEED if float(p["dash"]) > 0.0 else move * RUN
	hero_vel = move * RUN
	p["x"] = clampf(float(p["x"]) + speed.x * dt, LEFT, RIGHT)
	p["z"] = clampf(float(p["z"]) + speed.y * dt, FAR, NEAR)
	if speed != Vector2.ZERO:
		p["walk"] = float(p["walk"]) + dt
	if bool(inp.get("jump", false)) and float(p["y"]) <= 0.0:
		p["vy"] = JUMP
	if float(p["y"]) > 0.0 or float(p["vy"]) > 0.0:
		p["vy"] = float(p["vy"]) - GRAV * dt
		p["y"] = maxf(0.0, float(p["y"]) + float(p["vy"]) * dt)
		if float(p["y"]) <= 0.0:
			p["vy"] = 0.0
	p["cast"] = maxf(0.0, float(p["cast"]) - dt)
	p["cd"] = maxf(0.0, float(p["cd"]) - dt)
	if bool(inp.get("fire", false)) and float(p["cd"]) <= 0.0:
		p["cd"] = CAST_EVERY
		p["cast"] = 0.24
		var from := Vector3(p["x"], float(p["y"]) + 13.0, p["z"])
		var aim := weak_point()
		var way := (aim - from).normalized() if aim != Vector3.INF else Vector3(0, 0.05, -1).normalized()
		if absf(way.x) > 0.25:
			p["face"] = signf(way.x)
		bolts.append({"p": from, "v": way * BOLT_SPEED, "life": 1.3})
		_emit("magia", from.x, from.z)


func _bolts(dt: float) -> void:
	for b: Dictionary in bolts:
		var at: Vector3 = b["p"]
		var next: Vector3 = at + (b["v"] as Vector3) * dt
		b["p"] = next
		b["life"] = float(b["life"]) - dt
		var weak := weak_point()
		if weak != Vector3.INF and Geometry3D.get_closest_point_to_segment(weak, at, next).distance_to(weak) < (15.0 if face_open() else 12.0):
			b["life"] = 0.0
			_hit(weak)
		elif engaged() and next.z < FAR - 10.0 and absf(next.x) < 62.0:
			b["life"] = 0.0           # saio, ferro e cappuccio rimandano indietro le scintille
			_emit("boss_parato", next.x, next.z, int(next.y))
	bolts = bolts.filter(func(x): return float(x["life"]) > 0.0)


func _hit(at: Vector3) -> void:
	hurt_flash = 0.16
	var open := face_open()
	var damage := 3.0 if open else 2.0
	if open:
		face_hp = maxf(0.0, face_hp - damage)
	else:
		shackles[side] = maxf(0.0, float(shackles[side]) - damage)
	hp = float(shackles[0]) + float(shackles[1]) + face_hp
	_emit("boss_colpito", at.x, at.z, int(damage))
	if not open and float(shackles[side]) <= 0.0:
		_emit("boss_manetta", at.x, at.z, side)
		if _both_broken():
			_collapse()
		else:
			_go("back")
	if hp <= MAX_HP * 0.5 and phase == 1:
		phase = 2
		_emit("boss_furia", 0.0, FAR)
	if face_hp <= 0.0:
		_die()


func _die() -> void:
	face_hp = 0.0
	hp = 0.0
	_go("dead")
	dead_t = 0.0
	waves.clear()
	_emit("boss_morto", 0.0, -30.0, SOULS)


# ------------------------------------------------------------------ il giocatore delle prove
func think() -> Dictionary:
	var inp := {"dir": 0.0, "depth": 0.0, "jump": false, "dash": false, "fire": false, "flask": false, "up": false, "down": false, "use": false}
	var me := Vector2(p["x"], p["z"])
	var goal := Vector2(0.0, 44.0)
	if state == "dead":
		goal = JAR
	elif state == "slam_tel" or state == "slam":
		var away := me - target
		if state == "slam" or state_t > SLAM_LOCK / _speed():
			if away.length() < SLAM_RADIUS + 5.0:      # il cerchio si e' fermato: si rotola via
				var out := Vector2(-1.0 if me.x > 0.0 else 1.0, 0.15)
				inp["dash"] = true
				inp["dir"] = out.x
				inp["depth"] = out.y
				return inp
			goal = me
		else:
			goal = me + Vector2(20.0 if sin(r.t * 2.0) > 0.0 else -20.0, 0.0)
	elif state == "stuck" and weak_point() != Vector3.INF:
		var w := weak_point()
		goal = Vector2(w.x * 0.8, minf(NEAR - 4.0, w.z + 46.0))
		inp["fire"] = true
	elif state == "collapse":
		goal = Vector2(0.0, 30.0)
		inp["fire"] = true
	elif state == "sweep":
		var h: Vector3 = hands[side]
		var tip := Vector2(h.x, h.z)
		# si salta guardando dove sara' la mano fra un quarto di secondo
		for ahead: float in [0.14, 0.2, 0.26]:
			var soon := sweep_point(smoothstep(0.0, 1.0, (state_t + ahead) / (SWEEP_TIME / _speed())))
			var to_tip := Vector2(soon.x, soon.z)
			if me.distance_to(Geometry2D.get_closest_point_to_segment(me, SWEEP_PIVOT.lerp(to_tip, SWEEP_ROOT), to_tip)) < SWEEP_WIDTH:
				inp["jump"] = true
	for w2: Dictionary in waves:
		var gap := me.distance_to(WAVE_FROM) - float(w2["r"])
		if float(w2["delay"]) <= 0.0 and gap > 20.0 and gap < 38.0:
			inp["jump"] = true
	var to := goal - me
	if to.length() > 3.0:
		inp["dir"] = to.normalized().x
		inp["depth"] = to.normalized().y
	return inp
