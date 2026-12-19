class_name RampinoUncino
extends RefCounted
## IL RAMPINO, uno solo per tutto il gioco: anello, fusto e tre artigli curvi a punta. La scena scenes/rampino/uncino.tscn
## (usata dalle cutscene) e l'uncino che si vede nel mondo nascono da questi stessi pezzi.
## Origine sull'anello (dove si lega la fune), artigli verso +Y. "Dente0" e' la punta che si scheggia.

const SCENA := "res://scenes/rampino/uncino.tscn"
const COLORE := Color(0.62, 0.68, 0.82)
const K := 0.85


## [nome, da, a, raggio in basso, raggio in cima]
static func pezzi() -> Array:
	var out: Array = []
	for i in 8:      # l'anello
		var a := TAU * i / 8.0
		var b := TAU * (i + 1) / 8.0
		out.append(["Anello%d" % i, Vector3(cos(a) * 0.042, sin(a) * 0.042, 0), Vector3(cos(b) * 0.042, sin(b) * 0.042, 0), 0.014, 0.014])
	out.append(["Fusto", Vector3(0, 0.035, 0), Vector3(0, 0.42, 0), 0.034, 0.028])
	for k in 3:
		var g := Basis(Vector3.UP, TAU * float(k) / 3.0)
		var via := [g * Vector3(0, 0.41, 0), g * Vector3(0.14, 0.49, 0), g * Vector3(0.25, 0.42, 0), g * Vector3(0.27, 0.3, 0)]
		out.append(["Artiglio%dA" % k, via[0], via[1], 0.03, 0.028])
		out.append(["Artiglio%dB" % k, via[1], via[2], 0.028, 0.026])
		out.append(["Dente%d" % k, via[2], via[3], 0.026, 0.0])
		if k == 0:      # cio' che resta quando il dente se ne va
			out.append(["Scheggia0", via[2], via[2] + Vector3(0.012, -0.03, 0.008), 0.02, 0.0])
	for p in out:
		p[1] *= K
		p[2] *= K
		p[3] *= K
		p[4] *= K
	return out


## un pezzo steso da "a" a "b": basis.y lungo il pezzo
static func verso(a: Vector3, b: Vector3) -> Transform3D:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD)
	x = x.normalized() if x.length() > 0.05 else Vector3.RIGHT
	return Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)


## dentro la geometria del mondo (stesso shader di tutto il resto)
static func disegna(o: W3DBuilder, t: Transform3D) -> void:
	for p in pezzi():
		if str(p[0]) == "Scheggia0":
			continue
		var da: Vector3 = p[1]
		var a: Vector3 = p[2]
		o.cyl(t * Transform3D(verso(da, a).basis, da), p[3], p[4], da.distance_to(a) * 1.06, 6, COLORE, 0.05)
