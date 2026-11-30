class_name TrailerDirector
extends RefCounted
## REGISTA DEL TRAILER. Vive solo in una COPIA del progetto (con la sua cartella dei salvataggi): prepara ogni scena,
## la guida coi comandi del gioco e salva i fotogrammi. Va lanciato con --fixed-fps 30:
##   --trailer=<scena> --out=<cartella> [--every=<n>]   (every > 1 = sopralluogo, pochi scatti)

const FPS := 30

static var out_dir := ""
static var every := 1
static var hero_hidden := false
static var show_hud := false
static var exposure := 1.45
static var cam_fn := Callable()       # camera di regia: se c'e', comanda lei (dopo che il gioco ha messo la sua)
static var tick_fn := Callable()      # guida della scena, chiamata a ogni fotogramma
static var gm = null
static var frame_i := 0
static var saved := 0


static func run(m) -> void:
	gm = m
	var shot := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--trailer="):
			shot = a.get_slice("=", 1)
		elif a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--every="):
			every = int(a.get_slice("=", 1))
	DirAccess.make_dir_recursive_absolute(out_dir)
	var waited := 0
	while (m.player == null or m.skin == null or waited < 120) and waited < 3000:
		await m.get_tree().process_frame
		waited += 1
	m.persist["bosses"]["boss_jailer"] = true
	if m.area != "world":
		m._do_change("world")
	m.state = "play"
	RenderingServer.frame_pre_draw.connect(_pre_draw)
	await wait(90)
	await Callable(TrailerDirector, "s_" + shot).call()
	print("TRAILER fatto ", shot, " fotogrammi ", saved)
	m.get_tree().quit()


static func _pre_draw() -> void:
	if gm == null or gm.skin == null:
		return
	if gm.hud != null:
		gm.hud.visible = show_hud
	if gm.ufo != null:
		(gm.ufo as CanvasLayer).visible = false
	var s: W3DSkin = gm.skin
	if s.fpv:      # in soggettiva i cubetti che saltano via riempiono lo schermo
		for boom: Dictionary in s.booms:
			(boom["mi"] as Node3D).visible = false
	if s.env != null:
		s.env.tonemap_exposure = exposure
	if gm.player != null and s.dyn.has(gm.player.get_instance_id()) and hero_hidden:
		((s.dyn[gm.player.get_instance_id()] as Dictionary)["node"] as Node3D).visible = false
	if cam_fn.is_valid():
		cam_fn.call()


## un fotogramma di gioco; l'eroe delle riprese non muore mai e nessun dialogo ferma la scena
static func step() -> void:
	if gm.player != null:
		gm.player.inv = maxf(gm.player.inv, 0.6) if gm.side_road == null else gm.player.inv      # sotto 0,4 il gioco lo fa lampeggiare
		gm.player.hp = gm.player.max_hp
		gm.player.st = gm.player.max_st
		gm.player.mana = gm.player.max_mana
	if gm.state in ["dialog", "dying", "pick"]:
		gm.state = "play"
	gm.msg_t = 0.0
	if tick_fn.is_valid():
		tick_fn.call(frame_i)
	frame_i += 1
	await gm.get_tree().process_frame


static func wait(n: int) -> void:
	for i in n:
		await step()


static func rec(seconds: float, tag := "f") -> void:
	var n := int(round(seconds * FPS))
	for i in n:
		await step()
		if i % every == 0:
			await RenderingServer.frame_post_draw
			var img: Image = gm.get_viewport().get_texture().get_image()
			img.save_jpg("%s/%s_%04d.jpg" % [out_dir, tag, saved], 0.95)
			saved += 1


# ------------------------------------------------------------------ attrezzi
static func sk() -> W3DSkin:
	return gm.skin


static func put_hero(cell: Vector2) -> void:
	gm.player.position = cell * Game.TS
	gm.ensure_area(gm.player.position, 3)
	gm.player.cam.reset_smoothing()


## l'eroe si toglie solo dalla vista: se si spegnesse il personaggio, il mondo smetterebbe di seguirlo
static func hide_hero(on: bool) -> void:
	hero_hidden = on


