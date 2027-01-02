extends RefCounted
## Prova della stanza del tempo coi comandi veri: togliere, mettere, presa spezzata, oggetti, porta, ponte, stregone.
## Uso: godot --audio-driver Dummy --path godot -- --tempotest   (scatti in user://tempo)

const Tutorial = preload("res://scripts/tutorial.gd")
static var male := 0


static func dico(ok: bool, cosa: String) -> void:
	male += 0 if ok else 1
	print("TEMPO ", "ok   " if ok else "MALE ", cosa)


static func secondi(m, s: float) -> void:
	var fine: float = Tempo.istanza.t + s if Tempo.viva() else 0.0
	var stop := Time.get_ticks_msec() + 20000
	while Tempo.viva() and Tempo.istanza.t < fine and Time.get_ticks_msec() < stop:
		await m.get_tree().process_frame


static func foto(m, nome: String) -> void:
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://tempo/%s.png" % nome)


static func premi(m, a: String, s: float, scatto := "") -> void:
	Input.action_press(a)
	await secondi(m, s)
	if scatto != "":
		await foto(m, scatto)
	Input.action_release(a)
	await m.get_tree().process_frame
	await m.get_tree().process_frame


static func fermi(m) -> void:
	for e: Enemy in m.enemies:
		e.set_process(false)


## Kilgore a `da` celle dal bersaglio, girato verso di lui
static func vai(m, p: Vector2, dx := -56.0) -> void:
	m.player.position = p + Vector2(dx, 0)
	m.player.face = Vector2(-signf(dx), 0)
	m.player.inv = 0.0


