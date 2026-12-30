class_name NightDebtTest
extends RefCounted
## Prova (--debitonottetest, con --fixed-fps 60): scudo dei campioni, ricarica in combattimento, due notti, incasso,
## morte con eco e recupero. Non salva niente. Scatti in user://debito_*.png con la grafica accesa.


## --debitonottetest --partenza: gioco appena aperto, prima notte: dove si trova Kilgore e se si muove (poi una seconda partita)
static func _partenza(m) -> void:
	var male := 0
	for i in 600:      # come dal menu vero: il 3D c'e' gia', il mondo no
		if m.skin is W3DSkin:
			break
		await m.get_tree().process_frame
	print("PARTENZA 3D pronto=", m.skin is W3DSkin, " mondo=", m.skin is W3DSkin and m.skin.world_on)
	for giro in 2:
		m.testing = false      # col caricamento vero, come dal menu
		await NightDebt.avvia(m)
		for i in 12000:
			await m.get_tree().process_frame
			if m.skin is W3DSkin and (m.skin as W3DSkin).world_on and m.state == "play" and NightDebt.t > 2.0:
				break
		m.testing = true
		print("PARTENZA tempo consumato=", NightDebt.t, " nemici=", m.enemies.size())
		m.player.hp = m.player.max_hp
		var qui: Vector2 = m.player.position
		var vie := 0
		for k in 8:
			m.player.position = qui
			m.move_body(m.player, Vector2.from_angle(TAU * k / 8.0) * 24.0, 5.0)
			vie += 1 if m.player.position.distance_to(qui) > 12.0 else 0
		m.player.position = qui
		var c := Vector2i(floori(qui.x / 16.0), floori(qui.y / 16.0))
		var acqua: bool = not m.inb(c) or m.water[m.idx(c)] == 1
		var casa: Vector2 = m.cell_pos(m.SEEDS[0])
		print("PARTENZA ", giro, " cella=", c, " libero=", m.free_at(qui, 6.0), " acqua=", acqua, " vie=", vie, "/8 dal falo'=", int(qui.distance_to(casa) / 16.0), " scarto=", BufereCine.ORIGINE - (m.skin.bonfires[1] as Vector2), " world_off=", m.skin.world_off, " falo=", m.SEEDS[0], " partenza=", NightDebt._partenza / 16.0)
		if acqua or vie < 4 or qui.distance_to(casa) > 60.0 * 16.0:
			male += 1
		await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png("user://debito_partenza%d.png" % giro)
	print("PARTENZA ESITO=", "OK" if male == 0 else "FALLITO")
	m.get_tree().quit(0 if male == 0 else 1)


