extends Node
## L'ESATTORE, il custode delle Forge profonde: un ometto che tiene il conto e segue Kilgore per tutti i piani (ForgeColpo.incontro).
## Abbatterlo non basta: cade in ginocchio, scrive, e si rialza con un pezzo pignorato addosso. Ogni pezzo e' anche un attacco:
##   2 la porta      para tutto; lo si colpisce solo quando ha appena attaccato (o se gli si da' un anno: la porta marcisce)
##   3 la campana    onde per terra, da passare schivando
##   4 due braccia   scagliano lapidi dove Kilgore sta andando: si vede l'ombra prima
##   5 ruote, stufa  la carica in linea retta: contro un muro resta stordito
## Alla quarta taglia il conto e' intero e si puo' pagare, mentre scrive: si firma restandogli accanto, e il pezzo si stacca.
## Un anno in mano paga pulito. La vita costa ogni volta di piu' e lo rende piu' svelto. Rimasto senza pezzi scappa a
## riprenderseli: e' l'unico momento in cui lo si finisce davvero.

const SCALE := [0.62, 0.62, 1.0, 1.35, 1.75, 2.2]
const PASSO := [60.0, 66.0, 62.0, 60.0, 58.0, 60.0]      # px al secondo
const COLPI := [3.0, 4.0, 6.0, 8.0, 10.0, 12.0]          # quanti colpi di Kilgore regge
const PIENO := 12.0                # segni sul conto che bastano a farlo crescere
const INTERO := 4                  # la taglia da cui si puo' pagare
const SCRIVE := 3.2                # secondi in ginocchio
const FIRMA := 0.75                # secondi fermi accanto a lui per pagare
const PREZZO := 0.15               # vita massima chiesta la prima volta che si paga senza anni
const RINCARO := 0.07              # e quanto sale ogni volta
const NUDO := 13.0                 # secondi prima che, rimasto senza pezzi, se ne riprenda uno
const PEZZI := {2: ["Pezzo_porta"], 3: ["Pezzo_campana"], 4: ["Pezzo_braccio_sx", "Pezzo_braccio_dx"], 5: ["Pezzo_ruota_sx", "Pezzo_ruota_dx", "Pezzo_stufa", "Pezzo_tetto"]}
const CARTA := Color(0.74, 0.66, 0.5)
const CERA := Color(0.45, 0.13, 0.13)

var main
var era_ovunque := false
var chiuso := false
var f                              # ForgeColpo
var e: Enemy
var taglia := 1
var conto := 0.0
var stato := "insegue"             # insegue, batte, campana, lancia, carica, stordito, crolla, pagato, via
var t := 0.0
var cd := 1.0
var via: PackedVector2Array = []
var via_t := 0.0
var griglia: AStarGrid2D
var piano := 0
var scala := Vector2.ZERO
var arriva := -1.0
var colpito := false
var verso := Vector2.DOWN
var era_stretto := false
var passo_t := 0.0
var vita0 := 0.0
var pagati := 0
var lume: OmniLight3D
var picco := 1                     # la taglia piu' grande che ha avuto
var sangue := 0                    # quante volte lo si e' pagato con la vita
var porta_giu := 0.0               # secondi in cui la porta non para
var speciale := 3.0                # fra quanto puo' usare un pezzo
var firma := 0.0
var firma_hp := 0.0
var nudo_t := 0.0
var fuga := Vector2.INF
var fatto := 0                     # quanti tempi della mossa in corso sono gia' scattati
var cambio := {}                   # pezzi da far volare addosso appena la figura nuova e' in scena
var in_volo: Array = []            # {nodo, nome, t, da, rot, ritardo}
var relitti := {}                  # taglia -> i pezzi staccati, per terra
var anelli: Array = []             # {c, r, preso, nodo}
var sassi: Array = []              # {p, t, ombra, nodo}


static func comincia(forge, dove := Vector2.INF):
	var x = load("res://scripts/esattore.gd").new()
	x.era_ovunque = Tempo.ovunque
	Tempo.ovunque = true      # lo scontro e' fatto anche per gli anni: il potere e' acceso finche' dura, poi torna com'era
	x.f = forge
	x.main = forge.main
	forge._ronde_giu()
	for en: Enemy in x.main.enemies.duplicate():
		x.main.enemies.erase(en)
		en.queue_free()
	forge.esattore = x
	forge.add_child(x)
	x._entra(dove)
	return x


func _entra(dove: Vector2) -> void:
	main.set_meta("esattore", self)
	piano = f.piano
	vita0 = main.player.max_hp
	_sgombra()
	_mappa()
	var c := Vector2i((main.player.position / 16.0).floor())
	if dove == Vector2.INF:
		dove = main.cell_pos(main.free_near(c + Vector2i(5, 1)))
	e = main.spawn_enemy("zombie", dove, 1.0, false, Color.WHITE)
	e.set_meta("esattore", self)
	e.set_meta("caccia", true)
	e.trait_ = ""
	e.radius = 5.0
	e.awake = true
	_veste(1)
	e.scl = SCALE[1]


