class_name ChaseModels
extends RefCounted
## Gli oggetti dell'inseguimento sono scene di Godot in scenes/inseguimento/ (dal 4 dic; si modificano nell'editor):
## il travestimento del Carro d'Argento (un nodo per pezzo, al suo posto sul carro), la catapulta (Telaio + Braccio,
## il braccio gira attorno al suo perno), il masso e la barricata. Misure in celle; il carro guarda verso +Z.
## Qui si leggono le forme e le posizioni dei pezzi.

const DIR := "res://scenes/inseguimento/%s.tscn"

## i pezzi nell'ordine in cui si staccano: l'ultimo (la prua) cade solo all'arrivo
const PIECES := ["poppa", "ruote_sx", "fianco_dx", "occhio_dx", "tetto", "ruote_dx", "fianco_sx", "cofano", "occhio_sx", "prua"]

static var _scenes := {}      # scena -> {nodo: [forma, posizione]}


## la scena letta una volta sola: si tengono forme e posizioni, non i nodi (fuori dall'albero nessuno li liberava e l'exe
## andava in crash chiudendosi)
static func _part(scene: String, node: String) -> Array:
	if not _scenes.has(scene):
		var root := (load(DIR % scene) as PackedScene).instantiate()
		var parti := {}
		for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			parti[str(mi.name)] = [mi.mesh, mi.transform]
		root.free()
		_scenes[scene] = parti
	return _scenes[scene][node]


## dove sta ogni pezzo sul carro (posizione, giro e misura del nodo nella scena): cadendo ruota su se stesso
static func piece_xf(name: String) -> Transform3D:
	return _part("travestimento", name)[1]


static func piece(name: String) -> Mesh:
	return _part("travestimento", name)[0]


static func catapult_frame() -> Mesh:
	return _part("catapulta", "Telaio")[0]


static func catapult_arm() -> Mesh:
	return _part("catapulta", "Braccio")[0]


## il perno del braccio sul telaio
static func catapult_arm_xf() -> Transform3D:
	return _part("catapulta", "Braccio")[1]


static func boulder() -> Mesh:
	return _part("masso", "Forma")[0]


static func barricade() -> Mesh:
	return _part("barricata", "Forma")[0]
