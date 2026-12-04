extends SceneTree
## Aggiunge alla scena della vetta il gruppo "Orizzonte" (4 dic): il bosco sotto la torre era un rettangolo che finiva
## dritto, e dalla camera di gioco oltre il suo bordo c'era solo il buio. Ora il terreno prosegue lontano e dietro il
## bosco salgono colline e montagne, sempre piu' chiare nella foschia, con abeti sui crinali vicini. Stesso materiale
## del bosco. Una volta sola (se "Orizzonte" c'e' gia' non fa niente): poi si modifica nell'editor di Godot.
## Uso: Godot --headless --path godot --script res://scripts/vetta_orizzonte.gd

const SCENE := "res://scenes/vetta/scenario.tscn"
const DEPTH := -300.0          # il piano del bosco, sotto il tetto (come climb_summit_set.gd)
## i crinali: distanza dalla torre, quota del piede e delle cime (unita' del duello), colore
const RIDGES := [
	[1750.0, -150.0, -40.0, Color(0.05, 0.075, 0.1)],
	[2450.0, -110.0, 90.0, Color(0.065, 0.09, 0.135)],
	[3350.0, -30.0, 250.0, Color(0.08, 0.11, 0.17)],
	[4600.0, 60.0, 430.0, Color(0.1, 0.13, 0.2)],
]
const SEGMENTS := 96

var rng := RandomNumberGenerator.new()


func _init() -> void:
	var scene: Node3D = (load(SCENE) as PackedScene).instantiate()
	if scene.has_node("Orizzonte"):
		print("VETTA: l'orizzonte c'e' gia', non lo tocco")
		scene.free()
		quit(0)
		return
	rng.seed = 919
	var m := ClimbSet.Mesher.new()
	_ground(m)
	for i in RIDGES.size():
		_ridge(m, i)
	var group := Node3D.new()
	group.name = "Orizzonte"
	scene.add_child(group)
	group.owner = scene
	var mi := MeshInstance3D.new()
	mi.name = "Lontano"
	mi.mesh = m.mesh()
	mi.material_override = (scene.get_node("Bosco/Lontano") as MeshInstance3D).material_override
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.add_child(mi)
	mi.owner = scene
	var out := PackedScene.new()
	var err := out.pack(scene)
	if err == OK:
		err = ResourceSaver.save(out, SCENE)
	print("VETTA: orizzonte ", "aggiunto" if err == OK else "errore %d" % err)
	scene.free()
	quit(0)


## il terreno oltre il bosco, un poco piu' basso del suo (cosi' non si sovrappongono), che schiarisce allontanandosi
func _ground(m: ClimbSet.Mesher) -> void:
	var tile := 600.0
	for gx in range(-12, 12):
		for gz in range(-14, 6):
			var c := Vector3((gx + 0.5) * tile, DEPTH - 16.0, (gz + 0.5) * tile)
			var away := clampf(Vector2(c.x, c.z).length() / 6000.0, 0.0, 1.0)
			var col := Color(0.035, 0.055, 0.08).lerp(Color(0.075, 0.1, 0.16), away) * (0.9 + 0.2 * ClimbSet.hash3(gx, gz))
			m.box(c, Basis.IDENTITY, Vector3(tile + 2.0, 4.0, tile + 2.0), col)


## un crinale tutto attorno: una fascia dal piede alle cime, con il profilo mosso e, sui primi due, gli abeti in cima
func _ridge(m: ClimbSet.Mesher, i: int) -> void:
	var dist: float = RIDGES[i][0]
	var foot: float = RIDGES[i][1]
	var top: float = RIDGES[i][2]
	var col: Color = RIDGES[i][3]
	var ph := [rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU]
	var height := func(a: float) -> float:
		var n: float = 0.5 + 0.28 * sin(a * 3.0 + ph[0]) + 0.16 * sin(a * 7.0 + ph[1]) + 0.08 * sin(a * 17.0 + ph[2])
		return lerpf(foot, top, clampf(n, 0.0, 1.0))
	var low := DEPTH - 20.0
	for k in SEGMENTS:
		var a0 := TAU * k / SEGMENTS
		var a1 := TAU * (k + 1) / SEGMENTS
		var r0 := dist * (1.0 + 0.06 * sin(a0 * 5.0 + ph[1]))
		var r1 := dist * (1.0 + 0.06 * sin(a1 * 5.0 + ph[1]))
		var p0 := Vector3(sin(a0) * r0, 0.0, -cos(a0) * r0)
		var p1 := Vector3(sin(a1) * r1, 0.0, -cos(a1) * r1)
		var h0: float = height.call(a0)
		var h1: float = height.call(a1)
		# il fianco verso la torre (piu' scuro in basso, la cima prende un filo di luna) e la parte che scende dietro
		var dark := col * 0.7
		m.quad((p0 + Vector3(0, low, 0)) * ClimbSet.V, (p1 + Vector3(0, low, 0)) * ClimbSet.V, (p1 + Vector3(0, h1, 0)) * ClimbSet.V, (p0 + Vector3(0, h0, 0)) * ClimbSet.V, dark)
		var back0 := p0 * 1.08
		var back1 := p1 * 1.08
		m.quad((p0 + Vector3(0, h0, 0)) * ClimbSet.V, (p1 + Vector3(0, h1, 0)) * ClimbSet.V, (back1 + Vector3(0, low, 0)) * ClimbSet.V, (back0 + Vector3(0, low, 0)) * ClimbSet.V, col)
		if i < 2:
			for n in 3:
				var t := (n + rng.randf()) / 3.0
				var at := p0.lerp(p1, t) * (1.0 + rng.randf_range(0.0, 0.03))
				var y: float = lerpf(h0, h1, t) - 4.0
				var high := rng.randf_range(40.0, 90.0) * (1.0 + i * 0.4)
				var tint := col * rng.randf_range(0.75, 1.0)
				for tier in 3:
					_pine_tier(m, Vector3(at.x, y + high * (0.16 + tier * 0.24), at.z), high * (0.42 - tier * 0.11), high * 0.46, tint * (1.0 + tier * 0.1))


## un piano di abete: piramide a cinque facce (come quelli del bosco)
func _pine_tier(m: ClimbSet.Mesher, base: Vector3, radius: float, high: float, col: Color) -> void:
	var tip := (base + Vector3(0, high, 0)) * ClimbSet.V
	for k in 5:
		var a := TAU * k / 5.0
		var b := TAU * (k + 1) / 5.0
		var shade := 0.72 + 0.5 * maxf(0.0, cos((a + b) * 0.5))
		m.tri((base + Vector3(cos(a) * radius, 0, sin(a) * radius)) * ClimbSet.V, (base + Vector3(cos(b) * radius, 0, sin(b) * radius)) * ClimbSet.V, tip, Color(col.r * shade, col.g * shade, col.b * shade))
