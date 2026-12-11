class_name DuelloVista
extends RefCounted
## QUELLO CHE SI VEDE nel duello nella palude (le regole sono in duello.gd): l'acqua nera, la pioggia che e' la vita di
## Pioggia, i discepoli con le torce, scintille, schizzi, scie, scariche, sagome fantasma, il buio e i lampi.
## Unita' del duello: x = celle lungo la via, h = altezza dal suolo, z = celle verso la camera.

const SPOTS := 24
const REACH := 11.5                 # quanto si stende l'acqua attorno al centro: solo il tratto in piano
const STEP := 0.5
const RAIN := 120                   # gocce al massimo della bufera: rade, le figure si devono leggere

var duel: Duello
var play: SidePlay
var ground: PackedVector3Array = PackedVector3Array()   # il suolo lungo il ring, campionato
var front := Vector3.ZERO           # verso la camera
var water: MeshInstance3D
var water_mat: ShaderMaterial
var veil: MeshInstance3D
var veil_mat: ShaderMaterial
var soft: MeshInstance3D            # aloni tondi (additivi)
var hard: MeshInstance3D            # scie, scintille, scariche, cerchi (additivi)
var wet: MeshInstance3D             # la pioggia
var crowd: Array = []
var drops: Array = []
var bits: Array = []                # {p: Vector3(x,h,z), v: Vector3, life, max, col, size, g, line}
var glows: Array = []               # {p, size, grow, col, life, max, open}
var circles: Array = []             # cerchi sull'acqua o nell'aria: {p, r, speed, life, max, col, flat}
var arcs: Array = []                # {a, b, w, life, max, col}
var shocks: Array = []              # onde d'urto sullo schermo: {p, r, speed, life, max, col}
var ghosts: Array = []              # {node, mat, life, max}
var trails := {}                    # per lottatore: [{p: Vector3 mondo, life}]
var flash := 0.0                    # il lampo del temporale
var white := 0.0
var shadow := 0.0                   # secondi di sagome nere su bianco
var ice := 0.0
var charged := 0.0
var near := 0.0                     # quanto si e' dentro la bufera: 0 lontani, 1 sul ring
var dark := 0.0                     # il buio, la notte e la luna cambiano con calma
var night := Color(0.0, 0.01, 0.02)
var moon := 0.0
var shown := true
var bolt_t := 3.0
var clock := 0.0
var _soft: Array = []
var _hard: Array = []
var _wet: Array = []


func setup(d: Duello) -> void:
	duel = d
	play = d.play
	var side := duel.toward()
	front = Vector3(side.x, 0.0, side.y)
	var n := int(REACH * 2.0 / STEP) + 1
	for i in n:
		ground.append(play.node_pos(duel.center - REACH + i * STEP, 0.0))
	_build_water()
	soft = _layer(_additive(true), 110)
	hard = _layer(_additive(false), 111)
	var rain_mat := _additive(false)
	rain_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	rain_mat.albedo_color.a = 0.4
	wet = _layer(rain_mat, 40)
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	veil_mat = ShaderMaterial.new()
	veil_mat.shader = load("res://shaders/duello_velo.gdshader")
	veil_mat.render_priority = 100
	veil = MeshInstance3D.new()
	veil.mesh = quad
	veil.material_override = veil_mat
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	veil.extra_cull_margin = 16384.0
	_add(veil)
	_build_crowd()
	for i in 80:       # la bufera e' gia' in corso quando comincia
		_drop(play.rng.randf_range(0.0, 11.0))


func _add(n: Node3D) -> void:
	play.sk.vp.add_child(n)
	play.nodes.append(n)


func show_all(on: bool) -> void:
	if on == shown:
		return
	shown = on
	for n: Node3D in [water, veil, soft, hard, wet]:
		n.visible = on
	for c: Dictionary in crowd:
		(c["node"] as Node3D).visible = on
	if not on and play.sk.weather3d != null:
		play.sk.weather3d.hush = 0.0


