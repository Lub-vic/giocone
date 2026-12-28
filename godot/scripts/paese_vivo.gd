class_name PaeseVivo
extends RefCounted
## La vita dei paesi: ogni abitante ha una casa vera (le porte del motore 3D, W3D.house_doors), posti suoi sparsi per il
## paese secondo il mestiere, e strade che girano attorno agli ostacoli. Di sera rientra dalla porta di casa, che si apre e
## si richiude; in certe case l'ultimo che rientra da' un giro di chiave, e fino al mattino non ci entra nemmeno Kilgore.
## Nessuno compare o sparisce sotto gli occhi: o passa da una porta, o e' troppo lontano per vederlo.
## Il comportamento del singolo sta in villager.gd; qui ci sono i dati di tutto il paese.

const RAGGI := {0: 31, 2: 14, 3: 26, 5: 12}      # come in_settlement: seme del paese -> celle dal centro
const LONTANO := 46.0 * 16.0      # px da Kilgore: oltre non si vede niente, chi e' li' arriva subito dove deve andare
const CHIAVE := 0.6               # quante case chiudono a chiave di notte
const APRE := 2.6                 # quanto e' svelta la porta (giri di cardine al secondo circa)
const DENTRO := 1.35              # celle oltre la soglia: li' si e' gia' spariti nel buio della casa

static var zone := {}
static var _rng := RandomNumberGenerator.new()


## mondo nuovo: si ricomincia (lo chiama place_villagers). Finche' il paese non e' stato guardato nessuno si vede
static func azzera(m) -> void:
	for z: Dictionary in zone.values():
		for p: Dictionary in (z["porte"] as Dictionary).values():
			_togli(p)
	zone = {}
	_rng.randomize()
	for v: Villager in m.villagers:
		if not v.echo:
			v.state = "attesa"
			v.visible = false


static func _zona(m, reg: int) -> Dictionary:
	if not zone.has(reg):
		var r := int(RAGGI[reg])
		var c: Vector2i = m.SEEDS[reg]
		var g := AStarGrid2D.new()
		g.region = Rect2i(c - Vector2i(r, r), Vector2i(r * 2 + 1, r * 2 + 1))
		g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		g.update()
		g.fill_solid_region(g.region)
		var fare: Array[Vector2i] = []
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if x * x + y * y <= r * r:
					fare.append(c + Vector2i(x, y))
		zone[reg] = {"c": c, "r": r, "g": g, "tutte": fare, "i": 0, "saltate": 0, "pronta": false, "porte": {}, "luoghi": [], "t": 0.0}
	return zone[reg]


static func pronta(reg: int) -> bool:
	return zone.has(reg) and bool(zone[reg]["pronta"])


## a ogni fotogramma di gioco (main.gd)
static func step(m, dt: float) -> void:
	if m.area != "world" or not (m.skin is W3DSkin) or not (m.skin as W3DSkin).world_on:
		return
	PaesaniUrti.guarda_fissi(m, dt)
	for reg: int in RAGGI:
		if m.player.position.distance_to(m.cell_pos(m.SEEDS[reg])) > (float(RAGGI[reg]) + 40.0) * 16.0:
			continue
		var z := _zona(m, reg)
		_guarda(m, reg, z, 300 if z["pronta"] or z.get("lontano", false) else 5000)
		z["t"] = float(z["t"]) - dt
		if float(z["t"]) <= 0.0:
			z["t"] = 1.0
			if z["pronta"]:
				_porte(m, z)
				_case(m, reg, z)
		for p: Dictionary in (z["porte"] as Dictionary).values():
			_muovi_porta(m, p, dt)


## tutto subito, dietro la schermata di caricamento: quando si vede il paese ognuno e' gia' al suo posto
static func prepara(m) -> void:
	if m.area != "world" or not (m.skin is W3DSkin) or not (m.skin as W3DSkin).world_on:
		return
	for reg: int in RAGGI:
		if m.player.position.distance_to(m.cell_pos(m.SEEDS[reg])) < (float(RAGGI[reg]) + 30.0) * 16.0:
			var z := _zona(m, reg)
			if not z["pronta"]:
				_guarda(m, reg, z, 3000000)
	riassesta(m)


