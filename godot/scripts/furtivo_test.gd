class_name StealthTest
extends RefCounted
## Prova della furtivita' davanti al Sanatorio di Vetro (furtivo.gd).
##   --furtivotest  da sola: buio, visore, cassa, cono e allarme; scatti in user://furtivo_*.png, poi esce.
##   --furtivo      si gioca: ronde, buio, cassa (INTERAGISCI) e visore (O, solo in questa prova). Non salva.


static func run(m) -> void:
	var play := OS.get_cmdline_user_args().has("--furtivo")
	m.auto_doors = false
	for i in 20:
		await m.get_tree().process_frame
	m.build_area("world")
	m.state = "play"
	m.persist["bosses"] = {"boss_jailer": true}
	Story.flags(m)[Story.INV] = true
	if not await setup(m, true):
		print("FURTIVO ERRORI: Sanatorio non trovato")
		m.get_tree().quit(1)
		return
	var gate := Stealth.gate
	if play:
		_keys(m)
		return
	var errors := []
	await _wait(m, 90)
	await _shot(m, "0_occhio_nudo")
	Stealth.visor = true
	await _wait(m, 10)
	await _shot(m, "1_visore")
	var sk1: W3DSkin = m.skin      # il parco in prima persona, a occhio nudo e col visore
	sk1.fpv_set(true)
	await _wait(m, 40)
	await _shot(m, "6_prima_persona")
	Stealth.visor = false
	await _wait(m, 40)
	await _shot(m, "7_prima_persona_nudo")
	Stealth.visor = true
	sk1.fpv_set(false)
	await _wait(m, 20)
	# la sentinella alla porta scruta il viale: l'eroe nella cassa, fermo, tre celle davanti a lei
	var g: Dictionary = Stealth.guards[3]
	Stealth.boxed = true
	_stand_before(m, g)
	await _wait(m, 150)
	await _shot(m, "2_cassa")
	print("FURTIVO cassa ferma: sospetto ", snappedf(float(g["sus"]), 0.01), " allarme ", Stealth.alarm_t >= 0.0)
	if Stealth.alarm_t >= 0.0:
		errors.append("visto nella cassa da fermo")
	# nella cassa, muovendosi dentro il cono: sospetto forte, poco piu' lento che allo scoperto
	var n := 0
	while Stealth.alarm_t < 0.0 and n < 240:
		n += 1
		_stand_before(m, g, 0.6 * sin(n * 0.3))
		await _wait(m, 1)
	var box_n := n
	print("FURTIVO cassa in movimento: allarme dopo ", n, " fotogrammi")
	if Stealth.alarm_t < 0.0:
		errors.append("nella cassa muovendosi non scatta mai")
	await _wait(m, 20)
	await _shot(m, "4_allarme")
	await _wait(m, int(Stealth.RESTART * 60.0) + 30)
	print("FURTIVO ripartito: al cancello ", m.player.position.distance_to(gate) < 8.0, " ronde ", Stealth.guards.size(), " allarme ", Stealth.alarm_t)
	if m.player.position.distance_to(gate) > 8.0 or Stealth.alarm_t >= 0.0 or Stealth.guards.size() != 4:
		errors.append("ripartenza")
	# senza cassa, fermi nel cono: prima il sospetto (si gira), poi l'allarme
	g = Stealth.guards[3]
	_stand_before(m, g)
	n = 0
	while Stealth.alarm_t < 0.0 and n < 240:
		n += 1
		await _wait(m, 1)
		if n == 25:
			await _shot(m, "3_sospetto")
	print("FURTIVO allo scoperto: allarme dopo ", n, " fotogrammi")
	if Stealth.alarm_t < 0.0 or n < 10:
		errors.append("allarme allo scoperto (%d, cassa %d)" % [n, box_n])
	var w := 0
	while (Stealth.alarm_t >= 0.0 or Stealth.guards.size() < 4) and w < 900:      # sulle macchine lente ci vuole di piu'
		w += 1
		await _wait(m, 1)
	if Stealth.guards.size() < 4:
		errors.append("dopo la seconda ripartenza mancano ronde (%d)" % Stealth.guards.size())
		print("FURTIVO ERRORI: ", errors)
		m.get_tree().quit(1)
		return
	# le ronde girano davvero
	var from := (Stealth.guards[0]["e"] as Enemy).position
	m.player.position = gate + Vector2(0, 40.0 * 16.0)       # lontano: che nessuno lo veda
	await _wait(m, 240)
	var walked := (Stealth.guards[0]["e"] as Enemy).position.distance_to(from)
	print("FURTIVO la prima ronda ha camminato ", int(walked / 16.0), " celle")
	if walked < 3.0 * 16.0:
		errors.append("le ronde non camminano")
	m.player.position = gate
	await _wait(m, 30)
	Stealth.visor = false
	await _shot(m, "5_ronde")
	print("FURTIVO ", "TUTTO OK" if errors.is_empty() else "ERRORI: " + str(errors))
	m.get_tree().quit(0 if errors.is_empty() else 1)


