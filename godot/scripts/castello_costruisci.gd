extends SceneTree
## Scrive UNA VOLTA la scena di Castel Malora (scenes/aree/castello.tscn). Da li' in poi comanda la scena: stanze, arredi,
## nemici, porte, documenti e punti si spostano in Godot. Se la scena c'e' gia' non la tocca (per rifarla: -- rifai, e si
## perde cio' che e' stato cambiato a mano).
##   Godot --headless --path godot --script res://scripts/castello_costruisci.gd [-- rifai]
## La logica (porte, chiavi, documenti, il maggiordomo, l'orologio) sta in castello.gd, che legge il nodo Malora.

const FILE := "res://scenes/aree/castello.tscn"
const YAW := {"N": 0.0, "S": PI, "W": PI * 0.5, "E": -PI * 0.5}

## nome, riquadro, pavimento, tinta pavimento, muro, tinta muro
const STANZE := [
	["ATRIO", Rect2i(18, 22, 13, 15), "scacchi", Color(0.27, 0.255, 0.25), "malora", Color(0.27, 0.07, 0.075)],
	["SALA DA PRANZO", Rect2i(4, 23, 12, 9), "parquet", Color(0.26, 0.15, 0.09), "malora", Color(0.1, 0.17, 0.13)],
	["CUCINA", Rect2i(4, 12, 10, 9), "cotto", Color(0.27, 0.15, 0.1), "mattoni", Color(0.31, 0.2, 0.15)],
	["BIBLIOTECA", Rect2i(33, 23, 13, 10), "parquet", Color(0.24, 0.15, 0.085), "malora", Color(0.11, 0.15, 0.1)],
	["SALA DELLA MUSICA", Rect2i(33, 11, 13, 10), "parquet", Color(0.29, 0.19, 0.12), "malora", Color(0.25, 0.22, 0.31)],
	["GALLERIA DEI RITRATTI", Rect2i(16, 13, 15, 7), "moquette", Color(0.19, 0.07, 0.075), "malora", Color(0.28, 0.24, 0.17)],
	["CAPPELLA", Rect2i(18, 2, 11, 9), "marmo", Color(0.27, 0.27, 0.28), "navata", Color(0.29, 0.29, 0.31)],
	["STANZA DELLA GOVERNANTE", Rect2i(33, 35, 8, 6), "assi", Color(0.28, 0.19, 0.12), "malora", Color(0.33, 0.27, 0.17)],
	["CORRIDOIO DELLE FINESTRE", Rect2i(54, 20, 28, 5), "parquet", Color(0.23, 0.14, 0.09), "malora", Color(0.17, 0.2, 0.27)],
	["CAMERA PADRONALE", Rect2i(54, 8, 12, 10), "moquette", Color(0.17, 0.12, 0.19), "malora", Color(0.24, 0.13, 0.22)],
	["STANZA DI OTTAVIA", Rect2i(69, 8, 11, 10), "assi", Color(0.33, 0.25, 0.18), "malora", Color(0.36, 0.28, 0.29)],
	["CAMERA DEGLI OSPITI", Rect2i(54, 27, 12, 8), "moquette", Color(0.12, 0.17, 0.15), "malora", Color(0.17, 0.25, 0.22)],
	["STUDIO DEL BARONE", Rect2i(69, 27, 13, 9), "parquet", Color(0.21, 0.12, 0.075), "malora", Color(0.2, 0.12, 0.07)],
	["TORRE DELL'OROLOGIO", Rect2i(85, 14, 16, 15), "conci", Color(0.27, 0.26, 0.27), "secco", Color(0.3, 0.3, 0.33)],
	["CANTINA", Rect2i(54, 42, 15, 10), "pietra", Color(0.23, 0.21, 0.185), "secco", Color(0.27, 0.24, 0.21)],
	["CISTERNA", Rect2i(54, 55, 13, 9), "pietra", Color(0.17, 0.2, 0.2), "secco", Color(0.2, 0.24, 0.23)],
	["CRIPTA DEI MALORA", Rect2i(72, 42, 14, 12), "tombali", Color(0.25, 0.25, 0.24), "loculi", Color(0.29, 0.29, 0.27)],
]
## passaggi scavati nel muro (celle)
const PASSAGGI := [Rect2i(16, 27, 2, 2), Rect2i(8, 21, 2, 2), Rect2i(28, 20, 2, 2), Rect2i(14, 16, 2, 2), Rect2i(31, 16, 2, 2),
	Rect2i(23, 11, 2, 2), Rect2i(31, 27, 2, 2), Rect2i(39, 21, 2, 2), Rect2i(31, 35, 2, 2), Rect2i(59, 18, 2, 2), Rect2i(74, 18, 2, 2),
	Rect2i(59, 25, 2, 2), Rect2i(74, 25, 2, 2), Rect2i(82, 22, 3, 2), Rect2i(59, 52, 2, 3), Rect2i(69, 46, 3, 2)]
