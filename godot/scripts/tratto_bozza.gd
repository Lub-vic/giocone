class_name TrattoBozza
extends MeshInstance3D
## MOCKUP: la bozza. Ogni parte della figura (testa, busto, braccio...) e' un volume: se ne prende la sagoma vista dalla
## camera e la si ridisegna a tratti lunghi e liberi, ripassati, che non chiudono e scappano oltre gli angoli.
## Le mani e le cose sottili diventano una linea sola. Si ridisegna "scatti" volte al secondo.

var cam: Camera3D
var parti: Array = []      # {mi, pts, col, luce}
var passate := 3
var libero := 1.0          # quanto la mano sbaglia
var im := ImmediateMesh.new()
var rng := RandomNumberGenerator.new()
var _u := 1.0
var _vero := 1.0
var costo := 0      # microsecondi dell ultimo ridisegno


func _init() -> void:
	mesh = im
	extra_cull_margin = 16384.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true


func aggiungi(fig: Node) -> void:
	for n in fig.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var m := mi.material_override as ShaderMaterial
		if m == null or mi.mesh == null or m.get_shader_parameter("col") == null:
			continue
		# ogni pezzo staccato della mesh e' un volume a se' (la manica non si lega alla veste)
		if not _volumi.has(mi.mesh):
			_volumi[mi.mesh] = _scomponi(mi.mesh)
		var in_testa := false
		var su: Node = mi
		while su != null and su != fig:
			in_testa = in_testa or su.name.begins_with("Testa")
			su = su.get_parent()
		for v: PackedVector3Array in _volumi[mi.mesh]:
			parti.append({"mi": mi, "pts": v, "col": _matita(m.get_shader_parameter("col")), "luce": bool(m.get_shader_parameter("luce")), "testa": in_testa})


static func _capo(p: Array[int], i: int) -> int:
	while p[i] != i:
		p[i] = p[p[i]]
		i = p[i]
	return i


## bastano i punti estremi: 48 direzioni
static func _estremi(tutti: PackedVector3Array) -> PackedVector3Array:
	var est := {}
	for k in 48:
		var y := 1.0 - 2.0 * (k + 0.5) / 48.0
		var a := k * 2.39996
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		var b := -INF
		var bp := Vector3.ZERO
		for v in tutti:
			if v.dot(d) > b:
				b = v.dot(d)
				bp = v
		est[bp] = true
	return PackedVector3Array(est.keys())


## il colore della matita: quello della parte, scuro sulle parti chiare e schiarito su quelle scure
static func _matita(c: Color) -> Color:
	var l := c.get_luminance()
	var g := Color(l, l, l)
	var s := lerpf(0.25, 1.5, smoothstep(0.05, 0.25, l))
	var o := Color(maxf(lerpf(g.r, c.r, s), 0.0), maxf(lerpf(g.g, c.g, s), 0.0), maxf(lerpf(g.b, c.b, s), 0.0))
	if l > 0.36:
		return Color(o.r * 0.34, o.g * 0.32, o.b * 0.34)
	if l < 0.07:
		return Color(0.2, 0.18, 0.215).lerp(o, 0.25)
	var k := 0.36 / maxf(l, 0.1)
	return Color(minf(o.r * k, 0.85), minf(o.g * k, 0.8), minf(o.b * k, 0.85))


func ridisegna(seme: int) -> void:
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	im.surface_set_color(Color.TRANSPARENT)
	for k in 3:
		im.surface_add_vertex(Vector3.ZERO)
	var t0 := Time.get_ticks_usec()
	var schermo := cam.get_viewport().get_visible_rect().size
	var ppm := schermo.y * 0.5 / tan(deg_to_rad(cam.fov) * 0.5)
	parti = parti.filter(func(x: Dictionary) -> bool: return is_instance_valid(x["mi"]))
	for i in parti.size():
		var p: Dictionary = parti[i]
		var mi := p["mi"] as MeshInstance3D
		if not mi.is_inside_tree() or not mi.is_visible_in_tree() or p["luce"]:
			continue
		var t := mi.global_transform
		var z := -(cam.global_transform.affine_inverse() * (t * mi.get_aabb().get_center())).z
		if z < cam.near:
			continue
		_u = clampf(ppm / z / 260.0, 0.3, 5.0)
		var quanto := mi.get_aabb().size.length() * t.basis.get_scale().x * ppm / z      # grandezza sullo schermo
		_vero = ppm / z / 260.0
		if _vero < 0.45 and quanto < 20.0:      # figura piccola: solo i volumi grandi, come in uno schizzo veloce
			continue
		var cs := cam.unproject_position(t * mi.get_aabb().get_center())
		if cs.x < -quanto or cs.y < -quanto or cs.x > schermo.x + quanto or cs.y > schermo.y + quanto:
			continue
		var q := PackedVector2Array()
		for v: Vector3 in p["pts"]:
			q.append(cam.unproject_position(t * v))
		_volume(q, z, p["col"], seme, i, p["testa"])
	im.surface_end()
	costo = Time.get_ticks_usec() - t0


