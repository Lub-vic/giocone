extends RefCounted
## I segnali del duello in vetta. Il cerchio dello schianto e la striscia della spazzata hanno la stessa grafica degli
## avvisi dell'attacco dell'ufo (w3d_skin.side_scroll_temporal_add_drop): disco velato e anello morbido rosso che
## pulsano. Le onde del rintocco sono anelli di luce (shaders/summit_wave.gdshader) con le schegge che saltano.

const V := ClimbSet.V
const RED := Color(1.0, 0.14, 0.1)
const WAVES := 4
const ARC_STEPS := 56
const ROOF := Rect2(-108.0, -84.0, 216.0, 168.0)      # x, z: oltre non c'e' pavimento

var t                       # ClimbTower
var node: Node3D
var mark: Node3D
var arcs: Array = []        # una striscia per mano
var wave_nodes: Array = []
var chips: Array = []
var chip_t := 0.0


static func _material(alpha: float, glow: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(RED.r, RED.g, RED.b, alpha)
	m.emission_enabled = true
	m.emission = RED
	m.emission_energy_multiplier = glow
	m.disable_fog = true
	return m


static func _mesh(parent: Node3D, mesh: Mesh, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _init(tower, parent: Node3D) -> void:
	t = tower
	node = Node3D.new()
	node.name = "Segnali"
	parent.add_child(node)
	_make_mark()
	for side in 2:
		_make_arc(side)
	var ring := _wave_mesh()
	var shader: Shader = load("res://shaders/summit_wave.gdshader")
	for i in WAVES:
		var m := ShaderMaterial.new()
		m.shader = shader
		var from := ClimbBoss.WAVE_FROM
		m.set_shader_parameter("bounds", Vector4(ROOF.position.x - from.x, ROOF.end.x - from.x, ROOF.position.y - from.y, ROOF.end.y - from.y) * V)
		m.set_shader_parameter("trail", 42.0 * V)
		var wave := _mesh(node, ring, m)
		wave.position = Vector3(from.x, 1.6, from.y) * V
		wave.custom_aabb = AABB(Vector3(-300, -2, -300) * V, Vector3(600, 40, 600) * V)
		wave.visible = false
		wave_nodes.append(wave)


## il disco e l'anello dell'ufo, in scala sul raggio dello schianto
func _make_mark() -> void:
	mark = Node3D.new()
	node.add_child(mark)
	var disc := CylinderMesh.new()
	disc.top_radius = 1.6
	disc.bottom_radius = 1.6
	disc.height = 0.025
	disc.radial_segments = 96
	var torus := TorusMesh.new()
	torus.inner_radius = 0.08
	torus.outer_radius = 2.25
	torus.rings = 32
	torus.ring_segments = 96
	var fill := _material(0.035, 0.08)
	var ring := _material(0.16, 0.18)
	_mesh(mark, disc, fill)
	_mesh(mark, torus, ring)
	mark.set_meta("fill", fill)
	mark.set_meta("ring", ring)
	mark.visible = false


func _inside(at: Vector2) -> Vector2:
	return at.clamp(ROOF.position, ROOF.end)


## la striscia che la mano spazzera': velo fra le due braccia dell'arco e un cordone morbido sui due orli
func _make_arc(side: int) -> void:
	var root := Node3D.new()
	node.add_child(root)
	var inner: Array = []
	var outer: Array = []
	var b: ClimbBoss = t.rules.boss
	for i in ARC_STEPS + 1:
		var h: Vector3 = b.sweep_point(float(i) / ARC_STEPS, side)
		var tip := Vector2(h.x, h.z)
		var away := (tip - ClimbBoss.SWEEP_PIVOT).normalized()
		inner.append(_inside(ClimbBoss.SWEEP_PIVOT.lerp(tip, 0.52)))
		outer.append(_inside(tip + away * ClimbBoss.SWEEP_WIDTH * 0.85))
	var flat := SurfaceTool.new()
	flat.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i2 in ARC_STEPS:
		for q: Vector2 in [inner[i2], outer[i2], outer[i2 + 1], inner[i2], outer[i2 + 1], inner[i2 + 1]]:
			flat.add_vertex(Vector3(q.x, 0.9, q.y) * V)
	var fill := _material(0.05, 0.08)
	_mesh(root, flat.commit(), fill)
	var ring := _material(0.16, 0.18)
	for edge: Array in [inner, outer]:
		for thick: float in [6.5, 2.6]:       # largo e velato, poi il cuore piu' pieno, come l'anello dell'ufo
			var tube := SurfaceTool.new()
			tube.begin(Mesh.PRIMITIVE_TRIANGLES)
			var rows: Array = []
			for i3 in ARC_STEPS + 1:
				var at: Vector2 = edge[i3]
				var next: Vector2 = edge[mini(i3 + 1, ARC_STEPS)]
				var prev: Vector2 = edge[maxi(i3 - 1, 0)]
				var dir := (next - prev).normalized() if next.distance_to(prev) > 0.01 else Vector2.RIGHT
				var across := Vector2(-dir.y, dir.x)
				var row: Array = []
				for k in 9:
					var a := PI * k / 8.0
					var off := across * cos(a) * thick
					row.append(Vector3(at.x + off.x, 0.8 + sin(a) * thick * 0.55, at.y + off.y) * V)
				rows.append(row)
			for i4 in ARC_STEPS:
				if (edge[i4] as Vector2).distance_to(edge[i4 + 1]) < 0.3:
					continue           # il tratto schiacciato contro l'orlo del tetto
				for k2 in 8:
					for q3: Vector3 in [rows[i4][k2], rows[i4 + 1][k2], rows[i4 + 1][k2 + 1], rows[i4][k2], rows[i4 + 1][k2 + 1], rows[i4][k2 + 1]]:
						tube.add_vertex(q3)
			_mesh(root, tube.commit(), ring)
	root.set_meta("fill", fill)
	root.set_meta("ring", ring)
	root.visible = false
	arcs.append(root)


## anello di raggio 1 per lo shader: la corona a terra (UV.y dalla coda al fronte) e il velo che sale
func _wave_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around := 144
	for pass_ in 2:
		var rows := 8 if pass_ == 0 else 3
		for j in rows:
			for i in around:
				for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var u := float(i + corner.x) / around
					var v := float(j + corner.y) / rows
					st.set_uv(Vector2(u, v))
					st.set_uv2(Vector2(pass_, 0))
					st.add_vertex(Vector3(sin(u * TAU), 0.0, cos(u * TAU)))
	return st.commit()


func _pulse(root: Node3D, warning: float, time: float, strong: float) -> void:
	var pulse := 0.55 + absf(sin(time * 8.0)) * 0.45
	var alpha := lerpf(0.07, 0.26, clampf(warning, 0.0, 1.0)) * pulse * strong
	(root.get_meta("fill") as StandardMaterial3D).albedo_color = Color(RED.r, RED.g, RED.b, alpha * 0.55)
	(root.get_meta("ring") as StandardMaterial3D).albedo_color = Color(RED.r, RED.g, RED.b, alpha)


func update(dt: float) -> void:
	var b: ClimbBoss = t.rules.boss
	var now: float = t.rules.t
	mark.visible = b.state == "slam_tel" or b.state == "slam"
	if mark.visible:
		var warn := b.state_t / ClimbBoss.SLAM_TEL if b.state == "slam_tel" else 1.0
		var locked := b.state == "slam" or b.state_t >= ClimbBoss.SLAM_LOCK
		mark.position = Vector3(b.target.x, 0.6, b.target.y) * V
		_pulse(mark, warn, now, 1.5 if locked else 1.0)       # quando smette di inseguire si accende
		var beat := 0.55 + absf(sin(now * 8.0)) * 0.45
		var fit := ClimbBoss.SLAM_RADIUS * V / 2.0
		mark.scale = Vector3.ONE * fit * (1.05 + beat * 0.15) * (1.0 if locked else lerpf(1.25, 1.0, warn / 0.7))
	for side in 2:
		var arc: Node3D = arcs[side]
		arc.visible = (b.state == "sweep_tel" or (b.state == "sweep" and b.state_t < 0.2)) and b.side == side
		if arc.visible:
			_pulse(arc, b.state_t / b.tel_time if b.state == "sweep_tel" else 1.0, now, 1.25)
	chip_t -= dt
	var drop := chip_t <= 0.0
	if drop:
		chip_t = 0.035
	for i in wave_nodes.size():
		var wave: MeshInstance3D = wave_nodes[i]
		var live := i < b.waves.size() and b.state != "dead" and float(b.waves[i]["delay"]) <= 0.0
		wave.visible = live
		if not live:
			continue
		var radius: float = b.waves[i]["r"]
		var m: ShaderMaterial = wave.material_override
		m.set_shader_parameter("radius", radius * V)
		m.set_shader_parameter("height", lerpf(17.0, 7.0, clampf(radius / 190.0, 0.0, 1.0)) * V)
		m.set_shader_parameter("strength", clampf(radius / 12.0, 0.0, 1.0) * clampf((200.0 - radius) / 50.0, 0.0, 1.0))
		m.set_shader_parameter("tm", now + i * 1.7)
		if drop:       # le schegge di pietra sollevate dal fronte
			for n in 2:
				var a := randf_range(-1.35, 1.35)
				var at := ClimbBoss.WAVE_FROM + Vector2(sin(a), cos(a)) * radius
				if ROOF.has_point(at):
					_chip(Vector3(at.x, 2.0, at.y), Vector3(sin(a) * 26.0, randf_range(34.0, 70.0), cos(a) * 26.0))
	for c: Dictionary in chips:
		c["life"] = float(c["life"]) - dt
		var vel: Vector3 = c["v"]
		vel.y -= 220.0 * dt
		c["v"] = vel
		var bit: Node3D = c["node"]
		bit.position += vel * dt * V
		bit.rotation += Vector3(9.0, 7.0, 11.0) * dt
		if float(c["life"]) <= 0.0:
			bit.queue_free()
	chips = chips.filter(func(x): return float(x["life"]) > 0.0)


func _chip(at: Vector3, vel: Vector3) -> void:
	var bit := Node3D.new()
	node.add_child(bit)
	bit.position = at * V
	var warm := randf() < 0.25
	t._part(bit, Vector3.ZERO, Vector3.ONE * randf_range(1.0, 2.6), Color(1.0, 0.78, 0.35, 0.25) if warm else ClimbSet.tone("#6a6270", randf_range(0.8, 1.2)))
	chips.append({"node": bit, "v": vel, "life": randf_range(0.2, 0.42)})
