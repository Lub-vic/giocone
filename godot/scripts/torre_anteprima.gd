@tool
extends MeshInstance3D
## Il campanile alto nell'editor (scena dell'arrivo): costruito all'apertura con la stessa funzione del mondo, mai salvato.
## Si modifica la torre della scalata (scenes/torre/scenario.tscn).


func _ready() -> void:
	var b := W3DBuilder.new()
	W3DLandmarks._torre(b, Vector2(-4.5, -4.5), [], [])
	mesh = b.mesh()
	var mt := StandardMaterial3D.new()
	mt.vertex_color_use_as_albedo = true
	mt.roughness = 1.0
	material_override = mt
