extends SceneTree
## crea scenes/cosa/passaggio_2.tscn e passaggio_3.tscn (rilanciarlo cancella i ritocchi fatti in Godot: senza
## "-- --forza" non sovrascrive):
##   Godot --headless --path godot --script res://scripts/cosa_passaggi_costruisci.gd -- --forza
## Coordinate rispetto alla Cosa all'inizio del passaggio: lei all'origine, guarda verso +z (sud), Kilgore a sud.
## Ogni inquadratura e' uno stacco netto, bassa e con l'orizzonte storto, come nella cutscene d'entrata.

const SCALA := 2.0

# [da, a, occhio, mira, fov, occhio finale, mira finale, fov finale, rollio, rollio finale]
const SCATTI_2 := [
	# SOLO DETTAGLI: la camera sta a 1-2 m dal soggetto (una radice, una punta, Kilgore, le fauci), mai campi larghi, mai il
	# cielo con le braccia: la Cosa si svela solo nella terza fase. Kilgore e' a (-1,2; 13), girato verso il muro (che
	# finisce a 11 m), CosaBoss._passaggio.
	# 1 primissimo piano su una radice del muro: vibra, nel varco si torce la punta di un tentacolo
	[0.0, 1.5, Vector3(0.9, 1.3, 12.5), Vector3(0.3, 1.35, 11.0), 34.0, Vector3(0.85, 1.3, 12.35), Vector3(0.3, 1.4, 11.0), 30.0, 4.0, 6.0],
	# 2 Kilgore in faccia, dal basso, di tre quarti: il terreno trema, lui alza lo sguardo
	[1.5, 2.6, Vector3(-0.2, 1.1, 12.2), Vector3(-1.2, 1.7, 13.0), 36.0, Vector3(-0.25, 1.1, 12.15), Vector3(-1.2, 1.75, 13.0), 32.0, -6.0, -8.0],
	# 3 di nuovo addosso al muro: la radice esplode e una punta arriva in camera
	[2.6, 3.6, Vector3(1.3, 1.0, 13.1), Vector3(0.4, 1.3, 11.0), 40.0, Vector3(1.4, 1.0, 13.4), Vector3(0.5, 1.2, 11.2), 44.0, 8.0, 12.0],
	# 4 sopra la spalla di Kilgore, stretta: i tentacoli frustano a un metro da lui
	[3.6, 4.8, Vector3(-0.6, 1.9, 14.0), Vector3(-0.9, 1.8, 11.0), 38.0, Vector3(-0.55, 1.85, 13.9), Vector3(-0.9, 2.0, 11.0), 36.0, -3.0, -5.0],
	# 5 rasoterra fra le radici spezzate, dal basso: le fauci spingono fuori dal fango
	[4.8, 6.4, Vector3(1.4, 1.0, 13.9), Vector3(0.0, 2.2, 10.4), 38.0, Vector3(1.3, 1.0, 13.7), Vector3(0.0, 2.5, 10.4), 34.0, 10.0, 13.0],
	# 6 primissimo piano della bocca che urla, sopra la spalla di Kilgore, la camera spinge dentro
	[6.4, 9.0, Vector3(-0.5, 2.0, 13.5), Vector3(-0.4, 2.2, 10.8), 28.0, Vector3(-0.45, 2.0, 13.1), Vector3(-0.4, 2.9, 10.5), 24.0, -4.0, -7.0],
]
const CHIAMATE_2 := [
	[0.05, "suono", ["rumble"]], [0.1, "scossa", [4.0]], [1.0, "scossa", [6.0]],
	[1.6, "mossa", ["impennata", 0.4]], [1.7, "suono", ["rottura_legno"]], [2.2, "scossa", [7.0]], [2.6, "suono", ["roar"]],
	[3.0, "sfonda", []], [3.0, "suono", ["rottura_legno"]], [3.05, "suono", ["slam"]], [3.0, "scossa", [18.0]],
	[3.1, "mossa", ["cammina", 0.3]], [3.1, "avanza", [4.0, 2.6]], [4.4, "scossa", [6.0]], [5.6, "scossa", [6.0]],
	[6.4, "mossa", ["urlo", 0.3]], [6.9, "suono", ["roar"]], [6.9, "scossa", [14.0]],
]
const DURATA_2 := 9.0
const SFONDA_T := 3.0      # quando il muro esplode (la chiamata "sfonda")
# i tentacoli che sfondano il muro verso Kilgore: [base dietro le radici, dove si ferma la punta]
const SFONDANO_2 := [[Vector3(0.6, 1.0, 8.0), Vector3(1.0, 1.1, 12.8)], [Vector3(-2.2, 1.2, 7.2), Vector3(-1.8, 1.5, 12.0)],
		[Vector3(0.8, 2.4, 7.4), Vector3(-0.2, 2.2, 12.1)], [Vector3(-0.6, 3.4, 7.6), Vector3(-1.0, 2.6, 11.8)]]
