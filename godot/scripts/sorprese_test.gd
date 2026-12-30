class_name SorpreseTest
extends RefCounted
## Prova (--sorpresatest [--solo=a,b]): fa partire gli eventi a sorpresa uno per uno e li fotografa in user://sorprese; poi il
## regista da solo, i pezzi che restano, le armi maneggiate male. Non salva la partita.

const SCATTI := {"treno": [2.9, 4.2, 5.2], "aereo": [4.6, 6.0], "viandante": [12.0, 17.0, 21.0], "cervi": [2.3, 3.4], "satellite": [2.0, 3.2, 6.0], "giorno": [4.0, 7.0],
	"processione": [9.0, 15.0], "esercito": [8.0, 11.0], "fermo": [2.0, 9.0], "impiccati": [2.0, 14.0], "corvi": [4.0, 21.5], "eco": [6.0, 16.0], "porta": [2.0, 6.0],
	"autostrada": [1.0, 6.0, 9.0], "palazzo": [1.0, 5.0, 18.0], "benzinaio": [4.0, 9.0, 13.0], "incrocio": [4.0, 11.5], "elicottero": [8.0, 15.0]}
const VICINO := {"tomba": 2.4, "televisori": 0.5, "telefono": 1.5, "porta": 3.0, "gemello": 2.6}

static var errori: Array = []


static func run(m) -> void:
	for i in 20:
		await m.get_tree().process_frame
	var solo := PackedStringArray()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--solo="):
			solo = a.substr(7).split(",")
	m.debug_prova = true
	m.settings["materia"] = 1
	m.build_area("world")
	m.persist["bosses"]["boss_jailer"] = true
	m.state = "play"
	while not (m.skin as W3DSkin).world_on:
		await m.get_tree().process_frame
	DebugFasi._atti(m, "a4_anziano")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://sorprese"))
	await _vai(m, 0)
	for r: Array in Sorprese.ELENCO:
		if not solo.is_empty() and not solo.has(r[0]):
			continue
		await _evento(m, r)
	if solo.is_empty() or solo.has("armi"):
		await _armi(m)
	if solo.is_empty() or solo.has("regista"):
		await _regista(m)
	if solo.is_empty() or solo.has("resta"):
		await _resta(m)
	print("SORPRESE ESITO=", "OK" if errori.is_empty() else "FALLITO", "  ", errori)
	m.get_tree().quit(0 if errori.is_empty() else 1)


static func _aspetta(m, s: float) -> void:      # secondi di gioco

	var t := 0.0
	while t < s:
		await m.get_tree().process_frame
		t += minf(m.get_process_delta_time(), 0.1)
		m.player.hp = m.player.max_hp
		m.player.inv = maxf(m.player.inv, 0.3)


## Kilgore gira in tondo
static func _cammina(m, s: float) -> void:
	var t := 0.0
	while t < s:
		await m.get_tree().process_frame
		var dt := minf(m.get_process_delta_time(), 0.1)
		t += dt
		m.move_body(m.player, Vector2.from_angle(Time.get_ticks_msec() * 0.0012) * 60.0 * dt, 4.0)


## in un posto aperto del bioma chiesto, lontano dalle strade affollate
static func _vai(m, bio: int) -> void:
	var c0: Vector2i = m.SEEDS[bio]
	if bio == 0:
		c0 += Vector2i(60, 34)
	var sk := m.skin as W3DSkin
	for giro in 140:
		var c: Vector2i = c0 + Vector2i((Vector2.from_angle(giro * 2.4) * giro * 0.8).round())
		if not m.inb(c):
			continue
		m.ensure_area(m.cell_pos(c), 2)
		if Sorprese._asciutto(m, Vector2(c), 12.0) and Sorprese._dislivello(sk, Vector2(c), 8.0) < 1.2 and Sorprese._porte_lontane(sk, Vector2(c), 24.0):
			c0 = c
			break
	DebugFasi._metti(m, m.cell_pos(m.free_near(c0)))
	await _aspetta(m, 5.0)
	m.player.position = m.safe_spot(m.player.position)


static func _evento(m, r: Array) -> void:
	var id: String = r[0]
	m.day_t = 0.0 if int(r[6]) == 1 else 0.36
	m.set_weather("")
	m.weather_t = 999.0
	await _vai(m, (r[2] as Array)[0] if not (r[2] as Array).is_empty() else 0)
	Sorprese.quando = 9999.0
	for e in m.enemies.duplicate():
		if is_instance_valid(e) and e.position.distance_to(m.player.position) < 400.0:
			m.enemies.erase(e)
			e.queue_free()
	if id == "eco":
		await _cammina(m, 6.5)
	var trovato := false
	for k in 6:
		if Sorprese.avvia(m, id):
			trovato = true
			break
	if not trovato:
		print("  ", id, ": posto vero non trovato qui, si accontenta")
		Sorprese.avvia(m, id, true)
	var s := Sorprese.attuale
	if s == null:
		errori.append(id + ": non parte")
		return
	if id in ["autostrada", "incrocio", "benzinaio"]:
		for i in 4:
			var e: Enemy = m.spawn_enemy(["goblin", "skeleton"][i % 2], (s.p + Vector2(i * 1.5 - 2.0, 3.0 if id != "autostrada" else 1.0)) * 16.0)
			e.awake = true
			e.set_process(true)
	var ora := 0.0
	var n := 0
	for quando: float in SCATTI.get(id, [3.0, 8.0]):
		if VICINO.has(id) and n == 1:
			m.player.position = (s.p + Vector2(0, VICINO[id])) * 16.0
		if id == "benzinaio" and n == 1:
			Reazioni.nasce(m, "fuoco", (s.p + Vector2(0, 2.0)) * 16.0)
		if id == "eco":
			await _cammina(m, quando - ora)
		else:
			await _aspetta(m, quando - ora)
		ora = quando
		if not is_instance_valid(s):
			break
		await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png("user://sorprese/%s_%d.png" % [id, n])
		n += 1
	var fps := Engine.get_frames_per_second()
	var piu_lento := 0.0
	var c0 := Time.get_ticks_usec()
	if is_instance_valid(s) and not s.finita:      # quanto costa il codice dell'evento, da solo
		s.call("_passo_" + id, 0.0)
		piu_lento = (Time.get_ticks_usec() - c0) / 1000.0
	if is_instance_valid(s) and not s.finita:
		s.t = s.dur - 1.0
		await _aspetta(m, 4.0)
	if is_instance_valid(Sorprese.attuale) and Sorprese.attuale == s:
		errori.append(id + ": non finisce")
		s.chiudi()
	Sorprese._poi.clear()
	print("SORPRESA ", id, "  posto=", trovato, "  fps=", fps, "  codice=%.2f ms" % piu_lento, "  resti=", (m.persist.get(FuturoMondo.RESTANO, []) as Array).size())


