extends SceneTree
## Costruisce le scene dei tre finali in scenes/finali/ (RILANCIARLO CANCELLA I RITOCCHI fatti in Godot a quelle rifatte).
##   Godot --headless --path godot --script res://scripts/finali_costruisci.gd -- cripta alba vespra trono domani [pezzi]
## Coordinate: nella Cripta l'origine e' il trono, all'aperto il punto della scena (FinaliCine.play).

const DOVE := "res://scenes/finali/"
const PERS := "res://scenes/personaggi/inquieti/"
const S := 1.4      # W3DSkin.DISEGNO_SCALA

var radice: Node3D
var anim: Animation
var lib: AnimationLibrary


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOVE))
	var quali := OS.get_cmdline_user_args()
	if quali.has("vestaglia"):
		_vestaglia()
	if quali.has("pezzi") or not ResourceLoader.exists(DOVE + "kilgore.tscn"):
		_pezzi()
	for q in quali:
		if q != "pezzi" and q != "vestaglia":
			call("_" + q)
	quit()


# ------------------------------------------------------------------ attrezzi
func _metti(n: Node, padre: Node, nome: String) -> Node:
	n.name = nome
	padre.add_child(n)
	n.owner = radice
	return n


func _apri(nome: String, amb: float, sole: float, foto: Vector2, ora := 0.0) -> void:
	radice = Node3D.new()
	radice.name = nome.capitalize()
	radice.set_script(load("res://scripts/finali_cine.gd"))
	radice.set("ambiente", amb)
	radice.set("sole", sole)
	radice.set("foto", foto)
	radice.set("ora", ora)
	radice.set_process(false)
	root.add_child(radice)
	lib = AnimationLibrary.new()
	_metti(Camera3D.new(), radice, "Camera")
	(radice.get_node("Camera") as Camera3D).near = 0.05
	(radice.get_node("Camera") as Camera3D).far = 400.0
	var schermo: CanvasLayer = _metti(CanvasLayer.new(), radice, "Schermo")
	schermo.layer = 90
	for b in 2:
		var barra := ColorRect.new()
		barra.color = Color.BLACK
		_metti(barra, schermo, "Barra%d" % b)
		barra.anchor_right = 1.0
		barra.anchor_top = float(b)
		barra.anchor_bottom = float(b)
		barra.offset_top = 0.0 if b == 0 else -80.0
		barra.offset_bottom = 80.0 if b == 0 else 0.0
	var nero := ColorRect.new()
	nero.color = Color.BLACK
	_metti(nero, schermo, "Nero")
	nero.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var parole := Label.new()
	_metti(parole, schermo, "Parole")
	parole.anchor_right = 1.0
	parole.anchor_top = 1.0
	parole.anchor_bottom = 1.0
	parole.offset_top = -68.0
	parole.offset_bottom = -14.0


func _salva(nome: String) -> void:
	var regia: AnimationPlayer = _metti(AnimationPlayer.new(), radice, "Regia")
	regia.add_animation_library("", lib)
	var ps := PackedScene.new()
	ps.pack(radice)
	print("FINALE ", nome, " ", ResourceSaver.save(ps, DOVE + nome + ".tscn"))
	radice.free()


func _nuova(nome: String, dura: float) -> void:
	anim = Animation.new()
	anim.length = dura
	lib.add_animation(nome, anim)


## chiavi [[tempo, valore], ...]. Le figure partono e si fermano morbide; con "scatto" il valore salta
func _k(nodo: Node, prop: String, chiavi: Array, scatto := false, morbido := -1.8) -> void:
	var via := NodePath(str(radice.get_path_to(nodo)) + ":" + prop)
	var t := anim.find_track(via, Animation.TYPE_VALUE)
	if t < 0:
		t = anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(t, via)
		anim.value_track_set_update_mode(t, Animation.UPDATE_DISCRETE if scatto else Animation.UPDATE_CONTINUOUS)
	for k: Array in chiavi:
		anim.track_insert_key(t, k[0], k[1], 1.0 if scatto else morbido)
	if not prop.contains(":"):
		nodo.set(prop, chiavi[-1][1])      # la scena resta nell'ultima posa: serve a misurare dove sono le cose


func _parte(f: Node3D, nome: String) -> Node3D:
	return f.find_child(nome, true, false) as Node3D


func _gira(f: Node3D, parte: String, chiavi: Array) -> void:
	var n := _parte(f, parte)
	if n != null:
		_k(n, "rotation", chiavi)


func _figura(file: String, nome: String, p: Vector3, giro: float, scala: float, luce: Dictionary) -> Node3D:
	var via := DOVE + file + ".tscn" if ResourceLoader.exists(DOVE + file + ".tscn") else PERS + file + ".tscn"
	if not ResourceLoader.exists(via):
		via = "res://scenes/personaggi/" + file + ".tscn"
	var f: Node3D = (load(via) as PackedScene).instantiate()
	_metti(f, radice, nome)
	f.position = p
	f.rotation.y = giro
	f.scale = Vector3.ONE * S * scala
	f.set_meta("dramma", luce.get("dramma", 0.8))
	f.set_meta("chiave", luce.get("chiave", Vector3(0.5, 0.6, 0.6)))
	f.set_meta("filo", luce.get("filo", Color(0.4, 0.45, 0.7)))
	f.set_meta("luce", luce.get("luce", 1.0))
	f.set_meta("strati", luce.get("strati", []))
	return f


