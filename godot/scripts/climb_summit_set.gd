extends RefCounted
## LO SCENARIO DELLA VETTA. La parte ferma (lastre, rosone, parapetto, cella campanaria con la trave di Gigowatt,
## detriti, pinnacoli, fusto, bracieri, bosco e villaggio lontani, stelle) e' la scena di Godot SCENE: si modifica
## nell'editor di Godot, un nodo per gruppo. Qui restano solo le cose che si muovono: fiamme, nuvole, corvi.
## I materiali: la scena ha copie semplici per l'editor; nel gioco ogni pezzo prende quello vivo (meta "mat").

const V := ClimbSet.V
const DEPTH := -300.0          # dove stanno il bosco e il villaggio, sotto il tetto
const SCENE := "res://scenes/vetta/scenario.tscn"
const GOTICO := "res://scenes/vetta/gotico.scn"

var t                          # ClimbTower
var node: Node3D
var rng := RandomNumberGenerator.new()
var flames: Array = []         # {node, x, y, z, ph}
var clouds: Array = []         # [nodo, x, velocita', y, z]
var crows: Array = []
var fixed: Node3D              # la parte ferma, dalla scena di Godot


func _init(tower, parent: Node3D) -> void:
	t = tower
	node = Node3D.new()
	node.name = "Scenario"
	parent.add_child(node)
	rng.seed = 4231
	if ResourceLoader.exists(SCENE):
		fixed = (load(SCENE) as PackedScene).instantiate()
		node.add_child(fixed)
		SceneBake.live_materials(fixed, {"wall": t.set_builder.wall_mat, "wood": t.set_builder.wood_mat, "fig": t.fig_mat})
		if t.set_builder.nuova and ResourceLoader.exists(GOTICO):      # la grafica nuova (vetta_gotica.gd): stesse misure, orizzonte e fusto restano
			for nome: String in ["Pavimento", "Rosone", "Parapetto", "CellaCampanaria", "Detriti", "Pinnacoli", "Bracieri", "Bosco"]:
				if fixed.has_node(nome):
					(fixed.get_node(nome) as Node3D).visible = false
			var nuova: Node3D = (load(GOTICO) as PackedScene).instantiate()
			node.add_child(nuova)
			SceneBake.live_materials(nuova, {"wood": t.set_builder.wood_mat})
			_alberi(nuova.get_node("Bosco"))
	else:
		push_error("manca la scena della vetta: " + SCENE)
	_flames()
	_sky_moving()
	_no_shadows(node)


## gli alberi del bosco lontano: una forma sola disegnata tante volte, nei posti che dice la scena
func _alberi(bosco: Node) -> void:
	for m: Node in bosco.get_children():
		if not (m is MeshInstance3D and m.has_meta("posti")):
			continue
		var posti: PackedFloat32Array = m.get_meta("posti")
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = (m as MeshInstance3D).mesh
		mm.instance_count = posti.size() / 16
		mm.buffer = posti
		var tutti := MultiMeshInstance3D.new()
		tutti.multimesh = mm
		tutti.material_override = (m as MeshInstance3D).material_override
		bosco.add_child(tutti)
		(m as MeshInstance3D).visible = false


