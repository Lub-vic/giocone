extends SceneTree
## crea scenes/svolta/cutscene.tscn (rilanciarlo cancella i ritocchi fatti in Godot)
##   Godot --headless --path godot --script res://scripts/svolta_costruisci.gd
## coordinate: sulla via principale di Vespra, -Z verso il fondo della strada

const KILGORE := Vector3(0.0, 0.0, -0.4)
const KURT := Vector3(-1.9, 0.0, -1.3)
const CARRO := Vector3(0.9, 0.0, -5.2)

var radice: Node3D
var anim := Animation.new()


func _initialize() -> void:
	_run.call_deferred()


func _metti(n: Node, padre: Node, nome: String) -> Node:
	n.name = nome
	padre.add_child(n)
	n.owner = radice
	return n


func _gruppo(nome: String, padre: Node = null) -> Node3D:
	return _metti(Node3D.new(), radice if padre == null else padre, nome)


func _verso(da: Vector3, a: Vector3) -> float:
	return atan2(a.x - da.x, a.z - da.z)


func _figura(tipo: String, padre: Node, nome: String) -> Node3D:
	var n: Node3D = (load("res://scenes/personaggi/inquieti/%s.tscn" % tipo if ResourceLoader.exists("res://scenes/personaggi/inquieti/%s.tscn" % tipo) else "res://scenes/personaggi/%s.tscn" % tipo) as PackedScene).instantiate()
	_metti(n, padre, nome)
	return n


## chiavi [[tempo, valore], ...]; con "scatto" il valore salta senza passaggi intermedi
func _traccia(percorso: String, chiavi: Array, scatto := false) -> void:
	var t := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(t, NodePath(percorso))
	anim.value_track_set_update_mode(t, Animation.UPDATE_DISCRETE if scatto else Animation.UPDATE_CONTINUOUS)
	for k: Array in chiavi:
		anim.track_insert_key(t, k[0], k[1])


