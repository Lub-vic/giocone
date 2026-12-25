class_name CosaCarne
extends RefCounted
## LA COSA, il modello rifinito (23 dic): stesse ossa e stessa impostazione di cosa_pezzi.gd, ma ogni parte e' modellata
## invece che fatta di prismi: muscoli e tendini negli arti, cranio di cane scolpito con gengive e zanne, facce d'uomo col
## viso vero (orbite, zigomi, bocca che si tira quando la mandibola si apre), pelle tesa sulle costole, vertebre, pelo a ciocche.
## Resta low poly, a facce piatte: i triangoli sono quasi quelli di prima, spesi dove si guarda.
## Gli arti sono una pelle sola, col peso che passa da un osso all'altro nel gomito: niente palle sulle giunture.
## Lo scheletro lo fa CosaPezzi: qui non nascono ossa, cosi' le mosse di cosa.tscn restano valide.
## CUSTOM0 di ogni vertice: xyz = posto nella trama, gia schiacciato lungo le fibre (o il pelo), w = materia, per la trama di disegno.gdshader.

const NIENTE := -1.0      # occhi, buchi: tinta esatta
const CARNE := 1.0
const PELLE := 2.0
const PELO := 3.0
const OSSO := 4.0

const SKIN := CosaPezzi.SKIN
const FLESH := CosaPezzi.FLESH
const DEAD := CosaPezzi.DEAD
const PALLIDO := CosaPezzi.PALLIDO
const TENTACOLO := CosaPezzi.TENTACOLO
const DENTE := CosaPezzi.DENTE
const BUIO := CosaPezzi.BUIO
const OSSEO := Color(0.46, 0.38, 0.27)
const GENGIVA := Color(0.3, 0.055, 0.075)
const CAPELLI := Color(0.07, 0.06, 0.07)
const HC := CosaPezzi.HC

var base: CosaPezzi
var ix := {}
var perno := {}
var rng := RandomNumberGenerator.new()
var osso := 0
var peso := Callable()
var materia := CARNE
var asse := Vector3.UP

var _v := PackedVector3Array()      # tre per triangolo
var _c := PackedColorArray()
var _b: Array = []
var _w: Array = []
var _m := PackedColorArray()


static func crea() -> CosaCarne:
	var s := CosaCarne.new()
	s.base = CosaPezzi.crea()
	s.ix = s.base.ix
	for o in s.base.ossa:
		s.perno[o[0]] = o[2]
	s.rng.seed = 41
	s.corpo()
	s.collo()
	s.testa()
	s.zampe()
	s.braccia()
	s.coda()
	s.tentacoli()
	s.facce()
	return s


# ------------------------------------------------------------------ triangoli
func _tri(a: Vector3, b: Vector3, c: Vector3, col: Color, dentro: Vector3, tp: Array = []) -> void:
	var nr := (b - a).cross(c - a)
	if nr.length_squared() < 1e-13:
		return
	nr = nr.normalized()
	var mid := (a + b + c) / 3.0
	if nr.dot(mid - dentro) < 0.0:
		var t := b
		b = c
		c = t
		if not tp.is_empty():
			tp = [tp[0], tp[2], tp[1]]
	if tp.is_empty():
		tp = [_piano(a), _piano(b), _piano(c)]
	var cc := col
	if materia != NIENTE:
		if materia == CARNE or materia == PELLE:
			cc = _chiazze(cc, mid)
		cc = cc * rng.randf_range(0.9, 1.1) * lerpf(0.55, 1.0, clampf(mid.y / 2.6, 0.0, 1.0))
	cc.a = 1.0
	for k: int in [0, 2, 1]:
		var v: Vector3 = [a, b, c][k]
		var q: Vector3 = tp[k]
		_v.append(v)
		_c.append(cc)
		_m.append(Color(q.x, q.y, q.z, materia))
		if peso.is_valid():
			var bw: Array = peso.call(v)
			_b.append(bw[0])
			_w.append(bw[1])
		else:
			_b.append(PackedInt32Array([osso, 0, 0, 0]))
			_w.append(PackedFloat32Array([1, 0, 0, 0]))


func _piano(p: Vector3) -> Vector3:
	return p - asse * p.dot(asse) * 0.88


## lividi, carne morta, carne viva: gli stessi colori di prima, ma sfumano uno nell'altro invece di fare toppe
func _chiazze(c: Color, p: Vector3) -> Color:
	var a := base._noise(p, 1.1, 3)
	var d := base._noise(p, 3.4, 8)
	c = c.lerp(Color(0.21, 0.1, 0.2), smoothstep(0.55, 0.9, a) * 0.5)
	c = c.lerp(Color(0.33, 0.34, 0.18), smoothstep(0.44, 0.15, a) * 0.5)
	return c.lerp(Color(0.52, 0.09, 0.11), smoothstep(0.62, 0.85, d) * 0.45)


func _col(v: Variant, p: Vector3, u: float, a: float) -> Color:
	return v if v is Color else (v as Callable).call(p, u, a)


## un tubo modellato lungo una linea curva. raggio(u, ang) -> raggio; ang 0 guarda verso "su". Gli anelli sono sfalsati
## di mezzo passo: facce a rombi, senza le strisce dritte dei prismi.
func loft(pts: Array, raggio: Callable, lati: int, passi: int, col: Variant, su := Vector3.UP, schiaccia := 1.0) -> void:
	var c: Array = base._spline(pts, passi)
	var anelli: Array = []
	var n := su
	var trama: Array = []
	var via := rng.randf() * 20.0
	var rm := maxf(raggio.call(0.4, 0.0), 0.03)
	var corso := 0.0
	for i in passi + 1:
		if i > 0:
			corso += (c[i] as Vector3).distance_to(c[i - 1])
		var d: Vector3 = ((c[mini(i + 1, passi)] as Vector3) - (c[maxi(i - 1, 0)] as Vector3)).normalized()
		n = n - d * n.dot(d)
		if n.length() < 0.05:
			n = d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.BACK)
		n = n.normalized()
		var s := d.cross(n)
		var u := float(i) / passi
		var an: Array = []
		var tr: Array = []
		for j in lati:
			var a := TAU * (j + 0.5 * (i % 2)) / lati
			var r: float = raggio.call(u, a)
			an.append((c[i] as Vector3) + (n * cos(a) + s * sin(a) * schiaccia) * r)
			tr.append(Vector3(cos(a) * rm + via, corso * 0.13, sin(a) * rm))
		anelli.append(an)
		trama.append(tr)
	for i in passi:
		var dentro: Vector3 = ((c[i] as Vector3) + (c[i + 1] as Vector3)) * 0.5
		asse = ((c[i + 1] as Vector3) - (c[i] as Vector3)).normalized()
		var ta: Array = trama[i]
		var tb: Array = trama[i + 1]
		for j in lati:
			var j1 := (j + 1) % lati
			var a0: Vector3 = anelli[i][j]
			var a1: Vector3 = anelli[i][(j + 1) % lati]
			var b0: Vector3 = anelli[i + 1][j]
			var b1: Vector3 = anelli[i + 1][(j + 1) % lati]
			var cc := _col(col, (a0 + b0) * 0.5, (i + 0.5) / passi, TAU * (j + 0.5) / lati)
			if i % 2 == 0:
				_tri(a0, a1, b0, cc, dentro, [ta[j], ta[j1], tb[j]])
				_tri(a1, b1, b0, cc, dentro, [ta[j1], tb[j1], tb[j]])
			else:
				_tri(a0, b1, b0, cc, dentro, [ta[j], tb[j1], tb[j]])
				_tri(a0, a1, b1, cc, dentro, [ta[j], ta[j1], tb[j1]])
	for e in [0, passi]:
		var an: Array = anelli[e]
		var verso: Vector3 = (c[1] as Vector3) - (c[0] as Vector3) if e == 0 else (c[passi - 1] as Vector3) - (c[passi] as Vector3)
		for j in lati:
			_tri(c[e], an[j], an[(j + 1) % lati], _col(col, c[e], float(e) / passi, 0.0), (c[e] as Vector3) + verso)


## una superficie chiusa a meridiani e paralleli: forma(d) -> [punto, colore], d = direzione (y = poli).
## davanti > 0 addensa i meridiani verso +z, dove sta il viso
func sfera(lon: int, lat: int, forma: Callable, centro: Vector3, davanti := 0.0) -> void:
	var righe: Array = []
	for i in lat + 1:
		var th := PI * i / lat
		var r: Array = []
		for j in lon:
			var t := TAU * (j + 0.5 * (i % 2)) / lon - PI
			t -= davanti * sin(t)
			r.append(forma.call(Vector3(sin(th) * sin(t), cos(th), sin(th) * cos(t))))
		righe.append(r)
	for i in lat:
		for j in lon:
			var a0: Array = righe[i][j]
			var a1: Array = righe[i][(j + 1) % lon]
			var b0: Array = righe[i + 1][j]
			var b1: Array = righe[i + 1][(j + 1) % lon]
			var k1: Array = [a0, a1, b0] if i % 2 == 0 else [a0, b1, b0]
			var k2: Array = [a1, b1, b0] if i % 2 == 0 else [a0, a1, b1]
			for k: Array in [k1, k2]:
				_tri(k[0][0], k[1][0], k[2][0], ((k[0][1] as Color) + k[1][1] + k[2][1]) / 3.0, centro)


