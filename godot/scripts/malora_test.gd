class_name MaloraTest
extends RefCounted
## Prova di Castel Malora (--maloratest): gioca la missione dall'ingresso alla fine usando le stesse azioni di chi gioca.
## --parte=percorso | stanze | fedele | finale | ingresso | morte | ricarica | peso (senza: percorso). --foto salva gli scatti in user://malora/.

static var errori: Array = []
static var foto := false
static var m


static func _arg(nome: String, def := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + nome + "="):
			return a.substr(nome.length() + 3)
	return def


static func _ok(v: bool, cosa: String) -> void:
	print("  ", "ok     " if v else "ERRORE ", cosa)
	if not v:
		errori.append(cosa)


static func _aspetta(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


static func _secondi(s: float) -> void:
	await m.get_tree().create_timer(s).timeout


## chiude dialoghi e dissolvenze finche' si torna a giocare
static func _gioca(max_f := 900) -> void:
	var fermo := 0
	for i in max_f:
		await m.get_tree().process_frame
		if m.state == "dialog":
			fermo = 0
			m.state = "play"
		elif m.state == "play" and CastelMalora.istanza != null and CastelMalora.istanza.coda.is_empty():
			fermo += 1
			if fermo > 3:
				return


static func _scatto(nome: String) -> void:
	if not foto:
		return
	m.player.cam.reset_smoothing()
	await _aspetta(50)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://malora")
	m.get_viewport().get_texture().get_image().save_png("user://malora/%s.png" % nome)
	print("  FOTO ", nome)


## a piedi: c'e' una strada fra qui e il punto?
static func _strada(a: Vector2, b: Vector2) -> bool:
	var meta := Vector2i((b / 16.0).floor())
	var s := Vector2i((a / 16.0).floor())
	var visti := {s: true}
	var q: Array = [s]
	var i := 0
	while i < q.size():
		var c: Vector2i = q[i]
		i += 1
		if maxi(absi(c.x - meta.x), absi(c.y - meta.y)) <= 1:
			return true
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + d
			if not visti.has(n) and m.is_floor(n) and not m.block.has(n):
				visti[n] = true
				q.append(n)
	return false


## ci va (controllando che ci si arrivi a piedi), aspetta il suggerimento giusto e preme il tasto
static func _usa(nome: String) -> void:
	var c: CastelMalora = CastelMalora.istanza
	var p := CastelMalora.punto(nome)
	if p.is_empty():
		_ok(false, "manca il punto " + nome)
		return
	var meta: Vector2 = p["pos"]
	var arrivo := _strada(m.player.position, meta)
	_ok(arrivo, "ci si arriva: " + nome)
	var c0 := Vector2i((meta / 16.0).floor())
	var best := Vector2.INF
	for dy in range(-2, 3):      # la cella libera piu' vicina da cui il tasto fa proprio questo
		for dx in range(-2, 3):
			var q: Vector2 = m.cell_pos(c0 + Vector2i(dx, dy))
			if m.free_at(q, 5.0) and q.distance_to(meta) < best.distance_to(meta) and _strada(m.player.position, q):
				best = q
	if best == Vector2.INF:
		_ok(false, "nessun posto libero davanti a " + nome)
		return
	m.player.position = best
	await _aspetta(2)
	var qui := c._cosa_qui()
	if qui.is_empty() or str(qui["p"]["nome"]) != nome:
		_ok(false, "davanti a %s il tasto fa: %s" % [nome, "niente" if qui.is_empty() else str(qui["p"]["nome"])])
		return
	c.usa()
	await _gioca()


static func _entra() -> void:
	m.player.max_hp = 9999.0
	m.debug_god = true
	m.persist["bosses"]["boss_jailer"] = true
	m.persist["story"] = m.persist.get("story", {})
	Story.flags(m)[Story.INV] = true
	m.persist.erase(CastelMalora.KEY)
	m.state = "play"
	m.change_area(CastelMalora.AREA)
	for i in 400:
		await m.get_tree().process_frame
		if m.area == CastelMalora.AREA and CastelMalora.istanza != null and CastelMalora.istanza.vista != null:
			break
	await _aspetta(40)
	await _gioca()


static func run(mm) -> void:
	m = mm
	m.auto_doors = false
	foto = OS.get_cmdline_user_args().has("--foto")
	await _aspetta(20)
	var parte := _arg("parte", "percorso")
	print("MALORA parte ", parte)
	match parte:
		"percorso":
			await _percorso()
		"stanze":
			await _stanze()
		"fedele":
			await _fedele()
		"finale":
			await _finale()
		"ingresso":
			await _ingresso()
		"morte":
			await _morte()
		"ricarica":
			await _ricarica()
		"peso":
			await _peso()
		"minuto":
			await _minuto()
	print("MALORA ESITO=", "OK" if errori.is_empty() else "FALLITO", " ", errori)
	m.get_tree().quit(0 if errori.is_empty() else 1)


static func _senza_nemici() -> void:
	for e in m.enemies.duplicate():
		if is_instance_valid(e) and e != CastelMalora.istanza.fedele:
			m.enemies.erase(e)
			e.queue_free()


static func _percorso() -> void:
	await _entra()
	var c: CastelMalora = CastelMalora.istanza
	c.ciechi = true
	_ok(c.vista != null, "il castello si vede")
	await _scatto("00_atrio")
	_senza_nemici()
	await _usa("invito")
	await _usa("stanza_governante")
	await _usa("governante")
	await _scatto("01_governante")
	await _usa("pranzo")
	await _usa("minuti")
	_ok(m.enemies.size() >= 5, "gli invitati si alzano")
	await _scatto("02_festa")
	_senza_nemici()
	await _usa("pranzo_corridoio")
	await _usa("ServituBassa")
	_ok(CastelMalora.piano(m.player.position) == 0, "la scala di servizio e' sbarrata")
	await _usa("cucina")
	await _usa("cuoco")
	await _scatto("03_cucina")
	await _usa("Botola")
	_ok(CastelMalora.piano(m.player.position) == 0, "la cantina e' chiusa senza chiave")
	await _usa("galleria")
	await _usa("sposa")
	for n in CastelMalora.ORDINE:
		await _usa(n)
	_ok(CastelMalora.ha(m, "ch_biblioteca"), "i ritratti danno la chiave")
	await _scatto("04_galleria")
	await _usa("biblioteca")
	await _usa("orologiaio")
	await _scatto("05_biblioteca")
	await _usa("ch_piano")
	_ok(is_instance_valid(c.fedele), "arriva il maggiordomo")
	await _scatto("06_fedele")
	await _usa("TorrettaBassa")
	await _usa("biblioteca_corridoio")
	await _usa("fossa")
	await _usa("Fossa")
	await _usa("galleria_musica")
	await _usa("musica")
	await _usa("Spinetta")
	await _scatto("07_musica")
	await _usa("Scalone")
	await _aspetta(60)
	await _gioca()
	_ok(CastelMalora.piano(m.player.position) == 1, "lo scalone porta al piano nobile")
	await _scatto("08_corridoio")
	await _usa("ServituAlta")
	await _aspetta(60)
	_ok(CastelMalora.piano(m.player.position) == 0, "la scala di servizio scende")
	await _usa("ServituBassa")
	await _aspetta(60)
	_ok(CastelMalora.piano(m.player.position) == 1, "e adesso si risale")
	await _usa("finestre")
	var pc := CastelMalora.punto("Cane1")
	m.player.position = pc["pos"] + Vector2(10, 40)
	await _secondi(2.2)
	_ok(m.enemies.filter(func(e): return is_instance_valid(e) and e.kind == "wolf").size() >= 2, "i cani dalle finestre")
	await _scatto("09_cani")
	_senza_nemici()
	await _usa("ospiti")
	await _usa("medico")
	await _usa("spartito")
	await _scatto("10_ospiti")
	await _usa("padronale")
	await _usa("baronessa")
	await _usa("ch_cantina")
	await _scatto("11_padronale")
	await _usa("studio")
	await _usa("Barone")
	await _usa("visitatore")
	_ok(CastelMalora.fatto(m, "scrittura"), "la memoria del barone")
	await _scatto("12_studio")
	await _usa("Studio")
	await _usa("stanza_ottavia")
	await _usa("ottavia")
	await _usa("ore")
	await _scatto("13_ottavia")
	await _usa("camerino")
	await _usa("TorrettaAlta")
	await _aspetta(60)
	_ok(CastelMalora.piano(m.player.position) == 0, "la torretta scende in biblioteca")
	await _usa("TorrettaBassa")
	await _aspetta(60)
	_senza_nemici()
	await _usa("torre")
	await _usa("Orologio")
	await _scatto("14_torre")
	await _usa("Pianerottolo")
	await _aspetta(60)
	await _gioca()
	await _usa("Spinetta")
	await _secondi(3.2)
	await _gioca()
	_ok(CastelMalora.ha(m, "ch_cappella"), "la spinetta da' la chiave della cappella")
	await _usa("cappella")
	await _usa("cappellano")
	await _usa("ch_cripta")
	await _scatto("15_cappella")
	await _usa("Botola")
	await _aspetta(60)
	await _gioca()
	_ok(CastelMalora.piano(m.player.position) == 2, "si scende in cantina")
	await _usa("becchino")
	await _scatto("16_cantina")
	await _usa("cisterna")
	await _usa("Cisterna")
	await _scatto("17_cisterna")
	await _usa("cripta")
	await _usa("fedele")
	await _usa("carica")
	await _scatto("18_cripta")
	_ok(CastelMalora.pezzi(m) == 3, "i tre pezzi")
	await _usa("CriptaCappella")
	await _aspetta(60)
	_ok(CastelMalora.piano(m.player.position) == 0, "dalla cripta si sale in cappella")
	await _mappe()
	for i in c.carica()["stanze"].size():
		_ok((CastelMalora.stato(m)["viste"] as Dictionary).has(str(i)), "vista la stanza %d" % i)


## la pianta disegnata, un foglio per piano
static func _mappe() -> void:
	m.open_map()
	for i in 3:
		m.map_zoom = i
		await _scatto("mappa_%d" % i)
	m.state = "play"


## uno scatto per stanza, senza interfaccia (--solo=0,4,8: solo quelle)
static func _stanze() -> void:
	await _entra()
	foto = true
	_senza_nemici()
	m.hud.visible = false
	var c: CastelMalora = CastelMalora.istanza
	c.ciechi = true
	for p: Dictionary in CastelMalora.punti("porta"):
		c.apri_porta(p, "prova")
	var solo := _arg("solo")
	for i in CastelMalora.carica()["stanze"].size():
		if solo != "" and not solo.split(",").has(str(i)):
			continue
		var r: Rect2i = CastelMalora.carica()["stanze"][i]
		m.player.position = m.cell_pos(m.free_near(r.get_center() + Vector2i(0, 1) if i != 8 else r.position + Vector2i(5, 3)))
		await _aspetta(4)
		await _gioca(60)
		c._affaccia(i)
		if solo != "":      # da vicino: qualcuno a ogni finestra
			for l: Array in c.luna:
				l[3] = false
				l[2] = Vector2(-99, -99)
				(l[0] as ShaderMaterial).set_shader_parameter("chi", c.luna.find(l) % 2)
				(l[0] as ShaderMaterial).set_shader_parameter("sagoma", 1.0)
		await _scatto("s%02d" % i)


## quanto pesa ogni stanza con la grafica di sempre e con la nuova (ms per fotogramma, GPU e CPU della vista 3D)
static func _peso() -> void:
	await _entra()
	_senza_nemici()
	var sk := m.skin as W3DSkin
	var c: CastelMalora = CastelMalora.istanza
	c.ciechi = true
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var rid := sk.vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var era: int = int(m.settings.get("materia", 0))
	for g in [1, 0, 1]:
		m.settings["materia"] = g
		for i: int in [0, 4, 8, 10, 12, 14]:
			var r: Rect2i = CastelMalora.carica()["stanze"][i]
			m.player.position = m.cell_pos(m.free_near(r.get_center() + Vector2i(0, 1) if i != 8 else r.position + Vector2i(5, 3)))
			await _gioca(40)
			var gpu := []
			var cpu := []
			var t0 := Time.get_ticks_usec()
			for n in 90:
				await m.get_tree().process_frame
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
				cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
			var ms := (Time.get_ticks_usec() - t0) / 90000.0
			gpu.sort()
			cpu.sort()
			print("MALORA peso %s stanza %d: fotogramma %.1f ms, gpu %.2f, cpu %.2f, disegni %d, nuova=%s" % [["sempre", "nuova"][g], i, ms, gpu[45], cpu[45], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), CasaNuova.accesa])
	m.settings["materia"] = era


