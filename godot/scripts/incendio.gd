class_name Incendio
extends RefCounted
## IL FUOCO CHE SI ATTACCA (grafica nuova, mondo aperto). Una magia di fuoco, un'arma infuocata o una torcia rovesciata accendono
## cio' che e' di legno, paglia e stoffa; le fiamme nascono dalla superficie dell'oggetto e salgono, lo anneriscono, passano
## all'erba secca e alle cose vicine, scottano chi ci sta dentro (Kilgore compreso). Alla fine l'oggetto cede e resta terra
## bruciata. Il verde prende a fatica, la pioggia e l'acqua spengono, le case dove si entra si anneriscono ma non crollano.

const MAX_FUOCHI := 12
const MAX_ERBA := 26
const MAX_LUCI := 4
const MAX_ARSI := 10
const PASSI := 3              # quante volte il fuoco puo' passare da una cosa all'altra
const DURATA := {"tree": 13.0, "house": 24.0, "hay": 6.0, "bush": 5.0, "veg": 3.5, "fence": 6.0, "barrel": 7.0, "crate": 7.0, "woodpile": 13.0, "log": 11.0, "cart": 11.0}

static var fuochi: Array = []      # {v, p (celle), r, alto, n, mat, luce, t, dura, forza, passo, gen, casa, prossimo}
static var erba := {}              # cella -> {n, mat, t, gen}
static var arsi: Array = []        # Vector4(x, z, raggio, quanto): cio' che si e' annerito
static var _danno_t := 0.0
static var _shader: Shader = null
static var _suono: AudioStreamPlayer = null


static func pronto(gm) -> bool:
	return Materia.accesa and gm != null and gm.skin is W3DSkin and not gm.side_scroll_active and (str(gm.area) == "world" and (gm.skin as W3DSkin).world_on or StanzaViva.attiva(gm))


static func piove(gm) -> bool:
	return str(gm.area) == "world" and str(gm.weather) in ["rain", "storm", "snow", "blizzard"]


## prova ad appiccare il fuoco a cio' che sta entro il raggio (px di gioco). forza 1 = una magia; meno = una scintilla
static func accendi(gm, px: Vector2, raggio: float, forza := 1.0, gen := 0) -> int:
	if not pronto(gm) or _bagnato(gm, px):
		return 0
	if gen == 0:
		Gesti.magia(gm, px, raggio, true)
	if piove(gm):
		forza *= 0.25
	var sk := gm.skin as W3DSkin
	if not sk.world_on:
		StanzaViva.scalda(sk, px, raggio, forza)
	var n := 0
	var vicini: Array = pezzi(sk, px, raggio)
	vicini.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["px"] as Vector2).distance_squared_to(px) < (b["px"] as Vector2).distance_squared_to(px))
	for v: Dictionary in vicini:
		if n >= 4:
			break
		if randf() < forza * secco(sk, v) and attacca(sk, v, gen):
			n += 1
	if randf() < forza:
		erba_prende(sk, Vector2i((px / 16.0).floor()), gen)
	return n


## come sk.pezzi_vicini, ma anche le case dove si entra
static func pezzi(sk: W3DSkin, px: Vector2, raggio: float) -> Array:
	if not sk.world_on:
		return StanzaViva.vicini(sk, px, raggio)
	var out: Array = sk.pezzi_vicini(px, raggio, ["legno", "molle"])
	var ce := px / 16.0 - StanzaViva.off(sk)
	for ck: Vector2i in StanzaViva.blocchi(sk):
		for q: Dictionary in StanzaViva.blocchi(sk)[ck].get("pieces", []):
			if not (q.get("doors", []) as Array).is_empty() and (q["p"] as Vector2).distance_to(ce) < raggio / 16.0 + 2.2:
				out.append({"chunk": ck, "kind": str(q["kind"]), "p": q["p"], "px": ((q["p"] as Vector2) + StanzaViva.off(sk)) * 16.0, "mat": "legno", "hp": 1e9, "casa": true})
	return out


static func _pezzo(sk: W3DSkin, v: Dictionary) -> Dictionary:
	for q: Dictionary in (StanzaViva.blocchi(sk).get(v["chunk"], {}) as Dictionary).get("pieces", []):
		if str(q["kind"]) == str(v["kind"]) and (q["p"] as Vector2).distance_to(v["p"]) < 0.01:
			return q
	return {}


