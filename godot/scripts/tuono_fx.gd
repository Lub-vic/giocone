class_name TuonoFx
extends RefCounted
## Gli effetti delle mosse di Tuono (11 dic): onda d'urto con la cresta e le lastre di basalto che si sollevano, urlo a
## mezzelune con le saette che corrono a terra, scie delle lame, capriola, fulmini dal cielo, avvisi a terra.
## Geometria ridisegnata a ogni fotogramma con lo shader di luce del gioco (w3d_glow: segue terreno e curvatura), quindi
## le quote qui sono "sopra il suolo". Coordinate di tuono.gd: x lungo la via, z verso chi guarda.

const GREEN := Color(0.3, 0.95, 0.45)
const CORE := Color(0.85, 1.0, 0.88)
const WARN := Color(1.0, 0.28, 0.14)

var play: SidePlay
var live: Array = []                 # {t, node, mesh, draw, light}
var rocks: Array = []                # lastre che saltano su dal suolo
var _v := PackedVector3Array()
var _c := PackedColorArray()
var _rng := RandomNumberGenerator.new()


func _init(p: SidePlay) -> void:
	play = p


func shutdown() -> void:
	live.clear()
	rocks.clear()


func clear() -> void:
	for e: Dictionary in live:
		play._free(e["node"])
	for r: Dictionary in rocks:
		play._free(r["node"])
	shutdown()


func step(dt: float) -> void:
	for e: Dictionary in live.duplicate():
		e["t"] = float(e["t"]) + dt
		_v.clear()
		_c.clear()
		var alive: bool = (e["draw"] as Callable).call(float(e["t"]), e)
		var mesh: ImmediateMesh = e["mesh"]
		mesh.clear_surfaces()
		if not alive:
			play._free(e["node"])
			live.erase(e)
			continue
		if _v.is_empty():
			continue
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in _v.size():
			mesh.surface_set_color(_c[i])
			mesh.surface_add_vertex(_v[i])
		mesh.surface_end()
	for r: Dictionary in rocks.duplicate():
		r["t"] = float(r["t"]) + dt
		var t: float = r["t"]
		var node: Node3D = r["node"]
		if t < 0.0:
			continue
		# su di colpo, un istante sospese, poi ricadono nel terreno
		var up := minf(t / 0.09, 1.0) if t < 0.55 else 1.0 - (t - 0.55) / 0.6
		node.visible = true
		node.position = play.node_pos(r["x"], (up - 1.0) * float(r["tall"]), -float(r["z"]))
		if t > 1.15:
			play._free(node)
			rocks.erase(r)


# ------------------------------------------------------------------ le mosse
## l'atterraggio: l'ellisse che si allarga (la stessa che colpisce), crepe accese e lastre di basalto
func shock(x: float, z: float, power := 1.0) -> void:
	var seeds: Array = []
	for i in 56:
		seeds.append(_rng.randf())
	_add(0.7, func(t: float, e: Dictionary) -> bool:
		var r := 0.5 + 7.0 * t
		var fade := clampf(1.0 - pow(t / 0.7, 2.0), 0.0, 1.0)
		var n := seeds.size()
		for i in n:
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			var h0 := (0.45 + 1.15 * float(seeds[i])) * fade * power
			var h1 := (0.45 + 1.15 * float(seeds[(i + 1) % n])) * fade * power
			var o0 := _ring(x, z, r, a0, 0.1)
			var o1 := _ring(x, z, r, a1, 0.1)
			# la scia a terra, poi la cresta frastagliata
			_quad(_ring(x, z, maxf(0.0, r - 1.5), a0, 0.1), o0, _ring(x, z, maxf(0.0, r - 1.5), a1, 0.1), o1,
					_a(GREEN, 0.0), _a(GREEN, 0.75 * fade), _a(GREEN, 0.0), _a(GREEN, 0.75 * fade))
			_quad(o0, _ring(x, z, r + 0.25, a0, h0), o1, _ring(x, z, r + 0.25, a1, h1),
					_a(CORE, fade), _a(GREEN, 0.0), _a(CORE, fade), _a(GREEN, 0.0))
		_light(e, x, z, 1.0, 3.5 * clampf(1.0 - t / 0.45, 0.0, 1.0) * power)
		return t < 0.7, true)
	_cracks(x, z, power)
	for i in 20:
		var a := TAU * i / 20.0 + _rng.randf_range(-0.14, 0.14)
		var r := _rng.randf_range(1.2, 4.0)
		var o := W3DBuilder.new()
		var tall := _rng.randf_range(0.6, 1.35) * power
		var lean := Vector3(cos(a), 0.0, sin(a) / 2.2) * _rng.randf_range(0.1, 0.35)
		var tip := lean + Vector3(0.0, tall, 0.0)
		o.shard(Vector3.ZERO, tip, _rng.randf_range(0.26, 0.46), 0.08, Color(0.19, 0.15, 0.17), 0.25, 0.12, 0.05)
		o.shard(tip * 0.82, tip * 1.08, 0.1, 0.02, Color(0.55, 1.0, 0.65, 0.15), 0.2, 0.0, 0.0)
		var node := play._mesh_node(o)
		node.visible = false
		rocks.append({"node": node, "x": x + cos(a) * r, "z": z + sin(a) * r / 2.2, "tall": tall, "t": -(r - 0.5) / 7.0})


