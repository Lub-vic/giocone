class_name W3DStoryMarks
extends RefCounted
## I segni della storia nel mondo 3D: terra bruciata delle tracce, il fratello scomparso, l'incendio al fienile, l'UFO
## sospeso sulla radura, il quadrante che vi resta e il primo oggetto del futuro in piazza. Nessuna scritta.

var sk: W3DSkin
var root: Node3D
var nodes := {}          # id -> Node3D
var mat: ShaderMaterial
var far_mat: ShaderMaterial
var t := 0.0


func setup(skin: W3DSkin) -> void:
	sk = skin
	root = Node3D.new()
	root.name = "SegniStoria"
	sk.vp.add_child(root)
	mat = sk.mat_prop.duplicate() as ShaderMaterial
	far_mat = sk.mat_prop.duplicate() as ShaderMaterial      # l'ufo si deve vedere da lontano
	_follow_world()


## il gioco cambia curvatura, dissolvenza e luce dei suoi materiali a ogni fotogramma: le copie devono seguirli,
## altrimenti i segni sprofondano sotto il terreno
func _follow_world() -> void:
	for key in ["curve", "fade_a", "fade_b", "boost", "sat_k", "floor_min", "patt"]:
		var value: Variant = sk.mat_prop.get_shader_parameter(key)
		if value != null:
			mat.set_shader_parameter(key, value)
			far_mat.set_shader_parameter(key, value)
	# cio' che deve farsi notare resta piu' chiaro del resto
	far_mat.set_shader_parameter("boost", 1.1)
	far_mat.set_shader_parameter("floor_min", 0.75)


## cio' che deve esserci adesso: id -> [genere, posizione in celle]
func _wanted(m) -> Dictionary:
	var out := {}
	for id in StoryBeats.open_sites(m):
		var b := StoryBeats.beat(id)
		if not b.is_empty() and str(b["tipo"]) == "traccia":
			out[id] = ["bruciatura", StoryBeats.site_pos(m, id) / 16.0]
	if Story.barn_status(m) == "active" and int(Story.flags(m).get(BarnMission.FIRE, 0)) == 1:
		out["fuoco"] = ["fuoco", BarnMission.fire_pos(m)]
	var spot: Array = m.persist.get("radura", [])
	if spot.size() == 2:
		var c := Vector2(float(spot[0]) + 0.5, float(spot[1]) + 0.5)
		if Story.is_done(m, "radura_done"):
			out["quadrante"] = ["quadrante", c]
		elif Missions.stage(m).get("id", "") == "radura" and StoryClock.on(m) and not Missions.radura_waiting(m):
			out["ufo"] = ["ufo", c]
	Campaign.marks(m, out)
	if bool(m.persist.get("futuro_in_piazza", false)):
		out["cabina"] = ["cabina", Vector2((m.SEEDS[0] as Vector2i) + Vector2i(-6, 4)) + Vector2(0.5, 0.5)]
	return out


func update(m, dt: float) -> void:
	t += dt
	root.visible = sk.world_on and m.area == "world" and not m.side_scroll_active
	if not root.visible:
		return
	_follow_world()
	var want := _wanted(m)
	for id in nodes.keys():
		if not want.has(id):
			(nodes[id] as Node3D).queue_free()
			nodes.erase(id)
	for id in want:
		var kind: String = want[id][0]
		var cell: Vector2 = want[id][1]
		if not nodes.has(id):
			nodes[id] = _make(kind)
			root.add_child(nodes[id])
		var n: Node3D = nodes[id]
		n.position = Vector3(cell.x, 0.0, cell.y)      # la vista lavora in celle di gioco
		if kind == "ufo":
			var ship: Node3D = n.get_node("nave")
			ship.position.y = 4.2 + sin(t * 1.4) * 0.3
			ship.rotation.y = t * 0.8
		elif kind == "fuoco":
			_burn(m, n, cell)


