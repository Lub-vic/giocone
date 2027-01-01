class_name Campaign
extends RefCounted
## LE MISSIONI DOPO LA CAMPANA (Atti II-V). Una sola catena, descritta in data/atti.json: ogni tappa manda in un posto
## preciso, quasi sempre in un bioma nuovo. Comincia quando la tabella di missions.gd e' finita. Si salva in persist:
## "atto" (indice della tappa), "atto_siti" (id -> cella del luogo scelto), "rampino".
## Livelli, luoghi e custodi restano obbligatori: chi li ha gia' fatti trova la tappa chiusa quando ci arriva.

const PATH := "res://data/atti.json"
const STEP := "atto"
const SITES := "atto_siti"
const GRAPPLE := "rampino"
const PHASE_SHOWN := "fase2_vista"   # il titolo della fase 2 e' gia' comparso
const NEAR := 26.0           # celle: avvicinandosi a una meta compaiono le guardie
const REACH := 4.0           # celle: la meta e' raggiunta
const REARM := 9.0           # dopo essere usciti da un mezzo bisogna allontanarsi, poi si puo' risalire
const DEFEND_NEAR := 28.0    # celle dal villaggio entro cui arrivano le ondate
const WAKE_NEAR := 12.0      # con l'arma forzata si comincia in paese: li' si pianta il bastone
const WAKE_FOES := 4         # i primi morti, quelli che si rialzano
const WAKE_FALLS := 3        # quante volte li si vede rialzarsi prima del grido dell'Anziano...
const WAKE_LIMIT := 20.0     # ...o dopo quanti secondi comunque
const NEXT_WAVE := 8         # l'ondata dopo parte quando ne restano cosi' pochi: l'orda non si interrompe
const STUCK_AFTER := 3.5     # secondi senza avvicinarsi: e' incastrato, riemerge dalla terra vicino all'eroe
const STAFF_GRAB := 1.8      # celle: da quanto vicino si riprende il bastone
const DEFENCE := "difesa_vespra"   # persist: {"id", "fase": "orda"|"spenta", "bastone": [x, y]}
const DEFEND_LEASH := 24.0   # i nemici piu' lontani di cosi' dall'eroe il gioco li toglie: si rimettono

static var steps: Array = []
static var settings: Dictionary = {}  # il resto di atti.json (es. "sogni")
static var foes: Array = []          # nemici della tappa in corso, vivi (solo in memoria)
static var foes_left: Array = []     # tipi ancora da abbattere che al momento non sono in campo
static var foes_for := ""            # tappa a cui appartengono
static var wave := 0
static var armed := true             # il mezzo puo' partire
static var grappling := false
static var wake_t := 0.0             # secondi passati coi primi morti
static var falls := 0                # quante volte si sono rialzati
static var staff: Node3D             # l'arma piantata a terra


static func list() -> Array:
	if steps.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text()) if f != null else null
		if parsed is Dictionary:
			steps = parsed.get("tappe", [])
			settings = parsed
		else:
			push_error("Missioni illeggibili: " + PATH)
	return steps


static func config(section: String, key: String, fallback: Variant) -> Variant:
	list()
	return (settings.get(section, {}) as Dictionary).get(key, fallback)


## finche' non si e' all'ultima tappa la Cripta del Signore non si apre: la trasmissione va vista fino in fondo
static func crypt_sealed(m) -> bool:
	return on(m) and index(m) < list().find(find("a5_signore"))


static func index(m) -> int:
	var i := int(m.persist.get(STEP, 0))
	while i < list().size() and bool(list()[i].get("salta", false)):      # missioni tolte dalla storia
		i += 1
	return i


## le missioni degli atti sono in corso?
static func on(m) -> bool:
	return not m.run_mode and m.persist["bosses"].has("boss_jailer") and m.journey_step() >= m.JOURNEY_N and index(m) < list().size()


## la tappa che viene dopo la i-esima, senza quelle tolte dalla storia
static func after(i: int) -> int:
	var j := i + 1
	while j < list().size() and bool(list()[j].get("salta", false)):
		j += 1
	return j


static func step(m) -> Dictionary:
	return list()[index(m)] if on(m) else {}


static func find(id: String) -> Dictionary:
	for s: Dictionary in list():
		if str(s["id"]) == id:
			return s
	return {}


static func has_grapple(m) -> bool:
	return bool(m.persist.get(GRAPPLE, false))


static func reset_runtime() -> void:
	foes.clear()
	foes_left.clear()
	foes_for = ""
	wave = 0
	armed = true
	grappling = false
	BufereCine._attesa_da = 0
	wake_t = 0.0
	falls = 0
	_clear_staff()
	Cargo.clear(null)


# ------------------------------------------------------------------ luoghi
## la cella di una tappa: scelta la prima volta fra i luoghi veri del mondo e poi salvata
static func site_cell(m, s: Dictionary) -> Vector2i:
	if s.has("luogo_di"):
		return site_cell(m, find(str(s["luogo_di"])))
	var id := str(s["id"])
	var sites: Dictionary = m.persist.get(SITES, {})
	if sites.has(id):
		return Vector2i(int(sites[id][0]), int(sites[id][1]))
	if m.area != "world":
		return Vector2i(-1, -1)
	var spec: Dictionary = s.get("luogo", {})
	var cell := Vector2i(-1, -1)
	if spec.has("relitto"):
		cell = StoryBeats.site_cell(m, "relitto")
	elif spec.has("campanile"):
		cell = m.torre_cell()      # il campanile alto e fisso nel mondo, a ovest della cattedrale
	elif spec.has("rito"):
		cell = m.rito_cell()      # il luogo del rito e' fisso nel mondo (collina con la scalinata)
	elif spec.has("lontano_dal_rito"):
		cell = _place_far(m, int(spec["bioma"]), m.rito_cell(), float(spec["lontano_dal_rito"]))
	elif spec.has("lontano_da"):
		cell = _place_far(m, int(spec["bioma"]), site_cell(m, find(str(spec["lontano_da"]))), float(spec.get("distanza", 45.0)))
	elif spec.has("porta"):
		var off: Array = spec.get("spostamento", [0, 0])
		cell = m.free_near((m.ENTR[str(spec["porta"])] as Vector2i) + Vector2i(int(off[0]), int(off[1])))
	else:
		cell = _place_in_biome(m, int(spec["bioma"]), float(spec.get("distanza", 60.0)), sites)
	sites[id] = [cell.x, cell.y]
	m.persist[SITES] = sites
	return cell


