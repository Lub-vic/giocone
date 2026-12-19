extends RefCounted
## IL DEBITO (boss colossale delle Forge profonde), nato dal Campanaro gobbo del Campanile (climb_hunchback.gd, disegno
## approvato il 1 dic): stesse forme (gobba con le vertebre che bucano la stoffa, maschera di bronzo che si spacca sulle
## fauci, braccia d'osso e mani lunghissime, collana di campane) ma bruciato, con addosso tutto il futuro che Kilgore ha
## evocato e che ha preso fuoco: frigoriferi, lavatrici, televisori coi volti, gomme, portiere, scarichi, un cartello stop.
## E' legato da cavi che escono dalla lava. Non ha un duello suo: lo pilota forge_debito.gd con anima().
## Unita' del modello = quelle della vetta; `v` le porta in celle del mondo.

const SOFT := 0.65              # quanto le tinte si avvicinano a quella di base
const LOWPOLY := 0.5            # quante facce restano rispetto al disegno pieno
const BONE := 80.0              # lunghezza di ciascun osso del braccio
const HEAD := Vector3(10.0, 61.0, -50.0)
const SHOULDERS := [Vector3(-62.0, 90.0, -106.0), Vector3(54.0, 62.0, -102.0)]
const LAYER := 2                # il custode ha le sue luci di taglio, che non toccano il resto
const SHADER := "res://shaders/gobbo_forgia.gdshader"
const EMIT := {"ember": 1.7, "neon": 1.5, "static": 0.9, "pale": 0.22}
## tinta di base, ombra, chiaro, ruvidezza, metallo
const MATS := {
	"robe": ["#251b18", "#150f0d", "#3a2a24", 0.95, 0.0], "inner": ["#08060b", "#08060b", "#0b080f", 1.0, 0.0],
	"bone": ["#8a826c", "#625b4b", "#a69d84", 0.86, 0.0], "skin": ["#74605a", "#58463f", "#8a746c", 0.82, 0.0],
	"bronze": ["#76592a", "#2f5144", "#a3813b", 0.5, 0.25], "iron": ["#3d3d43", "#50301f", "#5d5d68", 0.55, 0.3],
	"claw": ["#120d0b", "#0b0807", "#201813", 0.6, 0.1], "rag": ["#2a1819", "#1c1011", "#3a2224", 1.0, 0.0],
	"dark": ["#050203", "#050203", "#050203", 1.0, 0.0],
	"mask": ["#65502a", "#2c5245", "#8f6e3a", 0.52, 0.25],
	"ember": ["#ff5a12", "#d23a08", "#ffa245", 0.4, 0.0], "neon": ["#ff40c0", "#c01890", "#ff80e0", 0.4, 0.0],
	"static": ["#c8d0d4", "#8a9296", "#e8eef0", 0.5, 0.0], "pale": ["#a9b8bd", "#86959a", "#c2d0d4", 0.8, 0.0],
	"white": ["#8d8574", "#5b5347", "#a69d8a", 0.7, 0.05], "tv": ["#3b3731", "#24211d", "#4d4841", 0.6, 0.0],
	"nera": ["#17171b", "#0a0a0c", "#30303a", 0.3, 0.5], "blue": ["#2a3d66", "#18233c", "#3f5a8c", 0.45, 0.1], "red": ["#5e1510", "#3a0b09", "#7e2419", 0.5, 0.3],
	"rubber": ["#0e0e10", "#070708", "#1a1a1e", 0.9, 0.0], "rust": ["#5e2f16", "#3b1b0c", "#7e4220", 0.9, 0.1],
	"chrome": ["#9aa6ae", "#3e464d", "#d6dee3", 0.18, 0.6],
	"dente": ["#e6dfc6", "#a39c84", "#f6f0dc", 0.5, 0.0],
	"lingua": ["#8a2c33", "#4e1318", "#b04650", 0.55, 0.0],
	"gola": ["#2a0a09", "#150404", "#3e1210", 0.8, 0.0], "cable": ["#0b0909", "#050404", "#181212", 0.5, 0.3],
}


var v := 1.0
var split := 0                  # mentre si costruisce mezza maschera: -1 sinistra, 1 destra
var mask_open := 0.0            # 0 chiusa, 1 spaccata in due (il volto scoperto del duello)
var tools := {}                 # materia -> SurfaceTool, per la parte in costruzione
var materials := {}
var body: Node3D
var head: Node3D
var inside: Node3D
var halves: Array = []
var mask_eyes: Array = []
var inner_eyes: Array = []
var throat: OmniLight3D
var arms: Array = []
var big_bell: Node3D
var weak_ring: Array = []
var sweep_k := 0.0
var smooth_dodge := Vector3.ZERO
var link_mesh: ArrayMesh
var solid_mats: Array = []      # corpo e braccia: non entrano mai nella torre
var head_mats: Array = []       # la testa e' solida solo mentre arriva: poi la maschera si posa sul tetto
var rig_root: Node3D
var smooth_lean := Vector3.ZERO
var smooth_head := Vector3(10.0, 61.0, -50.0)
var smooth_nod := Vector3.ZERO
var mano_su: Array = [0.0, 0.0]   # 0 la mano pende, 1 si gira verso il cielo con le dita in alto
var model_name := "gigowatt"     # il file dei pezzi modificati fuori dal gioco (modelli.gd)


static func hash3(x: float, y: float, z: float) -> float:
	var s := sin(x * 12.9898 + y * 78.233 + z * 37.719) * 43758.5453
	return s - floorf(s)


static func noise(x: float, y: float, z: float) -> float:
	var i := floorf(x)
	var j := floorf(y)
	var k := floorf(z)
	var a := smoothstep(0.0, 1.0, x - i)
	var b := smoothstep(0.0, 1.0, y - j)
	var c := smoothstep(0.0, 1.0, z - k)
	return lerpf(lerpf(lerpf(hash3(i, j, k), hash3(i + 1, j, k), a), lerpf(hash3(i, j + 1, k), hash3(i + 1, j + 1, k), a), b),
			lerpf(lerpf(hash3(i, j, k + 1), hash3(i + 1, j, k + 1), a), lerpf(hash3(i, j + 1, k + 1), hash3(i + 1, j + 1, k + 1), a), b), c)


# ------------------------------------------------------------------ materia: facce piatte, tinte per faccia
func _tri(kind: String, a: Vector3, b: Vector3, c: Vector3, sc: float) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 0.000001:
		return
	n = n.normalized()
	var mid := (a + b + c) / 3.0
	# la spaccatura della maschera e' a zig-zag: ogni meta' tiene le sue facce
	if split != 0 and (mid.x - (noise(mid.y * 0.19, 2.0, 7.0) - 0.5) * 11.0) * split < 0.0:
		return
	var spec: Array = MATS[kind]
	var q := noise(mid.x * sc, mid.y * sc, mid.z * sc)
	var col := Color.html(str(spec[1] if q < 0.35 else (spec[2] if q > 0.68 else spec[0]))).lerp(Color.html(str(spec[0])), SOFT)
	var k := 0.97 + 0.06 * hash3(mid.x, mid.y, mid.z)
	col = Color(col.r * k, col.g * k, col.b * k)
	if not tools.has(kind):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		tools[kind] = st
	var s: SurfaceTool = tools[kind]
	for point: Vector3 in [a, c, b]:      # in Godot il davanti e' in senso orario
		s.set_normal(n)
		s.set_color(col)
		s.add_vertex(point * v)


func _loft(kind: String, rows: Array, closed: bool, sc := 0.09) -> void:
	for i in rows.size() - 1:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		var n := a.size()
		for j in (n if closed else n - 1):
			var k := (j + 1) % n
			_tri(kind, a[j], b[j], b[k], sc)
			_tri(kind, a[j], b[k], a[k], sc)


