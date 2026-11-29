class_name WorldAudit
extends Node
## CENSIMENTO E REGOLE DEL MONDO (PIANO.md, "mondo credibile"). Prova: -- --worldaudit
## Genera tutta la mappa (anche le zone che in partita nascono solo avvicinandosi), costruisce ogni blocco 3D e controlla
## quello che c'e' davvero. Scrive in user://censimento/: rapporto.txt (conteggi e ogni violazione con la posizione in
## celle) e mappa.png. Esce con codice 1 se una regola e' violata. Non cambia il gioco e non salva la partita.

const OVERLAP_SLACK := 0.2     # due ingombri che si sfiorano non contano
const DOOR_FRONT := 2.4        # il punto davanti alla porta che deve essere libero (lo stesso da cui si entra nel gioco)
const DOOR_ROAD_RANGE := 14.0  # oltre, la porta non e' tenuta a guardare una strada
const PER_FRAME := 6

const TOMBS := ["chapel", "mausoleum"]
const BIOMES := ["villaggio", "cimitero", "foresta", "palude", "cattedrale", "vetta", "fonderie"]
const BIOME_COLORS := [Color(0.28, 0.24, 0.2), Color(0.2, 0.22, 0.3), Color(0.12, 0.22, 0.14), Color(0.14, 0.27, 0.24), Color(0.26, 0.2, 0.3), Color(0.55, 0.6, 0.7), Color(0.34, 0.18, 0.13)]
const RULE_NAMES := {1: "edificio in pendio", 3: "luogo con lo stesso nome ripetuto", 4: "grande struttura mancante o ripetuta troppo", 5: "cappella o mausoleo fuori da un cimitero vero", 7: "porta, sovrapposizione o acqua"}
const RULE_COLORS := {1: Color(1.0, 0.2, 0.15), 3: Color(0.2, 0.9, 1.0), 4: Color(1.0, 0.3, 1.0), 5: Color(1.0, 0.85, 0.1), 7: Color(1.0, 0.55, 0.0)}

var main
var sk: W3DSkin
var phase := 0
var frames := 0
var todo: Array = []
var at := 0
var buildings: Array = []      # {kind, p, half, yaw, src, large, doors: [{p, face}]}
var walls := {}                # cella di 8 -> collisori (coordinate di gioco), per sapere se una porta e' ostruita
var violations: Array = []     # [regola, posizione, testo]
var counts := {}               # tipo -> per bioma
var seen_ids := {}
var started := 0


func _process(_dt: float) -> void:
	frames += 1
	if frames == 5:
		main.persist["bosses"]["boss_jailer"] = true
		if main.area != "world":
			main._do_change("world")
		main.state = "play"
	if frames < 200:
		return
	sk = main.skin as W3DSkin
	match phase:
		0:
			started = Time.get_ticks_msec()
			sk.bg_sync()
			sk.bg_enabled = false
			for cy in range(0, ceili(float(Game.MH) / main.CH)):
				for cx in range(0, ceili(float(Game.MW) / main.CH)):
					main.gen_chunk(cx, cy)
					todo.append(Vector2i(cx, cy))
			print("CENSIMENTO terreno: ", todo.size(), " zone")
			phase = 1
		1:      # luoghi, edifici e arredi della logica in tutte le zone
			for i in PER_FRAME:
				if at >= todo.size():
					break
				main.finalize_chunk(todo[at])
				at += 1
			if at >= todo.size():
				sk.bg_sync()
				sk._index_landmarks()
				todo.clear()
				var lo := Vector2i((-sk.world_off / sk.CHS).floor())
				var hi := Vector2i(((Vector2(Game.MW, Game.MH) - sk.world_off) / sk.CHS).ceil())
				for cz in range(lo.y, hi.y):
					for cx in range(lo.x, hi.x):
						todo.append(Vector2i(cx, cz))
				at = 0
				print("CENSIMENTO blocchi 3D da costruire: ", todo.size())
				phase = 2
		2:
			var t0 := Time.get_ticks_msec()
			while at < todo.size() and Time.get_ticks_msec() - t0 < 250:
				_build(todo[at])
				at += 1
				if at % 200 == 0:
					print("CENSIMENTO ", at, "/", todo.size())
			if at >= todo.size():
				phase = 3
		3:
			_map_buildings()
			_check_slopes()
			_check_names()
			_check_large()
			_check_tombs()
			_check_placing()
			_report()
			get_tree().quit(1 if not violations.is_empty() else 0)
			phase = 4


