class_name CampaignTest
extends RefCounted
## Prova (--attitest): gioca in ordine tutte le tappe degli Atti II-V nel mondo vero. Controlla che ogni luogo esista,
## stia nel bioma giusto e sia percorribile, che ondate e guardie non si chiudano da sole, che il rampino passi il
## fiume, che la strada del carro sia libera per le collisioni dell'auto e che guida, scorrimento e volo chiudano la
## tappa. Salva scatti in user://atti_*.png. I nemici li abbatte la prova: la difficolta' non e' misurata. Non salva.

static var errors: Array[String] = []


static func check(ok: bool, what: String) -> void:
	if not ok:
		errors.append(what)
	print("ATTI ", "ok      " if ok else "ERRORE  ", what)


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


static func shot(m, file: String) -> void:
	await frames(m, 200)      # il terreno 3D si costruisce poco alla volta
	m.get_viewport().get_texture().get_image().save_png("user://atti_%s.png" % file)


static func tick(m) -> void:
	m.state = "play"
	Campaign.update(m, 0.1)


static func kill_all(m) -> void:
	for e in Campaign.foes.duplicate():
		if is_instance_valid(e):
			m.enemies.erase(e)
			Campaign.on_enemy_died(e)
			e.queue_free()


static func run(m) -> void:
	errors.clear()
	m.auto_doors = false
	await frames(m, 20)
	m.build_area("world")
	m.state = "play"
	m.persist["bosses"] = {"boss_jailer": true}
	var f := Story.flags(m)
	for key in [Story.INV, Story.CHRONO, Story.ESCAPE_INTRO, W3DCine.FLAG, "radura_done", "campana_suonata"]:
		f[key] = true
	for key in [Campaign.STEP, Campaign.SITES, Campaign.GRAPPLE, Campaign.PHASE_SHOWN, "poi_seen", W3DDream.SEEN, W3DDream.SEEN_AT, Campaign.DEFENCE]:
		m.persist.erase(key)
	m.persist["journey"] = m.JOURNEY_N
	m.persist["journey_v"] = Missions.VERSION
	m.spawns.clear()
	Campaign.reset_runtime()
	m.player.lv = 1
	await go(m, m.cell_pos(m.SEEDS[0] + Vector2i(0, 6)), 40)
	tick(m)
	check(m.persist.has(Campaign.PHASE_SHOWN), "all'inizio degli atti scatta il titolo della fase 2")
	# il cartello vero (nelle prove e' saltato): si mostra, si fotografa e si torna a giocare
	check(m.PHASE_TITLES.size() == 2 and m.PHASE_TITLES[1] == "ARMY OF DUMBNESS", "il titolo e' ARMY OF DUMBNESS")
	m.state = "play"
	m.show_phase(1)
	var t0 := Time.get_ticks_msec()
	while m.state != "loading" and Time.get_ticks_msec() - t0 < 10000:
		await m.get_tree().process_frame
	for k in 4:
		await m.get_tree().process_frame
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://atti_fase2.png")
	while m.state != "play" and Time.get_ticks_msec() - t0 < 20000:
		await m.get_tree().process_frame
	check(m.state == "play", "dopo il cartello si torna a giocare")
	m.phase = 0
	var total := Campaign.list().size()
	var solo := ""      # --solo=<id>: si gioca una sola tappa (le altre si saltano), per provare solo cio' che si e' toccato
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--solo="):
			solo = a.substr(7)
	var solo_i := Campaign.list().find(Campaign.find(solo)) if solo != "" else 0
	if solo != "":
		m.persist[Campaign.STEP] = solo_i
	check(Campaign.on(m) and total > 20, "gli atti cominciano dopo la campana: %d tappe" % total)
	# --da=<id> --fino=<id> --giri=N: ripete un tratto della catena, per cogliere sul fatto i difetti che capitano ogni tanto
	var indici: Array = range(total)
	var da := -1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--da="):
			da = Campaign.list().find(Campaign.find(a.substr(5)))
	if da >= 0:
		var fino := total - 1
		var giri := 1
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--fino="):
				fino = Campaign.list().find(Campaign.find(a.substr(7)))
			elif a.begins_with("--giri="):
				giri = int(a.substr(7))
		indici = []
		for g in giri:
			indici.append_array(range(da, fino + 1))
	for i: int in indici:
		if i < solo_i:
			continue
		if i == da:
			m.persist[Campaign.STEP] = da
			m.persist["opened"].erase("gate:g_forge")
			print("ATTI ===== nuovo giro da ", Campaign.list()[da]["id"])
		if bool(Campaign.list()[i].get("salta", false)):
			continue
		var s := Campaign.step(m)
		if s.is_empty():
			break
		var id := str(s["id"])
		print("ATTI --- ", id, " [", s["tipo"], "] ", m.objective())
		check(m.objective().begins_with(str(s["txt"]).substr(0, 12)), id + ": l'obiettivo a schermo e' quello della tappa")
		match str(s["tipo"]):
			"parla":
				check(Campaign.target(m) != null, id + ": la freccia indica l'anziano")
				m.state = "play"
				check(Campaign.talk_elder(m), id + ": parlando con l'anziano si chiude")
			"esplora":
				await _explore(m, s, i)
			"livello":
				tick(m)
				check(Campaign.index(m) == i, id + ": senza livello non avanza")
				m.player.lv = int(s["n"])
				tick(m)
				check(Campaign.index(m) == i + 1, id + ": al livello richiesto si chiude")
			"meta":
				await _site(m, s, i)
			"carico":
				await _cargo(m, s, i)
			"visore":
				await SealTest.visore(m, i)
			"furtivo":
				await SealTest.furtivo(m, i)
			"rituale":
				await _ritual(m, s, i)
			"scalata":
				await _climb(m, s, i)
			"sogno":
				check(Campaign.crypt_sealed(m), id + ": la Cripta e' chiusa")
				check(W3DDream.pending(m) == W3DDream.MESSAGES, id + ": al prossimo riposo arriva la ripresa completa")
				tick(m)
				check(Campaign.index(m) == i, id + ": senza il messaggio non avanza")
				m.persist[W3DDream.SEEN] = W3DDream.MESSAGES
				tick(m)
				check(Campaign.index(m) == i + 1, id + ": vista la trasmissione, si chiude")
			"difendi":
				await _defense(m, s, i)
			"attraversa":
				await _crossing(m, s, i)
			"guida":
				await _drive(m, s, i)
			"scorrimento":
				await _side(m, s, i)
			"custode":
				var names: Array = s["custodi"]
				check(Campaign.target(m) != null, id + ": la freccia indica la porta")
				for k in names.size():
					tick(m)
					check(Campaign.index(m) == i, id + ": con un custode in piedi non avanza")
					m.persist["bosses"][str(names[k])] = true
					if str(names[k]) in ["boss_wraith", "boss_gargoyle", "boss_forge"]:
						m.guardians += 1
				tick(m)
				check(Campaign.index(m) == i + 1, id + ": abbattuti i custodi, si chiude")
			"volo":
				await _flight(m, s, i)
		if Campaign.index(m) != Campaign.after(i):
			check(false, id + ": FERMA, la forzo per continuare la prova")
			m.ufo_stop()
			Campaign.complete(m)
		m.state = "play"
		if solo != "" and id == solo:
			break
	if solo == "" and da < 0:
		check(not Campaign.on(m), "la catena arriva in fondo")
	print("ATTI ESITO=", "OK" if errors.is_empty() else "FALLITO (%d errori)" % errors.size())
	for e in errors:
		print("ATTI   - ", e)
	m.get_tree().quit(0 if errors.is_empty() else 1)


