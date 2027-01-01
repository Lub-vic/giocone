class_name CineSet
extends Node
## IL SET DI OGNI CUTSCENE. Vale per tutte senza toccarne la regia (che resta nelle scene, da ritoccare in Godot): si aggancia
## da solo quando una scena con l'AnimationPlayer "Regia" entra nel mondo (w3d_skin.gd) e pensa a tre cose:
##  - i movimenti: le tracce in linea retta diventano curve morbide che non superano mai i valori scritti;
##  - il pavimento: cio' che scenderebbe sotto i piedi di una figura (vesti, mantelli, ginocchia) si posa e si allarga a terra;
##  - la strada: pali, alberi e barili sul cammino degli attori non ci sono finche' dura la scena.
## Con CineSet.misura = true (cine_sonda.gd) conta anche cio' che si attraversa.

const PASSO := 1.0 / 30.0
const TOGLIBILI := ["tree", "bush", "veg", "lamp", "barrel", "crate", "hay", "scarecrow", "sign", "woodpile", "log", "pyre", "cart", "thing", "fence", "rock", "grave"]
const CORPO := 0.55           # raggio di chi cammina, in celle

static var misura := false

var scena: Node
var sk: W3DSkin
var figure: Array = []        # [radice, [mesh], ultima posizione]
var tolti := {}               # chiave -> blocco
var _regia: AnimationPlayer
var _cammini: Array = []      # Vector2 nel mondo (celle)
var _conta := {}
var _n := 0
var _tracciati := false
var _visti := {}
var _vesti: Array = []        # [figura, verso, corpo, pezzi, altezza della vita, la vita nel corpo]
static var _riposo := {}


static func su(n: Node, skin: W3DSkin) -> void:
	var regia := n.get_node_or_null("Regia") as AnimationPlayer
	if regia == null or n.has_meta("cine_set"):
		return
	n.set_meta("cine_set", true)
	for a: StringName in regia.get_animation_list():
		_ammorbidisci(regia.get_animation(a))
	var s := CineSet.new()
	s.name = "CineSet"
	s.scena = n
	s.sk = skin
	s._regia = regia
	n.add_child.call_deferred(s)


# ------------------------------------------------------------------ movimenti
## curva monotona (Fritsch-Carlson): passa per ogni chiave, si ferma dove la regia si ferma, non va mai oltre
static func _ammorbidisci(an: Animation) -> void:
	if an.has_meta("morbida"):
		return
	an.set_meta("morbida", true)
	for i in an.get_track_count():
		if an.track_get_type(i) != Animation.TYPE_VALUE or an.track_get_interpolation_type(i) != Animation.INTERPOLATION_LINEAR \
				or an.value_track_get_update_mode(i) != Animation.UPDATE_CONTINUOUS:
			continue
		var n := an.track_get_key_count(i)
		if n < 2 or n > 400:
			continue
		var v0: Variant = an.track_get_key_value(i, 0)
		if not (v0 is Vector3 or v0 is float):
			continue
		var te := PackedFloat32Array()
		var va: Array = []
		var dritta := true
		for k in n:
			te.append(an.track_get_key_time(i, k))
			va.append(an.track_get_key_value(i, k))
			dritta = dritta and is_equal_approx(an.track_get_key_transition(i, k), 1.0)
			if typeof(va[k]) != typeof(v0):
				dritta = false
		if not dritta:      # chi l'ha scritta ha gia' scelto le sue curve
			continue
		var pend: Array = []      # pendenza in ogni chiave
		for k in n:
			if k == 0 or k == n - 1:
				pend.append(v0 * 0.0)      # si parte e ci si ferma da fermi
				continue
			var a: Variant = (va[k] - va[k - 1]) / maxf(te[k] - te[k - 1], 0.0001)
			var b: Variant = (va[k + 1] - va[k]) / maxf(te[k + 1] - te[k], 0.0001)
			pend.append(Vector3(_media(a.x, b.x), _media(a.y, b.y), _media(a.z, b.z)) if v0 is Vector3 else _media(a, b))
		var nt := PackedFloat32Array()
		var nv: Array = []
		for k in n - 1:
			var h := te[k + 1] - te[k]
			nt.append(te[k])
			nv.append(va[k])
			if h < PASSO * 2.0 or va[k] == va[k + 1]:      # un taglio, o una posa ferma
				continue
			var m := int(h / PASSO)
			for q in range(1, m):
				var u := float(q) / m
				var u2 := u * u
				var u3 := u2 * u
				nt.append(te[k] + h * u)
				nv.append(va[k] * (2.0 * u3 - 3.0 * u2 + 1.0) + pend[k] * (h * (u3 - 2.0 * u2 + u)) + va[k + 1] * (3.0 * u2 - 2.0 * u3) + pend[k + 1] * (h * (u3 - u2)))
		nt.append(te[n - 1])
		nv.append(va[n - 1])
		var uno := PackedFloat32Array()
		uno.resize(nt.size())
		uno.fill(1.0)
		an.set("tracks/%d/keys" % i, {"times": nt, "transitions": uno, "update": 0, "values": nv})


