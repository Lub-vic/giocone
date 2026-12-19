extends RefCounted
## Prova (--rotturetest): nei blocchi caricati attorno all'eroe, quali pezzi ci sono (per tipo) e quali si rompono. Non salva.


static func run(m) -> void:
	m.auto_doors = false
	for i in 20:
		await m.get_tree().process_frame
	m.build_area("world")
	m.state = "play"
	m.ensure_area(m.player.position, 3)
	for i in 400:
		await m.get_tree().process_frame
	var sk: W3DSkin = m.skin
	var pezzi := {}
	var rompibili := {}
	var cotti := 0
	for ck in sk.chunks:
		var ch: Dictionary = sk.chunks[ck]
		for p: Dictionary in ch.get("pieces", []):
			var kd := str(p["kind"])
			pezzi[kd] = int(pezzi.get(kd, 0)) + 1
			if not (p.get("breakables", []) as Array).is_empty():
				rompibili[kd] = int(rompibili.get(kd, 0)) + 1
		for b in ch.get("breakables", []):
			var kb := "BR_" + str(b["kind"])
			rompibili[kb] = int(rompibili.get(kb, 0)) + 1
	print("ROTTURE blocchi=", sk.chunks.size())
	print("ROTTURE pezzi per tipo=", pezzi)
	print("ROTTURE rompibili=", rompibili)
	# colpi veri contro un pezzo di ogni tipo: spada e bastone (l'arma di Kilgore, la piu' debole)
	for arma in ["sword", "staff"]:
		var fatti := {}
		for ck in sk.chunks:
			for p: Dictionary in sk.chunks[ck].get("pieces", []):
				var kd := str(p["kind"])
				if fatti.has(kd) or kd == "field" or not (p.get("doors", []) as Array).is_empty():
					continue
				var chiave: String = sk._world_prop_key(p["p"])
				if m.persist["broken"].has(chiave):
					continue
				fatti[kd] = true
				var da: Vector2 = p["p"]
				var dirv := Vector2.RIGHT
				if p.has("a"):
					da = ((p["a"] as Vector2) + (p["b"] as Vector2)) * 0.5
					dirv = ((p["b"] as Vector2) - (p["a"] as Vector2)).normalized().orthogonal()
				m.player.position = (da - dirv * 1.0 + sk.world_off) * Game.TS
				m.player.face = dirv
				var colpi := 0
				while colpi < 400 and not m.persist["broken"].has(chiave):
					m.world_strike(m.player.position, m.player.face, 27.0, 0.9, 1.0, arma)
					colpi += 1
				print("ROTTURE ", arma, " ", kd, " rotto=", m.persist["broken"].has(chiave), " colpi=", colpi)
	m.get_tree().quit(0)
