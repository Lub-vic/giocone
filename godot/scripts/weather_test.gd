class_name WeatherTest
extends RefCounted
## Prova (--meteotest): al villaggio mette uno dopo l'altro sereno, pioggia, temporale, neve e nebbia, controlla che si
## accendano gli effetti giusti, che nei fondali speciali il cielo si spenga e che il meteo cambi anche da solo. Scatti
## dall'alto e in prima persona in user://meteo_*.png. Non salva la partita.

static var errors: Array[String] = []


static func check(ok: bool, what: String) -> void:
	if not ok:
		errors.append(what)
	print("METEO ", "ok      " if ok else "ERRORE  ", what)


static func frames(m, n: int, hold: Vector2) -> void:
	for i in n:
		m.player.hp = m.player.max_hp
		m.player.inv = 1.0
		m.player.position = hold
		m.enemies.clear()
		if m.state != "play":
			m.state = "play"
		await m.get_tree().process_frame


static func shot(m, file: String) -> void:
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://meteo_%s.png" % file)


## luminosita' media dello schermo (si salta la parte alta con la barra e la mappa)
static func brightness(m) -> float:
	var img: Image = m.get_viewport().get_texture().get_image()
	var sum := 0.0
	var n := 0
	for y in range(img.get_height() / 4, img.get_height() * 3 / 4, 12):
		for x in range(0, img.get_width(), 12):
			sum += img.get_pixel(x, y).get_luminance()
			n += 1
	return sum / maxf(1.0, n)


