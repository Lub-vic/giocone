extends "res://scripts/fabbrica_personaggi.gd"
## Le figure inquietanti (opzione FIGURE INQUIETANTI del menu debug), per i modelli "umano" ed "eroe": forme piu
## tonde, orbite nere con un puntino di luce, testa storta e (solo gli umani) la stortura di FORME. Le scene vanno in
## scenes/personaggi/inquieti e le costruisce inquieti_costruisci.gd. La luce tagliata e' negli shader (disegno_inquieto).


## la stortura di ognuno: curva = schiena in avanti, gobba, braccia = allungamento, collo = testa protesa,
## sbieco = di lato, w = larghezza, alto = busto stirato, naso, mento, tronco = [orlo, pancia, spalle].
## Chi non e nella tabella ne ha una sua, sempre la stessa, sorteggiata dal nome. Kilgore non si tocca.
const FORME := {
	"contadina": {"curva": 0.2, "gobba": 0.07, "braccia": 1.45, "collo": 0.08, "sbieco": 0.06, "w": 0.8, "naso": "storto", "mento": true, "piani": "scarna"},
	"anziano": {"curva": 0.24, "gobba": 0.12, "braccia": 1.4, "collo": 0.07, "sbieco": -0.04, "w": 0.82, "naso": "adunco", "piani": "scarna"},
	"monaco": {"curva": 0.14, "gobba": 0.04, "braccia": 1.7, "collo": 0.07, "sbieco": -0.1, "w": 0.7, "alto": 1.2, "naso": "niente", "piani": "lunga"},
	"ghoul": {"curva": 0.55, "gobba": 0.2, "braccia": 1.9, "collo": 0.14, "sbieco": -0.1, "w": 0.95, "naso": "niente", "piani": "scarna", "tronco_orlo": 0.8, "tronco_pancia": 0.85, "tronco_spalle": 1.3, "alto": 1.1},
	"zombi": {"curva": 0.3, "gobba": 0.12, "braccia": 1.55, "collo": 0.13, "sbieco": 0.09, "w": 1.1, "naso": "niente", "piani": "zombi", "occhio_sx": 1.6, "occhio_dx": 1.1, "luce": 0.55},
	"ogre": {"curva": 0.18, "gobba": 0.14, "braccia": 1.65, "collo": 0.1, "sbieco": 0.07, "w": 1.5, "piani": "pesante", "naso": "patata", "tronco_orlo": 0.58, "tronco_pancia": 0.72, "tronco_spalle": 1.75},
}
const NASI := ["adunco", "patata", "storto", "schiacciato", "niente"]
## le regolazioni fatte nel laboratorio delle figure inquietanti (Laboratorio_Inquieti.bat)
const REGOLAZIONI := "res://data/inquieti.json"
## i valori di chi non dice niente
const PIANA := {"curva": 0.0, "gobba": 0.0, "braccia": 1.0, "collo": 0.0, "sbieco": 0.0, "alto": 1.0, "naso": "niente", "mento": false,
	"testa_avanti": 0.14, "testa_storta": 0.2, "occhio_sx": 2.1, "occhio_dx": 1.5, "luce": 1.0,
	"tronco_orlo": 1.0, "tronco_pancia": 1.0, "tronco_spalle": 1.0}
var chi := ""
var forma := {}
var prova = null          # il laboratorio: valori non ancora salvati, al posto di quelli del file


static func regolazioni() -> Dictionary:
	if not FileAccess.file_exists(REGOLAZIONI):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(REGOLAZIONI))
	return d if d is Dictionary else {}


## la forma di serie di una figura, senza le regolazioni del laboratorio
func di_serie(p: Dictionary) -> Dictionary:
	var out := PIANA.duplicate()
	out["w"] = float(p.get("w", 1.0))
	if FORME.has(chi):
		out.merge(FORME[chi], true)
		return out
	var r := RandomNumberGenerator.new()
	r.seed = hash(chi)
	var rigido := str(p.get("testa", "tonda")) == "elmo"      # sotto la corazza si piega meno
	var k := 0.5 if rigido else 1.0
	out.merge({"curva": r.randf_range(0.06, 0.22) * k, "gobba": r.randf_range(0.0, 0.11) * k, "braccia": r.randf_range(1.2, 1.6),
		"collo": r.randf_range(0.02, 0.08) * k, "sbieco": r.randf_range(-0.08, 0.08), "w": float(p.get("w", 1.0)) * r.randf_range(0.84, 1.06),
		"naso": NASI[r.randi() % NASI.size()], "mento": r.randf() < 0.35}, true)
	if str(p.get("testa", "tonda")) == "tonda" and not p.has("cappuccio"):
		out["piani"] = TIPI_TESTA[r.randi() % TIPI_TESTA.size()]
	# il corpo: spalle, pancia e orlo diversi per ognuno (ognuno ha il suo, sempre lo stesso)
	out["tronco_orlo"] = r.randf_range(0.8, 1.25)
	out["tronco_pancia"] = r.randf_range(0.8, 1.3)
	out["tronco_spalle"] = r.randf_range(0.85, 1.35)
	out["alto"] = r.randf_range(0.96, 1.14)
	return out


