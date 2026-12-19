extends RefCounted
## Clip per la promozione (--promoclip=campana|combattimento): da registrare con --write-movie. Non salva la partita.
## Uso: godot --path godot --resolution 1280x720 --fixed-fps 30 --write-movie <file.avi> -- --promoclip=combattimento


static func run(m, quale: String) -> void:
	m.auto_doors = false
	for i in 20:
		await m.get_tree().process_frame
	m.build_area("world")
	m.state = "play"
	m.spawns.clear()
	m.enemies.clear()
	for i in 60:
		await m.get_tree().process_frame
	if quale == "campana":
		await _campana(m)
	else:
		await _combattimento(m)
	m.get_tree().quit()


static func _campana(m) -> void:
	var at := CampanaCine.centro_torre(m)
	var verso := Vector2(1, 1).normalized()
	m.player.position = (at - verso * 60.0) * 16.0
	m.ensure_area(m.player.position, 2)
	for i in 120:
		CampanaCine.prepara(m)
		await m.get_tree().process_frame
	var c: CampanaCine = CampanaCine.play(m, Callable())
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(c) and not c.is_queued_for_deletion() and Time.get_ticks_msec() - t0 < 120000:
		await m.get_tree().process_frame
	for i in 30:
		await m.get_tree().process_frame


static func _combattimento(m) -> void:
	var p: Player = m.player
	p.max_hp = 99999.0
	p.hp = 99999.0
	p.lv = 18
	p.known = ["dardo", "nova", "fulmine", "gelo"]
	p.spells = ["dardo", "fulmine", "nova"]
	p.ensure_slot3()
	p.mana = 999.0
	var tipi := ["skeleton", "goblin"]
	var durata := 24.0
	var t := 0.0
	var prossima := 0.0
	var giro := 0
	while t < durata:
		if m.enemies.size() < 5:
			for k in 5:
				var a := TAU * float(k) / 5.0 + float(giro)
				var e: Enemy = m.spawn_enemy(tipi[(k + giro) % 2], p.position + Vector2(cos(a), sin(a)) * 150.0, 1.0, false, Color.WHITE)
				e.awake = true
		p.mana = 999.0
		if t >= prossima:
			var vicino: Node2D = null
			var dmin := 1e9
			for e in m.enemies:
				if is_instance_valid(e):
					var d := p.position.distance_to(e.position)
					if d < dmin:
						dmin = d
						vicino = e
			if vicino != null:
				p.face = (vicino.position - p.position).normalized()
				p.spell_cd = [0.0, 0.0, 0.0]
				p.cast(giro % 3)
				giro += 1
			prossima = t + 0.5
		await m.get_tree().process_frame
		t += 1.0 / 30.0
