extends RefCounted
## LO SCENARIO DELLA VETTA: lastre sconnesse con fughe, crepe, muschio e il vecchio rosone di bronzo; merli rotti con
## le macerie; pinnacoli, travi, una campana caduta, catene, candele e ossa; bracieri con la fiamma; il fusto con
## mensole, finestre accese ed edera; sotto, il bosco e il villaggio nella foschia. Pietra e legno sono i materiali
## della torre (ClimbSet), le figure piccole quelli di tutto il gioco.

const V := ClimbSet.V
const DEPTH := -300.0          # dove stanno il bosco e il villaggio, sotto il tetto

var t                          # ClimbTower
var node: Node3D
var stone := ClimbSet.Mesher.new()
var wood := ClimbSet.Mesher.new()
var small := ClimbSet.Mesher.new()      # cio' che brilla o ha il materiale delle figure
var rng := RandomNumberGenerator.new()
var flames: Array = []         # {node, x, y, z, ph}
var clouds: Array = []         # [nodo, x, velocita', y, z]
var crows: Array = []


func _init(tower, parent: Node3D) -> void:
	t = tower
	node = Node3D.new()
	node.name = "Scenario"
	parent.add_child(node)
	rng.seed = 4231
	_floor()
	_rose()
	_parapet()
	_posts()
	_litter()
	_pinnacles()
	_shaft()
	_braziers()
	_commit(stone, t.set_builder.wall_mat)
	_commit(wood, t.set_builder.wood_mat)
	_commit(small, t.fig_mat)
	_below()
	_sky()
	_no_shadows(node)


