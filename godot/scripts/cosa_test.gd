class_name CosaTest
extends RefCounted
## Prova (--cosatest): la Cosa davanti alle Caverne della palude. Dorme, si desta, la camera si inclina, attacca con
## le cinque mosse (cerchi a terra all'impatto), l'urlo rigetta i nemici, ferita passa alla seconda fase, vinta
## affonda e chiude la frattura. Scatti in user://cosa_gioco_*.png. Non salva la partita.
## --cosa: prepara solo lo scontro (cane andato, Kilgore poco lontano) e lascia giocare.


static func run(m) -> void:
	var gioca: bool = OS.get_cmdline_user_args().has("--cosa")
	m.auto_doors = false
	m.testing = true
	for i in 20:
		await m.get_tree().process_frame
	m.build_area("world")
	m.state = "play"
	m.persist["bosses"] = {"boss_jailer": true, "boss_hanged": true, "boss_yeti": true}
	Story.flags(m)[Story.INV] = true
	Story.flags(m)[CaneAlleato.FLAG] = "andato"
	m.persist[CaneAlleato.ASSIMILATI] = ["zombie", "ghoul", "zombie"]
	m.returns[CosaBoss.AREA] = m.ENTR["d5"]
	m._do_change(CosaBoss.AREA)
	var s := CosaBoss.arena_dati()
	var arena: Vector2 = (s["centro"] as Vector2) * 16.0 + Vector2(8, 8)
	print("COSA conca ", s["centro"], " raggi ", s["raggi"], " oggetti ", (s["oggetti"] as Array).size(), " Kilgore in ", m.player.position / 16.0)
	if gioca:
		return
	m.spawns.clear()
	await _wait(m, 60)
	var errors := []
	var c: CosaBoss = CosaBoss.istanza
	if c == null:
		errors.append("la Cosa non c'e'")
		_fine(m, errors)
		return
	print("COSA zone (quante, portata in celle): ", c.zone.keys().map(func(k): return "%s %d %.1f" % [k, (c.zone[k] as Array).size(), (c.zone[k] as Array).reduce(func(a, z): return maxf(a, (Vector2(z[0].x, z[0].z).length() + float(z[1])) * CosaBoss.SCALA), 0.0)]), " passo ", c.cosa.get_meta("velocita_passo", 0.0))
	for k in ["corona", "morso", "frusta", "urlo", "impennata"]:
		if (c.zone.get(k, []) as Array).is_empty():
			errors.append("mossa senza zone: " + k)
	await _shot(m, "0_dorme")

	# si desta: urlo, camera inclinata
	m.player.position = arena + Vector2(0, 6 * 16)
	await _wait(m, 20)
	var scena: Node = null
	for n in (m.skin as W3DSkin).vp.get_children():
		if n.name == "CosaCine":
			scena = n
	if scena == null:
		errors.append("la scena della Cosa non parte")
	else:
		for t in ([10.9, 11.6, 12.1, 12.6, 13.15, 13.42, 13.6] if OS.get_cmdline_user_args().has("--scena") else [2.0, 3.8, 5.3, 7.4, 8.8, 10.3, 12.2]):      # uno scatto per inquadratura
			var rg: AnimationPlayer = scena.get_node("Regia")
			while is_instance_valid(scena) and rg.current_animation_position < t:
				await m.get_tree().process_frame
			await _shot(m, "scena_%.1f" % t)
		if OS.get_cmdline_user_args().has("--scena"):      # solo la prima scena
			m.get_tree().quit(0)
			return
		var attesa := 0
		while is_instance_valid(scena) and attesa < 600:
			attesa += 1
			await m.get_tree().process_frame
		if is_instance_valid(scena) or m.state != "play":
			errors.append("la scena non finisce")
	await _wait(m, 45)
	if c.stato == "dorme":
		errors.append("non si desta")
	await _shot(m, "1_sveglia")
	var skin := m.skin as W3DSkin
	print("COSA camera: inclinazione ", skin.TILTS[skin.tilt_i], " gradi, spostamento ", skin.cam_off)
	if skin.tilt_i < 2:
		errors.append("la camera non si inclina")

	# lontano dal nido non si e' al sicuro: le mani spuntano sotto Kilgore
	m.player.position = c.position + Vector2(0, 17 * 16)
	var sotto0: int = c.n_sotto + c.n_tentacoli
	var scattato := false
	for f in 900:
		await _wait(m, 1)
		if c.n_sotto + c.n_tentacoli > sotto0 and not scattato:
			scattato = true
			await _wait(m, 50)
			await _shot(m, "7_sotto")
	var sotto: int = c.n_sotto + c.n_tentacoli - sotto0
	print("COSA da lontano: mani sotto Kilgore o tentacoli ", sotto, " volte in 15 secondi")
	if sotto == 0:
		errors.append("da lontano non attacca")
	if OS.get_cmdline_user_args().has("--cieli"):      # i quattro cieli della conca, ognuno con la sua luce
		m.player.position = c.position + Vector2(0, 12 * 16)
		var sk3 := m.skin as W3DSkin
		for tipo in [1, 2]:
			CosaBoss.cielo = tipo
			await _wait(m, 90)
			await _shot(m, "cielo_%d_gioco" % tipo)
			var cam := Camera3D.new()
			sk3.vp.add_child(cam)
			var n3 := Vector3(c.nido.x / 16.0, 0, c.nido.y / 16.0)
			cam.fov = 70.0
			# alta e indietro, oltre il muro di radici: si vede il cielo a nord
			cam.look_at_from_position(n3 + Vector3(0.0, 9.0, 24.0), n3 + Vector3(0, 9.0, -30.0))
			cam.make_current()
			await _wait(m, 3)
			await _shot(m, "cielo_%d_su" % tipo)
			# la luce sulla Cosa, da vicino
			var c3 := Vector3(c.position.x / 16.0, 0, c.position.y / 16.0)
			cam.fov = 50.0
			cam.look_at_from_position(c3 + Vector3(2.5, 3.2, 7.5), c3 + Vector3(0, 3.0, 0))
			await _wait(m, 3)
			await _shot(m, "cielo_%d_cosa" % tipo)
			cam.queue_free()
			sk3.cam.make_current()
		m.get_tree().quit(0)
		return
	if OS.get_cmdline_user_args().has("--morte"):      # solo la scena della morte, uno scatto ogni mezzo secondo
		m.player.position = c.position + Vector2(0, 12 * 16)
		await _wait(m, 60)
		while is_instance_valid(c.body) and not c.body.dying:
			c.body.hurt(400.0, Vector2(0, -1), 0.0)
			await _wait(m, 1)
		if OS.get_cmdline_user_args().has("--pianta"):
			await _wait(m, 70)
			var skp := m.skin as W3DSkin
			var alto := Camera3D.new()
			skp.vp.add_child(alto)
			var cp := Vector3(c.position.x / 16.0, 0, c.position.y / 16.0)
			alto.projection = Camera3D.PROJECTION_ORTHOGONAL
			alto.size = 34.0
			alto.look_at_from_position(cp + Vector3(0, 60, 3), cp + Vector3(0, 0, 3), Vector3(0, 0, -1))
			for cc in skp.vp.get_children():
				if cc.has_node("Regia"):
					cc.set_process(false)
			for ch in skp.static_root.get_children():
				if str(ch.name) in ["Gabbia", "Monconi"] or str(ch.name).begins_with("@MeshInstance"):
					print("COSA nodo ", ch.name, " visibile ", (ch as Node3D).visible)
			alto.make_current()
			await _wait(m, 2)
			await _shot(m, "pianta")
			m.get_tree().quit(0)
			return
		var q := 0
		while is_instance_valid(c) and q < 40:
			await _wait(m, 30)
			await _shot(m, "m_%02d" % q)
			q += 1
		print("COSA morte: ", q, " scatti, ancora nel mondo: ", is_instance_valid(c), " stato ", m.state)
		await _wait(m, 60)
		await _shot(m, "m_dopo")
		m.get_tree().quit(0)
		return
	if OS.get_cmdline_user_args().has("--passaggio"):      # solo il passaggio alla seconda fase, uno scatto ogni mezzo secondo
		m.player.position = c.position + Vector2(0, 12 * 16)
		await _wait(m, 60)
		c.body.hp = c.body.max_hp * 0.45
		await _wait(m, 5)
		var k := 0
		while c.scena_attiva and k < 40:
			await _wait(m, 30)
			var pos := -1.0
			for n in (m.skin as W3DSkin).vp.get_children():
				if n.has_node("Regia") and n.name.begins_with("CosaPassaggio"):
					pos = (n.get_node("Regia") as AnimationPlayer).current_animation_position
			print("COSA scatto ", k, " regia ", snappedf(pos, 0.01), " stato ", m.state)
			await _shot(m, "p2_%02d" % k)
			k += 1
		print("COSA solo passaggio: ", k, " scatti")
		for giro in 4:
			await _wait(m, 60)
			var x: float = c.position.x / 16.0
			var z: float = c.position.y / 16.0
			print("COSA dopo il passaggio: fase ", c.fase, " camera ", CosaBoss.fase_camera(), " affondo ", snappedf(c._affondo, 0.01), " corpo y ", snappedf(c.corpo3.position.y, 0.01), " suolo ", snappedf((m.skin as W3DSkin)._disegno_y(x, z), 0.01), " scala ", c.corpo3.scale, " stato ", c.stato, " anim ", c.ap.current_animation)
		await _shot(m, "p2_dopo")
		m.player.position = c.position + Vector2(0, 7 * 16)
		for mv in ["corona", "morso", "frusta", "impennata", "urlo"]:      # ogni mossa della seconda fase, all'impatto
			while c.stato == "attacco":
				await _wait(m, 1)
			c._attacca(mv)
			await _wait(m, maxi(1, int(float(c.ap.get_animation(mv).get_meta("impatto", 1.0)) * 60.0) - 6))
			await _shot(m, "p2_mossa_" + mv)
		m.player.position = c.position + Vector2(5 * 16, 10 * 16)
		await _wait(m, 150)
		await _shot(m, "p2_mossa_cammina")
		while c.stato == "attacco":
			await _wait(m, 1)
		c.body.hp = c.body.max_hp * 0.3      # il passaggio alla terza fase
		await _wait(m, 5)
		var k3 := 0
		while c.scena_attiva and k3 < 30:
			await _wait(m, 30)
			await _shot(m, "p3_%02d" % k3)
			k3 += 1
		await _wait(m, 120)
		await _shot(m, "p3_gioco")
		m.player.position = c.position + Vector2(4 * 16, 8 * 16)
		await _wait(m, 120)
		await _shot(m, "p3_gioco2")
		for kb in 4:
			await _wait(m, 25)
			await _shot(m, "p3_braccia_%d" % kb)
		print("COSA solo passaggio 3: ", k3, " scatti")
		m.get_tree().quit(0)
		return
	# lotta: nel nido non cammina, Kilgore le va sotto
	m.player.position = c.position + Vector2(0, 12 * 16)
	var cerchi := 0
	var mosse := {}
	var scatti := 0
	var frustata_vista := false
	var tent0: int = c.n_tentacoli
	for f in 1500:
		await _wait(m, 1)
		if f % 180 == 0:
			print("COSA t ", f / 60, " stato ", c.stato, " ", c.mossa, " anim ", c.ap.current_animation, " cd ", snappedf(c.cd, 0.1), " dist ", snappedf(m.player.position.distance_to(c.position) / 16.0, 0.1), " pos ", c.position / 16.0, " gioco ", m.state, " scena ", c.scena_attiva)
		if c.stato == "attacco":
			mosse[c.mossa] = true
		var n := 0
		for h in m.fx.get_children():
			if h is Hazard:
				n += 1
		cerchi = maxi(cerchi, n)
		if not frustata_vista:
			for d: Dictionary in c._tentacoli:
				if float(d["t"]) > float(d["avviso"]) - 0.25 and float(d["t"]) < float(d["avviso"]):
					frustata_vista = true
					await _shot(m, "2_tentacoli_alzati")
					await _wait(m, 14)
					await _shot(m, "2_tentacoli_frustata")
					break
		if n > 0 and scatti < 3 and f % 25 == 0:
			await _shot(m, "2_lotta_%d" % scatti)
			scatti += 1
	print("COSA tentacoli nel nido: ", c.n_tentacoli - tent0, " frustate in 25 secondi")
	if c.n_tentacoli - tent0 == 0:
		errors.append("nel nido i tentacoli non frustano")
	print("COSA mosse fatte da sola: ", mosse.keys(), ", cerchi a terra insieme: ", cerchi, ", Kilgore a ", int(m.player.position.distance_to(c.position) / 16.0), " celle")
	if mosse.is_empty():
		errors.append("attacca poco da sola: " + str(mosse.keys()))
	if cerchi == 0:
		errors.append("nessun cerchio a terra")

	# ogni mossa a comando, scatto all'impatto
	for k in ["corona", "morso", "frusta", "impennata", "urlo"]:
		await _wait(m, 30)
		var e0: int = m.enemies.size()
		c._attacca(k)
		var imp := float(c.ap.get_animation(k).get_meta("impatto", 1.0))
		await _wait(m, maxi(1, int(imp * 60.0) - 6))
		await _shot(m, "3_" + k)
		while c.stato == "attacco":
			await _wait(m, 1)
		if k == "urlo":
			print("COSA l'urlo rigetta ", m.enemies.size() - e0, " nemici")
			if m.enemies.size() <= e0:
				errors.append("l'urlo non rigetta nessuno")

	# ferita: seconda fase; la testa prende di piu'
	var b: Enemy = c.body
	var hp0 := b.hp
	c.testa.hurt(20.0, Vector2(0, -1), 0.0)
	print("COSA colpo alla testa: ", int(hp0 - b.hp))
	if hp0 - b.hp < 25.0:
		errors.append("la testa non prende di piu'")
	b.hp = b.max_hp * 0.45      # a meta' (un colpo vero puo' essere critico e ucciderla)
	await _wait(m, 5)
	# il passaggio alla seconda fase: la scena nell'arena (scenes/cosa/passaggio_2.tscn)
	if not c.scena_attiva:
		errors.append("nessuna scena di passaggio alla seconda fase")
	await _wait(m, 150)
	await _shot(m, "5_passaggio_2a")
	await _wait(m, 120)
	await _shot(m, "5_passaggio_2b")
	await _wait(m, 90)
	await _shot(m, "5_passaggio_2c")
	await _wait(m, 90)
	await _shot(m, "5_passaggio_2d")
	var attesa := 0
	while c.scena_attiva and attesa < 900:
		await _wait(m, 1)
		attesa += 1
	if c.scena_attiva:
		errors.append("il passaggio non finisce")
	print("COSA passaggio 2: ", attesa + 450, " fotogrammi, stato ", m.state, ", Cosa avanzata di ", snappedf((c.position.y - c.nido.y) / 16.0, 0.1), " celle")
	if c.fase != 2:
		errors.append("non passa alla seconda fase")
	if m.boss != b:
		errors.append("la barra del boss non e' sua")
	await _wait(m, 120)
	await _shot(m, "4_fase2")
	# le tre inquadrature dello scontro, una per fase, con Kilgore sempre a 6 celle a sud
	var giri := []
	for v in [0.9, 0.5, 0.2]:
		b.hp = b.max_hp * v
		m.player.position = c.position + Vector2(0, 6 * 16)
		await _wait(m, 5)
		if c.scena_attiva:      # il passaggio alla terza fase
			await _wait(m, 200)
			await _shot(m, "5_passaggio_3")
			while c.scena_attiva:
				await _wait(m, 1)
		await _wait(m, 160)      # il tempo di sollevarsi
		giri.append(snappedf(rad_to_deg(skin.cine_giro), 1.0))
		await _shot(m, "6_inquadratura_%d" % CosaBoss.fase_camera())
	print("COSA inquadrature (giro): ", giri)
	if giri.size() != 3:      # le tre inquadrature ora hanno lo stesso giro (dritte alle spalle di Kilgore): cambiano alzo e distanza
		errors.append("le tre inquadrature non cambiano")

	# vinta: affonda, la frattura si chiude, la camera torna
	while is_instance_valid(b) and not b.dying:
		b.hurt(400.0, Vector2(0, -1), 0.0)
		await _wait(m, 2)
	await _wait(m, 90)
	await _shot(m, "5_affonda")
	var affonda := 0
	while is_instance_valid(c) and affonda < 1500:      # affonda in 6 secondi, non in un numero fisso di fotogrammi
		affonda += 1
		await _wait(m, 1)
	print("COSA vinta: ", m.persist["bosses"].has("boss_cosa"), " frattura chiusa: ", m.persist["bosses"].has("boss_ooze"), " ancora nel mondo: ", is_instance_valid(c))
	if not m.persist["bosses"].has("boss_cosa") or not m.persist["bosses"].has("boss_ooze"):
		errors.append("vinta non chiude la frattura")
	if is_instance_valid(c):
		errors.append("resta nel mondo")
	if skin.colosso_fuoco != Vector2.INF:
		errors.append("la camera resta sullo scontro")
	await _wait(m, 30)
	if CosaBoss.istanza != null:
		errors.append("rinasce dopo la vittoria")
	_fine(m, errors)


static func _fine(m, errors: Array) -> void:
	print("COSA ", "TUTTO OK" if errors.is_empty() else "ERRORI: " + str(errors))
	m.get_tree().quit(0 if errors.is_empty() else 1)


static func _wait(m, frames: int) -> void:
	for i in frames:
		m.player.hp = m.player.max_hp
		await m.get_tree().process_frame


static func _shot(m, name: String) -> void:
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://cosa_gioco_%s.png" % name)
