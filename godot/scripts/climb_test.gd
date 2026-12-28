class_name ClimbTest
extends RefCounted
## Prova (--scalatatest): le regole con un giocatore automatico (si arriva in cima? quanto spesso?), poi la scalata vera
## nel gioco: vita, fiale, morte con le anime a terra e loro recupero, discesa, e scatti in user://scalata_*.png.
## Non salva. Il giocatore automatico e' rozzo: la difficolta' per una persona non e' misurata.

static var errors: Array[String] = []


static func check(ok: bool, what: String) -> void:
	if not ok:
		errors.append(what)
	print("SCALATA ", "ok      " if ok else "ERRORE  ", what)


static func idle_input() -> Dictionary:
	return {"dir": 0.0, "up": false, "down": false, "jump": false, "fire": false, "flask": false}


## va alla prossima scala buona (o a quello che chiede l'enigma), sale, salta le campane, spara ai nemici
static func think(r: ClimbRules) -> Dictionary:
	var inp := idle_input()
	var h: Dictionary = r.h
	if r.boss.active():
		return r.boss.think()
	if h["state"] == "climb":
		inp["up"] = true
		return inp
	if h["state"] == "glide":
		inp["dir"] = r.puzzles.glide_think()
		return inp
	if h["state"] == "air" and bool(h.get("umbrella", false)):
		return inp
	if h["state"] == "lift":
		for c0: Dictionary in r.crows:
			var d0: float = float(c0["u"]) - float(h["u"])
			if float(c0["dead"]) <= 0.0 and c0["state"] != "away" and absf(d0) < 78.0:
				inp["dir"] = signf(d0)
				inp["fire"] = absf(float(c0["y"]) - float(h["y"]) - 11.0) < 10.0
				break
		return inp
	if h["state"] != "walk":
		return inp
	var f: int = h["f"]
	var want := r.puzzles.want()
	var goal: float = r.goal_u if f == r.top else float(r.good_ladder(f)["u"])
	if not want.is_empty():
		goal = want["u"]
	var off: float = absf(float(h["u"]) - goal)
	var there: bool = off < 2.5
	if want.get("do", "") == "fire":      # per girarsi si fa un passetto: non deve farlo uscire dal punto
		there = off < 1.5 or (off < 3.5 and float(h["face"]) == float(want["face"]))
	var going := 0.0 if there and not want.is_empty() else (1.0 if goal > float(h["u"]) else -1.0)
	var at_ladder: bool = want.is_empty() and f != r.top and absf(float(h["u"]) - goal) < 3.0
	# le passerelle che si muovono: si aspetta il momento, si attraversa senza fare altro
	var under := r.gap_at(f, h["u"])
	if not under.is_empty():
		if going == 0.0:
			going = float(h["face"])
		if str(under["kind"]) == "scorre":
			var from := r.slide_at(under)
			var arrived: bool = from >= float(under["b"]) - ClimbRules.SLIDE_PLANK - 0.6 if going > 0.0 else from <= float(under["a"]) + 0.6
			var front: float = from + ClimbRules.SLIDE_PLANK - 7.0 if going > 0.0 else from + 7.0
			if arrived or (front - float(h["u"])) * going > 0.6:
				inp["dir"] = going
		else:
			inp["dir"] = going
		return inp
	var ahead := r.gap_at(f, float(h["u"]) + going * 3.0)
	if going != 0.0 and not ahead.is_empty():
		if r.can_cross(ahead, h["u"], going):
			inp["dir"] = going
		return inp
	if at_ladder:
		var above := r.bells.any(func(b0): return int(b0["f"]) == f + 1 and absf(float(b0["u"]) - float(h["u"])) < 16.0)
		if not above:
			inp["up"] = true
	else:
		inp["dir"] = going
	for b: Dictionary in r.bells:
		var d: float = float(b["u"]) - float(h["u"])
		var coming: bool = d > -2.0 and d < (ClimbRules.BELL_SPEED * 0.42 + 11.0 if going > 0.0 else ClimbRules.BELL_SPEED * 0.25 + 4.0)
		if int(b["f"]) == f and b["state"] == "roll" and coming and not bool(inp["up"]):
			inp["jump"] = true
	if bool(inp["up"]):
		return inp
	for w: Dictionary in r.foes:
		var du: float = float(w["u"]) - float(h["u"])
		var close: bool = absf(du) < 72.0 and (du * going > 0.0 or absf(du) < 22.0 or w.has("guard"))
		if float(w["dead"]) <= 0.0 and int(w["f"]) == f and close:
			var side := signf(du)
			if float(h["face"]) != side:
				inp["dir"] = side
			else:
				var back: bool = absf(du) < 16.0 and r.gap_at(f, float(h["u"]) - side * 6.0).is_empty()
				inp["dir"] = -side if back else 0.0
				inp["fire"] = true
			return inp
	for c: Dictionary in r.crows:
		var dc: float = float(c["u"]) - float(h["u"])
		if float(c["dead"]) <= 0.0 and absf(dc) < 66.0 and c["state"] != "away" and absf(float(c["y"]) - float(h["y"]) - 11.0) < 10.0:
			if float(h["face"]) != signf(dc):
				inp["dir"] = signf(dc)
			else:
				inp["fire"] = true
			return inp
	if there and not want.is_empty():
		inp["dir"] = 0.0
		match str(want["do"]):
			"use":
				inp["use"] = true
			"up":
				inp["up"] = true
			"fire":
				if float(h["face"]) != float(want["face"]):
					inp["dir"] = want["face"]
				elif r.bolts.is_empty():
					inp["fire"] = true
	return inp