static func _explore(m, s: Dictionary, i: int) -> void:
	var id := str(s["id"])
	var p := Campaign.explored(m, int(s["bioma"]), int(s["n"]))
	print("ATTI    da scoprire: ", p.y, " (gia' visti ", p.x, ")")
	var there: int = m.pois.filter(func(po): return m.biome_at(po["cell"].x, po["cell"].y) == int(s["bioma"])).size()
	check(there >= int(s["n"]), "%s: nel bioma ci sono abbastanza luoghi (%d)" % [id, there])
	if p.x < p.y:
		check(Campaign.target(m) != null, id + ": la freccia indica un luogo da scoprire")
	var guard := 0
	while Campaign.index(m) == i and guard < 12:
		guard += 1
		var to: Variant = Campaign.target(m)
		if to != null:
			await go(m, to, 4)
		tick(m)
	check(Campaign.index(m) == i + 1, id + ": scoperti i luoghi, la tappa si chiude")


static func _site(m, s: Dictionary, i: int, closes := true) -> void:
	var id := str(s["id"])
	var c := Campaign.site_cell(m, s)
	var spec: Dictionary = s["luogo"]
	if spec.has("bioma"):
		check(m.biome_at(c.x, c.y) == int(spec["bioma"]), "%s: il luogo e' nel bioma giusto %s (bioma %d)" % [id, c, m.biome_at(c.x, c.y)])
	var pos: Vector2 = m.cell_pos(c)
	m.ensure_area(pos, 2)
	check(m.reach[m.idx(c)] == 1 and m.is_floor(c), "%s: il luogo e' percorribile %s" % [id, c])
	await go(m, pos + Vector2(0, 20 * 16), 30)
	tick(m)
	check((int(s.get("guardie", 4)) == 0 or not Campaign.foes.is_empty()) and Campaign.index(m) == i, id + ": avvicinandosi compaiono le guardie: " + str(Campaign.foes.size()))
	# allontanarsi non regala la tappa
	var n := Campaign.foes.size()
	for e in Campaign.foes:
		m.enemies.erase(e)
		e.queue_free()
	await go(m, pos, 3)
	tick(m)
	check(Campaign.index(m) == i and Campaign.foes.size() == n, id + ": le guardie sparite ritornano (%d di %d)" % [Campaign.foes.size(), n])
	pos = Campaign.site_pos(m, s)      # puo' essersi spostata nel punto sgombro
	await go(m, pos + Vector2(0, 4 * 16), 20)
	check(m.skin.story_marks.nodes.has("atto_" + str(s["segno"])), id + ": il segno c'e' in 3D")
	await shot(m, id)
	kill_all(m)
	await go(m, pos + Vector2(0, 16), 3)
	tick(m)
	if closes:
		check(Campaign.index(m) == i + 1, id + ": libero e raggiunto, si chiude")


