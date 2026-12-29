class_name W3DRitual
extends W3DDream
## IL RITUALE SBAGLIATO (omaggio a "L'armata delle tenebre"): la collina delle lapidi, il dolmen, il libro. La REGIA e'
## la cutscene "rituale" (scenes/rituale/cutscene.tscn, timeline nell'editor di Godot o con F6): inquadrature ("cam"), Kilgore, le mani in prima
## persona e il libro (attori), gesti, portale e morti (traccia "rito"), sottotitoli e suoni ("ev", "musica").
## All'istante "simon" della cutscene la regia si ferma e tocca al giocatore ripetere le parole dell'anziano:
## sono tre, ognuna con tre gemelle sbagliate. Alla terza arriva il colpo di tosse, qualunque cosa si scelga.

const SCENE := "res://scenes/rituale/scenario.tscn"
## le tre parole, divise in sillabe: si ripetono sillaba per sillaba
const WORDS := [["KLAATHU", ["KLA", "A", "THU"]], ["VERADA", ["VE", "RA", "DA"]], ["NIKTUM", ["NIK", "TUM"]]]
## le sillabe gemelle (sbagliate): a ogni domanda se ne pescano alcune a caso, cosi' non si impara a scartarle
const TWINS := {
	"KLA": ["KRA", "KLE", "GLA", "KAL", "CLA", "KLO", "KHA", "LKA"], "A": ["HA", "AH", "AA", "E", "HU", "O", "AT", "UA"],
	"THU": ["TUH", "THO", "TU", "HTU", "THA", "DHU", "THUH", "TAU"], "VE": ["VA", "BE", "VER", "FE", "EV", "VI", "VEH", "ME"],
	"RA": ["DA", "RE", "LA", "AR", "RRA", "RHA", "NA", "RO"], "DA": ["RA", "TA", "DE", "AD", "BA", "DHA", "GA", "DO"],
	"NIK": ["NIC", "NEK", "MIK", "NIT", "NKI", "NIG", "NUK", "NIKH"], "TUM": ["TUN", "TOM", "TMU", "DUM", "UTM", "TUMM", "KUM", "TAM"]}
const CHOICES := 6             # scelte per ogni sillaba (una sola e' giusta)
const COLUMNS := 3
const ANSWER_TIME := 3.5       # secondi per rispondere: poi la sillaba scappa dalla testa
const SHOW_EACH := 0.72        # secondi per le sillabe della parola nuova
const SHOW_OLD := 0.46         # quelle gia' sentite ripassano piu' in fretta
const INTRO := 3.0
const MISS := 2.2
const COUGH := 1.5
const BONE := "#c8c4b0"

## la versione grafica (in scelta): "0" tinte piatte, "A" superfici dipinte, "B" filtro a inchiostro, "C" tutt'e due
static var look := "A"
## quanto si vede il disegno sulle superfici (0 = tinta piatta, 1 = pieno): le pietre, Kilgore, i morti
static var paint_stone := 0.7
static var paint_hero := 0.18
static var paint_bone := 0.3
static var _paints := {}
var ink: ColorRect

## per le prove: riceve (round, posizione, scelte) e restituisce l'indice scelto
static var bot: Callable

var mats := {}
var lit_mats: Array = []        # i materiali che il fulmine accende
var fig_mat: ShaderMaterial      # Kilgore
var bone_mat: ShaderMaterial     # i morti, piu' spenti per non rubargli la scena
var kil: Node3D
var rig: RitualRig
var skeletons: Array = []      # [rig, posizione, ritardo]
var grips: Array = []          # le mani in prima persona: [nodo, aperta, chiusa, lato]
var hands: Array = []          # [nodo, posizione, ritardo]
var cracks: Array = []         # [nodo, materiale]
var portal: Array = []         # [materiale, colore pieno]
var fixed: Node3D               # la scenografia ferma (dalla scena di Godot)
var fumes: Array = []          # [nodo, materiale, partenza, fase]
var mists: Array = []          # [nodo, partenza, fase]
var bolt: Node3D
var black: ColorRect
var libro: Node3D             # il libro e l'ombra che lo tiene appoggiato al masso
var ombra_libro: MeshInstance3D
var banks: Array = []         # i materiali del fumo, da far scorrere
var panel: Control
var last_x := Vector3.ZERO
var odo := 0.0

# il gioco di memoria
var phase := "off"             # off, intro, ascolta, scegli, sbaglio, tosse, fatto
var phase_t := 0.0
var round_n := 1
var pos_n := 0
var options: Array = []
var sel := 0
var last_cell := {}             # parola -> casella dove stava quella giusta l'ultima volta
var late := false               # l'ultimo errore e' stato per il tempo scaduto
var picked: Array = []         # sillabe gia' ripetute nel giro in corso
var mistakes := 0
var prev_keys := {}
var rects: Array = []
var shuffle := RandomNumberGenerator.new()


## fa partire il rituale; false se qui non si puo' mostrare
static func start(m, on_done: Callable) -> bool:
	if not m.skin is W3DSkin:
		return false
	if not (m.skin as W3DSkin).start_cine("rituale"):
		return false
	(m.skin as W3DSkin).cine.on_done = on_done
	return true


# ------------------------------------------------------------------ Kilgore a cubi, con i gesti del rituale
const KILGORE_LUCE := 1.8
const MOON_E := 1.4             # la luna sulle pietre: a 3.0 le bruciava e sembravano lucide
const CONTRASTO := 1.12         # il contrasto della collina, al posto di quello del mondo cupo (1.55), che qui schiariva le pietre in luce
const ESPOSIZIONE := 0.95
const OGGETTI_CHIARI := 1.25    # quanto sono chiari: la luna li deve staccare dal buio come il dolmen
const PIETRE_DIPINTE := ["Lapidi", "Obelischi"]
const LEGNO_PIENO := ["Albero", "Sterpi"]
const LEGNO_CHIARO := 2.6
const OGGETTI_LUCE := 1.0       # luminosita' minima di lapidi, obelischi e alberi del mondo sulla collina
const LIBRO_DISEGNATO := "res://scenes/personaggi/libro_rituale.tscn"
const KILGORE_TONO := 1.6      # con le luci e la grana del mondo la veste scura diventava una macchia nera: tinte schiarite
const KILGORE_PIATTO := true    # a colori pieni come nei ritratti: con le luci deboli della collina era tutto nero      # quanto e' piu' chiaro il Kilgore disegnato nel rituale (1 = come nel mondo)