## una massa di carne: ellissoide con bozzi suoi
func massa(c: Vector3, r: Vector3, col: Color, bas := Basis.IDENTITY, lon := 9, lat := 6, bozzi := 0.18) -> void:
	var sd := rng.randi() % 100
	asse = bas.z
	sfera(lon, lat, func(d: Vector3) -> Array:
		var k := 1.0 + (base._noise(d, 1.9, sd) - 0.5) * 2.0 * bozzi
		return [c + bas * (d * r * k), col], c)


## dente, artiglio o sperone: un cono a quattro facce che si incurva
func punta(a: Vector3, b: Vector3, r: float, col: Color, curva := Vector3.ZERO) -> void:
	var m := a.lerp(b, 0.55) + curva
	var d := (b - a).normalized()
	var s := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var t := d.cross(s)
	asse = d
	for j in 4:
		var p := s * cos(TAU * j / 4.0) + t * sin(TAU * j / 4.0)
		var q := s * cos(TAU * (j + 1) / 4.0) + t * sin(TAU * (j + 1) / 4.0)
		_tri(a + p * r, a + q * r, m + p * r * 0.62, col * 0.8, a.lerp(m, 0.5))
		_tri(a + q * r, m + q * r * 0.62, m + p * r * 0.62, col * 0.8, a.lerp(m, 0.5))
		_tri(m + p * r * 0.62, m + q * r * 0.62, b, col, m)


