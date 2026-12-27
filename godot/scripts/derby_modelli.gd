class_name DerbyModelli
extends RefCounted
## I modelli del derby della Cenere (casellante_derby.gd): camion, moto, i pezzi del mostro e la recinzione. Il muso guarda
## verso +Z, come le auto del villaggio (w3d_eighties.gd). Le tinte con alpha < 1 sono accese: il magenta resta a colori
## anche col filtro in bianco e nero (bn_neon.gdshader).

const MAGENTA := Color(1.0, 0.14, 0.72, 0.35)
const BIANCO := Color(1.0, 0.97, 0.88, 0.3)
const FERRO := Color(0.16, 0.17, 0.19)
const LAMIERA := Color(0.34, 0.35, 0.39)
const CEMENTO := Color(0.24, 0.24, 0.27)
const NERO := Color(0.05, 0.05, 0.06)
const GOMMA := Color(0.035, 0.035, 0.045)
const CHIARO := Color(0.72, 0.72, 0.7)

static var _fatti := {}


static func maglia(nome: String) -> ArrayMesh:
	if not _fatti.has(nome):
		var o := W3DBuilder.new()
		match nome:
			"camion":
				_camion(o)
			"moto":
				_moto(o)
			"mostro":
				_mostro(o)
			"sbarre":
				_sbarre(o)
			"motore":
				_motore(o)
			"pezzo":
				_motore(o)
			"rail":
				_rail(o)
			"lampione":
				_lampione(o)
			"palla":
				_b(o, Vector3.ZERO, Vector3(0.75, 0.75, 0.75), MAGENTA, Vector3(0.6, 0.6, 0.0))
			"anello_catena":
				_b(o, Vector3.ZERO, Vector3(0.13, 0.13, 0.4), CHIARO)
			"moneta":
				o.cyl(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), 0.28, 0.28, 0.08, 10, Color(0.85, 0.72, 0.35, 0.5), 0.0)
			"fiamma":
				for i in 9:
					_b(o, Vector3(sin(i * 2.4) * (0.42 - i * 0.035), 0.1 + i * 0.13, cos(i * 2.4) * (0.42 - i * 0.035)), Vector3.ONE * (0.27 - i * 0.02), Color(0.62, 0.55, 0.42, 0.2) if i % 3 else Color(0.35, 0.3, 0.25, 0.2), Vector3(i, i * 0.7, 0))
			"sbarra_lunga":      # un metro di sbarra a strisce, si allunga in gioco
				for i in 6:
					_b(o, Vector3(0.5 + i, 0, 0), Vector3(1.0, 0.34, 0.5), CHIARO if i % 2 == 0 else NERO)
				_b(o, Vector3(3.0, 0.22, 0), Vector3(5.8, 0.1, 0.12), MAGENTA)
		_fatti[nome] = o.mesh()
	return _fatti[nome]


## il relitto: la stessa forma, bruciata e coi fari spenti
static func relitto(sana: ArrayMesh, chiave: String) -> ArrayMesh:
	var nome := "relitto_" + chiave
	if not _fatti.has(nome):
		var out := ArrayMesh.new()
		for s in sana.get_surface_count():
			var a := sana.surface_get_arrays(s)
			var col: PackedColorArray = a[Mesh.ARRAY_COLOR]
			for i in col.size():
				var g := col[i].get_luminance() if col[i].a > 0.99 else 0.1
				col[i] = Color(0.035 + g * 0.4, 0.033 + g * 0.38, 0.035 + g * 0.38, 1.0)
			a[Mesh.ARRAY_COLOR] = col
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, sana.surface_get_format(s))
		_fatti[nome] = out
	return _fatti[nome]


static func _b(o: W3DBuilder, pos: Vector3, size: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	o.box(Transform3D(Basis.from_euler(rot), pos), size, col, 0.04 if col.a > 0.99 else 0.0, 8)


static func _ruota(o: W3DBuilder, x: float, z: float, r: float, largo: float) -> void:
	o.cyl(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(x - largo * 0.5, r, z)), r, r, largo, 12, GOMMA, 0.03)
	o.cyl(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(x - largo * 0.55, r, z)), r * 0.45, r * 0.45, largo * 1.1, 8, LAMIERA, 0.03)