func _forma(p: Dictionary) -> Dictionary:
	var out := di_serie(p)
	var mie: Variant = prova if prova != null else regolazioni().get(chi, {})
	out.merge(mie, true)
	return out


## costruisce e salva la scena che usa il gioco (scenes/personaggi/inquieti/<nome>.tscn)
func salva_inquieta(nm: String, base: String, prm: Dictionary) -> int:
	var dir := DIR + "inquieti/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var root := costruisci(nm, base, prm)
	var ps := PackedScene.new()
	ps.pack(root)
	var err := ResourceSaver.save(ps, dir + nm + ".tscn")
	root.free()
	return err


# piu' anelli e piu' lati, stesse misure
func lo(pts: Array, r: Array, sides: int, sq := Vector2.ONE, drop: Array = [], cap := true, tw := 0.0) -> ArrayMesh:
	var lati := maxi(sides * 2, 8)
	var d2: Array = []
	if not drop.is_empty():
		for k in lati:
			d2.append(drop[(k * sides / lati) % drop.size()])
	if pts.size() == 3 and drop.size() == 5 and not forma.is_empty():
		r = [r[0] * float(forma["tronco_orlo"]), r[1] * float(forma["tronco_pancia"]), r[2] * float(forma["tronco_spalle"])]
	if pts.size() < 3 or r.min() <= 0.0:
		return loft(pts, r, lati, sq, d2, cap, tw)
	var p2: Array = []
	var r2: Array = []
	var n := pts.size() - 1
	for i in n:
		for k in 3:
			var t := k / 3.0
			p2.append((pts[i] as Vector3).cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, n)], t))
			r2.append(maxf(0.0, cubic_interpolate(float(r[i]), float(r[i + 1]), float(r[maxi(i - 1, 0)]), float(r[mini(i + 2, n)]), t)))
	p2.append(pts[n])
	r2.append(r[n])
	return loft(p2, r2, lati, sq, d2, cap, tw)


func _sfere() -> void:
	for q: Array in parts:
		if q[0] is SphereMesh:
			var sm := (q[0] as SphereMesh).duplicate() as SphereMesh
			sm.radial_segments = maxi(sm.radial_segments * 2, 10)
			sm.rings = sm.rings * 2 + 1
			q[0] = sm


# orbite nere grandi e diverse, con dentro un puntino di luce
func _occhiaie(occ: String) -> void:
	var occhi: Array = []
	for q: Array in parts:
		if q[5] == "Testa" and q[1] == occ and q[0] is SphereMesh and (q[0] as SphereMesh).radius < 0.06:
			occhi.append(q)
	cur = "Testa"
	var i := 0
	for q: Array in occhi:
		var r := (q[0] as SphereMesh).radius
		var pos: Vector3 = q[2]
		var g := float(forma.get("occhio_sx" if i == 0 else "occhio_dx", 2.1 if i == 0 else 1.5))
		var lume := float(forma.get("luce", 1.0))
		if occ == "nero":
			q[4] = Vector3(g, g * 1.15, 0.22)
			q[2] = pos + Vector3(0, 0, -r * 0.45)
			P_(ball(r * (0.42 if i == 0 else 0.3) * lume, 8, 4), "occhi", pos + Vector3(0, -r * 0.15, -r * 0.3))
		else:
			P_(ball(r * g, 10, 5), "nero", pos + Vector3(0, 0, -r * 1.0), Vector3.ZERO, Vector3(1.0, 1.15, 0.22))
			q[4] = (q[4] as Vector3) * Vector3(0.75, 0.75, 0.4) * lume
			q[2] = pos + Vector3(0, 0, -r * 0.55)
		i += 1


