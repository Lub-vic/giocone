extends SceneTree
## Costruisce il Carro d'Argento, l'auto di Kilgore: una DeLorean (25 dic, richiesta dell'utente). Muso verso +z, ruote a terra.
## Scrive scenes/carro/delorean.res, usata da W3DEighties ("auto_argento") e da scenes/svolta/cutscene.tscn.
## godot --headless --path . -s res://scripts/carro_costruisci.gd

const OUT := "res://scenes/carro/delorean.res"
const ACCIAIO := Color(0.40, 0.42, 0.45)      # nel mondo la luce lo schiarisce molto: piu chiaro sembrava smalto bianco
const CHIARO := Color(0.47, 0.49, 0.525)
const SCURO := Color(0.27, 0.29, 0.32)
const NERO := Color(0.045, 0.045, 0.055)
const GRIGIO := Color(0.19, 0.2, 0.22)
const TEMPO := true      # i pezzi da macchina del tempo; false = la DeLorean di serie
const BLU := Color(0.25, 0.6, 1.0, 0.12)      # alfa < 1 = luce propria
const VETRO := Color(0.075, 0.12, 0.16)
# sezioni della scocca: z, quote (sotto, fianco, sopra), mezze larghezze (sotto, fianco, sopra)
const SEZIONI := [[2.04, 0.36, 0.54, 0.68, 0.84, 0.92, 0.86], [1.72, 0.27, 0.57, 0.77, 0.90, 0.98, 0.91], [0.95, 0.25, 0.60, 0.90, 0.92, 1.0, 0.92],
	[-0.9, 0.25, 0.61, 0.97, 0.92, 1.0, 0.92], [-1.7, 0.28, 0.62, 1.0, 0.90, 0.99, 0.90], [-2.02, 0.42, 0.64, 0.98, 0.85, 0.93, 0.84]]
const RUOTE := [-1.28, 1.28]

var b: W3DBuilder


func _init() -> void:
	b = W3DBuilder.new()
	b.sat = 1.1
	b.con = 1.15
	_scocca()
	_abitacolo()
	_ruote()
	_muso()
	_coda()
	if TEMPO:
		_tempo()
	var m := b.mesh()
	print("CARRO ", ResourceSaver.save(m, OUT), " triangoli ", b.v.size() / 3)
	quit()


## una faccia piana (o quasi) girata sempre verso l'esterno
func _f(p: Array, col: Color, fuori := 0.0) -> void:
	var c := Vector3.ZERO
	for q: Vector3 in p:
		c += q / p.size()
	var n: Vector3 = ((p[1] as Vector3) - p[0]).cross((p[2] as Vector3) - p[0]).normalized()
	if n.dot(c - Vector3(0, 0.6, clampf(c.z, -1.2, 1.2))) < 0.0:
		p = p.duplicate()
		p.reverse()
		n = -n
	for i in range(1, p.size() - 1):
		b.tri(p[0] + n * fuori, p[i] + n * fuori, p[i + 1] + n * fuori, col)


func _bx(c: Vector3, s: Vector3, col: Color, giro := Basis.IDENTITY) -> void:
	b.box(Transform3D(giro, c), s, col, 0.0, 0)


