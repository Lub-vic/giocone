class_name DebugKitTest
extends RefCounted
## Prova del menu debug (--kittest): avvia OGNI fase, boss e cutscene come farebbe il menu e controlla che la partita sia
## davvero li' (area, obiettivo, vicinanza della meta, corredo). Non salva la partita. --kittest --solo=a3_ prova solo
## le voci che cominciano cosi'; --foto salva uno scatto per voce in user://menu_debug.

static var errori: Array = []


static func run(m) -> void:
	for i in 20:
		await m.get_tree().process_frame
	var arg := OS.get_cmdline_user_args()
	var solo := ""
	for a: String in arg:
		if a.begins_with("--solo="):
			solo = a.substr(7)
	m.debug_prova = true      # niente salvataggi, poi le regole vere: con "testing" fienile, carretto e caricamenti cambiano
	m.testing = false
	if arg.has("--nuova"):      # con la grafica nuova
		m.settings["materia"] = 1
	m.build_area("world")
	m.persist["bosses"]["boss_jailer"] = true
	m.state = "play"
	if not DebugFasi.tappe_mancanti().is_empty():
		errori.append("tappe senza voce: %s" % [DebugFasi.tappe_mancanti()])
	if m.skin is W3DSkin:
		while not (m.skin as W3DSkin).world_on:
			await m.get_tree().process_frame
	m._debug_build_list()
	if arg.has("--voci"):
		await _voci(m)
		print("KIT ESITO=", "OK" if errori.is_empty() else "FALLITO", "  ", errori)
		m.get_tree().quit(0 if errori.is_empty() else 1)
		return
	var fatte := {}
	for row: Array in m.debug_list.duplicate():
		var voce := str(row[0])
		if not voce.begins_with("fase:") or fatte.has(voce) or voce.ends_with(":vittoria"):
			continue
		fatte[voce] = true
		var id := voce.trim_prefix("fase:")
		var tenere := solo == ""
		for inizio: String in solo.split(","):
			tenere = tenere or id.begins_with(inizio)
		if not tenere:
			continue
		var t0 := Time.get_ticks_msec()
		await DebugFasi.avvia(m, id)
		if arg.has("--serie"):      # uno scatto ogni mezzo secondo di gioco, per una scena che dura (le morti dei boss): con --nuova, o esce la grafica vecchia
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://menu_debug"))
			for k in 20:
				var fino := Time.get_ticks_msec() + 500
				while Time.get_ticks_msec() < fino:
					m.player.hp = m.player.max_hp
					await m.get_tree().process_frame
				await RenderingServer.frame_post_draw
				m.get_viewport().get_texture().get_image().save_png("user://menu_debug/serie_%s_%02d.png" % [id.replace(":", "_"), k])
		if arg.has("--indizi"):
			await _indizi(m)
		for i in 45:
			await m.get_tree().process_frame
		var p: Player = m.player
		var tg: Variant = m.journey_target()
		print("FASE ", id, "  ", Time.get_ticks_msec() - t0, " ms  area=", m.area, " stato=", m.state, " lv=", p.lv, " arma=", p.weapon()["f"], "/", p.weapon()["r"],
			" doni=", DebugFasi.DONI.filter(func(d): return DebugFasi.ha(m, d)), " meta=", "-" if tg == null else str(int((tg as Vector2).distance_to(p.position) / 16.0)),
			" mezzo=", m.ufo != null, " via=", m.side_road != null, "  |", Story.objective(m) if Story.objective(m) != "" else (Campaign.text(m) if Campaign.on(m) else m.journey_text()))
		_controlla(m, id)
		if arg.has("--foto"):
			var attesa := 40      # --attesa=600: lo scatto quando la scena e' avviata
			for a: String in arg:
				if a.begins_with("--attesa="):
					attesa = int(a.substr(9))
			var t1 := 0
			if OS.get_cmdline_user_args().has("--mezzo_auto") or OS.get_cmdline_user_args().has("--mezzo_volo"):      # lo scatto alla guida o in volo
				m.ufo_start(false, OS.get_cmdline_user_args().has("--mezzo_auto"))
			for i in attesa:
				if i == attesa - mini(60, attesa):
					t1 = Time.get_ticks_usec()
				await m.get_tree().process_frame
			print("FASE ", id, "  nuova=", Materia.accesa, " blocchi=", RovineVere.nuova, " set=", m.settings["materia"], " scatto: %.1f ms a fotogramma" % ((Time.get_ticks_usec() - t1) / 1000.0 / mini(60, attesa)))
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://menu_debug"))
			m.get_viewport().get_texture().get_image().save_png("user://menu_debug/%s%s.png" % [id.replace(":", "_"), "_prima" if arg.has("--senzalato") else ""])
		await _chiudi_scene(m)
	print("KIT ESITO=", "OK" if errori.is_empty() else "FALLITO", " voci=", fatte.size(), "  ", errori)
	m.get_tree().quit(0 if errori.is_empty() else 1)


