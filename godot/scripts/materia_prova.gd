extends RefCounted
## Prova (--materiaprova): fotografa gli stessi punti del mondo con la grafica di sempre (a) e con quella nuova (b), e misura
## la fluidita'. --dove=C:/cartella --solo=piazza,giorno. Non salva la partita.

const PUNTI := [["morbn", Vector2(6, 2), 0.93, "", 3], ["morbg", Vector2(6, 2), 0.5, "", 3], ["falo", Vector2(1, 3), 0.93, "", 3], ["falo0", Vector2(1, 3), 0.93, "", 0], ["piazza", Vector2(0, 0), 0.93, "", 0], ["case", Vector2(-14, 6), 0.93, "", 1], ["pioggia", Vector2(10, -8), 0.90, "rain", 0],
	["giorno", Vector2(4, 10), 0.5, "", 0], ["fuori", Vector2(38, 14), 0.5, "", 3],
	["basso", Vector2(-14, 6), 0.5, "", 3], ["colline", Vector2.INF, 0.5, "", 3]]      # INF = il punto piu' alto nei dintorni


static func run(m) -> void:
	var dove := "user://materia"
	var solo := ""
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("--dove="):
			dove = s.trim_prefix("--dove=")
		if s.begins_with("--solo="):
			solo = s.trim_prefix("--solo=")
	var tr: SceneTree = m.get_tree()
	for i in 20:
		await tr.process_frame
	m.debug_prova = true
	m.testing = true
	m.auto_doors = false
	if "--morbida3" in OS.get_cmdline_user_args():      # tutti gli scatti nella versione piu' morbida
		m._debug_activate_function("morbida:2")
	for x: String in OS.get_cmdline_user_args():
		if x.begins_with("--casa="):      # gli interni non aspettano il mondo: la prova dura un terzo
			m.state = "play"
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			await _casa(m, m.skin as W3DSkin, tr, dove, x.trim_prefix("--casa="))
			tr.quit()
			return
	m.build_area("world")
	m.persist["bosses"] = {"boss_jailer": true}
	Story.flags(m)[Story.INV] = true
	m.player.position = m.cell_pos(m.SEEDS[0]) + Vector2(0, 64)
	m.state = "play"
	var sk := m.skin as W3DSkin
	while not sk.world_on:
		await tr.process_frame
	for i in 60:
		await tr.process_frame
		m.state = "play"
		if DebugFasi.scena_in_corso(m):
			await DebugFasi.ferma_scene(m)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var paese := Vector2(m.SEEDS[0])
	for x: String in OS.get_cmdline_user_args():
		if x.begins_with("--senza="):
			Materia.prova_senza = Array(x.trim_prefix("--senza=").split(","))
	if "--profilo" in OS.get_cmdline_user_args():
		await _profilo(m, sk, tr)
		tr.quit()
		return
	if "--chi" in OS.get_cmdline_user_args():
		await _chi(m, sk, tr)
		tr.quit()
		return
	if "--costi" in OS.get_cmdline_user_args():
		await _costi(m, sk, tr)
		tr.quit()
		return
	if "--figure" in OS.get_cmdline_user_args():
		await _figure(m, sk, tr, dove)
		tr.quit()
		return
	for x: String in OS.get_cmdline_user_args():
		if x.begins_with("--zone="):      # --zone=0.5 (ora del giorno) [--quali=0,3] [--tempo=snow]
			await _zone(m, sk, tr, dove, float(x.trim_prefix("--zone=")))
			tr.quit()
			return
		if x.begins_with("--fila="):
			await _fila(m, sk, tr, dove, x.trim_prefix("--fila="))
			tr.quit()
			return
		if x.begins_with("--reagisce="):      # --reagisce=orme,sangue,barrel,tree,corvi : il mondo che reagisce
			await _reagisce(m, sk, tr, dove, x.trim_prefix("--reagisce="))
			tr.quit()
			return
		if x.begins_with("--luogo="):
			await _luogo(m, sk, tr, dove, x.trim_prefix("--luogo="))
			tr.quit()
			return
		if x.begins_with("--scalata="):      # --scalata=0:96,3:844 (rampa:strada)
			await _scalata(m, sk, tr, dove, x.trim_prefix("--scalata="))
			tr.quit()
			return
		if x.begins_with("--vicino="):
			await _vicino(m, sk, tr, dove, x.trim_prefix("--vicino="))
			tr.quit()
			return
		if x.begins_with("--casa="):
			await _casa(m, sk, tr, dove, x.trim_prefix("--casa="))
			tr.quit()
			return
	if "--giro" in OS.get_cmdline_user_args():
		await _giro(m, sk, tr)
		tr.quit()
		return
	if "--pixel" in OS.get_cmdline_user_args():
		await _pixel(m, tr, dove, Vector2i(paese + Vector2(1, 3)))
		tr.quit()
		return
	for q: Array in PUNTI:
		if solo != "" and not str(q[0]) in solo.split(","):
			continue
		m.day_t = q[2]
		m.set_weather(q[3])
		m.weather_t = 9999.0
		m.weather_forced = true
		m.settings["tilt"] = q[4]
		var qui: Vector2 = q[1]
		if qui == Vector2.INF:
			var alto := -1.0
			for a in 48:
				for ra in range(40, 200, 10):
					var o := Vector2.from_angle(TAU * a / 48.0) * ra
					var pp: Vector2 = m.cell_pos(Vector2i(paese + o)) / 16.0
					var h: float = sk.elev_at(pp.x, pp.y)
					if h > alto:
						alto = h
						qui = o
			print("MATERIA collina alta %.1f a %s" % [alto, qui])
		var c: Vector2i = m.free_near(Vector2i(paese + qui))
		m.player.position = m.cell_pos(c)
		for g in 2:
			if g == 0 and "--solonuova" in OS.get_cmdline_user_args():
				continue
			m.settings["materia"] = g
			m.boss = null
			for e in m.enemies.duplicate():      # niente champion che copre l'eroe; i nemici comuni a distanza di sguardo
				if is_instance_valid(e) and e.position.distance_to(m.player.position) < 400.0:
					e.queue_free()
					m.enemies.erase(e)
			for i in (170 if g == 0 else 70):
				m.player.hp = m.player.max_hp
				m.state = "play" if str(m.state) != "play" else m.state
				m.player.position = m.cell_pos(c)
				m.day_t = q[2]
				await tr.process_frame
			var t0 := Time.get_ticks_usec()
			for i in 80:
				m.player.hp = m.player.max_hp
				m.player.position = m.cell_pos(c)
				m.day_t = q[2]
				await tr.process_frame
			var fps := 80.0e6 / (Time.get_ticks_usec() - t0)
			await RenderingServer.frame_post_draw
			var im: Image = m.get_viewport().get_texture().get_image()
			im.save_png("%s/%s_%s.png" % [dove, q[0], "ab"[g]])
			if "--tremo" in OS.get_cmdline_user_args():      # sei scatti a un quinto di secondo: il tremolio da disegno
				for k in 6:
					var t2 := Time.get_ticks_msec()
					while Time.get_ticks_msec() - t2 < 200:
						m.player.position = m.cell_pos(c)
						m.day_t = q[2]
						await tr.process_frame
					await RenderingServer.frame_post_draw
					m.get_viewport().get_texture().get_image().save_png("%s/%s_t%d.png" % [dove, q[0], k])
			if g == 1 and "--morbida" in OS.get_cmdline_user_args():      # la stessa vista, sempre piu' morbida
				var era := int(m.settings.get("morbida", 0))
				for im1: int in [1, 2]:
					m._debug_activate_function("morbida:%d" % im1)      # come dal menu debug
					var mo := Materia.morbida
					m.boss = null
					var t1 := 0
					for i in 110:
						if i == 40:
							t1 = Time.get_ticks_usec()
						m.player.hp = m.player.max_hp
						m.player.position = m.cell_pos(c)
						m.day_t = q[2]
						await tr.process_frame
					print("MATERIA %s morbida %.1f  %.1f fps" % [q[0], mo, 70.0e6 / (Time.get_ticks_usec() - t1)])
					await RenderingServer.frame_post_draw
					m.get_viewport().get_texture().get_image().save_png("%s/%s_m%d.png" % [dove, q[0], int(mo * 100.0)])
				m._debug_activate_function("morbida:%d" % era)
			print("MATERIA %-8s %s  %5.1f fps  blocchi in coda %d  accesa=%s  vista=%s  cella=%s  luci=%d" % [q[0], ["sempre", "nuova"][g], fps, sk.jobs.size(), Materia.accesa, sk.vp.size, c, sk.pool.filter(func(l): return l.visible).size()])
	tr.quit()


## --giro: fluidita' alternata nello stesso punto (sempre/nuova, piu' volte), poi spegnere, entrare in un sotterraneo e tornare
static func _giro(m, sk: W3DSkin, tr: SceneTree) -> void:
	m.day_t = 0.5
	m.weather_t = 9999.0
	m.weather_forced = true
	m.set_weather("")
	var c: Vector2i = m.free_near(Vector2i(Vector2(m.SEEDS[0]) + Vector2(4, 10)))
	var tempi: Array = [[], []]
	for k in (0 if "--nofps" in OS.get_cmdline_user_args() else 8):
		var g := k % 2
		m.settings["materia"] = g
		var t0 := 0
		for i in (150 if k == 0 else 80):
			if i == (110 if k == 0 else 40):
				t0 = Time.get_ticks_usec()
			m.player.hp = m.player.max_hp
			m.state = "play"
			m.player.position = m.cell_pos(c)
			m.day_t = 0.5
			await tr.process_frame
		(tempi[g] as Array).append(snappedf((Time.get_ticks_usec() - t0) / 40000.0, 0.1))
	print("MATERIA ms per fotogramma  sempre=%s  nuova=%s" % [tempi[0], tempi[1]])
	for passo: Array in [["nuova", "world", 1], ["spenta", "world", 0], ["riaccesa", "world", 1], ["sotterraneo", "d1", 1], ["ritorno", "world", 1], ["casa", "int|house|143|601", 1], ["fuori", "world", 1]]:
		m.settings["materia"] = passo[2]
		if str(m.area) != str(passo[1]):
			m.build_area(passo[1])
			if passo[1] == "world":
				m.player.position = m.cell_pos(c)
		for i in 60:
			m.player.hp = m.player.max_hp
			m.state = "play"
			await tr.process_frame
		var atteso: bool = passo[1] != "d1" and passo[2] == 1
		print("MATERIA %-12s accesa=%s atteso=%s vista=%s ssao=%.1f/%.1f mantello=%s  %s" % [passo[0], Materia.accesa, atteso, sk.vp.size,
				sk.env.ssao_radius, sk.env.ssao_intensity, Materia.mantello != null, "OK" if Materia.accesa == atteso else "ERRORE"])


