class_name MenuTest
extends RefCounted
## Prova (--menutest): porta il gioco in ogni schermata di testo (menu, inventario, diario, dialoghi, interfaccia di gioco
## sotto stress) e cerca i testi che si sovrappongono o escono dallo schermo. Il HUD registra il rettangolo di ogni testo
## (Hud.registro); un testo coperto da una cornice disegnata dopo non conta. Scatti in user://menu_<nome>.png.
## Stampa una riga "MENU SOVRAPPOSTI <schermata>: 'testo' x 'testo'" per ogni problema. Non salva la partita.

static var problemi := 0


static func run(m) -> void:
	m.auto_doors = false
	m.testing = true
	for i in 20:
		await m.get_tree().process_frame
	Story.flags(m)[Story.ESCAPE_INTRO] = true      # niente cutscene delle luci: nasconderebbe il HUD
	Story.flags(m)[W3DCine.FLAG] = true      # e niente rapimento dell'ufo (la cutscene partirebbe a meta' prova)
	Story.runner_done = true
	Story.luci_in_corso = true
	m.build_area("world")
	m.state = "play"
	m.persist["bosses"] = {"boss_jailer": true}
	m.spawns.clear()
	for k in m.MAT_ORDER:
		m.player.mats[k] = 60
	for rid in ["pietra", "brace", "catena", "lanterna", "moneta"]:
		m.player.relics[rid] = 2
	m.add_item("arrosto", 2)
	m.add_item("infuso", 1)
	m.player.souls = 99999
	var h: Hud = m.hud
	h.registro = []
	h.visible = true
	m.fade.color.a = 0.0
	await _wait(m, 30)

	# prima le interfacce di gioco alternative (la storia puo' far partire una cutscene che nasconde il HUD)
	for stile in [1, 2]:
		m.settings["hud"] = stile
		sfx = "_hud%d" % stile
		m.state = "play"
		await _stress(m)
	m.settings["hud"] = 0
	sfx = ""
	await _tutto(m)
	# la stessa prova in inglese (testi piu' lunghi)
	Loc.set_language(Loc.EN)
	sfx = "_en"
	await _tutto(m)
	Loc.set_language(Loc.IT)
	print("MENU ", "TUTTO OK" if problemi == 0 else "PROBLEMI: %d" % problemi)
	m.get_tree().quit(0 if problemi == 0 else 1)


static var sfx := ""


static func _stress(m) -> void:
	m.cycle = 3
	m.chain = 7
	m.chain_t = 3.0
	m.say("TRACCIA SEGUITA: OGGETTO RECUPERATO E UN MESSAGGIO MOLTO LUNGO CHE OCCUPA DUE RIGHE INTERE DELLO SCHERMO")
	m.msg_t = 30.0
	await _wait(m, 5)
	await _vedi(m, "gioco_stress")
	m.chain = 0
	m.cycle = 0
	m.msg_t = 0.0