static func _fedele() -> void:
	await _entra()
	var c: CastelMalora = CastelMalora.istanza
	_senza_nemici()
	m.debug_god = false
	m.player.max_hp = 100000.0
	m.player.hp = 100000.0
	for p: Dictionary in CastelMalora.punti("porta"):
		c.apri_porta(p, "prova")
	c._griglia()
	m.player.position = CastelMalora.punto("ArmadioBiblioteca")["pos"] + Vector2(18, 6)
	await _aspetta(3)
	c._arriva_fedele()
	await _gioca()
	var hp0: float = m.player.hp
	await _secondi(4.0)
	_ok(m.player.hp < hp0, "raggiunge chi sta fermo e lo colpisce")
	c.fedele.hurt(1.0e6, Vector2.RIGHT, 0.0)
	_ok(c.f_stato == "giu" and is_instance_valid(c.fedele), "a terra, non morto")
	await _scatto("20_giu")
	c.f_t = 0.05
	await _aspetta(10)
	_ok(c.fedele.visible and m.enemies.has(c.fedele), "si rialza")
	# l'armadio: se non ti vede entrare ti perde
	c.fedele.position = CastelMalora.punto("R1")["pos"]
	c.f_stato = "cerca"
	c.f_t = 4.0
	c.f_meta = m.player.position
	m.player.inv = 0.0
	await _usa("ArmadioBiblioteca")
	_ok(not c.nascosto.is_empty(), "ci si nasconde")
	hp0 = m.player.hp
	await _secondi(9.5)
	_ok(c.f_stato == "ronda" and m.player.hp >= hp0, "ti perde (stato %s)" % c.f_stato)
	await _scatto("21_armadio")
	c._esci_armadio()
	# la stanza sicura e i cordoni
	m.player.position = CastelMalora.punto("governante")["pos"] + Vector2(24, 0)
	var r: Rect2i = c.carica()["stanze"][CastelMalora.SICURA]
	m.player.position = m.cell_pos(m.free_near(r.position + Vector2i(3, 4)))
	await _aspetta(5)
	c.f_stato = "caccia"
	hp0 = m.player.hp
	await _secondi(5.0)
	_ok(m.player.hp >= hp0 and c._stanza_di(c.fedele.position) != CastelMalora.SICURA, "nella stanza della governante non entra")
	c.f_stato = "ronda"
	c.fedele.position = CastelMalora.punto("R5")["pos"]
	c._rumore(CastelMalora.punto("CordonePranzo")["pos"] + Vector2(12, 0))
	await _secondi(9.0)
	_ok(c._stanza_di(c.fedele.position) in [0, 1, 5, 2], "va verso il campanello (stanza %d)" % c._stanza_di(c.fedele.position))
	# chi cade si rialza
	var e: Enemy = m.spawn_enemy("zombie", m.player.position + Vector2(30, 0), 1.0)
	await _aspetta(3)
	e.hurt(1.0e6, Vector2.RIGHT, 0.0)
	await _gioca()
	_ok(c.caduti.size() == 1, "il caduto resta a terra")
	if not c.caduti.is_empty():
		c.caduti[0]["t"] = 0.02
	await _aspetta(8)
	_ok(m.enemies.any(func(x): return is_instance_valid(x) and x.kind == "zombie"), "e si rialza")


