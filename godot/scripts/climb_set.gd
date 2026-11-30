class_name ClimbSet
extends RefCounted
## La scenografia della scalata: il campanile di pietra vecchia (mai due blocchi uguali), le passerelle di legno
## consumato, le scale, e attorno bosco e cimitero. Tutto in unita' delle figure (ClimbRules), poi scalato in celle.

const V := 0.0625 * 0.95 * 2.0       # lato di un cubo, come SideRigs.V
const GROUND := -26.0                # il piede della torre, sotto la prima rampa
const STONES := ["#4e4752", "#47404a", "#554a4c", "#434650", "#58505a", "#4a4440"]
const MOSS := ["#26351e", "#2e3b21", "#202d1b", "#383e22"]
const WOOD := ["#453021", "#4d3725", "#3b2a1d", "#503c27", "#412e20"]      # il legno delle croci e dei carri
const STONE := Color(0.205, 0.196, 0.215)      # la pietra della cappella, un po' piu' scura: con le torce sembrava pallida

var rules: ClimbRules
var root: Node3D
var sk                               # W3DSkin
var wall_mat: ShaderMaterial        # il materiale dei muri del mondo (giunti dei blocchi compresi)
var wood_mat: ShaderMaterial        # lo stesso, senza giunti: assi, scale, terra
var windows: Array = []             # finestre accese: punti nel riferimento della scalata, in celle
var flames: Array = []              # torce: davanti alla fiamma, stesso riferimento (le aggiunge climb_tower.gd)
const BRIGHT := 1.12                 # la torre si legge un poco meglio dei muri del villaggio, che hanno i lampioni
var lamps: Array = []                # bagliori delle feritoie accese: [nodo, materiale, fase]


## raccoglie triangoli colorati e ne fa una mesh
class Mesher:
	var st := SurfaceTool.new()
	var used := false

	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
		used = true
		for p: Vector3 in [a, b, c]:
			st.set_color(col)
			st.add_vertex(p)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
		tri(a, b, c, col)
		tri(a, c, d, col)

	## un parallelepipedo orientato: centro, orientamento, misure (in unita' delle figure)
	func box(at: Vector3, basis: Basis, size: Vector3, col: Color) -> void:
		var h := size * 0.5
		var p: Array = []
		for k in 8:
			p.append((at + basis * Vector3(h.x if k & 1 else -h.x, h.y if k & 2 else -h.y, h.z if k & 4 else -h.z)) * ClimbSet.V)
		for f: Array in [[1, 3, 7, 5], [0, 4, 6, 2], [2, 6, 7, 3], [0, 1, 5, 4], [4, 5, 7, 6], [0, 2, 3, 1]]:
			quad(p[f[0]], p[f[1]], p[f[2]], p[f[3]], col)

	func mesh() -> ArrayMesh:
		return st.commit() if used else null


static func hash3(a: float, b: float, c := 0.0) -> float:
	var v := sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453
	return v - floorf(v)


static func tone(hex: String, k: float) -> Color:
	var c := Color.html(hex)
	return Color(clampf(c.r * k, 0.0, 1.0), clampf(c.g * k, 0.0, 1.0), clampf(c.b * k, 0.0, 1.0), 1.0)


## dove sta il punto (u, y) a distanza "o" dal muro: [posizione in unita', da che parte guarda il muro li']
static func on_tower(u: float, y: float, o: float) -> Array:
	var turn := floorf(u / ClimbRules.SIDE)
	var r := u - turn * ClimbRules.SIDE
	var base := turn * PI * 0.5
	var R := ClimbRules.R
	var p: Vector3
	var ang := base
	if r < ClimbRules.FACE:
		p = Vector3(r - R, y, R + o)
	else:
		var th := (r - ClimbRules.FACE) / ClimbRules.CORNER * PI * 0.5
		p = Vector3(R + o * sin(th), y, R + o * cos(th))
		ang = base + th
	return [Basis(Vector3.UP, base) * p, ang]


func _add(mesher: Mesher, parent: Node3D = null, material: Material = null) -> MeshInstance3D:
	var mesh := mesher.mesh()
	if mesh == null:
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material if material != null else wall_mat
	(parent if parent != null else root).add_child(mi)
	return mi


