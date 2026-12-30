class_name NightDebt
extends RefCounted
## NIGHT OF THE LIVING DEBT: modalita' a parte (voce del menu principale), la storia e il suo salvataggio non si toccano.
## Notti a ondate a Vespra; a ogni alba si sceglie se incassare il bottino o restare per una notte peggiore. Chi muore
## perde il bottino in gioco, e alla partita dopo il suo eco, con gli oggetti che aveva, lo aspetta per restituirglielo
## se viene battuto. Usa l'impianto a ondate di main.gd (run_mode). Numeri DA TARARE in partita.

const DURATA_NOTTE := 100.0
const OGGETTI_ECO := 6           # quanti degli ultimi oggetti evocati si porta dietro l'eco
const PAUSA_ECO := 6.0           # ogni quanto l'eco ne lancia uno

static var active := false
static var notte := 1
static var t := 0.0              # secondi dentro la notte
static var bottino := 0          # in gioco: si perde morendo
static var usati: Array = []
static var luogo := ""            # il nome del posto di questa notte
static var visitati: Array = []   # i luoghi gia' visti in questa partita
const PASSO := 960.0              # quanto ci si allontana da Vespra a ogni notte, nella prima partita (16 px = 1 casella)
const PASSO_PER_PARTITA := 400.0  # e quanto in piu' a ogni partita gia' finita
const PASSO_MAX := 4000.0         # oltre, il mondo finisce
static var _partenza := Vector2.ZERO
static var _distanza := 0.0
static var _rotta := 0.0          # la direzione di questa partita (radianti)

static var _eco_in_campo := false      # non basta guardare `eco`: un nemico gia' tolto dal mondo vale null, e l'eco rinasceva senza pagare
const DAL_FALO := Vector2(3.07, 4.79)      # la via principale di Vespra (BufereCine.ORIGINE), in celle dal falo'

## ogni partita finita allunga il passo: alla stessa notte si e' piu' lontani della volta prima
static func passo(m) -> float:
	return minf(PASSO_MAX, PASSO + PASSO_PER_PARTITA * int(m.meta["debito_partite"]))
static var scelta := 0           # riga scelta alla schermata dell'alba
static var alba_da := 0          # istante dell'alba: per un attimo i tasti non contano (si arriva attaccando)
static var fine := {}            # riepilogo per la schermata finale
static var eco: Enemy = null
static var eco_bottino := 0
static var eco_oggetti: Array = []
static var _eco_cd := 0.0
static var _onda := 0.0
static var _campione := false
static var _anime0 := 0


static func reset() -> void:
	active = false
	eco = null
	_eco_in_campo = false


static func avvia(m) -> void:
	active = true
	m.run_mode = true
	m.start_game({}, "negromante")


## chiamata da main.start_run, a mondo pronto
static func prepara(m) -> void:
	notte = 1
	bottino = 0
	usati = []
	fine = {}
	eco = null
	_eco_in_campo = false
	m.player.run_w = {}           # niente armi automatiche: si combatte col bastone e col Cronotone
	m.run_revives = 0
	m.persist["bosses"] = {"boss_jailer": true}
	Story.flags(m)[Story.INV] = true
	Story.flags(m)[Story.CHRONO] = true
	visitati = []
	m.spawns.clear()
	for e in m.enemies.duplicate():
		e.queue_free()
	m.enemies.clear()
	m.player.chrono = Chrono.MAX_E
	m.state = "play"
	_nuova_notte(m)


static func _nuova_notte(m) -> void:
	t = 0.0
	_onda = 1.0
	_campione = false
	_anime0 = m.run_souls_total
	Chrono.tech = maxf(Chrono.tech, 9.0 * (notte - 1))      # il mondo si contamina una notte dopo l'altra
	_cambia_luogo(m)
	m.say("NOTTE %d, %s: IL DEBITO SI ALZA." % [notte, luogo])