## --vicino=salice,cipresso [--ora=0.5]: cerca un oggetto di ogni tipo nel mondo e lo fotografa da vicino
static func _vicino(m, sk: W3DSkin, tr: SceneTree, dove: String, quali: String) -> void:
	var ora := 0.5
	var meteo := ""
	for x: String in OS.get_cmdline_user_args():
		if x.begins_with("--ora="):
			ora = float(x.trim_prefix("--ora="))
		if x.begins_with("--tempo="):
			meteo = x.trim_prefix("--tempo=")
	m.settings["tilt"] = 3
	m.settings["antialias"] = 2
	m.settings["materia"] = 0 if "--vecchia" in OS.get_cmdline_user_args() else 1
	m.apply_settings()
	m.settings["auto_fire"] = false
	for ch in m.get_children():
		if ch is CanvasLayer:
			ch.visible = false
	var fermo := func(c: Vector2i, n: int) -> void:
		for i in n:
			for e in m.enemies.duplicate():
				if is_instance_valid(e) and e.position.distance_to(m.player.position) < 500.0:
					e.queue_free()
					m.enemies.erase(e)
			m.boss = null
			m.player.hp = m.player.max_hp
			m.state = "play"
			m.player.position = m.cell_pos(c)
			m.day_t = ora
			m.set_weather(meteo)
			m.weather_t = 9999.0
			if "--pozze" in OS.get_cmdline_user_args():
				Materia.pozze = 1.0
			m.weather_forced = true
			await tr.process_frame
	var tipi := Array(quali.split(","))
	for q: String in tipi.duplicate():      # nome@x:z = un punto del motore 3D (come nelle scene dei blocchi)
		if "@" in q:
			tipi.erase(q)
			var xz := q.get_slice("@", 1).split(":")
			var c := Vector2(float(xz[0]), float(xz[1])) + sk.world_off
			await fermo.call(m.free_near(Vector2i(c + Vector2(1, 3))), 130)
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_png("%s/vicino_%s.png" % [dove, q.get_slice("@", 0)])
			print("MATERIA posto ", q, " cella ", c)
	for s: int in ([5] if tipi == ["abete_innevato"] else [2, 3, 1, 4, 5, 0]):
		if tipi.is_empty():
			break
		OggettiScene.traccia.clear()
		OggettiScene.tracciare = true
		await fermo.call(m.free_near(Vector2i(m.SEEDS[s])), 150)
		OggettiScene.tracciare = false
		for tipo: String in tipi.duplicate():
			var meglio := Vector2.INF
			for q: Array in OggettiScene.traccia:
				if "/%s/" % tipo in str(q[0]):
					var p := Vector2(q[1].x, q[1].z) + sk.world_off
					if p.distance_to(Vector2(m.SEEDS[s])) < meglio.distance_to(Vector2(m.SEEDS[s])):
						meglio = p
			if meglio == Vector2.INF:
				continue
			tipi.erase(tipo)
			var attorno := {}
			for q: Array in OggettiScene.traccia:
				if (Vector2(q[1].x, q[1].z) + sk.world_off).distance_to(meglio) < 14.0:
					attorno[str(q[0]).get_file()] = true
			print("MATERIA attorno ", attorno.keys())
			await fermo.call(m.free_near(Vector2i(meglio + Vector2(2, 3))), 90)
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_png("%s/vicino_%s.png" % [dove, tipo])
			print("MATERIA vicino %s a %s zona %d" % [tipo, meglio, s])
			if "--fpv" in OS.get_cmdline_user_args():      # la stessa cosa con gli occhi dell'eroe
				sk.fpv_set(true)
				for g in 3:
					for i in 50:
						sk.fpv_yaw = 0.5 + g * 2.1
						sk.fpv_pitch = -0.02
						await fermo.call(m.free_near(Vector2i(meglio + Vector2(2, 3))), 1)
					var t0 := Time.get_ticks_usec()
					for i in 20:
						await tr.process_frame
					print("MATERIA fpv %s %d  %.1f ms accesa=%s" % [tipo, g, (Time.get_ticks_usec() - t0) / 20000.0, Materia.accesa])
					await RenderingServer.frame_post_draw
					m.get_viewport().get_texture().get_image().save_png("%s/fpv_%s_%d.png" % [dove, tipo, g])
				sk.fpv_set(false)
			if "--vento" in OS.get_cmdline_user_args():      # otto scatti in fila, per guardare come si muove
				for k in 8:
					await fermo.call(m.free_near(Vector2i(meglio + Vector2(2, 3))), 14)
					await RenderingServer.frame_post_draw
					m.get_viewport().get_texture().get_image().save_png("%s/vento_%s_%d.png" % [dove, tipo, k])
	if "--riva" in OS.get_cmdline_user_args():      # la riva del fiume piu' vicina al villaggio
		var riva := Vector2i(-1, -1)
		var pa := Vector2i(m.SEEDS[0])
		for ra in range(20, 160, 2):
			for an in 60:
				var c := pa + Vector2i(Vector2.from_angle(TAU * an / 60.0) * ra)
				if riva.x < 0 and m.inb(c) and m.water[m.idx(c)] != 0:
					riva = c
		if riva.x >= 0:
			await fermo.call(m.free_near(riva), 170)
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_png("%s/vicino_riva.png" % dove)
			print("MATERIA riva a ", riva)
	print("MATERIA non trovati ", tipi)


## --pixel: lo stesso punto a risoluzioni diverse
static func _pixel(m, tr: SceneTree, dove: String, c0: Vector2i) -> void:
	m.settings["materia"] = 1
	m.settings["tilt"] = 0
	var c: Vector2i = m.free_near(c0)
	m.weather_forced = true
	for i0 in Materia.PIXEL.size():      # le voci del menu debug, nell'ordine
		m._debug_activate_function("pixel:%d" % i0)
		m.set_weather("")
		m.weather_t = 9999.0
		for i in (240 if i0 == 0 else 70):
			for e in m.enemies.duplicate():
				if is_instance_valid(e) and e.position.distance_to(m.player.position) < 500.0:
					e.queue_free()
					m.enemies.erase(e)
			m.boss = null
			m.player.hp = m.player.max_hp
			m.state = "play"
			m.player.position = m.cell_pos(c)
			m.day_t = 0.93
			await tr.process_frame
		await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png("%s/px_%d.png" % [dove, i0])
		print("MATERIA pixel ", Materia.PIXEL[i0], " vista ", (m.skin as W3DSkin).vp.size)


## tutte le regioni del mondo aperto, prima (a) e dopo (b), con l'inclinazione della camera a 48 gradi
static func _zone(m, sk: W3DSkin, tr: SceneTree, dove: String, ora: float) -> void:
	var punti: Array = []
	for i in range(1, m.SEEDS.size()):
		punti.append(["bio%d" % i, Vector2(m.SEEDS[i]) + Vector2(3, 5)])
		punti.append(["bio%dl" % i, Vector2(m.SEEDS[i]) + Vector2(-26, 24)])
	punti.append(["palafitte", Vector2(m.SEEDS[3]) + Vector2(22, 10)])
	punti.append(["fiume", Vector2(m.SEEDS[0]) + Vector2(70, 10)])
	punti.append(["campana", Vector2(294, 504)])      # la torre della Campana dei Condannati
	var quali := ""
	var tempo := ""
	for x: String in OS.get_cmdline_user_args():
		if x.begins_with("--quali="):
			quali = x.trim_prefix("--quali=")
		if x.begins_with("--tempo="):
			tempo = x.trim_prefix("--tempo=")
	m.settings["tilt"] = 3
	m.settings["antialias"] = 2
	m.settings["materia"] = 1
	m.apply_settings()
	for ch in m.get_children():
		if ch is CanvasLayer:
			ch.visible = false
	var lotta := "--lotta" in OS.get_cmdline_user_args()
	m.settings["auto_fire"] = lotta
	for n in punti.size():
		if quali != "" and not str(n) in quali.split(","):
			continue
		var q: Array = punti[n]
		var c: Vector2i = m.free_near(Vector2i(q[1]))
		var sola := "--solonuova" in OS.get_cmdline_user_args()
		for g in ([1] if sola else [0, 1]):
			m.settings["materia"] = g
			var tempi: Array = []      # stessa attesa per tutte e due, e la mediana: uno scatto isolato non conta
			var t0 := 0
			await _pronti(m, sk, tr, c)
			for i in 230:
				var ora_us := Time.get_ticks_usec()
				if i > 110:
					tempi.append((ora_us - t0) / 1000.0)
				t0 = ora_us
				if lotta and i % 60 == 5:
					m.add_group(c + Vector2i(0, -5), 4)
					m.add_group(c + Vector2i(5, 3), 3)
				for e in m.enemies.duplicate():
					if not lotta and is_instance_valid(e) and e.position.distance_to(m.player.position) < 500.0:
						e.queue_free()
						m.enemies.erase(e)
				m.boss = null
				m.player.hp = m.player.max_hp
				m.state = "play"
				m.player.position = m.cell_pos(c)
				m.day_t = ora
				m.set_weather(tempo)
				m.weather_t = 9999.0
				m.weather_forced = true
				await tr.process_frame
			tempi.sort()
			var ms: float = tempi[tempi.size() / 2]
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_png("%s/%szona_%02d_%d_%s.png" % [dove, "lotta_" if lotta else tempo + ("_" if tempo != "" else ""), n, roundi(ora * 100.0), "ab"[g]])
			print("MATERIA zona %d %s %s ms %.1f bioma %d cella %s accesa=%s" % [n, q[0], ["sempre", "nuova"][g], ms, m.biome_at(c.x, c.y), c, Materia.accesa])


