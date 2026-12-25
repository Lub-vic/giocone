extends RefCounted
## Prova (--canetest): alla vetta gelata parte la cutscene del cane e dell'uomo in pelliccia, poi si passa in prima persona: un
## colpo a vuoto, uno al corpo, uno alla testa (uccide), il cane torna e la scena si chiude. Scatti in user://cane_*.png.
## Non salva la partita.

var _ok := true


static func frames(m, n: int) -> void:
	for i in n:
		m.player.hp = m.player.max_hp
		await m.get_tree().process_frame


static func _cine(sk: W3DSkin) -> Node3D:
	for c in sk.vp.get_children():
		if c.name == "Cane" and not c.is_queued_for_deletion():
			return c
	return null


static func _shot(m, tag: String) -> void:
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://cane_%s.png" % tag)


static func _check(ok: bool, txt: String) -> bool:
	print("CANE ", "ok      " if ok else "ERRORE  ", txt)
	return ok


## mira al punto (altezza h sopra i piedi) dell'uomo
static func _mira(c: Node3D, h: float) -> void:
	var g: Vector3 = (c.get_node("Uomo") as Node3D).global_position + Vector3(0, h, 0)
	var d: Vector3 = c.to_local(g) - Vector3(0, 1.7, 0)
	c.yaw = atan2(-d.x, -d.z)
	c.pitch = atan2(d.y, Vector2(d.x, d.z).length())


