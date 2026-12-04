extends SceneTree
## Costruisce UNA VOLTA gli oggetti dello scorrimento laterale in scenes/scorrimento/ (4 dic): falo' spento e acceso,
## sarcofago, muro crollato (tre varianti), fossa, urna, ruota da recuperare. Da qui in poi si modificano nell'editor di
## Godot; SidePlay li mette lungo la strada (dove, lo decidono le regole). Materiali: meta "mat" = "stand" (figure e
## oggetti) o "prop" (gli ostacoli), rimessi vivi nel gioco. Non sovrascrive.
## Uso: Godot --headless --path godot --script res://scripts/scorrimento_costruisci.gd

const DIR := "res://scenes/scorrimento/"
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.seed = 6007
	_save("falo_spento", _fire(false), "stand")
	_save("falo_acceso", _fire(true), "stand")
	_save("sarcofago", _tomb(), "prop")
	for i in 3:
		_save("muro_%d" % i, _wall(), "prop")
	_save("fossa", _pit(), "prop")
	_save("urna", _urn(), "stand")
	_save("ruota", _wheel(), "stand")
	quit(0)


func _save(name: String, o: W3DBuilder, mat: String) -> void:
	var root := Node3D.new()
	root.name = name.capitalize().replace(" ", "")
	var mi := MeshInstance3D.new()
	mi.name = "Forma"
	mi.mesh = o.mesh()
	mi.set_meta("mat", mat)
	root.add_child(mi)
	print("SCORRIMENTO ", SceneBake.save(root, DIR + name + ".tscn"))
	root.free()


func _fire(lit: bool) -> W3DBuilder:
	var o := W3DBuilder.new()
	for k in 5:
		var a := TAU * k / 5.0
		o.box(Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, 0.5), Vector3(cos(a) * 0.3, 0.22, sin(a) * 0.3)), Vector3(0.2, 0.75, 0.2), Color(0.16, 0.1, 0.06), 0.12, 8)
	for k in 8:
		var a := TAU * k / 8.0
		o.rock(Vector3(cos(a) * 0.72, 0.1, sin(a) * 0.72), Vector3(0.28, 0.2, 0.28), Color(0.3, 0.3, 0.33), 0.2, 0.4, a)
	if lit:
		for row in [[0.35, 0.52, Color(1.0, 0.42, 0.08, 0.1)], [0.7, 0.36, Color(1.0, 0.66, 0.12, 0.08)], [1.0, 0.2, Color(1.0, 0.9, 0.45, 0.05)], [1.25, 0.1, Color(1.0, 0.95, 0.7, 0.03)]]:
			o.box(Transform3D(Basis(Vector3.UP, 0.7), Vector3(0, row[0], 0)), Vector3(row[1], 0.34, row[1]), row[2], 0.08, 8)
	return o


## un sarcofago di traverso: ci si sale (larghezza 2,4: la usano le regole)
func _tomb() -> W3DBuilder:
	var wide := 2.4
	var stone := Color(0.36, 0.35, 0.4)
	var o := W3DBuilder.new()
	o.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.4, 0)), Vector3(wide - 0.2, 0.8, 2.1), stone * 0.85, 0.14, 8)
	o.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.93, 0)), Vector3(wide, 0.24, 2.3), stone * 1.15, 0.12, 8)
	o.box(Transform3D(Basis.IDENTITY, Vector3(0, 1.07, 0)), Vector3(wide * 0.62, 0.06, 0.2), stone * 1.4, 0.08, 8)
	o.box(Transform3D(Basis.IDENTITY, Vector3(-wide * 0.12, 1.07, 0)), Vector3(0.2, 0.06, 1.0), stone * 1.4, 0.08, 8)
	return o


## un muro crollato (larghezza 0,8)
func _wall() -> W3DBuilder:
	var wide := 0.8
	var stone := Color(0.36, 0.35, 0.4)
	var o := W3DBuilder.new()
	for row in 4:
		for k in 5:
			if row < 3 or k % 2 == 0:
				o.box(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)), Vector3(rng.randf_range(-0.06, 0.06), 0.15 + row * 0.29, -0.92 + k * 0.46)),
						Vector3(wide, 0.27, 0.44), stone * rng.randf_range(0.8, 1.2), 0.14, 8)
	return o


## una fossa scoperchiata attraverso la strada (larghezza 1,9)
func _pit() -> W3DBuilder:
	var wide := 1.9
	var stone := Color(0.36, 0.35, 0.4)
	var o := W3DBuilder.new()
	for k in 4:
		o.box(Transform3D(Basis.IDENTITY, Vector3(-wide * 0.5 + wide * (k + 0.5) / 4.0, 0.05, 0)), Vector3(wide / 4.0 + 0.02, 0.05, 2.5), Color(0.015, 0.01, 0.02), 0.03, 8)
	for side in [-1.0, 1.0]:
		for k in 6:
			o.rock(Vector3(side * (wide * 0.5 + 0.12), 0.12, -1.2 + k * 0.48), Vector3(0.24, 0.2, 0.34), stone * rng.randf_range(0.8, 1.15), 0.2, 0.4, rng.randf() * TAU)
	o.box(Transform3D(Basis(Vector3.BACK, 0.28), Vector3(wide * 0.5 + 0.35, 0.65, -1.55)), Vector3(0.14, 1.3, 0.14), Color(0.28, 0.2, 0.13), 0.12, 8)
	o.box(Transform3D(Basis(Vector3.BACK, 0.28), Vector3(wide * 0.5 + 0.25, 0.95, -1.55)), Vector3(0.7, 0.13, 0.13), Color(0.28, 0.2, 0.13), 0.12, 8)
	return o


func _urn() -> W3DBuilder:
	var o := W3DBuilder.new()
	var clay := Color(0.4, 0.24, 0.15)
	for row in [[0.12, 0.5], [0.34, 0.78], [0.58, 0.84], [0.82, 0.62], [1.0, 0.34], [1.14, 0.5]]:
		o.box(Transform3D(Basis.IDENTITY, Vector3(0, row[0], 0)), Vector3(row[1], 0.23, row[1]), clay * (1.0 + 0.2 * (float(row[0]) - 0.5)), 0.08, 8)
	o.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.6, 0)), Vector3(0.87, 0.07, 0.87), Color(0.8, 0.65, 0.3, 0.7), 0.04, 8)
	return o


## la ruota da recuperare, in fondo alla via
func _wheel() -> W3DBuilder:
	var o := W3DBuilder.new()
	var tyre := Color(0.05, 0.05, 0.065)
	var steel := Color(0.72, 0.76, 0.82)
	var lay := Basis(Vector3.FORWARD, PI * 0.5)
	o.cyl(Transform3D(lay, Vector3(-0.22, 0.0, 0.0)), 0.85, 0.85, 0.44, 16, tyre, 0.03)
	o.cyl(Transform3D(lay, Vector3(-0.27, 0.0, 0.0)), 0.5, 0.5, 0.54, 14, steel, 0.04)
	o.cyl(Transform3D(lay, Vector3(-0.31, 0.0, 0.0)), 0.18, 0.18, 0.62, 10, Color(0.95, 0.85, 0.4, 0.4), 0.03)
	for k in 6:
		o.box(Transform3D(Basis(Vector3.RIGHT, k * PI / 3.0), Vector3(0.29, 0.0, 0.0)), Vector3(0.05, 0.86, 0.11), Color(0.3, 0.32, 0.38), 0.03, 0)
	return o
