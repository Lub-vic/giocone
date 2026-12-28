@tool
class_name InterniGrotta
extends RefCounted
## LE GROTTE: i luoghi scavati dalla natura (covo dell'impiccato, caverne della melma, trono di ghiaccio, forge profonde).
##   scava(root)   (attrezzo, da interni_rifai.gd) riscrive la Pianta dell'area: sale irregolari, cunicoli storti, piloni di roccia.
##                 Le stanze (meta rooms) restano dov'erano: servono a missioni, nemici e luci. La pianta di prima e' in meta pianta_squadrata.
##   pareti(...)   (gioco) la roccia attorno alle celle: un bordo curvo che non segue la griglia, e la parete che sale da li'.
## In Godot la pianta si ritocca come sempre: celle dipinte nel GridMap Pianta = si cammina.

const PASSO := 0.5


# ------------------------------------------------------------------ la pianta (attrezzo)
static func scava(root: Node, seme: int) -> void:
	var gm := root.get_node("Pianta") as GridMap
	var rooms: Array = root.get_meta("rooms")
	var mw := int(root.get_meta("mw", 80))
	var mh := int(root.get_meta("mh", 60))
	var orig := {}
	if root.has_meta("pianta_squadrata"):
		for v in root.get_meta("pianta_squadrata") as PackedVector2Array:
			orig[Vector2i(v)] = true
	else:
		var pv := PackedVector2Array()
		for c3 in gm.get_used_cells():
			orig[Vector2i(c3.x, c3.z)] = true
			pv.append(Vector2(c3.x, c3.z))
		root.set_meta("pianta_squadrata", pv)
	var usate := gm.get_used_cells()
	var pezzo := gm.get_cell_item(usate[0])
	var in_stanza := func(c: Vector2i) -> int:
		for i in rooms.size():
			if (rooms[i] as Rect2i).has_point(c):
				return i
		return -1
	# cunicoli: le celle fuori dalle stanze, prolungate un po' verso il centro di quelle che toccano
	var cun := {}
	for c: Vector2i in orig:
		if in_stanza.call(c) >= 0:
			continue
		cun[c] = true
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var ri: int = in_stanza.call(c + d) if orig.has(c + d) else -1
			if ri >= 0:
				var cen := Vector2((rooms[ri] as Rect2i).get_center())
				var p := Vector2(c)
				for q in 5:
					p = p.move_toward(cen, 1.0)
					cun[Vector2i(p.round())] = true
	# celle che devono restare calpestabili: nemici, boss, arrivo, oggetti (non le lampade: quelle si spostano)
	var fisse := {}
	var ferma := func(c: Vector2i, r: int) -> void:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) + absi(dy) < r * 2 or r == 0:
					fisse[c + Vector2i(dx, dy)] = true
	for e in root.get_node("Nemici").get_children() if root.has_node("Nemici") else []:
		ferma.call(Vector2i(floori(e.position.x), floori(e.position.z)), 1)
	var bp: Vector2 = root.get_meta("boss_pos", Vector2.ZERO) / 16.0
	if bp != Vector2.ZERO:
		ferma.call(Vector2i(bp.floor()), 2)
	for r: Rect2i in rooms:
		ferma.call(r.get_center(), 1)
	ferma.call((rooms[0] as Rect2i).get_center(), 2)
	var mobili: Array = []
	for o in root.get_node("Oggetti").get_children():
		if str(o.get_meta("kind", "")) in ["lamp_top", "brazier", "candelabra", "column_top", "statue_top", "barrel_top", "crate_top", "sack_top", "skullpile", "coffin"]:
			if not o.has_meta("prima"):
				o.set_meta("prima", o.position)
			o.position = o.get_meta("prima")
			mobili.append(o)
		else:
			ferma.call(Vector2i(roundi(o.position.x), roundi(o.position.z)), 1)
	# il campo: sale tondeggianti dal raggio irregolare, cunicoli che serpeggiano
	var pav := {}
	for y in range(2, mh - 2):
		for x in range(2, mw - 2):
			var c := Vector2i(x, y)
			var p := Vector2(x + 0.5, y + 0.5)
			var f := -1.0
			for i in rooms.size():
				var r: Rect2i = rooms[i]
				var mezzo := Vector2(r.size) * 0.5
				var rel := (p - Vector2(r.position) - mezzo) / (mezzo + Vector2(0.4, 0.4))
				if rel.length() > 1.8:
					continue
				var rr := pow(pow(absf(rel.x), 2.3) + pow(absf(rel.y), 2.3), 1.0 / 2.3)
				var a := rel.angle()
				var rag := 0.74 + 0.5 * InterniStile.nz(cos(a) * 1.7 + 20.0 + i * 7.3, sin(a) * 1.7 + 20.0, seme) + 0.12 * (InterniStile.nz(p.x * 0.7, p.y * 0.7, seme + 3) - 0.5)
				f = maxf(f, (rag - rr) * minf(mezzo.x, mezzo.y))
			if f <= 0.0:
				var w := p + Vector2(InterniStile.nz(p.x * 0.19, p.y * 0.19, seme + 5) - 0.5, InterniStile.nz(p.x * 0.19, p.y * 0.19, seme + 6) - 0.5) * 4.2
				var largo := 0.55 + 0.6 * InterniStile.nz(p.x * 0.3, p.y * 0.3, seme + 7)
				var b := Vector2i(w.floor())
				for dy in range(-2, 3):
					for dx in range(-2, 3):
						if cun.has(b + Vector2i(dx, dy)):
							f = maxf(f, largo - w.distance_to(Vector2(b.x + dx + 0.5, b.y + dy + 0.5)))
			if f > 0.0 or fisse.has(c):
				pav[c] = true
	_liscia(pav, fisse, mw, mh)
	_unisci(pav, orig, (rooms[0] as Rect2i).get_center(), mw, mh)
	_liscia(pav, fisse, mw, mh)
	_piloni(pav, fisse, rooms, bp, seme)
	# lampade, casse e statue: se la roccia le ha coperte vanno verso il centro della loro sala
	var prese := {}
	for o in mobili:
		var c := Vector2i(roundi(o.position.x), roundi(o.position.z))
		var ri: int = in_stanza.call(c)
		var cen := Vector2((rooms[maxi(0, ri)] as Rect2i).get_center())
		var p := Vector2(c)
		for q in 14:
			var cc := Vector2i(p.round())
			var n := 0
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					n += 1 if pav.has(cc + Vector2i(dx, dy)) else 0
			if n >= 6 and pav.has(cc) and not prese.has(cc):
				break
			p = p.move_toward(cen, 1.0)
		prese[Vector2i(p.round())] = true
		o.position = Vector3(roundf(p.x), o.position.y, roundf(p.y))
	# torce: sulla parete piu' vicina che guarda a sud
	var pos_torce: Array = []
	if root.has_node("Torce"):
		for t in root.get_node("Torce").get_children():
			if not t.has_meta("prima"):
				t.set_meta("prima", t.position)
			var t0: Vector3 = t.get_meta("prima")
			var c0 := Vector2i(floori(t0.x), floori(t0.z))
			var best := Vector2i(-1, -1)
			var bd := 99.0
			for dy in range(-7, 8):
				for dx in range(-7, 8):
					var c := c0 + Vector2i(dx, dy)
					var dd := Vector2(dx, dy).length()
					if dd >= bd or pav.has(c) or not pav.has(c + Vector2i(0, 1)) or not pav.has(c + Vector2i(0, 2)) or pav.has(c + Vector2i(1, 0)) or pav.has(c + Vector2i(-1, 0)):
						continue
					if pos_torce.any(func(q: Vector2i) -> bool: return Vector2(q).distance_to(Vector2(c)) < 3.0):
						continue
					best = c
					bd = dd
			if best.x >= 0:
				pos_torce.append(best)
				t.position = Vector3(best.x + 0.5, t0.y, best.y + 0.5)
	gm.clear()
	for c: Vector2i in pav:
		gm.set_cell_item(Vector3i(c.x, 0, c.y), pezzo)


