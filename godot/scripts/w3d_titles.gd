class_name W3DTitles
extends W3DDream
## LE SCHERMATE PRIMA DELLO SCONTRO CON GIGOWATT (cutscene scenes/vetta/cutscene_gigowatt.tscn, timeline in Godot o con F6).
## Tutto e' il gioco: la ripresa e' 3D sulla vera cima del Campanile (la scena del duello, con Kilgore e Gigowatt coi loro
## modelli, la campana grande, la luna), il nastro e' quello dei messaggi nel sonno, e sopra ci sono solo elementi
## dell'interfaccia (pannelli dorati, barre, carattere a pixel) e il titolo cromato come il logo.
## La REGIA e' nei dati: camera ("cam"), righe "ev" (vhs, orologio, colpo, cartello, scarica, sfida, conto, combatti, e i
## lampi, le scosse e i suoni normali). Gigowatt e' nascosto finche' non c'e' la sfida: poi lo scontro riparte da qui.
## Le scritte sono in inglese (scelta dell'utente).

const L := Vector2(480.0, 270.0)      # la risoluzione dell'interfaccia del gioco
const SKIP_AFTER := 0.6
const V := ClimbSet.V
const Summit := preload("res://scripts/climb_summit.gd")
## dove sta Gigowatt nella sua meta' dello schermo diviso, come scarto dal centro (-1..1): a destra e un po' in basso
const SPLIT_AT := Vector2(0.58, -0.02)
const OUTLINE := Color(0.03, 0.0, 0.05, 1.0)
const GOLD := Color(0.72, 0.54, 0.18)
const GOLD_L := Color(0.95, 0.8, 0.4)

var tower                              # il Campanile (ClimbTower): la scena e' la sua
var summit                             # la vetta (climb_summit.gd)
var origin := Vector3.ZERO             # dove sta la vetta nel mondo
var extra: Node3D                      # fulmini e luci in piu', tolti alla fine
var bolts: Array = []
var rim_lights: Array = []
var ctl: Control
var ti_mat: ShaderMaterial
# schermo diviso: la seconda meta' (Gigowatt) e' una seconda camera sullo stesso mondo
var vp2: SubViewport
var cam2: Camera3D
var mask2: SubViewport
var mask_cam2: Camera3D
var half: Polygon2D
var half_mat: ShaderMaterial
var split_k := 0.0
var rays_l: Control                    # i raggi di Kilgore e di Gigowatt: a schermo, ma con un buco dove stanno loro
var rays_r: Control
var mask3: SubViewport
var mask_cam3: Camera3D
var ray_c: Array = [Vector2(120.0, 135.0), Vector2(360.0, 135.0)]
var fan_floor: MeshInstance3D          # i raggi stanno nel mondo, dietro ai due sfidanti
var fan_wall: MeshInstance3D
var ti_font: Font
var ti_t := 0.0
var ti_slots: Array = []
var ti_base := Transform2D.IDENTITY


# ------------------------------------------------------------------ allestimento
func setup(c) -> bool:
	cine = c
	sk = c.sk
	gm = c.gm
	if not gm.ufo is ClimbTower:
		return false
	tower = gm.ufo
	summit = tower.summit
	tower._update_summit(0.0)          # si mostra la vetta e si nasconde la salita
	origin = tower.base + summit.node.position
	c.anchors.clear()
	for row: Array in [["S", Vector3.ZERO], ["CAMPANA", Vector3(160, 96, -66)], ["BOSS", Vector3(0, 62, -40)], ["ALTO", Vector3(60, 170, -100)], ["KIL", Vector3(-34, 18, 76)]]:
		c.anchors[row[0]] = {"p": origin + (row[1] as Vector3) * V, "yaw": 0.0}
	# l'inquadratura del duello: quella con cui poi lo scontro comincia davvero
	var eye := origin + Summit.CAM_EYE * V
	var look := origin + Summit.CAM_LOOK * V
	c.anchors["G"] = {"p": eye, "yaw": 0.0, "rot": Basis.looking_at((look - eye).normalized(), Vector3.UP).get_euler(), "fov": 44.0}
	extra = Node3D.new()
	summit.node.add_child(extra)
	for row2: Array in [[Vector3(170, 140, -140), Color(0.4, 0.66, 1.0), 6.0, 340.0], [Vector3(-170, 130, -130), Color(0.5, 0.7, 1.0), 3.0, 300.0]]:
		var l := OmniLight3D.new()
		l.light_color = row2[1]
		l.light_energy = row2[2]
		l.omni_range = float(row2[3]) * V
		l.position = (row2[0] as Vector3) * V
		extra.add_child(l)
		rim_lights.append(l)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.vertex_color_use_as_albedo = true
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	glow.disable_fog = true
	for fan_kind in 2:
		var fm := MeshInstance3D.new()
		fm.mesh = _fan_mesh(Color(1.0, 0.72, 0.38), 22, 0.55)
		fm.material_override = glow
		fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fm.visible = false
		extra.add_child(fm)
		if fan_kind == 0:
			fan_floor = fm
		else:
			fan_wall = fm
	for i in 3:
		var mi := MeshInstance3D.new()
		mi.material_override = glow
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		extra.add_child(mi)
		bolts.append(mi)
	return true


