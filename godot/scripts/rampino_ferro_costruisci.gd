extends SceneTree
## IL RAMPINO DI FERRO BATTUTO (grafica nuova, 29 dicembre): cambia solo le forme e il materiale dei pezzi di
## scenes/rampino/uncino.tscn (stessi nodi, stessi posti: le regie non se ne accorgono) e il dente che torna in dente.tscn.
## godot --headless --path . -s res://scripts/rampino_ferro_costruisci.gd      (si puo' rilanciare)

const DENTE := "res://scenes/rampino/dente.tscn"
const FERRO := Color(0.36, 0.37, 0.41)
const CONSUMATO := Color(0.60, 0.62, 0.66)     # le punte, lucidate dall'uso
const RUGGINE := Color(0.34, 0.22, 0.16)
const K := RampinoUncino.K

var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	rng.seed = 29
	var r: Node3D = (load(RampinoUncino.SCENA) as PackedScene).instantiate()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.82
	m.metallic = 0.15
	m.emission_enabled = true
	m.emission = Color(0.03, 0.035, 0.05)
	var forme := {}
	for i in 8:
		var arco := func(t: float) -> Vector3: return Vector3(cos(TAU * (i + t) / 8.0), sin(TAU * (i + t) / 8.0), 0.0) * 0.046 * K
		forme["Anello%d" % i] = [arco, func(_t: float) -> float: return 0.0135 * K, Vector3.BACK, 3, 0.0, 0.5]
	# il fusto: un quadro ritorto, con un collare sotto l'anello e la fascia che tiene insieme gli artigli
	var gonfio := func(t: float) -> float:
		var b := 0.027
		b += 0.016 * (1.0 if t < 0.12 else 0.0) + 0.02 * (1.0 if t > 0.80 and t < 0.9 else 0.0) + 0.012 * (1.0 if t >= 0.9 else 0.0)
		return b * K
	forme["Fusto"] = [func(t: float) -> Vector3: return Vector3(0, lerpf(0.035, 0.425, t), 0) * K, gonfio, Vector3.BACK, 20, 4.2, 0.35]
	for k in 3:
		var g := Basis(Vector3.UP, TAU * float(k) / 3.0)
		var via: Array[Vector3] = [Vector3(-0.02, 0.36, 0), Vector3(0, 0.41, 0), Vector3(0.14, 0.49, 0), Vector3(0.25, 0.42, 0), Vector3(0.27, 0.3, 0), Vector3(0.245, 0.2, 0)]
		for i in via.size():
			via[i] = g * via[i] * K
		var n := g * Vector3.BACK
		for q: Array in [["Artiglio%dA" % k, 0, 0.033, 0.029, 0.3], ["Artiglio%dB" % k, 1, 0.029, 0.027, 0.15], ["Dente%d" % k, 2, 0.029, 0.0015, -1.0]]:
			var j: int = q[1]
			var curva := func(t: float) -> Vector3: return via[j + 1].cubic_interpolate(via[j + 2], via[j], via[j + 3], t)
			var largo := func(t: float) -> float: return lerpf(q[2], q[3], t if j < 2 else pow(t, 1.4)) * K
			forme[q[0]] = [curva, largo, n, 5, 0.0, q[4]]
		if k == 0:
			var da := via[3]
			forme["Scheggia0"] = [func(t: float) -> Vector3: return da + Vector3(0.010, -0.034, 0.006) * K * t + Vector3(0, 0, 0.008 * K * sin(t * 9.0)), func(t: float) -> float: return lerpf(0.026, 0.004, t * t) * K, n, 3, 0.0, -0.6]
	for nome: String in forme:
		var mi: MeshInstance3D = r.get_node(nome)
		mi.mesh = _forgia(mi.transform.affine_inverse(), forme[nome])
		mi.material_override = m
	_salva(r, RampinoUncino.SCENA)
	var dente: Mesh = (r.get_node("Dente0") as MeshInstance3D).mesh
	var d: Node3D = (load(DENTE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	var tasca: MeshInstance3D = d.get_node("Uncino/DenteTasca")
	tasca.mesh = dente
	var mt := m.duplicate() as StandardMaterial3D      # e' quello rimasto in tasca: un filo piu' chiaro, si deve seguire
	mt.albedo_color = Color(1.35, 1.35, 1.4)
	mt.emission = Color(0.07, 0.08, 0.11)
	tasca.material_override = mt
	_salva(d, DENTE)
	quit()


func _salva(n: Node, dove: String) -> void:
	var ps := PackedScene.new()
	ps.pack(n)
	print("RAMPINO ", dove, " ", error_string(ResourceSaver.save(ps, dove)))


## un quadro di ferro con gli spigoli battuti, steso lungo una curva: facce piatte, una diversa dall'altra.
## f = [curva, mezza larghezza, fuori dal piano della curva, tratti, giri di torsione (radianti), ruggine (-1: punta consumata)]
func _forgia(inv: Transform3D, f: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tratti: int = f[3]
	var anelli := []
	for i in tratti + 1:
		var t := float(i) / tratti
		var p: Vector3 = f[0].call(t)
		var dir: Vector3 = ((f[0].call(minf(t + 0.02, 1.0)) as Vector3) - (f[0].call(maxf(t - 0.02, 0.0)) as Vector3)).normalized()
		var n: Vector3 = (f[2] as Vector3 - dir * dir.dot(f[2])).normalized()
		var l := dir.cross(n)
		var b: float = f[1].call(t)
		var giro: float = float(f[4]) * smoothstep(0.15, 0.78, t)
		var a := []
		for q in 8:
			var ang := (floorf(q / 2.0) + 0.5) * PI * 0.5 + (-0.6 if q % 2 == 0 else 0.6) + giro      # quattro facce larghe e quattro spigoli smussati
			var rr := b * 1.12 * (1.0 if i == 0 or i == tratti else rng.randf_range(0.93, 1.06))
			a.append(p + (n * cos(ang) + l * sin(ang)) * rr)
		anelli.append(a)
	for i in tratti:
		var t := (i + 0.5) / tratti
		for q in 8:
			var q2 := (q + 1) % 8
			var c := FERRO.lerp(RUGGINE, clampf(float(f[5]) * rng.randf_range(0.2, 1.5), 0.0, 0.85)) if f[5] > 0.0 else FERRO.lerp(CONSUMATO, clampf(t * -float(f[5]) * 1.2, 0.0, 1.0))
			c = c * (rng.randf_range(0.86, 1.08) if q % 2 == 1 else rng.randf_range(1.1, 1.3))      # gli spigoli prendono piu' luce
			_faccia(st, inv, [anelli[i][q], anelli[i][q2], anelli[i + 1][q2], anelli[i + 1][q]], c)
	for capo in [0, tratti]:
		var a: Array = anelli[capo]
		for q in range(1, 7):
			_tri(st, inv, [a[0], a[q + 1], a[q]] if capo == 0 else [a[0], a[q], a[q + 1]], FERRO * 0.8)
	return st.commit()


func _faccia(st: SurfaceTool, inv: Transform3D, p: Array, c: Color) -> void:
	_tri(st, inv, [p[0], p[1], p[2]], c)
	_tri(st, inv, [p[0], p[2], p[3]], c)


func _tri(st: SurfaceTool, inv: Transform3D, p: Array, c: Color) -> void:
	var a: Vector3 = inv * (p[0] as Vector3)
	var b: Vector3 = inv * (p[1] as Vector3)
	var d: Vector3 = inv * (p[2] as Vector3)
	var n := (b - a).cross(d - a).normalized()
	c.a = 1.0
	for v: Vector3 in [a, d, b]:      # Godot: senso orario visto da fuori
		st.set_normal(n)
		st.set_color(c)
		st.add_vertex(v)
