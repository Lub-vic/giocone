class_name CosaScultura
extends RefCounted
## LA COSA, il colosso della palude (Atto IV, STORIA.md «L'ospite della vetta»): quello che era l'husky della vetta.
## Terza bozza (15 dic, richieste dell'utente: meno cane, piu' paura, solo parti organiche, tentacoli, una testa sul corpo):
## corpo scuoiato e inarcato, corona di braccia di carne dalla schiena, zampe davanti a trampolo che finiscono in mani,
## testa di carne viva con la mandibola slogata e la faccia dell'husky che pende strappata, tentacoli sottili ovunque
## (alcuni strisciano a terra), una grande testa d'uomo capovolta che spunta dalla spalla destra, coda di carne con una mano.## Stesso metodo del Gargoyle (tools/gargoyle_scultura.py, qui in GDScript perche' su questo PC non c'e' Python):
## campo di distanza a griglia, superficie a "surface nets", facce vere a tinta unita, ossa e penne a tubi.
## Unita': 1 = circa 1 m del modello; in gioco si scala.

const VOX := 0.16
const LO := Vector3(-2.1, -0.1, -3.2)
const HI := Vector3(2.4, 5.8, 3.9)

const FUR_DARK := Color(0.20, 0.21, 0.24)
const FUR_GREY := Color(0.42, 0.43, 0.46)
const FUR_WHITE := Color(0.80, 0.79, 0.75)
const FLESH := Color(0.45, 0.12, 0.13)
const DEAD := Color(0.38, 0.42, 0.33)
const BONE := Color(0.72, 0.68, 0.57)
const FEATHER := Color(0.06, 0.06, 0.08)
const RUST := Color(0.33, 0.20, 0.13)
const STEEL := Color(0.24, 0.25, 0.28)
const EYE := Color(0.55, 0.85, 1.0)
const SKIN := Color(0.3, 0.15, 0.16)
const TENTACOLO := Color(0.36, 0.14, 0.16)

var n := Vector3i.ZERO
var f := PackedFloat32Array()      # distanza (negativa dentro)
var tag := PackedFloat32Array()    # 0 pelo, 1 carne viva, 2 pelle di morto
var rng := RandomNumberGenerator.new()
var tubes: Array = []              # [punti, raggi, colore, lati, passi, storto]
var liscio := false                # prova: stessa forma, luce e colori sfumati invece che a facce
var hc := Vector3(0.2, 1.95, 2.6)    # la testa
var hb := Basis.from_euler(Vector3(0.55, 0.3, 0.4))      # la testa piegata di lato: un cane non la tiene cosi'


func _init() -> void:
	rng.seed = 11
	n = Vector3i(((HI - LO) / VOX).ceil()) + Vector3i.ONE
	f.resize(n.x * n.y * n.z)
	f.fill(1.0)
	tag.resize(f.size())
	tag.fill(0.0)


func h(x: float, y: float, z: float) -> Vector3:
	return hc + hb * Vector3(x, y, z)


# ------------------------------------------------------------------ campo
func _smin(a: float, b: float, k: float) -> float:
	var hh := clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
	return b + (a - b) * hh - k * hh * (1.0 - hh)


## applica una forma: dist(p) e' la sua distanza; si visita solo il riquadro lo..hi
func _apply(lo: Vector3, hi: Vector3, k: float, sub: bool, tg: float, dist: Callable) -> void:
	var a := Vector3i(((lo - Vector3.ONE * (k + 0.05) - LO) / VOX).floor()).clamp(Vector3i.ZERO, n - Vector3i.ONE)
	var b := Vector3i(((hi + Vector3.ONE * (k + 0.05) - LO) / VOX).ceil()).clamp(Vector3i.ZERO, n - Vector3i.ONE)
	for i in range(a.x, b.x + 1):
		for j in range(a.y, b.y + 1):
			for kk in range(a.z, b.z + 1):
				var p := LO + Vector3(i, j, kk) * VOX
				var d: float = dist.call(p)
				var id := (i * n.y + j) * n.z + kk
				if sub:
					f[id] = -_smin(-f[id], d, k)
				else:
					f[id] = _smin(f[id], d, k)
				if tg > 0.0 and d < 0.06:
					tag[id] = maxf(tag[id], tg)


func cone(a: Vector3, b: Vector3, ra: float, rb: float, k := 0.06, sub := false, tg := 0.0) -> void:
	var r := maxf(ra, rb)
	var ab := b - a
	var l2 := maxf(ab.length_squared(), 1e-9)
	_apply(a.min(b) - Vector3.ONE * r, a.max(b) + Vector3.ONE * r, k, sub, tg, func(p: Vector3) -> float:
		var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
		return p.distance_to(a + ab * t) - lerpf(ra, rb, t))


func chain(pts: Array, radii: Array, k := 0.06, sub := false, tg := 0.0) -> void:
	for i in pts.size() - 1:
		cone(pts[i], pts[i + 1], radii[i], radii[i + 1], k, sub, tg)