func close() -> void:
	if play.sk.weather3d != null:
		play.sk.weather3d.hush = 0.0
	for n: Node3D in [water, veil, soft, hard, wet]:
		play._free(n)
	for c: Dictionary in crowd:
		play._free(c["node"])
	for s: Dictionary in ghosts:
		play._free(s["node"])
	ghosts.clear()


## dal duello al mondo
func at(x: float, h: float, z := 0.0) -> Vector3:
	var f := clampf((x - duel.center + REACH) / STEP, 0.0, ground.size() - 1.001)
	var i := int(f)
	return ground[i].lerp(ground[i + 1], f - i) + Vector3(0.0, h, 0.0) + front * z


func world(p: Vector3) -> Vector3:
	return at(p.x, p.y, p.z)


func _additive(textured: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	if textured:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.55))
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		m.albedo_texture = tex
	return m


func _layer(mat: StandardMaterial3D, priority: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = ImmediateMesh.new()
	mat.render_priority = priority
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 16384.0
	_add(mi)
	return mi


func _build_water() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across := [-6.0, -3.5, -1.5, 0.0, 1.5, 3.5, 6.0]
	var n := ground.size()
	var vert := func(i: int, j: int) -> void:
		var x := duel.center - REACH + i * STEP
		var z: float = across[j]
		st.set_uv(Vector2(i * STEP, z))
		st.set_uv2(Vector2(minf(float(i), float(n - 1 - i)) / 9.0, (6.0 - absf(z)) / 6.0))
		st.add_vertex(play.node_pos(x, 0.07, -z))
	for i in n - 1:
		for j in across.size() - 1:
			for k: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				vert.call(i + int(k[0]), j + int(k[1]))
	water_mat = ShaderMaterial.new()
	water_mat.shader = load("res://shaders/duello_acqua.gdshader")
	water_mat.render_priority = 10
	water = MeshInstance3D.new()
	water.mesh = st.commit()
	water.material_override = water_mat
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.extra_cull_margin = 16384.0
	_add(water)


## i discepoli stanno attorno, muti, con le torce
func _build_crowd() -> void:
	var spots := [[-8.6, -2.0], [-7.4, -3.6], [-9.9, -3.2], [7.5, -3.4], [8.7, -1.9], [10.0, -3.0]]
	for i in spots.size():
		var x: float = duel.center + spots[i][0]
		var z: float = spots[i][1]
		var holder := Node3D.new()
		var fig: Node3D = play.sk.disegno_figura("adepto")
		holder.add_child(fig)
		var look := (play.road.heading(x * Game.TS) * (1.0 if x < duel.center else -1.0) + duel.toward() * 0.7).normalized()
		holder.basis = Basis(Vector3.UP, atan2(-look.x, -look.y)) * Basis.from_scale(Vector3.ONE * W3DSkin.DISEGNO_SCALA)
		holder.position = at(x, 0.0, z)
		_add(holder)
		var stick := BoxMesh.new()
		stick.size = Vector3(0.09, 1.1, 0.09)
		var mi := MeshInstance3D.new()
		mi.mesh = stick
		var wood := StandardMaterial3D.new()
		wood.albedo_color = Color(0.09, 0.06, 0.04)
		mi.material_override = wood
		mi.position = Vector3(0.0, 1.25, 0.0)
		var side := 0.55 if x < duel.center else -0.55
		var torch := Node3D.new()
		torch.add_child(mi)
		holder.add_child(torch)
		torch.global_position = at(x + side, 0.0, z + 0.2)
		crowd.append({"node": holder, "x": x, "z": z, "side": side, "kneel": i % 2 == 0, "torch": torch, "down": 0.0})


# ------------------------------------------------------------------ gli effetti
func spark(x: float, h: float, n: int, force: float, col: Color, z := 0.4) -> void:
	for i in n:
		var a := play.rng.randf() * TAU
		var s := play.rng.randf_range(0.35, 1.0) * force
		var life := play.rng.randf_range(0.15, 0.42)
		bits.append({"p": Vector3(x, h, z), "v": Vector3(cos(a) * s, sin(a) * s, play.rng.randf_range(-1.0, 1.0)), "life": life, "max": life,
				"col": col, "size": play.rng.randf_range(0.035, 0.08), "g": 4.0, "line": true})


func splash(x: float, n: int, force: float, h := 0.1, col := Color(0.55, 0.72, 0.85)) -> void:
	if ice > 0.5:
		col = Color(0.8, 0.95, 1.0)
	for i in n:
		var life := play.rng.randf_range(0.3, 0.75)
		bits.append({"p": Vector3(x + play.rng.randf_range(-0.2, 0.2), h, play.rng.randf_range(-0.35, 0.45)),
				"v": Vector3(play.rng.randf_range(-0.7, 0.7) * force, play.rng.randf_range(0.3, 1.3) * force, play.rng.randf_range(-1.2, 1.2)),
				"life": life, "max": life, "col": col, "size": play.rng.randf_range(0.03, 0.07), "g": 20.0, "line": true})


func puff(x: float, h: float, n: int, spread: float, rise: float, col: Color, size: float, life: float, z := 0.2) -> void:
	for i in n:
		var l := life * play.rng.randf_range(0.6, 1.2)
		bits.append({"p": Vector3(x + play.rng.randf_range(-0.4, 0.4), h + play.rng.randf_range(-0.1, 0.3), z + play.rng.randf_range(-0.5, 0.5)),
				"v": Vector3(play.rng.randf_range(-spread, spread), play.rng.randf_range(0.1, rise), 0.0), "life": l, "max": l,
				"col": col, "size": size * play.rng.randf_range(0.6, 1.3), "g": 0.0, "line": false})


func glow(x: float, h: float, size: float, col: Color, life: float, grow := 0.0, open := 0.9) -> void:
	glows.append({"p": Vector3(x, h, 0.3), "size": size, "grow": grow, "col": col, "life": life, "max": life, "open": open})


func ripple(x: float, speed: float, life: float, col := Color(0.6, 0.8, 0.95), h := 0.12, flat := true) -> void:
	circles.append({"p": Vector3(x, h, 0.0), "r": 0.15, "speed": speed, "life": life, "max": life, "col": col, "flat": flat})


func shock(x: float, h: float, col: Color, speed: float, life: float) -> void:
	shocks.append({"p": Vector3(x, h, 0.0), "r": 0.2, "col": col, "speed": speed, "life": life, "max": life})


func arc(a: Vector3, b: Vector3, width: float, life: float, col := Color(0.7, 0.85, 1.0)) -> void:
	arcs.append({"a": a, "b": b, "w": width, "life": life, "max": life, "col": col})


## il fulmine del cielo, dietro ai lottatori
func lightning(x: float, to_h: float, z := -5.0) -> void:
	arc(Vector3(x + play.rng.randf_range(-2.0, 2.0), 15.0, z), Vector3(x, to_h, z), 0.14, 0.28)
	arc(Vector3(x, to_h + 4.0, z), Vector3(x + play.rng.randf_range(-3.0, 3.0), to_h + 1.0, z), 0.05, 0.2)
	flash = 1.0
	play.main.snd("roar")


## la sagoma che resta indietro nei colpi veloci
func ghost(holder: Node3D, col: Color, life := 0.2) -> void:
	var copy := holder.duplicate(0) as Node3D
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = col
	mat.disable_fog = true
	mat.render_priority = 105
	for mi in copy.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = mat
		(mi as MeshInstance3D).material_overlay = null
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ap in copy.find_children("*", "AnimationPlayer", true, false):
		ap.free()
	_add(copy)
	copy.transform = holder.transform
	ghosts.append({"node": copy, "mat": mat, "life": life, "max": life, "a": col.a})


func trail(who: String, p: Vector3) -> void:
	if not trails.has(who):
		trails[who] = []
	trails[who].append({"p": p, "life": 0.16})


# ------------------------------------------------------------------ la pioggia
func _drop(h: float) -> void:
	drops.append({"p": Vector3(duel.center + play.rng.randf_range(-15.0, 15.0), h, play.rng.randf_range(-4.5, 3.5)),
			"v": play.rng.randf_range(14.0, 20.0), "len": play.rng.randf_range(0.3, 0.7)})


func _rain(dt: float) -> void:
	var frozen_air := duel.round_n >= 3 and duel.state != "finale" and duel.state != "done"
	var rising := duel.state == "finale"
	var storm := duel.storm()
	if rising:
		for i in 2:
			drops.append({"p": Vector3(duel.center + play.rng.randf_range(-13.0, 13.0), 0.1, play.rng.randf_range(-4.0, 3.0)),
					"v": -play.rng.randf_range(6.0, 12.0), "len": play.rng.randf_range(0.3, 0.6)})
	elif not frozen_air and duel.state != "done":
		var want := int(RAIN * storm)
		for i in 3:
			if drops.size() < want:
				_drop(play.rng.randf_range(9.0, 12.0))
	var slant := 0.18
	for i in range(drops.size() - 1, -1, -1):
		var d: Dictionary = drops[i]
		var p: Vector3 = d["p"]
		if frozen_air:
			# la pioggia sta ferma in aria: chi ci passa dentro la spazza via
			for f: Duello.Fighter in [duel.hero, duel.rival]:
				if absf(p.x - f.x) < 0.6 and p.y > f.h and p.y < f.h + 2.2 and absf(p.z) < 1.0:
					spark(p.x, p.y, 1, 3.0, Color(0.75, 0.85, 1.0), p.z)
					drops.remove_at(i)
					break
			continue
		if rising:
			d["v"] = lerpf(float(d["v"]), -9.0, minf(1.0, dt * 1.6))
		p.y -= float(d["v"]) * dt
		p.x += float(d["v"]) * slant * dt
		d["p"] = p
		if p.y < 0.08 and float(d["v"]) > 0.0:
			if play.rng.randf() < 0.1:
				circles.append({"p": Vector3(p.x, 0.12, p.z), "r": 0.04, "speed": 0.8, "life": 0.28, "max": 0.28, "col": Color(0.35, 0.5, 0.6), "flat": true})
			drops.remove_at(i)
		elif p.y > 14.0:
			drops.remove_at(i)
	# la bufera: Pioggia ferita la richiama meno
	if frozen_air:
		while drops.size() < 90:
			_drop(play.rng.randf_range(0.3, 9.0))


# ------------------------------------------------------------------ il passo
func step(dt: float) -> void:
	clock += dt
	flash = maxf(0.0, flash - dt * 3.2)
	white = maxf(0.0, white - dt * 2.4)
	shadow -= dt
	ice = maxf(0.0, ice - dt / 5.0)
	charged = maxf(0.0, charged - dt)
	bolt_t -= dt
	if bolt_t <= 0.0 and near > 0.3 and duel.state != "finale" and duel.state != "done" and duel.round_n < 3:
		bolt_t = play.rng.randf_range(1.8, 3.2) if duel.round_n == 2 else play.rng.randf_range(5.0, 10.0)
		lightning(duel.center + play.rng.randf_range(-9.0, 9.0), play.rng.randf_range(2.0, 5.0))
	_rain(dt)
	if charged > 0.0:
		for i in 3:
			var x := duel.center + play.rng.randf_range(-6.5, 6.5)
			var z := play.rng.randf_range(-1.5, 2.0)
			arc(Vector3(x, 0.14, z), Vector3(x + play.rng.randf_range(-1.4, 1.4), 0.16, z + play.rng.randf_range(-0.7, 0.7)), 0.035, 0.07)
	for list: Array in [bits, glows, circles, arcs, shocks]:
		for i in range(list.size() - 1, -1, -1):
			list[i]["life"] = float(list[i]["life"]) - dt
			if float(list[i]["life"]) <= 0.0:
				list.remove_at(i)
	for b: Dictionary in bits:
		var v: Vector3 = b["v"]
		v.y -= float(b["g"]) * dt
		b["v"] = v
		b["p"] = (b["p"] as Vector3) + v * dt
	for g: Dictionary in glows:
		g["size"] = float(g["size"]) + float(g["grow"]) * dt
	for c: Dictionary in circles:
		c["r"] = float(c["r"]) + float(c["speed"]) * dt
	for k: Dictionary in shocks:
		k["r"] = float(k["r"]) + float(k["speed"]) * dt
	for i in range(ghosts.size() - 1, -1, -1):
		var s: Dictionary = ghosts[i]
		s["life"] = float(s["life"]) - dt
		if float(s["life"]) <= 0.0:
			play._free(s["node"])
			ghosts.remove_at(i)
			continue
		var mat: StandardMaterial3D = s["mat"]
		mat.albedo_color.a = float(s["a"]) * float(s["life"]) / float(s["max"])
	for who: String in trails:
		var list: Array = trails[who]
		for i in range(list.size() - 1, -1, -1):
			list[i]["life"] = float(list[i]["life"]) - dt
			if float(list[i]["life"]) <= 0.0:
				list.remove_at(i)
	_step_crowd(dt)
	_weather(dt)


## il buio e la luna secondo il round, tanto piu' quanto si e' vicini; la pioggia del meteo lascia il posto alla sua
func _weather(dt: float) -> void:
	var black := duel.round_n == 2
	var moonlit := duel.round_n >= 3 or duel.state == "finale"
	var want := 0.28
	var tone := Color(0.0, 0.01, 0.02)
	var disc := 0.0
	if black:
		want = 0.9
	if moonlit:
		want = 0.42
		tone = Color(0.02, 0.05, 0.16)
		disc = 1.0 if duel.state != "finale" or duel.round_n >= 3 else clampf((duel.t - 0.8) / 2.0, 0.0, 1.0)
	if duel.state == "done":
		disc = 0.0
	var k := minf(1.0, dt * 2.5)
	dark = lerpf(dark, want * near, k)
	night = night.lerp(tone, k)
	moon = lerpf(moon, disc, k)
	if play.sk.weather3d != null:
		play.sk.weather3d.hush = near


func _torches_lit() -> bool:
	return duel.state != "done" and (duel.state != "finale" or duel.t < 1.4)


func _step_crowd(dt: float) -> void:
	var losing := duel.rival.hp < duel.rival.max_hp * 0.3
	for c: Dictionary in crowd:
		var vinto: bool = duel.state in ["acclama", "done"]      # tutti in ginocchio
		c["down"] = lerpf(float(c["down"]), 0.55 if vinto else (0.35 if losing and c["kneel"] else 0.0), minf(1.0, dt * 3.0))
		var away := signf(float(c["x"]) - duel.center) * minf(0.5, play.shake * 0.6)
		(c["node"] as Node3D).position = at(float(c["x"]) + away, -float(c["down"]), c["z"])
		(c["torch"] as Node3D).global_position = at(float(c["x"]) + float(c["side"]) + away, -float(c["down"]), float(c["z"]) + 0.2)


# ------------------------------------------------------------------ il disegno
func _quad(out: Array, c: Vector3, r: Vector3, u: Vector3, col: Color) -> void:
	for k: Array in [[-1, -1, 0, 1], [1, -1, 1, 1], [1, 1, 1, 0], [-1, -1, 0, 1], [1, 1, 1, 0], [-1, 1, 0, 0]]:
		out.append([c + r * float(k[0]) + u * float(k[1]), col, Vector2(k[2], k[3])])


## un nastro dritto fra due punti, di taglio verso la camera
func _line(out: Array, a: Vector3, b: Vector3, w: float, col: Color, col_b: Color) -> void:
	var side := (b - a).cross(front)
	if side.length_squared() < 1e-6:
		return
	side = side.normalized() * w
	for v: Array in [[a - side, col], [a + side, col], [b + side, col_b], [a - side, col], [b + side, col_b], [b - side, col_b]]:
		out.append([v[0], v[1], Vector2.ZERO])


func _zig(a: Vector3, b: Vector3, w: float, col: Color, jitter: float, parts: int) -> void:
	var side := (b - a).cross(front).normalized()
	var last := a
	for i in range(1, parts + 1):
		var p := a.lerp(b, float(i) / parts)
		if i < parts:
			p += side * randf_range(-jitter, jitter)
		_line(_hard, last, p, w, col, col)
		last = p


func _emit(mi: MeshInstance3D, list: Array) -> void:
	var mesh := mi.mesh as ImmediateMesh
	mesh.clear_surfaces()
	if list.is_empty():
		return
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Array in list:
		mesh.surface_set_color(v[1])
		mesh.surface_set_uv(v[2])
		mesh.surface_add_vertex(v[0])
	mesh.surface_end()


func draw() -> void:
	_soft.clear()
	_hard.clear()
	_wet.clear()
	var cam: Camera3D = play.sk.cam
	var right := cam.global_transform.basis.x
	var up := cam.global_transform.basis.y
	var slant := 0.18
	var moonlit := duel.round_n >= 3 or duel.state == "finale"
	for d: Dictionary in drops:
		var p: Vector3 = d["p"]
		var near := clampf((p.z + 4.5) / 8.0, 0.0, 1.0)
		var length: float = d["len"] * (0.35 if moonlit and float(d["v"]) > 0.0 and duel.state != "finale" else 1.0)
		var a := at(p.x, p.y, p.z)
		var tail := a + Vector3(0.0, length * signf(float(d["v"])), 0.0) - right * length * slant
		var col := Color(0.75, 0.83, 1.0, 0.35 + near * 0.35) if moonlit else Color(0.55, 0.68, 0.82, 0.12 + near * 0.22)
		_line(_wet, a, tail, 0.014 + near * 0.012, col, Color(col, 0.0))
	for b: Dictionary in bits:
		var k := clampf(float(b["life"]) / float(b["max"]) * 1.6, 0.0, 1.0)
		var col: Color = b["col"]
		var a := world(b["p"])
		if b["line"]:
			var v: Vector3 = b["v"]
			_line(_hard, a, a - Vector3(v.x, v.y, 0.0) * 0.045, b["size"], Color(col, col.a * k), Color(col, 0.0))
		else:
			var s: float = b["size"]
			_quad(_soft, a, right * s, up * s, Color(col, col.a * k))
	for g: Dictionary in glows:
		var k := float(g["life"]) / float(g["max"])
		var col: Color = g["col"]
		var s: float = float(g["size"]) * 0.5
		_quad(_soft, world(g["p"]), right * s, up * s, Color(col, col.a * k * 0.6))
	for c: Dictionary in circles:
		var k := float(c["life"]) / float(c["max"])
		var col: Color = c["col"]
		col.a = k * 0.8
		var mid: Vector3 = c["p"]
		var r: float = c["r"]
		var flat: bool = c["flat"]
		var last := Vector3.ZERO
		for i in 21:
			var a := i * TAU / 20.0
			var p := at(mid.x + cos(a) * r, mid.y, mid.z + sin(a) * r * 0.55) if flat else at(mid.x + cos(a) * r, mid.y + sin(a) * r, 0.2)
			if i > 0:
				var side := (p - last).cross(Vector3.UP if flat else front).normalized() * 0.03
				for v: Vector3 in [last - side, last + side, p + side, last - side, p + side, p - side]:
					_hard.append([v, col, Vector2.ZERO])
			last = p
	for a: Dictionary in arcs:
		var k := float(a["life"]) / float(a["max"])
		var col: Color = a["col"]
		var from := world(a["a"])
		var to := world(a["b"])
		var parts := clampi(int(from.distance_to(to) * 1.6), 4, 16)
		var w: float = a["w"]
		_zig(from, to, w * 2.6, Color(col, 0.22 * k), w * 3.0, parts)
		_zig(from, to, w * 0.7, Color(0.95, 0.98, 1.0, k), w * 3.0, parts)
	for who: String in trails:
		var list: Array = trails[who]
		var col := Color(0.65, 0.45, 1.0) if who == "hero" else Color(0.45, 0.8, 1.0)
		for i in range(1, list.size()):
			var wa := float(list[i - 1]["life"]) / 0.16 * float(i - 1) / list.size()
			var wb := float(list[i]["life"]) / 0.16 * float(i) / list.size()
			var a: Vector3 = list[i - 1]["p"]
			var b: Vector3 = list[i]["p"]
			_line(_hard, a, b, 0.2 * wb, Color(col, 0.6 * wa), Color(col, 0.75 * wb))
			_line(_hard, a, b, 0.035, Color(1, 1, 1, 0.8 * wa), Color(1, 1, 1, wb))
	# i dardi, le colonne d'acqua e le lame che brillano
	for s: Dictionary in duel.shots:
		var a := at(s["x"], s["h"], 0.3)
		_quad(_soft, a, right * 0.55, up * 0.55, Color(0.65, 0.4, 1.0, 0.9))
		_line(_hard, a, a - (at(float(s["x"]) + signf(s["v"]), s["h"], 0.3) - a) * 1.5, 0.13, Color(0.95, 0.9, 1.0, 1.0), Color(0.6, 0.4, 1.0, 0.0))
	for c: Dictionary in duel.columns:
		var x: float = c["x"]
		if not c["done"]:
			var k := clampf(float(c["t"]) / 0.65, 0.0, 1.0)
			_quad(_soft, at(x, 0.15), right * (0.5 + k * 0.9), up * (0.18 + k * 0.2), Color(0.35, 0.75, 0.9, 0.35 + 0.4 * k))
		else:
			var tall := sin(clampf((float(c["t"]) - 0.55) / 0.65 + 0.2, 0.0, 1.0) * PI) * 4.6
			if tall > 0.05:
				for i in 7:
					var off := (i - 3) * 0.2 + sin(clock * 30.0 + i * 2.0) * 0.07
					var high := tall * (1.0 - absf(i - 3) * 0.13)
					_line(_hard, at(x + off * 1.3, 0.1, 0.2), at(x + off * 0.6, high, 0.2), 0.12, Color(0.55, 0.78, 0.92, 0.55), Color(0.8, 0.92, 1.0, 0.0))
	for b: Dictionary in duel.blades:
		_quad(_soft, at(b["x"], float(b["h"]), 0.2), right * 0.35, up * 0.55, Color(0.45, 0.75, 1.0, 0.35))
	for c: Dictionary in crowd:
		if _torches_lit():
			var p := at(float(c["x"]) + float(c["side"]) + signf(float(c["x"]) - duel.center) * minf(0.5, play.shake * 0.6), 1.9 - float(c["down"]), float(c["z"]) + 0.2)
			var flick := 1.0 + sin(clock * 17.0 + float(c["x"])) * 0.14 + randf() * 0.1
			_quad(_soft, p + Vector3(0, 0.12, 0), right * 0.14 * flick, up * 0.3 * flick, Color(1.0, 0.7, 0.28, 0.9))
			_quad(_soft, p, right * 0.65, up * 0.65, Color(1.0, 0.42, 0.1, 0.16 * flick))
	_emit(soft, _soft)
	_emit(hard, _hard)
	_emit(wet, _wet)
	_light()


func _spot(spots: PackedVector4Array, tints: PackedVector4Array, p: Vector3, r: float, open: float, col: Color, amount: float) -> void:
	var cam: Camera3D = play.sk.cam
	if spots.size() >= SPOTS or cam.is_position_behind(p):
		return
	var v := _on_screen(p, r)
	spots.append(Vector4(v.x, v.y, v.z, open))
	tints.append(Vector4(col.r, col.g, col.b, amount))


func _on_screen(p: Vector3, r: float) -> Vector3:
	var cam: Camera3D = play.sk.cam
	var view := Vector2(play.sk.vp.size)
	var a := cam.unproject_position(p)
	var size := a.distance_to(cam.unproject_position(p + cam.global_transform.basis.y * r))
	return Vector3(a.x / view.x, a.y / view.y, size / view.y)


## il velo: quanto e' buio dipende dal round, e tutto cio' che brilla lo buca
func _light() -> void:
	var spots := PackedVector4Array()
	var tints := PackedVector4Array()
	var cam: Camera3D = play.sk.cam
	var hero := duel.hero
	var rival := duel.rival
	var black := duel.round_n == 2
	_spot(spots, tints, at(hero.x, hero.h + 1.1), 2.6 if black else 3.2, 0.9, Color(0.6, 0.48, 1.0), 0.1 * near)
	if rival.gone <= 0.0:
		_spot(spots, tints, at(rival.x, rival.h + 1.1), 2.2 if black else 3.2, 0.7 if black else 0.9, Color(0.4, 0.7, 1.0), 0.09)
	for s: Dictionary in duel.shots:
		_spot(spots, tints, at(s["x"], s["h"]), 3.0, 1.0, Color(0.6, 0.4, 1.0), 0.3)
	for g: Dictionary in glows:
		var k := float(g["life"]) / float(g["max"])
		var col: Color = g["col"]
		_spot(spots, tints, world(g["p"]), float(g["size"]) * 2.4, k * float(g["open"]), col, 0.22 * k * col.a)
	for c: Dictionary in duel.columns:
		_spot(spots, tints, at(c["x"], 0.8), 2.6, 0.8, Color(0.35, 0.7, 0.9), 0.2)
	if _torches_lit():
		for c: Dictionary in crowd:
			_spot(spots, tints, at(float(c["x"]) + float(c["side"]), 1.4, c["z"]), 1.9, 0.6, Color(1.0, 0.48, 0.16), 0.05)
	var ring_uv := PackedVector4Array()
	var ring_col := PackedVector4Array()
	for k: Dictionary in shocks.slice(maxi(0, shocks.size() - 4)):
		var v := _on_screen(world(k["p"]), float(k["r"]))
		ring_uv.append(Vector4(v.x, v.y, v.z, float(k["life"]) / float(k["max"])))
		var col: Color = k["col"]
		ring_col.append(Vector4(col.r, col.g, col.b, 1.0))
	var count := spots.size()
	var ring_count := ring_uv.size()
	spots.resize(SPOTS)
	tints.resize(SPOTS)
	ring_uv.resize(4)
	ring_col.resize(4)
	var view := Vector2(play.sk.vp.size)
	var rim := PackedVector4Array()
	var rim_col := PackedVector4Array()
	for f: Duello.Fighter in [hero, rival]:
		var v := _on_screen(at(f.x, f.h + 1.1), 1.9)
		rim.append(Vector4(v.x, v.y, v.z if f.gone <= 0.0 else 0.0, -f.face))
		var col := Color(0.45, 0.22, 1.0, 0.25) if f == hero else Color(0.2, 0.55, 0.9, 0.18)
		rim_col.append(Vector4(col.r, col.g, col.b, col.a * near if duel.state != "done" else 0.0))
	veil_mat.set_shader_parameter("rim", rim)
	veil_mat.set_shader_parameter("rim_col", rim_col)
	veil_mat.set_shader_parameter("spot", spots)
	veil_mat.set_shader_parameter("tint", tints)
	veil_mat.set_shader_parameter("count", count)
	veil_mat.set_shader_parameter("ring", ring_uv)
	veil_mat.set_shader_parameter("ring_col", ring_col)
	veil_mat.set_shader_parameter("rings", ring_count)
	veil_mat.set_shader_parameter("aspect", view.x / view.y)
	veil_mat.set_shader_parameter("dark", dark * (1.0 - flash * 0.95))
	veil_mat.set_shader_parameter("night", night)
	veil_mat.set_shader_parameter("white", clampf(white, 0.0, 0.85))
	veil_mat.set_shader_parameter("shadow", 1.0 if shadow > 0.0 else 0.0)
	veil_mat.set_shader_parameter("cut", cam.global_position.distance_to(at(duel.center, 1.0)) + 2.2)
	veil_mat.set_shader_parameter("moon", Vector4(0.76, 0.2, 0.055, moon))
	var mid := (hero.x + rival.x) * 0.5 if duel.active() else clampf(hero.x, duel.center - REACH, duel.center + REACH)
	var feet := cam.unproject_position(at(mid, 0.05))
	water_mat.set_shader_parameter("line_y", feet.y / view.y)
	water_mat.set_shader_parameter("tm", clock)
	water_mat.set_shader_parameter("ice", clampf(ice * 3.0, 0.0, 1.0))
