extends SceneTree
## Prova dei movimenti di Gigowatt: Godot --headless --path godot --script res://scripts/gigowatt_motion_test.gd
## Il pilota gioca il duello; per ogni osso di braccia e gambe si misura quanto gira attorno al proprio asse e quanto
## il giunto gira attorno all'arto da un fotogramma all'altro. Un'"elica" si vede come rotazioni grandi.
## Misura anche i salti cartesiani di gomito e mano durante i cambi di posa e le collisioni reali delle mesh.

const Figure := preload("res://scripts/climb_gigowatt.gd")
const UNIT := ClimbSet.V
const FLOOR := AABB(Vector3(-39.0, -0.001, -46.0), Vector3(78.0, 0.002, 74.0))
const PILLARS := [
	AABB(Vector3(Figure.PILLAR_IN * UNIT, 0.0, Figure.PILLAR_Z.x * UNIT), Vector3((Figure.PILLAR_OUT - Figure.PILLAR_IN) * UNIT, Figure.PILLAR_TOP * UNIT, (Figure.PILLAR_Z.y - Figure.PILLAR_Z.x) * UNIT)),
	AABB(Vector3(-Figure.PILLAR_OUT * UNIT, 0.0, Figure.PILLAR_Z.x * UNIT), Vector3((Figure.PILLAR_OUT - Figure.PILLAR_IN) * UNIT, Figure.PILLAR_TOP * UNIT, (Figure.PILLAR_Z.y - Figure.PILLAR_Z.x) * UNIT)),
]

var surface_hits := {}
var floor_min := INF
var surface_samples := 0
var surface_reports := 0
var worst_hand_step := 0.0
var worst_elbow_step := 0.0
var hand_jumps := {}
var jump_reports := 0


func _init() -> void:
	call_deferred("_run")


func _twist(prev: Basis, now: Basis) -> float:
	# rotazione attorno all'asse dell'osso (x): angolo fra le z, proiettate sul piano perpendicolare all'osso
	var x := now.x.normalized()
	var a := (prev.z - x * prev.z.dot(x)).normalized()
	var b := (now.z - x * now.z.dot(x)).normalized()
	return rad_to_deg(acos(clampf(a.dot(b), -1.0, 1.0)))


func _run() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var fig = Figure.new()
	fig.build(holder, ClimbSet.V)
	var r := ClimbRules.new()
	r.rng.seed = 7
	r.restart(r.top)
	var b: ClimbBoss = r.boss
	b.start()
	var parts: Array = []
	for i in 2:
		parts.append(["braccio%d" % i, fig.arms[i]["upper"]])
		parts.append(["avambraccio%d" % i, fig.arms[i]["fore"]])
		parts.append(["coscia%d" % i, fig.legs[i]["thigh"]])
		parts.append(["stinco%d" % i, fig.legs[i]["shin"]])
	var prev := {}
	var worst := {}
	var by_state := {}
	var inside := {}
	var prev_arm_local := {}
	var dt := 1.0 / 60.0
	for f in 60 * 45:
		r.step(dt, b.think())
		r.events.clear()
		fig.pose(b, r.t, dt)
		if f % 6 == 0:
			surface_samples += 1
			_audit_surfaces(fig, b.state, b.state_t)
		for row: Array in parts:
			var n: Node3D = row[1]
			var key: String = row[0]
			if prev.has(key) and f > 60:
				var tw := _twist(prev[key], n.transform.basis)
				if tw > float(worst.get(key, 0.0)):
					worst[key] = tw
				if tw > 6.0:
					by_state[b.state] = int(by_state.get(b.state, 0)) + 1
				if tw > 30.0 and key.begins_with("braccio"):
					print("GIGOWATT salto %s %.0f gradi stato=%s t=%.2f x=%s z_prima=%s z_ora=%s" % [key, tw, b.state, b.state_t, n.transform.basis.x.snapped(Vector3.ONE * 0.01), (prev[key] as Basis).z.snapped(Vector3.ONE * 0.01), n.transform.basis.z.snapped(Vector3.ONE * 0.01)])
			prev[key] = n.transform.basis
		for i in 2:
			var pts: Array = fig.arm_pts[i]
			if pts.size() == 3 and (fig.in_pillar(pts[0], pts[1]) or fig.in_pillar(pts[1], pts[2])):
				inside[b.state] = int(inside.get(b.state, 0)) + 1
			if pts.size() == 3:
				var inverse: Transform3D = fig.collision_xf.affine_inverse()
				var local_pts: Array = [inverse * pts[0], inverse * pts[1], inverse * pts[2]]
				if prev_arm_local.has(i) and f > 60:
					var previous: Array = prev_arm_local[i]
					var elbow_step: float = (local_pts[1] as Vector3).distance_to(previous[1])
					var hand_step: float = (local_pts[2] as Vector3).distance_to(previous[2])
					worst_elbow_step = maxf(worst_elbow_step, elbow_step)
					worst_hand_step = maxf(worst_hand_step, hand_step)
					if hand_step > 20.0:
						hand_jumps[b.state] = int(hand_jumps.get(b.state, 0)) + 1
						if jump_reports < 24:
							jump_reports += 1
							print("GIGOWATT SALTO braccio=%d stato=%s t=%.3f passo=%.2f prima=%s dopo=%s" % [i, b.state, b.state_t, hand_step, previous[2], local_pts[2]])
				prev_arm_local[i] = local_pts
	var bad := 0
	for key in worst:
		print("GIGOWATT massima rotazione su se stesso in un fotogramma: %s %.1f gradi" % [key, worst[key]])
		if float(worst[key]) > 12.0:
			bad += 1
	print("GIGOWATT fotogrammi con piu' di 6 gradi, per stato: ", by_state)
	print("GIGOWATT braccia dentro un pilastro, fotogrammi per stato: ", inside)
	if not inside.is_empty():
		bad += 1
	print("GIGOWATT passo massimo gomito/mano=%.2f/%.2f salti_mano=%s" % [worst_elbow_step, worst_hand_step, hand_jumps])
	if worst_hand_step > 20.0 or worst_elbow_step > 20.0:
		bad += 1
	print("GIGOWATT superfici campioni=%d collisioni=%s piede_min_y=%.4f" % [surface_samples, surface_hits, floor_min])
	if not surface_hits.is_empty():
		bad += 1
	print("GIGOWATT ESITO=", "OK" if bad == 0 else "PROBLEMI (%d)" % bad)
	r.boss.r = null
	r.puzzles.rules = null
	quit(bad)


