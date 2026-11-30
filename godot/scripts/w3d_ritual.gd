class_name W3DRitual
extends W3DDream
## IL RITUALE SBAGLIATO (omaggio a "L'armata delle tenebre"): la collina delle lapidi, il dolmen, il libro. La REGIA e'
## la cutscene "rituale" di cutscenes.json, modificabile con F6: inquadrature ("cam"), Kilgore, le mani in prima
## persona e il libro (attori), gesti, portale e morti (traccia "rito"), sottotitoli e suoni ("ev", "musica").
## All'istante "simon" della cutscene la regia si ferma e tocca al giocatore ripetere le parole dell'anziano:
## sono tre, ognuna con tre gemelle sbagliate. Alla terza arriva il colpo di tosse, qualunque cosa si scelga.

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
static var paint_stone := 0.5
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
var fumes: Array = []          # [nodo, materiale, partenza, fase]
var mists: Array = []          # [nodo, partenza, fase]
var bolt: Node3D
var black: ColorRect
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
	root = Node3D.new()
	root.name = "Rituale"
	sk.vp.add_child(root)
	root.position = base
	fig_mat = _moody(ClimbSet.make_material(2.0, 2.7, 1.25), 0.2, 0.24, 0.2, 1.5)
	bone_mat = _moody(ClimbSet.make_material(2.2, 1.7, 0.8), 0.14, 0.1, 0.2, 1.3)
	_build_set()
	_set_look.call_deferred()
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
	subtitle.set_anchors_preset(Control.PRESET_FULL_RECT)
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	subtitle.add_theme_font_override("font", Game.font())
	subtitle.add_theme_color_override("font_color", Color(0.96, 0.95, 0.88))
	subtitle.add_theme_color_override("font_outline_color", Color.BLACK)
	layer.add_child(subtitle)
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
	ClimbSet.night(m, base_l, front, top, rim)
	lit_mats.append(m)
	return m


func _b(m: ClimbSet.Mesher, at: Vector3, size: Vector3, col: Color, turn := Basis.IDENTITY) -> void:
	m.box(at / ClimbSet.V, turn, size / ClimbSet.V, col)


func _add_mesh(m: ClimbSet.Mesher, parent: Node3D, strength := 3.1) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m.mesh()
	mi.material_override = _mat_for(strength)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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


func _build_set() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1992
	_sky(rng)
	_landscape(rng)
	var m := ClimbSet.Mesher.new()
	_ground(m, rng)
	# la scalinata di pietra: gradini larghi, appena diversi
	for k in 32:
		var z2 := 4.0 + k * 0.5 + 0.25
		var top := stair_y(z2)
		var x2 := 0.3 - 1.9
		while x2 < 2.1:
			var w := rng.randf_range(1.1, 2.0)
			w = minf(w, 2.2 - x2)
			_b(m, Vector3(x2 + w * 0.5, top - 0.35, z2), Vector3(w - 0.04, 0.7, 0.52), ClimbSet.tone("#3e485c", rng.randf_range(0.9, 1.08)))
			x2 += w
	# poche lastre piatte davanti al dolmen
	for slab: Array in [[-1.1, 0.7, 1.5], [0.5, 0.3, 1.1], [0.2, 1.9, 1.3], [-0.3, 3.2, 1.7], [1.5, 2.6, 0.9], [-2.4, 1.7, 1.0], [0.8, -1.4, 1.6], [-2.1, -0.8, 1.1]]:
		_b(m, Vector3(slab[0], 0.0, slab[1]), Vector3(slab[2], 0.09, float(slab[2]) * rng.randf_range(0.55, 0.8)),
				ClimbSet.tone("#333e50", rng.randf_range(0.92, 1.08)), Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)))
	_dolmen(m, rng)
	_graves(m, rng)
	# l'albero enorme e contorto a sinistra, e pochi sterpi
	var trees := ClimbSet.new()
	var u := 1.0 / ClimbSet.V
	var black_wood := "#12121c"
	var trunk := [Vector3(-6.0, -0.4, -1.4), Vector3(-5.5, 1.5, -1.7), Vector3(-6.1, 3.0, -1.5), Vector3(-5.2, 4.3, -1.9)]
	for t2 in trunk.size() - 1:
		_stick(m, trunk[t2], trunk[t2 + 1], 0.85 - t2 * 0.2, ClimbSet.tone(black_wood, 1.0))
	for br: Array in [[1, Vector3(0.9, 0.7, 0.2), 3.0], [2, Vector3(-1.0, 0.6, 0.1), 3.2], [3, Vector3(0.7, 0.8, -0.1), 3.0], [3, Vector3(-0.5, 1.0, 0.0), 2.6], [2, Vector3(1.0, 0.25, 0.4), 2.2]]:
		trees._dead_tree(m, (trunk[br[0]] as Vector3) * u, br[1], float(br[2]) * u, 0.26 * u, 4, rng)
	for k2 in 4:      # le radici
		_stick(m, Vector3(-6.0, 0.35, -1.4), Vector3(-6.0, -0.1, -1.4) + Vector3.FORWARD.rotated(Vector3.UP, k2 * 1.7 + 0.4) * 1.5, 0.3, ClimbSet.tone(black_wood, 1.1))
	for bush: Vector3 in [Vector3(7.8, 0.0, -2.6), Vector3(-4.2, 0.0, 6.6), Vector3(5.4, 0.0, 9.4)]:
		var base0 := Vector3(bush.x, ground_y(bush.x, bush.z) - 0.1, bush.z)
		trees._dead_tree(m, base0 * u, Vector3(rng.randf_range(-0.2, 0.2), 1.0, rng.randf_range(-0.2, 0.2)), rng.randf_range(1.7, 2.6) * u, 0.1 * u, 3, rng)
	# i boschi in basso, nella valle
	for i3 in 210:
		var a3 := rng.randf() * TAU
		var d3 := rng.randf_range(12.0, 21.0)
		var at3 := Vector3(cos(a3) * d3, -4.8, sin(a3) * d3)
		if Vector2(at3.x + 10.5, at3.z + 19.5).length() > 7.0 and not (at3.z < -8.0 and absf(at3.x + 4.0) < 9.0):
			trees._pine(m, at3 * u, rng.randf_range(2.2, 5.0) * u, rng)
	_add_mesh(m, root)
	_build_portal()
	_build_dead(rng)
	_build_air(rng)


