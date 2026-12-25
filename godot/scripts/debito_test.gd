class_name DebitoTest
extends RefCounted
## Prova (--debitotest): con sei morti annotati nel debito, il Signore sveglio fa tornare i rialzati a ondate (col velo),
## ognuno una volta sola; senza debito non torna nessuno. Scatti in user://debito_*.png. Non salva la partita.


static func run(m) -> void:
	m.auto_doors = false
	for i in 20:
		await m.get_tree().process_frame
	m.build_area("world")
	m.state = "play"
	m.persist["bosses"] = {"boss_jailer": true}
	Story.flags(m)[Story.INV] = true
	Story.flags(m)[SvoltaCine.FLAG] = true
	m.spawns.clear()
	m.enemies.clear()
	var at: Vector2 = (BufereCine.ORIGINE + (m.skin as W3DSkin).world_off) * 16.0
	m.player.position = at
	m.ensure_area(at, 2)
	await _wait(m, 60)
	for v in m.villagers:      # i paesani si difendono e abbattevano i tornati prima del conto
		v.queue_free()
	m.villagers.clear()
	var errors := []

	# senza debito: niente
	m.persist.erase("debito_morti")
	m.persist.erase(Debito.PAGATO)
	var b := _signore(m, at)
	await _wait(m, int((Debito.PRIMA + 1.0) * 60.0))
	if _tornati(m) != 0:
		errors.append("tornano senza debito")
	b.queue_free()
	m.enemies.erase(b)
	await _wait(m, 5)

	m.persist["debito_morti"] = ["zombie", "skeleton", "zombie", "ghoul", "skeleton", "zombie"]
	m.persist.erase(Debito.PAGATO)
	b = _signore(m, at)
	await _wait(m, int((Debito.PRIMA + 1.0) * 60.0))
	await _shot(m, "0_prima_ondata")
	var primi := _tornati(m)
	print("DEBITO prima ondata: ", primi, " pagati: ", m.persist.get(Debito.PAGATO, 0))
	if primi != Debito.ONDATA:
		errors.append("prima ondata %d" % primi)
	for e in m.enemies.duplicate():
		if is_instance_valid(e) and e.has_meta("debito"):
			e.hurt(1e6, Vector2.RIGHT, 0.0, false)
	await _wait(m, int((Debito.OGNI + 1.0) * 60.0))
	var secondi := _tornati(m)
	print("DEBITO seconda ondata: ", secondi, " pagati: ", m.persist.get(Debito.PAGATO, 0))
	if secondi != 2:
		errors.append("seconda ondata %d" % secondi)
	for e in m.enemies.duplicate():
		if is_instance_valid(e) and e.has_meta("debito"):
			e.hurt(1e6, Vector2.RIGHT, 0.0, false)
	await _wait(m, int((Debito.OGNI + 1.0) * 60.0))
	if _tornati(m) != 0:
		errors.append("tornano due volte")
	if not Necro.fallen.is_empty():
		errors.append("i tornati si possono rialzare ancora")
	print("DEBITO ", "TUTTO OK" if errors.is_empty() else "ERRORI: " + str(errors))
	m.get_tree().quit(0 if errors.is_empty() else 1)


static func _signore(m, at: Vector2) -> Enemy:
	var b: Enemy = m.spawn_enemy(Debito.BOSS, at + Vector2(0, -120), 1.0, false, Color.WHITE)
	Campaign.rouse(b)
	b.dmg = 0.0
	b.speed = 0.0
	b.max_hp = 1e7
	b.hp = 1e7
	b.cd = 9999.0
	return b


static func _tornati(m) -> int:
	var n := 0
	for e in m.enemies:
		if is_instance_valid(e) and e.has_meta("debito") and not e.dying:
			n += 1
	return n


static func _wait(m, frames: int) -> void:
	for i in frames:
		m.player.hp = m.player.max_hp
		for e in m.enemies:
			if is_instance_valid(e) and e.has_meta("debito"):
				e.dmg = 0.0
		await m.get_tree().process_frame


static func _shot(m, name: String) -> void:
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://debito_%s.png" % name)
