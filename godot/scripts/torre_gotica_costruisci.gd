extends SceneTree
## Costruisce la torre gotica della scalata (TorreGotica) in scenes/torre/. ATTENZIONE: sovrascrive gotico.scn (binario: in testo pesava 22 MB) e torcia_gotica.tscn.
##   Godot --headless --path godot --script res://scripts/torre_gotica_costruisci.gd


func _init() -> void:
	var vecchia := (load("res://scenes/torre/scenario.tscn") as PackedScene).instantiate()
	var fin: Array = []
	for m: Node in vecchia.get_node("FinestreAccese").get_children():
		fin.append((m as Node3D).position)
	vecchia.free()
	var g := TorreGotica.campanile(fin)
	var root := Node3D.new()
	root.name = "TorreGotica"
	var gruppi := {"Muri": ["muri"], "Pietre": ["pietra", "ferro", "cera", "vetri"], "Edera": ["stoffa"], "Legni": ["legno"]}
	for nome: String in gruppi:
		var pezzi := {}      # a riquadri: facciata e fascia di quota, cosi' si disegna solo cio' che si vede
		for q: Array in TorreGotica.MATERIE:
			if not q[0] in gruppi[nome]:
				continue
			var f: RefCounted = g.get(q[0])
			for i in range(0, f.v.size(), 3):
				var ce: Vector3 = (f.v[i] + f.v[i + 1] + f.v[i + 2]) / 3.0
				var fa := (0 if ce.z > 0.0 else 2) if absf(ce.z) >= absf(ce.x) else (1 if ce.x > 0.0 else 3)
				var k := "%s_%d_%d" % [nome, fa, int(floorf((ce.y / TorreGotica.V + 60.0) / 62.0))]
				if not pezzi.has(k):
					pezzi[k] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedFloat32Array()]
				_versa(pezzi[k], f, i, q)
		var no := Node3D.new()
		no.name = nome
		root.add_child(no)
		no.owner = root
		var chiavi := pezzi.keys()
		chiavi.sort()
		var tot := 0
		for k: String in chiavi:
			var mi := _mesh(pezzi[k], k)
			no.add_child(mi)
			mi.owner = root
			tot += pezzi[k][0].size()
		print("TORRE ", nome, " vertici ", tot, " mesh ", chiavi.size())
	_salva(root, "gotico")
	var t := TorreGotica.new()
	t.r.seed = 7
	var tr := Node3D.new()
	tr.name = "Torcia"
	for nome: String in ["Torcia", "Fuoco"]:
		if nome == "Torcia":
			t.torcia()
		else:
			for q: Array in TorreGotica.MATERIE:
				var x: RefCounted = t.get(q[0])
				x.v = PackedVector3Array()
				x.n = PackedVector3Array()
				x.c = PackedColorArray()
				x.tg = PackedFloat32Array()
			t.fuoco()
		var a := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedFloat32Array()]
		for q: Array in TorreGotica.MATERIE:
			for i in range(0, t.get(q[0]).v.size(), 3):
				_versa(a, t.get(q[0]), i, q)
		var mi := _mesh(a, nome)
		tr.add_child(mi)
		mi.owner = tr
	_salva(tr, "torcia_gotica")
	quit()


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
	mi.set_meta("mat", "wood")      # materiale vivo: lo mette ClimbSet
	return mi


func _salva(n: Node3D, nome: String) -> void:
	var ps := PackedScene.new()
	ps.pack(n)
	print("TORRE %s err=%d" % [nome, ResourceSaver.save(ps, "res://scenes/torre/%s.%s" % [nome, "scn" if nome == "gotico" else "tscn"], ResourceSaver.FLAG_COMPRESS)])
	n.free()
