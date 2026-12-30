class_name SorpreseViandante
extends RefCounted
## Come si muove il viandante (evento a sorpresa): passo lungo e legato, il peso che si sposta da una zampa all'altra, il corpo che
## affonda a ogni appoggio, e tutto cio' che gli pende addosso (croci, campana, brandelli, coda) che oscilla con un pendolo vero.

const RITMO := 0.78         # ogni quanto parte una zampa
const VELOCITA := 1.55
const CORDE := [[Vector3(0.75, 0.2, 1.9), 2.6], [Vector3(-0.8, 0.2, -0.7), 3.1], [Vector3(0.5, 0.1, -2.3), 2.1]]
const GANCIO := Vector3(0, 1.2, 0.35)       # dove pende la campana
const NUCA := Vector3(0, 0.12, 4.98)
const CODA := Vector3(0, 0.85, -3.1)
const GRAVITA := 9.8


static func nasce(s: Sorpresa) -> void:
	var st: Dictionary = s.stato
	st["corpo"] = s.pezzo("viandante", s.p, s.dir, 12.0, 0.0, s.volo)
	st["testa"] = s.pezzo("viandante_testa", s.p, s.dir, 12.0, 0.0, s.volo)
	st["coda"] = s.pezzo("viandante_coda", s.p, s.dir, 12.0, 0.0, s.volo)
	st["zampe"] = []
	for i in 4:
		var off := Vector2(2.6 if i < 2 else -2.6, 2.3 if i % 2 else -2.3)
		(st["zampe"] as Array).append({"a": s.pezzo("coscia", s.p, s.dir, 0.0, 0.0, s.volo), "b": s.pezzo("stinco", s.p, s.dir, 0.0, 0.0, s.volo), "c": s.pezzo("piede", s.p, s.dir, 0.0, 0.0, s.volo),
			"off": off, "giu": s._zampa0(s.p + s.dir * (-24.0 + off.x) + s.lato() * off.y), "da": Vector2.ZERO, "k": 1.0, "su": 0.0, "h": 2.6, "T": 1.25})
	# cio' che pende: aggancio sul corpo, lunghezze dei tratti, un nodo per tratto
	var pende: Array = []
	for r: Array in CORDE:
		pende.append({"da": r[0], "l": [float(r[1]) * 0.5, float(r[1]) * 0.5, 0.70], "aria": 0.5, "croce": true,
			"n": [s.pezzo("viandante_corda", s.p, s.dir, 0.0, 0.0, s.volo), s.pezzo("viandante_corda", s.p, s.dir, 0.0, 0.0, s.volo), s.pezzo("viandante_croce", s.p, s.dir, 0.0, 0.0, s.volo)]})
	pende.append({"da": GANCIO, "l": [1.5], "aria": 0.05, "n": [s.pezzo("viandante_campana", s.p, s.dir, 0.0, 0.0, s.volo)]})
	for i in 14:
		var b := SorpreseForme.brandello(i)
		pende.append({"da": b[0], "l": [float(b[1])], "aria": 1.3, "n": [s.pezzo("viandante_brandello_%d" % i, s.p, s.dir, 0.0, 0.0, s.volo)]})
	st["pende"] = pende
	st["s"] = -24.0
	st["turno"] = 0
	st["w"] = 0.0
	for k: String in ["lat", "rollio", "becco", "affonda"]:      # molle: valore e velocita'
		st[k] = 0.0
		st["v_" + k] = 0.0


