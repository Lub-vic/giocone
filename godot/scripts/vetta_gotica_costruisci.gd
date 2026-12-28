extends SceneTree
## Costruisce la vetta gotica (VettaGotica) in scenes/vetta/gotico.scn. ATTENZIONE: la sovrascrive.
##   Godot --headless --path godot --script res://scripts/vetta_gotica_costruisci.gd

const V := ClimbSet.V


func _init() -> void:
	var g := VettaGotica.vetta()
	var base := Node3D.new()
	base.name = "VettaGotica"
	for gruppo: Array in [["Pietre", ["muri", "pietra", "tetto"]], ["Legni", ["legno", "ferro"]], ["Edera", ["stoffa"]], ["Lumi", ["cera", "vetri"]]]:
		var a := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedFloat32Array()]
		for q: Array in TorreGotica.MATERIE:
			if q[0] in gruppo[1]:
				for i in range(0, g.get(q[0]).v.size(), 3):
					_versa(a, g.get(q[0]), i, q)
		_metti(base, _mesh(a, gruppo[0]), base)
		print("VETTA ", gruppo[0], " vertici ", a[0].size())
	_bosco(base)
	var ps := PackedScene.new()
	ps.pack(base)
	print("VETTA err=%d" % ResourceSaver.save(ps, "res://scenes/vetta/gotico.scn", ResourceSaver.FLAG_COMPRESS))
	base.free()
	quit()


func _metti(sotto: Node, n: Node, base: Node) -> void:
	sotto.add_child(n)
	n.owner = base


## il terreno e il villaggio lontano sono quelli di sempre; gli alberi sono nuovi
func _bosco(base: Node3D) -> void:
	var vecchio := (load("res://scenes/vetta/scenario.tscn") as PackedScene).instantiate()
	var lon := vecchio.get_node("Bosco/Lontano") as MeshInstance3D
	var ar := lon.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = ar[Mesh.ARRAY_COLOR]
	var nv := PackedVector3Array()
	var nc := PackedColorArray()
	for i in range(0, v.size(), 3):
		var bb := AABB(v[i], Vector3.ZERO).expand(v[i + 1]).expand(v[i + 2])
		var ce := bb.get_center() / V
		var paese := ce.x > 155.0 and ce.x < 385.0 and ce.z > -665.0 and ce.z < -475.0
		if maxf(bb.size.x, bb.size.z) > 90.0 * V or paese:
			for k in 3:
				nv.append(v[i + k])
				nc.append(c[i + k])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = nv
	a[Mesh.ARRAY_COLOR] = nc
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var bosco := Node3D.new()
	bosco.name = "Bosco"
	_metti(base, bosco, base)
	var terra := MeshInstance3D.new()
	terra.name = "Terreno"
	terra.mesh = me
	terra.material_override = lon.material_override.duplicate()
	_metti(bosco, terra, base)
	var rn := RandomNumberGenerator.new()
	rn.seed = 77
	var no := FastNoiseLite.new()
	no.seed = 5
	no.frequency = 0.004
	var posti := [[], [], []]
	var tinte := [[], [], []]
	for i in 5200:
		var x := rn.randf_range(-1300.0, 1300.0)
		var z := rn.randf_range(-1450.0, 60.0)
		if absf(x) < 200.0 and z > -170.0 or no.get_noise_2d(x, z) < -0.16:
			continue
		if x > 140.0 and x < 400.0 and z > -680.0 and z < -440.0:
			continue
		if rn.randf() > remap(clampf(-z, 0.0, 1450.0), 0.0, 1450.0, 0.75, 0.42):
			continue
		var tipo := 2 if rn.randf() < 0.07 else (1 if rn.randf() < 0.35 else 0)
		var h := rn.randf_range(46.0, 84.0) * (1.0 if tipo < 2 else 0.8)
		posti[tipo].append(Transform3D(Basis.from_euler(Vector3(rn.randf_range(-0.04, 0.04), rn.randf() * TAU, rn.randf_range(-0.04, 0.04))).scaled(Vector3.ONE * h * V), Vector3(x, -308.0, z) * V))
		tinte[tipo].append(Color.WHITE * rn.randf_range(0.86, 1.15))
	for tipo in 3:
		# le posizioni stanno nella meta "posti" (senza finestra il motore non salva quelle di un MultiMesh): le monta ClimbSummitSet
		var buf := PackedFloat32Array()
		for i in posti[tipo].size():
			var t: Transform3D = posti[tipo][i]
			var c1: Color = tinte[tipo][i]
			for k in 3:
				buf.append_array([t.basis.x[k], t.basis.y[k], t.basis.z[k], t.origin[k]])
			buf.append_array([c1.r, c1.g, c1.b, 1.0])
		var mi := MeshInstance3D.new()
		mi.name = ["Abeti", "AbetiMagri", "Secchi"][tipo]
		mi.mesh = VettaGotica.albero(tipo, rn)
		mi.material_override = terra.material_override
		mi.set_meta("posti", buf)
		_metti(bosco, mi, base)
		print("VETTA %s %d da %d triangoli" % [mi.name, posti[tipo].size(), mi.mesh.get_faces().size() / 3])
	vecchio.free()


func _versa(a: Array, f: RefCounted, i: int, q: Array) -> void:
	for k in range(i, i + 3):
		a[0].append(f.v[k])
		a[1].append(f.n[k])
		var c: Color = f.c[k]
		a[2].append(Color(c.r * q[2], c.g * q[2], c.b * q[2], 1.0) if c.a > 0.93 or not q[0] in ["cera", "vetri"] else c)
		var leg: bool = q[1] == 9.0
		for z in 3:
			a[3].append(f.tg[k * 4 + z] if leg else 0.0)
		a[3].append(10.0 if leg else q[1])


func _mesh(d: Array, nome: String) -> MeshInstance3D:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = d[0]
	a[Mesh.ARRAY_NORMAL] = d[1]
	a[Mesh.ARRAY_COLOR] = d[2]
	a[Mesh.ARRAY_CUSTOM0] = d[3]
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = me
	mi.set_meta("mat", "wood")      # materiale vivo: lo mette ClimbSummitSet
	return mi