## il materiale di una materia in un gruppo (creato alla prima richiesta); ritorna la sua chiave
func _material(kind: String, group: int) -> String:
	var key := "%s|%d" % [kind, group]
	if not materials.has(key):
		if kind == "dark":
			var d := StandardMaterial3D.new()
			d.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			d.vertex_color_use_as_albedo = true
			d.vertex_color_is_srgb = true
			d.cull_mode = BaseMaterial3D.CULL_DISABLED
			d.disable_fog = true
			materials[key] = d
		else:
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/gobbo_forgia.gdshader")
			m.set_shader_parameter("roughness_k", MATS[kind][3])
			m.set_shader_parameter("emit_k", float(EMIT.get(kind, 0.0)))
			m.set_shader_parameter("metallic_k", MATS[kind][4])
			m.set_shader_parameter("unit", v)
			m.set_shader_parameter("solid", 0.0 if group == 0 else 1.0)
			materials[key] = m
			if group == 1:
				solid_mats.append(m)
			elif group == 2:
				head_mats.append(m)
	return key


## chiude la parte in costruzione in un nodo. "group": 0 non tocca il tetto (mani, avambracci, ornamenti dei polsi),
## 1 corpo e braccia (solidi), 2 testa
func _flush(parent: Node3D, name_: String, group := 0) -> Node3D:
	var node := Node3D.new()
	node.name = name_
	parent.add_child(node)
	for kind: String in tools:
		var key := _material(kind, group)
		var mi := MeshInstance3D.new()
		mi.mesh = (tools[kind] as SurfaceTool).commit()
		mi.material_override = materials[key]
		mi.layers = 1 | LAYER
		mi.extra_cull_margin = 20.0      # i vertici spinti dietro l'orlo possono uscire dal riquadro della maglia
		mi.set_meta("kind", kind)
		mi.set_meta("group", group)
		mi.set_meta("mat", key)      # per la scena di Godot: il materiale vivo da rimettere (SceneBake)
		node.add_child(mi)
	tools.clear()
	return node


# ------------------------------------------------------------------ le forme
func _spline(pts: Array, t: float) -> Vector3:
	var n := pts.size() - 1
	var x := clampf(t, 0.0, 1.0) * n
	var i := mini(int(x), n - 1)
	var f := x - i
	var p1: Vector3 = pts[i]
	var p2: Vector3 = pts[i + 1]
	var p0: Vector3 = pts[i - 1] if i > 0 else p1 * 2.0 - p2
	var p3: Vector3 = pts[i + 2] if i + 2 <= n else p2 * 2.0 - p1
	return p1.cubic_interpolate(p2, p0, p3, f)


## tubo affusolato lungo una curva: arti, ossa, corna, brandelli
func tube(pts: Array, radii: Array, kind: String, sides := 8, jit := 0.16, fold := 0, sc := 0.09, steps := 0) -> void:
	var length := 0.0
	for i0 in pts.size() - 1:
		length += (pts[i0] as Vector3).distance_to(pts[i0 + 1])
	var n := steps if steps > 0 else maxi(4, int(round(length / 6.0 * LOWPOLY)))
	sides = maxi(3 if sides < 4 else 5, int(round(sides * LOWPOLY)))
	var rows: Array = []
	var normal := Vector3.ZERO
	var seed_x: float = (pts[0] as Vector3).x
	for i in n + 1:
		var t := float(i) / n
		var c := _spline(pts, t)
		var way := (_spline(pts, minf(1.0, t + 0.02)) - _spline(pts, maxf(0.0, t - 0.02))).normalized()
		if normal == Vector3.ZERO:
			normal = way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
		else:
			normal = (normal - way * normal.dot(way)).normalized()
		var side := way.cross(normal)
		var x := t * (radii.size() - 1)
		var a := int(x)
		var r := lerpf(radii[a], radii[mini(a + 1, radii.size() - 1)], x - a)
		var row: Array = []
		for j in sides:
			var an := TAU * j / sides
			var rr := r * (1.0 + (hash3(i, j, seed_x) - 0.5) * jit * 2.0)
			if fold > 0:
				rr += sin(an * fold + t * 6.0) * r * 0.13
			row.append(c + normal * cos(an) * rr + side * sin(an) * rr)
		rows.append(row)
	var first: Array = []
	var last: Array = []
	for j2 in sides:
		first.append(pts[0])
		last.append(pts[pts.size() - 1])
	rows.push_front(first)
	rows.append(last)
	_loft(kind, rows, true, sc)


## una sfera irregolare; "shape" puo' scolpirla (riceve il punto sulla sfera unitaria e da' il fattore del raggio)
func blob(c: Vector3, r: Vector3, kind: String, jit := 0.25, detail := 2, sc := -1.0, basis := Basis.IDENTITY, shape := Callable()) -> void:
	var lat := maxi(4, int(round((6 + detail * 4) * LOWPOLY)))
	var lon := maxi(6, int(round((8 + detail * 6) * LOWPOLY)))
	var rows: Array = []
	for i in lat + 1:
		var a := PI * i / lat - PI * 0.5
		var row: Array = []
		for j in lon:
			var b := TAU * (j + (0.5 if i % 2 else 0.0)) / lon
			var u := Vector3(cos(a) * sin(b), sin(a), cos(a) * cos(b))
			var k := 1.0 + (noise(u.x * 2.3 + c.x, u.y * 2.3, u.z * 2.3) - 0.5) * jit
			if shape.is_valid():
				k *= float(shape.call(u))
			var q := u * r * k
			if shape.is_valid() and u.y < -0.55:
				q *= 1.0 - (-0.55 - u.y) * 0.5
			row.append(c + basis * q)
		rows.append(row)
	_loft(kind, rows, true, sc if sc > 0.0 else 2.4 / maxf(r.x, maxf(r.y, r.z)))


## un lembo di stoffa che pende, con l'orlo strappato
func drape(top: Array, length: float, wide := 26, folds := 24.0, kind := "robe", out := 0.0) -> void:
	var rows: Array = []
	wide = maxi(8, int(round(wide * LOWPOLY)))
	for i in 7:
		var t := i / 6.0
		var row: Array = []
		for j in wide + 1:
			var u := float(j) / wide
			var a := _spline(top, u)
			var l := length * (0.62 + 0.6 * noise(j * 0.85, (top[0] as Vector3).x, 1.7)) * (0.78 if j % 3 == 0 else 1.0)
			row.append(Vector3(a.x + sin(u * 31.0) * 1.6 * t, a.y - l * t, a.z + sin(u * folds + t * 2.0) * (1.2 + t * 4.5) + out * t))
		rows.append(row)
	_loft(kind, rows, false, 0.07)


func torus(at: Vector3, basis: Basis, r: float, thick: float, kind: String, around := 10, round_ := 5) -> void:
	var rows: Array = []
	for i in around + 1:
		var a := TAU * i / around
		var way := Vector3(cos(a), sin(a), 0.0)
		var row: Array = []
		for j in round_:
			var b := TAU * j / round_
			row.append(at + basis * (way * (r + cos(b) * thick) + Vector3(0, 0, sin(b) * thick)))
		rows.append(row)
	_loft(kind, rows, true, 0.2)


## base con l'asse z lungo "d"
func _facing(d: Vector3) -> Basis:
	var z := d.normalized()
	var x := Vector3.UP.cross(z)
	if x.length() < 0.2:
		x = Vector3.RIGHT.cross(z)
	x = x.normalized()
	return Basis(x, z.cross(x), z)


func chain(a: Vector3, b: Vector3, sag: float, r := 5.0) -> void:
	var n := maxi(2, int(round(a.distance_to(b) / (r * 1.5))))
	for i in n + 1:
		var t := float(i) / n
		var at := a.lerp(b, t) + Vector3(0, -sin(t * PI) * sag, 0)
		var next := a.lerp(b, minf(1.0, t + 0.02)) + Vector3(0, -sin(minf(1.0, t + 0.02) * PI) * sag, 0)
		var prev := a.lerp(b, maxf(0.0, t - 0.02)) + Vector3(0, -sin(maxf(0.0, t - 0.02) * PI) * sag, 0)
		var d := (next - prev).normalized()
		var side := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		if i % 2:
			side = d.cross(side)
		torus(at, Basis(d, side, d.cross(side)), r, r * 0.32, "iron", 9, 5)