## 1 = legno morto, paglia; poco = pianta verde (lo dice il colore)
static func secco(sk: W3DSkin, v: Dictionary) -> float:
	if v.has("casa"):
		return 0.5
	if not str(v["kind"]) in ["tree", "bush", "veg"]:
		return 0.9
	var q := _pezzo(sk, v)
	var o: Variant = (StanzaViva.blocchi(sk).get(v["chunk"], {}) as Dictionary).get("o")
	if q.is_empty() or not o is W3DBuilder:
		return 0.0
	var c := (o as W3DBuilder).c
	var a := int(q["v0"])
	var b := mini(int(q["v1"]), c.size())
	var verdi := 0
	var tot := 0
	for i in range(a, b, maxi((b - a) / 90, 1)):
		verdi += 1 if c[i].g > c[i].r * 1.04 else 0
		tot += 1
	return 1.0 if tot == 0 or verdi * 6 < tot else 0.22


static func attacca(sk: W3DSkin, v: Dictionary, gen: int) -> bool:
	if fuochi.size() >= MAX_FUOCHI:
		return false
	for f: Dictionary in fuochi:
		if (f["v"]["p"] as Vector2).distance_to(v["p"]) < 0.02:
			return false
	for a: Vector4 in arsi:      # una casa gia' bruciata non riprende subito
		if v.has("casa") and Vector2(a.x, a.y).distance_to((v["p"] as Vector2) + StanzaViva.off(sk)) < 0.5:
			return false
	var q := _pezzo(sk, v)
	var ch: Dictionary = StanzaViva.blocchi(sk).get(v["chunk"], {})
	if q.is_empty() or not ch.get("o") is W3DBuilder:
		return false
	var o: W3DBuilder = ch["o"]
	var pt := o.v.slice(int(q["v0"]), mini(int(q["v1"]), o.v.size()))
	if pt.size() < 9:
		return false
	var b := AABB(pt[0], Vector3.ZERO)
	for i in range(0, pt.size(), 3):
		b = b.expand(pt[i])
	var alto := minf(b.end.y, 7.0)
	var largo := maxf(b.size.x, b.size.z)
	var quante := clampi(int(22 + largo * alto * 6.0), 26, 150)
	var ce := Vector3(b.get_center().x, 0.0, b.get_center().z)
	var piedi: Array = []
	for i in quante:      # lingue appoggiate alla superficie vera, piu' fitte in basso
		var k := (randi() % (pt.size() / 3)) * 3
		for _p in 3:
			var k2 := (randi() % (pt.size() / 3)) * 3
			if pt[k].y > alto or (pt[k2].y < pt[k].y and randf() < 0.4):
				k = k2
		var p := pt[k].lerp(pt[k + 1], randf()).lerp(pt[k + 2], randf())
		p.y = clampf(p.y - 0.06, 0.0, alto)
		var fu := Vector3(p.x - ce.x, 0.0, p.z - ce.z)      # appena fuori dalla superficie
		piedi.append(p - ce + fu.normalized() * 0.05)
	var nm := _fiamme(sk, piedi, alto, clampf(0.50 + largo * 0.15, 0.5, 1.45), clampi(int(largo * 1.6), 2, 7), ce)
	var mondo := Vector2(ce.x, ce.z) + StanzaViva.off(sk)
	var luce := OmniLight3D.new()
	luce.light_color = Color(1.0, 0.46, 0.15)
	luce.omni_range = 10.0 + largo * 1.5
	luce.omni_attenuation = 1.3
	luce.light_energy = 0.0
	luce.position = Vector3(mondo.x, sk._disegno_y(mondo.x, mondo.y) + 1.1 + alto * 0.55, mondo.y + largo * 0.5 + 0.5)      # davanti, non dentro i muri
	sk.vp.add_child(luce)
	if not sk.world_on:
		luce.position.y = 1.1 + minf(alto, 2.5) * 0.55
	fuochi.append({"v": v, "p": mondo, "nero": clampf(largo * 0.62, 0.5, 6.0), "r": clampf(largo * 0.5, 0.35, 3.2), "alto": alto, "n": nm, "mat": nm.material_override, "luce": luce, "t": 0.0,
		"dura": float(DURATA.get(str(v["kind"]), 10.0)) * randf_range(0.85, 1.2), "forza": 0.0, "passo": randf_range(1.6, 2.8), "gen": gen, "casa": v.has("casa"), "bagno": 0.0})
	sk.gm.snd2("fuoco_prende", "bonfire")
	if v.has("casa"):
		_colpa(sk.gm)
	return true