func _exit_tree() -> void:
	chiudi()


## toglie di mezzo tutto quello che ha messo nel gioco (vinto, ricominciato o lasciato a meta')
func chiudi() -> void:
	if chiuso:
		return
	chiuso = true
	set_process(false)
	Tempo.ovunque = era_ovunque
	if is_instance_valid(e):
		main.enemies.erase(e)
		e.queue_free()
	if is_instance_valid(lume):
		lume.queue_free()
	if main != null and main.has_meta("esattore"):
		main.remove_meta("esattore")
		for q: Dictionary in in_volo + anelli + sassi:
			for k: String in ["nodo", "ombra"]:
				if q.has(k) and is_instance_valid(q[k]):
					q[k].queue_free()
		for n: int in relitti:
			for x: Dictionary in relitti[n]:
				if is_instance_valid(x["nodo"]):
					x["nodo"].queue_free()
		if main.skin is W3DSkin:
			main.skin.colosso_fuoco = Vector2.INF
			main.skin.colosso_tilt = 2
		main.player.max_hp = maxf(main.player.max_hp, vita0)


## via la lava e i pali del rampino dal suo piano: qui serve spazio per schivare, non un fossato a meta' stanza.
## Solo per lo scontro: ForgeColpo.genera rilegge tutto dalla scena la volta dopo
func _sgombra() -> void:
	var d := ForgeColpo.carica()
	if not (d["lava"] as Dictionary).keys().any(func(c): return ForgeColpo.piano_di(c) == piano):
		return      # gia' tolta: lo scontro e' ricominciato
	for c: Vector2i in (d["lava"] as Dictionary).keys():
		if ForgeColpo.piano_di(c) == piano:
			d["lava"].erase(c)
	d["punti"] = (d["punti"] as Array).filter(func(p): return p["k"] != "gancio" or ForgeColpo.piano_di(p["cella"]) != piano)
	if main.skin is W3DSkin:
		main.skin._rebuild_static()


func _mappa() -> void:
	griglia = AStarGrid2D.new()
	griglia.region = Rect2i(0, 0, 84, 64)
	griglia.cell_size = Vector2(16, 16)
	griglia.offset = Vector2(8, 8)
	griglia.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	griglia.update()
	var lava: Dictionary = ForgeColpo.carica()["lava"]
	for y in 64:
		for x in 84:
			var c := Vector2i(x, y)
			if main.solid(c) and not lava.has(c):
				griglia.set_point_solid(c)
			elif lava.has(c):
				griglia.set_point_weight_scale(c, 2.0)


# ------------------------------------------------------------------ il conto
func segna(q: float) -> void:
	if stato in ["via", "pagato"] or _nudo():
		return
	conto += q
	if conto >= PIENO and stato != "crolla":
		_cresce()


## gli anni: uno in mano mentre scrive paga (al posto della firma); addosso alla porta la fa marcire; toglierglieli costa caro
func anni(v: int) -> void:
	if v > 0 and stato == "crolla" and picco >= INTERO:
		_incassa()
	elif v > 0 and taglia >= 2:
		porta_giu = 7.0
		main.popup(e.position + Vector2(0, -30), "LA PORTA MARCISCE", CARTA)
		main.snd("rottura_pietra")
	elif v < 0:
		segna(5.0)
		main.popup(e.position + Vector2(0, -30), "SEGNATO", CERA)


func _nudo() -> bool:
	return taglia == 1 and picco >= INTERO


## quando lo si puo' colpire: con la porta alzata mai, subito dopo un suo attacco si'
func scoperto() -> bool:
	match stato:
		"batte":
			return taglia < 2 or t >= _giu()
		"campana":
			return t > 1.3
		"lancia":
			return t > 0.75
		"carica":
			return false
		"stordito":
			return true
	return taglia < 2 or porta_giu > 0.0


func filtra(d: float) -> float:
	if stato in ["crolla", "pagato", "via"]:
		return 0.0
	if scoperto():
		return d
	main.snd("hit")
	main.burst(e.position, Color(0.33, 0.25, 0.18), 7, 55.0, 0.4)
	main.popup(e.position + Vector2(0, -20 - 10 * taglia), "LA PORTA", CARTA)
	segna(0.5)
	return 0.0


func colpo_preso() -> void:
	segna(0.2)
	main.burst(e.position, CARTA, 3, 40.0, 0.5)


func abbattuto() -> void:
	if stato in ["crolla", "pagato", "via"]:
		e.hp = e.max_hp
		return
	t = 0.0
	e.hp = 1.0
	e.tel = 0.0
	main.shake(1.0 + taglia)
	main.snd("kill")
	main.burst(e.position, CARTA, 14 + 8 * taglia, 60.0, 0.8)
	_mossa("attacco_crolla")
	if _nudo():      # non ha piu' niente di nostro addosso: questo e' lui, e si puo' chiudere
		stato = "via"
		main.popup(e.position + Vector2(0, -36), "SALDATO", CARTA)
		return
	stato = "crolla"
	firma = 0.0
	fatto = 0