static func _finale() -> void:
	await _entra()
	var c: CastelMalora = CastelMalora.istanza
	for k in CastelMalora.CHIAVI:
		CastelMalora.stato(m)["ha"][k] = true
	for p: Dictionary in CastelMalora.punti("porta"):
		c.apri_porta(p, "prova")
	m.debug_god = false
	m.player.max_hp = 100000.0
	m.player.hp = 100000.0
	m.player.position = CastelMalora.punto("Orologio")["pos"] + Vector2(0, 12)
	await _aspetta(4)
	await _scatto("30_orologio")
	await _usa("Orologio")
	for i in 60:
		await _secondi(0.25)
		if m.state == "dialog":
			break
	await _gioca()
	var b := c._boss()
	_ok(b != null, "a mezzanotte arriva mortale")
	if b == null:
		return
	var mosse := {}
	var hp0: float = m.player.hp
	for i in 480:
		await _secondi(0.05)
		mosse[c.b_mossa] = true
		if i == 160:
			b.hp = b.max_hp * 0.6
		if i == 320:
			b.hp = b.max_hp * 0.3
		if foto and i in [60, 260]:
			await _scatto("31_boss_%d" % i)
		if i % 25 == 0:      # chi gioca si muove
			var r: Rect2i = c.carica()["stanze"][CastelMalora.TORRE]
			m.player.position = m.cell_pos(m.free_near(r.position + Vector2i(3 + randi() % 10, 6 + randi() % 7)))
	print("  mosse viste: ", mosse.keys(), " danni subiti ", hp0 - m.player.hp)
	_ok(mosse.size() >= 5, "usa le sue mosse")
	_ok(m.player.hp < hp0, "fa male")
	b.hurt(1.0e6, Vector2.RIGHT, 0.0)
	await _aspetta(4)
	_ok(CastelMalora.fatto(m, "fine"), "morto davvero")
	await _aspetta(20)
	m.state = "play"
	m.hud.queue_redraw()
	m.set_process(false)
	await _scatto("32_ottavia")
	m.set_process(true)
	await _gioca()
	await _aspetta(20)
	_ok(m.enemies.is_empty(), "il castello e' vuoto")
	_ok(m.persist.has(MinutoOttavia.KEY), "Ottavia lascia il minuto")
	m.state = "play"
	m.change_area("world")
	for i in 900:
		await m.get_tree().process_frame
		if m.area == "world" and m.state == "play":
			break
	_ok(m.area == "world", "si torna fuori")


