class_name SorpreseTest
extends RefCounted
## Prova (--sorpresatest [--solo=a,b]): fa partire gli eventi a sorpresa uno per uno e li fotografa in user://sorprese; poi il
## regista da solo, i pezzi che restano, le armi maneggiate male. Non salva la partita.

const SCATTI := {"treno": [2.9, 4.2, 5.2], "aereo": [4.6, 6.0], "viandante": [12.0, 17.0, 21.0], "cervi": [2.3, 3.4], "satellite": [2.0, 3.2, 6.0], "giorno": [4.0, 7.0],
	"processione": [9.0, 15.0], "esercito": [8.0, 11.0], "fermo": [2.0, 9.0], "impiccati": [2.0, 14.0], "corvi": [4.0, 21.5], "eco": [6.0, 16.0], "porta": [2.0, 6.0],
	"autostrada": [1.0, 6.0, 9.0], "palazzo": [1.0, 5.0, 18.0], "benzinaio": [4.0, 9.0, 13.0], "incrocio": [4.0, 11.5], "elicottero": [8.0, 15.0]}
const VICINO := {"tomba": 2.4, "televisori": 0.5, "telefono": 1.5, "porta": 3.0, "gemello": 2.6}

static var errori: Array = []
static var suffisso := ""


static func run(m) -> void:
	for i in 20:
		await m.get_tree().process_frame
	var solo := PackedStringArray()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--solo="):
			solo = a.substr(7).split(",")
	m.debug_prova = true
	m.settings["materia"] = 1
	var coda := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--tilt="):      # la camera inclinata come la tiene chi gioca (2 = 60 gradi, 3 = 48)
			m.settings["tilt"] = int(a.substr(7))
			coda = "_t" + a.substr(7)
	suffisso = coda
	m.build_area("world")
	m.persist["bosses"]["boss_jailer"] = true
	m.state = "play"
	while not (m.skin as W3DSkin).world_on:
		await m.get_tree().process_frame
	DebugFasi._atti(m, "a4_anziano")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://sorprese"))
	if OS.get_cmdline_user_args().has("--urti"):
		await _urti(m, solo)
		print("URTI ESITO=", "OK" if errori.is_empty() else "FALLITO", "  ", errori)
		m.get_tree().quit(0 if errori.is_empty() else 1)
		return
	await _vai(m, 0)
	if solo.has("campionario"):
		await _campionario(m)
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


## --solo=campionario: i pezzi del futuro in fila davanti a Kilgore, con le luci e la camera del gioco (--tilt=2 o 3)
static func _campionario(m) -> void:
	var sk := m.skin as W3DSkin
	m.day_t = 0.36
	m.set_weather("")
	m.weather_t = 999.0
	Sorprese.quando = 9999.0
	for giro: Array in [["a", ["cabina", "distributori", "auto0", "semaforo"]], ["b", ["insegna_1", "antenna", "auto_morta", "lampione"]], ["c", ["moto", "camion", "auto1"]]]:
		FuturoMondo.via()
		var io: Vector2 = m.player.position / 16.0
		var n := (giro[1] as Array).size()
		for i in n:
			var tipo: String = giro[1][i]
			var q := io + Vector2((i - (n - 1) * 0.5) * 4.6, -3.2 if i % 2 else -2.0)
			if FuturoMondo.TIPI.has(tipo):
				FuturoMondo._costruisci(sk, "campione%s%d" % [giro[0], i], tipo, q, Vector2(0.35, 1).normalized())
			else:
				var rec := {"nodes": [], "cols": [], "tipo": "pompa", "q": q, "luce": null}
				FuturoMondo._nodo(sk, rec, SorpreseModelli.maglia(tipo), q, 1.15)
				FuturoMondo.vivi["campione%s%d" % [giro[0], i]] = rec
		await _aspetta(m, 2.5)
		await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png("user://sorprese/campionario_%s%s.png" % [giro[0], suffisso])
	FuturoMondo.via()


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
		m.get_viewport().get_texture().get_image().save_png("user://sorprese/%s_%d%s.png" % [id, n, suffisso])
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
			m.get_viewport().get_texture().get_image().save_png("user://sorprese/resta_%s%s.png" % [passo[1], suffisso])