## lo scenario non fa ombra: di notte non si vede, e ridisegnarlo per ogni luce costava un milione di triangoli
func _no_shadows(root: Node) -> void:
	if root is GeometryInstance3D:
		(root as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in root.get_children():
		_no_shadows(child)


## le fiamme dei bracieri: si muovono, restano nel codice
func _flames() -> void:
	for x: float in [-98.0, 98.0]:
		for f in 34:
			var bit := Node3D.new()
			node.add_child(bit)
			var hot := f % 4
			t._part(bit, Vector3.ZERO, Vector3.ONE * 2.2, [Color(1.0, 0.34, 0.05, 0.08), Color(1.0, 0.52, 0.1, 0.07), Color(1.0, 0.72, 0.2, 0.06), Color(1.0, 0.9, 0.5, 0.05)][hot])
			flames.append({"node": bit, "x": x, "z": 66.0, "ph": rng.randf(), "dx": rng.randfn(0.0, 3.4 - hot * 0.7), "dz": rng.randfn(0.0, 3.0 - hot * 0.6), "v": rng.randf_range(0.9, 1.7), "tall": 11.0 + hot * 4.0})


# ------------------------------------------------------------------ sotto: il bosco e il villaggio, lontani
## nuvole e corvi: si muovono, restano nel codice
func _sky_moving() -> void:
	# banchi di nuvole: bassi attorno al fusto, e velati davanti al bosco
	for n in 46:
		var low := n < 20
		var size := Vector2(rng.randf_range(220.0, 520.0), rng.randf_range(26.0, 70.0)) if low else Vector2(rng.randf_range(180.0, 420.0), rng.randf_range(14.0, 36.0))
		var z := rng.randf_range(-720.0, -190.0) if low else rng.randf_range(-1200.0, -520.0)
		var y := rng.randf_range(DEPTH + 30.0, -90.0) if low else rng.randf_range(-120.0, 260.0)
		var made := ClimbSet.soft_quad(node, size * V, Color(0.38, 0.47, 0.74, rng.randf_range(0.07, 0.17) if low else rng.randf_range(0.04, 0.1)))
		var x := rng.randf_range(-900.0, 900.0)
		(made[0] as Node3D).position = Vector3(x, y, z) * V
		clouds.append([made[0], x, rng.randf_range(3.0, 11.0) * (1.0 if n % 2 else -1.0), y, z])
	for c in 7:       # corvi che girano attorno
		var bird := Node3D.new()
		node.add_child(bird)
		var wings: Array = []
		for side: float in [-1.0, 1.0]:
			var wing := Node3D.new()
			bird.add_child(wing)
			t._part(wing, Vector3(side * 3.0, 0, 0), Vector3(6.0, 0.8, 2.4), Color(0.025, 0.022, 0.035))
			wings.append(wing)
		t._part(bird, Vector3.ZERO, Vector3(2.0, 1.8, 4.4), Color(0.03, 0.025, 0.04))
		crows.append({"node": bird, "wings": wings, "r": rng.randf_range(150.0, 330.0), "y": rng.randf_range(90.0, 190.0), "a": rng.randf() * TAU, "v": rng.randf_range(0.14, 0.3)})


func update(now: float) -> void:
	for f: Dictionary in flames:
		var k := fposmod(now * float(f["v"]) + float(f["ph"]), 1.0)
		var bit: Node3D = f["node"]
		var sway := sin(now * 7.0 + float(f["ph"]) * 20.0) * k * 1.8
		bit.position = Vector3(float(f["x"]) + float(f["dx"]) * (1.0 - k * 0.8) + sway, 17.0 + k * float(f["tall"]), float(f["z"]) + float(f["dz"]) * (1.0 - k * 0.8)) * V
		bit.scale = Vector3.ONE * maxf(0.05, (1.0 - k) * (0.6 + minf(1.0, k * 5.0) * 0.8))
		bit.rotation = Vector3(k * 3.0, k * 4.0 + float(f["ph"]) * 6.0, 0.0)
	for row: Array in clouds:
		var x: float = wrapf(float(row[1]) + now * float(row[2]), -1000.0, 1000.0)
		(row[0] as Node3D).position = Vector3(x, row[3], row[4]) * V
	for c: Dictionary in crows:
		var a: float = float(c["a"]) + now * float(c["v"])
		var bird: Node3D = c["node"]
		bird.position = Vector3(cos(a) * float(c["r"]), float(c["y"]) + sin(now * 0.7 + a) * 14.0, -150.0 + sin(a) * float(c["r"]) * 0.45) * V
		bird.rotation.y = -a
		var flap := sin(now * 9.0 + a * 5.0) * 0.65
		(c["wings"][0] as Node3D).rotation.z = -flap
		(c["wings"][1] as Node3D).rotation.z = flap