## una partita sulle sole regole: si muore quando le ferite superano la vita (con "flasks" fiale)
static func play(no_bells: bool, no_foes: bool, flasks: int, seed_v: int) -> Dictionary:
	var r := ClimbRules.new()
	r.rng.seed = seed_v
	r.no_bells = no_bells
	r.no_foes = no_foes
	r.puzzles.shuffle()
	r.restart(0)
	var health := 1.0 + flasks * ClimbRules.FLASK_HEAL
	var dt := 1.0 / 60.0
	var marks := {}
	for i in 60 * 900:
		r.step(dt, think(r))
		for g: Dictionary in r.puzzles.list:      # quando e' stato risolto ogni enigma
			if g["solved"] and not marks.has(g["kind"]):
				marks[g["kind"]] = int(r.elapsed)
		for ev: Array in r.events:
			if str(ev[0]) == "tratto":
				health = 1.0 + flasks * ClimbRules.FLASK_HEAL
			if str(ev[0]) in ["male", "vuoto"]:
				health -= int(ev[3]) / 100.0
				if str(ev[0]) == "vuoto":
					var f: int = r.h["f"]
					var u: float = ClimbRules.START_U if f == 0 else float(r.good_ladder(f - 1)["u"])
					r.h["u"] = u
					r.h["y"] = r.floor_y(f, u)
					r.h["state"] = "walk"
					r.h["inv"] = 1.8
		r.events.clear()
		if health <= 0.0:
			return {"win": false, "ramp": r.reached, "time": r.elapsed, "marks": marks, "rules": r}
		if r.at_goal():
			return {"win": true, "ramp": r.reached, "time": r.elapsed, "marks": marks, "rules": r}
	return {"win": false, "ramp": r.reached, "time": r.elapsed, "marks": marks, "rules": r}


## dove si e' fermato il giocatore delle prove, per capire cosa non funziona
static func where(res: Dictionary) -> String:
	var r: ClimbRules = res["rules"]
	var g := r.puzzles.gate_on(r.h["f"])
	var state := "" if g.is_empty() else " enigma %s %s scintille %d campanelle %d pentole %d" % [g["kind"], g["state"], g["sparks"], g["progress"], r.puzzles.beam_depth(g) if g["kind"] == "fulmine" else 0]
	return "rampa %d, u %.0f (da imbocco %.0f), quota %.0f, %s%s; risolti %s" % [r.h["f"], r.h["u"], float(r.h["u"]) - float(r.floors[r.h["f"]]["a"]), r.h["y"], r.h["state"], state, res["marks"]]


