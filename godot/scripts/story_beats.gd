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
		if here == "luci" and str(b["tipo"]) == "traccia":
			continue      # le apre _traccia
		if here != "luci" and now < float(b["minuto"]) * 60.0:      # le tracce non aspettano l'orologio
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
		# il messaggero parte dal villaggio: se ci si allontana, torna indietro e arrivera' quando si e' di nuovo vicini
		if not near_village(m):
			_recall(m)
			return
		_run_messenger(m, dt)
		return
	if m.state != "play" or Story.barn_status(m) in ["approach", "march", "active", "final"]:
		return
	# prima del rapimento, e finche' l'apparecchio e' a terra, non arriva nessuno
	if not Story.village_free(m) and not (Story.is_done(m, W3DCine.FLAG) and Story.has_chrono(m)):
		return
	if _traccia(m):
		return
	var b := next_due(m)
	if b.is_empty():
		return
	if str(b["tipo"]) != "imboscata" and not near_village(m):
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


## le tre tracce sono obbligatorie e in fila: dopo l'Anziano, una alla volta (vedi Missions, "TRE LUCI")
const TRACCE := ["traccia1", "traccia2", "traccia3"]


static func _traccia(m) -> bool:
	if phase(m) != "luci" or not done(m, "anziano_luci") or StoryClock.busy(m):      # mai nel mezzo di uno scontro
		return false
	for id in TRACCE:
		if open_sites(m).has(id):
			return false
	for id in TRACCE:
		if done(m, id):
			continue
		var b := beat(id)
		var marks: Dictionary = m.persist.get(DONE, {})
		marks[id] = StoryClock.now(m)
		m.persist[DONE] = marks
		deliver(m, b)
		speak(m, str(b["chi"]), str(b["testo"]))
		return true
	return false


static func tracce_trovate(m) -> int:
	return TRACCE.filter(func(id): return done(m, id) and not open_sites(m).has(id)).size()


## chi porta una notizia lo fa solo se l'eroe e' dalle parti del villaggio
const VILLAGE_NEAR := 60.0
static func near_village(m) -> bool:
	return (m.player.position / 16.0).distance_to(Vector2(m.SEEDS[0])) < VILLAGE_NEAR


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
	Journal.note(m, who, text)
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
## le celle (a passo 2) dove si puo' mandare l'eroe con i cancelli ancora chiusi: 0 = non ci si arriva, 1 = si', 2 = si', ma la
## strada naturale passa da un cancello chiuso e resta solo un giro lungo che nessuno indica: la freccia porterebbe davanti
## al cancello e la partita sembrerebbe bloccata, quindi per le missioni vale come irraggiungibile.
## I fiumi si passano solo dai ponti. Calcolato una volta per stato dei cancelli, sul mondo intero.
static var _reach_key := ""
static var _reach := PackedByteArray()
const GIRO := 8      # passi (di 2 celle) in piu' rispetto alla strada coi cancelli aperti


static func _reachable(m) -> PackedByteArray:
	var key := str(m.world_seed)
	var shut: Array = []
	for gid in m.gate_cell.keys():
		var open: bool = bool(m.persist["opened"].has("gate:" + str(gid)))
		key += "%s%d" % [gid, int(open)]
		if not open:
			shut.append(m.gate_cell[gid])
	if key == _reach_key and not _reach.is_empty():
		return _reach
	for cy in ceili(float(Game.MH) / m.CH):      # il terreno nasce a blocchi mentre si cammina: un blocco non nato sembra un muro
		for cx in ceili(float(Game.MW) / m.CH):
			m.gen_chunk(cx, cy)
	var chiusi := passi(m.grid, m.SEEDS[0], muri(shut))
	var out := PackedByteArray()
	out.resize(chiusi.size())
	var aperti := chiusi if shut.is_empty() else passi(m.grid, m.SEEDS[0], {})
	for i in chiusi.size():
		if chiusi[i] > 0:
			out[i] = 1 if chiusi[i] - aperti[i] <= GIRO else 2
	_reach_key = key
	_reach = out
	return out


