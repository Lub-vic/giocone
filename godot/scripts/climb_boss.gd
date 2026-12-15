class_name ClimbBoss
extends RefCounted
## GIGOWATT: il duello in piano sulla vetta del Campanile (regole; la vista e' climb_summit.gd, la figura climb_gigowatt.gd).
## Il piano ha x da sinistra a destra e z verso chi gioca. Gigowatt e' la campana grande: un colosso che pende con quattro
## catene dalla trave della cella campanaria, sopra il bordo lontano del tetto. Le mani non toccano mai il tetto.
## Mosse: chiama il FULMINE indicando l'eroe (cerchio che insegue e poi si ferma), il PENDOLO (oscilla e le gambe spazzano
## una fascia del tetto), il RINTOCCO (si cala, suona: onde da saltare; mentre si scarica gli ISOLATORI che reggono le
## catene sono scoperti). Rotti i quattro isolatori lo regge solo la corrente: l'ultimo fulmine lo spegne e precipita.
## Unita' = cubi delle figure. Gli eventi hanno la forma [nome, x, z, valore].

const INS_N := 4
const INS_HP := 16.0
const MAX_HP := INS_HP * INS_N
const SOULS := 2600

const LEFT := -104.0
const RIGHT := 104.0
const FAR := -52.0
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

# il fulmine chiamato col dito (i nomi "slam" restano quelli del vecchio schianto: stessi segnali a terra)
const SLAM_TEL := 1.0
const SLAM_LOCK := 0.66         # fin qui il cerchio insegue l'eroe (e anticipa dove sta andando), poi si ferma
const SLAM_FALL := 0.1
const SLAM_RADIUS := 25.0
const CHAIN_GAP := 0.3
# il pendolo
const SWEEP_TEL := 1.05
const SWEEP_TIME := 2.7         # avanti, un attimo fermo, indietro
const SWING := 0.5              # quanto oscilla in avanti (radianti)
const BACK := -0.34             # al ritorno passa oltre il riposo, all'indietro
const FORTH := 0.45             # la parte del pendolo che e' andata (il resto e' ritorno)
const SWAY_K := 5.5             # il dondolio libero: richiamo...
const SWAY_C := 0.75            # ...e smorzamento (poche oscillazioni, sempre piu' piccole)
const BAND_W := 44.0            # mezza larghezza della fascia spazzata dalle gambe
const FEET_HIT := 15.0
const SWEEP_LOW := 8.0          # sotto questa quota le gambe prendono: si salta
# il rintocco e la scarica
const TOLL_TEL := 1.0
const TOLL_TIME := 0.5
const OPEN_TIME := 3.9           # la finestra per colpire (era 4,3)
const HIT_SLAM := 38            # danno in percentuale (erano 34, 30, 25)
const HIT_SWEEP := 34
const HIT_WAVE := 28
const LOWER := 46.0             # di quanto si cala sulle catene per suonare
const WAVE_SPEED := 122.0
const WAVE_FROM := Vector2(0.0, -66.0)
const COLLAPSE_TIME := 3.4      # il cortocircuito
const FURY_TIME := 1.4          # sovraccarico a meta' vita: spettacolo, nessun danno
const FURY_WAVE_SPEED := 1.2    # ultima onda della fase 2
const FURY_WAVE_GAP := 1.2      # distacco minimo dalla precedente
const COMBO_TEL := 0.85         # avviso minimo del pendolo nella combinazione
const COMBO_FIRST_TEL := 1.15   # prima combinazione dopo la furia: insegna il ritmo
# l'ingresso: appeso spento come una campana, il fulmine lo sveglia, le catene lo calano, apre gli occhi
const PULL_AT := 3.0
const ROAR_AT := 6.6
const RISE_TIME := 7.6
const HAUL := 80.0              # quanto sta piu' in alto prima di calarsi

# la cella campanaria: la trave da cui pende e la lunghezza da li' alla bocca della campana
const PIVOT := Vector3(0.0, 340.0, -80.0)
const HANG := 220.0
## gli isolatori, nel corpo (origine = bocca della campana, y in su, z verso chi gioca): spalle e corona
## (4 dic: i due centrali abbassati sulla spalla della campana, prima erano sospesi sopra il bronzo)
const INS := [Vector3(-70.0, 112.0, 0.0), Vector3(70.0, 112.0, 0.0), Vector3(-28.0, 105.0, 18.0), Vector3(28.0, 105.0, 18.0)]
const HEART := Vector3(0.0, -34.0, 14.0)
const ROD_TIP := Vector3(0.0, 205.0, 10.0)
# compatibilita' con chi conosceva il vecchio custode (cutscene di ingresso, anteprime)
const REST := [Vector3(-66.0, 9.0, -20.0), Vector3(74.0, 9.0, -42.0)]
const GRIP_AT := [0.8, 2.4]