func egg(c: Vector3, r: Vector3, k := 0.06, sub := false, tg := 0.0, bas := Basis.IDENTITY) -> void:
	var m := maxf(r.x, maxf(r.y, r.z))
	var inv := bas.inverse()
	_apply(c - Vector3.ONE * m, c + Vector3.ONE * m, k, sub, tg, func(p: Vector3) -> float:
		var q := inv * (p - c)
		var k0 := (q / r).length()
		var k1 := (q / (r * r)).length() + 1e-9
		return k0 * (k0 - 1.0) / k1)


func tube(pts: Array, radii: Array, col: Color, sides := 5, passi := 3, storto := 0.0) -> void:
	tubes.append([pts, radii, col, sides, passi, storto])


# ------------------------------------------------------------------ la forma (seconda bozza: meno cane, piu' paura)
## tag del campo: 0 carne scuoiata con chiazze di pelo, 1 carne viva bagnata, 2 pelle di morto, 3 la faccia dell'husky, 4 osso
func body() -> void:
	# la schiena inarcata come un gatto spaventato, alta davanti; magra, le costole fuori da entrambi i lati
	chain([Vector3(0.0, 1.75, -1.7), Vector3(0.0, 2.55, -0.75), Vector3(0.05, 3.0, 0.35), Vector3(0.1, 2.85, 1.15)], [0.42, 0.55, 0.62, 0.48], 0.25)
	egg(Vector3(0.0, 2.35, 0.3), Vector3(0.55, 0.62, 0.7), 0.25)          # la cassa, stretta
	egg(Vector3(0.0, 2.0, -0.7), Vector3(0.34, 0.3, 0.55), 0.2)           # la pancia, svuotata
	for s in [-1.0, 1.0]:                                                  # i fianchi scavati: dentro, carne viva
		egg(Vector3(s * 0.62, 2.35, 0.1), Vector3(0.3, 0.5, 0.65), 0.08, true)
		egg(Vector3(s * 0.42, 2.35, 0.1), Vector3(0.26, 0.44, 0.6), 0.1, false, 1.0)
	# il collo lungo che scende: la testa pende in avanti, piu' bassa delle spalle
	chain([Vector3(0.1, 2.8, 1.2), Vector3(0.18, 2.45, 2.0), hc + hb * Vector3(0, 0.05, -0.35)], [0.42, 0.32, 0.26], 0.15)
	# bitorzoli: cose sotto la pelle che non sono del cane
	for cr in [[Vector3(-0.35, 3.1, -0.3), 0.26], [Vector3(0.4, 2.9, 0.9), 0.2], [Vector3(0.25, 2.3, -1.25), 0.22], [Vector3(-0.3, 1.9, -1.2), 0.18]]:
		var r: float = cr[1]
		egg(cr[0], Vector3(r, r * 0.8, r), 0.12)
	# un uomo assimilato a meta': testa e spalle che escono dal fianco sinistro, un braccio teso
	var u := Vector3(-0.72, 2.55, 0.55)
	egg(u, Vector3(0.18, 0.22, 0.17), 0.08, false, 2.0)
	egg(u + Vector3(0.12, -0.3, -0.05), Vector3(0.3, 0.16, 0.2), 0.1, false, 2.0)
	egg(u + Vector3(-0.08, 0.04, 0.12), Vector3(0.05, 0.04, 0.05), 0.02, true)       # la bocca aperta
	for s in [-1.0, 1.0]:
		egg(u + Vector3(-0.1, 0.09, s * 0.07), Vector3(0.04, 0.035, 0.04), 0.02, true)
	cone(u + Vector3(-0.05, -0.32, 0.18), u + Vector3(-0.6, -0.15, 0.55), 0.08, 0.06, 0.05, false, 2.0)


func head() -> void:
	# il teschio nudo del cane: lungo, osso, le orbite fonde con dentro la luce
	egg(hc, Vector3(0.36, 0.32, 0.42), 0.08, false, 1.0, hb)
	cone(hc + hb * Vector3(0, -0.05, 0.2), hc + hb * Vector3(0, -0.12, 0.95), 0.22, 0.11, 0.06, false, 1.0)
	for s in [-1.0, 1.0]:
		egg(hc + hb * Vector3(s * 0.16, 0.05, 0.3), Vector3(0.09, 0.08, 0.1), 0.02, true, 0.0, hb)
	egg(hc + hb * Vector3(0, -0.08, 0.95), Vector3(0.06, 0.05, 0.08), 0.02, true, 0.0, hb)          # il naso: un buco
	# la mandibola slogata, aperta troppo e storta
	var jb := hb * Basis(Vector3.RIGHT, 0.85) * Basis(Vector3.FORWARD, 0.25)
	cone(hc + hb * Vector3(0, -0.22, 0.0), hc + hb * Vector3(0, -0.22, 0.0) + jb * Vector3(0, 0, 0.85), 0.13, 0.08, 0.05, false, 1.0)
	# la faccia dell'husky, strappata e scivolata di lato: pelo, un orecchio, la pelle che pende
	var mb := hb * Basis(Vector3.FORWARD, -0.9) * Basis(Vector3.UP, -0.5)
	var mc := hc + hb * Vector3(0.38, -0.28, 0.25)
	egg(mc, Vector3(0.28, 0.08, 0.38), 0.06, false, 3.0, mb)
	cone(mc + mb * Vector3(0.05, 0.05, -0.25), mc + mb * Vector3(0.25, 0.05, -0.55), 0.13, 0.02, 0.03, false, 3.0)     # l'orecchio
	egg(mc + mb * Vector3(0.0, 0.0, 0.12), Vector3(0.06, 0.12, 0.06), 0.02, true, 0.0, mb)                         # un occhio vuoto
	cone(mc + mb * Vector3(-0.1, -0.05, 0.25), mc + Vector3(0.05, -0.75, 0.1), 0.08, 0.02, 0.04, false, 3.0)            # un lembo che pende


