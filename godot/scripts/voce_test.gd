class_name VoceTest
extends RefCounted
## Prova del prototipo «La voce eri tu». --voce: ci si entra subito e si gioca. --vocetest: gioca da sola tutti e due i giri
## coi tasti veri, controlla che l'altro Kilgore rifaccia le stesse mosse e salva gli scatti in user://voce/.
## --pigro: nel secondo giro arriva tardi dappertutto (il tempo registrato deve aspettarlo).

const Tuto := preload("res://scripts/tutorial.gd")
static var errori: Array = []
static var m
static var prove: Array = []


## --voce e --vocetest partono come una partita nuova vera
static func attiva() -> bool:
	var a := OS.get_cmdline_user_args()
	return a.has("--voce") or a.has("--vocetest")


const DOVE := "user://voce"


static func _pigro() -> String:
	return "_pigro" if OS.get_cmdline_user_args().has("--pigro") else ""


static func _ok(v: bool, cosa: String) -> void:
	print("  ", "ok     " if v else "ERRORE ", cosa)
	if not v:
		errori.append(cosa)


static func _scatto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(DOVE + _pigro())
	m.get_viewport().get_texture().get_image().save_png(DOVE + _pigro() + "/%s.png" % nome)


static func _molla() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down", "attack", "interact"]:
		Input.action_release(a)


## cammina verso un punto coi tasti; true se ci arriva
static func _vai(p: Vector2, max_s := 8.0, vicino := 8.0) -> bool:
	var fine := Time.get_ticks_msec() + int(max_s * 1000.0)
	while Time.get_ticks_msec() < fine:
		var d: Vector2 = p * 16.0 - m.player.position
		if d.length() < vicino:
			_molla()
			return true
		for a: Array in [["move_right", d.x], ["move_left", -d.x], ["move_down", d.y], ["move_up", -d.y]]:
			if float(a[1]) > 4.0:
				Input.action_press(a[0])
			else:
				Input.action_release(a[0])
		await m.get_tree().process_frame
	_molla()
	return false


static func _finche(f: Callable, max_s: float) -> bool:
	var fine := Time.get_ticks_msec() + int(max_s * 1000.0)
	while Time.get_ticks_msec() < fine:
		if f.call():
			return true
		await m.get_tree().process_frame
	return false


static func _premi(a: String) -> void:
	await m.get_tree().process_frame      # dopo uno scatto siamo a disegno finito: il tasto va premuto all inizio del fotogramma
	Input.action_press(a)
	await m.get_tree().process_frame
	await m.get_tree().process_frame
	Input.action_release(a)
	await m.get_tree().process_frame


static func _s(x: float) -> void:
	await m.get_tree().create_timer(x).timeout