## la terra: grandi facce appena mosse, scura e quasi di un colore, perche' le sagome sopra si leggano
func _ground(m: ClimbSet.Mesher, rng: RandomNumberGenerator) -> void:
	var step_n := 1.0
	var nx := 36
	var nz := 38
	var grid: Array = []
	for j in nz + 1:
		var row: Array = []
		for i in nx + 1:
			var x := -18.0 + i * step_n + rng.randf_range(-0.22, 0.22)
			var z := -15.0 + j * step_n + rng.randf_range(-0.22, 0.22)
			var y := ground_y(x, z)
			y += rng.randf_range(-0.05, 0.015) if y > -0.4 else rng.randf_range(-0.22, 0.16)
			row.append(Vector3(x, y, z))
		grid.append(row)
	for j2 in nz:
		for i2 in nx:
			var a: Vector3 = grid[j2][i2]
			var b: Vector3 = grid[j2][i2 + 1]
			var c: Vector3 = grid[j2 + 1][i2 + 1]
			var d: Vector3 = grid[j2 + 1][i2]
			var col := ClimbSet.tone("#27303f", rng.randf_range(0.93, 1.07) * (1.0 if a.y > -0.6 else 0.82))
			m.tri(a, b, c, col)
			m.tri(a, c, d, col)
	_b(m, Vector3(0, -5.1, 3.0), Vector3(80, 0.3, 80), ClimbSet.tone("#10161e", 1.0))


func _stick(m: ClimbSet.Mesher, from: Vector3, to: Vector3, thick: float, col: Color) -> void:
	var d := to - from
	var n := d.normalized()
	var side := n.cross(Vector3.RIGHT if absf(n.x) < 0.9 else Vector3.BACK).normalized()
	_b(m, (from + to) * 0.5, Vector3(thick, d.length() + thick * 0.4, thick), col, Basis(side, n, side.cross(n)))


