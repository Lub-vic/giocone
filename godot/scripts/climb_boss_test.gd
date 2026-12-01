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
			return {"win": false, "time": i / 60.0, "hurt": hurt, "hp": r.boss.hp, "by": by}
		if r.boss.got_bolt:
			return {"win": true, "time": i / 60.0, "hurt": hurt, "hp": 0.0}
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
	check(b.state == "idle", "si alza oltre il bordo prima di attaccare")

	# schianto: preso e schivato
	r.events.clear()
	r.h["inv"] = 0.0
	b.target = Vector2(b.p["x"], b.p["z"])
	b._go("slam_tel")
	run_for(r, ClimbBoss.SLAM_TEL + 0.3)
	check(b.state == "stuck" and has_event(r, "male", 34), "chi resta nel cerchio viene schiacciato")
	r.events.clear()
	r.h["inv"] = 0.0
	b._go("slam_tel")
	run_for(r, ClimbBoss.SLAM_LOCK + 0.05)
	b.p["x"] = b.target.x + (40.0 if b.target.x < 0.0 else -40.0)
	run_for(r, ClimbBoss.SLAM_TEL - ClimbBoss.SLAM_LOCK + 0.3)
	check(b.state == "stuck" and not has_event(r, "male"), "uscendo dal cerchio fermo si schiva")

	# la manetta si colpisce solo con la mano piantata
	var before: float = b.shackles[b.side]
	b.p["x"] = b.shackle_pos(b.side).x * 0.8
	b.p["z"] = b.shackle_pos(b.side).z + 44.0
	var fire := still()
	fire["fire"] = true
	run_for(r, 1.2, fire)
	check(float(b.shackles[b.side]) < before, "i dardi cercano la manetta (%d -> %d)" % [int(before), int(b.shackles[b.side])])
	b._go("idle")
	b.cool = 99.0
	b.bolts.clear()
	var whole := b.hp
	run_for(r, 1.0, fire)
	check(is_equal_approx(b.hp, whole), "a mani libere il saio para i colpi")

	# spazzata e onde: a terra si prendono, in aria no
	for high: bool in [false, true]:
		r.events.clear()
		b.waves = [{"r": 100.0, "delay": 0.0, "hit": false}]
		b.p["x"] = 0.0
		b.p["z"] = ClimbBoss.WAVE_FROM.y + 108.0
		b.p["y"] = 20.0 if high else 0.0
		r.h["inv"] = 0.0
		b._waves(0.065)
		check(has_event(r, "male", 25) != high, "l'onda " + ("si salta" if high else "presa a terra ferisce"))

	# rotte le due manette crolla e il volto si apre
	b.shackles = [0.0, 1.0]
	b.side = 1
	b.hp = 1.0 + b.face_hp
	b._go("stuck")
	b._hit(b.shackle_pos(1))
	check(b.state == "collapse", "spezzata la seconda manetta crolla")
	run_for(r, 1.0)
	check(b.face_open() and b.weak_point() == b.face_pos(), "il volto si apre ed e' il punto da colpire")
	b._hit(b.face_pos())
	check(is_equal_approx(b.face_hp, ClimbBoss.FACE_HP - 3.0), "sul volto ogni dardo vale di piu'")
	b.face_hp = 2.0
	r.events.clear()
	b._hit(b.face_pos())
	check(b.state == "dead" and has_event(r, "boss_morto", ClimbBoss.SOULS) and not r.at_goal(), "cade, lascia le anime e il fulmine va ancora preso")
	b.p["x"] = ClimbBoss.JAR.x
	b.p["z"] = ClimbBoss.JAR.y
	run_for(r, 2.3)
	check(r.at_goal(), "raccolto il fulmine la scalata e' finita")
	r.restart(r.top)
	check(not b.active() and b.hp == ClimbBoss.MAX_HP and b.waves.is_empty(), "ripartendo il duello torna da capo")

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
