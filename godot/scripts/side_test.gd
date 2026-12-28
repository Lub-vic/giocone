class_name SideTest
extends RefCounted
## Prova (--siderun) dello scorrimento laterale nel mondo. Fa avanzare il gioco a passi fissi coi comandi di prova:
## salti, mira, le regole del resto del gioco (stamina, ricariche, magie, fiale, morte), ogni nemico e tutta la via.
## Salva immagini in user://strada_*.png. Quando percorre la strada l'eroe e' invulnerabile: la prova NON dice se il
## gioco e' facile, difficile o divertente.

const DT := 1.0 / 60.0

static var errors: Array[String] = []


static func check(ok: bool, what: String) -> void:
	if not ok:
		errors.append(what)
	print("LATO ", "ok      " if ok else "ERRORE  ", what)


static func frames(m, n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


static func steps(p: SidePlay, n: int, inp := {}) -> void:
	for i in n:
		if p.main.side_road == null:
			return
		p.auto = inp.duplicate()
		p.step(DT)
		inp = inp.duplicate()
		inp["jump"] = false


## scena pulita in un punto della strada, senza incontri
## scena pulita in un punto della strada, senza incontri
static func put(m, at: float, settle := 0) -> SidePlay:
	var p: SidePlay = m.side_road.play
	p.quiet = true
	p.over = ""
	p.stain = {}
	p._restart_at(at)
	p.checkpoint = at
	var pl: Player = m.player
	pl.inv = 0.0
	pl.souls = 0
	pl.shield = 0.0
	pl.spell_cd = [0.0, 0.0, 0.0]
	p.knights_down.clear()
	p.aim = Vector2.RIGHT
	p.auto = {}
	p._place_hero()
	if settle > 0:
		m.ensure_area(m.player.position, 2)
		await frames(m, settle)
	return p


## un punto libero da ostacoli e urne, dritto
static func clear_spot(p: SidePlay, from: float) -> float:
	var at := from
	while at < p.length - 20.0:
		var ok := p._straight(at) and p._straight(at + 6.0)
		for b: Dictionary in p.blocks:
			if float(b["b"]) > at - 8.0 and float(b["a"]) < at + 12.0:
				ok = false
		for u: Dictionary in p.urns:
			if absf(float(u["x"]) - at - 2.0) < 11.0:
				ok = false
		if ok:
			return at
		at += 1.0
	return from


static func shot(m, name: String) -> void:
	var p: SidePlay = m.side_road.play
	for f: Dictionary in p.foes:
		(f["node"] as Node3D).visible = true
	m.player.spr.visible = true
	m.side_road.cam_ready = false
	await frames(m, 6)
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://strada_%s.png" % name)
	await CelColossi.coppia(m, name)


static func run(m) -> void:
	errors.clear()
	if OS.get_cmdline_user_args().has("--nuova"):      # la grafica nuova
		m.settings["materia"] = 1
	if OS.get_cmdline_user_args().has("--foto"):      # niente disegno fino agli scatti (Casellante._scatto): vuole --fixed-fps 60
		RenderingServer.render_loop_enabled = false
	var waited := 0
	if OS.get_cmdline_user_args().has("--clip"):
		RenderingServer.render_loop_enabled = false      # il filmato: nell'attesa non si disegna (vedi Casellante._clip)
	while (m.player == null or m.skin == null or waited < 120) and waited < 3000:
		await m.get_tree().process_frame
		waited += 1
	if m.area != "world":
		m._do_change("world")
	m.state = "play"
	# nell'attesa i mostri del mondo non devono uccidere l'eroe: si partirebbe da morti
	for i_ in 60:
		m.player.inv = 5.0
		await frames(m, 1)
	m.state = "play"
	m.player.hp = m.player.max_hp
	if OS.get_cmdline_user_args().has("--sidecasellante"):
		await Casellante.scatti(m)
		return
	if OS.get_cmdline_user_args().has("--sidegargoyle"):
		await GargoyleAnteprima.scatti(m)
		return
	if OS.get_cmdline_user_args().has("--sidesegni"):
		await ViaSegni.scatti(m)
		return
	if OS.get_cmdline_user_args().has("--lineup"):
		await _lineup(m)
		return
	if OS.get_cmdline_user_args().has("--sideflyers"):
		await _flyers(m)
		return
	if OS.get_cmdline_user_args().has("--sidefaces"):
		await _faces(m)
		return
	if OS.get_cmdline_user_args().has("--sideslope"):
		await _slope(m)
		return
	if OS.get_cmdline_user_args().has("--sidespin"):
		await _spin(m)
		return
	if OS.get_cmdline_user_args().has("--sidesolid"):
		await _solid(m)
		return
	if OS.get_cmdline_user_args().has("--sidewalk"):
		await _real_walk(m)
		return
	if OS.get_cmdline_user_args().has("--stormoplay"):
		await _stormo(m)
		return
	if OS.get_cmdline_user_args().has("--duelplay"):
		await _duel(m)
		return
	var pl: Player = m.player
	var home: Vector2 = pl.position
	pl.hp = pl.max_hp * 0.7
	pl.flasks = 2
	var hp_before: float = pl.hp
	var flasks_before: int = pl.flasks
	var weapon_before: String = str(pl.weapon()["f"])
	# lo stormo si gioca una volta sola: qui si prova la via come la si trova dopo averlo battuto
	m.persist["stormo"] = true
	check(m.side_run_start(), "la modalita' parte")
	if m.side_road == null:
		_end(m)
		return
	var road: SideRoad = m.side_road
	road.frozen = true
	var p: SidePlay = road.play
	p.use_auto = true
	var sk: W3DSkin = m.skin
	var fam: Dictionary = Rpg.FAM[weapon_before]
	print("LATO   percorso: %d celle, falo' %d, ostacoli %d, urne %d, incontri %d; classe %s, arma %s, magie %s" % [int(p.length), p.fires.size(), p.blocks.size(), p.urns.size(), p.meetings.size(), pl.cls, weapon_before, str(pl.spells)])
	check(p.length > 800.0, "il tragitto e' lungo (%d celle, prima 354)" % int(p.length))
	check(p.fires.size() == 3, "partenza e due falo' lungo la via (%d)" % p.fires.size())
	check(p.meetings.filter(func(mm): return mm.has("knight")).size() == 2, "due cavalieri caduti sbarrano la strada")
	check(pl.hp == pl.max_hp and pl.flasks == pl.max_flasks, "si parte riposati")
	var flying: Array = p.meetings.filter(func(mm): return (mm["group"] as Array).any(func(k): return SidePlay.FLYERS.has(k)))
	check(flying.all(func(mm): return (mm["group"] as Array).size() == 1), "nessuno stormo: ogni incontro in aria ha un solo volatile (%d incontri su %d)" % [flying.size(), p.meetings.size()])
	print("LATO   in aria: ", flying.map(func(mm): return "%s a %d" % [mm["group"][0], int(mm["x"])]))
	var sloped: Array = []
	for b: Dictionary in p.blocks:
		if not p.flat((float(b["a"]) + float(b["b"])) * 0.5, (float(b["b"]) - float(b["a"])) * 0.5):
			sloped.append(b["kind"])
	for u: Dictionary in p.urns:
		if not p.flat(u["x"], 0.6):
			sloped.append("urna")
	check(sloped.is_empty(), "nessun ostacolo e nessuna urna sui pendii %s" % str(sloped))
	await frames(m, 150)
	await shot(m, "1_partenza")
	var base := clear_spot(p, 40.0)
	await put(m, base, 40)
	steps(p, 60, {"dir": 1.0})
	check(p.x - base > 4.0, "si cammina lungo la strada (%.1f celle in 1 s)" % (p.x - base))
	var cam: Camera3D = sk.cam
	await frames(m, 30)
	var chest := cam.unproject_position(p.eye_pos(p.x, 1.2))
	var view := Vector2(sk.vp.size)
	check(chest.x > view.x * 0.2 and chest.x < view.x * 0.8 and chest.y > view.y * 0.35 and chest.y < view.y * 0.85,
			"Kilgore e' nell'inquadratura (%d, %d)" % [int(chest.x), int(chest.y)])

	# --- salto, con controllo in aria
	await put(m, base)
	var top := 0.0
	steps(p, 1, {"jump": true})
	var air := 0
	while not p.grounded and air < 200:
		steps(p, 1)
		top = maxf(top, p.h)
		air += 1
	check(top > 1.4 and p.grounded, "si salta (alto %.1f)" % top)
	await put(m, base)
	steps(p, 1, {"jump": true, "dir": 1.0})
	steps(p, 8, {"dir": 1.0})
	var apex := p.x
	steps(p, 30, {"dir": -1.0})
	check(p.vx < -2.0 and p.x < apex + 0.2, "in aria si corregge la direzione (da %+.1f a %.1f celle al secondo)" % [5.0, p.vx])
	await put(m, base)
	steps(p, 1, {"jump": true})
	steps(p, 18)
	var st0 := pl.st
	steps(p, 1, {"jump": true})
	check(p.jumps == 2 and pl.st < st0, "il secondo salto costa stamina")

	# --- le regole dell'arma: spesa di stamina e ricarica, come nel resto del gioco
	await put(m, base)
	var cost := float(fam["lc"]) * Rpg.st_mult(pl.weapon()) * maxf(0.4, 1.0 - 0.06 * pl.r("destr") - 0.015 * pl.a("des"))
	steps(p, 1, {"attack": true})
	check(absf(pl.st - (pl.max_st - cost)) < 0.6, "un colpo costa la stamina dell'arma (%.0f: resta %.0f di %.0f)" % [cost, pl.st, pl.max_st])
	check(pl.atk_cd > float(fam["lcd"]) * 0.6, "dopo il colpo c'e' la ricarica (%.2f s)" % pl.atk_cd)
	await put(m, base)
	var swings := 0
	var last_cd := 0.0
	var emptied := false
	for i in 600:
		steps(p, 1, {"attack": true})
		if pl.atk_cd > last_cd + 0.05:
			swings += 1
		last_cd = pl.atk_cd
		emptied = emptied or pl.st < 12.0
	var per_s := swings / 10.0
	check(per_s < 1.0 / float(fam["lcd"]) + 0.1, "tenendo premuto non si va oltre il ritmo dell'arma (%.1f colpi al secondo, limite %.1f; stamina a secco: %s)" % [per_s, 1.0 / float(fam["lcd"]), str(emptied)])
	await put(m, base)
	var st1 := pl.st
	steps(p, 1, {"heavy": true})
	check(pl.heavy_t > 0.0 and st1 - pl.st > float(fam["lc"]), "il colpo pesante si carica e costa di piu'")
	steps(p, int(float(fam["hw"]) / DT) + 3)
	check(pl.heavy_t <= 0.0 and pl.atk_cd > 0.3, "poi parte, con la ricarica lunga")
	var dirs := {"in alto": [{"attack": true, "up": 1.0}, Vector2(0, 1)], "in alto avanti": [{"attack": true, "up": 1.0, "dir": 1.0}, Vector2(1, 1).normalized()],
			"indietro": [{"attack": true, "dir": -1.0}, Vector2(-1, 0)], "col puntatore": [{"attack": true, "aim": Vector2(0.5, 0.866)}, Vector2(0.5, 0.866)]}
	for key: String in dirs:
		await put(m, base)
		steps(p, 1, dirs[key][0])
		check(p.aim.distance_to(dirs[key][1]) < 0.12, "si mira %s" % key)
	await put(m, base, 30)
	var hero_px := cam.unproject_position(p.eye_pos(p.x, 1.2)) / view
	var up_right := p.screen_aim(hero_px + Vector2(0.2, -0.3))
	check(up_right.x > 0.2 and up_right.y > 0.4, "il mouse mira dove sta il puntatore")

	# --- magie
	for slot in 2:
		await put(m, base)
		var id: String = pl.spells[slot]
		var sd: Dictionary = Rpg.SPELLS[id]
		var target := p.add_foe("zombie", base + 3.5)
		target["state"] = "idle"
		var mana0 := pl.mana
		var thp := float(target["hp"])
		steps(p, 1, {"spell%d" % (slot + 1): true})
		var spent := mana0 - pl.mana
		var charging: bool = pl.spell_cd[slot] > 0.0
		steps(p, 30)
		check(spent > float(sd["cost"]) * 0.8 and charging, "magia %s: spende mana e ha la sua ricarica" % id)
		if not (id in ["cura", "rigenera", "scudo"]):
			check(not p.foes.has(target) or float(target["hp"]) < thp, "magia %s: ferisce" % id)

	# --- schivata
	await put(m, base)
	var st2 := pl.st
	steps(p, 1, {"roll": true, "dir": 1.0})
	check(p.rolling() and pl.inv > 0.15 and st2 - pl.st > 10.0, "la schivata costa stamina e protegge per un attimo")
	check(not p.strike_hero(30.0, 1.0), "schivando non si viene colpiti")

	# --- energia, fiale, arma sempre la propria
	await put(m, base)
	var h0 := pl.hp
	check(p.strike_hero(20.0, 1.0) and pl.hp < h0 and pl.hp > h0 - 21.0, "un colpo toglie energia (%.0f su %.0f)" % [h0 - pl.hp, h0])
	steps(p, 60)
	var hurt_hp := pl.hp
	var fl := pl.flasks
	p.auto = {"flask": true}
	for i in 70:
		p.step(DT)
	check(pl.hp > hurt_hp and pl.flasks == fl - 1, "la fiala cura e si consuma")
	check(str(pl.weapon()["f"]) == weapon_before, "l'arma resta la tua")

	# --- ogni nemico: ha la sua figura, vita e danni del gioco, sa colpire e si puo' abbattere
	var every := ["zombie", "ghoul", "skeleton", "skel_archer", "wolf", "spider", "cultist", "wraith", "bat", "crow", "harpy", "gargoyle", "knight_fallen"]
	for kind: String in every:
		check(sk._stand_has(kind), "figura in piedi: " + kind)
	for kind: String in every:
		await put(m, base)
		var up := 2.4 if kind in ["bat", "crow", "harpy"] else 0.0
		var f := p.add_foe(kind, base + (3.6 if kind == "spider" else 6.0), up)
		f["home"] = up
		if kind == "bat" or kind == "crow":
			f["vx"] = -3.5
		var maxhp := float(f["max"])
		var dealt := float(f["dmg"])
		var struck := false
		for i in 1500:
			if not p.foes.has(f):
				f = p.add_foe(kind, p.x + 6.0, up)
				f["home"] = up
				f["vx"] = -3.5
			pl.hp = pl.max_hp
			var had := pl.hp
			steps(p, 1)
			if pl.hp < had:
				struck = true
				break
		check(struck, "%s: colpisce chi resta fermo (vita %d, danno %.0f)" % [kind, int(maxhp), dealt])
		await put(m, base)
		f = p.add_foe(kind, base + 3.2, up)
		f["state"] = "perch" if kind == "gargoyle" else "idle"
		f["home"] = up
		var before: int = p.earned
		var tries := 0
		while p.foes.has(f) and tries < 3000:
			pl.inv = 5.0
			pl.st = pl.max_st
			var to := Vector2(float(f["x"]), float(f["h"]) + 0.9) - Vector2(p.x, p.h + 1.15)
			steps(p, 1, {"attack": true, "aim": to.normalized(), "dir": signf(to.x) if absf(to.x) > 6.0 else 0.0})
			tries += 1
		check(not p.foes.has(f) and p.earned > before, "%s: si abbatte con l'arma (%.1f s senza limiti di stamina)" % [kind, tries * DT])

	# --- morte come nel resto del gioco: anime a terra, si riparte dal falo', si riprendono
	await put(m, base + 6.0)
	p.checkpoint = base
	pl.souls = 500
	pl.flasks = 0
	pl.inv = 0.0
	p.strike_hero(pl.max_hp * 20.0, 1.0)
	check(p.over == "dead" and pl.souls == 0 and not p.stain.is_empty() and m.side_road != null and m.state == "play", "cadendo le istanti restano a terra")
	var where := float(p.stain.get("x", 0.0))
	steps(p, int(SidePlay.DEATH_TIME / DT) + 4)
	check(p.over == "" and absf(p.x - base) < 0.5 and pl.hp == pl.max_hp and pl.flasks == pl.max_flasks, "si rinasce al falo', con energia e fiale")
	p.x = where
	p.h = 0.0
	steps(p, 2)
	check(pl.souls == 500 and p.stain.is_empty(), "tornando sul posto le istanti si riprendono")
	await put(m, base)
	m.game_over(false)
	check(m.side_road != null and p.over == "dead", "un colpo mortale del mondo non esce dalla modalita'")

	# --- falo' lungo la via
	var save: Dictionary = p.fires[1]
	await put(m, float(save["x"]) - 3.0)
	pl.flasks = 0
	steps(p, 60, {"dir": 1.0})
	check(save["lit"] and p.checkpoint == save["x"] and pl.flasks == 0, "il primo falo' salva ma non ridà le fiale")
	var fire: Dictionary = p.fires[2]
	await put(m, float(fire["x"]) - 3.0)
	pl.hp = 5.0
	pl.flasks = 0
	steps(p, 60, {"dir": 1.0})
	check(fire["lit"] and p.checkpoint == fire["x"] and pl.hp == pl.max_hp and pl.flasks == pl.max_flasks, "il falo' si accende, ristora e salva il punto")
	await shot(m, "falo_acceso")

	# --- ostacoli e urne
	for kind: String in ["tomb", "wall", "pit"]:
		var found := p.blocks.filter(func(b): return b["kind"] == kind)
		if found.is_empty():
			continue
		var b: Dictionary = found[0]
		await put(m, float(b["a"]) - 3.0)
		var full := pl.hp
		for i in 90:
			steps(p, 1, {"dir": 1.0})
			if pl.hp < full:
				break
		if kind == "pit":
			check(pl.hp < full and p.x < float(b["a"]), "nella fossa si perde energia e si torna sul bordo")
		else:
			check(p.x <= float(b["a"]) - 0.2, "%s ferma chi cammina" % kind)
		await put(m, float(b["a"]) - 1.5)
		var healthy := pl.hp
		steps(p, 1, {"jump": true, "dir": 1.0})
		for i in 130:
			steps(p, 1, {"dir": 1.0})
			if p.x > float(b["b"]) + 0.8:
				break
		check(p.x > float(b["b"]) and pl.hp == healthy, "%s si supera saltando" % kind)
	var u: Dictionary = p.urns[0]
	await put(m, float(u["x"]) - 2.0)
	steps(p, 90, {"attack": true})
	check(not p.urns.has(u), "l'urna colpita si rompe")

	# --- l'ultimo custode chiude la strada finche' sta in piedi
	await put(m, p.length - 30.0)
	var guard := p.add_foe("knight_fallen", p.length - 6.0)
	guard["meeting"] = 999
	guard["last"] = true
	for i in 500:
		pl.inv = 5.0
		steps(p, 1, {"dir": 1.0})
	check(p.over == "" and p.x <= p.length - 4.9 and not p.boss_foe().is_empty(), "l'ultimo custode sbarra l'arrivo")
	p.hurt_foe(guard, 99999.0, true)

	# --- immagini di gioco
	await put(m, base, 90)
	p.add_foe("zombie", base + 4.5)["state"] = "idle"
	p.add_foe("skeleton", base + 7.0)
	p.add_foe("bat", base + 5.5, 2.8)["vx"] = 0.0
	p.add_foe("cultist", base + 10.0)
	steps(p, 20, {"attack": true, "up": 1.0, "dir": 1.0})
	await shot(m, "2_mischia")
	await put(m, base)
	p.add_foe("wraith", base + 5.0)
	p.add_foe("wolf", base - 5.0)
	p.add_foe("harpy", base + 7.0, 3.4)
	p.add_foe("ghoul", base + 8.5)
	p.add_foe("spider", base + 3.0)
	steps(p, 14)
	await shot(m, "3_branco")
	var tombs := p.blocks.filter(func(b): return b["kind"] == "tomb")
	await put(m, float(tombs[0]["a"]) - 5.0, 90)
	p.add_foe("gargoyle", (float(tombs[0]["a"]) + float(tombs[0]["b"])) * 0.5, 1.05)
	p.add_foe("skel_archer", float(tombs[0]["b"]) + 4.0)
	p.add_foe("crow", float(tombs[0]["b"]) + 2.0, 3.0)["vx"] = 0.0
	steps(p, 6)
	await shot(m, "4_gargoyle")
	await put(m, p.length * 0.5, 120)
	var k := p.add_foe("knight_fallen", p.x + 6.0)
	k["meeting"] = 905
	steps(p, 40)
	await shot(m, "5_cavaliere")

	# --- tutta la via con gli incontri veri: nessun punto in cui si resta bloccati
	await put(m, p.start_x)
	p.quiet = false
	p.knights_down.clear()
	var appeared := {}
	var stuck := 0.0
	var last := p.x
	var picture := 6
	var marks := [0.2, 0.45, 0.72, 0.92]
	var game_steps := 0
	for i in 90000:
		if m.side_road == null or p.over == "won":
			break
		pl.inv = 5.0
		var inp := {"dir": 1.0, "attack": true}
		for b: Dictionary in p.blocks:
			var edge := float(b["a"]) - p.x
			if edge > -0.1 and edge < 1.15 and p.grounded:
				inp["jump"] = true
		# i cavalieri vanno abbattuti: nella corsa li si finisce, la prova non misura la bravura
		var boss: Dictionary = p.boss_foe()
		if not boss.is_empty() and i % 20 == 0:
			p.hurt_foe(boss, 60.0, false)
		steps(p, 1, inp)
		game_steps += 1
		for f: Dictionary in p.foes:
			appeared[f["kind"]] = true
		if i % 900 == 899:
			if p.x - last < 3.0 and p.boss_foe().is_empty():
				stuck = p.x
				break
			last = p.x
		if not marks.is_empty() and p.part_at(p.x) > float(marks[0]):
			marks.pop_front()
			road.cam_ready = false
			m.ensure_area(m.player.position, 2)
			await frames(m, 90)
			await shot(m, "%d_corsa" % picture)
			picture += 1
		elif i % 20 == 0:
			await frames(m, 1)
	check(stuck == 0.0 and (m.side_road == null or p.over == "won"), "si percorre tutta la via (x=%.0f di %.0f%s)" % [p.x, p.length, ", fermo a %.0f" % stuck if stuck > 0.0 else ""])
	check(appeared.size() >= 12, "lungo la via compaiono %d tipi di nemico: %s" % [appeared.size(), str(appeared.keys())])
	print("LATO   solo camminando e colpendo senza fermarsi: %.1f minuti di gioco" % (game_steps * DT / 60.0))
	if m.side_road != null:
		steps(p, 200)
	# cio' che l'uscita restituisce si misura subito: dopo la protezione i mostri del posto possono colpire
	await frames(m, 1)
	var at_exit := pl.hp
	var spot := pl.position
	var flasks_exit := pl.flasks
	await frames(m, 59)
	check(m.side_road == null and not m.side_scroll_active, "arrivati in fondo si torna al gioco")
	print("LATO   uscita: distanza %.0f, energia %.1f (era %.1f), fiale %d (erano %d)" % [spot.distance_to(home), at_exit, hp_before, flasks_exit, flasks_before])
	check(spot.distance_to(home) < 32.0 and absf(at_exit - hp_before) < 4.0 and flasks_exit == flasks_before, "dov'era, con energia e fiale di prima")
	check(absf(cam.rotation_degrees.y) < 0.5 and absf(cam.rotation_degrees.x + 90.0) < 3.0, "la camera torna dall'alto")

	# --- dal menu debug, in tempo reale, coi tasti veri
	m.state = "play"
	m._debug_build_list()
	m._debug_activate_mode("side_scroll")
	await frames(m, 90)
	check(m.side_road != null, "si avvia dal menu debug")
	if m.side_road != null:
		var q: SidePlay = m.side_road.play
		q.quiet = true
		var x0 := q.x
		Input.action_press("move_right")
		await frames(m, 30)
		Input.action_press("attack")
		var fired := false
		for i in 30:
			await frames(m, 1)
			fired = fired or not q.shots.is_empty() or pl.atk_cd > 0.0
		Input.action_release("attack")
		Input.action_press("dash")
		var rolled := false
		for i in 20:
			await frames(m, 1)
			rolled = rolled or q.rolling()
		for a in ["move_right", "dash"]:
			Input.action_release(a)
		check(q.x > x0 + 0.8 and fired and rolled, "coi tasti veri si cammina, si colpisce e si schiva")
		var esc := InputEventKey.new()
		esc.keycode = KEY_ESCAPE
		esc.pressed = true
		Input.parse_input_event(esc)
		await frames(m, 60)
		check(m.side_road == null, "ESC chiude la modalita'")
	_end(m)


## (--siderun --lineup) tutti i nemici nella vista dall'alto vera: stessa camera, luce, materiale e maglie del gioco
const LINEUP := ["skeleton", "skel_archer", "zombie", "ghoul", "spider", "bat", "gargoyle", "ooze", "cultist", "wraith", "rat", "imp",
		"wisp", "toad", "wolf", "goblin", "goblin_archer", "goblin_shaman", "kobold", "orc", "troll", "ogre", "harpy", "lizardman",
		"knight_fallen", "reaper", "summoner", "abomination", "frost_mage", "berserker", "plague_doc", "vampire"]


## lo stormo giocato da un automa mediocre: la bolla corregge la mira ogni tanto, Kilgore si scansa tardi
static func _stormo(m) -> void:
	m.persist.erase("stormo")
	check(m.side_run_start(), "la modalita' parte")
	var road: SideRoad = m.side_road
	road.frozen = true
	var p: SidePlay = road.play
	p.use_auto = true
	var st: Stormo = p.stormo
	await put(m, st.start_x() - 6.0, 30)
	await frames(m, 20)
	p.quiet = false
	steps(p, 20)
	await shot(m, "stormo_0")
	var ticks := 0
	var think := 0
	var pictures := 0
	var most_things := 0
	var begun := false
	while st.state != "done" and ticks < 60 * 420:
		var dir := 0.0
		var jump := false
		if st.state == "":
			dir = 1.0
		else:
			begun = true
			think -= 1
			if think <= 0:
				var best := 1e9
				for f: Dictionary in st.foes:
					var d: float = (f["at"] as Vector2).distance_to(st.bubble)
					if st.radius >= float(Stormo.KINDS[f["kind"]]["need"]) and d < best:
						best = d
						p.auto_bubble = (f["at"] as Vector2) + Vector2(randf_range(-1.2, 1.2), randf_range(-1.2, 1.2))
						think = 40
			dir = sin(ticks * 0.02)
			for k: Dictionary in st.tears:
				var q: Vector2 = k["at"]
				if q.distance_to(Vector2(p.x, p.h + 1.0)) < 1.7:
					dir = 1.0 if p.x >= q.x else -1.0
					jump = q.y < p.h + 0.8
		steps(p, 1, {"dir": dir, "jump": jump, "hold": true})
		ticks += 1
		most_things = maxi(most_things, st.things.size())
		if p.over != "":
			print("LATO   caduto a %d s, la bolla aveva preso %d" % [ticks / 60, st.eaten])
			steps(p, 200)
		if ticks % 600 == 0:
			print("LATO   t=%d stato=%s presi=%d raggio=%.1f vivi=%d oggetti=%d vita=%d" % [ticks / 60, st.state, st.eaten, st.radius, st.foes.size(), st.things.size(), int(m.player.hp)])
		if begun and ticks % 420 == 300 and pictures < 5:
			pictures += 1
			await frames(m, 8)
			await shot(m, "stormo_%d" % pictures)
		if ticks % 4 == 0:
			await m.get_tree().process_frame
	var under: Array = st.things.filter(func(o): return (o["at"] as Vector2).y < 0.2 or not (o["at"] as Vector2).is_finite())
	check(st.state == "done", "lo stormo si vince (%d s, cadute %d)" % [ticks / 60, p.falls])
	check(most_things > 3 and under.is_empty(), "gli oggetti escono e restano sopra il terreno (%d, %d sprofondati)" % [most_things, under.size()])
	check(bool(m.persist.get("stormo", false)), "non si ripresenta")
	await frames(m, 90)
	steps(p, 120)
	await shot(m, "stormo_fine")
	_end(m)


static func _duel(m) -> void:
	m.persist.erase("duello_pioggia")
	check(m.side_run_start(0.0, Campaign.find("a2_ruota")), "la pista parte")
	var road: SideRoad = m.side_road
	road.frozen = true
	var p: SidePlay = road.play
	p.use_auto = true
	var du: Duello = p.duello
	# l'acqua sta in piano
	var low := 1e9
	var high := -1e9
	for k in range(-12, 13):
		low = minf(low, p.ground_at(du.center + k))
		high = maxf(high, p.ground_at(du.center + k))
	print("LATO   la palude sta a x=%d di %d, dislivello %.2f" % [int(du.center), int(p.length), high - low])
	check(high - low < 0.3, "la palude e' in piano")
	for far: float in [30.0, 16.0, 6.0]:
		await put(m, du.start_x() - far, 30)
		steps(p, 150)
		await shot(m, "duello_arrivo%d" % int(far))
	await put(m, du.start_x() - 3.0, 30)
	steps(p, 90)
	p.quiet = false
	m.player.max_mana = 100.0
	var ticks := 0
	while du.state == "" and ticks < 600:
		steps(p, 1, {"dir": 1.0})
		ticks += 1
	check(du.state != "", "il duello comincia")
	if OS.get_cmdline_user_args().has("--coinscatti"):      # solo le scritte da sala giochi: round perfetto, colpi di fila, sfida persa
		for k in 60 * 16:
			if k == 200:
				du.rival.chain = 4
				du.rival.chain_at = du.clock
			if k == 215:
				await shot(m, "duello_hits")
			if k == 240:
				du.hero.hp = du.hero.max_hp
				du._knock_out(du.rival)
			if k == 600:
				du.rival.wins = 1
				du.hero.hp = 5.0
				du._knock_out(du.hero)
			steps(p, 1)
			await m.get_tree().process_frame
		print("COINOP dopo la sconfitta: round ", du.round_n, " vittorie ", du.hero.wins, "-", du.rival.wins, " stato ", du.state)
		m.get_tree().quit()
		return
	steps(p, 20)
	await shot(m, "duello_attacco")
	# prima le figure: ogni mossa fermata a meta', per guardarla
	var scenes := [["guardia", "", 0.0, "dardo"], ["bastone", "bastone", 0.19, "dardo"], ["montante", "montante", 0.15, "dardo"], ["calcio", "calcio", 0.17, "dardo"],
			["scivola", "scivola", 0.25, "dardo"], ["dardo", "dardo", 0.22, "dardo"], ["nova", "nova", 0.33, "nova"], ["fulmine", "fulmine", 0.29, "fulmine"], ["gelo", "gelo", 0.3, "gelo"]]
	for row: Array in scenes:
		du.round_n = 1
		du._new_round()
		steps(p, 60)
		du.hero.x = du.center - 1.0
		du.rival.x = du.center + 0.6 if row[1] != "dardo" else du.center + 3.5
		du.ai["think"] = 99.0
		du.ai["go"] = 0.0
		m.player.spells = [row[3], "scudo"]
		m.player.mana = 100.0
		steps(p, 30)
		if row[1] != "":
			if row[1] == row[3]:
				du._spell(0)
			else:
				du._start_move(du.hero, row[1])
			var n := 0
			while n < 90 and (du.hero.move == row[1] and du.hero.t < float(row[2])):
				steps(p, 1)
				n += 1
			steps(p, 2)
		await shot(m, "duello_%s" % row[0])
		# il primo piano dei due, per controllare le pose
		var cam: Camera3D = m.skin.cam
		var mid := cam.unproject_position(du.view.at((du.hero.x + du.rival.x) * 0.5, 1.2))
		var whole: Image = m.get_viewport().get_texture().get_image()
		var scale := Vector2(whole.get_size()) / Vector2(m.skin.vp.size)
		var c := Vector2i(mid * scale)
		whole.get_region(Rect2i(c - Vector2i(220, 130), Vector2i(440, 260))).save_png("user://vicino_duello_%s.png" % row[0])
	for r in [2, 3]:
		du.round_n = r
		du._new_round()
		du.view.flash = 0.0
		steps(p, 100)
		du.view.flash = 0.0
		await shot(m, "duello_round%d" % r)
	for kind: String in ["auto", "distributori"]:
		du.round_n = 1
		du._new_round()
		steps(p, 60)
		du.ai["think"] = 99.0
		du._summon(kind)
		steps(p, 36 if kind == "auto" else 40)
		await shot(m, "duello_%s" % kind)
	# poi una partita vera, a tasti a caso
	du.round_n = 1
	du.hero.wins = 0
	du.rival.wins = 0
	du._new_round()
	m.player.spells = ["dardo", "fulmine"]
	du.stats = {"moves": {}, "hits": 0}
	ticks = 0
	var hold := {}
	var rounds := 0
	var last := ""
	var bad := false
	var finale_shot := false
	while du.state != "done" and ticks < 60 * 120:
		if ticks % 8 == 0:
			var far := absf(du.rival.x - du.hero.x) > 1.8
			var r := randf()
			hold = {"dir": signf(du.rival.x - du.hero.x) if far and randf() < 0.7 else 0.0}
			if r < 0.24:
				hold["punch"] = true
			elif r < 0.4:
				hold["kick"] = true
			elif r < 0.47:
				hold["punch"] = true
				hold["down"] = 1.0
			elif r < 0.52:
				hold["jump"] = true
			elif r < 0.56:
				hold["kick"] = true
				hold["down"] = 1.0
			elif r < 0.61:
				hold["punch"] = true
				hold["kick"] = true
			elif r < 0.68:
				hold["block"] = true
			elif r < 0.78:
				hold["spell%d" % (1 + randi() % 2)] = true
			hold["chrono"] = true
		var inp := hold.duplicate()
		if ticks % 8 != 0:
			for k in ["punch", "kick", "jump", "spell1", "spell2"]:
				inp.erase(k)
		steps(p, 1, inp)
		ticks += 1
		if du.state != last:
			if du.state == "ko":
				rounds += 1
				print("LATO   round finito a %d s: kilgore %d (vinti %d), pioggia %d (vinti %d)" % [ticks / 60, int(du.hero.hp), du.hero.wins, int(du.rival.hp), du.rival.wins])
			last = du.state
		if du.state != "done" and not (is_finite(du.hero.x) and is_finite(du.hero.h) and is_finite(du.rival.x) and is_finite(du.rival.h)):
			bad = true
		if du.state == "finale" and du.t > 2.2 and not finale_shot:
			finale_shot = true
			await shot(m, "duello_finale")
		if ticks % 4 == 0:
			await m.get_tree().process_frame
	check(not bad, "posizioni sempre valide")
	print("LATO   colpi %d, round %d, mosse %s" % [int(du.stats["hits"]), rounds, du.stats["moves"]])
	print("LATO   a tasti a caso: %s" % ("VINCE" if du.state == "done" else "non vince in due minuti"))
	if du.state != "done":
		await _attento(m, p, du)
	check(bool(m.persist.get("duello_pioggia", false)), "non si ripresenta")
	steps(p, 120)
	await shot(m, "duello_dopo")
	for far: float in [55.0, 35.0]:
		await put(m, p.length - far, 30)
		steps(p, 30)
		await shot(m, "duello_fondo%d" % int(far))
	_end(m)


static func _lineup(m) -> void:
	var sk: W3DSkin = m.skin
	m.persist["bosses"]["boss_jailer"] = true
	var at: Vector2 = m.cell_pos(m.free_near(m.SEEDS[0] + Vector2i(0, 9)))
	m.player.position = at
	m.ensure_area(at, 3)
	m.player.cam.reset_smoothing()
	await frames(m, 200)
	(m.skin as W3DSkin)._stream(true)
	await frames(m, 120)
	for list in [m.enemies, m.villagers, m.critters, m.allies]:
		for e in list.duplicate():
			list.erase(e)
			e.queue_free()
	m.state = "play"
	await frames(m, 10)
	var here: Vector2 = m.player.position / Game.TS
	var spots: Array = []
	for i in LINEUP.size():
		var cell := here + Vector2((i % 8 - 3.5) * 2.5, (i / 8 - 1.5) * 2.7 + (1.7 if i / 8 >= 2 else -1.7))
		var node := sk._make_td(LINEUP[i])
		node.position = Vector3(cell.x, 0.0, cell.y)
		node.rotation.y = PI      # girati verso il basso dello schermo, come quando ti vengono incontro da sopra
		spots.append(cell)
	m.msg_t = 0.0
	m.hud.visible = false
	await frames(m, 90)
	m.msg_t = 0.0
	await RenderingServer.frame_post_draw
	var img: Image = m.get_viewport().get_texture().get_image()
	img.save_png("user://strada_schiera.png")
	var scale := float(img.get_width()) / float(sk.vp.size.x)
	var listing := ""
	for i in LINEUP.size():
		var c: Vector2 = spots[i]
		var q: Vector2 = sk.cam.unproject_position(Vector3(c.x, sk.elev_at(c.x, c.y) + 0.5, c.y)) * scale
		listing += "%s %d %d
" % [LINEUP[i], int(q.x), int(q.y)]
	var f := FileAccess.open("user://schiera.txt", FileAccess.WRITE)
	f.store_string(listing)
	f.close()
	_end(m)


## (--siderun --sideflyers) le creature volanti in gioco, in tre momenti del battito e nei due versi
static func _flyers(m) -> void:
	m.side_run_start()
	var road: SideRoad = m.side_road
	road.frozen = true
	var p: SidePlay = road.play
	p.use_auto = true
	var base := clear_spot(p, 40.0)
	await put(m, base, 220)
	var made: Array = []
	var spots := {"bat": -4.4, "crow": -0.8, "harpy": 3.8, "gargoyle": 8.6}
	for kind: String in spots:
		var f := p.add_foe(kind, base + float(spots[kind]), 2.0)
		f["state"] = "idle"
		made.append(f)
	var n := 0
	for pose in [[-1.0, -0.35], [-1.0, 0.4], [-1.0, 1.15], [1.0, 0.0]]:
		for f: Dictionary in made:
			f["face"] = pose[0]
			var rate: float = {"bat": 15.0, "crow": 10.0, "harpy": 8.0, "gargoyle": 7.0}[f["kind"]]
			# il momento del battito in cui l'ala sta all'angolo voluto
			f["life"] = asin(clampf((0.4 - float(pose[1])) / 0.75, -1.0, 1.0)) / rate + TAU / rate
			p._pose_foe(f)
		p._place_hero()
		await shot(m, "volanti_%d" % n)
		n += 1
	_end(m)


## (--siderun --sidefaces) i nemici dello scorrimento in fila, in gioco, per confrontare le figure
static func _faces(m) -> void:
	m.side_run_start()
	var road: SideRoad = m.side_road
	road.frozen = true
	var p: SidePlay = road.play
	p.use_auto = true
	var sk: W3DSkin = m.skin
	var base := clear_spot(p, 40.0)
	var rows := [["zombie", "ghoul", "skeleton", "skel_archer", "cultist", "knight_fallen"], ["wolf", "spider", "wraith", "bat", "harpy", "gargoyle"]]
	for r_ in 2:
		await put(m, base, 220 if r_ == 0 else 10)
		var i := 0
		for kind: String in rows[r_]:
			var f := p.add_foe(kind, base - 6.5 + i * 2.7 + (1.6 if i >= 2 else 0.0), 1.6 if kind in ["bat", "harpy"] else 0.0)
			f["state"] = "idle"
			f["face"] = -1.0
			p._pose_foe(f)
			i += 1
		p._place_hero()
		await shot(m, "facce_%d" % r_)
	_end(m)


## (--siderun --sidewalk) a velocita' vera: il mondo fa in tempo a costruirsi davanti a Kilgore?
static func _real_walk(m) -> void:
	var t0 := Time.get_ticks_msec()
	m.side_run_start()
	await frames(m, 1)
	print("LATO   avvio: ", Time.get_ticks_msec() - t0, " ms")
	var p: SidePlay = m.side_road.play
	p.quiet = true
	p.use_auto = true
	p.auto = {"dir": 1.0}
	var sk: W3DSkin = m.skin
	var mark := Time.get_ticks_msec()
	var n := 0
	var worst := 0.0
	var last := Time.get_ticks_msec()
	while m.side_road != null and p.x < p.length - 8.0 and n < 90:
		await m.get_tree().process_frame
		var now := Time.get_ticks_msec()
		worst = maxf(worst, now - last)
		last = now
		p.auto = {"dir": 1.0}
		for b: Dictionary in p.blocks:
			var edge := float(b["a"]) - p.x
			if edge > -0.1 and edge < 1.15 and p.grounded:
				p.auto["jump"] = true
		if now - mark > 5000:
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_png("user://strada_vera_%02d.png" % n)
			var seen: int = await _hero_pixels(m)
			if seen < 300:      # un elemento di scena che gli passa davanti va bene: qui si cerca chi sparisce
				errors.append("Kilgore non si vede a x=%.0f" % p.x)
			print("LATO   scatto %d: Kilgore visibile in %d punti" % [n, seen])
			print("LATO   scatto %d a x=%.0f, blocchi in coda %d, fotogramma peggiore %d ms" % [n, p.x, sk.jobs.size(), int(worst)])
			worst = 0.0
			last = Time.get_ticks_msec()
			mark = last
			n += 1
	_end(m)


## quanti punti dello schermo cambiano se si nasconde Kilgore: zero = e' coperto o non viene disegnato
static func _hero_pixels(m) -> int:
	var road: SideRoad = m.side_road
	var sk: W3DSkin = m.skin
	road.frozen = true
	m.player.spr.visible = true      # un lampeggio dopo un colpo non conta
	await frames(m, 100)
	await RenderingServer.frame_post_draw
	var shown: Image = m.get_viewport().get_texture().get_image()
	var meshes: Array = []
	var stack: Array = [(sk.dyn[m.player.get_instance_id()] as Dictionary)["node"]]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		stack.append_array(node.get_children())
		if node is GeometryInstance3D:
			meshes.append(node)
	for mi: GeometryInstance3D in meshes:
		mi.layers = 0
	await frames(m, 3)
	await RenderingServer.frame_post_draw
	var hidden: Image = m.get_viewport().get_texture().get_image()
	for mi: GeometryInstance3D in meshes:
		mi.layers = 1
	var scale := float(shown.get_width()) / float(sk.vp.size.x)
	var chest: Vector2 = sk.cam.unproject_position(road.play.eye_pos(road.play.x, road.play.h + 1.1)) * scale
	var count := 0
	for py in range(int(chest.y) - 70, int(chest.y) + 71):
		for px in range(int(chest.x) - 55, int(chest.x) + 56):
			if px >= 0 and py >= 0 and px < shown.get_width() and py < shown.get_height():
				var a := shown.get_pixel(px, py)
				var b := hidden.get_pixel(px, py)
				if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.12:
					count += 1
	road.frozen = false
	return count


## (--siderun --sideslope) nel tratto piu' ripido: le figure devono restare dritte e intere
static func _slope(m) -> void:
	m.side_run_start()
	var road: SideRoad = m.side_road
	road.frozen = true
	var p: SidePlay = road.play
	p.use_auto = true
	var sk: W3DSkin = m.skin
	var best := p.start_x
	var steep := 0.0
	var at := p.start_x + 10.0
	while at < p.length - 14.0:
		var a := p.cell(at - 0.8)
		var b := p.cell(at + 0.8)
		var g := absf(sk.elev_at(b.x, b.y) - sk.elev_at(a.x, a.y)) / 1.6
		if g > steep and p._straight(at):
			steep = g
			best = at
		at += 0.5
	print("LATO tratto piu' ripido a x=%.1f, pendenza %.2f" % [best, steep])
	var total := 0
	var steepish := 0
	var q := p.start_x
	while q < p.length - 1.0:
		total += 1
		if not p.flat(q, 0.6):
			steepish += 1
		q += 1.0
	print("LATO   strada non in piano: %d celle su %d" % [steepish, total])
	await put(m, best, 250)
	for row in [["zombie", 2.6], ["skeleton_archer", -2.6], ["toad", 4.8]]:
		var kind: String = "skel_archer" if row[0] == "skeleton_archer" else row[0]
		var f := p.add_foe(kind, best + float(row[1]))
		f["state"] = "idle"
		p._pose_foe(f)
	p._place_hero()
	await shot(m, "pendio")
	var bad: Array = []
	var hero_node: Node3D = (sk.dyn[m.player.get_instance_id()] as Dictionary)["node"]
	var figures: Array = [["Kilgore", hero_node, p.x, p.h]]
	for f: Dictionary in p.foes:
		figures.append([f["kind"], f["node"], float(f["x"]), float(f["h"])])
	for fig: Array in figures:
		var node: Node3D = fig[1]
		var want: float = p.eye_pos(fig[2], fig[3]).y
		if absf(node.position.y - want) > 0.08:
			bad.append("%s a quota %.2f invece di %.2f" % [fig[0], node.position.y, want])
		var stack: Array = [node]
		while not stack.is_empty():
			var n_: Node = stack.pop_back()
			stack.append_array(n_.get_children())
			if n_ is GeometryInstance3D:
				var mt: ShaderMaterial = (n_ as GeometryInstance3D).material_override
				if mt == null or float(mt.get_shader_parameter("ground_follow")) != 0.0:
					bad.append(str(fig[0]) + " segue ancora il terreno vertice per vertice")
					break
	check(bad.is_empty(), "sul pendio le figure sono rigide e alla quota giusta (%d controllate) %s" % [figures.size(), str(bad)])
	# un tiro orizzontale sopra il pendio, in discesa: la sua quota vera non deve cambiare
	var down := 1.0 if p.ground_at(best + 6.0) < p.ground_at(best - 6.0) else -1.0
	await put(m, best, 10)
	p.face = down
	p._add_shot(Vector2(down, 0.0), 200.0, 1.0, 2.0, 9, 0.0, Color(0.7, 0.45, 1.0, 0.2), "orb")
	var heights: Array = []
	var grounds: Array = []
	var trail: Array = []
	var one: Dictionary = p.shots.back()
	for i in 36:
		p._update_shots(DT)
		if not p.shots.has(one):
			break
		var node_at: Vector3 = (one["node"] as Node3D).position
		heights.append(node_at.y)
		grounds.append(p.ground_at((one["p"] as Vector2).x))
		if i % 6 == 0:
			var dot := p._cube_node(Vector3(0.22, 0.22, 0.22), Color(1.0, 0.9, 0.3, 0.05))
			dot.position = node_at
			trail.append(dot)
	var fell: float = float(grounds.front()) - float(grounds.back())
	check(heights.size() > 10 and absf(float(heights.max()) - float(heights.min())) < 0.02,
			"il tiro va dritto: in %d passi il terreno scende di %.2f, la sua quota cambia di %.3f" % [heights.size(), fell, float(heights.max()) - float(heights.min())])
	await shot(m, "pendio_tiro")
	var img: Image = m.get_viewport().get_texture().get_image()
	var scale := float(img.get_width()) / float(sk.vp.size.x)
	var mid: Vector2 = sk.cam.unproject_position(p.eye_pos(p.x + 1.0, 1.2)) * scale
	var cut := img.get_region(Rect2i(int(mid.x) - 330, int(mid.y) - 170, 660, 300))
	cut.resize(1320, 600, Image.INTERPOLATE_NEAREST)
	cut.save_png("user://strada_pendio_vicino.png")
	_end(m)


## (--siderun --sidesolid) lungo tutta la via: Kilgore passa dentro qualcosa di solido? esce dalla strada disegnata?
static func _solid(m) -> void:
	m.side_run_start()
	var road: SideRoad = m.side_road
	road.frozen = true
	var p: SidePlay = road.play
	p.use_auto = true
	var sk: W3DSkin = m.skin
	var hits: Array = []
	var off: Array = []
	var at := p.start_x
	while at < p.length - 2.0:
		await put(m, at, 0)
		m.ensure_area(m.player.position, 2)
		await frames(m, 20)
		var wait := 0
		while not sk.jobs.is_empty() and wait < 400:
			await frames(m, 1)
			wait += 1
		var q := at
		while q < minf(at + 8.0, p.length - 2.0):
			var c := p.cell(q)
			if sk._gcol_hit(c, 0.3) or sk._blocked(c - sk.world_off, 0.3):
				hits.append(snappedf(q, 0.5))
			var sd: float = sk._game_road_dist(c - sk.world_off)
			if sd > 0.6 and not sk._road_hidden(Vector2i(c.floor())):
				off.append(snappedf(q, 0.5))
			q += 0.5
		at += 8.0
	print("LATO   dentro un ostacolo: ", _spans(hits))
	print("LATO   fuori dalla strada disegnata: ", _spans(off))
	check(hits.is_empty(), "lungo la via non si attraversa niente di solido")
	_end(m)


static func _spans(list: Array) -> Array:
	var out: Array = []
	for q: float in list:
		if not out.is_empty() and q - float(out.back()[1]) <= 1.0:
			out.back()[1] = q
		else:
			out.append([q, q])
	return out


## (--siderun --sidespin) nel mondo, dall'alto e in prima persona: le figure restano in piedi e non girano su se stesse
static func _spin(m) -> void:
	var sk: W3DSkin = m.skin
	Story.flags(m)[W3DCine.FLAG] = true      # niente cinematica dell'ufo nel mezzo della prova
	m.persist["bosses"]["boss_jailer"] = true
	var at: Vector2 = m.cell_pos(m.free_near(m.SEEDS[0] + Vector2i(0, 9)))
	m.player.position = at
	m.ensure_area(at, 3)
	m.player.cam.reset_smoothing()
	await frames(m, 200)
	for i in 8:
		var e: Enemy = m.spawn_enemy(["skeleton", "zombie", "wolf", "orc", "cultist", "spider", "goblin", "bat"][i], at + Vector2.from_angle(TAU * i / 8.0) * 90.0)
		e.awake = true
	for view in ["alto", "prima persona"]:
		if view == "prima persona":
			sk.fpv_set(true)
		var lowest := 1.0
		var biggest := 0.0
		var count := 0
		var before := {}
		for n in 150:
			m.player.inv = 5.0
			m.player.hp = m.player.max_hp
			m.state = "play"
			await frames(m, 1)
			for id in sk.dyn:
				var node: Node = (sk.dyn[id] as Dictionary)["node"]
				if not node is SideRigs.Rig:
					continue
				var rig: SideRigs.Rig = node
				var now: Basis = rig.holder.global_transform.basis.orthonormalized()
				lowest = minf(lowest, now.y.y)
				if before.has(id) and n > 20:
					biggest = maxf(biggest, rad_to_deg((before[id] as Basis).y.angle_to(now.y)))
				before[id] = now
				count += 1
		check(count > 0 and lowest > 0.9, "%s: le figure restano in piedi (verticale minima %.2f su %d controlli)" % [view, lowest, count])
		check(biggest < 25.0, "%s: nessuna si ribalta fra un fotogramma e l'altro (massimo %.1f gradi)" % [view, biggest])
		await shot_top(m, "giro_" + view.replace(" ", "_"))
	sk.fpv_set(false)
	_end(m)


static func shot_top(m, name: String) -> void:
	await frames(m, 6)
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://strada_%s.png" % name)


static func _end(m) -> void:
	print("LATO ESITO=", "OK" if errors.is_empty() else "ERRORI " + str(errors.size()))
	m.get_tree().quit()


## un giocatore attento: para all'ultimo istante, si toglie da colonne e lame, poi punisce
static func _attento(m, p: SidePlay, du: Duello) -> void:
	du.round_n = 1
	du.hero.wins = 0
	du.rival.wins = 0
	du.hero.power = 0.0
	du._new_round()
	var ticks := 0
	var last := ""
	var press := 0
	while du.state != "done" and ticks < 60 * 600:
		var h: Duello.Fighter = du.hero
		var f: Duello.Fighter = du.rival
		var d := absf(f.x - h.x)
		var way := signf(f.x - h.x)
		var inp := {}
		var danger := false
		if f.move != "" and Duello.MOVES[f.move].has("hit") and d < 2.8:
			for w: Array in Duello.MOVES[f.move]["hit"]:
				if float(w[0]) - f.t < 0.1 and f.t < float(w[1]):
					danger = true
		var flee := 0.0
		for c: Dictionary in du.columns:
			if not c["done"] and absf(float(c["x"]) - h.x) < 1.3:
				flee = 1.0 if h.x >= float(c["x"]) else -1.0
		for b: Dictionary in du.blades:
			if float(b["stuck"]) < 0.0 and absf(float(b["x"]) - h.x) < 0.6:
				flee = 1.0 if h.x >= float(b["x"]) else -1.0
		if flee != 0.0:
			if absf(h.x + flee * 1.5 - du.center) > Duello.HALF:
				flee = -flee
			inp = {"dir": flee}
		elif danger:
			inp = {"block": true}
		elif d > 1.7:
			inp = {"dir": way}
			if d > 4.0 and ticks % 40 == 0:
				inp["spell1"] = true
		elif ticks % 8 == 0:
			press += 1
			inp = {"punch": true}
			if press % 7 == 0:
				inp["kick"] = true
		inp["chrono"] = true
		steps(p, 1, inp)
		ticks += 1
		if du.state != last:
			if du.state == "ko":
				print("LATO   attento, round a %d s: kilgore %d (vinti %d), pioggia %d (vinti %d)" % [ticks / 60, int(h.hp), h.wins, int(f.hp), f.wins])
			last = du.state
		if ticks % 4 == 0:
			await m.get_tree().process_frame
	check(du.state == "done", "il giocatore attento vince (%d s)" % (ticks / 60))
