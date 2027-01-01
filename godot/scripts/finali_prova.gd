extends RefCounted
## Fotogrammi dei tre finali (--finaliprova=dF oppure =mondo, --dove=C:/cartella): il gioco vero, le figure in posa e una
## camera a terra. Serve a scegliere le inquadrature prima di fare le scene. Non salva la partita.



static func run(m) -> void:
	var dove := "user://"
	var quali := ""
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("--dove="):
			dove = s.trim_prefix("--dove=")
		if s.begins_with("--finaliprova="):
			quali = s.trim_prefix("--finaliprova=")
	var tr: SceneTree = m.get_tree()
	await tr.process_frame
	CineSet.misura = OS.get_cmdline_user_args().has("--cineset")
	m.debug_prova = true
	m.testing = true
	m.auto_doors = false
	m.settings["materia"] = 1
	m.settings["antialias"] = 2
	m.apply_settings()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for ch in m.get_children():
		if ch is CanvasLayer:
			ch.visible = false
	if quali.begins_with("partita"):
		await _partita(m, tr, int(quali.right(1)), dove)
		return
	if quali == "lotta":
		await _lotta(m, tr, dove)
		return
	if "dF" in quali:
		await _apri_cripta(m, m.skin, tr)
	else:
		await _apri_mondo(m, m.skin, tr)
	var cam := Camera3D.new()
	m.skin.vp.add_child(cam)
	cam.near = 0.05
	cam.far = 400.0
	var guardia := Guardia.new()
	guardia.m = m
	guardia.cam = cam
	guardia.process_priority = 1000
	m.add_child(guardia)
	if not "--aperta" in OS.get_cmdline_user_args():
		await scatti(m, m.skin, tr, cam, dove, quali)
		print("FINALI FATTO")
		tr.quit()
		return
	# --aperta: il gioco resta su; ogni volta che cambia vai_<quale>.txt rilegge questo file e rifa' gli scatti
	var ult := ""
	var fermo := Time.get_ticks_msec()
	while Time.get_ticks_msec() - fermo < 900000:
		var ora := FileAccess.get_file_as_string(dove + "/vai_" + quali + ".txt")
		if ora == ult or ora == "":
			OS.delay_msec(60)
			await tr.process_frame
			continue
		ult = ora
		fermo = Time.get_ticks_msec()
		for n in m.skin.vp.get_children():
			if n.has_meta("fin"):
				n.queue_free()
		var sc := GDScript.new()
		sc.source_code = FileAccess.get_file_as_string("res://scripts/finali_prova.gd")
		if sc.reload() == OK:
			await sc.scatti(m, m.skin, tr, cam, dove, quali)
		print("FINALI FATTO ", ora)
	tr.quit()


## dopo il motore del mondo: niente eroe ne' personaggi veri, camera della scena
class Guardia extends Node:
	var m
	var cam: Camera3D

	func _process(_dt: float) -> void:
		m.state = "fade"
		m.player.hp = m.player.max_hp
		cam.make_current()
		m.skin.curve = 0.0
		for id in m.skin.dyn:
			var q: Variant = m.skin.dyn[id].get("node")
			if is_instance_valid(q) and q is Node3D:
				(q as Node3D).visible = false