## porte: nome, prima cella, verso ("x" = due celle affiancate in x, si passa in su e in giu'), chiave, da che stanza si toglie il chiavistello
const PORTE := [
	["pranzo", Vector2i(17, 27), "z", "", -1], ["cucina", Vector2i(8, 22), "x", "", -1], ["galleria", Vector2i(28, 21), "x", "", -1],
	["galleria_cucina", Vector2i(15, 16), "z", "", -1], ["galleria_musica", Vector2i(31, 16), "z", "", 4], ["cappella", Vector2i(23, 12), "x", "ch_cappella", -1],
	["biblioteca", Vector2i(31, 27), "z", "ch_biblioteca", -1], ["musica", Vector2i(39, 22), "x", "", -1], ["stanza_governante", Vector2i(31, 35), "z", "", -1],
	["padronale", Vector2i(59, 19), "x", "", -1], ["stanza_ottavia", Vector2i(74, 19), "x", "ch_ottavia", -1], ["ospiti", Vector2i(59, 25), "x", "", -1],
	["studio", Vector2i(74, 25), "x", "", -1], ["torre", Vector2i(82, 22), "z", "", -1], ["cisterna", Vector2i(59, 52), "x", "", -1],
	["cripta", Vector2i(69, 46), "z", "ch_cripta", -1],
]
## arredi: stanza, tipo, lato (N S W E = schiena al muro, "C" = in mezzo), posto lungo il muro (o angolo), verso se in mezzo
const ARREDI := [
	[0, "scalone", "N", 4], [0, "orologio_fermo", "N", 1], [0, "orologio_fermo", "N", 11], [0, "armatura", "W", 3], [0, "armatura", "E", 3], [0, "armatura", "W", 9], [0, "armatura", "E", 9],
	[0, "specchio_signore", "W", 11], [0, "statua_velata", "C", Vector2(2, 0), "N"],
	[1, "tavola_festa", "C", Vector2(2, 3), "N"], [1, "camino", "N", 5], [1, "credenza", "N", 1], [1, "credenza", "N", 9], [1, "orologio_fermo", "N", 8],
	[2, "camino", "N", 6], [2, "paiolo", "N", 8], [2, "madia_pane", "W", 5], [2, "tavolo_casa", "C", Vector2(4, 4), "N"], [2, "candele_appese", "E", 5], [2, "credenza", "N", 3],
	[3, "libreria", "N", 0], [3, "libreria", "N", 2], [3, "libreria", "N", 8], [3, "libreria", "N", 11], [3, "camino", "N", 5], [3, "libreria", "E", 2], [3, "libreria", "E", 6],
	[3, "libreria", "C", Vector2(2, 4), "N"], [3, "libreria", "C", Vector2(4, 4), "N"], [3, "libreria", "C", Vector2(8, 4), "N"], [3, "scrittoio", "C", Vector2(5, 7), "N"], [3, "guardaroba", "W", 7],
	[4, "spinetta", "N", 5], [4, "sedia_casa", "C", Vector2(3, 5), "S"], [4, "sedia_casa", "C", Vector2(5, 5), "S"], [4, "sedia_casa", "C", Vector2(7, 5), "S"], [4, "sedia_casa", "C", Vector2(9, 5), "S"],
	[4, "statua_velata", "N", 1], [4, "statua_velata", "N", 11], [4, "leggio", "C", Vector2(8, 2), "N"], [4, "guardaroba", "E", 4],
	[5, "armatura", "N", 0], [5, "armatura", "N", 14], [5, "statua_velata", "S", 1],
	[6, "catafalco", "N", 4], [6, "banco_marcio", "C", Vector2(1, 4), "S"], [6, "banco_marcio", "C", Vector2(7, 4), "S"], [6, "banco_marcio", "C", Vector2(1, 6), "S"], [6, "banco_marcio", "C", Vector2(7, 6), "S"],
	[6, "acquasantiera", "N", 1], [6, "ceri", "N", 2], [6, "ceri", "N", 8], [6, "statua_velata", "N", 9],
	[7, "letto_casa", "N", 0], [7, "scrittoio", "N", 5], [7, "credenza", "N", 2], [7, "lume_casa", "N", 4],
	[8, "orologio_fermo", "N", 12], [8, "statua_velata", "N", 21], [8, "armatura", "N", 26], [8, "orologi_debito", "N", 17],
	[9, "letto_baldacchino", "N", 5], [9, "specchio_signore", "N", 1], [9, "guardaroba", "W", 5], [9, "camino", "N", 8], [9, "tappeto_casa", "C", Vector2(4, 4), "N"], [9, "sedia_casa", "C", Vector2(8, 5), "N"], [9, "credenza", "E", 3],
	[10, "letto_casa", "N", 1], [10, "cavallo_dondolo", "C", Vector2(7, 3), "N"], [10, "culla", "N", 5], [10, "guardaroba", "E", 5], [10, "tappeto_casa", "C", Vector2(3, 4), "N"], [10, "scrittoio", "N", 8],
	[11, "letto_ferro", "N", 1], [11, "letto_ferro", "N", 3], [11, "paravento", "N", 9], [11, "guardaroba", "W", 4], [11, "tavolo_casa", "C", Vector2(6, 4), "N"],
	[12, "scrittoio", "C", Vector2(5, 3), "N"], [12, "libreria", "N", 1], [12, "libreria", "N", 9], [12, "libreria", "N", 11], [12, "orologi_debito", "N", 3], [12, "camino", "W", 4], [12, "clessidra", "N", 7], [12, "guardaroba", "E", 4],
	[13, "orologio_malora", "N", 5], [13, "ingranaggio_rotto", "N", 1], [13, "ingranaggio_rotto", "N", 13], [13, "corda_campana", "W", 5], [13, "scala_legno", "E", 3], [13, "banco_orologiaio", "W", 11],
	[14, "bare_nuove", "N", 8], [14, "scala_legno", "N", 0], [14, "teschi", "N", 14], [14, "travi_crollate", "C", Vector2(6, 5), "N"], [14, "guardaroba", "E", 7], [14, "credenza", "N", 4],
	[15, "colonna_rotta", "C", Vector2(4, 3), "N"], [15, "colonna_navata", "C", Vector2(8, 3), "N"], [15, "colonna_navata", "C", Vector2(4, 6), "N"], [15, "colonna_rotta", "C", Vector2(8, 6), "N"], [15, "angelo_sommerso", "N", 8],
	[16, "bara_bimba", "N", 6], [16, "statua_velata", "N", 3], [16, "statua_velata", "N", 10], [16, "arca_ossa", "N", 1], [16, "ceri", "N", 5], [16, "ceri", "N", 8], [16, "catafalco", "C", Vector2(1, 7), "N"], [16, "catafalco", "C", Vector2(10, 7), "N"], [16, "ossario", "N", 12],
]
## nemici: tipo, stanza, posto, forza
const NEMICI := [
	["zombie", 0, Vector2(4, 6), 1.5], ["ghoul", 2, Vector2(6.5, 6.5), 1.5], ["zombie", 2, Vector2(2, 3), 1.5], ["zombie", 5, Vector2(4, 4), 1.4],
	["wraith", 3, Vector2(10.5, 7), 1.5], ["ghoul", 3, Vector2(1.5, 2.5), 1.5], ["cultist", 4, Vector2(10, 7.5), 1.5], ["zombie", 4, Vector2(3, 8), 1.5],
	["skeleton", 6, Vector2(5.5, 4), 1.6], ["skel_archer", 6, Vector2(2, 2), 1.6],
	["ghoul_pale", 9, Vector2(3, 7), 1.6], ["zombie", 11, Vector2(9.5, 6), 1.6], ["zombie", 11, Vector2(4, 4.5), 1.6], ["ghoul", 8, Vector2(22, 3), 1.5],
	["rat", 14, Vector2(3, 5), 1.5], ["rat", 14, Vector2(4, 7), 1.5], ["rat", 14, Vector2(12, 4), 1.5], ["ghoul", 14, Vector2(10, 8), 1.7], ["zombie_bloated", 14, Vector2(12, 7), 1.6],
	["ghoul", 15, Vector2(6, 5), 1.8], ["ghoul_pale", 15, Vector2(10, 7), 1.8], ["spider", 15, Vector2(2, 7), 1.7],
	["skeleton", 16, Vector2(3, 9), 1.8], ["skel_brute", 16, Vector2(11, 9), 1.7], ["wraith", 16, Vector2(7, 6), 1.7],
]
const TORCE := [[0, 3], [0, 9], [1, 4], [1, 7], [2, 1], [3, 4], [3, 7], [4, 3], [4, 9], [5, 7], [5, 11], [6, 3], [6, 7], [7, 7], [8, 8], [8, 24], [9, 4], [9, 7], [10, 4], [10, 7], [11, 3], [11, 7], [12, 5], [12, 8],
	[13, 4], [13, 11], [14, 2], [14, 7], [14, 12], [15, 2], [15, 10], [16, 2], [16, 11], [16, 7]]