## un luogo del bioma a circa "want" celle dal suo centro, mai quello di un'altra tappa
static func _place_in_biome(m, bio: int, want: float, used: Dictionary) -> Vector2i:
	var centre: Vector2i = m.SEEDS[bio]
	var options: Array = []
	for po: Dictionary in m.pois:
		var c: Vector2i = po["cell"]
		if m.biome_at(c.x, c.y) != bio or m.reach[m.idx(c)] != 1:
			continue
		if used.values().any(func(u): return Vector2(c - Vector2i(int(u[0]), int(u[1]))).length() < 14.0):
			continue
		options.append(c)
	options.sort_custom(func(a, b): return absf(Vector2(a - centre).length() - want) < absf(Vector2(b - centre).length() - want))
	if not options.is_empty():
		return m.free_near(options[0])
	for ring in 12:
		for k in 24:
			var q: Vector2i = centre + Vector2i((Vector2.from_angle(TAU * k / 24.0) * (want + ring * 4.0)).round())
			if m.inb(q) and m.biome_at(q.x, q.y) == bio and m.reach[m.idx(q)] == 1:
				return m.free_near(q)
	return m.free_near(centre)


## un luogo del bioma a circa "want" celle da un altro (il luogo del rito, lontano dal carro)
static func _place_far(m, bio: int, from: Vector2i, want: float) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_d := 1.0e9
	for po: Dictionary in m.pois:
		var c: Vector2i = po["cell"]
		if m.biome_at(c.x, c.y) != bio or m.reach[m.idx(c)] != 1:
			continue
		var d := Vector2(c - from).length()
		if d < want * 0.8:
			continue
		if absf(d - want) < best_d:
			best_d = absf(d - want)
			best = c
	if best.x >= 0 and best_d <= 22.0:
		return m.free_near(best)
	for ring in 12:
		for k in 24:
			var q: Vector2i = from + Vector2i((Vector2.from_angle(TAU * k / 24.0) * (want + ring * 3.0)).round())
			if m.inb(q) and m.biome_at(q.x, q.y) == bio and m.reach[m.idx(q)] == 1:
				return m.free_near(q)
	return m.free_near(from + Vector2i(int(want), 0))


## la tappa a due fasi (chiave "rito"): prima si trova il carro (meta), poi la freccia porta al luogo del rito, lontano
static func eff(m, s: Dictionary) -> Dictionary:
	if s.is_empty() or not s.has("rito"):
		return s
	var r: Dictionary = s["rito"]
	var e := s.duplicate()
	e["orig"] = str(s["id"])
	if bool(m.persist.get("rito_" + str(s["id"]), false)):
		e["id"] = str(s["id"]) + "_rito"
		e["luogo"] = {"bioma": int((s["luogo"] as Dictionary)["bioma"]), "rito": true}
		e["guardie"] = int(r.get("guardie", 3))
		e["txt"] = str(r["txt"])
		e["segno"] = "reperto"
	else:
		e["tipo"] = "meta"
		e["fase"] = "carro"
	return e


## trovato il carro: non parte il rito, si apre la strada verso il luogo dove si leggono le parole
static func _found(m, s: Dictionary) -> void:
	m.persist["rito_" + str(s["id"])] = true
	reset_runtime()
	m.snd("level")
	StoryBeats.speak(m, "KILGORE", str((s["rito"] as Dictionary)["trovato"]))
	m.save_game()


static func site_pos(m, s: Dictionary) -> Variant:
	var c := site_cell(m, s)
	return m.cell_pos(c) if c.x >= 0 else null


## quanti luoghi del bioma sono gia' stati scoperti: [fatti, richiesti]
static func explored(m, bio: int, need: int) -> Vector2i:
	var seen: Array = Missions._seen_pois(m)
	var done := 0
	var total := 0
	for po: Dictionary in m.pois:
		var c: Vector2i = po["cell"]
		if m.biome_at(c.x, c.y) != bio:
			continue
		total += 1
		if seen.has(int(po["id"])) or seen.has(float(po["id"])):
			done += 1
	var want := mini(need, total) if m.area == "world" and total > 0 else need
	return Vector2i(mini(done, want), want)


static func missing_bosses(m, s: Dictionary) -> Array:
	var out: Array = []
	var names: Array = s["custodi"]
	for i in names.size():
		if not m.persist["bosses"].has(str(names[i])):
			out.append(i)
	return out


## bersaglio della freccia in pixel di gioco
static func target(m) -> Variant:
	var s := eff(m, step(m))
	if s.is_empty() or m.area != "world":
		return null
	match str(s["tipo"]):
		"parla":
			for p in m.props:
				if p.kind == "elder":
					return p.position
			return m.cell_pos(m.SEEDS[0] + Vector2i(-3, -1))
		"esplora":
			var bio := int(s["bioma"])
			var seen: Array = Missions._seen_pois(m)
			var places: Array = []
			for po: Dictionary in m.pois:
				var c: Vector2i = po["cell"]
				if m.biome_at(c.x, c.y) == bio and not seen.has(int(po["id"])) and not seen.has(float(po["id"])):
					places.append(m.cell_pos(c))
			return Missions._nearest(m, places)
		"livello", "sogno":
			var fires: Array = []
			for p in m.props:
				if p.kind == "bonfire":
					fires.append(p.position)
			return Missions._nearest(m, fires)
		"meta", "rituale", "guida", "volo", "scalata":
			return site_pos(m, s)
		"difendi":
			return staff_pos(m) if defence_phase(m, s) == "spenta" else m.cell_pos(m.SEEDS[0])
		"carico":
			return Cargo.target(m, s)
		"attraversa":
			var gid := str(s["cancello"])
			if m.gate_cell.has(gid) and m.player.position.x < m.cell_pos(m.gate_cell[gid]).x:
				return m.cell_pos((m.gate_cell[gid] as Vector2i) + Vector2i(-2, 0))
			return m.cell_pos(m.SEEDS[int(s["bioma"])])
		"scorrimento":
			var start := side_start(m, s)
			return m.cell_pos(start) if start.x >= 0 else null
		"visore", "furtivo":
			return SealOne.target(m, s)
		"custode":
			var doors: Array = []
			for i: int in missing_bosses(m, s):
				var door := str(s["porte"][i])
				if m.ENTR.has(door):
					doors.append(m.cell_pos(m.ENTR[door]))
			return Missions._nearest(m, doors)
	return null