## le fratture da sole: l'estrazione a caso, la garanzia al terzo tentativo e i tratti che restano aperti
static func _check_choices() -> void:
	var r := ClimbRules.new()
	r.no_bells = true
	r.rng.seed = 5
	r.restart(0)
	var g: Dictionary = r.puzzles.of("peso")
	r.h["f"] = 1
	r.h["u"] = g["u"]
	r.h["y"] = r.floor_y(1, g["u"])
	check(not r.puzzles.ladder_open(r.good_ladder(1)), "senza montacarichi alla prima rampa chiusa non si sale")
	var down := _charge(r, g)
	check(g["state"] == "pronta" and down == ClimbPuzzles.NEED, "tre difensori abbattuti aprono la frattura (%d)" % down)
	var inp := idle_input()
	inp["use"] = true
	r.h["u"] = g["u"]
	r.step(1.0 / 60.0, inp)
	check(g["state"] == "estrae" and Chrono.JUNK.has(g["last"]), "premendo, la frattura estrae un oggetto del Cronotone")
	# molte partite: quanti tentativi servono
	var tries := {}
	var junk_ok := true
	for seed_v in 300:
		var r2 := ClimbRules.new()
		r2.rng.seed = 900 + seed_v
		var gate: Dictionary = r2.puzzles.list[seed_v % 5]
		var n := 0
		while gate["state"] != "usata" and n < 8:
			r2.puzzles._open(gate)
			r2.puzzles._resolve(gate)
			n += 1
			if gate["state"] == "spenta":
				junk_ok = junk_ok and not (ClimbPuzzles.USEFUL[gate["kind"]] as Dictionary).has(gate["last"]) and int(gate["need"]) == ClimbPuzzles.RETRY
		tries[n] = int(tries.get(n, 0)) + 1
	print("SCALATA    tentativi per aprire una frattura, su 300: ", tries)
	check(tries.keys().max() <= ClimbPuzzles.SURE and tries.has(1) and tries.has(2), "l'oggetto utile arriva a caso, al piu' tardi al terzo tentativo")
	check(junk_ok, "dopo un oggetto inutile la frattura si richiude e chiama un'ondata piu' piccola")
	var known := true
	for kind: String in ClimbPuzzles.USEFUL:
		for id: String in ClimbPuzzles.USEFUL[kind]:
			known = known and Chrono.JUNK.has(id)
	check(known, "gli oggetti utili sono tutti oggetti del Cronotone")
	r.puzzles.solve_before(2)
	r.checkpoint = 4
	r.restart(r.checkpoint)
	check(r.puzzles.of("peso")["solved"] and r.puzzles.of("campane")["solved"] and not r.puzzles.of("vento")["solved"] and int(r.h["f"]) == 4, "ripartendo dal tratto, gli enigmi gia' risolti restano aperti")
	var pans: Dictionary = r.puzzles.of("fulmine")
	var most := 0
	for seed_v2 in 40:
		r.rng.seed = seed_v2
		r.puzzles.shuffle()
		var turns := 0
		while r.puzzles.beam_depth(pans) < 3 and turns < 20:
			r.puzzles._turn(pans, r.puzzles.beam_depth(pans))
			turns += 1
		most = maxi(most, turns)
		pans["done_t"] = -1.0
	r.events.clear()
	check(most <= 6, "gli specchi si allineano sempre, al massimo in sei colpi (%d)" % most)


## abbatte i difensori man mano che escono, finche' la frattura non si apre
static func _charge(r: ClimbRules, g: Dictionary) -> int:
	var down := 0
	for i in 60 * 30:
		r.h["inv"] = 1.0
		r.step(1.0 / 60.0, idle_input())
		for w: Dictionary in r.foes:
			if w.has("guard") and float(w["dead"]) <= 0.0:
				r.fell(w, true)
				down += 1
		r.events.clear()
		if g["state"] == "pronta":
			break
	return down


static func frames(m, n: int) -> void:
	for i in n:
		if m.state in ["dialog", "story", "pick", "menu"]:
			m.state = "play"
		await m.get_tree().process_frame


static func shot(m, file: String) -> void:
	var sk: W3DSkin = m.skin
	for row: Array in [["senza_contorno_", 0.0], ["", 1.0]]:      # lo stesso momento senza e con il contorno notturno
		sk.night_contour(row[1])
		await m.get_tree().process_frame
		await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png("user://scalata_%s%s.png" % [row[0], file])
	await CelColossi.coppia(m, file)


