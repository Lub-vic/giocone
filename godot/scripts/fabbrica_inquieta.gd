extends "res://scripts/fabbrica_personaggi.gd"
## Le figure inquietanti (opzione FIGURE INQUIETANTI del menu debug), per i modelli "umano" ed "eroe": forme piu
## tonde, orbite nere con un puntino di luce, testa storta e (solo gli umani) la stortura di FORME. Le scene vanno in
## scenes/personaggi/inquieti e le costruisce inquieti_costruisci.gd. La luce tagliata e' negli shader (disegno_inquieto).


## la stortura di ognuno: curva = schiena in avanti, gobba, braccia = allungamento, collo = testa protesa,
## sbieco = di lato, w = larghezza, alto = busto stirato, naso, mento, tronco = [orlo, pancia, spalle].
## Chi non e nella tabella ne ha una sua, sempre la stessa, sorteggiata dal nome. Kilgore non si tocca.
const FORME := {
	"abominio": {"curva": 0.3, "gobba": 0.1, "braccia": 1.6, "collo": 0.1, "sbieco": -0.12, "w": 1.45, "naso": "niente", "piani": "storta", "tronco_orlo": 0.62, "tronco_pancia": 0.66, "tronco_spalle": 1.7, "alto": 1.12, "gamba": "storte",
		"braccio_sx": [1.45, "ghoul"], "braccio_dx": [1.0, "zombi"]},
	"contadina": {"curva": 0.2, "gobba": 0.07, "braccia": 1.45, "collo": 0.08, "sbieco": 0.06, "w": 0.8, "naso": "storto", "mento": true, "piani": "scarna"},
	"anziano": {"curva": 0.24, "gobba": 0.12, "braccia": 1.4, "collo": 0.07, "sbieco": -0.04, "w": 0.82, "naso": "adunco", "piani": "scarna"},
	"monaco": {"curva": 0.14, "gobba": 0.04, "braccia": 1.7, "collo": 0.07, "sbieco": -0.1, "w": 0.7, "alto": 1.2, "naso": "niente", "piani": "lunga"},
	"ghoul": {"curva": 0.55, "gobba": 0.2, "braccia": 1.9, "collo": 0.14, "sbieco": -0.1, "w": 0.95, "naso": "niente", "piani": "scarna", "tronco_orlo": 0.8, "tronco_pancia": 0.85, "tronco_spalle": 1.3, "alto": 1.1},
	"zombi": {"curva": 0.3, "gobba": 0.12, "braccia": 1.55, "collo": 0.13, "sbieco": 0.09, "w": 1.1, "naso": "niente", "piani": "zombi", "occhio_sx": 1.6, "occhio_dx": 1.1, "luce": 0.55},
	# i goblin (2 gen): non piu' barili con le gambe ma cose magre, piegate in avanti, tutte braccia e naso
	"goblin": {"curva": 0.34, "gobba": 0.16, "braccia": 1.85, "collo": 0.14, "sbieco": 0.09, "w": 0.78, "naso": "adunco", "piani": "scarna", "mento": true, "tronco_orlo": 0.78, "tronco_pancia": 0.74, "tronco_spalle": 1.12, "gamba": "storte", "calza": "strappate", "occhio_sx": 1.05, "occhio_dx": 0.8, "luce": 0.55, "palpebre": "goblin"},
	"goblin_arciere": {"curva": 0.34, "gobba": 0.16, "braccia": 1.85, "collo": 0.14, "sbieco": -0.08, "w": 0.78, "naso": "adunco", "piani": "scarna", "mento": true, "tronco_orlo": 0.78, "tronco_pancia": 0.74, "tronco_spalle": 1.12, "gamba": "storte", "calza": "strappate", "occhio_sx": 1.05, "occhio_dx": 0.8, "luce": 0.55, "palpebre": "goblin"},
	"goblin_sciamano": {"curva": 0.34, "gobba": 0.16, "braccia": 1.85, "collo": 0.14, "sbieco": 0.05, "w": 0.78, "naso": "adunco", "piani": "scarna", "mento": true, "tronco_orlo": 0.78, "tronco_pancia": 0.74, "tronco_spalle": 1.12, "gamba": "storte", "calza": "strappate", "occhio_sx": 1.05, "occhio_dx": 0.8, "luce": 0.55, "palpebre": "goblin"},
	"ogre": {"capo": "pellaccia", "curva": 0.18, "gobba": 0.14, "braccia": 1.65, "collo": 0.1, "sbieco": 0.07, "w": 1.5, "piani": "pesante", "naso": "patata", "tronco_orlo": 0.58, "tronco_pancia": 0.72, "tronco_spalle": 1.75},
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
		return _panno(pts, r, drop)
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
	busto = {}
	nudo_torso = str(p.get("col", "viola")) == str(p.get("pelle", "carne")) and str(p.get("col", "")) in ["carne", "zombi", "ghoul", "orco"]
	_gb = {"pelle": str(p.get("pelle", "carne")), "piedi": str(p.get("piedi", "nero")), "h": float(p.get("h", 1.0)), "col": str(p.get("col", "viola"))}
	super._umano(q2)
	_gb = {}
	_vesti(q2)
	_occhiaie(str(p.get("occhi", "nero")))
	_chioma = str(p.get("capelli", "")) if chi == "bambina" else ""      # nei bambini le ciocche sono piccole come occhi: al bambino sono finite sulla fronte, e gli stanno bene
	_testa_piani()
	_storci(q2)
	_piedi(q2)
	_gomiti(q2)
	if chi == "abominio":
		_innesti(q2)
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
		stiro[lato] = lungo
		var nuova := perno + (mano - perno) * Vector3(1.0, lungo, 1.0)
		delta[lato] = nuova - mano
		for q: Array in parts:
			if q[5] != g:
				continue
			if q[0] is SphereMesh:
				q[2] = (q[2] as Vector3) + (nuova - mano)
			else:
				_cuoci(q, func(m: Vector3) -> Vector3: return perno + (m - perno) * Vector3(1.0, lungo, 1.0))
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
	prese = {}
	var root := super.costruisci(nm, base, prm)
	for lato: String in prese:
		var av := root.find_child("Avambraccio_" + lato, true, false)
		if av != null:
			av.set_meta("presa", prese[lato])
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
	if chi == "abominio":
		_vita_propria(root)
	return root


func _mio(n: Node, root: Node) -> void:
	n.owner = root
	for c in n.get_children():
		_mio(c, root)


## IL BRACCIO rifatto da capo: omero, gomito con la sua punta, avambraccio che si assottiglia, polso e mano col palmo.
## L'avambraccio sta nel gruppo figlio "Avambraccio_<lato>" col perno sul gomito VERO (dove il braccio fa angolo): i due
## pezzi si infilano uno nell'altro, cosi' la giuntura resta piena anche piegata e non serve nessuna palla.
## I boss con le mosse gia' cotte (scenes/personaggi/mosse_boss) tengono il perno di prima, a meta' della linea spalla-mano.
const MOSSE_COTTE := ["carceriere", "falciatore", "impiccato", "gigante_ghiaccio", "gargoyle_colosso", "colosso_brace", "vampiro"]
var _chioma := ""
var stiro := {}      # lato -> quanto _storci ha allungato il braccio


func _gomiti(p: Dictionary) -> void:
	if bool(p.get("moncherini", false)):
		return
	var h := float(p.get("h", 1.0))
	var w := float(p.get("w", 1.0)) * h
	var pelle := str(p.get("pelle", "carne"))
	for lato: String in ["sx", "dx"]:
		var g := "Braccio_" + lato
		if not groups.has(g):
			continue
		var perno: Vector3 = groups[g][1]
		var mano := perno
		var stoffa := str(p.get("col", "viola"))
		var primo := true
		for q: Array in parts.duplicate():
			if q[5] != g:
				continue
			if q[0] is SphereMesh:
				mano = q[2]
			elif primo:
				stoffa = str(q[1])
				primo = false
			parts.erase(q)      # si rifa' tutto: braccio, palla della mano, artigli
		if mano.distance_to(perno) < 0.1:
			continue
		var s := -1.0 if lato == "sx" else 1.0
		var avanti := str(p.get("braccia", "")) == "avanti"
		var piega_g := Vector3(0.04 * w * s, -0.05 * h, 0.2 * h) if avanti else Vector3(0.12 * w * s, -0.15 * h, 0.04 * h)
		var gomito := perno + piega_g * Vector3(1.0, float(stiro.get(lato, 1.0)), 1.0)
		if chi in MOSSE_COTTE:
			gomito = perno.lerp(mano, 0.5)
		var nome := "Avambraccio_" + lato
		groups[nome] = [g, gomito]
		order.insert(order.find(g) + 1, nome)
		for gg: String in groups.keys():      # armi e oggetti in mano seguono l'avambraccio
			if gg != nome and str(groups[gg][0]) == g:
				groups[gg][0] = nome
		var r := (0.058 if s < 0 else 0.047) * w
		var suo: Array = forma.get("braccio_" + lato, [])      # braccio di un altro corpo: grossezza e pelle sue
		if not suo.is_empty():
			r *= float(suo[0])
			stoffa = str(suo[1])
			pelle = stoffa
			p = p.duplicate()
			p["pelle"] = pelle
		var a := (gomito - perno).normalized()
		var b := (mano - gomito).normalized()
		var l1 := perno.distance_to(gomito)
		var l2 := gomito.distance_to(mano)
		var asse := Vector3.RIGHT if absf(b.x) < 0.7 else Vector3.BACK
		cur = g
		# spalla tonda che esce dal busto, omero, gomito
		P_(_tubo([perno - a * r * 0.9, perno, perno + a * l1 * 0.35, perno + a * l1 * 0.8, gomito, gomito + a * r * 0.6],
				[r * 0.7, r * 1.35, r * 1.18, r * 0.86, r * 0.84, r * 0.4], asse, 8, Vector2.ONE), stoffa)
		# la punta del gomito, sul lato di fuori dell'angolo
		var punta := a - b
		punta = punta.normalized() if punta.length() > 0.15 else Vector3(0, 0, -1)
		cur = nome
		P_(_tubo([gomito - b * r * 0.6, gomito, gomito + b * l2 * 0.28, gomito + b * l2 * 0.72, gomito + b * l2 * 0.86],
				[r * 0.4, r * 0.85, r * 0.96, r * 0.78, r * 0.98], asse, 8, Vector2.ONE), stoffa)      # il polsino si allarga
		P_(_tubo([gomito + b * r * 0.5, gomito + punta * r * 0.75, gomito + punta * r * 1.15], [r * 0.55, r * 0.5, r * 0.12], asse if absf(punta.dot(asse)) < 0.8 else Vector3.UP, 5, Vector2.ONE), stoffa)
		P_(_tubo([gomito + b * l2 * 0.8, mano], [r * 0.6, r * 0.5], asse, 7, Vector2.ONE), pelle)
		if _impugna(p, lato) == "":
			_mano_libera(p, mano, b, s, avanti, h, r)
		_presa(p, lato, gomito, mano)


## la mano che non porta niente: palmo piatto, quattro dita ossute di lunghezze diverse gia' un po' chiuse, pollice staccato
func _mano_libera(p: Dictionary, polso: Vector3, verso: Vector3, s: float, avanti: bool, h: float, r: float) -> void:
	var pelle := str(p.get("pelle", "carne"))
	var rg := RandomNumberGenerator.new()
	rg.seed = hash(chi) + (11 if s < 0 else 12)
	var giu := (verso + Vector3(0, -0.5 if avanti else -0.6, 0.1)).normalized()
	var largo := Vector3.RIGHT if avanti else Vector3(0.35 * s, 0, 1).normalized()      # di che lato e' larga la mano
	largo = (largo - giu * largo.dot(giu)).normalized()
	var chiude := giu.cross(largo).normalized()      # verso il palmo: in giu' se tesa avanti, verso la coscia se pende
	if chiude.dot(Vector3(0, -1, -0.3) if avanti else Vector3(-s, 0, 0)) < 0.0:
		chiude = -chiude
	var k := clampf(r / 0.05, h * 0.75, 1.3)
	var nocche := polso + giu * 0.07 * k
	P_(_tubo([polso - verso * 0.012 * k, polso + giu * 0.025 * k, nocche, nocche + giu * 0.012 * k], [0.024 * k, 0.036 * k, 0.044 * k, 0.034 * k], largo, 8, Vector2(1.0, 0.5)), pelle)
	var artigli := str(p.get("artigli", ""))
	for i in 4:
		var t := (i - 1.5) / 1.5
		var da := nocche + largo * t * 0.032 * k
		var lungo: float = [0.095, 0.115, 0.108, 0.08][i] * k * rg.randf_range(0.9, 1.25)
		var d := (giu + largo * t * 0.22).normalized()
		var m1 := da + d * lungo * 0.45 - chiude * 0.006 * k
		var m2 := m1 + (d + chiude * rg.randf_range(0.35, 0.8)).normalized() * lungo * 0.4
		var m3 := m2 + (d + chiude * rg.randf_range(0.9, 1.6)).normalized() * lungo * 0.32
		P_(_tubo([da - d * 0.012 * k, m1, m2, m3], [0.0125 * k, 0.0135 * k, 0.01 * k, 0.003 * k], largo, 5, Vector2.ONE), pelle)
		if artigli != "":
			P_(_tubo([m2.lerp(m3, 0.6), m3 + (m3 - m2) * 0.9], [0.009 * k, 0.001], largo, 4, Vector2.ONE), artigli)
	var pol := polso + giu * 0.022 * k + largo * 0.028 * k
	P_(_tubo([pol, pol + (giu * 0.7 + largo * 0.8).normalized() * 0.045 * k, pol + (giu + largo * 0.5 + chiude * 0.4).normalized() * 0.088 * k], [0.015 * k, 0.0145 * k, 0.004 * k], chiude, 5, Vector2.ONE), pelle)


## il busto: stoffa con le pieghe che si aprono verso l'orlo e spalle vere, in discesa verso il collo
var busto := {}      # misure del busto, per i capi che ci stanno sopra (_vesti)
const LATI := 24


func _panno(pts: Array, r: Array, drop: Array) -> ArrayMesh:
	var rg := RandomNumberGenerator.new()
	rg.seed = hash(chi) + 5
	var pieghe: Array = []
	for k in LATI:      # creste e valli ogni quattro lati, di forza diversa
		pieghe.append([0.75, 0.1, -0.7, -0.15][k % 4] * rg.randf_range(0.55, 1.1))
	busto = {"pts": pts, "r": r, "pieghe": pieghe, "mesh": null, "nudo": nudo_torso}
	var anelli: Array = []
	for i in 8:
		anelli.append(_anello(i / 7.0, 0.0, 1.0))
	for k in LATI:
		anelli[0][k].y -= float(drop[(k * 5 / LATI) % 5]) * (1.0 if k % 4 == 0 else 0.6)
	anelli.append(_anello(1.12, 0.0, 1.0))
	anelli.append(_anello(1.24, 0.0, 1.0))
	var m := _fasce(anelli, true)
	busto["mesh"] = m
	return m


## un giro di stoffa attorno al busto: t 0 = orlo, 1 = spalle, fino a 1.24 = collo; "fuori" = quanto sta staccato
func _anello(t: float, fuori: float, quanto: float) -> Array:
	var pts: Array = busto["pts"]
	var r: Array = busto["r"]
	var tb := minf(t, 1.0)
	var j0 := 0 if tb < 0.5 else 1
	var f := tb * 2.0 - j0
	var c: Vector3 = (pts[j0] as Vector3).lerp(pts[j0 + 1], f)
	var rr := lerpf(float(r[j0]), float(r[j0 + 1]), f) + sin(PI * tb) * 0.012
	var alto: float = (pts[2] as Vector3).y - (pts[0] as Vector3).y
	var spalle := 1.0 + 0.3 / maxf(float(forma["tronco_spalle"]) * float(forma["tronco_spalle"]), 1.0)
	var largo := lerpf(1.0, spalle, smoothstep(0.55, 0.95, tb))
	if t > 1.0:
		var u := (t - 1.0) / 0.24
		c.y += alto * 0.1 * u
		rr = lerpf(rr, minf(rr * 0.5, alto * 0.16), u)
		largo = lerpf(spalle, 1.0, u)
	var profonda := lerpf(0.85, 0.6 if float(forma["tronco_spalle"]) > 1.4 else 0.85, smoothstep(0.45, 0.9, tb))      # le spalle enormi sono larghe, non un disco
	var fondo := (0.2 * pow(1.0 - tb, 0.8) + 0.01)
	var out: Array = []
	for k in LATI:
		var a := TAU * k / LATI
		var davanti := 0.4 if sin(a) > 0.6 else 1.0      # davanti piu' liscio: ci stanno grembiuli e cuciture
		var pg := float(busto["pieghe"][k])
		var q := rr * (1.0 + pg * fondo * davanti * (quanto if pg > 0.0 else 1.0)) + fuori * maxf(float(r[2]) / 0.16, 1.0)
		if bool(busto.get("nudo", false)):      # carne: pettorali, scapole, il solco della spina e la pancia, niente pieghe
			var m := exp(-pow((absf(cos(a)) - 0.5) / 0.28, 2.0)) * exp(-pow((tb - 0.8) / 0.13, 2.0)) * (0.13 if sin(a) > 0.0 else 0.17)
			m -= exp(-pow(cos(a) / 0.2, 2.0)) * (0.12 if sin(a) < 0.0 else 0.05) * smoothstep(0.3, 0.6, tb)
			m += maxf(sin(a), 0.0) * exp(-pow((tb - 0.42) / 0.16, 2.0)) * 0.12
			q = rr * (1.0 + m) + fuori
		out.append(c + Vector3(cos(a) * q * largo, 0, sin(a) * q * profonda))
	return out


func _fasce(anelli: Array, chiusa: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in anelli.size() - 1:
		for k in LATI:
			var k2 := (k + 1) % LATI
			for v: Vector3 in [anelli[i][k], anelli[i][k2], anelli[i + 1][k2], anelli[i][k], anelli[i + 1][k2], anelli[i + 1][k]]:
				st.add_vertex(v)
	if chiusa:
		var su: Array = anelli[-1]
		var c := Vector3.ZERO
		for v: Vector3 in su:
			c += v / LATI
		for k in LATI:
			for v: Vector3 in [c, su[k], su[(k + 1) % LATI]]:
				st.add_vertex(v)
	return st.commit()


## un punto sul busto: quota t, lato k anche a meta' (0 = sinistra di chi guarda, 6 = davanti, 18 = dietro)
func _dove(t: float, k: float, fuori: float) -> Vector3:
	var an := _anello(t, fuori, 1.0)
	var k0 := floori(k)
	return (an[posmod(k0, LATI)] as Vector3).lerp(an[posmod(k0 + 1, LATI)], k - k0)


## una cinghia che corre sul busto passando per i punti [quota, lato]; "lati" = mezza larghezza in lati (0 = cinghia
## orizzontale, larga in altezza)
func _striscia(via: Array, lati: float, fuori: float, k: String, rot: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pa := Vector3.ZERO
	var pb := Vector3.ZERO
	var n := (via.size() - 1) * 3
	for i in n + 1:
		var u := i / 3.0
		var j0 := mini(int(u), via.size() - 2)
		var t := lerpf(via[j0][0], via[j0 + 1][0], u - j0)
		var kk := lerpf(via[j0][1], via[j0 + 1][1], u - j0)
		var a := _dove(t - (0.03 if lati == 0.0 else 0.0), kk - lati, fuori)
		var b := _dove(t + (0.03 if lati == 0.0 else 0.0), kk + lati, fuori)
		if i > 0:
			for v: Vector3 in [pa, pb, b, pa, b, a]:
				st.add_vertex(v)
		pa = a
		pb = b
	P_(st.commit(), k, Vector3.ZERO, rot)


## LE GAMBE: coscia e polpaccio con la loro forma, rotula vera, e ognuno le sue: storte, a X, magre o tozze; brache con le
## fasce, stivali col risvolto, orli strappati sullo stinco nudo, toppe al ginocchio, schinieri. I perni di anca,
## ginocchio e caviglia sono quelli della fabbrica: le camminate restano uguali. "gamba" e "calza" in FORME per sceglierle
const GAMBE := {"dritte": [1.0, 0.0], "storte": [1.0, 0.55], "ics": [0.95, -0.4], "magre": [0.68, 0.15], "tozze": [1.28, 0.1]}
const CALZE := ["fasce", "stivali", "strappate", "toppa", "stivali", "fasce"]
var nudo_torso := false
var _gb := {}


func _gamba(lato: String, hip: Vector3, kn: Vector3, ft: Vector3, radii: Array, sides: int, k: String, rotula: float) -> void:
	if _gb.is_empty() or chi.begins_with("eco_"):
		super._gamba(lato, hip, kn, ft, radii, sides, k, rotula)
		return
	var rg := RandomNumberGenerator.new()
	rg.seed = hash(chi) + 61
	var tipi: Array = GAMBE.keys()
	if float(radii[0]) > 0.075:      # sotto un corpo grosso le gambe magre non reggono
		tipi = ["dritte", "storte", "tozze"]
	var tipo := str(forma.get("gamba", tipi[rg.randi() % tipi.size()]))
	var calza := str(forma.get("calza", CALZE[rg.randi() % CALZE.size()]))
	var pelle: String = _gb["pelle"]
	var piedi: String = _gb["piedi"]
	var h: float = _gb["h"]
	var s := -1.0 if lato == "sx" else 1.0
	var g: float = GAMBE[tipo][0]
	var r0 := float(radii[0]) * 1.12 * g
	var r1 := float(radii[1]) * 0.95 * g
	var r2 := float(radii[2]) * 0.82 * g
	var arco := Vector3(s * float(GAMBE[tipo][1]) * float(radii[0]), 0, 0)
	var nuda := k == pelle or k in ["zombi", "ghoul", "carne", "lucertola"]
	var ferro := k == "metallo"
	if nuda:
		calza = ""
	elif ferro:
		calza = "schinieri"
	var X := Vector3.RIGHT
	var a := (kn - hip).normalized()
	var b := (ft - kn).normalized()
	var stinco := func(t: float) -> Vector3: return kn.lerp(ft, t) + arco * sin(PI * t) * 0.8
	grp("Gamba_" + lato, "", hip)
	P_(_tubo([hip - a * r0 * 0.5, hip.lerp(kn, 0.25) + arco * 0.6, hip.lerp(kn, 0.65) + arco * 0.8, kn, kn + a * r1 * 0.7], [r0, r0 * 1.12, r1 * 1.12, r1, r1 * 0.45], X, 8, Vector2.ONE), k)
	grp("Stinco_" + lato, "Gamba_" + lato, kn)
	var giu := k if calza != "strappate" else pelle
	var dietro := Vector3(0, 0, -r1 * 0.32)      # il polpaccio sta dietro
	P_(_tubo([kn - b * r1 * 0.7, kn, (stinco.call(0.3) as Vector3) + dietro, stinco.call(0.68), ft, ft + b * r2 * 0.5], [r1 * 0.45, r1 * 0.97, r1 * (1.12 if nuda else 1.04), r2 * 0.98, r2 * 0.9, r2 * 0.6], X, 8, Vector2.ONE), giu)
	if nuda or calza == "strappate":      # la rotula e' un osso davanti, non una palla
		P_(_tubo([kn + Vector3(0, r1 * 0.5, r1 * 0.55), kn + Vector3(0, 0, r1 * 0.95), kn + Vector3(0, -r1 * 0.6, r1 * 0.6)], [r1 * 0.3, r1 * 0.5, r1 * 0.2], X, 6, Vector2(1.0, 0.6)), k if nuda else pelle)
	match calza:
		"fasce":      # strisce di tela girate storte attorno allo stinco
			for i in 4:
				var c: Vector3 = stinco.call(0.3 + 0.17 * i)
				var rr := lerpf(r1 * 1.05, r2 * 1.02, i / 3.0) + 0.007 * h
				var sb := Vector3(rr * 0.5 * (1.0 if i % 2 == 0 else -0.6), 0, 0)
				P_(_tubo([c + Vector3(0, 0.022 * h, 0), c + Vector3(0, 0.014 * h, 0), c - Vector3(0, 0.014 * h, 0), c - Vector3(0, 0.022 * h, 0)], [rr * 0.85, rr, rr * 0.98, rr * 0.85], X, 8, Vector2.ONE),
						"tela" if k != "tela" else "tela_s", Vector3.ZERO, Vector3.ZERO)
				(parts[-1] as Array)[0] = _inclina((parts[-1] as Array)[0], c, sb.x / rr * 0.35)
		"stivali":      # gambale col risvolto
			var c0: Vector3 = stinco.call(0.42)
			P_(_tubo([c0 + Vector3(0, 0.004, 0), stinco.call(0.45), stinco.call(0.75), ft, ft + b * r2 * 0.4], [r1 * 1.0, r1 * 1.12, r2 * 1.18, r2 * 1.16, r2 * 1.0], X, 8, Vector2.ONE), piedi)
			P_(_tubo([stinco.call(0.36), stinco.call(0.38), stinco.call(0.5), stinco.call(0.52)], [r1 * 1.0, r1 * 1.38, r1 * 1.26, r1 * 1.0], X, 8, Vector2.ONE), "cuoio" if piedi != "cuoio" else "marrone")
		"strappate":      # la braca finisce a meta' stinco, a brandelli
			var orlo: ArrayMesh = _tubo([kn - b * r1 * 0.4, kn, stinco.call(0.25), stinco.call(0.42)], [r1 * 0.6, r1 * 1.05, r1 * 1.22, r1 * 1.36], X, 9, Vector2.ONE)
			P_(orlo, k)
			for i in 4:
				var an := TAU * (i + rg.randf()) / 4.0
				var da: Vector3 = (stinco.call(0.4) as Vector3) + Vector3(cos(an), 0, sin(an)) * r1 * 1.2
				P_(_tubo([da, da + Vector3(0, -0.05 * h * rg.randf_range(0.6, 1.4), 0)], [r1 * 0.42, r1 * 0.05], X, 4, Vector2.ONE), k)
		"toppa":
			P_(_tubo([kn + Vector3(0, r1 * 0.85, r1 * 0.72), kn + Vector3(0, 0, r1 * 1.0), kn + Vector3(0, -r1 * 0.85, r1 * 0.76)], [r1 * 0.55, r1 * 0.66, r1 * 0.5], X, 4, Vector2(1.0, 0.25)), "tela" if k != "tela" else "marrone")
		"schinieri":      # piastra sullo stinco e ginocchio a punta
			P_(_tubo([kn + Vector3(0, r1 * 1.1, r1 * 0.5), kn + Vector3(0, 0, r1 * 1.35), kn + Vector3(0, -r1 * 0.9, r1 * 0.7)], [r1 * 0.35, r1 * 0.75, r1 * 0.3], X, 6, Vector2(1.0, 0.7)), k)
			P_(_tubo([stinco.call(0.25), stinco.call(0.3), stinco.call(0.85), stinco.call(0.9)], [r1 * 0.9, r1 * 1.25, r2 * 1.2, r2 * 0.9], X, 6, Vector2(1.0, 1.1)), k)
	grp("Piede_" + lato, "Stinco_" + lato, ft)


## la stessa mesh, inclinata di lato attorno a c
func _inclina(m: Mesh, c: Vector3, ang: float) -> ArrayMesh:
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in v.size():
		v[i] = c + (v[i] - c).rotated(Vector3.BACK, ang)
	a[Mesh.ARRAY_VERTEX] = v
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return am


## I CAPI: quello che dall'alto stacca le spalle dal resto e da vicino racconta chi e'. Ognuno ha i suoi, sempre gli stessi
## ("capo" in FORME per sceglierli: mantellina, sciarpa, toppe, niente)
const CAPI := ["mantellina", "sciarpa", "toppe", "mantellina", "sciarpa"]
const TINTE := {"tela": "marrone", "marrone": "tela", "viola": "tela", "blu": "tela", "nero": "viola", "carne": "marrone"}


func _vesti(p: Dictionary) -> void:
	if busto.is_empty() or busto["mesh"] == null:
		return
	var rot := Vector3.ZERO
	for q: Array in parts:
		if q[0] == busto["mesh"]:
			rot = q[3]
	var h := float(p.get("h", 1.0))
	var rg := RandomNumberGenerator.new()
	rg.seed = hash(chi) + 41
	var col := str(p.get("col", "viola"))
	var scuro := col + "_s" if has_col(col + "_s") else str(TINTE.get(col, "marrone"))
	cur = "Corpo"
	var spoglio := not (p.has("spallacci") or p.has("pelliccia") or p.has("mantello") or p.has("piume") or p.has("ali") or p.has("scaglie") or p.has("fiamme") or chi.begins_with("furia_") or chi.begins_with("eco_"))
	var nudo := col == str(p.get("pelle", "carne"))
	if chi == "abominio":
		_cuciti(p, rot)
	var capo := str(forma.get("capo", CAPI[rg.randi() % CAPI.size()])) if spoglio and not nudo else "niente"
	match capo:
		"mantellina":      # corta, sulle spalle, con l'orlo strappato
			var giu := _anello(rg.randf_range(0.6, 0.7), 0.034 * h, 1.7)
			for k in LATI:
				giu[k].y -= (0.05 * rg.randf() if k % 4 == 0 else 0.0) * h
			P_(_fasce([giu, _anello(0.78, 0.036 * h, 1.5), _anello(0.857, 0.036 * h, 1.4), _anello(0.93, 0.036 * h, 1.2), _anello(1.0, 0.036 * h, 1.0), _anello(1.06, 0.036 * h, 1.0), _anello(1.12, 0.036 * h, 1.0), _anello(1.19, 0.034 * h, 1.0), _anello(1.27, 0.03 * h, 1.0)], false), scuro, Vector3.ZERO, rot)
		"sciarpa":      # due giri attorno al collo e un capo che pende
			P_(_fasce([_anello(1.02, 0.004 * h, 1.0), _anello(1.05, 0.034 * h, 1.0), _anello(1.16, 0.042 * h, 1.0), _anello(1.3, 0.03 * h, 1.0), _anello(1.36, -0.005 * h, 1.0)], false), scuro, Vector3.ZERO, rot)
			var da: Vector3 = _anello(1.06, 0.03 * h, 1.0)[LATI / 4 + 2]
			P_(_tubo([da + Vector3(0, 0.02, -0.01), da + Vector3(-0.01, -0.12 * h, 0.05 * h), da + Vector3(-0.03, -0.27 * h, 0.06 * h)], [0.03 * h, 0.036 * h, 0.044 * h], Vector3.RIGHT, 6, Vector2(1.0, 0.3)), scuro, Vector3.ZERO, rot)
		"pellaccia":      # una pelle d'animale buttata su una spalla sola, tenuta da una tracolla
			var giri: Array = []
			for i in 6:
				var u := i / 5.0
				var giro := _anello(lerpf(0.4, 1.2, u), lerpf(0.05, 0.028, u) * h, 1.6)
				var dentro := _anello(lerpf(0.4, 1.2, u), -0.03 * h, 1.0)
				for k in LATI:
					var dist := absf(wrapf(k - 13.0, -12.0, 12.0))      # centrata dietro la spalla sinistra
					if dist > 6.0 + 1.5 * u:
						giro[k] = dentro[k]
					elif i == 0:
						giro[k].y -= (0.09 * rg.randf() if k % 2 == 0 else -0.05) * h
				giri.append(giro)
			P_(_fasce(giri, false), "pelo", Vector3.ZERO, rot)
			_striscia([[0.4, 0.0], [0.55, 2.5], [0.72, 5.0], [0.9, 7.5], [1.05, 10.0]], 0.9, 0.018 * h, "cuoio", rot)
			_striscia([[0.4, 24.0], [0.55, 21.5], [0.72, 19.0], [0.88, 17.0]], 0.9, 0.018 * h, "cuoio", rot)
			for i in 5:      # le vertebre spingono sotto la stoffa
				P_(_tubo([_dove(0.55 + 0.11 * i, 18.0, -0.02 * h), _dove(0.56 + 0.11 * i, 18.0, 0.05 * h)], [0.045 * h, 0.012 * h], Vector3.RIGHT, 5, Vector2.ONE), col, Vector3.ZERO, rot)
		"toppe":      # rattoppi cuciti male, anche sulla schiena
			for i in 4:
				var t := rg.randf_range(0.3, 0.9)
				var k := rg.randi() % LATI if i > 1 else LATI * 3 / 4 - 3 + i * 6
				var a0 := _anello(t, 0.009 * h, 1.0)
				var a1 := _anello(t + rg.randf_range(0.14, 0.2), 0.009 * h, 1.0)
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				for d in 3:
					var x := (k + d) % LATI
					var y := (k + d + 1) % LATI
					for v: Vector3 in [a0[x], a0[y], a1[y], a0[x], a1[y], a1[x]]:
						st.add_vertex(v)
				P_(st.commit(), scuro, Vector3.ZERO, rot)
	if nudo_torso and str(p.get("gambe", "nero")) != col and str(p.get("veste", "")) == "":      # a torso nudo: le brache salgono in vita e coprono il sacco del busto
		var gk := str(p.get("gambe", "nero"))
		var fondo_b := _anello(0.0, 0.012 * h, 1.0)
		for k in LATI:
			fondo_b[k].y -= 0.1 * h
		P_(_fasce([fondo_b, _anello(0.14, 0.014 * h, 1.0), _anello(0.27, 0.014 * h, 1.0), _anello(0.31, -0.004 * h, 1.0)], false), gk, Vector3.ZERO, rot)
		P_(_fasce([_anello(0.25, 0.01 * h, 1.0), _anello(0.26, 0.024 * h, 1.0), _anello(0.31, 0.024 * h, 1.0), _anello(0.32, -0.004 * h, 1.0)], false), "cuoio" if gk != "cuoio" else "nero", Vector3.ZERO, rot)
	if p.has("grembiule"):      # le bretelle del grembiule si incrociano sulla schiena
		var kk := str(p["grembiule"])
		for d in [-1.0, 1.0]:
			_striscia([[0.62, 6.0 + d * 2.0], [0.95, 6.0 + d * 2.8], [1.1, 6.0 + d * 5.5], [1.1, 6.0 + d * 9.0], [1.0, 6.0 + d * 12.0], [0.72, 6.0 + d * 14.5], [0.36, 6.0 + d * 16.5]], 1.05, 0.024 * h, kk, rot)
		_striscia([[0.33, 9.0], [0.34, 12.0], [0.35, 15.0], [0.35, 18.0], [0.35, 21.0], [0.34, 24.0], [0.33, 27.0]], 0.0, 0.016 * h, kk, rot)
	if not nudo and not chi.begins_with("eco_") and not (p.has("grembiule") or p.has("stracci") or str(p.get("veste", "")) != "" or bool(p.get("fluttua", false)) or p.has("catene")):
		# la cinta di corda stringe la vita, con il nodo e i due capi
		var t := 0.36
		P_(_fasce([_anello(t, -0.004 * h, 1.0), _anello(t + 0.012, 0.014 * h, 1.0), _anello(t + 0.05, 0.014 * h, 1.0), _anello(t + 0.062, -0.004 * h, 1.0)], false), "nero" if col != "nero" else "marrone", Vector3.ZERO, rot)
		var n: Vector3 = _anello(t + 0.03, 0.016 * h, 1.0)[LATI / 4 - 1]
		for d in [-1.0, 1.0]:
			P_(_tubo([n, n + Vector3(0.02 * d * h, -0.07 * h, 0.02 * h), n + Vector3((0.02 * d + 0.012) * h, (-0.15 - 0.02 * d) * h, 0.025 * h)], [0.013 * h, 0.01 * h, 0.012 * h], Vector3.RIGHT, 4, Vector2.ONE), "nero" if col != "nero" else "marrone", Vector3.ZERO, rot)


# ------------------------------------------------------------------ armi in pugno
## Chi porta qualcosa non ha la mano aperta: il pugno (gruppo "Pugno_<lato>", figlio dell'avambraccio) si chiude attorno
## al manico, col palmo verso il polso, quattro dita che girano davanti e il pollice sopra. L'avambraccio armato e' gia'
## piegato in avanti, cosi' il manico gli sta di traverso e non lungo il braccio.
const PIEGA := 0.96
const DUE_MANI := ["falciatore", "gigante_ghiaccio", "colosso_brace"]      # la sinistra e' un pugno anche a riposo: sale sul manico
const DITALE := {"clava": 0.05, "clava_gelo": 0.05, "motosega": 0.045, "pistola": 0.036, "fucile": 0.036, "torcia": 0.03, "libro": 0.022, "lanterna": 0.012, "palla": 0.018, "cesto": 0.014}
const LAME := ["ascia", "mannaia", "falce", "martello", "spada", "spadone", "pugnale", "kukri"]      # il filo guarda dove va il colpo

var prese := {}      # lato -> dati della presa, messi sul nodo dell'avambraccio per le mosse


func _impugna(p: Dictionary, lato: String) -> String:
	if bool(p.get("moncherini", false)):
		return ""
	return str(p.get("arma", "")) if lato == "dx" else str(p.get("sx", "pugno" if chi in DUE_MANI else ""))


## l'avambraccio e' gia' un gruppo suo: lo piega, chiude il pugno e mette il manico dentro
func _presa(p: Dictionary, lato: String, gomito: Vector3, mano: Vector3) -> void:
	var cosa := _impugna(p, lato)
	if cosa == "":
		return
	var h := float(p.get("h", 1.0))
	var pelle := str(p.get("pelle", "carne"))
	var nome := "Avambraccio_" + lato
	var piega := 0.0 if cosa in ["palla", "pugno"] or chi.begins_with("furia_") or str(p.get("braccia", "")) == "avanti" else PIEGA
	var giro := Basis(Vector3.RIGHT, -piega)
	for q: Array in parts:
		if q[5] == nome:
			_cuoci(q, func(m: Vector3) -> Vector3: return gomito + giro * (m - gomito))
	var verso := giro * (mano - gomito).normalized()
	var polso := gomito + giro * (mano - gomito)
	var r := float(DITALE.get(cosa, 0.027)) * h
	var centro := polso + verso * (r + 0.034 * h)
	# il manico: com'e' disegnato l'oggetto, ma mai lungo l'avambraccio
	var rot := Vector3(0.55, 0.15, -0.25)
	if cosa in ["arco"]:
		rot = Vector3(0.1, 0, 0)
	elif cosa == "pala":
		rot = Vector3(-0.2, 0, -0.15)
	elif lato == "sx":
		rot = Vector3(0.3, 0, 0.2) if cosa == "torcia" else Vector3(0, 0, 0.2)
	var asse := Basis.from_euler(rot) * Vector3.UP
	var gira := Basis.IDENTITY
	var stacco := Vector3.ZERO
	if cosa == "fucile":      # si stringe il collo del calcio, la canna guarda avanti
		var canna := Basis.from_euler(rot) * Vector3.BACK
		asse = Vector3(-0.1, 0.12, 1.0).normalized()
		gira = Basis(Quaternion(canna, asse))
		stacco = -(gira * Basis.from_euler(rot) * Vector3(0, 0.055, -0.04)) * h
	elif cosa in ["lanterna", "palla", "cesto", "libro", "pugno"]:      # pende o si tiene di traverso: il manico e' orizzontale
		asse = Vector3.RIGHT if cosa != "libro" else Vector3(0.2, 0, 1).normalized()
		asse = (asse - verso * asse.dot(verso)).normalized()
		if lato == "sx" and cosa != "libro":
			asse = -asse      # il pollice sta verso il corpo
	else:
		var ang := asse.angle_to(-verso)
		if ang < 1.25:
			var perno := (-verso).cross(asse).normalized()
			gira = Basis(perno, 1.25 - ang)
			asse = gira * asse
		var fuori := verso - asse * verso.dot(asse)
		if cosa in LAME and fuori.length() > 0.1:
			var filo := gira * Basis.from_euler(rot) * Vector3.RIGHT
			gira = Basis(asse, filo.signed_angle_to(fuori.normalized(), asse)) * gira
	for gg: String in groups.keys():
		if gg != nome and str(groups[gg][0]) == nome:
			var da: Vector3 = groups[gg][1]
			groups[gg][1] = centro
			for q: Array in parts:
				if q[5] == gg:
					q[2] = centro + stacco + gira * ((q[2] as Vector3) - da)
					q[3] = (gira * Basis.from_euler(q[3])).orthonormalized().get_euler()
	# il pugno: angoli attorno al manico, 0 = verso il polso, positivi = dal dorso (fuori) alle dita
	var dietro := (-verso - asse * (-verso).dot(asse)).normalized()
	var lato_f := asse.cross(dietro)
	if lato_f.x * (1.0 if lato == "dx" else -1.0) < 0.0:
		lato_f = -lato_f
	var a_giro := func(gradi: float, raggio: float, su: float) -> Vector3:
		var a := deg_to_rad(gradi)
		return centro + (dietro * cos(a) + lato_f * sin(a)) * raggio + asse * su * h
	grp("Pugno_" + lato, nome, centro)
	order.erase("Pugno_" + lato)
	order.insert(order.find(nome) + 1, "Pugno_" + lato)
	var palmo := r + 0.017 * h
	P_(_tubo([a_giro.call(18.0, palmo, -0.056), a_giro.call(18.0, palmo * 1.04, 0.0), a_giro.call(14.0, palmo, 0.05)], [0.027 * h, 0.036 * h, 0.029 * h], lato_f, 7, Vector2(1.0, 0.62)), pelle)
	P_(_tubo([polso - verso * 0.035 * h, polso + verso * 0.004 * h, a_giro.call(12.0, palmo, 0.0)], [0.027 * h, 0.03 * h, 0.026 * h], asse, 7, Vector2.ONE), pelle)
	for i in 4:
		var su := -0.045 + 0.03 * i
		var gr := (0.0135 if i > 0 else 0.0115) * h
		var lungo := 1.0 if i > 0 else 0.9
		var rr := r + 0.012 * h
		P_(_tubo([a_giro.call(38.0, rr * 1.06, su), a_giro.call(84.0, rr + 0.01 * h, su + 0.002), a_giro.call(140.0 * lungo, rr + 0.004 * h, su), a_giro.call(195.0 * lungo, rr, su - 0.003), a_giro.call(250.0 * lungo, rr * 0.96, su - 0.006)],
				[gr, gr * 1.22, gr * 1.02, gr * 0.95, gr * 0.45], asse, 5, Vector2.ONE), pelle)
	var pr := r + 0.013 * h
	P_(_tubo([a_giro.call(-12.0, pr, 0.018), a_giro.call(-62.0, pr + 0.008 * h, 0.05), a_giro.call(-118.0, pr + 0.003 * h, 0.064), a_giro.call(-165.0, pr, 0.062)], [0.019 * h, 0.0165 * h, 0.014 * h, 0.006 * h], asse, 5, Vector2.ONE), pelle)
	if p.has("artigli"):
		for i in 4:
			var su := -0.045 + 0.03 * i
			P_(_tubo([a_giro.call(232.0, r + 0.014 * h, su - 0.004), a_giro.call(262.0, r + 0.026 * h, su - 0.008), a_giro.call(280.0, r + 0.05 * h, su - 0.02)], [0.011 * h, 0.008 * h, 0.001], asse, 4, Vector2.ONE), str(p["artigli"]))
	prese[lato] = {"asse": asse, "verso": verso, "piega": piega, "cosa": cosa, "h": h}


## un tubo a sezioni: il primo asse di ogni sezione e' sempre "lungo", cosi' non si torce mai
func _tubo(pts: Array, radii: Array, lungo: Vector3, sides: int, sq: Vector2) -> ArrayMesh:
	var rings: Array = []
	for i in pts.size():
		var tan := ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var fwd := tan.cross(lungo).normalized()
		var side := fwd.cross(tan).normalized()
		var ring: Array = []
		for k in sides:
			var a := TAU * k / sides
			ring.append((pts[i] as Vector3) + side * cos(a) * float(radii[i]) * sq.x + fwd * sin(a) * float(radii[i]) * sq.y)
		rings.append(ring)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rings.size() - 1:
		for k in sides:
			var k2 := (k + 1) % sides
			for v: Vector3 in [rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i][k], rings[i + 1][k2], rings[i + 1][k]]:
				st.add_vertex(v)
	for k in sides:
		var k2 := (k + 1) % sides
		for v: Vector3 in [pts[-1], rings[-1][k], rings[-1][k2], pts[0], rings[0][k2], rings[0][k]]:
			st.add_vertex(v)
	return st.commit()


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
		if q[5] == "Testa" and q[1] != _chioma and q[0] is SphereMesh and (q[0] as SphereMesh).radius < 0.06:
			z_min = minf(z_min, (q[2] as Vector3).z)
	for q: Array in parts:
		if q[5] == "Testa" and q[1] != _chioma and q[0] is SphereMesh and (q[0] as SphereMesh).radius < 0.06:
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
	if forma.has("palpebre"):      # palpebre di carne calate verso il naso: lo sguardo e' cattivo, non stupito
		cur = "Testa"
		for q: Array in parts.duplicate():
			if q[5] == "Testa" and q[1] in LUCE and q[0] is SphereMesh and (q[0] as SphereMesh).radius < 0.06:
				var oc: Vector3 = q[2]
				var s := signf(oc.x - centro.x)
				var l := r_max * 0.34
				P_(loft([oc + Vector3(-s * l, -0.02 * r_max, r_max * 0.10), oc + Vector3(0, r_max * 0.16, r_max * 0.14), oc + Vector3(s * l, r_max * 0.34, -r_max * 0.04)], [r_max * 0.10, r_max * 0.17, r_max * 0.08], 5), str(forma["palpebre"]))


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


## SCHELETRO (rifatto il 2 gen: quello di prima aveva la testa da mascotte e le ossa a tubo). Un morto che si e' alzato male:
## gobbo, col teschio piccolo e allungato proteso in avanti e le orbite incassate sotto l'osso, braccia troppo lunghe con le dita
## ad artiglio, costole che girano attorno a un petto nero, brandelli di sudario. Le braccia sono nodi veri: il colpo si vede.
func _scheletro(p: Dictionary = {}) -> void:
	forma = {}
	var O := "osso_morto"
	var arco := bool(p.get("arco", false))
	for s: float in [-1.0, 1.0]:
		var hip := Vector3(0.085 * s, 0.63, -0.02)
		var kn := Vector3(0.125 * s + 0.015, 0.335, 0.075)
		var ft := Vector3(0.105 * s, 0.05, -0.03)
		var lato := "sx" if s < 0 else "dx"
		grp("Gamba_" + lato, "", hip)
		P_(_osso(hip, kn, 0.019, 1.9), O)
		grp("Stinco_" + lato, "Gamba_" + lato, kn)
		P_(_osso(kn, ft, 0.016, 1.8), O)
		P_(_osso(kn + Vector3(0.022 * s, -0.03, -0.02), ft + Vector3(0.018 * s, 0.01, -0.01), 0.008, 1.3), O)
		grp("Piede_" + lato, "Stinco_" + lato, ft)
		P_(loft([ft + Vector3(0, 0.0, -0.045), ft + Vector3(0, 0.0, 0.03)], [0.022, 0.03], 5, Vector2(1.0, 0.8)), O)
		for i in 3:      # le dita, lunghe e aperte
			var d := Vector3((i - 1) * 0.035 + 0.01 * s, 0, 0)
			P_(loft([ft + d * 0.5 + Vector3(0, 0, 0.02), ft + d + Vector3(0, -0.012, 0.09), ft + d * 1.3 + Vector3(0, -0.042, 0.135)], [0.013, 0.012, 0.004], 4), O)
	grp("Corpo", "", Vector3(0, 0.63, -0.02))
	# il bacino: due ali d'osso attorno a un buco
	for s: float in [-1.0, 1.0]:
		P_(loft([Vector3(0.012 * s, 0.61, -0.055), Vector3(0.085 * s, 0.69, -0.04), Vector3(0.125 * s, 0.68, 0.01), Vector3(0.06 * s, 0.59, 0.05), Vector3(0.0, 0.575, 0.052)], [0.026, 0.040, 0.030, 0.020, 0.014], 5, Vector2(1.0, 0.6)), O)
	# la schiena: una gobba di vertebre, ognuna con la sua spina
	var via := [Vector3(0, 0.63, -0.05), Vector3(0.012, 0.76, -0.085), Vector3(0.0, 0.90, -0.13), Vector3(-0.01, 1.03, -0.135), Vector3(0.0, 1.14, -0.075), Vector3(0.008, 1.20, 0.02), Vector3(0.012, 1.235, 0.10)]
	P_(loft(via, [0.022, 0.020, 0.020, 0.020, 0.019, 0.018, 0.017], 4), O)
	for i in range(1, 12):
		var t := i / 12.0 * (via.size() - 1)
		var k := int(t)
		var q: Vector3 = (via[k] as Vector3).lerp(via[k + 1], t - k)
		var tg := ((via[k + 1] as Vector3) - (via[k] as Vector3)).normalized()
		var fuori := Vector3.RIGHT.cross(tg).normalized() * -1.0
		if fuori.z > 0.0 and fuori.y < 0.0:
			fuori = -fuori
		P_(loft([q, q + fuori * 0.055 - tg * 0.012], [0.024, 0.006], 4, Vector2(1.0, 0.7)), O)
	# il petto: dentro e' nero, e attorno girano le costole fino allo sterno; una e' spezzata, una manca
	P_(loft([Vector3(0, 0.84, -0.055), Vector3(0, 0.96, -0.045), Vector3(0, 1.08, -0.03)], [0.05, 0.088, 0.055], 6, Vector2(1.0, 0.75)), "nero")
	for i in 5:
		var y := 1.10 - 0.062 * i
		var w: float = [0.105, 0.142, 0.158, 0.152, 0.128][i]
		var z0: float = [-0.10, -0.125, -0.13, -0.125, -0.11][i]
		for s: float in [-1.0, 1.0]:
			if i == 3 and s > 0.0:
				continue
			var giro := [Vector3(0.012 * s, y, z0), Vector3(w * 0.75 * s, y + 0.012, z0 - 0.012), Vector3(w * s, y - 0.025, -0.02), Vector3(w * 0.72 * s, y - 0.058, 0.068), Vector3(0.022 * s, y - 0.045, 0.088)]
			if i == 2 and s < 0.0:
				giro.resize(3)
			elif i == 4:
				giro.resize(4)
			var rr := [0.011, 0.014, 0.014, 0.012, 0.010].slice(0, giro.size())
			if giro.size() < 5:
				rr[-1] = 0.005
			P_(loft(giro, rr, 4, Vector2(0.7, 1.25)), O)
	P_(loft([Vector3(0, 1.085, 0.082), Vector3(0.004, 0.99, 0.098), Vector3(0.0, 0.895, 0.090)], [0.024, 0.018, 0.006], 4, Vector2(1.0, 0.5)), O)
	for s: float in [-1.0, 1.0]:      # clavicole (la sinistra piu' alta) e scapole
		var su := 0.025 if s < 0 else -0.015
		P_(loft([Vector3(0.018 * s, 1.09, 0.075), Vector3(0.10 * s, 1.135 + su * 0.6, 0.05), Vector3(0.195 * s, 1.125 + su, -0.02)], [0.013, 0.012, 0.022], 4), O)
		P_(loft([Vector3(0.175 * s, 1.13 + su, -0.05), Vector3(0.115 * s, 1.07 + su, -0.12), Vector3(0.085 * s, 0.95 + su, -0.135)], [0.030, 0.048, 0.006], 4, Vector2(1.0, 0.3)), O)
	# il sudario: un brandello sulla schiena e uno ai fianchi, marci e sfrangiati
	P_(sheet(1.135, 0.60, 0.185, 0.215, 0.95, 7, 3, [0.02, 0.16, 0.05, 0.24, 0.0, 0.11, 0.19, 0.04]), "sudario", Vector3(0.02, 0, -0.03), Vector3(0.06, 0.0, 0.03))
	P_(loft([Vector3(-0.19, 1.13, -0.10), Vector3(-0.13, 1.185, 0.0), Vector3(-0.02, 1.13, 0.095), Vector3(0.075, 1.02, 0.115)], [0.045, 0.062, 0.040, 0.006], 5, Vector2(1.0, 0.45)), "sudario")
	P_(loft([Vector3(0, 0.50, 0.0), Vector3(0, 0.62, -0.005), Vector3(0, 0.69, -0.02)], [0.165, 0.145, 0.118], 9, Vector2(1.0, 0.72), [0.02, 0.15, 0.04, 0.19, 0.0, 0.10, 0.17, 0.03, 0.08], false), "sudario")
	_braccio_osso("dx", Vector3(0.20, 1.11, -0.02), Vector3(0.285, 0.85, -0.075), Vector3(0.225, 0.69, 0.16), O, true)
	var mano := Vector3(0.225, 0.69, 0.16)
	if arco:
		_braccio_osso("sx", Vector3(-0.20, 1.15, -0.02), Vector3(-0.27, 1.0, 0.16), Vector3(-0.15, 0.95, 0.38), O, true)
		grp("Arco", "Avambraccio_sx", Vector3(-0.15, 0.95, 0.38))
		_oggetto("arco", Vector3(-0.15, 0.95, 0.38), Vector3(0.1, 0.1, 0.18), 0.95)
	else:
		_braccio_osso("sx", Vector3(-0.20, 1.15, -0.02), Vector3(-0.30, 0.90, 0.02), Vector3(-0.215, 0.80, 0.27), O, false)
		# la spada: lunga, mangiata dalla ruggine, col filo a morsi e senza un pezzo di guardia
		grp("Spada", "Avambraccio_dx", mano)
		var giu := Vector3(1.32, 0.12, 0.0)
		P_(_lama_rotta(), "ferro_marcio", mano, giu)
		P_(loft([Vector3(0, -0.13, 0), Vector3(0, 0.05, 0)], [0.015, 0.014], 5), "cuoio", mano, giu)
		P_(loft([Vector3(-0.045, 0.055, 0), Vector3(0.095, 0.045, 0)], [0.016, 0.011], 4), "ferro_marcio", mano, giu)
		P_(ball(0.021, 5, 3), "ferro_marcio", mano + Basis.from_euler(giu) * Vector3(0, -0.14, 0))
	_teschio(O)


## un osso vero: sottile nel mezzo, con le teste larghe
func _osso(a: Vector3, b: Vector3, r: float, testa: float) -> ArrayMesh:
	return loft([a.lerp(b, -0.03), a.lerp(b, 0.05), a.lerp(b, 0.2), a.lerp(b, 0.78), a.lerp(b, 0.94), a.lerp(b, 1.03)], [r * 0.9, r * testa, r, r * 0.9, r * testa * 0.9, r * 0.8], 5)


func _braccio_osso(lato: String, sp: Vector3, go: Vector3, ma: Vector3, k: String, pugno: bool) -> void:
	grp("Braccio_" + lato, "Corpo", sp)
	P_(_osso(sp, go, 0.015, 1.9), k)
	grp("Avambraccio_" + lato, "Braccio_" + lato, go)
	var lungo := (ma - go).normalized()
	var di_lato := lungo.cross(Vector3.UP).normalized()
	P_(_osso(go + di_lato * 0.011, ma + di_lato * 0.009, 0.0095, 1.5), k)
	P_(_osso(go - di_lato * 0.012, ma - di_lato * 0.011, 0.0085, 1.5), k)
	var giu := di_lato.cross(lungo)
	if giu.y > 0.0:
		giu = -giu
	P_(loft([ma - lungo * 0.012, ma + lungo * 0.035], [0.020, 0.028], 5, Vector2(1.0, 0.55)), k)
	for i in 4:
		var o := ma + di_lato * (0.026 - 0.0175 * i)
		if pugno:      # chiuse attorno al manico
			P_(loft([o + lungo * 0.025 - giu * 0.014, o + lungo * 0.05 + giu * 0.006, o + lungo * 0.025 + giu * 0.03, o - lungo * 0.002 + giu * 0.024], [0.009, 0.0095, 0.009, 0.005], 4), k)
		else:      # aperte ad artiglio, lunghe il doppio del giusto
			var ap := di_lato * (0.030 - 0.020 * i)
			P_(loft([o + lungo * 0.03, o + lungo * 0.085 + ap * 0.7 - giu * 0.018, o + lungo * 0.135 + ap + giu * 0.012, o + lungo * 0.155 + ap * 1.1 + giu * 0.055], [0.0095, 0.0095, 0.008, 0.002], 4), k)
	if not pugno:
		var po := di_lato * (-0.03 if lato == "sx" else 0.03)
		P_(loft([ma + po * 0.6, ma + po * 1.9 + lungo * 0.04 + giu * 0.01, ma + po * 1.8 + lungo * 0.085 + giu * 0.035], [0.011, 0.010, 0.002], 4), k)


## lama piatta col filo mangiato: pochi vertici, sagoma a denti
func _lama_rotta() -> ArrayMesh:
	var dx := [Vector2(0.030, 0.06), Vector2(0.032, 0.24), Vector2(0.014, 0.28), Vector2(0.031, 0.33), Vector2(0.029, 0.50), Vector2(0.010, 0.55), Vector2(0.026, 0.60), Vector2(0.016, 0.74)]
	var sx := [Vector2(-0.030, 0.06), Vector2(-0.031, 0.24), Vector2(-0.030, 0.28), Vector2(-0.030, 0.33), Vector2(-0.027, 0.50), Vector2(-0.026, 0.55), Vector2(-0.024, 0.60), Vector2(-0.004, 0.70)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z: float in [-1.0, 1.0]:
		for i in dx.size() - 1:
			var m0 := Vector3(0, (dx[i] as Vector2).y, 0.007 * z)      # la costola al centro da' due piani alla lama
			var m1 := Vector3(0, (dx[i + 1] as Vector2).y, 0.007 * z)
			for lato: Array in [[dx[i], dx[i + 1], 1.0], [sx[i], sx[i + 1], -1.0]]:
				var a := Vector3((lato[0] as Vector2).x, (lato[0] as Vector2).y, 0)
				var b := Vector3((lato[1] as Vector2).x, (lato[1] as Vector2).y, 0)
				var tr := [m0, a, b, m0, b, m1]
				if float(lato[2]) * z > 0.0:
					tr.reverse()
				for v: Vector3 in tr:
					st.add_vertex(v)
	return st.commit()


func _teschio(O: String) -> void:
	var c := Vector3(0.012, 1.315, 0.165)
	grp("Testa", "Corpo", Vector3(0.012, 1.235, 0.10))
	var piega := Basis.from_euler(Vector3(0.10, 0.05, 0.10))
	var q := func(x: float, y: float, z: float) -> Vector3: return c + piega * Vector3(x, y, z)
	P_(_anelli([[-1.12, 0.10, 0.40, 0.36], [-0.80, 0.16, 0.80, 0.72], [-0.20, 0.22, 0.98, 0.88], [0.34, 0.20, 0.90, 0.74], [0.68, 0.24, 0.80, 0.46], [0.88, 0.24, 0.62, 0.24]], 0.112, 7, Transform3D(piega, c)), O)
	P_(box(Vector3(0.150, 0.088, 0.075)), "nero", q.call(0.0, -0.018, 0.045), piega.get_euler())      # il buio delle orbite, dietro le ossa della faccia
	# la fronte sporge e scende al centro: le orbite restano sempre in ombra
	for s: float in [-1.0, 1.0]:
		P_(loft([q.call(0.004 * s, 0.018, 0.100), q.call(0.050 * s, 0.036, 0.096), q.call(0.094 * s, 0.024, 0.050), q.call(0.098 * s, -0.020, 0.030)], [0.020, 0.022, 0.018, 0.012], 5), O)
		P_(loft([q.call(0.098 * s, -0.020, 0.015), q.call(0.082 * s, -0.050, 0.070), q.call(0.036 * s, -0.062, 0.100)], [0.012, 0.019, 0.016], 5), O)      # zigomi
	P_(loft([q.call(0, 0.014, 0.104), q.call(0, -0.028, 0.114)], [0.016, 0.011], 4), O)      # setto: sotto resta il buco del naso
	P_(loft([q.call(0, -0.052, 0.060), q.call(0, -0.078, 0.068), q.call(0, -0.104, 0.064)], [0.060, 0.056, 0.046], 6, Vector2(1.0, 0.80)), O)
	P_(loft([q.call(0, -0.072, 0.112), q.call(0, -0.034, 0.108)], [0.017, 0.004], 3), "nero")
	P_(ball(0.0085, 4, 2), "occhi_m", q.call(-0.045, -0.008, 0.087))
	P_(ball(0.006, 4, 2), "occhi_m", q.call(0.047, -0.012, 0.087))
	P_(loft([q.call(0.060, 0.100, -0.005), q.call(0.084, 0.066, 0.018), q.call(0.080, 0.050, -0.018)], [0.005, 0.016, 0.003], 4), "nero")      # la ferita che l'ha ucciso
	for i in 6:
		if i == 4:
			continue      # uno manca
		var a := (i - 2.5) / 2.5
		P_(loft([q.call(a * 0.038, -0.098, 0.104 - absf(a) * 0.024), q.call(a * 0.037, -0.122 - 0.006 * (i % 2), 0.106 - absf(a) * 0.024)], [0.0085, 0.005], 4), "denti_morti")
	grp("Moderno", "Testa", c)      # le cuffie, quando arriva il futuro
	hidden.append("Moderno")
	P_(loft([q.call(-0.112, 0.01, 0.0), q.call(-0.085, 0.105, 0), q.call(0, 0.138, 0), q.call(0.085, 0.105, 0), q.call(0.112, 0.01, 0.0)], [0.011, 0.011, 0.011, 0.011, 0.011], 4), "gomma")
	for s: float in [-1.0, 1.0]:
		P_(ball(0.038, 5, 3), "cartello", q.call(0.112 * s, 0.0, 0.0), Vector3.ZERO, Vector3(0.6, 1, 1))
	# la mandibola: a ferro di cavallo, penzola storta
	grp("Mascella", "Testa", q.call(0.0, -0.055, 0.005))
	var g := Basis.from_euler(Vector3(0.24, 0.0, 0.10))
	var per: Vector3 = q.call(0.0, -0.055, 0.005)
	var w := func(x: float, y: float, z: float) -> Vector3: return per + piega * g * Vector3(x, y, z)
	P_(loft([w.call(-0.080, 0.012, -0.005), w.call(-0.074, -0.062, 0.010), w.call(-0.040, -0.082, 0.082), w.call(0.0, -0.088, 0.100), w.call(0.040, -0.082, 0.082), w.call(0.074, -0.062, 0.010), w.call(0.080, 0.012, -0.005)],
			[0.010, 0.017, 0.018, 0.020, 0.018, 0.017, 0.010], 5), O)
	for i in 5:
		var a := (i - 2) / 2.0
		P_(loft([w.call(a * 0.036, -0.070, 0.094 - absf(a) * 0.020), w.call(a * 0.035, -0.045 - 0.007 * (i % 2), 0.094 - absf(a) * 0.020)], [0.008, 0.004], 4), "denti_morti")


func _mosse_scheletro(lib: AnimationLibrary, p: Dictionary = {}) -> void:
	var co := at("Corpo")
	var bd := gpath("Braccio_dx") + ":rotation"
	var bs := gpath("Braccio_sx") + ":rotation"
	var ad := gpath("Avambraccio_dx") + ":rotation"
	var te := gpath("Testa") + ":rotation"
	var ma := gpath("Mascella") + ":rotation"
	var arco := bool(p.get("arco", false))
	var curvo := 0.5
	# fermo: pende, quasi spento; ogni tanto la testa scatta e la mandibola cede
	var fermo: Array = [
		["Corpo:rotation", [[0.0, Vector3(0.05, 0, 0.03)], [1.3, Vector3(0.10, 0, -0.03)], [2.6, Vector3(0.05, 0, 0.03)]]],
		[te, [[0.0, Vector3(0.10, 0, 0.10)], [1.2, Vector3(0.14, 0.05, 0.12)], [1.3, Vector3(-0.06, -0.34, -0.10)], [1.75, Vector3(-0.04, -0.30, -0.08)], [1.9, Vector3(0.10, 0, 0.10)], [2.6, Vector3(0.10, 0, 0.10)]]],
		[ma, [[0.0, Vector3.ZERO], [1.25, Vector3(0.05, 0, 0)], [1.35, Vector3(0.34, 0, 0.06)], [1.9, Vector3(0.08, 0, 0)], [2.6, Vector3.ZERO]]],
		[bd, [[0.0, Vector3(0.0, 0, 0)], [1.3, Vector3(0.07, 0, 0.03)], [2.6, Vector3(0.0, 0, 0)]]],
		[bs, [[0.0, Vector3(0.04, 0, 0)], [1.5, Vector3(-0.06, 0, -0.04)], [2.6, Vector3(0.04, 0, 0)]]],
	]
	fermo.append_array(_ferme_gambe(2.6, curvo, co, true))
	anim(lib, "fermo", 2.6, true, fermo)
	# cammina: zoppica, piu' peso da una parte, il braccio libero cerca
	var T := 0.78
	var cammina: Array = [
		["Corpo:rotation", [[0.0, Vector3(0.20, 0.06, 0.10)], [T * 0.5, Vector3(0.14, -0.06, -0.05)], [T, Vector3(0.20, 0.06, 0.10)]]],
		[te, [[0.0, Vector3(-0.12, 0, -0.08)], [T * 0.5, Vector3(-0.06, 0.06, 0.10)], [T, Vector3(-0.12, 0, -0.08)]]],
		[ma, [[0.0, Vector3(0.05, 0, 0)], [T * 0.25, Vector3(0.20, 0, 0)], [T * 0.5, Vector3(0.05, 0, 0)], [T * 0.75, Vector3(0.14, 0, 0)], [T, Vector3(0.05, 0, 0)]]],
		[bd, [[0.0, Vector3(0.22, 0, 0.04)], [T * 0.5, Vector3(-0.16, 0, 0)], [T, Vector3(0.22, 0, 0.04)]]],
		[bs, [[0.0, Vector3(-0.42, 0, 0)], [T * 0.5, Vector3(-0.12, 0, -0.08)], [T, Vector3(-0.42, 0, 0)]] if not arco else [[0.0, Vector3(0.10, 0, 0)], [T * 0.5, Vector3(0.22, 0, 0)], [T, Vector3(0.10, 0, 0)]]],
	]
	cammina.append_array(_cammina_gambe(T, 0.42, 0.85, curvo, co))
	anim(lib, "cammina", T, true, cammina)
	var colpo_k: Array = []
	var dur := 0.55
	if arco:      # tende: il braccio dell'arco sale dritto, l'altro tira indietro e lascia
		colpo_k = [
			[bs, [[0.0, Vector3.ZERO], [0.14, Vector3(-0.42, 0.05, 0)], [0.42, Vector3(-0.42, 0.05, 0)], [dur, Vector3.ZERO]]],
			[bd, [[0.0, Vector3.ZERO], [0.14, Vector3(-1.15, -0.25, 0)], [0.32, Vector3(-0.95, -0.05, 0.25)], [0.36, Vector3(-0.60, 0.0, 0.45)], [dur, Vector3.ZERO]]],
			["Corpo:rotation", [[0.0, Vector3(0.05, 0, 0)], [0.16, Vector3(-0.02, 0.26, 0)], [0.42, Vector3(-0.02, 0.26, 0)], [dur, Vector3(0.05, 0, 0)]]],
			[ma, [[0.0, Vector3.ZERO], [0.34, Vector3(0.05, 0, 0)], [0.38, Vector3(0.45, 0, 0)], [dur, Vector3.ZERO]]],
		]
	else:      # la spada sale sopra la testa e cala col peso di tutto il corpo
		colpo_k = [
			[bd, [[0.0, Vector3.ZERO], [0.14, Vector3(-2.35, 0, 0.25)], [0.22, Vector3(-2.45, 0, 0.25)], [0.31, Vector3(-0.55, 0, -0.18)], [0.40, Vector3(-0.35, 0, -0.18)], [dur, Vector3.ZERO]]],
			[ad, [[0.0, Vector3.ZERO], [0.16, Vector3(-0.45, 0, 0)], [0.31, Vector3(0.18, 0, 0)], [dur, Vector3.ZERO]]],
			["Corpo:rotation", [[0.0, Vector3(0.05, 0, 0)], [0.18, Vector3(-0.20, 0.22, 0)], [0.31, Vector3(0.48, -0.26, 0)], [0.40, Vector3(0.44, -0.22, 0)], [dur, Vector3(0.05, 0, 0)]]],
			[bs, [[0.0, Vector3.ZERO], [0.18, Vector3(0.45, 0, -0.35)], [0.32, Vector3(0.15, 0, -0.5)], [dur, Vector3.ZERO]]],
			[te, [[0.0, Vector3.ZERO], [0.18, Vector3(-0.15, -0.1, 0)], [0.31, Vector3(-0.45, 0.1, 0.12)], [dur, Vector3.ZERO]]],
			[ma, [[0.0, Vector3.ZERO], [0.18, Vector3(0.2, 0, 0)], [0.28, Vector3(0.6, 0, 0)], [0.42, Vector3(0.5, 0, 0)], [dur, Vector3.ZERO]]],
		]
	colpo_k.append_array(_ferme_gambe(dur, curvo, co, true))
	anim(lib, "attacco", dur, false, colpo_k)


# ------------------------------------------------------------------ l'abominio
## Piu' corpi cuciti in uno: meta' busto e' di un altro, un rattoppo di carne sulla schiena, il costato aperto; dalla
## spalla destra spunta una testa morta, dalla schiena un terzo braccio. Qui i pezzi che stanno sul busto (prima della
## piega della schiena) e i perni degli innesti; _innesti li riempie a piega fatta.
func _cuciti(p: Dictionary, rot: Vector3) -> void:
	var h := float(p.get("h", 1.0))
	for q: Array in parts.duplicate():      # via le vecchie cuciture dritte e la palla della gobba
		if q[5] == "Corpo" and q[0] != busto["mesh"]:
			parts.erase(q)
	cur = "Corpo"
	var su := [0.0, 0.2, 0.4, 0.6, 0.75, 0.88, 1.0, 1.1, 1.2]
	# il confine fra i due corpi serpeggia: davanti e sulla schiena
	var davanti := [5.0, 5.6, 7.0, 7.6, 6.6, 5.8, 6.4, 6.6, 6.6]
	var dietro := [19.5, 18.8, 17.2, 16.6, 17.8, 19.0, 18.6, 18.0, 18.0]
	var piu: Array = []      # sezioni piu' fitte: la pelle deve seguire le spalle senza farsi bucare
	var piu_d: Array = []
	var piu_s: Array = []
	for i in 25:
		var u := i / 3.0
		var j0 := mini(int(u), su.size() - 2)
		piu.append(lerpf(su[j0], su[j0 + 1], u - j0))
		piu_d.append(lerpf(davanti[j0], davanti[j0 + 1], u - j0))
		piu_s.append(lerpf(dietro[j0], dietro[j0 + 1], u - j0))
	_pelle_cucita(piu, piu_d, piu_s, 0.036 * h, "ghoul", rot)
	var via_d: Array = []
	var via_s: Array = []
	for i in su.size():
		via_d.append([su[i], davanti[i]])
		via_s.append([su[i], dietro[i]])
	_cucitura(via_d, 0.034 * h, 13, 0.036 * h, rot)
	_cucitura(via_s, 0.034 * h, 15, 0.05 * h, rot)
	# il rattoppo sulla spalla destra, da dietro
	_pelle_cucita([0.5, 0.66, 0.82, 0.96], [20.4, 20.0, 20.2, 20.8], [23.8, 24.6, 24.4, 23.4], 0.018 * h, "carne", rot)
	_cucitura([[0.5, 20.4], [0.66, 20.0], [0.82, 20.2], [0.96, 20.8], [0.96, 23.4], [0.82, 24.4], [0.66, 24.6], [0.5, 23.8], [0.5, 20.4]], 0.022 * h, 16, 0.026 * h, rot)
	# il costato aperto, davanti a destra
	_pelle_cucita([0.36, 0.48, 0.6, 0.72], [2.6, 1.6, 1.4, 2.4], [3.6, 5.2, 5.4, 4.4], 0.006 * h, "rosso_s", rot)
	for i in 4:
		var t := 0.41 + 0.085 * i
		var a: float = [2.0, 1.2, 1.1, 1.7][i]
		var b: float = [4.4, 5.3, 5.5, 4.8][i]
		var pp: Array = []
		for j in 5:
			pp.append(_dove(t - 0.02 * sin(PI * j / 4.0), lerpf(a, b, j / 4.0), (0.0 if j in [0, 4] else 0.022) * h))
		P_(_tubo(pp, [0.008 * h, 0.014 * h, 0.015 * h, 0.012 * h, 0.006 * h], Vector3.UP, 5, Vector2.ONE), "osso", Vector3.ZERO, rot)
	grp("Testa_morta", "Corpo", _dove(0.98, 23.0, -0.05 * h))
	grp("Braccio_terzo", "Corpo", _dove(0.86, 15.0, -0.05 * h))
	cur = "Corpo"


## un lembo di pelle sul busto fra due confini, coi bordi che rientrano nella carne
func _pelle_cucita(quote: Array, da: Array, a: Array, fuori: float, k: String, rot: Vector3) -> void:
	const N := 18
	var righe: Array = []
	for i in quote.size():
		var orlo_v: bool = i == 0 or i == quote.size() - 1
		var riga: Array = []
		for j in N + 1:
			riga.append(_dove(quote[i], lerpf(da[i], a[i], float(j) / N), -0.006 if (orlo_v or j == 0 or j == N) else fuori))
		righe.append(riga)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in righe.size() - 1:
		for j in N:
			for v: Vector3 in [righe[i][j], righe[i][j + 1], righe[i + 1][j + 1], righe[i][j], righe[i + 1][j + 1], righe[i + 1][j]]:
				st.add_vertex(v)
	P_(st.commit(), k, Vector3.ZERO, rot)


## filo grosso lungo una via [quota, lato] sul busto, con i punti di traverso, ognuno storto a modo suo
func _cucitura(via: Array, fuori: float, punti: int, largo: float, rot: Vector3) -> void:
	var rg := RandomNumberGenerator.new()
	rg.seed = hash(chi) + punti
	var dove := func(u: float) -> Vector3:
		var j0 := mini(int(u), via.size() - 2)
		return _dove(lerpf(via[j0][0], via[j0 + 1][0], u - j0), lerpf(via[j0][1], via[j0 + 1][1], u - j0), fuori)
	var fine := float(via.size() - 1)
	var filo: Array = []
	var raggi: Array = []
	for i in punti * 2 + 1:
		filo.append(dove.call(fine * i / (punti * 2.0)))
		raggi.append(largo * 0.16)
	P_(_tubo(filo, raggi, Vector3(0.3, 0.2, 0.93).normalized(), 4, Vector2.ONE), "nero", Vector3.ZERO, rot)
	for i in punti:
		var u := fine * (i + 0.5) / punti
		var c: Vector3 = dove.call(u)
		var tan: Vector3 = ((dove.call(minf(u + 0.1, fine)) as Vector3) - (dove.call(maxf(u - 0.1, 0.0)) as Vector3)).normalized()
		var nor := Vector3(c.x, 0.0, c.z - (busto["pts"][1] as Vector3).z).normalized()
		var tr := (tan.cross(nor).normalized() + tan * rg.randf_range(-0.35, 0.35)).normalized() * largo * rg.randf_range(0.75, 1.25)
		P_(_tubo([c - tr - nor * largo * 0.3, c - tr * 0.6 + nor * largo * 0.12, c + tr * 0.6 + nor * largo * 0.12, c + tr - nor * largo * 0.3],
				[largo * 0.13, largo * 0.17, largo * 0.17, largo * 0.13], nor, 4, Vector2.ONE), "nero", Vector3.ZERO, rot)


## la testa morta e il terzo braccio, sui perni gia' portati dalla piega della schiena
func _innesti(p: Dictionary) -> void:
	var h := float(p.get("h", 1.0))
	# --- la testa: ciondola di lato, occhi vuoti, bocca aperta
	var n: Vector3 = groups["Testa_morta"][1]
	cur = "Testa_morta"
	var r := 0.118 * h
	var c := n + Vector3(0.1, 0.17, 0.06) * h
	P_(_tubo([n - Vector3(0.02, 0.05, 0) * h, n + Vector3(0.02, 0.06, 0.0) * h, c - Vector3(0.01, 0.04, 0.03) * h], [0.085 * h, 0.055 * h, 0.045 * h], Vector3.RIGHT, 8, Vector2.ONE), "carne")
	var giro := Vector3(0.3, 0.1, -0.5)
	var facce: PackedVector3Array
	var cranio := _anelli(TESTE["scarna"]["anelli"], r, int(TESTE["scarna"]["lati"]), Transform3D.IDENTITY)
	facce = cranio.get_faces()
	P_(cranio, "carne", c, giro)
	var base := Basis.from_euler(giro)
	var sulla_faccia := func(x: float, y: float) -> Vector3:
		var z := 0.5 * r
		for k in range(0, facce.size(), 3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(x, y, 3.0 * r), Vector3(0, 0, -1), facce[k], facce[k + 1], facce[k + 2])
			if hit != null:
				z = maxf(z, (hit as Vector3).z)
		return c + base * Vector3(x, y, z)
	P_(ball(r * 0.33, 6, 4), "nero", sulla_faccia.call(-r * 0.32, r * 0.05), giro, Vector3(1.0, 1.25, 0.4))
	P_(ball(r * 0.27, 6, 4), "nero", sulla_faccia.call(r * 0.3, r * 0.0), giro, Vector3(1.15, 1.0, 0.4))
	P_(ball(r * 0.09, 5, 3), "osso", sulla_faccia.call(-r * 0.3, r * 0.1), giro, Vector3(1.0, 1.0, 1.4))
	P_(ball(r * 0.27, 6, 4), "nero", sulla_faccia.call(r * 0.02, -r * 0.78), giro, Vector3(0.85, 1.25, 0.45))
	for i in 3:
		var d: Vector3 = sulla_faccia.call(r * (-0.12 + 0.13 * i), -r * 0.55)
		P_(_tubo([d, d + base * Vector3(0, -r * (0.16 + 0.05 * (i % 2)), r * 0.03)], [r * 0.05, r * 0.02], base.x, 4, Vector2.ONE), "denti")
	for i in 6:      # ciocche rade e unte, incollate al cranio e penzolanti dalla nuca
		var aa := lerpf(-1.0, 1.0, i / 5.0)
		var lungo := 0.75 + 0.35 * (i % 3)
		P_(_tubo([c + base * Vector3(aa * 0.35, 0.86, 0.1) * r, c + base * Vector3(aa * 0.75, 0.72, -0.5) * r, c + base * Vector3(aa * 0.8, 0.1, -0.95) * r, c + base * Vector3(aa * 0.75, 0.1 - lungo, -1.0) * r + Vector3(0, -0.3, 0) * r],
				[r * 0.05, r * 0.15, r * 0.13, 0.002], base.x, 5, Vector2(1.0, 0.5)), "inchiostro")
	_collare(n + Vector3(0.012, 0.035, 0.0) * h, Vector3(0.1, 1.0, 0.0).normalized(), 0.066 * h, 9, h)
	# --- il terzo braccio: magro, esce dalla schiena, il gomito in alto e la mano che cerca
	var s: Vector3 = groups["Braccio_terzo"][1]
	var g := s + Vector3(-0.24, 0.17, -0.17) * h
	var m := g + Vector3(-0.2, -0.05, 0.2) * h
	cur = "Braccio_terzo"
	var a := (g - s).normalized()
	var b := (m - g).normalized()
	var rb := 0.046 * h
	var asse := Vector3.UP
	P_(_tubo([s - a * 0.05 * h, s + a * 0.03 * h, s + a * 0.12 * h, g - a * 0.05 * h, g, g + a * 0.025 * h], [rb * 1.6, rb * 1.5, rb * 1.15, rb * 0.8, rb * 0.85, rb * 0.4], asse, 8, Vector2.ONE), "carne")
	_collare(s + a * 0.05 * h, a, rb * 1.42, 8, h)
	grp("Avambraccio_terzo", "Braccio_terzo", g)
	var l2 := g.distance_to(m)
	P_(_tubo([g - b * rb * 0.6, g, g + b * l2 * 0.3, g + b * l2 * 0.75, m], [rb * 0.4, rb * 0.85, rb * 0.92, rb * 0.66, rb * 0.55], asse, 8, Vector2.ONE), "carne")
	var q := p.duplicate()
	q["pelle"] = "carne"
	_mano_libera(q, m, b, -1.0, true, h, 0.05)
	# il braccio sinistro e' di un altro: cucito alla spalla
	for lato: String in ["sx"]:
		cur = "Braccio_" + lato
		var pr: Vector3 = groups[cur][1]
		var go: Vector3 = groups["Avambraccio_" + lato][1]
		var dd := (go - pr).normalized()
		_collare(pr + dd * pr.distance_to(go) * 0.66, dd, 0.058 * 1.45 * 1.12 * float(p.get("w", 1.0)) * h, 9, h)


## giro di filo e punti attorno a un moncone
func _collare(c: Vector3, asse: Vector3, r: float, punti: int, h: float) -> void:
	var x := asse.cross(Vector3.BACK if absf(asse.z) < 0.7 else Vector3.RIGHT).normalized()
	var y := asse.cross(x).normalized()
	var giro: Array = []
	var raggi: Array = []
	for i in 13:
		var an := TAU * i / 12.0
		giro.append(c + (x * cos(an) + y * sin(an)) * r)
		raggi.append(0.006 * h)
	P_(_tubo(giro, raggi, asse, 4, Vector2.ONE), "nero")
	for i in punti:
		var an := TAU * i / punti
		var d := x * cos(an) + y * sin(an)
		var v := (asse + d.cross(asse) * (0.3 if i % 2 == 0 else -0.25)).normalized() * 0.032 * h
		P_(_tubo([c + d * r * 0.93 - v, c + d * (r + 0.006 * h), c + d * r * 0.93 + v], [0.005 * h, 0.0075 * h, 0.005 * h], d, 4, Vector2.ONE), "nero")


## la testa morta ciondola e il terzo braccio brancola per conto suo, fuori tempo rispetto al resto
func _vita_propria(root: Node3D) -> void:
	var an := root.find_child("Mosse", true, false) as AnimationPlayer
	var mosse := {      # tempi da 0 a 1; il primo e l'ultimo uguali, per il giro
		"fermo": {"Testa_morta": [[0.0, 0, 0, 0], [0.3, 0.1, 0, -0.08], [0.55, 0.14, 0.1, -0.1], [0.6, -0.12, -0.35, 0.1], [0.72, -0.1, -0.3, 0.1], [1.0, 0, 0, 0]],
			"Braccio_terzo": [[0.0, 0, 0, 0], [0.18, 0.1, 0.25, 0.12], [0.26, 0.02, 0.4, -0.05], [0.6, 0.12, -0.15, 0.1], [0.85, -0.05, 0.05, -0.08], [1.0, 0, 0, 0]],
			"Braccio_terzo/Avambraccio_terzo": [[0.0, 0, 0, 0], [0.16, 0.3, 0.5, 0.0], [0.24, -0.1, 0.2, 0.2], [0.34, 0.25, 0.55, 0.0], [0.65, -0.2, -0.3, 0.1], [1.0, 0, 0, 0]]},
		"cammina": {"Testa_morta": [[0.0, 0.1, 0, -0.14], [0.25, -0.08, 0, 0.0], [0.5, 0.12, 0, 0.14], [0.75, -0.08, 0, 0.0], [1.0, 0.1, 0, -0.14]],
			"Braccio_terzo": [[0.0, 0, 0.1, 0.1], [0.35, 0.1, 0.35, -0.1], [0.7, -0.1, -0.1, 0.05], [1.0, 0, 0.1, 0.1]],
			"Braccio_terzo/Avambraccio_terzo": [[0.0, 0.1, 0.2, 0], [0.4, -0.25, 0.6, 0.1], [0.55, 0.2, 0.3, 0.0], [0.8, 0.0, -0.2, 0.1], [1.0, 0.1, 0.2, 0]]},
		"attacco": {"Testa_morta": [[0.0, 0, 0, 0], [0.3, -0.45, 0, 0.1], [0.6, 0.45, 0, -0.1], [1.0, 0, 0, 0]],
			"Braccio_terzo": [[0.0, 0, 0, 0], [0.3, -0.2, -0.45, -0.25], [0.6, 0.25, 0.7, 0.2], [1.0, 0, 0, 0]],
			"Braccio_terzo/Avambraccio_terzo": [[0.0, 0, 0, 0], [0.3, 0, -0.5, 0], [0.6, 0.2, 0.7, 0], [1.0, 0, 0, 0]]}}
	for nome: String in mosse:
		if an == null or not an.has_animation(nome):
			continue
		var am := an.get_animation(nome)
		for nodo: String in mosse[nome]:
			var t := am.add_track(Animation.TYPE_VALUE)
			am.track_set_path(t, "Verso/Corpo/" + nodo + ":rotation")
			for kk: Array in mosse[nome][nodo]:
				am.track_insert_key(t, float(kk[0]) * am.length, Vector3(kk[1], kk[2], kk[3]))