func _audit_surfaces(fig, state: String, state_t: float) -> void:
	for i in 2:
		for key: String in ["upper", "fore", "hand"]:
			_audit_mesh(fig.arms[i][key] as Node3D, "braccio.%d.%s" % [i, key], state, fig, state_t)
		for key: String in ["thigh", "shin", "foot"]:
			_audit_mesh(fig.legs[i][key] as Node3D, "gamba.%d.%s" % [i, key], state, fig, state_t)


func _audit_mesh(node: Node3D, label: String, state: String, fig, state_t: float) -> void:
	var foot_part := label.ends_with(".foot")
	for child in node.get_children():
		if not child is MeshInstance3D:
			continue
		var mi := child as MeshInstance3D
		var world_box: AABB = mi.global_transform * mi.get_aabb()
		var candidates: Array = []
		for pillar: AABB in PILLARS:
			if world_box.intersects(pillar):
				candidates.append(pillar)
		var near_floor: bool = world_box.position.y < -0.015 and world_box.end.x > FLOOR.position.x and world_box.position.x < FLOOR.end.x and world_box.end.z > FLOOR.position.z and world_box.position.z < FLOOR.end.z
		if candidates.is_empty() and not foot_part and not near_floor:
			continue
		var arrays: Array = mi.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var floor_hit := false
		var pillar_hit := false
		for vertex in vertices:
			var world := mi.global_transform * vertex
			var on_floor: bool = world.x >= FLOOR.position.x and world.x <= FLOOR.end.x and world.z >= FLOOR.position.z and world.z <= FLOOR.end.z
			if foot_part and on_floor:
				floor_min = minf(floor_min, world.y)
			if on_floor and world.y < -0.015:
				floor_hit = true
			for pillar: AABB in candidates:
				if pillar.has_point(world):
					pillar_hit = true
		for index in range(0, vertices.size() - 2, 3):
			for edge in 3:
				var a := mi.global_transform * vertices[index + edge]
				var b := mi.global_transform * vertices[index + (edge + 1) % 3]
				for pillar: AABB in candidates:
					if _segment_aabb(a, b, pillar):
						pillar_hit = true
		if floor_hit:
			_report_surface("pavimento", label, state, fig, state_t)
		if pillar_hit:
			_report_surface("pilastro", label, state, fig, state_t)


func _report_surface(kind: String, label: String, state: String, fig, state_t: float) -> void:
	var key := "%s %s %s" % [state, label, kind]
	surface_hits[key] = int(surface_hits.get(key, 0)) + 1
	if surface_reports < 20:
		surface_reports += 1
		print("GIGOWATT SUPERFICIE ", key)
		if label.begins_with("braccio"):
			var i := int(label.get_slice(".", 1))
			print("GIGOWATT DETTAGLIO t=%.3f punti=%s" % [state_t, fig.arm_pts[i]])


func _segment_aabb(a: Vector3, b: Vector3, box: AABB) -> bool:
	var d := b - a
	var low := 0.0
	var high := 1.0
	for axis in 3:
		var origin := a[axis]
		var delta := d[axis]
		var min_v := box.position[axis]
		var max_v := box.end[axis]
		if absf(delta) < 0.000001:
			if origin < min_v or origin > max_v:
				return false
		else:
			var t0 := (min_v - origin) / delta
			var t1 := (max_v - origin) / delta
			if t0 > t1:
				var swap := t0
				t0 = t1
				t1 = swap
			low = maxf(low, t0)
			high = minf(high, t1)
			if low > high:
				return false
	return high > 0.0 and low < 1.0