var r                           # ClimbRules, senza tipo per non chiudere il riferimento circolare
var state := "sleep"            # sleep, rise, idle, slam_tel, slam, sweep_tel, sweep, toll_tel, toll, open, back, fury, collapse, dead
var state_t := 0.0
var cool := 0.0
var phase := 1
var pattern := 0
var fury_pending := false       # meta' vita durante "open": prima il giocatore finisce la sua finestra
var force_combo := false        # dopo la furia: Pendolo -> Fulmine garantito
var combo_first := false        # primo avviso piu' lungo, per insegnare la combinazione
var combo_sweep := false        # il pendolo corrente deve concatenare il fulmine
var side := 0                   # l'isolatore che i dardi cercano
var shackles: Array = []        # vita dei quattro isolatori (il nome resta quello delle vecchie manette)
var hp := MAX_HP
var max_hp := MAX_HP
var hurt_flash := 0.0
var dead_t := 0.0
var target := Vector2.ZERO      # dove cadra' il prossimo fulmine
var band_x := 0.0               # il centro della fascia del pendolo
var swing := 0.0                # oscillazione attuale (radianti, in avanti positiva)
var swing_v := 0.0              # la sua velocita': finito il pendolo dondola ancora e si smorza, non si ferma di colpo
var drop := 0.0                 # di quanto e' calato sulle catene (negativo = piu' in alto)
var hands: Array = [REST[0], REST[1]]
var waves: Array = []           # {r, delay, hit}
var bolts: Array = []           # {p: Vector3, v: Vector3, life}
var swept := false
var chain := 0                  # attacchi ancora da fare di fila
var tel_time := SWEEP_TEL       # l'avviso del pendolo cambia ogni volta: il salto non si impara a memoria
var since_toll := 0
var last_kind := ""
var toll_gap := 2               # dopo quante mosse torna il rintocco: cambia ogni volta, cosi' la finestra non arriva a ritmo fisso
var chain_gap := CHAIN_GAP      # la pausa fra due fulmini di fila, a caso
var hero_vel := Vector2.ZERO
var got_bolt := false
var strikes: Array = []         # fulmini appena caduti, per la vista: [x, y, z, eta']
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
	fury_pending = false
	force_combo = false
	combo_first = false
	combo_sweep = false
	side = 0
	shackles = []
	for i in INS_N:
		shackles.append(INS_HP)
	hp = MAX_HP
	hurt_flash = 0.0
	dead_t = 0.0
	swing = 0.0
	swing_v = 0.0
	drop = -HAUL
	hands = [REST[0], REST[1]]
	waves.clear()
	bolts.clear()
	strikes.clear()
	swept = false
	got_bolt = false
	chain = 0
	since_toll = 0
	toll_gap = 2
	chain_gap = CHAIN_GAP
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


# ------------------------------------------------------------------ dove sta il corpo
## la bocca della campana nel mondo del tetto, e come e' girato il corpo (l'oscillazione e' attorno alla trave)
func body_origin() -> Vector3:
	var reach := HANG + drop
	return PIVOT + Vector3(0.0, -reach * cos(swing), reach * sin(swing))


func body_basis() -> Basis:
	return Basis(Vector3.RIGHT, -swing)


func body_point(local: Vector3) -> Vector3:
	return body_origin() + body_basis() * local


## il cuore (il batacchio che pende dalla bocca): ci si mira quando non c'e' niente da colpire
func face_pos() -> Vector3:
	return body_point(HEART)


func face_open() -> bool:
	return false


func shackle_pos(i: int) -> Vector3:
	return body_point(INS[clampi(i, 0, INS_N - 1)])


func wrist_of(i: int) -> Vector3:
	return hands[i]


func rod_tip() -> Vector3:
	return body_point(ROD_TIP)


func insulator_whole(i: int) -> bool:
	return float(shackles[i]) > 0.0