func bell(c: Vector3, s: float) -> void:
	var rows: Array = []
	for p: Vector2 in [Vector2(0, 19), Vector2(2.5, 18), Vector2(6, 12.5), Vector2(8.6, 6), Vector2(9.4, 0.5), Vector2(12.5, -6), Vector2(15, -8.4), Vector2(14.2, -10)]:
		var row: Array = []
		for j in 12:
			var a := TAU * j / 12.0
			row.append(c + Vector3(sin(a) * p.x, p.y, cos(a) * p.x) * s)
		rows.append(row)
	_loft("bronze", rows, true, 0.2 / s)
	var flat := Basis(Vector3.RIGHT, PI * 0.5)
	torus(c + Vector3(0, -6.4 * s, 0), flat, 13.0 * s, 0.7 * s, "iron", 12, 4)
	torus(c + Vector3(0, 7.0 * s, 0), flat, 9.0 * s, 0.7 * s, "iron", 12, 4)
	blob(c + Vector3(0, -9.0 * s, 0), Vector3(2.6, 3.4, 2.6) * s, "iron", 0.25, 0)


func shackle(at: Vector3, dir: Vector3, r: float) -> void:
	var b := _facing(dir)
	for k: float in [-0.34, 0.0, 0.34]:
		torus(at + b.z * k * r, b, r, r * (0.17 if k != 0.0 else 0.25), "iron", 14, 6)
	for i in 8:
		var a := TAU * i / 8.0
		blob(at + (b.x * cos(a) + b.y * sin(a)) * r * 1.25, Vector3.ONE * r * 0.13, "bronze", 0.2, 0)


## mano di pelle tesa e ossa: dita a tre falangi con nocche e artigli, appoggiata sul tetto
func hand(wrist: Vector3, palm: Vector3, side: float, k: float, ground := 0.0) -> void:
	tube([wrist, palm], [7.4 * k, 9.6 * k], "nera", 8, 0.04)
	tube([wrist + Vector3(0, 6.0 * k, -2.0), palm + Vector3(0, 5.0 * k, 8.0 * k)], [1.7 * k, 1.7 * k], "chrome", 6, 0.0)      # il pistone sul dorso
	blob(palm, Vector3(14, 8, 12) * k, "nera", 0.06, 2, 0.12)
	for row: Array in [[-11.0, -2.0, 0.0], [-4.0, 3.0, 4.0], [4.0, 4.0, 5.0], [11.0, 0.0, 2.0]]:
		var dx: float = row[0]
		var dz: float = row[1]
		var a := palm + Vector3(dx * 0.6 * k, 1.0, 5.0 * k)
		var b := palm + Vector3(dx * 1.25 * k, (8.0 + float(row[2]) * 0.4) * k, (16.0 + dz) * k)
		var c := Vector3(palm.x + dx * 1.55 * k, palm.y - 1.0, palm.z + (27.0 + dz) * k)
		var d := Vector3(palm.x + dx * 1.62 * k, ground + 2.2, palm.z + (33.0 + dz) * k)
		tube([a, b], [4.2 * k, 3.0 * k], "nera", 6)
		blob(b, Vector3(4.4, 4.2, 4.4) * k, "iron", 0.05, 1)
		tube([b, c], [3.2 * k, 2.4 * k], "nera", 6)
		blob(c, Vector3(3.5, 3.3, 3.5) * k, "iron", 0.05, 1)
		tube([c, d], [2.5 * k, 1.9 * k], "nera", 6)
		tube([d, Vector3(d.x + dx * 0.1, ground + 1.8, d.z + 5.0 * k), Vector3(d.x + dx * 0.16, ground + 0.4, d.z + 10.0 * k)], [1.7 * k, 0.9 * k, 0.1], "chrome", 5, 0.0)
	var s := -side
	var knuckle := palm + Vector3(s * 19.0 * k, 5.0 * k, 7.0 * k)
	var tip := Vector3(palm.x + s * 23.0 * k, ground + 2.5, palm.z + 17.0 * k)
	tube([palm + Vector3(s * 8.0 * k, 0, -2), knuckle, tip], [5.0 * k, 3.5 * k, 2.4 * k], "nera", 6)
	blob(knuckle, Vector3(4.6, 4.4, 4.6) * k, "iron", 0.05, 1)
	tube([tip, Vector3(tip.x, ground + 0.4, tip.z + 9.0 * k)], [1.9 * k, 0.1], "chrome", 5, 0.0)


static func _bump(u: Vector3, at: Vector3, rad: float) -> float:
	return maxf(0.0, 1.0 - u.distance_to(at) / rad)


## cappuccio a guscio aperto davanti, con la punta che ricade all'indietro (nell'origine)
func hood(r: float, peak := 0.0) -> void:
	var rows: Array = []
	for i in 12:
		var t := i / 11.0
		var row: Array = []
		for j in 25:
			var a := -0.52 + j / 24.0 * (PI + 1.04)
			var w := r * (1.02 + 0.2 * sin(t * 2.4)) * (1.0 - t * t * 0.9)
			var h := r * (1.3 + 0.14 * sin(t * 3.0)) * (1.0 - t * t * 0.85)
			var z := r * (0.55 - t * 1.75) + r * peak * maxf(0.0, sin(a)) * maxf(0.0, 1.0 - t * 2.5)
			var y := sin(a) * h + r * 0.06 + t * t * r * 0.55 - t * t * t * r * 0.3
			var fold := 1.0 + (noise(j * 0.4, i * 0.4, r) - 0.5) * 0.2 + sin(j * 1.9 + i * 0.55) * 0.025
			row.append(Vector3(cos(a) * w * fold, y * fold, z + ((noise(j * 0.8, 3, 1) - 0.5) * r * 0.18 if i == 0 else 0.0)))
		rows.append(row)
	_loft("robe", rows, false, 3.0 / r)


# ------------------------------------------------------------------ il gobbo
func build(parent: Node3D, scale_v: float) -> Node3D:
	v = scale_v
	var root := Node3D.new()
	root.name = "Gobbo"
	parent.add_child(root)
	rig_root = root
	_body(root)
	_head(root)
	arms.clear()
	for i in 2:
		_arm(root, i)
	_lights(root)
	_extras(root)
	return root


static func p(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)


func _body(root: Node3D) -> void:
	# la gobba, alta dietro la testa, con le vertebre che bucano la stoffa
	blob(p(-12, 64, -128), p(66, 49, 34), "robe", 0.34, 3, 0.05, Basis(Vector3.BACK, 0.17))
	blob(p(-34, 90, -132), p(40, 30, 27), "robe", 0.4, 3, 0.07)
	blob(p(2, 24, -116), p(40, 52, 26), "robe", 0.3, 3, 0.05)
	tube([p(0, 40, -118), p(3, -10, -110), p(6, -80, -108)], [34, 30, 40], "robe", 30, 0.1, 11, 0.05)
	var spikes := [p(-46, 113, -128), p(-31, 118, -122), p(-15, 117, -114), p(0, 108, -106), p(10, 97, -96)]
	for i in spikes.size():
		var s: Vector3 = spikes[i]
		tube([s, s + p(-6, 11.0 - i * 1.2, -5), s + p(-15, 15.0 - i * 2.0, -12)], [5.4 - i * 0.5, 3.0, 0.2], "bone", 6, 0.1)
	drape([p(-92, 82, -110), p(-50, 102, -96), p(-8, 94, -98), p(30, 68, -96), p(62, 62, -104)], 68.0, 46, 30.0, "robe", 7.0)
	drape([p(-34, 32, -86), p(0, 26, -82), p(34, 34, -90)], 48.0, 16, 11.0, "rag", 6.0)
	# spalle: la sinistra molto piu' alta
	blob(p(-62, 90, -108), p(27, 20, 23), "robe", 0.45, 2, 0.1)
	blob(p(54, 62, -102), p(23, 17, 21), "robe", 0.45, 2, 0.1)
	# collo teso in avanti
	tube([p(-10, 74, -114), p(2, 74, -88), p(9, 64, -58)], [22, 17, 15], "robe", 18, 0.16, 9)
	body = _flush(root, "corpo", 1)