## un ciuffo di lingue a spigolo e qualche sbuffo di fumo, in una mesh sola
static func _fiamme(sk: W3DSkin, piedi: Array, alto: float, misura: float, sbuffi: int, dove: Vector3) -> MeshInstance3D:
	if _shader == null:
		_shader = load("res://shaders/incendio.gdshader")
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var c := PackedColorArray()
	var cu := PackedFloat32Array()
	var su := func(p: Vector3, piede: Vector3, uv: Vector2, col: Color) -> void:
		v.append(p)
		u.append(uv)
		c.append(col)
		cu.append_array([piede.x, piede.y, piede.z, 0.0])
	var lingue: Array = []      # a ciuffi: una alta e due basse che si toccano. Sparse una per una sembravano coriandoli
	for i in piedi.size():
		var p: Vector3 = piedi[i]
		var h := randf_range(0.65, 1.65) * misura
		if i % 2 == 0:
			lingue.append([p, h])
			continue
		var di := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
		lingue.append([p, h * 1.15])
		lingue.append([p + di * h * 0.20, h * randf_range(0.5, 0.7)])
		lingue.append([p - di * h * 0.22, h * randf_range(0.4, 0.6)])
	for q: Array in lingue:
		var p: Vector3 = q[0]
		var h: float = q[1]
		var l := h * randf_range(0.17, 0.25)
		var col := Color(randf(), clampf(p.y / maxf(alto, 0.3), 0.0, 1.0), 0, 1)
		var g := randf() * PI
		for k in 2:      # due lame in croce
			var d := Vector3(cos(g + k * PI * 0.5), 0, sin(g + k * PI * 0.5)) * l
			# larga alla base, appoggiata a cio' che brucia: a punta anche sotto sembrava un rombo sospeso
			var pu: Array = [[p - d * 0.55, 0.0], [p + d * 0.55, 0.0], [p - d * 0.90 + Vector3(0, h * 0.34, 0), 0.34], [p + d * 0.62 + Vector3(0, h * 0.42, 0), 0.42], [p + d * 0.25 + Vector3(0, h, 0), 1.0]]
			for i: int in [0, 1, 2, 1, 3, 2, 2, 3, 4]:
				su.call(pu[i][0], p, Vector2(0, pu[i][1]), col)
	for i in sbuffi:
		var p := Vector3(randf_range(-0.4, 0.4) * misura, alto * randf_range(0.5, 0.95), randf_range(-0.4, 0.4) * misura)
		var col := Color((i + randf() * 0.5) / sbuffi, randf_range(0.2, 0.6), 0, 1)
		var pr: Array = []
		for k in 6:
			pr.append(p + Vector3(cos(TAU * k / 6.0) * randf_range(0.28, 0.44), sin(TAU * k / 6.0) * randf_range(0.24, 0.38), -sin(TAU * k / 6.0) * 0.20) * (0.7 + misura * 0.6))
		for k in 6:
			for q: Vector3 in [p, pr[k], pr[(k + 1) % 6]]:
				su.call(q, p, Vector2(1, 0.5), col)
	var ar: Array = []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_TEX_UV] = u
	ar[Mesh.ARRAY_COLOR] = c
	ar[Mesh.ARRAY_CUSTOM0] = cu
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var mi := MeshInstance3D.new()
	mi.mesh = me
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.render_priority = 1
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = dove + Vector3(StanzaViva.off(sk).x, 0.0, StanzaViva.off(sk).y)
	mi.extra_cull_margin = 60.0
	sk.vp.add_child(mi)
	return mi


# ------------------------------------------------------------------ l'erba
static func _bagnato(gm, px: Vector2) -> bool:
	var c := Vector2i((px / 16.0).floor())
	return not gm.inb(c) or str(gm.area) == "world" and gm.water[gm.idx(c)] == 1


