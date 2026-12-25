class_name PaeseTest
extends RefCounted
## Prova (--paesetest): un giorno intero nel villaggio. Ognuno ha una casa e un posto, sono sparsi, la sera rientrano dalle
## porte, certe case si chiudono a chiave, la mattina escono. Nessuno compare o sparisce in vista lontano da una porta.
## Scatti in user://paese_*.png. Non salva la partita.


static func run(m) -> void:
	m.auto_doors = false
	m.testing = true
	for i in 20:
		await m.get_tree().process_frame
	m.build_area("world")
	m.state = "play"
	m.persist["bosses"] = {"boss_jailer": true}
	Story.flags(m)[Story.INV] = true
	m.day_t = 0.45
	var cen: Vector2 = m.cell_pos(m.SEEDS[0])
	m.player.position = cen + Vector2(0, 64)
	var errori := []
	var t0 := Time.get_ticks_msec()
	while not PaeseVivo.pronta(0) and Time.get_ticks_msec() - t0 < 60000:
		await _fermo(m)
	if not PaeseVivo.pronta(0):
		print("PAESE ERRORI: il paese non e' mai pronto")
		m.get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--urti"):      # solo gli urti fra paesani (urti_test.gd)
		await UrtiTest.run(m)
		return
	var z: Dictionary = PaeseVivo.zone[0]
	var case_ab := (z["porte"] as Dictionary).values().filter(func(p): return not (p["abit"] as Array).is_empty())
	print("PAESE pronto dopo ", Time.get_ticks_msec() - t0, " ms; porte ", z["porte"].size(), ", case abitate ", case_ab.size(), ", con chiave ", case_ab.filter(func(p): return p["chiave"]).size(), ", posti ", z["luoghi"].size())
	var occhio := {}      # paesano -> era visibile
	var gente: Array = m.villagers.filter(func(v): return v.region == 0 and not v.echo)
	pass
	var orologio := Time.get_ticks_msec()
	var costo := 0
	var quanti := 0
	for k in 200:
		await _fermo(m)
		var u := Time.get_ticks_usec()
		PaeseVivo.step(m, 0.0)
		costo += Time.get_ticks_usec() - u
		quanti += 1
	print("PAESE costo del paese: ", snappedf(float(costo) / quanti / 1000.0, 0.01), " ms a fotogramma; fotogrammi al secondo ", snappedf(200000.0 / (Time.get_ticks_msec() - orologio), 0.1))
	var foto := 0
	var salti := 0
	var dt_prima := 0.0
	var prima := {}
	var massimo := 0.0
	var fasi := [[0.45, 0.49, "giorno"], [0.77, 0.9, "sera"], [0.235, 0.36, "mattina"]]
	var solo := ""
	for a in OS.get_cmdline_user_args():      # --fase=giorno|sera|mattina: una parte sola
		if a.begins_with("--fase="):
			solo = a.substr(7)
	for f: Array in fasi:
		if solo != "" and solo != str(f[2]):
			continue
		m.day_t = f[0]
		if solo == "mattina":
			PaeseVivo.riassesta(m)
		if f[2] == "mattina":      # senza salti: si lascia venire giorno
			for v in gente:
				occhio.erase(v)
		var n := 0
		var porta_vista := false
		while absf(m.day_t - float(f[1])) > 0.003 and n < 9000 and not (f[2] != "giorno" and n > 900 and _finito(gente, f[2])):
			n += 1
			if n % 600 == 0:
				print("PAESE ... ", f[2], " fotogramma ", n, " ore ", m.day_clock(), " stato ", m.state, " area ", m.area, " in giro ", gente.filter(func(v): return v.visible).size())
			await _fermo(m)
			for v in gente:
				if not is_instance_valid(v) or v.dead:
					continue
				if occhio.has(v) and occhio[v] != v.visible and v.position.distance_to(m.player.position) < 40.0 * 16.0:
					var d: float = v.position.distance_to(v.porta["soglia"]) if not v.porta.is_empty() else 1e9
					if d > 40.0:
						errori.append("%s %s in vista a %d px dalla porta (%s)" % [v.nm, "compare" if v.visible else "sparisce", int(d), v.state])
				if prima.has(v) and v.visible and occhio.get(v, false) and (prima[v] as Vector2).distance_to(v.position) > 4.0 + 50.0 * maxf(m.get_process_delta_time(), dt_prima) and v.position.distance_to(m.player.position) < 40.0 * 16.0:
					salti += 1
				prima[v] = v.position
				occhio[v] = v.visible
			dt_prima = m.get_process_delta_time()
			if not porta_vista:
				for v in gente:      # la camera va davanti a una porta che si apre, e la fotografa
					if v.state in ["entra", "esce"] and not v.porta.is_empty() and float(v.porta["ang"]) > 0.02 and (v.porta["dir"] as Vector2).y > 0.3:
						porta_vista = true
						m.settings["tilt"] = 3
						m.player.position = (v.porta["fronte"] as Vector2) + (v.porta["dir"] as Vector2) * 14.0 + Vector2(38, 14)
						pass
						for q in 8:
							for w in 5:
								await _fermo(m)
							await _scatto(m, "%s_porta_%d" % [f[2], q])
						pass
						occhio.clear()      # durante le foto non si e' guardato
						prima.clear()
						m.settings["tilt"] = 0
						break
			if n == 500 and f[2] == "giorno":
				var sparsi: Array = gente.map(func(v): return int(v.position.distance_to(cen) / 16.0))
				sparsi.sort()
				print("PAESE distanze dal centro in celle: ", sparsi)
				for q in 4:
					m.player.position = cen + [Vector2(0, 40), Vector2(-260, -60), Vector2(230, 90), Vector2(40, -260)][q]
					for w in 40:
						await _fermo(m)
					await _scatto(m, "giorno_%d" % q)
				occhio.clear()
				prima.clear()
		var fuori: Array = gente.filter(func(v): return is_instance_valid(v) and v.visible)
		print("PAESE ", f[2], " ore ", m.day_clock(), " luce ", snappedf(m.day_light(), 0.01), ": fuori ", fuori.size(), ", dentro ", gente.size() - fuori.size(), ", case serrate ", case_ab.filter(func(p): return p["serrata"]).size(), " stati ", gente.map(func(v): return v.state))
		if f[2] == "sera":
			if not fuori.is_empty():
				errori.append("di notte sono ancora fuori: %s" % str(fuori.map(func(v): return "%s %s %s casa a %d; urto %.1f via %d in %s, vicini %s" % [v.nm, v.state, v.fermo_t, int(v.position.distance_to(v.home_door)), v.urto_t, v.via.size(), v.position,
					PaesaniUrti._attorno(v, v.position)])))
			var chiuse := case_ab.filter(func(p): return p["serrata"])
			if chiuse.is_empty():
				errori.append("nessuna casa chiusa a chiave")
			else:
				print("PAESE porta serrata: ", m.door_lock_msg(str(chiuse[0]["dest"])))
				var senza := chiuse.filter(func(p): return not m.doors.any(func(d): return str(d["dest"]) == str(p["dest"])))
				print("PAESE case serrate che Kilgore non puo' comunque aprire: ", senza.map(func(p): return [p["dest"], p["gp"], m.doors.filter(func(d): return (d["pos"] as Vector2).distance_to(p["soglia"]) < 60.0)]))
				if senza.size() == chiuse.size():
					errori.append("nessuna porta serrata e' fra gli ingressi del gioco")
		elif fuori.size() < gente.size() * 0.7:
			errori.append("%s: fuori solo in %d" % [f[2], fuori.size()])
	print("PAESE spostamenti a scatto in vista: ", salti)
	if salti > 0:
		errori.append("%d spostamenti a scatto" % salti)
	pass
	print("PAESE TUTTO OK" if errori.is_empty() else "PAESE ERRORI %d: %s" % [errori.size(), "\n   ".join(errori.slice(0, 25))])
	m.get_tree().quit()


static func _fermo(m) -> void:
	m.player.hp = m.player.max_hp
	for e in m.enemies.duplicate():      # niente mostri: si guarda la vita del paese
		if is_instance_valid(e) and e.position.distance_to(m.player.position) < 900.0:
			m.enemies.erase(e)
			e.queue_free()
	await m.get_tree().process_frame


static func _scatto(m, nome: String) -> void:
	if DisplayServer.get_name() == "headless":      # senza grafica niente foto
		return
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://paese_%s.png" % nome)


## la sera: tutti dentro e le porte gia' richiuse; la mattina: tutti in giro
static func _finito(gente: Array, fase: String) -> bool:
	for v in gente:
		if is_instance_valid(v) and (v.state != "inside" or float(v.porta["ang"]) > 0.0 or float(v.porta["chiusa_t"]) > 0.0 if fase == "sera" else v.state != "work"):
			return false
	return true