func _umano(p: Dictionary) -> void:
	forma = _forma(p)
	var q2 := p.duplicate()
	q2["w"] = forma.get("w", p.get("w", 1.0))
	if str(chi).begins_with("furia_"):      # niente palle sulle spalle: spallacci e pelliccia tonda
		q2.erase("spallacci")
		q2.erase("pelliccia")
	super._umano(q2)
	_occhiaie(str(p.get("occhi", "nero")))
	_testa_piani()
	_storci(q2)
	_piedi(q2)
	_gomiti(q2)
	_sfere()


func _eroe(p: Dictionary = {}) -> void:
	super._eroe(p)
	_sfere()


# il gruppo sta dentro "capo" (o lo e')
func _dentro(g: String, capo: String) -> bool:
	while g != "":
		if g == capo:
			return true
		g = str(groups[g][0])
	return false


## schiena curva e gobba, testa protesa, braccia lunghe con dita sottili, naso e mento
func _storci(p: Dictionary) -> void:
	var h := float(p.get("h", 1.0))
	var w := float(p.get("w", 1.0)) * h
	var base_y := 0.25 * h if bool(p.get("fluttua", false)) else 0.0
	var hy := 0.55 * h + base_y
	var sh := 1.0 * h + base_y
	var pelle := str(p.get("pelle", "carne"))
	var testa_t := str(p.get("testa", "tonda"))
	var collo: Vector3 = groups["Testa"][1]
	# naso e mento, solo sulle facce di carne
	if testa_t in ["tonda", "cappuccio"]:
		var hr := 0.15 * h
		var hc := collo + Vector3(0, 0.15 * h, 0.03 * h)
		var davanti := hr * (0.75 if testa_t == "tonda" else 0.6)
		cur = "Testa"
		match str(forma.get("naso", "niente")):
			"adunco":
				P_(loft([hc + Vector3(0, hr * 0.05, davanti), hc + Vector3(0, -hr * 0.1, davanti + hr * 0.45), hc + Vector3(0, -hr * 0.45, davanti + hr * 0.45)], [hr * 0.24, hr * 0.16, 0.0], 6, Vector2.ONE, [], false), pelle)
			"patata":
				P_(ball(hr * 0.3, 8, 5), pelle, hc + Vector3(0, -hr * 0.22, davanti + hr * 0.2), Vector3.ZERO, Vector3(1.15, 0.95, 1.0))
			"storto":
				P_(loft([hc + Vector3(0, hr * 0.05, davanti), hc + Vector3(hr * 0.16, -hr * 0.16, davanti + hr * 0.4), hc + Vector3(hr * 0.02, -hr * 0.38, davanti + hr * 0.5)], [hr * 0.18, hr * 0.14, hr * 0.05], 5), pelle)
			"schiacciato":
				P_(ball(hr * 0.2, 6, 4), pelle, hc + Vector3(hr * 0.05, -hr * 0.2, davanti + hr * 0.1), Vector3.ZERO, Vector3(1.6, 0.7, 0.8))
		if bool(forma.get("mento", false)) and not p.has("barba"):
			P_(loft([hc + Vector3(0, -hr * 0.55, davanti * 0.6), hc + Vector3(0, -hr * 1.0, davanti), hc + Vector3(0, -hr * 1.2, davanti + hr * 0.35)], [hr * 0.4, hr * 0.2, 0.0], 6, Vector2(1, 0.7), [], false), pelle)
	# braccia lunghe con dita sottili (le mani non arrivano mai a terra)
	var delta := {}
	for lato: String in ["sx", "dx"]:
		var g := "Braccio_" + lato
		delta[lato] = Vector3.ZERO
		if not groups.has(g) or bool(p.get("moncherini", false)):
			continue
		var perno: Vector3 = groups[g][1]
		var mano := perno
		for q: Array in parts:
			if q[5] == g and q[0] is SphereMesh:
				mano = q[2]
		var lungo: float = forma["braccia"]
		if mano.y < perno.y - 0.05:
			lungo = minf(lungo, (perno.y - 0.22 * h - base_y) / (perno.y - mano.y))
		lungo = maxf(lungo, 1.0)
		var nuova := perno + (mano - perno) * Vector3(1.0, lungo, 1.0)
		delta[lato] = nuova - mano
		for q: Array in parts:
			if q[5] != g:
				continue
			if q[0] is SphereMesh:
				q[2] = (q[2] as Vector3) + (nuova - mano)
			else:
				_cuoci(q, func(m: Vector3) -> Vector3: return perno + (m - perno) * Vector3(1.0, lungo, 1.0))
		cur = g
		for i in 3:
			var a := nuova + Vector3((i - 1) * 0.028 * h, -0.02 * h, 0.01)
			P_(loft([a, a + Vector3((i - 1) * 0.02 * h, -0.08 * h, 0.02 * h), a + Vector3((i - 1) * 0.025 * h, -0.15 * h, 0.07 * h)], [0.017 * h, 0.012 * h, 0.0], 4, Vector2.ONE, [], false), pelle)
	# la piega della schiena
	var f := forma
	var alto := float(f.get("alto", 1.0))
	var piega := func(v: Vector3) -> Vector3:
		var t := clampf((v.y - hy) / (sh - hy), 0.0, 1.4)
		var out := v
		if v.y > hy:
			out.y = hy + (v.y - hy) * alto
		out.z += float(f["curva"]) * h * t * t
		out.y -= float(f["curva"]) * 0.18 * h * t * t
		out.x += float(f["sbieco"]) * h * t
		return out
	var testa: Vector3 = (piega.call(collo) as Vector3) - collo + Vector3(0, -0.45, 1.0) * float(f["collo"]) * h
	var spalla := {}      # di quanto si sposta ogni braccio
	for lato: String in ["sx", "dx"]:
		var g := "Braccio_" + lato
		spalla[lato] = (piega.call(groups[g][1]) as Vector3) - (groups[g][1] as Vector3) if groups.has(g) else Vector3.ZERO
	var gobba: float = f["gobba"]
	for q: Array in parts:
		var g: String = q[5]
		if _dentro(g, "Testa"):
			q[2] = (q[2] as Vector3) + testa
		elif _dentro(g, "Braccio_sx"):
			q[2] = (q[2] as Vector3) + spalla["sx"] + (Vector3.ZERO if g == "Braccio_sx" else delta["sx"])
		elif _dentro(g, "Braccio_dx"):
			q[2] = (q[2] as Vector3) + spalla["dx"] + (Vector3.ZERO if g == "Braccio_dx" else delta["dx"])
		elif g == "Corpo" or g == "Mantello":
			_cuoci(q, func(m: Vector3) -> Vector3:
				var t := (m.y - hy) / (sh - hy)
				if m.z < 0.0 and g == "Corpo":
					m.z -= gobba * h * exp(-pow((t - 0.8) / 0.3, 2.0)) * clampf(-m.z / (0.08 * w), 0.0, 1.0)
				return piega.call(m))
		elif _dentro(g, "Corpo"):      # ali e coda: seguono la schiena
			q[2] = (q[2] as Vector3) + (piega.call(groups[g][1]) as Vector3) - (groups[g][1] as Vector3)
	for g: String in groups:
		var pv: Vector3 = groups[g][1]
		if _dentro(g, "Testa"):
			groups[g][1] = pv + testa
		elif _dentro(g, "Braccio_sx"):
			groups[g][1] = pv + spalla["sx"] + (Vector3.ZERO if g == "Braccio_sx" else delta["sx"])
		elif _dentro(g, "Braccio_dx"):
			groups[g][1] = pv + spalla["dx"] + (Vector3.ZERO if g == "Braccio_dx" else delta["dx"])
		elif g != "Corpo" and _dentro(g, "Corpo"):
			groups[g][1] = piega.call(pv)
	# il collo
	cur = "Corpo"
	var giu: Vector3 = piega.call(collo - Vector3(0, 0.07 * h, 0))
	var su: Vector3 = collo + testa + Vector3(0, 0.08 * h, 0)
	var ck := pelle if testa_t in ["tonda", "muso"] else ("osso" if testa_t == "teschio" else str(p.get("col", "viola")))
	P_(loft([giu, giu.lerp(su, 0.5) + Vector3(0, 0.01 * h, 0), su], [0.07 * w, 0.052 * w, 0.048 * w], 8), ck)


