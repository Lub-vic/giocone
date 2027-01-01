extends RefCounted
## Prove della proposta per il Debito. --esattorefila: le cinque taglie accanto a Kilgore (scatti user://fila_*.png).
## --esattore: inseguimento intero nelle Forge con un Kilgore guidato, scatti user://esat_*.png a ogni momento importante;
## con --write-movie si registra lo stesso giro. Non salva la partita.

static var _n := 0
static var _log := ""


static func foto(m, nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://%s.png" % nome)


static func run(m) -> void:
	for i in 30:
		await m.get_tree().process_frame
	m.testing = true
	m.debug_prova = true
	await DebugFasi.avvia(m, "a3_colosso:p0")
	var f: ForgeColpo = ForgeColpo.istanza
	m.player.max_hp = 400.0
	m.player.hp = 400.0
	if OS.get_cmdline_user_args().has("--esattorefila"):
		await _fila(m, f)
	else:
		await _giro(m, f)
	m.get_tree().quit()


static func _fila(m, f) -> void:
	var x = load("res://scripts/esattore.gd").comincia(f)
	x.set_process(false)
	m.enemies.erase(x.e)
	x.e.queue_free()
	var c: Vector2 = m.cell_pos(Vector2i(6, 19))
	m.player.position = c
	m.player.cam.reset_smoothing()
	var px := 22.0
	for i in range(1, 6):
		var s: float = x.SCALE[i]
		px += s * 11.0
		var e: Enemy = m.spawn_enemy("zombie", c + Vector2(px, -4.0 * s), 1.0, false, Color.WHITE)
		px += s * 11.0
		e.set_meta("figura", "esattore_%d" % i)
		e.scl = s
		e.trait_ = ""
		e.awake = false
		e.set_meta("ronda", true)
	m.player.position = c
	m.skin.colosso_fuoco = c + Vector2(90, 0)
	m.skin.colosso_tilt = 2
	for i in 150:
		m.player.position = c + Vector2(60 if i > 30 else 0, 26)
		await m.get_tree().process_frame
	await foto(m, "fila_0")


## Kilgore va verso un punto seguendo la stessa griglia dell'esattore
static func _va(m, x, f, a: Vector2, fin: Callable, vel := 84.0, secondi := 8.0) -> void:
	var pl: Player = m.player
	var t := 0.0
	while t < secondi and is_instance_valid(x) and not fin.call():
		var via: PackedVector2Array = x.griglia.get_point_path(x._cella(pl.position), x._cella(a), true)
		var dt: float = m.get_process_delta_time()
		var q := a
		for p: Vector2 in via:
			if pl.position.distance_to(p) > 9.0:
				q = p
				break
		pl.face = (q - pl.position).normalized()
		if f.volo > 0.0 or f.indietro:
			await m.get_tree().process_frame
			continue
		if f._azione_testo() == "LANCIA IL RAMPINO":
			f._azione()
			continue
		pl.position = pl.position.move_toward(q, vel * dt)
		t += dt
		if pl.position.distance_to(a) < 10.0:
			return
		await m.get_tree().process_frame


## gli va addosso e lo batte finche' non cade. Bravo: aspetta che si scopra, schiva onde, lapidi e carica. Ingenuo: colpisce e basta
static var presi := 0
static var _hp := -1.0
static func _lotta(m, x, secondi := 30.0, bravo := true) -> bool:
	var pl: Player = m.player
	var t := 0.0
	var ca := 0.0
	while t < secondi and is_instance_valid(x) and not x.stato in ["crolla", "via"] and pl.hp > 0.0 and m.state == "play":
		var dt: float = m.get_process_delta_time()
		t += dt
		ca -= dt
		var v: Vector2 = x.e.position - pl.position
		var l := v.orthogonal().normalized()
		pl.face = v.normalized()
		if bravo:
			for q: Dictionary in x.anelli:
				if absf(pl.position.distance_to(q["c"]) - q["r"]) < 12.0:
					pl.inv = maxf(pl.inv, 0.2)      # schivata
			var via := Vector2.ZERO
			for q: Dictionary in x.sassi:
				if pl.position.distance_to(q["p"]) < 26.0:
					via = (pl.position - (q["p"] as Vector2)).normalized() if pl.position.distance_to(q["p"]) > 1.0 else l
			if x.stato == "batte" and x.t < x._giu():
				via = -v.normalized() * 0.6 + l
			if x.stato == "carica":
				via = (x.verso as Vector2).orthogonal()
			if via != Vector2.ZERO:
				m.move_body(pl, via.normalized() * 118.0 * dt, 5.0)
				await m.get_tree().process_frame
				continue
		if v.length() > 24.0 + 11.0 * x.e.scl:
			m.move_body(pl, v.normalized() * 88.0 * dt, 5.0)
		elif ca <= 0.0 and (not bravo or x.scoperto()):
			ca = 0.36
			pl.st = 100.0
			pl.attack()
		pl.position.y = clampf(pl.position.y, 14.6 * 16.0, 24.2 * 16.0) if pl.position.y < 25.0 * 16.0 else pl.position.y      # non nella lava
		await m.get_tree().process_frame
	return is_instance_valid(x) and x.stato in ["crolla", "via"]


## gli sta accanto e firma
static func _paga(m, x) -> bool:
	var pl: Player = m.player
	var t := 0.0
	var n: int = x.taglia
	while t < 3.4 and is_instance_valid(x) and x.stato == "crolla":
		t += m.get_process_delta_time()
		var v: Vector2 = x.e.position - pl.position
		if v.length() > 18.0 + 12.0 * x.e.scl:
			m.move_body(pl, v.normalized() * 95.0 * m.get_process_delta_time(), 5.0)
		for q: Dictionary in x.anelli:
			if absf(pl.position.distance_to(q["c"]) - q["r"]) < 12.0:
				pl.inv = maxf(pl.inv, 0.2)
		if x.testo() != "":
			x.paga()
		await m.get_tree().process_frame
	return is_instance_valid(x) and x.taglia < n


static func _aspetta(m, s: float) -> void:
	var t := 0.0
	while t < s:
		t += m.get_process_delta_time()
		await m.get_tree().process_frame


static func _segna(m, x, cosa: String) -> void:
	_n += 1
	print("ESATTORE %02d %s taglia %d stato %s scala %.2f conto %.1f dist %.0f vita %.0f/%.0f" % [_n, cosa, x.taglia, x.stato, x.e.scl, x.conto, x.e.position.distance_to(m.player.position), m.player.hp, m.player.max_hp])
	await foto(m, "esat_%02d_%s" % [_n, cosa])


static func _giro(m, f) -> void:
	var pl: Player = m.player
	var ingenuo := OS.get_cmdline_user_args().has("--ingenuo")
	pl.max_hp = float(OS.get_environment("VITA")) if OS.get_environment("VITA") != "" else 150.0
	pl.hp = pl.max_hp
	pl.position = m.cell_pos(m.free_near(Vector2i((pl.position / 16.0).floor()) + Vector2i(0, -5)))      # lontano dal muro a sud
	pl.cam.reset_smoothing()
	var x = load("res://scripts/esattore.gd").comincia(f)
	print("ESATTORE tempo in mano: ", Tempo.viva(), " colpo ", pl.dmg())
	if OS.get_cmdline_user_args().has("--onde"):      # solo la campana, da vicino
		await _aspetta(m, 0.5)
		x._veste(3)
		await _aspetta(m, 0.8)
		x.stato = "stordito"
		x._stordisci(99.0)
		pl.position = x.e.position + Vector2(-44, 30)
		await _aspetta(m, 1.2)
		x._mossa("attacco_campana")
		await _aspetta(m, 0.75)
		x._rintocco()
		for i in 6:
			pl.inv = 1.0
			await _aspetta(m, 0.2)
			await foto(m, "onda_%d" % i)
		return
	await _aspetta(m, 1.0)
	print("ESATTORE potere del tempo: ", Tempo._attiva(m))
	await _segna(m, x, "arriva")
	var t0 := Time.get_ticks_msec()
	var viste := {}
	for giro in 14:
		if not is_instance_valid(x) or pl.hp <= 0.0 or m.state != "play":
			break
		var giu: bool = await _lotta(m, x, 30.0, not ingenuo)
		if not giu:
			print("ESATTORE non e' caduto: stato ", x.stato if is_instance_valid(x) else "-", " vita ", pl.hp, " gioco ", m.state)
			if pl.hp <= 0.0 or m.state != "play":
				break
			continue
		await _aspetta(m, 0.5)
		if x.stato == "via":
			await _segna(m, x, "finito")
			break
		await _segna(m, x, "scrive")
		if x.picco >= x.INTERO and (x.picco >= 5 or ingenuo or OS.get_cmdline_user_args().has("--breve")):
			var ok: bool = await _paga(m, x)
			await _aspetta(m, 0.35)
			await _segna(m, x, "pagato" if ok else "non_pagato")
		else:
			await _aspetta(m, 3.1)
			await _segna(m, x, "si_attacca")
			await _aspetta(m, 0.8)
			if is_instance_valid(x):
				await _segna(m, x, "cresciuto")
		viste[x.taglia] = true
	await _aspetta(m, 2.2)
	await foto(m, "esat_99_fine")
	print("ESATTORE ", "INGENUO" if ingenuo else "BRAVO", " durata ", (Time.get_ticks_msec() - t0) / 1000, " s, vita ", pl.hp, "/", pl.max_hp, " gioco ", m.state)
	print("ESATTORE ESITO=", "VINTO" if f.esattore == null else "NON VINTO")
