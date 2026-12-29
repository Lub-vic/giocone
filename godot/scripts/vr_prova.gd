extends RefCounted
## Prova della VR senza visore (--vrprova): la stanza vista da una camera normale, col gioco vero sul tavolo.
## Scatti in user://vr_<nome>.png. Controlla anche presa del tavolo, puntamento e ritorno dei parametri.

static var errori := 0


static func run(v) -> void:
	var gm = v.gm
	for i in 40:
		await gm.get_tree().process_frame
	gm.testing = true
	gm.state = "title"
	await _scatto(v, "titolo", 40)
	_vero(v.modo == v.TITOLO and not v.terra.visible, "il titolo sta sul tavolo chiuso")
	var scelta: int = int(gm.settings.get("vr_luce", 1))
	gm.settings["vr_luce"] = 3
	gm.in_title_menu = true
	gm.state = "options"
	gm.opt_sel = 0
	await _attendi(v, 1.0)
	_vero(v.buio <= 0.0, "prima di giocare la stanza resta accesa")
	_vero(v.modo == v.TITOLO and not v.terra.visible and v.cornice.visible, "le impostazioni dal titolo stanno sul tavolo chiuso")
	for i in gm.OPTIONS.size():
		if gm.OPTIONS[i]["k"] == "vr_luce":
			gm.opt_sel = i
	await _attendi(v, 1.0)
	_vero(v.buio >= 1.0, "sulla voce della luce si vede l'anteprima")
	await _scatto(v, "voce_luce", 2)
	gm.settings["vr_luce"] = scelta
	gm.in_title_menu = false
	gm.opt_sel = 0
	gm.state = "title"
	await _attendi(v, 1.0)
	if OS.get_cmdline_user_args().has("--stanza"):      # solo la stanza: giro di sguardi e quanto pesa
		await _giro(v)
		gm.get_tree().quit(0)
		return
	gm.start_game({}, "negromante")
	Story.flags(gm)[Story.ESCAPE_INTRO] = true
	Story.flags(gm)[W3DCine.FLAG] = true
	Story.runner_done = true
	Story.luci_in_corso = true
	gm.persist["bosses"] = {"boss_jailer": true}
	gm.build_area("world")
	gm.state = "play"
	gm.fade.color.a = 0.0
	for i in 30:
		await gm.get_tree().process_frame
	gm.player.position += Vector2(-7, 5) * 16.0      # nello spiazzo, fuori da dietro la casa
	var secondi := 0.0
	while v.apertura < 1.0 and secondi < 25.0:
		await gm.get_tree().process_frame
		secondi += gm.get_process_delta_time()
	print("VRPROVA coperchio aperto dopo ", snappedf(secondi, 0.1), " s")
	_vero(v.apertura >= 1.0 and v._costruito(v.stanza.mezza_vasca * v.scala), "il coperchio si apre a mondo costruito")
	await _scatto(v, "gioco", 30)
	_vero(v.modo == v.GIOCO and v.terra.visible, "in gioco il mondo e' sul tavolo")
	_vero(absf(v.w._disegno_y(v.w.pos.x + 20.0, v.w.pos.y) - v.w.elev_at(v.w.pos.x + 20.0, v.w.pos.y)) < 0.01, "sul tavolo il mondo e' piano")
	# i segnali: nemico agganciato, freccia di un bersaglio lontano, invito
	var vicino: Enemy = null
	for e in gm.enemies:
		if is_instance_valid(e) and (vicino == null or e.position.distance_to(gm.player.position) < vicino.position.distance_to(gm.player.position)):
			vicino = e
	gm.ev_chest = gm.ev_chest if gm.ev_chest != null else gm.props[0]
	gm.settings["aim_manual"] = true
	gm.ev_pos = gm.player.position + Vector2(6, -2) * 16.0      # prima sul tavolo (rombo), poi lontano (freccia)
	gm.settings["aim_manual_pad"] = true
	gm.prompt = "E  PARLA"
	for i in 8:
		await gm.get_tree().process_frame
		gm.prompt = "E  PARLA"
	gm.prompt = "E  PARLA"
	v.segnali.aggiorna()
	print("VRPROVA segnali senza aggancio: ", v.segnali.contati)
	_vero(v.segnali.contati.has("inviti") and v.segnali.contati.has("mirini") and v.segnali.contati.has("rombi"), "mirino, rombi e inviti stanno sul tavolo")
	gm.ev_pos = gm.player.position + Vector2(90, -20) * 16.0
	v.segnali.aggiorna()
	_vero(int(v.segnali.contati.get("frecce", 0)) >= 1, "bersaglio fuori dal tavolo: freccia sulla cornice")
	if vicino != null:
		gm.player.lock = vicino
		await gm.get_tree().process_frame
		await gm.get_tree().process_frame
		print("VRPROVA segnali: ", v.segnali.contati, " mira manuale=", gm.manual_aim())
	var luce_prima: int = int(gm.settings.get("vr_luce", 1))
	gm.settings["vr_luce"] = 1
	await _scatto(v, "bassa", 25)
	gm.settings["vr_luce"] = 2
	await _scatto(v, "bassissima", 25)
	gm.settings["vr_luce"] = 3
	await _scatto(v, "spenta", 40)
	_vero(v.buio >= 1.0, "in gioco la stanza si spegne del tutto")
	gm.settings["vr_luce"] = luce_prima
	v.occhi = Vector3(-0.55, 0.0, -0.45)
	v.testa.rotation_degrees = Vector3(-38, -30, 0)
	await _scatto(v, "gioco_vicino", 10, false)
	v.occhi = Vector3.ZERO
	gm.state = "pause"
	await _scatto(v, "pausa", 60)
	_vero(v.modo == v.MENU and v.cornice.visible, "la pausa sta sul cartellone")
	gm.state = "play"
	gm.open_map()
	await _scatto(v, "mappa", 60)
	gm.state = "play"
	# una camera propria (come le cutscene) passa sullo schermo grande e il mondo torna curvo
	var c := Camera3D.new()
	v.w.vp.add_child(c)
	c.position = Vector3(v.w.pos.x, v.w.elev_y + 3.0, v.w.pos.y + 9.0)
	c.make_current()
	await _scatto(v, "cinema", 80)
	_vero(v.modo == v.CINEMA and not v.w.vr_tavolo, "la cutscene sta sullo schermo")
	c.queue_free()
	v.w.cam.make_current()
	for i in 60:
		await gm.get_tree().process_frame
	if str(gm.state) == "dying":
		_vero(v.modo == v.MENU and v.cornice.visible, "il GAME OVER sta sul cartellone")
	else:
		_vero(v.modo == v.GIOCO, "dopo la cutscene si torna al tavolo")
	_presa(v)
	_ricentratura(v)
	await _scatto(v, "ingrandito", 40)
	# un interno
	v.scala = v.SCALA_BASE
	gm.player.lock = null
	await load("res://scripts/debug_fasi.gd").vai(gm, "dentro", "d0")
	await _scatto(v, "celle", 80)
	_vero(v.modo == v.GIOCO, "anche i sotterranei stanno sul tavolo")
	print("VRPROVA ", "TUTTO OK" if errori == 0 else "ERRORI: %d" % errori)
	gm.get_tree().quit(0 if errori == 0 else 1)