## legge dove si puo' camminare, un poco per fotogramma; finito il giro ricomincia piano (case distrutte, arredi nuovi)
static func _guarda(m, reg: int, z: Dictionary, budget: int) -> void:
	var sk := m.skin as W3DSkin
	var g: AStarGrid2D = z["g"]
	var tutte: Array[Vector2i] = z["tutte"]
	var t0 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < budget:
		var c := tutte[int(z["i"])]
		var loc := (Vector2(c) + Vector2(0.5, 0.5) - sk.world_off) / float(W3D.CHS)
		if sk.chunks.has(Vector2i(floori(loc.x), floori(loc.y))):
			g.set_point_solid(c, not sk.world_free(m.cell_pos(c), 5.0))
		else:
			z["saltate"] = int(z["saltate"]) + 1
		z["i"] = int(z["i"]) + 1
		if int(z["i"]) < tutte.size():
			continue
		z["i"] = 0
		var mancano := int(z["saltate"])
		z["saltate"] = 0
		z["lontano"] = mancano > tutte.size() / 3      # il borgo non e' ancora costruito: si riprova piano, non a tutta forza a ogni fotogramma
		if mancano > tutte.size() / 3:
			return      # il paese non e' ancora costruito: si riprova
		_luoghi(m, z)
		_porte(m, z)
		if not z["pronta"] and not (z["porte"] as Dictionary).is_empty():
			z["pronta"] = true
			_case(m, reg, z)
			_presenta(m, reg)
		return


## i posti dove si sta: sparsi per tutto il paese, raggiungibili a piedi dal centro, non davanti alle porte
static func _luoghi(m, z: Dictionary) -> void:
	var g: AStarGrid2D = z["g"]
	var c: Vector2i = z["c"]
	var via := _libera(g, c, 6)
	if via == Vector2i(-1, -1):
		return
	var visti := {via: true}
	var coda: Array[Vector2i] = [via]
	var k := 0
	while k < coda.size():
		var q := coda[k]
		k += 1
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := q + d
			if not visti.has(n) and g.is_in_boundsv(n) and not g.is_point_solid(n):
				visti[n] = true
				coda.append(n)
	z["raggiunte"] = visti
	var out: Array = []
	for i in 1400:
		if out.size() >= 70 or coda.size() < 8:
			break
		var q2 := coda[_rng.randi() % coda.size()]
		var largo := true
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			largo = largo and visti.has(q2 + d)
		if not largo:
			continue
		var p: Vector2 = m.cell_pos(q2)
		var solo := true
		for o: Vector2 in out:
			if o.distance_squared_to(p) < 56.0 * 56.0:
				solo = false
				break
		for pd: Dictionary in (z["porte"] as Dictionary).values():
			if (pd["fronte"] as Vector2).distance_squared_to(p) < 60.0 * 60.0:      # davanti alle porte si passa
				solo = false
				break
		if solo:
			out.append(p)
	z["luoghi"] = out


static func _libera(g: AStarGrid2D, c: Vector2i, r: int) -> Vector2i:
	var best := Vector2i(-1, -1)
	var bd := 1e9
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			var q := c + Vector2i(x, y)
			if g.is_in_boundsv(q) and not g.is_point_solid(q) and float(x * x + y * y) < bd:
				bd = float(x * x + y * y)
				best = q
	return best


## le porte vere delle case del paese
static func _porte(m, z: Dictionary) -> void:
	var sk := m.skin as W3DSkin
	var porte: Dictionary = z["porte"]
	var g: AStarGrid2D = z["g"]
	var viste: Dictionary = z.get("raggiunte", {})
	for key in sk.house_doors:
		if porte.has(key):
			continue
		var dv: Vector3 = sk.house_doors[key]
		var gp := Vector2(dv.x, dv.y) + sk.world_off
		if gp.distance_to(Vector2(z["c"] as Vector2i)) > float(z["r"]) - 1.0:
			continue
		var dir := Vector2(cos(dv.z), -sin(dv.z))
		var f := Vector2i(-1, -1)
		var fronte := Vector2.ZERO
		for a: float in [1.3, 1.7, 2.1, 0.9, 2.5]:      # dritto davanti alla porta, dove si sta in piedi
			var q := gp + dir * a
			var qc := Vector2i(q.floor())
			if f.x < 0 and viste.has(qc) and sk.world_free(q * 16.0, 4.0):
				f = qc
				fronte = q * 16.0
		if f.x < 0:
			f = _libera(g, Vector2i((gp + dir * 1.6).floor()), 2)
			if f.x < 0 or not viste.has(f):
				continue
			fronte = m.cell_pos(f)
		var og: Vector2 = (sk.house_door_orig.get(key, Vector2(dv.x, dv.y)) as Vector2) + sk.world_off
		porte[key] = {"key": key, "gp": gp, "dir": dir, "yaw": dv.z, "fronte": fronte, "soglia": gp * 16.0, "dentro": (gp - dir * DENTRO) * 16.0,
			"dest": "int|house|%d|%d" % [roundi(og.x), roundi(og.y)], "abit": [], "chiave": float(absi(hash(key)) % 100) / 100.0 < CHIAVE,
			"serrata": false, "chiusa_t": 0.0, "usa": 0.0, "ang": 0.0, "nodo": null, "anta": null}
	for key in porte.keys():      # la casa non c'e' piu': chi ci stava ne cerca un'altra
		var p: Dictionary = porte[key]
		if sk.house_doors.has(key):
			continue
		var loc := ((p["gp"] as Vector2) - sk.world_off) / float(W3D.CHS)
		if sk.chunks.has(Vector2i(floori(loc.x), floori(loc.y))):
			for v: Villager in m.villagers:
				if is_same(v.porta, p):
					v.porta = {}
			_togli(p)
			porte.erase(key)


