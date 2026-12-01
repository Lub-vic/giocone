extends SceneTree
## Prova autonoma: Godot --headless --path godot --script res://scripts/climb_boss_test.gd

var errors := 0


func _init() -> void:
	call_deferred("_run")


func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
	print("CAMPANARO ", "ok      " if ok else "ERRORE  ", what)


func has_event(r: ClimbRules, name: String, value := -1) -> bool:
	for ev: Array in r.events:
		if str(ev[0]) == name and (value < 0 or int(ev[3]) == value):
			return true
	return false


func bolt(r: ClimbRules, at_u: float, at_y: float) -> void:
	r.bolts.append({"u": at_u, "y": at_y, "v": 1.0, "far": 80.0})


func _run() -> void:
	check(SideRigs.has_kind("campanaro"), "il costruttore conosce il Campanaro")
	for part in ["camp_head", "camp_chest", "camp_hand", "camp_bell", "camp_clapper"]:
		var mesh := SideRigs.vox_mesh(part)
		check(mesh != null and mesh.get_surface_count() > 0, "mesh procedurale: " + part)

	var r := ClimbRules.new()
	r.no_bells = true
	r.restart(r.top)
	r.h["f"] = r.top
	r.h["u"] = r.goal_u
	r.h["y"] = r.floor_y(r.top, r.goal_u)
	r.h["state"] = "walk"
	r.h["inv"] = 0.0
	var b: ClimbBoss = r.boss
	var seal: Dictionary = r.puzzles.of("fulmine")
	seal["solved"] = false
	b.step(0.1)
	check(b.state == "sleep" and not r.at_goal(), "il sigillo tiene fermo il boss e il fulmine resta chiuso")
	seal["solved"] = true
	b.step(0.02)
	check(b.engaged() and has_event(r, "boss_sveglia") and not r.at_goal(), "aperto il sigillo, il Campanaro si desta")

	r.events.clear()
	b.cool = 0.0
	b.open = 0.0
	b.step(0.02)
	check(b.state == "raise" and has_event(r, "boss_carica"), "il primo fendente ha una carica telegrafata")
	# Fuori dal cerchio l'impatto non ferisce.
	r.h["u"] = b.attack_u - 20.0
	b.state_t = 0.94
	r.events.clear()
	b.step(0.02)
	check(b.state == "down" and not has_event(r, "male"), "il fendente si puo' schivare")
	# Restare nel cerchio toglie il 32% della vita.
	r.h["u"] = b.attack_u
	r.h["y"] = r.floor_y(r.top, b.attack_u)
	r.h["inv"] = 0.0
	b._go("raise")
	b.state_t = 0.94
	r.events.clear()
	b.step(0.02)
	check(has_event(r, "male", 32), "il fendente preso in pieno infligge il danno previsto")

	r.bolts.clear()
	var hp0 := b.hp
	bolt(r, b.attack_u, r.floor_y(r.top, b.attack_u) + 11.0)
	b.bolt_hits()
	check(is_equal_approx(b.hp, hp0 - 1.0) and float(r.bolts[0]["far"]) == 0.0, "la mano a terra subisce un danno e consuma il dardo")
	# Il busto coperto rimanda il colpo senza perdere vita.
	b._go("idle")
	b.open = 0.0
	r.bolts.clear()
	hp0 = b.hp
	bolt(r, b.u, r.floor_y(r.top, b.u) + 11.0)
	r.events.clear()
	b.bolt_hits()
	check(b.hp == hp0 and has_event(r, "boss_parato"), "il busto coperto para e non perde vita")
	# Dopo la mano si apre il volto: due danni per dardo.
	b._go("down")
	b.state_t = ClimbBoss.HAND_TIME
	b.step(0.02)
	check(b.open > 0.0 and b.state == "idle", "dopo l'impatto si apre la finestra sul volto")
	r.bolts.clear()
	hp0 = b.hp
	bolt(r, b.head_u(), r.floor_y(r.top, b.head_u()) + 11.0)
	b.bolt_hits()
	check(is_equal_approx(b.hp, hp0 - 2.0), "il volto scoperto subisce danno doppio")

	b.phase = 2
	b._go("toll_tel")
	b.state_t = 2.0
	r.events.clear()
	b.step(0.02)
	check(b.state == "toll" and b.waves.size() == 2, "nella seconda fase il rintocco emette due onde")
	r.h["u"] = b.u - 8.0
	r.h["y"] = r.floor_y(r.top, r.h["u"]) + 20.0
	r.h["inv"] = 0.0
	r.events.clear()
	b._update_waves(0.01)
	check(not has_event(r, "male"), "saltando sopra l'onda non ci si ferisce")
	r.h["y"] = r.floor_y(r.top, r.h["u"])
	r.h["inv"] = 0.0
	for w: Dictionary in b.waves:
		w["u"] = r.h["u"]
		w["hit"] = false
		w["delay"] = 0.0
	r.events.clear()
	b._update_waves(0.01)
	check(has_event(r, "male", 24), "l'onda presa a terra infligge il danno previsto")

	# L'ultimo colpo apre il fulmine solo dopo la caduta, e il reset prepara un nuovo tentativo.
	b.hp = 2.0
	b._go("idle")
	b.open = 1.0
	r.bolts.clear()
	r.events.clear()
	bolt(r, b.head_u(), r.floor_y(r.top, b.head_u()) + 11.0)
	b.bolt_hits()
	check(b.state == "dead" and has_event(r, "boss_morto", ClimbBoss.SOULS) and not r.at_goal(), "la morte assegna le anime ma non completa istantaneamente la tappa")
	b.step(1.7)
	r.h["u"] = r.goal_u
	r.h["state"] = "walk"
	check(b.defeated() and r.at_goal(), "dopo la caduta il fulmine puo' essere raccolto")
	r.restart(r.top)
	check(b.state == "sleep" and b.hp == ClimbBoss.MAX_HP and b.waves.is_empty(), "il ripristino dal checkpoint rimette a posto il boss")
	r.no_foes = true
	r.puzzles.of("fulmine")["solved"] = true
	r.h["f"] = r.top
	r.h["u"] = r.goal_u
	r.h["state"] = "walk"
	check(r.at_goal(), "le prove senza nemici conservano il completamento rapido")
	print("CAMPANARO ESITO=", "OK" if errors == 0 else "FALLITO (%d errori)" % errors)
	b.r = null
	r.puzzles.rules = null
	quit(errors)
