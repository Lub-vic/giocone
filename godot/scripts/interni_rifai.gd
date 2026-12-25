extends SceneTree
## Scrive gli interni caratterizzati (25 dic): prima le scene dei pezzi che mancano (scenes/oggetti/, dal kit InterniPezzi), poi
## l'aspetto (metadati look_*) e gli arredi (nodo Arredi3D) di ogni area. Pianta, nemici, forzieri, torce e uscite non si toccano.
## ATTENZIONE: riscrive Arredi3D delle aree indicate: gli arredi spostati a mano in Godot si perdono. I pezzi gia' scritti restano,
## salvo `pezzi=<tipo,tipo>` o `pezzi=tutti`, che li rifa'.
##   Godot --headless --path godot --script res://scripts/interni_rifai.gd -- [pezzi=...] [area ...]
## Senza aree: tutte tranne d0 (le Celle) e forge (le Forge del colpo), che hanno gia' il loro disegno.

const REGIONI := ["villaggio", "cimitero", "foresta", "palude", "cattedrale", "vetta", "fonderie"]
const COMUNI := {"hearth_top": "camino", "bed_top": "letto_casa", "shelf_top": "credenza", "table_top": "tavolo_casa", "chair_top": "sedia_casa", "lamp_top": "lume_casa",
	"cauldron_top": "paiolo", "rug_top_0": "tappeto_casa", "rug_top_1": "tappeto_casa", "rug_top_2": "tappeto_casa"}

