extends SceneTree
## Costruisce UNA VOLTA gli oggetti dell'inseguimento in scenes/inseguimento/ (4 dic): il travestimento del Carro
## d'Argento (un nodo per pezzo, nella posizione in cui sta sul carro), la catapulta (Telaio + Braccio sul perno),
## il masso e la barricata. Da qui in poi si modificano nell'editor di Godot; ChaseModels li legge da li'.
## Va lanciato PRIMA di togliere la costruzione da chase_models.gd (usa le sue funzioni di allora). Non sovrascrive.
## Uso: Godot --headless --path godot --script res://scripts/inseguimento_costruisci.gd

const DIR := "res://scenes/inseguimento/"


func _init() -> void:
	var dress := Node3D.new()
	dress.name = "Travestimento"
	for name: String in ChaseModels.PIECES:
		_piece(dress, name, ChaseModels.piece(name)).position = ChaseModels.piece_center(name)
	_save(dress, "travestimento")
	var cata := Node3D.new()
	cata.name = "Catapulta"
	_piece(cata, "Telaio", ChaseModels.catapult_frame())
	_piece(cata, "Braccio", ChaseModels.catapult_arm()).position = Vector3(0, 1.82, 0.2)
	_save(cata, "catapulta")
	var rock := Node3D.new()
	rock.name = "Masso"
	_piece(rock, "Forma", ChaseModels.boulder())
	_save(rock, "masso")
	var block := Node3D.new()
	block.name = "Barricata"
	_piece(block, "Forma", ChaseModels.barricade())
	_save(block, "barricata")
	quit(0)


func _piece(parent: Node3D, name: String, mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.set_meta("mat", "prop")
	parent.add_child(mi)
	return mi


func _save(n: Node3D, file: String) -> void:
	print("INSEGUIMENTO ", SceneBake.save(n, DIR + file + ".tscn"))
	n.free()