func overlay(layer: CanvasLayer) -> void:
	ti_font = Game.font()
	half = Polygon2D.new()
	half.visible = false
	layer.add_child(half)
	rays_l = _make_rays(layer, 0.0)
	rays_r = _make_rays(layer, 1.0)
	ctl = Control.new()
	ctl.set_anchors_preset(Control.PRESET_FULL_RECT)
	ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ti_mat = ShaderMaterial.new()
	ti_mat.shader = load("res://shaders/titoli.gdshader")
	ctl.material = ti_mat
	ctl.draw.connect(_draw_all)
	layer.add_child(ctl)


## si rimette tutto com'era: Gigowatt dorme e riparte dall'inizio dell'ingresso, Kilgore dov'era
func cleanup() -> void:
	var b: ClimbBoss = tower.rules.boss if tower != null else null
	if b != null:
		b.state = "sleep"
		b.state_t = 0.0
		b.hands = [ClimbBoss.REST[0], ClimbBoss.REST[1]]
		b.p["x"] = ClimbBoss.START.x
		b.p["z"] = ClimbBoss.START.y
	if summit != null and summit.figure != null:
		summit.figure.big_bell.rotation.z = 0.0
		summit.figure.smooth_lean = Vector3.ZERO
		summit.figure.smooth_head = summit.figure.HEAD
		summit.figure.smooth_dodge = Vector3.ZERO
	if extra != null and is_instance_valid(extra):
		extra.queue_free()
	extra = null
	fan_floor = null
	fan_wall = null
	if sk != null and sk.cam != null:
		sk.cam.cull_mask = 0xFFFFF
	for n in [vp2, mask2, mask3]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	vp2 = null
	mask2 = null
	mask3 = null
	for rc in [rays_l, rays_r]:
		if rc != null:
			rc.visible = false
	if half != null:
		half.visible = false


func camera(c: Dictionary) -> void:
	var cm: Camera3D = sk.cam
	var shk := float(cine.shk)
	var off := Vector3(sin(t * 47.0), sin(t * 53.0 + 1.0), sin(t * 41.0 + 2.0)) * 0.05 * shk
	sk.curve = 0.0
	sk._mp("near_cut", 0.0)
	cm.projection = Camera3D.PROJECTION_PERSPECTIVE
	cm.near = 0.2
	cm.far = 120.0
	cm.fov = float(c["f"])
	cm.position = (c["p"] as Vector3) + off
	cm.rotation = c["rot"] as Vector3


func make_actor(_kind: String) -> Node3D:
	return null


func gate(nt: float) -> float:
	return nt


# ------------------------------------------------------------------ che cosa succede a questo istante
static func rnd(n: float) -> float:
	var s := sin(n * 127.1 + 311.7) * 43758.5453
	return s - floorf(s)


func _events(kind: String) -> Array:
	var out: Array = []
	for e: Dictionary in cine.cut["ev"]:
		if str(e.get("k", "")) == kind:
			out.append(e)
	return out


func _now(kind: String, T: float) -> Dictionary:
	for e: Dictionary in _events(kind):
		var from := float(e["t"])
		if T >= from and T < from + float(e.get("d", 1.0)):
			var out := e.duplicate()
			out["tl"] = T - from
			return out
	return {}


## l'energia accumulata: sale a ogni colpo (campo "v" = valore dopo il colpo)
func _energy(T: float) -> float:
	var shots := _events("colpo")
	shots.sort_custom(func(a, b): return float(a["t"]) < float(b["t"]))
	var value := 0.0
	var before := 0.0
	for e: Dictionary in shots:
		var from := float(e["t"])
		if T < from:
			break
		var q := clampf((T - from) / 0.3, 0.0, 1.0)
		value = lerpf(before, float(e.get("v", 1.21)), 1.0 - pow(1.0 - q, 3.0))
		before = float(e.get("v", 1.21))
		if q < 1.0:
			break
	return value


func _final_energy() -> float:
	var top := 1.21
	for e: Dictionary in _events("colpo"):
		top = maxf(top, float(e.get("v", 1.21)))
	return top


func _strike(T: float) -> float:
	var best := 0.0
	for e: Dictionary in _events("colpo"):
		var d := T - float(e["t"])
		if d >= 0.0 and d < 0.35:
			best = maxf(best, 1.0 - d / 0.35)
	return best


## la campana grande oscilla a ogni colpo e poi si calma
func _bell_swing(T: float) -> float:
	var sum := 0.0
	for e: Dictionary in _events("colpo"):
		var d := T - float(e["t"])
		if d >= 0.0:
			sum += 0.28 * exp(-d * 1.5) * cos(d * 13.0)
	return sum


func apply(T: float, dt: float) -> void:
	ti_t = T
	t += maxf(dt, 0.0) if not cine.edit or cine.playing else 0.0
	_stage(T, dt)
	_split(T)
	if ctl != null:
		ctl.queue_redraw()
	if not cine.edit and T > SKIP_AFTER:
		var down := Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_ESCAPE) or Input.is_key_pressed(KEY_SPACE) or Input.is_joy_button_pressed(0, JOY_BUTTON_A)
		if down:
			cine.skip.call_deferred()