static func _cargo(m, s: Dictionary, i: int) -> void:
	var id := str(s["id"])
	await _site(m, s, i, false)
	check(Cargo.holding(m) and Campaign.index(m) == i, id + ": libere le fonderie, il cuore e' sulle spalle")
	Cargo.last_pos = Vector2.INF      # la prova salta fino al ponte: non e' una rinascita
	await go(m, Cargo.goal_pos(m, s), 3)
	tick(m)
	check(Campaign.index(m) == i + 1 and not m.persist.has(Cargo.KEY), id + ": consegnato al ponte, la tappa si chiude")


static func _ritual(m, s: Dictionary, i: int) -> void:
	var id := str(s["id"])
	W3DRitual.bot = func(_round: int, pos: int, options: Array) -> int: return options.find(W3DRitual.syllable(pos))
	await _site(m, s, i, false)      # prima fase: il carro
	check(Campaign.index(m) == i and not (m.skin.cine != null and m.skin.cine.active), id + ": trovato il carro il rituale non parte")
	var e := Campaign.eff(m, s)
	check(bool(m.persist.get("rito_" + id, false)) and str(e["id"]) == id + "_rito", id + ": trovato il carro si apre il luogo del rito")
	var d := Vector2(Campaign.site_cell(m, e) - Campaign.site_cell(m, s)).length()
	check(d >= 30.0, id + ": il luogo del rito e' lontano dal carro (%.0f celle)" % d)
	check(Campaign.target(m) != null and m.objective().begins_with(str(e["txt"]).substr(0, 12)), id + ": la freccia e l'obiettivo guidano al luogo del rito")
	await _site(m, e, i, false)      # seconda fase: il rito
	var sk: W3DSkin = m.skin
	check(sk.cine != null and sk.cine.active and sk.cine.id == "rituale", id + ": liberato il posto, comincia il rituale")
	check(Campaign.index(m) == i, id + ": la tappa non si chiude prima delle parole")
	if sk.cine != null and sk.cine.active:
		Engine.time_scale = 4.0
		var t0 := Time.get_ticks_msec()
		var rite: W3DRitual = sk.cine.dream
		var count := 0
		while sk.cine.active and Time.get_ticks_msec() - t0 < 200000:
			count += 1
			await m.get_tree().process_frame
		Engine.time_scale = 1.0
		print("ATTI    rituale: %.0f s veri, %d fotogrammi, in corso %s, istante %.1f, fase %s, errori %d" % [(Time.get_ticks_msec() - t0) / 1000.0, count,
				sk.cine.active, sk.cine.t, rite.phase, rite.mistakes])
	W3DRitual.bot = Callable()
	check(Campaign.index(m) == i + 1, id + ": finito il rituale, la tappa si chiude")