static func no_enemies() -> void:
	for e in gm.enemies.duplicate():
		if is_instance_valid(e):
			gm.enemies.erase(e)
			e.queue_free()


## il motore scarta cio' che lo shader alza sulle colline se la camera e' bassa: si allargano i riquadri
static func widen(node: Node) -> void:
	for child in node.get_children():
		if child is GeometryInstance3D:
			(child as GeometryInstance3D).extra_cull_margin = maxf((child as GeometryInstance3D).extra_cull_margin, 26.0)
		widen(child)


## camera libera: bersaglio in celle, distanza, altezze sopra il terreno, angolo attorno al bersaglio
static func fly_cam(target: Vector2, dist: float, high: float, angle: float, look_high: float, fov := 40.0, fade := 80.0, curve := 0.003) -> void:
	var s := sk()
	var eye := target + Vector2(sin(angle), cos(angle)) * dist
	var ground := s.elev_at(target.x, target.y)
	var y := maxf(ground + high, s.elev_at(eye.x, eye.y) + 2.5)
	var cam: Camera3D = s.cam
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = fov
	cam.near = 0.3
	cam.far = 220.0
	cam.position = Vector3(eye.x, y, eye.y)
	cam.look_at(Vector3(target.x, ground + look_high, target.y), Vector3.UP)
	s.fade_a = fade
	s._mp("fade_a", fade)
	s._mp("fade_b", fade + 26.0)
	s._mp("curve", curve)
	if frame_i % 6 == 0:
		widen(s.vp)


static func cell_of(v: Vector2i) -> Vector2:
	return Vector2(v) + Vector2(0.5, 0.5)


static func ease_io(k: float) -> float:
	return k * k * (3.0 - 2.0 * k)


# ------------------------------------------------------------------ sopralluogo: i posti belli
static func s_posti() -> void:
	var places := {"villaggio": gm.SEEDS[0], "seme1": gm.SEEDS[1], "seme2": gm.SEEDS[2], "palude": gm.SEEDS[3], "cattedrale": gm.SEEDS[4], "seme5": gm.SEEDS[5], "seme6": gm.SEEDS[6]}
	hide_hero(true)
	for key: String in places:
		var c := cell_of(places[key])
		put_hero(c)
		cam_fn = func(): fly_cam(c, 30.0, 15.0, 0.35, 2.0)
		await wait(220)
		no_enemies()
		await wait(10)
		await RenderingServer.frame_post_draw
		gm.get_viewport().get_texture().get_image().save_jpg("%s/posto_%s.jpg" % [out_dir, key], 0.92)
		print("TRAILER posto ", key, " ", places[key])


static func s_luoghi() -> void:
	for e: Dictionary in gm.landmarks:
		var kind := W3DLandmarks.piece_kind(str(e["n"]))
		if kind in ["cathedral", "windmill", "gallows", "castle", "lighthouse", "bell_tower"] or str(e["n"]).contains("cath"):
			print("TRAILER luogo ", e["n"], " ", kind, " ", e["c"])
	for po: Dictionary in gm.pois:
		print("TRAILER poi ", po["id"], " ", po["type"], " ", po["cell"])


## prova delle schermate: titolo e fine partita
static func s_titoli() -> void:
	show_hud = true
	gm.state = "title"
	for i in 20:
		await gm.get_tree().process_frame
	await RenderingServer.frame_post_draw
	gm.get_viewport().get_texture().get_image().save_png(out_dir + "/titolo.png")
	gm.state = "dying"
	gm.death_t = 0.9
	for i in 3:
		gm.death_t = 0.9
		await gm.get_tree().process_frame
	await RenderingServer.frame_post_draw
	gm.get_viewport().get_texture().get_image().save_png(out_dir + "/gameover.png")


