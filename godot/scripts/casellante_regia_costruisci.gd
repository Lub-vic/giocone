extends SceneTree
## Scrive scenes/casellante/cutscene.tscn: una volta sola, poi la si ritocca nell'editor (-- --forza per rifarla).

const OUT := "res://scenes/casellante/cutscene.tscn"
const T := "Bacino/Vita/Torace"
const TESTA := T + "/Collo/Testa"
const Boss := preload("res://scripts/casellante_costruisci.gd")

var scena: Node3D
var boss: Node3D
var ap: AnimationPlayer
var fronte: Vector3
var lato: Vector3


func _metti(n: Node, nome: String, padre: Node = null) -> Node:
	n.name = nome
	(padre if padre else scena).add_child(n)
	n.owner = scena
	return n


func _initialize() -> void:
	if FileAccess.file_exists(OUT) and not OS.get_cmdline_user_args().has("--forza"):
		print("REGIA esiste gia': non la tocco (-- --forza per rifarla)")
		quit()
		return
	scena = Node3D.new()
	scena.name = "CutsceneCasellante"
	root.add_child(scena)
	await process_frame
	_ambiente()

	boss = (load("res://scenes/casellante/casellante.tscn") as PackedScene).instantiate()
	boss.rotation.y = PI + 0.55
	_metti(boss, "Casellante")
	ap = boss.get_node("Mosse")
	var eroe: Node3D = (load("res://scenes/personaggi/eroe.tscn") as PackedScene).instantiate()
	eroe.position = Vector3(-5.6, 0, 0)
	eroe.rotation.y = PI * 0.5
	eroe.scale = Vector3(1.0, Disegni.ALTEZZA, 1.0) * 1.4
	_metti(eroe, "Kilgore")
	fronte = boss.global_transform.basis.x.normalized()
	lato = -boss.global_transform.basis.z.normalized()

	var cam := Camera3D.new()
	cam.current = true
	_metti(cam, "Camera")
	_regia()

	scena.set_script(load("res://scripts/casellante_cutscene.gd"))
	var ps := PackedScene.new()
	ps.pack(scena)
	print("REGIA salvata: ", error_string(ResourceSaver.save(ps, OUT)))
	quit()


## dove sta un pezzo del boss a un certo istante
func _dove(path: String, t: float, su := 0.0) -> Vector3:
	ap.play("trasforma")
	ap.seek(t, true)
	ap.pause()
	return (boss.get_node(path) as Node3D).global_position + Vector3(0, su, 0)


