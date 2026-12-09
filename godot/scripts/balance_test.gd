class_name BalanceTest
extends RefCounted
## Prova di sviluppo (--balancetest): cosa puo' uscire dal Cronotone e cosa si puo' forgiare a ogni grado di storia.


static func run(m) -> void:
	var errors: Array[String] = []
	for i in 5:
		await m.get_tree().process_frame
	seed(1234)
	for mode in [0, 1, 2, 3, "singolarita"]:
		var sing: bool = mode is String
		Chrono.story_tier = 0 if sing else int(mode)
		Chrono.singularity = sing
		var seen := {}
		for k in 6000:
			var r := Chrono.roll(30, k % 4)        # livello alto: resta solo il limite della storia
			seen["%s:%s" % [r["cls"], r["id"]]] = true
			if str(r["cls"]) == "gun" and not Chrono.gun_allowed(r["id"]):
				errors.append("arma fuori grado %s a %s" % [r["id"], str(mode)])
			if str(r["cls"]) == "jackpot" and not Chrono.jackpot_allowed(r["id"]):
				errors.append("alleato fuori grado %s a %s" % [r["id"], str(mode)])
			if sing and str(r["cls"]) == "junk":
				errors.append("materiale da forgia durante la singolarita'")
		var guns: Array = seen.keys().filter(func(x): return x.begins_with("gun:"))
		var allies: Array = seen.keys().filter(func(x): return x.begins_with("jackpot:"))
		var forgeable: Array = Chrono.JUNK.keys().filter(func(id): return Chrono.forge_tier(id) <= Chrono.story_tier)
		print("BILANCIO grado ", mode, ": armi=", guns.size(), " alleati=", allies.size(), " ricette anacronistiche=", forgeable.size(), "/", Chrono.JUNK.size())
	Chrono.story_tier = 3
	Chrono.singularity = false
	var total := 0
	var line := ""
	for lv in range(1, 10):
		total += Upgrades.cost(lv)
		if lv + 1 in [3, 6, 10]:
			line += " livello %d=%d istanti in totale;" % [lv + 1, total]
	print("BILANCIO costi:", line)
	await _locks(m, errors)
	await _throw(m, errors)
	print("BILANCIO ESITO=", "OK" if errors.is_empty() else "FALLITO " + str(errors.slice(0, 5)))
	m.get_tree().quit(0 if errors.is_empty() else 1)


static func _throw(m, errors: Array[String]) -> void:
	m.state = "play"
	var pl: Player = m.player
	pl.lock = null
	var aim_setting := "aim_manual_pad" if m.use_pad else "aim_manual"
	var aim_was_manual: bool = bool(m.settings[aim_setting])
	m.settings[aim_setting] = true
	var target: Vector2 = pl.position + Vector2(180.0, 0.0)
	pl.aim_world = target
	var near_a: Enemy = m.spawn_enemy("troll", target + Vector2(18.0, 0.0))
	var near_b: Enemy = m.spawn_enemy("troll", target + Vector2(52.0, 0.0))
	var far: Enemy = m.spawn_enemy("troll", target + Vector2(180.0, 0.0))
	for e in [near_a, near_b, far]:
		e.hp = 100000.0
		e.max_hp = e.hp
	var hp_a := near_a.hp
	var hp_b := near_b.hp
	var hp_far := far.hp
	var items_before := int(pl.items.get("fumo", 0))
	var chrono_before := pl.chrono
	var bubble := ChronoBubble.spawn(m, {"cls": "use", "id": "fumo"}, false)
	m.active_chrono_bubble = bubble
	pl.lock = near_a
	if not bubble.can_throw():
		errors.append("la finestra di lancio non si apre appena compare la bolla")
	bubble.t = ChronoBubble.T_OPEN * 0.8
	if not m.can_throw_chrono_bubble():
		errors.append("la finestra di lancio non si apre")
	Input.action_press("summon")
	await m.get_tree().process_frame
	await m.get_tree().process_frame
	Input.action_release("summon")
	if not bubble.thrown:
		errors.append("il secondo input del giocatore non lancia l'oggetto")
	if pl.chrono != chrono_before:
		errors.append("il lancio addebita una seconda evocazione")
	bubble._process(bubble.throw_duration + 0.01)
	if not bubble.impacting:
		errors.append("l'oggetto non raggiunge la fase d'impatto")
	if near_a.hp >= hp_a or near_b.hp >= hp_b or near_a.slow_t <= 0.0 or near_b.slow_t <= 0.0:
		errors.append("l'impatto non danneggia e rallenta i nemici nell'area")
	if far.hp != hp_far or far.slow_t > 0.0:
		errors.append("l'impatto colpisce nemici fuori raggio")
	if int(pl.items.get("fumo", 0)) != items_before:
		errors.append("l'oggetto lanciato finisce anche nell'inventario")
	m.settings[aim_setting] = aim_was_manual
	var exile_probe: Enemy = m.spawn_enemy("skeleton", target + Vector2(-125.0, 0.0))
	var previous_ids := {}
	for e in m.enemies:
		previous_ids[e.get_instance_id()] = true
	if not Chrono._exile_enemy(m, exile_probe, true, 0.05):
		errors.append("un nemico normale non puo' essere scagliato nel tempo")
	if m.enemies.has(exile_probe) or not exile_probe.is_queued_for_deletion():
		errors.append("il nemico scagliato non viene rimosso definitivamente")
	await m.get_tree().create_timer(0.1).timeout
	var future_probe: Enemy
	for e in m.enemies:
		if e.future_armed and not previous_ids.has(e.get_instance_id()):
			future_probe = e
			break
	if future_probe == null or future_probe.kind != "skeleton" or not future_probe.armed:
		errors.append("il ritorno dal futuro non porta una pistola laser")
	var boss_probe: Enemy = m.spawn_enemy("boss_jailer", target + Vector2(-155.0, 0.0))
	var champ_probe: Enemy = m.spawn_enemy("berserker", target + Vector2(-185.0, 0.0))
	if Chrono._exile_enemy(m, boss_probe, true) or Chrono._exile_enemy(m, champ_probe, true):
		errors.append("un boss o mini boss viene scagliato in un'altra epoca")
	m.active_chrono_bubble = null
	bubble.free()
	for e in [near_a, near_b, far, future_probe, boss_probe, champ_probe]:
		if is_instance_valid(e):
			m.enemies.erase(e)
			if not e.is_queued_for_deletion():
				e.free()
	var exile_group: Array[Enemy] = []
	for i in 8:
		var e: Enemy = m.spawn_enemy("skeleton", target + Vector2(12.0 + i * 3.0, 0.0))
		e.hp = 100000.0
		e.max_hp = e.hp
		exile_group.append(e)
	seed(1234)
	Chrono.throw_impact(m, target, Color.WHITE)
	var exiled := 0
	for e in exile_group:
		if not m.enemies.has(e) or e.is_queued_for_deletion():
			exiled += 1
	if exiled != exile_group.size():
		errors.append("l'impatto non esilia tutti i nemici normali nel gruppo di prova")
	for e in exile_group:
		if is_instance_valid(e) and not e.is_queued_for_deletion():
			m.enemies.erase(e)
			e.free()
	var junk_bubble := ChronoBubble.spawn(m, {"cls": "junk", "id": "tostapane"}, false)
	if not junk_bubble.can_throw() or not junk_bubble.try_throw():
		errors.append("la finestra di lancio esclude gli oggetti da forgia o si apre troppo tardi")
	junk_bubble.free()