## crepe che partono dal punto d'impatto e si spengono piano
func _cracks(x: float, z: float, power: float) -> void:
	var lines: Array = []
	for i in 10:
		var a := TAU * i / 10.0 + _rng.randf_range(-0.25, 0.25)
		var long := _rng.randf_range(1.8, 4.2) * power
		var pts: Array = [Vector2(x, z)]
		for k in range(1, 6):
			var r := long * k / 5.0
			var bend := a + _rng.randf_range(-0.22, 0.22)
			pts.append(Vector2(x + cos(bend) * r, z + sin(bend) * r / 2.2))
		lines.append(pts)
	_add(1.6, func(t: float, _e: Dictionary) -> bool:
		var grow := minf(t / 0.16, 1.0)
		var fade := clampf(1.0 - t / 1.6, 0.0, 1.0)
		for pts: Array in lines:
			var shown := int(ceil(grow * (pts.size() - 1)))
			for k in shown:
				var p: Vector2 = pts[k]
				var q: Vector2 = pts[k + 1]
				var side := Vector2(-(q - p).y, (q - p).x).normalized()
				var w0 := 0.17 * (1.0 - float(k) / pts.size())
				var w1 := 0.17 * (1.0 - float(k + 1) / pts.size())
				var col := _a(GREEN.lerp(CORE, fade * fade), fade)
				_quad(_pt(p.x + side.x * w0, 0.12, p.y + side.y * w0), _pt(p.x - side.x * w0, 0.12, p.y - side.y * w0),
						_pt(q.x + side.x * w1, 0.12, q.y + side.y * w1), _pt(q.x - side.x * w1, 0.12, q.y - side.y * w1), col, col, col, col)
		return t < 1.6)


## l'urlo in viaggio: mezzelune una dietro l'altra, saette che frustano il suolo. "th" e' l'onda di tuono.gd
func wave(th: Dictionary, way: float) -> void:
	_add(9.0, func(t: float, e: Dictionary) -> bool:
		if th.get("spenta", false):
			return false
		var x: float = th["x"]
		var z: float = th["z"]
		var born := minf(t / 0.1, 1.0)
		for k in 4:
			var back := x - way * k * (0.75 + 0.15 * sin(t * 30.0))
			if (back - float(th["from"])) * way < 0.0:
				continue
			var fade := born * (1.0 - k * 0.23)
			var tall := (2.7 - k * 0.3) * born
			for depth in [-0.5, 0.0, 0.5]:
				var d: float = depth
				_crescent(back, z + d, way, tall, 0.55 - k * 0.1, fade * (1.0 if d == 0.0 else 0.4))
		# le saette fra la mezzaluna e il suolo: cambiano forma venti volte al secondo
		_rng.seed = int(t * 20.0) * 7919 + 13
		for i in 4:
			var from := _pt(x + way * 0.5, _rng.randf_range(0.5, 2.0), z)
			var to := _pt(x - way * _rng.randf_range(0.2, 2.6), 0.12, z + _rng.randf_range(-0.8, 0.8))
			_zap(from, to, 0.5, 0.055, born)
		_rng.randomize()
		_light(e, x, z, 1.3, 2.8 * born)
		return true, true)