static func _ingresso() -> void:
	m.persist["bosses"]["boss_jailer"] = true
	Story.flags(m)[Story.INV] = true
	m.debug_god = true
	m.day_t = 0.9
	if m.area != "world":
		m.state = "play"
		m.change_area("world")
		for i in 2400:
			await m.get_tree().process_frame
			if m.area == "world" and m.state == "play":
				break
	var p := CastelloIngresso.posto(m)
	_ok(p != Vector2.INF, "nel mondo c'e' il castello " + str(p / 16.0))
	m.player.position = p + Vector2(0, 40)
	m.ensure_area(p, 2)
	m.player.position = m.safe_spot(p + Vector2(0, 40))
	await _aspetta(240)
	p = CastelloIngresso.posto(m)
	print("  porta a ", p / 16.0, " eroe a ", m.player.position / 16.0)
	_ok(CastelloIngresso.noto(m), "la missione entra nel diario")
	_ok(Journal.missioni(m).any(func(v): return v["id"] == CastelMalora.KEY), "voce del diario")
	await _scatto("40_ingresso")
	var tappa: Dictionary = {}
	m.persist.erase("malora_mandato")
	tappa = DebugFasi._atti(m, "a3_livello")
	m.state = "play"
	for i in 60:
		CastelloIngresso.step(m, 0.0)
		if m.state == "dialog" and str(m.dlg["text"]).contains("CASTEL MALORA"):
			break
		if m.state == "dialog":
			m.state = "play"
		await m.get_tree().process_frame
	_ok(not tappa.is_empty() and m.persist.has("malora_mandato") and str(m.dlg.get("text", "")).contains("CASTEL MALORA"), "l'anziano ne parla nell'Atto III")
	m.dialog_close()
	await _aspetta(3)
	m.player.position = p
	await _aspetta(5)
	_ok(CastelMalora.azione(m) != "", "davanti alla porta si puo' entrare")
	CastelloIngresso.entra(m)
	for i in 400:
		await m.get_tree().process_frame
		if m.area == CastelMalora.AREA and m.state == "play":
			break
	_ok(m.area == CastelMalora.AREA, "si entra")


