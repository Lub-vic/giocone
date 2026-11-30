class_name ChaseModels
extends RefCounted
## Gli oggetti dell'inseguimento (stile del gioco, W3DBuilder): il travestimento del Carro d'Argento, pezzo per pezzo,
## la catapulta, il masso e la barricata. Misure in celle; il carro guarda verso +Z come la sua carrozzeria.

const WOOD := ["#6e4c32", "#7c5838", "#5c402c", "#86633f"]
const IRON := "#3a3a44"
const RAG := ["#6a5a46", "#4e4a3c", "#5e3c34"]

## i pezzi nell'ordine in cui si staccano: l'ultimo (la prua) cade solo all'arrivo
const PIECES := ["poppa", "ruote_sx", "fianco_dx", "occhio_dx", "tetto", "ruote_dx", "fianco_sx", "cofano", "occhio_sx", "prua"]


static func _c(hex: String, k := 1.0) -> Color:
	var col := Color.html(hex)
	return Color(col.r * k, col.g * k, col.b * k)


static func _b(b: W3DBuilder, at: Vector3, size: Vector3, col: Color, turn := Basis.IDENTITY) -> void:
	b.box(Transform3D(turn, at), size, col, 0.05, 0)


## il centro di ogni pezzo nel carro: la mesh e' costruita attorno a quel punto, cosi' cadendo ruota su se stessa
static func piece_center(name: String) -> Vector3:
	return {"poppa": Vector3(0, 0.95, -2.12), "ruote_sx": Vector3(-1.36, 0.5, 0), "ruote_dx": Vector3(1.36, 0.5, 0),
			"fianco_sx": Vector3(-1.08, 1.12, -0.25), "fianco_dx": Vector3(1.08, 1.12, -0.25), "occhio_sx": Vector3(-0.6, 0.8, 2.06),
			"occhio_dx": Vector3(0.6, 0.8, 2.06), "cofano": Vector3(0, 1.16, 1.3), "tetto": Vector3(0, 1.75, -0.4), "prua": Vector3(0, 0.55, 2.28)}[name]