## porta l'eroe in un punto della torre e lascia assestare la vista
static func place(m, tower: ClimbTower, f: int, u: float) -> void:
	tower.rules.h["f"] = f
	tower.rules.h["u"] = u
	tower.rules.h["y"] = tower.rules.floor_y(f, u)
	tower.rules.h["state"] = "walk"
	tower.rules.reached = f
	tower.cam_set = false
	tower.bot = func(_t) -> Dictionary: return ClimbTest.idle_input()
	for i in 90:
		tower.rules.h["inv"] = 0.0
		tower.main.player.hp = tower.main.player.max_hp
		tower.rules.h["f"] = f
		tower.rules.h["u"] = u
		tower.rules.h["y"] = tower.rules.floor_y(f, u)
		await frames(m, 1)


static func run(m) -> void:
	errors.clear()
	m.auto_doors = false
	if "--nuova" in OS.get_cmdline_user_args():      # con la grafica nuova (torre_gotica.gd)
		m.settings["materia"] = 1
	await frames(m, 20)
	# ---- le regole
	var a := play(true, true, 0, 1)
	check(a["win"], "senza campane e nemici si arriva in cima: tutte le scale si raggiungono (%.0f s)" % a["time"])
	print("SCALATA    percorso pulito: ", where(a))
	var b := play(true, false, 3, 2)
	check(b["win"], "solo nemici: si arriva in cima combattendo (%.0f s)" % b["time"])
	print("SCALATA    solo nemici: ", where(b))
	_check_choices()
	var wins := 0
	var bare := 0
	var deaths := {}
	for i in 30:
		var full := play(false, false, 3, 100 + i)
		if full["win"]:
			wins += 1
		else:
			deaths[full["ramp"]] = int(deaths.get(full["ramp"], 0)) + 1
		if play(false, false, 0, 100 + i)["win"]:
			bare += 1
	print("SCALATA    senza ripartenze, con tre fiale si cade soprattutto alle rampe: ", deaths)
	print("SCALATA    giocatore automatico: ", wins, "/30 con tre fiale, ", bare, "/30 senza; campane sui nemici=", ClimbRules.bells_hit)
	check(wins >= 6, "con le tre fiale la salita e' alla portata")
	for g0: Dictionary in ClimbRules.new().gaps:
		check(float(g0["b"]) - float(g0["a"]) > ClimbRules.JUMP * 2.0 / ClimbRules.GRAV * ClimbRules.WALK + 6.0, "il vuoto alla rampa %d (%s) non si scavalca saltando" % [g0["f"], g0["kind"]])
	var r := ClimbRules.new()
	var gaps: Array = []
	for i2 in 3000:
		gaps.append(r.next_gap())
	var mean: float = gaps.reduce(func(s, x): return s + x, 0.0) / gaps.size()
	check(mean > 5.5 and mean < 8.0 and gaps.max() > 12.0 and gaps.min() < 2.0, "campane rade e a caso: media %.1f s, da %.1f a %.1f" % [mean, gaps.min(), gaps.max()])
	# ---- nel gioco
	m.build_area("world")
	m.state = "play"
	m.persist["bosses"] = {"boss_jailer": true}
	Story.flags(m)[Story.INV] = true
	m.spawns.clear()
	var home: Vector2 = m.cell_pos(m.free_near(m.ENTR["d7"] + Vector2i(0, 9)))
	m.ensure_area(home, 2)
	m.player.position = home
	m.day_t = 0.0
	await frames(m, 200)
	var p: Player = m.player
	# niente mostri del posto: se colpiscono Kilgore durante l'attesa la prova non misura piu' la scalata
	for foe0 in m.enemies.duplicate():
		if is_instance_valid(foe0):
			m.enemies.erase(foe0)
			foe0.queue_free()
	m.spawns.clear()
	p.hp = 40.0
	p.souls = 500
	p.flasks = 1
	var f_world := Engine.get_process_frames()
	var m_world := Time.get_ticks_msec()
	await frames(m, 240)
	print("SCALATA    riferimento, fotogrammi al secondo nel mondo al villaggio: %.0f" % ((Engine.get_process_frames() - f_world) * 1000.0 / maxf(1.0, Time.get_ticks_msec() - m_world)))
	# nel mondo i mostri possono colpire: i valori di partenza si fissano adesso, subito prima di salire
	print("SCALATA    energia dopo l'attesa nel mondo: %d (ne aveva 40)" % int(p.hp))
	p.hp = 40.0
	p.souls = 500
	p.flasks = 1
	var began: Vector2 = p.position
	m.climb_practice_start()
	var tower = m.ufo
	check(tower is ClimbTower, "dal menu debug parte la scalata")
	if not tower is ClimbTower:
		m.get_tree().quit(1)
		return
	await frames(m, 60)
	check(not p.visible and p.hp == p.max_hp and p.flasks == p.max_flasks, "si comincia con vita e fiale piene")
	await place(m, tower, 0, 96.0)
	await shot(m, "base")
	# ferite, fiala
	tower.rules.bells.clear()
	tower.rules.foes.clear()
	tower.rules.no_bells = true
	var hp0 := p.hp
	tower.rules.h["inv"] = 0.0
	tower.rules.bells.append({"id": 9001, "u": float(tower.rules.h["u"]) + 1.0, "y": float(tower.rules.h["y"]), "f": 0, "v": 0.0, "vy": 0.0, "state": "roll", "a": 0.0, "hot": false, "ladder": {}, "seen": {}, "gone": false})
	await frames(m, 4)
	check(p.hp < hp0 - p.max_hp * 0.3, "una campana toglie vita (%d -> %d)" % [int(hp0), int(p.hp)])
	tower.rules.bells.clear()
	var hurt := p.hp
	var vials := p.flasks
	var once := [false]
	tower.bot = func(_t) -> Dictionary:
		var inp := ClimbTest.idle_input()
		if not once[0]:
			once[0] = true
			inp["flask"] = true
		return inp
	for i3 in 90:
		await frames(m, 1)
	check(p.flasks == vials - 1 and p.hp > hurt, "la fiala cura (%d -> %d)" % [int(hurt), int(p.hp)])
	# morte e recupero delle anime
	await place(m, tower, 2, float(tower.rules.floors[2]["a"]) + 130.0)
	p.souls = 750
	var fell_at: float = tower.rules.h["u"]
	tower.die()
	check(p.souls == 0 and int(tower.rules.stain.get("souls", 0)) == 750, "morendo le istanti restano a terra")
	await frames(m, 20)
	await shot(m, "caduto")
	var t0 := Time.get_ticks_msec()
	while tower.over == "dead" and Time.get_ticks_msec() - t0 < 20000:
		await frames(m, 1)
	check(tower.over == "" and p.hp == p.max_hp and int(tower.rules.h["f"]) == 2, "si riparte dalla rampa raggiunta, con la vita piena")
	tower.rules.foes.clear()
	tower.rules.bells.clear()
	tower.rules.h["u"] = fell_at
	tower.rules.h["y"] = tower.rules.floor_y(2, fell_at)
	await frames(m, 5)
	check(p.souls >= 750 and tower.rules.stain.is_empty(), "tornando sul posto le istanti si riprendono (%d)" % p.souls)
	# gli scatti: spigolo, nemici con un colpo in volo, un corvo, la cima
	tower.rules.no_foes = false
	tower.rules.no_bells = false
	tower.rules.restart(1)
	await place(m, tower, 1, float(tower.rules.floors[1]["a"]) + 104.0)
	for w: Dictionary in tower.rules.foes:
		if int(w["f"]) == 1:
			w["u"] = float(tower.rules.h["u"]) + 34.0
			w["lo"] = w["u"]
			w["hi"] = w["u"]
	tower.rules.bolts.append({"u": float(tower.rules.h["u"]) + 16.0, "y": float(tower.rules.h["y"]) + 11.0, "v": 1.0, "far": 80.0})
	tower.rules.bells.append({"id": 9002, "u": float(tower.rules.h["u"]) + 66.0, "y": 0.0, "f": 1, "v": 0.01, "vy": 0.0, "state": "roll", "a": 0.6, "hot": false, "ladder": {}, "seen": {}, "gone": false})
	tower.rules.h["face"] = 1.0
	await frames(m, 2)
	await shot(m, "nemico")
	tower.rules.bells.clear()
	await place(m, tower, 3, float(tower.rules.floors[3]["a"]) + 100.0)
	tower.rules.crows.append({"id": 9003, "u": float(tower.rules.h["u"]) + 30.0, "y": float(tower.rules.h["y"]) + 30.0, "vy": 0.0, "state": "away", "t": 0.2, "aim": 0.0, "dead": 0.0})
	await frames(m, 2)
	await shot(m, "corvo")
	# sulla scala
	var l: Dictionary = tower.rules.good_ladder(3)
	tower.rules.h["state"] = "climb"
	tower.rules.h["ladder"] = l
	tower.rules.h["u"] = l["u"]
	tower.rules.h["y"] = tower.rules.ladder_bottom(l) + 13.0
	tower.cam_set = false
	await frames(m, 60)
	await shot(m, "scala")
	await place(m, tower, tower.rules.top, float(tower.rules.floors[tower.rules.top]["a"]) + 30.0)
	await shot(m, "cima")
	# le passerelle, una per genere, nel momento in cui si vede come funzionano
	var seen := {}
	for g1: Dictionary in tower.rules.gaps:
		var kind := str(g1["kind"])
		if seen.has(kind):
			continue
		seen[kind] = true
		tower.rules.no_foes = true
		tower.rules.no_bells = true
		tower.rules.foes.clear()
		tower.rules.bells.clear()
		await place(m, tower, g1["f"], float(g1["a"]) - 9.0)
		var t1 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t1 < 12000:      # si aspetta il momento giusto per lo scatto
			var c3: float = tower.rules.cycle(g1)
			if (kind == "botola" and c3 > ClimbRules.TRAP_SHUT + 0.35 and c3 < ClimbRules.TRAP_TIME - 0.6) 					or (kind == "ruota" and c3 > ClimbRules.SPIN_HOLD + 0.3 and c3 < ClimbRules.SPIN_HOLD + 0.6) 					or (kind == "scorre" and c3 > ClimbRules.SLIDE_WAIT + 0.8 and c3 < ClimbRules.SLIDE_WAIT + 1.4):
				break
			if kind == "marcia":
				g1["planks"][1] = tower.rules.t - ClimbRules.ROT_BREAK - 0.25
				break
			await frames(m, 1)
		await shot(m, "passerella_" + kind)
	await _puzzle_shots(m, tower)
	# la fluidita'
	await place(m, tower, 2, float(tower.rules.floors[2]["a"]) + 104.0)
	var f0 := Engine.get_process_frames()
	var m0 := Time.get_ticks_msec()
	await frames(m, 240)
	print("SCALATA    fotogrammi al secondo (in questa prova): %.0f" % ((Engine.get_process_frames() - f0) * 1000.0 / maxf(1.0, Time.get_ticks_msec() - m0)))
	# si scende: tutto torna com'era
	for foe in m.enemies.duplicate():      # nessun mostro del posto nei fotogrammi in cui si controlla l'uscita
		if is_instance_valid(foe):
			m.enemies.erase(foe)
			foe.queue_free()
	m.spawns.clear()
	tower.leave()
	await frames(m, 20)
	check(m.ufo == null and p.visible and p.is_processing(), "scendendo si torna in gioco")
	check(p.souls == 500 and absf(p.hp - 40.0) < 1.0 and p.flasks == 1 and p.position.distance_to(began) < 24.0, "la prova non cambia la partita (istanti %d, vita %d, fiale %d, spostato di %.0f)" % [p.souls, int(p.hp), p.flasks, p.position.distance_to(began)])
	check(sk_ok(m), "la camera del gioco e' tornata")
	print("SCALATA ESITO=", "OK" if errors.is_empty() else "FALLITO (%d errori)" % errors.size())
	for e in errors:
		print("SCALATA   - ", e)
	m.get_tree().quit(0 if errors.is_empty() else 1)


