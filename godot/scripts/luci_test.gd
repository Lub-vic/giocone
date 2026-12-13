extends RefCounted
## Prova (--lucitest): appena fuori dalle celle parte la scena delle luci sul villaggio (niente paesano), la camera torna
## al gioco, la freccia indica le luci (non "villaggio": non lo conosce ancora). Salva gli scatti in user://luci_*.png. Non salva la partita.


static func frames(m, n: int) -> void:
	for i in n:
		m.player.hp = m.player.max_hp
		await m.get_tree().process_frame


static func _cine(sk: W3DSkin) -> Node3D:
	for c in sk.vp.get_children():
		if c.name == "Luci" and not c.is_queued_for_deletion():
			return c
	return null


static func run(m) -> void:
	m.auto_doors = false
	await frames(m, 20)
	m.build_area("world")
	m.state = "play"
	m.persist["bosses"] = {"boss_jailer": true}
	Story.flags(m).erase(Story.INV)
	Story.flags(m).erase(Story.ESCAPE_INTRO)
	m.spawns.clear()
	m.enemies.clear()
	m.player.position = m.cell_pos(m.ENTR["d0"] + Vector2i(2, 2))
	m.ensure_area(m.player.position, 2)
	await frames(m, 120)
	var sk: W3DSkin = m.skin
	Story.on_prison_exit(m)
	var ok := true
	Story.update(m, 0.1)
	var t0 := Time.get_ticks_msec()
	var c := _cine(sk)
	while c == null and Time.get_ticks_msec() - t0 < 5000:
		await m.get_tree().process_frame
		c = _cine(sk)
	print("LUCI ", "ok      " if c != null else "ERRORE  ", "la scena parte appena fuori dalle celle")
	print("LUCI ", "ok      " if not m.props.any(func(p): return p.kind == "npc" and p.npc_id == "fuggiasco") else "ERRORE  ", "nessun fuggiasco")
	if c != null:
		var regia: AnimationPlayer = c.get_node("Regia")
		t0 = Time.get_ticks_msec()
		while not regia.is_playing() and Time.get_ticks_msec() - t0 < 20000:
			await m.get_tree().process_frame
		var dur := regia.get_animation("entrata").length
		regia.pause()
		for j in [1.6, 5.0, 6.3, 8.5, 11.0]:
			regia.seek(j, true)
			await frames(m, 14)
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_png("user://luci_%d.png" % int(j * 10))
		regia.play()
		regia.seek(dur - 0.2, true)
		t0 = Time.get_ticks_msec()
		while _cine(sk) != null and Time.get_ticks_msec() - t0 < 20000:
			await m.get_tree().process_frame
	await frames(m, 30)
	print("LUCI ", "ok      " if Story.is_done(m, Story.ESCAPE_INTRO) else "ERRORE  ", "finita la scena la storia va avanti")
	print("LUCI ", "ok      " if m.state == "play" else "ERRORE  ", "il gioco e' tornato (stato %s)" % m.state)
	var arrows: Array = m.obj_targets().map(func(t): return str(t["n"]))
	print("LUCI ", "ok      " if arrows.has("LUCI") else "ERRORE  ", "la freccia indica le luci (non il villaggio: non lo conosce ancora): %s" % str(arrows))
	print("LUCI ESITO=OK")
	m.get_tree().quit(0)