static func run(m) -> void:
	var tutto := true
	m.auto_doors = false
	await frames(m, 20)
	m.build_area("world")
	m.state = "play"
	m.persist["bosses"] = {"boss_jailer": true}
	Story.flags(m)[Story.ESCAPE_INTRO] = true      # le luci sul villaggio sono gia' passate: non devono partire qui sopra
	Story.flags(m).erase("cane_vetta")
	m.spawns.clear()
	m.enemies.clear()
	m.player.position = (Vector2(m.SEEDS[5]) + Vector2(10, 8)) * 16.0
	m.player.face = Vector2(0, -1)
	m.ensure_area(m.player.position, 2)
	await frames(m, 120)
	var sk: W3DSkin = m.skin
	var c: Node3D = (load("res://scripts/cane_cine.gd") as GDScript).play(m, Callable())
	tutto = _check(c != null, "la scena parte alla vetta gelata") and tutto
	if c == null:
		m.get_tree().quit(1)
		return
	var regia: AnimationPlayer = c.get_node("Regia")
	var t0 := Time.get_ticks_msec()
	while not regia.is_playing() and Time.get_ticks_msec() - t0 < 30000:
		await m.get_tree().process_frame
	regia.pause()
	for j in [1.0, 2.5, 3.6, 4.8, 5.8, 6.4, 6.9, 7.7, 8.4, 9.2, 10.0, 10.9, 12.0, 13.3, 14.7, 16.0]:
		regia.seek(j, true)
		await frames(m, 14)
		await _shot(m, "scena_%d" % int(j * 10))
	regia.play()
	regia.seek(regia.current_animation_length - 0.2, true)
	t0 = Time.get_ticks_msec()
	while regia.current_animation != "arriva" and Time.get_ticks_msec() - t0 < 10000:
		await m.get_tree().process_frame
	for j in [0.9, 1.5, 2.2, 2.9, 3.8]:
		while regia.current_animation == "arriva" and regia.current_animation_position < j:
			await m.get_tree().process_frame
		await _shot(m, "arriva_%d" % int(j * 10))
	while c.fase != "tiro" and Time.get_ticks_msec() - t0 < 10000:
		await m.get_tree().process_frame
	var h: Vector3 = (c.get_node("Husky") as Node3D).position
	tutto = _check((c.get_node("Husky") as Node3D).visible and h.length() < 3.5 and c.vita == 3, "il cane e' gia' accanto a Kilgore prima dello scontro (%.1f m)" % h.length()) and tutto
	tutto = _check(c.fase == "tiro", "finita la regia si passa alla mira in prima persona") and tutto
	await frames(m, 20)
	await _shot(m, "tiro_inizio")
	_mira(c, 1.2)
	c.mira_forzata = true
	await m.get_tree().create_timer(0.5).timeout
	tutto = _check(c.mira > 0.95 and (c.get_node("Rig/Camera") as Camera3D).fov < 45.0, "mirando l'inquadratura si stringe") and tutto
	await _shot(m, "tiro_mira")
	# colpo a vuoto: alto sopra l'uomo
	c.pitch += 0.4
	c._arma_t = 0.0
	tutto = _check(not c.spara(), "un colpo fuori bersaglio non colpisce") and tutto
	# corpo
	_mira(c, 1.0)
	await frames(m, 6)
	c._arma_t = 0.0
	tutto = _check(c.spara() and c.vita == 2, "un colpo al corpo toglie una vita (vita %d)" % c.vita) and tutto
	await frames(m, 8)
	await _shot(m, "tiro_colpito")
	# l'uomo spara vicino a Kilgore
	var subiti: int = c.colpi_subiti
	c._uomo_t = 0.01
	await frames(m, 6)
	tutto = _check(c.colpi_subiti == subiti + 1, "l'uomo risponde con un colpo vicino") and tutto
	await _shot(m, "tiro_colpo_vicino")
	# testa: uccide
	_mira(c, 1.62)
	c._arma_t = 0.0
	tutto = _check(c.spara() and c.vita <= 0, "un colpo alla testa vale due e lo uccide") and tutto
	await frames(m, 50)
	await _shot(m, "caduto")
	tutto = _check(c.fase == "caduto" or c.fase == "cane", "l'uomo cade") and tutto
	t0 = Time.get_ticks_msec()
	while c.fase != "cane" and Time.get_ticks_msec() - t0 < 8000:
		await m.get_tree().process_frame
	await m.get_tree().create_timer(1.2).timeout
	await _shot(m, "cane_arriva")
	await m.get_tree().create_timer(1.8).timeout
	await _shot(m, "cane_fermo")
	await m.get_tree().create_timer(1.5).timeout
	await _shot(m, "cane_guarda")
	t0 = Time.get_ticks_msec()
	while _cine(sk) != null and Time.get_ticks_msec() - t0 < 20000:
		await m.get_tree().process_frame
	await frames(m, 20)
	tutto = _check(_cine(sk) == null, "la scena si chiude") and tutto
	tutto = _check(m.state == "play", "il gioco e' tornato (stato %s)" % m.state) and tutto
	tutto = _check(str(Story.flags(m).get("cane_vetta", "")) == "salvato", "segnato come salvato") and tutto
	var dog = CaneAlleato.cane
	tutto = _check(dog != null and m.allies.has(dog) and dog.position.distance_to(m.player.position) < 12.0 * 16.0, "il cane segue Kilgore nel mondo") and tutto
	await frames(m, 40)
	await _shot(m, "alleato")
	CaneAlleato.reset()

	# colpi vicini: dopo sei si ricomincia dalla mira senza morire
	Story.flags(m).erase("cane_vetta")
	m.state = "play"
	c = (load("res://scripts/cane_cine.gd") as GDScript).play(m, Callable())
	regia = c.get_node("Regia")
	t0 = Time.get_ticks_msec()
	while not regia.is_playing() and Time.get_ticks_msec() - t0 < 30000:
		await m.get_tree().process_frame
	regia.seek(regia.current_animation_length - 0.2, true)
	while c.fase != "tiro" and Time.get_ticks_msec() - t0 < 46000:
		await m.get_tree().process_frame
	var tentativi: int = c.tentativi
	for i in c.COLPI_PER_PERDERE:
		c._uomo_spara()
	tutto = _check(c.tentativi == tentativi + 1 and c.colpi_subiti == 0 and c.vita == c.VITE_UOMO, "dopo troppi colpi vicini si ricomincia, senza morire") and tutto
	c._chiudi()
	await frames(m, 20)
	print("CANE ESITO=", "OK" if tutto else "ERRORE")
	m.get_tree().quit(0 if tutto else 1)