static func side_start(m, s := {}) -> Vector2i:
	var cells: Array = SideRoad.route_cells(m, s)
	if cells.size() <= int(SideRoad.FIRST_CELL):
		return Vector2i(-1, -1)
	return cells[int(SideRoad.FIRST_CELL)]


static func text(m) -> String:
	var s := eff(m, step(m))
	if s.is_empty():
		return ""
	var t := str(s["txt"])
	match str(s["tipo"]):
		"carico":
			t = Cargo.text(m, s)
		"visore", "furtivo":
			t = SealOne.text(m, s)
		"livello":
			t = t % int(s["n"])
		"esplora":
			var p := explored(m, int(s["bioma"]), int(s["n"]))
			t += " (%d/%d LUOGHI)" % [p.x, p.y]
		"custode":
			var all: int = (s["custodi"] as Array).size()
			if all > 1:
				t += " (%d/%d)" % [all - missing_bosses(m, s).size(), all]
		"difendi":
			if defence_phase(m, s) == "spenta":
				t = "RIPRENDI IL TUO BASTONE E PREMI INTERAGISCI"
			elif foes_for == str(s["id"]) and wave > 0:
				t += " (ONDATA %d/%d)" % [wave, (s["ondate"] as Array).size()]
	var tg: Variant = target(m)
	if tg != null:
		t += " (%s, %d M)" % [m.dir_hint(tg), int((tg as Vector2).distance_to(m.player.position) / 16.0)]
	return t


# ------------------------------------------------------------------ avanzamento
## sotto assedio il paese si chiude in casa
static func sheltering(m) -> bool:
	return str(step(m).get("tipo", "")) == "difendi"


## l'Anziano e i personaggi del paese rientrano; i paesani lo fanno da soli (villager.gd)
static func _shelter(m) -> void:
	if m.area != "world":
		return
	var hide := sheltering(m)
	for p in m.props:
		if not (p.kind == "elder" or p.kind == "npc"):
			continue
		if hide and p.visible and p.position.distance_to(m.cell_pos(m.SEEDS[0])) < DEFEND_NEAR * 16.0:
			p.visible = false
			p.set_meta("rintanato", true)
		elif not hide and p.has_meta("rintanato"):
			p.visible = true
			p.remove_meta("rintanato")


## l'arma che la tappa mette in mano: dalla motosega fino a quando Kilgore non si riprende il bastone
static func _arm(m) -> void:
	if m.player == null:
		return
	var s := step(m) if on(m) else {}
	var forced := str(s.get("arma_forzata", ""))
	var phase := defence_phase(m, s) if forced != "" else ""
	var fam := forced if phase == "orda" or phase == "spenta" else ""
	if fam != str(m.player.forced_w.get("f", "")):
		m.player.force_weapon(fam)
	m.player.disarmed = phase == "spenta"      # la motosega e' a terra, il bastone ancora piantato
	_place_staff(m, phase)


static func update(m, _dt: float) -> void:
	_arm(m)
	_shelter(m)
	if not on(m) or m.area != "world" or m.side_scroll_active or m.ufo != null or grappling:
		return
	Missions._note_places(m)
	if m.state != "play":
		return
	if not m.persist.has(PHASE_SHOWN):      # finite le prime tre missioni: comincia la fase 2, col suo titolo
		m.persist[PHASE_SHOWN] = true
		m.save_game()
		if m.loading_enabled():
			m.show_phase(1)
			return
	var s := step(m)
	if BufereCine.forse(m, str(s.get("id", ""))) or SvoltaCine.forse(m, str(s.get("id", ""))):
		return
	match str(s["tipo"]):
		"esplora":
			var p := explored(m, int(s["bioma"]), int(s["n"]))
			if p.x >= p.y and not BufereCine.dovuta(m, str(s.get("id", ""))):
				complete(m)
		"livello":
			if m.player.lv >= int(s["n"]):
				complete(m)
		"meta", "rituale":
			_meta(m, s)
		"carico":
			Cargo.update(m, s, _dt)
		"sogno":
			if W3DDream.seen(m) >= W3DDream.MESSAGES:
				complete(m)
		"difendi":
			_defend(m, s, _dt)
		"attraversa":
			if crossed(m, s):
				complete(m)
		"custode":
			if missing_bosses(m, s).is_empty():
				complete(m)
		"guida", "volo", "scorrimento", "scalata":
			_vehicle(m, s)


## si e' davvero passati dall'altra parte: il bioma comincia gia' prima del ponte, quindi non basta
static func crossed(m, s: Dictionary) -> bool:
	var pc := Vector2i((m.player.position / 16.0).floor())
	if m.biome_at(pc.x, pc.y) != int(s["bioma"]):
		return false
	var gid := str(s["cancello"])
	if not m.gate_cell.has(gid):
		return true
	var gate: Vector2i = m.gate_cell[gid]
	# oltre il cancello, accanto a lui; oppure ben dentro la terra a est (per chi arriva da un'altra via)
	return (pc.x >= gate.x + 2 and Vector2(pc - gate).length() < 30.0) or pc.x >= gate.x + 30


