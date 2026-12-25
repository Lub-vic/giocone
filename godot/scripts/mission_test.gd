class_name MissionTest
extends RefCounted
## Prova (--missiontest): gioca le tre missioni facendo scorrere l'orologio. Controlla ondate e capo della missione 1,
## ogni momento fra una missione e l'altra, l'assalto al fienile (vittoria, scorte perdute, ripetizione) e gli aiuti
## nella radura. Alla fine simula una partita minuto per minuto e misura le attese senza eventi. Non salva.

static var errors: Array[String] = []


static func check(ok: bool, what: String) -> void:
	if not ok:
		errors.append(what)
	print("MISSIONE ", "ok      " if ok else "ERRORE  ", what)


static func at(m, minutes: float) -> void:
	StoryClock.jump(m, minutes * 60.0)


## il segno c'e' ed e' dove la camera puo' vederlo (vicino all'eroe, in coordinate della vista)
static func shown(sk: W3DSkin, id: String) -> bool:
	if not sk.story_marks.nodes.has(id):
		return false
	var n: Node3D = sk.story_marks.nodes[id]
	return n.is_visible_in_tree() and Vector2(n.position.x, n.position.z).distance_to(sk.gm.player.position / 16.0) < 30.0


static func frames(m, n: int) -> void:
	for i in n:
		if m.state in ["dialog", "story", "pick", "menu"]:
			m.state = "play"
		m.player.hp = m.player.max_hp
		m.player.inv = 1.0
		await m.get_tree().process_frame


static func go(m, pos: Vector2, n := 20) -> void:
	m.ensure_area(pos, 2)
	m.player.position = pos
	m.player.cam.reset_smoothing()
	await frames(m, n)


## un passo della storia a mano, con il dialogo eventuale chiuso e restituito
static func step(m, dt := 0.1) -> String:
	m.state = "play"
	m.enemies = m.enemies.filter(func(e): return is_instance_valid(e))
	m.player.hp = m.player.max_hp
	Story.update(m, dt)
	StoryBeats.update(m, dt)
	var said := ""
	if m.state == "dialog":
		said = str(m.dlg.get("head", ""))
		m.state = "play"
	return said


static func kill_wave(m, wave: int) -> void:
	for foe in Story.invaders(m):
		if int(foe["e"].get("wave", 1)) == wave:
			Story.on_kill(m, foe["e"])
			var node: Variant = foe["e"].get("node")
			if node != null and is_instance_valid(node):
				m.enemies.erase(node)
				(node as Node).queue_free()
			foe["e"]["node"] = null
			foe["e"]["alive"] = false


static func open_count(m) -> int:
	return Story.invaders(m).filter(func(f): return not bool(f["locked"])).size()


static func run(m) -> void:
	errors.clear()
	m.auto_doors = false
	await frames(m, 20)
	m.build_area("world")
	m.persist["bosses"]["boss_jailer"] = true
	StoryClock.enforced = true
	var f := Story.flags(m)
	for key in [Story.INV, Story.WAVE, Story.CHRONO, W3DCine.FLAG, Story.BARN_ASSAULT, "radura_done", Story.SING]:
		f.erase(key)
	for key in [StoryBeats.DONE, StoryBeats.SITES, StoryBeats.PREP, StoryBeats.LAST, StoryClock.WAITING, StoryClock.WARNED, StoryClock.BARN_END, "radura", "futuro_in_piazza"]:
		m.persist.erase(key)
	m.persist["journey"] = 0
	m.persist["journey_v"] = Missions.VERSION
	f[Story.ESCAPE_INTRO] = true
	f["inv_shown"] = true
	m.spawns = m.spawns.filter(func(e): return e.get("story", "") != "invasione")
	Story.world_setup(m)
	m.index_spawns()
	m.state = "play"
	await go(m, m.cell_pos(m.SEEDS[0] + Vector2i(0, 6)), 40)
	await _mission_one(m)
	await _stages_to_barn(m)
	await _moments_before_barn(m)
	await _barn(m)
	await _lights(m)
	await _clearing(m)
	_timeline()
	await _abduction(m)
	await _flight(m)
	await _deaths(m)
	print("MISSIONE ESITO=", "OK" if errors.is_empty() else "FALLITO (%d errori)" % errors.size())
	m.get_tree().quit(0 if errors.is_empty() else 1)