## dove poggiano le gambe nel pendolo: la z dei piedi (che scorrono sul tetto) da 0 a 1 di andata e ritorno
## solo all'andata: le gambe stese spazzano il tetto. Al ritorno le ritrae (e non colpisce)
func feet_z() -> float:
	if state != "sweep":
		return -200.0
	var k := state_t / (SWEEP_TIME / _speed())
	if k >= FORTH:
		return -200.0
	return lerpf(-96.0, NEAR + 12.0, smoothstep(0.0, 1.0, k / FORTH))


## quanto vale il pendolo all'andata (0..FORTH) e al ritorno, che passa oltre il riposo all'indietro (BACK)
func _sweep_swing(k: float) -> float:
	if k < FORTH:
		return lerpf(-0.14, SWING, smoothstep(0.0, 1.0, k / FORTH))
	return lerpf(SWING, BACK, smoothstep(0.0, 1.0, (k - FORTH) / (1.0 - FORTH)))


func _crossed(moment: float, dt: float) -> bool:
	return state_t >= moment and state_t - dt < moment


## quello che si puo' colpire adesso: i dardi lo cercano da soli. INF = niente
func weak_point() -> Vector3:
	if state == "open" and insulator_whole(side):
		return shackle_pos(side)
	return Vector3.INF


func start() -> void:
	if state != "sleep":
		return
	_go("rise")
	drop = -HAUL
	_emit("boss_sveglia", 0.0, FAR)


func force_defeat() -> void:
	hp = 0.0
	for i in INS_N:
		shackles[i] = 0.0
	state = "dead"
	dead_t = 3.0
	waves.clear()


func _emit(what: String, x: float, z: float, value := 0) -> void:
	r.emit(what, x, z, value)


func _go(next: String) -> void:
	state = next
	state_t = 0.0


func _speed() -> float:
	# La fase 2 non accorcia la finestra "open" gia' guadagnata dal giocatore.
	return 1.0 if phase == 1 or fury_pending else 1.14


func _start_fury() -> void:
	fury_pending = false
	force_combo = true
	combo_first = true
	combo_sweep = false
	waves.clear()
	_go("fury")
	_emit("boss_furia", 0.0, FAR)


func _all_broken() -> bool:
	for i in INS_N:
		if insulator_whole(i):
			return false
	return true


## l'isolatore che i dardi cercano: quello intero piu' vicino all'eroe, in orizzontale
func _pick_side() -> void:
	var best := -1
	var gap := INF
	for i in INS_N:
		if not insulator_whole(i):
			continue
		var d := absf(shackle_pos(i).x - float(p["x"]))
		if d < gap:
			gap = d
			best = i
	side = maxi(best, 0)