## lo scenario non fa ombra: di notte non si vede, e ridisegnarlo per ogni luce costava un milione di triangoli
func _no_shadows(root: Node) -> void:
	if root is GeometryInstance3D:
		(root as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in root.get_children():
		_no_shadows(child)


func _commit(m: ClimbSet.Mesher, material: Material) -> void:
	var mesh := m.mesh()
	if mesh == null:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	node.add_child(mi)


func _box(m: ClimbSet.Mesher, at: Vector3, size: Vector3, col: Color, yaw := 0.0, roll := 0.0, pitch := 0.0) -> void:
	m.box(at, Basis.from_euler(Vector3(pitch, yaw, roll)), size, col)


func _rock(k := 1.0) -> Color:
	return ClimbSet.tone(ClimbSet.STONES[rng.randi() % ClimbSet.STONES.size()], k * rng.randf_range(0.86, 1.16))


## un segmento da un punto all'altro
func _beam(m: ClimbSet.Mesher, a: Vector3, b: Vector3, wide: float, col: Color) -> void:
	var d := b - a
	var y := d.normalized()
	var x := y.cross(Vector3.BACK)
	if x.length() < 0.2:
		x = Vector3.RIGHT
	x = x.normalized()
	m.box((a + b) * 0.5, Basis(x, y, x.cross(y)), Vector3(wide, d.length(), wide), col)


# ------------------------------------------------------------------ il pavimento
func _floor() -> void:
	_box(stone, Vector3(0, -7.0, 3.0), Vector3(232.0, 8.0, 184.0), Color(0.075, 0.065, 0.09))      # il fondo delle fughe
	var z := -87.0
	while z < 92.0:
		var deep := minf(rng.randf_range(13.0, 24.0), 93.0 - z)
		var x := -114.0 - rng.randf_range(0.0, 10.0)
		while x < 114.0:
			var wide := rng.randf_range(14.0, 34.0)
			var x0 := maxf(-114.0, x)
			var x1 := minf(114.0, x + wide)
			x += wide
			if x1 - x0 < 5.0:
				continue
			var top := -rng.randf_range(0.0, 1.1) - (1.6 if rng.randf() < 0.06 else 0.0)
			var moss := absf(x0 + x1) * 0.5 > 80.0 and rng.randf() < 0.18
			var col := _rock(rng.randf_range(0.98, 1.34))
			var at := Vector3((x0 + x1) * 0.5, top - 2.6, z + deep * 0.5)
			var tilt := rng.randf_range(-0.012, 0.012)
			_box(stone, at, Vector3(x1 - x0 - 1.1, 4.0, deep - 1.1), col * 0.78, 0.0, tilt)
			# lo smusso: la faccia di sopra e' piu' stretta e piu' chiara
			_box(stone, at + Vector3(rng.randf_range(-0.4, 0.4), 1.9, rng.randf_range(-0.4, 0.4)), Vector3(x1 - x0 - 3.0, 0.9, deep - 3.0), col.lerp(Color(0.1, 0.17, 0.09), 0.55) if moss else col, rng.randf_range(-0.025, 0.025), tilt)
			for chip in rng.randi_range(0, 2):       # angoli scheggiati
				var cx := x0 + 2.0 if rng.randf() < 0.5 else x1 - 2.0
				var cz := z + 2.0 if rng.randf() < 0.5 else z + deep - 2.0
				_box(stone, Vector3(cx, top + 0.1, cz), Vector3(rng.randf_range(2.0, 4.6), 0.35, rng.randf_range(1.4, 3.2)), Color(0.095, 0.085, 0.11), rng.randf() * 3.1)
			if rng.randf() < 0.2:
				_crack(Vector2(rng.randf_range(x0 + 3.0, x1 - 3.0), z + 2.0), rng.randf_range(PI * 0.2, PI * 0.8), rng.randi_range(4, 11))
		z += deep
	# il muschio, a chiazze: fitto lungo i merli, rado in mezzo
	for patch in 46:
		var side := patch < 30
		var at2 := Vector2((106.0 - absf(rng.randfn(0.0, 11.0))) * (1.0 if rng.randf() < 0.5 else -1.0), rng.randf_range(-80.0, 86.0)) if side else Vector2(rng.randf_range(-90.0, 90.0), rng.randf_range(-70.0, 80.0))
		for leaf in rng.randi_range(12, 46) if side else rng.randi_range(5, 16):
			var q := at2 + Vector2(rng.randfn(0.0, 4.0), rng.randfn(0.0, 3.0))
			var s := rng.randf_range(0.9, 2.9)
			_box(stone, Vector3(q.x, 0.15 + rng.randf() * 0.35, q.y), Vector3(s, 0.4, s * rng.randf_range(0.6, 1.3)), ClimbSet.tone(ClimbSet.MOSS[rng.randi() % ClimbSet.MOSS.size()], rng.randf_range(0.85, 1.35)), rng.randf() * 3.1)
	for pebble in 150:
		var edge := rng.randf() < 0.72
		var p := Vector2((108.0 - absf(rng.randfn(0.0, 8.0))) * (1.0 if rng.randf() < 0.5 else -1.0), rng.randf_range(-82.0, 88.0)) if edge else Vector2(rng.randf_range(-100.0, 100.0), rng.randf_range(-82.0, 86.0))
		var s2 := rng.randf_range(0.7, 2.4)
		_box(stone, Vector3(p.x, s2 * 0.3, p.y), Vector3(s2, s2 * 0.65, s2 * rng.randf_range(0.7, 1.4)), _rock(1.25), rng.randf() * 3.1, rng.randf_range(-0.3, 0.3))


func _crack(from: Vector2, way: float, steps: int) -> void:
	var at := from
	for i in steps:
		way += rng.randf_range(-0.75, 0.75)
		var length := rng.randf_range(2.6, 5.4)
		var to := at + Vector2(cos(way), sin(way)) * length
		if absf(to.x) > 110.0 or to.y > 88.0 or to.y < -84.0:
			return
		_box(stone, Vector3((at.x + to.x) * 0.5, 0.28, (at.y + to.y) * 0.5), Vector3(length + 0.5, 0.25, lerpf(1.1, 0.4, float(i) / steps)), Color(0.07, 0.06, 0.085), -way)
		if rng.randf() < 0.14:
			_crack(to, way + 1.1, steps / 3)
		at = to


## il rosone di bronzo incassato al centro: consumato, a pezzi mancanti
func _rose() -> void:
	var centre := Vector2(0.0, 14.0)
	for ring: Array in [[46.0, 72, 4.4, 1.0], [37.0, 56, 1.7, 0.75], [13.0, 24, 2.6, 0.9]]:
		var radius: float = ring[0]
		var many: int = ring[1]
		for i in many:
			if rng.randf() < 0.1:
				continue
			var a := TAU * i / many
			var at := centre + Vector2(cos(a), sin(a)) * radius
			_box(stone, Vector3(at.x, 0.32, at.y), Vector3(TAU * radius / many - 0.7, 0.35, float(ring[2])), ClimbSet.tone("#6d5427" if rng.randf() < 0.72 else "#2f5348", float(ring[3]) * rng.randf_range(0.85, 1.15)), -a + PI * 0.5)
	for spoke in 12:
		var a2 := TAU * spoke / 12.0
		var dir := Vector2(cos(a2), sin(a2))
		var far := 36.0 if spoke % 3 == 0 else 28.0
		for seg in 6:
			var d := 15.0 + (far - 15.0) * (seg + 0.5) / 6.0
			if rng.randf() < 0.16:
				continue
			var at2 := centre + dir * d
			_box(stone, Vector3(at2.x, 0.3, at2.y), Vector3((far - 15.0) / 6.0 - 0.4, 0.3, lerpf(2.8, 0.8, seg / 5.0)), ClimbSet.tone("#5e4a24", rng.randf_range(0.85, 1.15)), -a2)
		var mark := centre + dir * 41.5
		_box(stone, Vector3(mark.x, 0.34, mark.y), Vector3(2.6, 0.3, 2.6), ClimbSet.tone("#7c6230", 1.0), -a2 + PI * 0.25)
	_box(stone, Vector3(centre.x, 0.3, centre.y), Vector3(9.0, 0.35, 9.0), ClimbSet.tone("#4a3a1e", 1.0), PI * 0.25)


# ------------------------------------------------------------------ i merli
func _parapet() -> void:
	for side: float in [-1.0, 1.0]:
		var x := side * 116.0
		var z := -86.0
		while z < 88.0:          # il corso basso, con il suo cappello
			var run := rng.randf_range(9.0, 17.0)
			_box(stone, Vector3(x, 3.4, z + run * 0.5), Vector3(11.0, 7.0, run - 0.9), _rock(1.12))
			_box(stone, Vector3(x - side * 0.8, 7.6, z + run * 0.5), Vector3(13.0, 1.8, run - 1.4), _rock(1.35), rng.randf_range(-0.04, 0.04))
			z += run
		for n in 6:
			var cz := -70.0 + n * 28.0
			var broken := (n + (2 if side > 0.0 else 0)) % 3 == 1
			var courses := rng.randi_range(0, 1) if broken else 3
			for c in courses:
				var split := rng.randf_range(-3.0, 3.0)
				for half: Array in [[-7.6, split], [split, 7.6]]:
					var long: float = half[1] - half[0]
					_box(stone, Vector3(x + rng.randf_range(-0.5, 0.5), 12.0 + c * 6.2, cz + (half[0] + half[1]) * 0.5), Vector3(10.5, 5.7, long - 0.7), _rock(1.1), rng.randf_range(-0.03, 0.03))
			if broken:
				for r in 14:       # le macerie cadute all'interno
					var s := rng.randf_range(2.0, 7.0)
					_box(stone, Vector3(x - side * rng.randf_range(4.0, 20.0), s * 0.3, cz + rng.randf_range(-12.0, 12.0)), Vector3(s, s * 0.6, s * rng.randf_range(0.7, 1.5)), _rock(1.18),
							rng.randf() * 3.1, rng.randf_range(-0.35, 0.35), rng.randf_range(-0.25, 0.25))
			else:
				_box(stone, Vector3(x, 12.0 + courses * 6.2 - 1.4, cz), Vector3(13.0, 2.4, 18.0), _rock(1.4))
				_box(stone, Vector3(x, 12.0 + courses * 6.2 + 1.2, cz), Vector3(8.0, 3.0, 11.0), _rock(1.2))


## gli ancoraggi delle catene, bassi e negli angoli (non devono stare sulla strada delle braccia), e il castello della
## campana grande, piu' in fuori
func _posts() -> void:
	var brown := ClimbSet.tone("#503c27", 1.0)
	var iron := Color(0.2, 0.2, 0.25)
	for side: float in [-1.0, 1.0]:
		var x := side * 110.0
		_box(stone, Vector3(x, 5.0, -77.0), Vector3(20.0, 10.0, 20.0), _rock(1.05))
		_box(stone, Vector3(x, 11.0, -77.0), Vector3(15.0, 3.0, 15.0), _rock(1.35))
		_box(wood, Vector3(x - side * 2.0, 14.0, -76.0), Vector3(7.0, 4.0, 7.0), iron)
		for k in 12:      # il grande anello murato
			var a := TAU * k / 12.0
			_box(wood, Vector3(x - side * 2.0 + cos(a) * 5.2, 17.5 + sin(a) * 5.2, -76.0), Vector3(3.0, 1.9, 2.2), Color(0.34, 0.33, 0.4), 0.0, a + PI * 0.5)
		for rivet: float in [-7.0, 7.0]:
			_box(wood, Vector3(x + rivet, 7.0, -66.6), Vector3(2.0, 2.0, 1.0), Color(0.45, 0.42, 0.35))
	_box(wood, Vector3(160.0, 94.0, -66.0), Vector3(48.0, 6.5, 9.0), brown)
	_box(wood, Vector3(160.0, 99.0, -66.0), Vector3(30.0, 4.0, 7.0), brown * 0.9)
	for x2: float in [142.0, 178.0]:
		_box(wood, Vector3(x2, 28.0, -68.0), Vector3(6.4, 134.0, 6.4), brown * 0.95)
		for y2: float in [-6.0, 46.0, 88.0]:
			_box(wood, Vector3(x2, y2, -68.0), Vector3(7.8, 2.2, 7.8), iron)
	_beam(wood, Vector3(142.0, 66.0, -68.0), Vector3(155.0, 92.0, -68.0), 3.4, brown * 0.85)
	_beam(wood, Vector3(178.0, 66.0, -68.0), Vector3(165.0, 92.0, -68.0), 3.4, brown * 0.85)
	# la mensola di pietra che regge il castello, fuori dal tetto
	_box(stone, Vector3(150.0, -42.0, -70.0), Vector3(66.0, 10.0, 22.0), _rock(1.0))
	_beam(stone, Vector3(172.0, -46.0, -70.0), Vector3(122.0, -96.0, -70.0), 11.0, _rock(0.8))


# ------------------------------------------------------------------ cio' che e' rimasto sul tetto (ai bordi: in mezzo si combatte)
func _litter() -> void:
	var fallen := MeshInstance3D.new()       # una campana caduta, coricata e crepata
	fallen.mesh = t._bell_mesh("#7d6130")
	fallen.material_override = t.fig_mat
	node.add_child(fallen)
	fallen.position = Vector3(-96.0, 9.0, 40.0) * V
	fallen.rotation = Vector3(0.3, 0.7, 1.42)
	fallen.scale = Vector3.ONE * 1.75
	for beam_row: Array in [[Vector3(98, 3, -30), Vector3(104, 5, 18), 5.0], [Vector3(-104, 2.4, -52), Vector3(-82, 2.4, -34), 4.0], [Vector3(92, 2, 44), Vector3(106, 9, 58), 3.4]]:
		_beam(wood, beam_row[0], beam_row[1], beam_row[2], ClimbSet.tone("#453021", 1.15))
	for coil: Vector2 in [Vector2(99.0, -54.0), Vector2(-100.0, 8.0)]:       # catene arrotolate
		for i in 40:
			var a := i * 0.55
			var radius := 9.0 - i * 0.17
			_box(wood, Vector3(coil.x + cos(a) * radius, 1.2 + i * 0.06, coil.y + sin(a) * radius), Vector3(3.6, 1.2 if i % 2 else 2.4, 1.6), Color(0.28, 0.28, 0.34), -a + PI * 0.5)
	for heap: Vector2 in [Vector2(-101.0, -18.0), Vector2(102.0, 30.0), Vector2(-98.0, 70.0)]:       # ossa
		for b in 12:
			var q := heap + Vector2(rng.randfn(0.0, 5.0), rng.randfn(0.0, 4.0))
			_box(small, Vector3(q.x, 1.0 + rng.randf(), q.y), Vector3(rng.randf_range(3.0, 7.0), 1.1, 1.1), ClimbSet.tone("#9d9478", rng.randf_range(0.8, 1.1)), rng.randf() * 3.1)
		_box(small, Vector3(heap.x, 3.4, heap.y), Vector3(5.0, 4.4, 4.6), ClimbSet.tone("#aaa084", 1.0), rng.randf() * 3.1)
		for eye: float in [-1.2, 1.2]:
			_box(small, Vector3(heap.x + eye, 3.8, heap.y + 2.4), Vector3(1.2, 1.2, 0.5), Color(0.04, 0.03, 0.04))
	for group: Vector2 in [Vector2(-103.0, -62.0), Vector2(104.0, -8.0), Vector2(-104.0, 52.0), Vector2(100.0, 74.0), Vector2(70.0, -66.0), Vector2(-66.0, -68.0)]:
		for c in rng.randi_range(4, 8):          # candele consumate, con la fiammella
			var q2 := group + Vector2(rng.randfn(0.0, 3.2), rng.randfn(0.0, 2.6))
			var tall := rng.randf_range(2.0, 7.5)
			_box(small, Vector3(q2.x, tall * 0.5, q2.y), Vector3(1.6, tall, 1.6), ClimbSet.tone("#c9bb92", rng.randf_range(0.75, 1.05)))
			_box(small, Vector3(q2.x, 0.5, q2.y), Vector3(2.8, 0.5, 2.6), ClimbSet.tone("#b3a57e", 0.8), rng.randf() * 3.1)
			if rng.randf() < 0.75:
				_box(small, Vector3(q2.x, tall + 1.4, q2.y), Vector3(0.9, 2.2, 0.9), Color(1.0, 0.7, 0.25, 0.1))


## due pinnacoli ai lati, uno intero e uno spezzato: danno profondita' e incorniciano il custode
func _pinnacles() -> void:
	for row: Array in [[-176.0, -100.0, 17, true], [196.0, -150.0, 11, false], [-232.0, -190.0, 9, false]]:
		var x: float = row[0]
		var z: float = row[1]
		var courses: int = row[2]
		var wide := 28.0
		var y := -130.0
		for c in courses + 6:
			var w := wide - maxf(0.0, c - courses) * 1.2
			_box(stone, Vector3(x + rng.randf_range(-0.6, 0.6), y, z), Vector3(w, 12.4, w * 0.9), _rock(0.78), rng.randf_range(-0.02, 0.02))
			if c % 5 == 3:
				_box(stone, Vector3(x, y + 6.4, z), Vector3(w + 6.0, 2.4, w * 0.9 + 6.0), _rock(0.95))
			if c % 6 == 4 and c > 6:
				var lit := rng.randf() < 0.5
				_box(small, Vector3(x, y, z + w * 0.46), Vector3(5.0, 9.0, 1.0), Color(1.0, 0.68, 0.28, 0.2) if lit else Color(0.02, 0.015, 0.03))
				_box(stone, Vector3(x, y + 5.6, z + w * 0.48), Vector3(8.0, 2.0, 2.0), _rock(1.1))
			y += 12.0
		if bool(row[3]):         # la guglia
			for k in 9:
				_box(stone, Vector3(x, y + k * 6.0, z), Vector3(22.0 - k * 2.3, 6.4, 20.0 - k * 2.1), _rock(0.62), PI * 0.25 if k % 2 else 0.0)
			_box(wood, Vector3(x, y + 60.0, z), Vector3(1.4, 16.0, 1.4), Color(0.16, 0.15, 0.18))
			_box(wood, Vector3(x, y + 63.0, z), Vector3(8.0, 1.4, 1.4), Color(0.16, 0.15, 0.18))
		else:                    # la cima spezzata
			for j in 9:
				var s := rng.randf_range(4.0, 11.0)
				_box(stone, Vector3(x + rng.randf_range(-10.0, 10.0), y - 6.0 + rng.randf_range(0.0, 12.0), z + rng.randf_range(-8.0, 8.0)), Vector3(s, s * rng.randf_range(0.8, 2.0), s), _rock(0.75), 0.0, rng.randf_range(-0.3, 0.3))


## il fusto sotto il tetto: corsi di pietra, cornice con le mensole, finestre accese ed edera che scende
func _shaft() -> void:
	for row in 20:
		var y := -14.0 - row * 14.0
		var shade := maxf(0.35, 1.05 - row * 0.05)
		for i in 15:
			var wide := 15.8
			for z: float in [93.0, -88.0]:
				_box(stone, Vector3(-117.0 + i * 16.4 + (8.0 if row % 2 else 3.0), y, z + rng.randf_range(-0.8, 0.8)), Vector3(wide, 13.2, 8.0), _rock(shade))
		for j in 11:
			for x: float in [-118.0, 118.0]:
				_box(stone, Vector3(x + rng.randf_range(-0.8, 0.8), y, -80.0 + j * 16.6 + (6.0 if row % 2 else 0.0)), Vector3(8.0, 13.2, 15.8), _rock(shade * 0.94))
	_box(stone, Vector3(0, -150.0, 3.0), Vector3(228.0, 276.0, 178.0), Color(0.045, 0.04, 0.06))
	_box(stone, Vector3(0, -7.0, 96.0), Vector3(240.0, 5.0, 10.0), _rock(1.2))
	for k in 17:
		var bx := -112.0 + k * 14.0
		_box(stone, Vector3(bx, -13.0, 95.0), Vector3(5.0, 8.0, 9.0), _rock(0.95))
		_box(stone, Vector3(bx, -19.0, 92.5), Vector3(4.0, 5.0, 5.0), _rock(0.8))
	for side: float in [-1.0, 1.0]:
		_box(stone, Vector3(side * 122.0, -7.0, 3.0), Vector3(10.0, 5.0, 190.0), _rock(1.2))
		for m in 12:
			_box(stone, Vector3(side * 121.0, -14.0, -76.0 + m * 15.0), Vector3(9.0, 9.0, 5.0), _rock(0.9))
		for w in 4:
			var wy := -62.0 - (w % 2) * 56.0
			var wz := -52.0 + w * 34.0
			_box(small, Vector3(side * 123.0, wy, wz), Vector3(1.0, 22.0, 11.0), Color(1.0, 0.66, 0.26, 0.2) if (w + int(side)) % 2 == 0 else Color(0.02, 0.015, 0.03))
			_box(stone, Vector3(side * 123.5, wy + 13.0, wz), Vector3(3.0, 4.0, 15.0), _rock(1.1))
	# edera: ciocche che pendono dall'orlo, davanti e ai lati
	for v in 54:
		var front := v < 22
		var x0 := rng.randf_range(-112.0, 112.0) if front else (123.5 if v % 2 else -123.5)
		var z0 := 97.5 if front else rng.randf_range(-82.0, 86.0)
		var y0 := -5.0
		for s in rng.randi_range(5, 28):
			x0 += rng.randf_range(-2.2, 2.2) if front else 0.0
			z0 += 0.0 if front else rng.randf_range(-2.2, 2.2)
			y0 -= rng.randf_range(2.0, 4.0)
			for leaf in rng.randi_range(1, 3):
				var col: Color = ClimbSet.LEAVES[rng.randi() % ClimbSet.LEAVES.size()] * 1.15
				var off := Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-2.0, 2.0))
				_box(stone, Vector3(x0 + (off.x if front else rng.randf_range(-0.6, 0.6)), y0 + off.y, z0 + (rng.randf_range(-0.6, 0.6) if front else off.x)),
						Vector3(2.8, 2.4, 0.9) if front else Vector3(0.9, 2.4, 2.8), col, 0.0, rng.randf() * 3.1 if front else 0.0)