static func run(m) -> void:
	if OS.get_cmdline_user_args().has("--partenza"):
		await _partenza(m)
		return
	RenderingServer.render_loop_enabled = false
	for i in 20:
		await m.get_tree().process_frame
	if OS.get_cmdline_user_args().has("--foto"):
		await _foto(m)
		return
	var errori := []
	if not m.title_options().has("NIGHT OF THE LIVING DEBT"):
		errori.append("manca la voce nel menu")
	await NightDebt.avvia(m)
	await _wait(m, 30)
	if not (NightDebt.active and m.run_mode and m.state == "play"):
		errori.append("la modalita' non parte: stato " + str(m.state))
	await _wait(m, 200)
	var conta := {}
	for e in m.enemies:
		var k := "%s elite=%s horde=%s meta=%s sveglio=%s d=%d" % [e.kind, e.elite, e.horde, e.get_meta_list(), e.awake, int(e.position.distance_to(m.player.position) / 100.0) * 100]
		conta[k] = int(conta.get(k, 0)) + 1
	print("NOTTE dettaglio ", conta)
	print("NOTTE nemici=", m.enemies.size(), " obiettivo=", m.objective())
	await _scatto(m, "notte")
	if m.enemies.is_empty():
		errori.append("nessuna ondata")

	# ricarica: da sola, con un nemico sveglio vicino
	var vicino: Enemy = m.spawn_enemy("zombie", m.player.position + Vector2(60, 0), 1.0, false, Color.WHITE)
	vicino.hp = 1e6
	vicino.awake = true
	m.player.chrono = 0.0
	var da := Time.get_ticks_msec()
	for i in 300:
		NightDebt.t = 0.0      # con la grafica i fotogrammi sono lenti: l'alba non deve arrivare qui
		vicino.position = m.player.position + Vector2(90, 0)
		await _wait(m, 1)
	var secondi := (Time.get_ticks_msec() - da) / 1000.0      # il gioco conta il tempo vero
	print("NOTTE carica dopo ", secondi, " s di combattimento=", m.player.chrono)
	if m.player.chrono < minf(100.0, secondi * 3.0) * 0.6:
		errori.append("il Cronotone non si ricarica da solo")

	# scudo del campione: regge ai colpi, cade con la bomba
	var c: Enemy = m.spawn_enemy("reaper", m.player.position + Vector2(70, 30), 1.0, false, Color.WHITE)
	c.hp = 1000.0
	await _wait(m, 3)
	c.hurt(100.0, Vector2.RIGHT, 0.0, false)
	var con_scudo := 1000.0 - c.hp
	await _scatto(m, "scudo")
	Chrono.throw_impact(m, c.position, Color.WHITE, "cuscino")
	await _wait(m, 3)
	var hp: float = c.hp
	c.hurt(100.0, Vector2.RIGHT, 0.0, false)
	print("NOTTE danno al campione: con scudo=", con_scudo, " senza=", hp - c.hp, " stato=", c.shield_state)
	if con_scudo > 40.0 or hp - c.hp < 90.0:
		errori.append("lo scudo del campione non funziona")

	# alba: un'altra notte, poi incasso
	m.run_souls_total += 100
	NightDebt.t = NightDebt.DURATA_NOTTE
	await _wait(m, 5)
	if m.state != "alba" or NightDebt.bottino <= 0:
		errori.append("l'alba non arriva")
	await _scatto(m, "alba")
	var primo: String = NightDebt.luogo
	NightDebt.scegli(m, 0)
	await _wait(m, 60)
	print("NOTTE luoghi: ", primo, " -> ", NightDebt.luogo, " libero=", m.free_at(m.player.position, 6.0))
	if primo != "VESPRA" or NightDebt.luogo == "VESPRA":
		errori.append("il luogo non cambia")
	if NightDebt.notte != 2 or m.state != "play":
		errori.append("la seconda notte non parte")
	var atteso: int = NightDebt.bottino
	NightDebt.t = NightDebt.DURATA_NOTTE
	await _wait(m, 5)
	atteso = NightDebt.bottino
	NightDebt.scegli(m, 1)
	if m.state != "results" or int(m.meta["debito_banca"]) != atteso:
		errori.append("l'incasso non va in banca")

	# morte: il bottino passa all'eco, che torna la partita dopo e, battuto, lo restituisce
	await NightDebt.avvia(m)
	await _wait(m, 30)
	NightDebt.ricorda({"cls": "use", "id": "greco"})
	m.run_souls_total += 200
	m.player.hp = 0.0
	NightDebt.morto(m)
	var lasciato: Dictionary = m.meta["eco"]
	print("NOTTE lasciato all'eco=", lasciato)
	if int(lasciato.get("bottino", 0)) <= 0 or lasciato.get("oggetti", []) != ["greco"]:
		errori.append("l'eco non custodisce il bottino")
	await NightDebt.avvia(m)
	await _wait(m, 30)
	NightDebt.t = 21.0
	for i in 40:
		if NightDebt.eco != null:
			break
		await _wait(m, 5)
	if NightDebt.eco == null:
		errori.append("l'eco non compare")
	else:
		NightDebt.eco.position = m.player.position + Vector2(80, 0)
		await _wait(m, 220)
		await _scatto(m, "eco")
		NightDebt.eco.shield_state = 0
		NightDebt.eco.hurt(1e7, Vector2.RIGHT, 0.0, false)
		var chi: Variant = NightDebt.eco
		print("NOTTE eco colpito: hp=", chi.hp, " muore=", chi.dying, " meta=", chi.get_meta_list(), " col=", chi.col)
		for i in 60:
			await _wait(m, 1)
			if (m.meta["eco"] as Dictionary).is_empty():
				print("NOTTE incassato dopo fotogrammi ", i + 1)
				break
		print("NOTTE dopo l'eco: bottino=", NightDebt.bottino, " eco=", m.meta["eco"], " stato=", m.state, " t=", NightDebt.t)
		if NightDebt.bottino < int(lasciato["bottino"]) or not (m.meta["eco"] as Dictionary).is_empty():
			errori.append("battere l'eco non restituisce il bottino")

	print("DEBITO NOTTE TEST: ", "OK" if errori.is_empty() else "ERRORI " + str(errori))
	m.get_tree().quit(0 if errori.is_empty() else 1)


