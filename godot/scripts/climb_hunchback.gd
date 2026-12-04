extends RefCounted
## IL CAMPANARO GOBBO (disegno approvato il 1 dic): solo il custode e' fatto di superfici sfaccettate, senza cubi;
## tutto il resto del gioco resta com'e'. Stesse unita' della vetta (climb_summit.gd). Ritorna un nodo con le parti
## separate (corpo, testa, braccia), che serviranno per muoverlo.

const SOFT := 0.65              # quanto le tinte si avvicinano a quella di base
const LOWPOLY := 0.5            # quante facce restano rispetto al disegno pieno
const BONE := 80.0              # lunghezza di ciascun osso del braccio
const LINKS := 34
const ANCHOR := Vector3(108.0, 14.0, -76.0)     # dove le catene sono murate
const HEAD_ROOM := 44.0          # quanto spazio la testa tiene libero attorno a se'
const SWEEP_HEAD := 30.0
const SWEEP_ELBOW := Vector3(0.3, 0.15, 1.0)     # nella spazzata il gomito sporge in avanti e passa sotto il mento
const HEAD := Vector3(10.0, 61.0, -50.0)
const SHOULDERS := [Vector3(-62.0, 90.0, -106.0), Vector3(54.0, 62.0, -102.0)]
const LAYER := 2                # il custode ha le sue luci di taglio, che non toccano il resto
## tinta di base, ombra, chiaro, ruvidezza, metallo
const MATS := {
	"robe": ["#433157", "#33253f", "#574070", 0.92, 0.0], "inner": ["#08060b", "#08060b", "#0b080f", 1.0, 0.0],
	"bone": ["#a9a18a", "#8b846f", "#bdb59d", 0.86, 0.0], "skin": ["#98909a", "#817986", "#a9a2aa", 0.82, 0.0],
	"bronze": ["#a87c30", "#3f7566", "#dba942", 0.5, 0.2], "iron": ["#5a5e6a", "#72462f", "#858b97", 0.55, 0.3],
	"claw": ["#1c1512", "#100c0a", "#2c221c", 0.6, 0.1], "rag": ["#3a2326", "#27181d", "#4a2e2e", 1.0, 0.0],
	"dark": ["#050203", "#050203", "#050203", 1.0, 0.0],
	# il bronzo del volto: piu' scuro delle campane, con il verderame
	"mask": ["#8a6e34", "#41705f", "#b8944a", 0.52, 0.25],
	# GIGOWATT campana (climb_gigowatt.gd): bronzo annerito, verderame cupo, arti di cuoio e ferro, vetro degli isolatori
	"gbronze": ["#3b2c1b", "#1f3530", "#4e3b22", 0.5, 0.45], "gverd": ["#20392f", "#152721", "#2c4a3e", 0.75, 0.1],
	"limb": ["#2b2326", "#191416", "#3a2f30", 0.82, 0.08], "glass": ["#7f9c96", "#5d7a75", "#a3c2bb", 0.18, 0.0],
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
			m.shader = load("res://shaders/summit_boss.gdshader")
			m.set_shader_parameter("roughness_k", MATS[kind][3])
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
	tube([wrist, palm], [6.6 * k, 8.6 * k], "skin", 8, 0.2)
	blob(palm, Vector3(13, 6.5, 11) * k, "skin", 0.3, 2, 0.12)
	for row: Array in [[-11.0, -2.0, 0.0], [-4.0, 3.0, 4.0], [4.0, 4.0, 5.0], [11.0, 0.0, 2.0]]:
		var dx: float = row[0]
		var dz: float = row[1]
		var a := palm + Vector3(dx * 0.6 * k, 1.0, 5.0 * k)
		var b := palm + Vector3(dx * 1.25 * k, (8.0 + float(row[2]) * 0.4) * k, (16.0 + dz) * k)
		var c := Vector3(palm.x + dx * 1.55 * k, palm.y - 1.0, palm.z + (27.0 + dz) * k)
		var d := Vector3(palm.x + dx * 1.62 * k, ground + 2.2, palm.z + (33.0 + dz) * k)
		tube([a, b], [3.6 * k, 2.5 * k], "skin", 6)
		blob(b, Vector3(3.8, 3.6, 3.8) * k, "skin", 0.25, 1)
		tube([b, c], [2.7 * k, 2.0 * k], "skin", 6)
		blob(c, Vector3(3.0, 2.8, 3.0) * k, "skin", 0.25, 1)
		tube([c, d], [2.1 * k, 1.6 * k], "skin", 6)
		tube([d, Vector3(d.x + dx * 0.1, ground + 1.8, d.z + 5.0 * k), Vector3(d.x + dx * 0.16, ground + 0.4, d.z + 10.0 * k)], [1.7 * k, 0.9 * k, 0.1], "claw", 5, 0.0)
	var s := -side
	var knuckle := palm + Vector3(s * 19.0 * k, 5.0 * k, 7.0 * k)
	var tip := Vector3(palm.x + s * 23.0 * k, ground + 2.5, palm.z + 17.0 * k)
	tube([palm + Vector3(s * 8.0 * k, 0, -2), knuckle, tip], [4.4 * k, 3.0 * k, 2.0 * k], "skin", 6)
	blob(knuckle, Vector3(4, 3.8, 4) * k, "skin", 0.25, 1)
	tube([tip, Vector3(tip.x, ground + 0.4, tip.z + 9.0 * k)], [1.9 * k, 0.1], "claw", 5, 0.0)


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
	torus(Vector3.ZERO, Basis.IDENTITY, 5.0, 1.6, "iron", 9, 5)
	var sample := _flush(root, "maglia")
	link_mesh = (sample.get_child(0) as MeshInstance3D).mesh
	sample.queue_free()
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
	# una collana storta di campane
	for row: Array in [[-44.0, 48.0, -76.0, 0.62], [-24.0, 26.0, -62.0, 0.82], [34.0, 24.0, -64.0, 0.7], [52.0, 40.0, -78.0, 0.55]]:
		bell(p(row[0], row[1], row[2]), row[3])
	chain(p(-66, 84, -86), p(-27, 31, -62), 6.0, 3.4)
	chain(p(-27, 31, -62), p(35, 28, -64), 24.0, 3.4)
	chain(p(35, 28, -64), p(54, 64, -82), 4.0, 3.4)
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
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = col
		glow.disable_fog = true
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


## le due meta' della maschera su cardini ai lati, e dietro il buio con le fauci
func _head(root: Node3D) -> void:
	head = Node3D.new()
	head.name = "testa"
	root.add_child(head)
	var turn := Basis.from_euler(Vector3(0.16, -0.12, -0.13), EULER_ORDER_XYZ)
	var face := Node3D.new()
	face.name = "volto"
	head.add_child(face)
	face.basis = turn
	_face_shadow(24.0)
	inside = _flush(face, "dentro", 2)
	inside.position = Vector3(0, 0, -3.0) * v
	inner_eyes = _eyes(inside, [Vector3(-6.5, -1.0, 9.0), Vector3(6.5, -1.0, 9.0)], 2.5, 0.4, Color(1.0, 0.5, 0.1), 1.4)
	throat = _lamp(inside, Vector3(0, -18.0, 17.0), Color(1.0, 0.42, 0.08), 0.0, 34.0)
	_lamp(face, Vector3(-30, 26, 54), Color(0.82, 0.88, 1.0), 2.6, 82.0)
	_lamp(face, Vector3(34, -8, 46), Color(1.0, 0.7, 0.4), 1.1, 82.0)
	halves.clear()
	mask_eyes.clear()
	for way: int in [-1, 1]:
		split = way
		_face_mask(26.0)
		split = 0
		var half := _flush(face, "meta_sinistra" if way < 0 else "meta_destra", 2)
		mask_eyes.append_array(_eyes(half, [Vector3(way * 7.4, 0.2, 17.6)], 2.5, 0.28, Color(1.0, 0.42, 0.08), 1.2))
		halves.append(half)
	# il cappuccio resta indietro: la maschera deve prendere luce
	hood(29.0, 0.1)
	var cowl := _flush(head, "cappuccio", 2)
	cowl.transform = Transform3D(Basis.from_euler(Vector3(0.22, -0.12, -0.13), EULER_ORDER_XYZ), p(-1, 3, -3) * v)
	drape([p(-28, -21, -4), p(-12, -35, 2), p(12, -33, 2), p(24, -15, -6)], 18.0, 20, 19.0)
	_flush(head, "bavero", 2)
	head.position = HEAD * v
	set_mask(0.0)


## 0 chiusa, 1 spaccata in due su buio e fauci
func set_mask(open: float) -> void:
	mask_open = open
	inside.visible = open > 0.01
	throat.light_energy = 2.4 * open
	for i in halves.size():
		var way := -1.0 if i == 0 else 1.0
		var half: Node3D = halves[i]
		half.rotation = Vector3(0.0, way * 0.5 * open, -way * 0.34 * open)
		half.position = Vector3(way * 18.0, -5.0, 15.0) * open * v


## il braccio superiore e l'avambraccio sono costruiti lungo +x, lunghi BONE: si orientano, non si allungano mai
func _arm(root: Node3D, i: int) -> void:
	var way := -1.0 if i == 0 else 1.0
	var thick := 1.0 if i == 0 else 0.9
	var made := {}
	tube([p(0, 0, 0), p(BONE * 0.5, 5, 0), p(BONE, 0, 0)], [19.0 * thick, 13.0 * thick, 12.0 * thick], "robe", 14, 0.16, 7)
	blob(p(BONE, 0, 0), Vector3.ONE * 12.5 * thick, "robe", 0.5)
	drape([p(30, -4, 6), p(56, -6, 0), p(BONE + 2.0, -2, -6)], 32.0, 14, 12.0)
	made["upper"] = _flush(root, "omero_%d" % i, 1)
	tube([p(0, 0, 3), p(BONE * 0.5, 3, 4), p(BONE, 0, 2)], [8.0 * thick, 5.4 * thick, 5.6 * thick], "skin")
	tube([p(2, -2, -5), p(BONE * 0.5, -2, -6), p(BONE - 1.0, 0, -4)], [4.2, 3.2, 3.4], "skin", 6)
	made["fore"] = _flush(root, "avambraccio_%d" % i)
	shackle(Vector3.ZERO, Vector3.RIGHT, 10.0 * thick)
	made["cuff"] = _flush(root, "manetta_%d" % i)
	# la mano e' costruita attorno al polso: il tetto sta 18 piu' in basso
	hand(Vector3.ZERO, Vector3(-way * 4.0 if i == 0 else -10.0, -9.0, 11.0), way, 1.08 if i == 0 else 0.96, -18.0)
	made["hand"] = _flush(root, "mano_%d" % i)
	var links: Array = []
	for n in LINKS:
		var link := MeshInstance3D.new()
		link.mesh = link_mesh
		link.material_override = materials["iron|0"]
		link.layers = 1 | LAYER
		link.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # decine di maglie: l'ombra non vale il costo
		root.add_child(link)
		links.append(link)
	made["links"] = links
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


## la grande campana di lato, appesa al suo castello, e il segno attorno al punto da colpire
func _extras(root: Node3D) -> void:
	big_bell = Node3D.new()
	big_bell.name = "campana_grande"
	root.add_child(big_bell)
	bell(p(0, -26, 0), 1.55)
	_flush(big_bell, "bronzo")
	big_bell.position = p(160, 96, -64) * v
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(0.55, 0.95, 1.0)
	glow.disable_fog = true
	weak_ring.clear()
	for n in 10:
		var bit := MeshInstance3D.new()
		var cube := BoxMesh.new()
		cube.size = Vector3.ONE * 2.6 * v
		bit.mesh = cube
		bit.material_override = glow
		root.add_child(bit)
		weak_ring.append(bit)


# ------------------------------------------------------------------ i pezzi fuori dal gioco (modelli.gd)
## i pezzi del custode come stanno nell'albero: nome = "pezzo__materia"
func _pieces() -> Array:
	var out: Array = []
	var queue: Array = [rig_root]
	while not queue.is_empty():
		var node: Node = queue.pop_back()
		for child in node.get_children():
			queue.append(child)
		if node is MeshInstance3D and node.has_meta("kind"):
			var xf := (node as Node3D).transform
			var up := node.get_parent()
			while up != rig_root:
				xf = (up as Node3D).transform * xf
				up = up.get_parent()
			out.append({"name": "%s__%s" % [node.get_parent().name, node.get_meta("kind")], "node": node, "xf": xf})
	return out


## la posa di partenza, sempre la stessa: fermo, mani a riposo
func bind_pose() -> void:
	var rules := ClimbRules.new()
	var b: ClimbBoss = rules.boss
	b.state = "idle"
	smooth_lean = Vector3.ZERO
	smooth_head = HEAD
	smooth_nod = Vector3.ZERO
	smooth_dodge = Vector3.ZERO
	sweep_k = 0.0
	pose(b, 0.0, 10.0)


func export_parts() -> Array:
	bind_pose()
	var out: Array = []
	for piece: Dictionary in _pieces():
		var mi: MeshInstance3D = piece["node"]
		var a: Array = mi.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var index = a[Mesh.ARRAY_INDEX]
		var colors: PackedColorArray = a[Mesh.ARRAY_COLOR]
		if index != null and (index as PackedInt32Array).size() > 0:
			var flat_v := PackedVector3Array()
			var flat_c := PackedColorArray()
			for i: int in index:
				flat_v.append(verts[i])
				flat_c.append(colors[i])
			verts = flat_v
			colors = flat_c
		var kind := str(mi.get_meta("kind"))
		out.append({"name": piece["name"], "xf": piece["xf"], "surfaces": [{"material": kind, "verts": verts, "colors": colors,
				"rough": MATS[kind][3], "metal": MATS[kind][4]}]})
	return out


## se c'e' un file modificato, i suoi pezzi prendono il posto di quelli costruiti qui. Un pezzo assente dal file
## resta com'era; se di un pezzo il file ha solo alcune materie, le altre spariscono (sono state tolte o unite)
func apply_custom() -> void:
	if not Modelli.has_file(model_name):
		return
	var file := Modelli.load_parts(model_name)
	if file.is_empty():
		return
	bind_pose()
	# per ogni pezzo, le superfici del file divise per materia
	var wanted := {}
	for key: String in file:
		var piece_name := key.get_slice("__", 0)
		var base_kind := key.get_slice("__", 1) if key.contains("__") else ""
		for surface: Dictionary in file[key]:
			var kind := str(surface["material"])
			if not MATS.has(kind):
				kind = base_kind if MATS.has(base_kind) else "robe"
			if not wanted.has(piece_name):
				wanted[piece_name] = {}
			if not wanted[piece_name].has(kind):
				wanted[piece_name][kind] = []
			(wanted[piece_name][kind] as Array).append(surface)
	var holders := {}
	for piece: Dictionary in _pieces():
		var mi: MeshInstance3D = piece["node"]
		var piece_name2 := str(mi.get_parent().name)
		if not wanted.has(piece_name2):
			continue
		if not holders.has(piece_name2):
			holders[piece_name2] = {"node": mi.get_parent(), "xf": piece["xf"], "group": int(mi.get_meta("group")), "done": {}}
		var kind2 := str(mi.get_meta("kind"))
		if wanted[piece_name2].has(kind2):
			mi.mesh = Modelli.part_mesh(wanted[piece_name2][kind2], piece["xf"])
			holders[piece_name2]["done"][kind2] = true
		else:
			mi.visible = false
	for piece_name3: String in holders:      # materie aggiunte a un pezzo
		var h: Dictionary = holders[piece_name3]
		for kind3: String in wanted[piece_name3]:
			if h["done"].has(kind3):
				continue
			var extra := MeshInstance3D.new()
			extra.mesh = Modelli.part_mesh(wanted[piece_name3][kind3], h["xf"])
			extra.material_override = materials[_material(kind3, h["group"])]
			extra.layers = 1 | LAYER
			extra.extra_cull_margin = 20.0
			(h["node"] as Node3D).add_child(extra)


# ------------------------------------------------------------------ il movimento
## base con x lungo "d", e y il piu' possibile in alto
static func _along(d: Vector3) -> Basis:
	var x := d.normalized()
	var y := Vector3.UP - x * x.y
	if y.length() < 0.15:
		y = Vector3.BACK - x * x.z
	y = y.normalized()
	return Basis(x, y, x.cross(y))


func _pose_arm(i: int, b: ClimbBoss, offset: Vector3, shown: bool) -> void:
	var made: Dictionary = arms[i]
	var way := -1.0 if i == 0 else 1.0
	var wrist: Vector3 = b.wrist_of(i)
	var shoulder: Vector3 = SHOULDERS[i] + offset
	var d := wrist - shoulder
	var length := d.length()
	if length > BONE * 2.0 - 1.0:      # la spalla segue la mano: le ossa non si allungano
		shoulder += d / length * (length - BONE * 2.0 + 1.0)
		d = wrist - shoulder
		length = d.length()
	var u := d / maxf(length, 0.01)
	var half := length * 0.5
	var pole := Vector3(way, 0.5, -0.1)
	if b.side == i and b.state in ["sweep_tel", "sweep", "back"]:
		pole = pole.lerp(SWEEP_ELBOW * Vector3(way, 1, 1), sweep_k)
	pole = (pole - u * pole.dot(u)).normalized()
	var elbow := shoulder + u * half + pole * sqrt(maxf(0.0, BONE * BONE - half * half))
	# finche' si arrampica, il braccio scavalca il bordo lontano: se no passerebbe dentro il tetto e le mani
	# sembrerebbero staccate. Le ossa restano lunghe uguali; l'attacco alla spalla e' nascosto dietro la torre
	var climbing := 0.0
	if b.state == "rise":
		climbing = 1.0 - smoothstep(0.0, 1.0, (b.state_t - ClimbBoss.PULL_AT - 0.4) / (ClimbBoss.ROAR_AT - ClimbBoss.PULL_AT - 0.4))
	if climbing > 0.0:
		var over := Vector3(way * 100.0, minf(54.0, wrist.y + 34.0), -100.0)
		var bent := wrist + (over - wrist).normalized() * BONE
		elbow = wrist + (elbow.lerp(bent, climbing) - wrist).normalized() * BONE
		var hang := Vector3(way * 92.0, elbow.y - BONE, -118.0)
		var back := shoulder.lerp(hang, climbing)
		shoulder = elbow + (back - elbow).normalized() * BONE
	var fore := wrist - elbow
	(made["upper"] as Node3D).transform = Transform3D(_along(elbow - shoulder), shoulder * v)
	(made["fore"] as Node3D).transform = Transform3D(_along(fore), elbow * v)
	var cuff: Node3D = made["cuff"]
	cuff.transform = Transform3D(_along(fore), (wrist - fore.normalized() * 6.0) * v)
	var raised := clampf((wrist.y - 28.0) / 80.0, 0.0, 1.0)      # alzata, le dita pendono
	var sweep := 0.0
	if b.state in ["sweep_tel", "sweep"] and b.side == i:
		sweep = -way * 0.5
	(made["hand"] as Node3D).transform = Transform3D(Basis.from_euler(Vector3(raised * 0.75, sweep, 0.0)), wrist * v)
	var whole: bool = float(b.shackles[i]) > 0.0
	for key: String in ["upper", "fore", "hand"]:
		(made[key] as Node3D).visible = shown
	cuff.visible = shown and whole
	# la catena: intera lega il polso al palo, spezzata pende
	var post := Vector3(way * ANCHOR.x, ANCHOR.y, ANCHOR.z)
	var end := wrist - fore.normalized() * 6.0 if whole else post + Vector3(-way * 10.0, -9.0, 34.0)
	var sag := 12.0 if whole else 0.0
	var many := clampi(int(post.distance_to(end) / 5.6) + 1, 2, LINKS)
	var links: Array = made["links"]
	for n in links.size():
		var link: MeshInstance3D = links[n]
		link.visible = shown and n < many
		if not link.visible:
			continue
		var k := float(n) / (many - 1)
		var at := post.lerp(end, k) + Vector3(0, -sin(k * PI) * sag, 0)
		at.y = maxf(at.y, 3.0) if absf(at.x) < 118.0 and at.z > -86.0 else at.y      # sul tetto la catena si appoggia
		var next := post.lerp(end, minf(1.0, k + 0.03)) + Vector3(0, -sin(minf(1.0, k + 0.03) * PI) * sag, 0)
		var prev := post.lerp(end, maxf(0.0, k - 0.03)) + Vector3(0, -sin(maxf(0.0, k - 0.03) * PI) * sag, 0)
		var way_n := (next - prev).normalized()
		var basis := _along(way_n)
		if n % 2:
			basis = basis * Basis(Vector3.RIGHT, PI * 0.5)
		link.transform = Transform3D(basis, at * v)


## la testa si ritrae davanti a un braccio che le arriva addosso: nessun pezzo attraversa l'altro
func _avoid(centre: Vector3, b: ClimbBoss, offset: Vector3) -> Vector3:
	var push := Vector3.ZERO
	for i in 2:
		var way := -1.0 if i == 0 else 1.0
		var wrist: Vector3 = b.wrist_of(i)
		var shoulder: Vector3 = SHOULDERS[i] + offset
		var d := wrist - shoulder
		var length := minf(d.length(), BONE * 2.0 - 1.0)
		var u := d.normalized()
		shoulder = wrist - u * length
		var pole := Vector3(way, 0.5, -0.1)
		if b.side == i and b.state in ["sweep_tel", "sweep", "back"]:
			pole = pole.lerp(SWEEP_ELBOW * Vector3(way, 1, 1), sweep_k)
		pole = (pole - u * pole.dot(u)).normalized()
		var elbow := shoulder + u * length * 0.5 + pole * sqrt(maxf(0.0, BONE * BONE - length * length * 0.25))
		for seg: Array in [[elbow, wrist], [shoulder.lerp(elbow, 0.55), elbow]]:
			var near := Geometry3D.get_closest_point_to_segment(centre + push, seg[0], seg[1])
			var gap := (centre + push).distance_to(near)
			if gap < HEAD_ROOM:
				var away := (centre + push - near).normalized()
				# nella spazzata scavalca il braccio; se invece il braccio cala dall'alto, si scansa di lato e indietro
				var bias := Vector3(0, 1.2, -0.25) if b.state in ["sweep_tel", "sweep"] else Vector3(1.0 if b.side == 0 else -1.0, -0.2, -0.7)
				away = (away + bias).normalized()
				push += away * (HEAD_ROOM - gap) * 1.15
	push.z = maxf(push.z, -12.0)      # indietro poco: dietro c'e' la gobba
	return push


## ogni fotogramma: la figura segue lo stato del duello
func pose(b: ClimbBoss, t: float, dt: float) -> void:
	var breathe := sin(t * 1.5) * 1.8
	var lean := Vector3.ZERO
	var nod := Vector3.ZERO                      # rotazione in piu' della testa
	var head_at := HEAD
	var open := 0.0
	var free_head := Vector3.ZERO                # scarto della testa rispetto al corpo
	var direct := false                          # senza ammorbidire: il movimento e' gia' scritto
	var body_shown := true
	var arm_shown := [true, true]
	var look := clampf((float(b.p["x"]) - HEAD.x) / 240.0, -0.32, 0.32)
	nod.y = look
	match b.state:
		"rise":
			direct = true
			var pull := smoothstep(0.0, 1.0, (b.state_t - ClimbBoss.PULL_AT) / (ClimbBoss.ROAR_AT - ClimbBoss.PULL_AT))
			# si tira su a strappi, con la testa che arriva per ultima
			# prima sale dietro l'orlo, poi si sporge in avanti: non attraversa mai il tetto
			var up := smoothstep(0.0, 1.0, pull / 0.72)
			var forward := smoothstep(0.0, 1.0, (pull - 0.55) / 0.45)
			lean = Vector3(0, -215.0 * (1.0 - up) + 26.0 * (1.0 - forward) * up + sin(pull * PI * 3.0) * 7.0 * (1.0 - pull), -78.0 * (1.0 - forward))
			var late := smoothstep(0.0, 1.0, (b.state_t - ClimbBoss.PULL_AT - 0.7) / 1.7)
			free_head = Vector3(0, -34.0 * (1.0 - late), 0)
			nod = Vector3(0.55 * (1.0 - late), 0.0, 0.0)
			var roar := clampf((b.state_t - ClimbBoss.ROAR_AT) / 0.25, 0.0, 1.0) * clampf((ClimbBoss.RISE_TIME - b.state_t) / 0.35, 0.0, 1.0)
			nod.x -= 0.32 * roar
			free_head += Vector3(sin(t * 47.0) * 1.2 * roar, 9.0 * roar, 7.0 * roar)
			open = 0.55 * roar
			body_shown = b.state_t > ClimbBoss.PULL_AT - 0.15
			for i in 2:
				arm_shown[i] = b.state_t > ClimbBoss.GRIP_AT[i]
		"slam_tel":
			var k := clampf(b.state_t / ClimbBoss.SLAM_TEL, 0.0, 1.0)
			var s := -1.0 if b.side == 0 else 1.0
			lean = Vector3(s * 8.0 * k, 9.0 * k, -6.0 * k)
			nod.x = -0.16 * k
			head_at = HEAD + Vector3(-s * 24.0 * k, 0.0, -6.0 * k)      # la testa lascia strada alla mano
		"slam", "stuck":
			var deep := clampf((b.target.y + 20.0) / 90.0, 0.0, 1.0)
			lean = Vector3(-9.0 if b.side == 0 else 9.0, -15.0, 28.0 + 22.0 * deep)
			nod.x = 0.2
			head_at = HEAD + Vector3(24.0 if b.side == 0 else -24.0, 0.0, -6.0)
		"sweep_tel":
			lean = Vector3(-16.0 if b.side == 0 else 16.0, 2.0, 4.0)
			head_at = HEAD + Vector3(0, SWEEP_HEAD, -8.0)      # alza il muso: il braccio gli passa sotto
			nod.y = -0.3 if b.side == 0 else 0.3
		"sweep":
			var k2 := smoothstep(0.0, 1.0, b.state_t / ClimbBoss.SWEEP_TIME)
			var s2 := 1.0 if b.side == 0 else -1.0
			lean = Vector3(lerpf(-20.0, 20.0, k2) * s2, -8.0, 22.0 + 20.0 * sin(k2 * PI))
			nod.y = lerpf(-0.3, 0.3, k2) * s2
			head_at = HEAD + Vector3(0, SWEEP_HEAD, -8.0)
		"toll_tel", "toll":
			lean = Vector3(6.0, 3.0, 2.0)
			nod = Vector3(-0.1, 0.34, 0.1)
		"collapse":
			var q := smoothstep(0.0, 1.0, b.state_t / 0.7) * (1.0 - smoothstep(0.0, 1.0, (b.state_t - ClimbBoss.COLLAPSE_TIME + 0.6) / 0.6))
			lean = Vector3(0, -20.0, 34.0) * q
			head_at = HEAD.lerp(b.face_pos() + Vector3(0, 6.0, -4.0), q)
			free_head = -lean                      # la testa va dove dicono le regole, il corpo la segue come puo'
			nod = Vector3(-0.36 * q + 0.04, look * (1.0 - q), 0.1 * q)
			open = smoothstep(0.0, 1.0, (b.state_t - 0.65) / 0.22) * (1.0 - smoothstep(0.0, 1.0, (b.state_t - ClimbBoss.COLLAPSE_TIME + 0.55) / 0.3))
		"dead":
			direct = true
			var fall := clampf(b.dead_t / 2.2, 0.0, 1.0)
			lean = Vector3(0, -230.0 * fall * fall, -46.0 * fall)
			nod = Vector3(-0.5 * fall, 0.2 * fall, 0.5 * fall)
			open = 1.0
	if direct:
		smooth_lean = lean
		smooth_head = head_at + free_head
		smooth_nod = nod
	else:
		var ease_ := 1.0 - exp(-dt * 7.0)
		smooth_lean = smooth_lean.lerp(lean, ease_)
		smooth_head = smooth_head.lerp(head_at + free_head, ease_)
		smooth_nod = smooth_nod.lerp(nod, ease_)
	var shake := Vector3(randf_range(-1.8, 1.8), randf_range(-1.1, 1.1), 0) if b.hurt_flash > 0.0 else Vector3.ZERO
	var offset := smooth_lean + Vector3(0, breathe, 0) + shake
	sweep_k = move_toward(sweep_k, 1.0 if b.state in ["sweep_tel", "sweep"] else 0.0, dt * 6.0)
	var dodge := Vector3.ZERO
	if b.state not in ["rise", "collapse", "dead"]:
		dodge = _avoid(smooth_head + offset, b, offset)
	# si sposta in fretta quando serve e torna con calma
	smooth_dodge = smooth_dodge.lerp(dodge, 1.0 - exp(-dt * (22.0 if dodge.length() > smooth_dodge.length() else 5.0)))
	var roof := rig_root.global_position
	for m: ShaderMaterial in solid_mats:
		m.set_shader_parameter("roof_origin", roof)
	var arriving := 1.0 if b.state in ["rise", "dead"] else 0.0
	for m2: ShaderMaterial in head_mats:
		m2.set_shader_parameter("roof_origin", roof)
		m2.set_shader_parameter("solid", arriving)
	body.visible = body_shown
	head.visible = body_shown
	body.position = offset * v
	head.position = (smooth_head + offset + smooth_dodge + Vector3(0, sin(t * 1.5 + 0.9) * 0.8, 0)) * v
	head.rotation = smooth_nod + Vector3(sin(t * 0.9) * 0.025, 0.0, sin(t * 0.6) * 0.03)
	set_mask(open)
	for e: MeshInstance3D in mask_eyes:
		e.scale = Vector3.ONE * (1.0 + 0.1 * sin(t * 7.0)) * Vector3(1.0, 0.28, 0.6)
	for i2 in 2:
		_pose_arm(i2, b, offset, arm_shown[i2])
	var ringing := b.state == "toll" and b.state_t < 1.5
	big_bell.rotation.z = sin(t * 15.0) * 0.3 * (1.5 - b.state_t) if ringing else 0.0
	var weak := b.weak_point()
	for n in weak_ring.size():
		var bit: Node3D = weak_ring[n]
		bit.visible = weak != Vector3.INF
		if bit.visible:
			var a := TAU * n / weak_ring.size() + t * 2.0
			var wide := (19.0 if b.face_open() else 14.0) * (1.0 + 0.18 * sin(t * 12.0))
			bit.position = (weak + Vector3(cos(a) * wide, sin(a) * wide, 16.0)) * v
			bit.rotation = Vector3(t * 3.0, t * 2.0, 0.0)
