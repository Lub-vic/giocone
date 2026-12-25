extends SceneTree
## Crea gli oggetti del vecchio piazzale del pedaggio: scenes/oggetti/muretto_rotto/, sbarra_pedaggio/, casotto_pedaggio/.
## Uso: godot --headless --path godot --script res://scripts/piazzale_costruisci.gd [-- --forza]  (senza --forza non tocca quelli che ci sono)

const PIETRA := Color(0.245, 0.235, 0.25)
const LEGNO := Color(0.17, 0.125, 0.09)
const FERRO := Color(0.12, 0.115, 0.125)
const CALCE := Color(0.42, 0.39, 0.35)
var rng := RandomNumberGenerator.new()


## un sasso squadrato male: scatola con gli spigoli spostati, facce piatte, colore nei vertici
func pietra(st: SurfaceTool, c: Vector3, h: Vector3, col: Color, storto := 0.12, yaw := 0.0, roll := 0.0) -> void:
	var b := Basis.from_euler(Vector3(roll, yaw, 0.0))
	var v: Array[Vector3] = []
	for i in 8:
		var s := Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)
		var j := Vector3(rng.randf_range(-storto, storto), rng.randf_range(-storto, storto), rng.randf_range(-storto, storto))
		var p := c + b * ((s + j) * h)
		p.y = maxf(p.y, -0.08)
		v.append(p)
	var tono := rng.randf_range(0.8, 1.2)
	for f: Array in [[0, 1, 3, 2], [5, 4, 6, 7], [4, 0, 2, 6], [1, 5, 7, 3], [2, 3, 7, 6], [4, 5, 1, 0]]:
		var luce := tono * rng.randf_range(0.94, 1.06)
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_color(Color(col.r * luce, col.g * luce, col.b * luce))
			st.add_vertex(v[f[k]])


func pezzo(root: Node3D, nome: String, fa: Callable) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	fa.call(st)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	mi.material_override = m
	root.add_child(mi)
	mi.owner = root


func corsi(st: SurfaceTool, da: float, a: float, alto: Callable, z := 0.0, spesso := 0.34, lungo_z := false) -> void:
	var y := 0.0
	var riga := 0
	while y < 3.0:
		var h := rng.randf_range(0.13, 0.19)
		var x := da + (rng.randf_range(0.0, 0.3) if riga % 2 else 0.0)
		var messi := 0
		while x < a - 0.1:
			var l := minf(rng.randf_range(0.2, 0.42), (a - x) * 0.5)
			if y + h < float(alto.call(x + l)):
				var c := Vector3(x + l, y + h, z + rng.randf_range(-0.03, 0.03))
				var mezze := Vector3(l * 0.96, h, spesso * rng.randf_range(0.9, 1.06))
				if lungo_z:
					c = Vector3(z, c.y, c.x)
					mezze = Vector3(mezze.z, mezze.y, mezze.x)
				pietra(st, c, mezze, PIETRA, 0.13)
				messi += 1
			x += l * 2.0
		if messi == 0:
			return
		y += h * 1.92
		riga += 1


func salva(root: Node3D, tipo: String, n: int) -> void:
	var dir := "res://scenes/oggetti/%s" % tipo
	DirAccess.make_dir_recursive_absolute(dir)
	var f := "%s/%s_%d.tscn" % [dir, tipo, n]
	if ResourceLoader.exists(f) and not OS.get_cmdline_user_args().has("--forza"):
		print("PIAZZALE c'e' gia': ", f)
	else:
		var ps := PackedScene.new()
		ps.pack(root)
		print("PIAZZALE ", f, " err=", ResourceSaver.save(ps, f))
	root.free()


