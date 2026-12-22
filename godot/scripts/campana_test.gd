extends RefCounted
## Prova (--campanatest): quanto resta al nero la cutscene della campana. Caso A: si arriva dopo aver camminato (prepara
## attiva da un po'); caso B: si arriva di colpo. Stampa i secondi al nero e il fotogramma piu' lungo. Non salva la partita.


static func _misura(m, tag: String, attesa: int) -> void:
	var sk: W3DSkin = m.skin
	var inizio := Time.get_ticks_msec()
	var c: CampanaCine = CampanaCine.play(m, Callable())
	var peggiore := 0
	var ultimo := Time.get_ticks_msec()
	var pronto_dopo := -1
	var gia: bool = c._gia_pronto
	print("CAMPANA chunks=", sk.chunks.size(), " attesi=", int(PI * sk.vasto.z * sk.vasto.z / (W3D.CHS * W3D.CHS) * 0.9), " jobs=", sk.jobs.size())
	while is_instance_valid(c) and not c.is_queued_for_deletion() and Time.get_ticks_msec() - inizio < 60000:
		await m.get_tree().process_frame
		var ora := Time.get_ticks_msec()
		peggiore = maxi(peggiore, ora - ultimo)
		ultimo = ora
		if pronto_dopo < 0 and c._pronta:
			pronto_dopo = ora - inizio
			if OS.get_cmdline_user_args().has("--campanafoto"):
				var regia: AnimationPlayer = c.get_node("Regia")
				var n := 0
				for tt: float in [1.0, 3.5, 6.0, 8.5, 11.0, 13.5, 16.0, 18.5, 21.0, 23.5, 25.5]:
					while is_instance_valid(c) and regia.is_playing() and regia.current_animation_position < tt:
						await m.get_tree().process_frame
					await RenderingServer.frame_post_draw
					m.get_viewport().get_texture().get_image().save_png("user://campana_f%02d.png" % n)
					n += 1
				break
			for k in 2:
				for i in 90:
					await m.get_tree().process_frame
				await RenderingServer.frame_post_draw
				m.get_viewport().get_texture().get_image().save_png("user://campana_%d.png" % k)
			if true:
				break
	print("CAMPANA ", tag, " gia_pronto=", gia, " al_nero_ms=", pronto_dopo, " fotogramma_max_ms=", peggiore, " lavori_rimasti=", sk.jobs.size())


static func run(m) -> void:
	m.auto_doors = false
	for i in 20:
		await m.get_tree().process_frame
	m.build_area("world")
	m.state = "play"
	m.spawns.clear()
	m.enemies.clear()
	var at := CampanaCine.centro_torre(m)
	var verso := Vector2(1, 1).normalized()
	# A: si cammina verso la torre con prepara attiva
	m.player.position = (at - verso * 60.0) * 16.0
	m.ensure_area(m.player.position, 2)
	for i in 120:
		await m.get_tree().process_frame
	for passo in 20:
		m.player.position = (at - verso * (60.0 - passo * 2.0)) * 16.0
		CampanaCine.prepara(m)
		for i in 30:
			await m.get_tree().process_frame
	m.player.position = (at - verso * 20.0) * 16.0
	await _misura(m, "A", 0)
	m.get_tree().quit(0)