## il dolmen: due pilastri di pietre, le lastre impilate in cima e, davanti, il masso su cui sta il libro
func _dolmen(m: ClimbSet.Mesher, rng: RandomNumberGenerator) -> void:
	for px: float in [-0.75, 1.95]:
		var y := 0.0
		while y < 2.45:
			var h := rng.randf_range(0.6, 0.85)
			h = minf(h, 2.5 - y)
			_b(m, Vector3(px + rng.randf_range(-0.05, 0.05), y + h * 0.5, -2.7), Vector3(rng.randf_range(0.82, 0.96), h - 0.035, rng.randf_range(0.86, 1.0)),
					ClimbSet.tone("#566076", rng.randf_range(0.86, 1.06)), Basis(Vector3.UP, rng.randf_range(-0.14, 0.14)))
			y += h
	for slab: Array in [[2.65, 4.3, 0.42, 1.7, 0.03], [3.06, 3.5, 0.34, 1.4, -0.05], [3.37, 2.3, 0.28, 1.15, 0.07]]:
		_b(m, Vector3(0.6, slab[0], -2.7), Vector3(slab[1], slab[2], slab[3]), ClimbSet.tone("#5c667c", rng.randf_range(0.92, 1.06)),
				Basis(Vector3.BACK, float(slab[4])) * Basis(Vector3.UP, rng.randf_range(-0.08, 0.08)))
	_b(m, Vector3(1.45, 0.4, 0.25), Vector3(0.75, 0.8, 0.65), ClimbSet.tone("#465064", 0.9), Basis(Vector3.UP, 0.3))
	_b(m, Vector3(1.45, 0.89, 0.25), Vector3(1.3, 0.2, 1.0), ClimbSet.tone("#606a80", 1.0), Basis(Vector3.UP, 0.18))


## il cimitero tutto intorno, come nel film: obelischi, lapidi e croci dalle sagome pulite. Davanti all'obiettivo
## resta sgombro; i piu' alti stanno in fondo
func _graves(m: ClimbSet.Mesher, rng: RandomNumberGenerator) -> void:
	for o: Array in [[-4.5, -4.9, 3.7], [4.3, -4.3, 4.4], [-2.4, -7.0, 2.8], [3.1, -7.3, 3.2], [6.7, -5.4, 3.5], [-7.4, -4.6, 3.0],
			[6.9, -0.7, 2.7], [-7.5, 1.3, 2.4], [5.7, 2.9, 1.9], [-3.9, 8.2, 2.5], [4.3, 11.6, 2.3], [-4.8, 14.6, 2.0], [9.6, -3.0, 2.6], [-0.6, -8.3, 2.0]]:
		_obelisk(m, Vector3(o[0], ground_y(o[0], o[1]) - 0.12, o[1]), o[2], rng)
	var stones := [[-3.2, -3.5], [-4.9, -2.9], [-1.9, -5.3], [2.7, -4.8], [4.0, -2.5], [5.4, -3.3], [4.6, 0.6], [3.7, 1.8], [6.0, 1.2], [-4.4, 1.8],
			[-5.6, 0.0], [-3.5, 3.1], [-5.8, 2.9], [5.2, -1.2], [1.4, -5.9], [-6.2, -3.4], [3.4, -6.0], [-3.6, -6.1], [7.8, 0.4], [-7.9, -1.6],
			[-2.9, 5.6], [3.2, 6.1], [-3.2, 7.1], [3.6, 7.9], [-2.9, 10.2], [3.3, 9.4], [-3.5, 12.4], [3.0, 13.4], [-3.0, 16.2], [3.4, 15.9],
			[-5.4, 4.8], [5.9, 4.4], [7.2, -3.4], [-9.0, -3.0]]
	for i in stones.size():
		var x: float = stones[i][0]
		var z: float = stones[i][1]
		var sp := Vector3(x, ground_y(x, z), z)
		var turn := Basis(Vector3.UP, rng.randf_range(-0.28, 0.28)) * Basis(Vector3.BACK, rng.randf_range(-0.13, 0.13))
		var col := ClimbSet.tone("#525c72", rng.randf_range(0.84, 1.1))
		var h := rng.randf_range(0.85, 1.35)
		_b(m, sp + Vector3(0, 0.03, 0), Vector3(0.92, 0.18, 0.5), col.darkened(0.3), turn)      # lo zoccolo
		if i % 3 == 1:      # croce
			_b(m, sp + turn * Vector3(0, h * 0.6, 0), Vector3(0.2, h * 1.2, 0.17), col, turn)
			_b(m, sp + turn * Vector3(0, h * 0.86, 0), Vector3(0.74, 0.19, 0.17), col, turn)
		else:      # lapide dalla cima tonda
			var wide := rng.randf_range(0.56, 0.74)
			_b(m, sp + turn * Vector3(0, h * 0.42, 0), Vector3(wide, h * 0.84, 0.2), col, turn)
			for step_n in 3:
				var shrink: float = [0.88, 0.66, 0.36][step_n]
				_b(m, sp + turn * Vector3(0, h * 0.84 + 0.045 + step_n * 0.085, 0), Vector3(wide * shrink, 0.09, 0.2), col, turn)


