extends SceneTree
## Prova delle regole del duello in vetta: Godot --headless --path godot --script res://scripts/climb_boss_test.gd

var errors := 0


func _init() -> void:
	call_deferred("_run")


func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
	print("CAMPANARO ", "ok      " if ok else "ERRORE  ", what)


func has_event(r: ClimbRules, name: String, value := -1) -> bool:
	for ev: Array in r.events:
		if str(ev[0]) == name and (value < 0 or int(ev[3]) == value):
			return true
	return false


func still() -> Dictionary:
	return {"dir": 0.0, "depth": 0.0, "jump": false, "dash": false, "fire": false}


func run_for(r: ClimbRules, secs: float, inp := {}) -> void:
	var used: Dictionary = still() if inp.is_empty() else inp
	for i in int(secs * 60.0):
		r.step(1.0 / 60.0, used)


## un duello giocato dal pilota delle prove, con la vita contata a parte
func duel(seed_v: int, health: float) -> Dictionary:
	var r := ClimbRules.new()
	r.rng.seed = seed_v
	r.restart(r.top)
	r.boss.start()
	var hurt := 0
	var by := {}
	for i in 60 * 400:
		r.step(1.0 / 60.0, r.boss.think())
		for ev: Array in r.events:
			if str(ev[0]) == "male":
				health -= int(ev[3]) / 100.0
				hurt += 1
				var src := "%d in %s ch%d" % [int(ev[3]), r.boss.state, r.boss.chain]
				by[src] = int(by.get(src, 0)) + 1
		r.events.clear()
		if health <= 0.0:
			r.boss.r = null
			r.puzzles.rules = null
			return {"win": false, "time": i / 60.0, "hurt": hurt, "hp": r.boss.hp, "by": by}
		if r.boss.got_bolt:
			r.boss.r = null
			r.puzzles.rules = null
			return {"win": true, "time": i / 60.0, "hurt": hurt, "hp": 0.0}
	r.boss.r = null
	r.puzzles.rules = null
	return {"win": false, "time": 400.0, "hurt": hurt, "hp": r.boss.hp}