static func erba_prende(sk: W3DSkin, c: Vector2i, gen: int, olio := false) -> void:
	var gm = sk.gm
	if erba.has(c) or erba.size() >= MAX_ERBA or not gm.inb(c):
		return
	var i: int = gm.idx(c)
	if olio and gm.water[i] == 1:
		return
	if not sk.world_on:      # dentro non c'e' erba: bruciano solo i tappeti
		if not olio and (i >= gm.room_of.size() or not gm.is_floor(c) or not gm.has_carpet(c) or gm.block.has(c)):
			return
	elif not olio and (gm.water[i] == 1 or gm.road[i] == 1 or gm.cobble[i] == 1 or gm.block.has(c) or int(gm.biome[i]) in [1, 3, 5, 6] or piove(gm)):
		return      # neve, palude, lava: niente da bruciare
	if not olio and Tracce.bruciato(Vector2(c) + Vector2(0.5, 0.5)) > 0.4:
		return
	var piedi: Array = []
	for k in 16:
		piedi.append(Vector3(randf_range(-0.6, 0.6), 0.0, randf_range(-0.6, 0.6)))
	var p := Vector2(c) + Vector2(0.5, 0.5)
	var n := _fiamme(sk, piedi, 0.3, 0.34, 1 if randf() < 0.35 else 0, Vector3(p.x - StanzaViva.off(sk).x, 0.0, p.y - StanzaViva.off(sk).y))
	erba[c] = {"n": n, "mat": n.material_override, "t": 0.0, "dura": randf_range(2.4, 4.2), "gen": gen, "passa": false}


# ------------------------------------------------------------------ il giro
static func giro(sk: W3DSkin, dt: float) -> void:
	if fuochi.is_empty() and erba.is_empty():
		_voce(sk, 0.0)
		return
	var gm = sk.gm
	if gm.state != "play":
		return
	dt = minf(dt, 0.1)
	var acqua := piove(gm)
	_danno_t -= dt
	var scotta := _danno_t <= 0.0
	if scotta:
		_danno_t = 0.4
	for i in range(fuochi.size() - 1, -1, -1):
		var f: Dictionary = fuochi[i]
		f["t"] = float(f["t"]) + dt
		var t := float(f["t"])
		var d := float(f["dura"])
		if acqua:
			f["bagno"] = float(f["bagno"]) + dt * 0.16
		var fz := clampf(t / minf(3.5, d * 0.4), 0.0, 1.0) * clampf((d + 1.6 - t) / 1.6, 0.0, 1.0) * clampf(1.0 - float(f["bagno"]), 0.0, 1.0)
		f["forza"] = fz
		(f["mat"] as ShaderMaterial).set_shader_parameter("forza", fz)
		_annerisci(f)
		if float(f["bagno"]) >= 1.0:
			_spento(i)
			continue
		var p: Vector2 = f["p"]
		var r := float(f["r"])
		if scotta and fz > 0.25:
			_scotta(sk, p, r + 0.45, 1.0)
			if randf() < 0.55:
				gm.burst((p + Vector2.from_angle(randf() * TAU) * r) * 16.0, Color(1.0, 0.42, 0.10), 2, 26.0, 0.9)
		f["passo"] = float(f["passo"]) - dt
		if float(f["passo"]) <= 0.0 and fz > 0.5:
			f["passo"] = randf_range(1.8, 3.4)
			var via := Vector2.from_angle(randf() * TAU) + Vento.DIR * 0.5 * Vento.forza      # un po' di piu' sottovento
			erba_prende(sk, Vector2i((p + via.normalized() * (r + 0.7)).floor()), int(f["gen"]) + 1)
			Tracce.segno(p + via * r * 0.5, r * 0.8 + 0.3, r * 0.6 + 0.25, via.normalized(), 3, 0.95, 260.0)
			if int(f["gen"]) < PASSI:
				for v: Dictionary in pezzi(sk, p * 16.0, (r + 1.3) * 16.0):
					if randf() < 0.45 * secco(sk, v) * (0.3 if acqua else 1.0) and attacca(sk, v, int(f["gen"]) + 1):
						break
		if t >= d and not f.has("caduto"):
			f["caduto"] = true
			if not bool(f["casa"]):
				Rottami.arso = 0.80      # cio' che resta e' carbone
				var v: Dictionary = f["v"]
				if not sk.world_on:
					StanzaViva.cede(sk, v["chunk"], true)
				elif not (gm.persist.get("broken", {}) as Dictionary).has(sk._world_prop_key(v["p"])):
					sk._crolla(v["chunk"], v["kind"], v["p"], v["mat"], v["px"])
				Rottami.arso = 0.0
				Tracce.segno(p, r + 0.35, r + 0.25, Vector2.RIGHT, 3, 1.0, 300.0)
		if t >= d + 1.6:
			_spento(i)
	for c: Vector2i in erba.keys():
		var e: Dictionary = erba[c]
		e["t"] = float(e["t"]) + dt
		var t := float(e["t"])
		var d := float(e["dura"])
		(e["mat"] as ShaderMaterial).set_shader_parameter("forza", clampf(t * 1.6, 0.0, 1.0) * clampf((d - t) * 1.4, 0.0, 1.0) * 1.0)
		var p := Vector2(c) + Vector2(0.5, 0.5)
		if scotta and t > 0.4:
			_scotta(sk, p, 0.62, 0.6)
			Tracce.segno(p, 0.62, 0.52, Vector2.from_angle(randf() * TAU), 3, clampf(t / d + 0.2, 0.0, 1.0), 180.0)
		if not bool(e["passa"]) and t > d * 0.45:
			e["passa"] = true
			for k: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1)]:
				if randf() < 0.36 - 0.045 * float(e["gen"]):      # si allarga un poco e poi si spegne da se'
					erba_prende(sk, c + k, int(e["gen"]) + 1)
			if int(e["gen"]) < PASSI * 2:
				for v: Dictionary in pezzi(sk, p * 16.0, 9.0):
					if randf() < 0.35 * secco(sk, v):
						attacca(sk, v, 1 + int(e["gen"]) / 2)
						break
		if t >= d or acqua and randf() < dt:
			if is_instance_valid(e["n"]):
				(e["n"] as Node3D).queue_free()
			erba.erase(c)
	_luci(sk)
	_voce(sk, _vicinanza(sk))


