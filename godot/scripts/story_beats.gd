class_name StoryBeats
extends RefCounted
## I MOMENTI fra una missione e l'altra (data/missioni.json, "momenti"): messaggeri, imboscate, il paesano scomparso,
## le tre tracce e il primo oggetto del futuro. Scattano al loro minuto, uno alla volta e mai troppo vicini. Non
## bloccano la storia: preparano l'appuntamento dopo (alleato al fienile; cronotone, fiala e scudo per la radura).
## Salvati in persist: "momenti" (id -> secondo in cui e' scattato), "luoghi_storia" (mete aperte), "preparazione".

const DONE := "momenti"
const SITES := "luoghi_storia"
const PREP := "preparazione"
const LAST := "momento_ultimo"
const NEAR := 26.0          # celle: avvicinandosi a una meta compaiono le guardie
const REACH := 4.0          # celle: la meta e' raggiunta

static var messenger = null           # il paesano che corre incontro all'eroe
static var messenger_beat: Dictionary = {}
static var leaving = null             # messaggero da togliere quando il dialogo si chiude
static var guards := {}               # id meta -> nemici vivi (solo in memoria: al caricamento tornano)


static func list() -> Array:
	StoryClock._load()
	return StoryClock.data.get("momenti", [])


static func done(m, id: String) -> bool:
	return (m.persist.get(DONE, {}) as Dictionary).has(id)


static func prep(m, key: String) -> bool:
	return bool((m.persist.get(PREP, {}) as Dictionary).get(key, false))


static func give(m, key: String) -> void:
	var p: Dictionary = m.persist.get(PREP, {})
	p[key] = true
	m.persist[PREP] = p


## in che parte della storia si e': decide quali momenti possono scattare
static func phase(m) -> String:
	if not Story.village_free(m):
		return "liberazione"
	if m.journey_step() <= Missions.BARN_STAGE:
		return "scorte" if Story.barn_status(m) == "" else "fienile"
	if m.journey_step() <= Missions.RADURA_STAGE and not Story.is_done(m, "radura_done"):
		return "luci"
	return "dopo"


## il prossimo momento da far scattare ({} = nessuno). I momenti di una fase finita non tornano.
static func next_due(m) -> Dictionary:
	var now := StoryClock.now(m)
	var here := phase(m)
	for b: Dictionary in list():
		if str(b["fase"]) != here or done(m, b["id"]):
			continue
		if now < float(b["minuto"]) * 60.0:
			continue
		return b
	return {}


static func update(m, dt: float) -> void:
	if not StoryClock.on(m) or m.area != "world" or m.side_scroll_active or m.ufo != null:
		return
	_leave(m)
	_sites(m)
	# una missione della storia in corso (liberare il villaggio, recuperare l'apparecchio, difendere il fienile),
	# oppure il respiro dopo la liberazione: nessuno porta niente di nuovo. Un messaggero gia' per strada torna indietro e arrivera' quando si potra'
	if Story.urgent(m) or StoryClock.resting(m):
		if messenger_beat.size() > 0:
			_recall(m)
		return
	if messenger_beat.size() > 0:
		_run_messenger(m, dt)
		return
	if m.state != "play" or Story.barn_status(m) in ["approach", "march", "active", "final"]:
		return
	# prima del rapimento, e finche' l'apparecchio e' a terra, non arriva nessuno
	if not Story.village_free(m) and not (Story.is_done(m, W3DCine.FLAG) and Story.has_chrono(m)):
		return
	var b := next_due(m)
	if b.is_empty():
		return
	# una meta alla volta: la successiva si annuncia quando quella aperta e' chiusa
	if str(b["tipo"]) in ["paesano", "traccia"] and not open_sites(m).is_empty():
		return
	var gap := float(StoryClock.data.get("distanza_minima_fra_momenti_secondi", 90.0))
	if m.persist.has(LAST) and StoryClock.now(m) - float(m.persist[LAST]) < gap:
		return
	if StoryClock.busy(m):
		return
	fire(m, b)


static func fire(m, b: Dictionary) -> void:
	var marks: Dictionary = m.persist.get(DONE, {})
	marks[b["id"]] = StoryClock.now(m)
	m.persist[DONE] = marks
	m.persist[LAST] = StoryClock.now(m)
	match str(b["tipo"]):
		"imboscata":
			var pc := Vector2i((m.player.position / 16.0).floor())
			m.event_ambush(pc)
			speak(m, b["chi"], b["testo"])
		_:      # tutti gli altri arrivano con qualcuno che corre a raccontarlo
			messenger_beat = b
			messenger = null