static func _controlla(m, id: String) -> void:
	var no := func(ok: bool, cosa: String) -> void:
		if not ok:
			errori.append(id + ": " + cosa)
			print("  ERRORE ", id, ": ", cosa)
	var scena: bool = m.state in ["fade", "cine", "cutscene", "loading", "demo_end"]
	if id.begins_with("cut:"):
		no.call(scena, "la cutscene non e' partita")
		return
	if id.begins_with("sorpresa:"):
		no.call(id == "sorpresa:armi" or is_instance_valid(Sorprese.attuale), "la sorpresa non e' partita")
		return
	if id == "a1_voce":
		no.call(m.area == Voce.AREA, "area sbagliata")
		return
	if id.begins_with("a1_"):
		var tappa := int(DebugFasi.FASI1[id.substr(3)][0])
		no.call((m.area == "d0") == (tappa == -2), "area sbagliata")
		no.call(tappa < 0 or m.journey_step() == tappa, "tappa %d invece di %d" % [m.journey_step(), tappa])
	elif id.begins_with("sec_malora"):
		no.call(m.area == ("world" if id == "sec_malora" else CastelMalora.AREA), "area sbagliata")
		no.call(id != "sec_malora" or CastelloIngresso.posto(m).distance_to(m.player.position) < 12.0 * 16.0, "lontano dalla porta")
	elif not id.begins_with("boss:"):
		no.call(str(Campaign.step(m).get("id", "")) == id.get_slice(":", 0), "tappa " + str(Campaign.step(m).get("id", "")))
	var parte := id.get_slice(":", 1) if id.contains(":") else ""
	var aree := {"a1_carceriere": "d0", "a3_falciatore:boss": "d1", "a4_fratture:impiccato": "d4", "a4_fratture:yeti": "d6", "a5_signore:boss": "dF",
			"a5_signore:debito": "dF", "boss:d2": "d2"}
	if aree.has(id):
		no.call(m.area == aree[id], "non e' in " + str(aree[id]))
		var capo := false
		for e in m.enemies:
			capo = capo or (is_instance_valid(e) and e.is_boss and e.position.distance_to(m.player.position) < 14.0 * 16.0)
		no.call(capo, "nessun boss vicino")
	elif id.begins_with("a3_colosso:"):
		no.call(m.area == ForgeColpo.AREA, "non e' nelle Forge")
		if parte in ["debito", "cuore", "finale", "morte"]:
			no.call(ForgeColpo.istanza.deb != null, "il Debito non c'e'")
	elif id.begins_with("a4_fratture:cosa"):
		no.call(m.area == CosaBoss.AREA and is_instance_valid(CosaBoss.istanza), "la Cosa non c'e'")
	elif id.begins_with("a3_via:") or id == "a2_ruota:pioggia" or id == "a2_motore:tuono":
		no.call(m.side_road != null, "la corsa non e' partita")
	elif id.begins_with("a2_fulmine:"):
		no.call(m.ufo is ClimbTower, "la scalata non e' partita")
	elif id == "a1_ufo":
		no.call(m.side_scroll_active, "lo scontro non e' partito")
	elif id.begins_with("a1_fienile"):
		no.call(Story.barn_status(m) == "active", "l'assalto non e' in corso")
	elif id in ["a3_sanatorio", "a3_sanatorio:dentro", "a3_sanatorio:ultima"]:
		no.call(SealOne.has_visor(m) and Campaign.has_grapple(m), "mancano visore o rampino")
		no.call(Stealth.on, "la notte delle ronde non e' cominciata")


## finita la prova di una voce: le cutscene si tolgono, il gioco torna a chi gioca
static func _chiudi_scene(m) -> void:
	for giro in 4:
		if giro > 0 and m.state == "play" and not (m.skin is W3DSkin and (m.skin as W3DSkin).cine != null and (m.skin as W3DSkin).cine.active):
			break
		if is_instance_valid(RampinoStoria.corrente):
			RampinoStoria.corrente._fine()
		if m.skin is W3DSkin:
			var sk := m.skin as W3DSkin
			if sk.cine != null and sk.cine.active:
				sk.cine.finish(false)
			for n in sk.vp.get_children():
				if n.has_method("_chiudi") and n.has_node("Regia") and not n.is_queued_for_deletion():
					n._chiudi()
		for i in 25:
			await m.get_tree().process_frame
	m.fade.color.a = 0.0
	m.hud.visible = true
	m.state = "play"


