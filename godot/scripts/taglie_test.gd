extends RefCounted
## Prova (--taglietest): dove stanno le sei taglie, che livello consigliano, e che alla morte danno il premio una volta sola. Non salva.


static func run(m) -> void:
	for i in 30:
		await m.get_tree().process_frame
	m.build_area("world")
	m.state = "play"
	for i in 30:
		await m.get_tree().process_frame
	var p: Player = m.player
	p.max_hp = 99999.0
	p.hp = 99999.0
	var lista: Array = []
	for e: Dictionary in m.spawns:
		if e.has("taglia"):
			lista.append(e)
	print("TAGLIE nel mondo=", lista.size(), " (attese ", Taglie.LISTA.size(), ")")
	for t: Dictionary in Taglie.LISTA:
		print("TAGLIE ", t["id"], " regione=", t["bi"], " livello consigliato=", Taglie.liv_taglia(t), " zona=", Taglie.liv_zona(m, int(t["bi"])), " pos(celle)=", Vector2i((Taglie.posizioni[str(t["id"])] as Vector2) / 16.0))
	print("TAGLIE diario: ", Taglie.voci(m).size(), " voci; prima: ", str(Taglie.voci(m)[0]["testo"]).substr(0, 110) if not Taglie.voci(m).is_empty() else "-")
	if lista.is_empty():
		m.get_tree().quit()
		return
	var primo: Dictionary = lista[0]
	p.position = (primo["pos"] as Vector2) + Vector2(40.0, 0.0)
	var en: Enemy = null
	for i in 240:
		await m.get_tree().process_frame
		if primo.get("node") != null and is_instance_valid(primo["node"]):
			en = primo["node"]
			break
	print("TAGLIE nemico comparso=", en != null, " nome=", en.nm if en != null else "-", " livello=", en.nivel() if en != null else -1, " hp=", int(en.hp) if en != null else -1)
	if en != null:
		var prima: int = m.pickups.size() + m.props.size()
		en.hurt(en.hp + 99999.0, Vector2.RIGHT, 0.0, false)
		await m.get_tree().process_frame
		print("TAGLIE riscossa=", Taglie.fatte(m).has(str(primo["taglia"])), " oggetti a terra +", m.pickups.size() + m.props.size() - prima)
		print("TAGLIE ancora nel diario: ", Taglie.voci(m).size(), " voci (attese 5)")
		print("TAGLIE ancora presente nello spawn: ", m.spawn_present(primo), " (atteso false)")
	m.get_tree().quit()
