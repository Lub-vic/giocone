extends RefCounted
## Prova "si arriva dappertutto nel primo atto?": --passaggitest [--semi=1,2,3]. Con tutti i cancelli chiusi e senza rampino
## allaga il mondo cella per cella partendo dal villaggio e controlla ogni meta obbligatoria dell'Atto I: tracce, luoghi,
## pagine, fienile, radura delle luci. Una meta oltre un cancello blocca la partita.

static var errori: Array = []
static var passi := PackedInt32Array()      # quanto si cammina dal villaggio a ogni cella


static func run(m) -> void:
	var semi: Array = [0]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--semi="):
			semi = Array(a.trim_prefix("--semi=").split(","))
	for i in 10:
		await m.get_tree().process_frame
	m.debug_prova = true
	m.auto_doors = false
	for s in semi:
		if int(s) != 0:
			m.world_seed = int(s)
		for k in ["radura", "poi_seen"]:
			m.persist.erase(k)
		m.build_area("world")
		m.persist["bosses"]["boss_jailer"] = true
		m.state = "play"
		while not (m.skin as W3DSkin).world_on or m.barn_pos.x < 0.0:
			await m.get_tree().process_frame
		_controlla(m)
	if OS.get_cmdline_user_args().has("--gioca"):
		await _gioca(m)
	if OS.get_cmdline_user_args().has("--cammina"):
		await _cammina(m, Vector2i(296, 320), Vector2i(326, 318))      # dal cancello del bosco alla chiesa che gli sta dietro
	print("PASSAGGI ESITO=", "OK" if errori.is_empty() else "FALLITO", "  ", errori)
	m.get_tree().quit(0 if errori.is_empty() else 1)


## tutte le celle che si raggiungono davvero camminando
static func _allaga(m, aperti := false) -> PackedByteArray:
	var chiuse := {}
	for p in m.props:
		if not aperti and p.kind == "gate_top" and p.item.has("cells"):
			for c: Vector2i in p.item["cells"]:
				chiuse[c] = true
	var out := PackedByteArray()
	out.resize(Game.MW * Game.MH)
	passi.resize(Game.MW * Game.MH)
	passi.fill(0)
	var q := PackedInt32Array([m.idx(m.free_near(m.SEEDS[0]))])
	out[q[0]] = 1
	var h := 0
	while h < q.size():
		var x := q[h] % Game.MW
		var y := q[h] / Game.MW
		h += 1
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var c := Vector2i(x + d.x, y + d.y)
			if not m.inb(c) or not m.is_floor(c) or chiuse.has(c):
				continue
			var i: int = m.idx(c)
			if out[i] == 0 and (m.water[i] == 0 or m.bridge[i] == 1):
				out[i] = 1
				passi[i] = passi[m.idx(Vector2i(x, y))] + 1
				q.append(i)
	return out