func _braziers() -> void:
	var iron := Color(0.17, 0.165, 0.2)
	for x: float in [-98.0, 98.0]:
		for leg in 3:
			var a := TAU * leg / 3.0
			_beam(wood, Vector3(x + cos(a) * 8.0, 0.5, 66.0 + sin(a) * 8.0), Vector3(x + cos(a) * 3.0, 11.0, 66.0 + sin(a) * 3.0), 1.6, iron)
		_box(wood, Vector3(x, 11.5, 66.0), Vector3(9.0, 2.0, 9.0), iron)
		for k in 14:
			var a2 := TAU * k / 14.0
			_box(wood, Vector3(x + cos(a2) * 7.0, 15.5, 66.0 + sin(a2) * 7.0), Vector3(3.4, 7.0, 1.4), iron * 1.15, -a2 + PI * 0.5, 0.0, 0.2)
			_box(wood, Vector3(x + cos(a2) * 7.6, 19.2, 66.0 + sin(a2) * 7.6), Vector3(3.6, 1.4, 1.8), iron * 1.5, -a2 + PI * 0.5)
		for ember in 16:
			_box(small, Vector3(x + rng.randfn(0.0, 2.6), 15.5 + rng.randf() * 2.0, 66.0 + rng.randfn(0.0, 2.6)), Vector3.ONE * rng.randf_range(1.2, 2.6),
					Color(1.0, 0.35, 0.06, 0.2) if ember % 3 else Color(0.12, 0.06, 0.04))
		for f in 34:
			var bit := Node3D.new()
			node.add_child(bit)
			var hot := f % 4
			t._part(bit, Vector3.ZERO, Vector3.ONE * 2.2, [Color(1.0, 0.34, 0.05, 0.08), Color(1.0, 0.52, 0.1, 0.07), Color(1.0, 0.72, 0.2, 0.06), Color(1.0, 0.9, 0.5, 0.05)][hot])
			flames.append({"node": bit, "x": x, "z": 66.0, "ph": rng.randf(), "dx": rng.randfn(0.0, 3.4 - hot * 0.7), "dz": rng.randfn(0.0, 3.0 - hot * 0.6), "v": rng.randf_range(0.9, 1.7), "tall": 11.0 + hot * 4.0})


