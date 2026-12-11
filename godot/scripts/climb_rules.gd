class_name ClimbRules
extends RefCounted
## LA SCALATA DEL CAMPANILE CADUTO, le regole (approvate sul mockup tools/mockup_campanile.html). Si sale sui quattro
## muri di fuori, in tondo: "u" e' la strada fatta girando attorno alla torre, "y" la quota. Le regole sono quelle di una
## schermata piatta; e' la vista (climb_tower.gd) che le avvolge sul campanile. Unita': un cubo delle figure.

const R := 70.0                 # mezzo lato della torre
const FACE := 140.0             # un muro
const CORNER := 16.0            # strada per girare lo spigolo
const SIDE := 156.0
const RAMPS := 11               # le rampe; in cima c'e' in piu' la cella campanaria
const LENGTH := 300.0           # strada di una rampa (la prima e' piu' corta)

## LE PASSERELLE DA PLATFORM: per ogni rampa [genere, inizio dall'imbocco della rampa, larghezza]. Sono tutte piu' larghe
## del salto, quindi si passano solo capendo come si muovono. Le zone stanno fuori dal giro dei nemici (96-184).
##  botola: due ante che si aprono, prima tremano     ruota: un trave fermo in piano che poi fa mezzo giro
##  scorre: una piattaforma che va e viene            marcia: assi che crollano poco dopo averle calpestate
const GAPS := {1: [["botola", 214, 40]], 2: [["scorre", 192, 72]], 3: [["botola", 50, 38], ["marcia", 212, 40]], 4: [["ruota", 210, 44]],
		5: [["marcia", 50, 38], ["scorre", 192, 72]], 6: [["ruota", 48, 40], ["botola", 214, 40]], 7: [["marcia", 204, 54]],
		8: [["botola", 50, 38], ["ruota", 210, 44]], 9: [["ruota", 48, 40], ["scorre", 192, 72]], 10: [["marcia", 48, 40], ["botola", 214, 40]]}
const TRAP_TIME := 4.4          # botola: giro completo
const TRAP_SHUT := 2.7          # per quanto resta chiusa
const TRAP_WARN := 0.65         # quanto trema prima di aprirsi
const SPIN_TIME := 3.7          # ruota: giro completo
const SPIN_HOLD := 2.45         # per quanto sta ferma in piano
const SLIDE_PLANK := 30.0       # scorre: larghezza della piattaforma
const SLIDE_WAIT := 1.3         # sosta ai capi
const SLIDE_MOVE := 2.2         # tempo del tragitto
const ROT_PLANKS := 4
const ROT_BREAK := 0.48         # secondi fra il passo e il crollo
const ROT_BACK := 4.2           # dopo quanto l'asse torna al suo posto

const BELL_SPEED := 30.0
const BELL_EVERY := 6.0         # intervallo MEDIO: i tempi veri sono molto variabili
const BELL_MOST := 3
const BELL_LADDER := 0.2
const JUMP := 60.0
const GRAV := 170.0
const WALK := 40.0
const CLIMB := 23.0
const BOLT_SPEED := 135.0
const BOLT_FAR := 84.0
const BOLT_EVERY := 0.38
const JUMP_STAMINA := 7.0
const START_U := 24.0
# quanto fa male, in parti della vita piena
const HURT_BELL := 0.4
const HURT_FOE := 0.28
const HURT_CROW := 0.2
const HURT_FALL := 0.4
const HURT_LEDGE := 0.15
const FLASK_HEAL := 0.45
const WALKERS := [[2, "scheletro"], [4, "scheletro"], [6, "scheletro"], [8, "scheletro"], [9, "sagrestano"], [10, "scheletro"]]
const KINDS := {"sagrestano": {"hp": 3, "speed": 8.0, "souls": 90, "rig": "zombie"}, "scheletro": {"hp": 2, "speed": 14.0, "souls": 70, "rig": "skeleton"}}

static var bells_hit := true    # le campane travolgono i nemici? Da decidere giocando: si cambia dal menu debug

var floors: Array = []          # {a, b, y, rise}
var ladders: Array = []         # {from, u, broken}
var gaps: Array = []            # {f, a, b, kind, phase, planks}
var top := 0
var end_u := 0.0
var goal_u := 0.0