## le lingue guizzano ognuna per conto suo, la luce trema, e tutto si abbassa mentre lo si soffoca
func _burn(m, n: Node3D, cell: Vector2) -> void:
	var d := BarnMission.fire_dir(m)
	n.rotation.y = atan2(d.x, d.y)      # la parete resta alle spalle (-Z) delle fiamme
	var left := 1.0 - 0.75 * BarnMission.doused()
	var i := 0
	for c in n.get_children():
		if str(c.name).begins_with("lingua"):
			var k := 1.0 + 0.22 * sin(t * (7.0 + i * 1.7) + i * 2.1) + 0.12 * sin(t * (17.0 + i) + i)
			(c as Node3D).scale = Vector3(1.8, k * left * 1.25, 1.8)      # dall'alto serve mole
			(c as Node3D).rotation.z = 0.07 * sin(t * (3.0 + i * 0.6) + i)
			i += 1
	var light := n.get_node("luce") as OmniLight3D
	light.position.y = sk.elev_at(cell.x, cell.y) + 1.8
	light.light_energy = (2.6 + 0.6 * sin(t * 13.0) + 0.3 * sin(t * 29.0)) * left


func _mesh(parent: Node3D, mesh: Mesh, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _make(kind: String) -> Node3D:
	var n := Node3D.new()
	var o := W3DBuilder.new()
	var r := RandomNumberGenerator.new()
	r.seed = hash(kind)
	match kind:
		"bruciatura", "quadrante":
			var radius := 2.6 if kind == "bruciatura" else 6.0
			var ticks := 22 if kind == "bruciatura" else 48
			# il suolo ha gobbe fino a 0,2: i segni stanno appena sopra
			o.cyl(Transform3D(Basis.IDENTITY, Vector3(0, 0.22, 0)), radius * 0.8, radius * 0.8, 0.03, 18, Color(0.03, 0.02, 0.02), 0.2)
			for i in ticks:
				var a := TAU * i / ticks
				var long := 1.1 if kind == "quadrante" and i % 4 == 0 else 0.55
				var glow := Color(0.55, 0.9, 1.0, 0.2) if i % 2 == 0 else Color(0.08, 0.05, 0.04)
				o.box(Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * radius, 0.34, sin(a) * radius)), Vector3(long, 0.12, 0.22), glow, 0.1, 8)
			if kind == "quadrante":      # le lancette ferme
				o.box(Transform3D(Basis(Vector3.UP, 0.6), Vector3(1.4, 0.36, -0.9)), Vector3(3.6, 0.1, 0.3), Color(0.6, 0.9, 1.0, 0.25), 0.05, 8)
				o.box(Transform3D(Basis(Vector3.UP, 2.4), Vector3(-0.8, 0.36, -0.7)), Vector3(2.3, 0.1, 0.34), Color(0.6, 0.9, 1.0, 0.25), 0.05, 8)
		"fuoco":
			# terra annerita e assi crollate ai piedi della parete
			o.cyl(Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 0)), 2.0, 2.0, 0.03, 14, Color(0.03, 0.02, 0.02), 0.2)
			for i in 7:
				var at := Vector3(r.randf_range(-1.7, 1.7), 0.35, r.randf_range(-0.7, 0.5))
				o.box(Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.FORWARD, r.randf_range(-0.4, 0.4)), at), Vector3(1.3, 0.16, 0.2), Color(0.07, 0.04, 0.03), 0.15)
				o.box(Transform3D(Basis(Vector3.UP, r.randf() * TAU), at + Vector3(0, 0.1, 0)), Vector3(0.18, 0.1, 0.14), Color(1.0, 0.35, 0.05, 0.12), 0.1)
			# lingue appuntite sparse, di altezze molto diverse, piegate di lato: rosso scuro fuori, arancio dentro
			for i in 9:
				var f := W3DBuilder.new()
				var x := -1.8 + i * 0.45 + r.randf_range(-0.2, 0.2)
				var h := r.randf_range(1.0, 2.0) + (1.6 if i % 3 == 1 else 0.0)
				var lean := Vector3(r.randf_range(-0.7, 0.7), 0.0, r.randf_range(-0.3, 0.2))
				var mid := lean * 0.15 + Vector3(0, h * 0.45, 0)
				f.shard(Vector3.ZERO, mid, 0.3, 0.2, Color(0.66, 0.09, 0.01, 0.7), 0.15, 0.1, 0.05)
				f.shard(mid, lean + Vector3(0, h, 0), 0.2, 0.01, Color(0.8, 0.13, 0.01, 0.65), 0.2, 0.1, 0.05)
				f.shard(Vector3(0.04, 0, 0.2), lean * 0.5 + Vector3(0.04, h * 0.62, 0.22), 0.2, 0.01, Color(1.0, 0.4, 0.02, 0.45), 0.2, 0.1, 0.05)
				if i % 2 == 0:
					f.shard(Vector3(-0.03, 0, 0.32), Vector3(-0.03, h * 0.28, 0.34), 0.12, 0.01, Color(1.0, 0.75, 0.2, 0.25), 0.1, 0.1, 0.05)
				var tongue := _mesh(n, f.mesh(), far_mat)
				tongue.name = "lingua%d" % i
				tongue.position = Vector3(x, 0.2, r.randf_range(-0.7, 0.55))
			var light := OmniLight3D.new()
			light.name = "luce"
			light.light_color = Color(1.0, 0.5, 0.15)
			light.omni_range = 9.0
			light.position = Vector3(0, 1.8, 0.8)
			n.add_child(light)
			n.add_child(sk._make_smoke(Vector3(0, 2.4, -0.3)))
		"ufo":
			var ship := Node3D.new()
			ship.name = "nave"
			n.add_child(ship)
			_mesh(ship, W3DCine.ufo_mesh(), far_mat).scale = Vector3.ONE * 0.8
			for i in 10:      # la colonna di luce che lo fa trovare
				o.cyl(Transform3D(Basis.IDENTITY, Vector3(cos(TAU * i / 10.0) * 1.6, 0.1, sin(TAU * i / 10.0) * 1.6)), 0.1, 0.05, 3.6, 4, Color(0.5, 0.88, 1.0, 0.12), 0.05, false)
		"cabina":
			_mesh(n, sk.era80._mesh("cabina"), mat)
		"carro":      # il Carro d'Argento: un'auto, con attorno i segni di chi la veglia
			_mesh(n, sk.era80._mesh("auto_argento"), mat)
			for piece: String in ChaseModels.PIECES:      # fermo nel bosco sembra un carro corazzato, non un'automobile
				_mesh(n, ChaseModels.piece(piece), mat).transform = ChaseModels.piece_xf(piece)
			for i in 8:
				var a := TAU * i / 8.0
				o.cyl(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 2.8, 0.1, sin(a) * 2.8)), 0.16, 0.08, 1.5, 5, Color(0.8, 0.86, 0.95, 0.14), 0.05, false)
		"reperto":    # l'oggetto da prendere: scheggia luminosa su un cerchio bruciato
			o.cyl(Transform3D(Basis.IDENTITY, Vector3(0, 0.22, 0)), 1.5, 1.5, 0.03, 14, Color(0.04, 0.03, 0.03), 0.2)
			o.shard(Vector3(0, 0.3, 0), Vector3(0, 2.3, 0), 0.5, 0.05, Color(1.0, 0.82, 0.35, 0.22), 0.1, 0.1, 0.02)
			for i in 6:
				var a2 := TAU * i / 6.0
				o.cyl(Transform3D(Basis.IDENTITY, Vector3(cos(a2) * 1.2, 0.1, sin(a2) * 1.2)), 0.11, 0.04, 5.0, 4, Color(1.0, 0.86, 0.4, 0.12), 0.05, false)
	if o.v.size() > 0:
		_mesh(n, o.mesh(), far_mat if kind in ["ufo", "quadrante", "fuoco", "carro", "reperto"] else mat)
	return n