## occhi: una brace piccola, in fondo al buio
func _eyes(face: Node3D, spots: Array, radius: float, squash: float, col: Color, light: float) -> Array:
	var made: Array = []
	for spot: Vector3 in spots:
		var eye := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = radius * v
		ball.height = radius * 2.0 * v
		ball.radial_segments = 6
		ball.rings = 3
		eye.mesh = ball
		var glow := _glow(col, 6.5)
		eye.material_override = glow
		eye.position = spot * v
		eye.scale = Vector3(1.0, squash, 0.6)
		face.add_child(eye)
		made.append(eye)
		var ember := OmniLight3D.new()
		ember.light_color = col
		ember.light_energy = light
		ember.omni_range = 11.0 * v
		ember.light_cull_mask = LAYER
		ember.position = (spot + Vector3(0, 0, 3.0)) * v
		face.add_child(ember)
	return made


## fauci: denti lunghi e irregolari, gli angoli che scendono (niente sorriso)
func _fangs(y: float, z: float, wide: float, long_: float, up: float, seed_: int) -> void:
	for i in range(-4, 5):
		var t := i / 4.0
		var start := Vector3(t * wide, y - (absf(t) * 3.2 if up < 0.0 else -absf(t) * 1.5), z - absf(t) * 5.5)
		var l := long_ * (0.45 + 0.55 * hash3(i, seed_, 2.0)) * (1.55 if absi(i) == 2 else 1.0)
		tube([start, start + Vector3(start.x * 0.04, up * l, 1.0)], [1.2, 0.12], "bone", 5, 0.0, 0, 0.3, 3)


## nell'ombra del cappuccio: solo gli occhi e, sotto, le fauci d'osso che escono dal buio
func _face_shadow(r: float) -> void:
	blob(Vector3(0, 0, -r * 0.18), Vector3(0.72, 1.04, 0.52) * r, "dark", 0.1, 2)
	for s: float in [-1.0, 1.0]:
		tube([Vector3(s * r * 0.62, -r * 0.3, r * 0.08), Vector3(s * r * 0.4, -r * 0.62, r * 0.4), Vector3(s * r * 0.12, -r * 0.54, r * 0.56)], [r * 0.03, r * 0.09, r * 0.05], "bone", 6, 0.12, 0, 0.1)
		tube([Vector3(s * r * 0.6, -r * 0.46, r * 0.04), Vector3(s * r * 0.38, -r * 1.14, r * 0.32), Vector3(0, -r * 1.32, r * 0.52)], [r * 0.07, r * 0.1, r * 0.12], "bone", 6, 0.14, 0, 0.1)
	_fangs(-r * 0.6, r * 0.55, r * 0.37, r * 0.23, -1.0, 5)
	_fangs(-r * 1.28, r * 0.52, r * 0.3, r * 0.22, 1.0, 11)


func _mask_shape(u: Vector3) -> float:
	var k := 1.0
	if u.z > 0.0:
		k += maxf(0.0, 1.0 - absf(u.x) / 0.13) * 0.1
		for s: float in [-1.0, 1.0]:
			k -= _bump(u, Vector3(s * 0.4, -0.02, 0.9), 0.3) * 0.2
			k -= _bump(u, Vector3(s * 0.5, -0.6, 0.62), 0.42) * 0.2
	return k


## la maschera fusa nel bronzo di una campana: nessuna bocca, due feritoie, fenditure sul mento
func _face_mask(r: float) -> void:
	blob(Vector3.ZERO, Vector3(0.68, 1.16, 0.62) * r, "mask", 0.05, 3, 0.075, Basis.IDENTITY, _mask_shape)
	for s2: float in [-1.0, 1.0]:
		if split != 0 and s2 * split < 0.0:
			continue
		tube([Vector3(s2 * r * 0.47, r * 0.1, r * 0.45), Vector3(s2 * r * 0.27, 0.0, r * 0.59), Vector3(s2 * r * 0.1, -r * 0.03, r * 0.66)], [r * 0.02, r * 0.075, r * 0.02], "dark", 5, 0.0)
		# l'orlo in rilievo e i chiodi che la tengono al cranio
		tube([Vector3(s2 * r * 0.5, r * 0.2, r * 0.47), Vector3(s2 * r * 0.28, r * 0.13, r * 0.65), Vector3(s2 * r * 0.07, r * 0.07, r * 0.71)], [r * 0.02, r * 0.045, r * 0.025], "mask", 5, 0.05, 0, 0.1)
		for q in 4:
			blob(Vector3(s2 * r * (0.56 - q * 0.05), r * (0.55 - q * 0.42), r * (0.36 - q * 0.015)), Vector3.ONE * r * 0.045, "iron", 0.1, 0)
	for slit in range(-2, 3):
		if split != 0 and slit * split <= 0:
			continue
		tube([Vector3(slit * r * 0.085, -r * 0.52, r * 0.62), Vector3(slit * r * 0.07, -r * 0.84, r * 0.47)], [r * 0.022, r * 0.012], "dark", 4, 0.0)


## la forma del cranio: orbite scavate, arcata, zigomi alti, guance incavate, tempie, cavita' del naso
func _skull_shape(u: Vector3) -> float:
	var k := 1.0
	if u.z > 0.0:
		for s: float in [-1.0, 1.0]:
			k -= _bump(u, Vector3(s * 0.52, 0.1, 0.84), 0.32) * 0.75
			k += _bump(u, Vector3(s * 0.5, 0.34, 0.8), 0.28) * 0.12
			k += _bump(u, Vector3(s * 0.76, -0.2, 0.62), 0.28) * 0.2
			k -= _bump(u, Vector3(s * 0.48, -0.46, 0.74), 0.3) * 0.36
			k -= _bump(u, Vector3(s * 0.95, 0.28, 0.12), 0.4) * 0.1
		k -= _bump(u, Vector3(0.0, -0.2, 0.97), 0.17) * 0.5
		k += _bump(u, Vector3(0.0, 0.62, 0.78), 0.34) * 0.05
	return k


## raggio della calotta del M.A.R.K.: lunga, con il retro che sporge e il volto che si stringe verso il basso
func _cr_k(u: Vector3) -> float:
	var k := 1.0 - 0.3 * clampf(-u.y * 1.25, 0.0, 1.0) + 0.07 * maxf(0.0, -u.z)
	if u.y < -0.55:
		k *= 1.0 - (-0.55 - u.y) * 0.5
	return k


## punto sulla calotta ad azimut/elevazione dati (out > 1 appena fuori dalla superficie)
func _cr_pt(cc: Vector3, rr: Vector3, az: float, el: float, out := 1.0) -> Vector3:
	var u := Vector3(cos(el) * sin(az), sin(el), cos(el) * cos(az))
	return cc + u * rr * _cr_k(u) * out