var t := 0.0
var elapsed := 0.0
var bells: Array = []
var foes: Array = []
var crows: Array = []
var bolts: Array = []
var events: Array = []          # cio' che la vista deve far vedere e sentire: [nome, u, y, valore]
var spawn_in := 3.0
var crow_in := 7.0
var cool := 0.0
var throw_t := 9.0
var reached := 0                # rampa piu' alta raggiunta
var checkpoint := 0             # l'inizio del tratto raggiunto: da li' si riparte
var puzzles := ClimbPuzzles.new()
var boss                       # Gigowatt, creato dopo la pianta della torre
var intro_needed := false          # prima del duello c'e' la cutscene di titoli (la accende il campanile)
var intro_wait := false            # ...ed e' in corso: le regole sono ferme
var intro_done := false
var h := {}                     # l'eroe
var stain := {}                 # le anime rimaste a terra: {u, y, f, souls}
var no_bells := false
var no_foes := false
var rng := RandomNumberGenerator.new()
var _next_id := 0


func _init() -> void:
	rng.randomize()
	var a := 10.0
	var y := 0.0
	for i in RAMPS:
		var length := 270.0 if i == 0 else LENGTH
		var rise := 3.0 if i == 0 else 9.0
		floors.append({"a": a, "b": a + length, "y": y, "rise": rise})
		a = a + length - 62.0
		y += rise + 27.0
	floors.append({"a": a, "b": a + 96.0, "y": y, "rise": 0.0})
	top = floors.size() - 1
	end_u = float(floors[top]["b"])
	goal_u = float(floors[top]["a"]) + 72.0
	for f: int in GAPS:
		for row: Array in GAPS[f]:
			var from := float(floors[f]["a"]) + float(row[1])
			var planks: Array = []
			for p in ROT_PLANKS:
				planks.append(-1.0)
			gaps.append({"f": f, "a": from, "b": from + float(row[2]), "kind": str(row[0]), "phase": fmod(f * 1.37 + float(row[1]) * 0.011, 3.0), "planks": planks})
	for i2 in top:
		ladders.append({"from": i2, "u": float(floors[i2]["b"]) - 24.0, "broken": false})
		var broken_u := float(floors[i2 + 1]["a"]) + 7.0
		if (i2 % 2 == 0 or i2 == 3) and gap_at(i2, broken_u).is_empty():
			ladders.append({"from": i2, "u": broken_u, "broken": true})
	puzzles.setup(self)
	boss = ClimbBoss.new(self)
	for l: Dictionary in ladders:      # dove c'e' un enigma la scala puo' non esistere proprio
		var gate := puzzles.gate_on(l["from"])
		if not bool(l["broken"]) and not gate.is_empty():
			l["gate"] = gate["kind"]
	restart(0)


# ------------------------------------------------------------------ le passerelle che si muovono
func gap_at(f: int, u: float) -> Dictionary:
	for g: Dictionary in gaps:
		if int(g["f"]) == f and u > float(g["a"]) and u < float(g["b"]):
			return g
	return {}


## a che punto e' il suo giro, in secondi
func cycle(g: Dictionary, at := -1.0) -> float:
	var when := t if at < 0.0 else at
	match str(g["kind"]):
		"botola":
			return fposmod(when + float(g["phase"]), TRAP_TIME)
		"ruota":
			return fposmod(when + float(g["phase"]), SPIN_TIME)
		"scorre":
			return fposmod(when + float(g["phase"]), (SLIDE_WAIT + SLIDE_MOVE) * 2.0)
	return when


## dove comincia la piattaforma scorrevole
func slide_at(g: Dictionary, at := -1.0) -> float:
	var c := cycle(g, at)
	var k := 0.0
	if c < SLIDE_WAIT:
		k = 0.0
	elif c < SLIDE_WAIT + SLIDE_MOVE:
		k = smoothstep(0.0, 1.0, (c - SLIDE_WAIT) / SLIDE_MOVE)
	elif c < SLIDE_WAIT * 2.0 + SLIDE_MOVE:
		k = 1.0
	else:
		k = 1.0 - smoothstep(0.0, 1.0, (c - SLIDE_WAIT * 2.0 - SLIDE_MOVE) / SLIDE_MOVE)
	return lerpf(float(g["a"]), float(g["b"]) - SLIDE_PLANK, k)


## quale asse marcia sta sotto "u"
func plank_at(g: Dictionary, u: float) -> int:
	return clampi(int((u - float(g["a"])) / ((float(g["b"]) - float(g["a"])) / ROT_PLANKS)), 0, ROT_PLANKS - 1)


