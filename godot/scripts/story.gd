class_name Story
extends RefCounted
## Eventi di storia: si svolgono una sola volta, in ordine, e creano urgenze che bloccano il resto del gioco.
## Ogni evento salva il proprio stato in persist["flags"]; le cose bloccate controllano quello stato.
##
## 1. IL CARCERIERE   (gia' nel gioco)  - dalle Celle si esce solo sconfiggendo il carceriere
## 2. VILLAGGIO INVASO                  - il falo' del villaggio e' spento e l'anziano si nasconde finche' i mostri non sono morti
## 3. ASSALTO AL FIENILE                - dopo il primo diario, il contadino chiede aiuto e il giocatore resiste all'orda
##
## Gli eventi aggiornano l'obiettivo principale e salvano il completamento insieme alla progressione.

const INV := "villaggio_libero"
const CHRONO := "chrono_found"     # l'eroe ha raccolto l'apparecchio caduto dall'ufo: senza, niente Cronotone
const ESCAPE_INTRO := "escape_intro"
const BARN_ASSAULT := "barn_assault"
const BARN_TIME := 120.0           # durata dell'assalto al fienile (secondi)
const BARN_DELAY := 8.0            # il ritmo lo danno le tappe precedenti (missions.gd): il contadino arriva quasi subito
const BARN_START := 9.0            # celle: l'assalto comincia solo arrivando al fienile
const BARN_LEASH := 24.0           # celle: allontanandosi di piu' il conto alla rovescia si ferma
const BARN_CAM := 8.0              # di quanto si alza la vista durante l'assalto
const BARN_WEAK_ENEMIES := ["rat", "goblin", "kobold", "skel_runner", "crow"]
const FIRE_OFF := Vector2i(3, 0)           # il falo' del villaggio e' a SEEDS[0] + questo
const ESCAPE_LINE := "IL VILLAGGIO E' STATO INVASO DURANTE LA NOTTE. I MOSTRI SONO OVUNQUE E IL FALO' E' SPENTO. LIBERALO, TI PREGO: E' LA' DOVE INDICA LA FRECCIA"
static var runner = null    # il fuggiasco che corre incontro all'eroe appena uscito dalle celle
static var runner_done := false
static var barn_runner = null
static var barn_t := 0.0
static var barn_horde_kills := 0
static var barn_horde_spawns := 0
static var barn_wait := 0.0
static var barn_prev_mode := 0
static var barn_prev_focus := 0.0
static var barn_prev_auto_fire := false
static var barn_prev_horde_age := 0.0
static var barn_prev_horde_t := 0.0
static var barn_runtime := false
static var left_n := 0
static var timer := 0.0
const UFO_AFTER := 60.0      # solo nelle prove senza orologio: in partita il rapimento ha il suo minuto
static var ufo_last := Vector2.ZERO
static var ufo_log := -1
static var ufo_pre_t := -100.0
static var ufo_wait := 0.0   # secondi dalla fine del dialogo col fuggiasco: poi arriva l'ufo
static var total := 0       # mostri dell'invasione (morti compresi)
const INV_NEAR := 40.0       # celle dal villaggio entro cui ogni mostro rimasto ha la sua freccia
const INV_FEW := 5           # rimasti in cosi' pochi, le frecce li indicano da ovunque
const INV_REACH := 34        # raggio (celle) in cui si controlla che i mostri siano raggiungibili
const INV_PATIENCE := 40.0   # ultimi 3: dopo tanti secondi senza uccisioni il piu' lontano viene allo scoperto
static var inv_check_t := 0.0
static var inv_idle := 0.0
static var inv_last_left := -1


## L'invasione arriva a ondate: strade, piazza, falo' e per ultimo il capo. Con l'orologio spento ci sono tutti subito.
const WAVE := "inv_ondata"
const LAST_WAVE := 4


static func wave_of(sid: int) -> int:
	if sid == 0:
		return LAST_WAVE
	return 1 if sid <= 4 else (2 if sid <= 7 else 3)


static func inv_wave(m) -> int:
	return int(flags(m).get(WAVE, 1)) if StoryClock.on(m) else LAST_WAVE


static func spawn_locked(m, e: Dictionary) -> bool:
	return e.get("story", "") == "invasione" and int(e.get("wave", 1)) > inv_wave(m)


static func _waves_update(m) -> void:
	if not StoryClock.on(m) or village_free(m) or total == 0 or m.state != "play" or m.area != "world":
		return
	# la prima ondata c'e' gia'; le altre arrivano dopo il rapimento, con il Cronotone in mano
	var w := inv_wave(m)
	if w >= LAST_WAVE or not has_chrono(m) or not is_done(m, W3DCine.FLAG):
		return
	var left := invaders(m).filter(func(foe): return not bool(foe["locked"])).size()
	var now := StoryClock.now(m)
	var key: String = ["ondata2_al_piu_tardi", "ondata3_al_piu_tardi", "capo_al_piu_tardi"][w - 1]
	var cleared := left == 0 if w == LAST_WAVE - 1 else left <= 1
	if not cleared and now < StoryClock.cfg("liberazione", key) * 60.0:
		return
	flags(m)[WAVE] = w + 1
	m.snd2("invasori_ondata", "roar")
	m.shake(3.0 if w + 1 < LAST_WAVE else 7.0)
	if w + 1 == LAST_WAVE:
		if sing(m) > 0:      # il capo si affronta con le proprie forze
			flags(m)[SING] = 0
			m.popup(m.player.position + Vector2(0, -34), "LA SINGOLARITA' SI CHIUDE", Color(1.0, 0.5, 1.0))
		m.say("ARRIVA CHI LI GUIDA")
	else:
		m.say("NE ARRIVANO ALTRI: " + ("VERSO LA PIAZZA" if w == 1 else "ATTORNO AL FALO'"))