## il messaggero non ha ancora parlato: il momento non conta come avvenuto e il paesano se ne va
static func _recall(m) -> void:
	var marks: Dictionary = m.persist.get(DONE, {})
	marks.erase(str(messenger_beat.get("id", "")))
	m.persist[DONE] = marks
	messenger_beat = {}
	if messenger != null and is_instance_valid(messenger):
		leaving = messenger
	messenger = null


static func speak(m, who: String, text: String) -> void:
	m.dlg = {"head": who, "text": text, "opts": ["..."], "sel": 0, "qs": "story", "qid": ""}
	m.state = "dialog"
	m.snd("page")


# ------------------------------------------------------------------ messaggeri
static func _run_messenger(m, dt: float) -> void:
	if m.state != "play":
		return
	if messenger == null or not is_instance_valid(messenger):
		var pc := Vector2i((m.player.position / 16.0).floor())
		var home: Vector2 = Vector2(m.SEEDS[0] - pc)
		var from := home.normalized() * 14.0 if home.length() > 20.0 else Vector2.from_angle(randf() * TAU) * 11.0
		messenger = m.add_npc("messaggero", pc + Vector2i(from))
		if messenger != null:
			m.block.erase(messenger.cell)
		return
	var p: Prop = messenger
	var to: Vector2 = m.player.position - p.position
	if to.length() > 30.0:
		var before := p.position
		m.move_body(p, to.normalized() * 70.0 * dt, 4.0)
		if p.position.distance_to(before) < 20.0 * dt:      # incastrato: salta l'ostacolo
			p.position += to.normalized() * 40.0 * dt
		p.spr.flip_h = to.x < 0.0
		return
	var b := messenger_beat
	messenger_beat = {}
	leaving = messenger
	messenger = null
	speak(m, b["chi"], b["testo"])
	deliver(m, b)


## quello che il messaggero porta con se': una meta, un oggetto in piazza
static func deliver(m, b: Dictionary) -> void:
	match str(b["tipo"]):
		"paesano":
			open_site(m, b, site_cell(m, "paesano"))
		"traccia":
			open_site(m, b, site_cell(m, str(b["luogo"])))
		"oggetto_futuro":
			m.persist["futuro_in_piazza"] = true
			m.shake(3.0)


static func _leave(m) -> void:
	if leaving == null or m.state == "dialog":
		return
	if is_instance_valid(leaving):
		m.block.erase(leaving.cell)
		m.props.erase(leaving)
		leaving.queue_free()
	leaving = null


# ------------------------------------------------------------------ mete
## dove si trova la meta: un luogo vero del mondo, nelle regioni raggiungibili
static func site_cell(m, kind: String) -> Vector2i:
	var village: Vector2i = m.SEEDS[0]
	if kind == "relitto":
		var f := Story.flags(m)
		var wreck: Vector2i = village + Vector2i(30, -18)
		if f.has("dev_x"):
			wreck = Vector2i(Vector2(float(f["dev_x"]), float(f["dev_y"])))
		return m.free_near(wreck)
	var options: Array = []
	if kind == "grande_struttura":
		for big: Dictionary in m.world_plan.get("large", []):
			var c: Vector2i = big["pos"]
			if Missions.EARLY_BIOMES.has(m.biome_at(c.x, c.y)):
				options.append(c)
	else:
		for po: Dictionary in m.pois:
			var c2: Vector2i = po["cell"]
			if Missions.EARLY_BIOMES.has(m.biome_at(c2.x, c2.y)):
				options.append(c2)
	if options.is_empty():
		return m.free_near(village + Vector2i(50, -40))
	# il paesano e' vicino, le tracce piu' lontane (a circa un minuto e mezzo di cammino)
	var want := 70.0 if kind == "paesano" else 130.0
	options.sort_custom(func(a, c3): return absf(Vector2(a - village).length() - want) < absf(Vector2(c3 - village).length() - want))
	return m.free_near(options[0])


