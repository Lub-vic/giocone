class_name WorldPlan
extends RefCounted
## IL PIANO DEL MONDO (PIANO.md, "mondo credibile"), deciso dalla logica prima di costruire:
##  - le grandi strutture si vedono TUTTE: si scelgono per prime e sono le strade a girarci intorno;
##  - i cimiteri veri sono pochi (qui quelli nuovi; ci sono poi quello della storia e i luoghi "cimitero di famiglia");
##  - gli edifici stanno solo in piano: abitati, grandi strutture, cimiteri e luoghi con un nome hanno un terrazzamento.
## Tutto in celle di gioco.

const MAX_SLOPE := 0.25        # dislivello massimo sotto l'ingombro di un edificio, piu' il margine
const SLOPE_MARGIN := 1.0
const SAMPLE := 0.75

## edifici veri (oltre alle grandi strutture): vanno solo in piano, all'asciutto, senza compenetrarsi
const BUILDING_KINDS := ["house", "chapel", "mausoleum", "mill", "barn", "stable", "hunter_lodge", "watchtower", "swamp_hut", "ice_cabin", "smelter"]

const LARGE_TOTAL := 14        # quante grandi strutture: tutti i tipi almeno una volta, nessuno piu' di due
const LARGE_MAX_COPIES := 2
const ROAD_GAP := 2.5          # distanza fra il bordo di una grande struttura e la strada che le gira intorno
const CEMETERY_BIOMES := [1, 1, 4]
const CEMETERY_SIZE := Vector2i(15, 12)


