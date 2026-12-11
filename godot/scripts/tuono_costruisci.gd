extends SceneTree
## IL CARRETTO DEL CUORE (scenes/scorrimento/carretto.tscn): pianale, sponde, ruote e stanghe. Rilanciarlo lo rifa'
## (e cancella i ritocchi fatti in Godot):
##   Godot --headless --path godot --script res://scripts/tuono_costruisci.gd

const SCENA := "res://scenes/scorrimento/carretto.tscn"


func _initialize() -> void:
	var root := Node3D.new()
	root.name = "Carretto"
	var wood := Color(0.30, 0.19, 0.11)
	var dark := Color(0.14, 0.10, 0.08)
	var iron := Color(0.28, 0.27, 0.30)
	var bed := W3DBuilder.new()
	_box(bed, Vector3(0, 0.55, 0), Vector3(1.7, 0.14, 0.95), wood)
	for side: float in [-1.0, 1.0]:
		_box(bed, Vector3(0, 0.74, side * 0.46), Vector3(1.7, 0.22, 0.09), wood.darkened(0.25))
		_box(bed, Vector3(side * 0.82, 0.74, 0), Vector3(0.09, 0.22, 0.95), wood.darkened(0.2))
		_box(bed, Vector3(1.3, 0.55, side * 0.32), Vector3(1.0, 0.08, 0.08), dark)      # le stanghe
	_part(root, "Pianale", bed)
	for ix: float in [-0.55, 0.55]:
		for iz: float in [-0.57, 0.57]:
			var wheel := W3DBuilder.new()
			for k in 3:
				var turn := Basis(Vector3.BACK, k * PI / 3.0)
				wheel.box(Transform3D(turn, Vector3.ZERO), Vector3(0.66, 0.16, 0.1), dark, 0.06, 8)
				wheel.box(Transform3D(turn, Vector3.ZERO), Vector3(0.56, 0.06, 0.13), wood, 0.06, 8)
			_box(wheel, Vector3.ZERO, Vector3(0.16, 0.16, 0.18), iron)
			var node := _part(root, "Ruota_%d_%d" % [int(ix > 0.0), int(iz > 0.0)], wheel)
			node.position = Vector3(ix, 0.34, iz)
	var packed := PackedScene.new()
	packed.pack(root)
	print("carretto: ", ResourceSaver.save(packed, SCENA))
	root.free()
	quit()


func _box(o: W3DBuilder, at: Vector3, size: Vector3, col: Color) -> void:
	o.box(Transform3D(Basis.IDENTITY, at), size, col, 0.06, 8)


func _part(root: Node3D, nm: String, o: W3DBuilder) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = o.mesh()
	mi.set_meta("mat", "prop")
	root.add_child(mi)
	mi.owner = root
	return mi