func _volume(q: PackedVector2Array, z: float, col: Color, seme: int, idx: int, testa: bool) -> void:
	var h := Geometry2D.convex_hull(q)
	if h.size() < 4:
		return
	h.remove_at(h.size() - 1)
	# asse lungo e larghezza
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var dl := 0.0
	for i in h.size():
		for j in range(i + 1, h.size()):
			var dd := h[i].distance_squared_to(h[j])
			if dd > dl:
				dl = dd
				a = h[i]
				b = h[j]
	var lungo := sqrt(dl)
	if lungo < 7.0 * _u:
		return
	var nn := (b - a).normalized().orthogonal()
	var lo := INF
	var hi := -INF
	for v in h:
		lo = minf(lo, v.dot(nn))
		hi = maxf(hi, v.dot(nn))
	var largo := hi - lo
	if largo < 6.0 * _u:      # dita, bastoni, denti: una linea sola tirata, due se e' lunga
		for k in (2 if lungo > 60.0 * _u else 1):
			rng.seed = hash([idx, k, seme])
			_tira(PackedVector2Array([a, a.lerp(b, 0.5) + nn * rng.randf_range(-1.5, 1.5) * _u, b]), z, col, (1.0 if k == 0 else 0.7), seme, 0.6)
		return
	if not testa and lungo < 36.0 * _u and largo > lungo * 0.72:      # le palline di gomiti e ginocchia non si disegnano
		return
	var g := clampf(lungo / (90.0 * _u), 0.3, 1.3)      # i volumi grandi si tirano piu' liberi
	for k in passate:
		if k > 0 and _vero < 0.45 and lungo < 34.0:
			break
		if k > 1 and _vero < 0.45:
			break
		if k > 0 and lungo < 26.0 * _u:
			break
		if k > 1 and lungo < 70.0 * _u:
			break
		# meta' della mano resta ferma (stesso disegno), meta' cambia a ogni scatto: vibra, non frigge
		rng.seed = hash([idx, k, 77])
		var c := (a + b) * 0.5
		var sp := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 3.4 * _u * g * libero * (0.4 + 0.6 * k)
		var gira := rng.randf_range(-0.035, 0.035) * libero * (0.4 + k)
		var sc := 1.0 + rng.randf_range(-0.02, 0.05) * libero * (0.3 + k)
		var via := rng.randi() % h.size()
		var salta := rng.randf()
		rng.seed = hash([idx, k, seme])
		sp += Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 1.1 * _u * g * libero
		var giro := PackedVector2Array()
		for i in h.size() + 1:
			giro.append(c + (h[(via + i) % h.size()] - c).rotated(gira) * sc + sp)
		# si spezza dove gira troppo: ogni pezzo e' un gesto
		var tr := PackedVector2Array([giro[0]])
		var volta := 0.0
		var gesti: Array[PackedVector2Array] = []
		for i in range(1, giro.size()):
			tr.append(giro[i])
			if i == giro.size() - 1:
				gesti.append(tr)
				break
			var an := absf((giro[i] - giro[i - 1]).angle_to(giro[i + 1] - giro[i]))
			volta += an
			if an > 0.75 or volta > 1.9:
				gesti.append(tr)
				tr = PackedVector2Array([giro[i]])
				volta = 0.0
		var calco: float = [1.0, 0.62, 0.42][k]
		for gi in gesti.size():
			if k > 0 and fposmod(salta + gi * 0.618, 1.0) < 0.34:      # la seconda mano non ripassa tutto
				continue
			_tira(gesti[gi], z, col, calco, seme, 1.0)


