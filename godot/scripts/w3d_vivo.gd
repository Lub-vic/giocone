class_name W3DVivo
extends RefCounted
## DISTRUZIONE SENZA RICOSTRUIRE. Volo in ufo e guida distruggono case, oggetti e pezzi di castello: rifare ogni volta
## il blocco (un castello intero, piu' tutti gli squarci gia' aperti) fermava il gioco. Qui i triangoli colpiti si
## schiacciano in un punto direttamente nella mesh che sta sulla scheda video, e per rimetterli basta riscriverli:
## la geometria vera (il W3DBuilder del blocco) non cambia mai. Ogni triangolo conta quanti tagli lo coprono, quindi
## due squarci sovrapposti si annullano in qualunque ordine.
## Cio' che e' distrutto resta scritto in ufo_cut, ufo_holes, ufo_gone_cells e ufo_rubble del motore: se il blocco si
## ricostruisce per altri motivi, riapplica() lo rimette com'era.

const CELLA := 2.4            # lato delle celle in cui sono divisi i triangoli per trovare quelli di uno squarcio
const VUOTO_MAX := 24         # triangoli intatti fra due tagliati che conviene riscrivere insieme


## lo stato di un blocco: cnt = tagli per triangolo; tagli = id -> che cosa ha tolto; celle = triangoli per cella
static func _stato(ch: Dictionary) -> Dictionary:
	if not ch.has("vivo"):
		var cnt := PackedByteArray()
		cnt.resize(floori((ch["o"] as W3DBuilder).v.size() / 3.0))
		ch["vivo"] = {"cnt": cnt, "tagli": {}, "celle": null, "lavoro": -1, "esito": [], "attesa": {}}
	return ch["vivo"]


# ------------------------------------------------------------------ indice dei triangoli (in un altro thread)
static func _indicizza(v: PackedVector3Array, esito: Array) -> void:
	var celle := {}
	for i in range(0, v.size() - 2, 3):
		var s := v[i] + v[i + 1] + v[i + 2]
		var c := Vector2i(floori(s.x / (3.0 * CELLA)), floori(s.z / (3.0 * CELLA)))
		if not celle.has(c):
			celle[c] = PackedInt32Array()
		celle[c].append(floori(i / 3.0))
	esito.append(celle)


static func prepara(ch: Dictionary) -> void:
	var s := _stato(ch)
	if s["celle"] == null and int(s["lavoro"]) < 0:
		s["lavoro"] = WorkerThreadPool.add_task(_indicizza.bind((ch["o"] as W3DBuilder).v, s["esito"]), false, "squarci")


## le grandi strutture vicine preparano l'indice prima che si spari
static func prepara_vicino(sk: W3DSkin, p: Vector2, raggio: float) -> void:
	for mc: Dictionary in sk.mega_cols.values():
		var c: Vector2 = mc["c"]
		if c.distance_to(p) > raggio + float(mc["r"]):
			continue
		var k := Vector2i(floori(c.x / sk.CHS), floori(c.y / sk.CHS))
		if sk.chunks.has(k):
			prepara(sk.chunks[k])


## una volta per fotogramma: gli squarci che aspettavano l'indice
static func aggiorna(sk: W3DSkin) -> void:
	for id: String in sk.ufo_holes:
		var k: Vector2i = sk.ufo_holes[id]["chunk"]
		if sk.chunks.has(k) and (sk.chunks[k] as Dictionary).has("vivo"):
			var s: Dictionary = sk.chunks[k]["vivo"]
			if (s["attesa"] as Dictionary).has(id) and _pronto(s):
				(s["attesa"] as Dictionary).erase(id)
				_squarcia(sk.chunks[k], id, sk.ufo_holes[id])