## mostri dell'invasione ancora vivi: posizione attuale (o punto di nascita se sono troppo lontani per esistere)
static func invaders(m) -> Array:
	var found: Array = []
	if village_free(m) or m.area != "world":
		return found
	var dead: Array = flags(m).get("inv_dead", [])
	for e in m.spawns:
		if e.get("story", "") != "invasione" or dead.has(int(e["sid"])):
			continue
		var node: Variant = e.get("node")
		var pos: Vector2 = node.position if node != null and is_instance_valid(node) else e["pos"]
		found.append({"p": pos, "e": e, "locked": spawn_locked(m, e)})
	return found


## quanti ne mancano, per il contatore a schermo (0 = non mostrarlo)
static func invaders_counter(m) -> int:
	if village_free(m) or m.area != "world" or not is_done(m, ESCAPE_INTRO) or not is_done(m, W3DCine.FLAG) or not m.persist["bosses"].has("boss_jailer"):
		return 0
	return maxi(0, total - (flags(m).get("inv_dead", []) as Array).size())


## celle raggiungibili a piedi partendo dal falo' del villaggio, con le collisioni vere del mondo 3D
static var _reach_cache: Dictionary = {}


static func _reachable(m) -> Dictionary:
	# la ricerca costa ~130 ms (era la causa dei blocchi ogni 3 s): si fa una volta sola finche' il mondo e' lo stesso
	if _reach_cache.size() >= 200:
		return _reach_cache
	return _reachable_calc(m)


static func _reachable_calc(m) -> Dictionary:
	var start: Vector2i = m.SEEDS[0] + FIRE_OFF
	var seen := {}
	var queue: Array = []
	for off in [Vector2i(0, 2), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, -2), Vector2i(3, 3), Vector2i(-3, 3)]:
		var c0: Vector2i = start + off
		if m.free_at(m.cell_pos(c0), 5.0):
			seen[c0] = true
			queue.append(c0)
	var i := 0
	while i < queue.size():
		var c: Vector2i = queue[i]
		i += 1
		for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + step
			if seen.has(n) or not m.inb(n) or Vector2(n - m.SEEDS[0]).length() > INV_REACH:
				continue
			if m.free_at(m.cell_pos(n), 5.0):
				seen[n] = true
				queue.append(n)
	if seen.size() >= 200:
		_reach_cache = seen
	return seen


static func _move_invader(m, foe: Dictionary, to: Vector2) -> void:
	var e: Dictionary = foe["e"]
	e["pos"] = to
	var node: Variant = e.get("node")
	if node != null and is_instance_valid(node):
		node.position = to


## chi e' nato o finito in un punto irraggiungibile viene spostato sul piu' vicino punto raggiungibile;
## e se gli ultimi non si trovano, il piu' lontano si avvicina all'eroe: la missione si puo' sempre chiudere
static func _invasion_update(m, dt: float) -> void:
	if village_free(m) or m.area != "world" or m.state != "play" or total == 0 or not m.persist["bosses"].has("boss_jailer"):
		return
	if not (m.skin is W3DSkin) or not (m.skin as W3DSkin).world_on:
		return
	# il controllo vale solo con il villaggio caricato (le collisioni esistono solo li')
	if m.player.position.distance_to(m.cell_pos(m.SEEDS[0])) > 30.0 * 16.0:
		inv_check_t = 0.0
		return
	var alive := invaders(m).filter(func(foe3): return not bool(foe3["locked"]))
	if alive.size() != inv_last_left:
		inv_last_left = alive.size()
		inv_idle = 0.0
	inv_idle += dt
	inv_check_t += dt
	if inv_check_t < 4.0:
		return
	inv_check_t = 1.0
	var open := _reachable(m)
	if open.size() < 200:
		return          # mondo non ancora pronto
	for foe in alive:
		var cell := Vector2i((foe["p"] as Vector2) / 16.0)
		if Vector2(cell - m.SEEDS[0]).length() > INV_REACH - 1:
			continue
		var ok := false
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if open.has(cell + Vector2i(dx, dy)):
					ok = true
		if ok:
			continue
		var best := Vector2i.ZERO
		var bd := INF
		for c in open:
			var d := Vector2(c - cell).length_squared()
			if d < bd:
				bd = d
				best = c
		print("INVASIONE: mostro ", foe["e"]["sid"], " irraggiungibile a ", cell, ", spostato in ", best)
		_move_invader(m, foe, m.cell_pos(best))
	if alive.size() <= 3 and inv_idle > INV_PATIENCE:
		var far: Dictionary = {}
		for foe2 in alive:
			if far.is_empty() or m.player.position.distance_to(foe2["p"]) > m.player.position.distance_to(far["p"]):
				far = foe2
		if not far.is_empty() and m.player.position.distance_to(far["p"]) > 14.0 * 16.0:
			var spot := Vector2i.ZERO
			var score := INF
			for c2 in open:
				var s: float = absf(m.cell_pos(c2).distance_to(m.player.position) - 11.0 * 16.0)
				if s < score:
					score = s
					spot = c2
			_move_invader(m, far, m.cell_pos(spot))
			m.say("GLI ULTIMI INVASORI TI HANNO FIUTATO: ARRIVANO")
			m.snd2("invasori_ultimi", "roar")
		inv_idle = 0.0