static func _tutto(m) -> void:
	# ---- l'interfaccia di gioco sotto stress: obiettivo lungo, messaggi, suggerimenti, boss, serie
	m.cycle = 3
	m.chain = 7
	m.chain_t = 3.0
	m.say("TRACCIA SEGUITA: OGGETTO RECUPERATO E UN MESSAGGIO MOLTO LUNGO CHE OCCUPA DUE RIGHE INTERE DELLO SCHERMO")
	m.msg_t = 30.0
	m.prompt = "PREMI E PER PARLARE CON L'ANZIANO DEL VILLAGGIO"
	m.prompt2 = "PREMI F PER FRUGARE NEL BAULE"
	await _wait(m, 5)
	await _vedi(m, "gioco_stress")
	m.chain = 0
	m.cycle = 0
	m.prompt = ""
	m.prompt2 = ""
	m.msg_t = 0.0

	# ---- gli stati a schermo intero
	for st in ["pause", "menu", "bestiary", "map", "debug"]:
		if st == "bestiary":
			var b := {}
			for k in Enemy.DEFS.keys():
				b[k] = 12
			m.persist["bestiary"] = b
		if st == "map":
			m.open_map()
			if m.state != "map":
				continue
		m.state = st
		await _wait(m, 4)
		await _vedi(m, st)
	# bestiario: tutte le pagine
	m.state = "bestiary"
	for i in 6:
		m.beast_sel = i * 3
		await _wait(m, 3)
		await _vedi(m, "bestiario_%d" % i)

	# ---- opzioni, comandi, rimappatura (dal gioco e dal titolo)
	for da in [false, true]:
		m.in_title_menu = da
		m.opt_from = "title" if da else "pause"
		for righe in 12:
			m.opt_sel = righe
			m.state = "options"
			await _wait(m, 3)
			if righe in [0, 6, 11]:
				await _vedi(m, "opzioni_%s_%d" % ["titolo" if da else "gioco", righe])
			else:
				_controlla(m, "opzioni_riga_%d" % righe)
		m.ctrl_from = "options"
		m.state = "controls"
		await _wait(m, 3)
		await _vedi(m, "comandi_" + ("titolo" if da else "gioco"))
		m.state = "remap"
		for r in [0, 8, 20]:
			m.remap_sel = r
			await _wait(m, 3)
			await _vedi(m, "rimappa_%s_%d" % ["titolo" if da else "gioco", r])
	m.in_title_menu = false

	# ---- scelta potenziamento e viaggio rapido
	m.picks = Stats.options(m.player.attr)
	if not m.picks.is_empty():
		m.pick_sel = 0
		m.state = "pick"
		await _wait(m, 3)
		await _vedi(m, "pick")
	m.travel_list = [Vector2i(120, 80), Vector2i(200, 150), Vector2i(60, 220)]
	m.travel_sel = 0
	m.state = "travel"
	await _wait(m, 3)
	await _vedi(m, "viaggio")

	# ---- fucina e inventario
	m.state = "play"
	for tab in 5:
		m.craft_tab = tab
		m.craft_row = 1
		m.state = "craft"
		await _wait(m, 3)
		await _vedi(m, "fucina_%d" % tab)
	m.state = "play"
	await _wait(m, 3)
	for v in [[1, 0, 2, 1, 4], [4, 1, 1, 7, 5], [3, 0, 3, 0, 3], [5, 2, 0, 5, 3]]:
		m.craft_vals[0] = v
		m.craft_tab = 0
		m.craft_make()
	for v in [[0, 2, 1, 3], [1, 1, 1, 4], [2, 0, 7, 4]]:
		m.craft_vals[2] = v
		m.craft_tab = 2
		m.craft_make()
	m.player.apply_stats()
	m.state = "play"
	m.inv_toggle()
	for tab in 6:
		m.inv_tab = tab
		for cella in [0, 3]:
			m.inv_cell = cella
			await _wait(m, 3)
			await _vedi(m, "inventario_%d_%d" % [tab, cella])
	m.inv_side = 0
	for sl in [0, 2, 5, 9]:
		m.inv_slot = sl
		await _wait(m, 3)
		await _vedi(m, "inventario_slot_%d" % sl)
	m.inv_open = false

	# ---- diario (le tre pagine) e dialoghi
	for q in 3:
		Journal.apri(m, q)
		await _wait(m, 3)
		await _vedi(m, "diario_%d" % q)
	m.inv_open = false
	m.state = "play"
	await _wait(m, 3)
	var lungo := "MI SERVE UN AIUTO, STRANIERO. PORTAMI TRE FUNGHI DELLA PALUDE, DUE PEZZI DI LEGNA SECCA E UN OSSO DI CAPRA CHE TROVI SOLO NELLE CAVERNE A NORD. CI PENSI TU? (RICOMPENSA: 300 ISTANTI + RELIQUIA + ARMA RARA)"
	for opts in [["ACCETTO", "NON ORA"], ["RICEVI"], ["..."], ["ACCETTO LA MISSIONE DELL'ANZIANO", "NON ORA, TORNO PIU' TARDI", "CHI SEI TU, STRANIERO?", "ARRIVEDERCI E GRAZIE"]]:
		m.dlg = {"head": "ANZIANO DEL VILLAGGIO", "text": lungo, "opts": opts, "sel": 0, "qs": "story", "qid": ""}
		m.state = "dialog"
		await _wait(m, 3)
		await _vedi(m, "dialogo_%d" % opts.size())
	m.dlg = {"head": "LA TRACCIA", "text": "BREVE", "opts": ["..."], "sel": 0, "qs": "story", "qid": ""}
	await _wait(m, 3)
	await _vedi(m, "dialogo_breve")

	# ---- titolo, classe, storia, risultati, fine
	m.run_result = {"win": true, "t": 3725, "lv": 12, "kills": 345, "stage": 3, "souls": 123456, "ceneri": 4321}
	for st in ["title", "class", "story", "results", "win", "demo_end"]:
		m.state = st
		await _wait(m, 4)
		await _vedi(m, "stato_" + st)
	m.state = "play"