static func piece(name: String) -> ArrayMesh:
	var b := W3DBuilder.new()
	var r := RandomNumberGenerator.new()
	r.seed = hash(name)
	var wood := func() -> Color: return ChaseModels._c(WOOD[r.randi() % WOOD.size()], r.randf_range(0.85, 1.1))
	var iron := _c(IRON)
	match name:
		"fianco_sx", "fianco_dx":
			var out := -1.0 if name == "fianco_sx" else 1.0
			for i in 8:      # le assi verticali, di altezze diverse: coprono portiera e finestrini
				var z := -1.12 + i * 0.32
				var h := r.randf_range(0.95, 1.25)
				_b(b, Vector3(out * r.randf_range(0.0, 0.05), (h - 1.1) * 0.5, z), Vector3(0.12, h, 0.29), wood.call(), Basis(Vector3.RIGHT, r.randf_range(-0.07, 0.07)))
			for y: float in [-0.32, 0.3]:      # le reggette di ferro con le borchie
				_b(b, Vector3(out * 0.09, y, 0), Vector3(0.05, 0.11, 2.6), iron)
				for k in 6:
					_b(b, Vector3(out * 0.13, y, -1.05 + k * 0.42), Vector3(0.05, 0.08, 0.08), _c("#7a7a88"))
			for k2 in 9:      # la catena che pende
				var s := k2 / 8.0
				_b(b, Vector3(out * 0.15, 0.24 - sin(s * PI) * 0.42, -1.0 + s * 2.0), Vector3(0.05, 0.09, 0.16 if k2 % 2 == 0 else 0.07), _c("#5a5a66"))
		"ruote_sx", "ruote_dx":
			var out2 := -1.0 if name == "ruote_sx" else 1.0
			for z2: float in [-1.28, 1.28]:      # le ruote di legno, piene, davanti a quelle di gomma
				var lay := Basis(Vector3.FORWARD, PI * 0.5)
				b.cyl(Transform3D(lay, Vector3(-0.06, 0.0, z2)), 0.58, 0.58, 0.12, 12, _c("#5c402c"), 0.05)
				for k3 in 4:
					_b(b, Vector3(out2 * 0.08, 0.0, z2), Vector3(0.05, 1.0, 0.1), _c("#86633f"), Basis(Vector3.RIGHT, k3 * PI * 0.25))
				_b(b, Vector3(out2 * 0.13, 0.0, z2), Vector3(0.08, 0.22, 0.22), iron)
				for k4 in 12:
					var a := TAU * k4 / 12.0
					_b(b, Vector3(out2 * 0.04, sin(a) * 0.58, z2 + cos(a) * 0.58), Vector3(0.18, 0.1, 0.17), iron, Basis(Vector3.RIGHT, -a))
		"occhio_sx", "occhio_dx":
			for i5 in 3:      # lo scuro sul "occhio" del carro, con una fessura
				_b(b, Vector3(-0.2 + i5 * 0.2, 0.02, 0.0), Vector3(0.18, 0.44 if i5 != 1 else 0.36, 0.1), wood.call(), Basis(Vector3.FORWARD, r.randf_range(-0.12, 0.12)))
			_b(b, Vector3(0, 0.12, 0.07), Vector3(0.64, 0.07, 0.04), iron)
			_b(b, Vector3(0, -0.13, 0.07), Vector3(0.6, 0.07, 0.04), iron, Basis(Vector3.FORWARD, 0.14))
		"cofano":
			for i6 in 6:
				_b(b, Vector3(-0.72 + i6 * 0.29, r.randf_range(-0.02, 0.03), r.randf_range(-0.07, 0.07)), Vector3(0.26, 0.08, r.randf_range(1.05, 1.35)), wood.call(), Basis(Vector3.RIGHT, 0.1))
			_b(b, Vector3(0.22, 0.07, -0.1), Vector3(0.95, 0.06, 0.75), _c(RAG[0]), Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, 0.1))
			_b(b, Vector3(0, 0.1, 0.35), Vector3(1.85, 0.05, 0.1), iron, Basis(Vector3.RIGHT, 0.1))
		"tetto":
			for i7 in 5:      # i teli rattoppati sul tettuccio, con i fagotti e i pali storti
				var x := -0.62 + i7 * 0.31
				_b(b, Vector3(x, 0.0 + r.randf_range(-0.03, 0.06), r.randf_range(-0.1, 0.1)), Vector3(0.36, 0.1, r.randf_range(1.5, 1.95)), _c(RAG[i7 % 3], r.randf_range(0.85, 1.1)), Basis(Vector3.FORWARD, x * 0.22))
			b.blob(Vector3(-0.3, 0.2, -0.45), Vector3(0.34, 0.22, 0.42), _c(RAG[1]), 7, 4, 0.08, 0.14)
			b.blob(Vector3(0.34, 0.18, 0.35), Vector3(0.28, 0.2, 0.3), _c(RAG[2]), 7, 4, 0.08, 0.14)
			for px: float in [-0.8, 0.8]:
				_b(b, Vector3(px, -0.1, 0.8), Vector3(0.09, 0.65, 0.09), wood.call(), Basis(Vector3.FORWARD, px * 0.3))
				_b(b, Vector3(px, -0.1, -0.85), Vector3(0.09, 0.65, 0.09), wood.call(), Basis(Vector3.FORWARD, px * 0.3))
			_b(b, Vector3(0, 0.34, -0.1), Vector3(0.08, 0.08, 1.9), wood.call())
		"poppa":
			for i8 in 6:
				_b(b, Vector3(-0.75 + i8 * 0.3, r.randf_range(-0.06, 0.06), 0), Vector3(0.27, r.randf_range(0.75, 1.0), 0.12), wood.call(), Basis(Vector3.FORWARD, r.randf_range(-0.1, 0.1)))
			_b(b, Vector3(0, 0.16, -0.08), Vector3(1.95, 0.1, 0.05), iron, Basis(Vector3.FORWARD, 0.1))
			_b(b, Vector3(0.45, -0.1, -0.1), Vector3(0.55, 0.6, 0.05), _c(RAG[0]), Basis(Vector3.FORWARD, -0.2))
		"prua":
			for y2: float in [-0.12, 0.2]:      # lo sperone di tronchi con le punte di ferro
				b.cyl(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(-1.12, y2, 0.0)), 0.16, 0.16, 2.24, 8, wood.call(), 0.05)
			for px2 in 5:
				var x2 := -0.88 + px2 * 0.44
				b.cyl(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x2, 0.04, 0.1)), 0.11, 0.0, 0.46, 6, iron, 0.05)
			for x3: float in [-0.7, 0.7]:
				_b(b, Vector3(x3, 0.04, 0.02), Vector3(0.14, 0.66, 0.34), iron)
	return b.mesh()