func _luce(nome: String, p: Vector3, col: Color, forza: float, raggio: float, strato := 0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = forza
	l.omni_range = raggio
	l.shadow_enabled = strato == 0
	if strato > 0:      # solo per la figura che ha questo strato
		l.light_cull_mask = 1 << (strato - 1)
		l.light_volumetric_fog_energy = 0.0
	_metti(l, radice, nome)
	l.position = p
	return l


## scatti [inizio, fine, occhio, mira, campo, occhio alla fine, mira alla fine]
func _camera(scatti: Array) -> void:
	var cam: Camera3D = radice.get_node("Camera")
	var pk: Array = []
	var rk: Array = []
	var fk: Array = []
	for s: Array in scatti:
		for fine in 2:
			var t: float = s[1] - 0.01 if fine == 1 else s[0]
			var occhio: Vector3 = s[5] if fine == 1 else s[2]
			var mira: Vector3 = s[6] if fine == 1 else s[3]
			pk.append([t, occhio])
			rk.append([t, Transform3D(Basis.IDENTITY, occhio).looking_at(mira, Vector3.UP).basis.get_euler()])
			fk.append([t, s[4]])
	_k(cam, "position", pk, false, 1.0)
	_k(cam, "rotation", rk, false, 1.0)
	_k(cam, "fov", fk, false, 1.0)


func _nero(chiavi: Array) -> void:
	_k(radice.get_node("Schermo/Nero"), "modulate:a", chiavi, false, 1.0)


func _parole(chiavi: Array) -> void:
	_k(radice.get_node("Schermo/Parole"), "text", chiavi, true)


func _suoni(lista: Array) -> void:
	var met := anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(met, NodePath("."))
	for s: Array in lista:
		if s[1] == "!impugna" or s[1] == "!posa":
			anim.track_insert_key(met, s[0], {"method": &"impugna", "args": [s[1] == "!impugna"]})
		else:
			anim.track_insert_key(met, s[0], {"method": &"suono", "args": [s[1]]})


func _segno(nome: String, p: Vector3, giro: float, meta: String, v: Variant) -> Node3D:
	var m: Node3D = _metti(Marker3D.new(), radice, nome)
	m.position = p
	m.rotation.y = giro
	m.set_meta(meta, v)
	if meta == "oggetto":      # nell'editor si vede l'oggetto; in gioco lo rifa' il materiale del mondo
		var via := "res://scenes/oggetti_nuovi/%s/%s_%d.tscn" % [v[0], v[0], int(v[1]) + 1]
		if ResourceLoader.exists(via):
			_metti((load(via) as PackedScene).instantiate(), m, "Vista")
	return m


## Kilgore cammina: la veste oscilla, i piedi neri spuntano uno alla volta
func _cammina(f: Node3D, da: Vector3, a: Vector3, t0: float, t1: float, giro := INF) -> void:
	_k(f, "position", [[t0, da], [t1, a]], false, 1.0)
	if giro != INF:
		_k(f, "rotation", [[t0, Vector3(0, giro, 0)]])
	var v := f.get_node("Verso") as Node3D
	var passi := maxi(2, roundi((t1 - t0) / 0.46))
	var dt := (t1 - t0) / passi
	var vk: Array = [[t0, Vector3.ZERO]]
	var rk: Array = [[t0, Vector3.ZERO]]
	for i in passi:
		var s := 1.0 if i % 2 == 0 else -1.0
		vk.append([t0 + (i + 0.5) * dt, Vector3(0, 0.025, 0)])
		vk.append([t0 + (i + 1.0) * dt, Vector3.ZERO])
		rk.append([t0 + (i + 0.5) * dt, Vector3(0.02, 0.05 * s, 0.03 * s)])
	rk.append([t1 + 0.2, Vector3.ZERO])
	_k(v, "position", vk)
	_k(v, "rotation", rk)
	for l: String in ["sx", "dx"]:
		var lato := 1.0 if l == "sx" else -1.0
		var p := _parte(f, "Piede_" + l)
		if p != null:
			var r := p.position
			var ks: Array = [[t0, r]]
			for i in passi:
				var s := (1.0 if i % 2 == 0 else -1.0) * lato
				if s > 0:
					ks.append([t0 + (i + 0.5) * dt, r + Vector3(0, 0.06, 0.02)])
				ks.append([t0 + (i + 1.0) * dt, r + Vector3(0, 0, 0.12 * s)])
			ks.append([t1 + 0.2, r])
			_k(p, "position", ks)
			continue
		var g := _parte(f, "Gamba_" + l)
		if g != null:
			var ks2: Array = [[t0, Vector3.ZERO]]
			for i in passi:
				ks2.append([t0 + (i + 1.0) * dt, Vector3(0.5 * lato * (1.0 if i % 2 == 0 else -1.0), 0, 0)])
			ks2.append([t1 + 0.2, Vector3.ZERO])
			_k(g, "rotation", ks2)
		var st := _parte(f, "Stinco_" + l)
		if st != null:
			var ks3: Array = [[t0, Vector3.ZERO]]
			for i in passi:
				ks3.append([t0 + (i + 0.5) * dt, Vector3(0.7 if (i % 2 == 0) == (lato > 0) else 0.1, 0, 0)])
				ks3.append([t0 + (i + 1.0) * dt, Vector3(0.1, 0, 0)])
			ks3.append([t1 + 0.2, Vector3.ZERO])
			_k(st, "rotation", ks3)


## dalla posizione in piedi al ginocchio a terra, col busto chino
func _inginocchia(f: Node3D, t: float, chino: float, testa: float) -> void:
	var giu := 0.30
	for l: String in ["sx", "dx"]:
		var ga := _parte(f, "Gamba_" + l)
		var st := _parte(f, "Stinco_" + l)
		if ga != null and st != null:
			giu = maxf(ga.position.y - 0.12, 0.1)
			var prima := 0.0 if l == "sx" else 0.18
			_k(ga, "rotation", [[0.0, ga.rotation], [t + prima, ga.rotation], [t + prima + 0.7, Vector3(-1.35, 0, 0)]])
			_k(st, "rotation", [[0.0, st.rotation], [t + prima, st.rotation], [t + prima + 0.6, Vector3(2.75, 0, 0)]])
	var v := f.get_node("Verso") as Node3D
	_k(v, "position", [[0.0, v.position], [t + 0.05, v.position], [t + 0.9, v.position - Vector3(0, giu, 0)]])
	_gira(f, "Corpo", [[0.0, Vector3(0.12, 0, 0.05)], [t, Vector3(0.12, 0, 0.05)], [t + 0.8, Vector3(chino * 0.6, 0, 0)], [t + 1.7, Vector3(chino, 0, 0)]])
	_gira(f, "Testa", [[0.0, Vector3(0.1, 0, 0.12)], [t + 0.6, Vector3(0.1, 0, 0.12)], [t + 1.6, Vector3(testa, 0, 0)]])
	for l: String in ["sx", "dx"]:
		_gira(f, "Braccio_" + l, [[0.0, Vector3(-0.1, 0, 0)], [t + 0.2, Vector3(-0.1, 0, 0)], [t + 1.4, Vector3(-chino * 1.25, 0, 0)]])


## la Cripta attorno, solo per lavorare in Godot (in gioco si toglie)
func _anteprima_cripta() -> void:
	var a: Node3D = (load("res://scenes/aree/dF.tscn") as PackedScene).instantiate()
	_metti(a, radice, "Anteprima")
	a.position = Vector3(-10.5, 0, -43.0)


func _anteprima_mondo() -> void:
	var vista := VistaMondo.new()
	vista.raggio_blocchi = 2
	vista.nomi = false
	_metti(vista, radice, "Anteprima")


# ------------------------------------------------------------------ pezzi: Cronotone, Kilgore che lo porta, Kilgore sul trono
## una scena intera e non piu' "istanza di": i nodi aggiunti dentro restano
func _sciogli(n: Node, capo: Node) -> void:
	n.scene_file_path = ""
	if n != capo:
		n.owner = capo
	for ch in n.get_children():
		_sciogli(ch, capo)


func _salva_pezzo(n: Node, nome: String) -> void:
	_sciogli(n, n)
	var ps := PackedScene.new()
	ps.pack(n)
	print("PEZZO ", nome, " ", ResourceSaver.save(ps, DOVE + nome + ".tscn"))


func _crono() -> Node3D:
	var f: Node3D = (load(PERS + "signore.tscn") as PackedScene).instantiate()
	var c := f.find_child("Cronotone", true, false) as Node3D
	c.get_parent().remove_child(c)
	f.free()
	var tutto := AABB()
	for mi: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
		var b := mi.transform * mi.get_aabb()
		tutto = b if tutto.size == Vector3.ZERO else tutto.merge(b)
	for mi: Node3D in c.get_children():
		mi.position -= tutto.get_center()
	c.transform = Transform3D.IDENTITY
	c.name = "Cronotone"
	return c


func _pezzi() -> void:
	var c := _crono()
	_salva_pezzo(c, "cronotone")
	c.free()
	var k: Node3D = (load(PERS + "eroe.tscn") as PackedScene).instantiate()
	var al_polso := _crono()
	var br := k.get_node("Verso/Corpo/Braccio_dx")
	br.add_child(al_polso)
	al_polso.position = Vector3(0.21, -0.375, 0.15)
	al_polso.scale = Vector3.ONE * 1.35
	al_polso.rotation = Vector3(0.1, PI, 0.0)
	_salva_pezzo(k, "kilgore")
	k.free()
	# seduto: la campana della veste sparisce nel sedile e la stoffa passa sulle ginocchia e scende
	var f: Node3D = (load(DOVE + "kilgore.tscn") as PackedScene).instantiate()
	var corpo := f.get_node("Verso/Corpo") as Node3D
	var veste: Material
	for mi: MeshInstance3D in corpo.find_children("Viola*", "MeshInstance3D", false, false):
		veste = mi.material_override
	var fab = load("res://scripts/fabbrica_signore.gd").new()
	for e: float in [-1.0, 1.0]:
		var mi := MeshInstance3D.new()
		mi.mesh = fab._tubo([Vector3(0.09 * e, 0.36, 0.05), Vector3(0.12 * e, 0.37, 0.24), Vector3(0.135 * e, 0.365, 0.43), Vector3(0.14 * e, 0.27, 0.52), Vector3(0.145 * e, 0.02, 0.50), Vector3(0.15 * e, -0.15, 0.53)],
				[0.13, 0.145, 0.145, 0.14, 0.15, 0.17], Vector3.RIGHT, 9, Vector2(1.0, 0.95))
		mi.material_override = veste
		mi.name = "Ginocchio_" + ("sx" if e < 0 else "dx")
		f.get_node("Verso").add_child(mi)
		var pie := f.find_child("Piede_" + ("sx" if e < 0 else "dx"), true, false) as Node3D
		pie.position = Vector3(0.15 * e, -0.16, 0.62)
	corpo.position.y += 0.02
	(f.find_child("Mantello", true, false) as Node3D).visible = false
	_salva_pezzo(f, "kilgore_trono")
	f.free()
	_vestaglia()


## la poltrona vuota con la vestaglia rossa del barone (chi ha speso il minuto la trova nella Cripta, FinaliCine.poltrona)
func _vestaglia() -> void:
	var p := Marker3D.new()
	p.name = "Poltrona"
	p.set_meta("oggetto", ["poltrona_orecchie", 0])
	var vista := (load("res://scenes/oggetti_nuovi/poltrona_orecchie/poltrona_orecchie_1.tscn") as PackedScene).instantiate()
	vista.name = "Vista"
	p.add_child(vista)
	var rosso: Material
	var eroe := (load(PERS + "eroe.tscn") as PackedScene).instantiate()
	for mi: MeshInstance3D in eroe.find_children("Rosso*", "MeshInstance3D", true, false):
		rosso = mi.material_override
	# il telo: dallo schienale alla seduta, giu' davanti e per terra
	var via := [Vector3(0, 1.0, -0.42), Vector3(0, 1.3, -0.40), Vector3(0, 1.36, -0.32), Vector3(0, 1.1, -0.17), Vector3(0, 0.8, -0.10), Vector3(0, 0.66, 0.02), Vector3(0, 0.63, 0.22), Vector3(0, 0.60, 0.40), Vector3(0, 0.38, 0.47), Vector3(0, 0.14, 0.50), Vector3(0, 0.035, 0.60), Vector3(0, 0.03, 0.78)]
	var larga := [0.16, 0.18, 0.21, 0.25, 0.27, 0.29, 0.29, 0.28, 0.27, 0.29, 0.35, 0.30]
	_telo(p, "Vestaglia", via, larga, rosso)
	# una manica vuota pende dal bracciolo
	var man := [Vector3(0.24, 0.92, -0.12), Vector3(0.36, 0.84, -0.02), Vector3(0.47, 0.78, 0.10), Vector3(0.545, 0.62, 0.16), Vector3(0.56, 0.42, 0.18), Vector3(0.56, 0.26, 0.20)]
	_telo(p, "Manica", man, [0.10, 0.10, 0.095, 0.09, 0.095, 0.12], rosso, Vector3(-0.35, 0.1, 1))
	_salva_pezzo(p, "poltrona_barone")
	eroe.free()
	p.free()


func _telo(padre: Node3D, nome: String, via: Array, larga: Array, m: Material, lato := Vector3.RIGHT) -> void:
	var rg := RandomNumberGenerator.new()
	rg.seed = 7
	const N := 8
	var righe: Array = []
	for i in via.size():
		var avanti: Vector3 = ((via[mini(i + 1, via.size() - 1)] as Vector3) - (via[maxi(i - 1, 0)] as Vector3)).normalized()
		var fuori := avanti.cross(lato.normalized()).normalized() * -1.0
		var riga: Array = []
		for j in N + 1:
			var u := float(j) / N * 2.0 - 1.0
			var piega := 0.016 * sin(j * 2.2 + i * 0.35) + rg.randf_range(-0.004, 0.004)
			riga.append((via[i] as Vector3) + lato.normalized() * u * float(larga[i]) + fuori * piega + Vector3(0, 0, 0.05 * sin(j * 1.7) if i == via.size() - 1 else 0.0))
		righe.append(riga)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in righe.size() - 1:
		for j in N:
			for v: Vector3 in [righe[i][j], righe[i][j + 1], righe[i + 1][j + 1], righe[i][j], righe[i + 1][j + 1], righe[i + 1][j]]:
				st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = st.commit()
	mi.material_override = m
	padre.add_child(mi)


func _particelle(nome: String, p: Vector3, col: Color, n: int) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.amount = n
	c.lifetime = 3.2
	c.emitting = false
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = Vector3(0.28, 0.6, 0.28)
	c.direction = Vector3(0.5, 1, -0.2)
	c.spread = 28.0
	c.gravity = Vector3(0.12, 0.05, 0)
	c.initial_velocity_min = 0.08
	c.initial_velocity_max = 0.4
	c.angular_velocity_min = -120.0
	c.angular_velocity_max = 120.0
	c.scale_amount_min = 0.4
	c.scale_amount_max = 1.2
	var cv := Curve.new()
	cv.add_point(Vector2(0, 1))
	cv.add_point(Vector2(0.6, 0.8))
	cv.add_point(Vector2(1, 0))
	c.scale_amount_curve = cv
	var q := QuadMesh.new()
	q.size = Vector2(0.034, 0.026)
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	c.mesh = q
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_metti(c, radice, nome)
	c.position = p
	return c


# ------------------------------------------------------------------ 0. la Cripta
const SIG := Vector3(-1.15, 0, 3.5)
const KIL := Vector3(1.05, 0, 3.95)


func _cripta() -> void:
	_apri("cripta", 0.35, 1.0, Vector2(1.5, 0.75))
	var sig := _figura("signore", "Signore", SIG, 1.35, 1.0, {"chiave": Vector3(0.75, 0.6, 0.75), "filo": Color(0.75, 0.2, 0.16), "luce": 1.5, "strati": [12]})
	var kil := _figura("kilgore", "Kilgore", KIL, -1.75, 0.95, {"chiave": Vector3(-0.9, 0.35, 0.45), "filo": Color(0.45, 0.5, 0.85), "luce": 1.6, "strati": [13]})
	_luce("LuceSala", Vector3(0, 2.6, 5.2), Color(1.0, 0.72, 0.45), 1.6, 6.0)
	_luce("LuceSignore", Vector3(0.6, 1.9, 5.2), Color(1.0, 0.82, 0.62), 4.0, 5.0, 12)
	_luce("LuceKilgore", Vector3(-0.6, 1.7, 5.4), Color(0.85, 0.72, 0.8), 5.0, 5.0, 13)
	var lc := _luce("LuceCronotone", SIG + Vector3(0.6, 0.7, 0.35), Color(0.62, 0.78, 1.0), 0.0, 2.2)
	lc.shadow_enabled = false
	var a_terra: Node3D = _metti((load(DOVE + "cronotone.tscn") as PackedScene).instantiate(), radice, "CronotoneTerra")
	a_terra.position = Vector3(-0.35, 0.06, 4.1)
	a_terra.rotation = Vector3(0.55, 0.3, -PI / 2.0)      # il quadrante in su, verso chi guarda
	a_terra.scale = Vector3.ONE * 2.0
	a_terra.set_meta("dramma", 0.5)
	a_terra.set_meta("strati", [12])
	var cen := _particelle("Cenere", SIG + Vector3(0.15, 0.75, 0.1), Color(0.33, 0.32, 0.33), 220)
	var al_polso := _parte(kil, "Cronotone")
	var suo := _parte(sig, "Cronotone")
	var cop := _parte(sig, "Coperto")
	var sco := _parte(sig, "Scoperto")
	var corpo := sig.get_node("Verso/Corpo") as Node3D
	var piedi := Vector3(0, 0.1, 0)
	var terra := Vector3(0, -0.30, 0)

	_nuova("inizio", 17.0)
	_k(cop, "visible", [[0.0, true], [7.2, false]], true)
	_k(sco, "visible", [[0.0, false], [7.2, true]], true)
	_k(suo, "visible", [[0.0, true]], true)
	_k(al_polso, "visible", [[0.0, false]], true)
	_k(a_terra, "visible", [[0.0, false]], true)
	_k(radice, "cenere", [[0.0, 0.0]])
	# barcolla, cade in ginocchio, resta appoggiato a una mano
	_k(corpo, "position", [[0.0, piedi], [1.9, piedi], [2.35, Vector3(0.03, 0.02, 0.04)], [2.75, terra - Vector3(0, 0.03, 0)], [3.1, terra]])
	_k(corpo, "rotation", [[0.0, Vector3(0.1, 0, -0.05)], [0.8, Vector3(0.2, 0.1, 0.1)], [1.7, Vector3(0.02, -0.08, -0.09)], [2.75, Vector3(0.3, 0, 0.03)], [3.4, Vector3(0.14, 0, 0)], [6.6, Vector3(0.18, 0, 0)], [9.0, Vector3(-0.05, 0, 0)], [12.0, Vector3(-0.02, 0, 0.02)], [17.0, Vector3(-0.05, 0, 0)]])
	_gira(sig, "Testa", [[0.0, Vector3(0.1, 0, 0)], [0.9, Vector3(0.3, 0.15, 0.1)], [2.7, Vector3(0.55, 0, 0)], [4.6, Vector3(0.45, 0, 0)], [7.2, Vector3(0.1, 0, 0.04)], [8.6, Vector3(-0.62, 0.1, 0.05)], [10.8, Vector3(-0.72, 0.14, 0.1)], [13.0, Vector3(-0.7, 0.1, 0.05)]])
	_gira(sig, "Braccio_sx", [[0.0, Vector3(-0.2, 0, 0)], [2.7, Vector3(-0.35, 0, 0.1)], [7.2, Vector3(-0.2, 0, 0.05)], [12.4, Vector3(-0.3, 0, 0.05)], [13.8, Vector3(-0.75, 0, 0.05)]])
	_gira(sig, "Avambraccio_sx", [[0.0, Vector3.ZERO], [12.4, Vector3.ZERO], [13.8, Vector3(-0.35, 0, 0)]])
	_gira(sig, "Braccio_dx", [[0.0, Vector3(-0.1, 0, 0)], [2.75, Vector3(-0.45, 0, 0)], [3.4, Vector3(0.12, 0, 0)], [4.4, Vector3(0.1, 0, 0)], [5.8, Vector3(-2.1, 0, -0.25)], [7.0, Vector3(-1.9, 0, -0.2)], [7.2, Vector3(0.12, 0, 0)]])
	_gira(sig, "Avambraccio_dx", [[0.0, Vector3.ZERO], [4.4, Vector3.ZERO], [5.8, Vector3(-0.9, 0, 0)], [7.0, Vector3(-1.0, 0, 0)], [7.2, Vector3.ZERO]])
	_gira(sig, "Mantello", [[0.0, Vector3.ZERO], [2.6, Vector3(0.2, 0, 0)], [3.4, Vector3(-0.05, 0, 0)], [4.4, Vector3.ZERO]])
	_k(kil, "position", [[0.0, KIL + Vector3(0.35, 0, 0.1)], [4.2, KIL + Vector3(0.35, 0, 0.1)], [5.4, KIL]])
	_gira(kil, "Corpo", [[0.0, Vector3(0.1, 0, 0)], [3.0, Vector3(0.05, 0, 0)], [14.6, Vector3(0.02, 0, 0)], [16.0, Vector3(-0.07, 0, 0)]])
	_gira(kil, "Testa", [[0.0, Vector3(0.05, 0, 0)], [4.0, Vector3(0.16, 0, 0)], [14.8, Vector3(0.16, 0, 0)], [16.0, Vector3(0.1, 0, 0.14)]])
	_k(lc, "light_energy", [[0.0, 0.0], [12.4, 0.0], [13.2, 1.6], [14.6, 1.0], [17.0, 1.2]])
	var polso := suo.global_position
	_camera([
		[0.0, 3.7, Vector3(2.5, 1.5, 7.9), Vector3(-0.3, 1.0, 3.2), 42.0, Vector3(2.1, 1.35, 7.4), Vector3(-0.4, 0.95, 3.2)],
		[3.7, 7.2, Vector3(0.45, 1.25, 7.3), Vector3(-0.05, 1.18, 2.0), 40.0, Vector3(0.3, 1.2, 6.7), Vector3(-0.15, 1.12, 2.0)],
		[7.2, 12.6, Vector3(0.75, 1.15, 4.5), Vector3(-0.72, 1.3, 3.6), 44.0, Vector3(0.5, 1.17, 4.25), Vector3(-0.74, 1.34, 3.6)],
		[12.6, 14.7, polso + Vector3(0.75, 0.35, 0.7), polso, 40.0, polso + Vector3(0.6, 0.28, 0.56), polso],
		[14.7, 17.0, Vector3(-0.55, 0.95, 4.1), Vector3(1.0, 1.38, 3.95), 48.0, Vector3(-0.4, 0.95, 4.1), Vector3(1.0, 1.42, 3.95)],
	])
	_nero([[0.0, 1.0], [1.0, 0.0], [17.0, 0.0]])
	_parole([[0.0, ""], [8.9, "KILGORE: ALLORA SI PUO' NON MORIRE?"], [12.5, ""]])
	_suoni([[0.3, "roar"], [2.7, "slam"], [4.9, "page"], [8.9, "page"], [12.7, "evento_eco"]])

	# --- 1: gli sfila il Cronotone, e lui puo' finire
	_nuova("spezza", 18.5)
	var gin := [[0.0, terra]]
	_k(corpo, "position", gin)
	_k(cop, "visible", [[0.0, false]], true)
	_k(sco, "visible", [[0.0, true]], true)
	_k(suo, "visible", [[0.0, true], [5.0, false]], true)
	_k(al_polso, "visible", [[0.0, false], [5.0, true]], true)
	_k(a_terra, "visible", [[0.0, false]], true)
	var qui := Vector3(0.24, 0, 3.05)      # dalla parte del trono: non copre il vecchio
	_cammina(kil, KIL, qui, 0.6, 2.4)
	_k(kil, "rotation", [[0.0, Vector3(0, -1.75, 0)], [0.9, Vector3(0, -2.3, 0)], [2.0, Vector3(0, -2.1, 0)], [2.8, Vector3(0, -1.2, 0)]])
	_gira(kil, "Corpo", [[0.0, Vector3(-0.07, 0, 0)], [2.2, Vector3(0.05, 0, 0)], [3.6, Vector3(0.42, 0, 0)], [5.0, Vector3(0.4, 0, 0)], [6.4, Vector3(0.04, 0, 0)]])
	_gira(kil, "Testa", [[0.0, Vector3(0.1, 0, 0.1)], [3.6, Vector3(0.1, 0, 0)], [6.4, Vector3(0.3, 0.2, 0)], [8.0, Vector3(0.22, 0, 0)], [18.5, Vector3(0.3, 0, 0)]])
	_gira(kil, "Braccio_dx", [[0.0, Vector3.ZERO], [2.6, Vector3(-0.2, 0, 0)], [3.7, Vector3(-0.85, 0, -0.2)], [5.0, Vector3(-0.85, 0, -0.2)], [6.3, Vector3(-1.2, 0, -0.1)], [8.0, Vector3(-1.1, 0, -0.1)], [12.0, Vector3(-0.2, 0, 0)]])
	_k(corpo, "rotation", [[0.0, Vector3(-0.05, 0, 0)], [4.6, Vector3(0.0, 0, 0)], [5.4, Vector3(-0.04, 0, 0)], [7.8, Vector3(-0.02, 0, 0)], [9.4, Vector3(-0.16, 0, 0)], [11.4, Vector3(0.02, 0, 0)], [18.0, Vector3(0.1, 0, 0)]])
	_gira(sig, "Testa", [[0.0, Vector3(-0.7, 0.1, 0.05)], [4.6, Vector3(-0.3, -0.25, 0)], [6.0, Vector3(-0.55, -0.2, 0)], [7.4, Vector3(-0.6, -0.15, 0)], [9.4, Vector3(-0.85, 0, 0)], [11.4, Vector3(-0.35, 0, 0.12)], [13.0, Vector3(-0.25, 0, 0.16)]])
	_gira(sig, "Braccio_sx", [[0.0, Vector3(-0.75, 0, 0.05)], [5.0, Vector3(-0.8, 0, 0.05)], [7.0, Vector3(-0.1, 0, 0)]])
	_gira(sig, "Avambraccio_sx", [[0.0, Vector3(-0.35, 0, 0)], [5.0, Vector3(-0.35, 0, 0)], [7.0, Vector3.ZERO]])
	_gira(sig, "Braccio_dx", [[0.0, Vector3(0.12, 0, 0)]])
	for q in sco.get_children():
		if q.name.begins_with("Occhi"):      # gli occhi si spengono: e' la prima volta che dorme
			_k(q, "visible", [[0.0, true], [11.6, false]], true)
	_k(radice, "cenere", [[0.0, 0.0], [12.4, 0.0], [17.4, 1.0]], false, 1.0)
	_k(cen, "emitting", [[0.0, false], [12.4, true], [16.4, false]], true)
	_k(lc, "light_energy", [[0.0, 1.2], [4.8, 2.0], [7.0, 0.6], [9.0, 0.0]])
	_camera([
		[0.0, 3.2, Vector3(0.9, 1.35, 7.1), Vector3(-0.3, 1.0, 3.4), 40.0, Vector3(0.6, 1.3, 6.6), Vector3(-0.4, 0.95, 3.4)],
		[3.2, 7.6, Vector3(0.1, 1.05, 5.9), Vector3(-0.35, 0.85, 3.7), 36.0, Vector3(0.0, 1.1, 5.6), Vector3(-0.35, 0.95, 3.7)],
		[7.6, 12.2, Vector3(0.25, 1.1, 5.0), Vector3(-0.72, 1.3, 3.6), 42.0, Vector3(0.1, 1.15, 4.8), Vector3(-0.74, 1.34, 3.6)],
		[12.2, 18.5, Vector3(0.5, 1.25, 6.6), Vector3(-0.4, 1.0, 3.4), 40.0, Vector3(0.9, 1.4, 7.6), Vector3(-0.35, 1.0, 3.4)],
	])
	_nero([[0.0, 0.0], [16.9, 0.0], [18.4, 1.0]])
	_parole([[0.0, ""]])
	_suoni([[5.0, "page"], [8.4, "soul"], [12.6, "soul"]])

	# --- 2 e 3: Kilgore colpisce. Il Signore svanisce, il Cronotone resta
	_nuova("colpisce", 12.5)
	_k(corpo, "position", gin)
	_k(cop, "visible", [[0.0, false]], true)
	_k(sco, "visible", [[0.0, true]], true)
	for q in sco.get_children():
		if q.name.begins_with("Occhi"):
			_k(q, "visible", [[0.0, true]], true)
	_k(suo, "visible", [[0.0, true], [6.0, false]], true)
	_k(al_polso, "visible", [[0.0, false]], true)
	_k(a_terra, "visible", [[0.0, false], [6.0, true]], true)
	_k(a_terra, "position", [[6.0, Vector3(-0.42, 0.55, 3.95)], [6.35, Vector3(-0.35, 0.06, 4.1)]], false, 2.0)
	_cammina(kil, KIL, Vector3(0.6, 0, 3.2), 0.3, 1.5)
	_k(kil, "rotation", [[0.0, Vector3(0, -1.75, 0)], [1.5, Vector3(0, -1.35, 0)]])
	_gira(kil, "Corpo", [[0.0, Vector3(-0.07, 0, 0)], [1.6, Vector3(-0.05, 0, 0)], [2.7, Vector3(-0.24, 0.2, 0)], [3.2, Vector3(-0.26, 0.22, 0)], [3.42, Vector3(0.45, -0.1, 0)], [5.0, Vector3(0.4, -0.05, 0)], [7.6, Vector3(0.12, 0, 0)]])
	_gira(kil, "Testa", [[0.0, Vector3(0.1, 0, 0)], [2.7, Vector3(0.2, -0.1, 0)], [3.4, Vector3(-0.1, 0, 0)], [7.6, Vector3(0.35, 0, 0)]])
	_gira(kil, "Braccio_dx", [[0.0, Vector3.ZERO], [1.6, Vector3(-0.3, 0, 0)], [2.7, Vector3(-2.7, 0, 0.2)], [3.2, Vector3(-2.8, 0, 0.2)], [3.42, Vector3(-0.9, 0, -0.1)], [5.0, Vector3(-0.7, 0, 0)], [7.4, Vector3(-0.1, 0, 0)]])
	_k(corpo, "rotation", [[0.0, Vector3(-0.05, 0, 0)], [3.35, Vector3(-0.1, 0, 0)], [3.6, Vector3(0.3, 0, 0.1)], [6.5, Vector3(0.45, 0, 0.12)]])
	_gira(sig, "Testa", [[0.0, Vector3(-0.7, 0.1, 0.05)], [3.35, Vector3(-0.8, 0.05, 0.05)], [3.7, Vector3(0.2, 0, 0.1)], [6.0, Vector3(0.4, 0, 0.1)]])
	_gira(sig, "Braccio_sx", [[0.0, Vector3(-0.75, 0, 0.05)], [3.4, Vector3(-0.8, 0, 0.05)], [4.4, Vector3(-0.5, 0, 0)]])
	_gira(sig, "Avambraccio_sx", [[0.0, Vector3(-0.35, 0, 0)]])
	_gira(sig, "Braccio_dx", [[0.0, Vector3(0.12, 0, 0)]])
	_k(radice, "cenere", [[0.0, 0.0], [3.9, 0.0], [6.4, 1.0]], false, 1.0)
	_k(cen, "emitting", [[0.0, false], [3.9, true], [5.6, false]], true)
	_k(lc, "light_energy", [[0.0, 1.2], [5.9, 0.3], [6.1, 1.4], [7.4, 0.6], [8.4, 1.1], [9.4, 0.6], [10.4, 1.1], [11.4, 0.6], [12.5, 1.0]])
	_k(lc, "position", [[0.0, SIG + Vector3(0.6, 0.7, 0.35)], [6.0, SIG + Vector3(0.6, 0.7, 0.35)], [6.05, Vector3(-0.3, 0.4, 4.3)]])
	_camera([
		[0.0, 3.4, Vector3(-1.75, 0.75, 4.35), Vector3(0.6, 1.35, 3.8), 46.0, Vector3(-1.6, 0.7, 4.3), Vector3(0.5, 1.45, 3.8)],
		[3.4, 7.8, Vector3(0.35, 1.3, 7.0), Vector3(-0.3, 0.95, 3.4), 40.0, Vector3(0.3, 1.2, 6.6), Vector3(-0.3, 0.8, 3.4)],
		[7.8, 12.5, Vector3(-0.15, 0.55, 5.5), Vector3(-0.3, 0.12, 4.05), 38.0, Vector3(-0.25, 0.36, 4.85), Vector3(-0.33, 0.1, 4.05)],
	])
	_nero([[0.0, 0.0], [3.36, 0.0], [3.4, 1.0], [3.5, 1.0], [3.75, 0.0], [11.2, 0.0], [12.4, 1.0]])
	_parole([[0.0, ""]])
	_suoni([[0.2, "!impugna"], [3.25, "swing"], [3.4, "slam"], [4.0, "soul"], [6.3, "urto_metallo"], [7.8, "!posa"], [8.0, "evento_eco"]])
	_anteprima_cripta()
	_salva("cripta")


# ------------------------------------------------------------------ 1. l'anello si rompe
func _disco(nome: String, p: Vector3, lato: float, col: Color, morbido: bool) -> void:
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(0, 0, 0, 1))
	if morbido:
		gr.add_point(0.25, Color(0.3, 0.3, 0.3))
		gr.add_point(0.6, Color(0.05, 0.05, 0.05))
	else:
		gr.add_point(0.86, Color(1, 1, 1))
		gr.add_point(0.95, Color(0, 0, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = gr
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mt.disable_fog = true
	mt.albedo_texture = tex
	mt.albedo_color = col
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE * lato
	mi.mesh = qm
	mi.material_override = mt
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_metti(mi, radice, nome)
	mi.position = p


func _alba() -> void:
	_apri("alba", 2.6, 0.0, Vector2(1.35, 0.95), 0.285)
	radice.set("alba", true)
	var al := DirectionalLight3D.new()
	al.light_color = Color(1.0, 0.78, 0.56)
	al.light_energy = 4.0
	al.shadow_enabled = true
	_metti(al, radice, "SoleBasso")
	al.look_at_from_position(Vector3(40, 7.0, 3), Vector3.ZERO)
	_disco("SoleAlone", Vector3(145.0, 6.6, 12.8), 170.0, Color(0.55, 0.34, 0.2), true)
	_disco("SoleDisco", Vector3(145.0, 6.6, 12.8), 9.0, Color(1.0, 0.86, 0.66), false)
	_segno("Tomba", Vector3(1.0, 0, -0.8), PI / 2.0 + 0.25, "oggetto", ["tumulo", 3]).set_meta("terra", 0.0)
	_luce("LuceTomba", Vector3(-0.8, 1.6, 1.4), Color(1.0, 0.74, 0.52), 3.0, 6.0)
	var luce := {"chiave": Vector3(1.0, 0.25, 0.3), "filo": Color(0.3, 0.32, 0.5), "luce": 1.2}
	var kil := _figura("kilgore", "Kilgore", Vector3(0.25, 0, 0.75), 0.0, 1.0, luce)
	kil.set_meta("terra", 0.0)
	var cr: Node3D = _metti((load(DOVE + "cronotone.tscn") as PackedScene).instantiate(), radice, "CronotoneCroce")
	cr.position = Vector3(-0.34, 0.86, -0.14)
	cr.rotation = Vector3(0, 0.75, 0.2)      # il quadrante verso chi guarda
	cr.scale = Vector3.ONE * 2.0
	cr.set_meta("dramma", 0.6)
	cr.set_meta("chiave", Vector3(-0.8, 0.4, 0.5))
	var lc := _luce("LuceCronotone", Vector3(-0.6, 0.95, 0.1), Color(0.62, 0.78, 1.0), 0.0, 1.6)
	lc.shadow_enabled = false

	_nuova("alba", 27.0)
	var alla_croce := atan2(-0.34 - 0.25, -0.14 - 0.75)
	_k(cr, "visible", [[0.0, false], [9.6, true]], true)
	_k(_parte(kil, "Cronotone"), "visible", [[0.0, true], [9.6, false]], true)
	_k(kil, "rotation", [[0.0, Vector3(0, alla_croce, 0)], [12.9, Vector3(0, alla_croce, 0)], [13.0, Vector3(0, PI / 2.0 + 0.1, 0)]], false, 1.0)
	_k(kil, "position", [[0.0, Vector3(0.25, 0, 0.75)], [12.99, Vector3(0.25, 0, 0.75)]], false, 1.0)
	_cammina(kil, Vector3(0.7, 0, 0.8), Vector3(14.5, 0, 0.1), 13.0, 27.0)
	_gira(kil, "Corpo", [[0.0, Vector3(0.12, 0, 0)], [6.8, Vector3(0.14, 0, 0)], [8.6, Vector3(0.34, 0, 0)], [10.2, Vector3(0.34, 0, 0)], [11.8, Vector3(0.08, 0, 0)], [13.0, Vector3(0.08, 0, 0.03)]])
	_gira(kil, "Testa", [[0.0, Vector3(0.3, 0.15, 0)], [2.0, Vector3(0.34, 0.25, 0)], [4.4, Vector3(0.15, 0, 0)], [10.2, Vector3(0.2, 0, 0)], [12.0, Vector3(0.3, 0, 0)], [13.0, Vector3(0.0, 0, 0)], [18.0, Vector3(-0.08, 0, 0)]])
	_gira(kil, "Braccio_dx", [[0.0, Vector3(-1.0, 0, -0.1)], [2.6, Vector3(-1.1, 0, -0.1)], [5.0, Vector3(-0.6, 0, 0)], [6.8, Vector3(-0.6, 0, 0)], [8.6, Vector3(-1.35, 0, -0.15)], [10.0, Vector3(-1.3, 0, -0.15)], [11.6, Vector3(-0.1, 0, 0)]])
	_k(lc, "light_energy", [[0.0, 0.0], [9.5, 0.0], [9.8, 1.4], [16.0, 1.0], [20.0, 0.0]])
	var occhi := _parte(cr, "Occhi")
	if occhi != null:      # il quadrante si spegne
		_k(occhi, "visible", [[0.0, true], [19.6, false]], true)
	_camera([
		[0.0, 7.2, Vector3(-3.0, 1.5, 3.3), Vector3(0.3, 0.95, 0.2), 40.0, Vector3(-2.5, 1.4, 2.9), Vector3(0.2, 0.95, 0.2)],
		[7.2, 13.0, Vector3(-1.75, 1.15, 1.15), Vector3(-0.2, 0.9, 0.0), 42.0, Vector3(-1.6, 1.12, 1.0), Vector3(-0.25, 0.9, -0.05)],
		[13.0, 27.0, Vector3(-3.15, 1.2, 0.75), Vector3(3.0, 1.0, 0.4), 46.0, Vector3(-3.6, 1.35, 0.85), Vector3(3.0, 1.05, 0.4)],
	])
	_nero([[0.0, 1.0], [2.0, 0.0], [23.5, 0.0], [26.8, 1.0]])
	_parole([[0.0, ""]])
	_suoni([[9.6, "urto_metallo"], [19.6, "lume_spento"]])
	_anteprima_mondo()
	_salva("alba")


# ------------------------------------------------------------------ 2. l'anello continua
func _vespra() -> void:
	_apri("vespra", 2.0, 1.0, Vector2(1.45, 0.9), 0.9)
	var fuoco := Vector3(6.7, 0, 1.9)
	_segno("Pira", fuoco, 0.0, "oggetto", ["pira", 0]).set_meta("terra", 0.0)
	_segno("Fuoco", fuoco + Vector3(0, 0.1, 0), 0.0, "fiamma", 1.7).set_meta("terra", 0.1)
	var lf := _luce("LuceFuoco", Vector3(6.0, 2.4, 1.0), Color(1.0, 0.52, 0.22), 6.0, 14.0)
	var kil := _figura("kilgore", "Kilgore", Vector3(-0.75, 0, -0.6), PI / 2.0 - 0.45, 1.0, {"chiave": Vector3(0.9, 0.3, 0.5), "filo": Color(0.4, 0.45, 0.8), "dramma": 0.85, "luce": 2.0, "strati": [13]})
	var bim := _figura("bambina", "Bambina", Vector3(0.95, 0, 0.35), -PI / 2.0 - 0.35, 1.0, {"chiave": Vector3(-0.6, 0.4, 0.8), "filo": Color(0.9, 0.5, 0.25), "luce": 1.3, "strati": [12]})
	_luce("LuceBambina", Vector3(-0.6, 1.3, 1.8), Color(1.0, 0.8, 0.6), 4.0, 5.0, 12)
	_luce("LuceKilgore", Vector3(0.4, 1.9, 1.6), Color(1.0, 0.72, 0.5), 5.0, 6.0, 13)
	var lc := _luce("LuceCronotone", Vector3(-0.3, 1.0, -0.1), Color(0.62, 0.78, 1.0), 0.6, 1.8)
	lc.shadow_enabled = false
	kil.set_meta("terra", 0.0)
	bim.set_meta("terra", 0.0)

	_nuova("vespra", 26.0)
	var gente := [["contadina", 5.4, 3.7], ["contadino", 6.9, 0.0], ["fabbro", 8.4, 2.7], ["guardia", 5.0, 0.6], ["anziano", 7.6, 3.7], ["bambino", 5.9, 3.0]]
	for i in gente.size():
		var q: Array = gente[i]
		var p := Vector3(q[1], 0, q[2])
		var f := _figura(q[0], str(q[0]).capitalize(), p, atan2(fuoco.x - p.x, fuoco.z - p.z), 0.95, {"chiave": fuoco + Vector3(0, 1, 0) - p, "filo": Color(0.3, 0.35, 0.6), "dramma": 0.6})
		f.set_meta("terra", 0.0)
		var bk: Array = []
		var dk: Array = []
		var sk: Array = []
		var vk: Array = []
		var t := 0.0
		var passo := 0.62 + 0.07 * (i % 3)
		var n := i
		while t < 26.0:      # ballano piano, ognuno col suo tempo
			var s := 1.0 if n % 2 == 0 else -1.0
			bk.append([t, Vector3(-0.08, 0.12 * s, 0.13 * s)])
			dk.append([t, Vector3(-2.35 - 0.25 * s, 0, 0.35)])
			sk.append([t, Vector3(-2.2 + 0.3 * s, 0, -0.35)])
			vk.append([t, Vector3.ZERO])
			vk.append([t + passo * 0.5, Vector3(0, 0.05, 0)])
			t += passo
			n += 1
		_gira(f, "Corpo", bk)
		_gira(f, "Braccio_dx", dk)
		if q[0] != "contadina" and q[0] != "anziano":
			_gira(f, "Braccio_sx", sk)
		_k(f.get_node("Verso"), "position", vk)
	_gira(kil, "Corpo", [[0.0, Vector3(0.05, 0, 0)], [20.0, Vector3(0.05, 0, 0)], [22.0, Vector3(0.12, 0, 0)]])
	_gira(kil, "Testa", [[0.0, Vector3(0.38, -0.25, 0)], [9.4, Vector3(0.38, -0.25, 0)], [10.6, Vector3(0.34, 0, 0)], [18.4, Vector3(0.34, 0, 0)], [19.8, Vector3(0.42, -0.3, 0)]])
	_gira(kil, "Braccio_dx", [[0.0, Vector3(-1.15, 0, -0.1)], [10.4, Vector3(-1.1, 0, -0.1)], [12.0, Vector3(-0.8, 0, 0)], [18.4, Vector3(-0.8, 0, 0)], [19.8, Vector3(-1.2, 0, -0.1)]])
	var ferma := Vector3(0.95, 0, 0.35)
	_cammina(bim, Vector3(4.0, 0, 1.45), ferma, 5.6, 9.4)
	_k(bim, "position", [[0.0, Vector3(4.0, 0, 1.45)]])
	_gira(bim, "Testa", [[0.0, Vector3.ZERO], [9.0, Vector3(-0.1, 0, 0)], [10.4, Vector3(-0.38, 0, 0.06)], [14.0, Vector3(-0.38, 0, 0.16)], [20.0, Vector3(-0.36, 0, 0.1)]])
	_gira(bim, "Corpo", [[0.0, Vector3.ZERO], [5.6, Vector3(0.1, 0, 0)], [9.6, Vector3(-0.04, 0, 0)]])
	_k(lc, "light_energy", [[0.0, 0.5], [18.4, 0.6], [20.5, 2.4], [22.0, 1.4], [23.5, 2.6], [26.0, 1.6]])
	var fl: Array = []
	for i in 66:
		fl.append([i * 0.4, 6.0 + 0.7 * sin(i * 2.7) + 0.3 * sin(i * 5.1)])
	_k(lf, "light_energy", fl)
	_camera([
		[0.0, 5.4, Vector3(2.6, 1.5, 5.4), Vector3(6.6, 0.95, 1.7), 42.0, Vector3(2.1, 1.45, 4.9), Vector3(6.3, 0.95, 1.6)],
		[5.4, 10.6, Vector3(-3.5, 1.35, 1.9), Vector3(2.0, 0.95, -0.1), 40.0, Vector3(-3.1, 1.3, 1.75), Vector3(2.0, 0.95, -0.1)],
		[10.6, 16.0, Vector3(-1.1, 1.2, 0.9), Vector3(1.15, 0.75, 0.35), 40.0, Vector3(-0.75, 1.12, 0.8), Vector3(1.1, 0.78, 0.35)],
		[16.0, 21.4, Vector3(0.75, 0.75, 1.15), Vector3(-0.7, 1.25, -0.5), 44.0, Vector3(0.6, 0.78, 1.0), Vector3(-0.7, 1.28, -0.5)],
		[21.4, 26.0, Vector3(-3.2, 1.35, 1.85), Vector3(2.0, 0.95, 0.0), 40.0, Vector3(-4.6, 1.8, 2.4), Vector3(2.0, 0.95, 0.0)],
	])
	_nero([[0.0, 1.0], [1.4, 0.0], [23.6, 0.0], [25.8, 1.0]])
	_parole([[0.0, ""], [11.6, "BAMBINA: ALLORA SI PUO' NON MORIRE?"], [15.6, ""]])
	_suoni([[0.2, "bonfire"], [11.6, "page"], [20.0, "evento_eco"]])
	_anteprima_mondo()
	_salva("vespra")


# ------------------------------------------------------------------ 3. Kilgore diventa il Signore
func _trono() -> void:
	_apri("trono", 0.35, 1.0, Vector2(1.5, 0.75))
	var re := _figura("kilgore_trono", "KilgoreTrono", Vector3(0, 1.02, 0), 0.0, 1.0, {"chiave": Vector3(0.35, 0.5, 0.85), "filo": Color(0.8, 0.2, 0.15), "dramma": 0.85, "luce": 3.0, "strati": [14]})
	var kil := _figura("kilgore", "Kilgore", Vector3(0, 0, 2.7), 0.0, 1.0, {"chiave": Vector3(0.35, 0.5, 0.85), "filo": Color(0.8, 0.2, 0.15), "dramma": 0.85, "luce": 2.4, "strati": [14]})
	var gio := _figura("eroe", "Giovane", Vector3(8.6, 0, 5.0), -PI / 2.0, 0.95, {"chiave": Vector3(0.2, 0.6, 0.9), "filo": Color(0.6, 0.7, 1.0), "dramma": 0.8, "luce": 1.4, "strati": [13]})
	_luce("LuceTrono", Vector3(1.5, 4.0, 2.4), Color(0.95, 0.74, 0.75), 24.0, 8.0, 14)
	_luce("LuceSala", Vector3(0, 3.4, 2.6), Color(1.0, 0.36, 0.22), 2.2, 8.0)
	var lp := _luce("LucePorta", Vector3(9.4, 1.7, 5.2), Color(0.66, 0.74, 1.0), 0.0, 8.0)
	var st: Node3D = _metti(Marker3D.new(), radice, "Stanza")
	st.position = Vector3(0, 300, 0)

	_nuova("trono", 33.0)
	var morti := [["guardia", -1.75, 3.5], ["contadina", 1.7, 3.4], ["contadino", -3.0, 4.4], ["cacciatore", 2.95, 4.5], ["zombi", -1.5, 5.2], ["fabbro", 1.55, 5.3], ["scheletro", -4.1, 5.9],
			["ghoul", 4.0, 6.0], ["bambino", -2.6, 6.4], ["anziano", 2.75, 6.6], ["speziale", -1.25, 7.0], ["scheletro", 1.3, 7.2]]
	for i in morti.size():
		var q: Array = morti[i]
		var f := _figura(q[0], "Morto%d_%s" % [i, q[0]], Vector3(q[1], 0, q[2] - 0.35), PI - float(q[1]) * 0.12, 0.88, {"chiave": Vector3(float(q[1]) * -0.3, 0.7, -0.8), "filo": Color(0.25, 0.55, 0.35), "dramma": 0.75})
		_inginocchia(f, 1.6 + 0.33 * float((i * 5) % 12), 0.6 + 0.12 * (int(absf(float(q[1])) * 7.0) % 3), 0.45)
	_k(kil, "visible", [[0.0, true], [6.6, false]], true)
	_k(re, "visible", [[0.0, false], [6.6, true]], true)
	_gira(kil, "Testa", [[0.0, Vector3(0.2, 0, 0)], [3.0, Vector3(0.1, 0.2, 0)], [6.0, Vector3(0.05, -0.1, 0)]])
	_gira(kil, "Braccio_dx", [[0.0, Vector3(-0.1, 0, 0)]])
	# seduto; poi la mano va all'orlo del cappuccio e lo tira giu' sugli occhi
	_gira(re, "Testa", [[0.0, Vector3(0.05, 0.25, 0)], [11.6, Vector3(0.05, 0.25, 0)], [13.2, Vector3(0.3, 0.12, 0)], [15.0, Vector3(0.36, 0.05, 0)], [16.5, Vector3(0.14, 0.05, 0)], [24.6, Vector3(0.14, 0.05, 0)], [26.0, Vector3(0.1, 0.75, 0)]])
	_gira(re, "Braccio_dx", [[0.0, Vector3(-0.75, 0, 0.12)], [11.0, Vector3(-0.75, 0, 0.12)], [12.8, Vector3(-2.4, 0, 0.02)], [14.2, Vector3(-2.2, 0, 0.02)], [16.0, Vector3(-0.75, 0, 0.12)]])
	_gira(re, "Braccio_sx", [[0.0, Vector3(-0.45, 0, 0.45)]])
	_gira(re, "Corpo", [[0.0, Vector3.ZERO], [12.8, Vector3(0.05, 0, 0)], [16.0, Vector3.ZERO]])
	_k(gio, "visible", [[0.0, false], [17.6, true], [27.0, false]], true)
	_k(gio, "position", [[0.0, Vector3(9.6, 0, 5.0)]])
	_cammina(gio, Vector3(9.6, 0, 5.0), Vector3(6.4, 0, 5.0), 18.4, 22.8, -PI / 2.0)
	_gira(gio, "Testa", [[0.0, Vector3.ZERO], [22.6, Vector3(0, 0.3, 0)], [23.6, Vector3(-0.1, -0.2, 0)]])
	_k(lp, "light_energy", [[0.0, 0.0], [17.8, 0.0], [18.6, 9.0], [24.0, 9.0]])
	_camera([
		[0.0, 6.6, Vector3(1.7, 2.7, 9.3), Vector3(0.1, 1.2, 1.0), 40.0, Vector3(1.4, 2.4, 8.7), Vector3(0.1, 1.2, 1.0)],
		[6.6, 11.0, Vector3(-1.3, 2.3, 8.8), Vector3(0.0, 1.5, 0), 40.0, Vector3(-1.1, 2.1, 8.0), Vector3(0.0, 1.6, 0)],
		[11.0, 17.4, Vector3(0.9, 1.7, 4.4), Vector3(0, 2.0, 0), 40.0, Vector3(0.7, 1.8, 3.6), Vector3(0, 2.15, 0)],
		[17.4, 24.0, Vector3(-4.0, 2.1, 5.6), Vector3(6.0, 0.9, 4.9), 40.0, Vector3(-3.4, 2.0, 5.55), Vector3(6.0, 0.9, 4.9)],
		[24.0, 27.0, Vector3(0.45, 2.25, 2.3), Vector3(0, 2.25, 0), 34.0, Vector3(0.35, 2.25, 1.9), Vector3(0, 2.27, 0)],
		[27.0, 33.0, Vector3(0.2, 301.3, -0.6), Vector3(-1.1, 300.95, -4.2), 40.0, Vector3(-0.3, 301.25, -1.4), Vector3(-1.4, 301.0, -4.2)],
	])
	_nero([[0.0, 1.0], [1.4, 0.0], [31.0, 0.0], [32.8, 1.0]])
	_parole([[0.0, ""]])
	_suoni([[2.2, "rumble"], [6.6, "slam"], [12.8, "page"], [17.8, "porta_apre"], [27.0, "evento_eco"]])
	_anteprima_cripta()
	_salva("trono")


# ------------------------------------------------------------------ Ottavia, prima dello scontro
func _domani() -> void:
	_apri("domani", 0.3, 1.0, Vector2(1.5, 0.7))
	var ot := _figura("ottavia", "Ottavia", Vector3(0.3, 0, 5.4), 0.25, 1.0, {"chiave": Vector3(0.6, 0.6, 0.8), "filo": Color(0.5, 0.7, 1.0), "luce": 1.5, "strati": [12]})
	var kil := _figura("kilgore", "Kilgore", Vector3(2.1, 0, 7.9), PI + 0.6, 0.95, {"chiave": Vector3(-0.6, 0.4, -0.6), "filo": Color(0.45, 0.5, 0.85), "luce": 1.3, "strati": [13]})
	var sig := _figura("signore", "Signore", Vector3(-1.9, 0, 2.6), 0.5, 1.0, {"chiave": Vector3(0.6, 0.6, 0.7), "filo": Color(0.75, 0.2, 0.16), "luce": 1.0, "strati": [14]})
	_luce("LuceSala", Vector3(0, 2.8, 4.0), Color(1.0, 0.45, 0.3), 1.2, 6.0)
	_luce("LuceKilgore", Vector3(0.6, 2.0, 6.4), Color(0.7, 0.78, 1.0), 3.0, 4.0, 13)
	_luce("LuceSignore", Vector3(-0.7, 2.2, 4.4), Color(1.0, 0.6, 0.5), 2.0, 4.0, 14)
	var lo := _luce("LuceOttavia", Vector3(1.0, 1.7, 6.6), Color(0.72, 0.84, 1.0), 0.0, 5.0, 12)
	var sala := _luce("LuceFredda", Vector3(0.4, 1.5, 5.9), Color(0.6, 0.76, 1.0), 0.0, 4.5)

	_nuova("domani", 11.0)
	_k(ot, "visible", [[0.0, false], [1.8, true], [9.4, false]], true)
	_k(_parte(kil, "Cronotone"), "visible", [[0.0, false]], true)
	_k(_parte(sig, "Scoperto"), "visible", [[0.0, false]], true)
	_k(_parte(sig, "Coperto"), "visible", [[0.0, true]], true)
	for l: OmniLight3D in [lo, sala]:
		_k(l, "light_energy", [[0.0, 0.0], [1.6, 0.0], [2.0, 5.0 if l == lo else 2.6], [3.4, 3.4 if l == lo else 1.4], [9.0, 3.4 if l == lo else 1.4], [9.4, 0.0]])
	_gira(ot, "Testa", [[0.0, Vector3(0.25, 0, 0)], [2.6, Vector3(0.25, 0, 0)], [4.6, Vector3(-0.1, 0.05, 0.05)], [8.6, Vector3(-0.05, 0, 0.14)]])
	_gira(sig, "Testa", [[0.0, Vector3(0.1, 0.1, 0)]])
	_gira(kil, "Testa", [[0.0, Vector3(0.05, 0, 0)], [2.0, Vector3(0.05, 0, 0)], [2.8, Vector3(0.12, 0, 0.05)]])
	_camera([
		[0.0, 4.6, Vector3(1.2, 1.7, 9.9), Vector3(0.2, 1.0, 4.4), 42.0, Vector3(1.05, 1.6, 9.5), Vector3(0.1, 1.0, 4.4)],
		[4.6, 9.2, Vector3(1.05, 1.0, 7.1), Vector3(0.28, 0.98, 5.4), 38.0, Vector3(0.95, 1.0, 6.9), Vector3(0.28, 1.0, 5.4)],
		[9.2, 11.0, Vector3(1.05, 1.6, 9.5), Vector3(0.1, 1.0, 4.4), 42.0, Vector3(1.0, 1.55, 9.3), Vector3(0.1, 1.0, 4.4)],
	])
	_nero([[0.0, 1.0], [0.7, 0.0], [10.2, 0.0], [10.9, 1.0]])
	_parole([[0.0, ""], [5.3, "OTTAVIA: ADESSO E' DOMANI."], [8.6, ""]])
	_suoni([[1.7, "evento_eco"], [5.3, "page"], [9.3, "gigowatt_rintocco"]])
	_anteprima_cripta()
	_salva("domani")
