extends RefCounted
## Ripresa nel gioco di un boss: passo, attacchi, cambio di fase, morte. Un fotogramma ogni trentesimo.
## Uso: godot --fixed-fps 30 --audio-driver Dummy --path godot -- --bossfilm=boss_jailer  ->  user://boss_film/f_0000.jpg


static func run(m, kind: String) -> void:
	DirAccess.make_dir_recursive_absolute("user://boss_film")
	for f in DirAccess.get_files_at("user://boss_film"):
		DirAccess.remove_absolute("user://boss_film/" + f)
	for i in 40:
		await m.get_tree().process_frame
	m.state = "play"
	m.player.max_hp = 99999.0
	m.player.hp = 99999.0
	for e in m.enemies.duplicate():
		m.enemies.erase(e)
		e.queue_free()
	m.settings["tilt"] = 1      # nei sotterranei e' il massimo che il gioco permette
	var qui: Vector2 = m.free_near_pos(m.player.position + Vector2(30, 0)) if m.has_method("free_near_pos") else m.player.position + Vector2(30, 0)
	var b: Enemy = m.spawn_enemy(kind, qui + Vector2(-62, 0), 1.0, false, Color.WHITE)
	b.awake = true
	b.set_process(true)
	b.max_hp = 3000.0
	b.hp = 3000.0
	m.hud.visible = false
	var n := 0
	var morto := -1
	var furie := 0
	for i in 420:
		m.player.position = qui
		m.player.hp = m.player.max_hp
		for e in m.enemies.duplicate():      # niente rinforzi in mezzo
			if e != b:
				m.enemies.erase(e)
				e.queue_free()
		if is_instance_valid(b) and not b.dying:
			if i == 90:
				b.hp = b.max_hp * 0.5
			if i == 270:
				b.hp = 1.0
				b.hurt(50.0, Vector2.DOWN, 0.0, false)
				morto = i
			elif b.furia_t > 0.0:
				furie += 1
		await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_jpg("user://boss_film/f_%04d.jpg" % n, 0.9)
		n += 1
		await m.get_tree().process_frame
	var resta := 0
	for k in m.skin.dyn:
		if str(k).begins_with("caduto_"):
			resta += 1
			var ap: AnimationPlayer = (m.skin.dyn[k]["node"] as Node3D).find_child("Mosse", true, false)
			print("BOSS FILM caduto: ", ap.current_animation, " / ", ap.assigned_animation, " ", ap.current_animation_position if ap.is_playing() else -1.0)
	print("BOSS FILM fotogrammi=", n, " furia=", furie, " morto a ", morto, " corpi a terra=", resta, " ", "OK" if resta == 1 and furie > 0 else "PROBLEMA")
	m.get_tree().quit()