# i tentacoli fra le radici nei primi stacchi: [base, punta all'inizio, punta alla fine]; il primo e' quello nel varco
# del primissimo piano
const TENTACOLI_2 := [[Vector3(0.2, 1.2, 9.0), Vector3(0.3, 1.3, 10.4), Vector3(0.5, 1.4, 11.6)],
		[Vector3(1.8, 3.2, 8.2), Vector3(1.5, 3.8, 9.2), Vector3(0.3, 2.6, 12.2)],
		[Vector3(-0.4, 0.8, 8.4), Vector3(0.2, 0.9, 9.6), Vector3(-0.3, 0.8, 12.4)]]

const SCATTI_3 := [
	# Anche qui solo da vicino: Kilgore e' a (-1,2; 9,5) davanti a lei (CosaBoss._passaggio); le camere stanno sopra
	# le zolle della buca (alte almeno 1,5 m) e mai oltre 3,5 m dal soggetto. E' qui che si svela intera, dal basso.
	# 1 addosso al fango del fianco: si spacca, una zampa artiglia fuori
	[0.0, 1.8, Vector3(3.2, 2.4, 10.2), Vector3(1.8, 1.0, 5.5), 38.0, Vector3(3.0, 2.3, 9.9), Vector3(1.8, 1.5, 5.5), 34.0, 8.0, 10.0],
	# 2 Kilgore in faccia, dal basso: alza lo sguardo
	[1.8, 3.4, Vector3(-0.5, 1.6, 8.4), Vector3(-1.2, 1.75, 9.5), 36.0, Vector3(-0.55, 1.6, 8.3), Vector3(-1.2, 1.8, 9.5), 32.0, -6.0, -8.0],
	# 3 sopra la sua spalla, rasoterra: lei si alza tutta, la camera sale con lo sguardo
	[3.4, 5.0, Vector3(-0.7, 1.7, 11.0), Vector3(-0.3, 3.5, 4.0), 48.0, Vector3(-0.75, 1.65, 11.3), Vector3(-0.3, 5.5, 4.0), 52.0, -3.0, -5.0],
	# 4 sotto la testa: grida
	[5.0, 7.0, Vector3(0.8, 1.8, 8.8), Vector3(0.0, 3.0, 5.5), 36.0, Vector3(0.7, 1.8, 8.5), Vector3(0.0, 3.4, 5.5), 32.0, 10.0, 13.0],
]
const CHIAMATE_3 := [
	[0.0, "sfonda", []], [0.1, "suono", ["rumble"]], [0.2, "mossa", ["impennata", 0.4]], [0.6, "scossa", [8.0]],
	[1.5, "suono", ["slam"]], [1.5, "scossa", [9.0]], [3.4, "suono", ["rottura_legno"]], [3.6, "scossa", [6.0]],
	[5.0, "mossa", ["urlo", 0.3]], [5.6, "suono", ["roar"]], [5.6, "scossa", [14.0]],
]
const DURATA_3 := 7.0


