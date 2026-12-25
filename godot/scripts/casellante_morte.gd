extends "res://scripts/casellante_trasforma.gd"
## LA MORTE del Casellante (24 dicembre): la trasformazione al contrario. Alza la sbarra per l'ultimo colpo e il ferro lo
## tradisce; il cannone scoppia, cade in ginocchio, il semaforo che ha sulla schiena diventa verde: si passa. Il futuro si
## stacca da lui, torna il vecchio e tornano i colori. Le due monete che aveva sugli occhi cadono e rotolano fino a Kilgore:
## stavolta il pedaggio lo paga lui. Poi e' cenere; restano cappello, bastone e monete.
## Scrive SOLO la mossa "morte" (e i pezzi che cadono) in casellante.tscn e la timeline "morte" di cutscene.tscn.
## Uso: godot --headless --path . --script res://scripts/casellante_morte.gd   (-- --solocamera: tocca solo la regia)
## ATTENZIONE: rilanciarlo cancella i ritocchi fatti nell'editor a queste due animazioni.

const FINE := 16.4
const SCOPPIO := 2.58
const VERDE := 5.9
const VOLTO := 9.0          # stacco: dal mostro al vecchio
const OCCHI := 10.75        # le monete cadono
const ARRIVO := 12.45
const POLVERE := 13.35
const SPARITO := 15.5

const SUONI_M := [[0.05, "urto_metallo"], [0.75, "aracron_tubo_carica"], [1.45, "rottura_molle"], [2.1, "aracron_tubo_carica"], [SCOPPIO, "boom_big"], [2.62, "rottura_metallo"], [3.05, "urto_metallo"],
	[4.0, "slam"], [4.08, "urto_metallo"], [5.1, "zap"], [5.45, "aracron_occhio_spento"], [VERDE, "evento_eco"], [6.75, "rottura_molle"], [6.95, "urto_metallo"], [7.2, "rottura_metallo"], [7.5, "urto_metallo"],
	[7.9, "aracron_tubo_rotto"], [8.3, "rottura_metallo"], [8.6, "urto_metallo"], [11.2, "buy"], [11.55, "soul"], [14.62, "urto_molle"], [15.05, "urto_legno"]]
const BOTTI_M := [0.05, SCOPPIO, 4.0, 7.9]


func _initialize() -> void:
	sh = load("res://shaders/disegno.gdshader")
	rng.seed = 57
	root_n = (load(OUT) as PackedScene).instantiate()
	var lib := (root_n.get_node("Mosse") as AnimationPlayer).get_animation_library("")
	if not OS.get_cmdline_user_args().has("--solocamera"):
		_applica_primo(lib.get_animation("antico"))
		_cadono_nodi()
		var an := _fai()
		if lib.has_animation("morte"):
			lib.remove_animation("morte")
		lib.add_animation("morte", an)
		# nelle altre mosse quello che cade non si vede, e la cenere e' spenta
		for m in lib.get_animation_list():
			if m == &"morte":
				continue
			var a := lib.get_animation(m)
			for n in ["CadutaCappello", "CadutaBastone", "CadutaCannone"]:
				_vis(a, n, [[0.0, false]])
			_togli(a, "Cenere:quanto")
			a.track_insert_key(_discreta(a, "Cenere:quanto"), 0.0, -1.0)
			if m != &"trasforma":
				for i in FERRI:
					_vis(a, "Ferraglia/F%d" % i, [[0.0, false]])
		_applica_primo(lib.get_animation("antico"))
		var ps := PackedScene.new()
		ps.pack(root_n)
		print("CASELLANTE salvato: ", error_string(ResourceSaver.save(ps, OUT)))
	_regia(lib.get_animation("morte"), "morte", _piani_m(), [[0.0, 1.0], [9.35, 0.8], [9.7, 0.6], [10.0, 0.42], [10.35, 0.25], [10.7, 0.12], [11.0, 0.0]], SUONI_M, BOTTI_M, [[0.0, 0.0], [VERDE, 1.0], [8.75, 0.0]])
	root_n.free()
	quit()


# ------------------------------------------------------------------ i pezzi che restano per terra
func _copia(da: Node, nome: String) -> Node3D:
	var n := _nodo(root_n, nome)
	n.add_child(da.duplicate())
	var figlio := n.get_child(0) as Node3D
	figlio.transform = Transform3D.IDENTITY
	figlio.visible = true
	n.visible = false
	return n