## --casa=143_601,...: dentro le case, stanza per stanza, prima (a) e dopo (b), con qualche figura ferma, e i tempi
static func _casa(m, sk: W3DSkin, tr: SceneTree, dove: String, quali: String) -> void:
	m.settings["tilt"] = 3
	m.settings["antialias"] = 2
	m.apply_settings()
	for ch in m.get_children():
		if ch is CanvasLayer:
			ch.visible = false
	var stanze: Array = []
	for x: String in OS.get_cmdline_user_args():
		if x.begins_with("--stanze="):
			stanze = Array(x.trim_prefix("--stanze=").split(","))
	StanzaViva.spenta = "--fermi" in OS.get_cmdline_user_args()
	if "--vivo" in OS.get_cmdline_user_args():
		for casa: String in quali.split(","):
			await _vivo(m, sk, tr, dove, casa)
		return
	for casa: String in quali.split(","):
		var tc := Time.get_ticks_msec()
		var intera := casa.begins_with("d") or casa.begins_with("int_")      # --casa=d1,int_chapel_324_311 [--stanze=0,2]
		m.build_area((casa.replace("_", "|") if casa.begins_with("int_") else casa) if intera else "int|house|" + casa.replace("_", "|"))
		m.state = "play"
		if intera:
			for e in m.enemies:
				if is_instance_valid(e):
					e.queue_free()
			m.enemies.clear()
		for g in ([1] if "--solonuova" in OS.get_cmdline_user_args() else [0, 1]):
			m.settings["materia"] = g
			for i in 10:
				await tr.process_frame
			for ri in m.rooms.size():
				if not stanze.is_empty() and not str(ri) in stanze:
					continue
				var c: Vector2i = m.free_near(m.center(m.rooms[ri]))
				var figs: Array = []
				var nomi := ["cavaliere_caduto", "goblin", "scheletro"] if not intera else []
				for i in nomi.size():
					var f := sk._make_disegno(nomi[i])
					f.scale = Vector3.ONE * W3DSkin.DISEGNO_SCALA
					f.position = Vector3(c.x - 1.6 + i * 2.1, 0.0, c.y + 1.9)
					f.rotation.y = PI + (i - 1) * 0.3
					figs.append(f)
				for i in 60:
					m.player.hp = m.player.max_hp
					m.player.position = m.cell_pos(c)
					await tr.process_frame
				var t0 := Time.get_ticks_usec()
				for i in 60:
					m.player.position = m.cell_pos(c)
					await tr.process_frame
				var ms := (Time.get_ticks_usec() - t0) / 60000.0
				await RenderingServer.frame_post_draw
				m.get_viewport().get_texture().get_image().save_png("%s/casa_%s_%d_%s.png" % [dove, casa, ri, "ab"[g]])
				if "--tremo" in OS.get_cmdline_user_args():      # sei scatti in fila: che cosa si muove da fermi
					for k in 6:
						var t2 := Time.get_ticks_msec()
						while Time.get_ticks_msec() - t2 < 200:
							m.player.position = m.cell_pos(c)
							await tr.process_frame
						await RenderingServer.frame_post_draw
						m.get_viewport().get_texture().get_image().save_png("%s/casa_%s_%d_t%d.png" % [dove, casa, ri, k])
				print("MATERIA casa %s stanza %d %s  %.1f ms  accesa=%s  da inizio area %d ms" % [casa, ri, ["sempre", "nuova"][g], ms, Materia.accesa, Time.get_ticks_msec() - tc])
				if g == 1 and "--sonda" in OS.get_cmdline_user_args():
					await _sonda(m, sk, tr, casa, c)
				for f: Node3D in figs:
					f.queue_free()