## un gesto: curva morbida fra i punti, allungata oltre le estremita', che calca e molla
func _tira(pt: PackedVector2Array, z: float, col: Color, calco: float, seme: int, oltre: float) -> void:
	var tot := 0.0
	for i in range(1, pt.size()):
		tot += pt[i].distance_to(pt[i - 1])
	if tot < 4.0 * _u:
		return
	var ol := minf(tot * 0.22, 15.0 * _u) * oltre * libero
	var d0 := (pt[0] - pt[1]).normalized()
	var d1 := (pt[-1] - pt[-2]).normalized()
	var p2 := PackedVector2Array([pt[0] + d0 * ol * rng.randf_range(0.1, 1.0)])
	p2.append_array(pt)
	p2.append(pt[-1] + d1 * ol * rng.randf_range(0.2, 1.3))
	# ricampiona e liscia: gli angoli dei poligoni spariscono
	var cu := Curve2D.new()
	cu.bake_interval = maxf(3.0 * _u, 2.5)
	for i in p2.size():
		var tg := Vector2.ZERO
		if i > 0 and i < p2.size() - 1:
			tg = (p2[i + 1] - p2[i - 1]) * 0.17
		cu.add_point(p2[i], -tg, tg)
	var bk := cu.get_baked_points()
	if bk.size() < 3:
		return
	var n := bk.size()
	var pancia := rng.randf_range(-1.0, 1.0) * minf(tot * 0.03, 3.5 * _u) * libero
	var fase := rng.randf() * 10.0
	var w := rng.randf_range(1.0, 1.9) * _u * (0.6 + 0.5 * calco)
	var picco := rng.randf_range(0.2, 0.7)
	var pl := Vector3.ZERO
	var pr := Vector3.ZERO
	var sem := rng.randf() * 50.0
	for i in n:
		var t := float(i) / (n - 1)
		var dir := (bk[mini(i + 1, n - 1)] - bk[maxi(i - 1, 0)]).normalized().orthogonal()
		var c := bk[i] + dir * (sin(t * PI) * pancia + sin(i * 0.55 + fase) * 0.45 * _u + sin(i * 0.21 + fase * 2.0) * 0.8 * _u)
		var pr0 := smoothstep(0.0, picco, t) * smoothstep(1.0, picco, t)
		var ww := maxf(w * (0.3 + 0.95 * pr0), 0.62)
		var l := cam.project_position(c + dir * ww, z)
		var r := cam.project_position(c - dir * ww, z)
		var cc := Color(col, calco * (0.45 + 0.55 * pr0))
		if i > 0:
			var x0 := (i - 1) * 3.0
			var x1 := i * 3.0
			for q: Array in [[pl, x0, 1.0], [pr, x0, -1.0], [l, x1, 1.0], [l, x1, 1.0], [pr, x0, -1.0], [r, x1, -1.0]]:
				im.surface_set_color(cc)
				im.surface_set_uv(Vector2(q[1], q[2]))
				im.surface_set_uv2(Vector2(z, sem))
				im.surface_add_vertex(q[0])
		pl = l
		pr = r


static var _volumi := {}


static func _scomponi(ms: Mesh) -> Array:
	var facce := ms.get_faces()
	var num := {}
	var vv: Array[Vector3] = []
	var padre: Array[int] = []
	for f in range(0, facce.size(), 3):
		var tre := [0, 0, 0]
		for k in 3:
			var c := facce[f + k].snapped(Vector3.ONE * 0.004)
			if not num.has(c):
				num[c] = vv.size()
				padre.append(vv.size())
				vv.append(c)
			tre[k] = _capo(padre, num[c])
		for k in [1, 2]:
			padre[_capo(padre, tre[k])] = _capo(padre, tre[0])
	var gruppi := {}
	for v in vv.size():
		var g := _capo(padre, v)
		if not gruppi.has(g):
			gruppi[g] = PackedVector3Array()
		gruppi[g].append(vv[v])
	var out := []
	for g in gruppi:
		out.append(_estremi(gruppi[g]))
	return out
