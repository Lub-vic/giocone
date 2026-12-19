extends SceneTree
## Scrive scenes/casellante/autostrada.tscn: il casello autostradale che prende il posto della Via durante lo scontro.
## Una volta sola, poi si ritocca nell'editor (-- --forza per rifarlo). La scena e' DRITTA: x lungo la via (0 = dove sta
## il Casellante), z verso la camera (negativo = dietro). In gioco ogni figlio viene portato sulla curva della strada.

const OUT := "res://scenes/casellante/autostrada.tscn"
const ASFALTO := Color(0.09, 0.09, 0.10)
const CEMENTO := Color(0.17, 0.17, 0.19)
const CEMENTO_2 := Color(0.12, 0.12, 0.14)
const FERRO := Color(0.13, 0.14, 0.16)
const LAMIERA := Color(0.30, 0.31, 0.34)
const BIANCO := Color(0.72, 0.72, 0.70)
const LUCE := Color(1.0, 0.95, 0.8, 0.35)            # alpha < 1: luce propria
const MAGENTA := Color(1.0, 0.14, 0.72, 0.35)
const PARTE := Vector2(-32.0, 22.0)

var scena: Node3D
var rng := RandomNumberGenerator.new()
var quanti := {}


func _b(o: W3DBuilder, pos: Vector3, size: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	o.box(Transform3D(Basis.from_euler(rot), pos), size, col, 0.05, 8)


func _pezzo(nome: String, pos: Vector3, o: W3DBuilder) -> void:
	quanti[nome] = int(quanti.get(nome, 0)) + 1
	var mi := MeshInstance3D.new()
	mi.name = "%s_%d" % [nome, quanti[nome]]
	mi.mesh = o.mesh()
	mi.position = pos
	mi.set_meta("mat", "stand")
	scena.add_child(mi)


func _initialize() -> void:
	if ResourceLoader.exists(OUT):
		if not OS.get_cmdline_user_args().has("--forza"):
			print("AUTOSTRADA esiste gia': non la tocco (-- --forza per rifarla)")
			quit()
			return
		DirAccess.remove_absolute(ProjectSettings.globalize_path(OUT))
	rng.seed = 1606
	scena = Node3D.new()
	scena.name = "Autostrada"
	root.add_child(scena)
	await process_frame

	var x := PARTE.x
	var i := 0
	while x < PARTE.y:
		# la carreggiata, fino in primo piano
		var o := W3DBuilder.new()
		_b(o, Vector3(0, -0.07, 2.2), Vector3(4.15, 0.2, 13.4), ASFALTO)
		for z: float in [-3.6, 2.6, 8.4]:
			_b(o, Vector3(0, 0.045, z), Vector3(4.15, 0.02, 0.16), BIANCO)
		for z2: float in [-1.6, 5.4]:
			_b(o, Vector3(-0.9, 0.045, z2), Vector3(1.8, 0.02, 0.14), BIANCO)
		_pezzo("Asfalto", Vector3(x, 0, 0), o)
		# il guard rail
		o = W3DBuilder.new()
		for dx: float in [-1.3, 0.7]:
			_b(o, Vector3(dx, 0.45, 0), Vector3(0.14, 0.9, 0.14), FERRO)
		for y: float in [0.55, 0.85]:
			_b(o, Vector3(0, y, 0.09), Vector3(4.1, 0.16, 0.08), LAMIERA)
		_pezzo("GuardRail", Vector3(x, 0, -4.3), o)
		# la barriera antirumore: nasconde il paese di prima
		o = W3DBuilder.new()
		var tono := CEMENTO if i % 3 else CEMENTO_2
		_b(o, Vector3(0, 2.6, 0), Vector3(3.9, 5.2, 0.24), tono)
		for y2: float in [1.3, 2.6, 3.9]:
			_b(o, Vector3(0, y2, 0.14), Vector3(3.9, 0.07, 0.06), FERRO)
		_b(o, Vector3(-2.0, 2.8, 0.1), Vector3(0.24, 5.6, 0.36), FERRO)
		_b(o, Vector3(0, 5.45, 0.4), Vector3(3.9, 0.16, 1.0), LAMIERA, Vector3(-0.5, 0, 0))
		_pezzo("Barriera", Vector3(x, 0, -7.2), o)
		x += 4.0
		i += 1

	# i lampioni al sodio
	x = PARTE.x + 4.0
	while x < PARTE.y:
		var o2 := W3DBuilder.new()
		_b(o2, Vector3(0, 4.2, 0), Vector3(0.18, 8.4, 0.18), FERRO)
		_b(o2, Vector3(0, 8.4, 0.9), Vector3(0.14, 0.14, 1.9), FERRO)
		_b(o2, Vector3(0, 8.3, 1.85), Vector3(0.7, 0.2, 0.4), FERRO)
		_b(o2, Vector3(0, 8.16, 1.85), Vector3(0.5, 0.08, 0.3), LUCE)
		_pezzo("Lampione", Vector3(x, 0, -5.6), o2)
		x += 11.0

	# la citta' dietro la barriera
	x = PARTE.x - 6.0
	while x < PARTE.y + 8.0:
		var o3 := W3DBuilder.new()
		var alt := rng.randf_range(8.0, 17.0)
		var largo := rng.randf_range(2.8, 5.2)
		_b(o3, Vector3(0, alt * 0.5, 0), Vector3(largo, alt, 2.0), Color(0.06, 0.065, 0.085))
		var y3 := 4.0
		while y3 < alt - 0.6:
			var dx2 := -largo * 0.5 + 0.5
			while dx2 < largo * 0.5 - 0.3:
				if rng.randf() < 0.3:
					_b(o3, Vector3(dx2, y3, 1.02), Vector3(0.34, 0.42, 0.04), Color(0.8, 0.82, 0.86, 0.6))
				dx2 += 0.75
			y3 += 0.95
		_b(o3, Vector3(0.3, alt + 0.9, 0), Vector3(0.08, 1.8, 0.08), FERRO)
		_pezzo("Palazzo", Vector3(x, -0.5, rng.randf_range(-22.0, -15.0)), o3)
		x += rng.randf_range(4.5, 6.5)

	# il casello: la pensilina, le cabine, le sbarre alzate, le corsie chiuse
	var c := W3DBuilder.new()
	_b(c, Vector3(0, 6.4, 0), Vector3(11.0, 0.7, 3.6), CEMENTO)
	_b(c, Vector3(0, 6.4, 1.84), Vector3(11.0, 0.45, 0.08), FERRO)
	for dx3: float in [-5.0, 0.0, 5.0]:
		_b(c, Vector3(dx3, 3.0, -0.6), Vector3(0.36, 6.1, 0.36), LAMIERA)
	for k in 4:
		var px := -3.6 + k * 2.4
		_b(c, Vector3(px, 5.65, 1.7), Vector3(0.95, 0.8, 0.16), FERRO)
		for a: float in [0.75, -0.75]:
			_b(c, Vector3(px, 5.65, 1.8), Vector3(0.62, 0.11, 0.04), MAGENTA if k % 2 == 0 else BIANCO, Vector3(0, 0, a))
	_pezzo("Pensilina", Vector3(4.5, 0, -4.6), c)
	for k2 in 2:
		var b := W3DBuilder.new()
		_b(b, Vector3(0, 0.18, 0), Vector3(2.2, 0.36, 1.3), BIANCO)
		_b(b, Vector3(0, 1.0, 0), Vector3(1.5, 1.4, 1.0), LAMIERA)
		_b(b, Vector3(0, 2.15, 0), Vector3(1.4, 0.9, 0.9), Color(0.85, 0.9, 1.0, 0.55))
		_b(b, Vector3(0, 2.7, 0), Vector3(1.7, 0.22, 1.15), FERRO)
		_b(b, Vector3(1.0, 1.1, 0.4), Vector3(0.22, 1.5, 0.22), CEMENTO_2)
		for s in 6:      # la sbarra alzata, a strisce
			_b(b, Vector3(1.0 + s * 0.3, 1.9 + s * 0.36, 0.42), Vector3(0.46, 0.14, 0.1), BIANCO if s % 2 else FERRO, Vector3(0, 0, 0.88))
		_pezzo("Cabina", Vector3(1.6 + k2 * 6.0, 0, -4.9), b)

	# il portale con le frecce delle corsie
	for px2: float in [-11.0, 17.0]:
		var g := W3DBuilder.new()
		for dx4: float in [-4.6, 4.6]:
			_b(g, Vector3(dx4, 3.6, 0), Vector3(0.28, 7.2, 0.28), FERRO)
		_b(g, Vector3(0, 7.1, 0), Vector3(9.6, 0.3, 0.3), FERRO)
		for dx5: float in [-2.3, 2.3]:
			_b(g, Vector3(dx5, 6.1, 0.2), Vector3(3.8, 2.0, 0.14), Color(0.16, 0.20, 0.19))
			_b(g, Vector3(dx5, 6.95, 0.29), Vector3(3.5, 0.07, 0.04), BIANCO)
			_b(g, Vector3(dx5, 6.0, 0.29), Vector3(0.24, 1.1, 0.04), BIANCO)
			for a2: float in [0.8, -0.8]:
				_b(g, Vector3(dx5 + (0.24 if a2 > 0 else -0.24), 5.6, 0.3), Vector3(0.7, 0.2, 0.04), BIANCO, Vector3(0, 0, a2))
		_pezzo("Portale", Vector3(px2, 0, -5.0), g)

	# due carcasse d'auto e una fila di birilli
	for q: Array in [[-17.0, -3.0, 0.25], [13.0, -2.7, -0.35]]:
		var a3 := W3DBuilder.new()
		_b(a3, Vector3(0, 0.62, 0), Vector3(3.1, 0.62, 1.5), CEMENTO_2)
		_b(a3, Vector3(-0.2, 1.18, 0), Vector3(1.7, 0.55, 1.4), LAMIERA)
		_b(a3, Vector3(-0.2, 1.2, 0.73), Vector3(1.45, 0.36, 0.04), FERRO)
		for dx6: float in [-1.05, 1.05]:
			_b(a3, Vector3(dx6, 0.34, 0.72), Vector3(0.66, 0.66, 0.3), ASFALTO, Vector3(0, 0, 0.78))
		a3.box(Transform3D(Basis.IDENTITY, Vector3(1.56, 0.66, 0.45)), Vector3(0.06, 0.2, 0.34), LUCE, 0.05, 8)
		var nodo_prima: int = scena.get_child_count()
		_pezzo("Auto", Vector3(q[0], 0, q[1]), a3)
		(scena.get_child(nodo_prima) as Node3D).rotation.y = q[2]
	for k3 in 6:
		var p := W3DBuilder.new()
		_b(p, Vector3(0, 0.05, 0), Vector3(0.5, 0.1, 0.5), FERRO)
		_b(p, Vector3(0, 0.45, 0), Vector3(0.22, 0.7, 0.22), BIANCO)
		_b(p, Vector3(0, 0.45, 0), Vector3(0.26, 0.18, 0.26), FERRO)
		_pezzo("Birillo", Vector3(-8.0 + k3 * 1.1, 0, -3.3), p)

	print(SceneBake.save(scena, OUT))
	quit()
