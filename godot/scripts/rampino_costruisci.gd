extends SceneTree
## crea scenes/rampino/cutscene.tscn (rilanciarlo cancella i ritocchi fatti in Godot)
## coordinate: attorno al centro del fienile, col timpano verso +z

const GIU := Vector3(0, 0, 6.0)          # dove Kilgore cade in ginocchio
const TETTO := Vector3(0, 5.45, 3.4)     # il colmo, sul timpano
const PUNTA := Vector3(0.25, 1.75, 5.1)  # dove l'uncino arriva davanti alla camera
const ARIA := Vector3(0.0, 2.6, 6.2)

var radice: Node3D
var anim := Animation.new()


func _initialize() -> void:
	_run.call_deferred()


func _metti(n: Node, padre: Node, nome: String) -> Node:
	n.name = nome
	padre.add_child(n)
	n.owner = radice
	return n


func _gruppo(nome: String) -> Node3D:
	return _metti(Node3D.new(), radice, nome)


func _figura(tipo: String, padre: Node, nome: String, p: Vector3, guarda: Vector3, k := 0.85) -> Node3D:
	var n: Node3D = (load("res://scenes/personaggi/%s.tscn" % tipo) as PackedScene).instantiate()
	_metti(n, padre, nome)
	n.scale = Vector3.ONE * k
	n.position = p
	n.rotation.y = atan2(guarda.x - p.x, guarda.z - p.z)
	return n


## chiavi [[tempo, valore], ...]; con "scatto" il valore salta senza passaggi intermedi
func _traccia(percorso: String, chiavi: Array, scatto := false) -> void:
	var t := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(t, NodePath(percorso))
	anim.value_track_set_update_mode(t, Animation.UPDATE_DISCRETE if scatto else Animation.UPDATE_CONTINUOUS)
	for k: Array in chiavi:
		anim.track_insert_key(t, k[0], k[1])


func _luce(padre: Node, nome: String, p: Vector3, col: Color, forza: float, raggio: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = forza
	l.omni_range = raggio
	_metti(l, padre, nome)
	l.position = p


func _luna(nome: String, occhio: Vector3, dietro: Vector3, raggio: float) -> void:
	var s := SphereMesh.new()
	s.radius = raggio
	s.height = raggio * 2.0
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = Color(0.72, 0.78, 0.9)
	mt.disable_fog = true
	var mi := MeshInstance3D.new()
	mi.mesh = s
	mi.material_override = mt
	_metti(mi, radice, nome)
	mi.position = occhio + (dietro - occhio).normalized() * 32.0


## l'uncino a tre denti, con la punta verso +Y
func _uncino() -> void:
	var n := _gruppo("Uncino")
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.62, 0.68, 0.82)
	mt.metallic = 0.6
	mt.emission_enabled = true
	mt.emission = Color(0.09, 0.11, 0.16)
	var asta := func(nome: String, a: Vector3, b: Vector3, r: float):
		var c := CylinderMesh.new()
		c.top_radius = r
		c.bottom_radius = r
		c.height = a.distance_to(b)
		c.radial_segments = 6
		var mi := MeshInstance3D.new()
		mi.mesh = c
		mi.material_override = mt
		_metti(mi, n, nome)
		var y := (b - a).normalized()
		var x := y.cross(Vector3.FORWARD).normalized()
		mi.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)
	asta.call("Fusto", Vector3(0, -0.05, 0), Vector3(0, 0.3, 0), 0.035)
	for i in 3:
		var d := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 3.0)
		var gomito := Vector3(0, 0.3, 0) + d * 0.2
		asta.call("Braccio%d" % i, Vector3(0, 0.3, 0), gomito, 0.028)
		asta.call("Dente%d" % i, gomito, gomito + Vector3(0, -0.17, 0) + d * 0.04, 0.02)