func trapped(c: Vector3, d: Vector3, r: float) -> void:
	d = d.normalized()
	var bas := Basis.from_euler(Vector3(-asin(d.y), atan2(d.x, d.z), rng.randf_range(-0.4, 0.4)))
	egg(c, Vector3(0.75, 0.95, 0.6) * r, 0.04, false, 2.0, bas)
	for s in [-1.0, 1.0]:
		egg(c + bas * (Vector3(s * 0.32, 0.15, 0.48) * r), Vector3(0.18, 0.15, 0.25) * r, 0.02, true, 0.0, bas)
	egg(c + bas * (Vector3(0, -0.45, 0.45) * r), Vector3(0.25, 0.3, 0.3) * r, 0.02, true, 0.0, bas)


func legs() -> void:
	# davanti: zampe lunghe come trampoli, scuoiate fino all'osso; finiscono in mani
	for s in [-1.0, 1.0]:
		var top := Vector3(s * 0.42, 2.7, 1.0)
		var el := Vector3(s * 0.95, 1.65, 1.5)
		var wr := Vector3(s * 0.8, 0.25, 1.95)
		chain([top, el], [0.26, 0.15], 0.1, false, 1.0)
		chain([el, wr], [0.14, 0.09], 0.06, false, 1.0)
		_mano(wr, Vector3(s * 0.2, 0, 1).normalized(), 0.32, TENTACOLO if s > 0 else DEAD)
	# dietro: le zampe del cane, piegate, con il pelo che resta
	chain([Vector3(0.42, 1.95, -1.5), Vector3(0.6, 1.15, -0.95), Vector3(0.55, 0.5, -1.75), Vector3(0.6, 0.1, -1.55)], [0.34, 0.2, 0.13, 0.14], 0.1)
	egg(Vector3(0.6, 0.08, -1.5), Vector3(0.17, 0.08, 0.24), 0.05)
	# e una gamba di morto, col ginocchio al contrario
	chain([Vector3(-0.4, 1.85, -1.5), Vector3(-0.8, 1.0, -2.25), Vector3(-0.7, 0.1, -1.6)], [0.24, 0.16, 0.11], 0.08, false, 2.0)
	egg(Vector3(-0.7, 0.06, -1.5), Vector3(0.11, 0.07, 0.22), 0.04, false, 2.0)


## una mano aperta: palmo e dita lunghe, a tubi
func _mano(wr: Vector3, fwd: Vector3, size: float, col: Color) -> void:
	var side := fwd.cross(Vector3.UP).normalized()
	var giu := fwd.cross(side).normalized()
	if giu.y > 0.0:
		giu = -giu
	for i in 5:
		var a := lerpf(-0.75, 0.75, i / 4.0) + rng.randf_range(-0.15, 0.15)
		var pollice := i == 0
		var dir := (fwd * cos(a) + side * sin(a)).normalized()
		if pollice:
			dir = (side * -0.8 + fwd * 0.4 + giu * 0.3).normalized()
		var l := size * (0.62 if pollice else rng.randf_range(0.8, 1.15))
		var curl := rng.randf_range(0.25, 0.6)          # ogni dito piegato a modo suo
		var k1 := wr + dir * l * 0.4
		var k2 := k1 + (dir + giu * curl).normalized() * l * 0.33
		var k3 := k2 + (dir + giu * curl * 2.2).normalized() * l * 0.27
		tube([wr, k1, k2, k3], [size * 0.13, size * 0.1, size * 0.075, size * 0.03], col, 4, 4, 0.12)