## il petto che si gonfia: cerchi che si stringono sulla bocca, saette addosso, e la riga a terra dove passera'
func charge(who: Tuono.Foe, time: float) -> void:
	var from := who.f.x
	var z := who.z
	var way := who.f.face
	_add(time + 0.05, func(t: float, e: Dictionary) -> bool:
		if who.state != "urlo" or not is_instance_valid(who.f.node):
			return false
		var u := clampf(t / time, 0.0, 1.0)
		var mouth := _pt(who.f.x + way * 0.55, 1.95, who.z)
		for k in 3:
			var q := fposmod(u * 3.0 + k / 3.0, 1.0)
			_circle(mouth, lerpf(1.9, 0.15, q), 0.09 * q + 0.02, _a(GREEN, q * (0.4 + 0.6 * u)))
		_rng.seed = int(t * 18.0) * 104729 + 7
		for i in 2 + int(u * 4.0):
			var a := _rng.randf() * TAU
			var tip := mouth + _face(a) * _rng.randf_range(0.7, 1.5)
			_zap(mouth, tip, 0.3, 0.045, 0.35 + 0.65 * u)
		# la riga: due fili lungo i bordi del colpo e saette piccole in mezzo, che avanzano
		var reach := 13.0 * minf(u * 2.5, 1.0)
		var pulse := 0.7 + 0.3 * sin(t * 24.0)
		for side in [-0.75, 0.75]:
			var s: float = side
			for i in 26:
				var x0 := from + way * reach * i / 26.0
				var x1 := from + way * reach * (i + 1) / 26.0
				var col := _a(GREEN, pulse * (1.0 - float(i) / 30.0))
				_quad(_pt(x0, 0.12, z + s - 0.1), _pt(x0, 0.12, z + s + 0.1), _pt(x1, 0.12, z + s - 0.1), _pt(x1, 0.12, z + s + 0.1), col, col, col, col)
		for i in 5:
			var x0 := from + way * fposmod(t * 14.0 + i * 2.6, maxf(reach, 1.0))
			_zap(_pt(x0, 0.13, z + _rng.randf_range(-0.6, 0.6)), _pt(x0 + way * 1.3, 0.13, z + _rng.randf_range(-0.6, 0.6)), 0.25, 0.04, pulse)
		_rng.randomize()
		_light(e, who.f.x + way * 0.6, who.z, 1.9, 0.5 + 2.5 * u)
		return t < time, true)


## il fendente: una falce di luce lunga quanto il colpo, dall'alto in basso o al contrario
func slash(_x: float, _z: float, _way: float, _up_first: bool) -> void:
	return      # la mezzaluna verde dei colpi di Kilgore e' stata tolta (12 dic): bastano pose e colpi


func _slash_old(x: float, z: float, way: float, up_first: bool) -> void:
	_add(0.42, func(t: float, e: Dictionary) -> bool:
		var head := minf(t / 0.07, 1.0)
		var fade := clampf(1.0 - (t - 0.16) / 0.26, 0.0, 1.0)
		var a0 := -0.9 if up_first else 1.9
		var a1 := 1.9 if up_first else -0.9
		var n := 20
		var at := func(q: float, rx: float, ry: float) -> Vector3:
			return _pt(x + way * cos(q) * rx, maxf(0.1, 1.5 + sin(q) * ry), z + 0.7)
		for i in int(head * n):
			var u0 := float(i) / n
			var u1 := float(i + 1) / n
			var q0 := lerpf(a0, a1, u0)
			var q1 := lerpf(a0, a1, u1)
			var w0 := 1.25 * sin(PI * clampf(u0, 0.03, 0.97))
			var w1 := 1.25 * sin(PI * clampf(u1, 0.03, 0.97))
			var bright := fade * (0.45 + 0.55 * u1)
			# il filo bianco, il corpo verde che sfuma verso di lui, un alone fuori
			var m0: Vector3 = at.call(q0, 2.6 - w0 * 0.3, 2.0 - w0 * 0.25)
			var m1: Vector3 = at.call(q1, 2.6 - w1 * 0.3, 2.0 - w1 * 0.25)
			var o0: Vector3 = at.call(q0, 2.6, 2.0)
			var o1: Vector3 = at.call(q1, 2.6, 2.0)
			_quad(m0, o0, m1, o1, _a(CORE, bright), _a(CORE, bright), _a(CORE, bright), _a(CORE, bright))
			_quad(at.call(q0, 2.6 - w0, 2.0 - w0 * 0.75), m0, at.call(q1, 2.6 - w1, 2.0 - w1 * 0.75), m1,
					_a(GREEN, 0.0), _a(GREEN, bright), _a(GREEN, 0.0), _a(GREEN, bright))
			_quad(o0, at.call(q0, 2.9, 2.25), o1, at.call(q1, 2.9, 2.25),
					_a(GREEN, 0.6 * bright), _a(GREEN, 0.0), _a(GREEN, 0.6 * bright), _a(GREEN, 0.0))
		_light(e, x + way * 1.4, z, 1.5, 2.5 * fade)
		return t < 0.42, true)


