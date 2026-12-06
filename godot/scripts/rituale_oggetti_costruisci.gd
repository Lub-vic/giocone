extends SceneTree
## Una volta sola (5 dic): nello scenario del rituale (scenes/rituale/scenario.tscn) le lapidi, le croci, gli obelischi,
## il grande albero, gli sterpi e i boschi della valle, che erano mesh fuse a cubetti del vecchio stile, diventano
## istanze degli oggetti disegnati del mondo (scenes/oggetti/<tipo>/), negli stessi posti. Nel gioco il rituale li unisce
## e li disegna col materiale del mondo (W3DRitual._oggetti_mondo). Poi si spostano, si girano e si cambiano in Godot.
## Uso: Godot --headless --path godot --script res://scripts/rituale_oggetti_costruisci.gd

const SCENA := "res://scenes/rituale/scenario.tscn"
const VECCHI := ["Tombe", "Albero", "Sterpi", "BoschiValle"]


func _initialize() -> void:
	var root := (load(SCENA) as PackedScene).instantiate() as Node3D
	if root.has_node("Lapidi"):
		print("RITUALE OGGETTI: gia' fatto")
		root.free()
		quit()
		return
	for n in VECCHI:
		var g := root.get_node_or_null(n)
		if g != null:
			root.remove_child(g)
			g.free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1992
	var gy := func(x: float, z: float) -> float: return W3DRitual.ground_y(x, z)
	# obelischi: stessi posti e altezze di prima
	var ob := _gruppo(root, "Obelischi")
	for o: Array in [[-4.5, -4.9, 3.7], [4.3, -4.3, 4.4], [-2.4, -7.0, 2.8], [3.1, -7.3, 3.2], [6.7, -5.4, 3.5], [-7.4, -4.6, 3.0],
			[6.9, -0.7, 2.7], [-7.5, 1.3, 2.4], [5.7, 2.9, 1.9], [-3.9, 8.2, 2.5], [4.3, 11.6, 2.3], [-4.8, 14.6, 2.0], [9.6, -3.0, 2.6], [-0.6, -8.3, 2.0]]:
		var s := float(o[2]) / 3.3
		_metti(root, ob, "obelisco", rng, Vector3(o[0], gy.call(o[0], o[1]) - 0.12, o[1]), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.045, 0.045), Vector3(s, s, s))
	# lapidi e croci (una su tre), qualcuna spezzata
	var la := _gruppo(root, "Lapidi")
	var stones := [[-3.2, -3.5], [-4.9, -2.9], [-1.9, -5.3], [2.7, -4.8], [4.0, -2.5], [5.4, -3.3], [4.6, 0.6], [3.7, 1.8], [6.0, 1.2], [-4.4, 1.8],
			[-5.6, 0.0], [-3.5, 3.1], [-5.8, 2.9], [5.2, -1.2], [1.4, -5.9], [-6.2, -3.4], [3.4, -6.0], [-3.6, -6.1], [7.8, 0.4], [-7.9, -1.6],
			[-2.9, 5.6], [3.2, 6.1], [-3.2, 7.1], [3.6, 7.9], [-2.9, 10.2], [3.3, 9.4], [-3.5, 12.4], [3.0, 13.4], [-3.0, 16.2], [3.4, 15.9],
			[-5.4, 4.8], [5.9, 4.4], [7.2, -3.4], [-9.0, -3.0]]
	for i in stones.size():
		var x: float = stones[i][0]
		var z: float = stones[i][1]
		var h := rng.randf_range(0.85, 1.35)
		var tipo := "croce" if i % 3 == 1 else ("lapide_spezzata" if i % 7 == 5 else "lapide")
		var alto := {"croce": 1.89, "lapide": 1.59, "lapide_spezzata": 1.08}[tipo] as float
		var s := h * (1.2 if tipo == "croce" else 1.0) / alto * (1.0 if tipo != "lapide_spezzata" else 0.85)
		_metti(root, la, tipo, rng, Vector3(x, gy.call(x, z), z), rng.randf_range(-0.28, 0.28), rng.randf_range(-0.13, 0.13), Vector3(s, s, s))
	# il grande albero contorto a sinistra
	var al := _gruppo(root, "Albero")
	_metti(root, al, "albero_gigante", rng, Vector3(-6.0, gy.call(-6.0, -1.4) - 0.3, -1.4), 0.9, 0.0, Vector3(1.35, 1.25, 1.35))
	# gli sterpi
	var st := _gruppo(root, "Sterpi")
	for bush: Vector3 in [Vector3(7.8, 0.0, -2.6), Vector3(-4.2, 0.0, 6.6), Vector3(5.4, 0.0, 9.4)]:
		var s := rng.randf_range(1.7, 2.6) / 3.6
		_metti(root, st, "albero_secco", rng, Vector3(bush.x, gy.call(bush.x, bush.z) - 0.1, bush.z), rng.randf() * TAU, 0.0, Vector3(s, s, s))
	# i boschi in basso, nella valle
	var bo := _gruppo(root, "Boschi")
	for i3 in 210:
		var a3 := rng.randf() * TAU
		var d3 := rng.randf_range(12.0, 21.0)
		var at3 := Vector3(cos(a3) * d3, -4.8, sin(a3) * d3)
		var h3 := rng.randf_range(2.2, 5.0)
		if Vector2(at3.x + 10.5, at3.z + 19.5).length() > 7.0 and not (at3.z < -8.0 and absf(at3.x + 4.0) < 9.0):
			var s := h3 / 3.37 * 0.55      # piccoli: stanno giu' nella valle, appena sotto il bordo della collina
			_metti(root, bo, "pino", rng, at3 + Vector3(0, -0.6, 0), rng.randf() * TAU, 0.0, Vector3(s, s, s))
	var ps := PackedScene.new()
	if ps.pack(root) == OK:
		ResourceSaver.save(ps, SCENA)
		print("RITUALE OGGETTI scritti: obelischi=", ob.get_child_count(), " lapidi=", la.get_child_count(), " boschi=", bo.get_child_count())
	root.free()
	quit()


func _gruppo(root: Node3D, nome: String) -> Node3D:
	var g := Node3D.new()
	g.name = nome
	g.set_meta("oggetti_mondo", true)      # il rituale li disegna col materiale del mondo
	root.add_child(g)
	g.owner = root
	return g


func _metti(root: Node3D, g: Node3D, tipo: String, rng: RandomNumberGenerator, at: Vector3, yaw: float, pende: float, sc: Vector3) -> void:
	var varianti := OggettiScene.varianti(tipo)
	if varianti.is_empty():
		push_error("nessuna variante di " + tipo)
		return
	var path: String = varianti[rng.randi() % varianti.size()]
	var n := (load(path) as PackedScene).instantiate() as Node3D
	n.name = tipo
	n.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, pende) * Basis.from_scale(sc), at)
	g.add_child(n, true)
	n.owner = root