static func _mission_one(m) -> void:
	var f := Story.flags(m)
	at(m, 1.0)
	check(Story.total == 11, "invasione di 11: " + str(Story.total))
	check(open_count(m) == 4, "prima del rapimento c'e' solo la prima ondata: " + str(open_count(m)))
	step(m)
	check(Story.inv_wave(m) == 1, "senza Cronotone non arrivano altre ondate")
	# prima del rapimento il ferito non arriva
	at(m, 3.01)
	StoryBeats.update(m, 0.1)
	check(StoryBeats.messenger_beat.is_empty() and not StoryBeats.done(m, "ferito"), "prima del rapimento nessun messaggero")
	kill_wave(m, 1)
	step(m)
	check(not Story.village_free(m) and Story.inv_wave(m) == 1, "chi li abbatte subito aspetta il rapimento")
	# rapimento avvenuto e Cronotone in mano
	f[W3DCine.FLAG] = true
	f[Story.CHRONO] = true
	at(m, 3.2)
	# la liberazione e' una missione in corso: il ferito non ne porta un'altra, ne' ora ne' in ritardo
	var said := await _wait_beat(m, "ferito")
	check(said == "" and StoryBeats.messenger_beat.is_empty() and not StoryBeats.done(m, "ferito"), "finche' si libera il villaggio nessun messaggero porta un'altra missione: '%s'" % said)
	StoryBeats.fire(m, StoryBeats.beat("ferito"))      # se ne fosse partito uno, viene richiamato
	check(not StoryBeats.messenger_beat.is_empty(), "prova: un messaggero e' in cammino")
	StoryBeats.update(m, 0.1)
	check(StoryBeats.messenger_beat.is_empty() and not StoryBeats.done(m, "ferito"), "con una missione in corso il messaggero in cammino viene richiamato")
	at(m, 4.0)
	Story.start_sing(m)
	Story.power_up(m)
	step(m)
	check(Story.inv_wave(m) == 2 and open_count(m) == 3, "seconda ondata dopo il Cronotone: %d, aperti %d" % [Story.inv_wave(m), open_count(m)])
	step(m)
	check(Story.inv_wave(m) == 2, "la terza aspetta che la seconda sia quasi finita")
	at(m, 7.01)
	step(m)
	check(Story.inv_wave(m) == 3, "alla scadenza la terza arriva comunque")
	check(Story.sing(m) == 2, "singolarita' ancora aperta al minuto 7")
	kill_wave(m, 2)
	kill_wave(m, 3)
	step(m)
	check(Story.inv_wave(m) == 4 and open_count(m) == 1, "finite le ondate entra il capo")
	check(Story.sing(m) == 0, "con il capo la singolarita' si chiude")
	m.player.boost = false
	m.player.apply_stats()
	check(not Story.village_free(m), "il villaggio non e' libero finche' il capo e' vivo")
	kill_wave(m, 4)
	step(m)
	check(Story.village_free(m), "abbattuto il capo, il villaggio e' libero")
	check(m.persist.has(StoryClock.LIB_END), "si ricorda quando il villaggio e' stato liberato")
	# il respiro: prima si parla con l'anziano, poi passa un po' di tempo; nel frattempo la storia non porta niente
	var freed := StoryClock.now(m)
	var journey_was: Variant = m.persist.get("journey", 0)
	m.persist["journey"] = 0
	at(m, 15.0)
	check(StoryClock.resting(m), "prima di parlare con l'anziano si riposa, anche se il minuto e' passato")
	StoryBeats.update(m, 0.1)
	check(StoryBeats.messenger_beat.is_empty() and not StoryBeats.done(m, "diario"), "prima dell'anziano non arriva nessun messaggero")
	m.persist["journey"] = 1
	m.persist[StoryClock.LIB_END] = StoryClock.now(m) - 60.0
	check(StoryClock.resting(m), "un minuto dopo la liberazione si riposa ancora")
	StoryBeats.update(m, 0.1)
	check(StoryBeats.messenger_beat.is_empty() and not StoryBeats.done(m, "diario"), "durante il respiro nessun messaggero")
	m.persist[StoryClock.LIB_END] = StoryClock.now(m) - 5.0 * 60.0
	check(not StoryClock.resting(m), "passati 4 minuti e parlato con l'anziano il respiro finisce")
	m.persist[StoryClock.LIB_END] = freed
	m.persist["journey"] = journey_was
	m.persist.erase(StoryBeats.LAST)
	# un villaggio liberato tardi sposta in avanti anche l'arrivo del contadino (4 minuti di respiro piu' il suo anticipo)
	m.persist[StoryClock.LIB_END] = 28.0 * 60.0
	check(StoryClock.due_at(m, "fienile") >= (28.0 + 4.0 + StoryClock.cfg("fienile", "contadino_prima_minuti")) * 60.0 - 0.1, "il fienile non comincia a ridosso di una liberazione tardiva")
	m.persist[StoryClock.LIB_END] = freed
	Story.lib_t = -1.0


