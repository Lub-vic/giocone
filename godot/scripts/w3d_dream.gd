class_name W3DDream
extends RefCounted
## I MESSAGGI NEL SONNO (STORIA.md; omaggio a "Il signore del male"). Qui stanno la scenografia della ripresa (la
## cappella del Cimitero Piangente con il portone acceso e la sagoma in controluce), l'effetto del nastro e la regola di quando arrivano. La REGIA e' la
## cutscene "sogno" di cutscenes.json, modificabile con F6: inquadrature ("cam"), porta e sagoma (attori), nastro e luce
## (traccia "nastro"), sottotitoli e suoni (righe "ev" e "musica"). Nessuna voce: il messaggio si legge (scelta dell'utente).
## La ripresa e' sempre la stessa: ogni messaggio ne mostra un pezzo piu' lungo e piu' pulito ("versioni").

const SEEN := "sogni"          # persist: quanti messaggi sono gia' arrivati
const SEEN_AT := "sogno_quando"      # persist: tempo di gioco dell'ultimo
const MESSAGES := 6
const HEIGHT := 420.0          # la scenografia sta in alto, fuori dalla vista del mondo
const SKIP_HOLD := 1.3         # si salta solo tenendo premuto

static var level := MESSAGES   # quale messaggio si sta per mostrare (lo legge W3DCine alla partenza)

var cine                       # W3DCine che dirige la scena
var sk                         # W3DSkin
var gm                         # Main
var root: Node3D
var base := Vector3.ZERO
var version := {}
var rect: ColorRect
var mat: ShaderMaterial
var glow_mats: Array = []      # [materiale, colore a luce piena]
var smoke_mats: Array = []
var smoke: Array = []          # [nodo, posizione di partenza, fase]
var sounds: Array = []
var subtitle: Label
var held := 0.0
var t := 0.0


# ------------------------------------------------------------------ quando arrivano
## il messaggio n puo' arrivare? Uno per grande tappa: il racconto si completa verso la fine
static func unlocked(m, n: int) -> bool:
	if not m.persist["bosses"].has("boss_jailer"):
		return false
	var step: int = m.journey_step()
	var act: int = Campaign.index(m) if step >= m.JOURNEY_N else -1
	match n:
		1:
			return Story.village_free(m)
		2:
			return step > Missions.RADURA_STAGE or Story.is_done(m, "radura_done")
		3:
			return act > _act_index("a2_fuga")          # finito l'Atto II
		4:
			return act >= _act_index("a4_anziano")      # finito l'Atto III
		5:
			return act > _act_index("a4_fratture")
		6:
			return act >= _act_index("a5_sogno")        # prima dell'ultima discesa
	return false


static func _act_index(id: String) -> int:
	return Campaign.list().find(Campaign.find(id))


static func seen(m) -> int:
	return int(m.persist.get(SEEN, 0))


## la storia aspetta la fine della trasmissione (tappa "sogno" di atti.json)?
static func awaited(m) -> bool:
	return str(Campaign.step(m).get("tipo", "")) == "sogno" and seen(m) < MESSAGES


## i messaggi sono RADI: fra due passa almeno un certo tempo di gioco, anche riposando spesso
static func too_soon(m) -> bool:
	if not m.persist.has(SEEN_AT):
		return false
	var gap := float(Campaign.config("sogni", "minuti_fra_due", 25.0)) * 60.0
	return float(m.persist.get("play_t", 0.0)) - float(m.persist[SEEN_AT]) < gap


## il messaggio che arriva al prossimo riposo (0 = nessuno). Quando la storia aspetta il finale arriva subito la ripresa
## completa, che contiene anche i pezzi non ancora visti: non servono mai piu' riposi di fila.
static func pending(m) -> int:
	if m.run_mode or m.area != "world":
		return 0
	if awaited(m):
		return MESSAGES
	var n := seen(m) + 1
	return n if n <= MESSAGES and unlocked(m, n) and not too_soon(m) else 0


