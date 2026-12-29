class_name Gesti
extends RefCounted
## CIO' CHE KILGORE PUO' FARE AL MONDO (grafica nuova, mondo aperto), senza pannelli ne' spiegazioni:
## - di notte spegne e riaccende torce e pire: al buio i nemici si accorgono di lui molto piu' tardi, sotto una luce prima.
##   Anche l'acqua e il gelo spengono, il fuoco riaccende; all'alba qualcuno le ha riaccese tutte;
## - suona le campane cadute: tutto cio' che e' sveglio o dorme li' attorno va verso il rintocco, e lascia lui in pace.
##   La prima volta si alzano anche i morti delle tombe vicine;
## - taglia la corda all'impiccato: il corpo cade, e non e' detto che resti a terra. Il paese se ne ricorda;
## - scoperchia i sarcofagi: dentro c'e' qualcosa, o qualcuno.
## Corde e coperchi restano come li ha lasciati (persist "gesti").

# tipo: [mezzo ingombro x, z, quanto vicino]
const MISURE := {"torcia": [0.35, 0.35, 1.25], "pira": [0.75, 0.75, 1.1], "sarcofago": [0.62, 1.18, 1.0], "corda": [1.7, 1.3, 1.0], "campana": [1.7, 0.6, 1.1]}
const VOCI := {"sarcofago": "SCOPERCHIA", "corda": "TAGLIA LA CORDA", "campana": "SUONA LA CAMPANA"}
const NOTTE := 0.45
const CHIAMA := 640.0          # px: da quanto lontano si sente la campana
const DURA_CHIAMA := 15.0

static var spente := {}        # chiave -> {p (celle), r, k}
static var esca: Node2D = null
static var chiama_t := 0.0
static var _scelto: Dictionary = {}
static var _t := 0.0
static var _mosse: Array = []      # animazioni in corso
static var _cose: Array = []       # nodi messi nei blocchi: [nodo, blocco, posto] (se l'oggetto si rompe se ne vanno)


static func tipo_di(path: String) -> String:
	if path.contains("/lampione/"):
		return "torcia"
	if path.contains("/pira/"):
		return "pira"
	if path.contains("/sarcofago/"):
		return "sarcofago"
	if path.contains("/campanile_crollato/"):
		return "campana"
	return "corda" if path.ends_with("/forca_1.tscn") else ""


static func via() -> void:
	spente.clear()
	_mosse.clear()
	_cose.clear()
	_scelto = {}
	chiama_t = 0.0
	if is_instance_valid(esca):
		esca.queue_free()
	esca = null


static func _chiave(p: Vector2) -> String:
	return "%d,%d" % [roundi(p.x * 10.0), roundi(p.y * 10.0)]


static func _fatti(gm) -> Dictionary:
	if not gm.persist.has("gesti"):
		gm.persist["gesti"] = {}
	return gm.persist["gesti"]


## il pezzo del blocco a cui appartiene un oggetto (vuoto se e' stato distrutto)
static func _pezzo(ch: Dictionary, t: Transform3D) -> Dictionary:
	var q := Vector2(t.origin.x, t.origin.z)
	for pz: Dictionary in ch.get("pieces", []):
		if (pz["p"] as Vector2).distance_to(q) < 0.4 and int(pz["v1"]) - int(pz["v0"]) > 300:
			return pz
	return {}


## un blocco appena costruito (Corvi.giro): cio' che era gia' stato fatto torna com'era
static func arriva(sk: W3DSkin, k: Vector2i, ch: Dictionary) -> void:
	var o: W3DBuilder = ch["o"]
	if o.gesti.is_empty():
		return
	var fatti := _fatti(sk.gm)
	var cambia := false
	for g: Array in o.gesti:
		var t: Transform3D = g[1]
		var c := _chiave(Vector2(t.origin.x, t.origin.z) + sk.world_off)
		if not fatti.has(c) or not str(g[0]) in ["corda", "sarcofago"]:
			continue
		var pz := _pezzo(ch, t)
		if pz.is_empty():
			continue
		cambia = true
		var tri := _scelte(o, pz, t, str(g[0]))
		if str(g[0]) == "sarcofago":
			_sposta(o, tri, t, _coperchio_giu(float(fatti[c])))
		else:
			_mozza(o, pz, t)
			_non_gira(sk, t)
			if int(fatti[c]) == 1:
				_sposta(o, tri, t, _corpo_giu(1.0, 1.0))
			else:      # si e' alzato e se n'e' andato
				_spegni_facce(o, tri)
	if cambia:
		(ch["omi"] as MeshInstance3D).mesh = o.mesh()
		W3DVivo.riapplica(sk, k)


