class_name ClimbPuzzleView
extends RefCounted
## Cio' che si vede delle fratture e degli enigmi della scalata (le regole sono in climb_puzzles.gd). Stessi materiali,
## luci e cubi del resto della torre: i colori con alfa sotto 1 brillano, come le fiamme.

const V := ClimbSet.V
const RIFT_HIGH := 26.0         # la frattura sta sul muro sopra la testa
const PAN_HIGH := 30.0          # gli specchi pendono sopra la testa: la magia li raggiunge con un arco

var tw                          # ClimbTower
var rules: ClimbRules
var pz: ClimbPuzzles
var rifts: Array = []           # {g, node, dim, lit, pips, halo, light}
var flying: Array = []          # {node, from, to, t, dur, arc, spin, keep, then}
var roll_node: Node3D
var roll_id := ""
var roll_gate := -1
var lift := {}
var chimes: Array = []          # le tre campanelle
var plaque_dirt: Node3D
var grate: Node3D
var streaks: Array = []
var held_item: Node3D
var held_id := ""
var braziers: Array = []
var holds: Array = []           # gli appigli, a gruppi
var pans: Array = []
var beam: Node3D
var beam_key := ""
var seal: Node3D
var basket_item: Node3D
var parked: Node3D              # l'oggetto del vento, sospeso nella corrente finche' non lo si afferra
var parked_id := ""
var torch_item: Node3D          # l'oggetto che porta il fuoco: galleggia accanto a Kilgore
var torch_id := ""
var torch_light: OmniLight3D
var scrub: Node3D               # l'oggetto che strofina l'incisione


func _init(tower) -> void:
	tw = tower
	rules = tower.rules
	pz = rules.puzzles


func _wood() -> Material:
	return tw.set_builder.wood_mat


func _box(parent: Node3D, pos: Vector3, size: Vector3, col: Color, material: Material = null) -> MeshInstance3D:
	return tw._part(parent, pos, size, col, material)