## solo gli scatti (scudo, alba, riepilogo), in pochi fotogrammi
static func _foto(m) -> void:
	await NightDebt.avvia(m)
	await _wait(m, 20)
	if OS.get_cmdline_user_args().has("--luoghi"):
		for partita in [0, 1, 3, 6]:
			m.meta["debito_partite"] = partita
			await NightDebt.avvia(m)
			await _wait(m, 20)
			var riga := "NOTTE partite=%d:" % partita
			for i in 3:
				NightDebt.scegli(m, 0)
				await _wait(m, 5)
				riga += "  %s %d" % [NightDebt.luogo, int(NightDebt._distanza / 16.0)]
			print(riga, "  rotta=", int(rad_to_deg(NightDebt._rotta)))
		var rotte := {}
		for i in 40:
			NightDebt._scegli_rotta(m)
			rotte[int(rad_to_deg(NightDebt._rotta))] = true
		print("NOTTE rotte possibili=", rotte.keys())
		m.meta["debito_partite"] = 0
		await NightDebt.avvia(m)
		await _wait(m, 20)
		for i in 4:
			NightDebt.t = 0.0
			await _wait(m, 30)
			print("NOTTE luogo ", i, ": ", NightDebt.luogo, " distanza=", int(NightDebt._distanza / 16.0), " nemici=", m.enemies.size())
			await _scatto(m, "luogo%d" % i)
			if i < 3:
				NightDebt.scegli(m, 0)
		m.get_tree().quit()
		return
	NightDebt.t = 0.0
	var c: Enemy = m.spawn_enemy("reaper", m.player.position + Vector2(70, 20), 1.0, false, Color.WHITE)
	c.awake = true
	await _wait(m, 8)
	NightDebt.t = 0.0
	await _scatto(m, "scudo")
	NightDebt.bottino = 420
	NightDebt.t = NightDebt.DURATA_NOTTE
	m.state = "play"
	await _wait(m, 3)
	await _scatto(m, "alba")
	m.meta["eco"] = {"oggetti": ["greco"], "bottino": 420, "notte": 1}
	NightDebt.morto(m)
	await _scatto(m, "fine")
	await NightDebt.avvia(m)
	await _wait(m, 20)
	for i in 40:
		NightDebt.t = 21.0
		await _wait(m, 1)
		if NightDebt.eco != null:
			break
	if NightDebt.eco != null:
		NightDebt.eco.position = m.player.position + Vector2(48, 4)
		NightDebt.eco.speed = 0.0
		NightDebt.eco.gun_cd = 99.0
		await _wait(m, 6)
		await _scatto(m, "kilgore")
	print("NOTTE foto fatte")
	m.get_tree().quit()


static func _wait(m, frames: int) -> void:
	RenderingServer.render_loop_enabled = false
	for i in frames:
		if m.state == "pick":
			m.picks = []
			m.state = "play"
		if m.player.hp > 0.0:
			m.player.hp = m.player.max_hp
		await m.get_tree().process_frame


static func _scatto(m, nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://debito_%s.png" % nome)