## il minuto di Ottavia: lasciarlo andare (si cade e resta), spenderlo (in piedi, piu' debito, una volta sola); poi l'anziano
static func _minuto() -> void:
	await _entra()
	_senza_nemici()
	m.debug_god = false
	m.last_fire = {"area": m.area, "cell": Vector2i((m.player.position / 16.0).floor())}
	m.persist.erase(Rewind.KEY)
	m.persist.erase("debito_morti")
	MinutoOttavia.dai(m)
	m.player.inv = 0.0
	m.player.hurt(1.0e6, Vector2.RIGHT)
	_ok(m.state == "dialog" and str(m.dlg["qs"]) == MinutoOttavia.QS, "l'ora si ferma e si sceglie")
	m.dialog_confirm()
	m.dialog_close()
	_ok(m.state == "dialog", "a raffica non si sceglie")
	await _secondi(0.9)
	await _scatto("50_minuto")
	m.dialog_confirm()
	_ok(m.state == "dying" and m.persist.has(MinutoOttavia.KEY), "lasciato andare: si cade e il minuto resta")
	await _muori()
	m.player.inv = 0.0
	m.player.pietra_cd = 9.0
	m.player.hurt(1.0e6, Vector2.RIGHT)
	_ok(m.state == "dialog", "la volta dopo si sceglie ancora")
	await _secondi(0.9)
	m.dlg["sel"] = 1
	m.dialog_confirm()
	_ok(m.state == "play" and m.player.hp > 1.0, "speso: resta in piedi")
	_ok((m.persist.get("debito_morti", []) as Array).size() == 4 and m.persist.has(MinutoOttavia.USATO) and not m.persist.has(MinutoOttavia.KEY), "il debito cresce e il minuto non c'e' piu'")
	m.player.inv = 0.0
	m.player.hurt(1.0e6, Vector2.RIGHT)
	_ok(m.state == "dying", "la terza volta si cade")