## a ognuno la sua casa: le case abitate sono sparse per il paese, una o due persone per casa
static func _case(m, reg: int, z: Dictionary) -> void:
	var senza: Array = m.villagers.filter(func(v): return is_instance_valid(v) and v.region == reg and not v.echo and v.porta.is_empty())
	if senza.is_empty():
		_sfolla(m, z)
		return
	if (z["porte"] as Dictionary).is_empty():
		return
	if not z.has("ordine") or (z["ordine"] as Array).any(func(k): return not (z["porte"] as Dictionary).has(k)):
		var resto: Array = (z["porte"] as Dictionary).keys()
		resto.sort()
		var ordine: Array = [resto.pop_front()]
		while not resto.is_empty():      # ogni volta la casa piu' lontana da quelle gia' prese
			var best = resto[0]
			var bd := -1.0
			for k in resto:
				var d := 1e9
				for o in ordine:
					d = minf(d, (z["porte"][k]["gp"] as Vector2).distance_squared_to(z["porte"][o]["gp"]))
				if d > bd:
					bd = d
					best = k
			resto.erase(best)
			ordine.append(best)
		z["ordine"] = ordine
	var ord: Array = z["ordine"]
	for v: Villager in senza:
		var n := int(v.vid.get_slice("_", 1)) if v.vid.contains("_") else absi(hash(v))
		var p: Dictionary = z["porte"][ord[int(n * 0.67) % ord.size()]]
		(p["abit"] as Array).append(v)
		v.porta = p
		v.home_door = p["fronte"]


## una casa costruita dopo (ai margini del paese) e ancora vuota: ci va chi sta dove si e' in tre o piu', mentre e' al chiuso
## o lontano dagli occhi
static func _sfolla(m, z: Dictionary) -> void:
	for p: Dictionary in (z["porte"] as Dictionary).values():
		if not (p["abit"] as Array).is_empty():
			continue
		for q: Dictionary in (z["porte"] as Dictionary).values():
			if (q["abit"] as Array).size() < 3 or q["serrata"]:
				continue
			for v in q["abit"]:
				if is_instance_valid(v) and (v.state == "inside" or (v.state == "work" and v.position.distance_to(m.player.position) > 300.0)):
					(q["abit"] as Array).erase(v)
					(p["abit"] as Array).append(v)
					v.porta = p
					v.home_door = p["fronte"]
					if v.state == "inside":
						v.position = p["dentro"]
					return


## vanno a letto a ore un po' diverse, e si alzano allo stesso modo
static func a_letto(m, v: Villager) -> bool:
	if Campaign.sheltering(m):
		return not VillageMind.defends(m, v)
	var a := float(absi(hash(v.vid + "s")) % 100) / 100.0
	var l: float = m.day_light()
	return l < (0.2 + 0.25 * a if m.day_t > 0.5 else 0.3 + 0.3 * a)


## la prima volta che si vede il paese: chi sarebbe sotto gli occhi di Kilgore esce di casa, gli altri sono gia' in giro
static func _presenta(m, reg: int) -> void:
	PaesaniUrti.guarda_fissi(m, 9.0)      # subito: nessuno va messo addosso all'Anziano
	for v: Villager in m.villagers:
		if v.state != "attesa" or v.region != reg:
			continue
		if a_letto(m, v):
			_a_casa(v, 0.0)
			continue
		var p := posto(m, v)
		if p != Vector2.INF and p.distance_to(m.player.position) > LONTANO:
			_in_giro(v, p)
		else:
			_a_casa(v, _rng.randf_range(0.0, 14.0))