## la capriola: due code che gli girano attorno finche' e' in aria
func spin(who: Tuono.Foe) -> void:
	_add(3.0, func(t: float, e: Dictionary) -> bool:
		if who.state != "salto" or not is_instance_valid(who.f.node):
			return false
		var born := minf(t / 0.15, 1.0)
		for arm in 2:
			var head := -who.spin * who.f.face + PI * arm
			for i in 16:
				var q0 := head + who.f.face * i * 0.15
				var q1 := head + who.f.face * (i + 1) * 0.15
				var k := born * (1.0 - i / 16.0)
				var w := 0.65 * (1.0 - i / 16.0)
				var o := _pt(who.f.x, who.f.h + 1.0, who.z + 0.5)
				_quad(o + _face(q0) * (1.9 - w), o + _face(q0) * 1.9, o + _face(q1) * (1.9 - w), o + _face(q1) * 1.9,
						_a(GREEN, 0.0), _a(CORE, k), _a(GREEN, 0.0), _a(CORE, k))
		_light(e, who.f.x, who.z, who.f.h + 1.0, 1.6 * born)
		return true, true)


## dove sta per piombare: l'ellisse del colpo e un cerchio che si chiude fino all'impatto
func landing(x: float, z: float, time: float) -> void:
	_add(time, func(t: float, _e: Dictionary) -> bool:
		var u := clampf(t / time, 0.0, 1.0)
		var pulse := 0.6 + 0.4 * sin(t * 22.0)
		for i in 48:
			var a0 := TAU * i / 48.0
			var a1 := TAU * (i + 1) / 48.0
			for ring in [[2.4, 0.2, 0.8 * pulse], [lerpf(4.4, 0.3, u), 0.14, 0.4 + 0.5 * u]]:
				var r: float = ring[0]
				var col := _a(WARN, ring[2])
				_quad(_ring(x, z, r - float(ring[1]), a0, 0.12), _ring(x, z, r, a0, 0.12),
						_ring(x, z, r - float(ring[1]), a1, 0.12), _ring(x, z, r, a1, 0.12), col, col, col, col)
			_quad(_ring(x, z, 0.0, a0, 0.11), _ring(x, z, 2.2, a0, 0.11), _ring(x, z, 0.0, a1, 0.11), _ring(x, z, 2.2, a1, 0.11),
					_a(WARN, 0.0), _a(WARN, 0.22 * u), _a(WARN, 0.0), _a(WARN, 0.22 * u))
		return t < time)


## un fulmine dal cielo, coi rami
func strike(x: float, z: float, delay := 0.0) -> void:
	var seed_ := _rng.randi()
	_add(delay + 0.32, func(t: float, e: Dictionary) -> bool:
		var u := t - delay
		if u < 0.0:
			return true
		var fade := clampf(1.0 - u / 0.32, 0.0, 1.0)
		_rng.seed = seed_ + int(u * 22.0)
		var top := _pt(x + _rng.randf_range(-1.5, 1.5), 11.0, z)
		var foot := _pt(x, 0.1, z)
		_zap(top, foot, 1.3, 0.09, fade, 13)
		for i in 3:
			var from := top.lerp(foot, _rng.randf_range(0.25, 0.75))
			_zap(from, from + play.sk.cam.global_transform.basis.x * _rng.randf_range(-2.0, 2.0) + Vector3(0, _rng.randf_range(-2.2, -0.5), 0), 0.4, 0.06, fade * 0.7)
		_rng.randomize()
		_light(e, x, z, 1.5, 5.0 * fade)
		return u < 0.32, true)


