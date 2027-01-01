class_name ForgeColpoTest
extends RefCounted
## Prova (--colpotest): le Forge del colpo nel gioco vero. Entra dal portale delle Forge profonde durante la tappa del
## Colosso, passa la lava col rampino, finisce nella lava e torna indietro, scende le scale, prova magli e nastri, apre la
## saracinesca, ruba il carburante e scappa dalla colata. Scatti in user://colpo_*.png. Non salva la partita.
## --colpo: entra soltanto e lascia giocare.

const DOVE := [Vector2i(2, 2), Vector2i(28, 2), Vector2i(54, 2)]


static func run(m) -> void:
	var gioca: bool = OS.get_cmdline_user_args().has("--colpo")
	m.auto_doors = false
	m.testing = true
	for i in 20:
		await m.get_tree().process_frame
	m.build_area("world")
	m.state = "play"
	_alla_tappa(m)
	var errors: Array = []
	_check(errors, ForgeColpo.deve_esserci(m), "alla tappa del Colosso il portale delle Forge porta al colpo")
	m.returns[ForgeColpo.AREA] = m.ENTR["d3"]
	m._do_change(ForgeColpo.AREA)
	await _wait(m, 40)
	var f: ForgeColpo = ForgeColpo.istanza
	_check(errors, f != null, "nelle Forge c'e' il colpo")
	if f == null or gioca:
		_fine(m, errors, gioca)
		return
	f.ciechi = true      # le ronde si provano a parte, sotto
	var d := ForgeColpo.carica()
	if OS.get_cmdline_user_args().has("--colpofoto"):      # prova veloce: solo prima persona sul tubo e qualche piano dall'alto
		await _foto(m, f, d)
		m.get_tree().quit(0)
		return
	print("COLPO lava ", (d["lava"] as Dictionary).size(), " presse ", (d["presse"] as Array).size(), " nastri ", (d["nastri"] as Array).size(),
		" punti ", (d["punti"] as Array).size(), " tubo ", (d["tubo"] as Array).size(), " Kilgore ", m.player.position / 16.0)
	_check(errors, not m.solid(Vector2i((m.player.position / 16.0).floor())), "si entra su un pavimento")
	await _shot(m, "1_ingresso")
	# il rampino sul primo canale: dal bordo sud al gancio a nord
	_metti(m, 0, Vector2(11.5, 27.6))
	await _wait(m, 10)
	_check(errors, ForgeColpo.azione(m) == "LANCIA IL RAMPINO", "sul bordo della lava si lancia il rampino (" + ForgeColpo.azione(m) + ")")
	f._azione()
	await _wait(m, 14)
	await _shot(m, "2_rampino")
	await _wait(m, 40)
	var c := _cella(m, 0)
	print("COLPO dopo il rampino ", c)
	_check(errors, c.y < 23 and not (d["lava"] as Dictionary).has(c + DOVE[0]), "il rampino porta oltre la lava")
	# nella lava: il tempo torna indietro da solo
	_metti(m, 0, Vector2(11.5, 21.6))
	await _wait(m, 30)
	_metti(m, 0, Vector2(11.5, 24.5))
	await _wait(m, 3)
	_check(errors, f.indietro or not (d["lava"] as Dictionary).has(_cella(m, 0) + DOVE[0]), "nella lava il tempo torna indietro")
	await _wait(m, 60)
	c = _cella(m, 0)
	_check(errors, not f.indietro and not (d["lava"] as Dictionary).has(c + DOVE[0]), "riavvolto fuori dalla lava (%s)" % c)
	# una ronda: davanti alla lanterna il tempo torna indietro
	_check(errors, f.ronde.size() == 6, "sei ronde con la lanterna (%d)" % f.ronde.size())
	if not f.ronde.is_empty():
		f.ciechi = false
		f.perche = ""
		var g: Dictionary = f.ronde[0]
		var ge: Enemy = g["e"]
		var t0 := 0
		while t0 < 240 and f.perche != "TI HANNO VISTO":
			f.piano = 0
			f.indietro = false
			m.player.position = ge.position + Vector2.from_angle(float(g["face"])) * 40.0
			await m.get_tree().process_frame
			t0 += 1
		await _shot(m, "2b_ronda")
		_check(errors, f.perche == "TI HANNO VISTO", "davanti alla lanterna la ronda ti vede (%s)" % f.perche)
		await _wait(m, 60)
		f.ciechi = true
	# la scala in fondo al primo piano porta al secondo
	_metti(m, 0, Vector2(13.5, 2.5))
	await _wait(m, 30)
	_metti(m, 0, Vector2(16.5, 2.5))
	await _wait(m, 20)
	_check(errors, f.piano == 1, "la scala porta al piano delle presse (piano %d)" % f.piano)
	await _shot(m, "3_presse_arrivo")
	# sotto un maglio che batte
	var pr: Rect2i = (d["presse"] as Array)[0]
	m.player.position = (Vector2(pr.position) + Vector2(pr.size) * 0.5) * 16.0
	f.perche = ""      # con la scia corta il riavvolgimento finisce in due fotogrammi: si guarda il motivo
	f.clock = ForgeColpo.BATTUTA * 0.6      # il maglio e' appena battuto (maglio(0) = 1): non si dipende dai tempi del computer
	await m.get_tree().process_frame
	m.player.position = (Vector2(pr.position) + Vector2(pr.size) * 0.5) * 16.0
	await _wait(m, 2)
	_check(errors, f.indietro or f.perche == "IL MAGLIO", "sotto il maglio parte il riavvolgimento (%s)" % f.perche)
	await _wait(m, 60)
	# i nastri spingono
	_metti(m, 1, Vector2(10.5, 12.5))
	var da: float = m.player.position.x
	await _wait(m, 30)
	_check(errors, m.player.position.x > da + 8.0 or f.indietro, "il nastro spinge verso est")
	await _wait(m, 60)
	await _shot_a(m, 1, Vector2(10.5, 14.5), "4_nastri")
	# la saracinesca e' chiusa finche' non si fermano i manometri
	var sar: Vector2i = (d["saracinesca"] as Dictionary).keys()[0]
	_check(errors, m.solid(sar), "la saracinesca chiusa e' un muro")
	_metti(m, 1, Vector2(4.5, 6.2))
	await _wait(m, 10)
	_check(errors, ForgeColpo.azione(m) == "FERMA I MANOMETRI", "davanti ai manometri (" + ForgeColpo.azione(m) + ")")
	f._azione()
	await _wait(m, 20)
	_check(errors, f.modo == "manometri" and (m.skin as W3DSkin).fpv, "davanti al quadro si passa in prima persona")
	await _shot(m, "5a_manometri")
	f.ferma_ago()      # a caso: se l'ago non e' sulla tacca si ricomincia
	if f.aghi == 0:
		await _wait(m, 10)
		await _shot(m, "5a_sbuffo")      # la pressione e' scappata: vapore dai giunti
	var giri := 0
	while f.aghi < 3 and not f.saracinesca and giri < 1200:
		if absf(f.ago(f.aghi)) < 0.12:
			f.ferma_ago()
			if f.aghi == 1:
				await _wait(m, 2)
				await _shot(m, "5b_un_ago")
		await m.get_tree().process_frame
		giri += 1
	await _wait(m, 40)
	await _shot(m, "5c_saracinesca_sale")      # ancora davanti al quadro: tre spie accese, a destra la saracinesca che sale
	await _wait(m, 110)
	_check(errors, not (m.skin as W3DSkin).fpv and f.modo == "", "fermati gli aghi si torna dall'alto")
	_check(errors, not m.solid(sar), "fermati i manometri la saracinesca si apre")
	await _shot_a(m, 1, Vector2(7.5, 6.5), "5_saracinesca")
	# il deposito in fondo al terzo piano
	_metti(m, 1, Vector2(9.5, 2.5))
	await _wait(m, 20)
	_metti(m, 1, Vector2(7.5, 2.5))
	await _wait(m, 20)
	_check(errors, f.piano == 2, "la scala porta al deposito (piano %d)" % f.piano)
	await _shot(m, "6_deposito_arrivo")
	await _shot_a(m, 2, Vector2(10.5, 8.5), "7_tubo")      # dall'alto: il fumo nasconde i tubi, solo un cerchio libero attorno a Kilgore
	# il tubo si segue in prima persona
	_metti(m, 2, Vector2(7.5, 22.3))
	await _wait(m, 15)
	_check(errors, ForgeColpo.azione(m) == "SEGUI IL TUBO", "all'inizio del tubo (" + ForgeColpo.azione(m) + ")")
	f._azione()
	await _wait(m, 20)
	_check(errors, f.modo == "tubo" and (m.skin as W3DSkin).fpv, "il tubo si segue in prima persona")
	await _shot(m, "7a_tubo_inizio")
	var via: Array = d["tubo"]
	for k in via.size():
		m.player.position = (via[k] as Vector2) * 16.0
		(m.skin as W3DSkin).fpv_yaw = 0.0 if k % 2 == 1 else (-PI * 0.5 if k % 4 == 0 else PI * 0.5)
		await _wait(m, 8)
		if k == 3:
			await _shot(m, "7b_tubo_curva")
	await _wait(m, 10)
	_check(errors, f.tubo_fatto and f.modo == "" and not (m.skin as W3DSkin).fpv, "in fondo al tubo si torna dall'alto")
	await _shot(m, "7c_tubo_fine")
	_metti(m, 2, Vector2(10.5, 3.6))
	await _wait(m, 10)
	_check(errors, ForgeColpo.azione(m) == "RUBA IL CARBURANTE", "davanti al deposito (" + ForgeColpo.azione(m) + ")")
	f._azione()
	await _wait(m, 10)
	_check(errors, f.fase == "fuga", "rubato il carburante comincia la fuga")
	var crollo: Vector2i = (d["crollo"] as Dictionary).keys()[0]
	_check(errors, m.solid(crollo), "nella fuga il corridoio delle presse e' crollato")
	_metti(m, 2, Vector2(10.5, 9.5))
	await _wait(m, 70)
	await _shot(m, "8_colata")
	_check(errors, f.colata > -3.0, "la colata sale (%.1f)" % f.colata)
	# dal deposito non si torna giu': le scale portano solo in su
	_metti(m, 2, Vector2(7.5, 20.5))
	await _wait(m, 20)
	_metti(m, 2, Vector2(7.5, 23.5))
	await _wait(m, 20)
	_check(errors, f.piano == 1, "nella fuga la scala riporta su (piano %d)" % f.piano)
	# all'uscita del primo piano aspetta l'Esattore (lo scontro intero: --esattore)
	_metti(m, 0, Vector2(11.5, 32.5))
	f.piano = 0
	f.colata = -3.0
	await _wait(m, 5)
	_metti(m, 0, Vector2(11.5, 33.5))
	await _wait(m, 10)
	_check(errors, f.fase == "esattore" and is_instance_valid(f.esattore), "all'uscita arriva l'Esattore (%s)" % f.fase)
	await _wait(m, 90)
	await _shot(m, "9a_esattore")
	_check(errors, ForgeColpo.chiusa(m) and not f.onda.visible and f.ronde.is_empty(), "l'uscita e' chiusa, la colata ferma e le ronde via")
	var vita: float = m.player.max_hp
	var primo = f.esattore
	m.player.max_hp *= 0.5      # come chi ha pagato con la vita
	m.player.inv = 0.0
	m.player.hp = 0.0
	m.game_over(false)
	await _wait(m, 6)
	_check(errors, f.fase == "esattore" and is_instance_valid(f.esattore) and f.esattore != primo and m.state == "play", "chi cade ricomincia lo scontro")
	_check(errors, is_equal_approx(m.player.max_hp, vita) and is_equal_approx(m.player.hp, vita) and m.has_meta("esattore") and m.enemies.size() == 1, "con la vita intera e un Esattore solo (%d)" % m.enemies.size())
	f.esattore.picco = 4      # senza piu' pezzi: il prossimo colpo lo chiude
	f.esattore._veste(1)
	f.esattore.abbattuto()
	for k in 200:
		if f.fase == "fine":
			break
		await _wait(m, 2)
	_check(errors, (m.persist["bosses"] as Dictionary).has("boss_forge") and not Tempo.ovunque, "l'Esattore e' battuto e registrato, il potere torna com'era")
	for k in 200:
		if m.area == "world":
			break
		await _wait(m, 5)
	_check(errors, m.area == "world", "poi si torna al mondo (%s)" % m.area)
	_check(errors, not ForgeColpo.deve_esserci(m), "la tappa delle Forge e' chiusa")
	_fine(m, errors, false)