class RitualRig:
	extends SideRigs.Rig

	var raise := 0.0           # braccia al cielo
	var mouth := 0.0           # la mano alla bocca
	var hold := 0.0            # il libro stretto al petto
	var look_up := 0.0         # testa in su (radianti)
	var turn_head := 0.0
	var eyes := 1.0            # 0 socchiusi, 1 normali, 2 sbarrati
	var glance := 0.0          # dove guardano gli occhi, -1..1
	static var face_mesh: ArrayMesh

	var eye_base := {}         # occhi del personaggio disegnato: scala e posto di partenza

	## il Kilgore disegnato (5 dic): le pose del rito si fanno girando braccia e testa della scena; camminando
	## comanda la sua animazione "cammina", da fermo nessuna (le pose restano quelle scritte qui)
	func _drive_drawn(s: Dictionary) -> void:
		var t: float = s.get("t", 0.0)
		var at: float = s.get("x", 0.0)
		var dt := clampf(t - last_t, 0.0, 0.1) if last_t >= 0.0 else 0.0
		var moved := absf(at - last_x) if last_x != INF else 0.0
		if moved > 1.5:
			moved = 0.0
		if dt > 0.0:
			speed = lerpf(speed, moved / dt, 1.0 - exp(-dt * 14.0))
		last_t = t
		last_x = at
		if drawn_arma != "-":
			drawn_arma = "-"
			for c in drawn.find_children("Arma_*", "Node3D", true, false):
				(c as Node3D).visible = false
		var posa := maxf(raise, maxf(mouth, hold))
		if drawn_ap != null:
			if speed > 0.25 and posa < 0.05:
				if drawn_ap.current_animation != "cammina":
					drawn_ap.play("cammina")
				return
			if drawn_ap.is_playing():
				drawn_ap.stop()
		var sx := drawn.find_child("Braccio_sx", true, false) as Node3D
		var dx := drawn.find_child("Braccio_dx", true, false) as Node3D
		var testa := drawn.find_child("Testa", true, false) as Node3D
		var bocca := mouth * (1.0 - raise)
		if sx != null:
			sx.rotation = Vector3(-2.8 * raise - 1.15 * hold, 0.0, -0.4 * raise + 0.6 * hold)
		if dx != null:
			dx.rotation = Vector3(-2.8 * raise - 1.15 * hold * (1.0 - bocca) - 2.3 * bocca, 0.0, 0.4 * raise - 0.6 * hold - 0.55 * bocca)
		if testa != null:
			testa.rotation = Vector3(-look_up, turn_head, 0.0)
			# occhi: 0 socchiusi, 1 normali, 2 sbarrati; "sguardo" li sposta di lato
			for e in testa.get_children():
				if not (e is MeshInstance3D and str(e.name).begins_with("Occhi")):
					continue
				var mi := e as MeshInstance3D
				if not eye_base.has(mi):
					eye_base[mi] = [mi.scale, mi.position]
				var tall := lerpf(0.25, 1.0, clampf(eyes, 0.0, 1.0)) + maxf(eyes - 1.0, 0.0) * 0.6
				var wide := 1.0 + maxf(eyes - 1.0, 0.0) * 0.25
				mi.scale = (eye_base[mi][0] as Vector3) * Vector3(wide, tall, 1.0)
				mi.position = (eye_base[mi][1] as Vector3) + Vector3(glance * 0.025, 0.0, 0.0)

	func _humanoid(d: Dictionary, dt: float, moved: float) -> void:
		var e := d.duplicate()
		e["tilt"] = look_up
		e["lean"] = float(d["lean"]) - 0.12 * raise
		e["weapon"] = ""
		super._humanoid(e, dt, moved)

	## gomito e mano a partire dalle due direzioni: le ossa non si stirano mai
	func _arm(d: Dictionary, chest: Vector3, side: float, front: bool, walking: bool, p: float, breathe: float, rec: bool) -> void:
		var m := mouth if front else 0.0
		if raise <= 0.01 and m <= 0.01 and hold <= 0.01:
			super._arm(d, chest, side, front, walking, p, breathe, rec)
			return
		var sh := chest + Vector3(0, -0.7, side * float(d["shoulder"]))
		var up_len: float = d["upper"]
		var fore_len: float = d["fore"]
		var upper := Vector3(0.15, -1.0, side * 0.12).normalized()
		var fore := Vector3(0.45, -0.9, 0.0).normalized()
		upper = upper.slerp(Vector3(0.25, 0.22, side * 0.95).normalized(), raise)
		fore = fore.slerp(Vector3(0.28, 0.9, side * 0.34).normalized(), raise)
		if m > 0.01:
			var a := _reach(sh, chest + Vector3(4.3, 0.2, 0.9), up_len, fore_len, Vector3(0.1, -1.0, side * 0.7))
			upper = upper.slerp(a[0], m)
			fore = fore.slerp(a[1], m)
		if hold > 0.01:
			var b := _reach(sh, chest + Vector3(3.9, -2.2, side * 1.9), up_len, fore_len, Vector3(-0.5, -1.0, side * 0.6))
			upper = upper.slerp(b[0], hold)
			fore = fore.slerp(b[1], hold)
		var elbow := sh + upper * up_len
		var grip := elbow + fore * fore_len
		var dim := 0.72 if side < 0.0 else 1.0
		var arm_w: float = d["arm_w"]
		bone(sh, elbow, arm_w, SideRigs.mul(d["arm"], dim))
		bone(elbow, grip, arm_w * 0.9, SideRigs.mul(d["arm"], dim * 0.94))
		bone(elbow.lerp(grip, 0.3), elbow.lerp(grip, 0.78), arm_w * 1.55, SideRigs.mul(d["arm"], dim * 1.08), 2)
		var skin: Color = SideRigs.mul(d["hand"], dim)      # mani nude tutte e due; quella dietro e' solo piu' in ombra
		flat_box(grip, Vector3.ONE * 1.45, skin)
		if raise > 0.5:      # le dita aperte verso il cielo
			for k in 3:
				bone(grip, grip + (fore + Vector3((k - 1) * 0.45, 0.1, 0)).normalized() * 1.7, 0.42, skin, 2)
		if front and hold > 0.5:
			var at := chest + Vector3(3.9, -2.0, 0.0)
			box(at, rz(-0.15), Vector3(1.7, 4.6, 3.8), Color.html("#4a2c1c"))
			box(at + Vector3(0.1, 0, 0), rz(-0.15), Vector3(1.5, 4.0, 4.0), Color.html("#c8b890"))
			flat_box(at + Vector3(1.0, 0.1, 0), Vector3(0.4, 1.4, 1.2), Color.html("#d8a840"))

	## le direzioni di braccio e avambraccio perche' la mano arrivi il piu' vicino possibile al bersaglio
	static func _reach(sh: Vector3, target: Vector3, a: float, b: float, pole: Vector3) -> Array:
		var d := target - sh
		var span := clampf(d.length(), absf(a - b) + 0.05, a + b - 0.05)
		var way := d.normalized()
		var side := (pole - way * pole.dot(way)).normalized()
		var ang := acos(clampf((a * a + span * span - b * b) / (2.0 * a * span), -1.0, 1.0))
		var upper := way * cos(ang) + side * sin(ang)
		var fore := (way * span - upper * a).normalized()
		return [upper, fore]

	## la testa del gioco, con il cappuccio aperto anche davanti: nei primi piani si vedono gli occhi accesi
	func vox(key: String, at: Vector3, b := Basis.IDENTITY) -> void:
		if key != "hero_head":
			super.vox(key, at, b)
			return
		var turn := b * Basis(Vector3.UP, turn_head)
		if face_mesh == null:
			var v := SideRigs._hood(Color.html("#6e666e"), Color.html("#ffc060"))
			for y in range(-2, 1):
				for z in range(-2, 2):
					for x in range(5, -5, -1):
						var k := Vector3i(x, y, z)
						if v.m.has(k):
							v.m[k] = Color.html("#06040a")
							break
			face_mesh = v.mesh()
		if not parts.has("rit_head"):
			var mi := MeshInstance3D.new()
			mi.mesh = face_mesh
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(mi)
			parts["rit_head"] = mi
		(parts["rit_head"] as MeshInstance3D).transform = Transform3D(turn, at * SideRigs.V)
		shown["rit_head"] = true
		var tall := lerpf(0.3, 0.95, clampf(eyes, 0.0, 1.0)) + maxf(eyes - 1.0, 0.0) * 0.7
		var wide := 0.7 + maxf(eyes - 1.0, 0.0) * 0.2
		for s: float in [-1.0, 1.0]:
			var c := Color(1.0, 0.68, 0.24, 0.82)
			box(at + turn * Vector3(3.5, -0.75, s * 1.15 + glance * 0.45), turn, Vector3(0.5, tall, wide), c)


# ------------------------------------------------------------------ allestimento
func setup(c) -> bool:
	cine = c
	sk = c.sk
	gm = c.gm
	var at: Vector2 = gm.player.position / 16.0
	base = Vector3(at.x, HEIGHT, at.y)
	shuffle.randomize()
	sk.night_contour(1.0)
	sk.photo_fissa(CONTRASTO, ESPOSIZIONE)
	root = Node3D.new()
	root.name = "Rituale"
	sk.vp.add_child(root)
	root.position = base
	fig_mat = _moody(ClimbSet.make_material(2.0, 2.7, 1.25), 0.2, 0.24, 0.2, 1.5)
	bone_mat = _moody(ClimbSet.make_material(2.2, 1.7, 0.8), 0.14, 0.1, 0.2, 1.3)
	_build_set()
	_set_look.call_deferred()
	_build_lights()
	var anchors := {"S": Vector3.ZERO, "ALTARE": Vector3(1.45, 1.05, 0.25), "KILGORE": Vector3(-1.0, 0.0, 0.6),
			"PORTALE": Vector3(0.6, 1.4, -2.7), "SCALE": Vector3(0.3, -1.4, 9.0)}
	c.anchors.clear()
	for k in anchors:
		c.anchors[k] = {"p": base + (anchors[k] as Vector3), "yaw": 0.0}
	return true


func overlay(layer: CanvasLayer) -> void:
	black = ColorRect.new()
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.color = Color(0, 0, 0, 0)
	layer.add_child(black)
	layer.move_child(black, 0)
	ink = ColorRect.new()
	ink.set_anchors_preset(Control.PRESET_FULL_RECT)
	ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ink_mat := ShaderMaterial.new()
	ink_mat.shader = load("res://shaders/inchiostro.gdshader")
	ink.material = ink_mat
	ink.visible = false
	layer.add_child(ink)
	layer.move_child(ink, 0)      # sotto sottotitoli e parole
	subtitle = Label.new()
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(subtitle)
	Sottotitolo.veste(subtitle)
	panel = Control.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.visible = false
	panel.draw.connect(_draw_panel)
	layer.add_child(panel)


# ------------------------------------------------------------------ scenografia (misure in celle)
func _mat_for(strength: float) -> ShaderMaterial:
	if not mats.has(strength):
		mats[strength] = _moody(ClimbSet.make_material(2.2, strength, 1.05), 0.13, 0.1, 0.34, 1.25)
	return mats[strength]


