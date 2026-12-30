class_name ChaseTest
extends RefCounted
## Prova (--inseguimentotest): l'inseguimento nel mondo vero. Il carro percorre da solo il tracciato e il laser mira
## alla minaccia piu' urgente. Scatti in user://inseguimento_*.png. Non salva la partita.

static var errors: Array[String] = []


static func check(ok: bool, what: String) -> void:
	if not ok:
		errors.append(what)
	print("CARRO ", "ok      " if ok else "ERRORE  ", what)


static func frames(m, n: int) -> void:
	for i in n:
		if m.state in ["dialog", "story", "pick", "menu"]:
			m.state = "play"
		m.player.hp = m.player.max_hp
		await m.get_tree().process_frame


static func snap(m, name: String) -> void:
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://inseguimento_%s.png" % name)


## a cosa mirare: prima le sfere in arrivo, poi cio' che sbarra la strada, poi catapulte e tiratori
static func pick(car: CarChase) -> Variant:
	if car.assisted():
		return car.lampo_p if car.lampo == "scoperto" else null
	for s in car.shots:
		if str(s["kind"]) == "sfera" and (s["p"] as Vector2).distance_to(car.at) < 11.0:
			return s["p"]
	for b in car.blocks:
		if not bool(b["down"]) and car.at.distance_to(b["p"]) < 17.0 and float(b["d"]) > car.progress - 3.0:
			var held: Array = car.guards_left(b)
			if held.is_empty():
				return b["p"]
			held.sort_custom(func(x, y): return car.at.distance_to(car.guard_at(x)) < car.at.distance_to(car.guard_at(y)))
			return car.guard_at(held[0])
	var best: Variant = null
	var far := 18.0
	for c in car.catapults:
		var d: float = car.at.distance_to(c["p"])
		if d < far:
			far = d
			best = c["p"]
	if best != null:
		return best
	for a in car.attackers:
		if car.standing(a):
			var d2: float = car.at.distance_to((a["post"] as Vector2) / 16.0)
			if d2 < far:
				far = d2
				best = (a["post"] as Vector2) / 16.0
	return best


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
	m.persist["opened"] = {}
	m.persist[Campaign.PHASE_SHOWN] = true
	m.persist[Campaign.GRAPPLE] = true
	Campaign.reset_runtime()
	var step := Campaign.list().find(Campaign.find("a2_fuga"))
	m.persist[Campaign.STEP] = step
	m.spawns.clear()
	m.enemies.clear()
	var s := Campaign.step(m)
	var site := Campaign.site_cell(m, s)
	var route: Array = Campaign.chase_route(m, s["tratte"], site)
	var length := 0.0
	for i in range(1, route.size()):
		length += (route[i] as Vector2).distance_to(route[i - 1])
	print("CARRO    percorso: %d punti, %.0f celle (prima la guida era di circa 289)" % [route.size(), length])
	check(length > 1400.0, "il percorso e' lungo: %.0f celle" % length)
	await CampaignTest.go(m, m.cell_pos(site) + Vector2(0, 7 * 16), 200)
	await snap(m, "0_fermo_nel_bosco")
	Campaign.armed = true
	await CampaignTest.go(m, m.cell_pos(site) + Vector2(0, 3 * 16), 4)
	CampaignTest.tick(m)
	check(m.ufo is CarChase, "arrivando al carro comincia l'inseguimento")
	if not m.ufo is CarChase:
		finish(m)
		return
	var car: CarChase = m.ufo
	if OS.get_cmdline_user_args().has("--rapido"):
		await run_lampo(m, car)
		return
	var sealed_gate: bool = m.props.any(func(p): return p.kind == "gate_top" and p.dest == "g_cat")
	car.autopilot = true
	car.autopilot = false      # da qui comanda chi gioca
	await frames(m, 8)
	await snap(m, "1_partenza_subito")
	var parked := car.at
	await frames(m, 240)
	print("CARRO    fermo: spostato %.2f celle, velocita' %.2f, gas %.2f, freno %.2f, gomma ferma %.2f" % [car.at.distance_to(parked), car.speed, Input.get_action_strength("car_gas"), Input.get_action_strength("car_brake"), car.stall_t])
	check(car.at.distance_to(parked) < 0.2 and absf(car.speed) < 0.1, "senza premere nulla il carro resta fermo: non guida da solo")
	Input.action_press("car_gas")
	var from_t := car.clock
	while car.clock - from_t < 0.7:
		await frames(m, 1)
	Input.action_release("car_gas")
	var gone := car.at.distance_to(parked)
	check(gone > 0.8, "premendo il gas parte (%.1f celle)" % gone)
	from_t = car.clock
	while car.clock - from_t < 1.5 and absf(car.speed) > 0.05:
		await frames(m, 1)
	car.at = parked
	car.speed = 0.0
	check(car.lost_pieces() == 0, "si parte col travestimento intero")
	await snap(m, "1_partenza")
	car.autopilot = true
	var shots := {}
	var stopped := {}
	var forced := false
	var jumped := false
	var most_lost := 0
	var t0 := Time.get_ticks_msec()
	var last_clock := car.clock
	var game_s := 0.0
	var worst := 0
	var last_ms := t0
	var catapults_seen := 0
	var restarts_before := 0
	var counts: Dictionary = car.counts      # resta leggibile anche quando il carro non c'e' piu'
	var gates := 0
	var held_seen := {}
	var reach_bad: Array = []
	var line_ok := {}
	while is_instance_valid(car) and m.ufo == car and Time.get_ticks_msec() - t0 < 720000:
		gates = car.gates_smashed
		var target: Variant = pick(car)
		car.auto_fire = target != null and not car.overheated
		car.auto_target = target if target != null else car.at + Vector2.from_angle(car.heading) * 8.0
		for b in car.blocks:
			if not bool(b["down"]) and absf(car.speed) < 0.5 and car.at.distance_to(b["p"]) < 11.0:
				stopped[b["k"]] = true
		for b3 in car.blocks:
			if bool(b3["down"]) or held_seen.has(b3["k"]) or car.at.distance_to(b3["p"]) > 8.0:
				continue
			var defenders: Array = car.guards_left(b3)
			if defenders.is_empty():
				continue
			held_seen[b3["k"]] = (b3["guards"] as Array).size()
			# stando fermi davanti alla barricata il mirino deve arrivare a ognuno
			var stand: Vector2 = (b3["p"] as Vector2) - (b3["way"] as Vector2) * 3.0
			for g in b3["guards"]:
				if stand.distance_to(car.guard_at(g)) > car.aim_max - 0.5:
					reach_bad.append("%d: %.1f" % [b3["k"], stand.distance_to(car.guard_at(g))])
			var before_hp := float(b3["hp"])
			car.burn_block(b3, 1000.0)
			var shielded := not bool(b3["down"]) and float(b3["hp"]) == before_hp
			# e aggirandola per i campi si viene fermati
			var keep := car.at
			var keep_speed := car.speed
			var w3: Vector2 = b3["way"]
			car.at = (b3["p"] as Vector2) + w3 * 3.0 + Vector2(-w3.y, w3.x) * 13.0
			car._hold_line()
			var stopped_there: bool = (car.at - (b3["p"] as Vector2)).dot(w3) <= -CarChase.STOP_BEFORE + 0.05
			car.at = keep
			car.speed = keep_speed
			# anche girando molto al largo, la strada oltre la barricata non viene contata
			var keep_here := car.here
			var keep_progress := car.progress
			car.here = clampi(car.cum.bsearch(float(b3["d"])), 0, car.route.size() - 1)
			car.at = car.point_at(float(b3["d"]) + 25.0)
			car.waypoint()
			var not_counted := car.progress <= maxf(keep_progress, float(b3["d"])) + 0.01
			car.at = keep
			car.here = keep_here
			car.progress = keep_progress
			line_ok[b3["k"]] = shielded and stopped_there and not_counted
		most_lost = maxi(most_lost, car.lost_pieces())
		if car.assisted() and not shots.has("lampo") and not car.lightnings.is_empty() and car.lightnings[0]["flash"] != null and float(car.lightnings[0]["t"]) > float(CarChase.BOLT_STRIKE["warn"]) + 0.03:
			shots["lampo"] = true
			await snap(m, "6_lampo_fulmini")
		if car.lampo == "scoperto" and car.lampo_t > 1.0 and not shots.has("scoperto"):
			shots["scoperto"] = true
			Input.action_press("car_laser")
			await frames(m, 10)
			await snap(m, "7_lampo_scoperto")
			Input.action_release("car_laser")
		if car.lampo == "caduto":
			shots["caduto"] = true
		catapults_seen = maxi(catapults_seen, car.catapults.size())
		if not car.strikes.is_empty() and not shots.has("cerchio") and float(car.strikes[0]["t"]) > 0.7:
			shots["cerchio"] = true
			await snap(m, "2_catapulta")
		if not shots.has("barricata") and stopped.size() > 0:
			shots["barricata"] = true
			await snap(m, "3_barricata")
		if not shots.has("pezzi") and car.lost_pieces() >= 4 and car.reveal_t < 0.0 and not car.falling.is_empty():
			shots["pezzi"] = true
			await snap(m, "4_pezzi_persi")
		if not shots.has("arrivo") and car.reveal_t > 3.7:
			shots["arrivo"] = true
			check(car.lost_pieces() == ChaseModels.PIECES.size(), "a Vespra e' caduto anche l'ultimo pezzo")
			await snap(m, "5_a_vespra")
		# dopo la seconda barricata si fa fermare il carro apposta
		if not forced and car.blocks_left() <= 2 and car.progress > float(car.checkpoint["progress"]) + 25.0 and car.stall_t <= 0.0:
			forced = true
			restarts_before = car.counts["ripartenze"]
			var saved_progress := float(car.checkpoint["progress"])
			car.shield_t = 0.0
			car.hurt(500.0)
			check(car.hull <= 0.0 and car.stall_t > 0.0, "a vita finita il carro si ferma")
			var t1 := Time.get_ticks_msec()
			while car.counts["ripartenze"] == restarts_before and Time.get_ticks_msec() - t1 < 20000:
				await frames(m, 1)
			check(car.counts["ripartenze"] == restarts_before + 1 and car.hull == CarChase.HULL and absf(car.progress - saved_progress) < 6.0,
					"si riparte dall'ultima barricata col carro rimesso in sesto (a %.0f celle)" % car.progress)
		# oltre le 88 mph il carro salta nel tempo: sparisce, lascia il fuoco e riappare indietro
		if forced and not jumped and car.stall_t <= 0.0 and car.reveal_t < 0.0 and not car.assisted() and car.salto == "":
			jumped = true
			car.autopilot = false
			var p0 := car.progress
			car.speed = 22.0
			car.jump_charge = CarChase.JUMP_CHARGE
			car._update_88(0.01)
			check(car.salto != "" and not car.ship.visible and car.fire.size() == 2, "oltre le 88 mph il carro sparisce lasciando due strisce di fuoco (%s)" % car.salto)
			await snap(m, "6_salto88")
			var t2 := Time.get_ticks_msec()
			while car.salto != "" and Time.get_ticks_msec() - t2 < 20000:
				await frames(m, 1)
			check(car.salto == "" and car.ship.visible and int(car.counts.get("salti", 0)) == 1, "dopo il salto il carro riappare")
			car.autopilot = true
		# se il pilota automatico muore di continuo, si va avanti senza danni e lo si segnala
		if car.counts["ripartenze"] >= 5 and not car.invincible:
			car.invincible = true
			print("CARRO    il pilota automatico si e' fermato troppe volte: da qui senza danni")
		await frames(m, 1)
		if is_instance_valid(car) and m.ufo == car:
			game_s += maxf(car.clock - last_clock, 0.0)
			last_clock = car.clock
		var now := Time.get_ticks_msec()
		if shots.size() > 0:
			worst = maxi(worst, now - last_ms)
		last_ms = now
	await frames(m, 20)
	var c: Dictionary = counts
	print("CARRO    durata di gioco %.0f s, veri %.0f s; dardi %d, sfere %d, massi %d, colpi subiti %d, ripartenze %d, cancelli %d" % [game_s,
			(Time.get_ticks_msec() - t0) / 1000.0, c.get("dardi", 0), c.get("sfere", 0), c.get("massi", 0), c.get("colpi", 0), c.get("ripartenze", 0), gates])
	check(c.get("dardi", 0) > 8 and c.get("sfere", 0) > 3 and c.get("massi", 0) > 3, "il carro e' attaccato da dardi, magie e catapulte")
	check(c.get("colpi", 0) > 0 and most_lost >= 2, "i colpi strappano pezzi del travestimento (%d)" % most_lost)
	check(catapults_seen > 0, "ci sono catapulte lungo la strada")
	print("CARRO    difensori per barricata: ", held_seen)
	check(held_seen.size() == CarChase.BLOCKS.size(), "ogni barricata ha i suoi difensori")
	check(line_ok.size() == CarChase.BLOCKS.size() and line_ok.values().all(func(v): return v), "coi difensori in piedi non si brucia ne' si aggira: %s" % str(line_ok))
	check(reach_bad.is_empty(), "da fermi il mirino arriva a tutti i difensori %s" % str(reach_bad))
	check(stopped.size() == CarChase.BLOCKS.size(), "tutte le barricate fermano il carro: %d di %d" % [stopped.size(), CarChase.BLOCKS.size()])
	check(forced, "provata la ripartenza")
	print("CARRO    Lampo: fulmini %d, volte scoperto %d" % [c.get("fulmini", 0), c.get("scoperte", 0)])
	check(shots.has("lampo") and shots.has("scoperto") and shots.has("caduto"), "Lampo arriva, lancia fulmini, si scopre e cade")
	check(m.ufo == null and Campaign.index(m) == step + 1, "arrivati a Vespra la tappa si chiude")
	check(m.player.position.distance_to(m.cell_pos(m.SEEDS[0])) < 16.0 * 16.0, "si scende in paese")
	check(m.enemies.filter(func(e): return is_instance_valid(e) and e.has_meta("inseguimento")).is_empty(), "gli agguati spariscono con la missione")
	# la strada deve essere percorribile da chi guida davvero (il cancello e' ormai sfondato)
	var blocked: Array = await CampaignTest._blocked_road(m, route)
	blocked = blocked.filter(func(q): return not m.gate_cell.values().any(func(g): return Vector2(q - g).length() < 4.0))
	if sealed_gate:
		check(not m.persist["opened"].has("gate:g_cat") and m.props.any(func(p): return p.kind == "gate_top" and p.dest == "g_cat") and m.block.has(m.gate_cell["g_cat"]),
				"il ponte della cattedrale torna sigillato")
	else:
		print("CARRO    il cancello della cattedrale era gia' aperto in questa partita: sigillo non provato")
	print("CARRO    punti bloccati sul percorso: ", blocked.size(), " ", blocked.slice(0, 10))
	check(blocked.is_empty(), "il percorso e' libero per il carro")
	finish(m)