func _run() -> void:
	var r := ClimbRules.new()
	r.no_bells = true
	r.restart(r.top)
	var b: ClimbBoss = r.boss
	r.h["f"] = r.top
	r.h["u"] = float(r.floors[r.top]["a"]) + 40.0
	r.h["y"] = r.floor_y(r.top, r.h["u"])
	r.puzzles.of("fulmine")["solved"] = false
	run_for(r, 0.1)
	check(not b.active() and not r.at_goal(), "col sigillo chiuso il custode dorme e il fulmine non si prende")
	r.puzzles.of("fulmine")["solved"] = true
	r.h["state"] = "walk"
	run_for(r, 0.1)
	check(b.engaged() and not r.at_goal(), "aperto il sigillo, entrando nella cella comincia il duello")
	var t0: float = r.boss.state_t
	run_for(r, ClimbBoss.RISE_TIME + 0.1 - t0)
	check(b.state == "idle" and is_equal_approx(b.drop, 0.0), "si cala sulle catene prima di attaccare")

	# il fulmine chiamato col dito: preso e schivato
	r.events.clear()
	r.h["inv"] = 0.0
	b.chain = 0
	b.target = Vector2(b.p["x"], b.p["z"])
	b._go("slam_tel")
	run_for(r, ClimbBoss.SLAM_TEL + 0.2)
	check(has_event(r, "boss_fulmine", 1) and has_event(r, "male", ClimbBoss.HIT_SLAM), "chi resta nel cerchio viene folgorato")
	r.events.clear()
	r.h["inv"] = 0.0
	b.chain = 0
	b._go("slam_tel")
	run_for(r, ClimbBoss.SLAM_LOCK + 0.05)
	b.p["x"] = b.target.x + (40.0 if b.target.x < 0.0 else -40.0)
	run_for(r, ClimbBoss.SLAM_TEL - ClimbBoss.SLAM_LOCK + 0.2)
	check(has_event(r, "boss_fulmine", 1) and not has_event(r, "male"), "uscendo dal cerchio fermo si schiva")

	# fuori dalla scarica il bronzo para tutto
	var fire := still()
	fire["fire"] = true
	b._go("idle")
	b.cool = 99.0
	b.bolts.clear()
	b.p["x"] = 0.0
	b.p["z"] = 40.0
	var whole := b.hp
	r.events.clear()
	run_for(r, 1.6, fire)
	check(is_equal_approx(b.hp, whole) and has_event(r, "boss_parato"), "a isolatori spenti il bronzo para i dardi")

	# il pendolo: dentro la fascia a terra si prende, fuori o in aria no
	for row: Array in [[0.0, 0.0, true], [90.0, 0.0, false], [0.0, 20.0, false]]:
		r.events.clear()
		r.h["inv"] = 0.0
		b.band_x = 0.0
		b.p["x"] = float(row[0])
		b.p["z"] = 10.0
		b.p["y"] = float(row[1])
		b.p["vy"] = 0.0 if float(row[1]) <= 0.0 else 0.001
		b._go("sweep")
		var hit := false
		for i in 120:
			b.p["y"] = float(row[1])
			b.p["vy"] = 0.0
			b.step(1.0 / 60.0, still())
			if has_event(r, "male", ClimbBoss.HIT_SWEEP):
				hit = true
				break
		check(hit == bool(row[2]), "il pendolo " + ("prende chi sta nella fascia" if row[2] else ("non prende fuori dalla fascia" if float(row[0]) > 0.0 else "si salta")))
	b.p["y"] = 0.0
	b.p["vy"] = 0.0

	# il rintocco: onde, poi gli isolatori si scoprono e i dardi li cercano
	for high: bool in [false, true]:
		r.events.clear()
		b.waves = [{"r": 100.0, "delay": 0.0, "hit": false}]
		b.p["x"] = 0.0
		b.p["z"] = ClimbBoss.WAVE_FROM.y + 108.0
		b.p["y"] = 20.0 if high else 0.0
		r.h["inv"] = 0.0
		b._waves(0.065)
		check(has_event(r, "male", ClimbBoss.HIT_WAVE) != high, "l'onda " + ("si salta" if high else "presa a terra ferisce"))
	b.p["y"] = 0.0
	b.waves.clear()
	r.events.clear()
	b._go("toll_tel")
	run_for(r, ClimbBoss.TOLL_TEL + ClimbBoss.TOLL_TIME + 0.1)
	check(b.state == "open" and has_event(r, "boss_aperto") and b.weak_point() == b.shackle_pos(b.side), "dopo il rintocco gli isolatori sono scoperti")
	var before: float = b.shackles[b.side]
	b.p["x"] = 0.0
	b.p["z"] = 40.0
	b.waves.clear()
	run_for(r, 1.2, fire)
	check(float(b.shackles[b.side]) < before or b.hp < whole, "i dardi cercano l'isolatore (%d -> %d)" % [int(before), int(b.shackles[b.side])])

	# fase 2: la furia attende la fine dell'apertura, poi insegna Pendolo -> Fulmine
	b.waves.clear()
	b._go("open")
	b.state_t = 1.0
	b.phase = 1
	b.fury_pending = false
	b.side = 0
	b.shackles = [8.0, 8.0, 8.0, 9.0]
	b.hp = 33.0
	r.events.clear()
	b._hit(b.shackle_pos(0))
	check(b.phase == 2 and b.fury_pending and b.state == "open", "a meta' vita la furia non cancella l'apertura in corso")
	check(is_equal_approx(b._speed(), 1.0), "la finestra open in corso conserva la velocita' della fase 1")
	run_for(r, 0.5)
	check(b.state == "open", "l'apertura prosegue dopo il passaggio di fase")
	b.state_t = ClimbBoss.OPEN_TIME
	run_for(r, 1.0)
	check(b.state == "fury" and b.force_combo and b.combo_first and has_event(r, "boss_furia"), "dopo il recupero comincia la furia con combinazione garantita")
	r.events.clear()
	run_for(r, ClimbBoss.FURY_TIME + 0.1)
	check(not has_event(r, "male"), "la furia spettacolare non infligge danno")
	check(b.state == "sweep_tel" and b.last_kind == "sweep_bolt" and is_equal_approx(b.tel_time, ClimbBoss.COMBO_FIRST_TEL), "il primo attacco dopo la furia e' la combinazione con avviso lungo")
	b.last_kind = "sweep_bolt"
	b.combo_sweep = true
	b._go("sweep")
	run_for(r, ClimbBoss.SWEEP_TIME / b._speed() + 0.1)
	check(b.state == "slam_tel" and not b.combo_sweep, "il pendolo della combinazione si concatena al fulmine")
	check(ClimbBoss.SLAM_TEL / b._speed() >= 0.85, "il fulmine lascia almeno 0,85 secondi di avviso")

	# rintocco di fase 2: da quattro a cinque onde (a caso), ultima piu' veloce e ben segnalata
	b.phase = 2
	b.fury_pending = false
	b._go("toll_tel")
	run_for(r, ClimbBoss.TOLL_TEL / b._speed() + 0.05)
	check(b.waves.size() >= 4 and b.waves.size() <= 5, "il rintocco di fase 2 crea quattro o cinque onde")
	var fast_wave: Dictionary = b.waves[b.waves.size() - 1]
	var previous_wave: Dictionary = b.waves[b.waves.size() - 2]
	check(is_equal_approx(float(fast_wave["speed"]), ClimbBoss.FURY_WAVE_SPEED) and float(fast_wave["delay"]) - float(previous_wave["delay"]) >= ClimbBoss.FURY_WAVE_GAP - 0.001, "l'ultima onda e' piu' veloce e distaccata")
	r.events.clear()
	for i in 60 * 7:
		b._waves(1.0 / 60.0)
	check(has_event(r, "boss_onda_furia"), "l'onda veloce ha un segnale distinto")
	b.phase = 2
	b.fury_pending = false
	b.force_combo = false
	b.since_toll = 0
	for seed_v in 8:
		r.rng.seed = seed_v
		b.last_kind = "sweep_bolt"
		b._choose()
		check(b.last_kind != "sweep_bolt", "la combinazione non si ripete subito (seed %d)" % seed_v)

	# rotti i quattro isolatori: cortocircuito, poi precipita
	b._go("open")
	for i in ClimbBoss.INS_N:
		b.shackles[i] = 0.0
	b.shackles[3] = 2.0
	b.side = 3
	b.hp = 2.0
	r.events.clear()
	b._hit(b.shackle_pos(3))
	check(b.state == "collapse" and has_event(r, "boss_manetta", 3) and has_event(r, "boss_corto"), "rotto l'ultimo isolatore lo regge solo la corrente")
	run_for(r, ClimbBoss.COLLAPSE_TIME + 0.1)
	check(b.state == "dead" and has_event(r, "boss_morto", ClimbBoss.SOULS) and not r.at_goal(), "precipita, lascia le istanti e il fulmine va ancora preso")
	b.p["x"] = ClimbBoss.JAR.x
	b.p["z"] = ClimbBoss.JAR.y
	run_for(r, 2.3)
	check(r.at_goal(), "raccolto il fulmine la scalata e' finita")
	r.restart(r.top)
	check(not b.active() and b.hp == ClimbBoss.MAX_HP and b.waves.is_empty(), "ripartendo il duello torna da capo")
	check(b.phase == 1 and not b.fury_pending and not b.force_combo and not b.combo_sweep, "ripartendo si cancellano furia e combinazioni della fase 2")

	var wins := 0
	for s in 6:
		var res := duel(40 + s, 1.0 + 3 * ClimbRules.FLASK_HEAL)
		wins += 1 if res["win"] else 0
		print("CAMPANARO    colpi: ", res.get("by", {}))
		print("CAMPANARO    pilota %d: %s in %.0f s, colpi subiti %d, vita rimasta al boss %d" % [s, "vince" if res["win"] else "perde", res["time"], res["hurt"], int(res["hp"])])
	check(wins >= 4, "il pilota delle prove riesce a vincere (%d su 6)" % wins)
	print("CAMPANARO ESITO=", "OK" if errors == 0 else "FALLITO (%d errori)" % errors)
	r.boss.r = null
	r.puzzles.rules = null
	quit(errors)