func _run() -> void:
	radice = Node3D.new()
	radice.name = "Rampino"
	root.add_child(radice)
	radice.set_script(load("res://scripts/rampino_cine.gd"))
	radice.set_process(false)
	# l'angolo del fienile nel mondo quando la scena e' stata composta: se cambia, la scena gira con lui
	radice.set_meta("yaw", -1.52134)

	# tre gruppi di nemici, uno per momento: attorno a lui, sopra di lui (soggettiva), sotto mentre vola via
	var attorno := _gruppo("Orda")
	var i := 0
	for v: Array in [["zombi", -1.5, 1.7], ["ghoul", 1.7, 1.5], ["scheletro", -1.9, -0.9], ["zombi", 1.5, -1.4], ["zombi", 0.2, -2.3], ["goblin", -0.9, -1.8]]:
		var p := GIU + Vector3(v[1], 0, v[2])
		var n := _figura(v[0], attorno, "Nemico%d" % i, p, GIU, 1.0)
		_traccia("Orda/%s:position" % n.name, [[0.0, p.lerp(GIU, -0.35)], [2.6, p.lerp(GIU, 0.05)], [8.2, p.lerp(GIU, 0.18)]])
		i += 1
	var sopra := _gruppo("Sopra")
	i = 0
	for v: Array in [["zombi", -0.85, -1.0], ["ghoul", 0.8, -0.9], ["scheletro", 0.05, -1.7], ["zombi", -1.5, -1.8], ["zombi", 1.6, -1.9]]:
		var p := GIU + Vector3(v[1], 0, v[2])
		var n := _figura(v[0], sopra, "Nemico%d" % i, p, GIU, 1.15)
		n.rotation.x = 0.22
		_traccia("Sopra/%s:position" % n.name, [[2.6, p.lerp(GIU, -0.55)], [4.6, p.lerp(GIU, 0.12)]])
		i += 1
	var mani := _gruppo("Mani")
	for k in 9:
		var a := k * TAU / 9.0
		var n := _figura(["zombi", "ghoul", "scheletro"][k % 3], mani, "Nemico%d" % k, GIU + Vector3(cos(a) * 1.1, 0, sin(a) * 1.1), GIU)
		n.rotation.x = -0.3

	var eroe := _gruppo("Eroe")
	_figura("eroe", eroe, "Corpo", Vector3.ZERO, Vector3(0, 0, 1), 1.0)
	_figura("monaco", radice, "Figura", TETTO, TETTO + Vector3(1, 0, 3), 1.15)

	var mira: Marker3D = _metti(Marker3D.new(), radice, "Mira")
	mira.position = PUNTA
	_metti(Marker3D.new(), radice, "Punta")
	_gruppo("Corda")
	_uncino()

	var luci_giu := _gruppo("LuciGiu")
	_luce(luci_giu, "Calda", GIU + Vector3(0.3, 1.6, 0.7), Color(1.0, 0.55, 0.25), 2.4, 3.4)
	_luce(luci_giu, "Fredda", GIU + Vector3(-1.0, 3.0, -2.5), Color(0.4, 0.6, 1.0), 4.0, 6.0)
	_luce(luci_giu, "Radente", GIU + Vector3(0, 0.4, -0.4), Color(1.0, 0.5, 0.25), 1.6, 3.0)
	_luce(radice, "LuceVolo", ARIA + Vector3(0.6, 1.2, 0.4), Color(0.6, 0.75, 1.0), 3.0, 3.0)

	var occhio3 := TETTO + Vector3(-1.7, -2.0, 5.6)
	var occhio6 := TETTO + Vector3(5.8, 0.55, -0.55)
	_luna("Luna3", occhio3, TETTO + Vector3(-0.15, 1.25, 0), 3.4)
	_luna("Luna6", occhio6, TETTO + Vector3(0, 0.95, -0.65), 2.6)

	var cam: Camera3D = _metti(Camera3D.new(), radice, "Camera")
	var schermo: CanvasLayer = _metti(CanvasLayer.new(), radice, "Schermo")
	schermo.layer = 90
	for b in 2:
		var barra := ColorRect.new()
		barra.color = Color.BLACK
		_metti(barra, schermo, "Barra%d" % b)
		barra.anchor_right = 1.0
		barra.anchor_top = float(b)
		barra.anchor_bottom = float(b)
		barra.offset_top = 0.0 if b == 0 else -70.0
		barra.offset_bottom = 70.0 if b == 0 else 0.0
	for v: Array in [["Lampo", Color(0.85, 0.9, 1.0)], ["Nero", Color.BLACK]]:
		var r := ColorRect.new()
		r.color = v[1]
		_metti(r, schermo, v[0])
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		r.modulate.a = 0.0

	# la sparizione: una bolla di tempo si chiude attorno alla figura e implode sul posto
	var guscio := Shader.new()
	guscio.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
