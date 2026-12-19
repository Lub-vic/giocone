extends "deserto.gd"
## SCRIVE LE SCENE DELLA CAMPANA (fine fase 1):
##   scenes/campana/torre.tscn     la torre con la campana e il bosco: sta nel mondo, sull'altura
##   scenes/campana/cutscene.tscn  le visioni e la regia (AnimationPlayer "finale"), da ritoccare in Godot
## ATTENZIONE: rilanciarlo riscrive le due scene, comprese le modifiche fatte a mano.
##   godot --path godot -s res://scripts/campana_build/cuoci.gd

const DIR := "res://scenes/campana/"
const DURATA := 27.0
## la porta (dove sta l'oggetto "campana" della logica) rispetto al centro della torre, in celle
const PORTA := Vector2(0.5, 4.5)

var gruppi := {}
var perno: Node3D
var lumi: Array = []


func _nuovi(prima: int) -> Array:
	return sk.vp.get_children().slice(prima).filter(func(n): return not n.is_queued_for_deletion())


func _lontano(c: Vector2, verso: Vector2, _c := false) -> void:
	if gruppi.is_empty():
		var prima: int = sk.vp.get_child_count()
		morto = false
		solo_monti = true
		super._lontano(c, verso, false)
		solo_monti = false
		gruppi["Presente"] = _nuovi(prima)
		return
	super._lontano(c, verso, _c)


func _campana(c: Vector2) -> void:
	var prima: int = sk.vp.get_child_count()
	super._campana(c)
	var tutti: Array = sk.vp.get_children().slice(prima)
	perno = Node3D.new()
	sk.vp.add_child(perno)
	perno.position = Vector3(c.x, sk.elev_at(c.x, c.y) + 22 * 0.55 + 0.7, c.y)
	for i in tutti.size():
		if i < 2:
			(tutti[i] as Node).reparent(perno)
		else:
			lumi.append(tutti[i])


func _paese(c: Vector2, verso: Vector2) -> void:
	var prima: int = sk.vp.get_child_count()
	super._paese(c, verso)
	gruppi["Presente"].append_array(_nuovi(prima))


func _costruttore():
	var o = load("res://scripts/w3d_build.gd").new()
	o.auto_mat = true
	o.sat = 1.3
	o.con = 1.25
	return o


## il bosco attorno alla torre; "arido" = solo alberi secchi e pietre. Torna [mesh, ingombri]
func _bosco(c: Vector2, verso: Vector2, arido: bool) -> Array:
	rn.seed = 7
	var via = _costruttore()
	_torre(via, c)        # consuma gli stessi numeri a caso della torre: il bosco resta quello approvato
	var o = _costruttore()
	var og = load("res://scripts/oggetti_scene.gd")
	var cols: Array = []
	for i in 260:
		var ang := rn.randf() * TAU
		var d := rn.randf_range(8.0, 34.0)
		var p := c + Vector2(cos(ang), sin(ang)) * d
		var tipo: String = ["pino", "pino", "albero_secco", "masso", "masso", "cespuglio", "lapide", "lapide_spezzata", "croce"][rn.randi() % 9]
		if d > 20.0 and tipo.begins_with("lapide"):
			tipo = "pino"
		if arido:
			tipo = "masso" if i % 3 == 0 else "albero_secco"
		if (p - c).dot(-verso) > 0.0 and absf((p - c).cross(verso)) < 7.0:
			continue
		# davanti alla porta si passa
		if absf(p.x - c.x) < 3.0 and p.y > c.y and p.y < c.y + 16.0:
			continue
		if og.ha(tipo):
			og.metti(o, tipo, Transform3D(Basis(Vector3.UP, rn.randf_range(-0.4, 0.4)), Vector3(p.x, 0.0, p.y)), p, rn, [], [], true)
			if tipo != "cespuglio":
				cols.append([p - c - PORTA, Vector2(0.35, 0.35)])
	return [o.mesh(), cols]


func _salva_mesh(mesh: Mesh, nome: String) -> Mesh:
	var path := DIR + "mesh/" + nome + ".res"
	ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	mesh.take_over_path(path)
	return mesh