# ------------------------------------------------------------------ facce
## i triangoli che si muovono: il coperchio, il corpo appeso, la campana
static func _scelte(o: W3DBuilder, pz: Dictionary, t: Transform3D, tipo: String) -> PackedInt32Array:
	var out := PackedInt32Array()
	var inv := t.affine_inverse()
	for i in range(int(pz["v0"]), mini(int(pz["v1"]), o.v.size()) - 2, 3):
		var a := inv * o.v[i]
		var b := inv * o.v[i + 1]
		var c := inv * o.v[i + 2]
		var giu := minf(a.y, minf(b.y, c.y))
		var su := maxf(a.y, maxf(b.y, c.y))
		var ok := false
		if tipo == "sarcofago":
			ok = giu > 0.69 and su > 0.757
		else:
			var ce := Vector2(0.70, 0.02) if tipo == "corda" else Vector2.ZERO
			var r := 0.0
			for q: Vector3 in [a, b, c]:
				r = maxf(r, Vector2(q.x, q.z).distance_to(ce))
			if tipo == "corda":
				ok = giu > 0.85 and su < 3.60 and r < 0.62 and not (r < 0.10 and su - giu > 0.5)
			else:
				ok = giu > 1.35 and su < 3.08 and r < 0.86
		if ok:
			out.append(i)
	return out


static func _spegni_facce(o: W3DBuilder, tri: PackedInt32Array) -> void:
	for i in tri:
		o.v[i + 1] = o.v[i]
		o.v[i + 2] = o.v[i]


static func _sposta(o: W3DBuilder, tri: PackedInt32Array, t: Transform3D, x: Transform3D) -> void:
	var m := t * x * t.affine_inverse()
	for i in tri:
		for k in 3:
			o.v[i + k] = m * o.v[i + k]


## della corda resta un mozzicone
static func _mozza(o: W3DBuilder, pz: Dictionary, t: Transform3D) -> void:
	var inv := t.affine_inverse()
	for i in range(int(pz["v0"]), mini(int(pz["v1"]), o.v.size())):
		var q := inv * o.v[i]
		if q.y > 2.9 and q.y < 3.5 and Vector2(q.x, q.z).distance_to(Vector2(0.70, 0.0)) < 0.045:
			q.y = 3.62
			o.v[i] = t * q


static func _non_gira(sk: W3DSkin, t: Transform3D) -> void:
	var q := t * Vector3(0.70, 0, 0.02)
	for i in range(Vita.girevoli.size() - 1, -1, -1):
		var g: Dictionary = Vita.girevoli[i]
		if is_instance_valid(g["n"]) and (g["p"] as Vector3).distance_to(q) < 0.3:
			Vita.girevoli.remove_at(i)


## stacca quei triangoli dalla mesh del blocco e ne fa un nodo che si muove (dentro il blocco)
static func _stacca(sk: W3DSkin, k: Vector2i, t: Transform3D, tri: PackedInt32Array) -> MeshInstance3D:
	var ch: Dictionary = sk.chunks[k]
	var o: W3DBuilder = ch["o"]
	var m := o.mats()
	var b := W3DBuilder.new()
	b.tagged = true
	var inv := t.affine_inverse()
	for i in tri:
		for j in 3:
			b.v.append(inv * o.v[i + j])
			b.c.append(o.c[i + j])
			var w := m[(i + j) * 4 + 3]
			b.mt.append_array(PackedFloat32Array([m[(i + j) * 4], m[(i + j) * 4 + 1], m[(i + j) * 4 + 2], w - 64.0 if w >= 64.0 else w]))
	_spegni_facce(o, tri)
	(ch["omi"] as MeshInstance3D).mesh = o.mesh()
	W3DVivo.riapplica(sk, k)
	var perno := Node3D.new()
	perno.transform = t
	(ch["node"] as Node3D).add_child(perno)
	var mi := MeshInstance3D.new()
	mi.mesh = b.mesh()
	mi.material_override = sk.mat
	mi.extra_cull_margin = 60.0
	perno.add_child(mi)
	_cose.append([perno, k, t])
	return mi