static func cancelli_chiusi(m) -> Array:
	var out: Array = []
	for gid in m.gate_cell.keys():
		if not m.persist["opened"].has("gate:" + str(gid)):
			out.append(m.gate_cell[gid])
	return out


## vero quando il mondo intero e' generato e il conto dal villaggio e' fatto
static func pronto(_m) -> bool:
	return not _reach.is_empty()


## le celle (a passo 2) sbarrate dai cancelli chiusi
static func muri(shut: Array) -> Dictionary:
	var closed := {}
	for g: Vector2i in shut:
		for dy in range(-3, 4):
			for dx in range(-1, 2):
				closed[Vector2i(g.x / 2 + dx, g.y / 2 + dy)] = true
	return closed


## da una cella (a passo 2) a quella accanto si passa: camminabile lei e quella di mezzo
static func contigue(grid: PackedByteArray, a: Vector2i, b: Vector2i) -> bool:
	return grid[b.y * 2 * Game.MW + b.x * 2] == 1 and grid[(a.y + b.y) * Game.MW + a.x + b.x] == 1


## quanti passi da una cella a tutte le altre (0 = non ci si arriva)
static func passi(grid: PackedByteArray, start: Vector2i, closed: Dictionary) -> PackedInt32Array:
	var w: int = Game.MW / 2
	var h: int = Game.MH / 2
	var muro := PackedByteArray()
	muro.resize(w * h)
	for c: Vector2i in closed:
		muro[c.y * w + c.x] = 1
	var out := PackedInt32Array()
	out.resize(w * h)
	var q := PackedInt32Array([(start.y / 2) * w + start.x / 2])
	out[q[0]] = 1
	var head := 0
	while head < q.size():
		var cur := q[head]
		head += 1
		var cx := cur % w
		var cy := cur / w
		var qui := cy * 2 * Game.MW + cx * 2
		for k in 4:
			var dx: int = [1, -1, 0, 0][k]
			var dy: int = [0, 0, 1, -1][k]
			if cx + dx < 0 or cy + dy < 0 or cx + dx >= w or cy + dy >= h:
				continue
			var ni := (cy + dy) * w + cx + dx
			# la cella e quella di mezzo devono essere camminabili (niente fiume a una cella di larghezza)
			if out[ni] > 0 or muro[ni] == 1 or grid[qui + (dy * Game.MW + dx) * 2] != 1 or grid[qui + dy * Game.MW + dx] != 1:
				continue
			out[ni] = out[cur] + 1
			q.append(ni)
	return out


static func _can_reach(m, c: Vector2i) -> bool:
	var r := _reachable(m)
	var w: int = Game.MW / 2
	return r[(c.y / 2) * w + c.x / 2] == 1


## dove si trova la meta: un luogo vero del mondo, nelle regioni raggiungibili
static func site_cell(m, kind: String) -> Vector2i:
	var village: Vector2i = m.SEEDS[0]
	if kind == "relitto":
		var f := Story.flags(m)
		var wreck: Vector2i = village + Vector2i(30, -18)
		if f.has("dev_x"):
			wreck = Vector2i(Vector2(float(f["dev_x"]), float(f["dev_y"])))
		return _reachable_near(m, m.free_near(wreck))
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
	# solo luoghi a cui si arriva a piedi dal villaggio senza passare da cancelli chiusi
	var walkable: Array = options.filter(func(c4: Vector2i) -> bool: return _can_reach(m, c4))
	if not walkable.is_empty():
		options = walkable
	if options.is_empty():
		return m.free_near(village + Vector2i(50, -40))
	# il paesano e' vicino, le tracce piu' lontane (a circa un minuto e mezzo di cammino)
	var want := 70.0 if kind == "paesano" else 130.0
	options.sort_custom(func(a, c3): return absf(Vector2(a - village).length() - want) < absf(Vector2(c3 - village).length() - want))
	return _reachable_near(m, m.free_near(options[0]))