## fa scattare un momento e aspetta che il messaggero arrivi; ritorna chi ha parlato
static func _wait_beat(m, id: String) -> String:
	m.persist.erase(StoryBeats.LAST)
	for i in 900:
		m.state = "play"
		m.player.hp = m.player.max_hp
		StoryBeats.update(m, 0.1)
		if m.state == "dialog":
			var who: String = m.dlg.get("head", "")
			m.state = "play"
			StoryBeats.update(m, 0.1)
			return who if StoryBeats.done(m, id) else "altro: " + who
		# durante un fotogramma vero il messaggero puo' aver gia' consegnato
		if StoryBeats.done(m, id) and StoryBeats.messenger_beat.is_empty():
			return str(StoryBeats.beat(id)["chi"])
		if i % 30 == 0:
			await m.get_tree().process_frame
	return ""


## va alla meta, abbatte le guardie e controlla che si chiuda
static func _reach_site(m, id: String) -> bool:
	if not StoryBeats.open_sites(m).has(id):
		return false
	var spot := StoryBeats.site_pos(m, id)
	var arrows: Array = m.obj_targets().filter(func(t): return (t["p"] as Vector2).distance_to(spot) < 4.0)
	check(not arrows.is_empty(), "c'e' una freccia verso la meta " + id)
	await go(m, spot, 30)
	m.state = "play"
	StoryBeats.update(m, 0.1)
	for e in StoryBeats.guards.get(id, []):
		if is_instance_valid(e):
			m.enemies.erase(e)
			e.queue_free()
	await frames(m, 5)
	m.player.position = spot
	m.state = "play"
	StoryBeats.update(m, 0.1)
	return not StoryBeats.open_sites(m).has(id)


## le tappe fra il villaggio liberato e il fienile, giocate davvero (senza scrivere la tappa a mano): ogni freccia porta
## a qualcosa che si raggiunge, niente sta dentro il fienile, e ogni tappa si chiude
static func _stages_to_barn(m) -> void:
	check(m.barn_pos.x >= 0.0, "il fienile ha il suo posto")
	var inside: Array = []
	for p in m.props:
		if is_instance_valid(p) and p is Prop and m.in_barn(p.cell):
			inside.append(str(p.kind))
	check(inside.is_empty(), "niente di gioco dentro il fienile %s" % [inside])
	var early := 0
	for po in m.pois:
		var c: Vector2i = po["cell"]
		if Missions.EARLY_BIOMES.has(m.biome_at(c.x, c.y)):
			early += 1
	check(early >= 11, "abbastanza luoghi da scoprire prima dei cancelli (%d, ne servono 4 + 6)" % early)
	m.persist["journey"] = 0
	m.persist["poi_seen"] = []
	m.persist.erase("stage_base")
	# 1. l'anziano
	var tg: Variant = Missions.target(m)
	check(tg != null and not m.in_barn(Vector2i(((tg as Vector2) / 16.0).floor())), "la freccia porta all'anziano")
	if tg != null:
		m.player.position = (tg as Vector2) + Vector2(0, 20)
	Missions.update(m)
	await frames(m, 3)
	check(m.journey_step() == 1, "parlando con l'anziano si passa alla pagina")
	# 2. la pagina: la freccia porta a una pagina fuori dal fienile
	# la freccia compare solo da vicino (la pagina e' nascosta): ci si accosta alla pagina piu' vicina
	var pagine: Array = []
	for p in m.props:
		if is_instance_valid(p) and p is Prop and p.kind == "page" and not m.in_barn(p.cell):
			pagine.append(p.position)
	pagine.sort_custom(func(x, y): return (x as Vector2).distance_to(m.player.position) < (y as Vector2).distance_to(m.player.position))
	if not pagine.is_empty():
		m.player.position = (pagine[0] as Vector2) + Vector2(0, 40)
	tg = Missions.target(m)
	check(tg != null and not m.in_barn(Vector2i(((tg as Vector2) / 16.0).floor())), "la freccia porta a una pagina raggiungibile")
	m.pages_found = maxi(1, m.pages_found)
	Missions.update(m)
	await frames(m, 3)
	check(m.journey_step() == 2, "trovata la pagina si esplora")
	# 3. quattro luoghi, seguendo la freccia
	for k in 4:
		tg = Missions.target(m)
		if tg == null:
			break
		check(not m.in_barn(Vector2i(((tg as Vector2) / 16.0).floor())), "il luogo %d non e' dentro il fienile" % (k + 1))
		m.player.position = tg
		Missions.update(m)
		await frames(m, 2)
	check(m.journey_step() == 3, "seguendo la freccia si scoprono quattro luoghi (%s)" % [Missions.progress(m)])
	# 4. il livello
	m.player.lv = maxi(m.player.lv, 4)
	Missions.update(m)
	await frames(m, 3)
	check(m.journey_step() == 4, "a livello 4 si raccolgono provviste")
	# 5. le provviste
	tg = Missions.target(m)
	check(tg != null and not m.in_barn(Vector2i(((tg as Vector2) / 16.0).floor())), "la freccia porta a una risorsa raggiungibile")
	m.player.mats["legna"] = int(m.player.mats.get("legna", 0)) + 18
	Missions.update(m)
	await frames(m, 3)
	check(m.journey_step() == Missions.BARN_STAGE, "con le provviste si arriva al fienile")
	m.player.position = m.cell_pos(m.SEEDS[0] + Vector2i(0, 6))


