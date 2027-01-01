class_name SealTest
extends RefCounted
## Prova del primo sigillo dell'Atto III (--sigillotest): visore (maschera dal Cronotone, cristalli nelle cripte del
## cimitero, lenti nell'Archivio, forgia), Sanatorio (notte con le ronde, prima persona concessa, rampino, cartelle dentro),
## Falciatore che regala il riavvolgimento, e il riavvolgimento che salva da una caduta. Scatti in user://sigillo_*.png.
## Le due tappe nuove le usa anche --attitest (campaign_test.gd). Non salva.

static var errors: Array[String] = []


static func check(ok: bool, what: String) -> void:
	if not ok:
		errors.append(what)
	print("SIGILLO ", "ok      " if ok else "ERRORE  ", what)


static func run(m) -> void:
	errors.clear()
	m.auto_doors = false
	await CampaignTest.frames(m, 20)
	m.build_area("world")
	m.state = "play"
	m.persist["bosses"] = {"boss_jailer": true}
	var f := Story.flags(m)
	for key in [Story.INV, Story.CHRONO, Story.ESCAPE_INTRO, W3DCine.FLAG, "radura_done", "campana_suonata"]:
		f[key] = true
	m.persist["journey"] = m.JOURNEY_N
	m.persist["journey_v"] = Missions.VERSION
	m.persist[Campaign.PHASE_SHOWN] = true
	m.persist[Campaign.GRAPPLE] = true
	m.persist.erase(SealOne.VISOR)
	m.persist.erase(SealOne.FILES_READ)
	m.persist.erase(Rewind.KEY)
	m.persist["opened"].erase("lever:sanat")
	Chrono.owned.erase(SealOne.MASK)
	m.player.mats.erase("cristallo")
	m.player.mats.erase("lente")
	m.player.lv = 8
	var i := Campaign.list().find(Campaign.find("a3_visore"))
	m.persist[Campaign.STEP] = i
	Campaign.reset_runtime()
	await CampaignTest.go(m, m.cell_pos(m.SEEDS[0] + Vector2i(0, 6)), 40)
	await visore(m, i)
	await furtivo(m, i + 1)
	# il Falciatore: abbattuto, regala il riavvolgimento
	var s := Campaign.step(m)
	check(str(s.get("id", "")) == "a3_falciatore", "dopo il Sanatorio tocca al Falciatore")
	m.persist["bosses"]["boss_wraith"] = true
	CampaignTest.tick(m)
	check(Rewind.owned(m) and Rewind.ready(m), "il Falciatore regala il riavvolgimento")
	await rewind(m)
	print("SIGILLO ESITO=", "OK" if errors.is_empty() else "FALLITO (%d errori)" % errors.size())
	for e in errors:
		print("SIGILLO   - ", e)
	m.get_tree().quit(0 if errors.is_empty() else 1)