## tiene Kilgore in volo (montacarichi o vento) fermo in un punto, per lo scatto
static func _hold(m, tower: ClimbTower, state: String, u: float, y: float, n: int) -> void:
	tower.cam_set = false
	for i in n:
		tower.rules.h["state"] = state
		tower.rules.h["u"] = u
		tower.rules.h["y"] = y
		tower.rules.h["gv"] = 0.0
		tower.rules.h["inv"] = 0.0
		tower.main.player.hp = tower.main.player.max_hp
		await frames(m, 1)


static func _give(tower: ClimbTower, g: Dictionary, id: String) -> void:
	g["state"] = "usata"
	g["woken"] = true
	g["item"] = id
	g["last"] = id
	g["t0"] = tower.rules.t - 20.0


static func _puzzle_shots(m, tower: ClimbTower) -> void:
	var r: ClimbRules = tower.rules
	r.no_foes = true
	r.no_bells = true
	r.restart(0)
	r.foes.clear()
	var pz: ClimbPuzzles = r.puzzles
	var g: Dictionary = pz.of("peso")
	await place(m, tower, g["f"], float(g["u"]) - 24.0)
	g["woken"] = true
	g["state"] = "spenta"
	g["sparks"] = 2
	g["queue"] = 0
	r.no_foes = false
	await place(m, tower, g["f"], float(g["u"]) - 24.0)
	await shot(m, "enigma_spenta")
	r.no_foes = true
	g["state"] = "pronta"
	await place(m, tower, g["f"], float(g["u"]) - 5.0)
	await shot(m, "enigma_frattura")
	g["last"] = "ferrostiro"
	g["state"] = "estrae"
	for i in 24:
		g["t0"] = r.t - 0.9
		await frames(m, 1)
	await shot(m, "enigma_giro")
	_give(tower, g, "ferrostiro")
	await place(m, tower, g["f"], pz.way_u(g) - 22.0)
	await shot(m, "enigma_peso")
	var l: Dictionary = r.good_ladder(g["f"])
	r.crows.append({"id": 9100, "u": pz.way_u(g) + 34.0, "y": r.ladder_bottom(l) + 34.0, "vy": 0.0, "state": "away", "t": 0.2, "aim": 0.0, "dead": 0.0, "dir": -1.0})
	await _hold(m, tower, "lift", pz.way_u(g), r.ladder_bottom(l) + 17.0, 30)
	await shot(m, "enigma_montacarichi")
	r.crows.clear()
	g = pz.of("campane")
	await place(m, tower, g["f"], pz.spot_u(g, ClimbPuzzles.PLAQUE_AT) - 8.0)
	await shot(m, "enigma_incisione_sporca")
	_give(tower, g, "aspirapolvere")
	g["progress"] = 1
	await place(m, tower, g["f"], pz.spot_u(g, ClimbPuzzles.PLAQUE_AT) + 10.0)
	await shot(m, "enigma_incisione")
	await place(m, tower, g["f"], pz.way_u(g) - 14.0)
	await shot(m, "enigma_grata")
	g = pz.of("vento")
	var col := pz.way_u(g)
	var low := r.floor_y(g["f"], col)
	await place(m, tower, g["f"], col - 26.0)
	await shot(m, "enigma_vento")
	_give(tower, g, "ombrello")
	await _hold(m, tower, "glide", col - 24.0, low + 34.0, 60)
	await shot(m, "enigma_planata")
	r.h["state"] = "walk"
	g = pz.of("buio")
	await place(m, tower, g["f"], pz.spot_u(g, 100.0))
	await shot(m, "enigma_buio")
	_give(tower, g, "candeliere")
	g["lit"] = [r.t, r.t, -1.0, -1.0]
	await place(m, tower, g["f"], pz.spot_u(g, 70.0))
	await shot(m, "enigma_bracieri")
	g["lit"] = [r.t, r.t, r.t, r.t]
	await place(m, tower, g["f"], pz.way_u(g) - 12.0)
	await shot(m, "enigma_appigli")
	g = pz.of("fulmine")
	await place(m, tower, g["f"], pz.spot_u(g, 30.0))
	await shot(m, "enigma_ganci")
	_give(tower, g, "pentola")
	g["val"] = [g["want"][0], g["want"][1], (int(g["want"][2]) + 1) % 3]
	await place(m, tower, g["f"], pz.spot_u(g, 30.0))
	await shot(m, "enigma_specchi")
	g["val"] = (g["want"] as Array).duplicate()
	g["done_t"] = r.t + 100.0
	await place(m, tower, g["f"], pz.spot_u(g, 26.0))
	await shot(m, "enigma_raggio")


static func sk_ok(m) -> bool:
	var sk: W3DSkin = m.skin
	return sk.cam.rotation_degrees.x < -80.0