## cuoce posizione, giro e scala del pezzo nei vertici, spostati da fn (in coordinate del modello)
func _cuoci(q: Array, fn: Callable) -> void:
	var a := (q[0] as Mesh).surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var b := Basis.from_euler(q[3]).scaled_local(q[4])
	for i in v.size():
		v[i] = fn.call(b * v[i] + (q[2] as Vector3))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	q[0] = am
	q[2] = Vector3.ZERO
	q[3] = Vector3.ZERO
	q[4] = Vector3.ONE


## la testa storta sta in un nodo sotto Testa: le mosse girano Testa e la piega resta
func costruisci(nm: String, base: String, prm: Dictionary) -> Node3D:
	chi = nm
	forma = {}
	var root := super.costruisci(nm, base, prm)
	var testa := root.find_child("Testa", true, false) as Node3D
	if base == "umano" and testa != null:
		var storta := Node3D.new()
		storta.name = "Storta"
		var figli := testa.get_children()
		testa.add_child(storta)
		storta.owner = root
		storta.rotation = Vector3(float(forma.get("testa_avanti", 0.14)), 0.0, float(forma.get("testa_storta", 0.2)))
		for c in figli:
			c.owner = null
			testa.remove_child(c)
			storta.add_child(c)
			_mio(c, root)
	return root


