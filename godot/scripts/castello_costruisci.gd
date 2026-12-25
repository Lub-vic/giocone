extends SceneTree
## Scrive UNA VOLTA la scena di Castel Malora (scenes/aree/castello.tscn). Da li' in poi comanda la scena: stanze, arredi,
## nemici, porte, documenti e punti si spostano in Godot. Se la scena c'e' gia' non la tocca (per rifarla: -- rifai, e si
## perde cio' che e' stato cambiato a mano).
##   Godot --headless --path godot --script res://scripts/castello_costruisci.gd [-- rifai]
## La logica (porte, chiavi, documenti, il maggiordomo, l'orologio) sta in castello.gd, che legge il nodo Malora.

const FILE := "res://scenes/aree/castello.tscn"
const YAW := {"N": 0.0, "S": PI, "W": PI * 0.5, "E": -PI * 0.5}

## nome, riquadro, pavimento, tinta pavimento, muro, tinta muro
## La pianta e' una sola impronta ripetuta sui tre piani, uno di fianco all'altro nella scena: il piano nobile sta 76 celle
## a destra del piano terra, i sotterranei 50 celle piu' in basso. Cosi' il pianerottolo e' sopra l'atrio, la cripta sotto la
## cappella, le due scale a chiocciola nelle stesse torri. Le finestre stanno solo dove a nord c'e' l'aperto.
const STANZE := [
	["ATRIO", Rect2i(28, 28, 13, 15), "encausto", Color(0.2, 0.19, 0.19), "gotico", Color(0.19, 0.035, 0.045)],
	["SALA DA PRANZO", Rect2i(14, 29, 12, 9), "spina", Color(0.21, 0.12, 0.08), "gotico", Color(0.055, 0.13, 0.095)],
	["CUCINA", Rect2i(14, 11, 10, 9), "ottagoni", Color(0.33, 0.34, 0.29), "piastrelle", Color(0.24, 0.26, 0.19)],
	["BIBLIOTECA", Rect2i(43, 29, 13, 10), "spina", Color(0.18, 0.105, 0.07), "gotico", Color(0.075, 0.11, 0.07)],
	["SALA DELLA MUSICA", Rect2i(43, 10, 13, 10), "spina", Color(0.23, 0.15, 0.12), "gotico", Color(0.15, 0.1, 0.2)],
	["GALLERIA DEI RITRATTI", Rect2i(27, 19, 15, 7), "damasco", Color(0.14, 0.03, 0.045), "gotico", Color(0.17, 0.05, 0.05)],
	["CAPPELLA", Rect2i(29, 8, 11, 9), "encausto", Color(0.17, 0.17, 0.2), "cappella", Color(0.2, 0.2, 0.23)],
	["STANZA DELLA GOVERNANTE", Rect2i(43, 41, 8, 6), "tavolato", Color(0.29, 0.2, 0.13), "gotico", Color(0.27, 0.19, 0.1)],
	["CORRIDOIO DELLE FINESTRE", Rect2i(104, 10, 28, 5), "damasco", Color(0.075, 0.085, 0.13), "gotico", Color(0.09, 0.115, 0.18)],
	["CAMERA PADRONALE", Rect2i(90, 10, 12, 10), "damasco", Color(0.12, 0.055, 0.13), "gotico", Color(0.16, 0.06, 0.15)],
	["STANZA DI OTTAVIA", Rect2i(119, 24, 11, 10), "tavolato", Color(0.3, 0.25, 0.23), "gotico", Color(0.27, 0.16, 0.18)],
	["CAMERA DEGLI OSPITI", Rect2i(90, 28, 12, 8), "spina", Color(0.17, 0.15, 0.12), "gotico", Color(0.1, 0.16, 0.14)],
	["STUDIO DEL BARONE", Rect2i(104, 37, 13, 9), "damasco", Color(0.06, 0.1, 0.075), "gotico", Color(0.14, 0.075, 0.045)],
	["TORRE DELL'OROLOGIO", Rect2i(134, 4, 16, 15), "ferro", Color(0.17, 0.175, 0.2), "torre", Color(0.15, 0.13, 0.145)],
	["CANTINA", Rect2i(8, 58, 15, 10), "cesto", Color(0.21, 0.13, 0.1), "volta", Color(0.2, 0.125, 0.1)],
	["CISTERNA", Rect2i(18, 75, 13, 9), "cesto", Color(0.12, 0.16, 0.16), "volta", Color(0.12, 0.165, 0.165)],
	["CRIPTA DEI MALORA", Rect2i(27, 56, 14, 12), "funebre", Color(0.27, 0.27, 0.3), "cripta", Color(0.27, 0.27, 0.31)],
	["CORRIDOIO DELLA SERVITU'", Rect2i(14, 22, 11, 4), "ottagoni", Color(0.25, 0.25, 0.21), "piastrelle", Color(0.2, 0.21, 0.16)],
	["CORRIDOIO DI LEVANTE", Rect2i(44, 22, 24, 4), "encausto", Color(0.17, 0.165, 0.175), "gotico", Color(0.06, 0.09, 0.12)],
	["SCALA DELLA SERVITU'", Rect2i(5, 20, 7, 7), "tavolato", Color(0.17, 0.12, 0.09), "torre", Color(0.16, 0.14, 0.14)],
	["TORRETTA DI LEVANTE", Rect2i(58, 28, 7, 7), "spina", Color(0.17, 0.1, 0.075), "torre", Color(0.14, 0.12, 0.14)],
	["FOSSA DEI PESI", Rect2i(61, 8, 10, 10), "ferro", Color(0.13, 0.13, 0.15), "torre", Color(0.12, 0.11, 0.125)],
	["PIANEROTTOLO", Rect2i(104, 28, 13, 7), "damasco", Color(0.13, 0.035, 0.05), "gotico", Color(0.19, 0.035, 0.045)],
	["CORRIDOIO DELLE CAMERE", Rect2i(90, 22, 27, 4), "damasco", Color(0.1, 0.05, 0.07), "gotico", Color(0.12, 0.075, 0.1)],
	["ANDITO", Rect2i(108, 16, 4, 5), "tavolato", Color(0.15, 0.11, 0.1), "gotico", Color(0.08, 0.08, 0.12)],
	["CIMA DELLA SCALA", Rect2i(81, 20, 7, 7), "tavolato", Color(0.19, 0.14, 0.11), "torre", Color(0.16, 0.14, 0.14)],
	["CAMERINO SEGRETO", Rect2i(134, 28, 7, 7), "tavolato", Color(0.24, 0.17, 0.17), "torre", Color(0.17, 0.12, 0.14)],
	["CUNICOLO", Rect2i(8, 70, 34, 3), "cesto", Color(0.14, 0.12, 0.115), "cripta", Color(0.17, 0.165, 0.18)],
]
## angoli tagliati: stanza, angolo (0 NO 1 NE 2 SO 3 SE), celle
const SMUSSI := [Vector3i(4, 0, 2), Vector3i(4, 1, 2), Vector3i(6, 0, 3), Vector3i(6, 1, 3), Vector3i(10, 0, 2), Vector3i(10, 1, 2), Vector3i(13, 0, 4), Vector3i(13, 1, 4), Vector3i(13, 2, 4), Vector3i(13, 3, 4),
	Vector3i(15, 0, 2), Vector3i(15, 1, 2), Vector3i(15, 2, 2), Vector3i(15, 3, 2), Vector3i(16, 0, 3), Vector3i(16, 1, 3),
	Vector3i(19, 0, 2), Vector3i(19, 1, 2), Vector3i(19, 2, 2), Vector3i(19, 3, 2), Vector3i(20, 0, 2), Vector3i(20, 1, 2), Vector3i(20, 2, 2), Vector3i(20, 3, 2), Vector3i(21, 0, 3), Vector3i(21, 1, 3), Vector3i(21, 2, 3), Vector3i(21, 3, 3), Vector3i(25, 0, 2), Vector3i(25, 1, 2), Vector3i(25, 2, 2), Vector3i(25, 3, 2), Vector3i(26, 0, 2), Vector3i(26, 1, 2), Vector3i(26, 2, 2), Vector3i(26, 3, 2)]
