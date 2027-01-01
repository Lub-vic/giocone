class_name ReazioniTest
extends RefCounted
## Prova (--reazionitest): lancia le proprieta' davanti a Vespra, controlla reazioni ed effetti e l'interruttore delle
## opzioni; scatti in user://reazioni_*.png (solo con la grafica accesa; lanciarla con --fixed-fps 60). Non salva la partita.


static func run(m) -> void:
	m.auto_doors = false
	RenderingServer.render_loop_enabled = false
	for i in 20:
		await m.get_tree().process_frame
	m.build_area("world")
	m.state = "play"
	m.persist["bosses"] = {"boss_jailer": true}
	Story.flags(m)[Story.INV] = true
	Story.flags(m)[Story.CHRONO] = true
	m.spawns.clear()
	m.enemies.clear()
	var at: Vector2 = (BufereCine.ORIGINE + (m.skin as W3DSkin).world_off) * 16.0
	m.player.position = at
	m.ensure_area(at, 2)
	await _wait(m, 60)
	m.set_weather("")
	m.weather_forced = true
	var errori := []

	# ogni oggetto lanciabile ha una proprieta' (la maschera da sub non esce a caso)
	for tab: Dictionary in [Chrono.USE, Chrono.JUNK, Chrono.GUN, Chrono.JACKPOT]:
		for id in tab:
			if id != "maschera_sub" and not Reazioni.PROPRIETA.has(id):
				errori.append("senza proprieta': " + str(id))

	# spento nelle opzioni: il lancio non lascia niente
	m.settings["reazioni"] = false
	Chrono.throw_impact(m, at + Vector2(70, 0), Color.WHITE, "greco")
	await _wait(m, 3)
	if not Reazioni.zone(m).is_empty():
		errori.append("con le reazioni spente nasce una zona")
	m.settings["reazioni"] = true

	if OS.get_cmdline_user_args().has("--terra"):
		await _terra(m, at)
		m.get_tree().quit(0)
		return

	var p := at + Vector2(75, -10)
	for tp: String in ["fuoco", "acqua", "elettricita", "vento", "magnete", "vapore", "scossa"]:
		await _pulisci(m)
		var e := _nemico(m, p)
		var hp := e.hp
		e.position = p + Vector2(14, 0)
		Reazioni._aggiungi(m, tp, p, 0, 1.0)
		await _wait(m, 30)
		await _scatto(m, tp)
		var vivo := is_instance_valid(e) and not e.dying
		print("REAZIONI ", tp, " vivo=", vivo, " danno=", (hp - e.hp) if vivo else hp, " distanza=", e.position.distance_to(p) if vivo else -1.0)
		if tp == "fuoco" and vivo and e.burn_t <= 0.0:
			errori.append("il fuoco non brucia")
		if tp in ["elettricita", "scossa"] and vivo and e.hp >= hp:
			errori.append(tp + " non ferisce")

	# le reazioni fra zone
	for caso: Array in [["fuoco", "acqua", "vapore"], ["acqua", "elettricita", "scossa"], ["elettricita", "acqua", "scossa"]]:
		await _pulisci(m)
		Reazioni.nasce(m, caso[0], p)
		Reazioni.nasce(m, caso[1], p + Vector2(10, 0))
		await _wait(m, 3)
		var tipi := Reazioni.zone(m).map(func(z): return z.tipo)
		# la scarica puo passare al metallo vicino: conta la reazione, non gli archi che ne nascono
		if not tipi.has(caso[2]) or tipi.has("acqua") or tipi.has("fuoco"):
			errori.append("%s + %s = %s" % [caso[0], caso[1], str(tipi)])
	await _pulisci(m)
	Reazioni.nasce(m, "fuoco", p)
	Reazioni.nasce(m, "vento", p + Vector2(-20, 0))
	await _wait(m, 30)
	await _scatto(m, "incendio_col_vento")
	if Reazioni.zone(m).filter(func(z): return z.tipo == "fuoco").size() < 2:
		errori.append("il vento non allarga l'incendio")

	# il fuoco consuma la legna del mondo
	await _pulisci(m)
	var sk := m.skin as W3DSkin
	var legni: Array = sk.pezzi_vicini(at, 400.0, ["legno", "molle"])
	if Incendio.pronto(m):      # il verde prende a fatica: si prova col secco
		legni = legni.filter(func(v: Dictionary) -> bool: return Incendio.secco(sk, v) > 0.5)
	legni.sort_custom(func(a, b): return (a["px"] as Vector2).distance_squared_to(at) < (b["px"] as Vector2).distance_squared_to(at))
	print("REAZIONI pezzi di legno vicini: ", legni.size())
	if legni.is_empty():
		errori.append("nessun pezzo di legno vicino a Vespra")
	else:
		var v: Dictionary = legni[0]
		var prima: int = m.persist.get("broken", {}).size()
		m.player.position = (v["px"] as Vector2) + Vector2(0, 90)
		await _wait(m, 20)
		Reazioni.nasce(m, "fuoco", v["px"])
		await _wait(m, 50)
		await _scatto(m, "legna")
		await _wait(m, 250)
		var preso := not Incendio.fuochi.is_empty()
		var fino := Time.get_ticks_msec() + 25000
		while preso and not Incendio.fuochi.is_empty() and Time.get_ticks_msec() < fino:      # brucia fino in fondo
			await _wait(m, 5)
		var hp_map: Dictionary = m.persist.get("w3d_hp", {})
		var crollati: int = m.persist.get("broken", {}).size() - prima
		print("REAZIONI ", v["kind"], " consumati=", hp_map.size(), " crollati=", crollati, " preso=", preso)
		if (hp_map.is_empty() and crollati == 0) or (Incendio.pronto(m) and crollati == 0):
			errori.append("la legna non brucia")

	# Kilgore dentro il proprio fuoco si fa male
	await _pulisci(m)
	m.player.position = at
	m.player.shield = 0.0
	m.player.hp = m.player.max_hp
	Reazioni.nasce(m, "fuoco", at)
	for i in 40:
		m.state = "play"
		await m.get_tree().process_frame
	if m.player.hp >= m.player.max_hp:
		errori.append("il fuoco non tocca Kilgore")

	if errori.is_empty():
		print("REAZIONI TEST: OK")
	else:
		print("REAZIONI TEST: ERRORI ", errori)
	m.get_tree().quit(0 if errori.is_empty() else 1)