## chiude la tappa in corso: premio, dono e, se c'e', le parole di chi parla
static func complete(m) -> void:
	var s := step(m)
	if s.is_empty():
		return
	m.persist[STEP] = index(m) + 1
	m.persist.erase(Cargo.KEY)
	m.persist.erase(DEFENCE)
	reset_runtime()
	armed = false
	var souls := int(s.get("anime", 0))
	if souls > 0:
		m.player.add_souls(souls)
		m.popup(m.player.position + Vector2(0, -22), "+%d ISTANTI" % souls, Color(0.6, 1.0, 0.85))
	for i in int(s.get("reliquie", 0)):
		m.drop_relic(m.player.position + Vector2(randf_range(-8, 8), 14))
	if int(s.get("arma", 0)) > 0:
		m.drop_loot(m.player.position + Vector2(10, 14), Rpg.make_weapon(int(s["arma"])))
	if str(s.get("dono", "")) == "riavvolgimento":
		m.persist[Rewind.KEY] = true
		Rewind.charge = 1.0
		m.popup(m.player.position + Vector2(0, -34), "L'APPARECCHIO SA RIAVVOLGERE IL TEMPO", Color(0.55, 0.85, 1.0))
	if s.has("poi") and str(s["poi"]) == "rampino":
		m.persist[RampinoStoria.DOVUTO] = true      # parte appena finite le parole (rampino_storia.gd)
	if str(s.get("dono", "")) == "pietra":
		m.persist["pelle_di_pietra"] = true
		m.popup(m.player.position + Vector2(0, -34), "PELLE DI PIETRA", Color(0.8, 0.82, 0.86))
	if str(s.get("sigillo", "")) != "" and not m.persist["bosses"].has(str(s["sigillo"])):
		m.persist["bosses"][str(s["sigillo"])] = true
		m.guardians += 1
		m.say("CUSTODE SCONFITTO  %d / 3" % m.guardians)
	if str(s.get("dono", "")) == "rampino":
		m.persist[GRAPPLE] = true
		m.popup(m.player.position + Vector2(0, -34), "HAI OTTENUTO IL RAMPINO", Color(0.75, 0.9, 1.0))
	if s.has("scossa"):
		m.shake(float(s["scossa"]))
		m.snd("roar")
	else:
		m.snd("level")
	m.burst(m.player.position, Color(1.0, 0.85, 0.4), 24, 60.0, 0.6)
	var next := step(m)
	if next.has("atto"):
		m.say(str(next["atto"]))
	if str(s.get("testo", "")) != "":
		if str(s["chi"]) == "L'ANZIANO" and str(s["tipo"]) != "parla":
			_elder_comes(m)      # se parla da lontano (o e' ancora rintanato) arriva accanto a chi gioca: la sua figura si vede
		StoryBeats.speak(m, str(s["chi"]), str(s["testo"]))
	PlayLog.note(m, "tappa_chiusa", str(s["id"]))
	m.save_game()


## l'eroe ha parlato con l'anziano
static func talk_elder(m) -> bool:
	if str(step(m).get("tipo", "")) != "parla":
		return false
	complete(m)
	return true


# ------------------------------------------------------------------ nemici della tappa
static func on_enemy_died(e) -> void:
	foes.erase(e)


static func _spawn(m, kind: String, at: Vector2, around: float, k: int, of: int, mult: float, elite: bool) -> void:
	var pc := Vector2i((at / 16.0).floor())
	var info: Dictionary = m.event_pool(pc)
	var c: Vector2i = m.free_near(pc + Vector2i((Vector2.from_angle(TAU * k / maxi(1, of)) * around).round()))
	var e: Enemy = m.spawn_enemy(kind, m.cell_pos(c), mult, elite, info["tint"])
	e.set_meta("tappa", true)
	if StoryBeats.SINGOLARI.has(foes_for) and k % 3 != 2:      # armi del futuro, come alle tracce
		e.arm_future()
	foes.append(e)


## chi il gioco ha tolto senza che fosse abbattuto (troppo lontano, riposo) torna in lista
static func _collect_lost(m) -> void:
	for i in range(foes.size() - 1, -1, -1):
		var e = foes[i]
		if not is_instance_valid(e):
			foes.remove_at(i)
		elif not m.enemies.has(e) and not e.dying:
			foes_left.append(e.kind)
			foes.remove_at(i)


static var _hint_t := 0


static func _meta(m, s: Dictionary) -> void:
	var s0 := s
	s = eff(m, s)
	var pos: Variant = site_pos(m, s)
	if pos == null:
		return
	var at: Vector2 = pos
	var dist: float = m.player.position.distance_to(at) / 16.0
	if dist > NEAR:
		return
	var id := str(s["id"])
	if foes_for != id:
		if _clear_spot(m, s):
			pos = site_pos(m, s)
			at = pos
		reset_runtime()
		foes_for = id
		var info: Dictionary = m.event_pool(Vector2i((at / 16.0).floor()))
		var pool: Array = info["pool"]
		for i in int(s.get("guardie", 4)):
			foes_left.append(str(pool[(hash(id) + i * 7) % pool.size()]))
		wave = 1
	_collect_lost(m)
	if not foes_left.is_empty():
		var info2: Dictionary = m.event_pool(Vector2i((at / 16.0).floor()))
		var n := foes_left.size()
		for i in n:
			_spawn(m, foes_left[i], at, 6.0, i, n, float(info2["mult"]), i == 0)
		foes_left.clear()
		return
	StoryBeats._singolare(m, id, foes, at / 16.0)      # attorno alle mete il tempo e' rotto, come sulle tracce
	var reach := REACH      # il carro ferma l'eroe a qualche passo: la tappa del carro si chiude anche da li'; il rito parte solo vicino all'altare
	if str(s.get("fase", "")) == "carro":
		reach += 3.0
	elif str(s["tipo"]) == "rituale":
		reach -= 0.5
	if dist <= reach and not foes.is_empty() and Time.get_ticks_msec() > _hint_t:      # senza un cenno sembra che non succeda niente
		_hint_t = Time.get_ticks_msec() + 9000
		m.say("PRIMA ABBATTI LE GUARDIE")
	if dist <= reach and foes.is_empty():
		if str(s.get("fase", "")) == "carro":
			_found(m, s0)
		elif str(s["tipo"]) == "rituale":
			_ritual(m, str(s0["id"]))
		elif str(s["tipo"]) == "carico":
			Cargo.pick_up(m)      # le fonderie sono libere: il cuore va sulle spalle
		else:
			complete(m)