## via le punte di una cella, e nessun passaggio piu' stretto di due
static func _liscia(pav: Dictionary, fisse: Dictionary, mw: int, mh: int) -> void:
	for giro in 3:
		var agg: Array = []
		var via: Array = []
		for y in range(2, mh - 2):
			for x in range(2, mw - 2):
				var c := Vector2i(x, y)
				var n := 0
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						n += 1 if (dx != 0 or dy != 0) and pav.has(c + Vector2i(dx, dy)) else 0
				if pav.has(c) and n <= 3 and not fisse.has(c):
					via.append(c)
				elif not pav.has(c) and n >= 5:
					agg.append(c)
		for c in via:
			pav.erase(c)
		for c in agg:
			pav[c] = true
	for c: Vector2i in pav.keys():
		var largo := false
		for q: Vector2i in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)]:
			var o := c + q
			largo = largo or (pav.has(o) and pav.has(o + Vector2i(1, 0)) and pav.has(o + Vector2i(0, 1)) and pav.has(o + Vector2i(1, 1)))
		if not largo:
			for q: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				var o := c + q
				if o.x < mw - 2 and o.y < mh - 2:
					pav[o] = true


static func _macchia(pav: Dictionary, da: Vector2i) -> Dictionary:
	var visti := {da: true}
	var q: Array = [da]
	var i := 0
	while i < q.size():
		var c: Vector2i = q[i]
		i += 1
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if pav.has(c + d) and not visti.has(c + d):
				visti[c + d] = true
				q.append(c + d)
	return visti