# ------------------------------------------------------------------ pose (nello spazio dell'oggetto)
static func _coperchio_giu(lato: float) -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, -lato * 0.87), Vector3(lato * 0.90, 0.53, 0.06)) * Transform3D(Basis.IDENTITY, Vector3(0, -0.80, 0))


## il corpo: cade in piedi sul palco, poi si accascia in avanti
static func _corpo_giu(cade: float, crolla: float) -> Transform3D:
	var piedi := Vector3(0.70, 1.16, 0.02)
	return Transform3D(Basis(Vector3.RIGHT, crolla * 1.50) * Basis(Vector3.UP, crolla * 0.35), Vector3(0.70, lerpf(1.16, 0.60, cade) + 0.18 * crolla, 0.02 - 0.75 * crolla)) * Transform3D(Basis.IDENTITY, -piedi)


# ------------------------------------------------------------------ ogni fotogramma
static func giro(sk: W3DSkin, dt: float) -> void:
	var gm = sk.gm
	var giorno: bool = sk.world_on and gm.day_light() > 0.75
	for c: String in spente.keys():
		var s: Dictionary = spente[c]
		if giorno:
			s["via"] = true
		s["k"] = move_toward(float(s["k"]), 0.0 if s.get("via", false) else 1.0, dt * 3.5)
		if s.get("via", false) and float(s["k"]) <= 0.0:
			spente.erase(c)
	if chiama_t > 0.0:
		chiama_t -= dt
	_anima(sk, dt)
	_t -= dt
	if _t <= 0.0:
		_t = 0.12
		_scelto = _cerca(sk)
		for i in range(_cose.size() - 1, -1, -1):
			var q: Array = _cose[i]
			if not is_instance_valid(q[0]):
				_cose.remove_at(i)
			elif sk.chunks.has(q[1]) and _pezzo(sk.chunks[q[1]], q[2]).is_empty():
				(q[0] as Node3D).queue_free()
				_cose.remove_at(i)


static func _cerca(sk: W3DSkin) -> Dictionary:
	var gm = sk.gm
	if gm.state != "play" or gm.side_scroll_active or gm.ufo != null:
		return {}
	if not sk.world_on:
		return StanzaViva.cerca(gm)
	var qui: Vector2 = gm.player.position / 16.0
	var notte: bool = gm.day_light() < NOTTE
	var me := INF
	var out := {}
	for k: Vector2i in sk.chunks:
		var o: Variant = sk.chunks[k].get("o")
		if not o is W3DBuilder:
			continue
		for g: Array in (o as W3DBuilder).gesti:
			var tipo := str(g[0])
			var t: Transform3D = g[1]
			var p := Vector2(t.origin.x, t.origin.z) + sk.world_off
			if p.distance_squared_to(qui) > 12.0 or (tipo in ["torcia", "pira"] and not notte):
				continue
			var q := t.affine_inverse() * Vector3(qui.x - sk.world_off.x, t.origin.y, qui.y - sk.world_off.y)
			var mi: Array = MISURE[tipo]
			var d := Vector2(maxf(absf(q.x) - mi[0], 0.0), maxf(absf(q.z) - mi[1], 0.0)).length()
			if d > float(mi[2]) or d >= me:
				continue
			var c := _chiave(p)
			if tipo in ["corda", "sarcofago"] and _fatti(gm).has(c):
				continue
			if tipo == "campana" and chiama_t > 0.0:
				continue
			if _pezzo(sk.chunks[k], t).is_empty():
				continue
			me = d
			out = {"tipo": tipo, "k": k, "t": t, "p": p, "c": c, "lato": -1.0 if q.x > 0.0 else 1.0}
	return {} if out.is_empty() or Vita._combatte(gm) else out


## cio' che si puo' fare qui (testo del tasto), o niente
static func azione(gm) -> String:
	if _scelto.is_empty() or not Incendio.pronto(gm):
		return ""
	if str(_scelto["tipo"]) in ["torcia", "pira"]:
		return "RIACCENDI" if spente.has(_scelto["c"]) else "SPEGNI"
	return VOCI[_scelto["tipo"]]


static func premi(gm) -> void:
	if azione(gm) == "":
		return
	var e := _scelto
	_scelto = {}
	_t = 0.4
	fai(gm, e)