## nel gioco vero: mondo aperto attorno a Vespra e un sotterraneo
static func mondo(m) -> void:
	dico(Tempo.ovunque, "acceso di base, senza menu debug")
	await DebugFasi.avvia(m, "a1_anziano")
	var g := 0
	while (m.state != "play" or m.area != "world" or not (m.skin as W3DSkin).world_on) and g < 1500:
		g += 1
		await m.get_tree().process_frame
	for i in 90:
		await m.get_tree().process_frame
	Tempo.prova_fermi = true
	m.day_t = 0.5
	Tempo.ovunque = false
	m._debug_activate_function("tempo")
	for i in 3:
		await m.get_tree().process_frame
	dico(Tempo.viva() and Tempo.ovunque, "acceso nel mondo")
	if not Tempo.viva():
		return
	var fl: Dictionary = Story.flags(m)
	var preso = fl.get(Story.CHRONO)
	fl.erase(Story.CHRONO)
	dico(not Tempo._attiva(m) and not Tempo.prende(m, "heavy") and not Tempo.prende(m, "parry"), "senza apparecchio: niente potere")
	fl[Story.CHRONO] = preso
	dico(preso != null and Tempo.prende(m, "heavy"), "con l'apparecchio: il potere c'e'")
	var T: Tempo = Tempo.istanza
	var sk := m.skin as W3DSkin
	var pl: Player = m.player
	pl.max_hp = 9999.0
	pl.hp = 9999.0
	# il punto con piu' oggetti diversi nei dintorni
	var tipi := {}
	var meglio := pl.position
	var voto := -1
	for v: Dictionary in sk.pezzi_vicini(pl.position, 700.0, ["legno", "molle", "metallo"]):
		var intorno := {}
		for w: Dictionary in T._naturali(v["px"], 46.0):
			intorno[w["orig"][1]["kind"]] = true
		var chiome := 0      # sotto gli alberi non si vede niente
		for w: Dictionary in T._naturali(v["px"], 110.0):
			chiome += 1 if w["tipo"] == "albero" else 0
		if intorno.size() * 2 - chiome > voto:
			voto = intorno.size() * 2 - chiome
			meglio = v["px"]
	print("TEMPO    posto: ", meglio, " voto ", voto)
	pl.position = m.safe_spot(meglio + Vector2(0, 40))
	pl.face = (meglio - pl.position).normalized()
	pl.cam.reset_smoothing()
	for i in 60:
		await m.get_tree().process_frame
	await foto(m, "m0_prima")
	for w: Dictionary in T._naturali(meglio, 46.0):
		tipi[w["tipo"]] = int(tipi.get(w["tipo"], 0)) + 1
	print("TEMPO    attorno: ", tipi)
	var t0 := Time.get_ticks_usec()
	var toccati := T._zona(meglio, 1).size()
	print("TEMPO    primo tocco: %d cose in %.1f ms" % [toccati, (Time.get_ticks_usec() - t0) / 1000.0])
	await secondi(m, 0.5)
	await foto(m, "m1_piu1")
	T._zona(meglio, 1)
	await secondi(m, 0.5)
	await foto(m, "m2_piu2")
	for i in 3:
		T._zona(meglio, -1)
	await secondi(m, 0.5)
	await foto(m, "m3_meno1")
	T._zona(meglio, -1)
	await secondi(m, 0.5)
	await foto(m, "m4_meno2")
	dico(toccati > 0 and T.cose.size() >= toccati, "gli oggetti veri cambiano (%d)" % T.cose.size())
	# nemici veri coi comandi
	T.squilibrio = 0.0
	T.mano = 3
	var campo: Vector2 = m.safe_spot(pl.position + Vector2(0, 90))
	var e: Enemy = m.spawn_enemy("goblin", campo + Vector2(50, 0))
	pl.position = campo
	pl.face = Vector2.RIGHT
	pl.lock = e
	await secondi(m, 0.2)
	await premi(m, "heavy", 0.1)
	dico(is_instance_valid(e) and int(e.get_meta("eta", 0)) == 1, "goblin vecchio")
	pl.lock = e
	await premi(m, "heavy", 0.8, "m5_carica")
	await secondi(m, 0.2)
	dico(not is_instance_valid(e) and T.cumuli.size() == 1, "goblin in polvere (mano %d)" % T.mano)
	T.mano = 0
	T.squilibrio = 0.0
	var l: Enemy = m.spawn_enemy("wolf", campo + Vector2(48, 30))
	pl.lock = l
	await premi(m, "parry", 1.55, "m5_lupo")
	dico(T.mano == 3 and T.bimbi.size() == 1, "lupo appena nato (mano %d)" % T.mano)
	await secondi(m, 0.3)
	await foto(m, "m6_cucciolo")
	var boss: Enemy = m.spawn_enemy("knight_fallen", campo + Vector2(60, 0))
	boss.shield_state = 0
	pl.lock = boss
	T.squilibrio = 0.0
	var vita := boss.hp
	await premi(m, "heavy", 1.3)
	dico(is_instance_valid(boss) and boss.hp < vita and boss.hp > vita * 0.3 and int(boss.get_meta("eta")) == 3, "un campione invecchia ma non muore (%d%%)" % int(100.0 * boss.hp / vita))
	# si esce e si torna
	var cambiate := T.cose.size()
	for q in m.enemies.duplicate():
		if q.position.distance_to(pl.position) < 400.0:
			m.enemies.erase(q)
			q.queue_free()
	await DebugFasi._dungeon(m, DebugFasi._giro, "d1")
	for i in 20:
		await m.get_tree().process_frame
	T = Tempo.istanza
	dico(Tempo.viva() and T.qui == "d1", "vale anche nel sotterraneo")
	var nat: Array = []
	for r: Rect2i in m.rooms:
		nat.append_array(T._naturali(Vector2(r.get_center()) * 16.0, 110.0))
	print("TEMPO    oggetti nel sotterraneo: ", nat.size())
	if nat.size() > 0:
		pl.position = m.safe_spot(nat[0]["p"] + Vector2(0, 24)) if m.free_at(nat[0]["p"] + Vector2(0, 24), 5.0) else pl.position
		pl.cam.reset_smoothing()
		await secondi(m, 0.5)
		await foto(m, "d0_prima")
		for k in StanzaViva.pezzi:
			for q in StanzaViva.pezzi[k]["pieces"]:
				if (q["p"] as Vector2).distance_to(pl.position / 16.0) < 5.0:
					print("TEMPO    vicino: ", q["kind"], " ", q["p"] - pl.position / 16.0, " ", StanzaViva.pezzi[k]["mat"])
		for q in m.props:
			if is_instance_valid(q) and q.position.distance_to(pl.position) < 80.0:
				print("TEMPO    prop: ", q.kind, " ", (q.position - pl.position) / 16.0)
		T.visible = false
		T.vista.visible = false
		await secondi(m, 0.2)
		await foto(m, "d0_spento")
		T.vista.visible = true
		var fatte := T._zona(nat[0]["p"], 1).size()
		await secondi(m, 0.5)
		await foto(m, "d1_dopo")
		dico(fatte > 0, "gli arredi veri cambiano (%d)" % fatte)
	m.change_area("world")
	g = 0
	while (m.state != "play" or m.area != "world") and g < 1500:
		g += 1
		await m.get_tree().process_frame
	for i in 30:
		await m.get_tree().process_frame
	dico(Tempo.viva() and Tempo.istanza.cose.size() == cambiate, "tornati fuori le cose sono rimaste cambiate (%d di %d)" % [Tempo.istanza.cose.size(), cambiate])
	Tempo.accendi(m)
	dico(not Tempo.prende(m, "heavy"), "spento: i comandi tornano quelli di sempre")