static func _climb(m, s: Dictionary, i: int) -> void:
	var c := Campaign.site_cell(m, s)
	await go(m, m.cell_pos(c) + Vector2(0, 14 * 16), 20)
	Campaign.armed = true
	await go(m, m.cell_pos(c), 2)
	tick(m)
	var cine_t := Time.get_ticks_msec()      # la prima volta c e la breve scena d arrivo: la scalata parte alla fine
	var vista := false
	while not m.ufo is ClimbTower and Time.get_ticks_msec() - cine_t < 30000:
		vista = vista or m.get_tree().root.find_children("Arrivo", "TorreCine", true, false).size() > 0 or m.state == "fade"
		await frames(m, 2)
	check(vista, "la prima volta arriva la scena del campanile")
	var tower = m.ufo
	check(tower is ClimbTower and not tower.practice, "ai piedi del campanile comincia la scalata")
	if not tower is ClimbTower:
		return
	await frames(m, 10)
	tower.leave()
	await frames(m, 10)
	check(m.ufo == null and Campaign.index(m) == i and m.player.visible, "scendendo la tappa resta aperta")
	await go(m, m.cell_pos(c) + Vector2(0, 14 * 16), 5)
	tick(m)
	await go(m, m.cell_pos(c), 2)
	tick(m)
	cine_t = Time.get_ticks_msec()      # la scena d arrivo c e ogni volta: si aspetta anche risalendo
	while not m.ufo is ClimbTower and Time.get_ticks_msec() - cine_t < 30000:
		await frames(m, 2)
	tower = m.ufo
	check(tower is ClimbTower, "si puo' risalire")
	if not tower is ClimbTower:
		return
	await frames(m, 10)
	tower.rules.no_bells = true
	tower.rules.no_foes = true
	tower.rules.foes.clear()
	tower.rules.bells.clear()
	tower.rules.puzzles.solve_all()
	tower.rules.h["f"] = tower.rules.top
	tower.rules.h["u"] = tower.rules.goal_u
	tower.rules.h["y"] = tower.rules.floor_y(tower.rules.top, tower.rules.goal_u)
	var t0 := Time.get_ticks_msec()
	while m.ufo != null and Time.get_ticks_msec() - t0 < 40000:
		await frames(m, 1)
	await frames(m, 10)
	check(m.ufo == null and Campaign.index(m) == i + 1 and m.player.visible, "in cima al fulmine la tappa si chiude")