static func _scotta(sk: W3DSkin, p: Vector2, r: float, quanto: float) -> void:
	var gm = sk.gm
	var pl = gm.player
	if (pl.position / 16.0 as Vector2).distance_to(p) < r:
		pl.dot(pl.max_hp * 0.022 * quanto)
	for e in gm.enemies.duplicate():
		if is_instance_valid(e) and not e.dying and (e.position / 16.0 as Vector2).distance_to(p) < r + e.radius / 16.0:
			e.apply_status("burn", 2.0, pl.bd() * 0.4 * quanto)
			e.awake = true
			e.set_process(true)
	for cr in gm.critters.duplicate():
		if is_instance_valid(cr) and (cr.position / 16.0 as Vector2).distance_to(p) < r:
			cr.hurt(2.0, ((cr.position / 16.0 as Vector2) - p).normalized(), 40.0, false)


## annerito dal basso: lo legge lo shader degli oggetti, che non cambia nient'altro
static func _annerisci(f: Dictionary) -> void:
	var p: Vector2 = f["p"]
	var k := clampf(float(f["t"]) / float(f["dura"]) * 1.15, 0.0, 1.0) * (0.75 if bool(f["casa"]) else 1.0) * (float(f["alto"]) + 1.8)      # la quota a cui e' arrivato il nero
	for i in arsi.size():
		if absf(arsi[i].x - p.x) + absf(arsi[i].y - p.y) < 0.02:
			arsi[i].w = maxf(arsi[i].w, k)
			arsi[i].z = float(f["nero"]) * (1.0 if float(f["forza"]) > 0.05 else -1.0)      # negativo: spento, niente braci
			return
	if arsi.size() >= MAX_ARSI:
		arsi.pop_front()
	arsi.append(Vector4(p.x, p.y, float(f["nero"]), k))


