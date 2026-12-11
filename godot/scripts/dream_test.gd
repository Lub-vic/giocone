class_name DreamTest
extends RefCounted
## Prova (--sognotest): riposa a un falo' vero e controlla che il messaggio arrivi, che un tasto premuto di sfuggita non
## lo salti, che alla fine ci si svegli e che il successivo aspetti la sua tappa. Poi gira la ripresa completa e salva
## gli scatti in user://sogno_*.png. Non salva la partita.

static var errors: Array[String] = []


static func check(ok: bool, what: String) -> void:
	if not ok:
		errors.append(what)
	print("SOGNO ", "ok      " if ok else "ERRORE  ", what)


static func frames(m, n: int) -> void:
	for i in n:
		m.player.hp = m.player.max_hp
		await m.get_tree().process_frame


static func _tv(sk: W3DSkin) -> LoggiaCine:
	for c in sk.vp.get_children():
		if c is LoggiaCine and not c.is_queued_for_deletion():
			return c
	return null


static func tv_end(m, sk: W3DSkin, limit_s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while _tv(sk) != null and Time.get_ticks_msec() - t0 < limit_s * 1000.0:
		await m.get_tree().process_frame


static func run(m) -> void:
	errors.clear()
	m.auto_doors = false
	await frames(m, 20)
	m.build_area("world")
	m.state = "play"
	m.persist["bosses"] = {"boss_jailer": true}
	m.persist.erase(W3DDream.SEEN)
	m.persist.erase("journey")
	Story.flags(m).erase(Story.INV)
	m.spawns.clear()
	m.enemies.clear()
	var fire: Prop = null
	m.ensure_area(m.cell_pos(m.SEEDS[0] + Story.FIRE_OFF), 2)
	for p in m.props:
		if p.kind == "bonfire" and Vector2(p.cell).distance_to(Vector2(m.SEEDS[0] + Story.FIRE_OFF)) < 3.0:
			fire = p
	m.player.position = m.cell_pos(m.SEEDS[0] + Vector2i(3, 2))
	await frames(m, 120)
	var sk: W3DSkin = m.skin
	check(fire != null, "il falo' del villaggio c'e'")
	check(W3DDream.pending(m) == 0, "a villaggio invaso nessun messaggio")
	Story.flags(m)[Story.INV] = true
	check(W3DDream.pending(m) == 1, "villaggio libero: il primo messaggio e' in attesa")
	var home: Vector2 = m.player.position
	m.rest(fire)
	var t0 := Time.get_ticks_msec()
	while _tv(sk) == null and Time.get_ticks_msec() - t0 < 15000:
		await m.get_tree().process_frame
	var tv := _tv(sk)
	check(tv != null and tv.anim == "puntata_1", "riposando parte la prima puntata del televisore")
	await tv_end(m, sk, 60.0)
	await frames(m, 150)
	check(_tv(sk) == null and int(m.persist.get(W3DDream.SEEN, 0)) == 1, "finito il primo messaggio resta segnato")
	check(m.state == "menu" and m.fade.color.a < 0.1, "ci si sveglia al falo' (stato %s)" % m.state)
	check(m.player.position.distance_to(home) < 4.0, "l'eroe non si e' mosso")
	check(sk.cam.projection == Camera3D.PROJECTION_ORTHOGONAL or sk.cam.rotation_degrees.x < -80.0, "la camera del gioco e' tornata")
	check(W3DDream.pending(m) == 0, "senza altre tappe il secondo non arriva")
	m.state = "play"
	m.persist["journey"] = Missions.RADURA_STAGE + 1
	check(W3DDream.pending(m) == 0, "subito dopo il primo, anche con la tappa giusta, il secondo non arriva: sono radi")
	m.persist["play_t"] = float(m.persist.get(W3DDream.SEEN_AT, 0.0)) + 24.0 * 60.0
	check(W3DDream.pending(m) == 0, "a 24 minuti e' ancora presto")
	m.persist["play_t"] = float(m.persist[W3DDream.SEEN_AT]) + 26.0 * 60.0
	check(W3DDream.pending(m) == 2, "passato il tempo, dopo la radura arriva il secondo")
	m.persist["journey"] = Missions.BARN_STAGE + 1
	check(W3DDream.pending(m) == 0, "dopo il solo fienile il secondo non arriva piu'")
	m.persist["journey"] = m.JOURNEY_N
	for row: Array in [[3, "a2_fuga", "a3_anziano"], [4, "a3_colosso", "a4_anziano"], [5, "a4_fratture", "a4_relitto"], [6, "a5_anziano", "a5_sogno"]]:
		m.persist[W3DDream.SEEN] = int(row[0]) - 1
		m.persist[Campaign.STEP] = W3DDream._act_index(str(row[1]))
		check(W3DDream.pending(m) == 0, "il messaggio %d non arriva prima del tempo" % row[0])
		m.persist[Campaign.STEP] = W3DDream._act_index(str(row[2]))
		check(W3DDream.pending(m) == int(row[0]), "il messaggio %d arriva alla sua tappa" % row[0])
	# chi arriva al finale con messaggi arretrati: una sola ripresa, completa, senza attese
	m.persist[W3DDream.SEEN] = 2
	m.persist[W3DDream.SEEN_AT] = float(m.persist["play_t"])
	check(W3DDream.pending(m) == 6, "al finale arriva subito la ripresa completa, anche con arretrati")
	check(Campaign.crypt_sealed(m), "finche' la trasmissione non e' finita la Cripta resta chiusa")
	Campaign.update(m, 0.1)
	check(str(Campaign.step(m).get("id", "")) == "a5_sogno", "senza il messaggio la storia non avanza")
	m.persist[W3DDream.SEEN] = 6
	m.state = "play"
	Campaign.update(m, 0.1)
	check(str(Campaign.step(m).get("id", "")) == "a5_signore" and not Campaign.crypt_sealed(m), "vista tutta, si apre l'ultima missione")
	# le sei puntate: partono, si guardano in due momenti (televisore e stanza) e restituiscono il gioco
	var home2: Vector2 = m.player.position
	for n in range(1, 7):
		m.state = "play"
		var c := LoggiaCine.play(m, n, Callable())
		check(c != null, "la puntata %d parte" % n)
		var regia: AnimationPlayer = c.get_node("Regia")
		var start := Time.get_ticks_msec()
		while not regia.is_playing() and Time.get_ticks_msec() - start < 20000:
			await m.get_tree().process_frame
		var dur := regia.get_animation(c.anim).length
		regia.pause()
		var moments := [3.0, dur - 3.2, dur - 1.3]
		for j in moments.size():
			regia.seek(moments[j], true)
			await frames(m, 12)
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_png("user://tv_%d_%d.png" % [n, j])
		regia.play()
		regia.seek(dur - 0.2, true)
		await tv_end(m, sk, 20.0)
		await frames(m, 40)
		check(_tv(sk) == null and m.state == "play" and m.player.position.distance_to(home2) < 4.0, "la puntata %d restituisce il gioco" % n)
	print("SOGNO ESITO=", "OK" if errors.is_empty() else "FALLITO (%d errori)" % errors.size())
	m.get_tree().quit(0 if errors.is_empty() else 1)