# ------------------------------------------------------------------ 1. il mondo fantasy
static func s_villaggio() -> void:
	var c := cell_of(gm.SEEDS[0])
	hide_hero(true)
	put_hero(c)
	var t0 := [0]
	cam_fn = func():
		var k := ease_io(clampf((frame_i - t0[0]) / 110.0, 0.0, 1.0))
		fly_cam(c + Vector2(0.0, -1.0), lerpf(31.0, 23.0, k), lerpf(15.0, 8.5, k), lerpf(-0.55, -0.12, k), 2.0, 36.0)
	await wait(300)
	no_enemies()
	await wait(5)
	t0[0] = frame_i
	await rec(3.4)


static func s_cattedrale() -> void:
	var c := cell_of(gm.SEEDS[4])
	for e: Dictionary in gm.landmarks:
		if W3DLandmarks.piece_kind(str(e["n"])) == "cathedral":
			c = cell_of(e["c"])
	hide_hero(true)
	put_hero(c + Vector2(0, 14))
	var t0 := [0]
	cam_fn = func():
		var k := ease_io(clampf((frame_i - t0[0]) / 100.0, 0.0, 1.0))
		fly_cam(c + Vector2(15, -2), lerpf(35.0, 28.0, k), lerpf(6.0, 8.0, k), lerpf(-0.25, -0.12, k), lerpf(3.2, 2.4, k), 42.0)
	await wait(330)
	no_enemies()
	await wait(5)
	t0[0] = frame_i
	await rec(3.2)


# ------------------------------------------------------------------ 2. il combattimento dall'alto
static func _brawl(kinds: Array, radius: float, count: int) -> void:
	for i in count:
		var a := TAU * i / count + 0.4
		var at: Vector2 = gm.player.position + Vector2.from_angle(a) * radius * Game.TS * randf_range(0.8, 1.25)
		var e: Enemy = gm.spawn_enemy(str(kinds[i % kinds.size()]), at, 0.55)
		e.awake = true
		e.horde = true


static func _auto_fight(i: int, heavy_every: int) -> void:
	var p: Player = gm.player
	var near: Enemy = gm.nearest_enemy(p.position, 260.0)
	for a in ["move_left", "move_right", "move_up", "move_down", "attack", "heavy", "dash"]:
		Input.action_release(a)
	if near == null:
		return
	var to := near.position - p.position
	p.face = to.normalized()
	p.aim_world = near.position
	if to.length() > 34.0 and not bool(Rpg.FAM[p.weapon()["f"]]["ranged"]):
		Input.action_press("move_right" if to.x > 0.0 else "move_left", clampf(absf(to.x) / to.length(), 0.0, 1.0))
		Input.action_press("move_down" if to.y > 0.0 else "move_up", clampf(absf(to.y) / to.length(), 0.0, 1.0))
	if heavy_every > 0 and i % heavy_every == 0:
		Input.action_press("heavy")
	elif i % 7 < 4:
		Input.action_press("attack")
	if i % 41 == 20:
		Input.action_press("dash")


static func s_battaglia() -> void:
	var c := cell_of(gm.SEEDS[0]) + Vector2(4, 9)
	gm.player.set_class("cavaliere")
	put_hero(cell_of(gm.free_near(Vector2i(c))))
	gm.settings["auto_fire"] = false
	await wait(200)
	no_enemies()
	_brawl(["skeleton", "zombie", "ghoul", "skeleton"], 4.5, 12)
	tick_fn = func(i):
		sk().cam_extra = -10.0
		_auto_fight(i, 34)
	await wait(20)
	await rec(1.6)
	_brawl(["skeleton", "ghoul", "skel_archer"], 5.0, 9)
	await rec(3.0)