func _mio(n: Node, root: Node) -> void:
	n.owner = root
	for c in n.get_children():
		_mio(c, root)


## il GOMITO: l'avambraccio e la mano passano in un gruppo figlio "Avambraccio_<lato>" con il perno a meta' del braccio,
## cosi' le mosse possono piegarlo. A riposo (rotazione zero) la figura e' identica a prima. Il braccio si taglia a
## meta' per triangoli; una sfera sul perno copre la giuntura quando si piega
func _gomiti(p: Dictionary) -> void:
	if bool(p.get("moncherini", false)):
		return
	var h := float(p.get("h", 1.0))
	for lato: String in ["sx", "dx"]:
		var g := "Braccio_" + lato
		if not groups.has(g):
			continue
		var perno: Vector3 = groups[g][1]
		var mano := perno
		for q: Array in parts:
			if q[5] == g and q[0] is SphereMesh:
				mano = q[2]
		if mano.distance_to(perno) < 0.1:
			continue
		var asse := (mano - perno).normalized()
		var gomito := perno.lerp(mano, 0.5)
		var nome := "Avambraccio_" + lato
		groups[nome] = [g, gomito]
		order.insert(order.find(g) + 1, nome)
		for gg: String in groups.keys():      # armi e oggetti in mano seguono l'avambraccio
			if gg != nome and str(groups[gg][0]) == g:
				groups[gg][0] = nome
		var armata := false
		for gg: String in groups.keys():
			if str(groups[gg][0]) == nome and (gg.begins_with("Arma") or gg == "Antico") and not hidden.has(gg):
				armata = true
		var nuovi: Array = []
		var mat_braccio := ""
		for q: Array in parts.duplicate():
			if q[5] != g:
				continue
			if q[0] is SphereMesh:
				parts.erase(q)      # niente palmo ne palla sulla mano: restano le dita
				continue
			elif q[0] is ArrayMesh:
				var a := (q[0] as ArrayMesh).surface_get_arrays(0)
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
				if idx.is_empty():
					continue
				var su := PackedInt32Array()
				var giu := PackedInt32Array()
				for i in range(0, idx.size(), 3):
					var c := (v[idx[i]] + v[idx[i + 1]] + v[idx[i + 2]]) / 3.0
					var dest := giu if (c - gomito).dot(asse) > 0.0 else su
					dest.append(idx[i])
					dest.append(idx[i + 1])
					dest.append(idx[i + 2])
				if giu.is_empty():
					continue
				var m2 := _mesh_da(a, giu)
				nuovi.append([m2, q[1], q[2], q[3], q[4], nome])
				if su.is_empty():
					parts.erase(q)
				else:
					q[0] = _mesh_da(a, su)
				if not su.is_empty():
					mat_braccio = str(q[1])
		parts.append_array(nuovi)
		if mat_braccio != "":
			parts.append([ball(0.05 * h, 6, 3), mat_braccio, gomito, Vector3.ZERO, Vector3.ONE, g])


func _mesh_da(a: Array, idx: PackedInt32Array) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = a[Mesh.ARRAY_VERTEX]
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