func _finisci(n: Node3D) -> void:      # materiali suoi: la cenere del corpo non li tocca
	var fatti := {}
	for q: Node in n.find_children("*", "", true, false):
		q.owner = root_n
		if q is MeshInstance3D and q.material_override != null:
			if not fatti.has(q.material_override):
				fatti[q.material_override] = q.material_override.duplicate()
			q.material_override = fatti[q.material_override]


func _cadono_nodi() -> void:
	for q in ["CadutaCappello", "CadutaBastone", "CadutaCannone", "Cenere"]:
		if root_n.has_node(q):
			root_n.get_node(q).free()
	_finisci(_copia(root_n.get_node(TESTA + "/Berretto"), "CadutaCappello"))
	_finisci(_copia(root_n.get_node(AS + "/Cannone"), "CadutaCannone"))
	var ba := _nodo(root_n, "CadutaBastone")
	for q in ["Impugnatura", "Legno"]:
		ba.add_child(root_n.get_node(SB + "/" + q).duplicate())
	ba.visible = false
	_finisci(ba)
	for i in 2:
		_finisci(root_n.get_node("Caduta%d" % i))
	var ce := _nodo(root_n, "Cenere")
	ce.set_script(load("res://scripts/casellante_cenere.gd"))
	var volo := CPUParticles3D.new()
	volo.name = "Volo"
	volo.emitting = false
	volo.amount = 260
	volo.lifetime = 2.4
	volo.randomness = 0.6
	volo.local_coords = false
	volo.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	volo.emission_box_extents = Vector3(0.45, 0.35, 0.4)
	volo.direction = Vector3(-0.8, 0.35, 0.5)      # il vento, via da Kilgore
	volo.spread = 24.0
	volo.initial_velocity_min = 0.5
	volo.initial_velocity_max = 1.5
	volo.gravity = Vector3(-0.7, 0.18, 0.35)
	volo.scale_amount_min = 0.5
	volo.scale_amount_max = 1.5
	var qm := BoxMesh.new()
	qm.size = Vector3.ONE * 0.065
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = Color(0.42, 0.41, 0.41)
	qm.material = mt
	volo.mesh = qm
	volo.position = Vector3(0.2, 1.8, 0)
	ce.add_child(volo)
	volo.owner = root_n