# ------------------------------------------------------------------ raccolta
func _build(k: Vector2i) -> void:
	sk.bg_sync()
	sk.jobs.clear()
	sk.job_keys.clear()
	sk.house_doors.clear()      # le porte trovate dopo sono quelle di questo blocco
	var had: bool = sk.chunks.has(k)
	sk._enqueue(k)
	var guard := 0
	while not sk.jobs.is_empty() and guard < 5000:
		guard += 1
		if sk._job_step(sk.jobs[0]):
			sk.jobs.remove_at(0)
	sk.job_keys.erase(k)
	if not sk.chunks.has(k):
		return
	var chunk: Dictionary = sk.chunks[k]
	var off: Vector2 = sk.world_off
	for cl: Array in chunk["cols"]:
		var g: Array = cl.duplicate()
		g[1] = (cl[1] as Vector2) + off
		var key := Vector2i(((g[1] as Vector2) / 8.0).floor())
		if not walls.has(key):
			walls[key] = []
		(walls[key] as Array).append(g)
	for piece: Dictionary in chunk.get("pieces", []):
		if not piece.has("reg") or seen_ids.has(piece["id"]):
			continue
		var kind: String = piece["kind"]
		var large := W3DBig.KINDS.has(kind)
		if not large and not WorldPlan.BUILDING_KINDS.has(kind):
			continue
		seen_ids[piece["id"]] = true
		var b := _footprint(kind, (piece["p"] as Vector2) + off, piece["cols"], large)
		b["src"] = "generato"
		for key in piece.get("doors", []):
			if sk.house_doors.has(key):
				var dv: Vector3 = sk.house_doors[key]
				var gp := Vector2(dv.x, dv.y) + off
				var face := Vector2(cos(dv.z), -sin(dv.z))
				(b["doors"] as Array).append({"p": gp, "face": face, "front": gp + face * DOOR_FRONT})
		buildings.append(b)
	if not had:
		(chunk["node"] as Node3D).queue_free()
		sk.chunks.erase(k)


## ingombro di un edificio: il suo ostacolo piu' grande (il corpo); per le grandi strutture, tutto cio' che occupano
func _footprint(kind: String, p: Vector2, cols: Array, large: bool) -> Dictionary:
	var b := {"kind": kind, "p": p, "half": Vector2.ONE * W3DStructs.radius(kind) * 0.7, "yaw": 0.0, "large": large, "doors": []}
	if cols.is_empty():
		return b
	if large:
		var lo := Vector2(1e9, 1e9)
		var hi := Vector2(-1e9, -1e9)
		for cl: Array in cols:
			var reach := Vector2.ONE * (float(cl[2]) if cl[0] == "c" else (cl[2] as Vector2).length())
			var centre: Vector2 = (cl[1] as Vector2) + sk.world_off
			lo = lo.min(centre - reach)
			hi = hi.max(centre + reach)
		b["p"] = (lo + hi) * 0.5
		b["half"] = (hi - lo) * 0.5
		var parts: Array = []      # la pendenza si misura sotto cio' che e' costruito, non sul rettangolo che lo contiene
		var reach_max := 0.0
		for cl: Array in cols:
			var centre: Vector2 = (cl[1] as Vector2) + sk.world_off
			var half: Vector2 = Vector2.ONE * float(cl[2]) if cl[0] == "c" else cl[2]
			parts.append([centre, half, 0.0 if cl[0] == "c" else float(cl[3])])
			reach_max = maxf(reach_max, centre.distance_to(p) + half.length())
		b["parts"] = parts
		b["extent"] = reach_max
		return b
	var best := 0.0
	for cl: Array in cols:
		var area := PI * float(cl[2]) * float(cl[2]) if cl[0] == "c" else 4.0 * (cl[2] as Vector2).x * (cl[2] as Vector2).y
		if area > best:
			best = area
			b["p"] = (cl[1] as Vector2) + sk.world_off
			b["half"] = Vector2.ONE * float(cl[2]) if cl[0] == "c" else cl[2]
			b["yaw"] = 0.0 if cl[0] == "c" else float(cl[3])
	return b


