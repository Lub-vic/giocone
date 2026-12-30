extends RefCounted
## Riprese di gioco per il trailer: --promoregia=C:/scene.json, da lanciare con --write-movie file.avi --fixed-fps 30 (immagine e
## suono veri). Salta a una fase del menu debug, fa giocare un pilota (corre, schiva, lancia magie) e stampa i fotogrammi da
## tagliare: "REGIA id da a". Non salva la partita.
## [{id, fase, attesa [s], dura [s], pilota: ronda|fermo|radura|via|vetta, inclina 0-3, livello, magie, bioma, posto [celle],
##   nemici {tipi, quanti, raggio}, anni80, ora, meteo, meta [celle dal posto], fuoco}]

static var _su := {}
static var _prima := Vector2.ZERO
static var _senso := 1.0
static var _svolta := 0
static var _armi := 0


static func run(m, file: String) -> void:
	var tr: SceneTree = m.get_tree()
	var scene: Array = JSON.parse_string(FileAccess.get_file_as_string(file))
	for i in 20:
		await tr.process_frame
	m.auto_doors = false
	m.debug_prova = true
	m.set_meta("niente_scritte", true)
	m.settings["language"] = "en"
	m.settings["auto_fire"] = false
	m.settings["aim_manual"] = false
	m.settings["aim_manual_pad"] = false
	m.settings["shake"] = true
	m.build_area("world")
	m.state = "play"
	for q: Dictionary in scene:
		await _scena(m, tr, q)
		_lascia()
	print("REGIA FINE")
	tr.quit()


static func _premi(a: String, su: bool) -> void:
	if su and not _su.get(a, false):
		Input.action_press(a)
	elif not su and _su.get(a, false):
		Input.action_release(a)
	_su[a] = su


static func _lascia() -> void:
	for a: String in _su.keys():
		_premi(a, false)


static func _muovi(d: Vector2) -> void:
	_premi("move_left", d.x < -0.38)
	_premi("move_right", d.x > 0.38)
	_premi("move_up", d.y < -0.38)
	_premi("move_down", d.y > 0.38)


static func _pulisci(m) -> void:
	for x in m.get_children():      # la colonna sonora delle cutscene: nel trailer la musica e' una sola, quella del montaggio
		if x is AudioStreamPlayer and x.playing and x.stream != null and str(x.stream.resource_path).get_file().begins_with("rapimento"):
			x.stop()
	m.hud.visible = false
	m.msg_t = 0.0
	if m.sfx_node != null and m.sfx_node.mus_cur != null:      # la musica si mette al montaggio
		m.sfx_node.mus_cur.volume_db = -80.0
	for ch in m.get_children():
		if ch is CanvasLayer and ch.name != "Fade":
			ch.visible = false