static func _wait(m, frames: int) -> void:
	for i in frames:
		m.player.hp = m.player.max_hp
		await m.get_tree().process_frame


static func _vedi(m, nome: String) -> void:
	_controlla(m, nome)
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://menu_%s%s.png" % [nome, sfx])


## testi visibili (non coperti da una cornice disegnata dopo) che si toccano o escono dallo schermo
static func _controlla(m, nome: String) -> void:
	nome += sfx
	var h: Hud = m.hud
	if not h.is_visible_in_tree() or m.fade.color.a > 0.2:
		problemi += 1
		print("MENU VISTA NON VALIDA %s: HUD nascosto o velo nero (una cutscene ha preso il comando?)" % nome)
		return
	var reg: Array = h.registro.duplicate()
	var visibili: Array = []
	var frames: Array = []      # [cornice, quanti testi c'erano gia' quando e' stata disegnata]
	var in_base := true
	var gioco: bool = str(m.state) == "play" and not m.inv_open
	var seq := 0
	for e: Dictionary in reg:
		seq += 1
		if e.has("base"):
			in_base = false
			if not gioco:
				visibili.clear()      # sotto una schermata il resto dell'interfaccia lo copre il pannello: conta solo cio' che e' sopra
		elif e.has("f"):
			var f: Rect2 = e["f"]
			visibili = visibili.filter(func(t): return not f.encloses((t["r"] as Rect2).grow(-1.0)))
			frames.append([f, seq])
		else:
			e["seq"] = seq
			visibili.append(e)
	# un testo che attraversa il bordo di una cornice disegnata prima di lui (esce dal pannello)
	for i in visibili.size():
		var tr: Rect2 = visibili[i]["r"]
		for fr: Array in frames:
			var f: Rect2 = fr[0]
			if int(fr[1]) > int(visibili[i]["seq"]):
				continue      # cornice disegnata dopo quel testo: lo avrebbe coperto
			var x := f.intersection(tr)
			if x.size.x > 2.0 and x.size.y > 3.0 and not f.grow(1.0).encloses(tr) and f.size.x > 12.0 and f.size.y > 12.0:
				problemi += 1
				print("MENU TAGLIATO %s: '%s' %s attraversa la cornice %s" % [nome, visibili[i]["t"], tr, f])
				break
	print("MENU vista %s: %d testi visibili, HUD visibile %s, velo %.2f, stato %s" % [nome, visibili.size(), h.is_visible_in_tree(), m.fade.color.a, m.state])
	var schermo := Rect2(Vector2.ZERO, h.size)
	for t: Dictionary in visibili:
		var r: Rect2 = t["r"]
		if not schermo.grow(2.0).encloses(r) and str(t["t"]).strip_edges() != "":
			problemi += 1
			print("MENU FUORI SCHERMO %s: '%s' %s (schermo %s)" % [nome, t["t"], r, h.size])
	for i in visibili.size():
		for j in range(i + 1, visibili.size()):
			var a: Rect2 = visibili[i]["r"]
			var b: Rect2 = visibili[j]["r"]
			var x := a.grow_individual(1.5, 0.0, 1.5, 0.0).intersection(b)      # anche se si toccano (meno di un pixel)
			if x.size.x > 2.0 and x.size.y > 3.0 and str(visibili[i]["t"]).strip_edges() != "" and str(visibili[j]["t"]).strip_edges() != "":
				problemi += 1
				print("MENU SOVRAPPOSTI %s: '%s' %s  x  '%s' %s" % [nome, visibili[i]["t"], a, visibili[j]["t"], b])
