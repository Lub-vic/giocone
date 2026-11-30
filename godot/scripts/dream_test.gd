class_name DreamTest
extends RefCounted
## Prova (--sognotest): riposa a un falo' vero e controlla che il messaggio arrivi, che un tasto premuto di sfuggita non
## lo salti, che alla fine ci si svegli e che il successivo aspetti la sua tappa. Poi gira la ripresa completa e salva
## gli scatti in user://sogno_*.png. Non salva la partita.

const SHOTS := [3.0, 7.0, 13.3, 18.6, 21.6, 24.5, 29.4, 32.8, 38.2, 41.4]

static var errors: Array[String] = []


static func check(ok: bool, what: String) -> void:
	if not ok:
		errors.append(what)
	print("SOGNO ", "ok      " if ok else "ERRORE  ", what)


static func frames(m, n: int) -> void:
	for i in n:
		m.player.hp = m.player.max_hp
		await m.get_tree().process_frame


static func wait_end(m, sk: W3DSkin, limit_s: float) -> float:
	var t0 := Time.get_ticks_msec()
	var reached := 0.0
	while sk.cine != null and sk.cine.active and Time.get_ticks_msec() - t0 < limit_s * 1000.0:
		reached = sk.cine.t
		await m.get_tree().process_frame
	return reached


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
	while not (sk.cine != null and sk.cine.active) and Time.get_ticks_msec() - t0 < 15000:
		await m.get_tree().process_frame
	check(sk.cine != null and sk.cine.active and sk.cine.id == "sogno", "riposando parte la trasmissione")
	if sk.cine != null and sk.cine.active:
		check(absf(float(sk.cine.cut["dur"]) - 10.0) < 0.01, "il primo messaggio e' breve")
		var dream: W3DDream = sk.cine.dream
		check(dream.line_at(3.0).begins_with("QUESTO NON E' UN SOGNO"), "il primo sottotitolo e' la formula")
		check(dream.line_at(9.0) == "", "nel messaggio breve non compare una frase che resterebbe troncata")
		await frames(m, 20)
		# un tocco di ESC non salta
		for pressed in [true, false]:
			var key := InputEventKey.new()
			key.keycode = KEY_ESCAPE
			key.physical_keycode = KEY_ESCAPE
			key.pressed = pressed
			Input.parse_input_event(key)
			await frames(m, 4)
		check(sk.cine.active, "un tasto premuto di sfuggita non la salta")
		await wait_end(m, sk, 60.0)
	await frames(m, 150)
	check(not sk.cine.active and int(m.persist.get(W3DDream.SEEN, 0)) == 1, "finito il primo messaggio resta segnato")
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
	# la ripresa completa, con gli scatti
	m.state = "play"
	m.persist[W3DDream.SEEN] = 0
	check(W3DDream.play(m, 6, Callable()), "la ripresa completa parte")
	var shots: Array = SHOTS.duplicate()
	var start := Time.get_ticks_msec()
	var last := 0.0
	while sk.cine.active and Time.get_ticks_msec() - start < 150000:
		await m.get_tree().process_frame
		last = sk.cine.t
		if not shots.is_empty() and last >= shots[0]:
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_png("user://sogno_%02d.png" % int(shots[0]))
			shots.pop_front()
	var secs := (Time.get_ticks_msec() - start) / 1000.0
	print("SOGNO durata: %.1f secondi veri per %.1f di ripresa" % [secs, last])
	check(shots.is_empty() and last > 43.0, "la ripresa arriva in fondo")
	check(not sk.cine.active and m.state == "play", "e restituisce il gioco")
	# la neve finale e il quinto: la sagoma si vede, il quarto no
	for n in [4, 5]:
		W3DDream.play(m, n, Callable())
		var cine: W3DCine = sk.cine
		cine.seek(25.0)
		await frames(m, 3)
		var seen: bool = (cine.acts["sagoma"] as Node3D).visible
		check(seen == (n == 5), "messaggio %d: la sagoma %s" % [n, "c'e'" if n == 5 else "non c'e' ancora"])
		cine.finish()
		await frames(m, 5)
	# la progressione: ogni messaggio e' la stessa ripresa, un pezzo piu' lunga
	var longest := 0.0
	for n2 in range(1, 7):
		W3DDream.play(m, n2, Callable())
		var c2: W3DCine = sk.cine
		var dur := float(c2.cut["dur"])
		check(dur > longest, "messaggio %d: arriva piu' avanti del precedente (%.1f s)" % [n2, dur])
		# il tratto nuovo, quello che il messaggio prima non mostrava, e l'istante prima dell'interruzione
		var moments := [clampf((longest + dur) * 0.5, 3.0, dur - 2.0), dur - 1.4]
		longest = dur
		for j in 2:
			c2.seek(moments[j])
			await frames(m, 4)
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_png("user://sogno_msg%d_%d.png" % [n2, j])
		c2.finish()
		await frames(m, 5)
	# l'editor la apre
	check(sk.open_cine_editor(false, "sogno"), "F6: l'editor apre il messaggio")
	if sk.cine != null and sk.cine.active:
		sk.cine.seek(24.0)
		await frames(m, 40)
		await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png("user://sogno_editor.png")
		check(sk.cine._tracks().has("nastro") and sk.cine._tracks().has("sagoma") and not sk.cine._tracks().has("env"), "nell'editor ci sono nastro, porta e sagoma")
		sk.cine.finish(false)
		await frames(m, 5)
	print("SOGNO ESITO=", "OK" if errors.is_empty() else "FALLITO (%d errori)" % errors.size())
	m.get_tree().quit(0 if errors.is_empty() else 1)