## i punti della storia (castello.gd): k, nome, stanza, posto, altro
const PUNTI := [
	["uscita", "Portone", 0, Vector2(6.5, 14.3), {}],
	["scala", "Scalone", 0, Vector2(6.5, 3.7), {"a": "Pianerottolo", "chiave": "ch_piano", "testo": "SALI LO SCALONE"}], ["scala", "Pianerottolo", 8, Vector2(1.5, 2.5), {"a": "Scalone", "testo": "SCENDI NELL'ATRIO"}],
	["scala", "Botola", 2, Vector2(1.5, 1.5), {"a": "FondoBotola", "chiave": "ch_cantina", "testo": "SCENDI IN CANTINA"}], ["scala", "FondoBotola", 14, Vector2(1.6, 1.8), {"a": "Botola", "testo": "RISALI IN CUCINA"}],
	# documenti
	["doc", "governante", 7, Vector2(6, 2.2), {}], ["doc", "cuoco", 2, Vector2(3.4, 5.5), {}], ["doc", "invito", 0, Vector2(9.5, 11), {}], ["doc", "orologiaio", 3, Vector2(6, 9), {}],
	["doc", "medico", 11, Vector2(9.2, 3.2), {}], ["doc", "baronessa", 9, Vector2(2, 2.2), {}], ["doc", "ottavia", 10, Vector2(8.6, 2.2), {}], ["doc", "cappellano", 6, Vector2(5.5, 3), {}],
	["doc", "fedele", 16, Vector2(8.6, 3), {}], ["doc", "becchino", 14, Vector2(9, 2.4), {}],
	# oggetti
	["oggetto", "ch_piano", 3, Vector2(6, 6.2), {}], ["oggetto", "spartito", 11, Vector2(6.8, 3.2), {}], ["oggetto", "ch_cantina", 9, Vector2(10.2, 4), {}], ["oggetto", "ore", 10, Vector2(7.5, 4.8), {}],
	["oggetto", "minuti", 1, Vector2(6, 5.6), {}], ["oggetto", "ch_cripta", 6, Vector2(8.7, 2.3), {}], ["oggetto", "carica", 16, Vector2(7, 2.2), {}],
	["premio", "Cisterna", 15, Vector2(11, 1.6), {}], ["premio", "Studio", 12, Vector2(11.4, 7), {}],
	# la galleria: cinque ritratti, l'ordine sta nel quaderno della governante
	["ritratto", "annegato", 5, Vector2(2, 0), {"v": 0}], ["ritratto", "cane", 5, Vector2(3.9, 0), {"v": 1}], ["ritratto", "sposa", 5, Vector2(5.8, 0), {"v": 2}], ["ritratto", "bruciato", 5, Vector2(10.3, 0), {"v": 3}], ["ritratto", "ansaldo", 5, Vector2(12.3, 0), {"v": 4}],
	["spinetta", "Spinetta", 4, Vector2(6, 1.7), {}], ["orologio", "Orologio", 13, Vector2(7.5, 2.8), {}],
	# armadi dove nascondersi e cordoni della servitu'
	["nascondi", "ArmadioBiblioteca", 3, Vector2(1.5, 8), {}], ["nascondi", "ArmadioMusica", 4, Vector2(11.5, 5), {}], ["nascondi", "ArmadioPadronale", 9, Vector2(1.5, 6), {}], ["nascondi", "ArmadioOttavia", 10, Vector2(9.5, 6), {}],
	["nascondi", "ArmadioOspiti", 11, Vector2(1.5, 5), {}], ["nascondi", "ArmadioStudio", 12, Vector2(11.5, 5), {}], ["nascondi", "ArmadioCantina", 14, Vector2(13.5, 8), {}],
	["cordone", "CordoneAtrio", 0, Vector2(12.4, 7.5), {}], ["cordone", "CordonePranzo", 1, Vector2(0.6, 5.5), {}], ["cordone", "CordonePadronale", 9, Vector2(11.4, 1.4), {}], ["cordone", "CordoneCorridoio", 8, Vector2(16.4, 0.7), {}],
	# chi c'e'
	["barone", "Barone", 12, Vector2(6, 2.3), {}], ["bimba", "BimbaAtrio", 0, Vector2(6.5, 5.4), {}], ["bimba", "BimbaCorridoio", 8, Vector2(25, 2.5), {}], ["bimba", "BimbaCripta", 16, Vector2(7, 4), {}],
	["cane", "Cane1", 8, Vector2(9.5, 0.9), {}], ["cane", "Cane2", 8, Vector2(14.5, 0.9), {}], ["cane", "Cane3", 8, Vector2(19.5, 0.9), {}],
	["invitato", "I0", 1, Vector2(2.9, 2.5), {}], ["invitato", "I1", 1, Vector2(5.2, 2.5), {}], ["invitato", "I2", 1, Vector2(7.4, 2.5), {}], ["invitato", "I3", 1, Vector2(3.8, 5.5), {}], ["invitato", "I4", 1, Vector2(8.6, 5.5), {}],
	# il giro del maggiordomo
	["ronda", "R0", 0, Vector2(6.5, 8), {}], ["ronda", "R1", 1, Vector2(10.5, 6.5), {}], ["ronda", "R2", 2, Vector2(4.5, 7), {}], ["ronda", "R3", 5, Vector2(7.5, 3.5), {}], ["ronda", "R4", 3, Vector2(6.5, 8.4), {}], ["ronda", "R5", 4, Vector2(6.5, 7), {}],
	["ronda", "R6", 8, Vector2(8, 2.5), {}], ["ronda", "R7", 9, Vector2(6, 7.5), {}], ["ronda", "R8", 12, Vector2(3.5, 6), {}], ["ronda", "R9", 8, Vector2(22, 2.5), {}], ["ronda", "R10", 11, Vector2(8, 6.3), {}],
]