func _veste(n: int) -> void:
	taglia = n
	picco = maxi(picco, n)
	e.set_meta("figura", "esattore_%d" % maxi(n, 1))
	e.max_hp = main.player.dmg() * COLPI[n]
	e.hp = e.max_hp
	e.dmg = 9.0 + 4.0 * n
	if main.skin is W3DSkin:
		main.skin._drop_dyn(e.get_instance_id())


func _figura() -> Node3D:
	var d = main.skin.dyn.get(e.get_instance_id()) if main.skin is W3DSkin else null
	return d["node"] if d != null and is_instance_valid(d["node"]) else null


func _cresce() -> void:
	conto = 0.0
	firma = 0.0
	if taglia < 5:
		_veste(taglia + 1)
		cambio = {"n": taglia, "t": 0.0}
	else:
		e.hp = e.max_hp
	stato = "insegue"
	cd = 1.1
	speciale = 1.6
	main.popup(e.position + Vector2(0, -26 - 10 * taglia), ["", "", "PIGNORATA: LA PORTA", "PIGNORATA: LA CAMPANA", "PIGNORATE: DUE LAPIDI", "PIGNORATA: LA CASA"][taglia], CERA)
	main.shake(1.5 * taglia)
	main.snd("corda_cigola")


func prezzo() -> float:
	return PREZZO + RINCARO * sangue


func testo() -> String:
	if stato != "crolla" or picco < INTERO or t < 0.4 or firma > 0.0 or not _vicino():
		return ""
	return "PAGA UN ANNO" if _anni() > 0 else "PAGA CON LA VITA"


func _vicino() -> bool:
	return main.player.position.distance_to(e.position) < 24.0 + 18.0 * e.scl


func _anni() -> int:
	return Tempo.istanza.mano if Tempo.viva() else 0


## comincia a firmare: bisogna restargli accanto senza prendere colpi
func paga() -> void:
	firma = 0.001
	firma_hp = main.player.hp
	main.snd("page")


func _firma(dt: float) -> void:
	if main.player.hp < firma_hp or not _vicino():
		firma = 0.0
		main.popup(main.player.position + Vector2(0, -24), "NON FIRMATO", CERA)
		return
	firma += dt
	main.burst(main.player.position.lerp(e.position, firma / FIRMA), Color(0.85, 0.65, 0.25), 1, 14.0, 0.4)
	if firma < FIRMA:
		return
	if _anni() > 0:
		Tempo.istanza.mano -= 1
	else:
		var pl: Player = main.player
		pl.max_hp = maxf(10.0, pl.max_hp - vita0 * prezzo())
		pl.hp = minf(pl.hp, pl.max_hp)
		sangue += 1
		main.popup(pl.position + Vector2(0, -30), "GLI PIACE", CERA)
	_incassa()


func _incassa() -> void:
	pagati += 1
	conto = 0.0
	firma = 0.0
	stato = "pagato"
	t = 0.0
	_stacca(taglia)
	_veste(taglia - 1)
	main.popup(e.position + Vector2(0, -26 - 10 * taglia), "PAGATO", CARTA)
	main.snd("coin")
	main.shake(3.0)
	if _nudo():
		nudo_t = NUDO
		fuga = Vector2.INF


# ------------------------------------------------------------------ i pezzi vanno e vengono
func _nodi(n: int) -> Array:
	var fig := _figura()
	var out: Array = []
	if fig != null:
		for nome: String in PEZZI.get(n, []):
			var x := fig.find_child(nome, true, false) as Node3D
			if x != null:
				out.append(x)
	return out


func _copia(x: Node3D) -> Node3D:
	var c := x.duplicate() as Node3D
	f.vista.add_child(c)
	c.global_transform = x.global_transform
	c.visible = true
	return c


## quando cresce i pezzi gli arrivano addosso da terra: quelli che gli si erano staccati, o altri da fuori
func _attacca() -> void:
	var n: int = cambio["n"]
	var nodi := _nodi(n)
	if nodi.is_empty():
		return
	cambio = {}
	var vecchi: Array = relitti.get(n, [])
	relitti.erase(n)
	for i in nodi.size():
		var x: Node3D = nodi[i]
		var c := _copia(x)
		var a := TAU * (i + randf()) / nodi.size()
		var da := x.global_position + Vector3(cos(a) * 4.5, 0, sin(a) * 4.5)
		da.y = 0.3
		if i < vecchi.size() and is_instance_valid(vecchi[i]["nodo"]):
			da = vecchi[i]["nodo"].global_position
			vecchi[i]["nodo"].queue_free()
		c.global_position = da
		x.visible = false
		main.burst(Vector2(da.x, da.z) * 16.0, Color(0.3, 0.24, 0.2), 10, 50.0, 0.6)
		in_volo.append({"nodo": c, "nome": x.name, "t": -0.16 * i, "da": da, "rot": Vector3(randf() * 4.0, randf() * 4.0, 0)})