func _scocca() -> void:
	for i in SEZIONI.size() - 1:
		var a: Array = SEZIONI[i]
		var d: Array = SEZIONI[i + 1]
		for s: float in [-1.0, 1.0]:
			_f([Vector3(s * a[4], a[1], a[0]), Vector3(s * d[4], d[1], d[0]), Vector3(s * d[5], d[2], d[0]), Vector3(s * a[5], a[2], a[0])], SCURO)
			_f([Vector3(s * a[5], a[2], a[0]), Vector3(s * d[5], d[2], d[0]), Vector3(s * d[6], d[3], d[0]), Vector3(s * a[6], a[3], a[0])], ACCIAIO)
			# la fascia nera che corre a mezza altezza
			_f([Vector3(s * (a[5] + 0.012), a[2] - 0.035, a[0]), Vector3(s * (d[5] + 0.012), d[2] - 0.035, d[0]), Vector3(s * (d[5] + 0.012), d[2] + 0.035, d[0]),
				Vector3(s * (a[5] + 0.012), a[2] + 0.035, a[0])], NERO)
		_f([Vector3(-a[6], a[3], a[0]), Vector3(a[6], a[3], a[0]), Vector3(d[6], d[3], d[0]), Vector3(-d[6], d[3], d[0])], CHIARO if i < 2 else ACCIAIO)
	for k in [0, SEZIONI.size() - 1]:
		var e: Array = SEZIONI[k]
		_f([Vector3(-e[4], e[1], e[0]), Vector3(e[4], e[1], e[0]), Vector3(e[5], e[2], e[0]), Vector3(e[6], e[3], e[0]), Vector3(-e[6], e[3], e[0]), Vector3(-e[5], e[2], e[0])], NERO)
	# il cofano: due nervature e la fuga attorno
	for s: float in [-1.0, 1.0]:
		_f([Vector3(s * 0.40, 0.70, 1.98), Vector3(s * 0.44, 0.70, 1.98), Vector3(s * 0.60, 0.905, 0.97), Vector3(s * 0.55, 0.905, 0.97)], SCURO, 0.02)
		_f([Vector3(s * 0.76, 0.70, 1.98), Vector3(s * 0.78, 0.70, 1.98), Vector3(s * 0.83, 0.905, 0.97), Vector3(s * 0.81, 0.905, 0.97)], NERO, 0.018)
		# le fughe della portiera, dalla soglia al finestrino
		for z: float in [0.72, -0.62]:
			_f([Vector3(s * 0.935, 0.3, z), Vector3(s * 0.935, 0.3, z - 0.025), Vector3(s * 1.0, 0.6, z - 0.025), Vector3(s * 1.0, 0.6, z)], NERO, 0.014)
			_f([Vector3(s * 1.0, 0.6, z), Vector3(s * 1.0, 0.6, z - 0.025), Vector3(s * 0.92, 0.935, z - 0.025), Vector3(s * 0.92, 0.935, z)], NERO, 0.014)
		_bx(Vector3(s * 0.99, 1.0, 0.66), Vector3(0.2, 0.12, 0.14), NERO)      # specchietto
		_bx(Vector3(s * 0.93, 0.80, -1.12), Vector3(0.06, 0.09, 0.4), NERO)      # presa d'aria


func _abitacolo() -> void:
	for s: float in [-1.0, 1.0]:
		var a := Vector3(s * 0.88, 0.9, 0.95)
		var p := Vector3(s * 0.60, 1.38, 0.08)
		var q := Vector3(s * 0.60, 1.40, -0.62)
		var d := Vector3(s * 0.80, 0.99, -1.72)
		_f([a, p, q], ACCIAIO)
		_f([a, q, d], ACCIAIO)
		var su := func(u: float, v: float) -> Vector3:      # sul fianco: u dal parabrezza al lunotto, v dal basso in alto
			var bz := lerpf(0.95, -1.72, u)
			var alto := 1.4
			if bz > 0.08:
				alto = lerpf(0.9, 1.38, (0.95 - bz) / 0.87)
			elif bz < -0.62:
				alto = lerpf(1.40, 0.99, (-0.62 - bz) / 1.1)
			var basso := lerpf(0.9, 0.99, u)
			var y := lerpf(basso, alto, v)
			return Vector3(s * (lerpf(0.88, 0.80, u) - (y - basso) * 0.58 + 0.035), y, bz)
		# finestrino della portiera, piccolo, col vetrino del casello nel mezzo
		_f([su.call(0.13, 0.16), su.call(0.345, 0.84), su.call(0.56, 0.84), su.call(0.56, 0.16)], VETRO)
		_f([su.call(0.24, 0.40), su.call(0.255, 0.47), su.call(0.54, 0.47), su.call(0.54, 0.40)], SCURO, 0.012)
		_f([su.call(0.62, 0.18), su.call(0.62, 0.80), su.call(0.80, 0.72), su.call(0.86, 0.22)], VETRO)      # quello dietro
		# la fuga delle ali di gabbiano: sale dal finestrino e taglia il tetto
		_bx(Vector3(s * 0.20, 1.402, -0.27), Vector3(0.022, 0.02, 0.70), NERO)
	_f([Vector3(-0.88, 0.9, 0.95), Vector3(0.88, 0.9, 0.95), Vector3(0.60, 1.38, 0.08), Vector3(-0.60, 1.38, 0.08)], NERO)
	_f([Vector3(-0.80, 0.925, 0.91), Vector3(0.80, 0.925, 0.91), Vector3(0.55, 1.35, 0.13), Vector3(-0.55, 1.35, 0.13)], VETRO.lightened(0.1), 0.015)
	_f([Vector3(-0.60, 1.38, 0.08), Vector3(0.60, 1.38, 0.08), Vector3(0.60, 1.40, -0.62), Vector3(-0.60, 1.40, -0.62)], CHIARO)
	_f([Vector3(-0.60, 1.40, -0.62), Vector3(0.60, 1.40, -0.62), Vector3(0.80, 0.99, -1.72), Vector3(-0.80, 0.99, -1.72)], NERO)
	# le lamelle sul lunotto
	var pend := Basis(Vector3.RIGHT, -0.12)
	for i in 5:
		var k := (i + 0.6) / 5.4
		_bx(Vector3(0, lerpf(1.40, 1.0, k) + 0.045, lerpf(-0.62, -1.72, k)), Vector3(lerpf(1.08, 1.36, k), 0.035, 0.17), GRIGIO, pend)
	for s: float in [-1.0, 1.0]:
		_bx(Vector3(s * 0.22, 0.93, 0.93), Vector3(0.5, 0.025, 0.03), NERO)      # tergicristalli