static func open_site(m, b: Dictionary, cell: Vector2i) -> void:
	var sites: Dictionary = m.persist.get(SITES, {})
	sites[b["id"]] = [cell.x, cell.y]
	m.persist[SITES] = sites


static func open_sites(m) -> Dictionary:
	return m.persist.get(SITES, {})


static func site_pos(m, id: String) -> Vector2:
	var c: Array = open_sites(m)[id]
	return m.cell_pos(Vector2i(int(c[0]), int(c[1])))


static func beat(id: String) -> Dictionary:
	for b: Dictionary in list():
		if b["id"] == id:
			return b
	return {}


## le mete ancora aperte scadono con la fase che preparavano
static func _sites(m) -> void:
	var here := phase(m)
	for id in open_sites(m).keys():
		var b := beat(id)
		var expired: bool = b.is_empty() or (str(b["fase"]) == "scorte" and here not in ["scorte", "fienile"]) or (str(b["fase"]) == "luci" and here == "dopo")
		if expired:
			_close(m, id)
			continue
		if m.state != "play" or str(b["fase"]) == "scorte" and Story.barn_status(m) == "active":
			continue
		var at := site_pos(m, id)
		var dist: float = m.player.position.distance_to(at) / 16.0
		if dist > NEAR:
			continue
		if not guards.has(id):
			guards[id] = _spawn_guards(m, b, at)
		var alive: Array = (guards[id] as Array).filter(func(e): return is_instance_valid(e) and not e.dying and m.enemies.has(e))
		if dist <= REACH and alive.is_empty():
			complete(m, b)


static func _spawn_guards(m, b: Dictionary, at: Vector2) -> Array:
	var out: Array = []
	var pc := Vector2i((at / 16.0).floor())
	var info: Dictionary = m.event_pool(pc)
	var pool: Array = info["pool"]
	var count := 3 if str(b["tipo"]) == "paesano" else 4
	for i in count:
		var c: Vector2i = m.free_near(pc + Vector2i(Vector2.from_angle(TAU * i / count) * 6.0))
		var armed: bool = bool(b.get("armati", false))
		var e: Enemy = m.spawn_enemy("goblin" if armed else str(pool[randi() % pool.size()]), m.cell_pos(c), float(info["mult"]), i == 0, info["tint"])
		if armed:
			e.arm_modern()
		out.append(e)
	return out


static func complete(m, b: Dictionary) -> void:
	_close(m, b["id"])
	if str(b["tipo"]) == "paesano":
		give(m, "paesano")
		speak(m, "IL PAESANO", b["salvato"])
	else:
		match str(b.get("premio", "")):
			"cronotone":
				give(m, "cronotone")
				m.player.chrono = Chrono.MAX_E
			"fiala":
				give(m, "fiala")
				m.player.flasks = m.player.max_flasks
			"scudo":
				give(m, "scudo")
		speak(m, "LA TRACCIA", b["trovato"])
	m.player.add_souls(120)
	m.popup(m.player.position + Vector2(0, -26), "+120 ANIME", Color(0.6, 1.0, 0.85))
	m.snd("level")
	m.save_game()


static func _close(m, id: String) -> void:
	var sites: Dictionary = m.persist.get(SITES, {})
	sites.erase(id)
	m.persist[SITES] = sites
	guards.erase(id)


static func reset_runtime() -> void:
	messenger = null
	messenger_beat = {}
	leaving = null
	guards.clear()


## gli incarichi degli abitanti che si possono accettare (riempiono le attese)
static func offered_quests(m) -> Array:
	return m.villagers.filter(func(v): return is_instance_valid(v) and v.qid != "" and m.quest_state(v.qid) == "new")


## si sta aspettando l'ora di un appuntamento?
static func waiting(m) -> bool:
	if not StoryClock.on(m):
		return false
	if Missions.stage(m).get("id", "") == "radura":
		return Missions.radura_waiting(m)
	return m.journey_step() == Missions.BARN_STAGE and Story.barn_status(m) == "" and StoryClock.now(m) < StoryClock.due_at(m, "fienile") - StoryClock.cfg("fienile", "contadino_prima_minuti") * 60.0


## mentre si aspetta, il gioco ricorda che gli abitanti hanno lavoro
static func quest_hint(m) -> String:
	var n := offered_quests(m).size()
	return "" if n == 0 else "  (%d INCARICHI DAGLI ABITANTI)" % n