## fa partire il messaggio n; false se qui non si puo' (resta in attesa del prossimo riposo)
static func play(m, n: int, on_done: Callable) -> bool:
	if not m.skin is W3DSkin:
		return false
	level = n
	if not (m.skin as W3DSkin).start_cine("sogno"):
		return false
	(m.skin as W3DSkin).cine.on_done = on_done
	return true


# ------------------------------------------------------------------ allestimento
func setup(c) -> bool:
	cine = c
	sk = c.sk
	gm = c.gm
	var at: Vector2 = gm.player.position / 16.0
	base = Vector3(at.x, HEIGHT, at.y)
	version = {}
	var all: Array = c.cut.get("versioni", [])
	if not c.edit and level >= 1 and level <= all.size():
		version = all[level - 1]
		c.cut["dur"] = minf(float(version.get("fino", c.cut["dur"])), float(c.cut["dur"]))
	root = Node3D.new()
	root.name = "Sogno"
	sk.vp.add_child(root)
	root.position = base
	_build_set()
	var anchors := {"S": Vector3.ZERO, "PORTA": Vector3(0, 1.5, -0.2), "CROCE": Vector3(0, 8.9, -7.5), "FIANCO": Vector3(-2.2, 1.7, -2.4)}
	c.anchors.clear()
	for k in anchors:
		c.anchors[k] = {"p": base + (anchors[k] as Vector3), "yaw": 0.0}
	return true


## l'effetto del nastro sta sul livello della cutscene, sotto il lampo
func overlay(layer: CanvasLayer) -> void:
	rect = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/sogno_nastro.gdshader")
	rect.material = mat
	layer.add_child(rect)
	layer.move_child(rect, 0)
	# i sottotitoli stanno sopra il nastro, nitidi
	subtitle = Label.new()
	subtitle.set_anchors_preset(Control.PRESET_FULL_RECT)
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	subtitle.add_theme_font_override("font", Game.font())
	subtitle.add_theme_color_override("font_color", Color(0.96, 0.95, 0.88))
	subtitle.add_theme_color_override("font_outline_color", Color.BLACK)
	layer.add_child(subtitle)


func cleanup() -> void:
	for s in sounds:
		if is_instance_valid(s):
			s.queue_free()
	sounds.clear()
	if root != null and is_instance_valid(root):
		root.queue_free()
	root = null


## materiale a tinta piena: la luce della scena e' dipinta, non dipende dall'ora del gioco
func _paint(col: Color, add := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.disable_fog = true
	if col.a < 1.0 or add:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


func _box(parent: Node3D, pos: Vector3, size: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


## disco morbido (bagliore o sbuffo di fumo) rivolto alla camera
func _soft(parent: Node3D, pos: Vector3, size: Vector2, col: Color, add := true) -> StandardMaterial3D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.0)])
	var tx := GradientTexture2D.new()
	tx.gradient = g
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5)
	tx.fill_to = Vector2(1.0, 0.5)
	var m := _paint(col, add)
	m.albedo_texture = tx
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	parent.add_child(mi)
	return m