static func flags(m) -> Dictionary:
	if not m.persist.has("flags"):
		m.persist["flags"] = {}
	return m.persist["flags"]


static func is_done(m, id: String) -> bool:
	return bool(flags(m).get(id, false))


static func village_free(m) -> bool:
	return m.run_mode or is_done(m, INV)


static func on_prison_exit(m) -> void:
	StoryClock.start(m)      # l'orologio della storia parte qui
	runner = null
	runner_done = false
	luci_in_corso = false     # poi le luci sul villaggio (vedi update)


## ATTO I: appena fuori dalle celle Kilgore vede, lontano, bagliori e fumo sul villaggio (scenes/luci/cutscene.tscn).
## Niente paesano che gli corre incontro: non poteva sapere che proprio in quel momento stava uscendo. Finita la scena la
## freccia lo manda al villaggio e, strada facendo, arriva il rapimento dell'ufo. Senza mondo 3D (prove) si va avanti subito.
static var luci_in_corso := false


static func _luci(m) -> void:
	if luci_in_corso or (m.skin is W3DSkin and (m.skin as W3DSkin).in_cine):      # mai due cutscene insieme
		return
	luci_in_corso = true
	var fine := func() -> void:
		luci_in_corso = false
		runner_done = true
		flags(m)[ESCAPE_INTRO] = true
		m.save_game()
	if (load("res://scripts/luci_cine.gd") as GDScript).play(m, fine) == null:
		fine.call()


static func barn_status(m) -> String:
	return str(flags(m).get(BARN_ASSAULT, ""))


static func barn_done(m) -> bool:
	return barn_status(m) == "done"


static func barn_assault_active(m) -> bool:
	return not m.run_mode and m.area == "world" and barn_status(m) == "active"


static func barn_horde_soul_reward(base: int) -> int:
	barn_horde_kills += 1
	if barn_horde_kills % 5 != 0:
		return 0
	return maxi(1, int(round(base * 0.25)))


static func barn_horde_enemy_kind() -> String:
	barn_horde_spawns += 1
	if barn_horde_spawns % 20 == 0:
		return "goblin_shaman"
	if barn_t <= 20.0 and barn_horde_spawns % 5 == 0:
		return ["orc", "orc", "troll"][int(barn_horde_spawns / 5 - 1) % 3]
	if barn_t <= 35.0 and barn_horde_spawns % 5 == 0:
		return "ghoul"
	return BARN_WEAK_ENEMIES[randi_range(0, BARN_WEAK_ENEMIES.size() - 1)]


static func _spawn_barn_farmer(m) -> void:
	var pc := Vector2i(floori(m.player.position.x / 16.0), floori(m.player.position.y / 16.0))
	var from := Vector2(m.barn_pos) - Vector2(pc) if m.barn_pos.x >= 0.0 else Vector2.RIGHT      # arriva dal fienile
	var sc: Vector2i = m.free_near(pc + Vector2i(from.normalized() * 9.0))
	barn_runner = m.add_npc("contadino_assalto", sc)
	if barn_runner != null:
		m.block.erase(barn_runner.cell)


static func _restore_barn_mode(m) -> void:
	if m.player.zmode != barn_prev_mode:
		m.player.set_zmode(barn_prev_mode)
	m.player.focus = barn_prev_focus
	m.settings["auto_fire"] = barn_prev_auto_fire
	if barn_prev_mode == 1:
		m.horde_age = barn_prev_horde_age
		m.horde_t = barn_prev_horde_t
	else:
		m.horde_age = 0.0
		m.horde_t = 0.0
	barn_runtime = false


static func _ensure_barn_mode(m) -> void:
	if not barn_runtime:
		barn_runtime = true
		barn_t = BarnMission.duration(m)
		barn_horde_kills = 0
		barn_horde_spawns = 0
		barn_prev_mode = m.player.zmode
		barn_prev_focus = m.player.focus
		barn_prev_auto_fire = bool(m.settings.get("auto_fire", false))
		barn_prev_horde_age = m.horde_age
		barn_prev_horde_t = m.horde_t
		if barn_prev_mode != 1:
			m.horde_age = 0.0
			m.horde_t = 0.0
		m.settings["auto_fire"] = false
	m.player.focus = Player.MAX_FOCUS
	if m.player.zmode != 1:
		m.player.set_zmode(1)