## gli edifici che la logica piazza sulla mappa e il 3D disegna negli stessi punti
func _map_buildings() -> void:
	for entry: Dictionary in main.landmarks:
		var name := str(entry["n"])
		if entry["ghost"] or not W3DLandmarks._starts(name, W3DLandmarks.DOORED + ["cathedral_top"]):
			continue
		var foot := Vector2(entry["f"] as Vector2i)
		var kind := name.get_slice("_top", 0) if name.contains("_top") else name.get_slice("_", 0)
		var b := {"kind": "mappa:" + kind, "p": Vector2(entry["c"] as Vector2i) + foot * 0.5, "half": foot * 0.5, "yaw": 0.0, "large": false, "doors": [], "src": "mappa"}
		for door: Dictionary in main.map_doors:
			var outside: Vector2 = Vector2(door["cell"] as Vector2i) + Vector2(0.5, 0.5)
			if Rect2(Vector2(entry["c"] as Vector2i) - Vector2(1, 1), foot + Vector2(2, 3)).has_point(outside):
				(b["doors"] as Array).append({"p": Vector2((door["pos"] as Vector2) / Game.TS), "face": Vector2(0, 1), "front": outside})
				break
		buildings.append(b)


# ------------------------------------------------------------------ geometria
func _axis(b: Dictionary, local: Vector2) -> Vector2:
	var yaw: float = b["yaw"]
	return (b["p"] as Vector2) + Vector2(local.x * cos(yaw) + local.y * sin(yaw), -local.x * sin(yaw) + local.y * cos(yaw))


func _samples(b: Dictionary, margin: float) -> Array:
	return Array(WorldPlan.samples(b["p"], b["half"], b["yaw"], margin))


func _corners(b: Dictionary) -> PackedVector2Array:
	var half: Vector2 = (b["half"] as Vector2) - Vector2.ONE * OVERLAP_SLACK
	return PackedVector2Array([_axis(b, Vector2(-half.x, -half.y)), _axis(b, Vector2(half.x, -half.y)), _axis(b, Vector2(half.x, half.y)), _axis(b, Vector2(-half.x, half.y))])


func _wet(p: Vector2) -> bool:
	var c := Vector2i(p.floor())
	return main.inb(c) and main.water[main.idx(c)] == 1 and main.bridge[main.idx(c)] == 0


func _biome(p: Vector2) -> int:
	return clampi(main.biome_at(clampi(int(p.x), 0, Game.MW - 1), clampi(int(p.y), 0, Game.MH - 1)), 0, BIOMES.size() - 1)


func _flag(rule: int, p: Vector2, text: String) -> void:
	violations.append([rule, p, "%s (%d, %d) %s" % [text, roundi(p.x), roundi(p.y), BIOMES[_biome(p)]]])


# ------------------------------------------------------------------ regole
func _check_slopes() -> void:
	for b: Dictionary in buildings:
		var lo := 1e9
		var hi := -1e9
		var points: Array = []
		if b.has("parts"):
			for part: Array in b["parts"]:
				points.append_array(Array(WorldPlan.samples(part[0], part[1], part[2], WorldPlan.SLOPE_MARGIN)))
		else:
			points = _samples(b, WorldPlan.SLOPE_MARGIN)
		for q: Vector2 in points:
			var h := sk.elev_at(q.x, q.y)
			lo = minf(lo, h)
			hi = maxf(hi, h)
		b["slope"] = hi - lo
		if hi - lo > WorldPlan.MAX_SLOPE:
			var note := ""
			if b.has("extent"):
				note = " (arriva a %.0f celle dal centro, raggio dichiarato %.0f)" % [b["extent"], W3DStructs.radius(b["kind"])]
			_flag(1, b["p"], "%s, dislivello %.2f%s" % [b["kind"], hi - lo, note])


