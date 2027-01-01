extends "res://scripts/forge_debito.gd"
## IL DEBITO RISCUOTE (PROVA, 1 gennaio: menu debug, «IL DEBITO (NUOVO)»). Stessa arena, stesso colosso, stesso potere del gioco (tempo.gd):
## niente valvole, niente prima persona, niente attese.
##  1. scaglia i rottami del futuro che Kilgore ha evocato: restano a terra. Togliere un anno a un rottame lo fa rinascere:
##     l'auto riparte e investe la mano piu' vicina, il televisore si accende e lui non guarda altro, la torretta gli spara.
##  2. quando batte i pugni le mani restano conficcate per qualche secondo: con tre anni messi addosso una mano si stacca.
##  3. senza mani si china sul bordo e aspira tutto, Kilgore compreso: sei anni nel cuore e diventa polvere.
## In cambio: chi tiene tre anni in mano viene cercato (le catene), e piu' ne porta piu' e' lento.

const TIPI := ["r_auto", "r_tele", "r_torre"]
const CONFICCATE := 4.2
const INTERESSI := 3          # da questi anni in mano in su il Debito riscuote
const ANNI_CUORE := 6
const RITMO := 1.15           # secondi fra un attacco e l'altro

var T: Tempo
var rottami: Array = []       # le cose di tempo.gd messe qui: {tipo, p, eta, n, c, forma, cb}
var mani: Array = [null, null]
var anni_mano := [0, 0]
var ferme := 0.0              # quanto restano conficcate
var anni_cuore := 0
var c_cuore                   # il cuore come bersaglio del tempo
var tele                      # il televisore acceso che sta guardando
var tele_t := 0.0
var vivi: Array = []          # i rottami rinati che si muovono
var risc_t := 0.0
var _giro := 0
var _detto := {}
var _era_ovunque := false
var _spruzzo := 1.5


func start(dal_finale := false) -> void:
	_era_ovunque = Tempo.ovunque
	Tempo.ovunque = true
	Tempo.step(main, 0.0)
	T = Tempo.istanza
	super.start(dal_finale)
	for vv: Array in valvole:      # le valvole qui non servono
		(vv[1] as Node).get_parent().queue_free()
	valvole.clear()


func pulisci() -> void:
	for c in rottami + [mani[0], mani[1], c_cuore]:
		_via_cosa(c)
	for v: Dictionary in vivi:
		if is_instance_valid(v["n"]):
			v["n"].queue_free()
	vivi.clear()
	rottami.clear()
	super.pulisci()
	Tempo.ovunque = _era_ovunque


func n_aperte() -> int:      # quanto e' furioso: lo usano lanci e pugni
	return mini(2, int((anni_mano[0] + anni_mano[1]) / 2.0))


func testo() -> String:
	if stato == "finale":
		return Loc.t("METTI GLI ANNI NEL CUORE") + "  " + "|".repeat(anni_cuore) + ".".repeat(ANNI_CUORE - anni_cuore)
	if stato == "lotta" and ferme > 0.0:
		return "LE MANI SONO CONFICCATE: METTI GLI ANNI"
	return ""


func cuore_a_tiro() -> bool:
	return false


# ------------------------------------------------------------------ le cose del tempo
func _nuova_cosa(tipo: String, p: Vector2, forma: W3DBuilder, cb: Callable) -> Dictionary:
	var c := {"tipo": tipo, "p": p, "c": Vector2i((p / 16.0).floor()), "eta": 0, "forma": forma, "n": T._mesh(null), "cb": cb}
	T.cose.append(c)
	T._rifai_cosa(c)
	return c


func _via_cosa(c) -> void:
	if c == null:
		return
	if is_instance_valid(T):
		T._libera(c)
		T.cose.erase(c)
		if T.preso is Dictionary and is_same(T.preso, c):
			T.preso = null
	if is_instance_valid(c["n"]):
		c["n"].queue_free()


## la mano nel sistema del gioco
func _dove_mano(i: int) -> Vector2:
	var h := gb.arms[i]["hand"] as Node3D
	return Vector2(h.global_position.x, h.global_position.z + 0.6) * 16.0


func _vive() -> Array:
	return [0, 1].filter(func(i: int) -> bool: return anni_mano[i] < 3)