static func finish(m) -> void:
	print("CARRO ESITO=", "OK" if errors.is_empty() else "FALLITO (%d errori)" % errors.size())
	for e in errors:
		print("CARRO   - ", e)
	m.get_tree().quit(0 if errors.is_empty() else 1)


## prova rapida (-- --inseguimentotest --rapido): niente percorso intero, si salta poco prima di Lampo e si guardano solo il
## salto a 88 mph, i fulmini e gli scatti di Lampo, il laser
static func run_lampo(m, car: CarChase) -> void:
	car.progress = car.length * CarChase.LAMPO_FROM - (60.0 if not OS.get_cmdline_user_args().has("--vicino") else 28.0)
	car.here = clampi(car.cum.bsearch(car.progress), 0, car.route.size() - 1)
	m.ensure_area(car.point_at(car.progress) * 16.0, 2)
	car.at = car._start_spot(car.point_at(car.progress + 3.0))
	car.heading = car.way_at(car.progress + 3.0).angle()
	car.checkpoint = {"progress": car.progress, "pos": car.at, "heading": car.heading, "taken": 0.0}
	car.autopilot = false
	await wait_s(m, 6.0)      # il mondo li' si costruisce a pezzi
	# salto a 88 mph: sparisce, lascia il fuoco, riappare avanti (siamo oltre l'ultima barricata e lontani da Lampo)
	var p0 := car.progress
	car.speed = 22.0
	car.jump_charge = CarChase.JUMP_CHARGE
	car._update_88(0.01)
	check(car.salto != "" and not car.ship.visible and car.fire.size() == 2, "oltre le 88 mph il carro sparisce lasciando due strisce di fuoco (%s)" % car.salto)
	await frames(m, 50)
	await snap(m, "L0_fuoco")
	var t := Time.get_ticks_msec()
	while car.salto != "" and Time.get_ticks_msec() - t < 15000:
		await frames(m, 1)
	check(car.ship.visible and (car.progress > p0 + 25.0 or OS.get_cmdline_user_args().has("--vicino")), "riappare nel tempo (%.0f -> %.0f)" % [p0, car.progress])
	await wait_s(m, 6.0)
	var ck := Vector2i(floori(car.at.x / m.CH), floori(car.at.y / m.CH))
	print("DIAG chunk ", ck, " gen=", m.gen_chunks.get(ck, false), " area=", m.area, " world_on=", m.skin.world_on, " fade=", m.skin.fade_a)
	print("DIAG jobs=", m.skin.jobs.size(), " player=", m.player.position / 16.0, " at=", car.at, " ufo=", m.ufo == car)
	car.autopilot = true
	# Lampo: scatti con scarica, fulmini del cerchio rosso, scariche attorno e sotto di lui
	var dashed := false
	var bolted := false
	var found := false
	t = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 40000 and not (bolted and found):
		await frames(m, 1)
		if not bolted and not car.lightnings.is_empty() and car.lightnings[0]["flash"] != null and float(car.lightnings[0]["t"]) > float(CarChase.BOLT_STRIKE["warn"]) + 0.03:
			bolted = true
			await snap(m, "L1_fulmine")
		if not found and car.lampo == "scoperto" and car.lampo_t > 1.0:
			found = true
			Input.action_press("car_laser")
			await frames(m, 10)
			await snap(m, "L2_laser")
			Input.action_release("car_laser")
	check(bolted and found, "Lampo lancia fulmini e si scopre")
	finish(m)


static func wait_s(m, secs: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < int(secs * 1000.0):
		await frames(m, 1)
