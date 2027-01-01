extends RefCounted
## Misura la difficolta' dello scontro con ASSIMILAZIONE, giocato da un giocatore finto dal gioco vero:
##   godot --headless --fixed-fps 30 --audio-driver Dummy --path godot -- --bilancia=cosa [--bravura=0.55] [--partite=3]
## `bravura` = quante volte schiva un colpo in arrivo. Riferimento (Barone Aracron): una persona vince a fatica quando il
## finto al 55% vince consumando circa tutta la vita. I tempi contano solo il gioco, non le cutscene. Non salva la partita.

const FINE_TEMPO := 900.0

static var bravura := 0.55
static var _deciso := {}
static var _premuti := {}


static func run(m) -> void:
	var chi := "cosa"
	var partite := 3
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--bilancia="):
			chi = a.get_slice("=", 1)
		elif a.begins_with("--bravura="):
			bravura = float(a.get_slice("=", 1))
		elif a.begins_with("--partite="):
			partite = int(a.get_slice("=", 1))
	m.auto_doors = false
	m.testing = true
	for i in 20:
		await m.get_tree().process_frame
	m.build_area("world")
	m.state = "play"
	m.player.set_class("negromante")
	m.settings["aim_manual"] = false
	m.settings["aim_manual_pad"] = false
	var tot := {"vinte": 0, "t": 0.0, "perse": 0.0}
	for g in partite:
		seed(int(Time.get_unix_time_from_system() * 1000.0) % 100000 + OS.get_process_id())
		DebugKit.tappa(m, Campaign.list().find(Campaign.find("a4_fratture")))
		var pl: Player = m.player
		pl.wslots[pl.wcur] = {"k": "w", "f": "staff", "r": 2, "b": 0.25, "a": [], "adj": 0}
		pl.apply_stats()
		pl.hp = pl.max_hp
		pl.flasks = pl.max_flasks
		pl.pietra_cd = 0.0
		Rewind.charge = 1.0
		_deciso.clear()
		var r: Dictionary = await _cosa(m)      # l'Esattore ha la sua: --esattore (anche --ingenuo)
		_lascia()
		print("BILANCIA %s partita %d (livello %d, vita %.0f, danno %.1f): %s in %.0f s, vita persa %.0f%%, fiale %d, %s" % [chi, g, pl.lv, pl.max_hp, pl.dmg(),
			"VINTA" if r["vinta"] else "persa", r["t"], r["perse"] * 100.0, r["fiale"], str(r["note"])])
		tot["vinte"] += 1 if r["vinta"] else 0
		tot["t"] += r["t"]
		tot["perse"] += r["perse"]
	print("BILANCIA %s bravura %.2f: vinte %d/%d, durata media %.0f s, vita persa media %.0f%%" % [chi, bravura, tot["vinte"], partite, tot["t"] / partite, tot["perse"] / partite * 100.0])
	m.get_tree().quit(0)


static func _premi(azione: String, su: bool) -> void:
	if su and not _premuti.get(azione, false):
		Input.action_press(azione)
	elif not su and _premuti.get(azione, false):
		Input.action_release(azione)
	_premuti[azione] = su


static func _lascia() -> void:
	for a: String in _premuti.keys():
		_premi(a, false)


static func _muovi(dir: Vector2) -> void:
	_premi("move_left", dir.x < -0.3)
	_premi("move_right", dir.x > 0.3)
	_premi("move_up", dir.y < -0.3)
	_premi("move_down", dir.y > 0.3)


## la zona rossa che sta per colpirlo: [Hazard, da che parte scappare] oppure vuoto
static func _pericolo(m) -> Array:
	var p: Vector2 = m.player.position
	for h in m.fx.get_children():
		if not h is Hazard or h.is_queued_for_deletion() or h.fired or h.dmg <= 0.0 or h.delay - h.t > 0.42:
			continue
		var q: Vector2 = h.position
		if h.forma == 2:
			q = Geometry2D.get_closest_point_to_segment(p, h.position, h.punta)
		if p.distance_to(q) < h.radius + 5.0:
			var via: Vector2 = (p - q).normalized() if p.distance_to(q) > 1.0 else Vector2.RIGHT
			if h.forma == 2:
				via = (h.punta - h.position).normalized().orthogonal()
				if via.dot(p - q) < 0.0:
					via = -via
			return [h, via]
	return []