## un obelisco: lo zoccolo a due gradini, il fusto che si assottiglia e la punta
func _obelisk(m: ClimbSet.Mesher, at: Vector3, tall: float, rng: RandomNumberGenerator) -> void:
	var turn := Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)) * Basis(Vector3.BACK, rng.randf_range(-0.045, 0.045))
	var col := ClimbSet.tone("#57627a", rng.randf_range(0.86, 1.08))
	var wide := 0.14 + tall * 0.055
	_b(m, at + turn * Vector3(0, 0.14, 0), Vector3(wide * 3.1, 0.3, wide * 3.1), col.darkened(0.22), turn)
	_b(m, at + turn * Vector3(0, 0.42, 0), Vector3(wide * 2.4, 0.3, wide * 2.4), col.darkened(0.1), turn)
	var low := 0.55
	var high := tall * 0.88
	var top := wide * 0.62
	var corner := func(r: float, y: float, k: int) -> Vector3:
		return at + turn * Vector3(r if k == 1 or k == 2 else -r, y, r if k >= 2 else -r)
	for k2 in 4:
		var n := (k2 + 1) % 4
		var face: Color = col.darkened(0.07 * (k2 % 2))
		m.quad(corner.call(wide, low, k2), corner.call(wide, low, n), corner.call(top, high, n), corner.call(top, high, k2), face)
		m.tri(corner.call(top, high, k2), corner.call(top, high, n), at + turn * Vector3(0, tall, 0), face.lightened(0.08))


static var _noise: FastNoiseLite


## rumore morbido 0..1
static func noise3(p: Vector3) -> float:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.noise_type = FastNoiseLite.TYPE_VALUE
		_noise.frequency = 1.0
		_noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	return clampf(_noise.get_noise_3dv(p) * 0.5 + 0.5, 0.0, 1.0)


## il cielo: una volta liscia, accesa in basso e nera in alto, con la luna e le stelle
func _sky(rng: RandomNumberGenerator) -> void:
	var m := ClimbSet.Mesher.new()
	var bands := [[-6.0, Color(0.07, 0.16, 0.29)], [-1.0, Color(0.11, 0.25, 0.42)], [2.5, Color(0.065, 0.16, 0.3)],
			[6.0, Color(0.025, 0.065, 0.15)], [11.0, Color(0.008, 0.022, 0.065)], [18.0, Color(0.003, 0.008, 0.028)], [32.0, Color(0.001, 0.003, 0.012)]]
	for s in 48:
		var a0 := TAU * s / 48.0
		var a1 := TAU * (s + 1) / 48.0
		var p0 := Vector3(sin(a0), 0, cos(a0)) * 37.0
		var p1 := Vector3(sin(a1), 0, cos(a1)) * 37.0
		for i in bands.size() - 1:
			var low: Color = bands[i][1]
			var high: Color = bands[i + 1][1]
			var y0: float = bands[i][0]
			var y1: float = bands[i + 1][0]
			_tint(m, [p0 + Vector3(0, y0, 4), p1 + Vector3(0, y0, 4), p1 + Vector3(0, y1, 4), p0 + Vector3(0, y1, 4)], [low, low, high, high])
	_box(root, Vector3(0, 32.0, 4.0), Vector3(90, 0.2, 90), _paint(Color(0.001, 0.003, 0.012)))
	_flat_mesh(m)
	var star := _paint(Color(0.7, 0.82, 1.0))
	for i3 in 170:
		var a2 := rng.randf() * TAU
		_box(root, Vector3(sin(a2) * 36.4, rng.randf_range(5.0, 26.0), cos(a2) * 36.4 + 4.0), Vector3.ONE * rng.randf_range(0.035, 0.12), star)
	_moon(Vector3(8.6, 10.2, -28.0), 1.35)
	# il chiarore basso alle spalle: e' lui che trasforma lapidi, albero e figure in sagome
	_soft(root, Vector3(1.5, 0.6, -33.0), Vector2(46.0, 15.0), Color(0.2, 0.46, 0.78, 0.6))
	_soft(root, Vector3(0.6, 0.4, -15.0), Vector2(15.0, 5.5), Color(0.28, 0.58, 0.9, 0.36))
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