static func _alla_tappa(m) -> void:
	m.persist["bosses"] = {"boss_jailer": true}
	m.persist["journey"] = m.JOURNEY_N
	m.persist["journey_v"] = Missions.VERSION
	var lista: Array = Campaign.list()
	for i in lista.size():
		if str(lista[i].get("id", "")) == "a3_colosso":
			m.persist[Campaign.STEP] = i
	(m.persist["bosses"] as Dictionary).erase("boss_forge")
	m.persist.erase(ForgeColpo.KEY)


static func _metti(m, piano: int, at: Vector2) -> void:
	var f: ForgeColpo = ForgeColpo.istanza
	if f != null:
		f.piano = piano
		f.indietro = false
		f.volo = 0.0
		f.scia.clear()
	m.player.position = (Vector2(DOVE[piano]) + at) * 16.0
	m.player.cam.reset_smoothing()


static func _cella(m, piano: int) -> Vector2i:
	return Vector2i((m.player.position / 16.0).floor()) - DOVE[piano]


static func _shot_a(m, piano: int, at: Vector2, nome: String) -> void:
	_metti(m, piano, at)
	await _wait(m, 30)
	await _shot(m, nome)


static func _wait(m, n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


static func _shot(m, nome: String) -> void:
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://colpo_%s.png" % nome)


static func _check(errors: Array, ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		errors.append(what)


static func _fine(m, errors: Array, gioca: bool) -> void:
	if gioca:
		return
	print("COLPO ESITO=", "OK" if errors.is_empty() else "FAIL %d" % errors.size())
	m.get_tree().quit(0 if errors.is_empty() else 1)


static func _foto(m, f: ForgeColpo, d: Dictionary) -> void:
	for p: Array in [[0, Vector2(11.5, 27.6), "f0"], [1, Vector2(10.5, 8.5), "f1"], [2, Vector2(10.5, 8.5), "f2"]]:
		_metti(m, p[0], p[1])
		await _wait(m, 40)
		await _shot(m, p[2])
	_metti(m, 2, Vector2(7.5, 22.3))
	await _wait(m, 15)
	f._azione()
	await _wait(m, 20)
	var via: Array = d["tubo"]
	for k in via.size():
		m.player.position = (via[k] as Vector2) * 16.0
		(m.skin as W3DSkin).fpv_yaw = 0.0 if k % 2 == 1 else (-PI * 0.5 if k % 4 == 0 else PI * 0.5)
		(m.skin as W3DSkin).fpv_pitch = -0.1
		await _wait(m, 8)
		await _shot(m, "ft%d" % k)