static func _moments_before_barn(m) -> void:
	_forget_farmer(m)
	m.persist["journey"] = Missions.BARN_STAGE - 1
	await go(m, m.cell_pos(m.SEEDS[0] + Vector2i(0, 6)), 10)
	at(m, 16.01)
	check(await _wait_beat(m, "diario") == "L'ANZIANO", "al minuto 16 il diario")
	at(m, 19.01)
	check(await _wait_beat(m, "provviste") == "IL CONTADINO", "al minuto 19 il contadino parla delle scorte")
	at(m, 22.01)
	var before: int = m.enemies.size()
	m.persist.erase(StoryBeats.LAST)
	await go(m, m.cell_pos(m.SEEDS[0] + Vector2i(48, 6)), 20)
	m.state = "play"
	StoryBeats.update(m, 0.1)
	check(StoryBeats.done(m, "imboscata") and m.enemies.size() > before, "al minuto 22 l'imboscata")
	m.state = "play"
	await go(m, m.cell_pos(m.SEEDS[0] + Vector2i(0, 6)), 10)
	at(m, 25.01)
	check(await _wait_beat(m, "paesano") == "UNA PAESANA", "al minuto 25 la richiesta di cercare il fratello")
	check(await _reach_site(m, "paesano"), "il fratello si ritrova")
	check(StoryBeats.prep(m, "paesano"), "salvato: sara' al fienile")


static func _forget_farmer(m) -> void:
	Story.flags(m).erase(Story.BARN_ASSAULT)
	if is_instance_valid(Story.barn_runner):
		m.props.erase(Story.barn_runner)
		Story.barn_runner.queue_free()
	Story.barn_runner = null