## la morte della Cosa (scenes/cosa/morte.tscn): lei al centro, guarda a sud, Kilgore a (-1,2; 10). E' la fine: qui si
## puo' vedere intera, ma quasi tutto resta da vicino.
const SCATTI_M := [
	# 1 la testa del cane: ruggisce, si dimena
	[0.0, 2.3, Vector3(7.5, 7.0, 15.5), Vector3(0.2, 4.0, 3.5), 38.0, Vector3(6.6, 6.4, 13.8), Vector3(0.2, 3.8, 3.8), 31.0, 9.0, 13.0],
	# 2 le braccia sulla schiena impazziscono e si irrigidiscono contro il cielo
	[2.3, 4.7, Vector3(-10.5, 6.5, 14.5), Vector3(0.0, 6.6, 0.0), 42.0, Vector3(-9.0, 6.0, 12.8), Vector3(0.0, 7.4, 0.0), 40.0, -10.0, -14.0],
	# 3 Kilgore in faccia, dal basso
	[4.7, 5.8, Vector3(-0.2, 2.1, 10.4), Vector3(-1.2, 1.8, 12.5), 34.0, Vector3(-0.3, 2.1, 10.6), Vector3(-1.2, 1.85, 12.5), 32.0, -5.0, -7.0],
	# 4 di lato, basso: l'ultima impennata e lo schianto
	[5.8, 8.6, Vector3(12.5, 2.4, 10.5), Vector3(0.0, 5.5, 1.0), 48.0, Vector3(11.5, 2.2, 9.8), Vector3(0.5, 2.5, 1.5), 46.0, 6.0, 9.0],
	# 5 da vicino: l'ultimo respiro, la testa che cade
	[8.6, 11.0, Vector3(5.6, 2.3, 9.0), Vector3(1.6, 2.6, 3.5), 36.0, Vector3(5.0, 2.1, 8.4), Vector3(1.8, 1.4, 4.0), 30.0, -8.0, -4.0],
	# 6 alle spalle di Kilgore: sprofonda nel fango mentre il cielo si spegne
	[11.0, 15.0, Vector3(-2.0, 3.2, 14.6), Vector3(0.3, 2.6, 2.0), 48.0, Vector3(-2.2, 4.2, 15.6), Vector3(0.0, 3.4, 0.0), 46.0, 3.0, 0.0],
]
const CHIAMATE_M := [
	[0.05, "suono", ["roar"]], [0.05, "agonia", [1.0, 0.5]], [7.6, "agonia", [0.3, 0.4]], [9.0, "agonia", [0.85, 0.5]], [10.4, "agonia", [0.0, 1.2]], [6.0, "agonia", [0.6, 0.5]], [1.9, "suono", ["roar"]], [1.9, "schizzi", [1.8, 3.0, 24]], [3.0, "schizzi", [-2.0, 1.0, 20]], [4.3, "scossa", [8.0]], [0.1, "scossa", [14.0]], [1.0, "schizzi", [0.2, 2.6, 16]], [1.1, "suono", ["slam"]], [1.1, "scossa", [8.0]],
	[2.2, "schizzi", [-0.4, 0.6, 14]], [3.8, "suono", ["roar"]], [3.8, "scossa", [12.0]], [5.9, "suono", ["rumble"]], [6.0, "scossa", [6.0]],
	[7.55, "suono", ["slam"]], [7.55, "suono", ["rottura_legno"]], [7.55, "scossa", [22.0]], [7.57, "schizzi", [1.6, 0.6, 40]],
	[7.6, "schizzi", [0.4, 2.8, 30]], [9.2, "braccia_ferme", [2.0]], [9.4, "suono", ["rumble"]], [10.7, "suono", ["slam"]], [10.7, "scossa", [7.0]],
	[11.2, "affonda", [5.6, 3.3]], [11.4, "cielo_muore", [3.0]], [11.5, "suono", ["rumble"]], [11.6, "scossa", [4.0]],
]
const DURATA_M := 15.0



func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var forza := OS.get_cmdline_user_args().has("--forza")
	if OS.get_cmdline_user_args().has("--solo-morte"):
		_morte(forza)
		quit()
		return
	_morte(forza)
	for n in [2, 3]:
		var scena := "res://scenes/cosa/passaggio_%d.tscn" % n
		if FileAccess.file_exists(scena) and not forza:
			print("COSA PASSAGGI: %s esiste gia' (forse ritoccata in Godot). Per rifarla: -- --forza" % scena)
			continue
		var ok := _fai(scena, SCATTI_2 if n == 2 else SCATTI_3, CHIAMATE_2 if n == 2 else CHIAMATE_3, DURATA_2 if n == 2 else DURATA_3, TENTACOLI_2 if n == 2 else [], SFONDANO_2 if n == 2 else [])
		print("COSA PASSAGGI ", scena, " ", ok)
	quit()