## notte fonda: poca luce di fronte, un filo dall'alto e il chiarore blu alle spalle che disegna i contorni
func _moody(m: ShaderMaterial, base_l: float, front: float, top: float, rim: float) -> ShaderMaterial:
	m.shader = load("res://shaders/rituale_luci.gdshader")      # luci vere (luna, fiamme, lampi) con le ombre
	ClimbSet.night(m, base_l, front, top, rim)
	lit_mats.append(m)
	return m


func _b(m: ClimbSet.Mesher, at: Vector3, size: Vector3, col: Color, turn := Basis.IDENTITY) -> void:
	m.box(at / ClimbSet.V, turn, size / ClimbSet.V, col)


func _add_mesh(m: ClimbSet.Mesher, parent: Node3D, strength := 3.1) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m.mesh()
	mi.material_override = _mat_for(strength)
	mi.set_meta("mat", "set%.1f" % strength)      # nel gioco prende il materiale vivo (fulmine, superfici dipinte)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


## quanto e' scesa la scalinata a distanza z
static func stair_y(z: float) -> float:
	return 0.0 if z < 4.0 else -0.14 * (floorf((z - 4.0) / 0.5) + 1.0)


## quota del suolo: la cima quasi piana, i fianchi che scendono e il solco della scalinata
static func ground_y(x: float, z: float) -> float:
	var out := Vector2(x / 8.4, (z + 2.2) / 6.6).length() - 1.0
	var side := -minf(4.8, maxf(out, 0.0) * 3.4)
	if z <= 3.6:
		return side
	var along := stair_y(z)
	var off := maxf(absf(x - 0.3) - 2.1, 0.0)
	if off <= 0.0:
		return along - 0.5      # sotto i gradini
	return maxf(-4.8, minf(side if out > 0.0 else 0.0, along - 0.15 - off * 0.22))


## la scenografia ferma e' la scena di Godot SCENE (si modifica nell'editor di Godot, un nodo per gruppo); qui restano
## le cose che si muovono: il fulmine, il portale, i morti, la nebbia
func _build_set() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1992
	if ResourceLoader.exists(SCENE):
		fixed = (load(SCENE) as PackedScene).instantiate()
		root.add_child(fixed)
		SceneBake.live_materials(fixed, {"set3.1": _mat_for(3.1), "set3.0": _mat_for(3.0)})
		if RovineVere.nuova:
			_pietre_vere(fixed)
		_ombre_scena(fixed)
		_oggetti_mondo(fixed)
	else:
		push_error("manca la scena del rituale: " + SCENE)
	_build_bolt(rng)
	_build_portal()
	_build_dead(rng)
	_build_air(rng)


## i gruppi con la meta "oggetti_mondo" (lapidi, obelischi, alberi, boschi) sono istanze degli oggetti disegnati del
## mondo (scenes/oggetti/): come nei blocchi del gioco si uniscono in una mesh per gruppo, col materiale del mondo.
## Copia locale: la collina e' lontana dall'eroe, quindi niente curvatura, sparizione, alone, ne' quote del terreno
func _oggetti_mondo(set_root: Node) -> void:
	var mat: ShaderMaterial = null
	var mat_legno: ShaderMaterial = null
	for g in set_root.get_children():
		if not (g is Node3D) or not g.has_meta("oggetti_mondo"):
			continue
		var d := OggettiScene.appiattisci(g)
		for ch in g.get_children():
			ch.free()
		if (d["v"] as PackedVector3Array).is_empty():
			continue
		var gm_mat := mat
		if str(g.name) in LEGNO_PIENO:      # tronchi e rami: corteccia del mondo a piena forza (senza materiale non ne avevano)
			var mt: PackedFloat32Array = d["mt"]
			for i in range(3, mt.size(), 4):
				var segnato := mt[i] >= W3DBuilder.DISEGNO - 0.1
				var base_m := mt[i] - (W3DBuilder.DISEGNO if segnato else 0.0)
				if base_m < 0.5:
					mt[i] = float(W3DBuilder.M_WOOD) + (W3DBuilder.DISEGNO if segnato else 0.0)
			d["mt"] = mt
			if mat_legno == null:
				mat_legno = _mat_oggetti(2.0)      # sugli oggetti disegnati lo shader la dimezza: qui piena
				mat_legno.set_shader_parameter("boost", LEGNO_CHIARO)      # il tronco nero non mostrava la corteccia
			gm_mat = mat_legno
		if mat == null:
			mat = _mat_oggetti(1.0)
		if gm_mat == null:
			gm_mat = mat
		# lo shader legge la trasparenza del colore come luce propria: le basi di croci e lapidi (0.8) restavano chiare
		# e piatte, senza trama ne' ombre
		var tinte: PackedColorArray = d["c"]
		for i in tinte.size():
			tinte[i].a = 1.0
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = d["v"]
		arr[Mesh.ARRAY_COLOR] = tinte
		arr[Mesh.ARRAY_CUSTOM0] = d["mt"]
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = gm_mat
		if str(g.name) in PIETRE_DIPINTE:      # pietre: la stessa superficie dipinta del dolmen (niente trame degli edifici)
			mi.material_override = _mat_for(3.1)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		g.add_child(mi)


## grafica nuova: la collina con le stesse forme del mondo (RocceNuove.rito) e il terreno di terra, muschio e roccia
func _pietre_vere(set_root: Node) -> void:
	var o := RocceNuove.rito(set_root, ["Lapidi", "Obelischi", "Albero", "Sterpi", "Boschi"], 0.17)
	var terra: PackedVector3Array = OggettiScene.appiattisci(set_root.get_node("Terra"))["v"]
	var nn := {}
	for i in range(0, terra.size(), 3):
		var n := (terra[i + 2] - terra[i]).cross(terra[i + 1] - terra[i])
		n = -n if n.y < 0.0 else n
		for q in 3:
			var ch := Vector3i((terra[i + q] * 50.0).round())
			nn[ch] = (nn.get(ch, Vector3.ZERO) as Vector3) + n
	for p in terra:
		var n: Vector3 = (nn[Vector3i((p * 50.0).round())] as Vector3).normalized()
		o.v.append(p)
		o.c.append(Color(0.13, 0.13, 0.14))
		o.mt.append_array(PackedFloat32Array([n.x, n.y, n.z, 16.0 + RocceNuove.TERRA]))
	for ch in set_root.get_node("Terra").get_children():
		ch.free()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = o.v
	arr[Mesh.ARRAY_COLOR] = o.c
	arr[Mesh.ARRAY_CUSTOM0] = o.mt
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var mi := MeshInstance3D.new()
	mi.name = "PietreVere"
	mi.mesh = m
	mi.material_override = _mat_oggetti(1.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	set_root.add_child(mi)


func _mat_oggetti(trame_k: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/w3d.gdshader")
	mat.set_shader_parameter("curve", 0.0)
	mat.set_shader_parameter("fade_a", 100000.0)
	mat.set_shader_parameter("fade_b", 100001.0)
	mat.set_shader_parameter("hero_glow", 0.0)
	mat.set_shader_parameter("ground_follow", 0.0)
	mat.set_shader_parameter("base_y", base.y - 5.0)      # la valle sta 5 sotto la cima
	mat.set_shader_parameter("floor_min", OGGETTI_LUCE)
	mat.set_shader_parameter("boost", OGGETTI_CHIARI)
	mat.set_shader_parameter("trame", trame_k)
	return mat


func _stick(m: ClimbSet.Mesher, from: Vector3, to: Vector3, thick: float, col: Color) -> void:
	var d := to - from
	var n := d.normalized()
	var side := n.cross(Vector3.RIGHT if absf(n.x) < 0.9 else Vector3.BACK).normalized()
	_b(m, (from + to) * 0.5, Vector3(thick, d.length() + thick * 0.4, thick), col, Basis(side, n, side.cross(n)))


## il fulmine sopra la collina: si accende con i colpi della regia (resta nel codice)
func _build_bolt(rng: RandomNumberGenerator) -> void:
	bolt = Node3D.new()
	root.add_child(bolt)
	var white := _paint(Color(0.85, 0.93, 1.0))
	var from := Vector3(-7.0, 20.0, -26.0)
	for i4 in 16:
		var to := from + Vector3(rng.randf_range(-1.4, 1.9), -1.35, rng.randf_range(-0.3, 0.3))
		var d := to - from
		_box(bolt, (from + to) * 0.5, Vector3(0.14, d.length() + 0.1, 0.14), white, Vector3(0, 0, atan2(-d.x, d.y)))
		if i4 % 5 == 2:      # un ramo
			_box(bolt, to + Vector3(-0.7, -0.6, 0), Vector3(0.07, 1.9, 0.07), white, Vector3(0, 0, -0.9))
		from = to
	bolt.visible = false


## la luce nel vano del dolmen: appena accennata prima, accesa dopo l'errore
func _build_portal() -> void:
	for g: Array in [[Vector3(0.6, 1.25, -2.85), Vector2(2.7, 3.4), Color(0.3, 0.65, 1.0, 0.95)],
			[Vector3(0.6, 0.9, -2.7), Vector2(1.6, 2.2), Color(0.7, 0.93, 1.0, 0.9)],
			[Vector3(0.6, 1.4, -2.0), Vector2(4.6, 4.2), Color(0.12, 0.3, 0.7, 0.4)],
			[Vector3(0.6, 0.25, -1.2), Vector2(3.6, 1.1), Color(0.2, 0.45, 0.8, 0.35)]]:
		portal.append([_soft(root, g[0], g[1], g[2]), g[2]])


## i morti che si alzano: mani d'osso e gli scheletri del gioco
func _build_dead(rng: RandomNumberGenerator) -> void:
	for h: Array in [[Vector3(-3.2, 0.0, 2.3), 0.0], [Vector3(3.4, 0.0, 2.1), 0.18], [Vector3(-2.2, 0.0, -1.3), 0.3], [Vector3(2.9, 0.0, 0.9), 0.42],
			[Vector3(-4.3, 0.0, 0.4), 0.12], [Vector3(4.6, 0.0, -0.8), 0.5], [Vector3(-1.5, -0.7, 6.3), 0.25], [Vector3(2.3, -1.0, 7.4), 0.05],
			[Vector3(-2.0, -2.3, 11.6), 0.35]]:
		var n := Node3D.new()
		root.add_child(n)
		var mano: Node3D = sk.disegno_figura("mano_scheletro")      # disegnata (scenes/personaggi): artiglia da sola
		mano.rotation.y = 0.0
		n.add_child(mano)
		var mosse := mano.get_node("Mosse") as AnimationPlayer
		mosse.ready.connect(func(): mosse.advance(float(h[1]) * 2.3), CONNECT_ONE_SHOT)      # non tutte insieme
		n.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.9, 0.9), rng.randf_range(-0.25, 0.25))
		n.scale = Vector3.ONE * 1.25
		hands.append([n, h[0], h[1]])
	for sp: Array in [[Vector3(-3.4, 0.0, -1.9), 0.2], [Vector3(3.9, 0.0, -2.0), 0.35], [Vector3(-4.9, 0.0, 2.6), 0.5], [Vector3(4.9, 0.0, 2.3), 0.28], [Vector3(3.7, -1.5, 7.2), 0.4]]:
		var r := SideRigs.Rig.new()
		r.setup(sk, "skeleton")
		_dress(r, bone_mat)
		root.add_child(r)
		skeletons.append([r, sp[0], sp[1]])
	# le crepe nella roccia che si accendono
	var cr := _paint(Color(0.45, 0.85, 1.0, 0.0), true)
	for line: Array in [[Vector3(1.3, 0.0, 0.7), 0.9], [Vector3(0.2, 0.0, -1.4), 2.6], [Vector3(2.3, 0.0, -0.4), -0.5]]:
		var at: Vector3 = line[0]
		var ang: float = line[1]
		for s in 9:
			var step := Vector3(cos(ang), 0, sin(ang)) * 0.38
			_box(root, at + step * 0.5 + Vector3(0, 0.0, 0), Vector3(0.42, 0.04, 0.08 - s * 0.006), cr, Vector3(0, -ang, 0))
			at += step
			ang += rng.randf_range(-0.75, 0.75)
	cracks.append(cr)