## la scena 3D: Gigowatt (da quando c'e' la sfida), Kilgore in posa, la campana, i fulmini
func _stage(T: float, dt: float) -> void:
	var b: ClimbBoss = tower.rules.boss
	var duel := not _now("sfida", T).is_empty() or not _now("conto", T).is_empty()
	var fight := not _now("combatti", T).is_empty()
	# Gigowatt: nascosto prima (come all'inizio dell'ingresso), poi dritto davanti a Kilgore con la mano destra artigliata
	if duel:
		b.state = "idle"
		b.state_t = 1.0
		b.drop = 0.0
		b.swing = 0.0
		b.p["x"] = -30.0
	else:
		b.state = "rise"
		b.state_t = 0.0
		b.drop = -ClimbBoss.HAUL
	for i in 3:
		summit.figure.pose(b, t, 0.05 if i < 2 else maxf(dt, 0.001))
	summit.figure.big_bell.rotation.z = _bell_swing(T)
	# Kilgore: in posa da combattimento quando si vede
	var hero: Node3D = tower.hero
	var show_hero := duel or fight
	hero.visible = show_hero
	if show_hero:
		var at := Vector3(-46.0, 1.0, 92.0) if duel else Vector3(ClimbBoss.START.x, 1.0, ClimbBoss.START.y)
		hero.position = summit.node.position + at * V
		hero.basis = Basis.looking_at(Vector3(1.0, 0.0, -0.3).normalized(), Vector3.UP).scaled(Vector3.ONE * (2.2 if duel else 1.0))
		hero.drive({"x": 0.0, "t": t, "face": 1.0, "state": "idle", "air": false, "weapon": "staff", "aim": Vector2(0.62, 0.78), "wind": 1.0 if duel else 0.0, "strike": 0.0})
	# i raggi: sul pavimento attorno a Kilgore (e nel campo dello scontro), e un ventaglio alle spalle di Gigowatt
	if fan_floor != null:
		fan_floor.visible = false
		fan_floor.layers = 4
		fan_wall.layers = 8
		sk.cam.cull_mask = 0xFFFFF & ~8
		if cam2 != null:
			cam2.cull_mask = 0xFFFFF & ~4
		if duel:
			# dietro a Kilgore, centrato su di lui come lo vede la sua camera
			var kc: Vector3 = hero.global_position + Vector3(0.0, 1.7, 0.0)
			var kd: Vector3 = (kc - sk.cam.global_position).normalized()
			var kb := Basis.looking_at(kd, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, -t * 0.3)
			fan_floor.global_transform = Transform3D(kb.scaled(Vector3.ONE * 2.2), kc + kd * 40.0 * V)
		fan_wall.visible = false
		if duel and cam2 != null:
			# centrato sulla testa di Gigowatt come lo vede la sua camera, e piu' indietro: sta sullo sfondo
			var head := Vector3.ZERO
			var cnt := 0
			for e: MeshInstance3D in summit.figure.mask_eyes:
				head += e.global_position
				cnt += 1
			head = head / float(maxi(cnt, 1))
			var dir := (head - cam2.global_position).normalized()
			var bas := Basis.looking_at(dir, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, t * 0.3)
			var ctr := head + dir * 60.0 * V
			fan_wall.global_transform = Transform3D(bas.scaled(Vector3.ONE * 2.2), ctr)
	# i fulmini che cadono sulla campana: nastri rivolti verso la camera
	var strike := _strike(T)
	var cam_local: Vector3 = sk.cam.global_position - tower.base
	for i in bolts.size():
		var mi: MeshInstance3D = bolts[i]
		mi.visible = strike > 0.0 and (i == 0 or strike > 0.45)
		if mi.visible:
			var seed := floorf(T * 28.0) + i * 31.0
			var tip: Vector3 = b.rod_tip()
			var top := (tip + Vector3(40 + i * 24, 220, -30)) * V
			var low := tip * V
			mi.mesh = _bolt_mesh(top, low, seed, cam_local - summit.node.position, strike, 3.0 if i == 0 else 1.6)
	for l in rim_lights:
		(l as OmniLight3D).light_energy = 3.0 + strike * 6.0