## i due lucchetti temporali: chiusi senza evocazione, aperti con un'evocazione qualsiasi
static func _locks(m, errors: Array[String]) -> void:
	m.build_area("world")
	m.persist["bosses"]["boss_jailer"] = true
	Story.flags(m)[Story.INV] = true
	Story.flags(m)[Story.CHRONO] = true
	for i in 10:
		m.state = "play"
		await m.get_tree().process_frame
	if not TemporalLocks.door_sealed(m, "d1"):
		errors.append("la cripta non e' sigillata")
	m.player.chrono = 0.0
	TemporalLocks.touch_door(m)
	if m.player.chrono < Chrono.COST:
		errors.append("la carica per il sigillo non e' garantita")
	m.player.position = m.cell_pos(m.ENTR["d1"]) + Vector2(0, 150)
	m.state = "play"
	TemporalLocks.on_summon(m)
	if not TemporalLocks.door_sealed(m, "d1"):
		errors.append("il sigillo si spezza anche da lontano")
	m.player.position = m.cell_pos(m.ENTR["d1"]) + Vector2(0, 24)
	m.state = "play"
	m.summon()
	if TemporalLocks.door_sealed(m, "d1"):
		errors.append("evocando accanto il sigillo resta")
	var boss: Enemy = m.spawn_enemy("boss_wraith", m.player.position + Vector2(60, 0), 1.0, false, Color.WHITE)
	boss.awake = true
	if boss.shield_state != 1:
		errors.append("il custode non ha lo scudo")
	var before := boss.hp
	boss.hurt(200.0, Vector2.RIGHT, 0.0, false)
	var through := before - boss.hp
	TemporalLocks.boss_tick(boss, 0.1)
	if m.player.chrono < Chrono.COST:
		errors.append("la carica per lo scudo non e' garantita")
	TemporalLocks.on_summon(m)
	before = boss.hp
	boss.hurt(200.0, Vector2.RIGHT, 0.0, false)
	var open := before - boss.hp
	if not (boss.shield_state == 2 and open > through * 4.0):
		errors.append("lo scudo non cade: %.0f / %.0f" % [through, open])
	TemporalLocks.boss_tick(boss, TemporalLocks.SHIELD_DOWN + 1.0)
	if boss.shield_state != 1 or m.player.chrono < Chrono.COST:
		errors.append("lo scudo non si riforma con la carica garantita")
	print("BILANCIO lucchetti: danno con scudo=", int(through), " senza scudo=", int(open), " vita custode=", int(boss.max_hp))