## sotto i piedi, in quel punto del vuoto, adesso c'e' qualcosa?
func gap_solid(g: Dictionary, u: float) -> bool:
	match str(g["kind"]):
		"botola":
			return cycle(g) < TRAP_SHUT
		"ruota":
			return cycle(g) < SPIN_HOLD
		"scorre":
			var from := slide_at(g)
			return u >= from - 1.0 and u <= from + SLIDE_PLANK + 1.0
		"marcia":
			var stepped: float = g["planks"][plank_at(g, u)]
			return stepped < 0.0 or t - stepped < ROT_BREAK
	return true


## il vuoto si puo' attraversare adesso partendo da "u" verso "way"? (lo usa il giocatore delle prove)
func can_cross(g: Dictionary, u: float, way: float) -> bool:
	var far: float = (float(g["b"]) - u) if way > 0.0 else (u - float(g["a"]))
	var need := far / WALK + 0.18
	match str(g["kind"]):
		"botola":
			return cycle(g) < TRAP_SHUT and TRAP_SHUT - cycle(g) >= need
		"ruota":
			return cycle(g) < SPIN_HOLD and SPIN_HOLD - cycle(g) >= need
		"marcia":
			return (g["planks"] as Array).all(func(stepped): return float(stepped) < 0.0)
		"scorre":
			var near_side := float(g["a"]) if way > 0.0 else float(g["b"]) - SLIDE_PLANK
			return absf(slide_at(g) - near_side) < 0.5 and absf(slide_at(g, t + 0.5) - near_side) < 0.5
	return true


func _update_planks() -> void:
	for g: Dictionary in gaps:
		if str(g["kind"]) != "marcia":
			continue
		for i in ROT_PLANKS:
			if float(g["planks"][i]) >= 0.0 and t - float(g["planks"][i]) > ROT_BACK:
				g["planks"][i] = -1.0
	# il piede su un'asse marcia la condanna
	if h["state"] != "walk":
		return
	var under := gap_at(h["f"], h["u"])
	if not under.is_empty() and str(under["kind"]) == "marcia":
		var i2 := plank_at(under, h["u"])
		if float(under["planks"][i2]) < 0.0:
			under["planks"][i2] = t
			emit("scricchiola", h["u"], h["y"])


func floor_y(f: int, u: float) -> float:
	var fl: Dictionary = floors[f]
	return float(fl["y"]) + float(fl["rise"]) * clampf((u - float(fl["a"])) / (float(fl["b"]) - float(fl["a"])), 0.0, 1.0)


func on_beam(f: int, u: float) -> bool:
	if u < float(floors[f]["a"]) or u > float(floors[f]["b"]):
		return false
	var g := gap_at(f, u)
	return g.is_empty() or gap_solid(g, u)


func ladder_bottom(l: Dictionary) -> float:
	return floor_y(l["from"], l["u"])


func ladder_top(l: Dictionary) -> float:
	return floor_y(int(l["from"]) + 1, l["u"])


func good_ladder(from: int) -> Dictionary:
	for l: Dictionary in ladders:
		if int(l["from"]) == from and not bool(l["broken"]):
			return l
	return {}


## si riparte dalla rampa data, con campane e nemici come all'inizio
func restart(f: int) -> void:
	var u: float = START_U if f == 0 else float(good_ladder(f - 1)["u"])
	h = {"u": u, "y": floor_y(f, u), "f": f, "vy": 0.0, "vu": 0.0, "state": "walk", "umbrella": false, "gv": 0.0, "face": 1.0, "walk": 0.0, "moving": false,
			"ladder": {}, "fall": 0.0, "inv": 1.6, "jumped": {}, "cast": 0.0}
	bells.clear()
	crows.clear()
	bolts.clear()
	spawn_in = rng.randf_range(2.0, 5.5)
	crow_in = 7.0
	foes.clear()
	puzzles.reset_unsolved()
	boss.reset()
	if no_foes:
		return
	for i in WALKERS.size():
		var wf: int = WALKERS[i][0]
		var kind: String = WALKERS[i][1]
		var lo := float(floors[wf]["a"]) + 96.0
		var hi := float(floors[wf]["a"]) + 184.0
		var fu := (lo + hi) * 0.5 + (18.0 if i % 2 else -18.0)
		add_foe(wf, kind, lo, hi, fu)


