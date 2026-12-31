extends RefCounted
## Prova (--scontrotest --solo=fermo|treno|regista|traccia1|traccia2|traccia3|a2_carro|a2_motore|a4_vetta|a4_relitto): gli eventi che capitano addosso in mezzo a uno scontro. Scatti in user://sorprese


static func run(m) -> void:
	for i in 20:
		await m.get_tree().process_frame
	m.debug_prova = true
	m.build_area("world")
	m.persist["bosses"]["boss_jailer"] = true
	m.state = "play"
	while not (m.skin as W3DSkin).world_on:
		await m.get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://sorprese"))
	var solo := "fermo"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--solo="):
			solo = a.substr(7)
	var err: Array = []
	var vita := {"on": true}
	var tieni := func() -> void:
		if vita["on"]:
			m.player.hp = m.player.max_hp
			_gioca(m)
	m.get_tree().process_frame.connect(tieni)
	if solo.begins_with("a2_") or solo.begins_with("a4_"):
		await _meta(m, solo, err)
	elif solo.begins_with("traccia"):
		await _traccia(m, solo, err)
	elif not await DebugFasi._scontro(m, DebugFasi._giro, solo if solo in Sorprese.SCONTRO else "fermo_lotta"):
		err.append("non parte")
		var c0 := Time.get_ticks_usec()
		for i in 20:
			Sorprese._va_bene(m, m.skin as W3DSkin, "treno", m.player.position / 16.0 + Vector2(i - 10, 4), Vector2.RIGHT, 12.0)
		print("  Kilgore a ", m.player.position / 16.0, " nemici=", Sorprese.addosso(m).size(), " venti controlli del posto: %.1f ms" % ((Time.get_ticks_usec() - c0) / 1000.0))
	else:
		var s := Sorprese.attuale
		match solo:
			"fermo": await _fermo(m, s, err)
			"treno": await _treno(m, s, err)
			"regista": await _regista(m, s, err)
			"blackout", "gravita", "eco_lotta": await _nuovo(m, s, solo, err)
	print("SCONTRO ", solo, " ESITO=", "OK" if err.is_empty() else "FALLITO", "  ", err, " fps=", Engine.get_frames_per_second())
	m.get_tree().quit(0 if err.is_empty() else 1)


static func _aspetta(m, s: float) -> void:
	var t := 0.0
	while t < s:
		await m.get_tree().process_frame
		_gioca(m)
		t += minf(m.get_process_delta_time(), 0.1)


## chiude da solo dialoghi e avvisi: senza nessuno alla tastiera fermerebbero la prova
static var _stato := ""
static func _gioca(m) -> void:
	if m.state != "play":
		if m.state != _stato:
			_stato = m.state
			print("  stato: ", m.state)
		m.state = "play"


static func _foto(m, nome: String) -> void:
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://sorprese/%s.png" % nome)


static func _fermo(m, s: Sorpresa, err: Array) -> void:
	await _aspetta(m, 0.22)
	await _foto(m, "scontro_fermo_onda")
	await _aspetta(m, 1.3)
	var dove := {}
	for e in Sorprese.addosso(m):
		dove[e] = [e.position, e.hp]
	if dove.is_empty():
		err.append("nessun nemico")
		return
	var bersaglio: Enemy = null
	for e: Enemy in dove:      # il piu' lontano senza niente in mezzo: i colpi fanno in tempo a fermarsi per aria
		if (bersaglio == null or e.position.distance_to(m.player.position) > bersaglio.position.distance_to(m.player.position)) and e.clear_shot(m.player.position, (e.position - m.player.position).normalized()) and range(1, 5).all(func(k): return not m.solid_at(m.player.position + Vector2(0, -4) + (e.position - m.player.position).normalized() * 12.0 * k)):
			bersaglio = e
	if bersaglio == null:
		err.append("nessuno sotto tiro")
		return
	var nemico: Vector2 = (bersaglio.position - m.player.position).normalized()
	m.spawn_projectile(m.player.position + nemico * 40.0, -nemico, 100.0, 5.0)
	var suo: Node2D = m.fx.get_child(m.fx.get_child_count() - 1)
	for i in 6:
		var a := PArrow.new()
		a.setup(m, nemico.rotated((i - 2.5) * 0.03), 260.0, 30.0, 0.9, 0, Color(0.6, 0.8, 1.0), m.player.weapon(), 0.0, true)
		a.position = m.player.position + Vector2(0, -4)
		m.fx.add_child(a)
	await _aspetta(m, 0.4)
	var qui: Vector2 = suo.position if is_instance_valid(suo) else Vector2.ZERO
	await _aspetta(m, 1.6)
	await _foto(m, "scontro_fermo_0")
	var ferme: int = (s.stato["pioggia"] as Dictionary).size()
	if not is_instance_valid(suo) or suo.position.distance_to(qui) > 0.5:
		err.append("il colpo del nemico non resta sospeso")
	var sospesi := 0
	for n in m.fx.get_children():
		sospesi += 1 if n is PArrow and not n.is_processing() else 0
	if sospesi < 3:      # chi e' a un passo viene colpito prima che il colpo si fermi
		err.append("colpi di Kilgore sospesi: %d" % sospesi)
	for e in dove:
		if is_instance_valid(e) and (e.position as Vector2).distance_to(dove[e][0]) > 3.0:
			err.append("%s si e' mosso" % e.kind)
	while is_instance_valid(s) and not s.finita:
		await m.get_tree().process_frame
		_gioca(m)
	await _aspetta(m, 0.25)
	await _foto(m, "scontro_fermo_1")
	await _aspetta(m, 1.0)
	var mosso := 0
	var feriti := 0
	for e in dove:
		if not is_instance_valid(e) or e.dying or e.hp < float(dove[e][1]):
			feriti += 1
		if not is_instance_valid(e) or (e.position as Vector2).distance_to(dove[e][0]) > 3.0:
			mosso += 1
	for n in m.fx.get_children():
		if (n is Projectile or n is PArrow or n is Hazard) and not n.is_processing():
			err.append("resta sospeso " + str(n))
	for g: CPUParticles3D in (m.skin as W3DSkin).vp.find_children("*", "CPUParticles3D", true, false):
		if g.speed_scale <= 0.0:
			err.append("pioggia ancora ferma")
	print("  effetti fermati=", ferme)
	print("  nemici=", dove.size(), " ripartiti=", mosso, " feriti dai colpi sospesi=", feriti)
	if mosso == 0:
		err.append("i nemici non ripartono")
	if feriti == 0:
		err.append("i colpi sospesi non arrivano")


