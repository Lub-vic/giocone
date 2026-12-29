class_name Corvi
extends RefCounted
## I corvi posati sugli oggetti del mondo (forche, cartelli, pozzi, spaventapasseri): si guardano attorno, saltellano, e se ci si
## avvicina volano via gracchiando, quelli vicini uno dietro l'altro. Dove stanno lo dice la scena dell'oggetto (meta "corvi").

const PAURA := 4.6
const NERO := Color(0.034, 0.033, 0.042)

static var _corpo: ArrayMesh = null
static var _ala: Array = []
static var vivi: Array = []      # {n, a0, a1, stato, t, v, gi, vuole}
static var _voce := 0.0


static func _forme() -> void:
	const F := preload("res://scripts/piazzetta_forme.gd")
	var f: RefCounted = F.new()
	f.palo(Vector3(0, 0.10, -0.14), Vector3(0, 0.20, 0.08), 0.060, 0.092, 6, NERO)
	f.palo(Vector3(0, 0.20, 0.04), Vector3(0, 0.31, 0.11), 0.078, 0.052, 6, NERO * 1.1)
	f.palo(Vector3(0, 0.285, 0.13), Vector3(0, 0.255, 0.26), 0.030, 0.004, 4, Color(0.060, 0.054, 0.052))
	f.palo(Vector3(0, 0.12, -0.12), Vector3(0, 0.05, -0.38), 0.056, 0.036, 4, NERO * 0.9)
	for e: float in [-1.0, 1.0]:
		f.palo(Vector3(e * 0.035, 0.10, 0.0), Vector3(e * 0.040, -0.01, 0.02), 0.012, 0.010, 3, Color(0.05, 0.045, 0.045))
	_corpo = _fai(f)
	for e: float in [-1.0, 1.0]:      # l'ala aperta: due piani a spigolo e le remiganti a punta
		var g: RefCounted = F.new()
		var r := Vector3(0, 0, 0.07)
		var r2 := Vector3(0, 0, -0.12)
		var gom := Vector3(e * 0.26, 0.03, 0.10)
		var gom2 := Vector3(e * 0.24, 0.02, -0.16)
		for giu: float in [-1.0, 1.0]:
			g.faccia(PackedVector3Array([r, gom, gom2, r2]), Vector3(e * 0.12, giu, 0), Vector3.RIGHT, NERO * 1.15)
			for k in 4:
				var a := gom.lerp(gom2, k / 4.0)
				var b := gom.lerp(gom2, (k + 1) / 4.0)
				g.faccia(PackedVector3Array([a, Vector3(e * (0.60 - k * 0.055), 0.0, 0.02 - k * 0.09), b]), Vector3(e * 0.3, giu, 0), Vector3.RIGHT, NERO)
		_ala.append(_fai(g))


static func _fai(f: RefCounted) -> ArrayMesh:
	var b := W3DBuilder.new()
	b.v = f.v
	b.c = f.c
	b.tagged = true
	var m := PackedFloat32Array()
	m.resize((f.v as PackedVector3Array).size() * 4)
	for i in range(3, m.size(), 4):
		m[i] = 7.0
	b.mt = m
	return b.mesh()


static func _nasce(sk: W3DSkin, nodo: Node3D, p: Vector3, a: float) -> void:
	if _corpo == null:
		_forme()
	var n := Node3D.new()
	n.position = p
	n.rotation.y = a
	n.scale = Vector3.ONE * 1.35
	var d := {"n": n, "stato": 0, "t": randf() * 3.0, "v": Vector3.ZERO, "vuole": a, "ali": []}
	for i in 3:
		var mi := MeshInstance3D.new()
		mi.mesh = _corpo if i == 0 else _ala[i - 1]
		mi.material_override = sk.mat
		mi.extra_cull_margin = 60.0
		n.add_child(mi)
		if i > 0:
			mi.position = Vector3(-0.05 if i == 1 else 0.05, 0.19, 0.0)
			mi.visible = false
			(d["ali"] as Array).append(mi)
	nodo.add_child(n)
	vivi.append(d)


