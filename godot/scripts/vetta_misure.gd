extends SceneTree
## Misure della scena della vetta (in unita' del duello): ingombri dei pezzi e appoggio delle colonne della cella.
## Uso: Godot --headless --path godot --script res://scripts/vetta_misure.gd

func _init() -> void:
	var scene: Node3D = (load("res://scenes/vetta/scenario.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	var V := ClimbSet.V
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var xf := scene.global_transform.affine_inverse() * mi.global_transform
		var box := xf * mi.get_aabb()
		print("%s/%s da %s a %s" % [mi.get_parent().name, mi.name, (box.position / V).snapped(Vector3.ONE), (box.end / V).snapped(Vector3.ONE)])
	# la cella: i vertici piu' bassi, per vedere dove poggiano le colonne
	var cell := scene.get_node("CellaCampanaria/Pietra") as MeshInstance3D
	var xf2 := scene.global_transform.affine_inverse() * cell.global_transform
	var low := {}
	for vtx: Vector3 in cell.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var w := xf2 * vtx / V
		if w.y < 40.0:
			var key := "x>0" if w.x > 0 else "x<0"
			var r: AABB = low.get(key, AABB(w, Vector3.ZERO))
			low[key] = r.expand(w)
	for k in low:
		print("colonne ", k, " sotto quota 40: da ", (low[k] as AABB).position.snapped(Vector3.ONE), " a ", (low[k] as AABB).end.snapped(Vector3.ONE))
	# il pavimento e il fusto: fin dove arrivano in x attorno a z = -80 (dietro, dove stanno le colonne)
	for path: String in ["Pavimento/Pietra", "Fusto/Pietra", "Parapetto/Pietra"]:
		var m := scene.get_node(path) as MeshInstance3D
		var xf3 := scene.global_transform.affine_inverse() * m.global_transform
		var top := -INF
		var reach := 0.0
		for vtx: Vector3 in m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var w := xf3 * vtx / V
			if w.z < -60.0 and w.z > -100.0 and w.y > -20.0 and w.y < 10.0:
				reach = maxf(reach, absf(w.x))
				top = maxf(top, w.y)
		print(path, ": vicino a z=-80, fino a |x|=", snappedf(reach, 1.0), " quota max ", snappedf(top, 0.1))
	quit(0)