## --casa=... --sonda: quanto pesa ogni gruppo di pezzi della stanza (disegnato e come ombra), spegnendone uno alla volta
static func _sonda(m, sk: W3DSkin, tr: SceneTree, casa: String, c: Vector2i) -> void:
	var rid := sk.vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var misura := func() -> Array:
		var gpu := 0.0
		var cpu := 0.0
		for i in 45:
			m.player.position = m.cell_pos(c)
			await tr.process_frame
			if i >= 15:
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid) / 30.0
				cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid) / 30.0
		return [gpu, cpu, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]
	print("MATERIA sonda %s tutto %s" % [casa, await misura.call()])
	var fissi: Array = sk.static_root.find_children("*", "GeometryInstance3D", true, false).filter(func(x: GeometryInstance3D) -> bool: return x.visible)
	var ombre := fissi.filter(func(x: GeometryInstance3D) -> bool: return x.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	for x: GeometryInstance3D in ombre:
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	print("MATERIA sonda %s stanza senza ombre (%d pezzi) %s" % [casa, ombre.size(), await misura.call()])
	for x: GeometryInstance3D in fissi:
		x.visible = false
	print("MATERIA sonda %s senza stanza (%d pezzi) %s" % [casa, fissi.size(), await misura.call()])
	for x: GeometryInstance3D in fissi:
		x.visible = true
	for x: GeometryInstance3D in ombre:
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var luci: Array = sk.vp.find_children("*", "Light3D", true, false).filter(func(x: Light3D) -> bool: return x.visible and x.shadow_enabled)
	var peso: Array = []
	for x: Node in sk.vp.find_children("*", "MeshInstance3D", true, false):
		var mi := x as MeshInstance3D
		if mi.is_visible_in_tree() and mi.mesh != null and mi.global_position.distance_to(sk.cam.global_position) < 60.0:
			peso.append([mi.mesh.get_faces().size() / 3, str(sk.vp.get_path_to(mi)).right(50), (mi.global_transform * mi.get_aabb()).size.snapped(Vector3.ONE * 0.1), mi.cast_shadow])
	peso.sort_custom(func(p: Array, q: Array) -> bool: return p[0] > q[0])
	print("MATERIA sonda %s pesi %s" % [casa, peso.slice(0, 14)])
	print("MATERIA sonda %s luci con ombra: %s" % [casa, luci.map(func(x: Light3D) -> String: return "%s %s" % [x.get_class(), x.name])])


## --profilo: chi pesa. Ogni variante misurata piu' volte, alternata, con i tempi veri della scheda video e del processore
static func _profilo(m, sk: W3DSkin, tr: SceneTree) -> void:
	m.weather_t = 9999.0
	m.weather_forced = true
	m.set_weather("")
	var c: Vector2i = m.free_near(Vector2i(Vector2(m.SEEDS[0]) + Vector2(4, 10)))
	for x: String in OS.get_cmdline_user_args():
		if x.begins_with("--la="):      # --la=150_360: il profilo in un'altra cella del mondo
			c = m.free_near(Vector2i(int(x.trim_prefix("--la=").get_slice("_", 0)), int(x.get_slice("_", 1))))
		if x.begins_with("--aa="):
			m.settings["antialias"] = int(x.trim_prefix("--aa="))
	m.settings["tilt"] = 3      # come gioca l'utente
	m.settings["full"] = true
	for x: String in OS.get_cmdline_user_args():
		if x.begins_with("--inclina="):
			m.settings["tilt"] = int(x.trim_prefix("--inclina="))
	m.apply_settings()
	print("MATERIA antialias %d  schermo %s" % [m.settings["antialias"], DisplayServer.window_get_size()])
	var rid := sk.vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	if "--comeprima" in OS.get_cmdline_user_args():
		Materia.prova_senza = ["riquadri"]
	# tutte a grafica nuova: cambiarla fa ricostruire il mondo e sporca i tempi (vecchia contro nuova: --zone)
	var prove := [["nuova", 1, []], ["senza erba", 1, ["erba"]], ["senza alone", 1, ["alone"]], ["senza mantello", 1, ["mantello"]], ["shader vecchio", 1, ["shader"]]]
	m.settings["materia"] = 1
	await _pronti(m, sk, tr, c)
	var dati := {}
	for giro in 5:
		for q: Array in prove:
			m.settings["materia"] = q[1]
			Materia.prova_senza = (q[2] as Array) + (["riquadri"] if "--comeprima" in OS.get_cmdline_user_args() else [])
			var g: Array = []
			var pr: Array = []
			var tot: Array = []
			var t0 := Time.get_ticks_usec()
			for i in 70:
				m.player.hp = m.player.max_hp
				m.state = "play"
				m.player.position = m.cell_pos(c) + Vector2(sin(i * 0.2) * 40.0, cos(i * 0.2) * 40.0)
				m.day_t = 0.5
				if i == 5:
					RenderingServer.global_shader_parameter_set("materia", 1.0 if q[1] == 1 and not "shader" in (q[2] as Array) else 0.0)
				await tr.process_frame
				var ora := Time.get_ticks_usec()
				if i == 20:
					var tri := [0, 0, 0, 0]
					for k in 2:
						tri[k * 2] = RenderingServer.viewport_get_render_info(rid, k, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000
						tri[k * 2 + 1] = RenderingServer.viewport_get_render_info(rid, k, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
					if giro == 1:
						print("MATERIA %-15s vista %d mila triangoli in %d disegni, ombre %d mila in %d" % [q[0], tri[0], tri[1], tri[2], tri[3]])
				if i >= 30:
					g.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
					pr.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
					tot.append((ora - t0) / 1000.0)
				t0 = ora
			var riga: Array = dati.get_or_add(q[0], [[], [], []])
			for k in 3:
				var l: Array = [g, pr, tot][k]
				l.sort()
				(riga[k] as Array).append(l[l.size() / 2])
	Materia.crono.sort()
	print("MATERIA mantello: mediana %.2f ms, peggiore %.2f ms" % [Materia.crono[Materia.crono.size() / 2], Materia.crono[-1]])
	for n: String in dati:
		var med := (dati[n] as Array).map(func(l: Array):
			l.sort()
			return snappedf(l[l.size() / 2], 0.1))
		print("MATERIA %-15s scheda video %5.1f ms   processore %5.1f ms   fotogramma %5.1f ms   (scheda, tutte: %s)" % [n, med[0], med[1], med[2], dati[n][0].map(func(x): return snappedf(x, 0.1))])


## --chi: dove va il tempo del processore. Censimento dei disegni e prove a pezzi spenti, alternate
static func _chi(m, sk: W3DSkin, tr: SceneTree) -> void:
	OggettiScene.tracciare = true      # censimento dei triangoli per tipo di oggetto
	m.weather_t = 9999.0
	m.weather_forced = true
	m.set_weather("")
	var c: Vector2i = m.free_near(Vector2i(Vector2(m.SEEDS[0]) + Vector2(4, 10)))
	for x: String in OS.get_cmdline_user_args():
		if x.begins_with("--la="):
			c = m.free_near(Vector2i(int(x.trim_prefix("--la=").get_slice("_", 0)), int(x.get_slice("_", 1))))
	m.settings["tilt"] = 3
	m.settings["antialias"] = 2
	m.settings["materia"] = 1
	m.apply_settings()
	var rid := sk.vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var dati := {}
	var prove := ["tutto", "senza ombra sole", "senza ombre fiamme", "senza ombre", "di sempre", "figure come prima"]
	if "--blocchi" in OS.get_cmdline_user_args():      # quanto pesano le ombre dello scenario e quelle delle figure
		prove = ["tutto", "blocchi interi", "con le ombre minute"]
	if "--cpu" in OS.get_cmdline_user_args():      # chi occupa il processore
		prove = ["tutto", "senza skin", "senza gioco", "senza nemici", "senza hud"]
	for giro in (1 if "--soloconto" in OS.get_cmdline_user_args() else 3):
		for q: String in prove:
			m.settings["materia"] = 0 if q == "di sempre" else 1
			Materia.prova_senza = ["figure"] if q == "figure come prima" else []
			if q == "figure come prima":
				for id in sk.dyn:
					var nf := sk.dyn[id].get("node") as Node3D
					if nf != null and is_instance_valid(nf):
						nf.remove_meta("senza_ombra")
						for x: Node in nf.find_children("*", "GeometryInstance3D", true, false):
							if x.has_meta("ombra_tolta"):
								x.remove_meta("ombra_tolta")
								(x as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			sk.sun.shadow_enabled = not q in ["senza ombra sole", "senza ombre"]
			for i in 3:
				(sk.pool[i] as OmniLight3D).shadow_enabled = not q in ["senza ombre fiamme", "senza ombre"]
			if "--blocchi" in OS.get_cmdline_user_args():
				OmbreBlocchi.spenta = q == "blocchi interi"
				if giro == 0 or OmbreBlocchi.spenta or q == "con le ombre minute":      # il tempo di rifare le sagome
					for i in 90:
						await tr.process_frame
				print("MATERIA sagome: ", OmbreBlocchi.conti)
				for k in ([] if true else sk.chunks):
					for ch: Node in (sk.chunks[k]["node"] as Node3D).get_children():
						if ch is MeshInstance3D and not ch.has_meta("ombra0"):
							ch.set_meta("ombra0", (ch as MeshInstance3D).cast_shadow)
						if ch is MeshInstance3D:
							(ch as MeshInstance3D).cast_shadow = 0 if q == "scenario senza ombra" else int(ch.get_meta("ombra0"))
				for id in sk.dyn:
					var nq := sk.dyn[id].get("node") as Node3D
					if nq == null or not is_instance_valid(nq):
						continue
					nq.scale = Vector3.ONE * (0.001 if q == "senza figure" else 1.0)
					for x: Node in nq.find_children("*", "GeometryInstance3D", true, false):
						if not x.has_meta("ombra0"):
							x.set_meta("ombra0", (x as GeometryInstance3D).cast_shadow)
						if q == "con le ombre minute" and nq.has_meta("ombre_minute") and int(x.get_meta("ombra0")) == 0 and not x.has_meta("ombra_tolta") and not nq.get_meta("senza_ombra", false):
							(x as GeometryInstance3D).cast_shadow = 1
							continue
						(x as GeometryInstance3D).cast_shadow = 0 if q == "figure senza ombra" else int(x.get_meta("ombra0"))
			var riga: Array = dati.get_or_add(q, [[], [], [], [], []])
			var t0 := Time.get_ticks_usec()
			for i in (120 if giro == 0 and q == "tutto" else 32):
				m.player.hp = m.player.max_hp
				m.state = "play"
				m.player.position = m.cell_pos(c) + Vector2(sin(i * 0.2) * 40.0, cos(i * 0.2) * 40.0)
				m.day_t = 0.5
				if i == 14:
					sk.set_process(q != "senza skin")
					m.set_process(q != "senza gioco")
					if "--cpu" in OS.get_cmdline_user_args():
						for x: Node in tr.root.find_children("*", "Node2D", true, false):
							if x is Enemy:
								x.set_process(q != "senza nemici")
						for x: Node in tr.root.find_children("*", "CanvasItem", true, false):
							if x.get_script() != null and str(x.get_script().resource_path).get_file() == "hud.gd":
								x.set_process(q != "senza hud")
								(x as CanvasItem).visible = q != "senza hud"
						sk.skin_us = 0
				if i == 31 and "--scatti" in OS.get_cmdline_user_args():
					await RenderingServer.frame_post_draw
					m.get_viewport().get_texture().get_image().save_png("%s/chi_%s_%s.png" % [OS.get_cmdline_user_args()[1].trim_prefix("--dove="), str(c.x), q.replace(" ", "_")])
				await tr.process_frame
				var ora := Time.get_ticks_usec()
				if i >= 18:
					if "--cpu" in OS.get_cmdline_user_args() and i == 31 and q == "tutto":
						print("MATERIA skin per fotogramma %.1f ms" % (sk.skin_us / 1000.0 / 18.0))
					riga[0].append((ora - t0) / 1000.0)
					riga[1].append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
					riga[2].append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
					riga[3].append(RenderingServer.viewport_get_render_info(rid, 1, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
					riga[4].append(RenderingServer.viewport_get_render_info(rid, 1, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000)
				t0 = ora
			sk.set_process(true)
			m.set_process(true)
	for q: String in dati:
		var v: Array = dati[q].map(func(l: Array):
			l.sort()
			return l[l.size() / 2])
		print("MATERIA %-19s fotogramma %5.1f  invio disegni %5.1f  scheda %5.1f ms  ombre %d disegni %d mila" % [q, v[0], v[1], v[2], v[3], v[4]])
	for l: Node in sk.vp.find_children("*", "Light3D", true, false):
		if (l as Light3D).is_visible_in_tree() and (l as Light3D).shadow_enabled:
			print("MATERIA luce con ombra: %s  padre %s  raggio %.0f  dist %.0f" % [l.name, l.get_parent().name, (l as OmniLight3D).omni_range if l is OmniLight3D else -1.0, Vector2((l as Node3D).global_position.x, (l as Node3D).global_position.z).distance_to(sk.pos)])
	var gruppi := {}
	for id in sk.dyn:
		var nd := sk.dyn[id].get("node") as Node3D
		if nd == null or not is_instance_valid(nd):
			continue
		var pz := nd.find_children("*", "MeshInstance3D", true, false).size()
		var dd := Vector2(nd.global_position.x, nd.global_position.z).distance_to(sk.pos)
		var src = instance_from_id(id)
		var chi: String = (str(src.get("kind")) if src != null and src.get("kind") != null else (src.get_class() if src != null else "?")) + ("  VISIBILE" if nd.is_visible_in_tree() else "  nascosto") + ("  vicino" if dd < 24.0 else ("  medio" if dd < 40 else "  LONTANO"))
		var gg: Array = gruppi.get_or_add(chi, [0, 0])
		gg[0] += 1
		gg[1] += pz
	var gk := gruppi.keys()
	gk.sort_custom(func(x, y): return gruppi[x][1] > gruppi[y][1])
	for n: String in gk.slice(0, 16):
		print("MATERIA  figura %-34s quante %d, pezzi %d" % [n, gruppi[n][0], gruppi[n][1]])
	var pesi := {}
	for q: Array in OggettiScene.traccia:
		var tipo := str(q[0]).get_file().get_basename()
		var g2: Array = pesi.get_or_add(tipo, [0, 0])
		g2[0] += 1
		g2[1] += (OggettiScene.dati_di(str(q[0])).get("v", PackedVector3Array()) as PackedVector3Array).size() / 3
	var pk := pesi.keys()
	pk.sort_custom(func(x, y): return pesi[x][1] > pesi[y][1])
	for t: String in pk.slice(0, 26):
		print("MATERIA  oggetto %-26s posati %3d  triangoli %4d mila (%d l'uno)" % [t, pesi[t][0], pesi[t][1] / 1000, pesi[t][1] / pesi[t][0]])
	var tot := 0
	for k in sk.chunks:
		for ch: Node in (sk.chunks[k]["node"] as Node3D).get_children():
			if ch is MeshInstance3D and (ch as MeshInstance3D).mesh is ArrayMesh:
				var tq := 0
				var am := (ch as MeshInstance3D).mesh as ArrayMesh
				for su2 in am.get_surface_count():
					tq += am.surface_get_array_len(su2) / 3
				tot += tq
				if absi(k.x - floori(sk.pos.x / 26.0)) < 2 and absi(k.y - floori(sk.pos.y / 26.0)) < 2:
					print("MATERIA  blocco %s %s %d mila ombra %d" % [k, ch.name, tq / 1000, (ch as MeshInstance3D).cast_shadow])
	print("MATERIA  blocchi in tutto %d mila triangoli in %d blocchi" % [tot / 1000, sk.chunks.size()])
	# censimento: chi sono i disegni
	var conto := {}
	for g: Node in sk.vp.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if not gi.is_visible_in_tree() or not (gi is MeshInstance3D) or (gi as MeshInstance3D).mesh == null:
			continue
		var su: Node = gi
		while su.get_parent() != sk.vp and su.get_parent() != null:
			su = su.get_parent()
		var nome := "blocchi"
		if not gi.has_meta("riquadro"):
			nome = str(su.name).rstrip("0123456789").left(22) + ("" if su.get_script() == null else ":" + str(su.get_script().resource_path.get_file()))
			if su.scene_file_path != "":
				nome = su.scene_file_path.get_base_dir().get_file()
		var r: Array = conto.get_or_add(nome, [0, 0, 0])
		r[0] += 1
		var om := gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r[1] += (gi as MeshInstance3D).mesh.get_surface_count() if om else 0
		var a := RenderingServer.mesh_get_surface((gi as MeshInstance3D).mesh.get_rid(), 0) if (gi as MeshInstance3D).mesh.get_surface_count() > 0 else {}
		if om:
			r[2] += int(a.get("index_count", a.get("vertex_count", 0))) / 3
	var ord := conto.keys()
	ord.sort_custom(func(x, y): return conto[x][1] > conto[y][1])
	for n: String in ord.slice(0, 14):
		print("MATERIA  %-34s maglie %d, con ombra %d, triangoli %d mila" % [n, conto[n][0], conto[n][1], conto[n][2] / 1000])


## --figure: Kilgore e i mostri fermi nello stesso posto e nella stessa posa, grafica di sempre (a) e nuova (b); inoltre un
## primo piano (_a2/_b2) con la camera vicina. --chi_c=scheletro,goblin sceglie le scene
static func _figure(m, sk: W3DSkin, tr: SceneTree, dove: String) -> void:
	m.weather_t = 9999.0
	m.weather_forced = true
	m.set_weather("")
	m.settings["tilt"] = 3
	m.apply_settings()
	var scelte := "eroe,cavaliere_caduto,goblin,scheletro"
	var ora := 0.93
	for x: String in OS.get_cmdline_user_args():
		if x.begins_with("--chi_c="):
			scelte = x.trim_prefix("--chi_c=")
		if x.begins_with("--ora="):
			ora = float(x.trim_prefix("--ora="))
	var c: Vector2i = m.free_near(Vector2i(Vector2(m.SEEDS[0]) + Vector2(-14, 6)))
	var figs: Array = []
	for g in 2:
		m.settings["materia"] = g
		for i in (150 if g == 0 else 50):
			for e in m.enemies.duplicate():
				if is_instance_valid(e):
					e.queue_free()
			m.enemies.clear()
			m.boss = null
			m.player.hp = m.player.max_hp
			m.state = "play"
			m.player.position = m.cell_pos(c)
			m.day_t = ora
			await tr.process_frame
		if figs.is_empty():
			var nomi := scelte.split(",")
			for i in nomi.size():
				var h := sk._make_disegno(nomi[i])
				h.scale = Vector3.ONE * W3DSkin.DISEGNO_SCALA
				var x := sk.pos.x + (i - (nomi.size() - 1) * 0.5) * 2.0
				var z := sk.pos.y + 1.7
				h.position = Vector3(x, sk._disegno_y(x, z), z)
				h.rotation.y = PI + (i - 1.5) * 0.25
				figs.append(h)
			for i in 20:
				await tr.process_frame
		await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png("%s/figure_%s.png" % [dove, "ab"[g]])
		# primo piano: la stessa vista, piu' stretta
		var h0: float = sk.cam.fov
		for i in 40:
			sk.cam.fov = 11.0
			m.player.position = m.cell_pos(c)
			m.day_t = ora
			await tr.process_frame
			sk.cam.fov = 11.0
		sk.cam.fov = 11.0
		await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png("%s/figure2_%s.png" % [dove, "ab"[g]])
		sk.cam.fov = h0
	print("MATERIA figure fatte: ", scelte)


## --fila=carro_1,barile_2;mulino_1,granaio_1 : gli oggetti in fila nel mondo, col terreno sgombro, una foto per ogni gruppo:
## prima (fila_0a.png) e dopo (fila_0b.png). [--ora=0.5] [--stretta: camera piu' vicina, per gli oggetti piccoli]
static func _fila(m, sk: W3DSkin, tr: SceneTree, dove: String, quali: String) -> void:
	var ora := 0.5
	for x: String in OS.get_cmdline_user_args():
		if x.begins_with("--ora="):
			ora = float(x.trim_prefix("--ora="))
	m.settings["tilt"] = 3
	m.settings["antialias"] = 2
	m.settings["auto_fire"] = false
	for ch in m.get_children():
		if ch is CanvasLayer:
			ch.visible = false
	var c: Vector2i = m.free_near(Vector2i(Vector2(m.SEEDS[0]) + Vector2(38, 14)))
	var gruppi := quali.split(";")
	for g in ([1] if "--solonuova" in OS.get_cmdline_user_args() else [0, 1]):
		m.settings["materia"] = g
		m.apply_settings()
		for i in 40:      # la grafica nuova si accende dopo qualche fotogramma
			m.state = "play"
			m.player.position = m.cell_pos(c)
			await tr.process_frame
		for k in gruppi.size():
			var nomi := gruppi[k].split(",")
			var o := W3DBuilder.new()
			var x := 0.0
			var pos: Array = []
			for nm: String in nomi:
				OggettiScene.assicura(nm.rstrip("0123456789").trim_suffix("_"))
				var d: Dictionary = OggettiScene._per_path["res://scenes/oggetti/%s/%s.tscn" % [nm.rstrip("0123456789").trim_suffix("_"), nm]]
				var b := AABB((d["v"] as PackedVector3Array)[0], Vector3.ZERO)
				for v in d["v"]:
					b = b.expand(v)
				pos.append([d, x - b.position.x])
				x += b.size.x + 0.7
			var lamps: Array = []
			for q: Array in pos:
				OggettiScene._aggiungi(o, q[0], Transform3D(Basis.IDENTITY, Vector3(c.x + 0.5 - sk.world_off.x + float(q[1]) - x * 0.5, 0.0, c.y - (0.6 if "--alti" in OS.get_cmdline_user_args() else 2.4) - sk.world_off.y)), [], lamps)
			var mi := MeshInstance3D.new()
			mi.mesh = o.mesh()
			mi.material_override = sk.mat
			mi.position = Vector3(sk.world_off.x, 0.0, sk.world_off.y)
			mi.extra_cull_margin = 1000.0
			sk.vp.add_child(mi)
			for i in (150 if k == 0 else 30):
				for e in m.enemies.duplicate():
					if is_instance_valid(e) and e.position.distance_to(m.player.position) < 600.0:
						e.queue_free()
						m.enemies.erase(e)
				for ch: Vector2i in sk.chunks:
					var omi: Variant = sk.chunks[ch].get("omi")
					if omi is Node3D:
						(omi as Node3D).visible = false
				m.boss = null
				m.player.hp = m.player.max_hp
				m.state = "play"
				m.player.position = m.cell_pos(c)
				m.day_t = ora
				m.set_weather("")
				m.weather_t = 9999.0
				m.weather_forced = true
				await tr.process_frame
			if "--stretta" in OS.get_cmdline_user_args():
				for i in 12:
					sk.cam.fov = 16.0
					await tr.process_frame
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_png("%s/fila_%d%s.png" % [dove, k, "ab"[g]])
			print("MATERIA fila %d %s vertici %d fov %.1f" % [k, "ab"[g], o.v.size(), sk.cam.fov])
			mi.queue_free()


## --luogo=d7;300_410 [--ora=]: scatti in una cella qualsiasi (d7 = davanti alla cattedrale, torre = al campanile), vecchia (a) e nuova (b)
static func _luogo(m, sk: W3DSkin, tr: SceneTree, dove: String, quali: String) -> void:
	var ora := 0.5
	for x: String in OS.get_cmdline_user_args():
		if x.begins_with("--ora="):
			ora = float(x.trim_prefix("--ora="))
	m.settings["tilt"] = 3
	m.settings["antialias"] = 2
	m.settings["materia"] = 1
	m.apply_settings()
	OggettiScene.tracciare = true
	for ch in m.get_children():
		if ch is CanvasLayer:
			ch.visible = false
	for g in ([1] if "--solonuova" in OS.get_cmdline_user_args() else [0, 1]):
		m.settings["materia"] = g
		var k := 0
		for q: String in quali.split(";"):
			var c := Vector2i(int(q.get_slice("_", 0)), int(q.get_slice("_", 1)))
			if q == "d7":
				c = m.ENTR["d7"] + Vector2i(0, 3)
			elif q == "torre":
				c = m.torre_rect().position + Vector2i(4, 12)
			elif q == "rito":      # la collina del libro
				c = m.rito_cell() + Vector2i(0, 3)
			for big: Dictionary in m.world_plan.get("large", []):      # castle_ruin_dx_dz: una grande rovina, spostati di tanto
				if q.begins_with(str(big["kind"])):
					var sp := q.trim_prefix(str(big["kind"]) + "_").split("_")
					var gi := CastelloIngresso._gira(big, Vector2(float(sp[0]), float(sp[1])))
					c = big["pos"] as Vector2i + Vector2i(gi.round())
					break
			await _pronti(m, sk, tr, c)
			for i in 60:
				for e in m.enemies.duplicate():
					if is_instance_valid(e) and e.position.distance_to(m.player.position) < 500.0:
						e.queue_free()
						m.enemies.erase(e)
				m.boss = null
				m.player.hp = m.player.max_hp
				m.state = "play"
				m.player.position = m.cell_pos(c)
				m.day_t = ora
				m.set_weather("")
				m.weather_t = 9999.0
				m.weather_forced = true
				await tr.process_frame
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_png("%s/luogo_%d%s.png" % [dove, k, "ab"[g]])
			print("MATERIA luogo %s cella %s accesa=%s triangoli=%d" % [q, c, Materia.accesa, sk.vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)])
			for q2: Array in OggettiScene.traccia:      # che cosa c'e' attorno
				var dq := Vector2(q2[1].x, q2[1].z) + sk.world_off - Vector2(c)
				if dq.length() < 14.0 and not "rituale" in str(q2[0]):
					print("ATTORNO %s a %s quota %.1f" % [str(q2[0]).get_file(), dq.round(), q2[1].y])
			k += 1


## aspetta che i blocchi attorno siano ricostruiti con la grafica appena scelta: prima si misurava la nuova coi pezzi della vecchia
static func _pronti(m, sk: W3DSkin, tr: SceneTree, c: Vector2i) -> void:
	var quieti := 0
	for i in 1500:
		m.state = "play"
		m.player.hp = m.player.max_hp
		m.player.position = m.cell_pos(c)
		await tr.process_frame
		quieti = quieti + 1 if i > 10 and sk.jobs.is_empty() and sk.pending_rebuild.is_empty() else 0
		if quieti > 8:
			print("MATERIA blocchi pronti in %d fotogrammi" % i)
			return
	print("MATERIA blocchi NON pronti")





## --costi [--la=x_y]: dove va il tempo del processore. Spegne un tipo di script alla volta e guarda quanto si accorcia il fotogramma
static func _costi(m, sk: W3DSkin, tr: SceneTree) -> void:
	var c: Vector2i = m.free_near(Vector2i(Vector2(m.SEEDS[0]) + Vector2(4, 10)))
	for x: String in OS.get_cmdline_user_args():
		if x.begins_with("--la="):
			c = m.free_near(Vector2i(int(x.trim_prefix("--la=").get_slice("_", 0)), int(x.get_slice("_", 1))))
	m.settings["tilt"] = 3
	m.settings["antialias"] = 2
	m.settings["materia"] = 1
	m.apply_settings()
	await _pronti(m, sk, tr, c)
	var gira := func(n: int) -> float:
		var t: Array = []
		for i in n:
			var t0 := Time.get_ticks_usec()
			m.state = "play"
			m.player.hp = m.player.max_hp
			m.player.position = m.cell_pos(c)
			m.day_t = 0.5
			await tr.process_frame
			if i > 4:
				t.append((Time.get_ticks_usec() - t0) / 1000.0)
		t.sort()
		return t[t.size() / 2]
	await gira.call(60)
	if "--passeggiata" in OS.get_cmdline_user_args():      # si cammina avanti e indietro per 40 celle: mediana, media, peggiori
		for g: int in ([0, 1] if "--duegrafiche" in OS.get_cmdline_user_args() else [1]):
			m.settings["materia"] = g
			await _pronti(m, sk, tr, c)
			var t: Array = []
			var p0: Vector2 = m.cell_pos(c)
			for i in 700:
				var t0 := Time.get_ticks_usec()
				m.state = "play"
				m.player.hp = m.player.max_hp
				m.player.position = p0 + Vector2(sin(i * TAU / 700.0) * 20.0 * 16.0, 0.0)
				m.day_t = 0.5
				await tr.process_frame
				if i > 10:
					t.append((Time.get_ticks_usec() - t0) / 1000.0)
			t.sort()
			var so := 0.0
			for x: float in t:
				so += x
			print("MATERIA passeggiata %s  mediana %.1f  media %.1f  1%% peggiore %.0f  peggiore %.0f ms  oltre 40 ms: %d" % [["vecchia", "nuova"][g], t[t.size() / 2], so / t.size(), t[int(t.size() * 0.99)], t[-1], t.filter(func(x): return x > 40.0).size()])
		return
	var u0 := [sk.skin_us, sk.wu_us, sk.sync_us, sk.fx_us, sk.lamp_us]
	Materia.pf.clear()
	var base: float = await gira.call(100)
	var pk := Materia.pf.keys()      # solo quando gli script sono strumentati a mano (tempi per istruzione)
	pk.sort_custom(func(x, y): return Materia.pf[x] > Materia.pf[y])
	for x: String in pk.slice(0, 30):
		print("MATERIA pf %-28s %.2f ms" % [x, Materia.pf[x] / 100000.0])
	if "--solopf" in OS.get_cmdline_user_args():
		return
	var u1 := [sk.skin_us, sk.wu_us, sk.sync_us, sk.fx_us, sk.lamp_us]
	print("MATERIA fotogramma %.1f ms, dentro il motore 3D: tutto %.2f  mondo %.2f  figure %.2f  effetti %.2f  luci %.2f" % ([base] + range(5).map(func(i): return (u1[i] - u0[i]) / 100000.0)))
	print("MATERIA process %.1f fisica %.1f nodi %d oggetti %d" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT)])
	var gruppi := {}
	var pila: Array = [tr.root]
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		pila.append_array(n.get_children())
		if n.is_processing() or n.is_physics_processing() or n.is_processing_internal():
			var sc: Script = n.get_script()
			(gruppi.get_or_add(sc.resource_path.get_file() if sc != null else n.get_class(), []) as Array).append(n)
	var righe: Array = []
	for g: String in gruppi:
		var prima: float = await gira.call(24)
		var stato: Array = []
		for n in gruppi[g]:
			if is_instance_valid(n):
				stato.append([n, n.is_processing(), n.is_physics_processing(), n.is_processing_internal()])
				n.set_process(false)
				n.set_physics_process(false)
				n.set_process_internal(false)
		var senza: float = await gira.call(24)
		for q in stato:
			if is_instance_valid(q[0]):
				q[0].set_process(q[1])
				q[0].set_physics_process(q[2])
				q[0].set_process_internal(q[3])
		righe.append([prima - senza, g, stato.size()])
	righe.sort_custom(func(a, b): return a[0] > b[0])
	for q in righe.slice(0, 14):
		print("MATERIA   %-34s x%-4d vale %.1f ms" % [q[1], q[2], q[0]])


## --scalata=rampa:strada,...: la torre della scalata negli stessi punti, prima (a) e dopo (b), coi tempi
static func _scalata(m, sk: W3DSkin, tr: SceneTree, dove: String, quali: String) -> void:
	for g in ([1] if "--solonuova" in OS.get_cmdline_user_args() else [0, 1]):
		m.settings["materia"] = g
		var t0 := Time.get_ticks_msec()
		m.climb_practice_start()
		var tower: ClimbTower = m.ufo
		print("MATERIA torre %s pronta in %d ms" % ["ab"[g], Time.get_ticks_msec() - t0])
		tower.rules.no_foes = true
		tower.rules.no_bells = true
		for x: String in quali.split(","):
			var f := int(x.get_slice(":", 0))
			await ClimbTest.place(m, tower, f, float(x.get_slice(":", 1)))
			tower.fade = 0.0
			var t1 := Time.get_ticks_usec()
			for i in 60:
				await tr.process_frame
			var ms := (Time.get_ticks_usec() - t1) / 60000.0
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_png("%s/torre_%s_%s.png" % [dove, x.replace(":", "_"), "ab"[g]])
			print("MATERIA torre %s %s  %.1f ms  accesa=%s" % [x, "ab"[g], ms, Materia.accesa])
		if "--vetta" in OS.get_cmdline_user_args():      # anche il duello con Gigowatt
			tower.rules.no_foes = false
			tower.rules.intro_done = true
			tower.jump_to_summit()
			for k in 4:
				var tv := Time.get_ticks_usec()
				for i in [200, 120, 120, 120][k]:
					m.player.hp = m.player.max_hp
					tower.fade = 0.0
					await tr.process_frame
				await RenderingServer.frame_post_draw
				m.get_viewport().get_texture().get_image().save_png("%s/vetta_%d_%s.png" % [dove, k, "ab"[g]])
				print("MATERIA vetta %d %s duello=%s  %.1f ms" % [k, "ab"[g], tower.rules.boss.active(), (Time.get_ticks_usec() - tv) / 1000.0 / [200, 120, 120, 120][k]])
		m.climb_practice_end(false)
		for i in 5:
			await tr.process_frame


## un fotogramma di gioco tranquillo: niente nemici di passaggio, ora ferma, eroe in vita
static func _quieto(m, tr: SceneTree, ora: float, tieni: Array = []) -> void:
	for e in m.enemies.duplicate():
		if is_instance_valid(e) and not e in tieni and e.position.distance_to(m.player.position) < 600.0:
			e.queue_free()
			m.enemies.erase(e)
	m.player.hp = m.player.max_hp
	m.state = "play"
	m.day_t = ora
	m.set_weather("")
	m.weather_t = 9999.0
	m.weather_forced = true
	await tr.process_frame


static func _scatta(m, dove: String, nome: String) -> void:
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dove, nome])
	if Tracce.img != null and nome in ["orme", "sangue"]:
		var im := Tracce.img.duplicate() as Image
		im.convert(Image.FORMAT_RGB8)
		im.save_png("%s/%s_mappa.png" % [dove, nome])
		print("MATERIA mappa: centro ", Tracce._centro, " segni ", Tracce._segni.size(), " passi ", Tracce._passi.size())


## il mondo che reagisce: ogni voce e' orme, sangue, corvi, oppure il tipo di un pezzo da rompere (barrel, grave, tree...)
static func _reagisce(m, sk: W3DSkin, tr: SceneTree, dove: String, quali: String) -> void:
	var ora := 0.5
	var fov := 20.0
	for x: String in OS.get_cmdline_user_args():
		if x.begins_with("--ora="):
			ora = float(x.trim_prefix("--ora="))
	m.settings["materia"] = 1
	m.settings["tilt"] = 3
	m.settings["auto_fire"] = false
	m.apply_settings()
	for ch in m.get_children():
		if ch is CanvasLayer:
			ch.visible = false
	var c: Vector2 = m.cell_pos(m.free_near(Vector2i(Vector2(m.SEEDS[0]) + Vector2(38, 14))))
	for i in 150:
		m.player.position = c
		await _quieto(m, tr, ora)
	for q: String in quali.split(","):
		var t0 := Time.get_ticks_msec()
		if q == "orme" or q == "sangue":
			var p := c
			if q == "orme":
				for i in 330:      # una curva a esse
					p += Vector2.from_angle(sin(i * 0.030) * 1.7) * 0.9
					m.player.position = p
					sk.cam.fov = fov
					await _quieto(m, tr, ora)
				await _scatta(m, dove, "orme")
				c = p
			else:
				for k in 3:
					var e: Enemy = m.spawn_enemy("ghoul", c + Vector2(26 + k * 22, -14 + k * 16), 1.0)
					for i in 6:
						await _quieto(m, tr, ora, [e])
					if is_instance_valid(e):
						e.hurt(3.0, Vector2(1, 0.2), 0.0)
						for i in 8:
							await _quieto(m, tr, ora, [e])
						if is_instance_valid(e):
							e.hurt(99999.0, Vector2(1, 0.2), 0.0)
					for i in 10:
						await _quieto(m, tr, ora, [e])
				for i in 60:
					sk.cam.fov = fov
					await _quieto(m, tr, ora)
				await _scatta(m, dove, "sangue")
		elif q.begins_with("fuoco_"):      # fuoco_tree, fuoco_barrel, fuoco_casa: si accende e si guarda crescere
			var tipo := q.trim_prefix("fuoco_")
			var tr2: Array = Incendio.pezzi(sk, m.player.position, 700.0).filter(func(v: Dictionary) -> bool: return (v.has("casa") if tipo == "casa" else str(v["kind"]) == tipo and Incendio.secco(sk, v) > 0.5))
			tr2.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["px"] as Vector2).distance_to(m.player.position) < (b["px"] as Vector2).distance_to(m.player.position))
			print("MATERIA %s: %d  secchezza alberi: %s" % [q, tr2.size(), str(Incendio.pezzi(sk, m.player.position, 700.0).filter(func(v: Dictionary) -> bool: return str(v["kind"]) == "tree").slice(0, 8).map(func(v: Dictionary) -> float: return Incendio.secco(sk, v)))])
			if tr2.is_empty():
				continue
			var v: Dictionary = tr2[0]
			var hp0: float = m.player.hp
			for i in 30:
				m.player.position = (v["px"] as Vector2) + Vector2(-40, 44)
				await _quieto(m, tr, ora)
			var tf := Time.get_ticks_usec()
			for i in 40:
				await _quieto(m, tr, ora)
			var prima := (Time.get_ticks_usec() - tf) / 40000.0
			Incendio.attacca(sk, v, 0)
			var t := 0.0
			var k := 0
			var nf := 0
			tf = Time.get_ticks_usec()
			while t < 21.0 and k < 5:
				sk.cam.fov = 30.0
				await _quieto(m, tr, ora)
				nf += 1
				t += sk.get_process_delta_time()
				if t > [1.5, 4.0, 8.0, 13.0, 18.0][k]:
					print("MATERIA %s t %.1f  %.1f ms (prima %.1f)  fuochi %d erba %d" % [q, t, (Time.get_ticks_usec() - tf) / 1000.0 / nf, prima, Incendio.fuochi.size(), Incendio.erba.size()])
					await _scatta(m, dove, "%s_%d" % [q, k])
					k += 1
					nf = 0
					tf = Time.get_ticks_usec()
			m.player.position = (v["px"] as Vector2)      # dentro il fuoco si brucia?
			if not Incendio.fuochi.is_empty():
				m.player.position = (Incendio.fuochi[0]["p"] as Vector2) * 16.0
				m.player.hp = m.player.max_hp
				m.state = "play"
				Incendio._scotta(sk, Incendio.fuochi[0]["p"], 1.0, 1.0)
				print("MATERIA scotta: vita %.1f su %.1f" % [m.player.hp, m.player.max_hp])
			Incendio.via(sk)
		elif q == "gesti":      # chi si volta, le finestre che si spengono, il fulmine nell'acqua
			print("MATERIA girevoli %d pozzi %d" % [Vita.girevoli.size(), Vita.pozzi.size()])
			var visti := 0
			for g: Dictionary in Vita.girevoli.duplicate():
				if visti >= 2 or not is_instance_valid(g["n"]):
					continue
				var pg := (Vector2(g["p"].x, g["p"].z) + sk.world_off) * 16.0
				for i in 320:
					m.player.position = pg + Vector2(-48, 40)
					m.player.face = Vector2(-1, 0)
					sk.cam.fov = 16.0
					await _quieto(m, tr, ora)
					if i == 30:
						await _scatta(m, dove, "gira_%d_a" % visti)
				await _scatta(m, dove, "gira_%d_b" % visti)
				print("MATERIA gira %d raggio %.2f angolo %.2f" % [visti, g["r"], g["ang"]])
				visti += 1
			var casa: Array = Incendio.pezzi(sk, m.cell_pos(m.SEEDS[0]), 500.0).filter(func(v: Dictionary) -> bool: return v.has("casa"))
			if not casa.is_empty():
				var pc: Vector2 = casa[0]["px"]
				for i in 60:
					m.player.position = pc + Vector2(-330, 200)
					await _quieto(m, tr, 0.97)
				for i in 70:
					m.player.position = pc + Vector2(-40, 100)
					sk.cam.fov = 26.0
					await _quieto(m, tr, 0.97)
				print("MATERIA case buie ", Vita.buie.size(), " fiducia ", VillageMind.trust(m))
				await _scatta(m, dove, "finestre")
			var ac := Vector2.ZERO      # la riva piu' vicina
			var qui := Vector2i(Vector2(m.SEEDS[0]) + Vector2(70, 10))
			for i in 200:
				m.player.position = m.cell_pos(m.free_near(qui))
				await _quieto(m, tr, ora)
			for ra in range(1, 90):
				for ang in 48:
					var ca := qui + Vector2i(Vector2.from_angle(TAU * ang / 48.0) * ra)
					if ac == Vector2.ZERO and m.inb(ca) and m.water[m.idx(ca)] == 1:
						ac = Vector2(ca) * 16.0 + Vector2(8, 8)
			if ac != Vector2.ZERO:
				var riva: Vector2 = m.cell_pos(m.free_near(Vector2i((ac / 16.0).floor())))
				for i in 80:
					m.player.position = riva
					sk.cam.fov = 18.0
					await _quieto(m, tr, ora)
				await _scatta(m, dove, "riva")
				Reazioni.conduce(m, ac)
				print("MATERIA fulmine in acqua: ", Reazioni.zone(m).map(func(z: Variant) -> String: return z.tipo))
				for i in 14:
					await _quieto(m, tr, ora)
				await _scatta(m, dove, "riva_fulmine")
				Vita.ratti(m, m.player.position + Vector2(30, 0), "barrel")
		elif q.begins_with("posti_"):      # posti_x:z;x:z  si puo' mettere li' un campanile caduto?
			for s: String in q.trim_prefix("posti_").split(";"):
				var w := Vector2(float(s.get_slice(":", 0)), float(s.get_slice(":", 1))) + sk.world_off
				var male := 0
				var alto := Vector2(INF, -INF)
				for dy in range(-3, 4):
					for dx in range(-3, 4):
						var ce := Vector2i(w.floor()) + Vector2i(dx, dy)
						if not m.inb(ce) or m.water[m.idx(ce)] != 0 or m.road[m.idx(ce)] != 0 or (absi(dx) < 3 and absi(dy) < 3 and not m.free_at(m.cell_pos(ce), 6.0)):
							male += 1
						var h: float = sk.elev_at(w.x + dx, w.y + dy)
						alto = Vector2(minf(alto.x, h), maxf(alto.y, h))
				print("MATERIA posto %s male %d dislivello %.2f" % [s, male, alto.y - alto.x])
		elif q.begins_with("fai_"):      # fai_sarcofago, fai_corda, fai_campana, fai_pira, fai_torcia: i gesti di Kilgore (Gesti)
			await _fai(m, sk, tr, dove, q.trim_prefix("fai_"), ora)
		elif q == "magie":      # la nova, la torcia rovesciata e la pioggia
			var secchi: Array = sk.pezzi_vicini(m.player.position, 700.0, ["legno", "molle"]).filter(func(v: Dictionary) -> bool: return Incendio.secco(sk, v) > 0.5)
			m.player.position = (secchi[0]["px"] as Vector2) + Vector2(18, 18)
			for i in 20:
				await _quieto(m, tr, ora)
			m.player._nova(60.0, 1.0, 1)
			await _quieto(m, tr, ora)
			print("MATERIA nova: fuochi %d erba %d" % [Incendio.fuochi.size(), Incendio.erba.size()])
			for i in 60:
				await _quieto(m, tr, ora)
			m.weather = "rain"
			var tp := 0.0
			while tp < 12.0 and not (Incendio.fuochi.is_empty() and Incendio.erba.is_empty()):
				m.weather = "rain"
				await tr.process_frame
				tp += sk.get_process_delta_time()
			print("MATERIA pioggia: spento in %.1f s, fuochi %d" % [tp, Incendio.fuochi.size()])
			await _quieto(m, tr, ora)
			Incendio.via(sk)
			var lumi: Array = sk.pezzi_vicini(m.player.position, 900.0, ["metallo"]).filter(func(v: Dictionary) -> bool: return str(v["kind"]) == "lamp")
			if not lumi.is_empty():
				var v: Dictionary = lumi[0]
				m.player.position = (v["px"] as Vector2) + Vector2(-26, 26)
				for i in 30:
					await _quieto(m, tr, ora)
				sk._crolla(v["chunk"], v["kind"], v["p"], v["mat"], v["px"])
				for i in 90:
					await _quieto(m, tr, ora)
				print("MATERIA torcia rovesciata: fuochi %d erba %d" % [Incendio.fuochi.size(), Incendio.erba.size()])
				await _scatta(m, dove, "torcia")
			Incendio.via(sk)
		elif q == "paesani":      # il fuoco in mezzo al paese: chi scappa e chi spegne
			m.day_t = ora
			m.player.position = m.cell_pos(m.SEEDS[0]) + Vector2(0, 40)
			for i in 90:
				await _quieto(m, tr, ora)
			var gente: Array = m.villagers.filter(func(p: Variant) -> bool: return is_instance_valid(p) and not p.echo and p.visible and p.position.distance_to(m.player.position) < 420.0)
			var scelto: Dictionary = {}
			var me := INF
			for v: Dictionary in Incendio.pezzi(sk, m.player.position, 420.0):
				if v.has("casa") or not str(v["kind"]) in ["barrel", "crate", "hay", "woodpile", "cart", "fence", "thing"]:
					continue
				var tot := 0.0
				for p: Node2D in gente:
					tot += minf(p.position.distance_to(v["px"]), 200.0)
				if tot < me:
					me = tot
					scelto = v
			print("MATERIA paesani attorno ", gente.size(), " fuoco a ", scelto.get("kind", "nessuno"))
			if scelto.is_empty():
				continue
			var spento_a := -1.0
			Incendio.attacca(sk, scelto, 0)
			var t := 0.0
			var k := 0
			while t < 15.0:
				m.player.position = (scelto["px"] as Vector2) + Vector2(-70, 60)
				sk.cam.fov = 30.0
				await _quieto(m, tr, ora)
				t += sk.get_process_delta_time()
				if k < 5 and t > [1.0, 3.0, 5.5, 8.5, 12.0][k]:
					var st := {}
					for p: Variant in gente:
						if is_instance_valid(p):
							st[p.state] = int(st.get(p.state, 0)) + 1
					print("MATERIA paesani t %.1f %s fuochi %d bagno %.2f" % [t, str(st), Incendio.fuochi.size(), float(Incendio.fuochi[0]["bagno"]) if not Incendio.fuochi.is_empty() else -1.0])
					await _scatta(m, dove, "paesani_%d" % k)
					k += 1
				if spento_a < 0.0 and Incendio.fuochi.is_empty():
					spento_a = t
			print("MATERIA paesani spento a ", spento_a)
			Incendio.via(sk)
		elif q == "corvi":
			var vi: Dictionary = {}
			for d: Dictionary in Corvi.vivi:
				if is_instance_valid(d["n"]) and (vi.is_empty() or (d["n"] as Node3D).global_position.distance_to(Vector3(sk.pos.x, 0, sk.pos.y)) < (vi["n"] as Node3D).global_position.distance_to(Vector3(sk.pos.x, 0, sk.pos.y))):
					vi = d
			print("MATERIA corvi vivi: ", Corvi.vivi.size())
			if vi.is_empty():
				continue
			var n := vi["n"] as Node3D
			var w := (Vector2(n.position.x, n.position.z) + sk.world_off) * 16.0
			for i in 40:
				m.player.position = w + Vector2(-60, 52)
				sk.cam.fov = 26.0
				await _quieto(m, tr, ora)
			await _scatta(m, dove, "corvi_0")
			for i in 160:
				if is_instance_valid(n) and int(vi["stato"]) == 0:
					m.player.position = m.player.position.move_toward(w, 1.5)
				sk.cam.fov = 26.0
				await _quieto(m, tr, ora)
				if is_instance_valid(n) and int(vi["stato"]) == 2 and int(float(vi["t"]) * 60) % 9 < 3 and float(vi["t"]) > 5.0:
					await _scatta(m, dove, "corvi_%d" % (1 + int((6.0 - float(vi["t"])) * 5.0)))
		else:
			var trovati: Array = sk.pezzi_vicini(m.player.position, 700.0, ["legno", "molle", "pietra", "metallo"]).filter(func(v: Dictionary) -> bool: return str(v["kind"]) == q)
			trovati.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["px"] as Vector2).distance_to(m.player.position) < (b["px"] as Vector2).distance_to(m.player.position))
			print("MATERIA %s vicini: %d" % [q, trovati.size()])
			if trovati.is_empty():
				continue
			var v: Dictionary = trovati[0]
			for i in 40:
				m.player.position = (v["px"] as Vector2) + Vector2(-20, 24)
				sk.cam.fov = fov * (1.6 if q == "tree" else 1.0)
				await _quieto(m, tr, ora)
			await _scatta(m, dove, q + "_0")
			var peggio := 0
			sk._crolla(v["chunk"], v["kind"], v["p"], v["mat"], v["px"])
			print("MATERIA %s rottura %.1f ms, pezzi %d alberi %d" % [q, Rottami.ms, Rottami.pezzi.size(), Rottami.alberi.size()])
			var t := 0.0
			var k := 1
			for i in 400:
				var u := Time.get_ticks_usec()
				sk.cam.fov = fov * (1.6 if q == "tree" else 1.0)
				await _quieto(m, tr, ora)
				peggio = maxi(peggio, Time.get_ticks_usec() - u)
				t += sk.get_process_delta_time()
				if k < 4 and t > [0.0, 0.25, 0.8, 3.2][k]:
					await _scatta(m, dove, "%s_%d" % [q, k])
					k += 1
				if k >= 4:
					break
			print("MATERIA %s fotogramma peggiore %.0f ms" % [q, peggio / 1000.0])
		print("MATERIA reagisce %s in %d ms" % [q, Time.get_ticks_msec() - t0])


