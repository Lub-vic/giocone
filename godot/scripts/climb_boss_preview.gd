class_name ClimbBossPreview
extends RefCounted
## Scatti del duello in vetta nella scena vera: Godot --path godot -- --campanaroshot (non salva la partita).


static func _still(fire := false) -> Dictionary:
	return {"dir": 0.0, "depth": 0.0, "jump": false, "dash": false, "fire": fire, "flask": false}


## manda avanti il duello finche' non arriva a "state" da "upto" secondi, poi scatta
static func _until(m, tower: ClimbTower, tag: String, state: String, upto: float) -> void:
	var b: ClimbBoss = tower.rules.boss
	var guard := 0
	while not (b.state == state and b.state_t >= upto) and guard < 1500:
		tower.rules.h["inv"] = 0.9
		tower.main.player.hp = tower.main.player.max_hp
		guard += 1
		await ClimbTest.frames(m, 1)
		tower.rules.h["inv"] = 0.0
	await ClimbTest.shot(m, "vetta_" + tag)
	print("CAMPANARO SHOT ", tag, ": stato=", b.state, " t=", snappedf(b.state_t, 0.01), " vita=", int(b.hp))


## fa partire il duello dallo stato "from" (la preparazione dell'attacco)
static func _pose(m, tower: ClimbTower, tag: String, from: String, state: String, upto: float, hero: Vector2, side := 1) -> void:
	var b: ClimbBoss = tower.rules.boss
	tower.bot = func(_t) -> Dictionary: return ClimbBossPreview._still(b.state in ["stuck", "collapse"])
	# ogni posa riparte da zero: i colpi della posa prima non devono uccidere il custode
	b.shackles = [ClimbBoss.SHACKLE_HP, ClimbBoss.SHACKLE_HP]
	b.face_hp = ClimbBoss.FACE_HP
	b.hp = ClimbBoss.MAX_HP
	b.phase = 1
	b.chain = 0
	b.tel_time = ClimbBoss.SWEEP_TEL
	b.side = side
	b.p["x"] = hero.x
	b.p["z"] = hero.y
	b.target = hero
	b.cool = 999.0
	b.waves.clear()
	b.hands = [ClimbBoss.REST[0], ClimbBoss.REST[1]]
	b._go(from)
	await _until(m, tower, tag, state, upto)


static func run(m) -> void:
	m.auto_doors = false
	await ClimbTest.frames(m, 20)
	m.build_area("world")
	m.state = "play"
	m.spawns.clear()
	var home: Vector2 = m.cell_pos(m.free_near(m.ENTR["d7"] + Vector2i(0, 9)))
	m.ensure_area(home, 2)
	m.player.position = home
	m.day_t = 0.0
	await ClimbTest.frames(m, 30)
	for foe in m.enemies.duplicate():
		if is_instance_valid(foe):
			m.enemies.erase(foe)
			foe.queue_free()
	m.spawns.clear()
	m.climb_practice_start()
	var tower = m.ufo
	if not tower is ClimbTower:
		push_error("CAMPANARO SHOT: la scalata non e' partita")
		m.get_tree().quit(1)
		return
	await ClimbTest.frames(m, 20)
	tower.rules.no_bells = true
	tower.rules.puzzles.solve_all()
	await ClimbTest.place(m, tower, tower.rules.top, float(tower.rules.floors[tower.rules.top]["a"]) + 10.0)
	m.weather_forced = true
	m.weather = ""
	var b: ClimbBoss = tower.rules.boss
	tower.bot = func(_t) -> Dictionary: return ClimbBossPreview._still()
	b.start()
	tower.rules.h["state"] = "walk"
	# l'ingresso, in quattro momenti
	await _until(m, tower, "ingresso1", "rise", 1.65)
	await _until(m, tower, "ingresso2", "rise", 3.8)
	await _until(m, tower, "ingresso3", "rise", 5.25)
	await _until(m, tower, "ingresso3b", "rise", 5.9)
	await _until(m, tower, "ingresso4", "rise", 6.95)
	await _until(m, tower, "fine_ingresso", "idle", 0.05)
	b.cool = 999.0
	await _until(m, tower, "arrivo", "idle", 1.2)
	await _pose(m, tower, "alzata", "slam_tel", "slam_tel", 0.74, Vector2(34, 30))
	await _pose(m, tower, "manetta", "slam_tel", "stuck", 0.7, Vector2(36, 34))
	Engine.time_scale = 0.25        # al rallentatore: gli scatti cadono nell'istante voluto
	await _pose(m, tower, "avviso_giro", "sweep_tel", "sweep_tel", 0.7, Vector2(26, 40), 0)
	await _until(m, tower, "spazzata", "sweep", 0.4)
	# la spazzata a quattro momenti, da tutte e due le mani
	for hand_side in 2:
		await _pose(m, tower, "giro%d_0" % hand_side, "sweep_tel", "sweep", 0.06, Vector2(0, 76), hand_side)
		await _until(m, tower, "giro%d_1" % hand_side, "sweep", 0.22)
		await _until(m, tower, "giro%d_2" % hand_side, "sweep", 0.4)
		await _until(m, tower, "giro%d_3" % hand_side, "sweep", 0.58)
	await _pose(m, tower, "rintocco", "toll_tel", "toll", 0.5, Vector2(-20, 44))
	await _until(m, tower, "rintocco2", "toll", 1.15)
	Engine.time_scale = 1.0
	b.shackles = [0.0, 0.0]
	b.hp = b.face_hp
	await _pose(m, tower, "volto", "collapse", "collapse", 1.5, Vector2(18, 40))
	var f0 := Engine.get_process_frames()
	var m0 := Time.get_ticks_msec()
	await ClimbTest.frames(m, 90)
	print("CAMPANARO SHOT fotogrammi al secondo: %.0f" % ((Engine.get_process_frames() - f0) * 1000.0 / maxf(1.0, Time.get_ticks_msec() - m0)))
	m.get_tree().quit()
