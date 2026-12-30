class_name Ingombri
extends RefCounted
## Che cosa c'e' nel mondo, cella per cella e quanto e' alto: serve a chi si muove negli eventi a sorpresa per non entrare in
## case, alberi e oggetti. Si ricava dalle forme vere dei blocchi (pezzi disegnati e urti), una volta per blocco. Mezza cella di grana.

const G := 2.0      # caselle per cella
static var peggio := 0      # microsecondi del blocco piu' lento (per la prova)

const ERBA := ["grass", "erba", "flower", "fiori", "prato", "path"]


## {bassi: casella -> altezza di cio' che parte da terra, alti: casella -> altezza massima (chiome, tetti), case: casella -> true}
static func _blocco(sk: W3DSkin, ch: Dictionary) -> Dictionary:
	if ch.has("ingombri"):
		return ch["ingombri"]
	var c0 := Time.get_ticks_usec()
	var bassi := {}
	var alti := {}
	var case_ := {}
	if ch.get("o") is W3DBuilder:
		var v := (ch["o"] as W3DBuilder).v
		for z: Dictionary in ch.get("pieces", []):
			if str(z.get("kind", "")) in ERBA:
				continue
			var a := int(z["v0"]) / 3
			var b := mini(int(z["v1"]), v.size()) / 3
			for i in range(a, b, maxi((b - a) / 260, 1)):
				var p0 := v[i * 3]
				var p1 := v[i * 3 + 1]
				var p2 := v[i * 3 + 2]
				var su := maxf(p0.y, maxf(p1.y, p2.y))
				if su < 0.4:
					continue
				var giu := minf(p0.y, minf(p1.y, p2.y))
				var x0 := floori(minf(p0.x, minf(p1.x, p2.x)) * G)
				var x1 := mini(floori(maxf(p0.x, maxf(p1.x, p2.x)) * G), x0 + 14)
				var z0 := floori(minf(p0.z, minf(p1.z, p2.z)) * G)
				var z1 := mini(floori(maxf(p0.z, maxf(p1.z, p2.z)) * G), z0 + 14)
				for x in range(x0, x1 + 1):
					for y in range(z0, z1 + 1):
						var k := Vector2i(x, y)
						if su > float(alti.get(k, 0.0)):
							alti[k] = su
						if giu < 1.7 and su > float(bassi.get(k, 0.0)):
							bassi[k] = su
	for c: Array in ch.get("cols", []):
		var e: Vector2 = c[1]
		var r: float = c[2] if c[0] == "c" else (c[2] as Vector2).length()
		var casa: bool = c[0] == "b" and minf((c[2] as Vector2).x, (c[2] as Vector2).y) > 1.3
		for x in range(floori((e.x - r) * G), floori((e.x + r) * G) + 1):
			for y in range(floori((e.y - r) * G), floori((e.y + r) * G) + 1):
				var k := Vector2i(x, y)
				if sk._col_hit(c, (Vector2(k) + Vector2(0.5, 0.5)) / G, 0.2):
					bassi[k] = maxf(float(bassi.get(k, 0.0)), 1.2)
					alti[k] = maxf(float(alti.get(k, 0.0)), 1.2)
					if casa:
						case_[k] = true
	ch["ingombri"] = {"bassi": bassi, "alti": alti, "case": case_}
	peggio = maxi(peggio, Time.get_ticks_usec() - c0)
	return ch["ingombri"]


## prepara i blocchi attorno, pochi per volta (chiamata a ogni fotogramma dell'evento)
static func prepara(sk: W3DSkin, p: Vector2, r: float) -> void:
	var q := p - sk.world_off
	for k: Vector2i in sk.chunks:
		if not (sk.chunks[k] as Dictionary).has("ingombri") and ((Vector2(k) + Vector2(0.5, 0.5)) * sk.CHS).distance_to(q) < r:
			_blocco(sk, sk.chunks[k])
			return