## lo schermo diviso della sfida: a sinistra Kilgore (la camera della scena), a destra Gigowatt (una seconda camera),
## con la diagonale in mezzo, come nell'anteprima. L'ingresso e' una tendina che scopre la meta' di destra
func _split(T: float) -> void:
	var sf := _now("sfida", T)
	var co := _now("conto", T)
	var on := not sf.is_empty() or not co.is_empty()
	if half == null:
		return
	half.visible = on
	rays_l.visible = on
	rays_r.visible = on
	if not on:
		split_k = 0.0
		return
	if vp2 == null:
		var world: World3D = sk.vp.find_world_3d()
		vp2 = SubViewport.new()
		vp2.size = sk.vp.size
		vp2.world_3d = world
		vp2.msaa_3d = Viewport.MSAA_DISABLED
		vp2.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		tower.add_child(vp2)
		cam2 = Camera3D.new()
		cam2.near = 0.2
		cam2.far = 120.0
		vp2.add_child(cam2)
		cam2.current = true
		mask2 = SubViewport.new()
		mask2.size = vp2.size
		mask2.transparent_bg = true
		mask2.world_3d = world
		mask2.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		tower.add_child(mask2)
		mask_cam2 = Camera3D.new()
		mask_cam2.cull_mask = summit.figure.LAYER
		var empty := Environment.new()
		empty.background_mode = Environment.BG_COLOR
		empty.background_color = Color(0, 0, 0, 0)
		mask_cam2.environment = empty
		mask2.add_child(mask_cam2)
		mask_cam2.current = true
		for e: MeshInstance3D in summit.figure.mask_eyes + summit.figure.inner_eyes:
			e.layers = 1 | summit.figure.LAYER
		# la sagoma di Kilgore, per lasciare i suoi raggi dietro di lui
		for hm: MeshInstance3D in tower.hero.find_children("*", "MeshInstance3D", true, false):
			hm.layers |= 16
		mask3 = SubViewport.new()
		mask3.size = vp2.size
		mask3.transparent_bg = true
		mask3.world_3d = world
		mask3.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		tower.add_child(mask3)
		mask_cam3 = Camera3D.new()
		mask_cam3.cull_mask = 16
		var empty3 := Environment.new()
		empty3.background_mode = Environment.BG_COLOR
		empty3.background_color = Color(0, 0, 0, 0)
		mask_cam3.environment = empty3
		mask3.add_child(mask_cam3)
		mask_cam3.current = true
		(rays_l.material as ShaderMaterial).set_shader_parameter("mask", mask3.get_texture())
		(rays_r.material as ShaderMaterial).set_shader_parameter("mask", mask2.get_texture())
		half_mat = sk.post_mat.duplicate() as ShaderMaterial
		half_mat.set_shader_parameter("custode_mask", mask2.get_texture())
		half.material = half_mat
		half.texture = vp2.get_texture()
		half.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	split_k = 1.0 if sf.is_empty() else clampf(float(sf["tl"]) / 0.45, 0.0, 1.0)
	var sz := ctl.size
	var wipe := 1.0 - pow(1.0 - split_k, 3.0)
	var off := (1.0 - wipe) * sz.x * 0.62
	var xs := [0.58, 1.0, 1.0, 0.42]
	var ys := [0.0, 0.0, 1.0, 1.0]
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in 4:
		pts.append(Vector2(xs[i] * sz.x + off, ys[i] * sz.y))
		uvs.append(Vector2(xs[i], ys[i]) * Vector2(vp2.size))
	half.polygon = pts
	half.uv = uvs
	var tl: float = float(sf["tl"]) if not sf.is_empty() else 2.4 + float(co["tl"])
	# la meta' di Gigowatt: la campana (occhi, zanne, cuore) dal basso, intera e al centro della parte libera della meta'
	# destra: a destra della diagonale, sotto la scheda dei dati e sopra la barra del nome
	var bb: ClimbBoss = tower.rules.boss
	var centre: Vector3 = summit.node.global_position + bb.body_point(Vector3(0.0, 30.0, 0.0)) * V
	var away := Vector3(-0.1, -0.35, 1.0).normalized()
	var eye := centre + (away * 410.0 + Vector3(2.0, 0.0, -9.0) * tl * 0.5) * V
	cam2.fov = 56.0
	var vf := deg_to_rad(cam2.fov)
	var aspect := float(vp2.size.x) / float(maxi(vp2.size.y, 1))
	var hf := 2.0 * atan(tan(vf * 0.5) * aspect)
	var aim := Basis.looking_at(centre - eye, Vector3.UP)
	aim = aim * Basis(Vector3.UP, atan(SPLIT_AT.x * tan(hf * 0.5))) * Basis(Vector3.RIGHT, atan(SPLIT_AT.y * tan(vf * 0.5)))
	cam2.global_transform = Transform3D(aim, eye)
	mask_cam2.global_transform = cam2.global_transform
	mask_cam2.fov = cam2.fov
	mask_cam2.near = cam2.near
	mask_cam2.far = cam2.far
	half_mat.set_shader_parameter("custode", 1.0 if summit.clean else 0.0)
	# i pezzi di Kilgore nascono e cambiano mentre si muove: ogni volta si segnano tutti per la sua sagoma
	for hm2: Node in tower.hero.find_children("*", "VisualInstance3D", true, false):
		(hm2 as VisualInstance3D).layers |= 16
	mask_cam3.global_transform = sk.cam.global_transform
	mask_cam3.fov = sk.cam.fov
	mask_cam3.near = sk.cam.near
	mask_cam3.far = sk.cam.far
	var head := Vector3.ZERO
	var cnt := 0
	for e: MeshInstance3D in summit.figure.mask_eyes:
		head += e.global_position
		cnt += 1
	head = head / float(maxi(cnt, 1))
	ray_c[0] = sk.cam.unproject_position(tower.hero.global_position + Vector3(0.0, 1.7, 0.0)) / Vector2(sk.vp.size) * L
	ray_c[1] = cam2.unproject_position(head) / Vector2(vp2.size) * L
	rays_l.queue_redraw()
	rays_r.queue_redraw()