## aspetto di ogni luogo: i metadati look_* della radice
const ASPETTI := {
	"cripta": {"pavimento": "tombali", "muro": "loculi", "manto": "polvere", "torcia": "cera", "colore_pavimento": Color(0.23, 0.23, 0.213), "colore_muri": Color(0.287, 0.287, 0.259), "colore_accento": Color(0.5, 0.42, 0.25),
		"luce_ambiente": 0.42, "luce_eroe": 1.15, "colore_eroe": Color(0.96, 0.96, 1.0), "energia_stanze": 1.0, "colore_ambiente": Color(0.4, 0.45, 0.44), "colore_torce": Color(1.0, 0.68, 0.36), "colore_torce_2d": Color(1.0, 0.68, 0.36), "energia_torce": 1.6, "luce_stanze": Color(0.5, 0.62, 0.55), "fog_colore": Color(0.05, 0.06, 0.055), "fog_densita": 0.014,
		"sostituti": {"skullpile": "teschi", "lamp_top": "ceri", "brazier": "ceri", "candelabra": "ceri", "column_top": "statua_velata", "statue_top": "statua_velata"}},
	"mausoleo": {"pavimento": "marmo", "muro": "loculi", "manto": "polvere", "torcia": "cera", "colore_pavimento": Color(0.297, 0.286, 0.275), "colore_muri": Color(0.363, 0.352, 0.33), "colore_accento": Color(0.2, 0.09, 0.08),
		"luce_ambiente": 0.4, "luce_eroe": 1.15, "colore_eroe": Color(0.96, 0.96, 1.0), "energia_stanze": 1.0, "colore_ambiente": Color(0.42, 0.44, 0.5), "colore_torce": Color(1.0, 0.7, 0.42), "colore_torce_2d": Color(1.0, 0.7, 0.42), "energia_torce": 1.6, "luce_stanze": Color(0.55, 0.6, 0.75), "fog_colore": Color(0.05, 0.055, 0.07), "fog_densita": 0.012,
		"sostituti": {"coffin": "arca_ossa", "tomb": "cippo", "skullpile": "teschi", "lamp_top": "ceri", "brazier": "ceri", "candelabra": "ceri", "column_top": "statua_velata"}},
	"cattedrale": {"pavimento": "marmo", "muro": "navata", "manto": "acqua", "torcia": "cera", "colore_pavimento": Color(0.25, 0.27, 0.25), "colore_muri": Color(0.29, 0.31, 0.3), "colore_accento": Color(0.09, 0.16, 0.16),
		"luce_ambiente": 0.33, "luce_eroe": 1.15, "colore_eroe": Color(0.96, 0.96, 1.0), "energia_stanze": 0.7, "colore_ambiente": Color(0.32, 0.5, 0.52), "colore_torce": Color(1.0, 0.7, 0.4), "colore_torce_2d": Color(1.0, 0.72, 0.42), "energia_torce": 1.5, "luce_stanze": Color(0.3, 0.75, 0.75), "fog_colore": Color(0.03, 0.075, 0.08), "fog_densita": 0.016,
		"sostituti": {"skullpile": "teschi", "lamp_top": "acquasantiera", "brazier": "ceri", "candelabra": "ceri", "column_top": "colonna_navata", "statue_top": "angelo_sommerso", "pew_top": "banco_marcio"}},
	"forge": {"pavimento": "basalto", "muro": "basalto", "manto": "cenere", "torcia": "gas", "colore_pavimento": Color(0.27, 0.255, 0.25), "colore_muri": Color(0.19, 0.165, 0.16), "colore_accento": Color(1.0, 0.32, 0.05),
		"luce_ambiente": 0.36, "luce_eroe": 1.15, "colore_eroe": Color(0.96, 0.96, 1.0), "energia_stanze": 0.9, "colore_ambiente": Color(0.5, 0.45, 0.45), "colore_torce": Color(1.0, 0.58, 0.32), "colore_torce_2d": Color(1.0, 0.58, 0.32), "energia_torce": 1.7, "luce_stanze": Color(1.0, 0.74, 0.56), "fog_colore": Color(0.06, 0.04, 0.035), "fog_densita": 0.01,
		"sostituti": {"lamp_top": "scoria", "brazier": "scoria", "candelabra": "scoria", "column_top": "scoria", "statue_top": "scoria"}},
	"impiccato": {"pavimento": "terra", "muro": "radici", "manto": "foglie", "torcia": "lanterna", "colore_pavimento": Color(0.298, 0.219, 0.149), "colore_muri": Color(0.263, 0.201, 0.14), "colore_accento": Color(0.42, 0.34, 0.21),
		"luce_ambiente": 0.5, "luce_eroe": 1.15, "colore_eroe": Color(0.96, 0.96, 1.0), "energia_stanze": 1.3, "colore_ambiente": Color(0.38, 0.46, 0.36), "colore_torce": Color(1.0, 0.66, 0.3), "colore_torce_2d": Color(1.0, 0.66, 0.3), "energia_torce": 1.7, "luce_stanze": Color(0.55, 0.7, 0.4), "fog_colore": Color(0.045, 0.06, 0.035), "fog_densita": 0.016,
		"sostituti": {"skullpile": "teschi", "lamp_top": "ceri", "brazier": "ceri", "candelabra": "ceri", "column_top": "ceppaia", "statue_top": "impiccato_sacco"}},
	"melma": {"pavimento": "roccia", "muro": "roccia", "manto": "melma", "torcia": "fungo", "colore_pavimento": Color(0.18, 0.198, 0.162), "colore_muri": Color(0.228, 0.246, 0.198), "colore_accento": Color(0.35, 0.8, 0.2),
		"luce_ambiente": 0.42, "luce_eroe": 1.15, "colore_eroe": Color(0.96, 0.96, 1.0), "energia_stanze": 0.9, "colore_ambiente": Color(0.36, 0.5, 0.42), "colore_torce": Color(0.45, 1.0, 0.5), "colore_torce_2d": Color(0.45, 0.95, 0.5), "energia_torce": 1.5, "luce_stanze": Color(0.4, 0.8, 0.5), "fog_colore": Color(0.03, 0.075, 0.035), "fog_densita": 0.018,
		"sostituti": {"skullpile": "teschi", "lamp_top": "funghi_luce", "brazier": "funghi_luce", "candelabra": "funghi_luce", "column_top": "colonna_melma", "statue_top": "stalagmiti", "barrel_top": "uova_melma", "crate_top": "uova_melma"}},
	"ghiaccio": {"pavimento": "ghiaccio", "muro": "ghiaccio", "manto": "neve", "torcia": "cristallo", "colore_pavimento": Color(0.2, 0.31, 0.41), "colore_muri": Color(0.27, 0.4, 0.52), "colore_accento": Color(0.35, 0.65, 0.95),
		"luce_ambiente": 0.34, "luce_eroe": 1.15, "colore_eroe": Color(0.96, 0.96, 1.0), "energia_stanze": 0.8, "colore_ambiente": Color(0.4, 0.52, 0.7), "colore_torce": Color(0.45, 0.72, 1.0), "colore_torce_2d": Color(0.45, 0.72, 1.0), "energia_torce": 1.5, "luce_stanze": Color(0.5, 0.72, 1.0), "fog_colore": Color(0.07, 0.11, 0.17), "fog_densita": 0.016,
		"sostituti": {"skullpile": "teschi", "lamp_top": "cristalli_ghiaccio", "brazier": "cristalli_ghiaccio", "candelabra": "cristalli_ghiaccio", "column_top": "colonna_ghiaccio", "statue_top": "congelato"}},
	"campanile": {"pavimento": "conci", "muro": "crollo", "manto": "polvere", "manto_quanto": 0.06, "torcia": "lanterna", "colore_pavimento": Color(0.311, 0.27, 0.243), "colore_muri": Color(0.392, 0.338, 0.297), "colore_accento": Color(0.45, 0.35, 0.16),
		"luce_ambiente": 0.5, "luce_eroe": 1.15, "colore_eroe": Color(0.96, 0.96, 1.0), "energia_stanze": 1.3, "colore_ambiente": Color(0.42, 0.43, 0.54), "colore_torce": Color(1.0, 0.68, 0.36), "colore_torce_2d": Color(1.0, 0.68, 0.36), "energia_torce": 1.8, "luce_stanze": Color(0.62, 0.68, 0.9), "fog_colore": Color(0.075, 0.07, 0.075), "fog_densita": 0.014,
		"sostituti": {"skullpile": "teschi", "lamp_top": "ceri", "brazier": "ceri", "candelabra": "ceri", "column_top": "colonna_rotta", "statue_top": "angelo_sommerso"}},
	"signore": {"pavimento": "nero", "muro": "nero", "manto": "", "torcia": "candelabro", "tappeto": true, "colore_pavimento": Color(0.145, 0.133, 0.162), "colore_muri": Color(0.196, 0.17, 0.204), "colore_accento": Color(0.5, 0.35, 0.11),
		"luce_ambiente": 0.5, "luce_eroe": 1.15, "colore_eroe": Color(0.96, 0.96, 1.0), "energia_stanze": 1.2, "colore_ambiente": Color(0.5, 0.42, 0.5), "colore_torce": Color(1.0, 0.42, 0.22), "colore_torce_2d": Color(1.0, 0.5, 0.28), "energia_torce": 2.0, "luce_stanze": Color(0.85, 0.32, 0.36), "fog_colore": Color(0.06, 0.02, 0.03), "fog_densita": 0.012,
		"sostituti": {"skullpile": "teschi", "lamp_top": "ceri", "brazier": "ceri", "candelabra": "ceri", "column_top": "orologio_fermo", "statue_top": "statua_velata", "coffin": "bara_signore"}},
	"sanatorio": {"pavimento": "piastrelle", "muro": "vetro", "manto": "polvere", "torcia": "globo", "colore_pavimento": Color(0.36, 0.4, 0.38), "colore_muri": Color(0.36, 0.41, 0.39), "colore_accento": Color(0.12, 0.23, 0.2),
		"luce_ambiente": 0.26, "luce_eroe": 1.15, "colore_eroe": Color(0.96, 0.96, 1.0), "energia_stanze": 0.6, "colore_ambiente": Color(0.42, 0.54, 0.54), "colore_torce": Color(0.72, 1.0, 0.94), "colore_torce_2d": Color(0.75, 1.0, 0.94), "energia_torce": 1.5, "luce_stanze": Color(0.65, 0.95, 0.92), "fog_colore": Color(0.055, 0.08, 0.08), "fog_densita": 0.013,
		"sostituti": {"bed_top": "letto_ferro", "shelf_top": "armadio_vetri", "wardrobe_top": "paravento", "table_top": "tavolo_operatorio", "cauldron_top": "poltrona_cinghie", "chair_top": "sedia_casa", "lamp_top": "lume_casa"}},
	"cappella": {"pavimento": "pietra", "muro": "secco", "manto": "foglie", "torcia": "cera", "colore_pavimento": Color(0.24, 0.215, 0.185), "colore_muri": Color(0.29, 0.265, 0.23), "colore_accento": Color(0.45, 0.32, 0.12),
		"luce_ambiente": 0.36, "luce_eroe": 1.15, "colore_eroe": Color(0.96, 0.96, 1.0), "energia_stanze": 0.9, "colore_ambiente": Color(0.44, 0.42, 0.5), "colore_torce": Color(1.0, 0.7, 0.4), "colore_torce_2d": Color(1.0, 0.7, 0.4), "energia_torce": 1.8, "luce_stanze": Color(0.8, 0.6, 0.45), "fog_colore": Color(0.06, 0.05, 0.05), "fog_densita": 0.012,
		"sostituti": {"pew_top": "banco_marcio", "lamp_top": "ceri", "statue_top": "statua_velata", "shelf_top": "credenza", "table_top": "tavolo_casa", "chair_top": "sedia_casa"}},
	"torre": {"pavimento": "assi", "muro": "secco", "manto": "polvere", "torcia": "fiaccola", "colore_pavimento": Color(0.22, 0.155, 0.1), "colore_muri": Color(0.24, 0.24, 0.26), "colore_accento": Color(0.3, 0.2, 0.12),
		"luce_ambiente": 0.36, "luce_eroe": 1.15, "colore_eroe": Color(0.96, 0.96, 1.0), "energia_stanze": 0.9, "colore_ambiente": Color(0.42, 0.46, 0.58), "colore_torce": Color(1.0, 0.62, 0.32), "colore_torce_2d": Color(1.0, 0.62, 0.32), "energia_torce": 1.8, "luce_stanze": Color(0.6, 0.68, 0.9), "fog_colore": Color(0.05, 0.055, 0.075), "fog_densita": 0.012,
		"sostituti": {"rack_top": "rastrelliera_frecce", "column_top": "scala_legno"}},
	"fucina": {"pavimento": "cotto", "muro": "mattoni", "manto": "cenere", "torcia": "fiaccola", "colore_pavimento": Color(0.2, 0.125, 0.1), "colore_muri": Color(0.29, 0.155, 0.11), "colore_accento": Color(0.14, 0.13, 0.13),
		"luce_ambiente": 0.46, "luce_eroe": 1.4, "colore_eroe": Color(0.96, 0.96, 1.0), "energia_stanze": 0.9, "colore_ambiente": Color(0.52, 0.42, 0.38), "colore_torce": Color(1.0, 0.5, 0.2), "colore_torce_2d": Color(1.0, 0.55, 0.25), "energia_torce": 2.0, "luce_stanze": Color(1.0, 0.5, 0.25), "fog_colore": Color(0.08, 0.04, 0.03), "fog_densita": 0.012,
		"sostituti": {"hearth_top": "fornace_muro"}},
	"casa": {"pavimento": "assi", "manto": "", "torcia": "lanterna", "colore_pavimento": Color(0.27, 0.18, 0.11),
		"luce_ambiente": 0.34, "luce_eroe": 1.15, "colore_eroe": Color(0.96, 0.96, 1.0), "energia_stanze": 0.8, "colore_ambiente": Color(0.5, 0.44, 0.42), "colore_torce": Color(1.0, 0.68, 0.38), "colore_torce_2d": Color(1.0, 0.68, 0.38), "energia_torce": 1.8, "luce_stanze": Color(1.0, 0.68, 0.42), "fog_colore": Color(0.05, 0.04, 0.035), "fog_densita": 0.01, "sostituti": {}},
}