func _dress(r: SideRigs.Rig, m: ShaderMaterial) -> void:
	r.mat = m
	for node in r.holder.get_children():
		if node is GeometryInstance3D:
			(node as GeometryInstance3D).material_override = m


## un banco di fumo (shaders/fumo_banco.gdshader): ritorna [nodo, materiale]
func _bank(at: Vector3, size: Vector2, col: Color, shadow: Color, density: float, scale := Vector2(2.2, 1.4),
		wind := Vector2(0.03, 0.008), soft := 0.9, seed_v := 0.0) -> Array:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/fumo_banco.gdshader")
	for row: Array in [["colore", col], ["colore_ombra", shadow], ["densita", density], ["scala", scale], ["vento", wind], ["morbido", soft], ["seme", seed_v]]:
		m.set_shader_parameter(row[0], row[1])
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var reach := maxf(size.x, size.y)
	mi.custom_aabb = AABB(Vector3.ONE * -reach * 0.5, Vector3.ONE * reach)
	root.add_child(mi)
	mi.position = at
	banks.append(m)
	return [mi, m]


## l'aria della collina: nebbia a terra, il mare di nebbia nella valle, i banchi accesi dietro al dolmen, le nuvole
## davanti alla luna e il fumo che sale dalle crepe dopo l'errore
func _build_air(rng: RandomNumberGenerator) -> void:
	var seed_v := 1.0
	for i in 26:      # il mare di nebbia in basso, tutto intorno
		var a := TAU * i / 26.0 + rng.randf() * 0.2
		var d := rng.randf_range(12.0, 20.0)
		var p := Vector3(cos(a) * d, rng.randf_range(-4.5, -3.2), sin(a) * d - 2.0)
		var b0 := _bank(p, Vector2(rng.randf_range(11.0, 17.0), rng.randf_range(2.2, 3.8)), Color(0.2, 0.38, 0.58), Color(0.05, 0.11, 0.21), 0.82,
				Vector2(2.6, 1.1), Vector2(0.018, 0.004), 1.6, seed_v)
		mists.append([b0[0], p, rng.randf() * TAU])
		seed_v += 1.0
	for i2 in 13:      # i banchi accesi dal chiarore, dietro al dolmen
		var p2 := Vector3(rng.randf_range(-10.0, 11.0), rng.randf_range(-0.3, 1.2), rng.randf_range(-10.5, -4.4))
		var b1 := _bank(p2, Vector2(rng.randf_range(6.0, 11.0), rng.randf_range(2.0, 3.6)), Color(0.34, 0.62, 0.88), Color(0.06, 0.15, 0.3), rng.randf_range(0.46, 0.7),
				Vector2(2.4, 1.5), Vector2(0.035, 0.012), 1.4, seed_v)
		mists.append([b1[0], p2, rng.randf() * TAU])
		seed_v += 1.0
	for i3 in 46:      # la nebbia che striscia fra le lapidi
		var p3 := Vector3(rng.randf_range(-9.5, 9.5), 0.0, rng.randf_range(-6.0, 15.0))
		var near_hero := Vector2(p3.x + 0.2, p3.z - 0.8).length() < 3.0
		p3.y = (stair_y(p3.z) if absf(p3.x) < 6.0 else -1.2) + rng.randf_range(0.15, 0.4)
		if Vector2(p3.x / 9.0, (p3.z + 2.0) / 7.0).length() > 1.2:
			p3.y -= 1.1
		var b2 := _bank(p3, Vector2(rng.randf_range(2.8, 5.6), rng.randf_range(0.8, 1.5)), Color(0.27, 0.45, 0.64), Color(0.09, 0.16, 0.27),
				rng.randf_range(0.2, 0.3) if near_hero else rng.randf_range(0.4, 0.66), Vector2(2.0, 1.2), Vector2(0.055, 0.01), 0.55, seed_v)
		mists.append([b2[0], p3, rng.randf() * TAU])
		seed_v += 1.0
	for i5 in 34:      # il fumo che si alza dietro le lapidi, tutto intorno alla cima
		var a5 := TAU * i5 / 34.0 + rng.randf_range(-0.1, 0.1)
		var p5 := Vector3(cos(a5) * rng.randf_range(5.6, 8.8), 0.0, -2.2 + sin(a5) * rng.randf_range(4.8, 7.2))
		if p5.z > 2.5 and absf(p5.x) < 5.0:
			continue
		p5.y = ground_y(p5.x, p5.z) + rng.randf_range(0.35, 1.1)
		var b5 := _bank(p5, Vector2(rng.randf_range(3.4, 5.8), rng.randf_range(1.5, 2.7)), Color(0.3, 0.5, 0.72), Color(0.07, 0.14, 0.26),
				rng.randf_range(0.42, 0.66), Vector2(2.1, 1.5), Vector2(0.04, -0.012), 0.8, seed_v)
		mists.append([b5[0], p5, rng.randf() * TAU])
		seed_v += 1.0
	for cl: Array in [[Vector3(7.0, 10.0, -27.0), Vector2(15.0, 3.4), 0.72], [Vector3(11.5, 12.4, -26.5), Vector2(13.0, 4.0), 0.66],
			[Vector3(-9.0, 9.2, -28.0), Vector2(22.0, 5.2), 0.8], [Vector3(-1.0, 13.5, -27.5), Vector2(20.0, 4.6), 0.62],
			[Vector3(16.0, 7.2, -24.0), Vector2(17.0, 4.0), 0.7], [Vector3(-18.0, 13.0, -20.0), Vector2(18.0, 5.0), 0.7]]:
		_bank(cl[0], cl[1], Color(0.14, 0.27, 0.46), Color(0.012, 0.028, 0.07), cl[2], Vector2(2.6, 1.7), Vector2(0.012, 0.002), 0.2, seed_v)
		seed_v += 1.0
	for i4 in 30:      # il fumo che esce dalla terra aperta
		var a4 := rng.randf() * TAU
		var p4 := Vector3(0.6 + cos(a4) * rng.randf_range(0.7, 5.0), 0.0, -1.4 + sin(a4) * rng.randf_range(0.5, 3.4))
		var dark := i4 % 3 == 0
		var b3 := _bank(p4, Vector2.ONE * rng.randf_range(1.7, 3.4), Color(0.05, 0.08, 0.13) if dark else Color(0.34, 0.5, 0.66),
				Color(0.015, 0.025, 0.05) if dark else Color(0.1, 0.17, 0.27), 0.0, Vector2(1.9, 1.9), Vector2(0.02, -0.09), 0.5, seed_v)
		fumes.append([b3[0], b3[1], p4, rng.randf(), 0.85 if dark else 0.62])
		seed_v += 1.0