## un nemico sulla rampa "f"; "guard" e' la rampa della frattura che difende (o -1)
func add_foe(f: int, kind: String, lo: float, hi: float, u: float, guard := -1) -> void:
	_next_id += 1
	var w := {"id": _next_id, "f": f, "kind": kind, "lo": lo, "hi": hi, "u": u, "y": floor_y(f, u), "dir": 1.0 if _next_id % 2 else -1.0,
			"hp": int(KINDS[kind]["hp"]), "walk": _next_id * 0.4, "hurt": 0.0, "dead": 0.0, "vy": 0.0, "swing": 0.0}
	if guard >= 0:
		w["guard"] = guard
		w["hurt"] = 0.5          # il tempo di uscire dal muro
	foes.append(w)


## un corvo che arriva da un lato: "way" e' il verso in cui vola
func spawn_crow(way: float, ahead: float, high: float) -> void:
	_next_id += 1
	var u := float(h["u"]) - way * ahead
	crows.append({"id": _next_id, "u": u, "y": float(h["y"]) + high, "vy": 0.0, "state": "fly", "t": 0.0, "aim": 0.0, "dead": 0.0, "dir": way})
	emit("corvo", u, float(h["y"]) + high)


## una campana che cade dritta dall'alto (mentre si plana nel vento)
func drop_bell(u: float, y: float, f: int) -> void:
	_next_id += 1
	bells.append({"id": _next_id, "u": u, "y": y, "f": f, "v": 0.0, "vy": -30.0, "state": "plunge", "a": 0.0, "hot": false, "ladder": {}, "seen": {}, "gone": false})
	emit("campana", u, y)


## arrivati su una rampa nuova
func arrive() -> void:
	if int(h["f"]) > reached:
		reached = h["f"]
		emit("rampa", h["u"], h["y"], 40)


func emit(what: String, u: float, y: float, value := 0) -> void:
	events.append([what, u, y, value])


## quanto passa fino alla prossima campana: di solito intorno alla media, ogni tanto una lunga pausa, di rado una coppia
func next_gap() -> float:
	var r := rng.randf()
	var high := lerpf(1.08, 0.74, float(reached) / maxf(1.0, top))      # piu' si sale, piu' sono fitte
	if r < 0.08:
		return rng.randf_range(1.1, 1.8)
	if r < 0.26:
		return BELL_EVERY * high * rng.randf_range(1.7, 2.5)
	return BELL_EVERY * high * rng.randf_range(0.5, 1.45)


func spawn_bell() -> void:
	if bells.size() >= BELL_MOST:
		return
	var hf: int = h["f"]
	var f := mini(top - 1, hf + 1 + (1 if rng.randf() < 0.45 else 0))
	var u := float(floors[f]["b"]) - 8.0
	for b: Dictionary in bells:
		if int(b["f"]) == f and absf(float(b["u"]) - u) < 34.0:
			return
	if hf == f and absf(float(h["u"]) - u) < 110.0:
		return          # mai addosso
	var hot := reached >= 2 and rng.randf() < 0.14
	_next_id += 1
	bells.append({"id": _next_id, "u": u, "y": floor_y(f, u), "f": f, "v": BELL_SPEED * (1.3 if hot else 1.0) * rng.randf_range(0.9, 1.1),
			"vy": 0.0, "state": "roll", "a": 0.0, "hot": hot, "ladder": {}, "seen": {}, "gone": false})
	throw_t = 0.0
	emit("campana", u, floor_y(f, u))


func _update_bells(dt: float) -> void:
	for b: Dictionary in bells:
		var state: String = b["state"]
		if state == "plunge":
			b["y"] = float(b["y"]) + float(b["vy"]) * dt
			b["a"] = float(b["a"]) + 5.0 * dt
			if float(b["y"]) < float(h["y"]) - 60.0:
				b["gone"] = true
			continue
		if state == "roll":
			var before: float = b["u"]
			b["u"] = before - float(b["v"]) * dt
			b["a"] = float(b["a"]) + float(b["v"]) * dt / 4.0
			b["y"] = floor_y(b["f"], b["u"])
			for i in ladders.size():
				var l: Dictionary = ladders[i]
				if not bool(l["broken"]) and int(l["from"]) == int(b["f"]) - 1 and not (b["seen"] as Dictionary).has(i) and before >= float(l["u"]) and float(b["u"]) < float(l["u"]):
					b["seen"][i] = true
					if rng.randf() < BELL_LADDER:
						b["state"] = "ladder"
						b["ladder"] = l
						b["u"] = l["u"]
			if b["state"] == "roll" and not on_beam(b["f"], b["u"]):
				b["state"] = "fall"
				b["vy"] = 0.0
		elif state == "ladder":
			b["y"] = float(b["y"]) - 28.0 * dt
			b["a"] = float(b["a"]) + 7.0 * dt
			if float(b["y"]) <= ladder_bottom(b["ladder"]):
				b["f"] = b["ladder"]["from"]
				b["y"] = ladder_bottom(b["ladder"])
				b["state"] = "roll"
		else:
			b["vy"] = float(b["vy"]) - GRAV * dt
			b["y"] = float(b["y"]) + float(b["vy"]) * dt
			b["u"] = float(b["u"]) - float(b["v"]) * 0.12 * dt
			b["a"] = float(b["a"]) + 6.0 * dt
			var low: int = int(b["f"]) - 1
			if low >= 0 and on_beam(low, b["u"]) and float(b["y"]) <= floor_y(low, b["u"]) and float(b["vy"]) < 0.0:
				b["f"] = low
				b["y"] = floor_y(low, b["u"])
				b["state"] = "roll"
				emit("tonfo", b["u"], b["y"])
			if float(b["y"]) < -60.0:
				b["gone"] = true
		if int(b["f"]) < int(h["f"]) - 2 or float(b["u"]) < 0.0:
			b["gone"] = true
	bells = bells.filter(func(x): return not x["gone"])