func taken() -> void:
	# la corona di braccia: escono dalla schiena e dalle spalle, si allungano verso l'alto e in avanti, le mani aperte
	var arms := [
		[Vector3(0.2, 3.3, 0.6), Vector3(0.9, 4.2, 1.0), Vector3(1.0, 4.9, 1.8)],
		[Vector3(-0.2, 3.3, 0.5), Vector3(-1.0, 4.0, 0.6), Vector3(-1.5, 4.6, 1.3)],
		[Vector3(0.25, 3.2, -0.1), Vector3(1.2, 3.8, -0.4), Vector3(1.7, 4.4, 0.2)],
		[Vector3(-0.25, 3.15, -0.2), Vector3(-0.9, 4.35, -0.5), Vector3(-0.6, 5.1, 0.1)],
		[Vector3(0.0, 3.25, 0.1), Vector3(0.2, 4.4, 0.2), Vector3(0.1, 5.3, 0.9)],
		[Vector3(0.15, 2.8, -0.9), Vector3(0.9, 3.5, -1.5), Vector3(1.3, 3.2, -2.2)],
	]
	for i in arms.size():
		var a: Array = arms[i]
		var col := DEAD if i % 3 != 2 else TENTACOLO
		var su: Vector3 = (a[1] - a[0])
		var giu: Vector3 = (a[2] - a[1])
		var lato := su.cross(Vector3.UP).normalized()
		if lato.length() < 0.1:
			lato = Vector3.RIGHT
		var bic: Vector3 = a[0] + su * 0.45 + lato * rng.randf_range(0.1, 0.2) + Vector3(0, 0.05, 0)       # il braccio si piega in fuori
		var gom: Vector3 = a[1] + lato * rng.randf_range(-0.08, 0.08)
		var torc: Vector3 = a[1] + giu * 0.45 - lato * rng.randf_range(0.08, 0.16) + Vector3(0, 0.06, 0)      # l'avambraccio si torce indietro
		var pol: Vector3 = a[2] - giu.normalized() * 0.05
		tube([a[0], bic, gom, torc, pol, a[2]], [0.15, 0.19, 0.11, 0.12, 0.065, 0.075], col, 7, 12, 0.2)
		egg(a[0], Vector3(0.2, 0.18, 0.2), 0.1, false, 1.0)                    # dove escono, la carne e' aperta
		var fwd: Vector3 = (a[2] - a[1]).normalized()
		_mano(a[2], fwd, 0.52, col)
	# penne nere di corvo, poche e storte, lungo la schiena
	for i in 9:
		var z := lerpf(-1.4, 0.9, i / 8.0)
		var y := _interp(z, [-1.7, -0.75, 0.35, 1.15], [2.15, 3.05, 3.55, 3.25])
		var s := -1.0 if i % 2 else 1.0
		var base := Vector3(s * 0.15, y - 0.1, z)
		var lean := Vector3(s * rng.randf_range(0.25, 0.6), rng.randf_range(0.4, 0.8), rng.randf_range(-0.4, 0.0))
		tube([base, base + lean * 0.5, base + lean], [0.05, 0.035, 0.004], FEATHER, 4)
	# le costole fuori, da tutti e due i lati
	for s in [-1.0, 1.0]:
		for i in 6:
			var z := lerpf(-0.45, 0.65, i / 5.0)
			tube([Vector3(s * 0.3, 3.0, z), Vector3(s * 0.74, 2.6, z + 0.1), Vector3(s * 0.66, 1.95, z + 0.05)], [0.07, 0.06, 0.035], SKIN * 1.25, 5)
	# la coda: vertebre che finiscono in una mano
	var tail := _spline([Vector3(0.0, 1.85, -2.0), Vector3(0.1, 1.5, -2.6), Vector3(0.3, 0.9, -2.8), Vector3(0.5, 0.35, -2.6)], 12)
	tube(tail, [0.2, 0.15, 0.1, 0.05], TENTACOLO, 5, 8)        # la coda: carne nuda che si assottiglia
	_mano(tail[-1], Vector3(0.3, -0.3, 0.5).normalized(), 0.25, DEAD)
	# denti: lunghi, su tutte e due le mascelle, troppi
	for i in 7:
		var uu := lerpf(-0.12, 0.12, i / 6.0)
		var a := hc + hb * Vector3(uu, -0.16, 0.45 + 0.4 * (1.0 - absf(uu) * 6.0))
		tube([a, a + hb * Vector3(0, -0.16, 0.02)], [0.028, 0.003], Color(0.82, 0.78, 0.66), 4)
	var jb := hb * Basis(Vector3.RIGHT, 0.85) * Basis(Vector3.FORWARD, 0.25)
	for i in 6:
		var a := hc + hb * Vector3(0, -0.22, 0.0) + jb * Vector3(lerpf(-0.09, 0.09, i / 5.0), 0.08, 0.25 + i * 0.1)
		tube([a, a + jb * Vector3(0, 0.15, 0)], [0.026, 0.003], Color(0.82, 0.78, 0.66), 4)
	# occhi: due punti azzurri in fondo alle orbite del teschio; e tanti piccoli, gialli, sparsi sulla carne
	for s in [-1.0, 1.0]:
		var e := hc + hb * Vector3(s * 0.16, 0.05, 0.26)
		tube([e, e + hb * Vector3(0, 0, 0.04)], [0.035, 0.03], EYE, 6)
	for p in [Vector3(-0.5, 2.9, 0.9), Vector3(-0.56, 2.6, 0.2), Vector3(0.52, 2.95, -0.4), Vector3(0.35, 2.2, -1.1), Vector3(-0.3, 3.3, -0.6), Vector3(0.45, 2.55, 1.15)]:
		var o: Vector3 = (p - Vector3(0, 2.5, p.z)).normalized()
		tube([p, p + o * 0.05], [0.045, 0.035], Color(0.95, 0.8, 0.35), 5)