## un ventaglio di raggi piatto (sul piano XZ), chiaro al centro e che sfuma verso il bordo
func _fan_mesh(col: Color, n: int, alpha: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := 90.0 * V
	for i in n:
		var a0 := TAU * float(i) / float(n)
		var a1 := a0 + TAU / float(n) * 0.45
		st.set_color(Color(col.r, col.g, col.b, alpha))
		st.add_vertex(Vector3.ZERO)
		st.set_color(Color(col.r, col.g, col.b, 0.0))
		st.add_vertex(Vector3(cos(a0), 0.0, sin(a0)) * r)
		st.set_color(Color(col.r, col.g, col.b, 0.0))
		st.add_vertex(Vector3(cos(a1), 0.0, sin(a1)) * r)
	return st.commit()


## il nero delle dissolvenze: gli eventi "dissolvenza" (da = 1 parte dal nero e si apre, da = 0 si chiude sul nero);
## senza eventi, entrata di 0,3 s e uscita di 0,4 s
func _dark(T: float) -> float:
	var fades := _events("dissolvenza")
	if fades.is_empty():
		var dur := float(cine.cut["dur"])
		return maxf(1.0 - clampf(T / 0.3, 0.0, 1.0), clampf((T - (dur - 0.4)) / 0.4, 0.0, 1.0))
	var out := 0.0
	for e: Dictionary in fades:
		var q := clampf((T - float(e["t"])) / maxf(float(e.get("d", 0.3)), 0.05), 0.0, 1.0)
		if float(e.get("da", 1.0)) > 0.5:
			out = maxf(out, 1.0 - q)
		elif T >= float(e["t"]):
			out = maxf(out, q)
	return out


func _make_rays(layer: CanvasLayer, side: float) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.visible = false
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/raggi.gdshader")
	m.set_shader_parameter("side", side)
	c.material = m
	c.draw.connect(_draw_rays.bind(c, int(side)))
	layer.add_child(c)
	return c


## il ventaglio di raggi dietro a un contendente, leggero; lo shader lo taglia sulla sua sagoma e sulla diagonale
func _draw_rays(c: Control, which: int) -> void:
	c.draw_set_transform_matrix(ti_base)
	var ctr: Vector2 = ray_c[which]
	var n := 22
	var tm := ti_t * (0.3 if which == 1 else -0.3)
	for i in n:
		var a0 := TAU * float(i) / float(n) + tm
		var a1 := a0 + TAU / float(n) * 0.45
		c.draw_colored_polygon(PackedVector2Array([ctr, ctr + Vector2(cos(a0), sin(a0)) * 420.0, ctr + Vector2(cos(a1), sin(a1)) * 420.0]), Color(1.0, 0.82, 0.55, 0.17))


func _bolt_mesh(a: Vector3, b: Vector3, seed: float, cam_local: Vector3, strength: float, wide: float) -> ArrayMesh:
	var pts: Array = [a]
	var n := 12
	for i in range(1, n):
		var k := float(i) / n
		pts.append(a.lerp(b, k) + Vector3(rnd(seed + i) - 0.5, 0.0, rnd(seed + i * 3.1) - 0.5) * 70.0 * V * (1.0 - absf(k - 0.5)))
	pts.append(b)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: Array in [[wide * 5.0 * V, Color(0.35, 0.5, 1.0, 0.25 * strength)], [wide * 2.4 * V, Color(0.65, 0.82, 1.0, 0.7 * strength)], [wide * 0.9 * V, Color(1, 1, 1, strength)]]:
		var half: float = row[0] * 0.5
		var col: Color = row[1]
		for i in pts.size() - 1:
			var p0: Vector3 = pts[i]
			var p1: Vector3 = pts[i + 1]
			var d := (p1 - p0).normalized()
			var side := d.cross((p0 - cam_local).normalized()).normalized() * half
			for q: Vector3 in [p0 - side, p0 + side, p1 + side, p0 - side, p1 + side, p1 - side]:
				st.set_color(col)
				st.add_vertex(q)
	return st.commit()


# ------------------------------------------------------------------ l'interfaccia sopra la scena
func _draw_all() -> void:
	var sz := ctl.size
	var k := sz.y / L.y
	var shake := Vector2(rnd(floorf(ti_t * 40.0)) - 0.5, rnd(floorf(ti_t * 40.0) + 9.0) - 0.5) * float(cine.shk) * 3.0
	ti_base = Transform2D(Vector2(k, 0.0), Vector2(0.0, k), Vector2((sz.x - L.x * k) * 0.5, 0.0) + shake * k)
	ti_slots.clear()
	ctl.draw_set_transform_matrix(ti_base)
	var T := ti_t
	if half != null and half.visible:
		var w := 1.0 - pow(1.0 - split_k, 3.0)
		var dx := (1.0 - w) * L.x * 0.62
		ctl.draw_line(Vector2(L.x * 0.58 + dx, 0.0), Vector2(L.x * 0.42 + dx, L.y), Color(1, 1, 1, 0.9), 2.0)
	_fx(T)
	var vhs := _now("vhs", T)
	var clock := _now("orologio", T)
	var duel := _now("sfida", T)
	var count := _now("conto", T)
	var go := _now("combatti", T)
	var placard := _now("cartello", T)
	if not vhs.is_empty():
		_hud_vhs(T)
	if not clock.is_empty():
		_hud_clock(T, clock["tl"])
	if not duel.is_empty():
		_hud_duel(duel["tl"], duel)
	if not count.is_empty():
		if duel.is_empty():
			_hud_names(1.0)
		_hud_count(count["tl"], count)
	if not go.is_empty():
		_hud_go(go["tl"])
	if not placard.is_empty():
		_hud_sign(placard["tl"], placard)
	ctl.draw_set_transform_matrix(Transform2D.IDENTITY)
	var dark := _dark(T)
	if dark > 0.0:
		ctl.draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, dark))
	var packed := PackedVector4Array()
	for i in 8:
		packed.append(ti_slots[i] if i < ti_slots.size() else Vector4.ZERO)
	ti_mat.set_shader_parameter("slots", packed)
	ti_mat.set_shader_parameter("n_slots", mini(ti_slots.size(), 8))