func fell(w: Dictionary, by_hero: bool) -> void:
	if w.has("guard"):
		puzzles.guard_down(w)
	w["dead"] = 0.001
	w["vy"] = 34.0
	emit("abbattuto", w["u"], float(w["y"]) + 14.0, int(KINDS[w["kind"]]["souls"]) if by_hero else 0)


func _update_foes(dt: float) -> void:
	for w: Dictionary in foes:
		w["hurt"] = maxf(0.0, float(w["hurt"]) - dt)
		if float(w["dead"]) > 0.0:
			w["dead"] = float(w["dead"]) + dt
			w["vy"] = float(w["vy"]) - GRAV * 0.7 * dt
			w["y"] = float(w["y"]) + float(w["vy"]) * dt
			w["u"] = float(w["u"]) - float(w["dir"]) * 14.0 * dt
			continue
		var same: bool = int(h["f"]) == int(w["f"]) and absf(float(h["y"]) - float(w["y"])) < 16.0 and h["state"] != "dead"
		var du: float = float(h["u"]) - float(w["u"])
		var chase: bool = same and absf(du) < 62.0
		if chase:
			w["dir"] = 1.0 if du > 0.0 else -1.0
		w["swing"] = float(w["swing"]) + dt if same and absf(du) < 15.0 else 0.0
		if float(w["hurt"]) <= 0.0 and not (chase and absf(du) < 4.0):
			var step: float = float(w["dir"]) * float(KINDS[w["kind"]]["speed"]) * (1.25 if chase else 1.0) * dt
			var next := clampf(float(w["u"]) + step, w["lo"], w["hi"])
			if is_equal_approx(next, w["u"]) and not chase:
				w["dir"] = -float(w["dir"])
			w["walk"] = float(w["walk"]) + absf(next - float(w["u"]))
			w["u"] = next
		w["y"] = floor_y(w["f"], w["u"])
		if bells_hit:
			for b: Dictionary in bells:
				if int(b["f"]) == int(w["f"]) and b["state"] == "roll" and absf(float(b["u"]) - float(w["u"])) < 5.0:
					fell(w, false)
					break
	foes = foes.filter(func(x): return float(x["dead"]) <= 0.0 or float(x["dead"]) < 1.4)
	# i corvi: uno alla volta, dalla terza rampa in su; in cima solo finche' il barattolo e' chiuso
	crow_in -= dt
	var hf: int = h["f"]
	var siege: bool = hf == top and bool(puzzles.of("fulmine")["woken"]) and not bool(puzzles.of("fulmine")["solved"])
	if not no_foes and crow_in <= 0.0 and crows.is_empty() and ((hf >= 2 and hf < top) or siege) and (h["state"] == "walk" or h["state"] == "air"):
		spawn_crow(-1.0, 118.0, 42.0)
		crow_in = rng.randf_range(7.0, 12.0) * lerpf(1.1, 0.7, float(hf) / maxf(1.0, top))
	for c: Dictionary in crows:
		c["t"] = float(c["t"]) + dt
		if float(c["dead"]) > 0.0:
			c["dead"] = float(c["dead"]) + dt
			c["vy"] = float(c["vy"]) - GRAV * 0.6 * dt
			c["y"] = float(c["y"]) + float(c["vy"]) * dt
			continue
		var way: float = c.get("dir", -1.0)
		c["u"] = float(c["u"]) + way * (52.0 if c["state"] == "dive" else 34.0) * dt
		var ahead: float = (float(h["u"]) - float(c["u"])) * way      # quanta strada gli manca per arrivare a Kilgore
		if c["state"] == "fly":
			c["y"] = float(c["y"]) + (float(h["y"]) + 34.0 - float(c["y"])) * minf(1.0, dt * 1.6)
			if ahead < 52.0:
				c["state"] = "dive"
				c["aim"] = float(h["y"]) + 11.0
		elif c["state"] == "dive":
			if h["state"] == "lift":
				c["aim"] = float(h["y"]) + 11.0
			c["y"] = float(c["y"]) + (float(c["aim"]) - float(c["y"])) * minf(1.0, dt * 4.2)
			if ahead < -14.0:
				c["state"] = "away"
		else:
			c["y"] = float(c["y"]) + 24.0 * dt
	crows = crows.filter(func(x): return absf(float(x["u"]) - float(h["u"])) < 132.0 and (float(x["dead"]) <= 0.0 or float(x["dead"]) < 1.2))


