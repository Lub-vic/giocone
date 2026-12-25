class_name ConsigliTest
extends RefCounted
## Prova (--consiglitest): crea nel mondo la situazione di ogni consiglio (consigli.gd), controlla che compaia quello giusto,
## che la mossa fatta lo spenga e che dopo qualche volta non torni piu'. Scatti in user://consiglio_<id>.png. Non salva.

const Tutorial = preload("res://scripts/tutorial.gd")

static var errori := 0


static func check(ok: bool, t: String) -> void:
	print("CONSIGLI ", "ok      " if ok else "ERRORE  ", t)
	errori += 0 if ok else 1


static func _wait(m, n: int) -> void:
	for i in n:
		m.player.inv = 1.0
		await m.get_tree().process_frame


static func _vuota(m) -> void:
	for e in m.enemies.duplicate():
		m.enemies.erase(e)
		e.queue_free()
	m.spawns.clear()


static func _nemici(m, n: int) -> void:
	_vuota(m)
	for i in n:
		var e = m.spawn_enemy("zombie", m.player.position + Vector2(70, 0).rotated(TAU * i / maxf(n, 1)))
		e.awake = true
		e.hp = 99999.0


## torna alla situazione neutra: niente che faccia scattare un consiglio
static func _neutro(m) -> void:
	var p = m.player
	_vuota(m)
	if is_instance_valid(m.active_chrono_bubble):
		m.active_chrono_bubble.queue_free()
		m.active_chrono_bubble = null
	p.hp = p.max_hp
	p.mana = 0.0
	p.chrono = 0.0
	p.souls = 0
	p.bag.clear()
	p.belt.clear()
	for k in p.mats:
		p.mats[k] = 0
	Chrono.owned.clear()
	m.persist[Consigli.CHIAVE] = {"n": {}, "v": {}}
	Consigli.azzera()
	Tutorial.cur = ""
	Tutorial.gap_t = 0.0
	m.msg_t = 0.0


static func _attendi(m, id: String, prima := Callable()) -> bool:
	for k in 900:
		if prima.is_valid():
			prima.call()
		await _wait(m, 1)
		if Tutorial.consiglio and Tutorial.cur == id:
			await _wait(m, 12)
			m.get_viewport().get_texture().get_image().save_png("user://consiglio_%s.png" % id)
			return true
	return false


