class_name FabbricaPersonaggi
extends RefCounted
## La fabbrica dei personaggi "disegnati male" (stile A pennarello, scelto il 5 dic). Da una ricetta (modello base +
## parametri, in data/personaggi.json) costruisce la figura: Verso > gruppi snodati (Corpo, Testa, Braccio_dx, ...)
## con le parti dentro, e un AnimationPlayer "Mosse" (fermo, cammina, attacco) che va a scatti (anima_a_scatti.gd).
## Colori e contorno: shaders/disegno*.gdshader. Le figure guardano verso +Z (il gioco le gira da se').
## Oggetti moderni: nei nodi "Moderno*"; quel che sostituiscono sta in "Antico*". Il gioco mostra i moderni solo quando
## le anomalie temporali sono cominciate (Chrono.eighties() >= 0.3, w3d_skin._disegno_epoca).
## La usano scripts/personaggi_costruisci.gd (da riga di comando) e il laboratorio (scenes/laboratorio).

const DIR := "res://scenes/personaggi/"
const RICETTE_FILE := "res://data/personaggi.json"
const MODELLI := ["umano", "quadrupede", "uccello", "ragno", "rospo", "fuoco", "libro", "eroe", "bestia", "scheletro", "troll", "melma", "pipistrello", "mano", "occhio", "balena", "petunie", "falcon"]

const C := {
	"viola": "3a2f52", "viola_s": "1c1628", "rosso": "7a2a36", "rosso_s": "3a1218", "oro": "b09040", "occhi": "ffd84a",
	"occhi_freddi": "cfeaff", "nero": "060509", "acciaio": "9aa4b0", "pelle": "5a6a3a", "pelle_s": "2a3420", "denti": "e8e0c8", "occhi_m": "ff4a2a",
	"osso_morto": "a8997a", "osso_morto_s": "2e281f", "denti_morti": "b8a67c", "denti_morti_s": "4a3e28", "sudario": "4a4238", "sudario_s": "1a1612", "ferro_marcio": "6e5a48", "ferro_marcio_s": "241a14", "osso": "d8ceb0", "osso_s": "5e5644", "troll": "5e6c7c", "troll_s": "262e3a", "melma": "7a9a2a", "melma_s": "2e3e10",
	"pipi": "463a46", "pipi_s": "161218", "cartello": "c0323c", "cartello_s": "4a1016", "metallo": "70747a", "gomma": "1c1a1e",
	"legno": "6a4a30", "legno_s": "2e1e14", "ruggine": "8a6a4a", "ruggine_s": "3a2618",
}
const LUCE := ["occhi", "occhi_freddi", "occhi_m", "fuoco", "laser", "tron_luce", "tron_luce_r", "tron_luce_g"]

var fill_sh: Shader
var line_sh: Shader
var line0: ShaderMaterial
var line1: ShaderMaterial
var mats := {}

var groups := {}         # nome -> [padre, perno]
var order: Array = []
var parts: Array = []    # [mesh, colore, posizione, rotazione, scala, gruppo]
var zampe_riposo := {}   # zampe snodate: indice -> [anca/spalla, ginocchio/gomito, garretto/polso, cuscinetto, davanti]
var cur := ""

var slancio := 1.0        # ampiezza degli attacchi dell'umano

func _init() -> void:
	fill_sh = load("res://shaders/disegno.gdshader")
	line_sh = load("res://shaders/disegno_linea.gdshader")
	line0 = ShaderMaterial.new()
	line0.shader = line_sh
	line0.set_shader_parameter("passata", 0)
	line0.set_shader_parameter("spessore", 3.5)
	line1 = ShaderMaterial.new()
	line1.shader = line_sh
	line1.set_shader_parameter("passata", 1)
	line0.next_pass = line1
	_valori(line0)
	_valori(line1)


## tutte le ricette, nell'ordine del file: nome -> {"base": modello, "param": {...}}
static func ricette() -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(RICETTE_FILE))
	return d if d is Dictionary else {}


static func salva_ricette(r: Dictionary) -> void:
	var f := FileAccess.open(RICETTE_FILE, FileAccess.WRITE)
	f.store_string(JSON.stringify(r, "	", false))
	f.close()


## la figura pronta (non ancora in una scena salvata): "seme" cambia le storture, "slancio" l'ampiezza dell'attacco
func costruisci(nm: String, base: String, prm: Dictionary) -> Node3D:
	groups.clear()
	order.clear()
	parts.clear()
	hidden.clear()
	zampe_riposo.clear()
	rng.seed = hash(nm) + int(prm.get("seme", 0)) * 7919
	slancio = float(prm.get("slancio", 1.0))
	call("_" + base, prm)
	var root := _assemble(nm.capitalize(), -PI / 2.0 if base == "bestia" else 0.0)
	var ap := AnimationPlayer.new()
	ap.name = "Mosse"
	ap.set_script(load("res://scripts/anima_a_scatti.gd"))
	root.add_child(ap)
	ap.owner = root
	var lib := AnimationLibrary.new()
	call("_mosse_" + base, lib, prm)
	ap.add_animation_library("", lib)
	ap.autoplay = "fermo"
	return root


## costruisce e salva scenes/personaggi/<nome>.tscn
func salva(nm: String, base: String, prm: Dictionary) -> int:
	var root := costruisci(nm, base, prm)
	var ps := PackedScene.new()
	ps.pack(root)
	var err := ResourceSaver.save(ps, DIR + nm + ".tscn")
	root.free()
	return err


# ------------------------------------------------------------------ forme
static func loft(pts: Array, radii: Array, sides: int, squash := Vector2.ONE, drop: Array = [], cap_end := true, twist := 0.0) -> ArrayMesh:
	var rings: Array = []
	for i in pts.size():
		var p: Vector3 = pts[i]
		var tan: Vector3
		if i == 0:
			tan = (pts[1] as Vector3) - p
		elif i == pts.size() - 1:
			tan = p - (pts[i - 1] as Vector3)
		else:
			tan = (pts[i + 1] as Vector3) - (pts[i - 1] as Vector3)
		tan = tan.normalized()
		var side := Vector3.RIGHT
		var fwd := tan.cross(side).normalized()
		side = fwd.cross(tan).normalized()
		var ring: Array = []
		for k in sides:
			var a := TAU * k / sides + twist
			var v := p + side * cos(a) * float(radii[i]) * squash.x + fwd * sin(a) * float(radii[i]) * squash.y
			if i == 0 and not drop.is_empty():
				v.y -= float(drop[k % drop.size()])
			ring.append(v)
		rings.append(ring)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rings.size() - 1:
		for k in sides:
			var a: Vector3 = rings[i][k]
			var b: Vector3 = rings[i][(k + 1) % sides]
			var c: Vector3 = rings[i + 1][(k + 1) % sides]
			var d: Vector3 = rings[i + 1][k]
			for v in [a, b, c, a, c, d]:
				st.add_vertex(v)
	if cap_end:
		var last: Array = rings[rings.size() - 1]
		var ctr: Vector3 = pts[pts.size() - 1]
		for k in sides:
			for v in [ctr, last[k], last[(k + 1) % sides]]:
				st.add_vertex(v)
	return st.commit()


static func sheet(top_y: float, bottom_y: float, r_top: float, r_bottom: float, arc: float, cols: int, rows: int, fringe: Array) -> ArrayMesh:
	var grid: Array = []
	for j in rows + 1:
		var u := float(j) / rows
		var y := lerpf(top_y, bottom_y, u)
		var r := lerpf(r_top, r_bottom, pow(u, 0.8))
		var row: Array = []
		for i in cols + 1:
			var a := PI + lerpf(-arc, arc, float(i) / cols)
			var v := Vector3(sin(a) * r, y, cos(a) * r * 0.85)
			if j == rows:
				v.y -= float(fringe[i % fringe.size()])
			row.append(v)
		grid.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rows:
		for i in cols:
			var a: Vector3 = grid[j][i]
			var b: Vector3 = grid[j][i + 1]
			var c: Vector3 = grid[j + 1][i + 1]
			var d: Vector3 = grid[j + 1][i]
			for v in [a, b, c, a, c, d]:
				st.add_vertex(v)
	return st.commit()


static func ball(r: float, seg := 6, rings := 4) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = seg
	s.rings = rings
	return s


static func box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