func _vola(dt: float) -> void:
	for q: Dictionary in in_volo.duplicate():
		var fig := _figura()
		var x := fig.find_child(q["nome"], true, false) as Node3D if fig != null else null
		if x == null:      # la figura e' cambiata di nuovo
			q["nodo"].queue_free()
			in_volo.erase(q)
			continue
		x.visible = false
		q["t"] += dt / 0.6
		var u := clampf(q["t"], 0.0, 1.0)
		u = u * u
		var a: Transform3D = x.global_transform
		var b := a.basis * Basis.from_euler((q["rot"] as Vector3) * (1.0 - u))
		q["nodo"].global_transform = Transform3D(b, (q["da"] as Vector3).lerp(a.origin, u) + Vector3(0, sin(u * PI) * 1.3, 0))
		if u >= 1.0:
			x.visible = true
			q["nodo"].queue_free()
			in_volo.erase(q)
			main.snd("rottura_pietra")
			main.shake(1.0 + taglia)
			main.burst(Vector2(a.origin.x, a.origin.z) * 16.0, CERA, 12, 70.0, 0.5)


## quando si paga, il pezzo si stacca e cade per terra; resta li', pronto a essere ripreso
func _stacca(n: int) -> void:
	var resti: Array = []
	for x: Node3D in _nodi(n):
		var c := _copia(x)
		var via_da := Vector3(c.global_position.x - e.position.x / 16.0, 0, c.global_position.z - e.position.y / 16.0)
		if via_da.length() < 0.1:
			via_da = Vector3(randf() - 0.5, 0, randf() - 0.5)
		var qui := c.global_position + via_da.normalized() * randf_range(1.2, 1.9)
		var cella := Vector2(qui.x, qui.z) * 16.0
		if main.solid(Vector2i((cella / 16.0).floor())):
			cella = main.cell_pos(main.free_near(Vector2i((cella / 16.0).floor())))
		var tw := c.create_tween()
		tw.set_parallel()
		tw.tween_property(c, "global_position:x", cella.x / 16.0, 0.6)
		tw.tween_property(c, "global_position:z", cella.y / 16.0, 0.6)
		tw.tween_property(c, "global_position:y", 0.3 * e.scl, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "rotation", c.rotation + Vector3(1.4, randf_range(-1.5, 1.5), 0.3), 0.6)
		resti.append({"nodo": c})
		main.burst(Vector2(c.global_position.x, c.global_position.z) * 16.0, CARTA, 14, 70.0, 0.7)
	relitti[n] = resti
	main.snd("rottura_pietra")


# ------------------------------------------------------------------ gli attacchi dei pezzi
func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	m.disable_fog = true
	return m


func _forma(mesh: Mesh, c: Color, p: Vector2, y: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(c)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.vista.add_child(mi)
	mi.position = Vector3(p.x / 16.0, y, p.y / 16.0)
	return mi


## un rintocco: il pavimento si increspa (shaders/rintocco.gdshader), le pietre saltano quando passa il fronte
func _rintocco(forza := 1.0) -> void:
	var fine := (60.0 + 24.0 * taglia * forza)
	var lato := fine / 16.0 + 1.5
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * lato * 2.0
	var piano_n := MeshInstance3D.new()
	piano_n.mesh = pm
	piano_n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/rintocco.gdshader")
	m.set_shader_parameter("lato", lato)
	m.set_shader_parameter("seme", randf() * 50.0)
	piano_n.material_override = m
	f.vista.add_child(piano_n)
	piano_n.position = Vector3(e.position.x / 16.0, 0.1, e.position.y / 16.0)
	# le pietre smosse: un solo disegno per tutte
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var b: W3DBuilder = f._bld()
	b.rock(Vector3.ZERO, Vector3(0.24, 0.13, 0.19), ForgeColpo.MATTONE, 0.1, 0.3, 1.7)
	var mi: MeshInstance3D = f._mesh(b, main.skin)
	mm.mesh = mi.mesh
	mm.instance_count = int(17.0 * lato)
	var mn := MultiMeshInstance3D.new()
	mn.multimesh = mm
	mn.material_override = mi.material_override
	mi.queue_free()
	piano_n.add_child(mn)
	var pietre: Array = []
	for i in mm.instance_count:
		var a := randf() * TAU
		var r := sqrt(randf()) * fine / 16.0
		var cella: Vector2 = e.position + Vector2.from_angle(a) * r * 16.0
		if main.solid(Vector2i((cella / 16.0).floor())):
			r = -1.0
		pietre.append({"a": a, "r": r, "su": randf_range(0.35, 1.05), "giro": randf_range(3.0, 9.0), "k": randf_range(0.5, 1.25)})
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3.ZERO))
	anelli.append({"c": e.position, "r": 6.0, "max": fine, "preso": false, "nodo": piano_n, "mat": m, "mm": mm, "pietre": pietre})
	main.shake(3.5)
	main.snd2("gigowatt_rintocco", "slam")


