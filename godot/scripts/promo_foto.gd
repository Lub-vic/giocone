extends RefCounted
## Foto per la promozione (--promofoto=C:/piano.json --dove=C:/cartella): mette in scena un momento vero del gioco nel mondo e
## lo riprende con una camera libera, senza interfaccia. Non salva la partita.
## Il piano e' una lista di {id, evento, dove [celle dal centro di Vespra], verso (gradi), ora, meteo, eroe [celle dal posto],
## guarda [celle], tempi [secondi], cam [[gradi, distanza, altezza, sguardo, obiettivo, spostamento x, z], ...], nemici, anni80, brucia}


static func run(m, file: String) -> void:
	var dove := "user://promo"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--dove="):
			dove = a.trim_prefix("--dove=")
	var tr: SceneTree = m.get_tree()
	var letto: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
	if not letto is Array:
		print("PROMOFOTO piano illeggibile: ", file)
		tr.quit(1)
		return
	var piano: Array = letto
	for i in 20:
		await tr.process_frame
	m.debug_prova = true
	m.testing = true
	m.auto_doors = false
	m.settings["materia"] = 1
	m.settings["auto_fire"] = false
	m.build_area("world")
	m.persist["bosses"] = {"boss_jailer": true}
	Story.flags(m)[Story.INV] = true
	m.player.position = m.cell_pos(m.SEEDS[0]) + Vector2(0, 64)
	m.state = "play"
	var sk := m.skin as W3DSkin
	while not sk.world_on:
		await tr.process_frame
	for ch in m.get_children():
		if ch is CanvasLayer:
			ch.visible = false
	var cam := Camera3D.new()
	cam.far = 400.0
	cam.near = 0.1
	sk.vp.add_child(cam)
	for q: Dictionary in piano:
		await _uno(m, sk, tr, cam, q, dove)
	print("PROMOFOTO FINE")
	tr.quit()


static func _giro(m, sk: W3DSkin, tr: SceneTree, q: Dictionary, tieni: Array, px: Vector2) -> void:
	for e in m.enemies.duplicate():
		if is_instance_valid(e) and not e in tieni and e.position.distance_to(px) < 1100.0:
			e.sref["alive"] = false      # tolto e basta, il gioco lo rimetterebbe subito: in ripresa lampeggia
			m.enemies.erase(e)
			e.queue_free()
	for x in m.pickups.duplicate():
		if is_instance_valid(x):
			m.pickups.erase(x)
			x.queue_free()
	for x in m.props:      # i fogli da raccogliere luccicano: in foto sono macchie bianche
		if is_instance_valid(x) and str(x.kind) == "page":
			x.position = Vector2(-9000, -9000)
	if q.get("senza_paesani", false):      # chi gironzola passa davanti all'obiettivo
		for v in m.villagers:
			if is_instance_valid(v):
				v.visible = false
	m.boss = null
	m.player.hp = m.player.max_hp
	m.player.inv = 1.0
	m.player.position = px
	if q.has("guarda"):
		m.player.face = Vector2(q["guarda"][0], q["guarda"][1]).normalized()
	m.state = "play"
	if q.get("evento", "") != "giorno":
		m.day_t = float(q.get("ora", 0.9))
	m.set_weather(str(q.get("meteo", "")))
	m.weather_t = 9999.0
	m.weather_forced = true
	Chrono.sing80 = bool(q.get("anni80", false))
	Sorprese.quando = 9999.0
	sk.curve = 0.0
	sk.fade_a = float(q.get("vista", 56.0))
	sk.shake = 0.0
	sk._mp("hero_see", 0.0)
	sk.dust.emitting = false      # i granelli davanti all'obiettivo diventano quadrati bianchi
	sk.dust.visible = false
	m.fx.visible = false      # scritte volanti e avvisi
	for ch in m.get_children() + tr.root.get_children():
		if ch is CanvasLayer:
			ch.visible = false
	for x in sk.vp.get_children():      # la lanterna magica dell'aiutante: in foto e' un quadratino bianco nel cielo
		if x.get_class() == "Node3D" and x.get_child_count() == 1 and x.get_child(0) is MeshInstance3D and (x.get_child(0) as MeshInstance3D).get_aabb().size.x < 0.6 and not x is Sorpresa:
			x.visible = false
	m.msg_t = 0.0
	if m.sfx_node != null and m.sfx_node.mus_cur != null:      # la musica si mette al montaggio
		m.sfx_node.mus_cur.volume_db = -80.0
	for x in sk.vp.get_children():
		if x is CPUParticles3D and x.get_aabb().size == Vector3.ZERO:      # un granello solo, fermo a mezz'aria
			x.visible = false
	if sk.weather3d != null:
		for w: Array in sk.weather3d.wisps:
			(w[0] as Node3D).scale = Vector3.ONE * 0.001
	if DebugFasi.scena_in_corso(m):
		await DebugFasi.ferma_scene(m)
	await tr.process_frame


