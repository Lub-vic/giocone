class_name SceneBake
extends RefCounted
## IL PASSAGGIO ALLE SCENE DI GODOT: la parte ferma di uno scenario, costruita dal codice, si salva una volta come scena
## (.tscn) e da li' in poi il gioco la legge da quel file, che si modifica nell'editor di Godot. Poi il codice che la
## costruiva si cancella. Ogni MeshInstance con la meta "mat" prende nel gioco il materiale vivo corrispondente
## (luci, lampi, contorno); nel file ha una copia semplice a colori dei vertici, che l'editor sa mostrare.


## salva "fixed" (e i suoi figli) in "path". Non scrive mai sopra una scena che c'e' gia': potrebbe essere stata modificata
static func save(fixed: Node, path: String) -> String:
	if ResourceLoader.exists(path):
		return "la scena c'e' gia': non la sovrascrivo (%s)" % path
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var copy := fixed.duplicate()
	_for_editor(copy, copy)
	var packed := PackedScene.new()
	var err := packed.pack(copy)
	if err == OK:
		err = ResourceSaver.save(packed, path)
	copy.free()
	return "salvata %s" % path if err == OK else "errore %d" % err


static func _for_editor(n: Node, owner_: Node) -> void:
	if n != owner_:
		n.owner = owner_
	if n is MeshInstance3D and n.has_meta("mat"):
		var preview := StandardMaterial3D.new()
		preview.vertex_color_use_as_albedo = true
		preview.roughness = 1.0
		(n as MeshInstance3D).material_override = preview
	for child in n.get_children():
		_for_editor(child, owner_)


## nel gioco: ogni pezzo segnato prende il materiale vivo ("mat" -> materiale)
static func live_materials(root: Node, by_key: Dictionary) -> void:
	if root is MeshInstance3D and root.has_meta("mat") and by_key.has(str(root.get_meta("mat"))):
		(root as MeshInstance3D).material_override = by_key[str(root.get_meta("mat"))]
	for child in root.get_children():
		live_materials(child, by_key)