static func _start_barn_assault(m, p) -> void:
	var f := flags(m)
	if str(f.get(BARN_ASSAULT, "")) != "approach":
		return
	f[BARN_ASSAULT] = "march"
	BarnMission.prepare(m)
	if p != null and is_instance_valid(p):
		StoryBeats.leaving = p      # resta in vista finche' si parla
	barn_runner = null
	var arrivo := StoryClock.battuta("fienile_arrivo", "IL CONTADINO", "...")
	m.dlg = {"head": arrivo[0], "text": arrivo[1], "opts": ["..."], "sel": 0, "qs": "story", "qid": ""}
	m.state = "dialog"
	m.save_game()


static func barn_distance(m) -> float:
	if m.barn_pos.x < 0.0:
		return 0.0      # senza un fienile nel mondo (vista non ancora pronta) l'assalto vale dove ci si trova
	return (m.player.position / 16.0).distance_to(m.barn_pos)


static func _barn_hint(m) -> String:
	if m.barn_pos.x < 0.0 or m.area != "world":
		return ""
	var at: Vector2 = (m.barn_pos as Vector2) * 16.0
	return " (%s, %d M)" % [m.dir_hint(at), int(barn_distance(m))]


static func _begin_assault(m) -> void:
	flags(m)[BARN_ASSAULT] = "active"
	_ensure_barn_mode(m)
	_barn_cam(m)
	m.popup(m.player.position + Vector2(0, -30), "L'ASSALTO AL FIENILE!", Color(1.0, 0.7, 0.4))
	m.snd2("fienile_assalto", "roar")
	m.shake(3.0)
	m.save_game()


static func talk_barn_farmer(m, p) -> void:
	_start_barn_assault(m, p)


static func _run_to_hero_barn(m, dt: float) -> void:
	if not is_instance_valid(barn_runner):
		_spawn_barn_farmer(m)
		return
	var p: Prop = barn_runner
	var to: Vector2 = m.player.position - p.position
	if to.length() > 18.0 * 16.0:      # lasciato indietro: ricompare appena fuori vista
		m.block.erase(p.cell)
		m.props.erase(p)
		p.queue_free()
		barn_runner = null
		return
	if to.length() > 30.0:
		var before := p.position
		m.move_body(p, to.normalized() * 70.0 * dt, 4.0)
		if p.position.distance_to(before) < 20.0 * dt:      # incastrato: salta l'ostacolo
			p.position += to.normalized() * 40.0 * dt
		p.spr.flip_h = to.x < 0.0
		p.spr.offset.y = -6.0 - absf(sin(Time.get_ticks_msec() / 90.0)) * 1.2
		return
	p.spr.offset.y = -6.0
	_start_barn_assault(m, p)


static func _finish_barn_assault(m) -> void:
	BarnMission.cleanup(m)
	flags(m)[BARN_ASSAULT] = "done"
	m.persist[StoryClock.BARN_END] = StoryClock.now(m)
	_restore_barn_mode(m)
	m.popup(m.player.position + Vector2(0, -30), "RISERVE DEL FIENILE SALVE!", Color(1.0, 0.85, 0.5))
	m.snd("level")
	m.shake(4.0)
	BarnMission.reward(m)
	m.save_game()


static func _barn_cam(m) -> void:
	if m.skin is W3DSkin:
		(m.skin as W3DSkin).cam_extra = BARN_CAM if (barn_status(m) == "active" and m.area == "world" and not m.run_mode) else 0.0


static func _barn_update(m, dt: float) -> void:
	_barn_cam(m)
	if m.run_mode or not village_free(m) or m.journey_step() != Missions.BARN_STAGE:
		return
	var f := flags(m)
	var status := str(f.get(BARN_ASSAULT, ""))
	if status == "":
		if m.area != "world":
			return
		if m.state == "play":
			barn_wait += dt
		if StoryClock.on(m) and m.barn_pos.x >= 0.0 and StoryClock.warn(m, "fienile"):
			_crows_on_barn(m)      # preavviso: corvi attorno al fienile, che si alzano se ci si avvicina
		if StoryClock.on(m):      # finiti i preparativi il contadino arriva subito (solo, non nel mezzo di un guaio)
			if not StoryClock.ready(m, "fienile", 0.0):
				return
		elif barn_wait < BARN_DELAY:
			return
		f[BARN_ASSAULT] = "approach"
		barn_runner = null
		barn_runtime = false
		barn_t = 0.0
		status = "approach"
	if status == "approach":
		if m.area == "world" and m.state == "play":
			_run_to_hero_barn(m, dt)
		return
	if status == "march":
		if m.area == "world" and m.state == "play" and barn_distance(m) <= BARN_START and BarnMission.time_to_start(m):
			_begin_assault(m)
		elif m.area == "world" and barn_distance(m) > BARN_START:
			BarnMission.march(m, dt)
		return
	if status != "active":
		return
	if m.area != "world":
		if m.player.zmode == 1:
			m.player.set_zmode(barn_prev_mode)
		return
	_ensure_barn_mode(m)
	if m.state != "play":
		return
	var near := barn_distance(m) <= BARN_LEASH
	BarnMission.active(m, dt, near)
	if barn_status(m) != "active":      # scorte perdute: si ripete
		return
	# nel pieno della terza ondata qualcuno tira fuori Kilgore dalla mischia
	if near:
		RampinoCine.forse(m)
		if m.state != "play":
			return
	if near:
		barn_t = maxf(0.0, barn_t - dt)
	var boss_down: bool = StoryClock.on(m) and flags(m).has(BarnMission.BOSS_DEAD)
	if (barn_t <= 0.0 and BarnMission.won(m)) or boss_down:
		m.clear_horde()
		_finish_barn_assault(m)


