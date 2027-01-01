extends RefCounted
## Prova (--cinesonda=<nome>[:foto]): fa partire una cutscene nel mondo vero e misura ogni fotogramma; dice quali sono
## durati troppo e a che punto della regia. Con ":foto" salva invece scatti a intervalli regolari in user://sonda_<nome>_NN.png
## (gli scatti rallentano: mai misurare e fotografare insieme). Non salva la partita.
## Nomi: rampino, rampino2, luci, bufere, svolta, campana, cane, cosa, loggia, torre, ufo, liberazione, rituale, sogno,
## gigowatt_intro, ufo_entrata, ufo_uscita.

const LUNGO := 50.0      # ms


static func run(m, arg: String) -> void:
	var nome := arg.get_slice(":", 0)
	var foto := arg.ends_with(":foto")
	var trema := arg.ends_with(":trema")      # a scena ferma: quanta immagine cambia da un fotogramma all'altro
	var fermate := [3.0, 9.0, 15.0, 21.0, 28.0, 33.0]
	CineSet.misura = OS.get_cmdline_user_args().has("--cineset")      # dice anche cosa si attraversa (cine_set.gd)
	m.auto_doors = false
	for i in 20:
		await m.get_tree().process_frame
	m.build_area("world")
	m.state = "play"
	m.spawns.clear()
	m.enemies.clear()
	m.persist["bosses"] = {"boss_jailer": true}
	Story.flags(m)[Story.ESCAPE_INTRO] = true      # se no le luci sul villaggio partono da sole durante la prova
	Story.flags(m)[W3DCine.FLAG] = true
	var fatta := [false]
	var fine := func(_a = null) -> void: fatta[0] = true
	var sk: W3DSkin = m.skin
	var dove: Vector2 = m.cell_pos(m.SEEDS[0])
	match nome:
		"rampino", "rampino2":
			dove = m.barn_pos * 16.0
		"bufere":
			dove = (BufereCine.ORIGINE + sk.world_off) * 16.0
		"campana":
			dove = CampanaCine.centro_torre(m) * 16.0 + Vector2(0, 64)
		"cane", "cosa":
			dove = (Vector2(m.SEEDS[5]) + Vector2(10, 8)) * 16.0
		"torre", "gigowatt_intro":
			dove = m.torre_centro() * 16.0 + Vector2(0, 160)
		"luci":
			dove = m.cell_pos(m.ENTR["d0"] + Vector2i(2, 2))
		"ufo":
			dove = m.cell_pos(m.SEEDS[0] + Vector2i(66, 0))
		"rituale":
			dove = Vector2(m.rito_rect().position + m.RITO_CIMA) * 16.0
	m.ensure_area(dove, 2)
	m.player.position = dove
	m.player.cam.reset_smoothing()
	var inizio := Time.get_ticks_msec()      # il mondo intorno deve essere pronto, come quando ci si arriva a piedi
	while Time.get_ticks_msec() - inizio < 9000:
		m.player.hp = m.player.max_hp
		m.enemies.clear()
		if m.state in ["dialog", "story", "pick", "menu"]:
			m.state = "play"
		m.player.position = dove
		if nome == "ufo" and Time.get_ticks_msec() - inizio > 2000 and not m.has_meta("scaldato"):
			m.set_meta("scaldato", true)
			sk.cine_prewarm()
		await m.get_tree().process_frame
	if nome == "campana":
		CampanaCine.prepara(m)
		for i in 60:
			await m.get_tree().process_frame
	if nome == "rampino":      # la scena parte nel pieno dell'assalto: l'orda c'e' davvero
		for i in 90:
			var kn: String = ["zombie", "skeleton", "goblin", "ghoul"][i % 4]
			var e = m.spawn_enemy(kn, dove + Vector2.from_angle(i * 2.4) * (60.0 + i * 1.5))
			if e != null:
				e.horde = true
		for i in 900:
			if i > 50 and RampinoCine._pronte.size() >= 2:
				print("SONDA scene lette in anticipo dopo ", i, " fotogrammi")
				break
			m.player.hp = m.player.max_hp
			m.state = "play"
			if i > 5:
				RampinoCine.prepara(m)
			await m.get_tree().process_frame
		print("SONDA orda ", m.enemies.size())
	var c: Variant = null
	var t0 := Time.get_ticks_usec()
	match nome:
		"rampino":
			c = RampinoCine.play(m)
		"rampino2":
			RampinoStoria.avvia(m)
		"luci":
			c = load("res://scripts/luci_cine.gd").play(m, fine)
		"bufere":
			c = BufereCine.play(m)
		"svolta":
			c = SvoltaCine.play(m)
		"campana":
			c = CampanaCine.play(m, fine)
		"cane":
			c = load("res://scripts/cane_cine.gd").play(m, fine)
		"cosa":
			c = load("res://scripts/cosa_cine.gd").play(m, fine)
		"loggia":
			c = LoggiaCine.play(m, 1, fine, true)
		"torre":
			c = TorreCine.play(m, fine)
		"ufo_entrata", "ufo_uscita":
			sk.ufo_show_start(nome, fine)
		_:
			sk.start_cine(nome)
	print("SONDA ", nome, " avvio ms ", (Time.get_ticks_usec() - t0) / 1000)
	var vrid: RID = sk.vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vrid, true)
	var somme := [0.0, 0.0, 0.0, 0.0]
	var us0: int = sk.skin_us
	var ultimo := Time.get_ticks_usec()
	var via := ultimo
	var tempi: Array[float] = []
	var lunghi := 0
	var scatto := 0
	var passo := 2.2
	while (Time.get_ticks_usec() - via) < 95000000:
		await m.get_tree().process_frame
		var ora := Time.get_ticks_usec()
		var ms := (ora - ultimo) / 1000.0
		ultimo = ora
		tempi.append(ms)
		var parti := [(sk.skin_us - us0) / 1000.0 if sk.skin_us >= us0 else sk.skin_us / 1000.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			RenderingServer.viewport_get_measured_render_time_cpu(vrid), RenderingServer.viewport_get_measured_render_time_gpu(vrid)]
		us0 = sk.skin_us
		for q in 4:
			somme[q] += parti[q]
		var t := (ora - via) / 1000000.0
		var viva: bool = is_instance_valid(c) or (sk.cine != null and sk.cine.active) or m.state in ["fade", "cine", "cutscene"] or sk.ufo_show_active()
		if nome == "rampino2":
			viva = viva or m.get_tree().root.find_children("*", "SubViewport", true, false).size() > 1 and t < 40.0
		if fatta[0] or (not viva and t > 1.0):
			break
		var pos := t
		if is_instance_valid(c) and (c as Node).has_node("Regia"):
			pos = ((c as Node).get_node("Regia") as AnimationPlayer).current_animation_position if ((c as Node).get_node("Regia") as AnimationPlayer).is_playing() else t
		elif sk.cine != null and sk.cine.active:
			pos = sk.cine.t
		if ms > LUNGO and not foto:
			lunghi += 1
			if lunghi <= 40:
				print("SONDA   %5.0f ms a %.2f s (mondo %.0f, disegno cpu %.0f gpu %.0f)" % [ms, pos, parti[0], parti[2], parti[3]])
		if trema and sk.cine != null and sk.cine.active and not fermate.is_empty() and sk.cine.t >= float(fermate[0]):
			await _trema(m, sk, float(fermate.pop_front()))
			ultimo = Time.get_ticks_usec()
		if foto and t >= scatto * passo + 0.4 and scatto < 24:
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_png("user://sonda_%s_%02d.png" % [nome, scatto])
			scatto += 1
			ultimo = Time.get_ticks_usec()
	var ord := tempi.duplicate()
	ord.sort()
	print("SONDA %s FINE durata %.1f s, fotogrammi %d, mediana %.1f ms, 95%% %.1f ms, peggiore %.0f ms, lunghi %d, scatti %d" % [nome, (ultimo - via) / 1000000.0,
		tempi.size(), ord[ord.size() / 2], ord[int(ord.size() * 0.95)], ord[-1], lunghi, scatto])
	print("SONDA medie: mondo %.1f ms, script tutti %.1f, disegno cpu %.1f, gpu %.1f" % somme.map(func(x: float) -> float: return x / tempi.size()))
	m.get_tree().quit(0)


static func _trema(m, sk, a: float) -> void:
	sk.cine.playing = false
	await m.get_tree().create_timer(1.6).timeout
	var prima: Image = null
	var mossi := 0.0
	for k in 6:
		await m.get_tree().create_timer(0.17).timeout
		await RenderingServer.frame_post_draw
		var ora: Image = m.get_viewport().get_texture().get_image()
		ora.resize(640, 360, Image.INTERPOLATE_NEAREST)
		if prima != null:
			var n := 0
			for y in range(0, 360, 2):
				for x in range(0, 640, 2):
					var p := ora.get_pixel(x, y)
					var q := prima.get_pixel(x, y)
					if absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b) > 0.09:
						n += 1
			mossi += n / (320.0 * 180.0)
		prima = ora
	prima.save_png("user://trema_%02d.png" % int(a))
	print("SONDA trema a %.0f s: cambia il %.2f%% dell'immagine" % [a, mossi * 20.0])
	sk.cine.playing = true