## ogni macchia staccata si ricongiunge scavando lungo la pianta di prima (che era tutta collegata)
static func _unisci(pav: Dictionary, orig: Dictionary, da: Vector2i, mw: int, mh: int) -> void:
	for giro in 40:
		var buona := _macchia(pav, da)
		var sola := Vector2i(-1, -1)
		for c: Vector2i in pav:
			if not buona.has(c):
				sola = c
				break
		if sola.x < 0:
			return
		var isola := _macchia(pav, sola)
		if isola.size() < 12 and not isola.keys().any(func(c: Vector2i) -> bool: return orig.has(c)):
			for c: Vector2i in isola:
				pav.erase(c)
			continue
		var prec := {}
		var q: Array = isola.keys()
		for c: Vector2i in q:
			prec[c] = c
		var i := 0
		var fine := Vector2i(-1, -1)
		while i < q.size() and fine.x < 0:
			var c: Vector2i = q[i]
			i += 1
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n := c + d
				if prec.has(n) or not (orig.has(n) or pav.has(n)):
					continue
				prec[n] = c
				q.append(n)
				if buona.has(n):
					fine = n
					break
		if fine.x < 0:
			for c: Vector2i in isola:
				pav.erase(c)
			continue
		while prec[fine] != fine:
			for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				if fine.x + d.x < mw - 2 and fine.y + d.y < mh - 2:
					pav[fine + d] = true
			fine = prec[fine]


## colonne di roccia lasciate in piedi nelle sale grandi
static func _piloni(pav: Dictionary, fisse: Dictionary, rooms: Array, bp: Vector2, seme: int) -> void:
	for i in range(1, rooms.size()):
		var r: Rect2i = rooms[i]
		if mini(r.size.x, r.size.y) < 7 or r.has_point(Vector2i(bp)):
			continue
		var fatti := 0
		for t in 24:
			var c := r.position + Vector2i(int(InterniStile.h(i, t, seme) * r.size.x), int(InterniStile.h(t, i, seme + 1) * r.size.y))
			var forma: Array = [[Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)], [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)], [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(0, 1)]][t % 3]
			var ok := Vector2(c).distance_to(Vector2(r.get_center())) > 2.6
			for q: Vector2i in forma:
				for dy in range(-2, 3):
					for dx in range(-2, 3):
						ok = ok and pav.has(c + q + Vector2i(dx, dy))
				ok = ok and not fisse.has(c + q)
			if ok:
				for q: Vector2i in forma:
					pav.erase(c + q)
				fatti += 1
				if fatti >= (2 if r.get_area() > 100 else 1):
					break


# ------------------------------------------------------------------ le pareti (gioco)
## quanto pavimento c'e' attorno a un punto (0..1, sfumato): il bordo della grotta e' dove vale 0.5
static func _campo(celle: Dictionary, p: Vector2) -> float:
	var b := Vector2i(p.floor())
	var s := 0.0
	var tot := 0.0
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var c := b + Vector2i(dx, dy)
			var w := exp(-p.distance_squared_to(Vector2(c.x + 0.5, c.y + 0.5)) * 1.35)
			tot += w
			if celle.has(c):
				s += w
	return s / tot


static func _pend(celle: Dictionary, p: Vector2) -> Vector2:
	return Vector2(_campo(celle, p + Vector2(0.12, 0)) - _campo(celle, p - Vector2(0.12, 0)), _campo(celle, p + Vector2(0, 0.12)) - _campo(celle, p - Vector2(0, 0.12))) / 0.24