## la testa e' quella del M.A.R.K. 13 di Hardware: una calotta liscia e nera a pannelli, arcata e ponte in rilievo, due occhi rossi spaiati
## in orbite buie, niente bocca vera, due tubi neri ad anello, il collo a meccanismo scoperto. La mandibola si abbassa e scopre il cuore.
func _head(root: Node3D) -> void:
	head = Node3D.new()
	head.name = "testa"
	root.add_child(head)
	var turn := Basis.from_euler(Vector3(0.1, -0.1, -0.06), EULER_ORDER_XYZ)
	var face := Node3D.new()
	face.name = "volto"
	head.add_child(face)
	face.basis = turn
	var r := 38.0
	var cc := Vector3(0, 0.16 * r, -0.18 * r)
	var rr := Vector3(0.5, 0.74, 0.9) * r
	# il collo scoperto: colonna di anelli, aste cromate con le fascette, fili che pendono (dietro al cuore)
	for i in 5:
		blob(Vector3(0, -r * (0.7 + i * 0.2), -r * (0.12 + i * 0.05)), Vector3(0.12, 0.07, 0.12) * r, "iron", 0.08, 1, 0.1)
	for px: float in [-0.15, -0.05, 0.06, 0.16]:
		tube([Vector3(px * r, -r * 0.62, -r * 0.09), Vector3(px * r, -r * 1.3, -r * 0.14)], [r * 0.032, r * 0.032], "chrome", 6, 0.0)
	for py: float in [-0.85, -1.08]:
		ottagono(Vector3(0, r * py, -r * 0.11), r * 0.22, r * 0.04, "iron", Vector3(PI * 0.5, 0.0, 0.0))
	for k in 7:
		var wx := (k - 3) * 0.05 * r
		tube([Vector3(wx, -r * 0.7, -r * 0.02), Vector3(wx * 1.8, -r * 1.05, r * (0.0 + 0.04 * (k % 3))), Vector3(wx * 2.4, -r * 1.5, r * 0.08)], [r * 0.012, r * 0.012, r * 0.01], "cable", 4, 0.0)
	inside = _flush(face, "dentro", 2)
	inside.position = Vector3.ZERO
	inner_eyes = []
	throat = _lamp(inside, Vector3(0, -22.0, 17.0), Color(1.0, 0.42, 0.08), 0.0, 34.0)
	_lamp(inside, Vector3(0, -18.0, 15.0), Color(1.0, 0.4, 0.1), 1.3, 40.0)
	_lamp(face, Vector3(-30, 26, 54), Color(0.9, 0.93, 1.0), 1.6, 82.0)
	_lamp(face, Vector3(0, 70, 50), Color(1.0, 0.78, 0.6), 1.8, 110.0)
	_lamp(face, Vector3(34, -8, 46), Color(1.0, 0.45, 0.3), 1.0, 82.0)
	# la calotta nera e liscia e le guance angolose
	blob(cc, rr, "nera", 0.0, 16, 0.1, Basis.IDENTITY, _cr_k)
	# i pannelli: cuciture in rilievo (grigio ferro) dalla sommita' alle tempie
	for az: float in [-1.25, -0.6, 0.6, 1.25]:
		var sp: Array = []
		for st in 8:
			sp.append(_cr_pt(cc, rr, az, lerpf(1.4, -0.1, float(st) / 7.0), 1.012))
		tube(sp, [r * 0.016, r * 0.016, r * 0.016, r * 0.016, r * 0.016, r * 0.016, r * 0.016, r * 0.016], "iron", 5, 0.0, 0, 0.1, 12)
	# l'arcata sopra le orbite e il ponte del naso, in rilievo
	var brow: Array = []
	for st2 in 9:
		brow.append(_cr_pt(cc, rr, lerpf(-1.15, 1.15, float(st2) / 8.0), 0.42, 1.025))
	tube(brow, [r * 0.045, r * 0.05, r * 0.05, r * 0.05, r * 0.05, r * 0.05, r * 0.05, r * 0.05, r * 0.045], "nera", 7, 0.0, 0, 0.1, 14)
	var bridge: Array = []
	for st3 in 5:
		bridge.append(_cr_pt(cc, rr, 0.0, lerpf(0.4, -0.32, float(st3) / 4.0), 1.03))
	tube(bridge, [r * 0.035, r * 0.04, r * 0.04, r * 0.04, r * 0.03], "nera", 6, 0.0, 0, 0.1, 8)
	# le orbite: due macchie buie, spaiate come gli occhi
	var ang_occhi: Array = [Vector2(-0.42, 0.2), Vector2(0.5, 0.05)]
	var occhi: Array = []
	for ao: Vector2 in ang_occhi:
		blob(_cr_pt(cc, rr, ao.x, ao.y, 0.985), Vector3(0.13, 0.1, 0.05) * r, "dark", 0.0, 2, 0.1, Basis(Vector3.UP, ao.x))
		occhi.append(_cr_pt(cc, rr, ao.x, ao.y, 0.995))
	# le puntine sul lato destro della calotta
	for pn in 3:
		var pa := _cr_pt(cc, rr, 1.28, 0.3 + pn * 0.12, 1.0)
		tube([pa, pa + Vector3(r * 0.12, r * 0.01, r * 0.03)], [r * 0.008, r * 0.004], "iron", 4, 0.0, 0, 0.1, 2)
	# i due tubi neri: un anello largo dalla guancia sinistra, uno lungo che pende da sotto la destra
	tube([Vector3(-0.3 * r, -0.12 * r, 0.5 * r), Vector3(-0.75 * r, -0.05 * r, 0.52 * r), Vector3(-0.9 * r, -0.45 * r, 0.42 * r), Vector3(-0.55 * r, -0.72 * r, 0.3 * r), Vector3(-0.3 * r, -0.55 * r, 0.38 * r)], [r * 0.065, r * 0.065, r * 0.065, r * 0.065, r * 0.065], "cable", 8, 0.02, 0, 0.1, 18)
	tube([Vector3(0.28 * r, -0.45 * r, 0.45 * r), Vector3(0.58 * r, -0.72 * r, 0.5 * r), Vector3(0.78 * r, -1.2 * r, 0.45 * r), Vector3(0.56 * r, -1.55 * r, 0.36 * r), Vector3(0.4 * r, -1.15 * r, 0.42 * r)], [r * 0.06, r * 0.06, r * 0.06, r * 0.06, r * 0.06], "cable", 8, 0.02, 0, 0.1, 18)
	var cranio := _flush(face, "scocca", 2)
	mask_eyes.clear()
	mask_eyes.append_array(_eyes(cranio, [occhi[0]], 4.4, 1.0, Color(1.0, 0.02, 0.01), 2.2))
	mask_eyes.append_array(_eyes(cranio, [occhi[1]], 5.0, 1.0, Color(1.0, 0.02, 0.01), 2.2))
	# la mandibola: il volto inferiore stretto, con la piastra a fessure; si abbassa come una mascella sul cuore
	blob(Vector3(0, -0.5 * r, 0.34 * r), Vector3(0.2, 0.17, 0.24) * r, "nera", 0.0, 6, 0.1)
	# i dentini: una fila di denti umani, piccoli e regolari, con gli angoli che scendono (niente sorriso): sbagliati su una faccia di macchina
	box(Vector3(0, -0.5 * r, 0.575 * r), Vector3(0.34, 0.03, 0.03) * r, "dark")
	for ti in range(-5, 6):
		var tq := float(ti) / 5.0
		box(Vector3(ti * 0.03 * r, -0.5 * r - 0.026 * r * absf(tq) - 0.02 * r, 0.585 * r), Vector3(0.022, 0.055, 0.022) * r, "dente")
	var mand := _flush(face, "calandra", 2)
	halves.clear()
	halves.append(mand)
	head.scale = Vector3.ONE * 1.3
	head.position = HEAD * v
	set_mask(0.0)


## 0 chiusa, 1 la mandibola cala e scopre il cuore
func set_mask(open: float) -> void:
	mask_open = open
	inside.visible = true
	throat.light_energy = 2.4 * open
	if cuore != null:
		cuore.visible = open > 0.05
	for jaw: Node3D in halves:
		var hinge := Vector3(0.0, -0.42 * 38.0, 0.0) * v
		var bs := Basis(Vector3.RIGHT, 1.45 * open)
		jaw.transform = Transform3D(bs, hinge - bs * hinge)


