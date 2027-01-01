class_name VistaTest
extends RefCounted
## Prova (--vistatest --passaggio): le Bufere partono anche lontano da Vespra e col cimitero gia' visitato, e il
## passaggio fra vista dall'alto e vista di fianco alla pista nel fango non stacca. Scatti in user://vista/. Non salva.

static var errors := 0


static func check(ok: bool, what: String) -> void:
	errors += 0 if ok else 1
	print("VISTA ", "ok      " if ok else "ERRORE  ", what)


static func tappa(m, id: String) -> void:
	m.persist.erase(Campaign.SITES)
	m.persist[Campaign.STEP] = Campaign.list().find(Campaign.find(id))
	Campaign.reset_runtime()


## segue un passaggio: scatti e salto piu' grande della camera fra due fotogrammi
static func segui(m, nome: String) -> void:
	var sk: W3DSkin = m.skin
	await m.get_tree().process_frame      # dal primo fotogramma mostrato: uscendo la posa viene azzerata e subito ripresa
	var prima: Transform3D = sk.cam.transform
	var salto := 0.0
	var giro := 0.0
	var fuori := 0.0
	var n := 0
	var resto := 12
	while resto > 0 and n < 900:
		await m.get_tree().process_frame
		if m.state in ["dialog", "story"]:
			m.state = "play"
		var t: Transform3D = sk.cam.transform
		salto = maxf(salto, t.origin.distance_to(prima.origin))
		giro = maxf(giro, rad_to_deg(t.basis.get_rotation_quaternion().angle_to(prima.basis.get_rotation_quaternion())))
		prima = t
		var h: Vector2 = m.player.position / 16.0
		var v: Vector2 = sk.cam.unproject_position(Vector3(h.x, sk.elev_at(h.x, h.y) + 1.0, h.y)) / Vector2(sk.cam.get_viewport().get_visible_rect().size)
		fuori = maxf(fuori, maxf(absf(v.x - 0.5), absf(v.y - 0.5)))
		if n % 15 == 0:
			print("VISTA      eroe nello schermo ", v.snappedf(0.01), " cella ", h.snappedf(0.1), " visibile ", m.player.spr.visible)
		if n % 15 == 0 and n < 200:
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_png("user://vista/%s_%02d.png" % [nome, n / 15])
		n += 1
		if not sk.passaggio_in_corso():
			resto -= 1
	print("VISTA    ", nome, ": ", n, " fotogrammi, salto massimo ", snappedf(salto, 0.01), " celle, giro ", snappedf(giro, 0.1), " gradi")
	check(n > 60 and salto < 2.0 and giro < 8.0, nome + ": la camera non stacca")
	check(fuori < 0.3, nome + ": Kilgore resta nell'inquadratura (%.2f dal centro)" % fuori)


static func run(m) -> void:
	DirAccess.make_dir_recursive_absolute("user://vista")
	m.auto_doors = false
	await CampaignTest.frames(m, 20)
	m.build_area("world")
	m.state = "play"
	m.persist["bosses"] = {"boss_jailer": true}
	m.persist["journey"] = m.JOURNEY_N
	m.persist["journey_v"] = Missions.VERSION
	for k in [Story.INV, Story.CHRONO, W3DCine.FLAG]:
		Story.flags(m)[k] = true
	Story.lib_t = -1.0
	m.persist[Campaign.PHASE_SHOWN] = true
	m.persist["duello_pioggia"] = true
	m.spawns.clear()
	m.enemies.clear()

	# le due parti si possono lanciare insieme, una per processo: --solo=bufere, --solo=pista
	var arg := OS.get_cmdline_user_args()
	if not arg.has("--solo=pista"):
		await bufere(m)
	if not arg.has("--solo=bufere"):
		await pista(m)
	print("VISTA ESITO=", "OK" if errors == 0 else "FALLITO (%d)" % errors)
	m.get_tree().quit(0 if errors == 0 else 1)


