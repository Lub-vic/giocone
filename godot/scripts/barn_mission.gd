class_name BarnMission
extends RefCounted
## MISSIONE 2, L'ASSALTO AL FIENILE (MISSIONI.md): comincia al suo minuto, dura 5 minuti. Due ondate, una pausa per
## riparare, la terza con un lato in fiamme e il capobranco. Le SCORTE calano se si e' lontani, se il fienile e'
## assediato o brucia: a zero l'assalto si ripete; quante ne restano decide il premio. Numeri in data/missioni.json.
## Con l'orologio spento (prove vecchie) resta l'assalto breve di prima.

const STORES := "scorte"
const STORES_MAX := "scorte_max"
const BOSS_DEAD := "capo_fienile_morto"
const FIRE := "fuoco_fienile"        # 0 non ancora, 1 acceso, 2 spento
const PAUSED := "pausa_fienile"
const RETRY := "fienile_ripetuto"

static var boss = null
static var loss := 0.0              # frazioni di scorta in attesa di cadere
static var dousing := 0.0
static var ally = null


static func full() -> bool:
	return StoryClock.cfg("fienile", "durata_secondi") > 0.0


static func v(key: String) -> float:
	return StoryClock.cfg("fienile", key)


static func duration(m) -> float:
	return v("durata_secondi") if StoryClock.on(m) else Story.BARN_TIME


static func elapsed(m) -> float:
	return maxf(0.0, duration(m) - Story.barn_t)


## 1 e 2 ondate, 3 pausa, 4 terza ondata, 5 capobranco
static func wave(m) -> int:
	var t := elapsed(m)
	if t >= v("capobranco"):
		return 5
	if t >= v("ondata3"):
		return 4
	if t >= v("pausa"):
		return 3
	return 2 if t >= v("ondata2") else 1


static func stores(m) -> int:
	return int(Story.flags(m).get(STORES, 0))


static func stores_text(m) -> String:
	var top := int(Story.flags(m).get(STORES_MAX, 0))
	return "" if top <= 0 else "SCORTE %d%%" % roundi(100.0 * stores(m) / top)


## le scorte iniziali: quelle del fienile, piu' un poco per le provviste raccolte
static func prepare(m) -> void:
	var f := Story.flags(m)
	var top := int(v("scorte")) + mini(int(v("provviste_extra_massime")), Missions._mats_total(m))
	f[STORES] = top
	f[STORES_MAX] = top
	for key in [BOSS_DEAD, FIRE, PAUSED]:
		f.erase(key)
	loss = 0.0
	dousing = 0.0
	boss = null


## l'assalto puo' cominciare? Non prima del suo minuto, anche se si e' gia' al fienile
static func time_to_start(m) -> bool:
	return not StoryClock.on(m) or StoryClock.now(m) >= StoryClock.due_at(m, "fienile")


## dall'ora dell'assalto chi non e' al fienile vede calare le scorte
static func march(m, dt: float) -> void:
	if not StoryClock.on(m) or m.state != "play" or not time_to_start(m) or Story.flags(m).has(RETRY):
		return
	_lose(m, dt / v("secondi_per_scorta_persa_da_assente"))


## il fuoco e' addossato alla parete del fienile piu' rivolta verso la camera (sud), cosi' si vede sempre
static func fire_dir(m) -> Vector2:
	var side: Vector2 = m.barn_side()
	var front := Vector2(-side.y, side.x)
	var best := side
	for d: Vector2 in [-side, front, -front]:
		if d.y > best.y:
			best = d
	return best


static func fire_pos(m) -> Vector2:
	var d := fire_dir(m)
	var wall := 3.7 if absf(d.dot(m.barn_side())) > 0.5 else 2.6      # mezza misura del granaio in quella direzione
	return (m.barn_pos as Vector2) + d * (wall + 0.9)


## quanto del fuoco e' gia' soffocato (0..1)
static func doused() -> float:
	return clampf(dousing / maxf(0.1, v("secondi_per_spegnere")), 0.0, 1.0)


## durante l'assalto; "near" = il giocatore e' abbastanza vicino da far scorrere il tempo
static func active(m, dt: float, near: bool) -> void:
	if not StoryClock.on(m) or m.state != "play":
		return
	var f := Story.flags(m)
	_ally(m)
	if not near:
		_lose(m, dt / v("secondi_per_scorta_persa_da_assente"))
		return
	var barn_at: Vector2 = (m.barn_pos as Vector2) * 16.0
	var around := 0
	for e in m.enemies:
		if is_instance_valid(e) and e.horde and e.position.distance_to(barn_at) < 11.0 * 16.0:
			around += 1
	if around >= int(v("nemici_per_assedio")):
		_lose(m, dt / v("secondi_per_scorta_persa_assediato"))
	var now_wave := wave(m)
	if now_wave == 3 and not f.has(PAUSED):      # la pausa: ci si cura e si ripara una barricata
		f[PAUSED] = true
		m.clear_horde()
		m.player.hp = minf(m.player.max_hp, m.player.hp + m.player.max_hp * 0.25)
		f[STORES] = mini(int(f[STORES_MAX]), stores(m) + 10)
		Story.say_line(m, "IL CONTADINO", "SI SONO FERMATI! BEVI QUALCOSA, IO INCHIODO LE ASSI. TORNERANNO PIU' GROSSI.")
	if now_wave >= 4 and int(f.get(FIRE, 0)) == 0:
		f[FIRE] = 1
		Story.say_line(m, "IL CONTADINO", "IL FUOCO! SUL LATO DEL FIENILE! CORRI ALLE FIAMME E RESTACI ACCANTO FINCHE' NON SI SPENGONO!")
	if int(f.get(FIRE, 0)) == 1:
		if (m.player.position / 16.0).distance_to(fire_pos(m)) < 3.5:
			dousing += dt
			if dousing >= v("secondi_per_spegnere"):
				f[FIRE] = 2
				m.popup(m.player.position + Vector2(0, -30), "FUOCO SPENTO", Color(0.7, 0.9, 1.0))
				m.snd("level")
		else:
			dousing = maxf(0.0, dousing - dt * 0.5)      # allontanandosi il fuoco riprende piano, non da capo
			_lose(m, dt / v("secondi_per_scorta_persa_fuoco"))
	if now_wave == 5 and not f.has(BOSS_DEAD):
		# se sparisce senza essere stato ucciso (morte dell'eroe, uscita dalla zona) torna
		if not is_instance_valid(boss) or not m.enemies.has(boss):
			_spawn_boss(m)


