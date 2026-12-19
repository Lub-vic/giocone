class_name W3DStoryMarks
extends RefCounted
## I segni della storia nel mondo 3D: terra bruciata delle tracce, il fratello scomparso, l'incendio al fienile,
## il quadrante che resta nella radura e il primo oggetto del futuro in piazza. Nessuna scritta.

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
	far_mat = sk.mat_prop.duplicate() as ShaderMaterial      # i segni luminosi si devono vedere da lontano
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
	# i primi resti dell'invasione: un carro rovesciato sulla strada verso il villaggio (resta per sempre)
	var wreck := _cart_cell(m)
	if wreck.x >= 0.0:
		out["carro_rov"] = ["carro_rovesciato", wreck]
	# la meta appena raggiunta: cerchio e fascio di luce per qualche secondo
	for id in StoryBeats.flash.keys():
		var f: Array = StoryBeats.flash[id]
		if Time.get_ticks_msec() > int(f[1]):
			StoryBeats.flash.erase(id)
			continue
		var c: Array = f[0]
		out["esito_" + str(id)] = ["esito", Vector2(float(c[0]) + 0.5, float(c[1]) + 0.5)]
	Campaign.marks(m, out)
	if bool(m.persist.get("futuro_in_piazza", false)):
		out["cabina"] = ["cabina", Vector2((m.SEEDS[0] as Vector2i) + Vector2i(-6, 4)) + Vector2(0.5, 0.5)]
	return out


## dove sta il carro rovesciato: scelto una volta, a un certo minuto dall'uscita dalle celle, davanti all'eroe sulla via del
## villaggio, fuori dalla strada. (-1, -1) = non ancora
func _cart_cell(m) -> Vector2:
	var saved: Array = m.persist.get("carro_rov", [])
	if saved.size() == 2:
		return Vector2(float(saved[0]), float(saved[1]))
	if not StoryClock.on(m) or m.area != "world" or Story.village_free(m) or StoryClock.now(m) < StoryClock.cfg("carro_rovesciato", "minuto", 2.0) * 60.0:
		return Vector2(-1, -1)
	var here: Vector2 = m.player.position / 16.0
	var home := Vector2(m.SEEDS[0])
	var dir := (home - here).normalized()
	if here.distance_to(home) < 30.0:
		return Vector2(-1, -1)      # gia' al villaggio: niente carro
	var spot: Vector2i = m.free_near(Vector2i((here + dir * StoryClock.cfg("carro_rovesciato", "distanza_celle", 20.0)).round()))
	m.persist["carro_rov"] = [spot.x, spot.y]
	return Vector2(spot) + Vector2(0.5, 0.5)


func update(m, dt: float) -> void:
	t += dt
	root.visible = sk.world_on and m.area == "world" and not m.side_scroll_active
	if not root.visible:
		return
	_follow_world()
	_rope(m)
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
		if kind == "fuoco":
			_burn(m, n, cell)


var rope_node: MeshInstance3D


## la fune del rampino (Campaign.rope): dalla mano dell'eroe, l'uncino vola al punto d'arrivo, la fune si tende mentre
## l'eroe viene tirato e alla fine si riavvolge. Ricostruita a ogni fotogramma con blocchi fra punti successivi.
func _rope(m) -> void:
	if Campaign.rope.is_empty():
		if rope_node != null:
			rope_node.visible = false
		return
	if rope_node == null:
		rope_node = MeshInstance3D.new()
		rope_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rope_node.material_override = far_mat
		root.add_child(rope_node)
	rope_node.visible = true
	var from: Vector2 = Campaign.rope["from"]
	var to: Vector2 = Campaign.rope["to"]
	var k: float = Campaign.rope["t"]
	var hero: Vector2 = m.player.position
	var throw_k := smoothstep(0.0, 1.0, clampf(k / 0.25, 0.0, 1.0))
	var back_k := clampf((k - 0.85) / 0.15, 0.0, 1.0)
	var head2 := from.lerp(to, throw_k).lerp(hero, back_k)
	var hc := hero / 16.0
	var hd := head2 / 16.0
	var hand := Vector3(hc.x, sk.elev_at(hc.x, hc.y) + 1.1, hc.y)
	var head := Vector3(hd.x, sk.elev_at(hd.x, hd.y) + 1.0 + sin(throw_k * PI) * 0.6, hd.y)
	var o := W3DBuilder.new()
	var rope_col := Color(0.62, 0.5, 0.32)
	var parts := 14
	var prev := hand
	for i in parts:
		var f := float(i + 1) / parts
		var at := hand.lerp(head, f)
		at.y += sin(f * PI) * 0.18 * (1.0 - throw_k * 0.7) + sin(f * 9.0 - k * 40.0) * 0.03 * (1.0 - back_k)
		var d := at - prev
		if d.length() > 0.001:
			var x := d.normalized()
			var z := x.cross(Vector3.UP)
			if z.length() < 0.01:
				z = Vector3.FORWARD
			z = z.normalized()
			var y := z.cross(x)
			o.box(Transform3D(Basis(x, y, z), (at + prev) * 0.5), Vector3(d.length() * 1.05, 0.09, 0.09), rope_col, 0.05)
		prev = at
	# l'uncino e' quello di tutto il gioco, piu' grande perche' si veda dall'alto
	var volo := (head - hand).normalized() if head.distance_to(hand) > 0.05 else Vector3.UP
	var lato := volo.cross(Vector3.UP)
	lato = lato.normalized() if lato.length() > 0.05 else Vector3.RIGHT
	var giro := Basis(lato, volo, lato.cross(volo))
	if throw_k < 1.0:
		giro = Basis(volo, k * 30.0) * giro      # in volo gira su se stesso
	RampinoUncino.disegna(o, Transform3D(giro.scaled_local(Vector3.ONE * 2.2), head))
	rope_node.mesh = o.mesh()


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