# ------------------------------------------------------------------ primo tempo
func _lotta(dt: float) -> void:
	bersaglio = ALTO
	_interessi(dt)
	_rinati(dt)
	tele_t = maxf(0.0, tele_t - dt)
	if ferme > 0.0:
		ferme -= dt
		if ferme <= 0.0:
			_sfila()
		return
	if pugno_t >= 0.0:
		if _pugno_step(dt) and pugni <= 0:
			_conficca()
		return
	prossimo -= dt
	if prossimo > 0.0 or not lanci.is_empty() or az_lato >= 0:
		return
	prossimo = RITMO - 0.2 * n_aperte()
	_giro += 1
	if _giro % 3 == 0:
		pugni = 1 + n_aperte()
		_pugno()
	else:
		_lancia()
		if not _vive().has(az_lato):      # lancia con la mano che ha ancora
			az_lato = 1 - az_lato
			for l: Dictionary in lanci:
				l["mano"] = gb.arms[az_lato]["hand"]


func _conficca() -> void:
	pugno_t = -1.0
	ferme = CONFICCATE
	for i: int in _vive():
		mani[i] = _nuova_cosa("r_mano", _dove_mano(i), W3DBuilder.new(), _mano_cambia.bind(i))
		mani[i]["eta"] = anni_mano[i]
		mani[i]["solo_piu"] = true
	if not _detto.has("mani"):
		_detto["mani"] = true
		main.say("LE SUE MANI RESTANO CONFICCATE: INVECCHIALE")


func _sfila() -> void:
	ferme = 0.0
	for i in 2:
		_via_cosa(mani[i])
		mani[i] = null
	prossimo = 0.5


func _mano_cambia(c: Dictionary, _verso: int, i: int) -> void:
	_mano_a(i, int(c["eta"]))


func _mano_a(i: int, anni: int) -> void:
	if anni_mano[i] >= 3:
		return
	anni_mano[i] = clampi(anni, 0, 3)
	var p := _dove_mano(i)
	_tingi(gb.arms[i]["hand"], anni_mano[i])
	_tingi(gb.arms[i]["cuff"], anni_mano[i])
	main.burst(p, Color(0.75, 0.36, 0.14), 18, 80.0, 0.6)
	main.snd("rottura_metallo")
	main.shake(3.0 + 2.0 * anni_mano[i])
	if anni_mano[i] < 3:
		return
	# si stacca: la mano va in pezzi, il braccio resta un moncone
	for k: String in ["hand", "cuff", "fore"]:
		(gb.arms[i][k] as Node3D).visible = false
	for q in 5:
		main.burst(p + Vector2(randf_range(-30, 30), randf_range(-16, 16)), Color(0.6, 0.28, 0.1), 14, 110.0, 0.9)
	colpito_t = 1.6
	main.snd("roar")
	main.shake(12.0)
	(func() -> void: _sfila()).call_deferred()
	if _vive().is_empty():
		var fine := main.create_tween() as Tween
		fine.tween_callback(_finale).set_delay(1.5)
		stato = "attesa"


## la ruggine sulla mano: il materiale e' condiviso, quindi se ne tiene uno suo
func _tingi(n: Node3D, anni: int) -> void:
	var k := anni / 3.0
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		var mt := mi.material_override as ShaderMaterial
		if mt == null:
			continue
		if not mi.has_meta("suo"):
			mi.set_meta("suo", true)
			mt = mt.duplicate()
			mi.material_override = mt
		mt.set_shader_parameter("tinta", Vector3(0.9, 0.9, 0.9).lerp(Vector3(1.5, 0.55, 0.22), k))


## un grappolo: il primo e' un rottame vero e resta a terra, gli altri sono schegge. Col televisore acceso mira a quello
func _lancia() -> void:
	super._lancia()
	var tipo: String = TIPI[_giro % 3] if _giro < 4 else TIPI[randi() % 3]
	lanci[0]["cosa"] = tipo
	(lanci[0]["nodo"] as Node3D).queue_free()
	var b := _forma(tipo, Vector3.ZERO, 0.0)
	var n := Node3D.new()
	n.add_child(f._mesh(b, main.skin))
	f.vista.add_child(n)
	lanci[0]["nodo"] = n


func _mira(l: Dictionary) -> void:
	super._mira(l)
	if l.has("cosa") and l["a"].z > 57.4:      # il rottame resta dove la camera lo mostra
		l["a"].z = 57.4
		(l["alone"] as Node3D).position.z = 57.4
	if tele != null and tele_t > 0.0:
		var p: Vector2 = tele["p"] / 16.0 + (l["fuori"] as Vector2) * 0.3
		l["a"] = Vector3(p.x, 0.3, p.y)
		(l["alone"] as Node3D).position = Vector3(p.x, 0.08, p.y)