static func _massimo(sk: W3DSkin, p: Vector2, r: float, quale: String) -> float:
	var q := p - sk.world_off
	var out := 0.0
	var visti := {}
	var c0 := Vector2i(((q - Vector2.ONE * (r + 5.0)) / sk.CHS).floor())      # le chiome e i tetti sporgono dal loro blocco
	var c1 := Vector2i(((q + Vector2.ONE * (r + 5.0)) / sk.CHS).floor())
	for cy in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			var ck := Vector2i(cx, cy)
			if visti.has(ck) or not sk.chunks.has(ck):
				continue
			visti[ck] = true
			var d: Dictionary = _blocco(sk, sk.chunks[ck])[quale]
			if d.is_empty():
				continue
			for x in range(floori((q.x - r) * G), floori((q.x + r) * G) + 1):
				for y in range(floori((q.y - r) * G), floori((q.y + r) * G) + 1):
					var h: Variant = d.get(Vector2i(x, y))
					if h != null and ((Vector2(x, y) + Vector2(0.5, 0.5)) / G).distance_to(q) < r + 0.35:
						if h is bool:
							return 1.0
						out = maxf(out, h)
	return out


## la cosa piu' alta attorno a `p` (celle sopra il terreno); torri e grandi rovine valgono 30
static func alto(sk: W3DSkin, p: Vector2, r: float) -> float:
	return 30.0 if _grandi(sk, p, r) else _massimo(sk, p, r, "alti")


static func _grandi(sk: W3DSkin, p: Vector2, r: float) -> bool:
	if sk._gcol_hit(p, r):
		return true
	var q := p - sk.world_off
	for mc: Dictionary in sk.mega_cols.values():
		if q.distance_to(mc["c"]) < float(mc["r"]) + r + 1.0:
			for cl: Array in mc["cols"]:
				if sk._col_hit(cl, q, r):
					return true
	return false


static func casa(sk: W3DSkin, p: Vector2, r: float) -> bool:
	return _grandi(sk, p, r) or _massimo(sk, p, r, "case") > 0.0


## ci si puo' stare in piedi?
static func libero(sk: W3DSkin, p: Vector2, r: float) -> bool:
	var m = sk.gm
	var c := Vector2i(p.floor())
	if not m.inb(c) or (m.outside[m.idx(c)] == 1 and m.grid[m.idx(c)] == 0) or (m.water[m.idx(c)] == 1 and m.bridge[m.idx(c)] == 0):
		return false
	return _massimo(sk, p, r, "bassi") < 0.55 and not _grandi(sk, p, r)


## il posto libero piu' vicino, o INF
static func vicino(sk: W3DSkin, p: Vector2, r: float, fin: float) -> Vector2:
	for i in 40:
		var q := p + Vector2.from_angle(i * 2.4) * fin * sqrt(i / 40.0)
		if libero(sk, q, r):
			return q
	return Vector2.INF


## la via d'uscita da un vicolo cieco: cerca a larghezza, a mezza cella, finche' non si e' avanzati di cinque celle verso `verso`
static func uscita(sk: W3DSkin, p: Vector2, verso: Vector2, r: float) -> Array:
	var v := verso.normalized()
	var da := {Vector2i.ZERO: Vector2i.ZERO}
	var coda: Array[Vector2i] = [Vector2i.ZERO]
	var i := 0
	var meglio := Vector2i.ZERO
	while i < coda.size() and i < 700:
		var c := coda[i]
		i += 1
		if Vector2(c).dot(v) > Vector2(meglio).dot(v):
			meglio = c
			if Vector2(c).dot(v) * 0.5 > 5.0:
				break
		for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + o
			if not da.has(n):
				da[n] = c
				if libero(sk, p + Vector2(n) * 0.5, r):
					coda.append(n)
	var out: Array = []
	if Vector2(meglio).dot(v) * 0.5 < 1.5:
		return out
	while meglio != Vector2i.ZERO:
		out.push_front(p + Vector2(meglio) * 0.5)
		meglio = da[meglio]
	return out