## un filo di carne teso fra due parti: si assottiglia nel mezzo. Ogni capo segue il suo osso, quindi si stira
func filo(a: Vector3, b: Vector3, r: float, ba: int, bb: int, cala := 0.05, col := FLESH) -> void:
	var prima := peso
	var ab := b - a
	peso = func(v: Vector3) -> Array:
		var t := clampf((v - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		return [PackedInt32Array([ba, bb, 0, 0]), PackedFloat32Array([1.0 - t, t, 0, 0])]
	loft([a, a.lerp(b, 0.5) + Vector3(0, -cala, 0), b], func(u: float, _a: float) -> float:
		return r * (0.4 + 1.9 * pow(absf(u - 0.5), 1.5) * 1.6), 3, 4, col)
	peso = prima


## una ciocca di pelo: lama piegata, attaccata a p, che segue "verso" e si stacca un poco dalla pelle
func ciocca(p: Vector3, n: Vector3, verso: Vector3, lung: float, larga: float, col: Color) -> void:
	var d := (verso - n * verso.dot(n)).normalized()
	var s := d.cross(n).normalized() * larga
	var cima := p + d * lung + n * lung * rng.randf_range(0.02, 0.2) + s * rng.randf_range(-0.8, 0.8)
	var schiena := p + d * lung * 0.35 + n * larga * 0.6
	materia = PELO
	asse = (cima - p).normalized()
	_tri(p - s, schiena, cima, col, p - n)
	_tri(schiena, p + s, cima, col * 0.86, p - n)


func _manto(p: Vector3, alto: float) -> Color:
	var g := base._noise(p, 2.6, 21)
	return CosaPezzi.FUR_WHITE.lerp(CosaPezzi.FUR_GREY, smoothstep(-0.5, 0.2, alto)).lerp(CosaPezzi.FUR_DARK, clampf(smoothstep(0.1, 0.8, alto) * 0.75 + (g - 0.5) * 0.7, 0.0, 1.0))


## peso lungo un arto: osso intero, e passa al successivo solo attorno alla giuntura
func _peso_arto(giunti: Array, ossa: Array, sfuma := 0.13) -> Callable:
	return func(v: Vector3) -> Array:
		var best := 1e9
		var s := 0
		var t := 0.0
		for i in giunti.size() - 1:
			var a: Vector3 = giunti[i]
			var ab: Vector3 = (giunti[i + 1] as Vector3) - a
			var tt := clampf((v - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			var d := v.distance_squared_to(a + ab * tt)
			if d < best:
				best = d
				s = i
				t = tt * ab.length()
		var l: float = (giunti[s + 1] as Vector3).distance_to(giunti[s])
		var o: int = ossa[s]
		var o2 := o
		var w := 0.0
		if s + 1 < ossa.size() and l - t < sfuma:
			o2 = ossa[s + 1]
			w = 0.5 * (1.0 - (l - t) / sfuma)
		elif s > 0 and t < sfuma:
			o2 = ossa[s - 1]
			w = 0.5 * (1.0 - t / sfuma)
		return [PackedInt32Array([o, o2, 0, 0]), PackedFloat32Array([1.0 - w, w, 0, 0])]


static func _g(x: float, c: float, l: float) -> float:
	var q := (x - c) / l
	return exp(-q * q)


## quanto un angolo e' vicino a un altro (1 = li', 0 = lontano)
static func _lato(a: float, c: float, l := 0.8) -> float:
	return _g(wrapf(a - c, -PI, PI), 0.0, l)


## una mano: palmo largo coi tendini, dita coi nodi, unghie nere. Le dita di un morto: lunghe, secche, storte
func mano(wr: Vector3, fwd: Vector3, size: float, col: Color, dita := 5) -> void:
	fwd = fwd.normalized()
	var side := fwd.cross(Vector3.UP)
	side = Vector3.RIGHT if side.length() < 0.1 else side.normalized()
	var giu := fwd.cross(side).normalized()
	if giu.y > 0.0:
		giu = -giu
	var mat := materia
	# il palmo: stretto al polso, largo alle nocche, piatto
	loft([wr - fwd * size * 0.08, wr + fwd * size * 0.16, wr + fwd * size * 0.42], func(u: float, a: float) -> float:
		return size * lerpf(0.12, 0.27, smoothstep(0.0, 0.8, u)) * (1.0 + 0.1 * cos(a * 4.0)) * (1.0 - 0.62 * absf(cos(a)) * smoothstep(0.0, 0.5, u)),
		7, 3, col, -giu)
	for i in dita:
		var pollice := i == 0
		var f := i / float(dita - 1)
		var a := lerpf(-0.55, 0.5, f) + rng.randf_range(-0.1, 0.1)
		var nocca := wr + fwd * size * (0.42 - 0.12 * absf(f - 0.45)) + side * size * lerpf(-0.24, 0.22, f)
		var dir := (fwd * cos(a) + side * sin(a)).normalized()
		if pollice:
			nocca = wr + fwd * size * 0.14 - side * size * 0.17
			dir = (side * -0.8 + fwd * 0.5 + giu * 0.3).normalized()
		var l: float = size * (0.62 if pollice else [0.9, 1.08, 1.0, 0.8][mini(i - 1, 3)] * rng.randf_range(0.92, 1.1))
		var curl := rng.randf_range(0.3, 0.7)
		var k1 := nocca + dir * l * 0.4 - giu * l * 0.05
		var k2 := k1 + (dir + giu * curl).normalized() * l * 0.33
		var k3 := k2 + (dir + giu * curl * 2.0).normalized() * l * 0.2
		materia = mat
		loft([nocca - dir * size * 0.06, k1, k2, k3], func(u: float, _a: float) -> float:
			return size * (lerpf(0.062, 0.036, u) + 0.022 * _g(u, 0.35, 0.09) + 0.016 * _g(u, 0.68, 0.08)), 4, 6,
			func(_p: Vector3, u: float, _a: float) -> Color: return col.lerp(Color(0.1, 0.05, 0.08), smoothstep(0.45, 1.0, u) * 0.75), -giu)
		materia = OSSO
		punta(k3 - (k3 - k2).normalized() * size * 0.03, k3 + (dir + giu * curl * 2.6).normalized() * size * 0.2, size * 0.036, Color(0.13, 0.1, 0.09), -giu * size * 0.02)
	materia = mat


# ------------------------------------------------------------------ il corpo
func corpo() -> void:
	var cp: int = ix["corpo"]
	osso = cp
	# dentro la gabbia: polmoni sgonfi, e budella che pendono dalla vita
	materia = CARNE
	massa(Vector3(0.12, 2.62, 0.45), Vector3(0.24, 0.42, 0.55), FLESH * 0.5, Basis.IDENTITY, 8, 6, 0.25)
	massa(Vector3(-0.16, 2.5, 0.25), Vector3(0.2, 0.36, 0.5), FLESH * 0.6, Basis.IDENTITY, 8, 6, 0.25)
	for k in 3:
		var x := [0.12, -0.14, 0.02][k] as float
		loft([Vector3(x, 2.35, 0.25 - k * 0.2), Vector3(x * 2.0, 1.95, 0.05 - k * 0.12), Vector3(x * 0.4, 1.72 - k * 0.07, -0.25), Vector3(-x * 1.4, 2.0, -0.45), Vector3(0, 2.45, -0.6)],
			func(u: float, _a: float) -> float: return 0.075 * (1.0 + 0.22 * sin(u * 34.0 + k)), 5, 11, Color(0.42, 0.2, 0.19) * (0.75 + 0.1 * k))
	# la vita: colonna e muscoli tirati, stretta
	loft([Vector3(0, 2.95, 0.0), Vector3(0, 2.76, -0.7), Vector3(0, 2.46, -1.2), Vector3(0, 2.3, -1.75)], func(u: float, a: float) -> float:
		return base._interp(u, [0.0, 0.4, 0.62, 0.85, 1.0], [0.3, 0.19, 0.25, 0.4, 0.2]) * (1.0 + 0.13 * cos(a * 5.0 + u * 4.0) + 0.18 * _g(u, 0.82, 0.16) * absf(sin(a))), 11, 9, SKIN)
	# il bacino che spinge sotto la pelle e le scapole
	for s in [-1.0, 1.0]:
		loft([Vector3(s * 0.16, 2.72, -1.15), Vector3(s * 0.4, 2.66, -1.4), Vector3(s * 0.42, 2.38, -1.75)], func(u: float, _a: float) -> float:
			return 0.13 * (1.0 - absf(u - 0.45) * 0.9), 5, 4, SKIN * 1.15, Vector3.UP, 0.6)
		loft([Vector3(s * 0.2, 3.42, 0.35), Vector3(s * 0.42, 3.22, 0.72), Vector3(s * 0.44, 2.85, 1.05)], func(u: float, a: float) -> float:
			return lerpf(0.15, 0.24, smoothstep(0.0, 0.8, u)) * (1.0 + 0.12 * cos(a * 4.0)), 8, 5, SKIN * 1.05, Vector3.UP, 0.75)
	_pelle_dorso()
	_costole()
	# le vertebre: spuntano dalla pelle in fila, ognuna con la sua lama storta
	materia = OSSO
	var z := -1.85
	var k := 0
	while z < 1.2:
		var y := base.dorso(z)
		var grande := lerpf(0.75, 1.25, base._noise(Vector3(z, 0, 0), 2.0, 4))
		massa(Vector3(0, y - 0.03, z), Vector3(0.105, 0.075, 0.085) * grande, OSSEO * 0.85, Basis.IDENTITY, 6, 3, 0.15)
		var su := (0.2 + 0.2 * _g(z, 0.5, 0.7)) * grande
		var st := rng.randf_range(-0.07, 0.07)
		punta(Vector3(0, y, z + 0.02), Vector3(st, y + su, z - 0.2), 0.055 * grande, OSSEO, Vector3(st * 0.3, 0.03, 0.03))
		z += 0.2
		k += 1
	# penne nere, poche e storte: lame sottili
	materia = PELO
	for i in 8:
		var zz := lerpf(-1.3, 0.9, i / 7.0)
		var s := -1.0 if i % 2 else 1.0
		var p := Vector3(s * 0.2, base.dorso(zz) - 0.1, zz)
		var e := p + Vector3(s * rng.randf_range(0.25, 0.55), rng.randf_range(0.45, 0.8), rng.randf_range(-0.4, 0.0))
		var m := p.lerp(e, 0.6) + Vector3(s * 0.06, 0.05, 0)
		asse = (e - p).normalized()
		var lat := asse.cross(Vector3(s, 0.3, 0)).normalized() * 0.075
		_tri(p, m + lat, e, CosaPezzi.PENNA, p - lat)
		_tri(p, m - lat * 0.7, e, CosaPezzi.PENNA * 1.4, p + lat)


## un punto della pelle della schiena: z lungo il dorso, t 0 = cresta, 1 = in fondo al fianco
func _fianco(s: float, zz: float, t: float) -> Vector3:
	var w := base._interp(zz, [-1.85, -1.4, -0.8, -0.35, 0.3, 0.75, 1.2], [0.2, 0.34, 0.2, 0.42, 0.65, 0.66, 0.4])
	var h := base._interp(zz, [-1.85, -1.4, -0.8, -0.35, 0.3, 1.2], [0.35, 0.5, 0.3, 0.75, 1.05, 0.8])
	var a := t * PI * 0.56
	return Vector3(s * w * sin(a), base.dorso(zz) - 0.03 - h * (1.0 - cos(a)) * 0.78, zz + 0.1 * t)


## la pelle: una sola, tesa sulle costole (si contano), lacera in basso; sulla cresta e sulle spalle resta il pelo dell'husky
func _pelle_dorso() -> void:
	var nz := 22
	var nt := 7
	for s in [-1.0, 1.0]:
		var g: Array = []
		for i in nz + 1:
			var zz := lerpf(-1.8, 1.12, i / float(nz))
			var fondo := 0.72 + 0.42 * (base._noise(Vector3(zz * 2.4, s, 0), 1.6, 12) - 0.35)      # l'orlo strappato
			var r: Array = []
			for j in nt + 1:
				var t := fondo * j / nt
				var p := _fianco(s, zz + (0.045 if j % 2 else 0.0), t)
				# fra una costola e l'altra la pelle affonda (le costole sono a passo 0.192)
				var costa := cos((zz + 0.15) / 0.192 * TAU) if zz > -0.2 else 0.0
				var fuori := Vector3(s * sin(t * 1.7), cos(t * 1.7), 0)
				p += fuori * (0.028 * costa * smoothstep(0.2, 0.5, t) + 0.02 * (base._noise(p, 5.0, 2) - 0.5))
				r.append(p)
			g.append(r)
		var dentro := func(p: Vector3) -> Vector3: return Vector3(0, base.dorso(p.z) - 0.55, p.z)
		for i in nz:
			for j in nt:
				var p: Vector3 = (g[i][j] + g[i + 1][j + 1]) * 0.5
				var t := j / float(nt)
				var strappo := base._noise(p, 3.1, 33)
				if t > 0.35 and strappo > 0.7:
					continue
				var pel := base._noise(p, 1.5, 9) + 0.2 * (1.0 - t)
				var c := SKIN * (1.0 + 0.25 * t)
				materia = CARNE
				asse = Vector3(s * 0.5, -0.8, 0.1).normalized()
				if pel > 0.57:
					materia = PELO
					c = _manto(p, 0.9 - 1.3 * t)
					asse = Vector3(s * 0.4 * t, -0.35 * t, -0.9).normalized()
				elif t > 0.35 and strappo > 0.6:
					c = FLESH * 1.1      # carne viva attorno allo strappo
				var d: Vector3 = dentro.call(p)
				if (i + j) % 2:
					_tri(g[i][j], g[i + 1][j], g[i + 1][j + 1], c, d)
					_tri(g[i][j], g[i + 1][j + 1], g[i][j + 1], c, d)
				else:
					_tri(g[i][j], g[i + 1][j], g[i][j + 1], c, d)
					_tri(g[i + 1][j], g[i + 1][j + 1], g[i][j + 1], c, d)
				if pel > 0.57 and (i + j) % 2 == 0:
					var n := (p - d).normalized()
					ciocca(p, n, Vector3(s * 0.35 * t, -0.5 * t, -1.0), rng.randf_range(0.18, 0.32), rng.randf_range(0.035, 0.06), _manto(p, 0.8 - 1.2 * t))
			if i % 2 == 0:      # brandelli che pendono dall'orlo
				materia = CARNE
				var o: Vector3 = g[i][nt]
				var o2: Vector3 = g[i + 1][nt]
				asse = Vector3.DOWN
				_tri(o, o2, o.lerp(o2, 0.4) + Vector3(-s * 0.05, -rng.randf_range(0.12, 0.38), 0), SKIN * 0.9, Vector3(0, o.y, o.z))


func _costole() -> void:
	for s in [-1.0, 1.0]:
		var prima := Vector3.ZERO
		for i in 7:
			var zz := lerpf(-0.15, 1.0, i / 6.0)
			var lung := 1.0 - 0.22 * absf(i - 3.5) / 3.5
			var p1 := _fianco(s, zz, 0.3)
			var p2 := _fianco(s, zz, 0.75)
			var p3 := Vector3(s * 0.5, lerpf(p2.y, 1.95, lung * 0.8), zz + 0.14)
			var p4 := Vector3(s * (0.2 + 0.06 * (i % 3)), lerpf(p2.y, 1.75, lung), zz + 0.1)
			materia = OSSO
			loft([Vector3(s * 0.06, base.dorso(zz) - 0.1, zz), p1, p2, p3, p4], func(u: float, _a: float) -> float:
				return lerpf(0.055, 0.03, u) + 0.018 * _g(u, 0.55, 0.12) - 0.022 * smoothstep(0.88, 1.0, u), 4, 8,
				func(p: Vector3, u: float, _a: float) -> Color: return OSSEO.lerp(FLESH, clampf(0.75 - u * 0.75 + (base._noise(p, 4.0, 7) - 0.5) * 1.2, 0.0, 1.0)), Vector3(s, 0, 0), 0.6)
			materia = CARNE
			if i > 0 and i % 2 == 1:      # tendini fra una costola e l'altra
				filo(prima, p3.lerp(p4, 0.3), 0.022, osso, osso, 0.03)
			prima = p2.lerp(p3, rng.randf_range(0.3, 0.9))


func collo() -> void:
	var c := [Vector3(0.05, 3.08, 0.85), Vector3(0.09, 2.98, 1.15), Vector3(0.14, 2.72, 1.65), Vector3(0.18, 2.42, 2.05), base.h(Vector3(0, 0.02, -0.12))]
	var b1: int = ix["collo"]
	var b2: int = ix["collo2"]
	peso = _peso_arto([perno["corpo"], c[1], c[2], perno["testa"], HC], [ix["corpo"], b1, b2, ix["testa"]], 0.24)
	# corde di muscolo che girano attorno al collo; sotto, la gola aperta
	materia = CARNE
	loft(c, func(u: float, a: float) -> float:
		return base._interp(u, [0.0, 0.2, 0.5, 0.78, 1.0], [0.36, 0.33, 0.235, 0.2, 0.22]) * (1.0 + 0.12 * cos(a * 5.0 + u * 5.0)) * (1.0 - 0.28 * _lato(a, PI, 0.5) * _g(u, 0.55, 0.3)), 12, 11,
		func(p: Vector3, _u: float, a: float) -> Color: return _manto(p, cos(a) + 0.2).lerp(SKIN, 0.35).lerp(FLESH * 1.1, _lato(a, PI, 1.1)))
	# la trachea scoperta, ad anelli
	materia = OSSO
	loft([Vector3(0.1, 2.6, 1.2), Vector3(0.13, 2.45, 1.6), Vector3(0.17, 2.2, 1.98), base.h(Vector3(0, -0.2, -0.1))], func(u: float, _a: float) -> float:
		return 0.065 + 0.013 * sin(u * PI * 13.0), 5, 13, Color(0.42, 0.24, 0.21))
	materia = CARNE
	for k in 4:
		var p: Vector3 = base._lungo(c, 0.35 + 0.15 * k)
		filo(p + Vector3((k % 2) * 0.3 - 0.15, -0.12, 0), p + Vector3(0.02, -0.34, 0.05), 0.02, b1 if k < 2 else b2, b1 if k < 2 else b2, 0.0)
	# la criniera dell'husky, a ciocche folte sopra e ai lati
	for i in 13:
		var u := 0.08 + 0.86 * i / 12.0
		var p: Vector3 = base._lungo(c, u)
		var d := ((base._lungo(c, minf(u + 0.05, 1.0)) as Vector3) - base._lungo(c, u - 0.05)).normalized()
		var su := (Vector3.UP - d * d.y).normalized()
		var la := d.cross(su)
		for j in 7:
			var a := lerpf(-1.65, 1.65, j / 6.0) + rng.randf_range(-0.15, 0.15)
			if absf(a) > 1.2 and rng.randf() < 0.35:
				continue
			var n := su * cos(a) + la * sin(a)
			var r := base._interp(u, [0.0, 0.2, 0.5, 0.78, 1.0], [0.36, 0.33, 0.235, 0.2, 0.22])
			ciocca(p + n * r * 0.95, n, -d + Vector3(0, -0.55 * absf(sin(a)), 0) + la * rng.randf_range(-0.25, 0.25), rng.randf_range(0.26, 0.44), rng.randf_range(0.065, 0.1), _manto(p, cos(a) * 1.1 + 0.1) * rng.randf_range(0.6, 0.95))
	peso = Callable()


# ------------------------------------------------------------------ la testa del cane
func testa() -> void:
	var hb := base.hb
	var h := func(x: float, y: float, z: float) -> Vector3: return HC + hb * Vector3(x, y, z)
	var bt: int = ix["testa"]
	var bm: int = ix["mandibola"]
	osso = bt
	# il cranio scuoiato, a sezioni dalla nuca al naso
	var zs := [-0.36, -0.24, -0.08, 0.08, 0.2, 0.3, 0.4, 0.52, 0.68, 0.84, 0.95, 1.0]
	var sw := [0.1, 0.22, 0.27, 0.285, 0.26, 0.21, 0.17, 0.15, 0.14, 0.135, 0.11, 0.05]
	var sa := [0.06, 0.19, 0.25, 0.25, 0.22, 0.15, 0.085, 0.05, 0.03, 0.02, -0.01, -0.04]
	var sb := [-0.1, -0.17, -0.2, -0.19, -0.18, -0.17, -0.165, -0.16, -0.17, -0.18, -0.16, -0.12]
	var lati := 14
	var g: Array = []
	for i in zs.size():
		var r: Array = []
		for j in lati:
			var a := TAU * (j + 0.5 * (i % 2)) / lati
			var x := sin(a)
			var y := cos(a)
			var z: float = zs[i]
			var alto: float = (sa[i] + sb[i]) * 0.5
			var ry: float = (sa[i] - sb[i]) * 0.5
			var p := Vector3(signf(x) * pow(absf(x), 0.8) * sw[i], alto + signf(y) * pow(absf(y), 0.85) * ry, z)
			var occhio := Vector2(absf(p.x) - 0.19, 0.0).length() * 0.0 + Vector2(p.y - 0.06, p.z - 0.3).length()
			var fianco := smoothstep(0.35, 0.8, absf(x))
			p.x -= signf(p.x) * 0.095 * _g(occhio, 0.0, 0.085) * fianco      # l'orbita
			p.x += signf(p.x) * 0.05 * _g(Vector2(p.y + 0.06, p.z - 0.18).length(), 0.0, 0.1) * fianco      # lo zigomo
			if y > 0.3:
				p.y += 0.055 * _g(absf(p.x), 0.13, 0.05) * _g(z, 0.24, 0.08)      # l'arcata, aggrottata
				p.y += 0.05 * _g(p.x, 0.0, 0.045) * smoothstep(0.1, -0.15, z)      # la cresta sul cranio
				p.y += 0.016 * sin(z * 52.0) * _g(z, 0.55, 0.16)      # il naso arricciato: ringhia
			r.append(p)
		g.append(r)
	materia = CARNE
	for i in zs.size() - 1:
		for j in lati:
			var q := [g[i][j], g[i][(j + 1) % lati], g[i + 1][j], g[i + 1][(j + 1) % lati]]
			var tr := [[0, 1, 2], [1, 3, 2]] if i % 2 == 0 else [[0, 3, 2], [0, 1, 3]]
			for t: Array in tr:
				var m: Vector3 = (q[t[0]] + q[t[1]] + q[t[2]]) / 3.0
				var c := FLESH * 1.05
				if m.z > 0.34 and m.y < -0.09:
					c = GENGIVA * 1.25      # il labbro tirato su, la gengiva
				if m.y > 0.12 and m.z < 0.2:
					c = c.lerp(OSSEO, smoothstep(0.45, 0.75, base._noise(m, 4.0, 14)) * 0.9)      # l'osso affiora in cima
				if absf(m.x) > 0.08 and Vector2(m.y - 0.06, m.z - 0.3).length() < 0.075:
					c = BUIO * 2.0
				asse = (hb * Vector3(m.x * 0.6, 0.25, -1.0)).normalized()
				_tri(h.callv([q[t[0]].x, q[t[0]].y, q[t[0]].z]), h.callv([q[t[1]].x, q[t[1]].y, q[t[1]].z]), h.callv([q[t[2]].x, q[t[2]].y, q[t[2]].z]), c, h.call(0.0, 0.0, m.z))
	# il naso, con le narici
	materia = PELLE
	massa(h.call(0.0, -0.035, 0.98), Vector3(0.075, 0.055, 0.06), Color(0.06, 0.045, 0.05), hb, 7, 5, 0.08)
	for s in [-1.0, 1.0]:
		materia = NIENTE
		massa(h.call(s * 0.145, 0.06, 0.315), Vector3.ONE * 0.038, CosaPezzi.EYE, hb, 6, 4, 0.0)
		materia = CARNE
		# palpebra senza pelle: un anello di muscolo sopra l'occhio
		loft([h.call(s * 0.12, 0.09, 0.41), h.call(s * 0.215, 0.125, 0.32), h.call(s * 0.235, 0.07, 0.21)], func(u: float, _a: float) -> float:
			return 0.03 * (1.15 - absf(u - 0.5)), 4, 3, FLESH * 0.85)
		# il massetere a fili, dallo zigomo alla mandibola: si tira quando la bocca si apre
		for k in 3:
			var su: Vector3 = h.call(s * (0.26 - 0.02 * k), -0.07, 0.02 + 0.11 * k)
			var gi: Vector3 = _jaw(Vector3(s * 0.13, 0.02, 0.08 + 0.12 * k))
			filo(su, gi, 0.04 - 0.008 * k, bt, bm, 0.0, FLESH * 0.9)
		# denti di sopra: lunghi davanti, la zanna, poi i molari
		materia = OSSO
		for k in 7:
			var z := 0.42 + 0.075 * k
			var x := base._interp(z, zs, sw) * 0.72
			var l: float = [0.09, 0.12, 0.1, 0.13, 0.12, 0.25, 0.11][k] * rng.randf_range(0.9, 1.1)
			var a: Vector3 = h.call(s * x, base._interp(z, zs, sb) + 0.03, z)
			punta(a, a + hb * Vector3(s * 0.015, -l, -0.03), 0.032 if k == 5 else 0.024, DENTE, hb * Vector3(0, 0, 0.012))
	for k in 4:
		var a: Vector3 = h.call(lerpf(-0.055, 0.055, k / 3.0), -0.13, 0.965)
		punta(a, a + hb * Vector3(0, -0.075, 0.01), 0.016, DENTE)
	pelle_husky()
	# la mandibola: due rami che si uniscono, con la gengiva e i denti storti
	osso = bm
	for s in [-1.0, 1.0]:
		materia = CARNE
		loft([_jaw(Vector3(s * 0.17, 0.08, -0.06)), _jaw(Vector3(s * 0.14, -0.02, 0.15)), _jaw(Vector3(s * 0.1, -0.01, 0.5)), _jaw(Vector3(s * 0.03, 0.03, 0.86))], func(u: float, _a: float) -> float:
			return base._interp(u, [0.0, 0.25, 0.7, 1.0], [0.05, 0.095, 0.07, 0.05]), 6, 7,
			func(_p: Vector3, _u: float, a: float) -> Color: return FLESH.lerp(GENGIVA, _lato(a, 0.0, 0.9)), hb * Vector3.UP, 0.7)
		materia = OSSO
		for k in 7:
			var f := k / 6.0
			var a := _jaw(Vector3(s * lerpf(0.125, 0.04, f), 0.06, 0.24 + 0.095 * k))
			var l: float = [0.08, 0.1, 0.09, 0.12, 0.1, 0.22, 0.08][k] * rng.randf_range(0.85, 1.15)
			punta(a, a + base.hb * _jb() * Vector3(s * 0.02, l, 0.01), 0.026, DENTE)
	# il fondo della bocca e la lingua, troppo lunga, che pende di lato
	materia = CARNE
	var fb: Array = [_jaw(Vector3(-0.13, 0.0, 0.05)), _jaw(Vector3(0.13, 0.0, 0.05)), _jaw(Vector3(0.09, 0.0, 0.5)), _jaw(Vector3(-0.09, 0.0, 0.5)), _jaw(Vector3(0, 0.02, 0.85))]
	asse = base.hb.z
	_tri(fb[0], fb[1], fb[2], GENGIVA * 0.7, _jaw(Vector3(0, -0.3, 0.3)))
	_tri(fb[0], fb[2], fb[3], GENGIVA * 0.7, _jaw(Vector3(0, -0.3, 0.3)))
	_tri(fb[3], fb[2], fb[4], GENGIVA * 0.7, _jaw(Vector3(0, -0.3, 0.6)))
	loft([_jaw(Vector3(0, 0.04, 0.05)), _jaw(Vector3(0.01, 0.08, 0.35)), _jaw(Vector3(0.05, 0.1, 0.62)), _jaw(Vector3(0.13, 0.02, 0.74)), _jaw(Vector3(0.17, -0.2, 0.74))], func(u: float, _a: float) -> float:
		return 0.075 * (1.0 - 0.75 * smoothstep(0.75, 1.0, u)), 6, 8, Color(0.36, 0.1, 0.13), base.hb.x, 0.32)
	osso = bt


func _jb() -> Basis:
	return Basis(Vector3.RIGHT, 0.85) * Basis(Vector3.FORWARD, 0.25)


func _jaw(v: Vector3) -> Vector3:
	return base.h(Vector3(0, -0.22, 0.0)) + base.hb * _jb() * v


## la faccia dell'husky, un lembo di pelle che pende dal cranio: maschera scura, muso bianco, il buco dell'occhio, l'orecchio
func pelle_husky() -> void:
	var hb := base.hb
	var nu := 8
	var nv := 7
	var g: Array = []
	for v in nv + 1:
		var fv := v / float(nv)
		var r: Array = []
		for u in nu + 1:
			var fu := u / float(nu)
			var att := base.h(Vector3(0.29 + 0.03 * sin(fu * PI), 0.14 - 0.1 * fu, lerpf(-0.18, 0.55, fu)))
			var giu := 0.78 * fv * (0.7 + 0.4 * sin(fu * PI)) * (1.0 + (rng.randf_range(-0.2, 0.12) if v == nv else 0.0))
			var pieghe := 0.035 * sin(fu * 15.0 + fv * 2.0) * fv
			r.append(att + Vector3(0, -giu, 0) + hb.x * (0.13 * sin(fv * 2.4) + pieghe))
		g.append(r)
	var dentro := HC - hb.x * 0.3
	for v in nv:
		for u in nu:
			if (v == 3 and (u == 4 or u == 5)) or (v == nv - 1 and u in [2, 6]):
				continue          # l'occhio vuoto; in fondo e' lacera
			var fu := u / float(nu - 1)
			var fv := v / float(nv - 1)
			var c := CosaPezzi.FUR_DARK.lerp(CosaPezzi.FUR_GREY, smoothstep(0.1, 0.4, fv)).lerp(CosaPezzi.FUR_WHITE * 0.75, smoothstep(0.45, 0.75, fv))
			if absf(fv - 0.42) < 0.2 and fu > 0.4 and fu < 0.9:
				c = CosaPezzi.FUR_DARK * 0.8      # la maschera attorno all'occhio
			materia = PELO
			asse = ((g[v + 1][u] as Vector3) - g[v][u] + hb.z * -0.05).normalized()
			_tri(g[v][u], g[v][u + 1], g[v + 1][u + 1], c, dentro)
			_tri(g[v][u], g[v + 1][u + 1], g[v + 1][u], c * 0.93, dentro)
			if v == nv - 1 or (v % 2 == 0 and u % 2 == 0):
				ciocca(g[v + 1][u], hb.x, Vector3(rng.randf_range(-0.2, 0.2), -1, -0.2), rng.randf_range(0.1, 0.2), 0.04, c)
	materia = PELLE
	massa((g[5][nu] + g[5][nu - 1]) * 0.5 + hb.x * 0.03, Vector3(0.06, 0.05, 0.055), Color(0.05, 0.04, 0.045), Basis.IDENTITY, 6, 4, 0.1)
	# l'orecchio, una conca piegata
	var o: Vector3 = g[0][2]
	var su := (hb.x * 0.35 + Vector3.UP * 0.75 - hb.z * 0.2).normalized()
	var la := su.cross(hb.x).normalized() * 0.12
	var cima := o + su * 0.42
	materia = PELO
	asse = su
	_tri(o - la, o + hb.x * 0.09 + su * 0.12, cima, CosaPezzi.FUR_GREY, o)
	_tri(o + la, o + hb.x * 0.09 + su * 0.12, cima, CosaPezzi.FUR_DARK, o)
	_tri(o - la, o + la, o + hb.x * 0.09 + su * 0.12, FLESH * 0.7, o - su)


# ------------------------------------------------------------------ gli arti
## un arto intero: muscoli = [dove (0..1), quanto e' lungo, da che lato (angolo), quanto sporge]
func _arto(pts: Array, giunti: Array, ossa: Array, raggi: Array, muscoli: Array, col: Variant, su: Vector3, lati := 8, passi := 12) -> void:
	peso = _peso_arto(giunti, ossa)
	var q: Array = pts.duplicate()      # due punti stretti alla giuntura: il gomito fa angolo, non curva da tubo
	var g: Vector3 = pts[2]
	q[2] = g + ((pts[1] as Vector3) - g).normalized() * 0.09
	q.insert(3, g + ((pts[3] as Vector3) - g).normalized() * 0.09)
	loft(q, func(u: float, a: float) -> float:
		var r := base._interp(u, base._lin(raggi.size()), raggi)
		for m: Array in muscoli:
			r += float(m[3]) * _g(u, m[0], m[1]) * _lato(a, m[2])
		return r * (1.0 + 0.06 * cos(a * 4.0 + u * 6.0)), lati, passi, col, su)
	peso = Callable()


func zampe() -> void:
	var cp: int = ix["corpo"]
	for s in [-1.0, 1.0]:
		var lato := "s" if s < 0.0 else "d"
		var top: Vector3 = perno["zampa_" + lato]
		var el: Vector3 = perno["stinco_" + lato]
		var wr: Vector3 = perno["mano_zampa_" + lato]
		var bz: int = ix["zampa_" + lato]
		var bs: int = ix["stinco_" + lato]
		var bm: int = ix["mano_zampa_" + lato]
		materia = CARNE
		osso = cp
		massa(top + Vector3(s * 0.02, 0.0, -0.05), Vector3(0.25, 0.29, 0.27), FLESH * 0.8, Basis(Vector3.FORWARD, s * 0.4), 9, 6, 0.2)
		_arto([top, Vector3(s * 0.7, 2.3, 1.25), el, Vector3(s * 0.93, 0.95, 1.74), wr], [top, el, wr], [bz, bs],
			[0.21, 0.19, 0.105, 0.1, 0.065], [[0.2, 0.13, 0.0, 0.09], [0.26, 0.12, PI, 0.08], [0.5, 0.05, PI, 0.05], [0.62, 0.1, 0.4, 0.055], [0.66, 0.12, -2.4, 0.045]],
			func(p: Vector3, u: float, a: float) -> Color:
				return (FLESH * 0.9).lerp(OSSEO * 0.8, _g(u, 0.5, 0.05) * _lato(a, PI, 1.0) * 0.8).lerp((TENTACOLO if s > 0 else DEAD) * 0.9, smoothstep(0.68, 0.95, u)),
			Vector3(0, 0, 1), 9, 15)
		osso = bs
		materia = OSSO
		punta(el + Vector3(0, 0.0, -0.05), el + Vector3(s * 0.16, 0.34, -0.3), 0.065, OSSEO, Vector3(0, 0.0, -0.06))      # l'ulna fuori dal gomito
		materia = CARNE
		filo(top + Vector3(s * 0.05, -0.35, -0.22), el + Vector3(0, -0.25, -0.12), 0.035, bz, bs, 0.0, FLESH * 0.7)      # un tendine staccato
		osso = bm
		materia = PELLE
		mano(wr, Vector3(s * 0.2, 0, 1), 0.36, TENTACOLO if s > 0 else DEAD)
	# dietro: la zampa del cane
	var an := Vector3(0.45, 1.85, -1.35)
	var gi: Vector3 = perno["garretto"]
	var cav: Vector3 = perno["piede"]
	var bc: int = ix["coscia"]
	var bg: int = ix["garretto"]
	materia = CARNE
	var pl := func(p: Vector3, u: float, a: float) -> Color: return SKIN.lerp(FLESH, _lato(a, 0.6, 0.7) * _g(u, 0.35, 0.2))
	_arto([an + Vector3(0, 0.25, 0), an + Vector3(0.05, -0.25, 0.1), gi, Vector3(0.58, 0.55, -1.72), cav], [an + Vector3(0, 0.25, 0), gi, cav], [bc, bg],
		[0.24, 0.3, 0.14, 0.095, 0.085], [[0.16, 0.14, PI, 0.12], [0.55, 0.09, PI, 0.07], [0.72, 0.06, PI, 0.06]], pl, Vector3(0, 0, 1), 9, 13)
	peso = _peso_arto([an, gi, cav], [bc, bg])
	for i in 26:
		var f := i / 25.0
		var p: Vector3 = base._lungo([an + Vector3(0, 0.1, 0), an + Vector3(0.05, -0.25, 0.0), gi, Vector3(0.58, 0.55, -1.72)], f * 0.95)
		var r := base._interp(f, [0.0, 0.33, 0.7, 1.0], [0.25, 0.3, 0.13, 0.1])
		var a := rng.randf_range(1.2, 4.6)
		var n := Vector3(sin(a), 0.15, cos(a)).normalized()
		ciocca(p + n * r * 0.95, n, Vector3(0, -1, -0.35), rng.randf_range(0.2, 0.34), 0.055, _manto(p, 0.5 - f))
	peso = Callable()
	osso = ix["piede"]
	materia = CARNE
	loft([cav + Vector3(0, 0.02, -0.06), Vector3(0.6, 0.1, -1.46), Vector3(0.6, 0.06, -1.28)], func(u: float, _a: float) -> float: return lerpf(0.085, 0.12, u) * (1.0 - 0.4 * smoothstep(0.8, 1.0, u)), 7, 3, SKIN * 0.8, Vector3.UP, 1.2)
	for k in 4:
		var x := lerpf(-0.12, 0.12, k / 3.0)
		var a := Vector3(0.6 + x * 0.8, 0.09, -1.36)
		var e := Vector3(0.6 + x * 1.35, 0.05, -1.14 - absf(x) * 0.4)
		materia = CARNE
		loft([a, a.lerp(e, 0.5) + Vector3(0, 0.045, 0), e], func(u: float, _a: float) -> float: return 0.05 - 0.018 * u, 5, 3, SKIN * 0.9)
		materia = OSSO
		punta(e, e + Vector3(x * 0.3, -0.035, 0.13), 0.028, Color(0.1, 0.085, 0.08), Vector3(0, 0.02, 0))
	# e la gamba di morto, col ginocchio al contrario: rotula, polpaccio, piede d'uomo
	var am: Vector3 = perno["gamba_morto"]
	var gm: Vector3 = perno["stinco_morto"]
	var cm: Vector3 = perno["piede_morto"]
	materia = PELLE
	_arto([am + Vector3(0.05, 0.12, 0.05), am.lerp(gm, 0.5) + Vector3(0, 0.02, 0.05), gm, gm.lerp(cm, 0.45) + Vector3(0, 0, -0.06), cm], [am, gm, cm], [ix["gamba_morto"], ix["stinco_morto"]],
		[0.19, 0.17, 0.105, 0.1, 0.06], [[0.25, 0.14, PI, 0.05], [0.25, 0.14, 0.0, 0.04], [0.5, 0.05, PI, 0.06], [0.66, 0.11, 0.0, 0.07]], DEAD, Vector3(0, 0, 1), 8, 13)
	osso = ix["piede_morto"]
	loft([cm + Vector3(0, 0.04, -0.09), cm + Vector3(0, 0.02, 0.03), cm + Vector3(-0.01, -0.05, 0.2), cm + Vector3(-0.02, -0.08, 0.32)], func(u: float, _a: float) -> float:
		return base._interp(u, [0.0, 0.3, 0.75, 1.0], [0.06, 0.085, 0.07, 0.04]), 7, 5, DEAD * 0.95, Vector3.UP, 1.35)
	for k in 5:
		var a := cm + Vector3(-0.09 + k * 0.042, -0.075, 0.3 - absf(k - 1.5) * 0.012)
		punta(a, a + Vector3(0, -0.015, 0.1), 0.03 if k == 0 else 0.022, DEAD * 0.75, Vector3(0, 0.02, 0))
	osso = cp


func braccia() -> void:
	var cp: int = ix["corpo"]
	for i in 6:
		var l: Array = base.linee["braccio_%d" % i]
		var bb: int = ix["braccio_%d" % i]
		var ba: int = ix["avambraccio_%d" % i]
		var col := DEAD if i % 3 != 2 else TENTACOLO
		var su: Vector3 = (l[2] - l[0]).normalized()
		var giu: Vector3 = (l[4] - l[2]).normalized()
		var polo := (su - giu).normalized()      # verso la punta del gomito
		osso = cp
		materia = CARNE
		# la carne del dorso si solleva attorno alla spalla
		loft([l[0] - su * 0.2, l[0] + su * 0.02, l[0] + su * 0.16], func(u: float, a: float) -> float: return lerpf(0.27, 0.15, u) * (1.0 + 0.14 * cos(a * 5.0)), 8, 3, FLESH)
		materia = PELLE
		_arto(l, [l[0], l[2], l[4]], [bb, ba], [0.12, 0.125, 0.082, 0.085, 0.05],
			[[0.08, 0.1, 0.0, 0.05], [0.26, 0.11, PI, 0.055], [0.3, 0.1, 0.0, 0.035], [0.5, 0.05, 0.0, 0.075], [0.62, 0.09, 2.2, 0.045], [0.64, 0.1, -1.8, 0.03], [0.95, 0.03, 0.9, 0.02]],
			func(_p: Vector3, u: float, _a: float) -> Color: return FLESH.lerp(col, smoothstep(0.05, 0.28, u)), polo, 8, 14)
		osso = ba
		materia = OSSO
		punta(l[2] + polo * 0.04, l[2] + (su * 0.5 - giu * 0.6).normalized() * 0.3, 0.045, OSSEO, polo * 0.03)
		if i == 1 or i == 4:      # chi era: un polsino strappato, ancora infilato
			materia = PELLE
			var a: Vector3 = l[2].lerp(l[4], 0.42)
			var tela := Color(0.13, 0.14, 0.17) if i == 1 else Color(0.2, 0.13, 0.08)
			loft([l[2].lerp(l[4], 0.08), a, a + giu * 0.14 + Vector3(0, -0.02, 0)], func(u: float, an: float) -> float:
				return lerpf(0.125, 0.16, u) + 0.022 * cos(an * 3.0 + 1.0), 7, 3, tela, polo)
			for k in 4:
				var p := a + giu * 0.12 + polo.rotated(giu, k * 1.7) * 0.14
				asse = giu
				_tri(p, p + polo.rotated(giu, k * 1.7 + 1.2) * 0.12, p + giu * rng.randf_range(0.1, 0.2) + Vector3(0, -0.12, 0), tela * 0.8, a)
		osso = ix["mano_%d" % i]
		materia = PELLE
		mano(l[4], giu, 0.5, col)
	osso = cp


func coda() -> void:
	var t: Array = base.linee["coda"]
	peso = base._peso_catena(t, [0, 2, 4], [ix["coda_0"], ix["coda_1"], ix["coda_2"]])
	materia = CARNE
	loft(t, func(u: float, a: float) -> float:
		return lerpf(0.2, 0.055, pow(u, 0.8)) * (1.0 + 0.1 * cos(a * 4.0 + u * 7.0)) + 0.03 * _lato(a, 0.0, 0.5) * absf(sin(u * 24.0)), 7, 14, TENTACOLO, Vector3(0, 0.3, -1))
	peso = Callable()
	osso = ix["mano_coda"]
	materia = PELLE
	mano(t[-1], Vector3(0.3, -0.3, 0.5), 0.28, DEAD)
	osso = ix["corpo"]


func tentacoli() -> void:
	var ti := 0
	while base.linee.has("tent_%d" % ti):
		var sp: Array = base.linee["tent_%d" % ti][0]
		var r0: float = base.linee["tent_%d" % ti][1]
		peso = base._peso_catena(sp, [0, 4, 7], [ix["tent_%d_0" % ti], ix["tent_%d_1" % ti], ix["tent_%d_2" % ti]])
		# quelli della gola: la radice segue il collo, se no si staccano quando la testa si alza
		var r3: Vector3 = sp[0]
		if r3.z > 1.4:
			var cat := peso
			var col_o: int = ix["collo"] if r3.z < 1.8 else ix["collo2"]
			var fine: Vector3 = sp[3]
			peso = func(v: Vector3) -> Array:
				var t := clampf((v - r3).dot(fine - r3) / (fine - r3).length_squared(), 0.0, 1.0)
				if t >= 1.0:
					return cat.call(v)
				return [PackedInt32Array([col_o, ix["tent_%d_0" % ti], 0, 0]), PackedFloat32Array([1.0 - t, t, 0, 0])]
		materia = CARNE
		loft(sp, func(u: float, _a: float) -> float:
			return r0 * (1.9 * exp(-u * 16.0) + (1.15 - u) * (1.0 + 0.2 * sin(u * 30.0 + ti)) * (1.0 if u < 0.99 else 0.1)), 4, 12,
			func(_p: Vector3, u: float, _a: float) -> Color: return FLESH.lerp(TENTACOLO, smoothstep(0.0, 0.25, u)).lerp(Color(0.13, 0.05, 0.09), smoothstep(0.6, 1.0, u) * 0.7))
		peso = Callable()
		ti += 1


# ------------------------------------------------------------------ le facce
## un viso d'uomo scolpito in una superficie sola: fronte, arcate, orbite, naso, zigomi, guance scavate, bocca spalancata.
## Con la mandibola, la meta' bassa segue l'osso della bocca e le guance si tirano.
func volto(c: Vector3, b: Basis, k: float, col: Color, lon: int, lat: int, bocca := -1, apre := 1.0) -> void:
	var prima := osso
	if bocca >= 0:
		peso = func(v: Vector3) -> Array:
			var p := b.inverse() * (v - c) / k
			var w := smoothstep(-0.14, -0.3, p.y) * smoothstep(-0.16, 0.04, p.z)
			return [PackedInt32Array([prima, bocca, 0, 0]), PackedFloat32Array([1.0 - w, w, 0, 0])]
	materia = PELLE
	asse = b.y
	var sd := rng.randi() % 50
	sfera(lon, lat, func(d: Vector3) -> Array:
		var p := d * Vector3(0.27, 0.35, 0.31)
		var av := smoothstep(0.0, 0.5, d.z)      # quanto e' davanti
		var x := absf(p.x)
		if p.y < 0.0:      # il viso si allunga e si stringe verso il mento
			p.y -= 0.12 * av * smoothstep(-0.05, -0.3, p.y)
			p.x *= 1.0 - 0.38 * smoothstep(-0.05, -0.38, p.y)
			p.z += 0.03 * av * _g(p.y, -0.42, 0.07)
		p.x *= 1.0 - 0.14 * _g(p.y, 0.07, 0.08)      # le tempie
		var cc := col * (1.0 + (base._noise(p * 6.0, 1.0, sd) - 0.5) * 0.25)
		p.z += av * 0.034 * (1.0 - 0.6 * _g(x, 0.0, 0.05)) * _g(p.y + 0.25 * maxf(x - 0.1, 0.0), 0.12, 0.045) * smoothstep(0.24, 0.12, x)      # l'arcata
		var orb := Vector2((x - 0.115) / 0.075, (p.y - 0.04) / 0.058).length()
		p.z -= av * 0.1 * smoothstep(1.25, 0.4, orb)
		cc = cc.lerp(cc * 0.3, av * smoothstep(1.5, 0.8, orb))
		p.z += av * 0.06 * _g(x, 0.0, 0.05) * smoothstep(0.1, -0.05, p.y) * smoothstep(-0.13, -0.085, p.y)      # il naso
		var zig := _g(Vector2(x - 0.18, p.y + 0.06).length(), 0.0, 0.06)
		p += Vector3(signf(p.x) * 0.012, 0, 0.0) * zig
		var gua := _g(Vector2((x - 0.17) * 0.9, p.y + 0.21).length(), 0.0, 0.075)
		p.z -= av * 0.045 * gua
		cc = cc.lerp(cc * 0.55, av * gua)
		var bo := Vector2(x / 0.108, (p.y + 0.24) / (0.095 * apre)).length()
		p.z -= av * 0.19 * smoothstep(1.15, 0.55, bo)
		cc = cc.lerp(GENGIVA, av * _g(bo, 1.15, 0.25) * 0.8).lerp(BUIO, av * smoothstep(1.0, 0.7, bo))
		return [c + b * (p * k), cc], c, 0.55)
	# il fondo nero delle orbite, storto: si legge anche da lontano
	materia = NIENTE
	for s in [-1.0, 1.0]:
		var o := c + b * (Vector3(s * 0.113, 0.036, 0.225) * k)
		var gi := rng.randf_range(0.0, 1.0)
		for j in 7:
			var a0 := TAU * j / 7.0 + gi
			var a1 := TAU * (j + 1) / 7.0 + gi
			_tri(o - b.z * 0.02 * k, o + b * (Vector3(cos(a0) * 0.068, sin(a0) * 0.05 - s * cos(a0) * 0.012, -s * cos(a0) * 0.02) * k), o + b * (Vector3(cos(a1) * 0.068, sin(a1) * 0.05 - s * cos(a1) * 0.012, -s * cos(a1) * 0.02) * k), BUIO, o - b.z)
	# il naso: osso rotto di lato, punta scarnita, le narici nere
	materia = PELLE
	var st := rng.randf_range(-0.012, 0.012)
	loft([c + b * (Vector3(0, 0.1, 0.25) * k), c + b * (Vector3(st, 0.02, 0.315) * k), c + b * (Vector3(-st, -0.055, 0.365) * k), c + b * (Vector3(0, -0.095, 0.3) * k)], func(u: float, _a: float) -> float:
		return k * base._interp(u, [0.0, 0.35, 0.7, 1.0], [0.03, 0.028, 0.045, 0.034]), 6, 5, col * 1.02, b.z)
	materia = NIENTE
	for s in [-1.0, 1.0]:
		var na := c + b * (Vector3(s * 0.02, -0.1, 0.345) * k)
		_tri(na + b * (Vector3(-0.013, 0, -0.02) * k), na + b * (Vector3(0.013, 0, -0.02) * k), na + b * (Vector3(0, 0.012, 0.022) * k), BUIO, na + b.y)
	# denti d'uomo, larghi e corti, sopra e sotto; le orecchie
	materia = OSSO
	for i in 6:
		var f := lerpf(-1.0, 1.0, i / 5.0)
		for m in 2:
			var y := (-0.155 if m == 0 else -0.335)
			var a := c + b * (Vector3(f * 0.075, y, 0.262 - 0.03 * f * f) * k)
			punta(a, a + b * Vector3(0, -0.05 if m == 0 else 0.045, 0.0) * k, 0.017 * k, DENTE * 0.8)
	materia = PELLE
	for s in [-1.0, 1.0]:
		massa(c + b * (Vector3(s * 0.275, -0.01, -0.02) * k), Vector3(0.022, 0.07, 0.05) * k, col * 0.85, b, 6, 4, 0.1)
	# fili di pelle attraverso la bocca
	if bocca >= 0:
		materia = CARNE
		for i in 3:
			var x := [-0.075, 0.03, 0.08][i] as float
			filo(c + b * (Vector3(x, -0.15, 0.27) * k), c + b * (Vector3(x * 0.8, -0.36, 0.27) * k), 0.0065 * k, prima, bocca, 0.0, FLESH * 0.8)
	peso = Callable()
	osso = prima


func facce() -> void:
	var cp: int = ix["corpo"]
	var t2: int = ix["testa2"]
	var fondo: Vector3 = perno["testa2"]
	# la grande testa d'uomo capovolta sulla spalla: il collo a corde che esce dalla carne
	var c := Vector3(0.95, 2.95, 0.85)
	var bf := base._base_faccia(Vector3(1.0, -0.15, 0.55), Vector3(0.15, -1.0, 0.0))
	peso = _peso_arto([fondo - (c - fondo) * 0.5, fondo, c], [cp, t2], 0.16)
	materia = CARNE
	loft([fondo - (c - fondo) * 0.3, fondo, c], func(u: float, a: float) -> float:
		return lerpf(0.36, 0.23, u) * (1.0 + 0.14 * cos(a * 6.0 + u * 2.0)), 12, 5, func(_p: Vector3, u: float, _a: float) -> Color: return FLESH.lerp(PALLIDO * 0.85, u))
	peso = Callable()
	osso = t2
	volto(c, bf, 1.45, PALLIDO, 22, 20, ix["testa2_mascella"])
	# i capelli pendono verso terra (la testa e' capovolta)
	for i in 34:
		var a := rng.randf_range(0.0, TAU)
		var r := sqrt(rng.randf()) * 0.95
		var d := Vector3(cos(a) * r, sqrt(1.0 - r * r) * 0.9 + 0.1, sin(a) * r - 0.25).normalized()
		var p := c + bf * (d * Vector3(0.275, 0.37, 0.31) * 1.45 * 0.97)
		var l := rng.randf_range(0.3, 0.75)
		var s := Vector3(cos(a), 0, sin(a)) * 0.035
		materia = PELO
		asse = Vector3.DOWN
		var m := p + bf * d * 0.05 + Vector3(0, -l * 0.45, 0)
		_tri(p - s, p + s, m + s * 0.8, CAPELLI, c)
		_tri(p - s, m + s * 0.8, m - s * 0.5, CAPELLI * 1.3, c)
		_tri(m - s * 0.5, m + s * 0.8, m + Vector3(rng.randf_range(-0.05, 0.05), -l * 0.55, rng.randf_range(-0.05, 0.05)), CAPELLI, c)
	osso = cp
	# l'uomo assimilato a meta' sul fianco: testa, spalla, clavicola e un braccio teso; la carne lo tiene a fili
	var u := Vector3(-0.78, 2.6, 0.55)
	volto(u, base._base_faccia(Vector3(-1, 0.35, 0.25), Vector3.UP), 0.66, PALLIDO * 0.85, 16, 13)
	materia = PELLE
	loft([u + Vector3(0.3, -0.1, -0.05), u + Vector3(0.12, -0.3, -0.04), u + Vector3(-0.04, -0.34, 0.14)], func(_u: float, _a: float) -> float: return 0.15, 7, 3, DEAD)
	var b0 := u + Vector3(0.0, -0.32, 0.1)
	var b1 := u + Vector3(-0.4, -0.38, 0.42)
	var b2 := u + Vector3(-0.62, -0.62, 0.62)
	loft([b0, b0.lerp(b1, 0.5) + Vector3(0, 0.02, 0), b1, b1.lerp(b2, 0.4), b2], func(q: float, _a: float) -> float:
		return lerpf(0.085, 0.04, q) + 0.02 * _g(q, 0.25, 0.12) + 0.015 * _g(q, 0.68, 0.1), 6, 8, DEAD)
	mano(b2, b2 - b1, 0.26, DEAD)
	materia = CARNE
	for i in 5:
		var a := i * 1.25
		filo(u + Vector3(0.0, 0.22 * cos(a), 0.2 * sin(a)), u + Vector3(0.26, 0.42 * cos(a), 0.42 * sin(a)), 0.035, cp, cp, 0.02)
	# facce piu' piccole che premono da sotto la pelle
	for t in [[Vector3(0.42, 2.3, -1.58), Vector3(1, 0.1, -0.3), 0.5, 0.2], [Vector3(-0.42, 2.25, -1.3), Vector3(-1, 0, 0.1), 0.45, -0.25],
			[Vector3(-0.52, 3.15, 0.95), Vector3(-1, 0.4, 0.3), 0.42, 0.1]]:
		volto(t[0], base._base_faccia(t[1], Vector3(t[3], 1, 0)), t[2], (PALLIDO * 0.8).lerp(SKIN, 0.3), 13, 11)
	# occhi gialli sparsi, ognuno nella sua palpebra
	for p: Vector3 in [Vector3(-0.42, 3.05, 1.0), Vector3(0.4, 3.0, -0.45), Vector3(0.32, 2.25, -1.25), Vector3(-0.3, 3.32, -0.6), Vector3(0.3, 2.8, 1.25)]:
		var n := Vector3(signf(p.x), 0.25, 0.1).normalized()
		materia = CARNE
		massa(p - n * 0.02, Vector3(0.075, 0.06, 0.075), FLESH * 0.7, Basis.IDENTITY, 6, 4, 0.2)
		materia = NIENTE
		massa(p + n * 0.045, Vector3.ONE * 0.034, CosaPezzi.GIALLO, Basis.IDENTITY, 5, 3, 0.0)


# ------------------------------------------------------------------ la mesh
## il buio nelle pieghe: ogni vertice guarda attorno a se' in una griglia della carne e si scurisce dove e' chiuso
func _pieghe() -> void:
	const CELLA := 0.07
	var pieno := {}
	for i in range(0, _v.size(), 3):
		for q: Vector3 in [_v[i], _v[i + 1], _v[i + 2], (_v[i] + _v[i + 1] + _v[i + 2]) / 3.0, (_v[i] + _v[i + 1]) * 0.5, (_v[i + 1] + _v[i + 2]) * 0.5, (_v[i] + _v[i + 2]) * 0.5]:
			pieno[Vector3i((q / CELLA).floor())] = true
	var raggi: Array = []
	for i in 16:
		var y := 1.0 - (i + 0.5) / 8.0
		var a := i * 2.39996
		raggi.append(Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y)))
	var fatti := {}
	for i in _v.size():
		if _m[i].a == NIENTE:
			continue
		var t := i - i % 3
		var n := (_v[t + 2] - _v[t]).cross(_v[t + 1] - _v[t]).normalized()
		var ch := Vector3i((_v[i] * 200.0).round()) * 7 + Vector3i((n * 1.5).round())
		if not fatti.has(ch):
			var chiuso := 0.0
			var tot := 0.0
			for r: Vector3 in raggi:
				var w := r.dot(n)
				if w < 0.1:
					continue
				tot += w
				for d in [0.13, 0.22, 0.34]:
					if pieno.has(Vector3i(((_v[i] + n * 0.03 + r * d) / CELLA).floor())):
						chiuso += w * (1.0 - d)
						break
			fatti[ch] = clampf(1.18 - 0.95 * chiuso / maxf(tot, 0.001), 0.3, 1.12)
		var k: float = fatti[ch]
		_c[i] = Color(_c[i].r * k, _c[i].g * k, _c[i].b * k, 1.0)


func mesh() -> ArrayMesh:
	_pieghe()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_HALF)
	for i in _v.size():
		var t := i - i % 3
		st.set_color(_c[i])
		st.set_normal((_v[t + 2] - _v[t]).cross(_v[t + 1] - _v[t]).normalized())
		st.set_uv(Vector2(_v[i].x, _v[i].y))
		st.set_uv2(Vector2(_v[i].z, 0.0))
		st.set_custom(0, _m[i])
		st.set_bones(_b[i])
		st.set_weights(_w[i])
		st.add_vertex(_v[i])
	return st.commit()