## ogni tipo di cosa del mondo, anno per anno: scatti c_<tipo>_<anno> in user://tempo
static func curiosita(m) -> void:
	await DebugFasi.avvia(m, "a1_anziano")
	var g := 0
	while (m.state != "play" or m.area != "world" or not (m.skin as W3DSkin).world_on) and g < 1500:
		g += 1
		await m.get_tree().process_frame
	for i in 90:
		await m.get_tree().process_frame
	Tempo.prova_fermi = true
	m.day_t = 0.5
	Tempo.ovunque = false
	m._debug_activate_function("tempo")
	for i in 3:
		await m.get_tree().process_frame
	var T: Tempo = Tempo.istanza
	var pl: Player = m.player
	pl.max_hp = 9999.0
	pl.hp = 9999.0
	var trovati := {}
	for b: Dictionary in T._naturali(pl.position, 1500.0):
		if str(b["orig"][1]["kind"]) == "ruin" and b["tipo"] == "casa":
			b["tipo_foto"] = "rovinona"
		var tf: String = b.get("tipo_foto", b["tipo"])
		var vicini := T._naturali(b["p"], 70.0).filter(func(w: Dictionary) -> bool: return w["tipo"] in ["albero", "casa"]).size()
		if not trovati.has(tf) or vicini < int(trovati[tf][1]):
			trovati[tf] = [b, vicini]
	print("TEMPO    nel mondo: ", trovati.keys())
	for tf: String in ["pietra", "tomba", "rovina", "rovinona", "casa", "campo"]:
		if not trovati.has(tf):
			print("TEMPO    manca ", tf)
			continue
		var b: Dictionary = trovati[tf][0]
		pl.position = m.safe_spot(T._dove(b, b["p"] + Vector2(0, 60)) + Vector2(0, 46))
		pl.face = Vector2.UP
		pl.cam.reset_smoothing()
		for i in 25:
			m.state = "play"
			await m.get_tree().process_frame
		var eta := 0
		var dist := Tempo.COSE[b["tipo"]] as Dictionary
		if not T._adotta(b):
			dico(false, tf + " non si adotta")
			continue
		T._rifai_cosa(b)
		for meta: int in [0, 1, 2, -1, -2]:
			if not dist.has(meta):
				continue
			while int(b["eta"]) != meta:
				T._cosa(b, signi(meta - int(b["eta"])))
			await secondi(m, 0.6)
			await foto(m, "c_%s_%d" % [tf, [0, 1, 2, -1, -2].find(meta)])
		dico(true, "%s: tutte le eta'" % tf)


