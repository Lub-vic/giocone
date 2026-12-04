@tool
extends Node3D
## Solo nell'editor di Godot: mostra la vetta del campanile (pilastri, trave, tetto) attorno a Gigowatt, per vedere le
## pose delle braccia al loro posto mentre si modificano le mosse nella timeline. Non si salva nella scena (nessun
## proprietario) e nel gioco si toglie da solo.

const VETTA := "res://scenes/vetta/scenario.tscn"


func _ready() -> void:
	if not Engine.is_editor_hint():
		queue_free()
		return
	if ResourceLoader.exists(VETTA):
		add_child((load(VETTA) as PackedScene).instantiate())
