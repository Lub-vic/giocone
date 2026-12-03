extends SceneTree
## Prova dei movimenti di Gigowatt: Godot --headless --path godot --script res://scripts/gigowatt_motion_test.gd
## Il pilota gioca il duello; per ogni osso di braccia e gambe si misura quanto gira attorno al proprio asse e quanto
## il giunto gira attorno all'arto da un fotogramma all'altro. Un'"elica" si vede come rotazioni grandi.

const Figure := preload("res://scripts/climb_gigowatt.gd")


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
	var dt := 1.0 / 60.0
	for f in 60 * 45:
		r.step(dt, b.think())
		r.events.clear()
		fig.pose(b, r.t, dt)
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
	var bad := 0
	for key in worst:
		print("GIGOWATT massima rotazione su se stesso in un fotogramma: %s %.1f gradi" % [key, worst[key]])
		if float(worst[key]) > 12.0:
			bad += 1
	print("GIGOWATT fotogrammi con piu' di 6 gradi, per stato: ", by_state)
	print("GIGOWATT braccia dentro un pilastro, fotogrammi per stato: ", inside)
	if not inside.is_empty():
		bad += 1
	print("GIGOWATT ESITO=", "OK" if bad == 0 else "PROBLEMI (%d)" % bad)
	r.boss.r = null
	r.puzzles.rules = null
	quit(bad)