func _luce(padre: Node, nome: String, p: Vector3, col: Color, forza: float, raggio: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = forza
	l.omni_range = raggio
	_metti(l, padre, nome)
	l.position = p
	return l


## un caduto: a terra supino, poi si mette seduto, poi si alza (il perno sono i piedi)
func _caduto(g: Node3D, i: int, tipo: String, piedi: Vector3, giro: float, quando: float) -> void:
	var n := _figura(tipo, g, "Caduto%d" % i)
	n.position = piedi
	n.rotation.y = giro
	n.scale = Vector3.ONE * 0.85
	var v := "Caduti/%s/Verso" % n.name
	var t := quando
	_traccia(v + ":position", [[0.0, Vector3(0, 0.16, 0)], [t + 1.5, Vector3(0, 0.16, 0)], [t + 2.7, Vector3.ZERO]])
	_traccia(v + ":rotation", [[0.0, Vector3(-PI / 2.0, 0, 0)], [t + 1.5, Vector3(-PI / 2.0, 0, 0)], [t + 2.1, Vector3(-1.0, 0, 0)], [t + 2.7, Vector3.ZERO]])
	_traccia(v + "/Corpo:rotation", [[0.0, Vector3.ZERO], [t, Vector3.ZERO], [t + 0.25, Vector3(0.22, 0, 0)], [t + 0.5, Vector3(0.08, 0, 0)],
		[t + 1.4, Vector3(1.5, 0, 0)], [t + 2.1, Vector3(1.5, 0, 0)], [t + 2.7, Vector3(0.28, 0, 0.07 if i % 2 == 0 else -0.09)]])
	# la testa resta indietro e poi ciondola: sono in piedi, non del tutto vivi
	_traccia(v + "/Corpo/Testa:rotation", [[0.0, Vector3.ZERO], [t + 0.5, Vector3(-0.2, 0, 0)], [t + 1.4, Vector3(-0.5, 0, 0)], [t + 2.7, Vector3(0.35, 0, 0)],
		[t + 3.6, Vector3(0.15, 0, 0.45 if i % 2 == 0 else -0.45)]])
	for lato: String in ["sx", "dx"]:
		if n.has_node("Verso/Corpo/Braccio_%s" % lato):
			_traccia(v + "/Corpo/Braccio_%s:rotation" % lato, [[0.0, Vector3.ZERO], [t + 0.6, Vector3.ZERO], [t + 1.4, Vector3(-0.9, 0, 0)], [t + 2.7, Vector3(-0.35, 0, 0)]])


func _run() -> void:
	radice = Node3D.new()
	radice.name = "Svolta"
	root.add_child(radice)
	radice.set_script(load("res://scripts/svolta_cine.gd"))
	radice.set_process(false)

	# i caduti del paese, attorno a lui
	var caduti := _gruppo("Caduti")
	var dove := [["contadino", Vector3(-1.1, 0, 1.4), 0.5, 8.0], ["guardia", Vector3(1.35, 0, 1.1), -0.7, 8.6],
		["contadina", Vector3(0.1, 0, 2.7), 0.15, 9.2], ["cacciatore", Vector3(-2.2, 0, 3.0), 1.1, 9.6], ["fabbro", Vector3(2.15, 0, 3.2), -1.2, 10.0]]
	for i in dove.size():
		_caduto(caduti, i, dove[i][0], dove[i][1], dove[i][2], dove[i][3])

	var eroe := _gruppo("Eroe")
	_figura("eroe", eroe, "Corpo")
	eroe.position = KILGORE
	eroe.scale = Vector3.ONE * 0.95
	var kurt := _figura("speziale", radice, "Kurt")
	kurt.position = KURT
	kurt.rotation.y = _verso(KURT, Vector3(0.2, 0, 1.2))
	kurt.scale = Vector3.ONE * 0.9

	# il libro in mano a Kilgore, e la sua luce
	var libro := _figura("libro_rituale", radice, "Libro")
	libro.position = KILGORE + Vector3(0, 0.85, 0.48)
	libro.scale = Vector3.ONE * 0.45
	_luce(radice, "LuceLibro", KILGORE + Vector3(0, 1.15, 0.65), Color(0.62, 0.35, 1.0), 0.0, 4.0)
	_luce(radice, "LuceTerra", Vector3(0, 0.5, 1.9), Color(0.5, 0.3, 1.0), 0.0, 5.5)
	_luce(radice, "LuceKurt", KURT + Vector3(0.9, 1.4, 0.8), Color(1.0, 0.68, 0.38), 1.1, 3.0)

	# il cerchio che si allarga sulla terra quando le parole fanno presa
	var anello := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 0.9
	toro.outer_radius = 1.0
	toro.rings = 40
	toro.ring_segments = 5
	var viola := StandardMaterial3D.new()
	viola.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	viola.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	viola.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	viola.albedo_color = Color(0.5, 0.28, 0.9, 0.0)
	toro.material = viola
	anello.mesh = toro
	_metti(anello, radice, "Anello")
	anello.position = KILGORE + Vector3(0, 0.08, 0)

	# il Carro d'Argento (la stessa auto del gioco), col muso verso il fondo della via
	var carro := _gruppo("Carro")
	carro.position = CARRO
	carro.rotation.y = PI
	var fabbrica := W3DEighties.new()
	var scocca := MeshInstance3D.new()
	scocca.mesh = fabbrica._mesh("auto_argento")
	var vernice := StandardMaterial3D.new()
	vernice.vertex_color_use_as_albedo = true
	scocca.material_override = vernice
	_metti(scocca, carro, "Scocca")
	scocca.scale = Vector3.ONE * 0.85
	fabbrica.free()
	for lato: float in [-1.0, 1.0]:
		var faro := _gruppo("Fanale%d" % int(lato + 2), carro)
		faro.position = Vector3(lato * 0.45, 0.63, -1.765)
		var vetro := MeshInstance3D.new()
		var scatola := BoxMesh.new()
		scatola.size = Vector3(0.28, 0.11, 0.05)
		var rosso := StandardMaterial3D.new()
		rosso.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rosso.albedo_color = Color(1.0, 0.12, 0.06)
		scatola.material = rosso
		vetro.mesh = scatola
		_metti(vetro, faro, "Vetro")
		faro.visible = false
	_luce(carro, "LuceFanali", Vector3(0, 0.7, -2.2), Color(1.0, 0.15, 0.08), 0.0, 3.5)
	_luce(carro, "LuceAbbaglianti", Vector3(0, 0.8, 2.9), Color(0.85, 0.9, 1.0), 0.0, 6.0)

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
		barra.offset_top = 0.0 if b == 0 else -80.0
		barra.offset_bottom = 80.0 if b == 0 else 0.0
	var nero := ColorRect.new()
	nero.color = Color.BLACK
	_metti(nero, schermo, "Nero")
	nero.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	nero.modulate.a = 0.0
	var parole := Label.new()
	_metti(parole, schermo, "Parole")
	parole.anchor_right = 1.0
	parole.anchor_top = 1.0
	parole.anchor_bottom = 1.0
	parole.offset_top = -68.0
	parole.offset_bottom = -14.0
	parole.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parole.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parole.add_theme_font_size_override("font_size", 24)
	parole.add_theme_color_override("font_color", Color(0.93, 0.9, 0.82))

	# ---------------- la regia
	anim.length = 27.0
	# [inizio, fine, occhio, mira, campo, occhio a fine scatto, mira a fine scatto]
	var scatti := [
		# la via: i caduti a terra, Kilgore in mezzo, il carro dietro
		[0.0, 4.4, Vector3(1.9, 3.5, 7.6), Vector3(0, 0.4, 0.2), 46.0, Vector3(1.4, 2.9, 6.4), Vector3(0, 0.5, 0.2)],
		# apre il libro
		[4.4, 8.0, Vector3(1.5, 1.45, 2.3), KILGORE + Vector3(0, 0.95, 0), 42.0, Vector3(1.15, 1.35, 1.9), KILGORE + Vector3(0, 1.05, 0)],
		# si rialzano
		[8.0, 13.8, Vector3(-0.5, 0.95, 5.3), Vector3(0.1, 0.65, 1.4), 54.0, Vector3(0.5, 1.5, 5.6), Vector3(0.0, 0.8, 1.2)],
		# Kurt ha visto tutto
		[13.8, 17.6, KURT + Vector3(0.95, 1.3, 2.9), KURT + Vector3(0.45, 0.8, 0.1), 36.0, KURT + Vector3(0.8, 1.25, 2.4), KURT + Vector3(0.5, 0.85, 0.2)],
		# Kilgore non si volta nemmeno
		[17.6, 20.6, Vector3(-0.7, 1.7, 1.6), Vector3(0.9, 0.9, -3.0), 44.0, Vector3(-0.5, 1.65, 1.0), Vector3(0.9, 0.85, -3.8)],
		# il carro se ne va, Kurt resta fra chi e' tornato
		[20.6, 24.6, KURT + Vector3(-0.75, 1.75, 2.5), Vector3(0.3, 0.8, -6.0), 46.0, KURT + Vector3(-0.55, 1.65, 1.9), Vector3(0.5, 0.7, -9.0)],
		# lui e quelli che sono tornati, immobili
		[24.6, 27.0, Vector3(-0.6, 1.5, -4.6), Vector3(-0.7, 0.8, 0.6), 46.0, Vector3(-0.4, 2.3, -5.6), Vector3(-0.6, 0.7, 0.8)],
	]
	var p_k: Array = []
	var r_k: Array = []
	var f_k: Array = []
	for s: Array in scatti:
		for fine in 2:
			var t: float = s[1] - 0.01 if fine == 1 else s[0]
			var occhio: Vector3 = s[5] if fine == 1 else s[2]
			var mira: Vector3 = s[6] if fine == 1 else s[3]
			p_k.append([t, occhio])
			r_k.append([t, Transform3D(Basis.IDENTITY, occhio).looking_at(mira, Vector3.UP).basis.get_euler()])
			f_k.append([t, s[4]])
	_traccia("Camera:position", p_k)
	_traccia("Camera:rotation", r_k)
	_traccia("Camera:fov", f_k)
	cam.position = p_k[0][1]
	cam.rotation = r_k[0][1]
	cam.fov = f_k[0][1]

	# Kilgore: a capo chino, alza il libro e legge; poi lo chiude e va al carro senza guardare
	var corpo := "Eroe/Corpo/Verso/Corpo"
	_traccia(corpo + ":rotation", [[0.0, Vector3(0.28, 0, 0)], [4.4, Vector3(0.28, 0, 0)], [5.6, Vector3(0.05, 0, 0)], [7.6, Vector3(0.05, 0, 0)], [8.4, Vector3(-0.12, 0, 0)], [12.5, Vector3(-0.08, 0, 0)], [14.0, Vector3(0.1, 0, 0)]])
	_traccia(corpo + "/Braccio_sx:rotation", [[0.0, Vector3.ZERO], [4.8, Vector3.ZERO], [5.8, Vector3(-1.15, 0.35, 0)], [17.6, Vector3(-1.15, 0.35, 0)], [18.2, Vector3(-0.3, 0, 0)]])
	_traccia(corpo + "/Braccio_dx:rotation", [[0.0, Vector3.ZERO], [6.4, Vector3.ZERO], [8.0, Vector3(-2.3, 0, 0.25)], [12.2, Vector3(-2.1, 0, 0.3)], [13.6, Vector3.ZERO]])
	var porta := CARRO + Vector3(-1.05, 0, 0.55)
	var via := _verso(KILGORE, porta)
	_traccia("Eroe:rotation", [[0.0, Vector3.ZERO], [17.55, Vector3.ZERO], [17.6, Vector3(0, via, 0)]])
	_traccia("Eroe:position", [[0.0, KILGORE], [17.6, KILGORE.lerp(porta, 0.12)], [20.4, porta]])
	_traccia("Eroe:visible", [[0.0, true], [20.45, false]], true)
	var passi_sx: Array = [[17.6, Vector3.ZERO]]
	var passi_dx: Array = [[17.6, Vector3.ZERO]]
	var salto: Array = [[17.6, Vector3.ZERO]]
	var t := 17.8
	var segno := 1.0
	while t < 20.4:
		passi_sx.append([t, Vector3(0.45 * segno, 0, 0)])
		passi_dx.append([t, Vector3(-0.45 * segno, 0, 0)])
		salto.append([t - 0.14, Vector3(0, 0.05, 0)])
		salto.append([t, Vector3.ZERO])
		segno = -segno
		t += 0.28
	_traccia("Eroe/Corpo/Verso/Gamba_sx:rotation", passi_sx)
	_traccia("Eroe/Corpo/Verso/Gamba_dx:rotation", passi_dx)
	_traccia("Eroe/Corpo/Verso:position", salto)
	_traccia("Libro:visible", [[0.0, false], [5.4, true], [17.6, false]], true)
	_traccia("Libro:position", [[5.4, KILGORE + Vector3(0, 0.75, 0.42)], [6.2, KILGORE + Vector3(0, 0.95, 0.5)], [9.0, KILGORE + Vector3(0, 1.0, 0.52)], [13.0, KILGORE + Vector3(0, 0.92, 0.48)]])
	_traccia("LuceLibro:light_energy", [[0.0, 0.0], [5.6, 0.0], [6.6, 1.6], [7.2, 1.1], [7.8, 2.4], [8.2, 4.5], [10.0, 2.2], [13.8, 1.0], [17.6, 0.0]])
	_traccia("LuceTerra:light_energy", [[0.0, 0.0], [7.9, 0.0], [8.5, 3.0], [11.0, 2.0], [13.8, 1.1], [21.0, 0.6]])
	_traccia("Anello:scale", [[7.8, Vector3(0.2, 0.2, 0.2)], [9.6, Vector3(4.6, 0.2, 4.6)]])
	_traccia("Anello:mesh:material:albedo_color:a", [[0.0, 0.0], [7.8, 0.0], [8.0, 0.85], [9.6, 0.0]])

	# Kurt: fermo a guardare, poi un passo avanti per fare la domanda; alla fine si guarda attorno
	var passo := KURT + Vector3(0.35, 0, 0.3)
	_traccia("Kurt:position", [[0.0, KURT], [14.2, KURT], [15.0, passo]])
	var a_kilgore := _verso(passo, KILGORE)
	var al_fondo := _verso(passo, CARRO + Vector3(0, 0, -6.0))
	_traccia("Kurt:rotation", [[0.0, Vector3(0, _verso(KURT, Vector3(0.2, 0, 1.2)), 0)], [13.0, Vector3(0, _verso(KURT, Vector3(0.2, 0, 1.2)), 0)], [14.0, Vector3(0, a_kilgore, 0)],
		[20.55, Vector3(0, a_kilgore, 0)], [20.6, Vector3(0, al_fondo, 0)]])
	_traccia("Kurt/Verso/Corpo/Testa:rotation", [[0.0, Vector3(0.15, 0, 0)], [14.4, Vector3(-0.1, 0, 0)], [24.8, Vector3(-0.1, 0, 0)], [26.0, Vector3(0.25, 1.0, 0)]])
	_traccia("Kurt/Verso/Corpo/Braccio_dx:rotation", [[0.0, Vector3.ZERO], [14.6, Vector3.ZERO], [15.3, Vector3(-0.7, 0, 0)], [17.6, Vector3(-0.7, 0, 0)], [20.6, Vector3.ZERO]])

	# il carro: si accende e parte, sempre piu' veloce
	_traccia("Carro/Fanale1:visible", [[0.0, false], [20.7, true]], true)
	_traccia("Carro/Fanale3:visible", [[0.0, false], [20.7, true]], true)
	_traccia("Carro/LuceFanali:light_energy", [[0.0, 0.0], [20.6, 0.0], [20.8, 2.5]])
	_traccia("Carro/LuceAbbaglianti:light_energy", [[0.0, 0.0], [20.6, 0.0], [20.9, 3.0]])
	_traccia("Carro:position", [[0.0, CARRO], [21.4, CARRO], [22.2, CARRO + Vector3(-0.1, 0, -0.8)], [23.0, CARRO + Vector3(-0.35, 0, -3.0)],
		[24.0, CARRO + Vector3(-0.8, 0, -7.6)], [25.0, CARRO + Vector3(-0.9, 0, -13.5)], [26.4, CARRO + Vector3(-0.9, 0, -24.0)]])

	_traccia("Schermo/Nero:modulate:a", [[0.0, 1.0], [1.0, 0.0], [25.6, 0.0], [26.9, 1.0]])
	_traccia("Schermo/Parole:text", [[0.0, ""], [14.9, "KURT: ALLORA SI PUO' NON MORIRE?"], [17.6, ""], [18.1, "KILGORE: CON LE PAROLE GIUSTE."], [20.8, ""]], true)

	var met := anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(met, NodePath("."))
	for s: Array in [[5.4, "page"], [6.8, "page"], [7.8, "roar"], [9.4, "hit"], [10.4, "hit"], [11.2, "hit"], [14.9, "page"], [18.1, "page"], [20.5, "slam"], [21.4, "roll"], [22.4, "roll"]]:
		anim.track_insert_key(met, s[0], {"method": &"suono", "args": [s[1]]})

	# solo per l'editor e per F6 (in gioco si tolgono): la via vera, il cielo e la luna
	var we := WorldEnvironment.new()
	var amb := Environment.new()
	amb.background_mode = Environment.BG_COLOR
	amb.background_color = Color(0.03, 0.035, 0.06)
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.ambient_light_color = Color(0.35, 0.4, 0.55)
	amb.ambient_light_energy = 0.6
	we.environment = amb
	_metti(we, radice, "Cielo")
	var sole := DirectionalLight3D.new()
	sole.light_energy = 0.7
	sole.shadow_enabled = true
	_metti(sole, radice, "Luna")
	sole.rotation = Vector3(-0.8, 0.5, 0)
	var vista := VistaMondo.new()
	vista.raggio_blocchi = 2
	vista.nomi = false
	_metti(vista, radice, "Anteprima")

	libro.visible = false
	var lib := AnimationLibrary.new()
	lib.add_animation("domanda", anim)
	var regia: AnimationPlayer = _metti(AnimationPlayer.new(), radice, "Regia")
	regia.add_animation_library("", lib)

	radice.position = Vector3(BufereCine.ORIGINE.x, 0.0, BufereCine.ORIGINE.y)
	radice.rotation.y = BufereCine.GIRO

	var ps := PackedScene.new()
	ps.pack(radice)
	DirAccess.make_dir_recursive_absolute("res://scenes/svolta")
	print("SVOLTA ", ResourceSaver.save(ps, "res://scenes/svolta/cutscene.tscn"))
	quit()
