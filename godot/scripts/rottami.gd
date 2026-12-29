class_name Rottami
extends RefCounted
## LE COSE DEL MONDO SI ROMPONO IN PEZZI VERI (grafica nuova). Quando un oggetto cede, la sua geometria si divide nei pezzi di
## cui e' fatta (doghe, assi, conci): quelli volano, rimbalzano, si posano di piatto e restano a terra per un po', poi la
## terra se li mangia. Gli alberi cadono interi dalla parte del colpo e lasciano il ceppo. Stessa mesh, stesso materiale:
## non cambia niente nell'aspetto. Con un tetto ai pezzi in giro, i piu' vecchi se ne vanno per primi.

const MAX_PEZZI := 90
const PER_OGGETTO := 14
const TRIANGOLI := 2600      # oltre, i pezzi si fanno per vicinanza invece che per contatto (piu' svelto)
const G := 17.0
const RESTA := 45.0

static var pezzi: Array = []      # {n, v, w, h, t, fermo, su}
static var alberi: Array = []     # {n, asse, ang, w, alto, giu, t}
static var arso := 0.0            # quanto e' carbonizzato cio' che cede adesso (lo dice Incendio)
static var ms := 0.0              # quanto e' costata l'ultima rottura (prove)


static func rompi(sk: W3DSkin, chunk: Vector2i, kind: String, key_pos: Vector2) -> bool:
	var ch: Dictionary = sk.chunks.get(chunk, {})
	if not Materia.accesa or not sk.world_on or ch.is_empty() or not ch.has("o"):
		return false
	var pz: Dictionary = {}
	for q: Dictionary in ch["pieces"]:
		if str(q["kind"]) == kind and (q["p"] as Vector2).distance_to(key_pos) < 0.01:
			pz = q
			break
	if pz.is_empty():
		return false
	var t0 := Time.get_ticks_usec()
	var o: W3DBuilder = ch["o"]
	var v0 := int(pz["v0"])
	var v1 := mini(int(pz["v1"]), o.v.size())
	if v1 - v0 < 9 or v1 - v0 > 60000:
		return false
	var v := o.v.slice(v0, v1)
	var c := o.c.slice(v0, v1)
	if arso > 0.0:
		for i in c.size():
			c[i] = Color(c[i].r, c[i].g, c[i].b).lerp(Color(0.022, 0.020, 0.020), arso)
	var m := o.mats().slice(v0 * 4, v1 * 4) if o.tagged else PackedFloat32Array()
	var da: Vector2 = key_pos + StanzaViva.off(sk) - sk.pos
	var dir := da.normalized() if da.length() > 0.05 else Vector2.from_angle(randf() * TAU)
	if kind == "tree":
		_albero(sk, ch, v, c, m, key_pos, dir)
	else:
		_frantuma(sk, v, c, m, dir)
	ms = (Time.get_ticks_usec() - t0) / 1000.0
	return true


## un arredo degli interni (StanzaViva): tutta la forma, gia' nelle coordinate della stanza
static func da_forma(sk: W3DSkin, o: W3DBuilder, p: Vector2) -> void:
	var c := o.c.duplicate()
	if arso > 0.0:
		for i in c.size():
			c[i] = Color(c[i].r, c[i].g, c[i].b).lerp(Color(0.022, 0.020, 0.020), arso)
	var da := p - sk.pos
	_frantuma(sk, o.v, c, o.mats() if o.tagged else PackedFloat32Array(), da.normalized() if da.length() > 0.05 else Vector2.from_angle(randf() * TAU))


static func _mesh(sk: W3DSkin, v: PackedVector3Array, c: PackedColorArray, m: PackedFloat32Array, dove: Vector3) -> MeshInstance3D:
	var b := W3DBuilder.new()
	b.v = v
	b.c = c
	b.mt = m
	b.tagged = not m.is_empty()
	var mi := MeshInstance3D.new()
	mi.mesh = b.mesh()
	mi.material_override = sk.mat
	mi.position = dove + Vector3(StanzaViva.off(sk).x, 0.0, StanzaViva.off(sk).y)
	mi.extra_cull_margin = 60.0      # la quota del terreno la mette lo shader
	sk.vp.add_child(mi)
	return mi