func _build_set() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1985
	# cielo della sera: fasce di grigio azzurro, piu' chiare in basso
	for i in 12:
		var k := i / 11.0
		_box(root, Vector3(0, -2.0 + i * 2.6, -9.0), Vector3(70, 2.65, 0.2), _paint(Color(0.34, 0.43, 0.56).lerp(Color(0.2, 0.27, 0.4), k)))
	_box(root, Vector3(0, -0.15, 3.0), Vector3(60, 0.3, 24), _paint(Color(0.05, 0.035, 0.04)))      # terra
	_build_chapel()
	var stone := _paint(Color(0.2, 0.2, 0.23))
	for gr: Array in [[-4.4, 0.4, 0.9], [-3.7, -2.2, 0.7], [-5.6, -1.0, 1.15], [3.9, 0.9, 0.75], [4.8, -1.6, 1.05], [5.9, 0.2, 0.65]]:
		var lean := rng.randf_range(-0.14, 0.14)      # le lapidi del cimitero attorno
		_box(root, Vector3(gr[0], float(gr[2]) * 0.5, gr[1]), Vector3(0.55, gr[2], 0.16), stone, Vector3(0, 0, lean))
		_box(root, Vector3(float(gr[0]) - lean * float(gr[2]), float(gr[2]) + 0.06, gr[1]), Vector3(0.36, 0.14, 0.16), stone, Vector3(0, 0, lean))
	# la luce nel vano della porta (il rettangolo e la punta dell'arco della cappella) e il fumo
	for gq: Array in [[Vector3(0, 1.31, -0.13), Vector3(1.36, 2.14, 0.02), Vector3.ZERO],
			[Vector3(0, 2.25, -0.135), Vector3(0.94, 0.94, 0.02), Vector3(0, 0, PI * 0.25)]]:
		var gm0 := _paint(Color(0.13, 0.34, 0.64))
		_box(root, gq[0], gq[1], gm0, gq[2])
		glow_mats.append([gm0, Color(0.13, 0.34, 0.64)])
	for g2: Array in [[Vector3(0.08, 1.3, -0.1), Vector2(1.7, 2.6), Color(0.4, 0.78, 1.0, 1.0)],
			[Vector3(-0.05, 0.85, -0.09), Vector2(1.1, 1.5), Color(0.74, 0.95, 1.0, 0.95)],
			[Vector3(0.0, 1.5, 0.45), Vector2(3.0, 3.6), Color(0.1, 0.24, 0.55, 0.22)],
			[Vector3(0.0, 0.35, 1.0), Vector2(2.8, 0.9), Color(0.16, 0.34, 0.65, 0.22)]]:
		glow_mats.append([_soft(root, g2[0], g2[1], g2[2]), g2[2]])
	for i5 in 14:
		var p := Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0.4, 2.3), rng.randf_range(-0.095, -0.06))
		var bright: bool = i5 % 3 != 0
		var col := Color(0.62, 0.82, 1.0, 0.26) if bright else Color(0.02, 0.05, 0.13, 0.5)
		var sm := _soft(root, p, Vector2.ONE * rng.randf_range(0.45, 0.95), col, bright)
		smoke_mats.append([sm, col])
		smoke.append([root.get_child(root.get_child_count() - 1), p, rng.randf_range(0.0, TAU)])
	_build_fence()


## la cappella del Cimitero Piangente, costruita dallo STESSO codice che la costruisce nel mondo (W3D._chapel): chi
## ha visto la ripresa la riconosce. Facciata a z = -0.3, porta ad arco al centro, campanile con la croce dietro.
const CHAPEL_AT := Vector2(0.0, -3.6)


func _build_chapel() -> void:
	var o := W3DBuilder.new()
	var r := RandomNumberGenerator.new()
	r.seed = 1985
	var cols: Array = []
	var lamps: Array = []
	sk._chapel(o, CHAPEL_AT, 0.0, r, cols, lamps)
	var mi := MeshInstance3D.new()
	mi.mesh = o.mesh()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/sogno_chiesa.gdshader")
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## la cancellata a punte, con il battente aperto a destra
func _build_fence() -> void:
	var iron := _paint(Color(0.34, 0.44, 0.56))
	var iron_lt := _paint(Color(0.52, 0.63, 0.74))
	var z := 5.0
	var x := -6.0
	while x <= 1.7:
		_post(Vector3(x, 0, z), 1.5, iron if int(x * 10.0) % 3 else iron_lt)
		x += 0.78
	for rail: float in [0.4, 1.24]:
		_box(root, Vector3(-2.15, rail, z), Vector3(7.8, 0.085, 0.085), iron_lt)
	# il battente aperto: parte dal montante e va verso la camera, in sbieco
	var from := Vector3(2.15, 0, z)
	var to := Vector3(3.5, 0, z + 1.7)
	for i in 6:
		_post(from.lerp(to, i / 5.0), 1.82 - i * 0.02, iron)
	var mid := (from + to) * 0.5
	var turn := -atan2(to.z - from.z, to.x - from.x)
	for rail2: float in [0.45, 1.38, 1.64]:
		_box(root, mid + Vector3(0, rail2, 0), Vector3(from.distance_to(to), 0.07, 0.07), iron, Vector3(0, turn, 0))