func _nodo(padre: Node, nome: String, radice: Node, n: Node = null) -> Node:
	if n == null:
		n = Node3D.new()
	if n.get_parent() != null:
		n.get_parent().remove_child(n)
	n.name = nome
	padre.add_child(n)
	n.owner = radice
	return n


func _mesh_nodo(padre: Node, nome: String, radice: Node, mesh: Mesh, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.extra_cull_margin = 80.0
	_nodo(padre, nome, radice, mi)
	return mi


func _salva_scena(radice: Node, file: String) -> void:
	var ps := PackedScene.new()
	ps.pack(radice)
	print("SALVO ", file, " -> ", ResourceSaver.save(ps, DIR + file))


func _anima(_m, _cam: Camera3D, c: Vector2, verso: Vector2, viva: MeshInstance3D) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR + "mesh"))
	viva.queue_free()
	var elev_c: float = sk.elev_at(c.x, c.y)
	var origine := Vector3(c.x, elev_c, c.y)
	# ---- citta', capovolta, deserto, e la finestra rimasta
	var prima: int = sk.vp.get_child_count()
	rn.seed = 11
	_lontano(c, verso, true)
	gruppi["Citta"] = _nuovi(prima)
	var palazzi: MeshInstance3D = gruppi["Citta"][-4]
	_salva_mesh(palazzi.mesh, "citta")
	var sopra := MeshInstance3D.new()
	sopra.mesh = palazzi.mesh
	sopra.material_override = palazzi.material_override
	sopra.extra_cull_margin = 400.0
	sk.vp.add_child(sopra)
	sopra.scale.y = -1.0
	sopra.position.y = 2.0 * (elev_c + 14.0)
	gruppi["Capovolta"] = [sopra]
	prima = sk.vp.get_child_count()
	rn.seed = 11
	morto = true
	super._lontano(c, verso, true)
	gruppi["Deserto"] = _nuovi(prima)
	prima = sk.vp.get_child_count()
	_resto(c, verso)
	gruppi["Resto"] = _nuovi(prima)

	# ---- la torre del mondo
	var porta := Vector3(-(c.x + PORTA.x), 0.0, -(c.y + PORTA.y))
	var torre := Node3D.new()
	torre.name = "Torre"
	rn.seed = 7
	var o = _costruttore()
	_torre(o, c)
	_mesh_nodo(torre, "Pietre", torre, _salva_mesh(o.mesh(), "torre"), porta)
	var bosco := _bosco(c, verso, false)
	_mesh_nodo(torre, "Bosco", torre, _salva_mesh(bosco[0], "bosco"), porta)
	var camp = _costruttore()
	var alto := 22 * 0.55
	var bronzo := Color(0.62, 0.45, 0.16)
	camp.cyl(Transform3D(Basis(), Vector3(c.x, alto - 1.5, c.y)), 1.55, 1.2, 0.35, 14, bronzo.darkened(0.2))
	camp.cyl(Transform3D(Basis(), Vector3(c.x, alto - 1.15, c.y)), 1.2, 0.8, 1.3, 14, bronzo)
	camp.cyl(Transform3D(Basis(), Vector3(c.x, alto + 0.15, c.y)), 0.8, 0.45, 0.55, 14, bronzo.lightened(0.1))
	_mesh_nodo(torre, "Campana", torre, _salva_mesh(camp.mesh(), "campana"), porta)
	var cols: Array = [[-PORTA, Vector2(3.6, 3.6)]]
	cols.append_array(bosco[1])
	torre.set_meta("cols", cols)
	_salva_scena(torre, "torre.tscn")

	# ---- la cutscene
	var cine := Node3D.new()
	cine.name = "CampanaCine"
	cine.set_script(load("res://scripts/campana_cine.gd"))
	var quota: Node3D = _nodo(cine, "Quota", cine)
	var contati := {}
	for nome: String in ["Presente", "Citta", "Capovolta", "Deserto", "Resto"]:
		var g: Node3D = _nodo(quota, nome, cine)
		g.visible = nome == "Presente"
		var i := 0
		for n: Node3D in gruppi[nome]:
			var dove: Vector3 = n.position - origine
			if n is MeshInstance3D and n.mesh is ArrayMesh and n.mesh.resource_path == "":
				contati[nome] = int(contati.get(nome, 0)) + 1
				_salva_mesh(n.mesh, "%s_%d" % [nome.to_lower(), contati[nome]])
			_nodo(g, "p%d" % i, cine, n)
			n.position = dove
			i += 1
	var batt: Node3D = _nodo(quota, "Campana", cine, perno)
	batt.position -= origine
	var i := 0
	for n: Node3D in batt.get_children():
		n.owner = cine
		n.position = n.position      # gia' relativa al perno
		n.name = "bronzo%d" % i
		i += 1
	var luci: Node3D = _nodo(quota, "Lumi", cine)
	i = 0
	for n: Node3D in lumi:
		var dove: Vector3 = n.position - origine
		_nodo(luci, "l%d" % i, cine, n)
		n.position = dove
		i += 1
	var arido := _bosco(c, verso, true)
	var secco := _mesh_nodo(cine, "Secco", cine, _salva_mesh(arido[0], "bosco_secco"), Vector3(-c.x, 0.0, -c.y))
	secco.visible = false
	var camera := Camera3D.new()
	camera.far = 500.0
	_nodo(quota, "Camera", cine, camera)
	var anteprima: Node3D = (load(DIR + "torre.tscn") as PackedScene).instantiate()
	_nodo(cine, "Torre", cine, anteprima)
	anteprima.position = Vector3(PORTA.x, 0.0, PORTA.y)
	_schermo(cine)
	for voce: Array in [["Rintocco", "res://audio/sogno/campana.wav"], ["Tuono", "res://audio/meteo/tuono_2.mp3"]]:
		var s := AudioStreamPlayer.new()
		s.stream = load(voce[1])
		s.max_polyphony = 5
		_nodo(cine, voce[0], cine, s)
	_regia(cine, camera, c, verso, elev_c)
	cine.set_meta("verso", verso)
	_salva_scena(cine, "cutscene.tscn")
	print("FINE")
	quit()