static func fai(gm, e: Dictionary) -> void:
	var sk := gm.skin as W3DSkin
	var px: Vector2 = (e["p"] as Vector2) * 16.0
	match str(e["tipo"]):
		"torcia", "pira":
			if spente.has(e["c"]):
				_riaccendi(gm, e["c"])
			else:
				_spegni(gm, e["c"], e["p"], str(e["tipo"]))
		"sarcofago":
			_fatti(gm)[e["c"]] = e["lato"]
			var ch: Dictionary = sk.chunks[e["k"]]
			var tri := _scelte(ch["o"], _pezzo(ch, e["t"]), e["t"], "sarcofago")
			_mosse.append({"tipo": "coperchio", "n": _stacca(sk, e["k"], e["t"], tri), "t": 0.0, "e": e, "gm": gm})
			gm.snd("rumble")
			gm.snd("urto_pietra")
		"corda":
			var h := absi(hash(e["c"])) % 100
			_fatti(gm)[e["c"]] = 2 if h < 40 else 1
			var ch: Dictionary = sk.chunks[e["k"]]
			var pz := _pezzo(ch, e["t"])
			_non_gira(sk, e["t"])
			var tri := _scelte(ch["o"], pz, e["t"], "corda")
			_mozza(ch["o"], pz, e["t"])
			_mosse.append({"tipo": "corpo", "n": _stacca(sk, e["k"], e["t"], tri), "t": 0.0, "e": e, "gm": gm, "alza": h < 40})
			gm.snd("swing")
			var d: Dictionary = VillageMind.data(gm)
			d["pieta"] = int(d.get("pieta", 0)) + 1
		"campana":
			_suona(gm, sk, e, px)


# ------------------------------------------------------------------ torce e buio
static func _spegni(gm, c: String, p: Vector2, tipo: String) -> void:
	spente[c] = {"p": p, "r": 1.5 if tipo == "pira" else 1.0, "k": 0.0, "tipo": tipo}
	gm.snd("lume_spento")
	gm.burst(p * 16.0 + Vector2(0, -10), Color(0.16, 0.15, 0.15), 7, 16.0, 0.9)


static func _riaccendi(gm, c: String) -> void:
	if spente.has(c) and not spente[c].get("via", false):
		spente[c]["via"] = true
		gm.snd2("fuoco_prende", "bonfire")


## acqua e gelo le spengono (Incendio.spegni), il fuoco le riaccende (Incendio.accendi)
static func magia(gm, px: Vector2, raggio: float, fuoco: bool) -> void:
	var qui := px / 16.0
	if fuoco:
		for c: String in spente.keys():
			if (spente[c]["p"] as Vector2).distance_to(qui) < raggio / 16.0 + 0.8:
				_riaccendi(gm, c)
		return
	if str(gm.area) != "world":
		StanzaViva.spegni(gm, px, raggio)
		return
	if gm.day_light() > NOTTE or not Incendio.pronto(gm):
		return
	var sk := gm.skin as W3DSkin
	for k: Vector2i in sk.chunks:
		var o: Variant = sk.chunks[k].get("o")
		if o is W3DBuilder:
			for g: Array in (o as W3DBuilder).gesti:
				if str(g[0]) in ["torcia", "pira"]:
					var t: Transform3D = g[1]
					var p := Vector2(t.origin.x, t.origin.z) + sk.world_off
					if p.distance_to(qui) < raggio / 16.0 + 0.8 and not spente.has(_chiave(p)) and not _pezzo(sk.chunks[k], t).is_empty():
						_spegni(gm, _chiave(p), p, str(g[0]))


static func e_spenta(p: Vector2) -> bool:
	for c: String in spente:
		if float(spente[c]["k"]) > 0.7 and (spente[c]["p"] as Vector2).distance_squared_to(p) < 1.2:
			return true
	return false


## quanta luce c'e' addosso a Kilgore, da 0 a 1 (torce, pire, falo', incendi)
static func luce(gm) -> float:
	var sk := gm.skin as W3DSkin
	var qui: Vector2 = gm.player.position / 16.0
	var l := 0.0
	for q: Array in sk._lam_cand:
		var v: Vector4 = q[1]
		l = maxf(l, minf(v.w / 1.2, 1.0) * smoothstep(10.0, 3.5, Vector2(v.x, v.z).distance_to(qui)))
	for f: Dictionary in Incendio.fuochi:
		l = maxf(l, smoothstep(12.0, 5.0, (f["p"] as Vector2).distance_to(qui)))
	return l


