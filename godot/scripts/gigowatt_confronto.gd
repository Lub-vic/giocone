extends SceneTree
## Confronto: lo stesso duello con le braccia calcolate dal codice e con le mosse registrate nella scena di Godot.
## Misura quanto si scostano gomiti e mani (in unita' del duello), per stato.
## Uso: Godot --headless --path godot --script res://scripts/gigowatt_confronto.gd

const Figure := preload("res://scripts/climb_gigowatt.gd")
const DT := 1.0 / 60.0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var code = Figure.new()
	code.use_scene = false
	code.build(holder, ClimbSet.V)
	var scene = Figure.new()
	scene.build(holder, ClimbSet.V)
	var rules: Array = []
	for k in 2:
		var r := ClimbRules.new()
		r.rng.seed = 99
		r.restart(r.top)
		r.boss.start()
		rules.append(r)
	var forced := [false, false]
	var worst := {}
	var body_worst := {}
	var aim_sum := {}
	var aim_n := 0
	var foot_worst := {}
	var foot_low := INF
	var foot_low_code := INF
	var total := 0.0
	var count := 0
	for f in int(150.0 / DT):
		for k in 2:
			var r: ClimbRules = rules[k]
			r.h["inv"] = 0.9
			r.step(DT, r.boss.think())
			r.events.clear()
		var b: ClimbBoss = (rules[0] as ClimbRules).boss
		for k in 2:
			var bk: ClimbBoss = (rules[k] as ClimbRules).boss
			if bk.state == "idle" and not forced[k]:
				bk.cool = 10.0
				forced[k] = true
		code.pose(b, (rules[0] as ClimbRules).t, DT)
		scene.pose((rules[1] as ClimbRules).boss, (rules[1] as ClimbRules).t, DT)
		if b.state != (rules[1] as ClimbRules).boss.state:
			print("CONFRONTO: i due duelli si sono separati al fotogramma ", f)
			break
		# il corpo dell'animazione rispetto a quello delle regole (dove stanno isolatori e cuore da colpire)
		var bs: ClimbBoss = (rules[1] as ClimbRules).boss
		if bs.state != "dead":
			var body_d: float = (scene.collision_xf * ClimbBoss.HEART).distance_to(bs.body_point(ClimbBoss.HEART))
			body_worst[bs.state] = maxf(float(body_worst.get(bs.state, 0.0)), body_d)
		# il braccio che indica: quanto la retta gomito->mano passa lontano dal bersaglio del fulmine
		if bs.state in ["slam", "stuck"] or (bs.state == "slam_tel" and bs.state_t > 0.6):
			var arm := 0 if bs.target.x < 0.0 else 1
			var spot := Vector3(bs.target.x, 0.0, bs.target.y)
			for row: Array in [[code, "codice"], [scene, "scena"]]:
				var pts: Array = row[0].arm_pts[arm]
				if pts.size() == 3:
					var dir: Vector3 = ((pts[2] as Vector3) - (pts[1] as Vector3)).normalized()
					var rel: Vector3 = spot - (pts[2] as Vector3)
					var miss := (rel - dir * rel.dot(dir)).length()
					aim_sum[row[1]] = float(aim_sum.get(row[1], 0.0)) + miss
					if row[1] == "scena" and aim_n % 20 == 0:
						print("CONFRONTO dito %s t=%.2f verso=%.2f mano-bersaglio=%.0f mano=%s bersaglio=%s" % [bs.state, bs.state_t, dir.dot(rel.normalized()), rel.length(), (pts[2] as Vector3).snapped(Vector3.ONE), spot])
			aim_n += 1
		for i in 2:      # i piedi: quanto scivolano rispetto al movimento originale e quanto scendono
			var fc: Vector3 = code.rig_root.to_local((code.legs[i]["foot"] as Node3D).global_position) / ClimbSet.V
			var fs: Vector3 = scene.rig_root.to_local((scene.legs[i]["foot"] as Node3D).global_position) / ClimbSet.V
			if bs.state != "dead":
				foot_worst[bs.state] = maxf(float(foot_worst.get(bs.state, 0.0)), fc.distance_to(fs))
				foot_low = minf(foot_low, fs.y)
				foot_low_code = minf(foot_low_code, fc.y)
		for i in 2:
			var a: Array = code.arm_pts[i]
			var c: Array = scene.arm_pts[i]
			if a.size() < 3 or c.size() < 3:
				continue
			var d := maxf((a[1] as Vector3).distance_to(c[1]), (a[2] as Vector3).distance_to(c[2]))
			total += d
			count += 1
			if false:
				print("CONFRONTO f=%d %s t=%.2f d=%.1f clip=%s pos=%.2f" % [f, b.state, b.state_t, d, scene.mosse.current_animation, scene.mosse.current_animation_position])
			if d > float(worst.get(b.state, 0.0)):
				worst[b.state] = d
		if b.state == "dead" and b.dead_t > 3.0:
			break
	print("CONFRONTO scarto medio gomito/mano: %.1f unita' (braccio lungo 214)" % (total / maxf(1, count)))
	for s in worst:
		print("CONFRONTO peggiore in %s: %.1f" % [s, worst[s]])
	print("CONFRONTO corpo animato contro regole (cuore), scarto massimo per stato: ", body_worst)
	print("CONFRONTO piedi, scarto massimo per stato: ", foot_worst)
	print("CONFRONTO quota minima della caviglia: scena %.1f, originale %.1f" % [foot_low, foot_low_code])
	for key in aim_sum:
		print("CONFRONTO dito lontano dal bersaglio (%s): %.1f unita' in media" % [key, float(aim_sum[key]) / maxf(1, aim_n)])
	for r: ClimbRules in rules:
		r.boss.r = null
		r.puzzles.rules = null
	quit(0)