# ------------------------------------------------------------------ la mossa
func _chiavi_m() -> Array:
	var gin := func(c: Dictionary) -> Dictionary:
		var p := _posa({"q": 1.3, "cd": 8.0, "sd": -87.0, "cs": 86.0, "ss": -3.0, "rosso": true})
		p.merge(c, true)
		return p
	# il bastone dritto, piantato davanti: ci si regge
	var regge := {"bd": 40.0, "ad": 84.0, "bdx": 16.0, "sbarra": 176.0}
	var v := func(c: Dictionary) -> Dictionary:
		var p: Dictionary = gin.call(regge)
		p.merge(c, true)
		return p
	var crolla := {"q": 1.2, "b": -70.0, "arco": -20.0, "tx": 24.0, "testa": 30.0, "bs": 30.0, "as": 36.0, "mb": -30.0}
	return [
		# il colpo lo ributta indietro
		[0.0, _mostro()], [0.14, _posa({"q": 2.2, "x": -0.5, "b": 14.0, "arco": 16.0, "tw": -20.0, "testa": -40.0, "collo": 10.0, "tx": 20.0, "bs": -40.0, "as": -10.0, "bsx": 54.0, "bd": -30.0, "ad": 10.0, "bdx": 50.0, "sbarra": 110.0, "mb": -74.0, "cd": 30.0, "sd": -10.0, "cs": -34.0, "ss": -40.0, "rosso": true}), "urto"],
		[0.6, _posa({"q": 1.98, "x": -0.42, "b": -44.0, "tw": 10.0, "testa": 14.0, "tx": -30.0, "bs": 10.0, "as": 40.0, "bd": 20.0, "ad": 70.0, "sbarra": 130.0, "mb": -30.0, "cd": 40.0, "sd": -22.0, "cs": -26.0, "ss": -54.0, "rosso": true})],
		# alza la sbarra per l'ultima mazzata... e resta li', bloccato
		[1.15, _posa({"q": 2.28, "x": -0.35, "b": 2.0, "arco": 14.0, "testa": -16.0, "bd": 164.0, "ad": 186.0, "sbarra": 204.0, "bs": 40.0, "as": 60.0, "bsx": 30.0, "mb": -66.0, "cd": 22.0, "sd": -8.0, "cs": -22.0, "ss": -30.0, "rosso": true})],
		[1.45, _posa({"q": 2.26, "x": -0.36, "b": 6.0, "arco": 16.0, "tw": -6.0, "testa": -20.0, "bd": 168.0, "ad": 192.0, "sbarra": 214.0, "bs": 34.0, "as": 40.0, "bsx": 34.0, "mb": -40.0, "cd": 24.0, "sd": -10.0, "cs": -22.0, "ss": -32.0, "rosso": true}), "urto"],
		# allora punta il cannone
		[2.05, _posa({"q": 2.08, "x": -0.3, "b": -24.0, "tw": 14.0, "testa": 6.0, "bs": 66.0, "as": 74.0, "bsx": 18.0, "bd": 120.0, "ad": 130.0, "sbarra": 170.0, "mb": -30.0, "cd": 34.0, "sd": -18.0, "cs": -26.0, "ss": -46.0, "rosso": true})],
		[2.5, _posa({"q": 2.02, "x": -0.28, "b": -32.0, "tw": 16.0, "testa": 14.0, "bs": 70.0, "as": 78.0, "bsx": 16.0, "bd": 110.0, "ad": 124.0, "sbarra": 160.0, "mb": -14.0, "cd": 38.0, "sd": -20.0, "cs": -28.0, "ss": -50.0, "rosso": true})],
		[2.68, _posa({"q": 2.16, "x": -0.5, "b": 18.0, "arco": 20.0, "tw": -34.0, "testa": -36.0, "tx": 26.0, "bs": -50.0, "as": -20.0, "bsx": 70.0, "bd": 60.0, "ad": 80.0, "bdx": 40.0, "sbarra": 120.0, "mb": -78.0, "cd": 26.0, "sd": -14.0, "cs": -34.0, "ss": -44.0, "rosso": true}), "urto"],
		[3.3, _posa({"q": 1.98, "x": -0.44, "b": -40.0, "tw": -8.0, "testa": 16.0, "tx": -26.0, "bs": 20.0, "as": 70.0, "bsx": 10.0, "bd": 20.0, "ad": 60.0, "sbarra": 100.0, "mb": -44.0, "cd": 40.0, "sd": -26.0, "cs": -24.0, "ss": -54.0, "rosso": true})],
		# le gambe cedono
		[3.72, gin.call({"q": 1.8, "x": -0.2, "b": -30.0, "testa": 0.0, "bs": 20.0, "as": 60.0, "bd": 30.0, "ad": 70.0, "sbarra": 90.0, "mb": -50.0, "cd": 30.0, "sd": -60.0, "cs": 60.0, "ss": -30.0})],
		[4.0, gin.call({"q": 1.22, "b": -74.0, "arco": -18.0, "testa": 34.0, "tx": 20.0, "bs": 44.0, "as": 26.0, "bsx": 22.0, "bd": 56.0, "ad": 44.0, "bdx": 26.0, "sbarra": 92.0, "mb": -30.0}), "urto"],
		[4.6, gin.call({"q": 1.28, "b": -62.0, "arco": -14.0, "testa": 26.0, "tx": -10.0, "bs": 40.0, "as": 30.0, "bsx": 22.0, "bd": 54.0, "ad": 46.0, "bdx": 26.0, "sbarra": 92.0, "mb": -44.0})],
		[5.5, gin.call(crolla.merged({"bd": 54.0, "ad": 46.0, "bdx": 26.0, "sbarra": 92.0}))],
		[6.55, gin.call(crolla.merged({"q": 1.18, "bd": 54.0, "ad": 48.0, "bdx": 26.0, "sbarra": 92.0}))],
		# il futuro si stacca: ogni pezzo che se ne va lo tira
		[6.85, gin.call({"b": -44.0, "arco": 0.0, "tw": 14.0, "testa": 0.0, "tx": -14.0, "bs": 20.0, "as": 50.0, "bd": 46.0, "ad": 60.0, "bdx": 24.0, "sbarra": 110.0, "mb": -50.0}), "urto"],
		[7.2, gin.call({"b": -58.0, "arco": -10.0, "tw": -8.0, "testa": 20.0, "tx": 16.0, "bs": 30.0, "as": 60.0, "bd": 46.0, "ad": 70.0, "bdx": 22.0, "sbarra": 134.0, "mb": -30.0})],
		[7.5, gin.call({"b": -38.0, "arco": 4.0, "tw": 12.0, "testa": -4.0, "tx": -16.0, "bs": 10.0, "as": 50.0, "bd": 44.0, "ad": 76.0, "bdx": 20.0, "sbarra": 156.0, "mb": -56.0}), "urto"],
		[7.92, v.call({"b": 10.0, "arco": 26.0, "testa": -46.0, "collo": 20.0, "tx": 6.0, "bs": -20.0, "as": 20.0, "bsx": 58.0, "mb": -76.0}), "urto"],
		[8.35, v.call({"b": 4.0, "arco": 22.0, "testa": -40.0, "collo": 16.0, "tx": -4.0, "bs": -10.0, "as": 24.0, "bsx": 50.0, "mb": -60.0})],
		[8.95, v.call({"b": -50.0, "arco": -10.0, "testa": 30.0, "bs": 24.0, "as": 40.0, "mb": -12.0})],
		# il vecchio alza la testa, piano, e tende la mano come all'inizio
		[9.3, v.call({"b": -48.0, "arco": -8.0, "testa": 26.0, "tx": -4.0, "bs": 26.0, "as": 44.0, "mb": -10.0})],
		[10.35, v.call({"b": -30.0, "arco": 0.0, "testa": -4.0, "tx": -16.0, "ty": 6.0, "bs": 48.0, "as": 84.0, "mb": -14.0})],
		[10.7, v.call({"b": -29.0, "arco": 0.0, "testa": -4.0, "tx": -18.0, "ty": 6.0, "bs": 50.0, "as": 88.0, "mb": -16.0})],
		[11.3, v.call({"b": -31.0, "arco": -2.0, "testa": 2.0, "tx": -12.0, "ty": 4.0, "bs": 48.0, "as": 86.0, "mb": -22.0})],
		[12.7, v.call({"b": -31.0, "arco": -2.0, "testa": 2.0, "tx": -12.0, "ty": 4.0, "bs": 46.0, "as": 82.0, "mb": -18.0})],
		# la testa va giu'. Fine
		[13.5, v.call({"q": 1.26, "b": -46.0, "arco": -12.0, "testa": 34.0, "tx": -4.0, "bs": 14.0, "as": 20.0, "mb": -8.0})],
		[14.0, v.call({"q": 1.25, "b": -47.0, "arco": -12.0, "testa": 36.0, "tx": -4.0, "bs": 12.0, "as": 17.0, "mb": -8.0})],
		[FINE, v.call({"q": 1.25, "b": -47.0, "arco": -12.0, "testa": 36.0, "tx": -4.0, "bs": 12.0, "as": 17.0, "mb": -8.0})],
	]