# ------------------------------------------------------------------ pendenza
## i punti di un ingombro orientato (centro, mezze misure, rotazione come nei collisori), allargato di "margin"
static func samples(centre: Vector2, half: Vector2, yaw: float, margin: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var h := half + Vector2.ONE * margin
	var nx := maxi(1, ceili(h.x * 2.0 / SAMPLE))
	var ny := maxi(1, ceili(h.y * 2.0 / SAMPLE))
	var cs := cos(yaw)
	var sn := sin(yaw)
	for i in nx + 1:
		for j in ny + 1:
			var l := Vector2(-h.x + h.x * 2.0 * i / nx, -h.y + h.y * 2.0 * j / ny)
			out.append(centre + Vector2(l.x * cs + l.y * sn, -l.x * sn + l.y * cs))
	return out


# ------------------------------------------------------------------ grandi strutture
static var _reach := {}


## fin dove arriva davvero una grande struttura: si costruisce a parte e si misura (il raggio del catalogo a volte e' piu'
## piccolo di quello che si vede, e strade e terrazzamenti ci finivano dentro)
static func reach(kind: String) -> float:
	if not _reach.has(kind):
		var cols: Array = []
		var r := RandomNumberGenerator.new()
		var far := float(W3DBig.KINDS[kind][1])
		for attempt in 4:
			r.seed = attempt + 1
			cols.clear()
			W3DBig.build(kind, W3DBuilder.new(), Vector2.ZERO, 0.0, r, cols, [])
			for cl: Array in cols:
				far = maxf(far, (cl[1] as Vector2).length() + (float(cl[2]) if cl[0] == "c" else (cl[2] as Vector2).length()))
		_reach[kind] = ceilf(far) + 1.0
	return _reach[kind]


static func _dry_land(m, c: Vector2i) -> bool:
	return m.inb(c) and c.x > 6 and c.y > 6 and c.x < Game.MW - 6 and c.y < Game.MH - 6 and m.water[m.idx(c)] == 0 and m.bridge[m.idx(c)] == 0 and not m.is_outside_xy(c.x, c.y)


## c'e' posto per un cerchio di raggio "rad"? "ease" < 1 stringe le distanze dagli altri luoghi
static func _fits(m, c: Vector2i, rad: float, taken: Array, ease: float) -> bool:
	var q := Vector2(c)
	for s in m.SEEDS:
		if q.distance_to(Vector2(s)) < rad + 26.0 * ease:
			return false
	for e in m.ENTR.values():
		if q.distance_to(Vector2(e)) < rad + 14.0 * ease:
			return false
	for a in m.ARENAS:
		if q.distance_to(Vector2((m.SEEDS[int(a["si"])] as Vector2i) + (a["off"] as Vector2i))) < rad + 16.0 * ease:
			return false
	for p in m.PASSAGES:
		if q.distance_to(Vector2(p["a"])) < rad + 8.0 or q.distance_to(Vector2(p["b"])) < rad + 8.0:
			return false
	for t in taken:
		if q.distance_to(t[0]) < rad + float(t[1]) + 14.0 * ease:
			return false
	if (m.cathedral_rect() as Rect2i).grow(int(rad) + 6).has_point(c):
		return false
	if (m.rito_rect() as Rect2i).grow(int(rad) + 6).has_point(c):
		return false
	if (m.torre_rect() as Rect2i).grow(int(rad) + 6).has_point(c):
		return false
	# asciutto e sull'isola, con lo spazio per la strada che le girera' attorno
	for ring: float in [0.0, 0.5, 1.0]:
		for a in 16:
			var s := Vector2i(q + Vector2.from_angle(TAU * a / 16.0) * (rad + ROAD_GAP + 2.0) * ring)
			if not _dry_land(m, s):
				return false
	return true


static func _find(m, bios: Array, rad: float, taken: Array, rng: RandomNumberGenerator) -> Vector2i:
	for ease: float in [1.0, 0.75, 0.5]:
		for attempt in 2500:
			var c := Vector2i(rng.randi_range(20, Game.MW - 20), rng.randi_range(20, Game.MH - 20))
			if bios.has(m.biome_at(c.x, c.y)) and _fits(m, c, rad, taken, ease):
				return c
	return Vector2i(-1, -1)


## grandi strutture e cimiteri veri. Si chiama con strade principali e sentieri gia' tracciati, prima dei luoghi
static func make(m) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(m.world_seed) + 9090
	var taken: Array = []
	var larges: Array = []
	var copies := {}
	# prima un esemplare di ogni tipo, partendo da quelli con meno posti possibili (pochi biomi o molto grandi)
	var kinds: Array = W3DBig.KINDS.keys()
	kinds.sort_custom(func(a, b):
		var ka: Array = W3DBig.KINDS[a]
		var kb: Array = W3DBig.KINDS[b]
		return float(ka[1]) / (ka[2] as Array).size() > float(kb[1]) / (kb[2] as Array).size())
	var queue: Array = kinds.duplicate()
	while larges.size() < LARGE_TOTAL:
		var kind := ""
		if not queue.is_empty():
			kind = queue.pop_front()
		else:
			var free_kinds: Array = kinds.filter(func(k): return int(copies.get(k, 0)) < LARGE_MAX_COPIES)
			if free_kinds.is_empty():
				break
			kind = free_kinds[rng.randi() % free_kinds.size()]
		var rad := reach(kind)
		var c := _find(m, W3DBig.KINDS[kind][2], rad, taken, rng)
		if c.x < 0:
			if int(copies.get(kind, 0)) == 0:
				push_error("Nessun posto per la grande struttura " + kind)
			copies[kind] = LARGE_MAX_COPIES
			continue
		copies[kind] = int(copies.get(kind, 0)) + 1
		larges.append({"kind": kind, "pos": c, "r": rad, "yaw": rng.randf() * TAU})
		taken.append([Vector2(c), rad])
	var cemeteries: Array = []
	for bi: int in CEMETERY_BIOMES:
		var c := _find(m, [bi], 11.0, taken, rng)
		if c.x >= 0:
			cemeteries.append(c)
			taken.append([Vector2(c), 11.0])
	return {"large": larges, "cemeteries": cemeteries}


# ------------------------------------------------------------------ strade
## linea fra due celle a passi di un lato (niente casualita': il risultato non dipende da chi l'ha chiesta prima)
static func _line(a: Vector2i, b: Vector2i) -> Array:
	var out: Array = []
	var x := a.x
	var y := a.y
	var dx := absi(b.x - a.x)
	var dy := absi(b.y - a.y)
	var err := dx - dy
	while x != b.x or y != b.y:
		if x != b.x and (err > 0 or y == b.y):
			x += 1 if x < b.x else -1
			err -= dy
		else:
			y += 1 if y < b.y else -1
			err += dx
		out.append(Vector2i(x, y))
	return out


## l'arco attorno al cerchio da un punto all'altro, nel verso "turn"; ritorna [celle, quanto e' cattivo]
static func _arc(m, from: Vector2i, to: Vector2i, centre: Vector2, radius: float, turn: float) -> Array:
	var a0 := (Vector2(from) - centre).angle()
	var a1 := (Vector2(to) - centre).angle()
	var sweep := fposmod((a1 - a0) * turn, TAU)
	var steps := maxi(1, ceili(sweep * radius / 4.0))
	var cells: Array = []
	var last := from
	for i in range(1, steps):
		var q := Vector2i((centre + Vector2.from_angle(a0 + turn * sweep * i / steps) * radius).round())
		cells.append_array(_line(last, q))
		last = q
	cells.append_array(_line(last, to))
	var bad := 0
	for c: Vector2i in cells:
		if not _dry_land(m, c):
			bad += 1
	return [cells, bad * 1000 + cells.size()]


## la parte di percorso che entra nel cerchio viene sostituita da un giro attorno
static func bend_path(m, path: Array, centre: Vector2, keep: float) -> Array:
	var inside := func(c: Vector2i): return Vector2(c).distance_to(centre) < keep
	var out: Array = []
	var i := 0
	var changed := false
	while i < path.size():
		if not inside.call(path[i]) or out.is_empty():
			out.append(path[i])
			i += 1
			continue
		var j := i
		while j < path.size() and inside.call(path[j]):
			j += 1
		if j >= path.size():      # il percorso finisce dentro (non succede: le strutture stanno lontane dalle mete)
			out.append_array(path.slice(i))
			break
		var from: Vector2i = out[out.size() - 1]
		var to: Vector2i = path[j]
		var left := _arc(m, from, to, centre, keep + 0.8, 1.0)
		var right := _arc(m, from, to, centre, keep + 0.8, -1.0)
		out.append_array(left[0] if int(left[1]) <= int(right[1]) else right[0])
		changed = true
		i = j + 1
	return out if changed else path


## piega vie principali e sentieri attorno alle grandi strutture, sulla griglia e nei percorsi
static func bend_roads(m) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(m.world_seed) + 515
	var bent := 0
	for big: Dictionary in m.world_plan["large"]:
		var centre := Vector2(big["pos"] as Vector2i)
		var keep: float = float(big["r"]) + ROAD_GAP
		var lists: Array = []
		for id in m.road_paths:
			lists.append([m.road_paths, id])
		for t in m.trails.size():
			lists.append([m.trails, t])
		var detours: Array = []
		for row in lists:
			var before: Array = row[0][row[1]]
			var after := bend_path(m, before, centre, keep)
			if not is_same(before, after):
				row[0][row[1]] = after
				detours.append(after)
				bent += 1
		if detours.is_empty():
			continue
		# la vecchia strada dentro il cerchio sparisce, il giro si stende come una strada nuova
		var reach := int(keep)
		for y in range(-reach, reach + 1):
			for x in range(-reach, reach + 1):
				var c: Vector2i = (big["pos"] as Vector2i) + Vector2i(x, y)
				if m.inb(c) and Vector2(x, y).length() < keep - 0.5:
					m.road[m.idx(c)] = 0
		for path: Array in detours:
			for cell: Vector2i in path:
				if Vector2(cell).distance_to(centre) > keep + 3.0:
					continue
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var p := cell + Vector2i(dx, dy)
						if not m.inb(p) or p.x <= 2 or p.y <= 2 or p.x >= Game.MW - 3 or p.y >= Game.MH - 3 or Vector2(p).distance_to(centre) < keep - 0.5:
							continue
						if m.water[m.idx(p)] == 1:
							m.water[m.idx(p)] = 0
							m.bridge[m.idx(p)] = 1
						m.grid[m.idx(p)] = 1
						m.ovr[m.idx(p)] = 1
						if (dx == 0 and dy == 0) or rng.randf() < 0.4:
							m.road[m.idx(p)] = 1
	return bent


# ------------------------------------------------------------------ terrazzamenti
## [centro, raggio in piano, raggio del raccordo]: abitati e luoghi della storia, grandi strutture, cimiteri, luoghi
static func terraces(m) -> Array:
	var out: Array = []
	var add := func(c: Vector2, flat: float): out.append([c, flat, flat + 14.0])
	# Vespra, cimitero, i centri di foresta, palude, cattedrale, vetta e il quartiere delle fonderie
	var seed_flat := [44.0, 22.0, 16.0, 18.0, 26.0, 18.0, 44.0]
	for i in m.SEEDS.size():
		add.call(Vector2(m.SEEDS[i] as Vector2i), seed_flat[i])
	for id in m.ENTR:
		add.call(Vector2(m.ENTR[id] as Vector2i), 16.0 if id == "d7" else 6.0)
	var cathedral: Rect2i = m.cathedral_rect()
	add.call(Vector2(cathedral.get_center()), Vector2(cathedral.size).length() * 0.5 + 5.0)
	var rito: Rect2i = m.rito_rect()      # la piana del luogo del rito: il suolo e' piano, la collina e' un oggetto
	add.call(Vector2(rito.position + m.RITO_CIMA), 17.0)
	add.call(m.torre_centro(), 9.0)
	for big: Dictionary in m.world_plan.get("large", []):
		add.call(Vector2(big["pos"] as Vector2i), float(big["r"]) + 4.0)
	for c: Vector2i in m.world_plan.get("cemeteries", []):
		add.call(Vector2(c), 16.0)
	for po: Dictionary in m.pois:
		add.call(Vector2(po["cell"] as Vector2i), float(PoiData.by_id(str(po.get("tpl", ""))).get("r", 15)) + 3.0)
	return out


## i recinti dei cimiteri veri e le chiese con un nome: solo qui possono stare cappelle e mausolei
static func tomb_places(m) -> Array:
	var out: Array = [Rect2((m.SEEDS[1] as Vector2i) + Vector2i(-10, -8), Vector2(21, 20))]
	for c: Vector2i in m.world_plan.get("cemeteries", []):
		out.append(Rect2(c - CEMETERY_SIZE / 2, CEMETERY_SIZE))
	for po: Dictionary in m.pois:
		if str(po["type"]) in ["family", "church"]:
			var r := float(PoiData.by_id(str(po["tpl"])).get("r", 15))
			out.append(Rect2(Vector2(po["cell"] as Vector2i) - Vector2(r, r), Vector2(r, r) * 2.0))
	# la cappella fra le rovine della cattedrale e' un luogo della storia
	out.append(Rect2(Vector2((m.SEEDS[4] as Vector2i)) + Vector2(-13, -11), Vector2(26, 22)))
	return out