## la tappa del rituale si chiude dopo la scena con le parole; se qui non si puo' mostrare, si chiude e basta
static func _ritual(m, id: String) -> void:
	var sk := m.skin as W3DSkin
	if sk != null and sk.cine != null and sk.cine.active:
		return      # una scena e' gia' in corso (di solito proprio il rituale): si aspetta
	var done := func():
		if str(step(m).get("id", "")) == id:
			complete(m)
	if not W3DRitual.start(m, done):
		complete(m)


## il terreno 3D si conosce solo da vicino: allora la meta si sposta nel punto sgombro piu' vicino (una volta sola)
static func _clear_spot(m, s: Dictionary) -> bool:
	if s.has("luogo_di") or not m.skin is W3DSkin or ((s.get("luogo", {}) as Dictionary).has("rito") or (s.get("luogo", {}) as Dictionary).has("campanile")):
		return false
	var key := str(s["id"]) + ":sgombro"
	var sites: Dictionary = m.persist.get(SITES, {})
	if sites.has(key):
		return false
	var sk: W3DSkin = m.skin
	var from := site_cell(m, s)
	for ring in 9:
		for k in (1 if ring == 0 else 16):
			var q: Vector2i = from + Vector2i((Vector2.from_angle(TAU * k / 16.0) * float(ring)).round())
			if not m.inb(q) or not m.is_floor(q) or m.block.has(q) or m.reach[m.idx(q)] != 1:
				continue
			if not sk.world_free(m.cell_pos(q), 36.0):
				continue
			sites = m.persist.get(SITES, {})
			sites[str(s["id"])] = [q.x, q.y]
			sites[key] = [q.x, q.y]
			m.persist[SITES] = sites
			return q != from
	return false


# ------------------------------------------------------------------ la difesa di Vespra
## "" i morti non si sono ancora rivelati, "orda" si combatte con la motosega, "spenta" resta da riprendere il bastone
static func defence_phase(m, s: Dictionary) -> String:
	var d: Dictionary = m.persist.get(DEFENCE, {})
	return str(d.get("fase", "")) if str(d.get("id", "")) == str(s.get("id", "-")) else ""


## si e' abbastanza vicini al bastone da riprenderlo?
static func at_staff(m) -> bool:
	return m.area == "world" and on(m) and defence_phase(m, step(m)) == "spenta" and m.player.position.distance_to(staff_pos(m)) <= STAFF_GRAB * 16.0


static func staff_pos(m) -> Vector2:
	var p: Array = (m.persist.get(DEFENCE, {}) as Dictionary).get("bastone", [0, 0])
	return Vector2(float(p[0]), float(p[1]))


static func _defend(m, s: Dictionary, dt: float) -> void:
	var phase := defence_phase(m, s)
	if phase == "spenta":
		_take_back(m)
		return
	var forced := str(s.get("arma_forzata", ""))
	var near := WAKE_NEAR if forced != "" and phase == "" else DEFEND_NEAR
	var id := str(s["id"])
	if m.player.position.distance_to(m.cell_pos(m.SEEDS[0])) > (near if foes_for != id else DEFEND_NEAR) * 16.0:
		return
	if foes_for != id:
		reset_runtime()
		foes_for = id
	_collect_lost(m)
	# chi resta troppo indietro viene riportato nella mischia
	for e in foes:
		if is_instance_valid(e) and not e.dying and e.position.distance_to(m.player.position) > DEFEND_LEASH * 16.0:
			e.position = m.cell_pos(m.free_near(Vector2i((m.player.position / 16.0).floor()) + Vector2i((Vector2.from_angle(randf() * TAU) * 11.0).round())))
	if forced != "" and phase == "":
		_wake(m, s, dt)
		return
	if forced != "":
		_unstick(m, dt)
	var waves: Array = s["ondate"]
	var low := NEXT_WAVE if forced != "" and wave < waves.size() else 0
	if foes.size() + foes_left.size() <= low:
		if wave >= waves.size():
			if forced == "":
				complete(m)
			else:
				_run_dry(m)
			return
		var fresh: Array = []
		for group: Array in waves[wave]:
			for i in int(group[1]):
				fresh.append(str(group[0]))
		fresh.shuffle()
		foes_left = fresh + foes_left      # si pesca dal fondo: prima chi restava dell'ondata di prima
		wave += 1
		m.snd("roar")
		m.shake(3.0)
	# l'orda entra poco per volta: mai piu' di "insieme" in campo
	var most := int(s.get("insieme", 99))
	while not foes_left.is_empty() and foes.size() < most:
		var kind: String = foes_left.pop_back()
		_spawn(m, kind, m.player.position, randf_range(9.0, 13.0), randi() % 24, 24, float(s.get("forza", 1.0)), false)
		var e := foes.back() as Enemy
		rouse(e)
		if e.armed and e.kind != "skel_archer":      # l'orda e' di corpo a corpo: niente armi moderne, i tiratori sono solo gli arcieri previsti
			e.armed = false
		if forced != "":
			_fragile(m, e, s)


## prima della motosega: i morti cadono sotto il bastone e si rialzano, perche' li ha svegliati la magia di Kilgore
static func _wake(m, s: Dictionary, dt: float) -> void:
	if wave == 0:
		wave = 1
		wake_t = 0.0
		falls = 0
		for i in WAKE_FOES:
			_spawn(m, "zombie" if i % 2 == 0 else "skeleton", m.player.position, randf_range(5.0, 7.0), i, WAKE_FOES, float(s.get("forza", 1.0)), false)
			var e := foes.back() as Enemy
			rouse(e)
			e.set_meta("rialza", true)
		m.snd("roar")
		m.shake(3.0)
		return
	wake_t += dt
	if falls < WAKE_FALLS and wake_t < WAKE_LIMIT:
		return
	_take_chainsaw(m, s)