## porta l'eroe al cancello del Sanatorio e fa partire la notte senza luna con le ronde (anche dal menu debug)
static func setup(m, clear_spawns: bool) -> bool:
	if m.area != "world":
		m.build_area("world")
	var site := sanatorium(m)
	if site.is_empty():
		return false
	var tl: Vector2i = site["tl"]
	var fp: Vector2i = site["fp"]
	var door: Vector2i = site["door"]
	var c := (Vector2(tl) + Vector2(fp) * 0.5) * 16.0
	var gate := Stealth._free_spot(m, (Vector2(door) + Vector2(0.5, 17.0)) * 16.0)
	m.player.position = gate
	m.ensure_area(gate, 3)
	await _wait(m, 40)
	if clear_spawns:
		m.spawns.clear()
	for e in m.enemies.duplicate():
		if is_instance_valid(e) and e.position.distance_to(c) < 50.0 * 16.0:
			e.queue_free()
	m.enemies = m.enemies.filter(func(e): return is_instance_valid(e) and not e.is_queued_for_deletion())
	Stealth.has_box = true
	Stealth.begin(m, c, gate, Stealth.sanatorium_routes(m, tl, fp, door))
	print("FURTIVO Sanatorio a ", tl, " misura ", fp, " porta ", door, " ronde ", Stealth.guards.size())
	return true


## dal menu debug: si gioca la notte del Sanatorio; O accende e spegne il visore (V e' la prima persona)
static func play_here(m) -> void:
	if await setup(m, false):
		m.say("NOTTE SENZA LUNA. O: VISORE, %s: CASSA" % (Keybinds.pad_text("interact") if m.use_pad else Keybinds.key_text("interact")))
		_keys(m)


## il Sanatorio nel mondo: angolo, misura e porta (dall'ingresso registrato in main.doors)
static func sanatorium(m) -> Dictionary:
	for d: Dictionary in m.doors:
		var dest := str(d["dest"])
		if not dest.begins_with("int|sanatorium|"):
			continue
		var parts := dest.split("|")
		var tl := Vector2i(int(parts[2]), int(parts[3]))
		var cell: Vector2i = d["cell"]
		var fp := Vector2i(int((float(d["hw"]) + 3.0) / 8.0), cell.y - tl.y)
		return {"tl": tl, "fp": fp, "door": cell}
	return {}


## l'eroe tre celle davanti alla ronda, nel mezzo del suo cono
static func _stand_before(m, g: Dictionary, side := 0.0) -> void:
	var e: Enemy = g["e"]
	m.player.position = e.position + Vector2.from_angle(float(g["face"])) * 3.0 * 16.0 + Vector2.from_angle(float(g["face"]) + PI * 0.5) * side * 16.0


## O accende e spegne il visore (solo nella prova da giocare)
static func _keys(m) -> void:
	var was := false
	while is_instance_valid(m) and Stealth.on:
		var now := Input.is_physical_key_pressed(KEY_O)
		if now and not was:
			Stealth.visor = not Stealth.visor
		was = now
		await m.get_tree().process_frame


static func _wait(m, frames: int, hold := {}) -> void:
	for i in frames:
		m.player.hp = m.player.max_hp
		if not hold.is_empty():
			_stand_before(m, hold)
		await m.get_tree().process_frame


static func _shot(m, name: String) -> void:
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://furtivo_%s.png" % name)
