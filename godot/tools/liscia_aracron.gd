extends SceneTree
## Prepara le forme lisciate del Barone Aracron (assets/boss/aracron_liscio): da rilanciare se cambia gargoyle_lowpoly.glb.
## godot --headless --path . -s tools/liscia_aracron.gd


func _init() -> void:
	var cel = load("res://scripts/cel_colossi.gd")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cel.ARACRON))
	var f: Node = (load("res://assets/boss/gargoyle_lowpoly.glb") as PackedScene).instantiate()
	var t0 := Time.get_ticks_msec()
	for mi: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false):
		var me: ArrayMesh = cel.liscia(mi.mesh, 3)
		for s in me.get_surface_count():
			me.surface_set_material(s, null)
		var e := ResourceSaver.save(me, cel.ARACRON + String(mi.name) + ".res", ResourceSaver.FLAG_COMPRESS)
		print("LISCIA ", mi.name, " esito=", e)
	print("LISCIA tempo ", Time.get_ticks_msec() - t0, " ms")
	f.free()
	quit()