func _post(at: Vector3, h: float, m: Material) -> void:
	_box(root, at + Vector3(0, h * 0.5, 0), Vector3(0.075, h, 0.075), m)
	for k in 4:      # la punta che si assottiglia
		_box(root, at + Vector3(0, h + 0.025 + k * 0.045, 0), Vector3(0.062 - k * 0.015, 0.05, 0.05), m)


## la figura, a cubi come tutte le altre del gioco: stesso costruttore (SideRigs.Vox) e stesso lato del cubo.
## Qui x e' di lato, y in su, z verso l'obiettivo. E' in controluce: ogni cubo ha il suo tono quasi nero e quelli
## sul bordo prendono la luce azzurra che arriva da dietro.
func _build_figure(n: Node3D) -> void:
	var v := SideRigs.Vox.new()
	var ink := Color.WHITE
	v.box(-2, 0, -1, 4, 5, 3, ink)                                   # veste
	v.box(-3, 0, -1, 1, 3, 2, ink).box(2, 0, -1, 1, 3, 2, ink)
	v.box(-2, 5, -1, 4, 3, 3, ink)                                   # vita
	v.box(-3, 8, -1, 6, 2, 3, ink).box(-4, 10, -1, 8, 1, 3, ink)    # busto che si allarga
	v.box(-5, 11, -1, 10, 1, 3, ink).box(-4, 12, -1, 8, 1, 3, ink)   # spalle larghe e spioventi
	for side: int in [-5, 4]:                                        # braccia, staccate dal fianco in basso
		v.box(side, 7, 0, 1, 4, 2, ink)
	v.box(-5, 5, 0, 1, 2, 1, ink).box(4, 5, 0, 1, 2, 1, ink)         # mani
	v.box(-2, 13, -1, 4, 1, 3, ink)                                  # il collo, piu' stretto di testa e spalle
	v.ell(Vector3(0, 16.1, 0), Vector3(2.7, 2.5, 2.2), ink)          # testa tonda, senza punte in cima
	v.box(-3, 14, -1, 6, 2, 2, ink)                                  # i capelli lunghi ai lati del viso
	v.put(Vector3i(-4, 14, 0), ink)                                  # una ciocca sola, da un lato
	var rng := RandomNumberGenerator.new()
	rng.seed = 87
	var inside := Color(0.006, 0.01, 0.024)
	var edge := Color(0.035, 0.085, 0.17)
	for k: Vector3i in v.m.keys():
		var rim: bool = not v.m.has(k + Vector3i(1, 0, 0)) or not v.m.has(k + Vector3i(-1, 0, 0)) or not v.m.has(k + Vector3i(0, 1, 0))
		var col: Color = edge if rim else inside
		v.m[k] = SideRigs.mul(col, rng.randf_range(0.55, 1.45))
	var mi := MeshInstance3D.new()
	mi.mesh = _cube_mesh_of(v)
	var m := _paint(Color.WHITE)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	# un alone sottile sul contorno: la luce che gli passa attorno
	_soft(n, Vector3(0, 1.2, -0.3), Vector2(1.5, 2.6), Color(0.1, 0.25, 0.55, 0.3))


## le facce visibili dei cubi, con la cima piu' chiara e il fondo piu' scuro: la luce della scena e' dipinta
func _cube_mesh_of(v: SideRigs.Vox) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := SideRigs.V
	var faces := [
		[Vector3i(1, 0, 0), [Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(1, 1, 1), Vector3(1, 1, 0)], 0.8],
		[Vector3i(-1, 0, 0), [Vector3(0, 0, 1), Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(0, 1, 1)], 0.8],
		[Vector3i(0, 1, 0), [Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(0, 1, 1)], 1.7],
		[Vector3i(0, -1, 0), [Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, 0)], 0.45],
		[Vector3i(0, 0, 1), [Vector3(1, 0, 1), Vector3(0, 0, 1), Vector3(0, 1, 1), Vector3(1, 1, 1)], 1.0]]
	for k: Vector3i in v.m:
		for f: Array in faces:
			if v.m.has(k + (f[0] as Vector3i)):
				continue
			var col := SideRigs.mul(v.m[k], float(f[2]))
			var q: Array = f[1]
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(col)
				st.add_vertex((Vector3(k) + (q[i] as Vector3)) * side)
	return st.commit()