static func _pronto(s: Dictionary) -> bool:
	if s["celle"] != null:
		return true
	if int(s["lavoro"]) < 0 or not WorkerThreadPool.is_task_completed(int(s["lavoro"])):
		return false
	WorkerThreadPool.wait_for_task_completion(int(s["lavoro"]))
	s["lavoro"] = -1
	s["celle"] = s["esito"][0]
	return true


# ------------------------------------------------------------------ distruggere
static func squarcio(sk: W3DSkin, id: String) -> void:
	var info: Dictionary = sk.ufo_holes[id]
	if not sk.chunks.has(info["chunk"]):
		return
	var ch: Dictionary = sk.chunks[info["chunk"]]
	prepara(ch)
	var s: Dictionary = ch["vivo"]
	if _pronto(s):
		_squarcia(ch, id, info)
	else:
		s["attesa"][id] = true


static func _squarcia(ch: Dictionary, id: String, info: Dictionary) -> void:
	var s: Dictionary = ch["vivo"]
	if (s["tagli"] as Dictionary).has(id):
		return
	var v := (ch["o"] as W3DBuilder).v
	var p: Vector2 = info["p"]
	var r: float = info["r"]
	var tri := PackedInt32Array()
	for cz in range(floori((p.y - r) / CELLA), floori((p.y + r) / CELLA) + 1):
		for cx in range(floori((p.x - r) / CELLA), floori((p.x + r) / CELLA) + 1):
			for t: int in (s["celle"] as Dictionary).get(Vector2i(cx, cz), PackedInt32Array()):
				var q := (v[t * 3] + v[t * 3 + 1] + v[t * 3 + 2]) / 3.0
				if Vector2(q.x - p.x, q.z - p.y).length_squared() < r * r:
					tri.append(t)
	tri.sort()
	s["tagli"][id] = {"tri": tri}
	_conta(ch, tri, 1)


## toglie un pezzo (oggetto, casa, luogo della mappa): facce, ostacoli, luci, fumo e porte
static func togli(sk: W3DSkin, k: Vector2i, id: String, piece: Dictionary, raggio: float) -> void:
	if not sk.chunks.has(k):
		return
	var ch: Dictionary = sk.chunks[k]
	var s := _stato(ch)
	if (s["tagli"] as Dictionary).has(id):
		return
	var rec := {"da": floori(int(piece["v0"]) / 3.0), "a": floori(int(piece["v1"]) / 3.0), "cols": [], "lamps": [], "breakables": [], "fumi": [], "porte": {}}
	s["tagli"][id] = rec
	_conta_tratto(ch, rec["da"], rec["a"], 1)
	for nome: String in ["cols", "breakables"]:
		var tutti: Array = ch[nome]
		for x in piece.get(nome, []):
			for i in range(tutti.size() - 1, -1, -1):
				if is_same(tutti[i], x):
					tutti.remove_at(i)
					rec[nome].append(x)
					break
	W3D.colli_cambiati(ch)
	for l in piece.get("lamps", []):
		if (ch["lamps"] as Array).has(l):
			(ch["lamps"] as Array).erase(l)
			rec["lamps"].append(l)
	for f in piece.get("smokes", []):
		for riga: Array in ch["fumi"]:
			if riga[0] == f and is_instance_valid(riga[1]):
				(riga[1] as Node3D).visible = false
				rec["fumi"].append(riga[1])
	var porte: Array = piece.get("doors", [])
	if porte.is_empty() and raggio > 0.0:      # un blocco rifatto non sa piu' quali porte sono sue: quelle attaccate alla casa
		for key in sk.house_doors:
			var dv: Vector3 = sk.house_doors[key]
			if Vector2(dv.x, dv.y).distance_to(piece["p"]) < raggio:
				porte.append(key)
	for key in porte:
		if sk.house_doors.has(key):
			rec["porte"][key] = sk.house_doors[key]
			sk.ufo_drop_door(key)


