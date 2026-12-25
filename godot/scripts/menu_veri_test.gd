extends RefCounted
## Prova (--menuveri): apre e usa TUTTI i menu con tasti e clic veri (Input.parse_input_event), poi avvia ogni voce del
## menu debug come farebbe chi gioca e controlla che dopo si possa giocare: i dialoghi si chiudono, le cutscene si saltano,
## l'eroe si muove, la pausa e il menu debug si aprono e rispondono. --solo=a3_,boss: prova solo quelle voci;
## --solomenu salta le voci. Non salva la partita.

static var errori: Array = []
static var m
static var qui := ""


static func no(ok: bool, cosa: String) -> void:
	if not ok:
		errori.append(qui + ": " + cosa)
		print("  ERRORE ", qui, ": ", cosa)


static func att(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


static func tasto(k: int, tenuto := 1, mod := false) -> void:
	for giu: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = giu
		e.ctrl_pressed = mod
		e.shift_pressed = mod
		e.alt_pressed = mod
		Input.parse_input_event(e)
		await att(tenuto if giu else 2)


static func clic(p: Vector2) -> void:
	# da coordinate del HUD a coordinate della finestra
	var w: Vector2 = m.get_viewport().get_screen_transform() * (p + m.hud.position)
	for giu: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = w
		e.global_position = w
		e.pressed = giu
		Input.parse_input_event(e)
		await att(2)


static func run(gm) -> void:
	m = gm
	await att(20)
	var solo := PackedStringArray()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--solo="):
			solo = a.substr(7).split(",")
	m.debug_prova = true
	m.testing = false
	m.build_area("world")
	m.persist["bosses"]["boss_jailer"] = true
	m.state = "play"
	if m.skin is W3DSkin:
		while not (m.skin as W3DSkin).world_on:
			await m.get_tree().process_frame
	m.debug_god = true
	await _libera()
	print("MENU PRONTO")
	if solo.is_empty():
		await DebugFasi.avvia(m, "a2_anziano")
		await _libera()
		await _menu()
	if not OS.get_cmdline_user_args().has("--solomenu"):
		m._debug_build_list()
		var fatte := {}
		for row: Array in m.debug_list.duplicate():
			var id := str(row[0])
			if fatte.has(id) or not (id.begins_with("fase:") or id.begins_with("debug_mode:")):
				continue
			if not solo.is_empty() and not Array(solo).any(func(x: String) -> bool: return id.get_slice(":", 0) == x or id.trim_prefix("fase:").begins_with(x)):
				continue
			fatte[id] = true
			await _voce(id)
	print("MENUVERI ESITO=", "OK" if errori.is_empty() else "FALLITO %d" % errori.size())
	for e: String in errori:
		print("  - ", e)
	m.get_tree().quit(0 if errori.is_empty() else 1)


# ------------------------------------------------------------------ i menu
static func _menu() -> void:
	m.fade.color.a = 0.0
	m.hud.visible = true
	var dopo := ["play", "map", "journal", "bestiary", "options", "controls"]
	for col_mouse: bool in [false, true]:
		for i in 6:
			qui = "pausa voce %d %s" % [i, "clic" if col_mouse else "tasti"]
			m.state = "play"
			await tasto(KEY_ESCAPE)
			no(m.state == "pause", "ESC non apre la pausa (%s)" % m.state)
			await att(3)
			if col_mouse:
				await clic(Vector2(150, 24 + 48 + i * 17.0 - 4))
			else:
				for k in i:
					await tasto(KEY_DOWN)
				await tasto(KEY_ENTER)
			print("MENU ", qui, " -> ", m.state)
			no(m.state == dopo[i], "stato %s invece di %s" % [m.state, dopo[i]])
			var giri := 0
			while m.state != "play" and giri < 4:
				await tasto(KEY_ESCAPE)
				giri += 1
			no(m.state == "play", "ESC non riporta al gioco: %s" % m.state)
	for coppia: Array in [[KEY_M, "map"], [KEY_B, "bestiary"], [KEY_J, "journal"]]:
		qui = "tasto " + str(coppia[1])
		m.state = "play"
		print("MENU ", qui)
		await tasto(coppia[0])
		no(m.state == coppia[1], "non si apre: " + m.state)
		await tasto(coppia[0])
		no(m.state == "play", "non si chiude: " + m.state)
	qui = "bestiario col clic"
	await tasto(KEY_B)
	await clic(Vector2(16 + 31 * 2 + 10, 40 + 10))
	no(m.beast_sel == (m.hud as Hud).bestie_prima() * 7 + 2, "casella %d" % m.beast_sel)
	await tasto(KEY_ESCAPE)
	qui = "impostazioni"
	var prima: Dictionary = m.settings.duplicate(true)
	m.state = "options"
	m.opt_from = "pause"
	for i in m.OPTIONS.size():
		m.opt_sel = i
		await att(2)
		var o: Dictionary = m.OPTIONS[i]
		print("MENU impostazione ", o["n"], " ", o.get("t", ""), " tempo ", Time.get_ticks_msec())
		if o.get("t", "") in ["toggle", "list", "slider"] and o["k"] != "vr":      # la VR rilancia il gioco
			var era: Variant = m.settings[o["k"]]
			await tasto(KEY_RIGHT)
			var ora: Variant = m.settings[o["k"]]
			if ora == era:
				await tasto(KEY_LEFT)
				ora = m.settings[o["k"]]
			no(ora != era, "%s non cambia" % o["n"])
			no(m.state == "options", "%s esce dal menu" % o["n"])
			m.settings[o["k"]] = era
	m.settings.merge(prima, true)
	m.apply_settings()
	m.save_settings()
	m.state = "remap"
	await tasto(KEY_DOWN)
	await tasto(KEY_ESCAPE)
	no(m.state == "options", "la rimappatura non si chiude")
	qui = "dialoghi"
	print("MENU dialoghi")
	m.state = "play"
	StoryBeats.speak(m, "PROVA", "TESTO DI PROVA")
	await att(3)
	await clic(Vector2(240, 200))
	no(m.state == "play", "il clic non chiude il testo di storia")
	for i in 2:
		StoryBeats.speak(m, "PROVA", "TESTO DI PROVA")
		m.dlg["opts"] = ["UNA RISPOSTA PIUTTOSTO LUNGA", "UN'ALTRA RISPOSTA LUNGA"]
		m.hud.queue_redraw()
		await att(3)
		if DisplayServer.get_name() != "headless" or not (m.hud as Hud)._dlg_zone.is_empty():
			no((m.hud as Hud)._dlg_zone.size() == 2, "risposte non disegnate")
			var d: Dictionary = m.dlg
			await clic(((m.hud as Hud)._dlg_zone[i][0] as Rect2).get_center())
			no(m.state == "play" and int(d["sel"]) == i, "il clic sulla risposta %d non va (%s, %s)" % [i, m.state, d.get("sel")])
		m.dialog_close()
	qui = "accampamento"
	print("MENU accampamento")
	for coppia: Array in [[0, "pick"], [1, "craft"], [2, "travel"], [3, "play"]]:
		m.player.souls = 99999
		m.persist["fires"] = {"world:%d,%d" % [m.SEEDS[0].x, m.SEEDS[0].y]: true, "world:%d,%d" % [m.SEEDS[1].x, m.SEEDS[1].y]: true}
		m.state = "menu"
		await att(2)
		await clic(Vector2(220, 59 + 18 * int(coppia[0]) + 8))
		no(m.state == coppia[1], "voce %d apre %s" % [coppia[0], m.state])
		for k in 3:
			if m.state != "play":
				await tasto(KEY_ESCAPE)
		no(m.state == "play", "ESC non chiude: " + m.state)
	qui = "menu debug"
	print("MENU debug")
	await tasto(KEY_F2, 1, true)
	no(m.state == "debug", "non si apre")
	m.debug_group = -1
	m.debug_row = 0
	await att(2)
	var gruppi: Array = m.DebugMenu.page(m)
	await clic(Vector2(200, 48 + 14 * 11 - 4))
	no(str(m.debug_group) == str(gruppi[11][0]), "il clic apre il gruppo %d" % m.debug_group)
	m.DebugMenu.focus(m, "debug_action:clock:veloce")
	await att(2)
	await tasto(KEY_ENTER)      # TEMPO DI GIOCO
	await att(3)
	no(is_equal_approx(m.debug_speed, 4.0) and is_equal_approx(Engine.time_scale, 4.0), "il tempo x4 non resta: %s" % Engine.time_scale)
	m.debug_speed = 1.0
	m.debug_god = true
	for i in 4:
		if m.state != "play":
			await tasto(KEY_F2 if m.state == "debug" else KEY_ESCAPE, 1, m.state == "debug")
	no(m.state == "play", "non si torna al gioco")


# ------------------------------------------------------------------ le voci
## tasti finche' il gioco non torna in mano a chi gioca; dice cosa resta aperto
static func _libera(max_s := 60.0) -> bool:
	var quieti := 0
	var i := 0
	while i < max_s * 30.0:
		i += 1
		await att(1)
		var sk := m.skin as W3DSkin
		var cine: bool = sk != null and sk.cine != null and sk.cine.active
		if m.state == "play" and not cine:
			quieti += 1
			if quieti > 25:
				return true
			continue
		quieti = 0
		if i % 12 == 0:
			if m.state in ["dialog", "story"]:
				await tasto(KEY_ENTER)
			elif m.state in ["cine", "cutscene"] or cine or (m.state == "fade" and i > 60):
				await tasto(KEY_ESCAPE, 45 if i % 48 == 0 else 1)      # certe si saltano tenendo premuto
				# un ESC di troppo apre la pausa: la si richiude
				if m.state == "pause":
					await tasto(KEY_ESCAPE)
	return false


static func _posto() -> Vector2:
	if m.side_road != null:
		return Vector2(m.side_road.play.x, m.side_road.play.h) * 16.0
	if m.ufo is ClimbTower:
		return Vector2(float(m.ufo.rules.h.get("u", 0.0)), float(m.ufo.rules.h.get("y", 0.0))) * 16.0
	if m.ufo != null and "at" in m.ufo:
		return m.ufo.at
	return m.player.position


static func _voce(id: String) -> void:
	qui = id
	var t0 := Time.get_ticks_msec()
	if m.state != "play":
		no(await _libera(20.0), "la voce non parte: il gioco era ancora in %s" % m.state)
		m.state = "play"
	m.debug_god = true
	await tasto(KEY_F2, 1, true)
	if m.state != "debug":
		no(false, "il menu debug non si apre (stato %s)" % m.state)
		m.state = "debug"
	m.DebugMenu.focus(m, id)
	await att(1)
	var g: int = DebugFasi._giro
	await tasto(KEY_ENTER)
	if id.begins_with("fase:"):
		no(DebugFasi._giro > g, "INVIO non avvia la voce")
		var att_max := 0
		while DebugFasi.finita != DebugFasi._giro and att_max < 1800:
			att_max += 1
			await att(1)
			if m.state in ["dialog", "story"] and att_max % 15 == 0:
				await tasto(KEY_ENTER)
		no(att_max < 1800, "l'avvio non finisce mai (stato %s)" % m.state)
	await att(20)
	var visto: String = m.state
	if id.ends_with(":vittoria") or id == "fase:cut:finale":
		print("VOCE ", id, " stato=", visto)
		m.state = "play"
		return
	if not await _libera(30.0):
		# una scena da giocare (tetto, cane, rituale): il menu debug deve comunque aprirsi, e da li' tornare al gioco
		print("SCENA GIOCATA ", id, " (", m.state, ")")
		await tasto(KEY_F2, 1, true)
		await att(20)
		no(m.state == "debug", "resta bloccata in stato %s, senza menu debug" % m.state)
		if m.state == "debug":
			await tasto(KEY_F2, 1, true)
		if not await _libera():
			no(false, "dopo la scena resta in %s" % m.state)
			m.state = "play"
			return
	# si muove?
	var mosso := 0.0
	for giro in 24:      # chi sta guardando una scena (la morte di un boss) si muove appena finisce
		var k: int = [KEY_D, KEY_A, KEY_S, KEY_W][giro % 4]
		if giro % 4 == 0 and giro > 0:
			await att(60)
		var da := _posto()
		await tasto(k, 20)
		mosso = maxf(mosso, da.distance_to(_posto()))
		if m.state != "play":
			await _libera(40.0)
		if mosso > 6.0:
			break
	no(mosso > 6.0, "Kilgore non si muove (stato %s, %.1f)" % [m.state, mosso])
	# il menu debug risponde anche qui
	await _libera(20.0)
	await tasto(KEY_F2, 1, true)
	no(m.state == "debug", "durante la prova il menu debug non si apre (%s)" % m.state)
	if m.state == "debug":
		var r: int = m.debug_row
		await tasto(KEY_DOWN)
		await tasto(KEY_UP)
		await tasto(KEY_DOWN)
		no(m.debug_row != r or m.DebugMenu.page(m).size() < 2, "durante la prova il menu debug non risponde")
		await tasto(KEY_F2, 1, true)
	# la pausa (o l'uscita) con ESC, poi di nuovo in gioco
	if m.ufo == null and m.side_road == null:
		await _libera(20.0)
		await tasto(KEY_ESCAPE)
		no(m.state == "pause", "ESC non apre la pausa (%s)" % m.state)
		if m.state == "pause":
			await tasto(KEY_DOWN)
			no(m.pause_sel == 1, "la pausa non risponde")
			await tasto(KEY_ESCAPE)
		no(m.state == "play", "la pausa non si chiude (%s)" % m.state)
	print("VOCE ", id, "  ", Time.get_ticks_msec() - t0, " ms  all'avvio=", visto, " area=", m.area, " mosso=", snappedf(mosso, 0.1), " mezzo=", m.ufo != null, " corsa=", m.side_road != null, " radura=", m.side_scroll_active)