## un nodo vuoto dentro un altro, in unita' delle figure
func _group(parent: Node3D, pos := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = pos * V
	return n


func _wall(u: float, y: float, o: float) -> Node3D:
	return tw._on_wall(u, y, o)


func _light(parent: Node3D, pos: Vector3, col: Color, reach: float, energy: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.omni_range = reach
	l.light_energy = energy
	parent.add_child(l)
	l.position = pos * V
	return l


func _halo(parent: Node3D, pos: Vector3, size: Vector2, col: Color) -> Node3D:
	var made := ClimbSet.soft_quad(parent, size, col, true)
	var n: Node3D = made[0]
	n.position = pos * V
	return n


# ------------------------------------------------------------------ gli oggetti del Cronotone, a cubi
## [x, y, z, larghezza, altezza, spessore, colore]; stanno tutti in un cubo di circa 10 unita'
const ITEMS := {
	"ferrostiro": [[0, -1.5, 0, 9, 2, 5, "#aab4bc"], [1, 1, 0, 6, 3, 4.4, "#3a78a8"], [0.5, 4, 0, 5, 1.2, 1.6, "#2a2a30"], [-2, 2.8, 0, 1, 2, 1.4, "#2a2a30"], [3, 2.8, 0, 1, 2, 1.4, "#2a2a30"], [5, -1.5, 0, 2, 1.6, 2.6, "#c8d0d8"]],
	"pentola": [[0, -1, 0, 8, 6, 8, "#70747c"], [0, 2.6, 0, 9, 1.2, 9, "#8c929c"], [-5.6, 1, 0, 3, 1.2, 2, "#3a3a42"], [5.6, 1, 0, 3, 1.2, 2, "#3a3a42"], [0, 4, 0, 2, 1.6, 2, "#2a2a30"]],
	"aspirapolvere": [[0, -2, 0, 9, 5, 6, "#a83830"], [-3, -4.8, 2, 2, 2, 2, "#202024"], [3, -4.8, 2, 2, 2, 2, "#202024"], [3.4, 2, 0, 1.6, 4, 1.6, "#505058"], [5, 5, 0, 4, 1.4, 1.6, "#505058"], [7.4, 3, 0, 2, 4, 3, "#303036"]],
	"mazza": [[-3, -3, 0, 2, 2, 2, "#5a3a22"], [-1, -1, 0, 2.2, 2.2, 2.2, "#a87844"], [1, 1, 0, 2.8, 2.8, 2.8, "#b8884c"], [3, 3, 0, 3.4, 3.4, 3.4, "#c89858"]],
	"mattarello": [[0, 0, 0, 9, 3.4, 3.4, "#c8a470"], [-6, 0, 0, 3, 1.4, 1.4, "#8a6038"], [6, 0, 0, 3, 1.4, 1.4, "#8a6038"]],
	"padella": [[-2, 0, 0, 8, 8, 2, "#34343c"], [-2, 0, 1.2, 6, 6, 0.6, "#50505a"], [5, 0, 0, 6, 1.6, 1.6, "#6a4428"]],
	"secchio": [[0, -1, 0, 6.4, 6, 6.4, "#8a9098"], [0, 2.6, 0, 7.6, 1.2, 7.6, "#a8aeb8"], [0, 6, 0, 8, 0.8, 0.8, "#505058"], [-3.8, 4.4, 0, 0.8, 3, 0.8, "#505058"], [3.8, 4.4, 0, 0.8, 3, 0.8, "#505058"]],
	"casco_moto": [[0, 0, 0, 8, 7, 8, "#b83028"], [0, -0.4, 4.2, 6, 2.6, 0.8, "#141820"], [0, 4, 0, 6, 1.4, 6, "#d84038"], [0, 4.9, 0, 1.4, 0.8, 7, "#e8e8e8"]],
	"phon": [[0, 1.5, 0, 8, 4, 4, "#c05890"], [5, 1.5, 0, 2.4, 2.8, 2.8, "#404048"], [-1.5, -2.6, 0, 2.4, 5, 2.4, "#903868"]],
	"cuscino": [[0, 0, 0, 10, 6, 3.4, "#e8dcc4"], [-4.6, 2.6, 0, 1.8, 1.8, 2, "#cfc0a4"], [4.6, 2.6, 0, 1.8, 1.8, 2, "#cfc0a4"], [-4.6, -2.6, 0, 1.8, 1.8, 2, "#cfc0a4"], [4.6, -2.6, 0, 1.8, 1.8, 2, "#cfc0a4"]],
	"frullatore": [[0, -3, 0, 5.4, 3, 5.4, "#d8d4cc"], [0, 1, 0, 4.4, 5.4, 4.4, "#8cb8c8"], [0, 4.4, 0, 5, 1.2, 5, "#303038"]],
	"racchetta": [[0, 3, 0, 7, 1, 1.2, "#d8b020"], [0, -2, 0, 5, 1, 1.2, "#d8b020"], [-3.4, 0.5, 0, 1, 5, 1.2, "#d8b020"], [3.4, 0.5, 0, 1, 5, 1.2, "#d8b020"], [0, 0.5, 0, 6, 0.4, 0.4, "#e8e8e0"], [0, -5, 0, 1.4, 5.4, 1.4, "#383840"]],
	"ombrello": [[0, 4, 0, 14, 1.2, 8, "#7a2850"], [0, 5.2, 0, 10, 1.2, 6, "#8c3460"], [0, 6.4, 0, 5, 1.2, 4, "#9c4070"], [0, -1, 0, 0.9, 10, 0.9, "#b8b4a8"], [1.4, -6, 0, 3.4, 1, 1, "#6a4428"]],
	"giubbotto": [[0, 0, 0, 8, 8, 3, "#3a2418"], [-5.4, 1, 0, 3, 7, 2.6, "#4a3020"], [5.4, 1, 0, 3, 7, 2.6, "#4a3020"], [0, 3.4, 1.7, 3, 2, 0.6, "#7a5a3a"], [0, -1, 1.7, 0.6, 5, 0.6, "#c8c8d0"]],
	"skateboard": [[0, 1, 0, 13, 1.2, 5, "#2a8870"], [-6.6, 1.8, 0, 1.6, 1.2, 5, "#2a8870"], [6.6, 1.8, 0, 1.6, 1.2, 5, "#2a8870"], [-4, -0.6, 0, 2, 2, 5.6, "#e0d0a0"], [4, -0.6, 0, 2, 2, 5.6, "#e0d0a0"]],
	"candeliere": [[0, -4, 0, 6, 1.4, 4, "#c09838"], [0, -1, 0, 1.4, 5, 1.4, "#c09838"], [0, 1.6, 0, 11, 1, 1.4, "#c09838"], [-5, 3.4, 0, 1.4, 3, 1.4, "#e8e0c8"], [0, 3.8, 0, 1.4, 3.4, 1.4, "#e8e0c8"], [5, 3.4, 0, 1.4, 3, 1.4, "#e8e0c8"], [-5, 5.8, 0, 1.2, 1.8, 1.2, "!#ffb040"], [0, 6.4, 0, 1.2, 1.8, 1.2, "!#ffb040"], [5, 5.8, 0, 1.2, 1.8, 1.2, "!#ffb040"]],
	"lampadario": [[0, 4, 0, 1, 5, 1, "#8a7430"], [0, 1, 0, 12, 1.2, 1.2, "#c09838"], [0, 1, 0, 1.2, 1.2, 8, "#c09838"], [-5.6, -1, 0, 1.4, 2.6, 1.4, "!#d8f0ff"], [5.6, -1, 0, 1.4, 2.6, 1.4, "!#d8f0ff"], [0, -2, 0, 2.4, 3.4, 2.4, "!#d8f0ff"]],
	"tostapane": [[0, -1, 0, 9, 6, 5, "#c4c8d0"], [-2, 2.4, 0, 2.4, 0.8, 3.4, "#181820"], [2, 2.4, 0, 2.4, 0.8, 3.4, "#181820"], [5, -0.6, 0, 1.4, 1.4, 1.4, "#303038"], [0, -4.6, 0, 8, 1.2, 4, "#303038"]],
	"batteria": [[0, -0.6, 0, 4, 8, 4, "#287a48"], [0, -3.4, 0, 4.2, 2.4, 4.2, "#202028"], [0, 4, 0, 1.8, 1.4, 1.8, "#d0d4dc"]],
	"chitarra": [[-2, -3, 0, 7, 5, 2.2, "#b02840"], [-0.4, -0.2, 0, 4, 2, 2.2, "#b02840"], [2.4, 2.6, 0, 1.4, 8, 1.2, "#8a6038"], [3.6, 7, 0, 2.6, 2.4, 1.4, "#202028"]],
	"asta_selfie": [[-1, -2, 0, 1, 10, 1, "#c4c8d0"], [-1, -6, 0, 1.8, 3, 1.8, "#202028"], [0, 4.6, 0, 4, 7, 1, "#14161c"], [0, 4.6, 0.7, 3, 5.6, 0.4, "!#78d0ff"]],
	"stivali": [[-2.6, 0, 0, 3.6, 8, 4, "#c8a820"], [-2.6, -4.6, 1.6, 3.6, 2, 6, "#a88810"], [2.6, 0, 0, 3.6, 8, 4, "#c8a820"], [2.6, -4.6, 1.6, 3.6, 2, 6, "#a88810"]],
	"caffe": [[0, -1, 0, 5.4, 5, 5.4, "#e8e4dc"], [3.8, -1, 0, 2, 3, 1.2, "#e8e4dc"], [0, 1.7, 0, 4.4, 0.6, 4.4, "#4a2a14"], [0, 4.4, 0, 1, 2.4, 1, "#a8a8b0"]],
	"energy": [[0, -0.4, 0, 4.4, 8, 4.4, "#1c8ca8"], [0, 4, 0, 4, 1, 4, "#c4c8d0"], [0, 0, 2.4, 3, 3.4, 0.4, "!#e8ff50"]],
}


func item(parent: Node3D, id: String) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	for row: Array in ITEMS.get(id, ITEMS["secchio"]):
		var hex := str(row[6])
		var glow := hex.begins_with("!")
		var col := Color.html(hex.trim_prefix("!"))
		if glow:
			col.a = 0.1
		_box(n, Vector3(row[0], row[1], row[2]), Vector3(row[3], row[4], row[5]), col)
	return n


# ------------------------------------------------------------------ allestimento
func make() -> void:
	for g: Dictionary in pz.list:
		_make_rift(g)
	_make_lift(pz.of("peso"))
	_make_chimes(pz.of("campane"))
	_make_wind(pz.of("vento"))
	_make_dark(pz.of("buio"))
	_make_pans(pz.of("fulmine"))
	roll_node = Node3D.new()
	tw.root.add_child(roll_node)


func _make_rift(g: Dictionary) -> void:
	var y: float = rules.floor_y(g["f"], g["u"]) + RIFT_HIGH
	var node := _wall(g["u"], y, 1.8)
	var dim := _group(node)
	var lit := _group(node)
	# la crepa nel muro, a zigzag
	var path := [Vector2(-1, -9), Vector2(1.6, -5.4), Vector2(-1.8, -1.6), Vector2(1.2, 2), Vector2(-1.2, 5.6), Vector2(0.8, 9)]
	for i in path.size() - 1:
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		var d := b - a
		var mid := (a + b) * 0.5
		var wide := 2.8 - absf(i - 2) * 0.45
		for pair: Array in [[dim, Color(0.17, 0.11, 0.25), wide * 0.7], [lit, Color(0.55, 0.9, 1.0, 0.08), wide]]:
			var seg := _box(pair[0], Vector3(mid.x, mid.y, 0.0), Vector3(float(pair[2]), d.length() + 0.5, 1.0), pair[1])
			seg.rotation.z = atan2(-d.x, d.y)
		var edge := _box(lit, Vector3(mid.x + 2.2 * (1.0 if i % 2 else -1.0), mid.y, -0.4), Vector3(1.0, d.length() * 0.7, 0.6), Color(0.72, 0.35, 1.0, 0.18))
		edge.rotation.z = atan2(-d.x, d.y)
	var pips: Array = []
	for k in ClimbPuzzles.NEED:
		var off := _box(node, Vector3((k - 1) * 4.6, -13.0, 0.6), Vector3(2.4, 2.4, 1.4), Color(0.14, 0.13, 0.19))
		var on := _box(node, Vector3((k - 1) * 4.6, -13.0, 0.9), Vector3(2.6, 2.6, 1.6), Color(0.5, 0.95, 1.0, 0.08))
		pips.append([off, on])
	var halo := _halo(node, Vector3(0, 0, 2.0), Vector2(3.4, 4.2), Color(0.45, 0.6, 1.0, 0.4))
	var light := _light(node, Vector3(0, 0, 9.0), Color(0.5, 0.7, 1.0), 5.5, 0.0)
	rifts.append({"g": g, "node": node, "dim": dim, "lit": lit, "pips": pips, "halo": halo, "light": light})


## i monconi della scala che non c'e' piu'
func _stump(u: float, y: float) -> void:
	var n := _wall(u, y, 2.4)
	for dx: float in [-3.6, 3.6]:
		var rail := _box(n, Vector3(dx, 4.0 + dx * 0.4, 0), Vector3(1.3, 10.0 + dx, 1.2), ClimbSet.tone("#5a3e28", 1.1), _wood())
		rail.rotation.z = dx * 0.025
	for r in 2:
		var rung := _box(n, Vector3(0, 2.6 + r * 3.4, 0), Vector3(6.6, 0.9, 0.9), ClimbSet.tone("#5a3e28", 1.35), _wood())
		rung.rotation.z = (r - 0.5) * 0.3


func _make_lift(g: Dictionary) -> void:
	var u := pz.way_u(g)
	var l: Dictionary = rules.good_ladder(g["f"])
	var low := rules.ladder_bottom(l)
	var high := rules.ladder_top(l)
	_stump(u - 12.0, low)
	var pad := _wall(u, low, 5.8)
	tw._deck(pad, -8.0, 16.0, Color(1.2, 1.05, 0.85))
	for x: float in [-7.4, 7.4]:
		_box(pad, Vector3(x, 5.0, -4.2), Vector3(1.4, 12.0, 1.4), ClimbSet.tone("#4a3220", 1.2), _wood())
		_box(pad, Vector3(x, 6.0, 4.6), Vector3(1.2, 1.2, 1.2), ClimbSet.tone("#4a3220", 1.2), _wood())
	_box(pad, Vector3(0, 11.0, -4.2), Vector3(16.0, 1.4, 1.4), Color(0.2, 0.2, 0.25), _wood())
	# la carrucola in cima e le due funi
	var top := _wall(u - 9.0, high + 34.0, 6.0)
	_box(top, Vector3(0, 0, -3.0), Vector3(26.0, 2.4, 2.4), ClimbSet.tone("#3c2b1f", 1.3), _wood())
	for x2: float in [-10.0, 9.0]:
		_box(top, Vector3(x2, -2.4, 0), Vector3(4.4, 4.4, 1.6), Color(0.45, 0.34, 0.14), _wood())
		_box(top, Vector3(x2, -1.0, -1.8), Vector3(1.4, 1.4, 4.0), Color(0.2, 0.2, 0.25), _wood())
	var rope_a := _box(top, Vector3.ZERO, Vector3(0.8, 1.0, 0.8), Color(0.55, 0.46, 0.28), _wood())
	var rope_b := _box(top, Vector3.ZERO, Vector3(0.8, 1.0, 0.8), Color(0.55, 0.46, 0.28), _wood())
	var basket := _wall(u - 19.0, low + 30.0, 7.0)
	_box(basket, Vector3(0, -3.0, 0), Vector3(11.0, 1.2, 9.0), ClimbSet.tone("#7a5a30", 1.0), _wood())
	for side: float in [-1.0, 1.0]:
		_box(basket, Vector3(side * 5.2, 0.0, 0), Vector3(1.2, 6.0, 9.0), ClimbSet.tone("#8a6838", 1.0), _wood())
		_box(basket, Vector3(0, 0.0, side * 4.2), Vector3(11.0, 6.0, 1.0), ClimbSet.tone("#96723e", 1.0), _wood())
		var strap := _box(basket, Vector3(side * 2.8, 6.4, 0), Vector3(0.6, 8.0, 0.6), Color(0.55, 0.46, 0.28), _wood())
		strap.rotation.z = side * 0.55
	lift = {"u": u, "low": low, "high": high, "pad": pad, "basket": basket, "ra": rope_a, "rb": rope_b, "at": low}


func _symbol(parent: Node3D, which: int, size: float, col: Color) -> void:
	var rows: Array = []
	match which:
		0:      # la luna
			rows = [".###.", "##...", "#....", "##...", ".###."]
		1:      # la stella
			rows = ["..#..", "..#..", "#####", ".###.", "#...#"]
		_:      # il teschio
			rows = [".###.", "#.#.#", "#####", ".###.", ".#.#."]
	for y in rows.size():
		for x in 5:
			if str(rows[y])[x] == "#":
				_box(parent, Vector3((x - 2) * size, (2 - y) * size, 0), Vector3(size, size, 0.9), col)


func _make_chimes(g: Dictionary) -> void:
	var small: ArrayMesh = tw._bell_mesh("#c8a040")
	for i in ClimbPuzzles.BELL_AT.size():
		var u := pz.spot_u(g, ClimbPuzzles.BELL_AT[i])
		var n := _wall(u, rules.floor_y(g["f"], u) + 11.0, 3.2)
		_box(n, Vector3(0, 7.6, 0.4), Vector3(1.4, 1.4, 6.4), Color(0.2, 0.19, 0.24))
		var swing := _group(n, Vector3(0, 7.0, 3.0))
		var mi := MeshInstance3D.new()
		mi.mesh = small
		mi.material_override = tw.fig_mat
		swing.add_child(mi)
		mi.position = Vector3(0, -6.0, 0) * V
		mi.scale = Vector3.ONE * 0.9
		var plate := _group(n, Vector3(0, 15.0, 0.4))
		_box(plate, Vector3(0, 0, -0.8), Vector3(11.0, 11.0, 0.8), Color(0.12, 0.11, 0.15))
		var sign_dim := _group(plate)
		_symbol(sign_dim, i, 1.8, Color(0.95, 0.86, 0.5, 0.35))
		var halo := _halo(n, Vector3(0, 3.0, 5.0), Vector2(2.2, 2.2), Color(0.55, 1.0, 0.6, 0.55))
		halo.visible = false
		chimes.append({"node": n, "swing": swing, "halo": halo, "hit": -10.0})
	# l'incisione con l'ordine
	var pu := pz.spot_u(g, ClimbPuzzles.PLAQUE_AT)
	var slab := _wall(pu, rules.floor_y(g["f"], pu) + 22.0, 1.8)
	_box(slab, Vector3(0, 0, -0.4), Vector3(36.0, 13.0, 1.4), Color(0.28, 0.27, 0.31))
	for z: float in [7.2, -7.2]:
		_box(slab, Vector3(0, z, 0.2), Vector3(39.0, 1.6, 2.2), Color(0.17, 0.16, 0.2))
	for k in 3:
		var cut := _group(slab, Vector3((k - 1) * 11.4, 0, 0.8))
		_symbol(cut, int(pz.order[k]), 1.7, Color(0.95, 0.86, 0.5, 0.35))
		if k < 2:
			_box(slab, Vector3((k - 0.5) * 11.4, 0, 0.7), Vector3(2.2, 0.8, 0.6), Color(0.6, 0.55, 0.4))
	plaque_dirt = _group(slab, Vector3(0, 0, 2.2))
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for m in 70:
		var green := m % 3 != 0
		var col := Color(0.1, 0.17, 0.09) if green else Color(0.17, 0.13, 0.09)
		_box(plaque_dirt, Vector3(rng.randf_range(-17.0, 17.0), rng.randf_range(-5.6, 5.6), rng.randf_range(-0.4, 1.0)),
				Vector3(rng.randf_range(2.2, 6.0), rng.randf_range(1.8, 4.2), rng.randf_range(0.5, 1.2)), col * rng.randf_range(0.85, 1.25))
	# la grata davanti alla scala
	var l: Dictionary = rules.good_ladder(g["f"])
	grate = _wall(l["u"], rules.ladder_bottom(l), 6.2)
	for b in 6:
		_box(grate, Vector3(-8.0 + b * 3.2, 12.0, 0), Vector3(1.0, 24.0, 1.0), Color(0.22, 0.22, 0.28))
		_box(grate, Vector3(-8.0 + b * 3.2, 24.8, 0), Vector3(1.6, 2.0, 1.6), Color(0.45, 0.34, 0.14))
	for h2: float in [3.0, 13.0, 22.0]:
		_box(grate, Vector3(0, h2, 0.2), Vector3(18.4, 1.2, 1.2), Color(0.3, 0.29, 0.36))


func _make_wind(g: Dictionary) -> void:
	var col := pz.way_u(g)
	var low := rules.floor_y(g["f"], col)
	_stump(col, low)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 26:
		var made := ClimbSet.soft_quad(tw.root, Vector2(rng.randf_range(0.1, 0.3), rng.randf_range(1.1, 2.6)), Color(0.75, 0.9, 1.0, 0.2), true)
		streaks.append([made[0], made[1], rng.randf_range(-10.0, 10.0), rng.randf(), rng.randf_range(0.55, 1.1), rng.randf_range(8.0, 15.0)])
	for ledge: Array in ClimbPuzzles.LEDGES:
		var n := _wall(col + float(ledge[0]), low + float(ledge[1]), 9.0)
		var wide := float(ledge[2]) * 2.0
		_box(n, Vector3(0, 0, -1.0), Vector3(wide, 3.2, 12.0), Color(0.31, 0.29, 0.33))
		_box(n, Vector3(0, 1.9, -1.0), Vector3(wide + 0.8, 0.9, 12.6), Color(0.13, 0.2, 0.11))
		_box(n, Vector3(0, 2.0, 5.4), Vector3(wide + 1.0, 1.0, 0.8), Color(0.62, 0.6, 0.66))      # il bordo chiaro: si vede arrivare
		for x: float in [-wide * 0.3, wide * 0.3]:
			var brace := _box(n, Vector3(x, -4.6, -4.6), Vector3(2.4, 7.6, 2.4), Color(0.23, 0.22, 0.26))
			brace.rotation.x = -0.5
	held_item = Node3D.new()
	tw.root.add_child(held_item)
	parked = Node3D.new()
	tw.root.add_child(parked)
	torch_item = Node3D.new()
	tw.root.add_child(torch_item)
	torch_light = _light(torch_item, Vector3.ZERO, Color(1.0, 0.6, 0.24), 5.0, 2.2)


func _make_dark(g: Dictionary) -> void:
	for i in ClimbPuzzles.BRAZIER_AT.size():
		var u := pz.spot_u(g, ClimbPuzzles.BRAZIER_AT[i])
		var n := _wall(u, rules.floor_y(g["f"], u) + 11.0, 3.4)
		_box(n, Vector3(0, -3.6, -1.4), Vector3(1.4, 1.4, 4.6), Color(0.19, 0.19, 0.23))
		_box(n, Vector3(0, -2.0, 1.0), Vector3(6.4, 2.6, 5.0), Color(0.24, 0.21, 0.2))
		_box(n, Vector3(0, -0.6, 1.0), Vector3(7.4, 0.9, 6.0), Color(0.4, 0.31, 0.17))
		_box(n, Vector3(0, -0.1, 1.0), Vector3(4.6, 0.8, 3.4), Color(0.1, 0.07, 0.06))
		var flame := _group(n, Vector3(0, 0.6, 1.0))
		_box(flame, Vector3(0, 0.8, 0), Vector3(4.2, 2.6, 3.4), Color(1.0, 0.45, 0.1, 0.1))
		_box(flame, Vector3(0.4, 3.0, 0), Vector3(2.6, 2.6, 2.4), Color(1.0, 0.7, 0.2, 0.08))
		_box(flame, Vector3(-0.3, 5.2, 0), Vector3(1.2, 2.0, 1.2), Color(1.0, 0.92, 0.55, 0.05))
		_halo(flame, Vector3(0, 2.6, 2.0), Vector2(2.0, 2.4), Color(1.0, 0.55, 0.18, 0.4))
		var light := _light(n, Vector3(0, 5.0, 11.0), Color(1.0, 0.62, 0.28), 8.0, 3.0)
		braziers.append({"flame": flame, "light": light})
	# gli appigli: quattro gruppi dal basso in alto, ognuno legato al suo braciere
	var l: Dictionary = rules.good_ladder(g["f"])
	var low := rules.ladder_bottom(l)
	var high := rules.ladder_top(l)
	for s in 4:
		var group := Node3D.new()
		tw.root.add_child(group)
		var from := low + (high - low) * s / 4.0
		for k in 3:
			var peg := _wall(float(l["u"]) + (3.0 if (s * 3 + k) % 2 else -3.0), from + 2.0 + k * (high - low) / 12.0, 2.6)
			var keep: Transform3D = peg.global_transform
			tw.root.remove_child(peg)
			group.add_child(peg)
			peg.global_transform = keep
			_box(peg, Vector3(0, 0, 0), Vector3(4.4, 1.6, 4.0), Color(0.42, 0.4, 0.46))
			_box(peg, Vector3(0, 1.1, 0.4), Vector3(3.0, 0.7, 2.6), Color(0.45, 0.8, 1.0, 0.12))
		holds.append(group)


func _make_pans(g: Dictionary) -> void:
	for i in ClimbPuzzles.PAN_AT.size():
		var u := pz.spot_u(g, ClimbPuzzles.PAN_AT[i])
		var n := _wall(u, rules.floor_y(g["f"], u) + PAN_HIGH, 3.4)
		for link in 7:
			_box(n, Vector3(0, 8.0 + link * 2.8, 0), Vector3(0.7 if link % 2 else 1.8, 3.0, 1.8 if link % 2 else 0.7), Color(0.45, 0.43, 0.5))
		_box(n, Vector3(0, 6.6, 0), Vector3(2.6, 1.2, 1.4), Color(0.45, 0.34, 0.14))
		_halo(n, Vector3(0, 0, 0.2), Vector2(1.9, 1.9), Color(0.4, 0.6, 1.0, 0.16))
		var turn := _group(n, Vector3(0, 0, 1.0))
		pans.append({"node": n, "turn": turn, "id": "", "hit": -10.0, "angle": 0.0})
	beam = Node3D.new()
	tw.root.add_child(beam)
	seal = Node3D.new()
	tw.goal.add_child(seal)
	for yy: float in [3.4, 7.6]:
		_box(seal, Vector3(0, yy, 0), Vector3(9.0, 1.6, 9.0), Color(0.3, 0.2, 0.09))
	for corner: Vector2 in [Vector2(-4.2, 4.4), Vector2(4.2, 4.4)]:
		_box(seal, Vector3(corner.x, 5.5, corner.y), Vector3(1.6, 8.4, 1.0), Color(0.3, 0.2, 0.09))
	_box(seal, Vector3(0, 5.5, 5.0), Vector3(3.6, 3.6, 1.0), Color(0.8, 0.2, 0.16, 0.5))


# ------------------------------------------------------------------ voli: oggetti e scintille
func _fly(node: Node3D, from: Vector3, to: Vector3, dur: float, arc: float, spin: float, then := Callable()) -> void:
	node.position = from
	flying.append({"node": node, "from": from, "to": to, "t": 0.0, "dur": dur, "arc": arc, "spin": spin, "then": then})


## la scintilla del difensore caduto vola nella frattura
func spark_to(gate_index: int, u: float, y: float) -> void:
	var g: Dictionary = pz.list[gate_index]
	var n := Node3D.new()
	tw.root.add_child(n)
	_box(n, Vector3.ZERO, Vector3.ONE * 2.6, Color(0.6, 0.95, 1.0, 0.06))
	_halo(n, Vector3.ZERO, Vector2(1.2, 1.2), Color(0.5, 0.8, 1.0, 0.7))
	_fly(n, tw.spot(u, y, 8.0), tw.spot(g["u"], rules.floor_y(g["f"], g["u"]) + RIFT_HIGH, 3.0), 0.75, 14.0 * V, 8.0)


## la frattura ha sputato l'oggetto: se serve vola al suo posto, se no cade giu' dalla torre
func result(gate_index: int, useful: bool) -> void:
	var g: Dictionary = pz.list[gate_index]
	var from_y: float = rules.floor_y(g["f"], g["u"]) + RIFT_HIGH
	var n := Node3D.new()
	tw.root.add_child(n)
	var model := item(n, g["last"])
	model.scale = Vector3.ONE * 1.5
	n.basis = Basis(Vector3.UP, tw._angle(g["u"]))
	var from: Vector3 = tw.spot(g["u"], from_y, 15.0)
	if not useful:
		_fly(n, from, tw.spot(float(g["u"]) + 24.0, from_y - 130.0, 34.0), 1.9, 28.0 * V, 7.0)
		return
	var to: Vector3 = from
	var dur := ClimbPuzzles.LIFT_LOAD
	match str(g["kind"]):
		"peso":
			to = tw.spot(float(lift["u"]) - 19.0, float(lift["low"]) + 32.0, 7.0)
		"campane":
			var pu := pz.spot_u(g, ClimbPuzzles.PLAQUE_AT)
			to = tw.spot(pu, rules.floor_y(g["f"], pu) + 22.0, 9.0)
			dur = 0.7
		"vento":
			to = tw.spot(pz.way_u(g), rules.floor_y(g["f"], pz.way_u(g)) + 24.0, 10.0)
			dur = 1.2
		"buio":
			to = tw.spot(g["u"], from_y - 8.0, 10.0)
			dur = 1.2
		"fulmine":
			var mu := pz.spot_u(g, ClimbPuzzles.PAN_AT[1])
			to = tw.spot(mu, rules.floor_y(g["f"], mu) + PAN_HIGH, 6.0)
			dur = 0.9
	_fly(n, from, to, dur, 12.0 * V, 5.0)


func strike(i: int) -> void:
	if i >= 0 and i < chimes.size():
		chimes[i]["hit"] = rules.t


func turned(i: int) -> void:
	var g := pz.of("fulmine")
	var u := pz.spot_u(g, ClimbPuzzles.PAN_AT[i])
	var y := rules.floor_y(g["f"], u)
	for step in 6:      # l'arco di magia dal colpo allo specchio
		tw._spark(u, y + 11.0 + (PAN_HIGH - 11.0) * step / 5.0, Color(0.6, 0.9, 1.0, 0.1), 2)
	for k in [i, i + 1]:
		if k < pans.size():
			pans[k]["hit"] = rules.t


# ------------------------------------------------------------------ ogni fotogramma
func update(dt: float) -> void:
	_update_rifts()
	_update_roll()
	for f: Dictionary in flying:
		f["t"] = float(f["t"]) + dt
		var k := clampf(float(f["t"]) / float(f["dur"]), 0.0, 1.0)
		var node: Node3D = f["node"]
		node.position = (f["from"] as Vector3).lerp(f["to"], k * k * (3.0 - 2.0 * k)) + Vector3(0.0, sin(k * PI) * float(f["arc"]), 0.0)
		if node.get_child_count() > 0:
			(node.get_child(0) as Node3D).rotation.y = (1.0 - k) * float(f["spin"])
		if k >= 1.0:
			if (f["then"] as Callable).is_valid():
				(f["then"] as Callable).call()
			node.queue_free()
	flying = flying.filter(func(x): return float(x["t"]) < float(x["dur"]))
	_update_lift(dt)
	_update_chimes(dt)
	_update_wind()
	_update_carried()
	_update_dark()
	_update_pans(dt)


func _update_rifts() -> void:
	for r: Dictionary in rifts:
		var g: Dictionary = r["g"]
		var node: Node3D = r["node"]
		node.visible = not g["solved"] and g["state"] != "usata" and absf(rules.floor_y(g["f"], g["u"]) - float(rules.h["y"])) < 130.0
		var open: bool = g["state"] in ["pronta", "estrae"]
		(r["dim"] as Node3D).visible = not open
		var lit: Node3D = r["lit"]
		lit.visible = open
		var beat := 0.5 + 0.5 * sin(rules.t * (11.0 if g["state"] == "estrae" else 4.0))
		lit.scale = Vector3(1.0 + 0.22 * beat, 1.0 + 0.05 * beat, 1.0)
		(r["halo"] as Node3D).visible = open
		(r["halo"] as Node3D).scale = Vector3.ONE * (0.85 + 0.3 * beat)
		var light: OmniLight3D = r["light"]
		light.visible = node.visible and (open or int(g["sparks"]) > 0)
		light.light_energy = 2.2 + 1.6 * beat if open else 0.35 * int(g["sparks"])
		for k in (r["pips"] as Array).size():
			var pair: Array = r["pips"][k]
			var wanted: bool = k < int(g["need"]) and not open
			(pair[0] as Node3D).visible = wanted and k >= int(g["sparks"])
			(pair[1] as Node3D).visible = wanted and k < int(g["sparks"])


## il giro: gli oggetti si danno il cambio davanti alla frattura, sempre piu' lenti
func _update_roll() -> void:
	var now := -1
	for i in pz.list.size():
		if pz.list[i]["state"] == "estrae":
			now = i
	if now < 0:
		roll_node.visible = false
		roll_id = ""
		return
	var g: Dictionary = pz.list[now]
	var k := clampf((rules.t - float(g["t0"])) / ClimbPuzzles.DRAW_TIME, 0.0, 1.0)
	var id: String = roll_name(g)
	roll_node.visible = true
	roll_node.position = tw.spot(g["u"], rules.floor_y(g["f"], g["u"]) + RIFT_HIGH, 15.0)
	if id != roll_id:
		roll_id = id
		for child in roll_node.get_children():
			child.queue_free()
		item(roll_node, id).scale = Vector3.ONE * 1.5
	roll_node.basis = Basis(Vector3.UP, tw._angle(g["u"]) + (1.0 - k) * 2.0)


## quale oggetto sta passando adesso (alla fine si ferma su quello estratto)
func roll_name(g: Dictionary) -> String:
	var k := clampf((rules.t - float(g["t0"])) / ClimbPuzzles.DRAW_TIME, 0.0, 1.0)
	if k > 0.86:
		return g["last"]
	var ids: Array = Chrono.JUNK.keys()
	var step := int((1.0 - (1.0 - k) * (1.0 - k)) * 17.0)
	return ids[posmod(step * 7 + hash(g["last"]), ids.size())]


func _update_lift(dt: float) -> void:
	var g := pz.of("peso")
	var riding: bool = rules.h["state"] == "lift"
	# la pedana segue Kilgore; da sola torna giu' piano
	if riding:
		lift["at"] = rules.h["y"]
	else:
		lift["at"] = move_toward(float(lift["at"]), float(lift["low"]), 14.0 * dt)
	var at: float = lift["at"]
	tw._set_on_wall(lift["pad"], lift["u"], at, 5.8)
	var done := clampf((at - float(lift["low"])) / (float(lift["high"]) - float(lift["low"])), 0.0, 1.0)
	var loaded: bool = pz.has_item(g) and (g["solved"] or rules.t - float(g["t0"]) >= ClimbPuzzles.LIFT_LOAD)
	var by: float = float(lift["low"]) + 30.0 - done * 34.0
	if loaded and not riding:
		by = float(lift["low"]) + 24.0
	tw._set_on_wall(lift["basket"], float(lift["u"]) - 19.0, by, 7.0)
	if loaded and basket_item == null:
		basket_item = item(lift["basket"], g["item"])
		basket_item.position = Vector3(0, 1.8, 0) * V
		basket_item.scale = Vector3.ONE * 1.25
	var top_y: float = float(lift["high"]) + 34.0
	for pair: Array in [[lift["ra"], -10.0, by + 10.0], [lift["rb"], 9.0, at + 11.0]]:
		var rope: Node3D = pair[0]
		var length: float = maxf(1.0, top_y - float(pair[2]) - 2.4)
		rope.position = Vector3(pair[1], -2.4 - length * 0.5, 0.0) * V
		rope.scale.y = length


func _update_chimes(dt: float) -> void:
	var g := pz.of("campane")
	var clean: bool = g["solved"] or pz.has_item(g)
	if plaque_dirt != null:
		var since: float = rules.t - float(g["t0"])
		var wiped := 1.0 if g["solved"] else (clampf((since - 0.7) / 1.8, 0.0, 1.0) if clean else 0.0)
		var many := plaque_dirt.get_child_count()
		for d in many:      # lo sporco se ne va da sinistra a destra
			var bit: Node3D = plaque_dirt.get_child(d)
			bit.visible = (bit.position.x / V + 17.0) / 34.0 >= wiped * 1.08 - 0.04
		var working: bool = clean and not g["solved"] and since > 0.7 and since < 2.5
		if working and scrub == null:
			scrub = Node3D.new()
			tw.root.add_child(scrub)
			item(scrub, g["item"]).scale = Vector3.ONE * 1.4
		if scrub != null:
			if working:
				var pu := pz.spot_u(g, ClimbPuzzles.PLAQUE_AT) - 17.0 + wiped * 34.0
				scrub.position = tw.spot(pu, rules.floor_y(g["f"], pu) + 22.0 + sin(rules.t * 24.0) * 4.0, 8.0)
				scrub.basis = Basis(Vector3.UP, tw._angle(pu)) * Basis(Vector3.BACK, sin(rules.t * 19.0) * 0.4)
				if randf() < 0.4:
					tw._spark(pu, rules.floor_y(g["f"], pu) + 20.0, Color(0.14, 0.18, 0.1), 2)
			else:
				scrub.queue_free()
				scrub = null
	for i in chimes.size():
		var c: Dictionary = chimes[i]
		var age: float = rules.t - float(c["hit"])
		(c["swing"] as Node3D).rotation.z = sin(age * 11.0) * 0.55 * maxf(0.0, 1.0 - age / 1.6) if age >= 0.0 else 0.0
		var place: int = (pz.order as Array).find(i)
		(c["halo"] as Node3D).visible = g["solved"] or place < int(g["progress"])
	var open: bool = g["solved"]
	var want := 27.0 if open else 0.0
	var l: Dictionary = rules.good_ladder(g["f"])
	var cur: float = grate.get_meta("up", 0.0)
	cur = move_toward(cur, want, 20.0 * dt)
	grate.set_meta("up", cur)
	tw._set_on_wall(grate, l["u"], rules.ladder_bottom(l) + cur, 6.2)
	grate.visible = cur < 26.0


func _update_wind() -> void:
	var g := pz.of("vento")
	var col := pz.way_u(g)
	var low := rules.floor_y(g["f"], col)
	var near: bool = absf(float(rules.h["y"]) - low) < 150.0
	var strong := 1.0 if not pz.has_item(g) or g["solved"] else 1.5
	for s: Array in streaks:
		var node: MeshInstance3D = s[0]
		node.visible = near
		if not near:
			continue
		var ph := fposmod(rules.t * float(s[4]) * 0.55 + float(s[3]), 1.0)
		node.position = tw.spot(col + float(s[2]) + sin(rules.t * 2.0 + float(s[3]) * 9.0) * 2.0, low + ph * 100.0, float(s[5]))
		(s[1] as StandardMaterial3D).albedo_color.a = 0.2 * strong * sin(ph * PI)
	# l'oggetto che porta su Kilgore
	var using: bool = rules.h["state"] == "glide" or bool(rules.h.get("umbrella", false))
	held_item.visible = using
	if using:
		if held_id != str(g["item"]):
			held_id = g["item"]
			for child in held_item.get_children():
				child.queue_free()
			item(held_item, held_id).scale = Vector3.ONE * 1.35
		var under: bool = held_id == "skateboard"
		held_item.position = tw.spot(rules.h["u"], float(rules.h["y"]) + (-2.0 if under else 25.0), tw.hero_out)
		held_item.basis = Basis(Vector3.UP, tw._angle(rules.h["u"])) * Basis(Vector3.BACK, sin(rules.t * 3.2) * 0.14)


## l'oggetto non si equipaggia mai: sta dove serve. Nel vento aspetta sospeso nella corrente; quello del fuoco segue Kilgore
func _swap_model(holder: Node3D, now: String, wanted: String, size: float) -> String:
	if now != wanted:
		for child in holder.get_children():
			if not child is OmniLight3D:
				child.queue_free()
		item(holder, wanted).scale = Vector3.ONE * size
	return wanted


func _update_carried() -> void:
	var w := pz.of("vento")
	var using: bool = rules.h["state"] == "glide" or bool(rules.h.get("umbrella", false))
	parked.visible = pz.has_item(w) and not using and (w["solved"] or rules.t - float(w["t0"]) >= 1.2)
	if parked.visible:
		parked_id = _swap_model(parked, parked_id, w["item"], 1.35)
		var col := pz.way_u(w)
		parked.position = tw.spot(col, rules.floor_y(w["f"], col) + 24.0 + sin(rules.t * 2.6) * 2.5, 10.0)
		parked.basis = Basis(Vector3.UP, tw._angle(col) + sin(rules.t * 1.3) * 0.5)
	var d := pz.of("buio")
	torch_item.visible = fiery()
	if torch_item.visible:
		torch_id = _swap_model(torch_item, torch_id, d["item"], 0.95)
		var h: Dictionary = rules.h
		var u: float = float(h["u"]) - float(h["face"]) * 10.0
		torch_item.position = tw.spot(u, float(h["y"]) + 22.0 + sin(rules.t * 3.4) * 1.6, 9.0)
		torch_item.basis = Basis(Vector3.UP, tw._angle(u))
		torch_light.light_energy = 2.2 + 0.4 * sin(rules.t * 15.0)
		if randf() < 0.25:
			tw._spark(u, float(h["y"]) + 24.0, Color(1.0, 0.6, 0.15, 0.15), 1)


## la magia adesso da' fuoco? (si e' nel lato buio con l'oggetto uscito dalla frattura)
func fiery() -> bool:
	var d := pz.of("buio")
	return pz.has_item(d) and not d["solved"] and int(rules.h["f"]) == int(d["f"]) and rules.t - float(d["t0"]) >= 1.2


func _update_dark() -> void:
	var g := pz.of("buio")
	for i in braziers.size():
		var on := pz.brazier_on(g, i)
		var left: float = ClimbPuzzles.BURN - (rules.t - float(g["lit"][i]))
		var dying: bool = on and not g["solved"] and left < 4.0
		var show: bool = on and not (dying and int(rules.t * 11.0) % 2 == 0)
		var flame: Node3D = braziers[i]["flame"]
		flame.visible = show
		flame.scale = Vector3(1.0, (0.55 if dying else 1.0) * (1.0 + 0.14 * sin(rules.t * 15.0 + i * 2.0)), 1.0)
		var light: OmniLight3D = braziers[i]["light"]
		light.visible = on and absf(rules.floor_y(g["f"], pz.spot_u(g, ClimbPuzzles.BRAZIER_AT[i])) - float(rules.h["y"])) < 90.0
		light.light_energy = (1.7 if dying else 3.1) * (1.0 + 0.1 * sin(rules.t * 13.0 + i))
		(holds[i] as Node3D).visible = on


func _beam_piece(a: Vector3, b: Vector3, thick: float, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var m := ClimbSet.Mesher.new()
	var d := b - a
	var way := d.normalized()
	var side := way.cross(Vector3.UP).normalized()
	if side.length() < 0.5:
		side = Vector3.RIGHT
	m.box((a + b) * 0.5 / V, Basis(side, way, side.cross(way)), Vector3(thick, d.length() / V, thick), col)
	mi.mesh = m.mesh()
	mi.material_override = tw.fig_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.add_child(mi)


func _update_pans(dt: float) -> void:
	var g := pz.of("fulmine")
	var there: bool = pz.has_item(g) and (g["solved"] or rules.t - float(g["t0"]) >= 0.9)
	for i in pans.size():
		var p: Dictionary = pans[i]
		var turn: Node3D = p["turn"]
		turn.visible = there
		if there and p["id"] != g["item"]:
			p["id"] = g["item"]
			item(turn, g["item"]).scale = Vector3.ONE * 1.25
		var off := 0 if g["solved"] else posmod(int(g["val"][i]) - int(g["want"][i]), 3)
		var want: float = off * TAU / 3.0
		p["angle"] = rotate_toward(float(p["angle"]), want, 9.0 * dt)
		turn.rotation.z = p["angle"]
	# il raggio di prova: segue le pentole girate bene e sbanda sulla prima sbagliata
	var depth := pz.beam_depth(g)
	var firing: bool = float(g["done_t"]) >= 0.0 and not g["solved"]
	var near: bool = absf(float(rules.h["y"]) - rules.floor_y(rules.top, pz.spot_u(g, 38.0))) < 80.0
	beam.visible = there and not g["solved"] and near
	if not beam.visible:
		return
	var key := "%d|%s|%d" % [depth, str(g["val"]), int(rules.t * 14.0)]
	if key == beam_key:
		return
	beam_key = key
	for child in beam.get_children():
		child.queue_free()
	var pts: Array = []
	var first := pz.spot_u(g, ClimbPuzzles.PAN_AT[0])
	pts.append(tw.spot(first - 10.0, rules.floor_y(rules.top, first) + PAN_HIGH + 30.0, 6.0))
	for k in ClimbPuzzles.PAN_AT.size():
		var u := pz.spot_u(g, ClimbPuzzles.PAN_AT[k])
		pts.append(tw.spot(u, rules.floor_y(rules.top, u) + PAN_HIGH + (5.0 if k % 2 else -1.0), 8.5))
		if k >= depth:
			break
	if depth >= ClimbPuzzles.PAN_AT.size():
		pts.append(tw.spot(rules.goal_u, rules.floor_y(rules.top, rules.goal_u) + 7.0, 9.0))
	else:
		var from_u := pz.spot_u(g, ClimbPuzzles.PAN_AT[depth])
		var off2 := posmod(int(g["val"][depth]) - int(g["want"][depth]), 3)
		pts.append(tw.spot(from_u + (-14.0 if off2 == 1 else 18.0), rules.floor_y(rules.top, from_u) + PAN_HIGH + (24.0 if off2 == 1 else -13.0), 10.0))
	var col := Color(0.75, 0.92, 1.0, 0.05) if firing else Color(0.45, 0.75, 1.0, 0.25)
	for s in pts.size() - 1:
		var a: Vector3 = pts[s]
		var b: Vector3 = pts[s + 1]
		var mid := a.lerp(b, 0.5) + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * V * (2.2 if firing else 0.7)
		_beam_piece(a, mid, 2.0 if firing else 1.0, col)
		_beam_piece(mid, b, 2.0 if firing else 1.0, col)


func after_seal() -> void:
	seal.visible = false
	beam.visible = false