## finestre a sesto acuto sul muro nord: stanza, x
const VETRATE := [Vector2i(4, 3), Vector2i(4, 9), Vector2i(8, 3), Vector2i(8, 9), Vector2i(8, 14), Vector2i(8, 19), Vector2i(8, 25), Vector2i(9, 1), Vector2i(10, 2), Vector2i(10, 8), Vector2i(6, 3), Vector2i(6, 7)]
## la luce d'ambiente di ogni stanza
const LUCI := [Color(0.75, 0.32, 0.36), Color(0.34, 0.6, 0.45), Color(0.62, 0.62, 0.4), Color(0.4, 0.55, 0.4), Color(0.52, 0.42, 0.85), Color(0.8, 0.3, 0.3), Color(0.5, 0.42, 0.8), Color(1.0, 0.68, 0.42), Color(0.36, 0.5, 0.95),
	Color(0.62, 0.34, 0.75), Color(0.66, 0.5, 0.68), Color(0.36, 0.66, 0.56), Color(0.38, 0.6, 0.42), Color(0.42, 0.55, 0.85), Color(0.6, 0.4, 0.34), Color(0.28, 0.62, 0.62), Color(0.5, 0.56, 0.85),
	Color(0.55, 0.55, 0.38), Color(0.36, 0.46, 0.7), Color(0.6, 0.45, 0.34), Color(0.42, 0.5, 0.42), Color(0.36, 0.46, 0.7), Color(0.72, 0.3, 0.36), Color(0.6, 0.3, 0.46), Color(0.34, 0.42, 0.7), Color(0.6, 0.45, 0.36), Color(0.72, 0.42, 0.5), Color(0.42, 0.44, 0.6)]
