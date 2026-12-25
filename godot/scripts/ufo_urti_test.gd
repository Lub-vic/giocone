class_name UfoUrtiTest
extends RefCounted
## Prova (--ufourti): l'UFO si lancia da quattro lati contro ogni grande struttura e contro la torre della campana. Dice
## dove si e' fermato e controlla che non entri mai nei muri. Con --suolo fotografa i monti con e senza neve.
## Scatti in user://urti_*.png e user://suolo_*.png. Non salva la partita.


static func run(m) -> void:
	var tree: SceneTree = m.get_tree()
	for i in 20:
		await tree.process_frame
	m.persist["bosses"]["boss_jailer"] = true
	if m.area != "world":
		m._do_change("world")
	m.state = "play"
	await DebugFasi.avvia(m, "a4_anziano")      # storia avanzata: nessuna cutscene del villaggio parte da sola
	for i in 60:
		await tree.process_frame
	m.state = "play"
	m._debug_build_list()
	m._debug_activate_mode("ufo_flight")
	for i in 60:
		await tree.process_frame
	if OS.get_cmdline_user_args().has("--suolo"):
		await _suolo(m)
	elif OS.get_cmdline_user_args().has("--varco"):
		await _varco(m)
	else:
		await _urti(m)
	tree.quit()


static func _scatto(m, nome: String) -> void:
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://%s.png" % nome)


static func _urti(m) -> void:
	var sk: W3DSkin = m.skin
	var u = m.ufo
	var luoghi: Array = []
	var visti := {}
	for mg in sk.megas:
		if W3DStructs.radius(str(mg[0])) > u.HUGE and not visti.has(str(mg[0])):
			visti[str(mg[0])] = true
			luoghi.append([str(mg[0]), (mg[1] as Vector2) + sk.world_off, W3DStructs.radius(str(mg[0]))])
	for p in m.props:
		if is_instance_valid(p) and str(p.kind) == "bell":
			luoghi.append(["torre_campana", p.position / 16.0, 8.0])
	luoghi.append(["campanile_alto", Vector2(m.torre_rect().get_center()), 9.0])
	for l: Array in luoghi:
		var c: Vector2 = l[1]
		var raggio: float = float(l[2]) + 9.0
		var righe: Array = []
		for verso: Vector2 in [Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT]:
			u.at = c - verso * raggio
			u.vel = Vector2.ZERO
			u.aim = verso * 6.0
			for i in 90 if verso == Vector2.DOWN else 12:
				await tree_frame(m)
			var urtato := false
			var dentro := 0
			var lento := 0
			var pesanti := 0
			var ultimo := 0.0
			for i in 150:
				u.vel = verso * u.SPEED
				var t0 := Time.get_ticks_usec()
				u._fly(1.0 / 60.0)
				var ms := Time.get_ticks_usec() - t0
				lento = maxi(lento, ms)
				pesanti += 1 if ms > 4000 else 0
				u.ground = lerpf(u.ground, u._ground_target(), 0.04)
				var sag: Array = u.urti.ostacoli(u.at, u.ground + u.ALTITUDE, 3.0)
				var d: float = UfoUrti.vicino(u.at, sag)[0]
				if d < u.urti.RAGGIO + 0.4 and not urtato:
					urtato = true
					await tree_frame(m)
					if verso == Vector2.DOWN or l[0] == "castle_ruin":
						await _scatto(m, "urti_%s_%d" % [l[0], righe.size()])
				if d < u.urti.RAGGIO - 0.8:
					dentro += 1
				ultimo = (u.at - c).dot(verso)
				if i % 5 == 0:
					await tree_frame(m)
			righe.append([urtato, "dentro=%d" % dentro, "arrivato=%.1f" % ultimo, "ms=%.1f (%d oltre 4)" % [lento / 1000.0, pesanti]])
		print("URTI ", l[0], " raggio=", l[2], " ", righe, " alto=", _altezza(u, c, float(l[2])))


static func _altezza(u, c: Vector2, r: float) -> float:
	var top := 0.0
	for k in u.urti.indici:
		var ind: Dictionary = u.urti.indici[k]
		if (ind["v"] as PackedVector3Array).size() > 900000:
			continue
		var org: Vector2 = ind["org"]
		if not k is Vector2i:
			org = Vector2(ind["o"].global_position.x, ind["o"].global_position.z)
		for q: Vector3 in ind["v"]:
			if q.y > top and (Vector2(q.x, q.z) + org).distance_to(c) < r:
				top = q.y
	return snappedf(top, 0.1)