## si parte sempre dalla via principale di Vespra; poi a ogni notte un luogo con un nome piu' lontano del precedente
static func _cambia_luogo(m) -> void:
	if notte == 1:
		luogo = "VESPRA"
		_distanza = 0.0
		# si conta dal falo' del villaggio, mai da world_off: alla prima partita il mondo 3D non c'e' ancora, vale zero
		# e Kilgore finiva fuori mappa, nell'acqua
		_partenza = (Vector2(m.SEEDS[0]) + DAL_FALO) * 16.0
		m.ensure_area(_partenza, 2)
		m.player.position = _partenza
		m.player.cam.reset_smoothing()
		_scegli_rotta(m)
		return
	# i primi oltre la meta di questa notte (e oltre l'ultimo), con un po' di caso e preferendo un tipo non ancora visto
	var meta_notte := maxf((notte - 1) * passo(m), _distanza + 160.0)
	var lontananza := func(p): return m.cell_pos(p["cell"]).distance_to(_partenza)
	var liberi: Array = m.pois.filter(func(p): return not visitati.has(p))
	liberi.sort_custom(func(a, b): return lontananza.call(a) < lontananza.call(b))
	var oltre: Array = liberi.filter(func(p): return lontananza.call(p) >= meta_notte)
	if oltre.is_empty():      # in fondo al mondo: i piu' lontani che restano
		oltre = liberi.slice(-3)
	var in_rotta: Array = oltre.filter(func(p): return _scarto(m, p) < PI / 4.0)
	if not in_rotta.is_empty():
		oltre = in_rotta + oltre.filter(func(p): return not in_rotta.has(p))
	var scelte: Array = oltre.slice(0, clampi(in_rotta.size(), 1, 3) if not in_rotta.is_empty() else 3)
	scelte.shuffle()
	var tipi := visitati.map(func(p): return p["type"])
	var ordinate: Array = scelte.filter(func(p): return not tipi.has(p["type"])) + scelte.filter(func(p): return tipi.has(p["type"])) + oltre.slice(scelte.size())
	for po: Dictionary in ordinate:
		var centro: Vector2 = m.cell_pos(po["cell"])
		m.persist["opened"]["poi:%d" % int(po["id"])] = true      # niente "luogo scoperto" sopra l'annuncio della notte
		m.ensure_area(centro, 2)
		var at := _punto_libero(m, centro)
		if at.x < 0.0:
			continue
		visitati.append(po)
		_distanza = centro.distance_to(_partenza)
		luogo = str(po["n"])
		m.player.position = at
		m.player.cam.reset_smoothing()
		return


## ogni partita prende una strada diversa: si sorteggia uno degli otto settori che hanno abbastanza luoghi lontani
## (tutti con la stessa probabilita', anche se il mondo e' piu' fitto da una parte)
static func _scegli_rotta(m) -> void:
	var conta := {}
	for p: Dictionary in m.pois:
		var v: Vector2 = m.cell_pos(p["cell"]) - _partenza
		if v.length() > PASSO * 2.0:
			var settore := posmod(roundi(v.angle() / (PI / 4.0)), 8)
			conta[settore] = int(conta.get(settore, 0)) + 1
	var buoni: Array = conta.keys().filter(func(k): return conta[k] >= 4)
	_rotta = randf() * TAU if buoni.is_empty() else wrapf(int(buoni.pick_random()) * PI / 4.0, -PI, PI)


static func _scarto(m, p: Dictionary) -> float:
	return absf(angle_difference(_rotta, (m.cell_pos(p["cell"]) - _partenza).angle()))


static func _punto_libero(m, centro: Vector2) -> Vector2:
	for r in range(0, 9):
		for k in maxi(1, r * 6):
			var p: Vector2 = centro + Vector2.from_angle(TAU * k / maxi(1, r * 6)) * r * 16.0
			var c := Vector2i(floori(p.x / Game.TS), floori(p.y / Game.TS))
			if m.inb(c) and _sgombro(m, c):
				return p
	return Vector2(-1, -1)


static func _sgombro(m, c: Vector2i) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var v := c + Vector2i(dx, dy)
			if not m.inb(v) or not m.is_floor(v) or m.block.has(v):
				return false
	return true


## appena il 3D ha costruito il posto nuovo: se si e' finiti dentro un ingombro si scosta
static func _assesta(m) -> void:
	if m.free_at(m.player.position, 6.0):
		return
	for r in range(1, 12):
		for k in r * 8:
			var p: Vector2 = m.player.position + Vector2.from_angle(TAU * k / (r * 8)) * r * 8.0
			if m.free_at(p, 8.0):
				m.player.position = p
				m.player.cam.reset_smoothing()
				return


static func tick(m, real: float) -> void:
	m.spawns.clear()      # niente popolazione normale del mondo: solo le ondate della notte
	real = minf(real, 0.2)      # un fotogramma lunghissimo (il mondo che si costruisce) non consuma la notte
	t += real
	m.run_t += real
	if t > 0.3 and t < 1.5:
		_assesta(m)
	if _sali_di_livello(m):
		return
	_ondate(m, real)
	_tick_eco(m, real)
	if t >= DURATA_NOTTE:
		_alba(m)


## le anime sono esperienza; si scelgono solo potenziamenti, niente armi automatiche
static func _sali_di_livello(m) -> bool:
	var need: int = m.run_need(m.player.lv)
	if m.player.souls < need:
		return false
	m.player.souls -= need
	m.player.lv += 1
	var scelte: Array = m.run_roll().filter(func(u): return u["kind"] == "u")
	if scelte.is_empty():
		return false
	m.picks = scelte
	m.pick_sel = 0
	m.snd("level")
	m.state = "pick"
	return true


