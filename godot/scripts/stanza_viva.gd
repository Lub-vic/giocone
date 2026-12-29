class_name StanzaViva
extends RefCounted
## I SOTTERRANEI CHE REAGISCONO (grafica nuova): le stesse regole del mondo aperto, dentro. Gli arredi della scena dell'area si
## rompono nei loro pezzi, bruciano o si sciolgono, e restano rotti; bare e catafalchi sfondati a volte non sono vuoti; le
## torce a muro si spengono. Orme, sangue e bruciature li disegna w3d.gdshader leggendo la mappa di Tracce.
## Ogni arredo che cede ha una mesh sua, invece di stare fusa con le altre: per romperlo basta togliere quella.
## Non vale nelle case abitate, a Castel Malora, nella cella dell'inizio, nelle Forge e nella conca (hanno regole loro):
## li' restano solo i segni per terra.

## arredo: [materiale (Destruct), resistenza, cede al primo colpo, e' ghiaccio]
const CEDE := {
	"banco_marcio": ["legno", 26.0], "confessionale": ["legno", 70.0], "leggio": ["legno", 24.0], "catafalco": ["legno", 48.0], "telaio": ["legno", 34.0],
	"madia_pane": ["legno", 34.0], "scala_legno": ["legno", 24.0], "ceppaia": ["legno", 60.0], "attrezzi_miniera": ["legno", 24.0], "banco_falegname": ["legno", 45.0],
	"banco_orologiaio": ["legno", 45.0], "banco_erbe": ["legno", 34.0], "banco_giudice": ["legno", 70.0], "carrello_miniera": ["metallo", 80.0],
	"rastrelliera_frecce": ["legno", 26.0], "culla": ["legno", 24.0], "guardaroba": ["legno", 60.0], "bare_nuove": ["legno", 48.0], "libro_debiti": ["legno", 40.0],
	"pelle_tesa": ["molle", 16.0, true], "reti_pesca": ["molle", 16.0, true], "branda": ["legno", 30.0], "paglia_marcia": ["molle", 10.0, true], "scrittoio": ["legno", 45.0],
	"paravento": ["molle", 18.0, true], "letto_ferro": ["metallo", 70.0], "poltrona_cinghie": ["legno", 45.0], "bara_signore": ["legno", 55.0], "travi_crollate": ["legno", 50.0],
	"orologio_fermo": ["legno", 40.0], "orologi_debito": ["legno", 40.0], "clessidra": ["legno", 30.0], "armadio_vetri": ["legno", 45.0], "secchio": ["legno", 14.0, true],
	"mantice": ["legno", 45.0], "stampi": ["pietra", 60.0], "scoria": ["pietra", 110.0], "ossario": ["pietra", 50.0], "teschi": ["pietra", 16.0, true],
	"acquasantiera": ["pietra", 90.0], "cippo": ["pietra", 90.0], "statua_velata": ["pietra", 110.0], "busto_bendato": ["pietra", 60.0], "colonna_rotta": ["pietra", 140.0],
	"angelo_sommerso": ["pietra", 110.0], "stalagmiti": ["pietra", 90.0], "specchio_signore": ["legno", 24.0],
	"uova_melma": ["molle", 14.0, true], "funghi_luce": ["molle", 10.0, true], "carcassa_sciolta": ["molle", 26.0],
	"cristalli_ghiaccio": ["pietra", 60.0, false, true], "congelato": ["pietra", 80.0, false, true], "lance_gelate": ["pietra", 60.0, false, true],
}
const BARE := ["catafalco", "bara_signore", "bare_nuove", "coffin"]
const FUOCHI := ["cera", "gas", "lanterna", "candelabro", "fiaccola", ""]      # le torce che si spengono (funghi, cristalli e globi no)

static var pezzi := {}         # Vector2i -> {pieces: [voce], o: W3DBuilder, n: MeshInstance3D, celle, mat, hp, leggero, gelo, prop}
static var _n := 0
static var spenta := false      # solo per le prove: com'era prima
static var _nodi := {}         # Prop.instance_id -> chiave


## lo scarto fra i punti delle mesh e le celle: nel mondo aperto world_off, dentro niente
static func off(sk: W3DSkin) -> Vector2:
	return sk.world_off if sk.world_on else Vector2.ZERO


static func blocchi(sk: W3DSkin) -> Dictionary:
	return sk.chunks if sk.world_on else pezzi


static func attiva(gm) -> bool:
	if gm == null or spenta or not gm.skin is W3DSkin or (gm.skin as W3DSkin).world_on or not CasaNuova.accesa:
		return false
	var a := str(gm.area)
	return a != "world" and a != Voce.AREA and a != CosaBoss.AREA and a != ForgeColpo.AREA and not a.begins_with("int|house") and not gm.area_look.has("malora")