## le macerie sono una mesh a parte, figlia del blocco
static func macerie(sk: W3DSkin, id: String) -> void:
	var info: Dictionary = sk.ufo_rubble[id]
	if not sk.chunks.has(info["chunk"]):
		return
	var ch: Dictionary = sk.chunks[info["chunk"]]
	var s := _stato(ch)
	if (s["tagli"] as Dictionary).has("macerie:" + id):
		return
	var o := W3DBuilder.new()
	o.rn.seed = hash(id)
	o.sat = 1.55
	o.con = 1.45
	o.auto_mat = true
	var lamps: Array = []
	sk.ufo_make_rubble(o, info["p"], info["r"], lamps)
	var mi := MeshInstance3D.new()
	mi.mesh = o.mesh()
	mi.material_override = sk.mat
	(ch["node"] as Node3D).add_child(mi)
	for f: Vector3 in o.smokes:
		mi.add_child(sk._make_smoke(f))
	(ch["lamps"] as Array).append_array(lamps)
	s["tagli"]["macerie:" + id] = {"nodo": mi, "luci": lamps}


# ------------------------------------------------------------------ rimettere
static func rimetti(sk: W3DSkin, k: Vector2i, id: String) -> void:
	if not sk.chunks.has(k) or not (sk.chunks[k] as Dictionary).has("vivo"):
		return
	var ch: Dictionary = sk.chunks[k]
	var s: Dictionary = ch["vivo"]
	(s["attesa"] as Dictionary).erase(id)
	for nome: String in [id, "macerie:" + id]:
		if not (s["tagli"] as Dictionary).has(nome):
			continue
		var rec: Dictionary = s["tagli"][nome]
		s["tagli"].erase(nome)
		_ridai(sk, ch, rec)
		if rec.has("tri"):
			_conta(ch, rec["tri"], -1)
		elif rec.has("da"):
			_conta_tratto(ch, rec["da"], rec["a"], -1)


## tutto cio' che un taglio aveva tolto, tranne le facce
static func _ridai(sk: W3DSkin, ch: Dictionary, rec: Dictionary) -> void:
	for nome: String in ["cols", "lamps", "breakables"]:
		(ch[nome] as Array).append_array(rec.get(nome, []))
	W3D.colli_cambiati(ch)
	for n in rec.get("fumi", []):
		if is_instance_valid(n):
			(n as Node3D).visible = true
	var porte: Dictionary = rec.get("porte", {})
	for key in porte:
		sk.house_doors[key] = porte[key]
	if rec.has("nodo"):
		if is_instance_valid(rec["nodo"]):
			(rec["nodo"] as Node3D).queue_free()
		for l in rec["luci"]:
			(ch["lamps"] as Array).erase(l)


## fine del volo: ogni mesh si riscrive intera, una volta sola
static func rimetti_tutto(sk: W3DSkin) -> void:
	sk.ufo_cut.clear()
	sk.ufo_holes.clear()
	sk.ufo_gone_cells.clear()
	sk.ufo_rubble.clear()
	for k in sk.chunks:
		_rimetti_blocco(sk, sk.chunks[k])


static func _rimetti_blocco(sk: W3DSkin, ch: Dictionary) -> void:
	if not ch.has("vivo"):
		return
	var s: Dictionary = ch["vivo"]
	for rec: Dictionary in (s["tagli"] as Dictionary).values():
		_ridai(sk, ch, rec)
	if int(s["lavoro"]) >= 0:
		WorkerThreadPool.wait_for_task_completion(int(s["lavoro"]))
	if (s["cnt"] as PackedByteArray).count(0) != (s["cnt"] as PackedByteArray).size():
		_scrivi_byte(ch, 0, (ch["o"] as W3DBuilder).v)
	ch.erase("vivo")


