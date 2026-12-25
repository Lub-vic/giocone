extends RefCounted
## LA VETTA DEL CAMPANILE: la scena del duello con Gigowatt (regole in climb_boss.gd, figura in climb_gigowatt.gd).
## La piattaforma sta molto sopra la salita, fuori dall'inquadratura dei muri. Gigowatt pende dalla trave della cella
## campanaria: la camera sta larga e bassa, per avere il colosso intero sopra Kilgore.

const V := ClimbSet.V
const LIFT := 900.0             # unita' sopra la cima della salita
const HERO_OUT := 1.0
const Hunchback := preload("res://scripts/climb_gigowatt.gd")
const Scenery_ := preload("res://scripts/climb_summit_set.gd")
const Signals := preload("res://scripts/climb_summit_fx.gd")
const CAM_EYE := Vector3(0.0, 140.0, 340.0)
const CAM_LOOK := Vector3(0.0, 128.0, -60.0)
const CAM_FOV := 60.0

const CLOAK := Color(0.38, 0.23, 0.50)
const CLOAK_DARK := Color(0.27, 0.16, 0.38)
const TRIM := Color(0.60, 0.42, 0.72)
const BONE := Color(0.72, 0.68, 0.60)
const SKIN := Color(0.47, 0.44, 0.50)
const BRONZE := Color(0.62, 0.45, 0.19)
const IRON := Color(0.43, 0.45, 0.53)

var t                           # ClimbTower
var node: Node3D
var figure
var scenery
var signals
var bolt_nodes: Array = []
var sparks: Array = []
var floating: Array = []
var jar: Node3D
var lights: Array = []
var hero_light: OmniLight3D
var clean := false             # Gigowatt "lowpoly nitido", come nella schermata di avvio: di serie, dal menu debug si torna ai pixel
var before := {}               # com'era il disegno del 3D, per rimetterlo
var mask_vp: SubViewport
var mask_cam: Camera3D
var bolts3d: Array = []        # i fulmini caduti: {node, life}


func _init(tower) -> void:
	t = tower
	node = Node3D.new()
	node.name = "Vetta"
	t.root.add_child(node)
	var top_y := float(t.rules.floors[t.rules.top]["y"])
	node.position = Vector3(0, (top_y + LIFT) * V, 0)
	scenery = Scenery_.new(tower, node)
	signals = Signals.new(tower, node)
	figure = Hunchback.new()
	figure.build(node, V)
	figure.apply_custom()      # il custode modificato fuori dal gioco, se c'e'
	_things()
	_lights()
	node.visible = false


func _things() -> void:
	# il fulmine nel barattolo, quando il custode e' caduto
	jar = Node3D.new()
	node.add_child(jar)
	jar.position = Vector3(ClimbBoss.JAR.x, 0, ClimbBoss.JAR.y) * V
	t._part(jar, Vector3(0, 1.0, 0), Vector3(8, 2, 8), Color.html("#6a4c24"))
	t._part(jar, Vector3(0, 11.0, 0), Vector3(8, 2, 8), Color.html("#8a6a34"))
	for corner: Vector2 in [Vector2(-3, -3), Vector2(3, -3), Vector2(-3, 3), Vector2(3, 3)]:
		t._part(jar, Vector3(corner.x, 6.0, corner.y), Vector3(1.0, 8.0, 1.0), Color.html("#a8884a"))
	t._part(jar, Vector3(0, 6.0, 0), Vector3(2.4, 7.0, 2.4), Color(0.75, 0.95, 1.0, 0.08))
	var halo := ClimbSet.soft_quad(jar, Vector2(7.0, 7.0), Color(0.55, 0.85, 1.0, 0.45), true)
	(halo[0] as MeshInstance3D).position = Vector3(0, 7.0, 0) * V
	# luna e alone dietro la sua testa: la sagoma si stacca dal cielo
	var glow := ClimbSet.soft_quad(node, Vector2(430.0, 320.0) * V, Color(0.42, 0.52, 0.9, 0.7), true)
	(glow[0] as MeshInstance3D).position = Vector3(0, 230.0, -300.0) * V
	var moon := ClimbSet.soft_quad(node, Vector2(84.0, 84.0) * V, Color(0.8, 0.86, 1.0, 0.9), true)
	(moon[0] as MeshInstance3D).position = Vector3(190.0, 280.0, -330.0) * V