func _anelli(dt: float) -> void:
	for q: Dictionary in anelli.duplicate():
		q["r"] += 92.0 * dt
		var k: float = q["r"] / 16.0
		var resta := clampf((q["max"] - q["r"]) / 45.0, 0.0, 1.0)
		var m: ShaderMaterial = q["mat"]
		m.set_shader_parameter("raggio", k)
		m.set_shader_parameter("forza", resta)
		for i in (q["pietre"] as Array).size():      # ogni pietra salta quando il fronte le passa sotto, e ricade un po' piu' in la'
			var s: Dictionary = q["pietre"][i]
			var u: float = (k - float(s["r"])) / 2.6
			if s["r"] < 0.6 or u < 0.0 or u > 1.0:
				if u > 1.0 and not s.has("giu"):
					s["giu"] = true
					(q["mm"] as MultiMesh).set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3.ZERO))
				continue
			var r: float = float(s["r"]) + u * 0.5
			var gr := Basis(Vector3(sin(s["a"]), 0, -cos(s["a"])), -u * float(s["giro"])).scaled(Vector3.ONE * float(s["k"]) * minf(1.0, (1.0 - u) * 4.0))
			(q["mm"] as MultiMesh).set_instance_transform(i, Transform3D(gr, Vector3(cos(s["a"]) * r, 4.0 * u * (1.0 - u) * float(s["su"]) * (0.4 + 0.6 * resta), sin(s["a"]) * r)))
		var pl: Player = main.player
		if not q["preso"] and absf(pl.position.distance_to(q["c"]) - q["r"]) < 6.0 and f.volo <= 0.0:
			q["preso"] = true
			pl.hurt(e.dmg * 0.8, (pl.position - (q["c"] as Vector2)).normalized(), 0.0)
		if q["r"] >= q["max"]:
			q["nodo"].queue_free()
			anelli.erase(q)


func _scaglia() -> void:
	var pl: Player = main.player
	var fig := _figura()
	var v: Vector2 = (pl.position - prima) / maxf(get_process_delta_time(), 0.004)
	var mire := [pl.position + v.limit_length(90.0) * 0.75, pl.position + Vector2.from_angle(randf() * TAU) * 20.0]
	if taglia >= 5:
		mire.append(pl.position + v.limit_length(90.0) * 1.3)
	for i in mire.size():
		var ci := CylinderMesh.new()
		ci.top_radius = 1.0
		ci.bottom_radius = 1.0
		ci.height = 0.02
		var x := fig.find_child("Lapide_" + ("sx" if i % 2 == 0 else "dx"), true, false) as Node3D if fig != null else null
		var q := {"p": mire[i], "t": -0.18 * i, "ombra": _forma(ci, Color(0.0, 0.0, 0.0, 0.55), mire[i], 0.07), "da": Vector3(e.position.x / 16.0, 2.0, e.position.y / 16.0)}
		if x != null:
			q["nodo"] = _copia(x)
			q["da"] = x.global_position
			x.visible = false
		sassi.append(q)
	main.snd("swing")


func _sassi(dt: float) -> void:
	for q: Dictionary in sassi.duplicate():
		q["t"] += dt
		var u := clampf(q["t"] / 0.95, 0.0, 1.0)
		(q["ombra"] as Node3D).scale = Vector3.ONE * lerpf(0.25, 1.05, u)
		if q.has("nodo"):
			var giu := Vector3(q["p"].x / 16.0, 0.3, q["p"].y / 16.0)
			q["nodo"].global_position = (q["da"] as Vector3).lerp(giu, u) + Vector3(0, sin(u * PI) * 3.2, 0)
			q["nodo"].rotate_x(dt * 5.0)
		if u >= 1.0:
			main.burst(q["p"], Color(0.42, 0.42, 0.42), 16, 75.0, 0.6)
			main.shake(2.5)
			main.snd("rottura_pietra")
			_schegge(q["p"], 6, [Color(0.4, 0.4, 0.4), Color(0.28, 0.28, 0.3), Color(0.2, 0.2, 0.22)])
			if main.player.position.distance_to(q["p"]) < 17.0 and f.volo <= 0.0:
				main.player.hurt(e.dmg, (main.player.position - (q["p"] as Vector2)).normalized(), 0.0)
			for k: String in ["nodo", "ombra"]:
				if q.has(k):
					q[k].queue_free()
			sassi.erase(q)