static func _uno(m, sk: W3DSkin, tr: SceneTree, cam: Camera3D, q: Dictionary, dove: String) -> void:
	var id: String = q["id"]
	for k: String in q.get("luci", {}):      # prove delle luci (Materia.luci): "luna" e' [inclinazione, giro]
		var v: Variant = q["luci"][k]
		Materia.luci[k] = Vector2(v[0], v[1]) if v is Array else v
	var p := Vector2(m.SEEDS[int(q.get("bioma", 0))]) + Vector2(q["dove"][0], q["dove"][1])
	var verso := Vector2.from_angle(deg_to_rad(float(q.get("verso", 0.0))))
	if q.has("evento") and not q.get("qui", false):      # solo dove il gioco lo farebbe capitare davvero: il punto buono piu' vicino
		var riga: Array = Sorprese.ELENCO.filter(func(r: Array) -> bool: return r[0] == q["evento"])[0]
		var misura: float = {"autostrada": 12.0, "treno": 12.0, "palazzo": 8.0, "benzinaio": 8.0, "incrocio": 6.0, "giostra": 6.0, "piscina": 6.0}.get(q["evento"], riga[5])
		m.ensure_area(p * 16.0, 3)
		for giro in 900:
			var c := p + Vector2.from_angle(giro * 2.4) * sqrt(giro) * 1.1
			if Sorprese._va_bene(m, sk, q["evento"], c, verso, misura):
				p = c
				break
			if giro == 899:
				print("PROMOFOTO %s: nessun punto vero" % q["id"])
		print("PROMOFOTO %s a %s" % [q["id"], p - Vector2(m.SEEDS[int(q.get("bioma", 0))])])
	var er := p + (Vector2(q["eroe"][0], q["eroe"][1]) if q.has("eroe") else Vector2(0, 4))
	var px := er * 16.0
	m.ensure_area(px, 3)
	sk.cam.make_current()
	for i in 60:
		await _giro(m, sk, tr, q, [], px)
	var t0 := Time.get_ticks_msec()
	while not sk.jobs.is_empty() and Time.get_ticks_msec() - t0 < 25000:
		await _giro(m, sk, tr, q, [], px)
	for i in 40:      # tenuto fermo dove il gioco non lo lascia stare (steccati, muri) verrebbe spinto via a ogni passo: si usa il posto dove si ferma
		await tr.physics_frame
	px = m.player.position
	print("PROMOFOTO %.0f s, coda %d" % [Time.get_ticks_msec() / 1000.0, sk.jobs.size()])
	print("PROMOFOTO %s  asciutto=%s dislivello=%.1f porte=%s libero=%s" % [id, Sorprese._asciutto(m, p, 5.0), Sorprese._dislivello(sk, p, 5.0), Sorprese._porte_lontane(sk, p, 8.0), sk.world_free(px, 6.0)])
	print("PROMOFOTO attorno: ", m.props.filter(func(x) -> bool: return is_instance_valid(x) and x.position.distance_to(p * 16.0) < 200.0).map(func(x) -> String: return str(x.kind)))
	print("PROMOFOTO fuochi: ", sk._lam_cand.slice(0, 9).map(func(c: Array) -> Array: return [snappedf(sqrt(c[0]), 0.1), (c[1] as Vector4) - Vector4(px.x / 16.0, 0, px.y / 16.0, 0)]))
	sk._tilt_cull(sk.vp)
	var s: Sorpresa = null
	if q.has("evento"):
		if is_instance_valid(Sorprese.attuale):
			Sorprese.attuale.chiudi()
		if q["evento"] == "eco":
			Sorprese.orme = range(60).map(func(i): return p + Vector2(4.0 - i * 0.06, 0.0))
		s = Sorpresa.new()
		Sorprese.attuale = s
		s.avvia(m, q["evento"], p, verso)
	var tieni: Array = []
	for n: Array in q.get("nemici", []):      # [tipo, x, y]
		var e: Enemy = m.spawn_enemy(n[0], (p + Vector2(n[1], n[2])) * 16.0)
		e.awake = bool(q.get("svegli", false))
		tieni.append(e)
	if q.has("brucia"):
		var pz: Array = Incendio.pezzi(sk, p * 16.0, 300.0).filter(func(v: Dictionary) -> bool: return v.has("casa") if q["brucia"] == "casa" else str(v["kind"]) == q["brucia"])
		pz.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["px"] as Vector2).distance_to(p * 16.0) < (b["px"] as Vector2).distance_to(p * 16.0))
		if pz.is_empty():
			print("PROMOFOTO niente da bruciare")
		else:
			print("PROMOFOTO brucia a ", (pz[0]["px"] as Vector2) / 16.0 - Vector2(m.SEEDS[0]))
			Incendio.attacca(sk, pz[0], 0)
	if q.has("misura"):      # [[nome, luci], ...]: tempi di disegno a confronto, a turno nello stesso avvio
		var rid := sk.vp.get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(rid, true)
		sk.cam.make_current()
		var tempi := {}
		for giro in 4:
			for voce: Array in q["misura"]:
				for c: String in voce[1]:
					Materia.luci[c] = voce[1][c]
				for i in 110:
					var raf := int((voce[1] as Dictionary).get("raffica", 0))      # tanti nemici in cerchio che lanciano tutti insieme
					LuciMagiche.forza = float((voce[1] as Dictionary).get("forza", 3.2))
					if raf > 0 and i % 25 == 0:
						for j in raf:
							var da := Vector2.from_angle(TAU * j / raf) * 5.0
							m.spawn_projectile((sk.pos + da) * 16.0, -da.normalized().rotated(0.35), 90.0, 0.0, 0.0, ["fire", "dark", "ice", "poison", "soul", "blood"][j % 6])
							if j % 3 == 0:
								var hz := Hazard.new()
								hz.setup(m, 26.0, 0.35, 0.15, 0.0, 0.0, Color(0.7, 0.3, 1.0))
								hz.position = (sk.pos + da * 0.7) * 16.0
								m.fx.add_child(hz)
					for j in int((voce[1] as Dictionary).get("magie", 0)):      # tante luci magiche attorno all'eroe
						sk.magia.tieni("prova%d" % j, sk.pos + Vector2.from_angle(j * 1.05 + i * 0.05) * 3.0, 1.3, Color(0.6, 0.3, 1.0), 3.8, 8.0)
					await _giro(m, sk, tr, q, [], px + Vector2(sin(i * 0.1) * 24.0, 0))      # l'eroe si muove: le ombre si ridisegnano
					if i > 50:
						tempi.get_or_add(voce[0], []).append([RenderingServer.viewport_get_measured_render_time_gpu(rid), RenderingServer.viewport_get_measured_render_time_cpu(rid)])
		for nome: String in tempi:
			var g: Array = tempi[nome].map(func(x: Array) -> float: return x[0])
			var c: Array = tempi[nome].map(func(x: Array) -> float: return x[1])
			g.sort()
			c.sort()
			print("PROMOFOTO misura %s: scheda %.2f ms, processore %.2f ms" % [nome, g[g.size() / 2], c[c.size() / 2]])
	var t := 0.0
	var k := 0
	for c: Array in q.get("lancia", []):      # magie in volo: ["dardo"/"nova"/...] da Kilgore, oppure [stile, x, y, dx, dy] da un nemico
		if c.size() == 1:
			m.player.known = ["dardo", "nova", "fulmine", "gelo", "cura", "scudo"]
			m.player.mana = 999.0
			m.player.spells[0] = c[0]
			m.player.spell_cd[0] = 0.0
			m.player.cast(0)
		else:
			m.spawn_projectile((p + Vector2(c[1], c[2])) * 16.0, Vector2(c[3], c[4]), 30.0, 0.0, 0.0, c[0])
	if q.has("cammina"):      # {"a": [celle], "scatti": n, "secondi": s}: l'eroe va da "eroe" ad "a" con la visuale di gioco (luci e ombre in moto)
		var cw: Dictionary = q["cammina"]
		var arrivo := (p + Vector2(cw["a"][0], cw["a"][1])) * 16.0
		var quanti := int(cw.get("scatti", 8))
		sk.cam.make_current()
		for i in quanti:
			for j in int(float(cw.get("secondi", 4.0)) * 60.0 / quanti):
				await _giro(m, sk, tr, q, tieni, px.lerp(arrivo, (i + j / (float(cw.get("secondi", 4.0)) * 60.0 / quanti)) / quanti))
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_png("%s/%s_p%d.png" % [dove, id, i])
			var cosa: Array = []
			for ri in sk.pool.size():
				var l: OmniLight3D = sk.pool[ri]
				if l.visible:
					cosa.append("%d%s (%.1f %.1f %.1f) e%.2f" % [ri, "*" if l.shadow_enabled else "", l.position.x - p.x, l.position.y - sk.elev_at(l.position.x, l.position.z), l.position.z - p.y, l.light_energy])
			print("CAMMINA ", i, " eroe ", m.player.position / 16.0 - p, " ", cosa)
	LuciMagiche.forza = float(q.get("magia", 3.2))
	var fatte := 0
	for quando: float in q.get("tempi", [3.0]):
		cam.current = false
		sk.cam.make_current()
		while t < quando:
			await _giro(m, sk, tr, q, tieni, px)
			t += minf(m.get_process_delta_time(), 0.1)
			if s != null and is_instance_valid(s) and not q.get("scuoti", false):
				m.shake(0.0)
		if fatte % 2 == 0:
			sk._tilt_cull(sk.vp)
		var fermo: bool = q.get("ferma", true)
		var n := 0
		for c: Array in q["cam"]:
			if c.is_empty():      # [] = la visuale vera di gioco
				cam.current = false
				sk.cam.make_current()
				await tr.process_frame
				await RenderingServer.frame_post_draw
				m.get_viewport().get_texture().get_image().save_png("%s/%s_%d%s.png" % [dove, id, k, char(97 + n)])
				n += 1
				continue
			var sp := Vector2(c[5], c[6]) if c.size() > 6 else Vector2.ZERO
			var meta := p + sp
			var y := sk.elev_at(meta.x, meta.y)
			var a := deg_to_rad(_libera(sk, meta, y, c))
			var occhio := meta + Vector2(sin(a), cos(a)) * float(c[1])
			var yo := maxf(sk.elev_at(occhio.x, occhio.y) + 0.35, y + float(c[2]))
			cam.fov = float(c[4]) if c.size() > 4 else 40.0
			cam.position = Vector3(occhio.x, yo, occhio.y)
			cam.look_at(Vector3(meta.x, y + float(c[3]), meta.y), Vector3.UP)
			cam.make_current()
			var ts := Engine.time_scale
			Engine.time_scale = 0.02 if fermo else 1.0      # tutte le inquadrature dello stesso istante
			m.player.visible = true
			for i in 5:
				await _giro(m, sk, tr, q, tieni, px)
				cam.make_current()
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_png("%s/%s_%d%s.png" % [dove, id, k, char(97 + n)])
			Engine.time_scale = ts
			n += 1
		k += 1
		fatte += 1
	# una clip: {"film": {"da": s, "dura": s, "cam": [gradi, distanza, altezza, sguardo, obiettivo], "fin": [...]}}, da lanciare con
	# --fixed-fps 30; i fotogrammi vanno in <dove>/<id>_film/ e li monta ffmpeg
	if q.has("film"):
		var fi: Dictionary = q["film"]
		DirAccess.make_dir_recursive_absolute("%s/%s_film" % [dove, id])
		while t < float(fi["da"]):
			await _giro(m, sk, tr, q, tieni, px)
			t += m.get_process_delta_time()
		var quanti := int(float(fi["dura"]) * 30.0)
		var gira := _libera(sk, p, sk.elev_at(p.x, p.y), fi["cam"]) - float(fi["cam"][0])
		print("REGIA %s da %d" % [id, Engine.get_process_frames()])
		for i in quanti:
			var u := smoothstep(0.0, 1.0, i / float(quanti))
			var c := PackedFloat32Array()
			for j in 5:
				c.append(lerpf(float(fi["cam"][j]), float((fi.get("fin", fi["cam"]) as Array)[j]), u))
			var a := deg_to_rad(c[0] + gira)
			var y := sk.elev_at(p.x, p.y)
			var occhio := p + Vector2(sin(a), cos(a)) * c[1]
			cam.fov = c[4]
			cam.position = Vector3(occhio.x, maxf(sk.elev_at(occhio.x, occhio.y) + 0.35, y + c[2]), occhio.y)
			cam.look_at(Vector3(p.x, y + c[3], p.y), Vector3.UP)
			cam.make_current()
			await _giro(m, sk, tr, q, tieni, px)
			cam.make_current()
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_jpg("%s/%s_film/%04d.jpg" % [dove, id, i], 0.93)
	cam.current = false
	sk.cam.make_current()
	if s != null and is_instance_valid(s):
		s.chiudi()
	Sorprese._poi.clear()
	Incendio.via(sk)
	for e in tieni:
		if is_instance_valid(e):
			m.enemies.erase(e)
			e.queue_free()


## la visuale libera piu' vicina a quella chiesta: niente muri, tende o lapidi davanti all'obiettivo (gradi)
static func _libera(sk: W3DSkin, meta: Vector2, y: float, c: Array) -> float:
	for g in 41:
		var gradi := float(c[0]) + 6.0 * ceilf(g / 2.0) * (1.0 if g % 2 else -1.0)
		var a := deg_to_rad(gradi)
		var occhio := meta + Vector2(sin(a), cos(a)) * float(c[1])
		var yo := maxf(sk.elev_at(occhio.x, occhio.y) + 0.35, y + float(c[2]))
		var ok := true
		for u in 9:
			var k := u / 12.0
			var pt := occhio.lerp(meta, k)
			ok = ok and Ingombri.alto(sk, pt, 1.1 if u < 4 else 0.4) + sk.elev_at(pt.x, pt.y) < lerpf(yo, y + float(c[3]), k) - 0.25
		if ok:
			return gradi
	return float(c[0])