# ------------------------------------------------------------------ un passo
## inp: dir e depth (-1..1), jump e dash (appena premuti), fire
func step(dt: float, inp: Dictionary, vitals = null) -> void:
	if state == "sleep":
		return
	hurt_flash = maxf(0.0, hurt_flash - dt)
	state_t += dt
	for s: Array in strikes:
		s[3] = float(s[3]) + dt
	strikes = strikes.filter(func(s2): return float(s2[3]) < 0.6)
	_hero(dt, inp, vitals)
	_bolts(dt)
	if state == "dead":
		dead_t += dt
		if defeated() and not got_bolt and Vector2(p["x"], p["z"]).distance_to(JAR) < 12.0:
			got_bolt = true
		return
	if r.h["state"] == "dead":
		return
	match state:
		"rise":
			if _crossed(1.0, dt):
				_strike(rod_tip(), false)      # il fulmine lo sveglia
			if state_t > PULL_AT:
				drop = lerpf(-HAUL, 0.0, smoothstep(0.0, 1.0, (state_t - PULL_AT) / (ROAR_AT - PULL_AT - 0.3)))
			if _crossed(PULL_AT, dt):
				_emit("boss_tira", 0.0, FAR)
			if _crossed(ROAR_AT, dt):
				_emit("boss_urlo", 0.0, FAR)
			if state_t >= RISE_TIME:
				drop = 0.0
				_go("idle")
				cool = 0.9
		"idle":
			_settle(dt)
			cool -= dt
			if cool <= 0.0:
				_choose()
		"fury":
			_settle(dt)
			if state_t >= FURY_TIME:
				_go("idle")
				cool = 0.0      # il primo attacco e' sempre la combinazione, con avviso lungo
		"slam_tel":
			_settle(dt)
			if state_t < SLAM_LOCK / _speed():
				var ahead := Vector2(p["x"], p["z"]) + hero_vel * 0.3
				target = Vector2(clampf(ahead.x, LEFT + 6.0, RIGHT - 6.0), clampf(ahead.y, FAR + 4.0, NEAR - 2.0))
			if state_t >= SLAM_TEL / _speed():
				_go("slam")
		"slam":
			_settle(dt)
			if state_t >= SLAM_FALL:
				_strike(Vector3(target.x, 0.0, target.y), true)
				if Vector2(p["x"], p["z"]).distance_to(target) < SLAM_RADIUS and float(p["y"]) < 14.0:
					_hurt_hero(HIT_SLAM)
				if chain > 0:
					chain -= 1
					chain_gap = rng_range(0.2, 0.5)
					_go("stuck")
				else:
					_after_attack(0.45 if last_kind == "sweep_bolt" else 0.4)
		"stuck":      # fra un fulmine e l'altro
			_settle(dt)
			if state_t >= chain_gap:
				target = Vector2(p["x"], p["z"])
				_go("slam_tel")
				_emit("boss_carica", target.x, target.y)
		"sweep_tel":
			swing = lerpf(swing, -0.14, 1.0 - exp(-dt * 4.0))     # prende la rincorsa all'indietro
			swing_v = 0.0
			drop = lerpf(drop, 0.0, 1.0 - exp(-dt * 4.0))
			if state_t >= tel_time:
				swept = false
				_go("sweep")
				_emit("boss_spazzata", band_x, 0.0)
		"sweep":
			var span_t := SWEEP_TIME / _speed()
			var k := state_t / span_t
			var was := swing
			swing = _sweep_swing(minf(k, 1.0))
			swing_v = (swing - was) / maxf(dt, 0.001)
			var fz := feet_z()
			if not swept and absf(float(p["x"]) - band_x) < BAND_W and absf(float(p["z"]) - fz) < FEET_HIT and float(p["y"]) < SWEEP_LOW and float(p["dash"]) <= 0.0:
				swept = true
				_hurt_hero(HIT_SWEEP)
			if k >= 1.0:
				swing_v = 0.0
				if combo_sweep:
					combo_sweep = false
					chain = 0
					target = Vector2(p["x"], p["z"])
					_go("slam_tel") # 0,55 s di inseguimento + 0,30 s di bersaglio fermo
					_emit("boss_carica", target.x, target.y)
				else:
					_after_attack(0.35)
		"toll_tel":
			drop = lerpf(0.0, LOWER, smoothstep(0.0, 1.0, state_t / (TOLL_TEL / _speed())))
			swing = lerpf(swing, 0.08, 1.0 - exp(-dt * 3.0))
			if state_t >= TOLL_TEL / _speed():
				_go("toll")
				# onde a distanze sempre diverse, ma mai tali da arrivare mentre si sta ancora ricadendo: ognuna ha il suo salto
				waves = [{"r": 0.0, "delay": 0.1, "hit": false, "speed": 1.0, "warned": false}]
				var after := 0.1
				# quante onde e a che distanza una dall'altra cambia a ogni rintocco (sempre col tempo di ricadere)
				var extra := (2 if rng_range(0.0, 1.0) < 0.55 else 3) if phase == 1 else (3 if rng_range(0.0, 1.0) < 0.5 else 4)
				for i3 in extra:
					after += rng_range(0.9, 1.45)
					var fast := phase == 2 and i3 == extra - 1
					if fast:
						after = maxf(after, float(waves[waves.size() - 1]["delay"]) + FURY_WAVE_GAP)
					waves.append({"r": 0.0, "delay": after, "hit": false, "speed": FURY_WAVE_SPEED if fast else 1.0, "warned": false})
				_emit("boss_rintocco", WAVE_FROM.x, WAVE_FROM.y)
		"toll":
			if state_t >= TOLL_TIME:
				_pick_side()
				_go("open")
				_emit("boss_aperto", shackle_pos(side).x, shackle_pos(side).z)
		"open":      # si scarica: gli isolatori sono scoperti
			if state_t >= OPEN_TIME / _speed():
				_go("back")
		"back":
			drop = lerpf(drop, 0.0, 1.0 - exp(-dt * 3.5))
			_sway(dt)
			if state_t >= 0.9:
				drop = 0.0
				_after_attack(0.3)
		"collapse":      # il cortocircuito: lo regge solo la corrente, poi l'ultimo fulmine
			drop = lerpf(drop, 10.0, 1.0 - exp(-dt * 2.0))
			swing = sin(state_t * 9.0) * 0.03
			if _crossed(1.3, dt):
				_strike(rod_tip(), false)
			if state_t >= COLLAPSE_TIME:
				_die()
	_waves(dt)