# ------------------------------------------------------------------ sotto: il bosco e il villaggio, lontani
func _flat_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	return m


func _below() -> void:
	var far := ClimbSet.Mesher.new()
	var ground := Color(0.035, 0.055, 0.08)
	for gx in range(-9, 9):
		for gz in range(-12, 2):
			var k := clampf(1.0 + gz * 0.055, 0.35, 1.0)
			_box(far, Vector3(gx * 150.0 + 75.0, DEPTH - 6.0 - ClimbSet.hash3(gx, gz) * 5.0, gz * 120.0), Vector3(152.0, 4.0, 122.0), ground * (0.8 + 0.35 * ClimbSet.hash3(gz, gx)) * (1.0 + (1.0 - k) * 0.7))
	var town := Vector2(300.0, -560.0)
	for i in 1500:
		var at := Vector2(rng.randf_range(-1150.0, 1150.0), rng.randf_range(-1300.0, 40.0))
		if absf(at.x) < 150.0 and at.y > -130.0 or at.distance_to(town) < 120.0:
			continue
		var away := clampf(-at.y / 1300.0, 0.0, 1.0)      # i lontani schiariscono nella foschia
		var tint := Color(0.025, 0.06, 0.075).lerp(Color(0.085, 0.12, 0.2), away) * rng.randf_range(0.82, 1.2)
		var high := rng.randf_range(24.0, 62.0)
		for tier in 3:
			var w := high * (0.42 - tier * 0.11)
			_pine_tier(far, Vector3(at.x, DEPTH + high * (0.16 + tier * 0.24), at.y), w, high * 0.46, tint * (1.0 + tier * 0.12))
	for h in 34:
		var at2 := town + Vector2(rng.randfn(0.0, 52.0), rng.randfn(0.0, 44.0))
		var w2 := rng.randf_range(18.0, 34.0)
		var yaw := rng.randf() * PI
		_box(far, Vector3(at2.x, DEPTH + 8.0, at2.y), Vector3(w2, 16.0, w2 * 0.7), Color(0.085, 0.08, 0.11), yaw)
		_pine_tier(far, Vector3(at2.x, DEPTH + 16.0, at2.y), w2 * 0.74, 17.0, Color(0.13, 0.07, 0.08))
		for lamp in rng.randi_range(0, 2):
			_box(far, Vector3(at2.x + rng.randf_range(-w2, w2) * 0.4, DEPTH + 7.0, at2.y + w2 * 0.38 + 2.0), Vector3(4.2, 5.4, 1.0), Color(1.0, 0.68, 0.3) * rng.randf_range(0.75, 1.0))
	_commit(far, _flat_material())


