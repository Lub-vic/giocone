class_name NecroTest
extends RefCounted
## Prova (--necrotest): abbatte alcuni nemici davanti a Vespra, tiene premuto INTERAGISCI e controlla che si rialzino,
## che combattano e che il debito cresca; scatti in user://necro_*.png. Non salva la partita.


static func run(m) -> void:
	m.auto_doors = false
	for i in 20:
		await m.get_tree().process_frame
	m.build_area("world")
	m.state = "play"
	m.persist["bosses"] = {"boss_jailer": true}
	Story.flags(m)[Story.INV] = true
	m.spawns.clear()
	m.enemies.clear()
	m.persist.erase("debito")
	m.persist.erase("debito_morti")
	var at: Vector2 = (BufereCine.ORIGINE + (m.skin as W3DSkin).world_off) * 16.0
	m.player.position = at
	m.ensure_area(at, 2)
	await _wait(m, 60)
	var errors := []
	# parlare e raccogliere hanno la precedenza sulle parole: qui non deve esserci niente da usare
	for v in m.villagers.duplicate():
		v.queue_free()
	m.villagers.clear()
	for pr in m.props.duplicate():
		if m.INTERACT.has(pr.kind) and pr.position.distance_to(at) < 200.0:
			m.props.erase(pr)
			pr.queue_free()

	# prima della svolta non succede niente
	Story.flags(m).erase(SvoltaCine.FLAG)
	_fell(m, 1)
	if not Necro.fallen.is_empty():
		errors.append("caduti anche prima della svolta")

	# quanti: secondo il livello
	var table := []
	for lv in [1, 11, 12, 18, 24, 40]:
		m.player.lv = lv
		table.append("%d->%d" % [lv, Necro.most(m)])
	print("NECRO quanti per livello: ", table)
	m.player.lv = 12                      # tre

	Story.flags(m)[SvoltaCine.FLAG] = true
	_fell(m, 5)
	await _wait(m, 20)
	await _shot(m, "0_caduti")
	print("NECRO caduti=", Necro.fallen.size(), " tasto offerto: ", m.prompt, " vicino: ", m.near_obj.kind if m.near_obj != null else "niente")
	if Necro.fallen.size() != 5 or not m.prompt.contains("RIALZA"):
		errors.append("i caduti non restano o il tasto non e' offerto")

	# un tocco non basta
	Input.action_press("interact")
	await _wait(m, 8)
	Input.action_release("interact")
	await _wait(m, 8)
	if not m.allies.is_empty():
		errors.append("basta un tocco")

	Input.action_press("interact")
	var n := 0
	while m.allies.is_empty() and n < 300:
		n += 1
		await m.get_tree().process_frame
	Input.action_release("interact")
	await _wait(m, 6)
	await _shot(m, "1_si_alzano")
	await _wait(m, 50)
	await _shot(m, "2_in_piedi")
	var debt := int(m.persist.get("debito", 0))
	print("NECRO rialzati=", m.allies.size(), " debito=", debt, " annotati=", m.persist.get("debito_morti", []))
	if m.allies.size() != 3 or debt != 3:
		errors.append("rialzati %d, debito %d" % [m.allies.size(), debt])

	# combattono dalla parte di Kilgore
	var foe: Enemy = m.spawn_enemy("zombie", at + Vector2(48, 0), 1.0, false, Color.WHITE)
	Campaign.rouse(foe)
	foe.dmg = 0.0
	var hp := foe.hp
	await _wait(m, 150)
	await _shot(m, "3_combattono")
	var hurt := not is_instance_valid(foe) or foe.dying or foe.hp < hp
	print("NECRO il nemico e' stato colpito: ", hurt)
	if not hurt:
		errors.append("gli alleati non colpiscono")
	# durano poco, e subito dopo le parole non si possono rileggere
	_fell(m, 2)
	await _wait(m, 10)
	if m.prompt.contains("RIALZA"):
		errors.append("si puo' rievocare subito")
	var f := 0
	var from := Time.get_ticks_msec()
	while not m.allies.is_empty() and f < 3000 and Time.get_ticks_msec() - from < 90000:
		f += 1
		m.player.hp = m.player.max_hp
		await m.get_tree().process_frame
	print("NECRO ricaduti: ", m.allies.is_empty(), " dopo ", (Time.get_ticks_msec() - from) / 1000, " s, attesa rimasta ", int(Necro.rest))
	if not m.allies.is_empty():
		errors.append("non ricadono")
	print("NECRO ", "TUTTO OK" if errors.is_empty() else "ERRORI: " + str(errors))
	m.get_tree().quit(0 if errors.is_empty() else 1)


static func _fell(m, n: int) -> void:
	for i in n:
		var e: Enemy = m.spawn_enemy("zombie" if i % 2 == 0 else "skeleton", m.player.position + Vector2.from_angle(TAU * i / n + 0.4) * 34.0, 1.0, false, Color.WHITE)
		e.hurt(1e6, Vector2.RIGHT, 0.0, false)


static func _wait(m, frames: int) -> void:
	for i in frames:
		m.player.hp = m.player.max_hp
		await m.get_tree().process_frame


static func _shot(m, name: String) -> void:
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://necro_%s.png" % name)