func _drop_crow(c: Dictionary) -> void:
	c["dead"] = 0.001
	c["vy"] = 18.0
	emit("corvo_giu", c["u"], c["y"], 50)


## la magia del bastone c'e' SEMPRE (scelta dell'utente: niente martelli): non costa nulla, ha solo il suo ritmo
func _update_bolts(dt: float, inp: Dictionary) -> void:
	cool = maxf(0.0, cool - dt)
	h["cast"] = maxf(0.0, float(h["cast"]) - dt)
	if bool(inp.get("fire", false)) and cool <= 0.0 and h["state"] in ["walk", "air", "lift"]:
		bolts.append({"u": float(h["u"]) + float(h["face"]) * 7.0, "y": float(h["y"]) + 11.0, "v": float(h["face"]) * BOLT_SPEED, "far": BOLT_FAR})
		cool = BOLT_EVERY
		h["cast"] = 0.24
		emit("magia", h["u"], h["y"])
	for m: Dictionary in bolts:
		m["u"] = float(m["u"]) + float(m["v"]) * dt
		m["far"] = float(m["far"]) - BOLT_SPEED * dt
		for w: Dictionary in foes:
			if float(m["far"]) <= 0.0 or float(w["dead"]) > 0.0 or absf(float(w["u"]) - float(m["u"])) > 5.0 or float(m["y"]) < float(w["y"]) + 1.0 or float(m["y"]) > float(w["y"]) + 21.0:
				continue
			m["far"] = 0.0
			w["hp"] = int(w["hp"]) - 1
			w["hurt"] = 0.22
			w["u"] = clampf(float(w["u"]) + signf(m["v"]) * 3.5, w["lo"], w["hi"])
			emit("colpito", m["u"], m["y"])
			if int(w["hp"]) <= 0:
				fell(w, true)
		for c: Dictionary in crows:
			if float(m["far"]) <= 0.0 or float(c["dead"]) > 0.0 or absf(float(c["u"]) - float(m["u"])) > 8.0 or absf(float(c["y"]) - float(m["y"])) > 10.0:
				continue
			m["far"] = 0.0
			_drop_crow(c)
		for b: Dictionary in bells:      # le campane la magia non le ferma
			if float(m["far"]) > 0.0 and absf(float(b["u"]) - float(m["u"])) < 5.0 and float(m["y"]) > float(b["y"]) and float(m["y"]) < float(b["y"]) + 13.0:
				m["far"] = 0.0
				emit("rimbalzo", m["u"], m["y"])
		if float(m["far"]) > 0.0 and puzzles.bolt_hit(m):
			m["far"] = 0.0
	bolts = bolts.filter(func(x): return float(x["far"]) > 0.0)