func _check_names() -> void:
	var by_name := {}
	for po: Dictionary in main.pois:
		var n := str(po["n"])
		if not by_name.has(n):
			by_name[n] = []
		(by_name[n] as Array).append(Vector2(po["cell"] as Vector2i))
	for n in by_name:
		var list: Array = by_name[n]
		for i in range(1, list.size()):
			_flag(3, list[i], "\"%s\" copia %d di %d" % [n, i + 1, list.size()])


## le grandi strutture del piano si vedono tutte: ogni tipo almeno una volta, nessuno oltre il limite
func _check_large() -> void:
	var left: Array = buildings.filter(func(b): return b["large"])
	var copies := {}
	for big: Dictionary in main.world_plan["large"]:
		var q := Vector2(big["pos"] as Vector2i)
		var found := -1
		for i in left.size():
			if left[i]["kind"] == big["kind"] and (left[i]["p"] as Vector2).distance_to(q) < 25.0:
				found = i
				break
		if found < 0:
			_flag(4, q, "%s pianificata e non costruita" % big["kind"])
			continue
		left.remove_at(found)
		copies[big["kind"]] = int(copies.get(big["kind"], 0)) + 1
		if int(copies[big["kind"]]) > WorldPlan.LARGE_MAX_COPIES:
			_flag(4, q, "%s ripetuta oltre il limite" % big["kind"])
	for kind in W3DBig.KINDS:
		if not copies.has(kind):
			_flag(4, Vector2(main.SEEDS[0] as Vector2i), "nel mondo non c'e' nessun %s" % kind)


func _check_tombs() -> void:
	var yards := WorldPlan.tomb_places(main)
	for b: Dictionary in buildings:
		var kind: String = str(b["kind"]).trim_prefix("mappa:")
		if not TOMBS.has(kind):
			continue
		if not yards.any(func(y): return (y as Rect2).grow(2.0).has_point(b["p"])):
			_flag(5, b["p"], str(b["kind"]))


func _check_placing() -> void:
	var grid := {}
	for i in buildings.size():
		var b: Dictionary = buildings[i]
		if b["large"]:
			continue
		if _samples(b, 0.0).any(func(q): return _wet(q)):
			_flag(7, b["p"], "%s sull'acqua" % b["kind"])
		var cell := Vector2i(((b["p"] as Vector2) / 16.0).floor())
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				for j in grid.get(cell + Vector2i(dx, dy), []):
					var o: Dictionary = buildings[j]
					if not Geometry2D.intersect_polygons(_corners(b), _corners(o)).is_empty():
						_flag(7, b["p"], "%s sovrapposto a %s" % [b["kind"], o["kind"]])
		if not grid.has(cell):
			grid[cell] = []
		(grid[cell] as Array).append(i)
	for b: Dictionary in buildings:
		for door: Dictionary in b["doors"]:
			var face: Vector2 = door["face"]
			var front: Vector2 = door["front"]
			var blocker := _walled(front)
			if _wet(front) or not blocker.is_empty():
				_flag(7, b["p"], "%s con la porta ostruita [%s]" % [b["kind"], "acqua" if blocker.is_empty() else "ostacolo %s in %s grande %s, davanti %s" % [blocker[0], str(blocker[1]), str(blocker[2]), str(front)]])
			var road: Dictionary = sk._road_near((door["p"] as Vector2) - sk.world_off)
			var toward: Vector2 = (road["nearest"] as Vector2) + sk.world_off - (b["p"] as Vector2)
			if float(road["d"]) <= DOOR_ROAD_RANGE and toward.length() > 1.0 and face.dot(toward.normalized()) < 0.0:
				_flag(7, b["p"], "%s con la porta che volta le spalle alla strada" % b["kind"])


## l'ostacolo che occupa il punto (vuoto se e' libero)
func _walled(p: Vector2) -> Array:
	var cell := Vector2i((p / 8.0).floor())
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			for cl: Array in walls.get(cell + Vector2i(dx, dy), []):
				if sk._col_hit(cl, p, 0.3):
					return cl
	return []