## distanza dalla cella calpestabile piu' vicina
static func _lontano(celle: Dictionary, p: Vector2) -> float:
	var b := Vector2i(p.floor())
	var best := 4.0
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var c := b + Vector2i(dx, dy)
			if celle.has(c):
				best = minf(best, Vector2(maxf(0.0, maxf(c.x - p.x, p.x - c.x - 1.0)), maxf(0.0, maxf(c.y - p.y, p.y - c.y - 1.0))).length())
	return best


static func pareti(tp: String, celle: Dictionary, look: Dictionary, wb: W3DBuilder, ob: W3DBuilder, luci: Array) -> void:
	var col: Color = look.get("colore_muri", Color(0.24, 0.23, 0.23))
	var acc: Color = look.get("colore_accento", Color(0.6, 0.45, 0.2))
	var roccia := {}
	for c: Vector2i in celle:
		for dy in range(-3, 4):
			for dx in range(-3, 4):
				var v := c + Vector2i(dx, dy)
				if not celle.has(v):
					roccia[v] = true
	if tp == "basalto":
		_colonne(celle, roccia, col, wb)
	else:
		var n0 := wb.v.size()
		_massa(tp, celle, roccia, col, wb)
		if CasaNuova.accesa:
			SotterraneiNuovi.affina(wb, n0, 0.55)
	# cio' che esce dalla parete: un punto del bordo, con z verso la sala
	var n1 := ob.v.size()
	var ossa := W3DBuilder.new()      # a parte: sono gia' pezzi piccoli, non vanno spezzati
	for c: Vector2i in roccia:
		for d: Vector2i in InterniStile.LATI:
			if not celle.has(c + d):
				continue
			var p := Vector2(c.x + 0.5 + d.x * 0.5, c.y + 0.5 + d.y * 0.5) + Vector2(-d.y, d.x) * (InterniStile.h(c.x + d.x, c.y + d.y, 91) - 0.5) * 0.8
			for q in 4:
				var g := _pend(celle, p)
				if g.length() > 0.05:
					p -= g * clampf((_campo(celle, p) - 0.5) / g.length_squared(), -0.3, 0.3)
			var n := _pend(celle, p).normalized()
			if n == Vector2.ZERO:
				continue
			var tb := Transform3D(Basis(Vector3.UP, atan2(n.x, n.y)), Vector3(p.x, 0, p.y))
			_orlo(tp, tb, c.x * 4.0 + d.x, c.y * 4.0 + d.y, col, acc, ob, luci)
			if CasaNuova.accesa and d.y >= 0:      # la parete a sud volta le spalle alla camera
				SotterraneiNuovi.orlo(tp, tb, c.x * 4.0 + d.x, c.y * 4.0 + d.y, col, ossa)
	if CasaNuova.accesa:
		SotterraneiNuovi.affina(ob, n1, 0.40, 0.07)      # una volta sola: ogni chiamata ricopia le facce
		var n2 := ob.v.size()
		ob.v.append_array(ossa.v)
		ob.c.append_array(ossa.c)
		ob.take_mats(ossa, n2)