## tentacoli sottili: escono dalla carne e si torcono; quelli "a terra" strisciano, gli altri si alzano e ondeggiano
func tentacoli() -> void:
	var radici := [
		[Vector3(0.55, 2.2, -0.3), Vector3(1, -0.2, 0.1), false], [Vector3(0.5, 2.5, 0.5), Vector3(1, 0.3, 0.3), false],
		[Vector3(-0.5, 2.1, -0.5), Vector3(-1, -0.3, -0.2), false], [Vector3(-0.35, 3.1, 0.3), Vector3(-0.6, 1, 0.2), false],
		[Vector3(0.3, 3.2, -0.6), Vector3(0.4, 1, -0.4), false], [Vector3(0.2, 2.6, 1.6), Vector3(0.5, -0.4, 1), false],
		[Vector3(-0.2, 2.5, 1.7), Vector3(-0.6, -0.5, 0.8), false], [Vector3(0.0, 1.75, -0.6), Vector3(0.3, -1, 0.2), true],
		[Vector3(0.15, 1.7, 0.2), Vector3(-0.4, -1, 0.4), true], [Vector3(-0.15, 1.8, -1.1), Vector3(-0.3, -1, -0.5), true],
		[Vector3(0.1, 1.9, -1.8), Vector3(0.2, -0.6, -1), true], [Vector3(0.3, 2.9, 0.9), Vector3(1, 0.6, 0.6), false],
		[Vector3(-0.1, 2.0, 2.2), Vector3(0, -1, 0.5), true], [Vector3(-0.45, 2.7, -0.2), Vector3(-1, 0.2, -0.4), false],
	]
	for r in radici:
		var p: Vector3 = r[0]
		var d: Vector3 = (r[1] as Vector3).normalized()
		var a_terra: bool = r[2]
		var pts := [p]
		var lung := rng.randf_range(1.6, 2.8) if a_terra else rng.randf_range(1.1, 2.2)
		var passo := lung / 7.0
		for i in 7:
			if a_terra:
				d = (d + Vector3(rng.randf_range(-0.5, 0.5), 0.0, rng.randf_range(-0.5, 0.5))).normalized()
				if p.y < 0.25:
					d.y = 0.0
					d = d.normalized()
			else:
				d = (d + Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.3, 0.6), rng.randf_range(-0.7, 0.7))).normalized()
			p = p + d * passo
			p.y = maxf(p.y, 0.06)
			pts.append(p)
		var r0 := rng.randf_range(0.045, 0.07)
		tube(pts, [r0, r0 * 0.7, r0 * 0.35, 0.006], TENTACOLO, 4, 8)
		egg(pts[0], Vector3.ONE * r0 * 1.8, 0.05, false, 1.0)        # dove escono, la carne e' gonfia


## una testa d'uomo, grande, che spunta capovolta dalla spalla destra: bocca spalancata, occhi vuoti
func testa_sul_corpo() -> void:
	var c := Vector3(0.95, 2.95, 0.85)
	var k := 1.7                                                   # grande: piu' della testa del cane
	# la faccia guarda fuori e un poco avanti, il mento in alto: capovolta
	var zf := Vector3(1.0, -0.15, 0.55).normalized()
	var yf := (Vector3(0.15, -1.0, 0.0) - zf * zf.dot(Vector3(0.15, -1.0, 0.0))).normalized()
	var b := Basis(yf.cross(zf), yf, zf).scaled(Vector3.ONE * k)
	var r := func(v: Vector3) -> Vector3: return v * k
	cone(Vector3(0.45, 2.8, 0.6), c, 0.3, 0.22, 0.15, false, 1.0)                        # il collo di carne che la spinge fuori
	egg(c, r.call(Vector3(0.3, 0.38, 0.32)), 0.12, false, 2.0, b.orthonormalized())
	egg(c + b * Vector3(0, -0.22, 0.12), r.call(Vector3(0.22, 0.22, 0.24)), 0.06, false, 2.0, b.orthonormalized())
	for s in [-1.0, 1.0]:
		egg(c + b * Vector3(s * 0.12, 0.06, 0.27), r.call(Vector3(0.08, 0.07, 0.1)), 0.02, true, 0.0, b.orthonormalized())
		egg(c + b * Vector3(s * 0.31, 0.0, 0.0), r.call(Vector3(0.04, 0.08, 0.06)), 0.03, false, 2.0, b.orthonormalized())
	egg(c + b * Vector3(0, 0.0, 0.33), r.call(Vector3(0.05, 0.09, 0.05)), 0.03, false, 2.0, b.orthonormalized())
	egg(c + b * Vector3(0, -0.3, 0.25), r.call(Vector3(0.13, 0.22, 0.16)), 0.02, true, 0.0, b.orthonormalized())
	for i in 5:
		var u := lerpf(-0.08, 0.08, i / 4.0)
		var a := c + b * Vector3(u, -0.14, 0.31)
		tube([a, a + b * Vector3(0, -0.05, 0)], [0.03, 0.006], Color(0.8, 0.76, 0.62), 4)