static func _barn(m) -> void:
	var f := Story.flags(m)
	_forget_farmer(m)
	await go(m, m.cell_pos(m.SEEDS[0] + Vector2i(0, 6)), 10)
	m.persist["journey"] = Missions.BARN_STAGE
	Story.barn_runtime = false
	at(m, 29.01)
	Story._barn_update(m, 0.1)
	check(Story.barn_status(m) == "approach", "il contadino arriva al 29")
	Story.talk_barn_farmer(m, Story.barn_runner)
	m.state = "play"
	check(Story.barn_status(m) == "march" and BarnMission.stores(m) >= 100, "marcia con le scorte piene: " + str(BarnMission.stores(m)))
	m.player.position = m.barn_pos * 16.0 + Vector2(0, 5 * 16)
	at(m, 29.5)
	Story._barn_update(m, 0.1)
	check(Story.barn_status(m) == "active", "arrivando al fienile l'assalto comincia subito")
	at(m, 30.01)
	await go(m, m.barn_pos * 16.0 + Vector2(0, 5 * 16), 20)
	m.state = "play"
	Story._barn_update(m, 0.1)
	check(Story.barn_status(m) == "active" and Story.barn_t <= 300.01 and Story.barn_t > 290.0, "al minuto 30 comincia, 5 minuti: " + str(Story.barn_t))
	check(BarnMission.wave(m) == 1, "prima ondata")
	m.horde_t = 0.0
	m.horde_update(0.1)
	check(m.enemies.any(func(e): return e.horde), "i nemici arrivano")
	Story._barn_update(m, 1.0)
	check(BarnMission.ally != null and is_instance_valid(BarnMission.ally), "il paesano salvato combatte con te")
	# da assente le scorte calano
	var full := BarnMission.stores(m)
	var left := Story.barn_t
	m.player.position = m.barn_pos * 16.0 + Vector2(0, 60 * 16)
	m.state = "play"
	Story._barn_update(m, 40.0)
	check(BarnMission.stores(m) <= full - 9 and absf(Story.barn_t - left) < 0.5, "lontano: tempo fermo e scorte in calo (%d -> %d)" % [full, BarnMission.stores(m)])
	m.player.position = m.barn_pos * 16.0 + Vector2(0, 5 * 16)
	m.clear_horde()
	Story.barn_t = 300.0 - 80.0
	Story._barn_update(m, 0.1)
	check(BarnMission.wave(m) == 2, "seconda ondata a 75 secondi")
	Story.barn_t = 300.0 - 166.0
	var before_pause := BarnMission.stores(m)
	Story._barn_update(m, 0.1)
	m.state = "play"
	check(BarnMission.wave(m) == 3 and BarnMission.stores(m) > before_pause, "pausa: si ripara")
	var count: int = m.enemies.filter(func(e): return e.horde).size()
	m.horde_t = 0.0
	m.horde_update(0.1)
	check(m.enemies.filter(func(e): return e.horde).size() == count, "nella pausa non arriva nessuno")
	Story.barn_t = 300.0 - 191.0
	Story._barn_update(m, 0.1)
	m.state = "play"
	check(int(f.get(BarnMission.FIRE, 0)) == 1, "terza ondata: il fienile prende fuoco")
	await frames(m, 3)
	var sk: W3DSkin = m.skin
	check(sk.story_marks != null and shown(sk, "fuoco"), "il fuoco si vede in 3D")
	await go(m, (BarnMission.fire_pos(m) + Vector2(2.5, 6.0)) * 16.0, 240)
	m.get_viewport().get_texture().get_image().save_png("user://missione_fuoco.png")
	m.state = "play"
	m.player.position = BarnMission.fire_pos(m) * 16.0
	m.enemies = m.enemies.filter(func(e): return is_instance_valid(e) and not e.horde)
	for i in 8:
		m.state = "play"
		Story._barn_update(m, 1.0)
	check(int(f.get(BarnMission.FIRE, 0)) == 2, "stando sul fuoco lo si spegne")
	m.player.position = m.barn_pos * 16.0 + Vector2(0, 5 * 16)
	Story.barn_t = 300.0 - 261.0
	m.state = "play"
	Story._barn_update(m, 0.1)
	check(BarnMission.boss != null and is_instance_valid(BarnMission.boss), "al minuto 37 il capobranco")
	Story.barn_t = 0.05
	m.state = "play"
	Story._barn_update(m, 1.0)
	check(Story.barn_status(m) == "active" and Story.objective(m).begins_with("SCONFIGGI IL CAPOBRANCO"), "a tempo scaduto resta il capobranco: " + Story.objective(m))
	# scorte perdute: si ripete
	f[BarnMission.STORES] = 1
	BarnMission.loss = 0.0
	m.player.position = m.barn_pos * 16.0 + Vector2(0, 60 * 16)
	m.state = "play"
	Story._barn_update(m, 20.0)
	m.state = "play"
	check(Story.barn_status(m) == "march" and BarnMission.stores(m) >= 100 and BarnMission.boss == null, "scorte perdute: l'assalto si ripete con scorte nuove")
	var kept := BarnMission.stores(m)
	Story._barn_update(m, 60.0)
	check(BarnMission.stores(m) == kept, "alla ripetizione le scorte aspettano il ritorno")
	m.player.position = m.barn_pos * 16.0 + Vector2(0, 5 * 16)
	Story._barn_update(m, 0.1)
	check(Story.barn_status(m) == "active" and absf(Story.barn_t - 300.0) < 1.0, "tornando al fienile ricomincia")
	Story.barn_t = 300.0 - 262.0
	m.state = "play"
	Story._barn_update(m, 0.1)
	var chief = BarnMission.boss
	check(chief != null, "di nuovo il capobranco")
	var souls_before: int = m.player.souls
	if is_instance_valid(chief):
		chief.hurt(9999999.0, Vector2.RIGHT, 0.0, false)      # ucciso come in partita
	await frames(m, 40)
	check(f.has(BarnMission.BOSS_DEAD) or Story.barn_done(m), "la morte del capobranco viene registrata")
	var souls: int = m.player.souls
	for i in 3:
		if Story.barn_status(m) != "active":
			break
		m.player.position = m.barn_pos * 16.0 + Vector2(0, 5 * 16)
		m.state = "play"
		Story._barn_update(m, 0.1)
	m.state = "play"
	check(Story.barn_done(m) and m.player.souls > souls_before, "caduto il capobranco: vittoria e premio in base alle scorte")
	check(m.allies.is_empty() or BarnMission.ally == null, "l'alleato torna a casa")
	m.journey_update()
	m.state = "play"
	check(m.journey_step() == Missions.BARN_STAGE + 1, "la storia avanza")


