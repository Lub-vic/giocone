class_name WheelTest
extends RefCounted
## Prova (--ruotatest): la tappa della ruota nel mondo vero: lo scorrimento parte dalla palude, ha i suoi incontri e
## la ruota in fondo; arrivati, la tappa si chiude col rampino. Scatti in user://ruota_*.png. Non salva la partita.

static var errors: Array[String] = []


static func check(ok: bool, what: String) -> void:
	if not ok:
		errors.append(what)
	print("RUOTA ", "ok      " if ok else "ERRORE  ", what)


static func frames(m, n: int) -> void:
	for i in n:
		if m.state in ["dialog", "story", "pick", "menu"]:
			m.state = "play"
		m.player.hp = m.player.max_hp
		await m.get_tree().process_frame


static func snap(m, name: String) -> void:
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://ruota_%s.png" % name)


static func run(m) -> void:
	errors.clear()
	m.auto_doors = false
	await frames(m, 20)
	m.build_area("world")
	m.state = "play"
	m.persist["bosses"] = {"boss_jailer": true}
	m.persist["journey"] = m.JOURNEY_N
	m.persist["journey_v"] = Missions.VERSION
	Story.flags(m)[Story.INV] = true
	Story.flags(m)[Story.CHRONO] = true
	Story.flags(m)[W3DCine.FLAG] = true
	Story.lib_t = -1.0
	m.persist.erase(Campaign.SITES)
	m.persist[Campaign.PHASE_SHOWN] = true
	m.persist.erase(Campaign.GRAPPLE)
	Campaign.reset_runtime()
	# il duello si prova a parte: qui si percorre la pista come dopo averlo vinto
	m.persist["duello_pioggia"] = true
	var step := Campaign.list().find(Campaign.find("a2_ruota"))
	m.persist[Campaign.STEP] = step
	m.spawns.clear()
	m.enemies.clear()
	var s := Campaign.step(m)
	check(str(s["tipo"]) == "scorrimento", "la tappa della ruota e' uno scorrimento")
	var cells: Array = SideRoad.route_cells(m, s)
	var swamp: int = cells.filter(func(c): return m.biome_at(c.x, c.y) == 3).size()
	print("RUOTA    via di %d celle, di cui %d nella palude; da %s a %s" % [cells.size(), swamp, cells[0], cells.back()])
	check(cells.size() >= 150 and swamp >= 60, "il tratto parte nella palude ed e' lungo")
	var start := Campaign.side_start(m, s)
	check(m.biome_at(start.x, start.y) == 3, "la partenza e' nella palude")
	await CampaignTest.go(m, m.cell_pos(start) + Vector2(0, 14 * 16), 20)
	Campaign.armed = true
	await CampaignTest.go(m, m.cell_pos(start), 2)
	CampaignTest.tick(m)
	check(m.side_road != null, "alla partenza comincia lo scorrimento")
	if m.side_road == null:
		finish(m)
		return
	var road: SideRoad = m.side_road
	var p: SidePlay = road.play
	check(p.objective().begins_with("RECUPERA LA RUOTA"), "l'obiettivo parla della ruota: " + p.objective())
	var kinds := {}
	var guards := 0
	for meet: Dictionary in p.meetings:
		for k in meet["group"]:
			kinds[k] = int(kinds.get(k, 0)) + 1
		if meet.has("knight"):
			guards += 1
	print("RUOTA    incontri: ", p.meetings.size(), " ", kinds, " guardiani ", guards)
	check(p.meetings.size() >= 8 and guards >= 1, "ci sono incontri e un guardiano in fondo")
	check(kinds.has("spider") or kinds.has("zombie"), "i nemici sono quelli della palude")
	p.use_auto = true
	road.frozen = false
	var i := 0
	for at: float in [p.start_x + 3.0, p.length * 0.36, p.length * 0.7, p.length - 9.0]:
		await WheelTest._put(m, at)
		await frames(m, 150 if i == 0 else 90)
		await snap(m, "%d" % i)
		i += 1
		if m.side_road == null:
			break
	# gli ultimi metri a piedi, senza danni: la ruota si raggiunge davvero e la tappa si chiude da sola
	if m.side_road != null:
		await WheelTest._put(m, p.length - 7.0)
		for meet2: Dictionary in p.meetings:
			meet2["done"] = true
		p._clear_enemies()
		p.auto = {"dir": 1.0}
		var t0 := Time.get_ticks_msec()
		while m.side_road != null and Time.get_ticks_msec() - t0 < 40000:
			m.player.inv = 1.0
			await frames(m, 1)
	await frames(m, 20)
	check(m.side_road == null and Campaign.index(m) == step + 1, "arrivati in fondo la tappa si chiude")
	check(Campaign.has_grapple(m), "si ottiene il rampino")
	check(str(Campaign.step(m).get("id", "")) == "a2_ponte", "dopo viene il ponte")
	var here := Vector2i((m.player.position / 16.0).floor())
	check(m.free_at(m.player.position, 4.0), "si resta in fondo alla via, in un punto libero (bioma %d)" % m.biome_at(here.x, here.y))
	finish(m)


static func _put(m, at: float) -> void:
	var p: SidePlay = m.side_road.play
	p.over = ""
	p._restart_at(at)
	p.checkpoint = at
	p._place_hero()
	m.ensure_area(m.player.position, 2)


static func finish(m) -> void:
	print("RUOTA ESITO=", "OK" if errors.is_empty() else "FALLITO (%d errori)" % errors.size())
	for e in errors:
		print("RUOTA   - ", e)
	m.get_tree().quit(0 if errors.is_empty() else 1)
