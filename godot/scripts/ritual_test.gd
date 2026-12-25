class_name RitualTest
extends RefCounted
## Prova (--ritualetest): gira il rituale nel mondo. La regia deve fermarsi sulle parole, un errore deve far
## ripetere il giro, alla terza parola arriva la tosse e la scena si chiude. Scatti in user://rituale_*.png.
## Non salva la partita.

const SHOTS := [2.6, 8.2, 11.4, 14.4, 17.2, 20.0, 22.6, 23.5, 24.2, 26.9, 29.0, 31.8, 33.6, 35.4, 38.6]

static var errors: Array[String] = []


static func check(ok: bool, what: String) -> void:
	if not ok:
		errors.append(what)
	print("RITUALE ", "ok      " if ok else "ERRORE  ", what)


static func frames(m, n: int) -> void:
	for i in n:
		m.player.hp = m.player.max_hp
		await m.get_tree().process_frame


static func snap(m, name: String) -> void:
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://rituale_%s.png" % name)


## (--ritualelook) le stesse inquadrature senza e con il contorno notturno: user://contorno_<prima|dopo>_<n>.png
const LOOK_SHOTS := [2.6, 8.2, 16.4, 27.0, 32.0]


static func run_looks(m) -> void:
	m.auto_doors = false
	await frames(m, 20)
	m.build_area("world")
	m.state = "play"
	m.persist["bosses"] = {"boss_jailer": true}
	Story.flags(m)[Story.ESCAPE_INTRO] = true      # se no partono da sole le luci sul villaggio, sopra il rituale
	Story.runner_done = true
	m.spawns.clear()
	m.enemies.clear()
	m.player.position = m.cell_pos(m.SEEDS[2])
	await frames(m, 150)
	var sk: W3DSkin = m.skin
	if W3DRitual.start(m, Callable()):
		sk.cine.playing = false
		for i in LOOK_SHOTS.size():
			sk.cine.seek(LOOK_SHOTS[i])
			await frames(m, 20)
			for row: Array in [["prima", 0.0], ["dopo", 1.0]]:
				sk.night_contour(row[1])
				await frames(m, 3)
				await RenderingServer.frame_post_draw
				m.get_viewport().get_texture().get_image().save_png("user://contorno_%s_%d.png" % [row[0], i])
		sk.cine.finish(false)
		print("RITUALE VERSIONI FATTE")
	m.get_tree().quit()