func _impatto(a: Vector3) -> void:
	super._impatto(a)
	var px := Vector2(a.x, a.z) * 16.0
	for c: Dictionary in rottami.duplicate():      # quello che cade su un rottame lo sfascia
		if (c["p"] as Vector2).distance_to(px) < 24.0:
			_sfascia(c)
	for l: Dictionary in lanci:
		if l.has("cosa") and l["a"] == a:
			if rottami.size() >= 5:
				_sfascia(rottami[0])
			rottami.append(_nuova_cosa(l["cosa"], px, _forma(l["cosa"], Vector3(a.x, 0.02, a.z), randf() * TAU), _rottame_cambia))
			if not _detto.has("rottami"):
				_detto["rottami"] = true
				main.say("I ROTTAMI RESTANO A TERRA: TOGLI LORO GLI ANNI")
			if px.distance_to(main.player.position) < 15.0:
				main.player.position = main.cell_pos(main.free_near(Vector2i((main.player.position / 16.0).floor())))


func _sfascia(c: Dictionary) -> void:
	rottami.erase(c)
	if c == tele:
		tele = null
		tele_t = 0.0
	main.burst(c["p"], Color(0.5, 0.34, 0.2), 18, 70.0, 0.6)
	main.snd("rottura_metallo")
	_via_cosa(c)


## un anno in meno: torna com'era nel suo tempo, e funziona. Un anno in piu': ruggine, e non serve piu' a niente
func _rottame_cambia(c: Dictionary, verso: int) -> void:
	if verso > 0 or int(c["eta"]) >= 0:
		rottami.erase(c)
		if c == tele:
			tele = null
		(func() -> void: main.get_tree().create_timer(6.0).timeout.connect(func() -> void: _via_cosa(c))).call_deferred()
		return
	match str(c["tipo"]):
		"r_auto", "r_torre":
			rottami.erase(c)
			var n := Node3D.new()
			n.position = Vector3(c["p"].x / 16.0, 0.02, c["p"].y / 16.0)
			var mi: MeshInstance3D = f._mesh(_forma(c["tipo"], Vector3.ZERO, 0.0, true), main.skin)
			n.add_child(mi)
			f.vista.add_child(n)
			var luce := W3DFx.halo(Color(1.0, 0.9, 0.6) if c["tipo"] == "r_auto" else Color(0.4, 1.0, 0.9), 1.6)
			luce.position = Vector3(0, 0.5, -0.9 if c["tipo"] == "r_auto" else -0.5)
			n.add_child(luce)
			vivi.append({"tipo": c["tipo"], "n": n, "t": 0.0, "tiri": 0, "vel": 0.0})
			main.snd("motosega_avvio" if c["tipo"] == "r_auto" else "laser_charge")
			(func() -> void: _via_cosa(c)).call_deferred()
		"r_tele":
			tele = c
			tele_t = 6.5
			var al := W3DFx.halo(Color(0.55, 0.75, 1.0), 3.0)
			al.position = Vector3(c["p"].x / 16.0, 0.7, c["p"].y / 16.0)
			c["n"].add_child(al)
			main.snd("soul")