## un disegno di superficie, con le versioni ridotte per quando e' lontano
static func _paint_tex(name: String) -> ImageTexture:
	if not _paints.has(name):
		var img := (load("res://assets/rituale/%s.png" % name) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_L8)
		img.generate_mipmaps()
		_paints[name] = ImageTexture.create_from_image(img)
	return _paints[name]


## accende la versione grafica scelta (look): superfici dipinte e/o filtro a inchiostro
func _set_look() -> void:
	var painted := look in ["A", "C"]
	for m: ShaderMaterial in lit_mats:
		var cloth := m == fig_mat
		var bone := m == bone_mat
		m.set_shader_parameter("pittura", _paint_tex("stoffa" if cloth else "pietra"))
		m.set_shader_parameter("pittura_forza", (paint_hero if cloth else (paint_bone if bone else paint_stone)) if painted else 0.0)
		m.set_shader_parameter("pittura_celle", 1.05 if cloth else (0.9 if bone else 2.3))
		m.set_shader_parameter("su_figura", cloth or bone)
		if bone:
			m.set_shader_parameter("origine", base)
	if ink != null:
		ink.visible = look in ["B", "C"]


# ------------------------------------------------------------------ attori
## "kilgore": la figura che recita; "mani": le sue mani viste in prima persona; "libro": il libro sul masso
func make_actor(kind: String) -> Node3D:
	var n := Node3D.new()
	match kind:
		"kilgore":
			kil = n
			rig = RitualRig.new()
			rig.setup(sk, "hero_hero")
			_dress(rig, fig_mat)
			if rig.drawn != null:
				_disegno_locale(rig.drawn)
			n.add_child(rig)
		"mani":
			_build_hands(n)
		"libro":
			_build_book(n)
			libro = n
	n.visible = false
	sk.vp.add_child(n)
	return n


## i materiali disegnati di Kilgore qui (anche le sue braccia in prima persona): la collina e' lontana dall'eroe del
## mondo e il buio della lontananza lo faceva nero. Niente buio lontano ne' alone, solo le luci vere della scena, e
## piu' chiaro (KILGORE_LUCE). Copie: i materiali della scena valgono anche per l'eroe del mondo
func _disegno_locale(fig: Node) -> void:
	var spente := PackedVector4Array()
	spente.resize(16)
	for mi in fig.find_children("*", "MeshInstance3D", true, false):
		var m0 := (mi as MeshInstance3D).material_override as ShaderMaterial
		if m0 == null or m0.shader == null or not m0.shader.resource_path.ends_with("disegno.gdshader"):
			continue
		var m1 := m0.duplicate() as ShaderMaterial
		m1.set_shader_parameter("mondo", 0.0 if KILGORE_PIATTO else 1.0)
		if KILGORE_PIATTO and not bool(m1.get_shader_parameter("luce")):      # gli occhi restano accesi
			for key in ["col", "col_s"]:
				var c0: Color = m1.get_shader_parameter(key)
				m1.set_shader_parameter(key, Color(c0.r * KILGORE_TONO, c0.g * KILGORE_TONO, c0.b * KILGORE_TONO, c0.a))
		m1.set_shader_parameter("luce_k", KILGORE_LUCE)
		m1.set_shader_parameter("fade_a", 100000.0)
		m1.set_shader_parameter("fade_b", 100001.0)
		m1.set_shader_parameter("floor_min", 1.0)
		m1.set_shader_parameter("hero_glow", 0.0)
		m1.set_shader_parameter("lamp_cap", 0.9)
		m1.set_shader_parameter("dramma", 1.0)
		m1.set_shader_parameter("chiave", Vector3(-0.5, 0.45, 0.75))      # la luce che gli disegna le pieghe, da davanti e di lato
		m1.set_shader_parameter("filo", Vector3(0.7, 1.0, 1.7))           # il filo freddo della luna alle spalle
		m1.set_shader_parameter("lamps", spente)
		(mi as MeshInstance3D).material_override = m1


## una base che punta il suo -Y verso "dir" (le braccia disegnate pendono lungo il -Y dalla spalla)
static func _verso(dir: Vector3) -> Basis:
	var y := -dir.normalized()
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.UP).normalized()
	return Basis(x, y, x.cross(y))


## le due mani a cubi di Kilgore, nude, che entrano dal basso (-Z = avanti). Arrivano di taglio, coi
## palmi uno di fronte all'altro, e si chiudono sui fianchi del libro: pollici sulla copertina, dita sotto. Il libro e'
## largo +-0.28, alto da -0.11 a 0.11 e sta 0.28 celle davanti ai polsi (le chiavi di "mani" e "libro" lo rispettano)
func _build_hands(n: Node3D) -> void:
	# le braccia di Kilgore in prima persona sono QUELLE del suo personaggio disegnato (manica viola, mano nera),
	# prese dalla scena: stesso stile di quando lo si vede da fuori. Aperte arrivano ai lati del libro; chiuse ci
	# stanno sopra, sulla copertina
	grips.clear()
	var dn := SideRigs.disegno_di(sk, "hero_x")
	if dn == "":
		dn = "eroe"
	var src: Node3D = (load(Disegni.file(dn)) as PackedScene).instantiate()
	for s0: float in [-1.0, 1.0]:
		var side := Node3D.new()
		n.add_child(side)
		side.position = Vector3(0, 0.05, 0)
		var orig := src.find_child("Braccio_sx" if s0 < 0.0 else "Braccio_dx", true, false) as Node3D
		var states: Array = []
		var start := Vector3(s0 * 0.7, -0.5, 0.9)          # la spalla, fuori dall'inquadratura in basso
		for closed in [false, true]:
			var arm := orig.duplicate() as Node3D
			for c in arm.get_children():
				if str(c.name).begins_with("Arma_") or str(c.name).begins_with("Moderno") or str(c.name).begins_with("Antico"):
					c.free()
			# il libro: largo +-0.28, alto -0.11..0.11, centrato a z -0.21. Le mani premono sui due fianchi
			var to := Vector3(s0 * 0.31, 0.02, -0.21) if closed else Vector3(s0 * 0.37, 0.0, -0.2)
			# dov'e' la mano (il pezzo nero in fondo al braccio) rispetto alla spalla: la si porta proprio su "to"
			var mano := Vector3(0, -0.5, 0)
			for mi in arm.find_children("Nero*", "MeshInstance3D", true, false):
				var bb: AABB = (mi as MeshInstance3D).transform * (mi as MeshInstance3D).get_aabb()
				mano = bb.get_center()
			var want := to - start
			var k := want.length() / maxf(mano.length(), 0.05)
			var vn := mano.normalized()
			# allungato lungo il braccio, piu' sottile di traverso
			var sc := Basis.from_scale(Vector3.ONE * k * 0.5)
			for ax in 3:
				var e := Vector3.ZERO
				e[ax] = 1.0
				sc[ax] = e * k * 0.5 + vn * (vn.dot(e) * k * 0.5)
			arm.transform = Transform3D(Basis(Quaternion(vn, want.normalized())) * sc, start)
			_disegno_locale(arm)
			side.add_child(arm)
			states.append(arm)
		grips.append([side, states[0], states[1], s0])
	src.free()


## senza ombra sotto, il libro sembrava sospeso sopra il masso: un alone scuro fermo sul piano, che svanisce quando
## le mani lo sollevano
const PIANO_MASSO := 0.99