## quanto si allarga o si stringe (al quadrato) la distanza a cui i nemici si accorgono di lui
static func vista(gm) -> float:
	if str(gm.area) != "world":
		return StanzaViva.vista(gm)
	var notte: float = 1.0 - gm.day_light()
	if not Incendio.pronto(gm) or gm.run_mode:
		return 1.0 + 0.5 * notte
	return lerpf(1.0, lerpf(0.20, 1.5, luce(gm)), notte)


# ------------------------------------------------------------------ la campana
static func chiamato(px: Vector2) -> bool:
	return chiama_t > 0.0 and is_instance_valid(esca) and px.distance_to(esca.position) < CHIAMA


static func _suona(gm, sk: W3DSkin, e: Dictionary, px: Vector2) -> void:
	var n: Variant = null
	for q: Array in _cose:
		if is_instance_valid(q[0]) and (q[2] as Transform3D).origin.distance_to((e["t"] as Transform3D).origin) < 0.1:
			n = (q[0] as Node3D).get_child(0)
	if n == null:
		var ch: Dictionary = sk.chunks[e["k"]]
		n = _stacca(sk, e["k"], e["t"], _scelte(ch["o"], _pezzo(ch, e["t"]), e["t"], "campana"))
	_mosse.append({"tipo": "campana", "n": n, "t": 0.0, "e": e, "gm": gm, "colpi": 0})
	if not is_instance_valid(esca):
		esca = Node2D.new()
		gm.ents.add_child(esca)
	esca.position = px + Vector2(0, 14)
	chiama_t = DURA_CHIAMA
	for en in gm.enemies:
		if is_instance_valid(en) and not en.dying and not en.is_boss and not en.has_meta("ronda") and en.position.distance_to(px) < CHIAMA:
			en.awake = true
			en.set_process(true)
	if _fatti(gm).has(e["c"]):
		return
	_fatti(gm)[e["c"]] = 1
	var tombe: Array = []
	for k: Vector2i in sk.chunks:
		for pz: Dictionary in sk.chunks[k].get("pieces", []):
			if str(pz["kind"]) == "grave":
				var p := ((pz["p"] as Vector2) + sk.world_off) * 16.0
				if p.distance_to(px) < 320.0:
					tombe.append(p)
	tombe.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(px) < b.distance_to(px))
	for i in mini(3, tombe.size()):
		_mosse.append({"tipo": "sorge", "t": -2.0 - i * 1.6, "p": tombe[i], "gm": gm, "chi": "skeleton" if i != 1 else "zombie"})


# ------------------------------------------------------------------ cio' che si muove
static func _sorge(gm, px: Vector2, chi: String) -> void:
	var c: Vector2 = gm.cell_pos(gm.free_near(Vector2i((px / 16.0).floor())))
	var en: Enemy = gm.spawn_enemy(chi, c, 1.0)
	en.awake = true
	en.stun = 0.9
	en.set_process(true)
	gm.beast_note(chi)
	gm.burst(c, Color(0.13, 0.10, 0.08), 16, 46.0, 0.7)
	Tracce.botta(c / 16.0, 0.5)
	gm.snd("rottura_molle")