# ------------------------------------------------------------------ vuoti
const SEE := 24.0              # entro quante celle un luogo si nota camminando (la vista arriva a circa 27)
const HERO_SPEED := 5.25       # celle al secondo a piedi
const LONG_GAP := 60.0         # secondi senza niente di notevole: soglia di PIANO.md


## lungo le vie principali: per quanto si cammina senza vedere un luogo con un nome, un abitato o una grande struttura
func _emptiness() -> Array:
	var notable: Array = []      # [centro, raggio]
	for po: Dictionary in main.pois:
		notable.append([Vector2(po["cell"] as Vector2i), 8.0])
	for big: Dictionary in main.world_plan["large"]:
		notable.append([Vector2(big["pos"] as Vector2i), float(big["r"])])
	for c: Vector2i in main.world_plan["cemeteries"]:
		notable.append([Vector2(c), 8.0])
	for i in main.SEEDS.size():
		notable.append([Vector2(main.SEEDS[i] as Vector2i), 22.0 if i in [0, 6] else 12.0])
	for e in main.ENTR.values():
		notable.append([Vector2(e as Vector2i), 6.0])
	var gaps: Array = []
	var walked := 0
	var lonely := 0
	for ri in main.ROADS.size():
		var run := 0
		var path: Array = main.road_paths[ri]
		for k in path.size() + 1:
			var seen := true
			if k < path.size():
				var q := Vector2(path[k] as Vector2i)
				seen = notable.any(func(n): return q.distance_to(n[0]) < float(n[1]) + SEE)
				walked += 1
			if not seen:
				run += 1
				continue
			if run > 0:
				# i percorsi procedono a passi di un lato: in diagonale si cammina circa il 25% in meno
				var secs := run * 0.8 / HERO_SPEED
				gaps.append(secs)
				if secs > LONG_GAP:
					lonely += 1
				run = 0
	gaps.sort()
	gaps.reverse()
	var empty_total := 0.0
	for g in gaps:
		empty_total += g
	return ["vuoti sulle %d vie principali (%d s di cammino in tutto): %d tratti senza niente in vista, %d s in totale" % [main.ROADS.size(), roundi(walked * 0.8 / HERO_SPEED), gaps.size(), roundi(empty_total)],
		"tratti vuoti oltre %d s: %d; i piu' lunghi (s): %s" % [int(LONG_GAP), lonely, ", ".join(gaps.slice(0, 6).map(func(g): return str(roundi(g))))]]


# ------------------------------------------------------------------ rapporto
func _tally(table: Dictionary, key: String, p: Vector2) -> void:
	if not table.has(key):
		table[key] = [0, 0, 0, 0, 0, 0, 0]
	table[key][_biome(p)] += 1


func _table(title: String, table: Dictionary) -> Array:
	var out: Array = ["", title, "%-28s %6s  %s" % ["tipo", "totale", " ".join(BIOMES)]]
	var keys := table.keys()
	keys.sort_custom(func(a, b): return _sum(table[a]) > _sum(table[b]))
	for key in keys:
		var cells: Array = []
		for i in BIOMES.size():
			cells.append("%*d" % [BIOMES[i].length(), table[key][i]])
		out.append("%-28s %6d  %s" % [key, _sum(table[key]), " ".join(cells)])
	return out


func _sum(row: Array) -> int:
	var n := 0
	for v in row:
		n += int(v)
	return n