static func _armi(m) -> void:
	await _vai(m, 0)
	var esiti := {"scoppio": 0, "caduta": 0, "altro": 0, "imparato": 0}
	for giro in 60:
		var e: Enemy = m.spawn_enemy("goblin", m.player.position + Vector2(80, 0))
		var f: Enemy = m.spawn_enemy("orc", m.player.position + Vector2(100, 24))
		e.arm_future()
		e.inesperto = true
		e.gun_dir = Vector2.LEFT
		var hp := f.hp
		if not e._incidente():
			esiti["imparato"] += 1
		elif e.guasto > 0.0:
			esiti["scoppio"] += 1
			if esiti["scoppio"] == 1:
				e.awake = true
				e.set_process(true)
				await _aspetta(m, 0.8)
				m.get_viewport().get_texture().get_image().save_png("user://sorprese/armi_0.png")
				await _aspetta(m, 0.75)
				m.get_viewport().get_texture().get_image().save_png("user://sorprese/armi_1.png")
				if is_instance_valid(e) and not e.dying:
					errori.append("l'arma non e' scoppiata")
		elif not e.armed:
			esiti["caduta"] += 1
		else:
			esiti["altro"] += 1
			if is_instance_valid(f) and f.hp >= hp and is_instance_valid(e) and e.hp >= e.max_hp:
				errori.append("colpo storto senza feriti")
		for x in [e, f]:
			if is_instance_valid(x):
				m.enemies.erase(x)
				x.queue_free()
	print("ARMI ", esiti)
	Sorprese.lascia_arma(m, m.player.position + Vector2(90, 0))
	var g: Enemy = m.spawn_enemy("goblin", m.player.position + Vector2(130, 0))
	g.awake = true
	g.set_process(true)
	await _aspetta(m, 3.0)
	if is_instance_valid(g) and not g.dying and not g.armed and g.inesperto:
		errori.append("l'arma a terra non viene raccolta")


## da solo: in dieci minuti simulati quante ne fa partire
static func _regista(m) -> void:
	await _vai(m, 0)
	m.persist.erase(Sorprese.FATTE)
	Sorprese.quando = 1.0
	var viste: Array = []
	for i in 6:
		for e in m.enemies.duplicate():
			if is_instance_valid(e):
				e.awake = false
		Sorprese.quando = 1.0
		await _aspetta(m, 6.5)
		if is_instance_valid(Sorprese.attuale):
			viste.append(Sorprese.attuale.tipo)
			Sorprese.attuale.chiudi()
			Sorprese._poi.clear()
	print("REGISTA in 6 occasioni: ", viste, " puo'=", Sorprese.si_puo(m), " idonee=", Sorprese.idonee(m))
	if viste.size() < 3:
		errori.append("il regista ne fa partire troppo poche")


static func _resta(m) -> void:
	for passo: Array in [["a2_carro", "atto2"], ["a4_anziano", "atto4"], ["a5_signore", "atto5"]]:
		m.persist[Campaign.STEP] = Campaign.list().find(Campaign.find(passo[0]))
		await _vai(m, 1)
		m.day_t = 0.9
		FuturoMondo._appena = 9.0
		await _aspetta(m, 9.0)
		var quanti := {}
		for k in FuturoMondo.vivi:
			quanti[FuturoMondo.vivi[k]["tipo"]] = int(quanti.get(FuturoMondo.vivi[k]["tipo"], 0)) + 1
		print("RESTA ", passo[1], " avanza=", snappedf(Sorprese.avanza(m), 0.01), " settori=", FuturoMondo.semi.size(), " pezzi=", quanti)
		var q := Vector2.ZERO
		var meglio := 999.0
		for k in FuturoMondo.vivi:
			var c: Vector2 = FuturoMondo.vivi[k]["q"]
			if c.distance_to(m.player.position / 16.0) < meglio and c.distance_to(m.player.position / 16.0) > 3.0:
				meglio = c.distance_to(m.player.position / 16.0)
				q = c
		if q != Vector2.ZERO:
			m.player.position = m.safe_spot((q + Vector2(0, 4)) * 16.0)
			await _aspetta(m, 3.0)
			m.get_viewport().get_texture().get_image().save_png("user://sorprese/resta_%s.png" % passo[1])