## le lezioni dopo il recupero dell'apparecchio, coi comandi veri: ognuna compare e si chiude solo facendo la mossa
static func lezioni(m) -> void:
	for lingua in [Loc.EN, Loc.IT]:      # gli inviti coi tasti del pad: l'inglese deve essere intero
		Loc.set_language(lingua)
		for cosa: String in ["RACCOGLI FUNGHI", "RACCOGLI ERBE", "RACCOGLI", "PARLA", "ENTRA", "SUONA LA CAMPANA", "TIRA LA LEVA", "PRENDI  RELIQUIA: X"]:
			var e := Loc.t("E  " + cosa)
			var a := Loc.t("A  " + cosa)
			dico(a.substr(1) == e.substr(1) and (lingua == Loc.IT or not a.contains(cosa)), "invito sul pad: %s" % a)
	Tutorial.consigli_prova = true
	await DebugFasi.avvia(m, "a1_anziano")
	var g := 0
	while (m.state != "play" or m.area != "world" or not (m.skin as W3DSkin).world_on) and g < 1500:
		g += 1
		await m.get_tree().process_frame
	for i in 60:
		await m.get_tree().process_frame
	Tempo.prova_fermi = true
	m.day_t = 0.5
	# l'apparecchio si raccoglie davvero: e' quello ad accendere il potere, senza menu debug
	var fl: Dictionary = Story.flags(m)
	Tutorial.tempo_da_capo(m)
	fl.erase(Story.CHRONO)
	fl[W3DCine.FLAG] = true
	fl["dev_x"] = m.player.position.x / 16.0
	fl["dev_y"] = m.player.position.y / 16.0
	for i in 3:
		await m.get_tree().process_frame
	m.state = "play"
	dico(Story.is_done(m, Story.CHRONO), "apparecchio raccolto camminandoci sopra")
	for i in 3:
		await m.get_tree().process_frame
	dico(Tempo._attiva(m), "raccolto: il potere c'e' subito")
	m.dlg = {}
	m.state = "play"
	for i in 3:
		await m.get_tree().process_frame
	var T: Tempo = Tempo.istanza
	var pl: Player = m.player
	pl.max_hp = 9999.0
	pl.hp = 9999.0
	pl.flasks = 0
	m.persist[Tutorial.THROW_FLAG] = true
	for id in Tutorial.BASE + Tutorial.OUT:
		m.persist["tuto"][id] = true
	print("TEMPO    singolarita' ", Story.sing(m), " cronotone ", pl.chrono)
	if Story.sing_wait(m):
		await secondi(m, 3.0)
		dico(not Tutorial.cur.begins_with("t_"), "prima del risveglio dell'apparecchio nessuna lezione")
		m.summon()
	pl.chrono = Chrono.MAX_E
	dico(await lezione(m, "t_evoca"), "prima lezione: evocare")
	m.summon()
	await secondi(m, 1.0)
	if is_instance_valid(m.active_chrono_bubble):
		m.active_chrono_bubble.queue_free()
	for q in m.enemies.duplicate():
		m.enemies.erase(q)
		q.queue_free()
	var campo: Vector2 = m.safe_spot(pl.position)
	pl.position = campo
	pl.face = Vector2.RIGHT
	pl.lock = null
	var e: Enemy = m.spawn_enemy("goblin", campo + Vector2(50, 0))
	e.max_hp = 5000.0      # il fuoco automatico non deve abbatterlo
	e.hp = 5000.0
	dico(await lezione(m, "t_togli"), "poi togliere")
	await secondi(m, 1.0)
	dico(Tutorial.cur == "t_togli" and Tutorial.done_t < 0.0, "resta finche' non si toglie davvero")
	await premi(m, "parry", 0.4)
	await secondi(m, 0.1)
	dico(Tutorial.done_t >= 0.0 and T.mano == 1, "fatto: la lezione si chiude (mano %d)" % T.mano)
	dico(await lezione(m, "t_metti"), "poi mettere")
	await premi(m, "heavy", 0.1)
	await secondi(m, 0.1)
	dico(m.persist["tuto"].has("t_metti"), "messi")
	dico(await lezione(m, "t_lungo"), "poi tenere piu' a lungo")
	T.squilibrio = 0.0
	await premi(m, "parry", 0.95)
	await secondi(m, 0.1)
	dico(m.persist["tuto"].has("t_lungo"), "due anni in una presa (mano %d)" % T.mano)
	if m.enemies.is_empty():
		e = m.spawn_enemy("goblin", campo + Vector2(50, 0))
	m.enemies[0].awake = true
	dico(await lezione(m, "t_para"), "poi parare")
	pl.st = pl.max_st
	await premi(m, "dash", 0.05)
	await secondi(m, 0.4)
	dico(m.persist["tuto"].has("t_para"), "parato (stato %s, attiva %s, parata %.2f, fiato %.0f)" % [m.state, Tempo._attiva(m), pl.parry_t, pl.st])
	T.mano = 4
	dico(await lezione(m, "t_peso"), "con tanti anni addosso: pesano")
	T.mano = 1
	for q in m.enemies.duplicate():
		m.enemies.erase(q)
		q.queue_free()
	for v: Dictionary in T.sk.pezzi_vicini(pl.position, 700.0, ["legno", "molle", "metallo"]):
		if Tempo.TIPO_MONDO.has(v["kind"]):
			pl.position = m.safe_spot(v["px"] + Vector2(-30, 0))
			pl.face = (v["px"] - pl.position).normalized()
			break
	dico(await lezione(m, "t_cose"), "senza nemici: anche le cose")
	Loc.set_language(Loc.EN)
	await secondi(m, 0.2)
	await foto(m, "l_inglese")
	Loc.set_language(Loc.IT)
	fine(m)