func _fai() -> Animation:
	var chiavi := _chiavi_m()
	var an := _anim(FINE, false, [[0.0, chiavi[0][1]]])
	_molle(an, chiavi)
	_sgombra(an)
	_forma(an, true)
	_pezzi_m(an)
	_ferraglia_via(an)
	_cade_cannone(an)
	_monete(an)
	_restano(an)
	_lampi(an)
	_togli(an, "Cenere:quanto")
	_val(an, "Cenere:quanto", [[0.0, 0.0], [POLVERE, 0.0], [POLVERE + 0.6, 0.14], [SPARITO, 1.0], [FINE, 1.0]])
	_passo_uno(an, FPS)
	return an


func _dolore(t: float) -> float:
	for q: Array in [[0.15, 0.7, 0.5], [1.4, 1.75, 1.3], [1.75, SCOPPIO, 0.7], [SCOPPIO, 3.3, 1.0], [4.1, 4.9, 0.4], [6.7, 8.8, 0.9], [9.3, 11.3, 0.12]]:
		if t >= q[0] and t < q[1]:
			return q[2]
	return 0.0


func _dentro(lato: String, t: float, testa: Transform3D, petto: Transform3D) -> float:
	return super(lato, T_CANNONE if t < SCOPPIO else 0.0, testa, petto)


## un pezzo che se ne va: sfarfalla due volte e non c'e' piu'
func _spegne(an: Animation, path: String, t: float) -> void:
	_vis(an, path, [[0.0, true], [t, false], [t + 0.09, true], [t + 0.17, false]])