## dopo un sonno, un caricamento o il ritorno da un interno (lo schermo e' nero): ognuno dove deve essere a quest'ora
static func riassesta(m) -> void:
	PaesaniUrti.guarda_fissi(m, 9.0)      # subito: nessuno va messo addosso all'Anziano
	for v: Villager in m.villagers:
		if not is_instance_valid(v) or v.echo or v.dead or v.state == "post" or not pronta(v.region) or v.porta.is_empty():
			continue
		if a_letto(m, v):
			_a_casa(v, 0.0)
			continue
		var p := posto(m, v)
		if p == Vector2.INF:
			_a_casa(v, _rng.randf_range(0.0, 14.0))
		else:
			_in_giro(v, p)
	for z: Dictionary in zone.values():
		for p: Dictionary in (z["porte"] as Dictionary).values():
			_togli(p)
			p["serrata"] = bool(p["chiave"]) and _tutti_dentro(m, p)


static func _a_casa(v: Villager, fra: float) -> void:
	v.state = "inside"
	v.visible = false
	v.position = v.porta["dentro"] if not v.porta.is_empty() else v.home_door
	v.st_t = fra
	v.via = PackedVector2Array()


static func _in_giro(v: Villager, p: Vector2) -> void:
	v.state = "work"
	v.visible = true
	v.position = p
	v.goal = Vector2.ZERO
	v.st_t = _rng.randf_range(1.0, 14.0)
	v.via = PackedVector2Array()


# ------------------------------------------------------------------ dove si va
## il prossimo posto di un paesano, secondo il mestiere (INF = nessuno libero)
static func posto(m, v: Villager) -> Vector2:
	if not pronta(v.region):
		return Vector2.INF
	var z: Dictionary = zone[v.region]
	var tutti: Array = z["luoghi"]
	if tutti.is_empty():
		return Vector2.INF
	var cen: Vector2 = m.cell_pos(z["c"])
	var r := float(z["r"]) * 16.0
	var dado := _rng.randf()
	var attorno := Vector2.INF      # si resta qui vicino
	var vicino := 9.0 * 16.0
	var fuori := false              # ai margini: orti, siepi, ingressi del paese
	match v.role:
		"guardia":
			fuori = dado < 0.7
		"contadino", "contadina":
			fuori = dado < 0.5
			attorno = v.home_door if dado > 0.75 else Vector2.INF
		"cacciatore":
			fuori = dado < 0.8
		"fabbro":
			attorno = _bottega(m, z, "smithy", v.home_door) if dado < 0.75 else Vector2.INF
		"monaco":
			attorno = _bottega(m, z, "chapel", v.home_door) if dado < 0.6 else Vector2.INF
		"anziano":
			attorno = v.home_door if dado < 0.6 else cen
		"bambino":
			vicino = 13.0 * 16.0
			attorno = v.home_door
			for o: Villager in m.villagers:      # i bambini si cercano
				if dado < 0.6 and is_instance_valid(o) and o != v and o.role == "bambino" and o.region == v.region and o.state == "work":
					attorno = o.position
	for giro in 3:      # se non c'e' posto si diventa meno esigenti
		for i in 14:
			var p: Vector2 = tutti[_rng.randi() % tutti.size()]
			if giro < 2 and attorno != Vector2.INF and p.distance_to(attorno) > vicino * (1.0 + giro):
				continue
			if giro < 2 and fuori and p.distance_to(cen) < r * (0.55 - 0.2 * giro):
				continue
			if p.distance_to(v.position) < 40.0:
				continue
			var preso := PaesaniUrti.preso(m, v, p)
			var in_piazza := 0
			for o: Villager in m.villagers:
				if o == v or not is_instance_valid(o) or o.state != "work":
					continue
				var dove := o.goal if o.goal != Vector2.ZERO else o.position
				in_piazza += 1 if dove.distance_to(cen) < 8.0 * 16.0 else 0
			if preso or (in_piazza >= 3 and p.distance_to(cen) < 8.0 * 16.0):      # la piazza non e' mai affollata
				continue
			return p
	return Vector2.INF