static func init_world(m) -> void:
	var f := flags(m)
	if f.has(INV) or m.run_mode:
		return
	# salvataggi gia' avanzati (anziano incontrato, custode sconfitto...): il villaggio era in pace
	if m.journey_step() >= 1 or m.persist["bosses"].has("boss_wraith") or m.guardians > 0:
		f[INV] = true
		f[W3DCine.FLAG] = true        # partite gia' avanzate: l'ufo non c'e' mai stato, il Cronotone e' gia' loro
		f[CHRONO] = true


## il falo' del villaggio non funziona finche' e' invaso
static func blocks_fire(m, p) -> bool:
	if village_free(m) or p == null or m.area != "world":
		return false
	return Vector2(p.cell).distance_to(Vector2(m.SEEDS[0] + FIRE_OFF)) < 3.0


## i mostri che hanno invaso il villaggio: tutti presenti a ogni livello, non solo il 50%.
## Le uccisioni sono salvate (persist flags.inv_dead): riposare ai falo' non li fa tornare.
static func world_setup(m) -> void:
	_reach_cache = {}
	left_n = 0
	total = 0
	if village_free(m):
		return
	var v0: Vector2i = m.SEEDS[0]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(m.world_seed) * 977 + 31
	var dead: Array = flags(m).get("inv_dead", [])
	var pool := ["goblin", "goblin", "kobold", "skeleton", "goblin_archer", "wolf"]
	var made := 0
	for att in 600:
		if made >= 11:
			break
		var c := v0 + Vector2i(Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(8.0, 22.0))
		var kind: String = pool[rng.randi() % pool.size()]
		var elite := rng.randf() < 0.18
		if not m.inb(c) or not m.is_floor(c) or m.block.has(c) or m.outside[m.idx(c)] == 1:
			continue
		if Vector2(c).distance_to(Vector2(v0 + FIRE_OFF)) < 7.0:
			continue   # il punto di risveglio resta sgombro
		var sid := made
		made += 1
		if dead.has(sid):
			continue
		var leader := sid == 0
		m.spawns.append({"k": "knight_fallen" if leader else kind, "pos": m.cell_pos(c),
			"wave": wave_of(sid), "mult": 1.6 if leader else 1.05, "elite": (not leader) and elite, "tint": Color.WHITE if leader else Color(0.95, 0.85, 0.85),
			"story": "invasione", "sid": sid, "force": true})
	total = made
	left_n = total - dead.size()


static func is_dead(m, sref: Dictionary) -> bool:
	return (flags(m).get("inv_dead", []) as Array).has(int(sref.get("sid", -1)))


## un mostro dell'invasione e' morto (chiamato da enemy_died)
static func on_kill(m, sref: Dictionary) -> void:
	if sref.get("story", "") != "invasione":
		return
	var f := flags(m)
	var dead: Array = f.get("inv_dead", [])
	if not dead.has(int(sref["sid"])):
		dead.append(int(sref["sid"]))
	f["inv_dead"] = dead
	if int(sref["sid"]) == 0:
		f.erase(FREEVILLAGE)      # il Cavaliere Caduto (capo dell'invasione) e' caduto: finisce la musica del villaggio da liberare
	left_n = maxi(0, total - dead.size())
	m.popup(m.player.position + Vector2(0, -26), "%d RIMASTI" % left_n if left_n > 0 else "VILLAGGIO LIBERO!", Color(1.0, 0.85, 0.5))


## il Cronotone esiste solo dopo aver raccolto l'apparecchio caduto dall'ufo
# --- SINGOLARITA': dal recupero dell'apparecchio alla liberazione del villaggio. 1 = aperta, si attende il tasto; 2 = potere attivo
const SING := "sing"
const FREEVILLAGE := "freevillage_musica"
static var fx = null


static func sing(m) -> int:
	return int(flags(m).get(SING, 0))


static func sing_wait(m) -> bool:
	return sing(m) == 1 and m.state == "play"


## intensita' del glitch dello schermo (0 = nessuno)
static func glitch_level(m) -> float:
	var s := sing(m)
	var t := Time.get_ticks_msec() / 1000.0
	if s == 1:
		return 0.5 + 0.15 * absf(sin(t * 5.3))
	if s == 2:
		return 0.2 + 0.3 * absf(sin(t * 2.1)) * (0.6 + 0.4 * sin(t * 13.0))
	return 0.0


static func start_sing(m) -> void:
	flags(m)["sing_da"] = StoryClock.now(m)
	flags(m)[SING] = 1
	m.snd2("singolarita_inizio", "roar")
	m.shake(6.0)