static func _media(a: float, b: float) -> float:
	return 0.0 if a * b <= 0.0 else 2.0 * a * b / (a + b)


# ------------------------------------------------------------------ in scena
func _ready() -> void:
	process_priority = 1100      # dopo la regia e dopo il motore del mondo
	for v: Node in scena.find_children("Verso", "Node3D", true, false):
		var r := v.get_parent() as Node3D
		if r == null or not v.has_node("Corpo"):
			continue
		figure.append([r, v.find_children("*", "MeshInstance3D", true, false), Vector3.INF])
		_veste(r, v as Node3D)

## chi porta una veste fino a terra: la stoffa si piega sulle gambe quando il bacino scende (disegno.gdshader, "gin")
func _veste(r: Node3D, v: Node3D) -> void:
	var corpo := v.get_node("Corpo") as Node3D
	var via := r.scene_file_path
	if via == "" or corpo.get_node_or_null("Testa") == null:
		return
	if not _riposo.has(via):      # in piedi com'e' nella sua scena: qui la regia l'ha gia' mossa
		var q := (load(via) as PackedScene).instantiate()
		var co := q.get_node("Verso/Corpo") as Node3D
		_riposo[via] = [co.position, (co.get_node("Testa") as Node3D).position]
		q.free()
	var c0: Vector3 = _riposo[via][0]
	var vita: float = (c0.y + (_riposo[via][1] as Vector3).y) * 0.56
	var pezzi: Array = []
	var orlo := 9.0
	for mi: MeshInstance3D in corpo.find_children("*", "MeshInstance3D", true, false):
		var su := mi.get_parent()
		if su != corpo and not (su.name == "Mantello" and su.get_parent() == corpo):
			continue
		var da := c0 + mi.position + (Vector3.ZERO if su == corpo else (su as Node3D).position)
		orlo = minf(orlo, da.y + mi.get_aabb().position.y)
		pezzi.append(mi)
		mi.set_instance_shader_parameter("gin_via", da)
	if orlo < vita * 0.4:
		_vesti.append([r, v, corpo, pezzi, vita, Vector3(0, vita - c0.y, 0)])


func _ginocchia() -> void:
	for q: Array in _vesti:
		if not is_instance_valid(q[0]) or not (q[0] as Node3D).is_visible_in_tree():
			continue
		var v := q[1] as Node3D
		var g := v.global_transform
		var dritta := (q[0] as Node3D).global_basis.y.normalized().y > 0.94
		var gin := Vector3(atan2(g.basis.z.x, g.basis.z.z), g.basis.x.length(), float(q[4]) if dritta else 0.0)
		var b: Vector3 = (q[2] as Node3D).global_transform * (q[5] as Vector3)
		for mi: MeshInstance3D in q[3]:
			mi.set_instance_shader_parameter("gin", gin)
			mi.set_instance_shader_parameter("gin_bacino", b)


## dove passera' ogni figura, letto dalle tracce (anche quelle di un nodo che la porta)
func _traccia_cammini() -> void:
	var visti := {}
	for f: Array in figure:
		var r: Node3D = f[0]
		var catena: Array = []
		var n: Node = r
		while n != scena and n is Node3D:
			catena.append(n)
			n = n.get_parent()
		for nome: StringName in _regia.get_animation_list():
			var an := _regia.get_animation(nome)
			var radice := _regia.get_node(_regia.root_node)
			var tr := {}
			for i in an.get_track_count():
				var pa := an.track_get_path(i)
				if an.track_get_type(i) == Animation.TYPE_VALUE and str(pa.get_concatenated_subnames()) == "position":
					var chi := radice.get_node_or_null(NodePath(str(pa.get_concatenated_names())))
					if chi in catena:
						tr[chi] = i
			var t := 0.0
			while t <= (an.length if not tr.is_empty() else 0.0):
				var x := Transform3D.IDENTITY
				for q: Node3D in catena:
					var loc := q.transform
					if tr.has(q):
						loc.origin = an.value_track_interpolate(tr[q], t)
					x = loc * x
				var w: Vector3 = (scena as Node3D).global_transform * x.origin
				var cella := Vector2i(roundi(w.x * 5.0), roundi(w.z * 5.0))
				if not visti.has(cella):
					visti[cella] = true
					_cammini.append(Vector2(w.x, w.z))
				t += 0.1