static func _bottega(m, z: Dictionary, tipo: String, altrimenti: Vector2) -> Vector2:
	for d: Dictionary in m.doors:
		if str(d["dest"]).begins_with("int|" + tipo) and (d["pos"] as Vector2).distance_to(m.cell_pos(z["c"])) < float(z["r"]) * 16.0:
			return d["pos"]
	return altrimenti


## un vicino fermo con cui scambiare due parole, INF se non ce n'e'
static func chi_parla(m, v: Villager) -> Vector2:
	if not pronta(v.region):
		return Vector2.INF
	var g: AStarGrid2D = zone[v.region]["g"]
	for o: Villager in m.villagers:
		if o == v or not is_instance_valid(o) or o.region != v.region or o.state != "work" or o.goal != Vector2.ZERO:
			continue
		var d := o.position.distance_to(v.position)
		if d < PaesaniUrti.distanza(v, o) + 20.0 or d > 14.0 * 16.0:
			continue
		var p := o.position + (v.position - o.position).normalized() * (PaesaniUrti.distanza(v, o) + 2.0)      # vicini, ma senza toccarsi
		var c := Vector2i((p / 16.0).floor())
		if g.is_in_boundsv(c) and not g.is_point_solid(c) and not PaesaniUrti.preso(m, v, p + (v.position - o.position).normalized() * 6.0):
			return p
	return Vector2.INF


## strada a piedi da un punto all'altro, senza spigoli inutili (vuota = fuori dal paese, o nessun passaggio)
## evita: [[posizione, raggio in px]] da aggirare (gente ferma in mezzo alla strada)
static func strada(m, reg: int, da: Vector2, a: Vector2, evita := []) -> PackedVector2Array:
	if not pronta(reg):
		return PackedVector2Array()
	var g: AStarGrid2D = zone[reg]["g"]
	if not evita.is_empty():
		var tolte: Array[Vector2i] = []
		for e: Array in evita:
			var r := ceili(float(e[1]) / 16.0)
			var ce := Vector2i(((e[0] as Vector2) / 16.0).floor())
			for y in range(-r, r + 1):
				for x in range(-r, r + 1):
					var q := ce + Vector2i(x, y)
					if g.is_in_boundsv(q) and not g.is_point_solid(q) and (m.cell_pos(q) as Vector2).distance_to(e[0]) < float(e[1]):
						g.set_point_solid(q, true)
						tolte.append(q)
		var giro := strada(m, reg, da, a)
		for q in tolte:
			g.set_point_solid(q, false)
		return giro
	var ca := Vector2i((da / 16.0).floor())
	var cb := Vector2i((a / 16.0).floor())
	if not g.is_in_boundsv(ca) or not g.is_in_boundsv(cb):
		return PackedVector2Array()
	if g.is_point_solid(ca):
		ca = _libera(g, ca, 3)
	if g.is_point_solid(cb):
		cb = _libera(g, cb, 3)
	if ca.x < 0 or cb.x < 0:
		return PackedVector2Array()
	var celle := g.get_id_path(ca, cb)
	if celle.is_empty():
		return PackedVector2Array()
	var out := PackedVector2Array()
	var i := 0
	while i < celle.size() - 1:
		var j := mini(i + 9, celle.size() - 1)
		while j > i + 1 and not _dritto(g, celle[i], celle[j]):
			j -= 1
		out.append(m.cell_pos(celle[j]))
		i = j
	if Vector2i((a / 16.0).floor()) == cb:
		out.append(a)
	return out


static func _dritto(g: AStarGrid2D, a: Vector2i, b: Vector2i) -> bool:
	var da := Vector2(a) + Vector2(0.5, 0.5)
	var db := Vector2(b) + Vector2(0.5, 0.5)
	var lato := (db - da).normalized().orthogonal() * 0.35
	var n := maxi(2, ceili(da.distance_to(db) * 2.0))
	for i in n + 1:
		var p := da.lerp(db, float(i) / n)
		if g.is_point_solid(Vector2i((p + lato).floor())) or g.is_point_solid(Vector2i((p - lato).floor())):
			return false
	return true


# ------------------------------------------------------------------ porte
## qualcuno sta passando: la porta si apre e resta aperta ancora un poco. Vero quando e' abbastanza aperta
static func apri(m, p: Dictionary) -> bool:
	if p["serrata"]:
		p["serrata"] = false
		_suono(m, p, "porta_chiave", 0.0)
		p["usa"] = -0.7      # prima il giro di chiave, poi la porta
		return false
	if float(p["usa"]) < 0.0:
		return false
	if float(p["ang"]) <= 0.0 and float(p["usa"]) <= 0.0:
		_suono(m, p, "porta_apre", 0.0)
	p["usa"] = 0.45
	return float(p["ang"]) > 0.75