## il palazzo con una finestra accesa, rimasto nella valle
func _resto(c: Vector2, verso: Vector2) -> void:
	var lato := Vector2(-verso.y, verso.x)
	var p: Vector2 = c + verso * 46.0 + lato * 19.0
	var y: float = sk.elev_at(c.x, c.y) - 9.0
	var pezzo := func(s: Vector3, col: Color, dove: Vector3) -> void:
		var b := BoxMesh.new()
		b.size = s
		_metti(b, _piatto(col), dove)
	pezzo.call(Vector3(3.0, 17.0, 3.0), Color(0.035, 0.055, 0.095), Vector3(p.x, y + 6.0, p.y))
	for fila in 9:
		for col in 3:
			pezzo.call(Vector3(0.4, 0.65, 0.4), Color(0.09, 0.13, 0.2), Vector3(p.x - verso.x * 1.38, y + 2.0 + fila * 1.35, p.y - verso.y * 1.38) + Vector3(lato.x, 0, lato.y) * (col - 1) * 0.8)
	for q: Array in [[Vector3(3.4, 0.35, 3.4), 14.6], [Vector3(2.0, 1.4, 2.0), 15.4], [Vector3(0.18, 3.4, 0.18), 17.6]]:
		pezzo.call(q[0], Color(0.05, 0.075, 0.12), Vector3(p.x, y + q[1], p.y))
	pezzo.call(Vector3(0.7, 0.9, 0.7), Color(1.0, 0.8, 0.35), Vector3(p.x - verso.x * 1.4, y + 12.5, p.y - verso.y * 1.4))