static func run(m) -> void:
	errors.clear()
	m.auto_doors = false
	await frames(m, 20)
	m.build_area("world")
	m.state = "play"
	m.persist["bosses"] = {"boss_jailer": true}
	Story.flags(m)[Story.ESCAPE_INTRO] = true      # se no partono da sole le luci sul villaggio, sopra il rituale
	Story.runner_done = true
	m.spawns.clear()
	m.enemies.clear()
	m.player.position = m.cell_pos(m.SEEDS[2])
	await frames(m, 150)
	var sk: W3DSkin = m.skin
	var done := [false]
	var asked: Array = []
	var wrong := [false]
	var seen := {}
	# alla seconda tornata sbaglia una volta apposta, poi risponde giusto
	W3DRitual.bot = func(round_n: int, pos: int, options: Array) -> int:
		asked.append([round_n, pos])
		var good: int = options.find(W3DRitual.syllable(pos))
		if round_n == 2 and pos == 1 and not wrong[0]:
			wrong[0] = true
			return (good + 1) % 4
		return good
	check(W3DRitual.start(m, func(): done[0] = true), "il rituale parte")
	if sk.cine == null or not sk.cine.active:
		finish(m)
		return
	var rite: W3DRitual = sk.cine.dream
	check(rite != null, "la scena e' quella del rituale")
	var gate := rite.gate_at()
	var next := 0
	var held_at := 0.0
	var most := 0.0
	var worst_ms := 0
	var t0 := Time.get_ticks_msec()
	var last := t0
	while sk.cine.active and Time.get_ticks_msec() - t0 < 140000:
		var T: float = sk.cine.t
		var phase: String = rite.phase
		if phase != "off" and phase != "fatto":
			most = maxf(most, T)
			held_at = T
		if phase in ["intro", "ascolta", "scegli", "sbaglio", "tosse"]:
			var due: float = {"intro": 1.2, "ascolta": 0.6, "scegli": 0.35, "sbaglio": 0.8, "tosse": 0.6}[phase]
			if not seen.has(phase) and rite.phase_t >= due:
				seen[phase] = true
				await snap(m, "gioco_" + phase)
		if next < SHOTS.size() and T >= float(SHOTS[next]):
			await snap(m, "%02d" % next)
			next += 1
		await m.get_tree().process_frame
		var now := Time.get_ticks_msec()
		worst_ms = maxi(worst_ms, now - last)
		last = now
	check(most < gate and held_at > gate - 0.1, "durante le parole la regia resta ferma a %.2f s" % held_at)
	for p in ["intro", "ascolta", "scegli", "sbaglio", "tosse"]:
		check(seen.has(p), "si e' vista la fase " + p)
	check(rite.mistakes == 1, "un errore, contato una volta: %d" % rite.mistakes)
	check(asked.size() == 3 + 2 + 3 + 6 + 8, "l'errore al secondo giro fa ripartire dal primo: %d sillabe scelte" % asked.size())
	check(not asked.is_empty() and asked.back() == [3, 7], "l'ultima scelta e' l'ultima sillaba della terza parola")
	check(next == SHOTS.size(), "la scena e' arrivata in fondo: %d scatti" % next)
	check(done[0] and not sk.cine.active and m.state == "play", "finita la scena si torna a giocare")
	print("RITUALE fotogramma peggiore ", worst_ms, " ms")
	# con una risposta sbagliata sull'ultima parola arriva comunque la tosse
	W3DRitual.bot = Callable()
	check(W3DRitual.start(m, Callable()), "il rituale si puo' rivedere")
	if sk.cine.active:
		var r2: W3DRitual = sk.cine.dream
		sk.cine.seek(gate - 0.02)
		for i in 10:
			await m.get_tree().process_frame
		check(r2.phase == "intro", "arrivati alle parole parte il gioco di memoria")
		r2.round_n = 1
		r2.pos_n = 0
		var cells: Array = []
		var fine := true
		for k in 60:      # sei scelte tutte diverse, la giusta una sola e mai due volte di fila nella stessa casella
			r2._ask()
			var at: int = r2.options.find("KLA")
			var unique := {}
			for o in r2.options:
				unique[o] = true
			fine = fine and r2.options.size() == W3DRitual.CHOICES and unique.size() == W3DRitual.CHOICES and at >= 0 and (cells.is_empty() or cells.back() != at)
			cells.append(at)
		check(fine, "sei scelte diverse, con la giusta che cambia sempre casella")
		var sound := W3DRitual.syllables(3) == 8
		for k3 in W3DRitual.syllables(3):
			var good: String = W3DRitual.syllable(k3)
			var twins: Array = W3DRitual.TWINS.get(good, [])
			var different := {}
			for tw in twins:
				different[tw] = true
			sound = sound and twins.size() >= W3DRitual.CHOICES - 1 and different.size() == twins.size() and not twins.has(good)
		check(sound, "otto sillabe, ognuna con abbastanza gemelle tutte diverse dalla giusta")
		r2.mistakes = 0
		r2.phase_t = 0.0
		var t1 := Time.get_ticks_msec()
		while r2.phase == "scegli" and Time.get_ticks_msec() - t1 < 12000:
			await m.get_tree().process_frame
		check(r2.phase == "sbaglio" and r2.late and r2.mistakes == 1, "senza risposta il tempo scade e conta come errore (fase %s, scaduto %s, errori %d, dopo %.1f s veri)" % [r2.phase, r2.late, r2.mistakes, (Time.get_ticks_msec() - t1) / 1000.0])
		r2.mistakes = 0
		r2.round_n = 3
		r2.pos_n = 7
		r2._ask()
		var bad: int = (r2.options.find("TUM") + 1) % W3DRitual.CHOICES
		r2.choose(bad)
		check(r2.phase == "tosse" and r2.mistakes == 0, "anche sbagliando, sull'ultima sillaba arriva la tosse")
		sk.cine.finish(false)
	finish(m)


static func finish(m) -> void:
	W3DRitual.bot = Callable()
	print("RITUALE ESITO=", "OK" if errors.is_empty() else "FALLITO (%d errori)" % errors.size())
	for e in errors:
		print("RITUALE   - ", e)
	m.get_tree().quit(0 if errors.is_empty() else 1)
