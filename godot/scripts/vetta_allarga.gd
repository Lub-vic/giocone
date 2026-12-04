extends SceneTree
## Allarga il tetto della vetta (4 dic): le colonne della cella campanaria (larga 1,35) sporgevano oltre il bordo, sul
## vuoto. Pavimento, parapetto e fusto si allargano in x come la cella e arretrano sul retro fin sotto le colonne; il
## bordo davanti resta dov'era. L'area dove si muove Kilgore (regole: x fra -104 e 104) non cambia.
## Una volta sola: poi si regola nell'editor di Godot (transform dei nodi Pavimento, Parapetto, Fusto).
## Uso: Godot --headless --path godot --script res://scripts/vetta_allarga.gd

const SCENE := "res://scenes/vetta/scenario.tscn"
const WIDE := 1.38               # in x: il parapetto finisce oltre le colonne (fino a 148)
const FRONT := 95.0              # il bordo davanti resta qui
const BACK := -89.0              # il bordo dietro, che va portato oltre le colonne (fino a -101)
const NEW_BACK := -107.0


func _init() -> void:
	var scene: Node3D = (load(SCENE) as PackedScene).instantiate()
	var deep := (FRONT - NEW_BACK) / (FRONT - BACK)
	var xf := Transform3D(Basis.from_scale(Vector3(WIDE, 1.0, deep)), Vector3(0.0, 0.0, FRONT - FRONT * deep) * ClimbSet.V)
	for name: String in ["Pavimento", "Parapetto", "Fusto"]:
		(scene.get_node(name) as Node3D).transform = xf
	if scene.has_node("Basamenti"):      # la prova di prima, non voluta: via
		var old := scene.get_node("Basamenti")
		scene.remove_child(old)
		old.free()
	var out := PackedScene.new()
	var err := out.pack(scene)
	if err == OK:
		err = ResourceSaver.save(out, SCENE)
	print("VETTA: tetto allargato ", "salvato" if err == OK else "errore %d" % err)
	scene.free()
	quit(0)
