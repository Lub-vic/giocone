class_name SorpreseCervo
extends Node3D
## Il cervo del branco in fuga (evento "cervi"): corpo tornito, collo teso, palco ramificato, e un galoppo a zampe snodate.
## Il fronte del modello e' +Z. Pezzi: corpo, testa (col collo), sopra e sotto di ogni zampa.

const F := preload("res://scripts/sorprese_forme.gd")
const PELO := Color(0.215, 0.135, 0.085)
const DORSO := Color(0.120, 0.078, 0.055)
const PANCIA := Color(0.36, 0.30, 0.23)
const PALCO := Color(0.40, 0.35, 0.27)
## attacco di ogni zampa, sfasamento nel galoppo, e' dietro?
const ZAMPE := [[Vector3(0.115, 0.98, 0.36), 0.0, false], [Vector3(-0.115, 0.98, 0.36), 0.55, false], [Vector3(0.125, 1.00, -0.44), 2.7, true], [Vector3(-0.125, 1.00, -0.44), 3.25, true]]

static var _maglie := {}
var _n := {}


static func forma(o: W3DBuilder, pezzo: String) -> void:
	match pezzo:
		"corpo":
			var st := [[-0.70, 1.12, 0.06, 0.07], [-0.62, 1.10, 0.145, 0.17], [-0.42, 1.07, 0.185, 0.215], [-0.18, 1.05, 0.165, 0.185], [0.08, 1.03, 0.185, 0.215], [0.30, 1.04, 0.180, 0.235], [0.46, 1.09, 0.135, 0.19], [0.56, 1.14, 0.07, 0.10]]
			F._guscio(o, st, [0.0, 0.35, 0.75, 1.15, 1.6, 2.1, 2.6, PI], func(z: float, a: float) -> Color:
				var c := DORSO if a < 0.45 else (PANCIA if a > 2.3 else PELO)
				if z < -0.60 and a > 0.8:
					c = PANCIA
				return F._k(c, 0.88 + 0.22 * F._h(z * 9.0, a)))
			for e: float in [-1.0, 1.0]:      # le costole sotto la pelle: un branco che non mangia
				for k in 5:
					var z := 0.26 - k * 0.095
					o.tubo([Vector3(e * 0.150, 1.15, z), Vector3(e * 0.192, 1.03, z - 0.02), Vector3(e * 0.150, 0.90, z - 0.05)], [0.007, 0.013, 0.006], 4, F._k(PELO, 1.22), 0.0)
				o.blob(Vector3(e * 0.10, 1.04, 0.36), Vector3(0.085, 0.17, 0.13), PELO, 8, 6, 0.02, 0.0)
				o.blob(Vector3(e * 0.105, 1.03, -0.46), Vector3(0.095, 0.19, 0.17), PELO, 8, 6, 0.02, 0.0)
			o.tubo([Vector3(0, 1.18, -0.66), Vector3(0, 1.21, -0.77), Vector3(0, 1.13, -0.86)], [0.045, 0.04, 0.0], 6, PANCIA, 0.02)
		"testa":      # origine alla base del collo
			o.tubo([Vector3(0, -0.06, -0.10), Vector3(0, 0.10, 0.08), Vector3(0, 0.32, 0.23), Vector3(0, 0.47, 0.29)], [0.165, 0.130, 0.090, 0.075], 9, PELO, 0.03)
			o.tubo([Vector3(0, -0.10, 0.02), Vector3(0, 0.08, 0.17), Vector3(0, 0.30, 0.30)], [0.085, 0.075, 0.04], 7, PANCIA, 0.03)
			o.tubo([Vector3(0, 0.52, 0.22), Vector3(0, 0.51, 0.34), Vector3(0, 0.44, 0.48), Vector3(0, 0.37, 0.60), Vector3(0, 0.35, 0.64)], [0.065, 0.092, 0.066, 0.048, 0.03], 9, PELO, 0.02)
			o.blob(Vector3(0, 0.365, 0.635), Vector3(0.034, 0.028, 0.03), F.NERO, 7, 5, 0.0, 0.0)
			o.tubo([Vector3(0, 0.42, 0.40), Vector3(0, 0.33, 0.55)], [0.045, 0.026], 6, PANCIA, 0.0)
			for e: float in [-1.0, 1.0]:
				o.blob(Vector3(e * 0.078, 0.515, 0.375), Vector3(0.016, 0.022, 0.026), F.NERO * 0.5, 7, 5, 0.0, 0.0)
				o.tubo([Vector3(e * 0.065, 0.56, 0.27), Vector3(e * 0.15, 0.61, 0.23), Vector3(e * 0.225, 0.60, 0.18)], [0.022, 0.040, 0.0], 5, PELO, 0.0)
				# il palco: un fusto che si apre all'indietro e torna avanti, quattro punte
				var b := [Vector3(e * 0.045, 0.58, 0.27), Vector3(e * 0.13, 0.76, 0.16), Vector3(e * 0.27, 0.96, 0.10), Vector3(e * 0.33, 1.14, 0.18), Vector3(e * 0.27, 1.30, 0.29)]
				o.tubo(b, [0.024, 0.021, 0.018, 0.013, 0.0], 5, PALCO, 0.0)
				o.tubo([b[0].lerp(b[1], 0.35), Vector3(e * 0.11, 0.72, 0.38), Vector3(e * 0.10, 0.82, 0.44)], [0.016, 0.011, 0.0], 4, PALCO, 0.0)
				o.tubo([b[1], Vector3(e * 0.21, 0.86, 0.32), Vector3(e * 0.21, 0.97, 0.38)], [0.016, 0.011, 0.0], 4, PALCO, 0.0)
				o.tubo([b[2], Vector3(e * 0.42, 1.04, 0.02), Vector3(e * 0.47, 1.15, 0.02)], [0.014, 0.010, 0.0], 4, PALCO, 0.0)
				o.tubo([b[3], Vector3(e * 0.42, 1.25, 0.16), Vector3(e * 0.43, 1.34, 0.19)], [0.011, 0.008, 0.0], 4, PALCO, 0.0)
		"davanti0":
			o.tubo([Vector3(0, 0.05, 0), Vector3(0, -0.20, -0.02), Vector3(0, -0.46, 0.01)], [0.085, 0.056, 0.036], 7, PELO, 0.02)
		"davanti1":
			_stinco(o, 0.46)
		"dietro0":
			o.tubo([Vector3(0, 0.05, 0), Vector3(0, -0.18, 0.07), Vector3(0, -0.36, 0.0), Vector3(0, -0.50, -0.12)], [0.115, 0.090, 0.050, 0.034], 7, PELO, 0.02)
		"dietro1":
			_stinco(o, 0.46)