## il braccio superiore e l'avambraccio sono costruiti lungo +x, lunghi BONE: si orientano, non si allungano mai
func _arm(root: Node3D, i: int) -> void:
	var way := -1.0 if i == 0 else 1.0
	var thick := 1.0 if i == 0 else 0.9
	var made := {}
	tube([p(0, 0, 0), p(BONE * 0.5, 5, 0), p(BONE, 0, 0)], [19.0 * thick, 13.0 * thick, 12.0 * thick], "robe", 14, 0.16, 7)
	blob(p(BONE, 0, 0), Vector3.ONE * 12.5 * thick, "robe", 0.5)
	drape([p(30, -4, 6), p(56, -6, 0), p(BONE + 2.0, -2, -6)], 32.0, 14, 12.0)
	_arm_junk(i)
	made["upper"] = _flush(root, "omero_%d" % i, 1)
	tube([p(0, 0, 3), p(BONE * 0.5, 3, 4), p(BONE, 0, 2)], [10.0 * thick, 7.2 * thick, 7.4 * thick], "nera", 10, 0.03)
	for pz: float in [-9.0, 14.0]:
		tube([p(4, 4, pz), p(BONE * 0.5, 7, pz), p(BONE - 4.0, 4, pz)], [3.0, 1.8, 1.8], "chrome", 6, 0.0)
		tube([p(4, 4, pz), p(BONE * 0.35, 6, pz)], [3.6, 3.6], "iron", 7, 0.0)
	for fx: float in [14.0, 38.0, 62.0]:
		torus(p(fx, 2, 3), Basis(Vector3.UP, PI * 0.5), 9.5 * thick, 1.6, "chrome", 10, 4)
	tube([p(2, -2, -5), p(BONE * 0.5, -2, -6), p(BONE - 1.0, 0, -4)], [4.2, 3.2, 3.4], "iron", 6)
	_fore_junk(i)
	made["fore"] = _flush(root, "avambraccio_%d" % i)
	shackle(Vector3.ZERO, Vector3.RIGHT, 10.0 * thick)
	made["cuff"] = _flush(root, "manetta_%d" % i)
	# la mano e' costruita attorno al polso: il tetto sta 18 piu' in basso
	hand(Vector3.ZERO, Vector3(-way * 4.0 if i == 0 else -10.0, -9.0, 11.0), way, 1.08 if i == 0 else 0.96, -18.0)
	made["hand"] = _flush(root, "mano_%d" % i)
	arms.append(made)


func _lamp(parent: Node3D, at: Vector3, col: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach * v
	l.omni_attenuation = 0.9
	l.light_cull_mask = LAYER
	l.position = at * v
	parent.add_child(l)
	return l


## luci solo sue: il taglio freddo che stacca la sagoma e un riflesso caldo dai bracieri
func _lights(root: Node3D) -> void:
	for row: Array in [[p(150, 150, -170), Color(0.5, 0.62, 1.0), 7.0, 330.0], [p(-170, 90, -150), Color(0.62, 0.42, 1.0), 5.0, 320.0],
			[p(40, 170, 40), Color(0.76, 0.82, 1.0), 2.6, 330.0], [p(-100, 30, 30), Color(1.0, 0.58, 0.24), 2.3, 240.0], [p(100, 30, 30), Color(1.0, 0.58, 0.24), 2.3, 240.0]]:
		_lamp(root, row[0], row[1], row[2], row[3]).omni_attenuation = 0.8


# ------------------------------------------------------------------ tutto il futuro che gli e' cresciuto addosso
var cuore: MeshInstance3D       # il cuore ardente nella gola: si vede solo a maschera aperta
var cavi_dyn: Array = []        # cavi dalla lava ai polsi, alla testa e alla gobba: {ancora, nodo, off, seg, sag, fase}
var cavo_mesh: CylinderMesh
var cavo_mat: ShaderMaterial


func _glow(col: Color, k := 2.6) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SHADER) as Shader
	m.set_shader_parameter("tinta", Vector3(col.r, col.g, col.b))
	m.set_shader_parameter("emit_k", k)
	return m


func box(c: Vector3, s: Vector3, kind: String, rot := Vector3.ZERO) -> void:
	var bs := Basis.from_euler(rot)
	var h := s * 0.5
	var q: Array = []
	for i in 8:
		q.append(c + bs * Vector3(h.x * (1.0 if (i & 1) != 0 else -1.0), h.y * (1.0 if (i & 2) != 0 else -1.0), h.z * (1.0 if (i & 4) != 0 else -1.0)))
	for f: Array in [[0, 2, 6, 4], [1, 3, 7, 5], [0, 1, 5, 4], [2, 3, 7, 6], [0, 1, 3, 2], [4, 5, 7, 6]]:
		_tri(kind, q[f[0]], q[f[1]], q[f[2]], 0.12)
		_tri(kind, q[f[0]], q[f[2]], q[f[3]], 0.12)


func ottagono(c: Vector3, r: float, spess: float, kind: String, rot := Vector3.ZERO) -> void:
	var bs := Basis.from_euler(rot)
	var fr: Array = []
	var bk: Array = []
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var d := Vector3(cos(a) * r, sin(a) * r, 0.0)
		fr.append(c + bs * (d + Vector3(0, 0, spess * 0.5)))
		bk.append(c + bs * (d - Vector3(0, 0, spess * 0.5)))
	_loft(kind, [bk, fr], true, 0.1)
	for i in 8:
		var j := (i + 1) % 8
		_tri(kind, c + bs * Vector3(0, 0, spess * 0.5), fr[i], fr[j], 0.1)
		_tri(kind, c - bs * Vector3(0, 0, spess * 0.5), bk[j], bk[i], 0.1)


func frigo(c: Vector3, s: Vector3, rot: Vector3) -> void:
	var bs := Basis.from_euler(rot)
	box(c, s, "white", rot)
	box(c + bs * Vector3(0, s.y * 0.2, s.z * 0.5 + 0.8), Vector3(s.x - 4.0, s.y * 0.52, 1.6), "white", rot)
	box(c + bs * Vector3(0, -s.y * 0.27, s.z * 0.5 + 0.8), Vector3(s.x - 4.0, s.y * 0.4, 1.6), "white", rot)
	box(c + bs * Vector3(0, -s.y * 0.0, s.z * 0.5 + 1.8), Vector3(s.x - 6.0, 1.4, 0.8), "ember", rot)      # la fessura fra gli sportelli: brace
	box(c + bs * Vector3(s.x * 0.36, s.y * 0.12, s.z * 0.5 + 3.0), Vector3(2.2, s.y * 0.3, 2.0), "iron", rot)
	for k in 3:      # bruciature e colature di ruggine
		box(c + bs * Vector3((hash3(k, s.x, 1.0) - 0.5) * s.x * 0.7, (hash3(k, s.y, 2.0) - 0.5) * s.y * 0.7, s.z * 0.5 + 1.8), Vector3(8.0 + k * 3.0, 12.0 + k * 5.0, 0.4), "dark", rot)
		box(c + bs * Vector3((hash3(k, s.z, 3.0) - 0.5) * s.x * 0.7, -s.y * 0.2, s.z * 0.5 + 1.8), Vector3(1.6, 24.0, 0.4), "rust", rot)


func tv(c: Vector3, s: Vector3, rot: Vector3, volto := true) -> void:
	var bs := Basis.from_euler(rot)
	box(c, s, "tv", rot)
	box(c + bs * Vector3(0, 0, s.z * 0.5 + 0.6), Vector3(s.x * 0.82, s.y * 0.78, 1.2), "static", rot)
	if volto:
		volto_pallido(c + bs * Vector3(0, 0, s.z * 0.5 + 1.8), s.x / 44.0, rot)
	box(c + bs * Vector3(s.x * 0.5 + 1.0, -s.y * 0.3, 0), Vector3(2.0, 5.0, 5.0), "iron", rot)