# ---- elementi dell'interfaccia del gioco (come hud.gd)
## gli effetti anni '80: raggi che girano, linee di velocita', strisce a righe gialle e nere, scoppi a ogni colpo
func _fx(T: float) -> void:
	var sf := _now("sfida", T)
	var co := _now("conto", T)
	var go := _now("combatti", T)
	var pl := _now("cartello", T)
	# a ogni rintocco della campana: raggi bianchi dal centro e linee che schizzano verso i bordi
	for e: Dictionary in _events("colpo"):
		var d := T - float(e["t"])
		if d >= 0.0 and d < 0.45:
			var q := d / 0.45
			_rays(Vector2(L.x * 0.5, L.y * 0.45), ti_t, Color("#cfe0ff"), 0.4 * (1.0 - q), 14, 0.3)
			_speed(ti_t, Color("#e8f0ff"), 0.7 * (1.0 - q), 26, float(e["t"]), 0.0, L.y, 1.0, 2.6)
	if not pl.is_empty():
		var big := int(pl.get("grande", 0)) == 1
		_hazard(0.0, 14.0, pl["tl"] * 90.0)
		_hazard(L.y - 14.0, 14.0, -pl["tl"] * 90.0)
		if big:
			_rays(Vector2(L.x * 0.5, 135.0), ti_t, Color("#ff3a2a"), 0.22, 20, 0.5)
		else:
			_speed(ti_t, Color("#f4c20d"), 0.35, 10, 3.0, 20.0, 250.0, 1.0, 1.4)
	if not sf.is_empty() or not co.is_empty():
		var tl: float = float(sf["tl"]) if not sf.is_empty() else 2.4 + float(co["tl"])
		_speed(ti_t, Color("#cfc6ff"), 0.5, 16, 1.0, 0.0, L.y, 1.0, 1.8)
		_speed(ti_t, Color("#ffd6a0"), 0.5, 16, 8.0, 0.0, L.y, -1.0, 1.8)
		if not sf.is_empty() and float(sf["tl"]) < 0.5:
			var k := 1.0 - float(sf["tl"]) / 0.5
			ctl.draw_rect(Rect2(0, 0, L.x, L.y), Color(1, 1, 1, 0.8 * k))
	if not co.is_empty():
		var each := float(co.get("d", 2.1)) / 3.0
		var q := fposmod(float(co["tl"]), each) / each
		ctl.draw_arc(Vector2(L.x * 0.5, 130.0), 40.0 + q * 190.0, 0.0, TAU, 48, Color(1, 1, 1, 0.5 * (1.0 - q)), 2.0)
	if not go.is_empty():
		var tl2: float = go["tl"]
		var fade := clampf(1.0 - (tl2 - 0.6) / 0.9, 0.0, 1.0)
		_speed(ti_t, Color.WHITE, 0.8 * fade, 34, 5.0, 0.0, L.y, 1.0, 3.2)
		_speed(ti_t, Color("#ffe9b0"), 0.8 * fade, 20, 9.0, 0.0, L.y, -1.0, 3.2)
		_stripes(0.0, 18.0, tl2 * 160.0)
		_stripes(L.y - 18.0, 18.0, -tl2 * 160.0)
		if tl2 < 0.3:
			ctl.draw_rect(Rect2(0, 0, L.x, L.y), Color(1, 1, 1, 0.9 * (1.0 - tl2 / 0.3)))


func _rays(c: Vector2, tm: float, col: Color, alpha: float, n: int, spin: float) -> void:
	if alpha <= 0.01:
		return
	for i in n:
		var a0 := TAU * float(i) / float(n) + tm * spin
		var a1 := a0 + TAU / float(n) * 0.42
		ctl.draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(a0), sin(a0)) * 420.0, c + Vector2(cos(a1), sin(a1)) * 420.0]), Color(col.r, col.g, col.b, alpha))


## linee di velocita': righe sottili che scorrono, "dir" 1 verso destra, -1 verso sinistra
func _speed(tm: float, col: Color, alpha: float, n: int, seed: float, y0: float, y1: float, dir: float, speed: float) -> void:
	if alpha <= 0.01:
		return
	for i in n:
		var r := rnd(float(i) * 7.3 + seed)
		var y := floorf(y0 + rnd(float(i) * 3.1 + seed + 1.0) * (y1 - y0))
		var ln := 40.0 + rnd(float(i) * 5.7 + seed + 2.0) * 120.0
		var x := fposmod(tm * (260.0 + r * 220.0) * speed * dir + r * 700.0, L.x + ln * 2.0) - ln
		if dir < 0.0:
			x = L.x - x - ln
		ctl.draw_rect(Rect2(floorf(x), y, ln, 1.0 if r < 0.6 else 2.0), Color(col.r, col.g, col.b, alpha * (0.35 + 0.65 * r)))


## la banda a righe gialle e nere dei cartelli di pericolo
func _hazard(y: float, h: float, off: float) -> void:
	ctl.draw_rect(Rect2(0, y, L.x, h), Color("#14101a"))
	var x := fposmod(off, 28.0) - 28.0
	while x < L.x + 28.0:
		ctl.draw_colored_polygon(PackedVector2Array([Vector2(x, y + h), Vector2(x + 14.0, y + h), Vector2(x + 14.0 + h, y), Vector2(x + h, y)]), Color("#f4c20d"))
		x += 28.0
	ctl.draw_rect(Rect2(0, y + (h if y < 100.0 else -1.0), L.x, 1), OUTLINE)


## strisce di scorrimento in bianco, rosa e celeste (colori del logo) per "FIGHT!"
func _stripes(y: float, h: float, off: float) -> void:
	var cols := [Color("#7fc4ff"), Color("#fff4ff"), Color("#ff9cd0"), Color("#ffd699")]
	var w := 36.0
	var x := fposmod(off, w * 4.0) - w * 4.0
	var i := 0
	while x < L.x:
		ctl.draw_colored_polygon(PackedVector2Array([Vector2(x, y + h), Vector2(x + w, y + h), Vector2(x + w + h * 0.5, y), Vector2(x + h * 0.5, y)]), cols[i % 4])
		x += w
		i += 1
	ctl.draw_rect(Rect2(0, y + (h if y < 100.0 else -1.0), L.x, 1), OUTLINE)