func _shadow_book() -> void:
	if libro == null or not is_instance_valid(libro) or root == null:
		return
	if ombra_libro == null:
		var q := QuadMesh.new()
		q.size = Vector2(1.3, 1.35)
		q.orientation = PlaneMesh.FACE_Y
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var tex := ClimbSet.soft_texture()      # piena fin quasi al bordo del libro, poi sfuma sul piano
		tex.gradient.offsets = PackedFloat32Array([0.0, 0.74, 1.0])
		tex.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.0)])
		mat.albedo_texture = tex
		q.material = mat
		ombra_libro = MeshInstance3D.new()
		ombra_libro.mesh = q
		root.add_child(ombra_libro)
	var at := libro.global_position - root.global_position
	var lift := clampf((at.y - 1.01) / 0.25, 0.0, 1.0)
	ombra_libro.visible = libro.visible and lift < 1.0
	ombra_libro.position = Vector3(at.x, PIANO_MASSO + 0.004, at.z)
	ombra_libro.rotation.y = libro.global_rotation.y
	(ombra_libro.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = Color(0.0, 0.0, 0.02, 0.95 * (1.0 - lift))


## il libro: cuoio spesso, angoli di metallo e il sigillo a forma di campana
func _build_book(n: Node3D) -> void:
	# il libro disegnato come i personaggi (ricetta "libro_rituale" del laboratorio); quello a blocchi solo se manca
	if ResourceLoader.exists(LIBRO_DISEGNATO):
		var fig: Node3D = (load(LIBRO_DISEGNATO) as PackedScene).instantiate()
		fig.position.y = -0.025
		_disegno_locale(fig)
		n.add_child(fig)
		return
	var m := ClimbSet.Mesher.new()
	var leather := ClimbSet.tone("#6a3c24", 1.0)
	var metal := ClimbSet.tone("#8a7c60", 1.0)
	var gold := ClimbSet.tone("#e0b048", 1.0)
	_b(m, Vector3(0, 0.0, 0), Vector3(0.54, 0.05, 0.7), leather.darkened(0.2))
	_b(m, Vector3(0.015, 0.085, 0), Vector3(0.5, 0.13, 0.65), ClimbSet.tone("#c0ac84", 1.0))
	for k in 4:
		_b(m, Vector3(0.268, 0.04 + k * 0.03, 0), Vector3(0.004, 0.008, 0.65), ClimbSet.tone("#7a6a4c", 1.0))
	_b(m, Vector3(0, 0.17, 0), Vector3(0.54, 0.05, 0.7), leather)
	_b(m, Vector3(-0.27, 0.085, 0), Vector3(0.05, 0.22, 0.7), leather.darkened(0.1))
	for cx: float in [-0.22, 0.22]:
		for cz: float in [-0.3, 0.3]:
			_b(m, Vector3(cx, 0.2, cz), Vector3(0.11, 0.025, 0.11), metal)
	for piece: Array in [[Vector3(0, 0.205, 0.07), Vector3(0.22, 0.02, 0.045)], [Vector3(0, 0.205, 0.02), Vector3(0.16, 0.02, 0.07)],
			[Vector3(0, 0.205, -0.05), Vector3(0.12, 0.02, 0.09)], [Vector3(0, 0.205, -0.115), Vector3(0.06, 0.02, 0.05)], [Vector3(0, 0.205, 0.125), Vector3(0.045, 0.02, 0.045)]]:
		_b(m, piece[0], piece[1], gold)
	for strap: float in [-0.13, 0.19]:
		_b(m, Vector3(0.2, 0.19, strap), Vector3(0.18, 0.02, 0.05), ClimbSet.tone("#3a2416", 1.0))
	_add_mesh(m, n, 3.2)


# ------------------------------------------------------------------ ciclo
func value(key: String, T: float, dflt: float) -> float:
	var s: Array = cine.seg(cine.cut["fx"].get("rito", []), T)
	if s[0] == null:
		return dflt
	var v := float((s[0] as Dictionary).get(key, dflt))
	if s[1] != null:
		v = lerpf(v, float((s[1] as Dictionary).get(key, v)), float(s[2]))
	return v


func apply(T: float, dt: float) -> void:
	var live: bool = not cine.edit or cine.playing
	t += maxf(dt, 0.0) if live else 0.0
	# il vento della collina riparte da capo: le parole possono durare quanto serve
	if live and cine.mus != null and is_instance_valid(cine.mus) and not cine.mus.playing:
		cine.mus.play()
	# fuori dal mondo: niente foschia del bioma
	if sk.env != null:
		sk.env.fog_density = 0.002
		sk.env.fog_light_color = Color(0.03, 0.07, 0.14)
	var wake := value("morti", T, 0.0)
	var smoke_k := value("fumo", T, 0.15)
	var glow := value("portale", T, 0.12) * (0.9 + 0.1 * sin(t * 21.0) * sin(t * 6.3))
	for g in portal:
		var col: Color = g[1]
		(g[0] as StandardMaterial3D).albedo_color = Color(col.r, col.g, col.b, col.a * glow)
	var crack := value("crepe", T, 0.0)
	for c in cracks:
		(c as StandardMaterial3D).albedo_color = Color(0.45, 0.85, 1.0, crack * (0.75 + 0.25 * sin(t * 9.0)))
	for h in hands:
		var n: Node3D = h[0]
		var k := clampf((wake - float(h[2])) / 0.4, 0.0, 1.0)
		n.visible = k > 0.0
		var from: Vector3 = h[1]
		n.position = from + Vector3(0, -0.85 * (1.0 - k), 0)
		n.rotation.z += sin(t * 5.0 + from.x * 3.0) * 0.006 * k
	for s in skeletons:
		var r: SideRigs.Rig = s[0]
		var k2 := clampf((wake - float(s[2])) / 0.5, 0.0, 1.0)
		r.visible = k2 > 0.0
		var from2: Vector3 = s[1]
		r.position = from2 + Vector3(0, -2.3 * (1.0 - k2), 0)
		var way := Vector3(-0.2, 0.0, 0.6) - from2
		r.basis = Basis(Vector3.UP, atan2(-way.x, -way.z))
		if k2 > 0.0:
			r.drive({"x": 0.0, "t": t + from2.x, "face": 1.0, "state": "windup" if k2 > 0.95 else "idle", "air": false, "weapon": "sword", "aim": Vector2.RIGHT})
	for f in fumes:
		var node: Node3D = f[0]
		var ph := fposmod(t * 0.17 + float(f[3]), 1.0)
		node.position = (f[2] as Vector3) + Vector3(sin(t * 0.8 + float(f[3]) * 9.0) * 0.4, 0.3 + ph * 3.1, 0)
		# esce dalla terra APERTA: prima dell'errore non c'e' (passava davanti al viso e lasciava una riga nel cielo)
		var open_k := clampf((smoke_k - 0.15) / 0.85, 0.0, 1.0)
		node.visible = open_k > 0.01
		(f[1] as ShaderMaterial).set_shader_parameter("densita", float(f[4]) * open_k * sin(ph * PI))
	for mi in mists:
		(mi[0] as Node3D).position = (mi[1] as Vector3) + Vector3(sin(t * 0.16 + float(mi[2])) * 1.1, 0, 0)
	bolt.visible = cine.flash_a > 0.12
	for lm in lit_mats:
		(lm as ShaderMaterial).set_shader_parameter("lampo", cine.flash_a * 1.3)
	_update_lights(T)
	_pose_kilgore(T)
	_shadow_book()
	var grab := value("presa", T, 0.0)
	for g2 in grips:
		(g2[0] as Node3D).position.x = float(g2[3]) * 0.1 * (1.0 - grab)      # si stringono sul libro
		(g2[1] as Node3D).visible = grab < 0.5
		(g2[2] as Node3D).visible = grab >= 0.5
	if kil != null:
		fig_mat.set_shader_parameter("origine", kil.global_position)
	_subtitles(T)
	for bm in banks:
		(bm as ShaderMaterial).set_shader_parameter("tempo", t)
	var clean: bool = cine.edit and not cine.preview
	black.color = Color(0, 0, 0, 0.0 if clean else maxf(value("buio", T, 0.0), 1.0 - clampf(T / 0.9, 0.0, 1.0)))
	if not cine.edit:
		_simon(minf(maxf(dt, 0.0), 0.1))
		if phase == "off" or phase == "fatto":
			_skip(dt)
		else:
			held = 0.0
	if panel != null:
		panel.visible = phase != "off" and phase != "fatto"
		panel.queue_redraw()
		if panel.visible:
			subtitle.text = ""


func _pose_kilgore(T: float) -> void:
	if rig == null or kil == null or not kil.visible:
		return
	var flat := kil.position
	var moved := Vector2(flat.x - last_x.x, flat.z - last_x.z).length()
	last_x = flat
	if moved < 1.0:
		odo += moved
	rig.raise = value("braccia", T, 0.0)
	rig.mouth = value("bocca", T, 0.0)
	rig.hold = value("stretta", T, 0.0)
	rig.look_up = value("testa", T, 0.0)
	rig.turn_head = value("giro", T, 0.0)
	rig.eyes = value("occhi", T, 1.0)
	rig.glance = value("sguardo", T, 0.0)
	rig.drive({"x": odo, "t": t, "face": 1.0, "state": "idle", "air": false, "weapon": "", "aim": Vector2.RIGHT})


func cleanup() -> void:
	if mouse_shown and phase != "fatto":
		Input.mouse_mode = mouse_mode
	super.cleanup()
	sk.night_contour(0.0)
	sk.photo_fissa()
	rig = null
	kil = null
	skeletons.clear()
	hands.clear()
	grips.clear()
	lit_mats.clear()
	ink = null
	banks.clear()


## saltando prima delle parole si va dritti al gioco di memoria: quello si gioca sempre
func _skip(dt: float) -> void:
	var down := Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_ESCAPE) or Input.is_joy_button_pressed(0, JOY_BUTTON_A)
	held = held + maxf(dt, 0.0) if down else 0.0
	if held < SKIP_HOLD:
		return
	held = -1000.0 if phase == "off" else 0.0
	if phase == "off":
		cine.seek.call_deferred(gate_at() - 0.02)
	else:
		cine.skip.call_deferred()