## normali lisce per posizione (il contorno si gonfia senza strappi agli spigoli); il colore usa facce piatte
static func smooth(m: Mesh) -> ArrayMesh:
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx := PackedInt32Array()
	if a[Mesh.ARRAY_INDEX] != null:
		idx = a[Mesh.ARRAY_INDEX]
	if idx.is_empty():
		idx.resize(v.size())
		for i in v.size():
			idx[i] = i
	var acc := {}
	for t in range(0, idx.size(), 3):
		var p0 := v[idx[t]]
		var p1 := v[idx[t + 1]]
		var p2 := v[idx[t + 2]]
		var fn := (p1 - p0).cross(p2 - p0)
		for p in [p0, p1, p2]:
			var k := Vector3i((p * 1000.0).round())
			acc[k] = acc.get(k, Vector3.ZERO) + fn
	var nr := PackedVector3Array()
	nr.resize(v.size())
	for i in v.size():
		var s: Vector3 = acc.get(Vector3i((v[i] * 1000.0).round()), Vector3.UP)
		nr[i] = s.normalized() if s.length() > 1e-9 else Vector3.UP
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	b[Mesh.ARRAY_VERTEX] = v
	b[Mesh.ARRAY_NORMAL] = nr
	b[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
	return am


func lo(pts: Array, r: Array, sides: int, sq := Vector2.ONE, drop: Array = [], cap := true, tw := 0.0) -> ArrayMesh:
	return loft(pts, r, sides, sq, drop, cap, tw)


## lama d'ascia o di mannaia, nel piano xy: sezioni [x, sotto, sopra, mezzo spessore] dal manico al filo
func _lama(sez: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring: Array = []
	for s: Array in sez:
		ring.append([Vector3(s[0], s[1], -s[3]), Vector3(s[0], s[2], -s[3]), Vector3(s[0], s[2], s[3]), Vector3(s[0], s[1], s[3])])
	var verso := float(sez[-1][0]) > 0.0
	for i in ring.size() - 1:
		for k in 4:
			var q := [ring[i][k], ring[i][(k + 1) % 4], ring[i + 1][(k + 1) % 4], ring[i + 1][k]]
			for t: int in ([0, 1, 2, 0, 2, 3] if verso else [0, 2, 1, 0, 3, 2]):
				st.add_vertex(q[t])
	return st.commit()


func grp(nm: String, parent: String, pivot: Vector3) -> void:
	if not groups.has(nm):
		groups[nm] = [parent, pivot]
		order.append(nm)
	cur = nm


func P_(m: Mesh, k: String, pos := Vector3.ZERO, rot := Vector3.ZERO, sc := Vector3.ONE) -> void:
	parts.append([m, k, pos, rot, sc, cur])


func _mat(k: String) -> ShaderMaterial:
	if mats.has(k):
		return mats[k]
	var m := ShaderMaterial.new()
	m.resource_name = k
	m.shader = fill_sh
	var c := Color(col_of(k))
	m.set_shader_parameter("col", c)
	m.set_shader_parameter("col_s", Color(col_of(k + "_s")) if has_col(k + "_s") else c.darkened(0.55))
	if k in LUCE:
		m.set_shader_parameter("luce", true)
	else:
		m.next_pass = line0
	_valori(m)
	mats[k] = m
	return m


## ogni parametro dello shader scritto per intero: quelli lasciati vuoti finiscono nella scena come null e valgono zero
## (niente contorno, niente tremolio, niente colore fuori dai bordi)
## (senza grafica, --headless, il motore non sa dire i valori predefiniti: stanno qui, uguali a quelli degli shader)
const PREDEFINITI := {"passata": 0, "spessore": 3.5, "boil": 0.012, "fps": 7.0, "spinta": 0.04, "luce": false, "fuori_bordo": Vector2(4.0, -3.0),
	"mondo": 0.0, "luce_k": 1.6, "floor_min": 0.62, "fade_a": 54.0, "fade_b": 72.0, "hero_glow": 1.0, "lamp_cap": 0.0}


static func _valori(m: ShaderMaterial) -> void:
	for u: Dictionary in m.shader.get_shader_uniform_list():
		var nm: String = u["name"]
		if m.get_shader_parameter(nm) == null and PREDEFINITI.has(nm):
			m.set_shader_parameter(nm, PREDEFINITI[nm])


func _assemble(nm: String, yaw: float) -> Node3D:
	var root := Node3D.new()
	root.name = nm
	var verso := Node3D.new()
	verso.name = "Verso"
	verso.rotation.y = yaw
	root.add_child(verso)
	verso.owner = root
	var nodes := {"": verso}
	var pivots := {"": Vector3.ZERO}
	for g in order:
		var par: String = groups[g][0]
		var pv: Vector3 = groups[g][1]
		var n := Node3D.new()
		n.name = g
		n.position = pv - (pivots[par] as Vector3)
		n.visible = not hidden.has(g)
		(nodes[par] as Node3D).add_child(n)
		n.owner = root
		nodes[g] = n
		pivots[g] = pv
	var count := {}
	for p: Array in parts:
		var g: String = p[5]
		var k: String = p[1]
		var mi := MeshInstance3D.new()
		var key: String = g + "_" + k
		count[key] = int(count.get(key, 0)) + 1
		mi.name = "%s_%d" % [k.capitalize(), count[key]]
		mi.mesh = smooth(p[0])
		mi.material_override = _mat(k)
		mi.position = (p[2] as Vector3) - (pivots[g] as Vector3)
		mi.rotation = p[3]
		mi.scale = p[4]
		(nodes[g] as Node3D).add_child(mi)
		mi.owner = root
	return root


## una mossa: tracce [percorso:proprieta', [[tempo, valore], ...]]
func anim(lib: AnimationLibrary, nm: String, length: float, loop: bool, tracks: Array) -> void:
	var a := Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	for t: Array in tracks:
		var ti := a.add_track(Animation.TYPE_VALUE)
		a.track_set_path(ti, NodePath("Verso/" + str(t[0])))
		a.track_set_interpolation_type(ti, Animation.INTERPOLATION_CUBIC)
		for key: Array in t[1]:
			a.track_insert_key(ti, float(key[0]), key[1])
	lib.add_animation(nm, a)


## posizione di riposo di un gruppo (relativa al padre) + spostamento
func at(g: String, off := Vector3.ZERO) -> Vector3:
	var par: String = groups[g][0]
	var pp: Vector3 = Vector3.ZERO if par == "" else groups[par][1]
	return (groups[g][1] as Vector3) - pp + off


# ------------------------------------------------------------------ gambe col ginocchio
## Una gamba: Gamba_<lato> (anca) > Stinco_<lato> (ginocchio) > Piede_<lato> (caviglia). Il piede si aggiunge dopo,
## nel gruppo che resta corrente.
func _gamba(lato: String, hip: Vector3, kn: Vector3, ft: Vector3, radii: Array, sides: int, k: String, rotula: float) -> void:
	grp("Gamba_" + lato, "", hip)
	P_(lo([hip, kn], [radii[0], radii[1]], sides), k)
	grp("Stinco_" + lato, "Gamba_" + lato, kn)
	P_(lo([kn, ft], [radii[1], radii[2]], sides), k)
	P_(ball(rotula, 5, 3), k, kn)      # chiude la giuntura quando si piega
	grp("Piede_" + lato, "Stinco_" + lato, ft)


## il passo a ottavi di ciclo per la gamba sinistra (la destra e' sfasata di mezzo): da 0 a 4 appoggia e spinge,
## da 4 a 8 torna avanti. Anca: negativa = avanti (in parti dell'ampiezza). Ginocchio: positivo = piegato.
## Piede: inclinazione rispetto a terra, positiva = punta in giu'.
const PASSO_ANCA := [-1.0, -0.6, -0.1, 0.45, 0.9, 0.45, -0.35, -1.0]
const PASSO_GINOCCHIO := [0.06, 0.3, 0.12, 0.08, 0.45, 1.05, 0.95, 0.35]
const PASSO_PIEDE := [-0.25, 0.0, 0.0, 0.0, 0.4, 0.3, 0.05, -0.15]


## quanto scende l'anca dal riposo perche' il piede d'appoggio resti a terra
func _calo(lato: String, anca: float, gin: float) -> float:
	var coscia: float = (groups["Gamba_" + lato][1] as Vector3).y - (groups["Stinco_" + lato][1] as Vector3).y
	var stinco: float = (groups["Stinco_" + lato][1] as Vector3).y - (groups["Piede_" + lato][1] as Vector3).y
	return coscia + stinco - coscia * cos(anca) - stinco * cos(anca + gin)


## una posa delle due gambe, aggiunta alle chiavi (percorso -> [[tempo, valore]]); "pose": lato -> [anca, ginocchio, piede]
func _chiavi_gambe(chiavi: Dictionary, t: float, pose: Dictionary, giu: Vector3) -> void:
	for lato: String in ["sx", "dx"]:
		var q: Array = pose[lato]
		var v := [["Gamba_" + lato, ":position", at("Gamba_" + lato, giu)], ["Gamba_" + lato, ":rotation", Vector3(q[0], 0, 0)],
				["Stinco_" + lato, ":rotation", Vector3(q[1], 0, 0)], ["Piede_" + lato, ":rotation", Vector3(q[2], 0, 0)]]
		for e: Array in v:
			var path: String = gpath(e[0]) + str(e[1])
			if not chiavi.has(path):
				chiavi[path] = []
			(chiavi[path] as Array).append([t, e[2]])


func _tracce(chiavi: Dictionary) -> Array:
	var tr: Array = []
	for path: String in chiavi:
		tr.append([path, chiavi[path]])
	return tr


## le gambe che camminano, piu' il busto che sale e scende con loro
func _cammina_gambe(T: float, amp: float, piega: float, curvo: float, co: Vector3) -> Array:
	var chino := curvo * 0.35
	var chiavi := {}
	var corpo: Array = []
	for i in 9:
		var calo := 99.0
		var pose := {}
		for lato: String in ["sx", "dx"]:
			var n := (i + (0 if lato == "sx" else 4)) % 8
			var anca: float = PASSO_ANCA[n] * amp - chino * 0.5
			var gin: float = PASSO_GINOCCHIO[n] * piega + chino
			pose[lato] = [anca, gin, PASSO_PIEDE[n] * piega - anca - gin]
			calo = minf(calo, _calo(lato, anca, gin))
		var giu := Vector3(0, -calo, 0)
		corpo.append([T * i / 8.0, co + giu])
		_chiavi_gambe(chiavi, T * i / 8.0, pose, giu)
	return [["Corpo:position", corpo]] + _tracce(chiavi)


## le gambe a riposo (senza, fermandosi restano a meta' passo); "busto" = rimette a posto anche il Corpo
func _ferme_gambe(durata: float, curvo: float, co: Vector3, busto: bool) -> Array:
	var chino := curvo * 0.35
	var giu := Vector3(0, -_calo("sx", -chino * 0.5, chino), 0)
	var q := [-chino * 0.5, chino, -chino * 0.5]
	var chiavi := {}
	for t: float in [0.0, durata]:
		_chiavi_gambe(chiavi, t, {"sx": q, "dx": q}, giu)
	var tr := _tracce(chiavi)
	if busto:
		tr.append(["Corpo:position", [[0.0, co + giu], [durata, co + giu]]])
	return tr


# ------------------------------------------------------------------ eroe
func _eroe(_p: Dictionary = {}) -> void:
	grp("Corpo", "", Vector3.ZERO)
	P_(lo([Vector3(0, 0.06, 0), Vector3(0.03, 0.45, 0), Vector3(-0.02, 0.85, 0.01)], [0.36, 0.27, 0.17], 5, Vector2(1, 0.85), [0.0, 0.1, 0.02, 0.14, 0.0], true, 0.4), "viola", Vector3.ZERO, Vector3(0, 0, 0.04), Vector3(1.08, 1, 1))
	grp("Piede_sx", "", Vector3(-0.12, 0.04, 0.14))
	P_(ball(0.08, 5, 3), "nero", Vector3(-0.12, 0.04, 0.14), Vector3.ZERO, Vector3(1.0, 0.6, 1.5))
	grp("Piede_dx", "", Vector3(0.13, 0.03, 0.12))
	P_(ball(0.06, 5, 3), "nero", Vector3(0.13, 0.03, 0.12), Vector3(0, 0.5, 0), Vector3(1.0, 0.6, 1.9))
	grp("Testa", "Corpo", Vector3(0, 0.8, 0))
	P_(lo([Vector3(0, 0.78, 0), Vector3(0.02, 1.02, 0), Vector3(0.0, 1.25, -0.06), Vector3(0.12, 1.42, -0.04), Vector3(0.26, 1.42, 0.06), Vector3(0.33, 1.3, 0.12)],
			[0.2, 0.27, 0.19, 0.1, 0.05, 0.0], 5, Vector2(1, 0.95), [], false, 0.3), "viola", Vector3.ZERO, Vector3(0, 0, -0.06))
	P_(ball(0.16, 5, 3), "nero", Vector3(-0.01, 1.03, 0.13), Vector3(0, 0, 0.1), Vector3(1.0, 0.85, 0.5))
	P_(ball(0.035, 4, 2), "occhi", Vector3(-0.07, 1.06, 0.215), Vector3.ZERO, Vector3(1, 1, 0.5))
	P_(ball(0.022, 4, 2), "occhi", Vector3(0.05, 1.03, 0.215), Vector3.ZERO, Vector3(1.4, 0.7, 0.5))
	grp("Mantello", "Corpo", Vector3(0, 0.88, -0.02))
	P_(sheet(0.88, 0.1, 0.18, 0.38, 1.3, 4, 1, [0.0, 0.25, 0.05, 0.12, 0.3]), "rosso", Vector3(0, 0, -0.02), Vector3(0, 0.25, 0.05))
	grp("Braccio_sx", "Corpo", Vector3(-0.2, 0.75, 0))
	P_(lo([Vector3(-0.2, 0.75, 0), Vector3(-0.3, 0.62, 0.06)], [0.07, 0.06], 4, Vector2.ONE, [], true), "viola")
	P_(ball(0.06, 4, 2), "nero", Vector3(-0.31, 0.6, 0.07))
	grp("Braccio_dx", "Corpo", Vector3(0.18, 0.76, 0))
	P_(lo([Vector3(0.18, 0.76, 0), Vector3(0.34, 0.6, 0.06), Vector3(0.4, 0.36, 0.16)], [0.045, 0.035, 0.03], 3, Vector2.ONE, [], true), "viola")
	P_(ball(0.055, 4, 2), "nero", Vector3(0.41, 0.34, 0.17))
	var mano := Vector3(0.41, 0.36, 0.18)
	for a: String in Disegni.ARMI_GIOCATORE:
		if a == "spada":
			continue
		grp("Arma_" + a, "Braccio_dx", mano)
		hidden.append("Arma_" + a)
		_oggetto(a, mano, Vector3(1.4, 0, 0) if a in ["pistola", "fucile", "motosega"] else (Vector3(0.1, 0, 0) if a == "arco" else Vector3(0.0, 0.2, -0.55)), 1.0)
	grp("Arma_spada", "Braccio_dx", mano)
	P_(lo([Vector3(0, 0, 0), Vector3(0.0, 0.5, 0.02), Vector3(-0.06, 0.9, 0.0), Vector3(-0.04, 1.05, -0.02)], [0.06, 0.07, 0.05, 0.0], 3, Vector2(1, 0.3), [], false), "acciaio",
			Vector3(0.42, 0.38, 0.2), Vector3(0.0, 0.2, -0.55))
	P_(lo([Vector3(-0.12, 0, 0), Vector3(0.14, 0.02, 0)], [0.025, 0.03], 3), "oro", Vector3(0.42, 0.38, 0.2), Vector3(0.0, 0.2, -0.55))


func _mosse_eroe(lib: AnimationLibrary, _p: Dictionary = {}) -> void:
	anim(lib, "fermo", 2.4, true, [
		["Corpo:scale", [[0.0, Vector3.ONE], [1.2, Vector3(1.03, 0.97, 1.03)], [2.4, Vector3.ONE]]],
		["Corpo/Testa:rotation", [[0.0, Vector3.ZERO], [1.0, Vector3(0.06, 0.1, -0.08)], [1.1, Vector3(-0.04, -0.15, 0.14)], [1.6, Vector3(0.0, -0.1, 0.1)], [2.4, Vector3.ZERO]]],
		["Corpo/Braccio_dx:rotation", [[0.0, Vector3(0.1, 0, 0)], [1.2, Vector3(0.18, 0, 0.05)], [2.4, Vector3(0.1, 0, 0)]]],
		["Corpo/Mantello:rotation", [[0.0, Vector3.ZERO], [1.2, Vector3(0.06, 0, 0)], [2.4, Vector3.ZERO]]],
	])
	var ps := at("Piede_sx")
	var pd := at("Piede_dx")
	anim(lib, "cammina", 0.64, true, [
		["Corpo:position", [[0.0, Vector3.ZERO], [0.16, Vector3(0, 0.05, 0)], [0.32, Vector3.ZERO], [0.48, Vector3(0, 0.05, 0)], [0.64, Vector3.ZERO]]],
		["Corpo:rotation", [[0.0, Vector3(0.1, 0, 0.08)], [0.32, Vector3(0.1, 0, -0.08)], [0.64, Vector3(0.1, 0, 0.08)]]],
		["Piede_sx:position", [[0.0, ps + Vector3(0, 0, 0.12)], [0.16, ps], [0.32, ps + Vector3(0, 0, -0.12)], [0.48, ps + Vector3(0, 0.07, 0)], [0.64, ps + Vector3(0, 0, 0.12)]]],
		["Piede_dx:position", [[0.0, pd + Vector3(0, 0, -0.12)], [0.16, pd + Vector3(0, 0.07, 0)], [0.32, pd + Vector3(0, 0, 0.12)], [0.48, pd], [0.64, pd + Vector3(0, 0, -0.12)]]],
		["Corpo/Braccio_sx:rotation", [[0.0, Vector3(0.5, 0, 0)], [0.32, Vector3(-0.5, 0, 0)], [0.64, Vector3(0.5, 0, 0)]]],
		["Corpo/Braccio_dx:rotation", [[0.0, Vector3(0.05, 0, 0)], [0.32, Vector3(0.25, 0, 0.05)], [0.64, Vector3(0.05, 0, 0)]]],
		["Corpo/Mantello:rotation", [[0.0, Vector3(0.15, 0, 0)], [0.32, Vector3(0.28, 0, 0.05)], [0.64, Vector3(0.15, 0, 0)]]],
		["Corpo/Testa:rotation", [[0.0, Vector3(0, 0, 0.06)], [0.32, Vector3(0, 0, -0.06)], [0.64, Vector3(0, 0, 0.06)]]],
	])
	for a: String in Disegni.ARMI_GIOCATORE:
		if colpo_di(a) != "fendente":
			anim(lib, "attacco_" + a, _durata(colpo_di(a)), false, _attacco(colpo_di(a), at("Corpo"), 1.0))
	anim(lib, "attacco", 0.55, false, [
		["Corpo/Braccio_dx:rotation", [[0.0, Vector3.ZERO], [0.15, Vector3(-2.0, 0.3, 0.4)], [0.25, Vector3(0.6, -0.2, -0.3)], [0.55, Vector3.ZERO]]],
		["Corpo:rotation", [[0.0, Vector3.ZERO], [0.15, Vector3(-0.05, 0.35, 0)], [0.25, Vector3(0.15, -0.4, 0)], [0.55, Vector3.ZERO]]],
		["Corpo/Testa:rotation", [[0.0, Vector3.ZERO], [0.15, Vector3(-0.1, 0.2, 0)], [0.25, Vector3(0.15, -0.2, 0.1)], [0.55, Vector3.ZERO]]],
		["Corpo/Mantello:rotation", [[0.0, Vector3.ZERO], [0.25, Vector3(0.4, 0.3, 0)], [0.55, Vector3.ZERO]]],
	])


# ------------------------------------------------------------------ bestia (costruita verso +X, Verso la gira)
func _bestia(_p: Dictionary = {}) -> void:
	grp("Corpo", "", Vector3(0, 0.45, 0))
	P_(lo([Vector3(-0.42, 0.42, 0), Vector3(-0.1, 0.55, 0), Vector3(0.2, 0.5, 0), Vector3(0.38, 0.38, 0)], [0.12, 0.24, 0.22, 0.12], 5, Vector2(0.85, 1), [], true, 0.3), "pelle",
			Vector3.ZERO, Vector3(0, 0, 0.08))
	for i in 4:
		P_(lo([Vector3(0, 0, 0), Vector3(0.03, 0.1 + 0.04 * (i % 2), 0)], [0.04, 0.0], 3), "pelle_s", Vector3(-0.3 + 0.17 * i, 0.72 - 0.06 * absf(i - 1.5), 0), Vector3(0, 0, -0.2))
	var legs := [[Vector3(-0.3, 0.35, 0.1), 0.38, 0.2], [Vector3(-0.25, 0.35, -0.12), 0.3, -0.1], [Vector3(0.2, 0.4, 0.12), 0.45, -0.25], [Vector3(0.22, 0.38, -0.1), 0.25, 0.1]]
	for i in legs.size():
		var lg: Array = legs[i]
		var top: Vector3 = lg[0]
		var ln: float = lg[1]
		var off := Vector3(0, -0.04 + (0.42 - ln) * 0.5, 0)
		grp("Zampa_%d" % i, "Corpo", top + off)
		P_(lo([top, top + Vector3(float(lg[2]) * 0.4, -ln * 0.6, 0.02), top + Vector3(float(lg[2]), -ln, 0.04)], [0.04, 0.03, 0.02], 3, Vector2.ONE, [], true), "pelle_s", off)
	grp("Coda", "Corpo", Vector3(-0.42, 0.42, 0))
	P_(lo([Vector3(-0.42, 0.42, 0), Vector3(-0.6, 0.5, 0), Vector3(-0.62, 0.66, 0.02), Vector3(-0.52, 0.66, 0.04)], [0.05, 0.03, 0.02, 0.0], 3), "pelle")
	grp("Testa", "Corpo", Vector3(0.3, 0.5, 0))
	P_(lo([Vector3(0.3, 0.5, 0), Vector3(0.5, 0.58, 0.0), Vector3(0.72, 0.52, 0)], [0.17, 0.2, 0.06], 4, Vector2(0.9, 1), [], true, 0.4), "pelle", Vector3.ZERO, Vector3(0, 0, 0.1))
	P_(ball(0.13, 4, 2), "nero", Vector3(0.52, 0.42, 0.0), Vector3(0, 0, -0.3), Vector3(1.4, 0.55, 0.85))
	for i in 5:
		P_(lo([Vector3(0, 0, 0), Vector3(0, -0.07 - 0.03 * (i % 2), 0)], [0.022, 0.0], 3), "denti", Vector3(0.4 + 0.07 * i, 0.5 - 0.03 * i, 0.06 - 0.025 * (i % 3)), Vector3(0, 0, 0.3))
	P_(ball(0.03, 4, 2), "occhi_m", Vector3(0.44, 0.7, 0.12))
	P_(ball(0.018, 4, 2), "occhi_m", Vector3(0.53, 0.66, 0.14))
	P_(ball(0.012, 4, 2), "occhi_m", Vector3(0.4, 0.62, 0.17))
	grp("Mascella", "Testa", Vector3(0.32, 0.42, 0))
	P_(lo([Vector3(0.3, 0.42, 0), Vector3(0.62, 0.28, 0.0)], [0.12, 0.05], 4, Vector2(0.9, 1), [], true, 0.4), "pelle_s")
	for i in 3:
		P_(lo([Vector3(0, 0, 0), Vector3(0, 0.06, 0)], [0.02, 0.0], 3), "denti", Vector3(0.42 + 0.08 * i, 0.32 - 0.04 * i, 0.04), Vector3(0, 0, 0.5))


func _mosse_bestia(lib: AnimationLibrary, _p: Dictionary = {}) -> void:
	var co := at("Corpo")
	anim(lib, "fermo", 1.6, true, [
		["Corpo:position", [[0.0, co], [0.8, co + Vector3(0, 0.025, 0)], [1.6, co]]],
		["Corpo/Testa/Mascella:rotation", [[0.0, Vector3.ZERO], [0.6, Vector3(0, 0, -0.28)], [0.9, Vector3(0, 0, -0.05)], [1.6, Vector3.ZERO]]],
		["Corpo/Testa:rotation", [[0.0, Vector3.ZERO], [0.6, Vector3(0.12, 0, 0.1)], [1.6, Vector3.ZERO]]],
		["Corpo/Coda:rotation", [[0.0, Vector3(0, 0.4, 0)], [0.8, Vector3(0, -0.4, 0)], [1.6, Vector3(0, 0.4, 0)]]],
	])
	var tr := [["Corpo:position", [[0.0, co], [0.125, co + Vector3(0, 0.04, 0)], [0.25, co], [0.375, co + Vector3(0, 0.04, 0)], [0.5, co]]],
		["Corpo:rotation", [[0.0, Vector3(0.06, 0, 0)], [0.25, Vector3(-0.06, 0, 0)], [0.5, Vector3(0.06, 0, 0)]]],
		["Corpo/Coda:rotation", [[0.0, Vector3(0, 0.5, 0.2)], [0.25, Vector3(0, -0.5, 0.3)], [0.5, Vector3(0, 0.5, 0.2)]]],
		["Corpo/Testa:rotation", [[0.0, Vector3(0, 0, -0.06)], [0.25, Vector3(0, 0, 0.06)], [0.5, Vector3(0, 0, -0.06)]]]]
	for i in 4:
		var s := 1.0 if i in [0, 3] else -1.0
		tr.append(["Corpo/Zampa_%d:rotation" % i, [[0.0, Vector3(0, 0, 0.5 * s)], [0.25, Vector3(0, 0, -0.5 * s)], [0.5, Vector3(0, 0, 0.5 * s)]]])
	anim(lib, "cammina", 0.5, true, tr)
	anim(lib, "attacco", 0.6, false, [
		["Corpo:position", [[0.0, co], [0.2, co + Vector3(-0.08, 0.03, 0)], [0.3, co + Vector3(0.22, -0.02, 0)], [0.6, co]]],
		["Corpo/Testa:rotation", [[0.0, Vector3.ZERO], [0.2, Vector3(0, 0, 0.35)], [0.3, Vector3(0, 0, -0.3)], [0.6, Vector3.ZERO]]],
		["Corpo/Testa/Mascella:rotation", [[0.0, Vector3.ZERO], [0.2, Vector3(0, 0, -0.65)], [0.3, Vector3(0, 0, 0.05)], [0.6, Vector3.ZERO]]],
	])


# ------------------------------------------------------------------ scheletro col fucile
func _scheletro(p: Dictionary = {}) -> void:
	for s in [-1.0, 1.0]:
		var hip := Vector3(0.08 * s, 0.6, 0)
		var kn := Vector3(0.11 * s + 0.03, 0.32, 0.05 * s)
		var ft := Vector3(0.1 * s, 0.03, 0.02)
		_gamba("sx" if s < 0 else "dx", hip, kn, ft, [0.03, 0.03, 0.025], 3, "osso", 0.045)
		P_(box(Vector3(0.08, 0.04, 0.16)), "osso", ft + Vector3(0, 0, 0.05), Vector3(0, 0.3 * s, 0))
	grp("Corpo", "", Vector3(0, 0.6, 0))
	P_(lo([Vector3(-0.13, 0.6, 0), Vector3(0.0, 0.66, 0.02), Vector3(0.13, 0.58, 0)], [0.05, 0.07, 0.04], 4), "osso")
	P_(lo([Vector3(0, 0.62, 0), Vector3(0.02, 0.9, -0.03), Vector3(-0.02, 1.15, 0)], [0.025, 0.025, 0.025], 3), "osso")
	for i in 4:
		if i == 2:
			continue
		var y := 1.08 - 0.08 * i
		var w := 0.15 - 0.012 * i
		P_(lo([Vector3(-0.0, y, -0.04), Vector3(-w, y - 0.02, 0.03), Vector3(-w * 0.6, y - 0.05, 0.11)], [0.018, 0.018, 0.012], 3), "osso")
		P_(lo([Vector3(0.0, y, -0.04), Vector3(w * (1.0 + 0.2 * (i % 2)), y - 0.03, 0.03), Vector3(w * 0.5, y - 0.07, 0.12)], [0.018, 0.018, 0.012], 3), "osso")
	P_(box(Vector3(0.36, 0.04, 0.06)), "osso", Vector3(0.0, 1.16, -0.02), Vector3(0, 0, -0.12))
	P_(lo([Vector3(0.17, 1.14, 0), Vector3(0.26, 0.9, 0.08), Vector3(0.12, 0.8, 0.22)], [0.025, 0.022, 0.02], 3, Vector2.ONE, [], true), "osso")
	P_(lo([Vector3(-0.17, 1.14, 0), Vector3(-0.2, 0.98, 0.14), Vector3(-0.08, 0.92, 0.3)], [0.025, 0.022, 0.02], 3, Vector2.ONE, [], true), "osso")
	if bool(p.get("arco", false)):
		grp("Arco", "Corpo", Vector3(-0.08, 0.92, 0.3))
		_oggetto("arco", Vector3(-0.08, 0.92, 0.3), Vector3(0.1, 0.3, 0.1), 0.9)
	else:
		grp("Spada", "Corpo", Vector3(0.12, 0.8, 0.22))
		P_(lo([Vector3(0, 0, 0), Vector3(0.0, 0.42, 0.02), Vector3(0.03, 0.62, 0.0)], [0.035, 0.03, 0.0], 3, Vector2(1, 0.3), [], false), "ruggine", Vector3(0.12, 0.8, 0.22), Vector3(1.1, 0.1, 0))
		P_(box(Vector3(0.14, 0.025, 0.03)), "ruggine", Vector3(0.12, 0.8, 0.22), Vector3(0, 0.1, 0.15))
	grp("Testa", "Corpo", Vector3(0.02, 1.2, 0.02))
	P_(ball(0.17, 6, 4), "osso", Vector3(0.02, 1.36, 0.02), Vector3(0, 0, 0.15), Vector3(1.05, 0.95, 1.0))
	P_(ball(0.055, 4, 2), "nero", Vector3(-0.05, 1.38, 0.15), Vector3.ZERO, Vector3(1, 1.2, 0.5))
	P_(ball(0.04, 4, 2), "nero", Vector3(0.08, 1.4, 0.15), Vector3.ZERO, Vector3(1.2, 0.8, 0.5))
	P_(ball(0.016, 4, 2), "occhi_m", Vector3(-0.05, 1.37, 0.19))
	P_(ball(0.011, 4, 2), "occhi_m", Vector3(0.08, 1.4, 0.19))
	for i in 4:
		P_(box(Vector3(0.025, 0.035, 0.02)), "osso", Vector3(-0.02 + 0.035 * i, 1.24 - 0.01 * i, 0.17), Vector3(0.3, 0, 0.2))
	grp("Moderno", "Testa", Vector3(0.02, 1.4, 0.02))      # le cuffie, quando arriva il futuro
	hidden.append("Moderno")
	P_(lo([Vector3(-0.17, 1.36, 0.03), Vector3(-0.12, 1.5, 0.02), Vector3(0.02, 1.56, 0.0), Vector3(0.16, 1.5, 0.02), Vector3(0.2, 1.38, 0.03)], [0.016, 0.016, 0.016, 0.016, 0.016], 4), "gomma")
	P_(ball(0.055, 5, 3), "cartello", Vector3(-0.18, 1.35, 0.03), Vector3.ZERO, Vector3(0.6, 1, 1))
	P_(ball(0.05, 5, 3), "cartello", Vector3(0.21, 1.38, 0.03), Vector3.ZERO, Vector3(0.6, 1, 1))
	grp("Mascella", "Testa", Vector3(0.04, 1.24, 0.0))
	P_(box(Vector3(0.2, 0.08, 0.16)), "osso", Vector3(0.04, 1.2, 0.06), Vector3(0.35, 0, 0.18))


func _mosse_scheletro(lib: AnimationLibrary, p: Dictionary = {}) -> void:
	var co := at("Corpo")
	var fermo: Array = [
		["Corpo/Testa/Mascella:rotation", [[0.0, Vector3.ZERO], [0.12, Vector3(0.3, 0, 0)], [0.24, Vector3.ZERO], [0.36, Vector3(0.25, 0, 0)], [0.48, Vector3.ZERO], [1.4, Vector3.ZERO]]],
		["Corpo/Testa:rotation", [[0.0, Vector3(0, 0, 0.08)], [0.7, Vector3(0.05, 0.1, -0.08)], [1.4, Vector3(0, 0, 0.08)]]],
		["Corpo:position", [[0.0, co], [0.7, co + Vector3(0, -0.015, 0)], [1.4, co]]],
	]
	fermo.append_array(_ferme_gambe(1.4, 0.0, co, false))
	anim(lib, "fermo", 1.4, true, fermo)
	var cammina: Array = [
		["Corpo:rotation", [[0.0, Vector3(0.05, 0, 0.07)], [0.3, Vector3(0.05, 0, -0.07)], [0.6, Vector3(0.05, 0, 0.07)]]],
		["Corpo/Testa:rotation", [[0.0, Vector3(0, 0, -0.12)], [0.3, Vector3(0, 0, 0.1)], [0.6, Vector3(0, 0, -0.12)]]],
		["Corpo/Testa/Mascella:rotation", [[0.0, Vector3.ZERO], [0.15, Vector3(0.2, 0, 0)], [0.3, Vector3.ZERO], [0.45, Vector3(0.2, 0, 0)], [0.6, Vector3.ZERO]]],
	]
	cammina.append_array(_cammina_gambe(0.6, 0.45, 1.0, 0.0, co))
	anim(lib, "cammina", 0.6, true, cammina)
	anim(lib, "attacco", 0.5, false, [
		["Corpo:rotation", [[0.0, Vector3.ZERO], [0.05, Vector3(-0.28, 0.1, 0)], [0.3, Vector3(-0.05, 0, 0)], [0.5, Vector3.ZERO]]],
		["Corpo/Testa:rotation", [[0.0, Vector3.ZERO], [0.05, Vector3(-0.35, 0, 0.1)], [0.35, Vector3.ZERO]]],
		["Corpo/Testa/Mascella:rotation", [[0.0, Vector3.ZERO], [0.05, Vector3(0.45, 0, 0)], [0.3, Vector3.ZERO]]],
	])


# ------------------------------------------------------------------ troll col cartello
func _troll(_p: Dictionary = {}) -> void:
	for s in [-1.0, 1.0]:
		_gamba("sx" if s < 0 else "dx", Vector3(0.18 * s, 0.4, 0), Vector3(0.21 * s, 0.22, 0.07), Vector3(0.22 * s, 0.05, 0.04), [0.13, 0.12, 0.11], 4, "troll_s", 0.12)
		P_(box(Vector3(0.2, 0.08, 0.26)), "troll_s", Vector3(0.22 * s, 0.04, 0.09), Vector3(0, 0.2 * s, 0))
	grp("Corpo", "", Vector3(0, 0.4, 0))
	P_(lo([Vector3(0, 0.3, 0), Vector3(0.02, 0.75, 0.02), Vector3(-0.02, 1.15, -0.1), Vector3(0.0, 1.32, 0.05)], [0.32, 0.45, 0.42, 0.2], 5, Vector2(1.1, 0.85), [], true, 0.3), "troll",
			Vector3.ZERO, Vector3(0.15, 0, 0.05))
	grp("Testa", "Corpo", Vector3(0.03, 1.28, 0.25))
	P_(ball(0.13, 5, 3), "troll", Vector3(0.03, 1.32, 0.28), Vector3(0.2, 0, -0.15), Vector3(1.0, 0.85, 1.0))
	P_(lo([Vector3(0, 0, 0), Vector3(0.0, -0.08, 0.12), Vector3(0.02, -0.16, 0.14)], [0.05, 0.04, 0.0], 4), "troll", Vector3(0.04, 1.32, 0.38))
	P_(ball(0.02, 4, 2), "occhi_m", Vector3(-0.04, 1.37, 0.39))
	P_(ball(0.013, 4, 2), "occhi_m", Vector3(0.08, 1.35, 0.38))
	P_(box(Vector3(0.12, 0.025, 0.02)), "nero", Vector3(0.03, 1.23, 0.39), Vector3(0, 0, -0.2))
	grp("Braccio_sx", "Corpo", Vector3(-0.4, 1.05, 0.05))
	P_(lo([Vector3(-0.4, 1.05, 0.05), Vector3(-0.55, 0.6, 0.12), Vector3(-0.5, 0.12, 0.2)], [0.12, 0.1, 0.09], 4, Vector2.ONE, [], true), "troll")
	P_(ball(0.12, 5, 3), "troll_s", Vector3(-0.5, 0.09, 0.22), Vector3.ZERO, Vector3(1.0, 0.7, 1.1))
	grp("Braccio_dx", "Corpo", Vector3(0.4, 1.05, 0.05))
	P_(lo([Vector3(0.4, 1.05, 0.05), Vector3(0.52, 0.75, 0.15), Vector3(0.45, 0.55, 0.3)], [0.11, 0.09, 0.08], 4, Vector2.ONE, [], true), "troll")
	P_(ball(0.1, 5, 3), "troll_s", Vector3(0.45, 0.52, 0.32))
	var pr := Vector3(0.0, 0.0, -0.45)
	grp("Antico", "Braccio_dx", Vector3(0.45, 0.52, 0.32))
	P_(lo([Vector3(0, -0.12, 0), Vector3(0.03, 0.45, 0.0), Vector3(0.09, 0.95, 0.03)], [0.04, 0.075, 0.12], 5, Vector2.ONE, [], true, 0.4), "legno", Vector3(0.45, 0.55, 0.32), pr)
	for i in 4:
		var a := TAU * i / 4.0 + 0.3
		P_(box(Vector3(0.025, 0.08, 0.025)), "metallo", Vector3(0.45, 0.55, 0.32) + Basis.from_euler(pr) * Vector3(0.08 + cos(a) * 0.11, 0.8 + 0.05 * i, sin(a) * 0.11), Vector3(0, a, 1.2))
	grp("Moderno", "Braccio_dx", Vector3(0.45, 0.52, 0.32))
	hidden.append("Moderno")
	P_(lo([Vector3(0, -0.35, 0), Vector3(0.02, 0.5, 0), Vector3(0.06, 1.1, 0.0)], [0.025, 0.025, 0.025], 4), "metallo", Vector3(0.45, 0.55, 0.32), pr)
	P_(lo([Vector3(0, -0.4, 0), Vector3(0, -0.32, 0)], [0.07, 0.04], 4), "troll_s", Vector3(0.45, 0.55, 0.32), pr)
	var top := Vector3(0.45, 0.55, 0.32) + Basis.from_euler(pr) * Vector3(0.06, 1.1, 0.0)
	P_(lo([Vector3(0, 0, -0.015), Vector3(0, 0, 0.015)], [0.22, 0.22], 8, Vector2.ONE, [], true, PI / 8.0), "cartello", top, Vector3(0, 0, -0.2))
	P_(box(Vector3(0.24, 0.06, 0.01)), "denti", top + Vector3(0, 0, 0.02), Vector3(0, 0, -0.2))


func _mosse_troll(lib: AnimationLibrary, _p: Dictionary = {}) -> void:
	var co := at("Corpo")
	var fermo: Array = [
		["Corpo:scale", [[0.0, Vector3.ONE], [1.0, Vector3(1.03, 0.97, 1.03)], [2.0, Vector3.ONE]]],
		["Corpo:rotation", [[0.0, Vector3(0, 0, 0.03)], [1.0, Vector3(0, 0, -0.03)], [2.0, Vector3(0, 0, 0.03)]]],
		["Corpo/Braccio_dx:rotation", [[0.0, Vector3.ZERO], [1.0, Vector3(0.07, 0, 0)], [2.0, Vector3.ZERO]]],
		["Corpo/Testa:rotation", [[0.0, Vector3.ZERO], [1.3, Vector3(0, 0.3, 0.1)], [1.5, Vector3(0, 0.25, 0.1)], [2.0, Vector3.ZERO]]],
	]
	fermo.append_array(_ferme_gambe(2.0, 0.0, co, true))
	anim(lib, "fermo", 2.0, true, fermo)
	var cammina: Array = [
		["Corpo:rotation", [[0.0, Vector3(0.05, 0, 0.08)], [0.45, Vector3(0.05, 0, -0.08)], [0.9, Vector3(0.05, 0, 0.08)]]],
		["Corpo/Braccio_sx:rotation", [[0.0, Vector3(0.3, 0, 0)], [0.45, Vector3(-0.3, 0, 0)], [0.9, Vector3(0.3, 0, 0)]]],
	]
	cammina.append_array(_cammina_gambe(0.9, 0.4, 0.8, 0.0, co))
	anim(lib, "cammina", 0.9, true, cammina)
	anim(lib, "attacco", 0.8, false, [
		["Corpo/Braccio_dx:rotation", [[0.0, Vector3.ZERO], [0.35, Vector3(-0.9, 0, 0.1)], [0.5, Vector3(1.3, 0, -0.1)], [0.8, Vector3.ZERO]]],
		["Corpo:rotation", [[0.0, Vector3.ZERO], [0.35, Vector3(-0.12, 0, 0)], [0.5, Vector3(0.25, 0, 0)], [0.8, Vector3.ZERO]]],
	])


# ------------------------------------------------------------------ la mano d'osso che esce dalla terra (rituale)
## due ossa d'avambraccio, polso, quattro dita a due falangi e il pollice; le dita curvano verso +Z e artigliano
func _mano(_p: Dictionary = {}) -> void:
	grp("Corpo", "", Vector3.ZERO)
	for s in [-1.0, 1.0]:
		P_(lo([Vector3(0.075 * s, -0.5, 0), Vector3(0.035 * s, -0.14, 0.01 * s), Vector3(0.055 * s, 0.17, 0)], [0.05, 0.032, 0.042], 5), "osso")
		P_(ball(0.052, 5, 3), "osso", Vector3(0.055 * s, 0.17, 0))
	for i in 3:
		P_(ball(0.045, 5, 3), "osso", Vector3(-0.06 + 0.06 * i, 0.22 + j(0.012), j(0.012)))
	for f in 4:
		var x := -0.105 + 0.07 * f
		var base := Vector3(x * 0.65, 0.23, 0)
		var nocca := Vector3(x * 1.25, 0.35 - absf(f - 1.5) * 0.012, j(0.02))
		P_(lo([base, nocca], [0.024, 0.022], 4), "osso")
		P_(ball(0.032, 5, 3), "osso", nocca)
		var mid := Vector3(x * 1.8, 0.48 - absf(f - 1.5) * 0.035, 0.03 + j(0.025))
		var punta := mid + Vector3(x * 0.35, 0.08, 0.12 + j(0.02))
		grp("Dito_%d" % f, "Corpo", nocca)
		P_(lo([nocca, mid], [0.023, 0.02], 4), "osso")
		P_(ball(0.028, 5, 3), "osso", mid)
		P_(lo([mid, punta], [0.019, 0.003], 4), "osso")
		grp("Corpo", "", Vector3.ZERO)
	var attacco := Vector3(0.07, 0.2, 0.01)
	var pollice := Vector3(0.2, 0.29, 0.04)
	grp("Pollice", "Corpo", attacco)
	P_(lo([attacco, pollice], [0.028, 0.024], 4), "osso")
	P_(ball(0.03, 5, 3), "osso", pollice)
	P_(lo([pollice, Vector3(0.24, 0.37, 0.13)], [0.021, 0.003], 4), "osso")


func _mosse_mano(lib: AnimationLibrary, _p: Dictionary = {}) -> void:
	for nm: String in ["fermo", "cammina", "attacco"]:
		var tr: Array = [["Corpo/Pollice:rotation", [[0.0, Vector3.ZERO], [0.6, Vector3(0.35, 0, 0.25)], [1.2, Vector3.ZERO]]]]
		for f in 4:
			var piega := 0.55 + 0.1 * (f % 2)
			var a := 0.25 + 0.12 * f
			tr.append(["Corpo/Dito_%d:rotation" % f, [[0.0, Vector3.ZERO], [a, Vector3(piega, 0, 0)], [a + 0.35, Vector3(-0.15, 0, 0)], [1.2, Vector3.ZERO]]])
		anim(lib, nm, 1.2, true, tr)


# ------------------------------------------------------------------ melma
func _melma(p: Dictionary = {}) -> void:
	grp("Corpo", "", Vector3.ZERO)
	P_(lo([Vector3(0, 0.0, 0), Vector3(0.03, 0.25, 0), Vector3(-0.04, 0.55, 0.02), Vector3(0.06, 0.78, 0), Vector3(0.12, 0.86, 0)], [0.5, 0.45, 0.3, 0.12, 0.0], 6, Vector2(1, 0.85), [0.0, 0.06, 0.02, 0.08], false, 0.2), "melma")
	for i in 6:
		var a := float(i) * 1.1 + 0.3
		P_(lo([Vector3(0, 0.3, 0), Vector3(0, 0.0, 0)], [0.07, 0.03], 4), "melma", Vector3(sin(a) * 0.43, 0, cos(a) * 0.38))
	P_(ball(0.08, 5, 3), "melma_s", Vector3(0.38, 0.05, 0.3), Vector3.ZERO, Vector3(1.5, 0.3, 1.2))
	P_(ball(0.06, 5, 3), "melma_s", Vector3(-0.4, 0.04, -0.2), Vector3.ZERO, Vector3(1.4, 0.3, 1.0))
	P_(box(Vector3(0.28, 0.05, 0.05)), "nero", Vector3(0.05, 0.22, 0.4), Vector3(0, 0, 0.25))
	grp("Antico", "Corpo", Vector3(-0.33, 0.4, 0.1))
	P_(ball(0.1, 5, 3), "osso", Vector3(-0.34, 0.42, 0.14), Vector3(0.2, 0.4, 0.3))
	P_(ball(0.03, 4, 2), "nero", Vector3(-0.32, 0.43, 0.23))
	P_(ball(0.025, 4, 2), "nero", Vector3(-0.38, 0.45, 0.21))
	P_(lo([Vector3(-0.2, 0.2, 0.3), Vector3(-0.42, 0.28, 0.2)], [0.02, 0.02], 4), "osso")
	P_(ball(0.03, 4, 2), "osso", Vector3(-0.2, 0.2, 0.3))
	P_(ball(0.03, 4, 2), "osso", Vector3(-0.42, 0.28, 0.2))
	grp("Moderno", "Corpo", Vector3(-0.35, 0.4, 0.08))
	hidden.append("Moderno")
	P_(lo([Vector3(0, -0.05, 0), Vector3(0, 0.05, 0)], [0.17, 0.17], 7, Vector2.ONE, [], true), "gomma", Vector3(-0.35, 0.4, 0.08), Vector3(0.2, 0, 1.3))
	P_(lo([Vector3(0, -0.06, 0), Vector3(0, 0.06, 0)], [0.08, 0.08], 7, Vector2.ONE, [], true), "metallo", Vector3(-0.35, 0.4, 0.08), Vector3(0.2, 0, 1.3))
	if bool(p.get("madre", false)):
		for i in 7:
			var a := TAU * i / 7.0 + 0.2
			P_(lo([Vector3(0, 0, 0), Vector3(0, 0.14 + 0.05 * (i % 3), 0)], [0.035, 0.0], 3), "osso", Vector3(cos(a) * 0.12 + 0.08, 0.8, sin(a) * 0.1))
		for i in 3:
			P_(ball(0.11 - 0.02 * i, 5, 3), "melma", Vector3(-0.5 + 0.5 * i, 0.08, -0.35 + 0.1 * i), Vector3.ZERO, Vector3(1.2, 0.8, 1.1))
	grp("Occhi", "Corpo", Vector3(0, 0.45, 0.28))
	if bool(p.get("madre", false)):
		for e2: Array in [[Vector3(0.28, 0.58, 0.16), 0.05], [Vector3(-0.3, 0.62, 0.1), 0.045], [Vector3(0.0, 0.25, 0.42), 0.04], [Vector3(0.32, 0.2, 0.36), 0.03]]:
			P_(ball(float(e2[1]), 5, 3), "denti", e2[0])
			P_(ball(float(e2[1]) * 0.45, 4, 2), "occhi_m", (e2[0] as Vector3) + Vector3(0.0, 0, float(e2[1]) * 0.85))
	var eyes := [[Vector3(-0.1, 0.5, 0.26), 0.06], [Vector3(0.14, 0.42, 0.31), 0.04], [Vector3(0.05, 0.62, 0.18), 0.03], [Vector3(-0.25, 0.3, 0.32), 0.035]]
	for e: Array in eyes:
		var r: float = e[1]
		var c: Vector3 = e[0]
		P_(ball(r, 5, 3), "denti", c)
		P_(ball(r * 0.45, 4, 2), "occhi_m", c + Vector3(0.0, 0, r * 0.85))


func _mosse_melma(lib: AnimationLibrary, _p: Dictionary = {}) -> void:
	var oc := at("Occhi")
	anim(lib, "fermo", 1.4, true, [
		["Corpo:scale", [[0.0, Vector3.ONE], [0.7, Vector3(1.06, 0.92, 1.06)], [1.4, Vector3.ONE]]],
		["Corpo/Occhi:position", [[0.0, oc], [0.5, oc + Vector3(0.03, 0.02, 0)], [1.0, oc + Vector3(-0.02, -0.01, 0)], [1.4, oc]]],
		["Corpo/Occhi:rotation", [[0.0, Vector3.ZERO], [0.7, Vector3(0, 0, 0.15)], [1.4, Vector3.ZERO]]],
	])
	anim(lib, "cammina", 0.8, true, [
		["Corpo:scale", [[0.0, Vector3(1.12, 0.85, 1.12)], [0.4, Vector3(0.92, 1.12, 0.95)], [0.8, Vector3(1.12, 0.85, 1.12)]]],
		["Corpo:position", [[0.0, Vector3.ZERO], [0.4, Vector3(0, 0, 0.06)], [0.8, Vector3.ZERO]]],
		["Corpo/Occhi:position", [[0.0, oc], [0.4, oc + Vector3(0, 0.04, -0.02)], [0.8, oc]]],
	])
	anim(lib, "attacco", 0.6, false, [
		["Corpo:scale", [[0.0, Vector3.ONE], [0.2, Vector3(1.2, 0.75, 1.2)], [0.32, Vector3(0.85, 1.1, 1.5)], [0.6, Vector3.ONE]]],
		["Corpo:position", [[0.0, Vector3.ZERO], [0.2, Vector3(0, 0, -0.05)], [0.32, Vector3(0, 0, 0.3)], [0.6, Vector3.ZERO]]],
	])


# ------------------------------------------------------------------ pipistrello
func _pipistrello(_p: Dictionary = {}) -> void:
	var y := 0.85
	grp("Ombra", "", Vector3.ZERO)
	P_(ball(0.2, 6, 2), "gomma", Vector3(0, 0.005, 0), Vector3.ZERO, Vector3(1.4, 0.02, 0.6))
	grp("Corpo", "", Vector3(0, y, 0))
	P_(ball(0.13, 5, 3), "pipi", Vector3(0, y, 0), Vector3.ZERO, Vector3(1, 1.2, 0.9))
	P_(ball(0.1, 5, 3), "pipi", Vector3(0.02, y + 0.17, 0.04))
	P_(box(Vector3(0.09, 0.02, 0.02)), "nero", Vector3(0.02, y + 0.12, 0.13), Vector3(0, 0, 0.2))
	for s in [-1.0, 1.0]:
		grp("Corpo", "", Vector3(0, y, 0))
		P_(lo([Vector3(0, 0, 0), Vector3(0.02 * s, 0.14, -0.01), Vector3(0.05 * s, 0.24 + (0.06 if s > 0 else 0.0), -0.02)], [0.05, 0.035, 0.0], 3, Vector2(1, 0.4)), "pipi",
				Vector3(0.06 * s, y + 0.22, 0.02), Vector3(0, 0, -0.3 * s))
		P_(ball(0.025 if s < 0 else 0.017, 4, 2), "occhi_m", Vector3(0.04 * s + 0.02, y + 0.19, 0.13))
		P_(lo([Vector3(0, 0, 0), Vector3(0, -0.04, 0)], [0.01, 0.0], 3), "denti", Vector3(0.02 + 0.025 * s, y + 0.115, 0.14))
		P_(lo([Vector3(0, 0, 0), Vector3(0.02 * s, -0.1, 0.01), Vector3(0.0, -0.16, 0.04)], [0.015, 0.012, 0.0], 3), "pipi_s", Vector3(0.05 * s, y - 0.12, 0))
		grp("Ala_" + ("sx" if s < 0 else "dx"), "Corpo", Vector3(0.08 * s, y + 0.08, -0.02))
		for j in 3:
			var ln := 0.55 - 0.12 * j + (0.08 if s < 0 else -0.05)
			P_(lo([Vector3(0, 0, 0), Vector3(ln * 0.6 * s, 0.12 - 0.05 * j, 0), Vector3(ln * s, -0.05 - 0.12 * j, 0)], [0.07, 0.05, 0.0], 3, Vector2(1, 0.15)),
					"pipi" if j != 1 else "pipi_s", Vector3(0.08 * s, y + 0.08, -0.02 - 0.01 * j), Vector3(0, 0.25 * s, 0))


func _mosse_pipistrello(lib: AnimationLibrary, _p: Dictionary = {}) -> void:
	var co := at("Corpo")
	anim(lib, "fermo", 0.5, true, [
		["Corpo/Ala_sx:rotation", [[0.0, Vector3(0, 0, -0.5)], [0.25, Vector3(0, 0, 0.6)], [0.5, Vector3(0, 0, -0.5)]]],
		["Corpo/Ala_dx:rotation", [[0.0, Vector3(0, 0, 0.5)], [0.25, Vector3(0, 0, -0.6)], [0.5, Vector3(0, 0, 0.5)]]],
		["Corpo:position", [[0.0, co + Vector3(0, -0.04, 0)], [0.25, co + Vector3(0, 0.05, 0)], [0.5, co + Vector3(0, -0.04, 0)]]],
		["Ombra:scale", [[0.0, Vector3.ONE], [0.25, Vector3(0.85, 1, 0.85)], [0.5, Vector3.ONE]]],
	])
	anim(lib, "cammina", 0.36, true, [
		["Corpo/Ala_sx:rotation", [[0.0, Vector3(0, 0, -0.7)], [0.18, Vector3(0, 0, 0.7)], [0.36, Vector3(0, 0, -0.7)]]],
		["Corpo/Ala_dx:rotation", [[0.0, Vector3(0, 0, 0.7)], [0.18, Vector3(0, 0, -0.7)], [0.36, Vector3(0, 0, 0.7)]]],
		["Corpo:rotation", [[0.0, Vector3(0.3, 0, 0.1)], [0.18, Vector3(0.3, 0, -0.1)], [0.36, Vector3(0.3, 0, 0.1)]]],
		["Corpo:position", [[0.0, co], [0.18, co + Vector3(0, 0.06, 0)], [0.36, co]]],
	])
	anim(lib, "attacco", 0.6, false, [
		["Corpo:position", [[0.0, co], [0.2, co + Vector3(0, 0.15, -0.1)], [0.35, co + Vector3(0, -0.35, 0.35)], [0.6, co]]],
		["Corpo/Ala_sx:rotation", [[0.0, Vector3.ZERO], [0.2, Vector3(0, 0, 0.6)], [0.35, Vector3(0, 0, -1.1)], [0.6, Vector3.ZERO]]],
		["Corpo/Ala_dx:rotation", [[0.0, Vector3.ZERO], [0.2, Vector3(0, 0, -0.6)], [0.35, Vector3(0, 0, 1.1)], [0.6, Vector3.ZERO]]],
		["Corpo:rotation", [[0.0, Vector3.ZERO], [0.35, Vector3(0.7, 0, 0)], [0.6, Vector3.ZERO]]],
	])


# ------------------------------------------------------------------ lo stormo: occhi alati, la balena, le petunie
## un bulbo alato (con "teschio" un cranio); col "cilindro" porta anche il frac, in omaggio ai Residents
func _occhio(p: Dictionary = {}) -> void:
	var s := float(p.get("s", 1.0))
	var y := 0.9 * s
	var r := 0.34 * s
	grp("Corpo", "", Vector3(0, y, 0))
	if p.has("teschio"):
		P_(ball(r, 7, 5), "osso", Vector3(0, y, 0), Vector3.ZERO, Vector3(1, 0.95, 0.9))
		P_(box(Vector3(r * 1.1, r * 0.55, r * 0.9)), "osso", Vector3(0, y - r * 0.85, r * 0.15))
		for e in [-1.0, 1.0]:
			P_(ball(r * 0.27, 5, 3), "nero", Vector3(r * 0.38 * e, y, r * 0.78))
			P_(ball(r * 0.08, 4, 2), "occhi_m", Vector3(r * 0.38 * e, y, r * 1.03))
		for i in 4:
			P_(box(Vector3(r * 0.06, r * 0.32, r * 0.05)), "nero", Vector3(r * (-0.33 + 0.22 * i), y - r * 0.85, r * 0.61))
	else:
		P_(ball(r, 8, 6), "bianco", Vector3(0, y, 0))
		P_(ball(r * 0.52, 7, 4), str(p.get("iride", "azzurro")), Vector3(0, y, r * 0.72), Vector3.ZERO, Vector3(1, 1, 0.55))
		P_(ball(r * 0.25, 6, 3), "nero", Vector3(0, y, r * 0.98), Vector3.ZERO, Vector3(1, 1, 0.5))
		for v in [[-0.8, 0.25, 0.5], [0.75, -0.3, -0.4], [0.2, 0.8, 1.4]]:
			P_(box(Vector3(r * 0.5, r * 0.05, r * 0.05)), "rosso", Vector3(r * v[0], y + r * v[1], r * 0.62), Vector3(0, 0, v[2]))
	if p.has("cilindro"):
		P_(lo([Vector3(0, 0, 0), Vector3(0, 0.04, 0)], [r * 1.15, r * 1.1], 9), "gomma", Vector3(0, y + r * 0.82, 0))
		P_(lo([Vector3(0, 0, 0), Vector3(0, r * 1.3, 0)], [r * 0.72, r * 0.76], 9), "gomma", Vector3(0, y + r * 0.86, 0))
		P_(lo([Vector3(0, 0, 0), Vector3(0, r * 0.2, 0)], [r * 0.75, r * 0.75], 9, Vector2.ONE, [], false), "rosso", Vector3(0, y + r * 0.9, 0))
		P_(lo([Vector3(0, 0, 0), Vector3(0, -r * 1.0, 0)], [r * 0.5, r * 0.85], 6, Vector2(1, 0.6)), "gomma", Vector3(0, y - r * 0.85, -0.02))
		P_(lo([Vector3(0, 0, 0), Vector3(0, -r * 0.7, 0)], [r * 0.28, 0.0], 4, Vector2(1, 0.3)), "bianco", Vector3(0, y - r * 0.95, r * 0.45))
		for e in [-1.0, 1.0]:
			P_(lo([Vector3(0, 0, 0), Vector3(r * 0.38 * e, 0, 0)], [r * 0.03, r * 0.17], 4, Vector2(1, 0.5)), "rosso", Vector3(0, y - r * 0.98, r * 0.58))
	for e in [-1.0, 1.0]:
		grp("Ala_" + ("sx" if e < 0 else "dx"), "Corpo", Vector3(r * 0.85 * e, y + r * 0.1, -r * 0.3))
		for j in 3:
			var ln := r * (2.3 - 0.5 * j)
			P_(lo([Vector3(0, 0, 0), Vector3(ln * 0.55 * e, r * (0.7 - 0.25 * j), 0), Vector3(ln * e, r * (0.1 - 0.5 * j), 0)], [r * 0.22, r * 0.16, 0.0], 3, Vector2(1, 0.16)),
					"pipi" if j != 1 else "pipi_s", Vector3(r * 0.85 * e, y + r * 0.1, -r * 0.3 - 0.012 * j))


func _mosse_occhio(lib: AnimationLibrary, p: Dictionary = {}) -> void:
	var co := at("Corpo")
	var T := 0.42 * float(p.get("s", 1.0))
	for nm in ["fermo", "cammina", "attacco"]:
		anim(lib, nm, T, nm != "attacco", [
			["Corpo/Ala_sx:rotation", [[0.0, Vector3(0, 0, -0.55)], [T * 0.5, Vector3(0, 0, 0.6)], [T, Vector3(0, 0, -0.55)]]],
			["Corpo/Ala_dx:rotation", [[0.0, Vector3(0, 0, 0.55)], [T * 0.5, Vector3(0, 0, -0.6)], [T, Vector3(0, 0, 0.55)]]],
			["Corpo:position", [[0.0, co + Vector3(0, -0.05, 0)], [T * 0.5, co + Vector3(0, 0.06, 0)], [T, co + Vector3(0, -0.05, 0)]]],
		])


## il Millennium Falcon: muso (le due ganasce) verso +Z. Nel gioco si vede di fianco, un po' da sotto
func _falcon(_p: Dictionary = {}) -> void:
	grp("Corpo", "", Vector3(0, 0.5, 0))
	P_(lo([Vector3(0, -0.34, 0), Vector3(0, -0.12, 0), Vector3(0, 0.12, 0), Vector3(0, 0.34, 0)], [0.55, 1.5, 1.5, 0.55], 14), "grigio", Vector3(0, 0.5, 0))
	P_(lo([Vector3(0, -0.07, 0), Vector3(0, 0.07, 0)], [1.54, 1.54], 14, Vector2.ONE, [], false), "metallo", Vector3(0, 0.5, 0))
	for e in [-1.0, 1.0]:
		# le ganasce, rastremate in punta
		P_(lo([Vector3(0, 0, 0), Vector3(0, 0, 0.8), Vector3(0, 0, 1.45)], [0.34, 0.28, 0.14], 4, Vector2(1, 0.55)), "grigio", Vector3(0.45 * e, 0.5, 1.15))
	P_(box(Vector3(0.5, 0.16, 0.5)), "metallo", Vector3(0, 0.5, 1.45))
	# la cabina di lato, col vetro in punta
	P_(box(Vector3(0.7, 0.24, 0.35)), "metallo", Vector3(1.4, 0.5, 0.35))
	P_(lo([Vector3(0, 0, 0), Vector3(0, 0, 1.0), Vector3(0, 0, 1.4)], [0.25, 0.25, 0.1], 8), "grigio", Vector3(1.72, 0.5, 0.25))
	P_(ball(0.13, 6, 3), "nero", Vector3(1.72, 0.5, 1.65))
	# cannoni, parabola e la banda azzurra dei motori
	for y in [-1.0, 1.0]:
		P_(ball(0.34, 8, 3), "metallo", Vector3(0, 0.5 + 0.33 * y, 0), Vector3.ZERO, Vector3(1, 0.5, 1))
		for e in [-1.0, 1.0]:
			P_(box(Vector3(0.05, 0.05, 0.55)), "nero", Vector3(0.09 * e, 0.5 + 0.45 * y, 0.28))
	P_(box(Vector3(0.06, 0.34, 0.06)), "metallo", Vector3(-0.6, 0.95, 0.4))
	P_(ball(0.32, 8, 3), "bianco", Vector3(-0.6, 1.15, 0.42), Vector3(1.1, 0, 0), Vector3(1, 0.3, 1))
	for i in 9:
		var a := PI + (i - 4) * 0.19
		P_(box(Vector3(0.3, 0.13, 0.08)), "tron_luce", Vector3(sin(a) * 1.53, 0.5, cos(a) * 1.53), Vector3(0, a, 0))
	# pannelli e portelli sulla pancia
	for v in [[-0.7, 0.4, 0.4], [0.55, -0.6, 0.3], [-0.2, -0.9, 0.5], [0.7, 0.55, 0.25]]:
		P_(box(Vector3(v[2], 0.04, v[2] * 0.7)), "metallo", Vector3(v[0], 0.24, v[1]))


func _mosse_falcon(lib: AnimationLibrary, _p: Dictionary = {}) -> void:
	var co := at("Corpo")
	anim(lib, "fermo", 1.0, true, [["Corpo:position", [[0.0, co], [0.5, co + Vector3(0, 0.08, 0)], [1.0, co]]]])


## la balena di "Guida galattica": muso verso +Z, coda in fondo
func _balena(_p: Dictionary = {}) -> void:
	grp("Corpo", "", Vector3(0, 1.4, 0))
	P_(lo([Vector3(0, 0, 3.0), Vector3(0, 0.05, 2.2), Vector3(0, 0, 0.4), Vector3(0, 0.05, -1.8), Vector3(0, 0.3, -3.2), Vector3(0, 0.55, -4.0)],
			[0.5, 1.25, 1.5, 0.95, 0.35, 0.18], 10), "troll", Vector3(0, 1.4, 0))
	P_(ball(1.15, 9, 5), "grigio", Vector3(0, 0.75, 0.7), Vector3.ZERO, Vector3(0.95, 0.62, 1.9))
	for e in [-1.0, 1.0]:
		P_(ball(0.14, 5, 3), "nero", Vector3(1.12 * e, 1.5, 2.05))
		P_(ball(0.05, 4, 2), "bianco", Vector3(1.24 * e, 1.55, 2.1))
		P_(lo([Vector3(0, 0, 0), Vector3(0.7 * e, -0.35, -0.3), Vector3(1.4 * e, -0.5, -0.9)], [0.35, 0.28, 0.0], 4, Vector2(1, 0.25)), "troll", Vector3(1.2 * e, 0.9, 1.0))
		P_(lo([Vector3(0, 0, 0), Vector3(0.7 * e, 0.25, -0.35), Vector3(1.35 * e, 0.45, -0.95)], [0.25, 0.3, 0.0], 4, Vector2(1, 0.22)), "troll", Vector3(0, 1.95, -4.0))


func _mosse_balena(lib: AnimationLibrary, _p: Dictionary = {}) -> void:
	var co := at("Corpo")
	anim(lib, "fermo", 1.2, true, [["Corpo:position", [[0.0, co], [0.6, co + Vector3(0, 0.1, 0)], [1.2, co]]]])


func _petunie(_p: Dictionary = {}) -> void:
	grp("Corpo", "", Vector3(0, 0.4, 0))
	P_(lo([Vector3(0, 0, 0), Vector3(0, 0.55, 0)], [0.26, 0.4], 8), "ruggine", Vector3.ZERO)
	P_(lo([Vector3(0, 0, 0), Vector3(0, 0.12, 0)], [0.45, 0.45], 8), "ruggine", Vector3(0, 0.5, 0))
	for i in 5:
		var x := -0.4 + 0.2 * i
		var top := 1.15 - 0.09 * absi(i - 2)
		P_(lo([Vector3(0, 0, 0), Vector3(x * 0.6, top - 0.55, 0)], [0.025, 0.02], 4), "pelle", Vector3(x * 0.4, 0.58, 0.05 * (i % 2)))
		P_(ball(0.14, 6, 3), "viola" if i % 2 == 0 else "rosso", Vector3(x, top, 0.05 * (i % 2)), Vector3.ZERO, Vector3(1, 0.75, 1))
		P_(ball(0.05, 4, 2), "oro", Vector3(x, top, 0.05 * (i % 2) + 0.13))


func _mosse_petunie(lib: AnimationLibrary, _p: Dictionary = {}) -> void:
	var co := at("Corpo")
	anim(lib, "fermo", 1.0, true, [["Corpo:position", [[0.0, co], [1.0, co]]]])


# ================================================================== tutti gli altri: modelli base + ricette
## I parametri di ogni modello, per il laboratorio: [nome, tipo, ...]. Tipi: "num" min max passo predefinito;
## "col" un colore della tavolozza; "col?" un colore o niente; "scelta" le voci ("" = niente); "si" vero/falso.
## Un parametro vuoto o falso si toglie dalla ricetta (cosi' "ha la coda" vuol dire che c'e' la chiave "coda").
const OGGETTI := ["", "spada", "spadone", "pugnale", "ascia", "mannaia", "martello", "clava", "clava_gelo", "mazza", "lancia", "forcone", "scopa",
	"zappa", "pala", "falce", "bastone", "bastone_vecchio", "bastone_gelo", "arco", "torcia", "pistola", "fucile", "motosega", "laser", "kukri"]
const SCHEMA_COMUNE := [["seme", "num", 0, 99, 1, 0]]
const SCHEMA := {
	"umano": [["h", "num", 0.4, 1.4, 0.02, 1.0], ["w", "num", 0.6, 2.0, 0.05, 1.0], ["curvo", "num", 0.0, 0.8, 0.05, 0.0], ["pancia", "num", 0.7, 1.6, 0.05, 1.0],
		["passo", "num", 0.3, 1.2, 0.05, 0.7], ["slancio", "num", 0.3, 1.6, 0.05, 1.0],
		["col", "col"], ["pelle", "col"], ["gambe", "col"], ["piedi", "col"], ["veste", "col?"], ["occhi", "col"],
		["testa", "scelta", ["tonda", "cappuccio", "teschio", "elmo", "becco", "muso", "sacco"]], ["testa_col", "col?"],
		["cappello", "scelta", ["", "larga", "punta", "berretto", "cuffia", "elmo", "elmo_corna", "furia_punta", "furia_gocce", "furia_piatta"]], ["cappello_col", "col?"], ["cappello_mod", "scelta", ["", "cappellino"]],
		["capelli", "col?"], ["barba", "col?"], ["corna", "col?"], ["orecchie", "scelta", ["", "punta"]], ["zanne", "si"], ["corona", "si"],
		["braccia", "scelta", ["", "avanti"]], ["arma", "scelta", OGGETTI], ["arma_mod", "scelta", OGGETTI],
		["sx", "scelta", ["", "libro", "lanterna", "scudo", "cesto", "torcia", "palla"]], ["armi", "si"],
		["mantello", "col?"], ["ali", "col?"], ["piume", "col?"], ["coda", "col?"], ["artigli", "col?"], ["stracci", "col?"], ["spallacci", "col?"],
		["grembiule", "col?"], ["colletto", "col?"], ["pelliccia", "col?"], ["gobba", "col?"], ["borsa", "col?"], ["scaglie", "col?"],
		["moncherini", "si"], ["fiamme", "si"], ["cuciture", "si"], ["catene", "si"], ["cappio", "si"], ["fluttua", "si"], ["testa_mod", "scelta", ["", "cuffie", "occhiali"]]],
	"quadrupede": [["lung", "num", 0.2, 1.4, 0.02, 0.8], ["alto", "num", 0.08, 0.9, 0.02, 0.45], ["r", "num", 0.05, 0.3, 0.01, 0.18], ["muso", "num", 0.0, 0.35, 0.01, 0.15],
		["collo", "num", 0.0, 0.5, 0.02, 0.0], ["passo", "num", 0.2, 1.0, 0.05, 0.5], ["col", "col"], ["col2", "col?"], ["occhi", "col"],
		["orecchie", "scelta", ["", "punta", "lunghe", "tonde"]], ["coda", "scelta", ["", "topo", "folta", "batuffolo", "corta"]], ["punta_coda", "col?"],
		["palchi", "si"], ["denti", "si"], ["salta", "si"], ["canide", "si"], ["inquieto", "si"], ["scolpito", "si"], ["folle", "si"], ["lenzuolo", "si"], ["disegno", "si"], ["dorso", "col?"]],
	"uccello": [["s", "num", 0.3, 1.6, 0.05, 1.0], ["vola", "si"], ["col", "col"], ["occhi", "col"]],
	"ragno": [["s", "num", 0.3, 2.0, 0.05, 1.0], ["col", "col"]],
	"rospo": [["s", "num", 0.3, 2.0, 0.05, 1.0], ["col", "col"]],
	"fuoco": [["s", "num", 0.3, 2.0, 0.05, 1.0]],
	"libro": [["s", "num", 0.3, 3.0, 0.05, 1.0], ["spessore", "num", 0.4, 2.0, 0.05, 1.0], ["col", "col"], ["carta", "col"], ["sigillo", "col"]],
	"scheletro": [["arco", "si"]],
	"melma": [["madre", "si"]],
	"eroe": [], "bestia": [], "troll": [], "pipistrello": [], "mano": [], "balena": [], "petunie": [], "falcon": [],
	"occhio": [["s", "num", 0.6, 2.2, 0.05, 1.0], ["cilindro", "si"], ["teschio", "si"], ["iride", "col"]],
}


## i colori della tavolozza (nome -> esadecimale)
static func tavolozza() -> Dictionary:
	var d := {}
	d.merge(C)
	d.merge(COLORI_PIU)
	return d


const COLORI_PIU := {
	"carne": "c8987a", "carne_s": "6a4232", "pallido": "d8d2cc", "pallido_s": "6a6470", "grigio": "8a8a92", "tela": "a8987a", "tela_s": "4e4434",
	"cuoio": "6e4428", "cuoio_s": "2e1a10", "verde": "4a6a32", "verde_s": "1e2e14", "blu": "34488e", "blu_s": "141c3e", "bianco": "dcd6c8", "bianco_s": "7a7484",
	"marrone": "5a3e2a", "marrone_s": "241810", "fuoco": "ff9a30", "laser": "ff3a3a", "ghiaccio": "9ad4ec", "ghiaccio_s": "3a6a8a", "pietra": "72727c", "pietra_s": "2e2e36",
	"goblin": "6e8e3a", "goblin_s": "2a3a14", "coboldo": "9a5e36", "coboldo_s": "3e2210", "zombi": "7e8e66", "zombi_s": "34402a", "ghoul": "8e8a86", "ghoul_s": "36302e",
	"lucertola": "4a7e5a", "lucertola_s": "1a3424", "rosso_vivo": "b0302a", "nero_veste": "221e28", "nero_veste_s": "0a080e", "corda": "8e7848", "pelo_bianco": "dce0e4", "pelo_bianco_s": "7a8494",
	"cervo": "8e6642", "cervo_s": "3a2818", "volpe": "c0682a", "volpe_s": "50240c", "coniglio": "9e8e7a", "coniglio_s": "443a30", "ratto": "5e544a", "ratto_s": "221e1a",
	"corvo": "26242e", "corvo_s": "0c0a10", "rospo": "5e6e2c", "rospo_s": "222c0c", "rana": "5e9e3c", "rana_s": "1e4210", "ragno": "2e2630", "ragno_s": "0e0a10",
	"brace": "3e2e2a", "brace_s": "120c0a", "spettro": "5e6e80", "spettro_s": "1e2632", "azzurro": "4a7ab4", "azzurro_s": "1a2e4e", "carta": "c8b48a", "carta_s": "6e5e44", "controluce": "16243c", "controluce_s": "04070e", "biondo": "bc9c4c", "biondo_s": "5a4418", "marmo": "d9d5ca", "marmo_s": "6c6872",
	"piume": "6a5a6e", "piume_s": "28202c", "orco": "5e7a3e", "orco_s": "222e14", "ogre": "a08a6a", "ogre_s": "4a3a28", "paglia": "c8b060", "paglia_s": "6a5420",
	"pelo": "6a5440", "pelo_s": "2a2018", "vetro": "c8e0b0",
	# canidi di notte: pelo freddo e sporco
	"gesso": "b9b5ac", "gesso_s": "4a4854", "inchiostro": "1c1a22", "inchiostro_s": "08070c", "lenzuolo": "c4bfb0", "lenzuolo_s": "3c3c4a", "husky_orecchio": "2c2628", "husky_orecchio_s": "0e0b0e", "husky_chiaro": "a9a9a6", "husky_chiaro_s": "3e434e", "husky_pelo": "7e858e", "husky_pelo_s": "262c36", "husky_dorso": "383d46", "husky_dorso_s": "14171c", "volpe_pelo": "6c5646", "volpe_pelo_s": "211812", "volpe_zampe": "1e1816", "volpe_zampe_s": "080606", "volpe_punta": "b4aca0", "volpe_punta_s": "5a5650",
	# le tre Furie (Atto II): Lampo, Pioggia, Tuono
	"lampo": "34304a", "lampo_s": "15121f", "pioggia": "6c7280", "pioggia_s": "2e323c", "tuono": "8a7050", "tuono_s": "43341f", "stoppia": "a8925c", "stoppia_s": "52461f",
	# echi del Cronotone: tute nere con linee di luce (le "luce" sono in LUCE: brillano, senza contorno)
	"tron_nero": "0b1018", "tron_nero_s": "03050a", "tron_luce": "3ad8ff", "tron_luce_r": "ff7a1a", "tron_luce_g": "ffe14a",
}

var rng := RandomNumberGenerator.new()
var hidden: Array = []      # gruppi nascosti nella scena (armi di riserva, oggetti moderni)
var colpo := ""             # che attacco fa l'umano costruito


func j(a: float) -> float:
	return rng.randf_range(-a, a)


func col_of(k: String) -> String:
	return str(C[k]) if C.has(k) else str(COLORI_PIU[k])


func has_col(k: String) -> bool:
	return C.has(k) or COLORI_PIU.has(k)


## percorso del nodo di un gruppo dentro Verso
func gpath(g: String) -> String:
	var par: String = groups[g][0]
	return g if par == "" else gpath(par) + "/" + g


func has_g(g: String) -> bool:
	return groups.has(g)


## un pezzo in coordinate locali di un oggetto tenuto (origine nella mano, base b)
func W_(b: Basis, o: Vector3, m: Mesh, k: String, lp: Vector3, lr := Vector3.ZERO, sc := Vector3.ONE) -> void:
	var bb := b * Basis.from_euler(lr)
	var s := bb.get_scale()
	P_(m, k, o + b * lp, bb.orthonormalized().get_euler(), sc * s)


## un oggetto in mano, lungo il suo asse Y locale
func _oggetto(tipo: String, o: Vector3, rot: Vector3, s: float) -> void:
	var b := Basis.from_euler(rot).scaled(Vector3.ONE * s)
	var z := Vector3.ZERO
	match tipo:
		"spada", "spadone", "pugnale":
			var ln: float = {"spada": 0.62, "spadone": 1.0, "pugnale": 0.3}[tipo]
			var wd := 0.06 if tipo == "spadone" else 0.045
			W_(b, o, lo([z, Vector3(0, ln * 0.8, 0.01), Vector3(j(0.02), ln, 0)], [wd, wd * 0.85, 0.0], 3, Vector2(1, 0.3), [], false), "acciaio", Vector3(0, 0.04, 0))
			W_(b, o, box(Vector3(0.2 if tipo != "pugnale" else 0.1, 0.03, 0.04)), "oro", Vector3(0, 0.03, 0), Vector3(0, 0, j(0.2)))
			W_(b, o, lo([Vector3(0, -0.12, 0), Vector3(0, 0.03, 0)], [0.022, 0.022], 4), "cuoio", z)
			W_(b, o, ball(0.03, 4, 2), "oro", Vector3(0, -0.13, 0))
		"ascia", "mannaia":
			W_(b, o, lo([Vector3(0, -0.2, 0), Vector3(j(0.02), 0.65, 0)], [0.028, 0.03], 4), "legno", z)
			W_(b, o, _lama([[0.0, -0.05, 0.05, 0.02], [0.05, -0.12, 0.15, 0.018], [0.2, -0.16, 0.17, 0.01], [0.25, -0.14, 0.15, 0.001]] if tipo == "mannaia" else [[0.0, -0.04, 0.04, 0.022], [0.1, -0.06, 0.07, 0.018], [0.18, -0.15, 0.17, 0.01], [0.235, -0.1, 0.11, 0.001]]), "acciaio", Vector3(0.02, 0.55, 0), Vector3(0, 0, 0.1))
			if tipo == "ascia":
				W_(b, o, _lama([[0.0, -0.04, 0.04, 0.022], [-0.08, -0.05, 0.06, 0.016], [-0.14, -0.11, 0.12, 0.009], [-0.18, -0.07, 0.08, 0.001]]), "acciaio", Vector3(-0.02, 0.55, 0), Vector3(0, 0, -0.1))
		"martello":
			W_(b, o, lo([Vector3(0, -0.2, 0), Vector3(0, 0.55, 0)], [0.028, 0.03], 4), "legno", z)
			W_(b, o, box(Vector3(0.3, 0.16, 0.16)), "metallo", Vector3(0.0, 0.58, 0), Vector3(0, 0, j(0.15)))
		"clava", "clava_gelo":
			W_(b, o, lo([Vector3(0, -0.12, 0), Vector3(0.03, 0.4, 0.0), Vector3(0.08, 0.8, 0.03)], [0.04, 0.075, 0.12], 5, Vector2.ONE, [], true, 0.4), "legno", z)
			for i in 4:
				var a := TAU * i / 4.0 + 0.3
				W_(b, o, lo([z, Vector3(0, 0.1, 0)], [0.025, 0.0], 3), "ghiaccio" if tipo == "clava_gelo" else "metallo", Vector3(0.07 + cos(a) * 0.11, 0.62 + 0.05 * i, sin(a) * 0.11),
						Vector3(sin(a) * 1.2, 0, -cos(a) * 1.2))
		"mazza":
			W_(b, o, lo([Vector3(0, -0.15, 0), Vector3(0, 0.3, 0), Vector3(0.01, 0.75, 0)], [0.025, 0.04, 0.065], 6, Vector2.ONE, [], true), "paglia", z)
			W_(b, o, lo([Vector3(0, -0.15, 0), Vector3(0, 0.05, 0)], [0.03, 0.03], 6), "nero", z)
		"kukri":      # la lama curva delle Furie: si allarga verso la punta e piega in avanti
			W_(b, o, lo([Vector3(0, -0.12, 0), Vector3(0, 0.05, 0)], [0.025, 0.025], 5), "nero", z)
			W_(b, o, box(Vector3(0.09, 0.03, 0.05)), "oro", Vector3(0, 0.06, 0))
			W_(b, o, lo([Vector3(0, 0.06, 0), Vector3(-0.02, 0.24, 0), Vector3(0.06, 0.46, 0), Vector3(0.2, 0.6, 0)], [0.04, 0.05, 0.09, 0.0], 4, Vector2(1, 0.22), [], false), "acciaio", z)
		"lancia":
			W_(b, o, lo([Vector3(0, -0.5, 0), Vector3(j(0.02), 0.9, 0)], [0.022, 0.022], 4), "legno", z)
			W_(b, o, lo([z, Vector3(0, 0.22, 0)], [0.05, 0.0], 3, Vector2(1, 0.35), [], true), "acciaio", Vector3(0, 0.9, 0))
		"forcone", "scopa":
			W_(b, o, lo([Vector3(0, -0.5, 0), Vector3(j(0.02), 0.85, 0)], [0.022, 0.022], 4), "legno", z)
			if tipo == "forcone":
				W_(b, o, box(Vector3(0.2, 0.025, 0.025)), "metallo", Vector3(0, 0.86, 0))
				for i in 3:
					W_(b, o, lo([z, Vector3(j(0.02), 0.2 - 0.03 * (i % 2), 0)], [0.014, 0.0], 3), "metallo", Vector3(-0.09 + 0.09 * i, 0.86, 0))
			else:
				W_(b, o, lo([z, Vector3(0, -0.28, 0)], [0.04, 0.13], 5, Vector2(1, 0.6), [], false), "paglia", Vector3(0, -0.45, 0))
		"zappa", "pala":
			W_(b, o, lo([Vector3(0, -0.4, 0), Vector3(j(0.02), 0.7, 0)], [0.022, 0.022], 4), "legno", z)
			if tipo == "zappa":
				W_(b, o, box(Vector3(0.05, 0.03, 0.2)), "metallo", Vector3(0, 0.7, 0.1), Vector3(0.3, 0, 0))
			else:
				W_(b, o, box(Vector3(0.18, 0.24, 0.025)), "metallo", Vector3(0, -0.5, 0.0), Vector3(0.15, 0, 0))
		"falce":
			W_(b, o, lo([Vector3(0, -0.5, 0), Vector3(0.03, 0.4, 0), Vector3(-0.02, 1.0, 0)], [0.025, 0.025, 0.022], 4), "legno", z)
			W_(b, o, lo([z, Vector3(0.25, 0.06, 0.0), Vector3(0.5, -0.04, 0), Vector3(0.62, -0.2, 0)], [0.07, 0.06, 0.04, 0.0], 3, Vector2(1, 0.2), [], false), "acciaio", Vector3(-0.02, 0.98, 0))
		"bastone", "bastone_vecchio", "bastone_gelo":
			W_(b, o, lo([Vector3(0, -0.6, 0), Vector3(0.03, 0.2, 0), Vector3(-0.02, 0.62, 0.01), Vector3(0.05, 0.75, 0)], [0.025, 0.028, 0.026, 0.04], 4), "legno", z)
			if tipo == "bastone":
				W_(b, o, ball(0.06, 5, 3), "occhi", Vector3(0.06, 0.82, 0))
				W_(b, o, lo([Vector3(0.05, 0.75, 0), Vector3(0.12, 0.88, 0.0), Vector3(0.06, 0.95, 0)], [0.015, 0.012, 0.0], 3), "legno", z)
			elif tipo == "bastone_gelo":
				W_(b, o, lo([z, Vector3(0, 0.2, 0)], [0.05, 0.0], 4, Vector2.ONE, [], true, 0.3), "ghiaccio", Vector3(0.05, 0.75, 0))
		"arco":
			W_(b, o, lo([Vector3(0, -0.42, -0.08), Vector3(0, -0.2, 0.02), Vector3(0, 0.0, 0.04), Vector3(0, 0.2, 0.02), Vector3(0, 0.42, -0.08)], [0.015, 0.022, 0.026, 0.022, 0.015], 4), "legno", z)
			W_(b, o, lo([Vector3(0, -0.42, -0.08), Vector3(0, 0.42, -0.08)], [0.005, 0.005], 3), "denti", z)
		"torcia":
			W_(b, o, lo([Vector3(0, -0.2, 0), Vector3(0, 0.3, 0)], [0.025, 0.035], 4), "legno", z)
			W_(b, o, lo([z, Vector3(j(0.03), 0.12, 0), Vector3(0.02, 0.24, 0)], [0.07, 0.05, 0.0], 4, Vector2.ONE, [], true, 0.5), "fuoco", Vector3(0, 0.3, 0))
		"pistola":
			W_(b, o, box(Vector3(0.05, 0.12, 0.06)), "gomma", Vector3(0, 0.0, 0))
			W_(b, o, box(Vector3(0.05, 0.07, 0.24)), "metallo", Vector3(0, 0.08, 0.08))
		"fucile":
			W_(b, o, lo([Vector3(0, 0.05, -0.25), Vector3(0, 0.06, 0.0)], [0.045, 0.035], 4), "legno", z)
			W_(b, o, lo([Vector3(0, 0.08, 0.0), Vector3(0, 0.09, 0.55)], [0.025, 0.022], 5), "metallo", z)
		"motosega":
			W_(b, o, box(Vector3(0.12, 0.16, 0.24)), "cartello", Vector3(0, 0.05, 0.0))
			W_(b, o, box(Vector3(0.03, 0.08, 0.5)), "metallo", Vector3(0, 0.06, 0.35))
			W_(b, o, lo([Vector3(-0.05, 0.14, -0.06), Vector3(0, 0.2, 0.0), Vector3(0.05, 0.14, 0.06)], [0.012, 0.012, 0.012], 3), "gomma", z)
		"laser":
			W_(b, o, lo([Vector3(0, -0.14, 0), Vector3(0, 0.06, 0)], [0.026, 0.026], 5), "metallo", z)
			W_(b, o, lo([Vector3(0, 0.06, 0), Vector3(0, 0.85, 0)], [0.025, 0.02], 5), "laser", z)
		"libro":
			W_(b, o, box(Vector3(0.18, 0.04, 0.24)), "rosso_s", z, Vector3(0, 0, j(0.2)))
			W_(b, o, box(Vector3(0.16, 0.045, 0.22)), "denti", Vector3(0.01, 0, 0))
		"lanterna":
			W_(b, o, lo([z, Vector3(0, -0.12, 0)], [0.008, 0.008], 3), "metallo", z)
			W_(b, o, box(Vector3(0.1, 0.13, 0.1)), "metallo", Vector3(0, -0.2, 0))
			W_(b, o, ball(0.045, 4, 2), "fuoco", Vector3(0, -0.2, 0.06))
		"scudo":
			W_(b, o, lo([Vector3(0, 0, -0.02), Vector3(0, 0, 0.02)], [0.2, 0.2], 6, Vector2(1, 1.2), [], true, 0.3), "legno", Vector3(-0.05, 0.05, 0.05), Vector3(0, -1.2, 0))
			W_(b, o, ball(0.05, 4, 2), "metallo", Vector3(-0.08, 0.05, 0.06))
		"cesto":
			W_(b, o, lo([Vector3(0, -0.2, 0), Vector3(0, -0.05, 0)], [0.1, 0.14], 6, Vector2.ONE, [], false), "paglia", z)
			W_(b, o, lo([Vector3(-0.12, -0.05, 0), Vector3(0, 0.08, 0), Vector3(0.12, -0.05, 0)], [0.012, 0.012, 0.012], 3), "paglia", z)
		"palla":
			for i in 4:
				W_(b, o, lo([z, Vector3(0, -0.09, 0)], [0.015, 0.015], 3), "metallo", Vector3(j(0.02), -0.09 * i, 0), Vector3(0, i * 1.3, 0))
			W_(b, o, ball(0.14, 6, 3), "metallo", Vector3(0.02, -0.45, 0))
			for i in 6:
				var a := TAU * i / 6.0
				W_(b, o, lo([z, Vector3(0, 0.07, 0)], [0.025, 0.0], 3), "metallo", Vector3(0.02 + cos(a) * 0.13, -0.45 + sin(a) * 0.13, 0), Vector3(0, 0, a - PI / 2.0))


const FENDENTE := ["spada", "spadone", "pugnale", "ascia", "mannaia", "martello", "clava", "clava_gelo", "mazza", "falce", "forcone", "zappa", "pala", "torcia", "motosega", "laser", "scopa"]


static func colpo_di(arma: String) -> String:
	if arma in FENDENTE:
		return "fendente"
	if arma == "lancia":
		return "affondo"
	if arma == "arco":
		return "arco"
	if arma in ["pistola", "fucile"]:
		return "spara"
	if arma.begins_with("bastone"):
		return "magia"
	return "graffio"


func _cappello(tipo: String, hc: Vector3, hr: float, k: String) -> void:
	var top := hc + Vector3(0, hr * 0.75, 0)
	match tipo:
		"larga":
			P_(lo([Vector3(0, 0, 0), Vector3(0, 0.02, 0)], [hr * 2.0, hr * 1.9], 7, Vector2(1, 0.9), [], true, 0.2), k, top + Vector3(0, -0.02, 0), Vector3(j(0.15), 0, j(0.15)))
			P_(lo([Vector3(0, 0, 0), Vector3(j(0.02), hr * 0.8, 0)], [hr * 0.95, hr * 0.8], 6), k, top)
		"punta":
			P_(lo([Vector3(0, 0, 0), Vector3(0, 0.02, 0)], [hr * 1.9, hr * 1.8], 7, Vector2.ONE, [], true, 0.2), k, top + Vector3(0, -0.04, 0), Vector3(j(0.15), 0, j(0.15)))
			P_(lo([Vector3(0, 0, 0), Vector3(0.02, hr * 1.4, -0.03), Vector3(hr * 0.6, hr * 2.4, -0.06), Vector3(hr * 1.2, hr * 2.4, -0.02)], [hr * 0.95, hr * 0.55, hr * 0.2, 0.0], 5), k, top)
		"berretto":
			P_(ball(hr * 1.05, 6, 3), k, top + Vector3(0, -hr * 0.25, -hr * 0.1), Vector3(-0.3, 0, j(0.2)), Vector3(1.05, 0.55, 1.1))
		"furia_punta", "furia_gocce", "furia_piatta":      # le Furie: cappellone di paglia con cupola, frangia e ciuffo
			var tesa := hr * 2.9
			var giro := Vector3(-0.14, 0, j(0.06))
			P_(lo([Vector3(0, 0, 0), Vector3(0, 0.03, 0)], [tesa, tesa * 0.92], 11, Vector2.ONE, [], true, 0.2), k, top + Vector3(0, -0.03, 0), giro)
			P_(lo([Vector3(0, 0, 0), Vector3(0, hr * 0.9, 0), Vector3(0, hr * 1.2, 0)], [hr * 1.45, hr * 1.0, hr * 0.35], 9), k, top, giro)
			P_(lo([Vector3(0, 0, 0), Vector3(0, hr * 0.14, 0)], [hr * 1.32, hr * 1.24], 9), "marrone", top + Vector3(0, hr * 0.3, 0), giro)
			for s in [-1.0, 1.0]:      # il sottogola
				P_(lo([hc + Vector3(hr * 0.95 * s, hr * 0.7, hr * 0.35), hc + Vector3(hr * 0.75 * s, -hr * 0.4, hr * 0.7), hc + Vector3(0, -hr * 0.85, hr * 0.85)], [0.013, 0.013, 0.013], 3), "nero")
			var rb := Basis.from_euler(giro)
			for i in 22:
				var a := TAU * i / 22.0
				var orlo := rb * Vector3(cos(a) * tesa * 0.97, 0, sin(a) * tesa * 0.97)
				P_(lo([Vector3(0, 0, 0), Vector3(cos(a) * hr * 0.2, -hr * (0.3 + rng.randf() * 0.25), sin(a) * hr * 0.2)], [hr * 0.13, 0.0], 3), k, top + Vector3(0, -0.02, 0) + orlo)
			for i in 5:
				P_(lo([Vector3(0, 0, 0), Vector3(j(0.07), hr * 0.8, j(0.07))], [hr * 0.1, 0.0], 3), k, top + Vector3(0, hr * 1.15, 0), giro)
		"cappellino":
			P_(ball(hr * 1.03, 6, 3), "cartello", top + Vector3(0, -hr * 0.25, 0), Vector3.ZERO, Vector3(1.0, 0.6, 1.0))
			P_(box(Vector3(hr * 1.4, 0.02, hr * 1.2)), "cartello", top + Vector3(0, -hr * 0.3, hr * 0.95), Vector3(0.15, 0, 0))
		"cuffia":
			P_(ball(hr * 1.12, 6, 3), k, hc + Vector3(0, hr * 0.15, -hr * 0.15), Vector3(-0.3, 0, 0), Vector3(1.0, 1.0, 1.05))
		"elmo", "elmo_corna":
			P_(ball(hr * 1.1, 6, 3), k, top + Vector3(0, -hr * 0.4, 0), Vector3.ZERO, Vector3(1.0, 0.75, 1.0))
			P_(box(Vector3(0.03, hr * 0.6, 0.03)), k, hc + Vector3(0, 0, hr * 1.02))
			if tipo == "elmo_corna":
				for s in [-1.0, 1.0]:
					P_(lo([Vector3(0, 0, 0), Vector3(hr * 0.6 * s, hr * 0.3, 0), Vector3(hr * 0.9 * s, hr * 1.0, 0.02)], [hr * 0.2, hr * 0.13, 0.0], 4), "osso", top + Vector3(hr * 0.75 * s, -hr * 0.3, 0))


## un umano storto (anche chi fluttua): gambe, busto, testa, braccia, e cio' che ha addosso
func _umano(p: Dictionary) -> void:
	var h := float(p.get("h", 1.0))
	var w := float(p.get("w", 1.0)) * h
	var col := str(p.get("col", "viola"))
	var pelle := str(p.get("pelle", "carne"))
	var gam := str(p.get("gambe", "nero"))
	var piedi := str(p.get("piedi", "nero"))
	var veste := str(p.get("veste", ""))
	var vola := bool(p.get("fluttua", false))
	var curvo := float(p.get("curvo", 0.0))
	var pancia := float(p.get("pancia", 1.0))
	var occ := str(p.get("occhi", "nero"))
	var arma := str(p.get("arma", ""))
	colpo = colpo_di(arma)
	var hy := 0.55 * h
	var sh := 1.0 * h
	var lean := curvo * 0.16 * h       # quanto le spalle stanno avanti
	var base := 0.25 * h if vola else 0.0
	if vola:
		grp("Ombra", "", Vector3.ZERO)
		P_(ball(0.25 * w, 6, 2), "gomma", Vector3(0, 0.005, 0), Vector3.ZERO, Vector3(1.3, 0.02, 0.9))
	else:
		for s in [-1.0, 1.0]:
			var hip := Vector3(0.09 * w * s, hy, 0)
			var ft := Vector3(0.12 * w * s + j(0.02), 0.04 * h, j(0.03))
			var lato := "sx" if s < 0 else "dx"
			if veste == "":
				var kn := (hip + ft) * 0.5 + Vector3(j(0.03) * h, 0, 0.03 * h)
				_gamba(lato, hip, kn, ft, [0.065 * w, 0.055 * w, 0.045 * w], 4, gam, 0.056 * w)
			else:
				grp("Gamba_" + lato, "", hip)
			P_(ball(0.075 * w, 5, 3), piedi, ft + Vector3(0, 0, 0.04 * h), Vector3(0, j(0.3), 0), Vector3(1, 0.6, 1.6 + j(0.3)))
	grp("Corpo", "", Vector3(0, hy + base, 0))
	# il busto e' un sacco a campana come quello di Kilgore: largo e sfrangiato in basso, stretto alle spalle
	var b0 := Vector3(0, hy - 0.14 * h + base, 0)
	var b1 := Vector3(j(0.02) * h, (hy + sh) * 0.5 + base, 0.02 * h + lean * 0.4)
	var b2 := Vector3(j(0.02) * h, sh + base, lean)
	var orlo: Array = []
	for i in 5:
		orlo.append(rng.randf() * 0.09 * h)
	P_(lo([b0, b1, b2], [0.25 * w, 0.21 * w * pancia, 0.14 * w], 5, Vector2(1, 0.85), orlo, true, rng.randf() * 0.6), col, Vector3.ZERO, Vector3(0, 0, j(0.06)))
	if veste != "" or vola:
		var vc := veste if veste != "" else col
		var fr: Array = []
		for i in 6:
			fr.append(rng.randf() * (0.18 if vola else 0.06) * h)
		P_(lo([Vector3(0, hy + 0.08 * h + base, 0), Vector3(0, (0.03 * h if not vola else 0.1 * h) + base, 0)], [0.2 * w * pancia, 0.32 * w], 6, Vector2(1, 0.85), [], false, 0.2), vc)
		if vola:
			P_(lo([Vector3(0, 0.1 * h + base, 0), Vector3(0, -0.05 * h + base, 0)], [0.32 * w, 0.22 * w], 6, Vector2(1, 0.85), fr, false, 0.7), vc)
	var hips := b0 + Vector3(0, 0.04 * h, 0)
	if p.has("stracci"):
		var fr2: Array = []
		for i in 7:
			fr2.append(rng.randf() * 0.12 * h)
		P_(lo([hips + Vector3(0, 0.08 * h, 0), hips + Vector3(0, -0.06 * h, 0)], [0.21 * w * pancia, 0.25 * w], 7, Vector2(1, 0.85), [], false, 0.3), str(p["stracci"]))
		P_(lo([hips + Vector3(0, -0.06 * h, 0), hips + Vector3(0, -0.12 * h, 0)], [0.25 * w, 0.26 * w], 7, Vector2(1, 0.85), fr2, false, 0.3), str(p["stracci"]))
	if p.has("grembiule"):
		P_(box(Vector3(0.26 * w, 0.42 * h, 0.02)), str(p["grembiule"]), Vector3(0, hy + 0.08 * h + base, 0.2 * w * pancia + lean * 0.3), Vector3(-0.1 - curvo * 0.2, 0, j(0.08)))
	if p.has("cuciture"):
		for i in 3:
			P_(box(Vector3(0.18 * w, 0.015, 0.015)), "nero", b1 + Vector3(j(0.04), -0.1 * h + 0.09 * h * i, 0.2 * w * pancia), Vector3(0, 0, j(0.5)))
			for k in 3:
				P_(box(Vector3(0.01, 0.05, 0.015)), "nero", b1 + Vector3(-0.06 * w + 0.06 * w * k, -0.1 * h + 0.09 * h * i, 0.205 * w * pancia), Vector3(0, 0, j(0.3)))
	if p.has("gobba"):
		P_(ball(0.17 * w, 5, 3), str(p["gobba"]), b2 + Vector3(0.05 * w, -0.08 * h, -0.14 * w), Vector3(j(0.3), 0, 0), Vector3(1.1, 0.9, 1))
	if p.has("scaglie"):
		for i in 4:
			P_(lo([Vector3(0, 0, 0), Vector3(0, 0.1 * h, -0.02)], [0.04 * w, 0.0], 3), str(p["scaglie"]), b2.lerp(b0, i / 4.0) + Vector3(0, 0, -0.17 * w), Vector3(-0.6, 0, 0))
	if p.has("catene"):
		for i in 7:
			var a := TAU * i / 7.0
			P_(lo([Vector3(0, -0.03, 0), Vector3(0, 0.03, 0)], [0.025, 0.025], 4, Vector2.ONE, [], true), "metallo",
					b1 + Vector3(cos(a) * 0.23 * w * pancia, 0.06 * h - 0.12 * h * (float(i) / 7.0), sin(a) * 0.19 * w * pancia), Vector3(1.2, a, 0))
	if p.has("borsa"):
		P_(box(Vector3(0.06, 0.16 * h, 0.16 * h)), str(p["borsa"]), hips + Vector3(-0.22 * w, 0.06 * h, 0.03), Vector3(0, 0, 0.1))
		P_(lo([hips + Vector3(-0.22 * w, 0.12 * h, 0.03), b2 + Vector3(0.12 * w, 0, 0.14 * w)], [0.012, 0.012], 3), str(p["borsa"]))
	if p.has("fiamme"):
		for i in 5:
			var fp := b2 + Vector3(j(0.18) * w, 0.02 * h, -0.08 * w + j(0.05))
			P_(lo([Vector3(0, 0, 0), Vector3(j(0.04), 0.14 * h, 0), Vector3(j(0.04), 0.24 * h + rng.randf() * 0.12 * h, 0)], [0.06 * w, 0.04 * w, 0.0], 4), "fuoco", fp)
	if p.has("pelliccia"):
		for s in [-1.0, 0.0, 1.0]:
			P_(ball(0.11 * w, 5, 3), str(p["pelliccia"]), b2 + Vector3(0.14 * w * s + j(0.02), 0.0, -0.02), Vector3(j(0.4), 0, j(0.4)), Vector3(1.2, 0.8, 1.1))
	if p.has("spallacci"):
		for s in [-1.0, 1.0]:
			P_(ball(0.1 * w, 5, 3), str(p["spallacci"]), b2 + Vector3(0.2 * w * s, -0.02 * h, 0), Vector3(0, 0, -0.4 * s), Vector3(1.2, 0.7, 1.1))
	if p.has("colletto"):
		P_(sheet(sh + 0.12 * h + base, sh - 0.05 * h + base, 0.2 * w, 0.14 * w, 1.6, 5, 1, [0.0, 0.03, 0.0, 0.05]), str(p["colletto"]), Vector3(0, 0, lean - 0.03))
	if p.has("cappio"):
		P_(lo([b2 + Vector3(0, 0.07 * h, 0), b2 + Vector3(0.02, 0.4 * h, -0.05), b2 + Vector3(-0.03, 0.9 * h, 0.0)], [0.02, 0.018, 0.018], 4), "corda")
		P_(lo([Vector3(0, 0, -0.015), Vector3(0, 0, 0.015)], [0.1 * w, 0.1 * w], 6, Vector2.ONE, [], false), "corda", b2 + Vector3(0, 0.08 * h, 0), Vector3(PI / 2.0, 0, 0.2))
	# testa
	var hr := 0.15 * h * (1.08 if h < 0.8 else 1.0)       # i piccoli hanno la testa grande
	var hc := b2 + Vector3(j(0.02) * h, 0.17 * h, 0.02 * h + lean * 0.3)
	grp("Testa", "Corpo", b2 + Vector3(0, 0.02 * h, 0))
	var tc := str(p.get("testa_col", pelle))
	var face := hc + Vector3(0, 0, hr * 0.9)
	var tsel := str(p.get("testa", "tonda"))
	match tsel:
		"tonda":
			P_(ball(hr, 6, 4), pelle, hc, Vector3(j(0.2), 0, j(0.2)), Vector3(1 + j(0.1), 1.05, 0.95))
		"cappuccio":
			P_(lo([hc + Vector3(0, -hr * 1.3, -hr * 0.2), hc + Vector3(0, -hr * 0.2, -hr * 0.1), hc + Vector3(j(0.02), hr * 0.8, -hr * 0.35), hc + Vector3(hr * 0.4, hr * 1.4, -hr * 0.6)],
					[hr * 1.35, hr * 1.3, hr * 0.8, 0.0], 5, Vector2(1, 0.95), [], false, 0.3), tc)
			P_(ball(hr * 0.85, 5, 3), "nero", hc + Vector3(0, -hr * 0.1, hr * 0.45), Vector3.ZERO, Vector3(1.0, 0.9, 0.5))
			face = hc + Vector3(0, -hr * 0.05, hr * 0.85)
		"teschio":
			P_(ball(hr * 1.05, 6, 4), "osso", hc, Vector3(0, 0, j(0.2)), Vector3(1.05, 0.95, 1.0))
			P_(ball(hr * 0.35, 4, 2), "nero", hc + Vector3(-hr * 0.4, hr * 0.1, hr * 0.8), Vector3.ZERO, Vector3(1, 1.2, 0.5))
			P_(ball(hr * 0.28, 4, 2), "nero", hc + Vector3(hr * 0.42, hr * 0.15, hr * 0.8), Vector3.ZERO, Vector3(1.2, 0.8, 0.5))
			for i in 4:
				P_(box(Vector3(hr * 0.16, hr * 0.22, 0.02)), "osso", hc + Vector3(-hr * 0.25 + hr * 0.18 * i, -hr * 0.75, hr * 0.85), Vector3(0.2, 0, j(0.2)))
		"elmo":
			P_(lo([hc + Vector3(0, -hr * 1.1, 0), hc + Vector3(0, 0, 0), hc + Vector3(j(0.02), hr * 1.05, 0)], [hr * 1.0, hr * 1.12, hr * 0.5], 6, Vector2.ONE, [], true, 0.3), tc)
			P_(box(Vector3(hr * 1.4, hr * 0.14, 0.04)), "nero", hc + Vector3(0, hr * 0.1, hr * 1.05), Vector3(0, 0, j(0.1)))
			P_(box(Vector3(0.025, hr * 0.8, 0.03)), "nero", hc + Vector3(0.02, -hr * 0.45, hr * 1.08))
			face = hc + Vector3(0, hr * 0.1, hr * 1.02)
		"becco":
			P_(ball(hr, 6, 4), tc, hc, Vector3(j(0.2), 0, j(0.2)))
			P_(lo([hc + Vector3(0, -hr * 0.2, hr * 0.7), hc + Vector3(0, -hr * 0.5, hr * 1.6), hc + Vector3(0.02, -hr * 1.0, hr * 2.6)], [hr * 0.45, hr * 0.28, 0.0], 5), tc)
		"muso":
			P_(ball(hr, 6, 4), pelle, hc, Vector3(j(0.2), 0, j(0.2)), Vector3(0.95, 0.95, 1.05))
			P_(lo([hc + Vector3(0, -hr * 0.3, hr * 0.5), hc + Vector3(0, -hr * 0.4, hr * 1.5)], [hr * 0.6, hr * 0.38], 5, Vector2(1, 0.75)), pelle)
			P_(ball(hr * 0.12, 4, 2), "nero", hc + Vector3(-hr * 0.15, -hr * 0.25, hr * 1.5))
			for i in 3:
				P_(lo([Vector3(0, 0, 0), Vector3(0, -hr * 0.25, 0)], [hr * 0.08, 0.0], 3), "denti", hc + Vector3(-hr * 0.25 + hr * 0.25 * i, -hr * 0.6, hr * 1.1 + hr * 0.1 * i))
			face = hc + Vector3(0, hr * 0.15, hr * 0.75)
		"sacco":
			P_(ball(hr * 1.1, 6, 4), tc, hc, Vector3(j(0.3), 0, j(0.3)), Vector3(1.0, 1.15, 0.95))
			P_(lo([hc + Vector3(0, hr * 0.9, 0), hc + Vector3(j(0.04), hr * 1.4, 0)], [hr * 0.3, hr * 0.05], 4), tc)
			for i in 5:
				P_(box(Vector3(0.01, hr * 0.3, 0.015)), "nero", hc + Vector3(-hr * 0.4 + hr * 0.2 * i, -hr * 0.45, hr * 1.0), Vector3(0, 0, j(0.4)))
	# occhi: storti, uno piu' grande dell'altro
	var big := hr * (0.24 if occ in ["occhi", "occhi_m", "fuoco", "vetro"] else 0.17)
	P_(ball(big, 4, 2), occ, face + Vector3(-hr * 0.38, hr * 0.12 + j(0.01), 0), Vector3.ZERO, Vector3(1, 1.15, 0.5))
	P_(ball(big * 0.72, 4, 2), occ, face + Vector3(hr * 0.34, hr * 0.06 + j(0.01), 0), Vector3.ZERO, Vector3(1.3, 0.8, 0.5))
	if tsel in ["tonda", "muso"]:
		P_(box(Vector3(hr * 0.7, 0.02, 0.02)), "nero", face + Vector3(hr * 0.05, -hr * 0.45, -hr * 0.05), Vector3(0, 0, j(0.3)))
	if bool(p.get("occhiali_neve", false)):      # occhiali da neve: fascia scura con una sola fessura orizzontale
		P_(box(Vector3(hr * 1.9, hr * 0.42, hr * 0.3)), "nero", face + Vector3(0, hr * 0.1, hr * 0.05))
		P_(box(Vector3(hr * 1.6, hr * 0.06, hr * 0.05)), "ghiaccio", face + Vector3(0, hr * 0.1, hr * 0.22))
	if bool(p.get("zanne", false)):
		for s in [-1.0, 1.0]:
			P_(lo([Vector3(0, 0, 0), Vector3(0, hr * (0.35 if s > 0 else 0.25), 0)], [hr * 0.09, 0.0], 3), "denti", face + Vector3(hr * 0.3 * s, -hr * 0.55, -hr * 0.05))
	if p.has("barba"):
		P_(lo([hc + Vector3(0, -hr * 0.45, hr * 0.6), hc + Vector3(j(0.03), -hr * 1.2, hr * 0.7), hc + Vector3(hr * 0.15, -hr * 1.9, hr * 0.5)], [hr * 0.6, hr * 0.45, 0.0], 5, Vector2(1, 0.6)), str(p["barba"]))
	if p.has("capelli"):
		for i in 4:
			P_(ball(hr * 0.55, 4, 2), str(p["capelli"]), hc + Vector3(-hr * 0.6 + hr * 0.4 * i, hr * 0.5 + j(0.02), -hr * 0.35), Vector3(j(0.5), 0, j(0.5)), Vector3(1, 0.8, 1.2))
	if str(p.get("orecchie", "")) == "punta":
		for s in [-1.0, 1.0]:
			P_(lo([Vector3(0, 0, 0), Vector3(hr * 0.7 * s, hr * 0.3, -hr * 0.1)], [hr * 0.25, 0.0], 3, Vector2(1, 0.4)), pelle, hc + Vector3(hr * 0.85 * s, hr * 0.05, 0))
	if p.has("corna"):
		for s in [-1.0, 1.0]:
			var ln := hr * (1.0 if s > 0 else 0.8)
			P_(lo([Vector3(0, 0, 0), Vector3(ln * 0.4 * s, ln * 0.6, -ln * 0.2), Vector3(ln * 0.3 * s, ln * 1.1, -ln * 0.6)], [hr * 0.22, hr * 0.14, 0.0], 4), str(p["corna"]), hc + Vector3(hr * 0.5 * s, hr * 0.65, 0))
	if bool(p.get("corona", false)):
		for i in 5:
			var a := TAU * i / 5.0
			P_(lo([Vector3(0, 0, 0), Vector3(0, hr * 0.4, 0)], [hr * 0.15, 0.0], 3), "oro", hc + Vector3(cos(a) * hr * 0.6, hr * 0.85, sin(a) * hr * 0.6))
	if p.has("cappello"):
		var ck := str(p.get("cappello_col", "cuoio"))
		if p.has("cappello_mod"):
			grp("Antico", "Testa", hc)
		_cappello(str(p["cappello"]), hc, hr, ck)
		if p.has("cappello_mod"):
			grp("Moderno", "Testa", hc)
			hidden.append("Moderno")
			_cappello(str(p["cappello_mod"]), hc, hr, ck)
		grp("Testa", "Corpo", Vector3.ZERO)
	if p.has("testa_mod"):
		grp("Moderno_testa", "Testa", hc)
		hidden.append("Moderno_testa")
		if str(p["testa_mod"]) == "cuffie":
			P_(lo([hc + Vector3(-hr * 1.05, -hr * 0.1, 0), hc + Vector3(-hr * 0.8, hr * 0.8, 0), hc + Vector3(0, hr * 1.15, 0), hc + Vector3(hr * 0.8, hr * 0.8, 0), hc + Vector3(hr * 1.05, -hr * 0.1, 0)],
					[0.016, 0.016, 0.016, 0.016, 0.016], 4), "gomma")
			P_(ball(hr * 0.35, 5, 3), "cartello", hc + Vector3(-hr * 1.05, -hr * 0.1, 0), Vector3.ZERO, Vector3(0.6, 1, 1))
			P_(ball(hr * 0.32, 5, 3), "cartello", hc + Vector3(hr * 1.05, -hr * 0.1, 0), Vector3.ZERO, Vector3(0.6, 1, 1))
		else:
			P_(box(Vector3(hr * 1.6, hr * 0.3, 0.03)), "gomma", face + Vector3(0, hr * 0.1, hr * 0.12), Vector3(0, 0, j(0.1)))
	# braccia
	var avanti := str(p.get("braccia", "")) == "avanti"
	var hands := {}
	for s in [-1.0, 1.0]:
		var nm := "Braccio_" + ("sx" if s < 0 else "dx")
		# le braccia nascono dentro il busto (niente giunture a vista), la sinistra corta e grossa, la destra sottile
		var shp := b2 + Vector3(0.11 * w * s, -0.08 * h, 0)
		var aw := 0.055 if s < 0 else 0.042
		var el: Vector3
		var hd: Vector3
		if avanti:
			el = shp + Vector3(0.04 * w * s, -0.05 * h, 0.2 * h)
			hd = shp + Vector3(0.02 * w * s + j(0.03), -0.04 * h + j(0.05) * h, 0.42 * h)
		else:
			el = shp + Vector3(0.12 * w * s, -0.15 * h, 0.04 * h)
			hd = shp + Vector3(0.15 * w * s + j(0.02), (-0.3 if s < 0 else -0.38) * h, 0.12 * h)
		if bool(p.get("moncherini", false)):      # statua senza braccia: solo l'attaccatura della spalla
			hd = shp + Vector3(0.05 * w * s, -0.1 * h, 0.0)
			el = (shp + hd) * 0.5
		hands[nm] = hd
		grp(nm, "Corpo", shp)
		P_(lo([shp, el, hd], [aw * w, aw * 0.85 * w, aw * 0.75 * w], 4 if s < 0 else 3), col if not bool(p.get("moncherini", false)) else pelle)
		P_(ball(aw * w, 4, 2), pelle, hd)
		if p.has("artigli"):
			for i in 3:
				P_(lo([Vector3(0, 0, 0), Vector3(j(0.02), -0.09 * h, 0.03 * h)], [0.015, 0.0], 3), str(p["artigli"]), hd + Vector3(-0.03 + 0.03 * i, -0.02, 0.02))
	if p.has("ali") or p.has("piume"):
		var piume := p.has("piume")
		var ak := str(p.get("piume" if piume else "ali"))
		var ak2 := ak + "_s" if has_col(ak + "_s") else ak
		for s in [-1.0, 1.0]:
			var nm2 := "Ala_" + ("sx" if s < 0 else "dx")
			var root := b2 + Vector3(0.1 * w * s, -0.05 * h, -0.14 * w)
			grp(nm2, "Corpo", root)
			for i in 3:
				var ln := (0.55 - 0.12 * i + (0.06 if s < 0 else -0.03)) * h
				P_(lo([root, root + Vector3(ln * 0.6 * s, 0.22 * h - 0.06 * h * i, -0.1 * h), root + Vector3(ln * s, (-0.02 - 0.12 * i) * h, -0.12 * h)], [0.08 * h, 0.06 * h, 0.0], 3, Vector2(1, 0.15)),
						ak2 if (i == 1 and not piume) else ak)
	if p.has("mantello"):
		grp("Mantello", "Corpo", b2 + Vector3(0, 0, -0.04))
		var fr3: Array = []
		for i in 5:
			fr3.append(rng.randf() * 0.25 * h)
		P_(sheet(sh + base, base + 0.12 * h, 0.17 * w, 0.32 * w, 1.3, 4, 1, fr3), str(p["mantello"]), Vector3(0, 0, lean - 0.04 * h), Vector3(curvo * 0.3, j(0.2), 0))
	if p.has("coda"):
		grp("Coda", "Corpo", hips + Vector3(0, 0, -0.14 * w))
		var tp := hips + Vector3(0, 0, -0.14 * w)
		P_(lo([tp, tp + Vector3(0.05, -0.2 * h, -0.25 * h), tp + Vector3(-0.05, -0.38 * h, -0.42 * h), tp + Vector3(0.08, -0.4 * h, -0.55 * h)], [0.06 * w, 0.045 * w, 0.03 * w, 0.0], 4), str(p["coda"]))
	# in mano
	var hd_dx: Vector3 = hands["Braccio_dx"]
	var hd_sx: Vector3 = hands["Braccio_sx"]
	var wr := Vector3(0.55, 0.15, -0.25)
	if bool(p.get("armi", false)):
		for a: String in ["spada", "spadone", "pugnale", "bastone", "arco", "martello", "lancia", "pistola", "fucile", "motosega", "laser"]:
			grp("Arma_" + a, "Braccio_dx", hd_dx)
			if a != arma:
				hidden.append("Arma_" + a)
			_oggetto(a, hd_dx, Vector3(1.4, 0, 0) if a in ["pistola", "fucile", "motosega"] else (Vector3(0.1, 0, 0) if a == "arco" else wr), h)
	elif arma != "":
		grp("Antico" if p.has("arma_mod") else "Arma", "Braccio_dx", hd_dx)
		_oggetto(arma, hd_dx, Vector3(0.1, 0, 0) if arma == "arco" else (Vector3(-0.2, 0, -0.15) if arma == "pala" else wr), h)
		if p.has("arma_mod"):
			grp("Moderno", "Braccio_dx", hd_dx)
			hidden.append("Moderno")
			_oggetto(str(p["arma_mod"]), hd_dx, wr, h)
	if p.has("sx"):
		grp("Mano_sx", "Braccio_sx", hd_sx)
		var it := str(p["sx"])
		_oggetto(it, hd_sx, Vector3(0, 0, 0.2) if it != "torcia" else Vector3(0.3, 0, 0.2), h)


func _mosse_umano(lib: AnimationLibrary, p: Dictionary) -> void:
	var h := float(p.get("h", 1.0))
	var T := float(p.get("passo", 0.7))
	var curvo := float(p.get("curvo", 0.0))
	var co := at("Corpo")
	var vola := bool(p.get("fluttua", false))
	var avanti := str(p.get("braccia", "")) == "avanti"
	var br := 0.15 if avanti else 0.5
	var fm: Array = [
		["Corpo:scale", [[0.0, Vector3.ONE], [1.1, Vector3(1.03, 0.97, 1.03)], [2.2, Vector3.ONE]]],
		[gpath("Testa") + ":rotation", [[0.0, Vector3.ZERO], [0.9, Vector3(0.06, 0.12 + j(0.1), -0.08)], [1.0, Vector3(-0.04, -0.18, 0.12)], [1.5, Vector3(0.0, -0.1, 0.08)], [2.2, Vector3.ZERO]]],
		[gpath("Braccio_dx") + ":rotation", [[0.0, Vector3(0.05, 0, 0)], [1.1, Vector3(0.14, 0, 0.05)], [2.2, Vector3(0.05, 0, 0)]]],
		[gpath("Braccio_sx") + ":rotation", [[0.0, Vector3.ZERO], [1.3, Vector3(-0.1, 0, -0.06)], [2.2, Vector3.ZERO]]],
	]
	if vola:
		fm.append(["Corpo:position", [[0.0, co], [1.1, co + Vector3(0, 0.07 * h, 0)], [2.2, co]]])
		fm.append(["Ombra:scale", [[0.0, Vector3.ONE], [1.1, Vector3(0.85, 1, 0.85)], [2.2, Vector3.ONE]]])
	var cm: Array = [
		[gpath("Braccio_sx") + ":rotation", [[0.0, Vector3(br, 0, 0)], [T / 2.0, Vector3(-br, 0, 0)], [T, Vector3(br, 0, 0)]]],
		[gpath("Braccio_dx") + ":rotation", [[0.0, Vector3(-0.1 * br, 0, 0)], [T / 2.0, Vector3(0.3 * br, 0, 0.05)], [T, Vector3(-0.1 * br, 0, 0)]]],
		[gpath("Testa") + ":rotation", [[0.0, Vector3(0, 0, 0.07)], [T / 2.0, Vector3(0, 0, -0.07)], [T, Vector3(0, 0, 0.07)]]],
	]
	if vola:
		cm.append(["Corpo:position", [[0.0, co], [T / 2.0, co + Vector3(0, 0.06 * h, 0)], [T, co]]])
		cm.append(["Corpo:rotation", [[0.0, Vector3(0.25, 0, 0.06)], [T / 2.0, Vector3(0.25, 0, -0.06)], [T, Vector3(0.25, 0, 0.06)]]])
	else:
		if has_g("Stinco_sx"):
			cm.append_array(_cammina_gambe(T, 0.5, 0.45 if avanti else 1.0, curvo, co))      # gli zombi si trascinano rigidi
			fm.append_array(_ferme_gambe(2.2, curvo, co, true))
		else:
			var lg := 0.5
			cm.append(["Gamba_sx:rotation", [[0.0, Vector3(-lg, 0, 0)], [T / 2.0, Vector3(lg, 0, 0)], [T, Vector3(-lg, 0, 0)]]])
			cm.append(["Gamba_dx:rotation", [[0.0, Vector3(lg, 0, 0)], [T / 2.0, Vector3(-lg, 0, 0)], [T, Vector3(lg, 0, 0)]]])
			cm.append(["Corpo:position", [[0.0, co], [T / 4.0, co + Vector3(0, 0.045 * h, 0)], [T / 2.0, co], [T * 0.75, co + Vector3(0, 0.045 * h, 0)], [T, co]]])
		cm.append(["Corpo:rotation", [[0.0, Vector3(0.08 + curvo * 0.1, 0, 0.08)], [T / 2.0, Vector3(0.08 + curvo * 0.1, 0, -0.08)], [T, Vector3(0.08 + curvo * 0.1, 0, 0.08)]]])
	for g: String in ["Mantello", "Ala_sx", "Ala_dx", "Coda"]:
		if not has_g(g):
			continue
		var pa := gpath(g) + ":rotation"
		match g:
			"Mantello":
				fm.append([pa, [[0.0, Vector3.ZERO], [1.1, Vector3(0.06, 0, 0)], [2.2, Vector3.ZERO]]])
				cm.append([pa, [[0.0, Vector3(0.18, 0, 0)], [T / 2.0, Vector3(0.3, 0, 0.05)], [T, Vector3(0.18, 0, 0)]]])
			"Ala_sx", "Ala_dx":
				var s := -1.0 if g == "Ala_sx" else 1.0
				fm.append([pa, [[0.0, Vector3(0, 0, 0.1 * s)], [1.1, Vector3(0, 0.2 * s, -0.15 * s)], [2.2, Vector3(0, 0, 0.1 * s)]]])
				cm.append([pa, [[0.0, Vector3(0, 0, 0.4 * s)], [T / 2.0, Vector3(0, 0.3 * s, -0.4 * s)], [T, Vector3(0, 0, 0.4 * s)]]])
			"Coda":
				fm.append([pa, [[0.0, Vector3(0, 0.3, 0)], [1.1, Vector3(0, -0.3, 0)], [2.2, Vector3(0, 0.3, 0)]]])
				cm.append([pa, [[0.0, Vector3(0, 0.45, 0.1)], [T / 2.0, Vector3(0, -0.45, -0.1)], [T, Vector3(0, 0.45, 0.1)]]])
	anim(lib, "fermo", 2.2, true, fm)
	anim(lib, "cammina", T, true, cm)
	if bool(p.get("armi", false)):
		for a: String in Disegni.ARMI_GIOCATORE:
			anim(lib, "attacco_" + a, _durata(colpo_di(a)), false, _attacco(colpo_di(a), co, h))
	anim(lib, "attacco", _durata(colpo), false, _attacco(colpo, co, h))
	if has_g("Stinco_sx"):      # attaccando i piedi tornano a terra
		for nome: StringName in lib.get_animation_list():
			if str(nome).begins_with("attacco"):
				var a := lib.get_animation(nome)
				for t: Array in _ferme_gambe(a.length, curvo, co, false):
					var ti := a.add_track(Animation.TYPE_VALUE)
					a.track_set_path(ti, NodePath("Verso/" + str(t[0])))
					for key: Array in t[1]:
						a.track_insert_key(ti, float(key[0]), key[1])


static func _durata(c: String) -> float:
	var d := {"fendente": 0.55, "affondo": 0.5, "arco": 0.8, "spara": 0.4, "magia": 0.8, "graffio": 0.5}
	return float(d.get(c, 0.5))


func _attacco(c: String, co: Vector3, h: float) -> Array:
	var tr := _attacco_base(c, co, h)
	if slancio != 1.0:
		for t: Array in tr:
			for k: Array in t[1]:
				if str(t[0]).ends_with(":rotation"):
					k[1] = (k[1] as Vector3) * slancio
				else:
					k[1] = co + ((k[1] as Vector3) - co) * slancio
	return tr


func _attacco_base(c: String, co: Vector3, h: float) -> Array:
	var bd := gpath("Braccio_dx") + ":rotation"
	var bs := gpath("Braccio_sx") + ":rotation"
	var te := gpath("Testa") + ":rotation"
	match c:
		"fendente":
			return [[bd, [[0.0, Vector3.ZERO], [0.15, Vector3(-2.2, 0.3, 0.4)], [0.26, Vector3(0.6, -0.2, -0.3)], [0.55, Vector3.ZERO]]],
				["Corpo:rotation", [[0.0, Vector3.ZERO], [0.15, Vector3(-0.05, 0.35, 0)], [0.26, Vector3(0.18, -0.4, 0)], [0.55, Vector3.ZERO]]],
				[te, [[0.0, Vector3.ZERO], [0.15, Vector3(-0.1, 0.2, 0)], [0.26, Vector3(0.15, -0.2, 0.1)], [0.55, Vector3.ZERO]]]]
		"affondo":
			return [[bd, [[0.0, Vector3.ZERO], [0.18, Vector3(0.4, 0, 0)], [0.28, Vector3(-1.4, 0, 0)], [0.5, Vector3.ZERO]]],
				["Corpo:position", [[0.0, co], [0.18, co + Vector3(0, 0, -0.06 * h)], [0.28, co + Vector3(0, -0.03 * h, 0.16 * h)], [0.5, co]]]]
		"arco":
			return [[bs, [[0.0, Vector3.ZERO], [0.2, Vector3(-1.5, 0, 0.1)], [0.6, Vector3(-1.5, 0, 0.1)], [0.8, Vector3.ZERO]]],
				[bd, [[0.0, Vector3.ZERO], [0.2, Vector3(-1.4, 0, -0.3)], [0.5, Vector3(-1.2, 0.4, -0.5)], [0.55, Vector3(-1.4, 0, -0.2)], [0.8, Vector3.ZERO]]],
				["Corpo:rotation", [[0.0, Vector3.ZERO], [0.2, Vector3(0, 0.3, 0)], [0.6, Vector3(0, 0.3, 0)], [0.8, Vector3.ZERO]]]]
		"spara":
			return [[bd, [[0.0, Vector3.ZERO], [0.1, Vector3(-1.5, 0, 0)], [0.16, Vector3(-1.9, 0, 0)], [0.3, Vector3(-1.5, 0, 0)], [0.4, Vector3.ZERO]]],
				["Corpo:position", [[0.0, co], [0.16, co + Vector3(0, 0, -0.05 * h)], [0.4, co]]]]
		"magia":
			return [[bd, [[0.0, Vector3.ZERO], [0.3, Vector3(-2.7, 0, 0.2)], [0.45, Vector3(-1.3, 0, 0)], [0.8, Vector3.ZERO]]],
				[bs, [[0.0, Vector3.ZERO], [0.3, Vector3(-2.5, 0, -0.3)], [0.45, Vector3(-1.2, 0, 0)], [0.8, Vector3.ZERO]]],
				[te, [[0.0, Vector3.ZERO], [0.3, Vector3(-0.3, 0, 0.1)], [0.45, Vector3(0.15, 0, 0)], [0.8, Vector3.ZERO]]]]
	return [[bd, [[0.0, Vector3.ZERO], [0.12, Vector3(-1.9, 0, 0.3)], [0.22, Vector3(0.3, 0, -0.2)], [0.5, Vector3.ZERO]]],
		[bs, [[0.0, Vector3.ZERO], [0.22, Vector3(-1.9, 0, -0.3)], [0.32, Vector3(0.3, 0, 0.2)], [0.5, Vector3.ZERO]]],
		["Corpo:rotation", [[0.0, Vector3.ZERO], [0.12, Vector3(0.3, 0.2, 0)], [0.32, Vector3(0.3, -0.2, 0)], [0.5, Vector3.ZERO]]],
		[te, [[0.0, Vector3.ZERO], [0.15, Vector3(0.3, 0, 0)], [0.5, Vector3.ZERO]]]]


# ------------------------------------------------------------------ quadrupede (verso +Z)
func _quadrupede(p: Dictionary) -> void:
	var L := float(p.get("lung", 0.8))
	var H := float(p.get("alto", 0.45))
	var R := float(p.get("r", 0.18))
	var col := str(p.get("col", "pelle"))
	var col2 := str(p.get("col2", col))
	var mu := float(p.get("muso", 0.15))
	if bool(p.get("canide", false)):
		if bool(p.get("scolpito", false)):
			_husky(p)
		elif bool(p.get("disegno", false)):
			_canide_disegno(p)
		elif bool(p.get("lenzuolo", false)):
			_canide_lenzuolo(p)
		elif bool(p.get("folle", false)):
			_canide_folle(p)
		elif bool(p.get("inquieto", false)):
			_canide_inq(p)
		else:
			_canide(p)
		return
	var collo := float(p.get("collo", 0.0))
	grp("Corpo", "", Vector3(0, H, 0))
	P_(lo([Vector3(0, H, -L * 0.5), Vector3(j(0.02), H + R * 0.2, -L * 0.15), Vector3(0, H + R * 0.15, L * 0.2), Vector3(0, H + R * 0.05, L * 0.5)], [R * 0.6, R, R * 0.95, R * 0.65], 5,
			Vector2(0.85, 1), [], true, rng.randf() * 0.5), col)
	var legs := [Vector3(-R * 0.55, 0, L * 0.35), Vector3(R * 0.55, 0, L * 0.32), Vector3(-R * 0.55, 0, -L * 0.35), Vector3(R * 0.55, 0, -L * 0.33)]
	for i in 4:
		var lp: Vector3 = legs[i]
		var top := Vector3(lp.x, H - R * 0.3, lp.z)
		var ft := Vector3(lp.x * 1.1 + j(0.02), 0.02, lp.z + j(0.03))
		if bool(p.get("zampe_snodate", false)):
			_zampa_snodata(i, top, ft, R, i < 2, col2 if i % 2 == 0 else col)
			continue
		grp("Zampa_%d" % i, "Corpo", top)
		var back := 1.0 if i >= 2 else -0.3
		P_(lo([top, (top + ft) * 0.5 + Vector3(0, 0, -0.06 * back * H), ft], [R * 0.3, R * 0.22, R * 0.16], 3), col2 if i % 2 == 0 else col)
	grp("Coda", "Corpo", Vector3(0, H + R * 0.2, -L * 0.5))
	var tp := Vector3(0, H + R * 0.2, -L * 0.5)
	match str(p.get("coda", "")):
		"topo":
			P_(lo([tp, tp + Vector3(0.04, -0.05, -L * 0.4), tp + Vector3(-0.05, -0.1, -L * 0.8), tp + Vector3(0.06, -0.08, -L * 1.1)], [R * 0.15, R * 0.1, R * 0.07, 0.0], 3), "carne")
		"folta":
			P_(lo([tp, tp + Vector3(0.03, -0.03, -L * 0.3), tp + Vector3(-0.02, -0.08, -L * 0.6)], [R * 0.3, R * 0.55, R * 0.2], 5), col)
			P_(ball(R * 0.25, 4, 2), str(p.get("punta_coda", col)), tp + Vector3(-0.02, -0.08, -L * 0.62))
		"batuffolo":
			P_(ball(R * 0.45, 5, 3), "bianco", tp + Vector3(0, 0.02, -0.02))
		"corta":
			P_(lo([tp, tp + Vector3(0, 0.02, -R * 0.6)], [R * 0.25, 0.0], 4, Vector2(1, 0.5)), col)
	grp("Testa", "Corpo", Vector3(0, H + R * 0.3, L * 0.5))
	var hc := Vector3(j(0.02), H + R * 0.45 + collo, L * 0.5 + R * 0.4)
	if collo > 0.0:
		P_(lo([Vector3(0, H + R * 0.2, L * 0.42), hc + Vector3(0, -R * 0.2, -R * 0.1)], [R * 0.55, R * 0.4], 5), col)
	P_(ball(R * 0.72, 5, 3), col, hc, Vector3(j(0.2), 0, j(0.2)), Vector3(0.9, 0.9, 1.1))
	P_(lo([hc + Vector3(0, -R * 0.1, R * 0.3), hc + Vector3(0, -R * 0.25, R * 0.3 + mu)], [R * 0.45, R * 0.2], 5, Vector2(1, 0.8)), col)
	P_(ball(R * 0.12, 4, 2), "nero", hc + Vector3(0, -R * 0.2, R * 0.32 + mu))
	var oc := str(p.get("occhi", "nero"))
	P_(ball(R * 0.13, 4, 2), oc, hc + Vector3(-R * 0.38, R * 0.18, R * 0.48))
	P_(ball(R * 0.1, 4, 2), oc, hc + Vector3(R * 0.36, R * 0.14, R * 0.5))
	if bool(p.get("denti", false)):
		for i in 2:
			P_(lo([Vector3(0, 0, 0), Vector3(0, -R * 0.25, 0)], [R * 0.07, 0.0], 3), "denti", hc + Vector3(-R * 0.06 + R * 0.12 * i, -R * 0.38, R * 0.3 + mu))
	match str(p.get("orecchie", "")):
		"punta":
			for s in [-1.0, 1.0]:
				P_(lo([Vector3(0, 0, 0), Vector3(R * 0.1 * s, R * 0.55, -R * 0.05)], [R * 0.22, 0.0], 3, Vector2(1, 0.5)), col, hc + Vector3(R * 0.4 * s, R * 0.45, -R * 0.1))
		"lunghe":
			for s in [-1.0, 1.0]:
				P_(lo([Vector3(0, 0, 0), Vector3(R * 0.15 * s, R * 1.1, -R * 0.3), Vector3(R * 0.3 * s, R * 1.7 * (1.0 if s > 0 else 0.8), -R * 0.6)], [R * 0.18, R * 0.2, 0.0], 3, Vector2(1, 0.45)), col,
						hc + Vector3(R * 0.25 * s, R * 0.5, -R * 0.1))
		"tonde":
			for s in [-1.0, 1.0]:
				P_(ball(R * 0.3, 4, 2), "carne", hc + Vector3(R * 0.45 * s, R * 0.55, -R * 0.15), Vector3.ZERO, Vector3(1, 1, 0.35))
	if bool(p.get("palchi", false)):
		for s in [-1.0, 1.0]:
			var a0 := hc + Vector3(R * 0.3 * s, R * 0.6, -R * 0.1)
			P_(lo([a0, a0 + Vector3(R * 0.6 * s, R * 1.2, -R * 0.4), a0 + Vector3(R * 1.0 * s, R * 2.2, -R * 0.2)], [R * 0.08, R * 0.06, 0.0], 3), "osso")
			P_(lo([a0 + Vector3(R * 0.6 * s, R * 1.2, -R * 0.4), a0 + Vector3(R * 0.5 * s, R * 1.9, R * 0.3)], [R * 0.05, 0.0], 3), "osso")
			P_(lo([a0 + Vector3(R * 0.3 * s, R * 0.6, -R * 0.2), a0 + Vector3(R * 1.0 * s, R * 1.0, R * 0.1)], [R * 0.05, 0.0], 3), "osso")


## CANIDE DISEGNATO (opzione "disegno"): un disegno a mano, poche linee d'inchiostro e niente riempimento: la linea della
## schiena e della coda, quella della pancia, tre cerchi storti per il corpo, due linee per il collo, un anello per la testa
## con due linee che si chiudono nel muso, una fila di denti a zig-zag, orecchie a V, qualche tratto di tratteggio sul fianco.
## Occhi due puntini freddi, uno piu' grosso dell'altro. Le zampe sono quattro linee. Stessi nodi di _canide: le mosse non cambiano.
func _tratto(pts: Array, w: float, sides := 4, chiave := "gesso") -> void:
	var rr: Array = []
	var n := pts.size()
	for i in n:
		var f := float(i) / float(maxi(n - 1, 1))
		rr.append(w * (0.45 + 0.55 * sin(PI * clampf(f, 0.0, 1.0))) * (1.0 + j(0.12)))
	var jp: Array = []
	for q in pts:
		jp.append((q as Vector3) + Vector3(j(w * 0.35), j(w * 0.35), j(w * 0.35)))
	P_(lo(jp, rr, sides, Vector2.ONE, [], true), chiave)


## un cerchio fatto a mano: non si chiude, esce dal punto di partenza e si sovrappone un po'
func _cerchio(c: Vector3, rx: float, ry: float, giro := 6.0, a0 := 0.0) -> Array:
	var out: Array = []
	var n := 14
	for i in n + 1:
		var a := a0 + float(i) / float(n) * giro
		var k := 1.0 + 0.1 * sin(a * 2.0 + a0) + j(0.04)
		out.append(c + Vector3(sin(a) * rx * k, cos(a) * ry * k, 0.0))
	return out


func _canide_disegno(p: Dictionary) -> void:
	var L := float(p.get("lung", 0.8))
	var H := float(p.get("alto", 0.5))
	var R := float(p.get("r", 0.13))
	var mu := float(p.get("muso", 0.2))
	var oc := str(p.get("occhi", "occhi_freddi"))
	var w := R * 0.2
	grp("Corpo", "", Vector3(0, H, 0))
	var hz := L * 0.5 + R * 1.9
	var hy := H + R * 1.75
	var nose := Vector3(0, H + R * 1.05, hz + R * 0.9 + mu * 1.5)
	# il riempimento: carta sporca opaca sotto le linee, cosi' il disegno non si vede attraverso
	var ys: Array = [H + R * 0.1, H + R * 0.1, H + R * 0.15, H + R * 0.2, H + R * 0.5]
	var zs: Array = [-L * 0.5, -L * 0.3, 0.0, L * 0.26, L * 0.44]
	var fp: Array = []
	for i in 5:
		fp.append(Vector3(0, float(ys[i]), float(zs[i])))
	P_(lo(fp, [R * 0.3, R * 0.68, R * 0.72, R * 0.78, R * 0.6], 8, Vector2(1.0, 1.2)), "gesso")
	P_(lo([Vector3(0, H + R * 0.6, L * 0.42), Vector3(0, H + R * 1.35, L * 0.5), Vector3(0, H + R * 1.85, hz - R * 0.2)], [R * 0.8, R * 0.6, R * 0.5], 8, Vector2(0.6, 1.4)), "gesso")
	# schiena e coda: una linea sola, dalla punta della coda alla nuca
	_tratto([Vector3(0, H - R * 1.2, -L * 0.82), Vector3(0, H - R * 1.5, -L * 0.74), Vector3(0, H - R * 0.9, -L * 0.64), Vector3(0, H + R * 0.2, -L * 0.52),
			Vector3(0, H + R * 1.0, -L * 0.32), Vector3(0, H + R * 1.15, -L * 0.05), Vector3(0, H + R * 1.4, L * 0.22), Vector3(0, H + R * 1.7, L * 0.42),
			Vector3(0, H + R * 2.3, L * 0.5), Vector3(0, hy + R * 0.7, hz - R * 0.2)], w * 1.2)
	# pancia e gola
	_tratto([Vector3(0, H - R * 0.8, -L * 0.36), Vector3(0, H - R * 1.0, -L * 0.06), Vector3(0, H - R * 1.1, L * 0.22), Vector3(0, H - R * 0.5, L * 0.42),
			Vector3(0, H + R * 0.4, L * 0.5), Vector3(0, hy - R * 0.5, hz - R * 0.2)], w)
	# tre cerchi storti per il corpo
	_tratto(_cerchio(Vector3(0, H + R * 0.1, -L * 0.3), R * 0.85, R * 1.0, 6.0, 0.4), w * 0.8)
	_tratto(_cerchio(Vector3(0, H + R * 0.15, L * 0.0), R * 0.95, R * 1.1, 6.4, 2.2), w * 0.8)
	_tratto(_cerchio(Vector3(0, H + R * 0.2, L * 0.26), R * 1.0, R * 1.25, 5.8, 4.0), w * 0.8)
	# tratteggio sui fianchi
	for s in [-1.0, 1.0]:
		for k in 4:
			var z0 := -L * 0.28 + L * 0.1 * k
			_tratto([Vector3(R * 0.97 * s, H + R * 0.9, z0), Vector3(R * 1.0 * s, H + R * 0.2, z0 + L * 0.08), Vector3(R * 0.97 * s, H - R * 0.5, z0 + L * 0.15)], w * 0.55, 3)
	# zampe: quattro linee
	var legs := [Vector3(-R * 0.5, 0, L * 0.32), Vector3(R * 0.5, 0, L * 0.34), Vector3(-R * 0.5, 0, -L * 0.34), Vector3(R * 0.5, 0, -L * 0.33)]
	for i in 4:
		var lp: Vector3 = legs[i]
		var top := Vector3(lp.x, H - R * 0.3, lp.z)
		var ft := Vector3(lp.x * 1.1 + j(0.02), 0.02, lp.z + j(0.03))
		_zampa_snodata(i, top, ft, R * 0.62, i < 2, "gesso")
	grp("Coda", "Corpo", Vector3(0, H + R * 0.2, -L * 0.5))
	grp("Testa", "Corpo", Vector3(0, H + R * 0.3, L * 0.5))
	P_(ball(R * 0.5, 6, 4), "gesso", Vector3(0, hy, hz), Vector3.ZERO, Vector3(1.0, 1.15, 1.1))
	P_(lo([Vector3(0, hy - R * 0.15, hz + R * 0.3), Vector3(0, hy - R * 0.3, hz + R * 0.8 + mu * 0.5), nose], [R * 0.4, R * 0.17, R * 0.03], 6), "gesso")
	for s in [-1.0, 1.0]:
		P_(lo([Vector3(R * 0.3 * s, hy + R * 0.5, hz - R * 0.05), Vector3(R * 0.5 * s, hy + R * 1.45, hz - R * 0.25)], [R * 0.22, 0.0], 3, Vector2(0.3, 1.0)), "gesso")
	# testa: un anello, due linee che si chiudono nel muso, i denti a zig-zag
	_tratto(_cerchio(Vector3(0, hy, hz), R * 0.6, R * 0.72, 6.4, 1.0), w * 0.9)
	_tratto([Vector3(-R * 0.4, hy + R * 0.35, hz + R * 0.1), Vector3(-R * 0.25, hy - R * 0.1, hz + R * 0.8 + mu * 0.5), nose], w * 0.8)
	_tratto([Vector3(R * 0.4, hy - R * 0.2, hz + R * 0.1), Vector3(R * 0.25, hy - R * 0.5, hz + R * 0.8 + mu * 0.5), nose], w * 0.8)
	var dente: Array = []
	for k in 9:
		var f := float(k) / 8.0
		var q := Vector3(0, lerpf(hy - R * 0.55, nose.y - R * 0.05, f) - (R * 0.28 if k % 2 == 1 else 0.0), lerpf(hz + R * 0.2, nose.z - R * 0.1, f))
		dente.append(q)
	_tratto(dente, w * 0.55, 3)
	# orecchie a V, una piegata
	_tratto([Vector3(-R * 0.55, hy + R * 0.5, hz - R * 0.05), Vector3(-R * 0.6, hy + R * 1.7, hz - R * 0.3), Vector3(-R * 0.1, hy + R * 0.7, hz - R * 0.05)], w * 0.8)
	_tratto([Vector3(R * 0.5, hy + R * 0.5, hz - R * 0.05), Vector3(R * 1.0, hy + R * 1.2, hz - R * 0.1), Vector3(R * 1.0, hy + R * 0.7, hz + R * 0.1), Vector3(R * 0.15, hy + R * 0.7, hz - R * 0.05)], w * 0.8)
	# occhi: due puntini freddi, uno piu' grosso
	P_(ball(R * 0.2, 4, 2), oc, Vector3(-R * 0.28, hy + R * 0.1, hz + R * 0.05))
	P_(ball(R * 0.11, 4, 2), oc, Vector3(R * 0.3, hy + R * 0.18, hz + R * 0.02))


## CANIDE LENZUOLO (opzione "lenzuolo"): un foglio di stoffa piatto e piegato. La schiena e' il foglio steso a cupola, i
## quattro angoli scendono a punta e fanno l'inizio delle zampe; un lembo si piega in avanti, si assottiglia in una lastra
## verticale (profilo da cartoncino disegnato) e fa collo e testa; il lembo opposto pende e fa la coda. E' una sola
## superficie, con grinze e orlo strappato. Il resto delle zampe sono strisce dello stesso tessuto, cosi' le mosse non cambiano.
## chiavi: [z, y, a, b, arco] dell'anello (a larghezza, b altezza, arco = angolo coperto dal colmo); lobi: z delle zampe.
func _lenzuolo(chiavi: Array, giri: int, colonne: int, lobi: Array, mezza: float, calo: float) -> ArrayMesh:
	var n := chiavi.size()
	var anelli: Array = []
	for g in giri:
		var f := float(g) / float(giri - 1) * float(n - 1)
		var i := mini(int(f), n - 2)
		var u := f - float(i)
		u = u * u * (3.0 - 2.0 * u)
		var r: Array = []
		for k in 5:
			r.append(lerpf(float((chiavi[i] as Array)[k]), float((chiavi[i + 1] as Array)[k]), u))
		anelli.append(r)
	var grid: Array = []
	var ok: Array = []
	var estesa := 1.5                       # il foglio va da -estesa a +estesa: oltre +-1 ci sono i lembi delle zampe
	for g in giri:
		var r: Array = anelli[g]
		var arco := float(r[4]) + 0.05 * sin(g * 1.7)
		var riga: Array = []
		var va: Array = []
		for c in colonne + 1:
			var w := lerpf(-estesa, estesa, float(c) / float(colonne))
			var lato := signf(w)
			var aw := absf(w)
			var t := clampf(w, -1.0, 1.0) * arco
			var grinza := 1.0 + 0.09 * sin(t * 5.0 + g * 0.9) + 0.05 * sin(t * 11.0 - g * 1.7)
			var cx := sin(t) * float(r[2]) * grinza
			var cy := float(r[1]) + cos(t) * float(r[3]) * grinza
			var cz := float(r[0]) + 0.012 * sin(c * 2.3 + g)
			var valido := true
			if aw > 1.0:
				var e := (aw - 1.0) / (estesa - 1.0)
				# profilo del lembo: una punta centrata sulla zampa, piu' stretta verso il basso
				var prof := 0.0
				for zl: float in lobi:
					prof = maxf(prof, 1.0 - pow(absf(cz - zl) / mezza, 2.0))
				valido = e <= prof and arco < PI - 0.05
				cx += lato * e * float(r[2]) * 0.12 + 0.02 * sin(g * 2.9 + c)
				cy -= e * calo
				cz += (0.0 - cz + float(lobi[0])) * 0.0
			elif arco >= PI - 0.05 and aw >= 0.999:
				pass
			riga.append(Vector3(cx, cy, cz))
			va.append(valido)
		grid.append(riga)
		ok.append(va)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for g in giri - 1:
		for c in colonne:
			if not (ok[g][c] and ok[g][c + 1] and ok[g + 1][c + 1] and ok[g + 1][c]):
				continue
			var p0: Vector3 = grid[g][c]
			var p1: Vector3 = grid[g][c + 1]
			var p2: Vector3 = grid[g + 1][c + 1]
			var p3: Vector3 = grid[g + 1][c]
			for v in [p0, p1, p2, p0, p2, p3]:
				st.add_vertex(v)
	return st.commit()


func _canide_lenzuolo(p: Dictionary) -> void:
	var L := float(p.get("lung", 0.8))
	var H := float(p.get("alto", 0.5))
	var R := float(p.get("r", 0.13))
	var col := str(p.get("col", "lenzuolo"))
	var mu := float(p.get("muso", 0.2))
	var oc := str(p.get("occhi", "occhi_freddi"))
	grp("Corpo", "", Vector3(0, H, 0))
	var hz := L * 0.5 + R * 1.9          # centro della testa
	var chiavi: Array = [
		[-L * 0.82, H - R * 1.8, R * 0.03, R * 0.05, PI],      # punta della coda
		[-L * 0.68, H - R * 0.9, R * 0.09, R * 0.38, PI],
		[-L * 0.54, H + R * 0.2, R * 0.14, R * 0.55, PI],      # la coda e' una lastra sottile
		[-L * 0.42, H + R * 0.2, R * 0.8, R * 0.95, 2.0],      # il foglio si allarga sulla groppa
		[-L * 0.14, H + R * 0.3, R * 1.05, R * 1.0, 1.95],
		[L * 0.12, H + R * 0.25, R * 1.1, R * 1.15, 1.95],
		[L * 0.32, H + R * 0.35, R * 1.0, R * 1.2, 2.1],
		[L * 0.46, H + R * 0.8, R * 0.42, R * 1.05, PI],       # si piega in avanti e si schiaccia in lastra
		[L * 0.52, H + R * 1.4, R * 0.15, R * 1.0, PI],        # collo
		[hz - R * 0.4, H + R * 1.8, R * 0.13, R * 0.85, PI],   # testa
		[hz + R * 0.7, H + R * 1.5, R * 0.12, R * 0.5, PI],
		[hz + R * 0.7 + mu, H + R * 1.15, R * 0.1, R * 0.28, PI],
		[hz + R * 0.7 + mu * 1.4, H + R * 0.95, R * 0.03, R * 0.05, PI],
	]
	P_(_lenzuolo(chiavi, 60, 36, [-L * 0.34, L * 0.33], R * 1.0, H * 0.5), col)
	# resto delle zampe: strisce dello stesso tessuto
	var legs := [Vector3(-R * 0.5, 0, L * 0.32), Vector3(R * 0.5, 0, L * 0.34), Vector3(-R * 0.5, 0, -L * 0.34), Vector3(R * 0.5, 0, -L * 0.33)]
	for i in 4:
		var lp: Vector3 = legs[i]
		var top := Vector3(lp.x, H - R * 0.3, lp.z)
		var ft := Vector3(lp.x * 1.1 + j(0.02), 0.02, lp.z + j(0.03))
		_zampa_snodata(i, top, ft, R * 0.55, i < 2, col)
	grp("Coda", "Corpo", Vector3(0, H + R * 0.2, -L * 0.5))
	grp("Testa", "Corpo", Vector3(0, H + R * 0.3, L * 0.5))
	# occhi: orbite nere sui due lati della lastra, con un puntino freddo
	var ey := H + R * 1.85
	for s in [-1.0, 1.0]:
		var gr: float = 0.25 if s < 0.0 else 0.17
		P_(ball(R * gr, 5, 3), "nero", Vector3(R * 0.12 * s, ey, hz + R * 0.1), Vector3.ZERO, Vector3(0.3, 1.1, 0.8))
		P_(ball(R * 0.06, 4, 2), oc, Vector3(R * 0.2 * s, ey, hz + R * 0.16))
		# la bocca: un taglio storto lungo il muso
		P_(ball(R * 0.3, 4, 2), "nero", Vector3(R * 0.12 * s, H + R * 1.2, hz + R * 0.9 + mu * 0.5), Vector3(0, 0, 0.35 * s), Vector3(0.1, 0.09, 1.1))
	P_(ball(R * 0.09, 4, 2), "nero", Vector3(0, H + R * 0.95, hz + R * 0.7 + mu * 1.4))
	# orecchie: due punte piatte di stoffa, una ripiegata
	P_(lo([Vector3(0, 0, 0), Vector3(0, R * 0.8, -R * 0.1), Vector3(0, R * 1.5, R * 0.05)], [R * 0.32, R * 0.2, 0.0], 3, Vector2(0.2, 1)), col, Vector3(R * 0.02, H + R * 2.55, hz - R * 0.5))
	P_(lo([Vector3(0, 0, 0), Vector3(R * 0.1, R * 0.5, -R * 0.2), Vector3(R * 0.25, R * 0.6, -R * 0.7)], [R * 0.3, R * 0.2, 0.0], 3, Vector2(0.2, 1)), col, Vector3(R * 0.02, H + R * 2.5, hz - R * 0.1))


## CANIDE FOLLE (opzione "folle" della ricetta; togliendola si torna a _canide_inq): collo da serpente con la testa che
## pende giu', bocca enorme con la lingua fino a terra, tanti occhi, orecchie a nastro, una faccia sul fianco, due zampe
## in piu' che spuntano dalla schiena, coda che finisce in una mano. Stessi nodi di _canide, quindi le mosse non cambiano.
func _canide_folle(p: Dictionary) -> void:
	var L := float(p.get("lung", 0.8))
	var H := float(p.get("alto", 0.5))
	var R := float(p.get("r", 0.13))
	var col := str(p.get("col", "pelle"))
	var col2 := str(p.get("col2", col))
	var dorso := str(p.get("dorso", col))
	var mu := float(p.get("muso", 0.2))
	var oc := str(p.get("occhi", "occhi_freddi"))
	grp("Corpo", "", Vector3(0, H, 0))
	var yp: Array = [H - R * 0.15, H, H + R * 0.25, H + R * 0.6, H + R * 0.3]
	var zp: Array = [-L * 0.5, -L * 0.33, -L * 0.04, L * 0.2, L * 0.42]
	var rr: Array = [R * 0.8, R * 1.05, R * 0.95, R * 1.2, R * 0.95]
	var pts: Array = []
	for i in 5:
		pts.append(Vector3(j(0.012), float(yp[i]), float(zp[i])))
	P_(lo(pts, rr, 7, Vector2(0.95, 1.05), [], true, rng.randf() * 0.4), col)
	var pd: Array = []
	for i in 5:
		pd.append(Vector3(0, float(yp[i]) + R * 0.28, float(zp[i])))
	P_(lo(pd, [R * 0.76, R * 0.96, R * 0.84, R * 1.04, R * 0.84], 7, Vector2(1.0, 1.05)), dorso)
	P_(ball(R * 1.0, 6, 4), col, Vector3(0, H - R * 0.75, -L * 0.02), Vector3.ZERO, Vector3(0.95, 0.8, 1.6))     # pancia gonfia
	for k in 9:      # vertebre grosse
		var f := float(k) / 8.0
		var z := lerpf(-L * 0.42, L * 0.38, f)
		var y := lerpf(H, H + R * 0.85, sin(f * PI * 0.55 + 0.1)) + R * 0.5
		P_(lo([Vector3(0, y, z), Vector3(0, y + R * 0.55, z - R * 0.2)], [R * 0.14, 0.0], 3), "osso")
	# la faccia sul fianco
	var fy := H + R * 0.2
	P_(ball(R * 0.5, 5, 3), "pallido", Vector3(-R * 0.82, fy, L * 0.02), Vector3.ZERO, Vector3(0.45, 1.0, 1.0))
	P_(ball(R * 0.1, 4, 2), oc, Vector3(-R * 1.04, fy + R * 0.16, L * 0.02 - R * 0.17))
	P_(ball(R * 0.1, 4, 2), oc, Vector3(-R * 1.04, fy + R * 0.16, L * 0.02 + R * 0.17))
	P_(ball(R * 0.12, 4, 2), "nero", Vector3(-R * 1.05, fy - R * 0.22, L * 0.02), Vector3.ZERO, Vector3(0.3, 0.45, 1.5))
	# due zampe in piu' che spuntano dalla schiena, ripiegate ad uncino
	for s in [-1.0, 1.0]:
		P_(lo([Vector3(0.4 * R * s, H + R * 1.0, -L * 0.12), Vector3(1.2 * R * s, H + R * 2.1, -L * 0.14), Vector3(1.0 * R * s, H + R * 3.0, -L * 0.22), Vector3(0.45 * R * s, H + R * 3.3, -L * 0.34)],
				[R * 0.24, R * 0.17, R * 0.13, 0.0], 4), col2)
	# zampe
	var legs := [Vector3(-R * 0.5, 0, L * 0.32), Vector3(R * 0.5, 0, L * 0.34), Vector3(-R * 0.5, 0, -L * 0.34), Vector3(R * 0.5, 0, -L * 0.33)]
	for i in 4:
		var lp: Vector3 = legs[i]
		var top := Vector3(lp.x, H - R * 0.3, lp.z)
		var ft := Vector3(lp.x * 1.1 + j(0.02), 0.02, lp.z + j(0.03))
		_zampa_snodata(i, top, ft, R * 1.1, i < 2, col2)
	# coda che finisce in una mano
	var tp := Vector3(0, H - R * 0.1, -L * 0.5)
	grp("Coda", "Corpo", tp)
	var e := tp + Vector3(0, R * 0.5, -L * 0.8)
	P_(lo([tp, tp + Vector3(0, -R * 0.3, -L * 0.25), tp + Vector3(0, -R * 0.4, -L * 0.55), e], [R * 0.32, R * 0.22, R * 0.17, R * 0.14], 5), col2)
	for k in 5:
		var a := (float(k) - 2.0) * 0.5
		P_(lo([e, e + Vector3(sin(a) * R * 0.5, R * 0.45, -R * 0.25 - absf(a) * R * 0.1), e + Vector3(sin(a) * R * 1.1, R * 0.8 + cos(a) * R * 0.5, -R * 0.4)],
				[R * 0.1, R * 0.08, 0.0], 3), "carne")
	# collo da serpente, testa che pende giu' davanti
	grp("Testa", "Corpo", Vector3(0, H + R * 0.3, L * 0.5))
	var hc := Vector3(j(0.01), H + R * 1.2, L * 0.5 + R * 4.2)
	P_(lo([Vector3(0, H + R * 0.6, L * 0.34), Vector3(0, H + R * 2.2, L * 0.46), Vector3(0, H + R * 3.3, L * 0.5 + R * 1.5), Vector3(0, H + R * 2.9, L * 0.5 + R * 3.0), hc + Vector3(0, R * 0.3, -R * 0.6)],
			[R * 0.8, R * 0.55, R * 0.46, R * 0.44, R * 0.44], 6), col)
	P_(ball(R * 0.85, 6, 4), col, hc, Vector3(0.5, j(0.1), 0.1), Vector3(1.1, 0.9, 1.2))
	# muso e mascella spalancata, con file di denti
	var m0 := hc + Vector3(0, -R * 0.05, R * 0.6)
	var m1 := m0 + Vector3(0, -mu * 0.5, mu * 1.0)
	var m2 := m0 + Vector3(0, -mu * 1.0, mu * 1.7)
	P_(lo([m0, m1, m2], [R * 0.5, R * 0.36, R * 0.16], 5, Vector2(0.95, 0.7)), col)
	var j0 := hc + Vector3(0, -R * 0.45, R * 0.3)
	var j1 := j0 + Vector3(0, -R * 1.3, mu * 0.7)
	var j2 := j0 + Vector3(0, -R * 2.4, mu * 1.2)
	P_(lo([j0, j1, j2], [R * 0.4, R * 0.3, R * 0.12], 4, Vector2(0.95, 0.6)), col2)
	for k in 8:
		var f := float(k) / 7.0
		var up := m0.lerp(m2, f * 0.9) + Vector3(R * 0.26 * ((k % 2) * 2 - 1), -R * 0.2, 0)
		var lw := j0.lerp(j2, f * 0.9) + Vector3(R * 0.22 * (((k + 1) % 2) * 2 - 1), R * 0.1, 0)
		P_(lo([Vector3.ZERO, Vector3(0, -R * (0.4 + 0.15 * ((k * 5) % 3)), 0)], [R * 0.06, 0.0], 3), "denti", up)
		P_(lo([Vector3.ZERO, Vector3(0, R * (0.36 + 0.13 * ((k * 7) % 3)), 0)], [R * 0.06, 0.0], 3), "denti", lw)
	P_(lo([j0 + Vector3(0, -R * 0.2, R * 0.3), j1 + Vector3(0, -R * 0.8, R * 0.1), j1 + Vector3(R * 0.1, -R * 2.2, R * 0.3), Vector3(R * 0.08, 0.06, j1.z + R * 0.3)],
			[R * 0.2, R * 0.2, R * 0.16, R * 0.07], 4, Vector2(1, 0.35)), "carne")      # lingua fino a terra
	# tanti occhi
	P_(ball(R * 0.24, 4, 2), oc, hc + Vector3(-R * 0.5, R * 0.45, R * 0.7))
	P_(ball(R * 0.15, 4, 2), oc, hc + Vector3(R * 0.5, R * 0.55, R * 0.62))
	P_(ball(R * 0.1, 4, 2), oc, hc + Vector3(0, R * 0.82, R * 0.52))
	P_(ball(R * 0.09, 4, 2), oc, hc + Vector3(-R * 0.18, R * 0.75, R * 0.2))
	P_(ball(R * 0.09, 4, 2), oc, hc + Vector3(R * 0.2, R * 0.8, R * 0.25))
	# orecchie a nastro che pendono lungo le guance
	for s in [-1.0, 1.0]:
		P_(lo([Vector3.ZERO, Vector3(R * 0.5 * s, -R * 0.6, -R * 0.1), Vector3(R * 0.75 * s, -R * 1.8, R * 0.1), Vector3(R * 0.6 * s, -R * 2.9, R * 0.3)],
				[R * 0.26, R * 0.22, R * 0.18, 0.0], 3, Vector2(1, 0.3)), col, hc + Vector3(R * 0.6 * s, R * 0.5, -R * 0.15))


## un solido a anelli, ognuno [z, y del centro, semilarghezza, semialtezza] in unita' di R, con i lati piatti (niente palle):
## serve per teste, musi e orecchie a piani netti. xf porta il pezzo dal suo sistema (z in avanti) a quello della figura
func _anelli(rr: Array, R: float, sides: int, xf: Transform3D) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring: Array = []
	for q in rr:
		var v: Array = []
		for s in sides:
			var a := TAU * (float(s) + 0.5) / float(sides)
			v.append(xf * Vector3(sin(a) * float(q[2]) * R, (float(q[1]) + cos(a) * float(q[3])) * R, float(q[0]) * R))
		ring.append(v)
	for i in rr.size() - 1:
		for s in sides:
			var s2 := (s + 1) % sides
			var a: Vector3 = ring[i][s]
			var b: Vector3 = ring[i][s2]
			var c: Vector3 = ring[i + 1][s2]
			var d: Vector3 = ring[i + 1][s]
			for t in [a, b, c, a, c, d]:
				st.add_vertex(t)
	for e in [0, rr.size() - 1]:
		var ce: Vector3 = xf * Vector3(0, float((rr[e] as Array)[1]) * R, float((rr[e] as Array)[0]) * R)
		for s in sides:
			st.add_vertex(ce)
			st.add_vertex(ring[e][s])
			st.add_vertex(ring[e][(s + 1) % sides])
	return st.commit()


## CANIDE INQUIETO (husky, volpe di Temporama): scheletrico e gobbo, zampe da trampoliere, collo lungo con la testa che pende
## bassa, mascella troppo lunga e spalancata, orecchie spaiate, occhi freddi e grandi, costole e vertebre sotto la pelle.
## Stessi nodi di _canide (Corpo, Zampa_i/Z2_i/Z3_i, Testa, Coda), quindi le mosse non cambiano.
func _canide_inq(p: Dictionary) -> void:
	var L := float(p.get("lung", 0.8))
	var H := float(p.get("alto", 0.5))
	var R := float(p.get("r", 0.13))
	var col := str(p.get("col", "pelle"))
	var col2 := str(p.get("col2", col))
	var dorso := str(p.get("dorso", col))
	var mu := float(p.get("muso", 0.2))
	var oc := str(p.get("occhi", "occhi_freddi"))
	grp("Corpo", "", Vector3(0, H, 0))
	# tronco: groppa bassa, gobba alta sulle spalle, vita scavata
	var yp: Array = [H - R * 0.2, H - R * 0.05, H + R * 0.3, H + R * 0.75, H + R * 0.35]
	var zp: Array = [-L * 0.5, -L * 0.33, -L * 0.04, L * 0.2, L * 0.42]
	var rr: Array = [R * 0.8, R * 1.05, R * 0.95, R * 1.22, R * 0.98]
	var pts: Array = []
	for i in 5:
		pts.append(Vector3(j(0.012), float(yp[i]), float(zp[i])))
	P_(lo(pts, rr, 7, Vector2(0.95, 1.05), [], true, rng.randf() * 0.4), col)
	var pd: Array = []
	for i in 5:
		pd.append(Vector3(0, float(yp[i]) + R * 0.28, float(zp[i])))
	P_(lo(pd, [R * 0.76, R * 0.96, R * 0.84, R * 1.06, R * 0.86], 7, Vector2(1.0, 1.05)), dorso)
	# vertebre a punta lungo la schiena
	for k in 7:
		var f := float(k) / 6.0
		var z := lerpf(-L * 0.4, L * 0.38, f)
		var y := lerpf(H - R * 0.0, H + R * 0.95, sin(f * PI * 0.55 + 0.1)) + R * 0.35
		P_(lo([Vector3(0, y, z), Vector3(0, y + R * 0.2, z - R * 0.06)], [R * 0.09, 0.0], 3), "osso")
	# costole sui fianchi
	for k in 0:
		var z2 := L * (0.04 + 0.07 * k)
		var yc := H + R * 0.25
		for s in [-1.0, 1.0]:
			P_(lo([Vector3(R * 0.34 * s, yc + R * 0.38, z2), Vector3(R * 0.62 * s, yc - R * 0.12, z2 + R * 0.05), Vector3(R * 0.4 * s, yc - R * 0.72, z2 + R * 0.12)],
					[R * 0.035, R * 0.05, R * 0.03], 3), "osso")
	# zampe da trampoliere
	var legs := [Vector3(-R * 0.5, 0, L * 0.32), Vector3(R * 0.5, 0, L * 0.34), Vector3(-R * 0.5, 0, -L * 0.34), Vector3(R * 0.5, 0, -L * 0.33)]
	for i in 4:
		var lp: Vector3 = legs[i]
		var top := Vector3(lp.x, H - R * 0.3, lp.z)
		var ft := Vector3(lp.x * 1.1 + j(0.02), 0.02, lp.z + j(0.03))
		_zampa_snodata(i, top, ft, R * [1.3, 0.48, 0.75, 1.25][i], i < 2, col2)
	# coda: una frusta sottile che pende, con un nodo
	var tp := Vector3(0, H - R * 0.15, -L * 0.5)
	grp("Coda", "Corpo", tp)
	P_(lo([tp, tp + Vector3(0, -R * 0.4, -L * 0.18), tp + Vector3(R * 0.1, -R * 1.5, -L * 0.3), tp + Vector3(-R * 0.1, -R * 2.8, -L * 0.34)],
			[R * 0.3, R * 0.22, R * 0.15, 0.0], 5), col2)
	# collo lungo e basso, testa che pende
	grp("Testa", "Corpo", Vector3(0, H + R * 0.3, L * 0.5))
	var hc := Vector3(j(0.012), H - R * 0.1, L * 0.5 + R * 2.2)
	P_(lo([Vector3(0, H + R * 0.55, L * 0.34), Vector3(0, H + R * 0.5, L * 0.52), hc + Vector3(0, R * 0.12, -R * 0.4)], [R * 0.86, R * 0.64, R * 0.52], 6, Vector2(0.95, 1.0)), col)
	var xf := Transform3D(Basis.from_euler(Vector3(0.32 + j(0.05), j(0.08), 0.1)), hc)
	# teschio e muso in un solo pezzo, a piani netti: nuca, fronte, stop, canna nasale, punta del naso
	P_(_anelli([[-0.55, 0.0, 0.46, 0.5], [0.05, 0.04, 0.5, 0.54], [0.6, -0.02, 0.4, 0.44], [0.95, -0.2, 0.3, 0.32], [0.95 + mu / R * 0.5, -0.26, 0.26, 0.27],
			[0.95 + mu / R * 0.85, -0.3, 0.19, 0.2]], R, 6, xf), col)
	P_(_anelli([[0.95 + mu / R * 0.85, -0.3, 0.2, 0.14], [0.95 + mu / R * 0.85 + 0.14, -0.3, 0.15, 0.11]], R, 4, xf), "nero")                         # tartufo
	# mascella inferiore, aperta e troppo lunga
	var jxf := xf * Transform3D(Basis.from_euler(Vector3(0.0, 0.16, -0.1)), Vector3(R * 0.06, 0, 0))     # la mascella e' storta
	P_(_anelli([[0.1, -0.48, 0.26, 0.14], [0.7, -0.64, 0.21, 0.12], [0.95 + mu / R * 0.6, -0.84, 0.15, 0.09], [0.95 + mu / R * 0.9, -0.95, 0.09, 0.06]], R, 4, jxf), col2)
	for k in 4:      # zanne, sopra e sotto
		var f := float(k) / 3.0
		var zs := lerpf(0.75, 0.95 + mu / R * 0.7, f)
		var su := xf * (Vector3(R * 0.17 * (1.0 - f * 0.4), -R * (0.35 + 0.1 * f), R * zs))
		var sx := xf * (Vector3(-R * 0.17 * (1.0 - f * 0.4), -R * (0.35 + 0.1 * f), R * zs))
		for q: Vector3 in [su, sx]:
			P_(lo([Vector3.ZERO, Vector3(0, -R * (0.3 + 0.08 * ((k * 5) % 3)), R * 0.04)], [R * 0.045, 0.0], 3), "denti", q)
		var gi := jxf * (Vector3(R * 0.09 * ((k % 2) * 2 - 1), -R * (0.62 + 0.2 * f), R * lerpf(0.55, 0.95 + mu / R * 0.7, f)))
		P_(lo([Vector3.ZERO, Vector3(0, R * (0.26 + 0.08 * ((k * 7) % 3)), -R * 0.02)], [R * 0.045, 0.0], 3), "denti", gi)
	# occhi: orbita scura sulla fronte e puntino freddo, uno piu' grande dell'altro
	for s in [-1.0, 1.0]:
		var g: float = 1.7 if s < 0.0 else 0.38
		P_(ball(R * 0.2 * g, 4, 2), "nero", xf * Vector3(R * 0.38 * s, R * 0.12, R * 0.5), Vector3.ZERO, Vector3(0.5, 1.0, 1.3))
		P_(ball(R * 0.1 * g, 4, 2), oc, xf * Vector3(R * 0.45 * s, R * (0.12 if s < 0.0 else 0.22), R * 0.54))
	# orecchie: placche piatte appuntite. Una dritta e lunga, l'altra spezzata e piegata in fuori
	var o1 := Transform3D(Basis.from_euler(Vector3(-PI / 2.0 - 0.1, 0.0, 0.18)), xf * Vector3(-R * 0.32, R * 0.42, -R * 0.1))
	var o2 := Transform3D(Basis.from_euler(Vector3(-PI / 2.0 + 0.5, 0.0, -1.1)), xf * Vector3(R * 0.34, R * 0.4, -R * 0.1))
	P_(_anelli([[0.0, 0.0, 0.3, 0.06], [0.6, 0.0, 0.2, 0.05], [1.3, 0.0, 0.03, 0.03]], R, 4, o1), col)
	P_(_anelli([[0.0, 0.0, 0.28, 0.06], [0.55, 0.0, 0.17, 0.05], [0.9, 0.0, 0.03, 0.03]], R, 4, o2), col)


# ------------------------------------------------------------------ husky scolpito
## HUSKY SCOLPITO (opzione "scolpito"): corpo chiuso in un pezzo solo (groppa, vita scavata, torace profondo, garrese a gobba), la
## maschera e il mantello a due tinte stanno sulle facce con il confine a denti di sega, il pelo sono balze sfrangiate che si
## accavallano. Restano le storture approvate: testa portata bassa, occhi molto diversi, orecchie spaiate, mandibola storta,
## zampe di spessori diversi. Stessi nodi di _canide_inq (Corpo, Zampa_i/Z2_i/Z3_i, Testa, Coda).

## un solido a sezioni, una mesh per tinta. Ogni sezione: [centro, su (verso la cresta), mezza larghezza, mezza altezza sopra, sotto,
## chiglia (quanto si stringe sotto: 1 = tondo)]. tinta(fascia, spicchio, triangolo) da' la chiave del colore; lo spicchio 0 e'
## in cima e si contano in tondo
func _sezioni(sez: Array, n: int, tinta: Callable) -> void:
	var anelli: Array = []
	for s: Array in sez:
		var v: Array = []
		for k in n:
			v.append(_punto_sez(s, TAU * k / n))
		anelli.append(v)
	var facce := {}
	var metti := func(k: String, a: Vector3, b: Vector3, c: Vector3) -> void:
		if not facce.has(k):
			facce[k] = []
		(facce[k] as Array).append_array([a, b, c])
	for i in anelli.size() - 1:
		for k in n:
			var k2 := (k + 1) % n
			var a: Vector3 = anelli[i][k]
			var b: Vector3 = anelli[i][k2]
			var c: Vector3 = anelli[i + 1][k2]
			var d: Vector3 = anelli[i + 1][k]
			if k < n / 2:         # la diagonale e' specchiata sui due fianchi
				metti.call(tinta.call(i, k, 0), a, b, c)
				metti.call(tinta.call(i, k, 1), a, c, d)
			else:
				metti.call(tinta.call(i, k, 0), a, b, d)
				metti.call(tinta.call(i, k, 1), b, c, d)
	for e in [0, anelli.size() - 1]:
		var ce: Vector3 = Vector3.ZERO
		for q: Vector3 in anelli[e]:
			ce += q / n
		for k in n:
			var a: Vector3 = anelli[e][k]
			var b: Vector3 = anelli[e][(k + 1) % n]
			var f := mini(e, anelli.size() - 2)
			if e == 0:
				metti.call(tinta.call(f, k, 0), ce, b, a)
			else:
				metti.call(tinta.call(f, k, 1), ce, a, b)
	for k: String in facce:
		_facce(facce[k], k)


func _punto_sez(s: Array, a: float) -> Vector3:
	var su: Vector3 = (s[1] as Vector3).normalized()
	var c := cos(a)
	var x := sin(a) * float(s[2]) * (1.0 if c > 0.0 else lerpf(1.0, float(s[5]), -c))
	return (s[0] as Vector3) + Vector3.RIGHT * x + su * c * float(s[3] if c > 0.0 else s[4])


func _facce(v: Array, k: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Vector3 in v:
		st.add_vertex(q)
	P_(st.commit(), k)


## una balza di pelo: parte dentro la sezione s, fra gli angoli a0 e a1, e finisce sfrangiata lungo "verso" (lunghe e corte
## alternate, mai uguali), aprendosi di "apre"
func _balza(s: Array, a0: float, a1: float, ciocche: int, verso: Vector3, apre: float, k: String) -> void:
	var v: Array = []
	var m := ciocche * 2
	var su: Array = []
	var giu: Array = []
	for q in m + 1:
		var a := lerpf(a0, a1, float(q) / m)
		var p := _punto_sez(s, a)
		var fuori := p - (s[0] as Vector3)
		su.append((s[0] as Vector3) + fuori * 0.93)
		var l := rng.randf_range(0.8, 1.15) if q % 2 == 1 else rng.randf_range(0.3, 0.48)
		giu.append((s[0] as Vector3) + fuori * (1.0 + apre * (1.0 if q % 2 == 1 else 0.7)) + verso * l)
	for q in m:
		v.append_array([su[q], su[q + 1], giu[q + 1], su[q], giu[q + 1], giu[q]])
	_facce(v, k)


## una frangia lungo una linea (sotto la pancia, dietro le cosce, sotto la coda)
func _frangia(linea: Array, verso: Vector3, ciocche: int, k: String) -> void:
	var v: Array = []
	var m := ciocche * 2
	var pt := func(f: float) -> Vector3:
		var x := f * (linea.size() - 1)
		var i := mini(int(x), linea.size() - 2)
		return (linea[i] as Vector3).lerp(linea[i + 1], x - i)
	var lung: Array = []
	var pos: Array = []
	for q in m + 1:
		lung.append(rng.randf_range(0.35, 1.25))
		pos.append(clampf((q + (rng.randf_range(-0.55, 0.55) if q > 0 and q < m else 0.0)) / m, 0.0, 1.0))
	for lato: float in [-1.0, 1.0]:
		var prima: Array = []
		for q in m + 1:
			var f: float = pos[q]
			var p: Vector3 = pt.call(f)
			var l: float = (lung[q] if q % 2 == 1 else 0.2) * (0.45 + 0.55 * sin(PI * clampf(f, 0.08, 0.92)))
			var qui := [p + Vector3(0.016 * lato, 0, 0) - verso * 0.25, p + verso * l]
			if q > 0:
				v.append_array([prima[0], qui[0], qui[1], prima[0], qui[1], prima[1]] if lato > 0.0 else [prima[0], qui[1], qui[0], prima[0], prima[1], qui[1]])
			prima = qui
	_facce(v, k)


## un orlo semplice (una sola faccia) lungo una linea: ciocche larghe e strette, qualcuna manca
func _orlo(linea: Array, verso: Vector3, ciocche: int, k: String) -> void:
	var v: Array = []
	var x := 0.0
	var pt := func(f: float) -> Vector3:
		var g := clampf(f, 0.0, 1.0) * (linea.size() - 1)
		var i := mini(int(g), linea.size() - 2)
		return (linea[i] as Vector3).lerp(linea[i + 1], g - i)
	while x < 1.0:
		var w := rng.randf_range(0.6, 1.5) / ciocche
		var l := rng.randf_range(0.55, 1.2)
		var a: Vector3 = pt.call(x - 0.015)
		var b: Vector3 = pt.call(x + w + 0.015)
		var m: Vector3 = pt.call(x + w * 0.6)
		v.append_array([a, b, m + verso * l])
		x += w
	_facce(v, k)


func _husky(p: Dictionary) -> void:
	var H := float(p.get("alto", 0.52))
	var col := str(p.get("col", "husky_pelo"))
	var dor := str(p.get("dorso", "husky_dorso"))
	var chi := str(p.get("chiaro", "husky_chiaro"))
	var oc := str(p.get("occhi", "occhi_freddi"))
	var U := Vector3.UP
	var o := Vector3(0, H - 0.52, 0)          # le misure sono prese con la groppa a 0.52
	# ---- tronco
	grp("Corpo", "", Vector3(0, H, 0))
	var cor: Array = []
	for s: Array in [        # z, cima, fondo, mezza larghezza, chiglia
			[-0.455, 0.575, 0.485, 0.03, 0.9], [-0.42, 0.622, 0.435, 0.078, 0.8], [-0.33, 0.652, 0.405, 0.108, 0.75], [-0.21, 0.628, 0.418, 0.1, 0.6],
			[-0.09, 0.612, 0.432, 0.088, 0.55], [0.04, 0.638, 0.372, 0.112, 0.55], [0.16, 0.728, 0.318, 0.13, 0.5], [0.265, 0.735, 0.315, 0.126, 0.5],
			[0.36, 0.672, 0.36, 0.105, 0.55], [0.425, 0.61, 0.43, 0.055, 0.7]]:
		var mezzo: float = lerpf(s[2], s[1], 0.56)
		cor.append([o + Vector3(j(0.006), mezzo, s[0]), U, s[3], float(s[1]) - mezzo, mezzo - float(s[2]), s[4]])
	var manto := func(i: int, k: int, _t: int) -> String:
		var f := k if k < 5 else 9 - k          # 0 in cima .. 4 sotto
		if f <= 1:
			return dor
		if f == 4 or (f == 3 and i >= 6):
			return chi
		return col
	_sezioni(cor, 10, manto)
	# l'orlo della sella: ciocche scure che scendono sui fianchi, tutte pettinate all'indietro
	for lato: float in [-1.0, 1.0]:
		var orlo: Array = []
		for i in range(8, 0, -1):
			orlo.append(_punto_sez(cor[i], lato * TAU * 0.2) + Vector3(lato * 0.004, 0.004, 0))
		_orlo(orlo, Vector3(lato * 0.01, -0.05, -0.06), 11, dor)
	# il pelo ritto sulla schiena: una cresta bassa e irregolare, piu' alta sul garrese
	var cresta: Array = []
	for z: float in [-0.36, -0.24, -0.1, 0.03, 0.15, 0.27]:
		cresta.append(o + Vector3(0.0, {-0.36: 0.64, -0.24: 0.625, -0.1: 0.605, 0.03: 0.63, 0.15: 0.72, 0.27: 0.728}[z], z))
	_frangia(cresta, Vector3(0.004, 0.075, -0.05), 9, dor)
	# collare e mantellina: tre balze che si accavallano, dal collo verso le spalle
	var spalle: Array = [o + Vector3(0, 0.535, 0.235), U, 0.136, 0.178, 0.215, 0.55]
	var collo_b: Array = [o + Vector3(0, 0.545, 0.33), U + Vector3(0, 0, 0.25), 0.125, 0.15, 0.19, 0.6]
	_balza(spalle, -2.0, 2.0, 7, Vector3(0, -0.03, -0.15), 0.05, col)
	_balza(spalle, -1.0, 1.0, 4, Vector3(0, -0.015, -0.13), 0.09, dor)
	_balza(collo_b, 1.5, TAU - 1.5, 7, Vector3(0, -0.075, -0.085), 0.14, chi)
	_balza(collo_b, -1.6, 1.6, 6, Vector3(0, -0.02, -0.14), 0.12, dor)
	# frange: pancia e sterno
	_frangia([o + Vector3(0, 0.33, 0.2), o + Vector3(0, 0.375, 0.04), o + Vector3(0, 0.435, -0.12)], Vector3(0, -0.045, -0.06), 5, chi)
	# ---- zampe: spalla e coscia muscolose, sotto asciutte
	var peso: Array = [1.14, 0.88, 0.94, 1.1]
	for i in 4:
		var x := 0.074 * (-1.0 if i % 2 == 0 else 1.0)
		var w: float = peso[i]
		if i < 2:
			var top := o + Vector3(x, 0.47, 0.245)
			var g := Vector3(x * 1.08, 0.275 + o.y * 0.5, 0.225)
			var q := Vector3(x * 1.05, 0.092, 0.25)
			var cav := Vector3(x * 1.08, 0.038, 0.262)
			zampe_riposo[i] = [top, g, q, cav, true]
			var F := Vector3.BACK
			grp("Zampa_%d" % i, "Corpo", top)
			_sezioni([[top + Vector3(-x * 0.1, 0.1, -0.02), F, 0.03, 0.05, 0.05, 1.0], [top + Vector3(x * 0.32, 0.03, 0.0), F, 0.045 * w, 0.074, 0.07, 1.0],
					[top + Vector3(x * 0.32, -0.08, -0.004), F, 0.046 * w, 0.058, 0.066, 0.8], [g + Vector3(0, 0.03, 0), F, 0.033 * w, 0.036, 0.046, 0.7],
					[g + Vector3(0, -0.018, 0), F, 0.028 * w, 0.032, 0.03, 0.7]], 7, func(_f, _k, _t): return col)
			_frangia([g + Vector3(0, 0.11, -0.045), g + Vector3(0, 0.02, -0.03)], Vector3(0, -0.035, -0.04), 3, col)
			grp("Z2_%d" % i, "Zampa_%d" % i, g)
			_sezioni([[g + Vector3(0, 0.022, 0.002), F, 0.028 * w, 0.03, 0.034, 0.7], [g.lerp(q, 0.35), F, 0.026 * w, 0.028, 0.029, 0.8], [g.lerp(q, 0.8), F, 0.019 * w, 0.021, 0.021, 0.9],
					[q + Vector3(0, 0.004, 0), F, 0.023 * w, 0.025, 0.021, 0.9], [q + Vector3(0, -0.012, 0), F, 0.019 * w, 0.02, 0.02, 0.9]], 6,
					func(f, k, t): return col if f == 0 or (f == 1 and (t == 0 or k in [0, 5])) else chi)
			grp("Z3_%d" % i, "Z2_%d" % i, q)
			_piede(q, cav, w, chi, 1.75 if i == 0 else 1.0)
		else:
			var top := o + Vector3(x, 0.485, -0.3)
			var g := Vector3(x * 1.1, 0.318 + o.y * 0.5, -0.232)
			var q := Vector3(x * 1.05, 0.168, -0.372)
			var cav := Vector3(x * 1.08, 0.038, -0.352)
			zampe_riposo[i] = [top, g, q, cav, false]
			var F := Vector3.BACK
			grp("Zampa_%d" % i, "Corpo", top)
			_sezioni([[top + Vector3(-x * 0.1, 0.09, -0.01), F, 0.032, 0.06, 0.07, 1.0], [top + Vector3(x * 0.3, 0.02, -0.01), F, 0.052 * w, 0.1, 0.105, 0.9],
					[top + Vector3(x * 0.34, -0.07, 0.008), F, 0.05 * w, 0.092, 0.1, 0.7], [g + Vector3(0, 0.035, -0.012), F, 0.038 * w, 0.056, 0.07, 0.6],
					[g + Vector3(0, -0.02, -0.006), F, 0.028 * w, 0.034, 0.045, 0.6]], 7, func(f, k, _t): return dor if f == 0 and k in [0, 1, 5, 6] else col)
			_frangia([top + Vector3(x * 0.2, 0.0, -0.108), top + Vector3(x * 0.3, -0.09, -0.085), g + Vector3(0, 0.02, -0.07)], Vector3(0, -0.055, -0.045), 5, chi)
			grp("Z2_%d" % i, "Zampa_%d" % i, g)
			var N := Vector3(0, 0.7, 1.0)
			_sezioni([[g + Vector3(0, 0.024, 0.004), N, 0.029 * w, 0.032, 0.042, 0.7], [g.lerp(q, 0.4), N, 0.032 * w, 0.034, 0.044, 0.6], [g.lerp(q, 0.8), N, 0.022 * w, 0.021, 0.03, 0.6],
					[q + Vector3(0, 0.0, -0.006), N, 0.02 * w, 0.02, 0.028, 0.6]], 6, func(f, k, t): return col if f == 0 or (f == 1 and (t == 0 or k in [0, 5])) else chi)
			grp("Z3_%d" % i, "Z2_%d" % i, q)
			_piede(q + Vector3(0, 0.012, -0.004), cav, w, chi)
	# ---- coda a falce: esce bassa, si apre in un pennacchio e risale
	var tp := o + Vector3(0, 0.595, -0.43)
	grp("Coda", "Corpo", tp)
	var cu := [[Vector3(0, 0, 0.03), 0.034], [Vector3(0, 0.0, -0.05), 0.05], [Vector3(0.012, 0.02, -0.135), 0.068], [Vector3(0.028, 0.085, -0.205), 0.072],
			[Vector3(0.04, 0.17, -0.225), 0.06], [Vector3(0.044, 0.245, -0.2), 0.036], [Vector3(0.04, 0.29, -0.165), 0.006]]
	var cs: Array = []
	for i in cu.size():
		var d: Vector3 = (cu[mini(i + 1, 6)][0] as Vector3) - (cu[maxi(i - 1, 0)][0] as Vector3)
		var su := Vector3(0, -d.z, d.y).normalized()          # verso l'interno della falce
		var r: float = cu[i][1]
		cs.append([tp + (cu[i][0] as Vector3), su, r * 0.82, r * 0.8, r * 1.05, 0.7])
	_sezioni(cs, 7, func(f, k, _t): return dor if f <= 3 and k in [0, 1, 5, 6] else (chi if f >= 4 or k == 3 else col))
	var sotto: Array = []
	for i in [1, 2, 3, 4, 5]:
		sotto.append(_punto_sez(cs[i], PI) + Vector3(0, 0.008, 0.008))
	_frangia(sotto, Vector3(0.0, -0.05, -0.045), 5, chi)
	# ---- collo e testa
	grp("Testa", "Corpo", o + Vector3(0, 0.57, 0.38))
	var hc := o + Vector3(j(0.008), 0.575, 0.635)
	var A := Vector3(0, 1.0, 0.35)
	_sezioni([[o + Vector3(0, 0.555, 0.29), A, 0.09, 0.12, 0.14, 0.6], [o + Vector3(0, 0.565, 0.4), A, 0.092, 0.115, 0.135, 0.6], [o + Vector3(0, 0.575, 0.51), A, 0.074, 0.088, 0.105, 0.7],
			[hc + Vector3(0, 0.0, -0.02), A, 0.062, 0.06, 0.07, 0.8]], 10,
			func(_f, k, _t): return dor if k in [0, 1, 8, 9] else (chi if k in [3, 4, 5, 6] else col))
	_balza([o + Vector3(0, 0.575, 0.445), A, 0.09, 0.108, 0.13, 0.65], 1.2, TAU - 1.2, 6, Vector3(0, -0.07, -0.07), 0.16, chi)
	_balza([o + Vector3(0, 0.575, 0.45), A, 0.088, 0.105, 0.12, 0.7], -1.45, 1.45, 5, Vector3(0, -0.005, -0.11), 0.16, dor)
	_testa_husky(hc, Basis.from_euler(Vector3(0.2 + j(0.03), j(0.05), 0.09)), col, dor, chi, oc)


func _piede(q: Vector3, cav: Vector3, w: float, k: String, dita := 1.0) -> void:
	var F := Vector3.BACK
	_sezioni([[q + Vector3(0, 0.006, 0), F, 0.02 * w, 0.021, 0.02, 0.9], [cav + Vector3(0, 0.012, 0), F, 0.021 * w, 0.021, 0.022, 0.9], [cav + Vector3(0, -0.012, 0.004), F, 0.026 * w, 0.026, 0.024, 0.9]], 6,
			func(_f, _k, _t): return k)
	# tre dita, quella di mezzo piu' avanti, con le unghie
	for d in 3:
		var x := (d - 1) * 0.0175 * w
		var av := (0.05 if d == 1 else 0.038) * (dita if d != 2 else lerpf(1.0, dita, 0.6))
		var c := Vector3(cav.x + x, 0.0, cav.z)
		_sezioni([[c + Vector3(-x * 0.3, 0.016, -0.02), Vector3.UP, 0.013 * w, 0.015, 0.014, 1.0], [c + Vector3(0, 0.017, av * 0.55), Vector3.UP, 0.0125 * w, 0.015, 0.015, 1.0],
				[c + Vector3(x * 0.15, 0.011, av), Vector3.UP, 0.007 * w, 0.007, 0.009, 1.0]], 5, func(_f, _k, _t): return k)
		P_(lo([Vector3.ZERO, Vector3(x * 0.2, -0.008, 0.018)], [0.0048, 0.0], 3), "nero", c + Vector3(x * 0.15, 0.011, av))


func _testa_husky(hc: Vector3, b: Basis, col: String, dor: String, chi: String, oc: String) -> void:
	var r := 0.12
	var xf := Transform3D(b.scaled(Vector3.ONE * r), hc)
	var su := b * Vector3.UP
	# cranio e muso: [z, y, mezza larghezza, sopra, sotto]
	var t: Array = []
	for s: Array in [[-0.62, 0.1, 0.4, 0.4, 0.45], [-0.25, 0.15, 0.66, 0.6, 0.56], [0.18, 0.16, 0.74, 0.62, 0.55], [0.46, 0.13, 0.57, 0.47, 0.5], [0.7, 0.0, 0.42, 0.3, 0.42],
			[1.05, -0.06, 0.34, 0.24, 0.33], [1.42, -0.1, 0.285, 0.2, 0.28], [1.62, -0.13, 0.2, 0.15, 0.19]]:
		t.append([xf * Vector3(0, s[1], s[0]), su, float(s[2]) * r, float(s[3]) * r, float(s[4]) * r, 0.72])
	# maschera: cuffia scura che scende a punta fra gli occhi e lungo la canna del naso; guance, sopracciglia e muso chiari
	_sezioni(t, 10, func(f, k, q):
		var u: int = k if k < 5 else 9 - k
		if u == 0:
			return dor if f <= 4 or q == 0 else col
		if u == 1:
			return dor if f <= 1 or (f == 2 and q == 0) else (chi if f <= 3 else col if f == 4 else chi)
		if u == 2 and f <= 1:
			return dor if f == 0 else col
		return chi)
	# tartufo
	_sezioni([[xf * Vector3(0, -0.02, 1.52), su, 0.17 * r, 0.09 * r, 0.12 * r, 0.7], [xf * Vector3(0, -0.03, 1.72), su, 0.18 * r, 0.1 * r, 0.13 * r, 0.6], [xf * Vector3(0, -0.06, 1.81), su, 0.07 * r, 0.05 * r, 0.06 * r, 0.6]], 6,
			func(_f, _k, _t): return "nero")
	# gola nera e mandibola storta, socchiusa
	var jb := b * Basis.from_euler(Vector3(0.17, 0.09, -0.12))
	var jx := Transform3D(jb.scaled(Vector3.ONE * r), xf * Vector3(0.05, -0.32, 0.25))
	_sezioni([[xf * Vector3(0, -0.3, 0.3), su, 0.3 * r, 0.1 * r, 0.16 * r, 0.7], [xf * Vector3(0.02, -0.36, 1.0), su, 0.2 * r, 0.09 * r, 0.11 * r, 0.7], [xf * Vector3(0.03, -0.38, 1.36), su, 0.16 * r, 0.06 * r, 0.06 * r, 0.7]], 6,
			func(_f, _k, _t): return "nero")
	grp("Mascella", "Testa", jx.origin)      # si apre (mossa "guarda", ringhio)
	var js: Array = []
	for s: Array in [[-0.05, -0.1, 0.36, 0.14, 0.2], [0.42, -0.12, 0.28, 0.08, 0.19], [0.85, -0.14, 0.22, 0.06, 0.16], [1.2, -0.12, 0.13, 0.05, 0.09]]:
		js.append([jx * Vector3(0, s[1], s[0]), jb * Vector3.UP, float(s[2]) * r, float(s[3]) * r, float(s[4]) * r, 0.7])
	_sezioni(js, 7, func(f, _k, _t): return col if f == 0 else chi)
	for lato: float in [-1.0, 1.0]:
		for d: Array in [[1.06, 0.26, 0.05], [0.8, 0.14, 0.05], [0.6, 0.2, 0.05], [0.4, 0.12, 0.05]]:
			P_(lo([Vector3.ZERO, jb * Vector3(0.04 * lato, float(d[1]) * (1.0 if lato > 0.0 else 0.75), 0.02) * r], [float(d[2]) * r, 0.0], 3), "denti", jx * Vector3(lato * lerpf(0.2, 0.1, (float(d[0]) - 0.4) / 0.66), -0.1, d[0]))
	grp("Testa", "Corpo", Vector3.ZERO)
	# la bocca e' tagliata troppo indietro: una fessura nera che risale la guancia fin sotto l'occhio, coi denti anche li'
	for lato: float in [-1.0, 1.0]:
		var ta: Array = []
		for q: Array in [[5, 2.05, 0.05], [4, 2.0, 0.075], [3, 1.86, 0.06], [2, 1.72, 0.012]]:
			var pp := _punto_sez(t[q[0]], lato * float(q[1]))
			var fu := (pp - (t[q[0]][0] as Vector3)).normalized() * 0.03 * r
			ta.append([pp + fu + su * float(q[2]) * r, pp + fu - su * float(q[2]) * r])
		var v: Array = []
		for i in 3:
			v.append_array([ta[i][0], ta[i + 1][0], ta[i + 1][1], ta[i][0], ta[i + 1][1], ta[i][1]])
			var a: Vector3 = (ta[i][0] as Vector3).lerp(ta[i + 1][0], 0.45)
			P_(lo([Vector3.ZERO, -su * r * (0.13 - 0.02 * i)], [0.035 * r, 0.0], 3), "denti", a + b * Vector3(0.012 * lato, 0, 0) * r)
		_facce(v, "nero")
	# denti: due canini lunghi e pochi altri, storti e di misura diversa
	for lato: float in [-1.0, 1.0]:
		for d: Array in [[1.36, 0.36, 0.06], [1.16, 0.13, 0.05], [0.98, 0.18, 0.055], [0.8, 0.11, 0.05]]:
			var lu: float = float(d[1]) * (1.0 if lato < 0.0 else 0.72)
			P_(lo([Vector3.ZERO, b * Vector3(0.02 * lato, -lu, -0.03) * r], [float(d[2]) * r, 0.0], 3), "denti", xf * Vector3(lato * lerpf(0.27, 0.2, (float(d[0]) - 0.8) / 0.56), -0.3, d[0]))
	# occhi: taglio scuro sotto l'arcata, iride fredda. Il sinistro spalancato con la pupilla a spillo, il destro una fessura
	for lato: float in [-1.0, 1.0]:
		var g := 1.0 if lato < 0.0 else 0.5
		var n := Vector3(lato * 0.8, 0.22, 0.56).normalized()
		var ce := Vector3(lato * 0.545, 0.27, 0.46)
		_occhio_piatto(xf, ce, n, 0.25 * lerpf(0.75, 1.0, g), 0.23 * g, 0.03, "nero", lato)
		_facce([xf * (ce + n * 0.035 + Vector3(0, -0.12 * g, 0.1)), xf * (ce + n * 0.035 + Vector3(0, -0.12 * g, -0.1)), xf * (ce + n * 0.0 + Vector3(lato * 0.03, -0.12 * g - 0.3, 0.06))], "nero")
		_occhio_piatto(xf, ce + n * 0.1, n, 0.15 * lerpf(0.5, 1.0, g), 0.15 * g, 0.03, oc, lato)
		if lato < 0.0:
			_occhio_piatto(xf, ce + n * 0.19 + Vector3(0, -0.01, 0.01), n, 0.032, 0.06, 0.03, "nero", lato)
	# orecchie: la sinistra ritta e lunga, la destra spezzata a meta' e piegata in fuori
	_orecchio(xf, Vector3(-0.4, 0.58, -0.12), Vector3(-0.1, 1.0, -0.12), Vector3(-0.1, 0.0, 0.0), 0.4, dor)
	_orecchio(xf, Vector3(0.42, 0.54, -0.1), Vector3(0.24, 0.5, 0.0), Vector3(0.34, -0.12, 0.2), 0.4, dor)
	# guance: ciocche che scendono all'indietro
	var gu: Array = [xf * Vector3(0, 0.08, 0.1), su, 0.66 * r, 0.45 * r, 0.52 * r, 0.75]
	_balza(gu, 1.25, 2.75, 3, b * Vector3(0.1, -0.3, -0.62) * r, 0.16, chi)
	_balza(gu, TAU - 2.75, TAU - 1.25, 3, b * Vector3(-0.1, -0.3, -0.62) * r, 0.16, chi)


## un occhio sulla superficie: un esagono allungato, inclinato verso il naso, con un filo di spessore
func _occhio_piatto(xf: Transform3D, c: Vector3, n: Vector3, largo: float, alto: float, spes: float, k: String, lato: float) -> void:
	var ax := Vector3.UP.cross(n).normalized() * lato
	var ay := n.cross(ax).normalized() * lato
	ay = ay if ay.y > 0.0 else -ay
	var v: Array = []
	var pun: Array = []
	for q in 7:
		var a := TAU * q / 7.0
		pun.append(ax * cos(a) * largo + ay * (sin(a) * alto + cos(a) * alto * 0.2))
	for q in 7:
		var a: Vector3 = pun[q]
		var d: Vector3 = pun[(q + 1) % 7]
		v.append_array([xf * (c + n * spes), xf * (c + a * 0.86 + n * spes), xf * (c + d * 0.86 + n * spes)])
		v.append_array([xf * (c + a * 0.86 + n * spes), xf * (c + a - n * 0.06), xf * (c + d - n * 0.06), xf * (c + a * 0.86 + n * spes), xf * (c + d - n * 0.06), xf * (c + d * 0.86 + n * spes)])
	_facce(v, k)


## un orecchio a piani: dorso scuro, dentro nero; "piega" sposta la punta rispetto al tratto dritto
func _orecchio(xf: Transform3D, base: Vector3, alto: Vector3, piega: Vector3, w: float, k: String) -> void:
	var lato := signf(base.x)
	var dentro := base + Vector3(-lato * w * 0.75, 0.04, 0.06)
	var fuori := base + Vector3(lato * w * 0.75, -0.16, -0.04)
	var die := base + Vector3(0, -0.05, -0.28)
	var dav := base + Vector3(0, -0.06, 0.2)
	var m := base + alto * 0.55
	var md := m + Vector3(-lato * w * 0.42, 0.03, 0.05)
	var mf := m + Vector3(lato * w * 0.5, -0.03, 0.02)
	var mr := m + Vector3(0, 0, -0.13)
	var pu := base + alto + piega
	var v: Array = []
	for q: Array in [[dentro, md, mr], [dentro, mr, die], [die, mr, mf], [die, mf, fuori], [md, pu, mr], [mr, pu, mf], [dentro, dav, md], [dav, fuori, mf]]:
		for z: Vector3 in q:
			v.append(xf * z)
	_facce(v, k)
	var fo := m + Vector3(0, -0.02, -0.03)
	var fb := base + Vector3(0, 0.02, 0.02)
	var u: Array = []
	for q: Array in [[md, pu, fo], [pu, mf, fo], [dav, md, fb], [md, fo, fb], [fo, mf, fb], [mf, dav, fb]]:
		for z: Vector3 in q:
			u.append(xf * z)
	_facce(u, "husky_orecchio")


## le mosse in piu' dell'husky scolpito: le zampe restano piantate mentre il corpo si abbassa (stessa cinematica del passo)
func _mosse_husky(lib: AnimationLibrary, co: Vector3) -> void:
	# ringhio: davanti basso, testa avanti e bassa che trema, coda giu'
	var rp: Array = []
	var rt: Array = []
	for q in 13:
		var f := q / 12.0
		rp.append([f * 1.5, Vector3(0, -0.055 + 0.006 * sin(TAU * f), -0.03 + 0.012 * sin(TAU * f)), 0.1 + 0.015 * sin(TAU * f)])
		rt.append([f * 1.5, Vector3(0.1 + 0.03 * sin(TAU * f), 0.05 * sin(TAU * f), 0.035 * (1.0 if q % 2 == 0 else -1.0))])
	var tr := _zampe_piantate(rp, co)
	tr.append(["Corpo/Testa:rotation", rt])
	tr.append(["Corpo/Coda:rotation", [[0.0, Vector3(-1.25, 0.1, 0)], [0.75, Vector3(-1.18, -0.12, 0)], [1.5, Vector3(-1.25, 0.1, 0)]]])
	tr.append(["Corpo/Testa/Mascella:rotation", [[0.0, Vector3(0.1, 0, 0)], [0.4, Vector3(0.16, 0, 0)], [0.8, Vector3(0.08, 0, 0)], [1.5, Vector3(0.1, 0, 0)]]])
	anim(lib, "ringhio", 1.5, true, tr)
	# sussulto a ogni sparo: si schiaccia di colpo, gira il muso, poi torna al ringhio
	tr = _zampe_piantate([[0.0, Vector3(0, -0.055, -0.03), 0.1], [0.09, Vector3(0.0, -0.15, -0.09), 0.05], [0.3, Vector3(0, -0.13, -0.08), 0.06], [0.55, Vector3(0, -0.075, -0.045), 0.09], [0.75, Vector3(0, -0.055, -0.03), 0.1]], co)
	tr.append(["Corpo/Testa:rotation", [[0.0, Vector3(0.1, 0, 0)], [0.09, Vector3(0.42, 0.55, 0.2)], [0.3, Vector3(0.38, 0.5, 0.18)], [0.75, Vector3(0.1, 0, 0)]]])
	tr.append(["Corpo/Coda:rotation", [[0.0, Vector3(-1.25, 0.1, 0)], [0.09, Vector3(-1.75, 0, 0)], [0.4, Vector3(-1.65, 0, 0)], [0.75, Vector3(-1.25, 0.1, 0)]]])
	anim(lib, "sussulto", 0.75, false, tr)
	# guarda: alza il muso verso Kilgore e lo piega di lato piano piano, un po' piu' di quanto un cane dovrebbe
	tr = _zampe_piantate([[0.0, Vector3.ZERO, 0.0], [1.2, Vector3(0, 0.008, 0), -0.03], [4.0, Vector3(0, 0.0, 0), -0.03], [5.0, Vector3.ZERO, 0.0]], co)
	tr.append(["Corpo/Testa:rotation", [[0.0, Vector3.ZERO], [0.6, Vector3(-0.42, 0.0, 0)], [0.9, Vector3(-0.45, 0.0, 0.04)], [2.0, Vector3(-0.36, -0.1, 0.5)], [4.0, Vector3(-0.36, -0.1, 0.56)], [4.25, Vector3(-0.3, 0, 0.1)], [5.0, Vector3.ZERO]]])
	tr.append(["Corpo/Coda:rotation", [[0.0, Vector3(-0.3, 0, 0)], [5.0, Vector3(-0.3, 0, 0)]]])
	# e mentre la testa e' piegata la bocca si apre, troppo, senza un verso
	tr.append(["Corpo/Testa/Mascella:rotation", [[0.0, Vector3(-0.08, 0, 0)], [1.3, Vector3(-0.08, 0, 0)], [2.6, Vector3(0.6, 0, 0.12)], [4.0, Vector3(0.66, 0, 0.14)], [4.2, Vector3(-0.08, 0, 0)], [5.0, Vector3.ZERO]]])
	anim(lib, "guarda", 5.0, false, tr)


## tracce del corpo e delle zampe con i cuscinetti fermi a terra: pose = [[tempo, spostamento del corpo, beccheggio], ...]
func _zampe_piantate(pose: Array, co: Vector3) -> Array:
	var pos: Array = []
	var rot: Array = []
	var chiavi := {}
	for q: Array in pose:
		var t: float = q[0]
		var cpos := co + (q[1] as Vector3)
		pos.append([t, cpos])
		rot.append([t, Vector3(q[2], 0, 0)])
		var inv := Basis(Vector3.RIGHT, float(q[2])).inverse()
		for i: int in zampe_riposo:
			var z: Array = zampe_riposo[i]
			var a3 := _ang((z[3] as Vector3) - (z[2] as Vector3)) - float(q[2])
			var r := _ik_zampa(z, co + inv * ((z[3] as Vector3) - cpos), a3)
			for k in 3:
				var nome: String = ["Corpo/Zampa_%d" % i, "Corpo/Zampa_%d/Z2_%d" % [i, i], "Corpo/Zampa_%d/Z2_%d/Z3_%d" % [i, i, i]][k]
				if not chiavi.has(nome):
					chiavi[nome] = []
				(chiavi[nome] as Array).append([t, Vector3(r[k], 0, 0)])
	var out: Array = [["Corpo:position", pos], ["Corpo:rotation", rot]]
	for nome: String in chiavi:
		out.append([nome + ":rotation", chiavi[nome]])
	return out


## le tre rotazioni di una zampa perche' il cuscinetto stia in pl (nel sistema del corpo) con l'ultimo segmento inclinato di a3
func _ik_zampa(z: Array, pl: Vector3, a3: float) -> Vector3:
	var top: Vector3 = z[0]
	var p1: Vector3 = z[1]
	var p2: Vector3 = z[2]
	var cav: Vector3 = z[3]
	var L1 := Vector2(p1.y - top.y, p1.z - top.z).length()
	var L2 := Vector2(p2.y - p1.y, p2.z - p1.z).length()
	var L3 := Vector2(cav.y - p2.y, cav.z - p2.z).length()
	var a1r := _ang(p1 - top)
	var a2r := _ang(p2 - p1)
	var w := pl - L3 * _dir(a3)
	var d := Vector2(w.y - top.y, w.z - top.z)
	var D := clampf(d.length(), absf(L1 - L2) + 0.001, L1 + L2 - 0.001)
	var base := _ang(Vector3(0, d.x, d.y))
	var alfa := acos(clampf((L1 * L1 + D * D - L2 * L2) / (2.0 * L1 * D), -1.0, 1.0))
	var a1 := base + alfa if bool(z[4]) else base - alfa
	var a2 := _ang(w - (top + L1 * _dir(a1)))
	var r1 := a1 - a1r
	var r2 := a2 - a2r - r1
	return Vector3(r1, r2, a3 - _ang(cav - p2) - r1 - r2)


## CANIDE (husky, volpe): torace profondo, vita stretta, groppa, collo e muso lunghi, orecchie grandi, coda folta; le zampe
## sono quelle snodate di sempre (stessi nodi Corpo/Zampa_i/Z2_i/Z3_i, Testa, Coda), cosi' le mosse non cambiano
func _canide(p: Dictionary) -> void:
	var L := float(p.get("lung", 0.75))
	var H := float(p.get("alto", 0.45))
	var R := float(p.get("r", 0.13))
	var col := str(p.get("col", "pelle"))
	var col2 := str(p.get("col2", col))
	var dorso := str(p.get("dorso", ""))
	var mu := float(p.get("muso", 0.18))
	var collo := float(p.get("collo", 0.0))
	var sq := Vector2(0.86, 1.2)
	grp("Corpo", "", Vector3(0, H, 0))
	# tronco: groppa, vita rientrata, torace profondo, spalle
	var yp: Array = [H + R * 0.05, H + R * 0.02, H + R * 0.12, H - R * 0.1, H + R * 0.0]
	var zp: Array = [-L * 0.5, -L * 0.34, -L * 0.04, L * 0.22, L * 0.44]
	var rr: Array = [R * 0.5, R * 0.86, R * 0.7, R * 1.1, R * 0.88]
	var pts: Array = []
	for i in 5:
		pts.append(Vector3(j(0.01), float(yp[i]), float(zp[i])))
	P_(lo(pts, rr, 6, sq, [], true, rng.randf() * 0.4), col)
	if dorso != "":
		var pd: Array = []
		var rd: Array = [R * 0.5, R * 0.7, R * 0.62, R * 0.9, R * 0.78]
		for i in 5:
			pd.append(Vector3(0, float(yp[i]) + R * (0.3 if i != 3 else 0.22), float(zp[i])))
		P_(lo(pd, rd, 6, Vector2(0.92, 1.2)), dorso)
	# zampe
	var legs := [Vector3(-R * 0.55, 0, L * 0.34), Vector3(R * 0.55, 0, L * 0.34), Vector3(-R * 0.55, 0, -L * 0.34), Vector3(R * 0.55, 0, -L * 0.34)]
	for i in 4:
		var lp: Vector3 = legs[i]
		var top := Vector3(lp.x, H - R * 0.3, lp.z)
		var ft := Vector3(lp.x * 1.1 + j(0.02), 0.02, lp.z + j(0.03))
		_zampa_snodata(i, top, ft, R * 1.05, i < 2, col2)
	# coda
	var tp := Vector3(0, H + R * 0.1, -L * 0.5)
	grp("Coda", "Corpo", tp)
	var pc := str(p.get("punta_coda", col))
	match str(p.get("coda", "falce")):
		"falce":      # husky: a falce, arrotolata sul dorso
			P_(lo([tp, tp + Vector3(0, R * 0.3, -L * 0.1), tp + Vector3(0, R * 0.85, -L * 0.18), tp + Vector3(0, R * 1.45, -L * 0.18), tp + Vector3(0, R * 1.95, -L * 0.1)],
					[R * 0.3, R * 0.55, R * 0.52, R * 0.36, R * 0.05], 6), col)
		_:            # volpe: pennacchio che pende dietro, con la punta chiara
			P_(lo([tp, tp + Vector3(0, -R * 0.1, -L * 0.2), tp + Vector3(0, -R * 0.4, -L * 0.45)], [R * 0.36, R * 0.8, R * 0.76], 6), col)
			P_(lo([tp + Vector3(0, -R * 0.4, -L * 0.45), tp + Vector3(0, -R * 0.62, -L * 0.7)], [R * 0.76, 0.0], 6), pc)
	# testa e collo: la testa si porta alta e avanti
	grp("Testa", "Corpo", Vector3(0, H + R * 0.3, L * 0.5))
	var hc := Vector3(j(0.01), H + R * 0.78 + collo, L * 0.5 + R * 0.95)
	P_(lo([Vector3(0, H + R * 0.05, L * 0.34), Vector3(0, H + R * 0.4, L * 0.46), hc + Vector3(0, -R * 0.1, -R * 0.2)], [R * 0.95, R * 0.72, R * 0.58], 6, Vector2(0.9, 1.05)), col)
	P_(ball(R * 0.72, 6, 4), col, hc, Vector3(j(0.1), 0, j(0.1)), Vector3(0.92, 0.82, 1.1))
	P_(lo([hc + Vector3(0, -R * 0.02, R * 0.3), hc + Vector3(0, -R * 0.16, R * 0.3 + mu * 0.6), hc + Vector3(0, -R * 0.2, R * 0.3 + mu)], [R * 0.46, R * 0.34, R * 0.2], 5, Vector2(0.9, 0.78)), col)
	P_(ball(R * 0.13, 4, 2), "nero", hc + Vector3(0, -R * 0.16, R * 0.34 + mu), Vector3.ZERO, Vector3(1.0, 0.8, 0.9))
	var oc := str(p.get("occhi", "nero"))
	P_(ball(R * 0.11, 4, 2), oc, hc + Vector3(-R * 0.31, R * 0.14, R * 0.5))
	P_(ball(R * 0.11, 4, 2), oc, hc + Vector3(R * 0.31, R * 0.14, R * 0.5))
	for s in [-1.0, 1.0]:      # orecchie ritte, ampie alla base
		P_(lo([Vector3(0, 0, 0), Vector3(R * 0.06 * s, R * 0.5, -R * 0.1), Vector3(R * 0.12 * s, R * 1.15, -R * 0.22)], [R * 0.38, R * 0.26, 0.0], 3, Vector2(1, 0.45)), col,
				hc + Vector3(R * 0.38 * s, R * 0.42, -R * 0.08))
	if bool(p.get("denti", false)):
		for i in 2:
			P_(lo([Vector3(0, 0, 0), Vector3(0, -R * 0.2, 0)], [R * 0.06, 0.0], 3), "denti", hc + Vector3(-R * 0.08 + R * 0.16 * i, -R * 0.26, R * 0.3 + mu * 0.8))


## zampa a segmenti: Zampa_i (spalla/anca) > Z2_i (gomito/ginocchio) > Z3_i (polso/garretto).
## Davanti il gomito punta indietro; dietro il ginocchio punta avanti e il garretto e' alto e punta indietro, come nei canidi
func _zampa_snodata(i: int, top: Vector3, ft: Vector3, R: float, davanti: bool, col: String) -> void:
	var h := top.y - ft.y
	var x := top.x
	var z := top.z
	grp("Zampa_%d" % i, "Corpo", top)
	var p1: Vector3
	var p2: Vector3
	if davanti:
		p1 = Vector3(x, top.y - h * 0.46, z - R * 0.12)
		p2 = Vector3(x * 1.05, top.y - h * 0.86, z + R * 0.02)
	else:
		p1 = Vector3(x, top.y - h * 0.4, z + R * 0.4)
		p2 = Vector3(x * 1.05, top.y - h * 0.7, z - R * 0.25)
	var cav := Vector3(p2.x, ft.y + R * 0.12, p2.z + R * 0.05)
	var toe := Vector3(cav.x, 0.02, cav.z + R * 0.32)
	zampe_riposo[i] = [top, p1, p2, cav, davanti]
	P_(lo([top, p1], [R * 0.44, R * 0.3], 4), col)
	grp("Z2_%d" % i, "Zampa_%d" % i, p1)
	P_(lo([p1, p2], [R * 0.28, R * 0.19], 4), col)
	grp("Z3_%d" % i, "Z2_%d" % i, p2)
	P_(lo([p2, cav], [R * 0.19, R * 0.16], 4), col)
	P_(lo([cav, toe], [R * 0.2, R * 0.13], 4, Vector2(1.2, 0.8)), col)


## angolo di un segmento nel piano di lato: 0 = dritto in giu', positivo = l'estremo va indietro (come rotation.x)
static func _ang(v: Vector3) -> float:
	return atan2(-v.z, -v.y)


static func _dir(a: float) -> Vector3:
	return Vector3(0, -cos(a), -sin(a))


## passo delle zampe snodate: il cuscinetto sta fermo a terra mentre la zampa spinge (il corpo avanza) e si alza ad arco
## mentre torna avanti; gli angoli delle articolazioni li trova una cinematica inversa a due ossa (gomito indietro,
## ginocchio avanti), poi si salvano come chiavi normali, modificabili nell'editor. Restituisce anche le tracce del corpo.
func _passo_snodato(T: float, galoppo: bool, co: Vector3, H: float, passo := false) -> Array:
	var n := 16
	var appoggio := 0.32 if galoppo else 0.58          # parte del ciclo con la zampa a terra
	var falcata := H * (1.25 if galoppo else 0.62)
	var alza := H * (0.32 if galoppo else 0.18)
	# galoppo ruotato: posteriore sx, posteriore dx, anteriore dx, anteriore sx; trotto: diagonali insieme
	var sfasa: Array = [0.5, 0.6, 0.0, 0.08] if galoppo else [0.0, 0.5, 0.5, 0.0]
	if passo:      # al passo le zampe si posano una alla volta: posteriore e anteriore dello stesso lato, poi gli altri due
		sfasa = [0.25, 0.75, 0.0, 0.5]
		appoggio = 0.64
		falcata = H * 0.58
		alza = H * 0.13
	var corpo_pos: Array = []
	var corpo_rot: Array = []
	var chiavi := {}
	for q in n + 1:
		var f := float(q) / float(n)
		var t := f * T
		var su: float
		var beccheggio: float
		if galoppo:
			# in alto nelle due fasi in volo; muso su quando spingono le posteriori, giu' quando atterrano le anteriori
			su = H * 0.09 * (0.5 + 0.5 * cos(TAU * 2.0 * (f - 0.42)))
			beccheggio = -0.13 * cos(TAU * (f - 0.16))
		else:
			su = H * 0.03 * (0.5 + 0.5 * cos(TAU * 2.0 * (f - 0.25)))
			beccheggio = 0.02 * sin(TAU * f)
		var cpos := co + Vector3(0, su, 0)
		corpo_pos.append([t, cpos])
		corpo_rot.append([t, Vector3(beccheggio, 0, 0)])
		var inv := Basis(Vector3.RIGHT, beccheggio).inverse()
		for i: int in zampe_riposo:
			var z: Array = zampe_riposo[i]
			var top: Vector3 = z[0]
			var p1: Vector3 = z[1]
			var p2: Vector3 = z[2]
			var cav: Vector3 = z[3]
			var davanti: bool = z[4]
			var L1 := Vector2(p1.y - top.y, p1.z - top.z).length()
			var L2 := Vector2(p2.y - p1.y, p2.z - p1.z).length()
			var L3 := Vector2(cav.y - p2.y, cav.z - p2.z).length()
			var a1r := _ang(p1 - top)
			var a2r := _ang(p2 - p1)
			var a3r := _ang(cav - p2)
			var fase := fposmod(f - float(sfasa[i]), 1.0)
			var centro := cav.z + (H * 0.12 if galoppo and davanti else 0.0)
			var piede: Vector3
			var a3: float
			if fase < appoggio:
				var u := fase / appoggio
				piede = Vector3(cav.x, cav.y, centro + falcata * (0.5 - u))
				a3 = a3r + lerpf(-0.15, 0.4 if davanti else 0.3, u)
			else:
				var u := (fase - appoggio) / (1.0 - appoggio)
				var e := u * u * (3.0 - 2.0 * u)
				piede = Vector3(cav.x, cav.y + alza * sin(PI * u), centro + falcata * (e - 0.5))
				# in volo il polso davanti si ripiega all'indietro, il garretto meno
				a3 = a3r + lerpf(0.4 if davanti else 0.3, -0.15, e) + (1.3 if davanti else 0.45) * sin(PI * u)
			# nel sistema del corpo fermo (togli il balzo e il beccheggio)
			var pl := co + inv * (piede - cpos)
			var w := pl - L3 * _dir(a3)                       # dove deve stare polso/garretto
			var d := Vector2(w.y - top.y, w.z - top.z)
			var D := clampf(d.length(), absf(L1 - L2) + 0.001, L1 + L2 - 0.001)
			var base := _ang(Vector3(0, d.x, d.y))
			var alfa := acos(clampf((L1 * L1 + D * D - L2 * L2) / (2.0 * L1 * D), -1.0, 1.0))
			var a1 := base + alfa if davanti else base - alfa
			var gom := top + L1 * _dir(a1)
			var a2 := _ang(w - gom)
			var r1 := a1 - a1r
			var r2 := a2 - a2r - r1
			var r3 := a3 - a3r - r1 - r2
			for k in 3:
				var nome: String = ["Corpo/Zampa_%d" % i, "Corpo/Zampa_%d/Z2_%d" % [i, i], "Corpo/Zampa_%d/Z2_%d/Z3_%d" % [i, i, i]][k]
				if not chiavi.has(nome):
					chiavi[nome] = []
				(chiavi[nome] as Array).append([t, Vector3([r1, r2, r3][k], 0, 0)])
	var out: Array = [["Corpo:position", corpo_pos], ["Corpo:rotation", corpo_rot]]
	for nome: String in chiavi:
		out.append([nome + ":rotation", chiavi[nome]])
	return out


## zampe snodate ferme nella posa di riposo (per le animazioni che non le muovono)
func _zampe_a_riposo(lib: AnimationLibrary) -> void:
	for nm: StringName in lib.get_animation_list():
		var a := lib.get_animation(nm)
		for i: int in zampe_riposo:
			for nome: String in ["Corpo/Zampa_%d" % i, "Corpo/Zampa_%d/Z2_%d" % [i, i], "Corpo/Zampa_%d/Z2_%d/Z3_%d" % [i, i, i]]:
				var path := NodePath("Verso/" + nome + ":rotation")
				if a.find_track(path, Animation.TYPE_VALUE) >= 0:
					continue
				var ti := a.add_track(Animation.TYPE_VALUE)
				a.track_set_path(ti, path)
				a.track_insert_key(ti, 0.0, Vector3.ZERO)


func _mosse_quadrupede(lib: AnimationLibrary, p: Dictionary) -> void:
	var co := at("Corpo")
	var T := float(p.get("passo", 0.5))
	var H := float(p.get("alto", 0.45))
	var salta := bool(p.get("salta", false))
	anim(lib, "fermo", 1.8, true, [
		["Corpo:position", [[0.0, co], [0.9, co + Vector3(0, 0.015 * H / 0.45, 0)], [1.8, co]]],
		["Corpo/Testa:rotation", [[0.0, Vector3.ZERO], [0.5, Vector3(0.3, 0.3, 0)], [0.7, Vector3(0.35, 0.25, 0.1)], [1.2, Vector3(-0.1, -0.3, 0)], [1.8, Vector3.ZERO]]],
		["Corpo/Coda:rotation", [[0.0, Vector3(0, 0.3, 0)], [0.9, Vector3(0, -0.3, 0)], [1.8, Vector3(0, 0.3, 0)]]],
	])
	var tr: Array = [["Corpo/Coda:rotation", [[0.0, Vector3(0.2, 0.4, 0)], [T / 2.0, Vector3(0.2, -0.4, 0)], [T, Vector3(0.2, 0.4, 0)]]],
		["Corpo/Testa:rotation", [[0.0, Vector3(0.06, 0, 0)], [T / 2.0, Vector3(-0.06, 0, 0)], [T, Vector3(0.06, 0, 0)]]]]
	if salta and not zampe_riposo.is_empty():      # il balzo del coniglio: le posteriori spingono distese, in volo si raccolgono, atterrano le anteriori
		tr.append(["Corpo:position", [[0.0, co + Vector3(0, -H * 0.12, 0)], [T * 0.2, co + Vector3(0, H * 0.35, 0)], [T * 0.45, co + Vector3(0, H * 0.85, 0)], [T * 0.72, co + Vector3(0, H * 0.12, 0)], [T, co + Vector3(0, -H * 0.12, 0)]]])
		tr.append(["Corpo:rotation", [[0.0, Vector3(0.05, 0, 0)], [T * 0.2, Vector3(-0.32, 0, 0)], [T * 0.45, Vector3(0.0, 0, 0)], [T * 0.72, Vector3(0.30, 0, 0)], [T, Vector3(0.05, 0, 0)]]])
		for i in 4:
			var pose: Array = [[0.1, -0.3, 0.2], [-0.5, -0.9, 0.6], [-0.9, -0.5, 0.3], [-0.45, 0.1, 0.0]] if i < 2 else [[-0.6, 0.7, -0.4], [0.9, -0.5, 0.4], [0.5, 0.5, -0.2], [-0.7, 0.8, -0.3]]
			for k in 3:
				var ch: Array = []
				for q in 5:
					ch.append([T * float([0.0, 0.2, 0.45, 0.72, 1.0][q]), Vector3(float(pose[q % 4][k]), 0, 0)])
				tr.append([["Corpo/Zampa_%d", "Corpo/Zampa_%d/Z2_%d", "Corpo/Zampa_%d/Z2_%d/Z3_%d"][k] % ([[i], [i, i], [i, i, i]][k]) + ":rotation", ch])
	elif salta:
		tr.append(["Corpo:position", [[0.0, co], [T * 0.4, co + Vector3(0, H * 0.9, 0)], [T * 0.8, co], [T, co]]])
		tr.append(["Corpo:rotation", [[0.0, Vector3(-0.2, 0, 0)], [T * 0.4, Vector3(0.0, 0, 0)], [T * 0.8, Vector3(0.25, 0, 0)], [T, Vector3(-0.2, 0, 0)]]])
		for i in 4:
			var s := 1.0 if i < 2 else -1.0
			tr.append(["Corpo/Zampa_%d:rotation" % i, [[0.0, Vector3(0.4 * s, 0, 0)], [T * 0.4, Vector3(-0.7 * s, 0, 0)], [T * 0.8, Vector3(0.3 * s, 0, 0)], [T, Vector3(0.4 * s, 0, 0)]]])
	elif not zampe_riposo.is_empty():
		tr.append_array(_passo_snodato(T, false, co, H, bool(p.get("al_passo", false))))      # trotto (o passo), con il corpo che segue le zampe
	else:
		tr.append(["Corpo:position", [[0.0, co], [T / 4.0, co + Vector3(0, H * 0.08, 0)], [T / 2.0, co], [T * 0.75, co + Vector3(0, H * 0.08, 0)], [T, co]]])
		tr.append(["Corpo:rotation", [[0.0, Vector3(0.05, 0, 0.04)], [T / 2.0, Vector3(-0.05, 0, -0.04)], [T, Vector3(0.05, 0, 0.04)]]])
		for i in 4:
			var s := 1.0 if i in [0, 3] else -1.0
			tr.append(["Corpo/Zampa_%d:rotation" % i, [[0.0, Vector3(0.55 * s, 0, 0)], [T / 2.0, Vector3(-0.55 * s, 0, 0)], [T, Vector3(0.55 * s, 0, 0)]]])
	anim(lib, "cammina", T, true, tr)
	if not zampe_riposo.is_empty() and not salta:      # quanta strada fa al secondo: il gioco ci regola la velocita' delle zampe
		lib.get_animation("cammina").set_meta("velocita", H * 0.58 / (0.64 * T) if bool(p.get("al_passo", false)) else H * 0.62 / (0.58 * T))
	if bool(p.get("bruca", false)):      # sta a testa bassa, ogni tanto la rialza e guarda attorno
		lib.remove_animation("fermo")
		anim(lib, "fermo", 7.0, true, [
			["Corpo:position", [[0.0, co], [3.5, co + Vector3(0, 0.01, 0)], [7.0, co]]],
			["Corpo:rotation", [[0.0, Vector3(0.05, 0, 0)], [3.6, Vector3(0.05, 0, 0)], [4.2, Vector3.ZERO], [6.3, Vector3.ZERO], [7.0, Vector3(0.05, 0, 0)]]],
			["Corpo/Testa:rotation", [[0.0, Vector3(1.25, 0, 0)], [0.8, Vector3(1.12, 0.12, 0)], [1.6, Vector3(1.28, 0.05, 0)], [2.5, Vector3(1.14, -0.14, 0)], [3.6, Vector3(1.25, 0, 0)], [4.2, Vector3(-0.05, 0, 0)], [4.8, Vector3(-0.05, 0.5, 0)], [5.6, Vector3(-0.02, -0.4, 0)], [6.3, Vector3.ZERO], [7.0, Vector3(1.25, 0, 0)]]],
			["Corpo/Coda:rotation", [[0.0, Vector3.ZERO], [1.2, Vector3.ZERO], [1.3, Vector3(0, 0.6, 0)], [1.45, Vector3(0, -0.6, 0)], [1.6, Vector3.ZERO], [7.0, Vector3.ZERO]]],
		])
	if not zampe_riposo.is_empty() and not salta:
		# galoppo: balzo e beccheggio del corpo calcolati insieme alle zampe; testa e coda seguono
		var G := 0.42
		var tg: Array = _passo_snodato(G, true, co, H)
		tg.append(["Corpo/Testa:rotation", [[0.0, Vector3(0.12, 0, 0)], [G * 0.16, Vector3(0.2, 0, 0)], [G * 0.66, Vector3(-0.12, 0, 0)], [G, Vector3(0.12, 0, 0)]]])
		var coda_g: Array = [[0.0, Vector3(-0.35, 0.08, 0)], [G * 0.5, Vector3(-0.6, -0.08, 0)], [G, Vector3(-0.35, 0.08, 0)]] if p.has("scolpito") else [[0.0, Vector3(0.45, 0.08, 0)], [G * 0.5, Vector3(0.25, -0.08, 0)], [G, Vector3(0.45, 0.08, 0)]];
		tg.append(["Corpo/Coda:rotation", coda_g])
		anim(lib, "corre", G, true, tg)
		lib.get_animation("corre").set_meta("velocita", H * 1.25 / (0.32 * G))
	if bool(p.get("scolpito", false)):
		_mosse_husky(lib, co)
	anim(lib, "attacco", 0.6, false, [
		["Corpo:position", [[0.0, co], [0.2, co + Vector3(0, 0.03, -0.08)], [0.3, co + Vector3(0, -0.02, 0.22)], [0.6, co]]],
		["Corpo:rotation", [[0.0, Vector3.ZERO], [0.2, Vector3(-0.2, 0, 0)], [0.3, Vector3(0.15, 0, 0)], [0.6, Vector3.ZERO]]],
		["Corpo/Testa:rotation", [[0.0, Vector3.ZERO], [0.2, Vector3(-0.35, 0, 0)], [0.3, Vector3(0.4, 0, 0.1)], [0.6, Vector3.ZERO]]],
	])
	if not zampe_riposo.is_empty():
		_zampe_a_riposo(lib)      # da fermo le zampe tornano dritte: senza, restano nella posa dell'ultimo passo


# ------------------------------------------------------------------ uccello (corvo in volo, uccellino a terra)
func _uccello(p: Dictionary) -> void:
	var s := float(p.get("s", 1.0))
	var vola := bool(p.get("vola", false))
	var col := str(p.get("col", "corvo"))
	var y := 0.85 if vola else 0.16 * s
	if vola:
		grp("Ombra", "", Vector3.ZERO)
		P_(ball(0.2 * s, 6, 2), "gomma", Vector3(0, 0.005, 0), Vector3.ZERO, Vector3(1.4, 0.02, 0.8))
	grp("Corpo", "", Vector3(0, y, 0))
	if not vola:
		for k in [-1.0, 1.0]:
			P_(lo([Vector3(0.04 * s * k, y - 0.06 * s, 0), Vector3(0.05 * s * k, 0.0, 0.02 * s)], [0.012, 0.01], 3), "oro")
	P_(ball(0.13 * s, 5, 3), col, Vector3(0, y, 0), Vector3(0.3, 0, j(0.2)), Vector3(0.9, 0.85, 1.4))
	P_(lo([Vector3(0, y + 0.02 * s, -0.15 * s), Vector3(j(0.02), y + 0.06 * s, -0.35 * s)], [0.07 * s, 0.1 * s], 3, Vector2(1, 0.2), [], true), col)
	grp("Testa", "Corpo", Vector3(0, y + 0.08 * s, 0.12 * s))
	var hc := Vector3(j(0.01), y + 0.14 * s, 0.17 * s)
	P_(ball(0.085 * s, 5, 3), col, hc)
	P_(lo([hc + Vector3(0, 0, 0.06 * s), hc + Vector3(0, -0.02 * s, 0.18 * s)], [0.03 * s, 0.0], 4), "oro")
	var oc := str(p.get("occhi", "nero"))
	P_(ball(0.02 * s, 4, 2), oc, hc + Vector3(-0.05 * s, 0.02 * s, 0.05 * s))
	P_(ball(0.014 * s, 4, 2), oc, hc + Vector3(0.05 * s, 0.025 * s, 0.05 * s))
	for k in [-1.0, 1.0]:
		var nm := "Ala_" + ("sx" if k < 0 else "dx")
		var root := Vector3(0.08 * s * k, y + 0.04 * s, 0)
		grp(nm, "Corpo", root)
		var ln := (0.5 if vola else 0.25) * s * (1.0 if k > 0 else 1.12)
		P_(lo([root, root + Vector3(ln * 0.5 * k, 0.05 * s, -0.05 * s), root + Vector3(ln * k, -0.02 * s, -0.15 * s)], [0.08 * s, 0.07 * s, 0.0], 3, Vector2(1, 0.15)), col)


func _mosse_uccello(lib: AnimationLibrary, p: Dictionary) -> void:
	var co := at("Corpo")
	var vola := bool(p.get("vola", false))
	var s := float(p.get("s", 1.0))
	if vola:
		anim(lib, "fermo", 0.5, true, [
			["Corpo/Ala_sx:rotation", [[0.0, Vector3(0, 0, -0.6)], [0.25, Vector3(0, 0, 0.6)], [0.5, Vector3(0, 0, -0.6)]]],
			["Corpo/Ala_dx:rotation", [[0.0, Vector3(0, 0, 0.6)], [0.25, Vector3(0, 0, -0.6)], [0.5, Vector3(0, 0, 0.6)]]],
			["Corpo:position", [[0.0, co + Vector3(0, -0.04, 0)], [0.25, co + Vector3(0, 0.05, 0)], [0.5, co + Vector3(0, -0.04, 0)]]],
			["Ombra:scale", [[0.0, Vector3.ONE], [0.25, Vector3(0.85, 1, 0.85)], [0.5, Vector3.ONE]]],
		])
		anim(lib, "cammina", 0.36, true, [
			["Corpo/Ala_sx:rotation", [[0.0, Vector3(0, 0, -0.8)], [0.18, Vector3(0, 0, 0.7)], [0.36, Vector3(0, 0, -0.8)]]],
			["Corpo/Ala_dx:rotation", [[0.0, Vector3(0, 0, 0.8)], [0.18, Vector3(0, 0, -0.7)], [0.36, Vector3(0, 0, 0.8)]]],
			["Corpo:rotation", [[0.0, Vector3(0.2, 0, 0.12)], [0.18, Vector3(0.2, 0, -0.12)], [0.36, Vector3(0.2, 0, 0.12)]]],
			["Corpo:position", [[0.0, co], [0.18, co + Vector3(0, 0.06, 0)], [0.36, co]]],
		])
		anim(lib, "attacco", 0.6, false, [
			["Corpo:position", [[0.0, co], [0.2, co + Vector3(0, 0.15, -0.1)], [0.35, co + Vector3(0, -0.35, 0.35)], [0.6, co]]],
			["Corpo/Ala_sx:rotation", [[0.0, Vector3.ZERO], [0.2, Vector3(0, 0, 0.8)], [0.35, Vector3(0, 0, -1.0)], [0.6, Vector3.ZERO]]],
			["Corpo/Ala_dx:rotation", [[0.0, Vector3.ZERO], [0.2, Vector3(0, 0, -0.8)], [0.35, Vector3(0, 0, 1.0)], [0.6, Vector3.ZERO]]],
			["Corpo/Testa:rotation", [[0.0, Vector3.ZERO], [0.35, Vector3(0.6, 0, 0)], [0.6, Vector3.ZERO]]],
		])
		return
	anim(lib, "fermo", 1.6, true, [
		["Corpo/Testa:rotation", [[0.0, Vector3.ZERO], [0.3, Vector3(0.7, 0, 0)], [0.4, Vector3(0.1, 0, 0)], [0.9, Vector3(0, 0.6, 0.2)], [1.2, Vector3(0, -0.5, 0)], [1.6, Vector3.ZERO]]],
		["Corpo/Ala_sx:rotation", [[0.0, Vector3.ZERO], [1.3, Vector3(0, 0, 0.3)], [1.4, Vector3.ZERO], [1.6, Vector3.ZERO]]],
	])
	anim(lib, "cammina", 0.3, true, [
		["Corpo:position", [[0.0, co], [0.12, co + Vector3(0, 0.07 * s, 0)], [0.24, co], [0.3, co]]],
		["Corpo/Ala_sx:rotation", [[0.0, Vector3.ZERO], [0.12, Vector3(0, 0, 0.5)], [0.24, Vector3.ZERO]]],
		["Corpo/Ala_dx:rotation", [[0.0, Vector3.ZERO], [0.12, Vector3(0, 0, -0.5)], [0.24, Vector3.ZERO]]],
	])
	anim(lib, "attacco", 0.4, false, [
		["Corpo/Testa:rotation", [[0.0, Vector3.ZERO], [0.1, Vector3(-0.4, 0, 0)], [0.2, Vector3(0.8, 0, 0)], [0.4, Vector3.ZERO]]],
	])


# ------------------------------------------------------------------ ragno
func _ragno(p: Dictionary) -> void:
	var s := float(p.get("s", 1.0))
	var col := str(p.get("col", "ragno"))
	var y := 0.28 * s
	grp("Corpo", "", Vector3(0, y, 0))
	P_(ball(0.16 * s, 5, 3), col, Vector3(0, y, 0.08 * s), Vector3(0, 0, j(0.2)), Vector3(1, 0.75, 1.1))
	P_(ball(0.27 * s, 6, 4), col, Vector3(j(0.02), y + 0.08 * s, -0.3 * s), Vector3(0.3, 0, j(0.2)), Vector3(1, 0.85, 1.2))
	P_(lo([Vector3(0, y + 0.3 * s, -0.33 * s), Vector3(0.02, y + 0.33 * s, -0.25 * s)], [0.07 * s, 0.0], 3, Vector2(1, 0.2)), "rosso")
	P_(lo([Vector3(0, y + 0.3 * s, -0.36 * s), Vector3(0.0, y + 0.33 * s, -0.42 * s)], [0.06 * s, 0.0], 3, Vector2(1, 0.2)), "rosso")
	var eyes := [[-0.05, 0.05, 0.03], [0.05, 0.06, 0.025], [-0.09, 0.02, 0.018], [0.09, 0.03, 0.02], [-0.02, 0.08, 0.015], [0.03, 0.09, 0.012]]
	for e: Array in eyes:
		P_(ball(float(e[2]) * s, 4, 2), "occhi_m", Vector3(float(e[0]) * s, y + float(e[1]) * s, 0.22 * s))
	for k in [-1.0, 1.0]:
		P_(lo([Vector3(0, 0, 0), Vector3(0.0, -0.08 * s, 0.03 * s)], [0.025 * s, 0.0], 3), "denti", Vector3(0.04 * s * k, y - 0.06 * s, 0.22 * s))
	for i in 8:
		var k := -1.0 if i < 4 else 1.0
		var r := i % 4
		var top := Vector3(0.1 * s * k, y, (0.15 - 0.07 * r) * s)
		var kn := top + Vector3(0.22 * s * k, 0.2 * s + j(0.03), (0.12 - 0.1 * r) * s)
		var ft := Vector3((0.45 + j(0.04)) * s * k, 0.0, (0.35 - 0.24 * r + j(0.04)) * s)
		grp("Zampa_%d" % i, "Corpo", top)
		P_(lo([top, kn, ft], [0.03 * s, 0.025 * s, 0.01 * s], 3), col)


func _mosse_ragno(lib: AnimationLibrary, _p: Dictionary) -> void:
	var co := at("Corpo")
	var fm: Array = [["Corpo:position", [[0.0, co], [0.6, co + Vector3(0, -0.02, 0)], [1.2, co]]]]
	for i in [0, 4]:
		fm.append(["Corpo/Zampa_%d:rotation" % i, [[0.0, Vector3.ZERO], [0.3, Vector3(-0.4, 0, 0)], [0.5, Vector3.ZERO], [1.2, Vector3.ZERO]]])
	anim(lib, "fermo", 1.2, true, fm)
	var tr: Array = [["Corpo:position", [[0.0, co], [0.1, co + Vector3(0, 0.025, 0)], [0.2, co], [0.3, co + Vector3(0, 0.025, 0)], [0.4, co]]]]
	for i in 8:
		var sg := 1.0 if (i + int(i >= 4)) % 2 == 0 else -1.0
		tr.append(["Corpo/Zampa_%d:rotation" % i, [[0.0, Vector3(0, 0.35 * sg, 0.15 * sg)], [0.2, Vector3(0, -0.35 * sg, -0.15 * sg)], [0.4, Vector3(0, 0.35 * sg, 0.15 * sg)]]])
	anim(lib, "cammina", 0.4, true, tr)
	var at_: Array = [["Corpo:rotation", [[0.0, Vector3.ZERO], [0.25, Vector3(-0.55, 0, 0)], [0.4, Vector3(0.2, 0, 0)], [0.7, Vector3.ZERO]]],
		["Corpo:position", [[0.0, co], [0.25, co + Vector3(0, 0.08, -0.05)], [0.4, co + Vector3(0, 0, 0.25)], [0.7, co]]]]
	for i in [0, 4]:
		at_.append(["Corpo/Zampa_%d:rotation" % i, [[0.0, Vector3.ZERO], [0.25, Vector3(-1.0, 0, 0)], [0.4, Vector3(0.3, 0, 0)], [0.7, Vector3.ZERO]]])
	anim(lib, "attacco", 0.7, false, at_)


# ------------------------------------------------------------------ rospo / rana
func _rospo(p: Dictionary) -> void:
	var s := float(p.get("s", 1.0))
	var col := str(p.get("col", "rospo"))
	grp("Corpo", "", Vector3(0, 0.05 * s, 0))
	P_(ball(0.38 * s, 6, 4), col, Vector3(0, 0.3 * s, -0.05 * s), Vector3(0.25, 0, j(0.15)), Vector3(1.15, 0.75, 1.0))
	for i in 5:
		P_(ball(0.05 * s, 4, 2), col + "_s" if has_col(col + "_s") else col, Vector3(j(0.25) * s, 0.5 * s + j(0.04) * s, -0.15 * s + j(0.15) * s), Vector3.ZERO, Vector3(1, 0.5, 1))
	for k in [-1.0, 1.0]:
		var e := Vector3(0.17 * s * k, 0.55 * s, 0.17 * s)
		P_(ball(0.09 * s * (1.0 if k < 0 else 0.8), 5, 3), col, e)
		P_(ball(0.05 * s * (1.0 if k < 0 else 0.75), 4, 2), "occhi", e + Vector3(0, 0.03 * s, 0.05 * s))
		P_(lo([Vector3(0.2 * s * k, 0.2 * s, 0.15 * s), Vector3(0.27 * s * k, 0.05 * s, 0.25 * s), Vector3(0.3 * s * k, 0.0, 0.3 * s)], [0.06 * s, 0.05 * s, 0.03 * s], 3), col)
	for k in [-1.0, 1.0]:
		grp("Zampa_" + ("sx" if k < 0 else "dx"), "Corpo", Vector3(0.3 * s * k, 0.2 * s, -0.25 * s))
		P_(lo([Vector3(0.3 * s * k, 0.2 * s, -0.25 * s), Vector3(0.42 * s * k, 0.12 * s, -0.05 * s), Vector3(0.38 * s * k, 0.0, -0.32 * s)], [0.1 * s, 0.07 * s, 0.04 * s], 3), col)
	grp("Mascella", "Corpo", Vector3(0, 0.25 * s, 0.05 * s))
	P_(ball(0.3 * s, 6, 3), col + "_s" if has_col(col + "_s") else col, Vector3(0, 0.2 * s, 0.1 * s), Vector3(0.1, 0, 0), Vector3(1.1, 0.35, 0.95))
	P_(box(Vector3(0.5 * s, 0.02, 0.02)), "nero", Vector3(0, 0.27 * s, 0.38 * s), Vector3(0, 0, j(0.15)))


func _mosse_rospo(lib: AnimationLibrary, p: Dictionary) -> void:
	var s := float(p.get("s", 1.0))
	var co := at("Corpo")
	anim(lib, "fermo", 1.4, true, [
		["Corpo:scale", [[0.0, Vector3.ONE], [0.7, Vector3(1.04, 0.95, 1.04)], [1.4, Vector3.ONE]]],
		["Corpo/Mascella:scale", [[0.0, Vector3.ONE], [0.35, Vector3(1.2, 1.6, 1.2)], [0.7, Vector3.ONE], [1.4, Vector3.ONE]]],
	])
	anim(lib, "cammina", 0.6, true, [
		["Corpo:position", [[0.0, co], [0.2, co + Vector3(0, 0.35 * s, 0)], [0.4, co], [0.6, co]]],
		["Corpo:rotation", [[0.0, Vector3(0.1, 0, 0)], [0.2, Vector3(-0.25, 0, 0)], [0.4, Vector3(0.15, 0, 0)], [0.6, Vector3(0.1, 0, 0)]]],
		["Corpo/Zampa_sx:rotation", [[0.0, Vector3.ZERO], [0.2, Vector3(0.9, 0, 0)], [0.4, Vector3.ZERO]]],
		["Corpo/Zampa_dx:rotation", [[0.0, Vector3.ZERO], [0.2, Vector3(0.9, 0, 0)], [0.4, Vector3.ZERO]]],
	])
	anim(lib, "attacco", 0.6, false, [
		["Corpo:position", [[0.0, co], [0.2, co + Vector3(0, -0.04, -0.05)], [0.32, co + Vector3(0, 0.15 * s, 0.35 * s)], [0.6, co]]],
		["Corpo/Mascella:rotation", [[0.0, Vector3.ZERO], [0.3, Vector3(0.6, 0, 0)], [0.45, Vector3.ZERO]]],
	])


# ------------------------------------------------------------------ fuoco fatuo
func _fuoco(p: Dictionary) -> void:
	var s := float(p.get("s", 1.0))
	var y := 0.75
	grp("Ombra", "", Vector3.ZERO)
	P_(ball(0.18 * s, 6, 2), "gomma", Vector3(0, 0.005, 0), Vector3.ZERO, Vector3(1.2, 0.02, 1.2))
	grp("Corpo", "", Vector3(0, y, 0))
	P_(ball(0.17 * s, 5, 3), "ghiaccio", Vector3(0, y, 0), Vector3(0, 0, j(0.2)))
	for i in 5:
		var a := TAU * i / 5.0 + rng.randf()
		var b := Vector3(cos(a) * 0.08 * s, y + 0.05 * s, sin(a) * 0.08 * s)
		P_(lo([b, b + Vector3(cos(a) * 0.08 * s, 0.18 * s, sin(a) * 0.06 * s), b + Vector3(j(0.05), (0.32 + rng.randf() * 0.2) * s, j(0.05))], [0.07 * s, 0.045 * s, 0.0], 4), "ghiaccio")
	P_(ball(0.08 * s, 4, 2), "occhi", Vector3(0, y, 0.06 * s))
	P_(ball(0.035 * s, 4, 2), "nero", Vector3(-0.06 * s, y + 0.06 * s, 0.15 * s))
	P_(ball(0.025 * s, 4, 2), "nero", Vector3(0.06 * s, y + 0.07 * s, 0.15 * s))


# ------------------------------------------------------------------ oggetti
## il libro (quello del rituale): copertina di cuoio storta, pagine, angoli di metallo, il sigillo a campana, due cinghie.
## x = larghezza (dorso a -x), z = lunghezza, y in su; "s" lo ingrandisce, "spessore" quante pagine
func _libro(p: Dictionary) -> void:
	var s := float(p.get("s", 1.0))
	var sp := float(p.get("spessore", 1.0))
	var cop := str(p.get("col", "cuoio"))
	var carta := str(p.get("carta", "carta"))
	var oro := str(p.get("sigillo", "oro"))
	var hp := 0.13 * sp
	grp("Corpo", "", Vector3.ZERO)
	P_(box(Vector3(0.56, 0.05, 0.72) * s), cop + "_s" if has_col(cop + "_s") else cop, Vector3(0, 0.025, 0) * s, Vector3(j(0.02), j(0.05), j(0.02)))
	P_(box(Vector3(0.5, hp, 0.66) * s), carta, Vector3(0.02, 0.05 + hp * 0.5, 0) * s, Vector3(j(0.03), j(0.06), j(0.03)))
	var top := 0.075 + hp
	P_(box(Vector3(0.57, 0.05, 0.73) * s), cop, Vector3(-0.01, top, 0.01) * s, Vector3(j(0.04), j(0.07), j(0.05)))
	P_(box(Vector3(0.07, top + 0.04, 0.73) * s), cop, Vector3(-0.28, (top + 0.04) * 0.5, 0) * s, Vector3(0, j(0.05), j(0.06)))
	for cx: float in [-0.22, 0.22]:
		for cz: float in [-0.3, 0.3]:
			P_(box(Vector3(0.12, 0.03, 0.12) * s), "metallo", Vector3(cx + j(0.015), top + 0.03, cz + j(0.015)) * s, Vector3(0, j(0.3), 0))
	# il sigillo a campana, schiacciato sulla copertina: corona, spalle, bocca larga, batacchio
	var bell := [[0.13, 0.05, 0.045], [0.07, 0.1, 0.07], [-0.0, 0.14, 0.09], [-0.07, 0.2, 0.06], [-0.12, 0.06, 0.04]]
	for row: Array in bell:
		P_(box(Vector3(float(row[1]), 0.025, float(row[2])) * s), oro, Vector3(j(0.01), top + 0.035, float(row[0])) * s, Vector3(0, j(0.12), 0))
	for zz: float in [-0.14, 0.2]:
		P_(box(Vector3(0.2, 0.025, 0.06) * s), "nero", Vector3(0.21, top + 0.03, zz) * s, Vector3(0, j(0.15), j(0.05)))


func _mosse_libro(lib: AnimationLibrary, _p: Dictionary) -> void:
	var co := at("Corpo")
	for nm in ["fermo", "cammina", "attacco"]:
		anim(lib, nm, 1.0, nm != "attacco", [["Corpo:position", [[0.0, co], [1.0, co]]]])


func _mosse_fuoco(lib: AnimationLibrary, _p: Dictionary) -> void:
	var co := at("Corpo")
	anim(lib, "fermo", 0.8, true, [
		["Corpo:position", [[0.0, co], [0.4, co + Vector3(0, 0.12, 0)], [0.8, co]]],
		["Corpo:scale", [[0.0, Vector3.ONE], [0.2, Vector3(0.9, 1.15, 0.9)], [0.4, Vector3(1.05, 0.92, 1.05)], [0.6, Vector3(0.95, 1.1, 0.95)], [0.8, Vector3.ONE]]],
		["Corpo:rotation", [[0.0, Vector3.ZERO], [0.4, Vector3(0, 0.6, 0.1)], [0.8, Vector3.ZERO]]],
	])
	anim(lib, "cammina", 0.5, true, [
		["Corpo:position", [[0.0, co], [0.25, co + Vector3(0, 0.08, 0)], [0.5, co]]],
		["Corpo:rotation", [[0.0, Vector3(0.35, 0, 0.1)], [0.25, Vector3(0.35, 0, -0.1)], [0.5, Vector3(0.35, 0, 0.1)]]],
		["Corpo:scale", [[0.0, Vector3.ONE], [0.25, Vector3(0.9, 1.15, 0.9)], [0.5, Vector3.ONE]]],
	])
	anim(lib, "attacco", 0.5, false, [
		["Corpo:scale", [[0.0, Vector3.ONE], [0.2, Vector3(1.5, 1.5, 1.5)], [0.5, Vector3.ONE]]],
		["Corpo:position", [[0.0, co], [0.2, co + Vector3(0, 0, 0.3)], [0.5, co]]],
	])