static func _lights(m) -> void:
	await go(m, m.cell_pos(m.SEEDS[0] + Vector2i(0, 6)), 10)
	m.persist["journey"] = Missions.RADURA_STAGE - 2
	at(m, 40.01)
	# con fotogrammi lunghi l'anziano arriva gia' durante quelli dopo la morte del capobranco
	var gia := StoryBeats.done(m, "anziano_luci")
	check(gia or await _wait_beat(m, "anziano_luci") == "L'ANZIANO", "al minuto 40 l'anziano")
	var sk: W3DSkin = m.skin
	for row in [["traccia1", 43.01, "cronotone"], ["traccia2", 49.01, "fiala"], ["traccia3", 55.01, "scudo"]]:
		if row[0] == "traccia2":
			at(m, 46.01)
			m.persist.erase(StoryBeats.LAST)
			await go(m, m.cell_pos(m.SEEDS[0] + Vector2i(46, -4)), 10)
			m.state = "play"
			StoryBeats.update(m, 0.1)
			check(StoryBeats.done(m, "ombre"), "al minuto 46 la seconda imboscata")
			m.state = "play"
		if row[0] == "traccia3":
			at(m, 53.01)
			await go(m, m.cell_pos(m.SEEDS[0] + Vector2i(0, 6)), 10)
			check(await _wait_beat(m, "futuro") == "UNA PAESANA", "al minuto 53 l'oggetto del futuro")
			await frames(m, 3)
			check(shown(sk, "cabina"), "la cabina e' in piazza")
		await go(m, m.cell_pos(m.SEEDS[0] + Vector2i(0, 6)), 10)
		at(m, row[1])
		check(await _wait_beat(m, row[0]) != "", "al suo minuto la " + str(row[0]))
		if not StoryBeats.open_sites(m).has(row[0]):
			check(false, "meta aperta per " + str(row[0]))
			continue
		var cell := Vector2i((StoryBeats.site_pos(m, row[0]) / 16.0).floor())
		print("MISSIONE   ", row[0], " a ", int(Vector2(cell - m.SEEDS[0]).length()), " celle dal villaggio")
		await frames(m, 3)
		check(sk.story_marks.nodes.has(row[0]), "il segno della meta viene creato: " + str(row[0]))
		check(await _reach_site(m, row[0]), "raggiunta la " + str(row[0]))
		check(StoryBeats.prep(m, row[2]), "premio della " + str(row[0]) + ": " + str(row[2]))