func _rinati(dt: float) -> void:
	for v: Dictionary in vivi.duplicate():
		v["t"] += dt
		var n: Node3D = v["n"]
		var qui := Vector2(n.position.x, n.position.z) * 16.0
		if v["tipo"] == "r_auto":      # scalda le gomme, poi parte dritta sulla mano piu' vicina
			var segno := INF
			var meta := Vector2(nodo.position.x, 49.6) * 16.0
			var chi := -1
			for i: int in _vive():
				if qui.distance_to(_dove_mano(i)) < segno:
					segno = qui.distance_to(_dove_mano(i))
					meta = _dove_mano(i)
					chi = i
			var dir := (meta - qui).normalized()
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-dir.x, -dir.y), 1.0 - exp(-dt * 7.0))
			if v["t"] < 0.7:
				n.position.y = 0.02 + 0.03 * absf(sin(v["t"] * 50.0))
				continue
			v["vel"] = minf(v["vel"] + dt * 30.0, 22.0)
			var passo := dir * float(v["vel"]) * dt
			n.position += Vector3(passo.x, 0, passo.y)
			if main.player.position.distance_to(qui) < 15.0 and not v.has("preso"):
				v["preso"] = true
				main.player.hurt(main.player.max_hp * 0.14, dir)
			if qui.distance_to(meta) < 24.0 or n.position.z < 50.6:
				_botto(n.position)
				if chi >= 0:
					_mano_a(chi, int(anni_mano[chi]) + 1)
					if mani[chi] != null:
						mani[chi]["eta"] = mini(int(anni_mano[chi]), 2)
					if ferme > 0.0:
						ferme += 1.5
				n.queue_free()
				vivi.erase(v)
		else:      # la torretta: sei colpi alla testa, e lui perde il filo
			var testa: Vector3 = cuore.global_position
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-(testa.x - n.position.x), -(testa.z - n.position.z)), 1.0 - exp(-dt * 9.0))
			if v["t"] > 0.8 + 0.28 * v["tiri"]:
				v["tiri"] += 1
				main.snd("laser")
				main.burst(Vector2(testa.x, testa.z + 1.0) * 16.0, Color(0.4, 1.0, 0.9), 8, 60.0, 0.3)
				_raggio(n.position + Vector3(0, 0.75, 0), testa)
				if v["tiri"] == 6:
					colpito_t = 1.6
					prossimo += 1.8
					if az_lato >= 0 and not lanci.is_empty() and not lanci[0]["rilasciato"]:      # il lancio gli cade di mano
						az_lato = -1
						for l: Dictionary in lanci:
							_libera(l)
						lanci.clear()
					_botto(n.position)
					n.queue_free()
					vivi.erase(v)


func _raggio(a: Vector3, b: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.07, 0.07, a.distance_to(b))
	mi.mesh = bm
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = Color(0.55, 1.0, 0.95)
	mi.material_override = mt
	f.vista.add_child(mi)
	mi.look_at_from_position((a + b) * 0.5, b, Vector3.UP)
	main.get_tree().create_timer(0.09).timeout.connect(mi.queue_free)


func _botto(p: Vector3) -> void:
	main.snd("slam")
	main.shake(8.0)
	for i in 3:
		main.burst(Vector2(p.x + randf_range(-0.6, 0.6), p.z + randf_range(-0.4, 0.4)) * 16.0, Color(1.0, 0.55, 0.15), 16, 90.0, 0.7)


## il bilanciamento: gli anni in mano sono suoi, e li rivuole. Una catena esce dalla lava dove sta Kilgore
func _interessi(dt: float) -> void:
	if T.mano < INTERESSI:
		risc_t = 0.9
		return
	risc_t -= dt
	if risc_t > 0.0:
		return
	risc_t = 2.1 - 0.28 * T.mano
	if not _detto.has("interessi"):
		_detto["interessi"] = true
		main.say("PIU' ANNI PORTI, PIU' IL DEBITO TI CERCA")
	var p: Vector2 = main.player.position / 16.0
	_getta(Vector3(clampf(p.x + randf_range(-4.0, 4.0), 31.0, 48.0), -0.6, 49.8), p, Color(0.7, 0.25, 1.0), _gancio())
	main.snd("whoosh")


## un pezzo che parte da solo (la bocca, la lava) e cade dove dice l'alone
func _getta(da: Vector3, a: Vector2, col: Color, n: Node3D) -> void:
	a = Vector2(clampf(a.x, AREA_X.x, AREA_X.y), clampf(a.y, AREA_Y.x, AREA_Y.y))
	var alone := W3DFx.halo(col, 2.2)
	f.vista.add_child(alone)
	alone.position = Vector3(a.x, 0.08, a.y)
	lanci.append({"nodo": n, "alone": alone, "a": Vector3(a.x, 0.3, a.y), "t": 0.0, "mano": null, "rilasciato": true, "da": da, "fuori": Vector2.ZERO})


## l'uncino in fondo alla catena
func _gancio() -> Node3D:
	var b: W3DBuilder = f._bld()
	for i in 7:
		b.box(Transform3D(Basis(Vector3.BACK, 0.8 * (i % 2)), Vector3(0, 0.35 + 0.24 * i, 0)), Vector3(0.2, 0.2, 0.07), Color(0.3, 0.27, 0.3), 0.04, 8)
	b.box(Transform3D(Basis(Vector3.BACK, 0.7), Vector3(0.14, 0.05, 0)), Vector3(0.5, 0.13, 0.13), Color(0.45, 0.42, 0.46), 0.04, 8)
	var n := Node3D.new()
	n.add_child(f._mesh(b, main.skin))
	f.vista.add_child(n)
	return n