## [inizio, fine, pezzo, alzata, distanza, di lato, di sopra, storta, fov]; distanza e fov due volte: la carrellata
func _regia() -> void:
	var piani := [
		# prima: ancora a colori, i due di fronte
		[0.0, 0.9, "", 0.0, [13.0, 11.0], 1.6, 0.06, 0.0, [42.0, 40.0]],
		# la scheggia nella guancia
		[0.9, 1.75, TESTA, 0.4, [4.8, 3.8], -0.55, 0.04, 0.0, [30.0, 27.0]],
		# si graffia la faccia: piu' addosso, camera storta
		[1.75, 2.3, TESTA, 0.35, [5.0, 4.2], -0.8, -0.14, 14.0, [28.0, 26.0]],
		# la schiena si spezza: dal basso
		[2.3, 2.95, T, 0.6, [6.6, 5.6], 1.1, -0.28, -8.0, [42.0, 40.0]],
		# cade in ginocchio
		[2.95, 3.5, T, 0.0, [8.0, 7.0], 0.5, -0.1, 6.0, [38.0, 36.0]],
		# il petto si strappa
		[3.5, 4.2, T, 0.45, [4.6, 3.4], 0.7, 0.05, -10.0, [30.0, 28.0]],
		# le monete saltano via, l'occhio
		[4.2, 4.6, TESTA, 0.45, [3.8, 2.8], 0.45, 0.1, 0.0, [26.0, 22.0]],
		# il braccio diventa cannone
		[4.6, 5.3, T + "/BraccioS/Avambraccio/Cannone", -0.3, [7.2, 6.4], 2.6, 0.1, 0.0, [34.0, 32.0]],
		# silenzio: a filo di terra, sempre piu' vicino
		[5.3, 5.9, TESTA, 0.3, [6.0, 3.6], 0.35, -0.04, 0.0, [30.0, 24.0]],
		# solleva la testa e guarda
		[5.9, 6.9, TESTA, 0.45, [4.2, 3.2], 0.15, -0.12, -5.0, [28.0, 25.0]],
		# in piedi: tutto intero, dal basso
		[6.9, 7.5, "", 0.0, [9.0, 13.5], 0.9, -0.14, 0.0, [44.0, 42.0]],
	]
	var an := Animation.new()
	an.length = Boss.tempo(7.5)
	var pos := _traccia(an, "Camera:position")
	var rot := _traccia(an, "Camera:rotation_degrees")
	var fov := _traccia(an, "Camera:fov")
	for s: Array in piani:
		for i in 2:
			var t: float = Boss.tempo(s[1] - 0.01) if i == 1 else (Boss.tempo(s[0] - 0.01) + 0.015 if s[0] > 0.0 else 0.0)
			var verso: Vector3 = (fronte + lato * float(s[5])).normalized()
			var mira: Vector3
			if s[2] == "":
				mira = Vector3(-2.3, 3.0, 0)
				verso = Vector3(0.0, 0, 1.0)
			else:
				mira = _dove(s[2], t, s[3])
			var da: Vector3 = mira + verso * float(s[4][i]) + Vector3(0, float(s[4][i]) * float(s[6]), 0)
			da.y = maxf(da.y, 0.25)
			var e := Basis.looking_at(mira - da).get_euler()
			an.track_insert_key(pos, t, da)
			an.track_insert_key(rot, t, Vector3(rad_to_deg(e.x), rad_to_deg(e.y), float(s[7])))
			an.track_insert_key(fov, t, float(s[8][i]))

	# la camera che trema nel dolore (traccia a parte: si puo' togliere)
	var ho := _traccia(an, "Camera:h_offset")
	var vo := _traccia(an, "Camera:v_offset")
	for tr in [ho, vo]:
		an.value_track_set_update_mode(tr, Animation.UPDATE_DISCRETE)
		an.track_insert_key(tr, 0.0, 0.0)
	var i := 0
	var t: float = Boss.tempo(1.0)
	while t < Boss.tempo(5.0):
		an.track_insert_key(ho, t, [0.02, -0.015, 0.005, -0.02][i % 4])
		an.track_insert_key(vo, t, [-0.008, 0.016, -0.02, 0.008][i % 4])
		t += 2.0 / 12.0
		i += 1
	an.track_insert_key(ho, Boss.tempo(5.0), 0.0)
	an.track_insert_key(vo, Boss.tempo(5.0), 0.0)

	# i colori se ne vanno con lo stacco sulla scheggia
	var bn := _traccia(an, "Filtro/Velo:material:shader_parameter/bn")
	an.value_track_set_update_mode(bn, Animation.UPDATE_DISCRETE)
	an.track_insert_key(bn, 0.0, 0.0)
	an.track_insert_key(bn, Boss.tempo(0.9), 1.0)
	# nell'anteprima dell'editor il boss segue la timeline
	var mv := an.add_track(Animation.TYPE_ANIMATION)
	an.track_set_path(mv, "Casellante/Mosse")
	an.animation_track_insert_key(mv, 0.0, "trasforma")

	var lib := AnimationLibrary.new()
	lib.add_animation("trasforma", an)
	var p := AnimationPlayer.new()
	p.add_animation_library("", lib)
	_metti(p, "Regia")


func _traccia(an: Animation, path: String) -> int:
	var tr := an.add_track(Animation.TYPE_VALUE)
	an.track_set_path(tr, path)
	return tr


## stesso ambiente del mockup, ma a nodi
func _ambiente() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.10, 0.09, 0.13)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.45, 0.48, 0.6)
	e.ambient_light_energy = 0.45
	e.fog_enabled = true
	e.fog_light_color = Color(0.14, 0.11, 0.13)
	e.fog_density = 0.012
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.8
	e.glow_bloom = 0.05
	e.glow_hdr_threshold = 0.85
	env.environment = e
	_metti(env, "Ambiente")
	var luna := DirectionalLight3D.new()
	luna.rotation = Vector3(-0.75, PI + 0.85, 0)
	luna.light_color = Color(0.75, 0.8, 1.0)
	luna.light_energy = 1.5
	luna.shadow_enabled = true
	_metti(luna, "Luna")
	var taglio := DirectionalLight3D.new()
	taglio.rotation = Vector3(-0.35, -0.7, 0)
	taglio.light_color = Color(0.75, 0.62, 0.55)
	taglio.light_energy = 0.9
	_metti(taglio, "Controluce")
	var suolo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 30)
	suolo.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.09, 0.08, 0.08)
	sm.roughness = 1.0
	suolo.material_override = sm
	_metti(suolo, "Suolo")
	var filtro := CanvasLayer.new()
	filtro.layer = 0
	_metti(filtro, "Filtro")
	var velo := ColorRect.new()
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bn := ShaderMaterial.new()
	bn.shader = load("res://shaders/bn_neon.gdshader")
	bn.set_shader_parameter("chiaro", 1.0)
	bn.set_shader_parameter("contrasto", 1.3)
	velo.material = bn
	_metti(velo, "Velo", filtro)