# ------------------------------------------------------------------ il gioco di memoria
func gate_at() -> float:
	return float(cine.cut.get("simon", 12.4))


## la regia non va oltre l'istante delle parole finche' non le si e' dette
func gate(nt: float) -> float:
	if cine.edit or phase == "fatto" or nt < gate_at():
		return nt
	if phase == "off":
		held = 0.0
		round_n = 1
		_go("intro")
	return gate_at() - 0.001


func _go(next: String) -> void:
	phase = next
	phase_t = 0.0


func _simon(dt: float) -> void:
	if phase == "off" or phase == "fatto":
		return
	phase_t += dt
	match phase:
		"intro":
			if phase_t >= INTRO:
				_listen()
		"ascolta":
			var i := heard(phase_t).x
			if i >= syllables(round_n):
				pos_n = 0
				picked.clear()
				_ask()
			elif i != pos_n:
				pos_n = i
				_tone(i)
		"scegli":
			_read_choice()
			if phase == "scegli" and phase_t >= ANSWER_TIME:
				_miss(true)
		"sbaglio":
			if phase_t >= MISS:
				_listen()
		"tosse":
			if phase_t >= COUGH:
				_go("fatto")
				if mouse_shown:
					Input.mouse_mode = mouse_mode


var mouse_shown := false
var mouse_mode := Input.MOUSE_MODE_VISIBLE


func _listen() -> void:
	pos_n = 0
	_go("ascolta")
	_tone(0)


## ogni sillaba e' una nota del tema di "Incontri ravvicinati del terzo tipo" (re, mi, do, do un'ottava sotto, sol): il
## tema ricomincia ogni cinque sillabe, cosi' la formula intera lo canta e il giocatore lo ripete con le scelte
const MOTIVO := [293.66, 329.63, 261.63, 130.81, 196.0]
const NOTA_DURATA := 0.85
static var _note: Dictionary = {}


## la nota come suono (organo morbido: fondamentale e tre armoniche, attacco rapido, caduta lenta); si fa una volta sola
static func _nota(freq: float) -> AudioStreamWAV:
	if _note.has(freq):
		return _note[freq]
	var rate := 22050
	var n := int(float(rate) * NOTA_DURATA)
	var data := PackedByteArray()
	data.resize(n * 2)
	for k in n:
		var t := float(k) / float(rate)
		var env := minf(t / 0.03, 1.0) * exp(-t * 2.4) * minf((NOTA_DURATA - t) / 0.08, 1.0)
		var ph := TAU * freq * t
		var v := (sin(ph) + 0.45 * sin(2.0 * ph) + 0.2 * sin(3.0 * ph) + 0.08 * sin(4.0 * ph)) / 1.73
		data.encode_s16(k * 2, int(clampf(v * env, -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	_note[freq] = w
	return w


## ogni sillaba ha la sua nota del tema
func _tone(i: int) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = _nota(float(MOTIVO[i % MOTIVO.size()]))
	p.volume_db = -3.0
	gm.add_child(p)
	p.play()
	sounds.append(p)
	p.finished.connect(p.queue_free)


## quante sillabe hanno le prime "words" parole
static func syllables(words: int) -> int:
	var n := 0
	for w in mini(words, WORDS.size()):
		n += (WORDS[w][1] as Array).size()
	return n


## dove sta la sillaba numero i: (parola, posto nella parola)
static func place_of(i: int) -> Vector2i:
	var left := i
	for w in WORDS.size():
		var n: int = (WORDS[w][1] as Array).size()
		if left < n:
			return Vector2i(w, left)
		left -= n
	return Vector2i(WORDS.size() - 1, (WORDS.back()[1] as Array).size() - 1)


## la sillaba numero i, contando dall'inizio della formula
static func syllable(i: int) -> String:
	var place := place_of(i)
	return str(WORDS[place.x][1][place.y])


## quale sillaba si sta ascoltando all'istante "at" (x) e quanto ne e' passato, in millesimi (y)
func heard(at: float) -> Vector2i:
	var from := 0.0
	for i in syllables(round_n):
		var long := SHOW_EACH if i >= syllables(round_n - 1) else SHOW_OLD
		if at < from + long:
			return Vector2i(i, int((at - from) / long * 1000.0))
		from += long
	return Vector2i(syllables(round_n), 0)


## le scelte per la sillaba in posizione pos_n: la giusta e alcune gemelle pescate a caso, mescolate, con la giusta mai
## nella casella dell'ultima volta (non si puo' andare a memoria di posizione)
func _ask() -> void:
	var good := syllable(pos_n)
	var pool: Array = (TWINS[good] as Array).duplicate()
	options = [good]
	while options.size() < CHOICES:
		options.append(pool.pop_at(shuffle.randi_range(0, pool.size() - 1)))
	for i in range(options.size() - 1, 0, -1):
		var j := shuffle.randi_range(0, i)
		var tmp: Variant = options[i]
		options[i] = options[j]
		options[j] = tmp
	var here: int = options.find(good)
	if here == int(last_cell.get(pos_n, -1)):
		var other := (here + 1 + shuffle.randi_range(0, CHOICES - 2)) % CHOICES
		options[here] = options[other]
		options[other] = good
		here = other
	last_cell[pos_n] = here
	sel = shuffle.randi_range(0, CHOICES - 1)
	prev_keys = _keys()      # i tasti gia' giu' non contano
	prev_keys["ok"] = true
	_go("scegli")
	if not mouse_shown:
		mouse_shown = true
		mouse_mode = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _keys() -> Dictionary:
	var pad := func(b: int) -> bool: return Input.is_joy_button_pressed(0, b)
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	var out := {
		"sx": Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A) or pad.call(JOY_BUTTON_DPAD_LEFT) or stick.x < -0.55,
		"dx": Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D) or pad.call(JOY_BUTTON_DPAD_RIGHT) or stick.x > 0.55,
		"su": Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W) or pad.call(JOY_BUTTON_DPAD_UP) or stick.y < -0.55,
		"giu": Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S) or pad.call(JOY_BUTTON_DPAD_DOWN) or stick.y > 0.55,
		"ok": Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_SPACE) or pad.call(JOY_BUTTON_A),
		"click": Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)}
	for i in CHOICES:
		out["n%d" % i] = Input.is_key_pressed(KEY_1 + i) or Input.is_key_pressed(KEY_KP_1 + i)
	return out


func _read_choice() -> void:
	if bot.is_valid():
		if phase_t > 0.5:
			choose(int(bot.call(round_n, pos_n, options)))
		return
	var now := _keys()
	var hit := func(k: String) -> bool: return bool(now[k]) and not bool(prev_keys.get(k, false))
	var line := sel / COLUMNS
	var column := sel % COLUMNS
	if hit.call("sx") or hit.call("dx"):
		column = posmod(column + (1 if hit.call("dx") else -1), COLUMNS)
	if hit.call("su") or hit.call("giu"):
		line = posmod(line + 1, CHOICES / COLUMNS)
	sel = line * COLUMNS + column
	var chosen := -1
	for i in CHOICES:
		if hit.call("n%d" % i):
			chosen = i
	if hit.call("ok") and phase_t > 0.25:
		chosen = sel
	var mouse: Vector2 = panel.get_local_mouse_position()
	for i2 in rects.size():
		if (rects[i2] as Rect2).has_point(mouse):
			if Input.get_last_mouse_velocity().length() > 5.0:
				sel = i2
			if hit.call("click"):
				chosen = i2
	prev_keys = now
	if chosen >= 0:
		choose(chosen)


func choose(i: int) -> void:
	if phase != "scegli" or i < 0 or i >= options.size():
		return
	sel = i
	var last := round_n == WORDS.size() and pos_n == syllables(round_n) - 1
	if last:      # l'ultima sillaba esce in un colpo di tosse: comunque la si scelga
		play_sound("res://audio/rituale/tosse.wav", 0.0)
		cine.shk = maxf(cine.shk, 1.6)
		_go("tosse")
		return
	if str(options[i]) != syllable(pos_n):
		_miss(false)
		return
	picked.append(options[i])
	_tone(pos_n)
	pos_n += 1
	if pos_n < syllables(round_n):
		_ask()
		return
	round_n += 1
	_listen()