## le case: come si costruisce in ogni regione, e chi puo' abitarci (primo arredo = il mestiere)
const CASE := {
	"villaggio": {"muro": "intonaco", "tinte": [Color(0.42, 0.37, 0.29), Color(0.4, 0.29, 0.18), Color(0.33, 0.35, 0.29), Color(0.4, 0.27, 0.22)], "accento": Color(0.17, 0.11, 0.07), "cucina": "cotto",
		"chi": [["fornaio", "madia_pane"], ["tessitrice", "telaio"], ["falegname", "banco_falegname"], ["erborista", "banco_erbe"], ["famiglia", "culla"], ["scrivano", "scrittoio"], ["candelaio", "candele_appese"]]},
	"cimitero": {"muro": "secco", "tinte": [Color(0.25, 0.25, 0.25), Color(0.27, 0.25, 0.22)], "accento": Color(0.17, 0.11, 0.07), "cucina": "pietra", "chi": [["becchino", "bare_nuove"], ["candelaio", "candele_appese"]]},
	"foresta": {"muro": "tronchi", "tinte": [Color(0.24, 0.155, 0.09), Color(0.2, 0.145, 0.1)], "accento": Color(0.15, 0.1, 0.06), "cucina": "pietra", "chi": [["cacciatore", "pelle_tesa"], ["boscaiolo", "banco_falegname"], ["erborista", "banco_erbe"]]},
	"palude": {"muro": "tavole", "tinte": [Color(0.23, 0.2, 0.14), Color(0.2, 0.2, 0.16)], "accento": Color(0.14, 0.11, 0.07), "cucina": "assi", "manto": "muschio", "pavimento_tinta": Color(0.2, 0.165, 0.115), "chi": [["pescatore", "reti_pesca"], ["erborista", "banco_erbe"], ["famiglia di pescatori", "culla", "reti_pesca"]]},
	"cattedrale": {"muro": "secco", "tinte": [Color(0.32, 0.31, 0.29), Color(0.3, 0.28, 0.24)], "accento": Color(0.17, 0.12, 0.08), "cucina": "pietra", "chi": [["pellegrini", "leggio"], ["copista", "scrittoio"], ["candelaio", "candele_appese"]]},
	"vetta": {"muro": "tronchi", "tinte": [Color(0.27, 0.19, 0.13), Color(0.22, 0.17, 0.14)], "accento": Color(0.16, 0.11, 0.08), "cucina": "pietra", "chi": [["cacciatore", "pelle_tesa"], ["minatore", "attrezzi_miniera"], ["tessitrice", "telaio"]]},
	"fonderie": {"muro": "mattoni", "tinte": [Color(0.3, 0.16, 0.11), Color(0.26, 0.17, 0.14)], "accento": Color(0.15, 0.1, 0.07), "cucina": "cotto", "chi": [["minatore", "attrezzi_miniera"], ["orologiaio", "banco_orologiaio"], ["fonditore", "stampi"], ["famiglia", "culla", "attrezzi_miniera"]]},
}