## roccia continua: la rete segue il bordo curvo, sale quasi dritta e si perde nel nero
static func _massa(tp: String, celle: Dictionary, roccia: Dictionary, col: Color, wb: W3DBuilder) -> void:
	var alto: float = {"radici": 0.8, "ghiaccio": 1.12}.get(tp, 1.0)
	var pt := {}      # vertice -> [posizione, distanza]
	var vert := func(k: Vector2i) -> Array:
		if pt.has(k):
			return pt[k]
		var p := Vector2(k) * PASSO
		var s := _campo(celle, p)
		var g := _pend(celle, p)
		var out: Array
		if absf(s - 0.5) < 0.27 * maxf(0.25, g.length()):
			p -= g * clampf((s - 0.5) / maxf(0.02, g.length_squared()), -0.3, 0.3)
			out = [Vector3(p.x, -0.05, p.y), 0.0]
		elif s > 0.5:
			out = [Vector3(p.x, -0.05, p.y), -1.0]
		else:
			var d := maxf(0.2, _lontano(celle, p))
			var y := lerpf(1.5, 2.5, smoothstep(0.2, 0.9, d)) + 1.1 * smoothstep(0.8, 2.4, d)
			y += (InterniStile.nz(p.x * 0.8, p.y * 0.8, 92) - 0.5) * 1.3 + (InterniStile.h(k.x, k.y, 93) - 0.5) * 0.5
			var j := Vector2(InterniStile.h(k.x, k.y, 94) - 0.5, InterniStile.h(k.x, k.y, 95) - 0.5) * 0.24
			out = [Vector3(p.x + j.x, maxf(0.7, y) * alto, p.y + j.y), d]
		pt[k] = out
		return out
	var n := int(1.0 / PASSO)
	var visti := {}
	wb.mat = 7 if tp == "ghiaccio" else 6
	for c0: Vector2i in roccia:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var c := c0 + Vector2i(dx, dy)
				if visti.has(c):
					continue
				visti[c] = true
				for sy in n:
					for sx in n:
						var b := c * n + Vector2i(sx, sy)
						var v: Array = [vert.call(b), vert.call(b + Vector2i(1, 0)), vert.call(b + Vector2i(1, 1)), vert.call(b + Vector2i(0, 1))]
						var dm := 0.0
						for e: Array in v:
							dm = maxf(dm, e[1])
						if dm <= 0.0:
							continue
						var giri: Array = [[0, 1, 2], [0, 2, 3]] if (b.x + b.y) % 2 == 0 else [[0, 1, 3], [1, 2, 3]]
						for g: Array in giri:
							var a0: Vector3 = v[g[0]][0]
							var a1: Vector3 = v[g[1]][0]
							var a2: Vector3 = v[g[2]][0]
							if maxf(maxf(v[g[0]][1], v[g[1]][1]), v[g[2]][1]) <= 0.0:
								continue
							var d := (maxf(0.0, v[g[0]][1]) + maxf(0.0, v[g[1]][1]) + maxf(0.0, v[g[2]][1])) / 3.0
							var piano := absf((a1 - a0).cross(a2 - a0).normalized().y)
							var cc := InterniStile.k(col, (0.75 + 0.5 * InterniStile.nz(a0.x * 0.5, a0.z * 0.5, 96)) * (0.88 + 0.24 * InterniStile.h(b.x + int(g[1]), b.y, 97)))
							if tp == "ghiaccio":
								cc = cc.lerp(Color(0.6, 0.68, 0.77), smoothstep(0.45, 0.85, piano) * 0.75)
							elif tp == "radici":
								cc = cc.lerp(Color(0.1, 0.12, 0.05), smoothstep(0.5, 0.9, piano) * 0.5)
							cc = InterniStile.k(cc, lerpf(1.0, 0.04, smoothstep(0.7, 2.3, d)))
							wb.tri(a0, a1, a2, cc)


## forge: gradoni di colonne esagonali, piu' alte man mano che ci si allontana dal pavimento
static func _colonne(celle: Dictionary, roccia: Dictionary, col: Color, wb: W3DBuilder) -> void:
	var r := 0.4
	wb.mat = 6
	var fatti := {}
	for c0: Vector2i in roccia:
		for dy in range(0, 2):
			for dx in range(0, 2):
				var c := c0 + Vector2i(dx, dy) - Vector2i(1, 1)
				for j in range(floori(c.y / (r * 1.5)), ceili((c.y + 1) / (r * 1.5)) + 1):
					for i in range(floori(c.x / (r * 1.732)) - 1, ceili((c.x + 1) / (r * 1.732)) + 1):
						if fatti.has(Vector2i(i, j)):
							continue
						fatti[Vector2i(i, j)] = true
						var p := Vector2(r * 1.732 * (i + 0.5 * posmod(j, 2)), r * 1.5 * j)
						if _campo(celle, p) > 0.44:
							continue
						var d := _lontano(celle, p)
						if d > 2.4:
							continue
						var hh := lerpf(0.55, 2.3, smoothstep(0.1, 1.0, d)) + 1.2 * smoothstep(0.9, 2.4, d) + (InterniStile.h(i, j, 71) - 0.4) * 1.1 + (InterniStile.nz(p.x * 0.5, p.y * 0.5, 72) - 0.5) * 0.9
						if CasaNuova.accesa:
							SotterraneiNuovi.colonna(wb, p, r, maxf(0.35, hh), InterniStile.k(col, (0.7 + 0.6 * InterniStile.h(i, j, 73)) * lerpf(1.0, 0.06, smoothstep(0.7, 2.2, d))))
							continue
						wb.cyl(Transform3D(Basis(Vector3.UP, 0.0), Vector3(p.x, 0, p.y)), r, r * 0.95, maxf(0.35, hh), 6, InterniStile.k(col, (0.7 + 0.6 * InterniStile.h(i, j, 73)) * lerpf(1.0, 0.06, smoothstep(0.7, 2.2, d))), 0.05)