static func _defense(m, s: Dictionary, i: int) -> void:
	await go(m, m.cell_pos(m.SEEDS[0] + Vector2i(0, 6)), 20)
	var waves: Array = s["ondate"]
	var most := int(s.get("insieme", 999))
	var own: String = str(m.player.wslots[m.player.wcur]["f"])
	var ids := {}      # ogni nemico delle ondate visto in campo, contato una volta
	if s.has("arma_forzata"):
		tick(m)
		check(Campaign.foes.size() == Campaign.WAKE_FOES and m.player.forced_w.is_empty(), "arrivano i primi morti, ancora col bastone")
		var risen: Enemy = Campaign.foes[0]
		for k in Campaign.WAKE_FALLS:
			risen.hurt(999999.0, Vector2.RIGHT, 0.0, false)
		check(not risen.dying and Campaign.falls == Campaign.WAKE_FALLS, "cadono e si rialzano")
		tick(m)
		check(Campaign.defence_phase(m, s) == "orda" and m.state == "dialog", "il Cronotone da' la motosega e l'Anziano grida")
		await shot(m, str(s["id"]) + "_grido")
		m.state = "play"
		for e in Campaign.foes:      # la prima ondata puo' essere gia' partita durante lo scatto
			ids[e.get_instance_id()] = true
		kill_all(m)
		check(Campaign.foes.is_empty(), "con la motosega i primi morti restano a terra")
	var want := 0
	for wv: Array in waves:
		for g: Array in wv:
			want += int(g[1])
	tick(m)
	check(Campaign.wave >= 1 and Campaign.foes.size() > 0 and Campaign.foes.size() <= most, "le ondate partono: %d in campo" % Campaign.foes.size())
	check(Campaign.foes.all(func(e): return e.is_processing()), "i nemici dell'orda si muovono da soli")
	check(Campaign.sheltering(m), "il paese e' sotto assedio")
	check(m.props.filter(func(p): return p.kind == "elder" and p.visible).is_empty(), "l'Anziano e' al riparo")
	if s.has("arma_forzata"):
		check(str(m.player.weapon()["f"]) == str(s["arma_forzata"]), "in mano c'e' %s (prima %s)" % [m.player.weapon()["f"], own])
	var victim: Enemy = Campaign.foes[0]
	var swings := 0
	while is_instance_valid(victim) and not victim.dying and swings < 8:
		victim.position = m.player.position + m.player.face * 18.0
		m.player.st = m.player.max_st
		m.player.attack()
		swings += 1
		await frames(m, 1)
	check(swings <= 4, "un nemico cade in %d colpi di motosega" % swings)
	for k in 90:
		m.player.hp = m.player.max_hp
		await frames(m, 1)
	check(m.villagers.filter(func(v): return v.visible and v.state == "work").is_empty(), "nessun paesano resta a lavorare")
	await shot(m, str(s["id"]))
	m.state = "play"
	var rounds := 0
	while rounds < 60 and not (Campaign.wave >= waves.size() and Campaign.foes.is_empty() and Campaign.foes_left.is_empty()):
		check(Campaign.foes.size() <= most, "mai piu' di %d insieme" % most)
		for e in Campaign.foes:
			ids[e.get_instance_id()] = true
		kill_all(m)
		rounds += 1
		if not (Campaign.wave >= waves.size() and Campaign.foes_left.is_empty()):
			tick(m)
	check(Campaign.wave == waves.size() and ids.size() >= want - 2, "quattro ondate, in campo %d nemici di %d" % [ids.size(), want])
	tick(m)
	if s.has("arma_forzata"):
		check(Campaign.index(m) == i and Campaign.defence_phase(m, s) == "spenta" and m.player.disarmed, "finite le ondate la motosega si spegne")
		await go(m, Campaign.staff_pos(m) + Vector2(0, 40), 30)
		tick(m)
		check(Campaign.index(m) == i and Campaign.staff != null and Campaign.staff.visible, "il bastone e' piantato e va ripreso")
		await shot(m, str(s["id"]) + "_bastone")
		m.state = "play"
		await go(m, Campaign.staff_pos(m), 5)
		check(Campaign.at_staff(m), "accanto al bastone lo si puo' riprendere")
		Campaign.take_staff(m)
	check(Campaign.index(m) == i + 1, "finite le ondate, il villaggio e' salvo")
	tick(m)
	check(m.player.forced_w.is_empty() and not m.player.disarmed and str(m.player.weapon()["f"]) == own, "finita la difesa torna l'arma di prima")