## muore e si rialza dove ha riposato
static func _muori() -> void:
	m.death_area = m.area
	m.respawn()
	for i in 600:
		await m.get_tree().process_frame
		if m.state == "play" and (m.area != CastelMalora.AREA or CastelMalora.istanza != null and CastelMalora.istanza.vista != null):
			break
	await _aspetta(30)
	await _gioca(200)


static func _morte() -> void:
	await _entra()
	Story.flags(m)[Story.FREEVILLAGE] = true
	_ok(Story.village_free(m), "villaggio libero")
	var r: Rect2i = CastelMalora.carica()["stanze"][CastelMalora.SICURA]
	var letto := {}
	for p in m.props:
		if is_instance_valid(p) and p.kind == "bonfire":
			letto = {"area": m.area, "cell": p.cell}
	_ok(not letto.is_empty() and r.has_point(letto["cell"]), "il braciere e' nella stanza sicura")
	m.last_fire = letto
	for p: Dictionary in CastelMalora.punti("porta"):
		CastelMalora.istanza.apri_porta(p, "prova")
	# col maggiordomo alle calcagna
	CastelMalora.istanza._arriva_fedele()
	await _gioca()
	await _muori()
	var c: CastelMalora = CastelMalora.istanza
	_ok(m.area == CastelMalora.AREA and c._stanza_di(m.player.position) == CastelMalora.SICURA, "ci si rialza nella stanza sicura")
	_ok(is_instance_valid(c.fedele) and m.enemies.has(c.fedele), "il maggiordomo c'e' ancora")
	_ok(m.enemies.filter(func(e): return is_instance_valid(e) and e.kind == CastelMalora.SERVO).size() == 1, "ed e' uno solo")
	# durante lo scontro
	for k in CastelMalora.CHIAVI:
		CastelMalora.stato(m)["ha"][k] = true
	m.player.position = CastelMalora.punto("Orologio")["pos"] + Vector2(0, 12)
	await _aspetta(5)
	await _usa("Orologio")
	for i in 60:
		await _secondi(0.25)
		if m.state == "dialog":
			break
	await _gioca()
	_ok(c._boss() != null, "lo scontro comincia")
	await _muori()
	c = CastelMalora.istanza
	_ok(c._stanza_di(m.player.position) == CastelMalora.SICURA, "di nuovo nella stanza sicura")
	await _alla_torre("dopo la morte")