static func _treno(m, s: Sorpresa, err: Array) -> void:
	var loro := Sorprese.addosso(m)
	var lato: float = signf((m.player.position / 16.0 - s.p).dot(s.lato()))
	var ferito := false
	vita_piena(m)
	for i in 4:
		await _aspetta(m, [2.6, 1.0, 0.8, 1.0][i])
		await _foto(m, "scontro_treno_%d" % i)
	while is_instance_valid(s) and not s.finita:
		await m.get_tree().process_frame
		_gioca(m)
	var morti := loro.filter(func(e): return not is_instance_valid(e) or e.dying or not m.enemies.has(e)).size()
	print("  distanza dal treno=%.1f lato=%.0f" % [absf((m.player.position / 16.0 - s.p).dot(s.lato())) if is_instance_valid(s) else -1.0, lato], " nemici=", loro.size(), " travolti=", morti)
	if ferito:
		err.append("ferito")


## una traccia vera della storia: arrivati sul segno il tempo si deve rompere, piu' di una volta, e a area libera si chiude
static func _traccia(m, id: String, err: Array) -> void:
	StoryClock.enforced = true
	await DebugFasi._atto1(m, DebugFasi._giro, id)
	if not StoryBeats.open_sites(m).has(id):
		err.append("la traccia non e' aperta")
		return
	var at: Vector2 = StoryBeats.site_pos(m, id)
	DebugFasi._metti(m, m.safe_spot(at))
	var visti: Array = []
	var t := 0.0
	var ora = null
	while t < 42.0 and visti.size() < 2:
		await m.get_tree().process_frame
		_gioca(m)
		var dt := minf(m.get_process_delta_time(), 0.1)
		t += dt
		if m.player.position.distance_to(at) > 40.0:
			m.move_body(m.player, (at - m.player.position).normalized() * 80.0 * dt, 4.0)
		for e in StoryBeats.guards.get(id, []):      # le guardie restano vive finche' si guarda
			if is_instance_valid(e) and not e.dying and visti.size() < 2:
				e.hp = e.max_hp
		if is_instance_valid(Sorprese.attuale) and Sorprese.attuale != ora:
			ora = Sorprese.attuale
			visti.append("%s a %.0fs" % [ora.tipo, t])
	var g: Array = StoryBeats.guards.get(id, []).filter(func(e): return is_instance_valid(e) and not e.dying)
	await _foto(m, "scontro_" + id)
	print("  ", id, " nemici vivi=", g.size(), " col futuro in mano=", g.filter(func(e): return e.future_armed).size(), " singolarita'=", visti)
	if visti.size() < 2:
		err.append("singolarita' troppo rade")
	for e in g:
		e.hurt(99999.0, Vector2.RIGHT, 0.0)
	while is_instance_valid(Sorprese.attuale):
		await m.get_tree().process_frame
		_gioca(m)
	for i in 40:
		if not StoryBeats.open_sites(m).has(id):
			break
		m.player.position = StoryBeats.site_pos(m, id)
		m.state = "play"
		await _aspetta(m, 0.1)
	if StoryBeats.open_sites(m).has(id):
		err.append("la traccia non si chiude")
	var segno: String = str(StoryBeats.beat(id).get("pagina", "?"))
	if not (m.persist.get(Journal.NOTE, []) as Array).any(func(v): return str(v["t"]) == segno):
		err.append("la pagina non e' nel diario")
	var passo: int = m.journey_step()
	m.persist["journey"] = Missions.RADURA_STAGE - 2
	var pg := Missions.progress(m)
	print("  tappa pagine: ", pg.x, "/", pg.y)
	if pg.y != 3 or pg.x < StoryBeats.tracce_trovate(m):
		err.append("conto delle pagine sbagliato")
	m.persist["journey"] = passo