# ------------------------------------------------------------------ 2b. in cammino nei biomi: l'eroe percorre una strada
static func s_biomi() -> void:
	gm.player.set_class("cavaliere")
	# (nome, via, da che punto della via)
	for leg in [["villaggio", 2, 0.16], ["bosco", 2, 0.72], ["lapidi", 0, 0.74], ["rovine", 3, 0.80]]:
		var path: Array = gm.road_paths[leg[1]]
		var from := int(path.size() * float(leg[2]))
		var state := {"i": from, "base": frame_i, "spawned": 0}
		tick_fn = Callable()
		for act in ["move_left", "move_right", "move_up", "move_down", "attack", "dash"]:
			Input.action_release(act)
		put_hero(cell_of(path[from]))
		await wait(200)
		no_enemies()
		state["base"] = frame_i
		tick_fn = func(i: int):
			var k: int = i - int(state["base"])
			var pl: Player = gm.player
			sk().cam_extra = -9.0
			for act in ["move_left", "move_right", "move_up", "move_down", "attack"]:
				Input.action_release(act)
			var here: Vector2 = pl.position / Game.TS
			var at: int = state["i"]
			while at < path.size() - 2 and cell_of(path[at]).distance_to(here) < 3.0:
				at += 1
			state["i"] = at
			# un nemico per volta, avanti sulla strada
			if k % 38 == 4 and int(state["spawned"]) < 4:
				var spot: Vector2i = path[mini(path.size() - 1, at + 5)]
				var e: Enemy = gm.spawn_enemy(["skeleton", "ghoul", "wolf", "zombie"][int(state["spawned"])], gm.cell_pos(gm.free_near(spot + Vector2i(1, 0))), 0.3)
				e.awake = true
				e.horde = true
				e.speed *= 0.75
				state["spawned"] = int(state["spawned"]) + 1
			var near: Enemy = gm.nearest_enemy(pl.position, 34.0)
			var dir: Vector2 = (cell_of(path[at]) - here).normalized()
			if near != null:
				pl.face = (near.position - pl.position).normalized()
				pl.aim_world = near.position
				if k % 8 < 4:
					Input.action_press("attack")
			else:
				pl.face = dir
				Input.action_press("move_right" if dir.x > 0.0 else "move_left", clampf(absf(dir.x), 0.0, 1.0))
				Input.action_press("move_down" if dir.y > 0.0 else "move_up", clampf(absf(dir.y), 0.0, 1.0))
		await wait(12)
		await rec(4.0, str(leg[0]))


# ------------------------------------------------------------------ 3. di fianco
static func s_lato() -> void:
	gm.player.set_class("cavaliere")
	gm.side_run_start()
	var road: SideRoad = gm.side_road
	road.frozen = true
	var p: SidePlay = road.play
	p.use_auto = true
	p.quiet = true
	var at := p.start_x + p.length * 0.06
	for b: Dictionary in p.blocks:
		if at > float(b["a"]) - 12.0 and at < float(b["b"]) + 8.0:
			at = float(b["b"]) + 9.0
	p._restart_at(at)
	p._place_hero()
	gm.ensure_area(gm.player.position, 3)
	var state := {"base": 0, "walk": false, "jumps": []}
	var drive := func(_i: int):
		var i: int = frame_i - int(state["base"])
		var target := {}
		var best := 99.0
		for f: Dictionary in p.foes:
			var d := absf(float(f["x"]) - p.x)
			if f["state"] != "rise" and d < best:
				best = d
				target = f
		var near := best < 5.0
		var inp := {"dir": 1.0 if state["walk"] and not near else 0.0, "attack": not target.is_empty() and best < 5.5 and i % 8 < 5,
				"aim": Vector2.ZERO, "jump": (state["jumps"] as Array).has(i)}
		if not target.is_empty():
			var to := Vector2(float(target["x"]), float(target["h"]) + 1.0) - Vector2(p.x, p.h + 1.15)
			inp["aim"] = to.normalized()
		p.auto = inp
		gm.player.inv = maxf(gm.player.inv, 0.6)
		gm.player.hp = gm.player.max_hp
		gm.player.st = gm.player.max_st
		p.step(1.0 / FPS)
	tick_fn = drive
	await wait(220)
	state["base"] = frame_i
	state["walk"] = true
	state["jumps"] = [20, 31]
	p.add_foe("skeleton", p.x + 6.0)
	p.add_foe("zombie", p.x + 9.0)
	p.add_foe("bat", p.x + 10.0, 2.4)["vx"] = -3.2
	await rec(2.4)
	p._clear_enemies()
	state["base"] = frame_i
	state["jumps"] = [24]
	var g := p.add_foe("gargoyle", p.x + 7.0, 3.0)
	g["state"] = "idle"
	g["hp"] = 9999.0
	p.add_foe("wolf", p.x + 11.0)
	await rec(2.6, "gargoyle")
	p._clear_enemies()
	state["base"] = frame_i
	state["walk"] = false
	state["jumps"] = [40]
	var k := p.add_foe("knight_fallen", p.x + 7.0)
	k["meeting"] = 905
	k["hp"] = 9999.0
	await rec(2.6, "cavaliere")


