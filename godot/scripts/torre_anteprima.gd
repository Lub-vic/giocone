@tool
extends MeshInstance3D
## Il campanile alto nell'editor (scena dell'arrivo): costruito all'apertura con la stessa funzione del mondo, mai salvato.
## Si modifica la torre della scalata (scenes/torre/scenario.tscn).


func _ready() -> void:
	var b := W3DBuilder.new()
	W3DLandmarks._torre(b, Vector2(-4.5, -4.5), [], [])
	mesh = b.mesh()
	var mt := ShaderMaterial.new()
	mt.shader = load("res://shaders/torre_anteprima.gdshader")
	material_override = mt