## una mossa dei pezzi: quali ha, e quale ha senso da li'
func _scegli(d: float) -> bool:
	var si: Array = []
	if taglia >= 3 and d < 60.0 + 16.0 * taglia:
		si.append("campana")
	if taglia >= 4 and d > 34.0 and d < 230.0:
		si.append("lancia")
	if taglia >= 5 and d > 60.0 and d < 210.0:
		si.append("carica")
	if si.is_empty() or f.volo > 0.0:
		return false
	stato = si.pick_random()
	speciale = randf_range(3.2, 4.6) / (1.0 + 0.15 * sangue)
	t = 0.0
	fatto = 0
	verso = (main.player.position - e.position).normalized()
	_mossa("attacco_" + stato)
	return true


func _mosse_pezzi(dt: float) -> void:
	match stato:
		"campana":
			if fatto == 0 and t >= 0.75:
				fatto = 1
				_rintocco()
			elif fatto == 1 and taglia >= 5 and t >= 1.25:
				fatto = 2
				_rintocco()
			if t > 2.3:
				_finita()
		"lancia":
			if fatto == 0 and t >= 0.7:
				fatto = 1
				_scaglia()
			if t > 2.0:
				var fig := _figura()
				if fig != null:
					for l: String in ["Lapide_sx", "Lapide_dx"]:
						var x := fig.find_child(l, true, false) as Node3D
						if x != null:
							x.visible = true
				_finita()
		"carica":
			if t < 0.75:
				if t < 0.5:
					verso = verso.slerp((main.player.position - e.position).normalized(), minf(1.0, dt * 6.0)).normalized()
				if Engine.get_process_frames() % 3 == 0:
					main.burst(e.position - verso * 14.0, Color(0.9, 0.4, 0.12), 2, 40.0, 0.4)
				return
			if fatto == 0:
				fatto = 1
				main.snd("roar")
			var era := e.position
			main.move_body(e, verso * 215.0 * dt, 9.0)
			_passi(dt)
			if fatto == 1 and main.player.position.distance_to(e.position) < 9.0 + 7.0 * e.scl:
				fatto = 2
				main.player.hurt(e.dmg * 1.25, verso, 0.0)
			if era.distance_to(e.position) < 215.0 * dt * 0.35:
				_sfonda()
				_stordisci(2.4)
			elif t > 1.9:
				_stordisci(1.1)
		"stordito":
			if t > stordito_t:
				_finita()


var stordito_t := 1.0
var prima := Vector2.ZERO


func _stordisci(quanto: float) -> void:
	stato = "stordito"
	stordito_t = quanto
	t = 0.0


func _finita() -> void:
	stato = "insegue"
	cd = maxf(cd, 0.5)


## rimasto senza pezzi: scappa, e se gli si lascia il tempo va a riprendersi la porta
func _scappa(dt: float) -> void:
	nudo_t -= dt
	var pl: Player = main.player
	if nudo_t <= 0.0:
		_cresce()
		return
	if fuga == Vector2.INF or e.position.distance_to(fuga) < 20.0:
		var meglio := -INF
		for i in 10:
			var c := _cella(e.position + Vector2.from_angle(TAU * i / 10.0 + randf()) * randf_range(60.0, 110.0))
			if (ForgeColpo.carica()["lava"] as Dictionary).has(c):
				continue
			var q: Vector2 = main.cell_pos(c)
			var v := q.distance_to(pl.position) - 0.4 * q.distance_to(e.position)
			if v > meglio:
				meglio = v
				fuga = q
		via_t = 0.0
	via_t -= dt
	if via_t <= 0.0:
		via_t = 0.3
		via = griglia.get_point_path(_cella(e.position), _cella(fuga), true)
	while via.size() > 1 and e.position.distance_to(via[0]) < 9.0:
		via.remove_at(0)
	if not via.is_empty():
		var vel := 74.0 if e.position.distance_to(pl.position) < 60.0 else 50.0
		e.position = e.position.move_toward(via[0] if via.size() > 1 else fuga, vel * dt)


## la camera si abbassa per guardarlo in faccia, ma non vicino a un muro a sud, che coprirebbe chi combatte
func _camera() -> void:
	var c := Vector2i((main.player.position / 16.0).floor())
	var libere := 0
	while libere < 9 and (not main.solid(c + Vector2i(0, libere + 1)) or (ForgeColpo.carica()["lava"] as Dictionary).has(c + Vector2i(0, libere + 1))):
		libere += 1
	var ora: int = main.skin.colosso_tilt
	if libere < 4:
		ora = 1
	elif libere >= 8:
		ora = 3
	elif ora == 1 and libere >= 6 or ora == 3 and libere < 7:
		ora = 2
	main.skin.colosso_tilt = ora


## la porta marcita pende: si vede che non para piu'
func _porta_vista() -> void:
	if taglia < 2 or not in_volo.is_empty():
		return
	for x: Node3D in _nodi(2):
		x.rotation.x = move_toward(x.rotation.x, 1.1 if porta_giu > 0.0 else 0.0, 0.08)