## i nemici vanno dritti sull'eroe e non sanno girare intorno alle case: chi non si avvicina piu' riemerge accanto a lui
static func _unstick(m, dt: float) -> void:
	for e in foes:
		if not is_instance_valid(e) or e.dying:
			continue
		var d: float = e.position.distance_to(m.player.position)
		if d < 40.0 or d < float(e.get_meta("meglio", INF)) - 6.0 or e.stun > 0.0:
			e.set_meta("meglio", d)
			e.set_meta("fermo", 0.0)
			continue
		var still := float(e.get_meta("fermo", 0.0)) + dt
		e.set_meta("fermo", still)
		if still < STUCK_AFTER or (e.kind == "skel_archer" and foes.size() + foes_left.size() > NEXT_WAVE):
			continue
		var c: Vector2i = m.free_near(Vector2i((m.player.position / 16.0 + Vector2.from_angle(randf() * TAU) * randf_range(3.5, 5.5)).floor()))
		e.position = m.cell_pos(c)
		e.stun = 0.5
		e.set_meta("meglio", INF)
		e.set_meta("fermo", 0.0)
		m.burst(e.position, Color(0.4, 0.3, 0.22), 16, 45.0, 0.5)


## un nemico appena creato dorme col movimento spento: svegliarlo vuole tutte e due le cose
static func rouse(e: Enemy) -> void:
	e.awake = true
	e.set_process(true)
	e.set_meta("caccia", true)      # non si riaddormenta se resta indietro


## un morto di quelli che non si possono ancora uccidere e' caduto: si rimette in piedi
static func rise_again(m, e: Enemy) -> void:
	falls += 1
	e.hp = e.max_hp
	e.stun = 1.3
	e.tel = 0.0
	e.lunge = 0.0
	m.popup(e.position + Vector2(0, -24), "SI RIALZA", Color(0.75, 0.6, 1.0))
	m.burst(e.position, Color(0.6, 0.35, 0.9), 14, 40.0, 0.6)


static func _take_chainsaw(m, s: Dictionary) -> void:
	var at: Vector2 = m.player.position
	m.persist[DEFENCE] = {"id": str(s["id"]), "fase": "orda", "bastone": [at.x, at.y]}
	for e in foes:
		if is_instance_valid(e) and not e.dying:
			e.remove_meta("rialza")
			_fragile(m, e, s)
	wave = 0      # adesso cominciano le ondate vere
	_arm(m)
	m.snd("roar")
	m.shake(6.0)
	m.burst(at, Color(1.0, 0.65, 0.2), 30, 80.0, 0.6)
	m.say("IL CRONOTONE SPUTA UNA MOTOSEGA. IL BASTONE RESTA PIANTATO A TERRA")
	StoryBeats.speak(m, "L'ANZIANO", "LA TUA MAGIA LI HA ALZATI: NON SARA' LEI A STENDERLI. FALLI A PEZZI!")
	m.save_game()


## finita l'ultima ondata la motosega muore: il resto si fa con le proprie mani
static func _run_dry(m) -> void:
	m.persist[DEFENCE]["fase"] = "spenta"
	_arm(m)
	m.snd("slam")
	m.burst(m.player.position, Color(0.35, 0.33, 0.3), 26, 30.0, 0.9)
	m.say("LA MOTOSEGA TOSSISCE E SI SPEGNE. VAI A RIPRENDERTI IL BASTONE")
	m.save_game()


static func _take_back(m) -> void:
	if at_staff(m) and Input.is_action_just_pressed("interact"):
		take_staff(m)


static func take_staff(m) -> void:
	m.burst(staff_pos(m), Color(0.6, 0.85, 1.0), 20, 45.0, 0.6)
	complete(m)
	_arm(m)


static func _clear_staff() -> void:
	if staff != null and is_instance_valid(staff):
		staff.queue_free()
	staff = null


## l'arma vera di Kilgore (presa dalla sua figura) conficcata dove ha impugnato la motosega
static func _place_staff(m, phase: String) -> void:
	var shown: bool = (phase == "orda" or phase == "spenta") and m.area == "world" and m.ufo == null and not m.side_scroll_active \
			and m.skin is W3DSkin and (m.skin as W3DSkin).world_on
	if not shown:
		if staff != null and is_instance_valid(staff):
			staff.visible = false
		return
	var sk: W3DSkin = m.skin
	if staff == null or not is_instance_valid(staff):
		staff = _build_staff(m, sk)
	if staff == null:
		return
	var mat0 := staff.get_meta("mat") as ShaderMaterial
	for key0: String in ["curve", "fade_a", "fade_b", "boost", "sat_k", "patt"]:
		var value: Variant = sk.mat_prop.get_shader_parameter(key0)
		if value != null:
			mat0.set_shader_parameter(key0, value)
	var at := staff_pos(m) / 16.0
	staff.visible = true
	staff.position = Vector3(at.x, sk.elev_at(at.x, at.y), at.y)
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)
	(staff.get_meta("ring") as Node3D).scale = Vector3(0.9 + 0.16 * beat, 0.25, 0.9 + 0.16 * beat)
	(staff.get_node("Luce") as OmniLight3D).light_energy = 1.8 + 1.6 * beat
	if Engine.get_process_frames() % 24 == 0:
		m.burst(staff_pos(m), Color(0.55, 0.8, 1.0), 3, 14.0, 0.9)