# ------------------------------------------------------------------ la stanza si costruisce
static func nuova(sk: W3DSkin) -> void:
	pezzi.clear()
	_nodi.clear()
	Rottami.via()
	Incendio.via(sk)
	Gesti.via()
	Tracce.azzera()
	sk.mat.set_shader_parameter("tracce_on", 0.0)


static func _chiave(gm, p: Vector2) -> String:
	return "arr:%s:%d,%d" % [str(gm.area), roundi(p.x * 10.0), roundi(p.y * 10.0)]


static func rotto(gm, p: Vector2) -> bool:
	return (gm.persist.get("broken", {}) as Dictionary).has(_chiave(gm, p))


static func prende(gm, item: String) -> bool:
	return CEDE.has(item) and attiva(gm)


## un arredo appena costruito in un costruttore tutto suo
static func aggiungi(sk: W3DSkin, item: String, p: Vector2, yaw: float, b: W3DBuilder) -> void:
	if b.v.is_empty():
		return
	var mi := MeshInstance3D.new()
	mi.name = "Cede_" + item
	mi.mesh = b.mesh()
	mi.material_override = sk.mat
	mi.extra_cull_margin = 3.0
	sk.static_root.add_child(mi)
	var d := sk._dec_dims(item, "N" if absf(sin(yaw)) < 0.7 else "W")
	if InterniPezzi.TIPI.has(item):
		d = InterniPezzi.TIPI[item][1]
		if absf(sin(yaw)) > 0.7:
			d = Vector2i(d.y, d.x)
	var celle: Array = []
	for y in d.y:
		for x in d.x:
			celle.append(Vector2i(roundi(p.x - d.x * 0.5) + x, roundi(p.y - d.y * 0.5) + y))
	var q: Array = CEDE[item]
	_metti(item, p, b, mi, celle, q[0], q[1], q.size() > 2 and bool(q[2]), q.size() > 3)


static func _metti(item: String, p: Vector2, b: W3DBuilder, mi: MeshInstance3D, celle: Array, mat: String, hp: float, leggero: bool, gelo: bool) -> Dictionary:
	_n += 1
	var k := Vector2i(_n, 0)
	var r := 0.4
	for i in range(0, b.v.size(), 7):
		r = maxf(r, Vector2(b.v[i].x - p.x, b.v[i].z - p.y).length())
	pezzi[k] = {"pieces": [{"kind": item, "p": p, "v0": 0, "v1": b.v.size(), "r": minf(r * 0.8, 1.8)}], "o": b, "n": mi, "celle": celle, "mat": mat, "hp": hp, "tot": hp, "leggero": leggero, "gelo": gelo, "k": k}
	return pezzi[k]


