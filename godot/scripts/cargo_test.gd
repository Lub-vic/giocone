class_name CargoTest
extends RefCounted
## Prova (--cuoretest): la fuga col cuore del motore nel mondo vero, premendo i comandi veri. Scatti in
## user://cuore_*.png. Non salva la partita.

static var errors: Array[String] = []


static func check(ok: bool, what: String) -> void:
	if not ok:
		errors.append(what)
	print("CUORE ", "ok      " if ok else "ERRORE  ", what)


static func frames(m, n: int) -> void:
	for i in n:
		if m.state in ["dialog", "story", "pick", "menu"]:
			m.state = "play"
		m.player.hp = m.player.max_hp
		m.player.st = m.player.max_st
		m.player.mana = m.player.max_mana
		await m.get_tree().process_frame


static func snap(m, name: String) -> void:
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://cuore_%s.png" % name)


## preme un comando per qualche fotogramma e lo rilascia
static func press(m, action: String, n := 3) -> void:
	m.state = "play"
	Input.action_press(action)
	await frames(m, n)
	Input.action_release(action)
	await frames(m, 3)


## quanto si percorre in un secondo di gioco camminando (senza nemici attorno)
static func walk_speed(m) -> Array:
	var speeds: Array = []
	for dir: String in ["move_right", "move_left", "move_down", "move_up"]:
		var t := 0.0
		var from: Vector2 = m.player.position
		Input.action_press(dir)
		while t < 0.5:
			m.state = "play"
			await frames(m, 1)
			t += m.get_process_delta_time()
		Input.action_release(dir)
		print("CUORE    passo %s: %.0f punti in %.2f s, sulle spalle %s" % [dir, from.distance_to(m.player.position), t, Cargo.holding(m)])
		speeds.append(from.distance_to(m.player.position) / maxf(t, 0.01))
		await frames(m, 3)
	return speeds