static func _muovi_porta(m, p: Dictionary, dt: float) -> void:
	if float(p["usa"]) < 0.0:
		p["usa"] = minf(0.0, float(p["usa"]) + dt)
	else:
		p["usa"] = maxf(0.0, float(p["usa"]) - dt)
	var prima := float(p["ang"])
	var ang := move_toward(prima, 1.0 if float(p["usa"]) > 0.0 else 0.0, APRE * dt)
	p["ang"] = ang
	if ang > 0.0:
		if p["nodo"] == null or not is_instance_valid(p["nodo"]):
			_metti(m, p)
		(p["anta"] as Node3D).rotation.y = -ease(ang, -1.8) * deg_to_rad(105.0)
	elif prima > 0.0:
		_togli(p)
		_suono(m, p, "porta_chiude", 0.0)
		p["chiusa_t"] = 1.1
	if float(p["chiusa_t"]) > 0.0:
		p["chiusa_t"] = float(p["chiusa_t"]) - dt
		if float(p["chiusa_t"]) <= 0.0 and bool(p["chiave"]) and not p["serrata"] and _tutti_dentro(m, p):
			p["serrata"] = true
			_suono(m, p, "porta_chiave", 0.0)


static func _tutti_dentro(m, p: Dictionary) -> bool:
	var n := 0
	for v in p["abit"]:
		if not is_instance_valid(v) or v.dead:
			continue
		n += 1
		if v.state != "inside" or not a_letto(m, v):
			return false
	return n > 0


## Kilgore prova la maniglia: "" se si entra
static func blocco(dest: String) -> String:
	for z: Dictionary in zone.values():
		for p: Dictionary in (z["porte"] as Dictionary).values():
			if p["serrata"] and str(p["dest"]) == dest:
				return "CHIUSA A CHIAVE. DENTRO DORMONO"
	return ""


static func _suono(m, p: Dictionary, nome: String, vol: float) -> void:
	var d: float = (p["soglia"] as Vector2).distance_to(m.player.position) / 16.0
	if d < 18.0 and m.sfx_node != null:
		m.sfx_node.play(nome, vol - d * 0.9)


## la porta dipinta sul muro non si muove: finche' e' aperta le si mette davanti il vano buio e un'anta vera
static func _metti(m, p: Dictionary) -> void:
	var sk := m.skin as W3DSkin
	var gp: Vector2 = p["gp"]
	var n := Node3D.new()
	n.position = Vector3(gp.x, 0.0, gp.y)
	n.rotation.y = float(p["yaw"])
	var b := W3DBuilder.new()
	b.box(Transform3D(Basis.IDENTITY, Vector3(-0.42, 1.02, 0.0)), Vector3(0.24, 2.0, 1.12), Color(0.004, 0.003, 0.004), 0.0, 0)
	n.add_child(_pezzo(sk, b))
	var anta := Node3D.new()
	anta.position = Vector3(-0.27, 0.0, -0.56)
	var a := W3DBuilder.new()
	a.rn.seed = hash(p["key"])
	for i in 5:
		a.box(Transform3D(Basis.IDENTITY, Vector3(0.0, 1.03, 0.12 + i * 0.22)), Vector3(0.06, 1.94, 0.205), W3DFacade.PLANK, 0.14, 0)
	for lv in [0.42, 1.55]:
		a.box(Transform3D(Basis.IDENTITY, Vector3(0.0, lv, 0.56)), Vector3(0.1, 0.085, 1.02), W3DFacade.IRON, 0.05, 0)
	anta.add_child(_pezzo(sk, a))
	n.add_child(anta)
	sk.vp.add_child(n)
	p["nodo"] = n
	p["anta"] = anta


static func _pezzo(sk: W3DSkin, b: W3DBuilder) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = b.mesh()
	mi.material_override = sk.mat_prop
	mi.extra_cull_margin = 20.0      # quota e curvatura le aggiunge lo shader
	return mi


static func _togli(p: Dictionary) -> void:
	if p["nodo"] != null and is_instance_valid(p["nodo"]):
		(p["nodo"] as Node).queue_free()
	p["nodo"] = null
	p["anta"] = null
	p["ang"] = 0.0
	p["usa"] = 0.0