func _update_hero(dt: float, inp: Dictionary, vitals) -> void:
	h["inv"] = maxf(0.0, float(h["inv"]) - dt)
	var dir: float = signf(float(inp.get("dir", 0.0))) if absf(float(inp.get("dir", 0.0))) > 0.3 else 0.0
	var up: bool = inp.get("up", false)
	var down: bool = inp.get("down", false)
	var lo := float(floors[0]["a"]) + 4.0
	var hi := end_u - 3.0
	var state: String = h["state"]
	if state == "walk":
		var under := gap_at(h["f"], h["u"])
		if not under.is_empty() and str(under["kind"]) == "scorre":
			h["u"] = float(h["u"]) + slide_at(under) - slide_at(under, t - dt)
		if dir != 0.0:
			h["face"] = dir
		h["moving"] = dir != 0.0
		h["u"] = clampf(float(h["u"]) + dir * WALK * dt, lo, hi)
		if dir != 0.0:
			h["walk"] = float(h["walk"]) + dt
		if not on_beam(h["f"], h["u"]):
			h["state"] = "air"
			h["vy"] = 0.0
			h["vu"] = dir * WALK * 0.6
			h["fall"] = h["y"]
			return
		h["y"] = floor_y(h["f"], h["u"])
		if up and puzzles.try_enter(h):
			return
		for l: Dictionary in ladders:
			if absf(float(h["u"]) - float(l["u"])) > 4.5 or not puzzles.ladder_open(l) or (down and str(l.get("gate", "")) in ["peso", "vento"]):
				continue
			if up and int(l["from"]) == int(h["f"]):
				h["state"] = "climb"
				h["ladder"] = l
				h["u"] = l["u"]
				h["y"] = ladder_bottom(l) + 0.5
				return
			if down and int(l["from"]) == int(h["f"]) - 1 and not bool(l["broken"]):
				h["state"] = "climb"
				h["ladder"] = l
				h["u"] = l["u"]
				h["y"] = ladder_top(l) - 0.5
				return
		if bool(inp.get("jump", false)) and (vitals == null or vitals.spend(JUMP_STAMINA)):
			h["state"] = "air"
			h["vy"] = JUMP
			h["vu"] = dir * WALK
			h["fall"] = h["y"]
			h["jumped"] = {}
			emit("salto", h["u"], h["y"])
	elif state == "air":
		h["vy"] = float(h["vy"]) - GRAV * dt
		if bool(h.get("umbrella", false)):      # l'ombrello rallenta la discesa e si guida
			h["vy"] = maxf(float(h["vy"]), -20.0)
			var from6 := float(floors[int(puzzles.of("vento")["f"]) + 1]["a"]) + 5.0
			h["vu"] = dir * WALK if float(h["u"]) >= from6 else WALK
			if dir != 0.0:
				h["face"] = dir
		var before: float = h["y"]
		h["y"] = before + float(h["vy"]) * dt
		h["u"] = clampf(float(h["u"]) + float(h["vu"]) * dt, lo, hi)
		h["fall"] = float(h["y"]) if bool(h.get("umbrella", false)) else maxf(float(h["fall"]), float(h["y"]))
		if float(h["vy"]) <= 0.0:
			for f in range(floors.size() - 1, -1, -1):
				if not on_beam(f, h["u"]):
					continue
				var fy := floor_y(f, h["u"])
				if before >= fy - 1.2 and float(h["y"]) <= fy:
					h["y"] = fy
					h["f"] = f
					h["state"] = "walk"
					if float(h["fall"]) - fy > 19.0:
						emit("male", h["u"], fy, int(HURT_FALL * 100.0))
					if bool(h.get("umbrella", false)):
						h["umbrella"] = false
						if f > int(puzzles.of("vento")["f"]):
							puzzles._solve(puzzles.of("vento"))
							arrive()
					break
		if h["state"] == "air" and (float(h["y"]) < -40.0 or float(h["y"]) < float(floors[h["f"]]["y"]) - 60.0):
			emit("vuoto", h["u"], h["y"], int(HURT_FALL * 100.0))
		for b: Dictionary in bells:
			if not (h["jumped"] as Dictionary).has(b["id"]) and absf(float(b["u"]) - float(h["u"])) < 3.5 and float(h["y"]) > float(b["y"]) + 5.0 and float(h["y"]) - float(b["y"]) < 20.0:
				h["jumped"][b["id"]] = true
				emit("scavalcata", h["u"], float(h["y"]) + 22.0, 15)
	elif state == "climb":
		var l2: Dictionary = h["ladder"]
		var move := (1.0 if up else 0.0) - (1.0 if down else 0.0)
		h["y"] = float(h["y"]) + move * CLIMB * dt
		h["walk"] = float(h["walk"]) + absf(move) * dt
		var bot := ladder_bottom(l2)
		var high := ladder_top(l2)
		var cap: float = bot + (high - bot) * 0.52 if bool(l2["broken"]) else high
		if str(l2.get("gate", "")) == "buio" and float(h["y"]) > bot + 6.0:
			puzzles._solve(puzzles.of("buio"))      # chi e' partito sugli appigli arriva in cima: restano accesi
		if float(h["y"]) >= cap:
			h["y"] = cap
			if not bool(l2["broken"]):
				h["f"] = int(l2["from"]) + 1
				h["state"] = "walk"
				arrive()
		if float(h["y"]) <= bot:
			h["y"] = bot
			h["f"] = l2["from"]
			h["state"] = "walk"
	elif state == "lift":
		puzzles.lift_step(dt, inp)
	elif state == "glide":
		puzzles.glide_step(dt, inp)


