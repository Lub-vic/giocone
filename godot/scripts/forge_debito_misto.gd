extends "res://scripts/forge_debito_fresa.gd"
## IL DEBITO, versione mista: il corpo del gobbo (gobba, veste, braccia meccaniche, rottami) con la bocca di lampreda della fresa
## al posto della testa. Stessa interfaccia del gobbo: build(), anima(), set_mask(), cuore, arms, body, head.


func build(parent: Node3D, scale_v: float) -> Node3D:
	v = scale_v
	var root := Node3D.new()
	root.name = "Gobbo"
	parent.add_child(root)
	rig_root = root
	anelli.clear()
	petali.clear()
	occhi_pos.clear()
	occhi.clear()
	_body(root)
	# gli extra del gobbo appendono il loro cuore a "inside" (il collo del vecchio modello): qui lo si tiene nascosto
	inside = Node3D.new()
	inside.name = "dentro_vecchio"
	root.add_child(inside)
	_extras(root)
	inside.visible = false
	_head(root)
	arms.clear()
	for i in 2:
		_arm(root, i)
	_lights(root)
	return root


## la bocca sul collo del gobbo: piu' piccola e rivolta in avanti e un po' in alto; il collo e' un tubo di carne con vene, cavi e cisti
func _head(root: Node3D) -> void:
	var a0 := Vector3(-8, 70, -116)
	var a1 := Vector3(4, 62, -96)
	var a2 := Vector3(10, 54, -74)
	tube([a0, a1, a2], [26.0, 24.0, 27.0], "lingua", 16, 0.12, 8, 0.1, 12)
	for vn in 5:
		var av := TAU * float(vn) / 5.0
		var vp: Array = []
		for s in 6:
			var ts := float(s) / 5.0
			var cp: Vector3 = _spline([a0, a1, a2], ts)
			vp.append(cp + Vector3(cos(av + ts * 4.0) * 26.0, sin(av + ts * 4.0) * 26.0, 0.0))
		tube(vp, [2.2, 2.6, 2.2, 2.6, 2.2, 2.4], "red", 5, 0.2, 0, 0.1, 18)
	for c in 6:
		var ac := TAU * hash3(c, 1.0, 3.0)
		var cp2: Vector3 = _spline([a0, a1, a2], 0.1 + 0.8 * hash3(c, 2.0, 3.0))
		var sd := 1.0 if cos(ac) > 0.0 else -1.0
		tube([cp2 + Vector3(cos(ac) * 22.0, sin(ac) * 22.0, 0), cp2 + Vector3(sd * 30.0, -26.0, -6.0 + 12.0 * hash3(c, 5.0, 3.0)), cp2 + Vector3(sd * 40.0, -70.0, 4.0)], [3.0, 2.6, 2.2], "cable", 6, 0.08, 0, 0.1, 12)
	for i in 7:
		var ti := 0.15 + 0.75 * hash3(i, 1.0, 6.0)
		var pc: Vector3 = _spline([a0, a1, a2], ti)
		var ai := TAU * hash3(i, 2.0, 6.0)
		var out := Vector3(cos(ai), sin(ai), 0.0)
		var rs := 6.0 + 8.0 * hash3(i, 3.0, 6.0)
		blob(pc + out * 24.0, Vector3(rs, rs * 0.9, rs), "lingua" if i % 2 == 0 else "red", 0.35, 2, 0.1)
		if i % 2 == 0:
			occhi_pos.append([pc + out * (24.0 + rs * 0.8), 2.4 + 1.4 * hash3(i, 4.0, 6.0)])
	_flush(body, "collo", 1)
	for oc: Array in occhi_pos:
		var eye := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = float(oc[1]) * v
		ball.height = float(oc[1]) * 2.0 * v
		ball.radial_segments = 6
		ball.rings = 3
		eye.mesh = ball
		eye.material_override = _glow(Color(1.0, 0.05, 0.02), 6.5)
		eye.position = (oc[0] as Vector3) * v
		body.add_child(eye)
		occhi.append(eye)
	testa_pos = HEAD
	escala = 0.62
	_testa_fresa(root)


func anima(t: float, dt: float, pr: Dictionary) -> void:
	var breathe := sin(t * 1.5) * 1.8
	var lean: Vector3 = pr.get("lean", Vector3.ZERO)
	var head_at: Vector3 = HEAD + (pr.get("head", Vector3.ZERO) as Vector3)
	var nod: Vector3 = pr.get("nod", Vector3.ZERO)
	var open: float = pr.get("open", 0.0)
	if pr.get("direct", false):
		smooth_lean = lean
		smooth_head = head_at
		smooth_nod = nod
	else:
		var ease_ := 1.0 - exp(-dt * 6.0)
		smooth_lean = smooth_lean.lerp(lean, ease_)
		smooth_head = smooth_head.lerp(head_at, ease_)
		smooth_nod = smooth_nod.lerp(nod, ease_)
	var offset := smooth_lean + Vector3(0, breathe, 0)
	body.position = offset * v
	var rot := Basis.from_euler(smooth_nod + Vector3(sin(t * 0.9) * 0.025, 0.0, sin(t * 0.6) * 0.03))
	head.transform = Transform3D((rot * testa_base).scaled(Vector3.ONE * escala), (smooth_head + offset + Vector3(0, sin(t * 1.5 + 0.9) * 0.8, 0)) * v)
	for an: Dictionary in anelli:
		an["ang"] = float(an["ang"]) + dt * float(an["vel"]) * (1.0 - 0.85 * open)
		(an["nodo"] as Node3D).transform = Transform3D(Basis.from_euler(an["tilt"] as Vector3) * Basis(Vector3.BACK, float(an["ang"])), Vector3(0, 0, float(an["z"])) * v)
	set_mask(open)
	var polsi: Array = pr.get("polsi", [Vector3(-95, 18, -10), Vector3(95, 18, -10)])
	for i in 2:
		_braccio_ik(i, polsi[i], offset)
	if cuore != null:
		cuore.scale = Vector3.ONE * (1.0 + 0.16 * sin(t * 9.0))
	for ei in occhi.size():
		var e: MeshInstance3D = occhi[ei]
		e.visible = fmod(t + ei * 0.83, 3.1 + 0.4 * (ei % 3)) > 0.16
		e.scale = Vector3(1.0, 0.7, 1.0) * (1.0 + 0.12 * sin(t * 3.0 + ei))
