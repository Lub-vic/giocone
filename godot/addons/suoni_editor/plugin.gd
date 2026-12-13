@tool
extends EditorPlugin

var pannello: Control


func _enter_tree() -> void:
	pannello = preload("res://addons/suoni_editor/pannello.gd").new()
	pannello.name = "Suoni"
	add_control_to_dock(DOCK_SLOT_RIGHT_BL, pannello)


func _exit_tree() -> void:
	if pannello != null:
		remove_control_from_docks(pannello)
		pannello.queue_free()
		pannello = null