## barili, casse e bare del gioco: la loro forma, nelle coordinate della stanza
static func _forma(sk: W3DSkin, p: Prop) -> W3DBuilder:
	var nodo := (sk.dyn.get(p.get_instance_id(), {}) as Dictionary).get("node") as Node3D
	if nodo == null or not is_instance_valid(nodo) or not nodo.is_inside_tree():
		return null
	var b := W3DBuilder.new()
	for mi: MeshInstance3D in nodo.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if a[Mesh.ARRAY_COLOR] == null or a[Mesh.ARRAY_INDEX] != null and not (a[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
				continue
			b.v.append_array(mi.global_transform * v)
			b.c.append_array(a[Mesh.ARRAY_COLOR])
			var m := PackedFloat32Array()
			if a[Mesh.ARRAY_CUSTOM0] is PackedFloat32Array:
				m = a[Mesh.ARRAY_CUSTOM0]
			m.resize(v.size() * 4)
			b.mt.append_array(m)
			b.tagged = true
	return b if b.v.size() > 9 else null


static func _props(sk: W3DSkin, px: Vector2, raggio: float) -> void:
	for p: Prop in sk.gm.props:
		if not is_instance_valid(p) or not p.breakable or _nodi.has(p.get_instance_id()) or p.position.distance_to(px) > raggio + 20.0:
			continue
		var b := _forma(sk, p)
		if b == null:
			continue
		var d := _metti(p.kind, p.position / 16.0 - Vector2(0, 0.3), b, null, [], "molle", 16.0, true, false)
		d["prop"] = p
		_nodi[p.get_instance_id()] = d["k"]


## come W3DSkin.pezzi_vicini, per il fuoco: cio' che puo' bruciare qui attorno
static func vicini(sk: W3DSkin, px: Vector2, raggio: float) -> Array:
	var out: Array = []
	if not attiva(sk.gm):
		return out
	_props(sk, px, raggio)
	for k: Vector2i in pezzi:
		var d: Dictionary = pezzi[k]
		var q: Dictionary = d["pieces"][0]
		if d["mat"] in ["legno", "molle"] and (q["p"] as Vector2).distance_to(px / 16.0) < raggio / 16.0 + float(q["r"]) and not (d.has("prop") and not is_instance_valid(d["prop"])):
			out.append({"chunk": k, "kind": q["kind"], "p": q["p"], "px": (q["p"] as Vector2) * 16.0, "mat": d["mat"], "hp": d["hp"]})
	return out


# ------------------------------------------------------------------ i colpi
## un colpo dell'arma contro l'arredo piu' vicino davanti (main.world_strike), o una magia tutt'attorno (arc largo)
static func colpo(sk: W3DSkin, pos: Vector2, face: Vector2, reach: float, arc: float, mult: float, fam: String, rolling: bool) -> bool:
	var gm = sk.gm
	if not attiva(gm):
		return false
	var qui := pos / 16.0
	var me := INF
	var scelto := Vector2i.ZERO
	for k: Vector2i in pezzi:
		var d: Dictionary = pezzi[k]
		if d.has("prop") or rolling and not d["leggero"]:
			continue
		var q: Dictionary = d["pieces"][0]
		var v: Vector2 = (q["p"] as Vector2) - qui
		var l := maxf(v.length() - float(q["r"]), 0.0)
		if l > reach / 16.0 + 0.45 or l >= me or v.length() > 0.3 and absf(angle_difference(face.angle(), v.angle())) > arc + 0.6:
			continue
		me = l
		scelto = k
	if me == INF:
		return false
	var d: Dictionary = pezzi[scelto]
	var quanto: float = 10.0 * mult * Destruct.eff(fam, d["mat"]) * (1.0 + 0.04 * gm.player.a("for"))
	if d["leggero"]:
		quanto = maxf(quanto, 16.0)
	d["hp"] = 0.0 if rolling else float(d["hp"]) - maxf(quanto, W3DSkin.DANNO_MIN)
	var px: Vector2 = (d["pieces"][0]["p"] as Vector2) * 16.0
	gm.burst(px, _polvere(d), 6, 38.0, 0.35)
	gm.snd2("urto_" + str(d["mat"]), "hit")
	gm.shake(1.2)
	if float(d["hp"]) <= 0.0:
		cede(sk, scelto)
	else:
		gm.popup(px + Vector2(0, -14), "%d%%" % int(ceil(100.0 * float(d["hp"]) / float(d["tot"]))), Color(1.0, 0.9, 0.7))
	return true


static func _polvere(d: Dictionary) -> Color:
	return Color(0.42, 0.55, 0.66) if d["gelo"] else (Destruct.COL[d["mat"]] as Color).darkened(0.45)


## cede: a pezzi, col passaggio libero dov'era. arso = l'ha consumato il fuoco
static func cede(sk: W3DSkin, k: Vector2i, arso := false) -> void:
	if not pezzi.has(k):
		return
	var gm = sk.gm
	var d: Dictionary = pezzi[k]
	if d.has("prop"):
		if is_instance_valid(d["prop"]):
			gm.break_prop(d["prop"])
		pezzi.erase(k)
		return
	pezzi.erase(k)
	var q: Dictionary = d["pieces"][0]
	var p: Vector2 = q["p"]
	gm.persist["broken"][_chiave(gm, p)] = true
	Rottami.da_forma(sk, d["o"], p)
	if is_instance_valid(d["n"]):
		(d["n"] as Node3D).queue_free()
	for c: Vector2i in d["celle"]:
		gm.block.erase(c)
		sk.decor_cells.erase(c)
	for i in range(sk.decor_lights.size() - 1, -1, -1):      # se faceva luce, si spegne con lui
		var l: Vector3 = sk.decor_lights[i]
		if Vector2(l.x, l.z).distance_to(p) < 0.6:
			sk.decor_lights.remove_at(i)
	gm.burst(p * 16.0, _polvere(d), 9, 44.0, 0.55)
	gm.snd2("rottura_" + str(d["mat"]), "kill")
	gm.shake(2.2)
	Tracce.botta(p, 0.6)
	if str(q["kind"]) in ["uova_melma", "carcassa_sciolta"]:
		Tracce.sangue(p * 16.0, Vector2.RIGHT, "", true)
	if arso:
		return
	Vita.ratti(gm, p * 16.0, "crate" if d["mat"] == "legno" else "")
	if str(q["kind"]) in BARE:
		bara(gm, p * 16.0)
	elif randf() < 0.30:
		gm.add_mat("minerale" if d["mat"] in ["pietra", "metallo"] else "legna", 1)


## cosa c'era dentro una bara sfondata: di solito niente
static func bara(gm, px: Vector2) -> void:
	if not attiva(gm):
		return
	var h := absi(hash(_chiave(gm, px / 16.0))) % 100
	if h < 22:
		Gesti._sorge(gm, px, "skeleton" if h < 15 else "ghoul")
	elif h < 45:
		Gesti._dono(gm, px, false)


## main.break_prop: barili, casse e bare volano a pezzi anche loro
static func prop_rotto(gm, p: Prop) -> bool:
	if not gm.skin is W3DSkin or not Materia.accesa or not attiva(gm):
		return false
	var sk := gm.skin as W3DSkin
	var b := _forma(sk, p)
	if _nodi.has(p.get_instance_id()):
		pezzi.erase(_nodi[p.get_instance_id()])
		_nodi.erase(p.get_instance_id())
	if b == null:
		return false
	Rottami.da_forma(sk, b, p.position / 16.0)
	Vita.ratti(gm, p.position, p.kind)
	if p.kind == "coffin":
		bara(gm, p.position)
	return true


## il fuoco sul ghiaccio: lo scioglie finche' cede
static func scalda(sk: W3DSkin, px: Vector2, raggio: float, forza: float) -> void:
	if not attiva(sk.gm):
		return
	for k: Vector2i in pezzi.keys():
		var d: Dictionary = pezzi[k]
		var p: Vector2 = d["pieces"][0]["p"]
		if d["gelo"] and p.distance_to(px / 16.0) < raggio / 16.0 + 0.8:
			d["hp"] = float(d["hp"]) - 42.0 * forza
			sk.gm.burst(p * 16.0 + Vector2(0, -8), Color(0.50, 0.54, 0.58), 8, 18.0, 1.1)
			if float(d["hp"]) <= 0.0:
				cede(sk, k)


# ------------------------------------------------------------------ le torce a muro
static func _torce(gm) -> Array:
	var out: Array = []
	if not attiva(gm) or not str(gm.area_look.get("torcia", "")) in FUOCHI:
		return out
	for f: Array in gm.flick:
		if is_instance_valid(f[0]) and (f[0] as CanvasItem).visible and (f[0] as Node).get_parent().has_meta("torcia"):
			var c: Vector2i = (f[0] as Node).get_parent().get_meta("torcia")
			out.append(Vector2(c.x + 0.5, c.y + 1.30))
	return out


## per Gesti: la torcia a portata di mano
static func cerca(gm) -> Dictionary:
	var qui: Vector2 = gm.player.position / 16.0
	var me := 1.35
	var out := {}
	for p: Vector2 in _torce(gm):
		var d := p.distance_to(qui)
		if d < me:
			me = d
			out = {"tipo": "torcia", "p": p, "c": Gesti._chiave(p)}
	return {} if out.is_empty() or Vita._combatte(gm) else out


static func spegni(gm, px: Vector2, raggio: float) -> void:      # acqua e gelo
	for p: Vector2 in _torce(gm):
		if p.distance_to(px / 16.0) < raggio / 16.0 + 0.8 and not Gesti.spente.has(Gesti._chiave(p)):
			Gesti._spegni(gm, Gesti._chiave(p), p, "torcia")


## quanto da lontano se ne accorgono: come sempre finche' non spegne niente lui
static func vista(gm) -> float:
	var base: float = 1.0 + 0.5 * (1.0 - gm.day_light())
	if Gesti.spente.is_empty() or not attiva(gm):
		return base
	var l := 0.0
	for o: OmniLight3D in (gm.skin as W3DSkin).pool:
		if o.visible:
			l = maxf(l, minf(o.light_energy / 0.9, 1.0) * smoothstep(9.0, 3.0, Vector2(o.position.x, o.position.z).distance_to(gm.player.position / 16.0)))
	return base * lerpf(0.30, 1.0, l)


# ------------------------------------------------------------------ ogni fotogramma (Materia._giro_casa)
static func giro(sk: W3DSkin, dt: float) -> void:
	Tracce.giro(sk, dt)
	sk.mat.set_shader_parameter("tracce_on", 1.0)
	if sk.mat.get_shader_parameter("tracce") != Tracce.tex:
		sk.mat.set_shader_parameter("tracce", Tracce.tex)
	Rottami.giro(sk, dt)
	if attiva(sk.gm):
		Incendio.giro(sk, dt)
		Gesti.giro(sk, dt)
		Vita._finestre(sk, dt)