## la catapulta: il telaio su ruote (il braccio e' a parte e gira attorno al perno a 1.7 di altezza)
static func catapult_frame() -> ArrayMesh:
	var b := W3DBuilder.new()
	var wood := _c("#7c5838")
	var dark := _c("#5c402c")
	for x: float in [-0.85, 0.85]:
		_b(b, Vector3(x, 0.55, 0), Vector3(0.28, 0.28, 3.4), wood)
		_b(b, Vector3(x, 1.25, 0.2), Vector3(0.24, 1.35, 0.24), dark)
		_b(b, Vector3(x, 1.05, -0.45), Vector3(0.18, 1.45, 0.18), wood, Basis(Vector3.RIGHT, 0.72))
		for z: float in [-1.25, 1.25]:
			b.cyl(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(x + signf(x) * 0.2 - 0.09, 0.52, z)), 0.52, 0.52, 0.18, 10, dark, 0.06)
			_b(b, Vector3(x + signf(x) * 0.34, 0.52, z), Vector3(0.1, 0.18, 0.18), _c(IRON))
	for z2: float in [-1.5, -0.4, 1.5]:
		_b(b, Vector3(0, 0.55, z2), Vector3(1.9, 0.22, 0.24), dark)
	_b(b, Vector3(0, 1.82, 0.2), Vector3(2.1, 0.2, 0.2), _c(IRON))      # l'asse del braccio
	_b(b, Vector3(0, 1.45, 0.62), Vector3(1.9, 0.18, 0.18), wood)      # la battuta che ferma il braccio
	return b.mesh()


## il braccio, costruito attorno al perno: lungo -Z il cucchiaio, dietro il contrappeso
static func catapult_arm() -> ArrayMesh:
	var b := W3DBuilder.new()
	_b(b, Vector3(0, 0, -0.7), Vector3(0.24, 0.22, 2.7), _c("#86633f"))
	_b(b, Vector3(0, 0.02, -2.1), Vector3(0.72, 0.12, 0.62), _c("#5c402c"))
	for x: float in [-0.34, 0.34]:
		_b(b, Vector3(x, 0.14, -2.1), Vector3(0.1, 0.22, 0.62), _c("#5c402c"))
	_b(b, Vector3(0, -0.24, 0.75), Vector3(0.7, 0.55, 0.55), _c(IRON))
	return b.mesh()


static func boulder() -> ArrayMesh:
	var b := W3DBuilder.new()
	b.blob(Vector3.ZERO, Vector3(0.55, 0.5, 0.52), _c("#6a6672"), 8, 5, 0.12, 0.2)
	return b.mesh()


## la barricata: tronchi incrociati, pali aguzzi e un carretto rovesciato, larga circa 8 celle lungo X
static func barricade() -> ArrayMesh:
	var b := W3DBuilder.new()
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for i in 7:
		var x := -3.6 + i * 1.2
		var col := _c(WOOD[i % WOOD.size()], r.randf_range(0.8, 1.1))
		for s: float in [-1.0, 1.0]:
			var turn := Basis(Vector3.FORWARD, s * 0.72 + r.randf_range(-0.08, 0.08))
			_b(b, Vector3(x, 0.85, r.randf_range(-0.18, 0.18)), Vector3(0.24, 2.3, 0.24), col, turn)
			b.cyl(Transform3D(turn, Vector3(x, 0.85, 0) + turn * Vector3(0, 1.15, 0)), 0.13, 0.0, 0.4, 5, col.lightened(0.2), 0.05)
	for y: float in [0.45, 1.05]:
		b.cyl(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(-4.1, y, 0.12)), 0.2, 0.17, 8.2, 8, _c("#5c402c"), 0.07)
	_b(b, Vector3(1.4, 0.75, 0.55), Vector3(1.9, 0.18, 1.25), _c("#86633f"), Basis(Vector3.RIGHT, 1.15) * Basis(Vector3.UP, 0.2))
	b.cyl(Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(2.4, 1.15, 0.5)), 0.5, 0.5, 0.16, 10, _c("#5c402c"), 0.06)
	for k in 3:      # gli stracci appesi
		_b(b, Vector3(-2.8 + k * 2.3, 1.2, 0.34), Vector3(0.45, 0.7, 0.05), _c(RAG[k % 3]), Basis(Vector3.FORWARD, r.randf_range(-0.25, 0.25)))
	return b.mesh()