static func power_up(m) -> void:
	flags(m)[SING] = 2
	flags(m)[FREEVILLAGE] = Time.get_unix_time_from_system()      # parte la musica "freevillage" (audio/musica), fino alla sconfitta del Cavaliere Caduto
	m.snd2("evento_powerup", "level")
	m.shake(8.0)
	m.burst(m.player.position, Color(1.0, 0.4, 1.0), 60, 140.0, 1.0)
	m.burst(m.player.position, Color(0.4, 1.0, 1.0), 40, 100.0, 0.8)
	m.say("POTERE ASSOLUTO! LIBERA IL VILLAGGIO PRIMA CHE LA SINGOLARITA' SI CHIUDA")
	m.save_game()


## la singolarita' si chiude al suo minuto (o dopo la durata minima, se e' stata presa tardi)
static func _sing_clock(m) -> void:
	if sing(m) != 2 or not StoryClock.on(m) or m.state != "play":
		return
	var until := maxf(StoryClock.cfg("singolarita", "minuto_chiusura") * 60.0, float(flags(m).get("sing_da", 0.0)) + StoryClock.cfg("singolarita", "durata_minima_minuti") * 60.0)
	if StoryClock.now(m) < until:
		return
	flags(m)[SING] = 0
	m.popup(m.player.position + Vector2(0, -34), "LA SINGOLARITA' SI CHIUDE", Color(1.0, 0.5, 1.0))
	m.shake(6.0)
	m.snd2("singolarita_fine", "roar")


## il villaggio anni Ottanta dura quanto la singolarita' e la cutscene di liberazione; poi tutto torna com'era in un lampo
static func _sing80(m, s: int) -> void:
	var f := flags(m)
	if s == 2:
		f["p80"] = true      # dal power up fino alla cutscene in prima persona dopo il capo: il villaggio e' anni Ottanta
	if not bool(f.get("p80", false)):
		Chrono.sing80 = false
		return
	Chrono.sing80 = true
	if not bool(f.get(INV, false)):
		return      # il villaggio non e' ancora liberato (il capo arriva dopo la singolarita', e resta anni Ottanta)
	var sk = m.skin
	var cutscene: bool = sk is W3DSkin and (sk as W3DSkin).cine != null and (sk as W3DSkin).cine.active
	if lib_t >= 0.0 or cutscene:
		return
	f["p80"] = false
	Chrono.sing80 = false
	flash_screen(m, Color(1, 1, 1))


## un lampo bianco a tutto schermo che svanisce
static func flash_screen(m, col: Color) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 120
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.color = Color(col.r, col.g, col.b, 1.0)
	layer.add_child(r)
	m.add_child(layer)
	var tw: Tween = m.create_tween()
	tw.tween_property(r, "color:a", 0.0, 0.8)
	tw.tween_callback(layer.queue_free)


static func _sing_update(m, dt: float) -> void:
	_sing_clock(m)
	var s := sing(m)
	_sing80(m, s)
	if s == 1:
		if fx == null or not is_instance_valid(fx):
			fx = SingFx.new()
			m.add_child(fx)
		fx.key = Keybinds.pad_text("summon") if m.use_pad else Keybinds.key_text("summon")
	elif fx != null:
		if is_instance_valid(fx):
			fx.queue_free()
		fx = null
	var boost := s == 2
	if m.player.boost != boost:
		m.player.boost = boost
		m.player.apply_stats()
		if boost:
			m.player.hp = m.player.max_hp
		else:
			m.player.hp = minf(m.player.hp, m.player.max_hp)
			m.player.st = minf(m.player.st, m.player.max_st)
			m.player.mana = minf(m.player.mana, m.player.max_mana)
	if boost and m.state == "play":
		m.player.st = m.player.max_st
		m.player.mana = m.player.max_mana
		m.player.chrono = Chrono.MAX_E
		m.player.hp = minf(m.player.max_hp, m.player.hp + m.player.max_hp * 0.08 * dt)


static func has_chrono(m) -> bool:
	return m.run_mode or is_done(m, CHRONO)


static func device_cell(m) -> Variant:
	var f := flags(m)
	if is_done(m, W3DCine.FLAG) and not is_done(m, CHRONO) and f.has("dev_x"):
		return Vector2(float(f["dev_x"]), float(f["dev_y"]))
	return null


## l'apparecchio e' a terra: basta avvicinarsi per prenderlo
static func _device(m) -> void:
	var dc: Variant = device_cell(m)
	if dc == null or m.area != "world" or m.state != "play":
		return
	if m.player.position.distance_to((dc as Vector2) * 16.0) > 30.0:
		return
	flags(m)[CHRONO] = true
	if m.skin is W3DSkin and (m.skin as W3DSkin).wreck_cine != null:
		(m.skin as W3DSkin).wreck_cine.take_device()
	m.burst((dc as Vector2) * 16.0, Color(0.75, 0.5, 1.0), 40, 90.0, 1.0)
	m.player.chrono = Chrono.MAX_E
	m.snd("level")
	m.shake(3.0)
	if village_free(m):
		var key: String = Keybinds.key_text("summon")
		m.dlg = {"head": "UNA VOCE NEL METALLO", "text": "L'OGGETTO PULSA TRA LE TUE MANI. PREMI %s PER EVOCARE OGGETTI DA ALTRE EPOCHE. OGNI NEMICO CADUTO LO RICARICA" % key, "opts": ["..."], "sel": 0, "qs": "story", "qid": ""}
		m.state = "dialog"
	else:
		start_sing(m)
	m.save_game()