func _pezzi_m(an: Animation) -> void:
	_spegne(an, "Bacino/CosciaD/Stinco/Cyber", 6.8)
	_spegne(an, "Bacino/CosciaS/Stinco/Cyber", 6.95)
	_spegne(an, AD + "/Cyber", 7.1)
	_spegne(an, B + "/Cyber", 7.25)
	_spegne(an, AS + "/Cyber", 7.4)
	_spegne(an, T + "/BraccioD/Rottami", 7.5)
	_vis(an, T + "/Cyber", [[0.0, true], [7.9, false]])
	_spegne(an, T + "/Cavi", 7.95)
	_spegne(an, T + "/Rottami", 8.2)
	_vis(an, SB + "/Innesto", [[0.0, true], [7.2, false]])
	for i in 8:
		var t := 7.2 + (7 - i) * 0.085
		_vis(an, SB + "/Strisce/S%d" % i, [[0.0, true], [t, false]])
		_vis(an, SB + "/Legno/L%d" % i, [[0.0, false], [t, true]])
	for q in ["Uncino", "Punta"]:
		_vis(an, SB + "/Legno/" + q, [[0.0, false], [7.15, true]])
	for q in ["Catarifrangente", "Contrappeso", "Perno"]:
		_vis(an, SB + "/Strisce/" + q, [[0.0, true], [7.15, false]])
	# il semaforo: la croce sfarfalla, si spegne, e viene il verde. Poi rientra nella schiena
	var lan := T + "/Semaforo/Lanterne/Accesa"
	_vis(an, lan + "Rossa", [[0.0, true], [1.45, false], [1.55, true], [SCOPPIO, false], [2.8, true], [4.0, false], [4.2, true], [5.0, false], [5.1, true], [5.2, false], [5.3, true], [5.45, false]])
	_vis(an, lan + "Verde", [[0.0, false], [VERDE, true]])
	_vis(an, T + "/Semaforo", [[0.0, true], [8.72, false]])
	_rival(an, T + "/Semaforo:position", [[0.0, Vector3(-0.44, 0.75, 0.16)], [7.95, Vector3(-0.44, 0.75, 0.16)], [8.1, Vector3(-0.3, 0.05, 0.16)], [8.3, Vector3(-0.3, 0.1, 0.16)], [8.42, Vector3(-0.2, -0.6, 0.16)], [8.55, Vector3(-0.2, -0.55, 0.16)], [8.7, Vector3(-0.1, -1.3, 0.16)]])
	# il cannone scoppia: sotto c'e' ancora la mano
	_vis(an, AS + "/Cannone", [[0.0, true], [SCOPPIO, false]])
	_rival(an, AS + "/Cannone:scale", [[0.0, Vector3.ONE], [2.1, Vector3.ONE], [2.2, Vector3(1.15, 0.95, 1.15)], [2.3, Vector3.ONE], [2.4, Vector3(1.3, 0.9, 1.3)], [2.46, Vector3(1.1, 1.0, 1.1)], [SCOPPIO, Vector3(1.5, 0.95, 1.5)]])
	_vis(an, AS + "/Cannone/Bagliore", [[0.0, false], [2.4, true], [2.48, false], [2.52, true]])
	_vis(an, AS + "/Mano", [[0.0, false], [SCOPPIO, true]])
	# la testa cambia nello stacco
	_vis(an, TESTA + "/Moderna", [[0.0, true], [VOLTO, false]])
	_vis(an, TESTA + "/Antica", [[0.0, false], [VOLTO, true]])
	_vis(an, TESTA + "/Schegge", [[0.0, true], [VOLTO, false]])
	_vis(an, TESTA + "/Antica/Monete", [[0.0, true], [OCCHI, false]])
	_togli(an, TESTA + "/Berretto:position")
	var tb := _discreta(an, TESTA + "/Berretto:position")
	an.track_insert_key(tb, 0.0, CAPPELLO)
	an.track_insert_key(tb, VOLTO, Vector3(-0.12, 0.76, 0))
	_rival(an, TESTA + "/Moderna/Occhio:rotation_degrees", [[0.0, Vector3.ZERO], [0.2, Vector3(0, 30, 30)], [0.6, Vector3(0, -20, 0)], [1.4, Vector3(0, 0, -10)], [1.55, Vector3(0, 34, 0)], [1.8, Vector3(0, -30, 10)], [4.0, Vector3(0, 0, -30)], [8.0, Vector3(0, 0, 50)], [VOLTO, Vector3(0, 0, 50)]])


## cade e rimbalza fino a restare per terra: il posto dopo "t" secondi
func _balistica(da: Vector3, v: Vector3, terra: float, t: float) -> Vector3:
	var p := da
	var g := 11.0
	var passo := 1.0 / 120.0
	var q := 0.0
	while q < t:
		q += passo
		v.y -= g * passo
		p += v * passo
		if p.y < terra:
			p.y = terra
			v = Vector3(v.x * 0.5, -v.y * 0.32 if v.y < -1.0 else 0.0, v.z * 0.5)
	return p


## la ferraglia della trasformazione, al contrario: gli si stacca di dosso, rimbalza sull'asfalto e sparisce col casello
func _ferraglia_via(an: Animation) -> void:
	var via := []
	for i in FERRI:
		if i < 10:
			via.append([SCOPPIO, AS, Vector3(0.0, -0.8 - (i % 4) * 0.3, 0.0)])
		else:
			var j := i - 10
			via.append([[6.8, 6.95, 7.1, 7.25, 7.4, 7.9, 7.9, 8.2][j % 8] + 0.02 * (j / 8), ["Bacino/CosciaD/Stinco", "Bacino/CosciaS/Stinco", AD, B, AS, T, T, T][j % 8], Vector3(0.1, 0.2 if j % 8 > 4 else -0.4, -0.15)])
	for i in FERRI:
		var t0 := ceilf(float(via[i][0]) * FPS) / FPS
		_applica(an, t0)
		var da: Vector3 = _xf(root_n.get_node(str(via[i][1]))) * (via[i][2] as Vector3)
		var ang := i * 2.399
		var forte := 3.2 if i < 10 else 1.7
		var v := Vector3(cos(ang) * forte, 3.4 + (i % 3) * 0.9 if i < 10 else 1.4 + (i % 3) * 0.5, sin(ang) * forte)
		var nome := "Ferraglia/F%d" % i
		var spegne := 8.0 + (i * 5 % 13) * 0.07 if i < 10 else 8.55 + (i * 5 % 13) * 0.03
		_vis(an, nome, [[0.0, false], [t0, true], [spegne, false], [spegne + 0.08, true], [spegne + 0.17, false]])
		var a := [[0.0, da]]
		var b := [[0.0, Vector3(0, i * 71.0, 0)]]
		for f in range(int(t0 * FPS), int(spegne * FPS) + 4):
			var u := maxf(f / FPS - t0, 0.0)
			a.append([f / FPS, _balistica(da, v, 0.07, u)])
			var giri := minf(u, 0.9)
			b.append([f / FPS, Vector3(giri * 520.0, i * 71.0, giri * 640.0).snapped(Vector3.ONE * (180.0 if u >= 0.9 else 0.001))])
		_rival(an, nome + ":position", a)
		_rival(an, nome + ":rotation_degrees", b)


## la bocca del cannone gli resta ai piedi finche' c'e' l'autostrada
func _cade_cannone(an: Animation) -> void:
	_applica(an, SCOPPIO)
	var x0 := _xf(root_n.get_node(AS + "/Cannone"))
	var q0 := x0.basis.get_rotation_quaternion()
	var steso := Quaternion(Vector3(0.94, 0, 0.34).normalized(), PI * 0.5) * Quaternion(Vector3.UP, 0.4)
	var v := Vector3(1.5, 1.6, -1.2)
	_vis(an, "CadutaCannone", [[0.0, false], [SCOPPIO, true], [8.5, false], [8.58, true], [8.67, false]])
	_togli(an, "CadutaCannone:position")
	_togli(an, "CadutaCannone:quaternion")
	var tp := _discreta(an, "CadutaCannone:position")
	var tq := _discreta(an, "CadutaCannone:quaternion")
	for f in range(int(SCOPPIO * FPS), int(8.7 * FPS)):
		var u := maxf(f / FPS - SCOPPIO, 0.0)
		an.track_insert_key(tp, f / FPS, _balistica(x0.origin, v, 0.3, u))
		an.track_insert_key(tq, f / FPS, q0.slerp(steso, smoothstep(0.0, 0.62, u)))