## una meta deve sempre essere raggiungibile a piedi (le tre luci non possono stare oltre un cancello ancora chiuso):
## se la cella scelta non lo e', si prende la piu' vicina fra quelle raggiungibili dal villaggio
static func _reachable_near(m, c: Vector2i) -> Vector2i:
	if _can_reach(m, c):
		return c
	var r := _reachable(m)
	var w: int = Game.MW / 2
	var best: Vector2i = m.SEEDS[0]
	var best_d := INF
	for i in r.size():
		if r[i] != 1:
			continue
		var cc := Vector2i((i % w) * 2, (i / w) * 2)
		var d := Vector2(cc - c).length_squared()
		if d < best_d:
			best_d = d
			best = cc
	var spot: Vector2i = m.free_near(best)
	return spot if _can_reach(m, spot) else best


static func open_site(m, b: Dictionary, cell: Vector2i) -> void:
	var sites: Dictionary = m.persist.get(SITES, {})
	sites[b["id"]] = [cell.x, cell.y]
	m.persist[SITES] = sites


static func open_sites(m) -> Dictionary:
	return m.persist.get(SITES, {})


static func site_pos(m, id: String) -> Vector2:
	var c: Array = open_sites(m)[id]
	# partite salvate con una meta oltre un cancello chiuso: la si porta nel punto raggiungibile piu' vicino
	var here := Vector2i(int(c[0]), int(c[1]))
	if not _can_reach(m, here):
		here = _reachable_near(m, here)
		c = [here.x, here.y]
		open_sites(m)[id] = c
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
		if not alive.is_empty():
			_singolare(m, id, alive)
		if dist <= REACH and not alive.is_empty() and not arrived.has(id):
			# arrivati sul posto ma presidiato: si dice chiaro cosa manca
			arrived[id] = true
			m.shake(2.0)
			m.snd("level")
			m.say("SEI SUL SEGNO: UCCIDI TUTTI I NEMICI NELL'AREA PER COMPLETARE LA TRACCIA")
			m.msg_t = 8.0
		if dist <= REACH and alive.is_empty():
			complete(m, b)


## I CRONOSISMI (31 dicembre; il nome viene dal romanzo di Vonnegut, dove c'e' un altro Kilgore): dove le luci hanno toccato terra il tempo e' rotto. Finche' l'area e' presidiata, attorno
## al segno il tempo si ferma e riparte; al primo segno e al relitto, ogni tanto, passa anche il treno.
const SINGOLARI := {"traccia1": ["fermo_lotta", "treno", "fermo_lotta"], "traccia2": ["fermo_lotta"], "traccia3": ["fermo_lotta", "treno"],
	"a2_carro": ["fermo_lotta"], "a2_motore": ["treno", "fermo_lotta"], "a4_vetta": ["fermo_lotta"], "a4_relitto": ["fermo_lotta", "treno"]}      # e le mete presidiate degli atti dopo (campaign.gd)
const SINGOLARE_PRIMA := 3.5
const SINGOLARE_PAUSA := [9.0, 14.0]
static var singolari := {}      # id -> [secondi alla prossima, quante ne sono successe]