## un carro di legno su un fianco: pianale inclinato, una ruota ancora in aria, l'altra staccata, casse e sacchi sparsi
func _overturned_cart(n: Node3D, r: RandomNumberGenerator) -> void:
	var o := W3DBuilder.new()
	var wood := Color(0.2, 0.12, 0.07)
	var dark := Color(0.12, 0.08, 0.05)
	var tilt := Basis(Vector3.FORWARD, 1.35)      # il pianale e' quasi in piedi
	o.box(Transform3D(tilt, Vector3(0, 0.75, 0)), Vector3(3.0, 0.18, 1.7), wood, 0.2, 8)
	o.box(Transform3D(tilt, Vector3(0.45, 1.3, 0.8)), Vector3(2.8, 0.55, 0.12), dark, 0.2, 8)      # le sponde
	o.box(Transform3D(tilt, Vector3(0.45, 1.3, -0.8)), Vector3(2.8, 0.55, 0.12), dark, 0.2, 8)
	o.box(Transform3D(Basis(Vector3.UP, 0.15), Vector3(-1.5, 0.28, 0.4)), Vector3(2.4, 0.12, 0.12), wood, 0.2, 8)      # il timone spezzato a terra
	var rim := Basis(Vector3.RIGHT, PI / 2.0)
	o.cyl(Transform3D(rim, Vector3(0.9, 1.15, 1.05)), 0.62, 0.62, 0.1, 12, dark, 0.15)      # ruota in aria
	o.cyl(Transform3D(rim, Vector3(0.9, 1.15, 1.05)), 0.12, 0.12, 0.16, 6, wood, 0.15)
	o.cyl(Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.FORWARD, 1.5), Vector3(2.4, 0.2, -1.5)), 0.6, 0.6, 0.1, 12, dark, 0.15)      # ruota rotolata via
	for i in 5:
		var at := Vector3(r.randf_range(-3.2, -0.2), 0.2, r.randf_range(-2.2, 2.2))
		if i % 2 == 0:
			o.box(Transform3D(Basis(Vector3.UP, r.randf() * TAU), at), Vector3(0.6, 0.45, 0.5), Color(0.3, 0.2, 0.1), 0.15, 8)      # casse
		else:
			o.box(Transform3D(Basis(Vector3.UP, r.randf() * TAU), at + Vector3(0, -0.05, 0)), Vector3(0.7, 0.3, 0.45), Color(0.36, 0.3, 0.2), 0.3, 8)      # sacchi
	_mesh(n, o.mesh(), mat)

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
		"esito":
			o.cyl(Transform3D(Basis.IDENTITY, Vector3(0, 0.24, 0)), 3.6, 3.6, 0.03, 24, Color(0.5, 1.0, 0.85, 0.3), 0.1)
			o.cyl(Transform3D(Basis.IDENTITY, Vector3(0, 0.26, 0)), 2.6, 2.6, 0.03, 24, Color(0.03, 0.05, 0.05), 0.1)
			for i in 24:
				var a3 := TAU * i / 24.0
				o.box(Transform3D(Basis(Vector3.UP, -a3), Vector3(cos(a3) * 3.6, 0.4, sin(a3) * 3.6)), Vector3(0.9, 0.15, 0.3), Color(0.6, 1.0, 0.9, 0.3), 0.1, 8)
			for i in 6:
				var a4 := TAU * i / 6.0
				o.cyl(Transform3D(Basis.IDENTITY, Vector3(cos(a4) * 1.4, 0.1, sin(a4) * 1.4)), 0.2, 0.08, 9.0, 5, Color(0.6, 1.0, 0.9, 0.16), 0.05, false)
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
		"carro_rovesciato":
			_overturned_cart(n, r)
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
		_mesh(n, o.mesh(), far_mat if kind in ["quadrante", "fuoco", "carro", "reperto", "esito"] else mat)
	return n