static func _presa(v) -> void:
	v.afferra(Vector3(-0.2, 1, 0.5), Vector3(0.2, 1, 0.5), false, true)
	v.afferra(Vector3(-0.2, 1, 0.5), Vector3(0.1, 0.9, 0.6), false, true)
	_vero(v.occhi.is_equal_approx(Vector3(0.1, 0.1, -0.1)), "una mano: il punto afferrato resta sotto la mano")
	v.afferra(Vector3.ZERO, Vector3.ZERO, false, false)
	v.occhi = Vector3.ZERO
	var a := Vector3(-0.2, 1, 0.0)
	var b := Vector3(0.2, 1, 0.0)
	v.afferra(a, b, true, true)
	var g := Basis(Vector3.UP, 0.4)
	v.afferra(g * a * 1.0, g * b, true, true)
	_vero(absf(v.giro + 0.4) < 0.001, "due mani: il mondo gira con loro (%f)" % v.giro)
	v.afferra(a * Vector3(1.5, 1, 1), b * Vector3(1.5, 1, 1), true, true)
	_vero(absf(v.giro) < 0.001 and absf(v.scala - 20.0) < 0.01, "due mani: allargando si ingrandisce (%f)" % v.scala)
	v.afferra(a, b, false, false)
	v.occhi = Vector3.ZERO
	var mis := Vector2(1.36, 0.765)
	_vero(v.punto_schermo(Vector3.ZERO, mis).is_equal_approx(v.get_tree().root.get_visible_rect().size * 0.5), "puntamento: centro dello schermo")