# ------------------------------------------------------------------ 4. la cutscene del rapimento
static func s_rapimento() -> void:
	gm.player.set_class("cavaliere")
	var v: Vector2i = gm.SEEDS[0]
	put_hero(cell_of(gm.free_near(v + Vector2i(-100, 30))))
	await wait(120)
	no_enemies()
	sk().start_cine("ufo")
	await wait(2)
	await rec(26.0)


static func s_liberazione() -> void:
	gm.player.set_class("cavaliere")
	put_hero(cell_of(gm.free_near(gm.SEEDS[0] + Vector2i(0, 5))))
	await wait(240)
	no_enemies()
	sk().start_cine("liberazione")
	await wait(2)
	await rec(6.0)


# ------------------------------------------------------------------ 5. l'ufo siamo noi
static func s_volo() -> void:
	gm.player.set_class("cavaliere")
	put_hero(cell_of(gm.free_near(gm.SEEDS[0] + Vector2i(0, 5))))
	await wait(160)
	gm._debug_build_list()
	gm._debug_activate_mode("ufo_flight")
	await wait(170)
	var found: Array = gm.ufo.targets_near(gm.ufo.at, 40.0).filter(func(t): return t["kind"] == "house")
	found.sort_custom(func(a, b): return (a["p"] as Vector2).distance_to(gm.ufo.at) < (b["p"] as Vector2).distance_to(gm.ufo.at))
	gm.use_pad = true
	var goal: Vector2 = found[0]["p"] if not found.is_empty() else gm.ufo.at
	gm.ufo.at = goal + Vector2(-7, -9)
	await wait(60)
	var base := frame_i
	tick_fn = func(i):
		var k: int = i - base
		gm.use_pad = true
		var idx := clampi(k / 38, 0, maxi(found.size() - 1, 0))
		var spot: Vector2 = found[idx]["p"] if not found.is_empty() else goal
		gm.ufo.aim = (spot - gm.ufo.at).limit_length(11.0).rotated(sin(k * 0.21) * 0.12)
		Input.action_press("heavy")
		if k % 20 < 14:
			Input.action_press("move_right", 0.55)
			Input.action_press("move_down", 0.4)
		else:
			Input.action_release("move_right")
			Input.action_release("move_down")
	await rec(5.0)


# ------------------------------------------------------------------ 6. la radura: l'ufo contro di noi
static func s_radura() -> void:
	gm.player.set_class("cavaliere")
	put_hero(cell_of(gm.free_near(gm.SEEDS[0] + Vector2i(40, 26))))
	await wait(200)
	no_enemies()
	gm._side_scroll_start("temporal_clearing")
	var base := frame_i
	tick_fn = func(i):
		var k: int = i - base
		for a in ["move_left", "move_right", "move_up", "move_down", "attack", "dash"]:
			Input.action_release(a)
		var way: String = ["move_left", "move_up", "move_right", "move_down"][(k / 22) % 4]
		Input.action_press(way)
		if k % 9 < 4:
			Input.action_press("attack")
		if k % 45 == 30:
			Input.action_press("dash")
	await rec(7.0, "entrata")
	await wait(200)
	await rec(8.0, "scontro")