static func run(mm) -> void:
	m = mm
	if OS.get_cmdline_user_args().has("--nuova"):      # la grafica nuova
		m.settings["materia"] = 1
	for i in 10:
		await m.get_tree().process_frame
	if not OS.get_cmdline_user_args().has("--vocetest"):
		return
	if OS.get_cmdline_user_args().has("--davvero"):
		await _davvero()
		return
	var pigro := OS.get_cmdline_user_args().has("--pigro")
	await _finche(func() -> bool: return Voce.viva(), 5.0)
	var v: Voce = Voce.istanza
	_ok(m.area == Voce.AREA and m.state == "play" and str(m.last_fire["area"]) == Voce.AREA, "la partita nuova comincia qui, senza schermate")
	for s in [2.6, 4.2, 5.6, 7.6, 8.8]:
		await _finche(func() -> bool: return v.ft >= s or v.fase != Voce.RISVEGLIO, 12.0)
		await _scatto("1_risveglio_%d" % int(s * 10.0))
	_ok(await _finche(func() -> bool: return v.fase == Voce.PRIMO, 12.0), "dopo il risveglio si gioca")
	if OS.get_cmdline_user_args().has("--soloinizio"):      # solo gli scatti del risveglio
		print("VOCE INIZIO")
		m.get_tree().quit()
		return
	# primo giro: un po' a zonzo, qualche colpo a vuoto, poi alla porta
	m.player.face = Vector2.RIGHT
	await _vai(Vector2(14.0, 16.8))
	await _premi("attack")
	await _vai(Vector2(13.0, 14.6))
	await _s(0.8)
	await _vai(Vector2(16.0, 15.5))
	await _scatto("2_primo_cella")
	_ok(await _finche(func() -> bool: return v.t > v.t_porta + 0.9, 20.0), "la cella si apre da sola")
	_ok(await _vai(Vector2(20.5, 15.5)), "si esce dalla cella")
	_ok(await _finche(func() -> bool: return v.t_guardia < INF, 4.0), "la guardia si sveglia")
	await _premi("attack")
	_ok(await _finche(func() -> bool: return v.guardia.tel > 0.0 and v.guardia.tel < 0.3, 16.0), "la guardia alza l'arma")
	await _scatto("3_primo_guardia")
	await _finche(func() -> bool: return v.t > v.t_cade + 0.15, 4.0)
	await _scatto("3_primo_guardia_cade")
	await _finche(func() -> bool: return v.t > v.t_cade + 2.0, 4.0)
	_ok(await _vai(Vector2(29.8, 15.5)), "si attraversa la sala")
	_ok(await _vai(Vector2(35.0, 15.5)), "si entra dal Carceriere")
	_ok(await _finche(func() -> bool: return v.j_detto and v.j_t > 1.0, 12.0), "«Siete in due»")
	await _scatto("4_siete_in_due")
	for giro in 4:
		await _premi("attack")
		await _vai(Vector2(36.0 + giro, 14.0 + (giro % 2) * 3.0), 1.2)
	_ok(await _finche(func() -> bool: return v.fase != Voce.PRIMO, 25.0), "il Carceriere uccide comunque")
	await _scatto("5_morte")
	print("VOCE tempi: porta=%.1f guardia=%.1f cade=%.1f sala=%.1f morte=%.1f fotogrammi=%d" % [v.t_porta, v.t_guardia, v.t_cade, v.t_sala, v.t_fine, v.nastro.size()])
	await _finche(func() -> bool: return v.fase == Voce.RITORNO and v.ft > v._durata_ritorno() * 0.45, 5.0)
	await _scatto("6_ritorno")
	await _finche(func() -> bool: return v.fase == Voce.PASSAGGIO and v.ft > 2.4, 9.0)
	await _scatto("7_passaggio_a")
	await _finche(func() -> bool: return v.ft > 5.4, 9.0)
	await _scatto("7_passaggio_b")
	_ok(await _finche(func() -> bool: return v.fase == Voce.SECONDO, 12.0), "secondo giro")
	_ok(m.player.hp == m.player.max_hp and v.guardia.visible and not v.corpo.visible, "tutto e' tornato com'era")
	await _s(3.0 if pigro else 0.6)
	_ok(not v.corre and Voce.azione(m) == "SUSSURRA IL TUO NOME", "serve il sussurro (%s)" % Voce.azione(m))
	await _scatto("8_secondo_sussurro")
	await _premi("interact")
	_ok(await _finche(func() -> bool: return v.corre, 5.0), "l'altro si sveglia")
	_controlla_nastro(v)
	await _s(2.0)
	await _scatto("9_ti_rivedi")
	if pigro:
		_ok(await _finche(func() -> bool: return v.trattenuto > 2.0, 25.0), "senza leva l'altro aspetta alla porta")
		_ok(v.t < v.t_porta, "la porta resta chiusa")
	_ok(await _vai(Vector2(17.6, 21.0)), "si arriva alla leva")
	_ok(Voce.azione(m) == "TIRA LA LEVA", "la leva si puo' tirare")
	await _premi("interact")
	_ok(await _finche(func() -> bool: return v.t > v.t_porta + 0.3, 25.0), "la leva apre la cella dell'altro")
	await _scatto("10_leva")
	var gx: float = float(v.nastro[-1]["g"][0].x) / 16.0
	await _vai(Vector2(gx, 21.6))
	_ok(await _finche(func() -> bool: return v.t > v.t_cade - 0.5, 20.0), "la guardia alza l'arma sull'altro")
	if pigro:
		_ok(await _finche(func() -> bool: return v.trattenuto > 2.0, 6.0), "il colpo resta sospeso")
	await _scatto("11_guardia_dalle_sbarre")
	for i in 14:
		if v.colpita:
			break
		m.player.face = (v.guardia.position - m.player.position).normalized()
		await _premi("attack")
		await _s(0.35)
	_ok(v.colpita, "il colpo vero passa fra le sbarre")
	_ok(await _finche(func() -> bool: return v.corpo.visible, 6.0), "la guardia cade")
	await _vai(Vector2(33.5, 21.6), 14.0)
	_ok(await _finche(func() -> bool: return v.t > v.t_due + 0.7, 20.0), "di nuovo «siete in due»")
	var g: Vector2 = v.carceriere.get_meta("guarda")
	_ok(g.dot((m.player.position - v.carceriere.position).normalized()) > 0.99, "e guarda chi gioca")
	await _scatto("12_carceriere_dalle_sbarre")
	await _vai(Vector2(clampf(v.eco.position.x, 34.0, 44.0), 22.0), 9.0)
	_ok(await _finche(func() -> bool: return v.fase == Voce.SCONTRO, 40.0), "l'altro sparisce")
	await _s(0.25)
	await _scatto("13_sparisce")
	_ok(v.sbarre.any(func(s: Dictionary) -> bool: return s["rotta"] >= 0.0), "le sbarre sono sfondate")
	_ok(await _finche(func() -> bool: return v.carceriere.is_processing() and v.carceriere.awake and v.carceriere.is_boss, 6.0), "il Carceriere vero si sveglia")
	await _s(1.5)
	await _scatto("14_scontro")
	# si cade e si riparte dal varco
	m.player.inv = 0.0
	m.player.hurt(99999.0, Vector2.UP)
	_ok(m.state == "dying", "nello scontro vero si puo' cadere")
	_ok(await _finche(func() -> bool: return m.state == "play" and m.area == Voce.AREA, 6.0), "si riparte dal varco")
	await _s(3.6)
	v.carceriere.hurt(999999.0, Vector2.UP, 0.0)
	await _finche(func() -> bool: return v.fase == Voce.FINE and v.ft > 4.4, 9.0)
	await _scatto("15_saluto")
	_ok(await _finche(func() -> bool: return m.area == "world" and m.state == "play", 60.0), "si esce nel mondo e la storia prosegue")
	_ok(not Voce.viva() and m.hud.visible and m.persist["bosses"].has("boss_jailer"), "nessun resto del prototipo")
	print("VOCE ESITO=", "OK" if errori.is_empty() else "FALLITO ", errori)
	m.get_tree().quit(0 if errori.is_empty() else 1)