static func _crossing(m, s: Dictionary, i: int) -> void:
	var gid := str(s["cancello"])
	var gate: Variant = null
	await go(m, m.cell_pos((m.gate_cell[gid] as Vector2i) + Vector2i(-6, 0)), 30)
	for p in m.props:
		if p.kind == "gate_top" and p.dest == gid:
			gate = p
	check(gate != null, "il cancello del ponte esiste")
	if gate == null:
		return
	var gx: float = (gate.cell.x + 0.5) * Game.TS
	var west: Vector2 = m.cell_pos(gate.cell + Vector2i(-1, 1))
	await go(m, west, 20)
	tick(m)
	check(Campaign.index(m) == i, "a ovest del cancello la tappa resta aperta")
	await shot(m, str(s["id"]))
	check(m.player.position.x < gx, "si parte a ovest del cancello")
	check(Campaign.has_grapple(m), "il rampino e' stato ottenuto")
	m.persist.erase(Campaign.GRAPPLE)
	m.state = "play"
	m.gate_try(gate)
	await frames(m, 5)
	check(m.player.position.x < gx, "senza rampino il cancello ferma")
	m.persist[Campaign.GRAPPLE] = true
	m.state = "play"
	m.gate_try(gate)
	var t0 := Time.get_ticks_msec()
	while Campaign.grappling and Time.get_ticks_msec() - t0 < 20000:
		await frames(m, 1)
	await frames(m, 5)
	check(m.player.position.x > gx and not m.persist["opened"].has("gate:" + gid), "col rampino si passa e il cancello resta chiuso")
	check(m.free_at(m.player.position, 4.0), "si atterra in un punto libero")
	m.state = "play"
	m.gate_try(gate)
	check(m.persist["opened"].has("gate:" + gid), "dal lato est il cancello si apre")
	await go(m, m.cell_pos(m.free_near(m.SEEDS[int(s["bioma"])])), 5)
	tick(m)
	check(Campaign.index(m) == i + 1, "arrivati nel bioma, si chiude")


## c'e' un punto libero per l'auto entro qualche cella dall'asse della strada, in ogni tratto controllato
static func _blocked_road(m, route: Array) -> Array:
	var blocked: Array = []
	var sk: W3DSkin = m.skin
	for k in range(0, route.size(), 4):
		var q: Vector2 = route[k]
		m.ensure_area(q * 16.0, 1)
		m.player.position = q * 16.0
		await frames(m, 2)
		var ahead: Vector2 = (route[mini(k + 3, route.size() - 1)] - route[maxi(k - 3, 0)]).normalized()
		var free := false
		for attempt in 2:      # il terreno 3D si costruisce poco alla volta: un punto e' bloccato solo se lo resta dopo un'attesa piu' lunga
			if attempt == 1:
				await frames(m, 30)
			for off: float in [0.0, 1.0, -1.0, 2.0, -2.0, 3.0, -3.0]:
				var side := Vector2(-ahead.y, ahead.x) * off
				var ok := true
				for lon: float in [1.35, 0.0, -1.35]:
					if not sk.world_free((q + side + ahead * lon) * 16.0, 15.0):
						ok = false
				if ok:
					free = true
					break
			if free:
				break
		# l'auto dell'inseguimento attraversa tutto cio' che sta entro 1,4 celle dalla strada (CarChase._free_car): qui
		# conta solo un ostacolo proprio sull'asse, dove nemmeno un tronco stretto lascia passare
		if not free and not sk.world_free(q * 16.0, 8.0):
			blocked.append(Vector2i(q))
	return blocked


## dal punto in cui si sale sul carro c'e' una via libera fino alla strada (cerca a larghezza fra celle libere per l'auto)
static func _reach_road(m, start: Vector2, route: Array) -> int:
	var sk: W3DSkin = m.skin
	var from := Vector2i(floori(start.x / 16.0), floori(start.y / 16.0))
	m.ensure_area(start, 2)
	await frames(m, 30)
	var goals := {}
	for k in mini(8, route.size()):
		goals[Vector2i(floori((route[k] as Vector2).x), floori((route[k] as Vector2).y))] = true
	var seen := {from: 0}
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if goals.has(c):
			return int(seen[c])
		if int(seen[c]) >= 40:
			continue
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			var n := c + d
			if seen.has(n):
				continue
			if goals.has(n) or sk.world_free((Vector2(n) + Vector2(0.5, 0.5)) * 16.0, 12.0):
				seen[n] = int(seen[c]) + 1
				queue.append(n)
	return -1