static var lib_t := -1.0


## dopo l'ultimo nemico si resta un istante dall'alto, poi parte la cutscene in prima persona
static func _lib_update(m, dt: float) -> void:
	if lib_t < 0.0 or m.state != "play":
		return
	lib_t -= dt
	if lib_t <= 0.0:
		lib_t = -1.0
		if m.skin is W3DSkin:
			(m.skin as W3DSkin).start_cine("liberazione")      # eroe confuso in prima persona


static func update(m, dt: float) -> void:
	_lib_update(m, dt)
	_sing_update(m, dt)
	_waves_update(m)
	_bell_update(m)
	_device(m)
	_barn_update(m, dt)
	_invasion_update(m, dt)
	if village_free(m) or m.area != "world":
		return
	if not is_done(m, ESCAPE_INTRO) and m.persist["bosses"].has("boss_jailer") and m.state == "play":
		_luci(m)
	if is_done(m, ESCAPE_INTRO) and not is_done(m, W3DCine.FLAG) and m.state == "play":
		# l'ufo arriva dopo circa un minuto di cammino verso il villaggio, o subito se si arriva prima nei suoi pressi
		ufo_wait += dt      # conta il tempo di gioco (non solo i passi: il rilevamento del movimento rallentava il conto)
		var dv: float = m.player.position.distance_to(m.cell_pos(m.SEEDS[0]))
		var near_v: bool = dv < 70.0 * 16.0      # a questa distanza da Vespra il rapimento parte SEMPRE, qualunque sia l'orologio
		# il precarico del volo serve solo poco prima: tenerlo acceso per minuti pesava su tutto il gioco
		var soon: bool = not StoryClock.on(m) or StoryClock.now(m) > StoryClock.due_at(m, "rapimento") - 40.0 or dv < 190.0 * 16.0
		if soon and ufo_wait > 5.0 and ufo_wait - ufo_pre_t > 12.0 and m.skin is W3DSkin and (m.skin as W3DSkin).world_on:
			ufo_pre_t = ufo_wait      # il precarico segue il percorso dalla posizione attuale, aggiornato ogni 12 s
			(m.skin as W3DSkin).cine_prewarm()      # il terreno del volo si carica in background
		if int(ufo_wait) != ufo_log and int(ufo_wait) % 15 == 0:
			ufo_log = int(ufo_wait)
			print("UFO attesa cammino: ", ufo_log, "/", int(UFO_AFTER), " s, vicino al villaggio=", near_v)
		var time_up: bool = StoryClock.ready(m, "rapimento", 0.0 if near_v else -1.0) if StoryClock.on(m) else (ufo_wait > UFO_AFTER or near_v)
		if time_up and ufo_wait > 6.0 and m.skin is W3DSkin and (m.skin as W3DSkin).start_cine():
			print("UFO: sequenza avviata")
			ufo_wait = 0.0
			ufo_pre_t = -100.0
	if total == 0:
		return
	var f := flags(m)
	if not f.get("inv_shown", false) and is_done(m, ESCAPE_INTRO):
		f["inv_shown"] = true      # nessun messaggio: Kilgore non sa nemmeno che laggiu' ci sia un villaggio
	if total - (f.get("inv_dead", []) as Array).size() <= 0 and (not StoryClock.on(m) or is_done(m, W3DCine.FLAG)):
		complete_invasion(m)


static func complete_invasion(m) -> void:
	flags(m)[INV] = true
	flags(m).erase(FREEVILLAGE)
	m.persist[StoryClock.LIB_END] = StoryClock.now(m)      # da qui comincia il respiro (story_clock.gd)
	if sing(m) > 0:
		flags(m)[SING] = 0
		m.popup(m.player.position + Vector2(0, -34), "LA SINGOLARITA' SI CHIUDE", Color(1.0, 0.5, 1.0))
		m.shake(6.0)
	var fire_cell: Vector2i = m.SEEDS[0] + FIRE_OFF
	for p in m.props:
		if is_instance_valid(p) and p.kind == "bonfire" and Vector2(p.cell).distance_to(Vector2(fire_cell)) < 3.0:
			m.light_bonfire(p)
			m.burst(p.position, Color(1.0, 0.8, 0.4), 30, 70.0, 0.8)
	m.player.add_souls(150)
	m.popup(m.player.position + Vector2(0, -22), "+150 ISTANTI", Color(0.6, 1.0, 0.85))
	m.drop_relic(m.player.position + Vector2(0, 14))
	m.say("VILLAGGIO LIBERATO! IL FALO' BRUCIA DI NUOVO")
	lib_t = 2.5      # un momento ancora dall'alto, poi la vista in prima persona (vedi _lib_update)
	m.snd("level")
	m.save_game()


## un minuto dopo la radura la campana si fa sentire
static func _bell_update(m) -> void:
	var f := flags(m)
	if not StoryClock.on(m) or not is_done(m, "radura_done") or f.has("campana_suonata") or m.state != "play":
		return
	if not f.has("radura_fine"):
		f["radura_fine"] = StoryClock.now(m)
	elif StoryClock.now(m) - float(f["radura_fine"]) >= StoryClock.cfg("radura", "campana_dopo_secondi"):
		f["campana_suonata"] = true
		m.snd2("campana_radura", "roar")
		m.shake(4.0)
		say_key(m, "campana")