func rng_range(a: float, b: float) -> float:
	return r.rng.randf_range(a, b)


func _settle(dt: float) -> void:
	_sway(dt)
	drop = lerpf(drop, 0.0, 1.0 - exp(-dt * 3.0))


## il dondolio libero di un corpo appeso: richiamo verso il riposo e smorzamento, con inerzia
func _sway(dt: float) -> void:
	var steps := clampi(ceili(dt / 0.016), 1, 8)
	var h := dt / steps
	for _k in steps:
		swing_v += (-swing * SWAY_K - swing_v * SWAY_C) * h
		swing += swing_v * h


## un fulmine: dove cade lo dice la vista (lampo, tuono); "ground" = sul tetto
func _strike(at: Vector3, ground: bool) -> void:
	strikes.append([at.x, at.y, at.z, 0.0])
	_emit("boss_fulmine", at.x, at.z, 1 if ground else 0)


func _after_attack(pause: float) -> void:
	if fury_pending:
		_start_fury()
		return
	_go("idle")
	cool = pause * rng_range(0.6, 2.2) / _speed()      # a volte l'attacco dopo arriva quasi subito, a volte si respira


## a caso, ma il rintocco (l'unica occasione di colpire) torna almeno ogni tre mosse e non si ripete subito
func _choose() -> void:
	var roll: float = r.rng.randf()
	var kind := ""
	if force_combo:
		kind = "sweep_bolt"
		force_combo = false
	else:
		if phase == 1:
			kind = "slam" if roll < 0.40 else ("sweep" if roll < 0.66 else ("sweep_bolt" if roll < 0.78 and pattern >= 3 else "toll"))
		else:
			kind = "slam" if roll < 0.30 else ("sweep" if roll < 0.40 else ("sweep_bolt" if roll < 0.75 else "toll"))
		if pattern == 0:
			kind = "slam"
		elif since_toll >= toll_gap and last_kind != "toll":
			kind = "toll"
		elif kind == "toll" and last_kind == "toll":
			kind = "sweep" if phase == 1 else "slam"
		if kind == "sweep_bolt" and last_kind == "sweep_bolt":
			kind = "slam"      # mai due combinazioni complete una dopo l'altra
	pattern += 1
	last_kind = kind
	since_toll = 0 if kind == "toll" else since_toll + 1
	if kind == "toll":
		toll_gap = r.rng.randi_range(2, 3) if phase == 1 else r.rng.randi_range(2, 4)
	chain = 0
	combo_sweep = kind == "sweep_bolt"
	match kind:
		"slam":
			var dice: float = r.rng.randf()
			chain = (2 if dice < 0.5 else 3) if phase == 2 else (0 if dice < 0.35 else (1 if dice < 0.75 else 2))
			target = Vector2(p["x"], p["z"])
			_go("slam_tel")
			_emit("boss_carica", target.x, target.y)
		"sweep", "sweep_bolt":
			# la fascia anticipa dove l'eroe sta andando (e un po' a caso), non solo dov'e'
			band_x = clampf(float(p["x"]) + hero_vel.x * rng_range(0.3, 0.7) + rng_range(-10.0, 10.0), LEFT + BAND_W * 0.5, RIGHT - BAND_W * 0.5)
			if kind == "sweep_bolt":
				tel_time = COMBO_FIRST_TEL if combo_first else COMBO_TEL
				combo_first = false
			else:
				tel_time = rng_range(0.85, 1.25) / _speed()
			_go("sweep_tel")
			_emit("boss_carica_spazzata", band_x, 0.0)
		"toll":
			_go("toll_tel")
			_emit("boss_carica_rintocco", WAVE_FROM.x, WAVE_FROM.y)