## PROFILI DELLE TESTE A PIANI: anelli [avanti (z), quota (y), larghezza, altezza] dalla nuca al mento, in unita' del
## raggio della testa. Pochi lati: i piani si vedono, niente palle. Le facce sono sempre in +z.
const TIPI_TESTA := ["lunga", "scarna", "quadra", "pesante", "storta"]
const TESTE := {
	"lunga": {"lati": 6, "anelli": [[-0.9, 0.25, 0.32, 0.4], [-0.65, 0.3, 0.72, 0.85], [-0.2, 0.28, 0.9, 1.0], [0.3, 0.1, 0.82, 1.0], [0.7, -0.3, 0.62, 0.9], [0.88, -0.85, 0.42, 0.7], [0.72, -1.4, 0.26, 0.45]]},
	"scarna": {"lati": 5, "anelli": [[-0.9, 0.2, 0.3, 0.38], [-0.62, 0.22, 0.7, 0.82], [-0.15, 0.18, 0.86, 0.95], [0.3, 0.05, 0.8, 0.92], [0.68, -0.25, 0.58, 0.8], [0.85, -0.75, 0.38, 0.6], [0.7, -1.2, 0.2, 0.34]]},
	"quadra": {"lati": 6, "anelli": [[-0.9, 0.12, 0.4, 0.45], [-0.65, 0.15, 0.9, 0.92], [-0.1, 0.12, 1.05, 1.0], [0.4, 0.0, 1.0, 0.98], [0.8, -0.3, 0.95, 0.85], [0.92, -0.72, 0.82, 0.55], [0.78, -0.98, 0.62, 0.3]]},
	"pesante": {"lati": 6, "anelli": [[-0.9, 0.1, 0.4, 0.45], [-0.6, 0.12, 0.95, 0.95], [-0.05, 0.18, 1.12, 1.0], [0.45, 0.1, 1.08, 0.9], [0.85, -0.2, 0.95, 0.78], [1.0, -0.62, 0.78, 0.55], [0.82, -0.95, 0.5, 0.3]]},
	"storta": {"lati": 5, "anelli": [[-0.9, 0.2, 0.34, 0.4], [-0.62, 0.3, 0.8, 0.85], [-0.15, 0.2, 0.98, 1.0], [0.32, 0.06, 0.78, 0.98], [0.72, -0.3, 0.6, 0.85], [0.9, -0.78, 0.5, 0.58], [0.74, -1.12, 0.3, 0.34]]},
	"zombi": {"lati": 6, "anelli": [[-0.95, 0.2, 0.3, 0.35], [-0.7, 0.25, 0.8, 0.85], [-0.2, 0.22, 1.0, 1.0], [0.3, 0.1, 0.9, 0.95],
		[0.72, -0.2, 0.66, 0.82], [0.9, -0.62, 0.5, 0.7], [0.78, -1.15, 0.34, 0.52]]},
}


## sostituisce la palla della testa con una testa a piani (solo per chi ha "piani" nella forma)
func _testa_piani() -> void:
	var tipo := str(forma.get("piani", ""))
	if tipo == "" or not TESTE.has(tipo):
		return
	var grande: Array = []
	var r_max := 0.0
	for q: Array in parts:
		if q[5] == "Testa" and q[0] is SphereMesh and (q[0] as SphereMesh).radius > r_max and (q[0] as SphereMesh).radius > 0.07:
			r_max = (q[0] as SphereMesh).radius
			grande = q
	if grande.is_empty():
		print("TESTA PIANI: nessuna testa per ", chi)
		return
	var def: Dictionary = TESTE[tipo]
	grande[0] = _anelli(def["anelli"], r_max, int(def["lati"]), Transform3D.IDENTITY)
	# gli occhi stanno sui piani della faccia: sul bordo non ci sono, dentro la testa spariscono
	var centro: Vector3 = grande[2]
	var facce: PackedVector3Array = (grande[0] as Mesh).get_faces()
	var z_min := INF
	for q: Array in parts:
		if q[5] == "Testa" and q[0] is SphereMesh and (q[0] as SphereMesh).radius < 0.06:
			z_min = minf(z_min, (q[2] as Vector3).z)
	for q: Array in parts:
		if q[5] == "Testa" and q[0] is SphereMesh and (q[0] as SphereMesh).radius < 0.06:
			var pe: Vector3 = q[2]
			var xe := centro.x + (pe.x - centro.x) * 0.8
			var rel := Vector2(xe - centro.x, pe.y - centro.y)
			var z_sfera := sqrt(maxf(r_max * r_max - rel.length_squared(), 0.0))
			var sopra := centro + Vector3(rel.x, rel.y, 3.0 * r_max)
			var zhit := -INF
			for k in range(0, facce.size(), 3):
				var h: Variant = Geometry3D.ray_intersects_triangle(sopra, Vector3(0, 0, -1), facce[k] + centro, facce[k + 1] + centro, facce[k + 2] + centro)
				if h != null:
					zhit = maxf(zhit, (h as Vector3).z)
			var dz := 0.0
			if zhit > -INF:
				dz = zhit + 0.004 - z_min
			q[2] = Vector3(xe, pe.y, pe.z + dz)
	_bocca(centro, r_max, facce, tipo)