static func make_material(gamma: float, strength: float, sat: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/campanile.gdshader")
	m.set_shader_parameter("gamma_in", gamma)
	m.set_shader_parameter("forza", strength)
	m.set_shader_parameter("saturazione", sat)
	return m


## luce di notte: poca di fronte, un filo dall'alto e una luce di taglio blu che disegna i contorni
static func night(m: ShaderMaterial, base_l: float, front: float, top: float, rim: float, from := Vector3(0.35, 0.28, -1.0)) -> ShaderMaterial:
	m.set_shader_parameter("luce_base", base_l)
	m.set_shader_parameter("luce_vista", front)
	m.set_shader_parameter("luce_alto", top)
	m.set_shader_parameter("taglio_dir", from)
	m.set_shader_parameter("taglio_forza", rim)
	return m


static func soft_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.0)])
	var tx := GradientTexture2D.new()
	tx.gradient = g
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5)
	tx.fill_to = Vector2(1.0, 0.5)
	return tx


## una macchia morbida sempre rivolta alla camera (bagliore o sbuffo di foschia); misure in celle
static func soft_quad(parent: Node3D, size: Vector2, col: Color, add := false) -> Array:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_color = col
	m.albedo_texture = soft_texture()
	m.disable_fog = true
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return [mi, m]


## una copia del materiale del mondo, ferma: niente curvatura ne' quote del terreno (la torre sta a parte)
static func world_material(skin, joints: bool) -> ShaderMaterial:
	var m := (skin.mat as ShaderMaterial).duplicate() as ShaderMaterial
	for row: Array in [["curve", 0.0], ["fade_a", 150.0], ["fade_b", 170.0], ["ground_follow", 0.0], ["side_cut_exempt", 1.0],
			["patt", 1.0 if joints else 0.0], ["hero_glow", 0.66], ["near_cut", 0.0]]:
		m.set_shader_parameter(row[0], row[1])
	return m


## il gioco cambia luce e tinte del mondo a seconda dell'ora: la torre le segue
func follow_world() -> void:
	for m: ShaderMaterial in [wall_mat, wood_mat]:
		for key: String in ["boost", "sat_k", "floor_min", "gamma_in"]:
			var value: Variant = sk.mat.get_shader_parameter(key)
			if value != null:
				m.set_shader_parameter(key, float(value) * (BRIGHT if key == "boost" else 1.0))


## le luci delle finestre piu' vicine alla quota "y" (celle), con le stesse luci calde delle case
func set_lamps(base: Vector3, y: float) -> void:
	var near: Array = windows + flames
	near.sort_custom(func(a0, b0): return absf((a0 as Vector3).y - y) < absf((b0 as Vector3).y - y))
	var lamps := PackedVector4Array()
	var tints := PackedVector3Array()
	for i in 16:
		var w: Vector3 = base + near[i] if i < near.size() else Vector3.ZERO
		lamps.append(Vector4(w.x, w.y, w.z, 0.85 if i < near.size() else 0.0))
		tints.append(Vector3.ZERO)
	for m: ShaderMaterial in [wall_mat, wood_mat]:
		m.set_shader_parameter("lamps", lamps)
		m.set_shader_parameter("lamp_col", tints)


func build(parent: Node3D, climb_rules: ClimbRules, skin = null) -> void:
	rules = climb_rules
	root = parent
	sk = skin
	wall_mat = ClimbSet.world_material(sk, true)
	wood_mat = ClimbSet.world_material(sk, false)
	follow_world()
	var top_y := float(rules.floors[rules.top]["y"]) + 150.0
	for k in 4:
		_face(k, top_y * V)
	_walkways()
	_ladders()
	_surroundings()


const SECTION := 13.0       # altezza di una sezione di muro, in celle


