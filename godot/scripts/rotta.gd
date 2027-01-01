class_name Rotta
extends RefCounted
## La strada di un gruppo che attraversa il mondo negli eventi a sorpresa (esercito, cervi, processione): quanto manca al
## traguardo da ogni punto, girando attorno a case, massi e alberi. Chi la segue devia da lontano, invece di arrivare contro
## l'ostacolo e accalcarsi. Si calcola a pezzi, pochi millesimi per fotogramma, prima che il gruppo parta.

const H := 0.6            # celle per casella
const FERMO := 1.0e6

var sk: W3DSkin
var o := Vector2.ZERO     # l'angolo da cui si parte
var ex := Vector2.RIGHT   # il verso di marcia
var ey := Vector2.DOWN
var nx := 0
var ny := 0
var r := 0.35
var chiuso := PackedByteArray()
var costo := PackedFloat32Array()      # accanto agli ostacoli si passa malvolentieri: gli si gira largo
var d := PackedFloat32Array()
var orlo := PackedFloat32Array()       # come d, ma anche a filo degli ostacoli: chi ci finisce spinto ne esce andando avanti
var lunga := 0.0          # fin dove arriva la strada, in celle dalla partenza
var pronta := false
var _fase := 0
var _i := 0
var _giro := 0
var _mosso := false
var _nata := 0


func _init(pelle: W3DSkin, p: Vector2, dir: Vector2, da: float, a: float, mezza: float, raggio := 0.35) -> void:
	sk = pelle
	r = raggio
	ex = dir.normalized()
	ey = Vector2(-ex.y, ex.x)
	o = p + ex * da - ey * mezza
	nx = int((a - da) / H)
	ny = int(mezza * 2.0 / H)
	chiuso.resize(nx * ny)
	costo.resize(nx * ny)
	costo.fill(1.0)
	d.resize(nx * ny)
	d.fill(FERMO)


## un pezzo di conto, al massimo `ms` millesimi. true = finita
func avanza(ms: float) -> bool:
	if _nata == 0:
		_nata = Time.get_ticks_msec()
	if _fase == 0 and _i == 0 and Time.get_ticks_msec() - _nata < 2500 and not _terreno():
		return false
	var fine := Time.get_ticks_usec() + int(ms * 1000.0)
	while not pronta and Time.get_ticks_usec() < fine:
		match _fase:
			0:      # dove non si passa
				for k in 24:
					if _i >= nx * ny:
						break
					var q := o + ex * ((_i % nx) + 0.5) * H + ey * ((_i / nx) + 0.5) * H
					if not Ingombri.libero(sk, q, r):
						chiuso[_i] = 1
					_i += 1
				if _i >= nx * ny:
					_fase = 1
					_i = 0
			1:
				_largo()
				_traguardo()
				_fase = 2
			2:      # passate in quattro versi finche' i conti non cambiano piu'
				_riga(_i)
				_i += 1
				if _i >= ny:
					_i = 0
					_giro += 1
					if _giro % 4 == 0:
						if not _mosso or _giro >= 16:
							_bordo()
							pronta = true
						_mosso = false
	return pronta


## i blocchi di mondo da attraversare ci sono gia'? (quelli lontani arrivano poco dopo)
func _terreno() -> bool:
	for x in range(0, mini(nx, int(54.0 / H)), 6):
		for y: float in [0.25, 0.5, 0.75]:
			var q := o + ex * x * H + ey * y * ny * H - sk.world_off
			if not sk.chunks.has(Vector2i((q / sk.CHS).floor())):
				return false
	return true


## il traguardo e' il punto piu' lontano a cui si arriva davvero dalla partenza: in fondo puo' esserci un fiume o un muro
func _traguardo() -> void:
	var visto := PackedByteArray()
	visto.resize(nx * ny)
	var meglio := PackedInt32Array()
	var lontano := -1
	for x0 in mini(nx, int(18.0 / H)):
		for y0 in ny:
			var k0 := y0 * nx + x0
			if chiuso[k0] == 1 or visto[k0] == 1:
				continue
			visto[k0] = 1
			var zona := PackedInt32Array([k0])
			var i := 0
			var fin := x0
			while i < zona.size():
				var k := zona[i]
				i += 1
				var x := k % nx
				fin = maxi(fin, x)
				for n: int in [k - 1 if x > 0 else -1, k + 1 if x < nx - 1 else -1, k - nx, k + nx]:
					if n >= 0 and n < nx * ny and visto[n] == 0 and chiuso[n] == 0:
						visto[n] = 1
						zona.append(n)
			if fin > lontano or (fin == lontano and zona.size() > meglio.size()):
				lontano = fin
				meglio = zona
	lunga = (lontano + 1) * H
	for k: int in meglio:
		if k % nx >= lontano - 1:
			d[k] = 0.0


func _bordo() -> void:
	orlo = d.duplicate()
	for giro in 2:
		var era := orlo.duplicate()
		for y in ny:
			for x in nx:
				var k := y * nx + x
				if era[k] < FERMO * 0.5:
					continue
				var n := FERMO
				for dy in range(maxi(y - 1, 0), mini(y + 2, ny)):
					for dx in range(maxi(x - 1, 0), mini(x + 2, nx)):
						n = minf(n, era[dy * nx + dx] + H * (2.0 if dx == x or dy == y else 2.8))
				if n < FERMO * 0.5:
					orlo[k] = n