const DOVE_FAI := {"sarcofago": ["sarcofago_1", "sarcofago_3"], "corda": ["forca_1"], "campana": ["campana_dei_morti"], "pira": ["pira_1"], "torcia": ["lampione_4"]}


## si cerca nei blocchi salvati l'oggetto piu' vicino al paese, ci si va e si preme il tasto
static func _fai(m, sk: W3DSkin, tr: SceneTree, dove: String, tipo: String, ora: float) -> void:
	var posti: Array = []
	for f: String in DirAccess.get_files_at("res://scenes/mondo/blocchi"):
		var te := FileAccess.get_file_as_string("res://scenes/mondo/blocchi/" + f)
		for nome: String in DOVE_FAI[tipo]:
			var da := te.find("[node name=\"" + nome)
			if da >= 0:
				var x := te.substr(te.find("Transform3D(", da) + 12, 200).get_slice(")", 0).split(",")
				posti.append(Vector2(float(x[9]), float(x[11])))
	var qui: Vector2 = m.cell_pos(m.SEEDS[0]) / 16.0 - sk.world_off
	posti.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(qui) < b.distance_to(qui))
	var n := 0
	for q: Vector2 in posti.slice(0, 2 if tipo in ["sarcofago", "corda"] else 1):
		var p: Vector2 = (q + sk.world_off) * 16.0
		var fatto := false
		for g: Vector2 in [Vector2(0, 30), Vector2(0, 40), Vector2(26, 0), Vector2(-26, 0), Vector2(40, 0), Vector2(-40, 0), Vector2(0, -34)]:
			for i in 60 if g == Vector2(0, 30) else 14:
				m.player.position = p + g
				sk.cam.fov = 18.0
				await _quieto(m, tr, ora)
			if Gesti.azione(m) != "":
				fatto = true
				break
		if not fatto:
			for k: Vector2i in sk.chunks:
				var ob: Variant = sk.chunks[k].get("o")
				for g: Array in (ob as W3DBuilder).gesti if ob is W3DBuilder else []:
					var gp := Vector2((g[1] as Transform3D).origin.x, (g[1] as Transform3D).origin.z)
					if gp.distance_to(q) < 4.0:
						var vic: Array = (sk.chunks[k]["pieces"] as Array).filter(func(z: Dictionary) -> bool: return (z["p"] as Vector2).distance_to(gp) < 3.0).map(func(z: Dictionary) -> String: return "%s %s %d" % [z["kind"], (z["p"] as Vector2) - gp, int(z["v1"]) - int(z["v0"])])
						print("MATERIA perche: gesto ", g[0], " eroe a ", m.player.position / 16.0 - p / 16.0, " combatte ", Vita._combatte(m), " fatti ", Gesti._fatti(m), " pezzi ", vic)
		print("MATERIA fai %s: posto %s azione «%s» prompt «%s» luce %.2f vista %.2f" % [tipo, p / 16.0, Gesti.azione(m), m.prompt, Gesti.luce(m), Gesti.vista(m)])
		await _scatta(m, dove, "fai_%s_%d_a" % [tipo, n])
		if not fatto:
			n += 1
			continue
		var mosche: Array = []
		if tipo == "campana":
			for k in 4:
				mosche.append(m.spawn_enemy("ghoul", p + Vector2.from_angle(k * 1.6) * 300.0, 1.0))
				(mosche[k] as Enemy).awake = false
		Gesti.premi(m)
		var t := 0.0
		var foto := 0
		var quando: Array = [0.8, 1.6, 4.5] if tipo != "campana" else [1.0, 5.0, 11.0]
		while foto < quando.size():
			sk.cam.fov = 18.0
			await _quieto(m, tr, ora, m.enemies.duplicate())
			t += sk.get_process_delta_time()
			if t > float(quando[foto]):
				await _scatta(m, dove, "fai_%s_%d_%d" % [tipo, n, foto])
				foto += 1
		if tipo in ["corda", "sarcofago"]:      # il blocco si ricarica: deve restare com'e'
			for k: Vector2i in sk.chunks.keys():
				var nk := (sk.chunks[k]["node"] as Node3D).position
				if Vector2(nk.x, nk.z).distance_to(q + sk.world_off) < 40.0:
					sk._rebuild_world_chunk(k)
			for i in 150:
				sk.cam.fov = 18.0
				await _quieto(m, tr, ora)
			await _scatta(m, dove, "fai_%s_%d_ricaricato" % [tipo, n])
			print("MATERIA ricaricato: azione «%s»" % Gesti.azione(m))
		print("MATERIA fai %s dopo: luce %.2f vista %.2f nemici %d distanze %s mosse %d" % [tipo, Gesti.luce(m), Gesti.vista(m), m.enemies.size(), str(mosche.filter(func(e: Variant) -> bool: return is_instance_valid(e)).map(func(e: Enemy) -> int: return int(e.position.distance_to(p)))), Gesti._mosse.size()])
		n += 1


