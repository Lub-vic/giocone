extends SceneTree
## Costruisce UNA VOLTA il bosco e il cimitero attorno alla torre della scalata per la grafica nuova: scenes/torre/dintorni_gotico.tscn.
## Gli oggetti sono istanze delle scene del mondo (si spostano nell'editor); ClimbSet._dintorni li disegna nella veste nuova.
## ATTENZIONE: sovrascrive. La camera gira a 44 celle dal centro: gli alberi alti stanno oltre, o coprono la torre.

const LATO := 140.0
const PASSO := 5.0

var no := FastNoiseLite.new()
var r := RandomNumberGenerator.new()
var base := Node3D.new()
var presi: Array = []


func quota(x: float, z: float) -> float:
	var d := Vector2(x, z).length()
	var fuori := smoothstep(46.0, 125.0, d)
	return no.get_noise_2d(x, z) * lerpf(0.0, 5.0, fuori) + fuori * 5.5 + (no.get_noise_2d(x * 4.0, z * 4.0) * 0.35 * smoothstep(12.0, 24.0, d))


func _init() -> void:
	r.seed = 1428
	no.seed = 12
	no.frequency = 0.013
	base.name = "DintorniGotici"
	base.position.y = -3.0875
	_suolo()
	_spargi("Bosco", [["pino", 5, 9], ["cipresso", 5, 1], ["albero_secco", 5, 2]], 400, 55.0, 112.0, 3.3, 1.0, 1.7)
	_spargi("AlberiMorti", [["albero_secco", 5, 1]], 12, 20.0, 40.0, 7.0, 0.62, 0.82)
	_spargi("Tombe", [["lapide", 5, 8], ["croce", 5, 6], ["obelisco", 3, 3], ["sarcofago", 3, 3], ["tomba_aperta", 3, 2], ["tumulo", 4, 3], ["lapide_spezzata", 3, 3], ["angelo_piangente", 2, 1]], 150, 14.0, 52.0, 2.5, 0.95, 1.35)
	_spargi("Mausolei", [["mausoleo", 3, 1]], 5, 48.0, 56.0, 14.0, 1.0, 1.1)
	_spargi("Cespugli", [["cespuglio", 6, 4], ["masso", 3, 1]], 130, 13.0, 70.0, 1.8, 0.7, 1.2)
	var ps := PackedScene.new()
	ps.pack(base)
	print("TORRE dintorni ", presi.size(), " oggetti err=", ResourceSaver.save(ps, "res://scenes/torre/dintorni_gotico.tscn"))
	base.free()
	quit()


func _suolo() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var n := int(LATO * 2.0 / PASSO)
	for i in n:
		for j in n:
			var a := Vector2(-LATO + i * PASSO, -LATO + j * PASSO)
			for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var p := a + q * PASSO
				var su := Vector3(quota(p.x - 1, p.y) - quota(p.x + 1, p.y), 2.0, quota(p.x, p.y - 1) - quota(p.x, p.y + 1)).normalized()
				st.set_custom(0, Color(su.x, su.y, su.z, 17.0))
				st.set_color(Color(0.08, 0.08, 0.07))
				st.add_vertex(Vector3(p.x, quota(p.x, p.y), p.y))
	var mi := MeshInstance3D.new()
	mi.name = "Suolo"
	mi.mesh = st.commit()
	base.add_child(mi)
	mi.owner = base


func _spargi(nome: String, cosa: Array, quanti: int, da: float, a: float, largo: float, s0: float, s1: float) -> void:
	var g := Node3D.new()
	g.name = nome
	base.add_child(g)
	g.owner = base
	var urna: Array = []
	for q: Array in cosa:
		for k in int(q[2]):
			urna.append(q)
	var fatti := 0
	for t in quanti * 30:
		if fatti >= quanti:
			break
		var d := sqrt(r.randf_range(da * da, a * a))
		var p := Vector2.from_angle(r.randf() * TAU) * d
		if presi.any(func(x: Array) -> bool: return (x[0] as Vector2).distance_to(p) < minf(largo, float(x[1]))):
			continue
		presi.append([p, largo])
		var q: Array = urna[r.randi() % urna.size()]
		var n: Node3D = (load("res://scenes/oggetti/%s/%s_%d.tscn" % [q[0], q[0], r.randi_range(1, q[1])]) as PackedScene).instantiate()
		n.name = "%s_%d" % [str(q[0]).to_pascal_case(), fatti]
		g.add_child(n)
		n.owner = base
		n.position = Vector3(p.x, quota(p.x, p.y) - 0.06, p.y)
		n.rotation.y = r.randf() * TAU
		n.scale = Vector3.ONE * r.randf_range(s0, s1)
		fatti += 1
