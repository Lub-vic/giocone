@tool
extends Node3D
## La stanza del tavolo (VR), modificabile nell'editor: scenes/vr/stanza.tscn, in metri, centro del tavolo nell'origine.
##  - Luci/*: OmniLight3D usate solo come segnaposto (posto, colore, energia, portata): la luce la calcola shaders/vr_stanza.gdshader.
##    Colore ed energia si cambiano liberamente; se si sposta una luce o un mobile le ombre si ricuociono con
##    Godot --path . --script res://scripts/vr_stanza_costruisci.gd -- --ombre
##  - Posti/*: dove sta il cartellone col titolo, coi menu, l'interfaccia di gioco e lo schermo delle cutscene;
##  - Tavolo/Coperchio: chiude la vasca quando non c'e' un mondo da mostrare.

@export var mezza_vasca := Vector2(0.85, 0.55)      # mezze misure dell'apertura in cui entra il mondo
@export var alto_tavolo := 0.80

var _mats: Array = []
var _t := 0.0


func _ready() -> void:
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var m := mi.material_override as ShaderMaterial
		if m != null and m.shader != null and m.shader.resource_path.ends_with("vr_stanza.gdshader") and not _mats.has(m):
			_mats.append(m)


func _process(dt: float) -> void:
	_t += dt
	var pos := PackedVector4Array()
	var col := PackedVector3Array()
	for l: OmniLight3D in $Luci.get_children():
		if pos.size() >= 8:
			break
		var p := l.position
		var k := l.light_energy
		if l.name.begins_with("Tv"):
			k *= 0.85 + 0.15 * sin(floor(_t * 14.0) * 2.4)
		elif not l.name.begins_with("Luna"):      # le fiamme respirano appena
			var a := 0.05 if l.name.begins_with("Camino") else 0.03
			k *= 1.0 + sin(_t * 6.0 + p.x * 5.0) * a + sin(_t * 15.3 + p.z * 9.0) * a * 0.7
		pos.append(Vector4(p.x, p.y, p.z, l.omni_range))
		col.append(Vector3(l.light_color.r, l.light_color.g, l.light_color.b) * k)
	while pos.size() < 8:
		pos.append(Vector4.ZERO)
		col.append(Vector3.ZERO)
	for m: ShaderMaterial in _mats:
		m.set_shader_parameter("luci", pos)
		m.set_shader_parameter("luci_col", col)
	var pend := get_node_or_null("Arredi/Pendola/Pendolo") as Node3D
	if pend != null:
		pend.rotation.z = sin(_t * PI) * 0.09