## le due monete: scivolano dagli occhi, battono a terra e rotolano fino ai piedi di Kilgore
func _monete(an: Animation) -> void:
	var mondo := Basis(Vector3.UP, PI + 0.55)
	_applica(an, OCCHI)
	var testa := _xf(root_n.get_node(TESTA))
	for i in 2:
		var nome := "Caduta%d" % i
		var da: Vector3 = testa * Vector3(0.26, 0.47, -0.105 if i == 0 else 0.105)
		var a: Vector3 = mondo.inverse() * (Vector3(-4.35, 0.0, 0.62) if i == 0 else Vector3(-4.0, 0.0, 1.15))
		var tocca := OCCHI + 0.42
		var ferma := ARRIVO - (0.0 if i == 0 else 0.35)
		var base := Vector3(da.x + 0.25, 0.0, da.z)
		var dir := (a - base).normalized()
		var asse := Vector3.UP.cross(dir)
		var raggio := 0.13
		_vis(an, nome, [[0.0, false], [OCCHI, true]])
		for s in [":position", ":rotation_degrees", ":quaternion", ":scale"]:
			_togli(an, nome + s)
		var tp := _discreta(an, nome + ":position")
		var tq := _discreta(an, nome + ":quaternion")
		an.track_insert_key(_discreta(an, nome + ":scale"), 0.0, Vector3.ONE * 1.6)
		var drit := Basis(asse, Vector3.UP, asse.cross(Vector3.UP)).orthonormalized().get_rotation_quaternion()      # il disco sta in piedi: il suo asse e' X
		for f in range(int(OCCHI * FPS), int(FINE * FPS) + 1):
			var t := f / FPS
			var p: Vector3
			var q := drit
			if t < tocca:
				var u := clampf((t - OCCHI) / (tocca - OCCHI), 0.0, 1.0)
				p = da.lerp(base, u)
				p.y = lerpf(da.y, raggio, u * u)
				q = Quaternion(asse, u * 7.0) * drit
			else:
				var u := clampf((t - tocca) / (ferma - tocca), 0.0, 1.0)
				var c := 1.0 - pow(1.0 - u, 1.7)
				p = base.lerp(a, c)
				p += asse * sin(c * PI) * (0.22 if i == 0 else -0.18)      # una curva leggera
				p.y = raggio + absf(sin(u * PI * 3.0)) * 0.3 * pow(maxf(0.0, 1.0 - u * 2.6), 2.0)
				q = Quaternion(asse, 7.0 + c * base.distance_to(a) / raggio) * drit
				# in fondo si corica, girando su se stessa
				var g := clampf((t - ferma + 0.25) / 0.45, 0.0, 1.0)
				if g > 0.0:
					q = Quaternion(dir.rotated(Vector3.UP, g * 2.0), g * g * PI * 0.5) * q
					p.y = lerpf(raggio, 0.04, g * g)
			an.track_insert_key(tp, t, p)
			an.track_insert_key(tq, t, q)


## cio' che resta quando il corpo non c'e' piu': il cappello cade dritto, il bastone si inclina e va giu'
func _restano(an: Animation) -> void:
	var t0 := 14.25
	_applica(an, t0)
	(root_n.get_node(TESTA + "/Berretto") as Node3D).position = Vector3(-0.12, 0.76, 0)
	var x := _xf(root_n.get_node(TESTA + "/Berretto"))
	var cappello: Node3D = root_n.get_node("CadutaCappello")
	cappello.scale = x.basis.get_scale()
	var basso := 1e9
	for mi: MeshInstance3D in cappello.find_children("*", "MeshInstance3D", true, false):
		basso = minf(basso, mi.position.y + mi.get_aabb().position.y)
	_togli(an, "CadutaCappello:position")
	_togli(an, "CadutaCappello:quaternion")
	_togli(an, "CadutaBastone:position")
	_togli(an, "CadutaBastone:quaternion")
	_vis(an, TESTA + "/Berretto", [[0.0, true], [t0, false]])
	_vis(an, "CadutaCappello", [[0.0, false], [t0, true]])
	var tp := _discreta(an, "CadutaCappello:position")
	var tq := _discreta(an, "CadutaCappello:quaternion")
	var q0 := x.basis.get_rotation_quaternion()
	var piano := Quaternion(Vector3.UP, 0.7) * Quaternion(Vector3.BACK, -0.1)
	var terra := -basso * cappello.scale.y + 0.02
	for f in range(int(t0 * FPS), int(FINE * FPS) + 1):
		var u := maxf(f / FPS - t0, 0.0)
		an.track_insert_key(tp, f / FPS, _balistica(x.origin, Vector3(0.35, 0.0, -0.25), terra, u))
		var k := smoothstep(0.0, 0.5, u)
		var dondola := sin((u - 0.5) * 16.0) * 0.16 * exp(-(u - 0.5) * 5.0) if u > 0.5 else 0.0
		an.track_insert_key(tq, f / FPS, Quaternion(Vector3.RIGHT, dondola) * q0.slerp(piano, k))
	# il bastone
	var t1 := 14.5
	_applica(an, t1)
	var s := _xf(root_n.get_node(SB))
	_vis(an, SB + "/Impugnatura", [[0.0, true], [t1, false]])
	_vis(an, SB + "/Legno", [[0.0, true], [t1, false]])
	_vis(an, "CadutaBastone", [[0.0, false], [t1, true]])
	var bp := _discreta(an, "CadutaBastone:position")
	var bq := _discreta(an, "CadutaBastone:quaternion")
	var b0 := s.basis.get_rotation_quaternion()
	var piede := Vector3(0, 0.33, 0)                 # l'estremita' bassa, nel suo sistema: il bastone e' a testa in su
	var su := b0 * Vector3.DOWN
	var verso := (Basis(Vector3.UP, PI + 0.55).inverse() * Vector3(0.94, 0, 0.34)).normalized()      # lungo la via, dalla parte opposta a Kilgore
	var finale := Quaternion(su, verso) * b0
	var base := s * piede
	for f in range(int(t1 * FPS), int(FINE * FPS) + 1):
		var u := maxf(f / FPS - t1, 0.0)
		var k := pow(clampf(u / 0.62, 0.0, 1.0), 2.4)
		if u > 0.62:
			k = 1.0 - 0.035 * absf(sin((u - 0.62) * 13.0)) * exp(-(u - 0.62) * 6.0)
		var q := b0.slerp(finale, k)
		var qui := base
		qui.y = lerpf(base.y, 0.1, clampf(u / 0.3, 0.0, 1.0))
		an.track_insert_key(bp, f / FPS, qui - q * piede)
		an.track_insert_key(bq, f / FPS, q)