func _init() -> void:
	rng.seed = 1225
	for n in 4:
		var root := Node3D.new()
		root.name = "MurettoRotto"
		var alti: float = [1.15, 0.95, 0.75, 0.5][n]
		var fase := rng.randf_range(0.0, 6.0)
		pezzo(root, "Muro", func(st: SurfaceTool) -> void:
			corsi(st, -1.55, 1.55, func(x: float) -> float: return alti * (0.78 + 0.3 * sin(x * 1.7 + fase))))
		pezzo(root, "Sassi", func(st: SurfaceTool) -> void:
			for i in 3 + n * 2:
				var h := rng.randf_range(0.1, 0.2)
				pietra(st, Vector3(rng.randf_range(-1.6, 1.6), h * 0.7, (0.6 + rng.randf() * 0.7) * (1.0 if rng.randf() < 0.6 else -1.0)), Vector3(h * 1.4, h, h * 1.1), PIETRA, 0.3, rng.randf_range(0, 6)))
		root.set_meta("cols", [["b", Vector2.ZERO, Vector2(1.55, 0.4), 0.0]])
		root.set_meta("lamps", [])
		salva(root, "muretto_rotto", n + 1)
	# la sbarra: due pilastri di pietra e un tronco a fasce di calce, rimasto a mezz'aria col contrappeso
	var sb := Node3D.new()
	sb.name = "SbarraPedaggio"
	pezzo(sb, "Pilastri", func(st: SurfaceTool) -> void:
		for x: float in [-3.4, 3.4]:
			for i in 5:
				pietra(st, Vector3(x, 0.2 + i * 0.36, 0), Vector3(0.42 - i * 0.02, 0.19, 0.42 - i * 0.02), PIETRA, 0.1, rng.randf_range(-0.12, 0.12)))
	pezzo(sb, "Tronco", func(st: SurfaceTool) -> void:
		var ang := 0.62
		for i in 9:
			var t := -1.0 + i * 0.86
			pietra(st, Vector3(-3.4 + cos(ang) * t, 2.05 + sin(ang) * t, 0), Vector3(0.1, 0.1, 0.1), LEGNO, 0.0)
			var c := Vector3(-3.4 + cos(ang) * (t + 0.43), 2.05 + sin(ang) * (t + 0.43), 0)
			_asta(st, c, 0.44, 0.13, ang, CALCE if i % 2 else LEGNO))
	pezzo(sb, "Contrappeso", func(st: SurfaceTool) -> void:
		pietra(st, Vector3(-4.25, 1.15, 0), Vector3(0.34, 0.36, 0.34), FERRO, 0.16, 0.4))
	sb.set_meta("cols", [["b", Vector2(-3.4, 0), Vector2(0.45, 0.45), 0.0], ["b", Vector2(3.4, 0), Vector2(0.45, 0.45), 0.0]])
	sb.set_meta("lamps", [])
	salva(sb, "sbarra_pedaggio", 1)
	# il casotto del gabelliere: tre muri, lo sportello, mezzo tetto caduto, il lume ancora acceso
	var ca := Node3D.new()
	ca.name = "CasottoPedaggio"
	pezzo(ca, "Muri", func(st: SurfaceTool) -> void:
		corsi(st, -1.5, 1.5, func(x: float) -> float: return 2.3 - maxf(0.0, x) * 0.5, -1.3)
		corsi(st, -1.3, 1.3, func(_z: float) -> float: return 2.3, -1.5, 0.3, true)
		corsi(st, -1.3, 1.3, func(z: float) -> float: return 1.5 - z * 0.45, 1.5, 0.3, true)
		corsi(st, -1.5, 0.6, func(x: float) -> float: return 1.0 if x > -1.1 else 2.3, 1.3))
	pezzo(ca, "Sportello", func(st: SurfaceTool) -> void:
		pietra(st, Vector3(-0.45, 1.12, 1.42), Vector3(1.0, 0.06, 0.36), LEGNO, 0.08))
	pezzo(ca, "Tetto", func(st: SurfaceTool) -> void:
		for i in 7:
			var x := -1.75 + i * 0.36
			var caduto := i > 4
			_trave(st, Vector3(x, 2.42 if not caduto else 1.1 + (6 - i) * 0.5, 0.0), 1.75, LEGNO, 0.12 if not caduto else 0.75))
	pezzo(ca, "Monete", func(st: SurfaceTool) -> void:
		for i in 7:
			pietra(st, Vector3(-0.9 + rng.randf() * 0.9, 1.2, 1.35 + rng.randf() * 0.25), Vector3(0.05, 0.015, 0.05), Color(0.45, 0.33, 0.12), 0.1, rng.randf() * 3.0))
	ca.set_meta("cols", [["b", Vector2.ZERO, Vector2(1.75, 1.6), 0.0]])
	ca.set_meta("lamps", [Vector4(-0.4, 1.6, 1.5, 1.0)])
	salva(ca, "casotto_pedaggio", 1)
	quit()


func _asta(st: SurfaceTool, c: Vector3, mezza: float, r: float, ang: float, col: Color) -> void:
	var b := Basis(Vector3(0, 0, 1), ang)
	_scatola(st, c, b, Vector3(mezza, r, r), col)


func _trave(st: SurfaceTool, c: Vector3, mezza: float, col: Color, giu: float) -> void:
	_scatola(st, c, Basis(Vector3(1, 0, 0), giu), Vector3(0.16, 0.05, mezza), col)


func _scatola(st: SurfaceTool, c: Vector3, b: Basis, h: Vector3, col: Color) -> void:
	var v: Array[Vector3] = []
	for i in 8:
		v.append(c + b * (Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1) * h))
	var luce := rng.randf_range(0.85, 1.15)
	for f: Array in [[0, 1, 3, 2], [5, 4, 6, 7], [4, 0, 2, 6], [1, 5, 7, 3], [2, 3, 7, 6], [4, 5, 1, 0]]:
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_color(Color(col.r * luce, col.g * luce, col.b * luce))
			st.add_vertex(v[f[k]])