# ------------------------------------------------------------------ secondo tempo: la bocca sul bordo
func _finale() -> void:
	super._finale()
	main.say("SENZA MANI GLI RESTA LA BOCCA: RIEMPILA DI ANNI")
	for i in 2:
		anni_mano[i] = 3
		for k: String in ["hand", "cuff", "fore"]:
			(gb.arms[i][k] as Node3D).visible = false
	_sfila()
	scoperto = 99.0
	anni_cuore = 0
	if c_cuore == null:
		c_cuore = _nuova_cosa("r_cuore", Vector2(nodo.position.x, 51.2) * 16.0, W3DBuilder.new(), _cuore_cambia)
		c_cuore["solo_piu"] = true
	for k in 2:      # si comincia con qualcosa a cui togliere gli anni
		_cade(Vector2(nodo.position.x + (-5.0 if k == 0 else 5.0), 57.5))


func _cuore_cambia(c: Dictionary, verso: int) -> void:
	if verso < 0:
		return
	anni_cuore = int(c["eta"])
	colpi_fin = mini(anni_cuore, 4)
	colpito_t = 0.9
	main.snd("roar")
	main.shake(6.0 + anni_cuore)
	main.burst(Vector2(cuore.global_position.x, cuore.global_position.z + 1.0) * 16.0, Color(0.8, 0.4, 0.15), 24, 100.0, 0.8)
	for mt: ShaderMaterial in gb.solid_mats:      # tutto il corpo arrugginisce con lui
		mt.set_shader_parameter("tinta", Vector3(0.62, 0.6, 0.6).lerp(Vector3(1.0, 0.4, 0.18), anni_cuore / float(ANNI_CUORE)))
	if anni_cuore >= ANNI_CUORE:
		(func() -> void:
			for q in rottami + [c_cuore]:
				_via_cosa(q)
			rottami.clear()
			c_cuore = null
			_via_lava()
			_prima_persona()
			_crolla()).call_deferred()


func _cade(p: Vector2) -> void:
	var tipo: String = TIPI[randi() % 3]
	rottami.append(_nuova_cosa(tipo, p * 16.0, _forma(tipo, Vector3(p.x, 0.02, p.y), randf() * TAU), _rottame_cambia))
	main.burst(p * 16.0, Color(1.0, 0.5, 0.2), 14, 70.0, 0.5)


func _finale_step(dt: float) -> void:
	scoperto = 99.0
	_interessi(dt)
	_rinati(dt)
	var pl = main.player
	# aspira: a ondate, sempre verso la bocca
	var boc := Vector2(nodo.position.x, 50.8) * 16.0
	var forza := 20.0 + 26.0 * maxf(0.0, sin(t * 0.9))
	var v: Vector2 = boc - pl.position
	if float(pl.dash_t) <= 0.0:
		main.move_body(pl, v.normalized() * forza * dt, 4.0)
	for c: Dictionary in rottami.duplicate():
		var d: Vector2 = boc - c["p"]
		var s := d.normalized() * forza * 0.45 * dt
		c["p"] += s
		c["n"].position += Vector3(s.x / 16.0, 0, s.y / 16.0)
		T._libera(c)
		if d.length() < 26.0:
			_sfascia(c)
	if v.length() < 24.0 and float(pl.inv) <= 0.0:      # morso
		pl.hurt(pl.max_hp * 0.3, Vector2.DOWN)
		pl.position += Vector2(0, 40)
		main.shake(9.0)
		main.snd("slam")
	_spruzzo -= dt
	if _spruzzo <= 0.0:      # sputa quello che ha in gola: schegge dove va Kilgore, e un rottame nuovo lontano da lui
		_spruzzo = 3.0 - 0.2 * anni_cuore
		for k in 2 + int(anni_cuore / 2.0):
			_getta(cuore.global_position, pl.position / 16.0 + Vector2.from_angle(randf() * TAU) * (0.0 if k == 0 else 2.7), Color(1.0, 0.18, 0.1), _rottame())
		if rottami.size() < 4:
			_cade(Vector2(nodo.position.x + randf_range(-4.2, 4.2), randf_range(55.0, 57.4)))


func step(dt: float) -> void:
	if stato == "attesa":      # dopo l'ultima mano, il tempo di capirlo
		_rinati(dt)
	super.step(dt)