# ------------------------------------------------------------------ dividere in pezzi
static func _gruppi(v: PackedVector3Array) -> PackedInt32Array:
	var n := v.size() / 3
	var di := PackedInt32Array()
	di.resize(n)
	if n > TRIANGOLI:      # grosso: ogni triangolo va col seme piu' vicino
		var semi := PackedVector3Array()
		for i in PER_OGGETTO:
			semi.append(v[(randi() % n) * 3])
		for i in n:
			var p := v[i * 3]
			var me := INF
			for k in semi.size():
				var d := p.distance_squared_to(semi[k])
				if d < me:
					me = d
					di[i] = k
		return di
	var su := PackedInt32Array()      # unione per vertici in comune
	su.resize(n)
	for i in n:
		su[i] = i
	var visti := {}
	for i in n:
		for k in 3:
			var q := Vector3i((v[i * 3 + k] * 200.0).round())
			if visti.has(q):
				var a := i
				var b: int = visti[q]
				while su[a] != a:
					su[a] = su[su[a]]
					a = su[a]
				while su[b] != b:
					su[b] = su[su[b]]
					b = su[b]
				su[a] = b
			else:
				visti[q] = i
	for i in n:
		var a := i
		while su[a] != a:
			a = su[a]
		di[i] = a
	return di


static func _frantuma(sk: W3DSkin, v: PackedVector3Array, c: PackedColorArray, m: PackedFloat32Array, dir: Vector2) -> void:
	var di := _gruppi(v)
	var gr := {}      # radice -> triangoli
	for i in di.size():
		if not gr.has(di[i]):
			gr[di[i]] = []
		(gr[di[i]] as Array).append(i)
	var lista: Array = []
	for k in gr:
		var b := AABB(v[gr[k][0] * 3], Vector3.ZERO)
		for i: int in gr[k]:
			b = b.expand(v[i * 3]).expand(v[i * 3 + 1]).expand(v[i * 3 + 2])
		lista.append([b.size.length(), b.get_center(), gr[k]])
	lista.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for i in range(PER_OGGETTO, lista.size()):      # i pezzetti restano attaccati al pezzo grande piu' vicino
		var me := 0
		for k in PER_OGGETTO:
			if (lista[k][1] as Vector3).distance_squared_to(lista[i][1]) < (lista[me][1] as Vector3).distance_squared_to(lista[i][1]):
				me = k
		(lista[me][2] as Array).append_array(lista[i][2])
	var centro := Vector3.ZERO
	for i in mini(PER_OGGETTO, lista.size()):
		centro += lista[i][1]
	centro /= mini(PER_OGGETTO, lista.size())
	for i in mini(PER_OGGETTO, lista.size()):
		var tri: Array = lista[i][2]
		var b := AABB(v[tri[0] * 3], Vector3.ZERO)
		for q: int in tri:
			b = b.expand(v[q * 3]).expand(v[q * 3 + 1]).expand(v[q * 3 + 2])
		var ce := b.get_center()
		var vv := PackedVector3Array()
		var cc := PackedColorArray()
		var mm := PackedFloat32Array()
		for q: int in tri:
			for k in 3:
				var j := q * 3 + k
				vv.append(v[j] - ce)
				cc.append(c[j])
				if not m.is_empty():
					mm.append_array(m.slice(j * 4, j * 4 + 4))
		var n := _mesh(sk, vv, cc, mm, ce)
		var fuori := Vector3(ce.x - centro.x, 0.0, ce.z - centro.z).normalized()
		var peso := clampf(b.size.length(), 0.25, 2.4)
		var sp := randf_range(1.6, 3.4) / sqrt(peso)
		var asse := 0 if b.size.x <= b.size.y and b.size.x <= b.size.z else (1 if b.size.y <= b.size.z else 2)
		pezzi.append({"n": n, "v": Vector3(dir.x, 0, dir.y) * sp * 0.9 + fuori * sp * 0.6 + Vector3(0, randf_range(1.4, 3.2) / sqrt(peso), 0),
			"w": Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 6.0 / peso, "m": b.size * 0.5, "asse": asse, "t": 0.0, "fermo": false, "resta": RESTA * randf_range(0.8, 1.2)})
	while pezzi.size() > MAX_PEZZI:
		var via: Dictionary = pezzi.pop_front()
		if is_instance_valid(via["n"]):
			(via["n"] as Node3D).queue_free()


