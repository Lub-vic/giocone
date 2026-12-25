class_name CastelloTest
extends RefCounted
## Prova (--castellotest): in volo con l'UFO si abbattono a pezzi le grandi strutture (castelli, forti, villaggi
## abbandonati) e una casa; dopo ogni colpo misura il fotogramma piu' lungo. Poi il riavvolgimento e l'uscita devono
## rimettere tutto. Scatti in user://castello_*.png. Non salva la partita.

const COLPI := 8


static func run(m) -> void:
	var tree: SceneTree = m.get_tree()
	for i in 20:
		await tree.process_frame
	m.persist["bosses"]["boss_jailer"] = true
	if m.area != "world":
		m._do_change("world")
	m.state = "play"
	m.player.position = m.cell_pos(m.free_near(m.SEEDS[0] + Vector2i(0, 5)))
	m.ensure_area(m.player.position, 2)
	for i in 150:
		await tree.process_frame
	m.state = "play"
	m._debug_build_list()
	m._debug_activate_mode("ufo_flight")
	for i in 60:
		await tree.process_frame
	var sk: W3DSkin = m.skin
	var u = m.ufo
	var visti := {}
	var luoghi: Array = []
	for mg in sk.megas:
		if W3DStructs.radius(str(mg[0])) > u.HUGE and not visti.has(str(mg[0])):
			visti[str(mg[0])] = true
			luoghi.append([str(mg[0]), (mg[1] as Vector2) + sk.world_off])
	luoghi.append(["villaggio", Vector2(m.SEEDS[0])])
	var peggio := 0.0
	for l: Array in luoghi:
		u.at = l[1]
		u.vel = Vector2.ZERO
		u.aim = Vector2(0, 8)
		for i in 130:
			await tree.process_frame
			m.state = "play"
		var calmo := await _picco(m, 30)
		var riga: Array = []
		var tagli: Array = []
		for c in COLPI:
			var vivi: Array = u.targets_near(u.at, 18.0).filter(func(t): return t.has("wall") or l[0] == "villaggio")
			if vivi.is_empty():
				break
			vivi.sort_custom(func(a, b): return str(a["id"]) < str(b["id"]))
			var t: Dictionary = vivi[(c * 37) % vivi.size()]
			var t0 := Time.get_ticks_usec()
			u._damage(t, 99999.0)
			tagli.append(snappedf((Time.get_ticks_usec() - t0) / 1000.0, 0.1))
			riga.append(await _picco(m, 25))
		if not riga.is_empty():
			peggio = maxf(peggio, riga.max())
		m.get_viewport().get_texture().get_image().save_png("user://castello_%s.png" % l[0])
		print("CASTELLO ", l[0], " fermo=", calmo, " picchi_ms=", riga, " colpo_ms=", tagli)
	print("CASTELLO PEGGIORE ms=", peggio, " distrutti=", u.gone.size())
	if true:
		await _ritorno(m, sk, u)
	print("CASTELLO FINE")
	tree.quit()


## tutto torna com'era: l'ultimo luogo si confronta triangolo per triangolo
static func _ritorno(m, sk: W3DSkin, u) -> void:
	print("CASTELLO pezzi nascosti prima=", W3DVivo.stato(sk))
	m.ufo_stop()
	for i in 40:
		await m.get_tree().process_frame
	print("CASTELLO pezzi nascosti dopo l'uscita=", W3DVivo.stato(sk), " elenchi=", [sk.ufo_cut.size(), sk.ufo_holes.size(), sk.ufo_rubble.size(), sk.ufo_gone_cells.size()])
	m.get_viewport().get_texture().get_image().save_png("user://castello_dopo.png")


static func _picco(m, n: int) -> float:
	var top := 0.0
	var prima := Time.get_ticks_usec()
	for i in n:
		await m.get_tree().process_frame
		var ora := Time.get_ticks_usec()
		top = maxf(top, (ora - prima) / 1000.0)
		prima = ora
	return snappedf(top, 0.1)