static func passo(s: Sorpresa, dt: float) -> void:
	var st: Dictionary = s.stato
	var sk := s.sk
	st["s"] = float(st["s"]) + dt * VELOCITA * (1.0 + 0.16 * sin(TAU * (1.0 - float(st["w"]) / RITMO)))      # ogni passo lo spinge avanti
	var c := s.p + s.dir * float(st["s"])
	_zampe(s, dt)
	# il peso: verso le zampe che toccano terra
	var peso := Vector2.ZERO
	var tot := 0.0
	for z: Dictionary in st["zampe"]:
		var carico := 1.0 - 0.9 * float(z["su"])
		peso += (z["off"] as Vector2) * carico
		tot += carico
	peso /= maxf(tot, 0.1)
	_molla(st, "lat", peso.y * 0.55, 3.2, 0.75, dt)
	_molla(st, "rollio", peso.y * 0.075, 3.0, 0.60, dt)
	_molla(st, "becco", peso.x * 0.040, 3.0, 0.60, dt)
	_molla(st, "affonda", 0.0, 4.2, 0.50, dt)
	# sopra i tetti si raddrizza sulle zampe: guarda avanti e sale senza strappi
	st["guardo"] = float(st.get("guardo", 0.0)) - dt
	if float(st["guardo"]) <= 0.0:      # dieci volte al secondo basta: la molla fa il resto
		st["guardo"] = 0.1
		var su1 := sk.elev_at(c.x, c.y) + 9.0
		for a: float in [-3.0, 0.0, 3.0, 6.0, 8.5]:
			su1 = maxf(su1, s.quota_volo(c + s.dir * a, 3.0, 2.7))
		st["su0"] = su1
	var su0: float = st["su0"]
	if not st.has("alto"):
		st["alto"] = su0
		st["v_alto"] = 0.0
	_molla(st, "alto", su0, 2.2, 1.0, dt)
	var alto := float(st["alto"]) + float(st["affonda"]) + 0.12 * sin(s.t * 1.1)
	var c2 := c + s.lato() * float(st["lat"])
	var dritto := Basis(Vector3.UP, Sorpresa.gira(s.dir))
	var asse := dritto.inverse() * Vector3(s.lato().x, 0, s.lato().y)      # il lato delle zampe, visto dal corpo
	var corpo := Transform3D(dritto * Basis(Vector3.RIGHT, float(st["becco"]) + 0.015 * sin(s.t * 0.9)) * Basis(Vector3.BACK, -float(st["rollio"]) * asse.x), Vector3(c2.x, alto, c2.y))
	(st["corpo"] as Node3D).transform = corpo
	# la testa pesa: resta indietro, ciondola e guarda attorno
	var testa := Basis(Vector3.UP, 0.17 * sin(s.t * 0.47) + 0.06 * sin(s.t * 1.21)) * Basis(Vector3.RIGHT, 0.72 - float(st["becco"]) * 1.2 - float(st["v_affonda"]) * 0.07 + 0.05 * sin(s.t * 1.0 - 0.8)) * Basis(Vector3.BACK, float(st["rollio"]) * asse.x * 0.8)
	(st["testa"] as Node3D).transform = corpo * Transform3D(testa, NUCA)
	(st["coda"] as Node3D).transform = corpo * Transform3D(Basis(Vector3.UP, 0.20 * sin(s.t * 1.05) - float(st["v_lat"]) * asse.x * 0.25) * Basis(Vector3.RIGHT, 0.07 * sin(s.t * 1.6 + 1.0) + float(st["v_affonda"]) * 0.05), CODA)
	for z: Dictionary in st["zampe"]:
		_gamba(s, z, corpo, dritto)
	_pendoli(s, corpo, dt)


## le zampe partono una alla volta, in diagonale, e la successiva stacca prima che la precedente sia giu'
static func _zampe(s: Sorpresa, dt: float) -> void:
	var st: Dictionary = s.stato
	st["w"] = float(st["w"]) - dt
	if float(st["w"]) <= 0.0:
		st["w"] = float(st["w"]) + RITMO
		var z: Dictionary = (st["zampe"] as Array)[[0, 3, 1, 2][int(st["turno"]) % 4]]
		st["turno"] = int(st["turno"]) + 1
		var off: Vector2 = z["off"]
		var li := s._appoggio(s.p + s.dir * (float(st["s"]) + off.x + 3.4) + s.lato() * (off.y + s.rng.randf_range(-0.3, 0.3)))
		if li != Vector2.INF:
			z["da"] = z["giu"]
			z["giu"] = li
			z["k"] = 0.0
			var h := 1.1      # scavalca quello che c'e' in mezzo
			for i in 7:
				h = maxf(h, Ingombri.alto(s.sk, (z["da"] as Vector2).lerp(li, i / 6.0), 0.9))
			z["h"] = minf(h, 9.0) + 1.5
			z["T"] = 1.25 + 0.06 * float(z["h"])
	for z: Dictionary in st["zampe"]:
		var prima: float = z["k"]
		z["k"] = minf(prima + dt / float(z["T"]), 1.0)
		var k: float = z["k"]
		z["su"] = smoothstep(0.0, 0.42, k) * (1.0 - smoothstep(0.55, 1.0, k))      # si stacca piano, scavalca, si posa piano
		if prima < 1.0 and k >= 1.0:
			st["v_affonda"] = float(st["v_affonda"]) - 0.85
			_tocca(s, z["giu"])


static func _tocca(s: Sorpresa, q: Vector2) -> void:
	var m = s.m
	m.snd2("viandante_passo", "slam")
	m.shake(clampf(4.2 - q.distance_to(s.eroe()) * 0.22, 0.3, 3.0))
	m.burst(q * 16.0, Color(0.15, 0.13, 0.11), 14, 60.0, 0.8)
	for e in m.enemies.duplicate():
		if is_instance_valid(e) and not e.is_boss and (e.position / 16.0).distance_to(q) < 1.3:
			e.hurt(e.max_hp * 1.5, Vector2.UP, 100.0, true)
			s._morte(e)
	if s.eroe().distance_to(q) < 0.9:
		m.player.hurt(m.player.max_hp * 0.25, (s.eroe() - q).normalized())