## passaggi scavati nel muro (celle)
const PASSAGGI := [Rect2i(26, 33, 2, 2), Rect2i(18, 26, 2, 3), Rect2i(18, 20, 2, 2), Rect2i(38, 26, 2, 2), Rect2i(25, 22, 2, 2), Rect2i(42, 22, 2, 2), Rect2i(34, 17, 2, 2), Rect2i(41, 33, 2, 2), Rect2i(49, 26, 2, 3), Rect2i(49, 20, 2, 2), Rect2i(41, 41, 2, 2), Rect2i(12, 23, 2, 2), Rect2i(56, 30, 2, 2), Rect2i(65, 18, 2, 4), Rect2i(95, 20, 2, 2), Rect2i(95, 26, 2, 2), Rect2i(109, 26, 2, 2), Rect2i(109, 35, 2, 2), Rect2i(117, 32, 2, 2), Rect2i(109, 15, 2, 1), Rect2i(109, 21, 2, 1), Rect2i(130, 31, 4, 2), Rect2i(88, 23, 2, 2), Rect2i(132, 12, 2, 2), Rect2i(13, 68, 2, 2), Rect2i(33, 68, 2, 2), Rect2i(23, 73, 2, 2)]
## porte: nome, prima cella, verso ("x" = due celle affiancate in x, si passa in su e in giu'), chiave, da che stanza si toglie il chiavistello
const PORTE := [
	["pranzo", Vector2i(27, 33), "z", "", -1],
	["pranzo_corridoio", Vector2i(18, 27), "x", "", -1],
	["cucina", Vector2i(18, 21), "x", "", -1],
	["galleria", Vector2i(38, 27), "x", "", -1],
	["galleria_cucina", Vector2i(25, 22), "z", "", -1],
	["galleria_musica", Vector2i(43, 22), "z", "", 18],
	["cappella", Vector2i(34, 18), "x", "ch_cappella", -1],
	["biblioteca", Vector2i(41, 33), "z", "ch_biblioteca", -1],
	["biblioteca_corridoio", Vector2i(49, 27), "x", "", -1],
	["musica", Vector2i(49, 21), "x", "", -1],
	["stanza_governante", Vector2i(41, 41), "z", "", -1],
	["fossa", Vector2i(65, 20), "x", "", -1],
	["padronale", Vector2i(95, 21), "x", "", -1],
	["stanza_ottavia", Vector2i(117, 32), "z", "ch_ottavia", -1],
	["ospiti", Vector2i(95, 26), "x", "", -1],
	["studio", Vector2i(109, 35), "x", "", -1],
	["finestre", Vector2i(109, 15), "x", "", -1],
	["camerino", Vector2i(131, 31), "z", "", -1],
	["torre", Vector2i(132, 12), "z", "", -1],
	["cisterna", Vector2i(23, 73), "x", "", -1],
	["cripta", Vector2i(33, 69), "x", "ch_cripta", -1],
]
## arredi: stanza, tipo, lato (N S W E = schiena al muro, "C" = in mezzo), posto lungo il muro (o angolo), verso se in mezzo
const ARREDI := [
	[0, "scalone", "N", 4], [0, "pendola_gotica", "N", 3], [0, "manichino_lutto", "N", 9], [0, "busto_bendato", "W", 2], [0, "busto_bendato", "E", 2], [0, "specchio_lutto", "W", 8], [0, "servo_muto", "E", 9], [0, "attaccapanni_lutto", "W", 12],
	[0, "divano_velluto", "E", 11], [0, "candeliere_alto", "W", 4], [0, "candeliere_alto", "E", 4], [0, "lampadario_gotico", "C", Vector2(6.5, 7.5), "N"], [0, "fiori_secchi", "C", Vector2(3, 4.2), "N"],
	[1, "tappeto_malora", "C", Vector2(5.5, 4.2), "N", 0], [1, "tavola_festa", "C", Vector2(2, 3), "N"], [1, "camino_gotico", "N", 6], [1, "buffet_campane", "N", 0], [1, "trofei", "C", Vector2(1.6, 0), "N"], [1, "servo_muto", "W", 7], [1, "servo_muto", "E", 2],
	[1, "sedia_gotica", "C", Vector2(1, 3), "W"], [1, "sedia_gotica", "C", Vector2(9, 3), "E"], [1, "pendola_gotica", "S", 9], [1, "manichino_lutto", "S", 2], [1, "lampadario_gotico", "C", Vector2(5.5, 4), "N"],
	[2, "cucina_ghisa", "N", 4], [2, "acquaio", "N", 7], [2, "campanelli_servitu", "C", Vector2(7.6, 0), "N"], [2, "banco_macellaio", "C", Vector2(4, 4), "N"], [2, "ganci_carne", "W", 5], [2, "ganci_carne", "E", 1], [2, "carbone", "E", 6], [2, "gabbia_canarino", "S", 1],
	[3, "libreria", "N", 0], [3, "libreria", "N", 2], [3, "libreria", "N", 4], [3, "libreria", "N", 8], [3, "libreria", "N", 10], [3, "camino_gotico", "E", 3], [3, "libreria", "E", 6], [3, "guardaroba_gotico", "W", 7], [3, "libreria", "C", Vector2(2, 3), "N"], [3, "libreria", "C", Vector2(4, 3), "N"],
	[3, "bacheca_farfalle", "W", 1], [3, "tappeto_malora", "C", Vector2(8.5, 5.5), "N", 1], [3, "poltrona_orecchie", "C", Vector2(9, 5), "W"], [3, "scrittoio_barone", "C", Vector2(5, 7), "N"], [3, "mappamondo", "C", Vector2(9, 2), "N"], [3, "scala_chiocciola", "C", Vector2(10, 8), "N"], [3, "busto_bendato", "S", 4], [3, "lampadario_gotico", "C", Vector2(6.5, 4.6), "N"],
	[4, "spinetta", "N", 5], [4, "arpa", "N", 8], [4, "grammofono", "N", 4], [4, "tappeto_malora", "C", Vector2(6.5, 5.6), "N", 2], [4, "sedia_gotica", "C", Vector2(3, 5), "S"], [4, "sedia_gotica", "C", Vector2(5, 5), "S"], [4, "sedia_gotica", "C", Vector2(7, 5), "S"], [4, "sedia_gotica", "C", Vector2(9, 5), "S"],
	[4, "sedia_gotica", "C", Vector2(4, 7), "S"], [4, "sedia_gotica", "C", Vector2(8, 7), "S"], [4, "guardaroba_gotico", "E", 4], [4, "divano_velluto", "W", 7], [4, "candeliere_alto", "C", Vector2(3, 1), "N"], [4, "candeliere_alto", "C", Vector2(9, 1), "N"], [4, "manichino_lutto", "S", 11], [4, "lampadario_gotico", "C", Vector2(6.5, 4), "N"],
	[5, "busto_bendato", "N", 0], [5, "busto_bendato", "N", 14], [5, "corona_capelli", "S", 1], [5, "busto_bendato", "S", 3], [5, "divano_velluto", "S", 5], [5, "corona_capelli", "S", 8], [5, "busto_bendato", "S", 10], [5, "fiori_secchi", "C", Vector2(4, 1.3), "N"], [5, "fiori_secchi", "C", Vector2(10.4, 1.3), "N"],
	[6, "altare_gotico", "N", 4], [6, "banco_gotico", "C", Vector2(1, 4), "S"], [6, "banco_gotico", "C", Vector2(7, 4), "S"], [6, "banco_gotico", "C", Vector2(1, 6), "S"], [6, "banco_gotico", "C", Vector2(7, 6), "S"], [6, "candeliere_alto", "C", Vector2(3, 1), "N"], [6, "candeliere_alto", "C", Vector2(7, 1), "N"],
	[6, "madonna_velata", "C", Vector2(8, 1), "N"], [6, "confessionale_nero", "S", 1], [6, "angelo_piangente", "S", 9], [6, "fiori_secchi", "C", Vector2(4.2, 1.7), "N"], [6, "fiori_secchi", "C", Vector2(6.6, 1.8), "N"],
	[7, "macchina_cucire", "N", 2], [7, "scrittoio_barone", "N", 4], [7, "letto_governante", "C", Vector2(7, 0), "N"], [7, "gabbia_canarino", "W", 4], [7, "poltrona_orecchie", "C", Vector2(4, 4), "E"], [7, "manichino_lutto", "E", 4], [7, "tappeto_malora", "C", Vector2(4.6, 3.1), "N", 2],
	[8, "pendola_gotica", "N", 12], [8, "specchio_lutto", "N", 17], [8, "specchio_lutto", "N", 23], [8, "manichino_lutto", "S", 9], [8, "divano_velluto", "S", 11], [8, "attaccapanni_lutto", "S", 16], [8, "corona_capelli", "S", 3], [8, "busto_bendato", "S", 18], [8, "carrozzina", "S", 24], [8, "busto_bendato", "S", 13],
	[9, "letto_baldacchino", "N", 5], [9, "toeletta", "N", 2], [9, "camino_gotico", "N", 8], [9, "guardaroba_gotico", "W", 5], [9, "specchio_lutto", "E", 6], [9, "manichino_lutto", "C", Vector2(3, 8), "N"], [9, "manichino_lutto", "C", Vector2(10, 8), "N"], [9, "divano_velluto", "S", 1], [9, "baule_viaggio", "C", Vector2(5, 4), "N"],
	[9, "tappeto_malora", "C", Vector2(6, 5.2), "N", 0],
	[10, "letto_velo", "N", 3], [10, "teatrino", "N", 6], [10, "casa_bambole", "W", 3], [10, "carrozzina", "W", 6], [10, "guardaroba_gotico", "E", 5], [10, "tavolino_te", "C", Vector2(3, 7), "N"], [10, "disegni_gesso", "C", Vector2(6.4, 5.8), "N"], [10, "giocattoli", "C", Vector2(8, 8.6), "N"], [10, "giocattoli", "C", Vector2(4.4, 3.6), "N"],
	[11, "letto_medico", "C", Vector2(1, 0), "N"], [11, "letto_medico", "C", Vector2(3, 0), "N"], [11, "armadio_medico", "N", 9], [11, "guardaroba_gotico", "W", 4], [11, "posa_morto", "E", 5], [11, "macchina_fotografica", "C", Vector2(8, 5), "W"], [11, "specchio_lutto", "E", 2], [11, "candeliere_alto", "S", 11], [11, "candeliere_alto", "E", 4],
	[11, "tappeto_malora", "C", Vector2(5, 5.4), "N", 1], [11, "baule_viaggio", "S", 3], [11, "fiori_secchi", "C", Vector2(10.2, 6.6), "N"],
	[12, "scrittoio_barone", "C", Vector2(5, 3), "N"], [12, "libreria", "N", 1], [12, "libreria", "N", 9], [12, "orologi_muro", "C", Vector2(4, 0), "N"], [12, "camino_gotico", "W", 3], [12, "cassaforte", "N", 12], [12, "mappamondo", "N", 11], [12, "guardaroba_gotico", "E", 4], [12, "pelle_orso", "C", Vector2(4.6, 6.4), "N"], [12, "bacheca_farfalle", "S", 8],
	[12, "poltrona_orecchie", "C", Vector2(2, 6), "W"], [12, "busto_bendato", "S", 1], [12, "busto_bendato", "S", 11], [12, "lampadario_gotico", "C", Vector2(7, 5), "N"],
	[13, "orologio_malora", "N", 5], [13, "pesi_catene", "N", 4], [13, "pesi_catene", "N", 11], [13, "ingranaggi_torre", "W", 5], [13, "ingranaggi_torre", "E", 5], [13, "ingranaggi_torre", "E", 9], [13, "ingranaggi_torre", "S", 5], [13, "ingranaggi_torre", "S", 9],
	[14, "scala_cantina", "N", 0], [14, "rastrelliera_vini", "N", 3], [14, "rastrelliera_vini", "N", 5], [14, "bare_impilate", "N", 8], [14, "botti_vino", "N", 11], [14, "botti_vino", "W", 5], [14, "guardaroba_gotico", "E", 7], [14, "carbone", "S", 10], [14, "colonna_gotica", "C", Vector2(4, 5), "N"], [14, "colonna_gotica", "C", Vector2(10, 5), "N"], [14, "manichino_lutto", "S", 1],
	[15, "colonna_gotica", "C", Vector2(3, 3), "N"], [15, "colonna_gotica", "C", Vector2(9, 3), "N"], [15, "colonna_gotica", "C", Vector2(3, 6), "N"], [15, "colonna_gotica", "C", Vector2(9, 6), "N"], [15, "angelo_piangente", "N", 8], [15, "candeliere_alto", "N", 4], [15, "vestito_galleggia", "C", Vector2(6.8, 4.6), "W"], [15, "carrozzina", "S", 5],
	[16, "bara_bimba", "N", 6], [16, "angelo_piangente", "N", 4], [16, "angelo_piangente", "N", 9], [16, "candeliere_alto", "N", 5], [16, "candeliere_alto", "N", 8], [16, "tomba_ringhiera", "C", Vector2(1, 7), "N"], [16, "tomba_ringhiera", "C", Vector2(10, 7), "N"], [16, "giocattoli", "C", Vector2(5.2, 2.2), "N"],
	[16, "fiori_secchi", "C", Vector2(6.2, 1.8), "N"], [16, "fiori_secchi", "C", Vector2(7.8, 1.9), "N"], [16, "corona_capelli", "S", 4], [16, "corona_capelli", "S", 9],
	# corridoi, torri e scale
	[17, "campanelli_servitu", "C", Vector2(7, 0), "N"], [17, "attaccapanni_lutto", "S", 1], [17, "servo_muto", "S", 3], [17, "carbone", "S", 7], [17, "gabbia_canarino", "N", 9], [17, "sangue_malora", "C", Vector2(4.4, 1.6), "N", 1],
	[18, "pendola_gotica", "N", 1], [18, "busto_bendato", "N", 3], [18, "busto_bendato", "N", 8], [18, "specchio_lutto", "N", 12], [18, "busto_bendato", "N", 15], [18, "manichino_lutto", "N", 19], [18, "divano_velluto", "S", 9], [18, "corona_capelli", "S", 3], [18, "corona_capelli", "S", 13],
	[18, "manichino_lutto", "S", 16], [18, "busto_bendato", "S", 20], [18, "fiori_secchi", "C", Vector2(12.4, 1.3), "N"], [18, "sangue_malora", "C", Vector2(17, 1.8), "N", 1],
	[19, "scala_chiocciola", "C", Vector2(2, 1), "N"], [19, "attaccapanni_lutto", "W", 4], [19, "baule_viaggio", "S", 2],
	[20, "scala_chiocciola", "C", Vector2(3, 1), "N"], [20, "poltrona_orecchie", "C", Vector2(5, 4), "W"], [20, "bacheca_farfalle", "S", 2],
	[21, "pesi_catene", "C", Vector2(2, 3), "N"], [21, "pesi_catene", "C", Vector2(7, 3), "N"], [21, "pesi_catene", "C", Vector2(2, 6), "N"], [21, "pesi_catene", "C", Vector2(7, 6), "N"], [21, "ingranaggi_torre", "N", 4], [21, "ingranaggi_torre", "W", 4], [21, "ingranaggi_torre", "E", 4],
	[21, "sangue_malora", "C", Vector2(4.4, 5), "N", 0],
	[22, "busto_bendato", "N", 1], [22, "busto_bendato", "N", 8], [22, "pendola_gotica", "N", 3], [22, "divano_velluto", "S", 8], [22, "specchio_lutto", "E", 1], [22, "lampadario_gotico", "C", Vector2(6.5, 3), "N"], [22, "tappeto_malora", "C", Vector2(7.6, 3.4), "N", 0], [22, "manichino_lutto", "S", 11],
	[23, "specchio_lutto", "N", 1], [23, "busto_bendato", "N", 9], [23, "corona_capelli", "N", 13], [23, "pendola_gotica", "N", 15], [23, "busto_bendato", "N", 23], [23, "manichino_lutto", "N", 25], [23, "divano_velluto", "S", 9], [23, "candeliere_alto", "S", 2], [23, "candeliere_alto", "S", 13], [23, "carrozzina", "S", 16],
	[23, "attaccapanni_lutto", "S", 24], [23, "scritta_dorme", "C", Vector2(12, 1.6), "N"], [24, "manichino_lutto", "W", 1], [24, "manichino_lutto", "E", 3], [24, "sangue_malora", "C", Vector2(2, 2.4), "N", 2],
	[25, "scala_chiocciola", "C", Vector2(2, 1), "N"], [25, "gabbia_canarino", "W", 4], [25, "baule_viaggio", "S", 2],
	[26, "scala_chiocciola", "C", Vector2(3, 1), "N"], [26, "carrozzina", "E", 4], [26, "giocattoli", "C", Vector2(3, 4.6), "N"], [26, "madonna_velata", "S", 4],
	[27, "bare_impilate", "N", 9], [27, "angelo_piangente", "N", 1], [27, "angelo_piangente", "N", 15], [27, "bare_impilate", "N", 21], [27, "angelo_piangente", "N", 29], [27, "candeliere_alto", "N", 12], [27, "candeliere_alto", "N", 32], [27, "carbone", "N", 17], [27, "sangue_malora", "C", Vector2(12, 1.4), "N", 1], [27, "sangue_malora", "C", Vector2(23.5, 1.6), "N", 2],
	# sangue (0 pozza e impronte, 1 trascinamento, 2 mani) e scritte
	[2, "sangue_malora", "C", Vector2(5.2, 5.8), "N", 0], [2, "sangue_malora", "C", Vector2(2.6, 7), "N", 1], [0, "sangue_malora", "C", Vector2(10.4, 5.4), "S", 1], [4, "sangue_malora", "C", Vector2(6.4, 2.6), "N", 2], [5, "scritta_dorme", "C", Vector2(7.6, 5), "N"],
	[6, "sangue_malora", "C", Vector2(3.4, 7.5), "N", 2], [8, "sangue_malora", "C", Vector2(12, 3.6), "N", 1], [8, "sangue_malora", "C", Vector2(22, 1.4), "N", 0], [9, "scritta_dorme", "C", Vector2(8.4, 8.2), "N"], [11, "sangue_malora", "C", Vector2(2.6, 2.7), "N", 0],
	[12, "scritta_dorme", "C", Vector2(9.2, 6.8), "N"], [14, "sangue_malora", "C", Vector2(7, 7), "N", 1], [14, "sangue_malora", "C", Vector2(12.4, 7), "N", 2], [15, "sangue_malora", "C", Vector2(5.6, 2), "N", 2], [16, "sangue_malora", "C", Vector2(4.6, 5), "N", 1], [13, "sangue_malora", "C", Vector2(4, 9), "N", 1],
]
## nemici: tipo, stanza, posto, forza
const NEMICI := [
	["zombie", 0, Vector2(4, 6), 1.5], ["ghoul", 2, Vector2(6.5, 6.5), 1.5], ["zombie", 2, Vector2(2, 3), 1.5], ["zombie", 5, Vector2(4, 4), 1.4],
	["wraith", 3, Vector2(8.5, 8.3), 1.5], ["ghoul", 3, Vector2(1.5, 2.5), 1.5], ["cultist", 4, Vector2(10.5, 7.5), 1.5], ["zombie", 4, Vector2(3, 8.4), 1.5],
	["skeleton", 6, Vector2(5.5, 4), 1.6], ["skel_archer", 6, Vector2(2, 2), 1.6],
	["ghoul_pale", 9, Vector2(3, 7), 1.6], ["zombie", 11, Vector2(9.5, 6), 1.6], ["zombie", 11, Vector2(4, 4.5), 1.6], ["ghoul", 8, Vector2(22, 3), 1.5],
	["rat", 14, Vector2(2.6, 4), 1.5], ["rat", 14, Vector2(4, 7), 1.5], ["rat", 14, Vector2(12, 4), 1.5], ["ghoul", 14, Vector2(10, 8), 1.7], ["zombie_bloated", 14, Vector2(12, 7.4), 1.6],
	["ghoul", 15, Vector2(6, 5), 1.8], ["ghoul_pale", 15, Vector2(10, 7), 1.8], ["spider", 15, Vector2(2, 7), 1.7],
	["skeleton", 16, Vector2(3, 9), 1.8], ["skel_brute", 16, Vector2(11, 9), 1.7], ["wraith", 16, Vector2(7, 6), 1.7],
	["zombie", 17, Vector2(8, 2), 1.5], ["ghoul", 18, Vector2(12, 2), 1.5], ["cultist", 21, Vector2(5, 7), 1.6], ["zombie", 23, Vector2(20, 2), 1.6], ["skeleton", 27, Vector2(14, 1.6), 1.7], ["ghoul", 27, Vector2(24, 1.6), 1.7],
]
## corsie: stanza, riquadro dentro la stanza
const GUIDE := [[5, Rect2i(1, 3, 13, 2)], [8, Rect2i(1, 2, 26, 2)], [6, Rect2i(5, 3, 1, 6)], [18, Rect2i(1, 1, 22, 2)], [23, Rect2i(1, 1, 25, 2)]]
const TORCE := [[0, 12], [1, 3], [1, 11], [2, 3], [2, 9], [3, 7], [3, 12], [4, 7], [5, 1], [5, 9], [6, 4], [6, 6], [7, 3], [7, 6], [8, 7], [8, 16], [8, 22], [9, 4], [9, 11], [10, 6], [11, 0], [11, 8], [12, 3], [12, 7],
	[13, 4], [13, 11], [14, 2], [14, 7], [14, 13], [15, 3], [15, 10], [16, 4], [16, 9],
	[17, 2], [17, 8], [18, 2], [18, 10], [18, 18], [19, 3], [20, 2], [21, 3], [21, 6], [22, 2], [22, 10], [23, 3], [23, 11], [23, 17], [23, 24], [25, 3], [26, 2], [27, 3], [27, 13], [27, 20], [27, 31]]