static func _luci(sk: W3DSkin) -> void:
	var ord := fuochi.duplicate()
	ord.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["p"] as Vector2).distance_squared_to(sk.pos) < (b["p"] as Vector2).distance_squared_to(sk.pos))
	for i in ord.size():
		var l := ord[i]["luce"] as OmniLight3D
		var t := float(ord[i]["t"])
		l.visible = i < MAX_LUCI
		l.light_energy = float(ord[i]["forza"]) * (1.0 if sk.world_on else 0.36) * (10.0 + 1.6 * sin(t * 17.0) + 1.2 * sin(t * 29.0 + 1.0))
	var ar := PackedVector4Array(arsi)
	ar.resize(MAX_ARSI)
	sk.mat.set_shader_parameter("arsi", ar)
	sk.mat.set_shader_parameter("arsi_n", arsi.size())


static func _spento(i: int) -> void:
	var f: Dictionary = fuochi[i]
	for k: String in ["n", "luce"]:
		if is_instance_valid(f[k]):
			(f[k] as Node3D).queue_free()
	if f.has("caduto") and not bool(f["casa"]):
		for j in range(arsi.size() - 1, -1, -1):
			if Vector2(arsi[j].x, arsi[j].y).distance_to(f["p"]) < 0.02:
				arsi.remove_at(j)
	fuochi.remove_at(i)


## acqua, vapore e gelo spengono
static func spegni(px: Vector2, raggio: float, quanto := 0.55, gm = null) -> void:
	if gm != null:
		Gesti.magia(gm, px, raggio, false)
	for f: Dictionary in fuochi:
		if (f["p"] as Vector2).distance_to(px / 16.0) < raggio / 16.0 + float(f["r"]):
			f["bagno"] = float(f["bagno"]) + quanto
	for c: Vector2i in erba:
		if (Vector2(c) + Vector2(0.5, 0.5)).distance_to(px / 16.0) < raggio / 16.0:
			erba[c]["t"] = maxf(float(erba[c]["t"]), float(erba[c]["dura"]) - 0.3)


## chi da' fuoco alle case perde la fiducia del paese
static func _colpa(gm) -> void:
	var d: Dictionary = VillageMind.data(gm)
	d["incendi"] = int(d.get("incendi", 0)) + 1


## un pericolo per chi ragiona: il fuoco piu' vicino entro il raggio (px), oppure INF
static func pericolo(px: Vector2, raggio: float) -> Vector2:
	var me := raggio / 16.0
	var out := Vector2.INF
	for f: Dictionary in fuochi:
		var d := (f["p"] as Vector2).distance_to(px / 16.0) - float(f["r"])
		if d < me:
			me = d
			out = (f["p"] as Vector2) * 16.0
	return out


static func _vicinanza(sk: W3DSkin) -> float:
	var me := 0.0
	for f: Dictionary in fuochi:
		me = maxf(me, float(f["forza"]) * clampf(1.0 - (f["p"] as Vector2).distance_to(sk.pos) / 20.0, 0.0, 1.0))
	for c: Vector2i in erba:
		me = maxf(me, 0.4 * clampf(1.0 - Vector2(c).distance_to(sk.pos) / 14.0, 0.0, 1.0))
	return me


## il crepitio: uno solo, forte quanto il fuoco piu' vicino
static func _voce(sk: W3DSkin, quanto: float) -> void:
	if quanto <= 0.01:
		if _suono != null and is_instance_valid(_suono) and _suono.playing:
			_suono.stop()
		return
	if _suono == null or not is_instance_valid(_suono):
		_suono = AudioStreamPlayer.new()
		var st: AudioStream = load("res://audio/sfx/fuoco_brucia.wav")
		_suono.stream = st
		_suono.finished.connect(func() -> void:
			if is_instance_valid(_suono) and not (fuochi.is_empty() and erba.is_empty()):
				_suono.play())
		sk.gm.add_child(_suono)
	_suono.volume_db = linear_to_db(maxf(quanto * float(sk.gm.sfx_node.sfx_lin if sk.gm.sfx_node != null else 1.0), 0.0001)) - 6.0
	if not _suono.playing:
		_suono.play()


static func via(sk: W3DSkin) -> void:
	for i in range(fuochi.size() - 1, -1, -1):
		_spento(i)
	for c: Vector2i in erba:
		if is_instance_valid(erba[c]["n"]):
			(erba[c]["n"] as Node3D).queue_free()
	erba.clear()
	arsi.clear()
	if sk.mat != null:
		sk.mat.set_shader_parameter("arsi_n", 0)
	if _suono != null and is_instance_valid(_suono):
		_suono.stop()