func _rect(x: float, y: float, w: float, h: float, col: Color) -> void:
	ctl.draw_rect(Rect2(x, y, w, h), col)


func _frame(r: Rect2, hot := true) -> void:
	var x := floorf(r.position.x)
	var y := floorf(r.position.y)
	var w := floorf(r.size.x)
	var h := floorf(r.size.y)
	var gold := GOLD if hot else GOLD.darkened(0.45)
	_rect(x + 2, y + 2, w, h, Color(0, 0, 0, 0.45))
	_rect(x + 1, y + 1, w - 2, h - 2, Color(0.055, 0.03, 0.1, 0.97))
	_rect(x + 1, y, w - 2, 1, OUTLINE)
	_rect(x + 1, y + h - 1, w - 2, 1, OUTLINE)
	_rect(x, y + 1, 1, h - 2, OUTLINE)
	_rect(x + w - 1, y + 1, 1, h - 2, OUTLINE)
	_rect(x + 2, y + 1, w - 4, 1, gold)
	_rect(x + 2, y + h - 2, w - 4, 1, gold.darkened(0.4))
	_rect(x + 1, y + 2, 1, h - 4, gold)
	_rect(x + w - 2, y + 2, 1, h - 4, gold.darkened(0.4))
	_rect(x + 3, y + 2, w - 6, 1, Color(1, 1, 1, 0.07))
	for c in [Vector2(x + 3, y + 3), Vector2(x + w - 5, y + 3), Vector2(x + 3, y + h - 5), Vector2(x + w - 5, y + h - 5)]:
		_rect(c.x, c.y, 2, 2, gold)
		_rect(c.x, c.y, 1, 1, GOLD_L)


func _bar(x: float, y: float, w: float, h: float, frac: float, col: Color) -> void:
	x = floorf(x)
	y = floorf(y)
	_rect(x - 1, y - 1, w + 2, h + 2, OUTLINE)
	_rect(x, y, w, h, Color(0.1, 0.05, 0.09))
	var fw := floorf(w * clampf(frac, 0.0, 1.0) + 0.5)
	if fw > 0.0:
		_rect(x, y, fw, h, col)
		_rect(x, y, fw, 1, col.lightened(0.45))
		if h > 3.0:
			_rect(x, y + h - 1, fw, 1, col.darkened(0.35))
	var sx := x + 8.0
	while sx < x + w:
		_rect(sx, y, 1, h, Color(0, 0, 0, 0.35))
		sx += 8.0