## quattro triangoli colorati per vertice (sfumature lisce)
func _tint(m: ClimbSet.Mesher, p: Array, c: Array) -> void:
	m.used = true
	for i: int in [0, 1, 2, 0, 2, 3]:
		m.st.set_color(c[i])
		m.st.add_vertex(p[i])


## una mesh a tinte dipinte: niente luci ne' foschia del gioco
func _flat_mesh(m: ClimbSet.Mesher) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m.mesh()
	var mat0 := _paint(Color.WHITE)
	mat0.vertex_color_use_as_albedo = true
	mat0.vertex_color_is_srgb = true
	mat0.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## la luna: un disco di quadretti con i suoi mari, e l'alone
func _moon(at: Vector3, r: float) -> void:
	var m := ClimbSet.Mesher.new()
	var side := r / 13.0
	for x in range(-13, 14):
		for y in range(-13, 14):
			var d := Vector2(x, y).length() / 13.0
			if d > 1.0:
				continue
			var sea := noise3(Vector3(x * 0.24, y * 0.24, 4.0))
			var k := 1.0 - maxf(sea - 0.5, 0.0) * 0.75 - d * d * 0.16
			var c := Color(0.82 * k, 0.9 * k, 1.0 * k)
			var o := at + Vector3(x * side, y * side, 0)
			_tint(m, [o, o + Vector3(side, 0, 0), o + Vector3(side, side, 0), o + Vector3(0, side, 0)], [c, c, c, c])
	_flat_mesh(m)
	_soft(root, at + Vector3(0, 0, -0.4), Vector2.ONE * r * 5.5, Color(0.3, 0.52, 0.85, 0.42))


## lontano: quattro file di monti sempre piu' chiari (l'aria li sbiadisce), con la foschia nelle conche, e la valle di
## Vespra con le finestre accese e il Campanile Caduto: e' verso di li' che andranno i morti
func _landscape(rng: RandomNumberGenerator) -> void:
	var ridges := [[23.0, -2.9, 2.2, Color(0.008, 0.018, 0.04), Color(0.035, 0.085, 0.16)],
			[27.5, -1.7, 3.2, Color(0.016, 0.038, 0.078), Color(0.06, 0.14, 0.25)],
			[31.0, -0.4, 4.6, Color(0.032, 0.072, 0.14), Color(0.085, 0.19, 0.33)],
			[34.5, 0.8, 6.2, Color(0.05, 0.11, 0.2), Color(0.1, 0.22, 0.37)]]
	for i in ridges.size():
		var row: Array = ridges[i]
		var m := ClimbSet.Mesher.new()
		var rad: float = row[0]
		var prev := Vector3.ZERO
		for s in 241:
			var a := TAU * s / 240.0
			var ring := Vector3(cos(a), 0, sin(a)) * 2.0
			var shape := noise3(ring * 2.3 + Vector3(i * 7.0, 0, 0)) * 0.62 + noise3(ring * 6.5 + Vector3(0, i * 11.0, 0)) * 0.28 \
					+ noise3(ring * 19.0) * 0.1
			var top: float = float(row[1]) + pow(shape, 1.7) * float(row[2]) * 1.5
			var p := Vector3(sin(a) * rad, top, cos(a) * rad + 4.0)
			if s > 0:
				var dark: Color = row[3]
				var mist: Color = row[4]
				var crest := dark.lerp(mist, 0.12)
				_tint(m, [Vector3(prev.x, -6.5, prev.z), Vector3(p.x, -6.5, p.z), Vector3(p.x, p.y - 2.6, p.z), Vector3(prev.x, prev.y - 2.6, prev.z)], [mist, mist, dark, dark])
				_tint(m, [Vector3(prev.x, prev.y - 2.6, prev.z), Vector3(p.x, p.y - 2.6, p.z), p, prev], [dark, dark, crest, crest])
			prev = p
		_flat_mesh(m)
	_village(rng, Vector3(-10.5, -0.75, -19.5))