static func _orlo(tp: String, t: Transform3D, x: float, y: float, col: Color, acc: Color, ob: W3DBuilder, luci: Array) -> void:
	var a := InterniStile.h(x, y, 101)
	var b := InterniStile.h(x, y, 102)
	if b < 0.3 and tp != "basalto":      # massi caduti al piede della parete
		ob.mat = 6 if tp != "ghiaccio" else 7
		for q in 2:
			var g := 0.3 + 0.45 * InterniStile.h(x + q, y, 103)
			ob.rock(t * Vector3(q * 0.45 - 0.2, g * 0.2, 0.05 + 0.2 * q), Vector3(g, g * 0.7, g * 0.9), InterniStile.k(col, 0.9 + 0.3 * a), 0.08, 0.3, a * TAU)
	ob.mat = 0
	match tp:
		"radici":
			if a < 0.42:      # radici grosse che scendono dalla volta e strisciano sul pavimento
				var s := (b - 0.5) * 1.8
				var n0 := ob.v.size()
				ob.mat = 3
				ob.tubo([t * Vector3(0, 2.6, -0.7), t * Vector3(s * 0.3, 1.9, -0.1), t * Vector3(s * 0.5, 0.8, 0.16), t * Vector3(s * 0.8, 0.12, 0.6), t * Vector3(s * 1.4, 0.05, 1.2 + b)], [0.24, 0.2, 0.16, 0.11, 0.02], 6, InterniStile.k(InterniStile.LEGNO, 0.75), 0.16)
				if a < 0.2:
					ob.tubo([t * Vector3(s * 0.5, 0.8, 0.16), t * Vector3(-s * 0.5, 0.25, 0.4), t * Vector3(-s * 1.2, 0.05, 0.75)], [0.12, 0.09, 0.02], 5, InterniStile.k(InterniStile.LEGNO, 0.65), 0.12)
				ob.segna_disegno(n0)
		"ghiaccio":
			if a < 0.5:      # lame di ghiaccio che escono inclinate
				for q in 3:
					var hq := InterniStile.h(x + q * 3.0, y, 104)
					var gi := Basis(Vector3.UP, (hq - 0.5) * 1.6) * Basis(Vector3.RIGHT, 0.25 + 0.5 * hq)
					ob.cyl(t * Transform3D(gi, Vector3((q - 1) * 0.34, -0.1, -0.12)), 0.2 + 0.1 * hq, 0.0, 0.9 + 1.5 * hq, 5, InterniStile.k(col, 1.15 + 0.5 * hq), 0.08)
			elif a < 0.75:      # ghiaccioli
				for q in 4:
					ob.cyl(t * Transform3D(Basis(Vector3.RIGHT, PI), Vector3((q - 1.5) * 0.22, 1.7, -0.08)), 0.08, 0.0, 0.4 + 0.7 * InterniStile.h(x + q, y, 105), 5, Color(0.55, 0.72, 0.86), 0.06)
		"roccia":
			if a < 0.3:      # stalagmiti
				ob.mat = 6
				for q in 3:
					var hq := InterniStile.h(x + q * 3.0, y, 106)
					ob.cyl(t * Transform3D(Basis(Vector3.RIGHT, (hq - 0.5) * 0.2), Vector3((q - 1) * 0.3, -0.05, 0.12 * hq)), 0.16 + 0.08 * hq, 0.0, 0.5 + 0.9 * hq, 6, InterniStile.k(col, 1.0 + 0.25 * hq), 0.08)
			elif a < 0.44:      # melma che cola
				for q in 3:
					var l := 0.5 + 0.9 * InterniStile.h(x + q, y, 107)
					ob.cyl(t * Transform3D(Basis.IDENTITY, Vector3((q - 1) * 0.2, 1.6 - l, 0.0)), 0.03, 0.08, l, 5, Color(acc.r * 0.7, acc.g * 0.7, acc.b * 0.7, 0.95), 0.0)
		"basalto":
			if a < 0.05:      # una vena che cola fra le colonne
				for r in 5:
					ob.box(t * Transform3D(Basis.IDENTITY, Vector3(0.09 * sin(r * 2.1), 0.16 + r * 0.34, 0.1 - r * 0.05)), Vector3(0.14 - r * 0.014, 0.38, 0.06), Color(acc.r * 0.8, acc.g * 0.5, acc.b * 0.5, 0.84), 0.0)
				luci.append([t * Vector3(0, 1.0, 0.7), 1.2, acc])