static func _camion(o: W3DBuilder) -> void:
	for x: float in [-1.05, 1.05]:
		for z: float in [-2.2, -1.1, 2.2]:
			_ruota(o, x, z, 0.52, 0.42)
	_b(o, Vector3(0, 0.75, 0), Vector3(1.7, 0.3, 6.2), FERRO)
	_b(o, Vector3(0, 2.0, -0.85), Vector3(2.4, 2.3, 4.4), Color(0.4, 0.38, 0.36))
	for z: float in [-2.6, -1.5, -0.4, 0.7]:
		_b(o, Vector3(0, 2.0, z), Vector3(2.5, 2.35, 0.1), FERRO)
	_b(o, Vector3(0, 1.45, 2.35), Vector3(2.2, 1.5, 1.6), Color(0.45, 0.1, 0.08))
	_b(o, Vector3(0, 2.05, 2.9), Vector3(1.9, 0.6, 0.6), Color(0.1, 0.16, 0.2))
	_b(o, Vector3(0, 0.75, 3.25), Vector3(2.4, 0.4, 0.25), LAMIERA)


static func _moto(o: W3DBuilder) -> void:
	for z: float in [-0.75, 0.8]:
		_ruota(o, 0.0, z, 0.42, 0.22)
	_b(o, Vector3(0, 0.75, 0.05), Vector3(0.36, 0.42, 1.2), Color(0.3, 0.3, 0.34))
	_b(o, Vector3(0, 0.98, -0.45), Vector3(0.34, 0.16, 0.8), NERO)
	_b(o, Vector3(0, 1.15, 0.65), Vector3(0.95, 0.08, 0.08), LAMIERA)
	_b(o, Vector3(0, 0.95, 0.85), Vector3(0.3, 0.34, 0.2), LAMIERA)


## il casello su ruote. Il Carro d'Argento, che fa da muso, e il gabelliere si aggiungono in gioco
static func _mostro(o: W3DBuilder) -> void:
	for x: float in [-1.95, 1.95]:
		for z: float in [-3.2, -1.5, 2.9]:
			_ruota(o, x, z, 0.82, 0.62)
	_b(o, Vector3(0, 0.95, -0.4), Vector3(3.3, 0.6, 7.8), FERRO)
	# la cabina del casello, sventrata: il gabelliere esce dal tetto
	_b(o, Vector3(0, 1.95, -1.0), Vector3(3.0, 1.5, 3.3), CEMENTO)
	_b(o, Vector3(0, 2.72, -1.0), Vector3(3.3, 0.16, 3.6), LAMIERA)
	for x: float in [-1.4, 1.4]:
		for z: float in [-2.5, 0.5]:
			_b(o, Vector3(x, 3.1, z), Vector3(0.2, 0.9 + absf(z) * 0.2, 0.2), LAMIERA, Vector3(0, 0, x * 0.12))
		_b(o, Vector3(x * 1.09, 2.1, -1.0), Vector3(0.06, 0.7, 1.8), NERO)
	# i nervi di ferro che tengono il Carro
	for x: float in [-1.15, 1.15]:
		_b(o, Vector3(x, 1.9, 1.6), Vector3(0.18, 0.18, 2.4), FERRO, Vector3(0.35, 0, 0))
		_b(o, Vector3(x, 0.9, 4.3), Vector3(0.24, 0.24, 1.0), FERRO)
	# la lama
	_b(o, Vector3(0, 0.95, 4.75), Vector3(4.3, 1.3, 0.3), LAMIERA, Vector3(-0.18, 0, 0))
	for i in 6:
		_b(o, Vector3(-1.75 + i * 0.7, 0.95, 4.93), Vector3(0.32, 1.2, 0.06), NERO if i % 2 else CHIARO, Vector3(-0.18, 0, 0.35))


