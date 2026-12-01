class_name ClimbBossPreview
extends RefCounted
## Catture del solo boss nella scena vera: Godot --path godot -- --campanaroshot (non salva la partita).


static func _pose(m, tower: ClimbTower, pose: String, at: float, open_face: bool, frames_count: int) -> void:
	var b: ClimbBoss = tower.rules.boss
	for i in frames_count:
		b._go(pose)
		b.state_t = at
		b.cool = 100.0
		b.open = 100.0 if open_face else 0.0
		tower.rules.h["inv"] = 2.0
		tower.main.player.hp = tower.main.player.max_hp
		await ClimbTest.frames(m, 1)


static func run(m) -> void:
	m.auto_doors = false
	await ClimbTest.frames(m, 20)
	m.build_area("world")
	m.state = "play"
	m.spawns.clear()
	var home: Vector2 = m.cell_pos(m.free_near(m.ENTR["d7"] + Vector2i(0, 9)))
	m.ensure_area(home, 2)
	m.player.position = home
	m.day_t = 0.0
	await ClimbTest.frames(m, 30)
	for foe in m.enemies.duplicate():
		if is_instance_valid(foe):
			m.enemies.erase(foe)
			foe.queue_free()
	m.spawns.clear()
	m.climb_practice_start()
	var tower = m.ufo
	if not tower is ClimbTower:
		push_error("CAMPANARO SHOT: la scalata non e' partita")
		m.get_tree().quit(1)
		return
	await ClimbTest.frames(m, 20)
	tower.rules.no_bells = true
	tower.rules.no_foes = false
	tower.rules.puzzles.solve_all()
	var b: ClimbBoss = tower.rules.boss
	await ClimbTest.place(m, tower, tower.rules.top, b.u - 40.0)
	b._go("idle")
	b.cool = 100.0
	b.open = 0.0
	tower.cam_set = false
	await _pose(m, tower, "idle", 0.0, false, 24)
	await ClimbTest.shot(m, "campanaro_veglia")
	print("CAMPANARO SHOT veglia: stato=", b.state, " vita=", b.hp)

	# Carica con il cerchio fermo sotto il punto segnato.
	tower.rules.h["u"] = b.u - 22.0
	tower.rules.h["y"] = tower.rules.floor_y(tower.rules.top, tower.rules.h["u"])
	b.attack_u = tower.rules.h["u"]
	b.attack_side = 1.0
	await _pose(m, tower, "raise", 0.62, false, 16)
	await ClimbTest.shot(m, "campanaro_alzata")
	print("CAMPANARO SHOT alzata: segno=", tower.boss_mark.visible, " braccio=", b.attack_side)

	# La mano a terra e il volto scoperto sono le due finestre usate dal giocatore.
	await _pose(m, tower, "down", 0.3, false, 12)
	await ClimbTest.shot(m, "campanaro_mano")
	await _pose(m, tower, "idle", 0.0, true, 35)
	await ClimbTest.shot(m, "campanaro_volto")

	# Battacchio alto e onda: qui si legge il ritmo del rintocco.
	await _pose(m, tower, "toll_tel", 0.7, false, 16)
	b._go("toll")
	b._toll()
	b.open = 0.0
	for i in 12:
		b._go("toll")
		b.cool = 100.0
		b.open = 0.0
		if not b.waves.is_empty():
			b.waves[0]["u"] = float(tower.rules.h["u"]) + 22.0
			b.waves[0]["delay"] = 0.0
		tower.rules.h["inv"] = 2.0
		await ClimbTest.frames(m, 1)
	await ClimbTest.shot(m, "campanaro_rintocco")
	print("CAMPANARO SHOT rintocco: onde=", b.waves.size(), " mesh boss=", tower.boss_rig.used)
	m.get_tree().quit()
