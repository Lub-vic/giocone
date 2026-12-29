extends RefCounted
## Prova (--cineconfronto): fotografa ogni cutscene com'e' in gioco, partendo da un'ora e un meteo a scelta, per vedere se
## cambia aspetto. --ora=0.3 --meteo=storm --mie (carica le impostazioni di chi gioca) --solo=rampino,svolta --dove=C:/cartella
## --nome=a. --lungo=900 = fin dove guardare (fotogrammi): oltre ai tempi fissi si fotografa ogni testo che compare. Stampa anche il colore medio di ogni scatto. Non salva la partita.

static var TEMPI := [75, 165, 270]      # --tempi=500,900 per guardare piu' avanti


static func run(m) -> void:
	var a := {"ora": "0.3", "meteo": "", "solo": "", "dove": "user://cine", "nome": "a", "lungo": "270"}
	var mie := false
	for s: String in OS.get_cmdline_user_args():
		mie = mie or s == "--mie"
		for k: String in a.keys():
			if s.begins_with("--" + k + "="):
				a[k] = s.get_slice("=", 1)
	if mie:
		m.load_settings()
		m.settings["master"] = 0
		m.apply_settings()
	if "--nuova" in OS.get_cmdline_user_args():      # la grafica nuova
		m.settings["materia"] = 1
	for q: String in OS.get_cmdline_user_args():
		if q.begins_with("--tempi="):
			TEMPI = Array(q.get_slice("=", 1).split(",")).map(func(z: String) -> int: return int(z))
	for i in 20:
		await m.get_tree().process_frame
	m.debug_prova = true
	m.testing = false
	m.build_area("world")
	m.persist["bosses"]["boss_jailer"] = true
	if a["solo"].begins_with("a"):      # le scene dentro le missioni: il rapimento non deve partirci sopra
		Story.flags(m)[Story.ESCAPE_INTRO] = true
		Story.flags(m)[W3DCine.FLAG] = true
	m.state = "play"
	while not (m.skin as W3DSkin).world_on:
		await m.get_tree().process_frame
	for i in 60:      # la partita appena aperta puo' far partire da sola le luci sul villaggio: non deve finire sotto le altre
		await m.get_tree().process_frame
		if DebugFasi.scena_in_corso(m):
			await DebugFasi.ferma_scene(m)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(a["dove"]))
	for v: Array in DebugFasi.CUTSCENE:
		var id := str(v[0])
		var nome := id.trim_prefix("cut:").replace(":", "-")      # anche quelle dentro le missioni: --solo=a3_via-casellante
		if id == "#" or (not id.begins_with("cut:") and not nome in Array(str(a["solo"]).split(","))) or id in ["cut:vittoria", "cut:finale", "cut:titolo2"]:
			continue
		if a["solo"] != "" and not nome in Array(str(a["solo"]).split(",")):
			continue
		m.day_t = float(a["ora"])
		m.set_weather(a["meteo"])
		m.weather_t = 9999.0
		m.weather_forced = true
		for i in 90:      # il cielo si assesta su quell'ora
			await m.get_tree().process_frame
		await DebugFasi.avvia(m, id)
		var n := 0
		for i in 300:
			if DebugFasi.scena_in_corso(m):
				break
			await m.get_tree().process_frame
		var da_f := 0      # da quando si misura la fluidita'
		var da_t := Time.get_ticks_usec()
		var visti := {}      # testo -> da quanti fotogrammi si legge
		for f in maxi(TEMPI[-1], int(a["lungo"])) + 1:
			await m.get_tree().process_frame
			if is_instance_valid(RampinoStoria.corrente) and RampinoStoria.corrente.parte == 1 and is_instance_valid(RampinoStoria.corrente._pezzo):      # il tetto si gioca: qui si gioca da solo
				var te: Node = RampinoStoria.corrente._pezzo
				if f > 100 and te.fase == "avvicina":
					te.x = te.BORDO
				elif te.fase == "stretta" and te.t > 3.2:
					te.lancia()
			for s: Sottotitolo in m.get_tree().root.find_children("ComeDialogo", "Sottotitolo", true, false):
				if s.voce.text == "" or not s.voce.is_visible_in_tree() or s.modulate.a < 0.8:
					continue
				visti[s.voce.text] = int(visti.get(s.voce.text, 0)) + 1
				if visti[s.voce.text] == 25:
					await RenderingServer.frame_post_draw
					m.get_viewport().get_texture().get_image().save_png("%s/%s_testo%d_%s.png" % [a["dove"], nome, visti.size(), a["nome"]])
					print("TESTO ", id, " ", f, " ", s.voce.text)
			if f in TEMPI:
				await RenderingServer.frame_post_draw
				var im: Image = m.get_viewport().get_texture().get_image()
				im.save_png("%s/%s_%d_%s.png" % [a["dove"], nome, n, a["nome"]])
				im.resize(1, 1, Image.INTERPOLATE_LANCZOS if false else Image.INTERPOLATE_TRILINEAR)
				var c := im.get_pixel(0, 0)
				var e: Environment = (m.skin as W3DSkin).env
				print("CINE ", id, " ", n, " ", a["nome"], " medio ", Vector3(c.r, c.g, c.b).snapped(Vector3.ONE * 0.001), " ora ", snappedf(m.day_t, 0.01), " meteo '", m.weather, "' amb ", snappedf(e.ambient_light_energy, 0.01),
						" sole ", snappedf((m.skin as W3DSkin).sun.light_energy, 0.01), " nuova ", Materia.accesa, " ms ", snappedf((Time.get_ticks_usec() - da_t) / 1000.0 / maxi(1, f - da_f), 0.1), " attiva ", DebugFasi.scena_in_corso(m))
				n += 1
				da_f = f
				da_t = Time.get_ticks_usec()
		await DebugFasi.ferma_scene(m)
		m.state = "play"
	print("CINECONFRONTO FINITO")
	m.get_tree().quit()