static func _controlla(m) -> void:
	var t0 := Time.get_ticks_msec()
	StoryBeats._reachable(m)
	for cy in ceili(float(Game.MH) / m.CH):      # il mondo intero, non solo i blocchi gia' camminati
		for cx in ceili(float(Game.MW) / m.CH):
			m.gen_chunk(cx, cy)
	print("PASSAGGI calcolo ms=", Time.get_ticks_msec() - t0)
	var vero := _allaga(m)
	var arriva := func(c: Vector2i) -> bool:
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var n := c + Vector2i(dx, dy)
				if m.inb(n) and vero[m.idx(n)] == 1:
					return true
		return false
	var r := StoryBeats._reachable(m)
	var largo := 0      # celle che il gioco crede raggiungibili e non lo sono
	for i in r.size():
		if r[i] > 0 and vero[(i / (Game.MW / 2)) * 2 * Game.MW + (i % (Game.MW / 2)) * 2] == 0:
			largo += 1
	print("PASSAGGI seme=", m.world_seed, " cancelli=", m.gate_cell, " villaggio=", m.SEEDS[0], " celle vere=", vero.count(1), " credute=", r.count(1) * 4, " credute a torto=", largo)
	for gid in m.gate_cell:
		var g: Vector2i = m.gate_cell[gid]
		print("  ", gid, " cammino ovest=", passi[m.idx(m.free_near(g + Vector2i(-8, 0)))], " est=", passi[m.idx(m.free_near(g + Vector2i(8, 0)))], " ovest raggiungibile=", arriva.call(g + Vector2i(-8, 0)), " est=", arriva.call(g + Vector2i(8, 0)))
	var mete := {"radura": Missions.radura_cell(m), "fienile": Vector2i((m.barn_front() as Vector2).floor())}
	for k in ["relitto", "grande_struttura", "luogo_lontano", "paesano"]:
		mete["traccia " + k] = StoryBeats.site_cell(m, k)
	for po in Missions._luoghi_da_scoprire(m):
		mete["luogo %s %s" % [po["id"], po.get("n", "")]] = po["cell"]
	var pagine := 0
	for p in m.props:
		if p.kind == "page" and Missions.EARLY_BIOMES.has(m.biome_at(p.cell.x, p.cell.y)):
			pagine += 1
			mete["pagina %s" % p.cell] = p.cell
	print("  mete=", mete.size(), " pagine caricate=", pagine)
	for k in mete:
		var ok: bool = arriva.call(mete[k])
		var c0: Vector2i = m.free_near(mete[k])
		var via := passi[m.idx(c0)]
		var dritto := absi(c0.x - m.SEEDS[0].x) + absi(c0.y - m.SEEDS[0].y)
		print("  ", k, " ", mete[k], " cammino=", via, " dritto=", dritto, "  <<< GIRO" if via > dritto * 1.4 + 40 else "")
		if false:
			print("  ", k, " ", mete[k], " bioma=", m.biome_at(mete[k].x, mete[k].y), " -> ", "ok" if ok else "OLTRE UN CANCELLO")
		if not ok:
			_perche(m, mete[k], vero)
			errori.append("seme %s: %s %s" % [m.world_seed, k, mete[k]])


## segue la freccia tappa per tappa, come un giocatore, e controlla che nessuna meta stia oltre un cancello chiuso
static func _gioca(m) -> void:
	_allaga(m, true)
	var aperti := passi.duplicate()
	_allaga(m)
	var chiusi := passi.duplicate()
	for fase: String in ["a1_dintorni", "a1_luoghi", "a1_pagine", "a1_livello6", "a1_radura", "a1_quadrante", "a1_racconta", "a1_relitto"]:
		var g0 := DebugFasi.finita
		DebugFasi.avvia(m, fase)
		for i in 3000:
			await m.get_tree().process_frame
			if DebugFasi.finita != g0:
				break
		var passo0: int = m.journey_step()
		var gancio0 := Gancio.passo(m)
		var viste := []
		for giro in 24:
			var tg: Variant = Missions.target(m)
			if tg == null:
				await m.get_tree().process_frame
				tg = Missions.target(m)
			if tg == null:
				print("  SENZA META area=", m.area, " stato=", m.state, " tappa=", Missions.stage(m), " visti=", m.persist.get("poi_seen", []), " fatto=", Missions.progress(m), " luoghi=", m.pois.size(), " da scoprire=", Missions._luoghi_da_scoprire(m).size(), " cella=", m.player.position / 16.0)
				errori.append("%s: la freccia non ha una meta" % fase)
				break
			var c: Vector2i = m.free_near(Vector2i(((tg as Vector2) / 16.0).floor()))
			var giro_in_piu: int = chiusi[m.idx(c)] - aperti[m.idx(c)]
			viste.append(c)
			if chiusi[m.idx(c)] == 0 or giro_in_piu > 24:
				errori.append("%s: meta %s oltre un cancello (giro di %d passi)" % [fase, c, giro_in_piu])
			if fase in ["a1_livello6", "a1_radura"]:
				break      # basta sapere dove manda
			DebugFasi._metti(m, tg)
			m.ensure_area(tg, 1)
			for i in 12:
				m.player.hp = m.player.max_hp
				if m.state == "dialog":
					m.state = "play"
				await m.get_tree().process_frame
			if m.journey_step() != passo0 or Gancio.passo(m) != gancio0:
				break
		var chiusa: bool = m.journey_step() != passo0 or Gancio.passo(m) != gancio0
		print("  GIOCA ", fase, " tappa ", passo0, " -> ", m.journey_step(), " mete ", viste, " ", "chiusa" if chiusa else "(solo la meta)")
		if not chiusa and not fase in ["a1_livello6", "a1_radura"]:
			errori.append("%s: la tappa non si chiude" % fase)