func _interp(x: float, xs: Array, ys: Array) -> float:
	for i in xs.size() - 1:
		if x <= xs[i + 1]:
			return lerpf(ys[i], ys[i + 1], clampf((x - xs[i]) / (xs[i + 1] - xs[i]), 0.0, 1.0))
	return ys[-1]


func _spline(pts: Array, steps: int) -> Array:
	var p := [pts[0] * 2.0 - pts[1]] + pts + [pts[-1] * 2.0 - pts[-2]]
	var out := []
	var segs := p.size() - 3
	for i in steps + 1:
		var u := float(i) / steps * segs
		var s := mini(int(u), segs - 1)
		var t := u - s
		out.append((p[s + 1] as Vector3).cubic_interpolate(p[s + 2], p[s], p[s + 3], t))
	return out


# ------------------------------------------------------------------ superficie
func _at(i: int, j: int, k: int) -> float:
	return f[(i * n.y + j) * n.z + k]


func _sample(arr: PackedFloat32Array, p: Vector3) -> float:
	var q := ((p - LO) / VOX).clamp(Vector3.ZERO, Vector3(n - Vector3i(2, 2, 2)))
	var i := Vector3i(q.floor())
	var fr := q - Vector3(i)
	var r := 0.0
	for di in 2:
		for dj in 2:
			for dk in 2:
				var w := (fr.x if di else 1.0 - fr.x) * (fr.y if dj else 1.0 - fr.y) * (fr.z if dk else 1.0 - fr.z)
				r += w * arr[((i.x + di) * n.y + i.y + dj) * n.z + i.z + dk]
	return r


func _noise(p: Vector3, sc: float, sd: int) -> float:
	var q := p * sc + Vector3.ONE * sd * 17.31
	var i := Vector3i(q.floor())
	var fr := q - Vector3(i)
	fr = fr * fr * (Vector3(3, 3, 3) - 2.0 * fr)
	var r := 0.0
	for di in 2:
		for dj in 2:
			for dk in 2:
				var hh := hash(Vector3i(i.x + di, i.y + dj, i.z + dk) + Vector3i(sd, sd, sd)) % 65536 / 65535.0
				var w := (fr.x if di else 1.0 - fr.x) * (fr.y if dj else 1.0 - fr.y) * (fr.z if dk else 1.0 - fr.z)
				r += w * hh
	return r


## surface nets: un vertice per cella attraversata, un quadrilatero per spigolo attraversato
func _mesh_corpo(st: SurfaceTool) -> void:
	var idx := {}
	var verts: Array = []
	for i in n.x - 1:
		for j in n.y - 1:
			for k in n.z - 1:
				var inside := 0
				for c in 8:
					if _at(i + (c >> 2 & 1), j + (c >> 1 & 1), k + (c & 1)) < 0.0:
						inside += 1
				if inside == 0 or inside == 8:
					continue
				var acc := Vector3.ZERO
				var cnt := 0
				for c in 8:
					var a := Vector3i(c >> 2 & 1, c >> 1 & 1, c & 1)
					for ax in 3:
						if a[ax] == 1:
							continue
						var b := a
						b[ax] = 1
						var fa := _at(i + a.x, j + a.y, k + a.z)
						var fb := _at(i + b.x, j + b.y, k + b.z)
						if (fa < 0.0) != (fb < 0.0):
							var p := Vector3(a)
							p[ax] = fa / (fa - fb)
							acc += p
							cnt += 1
				idx[Vector3i(i, j, k)] = verts.size()
				verts.append(LO + (Vector3(i, j, k) + acc / cnt) * VOX)
	var quads: Array = []
	for i in range(1, n.x - 1):
		for j in range(1, n.y - 1):
			for k in range(1, n.z - 1):
				var here := _at(i, j, k) < 0.0
				for ax in 3:
					var nb := Vector3i(i, j, k)
					nb[ax] += 1
					if nb[ax] >= [n.x, n.y, n.z][ax]:
						continue
					if (_at(nb.x, nb.y, nb.z) < 0.0) == here:
						continue
					var u := Vector3i.ZERO
					var v := Vector3i.ZERO
					u[(ax + 1) % 3] = 1
					v[(ax + 2) % 3] = 1
					var c := Vector3i(i, j, k)
					var q := [c - u - v, c - v, c, c - u]
					if not (idx.has(q[0]) and idx.has(q[1]) and idx.has(q[2]) and idx.has(q[3])):
						continue
					var ids := [idx[q[0]], idx[q[1]], idx[q[2]], idx[q[3]]]
					if not here:
						ids.reverse()
					quads.append(ids)
	# facce irregolari: ogni vertice si sposta un poco a caso (non escono dalla griglia: al massimo un terzo di cella)
	var jr := RandomNumberGenerator.new()
	jr.seed = 5
	for vi in verts.size():
		verts[vi] += Vector3(jr.randf_range(-1, 1), jr.randf_range(-1, 1), jr.randf_range(-1, 1)) * VOX * 0.33
	var vn := []          # liscio: normale e colore per vertice, presi dal campo
	var vc := []
	if liscio:
		for v: Vector3 in verts:
			var g := _grad(v)
			vn.append(g)
			var cl := _colore(v, g)
			cl.a = 1.0
			vc.append(cl)
	for qd in quads:
		# la diagonale del quadrato cambia a caso: niente strisce parallele
		var tris := [[qd[0], qd[1], qd[2]], [qd[0], qd[2], qd[3]]] if jr.randf() < 0.5 else [[qd[0], qd[1], qd[3]], [qd[1], qd[2], qd[3]]]
		for tri in tris:
			var a: Vector3 = verts[tri[0]]
			var b: Vector3 = verts[tri[1]]
			var c: Vector3 = verts[tri[2]]
			var nr := (b - a).cross(c - a).normalized()
			# la normale del campo decide il verso
			var mid := (a + b + c) / 3.0
			var g := Vector3(_sample(f, mid + Vector3(0.05, 0, 0)) - _sample(f, mid - Vector3(0.05, 0, 0)),
				_sample(f, mid + Vector3(0, 0.05, 0)) - _sample(f, mid - Vector3(0, 0.05, 0)),
				_sample(f, mid + Vector3(0, 0, 0.05)) - _sample(f, mid - Vector3(0, 0, 0.05)))
			if nr.dot(g) < 0.0:
				var tmp := b
				b = c
				c = tmp
				nr = -nr
			if liscio:
				_tri_liscio(st, tri, verts, vn, vc, g)
				continue
			var col := _colore(mid, g.normalized()) * (1.0 + (rng.randf() - 0.5) * 0.14)
			col.a = 1.0
			# Godot: davanti = in senso orario visto da fuori
			for v in [a, c, b]:
				st.set_color(col)
				st.set_normal(nr)
				st.add_vertex(v)