static func _albero(sk: W3DSkin, ch: Dictionary, v: PackedVector3Array, c: PackedColorArray, m: PackedFloat32Array, key_pos: Vector2, dir: Vector2) -> void:
	var piede := Vector3(key_pos.x, 0.0, key_pos.y)
	var alto := 0.0
	var ra := 0.16
	var tinta := Color(0.10, 0.07, 0.05)
	var vv := PackedVector3Array()
	vv.resize(v.size())
	for i in v.size():
		vv[i] = v[i] - piede
		alto = maxf(alto, v[i].y)
		if vv[i].y > 0.35 and vv[i].y < 0.9:
			var l := Vector2(vv[i].x, vv[i].z).length()
			if l < 0.55 and l > ra:
				ra = l
				tinta = c[i]
	var n := _mesh(sk, vv, c, m, piede)
	alberi.append({"n": n, "asse": Vector3(dir.y, 0.0, -dir.x).normalized(), "ang": 0.03, "w": 0.05, "alto": alto, "giu": false, "t": 0.0, "dir": dir, "p": key_pos + StanzaViva.off(sk), "tinta": c[c.size() / 2]})
	# il ceppo resta, col legno vivo spaccato in cima
	var b := W3DBuilder.new()
	b.mat = W3DBuilder.M_WOOD
	var g := randf() * TAU
	for i in 7:
		var a0 := g + TAU * i / 7.0
		var a1 := g + TAU * (i + 1) / 7.0
		var p0 := Vector3(cos(a0), 0, sin(a0))
		var p1 := Vector3(cos(a1), 0, sin(a1))
		var h0 := 0.34 + 0.16 * sin(i * 2.3)
		var h1 := 0.34 + 0.16 * sin((i + 1) % 7 * 2.3)
		b.quad(piede + p0 * ra * 1.25 - Vector3(0, 0.1, 0), piede + p1 * ra * 1.25 - Vector3(0, 0.1, 0), piede + p1 * ra + Vector3(0, h1, 0), piede + p0 * ra + Vector3(0, h0, 0), Color(tinta.r, tinta.g, tinta.b) * 0.9)
		b.tri(piede + p0 * ra + Vector3(0, h0, 0), piede + p1 * ra + Vector3(0, h1, 0), piede + Vector3(0, 0.26, 0), Color(0.20, 0.145, 0.09))
	var ce := MeshInstance3D.new()
	ce.mesh = b.mesh()
	ce.material_override = sk.mat
	(ch["node"] as Node3D).add_child(ce)


# ------------------------------------------------------------------ il moto
static var _corre := 0.0      # celle al secondo dell'eroe
static var _era := Vector2.ZERO


