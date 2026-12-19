class_name CaneAlleatoTest
extends RefCounted
## Prova (--canealleatotest): il cane della vetta segue Kilgore, morde e assimila, sparisce se lontano e ricompare,
## e chiusa la seconda frattura se ne va per sempre. Scatti in user://canealleato_*.png. Non salva la partita.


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
	m.persist.erase(CaneAlleato.ASSIMILATI)
	var at: Vector2 = (BufereCine.ORIGINE + (m.skin as W3DSkin).world_off) * 16.0
	m.player.position = at
	m.player.face = Vector2(0, -1)
	m.ensure_area(at, 2)
	await _wait(m, 60)
	var errors := []

	Story.flags(m).erase(CaneAlleato.FLAG)
	await _wait(m, 10)
	if CaneAlleato.cane != null:
		errors.append("c'e' un cane prima della vetta")

	Story.flags(m)[CaneAlleato.FLAG] = "salvato"
	CaneAlleato.dopo_la_scena(m, at + Vector2(30, 10))
	await _wait(m, 20)
	if CaneAlleato.cane == null or not m.allies.has(CaneAlleato.cane):
		errors.append("il cane non c'e' dopo la scena")
	# segue: Kilgore cammina, il cane gli resta vicino
	for i in 120:
		m.player.position += Vector2(1.2, 0)
		await _wait(m, 1)
	await _shot(m, "0_segue")
	var gap := CaneAlleato.cane.position.distance_to(m.player.position) if CaneAlleato.cane != null else 9999.0
	print("CANE distanza dopo la camminata: ", int(gap / 16.0), " celle")
	if gap > 60.0:
		errors.append("non segue (%d px)" % int(gap))

	# morde e, col colpo finale, a volte assimila
	var morsi := 0
	var presi := 0
	for k in 8:
		var foe: Enemy = m.spawn_enemy("zombie", m.player.position + Vector2(0, -40), 1.0, false, Color.WHITE)
		Campaign.rouse(foe)
		foe.dmg = 0.0
		foe.speed = 0.0
		var hp0 := foe.hp
		var f := 0
		while is_instance_valid(foe) and not foe.dying and f < 400:
			f += 1
			await _wait(m, 1)
		if not is_instance_valid(foe) or foe.dying or foe.hp < hp0:
			morsi += 1
		if k == 1:
			await _shot(m, "1_morde")
	presi = (m.persist.get(CaneAlleato.ASSIMILATI, []) as Array).size()
	print("CANE nemici finiti: ", morsi, "/8, assimilati: ", presi)
	if morsi < 6:
		errors.append("morde poco (%d/8)" % morsi)

	# segnali: una scossa e uno sguardo fisso si vedono
	if CaneAlleato.cane != null:
		CaneAlleato.cane.scossa = 1.0
		await _wait(m, 8)
		await _shot(m, "2_scossa")
		CaneAlleato.cane.fissa = 2.0
		CaneAlleato.cane.fissa_dir = Vector2(1, 0)
		await _wait(m, 30)
		await _shot(m, "3_fissa")

	# abbattuto non muore: sparisce, poi ricompare
	if CaneAlleato.cane != null:
		CaneAlleato.cane.hurt(1e6)
	await _wait(m, 4)
	if CaneAlleato.cane != null:
		errors.append("abbattuto, resta")
	CaneAlleato.via_t = 0.5
	await _wait(m, 60)
	if CaneAlleato.cane == null:
		errors.append("non ricompare")
	else:
		print("CANE ricompare a ", int(CaneAlleato.cane.position.distance_to(m.player.position) / 16.0), " celle")
		await _shot(m, "4_ricompare")

	# troppo lontano: sparisce
	if CaneAlleato.cane != null:
		CaneAlleato.cane.position = m.player.position + Vector2(CaneAlleato.LONTANO + 50.0, 0)
		await _wait(m, 3)
		if CaneAlleato.cane != null:
			errors.append("lontano, resta")

	# una frattura chiusa non basta, due si'
	CaneAlleato.via_t = 0.1
	m.persist["bosses"]["boss_hanged"] = true
	await _wait(m, 30)
	if CaneAlleato.stato(m) != "salvato" or CaneAlleato.cane == null:
		errors.append("se ne va dopo una frattura sola")
	m.persist["bosses"]["boss_yeti"] = true
	await _wait(m, 30)
	await _shot(m, "5_se_ne_va")
	await _wait(m, 200)
	print("CANE stato dopo due fratture: ", CaneAlleato.stato(m), " ancora in giro: ", CaneAlleato.cane != null)
	if CaneAlleato.stato(m) != "andato" or CaneAlleato.cane != null:
		errors.append("non se ne va dopo due fratture")
	for a in m.allies:
		if a is CaneAlleato and is_instance_valid(a) and not a.is_queued_for_deletion():
			errors.append("resta fra gli alleati")
	print("CANE ALLEATO ", "TUTTO OK" if errors.is_empty() else "ERRORI: " + str(errors))
	m.get_tree().quit(0 if errors.is_empty() else 1)


static func _wait(m, frames: int) -> void:
	for i in frames:
		m.player.hp = m.player.max_hp
		await m.get_tree().process_frame


static func _shot(m, name: String) -> void:
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://canealleato_%s.png" % name)