## la bocca sulla faccia a piani: al posto della sbarra nera, un taglio storto con denti irregolari (aperta e grande nello zombi)
func _bocca(centro: Vector3, r: float, facce: PackedVector3Array, tipo: String) -> void:
	for q: Array in parts.duplicate():      # la vecchia sbarra
		if q[5] == "Testa" and q[0] is BoxMesh and q[1] == "nero" and (q[0] as BoxMesh).size.x > r * 0.5:
			parts.erase(q)
	var rg := RandomNumberGenerator.new()
	rg.seed = hash(chi) + 77
	var zom := tipo == "zombi"
	var y := centro.y - r * (0.62 if zom else 0.5)
	var x := (rg.randf() - 0.5) * r * 0.2
	var sopra := Vector3(centro.x + x, y, centro.z + 3.0 * r)
	var zhit := -INF
	for k in range(0, facce.size(), 3):
		var h: Variant = Geometry3D.ray_intersects_triangle(sopra, Vector3(0, 0, -1), facce[k] + centro, facce[k + 1] + centro, facce[k + 2] + centro)
		if h != null:
			zhit = maxf(zhit, (h as Vector3).z)
	if zhit == -INF:
		return
	cur = "Testa"
	var larg := r * (0.62 if zom else 0.42)
	var alt := r * (0.4 if zom else 0.1)
	var storta := rg.randf_range(-0.25, 0.25)
	var pos := Vector3(centro.x + x, y, zhit + 0.003)
	P_(ball(larg, 8, 4), "nero", pos, Vector3(0, 0, storta), Vector3(1.0, alt / larg, 0.2))
	var n := 6 if zom else 4
	for i in n:
		var t := (float(i) + 0.5) / float(n) - 0.5
		var px := pos.x + t * larg * 1.7 * cos(storta)
		var py := pos.y + t * larg * 1.7 * sin(storta)
		var lungo := r * rg.randf_range(0.14, 0.3 if zom else 0.22)
		P_(lo([Vector3.ZERO, Vector3(0, -lungo, 0)], [r * 0.065, 0.0], 3), "denti", Vector3(px, py + alt * 0.7, pos.z + 0.004))
		if zom and i % 2 == 0:
			P_(lo([Vector3.ZERO, Vector3(0, lungo * 0.8, 0)], [r * 0.06, 0.0], 3), "denti", Vector3(px + 0.004, py - alt * 0.7, pos.z + 0.004))


## PIEDI: al posto della pallina nera, un piede a piani con tallone, collo e punta. Stivali con la punta in su, o piedi
## nudi con dita lunghe (chi ha i piedi dello stesso colore della pelle). Ognuno ha il suo, sempre lo stesso.
func _piedi(p: Dictionary) -> void:
	var h := float(p.get("h", 1.0))
	var w := float(p.get("w", 1.0)) * h
	var nudo := str(p.get("piedi", "nero")) == str(p.get("pelle", "carne")) or str(p.get("piedi", "nero")) in ["zombi", "ghoul", "carne"]
	var rg := RandomNumberGenerator.new()
	rg.seed = hash(chi) + 31
	var lungo := rg.randf_range(0.9, 1.35)
	var punta := rg.randf_range(0.0, 0.12) if not nudo else 0.0
	for q: Array in parts:
		if not (q[0] is SphereMesh) or absf((q[0] as SphereMesh).radius - 0.075 * w) > 0.002 or (q[4] as Vector3).y > 0.7:
			continue
		var L := 0.075 * w * 1.6 * lungo
		var s := 0.075 * w
		var pts: Array = [Vector3(0, 0.0, -L * 0.55), Vector3(0, 0.0, -L * 0.2), Vector3(0, 0.0, L * 0.35), Vector3(0, punta * w, L * 0.9)]
		q[0] = lo(pts, [s * 0.55, s * 0.9, s * 0.75, s * 0.18], 3, Vector2(1.0, 0.55))
		q[3] = (q[3] as Vector3)
		q[4] = Vector3.ONE
		if nudo:
			var base_pos: Vector3 = q[2]
			var gruppo: String = q[5]
			cur = gruppo
			for i in 3:
				var dx := (i - 1) * s * 0.45
				var dl := L * (0.95 + 0.12 * (1 - absi(i - 1)))
				P_(lo([Vector3(0, 0, 0), Vector3(0, -s * 0.05, dl * 0.4), Vector3(0, -s * 0.18, dl * 0.62)], [s * 0.2, s * 0.15, 0.0], 3), str(q[1]),
					base_pos + Vector3(dx, s * 0.1, L * 0.3), q[3])