static func _stinco(o: W3DBuilder, l: float) -> void:
	o.blob(Vector3.ZERO, Vector3(0.040, 0.045, 0.042), F._k(PELO, 0.9), 7, 5, 0.0, 0.0)
	o.tubo([Vector3.ZERO, Vector3(0, -l * 0.5, 0.0), Vector3(0, -l * 0.84, 0.0), Vector3(0, -l * 0.92, 0.035)], [0.034, 0.022, 0.026, 0.026], 6, DORSO, 0.0)
	for e: float in [-1.0, 1.0]:      # lo zoccolo spaccato
		o.tubo([Vector3(e * 0.013, -l * 0.90, 0.03), Vector3(e * 0.017, -l, 0.075)], [0.022, 0.020], 5, F.NERO, 0.0)


## la posa a una certa fase del galoppo (radianti): pezzo -> trasformazione
static func posa(f: float) -> Dictionary:
	var out := {}
	var salto := maxf(0.0, sin(f + 0.9)) * 0.20
	var corpo := Transform3D(Basis(Vector3.RIGHT, 0.10 * sin(f)), Vector3(0, salto - 0.02, 0))
	out["corpo"] = corpo
	out["testa"] = corpo * Transform3D(Basis(Vector3.RIGHT, 0.34 - 0.16 * sin(f)), Vector3(0, 1.13, 0.46))
	for i in 4:
		var z: Array = ZAMPE[i]
		var g := f + float(z[1])
		var dietro: bool = z[2]
		var anca := -0.75 * sin(g) - (0.05 if dietro else 0.10)
		var piega := maxf(0.0, sin(g + 1.9)) * 1.55 + 0.10
		var su := corpo * Transform3D(Basis(Vector3.RIGHT, anca), z[0])
		var nome := "dietro" if dietro else "davanti"
		out[nome + "0:%d" % i] = su
		out[nome + "1:%d" % i] = su * Transform3D(Basis(Vector3.RIGHT, piega if not dietro else piega * 0.9 + 0.1), Vector3(0, -0.50, -0.12) if dietro else Vector3(0, -0.46, 0.01))
	return out


static func intero(o: W3DBuilder, f: float) -> void:      # per il banco di prova
	var p := posa(f)
	for k: String in p:
		var b := W3DBuilder.new()
		forma(b, k.get_slice(":", 0))
		var t: Transform3D = p[k]
		for i in b.v.size():
			o.v.append(t * b.v[i])
		o.c.append_array(b.c)


func prepara(mat: ShaderMaterial) -> void:
	rotation.y = PI      # le figure del gioco guardano verso -Z
	for k: String in posa(0.0):
		var nome := k.get_slice(":", 0)
		if not _maglie.has(nome):
			var b := W3DBuilder.new()
			b.mat = W3DBuilder.M_PLAIN
			forma(b, nome)
			SorpreseModelli._pieni(b)
			_maglie[nome] = b.mesh()
		var mi := MeshInstance3D.new()
		mi.mesh = _maglie[nome]
		mi.material_override = mat
		mi.extra_cull_margin = 60.0
		add_child(mi)
		_n[k] = mi
	galoppa(0.0)


func galoppa(f: float) -> void:
	var p := posa(f)
	for k: String in p:
		(_n[k] as Node3D).transform = p[k]
