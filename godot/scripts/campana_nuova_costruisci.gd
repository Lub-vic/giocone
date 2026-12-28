extends SceneTree
## La torre della Campana dei Condannati e il suo bosco nella grafica nuova: scenes/campana/mesh/torre_gotica.res e
## bosco_gotico.res, al posto di quelli di sempre (CampanaCine.veste). Alberi e pietre stanno negli stessi punti. SOVRASCRIVE.
##   Godot --headless --path godot --script res://scripts/campana_nuova_costruisci.gd [-- torre]

const DIR := "res://scenes/campana/mesh/"
const C := Vector2(296, 496)
const VERSO := Vector2(-0.85280085, 0.52223635)


func _init() -> void:
	await process_frame
	var pezzi := RovineGotiche.rovina("torre_della_campana", 77)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var mt := PackedFloat32Array()
	for nome: String in pezzi:
		var b: RefCounted = pezzi[nome][0]
		var w: float = pezzi[nome][1]
		for i in (b.v as PackedVector3Array).size():
			v.append(b.v[i] + Vector3(C.x, 0, C.y))
			n.append(b.n[i])
			c.append(b.c[i])
			for z in 3:
				mt.append(b.tg[i * 4 + z] if w == 9.0 else 0.0)
			mt.append(10.0 if w == 9.0 else w)
	_salva("torre_gotica", v, n, c, mt)
	if not "torre" in OS.get_cmdline_user_args():
		_bosco()
	quit()


func _bosco() -> void:
	OggettiScene.prepara()
	RovineVere.nuova = true
	var cu = load("res://scripts/campana_build/cuoci.gd").new()
	var q: Array = cu._bosco(C, VERSO, false)
	print("CAMPANA bosco vertici ", (q[0] as Mesh).surface_get_array_len(0), " ingombri ", (q[1] as Array).size())
	ResourceSaver.save(q[0], DIR + "bosco_gotico.res", ResourceSaver.FLAG_COMPRESS)


func _salva(nome: String, v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, mt: PackedFloat32Array) -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_CUSTOM0] = mt
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	print("CAMPANA %s vertici %d err=%d" % [nome, v.size(), ResourceSaver.save(me, DIR + nome + ".res", ResourceSaver.FLAG_COMPRESS)])