func _schermo(cine: Node) -> void:
	var strato := CanvasLayer.new()
	strato.layer = 30
	_nodo(cine, "Schermo", cine, strato)
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform sampler2D schermo : hint_screen_texture, filter_linear;
uniform float botta = 0.0;
uniform float bianco = 0.0;
float h(float x) { return fract(sin(x * 127.1) * 43758.5453); }
void fragment() {
	vec2 d = SCREEN_UV - 0.5;
	float riga = floor(SCREEN_UV.y * 45.0);
	float salto = step(1.0 - 0.25 * botta, h(riga + floor(TIME * 24.0))) * (h(riga * 3.1) - 0.5) * 0.1 * botta;
	vec3 col = vec3(0.0);
	for (int i = 0; i < 10; i++) {
		vec2 q = 0.5 + d * (1.0 - float(i) * 0.016 * botta) + vec2(salto, 0.0);
		float sp = 0.01 * botta;
		col += vec3(texture(schermo, q + d * sp).r, texture(schermo, q).g, texture(schermo, q - d * sp).b);
	}
	col /= 10.0;
	col += col * botta * 0.5;
	COLOR = vec4(mix(col, vec3(1.0), bianco), 1.0);
}
"""
	var mt := ShaderMaterial.new()
	mt.shader = sh
	mt.set_shader_parameter("botta", 0.0)
	mt.set_shader_parameter("bianco", 0.0)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.material = mt
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nodo(strato, "Effetto", cine, r)
	for y: float in [0.0, 1.0]:
		var barra := ColorRect.new()
		barra.color = Color.BLACK
		barra.anchor_right = 1.0
		barra.anchor_top = y * 0.9
		barra.anchor_bottom = y * 0.9 + 0.1
		_nodo(strato, "Barra%d" % int(y), cine, barra)
	var nero := ColorRect.new()
	nero.set_anchors_preset(Control.PRESET_FULL_RECT)
	nero.color = Color.BLACK
	_nodo(strato, "Nero", cine, nero)


func _traccia(an: Animation, path: String, chiavi: Array, discreta := false) -> void:
	var t := an.add_track(Animation.TYPE_VALUE)
	an.track_set_path(t, path)
	if discreta:
		an.value_track_set_update_mode(t, Animation.UPDATE_DISCRETE)
	else:
		an.track_set_interpolation_type(t, Animation.INTERPOLATION_LINEAR)
	for k: Array in chiavi:
		an.track_insert_key(t, k[0], k[1])


## la regia: stacchi, camera, rintocchi, lampi
func _regia(cine: Node, camera: Camera3D, c: Vector2, verso: Vector2, elev_c: float) -> void:
	var scaletta: Array = [[0.0, "Presente", "arrivo"], [4.0, "Presente", "basso"], [4.9, "Citta", "largo"], [7.4, "Presente", "basso"],
		[8.9, "Capovolta", "basso"], [11.6, "Presente", "largo"], [12.9, "Deserto", "largo"], [15.7, "Presente", "basso"]]
	var t := 16.3
	var passo := 0.5
	var k := 0
	while t < 19.8:
		scaletta.append([t, ["Citta", "Capovolta", "Deserto"][k % 3], ["basso", "largo"][(k / 2) % 2]])
		t += passo
		passo = maxf(passo * 0.86, 0.1)
		k += 1
	var fine := t
	scaletta.append([fine, "Resto", "fine"])
	var an := Animation.new()
	an.length = DURATA
	var accesi := {"Presente": ["Presente"], "Citta": ["Citta"], "Capovolta": ["Presente", "Capovolta"], "Deserto": ["Deserto"], "Resto": ["Presente", "Resto"]}
	var vis := {"Presente": [], "Citta": [], "Capovolta": [], "Deserto": [], "Resto": []}
	var terra: Array = []
	var pos: Array = []
	var rot: Array = []
	var fov: Array = []
	var rintocchi: Array = [[4.1, "rintocco", [1.0]], [7.6, "rintocco", [1.0]], [11.8, "rintocco", [1.0]], [15.9, "rintocco", [1.0]]]
	var botta: Array = [[0.0, 0.0]]
	var bianco: Array = [[0.0, 0.0]]
	var lato := Vector2(-verso.y, verso.x)
	var cima := Vector3(c.x, elev_c, c.y)
	for i in scaletta.size():
		var da: float = scaletta[i][0]
		var a: float = scaletta[i + 1][0] if i + 1 < scaletta.size() else DURATA
		var mondo: String = scaletta[i][1]
		var visione := mondo in ["Citta", "Capovolta", "Deserto"]
		for nome: String in vis:
			vis[nome].append([da, nome in accesi[mondo]])
		terra.append([da, mondo != "Deserto"])
		if visione:
			rintocchi.append([da, "tuono", [1.0 if da < 16.0 else 1.5]])
			botta.append_array([[da - 0.001, 0.0], [da, 1.0], [minf(da + 0.36, a - 0.002), maxf(0.0, 1.0 - (a - da) * 2.8)]])
		else:
			botta.append([da, 0.0])
		if da > 4.5 and da < fine:
			bianco.append_array([[da - 0.001, 0.0], [da, 1.0], [minf(da + 0.18, a - 0.002), maxf(0.0, 1.0 - (a - da) * 5.5)]])
		var passi := 4 if scaletta[i][2] in ["fine", "arrivo"] else 2
		for n in passi:
			var u := n / float(passi - 1)
			var quando := lerpf(da, a - 0.002, u)
			var v: Array
			match scaletta[i][2]:
				"arrivo": v = [lerpf(46.0, 33.0, u), lerpf(10.0, 12.0, u), 9.0, 54.0, lerpf(16.0, 9.0, u)]
				"basso": v = [lerpf(22.0, 18.5, u), 1.7, 8.5, 70.0, -6.0]
				"largo": v = [lerpf(36.0, 31.0, u), 13.0, 9.0, lerpf(58.0, 50.0, u), lerpf(11.0, 7.0, u)]
				_:
					var j := smoothstep(0.0, 1.0, u)
					v = [lerpf(27.0, 40.0, j), lerpf(13.0, 17.0, j), lerpf(9.5, 11.5, j), 54.0, 9.0]
			var q: Vector2 = c - verso * float(v[0]) + lato * float(v[4])
			var qui := Vector3(q.x, maxf(elev_c + float(v[1]), sk.elev_at(q.x, q.y) + 1.6), q.y) - cima
			var verso_dove := Vector3(0, float(v[2]), 0)
			pos.append([quando, qui])
			rot.append([quando, Basis.looking_at(verso_dove - qui).get_euler()])
			fov.append([quando, v[3]])
	bianco.append_array([[fine - 0.8, 0.0], [fine - 0.01, 1.0], [fine, 1.0], [fine + 1.1, 0.0]])
	bianco.sort_custom(func(x, y): return x[0] < y[0])
	for nome: String in vis:
		_traccia(an, "Quota/%s:visible" % nome, vis[nome], true)
	_traccia(an, ".:terreno", terra, true)
	_traccia(an, "Quota/Camera:position", pos)
	_traccia(an, "Quota/Camera:rotation", rot)
	_traccia(an, "Quota/Camera:fov", fov)
	var suono: Array = []
	for n in int((fine - 3.8) / 0.15) + 1:
		var q := 3.8 + n * 0.15
		suono.append([q, Vector3(0, 0, sin((q - 4.0) * 3.0) * 0.55 * smoothstep(3.8, 4.4, q))])
	suono.append([fine, Vector3.ZERO])
	_traccia(an, "Quota/Campana:rotation", suono)
	_traccia(an, "Schermo/Effetto:material:shader_parameter/botta", botta)
	_traccia(an, "Schermo/Effetto:material:shader_parameter/bianco", bianco)
	_traccia(an, "Schermo/Nero:color", [[0.0, Color.BLACK], [1.2, Color(0, 0, 0, 0)], [DURATA - 1.1, Color(0, 0, 0, 0)], [DURATA - 0.3, Color.BLACK]])
	var mt := an.add_track(Animation.TYPE_METHOD)
	an.track_set_path(mt, ".")
	for r: Array in rintocchi:
		an.track_insert_key(mt, r[0], {"method": r[1], "args": r[2]})
	var lib := AnimationLibrary.new()
	lib.add_animation("finale", an)
	var regia := AnimationPlayer.new()
	_nodo(cine, "Regia", cine, regia)
	regia.add_animation_library("", lib)
	# la prima inquadratura, per vederla nell'editor
	camera.position = pos[0][1]
	camera.rotation = rot[0][1]
	camera.fov = fov[0][1]