## liscio: il triangolo con normale e colore di ogni suo vertice, girato in modo da guardare fuori (g)
func _tri_liscio(st: SurfaceTool, tri: Array, verts: Array, vn: Array, vc: Array, g: Vector3) -> void:
	var a: Vector3 = verts[tri[0]]
	var b: Vector3 = verts[tri[1]]
	var c: Vector3 = verts[tri[2]]
	var order: Array = [tri[0], tri[2], tri[1]] if (b - a).cross(c - a).dot(g) >= 0.0 else [tri[0], tri[1], tri[2]]
	for vi in order:
		st.set_color(vc[vi])
		st.set_normal(vn[vi])
		st.add_vertex(verts[vi])


func _grad(p: Vector3) -> Vector3:
	var e := VOX * 0.5
	return Vector3(_sample(f, p + Vector3(e, 0, 0)) - _sample(f, p - Vector3(e, 0, 0)),
		_sample(f, p + Vector3(0, e, 0)) - _sample(f, p - Vector3(0, e, 0)),
		_sample(f, p + Vector3(0, 0, e)) - _sample(f, p - Vector3(0, 0, e))).normalized()


## i colori: carne scuoiata scura con chiazze di pelo d'husky, carne viva, pelle di morto, la faccia strappata, osso
func _colore(p: Vector3, nr: Vector3) -> Color:
	var occ := 0.0
	for hw in [[0.05, 6.0], [0.12, 3.0], [0.25, 1.2]]:
		occ += maxf(0.0, hw[0] - _sample(f, p + nr * hw[0])) * hw[1]
	var ao := clampf(1.0 - occ * 0.8, 0.2, 1.0)
	var tg := roundf(_sample_vicino(tag, p))
	var n1 := _noise(p, 3.0, 1)
	var n2 := _noise(p, 11.0, 2)
	var n3 := _noise(p, 27.0, 3)
	var col: Color
	match int(tg):
		1:
			col = FLESH * (0.6 + 0.6 * n2)
			col = col.lerp(Color(0.75, 0.55, 0.45), clampf((n3 - 0.7) * 4.0, 0.0, 1.0) * 0.6)      # grasso e tendini
		2:
			col = DEAD * (0.7 + 0.5 * n2)
		3:
			col = FUR_WHITE.lerp(FUR_DARK, clampf((nr.y + 0.1) * 2.0, 0.0, 1.0)) * (0.8 + 0.3 * n2)
		4:
			col = BONE * (0.75 + 0.35 * n2)
			col = col.lerp(Color(0.35, 0.28, 0.2), clampf((n3 - 0.55) * 3.0, 0.0, 1.0) * 0.5)
		_:
			# carne scuoiata e livida, con le vene; restano chiazze del pelo dell'husky
			col = SKIN * (0.65 + 0.5 * n1 + 0.2 * (n2 - 0.5))
			col = col.lerp(Color(0.15, 0.05, 0.08), clampf(1.0 - absf(n3 - 0.5) / 0.04, 0.0, 1.0) * 0.7)
			var fur := clampf((_noise(p, 1.6, 9) - 0.52) * 7.0, 0.0, 1.0) * clampf(nr.y + 0.6, 0.0, 1.0)
			var tint := FUR_WHITE.lerp(FUR_GREY, clampf(nr.y + 0.4, 0.0, 1.0)).lerp(FUR_DARK, clampf((nr.y - 0.2) * 2.0, 0.0, 1.0))
			col = col.lerp(tint * (0.8 + 0.3 * n3), fur)
	var hollow := clampf((0.5 - ao) / 0.25, 0.0, 1.0)
	return col * (ao * (1.0 - 0.75 * hollow))