## le voci che non sono fasi: il menu si apre e si sfoglia, gli oggetti si danno e si tolgono, i luoghi si raggiungono
static func _voci(m) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://menu_debug"))
	m.debug_return_state = "play"
	m.state = "debug"
	for gruppo in range(-1, m.DebugMenu.GROUPS.size()):
		m.debug_group = gruppo
		m.debug_row = m.DebugMenu.valida(m, 0)
		var righe: Array = m.DebugMenu.page(m)
		if righe.is_empty() or str(righe[m.debug_row][0]) == "#":
			errori.append("gruppo %d vuoto" % gruppo)
		for i in 4:
			await m.get_tree().process_frame
		m.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png("user://menu_debug/_menu_%02d.png" % (gruppo + 1))
	for row: Array in m.debug_list.duplicate():
		var id := str(row[0])
		if id.begins_with("debug_action:ogg:"):
			var cosa := id.trim_prefix("debug_action:ogg:")
			var prima := DebugFasi.stato(m, cosa)
			m._debug_activate_function(id.trim_prefix("debug_action:"))
			await m.get_tree().process_frame
			print("OGGETTO ", cosa, "  ", prima, " -> ", DebugFasi.stato(m, cosa), "  stato=", m.state)
		elif int(row[2]) == m.DebugMenu.GRAFICA and id.begins_with("debug_action:meteo:"):
			m._debug_activate_function(id.trim_prefix("debug_action:"))
			await m.get_tree().process_frame
	for row: Array in m.debug_list.duplicate():
		var id := str(row[0])
		if int(row[2]) != m.DebugMenu.LUOGHI or id == "#":
			continue
		m.state = "debug"
		if id.begins_with("debug_action:"):
			m._debug_activate_function(id.trim_prefix("debug_action:"))
		else:
			DebugFasi.vai(m, "dentro", id)
		for i in 400:
			await m.get_tree().process_frame
			if i > 60 and m.state == "play":
				break
		print("LUOGO ", id, "  area=", m.area, " stato=", m.state, " cella=", Vector2i(m.player.position / 16.0))
		if (m.state != "play" and id != "world") or (id.begins_with("debug_action:") or id == "world") != (m.area == "world"):
			errori.append(id + ": non raggiunto")


## --kittest --indizi --solo=a4_fratture:impiccato,a5_signore:dentro,a5_signore:boss : gli indizi sul Signore compaiono davvero
static func _indizi(m) -> void:
	for i in 60:
		await m.get_tree().process_frame
	var p: Player = m.player
	if str(m.area) == IndiziSignore.CRIPTA and m.boss == null:
		for a: Dictionary in m.area_arredi:
			if str(a["k"]) in ["dec:specchio_signore", "dec:libro_debiti"]:
				p.position = Vector2(float(a["x"]), float(a["z"]) + 1.2) * 16.0
				for i in 30:
					p.hp = p.max_hp
					await m.get_tree().process_frame
				print("INDIZI ", a["k"], " a ", snappedf(p.position.distance_to(Vector2(float(a["x"]), float(a["z"])) * 16.0), 0.1), " px: ", m.msg)
	elif str(m.area) == IndiziSignore.CRIPTA:
		for quota: float in [0.7, 0.4, 0.15]:
			m.boss.hp = m.boss.max_hp * quota
			for i in 40:
				p.hp = p.max_hp
				await m.get_tree().process_frame
				if not is_instance_valid(m.boss):
					break
		for i in 3:
			print("INDIZI battuta ", i, " detta: ", is_instance_valid(m.boss) and m.boss.has_meta("detto%d" % i))
	else:
		var e: Enemy = m.spawn_enemy("cultist", p.position + Vector2(48, 0), 1.0, false, Color.WHITE)
		e.awake = true
		for i in 40:
			p.hp = p.max_hp
			await m.get_tree().process_frame
		print("INDIZI adepto: stordito ", snappedf(e.stun, 0.01) if is_instance_valid(e) else -1.0)
	print("INDIZI fatti: ", m.persist.get(IndiziSignore.FATTI, {}).keys())