## la tappa del visore, giocata davvero: Cronotone, cripta, archivio, forgia
static func visore(m, i: int) -> void:
	SealOne.update(m, 0.1)
	check(m.objective().contains("EVOCA"), "visore: all'inizio si chiede di evocare (" + m.objective() + ")")
	# la bolla interrotta in ogni modo: la maschera deve arrivare lo stesso
	for modo: String in ["un dialogo", "la pausa", "il lancio", "un cambio di zona"]:
		Chrono.owned.erase(SealOne.MASK)
		await _summon(m, modo)
		check(int(Chrono.owned.get(SealOne.MASK, 0)) == 1, "visore: la maschera arriva anche con " + modo + " a bolla aperta")
	Chrono.owned.erase(SealOne.MASK)
	await _summon(m)
	check(int(Chrono.owned.get(SealOne.MASK, 0)) == 1, "visore: il Cronotone porta la maschera da sub")
	await _summon(m)      # la seconda evocazione e' di nuovo a caso
	check(int(Chrono.owned.get(SealOne.MASK, 0)) == 1, "visore: la maschera arriva una volta sola")
	# cristalli: la cripta del cimitero indicata dalla freccia
	var to: Variant = Campaign.target(m)
	check(to != null, "visore: la freccia indica una cripta del cimitero")
	await _enter_near(m, to, "int|mausoleum")
	check(SealOne.items.size() == SealOne.CRYSTALS, "visore: nella cripta ci sono i cristalli (%d)" % SealOne.items.size())
	await _collect(m)
	check(int(m.player.mats.get("cristallo", 0)) == SealOne.CRYSTALS, "visore: cristalli raccolti")
	await _shot(m, "1_cripta")
	await _leave(m)
	# lenti: l'Archivio dei Sigilli, aperto per l'occasione
	to = Campaign.target(m)
	check(to != null, "visore: la freccia indica l'Archivio")
	await _enter_near(m, to, "int|archive")
	check(m.area.begins_with("int|archive"), "visore: l'Archivio si apre senza chiave")
	check(SealOne.items.size() == SealOne.LENSES, "visore: nell'Archivio ci sono le lenti (%d)" % SealOne.items.size())
	await _collect(m)
	check(int(m.player.mats.get("lente", 0)) == SealOne.LENSES, "visore: lenti raccolte")
	await _leave(m)
	check(m.objective().contains("FORGIA"), "visore: poi si va alla forgia (" + m.objective() + ")")
	# la forgia: anacronismi -> maschera da sub
	m.craft_tab = 4
	var opts: Array = Forge.slots(4)[0][1]
	var at := 0
	for k in opts.size():
		if str(opts[k][0]) == SealOne.MASK:
			at = k
	m.craft_vals[4] = [at]
	var pv: Dictionary = m.craft_preview()
	print("SIGILLO forgia: ", pv.get("lines", []), " costo ", pv.get("cost", {}))
	m.craft_make()
	check(SealOne.has_visor(m), "visore: la forgia fa il visore")
	check(int(m.player.mats.get("cristallo", 0)) == 0 and int(Chrono.owned.get(SealOne.MASK, 0)) == 0, "visore: maschera e cristalli consumati")
	await CampaignTest.frames(m, 3)
	check(Campaign.index(m) == i + 1, "visore: la tappa si chiude")


## la tappa del Sanatorio: notte fuori, rampino, cartelle dentro
static func furtivo(m, i: int) -> void:
	var st := SealOne.site(m)
	check(not st.is_empty(), "sanatorio: c'e' nel mondo")
	var door: Vector2i = st["door"]
	await CampaignTest.go(m, (Vector2(door) + Vector2(0.5, 22.0)) * 16.0, 30)
	await CampaignTest.frames(m, 40)
	check(Stealth.on and Stealth.where == "world" and Stealth.guards.size() == 4, "sanatorio: avvicinandosi comincia la notte delle ronde")
	check(Stealth.visor, "sanatorio: il visore si accende da solo")
	check(m.fpv_choice(), "sanatorio: nel parco la prima persona e' concessa")
	await _shot(m, "2_parco")
	var sk := m.skin as W3DSkin
	sk.fpv_set(true)
	await CampaignTest.frames(m, 30)
	check(sk.fpv, "sanatorio: si passa in prima persona")
	await _shot(m, "3_prima_persona")
	sk.fpv_set(false)
	var dest := ""
	for d: Dictionary in m.doors:
		if str(d["dest"]).begins_with("int|sanatorium"):
			dest = str(d["dest"])
	check(m.door_lock_msg(dest) == "", "sanatorio: col rampino il cancello si scavalca")
	m._do_change(dest)
	await CampaignTest.frames(m, 60)
	check(Stealth.on and Stealth.where.begins_with("int|"), "sanatorio: dentro le ronde ci sono ancora")
	check(Stealth.guards.size() == m.rooms.size() - 1, "sanatorio: una ronda per stanza tranne l'ingresso (%d, stanze %d)" % [Stealth.guards.size(), m.rooms.size()])
	var files := SealOne.items.filter(func(it): return str(it["kind"]) == "cartella").size()
	check(files == SealOne.FILES.size(), "sanatorio: le cartelle da leggere (%d)" % files)
	await _shot(m, "4_dentro")
	Stealth.visor = false
	await CampaignTest.frames(m, 3)
	await _shot(m, "5_dentro_senza_visore")
	Stealth.visor = true
	await _collect(m)
	check(Campaign.index(m) == i + 1, "sanatorio: lette le cartelle la tappa si chiude")
	check(m.persist["opened"].has("lever:sanat") and not Stealth.on, "sanatorio: i cancelli restano aperti, la notte finisce")
	await _leave(m)


