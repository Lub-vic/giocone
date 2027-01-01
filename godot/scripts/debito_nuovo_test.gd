extends RefCounted
## Prova (--debitonuovo): lo scontro nuovo col Debito dall'inizio alla fine, con gli anni spostati dalle stesse funzioni dei comandi.
## Scatti in user://debito_nn_<cosa>.png. Non salva la partita.

static var _n := 0


static func foto(m, nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://debito_%02d_%s.png" % [_n, nome])
	_n += 1


static func run(m) -> void:
	for i in 30:
		await m.get_tree().process_frame
	m.testing = true
	m.debug_prova = true
	await DebugFasi.avvia(m, "a3_colosso:debito_nuovo")
	var d = ForgeColpo.istanza.deb
	var pl: Player = m.player
	var T: Tempo = Tempo.istanza
	pl.max_hp = 99999.0
	pl.hp = pl.max_hp
	Engine.time_scale = 2.0
	var visti := {}
	var t0 := Time.get_ticks_msec()
	var era := ""
	var meno := 0.0
	var tocca := 0.0
	var colpi := 0
	var hp: float = pl.hp
	while Time.get_ticks_msec() - t0 < 85000:
		await m.get_tree().process_frame
		if d.stato != era:
			era = d.stato
			print("DEBITO stato ", era, " a ", snappedf((Time.get_ticks_msec() - t0) / 1000.0, 0.1), " s, mani ", d.anni_mano)
		if pl.hp < hp:
			colpi += 1
		pl.hp = pl.max_hp
		hp = pl.hp
		if d.stato in ["muore", "fine", "uscito"]:
			if not visti.has("muore") and d._muore_t > 1.5:
				visti["muore"] = true
				await foto(m, "muore")
				break
			continue
		tocca -= m.get_process_delta_time()
		if tocca > 0.0 or not d.stato in ["lotta", "finale"]:
			continue
		if not d.lanci.is_empty() and not visti.has("lancio") and d.lanci[0]["rilasciato"]:
			visti["lancio"] = true
			await foto(m, "lancio")
		var bers = null      # dove mettere gli anni
		if d.stato == "finale":
			bers = d.c_cuore
		elif d.ferme > 0.0:
			for i in 2:
				if d.mani[i] != null and d.anni_mano[i] < 3:
					bers = d.mani[i]
		if bers != null and T.mano > 0:
			pl.position = bers["p"] + Vector2(0, 62)
			await foto(m, "prima_mano" if d.stato == "lotta" else "cuore")
			T._scarica(bers, mini(T.mano, 2))
			tocca = 0.5
			await m.get_tree().create_timer(0.25).timeout
			await foto(m, "dopo_mano" if d.stato == "lotta" else "cuore_dopo")
			continue
		for c: Dictionary in d.rottami:
			if int(c["eta"]) == 0 and T.mano < 4:
				pl.position = c["p"] + Vector2(-46 if c["p"].x > 39.0 * 16.0 else 46, 0)
				pl.cam.reset_smoothing()
				if not visti.has(c["tipo"]):
					await foto(m, c["tipo"] + "_rottame")
				T._zona(c["p"], -1)
				T.mano += 1
				T.squilibrio = 0.0
				tocca = 1.1
				if not visti.has(c["tipo"]):
					visti[c["tipo"]] = true
					await m.get_tree().create_timer(0.85).timeout
					await foto(m, c["tipo"] + "_rinato")
				break
	Engine.time_scale = 1.0
	print("DEBITO colpi presi ", colpi, " (stando fermi) visti ", visti.keys())
	print("DEBITO ESITO=", "OK" if visti.has("muore") else "MALE")
	m.get_tree().quit()