func _ruote() -> void:
	for s: float in [-1.0, 1.0]:
		for z: float in RUOTE:
			var arco := []
			for i in 13:
				var a := lerpf(-0.36, PI + 0.36, i / 12.0)
				arco.append(Vector3(s * 1.012, 0.39 + sin(a) * 0.44, z + cos(a) * 0.44))
			_f(arco, NERO)
			var giro := Basis(Vector3.FORWARD, PI * 0.5 * s)
			b.cyl(Transform3D(giro, Vector3(s * 0.80, 0.39, z)), 0.39, 0.39, 0.27, 14, Color(0.03, 0.03, 0.036), 0.0)
			b.cyl(Transform3D(giro, Vector3(s * 1.06, 0.39, z)), 0.27, 0.26, 0.025, 14, SCURO, 0.0)
			b.cyl(Transform3D(giro, Vector3(s * 1.08, 0.39, z)), 0.23, 0.22, 0.012, 14, NERO, 0.0)
			for r in 8:      # i raggi a turbina
				var t := Basis(Vector3.RIGHT, TAU * r / 8.0)
				_bx(Vector3(s * 1.098, 0.39, z) + t * Vector3(0, 0.14, 0), Vector3(0.02, 0.2, 0.06), CHIARO, t * Basis(Vector3.RIGHT, 0.25))
			b.cyl(Transform3D(giro, Vector3(s * 1.09, 0.39, z)), 0.07, 0.06, 0.04, 8, SCURO, 0.0)


func _muso() -> void:
	_bx(Vector3(0, 0.44, 2.05), Vector3(1.86, 0.19, 0.16), GRIGIO)      # paraurti
	_bx(Vector3(0, 0.535, 2.08), Vector3(1.86, 0.02, 0.12), SCURO)
	_bx(Vector3(0, 0.62, 2.045), Vector3(1.72, 0.13, 0.05), NERO)      # calandra a tutta larghezza
	for y: float in [0.595, 0.645]:
		_bx(Vector3(0, y, 2.073), Vector3(0.66, 0.012, 0.012), SCURO)
	_bx(Vector3(0, 0.62, 2.08), Vector3(0.2, 0.05, 0.02), CHIARO)      # il marchio
	for s: float in [-1.0, 1.0]:
		for x: float in [0.48, 0.70]:      # quattro fari quadrati
			_bx(Vector3(s * x, 0.62, 2.075), Vector3(0.19, 0.115, 0.03), Color(1.0, 0.95, 0.78, 0.12))
		_bx(Vector3(s * 0.80, 0.44, 2.135), Vector3(0.2, 0.06, 0.02), Color(1.0, 0.55, 0.1, 0.5))      # frecce


func _coda() -> void:
	_bx(Vector3(0, 0.75, -2.02), Vector3(1.70, 0.36, 0.05), NERO)
	for s: float in [-1.0, 1.0]:
		for i in 3:      # i fanali a griglia: due file da tre
			for j in 2:
				var col := Color(1.0, 0.09, 0.05, 0.35) if i != 1 or j == 0 else Color(1.0, 0.5, 0.08, 0.4)
				_bx(Vector3(s * (0.36 + i * 0.165), 0.67 + j * 0.155, -2.055), Vector3(0.145, 0.135, 0.03), col)
		_bx(Vector3(s * 0.36, 0.33, -2.05), Vector3(0.18, 0.07, 0.12), SCURO)      # scarichi
	_bx(Vector3(0, 0.745, -2.055), Vector3(0.44, 0.17, 0.02), Color(0.62, 0.55, 0.38))      # targa
	_bx(Vector3(0, 0.745, -2.068), Vector3(0.32, 0.05, 0.01), Color(0.1, 0.12, 0.3))
	_bx(Vector3(0, 0.47, -2.06), Vector3(1.86, 0.18, 0.16), GRIGIO)
	_bx(Vector3(0, 0.565, -2.09), Vector3(1.86, 0.02, 0.12), SCURO)