## un volto pallido schiacciato sulla superficie, la bocca spalancata, le dita sul bordo
func volto_pallido(c: Vector3, k: float, rot := Vector3.ZERO) -> void:
	var bs := Basis.from_euler(rot)
	blob(c, Vector3(12, 15, 3) * k, "pale", 0.12, 1, 0.1, bs)
	for s: float in [-1.0, 1.0]:
		blob(c + bs * Vector3(s * 4.6 * k, 4.0 * k, 2.4 * k), Vector3(2.4, 3.4, 1.2) * k, "dark", 0.1, 0, 0.3, bs)
		for q in 4:
			tube([c + bs * Vector3(s * 10.0 * k, (-4.0 + q * 3.5) * k, 1.0 * k), c + bs * Vector3(s * (15.0 + q) * k, (2.0 + q * 4.5) * k, 2.2 * k)], [1.4 * k, 0.9 * k], "pale", 5, 0.1)
	blob(c + bs * Vector3(0, -6.6 * k, 2.6 * k), Vector3(3.6, 5.6, 1.2) * k, "dark", 0.1, 0, 0.3, bs)


## sul braccio (coordinate locali: l'osso va da 0 a BONE lungo +x): la portiera dell'auto, una TV, lo scarico, una gomma, i cavi
func _arm_junk(i: int) -> void:
	var s := -1.0 if i == 0 else 1.0
	box(p(40, 12, 14 * s), p(52, 2.5, 28), "blue", Vector3(0.12, 0.0, 0.12 * s))
	box(p(46, 15, 14 * s), p(34, 0.8, 6), "dark", Vector3(0.12, 0.0, 0.12 * s))      # il finestrino
	tv(p(62, 4, -14 * s), p(20, 16, 14), Vector3(0.0, -0.5 * s, 0.3), i == 1)
	tube([p(6, -16, -8), p(40, -19, -10), p(74, -14, -5)], [4.4, 3.8, 3.4], "iron", 7, 0.12)
	blob(p(75, -14, -5), p(4.8, 4.8, 4.8), "ember", 0.1, 0)
	tube([p(4, 8, 10), p(24, -10, -14), p(48, 12, 12), p(76, -8, -8)], [2.2, 2.2, 2.0, 1.8], "cable", 5, 0.1)
	torus(p(16, 0, 0), Basis(Vector3.UP, PI * 0.5), 23.0, 6.0, "rubber", 12, 5)      # una gomma infilata sul braccio


func _fore_junk(i: int) -> void:
	var s := -1.0 if i == 0 else 1.0
	box(p(34, -8, 8), p(38, 13, 7), "white", Vector3(0.1, 0.0, 0.0))      # un radiatore a lamelle
	for k in 7:
		box(p(18 + k * 5.4, -8, 12.6), p(1.6, 12, 2), "white", Vector3(0.1, 0.0, 0.0))
	tube([p(2, 5, -9), p(30, -4, -13), p(60, 6, -9), p(78, 0, -6)], [2.0, 2.0, 1.8, 1.8], "red", 5, 0.1)
	box(p(60, 3 * s, 10), p(14, 12, 10), "rust", Vector3(0.3, 0.2, 0.0))


func _extras(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	# la gobba e le spalle: frigoriferi, lavatrice, gomme, portiera, cofano, cartello stop, scarichi, microonde
	frigo(p(-48, 96, -150), p(54, 92, 48), Vector3(0.12, 0.25, 0.35))
	box(p(-96, 66, -98), p(50, 50, 46), "white", Vector3(0.2, 0.4, 0.6))      # la lavatrice
	torus(p(-96, 66, -98) + Basis.from_euler(Vector3(0.2, 0.4, 0.6)) * p(0, 0, 25), Basis.from_euler(Vector3(0.2, 0.4, 0.6)), 16.0, 4.0, "iron", 12, 5)
	blob(p(-96, 66, -98) + Basis.from_euler(Vector3(0.2, 0.4, 0.6)) * p(0, 0, 25), p(13, 13, 3), "dark", 0.05, 1, 0.2, Basis.from_euler(Vector3(0.2, 0.4, 0.6)))
	torus(p(-70, 98, -112), Basis(Vector3.UP, PI * 0.5), 24.0, 9.0, "rubber", 12, 5)      # gomme: una per spalla, una sulla schiena
	torus(p(60, 70, -106), Basis(Vector3.UP, PI * 0.5), 20.0, 8.0, "rubber", 12, 5)
	torus(p(-4, 8, -134), Basis(Vector3.RIGHT, PI * 0.5), 26.0, 9.0, "rubber", 12, 5)
	for ex: Array in [[-62.0, 104.0, -140.0, 0.0], [-8.0, 120.0, -160.0, 1.0], [44.0, 96.0, -146.0, 2.0], [66.0, 78.0, -130.0, 3.0]]:
		var b0 := p(ex[0], ex[1], ex[2])
		var up := 18.0 + float(ex[3]) * 8.0
		tube([b0, b0 + p(3.0 * ex[3] - 4.0, up * 0.5, -3), b0 + p(7.0 - 3.0 * ex[3], up, 2)], [5.4, 4.6, 4.2], "iron", 7, 0.12)
		blob(b0 + p(7.0 - 3.0 * ex[3], up + 1.0, 2), p(5.6, 3.6, 5.6), "ember", 0.1, 0)
	# la televisione sul petto, col suo volto che urla: la prima cosa che si vede
	tv(p(2, 22, -96), p(48, 40, 30), Vector3(0.0, 0.0, 0.08), true)
	tv(p(-52, 10, -84), p(30, 26, 24), Vector3(0.1, 0.5, -0.2), true)
	tv(p(56, 6, -84), p(26, 22, 22), Vector3(-0.1, -0.5, 0.3), false)
	frigo(p(-30, -30, -92), p(26, 44, 26), Vector3(0.1, 0.3, 0.15))      # e un mucchio di roba che si perde nella lava
	box(p(40, -40, -96), p(30, 30, 24), "white", Vector3(0.2, -0.4, 0.3))
	box(p(-4, -64, -100), p(60, 4, 20), "blue", Vector3(0.05, 0.4, 0.5))
	# volti pallidi schiacciati nella stoffa
	volto_pallido(p(-46, 6, -90), 0.9, Vector3(0.1, 0.3, 0.1))
	volto_pallido(p(44, 2, -88), 0.7, Vector3(0.0, -0.4, -0.2))
	volto_pallido(p(-4, -22, -92), 0.8, Vector3(0.05, 0.0, 0.1))
	volto_pallido(p(-72, 110, -100), 0.6, Vector3(0.2, 0.5, 0.3))
	# un tubo di neon spezzato dietro la testa, e cavi di ogni colore sul petto
	for arc: Array in [[-0.3, 1.3], [1.9, 3.5]]:
		var pts: Array = []
		for k in 8:
			var a: float = lerpf(arc[0], arc[1], k / 7.0)
			pts.append(p(-10.0 + cos(a) * 62.0, 98.0 + sin(a) * 34.0, -128.0))
		tube(pts, [1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5], "neon", 5, 0.0)
	for k in 16:
		var x0 := rng.randf_range(-70.0, 60.0)
		var y0 := rng.randf_range(10.0, 105.0)
		tube([p(x0, y0, -100), p(x0 + rng.randf_range(-14, 14), y0 - 40.0, -86), p(x0 + rng.randf_range(-24, 24), y0 - rng.randf_range(80, 130), -92)],
			[1.8, 1.7, 1.2], "cable" if k % 3 != 0 else "red", 5, 0.1)
	# crepe di brace sulla stoffa bruciata
	for k in 30:
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.2, 1), rng.randf_range(-1, 0.2)).normalized()
		var at := p(-12, 64, -128) + dir * p(66, 49, 34) * 1.04
		tube([at, at + p(rng.randf_range(-12, 12), rng.randf_range(-12, 12), rng.randf_range(-3, 3)), at + p(rng.randf_range(-24, 24), rng.randf_range(-24, 6), rng.randf_range(-4, 2))], [1.3, 1.0, 0.4], "ember", 4, 0.1)
	# i cavi che dal corpo scendono nella lava: fasci tesi che divergono
	for a: Vector3 in [p(-10, 74, -110), p(0, 104, -144), p(-62, 90, -112), p(54, 62, -106), p(-34, 6, -100), p(38, 2, -100)]:
		for k in 3:
			var tgt := a + p(rng.randf_range(-110, 110), -230.0, rng.randf_range(-100, 40))
			tube([a + p(rng.randf_range(-3, 3), rng.randf_range(-3, 3), 0), a.lerp(tgt, 0.45) + p(rng.randf_range(-10, 10), 0, rng.randf_range(-8, 8)), tgt], [2.4, 2.1, 1.8], "cable", 5, 0.1, 0, 0.1, 10)
	_flush(body, "rottami", 1)
	# il cuore: un nodo di brace nella gola, dietro la maschera spaccata
	cuore = MeshInstance3D.new()
	cuore.name = "cuore"
	var sf := SphereMesh.new()
	sf.radius = 7.0 * v
	sf.height = 14.0 * v
	sf.radial_segments = 8
	sf.rings = 4
	cuore.mesh = sf
	cuore.material_override = _glow(Color(1.0, 0.36, 0.06))
	cuore.position = Vector3(0, -23.5, 9.9) * v
	inside.add_child(cuore)
	var luce := OmniLight3D.new()
	luce.light_color = Color(1.0, 0.45, 0.15)
	luce.light_energy = 3.0
	luce.omni_range = 46.0 * v
	luce.position = Vector3(0, 0, 12.0) * v
	cuore.add_child(luce)