## chiamata per ogni nemico ucciso: la morte del capobranco si registra qui
static func on_kill(m, e) -> void:
	if is_instance_valid(boss) and e == boss:
		Story.flags(m)[BOSS_DEAD] = true
		boss = null


static func _spawn_boss(m) -> void:
	var pc := Vector2i((m.player.position / 16.0).floor())
	var c: Vector2i = m.free_near(pc + Vector2i(Vector2.from_angle(randf() * TAU) * 9.0))
	boss = m.spawn_enemy("goblin_boss", m.cell_pos(c), 1.5, true, Color(1.0, 0.85, 0.7))
	boss.awake = true
	boss.set_process(true)
	m.say("IL CAPOBRANCO!")
	m.snd("roar")
	m.shake(5.0)


static func _ally(m) -> void:
	if not StoryBeats.prep(m, "paesano") or (ally != null and is_instance_valid(ally)):
		return
	ally = Ally.new()
	ally.setup(m)
	ally.max_hp *= 2.5
	ally.hp = ally.max_hp
	ally.position = m.player.position + Vector2(20, 12)
	m.ents.add_child(ally)
	m.allies.append(ally)
	m.popup(m.player.position + Vector2(0, -40), "IL PAESANO SALVATO COMBATTE CON TE", Color(0.7, 1.0, 0.75))


static func _drop_ally(m) -> void:
	if ally != null and is_instance_valid(ally):
		m.allies.erase(ally)
		ally.queue_free()
	ally = null


static func _lose(m, amount: float) -> void:
	loss += amount
	if loss < 1.0:
		return
	var f := Story.flags(m)
	var gone := int(loss)
	loss -= gone
	var left := maxi(0, stores(m) - gone)
	f[STORES] = left
	if left == roundi(int(f.get(STORES_MAX, 100)) * 0.5) or left == roundi(int(f.get(STORES_MAX, 100)) * 0.2):
		m.say("LE SCORTE STANNO FINENDO: " + stores_text(m))
		m.snd("hurt")
	if left <= 0:
		fail(m)


## scorte perdute: l'assalto si ripete (l'orologio non torna indietro)
static func fail(m) -> void:
	var f := Story.flags(m)
	cleanup(m)
	if Story.barn_status(m) == "active":
		Story._restore_barn_mode(m)
	Story.barn_runtime = false
	prepare(m)
	f[RETRY] = true
	f[Story.BARN_ASSAULT] = "march"
	Story.say_line(m, "IL CONTADINO", "HANNO PORTATO VIA TUTTO... NO, ASPETTA: C'E' ANCORA IL SECONDO GRANAIO. TORNA AL FIENILE QUANDO SEI PRONTO.")
	m.save_game()


static func cleanup(m) -> void:
	m.clear_horde()
	if is_instance_valid(boss):
		m.enemies.erase(boss)
		boss.queue_free()
	boss = null
	_drop_ally(m)


## tempo scaduto: si vince solo se il capobranco e' caduto
static func won(m) -> bool:
	return not StoryClock.on(m) or Story.flags(m).has(BOSS_DEAD)


static func reward(m) -> void:
	if not StoryClock.on(m):
		return
	var top := maxi(1, int(Story.flags(m).get(STORES_MAX, 100)))
	var share := float(stores(m)) / top
	var souls := roundi(500.0 * share)
	m.player.add_souls(souls)
	m.add_item("arrosto", 1 + int(share >= 0.5) + int(share >= 0.85))
	Story.flags(m).erase(RETRY)
	Story.say_line(m, "IL CONTADINO", "ABBIAMO SALVATO %d PARTI SU CENTO. GUARDA SOPRA IL FUMO... CHE COSA SONO QUELLE LUCI?" % roundi(share * 100.0))


## chi arriva in ogni ondata
static func enemy_kind(m) -> String:
	Story.barn_horde_spawns += 1
	var n := Story.barn_horde_spawns
	match wave(m):
		2:
			if n % 8 == 0:
				return "goblin_shaman"
			if n % 5 == 0:
				return "ghoul"
		4, 5:
			if n % 10 == 0:
				return "goblin_shaman"
			if n % 5 == 0:
				return "troll" if n % 15 == 0 else "orc"
			if n % 3 == 0:
				return "ghoul"
	return Story.BARN_WEAK_ENEMIES[randi() % Story.BARN_WEAK_ENEMIES.size()]
