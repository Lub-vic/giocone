extends RefCounted
## Prova (--scrittetest [--parte=vespra,tetto,castello] [--tilt=2]): le scritte fatte di forme (insegne, tetto del benzinaio,
## pavimenti del castello) cambiano con la lingua a partita aperta. Scatti in user://scritte/<cosa>_<lingua>.png.

static var m
static var errori: Array = []


static func run(mm) -> void:
	m = mm
	for i in 20:
		await m.get_tree().process_frame
	m.get_tree().create_timer(85.0, true, false, true).timeout.connect(func() -> void:
		print("SCRITTE ESITO=FALLITO troppo tempo")
		m.get_tree().quit(1))
	var parti := PackedStringArray(["vespra", "tetto", "castello"])
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--parte="):
			parti = a.substr(8).split(",")
		if a.begins_with("--tilt="):
			m.settings["tilt"] = int(a.substr(7))
	m.debug_prova = true
	m.settings["materia"] = 1
	DirAccess.make_dir_recursive_absolute("user://scritte")
	var prima := Loc.language()
	if parti.has("vespra") or parti.has("tetto"):
		m.build_area("world")
		m.persist["bosses"]["boss_jailer"] = true
		m.state = "play"
		while not (m.skin as W3DSkin).world_on:
			await m.get_tree().process_frame
		DebugFasi._atti(m, "a4_anziano")
		m.day_t = 0.36
		Sorprese.quando = 9999.0
	if parti.has("tetto"):
		await _tetto()
	if parti.has("vespra"):
		await _vespra()
	if parti.has("castello"):
		await _castello()
	Loc.set_language(prima)
	print("SCRITTE ESITO=", "OK" if errori.is_empty() else "FALLITO", " ", errori)
	m.get_tree().quit(0 if errori.is_empty() else 1)


static func _ok(v: bool, cosa: String) -> void:
	print("  ", "ok     " if v else "ERRORE ", cosa)
	if not v:
		errori.append(cosa)


static func _aspetta(s: float) -> void:
	var t := 0.0
	while t < s:
		await m.get_tree().process_frame
		t += minf(m.get_process_delta_time(), 0.1)
		m.player.hp = m.player.max_hp
		m.player.inv = 1.0
		m.set_weather("")
		if m.state == "dialog":
			m.state = "play"


static func _lingua(l: String) -> void:
	Loc.set_language(l)
	m.lingua_nel_mondo()


static func _scatto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://scritte/%s_%s.png" % [nome, Loc.language()])


static func _tetto() -> void:
	var sk := m.skin as W3DSkin
	await SorpreseTest._vai(m, 0)
	_lingua("it")
	var q: Vector2 = m.player.position / 16.0 + Vector2(1.5, -4.0)
	var me := SorpreseModelli.maglia("tettoia")
	var rec := {"nodes": [], "cols": [], "tipo": "pompa", "q": q, "luce": null}
	FuturoMondo._nodo(sk, rec, me, q, 0.0)
	FuturoMondo.vivi["scritta"] = rec
	await _aspetta(2.0)
	await _scatto("tetto")
	var v := me.surface_get_array_len(0)
	_lingua("en")
	_ok(SorpreseModelli.maglia("tettoia") == me and me.surface_get_array_len(0) != v, "il tetto gia' nel mondo cambia scritta")
	await _aspetta(0.5)
	await _scatto("tetto")
	_lingua("it")
	_ok(me.surface_get_array_len(0) == v, "e torna com'era")
	FuturoMondo.via()


static func _vespra() -> void:
	var sk := m.skin as W3DSkin
	_lingua("it")
	m.player.position = m.cell_pos(m.free_near(m.SEEDS[0] + Vector2i(0, 4)))
	m.ensure_area(m.player.position, 2)
	m.player.cam.reset_smoothing()
	await _aspetta(3.0)
	m.anni80_set(true)
	for e in m.enemies.duplicate():
		if is_instance_valid(e):
			m.enemies.erase(e)
			e.queue_free()
	m.anni80_foes.clear()
	await _aspetta(4.0)
	var n := 0
	for k: String in sk.era80.slots.keys():
		var s: Dictionary = sk.era80.slots[k]
		if k.begins_with("auto") or (k.begins_with("cart") and s["kind"] == "auto"):
			var p: Vector2 = s["p"]
			var vicini: Array = []
			for ck in sk.chunks:
				for it: Array in sk.chunks[ck].get("reg", []):
					if (it[1] as Vector2).distance_to(p) < 4.0:
						vicini.append([it[0], it[1] - p])
			print("  AUTO ", k, " ", p, " strada ", sk.era80._road_at(p), " vicini ", vicini)
			await _guarda(p, 3.0)
			await _scatto("auto%d" % n)
			n += 1
	for k: String in sk.era80.slots.keys():
		if not k.begins_with("neon:"):
			continue
		var s: Dictionary = sk.era80.slots[k]
		await _guarda(s["p"], 4.0)
		for l: String in ["it", "en"]:
			_lingua(l)
			await _aspetta(1.0)
			_ok(sk.era80.live.has(k), "insegna %s accesa: %s" % [s["n"], W3DEighties.scritta(W3DEighties.SIGNS[s["n"]][0])])
			await _scatto("insegna%d" % s["n"])
	m.anni80_set(false)


static func _guarda(p: Vector2, giu: float) -> void:
	m.player.position = m.cell_pos(m.free_near(Vector2i(p + (m.skin as W3DSkin).world_off + Vector2(0.0, giu))))
	m.player.cam.reset_smoothing()
	await _aspetta(2.0)


static func _castello() -> void:
	MaloraTest.m = m
	_lingua("it")
	m.debug_god = true
	m.persist["bosses"]["boss_jailer"] = true
	m.state = "play"
	m.change_area(CastelMalora.AREA)
	while m.area != CastelMalora.AREA or CastelMalora.istanza == null or CastelMalora.istanza.vista == null:
		await m.get_tree().process_frame
	CastelMalora.istanza.coda.clear()      # senza aspettare i dialoghi dell'ingresso
	await _aspetta(1.0)
	print("  castello aperto a ", Time.get_ticks_msec())
	MaloraTest._senza_nemici()
	var c: CastelMalora = CastelMalora.istanza
	c.ciechi = true
	var n := 0
	for w: Vector2 in [Vector2(34.6, 24.0), Vector2(98.4, 18.2), Vector2(113.2, 43.8)]:      # dove stanno in scenes/aree/castello.tscn
		n += 1
		_lingua("it")
		m.player.position = Vector2(w.x + 2.0, w.y + 0.6) * 16.0
		m.player.cam.reset_smoothing()
		await _aspetta(2.0)
		await _scatto("castello%d" % n)
		_lingua("en")
		await _aspetta(1.0)
		_ok(CastelMalora.istanza == c and m.state == "play", "castello, scritta %d in inglese" % n)
		await _scatto("castello%d" % n)