func _process(_dt: float) -> void:
	_n += 1
	if sk.world_on and not _tracciati and (scena as Node3D).is_inside_tree():      # non in _ready: la scena spesso entra prima che il mondo sia costruito
		_tracciati = true
		_traccia_cammini()
	if sk.world_on and not _cammini.is_empty() and _n % 3 == 1:      # anche a scena partita: certi blocchi del mondo arrivano tardi
		_sgombra()
	for f: Array in figure:
		var r: Node3D = f[0]
		if not is_instance_valid(r) or not r.is_visible_in_tree():
			continue
		var g := r.global_transform
		var p := g.origin if g.basis.y.normalized().y > 0.94 else Vector3(0, -10000.0, 0)      # chi e' sdraiato o vola via non ha i piedi per terra
		if p.distance_squared_to(f[2]) > 0.00001:
			f[2] = p
			for mi in f[1]:
				if is_instance_valid(mi):
					(mi as MeshInstance3D).set_instance_shader_parameter("piede", p)
	_ginocchia()
	if misura and _regia.is_playing():
		_misura()


func _sgombra() -> void:
	for ck in sk.chunks:
		var ch: Dictionary = sk.chunks[ck]
		var segno := Vector2i((ch.get("pieces", []) as Array).size(), (ch.get("cols", []) as Array).size())      # ogni blocco si guarda una volta, e di nuovo solo se cambia
		if _visti.get(ck) == segno:
			continue
		_visti[ck] = segno
		for v: Dictionary in (ch.get("pieces", []) as Array).duplicate():
			if not str(v["kind"]) in TOGLIBILI or not (v.get("doors", []) as Array).is_empty():
				continue
			var p: Vector2 = v["p"]
			var k := Vector2i(roundi(p.x * 100.0), roundi(p.y * 100.0))
			if tolti.has(k):
				continue
			var tocca := false
			for cl: Array in v["cols"]:
				for q in _cammini:
					if sk._col_hit(cl, q - sk.world_off, CORPO):
						tocca = true
						break
				if tocca:
					break
			if tocca:
				tolti[k] = ck
				sk.ed_hide_keys[k] = true
				if str(v["kind"]) == "lamp":
					sk.pending_rebuild[ck] = true      # con la sua luce
				else:
					sk._queue_cut(ck, str(v["kind"]), p)
				if misura:
					print("SET tolto ", v["kind"], " a ", (p + sk.world_off).snappedf(0.1))


func _exit_tree() -> void:
	if is_instance_valid(sk):
		for k in tolti:
			sk.ed_hide_keys.erase(k)
			sk.pending_rebuild[tolti[k]] = true
	if misura:
		print("SET ", scena.name, " figure ", figure.size(), " fotogrammi ", _n)
		for k in _conta:
			print("SET ", scena.name, " ", k, ": ", _conta[k])


## che cosa si attraversa ancora: figure una nell'altra, figure dentro cio' che non si puo' togliere
func _misura() -> void:
	var ora := snappedf(_regia.current_animation_position, 0.1)
	var su: Array = []
	for f: Array in figure:
		if is_instance_valid(f[0]) and (f[0] as Node3D).is_visible_in_tree() and (f[2] as Vector3).y > -9000.0:
			su.append(f)
	for i in su.size():
		var na := str(scena.get_path_to(su[i][0]))
		var pa := _punti(su[i][0])
		if sk.world_on:
			for ck in sk.chunks:
				for cl: Array in sk.chunks[ck]["cols"]:
					if sk._col_hit(cl, Vector2(pa[0].x, pa[0].z) - sk.world_off, 0.12):
						var che := "muro"
						for v: Dictionary in sk.chunks[ck].get("pieces", []):
							if (v["cols"] as Array).has(cl):
								che = "%s a %s" % [v["kind"], ((v["p"] as Vector2) + sk.world_off).snappedf(0.1)]
						_segna("%s dentro un solido (%s, %s)" % [na, che, cl], ora, 0.0)
		for j in range(i + 1, su.size()):
			var largo := 0.2 * ((su[i][0] as Node3D).global_basis.x.length() + (su[j][0] as Node3D).global_basis.x.length())
			var d := 99.0
			for a: Vector3 in pa:
				for b: Vector3 in _punti(su[j][0]):
					d = minf(d, a.distance_to(b) / largo)
			if d < 1.1:      # 1 = i corpi si toccano
				_segna("%s in %s" % [na, scena.get_path_to(su[j][0])], ora, d)


## vita, petto e testa: dove il corpo e' davvero, anche chino o in ginocchio
func _punti(r: Node3D) -> Array:
	var corpo := r.get_node("Verso/Corpo") as Node3D
	var testa := corpo.get_node_or_null("Testa") as Node3D
	var c := corpo.global_position
	if testa == null:
		return [c]
	return [c, c.lerp(testa.global_position, 0.5), testa.global_position]


func _segna(cosa: String, ora: float, d: float) -> void:
	var chi := "%s | %s" % [_regia.current_animation, cosa]
	if not _conta.has(chi):
		_conta[chi] = [ora, ora, d]
	_conta[chi][1] = ora
	_conta[chi][2] = snappedf(minf(_conta[chi][2], d), 0.01)