## le stanze di ogni luogo: a rotazione dopo la prima; "arrivo" e "boss" sono fisse. Voce: [arredo, lati, quanti per lato]; C = in mezzo
const STANZE := {
	"cripta": {"arrivo": [["statua_velata", "WE", 1], ["ceri", "N", 2]], "boss": [["clessidra", "N", 3], ["statua_velata", "WE", 2], ["ossario", "N", 2]],
		"altre": [[["catafalco", "WE", 2], ["ceri", "N", 2]], [["ossario", "NWE", 2], ["ceri", "N", 1]], [["statua_velata", "WE", 2], ["catafalco", "N", 1]], [["clessidra", "N", 1], ["ossario", "WE", 1], ["ceri", "N", 2]]]},
	"mausoleo": {"arrivo": [["statua_velata", "N", 2], ["ceri", "WE", 1]], "altre": [[["catafalco", "N", 1], ["ceri", "WE", 1]], [["ossario", "N", 2]]]},
	"cattedrale": {"arrivo": [["acquasantiera", "WE", 1], ["colonna_navata", "N", 2]], "boss": [["organo", "N", 1], ["angelo_sommerso", "WE", 2], ["colonna_rotta", "N", 2]],
		"altre": [[["banco_marcio", "WE", 2], ["leggio", "N", 1]], [["angelo_sommerso", "N", 2], ["colonna_rotta", "WE", 2]], [["confessionale", "N", 2], ["acquasantiera", "WE", 1]], [["organo", "N", 1], ["banco_marcio", "WE", 1]]]},
	"forge": {"arrivo": [["carrello_miniera", "N", 1], ["scoria", "WE", 1]], "boss": [["fornace_muro", "N", 3], ["crogiolo", "WE", 1], ["stampi", "WE", 1]],
		"altre": [[["fornace_muro", "N", 2], ["mantice", "N", 1], ["stampi", "WE", 1]], [["crogiolo", "WE", 1], ["scoria", "N", 2]], [["carrello_miniera", "N", 2], ["scoria", "WE", 2]], [["stampi", "NWE", 1], ["vasca_tempra", "N", 1]]]},
	"impiccato": {"arrivo": [["cappio", "WE", 1], ["ceppaia", "N", 1]], "boss": [["banco_giudice", "N", 1], ["impiccato_sacco", "WE", 2], ["orologio_fermo", "N", 2]],
		"altre": [[["impiccato_sacco", "N", 3], ["ceppaia", "WE", 1]], [["orologio_fermo", "N", 2], ["cappio", "WE", 1]], [["ceppaia", "NWE", 1], ["cappio", "N", 1]], [["banco_giudice", "N", 1], ["cappio", "WE", 1]]]},
	"melma": {"arrivo": [["stalagmiti", "WE", 1], ["funghi_luce", "N", 2]], "boss": [["uova_melma", "NWE", 2], ["colonna_melma", "N", 2], ["carcassa_sciolta", "WE", 1]],
		"altre": [[["funghi_luce", "NWE", 1], ["stalagmiti", "N", 2]], [["uova_melma", "N", 3], ["carcassa_sciolta", "WE", 1]], [["colonna_melma", "WE", 1], ["stalagmiti", "NWE", 1]], [["carcassa_sciolta", "N", 2], ["funghi_luce", "WE", 1]]]},
	"ghiaccio": {"arrivo": [["lance_gelate", "WE", 1], ["cristalli_ghiaccio", "N", 2]], "boss": [["trono_ghiaccio", "N", 1], ["congelato", "WE", 2], ["cristalli_ghiaccio", "N", 2]],
		"altre": [[["congelato", "N", 3], ["cristalli_ghiaccio", "WE", 1]], [["colonna_ghiaccio", "WE", 2], ["lance_gelate", "N", 1]], [["cristalli_ghiaccio", "NWE", 1], ["congelato", "N", 1]], [["congelato", "WE", 2], ["colonna_ghiaccio", "N", 2]]]},
	"campanile": {"arrivo": [["travi_crollate", "WE", 1], ["corda_campana", "N", 1]], "boss": [["ingranaggio_rotto", "N", 3], ["travi_crollate", "WE", 3], ["corda_campana", "N", 2], ["campana_spezzata", "WE", 1]], "altre": []},
	"signore": {"arrivo": [["specchio_signore", "N", 2], ["orologio_fermo", "WE", 1]], "boss": [["trono_nero", "N", 1], ["specchio_signore", "WE", 2], ["orologio_fermo", "N", 2]],
		"altre": [[["bara_signore", "WE", 2], ["ceri", "N", 2]], [["orologi_debito", "NWE", 1], ["libro_debiti", "N", 1]], [["specchio_signore", "N", 3], ["orologio_fermo", "WE", 1]], [["libro_debiti", "N", 2], ["bara_signore", "WE", 1]]]},
	"sanatorio": {"arrivo": [["paravento", "N", 1], ["letto_ferro", "N", 1]], "altre": [[["poltrona_cinghie", "WE", 1], ["armadio_vetri", "N", 1]], [["letto_ferro", "N", 2], ["paravento", "WE", 1]]]},
	"cappella": {"arrivo": [["confessionale", "WE", 1], ["ceri", "N", 2]], "altre": [[["leggio", "N", 1], ["ceri", "WE", 1]]]},
	"torre": {"arrivo": [["rastrelliera_frecce", "N", 1]], "altre": [[["scala_legno", "N", 1]], [["corda_campana", "WE", 1], ["rastrelliera_frecce", "N", 1]]]},
	"fucina": {"arrivo": [["vasca_tempra", "W", 1], ["mantice", "N", 1]], "altre": [[["stampi", "N", 1], ["attrezzi_miniera", "WE", 1]]]},
}
const DUNGEON := {"d1": "cripta", "d2": "cattedrale", "d3": "forge", "d4": "impiccato", "d5": "melma", "d6": "ghiaccio", "dF": "signore"}
const INTERNI := {"house": "casa", "chapel": "cappella", "mausoleum": "mausoleo", "tower": "torre", "smithy": "fucina", "sanatorium": "sanatorio"}
const GROTTE := ["forge", "impiccato", "melma", "ghiaccio"]      # luoghi naturali: niente stanze squadrate (interni_grotta.gd)
const YAW := {"N": 0.0, "S": PI, "W": PI * 0.5, "E": -PI * 0.5}