## un tubo liscio fra punti
func _tubo(p: Array, r: float, col: Color) -> void:
	var raggi := []
	for i in p.size():
		raggi.append(r)
	b.tubo(p, raggi, 6, col, 0.0, true, 0.0)


## la macchina del tempo: strisce luminose e cavi attorno alla scocca, bobine, le due prese dietro e il reattore
func _tempo() -> void:
	for s: float in [-1.0, 1.0]:
		# fra le ruote: la striscia blu dentro la sua guida, e i cavi sotto
		_bx(Vector3(s * 1.03, 0.42, 0.0), Vector3(0.05, 0.13, 1.62), GRIGIO)
		_bx(Vector3(s * 1.062, 0.42, 0.0), Vector3(0.02, 0.045, 1.58), BLU)
		_tubo([Vector3(s * 1.03, 0.31, 0.8), Vector3(s * 1.05, 0.29, 0.0), Vector3(s * 1.03, 0.31, -0.8)], 0.028, NERO)
		for i in 5:      # le fascette
			_bx(Vector3(s * 1.045, 0.40, -0.68 + i * 0.34), Vector3(0.06, 0.2, 0.035), SCURO)
		# sul parafango dietro il cavo sale verso la coda
		_tubo([Vector3(s * 0.95, 0.9, -0.72), Vector3(s * 0.97, 0.99, -1.1), Vector3(s * 0.94, 1.03, -1.5), Vector3(s * 0.80, 1.06, -1.85)], 0.035, NERO)
		_tubo([Vector3(s * 0.90, 0.95, -0.72), Vector3(s * 0.90, 1.04, -1.1), Vector3(s * 0.86, 1.07, -1.5), Vector3(s * 0.70, 1.08, -1.85)], 0.022, Color(0.55, 0.2, 0.08))
		# davanti: la striscia sul paraurti gira l'angolo
		_bx(Vector3(s * 0.955, 0.44, 1.93), Vector3(0.05, 0.05, 0.24), BLU)
		# bobine ai lati del tetto, lungo le lamelle
		_tubo([Vector3(s * 0.60, 1.44, -0.50), Vector3(s * 0.68, 1.33, -0.95), Vector3(s * 0.76, 1.16, -1.45)], 0.04, GRIGIO)
		for i in 6:
			var k := (i + 0.5) / 6.0
			_bx(Vector3(s * lerpf(0.60, 0.76, k), lerpf(1.44, 1.16, k), lerpf(-0.50, -1.45, k)), Vector3(0.11, 0.11, 0.035), CHIARO, Basis(Vector3.RIGHT, -0.29))
		# la presa dietro: una cassa inclinata con la bocca scura, le alette e un filo di luce in fondo
		var g := Basis(Vector3.RIGHT, 0.42)
		var c := Vector3(s * 0.50, 1.20, -1.92)
		_bx(c, Vector3(0.52, 0.36, 0.52), SCURO, g)
		_bx(c + g * Vector3(0, 0, -0.265), Vector3(0.44, 0.28, 0.01), NERO, g)
		for i in 4:
			_bx(c + g * Vector3(0, -0.105 + i * 0.07, -0.28), Vector3(0.44, 0.02, 0.05), CHIARO, g)
		_bx(c + g * Vector3(0, 0, -0.272), Vector3(0.30, 0.025, 0.012), BLU, g)
		_bx(c + g * Vector3(0, 0.19, 0.05), Vector3(0.40, 0.03, 0.30), GRIGIO, g)
		_tubo([c + g * Vector3(s * 0.1, 0.18, 0.2), Vector3(s * 0.42, 1.42, -1.45), Vector3(s * 0.34, 1.36, -1.05)], 0.035, NERO)
	# la striscia blu sotto i fari
	_bx(Vector3(0, 0.44, 2.14), Vector3(1.36, 0.035, 0.02), BLU)
	# il reattore in mezzo alle prese: base, corpo chiaro, coperchio
	b.cyl(Transform3D(Basis.IDENTITY, Vector3(0, 1.0, -1.80)), 0.19, 0.17, 0.12, 10, GRIGIO, 0.0)
	b.cyl(Transform3D(Basis.IDENTITY, Vector3(0, 1.12, -1.80)), 0.145, 0.145, 0.25, 10, Color(0.80, 0.79, 0.74), 0.0)
	b.cyl(Transform3D(Basis.IDENTITY, Vector3(0, 1.20, -1.80)), 0.15, 0.15, 0.035, 10, Color(1.0, 0.55, 0.15, 0.4), 0.0)
	b.cyl(Transform3D(Basis.IDENTITY, Vector3(0, 1.37, -1.80)), 0.16, 0.09, 0.09, 10, SCURO, 0.0)