void fragment() {
	float orlo = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.2);
	float onde = pow(0.5 + 0.5 * sin(UV.y * 55.0 - TIME * 9.0 + sin(UV.x * 25.0 + TIME * 3.0) * 2.0), 6.0);
	ALBEDO = mix(vec3(0.25, 0.6, 1.0), vec3(0.75, 0.45, 1.0), UV.y);
	ALPHA = clamp(0.07 + orlo * 0.95 + onde * 0.22, 0.0, 1.0);
}
"""
	var bolla := MeshInstance3D.new()
	var sfera := SphereMesh.new()
	sfera.radius = 1.25
	sfera.height = 2.5
	bolla.mesh = sfera
	var pelle := ShaderMaterial.new()
	pelle.shader = guscio
	bolla.material_override = pelle
	_metti(bolla, radice, "Bolla")
	bolla.position = TETTO + Vector3(0, 0.95, 0)
	bolla.visible = false
	var chiaro := StandardMaterial3D.new()
	chiaro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	chiaro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	chiaro.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	chiaro.albedo_color = Color(0.55, 0.8, 1.0, 0.8)
	var cerchio := TorusMesh.new()      # i due giri che le ruotano attorno, come un orologio a sfera
	cerchio.inner_radius = 1.33
	cerchio.outer_radius = 1.37
	for giro_n in 2:
		var g := MeshInstance3D.new()
		g.mesh = cerchio
		g.material_override = chiaro
		_metti(g, bolla, "Giro%d" % giro_n)
	var onda := MeshInstance3D.new()      # lo scatto dell'aria quando si chiude
	onda.mesh = cerchio
	onda.material_override = chiaro.duplicate()
	_metti(onda, radice, "Onda")
	onda.position = bolla.position
	onda.rotation.x = PI * 0.5
	onda.visible = false
	_luce(radice, "LuceSvanire", bolla.position + Vector3(0.6, 0.3, 0), Color(0.55, 0.6, 1.0), 0.0, 5.0)

	# ---------------- la regia: otto scatti in 13,6 secondi
	anim.length = 15.4
	# [inizio, fine, occhio, mira, campo, rollio, occhio a fine scatto, campo a fine scatto]
	var scatti := [
		[0.0, 2.6, GIU + Vector3(0.85, 2.25, 2.85), GIU + Vector3(-0.1, 0.5, -0.2), 46.0, 0.09, GIU + Vector3(0.6, 1.85, 2.2), 41.0],
		[2.6, 4.6, GIU + Vector3(0.05, 1.05, 0.7), GIU + Vector3(0, 1.45, -1.4), 68.0, -0.12, GIU + Vector3(-0.05, 0.8, 0.75), 62.0],
		[4.6, 7.0, occhio3, TETTO + Vector3(0, 1.35, 0), 42.0, -0.08, occhio3.lerp(TETTO, 0.06), 38.0],
		[7.0, 7.6, TETTO + Vector3(3.9, 1.7, -0.5), Vector3(0.0, 3.3, 5.0), 60.0, 0.0, TETTO + Vector3(3.7, 1.6, -0.3), 55.0],
		[7.6, 8.2, GIU + Vector3(-0.15, 1.15, 0.55), PUNTA + Vector3(-0.05, 0.35, -0.6), 54.0, 0.1, GIU + Vector3(-0.2, 1.15, 0.65), 47.0],
		[8.2, 9.1, Vector3(9.4, 3.6, 7.0), Vector3(0, 3.6, 5.0), 48.0, 0.0, Vector3(9.4, 3.9, 6.8), 44.0],
		[9.1, 10.0, ARIA + Vector3(1.7, 3.6, 2.4), ARIA + Vector3(-0.1, 0.85, -0.2), 66.0, 0.2, ARIA + Vector3(1.5, 4.2, 2.5), 70.0],
		[10.0, 15.4, occhio6, TETTO + Vector3(0, 1.05, -0.68), 37.0, 0.0, occhio6.lerp(TETTO + Vector3(0, 1.0, -0.68), 0.16), 33.0],
	]
	var dove: Array = []
	var gira: Array = []
	var campo: Array = []
	for s: Array in scatti:
		for fine in 2:
			var t: float = s[1] - 0.01 if fine == 1 else s[0]
			var p: Vector3 = s[6] if fine == 1 else s[2]
			var base := Transform3D(Basis.IDENTITY, p).looking_at(s[3], Vector3.UP).basis * Basis(Vector3.BACK, s[5])
			dove.append([t, p])
			gira.append([t, base.get_euler()])
			campo.append([t, s[7] if fine == 1 else s[4]])
	_traccia("Camera:position", dove)
	_traccia("Camera:rotation", gira)
	_traccia("Camera:fov", campo)
	cam.position = dove[0][1]
	cam.rotation = gira[0][1]
	cam.fov = campo[0][1]
	# camera a mano nei primi due scatti, e il colpo quando l'uncino aggancia
	var scosse: Array = []
	var caso := RandomNumberGenerator.new()
	caso.seed = 7
	var tm := 0.0
	while tm < 4.5:
		scosse.append([tm, caso.randf_range(-0.012, 0.012)])
		tm += 0.22
	scosse.append_array([[4.6, 0.0], [8.19, 0.0], [8.22, 0.09], [8.3, -0.07], [8.38, 0.045], [8.48, -0.02], [8.6, 0.0]])
	_traccia("Camera:h_offset", scosse)
	_traccia("Camera:v_offset", scosse.map(func(k): return [k[0], -k[1] * 0.7]))

	# cosa si vede in ogni scatto
	_traccia("Orda:visible", [[0.0, true], [2.6, false], [7.0, true], [8.2, false]], true)
	_traccia("Sopra:visible", [[0.0, false], [2.6, true], [4.6, false]], true)
	_traccia("Mani:visible", [[0.0, false], [9.1, true], [10.0, false]], true)
	_traccia("Eroe:visible", [[0.0, true], [2.6, false], [4.6, true]], true)
	_traccia("LuceVolo:visible", [[0.0, false], [9.1, true], [10.0, false]], true)
	_traccia("Luna3:visible", [[0.0, false], [4.6, true], [7.0, false]], true)
	_traccia("Luna6:visible", [[0.0, false], [10.0, true]], true)

	# Kilgore: in ginocchio, strappato via, sul colmo davanti alla figura
	var sul_tetto := TETTO + Vector3(0.05, -0.12, -1.35)
	_traccia("Eroe:position", [[0.0, GIU], [8.2, GIU], [8.45, GIU + Vector3(0, 1.7, 0.15)], [9.0, ARIA], [9.99, ARIA + Vector3(0, 0.9, -0.7)], [10.0, sul_tetto]])
	_traccia("Eroe:scale", [[0.0, Vector3(0.85, 0.85, 0.85)], [0.9, Vector3(0.85, 0.85, 0.85)], [1.8, Vector3(0.85, 0.62, 0.85)],
		[8.19, Vector3(0.85, 0.62, 0.85)], [8.4, Vector3(0.95, 1.05, 0.95)], [9.99, Vector3(0.95, 0.95, 0.95)], [10.0, Vector3(0.95, 0.72, 0.95)]])
	_traccia("Eroe:rotation", [[0.0, Vector3(0, 0.17, 0)], [0.9, Vector3(0, 0.17, 0)], [1.8, Vector3(0.28, 0.17, 0)], [8.19, Vector3(0.28, 0.17, 0)],
		[8.5, Vector3(-0.7, 0.4, 0.2)], [9.99, Vector3(-0.45, 0.6, 0.35)], [10.0, Vector3(0.18, 0, 0)]])

	# la figura: lancia, poi guarda Kilgore, poi non c'e' piu'
	var lancia := atan2(1.0, 3.0)
	# se ne va sotto gli occhi: la bolla la chiude, pulsa, e si risucchia con lei dentro fino a un punto
	var centro := TETTO + Vector3(0, 0.95, 0)
	_traccia("Figura:visible", [[0.0, false], [4.6, true], [13.6, false]], true)
	_traccia("Figura:scale", [[0.0, Vector3.ONE * 1.15], [13.2, Vector3.ONE * 1.15], [13.4, Vector3(1.3, 1.0, 1.3)], [13.6, Vector3.ONE * 0.04]])
	_traccia("Figura:position", [[0.0, TETTO], [13.3, TETTO], [13.6, centro]])
	_traccia("Bolla:visible", [[0.0, false], [12.15, true], [13.62, false]], true)
	_traccia("Bolla:scale", [[12.15, Vector3.ONE * 0.05], [12.55, Vector3.ONE * 1.08], [12.7, Vector3.ONE * 0.95], [12.9, Vector3(1.06, 0.96, 1.06)],
		[13.1, Vector3(0.96, 1.07, 0.96)], [13.3, Vector3.ONE * 1.18], [13.62, Vector3.ONE * 0.03]])
	_traccia("Bolla/Giro0:rotation", [[12.15, Vector3(0.4, 0, 0)], [13.0, Vector3(0.4 + TAU, 0.8, 0)], [13.62, Vector3(0.4 + TAU * 3.0, 1.6, 0)]])
	_traccia("Bolla/Giro1:rotation", [[12.15, Vector3(0, 0, 1.2)], [13.0, Vector3(1.0, 0, 1.2 - TAU)], [13.62, Vector3(2.0, 0, 1.2 - TAU * 3.0)]])
	_traccia("Onda:visible", [[0.0, false], [13.6, true], [14.3, false]], true)
	_traccia("Onda:scale", [[13.6, Vector3.ONE * 0.1], [14.3, Vector3.ONE * 2.4]])
	_traccia("Onda:material_override:albedo_color:a", [[13.6, 0.9], [14.3, 0.0]])
	_traccia("LuceSvanire:light_energy", [[0.0, 0.0], [12.15, 0.0], [12.6, 3.0], [13.3, 4.0], [13.6, 8.0], [14.2, 0.0]])
	_traccia("Figura:rotation", [[0.0, Vector3(0, lancia, 0)], [9.99, Vector3(0, lancia, 0)], [10.0, Vector3(0.1, PI, 0)], [11.5, Vector3(0.1, PI, 0)], [12.2, Vector3(0.0, 2.2, 0)]])

	# la figura: rotea, scaglia con tutto il corpo, strappa buttandosi indietro
	var arti := "Figura/Verso/"
	_traccia(arti + "Corpo/Braccio_dx:rotation", [[0.0, Vector3.ZERO], [4.6, Vector3(-1.1, 0, 0.9)], [6.9, Vector3(-1.1, 0, 0.9)],
		[7.1, Vector3(-2.7, 0, 0.35)], [7.22, Vector3(-1.35, 0, 0.05)], [8.0, Vector3(-1.35, 0, 0.05)], [8.25, Vector3(-1.9, 0, 0.1)], [9.99, Vector3(-1.9, 0, 0.1)], [10.0, Vector3.ZERO]])
	_traccia(arti + "Corpo/Braccio_sx:rotation", [[0.0, Vector3.ZERO], [4.6, Vector3(-0.9, 0, -0.5)], [7.05, Vector3(-1.2, 0, -0.5)],
		[7.22, Vector3(0.7, 0, -0.4)], [8.0, Vector3(0.7, 0, -0.4)], [8.25, Vector3(-1.9, 0, -0.1)], [9.99, Vector3(-1.9, 0, -0.1)], [10.0, Vector3.ZERO]])
	_traccia(arti + "Corpo:rotation", [[0.0, Vector3.ZERO], [4.6, Vector3(-0.15, 0, 0)], [7.05, Vector3(-0.35, 0, 0)],
		[7.22, Vector3(0.55, 0, 0)], [8.0, Vector3(0.45, 0, 0)], [8.25, Vector3(-0.6, 0, 0)], [9.99, Vector3(-0.5, 0, 0)], [10.0, Vector3.ZERO]])
	for lato: Array in [["Gamba_sx", -1.0], ["Gamba_dx", 1.0]]:
		_traccia(arti + "%s:rotation" % lato[0], [[0.0, Vector3.ZERO], [4.6, Vector3(0.3 * lato[1], 0, 0)], [8.25, Vector3(0.6 * lato[1], 0, 0)], [10.0, Vector3.ZERO]])

	# il rampino: rotea sempre piu' veloce, vola oltre, ripiomba senza rallentare, aggancia di colpo
	_traccia(".:roteo", [[0.0, 0.0], [4.6, 0.7], [5.1, 1.0], [7.14, 1.0], [7.15, 0.0]])
	_traccia(".:giro", [[0.0, 0.0], [4.6, 0.0], [5.1, -TAU * 0.8], [5.5, -TAU * 1.9], [6.2, -TAU * 3.9], [7.15, -TAU * 6.75]])
	_traccia(".:lancio", [[0.0, 0.0], [7.15, 0.0], [7.55, 0.85], [7.59, 0.9], [7.6, 0.65], [8.2, 1.0]])
	_traccia(".:aggancio", [[0.0, 0.0], [8.05, 0.0], [8.2, 1.0]])
	_traccia("Corda:visible", [[0.0, false], [4.6, true], [10.0, false]], true)
	_traccia("Uncino:visible", [[0.0, false], [4.6, true], [10.0, false]], true)

	_traccia("Schermo/Nero:modulate:a", [[0.0, 1.0], [0.7, 0.0], [14.8, 0.0], [15.38, 1.0]])
	_traccia("Schermo/Lampo:modulate:a", [[0.0, 0.0], [8.19, 0.0], [8.22, 0.6], [8.45, 0.0], [13.55, 0.0], [13.62, 0.35], [13.95, 0.0]])

	var met := anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(met, NodePath("."))
	for s: Array in [[1.6, "hurt"], [2.8, "roar"], [4.8, "swing"], [5.3, "swing"], [5.65, "swing"], [6.1, "swing"], [6.5, "swing"], [6.85, "swing"], [7.15, "roll"], [8.2, "hit"], [8.25, "roll"], [10.05, "slam"], [12.2, "level"], [13.6, "zap"]]:
		anim.track_insert_key(met, s[0], {"method": &"suono", "args": [s[1]]})

	# solo per l'editor e per F6 (in gioco si toglie): il fienile vero, la terra e un po' di luce
	var ante := _gruppo("Anteprima")
	var fienile: Node3D = (load("res://scenes/oggetti/granaio/granaio_1.tscn") as PackedScene).instantiate()
	_metti(fienile, ante, "Fienile")
	fienile.rotation.y = float(radice.get_meta("yaw"))
	var piano := PlaneMesh.new()
	piano.size = Vector2(60, 60)
	var terra := StandardMaterial3D.new()
	terra.albedo_color = Color(0.09, 0.09, 0.11)
	var suolo := MeshInstance3D.new()
	suolo.mesh = piano
	suolo.material_override = terra
	_metti(suolo, ante, "Terra")
	var sole := DirectionalLight3D.new()
	sole.light_energy = 0.5
	_metti(sole, ante, "Luce")
	sole.rotation = Vector3(-0.8, 0.5, 0)

	# nell'editor si parte dal primo scatto
	eroe.position = GIU
	eroe.scale = Vector3.ONE * 0.85
	for nome: String in ["Sopra", "Mani", "Luna3", "Luna6", "LuceVolo"]:
		(radice.get_node(nome) as Node3D).visible = false

	var lib := AnimationLibrary.new()
	lib.add_animation("salvataggio", anim)
	var regia: AnimationPlayer = _metti(AnimationPlayer.new(), radice, "Regia")
	regia.add_animation_library("", lib)

	var ps := PackedScene.new()
	ps.pack(radice)
	DirAccess.make_dir_recursive_absolute("res://scenes/rampino")
	print("RAMPINO ", ResourceSaver.save(ps, "res://scenes/rampino/cutscene.tscn"))
	quit()