## perche' una meta e' isolata: quanto e' grande la zona, con che cancello si aprirebbe, e una mappa attorno
static func _perche(m, c: Vector2i, vero: PackedByteArray) -> void:
	var out := PackedByteArray()
	out.resize(Game.MW * Game.MH)
	var q := PackedInt32Array([m.idx(m.free_near(c))])
	out[q[0]] = 1
	var h := 0
	while h < q.size():
		var at := Vector2i(q[h] % Game.MW, q[h] / Game.MW)
		h += 1
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := at + d
			if m.inb(n) and m.is_floor(n) and out[m.idx(n)] == 0 and (m.water[m.idx(n)] == 0 or m.bridge[m.idx(n)] == 1):
				out[m.idx(n)] = 1
				q.append(m.idx(n))
	var vicina := Vector2i.ZERO
	var vd := INF
	for i in vero.size():
		if vero[i] == 1:
			var n := Vector2i(i % Game.MW, i / Game.MW)
			if Vector2(n - c).length() < vd:
				vd = Vector2(n - c).length()
				vicina = n
	print("  PERCHE' ", c, " zona=", q.size(), " celle, si unisce al villaggio coi cancelli aperti=", out[m.idx(m.free_near(m.SEEDS[0]))] == 1, " cella buona piu' vicina ", vicina, " a ", snappedf(vd, 0.1))
	for y in range(0, Game.MH, 12):
		var r := ""
		for x in range(0, Game.MW, 6):
			var n := Vector2i(x, y)
			if not m.inb(n):
				r += " "
			elif Vector2(n - c).length() < 7.0:
				r += "@"
			elif Vector2(n).distance_to(Vector2(m.SEEDS[0])) < 7.0:
				r += "V"
			else:
				var i: int = m.idx(n)
				r += "=" if m.bridge[i] == 1 else ("~" if m.water[i] == 1 else ("." if vero[i] == 1 else ("o" if out[i] == 1 else "#")))
		print("  ", r)


## percorre la strada della freccia dal lato chiuso di un cancello fino a una meta che gli sta dietro. Ogni mezzo passo e'
## verificato con le collisioni vere del gioco (skin.world_free, le stesse che fermano l'eroe) e aggira gli ostacoli
static func _cammina(m, da: Vector2i, a: Vector2i) -> void:
	for f in [W3DCine.FLAG, Story.INV, Story.CHRONO, Story.ESCAPE_INTRO]:      # nessuna cutscene in mezzo alla strada
		Story.flags(m)[f] = true
	DebugFasi._metti(m, m.cell_pos(m.free_near(da)))
	var meta: Vector2 = m.cell_pos(m.free_near(a))
	var t0 := Time.get_ticks_msec()
	while Percorso._campi.is_empty() and Time.get_ticks_msec() - t0 < 15000:
		Percorso.verso(m, meta)
		await m.get_tree().process_frame
	var f: Vector2 = Percorso.verso(m, meta)
	print("  CAMMINA pronto in ms=", Time.get_ticks_msec() - t0, " da ", m.player.position / 16.0, " a ", meta / 16.0, " la freccia guarda ", f / 16.0, " (deviata=", f != meta, ")")
	var campo: PackedInt32Array = Percorso._campi.values()[0]["c"]
	var strada := 0.0
	var ok := false
	for salto in 400:
		await _carica(m)
		var r := _tratto(m, campo)
		for attesa in 5:
			if r["prima"] - r["dopo"] >= 5:
				break
			for i in 60:      # forse mancano i blocchi piu' in la'
				await _carica(m)
			r = _tratto(m, campo)
		strada += r["passi"] * 0.5
		if salto % 5 == 0 or r["dopo"] >= r["prima"]:
			print("  CAMMINA tratto ", salto, " da ", (m.player.position / 16.0).round(), " a ", ((r["a"] as Vector2) / 16.0).round(), " mancano ", r["prima"] * 2, " -> ", r["dopo"] * 2)
		if r["dopo"] >= r["prima"]:
			_intoppo(m)
			break
		m.player.position = r["a"]
		if m.player.position.distance_to(meta) < 13.0 * 16.0 and m.player.position.x > m.cell_pos(m.gate_cell["g_bosco"]).x + 32.0:
			ok = true
			break
	print("  CAMMINA arrivato=", ok, " a ", m.player.position / 16.0, " camminate ", int(strada), " celle, cancello aperto=", m.persist["opened"].has("gate:g_bosco"))
	if not ok:
		errori.append("a piedi non si arriva dietro il cancello: fermo a %s" % (m.player.position / 16.0))