## --casa=d1,d6 --vivo : i sotterranei che reagiscono (StanzaViva). Rompe, brucia, macchia, spegne; una foto per passo
static func _vivo(m, sk: W3DSkin, tr: SceneTree, dove: String, casa: String) -> void:
	m.settings["materia"] = 1
	m.build_area(casa.replace("_", "|") if casa.begins_with("int_") else casa)
	var pulisci := func() -> void:
		for e in m.enemies.duplicate():
			if is_instance_valid(e):
				m.enemies.erase(e)
				e.queue_free()
	pulisci.call()
	var dov: Array = [m.player.position]      # le lambda copiano i valori: serve un contenitore
	var aspetta := func(s: float) -> void:
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < s * 1000.0:
			m.state = "play"
			m.player.hp = m.player.max_hp
			m.player.position = dov[0]
			await tr.process_frame
	var foto := func(n: String) -> void:
		await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png("%s/vivo_%s_%s.png" % [dove, casa, n])
	await aspetta.call(1.0)
	print("VIVO %s attiva=%s arredi che cedono %d, torce %d" % [casa, StanzaViva.attiva(m), StanzaViva.pezzi.size(), StanzaViva._torce(m).size()])
	# il punto con piu' arredi vicini, possibilmente con una torcia
	var ch := Vector2i.ZERO
	var voto := -1.0
	for k: Vector2i in StanzaViva.pezzi:
		var p: Vector2 = StanzaViva.pezzi[k]["pieces"][0]["p"]
		var n := 0.0
		for k2: Vector2i in StanzaViva.pezzi:
			var d: Dictionary = StanzaViva.pezzi[k2]
			if (d["pieces"][0]["p"] as Vector2).distance_to(p) < 7.0:
				n += 1.0 + (1.5 if d["mat"] == "legno" else 0.0)
		for t: Vector2 in StanzaViva._torce(m):
			n += 1.0 if t.distance_to(p) < 6.0 else 0.0
		if n > voto:
			voto = n
			ch = k
	if voto < 0.0:
		return
	var p0: Vector2 = StanzaViva.pezzi[ch]["pieces"][0]["p"]
	dov[0] = m.cell_pos(m.free_near(Vector2i(p0) + Vector2i(1, 2)))
	await aspetta.call(1.2)
	pulisci.call()
	await foto.call("0_prima")
	for i in 5:
		Tracce.sangue((dov[0] as Vector2) + Vector2(randf_range(-30, 40), randf_range(6, 26)), Vector2.from_angle(randf() * TAU), "goblin", i < 2)
	var prima := StanzaViva.pezzi.size()
	var colpi := 0
	var d0: Dictionary = StanzaViva.pezzi[ch]
	var cella: Vector2i = d0["celle"][0] if not (d0["celle"] as Array).is_empty() else Vector2i.ZERO
	while StanzaViva.pezzi.has(ch) and colpi < 40:
		colpi += 1
		m.world_strike(p0 * 16.0 + Vector2(0, 14), Vector2.UP, 27.0, 0.9, 1.0, "sword")
	print("VIVO %s rotto %s in %d colpi, passaggio libero=%s, ricordato=%s, %.1f ms" % [casa, d0["pieces"][0]["kind"], colpi, not m.block.has(cella), StanzaViva.rotto(m, p0), Rottami.ms])
	await aspetta.call(0.25)
	await foto.call("1_rompe")
	var fu := 0
	for k: Vector2i in StanzaViva.pezzi.keys():
		if not StanzaViva.pezzi.has(k):
			continue
		var q: Dictionary = StanzaViva.pezzi[k]["pieces"][0]
		if (q["p"] as Vector2).distance_to(p0) < 7.0 and fu < 2:
			for i in 4:
				if Incendio.accendi(m, (q["p"] as Vector2) * 16.0, 14.0, 1.0) > 0:
					fu += 1
					break
	pulisci.call()
	await aspetta.call(4.0)
	print("VIVO %s fuochi %d" % [casa, Incendio.fuochi.size()])
	await foto.call("2_brucia")
	for t: Vector2 in StanzaViva._torce(m):
		if t.distance_to((dov[0] as Vector2) / 16.0) < 9.0:
			Gesti._spegni(m, Gesti._chiave(t), t, "torcia")
	Incendio.spegni(dov[0], 200.0, 1.0, m)
	await aspetta.call(1.5)
	print("VIVO %s torce spente %d, vista %.2f, arredi %d -> %d" % [casa, Gesti.spente.size(), Gesti.vista(m), prima, StanzaViva.pezzi.size()])
	await foto.call("3_buio")
	# barili, casse e bare del gioco: a pezzi, e dalle bare ogni tanto si alza qualcuno
	for i in 12:      # se il luogo non ne ha, se ne posano
		m.add_prop(["coffin", "barrel", "crate"][i % 3], m.free_near(Vector2i((dov[0] as Vector2) / 16.0) + Vector2i(i % 4 - 2, i / 4)))
	await aspetta.call(0.4)
	var tipi := {}
	for q: Prop in m.props.duplicate():
		if is_instance_valid(q) and q.breakable:
			tipi[q.kind] = int(tipi.get(q.kind, 0)) + 1
			m.break_prop(q)
	await aspetta.call(0.6)
	print("VIVO %s oggetti rotti %s, usciti dalle bare %d" % [casa, tipi, m.enemies.size()])
	pulisci.call()
	# il tasto: si va sotto una torcia ancora accesa e la si spegne
	for t: Vector2 in StanzaViva._torce(m):
		if Gesti.e_spenta(t):
			continue
		dov[0] = t * 16.0 + Vector2(0, 6)
		pulisci.call()
		await aspetta.call(0.5)
		var cosa := Gesti.azione(m)
		Gesti.premi(m)
		await aspetta.call(0.8)
		print("VIVO %s tasto '%s' -> spenta=%s" % [casa, cosa, Gesti.e_spenta(t)])
		break
	var restano := StanzaViva.pezzi.size()
	m.build_area(casa.replace("_", "|") if casa.begins_with("int_") else casa)
	pulisci.call()
	await aspetta.call(1.0)
	print("VIVO %s rientrando: arredi %d (erano %d), rotto=%s, ESITO=%s" % [casa, StanzaViva.pezzi.size(), restano, StanzaViva.rotto(m, p0), "OK" if StanzaViva.rotto(m, p0) and StanzaViva.pezzi.size() <= prima - 1 else "FALLITO"])