func _report() -> void:
	var by_kind := {}
	for b: Dictionary in buildings:
		_tally(by_kind, str(b["kind"]), b["p"])
	var places := {}
	for po: Dictionary in main.pois:
		_tally(places, str(po["n"]), Vector2(po["cell"] as Vector2i))
	var per_rule := {}
	var rule_table := {}
	for v in violations:
		per_rule[v[0]] = int(per_rule.get(v[0], 0)) + 1
		_tally(rule_table, "regola %d: %s" % [v[0], RULE_NAMES[v[0]]], v[1])
	var bad_slopes := {}
	for b: Dictionary in buildings:
		if float(b["slope"]) > WorldPlan.MAX_SLOPE:
			_tally(bad_slopes, str(b["kind"]), b["p"])
	var head: Array = ["CENSIMENTO DEL MONDO", "mappa %d x %d celle, seme %d, edifici %d, luoghi di interesse %d" % [Game.MW, Game.MH, main.world_seed, buildings.size(), main.pois.size()]]
	for rule in RULE_NAMES:
		head.append("regola %d (%s): %d violazioni" % [rule, RULE_NAMES[rule], int(per_rule.get(rule, 0))])
	var steepness: Array = []
	for limit: float in [WorldPlan.MAX_SLOPE, 0.5, 1.0, 2.0]:
		steepness.append("oltre %.2f: %d" % [limit, buildings.filter(func(b): return float(b["slope"]) > limit).size()])
	head.append("pendenza degli edifici, " + ", ".join(steepness))
	var found := {}
	for b: Dictionary in buildings:
		if b["large"]:
			found[b["kind"]] = int(found.get(b["kind"], 0)) + 1
	var planned := {}
	for m in sk.megas:
		if W3DBig.KINDS.has(str(m[0])):
			planned[m[0]] = int(planned.get(m[0], 0)) + 1
	head.append("grandi strutture pianificate %s" % str(planned))
	head.append("grandi strutture costruite davvero %s" % str(found))
	head.append("cimiteri e chiese dove possono stare cappelle e mausolei: %d" % WorldPlan.tomb_places(main).size())
	head.append_array(_emptiness())
	var lines: Array = head.duplicate()
	lines.append_array(_table("EDIFICI", by_kind))
	lines.append_array(_table("LUOGHI DI INTERESSE", places))
	lines.append_array(_table("VIOLAZIONI PER BIOMA", rule_table))
	lines.append_array(_table("EDIFICI IN PENDIO", bad_slopes))
	lines.append_array(["", "ELENCO DELLE VIOLAZIONI (posizione in celle)"])
	var ordered := violations.duplicate()
	ordered.sort_custom(func(a, b): return a[0] < b[0])
	for v in ordered:
		lines.append("regola %d  %s" % [v[0], v[2]])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://censimento"))
	var f := FileAccess.open("user://censimento/rapporto.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	_draw_map()
	for v in violations:
		if v[0] in [1, 7]:
			print("CENSIMENTO violazione ", v[0], " ", v[2])
	for line in head:
		print("CENSIMENTO ", line)
	print("CENSIMENTO rapporto: ", ProjectSettings.globalize_path("user://censimento/rapporto.txt"), " (", (Time.get_ticks_msec() - started) / 1000, " s)")


## mappa: biomi, strade, acqua; edifici in bianco, violazioni con il colore della regola
func _draw_map() -> void:
	var img := Image.create(Game.MW, Game.MH, false, Image.FORMAT_RGB8)
	for y in Game.MH:
		for x in Game.MW:
			var i: int = y * Game.MW + x
			var col: Color = BIOME_COLORS[clampi(main.biome[i], 0, BIOME_COLORS.size() - 1)]
			if main.outside[i] == 1:
				col = Color(0.02, 0.03, 0.05)
			elif main.water[i] == 1:
				col = Color(0.1, 0.25, 0.45)
			elif main.road[i] == 1:
				col = Color(0.55, 0.47, 0.35)
			img.set_pixel(x, y, col)
	for b: Dictionary in buildings:
		_dot(img, b["p"], 2, Color.WHITE)
	for rule in [3, 7, 5, 4, 1]:
		for v in violations:
			if v[0] == rule:
				_dot(img, v[1], 4 if rule == 4 else (2 if rule == 1 else 1), RULE_COLORS[rule])
	img.resize(Game.MW * 2, Game.MH * 2, Image.INTERPOLATE_NEAREST)
	img.save_png("user://censimento/mappa.png")


func _dot(img: Image, p: Vector2, r: int, col: Color) -> void:
	img.fill_rect(Rect2i(Vector2i(p) - Vector2i(r, r), Vector2i(r, r) * 2).intersection(Rect2i(0, 0, img.get_width(), img.get_height())), col)