## scariche dove si rompe
func _lampi(an: Animation) -> void:
	var en := [[0.0, 0.0]]
	var po := [[0.0, Vector3(0, 2, 0)]]
	for q: Array in [[0.05, T, Vector3(0.9, 0.5, -0.8), 2.4], [1.42, AD, Vector3(0.3, -0.4, -0.7), 2.6], [1.7, T, Vector3(0.9, 0.5, -0.8), 1.4], [2.15, AS, Vector3(0.4, -1.0, -0.8), 1.8], [2.4, AS, Vector3(0.4, -1.4, -0.8), 2.4], [SCOPPIO, AS, Vector3(0.5, -1.2, -0.7), 6.0],
			[5.1, T, Vector3(0.6, 1.6, -0.9), 1.6], [6.82, "Bacino/CosciaD/Stinco", Vector3(0.6, 0, -0.7), 2.0], [7.25, T, Vector3(0.9, 0.0, -0.9), 2.0], [7.9, T, Vector3(1.2, 0.6, -0.7), 4.0], [8.4, T, Vector3(-0.6, 1.2, -0.8), 2.2]]:
		var t := ceilf(float(q[0]) * FPS) / FPS
		_applica(an, t)
		po.append([t - 0.01, _xf(root_n.get_node(str(q[1]))) * (q[2] as Vector3)])
		var e: float = q[3]
		en.append_array([[t, e], [t + 1.0 / FPS, 0.2], [t + 2.0 / FPS, e * 0.55]])
		en.append([t + 3.0 / FPS - 0.005, 0.0])
	en.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for q: Array in [["Saldatura:light_energy", en], ["Saldatura:position", po]]:
		_togli(an, q[0])
		var tr := _discreta(an, q[0])
		for k: Array in q[1]:
			an.track_insert_key(tr, k[0], k[1])


# ------------------------------------------------------------------ la regia (vedi _piani in casellante_trasforma.gd)
func _piani_m() -> Array:
	return [
		[0.0, 1.95, "", [Vector3(-8.4, 0.9, 3.4), Vector3(-7.9, 0.8, 3.1), Vector3(-0.6, 2.5, 0)], [], [], [], -5.0, [46.0, 43.0]],
		[1.95, 3.25, AS, Vector3(0, -0.4, 0), [64.0, 52.0], [6.8, 5.8], [-0.4, -0.2], 5.0, [40.0, 38.0]],
		[3.25, 4.85, B, Vector3(0.4, 0.2, 0), [60.0, 58.0], [11.0, 10.0], [0.6, 0.4], 0.0, [40.0, 38.0]],
		[4.85, 6.6, T, Vector3(-0.2, 1.5, 0), [40.0, 34.0], [6.4, 5.0], [-0.2, -0.3], 0.0, [36.0, 34.0]],
		[6.6, VOLTO, B, Vector3(0.1, 1.0, 0), [50.0, 40.0], [11.4, 10.4], [0.3, 0.0], -3.0, [40.0, 38.0]],
		[VOLTO, 11.2, TESTA, Vector3(0.05, 0.35, 0), [38.0, 26.0], [5.6, 4.4], [-0.3, -0.5], 0.0, [32.0, 30.0]],
		[11.2, 12.8, "", [Vector3(-7.6, 0.6, 3.1), Vector3(-7.3, 0.5, 2.9), Vector3(-2.6, 1.05, 0.0)], [], [], [], 0.0, [42.0, 40.0]],
		[12.8, FINE, "", [Vector3(-2.7, 1.5, 9.6), Vector3(-2.5, 1.3, 8.4), Vector3(-2.1, 1.35, 0)], [], [], [], 0.0, [38.0, 36.0]],
	]