static func _clearing(m) -> void:
	await go(m, m.cell_pos(m.SEEDS[0] + Vector2i(0, 6)), 10)
	m.persist["journey"] = Missions.RADURA_STAGE
	var spot := Missions.radura_cell(m)
	at(m, 57.2)
	await frames(m, 3)
	var sk: W3DSkin = m.skin
	await go(m, m.cell_pos(spot + Vector2i(0, 9)), 240)
	check(not shown(sk, "ufo"), "con i requisiti non c'e' un ufo fermo: arriva con la cutscene")
	m.get_viewport().get_texture().get_image().save_png("user://missione_ufo_sospeso.png")
	m.player.chrono = 0.0
	m.player.position = m.cell_pos(spot)
	m.state = "play"
	Missions.update(m)
	check(m.side_scroll_active, "arrivando comincia il combattimento")
	check(m.player.flasks == m.player.max_flasks + 1 and m.player.chrono >= Chrono.MAX_E - 0.1, "gli aiuti delle tracce: fiala in piu' e Cronotone carico")
	m._side_scroll_stop()
	Story.flags(m)["radura_done"] = true
	await go(m, m.cell_pos(spot + Vector2i(0, 3)), 400)      # il tempo che il messaggio a schermo sparisca
	check(shown(sk, "quadrante") and not sk.story_marks.nodes.has("ufo"), "resta il quadrante bruciato")
	m.get_viewport().get_texture().get_image().save_png("user://missione_quadrante.png")
	at(m, 70.0)
	step(m)
	at(m, 71.2)
	check(step(m) == "UNA VOCE LONTANA" or Story.flags(m).has("campana_suonata"), "un minuto dopo suona la campana")

	# il gancio: quadrante, anziano, relitto; solo dopo la freccia porta alla campana
	m.persist["journey"] = Missions.BELL_STAGE
	Story.flags(m).erase(Gancio.FLAG)
	if not Story.flags(m).has("dev_x"):
		Story.flags(m)["dev_x"] = float(m.SEEDS[0].x + 30)
		Story.flags(m)["dev_y"] = float(m.SEEDS[0].y)
	for n in Gancio.FATTO:
		var tg: Variant = Missions.target(m)
		check(Gancio.passo(m) == n and tg != null, "gancio, passo %d: la freccia ha un bersaglio" % n)
		if tg == null:
			break
		m.player.position = (tg as Vector2) + Vector2(0, 18)
		m.state = "play"
		Missions.update(m)
		check(Gancio.passo(m) == n + 1 and m.state == "dialog", "gancio, passo %d: arrivando si chiude e parla" % n)
		m.state = "play"
	check(Gancio.fatto(m) and m.journey_step() == Missions.BELL_STAGE, "finito il gancio resta la campana")


## il rapimento vero: lontano dal villaggio la sequenza parte al minuto 1, non prima
static func _abduction(m) -> void:
	var f := Story.flags(m)
	for key in [Story.INV, W3DCine.FLAG, Story.CHRONO, Story.SING, "radura_done"]:
		f.erase(key)
	f[Story.ESCAPE_INTRO] = true
	var sk: W3DSkin = m.skin
	await go(m, m.cell_pos(m.SEEDS[0] + Vector2i(85, 0)), 30)
	at(m, 0.8)
	Story.ufo_wait = 30.0
	m.state = "play"
	Story.update(m, 0.1)
	check(sk.cine == null or not sk.cine.active, "lontano dal villaggio, prima del minuto 1 il rapimento non parte")
	at(m, 1.02)
	m.state = "play"
	m.enemies.clear()
	m.player.hp = m.player.max_hp
	Story.update(m, 0.1)
	check(sk.cine != null and sk.cine.active, "al minuto 1 parte la sequenza del rapimento")


## il volo, anche se il rapimento avviene accanto al villaggio, e' lungo: si riproduce davvero e si misura
static func _flight(m) -> void:
	var sk: W3DSkin = m.skin
	var c: W3DCine = sk.cine
	if c == null or not c.active:
		check(false, "nessuna sequenza da misurare")
		return
	var from: Vector3 = c.anchors["VOLO"]["p"]
	var to: Vector3 = c.anchors["F1"]["p"]
	var hero: Vector3 = c.anchors["P0"]["p"]
	var span := Vector2(from.x - to.x, from.z - to.z).length()
	print("MISSIONE   rapito a %.0f celle dall'arrivo, volo di %.0f celle" % [Vector2(hero.x - to.x, hero.z - to.z).length(), span])
	check(span >= 90.0, "il volo e' lungo anche partendo dal villaggio")
	var last := Vector3.ZERO
	var flown := 0.0
	# i tempi del volo si leggono dalla cutscene: cambiandola nell'editor la prova la segue
	var carro: Array = c.cut["act"]["cart"]
	var da := float(carro[0]["t"])
	var al := float(carro[-1]["t"])
	var shots := [lerpf(da, al, 0.2), lerpf(da, al, 0.5), lerpf(da, al, 0.8)]
	var t0 := Time.get_ticks_msec()
	var started := 0
	var ended := 0
	while c.active and c.t < al + 0.1 and Time.get_ticks_msec() - t0 < 120000:
		await m.get_tree().process_frame
		if c.t >= da + 0.1 and c.t <= al and c.acts.has("cart"):
			var q: Vector3 = (c.acts["cart"] as Node3D).position
			if started == 0:
				started = Time.get_ticks_msec()
			else:
				flown += Vector2(q.x - last.x, q.z - last.z).length()
			last = q
			ended = Time.get_ticks_msec()
		if not shots.is_empty() and c.t >= shots[0]:
			m.get_viewport().get_texture().get_image().save_png("user://volo_rapimento_%d.png" % shots.size())
			shots.pop_front()
	var secs := maxf(0.001, (ended - started) / 1000.0)
	print("MISSIONE   percorse %.0f celle in %.1f secondi veri (%.1f celle al secondo)" % [flown, secs, flown / secs])
	check(flown >= 80.0, "nel volo si percorre molta strada")
	c.finish()
	await frames(m, 10)