## i punti della storia (castello.gd): k, nome, stanza, posto, altro
const PUNTI := [
	["uscita", "Portone", 0, Vector2(6.5, 14.3), {}],
	["scala", "Scalone", 0, Vector2(6.5, 3.7), {"a": "Pianerottolo", "chiave": "ch_piano", "testo": "SALI LO SCALONE"}], ["scala", "Pianerottolo", 22, Vector2(2.6, 3.5), {"a": "Scalone", "testo": "SCENDI NELL'ATRIO"}],
	["scala", "Botola", 2, Vector2(1.5, 1.5), {"a": "FondoBotola", "chiave": "ch_cantina", "testo": "SCENDI IN CANTINA"}], ["scala", "FondoBotola", 14, Vector2(1.6, 1.8), {"a": "Botola", "testo": "RISALI IN CUCINA"}],
	# scorciatoie: si aprono solo dal capo da cui si passa la prima volta ("sblocca" toglie la sbarra a chi ha "sbarrata" uguale)
	["scala", "ServituBassa", 19, Vector2(3.5, 3.6), {"a": "ServituAlta", "sbarrata": "scala_servitu", "testo": "SALI LA SCALA A CHIOCCIOLA"}], ["scala", "ServituAlta", 25, Vector2(3.5, 3.6), {"a": "ServituBassa", "sblocca": "scala_servitu", "testo": "SCENDI LA SCALA A CHIOCCIOLA"}],
	["scala", "TorrettaBassa", 20, Vector2(3.6, 3.6), {"a": "TorrettaAlta", "sbarrata": "scala_torretta", "testo": "SALI LA SCALA A CHIOCCIOLA"}], ["scala", "TorrettaAlta", 26, Vector2(3.6, 3.6), {"a": "TorrettaBassa", "sblocca": "scala_torretta", "testo": "SCENDI LA SCALA A CHIOCCIOLA"}],
	["scala", "CappellaCripta", 6, Vector2(9.5, 3.4), {"a": "CriptaCappella", "sbarrata": "scala_cripta", "testo": "SCENDI NELLA CRIPTA"}], ["scala", "CriptaCappella", 16, Vector2(1.4, 4.6), {"a": "CappellaCripta", "sblocca": "scala_cripta", "testo": "SALI IN CAPPELLA"}],
	# documenti
	["doc", "governante", 7, Vector2(6, 2.2), {}], ["doc", "cuoco", 2, Vector2(3.4, 5.5), {}], ["doc", "invito", 0, Vector2(9.5, 11), {}], ["doc", "orologiaio", 3, Vector2(6, 9), {}],
	["doc", "medico", 11, Vector2(9.2, 3.2), {}], ["doc", "baronessa", 9, Vector2(2, 2.2), {}], ["doc", "ottavia", 10, Vector2(8.6, 2.2), {}], ["doc", "cappellano", 6, Vector2(5.5, 3), {}],
	["doc", "fedele", 16, Vector2(8.6, 3), {}], ["doc", "visitatore", 12, Vector2(8.6, 3.4), {}], ["doc", "becchino", 14, Vector2(9, 2.4), {}],
	# oggetti
	["oggetto", "ch_piano", 3, Vector2(6, 6.2), {}], ["oggetto", "spartito", 11, Vector2(6.8, 3.2), {}], ["oggetto", "ch_cantina", 9, Vector2(10.2, 4), {}], ["oggetto", "ore", 10, Vector2(7.5, 4.8), {}],
	["oggetto", "minuti", 1, Vector2(6, 5.6), {}], ["oggetto", "ch_cripta", 6, Vector2(8.7, 2.3), {}], ["oggetto", "carica", 16, Vector2(7, 2.2), {}],
	["premio", "Cisterna", 15, Vector2(11, 1.6), {}], ["premio", "Studio", 12, Vector2(11.4, 7), {}], ["premio", "Fossa", 21, Vector2(5, 3.4), {}],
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
	# cose che si muovono (tipo = arredo; moto: guarda = si gira verso Kilgore quando le da' le spalle, dondola, vaga = cambia posto quando non la si vede)
	["vivo", "Bambola1", 4, Vector2(3.5, 5.5), {"tipo": "bambola", "moto": "guarda", "alto": 0.54}], ["vivo", "Bambola2", 4, Vector2(5.5, 5.5), {"tipo": "bambola", "moto": "guarda", "alto": 0.54}], ["vivo", "Bambola3", 4, Vector2(7.5, 5.5), {"tipo": "bambola", "moto": "guarda", "alto": 0.54}],
	["vivo", "Bambola4", 4, Vector2(9.5, 5.5), {"tipo": "bambola", "moto": "guarda", "alto": 0.54}], ["vivo", "Bambola5", 4, Vector2(4.5, 7.5), {"tipo": "bambola", "moto": "guarda", "alto": 0.54}], ["vivo", "Bambola6", 10, Vector2(2.4, 7.6), {"tipo": "bambola", "moto": "guarda", "alto": 0.05}],
	["vivo", "Bambola7", 10, Vector2(4.6, 7.4), {"tipo": "bambola", "moto": "guarda", "alto": 0.05}], ["vivo", "Bambola8", 10, Vector2(3.5, 8.6), {"tipo": "bambola", "moto": "guarda", "alto": 0.05}], ["vivo", "Bambola9", 1, Vector2(9.5, 3.5), {"tipo": "bambola", "moto": "guarda", "alto": 0.54}],
	["vivo", "Cavallo", 10, Vector2(7.5, 3.2), {"tipo": "cavallo_dondolo", "moto": "dondola"}],
	["vivo", "Rotelle0", 8, Vector2(3.6, 1.0), {"tipo": "sedia_rotelle", "moto": "vaga"}], ["posto", "Rotelle1", 8, Vector2(11, 1.2), {"di": "Rotelle0"}], ["posto", "Rotelle2", 8, Vector2(18.4, 1.0), {"di": "Rotelle0"}], ["posto", "Rotelle3", 8, Vector2(26, 1.2), {"di": "Rotelle0"}],
	["rosone", "Rosone", 6, Vector2(5.5, 5.4), {}],
	# il giro del maggiordomo
	["ronda", "R0", 0, Vector2(6.5, 8), {}], ["ronda", "R1", 1, Vector2(10.5, 6.5), {}], ["ronda", "R2", 2, Vector2(4.5, 7), {}], ["ronda", "R3", 5, Vector2(7.5, 3.5), {}], ["ronda", "R4", 3, Vector2(6.5, 8.4), {}], ["ronda", "R5", 4, Vector2(6.5, 7), {}],
	["ronda", "R6", 8, Vector2(8, 2.5), {}], ["ronda", "R7", 9, Vector2(6, 7.5), {}], ["ronda", "R8", 12, Vector2(3.5, 6), {}], ["ronda", "R9", 8, Vector2(22, 2.5), {}], ["ronda", "R10", 11, Vector2(8, 6.3), {}], ["ronda", "R11", 17, Vector2(5.5, 1.8), {}], ["ronda", "R12", 18, Vector2(12, 1.9), {}], ["ronda", "R13", 22, Vector2(7, 4), {}], ["ronda", "R14", 23, Vector2(4, 1.8), {}], ["ronda", "R15", 23, Vector2(22, 1.8), {}],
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
		"mw": 154, "mh": 84, "rooms": stanze, "themes": temi, "exit_cell": (STANZE[0][1] as Rect2i).position + Vector2i(6, 14), "passaggi": PASSAGGI, "boss_kind": "", "boss_pos": Vector2.ZERO, "boss_tint": Color.WHITE, "temi": temi.duplicate(),
		"stanze_nomi": col.call(0), "look_malora": true, "look_pavimento": "malora", "look_pavimenti": col.call(2), "look_tinte_pavimenti": col.call(3), "look_muri": col.call(4), "look_tinte_muri": col.call(5),
		"look_smussi": SMUSSI, "look_vetrate": VETRATE, "look_luci_stanze": LUCI, "look_guide": GUIDE.map(func(g): return Rect2i((STANZE[g[0]][1] as Rect2i).position + (g[1] as Rect2i).position, (g[1] as Rect2i).size)),
		"look_manto": "polvere", "look_manto_quanto": -0.1, "look_torcia": "gas_malora",
		"look_luce_ambiente": 0.6, "look_luce_eroe": 1.35, "look_colore_eroe": Color(1.0, 0.92, 0.82), "look_energia_stanze": 2.0, "look_colore_ambiente": Color(0.36, 0.41, 0.6), "look_colore_torce": Color(1.0, 0.66, 0.34),
		"look_colore_torce_2d": Color(1.0, 0.7, 0.36), "look_energia_torce": 2.4, "look_luce_stanze": Color(0.5, 0.56, 0.85), "look_fog_colore": Color(0.025, 0.022, 0.04), "look_fog_densita": 0.012, "look_sostituti": {"bonfire": "stufa_malora"}}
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
	var tagliate := CastelloStile.smussate({"smussi": SMUSSI}, stanze)
	for q: Rect2i in stanze + (PASSAGGI as Array):
		for y in range(q.position.y, q.end.y):
			for x in range(q.position.x, q.end.x):
				if not tagliate.has(Vector2i(x, y)):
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
		_arredo(arr, stanze[a[0]], a, _seme(i % int(InterniPezzi.TIPI[a[1]][2]), InterniPezzi.TIPI[a[1]][2]) if a.size() < 6 else _seme(a[5], InterniPezzi.TIPI[a[1]][2]))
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
			var st := _seme(d["v"], 5)
			var q := _punto(arr, "ritratto", Vector2(stanze[p[2]].position) + (p[3] as Vector2) + Vector2(0, 0.02), {"k": "dec:ritratto", "st": str(st), "os": "777"})
			q.rotation.y = 0.0
	_controlla(gm, stanze)
	var ps := PackedScene.new()
	ps.pack(radice)
	print("CASTELLO scritto ", error_string(ResourceSaver.save(ps, FILE)), " arredi=", ARREDI.size(), " punti=", PUNTI.size())
	radice.free()
	quit()