## quali scene e quali istanti: il file cosa_<quale>.txt, una riga per scena: "cripta inizio 2,5,8.5"
static func scatti(m, sk: W3DSkin, tr: SceneTree, _cam: Camera3D, dove: String, quali: String) -> void:
	for riga: String in FileAccess.get_file_as_string(dove + "/cosa_" + quali + ".txt").split("\n", false):
		var p := riga.strip_edges().split(" ", false)
		if p.size() < 3:
			continue
		ResourceLoader.load("res://scenes/finali/%s.tscn" % p[0], "", ResourceLoader.CACHE_MODE_REPLACE)
		var c := FinaliCine.play(m, p[0], [p[1]])
		c.set_meta("fin", true)
		var regia: AnimationPlayer = c.get_node("Regia")
		while is_instance_valid(c) and not c._partita:
			await tr.process_frame
		_attorno(m, p[0])
		if p[2] == "tutta":      # la scena intera, svelta: con --cineset dice cosa si attraversa
			Engine.time_scale = 4.0
			while is_instance_valid(c) and regia.is_playing():
				await tr.process_frame
			Engine.time_scale = 1.0
			if is_instance_valid(c):
				c._chiudi()
			await tr.process_frame
			await tr.process_frame
			continue
		regia.speed_scale = 0.0
		for q: String in p[2].split(","):
			regia.seek(float(q), true)
			if p.size() > 3:      # "segui:Nome" da vicino, di lato; "alto:Nome" a piombo: per vedere che cosa attraversa
				regia.pause()
				c.ambiente = 5.0
				(c.get_node("Schermo") as CanvasLayer).visible = false
				var chi := c.get_node(p[3].get_slice(":", 1)) as Node3D
				var o := chi.global_position
				var cm := c.get_node("Camera") as Camera3D
				cm.fov = 50.0
				if p[3].begins_with("alto"):
					cm.look_at_from_position(o + Vector3(0, 9.0, 0.01), o, Vector3.FORWARD)
				else:
					cm.look_at_from_position(o + Vector3(0.6, 1.9, 3.0), o + Vector3(0, 0.7, 0), Vector3.UP)
				print("FINALI qui ", p[3], " ", q, " ", o.snappedf(0.01))
			for i in 9:
				await tr.process_frame
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_png("%s/s_%s_%s%s_%05.1f.png" % [dove, p[0], p[1], ("" if p.size() < 4 else "_" + p[3].get_slice(":", 0)), float(q)])
		print("FINALI scatti ", p[0], " ", p[1])
		c._chiudi()
		await tr.process_frame


## che cosa c'e' attorno alla scena: serve a confrontare il giro vero con la prova
static func _attorno(m, quando: String) -> void:
	var c := FinaliCine.corrente
	var sk: W3DSkin = m.skin
	if not is_instance_valid(c):
		return
	var q := Vector2(c.position.x, c.position.z)
	var conta := {}
	for ck in sk.chunks:
		for v: Dictionary in sk.chunks[ck].get("pieces", []):
			if ((v["p"] as Vector2) + sk.world_off).distance_to(q) < 18.0:
				conta[v["kind"]] = int(conta.get(v["kind"], 0)) + 1
	print("ATTORNO ", quando, " blocchi ", sk.chunks.size(), " lavori ", sk.jobs.size(), " da rifare ", sk.pending_rebuild.size(), " scarto ", sk.world_off, " centro ", q, " giocatore ", m.player.position / 16.0, " ", conta)


static func _pulisci(m) -> void:
	for e in m.enemies.duplicate():
		if is_instance_valid(e):
			e.queue_free()
	m.enemies.clear()
	m.spawns.clear()
	m.boss = null


static func _apri_cripta(m, sk: W3DSkin, tr: SceneTree) -> void:
	print("FINALI inizio ", Time.get_ticks_msec())
	m.build_area("dF")
	_pulisci(m)
	m.state = "play"
	m.player.position = Vector2(10.5, 47.0) * 16.0
	sk.curve = 0.0
	for i in 25:
		await tr.process_frame
		m.state = "play"
		m.player.hp = m.player.max_hp
		m.player.position = Vector2(10.5, 47.0) * 16.0
		if i % 5 == 0:
			print("FINALI giro ", i, " ", Time.get_ticks_msec())
	_pulisci(m)
	sk._mp("hero_see", 0.0)


static func _apri_mondo(m, sk: W3DSkin, tr: SceneTree) -> void:
	m.build_area("world")
	m.persist["bosses"] = {"boss_jailer": true}
	Story.flags(m)[Story.INV] = true
	m.state = "play"
	while not sk.world_on:
		await tr.process_frame
	var v := Vector2(m.SEEDS[0])
	m.player.position = (v + Vector2(16, -6)) * 16.0
	m.day_t = 0.243
	_pulisci(m)
	print("FINALI mondo ", Time.get_ticks_msec())
	for i in 900:
		await tr.process_frame
		m.state = "play"
		m.player.hp = m.player.max_hp
		m.day_t = 0.243
		m.set_weather("")
		if DebugFasi.scena_in_corso(m):
			await DebugFasi.ferma_scene(m)
		if i > 30 and sk.jobs.is_empty() and sk.pending_rebuild.is_empty():
			break
	print("FINALI pronto ", Time.get_ticks_msec())
	_pulisci(m)
	sk._mp("hero_see", 0.0)
	for w: Array in sk.weather3d.wisps:
		(w[0] as Node3D).scale = Vector3.ONE * 0.001