func _place(o: W3DBuilder, material: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = o.mesh()
	mi.material_override = material
	mi.position = at
	root.add_child(mi)
	return mi


## un lato della torre, costruito come i muri del mondo (W3DBuilder): superficie mossa a chiazze, conci d'angolo,
## cornici, pietre sporgenti, buchi, finestre come quelle della cappella e un po' di rampicante
func _face(k: int, top: float) -> void:
	var parts := {}      # [sezione, foglie] -> costruttore: si disegnano solo le sezioni inquadrate
	var r := RandomNumberGenerator.new()
	r.seed = 4100 + k
	var part := func(y: float, leaf: bool) -> W3DBuilder:
		var key := Vector2i(int(floorf(y / SECTION)), 1 if leaf else 0)
		if not parts.has(key):
			var made := W3DBuilder.new()
			made.rn.seed = 4200 + k * 977 + key.x * 31 + key.y
			parts[key] = made
		return parts[key]
	var R := ClimbRules.R * V
	var low := GROUND * V
	var turn := Basis(Vector3.UP, k * PI * 0.5)
	var at := func(x: float, y: float, z: float) -> Vector3: return turn * Vector3(x, y, R + z)
	var block := func(x: float, y: float, z: float, size: Vector3, col: Color, j: float, roll := 0.0) -> void:
		var leaf := size.z < 0.1 and col.g > col.r * 1.05
		(part.call(y, leaf) as W3DBuilder).box(Transform3D(turn * Basis(Vector3.BACK, roll), turn * Vector3(x, y, R + z)), size, col, j, 32 if leaf else 0)
	var from := low
	while from < top:
		var tall := minf(SECTION, top - from)
		(part.call(from + tall * 0.5, false) as W3DBuilder).grid(at.call(-R, from, -0.04), turn * Vector3(R * 2.0, 0, 0), Vector3(0, tall, 0), 7, int(ceil(tall / 1.8)), STONE, 0.11, 0.05, 0.0, turn * Vector3.BACK)
		from += SECTION
	# i conci d'angolo, uno lungo e uno corto
	var y := low + 0.45
	var n := 0
	while y < top:
		for side: float in [-1.0, 1.0]:
			if r.randf() < 0.06:
				continue
			var long := (1.9 if (n + k) % 2 == 0 else 1.1) + r.randf_range(-0.15, 0.15)
			block.call(side * (R - long * 0.5 + 0.12), y, 0.1, Vector3(long, 0.82, 0.36), STONE * 1.17, 0.14, r.randf_range(-0.025, 0.025))
		y += 0.9
		n += 1
	# le cornici
	var ledge := low + 7.5
	while ledge < top:
		block.call(0.0, ledge, 0.12, Vector3(R * 2.0 + 0.5, 0.34, 0.4), STONE * 0.72, 0.1)
		ledge += 11.0
	# pietre sporgenti e buchi
	for i in int((top - low) * 1.5):
		var px := r.randf_range(-R + 2.1, R - 2.1)
		var py := r.randf_range(low + 0.5, top)
		if r.randf() < 0.14:
			block.call(px, py, 0.02, Vector3(r.randf_range(0.5, 1.1), r.randf_range(0.4, 0.75), 0.1), Color(0.035, 0.028, 0.04), 0.0)
		else:
			block.call(px, py, 0.07, Vector3(r.randf_range(0.7, 1.9), r.randf_range(0.5, 0.86), r.randf_range(0.14, 0.34)), STONE * r.randf_range(0.78, 1.22), 0.12, r.randf_range(-0.04, 0.04))
	for n2 in range(int(floorf(GROUND / 92.0)), int(top / V / 92.0)):
		_window(block, k, n2)
	_greenery(block, r, low, top)
	for key: Vector2i in parts:
		var mi := _place(parts[key], wall_mat)
		if key.y == 1:      # le foglie non fanno ombra: costerebbe molto e non si noterebbe
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## la vegetazione sul muro, tutta aderente alla pietra (sotto le passerelle e le figure): edera a rami che risale,
## cespi folti, tralci che pendono dalle cornici e muschio su cornici e conci
const LEAVES := [Color(0.1, 0.19, 0.1), Color(0.14, 0.23, 0.11), Color(0.19, 0.26, 0.11), Color(0.08, 0.15, 0.1), Color(0.22, 0.24, 0.1)]


func _leaf(block: Callable, r: RandomNumberGenerator, x: float, y: float, z: float, size: float) -> void:
	var R := ClimbRules.R * V
	var col: Color = LEAVES[r.randi() % LEAVES.size()]
	block.call(clampf(x, -R + 0.25, R - 0.25), y, z, Vector3(size, size * r.randf_range(0.7, 1.05), 0.09), col, 0.17, r.randf() * 3.1)


## un cespo: tante foglie attorno a un punto, piu' fitte e sporgenti nel mezzo
func _clump(block: Callable, r: RandomNumberGenerator, x: float, y: float, wide: float, count: int) -> void:
	for i in count:
		var a := r.randf() * TAU
		var d := pow(r.randf(), 0.75)
		_leaf(block, r, x + cos(a) * d * wide, y + sin(a) * d * wide * 0.72, 0.24 + (1.0 - d) * 0.2 + r.randf() * 0.06, r.randf_range(0.18, 0.4))


## un ramo che si arrampica, con le foglie lungo la strada e qualche diramazione
func _vine(block: Callable, r: RandomNumberGenerator, x: float, y: float, steps: int, lean: float, branches: int) -> void:
	var R := ClimbRules.R * V
	var stem := Color(0.13, 0.095, 0.065)
	for i in steps:
		var nx := clampf(x + lean + r.randf_range(-0.28, 0.28), -R + 0.5, R - 0.5)
		var ny := y + r.randf_range(0.26, 0.46)
		var d := Vector2(nx - x, ny - y)
		var thick := lerpf(0.2, 0.06, float(i) / steps)
		block.call((x + nx) * 0.5, (y + ny) * 0.5, 0.17, Vector3(thick, d.length() + 0.06, 0.12), stem, 0.1, atan2(-d.x, d.y))
		x = nx
		y = ny
		for leaf in r.randi_range(1, 4):
			_leaf(block, r, x + r.randf_range(-0.55, 0.55), y + r.randf_range(-0.3, 0.3), r.randf_range(0.25, 0.37), r.randf_range(0.17, 0.36))
		if r.randf() < 0.07:
			_clump(block, r, x, y, r.randf_range(0.6, 1.1), r.randi_range(14, 30))
		if branches > 0 and r.randf() < 0.13:
			branches -= 1
			_vine(block, r, x, y, maxi(5, int(steps * 0.34)), r.randf_range(0.18, 0.34) * (1.0 if r.randf() < 0.5 else -1.0), 0)


func _greenery(block: Callable, r: RandomNumberGenerator, low: float, top: float) -> void:
	var R := ClimbRules.R * V
	# alla base la torre e' avvolta
	for i in 26:
		_clump(block, r, r.randf_range(-R, R), low + r.randf_range(0.0, 4.2), r.randf_range(0.8, 1.9), r.randi_range(24, 52))
	# i rami che risalgono, da punti sempre diversi
	var y := low
	while y < top:
		var from := r.randf_range(-R + 1.0, R - 1.0)
		_vine(block, r, from, y + r.randf_range(-1.0, 2.5), r.randi_range(18, 38), r.randf_range(-0.12, 0.12), 3)
		y += r.randf_range(4.2, 7.0)
	# cespi sparsi, soprattutto agli spigoli
	for j in int((top - low) / 2.6):
		var edge := r.randf() < 0.55
		var cx := (R - r.randf_range(0.2, 1.8)) * (1.0 if r.randf() < 0.5 else -1.0) if edge else r.randf_range(-R + 1.0, R - 1.0)
		_clump(block, r, cx, r.randf_range(low, top), r.randf_range(0.45, 1.25), r.randi_range(10, 28))
	# sulle cornici il muschio e i tralci che pendono
	var ledge := low + 7.5
	while ledge < top:
		for m in 22:
			var mx := r.randf_range(-R + 0.2, R - 0.2)
			block.call(mx, ledge + 0.2 + r.randf_range(-0.04, 0.05), 0.2, Vector3(r.randf_range(0.3, 0.95), 0.13, 0.42), LEAVES[r.randi() % 3] * 0.95, 0.16)
		for h in r.randi_range(4, 7):
			var hx := r.randf_range(-R + 0.5, R - 0.5)
			var hy := ledge - 0.2
			for k in r.randi_range(4, 15):
				hy -= r.randf_range(0.2, 0.34)
				hx += r.randf_range(-0.11, 0.11)
				_leaf(block, r, hx, hy, 0.36, r.randf_range(0.13, 0.28))
		ledge += 11.0


## una finestra ad arco come quelle della cappella; una su tre e' accesa e fa luce sul muro
func _window(block: Callable, k: int, n: int) -> void:
	var y := (n * 92.0 + 33.0 + float(posmod(k * 37 + n * 17, 34))) * V
	var x := float(posmod(k * 53 + n * 29, 76) - 38) * V
	var lit := posmod(n + k, 3) == 0
	var dark := Color(0.03, 0.02, 0.035)
	var frame := STONE * 1.25
	block.call(x - 0.86, y, 0.2, Vector3(0.28, 2.2, 0.34), frame, 0.1)
	block.call(x + 0.86, y, 0.2, Vector3(0.28, 2.2, 0.34), frame, 0.1)
	block.call(x - 0.46, y + 1.46, 0.2, Vector3(1.05, 0.26, 0.34), frame, 0.1, 0.72)
	block.call(x + 0.46, y + 1.46, 0.2, Vector3(1.05, 0.26, 0.34), frame, 0.1, -0.72)
	block.call(x, y - 1.24, 0.34, Vector3(2.3, 0.3, 0.66), STONE * 1.1, 0.1)
	block.call(x, y, 0.1, Vector3(1.4, 2.2, 0.16), dark, 0.0)
	block.call(x, y + 1.12, 0.1, Vector3(0.96, 0.96, 0.15), dark, 0.0, PI * 0.25)
	if lit:
		block.call(x, y - 0.08, 0.2, Vector3(0.86, 1.6, 0.08), Color(0.95, 0.78, 0.46, 0.2), 0.0)
		windows.append((Basis(Vector3.UP, k * PI * 0.5) * Vector3(x, y, ClimbRules.R * V + 1.3)))
	for bx: float in [-0.26, 0.26]:
		block.call(x + bx, y, 0.27, Vector3(0.09, 2.0, 0.07), Color(0.07, 0.06, 0.08), 0.0)
	block.call(x, y + 0.2, 0.27, Vector3(1.3, 0.1, 0.07), Color(0.07, 0.06, 0.08), 0.0)


# ------------------------------------------------------------------ passerelle e scale
func _walkways() -> void:
	for i in rules.floors.size():
		var m := Mesher.new()
		var fl: Dictionary = rules.floors[i]
		var length := float(fl["b"]) - float(fl["a"])
		var n := int(ceilf(length / 5.4))
		var w := length / n
		var slope := atan(float(fl["rise"]) / length)
		for s in n:
			var u := float(fl["a"]) + w * (s + 0.5)
			if not rules.gap_at(i, u - w * 0.4).is_empty() or not rules.gap_at(i, u + w * 0.4).is_empty():
				continue      # qui c'e' una passerella che si muove: la disegna climb_tower.gd
			var corner := fposmod(u, ClimbRules.SIDE) > ClimbRules.FACE
			var id := float(i * 211 + s)
			var wood := tone(WOOD[int(hash3(id, 1) * WOOD.size()) % WOOD.size()], (1.16 if i == rules.top else 1.0) * (0.84 + hash3(id, 2) * 0.34))
			var depth := 9.6 + hash3(id, 3) * 3.6
			var tilt := slope + (hash3(id, 4) - 0.5) * 0.07
			var sag := (hash3(id, 5) - 0.5) * 0.9
			var y := rules.floor_y(i, u)
			var spot := on_tower(u, y, 5.6)
			var here: Vector3 = spot[0]
			var face := Basis(Vector3.UP, spot[1])
			var wide := 9.5 if corner else w - 0.45
			m.box(here + face * Vector3(0, -1.5 + sag, (depth - 11.2) * 0.4), face * Basis(Vector3.BACK, tilt), Vector3(wide, 2.8, depth), wood)
			m.box(here + face * Vector3(0, -3.8, 0), face * Basis(Vector3.BACK, slope), Vector3(9.5 if corner else w + 0.4, 1.9, 8.6), tone("#2e221a", 1.0))
			if s % 2 == 0:
				m.box(here + face * Vector3(0, -1.2 + sag, (depth - 11.2) * 0.4 + depth * 0.5 + 0.2), face, Vector3(0.9, 0.9, 0.4), tone("#17120f", 1.0))
			if hash3(id, 6) < 0.16:
				m.box(here + face * Vector3(hash3(id, 7) * 2.0 - 1.0, -0.05 + sag, hash3(id, 8) * 7.0 - 3.5), face * Basis(Vector3.UP, hash3(id, 9) * 3.0),
						Vector3(2.4 + hash3(id, 10) * 2.0, 0.45, 1.6 + hash3(id, 11) * 2.0), tone(MOSS[int(hash3(id, 12) * 4.0) % 4], 1.05))
			if s % 9 == 4:      # la mensola di rinforzo, di traverso
				m.box(here + face * Vector3(0, -7.6, -3.0), face, Vector3(1.9, 6.4, 3.6), tone("#33251c", 1.0))
				m.box(here + face * Vector3(0, -8.2, 0.6), face * Basis(Vector3.RIGHT, -0.75), Vector3(1.5, 1.5, 9.4), tone("#3c2b1f", 1.0))
			if hash3(id, 13) < 0.045 and not corner:      # un'asse spezzata che penzola
				m.box(here + face * Vector3(0, -7.4, 4.6), face * Basis(Vector3.BACK, 1.25 + (hash3(id, 14) - 0.5) * 0.5), Vector3(7.4, 1.4, 2.4), wood.darkened(0.2))
			if hash3(id, 15) < 0.05:      # un capo di corda
				for r in 6:
					m.box(here + face * Vector3(sin(id + r * 0.5) * r * 0.2, -4.6 - r * 1.7, 5.4), face, Vector3(0.7, 1.8, 0.7), tone("#564a2e" if r % 2 else "#483d26", 1.0))
		_add(m, null, wood_mat)


func _ladders() -> void:
	var m := Mesher.new()
	for n in rules.ladders.size():
		var l: Dictionary = rules.ladders[n]
		if str(l.get("gate", "")) in ["peso", "vento", "buio"]:
			continue      # montacarichi, vento e appigli: li disegna climb_puzzle_view.gd
		var a := rules.ladder_bottom(l)
		var b := rules.ladder_top(l)
		var length := b - a
		var spot := on_tower(l["u"], 0.0, 2.4)
		var here: Vector3 = spot[0]
		var face := Basis(Vector3.UP, spot[1])
		var parts: Array = [[a, a + length * 0.52], [b - length * 0.18, b - 4.0]] if bool(l["broken"]) else [[a, b + 2.5]]
		for part: Array in parts:
			var p: float = part[0]
			var q: float = part[1]
			for dx: float in [-3.6, 3.6]:
				m.box(here + face * Vector3(dx + (hash3(n, dx) - 0.5) * 0.6, (p + q) * 0.5, 0), face * Basis(Vector3.BACK, (hash3(n, dx, 2) - 0.5) * 0.05),
						Vector3(1.3, q - p + hash3(n, dx, 3) * 2.4, 1.2), tone(WOOD[3], 1.35 if dx > 0.0 else 1.2))
			var y := p + 2.4
			var r := 0
			while y < q - 0.5:
				if not (bool(l["broken"]) and hash3(n, r, 4) < 0.34):      # un piolo mancante
					m.box(here + face * Vector3((hash3(n, r, 5) - 0.5) * 0.9, y + (hash3(n, r, 6) - 0.5) * 0.8, 0), face * Basis(Vector3.BACK, (hash3(n, r, 7) - 0.5) * 0.22),
							Vector3(6.4 + hash3(n, r, 8), 0.9, 0.9), tone(WOOD[1], 1.45 + (hash3(n, r, 9) - 0.5) * 0.3))
				y += 3.5
				r += 1
		if bool(l["broken"]):
			for r2 in 3:
				m.box(here + face * Vector3(-2.0 + r2 * 2.0, a + length * 0.52 + 0.8 + hash3(n, r2, 10) * 2.0, 0), face * Basis(Vector3.BACK, (hash3(n, r2, 11) - 0.5) * 1.1), Vector3(0.8, 2.6, 0.9), tone(WOOD[0], 1.1))
	_add(m, null, wood_mat)


# ------------------------------------------------------------------ attorno: il cimitero e il bosco del mondo
func _surroundings() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1313
	var o := W3DBuilder.new()
	o.rn.seed = 1314
	var cols: Array = []
	var lamps: Array = []
	var rings := [0.0, 16.0, 30.0, 52.0, 84.0, 140.0]
	for i in rings.size() - 1:
		for k in 32:
			var a0 := TAU * k / 32.0
			var a1 := TAU * (k + 1) / 32.0
			var col := o.shade(Color(0.105, 0.125, 0.095) * (1.0 - i * 0.1), 0.12)
			o.quad(Vector3(cos(a0), 0, sin(a0)) * rings[i], Vector3(cos(a1), 0, sin(a1)) * rings[i],
					Vector3(cos(a1), 0, sin(a1)) * rings[i + 1], Vector3(cos(a0), 0, sin(a0)) * rings[i + 1], col)
	for g in 130:      # le lapidi, le stesse del cimitero del gioco
		var a2 := rng.randf() * TAU
		var d := rng.randf_range(13.5, 36.0)
		sk._grave_item(o, Vector2(cos(a2), sin(a2)) * d, rng, cols, lamps)
	for t in 70:      # gli alberi secchi del gioco
		var a3 := rng.randf() * TAU
		var d2 := rng.randf_range(46.0, 72.0)
		sk._dead_tree(o, Vector2(cos(a3), sin(a3)) * d2, rng, cols)
	for p in 260:      # il bosco in fondo
		var a4 := rng.randf() * TAU
		var d3 := rng.randf_range(56.0, 128.0)
		var base := Vector3(cos(a4) * d3, 0.0, sin(a4) * d3)
		var high := rng.randf_range(6.0, 13.0)
		var green := Color(0.075, 0.13, 0.1).lerp(Color(0.1, 0.15, 0.09), rng.randf())
		o.cyl(Transform3D(Basis.IDENTITY, base), 0.4, 0.3, high * 0.25, 5, Color(0.13, 0.1, 0.08), 0.1, false)
		for tier in 3:
			var wide := high * (0.27 - tier * 0.06)
			o.cyl(Transform3D(Basis(Vector3.UP, tier * 0.7), base + Vector3(0, high * (0.18 + tier * 0.24), 0)), wide, 0.0, high * 0.42, 6, green, 0.12, false)
	_place(o, wall_mat, Vector3(0, GROUND * V, 0))


func _dead_tree(m: Mesher, from: Vector3, way: Vector3, length: float, thick: float, depth: int, rng: RandomNumberGenerator) -> void:
	var to := from + way.normalized() * length * 0.55
	var d := to - from
	var side := d.normalized().cross(Vector3.RIGHT if absf(d.normalized().x) < 0.9 else Vector3.BACK).normalized()
	var basis := Basis(side, d.normalized(), side.cross(d.normalized()))
	m.box((from + to) * 0.5, basis, Vector3(thick, d.length(), thick), tone("#12121a", 1.0))
	if depth <= 0:
		return
	for i in 2:
		var start := from.lerp(to, rng.randf_range(0.6, 1.0))
		var bend := (way.normalized() + Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.0, 0.6), rng.randf_range(-1.0, 1.0))).normalized()
		_dead_tree(m, start, bend, length * 0.66, thick * 0.62, depth - 1, rng)


func _pine(m: Mesher, at: Vector3, height: float, rng: RandomNumberGenerator) -> void:
	var col := tone("#121c24" if rng.randf() < 0.5 else "#0f1820", rng.randf_range(0.85, 1.2))
	m.box(at + Vector3(0, height * 0.12, 0), Basis.IDENTITY, Vector3(3.0, height * 0.24, 3.0), col)
	var tiers := 4
	var width := height * rng.randf_range(0.19, 0.27)
	for i in tiers:
		var k := float(i) / tiers
		var y := height * (0.18 + 0.7 * k)
		var w := width * (1.0 - k * 0.72)
		var tip := at + Vector3(0, y + height * 0.3, 0)
		var corners: Array = []
		for c in 5:
			var a := TAU * c / 5.0 + i * 0.6
			corners.append(at + Vector3(cos(a) * w, y + rng.randf_range(-2.0, 2.0), sin(a) * w))
		for c2 in 5:
			m.tri(corners[c2], corners[(c2 + 1) % 5], tip, col)