## il numero che sceglie proprio quella variante
func _seme(v: int, quante: int) -> int:
	var r := RandomNumberGenerator.new()
	r.seed = hash("malora")
	for giro in 400:      # si segue la stessa sequenza: gli stati vicini fra loro danno tutti lo stesso numero
		var st := r.state
		if r.randi() % quante == v:
			return st
	push_error("variante %d di %d non trovata" % [v, quante])
	return 0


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


## punti e nemici devono stare sul pavimento e fuori dai mobili
func _controlla(gm: GridMap, stanze: Array[Rect2i]) -> void:
	var pieni := {}
	for n: Node3D in radice.get_node("Arredi3D").get_children():
		var tipo := str(n.get_meta("k")).substr(4)
		var f: Vector2i = InterniPezzi.TIPI[tipo][1]
		if absf(sin(n.rotation.y)) > 0.7:
			f = Vector2i(f.y, f.x)
		for y in f.y:
			for x in f.x:
				var c := Vector2i(roundi(n.position.x - f.x * 0.5) + x, roundi(n.position.z - f.y * 0.5) + y)
				if gm.get_cell_item(Vector3i(c.x, 0, c.y)) < 0:
					print("FUORI DAL PAVIMENTO ", tipo, " ", c)
				if pieni.has(c):
					print("SOVRAPPOSTI ", tipo, " e ", pieni[c], " ", c)
				pieni[c] = tipo
				for q: Rect2i in PASSAGGI:
					if q.grow(1).has_point(c) and not (q.grow_individual(1, 0, 1, 0).has_point(c) and q.grow_individual(0, 1, 0, 1).has_point(c)) and (absi(c.x - clampi(c.x, q.position.x, q.end.x - 1)) + absi(c.y - clampi(c.y, q.position.y, q.end.y - 1)) == 1):
						print("DAVANTI A UNA PORTA ", tipo, " ", c, " ", q)
	for g in ["Nemici", "Oggetti", "Malora"]:
		for n: Node3D in radice.get_node(g).get_children():
			var c := Vector2i(floori(n.position.x), floori(n.position.z))
			var k := str(n.get_meta("k", ""))
			if k in ["vivo", "posto", "ritratto", "nascondi", "porta", "rosone"]:
				continue
			if gm.get_cell_item(Vector3i(c.x, 0, c.y)) < 0 or pieni.has(c):
				print("PUNTO IN UN OSTACOLO ", n.name, " ", c, " ", pieni.get(c, "muro"))