# ------------------------------------------------------------------ 7. al volante
static func s_auto() -> void:
	put_hero(cell_of(gm.free_near(gm.SEEDS[0] + Vector2i(14, 4))))
	await wait(180)
	gm._debug_build_list()
	gm._debug_activate_mode("car_drive")
	await wait(120)
	var base := frame_i
	tick_fn = func(i):
		var k: int = i - base
		gm.use_pad = true
		for a in ["move_left", "move_right"]:
			Input.action_release(a)
		Input.action_press("car_gas")
		Input.action_press("dash")
		var swerve := sin(k * 0.075)
		if swerve > 0.45:
			Input.action_press("move_right", 0.45)
		elif swerve < -0.45:
			Input.action_press("move_left", 0.45)
	await wait(20)
	await rec(5.0)


# ------------------------------------------------------------------ 8. 1985
static func s_ottanta() -> void:
	gm.player.set_class("cavaliere")
	var c := cell_of(gm.SEEDS[0])
	put_hero(cell_of(gm.free_near(gm.SEEDS[0] + Vector2i(0, 4))))
	await wait(60)
	gm.anni80_set(true)
	var t0 := [0]
	cam_fn = func():
		var k := ease_io(clampf((frame_i - t0[0]) / 100.0, 0.0, 1.0))
		fly_cam(c + Vector2(lerpf(-3.0, 4.0, k), 0.0), lerpf(25.0, 18.0, k), lerpf(11.0, 6.5, k), lerpf(0.55, 0.15, k), 2.0, 38.0)
	hide_hero(true)
	await wait(300)
	t0[0] = frame_i
	await rec(3.2, "veduta")
	hide_hero(false)
	cam_fn = Callable()
	no_enemies()
	for off in [Vector2i(7, 3), Vector2i(8, -3), Vector2i(-6, 4), Vector2i(10, 1)]:
		var e: Enemy = gm.spawn_enemy("goblin", gm.cell_pos(gm.free_near(Vector2i(gm.player.position / Game.TS) + off)), 0.7)
		e.arm_modern()
		e.awake = true
		e.horde = true
	gm.player.wslots[gm.player.wcur] = Rpg.make_weapon(3, "smg")
	gm.player.update_wspr()
	tick_fn = func(i):
		sk().cam_extra = -10.0
		_auto_fight(i, 0)
	await wait(10)
	await rec(3.0, "mitra")


# ------------------------------------------------------------------ 9. in prima persona
static func s_prima() -> void:
	gm.player.set_class("cavaliere")
	put_hero(cell_of(gm.free_near(gm.SEEDS[0] + Vector2i(0, 5))))
	await wait(60)
	gm.anni80_set(true)
	await wait(200)
	no_enemies()
	gm.player.wslots[gm.player.wcur] = Rpg.make_weapon(3, "shotgun")
	gm.player.update_wspr()
	for list in [gm.villagers, gm.critters, gm.allies]:
		for e in list.duplicate():
			list.erase(e)
			e.queue_free()
	sk().fpv_set(true)
	hide_hero(true)      # prova: la propria figura non deve stare davanti alla camera
	await wait(30)
	var yaw: float = sk().fpv_yaw
	var ahead := Vector2(-sin(yaw), -cos(yaw))
	var spawn := func(n: int):
		for i in n:
			var at: Vector2 = gm.player.position + (ahead * randf_range(7.0, 12.0) + ahead.orthogonal() * randf_range(-3.5, 3.5)) * Game.TS
			var e: Enemy = gm.spawn_enemy(["goblin", "skeleton", "ghoul", "orc"][i % 4], at, 0.6)
			e.arm_modern()
			e.awake = true
			e.horde = true
			e.speed = 0.0      # restano a distanza: addosso alla camera coprirebbero tutto lo schermo
	spawn.call(5)
	var base := frame_i
	tick_fn = func(i):
		var k: int = i - base
		var near: Enemy = gm.nearest_enemy(gm.player.position, 300.0)
		Input.action_release("attack")
		if near != null:
			var to: Vector2 = near.position - gm.player.position
			sk().fpv_yaw = lerp_angle(sk().fpv_yaw, atan2(-to.x, -to.y), 0.22)
		if k % 12 < 5:
			Input.action_press("attack")
		if k == 60:
			spawn.call(4)
	await wait(8)
	await rec(5.0)