## una meta presidiata degli atti dopo: stesse rotture del tempo delle tracce
static func _meta(m, id: String, err: Array) -> void:
	await DebugFasi._atti(m, id)
	var passo := Campaign.find(id)
	var at: Vector2 = Campaign.site_pos(m, passo)
	DebugFasi._metti(m, m.safe_spot(at + Vector2(96, 0)))
	var visti: Array = []
	var t := 0.0
	var ora = null
	while t < 45.0 and visti.size() < 2:
		await m.get_tree().process_frame
		_gioca(m)
		t += minf(m.get_process_delta_time(), 0.1)
		for e in Campaign.foes:
			if is_instance_valid(e) and not e.dying:
				e.hp = e.max_hp
		if is_instance_valid(Sorprese.attuale) and Sorprese.attuale.tipo in Sorprese.SCONTRO and Sorprese.attuale != ora:
			ora = Sorprese.attuale
			visti.append("%s a %.0fs" % [ora.tipo, t])
	var g: Array = Campaign.foes.filter(func(e): return is_instance_valid(e) and not e.dying)
	await _foto(m, "scontro_" + id)
	print("  ", id, " guardie=", g.size(), " col futuro in mano=", g.filter(func(e): return e.future_armed).size(), " singolarita'=", visti)
	if visti.size() < 2 or g.is_empty():
		err.append("alla meta il tempo non si rompe")


## i tre eventi nuovi: si guardano a meta' e si controlla che facciano qualcosa al combattimento, poi che finiscano puliti
static func _nuovo(m, s: Sorpresa, id: String, err: Array) -> void:
	var loro := Sorprese.addosso(m)
	var vita := func() -> float:
		var tot := 0.0
		for e in loro:
			tot += e.hp if is_instance_valid(e) and not e.dying else 0.0
		return tot
	var prima: float = vita.call()
	await _aspetta(m, 3.0)
	await _foto(m, "scontro_" + id)
	var alto := 0.0
	for e in loro:
		if is_instance_valid(e):
			var d = (m.skin as W3DSkin).dyn.get(e.get_instance_id(), {})
			if d is Dictionary and d.has("node"):
				alto = maxf(alto, (d["node"] as Node3D).position.y - (m.skin as W3DSkin).elev_at(e.position.x / 16.0, e.position.y / 16.0))
	while is_instance_valid(s) and not s.finita:
		await m.get_tree().process_frame
		_gioca(m)
	var dopo: float = vita.call()
	print("  ", id, " nemici=", loro.size(), " sollevati=%.1f" % alto, " vita %.0f -> %.0f" % [prima, dopo])
	if id == "gravita" and (alto < 1.0 or dopo >= prima):
		err.append("la gravita' non li alza o la caduta non fa male")
	if id == "eco_lotta" and dopo >= prima:
		err.append("l'eco non colpisce nessuno")


static func vita_piena(m) -> void:
	m.player.hp = m.player.max_hp


## il regista da solo: con quattro nemici addosso deve far succedere qualcosa, senza non deve
static func _regista(m, s: Sorpresa, err: Array) -> void:
	s.chiudi()
	await _aspetta(m, 1.0)
	Sorprese.quando = 9999.0
	Sorprese.quando_scontro = 6.0
	var t := 0.0
	while t < 40.0 and not is_instance_valid(Sorprese.attuale):
		await m.get_tree().process_frame
		t += minf(m.get_process_delta_time(), 0.1)
	if not is_instance_valid(Sorprese.attuale):
		err.append("in uno scontro di %d non succede niente" % Sorprese.addosso(m).size())
		return
	print("  dopo %.1f s: " % t, Sorprese.attuale.tipo, "  prossimo fra %.0f s di scontro" % Sorprese.quando_scontro)
	Sorprese.attuale.chiudi()
	for e in m.enemies.duplicate():
		if is_instance_valid(e) and e.position.distance_to(m.player.position) < 500.0:
			m.enemies.erase(e)
			e.queue_free()
	Sorprese.quando_scontro = 1.0
	await _aspetta(m, 8.0)
	if is_instance_valid(Sorprese.attuale):
		err.append("parte anche senza nemici")