## --sorpresatest --urti --solo=cervi,...: chi si muove negli eventi entra in qualcosa? Fra le case di Vespra e nel bosco, contro gli urti
## veri del mondo (non contro la mappa che usa per girare al largo)
static func _urti(m, solo: PackedStringArray) -> void:
	var sk := m.skin as W3DSkin
	var mancati: Array = []
	var biomi: Array = [0, 2]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--bio="):
			biomi = [int(a.substr(6))]
	for bio: int in biomi:
		m.player.position = m.cell_pos(m.free_near(m.SEEDS[bio] + (Vector2i(60, 34) if bio == 0 else Vector2i(12, 8))))
		m.ensure_area(m.player.position, 3)
		DebugFasi._metti(m, m.player.position)
		var att := 0
		while (att < 90 or not sk.jobs.is_empty()) and att < 900:
			await m.get_tree().process_frame
			att += 1
		var chi := {}      # che cosa occupa il terreno qui attorno
		var occ := 0
		for i in 400:
			var q0: Vector2 = m.player.position / 16.0 + Vector2(i % 20 - 10, i / 20 - 10) * 1.6
			if Ingombri.libero(sk, q0, 0.6):
				continue
			occ += 1
			for ck: Vector2i in sk.chunks:
				for z: Dictionary in sk.chunks[ck].get("pieces", []):
					if (z["p"] as Vector2).distance_to(q0 - sk.world_off) < 1.2:
						chi[z["kind"]] = int(chi.get(z["kind"], 0)) + 1
		print("URTI bioma %d: occupato %d su 400, blocchi %d, %s" % [bio, occ, sk.chunks.size(), chi])
		for id: String in solo:
			if id == "eco":
				await _cammina(m, 6.5)
			Sorprese.quando = 9999.0
			m.day_t = 0.36
			var ok := false
			for giro in 14:      # si cerca attorno, come farebbe il gioco camminando
				if Sorprese.avvia(m, id):
					ok = true
					break
				m.player.position += Vector2.from_angle(giro * 0.5) * 110.0
			if not ok:
				print("URTI %s bioma %d: qui il gioco non lo fa capitare" % [id, bio])
				mancati.append(id)
				if mancati.count(id) == 2:
					errori.append(id + ": mai partito")
				continue
			var s := Sorprese.attuale
			var male := 0
			var tot := 0
			var lento := 0.0
			var lento_t := 0.0
			var codice := 0.0
			Ingombri.peggio = 0
			var t := 0.0
			var visti := 0
			var foto := 0
			var prima := {}      # dov'era ognuno un secondo fa: chi ha fatto meno di meta' strada e' bloccato
			var prima_t := 0.0
			var passi := 0
			var fermi := 0
			var mucchio := 0
			while is_instance_valid(s) and not s.finita and t < 24.0:
				var c0 := Time.get_ticks_usec()
				await m.get_tree().process_frame
				t += minf(m.get_process_delta_time(), 0.1)
				m.player.hp = m.player.max_hp
				m.player.inv = 1.0
				if not is_instance_valid(s) or s.finita:
					break
				if (Time.get_ticks_usec() - c0) / 1000.0 > lento:
					lento = (Time.get_ticks_usec() - c0) / 1000.0
					lento_t = t
				codice = maxf(codice, s.costo / 1000.0)
				var punti: Array = []
				for f: Dictionary in s.figure:
					if not f.has("andata") and float(f["y"]) < 0.5:
						punti.append(f["q"])
				if id == "viandante":
					for z: Dictionary in s.stato["zampe"]:
						if float(z["k"]) >= 1.0:
							punti.append(z["giu"])
				for q: Vector2 in punti:
					tot += 1
					male += 1 if sk._blocked(q - sk.world_off, 0.12) or sk._gcol_hit(q, 0.12) else 0
				visti = maxi(visti, punti.size())
				if id in Sorpresa.IN_MARCIA and (s.rotta == null or s.rotta.pronta) and t - prima_t >= 1.0:
					var ve: float = {"esercito": 1.75, "processione": 1.45, "cervi": 7.5, "fermo": 0.0}[id]
					for f: Dictionary in s.figure:
						if f.has("andata") or not (f["n"] as Node3D).visible:
							continue
						if prima.has(f["id"]):
							passi += 1
							if (f["q"] as Vector2).distance_to(prima[f["id"]]) < ve * (t - prima_t) * 0.5:
								print("  BLOCCO ", id, " ", f["id"], " t ", snappedf(t, 0.1), " spostato ", snappedf((f["q"] as Vector2).distance_to(prima[f["id"]]), 0.1), " avanzato ", snappedf(((f["q"] as Vector2) - prima[f["id"]]).dot(s.dir), 0.1), " a ", ((f["q"] as Vector2) - s.p).dot(s.dir), " rotta ", s.rotta._vale(s.rotta._casella(f["q"]), -1.0) if s.rotta != null else 0.0, " ", f.get("perche", {}))
							fermi += 1 if (f["q"] as Vector2).distance_to(prima[f["id"]]) < ve * (t - prima_t) * 0.5 else 0
							mucchio += 1 if s.figure.filter(func(g): return not g.has("andata") and (g["q"] as Vector2).distance_to(f["q"]) < 0.9).size() > 4 else 0
						prima[f["id"]] = f["q"]
						f["perche"] = {}
					prima_t = t
				if id in ["aereo", "elicottero", "viandante"]:
					var n := s.stato["corpo" if id == "viandante" else "n"] as Node3D
					var pancia := n.position.y + (-1.25 if id == "viandante" else (n as MeshInstance3D).mesh.get_aabb().position.y)
					var qui := Vector2(n.position.x, n.position.z)
					tot += 1
					if t > 1.0 and Ingombri.alto(sk, qui, 1.5) + sk.elev_at(qui.x, qui.y) > pancia:
						male += 1
				var c1 := Time.get_ticks_usec()
				if (foto == 0 and t > 7.0) or (foto == 1 and t > 12.5):
					foto += 1
					m.get_viewport().get_texture().get_image().save_png("user://sorprese/urti_%s_%d_%d.png" % [id, bio, foto])
			print("URTI %s bioma %d: in scena %d, controlli %d, dentro qualcosa %d, fotogramma peggiore %.0f ms (a %.1f s), codice peggiore %.0f ms, blocco peggiore %.0f ms, svaniti %d" % [id, bio, visti, tot, male, lento, lento_t, codice, Ingombri.peggio / 1000.0, s.figure.filter(func(f): return f.has("andata")).size() if is_instance_valid(s) else -1])
			if passi > 0:
				print("URTI %s bioma %d: passi %d, bloccati %.1f%%, ammucchiati %.1f%%" % [id, bio, passi, 100.0 * fermi / passi, 100.0 * mucchio / passi])
			if male > tot * 0.002:
				errori.append("%s bioma %d: %d su %d" % [id, bio, male, tot])
			if is_instance_valid(s):
				s.chiudi()
			Sorprese._poi.clear()
			await _aspetta(m, 0.3)
