class_name ChaseModels
extends RefCounted
## Gli oggetti dell'inseguimento sono scene di Godot in scenes/inseguimento/ (dal 4 dic; si modificano nell'editor):
## il travestimento del Carro d'Argento (un nodo per pezzo, al suo posto sul carro), la catapulta (Telaio + Braccio,
## il braccio gira attorno al suo perno), il masso e la barricata. Misure in celle; il carro guarda verso +Z.
## Qui si leggono le forme e le posizioni dei pezzi.

const DIR := "res://scenes/inseguimento/%s.tscn"

## i pezzi nell'ordine in cui si staccano: l'ultimo (la prua) cade solo all'arrivo
const PIECES := ["poppa", "ruote_sx", "fianco_dx", "occhio_dx", "tetto", "ruote_dx", "fianco_sx", "cofano", "occhio_sx", "prua"]

static var _scenes := {}


## la scena letta una volta sola e tenuta da parte (non e' nell'albero: se ne prendono forme e posizioni)
static func _part(scene: String, node: String) -> MeshInstance3D:
	if not _scenes.has(scene):
		_scenes[scene] = (load(DIR % scene) as PackedScene).instantiate()
	return (_scenes[scene] as Node).get_node(node) as MeshInstance3D


## dove sta ogni pezzo sul carro (posizione, giro e misura del nodo nella scena): cadendo ruota su se stesso
static func piece_xf(name: String) -> Transform3D:
	return _part("travestimento", name).transform


static func piece(name: String) -> Mesh:
	return _part("travestimento", name).mesh


static func catapult_frame() -> Mesh:
	return _part("catapulta", "Telaio").mesh


static func catapult_arm() -> Mesh:
	return _part("catapulta", "Braccio").mesh


## il perno del braccio sul telaio
static func catapult_arm_xf() -> Transform3D:
	return _part("catapulta", "Braccio").transform


static func boulder() -> Mesh:
	return _part("masso", "Forma").mesh


static func barricade() -> Mesh:
	return _part("barricata", "Forma").mesh