func _village(rng: RandomNumberGenerator, at: Vector3) -> void:
	var m := ClimbSet.Mesher.new()
	var wall := ClimbSet.tone("#1c2638", 1.0)
	var roof := ClimbSet.tone("#10172a", 1.0)
	var lit := _paint(Color(1.0, 0.62, 0.22))
	for k1 in 5:      # il colle su cui sta
		_b(m, at + Vector3(0, -0.35 - k1 * 0.9, 0), Vector3(9.6 + k1 * 2.4, 0.9, 5.4 + k1 * 1.5), ClimbSet.tone("#0e1626", 1.0 - k1 * 0.07), Basis(Vector3.UP, k1 * 0.13))
	for i in 26:
		var p := at + Vector3(rng.randf_range(-4.6, 4.6), 0.0, rng.randf_range(-2.6, 2.6))
		var w := rng.randf_range(0.5, 1.0)
		var h := rng.randf_range(0.45, 0.95)
		var turn := Basis(Vector3.UP, rng.randf_range(-0.5, 0.5))
		_b(m, p + Vector3(0, h * 0.5, 0), Vector3(w, h, w * 0.8), wall.darkened(rng.randf() * 0.25), turn)
		for step_n in 3:      # il tetto a punta, a gradoni
			_b(m, p + Vector3(0, h + 0.07 + step_n * 0.13, 0), Vector3(w * (1.05 - step_n * 0.34), 0.14, w * 0.86), roof, turn)
		if rng.randf() < 0.62:
			_box(root, p + turn * Vector3(rng.randf_range(-w * 0.3, w * 0.3), h * 0.55, w * 0.42), Vector3(0.09, 0.13, 0.03), lit)
	var tower := at + Vector3(2.9, 0.0, -1.0)      # il campanile spezzato
	_b(m, tower + Vector3(0, 1.7, 0), Vector3(0.75, 3.4, 0.75), wall)
	_b(m, tower + Vector3(-0.2, 3.65, 0), Vector3(0.34, 0.6, 0.75), wall)
	_b(m, tower + Vector3(0.26, 3.5, 0), Vector3(0.22, 0.26, 0.75), wall)
	_box(root, tower + Vector3(0, 2.7, 0.39), Vector3(0.16, 0.34, 0.03), lit)
	_add_mesh(m, root, 3.0)
	_soft(root, at + Vector3(0.4, 0.9, 3.2), Vector2(9.0, 2.8), Color(0.8, 0.44, 0.14, 0.24))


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
		var m := ClimbSet.Mesher.new()
		var col := ClimbSet.tone(BONE, rng.randf_range(0.75, 1.0))
		_stick(m, Vector3(0, -0.5, 0), Vector3(0.03, 0.18, 0), 0.11, col)
		_b(m, Vector3(0.03, 0.25, 0), Vector3(0.24, 0.18, 0.09), col)
		for f in 4:
			var fx := -0.07 + f * 0.065
			var mid := Vector3(fx * 1.7, 0.47 - absf(f - 1.5) * 0.03, rng.randf_range(-0.03, 0.05))
			_stick(m, Vector3(fx, 0.32, 0), mid, 0.045, col)
			_stick(m, mid, mid + Vector3(fx * 0.3, 0.09, 0.12), 0.037, col)
		_stick(m, Vector3(0.13, 0.22, 0), Vector3(0.28, 0.32, 0.06), 0.05, col)
		_add_mesh(m, n, 2.3)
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
			n.add_child(rig)
		"mani":
			_build_hands(n)
		"libro":
			_build_book(n)
	n.visible = false
	sk.vp.add_child(n)
	return n