## un piano di abete (o un tetto): piramide a cinque facce, le facce di destra prendono la luna
func _pine_tier(m: ClimbSet.Mesher, base: Vector3, radius: float, high: float, col: Color) -> void:
	var tip := (base + Vector3(0, high, 0)) * V
	for k in 5:
		var a := TAU * k / 5.0
		var b := TAU * (k + 1) / 5.0
		var shade := 0.72 + 0.5 * maxf(0.0, cos((a + b) * 0.5))
		m.tri((base + Vector3(cos(a) * radius, 0, sin(a) * radius)) * V, (base + Vector3(cos(b) * radius, 0, sin(b) * radius)) * V, tip, Color(col.r * shade, col.g * shade, col.b * shade))


func _sky() -> void:
	var stars := ClimbSet.Mesher.new()
	for i in 360:
		var at := Vector3(rng.randf_range(-1300.0, 1300.0), rng.randf_range(-40.0, 560.0), -1380.0)
		var s := rng.randf_range(2.2, 5.0) * (1.8 if rng.randf() < 0.04 else 1.0)
		var k := rng.randf_range(0.3, 1.0)
		_box(stars, at, Vector3(s, s, 1.0), Color(0.62 * k, 0.7 * k, 0.95 * k))
	_commit(stars, _flat_material())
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