var falliti := 0


func _init() -> void:
	var aree: Array = []
	var rifai: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("pezzi="):
			rifai = InterniPezzi.TIPI.keys() if a == "pezzi=tutti" else Array(a.substr(6).split(","))
		else:
			aree.append(a)
	_pezzi(rifai)
	if aree.is_empty():
		for f in DirAccess.get_files_at("res://scenes/aree"):
			if f.ends_with(".tscn") and not f in ["d0.tscn", "d7.tscn", "forge.tscn"]:
				aree.append(f.trim_suffix(".tscn"))
	for a: String in aree:
		if a != "niente":
			_area(a)
	print("INTERNI RIFATTI aree=", aree.size(), " arredi senza posto=", falliti)
	quit()


func _pezzi(rifai: Array) -> void:
	var n := 0
	for tipo: String in InterniPezzi.TIPI:
		var dir := OggettiScene.DIR + tipo
		if rifai.has(tipo) and DirAccess.dir_exists_absolute(dir):
			for f in DirAccess.get_files_at(dir):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(dir + "/" + f))
		for i in int(InterniPezzi.TIPI[tipo][2]):
			var path := "%s/%s_%d.tscn" % [dir, tipo, i + 1]
			if not FileAccess.file_exists(path):
				if OggettiScene.nuova_variante(tipo, hash(tipo) % 100000 + i * 101) == "":
					print("PEZZO NON RIUSCITO ", tipo)
				n += 1
	print("PEZZI scritti ", n)