static func tree_frame(m) -> void:
	await m.get_tree().process_frame
	m.state = "play"


static func _suolo(m) -> void:
	var sk: W3DSkin = m.skin
	var u = m.ufo
	var punti: Array = [["cattedrale", Vector2(m.SEEDS[4])], ["cattedrale_nord", Vector2(m.SEEDS[4]) + Vector2(-20, -45)], ["vetta", Vector2(m.SEEDS[5])], ["gelo", Vector2(m.ENTR["d6"]) + Vector2(0, 2)],
			["vetta_sud", Vector2(m.SEEDS[5]) + Vector2(-25, 40)], ["cimitero", Vector2(m.SEEDS[1])], ["villaggio", Vector2(m.SEEDS[0])]]
	# il pendio piu' ripido vicino a ciascuna delle due regioni di montagna
	for r: Array in [["ripido4", 4], ["ripido5", 5]]:
		var meglio := 0.0
		var dove := Vector2(m.SEEDS[r[1]])
		for z in range(-60, 61, 4):
			for x in range(-60, 61, 4):
				var q := Vector2(m.SEEDS[r[1]]) + Vector2(x, z)
				var s := absf(sk.elev_at(q.x + 3, q.y) - sk.elev_at(q.x - 3, q.y)) + absf(sk.elev_at(q.x, q.y + 3) - sk.elev_at(q.x, q.y - 3))
				if s > meglio:
					meglio = s
					dove = q
		punti.append([r[0], dove])
	for l: Array in punti:
		u.at = l[1]
		u.vel = Vector2.ZERO
		u.aim = Vector2(0, 4)
		for i in 130:
			await tree_frame(m)
		for neve: float in [0.0, 0.55]:
			sk.mat_ground.set_shader_parameter("neve", neve)
			if sk.weather3d != null:
				sk.weather3d.cover = neve
			for i in 3:
				await tree_frame(m)
			await _scatto(m, "suolo_%s_%d" % [l[0], int(neve * 100.0)])
	print("SUOLO FINE")


## (--varco) il suono del raggio parte, continua e si spegne; il muro sbriciolato dal laser lascia passare
static func _varco(m) -> void:
	var sk: W3DSkin = m.skin
	var u = m.ufo
	u.set_process(false)
	var acceso := 0
	for i in 200:
		u.laser_on = true
		u._suono_laser(1.0 / 60.0)
		await tree_frame(m)
		acceso += 1 if u.voci.any(func(v): return v.playing and v.volume_db > -20.0) else 0
	var file: String = u.voci[0].stream.resource_path
	u.laser_on = false
	for i in 40:
		u._suono_laser(1.0 / 60.0)
		await tree_frame(m)
	print("LASER ", file, " acceso ", acceso, "/200, dopo il rilascio suona=", u.voci.any(func(v): return v.playing))
	u.set_process(true)
	for mg in sk.megas:
		if str(mg[0]) != "castle_ruin":
			continue
		var c: Vector2 = (mg[1] as Vector2) + sk.world_off
		u.at = c - Vector2.DOWN * 49.0
		u.vel = Vector2.ZERO
		for i in 120:
			await tree_frame(m)
		for i in 200:
			u.vel = Vector2.DOWN * u.SPEED
			await tree_frame(m)
			if u.urti.muovi(u.at, u.at + Vector2.DOWN * 0.3, u.ground + u.ALTITUDE)[1] != Vector2.ZERO:
				break
		var fermo: float = (u.at - c).y
		var prima: int = u.urti.ostacoli(u.at, u.ground + u.ALTITUDE, 3.5).size()
		for giro in 6:
			for t in u.targets_near(u.at + Vector2(0, 2.0), 6.0):
				u._damage(t, 99999.0)
			for i in 20:
				await tree_frame(m)
		var dopo: int = u.urti.ostacoli(u.at, u.ground + u.ALTITUDE, 3.5).size()
		for i in 40:
			u.vel = Vector2.DOWN * u.SPEED
			await tree_frame(m)
		print("VARCO fermo a ", fermo, " sagome ", prima, " -> ", dopo, " poi arriva a ", (u.at - c).y)
		break