static func _drive(m, s: Dictionary, i: int) -> void:
	var c := Campaign.site_cell(m, s)
	var from: Vector2 = m.cell_pos(c) + Vector2(0, 14 * 16)
	await go(m, from, 20)
	await go(m, m.cell_pos(c) + Vector2(0, 3 * 16), 20)
	Campaign.armed = true
	tick(m)
	var car = m.ufo
	check(car is CarTrip, "arrivando al carro si sale in auto")
	if not car is CarTrip:
		return
	await frames(m, 20)
	var car_start: Vector2 = car.start_pos
	await shot(m, str(s["id"]) + "_guida")
	# scendere non chiude la tappa
	Campaign.trip_left(m, car.start_pos)
	await frames(m, 5)
	check(m.ufo == null and Campaign.index(m) == i and not Campaign.armed, "scendendo la tappa resta aperta")
	var route: Array = Campaign.chase_route(m, s["tratte"], c) if s.has("tratte") else Campaign.road_route(m, s["strade"])
	var steps := await _reach_road(m, car_start, route)
	print("ATTI    dal carro alla strada: ", steps, " celle (", car_start / 16.0, " -> ", route[0], ")")
	check(steps >= 0, "%s: dal carro si raggiunge la strada con l'auto" % s["id"])
	var blocked: Array = await _blocked_road(m, route)
	if s.has("tratte"):      # i cancelli l'inseguimento li sfonda (lo verifica --inseguimentotest)
		blocked = blocked.filter(func(q): return not m.gate_cell.values().any(func(g): return Vector2(q - g).length() < 4.0))
	print("ATTI    strada: ", route.size(), " celle, punti bloccati ", blocked.size(), " ", blocked.slice(0, 10))
	check(blocked.is_empty(), "%s: la strada e' libera per l'auto" % s["id"])
	await go(m, m.cell_pos(c) + Vector2(0, 3 * 16), 10)
	Campaign.armed = true
	tick(m)
	car = m.ufo
	if car is CarTrip:
		car.at = car.route[car.route.size() - 1]
		if car is CarChase:
			car.lampo = "caduto"      # lo scontro lo prova --inseguimentotest
			car.progress = car.length
			car.here = car.route.size() - 1
		var t0 := Time.get_ticks_msec()
		while m.ufo != null and Time.get_ticks_msec() - t0 < 30000:
			await frames(m, 1)
	await frames(m, 10)
	check(m.ufo == null and Campaign.index(m) == i + 1, "arrivati al villaggio, si chiude")
	check(m.player.position.distance_to(m.cell_pos(m.SEEDS[0])) < 16.0 * 16.0, "si scende in paese")


static func _side(m, s: Dictionary, i: int) -> void:
	var c := Campaign.side_start(m, s)
	check(c.x >= 0, str(s["id"]) + ": la via ha una partenza")
	await go(m, m.cell_pos(c) + Vector2(0, 14 * 16), 20)
	Campaign.armed = true
	await go(m, m.cell_pos(c), 2)
	tick(m)
	check(m.side_road != null, "alla partenza comincia lo scorrimento")
	if m.side_road == null:
		return
	await frames(m, 20)
	m.state = "play"
	m.side_run_stop(true)
	await frames(m, 20)
	check(Campaign.index(m) == Campaign.after(i), "in fondo alla via la tappa si chiude")
	if not s.has("tratte"):
		var pc := Vector2i((m.player.position / 16.0).floor())
		check(m.biome_at(pc.x, pc.y) == 4, "si resta alla cattedrale (bioma %d)" % m.biome_at(pc.x, pc.y))


static func _flight(m, s: Dictionary, i: int) -> void:
	var c := Campaign.site_cell(m, s)
	await go(m, m.cell_pos(c) + Vector2(0, 14 * 16), 10)
	Campaign.armed = true
	await go(m, m.cell_pos(c), 2)
	tick(m)
	var ship = m.ufo
	check(ship is UfoStrike, "al relitto riparato si sale sull'ufo")
	if not ship is UfoStrike:
		return
	check(ship.targets.size() == 3, "tre radici davanti alla cripta")
	ship.at = (ship.targets[0] as Vector2) + Vector2(0, 20)
	ship.aim = Vector2(0, -20)
	await frames(m, 90)
	await shot(m, str(s["id"]) + "_radici")
	check(ship.nodes.size() == 3, "le radici ci sono in 3D")
	for k in 3:
		ship.burning(k, UfoStrike.BURN * 0.5)
		check(ship.left[k] > 0.0, "radice %d: a meta' resta in piedi" % k)
		ship.burning(k, UfoStrike.BURN)
	var t0 := Time.get_ticks_msec()
	while m.ufo != null and Time.get_ticks_msec() - t0 < 30000:
		await frames(m, 1)
	await frames(m, 10)
	check(m.ufo == null and Campaign.index(m) == i + 1, "bruciate le radici, si chiude")