func _tex_fp(kind: String) -> Vector2i:
	var p := "res://assets/sprites/%s.png" % kind
	if not ResourceLoader.exists(p):
		return Vector2i.ONE
	var t := load(p) as Texture2D
	return Vector2i(maxi(1, ceili((t.get_width() - 4) / 16.0)), maxi(1, ceili((t.get_height() - 4) / 16.0)))


func _regione(nome: String) -> String:
	var p := nome.split("_")
	var c := Vector2(float(p[2]), float(p[3]))
	var semi: Array = (load("res://scripts/main.gd") as GDScript).get_script_constant_map()["BASE_SEEDS"]
	var ws := float((load("res://scripts/main.gd") as GDScript).get_script_constant_map()["WS"])
	var best := 0
	for i in semi.size():
		if c.distance_to(Vector2(semi[i]) * ws) < c.distance_to(Vector2(semi[best]) * ws):
			best = i
	return REGIONI[best]


func _area(nome: String) -> void:
	var path := "res://scenes/aree/%s.tscn" % nome
	var root := (ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate()
	var stile := str(DUNGEON.get(nome, "")) if not nome.begins_with("int_") else str(INTERNI[nome.split("_")[1]])
	var asp: Dictionary = (ASPETTI[stile] as Dictionary).duplicate(true)
	var r := RandomNumberGenerator.new()
	r.seed = hash(nome)
	var piani: Array = []
	var rooms: Array = root.get_meta("rooms")
	var testo := stile
	if nome.begins_with("int_"):
		asp["sostituti"] = COMUNI.merged(asp["sostituti"], true)
	if stile == "casa":
		var reg := _regione(nome)
		var ca: Dictionary = CASE[reg]
		asp["muro"] = ca["muro"]
		asp["colore_muri"] = ca["tinte"][r.randi() % (ca["tinte"] as Array).size()]
		asp["colore_accento"] = ca["accento"]
		asp["manto"] = ca.get("manto", "")
		if ca.has("pavimento_tinta"):
			asp["colore_pavimento"] = ca["pavimento_tinta"]
		if rooms.size() > 1:
			asp["pavimenti"] = [ca["cucina"], "assi"]
		var chi: Array = ca["chi"][r.randi() % (ca["chi"] as Array).size()]
		testo = "%s, %s" % [reg, chi[0]]
		root.set_meta("abitante", chi[0])
		for i in rooms.size():
			piani.append([])
		for q in range(1, chi.size()):
			piani[(q - 1) % rooms.size()].append([chi[q], "NWE", -1])      # -1: uno solo, sul primo lato dove entra
		if rooms.size() > 1:
			piani[1].append([chi[1], "NWE", -1] if r.randf() < 0.4 else ["culla", "WEN", -1])
	else:
		var st: Dictionary = STANZE[stile]
		var boss: Vector2 = root.get_meta("boss_pos", Vector2.ZERO) / 16.0
		var j := r.randi() % 4
		for i in rooms.size():
			if i == 0:
				piani.append(st["arrivo"])
			elif st.has("boss") and (rooms[i] as Rect2i).has_point(Vector2i(boss)):
				piani.append(st["boss"])
			else:
				piani.append(st["altre"][j % (st["altre"] as Array).size()])
				j += 1
	for m in root.get_meta_list():      # l'aspetto vecchio (tinte dei cinque temi, mattoni...) non serve piu'
		if str(m).begins_with("look_"):
			root.remove_meta(m)
	for q: String in asp:
		root.set_meta("look_" + q, asp[q])
	root.set_meta("nota", "Area 3D: Pianta = GridMap (celle dipinte = pavimento, vuote = muro). Torce, Oggetti, Nemici, Arredi3D = Marker3D: x e z in celle, rotazione Y = verso. Non cambiare le meta via e kind. Arredi3D: meta k = dec:tipo (i tipi sono le cartelle di scenes/oggetti, kit in interni_pezzi.gd). Aspetto: look_pavimento, look_muro, look_manto, look_torcia, colori e luci (valori in interni_stile.gd); look_sostituti = quale arredo prende il posto di lampade, colonne, letti.")
	if GROTTE.has(stile):
		root.set_meta("look_grotta", true)
		InterniGrotta.scava(root, hash(nome) % 1000)
	if nome.begins_with("int_") and stile != "sanatorio":      # l'armadio stava davanti al letto: ora e' un arredo contro la parete
		if not root.has_meta("armadi"):
			var st: Array = []
			for o in root.get_node("Oggetti").get_children():
				if str(o.get_meta("kind", "")) == "wardrobe_top":
					for i in rooms.size():
						if (rooms[i] as Rect2i).has_point(Vector2i(roundi(o.position.x), roundi(o.position.z))):
							st.append(i)
					root.get_node("Oggetti").remove_child(o)
					o.free()
			root.set_meta("armadi", st)
		for i: int in root.get_meta("armadi"):
			piani[i] = (piani[i] as Array).duplicate()
			piani[i].append(["guardaroba", "EWNS", -1])
	_arreda(root, piani)
	var ps := PackedScene.new()
	if ps.pack(root) != OK or ResourceSaver.save(ps, path) != OK:
		print("AREA NON SCRITTA ", nome)
	print("AREA ", nome, ": ", testo)
	root.free()


func _arreda(root: Node, piani: Array) -> void:
	var rooms: Array = root.get_meta("rooms")
	var arr := root.get_node_or_null("Arredi3D")
	if arr == null:
		arr = Node3D.new()
		arr.name = "Arredi3D"
		root.add_child(arr)
		arr.owner = root
	for n in arr.get_children():
		if str(n.get_meta("k", "")) != "dec:hlamp":
			arr.remove_child(n)
			n.free()
	var pav := {}
	for c3: Vector3i in (root.get_node("Pianta") as GridMap).get_used_cells():
		pav[Vector2i(c3.x, c3.z)] = true
	var occ := {}
	var liberi := {}      # celle da lasciare libere: nemici, boss, arrivo, forzieri e quello che si usa
	for o in root.get_node("Oggetti").get_children():
		var c := Vector2i(roundi(o.position.x), roundi(o.position.z))
		var kind := str(o.get_meta("kind", ""))
		var via := str(o.get_meta("via", ""))
		if via in ["decor", "loot"]:
			continue
		var f := _tex_fp(kind) if via != "uscita" else Vector2i.ONE
		for dy in f.y:
			for dx in f.x:
				occ[c + Vector2i(dx, dy)] = true
		if kind in ["chest", "portal", "bonfire", "exit", "door_top"] or via == "uscita":
			for dy in range(-1, 3):
				for dx in range(-1, 2):
					liberi[c + Vector2i(dx, dy)] = true
	var nem := root.get_node_or_null("Nemici")
	if nem != null:
		for e in nem.get_children():
			liberi[Vector2i(floori(e.position.x), floori(e.position.z))] = true
	var bp: Vector2 = root.get_meta("boss_pos", Vector2.ZERO) / 16.0
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			liberi[Vector2i(bp.floor()) + Vector2i(dx, dy)] = true
	var ex: Vector2i = root.get_meta("exit_cell", Vector2i.ZERO)
	if ex != Vector2i.ZERO:
		for q in 4:
			for dx in range(-1, 2):
				liberi[ex + Vector2i(dx, -q)] = true
	var r0: Rect2i = rooms[0]
	var start := ex + Vector2i(0, -1) if ex != Vector2i.ZERO else r0.position + r0.size / 2
	for dy in range(-1, 4):
		for dx in range(-1, 2):
			liberi[start + Vector2i(dx, dy)] = true
	var base := _toccate(pav, occ, start)
	for i in rooms.size():
		var room: Rect2i = rooms[i]
		for v: Array in piani[i]:
			var item := str(v[0])
			var uno := int(v[2]) < 0
			var fatto := false
			for lato in str(v[1]) + "+NWES":      # dopo il +: ripiego su una parete qualsiasi, se non c'e' stato posto
				if lato == "+":
					uno = true
					continue
				if uno and fatto:
					break
				var quanti := 1 if uno else int(v[2])
				for q in quanti:
					var fr := (q + 0.5) / quanti if quanti > 1 else 0.5
					var p := _posto_grotta(room, item, lato, fr, pav, occ, liberi, start, base) if root.has_meta("look_grotta") else _posto(room, item, lato, fr, pav, occ, liberi, start, base)
					if p.is_empty():
						continue
					fatto = true
					base = int(p["base"])
					var mk := Marker3D.new()
					mk.name = "%s_%d" % [item, arr.get_child_count()]
					mk.position = Vector3(p["x"], 0, p["z"])
					mk.rotation.y = YAW[lato] + float(p.get("storto", 0.0))
					mk.gizmo_extents = 0.4
					mk.set_meta("k", "dec:" + item)
					mk.set_meta("st", str(hash("%s%d%d%d" % [item, i, q, roundi(float(p["x"]) * 10)])))
					mk.set_meta("os", "777")
					arr.add_child(mk)
					mk.owner = root
			if not fatto:
				falliti += 1
				print("  senza posto: ", item, " in ", root.scene_file_path.get_file(), " stanza ", i, " ", room.size)


func _toccate(pav: Dictionary, occ: Dictionary, start: Vector2i) -> int:
	var visti := {start: true}
	var q: Array = [start]
	var i := 0
	while i < q.size():
		var c: Vector2i = q[i]
		i += 1
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if pav.has(c + d) and not occ.has(c + d) and not visti.has(c + d):
				visti[c + d] = true
				q.append(c + d)
	return visti.size()


## posto contro il muro `lato` alla frazione `fr`; prova poco piu' in la'. Mai davanti a un'apertura, mai a chiudere un passaggio
func _posto(room: Rect2i, item: String, lato: String, fr: float, pav: Dictionary, occ: Dictionary, liberi: Dictionary, start: Vector2i, base: int) -> Dictionary:
	var f: Vector2i = InterniPezzi.TIPI[item][1]
	var oriz := lato == "N" or lato == "S"
	var d := f if oriz else Vector2i(f.y, f.x)
	var spazio := (room.size.x - d.x) if oriz else (room.size.y - d.y)
	if spazio < 0:
		return {}
	var b0 := roundi(fr * spazio)
	for sh in [0, 1, -1, 2, -2, 3, -3, 4, -4]:
		var a: int = b0 + sh
		if a < 0 or a > spazio:
			continue
		var c := Vector2i(room.position.x + a, room.position.y if lato == "N" else room.end.y - d.y) if oriz else Vector2i(room.position.x if lato == "W" else room.end.x - d.x, room.position.y + a)
		var ok := true
		var celle: Array = []
		for dy in d.y:
			for dx in d.x:
				var cc := c + Vector2i(dx, dy)
				celle.append(cc)
				if not pav.has(cc) or occ.has(cc) or liberi.has(cc):
					ok = false
				for dv: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if pav.has(cc + dv) and not room.has_point(cc + dv):
						ok = false
		if not ok:
			continue
		for cc: Vector2i in celle:
			occ[cc] = true
		var n := _toccate(pav, occ, start)
		if n < base - celle.size():
			for cc: Vector2i in celle:
				occ.erase(cc)
			continue
		return {"x": c.x + d.x * 0.5, "z": c.y + d.y * 0.5, "base": n}
	return {}


## come _posto, ma contro una parete irregolare: si entra dal lato e ci si ferma alla prima fila libera con la roccia dietro
func _posto_grotta(room: Rect2i, item: String, lato: String, fr: float, pav: Dictionary, occ: Dictionary, liberi: Dictionary, start: Vector2i, base: int) -> Dictionary:
	var f: Vector2i = InterniPezzi.TIPI[item][1]
	var oriz := lato == "N" or lato == "S"
	var d := f if oriz else Vector2i(f.y, f.x)
	var g := room.grow(3)
	var dentro: Vector2i = {"N": Vector2i(0, 1), "S": Vector2i(0, -1), "W": Vector2i(1, 0), "E": Vector2i(-1, 0)}[lato]
	var lungo := room.size.x if oriz else room.size.y
	var b0 := roundi(fr * (lungo - (d.x if oriz else d.y)))
	for sh in [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5]:
		var a: int = b0 + sh
		if a < 0 or a >= lungo:
			continue
		for q in (g.size.y if oriz else g.size.x) / 2:
			var c := Vector2i(room.position.x + a, g.position.y + q if lato == "N" else g.end.y - d.y - q) if oriz else Vector2i(g.position.x + q if lato == "W" else g.end.x - d.x - q, room.position.y + a)
			var ok := true
			var dietro := 0
			var celle: Array = []
			for dy in d.y:
				for dx in d.x:
					var cc := c + Vector2i(dx, dy)
					celle.append(cc)
					if not pav.has(cc) or occ.has(cc) or liberi.has(cc) or not pav.has(cc + dentro):
						ok = false
			if not ok:
				continue
			for cc: Vector2i in celle:
				if not pav.has(cc - dentro):
					dietro += 1
			if dietro * 2 < (d.x if oriz else d.y):
				continue
			for cc: Vector2i in celle:
				occ[cc] = true
			var n := _toccate(pav, occ, start)
			if n < base - celle.size():
				for cc: Vector2i in celle:
					occ.erase(cc)
				continue
			return {"x": c.x + d.x * 0.5, "z": c.y + d.y * 0.5, "base": n, "storto": (InterniStile.h(c.x, c.y, 9) - 0.5) * 0.5}
	return {}