static func _singolare(m, id: String, alive: Array, dove := Vector2.INF) -> void:
	if not SINGOLARI.has(id) or not m.skin is W3DSkin or not (m.skin as W3DSkin).world_on or is_instance_valid(Sorprese.attuale) and Sorprese.attuale.tipo in Sorprese.SCONTRO:
		return
	if not alive.any(func(e): return e.awake and e.position.distance_to(m.player.position) < 220.0):      # comincia quando ci si scontra
		return
	var s: Array = singolari.get(id, [SINGOLARE_PRIMA, 0])
	singolari[id] = s
	s[0] = float(s[0]) - m.get_process_delta_time()
	if float(s[0]) > 0.0:
		return
	var tipi: Array = SINGOLARI[id]
	var quale: String = tipi[int(s[1]) % tipi.size()]
	var segno: Vector2 = dove if dove != Vector2.INF else site_pos(m, id) / 16.0      # l'onda parte dal segno a terra
	if not Sorprese.nello_scontro(m, quale, segno) and (quale == "fermo_lotta" or not Sorprese.nello_scontro(m, "fermo_lotta", segno)):      # dove il treno non passa si ferma il tempo
		s[0] = 3.0
		return
	s[0] = randf_range(SINGOLARE_PAUSA[0], SINGOLARE_PAUSA[1])
	s[1] = int(s[1]) + 1


## quanti nemici presidiano la meta dove l'eroe e' arrivato (-1 se non e' su nessun segno presidiato)
static func presidio(m) -> int:
	for id in arrived.keys():
		if not open_sites(m).has(id) or not guards.has(id):
			continue
		var alive: Array = (guards[id] as Array).filter(func(e): return is_instance_valid(e) and not e.dying and m.enemies.has(e))
		if not alive.is_empty():
			return alive.size()
	return -1


static func _spawn_guards(m, b: Dictionary, at: Vector2) -> Array:
	var out: Array = []
	var pc := Vector2i((at / 16.0).floor())
	var info: Dictionary = m.event_pool(pc)
	var pool: Array = info["pool"]
	var count := 3 if str(b["tipo"]) == "paesano" else 6
	var luci: bool = SINGOLARI.has(str(b["id"]))
	for i in count:
		var c: Vector2i = m.free_near(pc + Vector2i(Vector2.from_angle(TAU * i / count) * 6.0))
		var armed: bool = bool(b.get("armati", false))
		var e: Enemy = m.spawn_enemy("goblin" if armed else str(pool[randi() % pool.size()]), m.cell_pos(c), float(info["mult"]), i == 0, info["tint"])
		if luci and i % 3 != 2:      # quattro su sei hanno in mano cose del futuro, e non sempre sanno usarle
			e.arm_future()
		elif armed:
			e.arm_modern()
		out.append(e)
	return out


static func complete(m, b: Dictionary) -> void:
	# il segno a terra: un cerchio di luce con un fascio, per qualche secondo (lo disegna W3DStoryMarks)
	flash[str(b["id"])] = [open_sites(m).get(b["id"], [0, 0]), Time.get_ticks_msec() + 7000]
	m.shake(4.0)
	m.say("TRACCIA SEGUITA: " + ("PAESANO SALVATO" if str(b["tipo"]) == "paesano" else "OGGETTO RECUPERATO"))
	m.msg_t = 6.0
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
		if b.has("pagina"):      # accanto al segno c'e' anche un foglio: finisce nel diario
			Journal.note(m, "PAGINA DI DIARIO", str(b["pagina"]))
			m.say(str(b["pagina"]))
			m.msg_t = 9.0
	m.player.add_souls(120)
	m.popup(m.player.position + Vector2(0, -26), "+120 ISTANTI", Color(0.6, 1.0, 0.85))
	m.snd("level")
	m.save_game()


static func _close(m, id: String) -> void:
	var sites: Dictionary = m.persist.get(SITES, {})
	sites.erase(id)
	m.persist[SITES] = sites
	guards.erase(id)
	arrived.erase(id)
	singolari.erase(id)


static var arrived := {}      # mete dove l'eroe e' gia' arrivato (guardie ancora vive)
static var flash := {}        # id -> [cella, scadenza in ms]: il segno di luce dopo il completamento


static func reset_runtime() -> void:
	arrived.clear()
	flash.clear()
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
	return false


## mentre si aspetta, il gioco ricorda che gli abitanti hanno lavoro
static func quest_hint(m) -> String:
	var n := offered_quests(m).size()
	return "" if n == 0 else "  (%d INCARICHI DAGLI ABITANTI)" % n
