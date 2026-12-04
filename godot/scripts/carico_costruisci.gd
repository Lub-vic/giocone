extends SceneTree
## Costruisce UNA VOLTA il cuore del motore della fuga col carico: scenes/carico/cuore.tscn (Forma, Nucleo acceso che
## pulsa, Luce). Da qui in poi si modifica nell'editor di Godot; Cargo lo carica. Non sovrascrive.
## Uso: Godot --headless --path godot --script res://scripts/carico_costruisci.gd

func _init() -> void:
	var node := Node3D.new()
	node.name = "CuoreDelMotore"
	var b := W3DBuilder.new()
	var iron := Color(0.3, 0.31, 0.36)
	var dark := Color(0.14, 0.14, 0.17)
	var steel := Color(0.62, 0.65, 0.72)
	var rust := Color(0.45, 0.24, 0.13)
	b.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0)), Vector3(1.15, 0.62, 0.8), iron, 0.05, 0)
	b.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.36, 0)), Vector3(0.95, 0.16, 0.66), dark, 0.04, 0)
	for i in 4:      # le teste dei cilindri
		var x := -0.42 + i * 0.28
		b.cyl(Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(x, 0.3, -0.1)), 0.13, 0.12, 0.3, 8, steel, 0.04)
		b.cyl(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.02, 0.38)), 0.07, 0.07, 0.26, 6, rust, 0.05)
	b.cyl(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(-0.68, 0.02, 0.6)), 0.09, 0.09, 1.3, 8, rust, 0.05)
	for side: float in [-1.0, 1.0]:
		b.cyl(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(side * 0.62 - 0.07, -0.05, 0)), 0.3, 0.3, 0.14, 12, dark, 0.04)
		b.cyl(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(side * 0.72 - 0.05, -0.05, 0)), 0.1, 0.1, 0.1, 8, steel, 0.04)
	var mi := MeshInstance3D.new()
	mi.name = "Forma"
	mi.mesh = b.mesh()
	mi.set_meta("mat", "prop")
	node.add_child(mi)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.35, 0.12)
	var core := MeshInstance3D.new()
	core.name = "Nucleo"
	var ball := BoxMesh.new()
	ball.size = Vector3(0.34, 0.3, 0.1)
	core.mesh = ball
	core.material_override = glow
	core.position = Vector3(0, -0.02, 0.43)
	node.add_child(core)
	var light := OmniLight3D.new()
	light.name = "Luce"
	light.light_color = Color(1.0, 0.4, 0.18)
	light.light_energy = 1.1
	light.omni_range = 4.5
	light.position = Vector3(0, 0.3, 0.7)
	node.add_child(light)
	print("CARICO ", SceneBake.save(node, "res://scenes/carico/cuore.tscn"))
	node.free()
	quit(0)