func _morte(forza: bool) -> void:
	var scena := "res://scenes/cosa/morte.tscn"
	if FileAccess.file_exists(scena) and not forza:
		print("COSA PASSAGGI: %s esiste gia' (forse ritoccata in Godot). Per rifarla: -- --forza" % scena)
		return
	print("COSA PASSAGGI ", scena, " ", _fai(scena, SCATTI_M, CHIAMATE_M, DURATA_M, [], [], true))


## otto tentacoli che escono dal fango attorno a lei e si dibattono, poi si afflosciano a terra e affondano
func _tentacoli_agonia(radice: Node3D, anim: Animation) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2016
	for i in 8:
		var a := TAU * i / 8.0 + rng.randf_range(-0.25, 0.25)
		var fuori := Vector3(sin(a), 0, cos(a))
		var ten := CosaTentacolo.new()
		ten.name = "Agonia%d" % i
		ten.lunghezza = rng.randf_range(7.0, 10.0)
		ten.spessore = rng.randf_range(0.34, 0.6)
		ten.position = fuori * rng.randf_range(3.6, 5.2) + Vector3(0, 0.1, 0)
		radice.add_child(ten)
		ten.owner = radice
		var chiavi := {"punta": [], "arco": [], "ondula": [], "uscita": []}
		var t := 0.0
		while t < 9.6:
			var lato := fuori.cross(Vector3.UP)
			var forza := 1.0 if t < 7.6 else 0.6
			chiavi["punta"].append([t, (fuori * rng.randf_range(-1.5, 3.5) + lato * rng.randf_range(-3.0, 3.0) + Vector3(0, rng.randf_range(1.0, 6.5), 0)) * forza])
			chiavi["arco"].append([t, lato * rng.randf_range(-2.5, 2.5) + Vector3(0, rng.randf_range(0.0, 3.0), 0) + fuori * rng.randf_range(-1.5, 1.5)])
			chiavi["ondula"].append([t, rng.randf_range(0.8, 1.5)])
			chiavi["uscita"].append([t, Vector3(0, 1.6, 0) + lato * rng.randf_range(-1.0, 1.0)])
			t += rng.randf_range(0.45, 0.8)
		chiavi["punta"].append([10.6, fuori * 4.0 + Vector3(0, 0.1, 0)])      # si affloscia a terra
		chiavi["arco"].append([10.6, Vector3(0, 0.3, 0)])
		chiavi["ondula"].append([10.6, 0.15])
		chiavi["punta"].append([13.0, fuori * 0.3 + Vector3(0, -1.0, 0)])
		for prop: String in chiavi:
			var tr := anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(tr, NodePath("%s:%s" % [ten.name, prop]))
			anim.track_set_interpolation_type(tr, Animation.INTERPOLATION_CUBIC)
			for k: Array in chiavi[prop]:
				anim.track_insert_key(tr, k[0], k[1])
		var tv := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(tv, NodePath("%s:visible" % ten.name))
		anim.value_track_set_update_mode(tv, Animation.UPDATE_DISCRETE)
		anim.track_insert_key(tv, 0.0, false)
		anim.track_insert_key(tv, 0.2 + 0.25 * i, true)
		anim.track_insert_key(tv, 13.0, false)