## il blocco si e' appena ricostruito (o la sua mesh e' cambiata): cio' che era distrutto torna distrutto
static func riapplica(sk: W3DSkin, k: Vector2i) -> void:
	if sk.ufo_cut.is_empty() and sk.ufo_holes.is_empty() and sk.ufo_gone_cells.is_empty() and sk.ufo_rubble.is_empty():
		return
	var ch: Dictionary = sk.chunks[k]
	for piece: Dictionary in ch["pieces"]:
		if sk.ufo_cut.has(piece["id"]):
			togli(sk, k, str(piece["id"]), piece, 0.0)
	for piece: Dictionary in ch["luoghi"]:
		if sk.ufo_gone_cells.has(piece["cella"]):
			togli(sk, k, str(piece["id"]), piece, 0.0)
	for id: String in sk.ufo_holes:
		if sk.ufo_holes[id]["chunk"] == k:
			squarcio(sk, id)
	for id: String in sk.ufo_rubble:
		if sk.ufo_rubble[id]["chunk"] == k:
			macerie(sk, id)


# ------------------------------------------------------------------ facce
static func _conta(ch: Dictionary, tri: PackedInt32Array, passo: int) -> void:
	var cnt: PackedByteArray = ch["vivo"]["cnt"]
	var cambia := PackedInt32Array()
	for t in tri:
		var prima := cnt[t]
		cnt[t] = prima + passo
		if (prima == 0) != (prima + passo == 0):
			cambia.append(t)
	ch["vivo"]["cnt"] = cnt
	var i := 0
	while i < cambia.size():
		var j := i
		while j + 1 < cambia.size() and cambia[j + 1] - cambia[j] <= VUOTO_MAX:
			j += 1
		_scrivi(ch, cambia[i], cambia[j] + 1)
		i = j + 1


static func _conta_tratto(ch: Dictionary, da: int, a: int, passo: int) -> void:
	if a <= da:
		return
	var cnt: PackedByteArray = ch["vivo"]["cnt"]
	var tratto := cnt.slice(da, a)
	if tratto.count(0 if passo > 0 else 1) == a - da:      # nessun altro taglio qui: tutto insieme
		tratto.fill(1 if passo > 0 else 0)
		ch["vivo"]["cnt"] = cnt.slice(0, da) + tratto + cnt.slice(a)
	else:
		for t in range(da, a):
			cnt[t] = cnt[t] + passo
		ch["vivo"]["cnt"] = cnt
	_scrivi(ch, da, a)


## riscrive i triangoli da `da` ad `a` (escluso): quelli tagliati schiacciati in un punto
static func _scrivi(ch: Dictionary, da: int, a: int) -> void:
	var cnt: PackedByteArray = (ch["vivo"]["cnt"] as PackedByteArray).slice(da, a)
	var pv := (ch["o"] as W3DBuilder).v.slice(da * 3, a * 3)
	var interi := cnt.count(0)
	if interi == 0:
		pv.fill(pv[0])
	elif interi < cnt.size():
		for i in cnt.size():
			if cnt[i] != 0:
				pv[i * 3 + 1] = pv[i * 3]
				pv[i * 3 + 2] = pv[i * 3]
	_scrivi_byte(ch, da, pv)


static func _scrivi_byte(ch: Dictionary, da: int, pv: PackedVector3Array) -> void:
	var omi: MeshInstance3D = ch["omi"]
	if omi == null or not is_instance_valid(omi) or pv.is_empty():
		return
	(omi.mesh as ArrayMesh).surface_update_vertex_region(0, da * 36, pv.to_byte_array())      # 3 vertici da 12 byte


## per le prove: [blocchi toccati, triangoli nascosti]
static func stato(sk: W3DSkin) -> Array:
	var n := 0
	var blocchi := 0
	for k in sk.chunks:
		if (sk.chunks[k] as Dictionary).has("vivo"):
			var cnt: PackedByteArray = sk.chunks[k]["vivo"]["cnt"]
			var via := cnt.size() - cnt.count(0)
			n += via
			blocchi += 1 if via > 0 else 0
	return [blocchi, n]
