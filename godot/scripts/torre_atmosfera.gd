@tool
extends Node3D
## L'aria dell'arrivo al campanile alto (scenes/torre/arrivo.tscn): nubi che girano attorno alla vetta, foschia ai piedi,
## un lume freddo in alto e la pellicola sporca sullo schermo. Si costruisce all'apertura, non si salva nella scena:
## i valori qui sotto si ritoccano nell'ispettore.

@export var nubi := 26
@export var nubi_quota := Vector2(22.0, 36.0)
@export var nubi_colore := Color(0.17, 0.19, 0.27)
@export var foschie := 14
@export var foschia_colore := Color(0.2, 0.22, 0.3)
@export var sporco := true

var _pezzi: Array = []      # [nodo, angolo, raggio, quota, velocita]
var _t := 0.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var forme: Array = [_macchia(3), _macchia(11), _macchia(29)]
	for i in nubi:
		var q := _banco(forme[i % 3], Vector2(rng.randf_range(8.0, 15.0), rng.randf_range(3.5, 7.0)),
				Color(nubi_colore, rng.randf_range(0.55, 0.9)), 2.0, 9.0)
		_pezzi.append([q, TAU * i / nubi + rng.randf(), rng.randf_range(4.5, 8.0), rng.randf_range(nubi_quota.x, nubi_quota.y),
				rng.randf_range(0.02, 0.06)])
	for i in foschie:
		var q := _banco(forme[i % 3], Vector2(rng.randf_range(7.0, 13.0), rng.randf_range(1.6, 3.2)),
				Color(foschia_colore, rng.randf_range(0.2, 0.4)), 3.0, 8.0)
		_pezzi.append([q, TAU * i / foschie + rng.randf(), rng.randf_range(7.0, 15.0), rng.randf_range(0.3, 1.2),
				rng.randf_range(0.01, 0.04) * (1.0 if i % 2 == 0 else -1.0)])
	var lume := OmniLight3D.new()
	lume.light_color = Color(0.45, 0.56, 0.85)
	lume.light_energy = 3.0
	lume.omni_range = 30.0
	lume.position = Vector3(7.0, 25.0, 12.0)
	add_child(lume)
	var schermo := get_node_or_null("../Schermo")
	if sporco and schermo != null and not Engine.is_editor_hint():
		var r := ColorRect.new()
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/torre_sporco.gdshader")
		r.material = m
		schermo.add_child.call_deferred(r)
		schermo.move_child.call_deferred(r, 0)      # sotto il lampo e il nero
	_muovi()


func _process(dt: float) -> void:
	_t += dt
	_muovi()


func _muovi() -> void:
	for p: Array in _pezzi:
		var a: float = p[1] + _t * float(p[4])
		(p[0] as Node3D).position = Vector3(cos(a) * float(p[2]), float(p[3]), sin(a) * float(p[2]))


## una macchia morbida e irregolare
func _macchia(seme: int) -> ImageTexture:
	var rumore := FastNoiseLite.new()
	rumore.seed = seme
	rumore.frequency = 0.05
	var img := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			var d := Vector2(x - 47.5, y - 47.5).length() / 47.5
			var n := rumore.get_noise_2d(x, y * 1.7) * 0.5 + 0.5
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * clampf(n * 2.0 - 0.4, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


## un banco girato verso la camera; sparisce da vicino, cosi non taglia a fette quello che sta davanti
func _banco(t: Texture2D, misura: Vector2, colore: Color, vicino: float, lontano: float) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = t
	m.albedo_color = colore
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.disable_receive_shadows = true
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = 1.6
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = vicino
	m.distance_fade_max_distance = lontano
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = misura
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi
