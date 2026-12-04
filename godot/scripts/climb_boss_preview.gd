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
	tower.bot = func(_t) -> Dictionary: return ClimbBossPreview._still(b.state == "open")
	# ogni posa riparte da zero: i colpi della posa prima non devono uccidere il custode
	for i in ClimbBoss.INS_N:
		b.shackles[i] = ClimbBoss.INS_HP
	b.hp = ClimbBoss.MAX_HP
	b.phase = 1
	b.chain = 0
	b.tel_time = ClimbBoss.SWEEP_TEL
	b.side = side
	b.band_x = hero.x
	b.p["x"] = hero.x
	b.p["z"] = hero.y
	b.target = hero
	b.cool = 999.0
	b.waves.clear()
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
	if OS.get_cmdline_user_args().has("--gigopose"):      # le pose chiave delle braccia, ferme, una per scatto
		b.start()
		tower.rules.h["state"] = "walk"
		await _until(m, tower, "pose_attesa", "idle", 0.3)
		b.cool = 999.0
		for name: String in tower.summit.figure.POSES:
			tower.summit.figure.pose_override = name
			await ClimbTest.frames(m, 90)
			await ClimbTest.shot(m, "posa_" + name)
			print("CAMPANARO SHOT posa_", name)
		m.get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--gigointro"):      # solo la cutscene d'ingresso, a scatti
		tower.rules.intro_needed = true
		tower.rules.h["state"] = "walk"
		tower.rules.h["u"] = float(tower.rules.floors[tower.rules.top]["a"]) + 30.0
		for n in 9:
			await ClimbTest.frames(m, 1)
			var wait := Time.get_ticks_msec()
			while Time.get_ticks_msec() - wait < 1600:
				await ClimbTest.frames(m, 1)
			await ClimbTest.shot(m, "intro_%d" % n)
			print("CAMPANARO SHOT intro_%d" % n)
		m.get_tree().quit()
		return
	b.start()
	tower.rules.h["state"] = "walk"
	# l'ingresso, in cinque momenti
	await _until(m, tower, "ingresso1", "rise", 1.1)
	await _until(m, tower, "ingresso2", "rise", 3.8)
	await _until(m, tower, "ingresso3", "rise", 5.4)
	await _until(m, tower, "ingresso4", "rise", 6.2)
	await _until(m, tower, "fine_ingresso", "idle", 0.05)
	b.cool = 999.0
	await _until(m, tower, "arrivo", "idle", 1.2)
	Engine.time_scale = 0.25
	await _pose(m, tower, "evoca", "slam_tel", "slam_tel", 0.3, Vector2(34, 30))
	await _until(m, tower, "mira", "slam_tel", 0.6)
	await _until(m, tower, "indica", "slam_tel", 0.9)
	await _until(m, tower, "tuono", "slam", 0.05)
	Engine.time_scale = 1.0
	await _pose(m, tower, "fulmine", "slam_tel", "stuck", 0.05, Vector2(-30, 40))
	Engine.time_scale = 0.25        # al rallentatore: gli scatti cadono nell'istante voluto
	await _pose(m, tower, "avviso_pendolo", "sweep_tel", "sweep_tel", 0.7, Vector2(10, 40))
	await _until(m, tower, "pendolo1", "sweep", 0.45)
	await _until(m, tower, "pendolo2", "sweep", 0.9)
	await _until(m, tower, "pendolo3", "sweep", 1.9)
	await _pose(m, tower, "rintocco", "toll_tel", "toll", 0.2, Vector2(-20, 44))
	await _until(m, tower, "scarica", "open", 1.0)
	Engine.time_scale = 1.0
	for i in 3:
		b.shackles[i] = 0.0
	b.shackles[3] = 1.0
	b.hp = 1.0
	await _pose(m, tower, "isolatori_rotti", "open", "open", 0.6, Vector2(18, 40), 3)
	b._hit(b.shackle_pos(3))
	await _until(m, tower, "corto", "collapse", 1.0)
	await _until(m, tower, "fulmine_finale", "collapse", 1.45)
	await _until(m, tower, "cade", "dead", 0.7)
	var f0 := Engine.get_process_frames()
	var m0 := Time.get_ticks_msec()
	await ClimbTest.frames(m, 90)
	print("CAMPANARO SHOT fotogrammi al secondo: %.0f" % ((Engine.get_process_frames() - f0) * 1000.0 / maxf(1.0, Time.get_ticks_msec() - m0)))
	m.get_tree().quit()