## il ramo scuro che passa davanti all'obiettivo
func _build_branch(n: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1999
	var leaf := _paint(Color(0.012, 0.016, 0.014))
	for i in 150:
		var k := rng.randf()
		var centre := Vector3(0.4, 3.1, 0).lerp(Vector3(-0.35, 3.75, 0), k * k)
		var spread := lerpf(0.34, 0.07, k)
		if rng.randf() < 0.4:      # la chioma da cui parte, verso il bordo
			centre = Vector3(0.55, rng.randf_range(2.4, 3.5), 0)
			spread = 0.24
		_box(n, centre + Vector3(rng.randf_range(-spread, spread), rng.randf_range(-spread, spread), rng.randf_range(-0.15, 0.15)),
				Vector3.ONE * rng.randf_range(0.05, 0.15), leaf, Vector3(rng.randf(), rng.randf(), rng.randf()))


# ------------------------------------------------------------------ attori
## "sagoma": la figura in controluce, a blocchi. "ramo": il ramo in primo piano. "anta": un battente del portone.
func make_actor(kind: String) -> Node3D:
	var n := Node3D.new()
	if kind == "ramo":
		_build_branch(n)
	elif kind == "sagoma":
		_build_figure(n)
	else:
		# il battente va da x = 0 (cardine) verso il centro del vano; "anta_dx" va nell'altro verso
		var way := -1.0 if kind == "anta_dx" else 1.0
		var wood := _paint(Color(0.12, 0.052, 0.045))
		var inset := _paint(Color(0.075, 0.032, 0.032))
		_box(n, Vector3(way * 0.345, 1.075, 0), Vector3(0.69, 2.15, 0.07), wood)
		for k in 3:
			for face: float in [-0.042, 0.042]:
				_box(n, Vector3(way * 0.345, 0.38 + k * 0.69, face), Vector3(0.46, 0.52, 0.015), inset)
		_box(n, Vector3(way * 0.58, 1.0, 0.08), Vector3(0.06, 0.06, 0.05), _paint(Color(0.4, 0.36, 0.3)))
	n.visible = false
	sk.vp.add_child(n)
	return n


# ------------------------------------------------------------------ ciclo
func value(key: String, T: float, dflt: float) -> float:
	var s: Array = cine.seg(cine.cut["fx"].get("nastro", []), T)
	if s[0] == null:
		return dflt
	var v := float((s[0] as Dictionary).get(key, dflt))
	if s[1] != null:
		v = lerpf(v, float((s[1] as Dictionary).get(key, v)), float(s[2]))
	return v


## la frase da leggere all'istante T (righe "ev" di tipo "sottotitolo": t = quando compare, d = quanto resta).
## Nei messaggi brevi si mostrano solo le frasi che fanno in tempo a finire.
func line_at(T: float) -> String:
	for e in cine.cut["ev"]:
		if str(e.get("k", "")) != "sottotitolo":
			continue
		var from := float(e["t"])
		var to := from + float(e.get("d", 3.0))
		if T >= from and T < to and to <= float(cine.cut["dur"]) + 0.05:
			return str(e.get("x", ""))
	return ""


func _subtitles(T: float) -> void:
	if subtitle == null:
		return
	var tall := subtitle.get_viewport_rect().size.y
	var size := maxi(10, int(tall * 0.042))
	subtitle.add_theme_font_size_override("font_size", size)
	subtitle.add_theme_constant_override("outline_size", maxi(3, size / 4))
	subtitle.offset_bottom = -tall * 0.07
	subtitle.text = Loc.t(line_at(T))


## camera a mano: la ripresa non sta mai ferma
func camera(c: Dictionary) -> void:
	var cm: Camera3D = sk.cam
	var k := value("mano", cine.t, 0.4) + float(cine.shk) * 0.35
	var s := t * 1.0
	var off := Vector3(sin(s * 7.3) + 0.6 * sin(s * 13.1 + 2.0), sin(s * 8.9 + 1.0) + 0.5 * sin(s * 17.0), 0.3 * sin(s * 3.1)) * 0.045 * k
	var rot := Vector3(sin(s * 5.7 + 0.5) + 0.5 * sin(s * 11.9), sin(s * 4.3 + 2.1) + 0.5 * sin(s * 9.7), sin(s * 2.9)) * 0.011 * k
	sk.curve = 0.0
	sk._mp("near_cut", 0.0)
	cm.projection = Camera3D.PROJECTION_PERSPECTIVE
	cm.near = 0.1
	cm.far = 60.0
	cm.fov = float(c["f"]) * (1.0 + 0.015 * sin(s * 6.1) * k)
	cm.position = (c["p"] as Vector3) + off
	cm.rotation = (c["rot"] as Vector3) + rot


func apply(T: float, dt: float) -> void:
	t += maxf(dt, 0.0) if not cine.edit or cine.playing else 0.0
	var dur := float(cine.cut["dur"])
	var light := value("luce", T, 1.0) * (0.93 + 0.07 * sin(t * 23.0) * sin(t * 7.7))
	for g in glow_mats:
		var col: Color = g[1]
		(g[0] as StandardMaterial3D).albedo_color = Color(col.r * light, col.g * light, col.b * light, col.a * minf(light, 1.0))
	for s in smoke_mats:
		var col2: Color = s[1]
		(s[0] as StandardMaterial3D).albedo_color = Color(col2.r, col2.g, col2.b, col2.a * clampf(light, 0.0, 1.0))
	for s2 in smoke:
		var n: Node3D = s2[0]
		var from: Vector3 = s2[1]
		var ph: float = s2[2]
		n.position = from + Vector3(sin(t * 0.7 + ph) * 0.18, fposmod(t * 0.14 + ph * 0.3, 1.2) - 0.6, 0.0)
	if cine.acts.has("sagoma"):
		var body: Node3D = cine.acts["sagoma"]
		if not cine.edit and int(version.get("figura", 1)) == 0:
			body.visible = false
		body.rotation.z += sin(t * 1.9) * 0.012        # appena viva
	_subtitles(T)
	if mat == null:
		return
	var clean: bool = cine.edit and not cine.preview      # nell'editor si deve vedere bene
	var veil := value("velo", T, 0.0)
	if not cine.edit:
		veil = maxf(veil, float(version.get("velo", 0.0)))
		# il nastro si interrompe: la neve torna a coprire tutto
		veil = maxf(veil, smoothstep(dur - 1.1, dur - 0.15, T))
	mat.set_shader_parameter("tempo", t)
	mat.set_shader_parameter("disturbo", 0.1 if clean else value("disturbo", T, 0.4))
	mat.set_shader_parameter("sfocatura", 0.0 if clean else value("sfocatura", T, 2.0))
	mat.set_shader_parameter("velo", 0.0 if clean else veil)
	mat.set_shader_parameter("buio", 0.0 if clean else maxf(value("buio", T, 0.0), 1.0 - clampf(T / 0.6, 0.0, 1.0)))
	mat.set_shader_parameter("strappo", 0.0 if clean else value("strappo", T, 0.15) + float(cine.shk) * 0.18)
	if not cine.edit:
		_skip(dt)


## non si salta per sbaglio: bisogna tenere premuto INVIO, ESC o il tasto A del pad
func _skip(dt: float) -> void:
	var down := Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_ESCAPE) or Input.is_joy_button_pressed(0, JOY_BUTTON_A)
	held = held + maxf(dt, 0.0) if down else 0.0
	if held >= SKIP_HOLD:
		held = 0.0
		cine.skip.call_deferred()


## fin dove puo' arrivare la regia (il rituale la ferma qui per il gioco di memoria)
func gate(nt: float) -> float:
	return nt


func play_sound(path: String, vol: float) -> void:
	if not ResourceLoader.exists(path):
		print("SOGNO suono mancante: ", path)
		return
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	p.volume_db = vol
	gm.add_child(p)
	p.play()
	sounds.append(p)
	p.finished.connect(p.queue_free)