## riavvolgimento: un colpo mortale riporta indietro di qualche secondo
static func rewind(m) -> void:
	var start: Vector2 = m.player.position
	for k in 400:
		m.state = "play"
		m.player.position = start + Vector2(k * 0.4, 0)
		m.player.hp = m.player.max_hp
		await m.get_tree().process_frame
	print("SIGILLO storia del riavvolgimento: ", Rewind.history.size(), " punti")
	var before: Vector2 = m.player.position
	m.player.hp = 0.0
	m.game_over(false)
	await CampaignTest.frames(m, 2)
	check(m.state != "dying", "riavvolgimento: non si muore")
	check(m.player.position.distance_to(before) > 8.0, "riavvolgimento: si torna indietro (%d px)" % int(m.player.position.distance_to(before)))
	check(not Rewind.ready(m), "riavvolgimento: poi va ricaricato")
	m.player.hp = 0.0
	m.game_over(false)
	check(m.state == "dying", "riavvolgimento: scarico non salva")


## un'evocazione intera: la bolla si apre e si chiude da sola
static func _summon(m, modo := "") -> void:
	m.state = "play"      # le parole della tappa appena chiusa possono essere ancora a schermo
	m.player.chrono = Chrono.MAX_E
	m.summon()
	var b = m.active_chrono_bubble
	check(is_instance_valid(b), "l'evocazione parte")
	if modo != "" and is_instance_valid(b):
		await CampaignTest.frames(m, 12)
		match modo:
			"un dialogo", "la pausa":
				for k in 20:
					m.state = "dialog" if modo == "un dialogo" else "pause"
					await m.get_tree().process_frame
				m.state = "play"
			"il lancio":
				b.try_throw()
			"un cambio di zona":
				ChronoBubble.consegna(m)
	# a tempo e non a fotogrammi: su un PC veloce 900 fotogrammi duravano meno della bolla
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(m.active_chrono_bubble) and Time.get_ticks_msec() - t0 < 15000:
		await CampaignTest.frames(m, 1)
	await CampaignTest.frames(m, 5)


static func _enter_near(m, to: Vector2, prefix: String) -> void:
	var best := ""
	var bd := 1e12
	for d: Dictionary in m.doors:
		if str(d["dest"]).begins_with(prefix) and (d["pos"] as Vector2).distance_to(to) < bd:
			bd = (d["pos"] as Vector2).distance_to(to)
			best = str(d["dest"])
	await CampaignTest.go(m, to + Vector2(0, 24), 10)
	check(best != "" and m.door_lock_msg(best) == "", "porta aperta: " + best)
	m._do_change(best)
	await CampaignTest.frames(m, 50)


static func _leave(m) -> void:
	m._do_change("world")
	await CampaignTest.frames(m, 20)


static func _collect(m) -> void:
	var guard := 0
	while not SealOne.items.is_empty() and guard < 20:
		guard += 1
		m.player.position = SealOne.items[0]["pos"]
		await CampaignTest.frames(m, 4)


static func _shot(m, name: String) -> void:
	await CampaignTest.frames(m, 30)
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://sigillo_%s.png" % name)