## da qualunque punto e direzione della stanza vera si finisce davanti al tavolo, rivolti verso di lui
static func _ricentratura(v) -> void:
	var meta: Vector3 = v.stanza.get_node("Posti/Testa").position
	for caso in [[Vector3(0, 1.6, 0), Vector3.ZERO], [Vector3(1.4, 1.1, -0.9), Vector3(-25, 137, 8)], [Vector3(-2.2, 0.0, 1.7), Vector3(40, -90, 0)]]:
		var p: Vector3 = caso[0]
		var b := Basis.from_euler((caso[1] as Vector3) * (PI / 180.0))
		v.ricentra(p, b)
		var g := Basis(Vector3.UP, v.giro)
		var qui: Vector3 = v.occhi + g * p
		var avanti: Vector3 = g * -b.z
		_vero(qui.is_equal_approx(meta) and absf(avanti.x) < 0.001 and avanti.z < 0.0, "ricentratura da %s, girato di %d gradi" % [p, int(caso[1].y)])
		# e subito dopo la presa del tavolo non fa saltare la vista
		var prima: Vector3 = v.occhi
		v.afferra(Vector3.ZERO, Vector3(0.2, 1, 0.3), false, true)
		v.afferra(Vector3.ZERO, Vector3(0.2, 1, 0.3), false, true)
		_vero(v.occhi.is_equal_approx(prima), "la presa dopo la ricentratura non sposta nulla")
		v.afferra(Vector3.ZERO, Vector3.ZERO, false, false)
	v.occhi = Vector3.ZERO
	v.giro = 0.0


static func _vero(ok: bool, cosa: String) -> void:
	print("VRPROVA ", "ok   " if ok else "ERRORE ", cosa)
	if not ok:
		errori += 1


static func _scatto(v, nome: String, attesa: int, guarda := true) -> void:
	if guarda:
		v.testa.rotation_degrees = Vector3(-22, 0, 0)
	for i in attesa:
		await v.get_tree().process_frame
	await RenderingServer.frame_post_draw
	v.xr_vp.get_texture().get_image().save_png("user://vr_%s.png" % nome)
	print("VRPROVA scatto ", nome, " fps=", Engine.get_frames_per_second(), " modo=", v.modo, " stato=", v.gm.state)


static func _giro(v) -> void:
	for m: MeshInstance3D in v.cartellone.find_children("*", "MeshInstance3D", true, false):
		m.layers = 0
	for d in [["fondo", Vector3(-8, 0, 0), Vector3.ZERO], ["sinistra", Vector3(-12, 75, 0), Vector3.ZERO], ["destra", Vector3(-12, -75, 0), Vector3.ZERO],
			["dietro", Vector3(-8, 180, 0), Vector3(0, 0, -0.9)], ["alto", Vector3(-48, 0, 0), Vector3(0, 0.9, 0.5)], ["bordo", Vector3(-35, -35, 0), Vector3(0.15, -0.25, -0.8)]]:
		v.occhi = d[2]
		v.testa.rotation_degrees = d[1]
		await _scatto(v, "stanza_" + d[0], 12, false)
	v.occhi = Vector3.ZERO
	v.testa.rotation_degrees = Vector3(-15, 0, 0)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for acceso in [true, false, true, false]:
		v.stanza.visible = acceso
		for i in 15:
			await v.get_tree().process_frame
		var t := Time.get_ticks_usec()
		for i in 60:
			await v.get_tree().process_frame
		print("VRPROVA stanza ", "accesa " if acceso else "spenta ", snappedf((Time.get_ticks_usec() - t) / 60000.0, 0.1), " ms a fotogramma")


static func _attendi(v, sec: float) -> void:
	var t := 0.0
	while t < sec:
		await v.get_tree().process_frame
		t += v.get_process_delta_time()
