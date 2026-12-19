extends RefCounted
## Prova (--magietest): le magie ai gradi 1, 2, 3, 4, 5 (livelli 1, 6, 12, 18, 25): quanti nemici colpisce il fulmine, il gelo e la nova,
## quanti dardi escono, e la terza casella. Non salva.


static func run(m) -> void:
	for i in 30:
		await m.get_tree().process_frame
	m.build_area("world")
	m.state = "play"
	for i in 60:
		await m.get_tree().process_frame
	var p: Player = m.player
	p.max_hp = 99999.0
	p.hp = 99999.0
	p.known = ["dardo", "nova", "fulmine", "gelo", "cura", "scudo", "rigenera"]
	var errori := 0
	for lv in [1, 6, 12, 18, 25]:
		p.lv = lv
		p.spells = ["fulmine", "gelo", ""]
		p.ensure_slot3()
		print("MAGIE lv=", lv, " grado=", p.stier(), " slot=", p.slot_count(), " terza=", p.spells[2])
		for sp in ["fulmine", "gelo", "nova", "dardo", "cura", "scudo", "rigenera"]:
			for e in m.enemies.duplicate():
				e.queue_free()
			m.enemies.clear()
			await m.get_tree().process_frame
			var lista: Array = []
			for k in 10:
				var e: Enemy = m.spawn_enemy("skeleton", p.position + Vector2(40.0 + 22.0 * float(k), 0.0), 1.0, false, Color.WHITE)
				e.awake = true
				e.max_hp = 5000.0
				e.hp = 5000.0
				lista.append(e)
			p.mana = 999.0
			p.spells[0] = sp
			p.spell_cd[0] = 0.0
			p.face = Vector2.RIGHT
			p.cast(0)
			var colpiti := 0
			for e in lista:
				if is_instance_valid(e) and e.hp < 5000.0:
					colpiti += 1
			print("MAGIE   ", sp, " colpiti=", colpiti, " cd=", snappedf(p.spell_cd[0], 0.01), " scudo=", int(p.shield))
		await m.get_tree().create_timer(1.6).timeout     # le onde ritardate della nova non devono dare errori
	for e in m.enemies.duplicate():
		e.queue_free()
	m.enemies.clear()
	p.lv = 8
	var k := 0
	for zm in [1.0, 1.08, 1.64, 2.2, 3.0]:
		var en: Enemy = m.spawn_enemy("goblin", p.position + Vector2(-60.0 + 30.0 * float(k), -40.0), zm, false, Color.WHITE)
		en.awake = true
		k += 1
		print("LIVELLI zona x", zm, " -> nemico LV ", en.nivel(), " anime x", snappedf(en.fattore_livello(1), 0.01), "(giocatore 1) x", snappedf(en.fattore_livello(8), 0.01), "(giocatore 8) x", snappedf(en.fattore_livello(20), 0.01), "(giocatore 20)")
	m.settings["aim_manual"] = true
	p.lock = m.enemies[2]
	for i in 40:
		await m.get_tree().process_frame
	m.get_viewport().get_texture().get_image().save_png("user://livelli.png")
	p.lv = 18
	p.mana = 999.0
	p.spells[0] = "fulmine"
	p.spells[1] = "nova"
	p.spell_cd = [0.0, 0.0, 0.0]
	p.lock = null
	p.cast(0)
	p.cast(1)
	for n in [0.14, 0.2, 0.3]:
		await m.get_tree().create_timer(0.1).timeout
		m.get_viewport().get_texture().get_image().save_png("user://magia_%d.png" % int(n * 100.0))
	if OS.get_cmdline_user_args().has("--dardi"):
		await m.get_tree().create_timer(2.8).timeout
		for e in m.enemies.duplicate():
			e.queue_free()
		m.enemies.clear()
		p.spells[0] = "dardo"
		p.lv = 18
		p.face = Vector2.UP
		p.spell_cd = [0.0, 0.0, 0.0]
		p.mana = 999.0
		p.cast(0)
		for st in ["fire", "ice", "poison", "dark"]:
			m.spawn_projectile(p.position + Vector2(-90.0 + 55.0 * float(["fire", "ice", "poison", "dark"].find(st)), -80.0), Vector2.DOWN * 0.0 + Vector2(0.0, 1.0), 40.0, 0.0, 0.0, st)
		for n in 4:
			await m.get_tree().create_timer(0.12).timeout
			m.get_viewport().get_texture().get_image().save_png("user://dardo_%d.png" % n)
	print("MAGIE FINE errori=", errori)
	m.get_tree().quit()