# ------------------------------------------------------------------ le forme: il futuro a pezzi. nuovo = appena uscito dalla fabbrica
func _forma(tipo: String, o: Vector3, giro: float, nuovo := false) -> W3DBuilder:
	var b: W3DBuilder = f._bld()
	var base := Transform3D(Basis(Vector3.UP, giro), o)
	var ru := Color(0.3, 0.15, 0.08)
	var pezzo := func(p: Vector3, s: Vector3, c: Color, rot := Vector3.ZERO) -> void:
		b.box(base * Transform3D(Basis.from_euler(rot), p), s, c if nuovo else c.lerp(ru, 0.55), 0.03 if nuovo else 0.1, 8)
	var st := 0.0 if nuovo else 0.12      # il rottame e' sfondato
	match tipo:
		"r_auto":
			pezzo.call(Vector3(0, 0.34, 0), Vector3(0.95, 0.3, 2.0), Color(0.62, 0.1, 0.08), Vector3(0, 0, st))
			pezzo.call(Vector3(0, 0.62 - st, 0.15), Vector3(0.82, 0.3, 0.95), Color(0.1, 0.13, 0.17), Vector3(st, 0, st))
			pezzo.call(Vector3(0, 0.8 - st, 0.15), Vector3(0.76, 0.06, 0.8), Color(0.62, 0.1, 0.08), Vector3(st, 0, st))
			pezzo.call(Vector3(0, 0.3, -1.02), Vector3(0.9, 0.14, 0.08), Color(0.7, 0.7, 0.72))
			for x: float in [-0.32, 0.32]:
				pezzo.call(Vector3(x, 0.42, -1.03), Vector3(0.18, 0.12, 0.06), Color(1.6, 1.5, 1.0) if nuovo else Color(0.1, 0.1, 0.1))
			for w: Vector2 in [Vector2(-0.5, -0.62), Vector2(0.5, -0.62), Vector2(-0.5, 0.62), Vector2(0.5, 0.62)]:
				if nuovo or w.x + w.y < 1.0:      # gli manca una ruota
					pezzo.call(Vector3(w.x, 0.2, w.y), Vector3(0.16, 0.4, 0.4), Color(0.05, 0.05, 0.06), Vector3(0.4, 0, 0))
		"r_tele":
			pezzo.call(Vector3(0, 0.14, 0), Vector3(1.0, 0.28, 0.55), Color(0.3, 0.19, 0.1), Vector3(0, 0, st))
			pezzo.call(Vector3(0, 0.72, 0), Vector3(1.05, 0.85, 0.6), Color(0.34, 0.22, 0.12), Vector3(0, st, st))
			pezzo.call(Vector3(-0.1, 0.74, -0.31), Vector3(0.68, 0.58, 0.05), Color(0.9, 1.3, 1.7) if nuovo else Color(0.05, 0.06, 0.06), Vector3(0, st, st))
			pezzo.call(Vector3(0.38, 0.85, -0.32), Vector3(0.14, 0.3, 0.05), Color(0.6, 0.55, 0.4))
			for x: float in [-0.5, 0.5]:
				pezzo.call(Vector3(x * 0.4, 1.4, 0), Vector3(0.03, 0.6, 0.03), Color(0.7, 0.7, 0.72), Vector3(0, 0, -x))
		"r_torre":
			for i in 3:
				var an := TAU * i / 3.0
				pezzo.call(Vector3(sin(an) * 0.3, 0.25, cos(an) * 0.3), Vector3(0.1, 0.62, 0.1), Color(0.4, 0.43, 0.46), Vector3(cos(an) * 0.5, 0, -sin(an) * 0.5))
			pezzo.call(Vector3(0, 0.68 - st, 0), Vector3(0.52, 0.42, 0.56), Color(0.72, 0.75, 0.78), Vector3(st * 2.0, 0, st))
			for x: float in [-0.15, 0.15]:
				pezzo.call(Vector3(x, 0.7 - st * 1.5, -0.55), Vector3(0.09, 0.09, 0.75), Color(0.15, 0.17, 0.2), Vector3(st * 2.0, 0, 0))
			pezzo.call(Vector3(0, 0.72 - st, -0.3), Vector3(0.14, 0.1, 0.06), Color(0.5, 1.8, 1.6) if nuovo else Color(0.05, 0.05, 0.05))
	return b