func _waves(dt: float) -> void:
	for w: Dictionary in waves:
		if float(w["delay"]) > 0.0:
			w["delay"] = float(w["delay"]) - dt
			continue
		var wave_speed := float(w.get("speed", 1.0))
		if wave_speed > 1.0 and not bool(w.get("warned", false)):
			w["warned"] = true
			_emit("boss_onda_furia", WAVE_FROM.x, WAVE_FROM.y)
		w["r"] = float(w["r"]) + WAVE_SPEED * _speed() * wave_speed * dt
		if not bool(w["hit"]) and absf(Vector2(p["x"], p["z"]).distance_to(WAVE_FROM) - float(w["r"])) < 6.0 and float(p["y"]) < 9.0 and float(p["dash"]) <= 0.0:
			w["hit"] = true
			_hurt_hero(HIT_WAVE)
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
		if aim == Vector3.INF:
			aim = face_pos()         # senza niente da colpire i dardi vanno sul bronzo, e rimbalzano
		var way := (aim - from).normalized()
		if absf(way.x) > 0.25:
			p["face"] = signf(way.x)
		bolts.append({"p": from, "v": way * BOLT_SPEED * 1.6, "life": 2.2, "weak": weak_point() != Vector3.INF})
		_emit("magia", from.x, from.z)


func _bolts(dt: float) -> void:
	var core := face_pos() + body_basis() * Vector3(0.0, 80.0, 0.0)      # il centro della campana
	for b: Dictionary in bolts:
		var at: Vector3 = b["p"]
		var next: Vector3 = at + (b["v"] as Vector3) * dt
		b["p"] = next
		b["life"] = float(b["life"]) - dt
		var weak := weak_point()
		if weak != Vector3.INF and Geometry3D.get_closest_point_to_segment(weak, at, next).distance_to(weak) < 16.0:
			b["life"] = 0.0
			_hit(weak)
		elif engaged() and not (bool(b.get("weak", false)) and weak != Vector3.INF) and Geometry3D.get_closest_point_to_segment(core, at, next).distance_to(core) < 78.0:
			b["life"] = 0.0           # il bronzo rimanda indietro le scintille
			_emit("boss_parato", next.x, next.z, int(next.y))
	bolts = bolts.filter(func(x): return float(x["life"]) > 0.0)


func _hit(at: Vector3) -> void:
	hurt_flash = 0.16
	var damage := 2.0
	shackles[side] = maxf(0.0, float(shackles[side]) - damage)
	hp = 0.0
	for i in INS_N:
		hp += float(shackles[i])
	_emit("boss_colpito", at.x, at.z, int(damage))
	if not insulator_whole(side):
		_emit("boss_manetta", at.x, at.z, side)
		if _all_broken():
			_collapse()
			return
		_pick_side()
	if hp <= MAX_HP * 0.5 and phase == 1:
		phase = 2
		if state == "open":
			fury_pending = true  # non annulla la finestra di attacco appena guadagnata
		else:
			_start_fury()


func _collapse() -> void:
	waves.clear()
	_go("collapse")
	_emit("boss_corto", face_pos().x, face_pos().z)


func _die() -> void:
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
	elif state == "sweep_tel" or state == "sweep":
		if absf(me.x - band_x) < BAND_W + 8.0:      # fuori dalla fascia, dal lato piu' vicino
			goal = Vector2(band_x + (BAND_W + 20.0) * (1.0 if me.x >= band_x else -1.0), me.y)
			if goal.x > RIGHT - 4.0 or goal.x < LEFT + 4.0:
				goal.x = band_x - (BAND_W + 20.0) * (1.0 if me.x >= band_x else -1.0)
			if state == "sweep" and absf(feet_z() - me.y) < 26.0:
				inp["jump"] = true
	elif state == "open" and weak_point() != Vector3.INF:
		goal = Vector2(clampf(shackle_pos(side).x * 0.6, LEFT + 10.0, RIGHT - 10.0), 40.0)
		inp["fire"] = true
	for w2: Dictionary in waves:
		var gap := me.distance_to(WAVE_FROM) - float(w2["r"])
		if float(w2["delay"]) <= 0.0 and gap > 20.0 and gap < 38.0:
			inp["jump"] = true
	if state == "open":
		inp["fire"] = true
	var to := goal - me
	if to.length() > 3.0:
		inp["dir"] = to.normalized().x
		inp["depth"] = to.normalized().y
	return inp