static func run(m) -> void:
	errors.clear()
	m.auto_doors = false
	for i in 20:
		await m.get_tree().process_frame
	m.build_area("world")
	m.state = "play"
	m.persist["bosses"] = {"boss_jailer": true}
	Story.flags(m)[Story.INV] = true
	m.spawns.clear()
	var fc: Vector2i = m.SEEDS[0] + Story.FIRE_OFF
	m.ensure_area(m.cell_pos(fc), 2)
	for p in m.props:
		if p.kind == "bonfire" and Vector2(p.cell).distance_to(Vector2(fc)) < 3.0:
			m.light_bonfire(p)
	var home: Vector2 = m.cell_pos(fc + Vector2i(-4, 3))
	m.weather_t = 9999.0
	m.set_weather("")
	await frames(m, 400, home)
	var sk: W3DSkin = m.skin
	var sky: W3DWeather = sk.weather3d
	check(sky != null, "il meteo 3D c'e'")
	if sky == null:
		m.get_tree().quit(1)
		return
	check(sk.env.background_mode == Environment.BG_SKY, "all'aperto c'e' il cielo")
	for w: String in ["", "rain", "storm", "snow", "fog"]:
		var tag := "sereno" if w == "" else w
		m.set_weather(w)
		m.weather_t = 9999.0
		m.weather_forced = true
		await frames(m, 330, home)
		check(sky.rain.emitting == (w in ["rain", "storm"]), "%s: pioggia %s" % [tag, "accesa" if w in ["rain", "storm"] else "spenta"])
		check(sky.snow.emitting == (w == "snow"), "%s: neve %s" % [tag, "accesa" if w == "snow" else "spenta"])
		if w == "fog":
			check(sk.env.fog_density > 0.015, "nebbia: la foschia si infittisce (%.4f)" % sk.env.fog_density)
		if w == "snow":
			check(sky.cover > 0.05, "neve: comincia a posarsi (%.2f)" % sky.cover)
			sky.cover = 1.0      # per lo scatto: coltre completa
			await frames(m, 5, home)
		await shot(m, tag + "_alto")
		if w == "storm":
			# il lampo deve schiarire davvero l'immagine: lo si tiene acceso per qualche fotogramma e si misura
			sky.next_bolt = 999.0
			sky.flash = 0.0
			await frames(m, 30, home)
			await RenderingServer.frame_post_draw
			var before := brightness(m)
			sky.strike()
			sky.next_bolt = 999.0
			check(sky.flash > 0.5, "temporale: arriva il lampo")
			for k0 in 4:
				sky.flash = 0.9
				await m.get_tree().process_frame
			await shot(m, "lampo_alto")
			var after := brightness(m)
			check(after > before * 1.25, "il lampo schiarisce l'immagine: da %.3f a %.3f" % [before, after])
		sk.fpv_set(true)
		sk.fpv_yaw = 0.55
		sk.fpv_pitch = 0.2
		for k in 90:
			sk.fpv_yaw = 0.55
			sk.fpv_pitch = 0.2
			await frames(m, 1, home)
		await shot(m, tag + "_fps")
		if w == "":
			for k in 40:
				sk.fpv_yaw = 0.55
				sk.fpv_pitch = 0.62
				await frames(m, 1, home)
			await shot(m, "cielo")
		sk.fpv_set(false)
		await frames(m, 30, home)
	# LE ORE: la luce cambia, ma anche a mezzogiorno il mondo resta cupo
	m.set_weather("")
	m.weather_t = 9999.0
	sky.cover = 0.0      # senza la coltre dello scatto con la neve
	var light := {}
	for hour: Array in [["notte", 0.0], ["alba", 0.255], ["giorno", 0.5], ["tramonto", 0.745]]:
		for k1 in 150:
			m.day_t = float(hour[1])
			await frames(m, 1, home)
		await RenderingServer.frame_post_draw
		light[hour[0]] = brightness(m)
		await shot(m, "ora_%s_alto" % hour[0])
		sk.fpv_set(true)
		for k2 in 90:
			m.day_t = float(hour[1])
			sk.fpv_yaw = 0.55
			sk.fpv_pitch = 0.24
			await frames(m, 1, home)
		await shot(m, "ora_%s_fps" % hour[0])
		sk.fpv_set(false)
		await frames(m, 20, home)
	print("METEO    luminosita' media dall'alto: ", light)
	check(light["giorno"] > light["notte"] * 1.25, "di giorno c'e' piu' luce che di notte")
	check(light["alba"] > light["notte"] and light["alba"] < light["giorno"] * 1.05, "l'alba sta in mezzo")
	check(light["giorno"] < 0.33, "anche a mezzogiorno resta cupo (%.3f)" % light["giorno"])
	m.day_t = 0.5
	# LA FOSCHIA DEI BIOMI: segue le densita' del gioco, e i banchi si vedono
	var thick := {}
	for bio in [0, 3, 1, 6]:
		var c: Vector2i = m.free_near(m.SEEDS[bio] + Vector2i(9, 9))
		var at: Vector2 = m.cell_pos(c)
		m.ensure_area(at, 2)
		for k3 in 420:
			m.day_t = 0.4
			await frames(m, 1, at)
		thick[bio] = sky.haze
		var shown: int = sky.wisps.filter(func(r): return (r[0] as Node3D).visible).size()
		print("METEO    bioma ", bio, " foschia ", snappedf(sky.haze, 0.01), " banchi ", shown, " densita' ", snappedf(sk.env.fog_density, 0.0001))
		await shot(m, "foschia_%d_alto" % bio)
		sk.fpv_set(true)
		for k4 in 90:
			m.day_t = 0.4
			sk.fpv_yaw = 0.55
			sk.fpv_pitch = 0.0
			await frames(m, 1, at)
		await shot(m, "foschia_%d_fps" % bio)
		sk.fpv_set(false)
		await frames(m, 20, at)
	check(thick[3] > thick[1] - 0.12 and thick[3] > thick[0] + 0.15 and thick[0] > thick[6] + 0.1,
			"palude piu' fitta del villaggio, fonderie quasi limpide")
	await frames(m, 60, home)
	# nel sogno il cielo del mondo non deve comparire
	m.set_weather("rain")
	await frames(m, 60, home)
	W3DDream.play(m, 6, Callable())
	for i in 20:
		await m.get_tree().process_frame
	check(sk.env.background_mode == Environment.BG_COLOR and not sky.rain.emitting, "nel sogno niente cielo e niente pioggia")
	sk.cine.finish()
	await frames(m, 20, home)
	check(sk.env.background_mode == Environment.BG_SKY, "finito il sogno il cielo torna")
	# il tempo cambia anche da solo
	m.weather_forced = false
	var seen := {}
	for i2 in 400:
		m.weather_t = 0.0
		m.update_weather(0.1)
		seen[m.weather] = true
	check(seen.has("") and seen.has("rain") and seen.has("storm") and seen.has("fog"), "da solo capitano sereno, pioggia, temporale e nebbia: " + str(seen.keys()))
	check(not seen.has("snow"), "fuori dalla vetta non nevica")
	print("METEO ESITO=", "OK" if errors.is_empty() else "FALLITO (%d errori)" % errors.size())
	m.get_tree().quit(0 if errors.is_empty() else 1)