static func _build_staff(m, sk: W3DSkin) -> Node3D:
	var path := "res://scenes/personaggi/%s.tscn" % str(Disegni.CLASSI.get(str(m.player.cls), "eroe"))
	if not ResourceLoader.exists(path):
		return null
	var figure := (load(path) as PackedScene).instantiate() as Node3D
	var held: Variant = m.player.wslots[m.player.wcur]
	var fam: String = str(held["f"]) if held != null else str(Rpg.CLASSES[m.player.cls]["weapon"])
	var part := figure.find_child("Arma_" + Disegni.arma_di(fam), true, false) as Node3D
	if part == null:
		figure.free()
		return null
	var weapon := part.duplicate() as Node3D
	figure.free()
	weapon.visible = true
	weapon.transform = Transform3D.IDENTITY
	var root := Node3D.new()
	root.name = "BastonePiantato"
	sk.vp.add_child(root)
	var tilt := Node3D.new()
	tilt.rotation = Vector3(-0.2, 0.0, 0.55)      # di sbieco: dall'alto si legge tutta l'asta
	tilt.scale = Vector3.ONE * 3.0
	root.add_child(tilt)
	tilt.add_child(weapon)
	var mat0 := sk.mat_prop.duplicate() as ShaderMaterial
	mat0.set_shader_parameter("ground_follow", 0.0)
	mat0.set_shader_parameter("floor_min", 0.7)
	mat0.set_shader_parameter("side_cut_exempt", 1.0)
	root.set_meta("mat", mat0)
	SceneBake.live_materials(root, {"prop": mat0})
	# il piede dell'asta (i vertici piu' bassi) va al centro del cerchio, un poco sotto terra
	var points := PackedVector3Array()
	var low := INF
	for mi: MeshInstance3D in weapon.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var up: Node = mi
		while up != weapon:
			xf = (up as Node3D).transform * xf
			up = up.get_parent()
		for surface in mi.mesh.get_surface_count():
			for v: Vector3 in (mi.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				points.append(xf * v)
				low = minf(low, points[points.size() - 1].y)
	var foot := Vector3.ZERO
	var count := 0
	for v in points:
		if v.y < low + 0.08:
			foot += v
			count += 1
	if count > 0:
		foot /= float(count)
		weapon.position = Vector3(-foot.x, -low - 0.12, -foot.z)
	# il cerchio che lascia nella terra: si vede da lontano anche in mezzo alla mischia
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.05
	torus.outer_radius = 1.2
	torus.rings = 28
	torus.ring_segments = 5
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(0.2, 0.42, 0.75, 0.45)
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	torus.material = glow
	ring.mesh = torus
	ring.scale = Vector3(1.0, 0.25, 1.0)
	ring.position = Vector3(0, 0.12, 0)
	root.add_child(ring)
	root.set_meta("ring", ring)
	var light := OmniLight3D.new()
	light.name = "Luce"
	light.light_color = Color(0.6, 0.8, 1.0)
	light.light_energy = 2.6
	light.omni_range = 5.0
	light.position = Vector3(0, 1.6, 0)
	root.add_child(light)
	return root


## i nemici dell'orda: contano in colpi di motosega, non in vita; picchiano e rendono poco
static func _fragile(m, e: Enemy, s: Dictionary) -> void:
	var cuts: float = {"knight_fallen": 9.0, "zombie_bloated": 3.0, "zombie": 2.0, "rat": 0.8}.get(e.kind, 1.5)
	e.hp = m.player.dmg() * float(Rpg.FAM["chainsaw"]["lm"]) * cuts
	e.max_hp = e.hp
	e.dmg *= float(s.get("danno", 1.0))
	e.xp = maxi(1, int(e.xp * 0.35))


# ------------------------------------------------------------------ mezzi e scorrimento
static func _vehicle(m, s: Dictionary) -> void:
	var kind := str(s["tipo"])
	var pos: Variant = m.cell_pos(side_start(m, s)) if kind == "scorrimento" else site_pos(m, s)
	if pos == null:
		return
	var dist: float = m.player.position.distance_to(pos) / 16.0
	if not armed:
		if dist > REARM:
			armed = true
		return
	if dist > REACH:
		return
	armed = false
	match kind:
		"scalata":
			var sale := func() -> void: m.vehicle_mission_start(ClimbTower.new())
			if not TorreCine.forse(m, sale):      # la prima volta una breve scena d arrivo, poi si sale
				sale.call()
		"scorrimento":
			m.side_run_start(0.0, s)
		"guida":
			if bool(s.get("inseguimento", false)):
				var chase := CarChase.new()
				chase.route = chase_route(m, s["tratte"], site_cell(m, s))
				m.vehicle_mission_start(chase)
			else:
				var car := CarTrip.new()
				car.route = road_route(m, s.get("strade", []))
				m.vehicle_mission_start(car)
		"volo":
			var ship := UfoStrike.new()
			ship.targets = root_cells(m)
			m.vehicle_mission_start(ship)


## le vie da percorrere, dalla meta della tappa fino al villaggio (celle). Ogni via si legge al contrario.
static func road_route(m, roads: Array) -> Array:
	var out: Array = []
	for id in roads:
		if int(id) >= m.road_paths.size():
			continue
		var cells: Array = (m.road_paths[int(id)] as Array).duplicate()
		cells.reverse()
		for c: Vector2i in cells:
			out.append(Vector2(c) + Vector2(0.5, 0.5))
	out.append(Vector2(m.SEEDS[0]) + Vector2(0.5, 0.5))
	return out


## il percorso lungo dell'inseguimento: tratte [via, al contrario] messe in fila, poi il villaggio. La prima tratta
## comincia dal suo punto piu' vicino al carro
static func chase_route(m, legs: Array, from: Vector2i) -> Array:
	var out: Array = []
	for i in legs.size():
		var id := int(legs[i][0])
		if not m.road_paths.has(id):
			continue
		var cells: Array = (m.road_paths[id] as Array).duplicate()
		if int(legs[i][1]) == 1:
			cells.reverse()
		var first := 0
		if i == 0:
			for k in cells.size():
				if Vector2(cells[k] - from).length() < Vector2(cells[first] - from).length():
					first = k
		for k2 in range(first, cells.size()):
			var q := Vector2(cells[k2]) + Vector2(0.5, 0.5)
			if out.is_empty() or (out.back() as Vector2).distance_to(q) > 0.6:
				out.append(q)
	out.append(Vector2(m.SEEDS[0]) + Vector2(0.5, 0.5))
	return out


## le tre radici: davanti alla cripta del Signore
static func root_cells(m) -> Array:
	var door := Vector2(m.ENTR["dF"])
	var out: Array = []
	for off: Vector2 in [Vector2(-34, 26), Vector2(30, 34), Vector2(2, 58)]:
		out.append((door + off).clamp(Vector2(24, 24), Vector2(Game.MW - 24, Game.MH - 24)))
	return out


## lo scorrimento laterale e' arrivato in fondo: l'eroe resta la' e non torna al villaggio
static func side_won(m, arrivo := Vector2.INF) -> void:
	if str(step(m).get("tipo", "")) != "scorrimento":
		return
	var cells: Array = SideRoad.route_cells(m, step(m))
	if not cells.is_empty():
		var end: Vector2i = cells[cells.size() - 1]
		m.ensure_area(m.cell_pos(end), 2)
		# se e' gia' in fondo resta dov'e': spostarlo di qualche cella faceva scattare la visuale
		if arrivo.distance_to(m.cell_pos(end)) < 5.0 * 16.0 and m.free_at(arrivo, 4.0):
			m.player.position = arrivo
		else:
			m.player.position = m.cell_pos(m.free_near(end))
		m.player.cam.reset_smoothing()
	complete(m)


## in cima al campanile: si torna ai suoi piedi, dove si era partiti
static func climb_won(m) -> void:
	m.ufo_stop()
	m.player.inv = 2.0
	m.player.cam.reset_smoothing()
	complete(m)


## fine di una guida o di un volo
static func trip_won(m) -> void:
	m.ufo_stop()
	var home: Vector2i = (m.SEEDS[0] as Vector2i) + Vector2i(0, 5)
	m.ensure_area(m.cell_pos(home), 2)
	m.player.position = m.cell_pos(m.free_near(home))
	m.player.inv = 2.0
	m.player.cam.reset_smoothing()
	complete(m)


## si scende senza aver finito: si torna accanto al punto di partenza
static func trip_left(m, from: Vector2) -> void:
	m.ufo_stop()
	m.ensure_area(from, 2)
	m.player.position = from
	m.player.inv = 2.0
	m.player.cam.reset_smoothing()
	armed = false
	m.say("PUOI RISALIRE QUANDO VUOI: ALLONTANATI E TORNA QUI")


# ------------------------------------------------------------------ rampino
## scavalca un cancello che si apre solo dall'altro lato; il cancello resta chiuso finche' non lo si apre di la'
static func grapple_gate(m, p: Prop, gate_x: float) -> bool:
	if not has_grapple(m) or grappling or m.player.position.x >= gate_x:
		return false
	var cell: Vector2i = p.cell + Vector2i(0, 1)
	var land := Vector2i(-1, -1)
	for dx: int in [3, 4, 2, 5, 6]:
		for dy: int in [0, -1, 1, -2, 2]:
			var q := cell + Vector2i(dx, dy)
			if land.x < 0 and m.inb(q) and m.is_floor(q) and not m.block.has(q):
				land = q
	if land.x < 0:
		return false
	grappling = true
	m.snd2("rampino_lancio", "laser")
	m.player.inv = 2.0
	var to: Vector2 = m.cell_pos(land)
	var from: Vector2 = m.player.position
	rope = {"from": from, "to": to, "t": 0.0}
	var tw: Tween = m.create_tween()
	tw.tween_method(func(t: float) -> void:
		rope["t"] = t
		m.player.position = from.lerp(to, smoothstep(0.3, 0.85, t)), 0.0, 1.0, GRAPPLE_TIME)
	tw.tween_callback(func():
		grappling = false
		rope = {}
		m.shake(3.0)
		m.snd2("rampino_arrivo", "slam"))
	return true


## la fune del rampino: l'uncino parte (0-0,25), poi la fune si tende e tira l'eroe (0,3-0,85), infine si riavvolge.
## La disegna W3DStoryMarks leggendo "rope" ("t" = avanzamento 0..1)
const GRAPPLE_TIME := 1.25
static var rope: Dictionary = {}


# ------------------------------------------------------------------ segni nel mondo
## cio' che si vede adesso: id -> [genere, posizione in celle]
static func marks(m, out: Dictionary) -> void:
	var s := eff(m, step(m))
	if str(s.get("tipo", "")) == "carico" and m.persist.has(Cargo.KEY):      # preso il cuore, si segna dove portarlo
		var goal := Cargo.goal_cell(m, s)
		out["atto_consegna"] = ["reperto", Vector2(goal) + Vector2(0.5, 0.5)]
		return
	if m.ufo == null and on(m) and str(s.get("segno", "")) != "carro":
		var ia := list().find(find("a2_carro"))      # dopo il rituale il carro resta dov'e' fino all'inseguimento (non sparisce)
		var ib := list().find(find("a2_fuga"))
		if ia >= 0 and ib > ia and index(m) >= ia and index(m) < ib:
			var cc := site_cell(m, find("a2_carro"))
			if cc.x >= 0:
				out["atto_carro"] = ["carro", Vector2(cc) + Vector2(0.5, 0.5)]
	if s.is_empty() or not s.has("segno") or m.ufo != null:      # alla guida il carro fermo non c'e' piu'
		return
	var c := site_cell(m, s)
	if c.x >= 0:
		out["atto_" + str(s["segno"])] = [str(s["segno"]), Vector2(c) + Vector2(0.5, 0.5)]


## l'Anziano che parla senza che lo si sia cercato: esce dal riparo e si mette accanto all'eroe, girato verso di lui
static func _elder_comes(m) -> void:
	if m.area != "world":
		return
	for p in m.props:
		if p.kind != "elder":
			continue
		if p.has_meta("rintanato"):
			p.remove_meta("rintanato")
		p.visible = true
		if p.position.distance_to(m.player.position) > 56.0:
			var pc := Vector2i((m.player.position / 16.0).floor())
			var to: Vector2i = m.free_near(pc + Vector2i(2, 0))
			m.block.erase(p.cell)
			p.cell = to
			p.position = m.cell_pos(to) + Vector2(0, 5)
			m.block[to] = true
		p.spr.flip_h = m.player.position.x < p.position.x
		return