## le due mani a cubi di Kilgore, nude, che entrano dal basso (-Z = avanti). Arrivano di taglio, coi
## palmi uno di fronte all'altro, e si chiudono sui fianchi del libro: pollici sulla copertina, dita sotto. Il libro e'
## largo +-0.28, alto da -0.11 a 0.11 e sta 0.28 celle davanti ai polsi (le chiavi di "mani" e "libro" lo rispettano)
func _build_hands(n: Node3D) -> void:
	grips.clear()
	for s0: float in [-1.0, 1.0]:
		var skin := ClimbSet.tone("#c8a080", 1.0)
		var cloth := ClimbSet.tone("#34284a", 1.0)
		var wrist := Vector3(s0 * 0.35, -0.02, 0.07)
		var side := Node3D.new()
		n.add_child(side)
		side.position = Vector3(0, 0.05, 0)
		var states: Array = []
		for closed in [false, true]:
			var m := ClimbSet.Mesher.new()
			_stick(m, wrist + Vector3(s0 * 0.34, -0.32, 0.75), wrist + Vector3(s0 * 0.02, -0.03, 0.14), 0.15, cloth)
			_stick(m, wrist + Vector3(s0 * 0.17, -0.16, 0.44), wrist + Vector3(s0 * 0.01, -0.015, 0.11), 0.2, cloth.lightened(0.07))
				# il palmo, in piedi contro il fianco
			_stick(m, wrist + Vector3(0, 0, 0.04), Vector3(s0 * 0.33, -0.01, -0.04), 0.11, skin)
			_b(m, Vector3(s0 * 0.33, -0.005, -0.07), Vector3(0.078, 0.2, 0.18), skin)
			for f in 4:
				var z := -0.015 - f * 0.052
				var tint := skin.darkened(0.06 * (f % 2))
				if closed:      # la nocca sporge, il dito scende lungo il fianco e rientra sotto il libro
					var knuckle := Vector3(s0 * 0.355, 0.035 - f * 0.004, z - 0.04)
					var corner := Vector3(s0 * 0.325, -0.14, z - 0.045)
					_stick(m, Vector3(s0 * 0.34, 0.03, z), knuckle, 0.047, tint)
					_stick(m, knuckle, corner, 0.047, tint)
					_stick(m, corner, Vector3(s0 * (0.19 + 0.012 * f), -0.145, z - 0.05), 0.043, tint)
				else:           # dita in avanti, appena curve verso l'interno, una sopra l'altra
					var y := 0.065 - f * 0.052
					var mid := Vector3(s0 * 0.34, y, -0.24 + absf(f - 1.2) * 0.012)
					_stick(m, Vector3(s0 * 0.335, y, -0.13), mid, 0.045, tint)
					_stick(m, mid, mid + Vector3(-s0 * 0.04, -0.008, -0.085), 0.04, tint)
			# il pollice: alto e aperto, poi appoggiato sopra la copertina
			if closed:
				_stick(m, Vector3(s0 * 0.335, 0.08, 0.0), Vector3(s0 * 0.275, 0.155, -0.07), 0.075, skin)
				_stick(m, Vector3(s0 * 0.275, 0.155, -0.07), Vector3(s0 * 0.16, 0.148, -0.135), 0.064, skin)
			else:
				_stick(m, Vector3(s0 * 0.33, 0.08, -0.01), Vector3(s0 * 0.285, 0.18, -0.08), 0.075, skin)
				_stick(m, Vector3(s0 * 0.285, 0.18, -0.08), Vector3(s0 * 0.235, 0.205, -0.17), 0.062, skin)
			states.append(_add_mesh(m, side, 2.9))
		grips.append([side, states[0], states[1], s0])


## il libro: cuoio spesso, angoli di metallo e il sigillo a forma di campana
func _build_book(n: Node3D) -> void:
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
	_pose_kilgore(T)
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


## ogni parola ha il suo rintocco; le sillabe salgono di tono
func _tone(i: int) -> void:
	var place := place_of(i)
	play_sound("res://audio/rituale/parola%d.wav" % (place.x + 1), -4.0)
	if not sounds.is_empty() and is_instance_valid(sounds.back()):
		(sounds.back() as AudioStreamPlayer).pitch_scale = 1.0 + 0.14 * place.y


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
	var w := panel.size.x
	panel.draw_string_outline(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, w, size, maxi(3, size / 4), Color(0, 0, 0, col.a))
	panel.draw_string(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, w, size, col)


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
				var fs := int(small * 1.35)
				panel.draw_string(font, r.position + Vector2(bh * 0.28, bh * 0.68), str(i4 + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, small, Color(0.6, 0.7, 0.9))
				panel.draw_string(font, r.position + Vector2(0, bh * 0.69), str(options[i4]), HORIZONTAL_ALIGNMENT_CENTER, bw, fs, Color.WHITE if on else pale)
			_text("1-6 O FRECCE E INVIO", h * 0.975, int(small * 0.75), Color(0.6, 0.68, 0.85))
		"tosse":      # qui solo il colpo di tosse: la formula, storpiata, la pronuncia Kilgore subito dopo nella scena
			var jit := sin(phase_t * 60.0) * h * 0.004 * clampf(1.2 - phase_t, 0.0, 1.0)
			_text("*COFF* *COFF*", h * 0.84 + jit, int(big * 0.75), Color(0.85, 0.92, 1.0))