static func _ondate(m, real: float) -> void:
	_onda -= real
	var tetto := mini(60, 7 + notte * 4)
	if _onda <= 0.0 and m.enemies.size() < tetto:
		_onda = maxf(0.8, 2.4 - notte * 0.18)
		var b: Dictionary = Game.BIO[mini(notte - 1, Game.BIO.size() - 1)]
		var pool: Array = b["pool"]
		for i in mini(7, 2 + notte / 2):
			var pos: Vector2 = m.run_spawn_pos(150.0, 220.0)
			if pos.x < 0.0:
				continue
			var e: Enemy = m.spawn_enemy(pool[randi() % pool.size()], pos, 0.7 + notte * 0.2, false, Color.WHITE)
			if notte >= 4 and randf() < minf(0.5, 0.12 * (notte - 3)):
				e.arm_future()
			elif notte >= 2 and randf() < minf(0.6, 0.14 * (notte - 1)):
				e.arm_modern()
			e.awake = true
			e.set_process(true)
	if not _campione and t >= DURATA_NOTTE * 0.45:
		var cp: Array = m.CHAMP_POOL[1 + (notte - 1) % 6]
		var pos2: Vector2 = m.run_spawn_pos(160.0, 220.0)
		if pos2.x >= 0.0:
			_campione = true
			var c: Enemy = m.spawn_enemy(cp[randi() % cp.size()], pos2, 0.8 + notte * 0.2, false, Color.WHITE)
			c.awake = true
			c.set_process(true)
			m.say("UN CAMPIONE SI AVVICINA")


static func _alba(m) -> void:
	bottino += (m.run_souls_total - _anime0 + 50) * notte
	for e in m.enemies.duplicate():
		e.queue_free()
	m.enemies.clear()
	eco = null
	_eco_in_campo = false
	for z: Reazioni in Reazioni.zone(m):
		z.spegni()
	scelta = 0
	alba_da = Time.get_ticks_msec()
	m.state = "alba"
	m.snd("level")


## 0 = un'altra notte, 1 = incasso e torno
static func scegli(m, riga: int) -> void:
	if riga == 0:
		notte += 1
		m.player.hp = minf(m.player.max_hp, m.player.hp + m.player.max_hp * 0.4)
		m.player.flasks = m.player.max_flasks
		m.state = "play"
		_nuova_notte(m)
		return
	m.meta["debito_banca"] = int(m.meta["debito_banca"]) + bottino
	_chiudi(m, true)


static func morto(m) -> void:
	# il bottino di questa notte va perso insieme al resto; l'eco lo custodisce
	var perso: int = bottino + (m.run_souls_total - _anime0) * notte
	if perso > 0:
		m.meta["eco"] = {"oggetti": usati.duplicate(), "bottino": perso, "notte": notte}
	_chiudi(m, false)


static func _chiudi(m, salvo: bool) -> void:
	Engine.time_scale = 1.0
	m.meta["debito_partite"] = int(m.meta["debito_partite"]) + 1
	m.meta["debito_notti"] = maxi(int(m.meta["debito_notti"]), notte)
	m.save_meta()
	fine = {"salvo": salvo, "notte": notte, "bottino": bottino if salvo else 0, "banca": int(m.meta["debito_banca"]), "uccisi": m.player.kills}
	m.state = "results"


static func ricorda(r: Dictionary) -> void:
	if not active or str(r["cls"]) == "echo":
		return
	usati.append(str(r["id"]))
	if usati.size() > OGGETTI_ECO:
		usati.pop_front()


# ------------------------------------------------------------------ l'eco
static func _tick_eco(m, real: float) -> void:
	var dati: Dictionary = m.meta.get("eco", {})
	if not _eco_in_campo:
		if dati.is_empty() or notte != mini(2, int(dati.get("notte", 1))) or t < 20.0:
			return
		var pos: Vector2 = m.run_spawn_pos(150.0, 200.0)
		if pos.x < 0.0:
			return
		eco = m.spawn_enemy("plague_doc", pos, 1.0 + notte * 0.2, false, Color.WHITE)
		eco.nm = "IL TUO ECO"
		eco.spr.modulate = Color(0.65, 0.55, 1.1, 0.85)      # in 3D ha la figura di Kilgore (w3d_skin)
		eco.awake = true
		eco.set_process(true)
		eco_bottino = int(dati.get("bottino", 0))
		eco_oggetti = dati.get("oggetti", [])
		_eco_in_campo = true
		_eco_cd = 3.0
		m.say("IL TUO ECO E' TORNATO. HA CIO' CHE HAI PERSO.")
		m.snd("roar")
		return
	if not is_instance_valid(eco) or eco.dying:
		eco = null
		_eco_in_campo = false
		bottino += eco_bottino
		m.meta["eco"] = {}
		m.say("ECO SCONFITTO: RECUPERI %d" % eco_bottino)
		return
	_eco_cd -= real
	if _eco_cd > 0.0 or eco.position.distance_to(m.player.position) > 260.0:
		return
	_eco_cd = PAUSA_ECO
	_lancia(m, str(eco_oggetti.pick_random()) if not eco_oggetti.is_empty() else "greco")


## l'eco lancia uno degli oggetti: prima l'avviso a terra, poi il colpo e la sua proprieta'
static func _lancia(m, id: String) -> void:
	var dove: Vector2 = m.player.position
	m.spawn_hazard(dove, 34.0, 1.0, 0.15, eco.dmg, 0.0, Color(0.6, 0.4, 1.0))
	m.get_tree().create_timer(1.0, false).timeout.connect(func():
		if is_instance_valid(m) and active and m.state == "play":
			Reazioni.da_oggetto(m, id, dove))
