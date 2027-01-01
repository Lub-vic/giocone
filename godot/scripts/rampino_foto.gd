extends RefCounted
## Prova (--rampinofoto): la cutscene del rampino nel mondo vero, con scatti lungo la regia in user://rampino_fNN.png.
## Non salva la partita.


static func run(m) -> void:
	m.auto_doors = false
	for i in 20:
		await m.get_tree().process_frame
	m.build_area("world")
	m.state = "play"
	m.spawns.clear()
	m.enemies.clear()
	m.player.position = m.barn_pos * 16.0
	for i in 60:
		m.player.hp = m.player.max_hp
		await m.get_tree().process_frame
	for arg: String in OS.get_cmdline_user_args():      # --parte=2:0.5,2,4  una parte dell'Atto III (RampinoStoria), ferma a quegli istanti
		if arg.begins_with("--parte="):
			await _parte(m, int(arg.get_slice(":", 0).get_slice("=", 1)), arg.get_slice(":", 1))
			return
	var c := RampinoCine.play(m)
	var regia: AnimationPlayer = c.get_node("Regia")
	var n := 0
	for tt: float in [0.8, 2.5, 4.2, 5.9, 7.6, 9.3, 11.0, 12.7, 14.4, 16.0]:
		while is_instance_valid(c) and regia.is_playing() and regia.current_animation_position < tt:
			await m.get_tree().process_frame
		await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png("user://rampino_f%02d.png" % n)
		n += 1
	print("RAMPINO foto ", n)
	m.get_tree().quit(0)


static func _parte(m, quale: int, tempi: String) -> void:
	RampinoStoria.avvia(m, quale)
	var tr: SceneTree = m.get_tree()
	while not is_instance_valid(RampinoStoria.corrente._pezzo):
		await tr.process_frame
	var regia: AnimationPlayer = RampinoStoria.corrente._pezzo.get_node("Regia")
	regia.speed_scale = 0.0
	for q: String in tempi.split(","):
		regia.seek(float(q), true)
		for i in 7:
			await tr.process_frame
		await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png("user://parte%d_%05.2f.png" % [quale, float(q)])
	print("RAMPINO parte ", quale)
	tr.quit(0)