static func run(m) -> void:
	errori = 0
	m.auto_doors = false
	m.testing = true
	for i in 20:
		await m.get_tree().process_frame
	Story.flags(m)[Story.ESCAPE_INTRO] = true
	Story.flags(m)[W3DCine.FLAG] = true
	Story.flags(m)[Story.INV] = true
	Story.flags(m)[Story.CHRONO] = true
	Story.runner_done = true
	Story.luci_in_corso = true
	m.build_area("world")
	m.state = "play"
	m.persist["bosses"] = {"boss_jailer": true}
	m.persist["tuto"] = {}
	for id in Tutorial.BASE + Tutorial.OUT:
		m.persist["tuto"][id] = true
	m.persist[Tutorial.THROW_FLAG] = true
	m.fade.color.a = 0.0
	m.hud.visible = true
	Tutorial.consigli_prova = true
	await _wait(m, 60)
	var p = m.player

	_neutro(m)
	await _wait(m, 240)
	check(Tutorial.cur == "", "situazione tranquilla: nessun consiglio (%s)" % Tutorial.cur)

	# le situazioni di lotta
	_nemici(m, 1)
	p.chrono = Chrono.MAX_E
	check(await _attendi(m, "evoca", func(): p.chrono = Chrono.MAX_E), "cronotone carico con un nemico vicino: evoca")
	m.summon()
	check(Consigli.volte(m, "evoca") == 1, "l'evocazione e' contata")
	check(await _attendi(m, "lancia"), "bolla aperta: scaglia l'oggetto")
	var b = m.active_chrono_bubble
	check(is_instance_valid(b) and b.try_throw(), "la bolla si scaglia")
	check(Consigli.volte(m, "lancia") == 1, "il lancio e' contato")

	_neutro(m)
	Consigli.fatto(m, "evoca")
	_nemici(m, 5)
	check(await _attendi(m, "branco", func(): p.chrono = Chrono.MAX_E), "circondato: evoca e scaglia")

	_neutro(m)
	_nemici(m, 1)
	check(await _attendi(m, "cura", func(): p.hp = p.max_hp * 0.3; p.flasks = 3), "vita bassa: la fiala")

	_neutro(m)
	_nemici(m, 1)
	p.hp = p.max_hp
	await _wait(m, 2)
	p.hp = p.max_hp * 0.45
	check(await _attendi(m, "schiva"), "troppi colpi: la rotolata")

	_neutro(m)
	_nemici(m, 2)
	check(await _attendi(m, "magia", func(): p.mana = p.max_mana), "mana pieno in lotta: le magie")

	# al sicuro
	_neutro(m)
	p.souls = 99999
	check(await _attendi(m, "livello"), "istanti pronti: sali di livello")

	_neutro(m)
	for k in m.MAT_ORDER:
		p.mats[k] = 30
	check(await _attendi(m, "armatura"), "materiali per una corazza: forgiala")
	var r: Dictionary = Consigli.ricette(m)
	check(r.has("arma") and r.has("armatura"), "ricette pronte: %s" % str(r))
	m.craft_open()
	await _wait(m, 5)
	check(m.state == "craft" and m.craft_afford(Forge.make(m.craft_tab, m.craft_ids(), p)["cost"]), "la forgia si apre su una cosa che si puo' fare (scheda %d)" % m.craft_tab)
	m.get_viewport().get_texture().get_image().save_png("user://consiglio_forgia.png")
	var pezzi: int = p.armor.size()
	m.craft_tab = 2
	m.craft_make()
	check(p.armor.size() == pezzi + 1 and Consigli.volte(m, "forgia_armatura") == 1, "un solo tasto e l'armatura e' fatta")
	m.state = "play"

	_neutro(m)
	for f in ["forgia_armatura", "forgia_armatura"]:
		Consigli.fatto(m, f)
	for k in m.MAT_ORDER:
		p.mats[k] = 30
	check(await _attendi(m, "arma"), "materiali per una seconda arma")

	_neutro(m)
	var junk: String = ""
	for id in Chrono.JUNK:
		Chrono.owned.clear()
		Chrono.owned[id] = 1
		for k in m.MAT_ORDER:
			p.mats[k] = 30
		if Consigli.ricette(m).has("crono"):
			junk = str(id)
			break
	check(junk != "", "almeno un oggetto evocato si forgia subito (%s)" % junk)
	if junk != "":
		check(await _attendi(m, "crono"), "oggetto evocato in borsa: portalo alla forgia")

	_neutro(m)
	p.armor.erase("testa")
	p.bag.append({"k": "a", "a": Forge.make(2, ["testa", "pelle", "", 1], p)["item"]})
	check(await _attendi(m, "indossa"), "armatura in borsa e posto vuoto: indossala")

	# chi ha imparato non li vede piu'
	_neutro(m)
	for i in 40:
		for mossa in ["evoca", "lancia", "cura", "schiva", "magia", "livello", "indossa", "usa", "forgia_crono", "forgia_armatura", "forgia_arma"]:
			Consigli.fatto(m, mossa)
	_nemici(m, 5)
	for k in 400:
		p.chrono = Chrono.MAX_E
		p.mana = p.max_mana
		p.hp = p.max_hp * 0.3
		await _wait(m, 1)
	check(Tutorial.cur == "", "chi ha imparato non vede piu' niente (%s)" % Tutorial.cur)
	print("CONSIGLI ", "TUTTO OK" if errori == 0 else "ERRORI: %d" % errori)
	m.get_tree().quit(0 if errori == 0 else 1)