static func say_line(m, who: String, text: String) -> void:
	StoryBeats.speak(m, who, text)


## una battuta fissa del copione (data/missioni.json); args riempie i %d del testo
static func say_key(m, key: String, args: Array = []) -> void:
	var b := StoryClock.battuta(key, "...", "...")
	say_line(m, str(b[0]), str(b[1]) % args if not args.is_empty() else str(b[1]))


## invasione, apparecchio da recuperare o assalto al fienile: tutto il resto aspetta
static func urgent(m) -> bool:
	if m.run_mode:
		return false
	if m.persist["bosses"].has("boss_jailer") and not village_free(m):
		return true
	return device_cell(m) != null or barn_status(m) in ["approach", "march", "active", "final"]


## testo dell'obiettivo (vuoto se nessun evento di storia e' in corso)
static func objective(m) -> String:
	if not m.run_mode and village_free(m) and m.journey_step() == Missions.BARN_STAGE:
		match barn_status(m):
			"approach":
				return "IL CONTADINO STA ARRIVANDO"
			"march":
				if not StoryClock.on(m):
					return "RAGGIUNGI IL FIENILE" + _barn_hint(m)
				if barn_distance(m) <= BARN_START and not BarnMission.time_to_start(m):
					return "ARRIVANO TRA POCO: PREPARATI   " + BarnMission.stores_text(m)
				return "RAGGIUNGI IL FIENILE%s   %s" % [_barn_hint(m), BarnMission.stores_text(m)]
			"active":
				var extra: String = ("   " + BarnMission.stores_text(m)) if StoryClock.on(m) else ""
				if barn_distance(m) > BARN_LEASH:
					return "TORNA AL FIENILE" + _barn_hint(m) + extra
				if StoryClock.on(m) and barn_t <= 0.0:
					return "SCONFIGGI IL CAPOBRANCO" + extra
				if StoryClock.on(m) and BarnMission.wave(m) == 3:
					return "PAUSA: CURATI E RIPRENDI FIATO" + extra
				if StoryClock.on(m) and int(flags(m).get(BarnMission.FIRE, 0)) == 1:
					return "SPEGNI IL FUOCO, RESTA ACCANTO ALLE FIAMME: %d%%%s" % [roundi(BarnMission.doused() * 100.0), extra]
				return "DIFENDI IL FIENILE: %d S%s" % [maxi(1, ceili(barn_t)), extra]
			"final":
				return "SCONFIGGI IL CAPOBRANCO AL FIENILE"
			_:
				return "ATTENDI IL CONTADINO"
	var dc: Variant = device_cell(m)
	if dc != null:
		var dv: Vector2 = (dc as Vector2) * 16.0
		return "RECUPERA L'APPARECCHIO CADUTO DALL'UFO (%s, %d M)" % [m.dir_hint(dv), int(dv.distance_to(m.player.position) / 16.0)]
	if village_free(m):
		return ""
	if not is_done(m, W3DCine.FLAG):
		# prima del rapimento sa solo di quelle luci in lontananza
		var t0 := "SEGUI LE LUCI IN LONTANANZA"
		if m.area == "world":
			var tg0: Vector2 = m.cell_pos(m.SEEDS[0])
			t0 += " (%s, %d M)" % [m.dir_hint(tg0), int(tg0.distance_to(m.player.position) / 16.0)]
		return t0
	var t := "LIBERA IL VILLAGGIO DAI MOSTRI"
	if left_n > 0:
		t += " (%d RIMASTI)" % left_n
	if m.area == "world":
		var tg: Vector2 = m.cell_pos(m.SEEDS[0])
		t += " (%s, %d M)" % [m.dir_hint(tg), int(tg.distance_to(m.player.position) / 16.0)]
	return t


static func elder_line(m) -> String:
	return "L'ANZIANO (SPAVENTATO): SONO ENTRATI DURANTE LA NOTTE! LIBERA IL VILLAGGIO E IL FALO' TORNERA' A BRUCIARE"


## il preavviso del fienile: uccelli neri posati attorno ai muri. Sono vere creature del mondo (fuggono se ci si
## avvicina, e anche di notte restano visibili)
static func _crows_on_barn(m) -> void:
	var n := int(StoryClock.cfg("corvi_fienile", "quanti", 7.0))
	var radius := StoryClock.cfg("corvi_fienile", "distanza_celle", 9.0) * 16.0
	var center: Vector2 = (m.barn_pos as Vector2) * 16.0
	for i in n:
		var a := TAU * (float(i) + randf_range(-0.3, 0.3)) / float(n)
		var cr := Critter.new()
		cr.setup(m, "bird", center + Vector2.from_angle(a) * (radius + randf_range(-10.0, 10.0)), Color(0.55, 0.55, 0.6))
		cr.d = (Critter.KINDS["bird"] as Dictionary).duplicate()
		cr.d["night"] = true
		cr.flee_sound = "corvi_fienile_volo"
		m.ents.add_child(cr)
		m.critters.append(cr)