func _largo() -> void:
	for y in ny:
		for x in nx:
			if chiuso[y * nx + x] == 1:
				for dy in range(maxi(y - 2, 0), mini(y + 3, ny)):
					for dx in range(maxi(x - 2, 0), mini(x + 3, nx)):
						var k := dy * nx + dx
						costo[k] = maxf(costo[k], 1.9 if absi(dx - x) < 2 and absi(dy - y) < 2 else 1.35)


func _riga(i: int) -> void:
	var y := i if _giro % 2 == 0 else ny - 1 - i
	var indietro := _giro % 4 < 2
	for j in nx:
		var x := nx - 1 - j if indietro else j
		var k := y * nx + x
		if chiuso[k] == 1:
			continue
		var a := minf(d[k - 1] if x > 0 else FERMO, d[k + 1] if x < nx - 1 else FERMO)
		var b := minf(d[k - nx] if y > 0 else FERMO, d[k + nx] if y < ny - 1 else FERMO)
		var c := costo[k] * H
		var n := minf(a, b) + c
		if absf(a - b) < c:
			n = (a + b + sqrt(2.0 * c * c - (a - b) * (a - b))) * 0.5
		if n < d[k] - 0.0005:
			d[k] = n
			_mosso = true


func _casella(q: Vector2) -> Vector2i:
	var v := q - o
	return Vector2i(floori(v.dot(ex) / H), floori(v.dot(ey) / H))


func _libera(c: Vector2i) -> bool:
	return c.x < 0 or c.y < 0 or c.x >= nx or c.y >= ny or d[c.y * nx + c.x] < FERMO * 0.5      # le sacche cieche valgono come un muro


## si passa dritti per `l` celle?
func dritto(q: Vector2, v: Vector2, l: float) -> bool:
	var x := H
	while x <= l:
		if not _libera(_casella(q + v * x)):
			return false
		x += H
	return true


func _vale(c: Vector2i, se_no: float) -> float:
	if c.x < 0 or c.y < 0 or c.x >= nx or c.y >= ny:
		return se_no
	var x := orlo[c.y * nx + c.x]
	return x if x < FERMO * 0.5 else se_no


## il punto piu' vicino da cui al traguardo ci si arriva, lontano almeno `largo` da chi c'e' gia'. INF = nessuno entro `fin`.
## Piuttosto indietro che avanti: avanti lo si vedrebbe comparire
func posto(q: Vector2, fin: float, altri: Array, largo: float) -> Vector2:
	var c := _casella(q)
	var n := ceili(fin / H)
	var meglio := Vector2.INF
	var quanto := INF
	for y in range(maxi(c.y - n, 0), mini(c.y + n + 1, ny)):
		for x in range(maxi(c.x - n, 0), mini(c.x + n + 1, nx)):
			if d[y * nx + x] > FERMO * 0.5:
				continue
			var l := Vector2(x - c.x, y - c.y).length() * H + maxf(x - c.x, 0.0) * H
			if l >= quanto:
				continue
			var w := o + ex * (x + 0.5) * H + ey * (y + 0.5) * H
			if altri.all(func(g: Vector2) -> bool: return g.distance_to(w) >= largo) and Ingombri.libero(sk, w, r - 0.12):      # il mondo puo' essere arrivato dopo il conto
				quanto = l
				meglio = w
	return meglio


func arriva(q: Vector2) -> bool:
	return _vale(_casella(q), FERMO) < FERMO * 0.5


## da che parte andare da q: dritti verso `verso` se la via e' sgombra, se no dove la strada scende
func verso_da(q: Vector2, verso: Vector2, vista: float) -> Vector2:
	var v := verso.normalized()
	var qui_c := _casella(q)
	if qui_c.x >= 0 and qui_c.x < nx and qui_c.y >= 0 and qui_c.y < ny and not arriva(q):      # spinto fuori strada: ci torna
		var w := posto(q, 2.4, [], 0.0)
		if w != Vector2.INF:
			return (w - q).normalized()
	if dritto(q, v, vista):
		return v
	if dritto(q, ex, vista):
		return ex
	var l := q - o
	var f := Vector2(l.dot(ex), l.dot(ey)) / H - Vector2(0.5, 0.5)
	var c := Vector2i(f.floor())
	var u := f - Vector2(c)
	var g := Vector2.ZERO
	for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:      # la pendenza, mescolata fra le quattro caselle attorno
		var n := c + k
		var qui := _vale(n, FERMO)
		if qui >= FERMO * 0.5:
			continue
		var s := Vector2(_vale(n + Vector2i(1, 0), qui + H) - _vale(n - Vector2i(1, 0), qui + H), _vale(n + Vector2i(0, 1), qui + H) - _vale(n - Vector2i(0, 1), qui + H))
		g += s * ((u.x if k.x == 1 else 1.0 - u.x) * (u.y if k.y == 1 else 1.0 - u.y))
	if g.length() < 0.001:
		return v
	g = -g.normalized()
	return ex * g.x + ey * g.y