## SCHELETRO INQUIETO: teschio a piani con orbite diverse e luci fredde, mascella lunga e storta con denti, una spalla piu' alta
func _scheletro(p: Dictionary = {}) -> void:
	super._scheletro(p)
	forma = {}
	var teschio: Array = []
	for q: Array in parts:
		if q[5] == "Testa" and q[0] is SphereMesh and absf((q[0] as SphereMesh).radius - 0.17) < 0.002:
			teschio = q
	if teschio.is_empty():
		return
	var R := 0.17
	var centro: Vector3 = teschio[2]
	var anelli: Array = [[-0.95, 0.2, 0.36, 0.42], [-0.62, 0.26, 0.82, 0.9], [-0.1, 0.2, 1.02, 1.0], [0.4, 0.08, 0.92, 0.96], [0.8, -0.18, 0.72, 0.82], [0.92, -0.5, 0.55, 0.45]]
	teschio[0] = _anelli(anelli, R, 5, Transform3D.IDENTITY)
	teschio[3] = Vector3(0, 0.1, 0.18)
	teschio[4] = Vector3.ONE
	var facce: PackedVector3Array = (teschio[0] as Mesh).get_faces()
	var b := Basis.from_euler(teschio[3] as Vector3)
	# orbite: una enorme, una piccola, sulla faccia
	var orbite: Array = []
	for q: Array in parts:
		if q[5] == "Testa" and q[0] is SphereMesh and q[1] in ["nero", "occhi_m"] and (q[0] as SphereMesh).radius < 0.06 and (q[2] as Vector3).y > 1.3:
			orbite.append(q)
	for q: Array in orbite:
		var pe: Vector3 = q[2]
		var loc := b.inverse() * (pe - centro)
		var sopra := Vector3(loc.x, loc.y, 3.0 * R)
		var zhit := -INF
		for k in range(0, facce.size(), 3):
			var hh: Variant = Geometry3D.ray_intersects_triangle(sopra, Vector3(0, 0, -1), facce[k], facce[k + 1], facce[k + 2])
			if hh != null:
				zhit = maxf(zhit, (hh as Vector3).z)
		if zhit > -INF:
			var fuori := b * Vector3(loc.x, loc.y, zhit + (0.006 if q[1] == "nero" else 0.012))
			q[2] = centro + fuori
			if q[1] == "nero":
				q[4] = (q[4] as Vector3) * (Vector3(1.45, 1.5, 1.0) if (q[2] as Vector3).x < centro.x else Vector3(1.0, 1.0, 1.0))
				q[3] = b.get_euler()
	# mascella lunga e storta, con i denti
	for q: Array in parts:
		if q[5] == "Mascella" and q[0] is BoxMesh:
			q[0] = _anelli([[-0.15, 0.0, 0.75, 0.16], [0.4, 0.0, 0.66, 0.15], [0.95, -0.12, 0.3, 0.12]], R, 4, Transform3D.IDENTITY)
			q[2] = (q[2] as Vector3) + Vector3(0.0, -0.05, 0.0)
			q[3] = Vector3(0.5, 0.0, 0.22)
			q[4] = Vector3.ONE
			cur = "Mascella"
			for i in 5:
				var t := float(i) / 4.0
				P_(lo([Vector3.ZERO, Vector3(0, 0.035 + 0.02 * ((i * 7) % 3), 0)], [0.011, 0.0], 3), "osso", (q[2] as Vector3) + Vector3(-0.075 + 0.04 * i, 0.03, 0.08 + 0.05 * sin(t * 3.0)))
	# una spalla piu' alta: la clavicola storta
	for q: Array in parts:
		if q[5] == "Corpo" and q[0] is BoxMesh and absf((q[0] as BoxMesh).size.x - 0.36) < 0.01:
			q[3] = Vector3(0, 0, -0.3)