static func _scena(m, tr: SceneTree, q: Dictionary) -> void:
	seed(int(q.get("seme", 7)))
	m.settings["tilt"] = int(q.get("inclina", 2))
	if m.skin is W3DSkin:
		(m.skin as W3DSkin).cam_promo = float(q.get("vicino", 0.0))
	if q.has("fase"):
		var g0 := DebugFasi.finita
		DebugFasi.avvia(m, q["fase"])
		for i in 2400:
			_pulisci(m)
			await tr.process_frame
			if DebugFasi.finita != g0:
				break
	var pl: Player = m.player
	if q.has("bioma"):
		var c: Vector2i = (m.SEEDS[int(q["bioma"])] as Vector2i) + (Vector2i(q["posto"][0], q["posto"][1]) if q.has("posto") else Vector2i.ZERO)
		await DebugFasi._accanto(m, DebugFasi._giro, m.cell_pos(m.free_near(c)), 0.0)
	pl.known = ["dardo", "nova", "fulmine", "gelo"]
	pl.spells = q.get("magie", ["fulmine", "nova", "dardo"])
	pl.ensure_slot3()
	pl.apply_stats()
	if m.skin is W3DSkin and (m.skin as W3DSkin).world_on:
		var sk0 := m.skin as W3DSkin
		var t0 := Time.get_ticks_msec()
		while not sk0.jobs.is_empty() and Time.get_ticks_msec() - t0 < 20000:
			_pulisci(m)
			await tr.process_frame
	if q.has("spiazzo") and m.skin is W3DSkin:      # il posto libero piu' vicino, senza case davanti alla camera
		var sk1 := m.skin as W3DSkin
		var p0 := pl.position / 16.0
		m.spawns.clear()
		for giro in 1200:
			var c := p0 + Vector2.from_angle(giro * 2.4) * sqrt(giro) * 0.9
			if Ingombri.libero(sk1, c, float(q["spiazzo"])) and not Ingombri.casa(sk1, c + Vector2(0, 5), 5.0) and Sorprese._asciutto(m, c, 3.0) and m.is_floor(Vector2i(c.floor())):
				DebugFasi._metti(m, c * 16.0)
				print("REGIA spiazzo a ", c - p0)
				break
	var base := pl.position
	var n: Dictionary = q.get("nemici", {})
	if not n.is_empty():
		for e in m.enemies.duplicate():
			if is_instance_valid(e) and e.position.distance_to(base) < 900.0:
				e.sref["alive"] = false      # tolto e basta, il gioco lo rimetterebbe subito: in ripresa lampeggia
				m.enemies.erase(e)
				e.queue_free()
	var attesa := int(float(q.get("attesa", 1.0)) * 30.0)
	var dura := int(float(q.get("dura", 8.0)) * 30.0)
	var passo := 0
	var dove := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--dove="):
			dove = a.trim_prefix("--dove=")
	if dove != "":
		DirAccess.make_dir_recursive_absolute("%s/%s" % [dove, q["id"]])
	for i in attesa + dura:
		if i == attesa:
			print("REGIA %s da %d" % [q["id"], Engine.get_process_frames()])
		_pulisci(m)
		if q.has("ora"):
			m.day_t = float(q["ora"])
		if q.has("meteo"):
			m.set_weather(str(q["meteo"]))
			m.weather_t = 9999.0
			m.weather_forced = true
		if q.has("anni80"):
			Chrono.sing80 = true
		Sorprese.quando = 9999.0
		pl.hp = pl.max_hp
		pl.st = maxf(pl.st, pl.max_st * 0.7)
		pl.mana = 999.0
		if not n.is_empty():
			var vivi := 0
			for e in m.enemies:
				if is_instance_valid(e) and not e.dying and e.awake and e.position.distance_to(pl.position) < 230.0:
					vivi += 1
			if vivi < int(n["quanti"]) and i % 6 == 0:
				var a := randf() * TAU
				var qui: Vector2 = pl.position + Vector2.from_angle(a) * float(n.get("raggio", 170.0))
				var c := Vector2i((qui / 16.0).floor())
				if m.inb(c) and m.is_floor(c):
					var e: Enemy = m.spawn_enemy((n["tipi"] as Array)[passo % (n["tipi"] as Array).size()], qui, 1.0)
					passo += 1
					e.awake = true
		match str(q.get("pilota", "ronda")):
			"ronda":
				_ronda(m, pl, i, base + (Vector2(q["meta"][0], q["meta"][1]) * 16.0 if q.has("meta") else Vector2.ZERO), float(q.get("distanza", 62.0)))
			"radura":
				_radura(m, i)
			"via":
				_via(m, i)
			"vetta":
				_vetta(m)
		await tr.process_frame
		if i >= attesa and dove != "":      # il filmato di Godot esce alla misura base del gioco: i fotogrammi grandi si salvano qui
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_jpg("%s/%s/%04d.jpg" % [dove, q["id"], i - attesa], 0.93)
	print("REGIA %s a %d stato=%s area=%s" % [q["id"], Engine.get_process_frames(), m.state, m.area])