static func _anima(sk: W3DSkin, dt: float) -> void:
	for i in range(_mosse.size() - 1, -1, -1):
		var d: Dictionary = _mosse[i]
		if d.has("n") and not is_instance_valid(d["n"]):
			_mosse.remove_at(i)
			continue
		var prima := float(d["t"])
		var t := prima + dt
		d["t"] = t
		var gm = d["gm"]
		match str(d["tipo"]):
			"coperchio":
				var e: Dictionary = d["e"]
				var lato := float(e["lato"])
				var fin := _coperchio_giu(lato)
				var px: Vector2 = (e["p"] as Vector2) * 16.0
				if t < 1.1:      # a strappi: la pietra resiste
					var a := t / 1.1
					var s := lato * 0.72 * (a - sin(a * TAU * 3.0) / (TAU * 3.0))
					(d["n"] as Node3D).transform = Transform3D(Basis(Vector3.UP, lato * 0.06 * a), Vector3(s, 0, 0))
					if int(prima * 5.0) != int(t * 5.0):
						gm.burst(px + Vector2(randf_range(-10, 10), -8), Color(0.22, 0.21, 0.20), 2, 14.0, 0.6)
				elif t < 1.45:
					var a := pow((t - 1.1) / 0.35, 2.0)
					(d["n"] as Node3D).transform = Transform3D(Basis(Vector3.UP, lato * 0.06), Vector3(lato * 0.72, 0, 0)).interpolate_with(fin, a)
				elif prima < 1.45:
					(d["n"] as Node3D).transform = fin
					gm.snd("rottura_pietra")
					gm.shake(2.6)
					var tt: Transform3D = e["t"]
					var bp := tt * Vector3(lato * 1.25, 0, 0)
					Tracce.botta(Vector2(bp.x, bp.z) + sk.world_off, 0.55)
					gm.burst(px, Color(0.22, 0.21, 0.20), 14, 40.0, 0.7)
				elif t > 1.9:
					_mosse.remove_at(i)
					var h := absi(hash(e["c"])) % 100
					if h < 50:
						_sorge(gm, px, "skeleton" if h % 2 == 0 else "ghoul")
					if h >= 40:
						_dono(gm, px, h >= 88)
			"corpo":
				var cade := clampf(pow(t / 0.33, 2.0), 0.0, 1.0)
				var crolla := clampf(pow((t - 0.38) / 0.62, 2.2), 0.0, 1.0) if t > 0.38 else 0.0
				if t > 1.0 and t < 1.25:
					crolla = 1.0 - 0.05 * sin((t - 1.0) / 0.25 * PI)
				(d["n"] as Node3D).transform = _corpo_giu(cade, crolla)
				var e: Dictionary = d["e"]
				var tt: Transform3D = e["t"]
				var giu := tt * Vector3(0.70, 0, 1.75)
				var px := (Vector2(giu.x, giu.z) + sk.world_off) * 16.0
				if prima < 0.33 and t >= 0.33:
					gm.snd("urto_legno")
				if prima < 1.0 and t >= 1.0:
					gm.snd("urto_molle")
					gm.shake(1.2)
				if t > (3.0 if d["alza"] else 1.5):
					_mosse.remove_at(i)
					if d["alza"]:
						(d["n"] as Node3D).get_parent().queue_free()
						_sorge(gm, px, "zombie")
					else:
						_dono(gm, px, absi(hash(e["c"])) % 100 >= 92)
				elif d["alza"] and t > 2.0:      # prima di alzarsi, trema
					(d["n"] as Node3D).position += Vector3(randf_range(-1, 1), randf_range(0, 1), randf_range(-1, 1)) * 0.02
			"campana":
				var a := 0.42 * exp(-t * 0.30) * sin(t * 2.9) * minf(t * 3.0, 1.0)
				var perno := Vector3(0, 3.02, 0)
				(d["n"] as Node3D).transform = Transform3D(Basis(Vector3.RIGHT, a), perno) * Transform3D(Basis.IDENTITY, -perno)
				if int(d["colpi"]) < 4 and t > 0.35 + int(d["colpi"]) * 2.17:
					d["colpi"] = int(d["colpi"]) + 1
					gm.snd2("campana_radura", "gigowatt_rintocco")
					gm.shake(1.0)
				if t > 14.0:
					(d["n"] as Node3D).transform = Transform3D.IDENTITY
					_mosse.remove_at(i)
			"sorge":
				if t >= 0.0:
					_mosse.remove_at(i)
					_sorge(gm, d["p"], d["chi"])


## cio' che il morto teneva con se': istanti, qualche ossa, a volte un'arma; di rado una reliquia
static func _dono(gm, px: Vector2, raro: bool) -> void:
	var c: Vector2 = gm.cell_pos(gm.free_near(Vector2i((px / 16.0).floor())))
	for i in 3:
		gm.drop(c + Vector2(randf_range(-7, 7), randf_range(-3, 7)), "soul", randi_range(12, 26))
	if raro:
		gm.drop_relic(c)
	elif absi(hash(c)) % 3 == 0:
		gm.drop_loot(c, Rpg.random_weapon([55, 38, 7, 0]))
	else:
		gm.add_mat("osso", randi_range(1, 3))