static func lezione(m, id: String) -> bool:
	var da: float = Tempo.istanza.t
	while Tempo.istanza.t - da < 14.0:
		m.msg_t = 0.0
		await m.get_tree().process_frame
		if Tutorial.cur == id:
			await secondi(m, 0.4)
			await foto(m, "l_" + id)
			await m.get_tree().process_frame      # un tasto premuto dopo il disegno non si vedrebbe
			return true
	print("TEMPO    a schermo: '%s' stato %s mano %d attesa %.1f crono %.0f bolla %s fatti %s viste %s" % [Tutorial.cur, m.state, Tempo.istanza.mano, Tutorial.gap_t, m.player.chrono,
			is_instance_valid(m.active_chrono_bubble), m.persist.get(Consigli.CHIAVE), m.persist["tuto"].keys().filter(func(k): return str(k).begins_with("t_"))])
	return false


static func fine(m) -> void:
	print("TEMPO ESITO=", "OK" if male == 0 else "MALE %d" % male)
	m.get_tree().quit(1 if male > 0 else 0)


static func run(m) -> void:
	DirAccess.make_dir_recursive_absolute("user://tempo")
	for i in 40:
		await m.get_tree().process_frame
	m.state = "play"
	if OS.get_cmdline_user_args().has("--lezioni"):
		await lezioni(m)
		return
	if OS.get_cmdline_user_args().has("--curiosita"):
		await curiosita(m)
		print("TEMPO ESITO=", "OK" if male == 0 else "MALE %d" % male)
		m.get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--mondo"):
		await mondo(m)
		fine(m)
		return
	await DebugFasi.avvia(m, "stanza_tempo")
	var stop := Time.get_ticks_msec() + 40000
	while not Tempo.viva() and Time.get_ticks_msec() < stop:
		await m.get_tree().process_frame
	if not Tempo.viva():
		print("TEMPO ESITO=MALE la stanza non parte")
		m.get_tree().quit(1)
		return
	var T: Tempo = Tempo.istanza
	Tempo.prova_fermi = true
	var pl: Player = m.player
	pl.max_hp = 9999.0
	pl.hp = 9999.0
	await secondi(m, 1.0)
	await foto(m, "0_ingresso")
	# tutti fermi tranne quello che serve
	for e: Enemy in m.enemies:
		e.set_process(false)
	var a: Enemy = m.enemies[1]
	for i in 4:
		if i != 1:
			m.enemies[i].position = m.cell_pos(Vector2i(5 + i * 2, 16))
	a.position = m.cell_pos(Vector2i(14, 12))
	vai(m, a.position)
	await premi(m, "parry", 0.4, "1_toglie")
	dico(T.mano == 1 and int(a.get_meta("eta")) == -1, "tocco breve: un anno, carne (mano %d, eta %d)" % [T.mano, a.get_meta("eta")])
	a.set_process(false)
	await premi(m, "parry", 0.4)
	dico(int(a.get_meta("eta")) == -2 and T.mano == 2, "soldato")
	a.set_process(false)
	await secondi(m, 0.3)
	await foto(m, "2_soldato")
	await premi(m, "heavy", 0.1)
	dico(T.mano == 1 and int(a.get_meta("eta")) == -1, "destro breve: uno scatto (mano %d eta %d)" % [T.mano, a.get_meta("eta")])
	T.mano = 4
	T.squilibrio = 0.0
	await premi(m, "heavy", 1.4, "3_carica")
	await secondi(m, 0.3)
	a.set_process(false)
	dico(int(a.get_meta("eta")) == 2 and T.mano == 1, "destro lungo: tre scatti, senza braccio (mano %d eta %d)" % [T.mano, a.get_meta("eta")])
	await foto(m, "4_monco")
	T.squilibrio = 0.0
	await premi(m, "heavy", 0.1)
	dico(T.cumuli.size() == 1 and T.mano == 0, "polvere (cumuli %d)" % T.cumuli.size())
	await premi(m, "heavy", 0.3)
	dico(T.mano == 0, "senza anni il destro non fa niente")
	# il mucchio torna in piedi
	await premi(m, "parry", 0.4)
	dico(T.cumuli.is_empty() and T.mano == 1, "togliere alla polvere lo rialza (cumuli %d mano %d vita %d/%d tolti %d)" % [T.cumuli.size(), T.mano, pl.hp, pl.max_hp, T.tolti])
	# presa spezzata
	fermi(m)
	T.squilibrio = 0.0
	T.mano = 0
	var b: Enemy = m.enemies.back()
	var eta0 := int(b.get_meta("eta"))
	vai(m, b.position)
	Input.action_press("parry")
	await secondi(m, 0.5)
	var eta1 := int(b.get_meta("eta"))
	pl.hp -= 30.0
	await m.get_tree().process_frame
	await m.get_tree().process_frame
	Input.action_release("parry")
	dico(eta1 == eta0 - 1 and int(b.get_meta("eta")) == eta0 and T.mano == 0, "colpito: gli anni tornano (eta %d -> %d, mano %d)" % [eta1, b.get_meta("eta"), T.mano])
	# il ragazzino
	await secondi(m, 0.1)
	fermi(m)
	var c: Enemy = m.enemies[0]
	c.position = m.cell_pos(Vector2i(12, 8))
	vai(m, c.position)
	T.squilibrio = 0.0
	await premi(m, "parry", 1.55)
	dico(T.bimbi.size() == 1 and not m.enemies.has(c) and T.mano == 3, "ragazzino, non piu' colpibile (mano %d bimbi %d eta %d tolti %d)" % [T.mano, T.bimbi.size(), c.get_meta("eta") if is_instance_valid(c) else 99, T.tolti])
	await secondi(m, 0.4)
	await foto(m, "5_ragazzino")
	await secondi(m, 2.4)
	dico(T.bimbi.is_empty(), "il ragazzino se n'e' andato")
	# gli oggetti: la zona intera, ognuno a modo suo
	for e: Enemy in m.enemies:
		if e != T.mago:
			e.position = m.cell_pos(Vector2i(34, 8))
	var campo: Array = [["barile", 12, 10], ["cassa", 13, 13], ["ferro", 14, 11], ["masso", 13, 9], ["pianta", 11, 12]]
	for q: Array in campo:
		var nuova := {"tipo": q[0], "c": Vector2i(q[1], q[2]), "p": m.cell_pos(Vector2i(q[1], q[2])), "eta": 0, "n": T._mesh(null)}
		T.cose.push_front(nuova)
		T._rifai_cosa(nuova)
	for x in T.cose.duplicate().slice(5):      # via gli altri della prima stanza
		if x["c"].x < 21:
			x["n"].queue_free()
			m.block.erase(x["c"])
			T.cose.erase(x)
	pl.position = m.cell_pos(Vector2i(10, 11))
	pl.face = Vector2.RIGHT
	var centro: Vector2 = m.cell_pos(Vector2i(12, 11))
	await secondi(m, 0.2)
	await foto(m, "6_oggetti_0")
	T._zona(centro, -1)
	await secondi(m, 0.5)
	await foto(m, "6_oggetti_meno1")
	T._zona(centro, -1)
	await secondi(m, 0.5)
	await foto(m, "6_oggetti_meno2")
	for i in 3:
		T._zona(centro, 1)
	await secondi(m, 0.5)
	await foto(m, "6_oggetti_piu1")
	T._zona(centro, 1)
	await secondi(m, 0.5)
	await foto(m, "6_oggetti_piu2")
	for x in T.cose.slice(0, 5):
		print("TEMPO    ", x["tipo"], " eta=", x["eta"])
		if x["tipo"] == "masso":
			dico(int(x["eta"]) == 0, "la roccia non cambia")
	# col comando vero: si mira a un oggetto
	T.mano = 1
	T.squilibrio = 0.0
	T.cose = T.cose.filter(func(x): 
		if x["c"].x < 21:
			x["n"].queue_free()
			m.block.erase(x["c"])
			return false
		return true)
	var solo := {"tipo": "barile", "c": Vector2i(13, 11), "p": m.cell_pos(Vector2i(13, 11)), "eta": 0, "n": T._mesh(null)}
	T.cose.append(solo)
	T._rifai_cosa(solo)
	vai(m, solo["p"], -40.0)
	await premi(m, "heavy", 0.1)
	dico(int(solo["eta"]) == 1 and T.mano == 0, "un barile solo si puo' mirare: marcio")
	# la porta
	T.mano = 2
	T.squilibrio = 0.0
	pl.position = m.cell_pos(Vector2i(19, 11))
	pl.face = Vector2.RIGHT
	await secondi(m, 0.1)
	dico(not m.free_at(m.cell_pos(Vector2i(22, 11)), 5.0), "la porta e' chiusa")
	await premi(m, "heavy", 0.7)
	dico(T.porta == 2 and m.free_at(m.cell_pos(Vector2i(22, 11)), 5.0), "la porta cade a pezzi (%d)" % T.porta)
	await secondi(m, 0.3)
	await foto(m, "7_porta")
	# il ponte
	T.mano = 0
	T.squilibrio = 0.0
	for e: Enemy in m.enemies:
		if e != T.mago:
			e.position = m.cell_pos(Vector2i(41, 16))
	pl.position = m.cell_pos(Vector2i(26, 11))
	pl.face = Vector2.RIGHT
	await secondi(m, 0.2)
	await foto(m, "8_ponte_rotto")
	dico(not m.free_at(m.cell_pos(Vector2i(29, 11)), 5.0), "senza ponte non si passa")
	await premi(m, "parry", 0.95)
	dico(T.ponte == -2 and m.free_at(m.cell_pos(Vector2i(29, 11)), 5.0), "il ponte torna intero (%d, mano %d)" % [T.ponte, T.mano])
	await foto(m, "8_ponte_intero")
	var g: Enemy = m.enemies.filter(func(e): return e != T.mago)[0]
	g.position = m.cell_pos(Vector2i(30, 11))
	var quanti: int = m.enemies.size()
	await premi(m, "heavy", 0.1)
	dico(T.ponte == -1 and m.enemies.size() == quanti - 1, "ponte invecchiato: chi c'era sopra precipita")
	# B da fermo para, B con una direzione schiva
	pl.st = pl.max_st
	pl.parry_cd = 0.0
	Input.action_press("dash")
	await m.get_tree().process_frame
	await m.get_tree().process_frame
	Input.action_release("dash")
	dico(pl.parry_t > 0.0 and pl.dash_t <= 0.0, "B da fermo: parata")
	await secondi(m, 0.8)
	Input.action_press("move_left")
	await m.get_tree().process_frame
	Input.action_press("dash")
	await m.get_tree().process_frame
	await m.get_tree().process_frame
	dico(pl.dash_t > 0.0, "B con una direzione: schivata")
	Input.action_release("dash")
	Input.action_release("move_left")
	# lo stregone
	await secondi(m, 0.5)
	T.squilibrio = 0.0
	T.mano = 3
	pl.position = m.cell_pos(Vector2i(43, 11))
	pl.max_hp = 9999.0
	pl.hp = 9999.0
	T.mago.position = m.cell_pos(Vector2i(48, 11))
	T.mago.awake = true
	T.mago.set_process(true)
	T.mago_cd = 0.0
	var visti := {}
	var fatte := {}
	var via: float = T.t
	while T.t - via < 14.0 and is_instance_valid(T.mago):
		visti[T.mago_stato] = true
		if T.mago_stato in ["ruba", "lancia"] and T.mago_t > 0.7 and not fatte.has(T.mago_stato):
			fatte[T.mago_stato] = true
			await foto(m, "9_mago_" + T.mago_stato)
		if visti.has("lancia") and T.mago_stato == "" and visti.has("ruba"):
			break
		await m.get_tree().process_frame
	dico(visti.has("ruba") and visti.has("lancia"), "lo stregone ruba e lancia: %s (mano %d)" % [visti.keys(), T.mano])
	# parata del suo colpo
	T.mago_anni = 2
	T.mago_stato = "lancia"
	T.mago_t = 0.0
	T.mago_hp = T.mago.hp
	var eta_m := int(T.mago.get_meta("eta"))
	T.mago.position = m.cell_pos(Vector2i(48, 11))
	pl.position = m.cell_pos(Vector2i(43, 11))
	pl.inv = 0.0
	pl.slow_t = 0.0
	var k := 0
	while T.mago_stato == "lancia" and k < 600:
		if T.mago_t > 0.8 and pl.parry_t <= 0.0:
			pl.parry_t = 0.26
			pl.inv = 0.0
		k += 1
		await m.get_tree().process_frame
	dico(is_instance_valid(T.mago) and int(T.mago.get_meta("eta")) > eta_m, "parato: gli anni tornano allo stregone")
	# troppo in una volta
	var h: Enemy = T._scheletro(pl.position + Vector2(0, 60))
	h.set_process(false)
	T.squilibrio = 7.6
	T._zona(h.position, 1)
	dico(T.irruzioni == 1 and h.armed, "troppi anni: il futuro irrompe, gli scheletri hanno armi vere")
	await secondi(m, 0.4)
	await foto(m, "10_futuro")
	# morte e nuova partenza
	pl.inv = 0.0
	pl.hp = 1.0
	pl.pietra_cd = 99.0
	pl.hurt(50.0, Vector2.LEFT)
	await secondi(m, 0.0)
	for i in 20:
		await m.get_tree().process_frame
	m.respawn()
	for i in 20:
		await m.get_tree().process_frame
	dico(m.area == Tempo.AREA and Tempo.viva() and m.enemies.size() == 9 and T.porta == 0, "dopo la morte la stanza ricomincia (%s, nemici %d)" % [m.area, m.enemies.size()])
	print("TEMPO ESITO=", "OK" if male == 0 else "MALE %d" % male)
	m.get_tree().quit(1 if male > 0 else 0)
