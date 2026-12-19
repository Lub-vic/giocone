class_name ViaSegni
extends RefCounted
## I segni del futuro lungo la Via della Cenere (Atto III): prima del Casellante la via comincia a diventare
## un'autostrada. Pietre miliari con catarifrangenti, poi paletti, birilli, guard rail, un cartello, e per ultimo un
## segnale di corsia al neon; sempre piu' fitti verso il casello. Stanno dietro la strada (non coprono Kilgore) e non
## si toccano. Le figure sono scene in scenes/scorrimento/segno_*.tscn (via_segni_costruisci.gd).

const DIETRO := Vector2(3.0, 4.6)      # celle dietro l'asse della via
const INIZIO := 0.40                    # da che punto del tratto prima del Casellante cominciano


static func posa(p: SidePlay) -> void:
	if str(p.road.spec.get("id", "")) != "a3_via":
		return
	var rng := RandomNumberGenerator.new()      # non tocca l'estrazione degli incontri
	rng.seed = int(p.main.world_seed) + 3317
	var fine := p.start_x + (p.length - p.start_x) * Casellante.PARTE - Casellante.ARENA - 4.0
	var inizio := p.start_x + (fine - p.start_x) * INIZIO
	if fine - inizio < 20.0:
		return
	var at := inizio
	while at < fine - 6.0:
		var k := (at - inizio) / (fine - inizio)
		if p.flat(at, 0.8) and not p.near_fire(at, 4.0) and p.block_at(at, 1.2).is_empty():
			var tipi := ["miliare", "paletto"]
			if k > 0.35:
				tipi = ["paletto", "birillo", "guardrail", "miliare"]
			if k > 0.7:
				tipi = ["birillo", "guardrail", "cartello", "paletto"]
			_metti(p, tipi[rng.randi() % tipi.size()], at, rng)
			at += lerpf(24.0, 7.0, k) * rng.randf_range(0.8, 1.25)
		else:
			at += 2.0
	_metti(p, "corsia", fine - 3.0, rng)


static func _metti(p: SidePlay, nome: String, at: float, rng: RandomNumberGenerator) -> void:
	var dietro := rng.randf_range(DIETRO.x, DIETRO.y)
	var way := p.road.heading(at * Game.TS)
	var x := Vector3(way.x, 0.0, way.y).normalized()
	var b := Basis(x, Vector3.UP, x.cross(Vector3.UP))
	# i cartelli restano dritti verso la camera; le cose cadute possono girarsi un po'
	var gira := 0.0 if nome in ["cartello", "corsia"] else rng.randf_range(-0.35, 0.35)
	var n := p._prop("segno_" + nome)
	var sotto := rng.randf_range(0.0, 0.12) if nome in ["miliare", "paletto", "guardrail"] else 0.0
	n.transform = Transform3D(b * Basis(Vector3.UP, gira), p.node_pos(at, -sotto, dietro))
	n.set_meta("segno", nome)
	n.set_meta("at", at)


## gli scatti (--siderun --sidesegni): la via in quattro punti, dai primi segni fino al segnale di corsia
static func scatti(m) -> void:
	m.persist.erase("casellante")
	m.side_run_start(0.0, Campaign.find("a3_via"))
	var p: SidePlay = m.side_road.play
	m.side_road.frozen = true
	var segni: Array = p.nodes.filter(func(n): return is_instance_valid(n) and n.has_meta("segno"))
	var conta := {}
	for n: Node3D in segni:
		conta[n.get_meta("segno")] = int(conta.get(n.get_meta("segno"), 0)) + 1
	print("SEGNI posati: ", segni.size(), " ", conta)
	SideTest.check(segni.size() >= 8 and conta.has("corsia") and conta.has("cartello"), "lungo la via ci sono i segni del futuro, cartello e segnale compresi")
	if segni.is_empty():
		SideTest._end(m)
		return
	var primo: float = segni[0].get_meta("at")
	var ultimo: float = segni[segni.size() - 1].get_meta("at")
	var punti := [["a_primi", primo + 2.0], ["b_meta", lerpf(primo, ultimo, 0.55)], ["d_corsia", ultimo - 2.0]]
	for n: Node3D in segni:
		if n.get_meta("segno") in ["cartello", "birillo"]:
			punti.append(["c_" + str(n.get_meta("segno")), float(n.get_meta("at")) - 2.0])
	for q: Array in punti:
		await SideTest.put(m, float(q[1]), 200)
		await SideTest.shot(m, "segni_" + str(q[0]))
	SideTest._end(m)