## a meta' dello scontro si chiude il gioco: lo stato passa dal JSON del salvataggio
static func _ricarica() -> void:
	await _entra()
	for k in CastelMalora.CHIAVI:
		CastelMalora.stato(m)["ha"][k] = true
	for p: Dictionary in CastelMalora.punti("porta"):
		CastelMalora.istanza.apri_porta(p, "prova")
	for k in ["fedele", "festa", "quadrante", "carica"]:
		CastelMalora.stato(m)["fatti"][k] = true
	CastelMalora.istanza._chiudi_torre(true)
	var letto := Vector2i.ZERO
	for p in m.props:
		if is_instance_valid(p) and p.kind == "bonfire":
			letto = p.cell
	m.persist = JSON.parse_string(JSON.stringify(m.persist))
	CastelMalora.istanza.queue_free()
	m.build_area(CastelMalora.AREA)
	await _aspetta(3)
	m.state = "play"
	m.player.position = m.cell_pos(m.free_near(letto))
	for i in 300:
		await m.get_tree().process_frame
		if CastelMalora.istanza != null and CastelMalora.istanza.vista != null:
			break
	await _aspetta(20)
	await _alla_torre("dopo aver ricaricato")
	CastelMalora.istanza._boss().hurt(1.0e6, Vector2.RIGHT, 0.0)
	await _gioca()
	_ok(CastelMalora.fatto(m, "fine"), "e si puo' vincere")


## dal pianerottolo alla torre passando dalla porta: il maggiordomo e' li' che aspetta
static func _alla_torre(quando: String) -> void:
	var c: CastelMalora = CastelMalora.istanza
	m.player.position = m.cell_pos(m.free_near(Vector2i((CastelMalora.punto("Pianerottolo")["pos"] / 16.0).floor())))
	await _aspetta(4)
	if not c._aperta(CastelMalora.punto("torre")):
		await _usa("torre")
	_ok(_strada(m.player.position, CastelMalora.punto("Orologio")["pos"]), "si rientra nella torre " + quando)
	m.player.position = m.cell_pos((c.carica()["stanze"][CastelMalora.TORRE] as Rect2i).position + Vector2i(0, 8))      # appena oltre la soglia
	await _aspetta(20)
	_ok(m.free_at(m.player.position, 5.0), "non resta incastrato nella porta " + quando)
	await _gioca()
	_ok(c._boss() != null, "il maggiordomo aspetta " + quando)
	_ok(m.enemies.filter(func(e): return is_instance_valid(e) and e.kind == CastelMalora.BOSS).size() == 1, "uno solo " + quando)