static func _gamba(s: Sorpresa, z: Dictionary, corpo: Transform3D, dritto: Basis) -> void:
	var o: Vector2 = z["off"]
	var k: float = z["k"]
	var su: float = z["su"]
	var q: Vector2 = z["giu"] if k >= 1.0 else (z["da"] as Vector2).lerp(z["giu"], smoothstep(0.08, 0.94, k))
	var l2 := s.lato()
	var fianco := Vector3(s.dir.x, 0, s.dir.y) * o.x * 0.55 + Vector3(l2.x, 0, l2.y) * o.y * 0.45
	var anca := corpo * (dritto.inverse() * fianco + Vector3(0, 0.6, 0))      # l'anca segue il corpo che si inclina
	var piede := Vector3(q.x, s.sk.elev_at(q.x, q.y) + su * float(z["h"]), q.y)
	var fuori := s.dir * signf(o.x) + l2 * signf(o.y) * 1.9
	var ginocchio := anca.lerp(piede, 0.46) + Vector3(fuori.x, 1.5 + su * minf(float(z["h"]), 4.0) * 0.35, fuori.y)
	Sorpresa._osso(z["a"], anca, ginocchio)
	Sorpresa._osso(z["b"], ginocchio, piede + Vector3(0, 0.30, 0))
	var pie := z["c"] as Node3D      # alzandosi le dita pendono, poi si riaprono sulla terra
	pie.position = piede
	pie.rotation = Vector3(0.65 * su, Sorpresa.gira(s.dir), 0)


# ------------------------------------------------------------------ cio' che pende
static func _pendoli(s: Sorpresa, corpo: Transform3D, dt: float) -> void:
	var giri := clampi(ceili(dt / 0.012), 1, 9)
	var h := dt / giri
	var avanti := Vector3(s.dir.x, 0, s.dir.y)
	var n := 0
	for d: Dictionary in s.stato["pende"]:
		n += 1
		var ora: Vector3 = corpo * (d["da"] as Vector3)
		var l: Array = d["l"]
		if not d.has("p"):      # appena nato: pende dritto
			var p0 := PackedVector3Array()
			var y := 0.0
			for x: float in l:
				y += x
				p0.append(ora - Vector3(0, y, 0))
			d["p"] = p0
			var v0 := PackedVector3Array()
			v0.resize(l.size())
			d["v"] = v0
			d["prima"] = ora
		var p: PackedVector3Array = d["p"]
		var v: PackedVector3Array = d["v"]
		var prima: Vector3 = d["prima"]
		var tetto: float = d.get("tetto", -INF)
		d["guardo"] = float(d.get("guardo", n * 0.03)) - dt
		if d.has("croce") and float(d["guardo"]) <= 0.0:      # una croce che incontra un tetto ci striscia sopra
			d["guardo"] = 0.1
			var q := p[1]
			tetto = s.quota_volo(Vector2(q.x, q.z), 0.3, 0.75)
			if tetto - q.y > 2.0:
				tetto = -INF
			d["tetto"] = tetto
		var smorza := exp(-0.55 * h)
		for g in giri:
			var su := prima.lerp(ora, float(g + 1) / giri)
			var tt := s.t + g * h
			var vento := (avanti * sin(tt * 0.9 + n * 1.7) + Vector3(-avanti.z, 0, avanti.x) * sin(tt * 1.3 + n * 2.3)) * float(d["aria"])
			var vecchi := p.duplicate()
			for i in p.size():
				v[i] = (v[i] + (Vector3(0, -GRAVITA, 0) + vento) * h) * smorza
				p[i] += v[i] * h
			for giro in (4 if p.size() > 1 else 1):
				var capo := su
				for i in p.size():
					var via := p[i] - capo
					var fuori := via.normalized() * (via.length() - float(l[i]))
					if i == 0:
						p[i] -= fuori
					else:
						p[i] -= fuori * 0.5
						p[i - 1] += fuori * 0.5
					capo = p[i]
			var capo2 := su      # alla fine le lunghezze tornano esatte: la corda non si allunga
			for i in p.size():
				p[i] = capo2 + (p[i] - capo2).normalized() * float(l[i])
				capo2 = p[i]
				v[i] = (p[i] - vecchi[i]) / maxf(h, 0.0001)
			if tetto > -INF and p[1].y < tetto:
				v[1] += Vector3(0, minf((tetto - p[1].y) * 60.0, 30.0) * h, 0)
		d["p"] = p
		d["v"] = v
		d["prima"] = ora
		var capo3 := ora
		for i in p.size():
			var nodo: Node3D = d["n"][i]
			if d.has("croce") and i < 2:
				Sorpresa._osso(nodo, capo3, p[i])
			else:
				var y := (capo3 - p[i]).normalized()
				var guarda := avanti.rotated(Vector3.UP, 0.5 * sin(s.t * 0.7 + n * 2.1)) if d.has("croce") else avanti      # la croce si avvita piano sulla corda
				var x := y.cross(guarda).normalized()
				nodo.transform = Transform3D(Basis(x, y, x.cross(y)), capo3)
			capo3 = p[i]


## molla smorzata: arriva al valore voluto senza partenze ne' fermate secche
static func _molla(st: Dictionary, k: String, meta: float, forza: float, freno: float, dt: float) -> void:
	var giri := clampi(ceili(dt / 0.02), 1, 6)
	var h := dt / giri
	var x: float = st[k]
	var v: float = st["v_" + k]
	for i in giri:
		v += ((meta - x) * forza * forza - 2.0 * freno * forza * v) * h
		x += v * h
	st[k] = x
	st["v_" + k] = v