static func bufere(m) -> void:
	# 1: cimitero gia' tutto visto, a piu' di 45 celle da Vespra
	var visti: Array = []
	for po: Dictionary in m.pois:
		visti.append(int(po["id"]))
	m.persist["poi_seen"] = visti
	Story.flags(m).erase(BufereCine.FLAG)
	var lontano: Vector2 = m.cell_pos(m.free_near(Vector2i(m.SEEDS[1])))
	await CampaignTest.go(m, lontano, 30)
	tappa(m, "a2_cimitero")
	var p := Campaign.explored(m, 1, 2)
	check(p.x >= p.y, "i luoghi del cimitero risultano gia' visti")
	BufereCine.prova = true
	var t0 := Time.get_ticks_msec()
	while not Story.flags(m).has(BufereCine.FLAG) and Time.get_ticks_msec() - t0 < 30000:
		m.enemies.clear()
		Campaign.update(m, 0.016)
		await CampaignTest.frames(m, 1)
	check(Story.flags(m).has(BufereCine.FLAG), "la scena delle Bufere parte (dopo %.1f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	check(str(Campaign.step(m)["id"]) == "a2_cimitero", "la tappa ha aspettato la scena")
	t0 = Time.get_ticks_msec()
	await m.get_tree().create_timer(9.0).timeout
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://vista/bufere.png")
	while m.state == "fade" and Time.get_ticks_msec() - t0 < 90000:
		await m.get_tree().process_frame
	check(m.state == "play" and m.player.position.distance_to(lontano) < 200.0, "finita la scena si torna dove si era")
	await CampaignTest.frames(m, 5)
	check(str(Campaign.step(m)["id"]) != "a2_cimitero", "poi la tappa si chiude")
	BufereCine.prova = false


static func pista(m) -> void:
	# 2: la pista nel fango, arrivando a piedi
	tappa(m, "a2_ruota")
	var start: Vector2 = m.cell_pos(Campaign.side_start(m, Campaign.step(m)))
	# a piedi si arriva sulla strada o da un punto libero vicino, entro le quattro celle da cui la tappa parte
	var da: Vector2 = start
	for c: Vector2i in SideRoad.route_cells(m, Campaign.step(m)):
		var q: Vector2 = m.cell_pos(c)
		if q.distance_to(start) < 3.9 * 16.0 and q.distance_to(start) > da.distance_to(start) and m.free_at(q, 5.0):
			da = q
	Campaign.armed = false      # finche' la camera non e' sull'eroe; poi la tappa parte da sola, come in partita
	await CampaignTest.go(m, da, 200)
	m.enemies.clear()
	m.state = "play"
	Campaign.armed = true
	for i in 30:
		await m.get_tree().process_frame
		if m.side_road != null:
			break
	check(m.side_road != null and (m.skin as W3DSkin).passaggio_in_corso(), "la discesa comincia")
	await segui(m, "giu")
	var sp: SidePlay = m.side_road.play
	check(sp.clock > 0.0, "finita la discesa si gioca")
	# 3: il ritorno in fondo alla pista
	sp.use_auto = true
	sp.meetings.clear()
	sp._restart_at(sp.length - 3.0)
	sp._place_hero()
	m.ensure_area(m.player.position, 2)
	await CampaignTest.frames(m, 200)
	var ultima: Transform3D = (m.skin as W3DSkin).cam.transform
	m.side_run_stop(true)
	await m.get_tree().process_frame
	check(ultima.origin.distance_to((m.skin as W3DSkin).cam.position) < 2.0, "la risalita parte dalla vista di fianco (%.2f celle)" % ultima.origin.distance_to((m.skin as W3DSkin).cam.position))
	await segui(m, "su")
	check(m.side_road == null and not (m.skin as W3DSkin).passaggio_in_corso(), "in fondo si torna alla vista dall'alto")
	await CampaignTest.frames(m, 60)
	var c: Camera3D = (m.skin as W3DSkin).cam
	check(absf(c.rotation_degrees.x + float(W3DSkin.TILTS[(m.skin as W3DSkin).tilt_i])) < 1.0 and absf(c.rotation.y) < 0.01, "la camera e' di nuovo quella di sempre")