## un errore (o il tempo scaduto) fa ricominciare dalla prima sillaba
func _miss(timed_out: bool) -> void:
	late = timed_out
	mistakes += 1
	round_n = 1
	play_sound("res://audio/rituale/errore.wav", -3.0)
	cine.shk = maxf(cine.shk, 0.8)
	_go("sbaglio")


# ------------------------------------------------------------------ cio' che si vede durante le parole
func _text(text: String, y: float, size: int, col: Color) -> void:
	var font := Game.font()
	var localized := Loc.t(text).to_upper()
	size = _passo(size)
	var w := panel.size.x
	var p := Vector2(roundf((w - font.get_string_size(localized, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x) * 0.5), roundf(y))
	var o := float(size / 9)
	for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1)]:      # il contorno dei dialoghi (Hud._txt)
		panel.draw_string(font, p + d * o, localized, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(Hud.OUTLINE.r, Hud.OUTLINE.g, Hud.OUTLINE.b, col.a))
	panel.draw_string(font, p, localized, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


## il carattere e' a pixel, alto 9: solo multipli interi, se no le lettere si deformano
static func _passo(size: int) -> int:
	return maxi(9, int(roundf(size / 9.0)) * 9)


func _draw_panel() -> void:
	var w := panel.size.x
	var h := panel.size.y
	var small := maxi(10, int(h * 0.036))
	var big := maxi(18, int(h * 0.11))
	var gold := Color(1.0, 0.85, 0.45)
	var pale := Color(0.93, 0.93, 0.86)
	rects.clear()
	panel.draw_rect(Rect2(0, h * 0.62, w, h * 0.38), Color(0.0, 0.01, 0.04, 0.55))
	# le tre pietre: quante parole servono in questo giro e quante ne sono gia' uscite
	for i in WORDS.size():
		var at := Vector2(w * 0.5 + (i - 1) * h * 0.06, h * 0.075)
		panel.draw_circle(at, h * 0.014, Color(0, 0, 0, 0.6))
		panel.draw_circle(at, h * 0.01, gold if i < round_n else Color(0.3, 0.34, 0.45))
	match phase:
		"intro":
			_text("L'ANZIANO LE HA RIPETUTE TUTTA LA SERA.", h * 0.74, small, pale)
			_text("ASCOLTA LE SILLABE, E RIMETTILE IN ORDINE.", h * 0.82, small, gold)
		"ascolta":
			var now := heard(phase_t)
			var i2 := mini(now.x, syllables(round_n) - 1)
			var k := now.y / 1000.0
			var a := clampf(minf(k / 0.16, (1.0 - k) / 0.3), 0.0, 1.0)
			_text("LA VOCE DELL'ANZIANO NELLA TESTA (SILLABA %d DI %d)" % [i2 + 1, syllables(round_n)], h * 0.69, small, Color(pale.r, pale.g, pale.b, 0.85))
			# il ricordo e' confuso: la sillaba trema e si sdoppia
			var wobble := Vector2(sin(t * 31.0) + sin(t * 17.0), cos(t * 23.0)) * h * 0.004
			_text(syllable(i2), h * 0.84 + wobble.y * 2.0, big, Color(0.4, 0.6, 1.0, a * 0.35))
			_text(syllable(i2), h * 0.84, big, Color(gold.r, gold.g, gold.b, a * 0.92))
		"scegli", "sbaglio":
			# la formula che si ricompone: le sillabe di una parola unite dal trattino, le parole staccate
			var line := PackedStringArray()
			var at := 0
			for w2 in round_n:
				var word := PackedStringArray()
				for k2 in (WORDS[w2][1] as Array).size():
					word.append(str(picked[at]) if at < picked.size() else "__")
					at += 1
				line.append("-".join(word))
			_text("     ".join(line), h * 0.665, int(small * 1.25), gold)
			if phase == "sbaglio":
				_text("TROPPO TARDI: TI E' SCAPPATA." if late else "NO... NON ERA COSI'.", h * 0.82, int(small * 1.6), Color(1.0, 0.45, 0.4))
				_text("SI RICOMINCIA DALLA PRIMA SILLABA.", h * 0.9, small, pale)
				return
			# il tempo che resta, che si consuma
			var left := clampf(1.0 - phase_t / ANSWER_TIME, 0.0, 1.0)
			var bar := minf(w * 0.5, h * 0.8)
			panel.draw_rect(Rect2((w - bar) * 0.5, h * 0.693, bar, h * 0.009), Color(0.1, 0.12, 0.2, 0.9))
			panel.draw_rect(Rect2((w - bar * left) * 0.5, h * 0.693, bar * left, h * 0.009), Color(1.0, 0.4, 0.3).lerp(gold, clampf(left * 1.6 - 0.2, 0.0, 1.0)))
			var gap := h * 0.022
			var bw := minf((w * 0.9 - gap * (COLUMNS - 1)) / COLUMNS, h * 0.42)
			var bh := h * 0.092
			var first := (w - bw * COLUMNS - gap * (COLUMNS - 1)) * 0.5
			for i4 in options.size():
				var r := Rect2(first + (i4 % COLUMNS) * (bw + gap), h * (0.72 + 0.112 * (i4 / COLUMNS)), bw, bh)
				rects.append(r)
				var on := i4 == sel
				panel.draw_rect(r, Color(0.14, 0.2, 0.34, 0.95) if on else Color(0.04, 0.06, 0.13, 0.9))
				panel.draw_rect(r, gold if on else Color(0.35, 0.45, 0.65), false, maxf(1.0, h * 0.004))
				var font := Game.font()
				var fs := _passo(int(small * 1.35))
				panel.draw_string(font, r.position + Vector2(bh * 0.28, bh * 0.68), str(i4 + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, _passo(small), Color(0.6, 0.7, 0.9))
				panel.draw_string(font, r.position + Vector2(0, bh * 0.69), str(options[i4]), HORIZONTAL_ALIGNMENT_CENTER, bw, fs, Color.WHITE if on else pale)
			_text("1-6 O FRECCE E INVIO", h * 0.975, int(small * 0.75), Color(0.6, 0.68, 0.85))
		"tosse":      # qui solo il colpo di tosse: la formula, storpiata, la pronuncia Kilgore subito dopo nella scena
			var jit := sin(phase_t * 60.0) * h * 0.004 * clampf(1.2 - phase_t, 0.0, 1.0)
			_text("*COFF* *COFF*", h * 0.84 + jit, int(big * 0.75), Color(0.85, 0.92, 1.0))


# ------------------------------------------------------------------ luci vere e ombre
var moon_light: DirectionalLight3D
var portal_light: OmniLight3D
var bolt_light: OmniLight3D
var book_light: OmniLight3D
var hero_fill: OmniLight3D


## le pietre e il dolmen proiettano ombre vere (le mesh del cielo no)
func _ombre_scena(n: Node) -> void:
	if n is MeshInstance3D and n.has_meta("mat"):
		(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for ch in n.get_children():
		_ombre_scena(ch)


func _omni_r(at: Vector3, col: Color, energy: float, reach: float, shadow: bool) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.2
	l.shadow_enabled = shadow
	l.shadow_bias = 0.04
	l.position = at
	root.add_child(l)
	return l


## luna fredda alta e radente da dietro, bagliore del portale, candela sul libro, lampo, un filo di luce su chi recita
func _build_lights() -> void:
	moon_light = DirectionalLight3D.new()
	moon_light.light_color = Color(0.56, 0.66, 0.92)
	moon_light.light_energy = MOON_E
	moon_light.rotation_degrees = Vector3(-33, -45, 0)
	moon_light.shadow_enabled = true
	moon_light.shadow_bias = 0.01
	moon_light.shadow_normal_bias = 0.0
	moon_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon_light.directional_shadow_max_distance = 40.0
	root.add_child(moon_light)
	portal_light = _omni_r(Vector3(0.6, 1.3, -2.4), Color(0.35, 0.7, 1.0), 0.0, 9.0, true)
	book_light = _omni_r(Vector3(1.45, 1.7, 0.6), Color(1.0, 0.62, 0.3), 2.4, 9.0, true)
	bolt_light = _omni_r(Vector3(-1.0, 9.0, -2.0), Color(0.8, 0.88, 1.0), 0.0, 24.0, true)
	hero_fill = _omni_r(Vector3(-1.0, 2.2, 2.6), Color(0.6, 0.68, 0.95), 1.1, 6.0, false)


func _update_lights(T: float) -> void:
	if portal_light == null:
		return
	var glow := value("portale", T, 0.12) * (0.9 + 0.1 * sin(t * 21.0) * sin(t * 6.3))
	portal_light.light_energy = glow * 5.0
	bolt_light.light_energy = cine.flash_a * 14.0
	book_light.light_energy = 2.4 * (0.9 + 0.1 * sin(t * 13.0) * sin(t * 4.1))