static func calm(m) -> void:
	for e in m.enemies.duplicate():
		if is_instance_valid(e):
			m.enemies.erase(e)
			e.queue_free()
	Campaign.foes.clear()
	Cargo.wave_t = 600.0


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
	m.persist.erase(Cargo.KEY)
	m.persist[Campaign.PHASE_SHOWN] = true
	m.persist[Campaign.GRAPPLE] = true
	Campaign.reset_runtime()
	var step := Campaign.list().find(Campaign.find("a2_motore"))
	m.persist[Campaign.STEP] = step
	m.spawns.clear()
	m.enemies.clear()
	var s := Campaign.step(m)
	var site := Campaign.site_cell(m, s)
	var goal := Cargo.goal_cell(m, s)
	print("CUORE    dalle fonderie %s al ponte %s: %d celle in linea d'aria" % [site, goal, int(Vector2(goal - site).length())])
	var gate: Vector2i = m.gate_cell["g_forge"]
	m.ensure_area(m.cell_pos(goal), 2)
	await frames(m, 30)
	check(goal == Cargo.goal_cell(m, s), "il punto di consegna non cambia caricando il terreno")
	check(m.reach[m.idx(goal)] == 1 and goal.x >= gate.x + 6 and Vector2(goal - gate).length() < 16.0, "il punto di consegna e' percorribile, appena oltre il ponte (%d celle dal cancello)" % int(Vector2(goal - gate).length()))
	var at: Vector2 = m.cell_pos(site)
	m.ensure_area(at, 2)
	await CampaignTest.go(m, at + Vector2(0, 16 * 16), 40)
	CampaignTest.tick(m)
	check(not Campaign.foes.is_empty() and not Cargo.holding(m), "il cuore e' sorvegliato")
	CampaignTest.kill_all(m)
	at = Campaign.site_pos(m, s)
	await CampaignTest.go(m, at + Vector2(0, 8), 4)
	CampaignTest.tick(m)
	check(Cargo.holding(m) and Campaign.index(m) == step, "libere le fonderie, il cuore va sulle spalle (la tappa resta aperta)")
	check(m.objective().begins_with("PORTA IL CUORE AL PONTE"), "l'obiettivo cambia: " + m.objective())
	calm(m)
	await frames(m, 150)
	await snap(m, "1_in_spalla")
	var heavy: Array = await walk_speed(m)
	check(Cargo.node != null and Cargo.node.visible, "il cuore si vede")
	# l'attacco lo fa posare
	await press(m, "attack")
	check(not Cargo.holding(m) and str(Cargo.data(m).get("stato", "")) == "terra", "provando ad attaccare lo si posa")
	check(m.objective().begins_with("RIPRENDI IL CUORE"), "l'obiettivo dice di riprenderlo")
	await frames(m, 60)
	var light: Array = await walk_speed(m)
	# stessa direzione con e senza peso: i pendii e gli ingombri cambiano la velocita' ma non il rapporto
	var ratios: Array = []
	for k in mini(heavy.size(), light.size()):
		if float(light[k]) > 20.0:      # una direzione murata non dice niente
			ratios.append(float(heavy[k]) / float(light[k]))
	ratios.sort()
	var ratio: float = float(ratios[ratios.size() / 2]) if not ratios.is_empty() else 1.0
	print("CUORE    velocita' col peso %s, senza %s (punti al secondo), rapporto mediano %.2f" % [heavy.map(func(v): return int(v)), light.map(func(v): return int(v)), ratio])
	check(not ratios.is_empty() and ratio < 0.75 and ratio > 0.35, "col cuore si cammina piano")
	await snap(m, "2_posato")
	# lontano non si riprende, sopra si'
	m.player.position = Cargo.ground_pos(m) + Vector2(5 * 16, 0)
	await frames(m, 5)
	await press(m, "interact")
	check(not Cargo.holding(m), "da lontano non si riprende")
	for action: String in ["dash", "heavy", "spell1"]:
		m.player.position = Cargo.ground_pos(m)
		Cargo.regrab_t = 0.0
		await frames(m, 5)
		calm(m)
		await press(m, "interact")
		check(Cargo.holding(m), "standoci sopra si riprende")
		var mana: float = m.player.mana
		await press(m, action)
		check(not Cargo.holding(m), "il comando \"%s\" lo fa posare" % action)
	# cadere o saltare lontano non lo porta con se'
	m.player.position = Cargo.ground_pos(m)
	Cargo.regrab_t = 0.0
	await frames(m, 5)
	await press(m, "interact")
	await frames(m, 5)
	var left_at: Vector2 = m.player.position
	m.player.position = left_at + Vector2(40 * 16, 0)
	await frames(m, 10)
	check(str(Cargo.data(m).get("stato", "")) == "terra" and Cargo.ground_pos(m).distance_to(left_at) < 3 * 16, "dopo uno spostamento di colpo il cuore resta dov'era")
	# gli inseguitori arrivano a ondate mentre lo si porta
	m.player.position = left_at
	m.ensure_area(left_at, 2)
	Cargo.regrab_t = 0.0
	await frames(m, 5)
	await press(m, "interact")
	calm(m)
	Cargo.wave_t = 0.5
	var t0 := Time.get_ticks_msec()
	while Campaign.foes.is_empty() and Time.get_ticks_msec() - t0 < 20000:
		m.state = "play"
		await frames(m, 1)
	check(Campaign.foes.size() >= 2 and Campaign.foes.size() <= Cargo.MAX_FOES, "gli inseguitori arrivano a ondate: %d" % Campaign.foes.size())
	await frames(m, 60)
	await snap(m, "3_inseguitori")
	for k in 6:
		Cargo.wave_t = 0.0
		m.state = "play"
		await frames(m, 4)
	check(Campaign.foes.size() <= Cargo.MAX_FOES, "mai piu' di %d inseguitori insieme: %d" % [Cargo.MAX_FOES, Campaign.foes.size()])
	# la consegna
	calm(m)
	Cargo.last_pos = Vector2.INF
	m.ensure_area(m.cell_pos(goal), 2)
	m.player.position = m.cell_pos(goal) + Vector2(2.5 * 16, 0)
	await frames(m, 100)
	check(Campaign.index(m) == step + 1 or Cargo.holding(m), "vicino al ponte il cuore e' ancora con se'")
	await snap(m, "4_al_ponte")
	m.state = "play"
	await frames(m, 20)
	check(Campaign.index(m) == step + 1 and not m.persist.has(Cargo.KEY), "al ponte la tappa si chiude")
	check(Cargo.node == null or not is_instance_valid(Cargo.node) or not Cargo.node.visible, "il cuore consegnato sparisce")
	check(str(Campaign.step(m).get("id", "")) == "a2_fuga", "dopo viene l'inseguimento")
	# fuori dalla tappa i comandi tornano quelli di sempre
	check(not Cargo.refuses(m, "attack"), "senza il cuore si attacca di nuovo")
	finish(m)


static func finish(m) -> void:
	for a: String in ["attack", "dash", "heavy", "spell1", "interact", "move_right", "move_left", "move_up", "move_down"]:
		Input.action_release(a)
	print("CUORE ESITO=", "OK" if errors.is_empty() else "FALLITO (%d errori)" % errors.size())
	for e in errors:
		print("CUORE   - ", e)
	m.get_tree().quit(0 if errors.is_empty() else 1)