## morire a villaggio invaso: ci si rialza dove si e' caduti, o all'uscita della prigione. Mai in paese per forza
static func _deaths(m) -> void:
	var f := Story.flags(m)
	f.erase(Story.INV)
	f["inv_dead"] = []      # il villaggio torna invaso davvero
	# un passo precedente puo' aver liberato il villaggio: la sua cutscene parte dopo 2,5 secondi di gioco e, finche'
	# dura, tiene l'eroe sotto la camera annullando rinascite e spostamenti. Qui si annulla, come il resto della liberazione
	var cine: W3DCine = (m.skin as W3DSkin).cine
	print("MISSIONE   prima delle morti: liberazione in attesa %.1f s, cutscene in corso %s" % [Story.lib_t, cine != null and cine.active])
	Story.lib_t = -1.0
	if cine != null and cine.active:
		cine.finish(false)
	StoryClock.enforced = false
	var field: Vector2 = m.cell_pos(m.free_near(m.SEEDS[0] + Vector2i(60, -30)))
	await go(m, field, 30)
	m.persist["play_t"] = 5000.0
	m.field_death_t = -1e9
	m.state = "play"
	m.player.souls = 321
	m.game_over(false)
	m.respawn()
	var d: float = m.player.position.distance_to(field) / 16.0
	check(d >= 8.0 and d <= 16.0, "ci si rialza a qualche passo da dove si e' caduti (a %.1f celle)" % d)
	check(m.stain != null and m.stain.position.distance_to(field) < 4.0 * 16.0, "la macchia resta dove si e' caduti")
	m.state = "play"
	await frames(m, 20)
	check(m.player.souls < 321 and int(m.stain_data.get("souls", 0)) == 321, "le istanti non tornano da sole: vanno riprese (in tasca %d)" % m.player.souls)
	check(m.player.position.distance_to(m.cell_pos(m.SEEDS[0])) > 40.0 * 16.0, "non in paese")
	await go(m, field, 10)
	_die(m)
	var exit_d: float = m.player.position.distance_to(m.prison_exit_pos()) / 16.0
	check(exit_d < 5.0, "due volte di fila nello stesso punto: uscita della prigione (a %.1f celle)" % exit_d)
	await frames(m, 10)
	m.state = "play"
	m.death_area = "int|prova"
	m.death_pos = Vector2(100, 100)
	m.respawn()
	check(m.area == "world" and m.player.position.distance_to(m.prison_exit_pos()) < 5.0 * 16.0, "morte in un interno: uscita della prigione")


static func _die(m) -> void:
	m.state = "play"
	m.player.souls = 0
	m.game_over(false)
	m.respawn()


## la partita sulla carta: quanto si aspetta fra un evento a orario e il successivo
static func _timeline() -> void:
	var marks: Array = [0.0]
	for b: Dictionary in StoryBeats.list():
		marks.append(float(b["minuto"]))
	for pair in [["rapimento", "minuto"], ["singolarita", "minuto_chiusura"], ["fienile", "minuto"], ["radura", "minuto"]]:
		marks.append(StoryClock.cfg(pair[0], pair[1]))
	var barn := StoryClock.cfg("fienile", "minuto")
	for key in ["ondata2", "pausa", "ondata3", "capobranco", "durata_secondi"]:
		marks.append(barn + StoryClock.cfg("fienile", key) / 60.0)
	for key in ["ondata2_al_piu_tardi", "ondata3_al_piu_tardi"]:
		marks.append(StoryClock.cfg("liberazione", key))
	marks.sort()
	var worst := 0.0
	var worst_at := 0.0
	for i in range(1, marks.size()):
		if marks[i] <= StoryClock.cfg("radura", "minuto") and marks[i] - marks[i - 1] > worst:
			worst = marks[i] - marks[i - 1]
			worst_at = marks[i - 1]
	print("MISSIONE attesa piu' lunga senza eventi a orario fino alla radura: %.1f minuti (dal minuto %.1f)" % [worst, worst_at])
	check(worst <= 5.0, "mai piu' di 5 minuti senza un evento a orario")