## --finaliprova=partita0|1|2: dalla Cripta vera, col Signore vero: arriva Ottavia, lui cade, parte il finale giusto, si torna alla schermata
static func _partita(m, tr: SceneTree, quale: int, dove: String) -> void:
	m.build_area("dF")
	m.state = "play"
	m.persist[MinutoOttavia.KEY] = true
	m.persist["bosses"] = {"boss_jailer": true}
	Story.flags(m)[Story.INV] = true
	var morti: Array = []
	for i in [4, 18, 32][quale]:
		morti.append("zombie")
	m.persist["debito_morti"] = morti
	m.player.position = Vector2(m.boss_pos) + Vector2(0, 4 * 16)
	if OS.get_cmdline_user_args().has("--dritto"):      # come dal menu debug: subito il finale, senza scontro
		m.persist.erase(MinutoOttavia.KEY)
		for i in 10:
			await tr.process_frame
		FinaliCine.parti(m, quale)
	print("PARTITA figura ", Disegni.NEMICI["vampire"])
	var visti := []
	var colpito := 0
	var foto := 0
	for i in 60000:
		await tr.process_frame
		m.player.hp = m.player.max_hp
		if m.state == "win":
			break
		if is_instance_valid(FinaliCine.corrente):
			Engine.time_scale = 5.0
			var an := str(FinaliCine.corrente.get_node("Regia").current_animation)
			if an != "" and not visti.has(an):
				visti.append(an)
				print("PARTITA scena ", an, " debito ", (m.persist["debito_morti"] as Array).size())
			var ora: float = (FinaliCine.corrente.get_node("Regia") as AnimationPlayer).current_animation_position if an != "" else 0.0
			for q: float in {"alba": [14.0, 15.0, 16.0, 17.0, 19.0], "vespra": [6.0, 6.8, 7.6, 8.4]}.get(an, []):
				if ora >= q and not visti.has([an, q]):
					visti.append([an, q])
					_attorno(m, "%s %s" % [an, q])
					await RenderingServer.frame_post_draw
					m.get_viewport().get_texture().get_image().save_png("%s/p_%s_%04.1f.png" % [dove, an, q])
		elif m.state == "play":
			Engine.time_scale = 1.0
			if visti.has("domani") and is_instance_valid(m.boss):
				colpito += 1
				if colpito in [90, 170, 250, 330]:
					await RenderingServer.frame_post_draw
					m.get_viewport().get_texture().get_image().save_png("%s/s_lotta_%d.png" % [dove, foto])
					foto += 1
				if colpito == 340:
					m.boss.hurt(1e9, Vector2.RIGHT, 0.0, false)
	Engine.time_scale = 1.0
	for i in 30:
		await tr.process_frame
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("%s/s_lotta_fine%d.png" % [dove, quale])
	print("PARTITA stato ", m.state, " scene ", visti, " atteso ", ["spezza", "colpisce", "trono"][quale], " area ", m.area, " camera ", m.skin.cam.current)
	m.over_t = 0.0
	m.new_cycle()
	for i in 20:
		await tr.process_frame
	print("PARTITA nuovo ciclo ", m.cycle, " ", m.state, " debito ", (m.persist.get("debito_morti", []) as Array).size())
	tr.quit()


## --finaliprova=lotta: il Signore nello scontro, visto dal gioco, prima e dopo la scena di Ottavia (le luci devono tornare uguali)
static func _lotta(m, tr: SceneTree, dove: String) -> void:
	m.build_area("dF")
	m.state = "play"
	m.persist[MinutoOttavia.USATO] = true
	m.player.position = Vector2(m.boss_pos) + Vector2(-56, 20)
	var sk: W3DSkin = m.skin
	for giro in 2:
		for i in 150:
			await tr.process_frame
			m.player.hp = m.player.max_hp
			m.player.position = Vector2(m.boss_pos) + Vector2(-56, 20)
			if i in [60, 90, 120, 149]:
				await RenderingServer.frame_post_draw
				m.get_viewport().get_texture().get_image().save_png("%s/s_scontro_%d_%03d.png" % [dove, giro, i])
		print("LOTTA ", giro, " amb ", sk.env.ambient_light_energy, " eroe ", sk.hero_light.light_energy, " sole ", sk.sun.light_energy, " polvere ", sk.dust.visible, " foto ", sk.foto_own, " curva ", sk.curve, " boss ", m.boss)
		if giro == 0:
			m.persist[MinutoOttavia.KEY] = true
			for i in 4000:
				await tr.process_frame
				Engine.time_scale = 4.0
				if i > 60 and m.state == "play" and not is_instance_valid(FinaliCine.corrente):
					break
			Engine.time_scale = 1.0
	tr.quit()