static func giro(sk: W3DSkin, dt: float) -> void:
	_voce -= dt
	for k in sk.chunks:      # i blocchi appena arrivati
		var ch: Dictionary = sk.chunks[k]
		if ch.has("corvi_messi"):
			continue
		ch["corvi_messi"] = true
		var o: Variant = ch.get("o")
		if o is W3DBuilder and is_instance_valid(ch.get("node")):
			for c: Array in (o as W3DBuilder).corvi:
				if c.size() > 2:
					Vita.gira(ch["node"], c[0], c[1], c[2])
				else:
					_nasce(sk, ch["node"], c[0], c[1])
			Gesti.arriva(sk, k, ch)
	for i in range(vivi.size() - 1, -1, -1):
		var d: Dictionary = vivi[i]
		if not is_instance_valid(d["n"]) or (d["n"] as Node3D).is_queued_for_deletion():
			vivi.remove_at(i)
			continue
		var n := d["n"] as Node3D
		d["t"] = float(d["t"]) - dt
		var q := Vector2(n.position.x, n.position.z) + sk.world_off
		var dist := q.distance_to(sk.pos)
		if int(d["stato"]) == 0:
			if dist > 26.0:
				continue
			n.rotation.y = lerp_angle(n.rotation.y, float(d["vuole"]), minf(dt * 14.0, 1.0))      # a scatti, come fanno
			if float(d["t"]) <= 0.0:
				d["t"] = randf_range(0.5, 3.2)
				d["vuole"] = n.rotation.y + randf_range(-0.9, 0.9)
			if dist < PAURA:
				_spaventa(sk, d, q)
		elif int(d["stato"]) == 1:      # l'attimo prima: si volta
			if float(d["t"]) <= 0.0:
				d["stato"] = 2
				d["t"] = 6.0
				for a: Node3D in d["ali"]:
					a.visible = true
				if _voce <= 0.0:
					_voce = 0.45
					sk.gm.snd("corvo_%d" % randi_range(1, 4))
		else:
			var v: Vector3 = d["v"]
			v = v.move_toward(Vector3(v.x, 1.0, v.z).normalized() * 6.4, dt * 3.0)
			v += Vector3(-v.z, 0, v.x) * dt * float(d["piega"])
			d["v"] = v
			n.position += v * dt
			n.rotation.y = lerp_angle(n.rotation.y, atan2(v.x, v.z), minf(dt * 8.0, 1.0))
			var b := sin((6.0 - float(d["t"])) * 27.0)
			for e in 2:
				(d["ali"][e] as Node3D).rotation.z = (-1.0 if e == 0 else 1.0) * (b * 0.85 + 0.15)
			if float(d["t"]) <= 0.0 or dist > 34.0:
				n.queue_free()
				vivi.remove_at(i)


static func _spaventa(sk: W3DSkin, d: Dictionary, q: Vector2) -> void:
	var via := (q - sk.pos).normalized().rotated(randf_range(-0.6, 0.6))
	d["stato"] = 1
	d["t"] = randf_range(0.02, 0.16)
	d["vuole"] = atan2(via.x, via.y)
	d["v"] = Vector3(via.x * 3.2, 3.4, via.y * 3.2)
	d["piega"] = randf_range(-0.7, 0.7)
	for x: Dictionary in vivi:      # la paura si attacca
		if int(x["stato"]) == 0 and is_instance_valid(x["n"]) and (x["n"] as Node3D).position.distance_to((d["n"] as Node3D).position) < 6.0:
			x["stato"] = 1
			x["t"] = randf_range(0.15, 0.6)
			var vv := via.rotated(randf_range(-0.8, 0.8))
			x["v"] = Vector3(vv.x * 3.2, 3.4, vv.y * 3.2)
			x["piega"] = randf_range(-0.7, 0.7)