# ------------------------------------------------------------------ cavi dalla lava
## specs: [ancora (mondo), nodo, off (locale al nodo), sag]; ogni cavo e' una fila di segmenti che si riposiziona a ogni fotogramma
func crea_cavi(specs: Array, root: Node3D) -> void:
	cavo_mesh = CylinderMesh.new()
	cavo_mesh.top_radius = 0.05
	cavo_mesh.bottom_radius = 0.05
	cavo_mesh.height = 1.0
	cavo_mesh.radial_segments = 5
	cavo_mesh.rings = 1
	cavo_mat = ShaderMaterial.new()
	cavo_mat.shader = load(SHADER) as Shader
	cavo_mat.set_shader_parameter("tinta", Vector3(0.1, 0.085, 0.085))
	cavo_mat.set_shader_parameter("roughness_k", 0.5)
	cavo_mat.set_shader_parameter("metallic_k", 0.3)
	cavi_dyn.clear()
	var n := 0
	for s: Array in specs:
		var seg: Array = []
		for i in 14:
			var mi := MeshInstance3D.new()
			mi.mesh = cavo_mesh
			mi.material_override = cavo_mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)
			seg.append(mi)
		cavi_dyn.append({"ancora": s[0], "nodo": s[1], "off": s[2], "sag": s[3], "seg": seg, "fase": n * 1.7})
		n += 1


func aggiorna_cavi(t: float) -> void:
	for c: Dictionary in cavi_dyn:
		var a: Vector3 = c["ancora"]
		var b: Vector3 = (c["nodo"] as Node3D).to_global(c["off"])
		var seg: Array = c["seg"]
		var prev := a
		for n in seg.size():
			var k := float(n + 1) / seg.size()
			var q := a.lerp(b, k) + Vector3(0, -sin(k * PI) * float(c["sag"]), 0)
			q += Vector3(sin(t * 1.3 + k * 5.0 + float(c["fase"])), 0.0, cos(t * 1.1 + k * 4.0 + float(c["fase"]))) * 0.07 * sin(k * PI)
			var d := q - prev
			var len_ := d.length()
			var mi: MeshInstance3D = seg[n]
			if len_ > 0.001:
				mi.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d / len_)).scaled(Vector3(1.0, len_, 1.0)), (prev + q) * 0.5)
			prev = q


# ------------------------------------------------------------------ il movimento: lo comanda forge_debito.gd
## p: lean (spostamento del corpo, unita' del modello), head (scarto della testa), nod (rotazione della testa), open (maschera 0..1), polsi [sinistro, destro] (unita' del modello), direct
func anima(t: float, dt: float, pr: Dictionary) -> void:
	var breathe := sin(t * 1.5) * 1.8
	var lean: Vector3 = pr.get("lean", Vector3.ZERO)
	var head_at: Vector3 = HEAD + (pr.get("head", Vector3.ZERO) as Vector3)
	var nod: Vector3 = pr.get("nod", Vector3.ZERO)
	var open: float = pr.get("open", 0.0)
	if pr.get("direct", false):
		smooth_lean = lean
		smooth_head = head_at
		smooth_nod = nod
	else:
		var ease_ := 1.0 - exp(-dt * 6.0)
		smooth_lean = smooth_lean.lerp(lean, ease_)
		smooth_head = smooth_head.lerp(head_at, ease_)
		smooth_nod = smooth_nod.lerp(nod, ease_)
	var offset := smooth_lean + Vector3(0, breathe, 0)
	body.position = offset * v
	head.position = (smooth_head + offset + Vector3(0, sin(t * 1.5 + 0.9) * 0.8, 0)) * v
	head.rotation = smooth_nod + Vector3(sin(t * 0.9) * 0.025, 0.0, 0.18 + sin(t * 0.6) * 0.03)
	if fmod(t, 3.7) < 0.12:
		head.rotation += Vector3(0.06, 0.14, 0.12)
	elif fmod(t + 1.9, 5.3) < 0.1:
		head.rotation += Vector3(-0.05, -0.16, -0.1)
	set_mask(open)
	for ei in mask_eyes.size():
		var e: MeshInstance3D = mask_eyes[ei]
		e.visible = fmod(t + ei * 1.7, 4.3) > 0.14
		e.scale = Vector3.ONE * (1.0 + 0.14 * sin(t * (7.0 - ei * 1.7) + ei)) * Vector3(1.0, 0.5, 0.6)
	var polsi: Array = pr.get("polsi", [Vector3(-95, 18, -10), Vector3(95, 18, -10)])
	for i in 2:
		_braccio_ik(i, polsi[i], offset)
	if cuore != null:
		cuore.scale = Vector3.ONE * (1.0 + 0.16 * sin(t * 9.0))


static func _along(d: Vector3) -> Basis:
	var x := d.normalized()
	var y := Vector3.UP - x * x.y
	if y.length() < 0.15:
		y = Vector3.BACK - x * x.z
	y = y.normalized()
	return Basis(x, y, x.cross(y))


## il braccio a due ossa che arriva a un polso: la spalla segue se serve, le ossa non si allungano mai
func _braccio_ik(i: int, wrist: Vector3, offset: Vector3) -> void:
	var made: Dictionary = arms[i]
	var way := -1.0 if i == 0 else 1.0
	var shoulder: Vector3 = SHOULDERS[i] + offset
	var d := wrist - shoulder
	var length := d.length()
	if length > BONE * 2.0 - 1.0:
		shoulder += d / length * (length - BONE * 2.0 + 1.0)
		d = wrist - shoulder
		length = d.length()
	var u := d / maxf(length, 0.01)
	var half := length * 0.5
	var pole := Vector3(way, 0.5, -0.1)
	pole = (pole - u * pole.dot(u)).normalized()
	var elbow := shoulder + u * half + pole * sqrt(maxf(0.0, BONE * BONE - half * half))
	var fore := wrist - elbow
	(made["upper"] as Node3D).transform = Transform3D(_along(elbow - shoulder), shoulder * v)
	(made["fore"] as Node3D).transform = Transform3D(_along(fore), elbow * v)
	(made["cuff"] as Node3D).transform = Transform3D(_along(fore), (wrist - fore.normalized() * 6.0) * v)
	var raised := clampf((wrist.y - 28.0) / 80.0, 0.0, 1.0)      # alzata, le dita pendono
	var su := float(mano_su[i])
	(made["hand"] as Node3D).transform = Transform3D(Basis.from_euler(Vector3(lerpf(raised * 0.75, -1.45, su), 0.0, way * 0.3 * su)).scaled(Vector3.ONE * (1.0 + 0.3 * su)), wrist * v)
