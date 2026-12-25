class_name BufereTest
extends RefCounted
## Prova (--buferetest): fa partire la scena delle tre Bufere nel mondo con tempesta e fa scatti in user://bufere_<n>.png.

const SHOTS := [6.0, 9.0, 11.0, 13.9, 15.5, 15.95, 16.2]


static func run(m) -> void:
	m.auto_doors = false
	for i in 20:
		await m.get_tree().process_frame
	m.build_area("world")
	m.state = "play"
	m.persist["bosses"] = {"boss_jailer": true}
	m.spawns.clear()
	m.enemies.clear()
	var at: Vector2 = (BufereCine.ORIGINE + (m.skin as W3DSkin).world_off) * 16.0
	m.player.position = at
	m.ensure_area(at, 2)
	m.weather = "storm"
	m.weather_forced = true
	m.weather_t = 600.0
	for i in 90:
		m.player.hp = m.player.max_hp
		await m.get_tree().process_frame
	BufereCine.pura = OS.get_cmdline_user_args().has("--pura")
	var c: BufereCine = BufereCine.play(m)
	var ev: Environment = (m.skin as W3DSkin).env
	print("DIAG glow=", ev.glow_enabled, " sdfgi=", ev.sdfgi_enabled, " ssil=", ev.ssil_enabled, " ssr=", ev.ssr_enabled, " ssao=", ev.ssao_enabled, " adj=", ev.adjustment_enabled, " vol=", ev.volumetric_fog_enabled, " tm=", ev.tonemap_mode, " white=", ev.tonemap_white, " bgE=", ev.background_energy_multiplier, " skyE=", ev.sky_custom_fov, " ambsrc=", ev.ambient_light_source, " cam_attr=", (m.skin as W3DSkin).cam.attributes)
	if OS.get_cmdline_user_args().has("--varianti"):
		await varianti(m, c)
		m.get_tree().quit()
		return
	var n := 0
	for s in SHOTS:
		while c != null and is_instance_valid(c) and (c.get_node("Regia") as AnimationPlayer).current_animation_position < s:
			await m.get_tree().process_frame
		await RenderingServer.frame_post_draw
		var pre := ""
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--pre="):
				pre = a.substr(6)
		if pre != "" and s != 9.0:
			n += 1
			continue
		m.get_viewport().get_texture().get_image().save_png("user://bufere_%s%d.png" % [pre, n])
		n += 1
	m.get_tree().quit()


## con --varianti: ferma la regia sul fulmine e scatta lo stesso fotogramma togliendo un elemento alla volta (user://bufere_var_<n>.png)
static func varianti(m, c: BufereCine) -> void:
	var ap: AnimationPlayer = c.get_node("Regia")
	while ap.current_animation_position < 9.0:
		await m.get_tree().process_frame
	ap.pause()
	var sk: W3DSkin = m.skin
	var w3: W3DWeather = sk.weather3d
	var nomi := ["base", "wisps_giu", "mondo_giu", "cine_nodi_giu", "luci_cine_giu", "sole_giu", "base2"]
	for vi in nomi.size():
		var toccati: Array = []
		match nomi[vi]:
			"wisps_giu":
				for w in w3.wisps:
					toccati.append(w[0])
			"mondo_giu":
				toccati.append(sk.static_root)
			"cine_nodi_giu":
				for g: String in ["Fulmine", "Scariche", "FumoVerde", "FumoGrigio", "Foschia", "Orizzonte", "Sporco", "Porta", "Crepa", "Polvere"]:
					if c.has_node(g):
						toccati.append(c.get_node(g))
			"luci_cine_giu":
				toccati.append_array(c.find_children("*", "Light3D", true, false))
			"sole_giu":
				toccati.append(sk.sun)
		var prima: Array = []
		for n in toccati:
			prima.append(n.visible)
			n.visible = false
		for f in 3:
			w3.flash = 1.0
			await m.get_tree().process_frame
		w3.flash = 1.0
		await RenderingServer.frame_post_draw
		var img: Image = m.get_viewport().get_texture().get_image()
		img.save_png("user://bufere_var_%d.png" % vi)
		print("VAR ", nomi[vi], " n=", toccati.size(), " cielo=", img.get_pixel(1000, 200), " orizz=", img.get_pixel(700, 330), " casa=", img.get_pixel(150, 250))
		for i in toccati.size():
			toccati[i].visible = prima[i]
	print("VARFINE")