static func giro(sk: W3DSkin, dt: float) -> void:
	dt = minf(dt, 0.05)
	_corre = sk.pos.distance_to(_era) / maxf(dt, 0.001)
	_era = sk.pos
	for i in range(pezzi.size() - 1, -1, -1):
		var d: Dictionary = pezzi[i]
		if not is_instance_valid(d["n"]):
			pezzi.remove_at(i)
			continue
		var n := d["n"] as Node3D
		d["t"] = float(d["t"]) + dt
		if d["fermo"]:
			if float(d["t"]) > float(d["resta"]):      # la terra se li mangia, piano
				n.position.y -= dt * 0.10
				if float(d["t"]) > float(d["resta"]) + 6.0:
					n.queue_free()
					pezzi.remove_at(i)
			elif Vector2(n.position.x, n.position.z).distance_to(sk.pos) < 0.55 and (d["m"] as Vector3).length() < 0.6 and _corre > 1.2:
				var vi := (Vector2(n.position.x, n.position.z) - sk.pos).normalized() * 1.8      # si scalciano camminandoci dentro
				d["v"] = Vector3(vi.x, 0.9, vi.y)
				d["w"] = Vector3(randf_range(-3, 3), randf_range(-3, 3), randf_range(-3, 3))
				d["fermo"] = false
			continue
		var v: Vector3 = d["v"]
		var w: Vector3 = d["w"]
		v.y -= G * dt
		n.position += v * dt
		if not sk.world_on and not sk.gm.is_floor(Vector2i(floori(n.position.x), floori(n.position.z))):      # dentro ci sono i muri
			n.position -= Vector3(v.x, 0.0, v.z) * dt
			v = Vector3(-v.x * 0.35, v.y, -v.z * 0.35)
		if w.length() > 0.01:
			n.basis = Basis(w.normalized(), w.length() * dt) * n.basis
		var me: Vector3 = d["m"]
		var bb := n.basis.orthonormalized()
		var h := absf(bb.x.y) * me.x + absf(bb.y.y) * me.y + absf(bb.z.y) * me.z      # quanto sporge in giu' da com'e' girato
		if n.position.y < h * 0.92:
			n.position.y = h * 0.92
			if v.y < -2.2 and me.length() > 0.35:
				Tracce.botta(Vector2(n.position.x, n.position.z), minf(me.length() * 0.5, 0.45))
			v = Vector3(v.x * 0.62, -v.y * 0.24 if v.y < -1.2 else 0.0, v.z * 0.62)
			w *= 0.55
			# si corica sulla faccia larga
			var su: Vector3 = [bb.x, bb.y, bb.z][d["asse"]]
			var vuole := Vector3.UP if su.y >= 0.0 else Vector3.DOWN
			var ax := su.cross(vuole)
			if ax.length() > 0.02:
				n.basis = (Basis(ax.normalized(), minf(su.angle_to(vuole), dt * 9.0)) * n.basis).orthonormalized()
			elif v.length() < 0.35:
				d["fermo"] = true
				d["t"] = 0.0
		d["v"] = v
		d["w"] = w
	for i in range(alberi.size() - 1, -1, -1):
		var d: Dictionary = alberi[i]
		if not is_instance_valid(d["n"]):
			alberi.remove_at(i)
			continue
		var n := d["n"] as Node3D
		d["t"] = float(d["t"]) + dt
		if not d["giu"]:
			d["w"] = float(d["w"]) + sin(minf(float(d["ang"]) + 0.05, 1.5)) * 5.2 * dt * clampf(6.0 / maxf(float(d["alto"]), 2.0), 0.6, 1.4)
			d["ang"] = float(d["ang"]) + float(d["w"]) * dt
			if float(d["ang"]) >= 1.44:
				d["ang"] = 1.44
				if float(d["w"]) > 0.7:
					_schianto(sk, d)
				d["w"] = -float(d["w"]) * 0.16
				if absf(float(d["w"])) < 0.12:
					d["giu"] = true
					d["t"] = 0.0
			n.basis = Basis(d["asse"], float(d["ang"]))
		elif float(d["t"]) > 28.0:
			n.position.y -= dt * 0.16
			if float(d["t"]) > 40.0:
				n.queue_free()
				alberi.remove_at(i)


static func _schianto(sk: W3DSkin, d: Dictionary) -> void:
	var dir: Vector2 = d["dir"]
	var p: Vector2 = d["p"]
	var alto: float = d["alto"]
	for k in 5:
		var q := p + dir * alto * (0.2 + 0.18 * k)
		Tracce.botta(q, 0.30 + 0.10 * k)
		if k > 1:
			var t: Color = d["tinta"]
			sk.gm.burst(q * 16.0, Color(t.r, t.g, t.b).lightened(0.1), 10, 46.0, 0.7)
	sk.gm.snd2("urto_legno", "kill")
	VillageMind.disastro(p * 16.0, 150.0)
	if p.distance_to(sk.pos) < 14.0:
		sk.gm.shake(3.5)


static func via() -> void:
	for l: Array in [pezzi, alberi]:
		for d: Dictionary in l:
			if is_instance_valid(d["n"]):
				(d["n"] as Node3D).queue_free()
		l.clear()