## una sbarra ripiegata lungo il fianco (lato +X; dall'altra parte si gira)
static func _sbarre(o: W3DBuilder) -> void:
	for i in 6:
		_b(o, Vector3(2.0, 1.75, -2.5 + i), Vector3(0.28, 0.4, 1.0), CHIARO if i % 2 == 0 else NERO)
	_b(o, Vector3(2.17, 2.02, 0), Vector3(0.1, 0.12, 5.4), MAGENTA)


## il motore del Carro, strappato dal suo posto: sta dietro, coi due scarichi
static func _motore(o: W3DBuilder) -> void:
	_b(o, Vector3(0, 0, 0), Vector3(2.5, 1.4, 1.5), LAMIERA)
	for i in 4:
		_b(o, Vector3(-0.9 + i * 0.6, 0.8, 0), Vector3(0.34, 0.4, 1.3), FERRO)
	for x: float in [-1.0, 1.0]:
		_b(o, Vector3(x, 1.4, 0.1), Vector3(0.32, 1.8, 0.32), CHIARO)
		_b(o, Vector3(x, 2.33, 0.1), Vector3(0.24, 0.08, 0.24), MAGENTA)
	_b(o, Vector3(0, 0.1, -0.78), Vector3(2.1, 0.14, 0.08), MAGENTA)


static func _rail(o: W3DBuilder) -> void:      # lungo x, l'interno e' verso -z
	_b(o, Vector3(0, 0.95, 0), Vector3(3.3, 0.5, 0.16), LAMIERA)
	_b(o, Vector3(0, 0.95, -0.1), Vector3(3.3, 0.12, 0.08), FERRO)
	_b(o, Vector3(-1.55, 0.55, 0.12), Vector3(0.2, 1.3, 0.2), FERRO)
	_b(o, Vector3(0, -1.0, 0.3), Vector3(3.35, 2.4, 0.5), CEMENTO)


static func _lampione(o: W3DBuilder) -> void:      # il braccio verso -z
	_b(o, Vector3(0, 4.2, 0), Vector3(0.24, 8.4, 0.24), FERRO)
	_b(o, Vector3(0, 8.4, -0.9), Vector3(0.16, 0.16, 1.9), FERRO)
	_b(o, Vector3(0, 8.3, -1.85), Vector3(0.9, 0.22, 0.5), FERRO)
	_b(o, Vector3(0, 8.16, -1.85), Vector3(0.7, 0.1, 0.4), BIANCO)


## il piazzale d'asfalto: un disco con le lastre, la segnaletica e il bordo; il centro e' l'origine, il piano sta a y = 0
static func piazzale(r: float) -> ArrayMesh:
	var o := W3DBuilder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2512
	var anelli := 9
	for i in anelli:
		var a := r * i / anelli
		var b := r * (i + 1) / anelli
		var n := 72      # tutti gli anelli con gli stessi spicchi, o fra l'uno e l'altro restano fessure
		var lastra := maxi(1, 12 - i)
		var t := 0.1
		for j in n:
			if j % lastra == 0:
				t = rng.randf_range(0.085, 0.125)
			var p := TAU * j / n
			var q := TAU * (j + 1) / n
			var col := Color(t, t, t * 1.08)
			o.quad(Vector3(sin(p) * a, 0, cos(p) * a), Vector3(sin(p) * b, 0, cos(p) * b), Vector3(sin(q) * b, 0, cos(q) * b), Vector3(sin(q) * a, 0, cos(q) * a), col)
	for riga: Array in [[8.0, 0.1, 24], [16.0, 0.1, 40], [r - 3.0, 0.2, 90]]:
		for j in int(riga[2]):
			if int(riga[2]) < 90 and j % 2:
				continue
			var p := TAU * j / float(riga[2])
			var q := TAU * (j + 1) / float(riga[2])
			var a: float = riga[0] - riga[1]
			var b: float = riga[0] + riga[1]
			o.quad(Vector3(sin(p) * a, 0.03, cos(p) * a), Vector3(sin(p) * b, 0.03, cos(p) * b), Vector3(sin(q) * b, 0.03, cos(q) * b), Vector3(sin(q) * a, 0.03, cos(q) * a), Color(0.42, 0.42, 0.42))
	return o.mesh()