## la luce della candela che ha in testa: cresce con lui
func _luce() -> void:
	if lume == null:
		lume = OmniLight3D.new()
		lume.light_color = Color(1.0, 0.78, 0.5)
		lume.shadow_enabled = false
		f.vista.add_child(lume)
	var av := Vector2.ZERO
	var d = main.skin.dyn.get(e.get_instance_id())
	if d != null:
		var b: Vector3 = -(d["node"] as Node3D).global_basis.z.normalized()
		av = Vector2(b.x, b.z)
	lume.position = Vector3(e.position.x / 16.0 + av.x * 1.1 * e.scl, 2.3 * e.scl + 0.3, e.position.y / 16.0 + av.y * 1.1 * e.scl)
	lume.omni_range = 3.0 + 2.6 * e.scl
	lume.light_energy = (1.4 + 1.5 * e.scl) * (1.0 + 0.09 * sin(Time.get_ticks_msec() * 0.011) + 0.05 * sin(Time.get_ticks_msec() * 0.029))


# ------------------------------------------------------------------ cosa fa
func _mossa(nome: String) -> void:
	var d = main.skin.dyn.get(e.get_instance_id())
	if d == null:
		return
	var ap := (d["node"] as Node3D).find_child("Mosse", true, false) as AnimationPlayer
	if ap != null and ap.has_animation(nome):
		ap.stop()
		ap.play(nome, 0.1)


func _process(dt: float) -> void:
	if main.state != "play" or not is_instance_valid(e) or f.indietro:
		return
	if main.skin is W3DSkin:      # la camera dei colossi: inclinata, tiene in quadro tutti e due
		main.skin.colosso_fuoco = main.player.position + (e.position - main.player.position).limit_length(90.0) if f.piano == piano else main.player.position
		_camera()
		_luce()
	e.set_process(false)      # comanda lui, non l'intelligenza dei nemici comuni
	e.flash = maxf(0.0, e.flash - dt)
	if firma <= 0.0:      # mentre si firma aspetta
		t += dt
	porta_giu = maxf(0.0, porta_giu - dt)
	speciale -= dt
	if not cambio.is_empty():
		_attacca()
	_vola(dt)
	_anelli(dt)
	_sassi(dt)
	_porta_vista()
	var meta: float = SCALE[taglia] * (1.0 + 0.22 * minf(conto / PIENO, 1.0))
	e.scl = move_toward(e.scl, meta, dt * (0.35 + absf(meta - e.scl) * 3.5))
	if f.piano != piano:
		_cambia_piano(dt)
		return
	if e.kb.length_squared() > 1.0:
		main.move_body(e, e.kb * dt / float(maxi(taglia, 1)), e.radius)
		e.kb = e.kb.move_toward(Vector2.ZERO, 500.0 * dt)
	match stato:
		"crolla":
			if firma > 0.0:
				_firma(dt)
			elif fatto == 0 and taglia >= 3 and t > 1.3:      # la campana continua a suonare anche se lui e' giu'
				fatto = 1
				_rintocco(0.6)
			elif t > SCRIVE:
				_cresce()
		"pagato":
			if t > 1.1:
				stato = "insegue"
				t = 0.0
				cd = 1.0
		"via":
			_se_ne_va()
		"batte":
			_batte()
		"campana", "lancia", "carica", "stordito":
			_mosse_pezzi(dt)
		_:
			if _nudo():
				_scappa(dt)
			else:
				_insegue(dt)
	prima = main.player.position


func _insegue(dt: float) -> void:
	var pl: Player = main.player
	var d := e.position.distance_to(pl.position)
	cd -= dt * (1.0 + 0.2 * sangue)
	if speciale <= 0.0 and cd <= 0.0 and in_volo.is_empty() and _scegli(d):
		return
	if d < _tiro() and cd <= 0.0 and f.volo <= 0.0:
		stato = "batte"
		t = 0.0
		colpito = false
		verso = (pl.position - e.position).normalized()
		e.tel = 1.0      # il motore 3D fa partire la mossa
		return
	if d < 9.0 + 9.0 * e.scl:      # troppo addosso: arretra, sotto il carico Kilgore non si vedrebbe
		main.move_body(e, (e.position - pl.position).normalized() * 42.0 * dt, e.radius)
		return
	via_t -= dt
	if via_t <= 0.0:
		via_t = 0.3
		via = griglia.get_point_path(_cella(e.position), _cella(pl.position), true)
	while via.size() > 1 and e.position.distance_to(via[0]) < 9.0:
		via.remove_at(0)
	if d < 12.0 + 12.0 * e.scl or via.is_empty():
		return
	var v: float = PASSO[taglia] * (1.0 + 0.1 * sangue) * (1.9 if d > 190.0 else (1.25 if d > 100.0 else 1.0))
	e.position = e.position.move_toward(via[0] if via.size() > 1 else pl.position, v * dt)
	_passi(dt)