# ------------------------------------------------------------------ i mattoni
func _add(dur: float, draw: Callable, lit := false) -> void:
	var mesh := ImmediateMesh.new()
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = W3DFx.glow_mat()
	node.extra_cull_margin = 60.0
	play.sk.vp.add_child(node)
	play.nodes.append(node)
	var e := {"t": 0.0, "dur": dur, "draw": draw, "mesh": mesh, "node": node, "light": null}
	if lit:
		var l := OmniLight3D.new()
		l.light_color = GREEN
		l.omni_range = 8.0
		l.light_energy = 0.0
		node.add_child(l)
		e["light"] = l
	live.append(e)


func _light(e: Dictionary, x: float, z: float, up: float, energy: float) -> void:
	var l: OmniLight3D = e["light"]
	l.position = play.node_pos(x, up, -z - 0.6)
	l.light_energy = energy


## un punto del mondo, senza la quota del suolo (la mette lo shader)
func _pt(x: float, up: float, z: float) -> Vector3:
	var c := play.cell(x) + play.road.heading(x * Game.TS).orthogonal() * -z
	return Vector3(c.x, up, c.y)


## un punto dell'ellisse dell'onda d'urto: larga lungo la via, schiacciata in profondita' come il suo colpo
func _ring(x: float, z: float, r: float, a: float, up: float) -> Vector3:
	return _pt(x + cos(a) * r, up, z + sin(a) * r / 2.2)


static func _a(col: Color, alpha: float) -> Color:
	return Color(col.r, col.g, col.b, clampf(alpha, 0.0, 1.0))


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	_v.append_array(PackedVector3Array([a, b, c, b, d, c]))
	_c.append_array(PackedColorArray([ca, cb, cc, cb, cd, cc]))


## una mezzaluna in piedi, col filo avanti e la coda che svanisce
func _crescent(x: float, z: float, way: float, tall: float, thick: float, fade: float) -> void:
	var n := 14
	var front: Array = []
	var rear: Array = []
	for i in n + 1:
		var u := float(i) / n
		var belly := sin(PI * u)
		var front_x := x + way * (0.9 * belly - 0.4)
		front.append(_pt(front_x, 0.1 + tall * u, z))
		rear.append(_pt(front_x - way * (0.08 + thick * 1.6 * belly), 0.1 + tall * u, z))
	for i in n:
		_quad(rear[i], front[i], rear[i + 1], front[i + 1], _a(GREEN, 0.0), _a(CORE, fade), _a(GREEN, 0.0), _a(CORE, fade))
		var lip0: Vector3 = front[i] + (front[i] - rear[i]).normalized() * 0.12
		var lip1: Vector3 = front[i + 1] + (front[i + 1] - rear[i + 1]).normalized() * 0.12
		_quad(front[i], lip0, front[i + 1], lip1, _a(CORE, fade), _a(GREEN, 0.0), _a(CORE, fade), _a(GREEN, 0.0))


## una direzione sul piano di chi guarda
func _face(a: float) -> Vector3:
	var b: Basis = play.sk.cam.global_transform.basis
	return b.x * cos(a) + b.y * sin(a)


## un anello in piedi, di faccia a chi guarda
func _circle(at: Vector3, r: float, thick: float, col: Color) -> void:
	var n := 24
	var right: Vector3 = play.sk.cam.global_transform.basis.x
	var up: Vector3 = play.sk.cam.global_transform.basis.y
	for i in n:
		var d0 := right * cos(TAU * i / n) + up * sin(TAU * i / n)
		var d1 := right * cos(TAU * (i + 1) / n) + up * sin(TAU * (i + 1) / n)
		_quad(at + d0 * (r - thick), at + d0 * (r + thick), at + d1 * (r - thick), at + d1 * (r + thick),
				_a(col, 0.0), col, _a(col, 0.0), col)


## una saetta spezzata fra due punti: filo bianco dentro, alone verde attorno
func _zap(from: Vector3, to: Vector3, jag: float, width: float, fade: float, n := 7) -> void:
	var look: Vector3 = play.sk.cam.global_transform.basis.z
	var side := (to - from).cross(look).normalized()
	var prev := from
	for i in range(1, n + 1):
		var p := from.lerp(to, float(i) / n)
		if i < n:
			p += side * _rng.randf_range(-jag, jag) * 0.7
		var s := (p - prev).cross(look).normalized()
		for layer in [[width * 3.0, _a(GREEN, 0.35 * fade)], [width, _a(CORE, fade)]]:
			var w: Vector3 = s * float(layer[0])
			var col: Color = layer[1]
			_quad(prev - w, prev + w, p - w, p + w, col, col, col, col)
		prev = p