## la partita nuova vera (col caricamento, senza le scorciatoie delle prove) e due partite lasciate nelle Celle
static func _davvero() -> void:
	m.testing = false
	m.debug_prova = true      # niente salvataggi
	m.start_game({})
	_ok(await _finche(func() -> bool: return Voce.viva() and m.state == "play", 20.0), "nuova partita: ci si sveglia nella cella")
	_ok(m.msg_t <= 0.0, "nessuna scritta sopra il risveglio")
	await _finche(func() -> bool: return Voce.istanza.ft > 4.0, 8.0)
	await _scatto("0_partita_nuova")
	for f: String in ["evento_eco"]:
		_ok(Voce.istanza.testo.text == "KILGORE...", "la voce lo chiama")
	await _finche(func() -> bool: return Voce.istanza.fase == Voce.PRIMO, 12.0)
	await _s(2.5)
	_ok(Tuto.cur == "move", "si insegna a muoversi (%s)" % Tuto.cur)
	for vinto: bool in [false, true]:
		m.state = "title"
		var ld := {"seed": m.world_seed, "persist": {"bosses": {"boss_jailer": true} if vinto else {}}, "cls": m.player.cls, "player": {"lv": 1, "souls": 0, "kills": 0, "rk": {}},
			"last_fire": {"area": Voce.AREA, "cell": [13, 15]}}
		m.start_game(ld)
		if vinto:
			_ok(await _finche(func() -> bool: return m.area == "world" and m.state == "play", 60.0), "vinta e lasciata: si riapre fuori dalle Celle")
			_ok(m.player.position.distance_to(m.cell_pos(m.ENTR["d0"])) < 120.0, "davanti all'uscita")
		else:
			_ok(await _finche(func() -> bool: return Voce.viva() and m.state == "play", 30.0), "lasciata a meta': si ricomincia dal risveglio")
	print("VOCE ESITO=", "OK" if errori.is_empty() else "FALLITO ", errori)
	m.get_tree().quit(0 if errori.is_empty() else 1)


## l'altro Kilgore deve stare dove stava il giocatore: si confronta la figura con la posizione registrata
static func _controlla_nastro(v: Voce) -> void:
	var peggio := 0.0
	var mosse := {}
	for f: Dictionary in v.nastro:
		var x: Vector3 = (f["x"] as Transform3D).origin
		peggio = maxf(peggio, (Vector2(x.x, x.z) * 16.0).distance_to(f["p"]))
		mosse[f["an"]] = true
	_ok(peggio < 12.0, "la figura registrata segue il giocatore (scarto %.1f px)" % peggio)
	_ok(mosse.size() >= 3, "registrate mosse diverse: %s" % str(mosse.keys()))