static func _nemico(m, p: Vector2) -> Enemy:
	var e: Enemy = m.spawn_enemy("zombie", p, 1.0, false, Color.WHITE)
	e.hp = 1000.0
	return e


static func _pulisci(m) -> void:
	for z: Reazioni in Reazioni.zone(m):
		z.spegni()
	for e in m.enemies.duplicate():
		e.queue_free()
	m.enemies.clear()
	await _wait(m, 4)


static func _wait(m, frames: int) -> void:
	RenderingServer.render_loop_enabled = false      # si disegna solo per gli scatti (serve --fixed-fps 60)
	for i in frames:
		m.state = "play"
		m.player.hp = m.player.max_hp
		await m.get_tree().process_frame


static func _scatto(m, nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	RenderingServer.render_loop_enabled = true
	for i in 3:
		m.state = "play"
		await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://reazioni_%s.png" % nome)


## --reazionitest --terra: la zona resta tutta fuori dal terreno anche quando Kilgore si allontana e la camera e' inclinata?
## "prima" rifa' il vecchio modo (curvatura cotta nella forma quando la zona nasce). Scatti in user://terra_*.png
static func _terra(m, at: Vector2) -> void:
	var sk := m.skin as W3DSkin
	var meglio := at
	var mosso := 0.0
	for i in 4000:      # un posto in pendenza e all'asciutto
		var q := at + Vector2.from_angle(i * 2.4) * (160.0 + i * 1.2)
		var c := Vector2i((q / 16.0).floor())
		if not m.inb(c) or Reazioni._bagnato(m, q):
			continue
		var d := absf(sk.elev_at(c.x - 3, c.y) - sk.elev_at(c.x + 3, c.y)) + absf(sk.elev_at(c.x, c.y - 3) - sk.elev_at(c.x, c.y + 3))
		if d > mosso and d < 2.5:
			mosso = d
			meglio = q
	m.player.position = meglio
	m.ensure_area(meglio, 2)
	await _wait(m, 60)
	print("TERRA dislivello ", snappedf(mosso, 0.01))
	for g: int in [0, 2]:
		sk.tilt_i = g
		m.settings["tilt"] = g
		for tp: String in ["fuoco", "scossa"]:
			for prima: bool in [true, false]:
				await _pulisci(m)
				m.player.position = meglio + Vector2(-125, 75)      # lanciata da lontano...
				await _wait(m, 12)
				var z := Reazioni._aggiungi(m, tp, meglio, 9, 1.0)
				z.life = 999.0
				await _wait(m, 3)
				var mi := sk.dyn[z.get_instance_id()]["node"] as MeshInstance3D
				if prima:
					var dati := mi.mesh.surface_get_arrays(0)
					var v: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
					for i in v.size():
						v[i].y = sk._disegno_y(v[i].x, v[i].z) + 0.07
					dati[Mesh.ARRAY_VERTEX] = v
					var vecchia := ArrayMesh.new()
					vecchia.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
					mi.mesh = vecchia
					(mi.material_override as ShaderMaterial).set_shader_parameter("segue", false)
				m.player.position = meglio + Vector2(-28, 30)      # ...e poi ci si avvicina
				await _wait(m, 12)
				await RenderingServer.frame_post_draw
				await _scatto(m, "terra_%d_%s_%s" % [g, tp, "prima" if prima else "dopo"])