var radice: Node3D


func _init() -> void:
	if ResourceLoader.exists(FILE) and not OS.get_cmdline_user_args().has("rifai"):
		print("CASTELLO: la scena c'e' gia', non la tocco")
		quit()
		return
	radice = Node3D.new()
	radice.name = "Area"
	radice.set_script(load("res://scripts/vista_area.gd"))
	var stanze: Array[Rect2i] = []
	var temi: Array[int] = []
	for s: Array in STANZE:
		stanze.append(s[1])
		temi.append(3)
	var col := func(i: int) -> Array: return STANZE.map(func(s): return s[i])
	var meta := {"nota": "CASTEL MALORA (castello.gd). Pianta, Torce, Nemici e Arredi3D come nelle altre aree. Malora = punti della storia (meta k): porta, doc, oggetto, ritratto, scala, nascondi, cordone, ronda, barone, bimba, cane, invitato, orologio, uscita, premio. Spostare un punto lo sposta nel gioco.",
		"mw": 104, "mh": 68, "rooms": stanze, "themes": temi, "exit_cell": Vector2i(24, 36), "boss_kind": "", "boss_pos": Vector2.ZERO, "boss_tint": Color.WHITE, "temi": temi.duplicate(),
		"stanze_nomi": col.call(0), "look_pavimento": "parquet", "look_pavimenti": col.call(2), "look_tinte_pavimenti": col.call(3), "look_muro": "malora", "look_muri": col.call(4), "look_tinte_muri": col.call(5),
		"look_finestre": [0, 1, 4, 8, 9, 10, 12], "look_guide": [Rect2i(23, 26, 3, 10), Rect2i(17, 16, 13, 2), Rect2i(55, 22, 26, 2)],
		"look_manto": "polvere", "look_manto_quanto": -0.05, "look_torcia": "candelabro", "look_colore_pavimento": Color(0.22, 0.14, 0.09), "look_colore_muri": Color(0.2, 0.1, 0.09), "look_colore_accento": Color(0.55, 0.4, 0.15),
		"look_luce_ambiente": 0.62, "look_luce_eroe": 1.45, "look_colore_eroe": Color(1.0, 0.93, 0.85), "look_energia_stanze": 1.7, "look_colore_ambiente": Color(0.4, 0.44, 0.58), "look_colore_torce": Color(1.0, 0.64, 0.34),
		"look_colore_torce_2d": Color(1.0, 0.64, 0.34), "look_energia_torce": 2.6, "look_luce_stanze": Color(0.55, 0.62, 0.85), "look_fog_colore": Color(0.03, 0.03, 0.05), "look_fog_densita": 0.012, "look_sostituti": {"bonfire": "scoria"}}
	for k: String in meta:
		radice.set_meta(k, meta[k])
	var gm := GridMap.new()
	gm.name = "Pianta"
	gm.mesh_library = load("res://scenes/aree/pianta3d.tres") as MeshLibrary
	gm.cell_size = Vector3.ONE
	gm.cell_center_x = false
	gm.cell_center_y = false
	gm.cell_center_z = false
	radice.add_child(gm)
	gm.owner = radice
	for q: Rect2i in stanze + (PASSAGGI as Array):
		for y in range(q.position.y, q.end.y):
			for x in range(q.position.x, q.end.x):
				gm.set_cell_item(Vector3i(x, 0, y), 0)
	var torce := _gruppo("Torce")
	for t: Array in TORCE:
		var r: Rect2i = stanze[t[0]]
		_punto(torce, "Torcia", Vector2(r.position) + Vector2(t[1] + 0.5, -0.5), {})
	var ogg := _gruppo("Oggetti")      # il letto da campo della governante: la stanza dove si riposa
	_punto(ogg, "Riposo", Vector2(stanze[7].position + Vector2i(2, 3)), {"via": "add_prop", "kind": "bonfire"})
	var nem := _gruppo("Nemici")
	for n: Array in NEMICI:
		_punto(nem, n[0], Vector2(stanze[n[1]].position) + (n[2] as Vector2), {"k": n[0], "mult": n[3], "elite": false})
	var arr := _gruppo("Arredi3D")
	var i := 0
	for a: Array in ARREDI:
		i += 1
		_arredo(arr, stanze[a[0]], a, hash("%s%d" % [a[1], i]))
	var mal := _gruppo("Malora")
	for p: Array in PORTE:
		var c: Vector2i = p[1]
		var m := _punto(mal, "Porta_" + str(p[0]), Vector2(c) + (Vector2(1.0, 0.5) if p[2] == "x" else Vector2(0.5, 1.0)), {"k": "porta", "nome": p[0], "chiave": p[3], "chiavistello": p[4]})
		m.rotation.y = 0.0 if p[2] == "x" else PI * 0.5
	for p: Array in PUNTI:
		var d: Dictionary = (p[4] as Dictionary).duplicate()
		d["k"] = p[0]
		d["nome"] = p[1]
		_punto(mal, p[1], Vector2(stanze[p[2]].position) + (p[3] as Vector2), d)
		if p[0] == "ritratto":
			var st := 0      # il numero che sceglie proprio quella tela
			var r := RandomNumberGenerator.new()
			for giro in 400:      # i semi piccoli danno tutti lo stesso numero: si passa da hash
				st = hash("ritratto%d" % giro)
				r.state = st
				if r.randi() % 5 == int(d["v"]):
					break
			var q := _punto(arr, "ritratto", Vector2(stanze[p[2]].position) + (p[3] as Vector2) + Vector2(0, 0.02), {"k": "dec:ritratto", "st": str(st), "os": "777"})
			q.rotation.y = 0.0
	var ps := PackedScene.new()
	ps.pack(radice)
	print("CASTELLO scritto ", error_string(ResourceSaver.save(ps, FILE)), " arredi=", ARREDI.size(), " punti=", PUNTI.size())
	radice.free()
	quit()