func _fai(scena: String, scatti: Array, chiamate: Array, durata: float, tentacoli: Array, sfondano: Array, al_nero := false) -> int:
	var radice := Node3D.new()
	radice.name = "CosaPassaggio"
	radice.set_script(load("res://scripts/cosa_passaggio.gd"))
	root.add_child(radice)
	radice.set_process(false)
	var ant: Node3D = (load("res://scenes/cosa/cosa.tscn") as PackedScene).instantiate()
	ant.name = "Anteprima"
	ant.scale = Vector3.ONE * SCALA
	radice.add_child(ant)
	ant.owner = radice
	var rig := Node3D.new()
	rig.name = "Rig"
	radice.add_child(rig)
	rig.owner = radice
	var cam := Camera3D.new()
	cam.name = "Camera"
	cam.far = 150.0
	rig.add_child(cam)
	cam.owner = radice

	var anim := Animation.new()
	anim.length = durata
	var tp := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(tp, NodePath("Rig/Camera:position"))
	var tr := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(tr, NodePath("Rig/Camera:rotation"))
	var tf := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(tf, NodePath("Rig/Camera:fov"))
	for s: Array in scatti:
		var t0: float = s[0]
		var t1: float = minf(float(s[1]), durata) - 0.01
		for c in [[t0, 0.0], [t1, 1.0]]:
			var f: float = c[1]
			var p: Vector3 = (s[2] as Vector3).lerp(s[5], f)
			var mira: Vector3 = (s[3] as Vector3).lerp(s[6], f)
			var bas := Transform3D(Basis.IDENTITY, p).looking_at(mira, Vector3.UP).basis
			bas = bas * Basis(Vector3(0, 0, 1), deg_to_rad(lerpf(float(s[8]), float(s[9]), f)))
			anim.track_insert_key(tp, c[0], p)
			anim.track_insert_key(tr, c[0], bas.get_euler())
			anim.track_insert_key(tf, c[0], lerpf(float(s[4]), float(s[7]), f))
	cam.position = scatti[0][2]
	cam.look_at_from_position(scatti[0][2], scatti[0][3])
	# luce fredda dal lato di Kilgore: la luna e' dietro di lei e senza questa la Cosa e' una macchia nera
	var luce := OmniLight3D.new()
	luce.name = "LuceRiempimento"
	luce.position = Vector3(-7.0, 9.0, 16.0)
	luce.light_color = Color(0.55, 0.65, 0.85)
	luce.light_energy = 2.2
	luce.omni_range = 40.0
	luce.omni_attenuation = 0.6
	luce.shadow_enabled = false
	radice.add_child(luce)
	luce.owner = radice
	# i tentacoli che si torcono fra le radici prima dello schianto (in gioco prendono la carne della Cosa)
	var fine_t := 3.0
	for i in tentacoli.size():
		var ten := CosaTentacolo.new()
		ten.name = "Tentacolo%d" % i
		ten.lunghezza = 7.0
		ten.spessore = 0.5 - 0.08 * i
		ten.position = tentacoli[i][0]
		radice.add_child(ten)
		ten.owner = radice
		var p0: Vector3 = (tentacoli[i][1] as Vector3) - (tentacoli[i][0] as Vector3)
		var p1: Vector3 = (tentacoli[i][2] as Vector3) - (tentacoli[i][0] as Vector3)
		for prop_chiavi: Array in [["punta", [[0.0, p0 * 0.3], [0.4 + 0.25 * i, p0], [1.8, p1], [2.6, p1 + Vector3(0, 1.2, -0.6)], [fine_t - 0.05, p1 * 0.5]]],
				["uscita", [[0.0, Vector3(0, 0.6, 1.2)], [fine_t, Vector3(0, 0.6, 1.2)]]],
				["arco", [[0.0, Vector3(0, 0.8, 0)], [1.8, Vector3(0.8, 1.4, 0)], [fine_t, Vector3(-0.6, 0.6, 0)]]],
				["ondula", [[0.0, 0.6], [fine_t, 0.8]]]]:
			var tr2 := anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(tr2, NodePath("%s:%s" % [ten.name, prop_chiavi[0]]))
			for c: Array in prop_chiavi[1]:
				anim.track_insert_key(tr2, c[0], c[1])
		var tv := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(tv, NodePath("%s:visible" % ten.name))
		anim.value_track_set_update_mode(tv, Animation.UPDATE_DISCRETE)
		anim.track_insert_key(tv, 0.0, true)
		anim.track_insert_key(tv, fine_t, false)
	# i tentacoli che sfondano il muro verso Kilgore insieme all'esplosione: escono di colpo, si fermano a un metro da lui,
	# frustano e rientrano mentre la testa viene avanti
	for i in sfondano.size():
		var ten := CosaTentacolo.new()
		ten.name = "Sfonda%d" % i
		ten.lunghezza = 9.0
		ten.spessore = 0.62 - 0.07 * i
		ten.position = sfondano[i][0]
		radice.add_child(ten)
		ten.owner = radice
		var t0: float = SFONDA_T + 0.07 * i
		var dentro := Vector3(0, 0.2, 0.15)
		var fuori: Vector3 = (sfondano[i][1] as Vector3) - (sfondano[i][0] as Vector3)
		var su := fuori * 0.75 + Vector3(0, 1.6, -0.8)
		for prop_chiavi: Array in [["punta", [[0.0, dentro], [t0, dentro], [t0 + 0.28, fuori], [t0 + 0.9, fuori + Vector3(0.5, 0.6, -0.3)], [t0 + 1.5, su], [t0 + 2.4, fuori * 0.85], [t0 + 3.1, dentro]]],
				["uscita", [[0.0, Vector3(0, 0.3, 1.6)], [t0 + 3.1, Vector3(0, 0.3, 1.6)]]],
				["arco", [[0.0, Vector3.ZERO], [t0 + 0.28, Vector3(0, 0.5, 0)], [t0 + 1.5, Vector3(-0.8, 1.6, 0)], [t0 + 3.1, Vector3.ZERO]]],
				["ondula", [[0.0, 0.2], [t0 + 0.3, 0.2], [t0 + 0.6, 0.7], [t0 + 3.1, 0.5]]]]:
			var tr2 := anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(tr2, NodePath("%s:%s" % [ten.name, prop_chiavi[0]]))
			for c: Array in prop_chiavi[1]:
				anim.track_insert_key(tr2, c[0], c[1])
		var tv := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(tv, NodePath("%s:visible" % ten.name))
		anim.value_track_set_update_mode(tv, Animation.UPDATE_DISCRETE)
		anim.track_insert_key(tv, 0.0, false)
		anim.track_insert_key(tv, t0 - 0.02, true)
		anim.track_insert_key(tv, t0 + 3.15, false)
	var tm := anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(tm, NodePath("."))
	for c: Array in chiamate:
		anim.track_insert_key(tm, float(c[0]) + 0.0001 * anim.track_get_key_count(tm), {"method": StringName(c[1]), "args": c[2]})
	if al_nero:      # si chiude sul nero
		var volto := OmniLight3D.new()      # un filo di luce sul viso di Kilgore
		volto.name = "LuceVolto"
		volto.position = Vector3(-0.3, 3.0, 11.1)
		volto.light_color = Color(1.0, 0.62, 0.66)
		volto.light_energy = 1.8
		volto.omni_range = 3.5
		radice.add_child(volto)
		volto.owner = radice
		var schermo := CanvasLayer.new()
		schermo.name = "Schermo"
		radice.add_child(schermo)
		schermo.owner = radice
		var nero := ColorRect.new()
		nero.name = "Nero"
		nero.color = Color.BLACK
		nero.modulate.a = 0.0
		nero.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nero.set_anchors_preset(Control.PRESET_FULL_RECT)
		schermo.add_child(nero)
		nero.owner = radice
		var tn := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(tn, NodePath("Schermo/Nero:modulate:a"))
		anim.track_insert_key(tn, 0.0, 0.0)
		anim.track_insert_key(tn, durata - 1.1, 0.0)
		anim.track_insert_key(tn, durata - 0.15, 1.0)
	if al_nero:
		_tentacoli_agonia(radice, anim)
	var lib := AnimationLibrary.new()
	lib.add_animation("passaggio", anim)
	var regia := AnimationPlayer.new()
	regia.name = "Regia"
	radice.add_child(regia)
	regia.owner = radice
	regia.add_animation_library("", lib)
	var ps := PackedScene.new()
	ps.pack(radice)
	var ok := ResourceSaver.save(ps, scena)
	radice.free()
	return ok