func _txt(s: String, pos: Vector2, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	var fs := 9 if size <= 11 else (18 if size <= 19 else (27 if size <= 28 else size))
	var text := Loc.t(s)
	var p := Vector2(roundf(pos.x), roundf(pos.y))
	if align != HORIZONTAL_ALIGNMENT_LEFT and width > 0.0:
		var tw := ti_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		p.x += roundf((width - tw) * (0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else 1.0))
	for o in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1)]:
		ctl.draw_string(ti_font, p + o, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, OUTLINE)
	ctl.draw_string(ti_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


## il titolo in cromo come il logo del gioco (il filtro lo colora): "scala" lo allarga attorno al punto
func _chrome(text: String, cx: float, cy: float, size: float, scale := Vector2.ONE, alpha := 1.0) -> void:
	var fs := maxi(9, int(round(size / 9.0)) * 9)
	var extra_xf := Transform2D(Vector2(scale.x, 0.0), Vector2(-0.2 * scale.y, scale.y), Vector2(cx, cy))
	ctl.draw_set_transform_matrix(ti_base * extra_xf)
	text = Loc.t(text)
	var width := ti_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var at := Vector2(-width * 0.5, fs * 0.34)
	var depth := maxi(2, int(fs / 9.0))
	for i in range(depth, 0, -1):
		ctl.draw_string(ti_font, at + Vector2(i, i), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#2a0f3c") if i > depth / 2 else Color("#6b2a73", alpha))
	ctl.draw_string_outline(ti_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(2, int(fs / 14.0)), Color(0.04, 0.02, 0.08, alpha))
	ctl.draw_string(ti_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.0, 1.0, alpha))
	ctl.draw_set_transform_matrix(ti_base)
	var top := ti_base * Vector2(cx, cy - fs * 0.44 * scale.y)
	var bottom := ti_base * Vector2(cx, cy + fs * 0.34 * scale.y)
	ti_slots.append(Vector4(top.y / ctl.size.y, bottom.y / ctl.size.y, 0.0, 0.0))


# ---- le schermate
func _hud_vhs(T: float) -> void:
	var a := clampf(T / 0.4, 0.0, 1.0)
	var x := lerpf(-170.0, 14.0, 1.0 - pow(1.0 - a, 3.0))
	_frame(Rect2(x, 214, 150, 42))
	_txt("BELL TOWER", Vector2(x + 12, 232), 18, GOLD_L)
	_txt("10:04 PM", Vector2(x + 12, 247), 9, Color("#cfc6e4"))


## il pannello di carica: l'orologio che torna indietro verso le 10:04 e il contatore che sale a ogni fulmine
func _hud_clock(T: float, tl: float) -> void:
	var energy := _energy(T)
	var p := clampf(energy / _final_energy(), 0.0, 1.0)
	var pop := clampf(tl / 0.35, 0.0, 1.0)
	var y0 := lerpf(-70.0, 8.0, 1.0 - pow(1.0 - pop, 3.0))
	_frame(Rect2(126, y0, 228, 60))
	var c := Vector2(160, y0 + 30)
	var hour := lerpf(TAU, (10.0 + 4.0 / 60.0) / 12.0 * TAU, p)
	var minute := (1.0 - p) * TAU * 5.0 + p * (4.0 / 60.0) * TAU
	ctl.draw_circle(c, 22.0, OUTLINE)
	ctl.draw_circle(c, 20.0, Color("#efd9a4"))
	for i in 12:
		var a := float(i) / 12.0 * TAU
		var d := Vector2(sin(a), -cos(a))
		ctl.draw_line(c + d * 16.0, c + d * 19.0, Color("#3a2418"), 2.0 if i % 3 == 0 else 1.0)
	ctl.draw_line(c, c + Vector2(sin(hour), -cos(hour)) * 10.0, Color("#241410"), 2.0)
	ctl.draw_line(c, c + Vector2(sin(minute), -cos(minute)) * 16.0, Color("#241410"), 1.0)
	ctl.draw_circle(c, 2.0, Color("#241410"))
	var strike := _strike(T)
	_txt("%.2f" % energy, Vector2(196, y0 + 40), 27, Color(1.0, 0.45 + 0.4 * strike, 0.22 + 0.4 * strike))
	_txt("GW", Vector2(300, y0 + 40), 18, GOLD_L)
	_bar(196, y0 + 46, 140, 6, p, Color(1.0, 0.45, 0.2) if p < 1.0 else Color(1.0, 0.25, 0.2))


func _hud_sign(tl: float, ev: Dictionary) -> void:
	var text := str(ev.get("x", ""))
	if int(ev.get("grande", 0)) == 0:
		if int(floorf(tl * 5.0)) % 2 == 0:
			_txt("! " + text + " !", Vector2(0, 80), 27, Color("#f4c20d"), HORIZONTAL_ALIGNMENT_CENTER, L.x)
		return
	var q := clampf(tl / 0.25, 0.0, 1.0)
	var s := lerpf(3.0, 1.0, 1.0 - pow(1.0 - q, 3.0))
	var shake := (rnd(floorf(tl * 30.0)) - 0.5) * 5.0
	_chrome(text, L.x * 0.5 + shake, 135.0 - shake * 0.5, 54.0, Vector2(s, s), q)


func _hud_names(slide: float) -> void:
	# i nomi nei pannelli del gioco, con le loro barre
	var lx := lerpf(-190.0, 10.0, slide)
	_frame(Rect2(lx, 220.0, 156, 40))
	_txt("KILGORE", Vector2(lx + 12, 236), 18, GOLD_L)
	_bar(lx + 12, 244, 130, 7, 1.0, Color(0.8, 0.2, 0.25))
	var rx := lerpf(L.x + 190.0, L.x - 166.0, slide)
	_frame(Rect2(rx, 220.0, 156, 40))
	_txt("GIGOWATT", Vector2(rx + 12, 236), 18, GOLD_L)
	_bar(rx + 12, 244, 130, 7, 1.0, Color(0.72, 0.12, 0.15))


func _hud_duel(tl: float, ev: Dictionary) -> void:
	_hud_names(1.0 - pow(1.0 - clampf((tl - 0.2) / 0.4, 0.0, 1.0), 3.0))
	# la scheda dei dati, scritta a macchina
	var rows: Array = ev.get("righe", [])
	for i in rows.size():
		var q := clampf((tl - 0.9 - i * 0.3) / 0.28, 0.0, 1.0)
		if q <= 0.0:
			continue
		var text := Loc.t(str(rows[i][1]))
		text = text.substr(0, int(ceilf(text.length() * q)))
		var r := Rect2(L.x - 200, 8 + i * 22, 192, 20)
		_frame(r, false)
		_txt(str(rows[i][0]), Vector2(r.position.x + 8, r.position.y + 14), 9, GOLD_L)
		var tw := ti_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
		_txt(text, Vector2(r.position.x + r.size.x - 8 - tw, r.position.y + 14), 9, Color.WHITE)
	if tl > 0.4:
		var pulse := 1.0 + 0.07 * sin(tl * 12.0) + maxf(0.0, 0.8 - tl) * 1.3
		_chrome("VS", 238.0, 172.0, 45.0, Vector2(pulse, pulse))


func _hud_count(tl: float, ev: Dictionary) -> void:
	var each := float(ev.get("d", 2.1)) / 3.0
	var idx := mini(int(tl / each), 2)
	var q := fposmod(tl, each) / each
	var s := lerpf(2.6, 1.0, 1.0 - pow(1.0 - clampf(q * 2.2, 0.0, 1.0), 3.0))
	ctl.draw_arc(Vector2(L.x * 0.5, 130.0), 30.0 + q * 150.0, 0.0, TAU, 40, Color(1, 1, 1, 0.55 * (1.0 - q)), 2.0)
	_chrome(str(3 - idx), L.x * 0.5, 130.0, 108.0, Vector2(s, s), 1.0 - pow(q, 3.0) * 0.6)


func _hud_go(tl: float) -> void:
	var q := clampf(tl / 0.4, 0.0, 1.0)
	var shake := (rnd(floorf(tl * 40.0)) - 0.5) * 6.0 if tl < 1.2 else 0.0
	var s := lerpf(3.0, 1.0, 1.0 + 1.9 * pow(q - 1.0, 3.0) + 1.9 * pow(q - 1.0, 2.0))
	_chrome("FIGHT!", L.x * 0.5 + shake, 125.0 - shake * 0.5, 63.0, Vector2(s, s))