## schiva (se gli riesce), beve, attacca: quello che fa chiunque; vero se sta schivando
static func _difendi(m) -> bool:
	var pl: Player = m.player
	_premi("dash", false)
	_premi("flask", false)
	var z := _pericolo(m)
	if not z.is_empty():
		var id: int = z[0].get_instance_id()
		if not _deciso.has(id):
			_deciso[id] = randf() < bravura
		if _deciso[id]:
			_muovi(z[1])
			_premi("attack", false)
			if pl.dash_t <= 0.0:
				_premi("dash", true)
			return true
	if pl.hp < pl.max_hp * 0.4 and pl.flasks > 0 and pl.drink_t <= 0.0:
		_premi("attack", false)
		_premi("flask", true)
	return false


static func _cosa(m) -> Dictionary:
	(m.persist["bosses"] as Dictionary).erase("boss_cosa")
	(m.persist["bosses"] as Dictionary).erase("boss_ooze")
	Story.flags(m)[CaneAlleato.FLAG] = "andato"
	Story.flags(m)["cosa_vista"] = true
	if CosaBoss.istanza != null and is_instance_valid(CosaBoss.istanza):
		CosaBoss.istanza.queue_free()
	await m.get_tree().process_frame
	m.returns[CosaBoss.AREA] = m.ENTR["d5"]
	m.build_area(CosaBoss.AREA)
	m.state = "play"
	m.spawns.clear()
	var pl: Player = m.player
	for i in 400:
		await m.get_tree().process_frame
		if is_instance_valid(CosaBoss.istanza) and is_instance_valid(CosaBoss.istanza.body):
			break
	var c: CosaBoss = CosaBoss.istanza
	pl.position = c.nido + Vector2(-16, 13.5 * 16)
	pl.hp = pl.max_hp
	var out := {"vinta": false, "t": 0.0, "perse": 0.0, "fiale": 0, "note": ""}
	var fiale0 := pl.flasks
	var hp0 := pl.hp
	var fasi := [0.0, 0.0, 0.0]
	var scena := 0
	var dt := 1.0 / 30.0
	while out["t"] < FINE_TEMPO:
		await m.get_tree().process_frame
		if not is_instance_valid(c) or c.stato == "muore":
			out["vinta"] = true
			break
		if m.state == "dying":
			break
		if m.state != "play":      # il passaggio di fase: si salta
			_lascia()
			scena += 1
			if scena > 80:
				for n in (m.skin as W3DSkin).vp.get_children():
					if n.has_method("_salta") and not n._chiusa:
						n._salta()
				scena = 0
			continue
		out["t"] += dt
		if fposmod(out["t"], 20.0) < dt:
			print("  ", roundi(out["t"]), " s: vita ", roundi(pl.hp), " boss ", roundi(c.body.hp), " stato ", c.stato, " a ", Time.get_ticks_msec() / 1000)
		var fc := CosaBoss.fase_camera()
		fasi[fc] += dt
		if pl.hp < hp0:
			out["perse"] += (hp0 - pl.hp) / pl.max_hp
		hp0 = pl.hp
		if _difendi(m):
			continue
		var d: Vector2 = pl.position - c.position
		var dir := Vector2.ZERO
		if fc < 2:
			dir.x = -signf(pl.position.x - c.nido.x) if absf(pl.position.x - c.nido.x) > 40.0 else 0.0
		else:
			dir = -d.normalized() if d.length() > 9.0 * 16.0 else (d.normalized() if d.length() < 6.0 * 16.0 else Vector2.ZERO)
		_muovi(dir)
		_premi("attack", pl.st > 24.0 and fposmod(out["t"], 5.0) < 4.0)      # una persona non spara ogni istante
		if c.stato != "dorme":
			for s in 2:
				if fposmod(out["t"] + s, 2.0) < dt:
					pl.cast(s)
	out["fiale"] = fiale0 - pl.flasks
	out["note"] = "fasi %s, vita del boss %.0f%% di %.0f" % [fasi.map(func(v): return roundi(v)), (c.body.hp / c.body.max_hp * 100.0) if is_instance_valid(c) and is_instance_valid(c.body) else 0.0, c.body.max_hp if is_instance_valid(c) and is_instance_valid(c.body) else 0.0]
	if m.state == "dying":
		m.state = "play"
		pl.spr.visible = true
		pl.hp = pl.max_hp
	m.build_area("world")
	return out