func _sample_vicino(arr: PackedFloat32Array, p: Vector3) -> float:
	var q := Vector3i(((p - LO) / VOX).round()).clamp(Vector3i.ZERO, n - Vector3i.ONE)
	var best := 0.0
	for di in [-1, 0, 1]:
		for dj in [-1, 0, 1]:
			for dk in [-1, 0, 1]:
				var r := (q + Vector3i(di, dj, dk)).clamp(Vector3i.ZERO, n - Vector3i.ONE)
				best = maxf(best, arr[(r.x * n.y + r.y) * n.z + r.z])
	return best

func _mesh_tubi(st: SurfaceTool) -> void:
	for tb in tubes:
		var pts: Array = tb[0]
		var radii: Array = tb[1]
		var col: Color = tb[2]
		var sides: int = tb[3]
		var path: Array = _spline(pts, int(tb[4])) if pts.size() > 2 else [pts[0], pts[1]]
		var nn := path.size() - 1
		var rings: Array = []
		var normal := Vector3.ZERO
		for i in path.size():
			var d: Vector3 = (path[mini(i + 1, nn)] - path[maxi(i - 1, 0)]).normalized()
			if normal == Vector3.ZERO:
				normal = d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT)
			normal = (normal - d * normal.dot(d)).normalized()
			var side := d.cross(normal)
			var t := float(i) / nn
			var r := _interp(t, _lin(radii.size()), radii)
			var ring := []
			for j in sides:
				var a := TAU * j / sides
				var rr := r * (1.0 + rng.randf_range(-1.0, 1.0) * float(tb[5]))       # sezione irregolare: muscolo, non tubo
				ring.append(path[i] + normal * cos(a) * rr + side * sin(a) * rr)
			rings.append(ring)
		for i in nn:
			for j in sides:
				var a: Vector3 = rings[i][j]
				var b: Vector3 = rings[i][(j + 1) % sides]
				var c: Vector3 = rings[i + 1][j]
				var d: Vector3 = rings[i + 1][(j + 1) % sides]
				_tri(st, a, c, b, col, path[i])
				_tri(st, b, c, d, col, path[i])
		for e in [0, nn]:
			for j in sides:
				var a: Vector3 = rings[e][j]
				var b: Vector3 = rings[e][(j + 1) % sides]
				if e == 0:
					_tri(st, path[0], a, b, col, path[1])
				else:
					_tri(st, path[nn], b, a, col, path[nn - 1])


func _lin(cnt: int) -> Array:
	var out := []
	for i in cnt:
		out.append(float(i) / maxf(1.0, cnt - 1))
	return out


## un triangolo che guarda lontano da "dentro" (l'asse del tubo)
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, dentro: Vector3) -> void:
	var nr := (b - a).cross(c - a).normalized()
	if nr.dot((a + b + c) / 3.0 - dentro) < 0.0:
		var tmp := b
		b = c
		c = tmp
		nr = -nr
	var t2 := b
	b = c
	c = t2
	var cc := col * (1.0 if liscio else rng.randf_range(0.9, 1.1))
	cc.a = 1.0
	for v in [a, b, c]:
		st.set_color(cc)
		st.set_normal((v - dentro).normalized() if liscio else nr)
		st.add_vertex(v)


## costruisce la Cosa: una mesh a facce piene con i colori per vertice
static func costruisci(liscia := false) -> ArrayMesh:
	var s := CosaScultura.new()
	s.liscio = liscia
	s.body()
	s.head()
	s.legs()
	for t in [[Vector3(0.45, 2.45, -0.15), Vector3(1, 0.1, 0.1), 0.16], [Vector3(0.42, 2.15, 0.3), Vector3(1, -0.2, 0.3), 0.13],
			[Vector3(-0.44, 2.3, 0.0), Vector3(-1, 0.1, 0.2), 0.15], [Vector3(-0.42, 2.0, 0.45), Vector3(-1, -0.3, 0.1), 0.12]]:
		s.trapped(t[0], t[1], t[2])
	s.taken()
	s.tentacoli()
	s.testa_sul_corpo()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	s._mesh_corpo(st)
	s._mesh_tubi(st)
	return st.commit()