## come gioca una persona: gira attorno al gruppo tenendolo a distanza di bastone, rotola quando gli arrivano addosso
static func _ronda(m, pl: Player, i: int, meta: Vector2, dist: float) -> void:
	var vicino: Enemy = null
	var folla := Vector2.ZERO
	var quanti := 0
	for e in m.enemies:
		if not is_instance_valid(e) or e.dying or not e.awake:
			continue
		var d: float = e.position.distance_to(pl.position)
		if d < 200.0:
			folla += e.position
			quanti += 1
			if vicino == null or d < vicino.position.distance_to(pl.position):
				vicino = e
	_premi("dash", false)
	if vicino == null:
		_muovi((meta - pl.position).normalized() if pl.position.distance_to(meta) > 24.0 else Vector2.ZERO)
		_premi("attack", false)
		return
	folla /= quanti
	_svolta += 1
	if i % 12 == 0:      # contro un ostacolo, o dopo un giro abbastanza lungo: dall'altra parte
		if pl.position.distance_to(_prima) < 7.0 or _svolta > 100:
			_senso = -_senso
			_svolta = 0
		_prima = pl.position
	var da := pl.position - folla
	var d2 := vicino.position.distance_to(pl.position)
	var verso := da.normalized().orthogonal() * _senso
	var spinta := da.normalized() * clampf((dist - d2) / 30.0, -1.0, 1.0)
	var casa := (meta - pl.position) / 90.0
	var dir := (verso + spinta + casa).normalized()
	if i % 4 == 0:      # otto direzioni: cambiarle a ogni fotogramma trema
		_muovi(dir)
	if d2 < 24.0 and pl.dash_t <= 0.0 and i % 40 < 3:
		_premi("dash", true)
	_premi("attack", i % 45 < 26)
	if i % 48 == 20:
		pl.cast((i / 48) % 3)


static func _radura(m, i: int) -> void:      # raccoglie l'arma, passa in prima persona e spara mirando; finiti i colpi ne prende un'altra
	var sk := m.skin as W3DSkin
	if not m.side_scroll_active or not is_instance_valid(m.side_scroll_ufo) or sk.ufo_show_active() or m.side_scroll_ufo_escape_t > 0.0:
		_muovi(Vector2(cos(i * 0.045), sin(i * 0.06)))
		return
	if m.side_scroll_weapon_family == "" or m.side_scroll_weapon_t <= 0.0:
		m._side_scroll_take_weapon(["rocket", "plasma", "shotgun"][_armi % 3])
		_armi += 1
	if not sk.fpv:      # da lontano: sotto l'ufo si vedrebbe solo il cielo
		var u := Vector2(m.side_scroll_ufo.position.x, m.side_scroll_ufo.position.z)
		for giro in 400:
			var c := u + Vector2(0, 17) + Vector2.from_angle(giro * 2.4) * sqrt(giro) * 0.5
			if Ingombri.libero(sk, c, 1.6) and m.is_floor(Vector2i(c.floor())):
				m.player.position = c * 16.0
				m.player.face = (u - c).normalized()
				break
		sk.fpv_set(true)
		print("REGIA ufo a ", m.side_scroll_ufo.position, " eroe a ", m.player.position / 16.0)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE      # niente mouse rubato a chi usa il PC
		print("REGIA prima persona al fotogramma ", i, " -> ", sk.fpv)
	m.msg_t = 0.0
	_muovi(Vector2(sin(i * 0.05) * 0.8, 0.0))
	var y := sk.fpv_yaw
	var p := sk.fpv_pitch
	m._fps_aim(sk, Vector3.ZERO)
	var ferma := i % 42 >= 38      # nell'istante dello sparo la mira e' quella giusta
	sk.fpv_yaw = lerp_angle(y, sk.fpv_yaw, 0.6 if ferma else 0.14)
	sk.fpv_pitch = lerpf(p, sk.fpv_pitch, 0.6 if ferma else 0.14)
	sk.cam.rotation = Vector3(sk.fpv_pitch, sk.fpv_yaw, 0.0)
	if i % 42 == 41:
		m._side_scroll_fire_temporal_weapon()


static func _via(m, _i: int) -> void:
	if m.side_road == null or m.side_road.play == null:
		return
	var p: SidePlay = m.side_road.play
	p.use_auto = true
	if p.custode != null:
		p.auto = p.custode._finto(0.95, false, m.get_meta("deciso_regia", {}))
		if not m.has_meta("deciso_regia"):
			m.set_meta("deciso_regia", {})


static func _vetta(m) -> void:
	for c in [m.ufo]:
		if c is ClimbTower and not c.bot.is_valid():
			c.bot = func(_t) -> Dictionary: return c.rules.boss.think()