func _cella(p: Vector2) -> Vector2i:
	var c := Vector2i((p / 16.0).floor())
	if griglia.is_in_boundsv(c) and not griglia.is_point_solid(c):
		return c
	return main.free_near(c)


func _tiro() -> float:
	return 16.0 + 16.0 * e.scl


## piu' e' grosso piu' si sente arrivare, e dove non ci passa rompe il muro
func _passi(dt: float) -> void:
	passo_t -= dt
	if passo_t <= 0.0 and taglia >= 3:
		passo_t = 0.25 + 0.07 * taglia
		main.shake(0.5 * (taglia - 2))
		main.snd("step")
	var c := Vector2i((e.position / 16.0).floor())
	var largo := 1 + int(taglia >= 5)
	var stretto := false
	for a: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
		var da := 0
		for s in [-1, 1]:
			for k in range(1, largo + 1):
				if main.solid(c + a * s * k) and not (ForgeColpo.carica()["lava"] as Dictionary).has(c + a * s * k):
					da += 1
					break
		stretto = stretto or da == 2
	if stretto and not era_stretto and taglia >= 3:
		_sfonda()
	era_stretto = stretto


func _sfonda() -> void:
	main.shake(3.0 + taglia)
	main.snd("rottura_pietra")
	main.burst(e.position, Color(0.3, 0.22, 0.18), 30, 90.0, 0.8)
	_schegge(e.position, 7 + 3 * taglia, [ForgeColpo.MATTONE, ForgeColpo.MATTONE_SCURO, ForgeColpo.FERRO])


func _schegge(dove: Vector2, quante: int, colori: Array) -> void:
	var r := RandomNumberGenerator.new()
	for i in quante:
		var b: W3DBuilder = f._bld()
		var g := r.randf_range(0.14, 0.34)
		b.rock(Vector3.ZERO, Vector3(g * 1.3, g, g), colori[i % 3], 0.1, 0.3, r.randf() * 6.0)
		var mi: MeshInstance3D = f._mesh(b, main.skin)
		if mi.get_parent() == null:
			f.vista.add_child(mi)
		var a := r.randf() * TAU
		var da := Vector3(dove.x / 16.0 + cos(a) * 0.5, r.randf_range(0.6, 2.6 if quante > 6 else 1.0), dove.y / 16.0 + sin(a) * 0.5)
		var qui := da + Vector3(cos(a), 0, sin(a)) * r.randf_range(0.5, 1.6)
		qui.y = 0.08
		mi.position = da
		var tw := mi.create_tween()
		tw.set_parallel()
		tw.tween_property(mi, "position:x", qui.x, 0.5)
		tw.tween_property(mi, "position:z", qui.z, 0.5)
		tw.tween_property(mi, "position:y", qui.y, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_property(mi, "rotation", Vector3(r.randf() * 5.0, r.randf() * 5.0, 0), 0.5)


## quando il timbro tocca terra (fabbrica_esattore._mosse_esattore)
func _giu() -> float:
	return 0.43 + 0.09 * taglia


func _batte() -> void:
	var giu := _giu()
	if t > 0.1:
		e.tel = 0.0
	if not colpito and t >= giu:
		colpito = true
		var pl: Player = main.player
		var dove := e.position + verso * _tiro() * 0.75
		main.shake(0.8 + 1.1 * taglia)
		main.snd("rottura_pietra" if taglia >= 3 else "hit")
		main.burst(dove, CERA, 8 + 4 * taglia, 50.0 + 10.0 * taglia, 0.5)
		if pl.position.distance_to(dove) < 9.0 + 8.0 * e.scl and f.volo <= 0.0:
			if pl.try_parry(e):
				porta_giu = 2.2
				_stordisci(1.8)
				return
			else:
				pl.hurt(e.dmg, verso, 0.0)
				segna(1.0)
	if t >= giu + 1.05:      # il maglio resta incastrato: e' qui che lo si colpisce
		stato = "insegue"
		cd = maxf(cd, 0.8)


## sale e scende dalle scale dietro a Kilgore: ci mette un attimo, e gli interessi corrono
func _cambia_piano(dt: float) -> void:
	if arriva < 0.0:
		arriva = 2.4
		scala = ForgeColpo.punto(f.scala_via)["pos"] if f.scala_via != "" else main.player.position
		e.position = Vector2(-400, -400)
	arriva -= dt
	if arriva > 0.0:
		return
	arriva = -1.0
	piano = f.piano
	e.position = main.cell_pos(main.free_near(Vector2i((scala / 16.0).floor())))
	via_t = 0.0
	if stato != "via":
		_cresce()
		_sfonda()


func _se_ne_va() -> void:
	if t > 1.4:
		main.burst(e.position, CARTA, 40, 50.0, 1.4)
		main.snd("page")
		main.enemies.erase(e)
		e.queue_free()
		main.say("IL CONTO E' CHIUSO")
		chiudi()
		queue_free()
		f.vinto()
