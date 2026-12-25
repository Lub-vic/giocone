class_name W3DDream
extends RefCounted
## I MESSAGGI NEL SONNO (STORIA.md; omaggio a "Il signore del male"). Qui stanno la scenografia della ripresa (la
## cappella del Cimitero Piangente con il portone acceso e la sagoma in controluce), l'effetto del nastro e la regola di quando arrivano. La REGIA e' la
## cutscene "sogno" (scenes/sogno/cutscene.tscn, timeline nell'editor di Godot o con F6): inquadrature ("cam"), porta e sagoma (attori), nastro e luce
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
	var anchors := _anchors()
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
		m.disable_fog = true      # con la foschia si vedrebbe il riquadro
	return m


## un blocco a tinta piena (lo usa il rituale, che eredita da qui, per i fulmini e le crepe)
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


## la scenografia e' la scena scenes/sogno/scenario.tscn (cielo, cappella, lapidi, luci della porta, cancellata e le
## ancore della camera), da modificare nell'editor di Godot. Qui resta solo il fumo che si muove.
const SET := "res://scenes/sogno/scenario.tscn"
const ACTORS := "res://scenes/sogno/%s.tscn"      # sagoma, ramo, anta, anta_dx
const SAGOMA_DISEGNATA := "res://scenes/personaggi/sagoma_sogno.tscn"      # fatta col laboratorio (data/personaggi.json)


func _build_set() -> void:
	var set_node: Node3D = (load(SET) as PackedScene).instantiate()
	root.add_child(set_node)
	# la luce della porta: ogni pezzo ha il suo materiale, la regia ne cambia la forza (traccia "luce")
	for n: Node in set_node.get_node("Luci").get_children():
		if n is MeshInstance3D:
			var m: StandardMaterial3D = (n as MeshInstance3D).material_override.duplicate()
			(n as MeshInstance3D).material_override = m
			glow_mats.append([m, m.albedo_color])
	if level >= 3:      # dal terzo messaggio, davanti alla porta, a terra, il quadrante bruciato della radura
		_burnt_dial()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1985
	for i in 6:      # (le stesse estrazioni di prima: il fumo resta com'era)
		rng.randf_range(-0.14, 0.14)
	for i5 in 14:
		var p := Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0.4, 2.3), rng.randf_range(-0.095, -0.06))
		var bright: bool = i5 % 3 != 0
		var col := Color(0.62, 0.82, 1.0, 0.26) if bright else Color(0.02, 0.05, 0.13, 0.5)
		var sm := _soft(root, p, Vector2.ONE * rng.randf_range(0.45, 0.95), col, bright)
		smoke_mats.append([sm, col])
		smoke.append([root.get_child(root.get_child_count() - 1), p, rng.randf_range(0.0, TAU)])


## il quadrante bruciato (lo stesso che resta nel mondo dopo la radura: terra annerita, tacche e lancette ferme che
## brillano appena). Sta sul terreno davanti al portone: la ripresa e' sempre la stessa, cosi' chi gioca lo riconosce.
func _burnt_dial() -> void:
	var dial := Node3D.new()
	dial.name = "Quadrante"
	dial.position = Vector3(0.0, 0.02, 1.7)
	root.add_child(dial)
	var char_col := _paint(Color(0.02, 0.015, 0.015))
	var glow := _paint(Color(0.55, 0.9, 1.0, 0.55), true)
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.05
	cyl.bottom_radius = 1.05
	cyl.height = 0.01
	cyl.radial_segments = 28
	disc.mesh = cyl
	disc.material_override = char_col
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dial.add_child(disc)
	for i in 48:
		var a := TAU * i / 48.0
		var long := 0.2 if i % 4 == 0 else 0.1
		_box(dial, Vector3(cos(a) * 0.92, 0.012, sin(a) * 0.92), Vector3(long, 0.004, 0.035), glow if i % 2 == 0 else char_col, Vector3(0.0, -a, 0.0))
	_box(dial, Vector3(0.25, 0.013, -0.16), Vector3(0.62, 0.004, 0.05), glow, Vector3(0.0, 0.6, 0.0))
	_box(dial, Vector3(-0.14, 0.013, -0.12), Vector3(0.4, 0.004, 0.06), glow, Vector3(0.0, 2.4, 0.0))


## i punti verso cui guarda la camera (le ancore della scena, Marker3D in "Ancore")
func _anchors() -> Dictionary:
	var out := {"S": Vector3.ZERO}
	var set_node := root.get_child(0)
	if set_node.has_node("Ancore"):
		for mk: Node in set_node.get_node("Ancore").get_children():
			if mk is Node3D:
				out[str(mk.name)] = (mk as Node3D).position
	return out


# ------------------------------------------------------------------ attori
## "sagoma": la figura in controluce, a blocchi. "ramo": il ramo in primo piano. "anta"/"anta_dx": i battenti del
## portone. Sono scene in scenes/sogno/.
func make_actor(kind: String) -> Node3D:
	var path := ACTORS % kind
	var n: Node3D = (load(path) as PackedScene).instantiate() if ResourceLoader.exists(path) else Node3D.new()
	if kind == "sagoma" and ResourceLoader.exists(SAGOMA_DISEGNATA):
		# il personaggio disegnato in controluce (5 dic) al posto della figura a cubi; l'alone resta
		var cubi := n.get_node_or_null("Corpo") as Node3D
		if cubi != null:
			cubi.visible = false
		var fig: Node3D = (load(Disegni.file("sagoma_sogno")) as PackedScene).instantiate()
		fig.name = "Disegno"
		fig.scale = Vector3.ONE * W3DSkin.DISEGNO_SCALA      # la scena guarda verso +Z: verso l'obiettivo, come la sagoma
		n.add_child(fig)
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