## un passo. inp: dir, up, down, jump (appena premuto), fire, use (apre la frattura).
## "vitals" e' l'eroe del gioco (per la stamina), o null.
func step(dt: float, inp: Dictionary, vitals = null) -> void:
	if intro_wait:      # le schermate di titolo prima dello scontro: il gioco aspetta
		return
	t += dt
	elapsed += dt
	if boss.active():      # sulla vetta si combatte in piano: le regole della salita si fermano
		boss.step(dt, inp, vitals)
		return
	throw_t += dt
	spawn_in -= dt
	_update_planks()
	if spawn_in <= 0.0 and not no_bells:
		spawn_bell()
		spawn_in = next_gap()
	_update_bells(dt)
	_update_hero(dt, inp, vitals)
	_update_foes(dt)
	_update_bolts(dt, inp)
	puzzles.update(dt, inp)
	# arrivati nella cella campanaria col sigillo aperto, il custode si desta e comincia il duello
	# (la prima volta basta il sigillo aperto: la scala porta Kilgore alle schermate di titolo)
	if not no_foes and bool(puzzles.of("fulmine")["solved"]) and int(h["f"]) == top and h["state"] == "walk":
		if intro_needed and not intro_done:
			intro_wait = true
			emit("intro_boss", 0.0, 0.0)
		elif float(h["u"]) >= float(floors[top]["a"]) + 26.0:
			boss.start()
	if h["state"] == "walk" and int(h["f"]) in ClimbPuzzles.SECTION_STARTS and int(h["f"]) > checkpoint:
		checkpoint = h["f"]
		emit("tratto", h["u"], h["y"])
	# cio' che tocca Kilgore (la sua sagoma e' stretta, il mantello non conta)
	if h["state"] != "dead" and float(h["inv"]) <= 0.0:
		var hurt := 0.0
		for b2: Dictionary in bells:
			if absf(float(b2["u"]) - float(h["u"])) < 5.4 and float(b2["y"]) + 5.6 > float(h["y"]) + 0.5 and float(b2["y"]) + 1.0 < float(h["y"]) + 15.0:
				hurt = HURT_BELL
		for w2: Dictionary in foes:
			if float(w2["dead"]) <= 0.0 and float(w2["hurt"]) <= 0.0 and absf(float(w2["u"]) - float(h["u"])) < 6.5 and absf(float(w2["y"]) - float(h["y"])) < 14.0:
				hurt = maxf(hurt, HURT_FOE)
		var shove := 0.0
		for c3: Dictionary in crows:
			if float(c3["dead"]) <= 0.0 and c3["state"] == "dive" and absf(float(c3["u"]) - float(h["u"])) < 5.0 and absf(float(c3["y"]) - float(h["y"]) - 10.0) < 7.0:
				hurt = maxf(hurt, HURT_CROW)
				shove = c3.get("dir", -1.0)
		if shove != 0.0:      # il corvo spinge: sulla scala fa perdere la presa, sulle passerelle fa saltare di lato
			if h["state"] == "walk" or h["state"] == "climb":
				h["vy"] = 30.0 if h["state"] == "walk" else 0.0
				h["vu"] = shove * 24.0
				h["fall"] = h["y"]
				h["jumped"] = {}
				h["state"] = "air"
			elif h["state"] == "glide":
				h["gv"] = -22.0
		if hurt > 0.0 and h["state"] == "glide":
			h["gv"] = -22.0
		if hurt > 0.0:
			h["inv"] = 1.4
			emit("male", h["u"], float(h["y"]) + 12.0, int(hurt * 100.0))
	if not stain.is_empty() and int(stain["f"]) == int(h["f"]) and absf(float(stain["u"]) - float(h["u"])) < 7.0:
		emit("recupero", stain["u"], stain["y"], int(stain["souls"]))
		stain = {}


func at_goal() -> bool:
	if not no_foes:
		return boss.defeated() and boss.got_bolt
	return bool(puzzles.of("fulmine")["solved"]) and int(h["f"]) == top and h["state"] == "walk" and float(h["u"]) >= goal_u - 8.0
