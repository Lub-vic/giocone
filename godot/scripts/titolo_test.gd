class_name TitoloTest
extends RefCounted
## Prova del menu iniziale. --titolo: lo si guarda dal vero; con --scatta salva user://titolo/*.png (presente, futuro, strappo,
## impostazioni, inglese), controlla voci e testi, comincia la partita se c'e' --gioca, e chiude. --demo: con le voci della demo.

static func attiva() -> bool:
	return OS.get_cmdline_user_args().has("--titolo")


static func giro(m) -> void:
	if not OS.get_cmdline_user_args().has("--scatta"):
		return
	var tree: SceneTree = m.get_tree()
	var t0 := Time.get_ticks_msec()
	while Titolo.viva == null:
		await tree.process_frame
	print("TITOLO scena pronta ms=", Time.get_ticks_msec() - t0)
	var lingua := Loc.language()
	DirAccess.make_dir_recursive_absolute("user://titolo")
	await _scatto(m, "inizio")
	await tree.create_timer(2.5).timeout
	m.hud.registro = []
	for l in [Loc.IT, Loc.EN]:
		Loc.set_language(l)
		for i in 4:
			await tree.process_frame
		MenuTest._controlla(m, "titolo_" + str(l))
	Loc.set_language(lingua)
	m.hud.registro = []
	print("TITOLO testi sovrapposti=", MenuTest.problemi)
	await _scatto(m, "menu")
	if OS.get_cmdline_user_args().has("--gioca"):
		await _gioca(m, tree)
		return
	m.title_sel = 1
	await _scatto(m, "voce")
	while Titolo.viva.strappo < 0.5:
		await tree.process_frame
	await _scatto(m, "strappo", 1)
	Loc.set_language(Loc.EN if lingua == Loc.IT else Loc.IT)
	await _scatto(m, "lingua")
	var n := 0
	var a := Time.get_ticks_msec()
	while Time.get_ticks_msec() - a < 3000:
		await tree.process_frame
		n += 1
	print("TITOLO fps=%d disegni=%d" % [n / 3, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	print("TITOLO voci=", m.title_options())
	m.title_sel = m.title_options().find("IMPOSTAZIONI")
	m._activate_title_selection()
	await _scatto(m, "impostazioni")
	m.state = "title"
	m.in_title_menu = false
	Loc.set_language(lingua)
	print("TITOLO FINE")
	tree.quit()


## dal menu alla partita col tasto vero
static func _gioca(m, tree: SceneTree) -> void:
	if m.is_demo():      # la demo non salva: si puo' partire come un giocatore vero, dalle celle
		m.testing = false
	m.title_sel = m.title_options().find("NUOVA PARTITA")
	for giu in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_ENTER
		ev.physical_keycode = KEY_ENTER
		ev.pressed = giu
		Input.parse_input_event(ev)
		await tree.process_frame
	var t0 := Time.get_ticks_msec()
	while m.state == "title" and Time.get_ticks_msec() - t0 < 60000:
		await tree.process_frame
	await tree.create_timer(6.0).timeout
	print("TITOLO partita stato=", m.state, " area=", m.area, " menu spento=", Titolo.viva == null, " attesa ms=", Time.get_ticks_msec() - t0)
	await _scatto(m, "partita")
	print("TITOLO FINE")
	tree.quit()


static func _scatto(m, nome: String, attesa := 6) -> void:
	for i in attesa:
		await m.get_tree().process_frame
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://titolo/%s.png" % nome)