func _gruppo(nome: String) -> Node3D:
	var g := Node3D.new()
	g.name = nome
	radice.add_child(g)
	g.owner = radice
	return g


func _punto(g: Node3D, nome: String, p: Vector2, meta: Dictionary) -> Marker3D:
	var m := Marker3D.new()
	m.name = nome
	m.position = Vector3(p.x, 0, p.y)
	m.gizmo_extents = 0.4
	for k: String in meta:
		m.set_meta(k, meta[k])
	g.add_child(m, true)
	m.owner = radice
	return m


func _arredo(g: Node3D, r: Rect2i, a: Array, st: int) -> void:
	var f := Vector2(InterniPezzi.TIPI[a[1]][1])
	var o := Vector2(r.position)
	var e := Vector2(r.end)
	var lato := str(a[2])
	var p := Vector2.ZERO
	match lato:
		"N":
			p = Vector2(o.x + float(a[3]) + f.x * 0.5, o.y + f.y * 0.5)
		"S":
			p = Vector2(o.x + float(a[3]) + f.x * 0.5, e.y - f.y * 0.5)
		"W":
			p = Vector2(o.x + f.y * 0.5, o.y + float(a[3]) + f.x * 0.5)
		"E":
			p = Vector2(e.x - f.y * 0.5, o.y + float(a[3]) + f.x * 0.5)
		_:
			p = o + (a[3] as Vector2) + f * 0.5
	var m := _punto(g, a[1], p, {"k": "dec:" + str(a[1]), "st": str(st), "os": "777"})
	m.rotation.y = YAW[lato if lato != "C" else str(a[4])]
