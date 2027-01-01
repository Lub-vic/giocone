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


## Ripresa del duello col cell shading (prova): fotogrammi in user://gigo_film, con --fixed-fps 30. --senzacel = com'e' nel gioco
static func _film(m, tower: ClimbTower) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://gigo_film"))
	var b: ClimbBoss = tower.rules.boss
	b.start()
	tower.rules.h["state"] = "walk"
	await ClimbTest.frames(m, 2)
	if not OS.get_cmdline_user_args().has("--senzacel"):
		CelColossi.metti(m, true)
	await ClimbTest.frames(m, 4)
	var n := [0]
	# [stato di partenza ("" = si prosegue), fino a questo stato, secondi in quello stato, dove sta Kilgore]
	for s: Array in [["", "idle", 1.0, Vector2.ZERO], ["slam_tel", "idle", 0.7, Vector2(34, 30)], ["sweep_tel", "idle", 0.6, Vector2(10, 40)],
			["toll_tel", "open", 1.8, Vector2(-20, 44)], ["fury", "idle", 0.5, Vector2(0, 40)], ["open", "open", 1.4, Vector2(18, 40)], ["catena", "open", 3.2, Vector2(18, 40)], ["fine", "dead", 1.6, Vector2(18, 40)]]:
		var solo := ""      # --solo=catena,fine: solo quei pezzi del film
		for a: String in OS.get_cmdline_user_args():
			if a.begins_with("--solo="):
				solo = a.trim_prefix("--solo=")
		if solo != "" and not str(s[0]) in solo.split(","):
			continue
		if s[0] == "fine":
			for i in ClimbBoss.INS_N:
				b.shackles[i] = 0.0
			b.shackles[3] = 1.0
			b.hp = 1.0
			b.side = 3
			b._hit(b.shackle_pos(3))
		elif s[0] == "catena":      # una sola catena si spezza: si vede come cade e come lui pende da quella parte
			b._go("open")
			b.side = 1
			b.shackles[1] = 1.0
			b._hit(b.shackle_pos(1))
		elif s[0] != "":
			b.chain = 1 if s[0] == "slam_tel" else 0
			b.tel_time = ClimbBoss.SWEEP_TEL
			b.side = 3 if s[0] == "open" else 1
			b.band_x = s[3].x
			b.p["x"] = s[3].x
			b.p["z"] = s[3].y
			b.target = s[3]
			b.waves.clear()
			b._go(s[0])
		print("GIGO FILM ", n[0], " ", s[0])
		var ultimo := ""
		for k in 420:
			b.cool = 999.0
			tower.rules.h["inv"] = 0.9
			tower.main.player.hp = tower.main.player.max_hp
			m.hud.visible = false
			await m.get_tree().process_frame
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_jpg("user://gigo_film/f_%04d.jpg" % n[0], 0.92)
			n[0] += 1
			if b.state != ultimo:
				ultimo = b.state
				print("   ", n[0], " ", ultimo)
			if b.state == s[1] and b.state_t >= s[2]:
				break
	m.get_tree().quit()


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
	if OS.get_cmdline_user_args().has("--gigofilm"):
		await _film(m, tower)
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
