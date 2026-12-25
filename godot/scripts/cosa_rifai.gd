extends SceneTree
## Rifa' SOLO la carne della Cosa (assets/boss/cosa_pezzi.res) col modello di cosa_carne.gd: scena, ossa e mosse restano
## come sono. Prima controlla che le ossa del modello siano le stesse di cosa.tscn: se no si ferma.
## Uso: godot --headless --path godot --script res://scripts/cosa_rifai.gd

func _initialize() -> void:
	var s := CosaCarne.crea()
	var c: Node = (load("res://scenes/cosa/cosa.tscn") as PackedScene).instantiate()
	var sk := c.find_child("Scheletro", true, false) as Skeleton3D
	var peggio := 0.0
	for i in s.base.ossa.size():
		var o: Array = s.base.ossa[i]
		if sk.get_bone_name(i) != o[0]:
			peggio = INF
			break
		peggio = maxf(peggio, sk.get_bone_global_rest(i).origin.distance_to(o[2]))
	c.free()
	if s.base.ossa.size() != sk_ossa(s) or peggio > 0.001:
		print("COSA RIFAI: le ossa non coincidono (scarto ", peggio, "), non salvo niente")
		quit(1)
		return
	if OS.get_cmdline_user_args().has("--prova"):      # solo il conto, senza salvare
		print("COSA RIFAI prova: triangoli ", s._v.size() / 3, ", scarto ossa ", peggio)
		quit()
		return
	var err := ResourceSaver.save(prepara(s), "res://assets/boss/cosa_pezzi.res")
	print("COSA RIFAI: triangoli ", s._v.size() / 3, ", scarto ossa ", peggio, ", err ", err)
	quit()


static func sk_ossa(s: CosaCarne) -> int:
	return s.ix.size()


static func prepara(s: CosaCarne) -> ArrayMesh:
	var m := s.mesh()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.surface_set_material(0, mat)
	return m