## aspetta che attorno all'eroe il mondo 3D, con le sue collisioni, sia costruito
static func _carica(m) -> void:
	for i in 600:
		for e in m.enemies.duplicate():
			if is_instance_valid(e):
				m.enemies.erase(e)
				e.queue_free()
		m.player.hp = m.player.max_hp
		m.state = "play"
		await m.get_tree().process_frame
		if i > 1 and _pronti(m, m.player.position):
			return
	print("  CAMMINA mondo non costruito attorno a ", m.player.position / 16.0)


static func _pronti(m, p: Vector2) -> bool:
	var sk: W3DSkin = m.skin
	for dy in range(-1, 2):
		for dx in range(-1, 2):      # gli ingombri sporgono poco oltre il loro blocco: bastano sei celle attorno
			if not sk.chunks.has(Vector2i(((p / 16.0 - sk.world_off + Vector2(dx, dy) * 6.0) / W3D.CHS).floor())):
				return false
	return true


## fin dove si arriva a piedi in una trentina di celle: il punto raggiunto piu' vicino alla meta
static func _tratto(m, campo: PackedInt32Array) -> Dictionary:
	var sk: W3DSkin = m.skin
	var o: Vector2 = m.player.position
	var visti := {Vector2i.ZERO: 0}
	var pronti := {}
	var q: Array[Vector2i] = [Vector2i.ZERO]
	var prima := _manca(campo, o)
	var out := {"prima": prima, "dopo": prima, "a": o, "passi": 0}
	var h := 0
	while h < q.size():
		var c := q[h]
		h += 1
		for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var n := c + d
			if visti.has(n) or maxi(absi(n.x), absi(n.y)) > 60:
				continue
			var p := o + Vector2(n) * 8.0
			var k := Vector2i((p / 128.0).floor())
			if not pronti.has(k):
				pronti[k] = _pronti(m, Vector2(k) * 128.0) and _pronti(m, Vector2(k) * 128.0 + Vector2(127, 127))
			if not pronti[k] or not sk.world_free(p, m.player.radius) or not sk.world_free(p - Vector2(d) * 4.0, m.player.radius):
				continue
			visti[n] = int(visti[c]) + 1
			q.append(n)
			var r := _manca(campo, p)
			if r < out["dopo"]:
				out["dopo"] = r
				out["a"] = p
				out["passi"] = visti[n]
	return out


static func _manca(campo: PackedInt32Array, p: Vector2) -> int:
	var c := Vector2i((p / 32.0).floor())
	var v := campo[c.y * Game.MW / 2 + c.x]
	return v if v > 0 else 1 << 20


## l'eroe non va oltre: che cosa ha attorno
static func _intoppo(m) -> void:
	var c := Vector2i((m.player.position / 16.0).floor())
	for y in range(c.y - 16, c.y + 17):
		var r := ""
		for x in range(c.x - 28, c.x + 29):
			var n := Vector2i(x, y)
			var i: int = m.idx(n)
			var libera: bool = (m.skin as W3DSkin).world_free(m.cell_pos(n), m.player.radius)
			r += "@" if n == c else ("#" if m.grid[i] == 0 else ("=" if m.bridge[i] == 1 else ("~" if m.water[i] == 1 else ("." if libera else "x"))))
		print("  MAPPA ", r)