func _omni(at: Vector3, col: Color, energy: float, reach: float, shadow := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach * V
	l.omni_attenuation = 1.1
	l.shadow_enabled = shadow
	l.position = at * V
	node.add_child(l)
	return l


func _lights() -> void:
	for x: float in [-98.0, 98.0]:      # la luce dei due bracieri
		lights.append(_omni(Vector3(x * 0.92, 32.0, 58.0), Color(1.0, 0.58, 0.24), 3.8, 210.0, true))
	# poca luce fredda: il colosso si deve vedere soprattutto nei lampi e controluce
	_omni(Vector3(-105.0, 125.0, -35.0), Color(0.48, 0.58, 1.0), 2.4, 230.0)
	_omni(Vector3(105.0, 125.0, -35.0), Color(0.62, 0.5, 1.0), 1.8, 230.0)
	_omni(Vector3(0.0, 120.0, 70.0), Color(0.55, 0.6, 0.85), 1.1, 280.0)
	hero_light = _omni(Vector3(0.0, 30.0, 40.0), Color(0.85, 0.9, 1.0), 2.0, 52.0)


# ------------------------------------------------------------------ ogni fotogramma
func update(dt: float) -> void:
	var b: ClimbBoss = t.rules.boss
	node.visible = true
	_style(bool(t.main.settings.get("gigowatt_lowpoly", true)))
	figure.pose(b, t.rules.t, dt)
	_view_hero()
	scenery.update(t.rules.t)
	signals.update(dt)
	jar.visible = b.defeated() and not b.got_bolt
	jar.rotation.y = t.rules.t * 0.8
	_view_bolts()
	_view_strikes(dt)
	for i3 in lights.size():
		(lights[i3] as OmniLight3D).light_energy = 3.4 * (1.0 + 0.12 * sin(t.rules.t * 13.0 + i3 * 2.1))
	for s: Dictionary in sparks:
		s["life"] = float(s["life"]) - dt
		var v: Vector3 = s["v"]
		v.y -= 120.0 * dt
		s["v"] = v
		var bit2: Node3D = s["node"]
		bit2.position += v * dt * V
		bit2.rotation += Vector3(7.0, 9.0, 5.0) * dt
		if float(s["life"]) <= 0.0:
			bit2.queue_free()
	sparks = sparks.filter(func(x2): return float(x2["life"]) > 0.0)


## lo stile alternativo vale SOLO per il custode: lui a piena risoluzione e bordi lisci, tutto il resto identico.
## Il 3D si disegna piu' grande e una maschera (un secondo occhio che vede solo lui) dice allo schermo quali punti
## lasciare nitidi: gli altri vengono ripresi sulla griglia solita, con gli stessi filtri
func _style(on: bool) -> void:
	if on != clean:
		clean = on
		var sk: W3DSkin = t.sk
		if on:
			before = {"size": sk.vp.size, "msaa": sk.vp.msaa_3d}
			sk.vp.size = Vector2i(1920, 1080)
			sk.vp.msaa_3d = Viewport.MSAA_DISABLED      # il resto deve restare a bordi netti: Gigowatt lo ammorbidisce il filtro
			_make_mask()
			sk.post_mat.set_shader_parameter("custode_mask", mask_vp.get_texture())
			sk.post_mat.set_shader_parameter("custode", 1.0)
			_sharp(1.0, mask_vp.get_texture())
		else:
			restore_style()
	if clean and mask_cam != null:
		var cam: Camera3D = t.sk.cam
		mask_cam.global_transform = cam.global_transform
		mask_cam.fov = cam.fov
		mask_cam.near = cam.near
		mask_cam.far = cam.far


func _make_mask() -> void:
	if mask_vp != null and is_instance_valid(mask_vp):
		mask_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		return
	mask_vp = SubViewport.new()
	mask_vp.size = Vector2i(1920, 1080)
	mask_vp.transparent_bg = true
	mask_vp.world_3d = t.sk.vp.find_world_3d()
	mask_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	t.add_child(mask_vp)
	mask_cam = Camera3D.new()
	mask_cam.cull_mask = Hunchback.LAYER
	var empty := Environment.new()
	empty.background_mode = Environment.BG_COLOR
	empty.background_color = Color(0, 0, 0, 0)
	mask_cam.environment = empty
	mask_vp.add_child(mask_cam)
	mask_cam.current = true
	# la maschera deve vedere anche le brace degli occhi
	for e: MeshInstance3D in figure.mask_eyes + figure.inner_eyes:
		e.layers = 1 | Hunchback.LAYER


## il filtro di nitidezza a tutto schermo non deve passare sul custode nitido
func _sharp(on: float, tex: Texture2D) -> void:
	var sk: W3DSkin = t.sk
	if sk.sharp_layer == null:
		return
	var mat := (sk.sharp_layer.get_child(0) as ColorRect).material as ShaderMaterial
	mat.set_shader_parameter("custode", on)
	mat.set_shader_parameter("custode_mask", tex)


## si chiama anche quando la scalata si chiude
func restore_style() -> void:
	if before.is_empty():
		return
	clean = false
	var sk: W3DSkin = t.sk
	sk.vp.size = before["size"]
	sk.vp.msaa_3d = before["msaa"]
	sk.post_mat.set_shader_parameter("custode", 0.0)
	_sharp(0.0, null)
	if mask_vp != null and is_instance_valid(mask_vp):
		mask_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	before = {}


func _view_hero() -> void:
	var b: ClimbBoss = t.rules.boss
	var p: Dictionary = b.p
	var hero: Node3D = t.hero
	var dead: bool = t.over == "dead"
	t.climber.visible = false
	hero_light.position = Vector3(p["x"], float(p["y"]) + 28.0, float(p["z"]) + 14.0) * V
	hero.visible = not (float(t.rules.h["inv"]) > 0.0 and int(t.rules.t * 14.0) % 2 == 0 and not dead)
	hero.position = node.position + Vector3(p["x"], float(p["y"]) + HERO_OUT, p["z"]) * V
	var face: float = p["face"]
	hero.basis = Basis.looking_at(Vector3(face, 0.0, 0.42).normalized(), Vector3.UP)
	if dead:
		hero.rotate_object_local(Vector3.BACK, clampf((ClimbTower.DEAD_TIME - t.over_t) / 0.55, 0.0, 1.0) * 1.5)
	if float(p["dash"]) > 0.0:
		hero.rotate_object_local(Vector3.BACK, -face * (1.0 - float(p["dash"]) / ClimbBoss.DASH_TIME) * TAU)
	var cast: float = p["cast"]
	t.hero.drive({"x": float(p["walk"]) * ClimbBoss.RUN * V, "t": t.rules.t, "face": face, "state": "idle", "air": float(p["y"]) > 0.0, "weapon": "staff",
			"aim": Vector2.RIGHT, "wind": 1.0 if cast > 0.12 else 0.0, "strike": 1.0 if cast > 0.0 and cast <= 0.12 else 0.0})


func _view_bolts() -> void:
	var b: ClimbBoss = t.rules.boss
	while bolt_nodes.size() < b.bolts.size():
		var n := Node3D.new()
		node.add_child(n)
		t._part(n, Vector3.ZERO, Vector3.ONE * 4.2, Color(0.78, 0.55, 1.0, 0.06))
		var halo := ClimbSet.soft_quad(n, Vector2(1.8, 1.8), Color(0.65, 0.4, 1.0, 0.6), true)
		(halo[0] as Node3D).position = Vector3.ZERO
		bolt_nodes.append(n)
	for i in bolt_nodes.size():
		var node_i: Node3D = bolt_nodes[i]
		node_i.visible = i < b.bolts.size()
		if node_i.visible:
			node_i.position = (b.bolts[i]["p"] as Vector3) * V


## i fulmini: un nastro spezzato dal cielo al punto, bianco e azzurro, che si spegne in un attimo
func _view_strikes(dt: float) -> void:
	var b: ClimbBoss = t.rules.boss
	for s: Array in b.strikes:
		if s.size() < 5:      # non ancora disegnato
			s.append(true)
			_make_strike(Vector3(float(s[0]), float(s[1]), float(s[2])))
	for row: Dictionary in bolts3d:
		row["life"] = float(row["life"]) - dt
		var n: Node3D = row["node"]
		n.visible = float(row["life"]) > 0.0 and fmod(float(row["life"]), 0.08) > 0.025
		var vita := clampf(float(row["life"]) / 0.4, 0.0, 1.0)
		if row.has("flare"):      # il lampo al suolo e la luce si spengono piano, il filo sfarfalla
			(row["flare"] as StandardMaterial3D).albedo_color.a = 0.9 * vita
			(row["core"] as StandardMaterial3D).albedo_color.a = 0.95 * vita * vita
			(row["light"] as OmniLight3D).light_energy = 14.0 * vita
		if float(row["life"]) <= 0.0:
			n.queue_free()
	bolts3d = bolts3d.filter(func(x): return float(x["life"]) > 0.0)


## un tratto luminoso fra due punti (unita' del duello): scatola sottile, additiva se "add"
func _seg(parent: Node3D, a: Vector3, c: Vector3, w: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bar := BoxMesh.new()
	bar.size = Vector3(w, a.distance_to(c), w) * V
	mi.mesh = bar
	mi.material_override = mat
	var y := (c - a).normalized()
	var x := y.cross(Vector3.BACK).normalized()
	if x.length() < 0.01:
		x = Vector3.RIGHT
	mi.transform = Transform3D(Basis(x, y, x.cross(y)), (a + c) * 0.5 * V)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _luce_mat(col: Color, add: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.disable_fog = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if col.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.disable_fog = true      # con la foschia si vedrebbe il riquadro
	return m


## il fulmine: dal cielo al punto, a zig-zag fitto con tre rami laterali; nucleo bianco, guaina azzurra e alone largo (additivi),
## lampo al suolo e scintille. Dura un attimo e sfarfalla.
func _make_strike(at: Vector3) -> void:
	var n := Node3D.new()
	node.add_child(n)
	var top := at + Vector3(randf_range(-70.0, 70.0), 540.0, randf_range(-80.0, -20.0))
	var pts: Array = []
	var steps := 22
	var drift := 0.0
	for k in steps + 1:
		var f := float(k) / steps
		var q := top.lerp(at, f)
		if k > 0 and k < steps:
			drift = clampf(drift * 0.55 + randf_range(-20.0, 20.0), -34.0, 34.0)      # il filo si piega e torna: niente scala regolare
			q += Vector3(drift, 0.0, randf_range(-9.0, 9.0))
		pts.append(q)
	var nucleo := _luce_mat(Color(1.0, 1.0, 1.0), false)
	var guaina := _luce_mat(Color(0.55, 0.8, 1.0, 0.55), true)
	var alone := _luce_mat(Color(0.35, 0.55, 1.0, 0.16), true)
	for k2 in steps:
		var a: Vector3 = pts[k2]
		var c: Vector3 = pts[k2 + 1]
		_seg(n, a, c, 2.2, nucleo)
		_seg(n, a, c, 5.6, guaina)
		_seg(n, a, c, 13.0, alone)
	# i rami: partono da un punto a meta' e scendono di traverso, sempre piu' sottili
	for rami in 3:
		var from_k := randi_range(5, 15)
		var p: Vector3 = pts[from_k]
		var side := -1.0 if rami % 2 == 0 else 1.0
		for k3 in randi_range(3, 5):
			var nxt := p + Vector3(side * randf_range(8.0, 22.0), -randf_range(14.0, 30.0), randf_range(-6.0, 6.0))
			var w := 1.6 - 0.25 * k3
			_seg(n, p, nxt, w, nucleo)
			_seg(n, p, nxt, w * 3.0, guaina)
			p = nxt
	# lampo al suolo e luce
	var flare := ClimbSet.soft_quad(n, Vector2(150.0, 150.0) * V, Color(0.7, 0.88, 1.0, 0.9), true)
	(flare[0] as Node3D).position = (at + Vector3(0, 6.0, 4.0)) * V
	var core := ClimbSet.soft_quad(n, Vector2(46.0, 46.0) * V, Color(1.0, 1.0, 1.0, 0.95), true)
	(core[0] as Node3D).position = (at + Vector3(0, 6.0, 6.0)) * V
	var light := OmniLight3D.new()
	light.light_color = Color(0.7, 0.85, 1.0)
	light.light_energy = 14.0
	light.omni_range = 300.0 * V
	light.position = (at + Vector3(0, 40.0, 0)) * V
	n.add_child(light)
	bolts3d.append({"node": n, "life": 0.4, "flare": flare[1], "core": core[1], "light": light})
	burst(at + Vector3(0, 3.0, 0), Color(0.75, 0.92, 1.0, 0.3), 38)


func burst(at: Vector3, col: Color, count: int) -> void:
	for i in count:
		var n := Node3D.new()
		node.add_child(n)
		n.position = at * V
		t._part(n, Vector3.ZERO, Vector3.ONE * randf_range(2.0, 4.5), col)
		sparks.append({"node": n, "v": Vector3(randf_range(-60.0, 60.0), randf_range(10.0, 90.0), randf_range(-35.0, 45.0)), "life": randf_range(0.3, 0.7)})


## dove finisce sullo schermo un punto della vetta (per le scritte)
func world(at: Vector3) -> Vector3:
	return node.position + at * V


func camera(sk, shake: float) -> void:
	var origin: Vector3 = t.base + node.position
	var jitter := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * shake * 0.16
	sk.cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	sk.cam.fov = CAM_FOV
	sk.cam.near = 1.0
	sk.cam.far = 600.0
	sk.cam.position = origin + CAM_EYE * V + jitter
	sk.cam.look_at(origin + CAM_LOOK * V + jitter, Vector3.UP)
