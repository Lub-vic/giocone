class_name DebugFasi
extends RefCounted
## LE FASI DEL MENU DEBUG: ogni voce porta la partita in un punto preciso di un capitolo, con quello che l'eroe avrebbe
## li' (livello, armi, doni, oggetti chiave, custodi battuti, scene gia' viste) e lo mette vicino al posto giusto, cosi'
## l'obiettivo a schermo e la freccia sono quelli veri. Da li' si gioca e la storia prosegue da sola.
## La partita salvata non si tocca: prima della prima prova si salva, poi non si salva piu' (main.debug_prova) finche'
## non si torna al titolo o si sceglie "TIENI QUESTA PARTITA".
## Id: "a1_..." per l'Atto I (_atto1); "<tappa di atti.json>" o "<tappa>:<parte>" per gli altri; "cut:..." le cutscene.

## [id, nome]; id "#" = titoletto
const ATTO1 := [
	["#", "LE CELLE"],
	["a1_voce", "INIZIO: LA VOCE ERI TU"],
	["a1_celle", "INIZIO: LE CELLE DEL RISVEGLIO"],
	["a1_carceriere", "BOSS: IL CARCERIERE"],
	["#", "IL VILLAGGIO INVASO"],
	["a1_luci", "FUORI DALLE CELLE: LUCI SUL VILLAGGIO"],
	["a1_rapimento", "VERSO IL VILLAGGIO: IL RAPIMENTO"],
	["a1_apparecchio", "L'APPARECCHIO A TERRA"],
	["a1_potere", "LA SINGOLARITA' (SECONDA ONDATA)"],
	["a1_ondata3", "TERZA ONDATA AL FALO'"],
	["a1_capo", "BOSS: IL CAVALIERE CADUTO"],
	["a1_liberato", "VILLAGGIO LIBERATO"],
	["#", "I PREPARATIVI"],
	["a1_anziano", "PARLA CON L'ANZIANO"],
	["a1_pagina", "LA PAGINA DI DIARIO"],
	["a1_dintorni", "ESPLORA I DINTORNI"],
	["a1_livello4", "SALI AL LIVELLO 4"],
	["a1_provviste", "RACCOGLI LE PROVVISTE"],
	["#", "L'ASSALTO AL FIENILE"],
	["a1_contadino", "ARRIVA IL CONTADINO"],
	["a1_marcia", "LA CORSA AL FIENILE"],
	["a1_fienile1", "PRIMA ONDATA"],
	["a1_fienile2", "SECONDA ONDATA"],
	["a1_fienile3", "LA PAUSA"],
	["a1_fienile4", "TERZA ONDATA, COL FUOCO"],
	["a1_rampino", "KILGORE SALVATO DAL RAMPINO"],
	["a1_fienile5", "BOSS: IL CAPOBRANCO"],
	["#", "LE TRE LUCI"],
	["a1_luci3", "L'ANZIANO PARLA DELLE LUCI"],
	["a1_traccia1", "PRIMA TRACCIA"],
	["a1_traccia2", "SECONDA TRACCIA"],
	["a1_traccia3", "TERZA TRACCIA: IL RELITTO"],
	["a1_luoghi", "ALTRI LUOGHI DA SCOPRIRE"],
	["a1_pagine", "LE PAGINE SULLE LUCI"],
	["a1_livello6", "SALI AL LIVELLO 6"],
	["#", "LA RADURA E LA CAMPANA"],
	["a1_radura", "VERSO LA RADURA"],
	["a1_ufo", "BOSS: L'UFO DELLA RADURA"],
	["a1_quadrante", "IL QUADRANTE BRUCIATO"],
	["a1_racconta", "RACCONTALO ALL'ANZIANO"],
	["a1_relitto", "RITORNO AL RELITTO"],
	["a1_campana", "LA CAMPANA DEI CONDANNATI"],
]
const ATTO2 := [
	["#", "LA PROFEZIA"],
	["a2_anziano", "TITOLO DELLA FASE 2 E L'ANZIANO"],
	["a2_bosco", "LA FORESTA DEGLI IMPICCATI"],
	["#", "IL CARRO E IL RITO"],
	["a2_carro", "TROVA IL CARRO"],
	["a2_carro:rito", "IL LUOGO DEL RITO E LE TRE PAROLE"],
	["#", "I MORTI SU VESPRA"],
	["a2_morti", "I PRIMI MORTI, COL BASTONE"],
	["a2_morti:orda", "LA MOTOSEGA E L'ORDA"],
	["a2_morti:ultima", "L'ULTIMA ONDATA"],
	["a2_morti:bastone", "RIPRENDI IL BASTONE"],
	["#", "IL FULMINE"],
	["a2_cimitero", "IL CIMITERO PIANGENTE"],
	["a2_cimitero:bufere", "LE TRE BUFERE (COME ARRIVANO IN GIOCO)"],
	["a2_fulmine", "AI PIEDI DEL CAMPANILE"],
	["a2_fulmine:t0", "SCALATA: DALL'INIZIO"],
	["a2_fulmine:t1", "SCALATA: LE CAMPANELLE (TRATTO 2)"],
	["a2_fulmine:t2", "SCALATA: IL VENTO (TRATTO 3)"],
	["a2_fulmine:t3", "SCALATA: IL LATO BUIO (TRATTO 4)"],
	["a2_fulmine:t4", "SCALATA: L'ULTIMO TRATTO"],
	["a2_fulmine:vetta", "BOSS: GIGOWATT"],
	["#", "LA RUOTA"],
	["a2_palude", "LA PALUDE MARCESCENTE"],
	["a2_ruota", "LA PISTA NEL FANGO"],
	["a2_ruota:pioggia", "BOSS: PIOGGIA"],
	["#", "IL CUORE DEL CARRO"],
	["a2_ponte", "IL CANCELLO DA SCAVALCARE COL RAMPINO"],
	["a2_motore", "LE FONDERIE: PRENDI IL CUORE"],
	["a2_motore:tuono", "BOSS: TUONO"],
	["a2_motore:consegna", "PORTA IL CUORE AL PONTE, A PIEDI"],
	["#", "IL RITORNO"],
	["a2_fuga", "L'INSEGUIMENTO COL CARRO"],
]
const ATTO3 := [
	["#", "IL PRIMO SIGILLO"],
	["a3_anziano:svolta", "LA DOMANDA DI KURT (COME ARRIVA IN GIOCO)"],
	["a3_anziano", "L'ANZIANO E I TRE SIGILLI"],
	["a3_livello", "SALI AL LIVELLO 7"],
	["#", "IL VISORE"],
	["a3_visore", "EVOCA LA MASCHERA DA SUB"],
	["a3_visore:cristalli", "I CRISTALLI NELLE CRIPTE"],
	["a3_visore:lenti", "LE LENTI NELL'ARCHIVIO"],
	["a3_visore:forgia", "FORGIA IL VISORE AL FALO'"],
	["#", "LA NOTTE DEL SANATORIO"],
	["a3_sanatorio", "FURTIVITA' FUORI, COL VISORE"],
	["a3_sanatorio:dentro", "DENTRO: LE CARTELLE"],
	["a3_sanatorio:ultima", "DENTRO: MANCA L'ULTIMA CARTELLA"],
	["#", "IL FALCIATORE"],
	["a3_falciatore", "ALLA CRIPTA DEL CIMITERO"],
	["a3_falciatore:boss", "BOSS: IL FALCIATORE"],
	["#", "LA VIA DELLA CENERE"],
	["a3_via", "ALL'INIZIO DELLA VIA"],
	["a3_via:stormo", "BOSS: LO STORMO"],
	["a3_via:casellante", "BOSS: IL CASELLANTE, CON LA TRASFORMAZIONE"],
	["a3_via:casellante2", "IL CASELLANTE: DERBY, SENZA SBARRE"],
	["a3_via:casellante3", "IL CASELLANTE: DERBY, SENZA SBARRE E MOTORE"],
	["a3_via:aracron", "BOSS: IL BARONE ARACRON"],
	["a3_via:aracron2", "ARACRON: SECONDA FASE"],
	["a3_via:aracron3", "ARACRON: TERZA FASE"],
	["#", "IL RAMPINO, LA SECONDA VOLTA"],
	["a3_fonderie:dente", "IL DENTE DI FERRO"],
	["a3_fonderie:tetto", "SUL TETTO DEL FIENILE"],
	["a3_fonderie:rivelazione", "IL CAPPUCCIO CHE CADE"],
	["#", "IL COLPO ALLE FORGE"],
	["a3_fonderie", "IL QUARTIERE DELLE FONDERIE"],
	["a3_colosso", "AL PORTALE DELLE FORGE"],
	["a3_colosso:p0", "PRIMO PIANO"],
	["a3_colosso:p1", "SECONDO PIANO"],
	["a3_colosso:manometri", "I MANOMETRI"],
	["a3_colosso:p2", "TERZO PIANO"],
	["a3_colosso:deposito", "IL DEPOSITO DEL CARBURANTE"],
	["a3_colosso:fuga", "LA FUGA DALLA COLATA"],
	["a3_colosso:debito", "BOSS: IL DEBITO"],
	["a3_colosso:debito_nuovo", "IL DEBITO (NUOVO, PROVA)"],
	["a3_colosso:esattore", "IL DEBITO COME ESATTORE (MOCKUP)"],
	["a3_colosso:cuore", "IL DEBITO: IL CUORE NEL CRANIO"],
	["a3_colosso:finale", "IL DEBITO: LA LAVA SALE"],
]
const ATTO4 := [
	["#", "LA VETTA"],
	["a4_anziano", "L'ANZIANO: IL TEMPO SI E' ROTTO"],
	["a4_vetta", "LA VETTA GELATA, COL CANE"],
	["#", "LE TRE FRATTURE"],
	["a4_fratture", "AL PORTALE DELLA FORESTA, COL CANE ACCANTO"],
	["a4_fratture:impiccato", "BOSS: L'IMPICCATO"],
	["a4_fratture:palude", "AL PORTALE DELLA PALUDE"],
	["a4_fratture:cosa", "BOSS: ASSIMILAZIONE, CON LA SCENA"],
	["a4_fratture:cosa2", "ASSIMILAZIONE: SECONDA FASE"],
	["a4_fratture:cosa3", "ASSIMILAZIONE: TERZA FASE"],
	["a4_fratture:gelo", "AL PORTALE DELLA VETTA"],
	["a4_fratture:yeti", "BOSS: IL TRONO DI GHIACCIO"],
	["#", "L'UFO"],
	["a4_relitto", "RIPARA IL RELITTO"],
	["a4_volo", "LE TRE RADICI, IN VOLO"],
]
const ATTO5 := [
	["#", "PRIMA DELLA DISCESA"],
	["a5_anziano", "SALUTA L'ANZIANO"],
	["a5_sogno", "IL TELEVISORE NON HA FINITO"],
	["#", "LA CRIPTA DEL SIGNORE"],
	["a5_signore", "ALLA PORTA DELLA CRIPTA"],
	["a5_signore:dentro", "DENTRO LA CRIPTA"],
	["a5_signore:boss", "BOSS: IL SIGNORE, SENZA DEBITO"],
	["a5_signore:debito", "BOSS: IL SIGNORE, COL DEBITO DEI MORTI"],
	["#", "IL FINALE"],
	["cut:vittoria", "SCHERMATA DELLA VITTORIA"],
	["cut:finale", "IMMAGINI DEL FINALE DELLA DEMO"],
]
## missioni fuori dalla trama: "sec_<missione>" o "sec_<missione>:<parte>"
const SECONDARIE := [
	["#", "PROVA: IL TEMPO SI SPOSTA"],
	["stanza_tempo", "LA STANZA DEL TEMPO"],
	["#", "CASTEL MALORA: L'ORA FERMA"],
	["sec_malora", "DAVANTI ALLA PORTA DEL MASTIO"],
	["sec_malora:dentro", "DENTRO: L'ATRIO"],
	["sec_malora:fedele", "IN BIBLIOTECA: ARRIVA IL MAGGIORDOMO"],
	["sec_malora:nobile", "IL PIANO NOBILE"],
	["sec_malora:sotto", "LA CANTINA E LA CRIPTA"],
	["sec_malora:orologio", "ALL'OROLOGIO, COI TRE PEZZI"],
	["sec_malora:boss", "BOSS: FEDELE, IL MAGGIORDOMO"],
]
const SORPRESE := [
	["#", "NEL MEZZO DI UNO SCONTRO"],
	["sorpresa:scontro_fermo", "SCONTRO: IL TEMPO SI FERMA"],
	["sorpresa:scontro_treno", "SCONTRO: IL TRENO"],
	["sorpresa:scontro_blackout", "SCONTRO: IL BLACKOUT"],
	["sorpresa:scontro_gravita", "SCONTRO: GRAVITA' ROVESCIATA"],
	["sorpresa:scontro_eco_lotta", "SCONTRO: IL TUO ECO"],
	["#", "DOVE TI TROVI, SE SEI NEL MONDO"],
	["sorpresa:autostrada", "SQUARCIO: L'AUTOSTRADA"],
	["sorpresa:incrocio", "SQUARCIO: L'INCROCIO COL SEMAFORO"],
	["sorpresa:palazzo", "SQUARCIO: IL PALAZZO"],
	["sorpresa:benzinaio", "SQUARCIO: IL DISTRIBUTORE"],
	["sorpresa:treno", "SQUARCIO: IL TRENO SENZA BINARI"],
	["sorpresa:giostra", "SQUARCIO: LA GIOSTRA"],
	["sorpresa:piscina", "SQUARCIO: LA PISCINA ACCESA"],
	["sorpresa:aereo", "L'AEREO BASSO"],
	["sorpresa:elicottero", "L'ELICOTTERO COL FARO"],
	["sorpresa:tomba", "LA TOMBA COL TUO NOME"],
	["sorpresa:fermo", "IL TEMPO SI FERMA"],
	["sorpresa:impiccati", "GLI IMPICCATI SI VOLTANO"],
	["sorpresa:processione", "LA PROCESSIONE"],
	["sorpresa:esercito", "L'ESERCITO DEI MORTI"],
	["sorpresa:cervi", "IL BRANCO IN FUGA"],
	["sorpresa:viandante", "IL VIANDANTE"],
	["sorpresa:eco", "CHI RIFA' I TUOI PASSI"],
	["sorpresa:giorno", "UN GIORNO IN DODICI SECONDI"],
	["sorpresa:televisori", "I TELEVISORI NEL BOSCO"],
	["sorpresa:telefono", "LA CABINA CHE SQUILLA"],
	["sorpresa:corvi", "IL CERCHIO DI CORVI"],
	["sorpresa:pioggia_su", "LA PIOGGIA CHE RISALE"],
	["sorpresa:satellite", "QUALCOSA CADE DAL CIELO"],
	["sorpresa:porta", "LA PORTA NEL PRATO"],
	["sorpresa:gemello", "AL FUOCO C'E' GIA' QUALCUNO"],
	["sorpresa:armi", "NEMICI CON ARMI CHE NON SANNO USARE"],
]
const BOSS := [
	["#", "ATTO I"],
	["a1_carceriere", "IL CARCERIERE"],
	["a1_capo", "IL CAVALIERE CADUTO"],
	["a1_fienile5", "IL CAPOBRANCO"],
	["a1_ufo", "L'UFO DELLA RADURA"],
	["#", "ATTO II"],
	["a2_fulmine:vetta", "GIGOWATT"],
	["a2_ruota:pioggia", "PIOGGIA"],
	["a2_motore:tuono", "TUONO"],
	["#", "ATTO III"],
	["a3_falciatore:boss", "IL FALCIATORE"],
	["a3_via:stormo", "LO STORMO"],
	["a3_via:casellante", "IL CASELLANTE"],
	["a3_via:casellante2", "IL CASELLANTE, SENZA SBARRE"],
	["a3_via:casellante3", "IL CASELLANTE, SENZA SBARRE E MOTORE"],
	["a3_via:aracron", "IL BARONE ARACRON"],
	["a3_via:aracron2", "IL BARONE ARACRON, SECONDA FASE"],
	["a3_via:aracron3", "IL BARONE ARACRON, TERZA FASE"],
	["a3_colosso:debito", "IL DEBITO"],
	["a3_colosso:debito_nuovo", "IL DEBITO (NUOVO, PROVA)"],
	["a3_colosso:esattore", "IL DEBITO COME ESATTORE (MOCKUP)"],
	["a3_colosso:cuore", "IL DEBITO, IL CUORE NEL CRANIO"],
	["a3_colosso:finale", "IL DEBITO, LA LAVA SALE"],
	["#", "ATTO IV"],
	["a4_fratture:impiccato", "L'IMPICCATO"],
	["a4_fratture:cosa", "ASSIMILAZIONE"],
	["a4_fratture:cosa2", "ASSIMILAZIONE, SECONDA FASE"],
	["a4_fratture:cosa3", "ASSIMILAZIONE, TERZA FASE"],
	["a4_fratture:yeti", "IL TRONO DI GHIACCIO"],
	["#", "ATTO V"],
	["a5_signore:boss", "IL SIGNORE, SENZA DEBITO"],
	["a5_signore:debito", "IL SIGNORE, COL DEBITO DEI MORTI"],
	["#", "FUORI DALLA STORIA"],
	["sec_malora:boss", "FEDELE, IL MAGGIORDOMO DI CASTEL MALORA"],
	["boss:d2", "IL CUSTODE DELLA CATTEDRALE SOMMERSA"],
]
const CUTSCENE := [
	["#", "ATTO I"],
	["cut:luci", "LUCI SUL VILLAGGIO"],
	["cut:ufo", "IL RAPIMENTO E LA CADUTA DELL'UFO"],
	["cut:liberazione", "LA LIBERAZIONE DEL VILLAGGIO"],
	["cut:rampino", "KILGORE SALVATO AL FIENILE"],
	["cut:ufo_entrata", "RADURA: L'ARRIVO DELL'UFO"],
	["cut:ufo_uscita", "RADURA: LA FUGA DELL'UFO"],
	["cut:campana", "LA CAMPANA (FINE DELLA FASE 1)"],
	["#", "ATTO II"],
	["cut:titolo2", "IL TITOLO DELLA FASE 2"],
	["cut:rituale", "IL RITUALE DELLE TRE PAROLE"],
	["cut:bufere", "LE TRE BUFERE"],
	["cut:torre", "L'ARRIVO AL CAMPANILE"],
	["a2_fulmine:vetta", "PRIMA DI GIGOWATT (POI IL DUELLO)"],
	["cut:svolta", "LA DOMANDA DI KURT"],
	["#", "ATTO III"],
	["a3_via:casellante", "LA TRASFORMAZIONE DEL CASELLANTE"],
	["a3_via:casellante_morte", "LA MORTE DEL CASELLANTE"],
	["a3_fonderie:dente", "IL DENTE DI FERRO"],
	["a3_fonderie:rivelazione", "IL CAPPUCCIO CHE CADE"],
	["a3_colosso:debito", "IL DEBITO ESCE DALLA COLATA"],
	["a3_colosso:morte", "LA MORTE DEL DEBITO"],
	["#", "ATTO IV"],
	["cut:cane", "IL CANE E L'UOMO DELLA VETTA"],
	["a4_fratture:cosa", "ASSIMILAZIONE: L'ARRIVO"],
	["a4_fratture:cosa2", "ASSIMILAZIONE: SFONDA IL NIDO"],
	["a4_fratture:cosa3", "ASSIMILAZIONE: SI SVELA"],
	["a4_fratture:cosa_morte", "ASSIMILAZIONE: LA MORTE"],
	["#", "IL TELEVISORE NEL SONNO"],
	["cut:loggia1", "PRIMA PUNTATA"],
	["cut:loggia2", "SECONDA PUNTATA"],
	["cut:loggia3", "TERZA PUNTATA"],
	["cut:loggia4", "QUARTA PUNTATA"],
	["cut:loggia5", "QUINTA PUNTATA"],
	["cut:loggia6", "SESTA PUNTATA"],
	["cut:loggia", "TUTTA LA TRASMISSIONE"],
	["#", "FINALE"],
	["cut:domani", "OTTAVIA PRIMA DEL SIGNORE"],
	["cut:fin0", "1: L'ANELLO SI ROMPE (POCHI DEBITI)"],
	["cut:fin1", "2: L'ANELLO CONTINUA"],
	["cut:fin2", "3: KILGORE DIVENTA IL SIGNORE"],
	["cut:vittoria", "SCHERMATA DELLA VITTORIA"],
	["cut:finale", "IMMAGINI DEL FINALE DELLA DEMO"],
]
const OGGETTI := [
	["#", "DONI DELLA STORIA (SI / NO)"],
	["ogg:apparecchio", "L'APPARECCHIO (CRONOTONE)"],
	["ogg:rampino", "RAMPINO"],
	["ogg:incantesimo", "INCANTESIMO DEI CADUTI"],
	["ogg:visore", "VISORE NOTTURNO"],
	["ogg:riavvolgimento", "RIAVVOLGIMENTO DEL TEMPO"],
	["ogg:pietra", "PELLE DI PIETRA"],
	["ogg:cane", "IL CANE AL FIANCO"],
	["ogg:minuto", "IL MINUTO DI OTTAVIA"],
	["ogg:tutti", "TUTTI I DONI"],
	["#", "PEZZI DELLE MISSIONI"],
	["ogg:maschera", "MASCHERA DA SUB"],
	["ogg:cristalli", "3 CRISTALLI E 2 LENTI"],
	["ogg:chiave", "CHIAVE DELL'ARCHIVIO DEI SIGILLI"],
	["ogg:leva", "LEVA DEL SANATORIO"],
	["#", "CORREDO"],
	["ogg:arma", "CAMBIA ARMA IN MANO"],
	["ogg:reliquie", "TUTTE LE RELIQUIE PRINCIPALI"],
	["ogg:livello", "SALI DI UN LIVELLO"],
	["ogg:livello16", "SALI AL LIVELLO 16"],
	["ogg:istanti", "+ 5000 ISTANTI"],
	["ogg:materiali", "+ 20 DI OGNI MATERIALE"],
	["ogg:ricarica", "RICARICA VITA, FIALE E CRONOTONE"],
]

## cose della storia che una prova toglie prima di rimettere quelle giuste
const PERSIST_TAPPE := ["difesa_vespra", "carico", "forge_colpo", "casellante", "stormo", "tuono", "duello_pioggia", "torre",
		"rito_a2_carro", "cartelle_lette", "debito_morti", "debito_pagato", "malora_mandato", "minuto_ottavia", "minuto_usato", "stage_base", "futuro_in_piazza"]
const FLAG_STORIA := ["inv_dead", "inv_shown", "p80", "radura_done", "radura_fine", "campana_suonata", "cosa_vista", "cane_assimilati"]
const CUSTODI := ["boss_wraith", "boss_gargoyle", "boss_forge", "boss_hanged", "boss_ooze", "boss_yeti", "boss_cosa", "vampire", "boss_campanaro"]

static var finita := 0           # il giro dell'ultima voce arrivata in fondo (per le prove)
static var _giro := 0            # cambia a ogni voce scelta: le attese di quella prima si fermano


static func avvia(m, id: String) -> void:
	_giro += 1
	var g := _giro
	inizia_prova(m)
	_sgombra(m)
	m.state = "play"
	if id.begins_with("cut:"):
		await _cutscene(m, g, id.substr(4))
	elif id.begins_with("boss:"):
		_atti(m, "a4_anziano")
		m.persist["bosses"].erase(str(m.DUNS[id.substr(5)]["boss"]))      # si torna a prima di averlo battuto
		await _dungeon(m, g, id.substr(5), true)
	elif id.begins_with("sec_malora"):
		_atti(m, "a2_carro")
		await _malora(m, g, id.get_slice(":", 1) if id.contains(":") else "")
	elif id == "stanza_tempo":
		_atti(m, "a4_anziano")
		m.persist.erase(Rewind.KEY)      # qui si prova lo scontro nudo: ne' riavvolgimento ne' pelle di pietra
		m.persist.erase("pelle_di_pietra")
		await _dungeon(m, g, Tempo.AREA)
	elif id.begins_with("sorpresa:"):
		await _sorpresa(m, g, id.substr(9))
	elif id.begins_with("a1_"):
		await _atto1(m, g, id.substr(3))
	else:
		await _tappa(m, g, id.get_slice(":", 0), id.get_slice(":", 1) if id.contains(":") else "")
	finita = g


## la partita vera si mette al sicuro una volta sola, poi non si salva piu'
static func inizia_prova(m) -> void:
	if not m.debug_prova:
		m.save_game()
		m.debug_prova = true


## la prova diventa la partita vera
static func tieni(m) -> void:
	m.debug_prova = false
	m.save_game()


# ------------------------------------------------------------------ strumenti
static func _vivo(m, g: int) -> bool:
	return g == _giro and is_instance_valid(m)


static func _attendi(m, g: int, n: int) -> bool:
	for i in n:
		await m.get_tree().process_frame
		if not _vivo(m, g):
			return false
	return true


## finche' `quando` non e' vero (al massimo `secondi`); falso se nel frattempo si e' scelta un'altra voce
static func _finche(m, g: int, quando: Callable, secondi := 60.0) -> bool:
	var via := Time.get_ticks_msec()
	while not quando.call():
		await m.get_tree().process_frame
		if not _vivo(m, g) or Time.get_ticks_msec() - via > secondi * 1000.0:
			return false
	return true


## una cutscene, o una scena giocata a parte (il tetto del fienile, il cane alla vetta, il rituale), si e' presa il gioco?
static func scena_in_corso(m) -> bool:
	if is_instance_valid(RampinoStoria.corrente):
		return true
	if not m.skin is W3DSkin:
		return false
	var sk := m.skin as W3DSkin
	if sk.cine != null and sk.cine.active:
		return true
	for n in sk.vp.get_children():
		if n.has_method("_chiudi") and n.has_node("Regia") and not n.is_queued_for_deletion():
			return true
	return false


## la chiude e ridà il gioco a chi gioca
static func ferma_scene(m) -> void:
	for giro in 4:
		if not scena_in_corso(m):
			break
		if is_instance_valid(RampinoStoria.corrente):
			RampinoStoria.corrente._fine()
		if m.skin is W3DSkin:
			var sk := m.skin as W3DSkin
			if sk.cine != null and sk.cine.active:
				sk.cine.finish(false)
			for n in sk.vp.get_children():
				if n.has_method("_chiudi") and n.has_node("Regia") and not n.is_queued_for_deletion():
					n._chiudi()
		for i in 3:
			await m.get_tree().process_frame
	m.fade.color.a = 0.0
	m.hud.visible = true
	if m.state in ["fade", "cine", "cutscene"]:
		m.state = "play"


## ferma tutto cio' che e' in corso: mezzi, corse, assalti, notti, prima persona
static func _sgombra(m) -> void:
	m.ufo_stop()
	m._side_scroll_stop()
	m.story_clearing = false
	m.temporal_clearing_restart_pending = false
	if m.skin is W3DSkin and (m.skin as W3DSkin).fpv:
		(m.skin as W3DSkin).fpv_set(false)
	if not m.player.veh.is_empty():
		m.player.veh_exit(false)
	m.inv_open = false
	m.clear_horde()
	BarnMission.cleanup(m)
	if Story.barn_runtime:
		Story._restore_barn_mode(m)
	if Story.barn_runner != null and is_instance_valid(Story.barn_runner):
		m.props.erase(Story.barn_runner)
		Story.barn_runner.queue_free()
	Story.barn_runner = null
	Story.lib_t = -1.0
	Story.ufo_wait = 0.0
	Story.luci_in_corso = false
	m.player.set_zmode(0)
	m.player.lock = null
	m.player.disarmed = false
	m.player.force_weapon("")
	m.player.boost = false
	for e in Campaign.foes:
		if is_instance_valid(e):
			m.enemies.erase(e)
			e.queue_free()
	for lista: Array in StoryBeats.guards.values():
		for e2 in lista:
			if is_instance_valid(e2):
				m.enemies.erase(e2)
				e2.queue_free()
	for p in [StoryBeats.messenger, StoryBeats.leaving]:
		if p != null and is_instance_valid(p):
			m.props.erase(p)
			p.queue_free()
	Campaign.reset_runtime()
	StoryBeats.reset_runtime()
	Stealth.reset()
	SealOne.reset()
	CaneAlleato.reset()


## nel mondo aperto, col mondo 3D pronto
## un evento a sorpresa subito, dove si e' (se si e' nel mondo da un pezzo) o nei prati attorno a Vespra, in pieno Atto IV
## uno scontro normale dell'Atto I in campo aperto; dopo qualche secondo succede
static func _scontro(m, g: int, id: String) -> bool:
	await _atto1(m, g, "luoghi")
	if not _vivo(m, g):
		return false
	var sk := m.skin as W3DSkin
	var casa := Vector2(m.SEEDS[0])
	var campi := 0
	for giro in 220:
		var c := casa + Vector2.from_angle(giro * 2.4) * (44.0 + giro * 0.35)
		if not m.inb(Vector2i(c)) or not Sorprese._asciutto(m, c, 5.0) or Sorprese._dislivello(sk, c, 8.0) > 1.2:
			continue
		campi += 1
		if campi > 8:
			break
		_metti(m, m.cell_pos(m.free_near(Vector2i(c))))
		if not await _attendi(m, g, 60):
			return false
		var campo := Vector2.INF
		for k in 60:      # un tratto dove passerebbe anche il treno
			var qk := c + Vector2.from_angle(k * 2.4) * 18.0 * sqrt(k / 60.0)
			if Sorprese._va_bene(m, sk, "treno", qk, Vector2.RIGHT.rotated(sin(k * 1.7) * 0.22), 12.0):
				campo = qk
				break
		if campo == Vector2.INF:
			continue
		_metti(m, m.cell_pos(m.free_near(Vector2i((campo - Vector2(0, 4.0)).floor()))))
		for i in 8:
			var q: Vector2 = m.player.position + Vector2(-80.0 + 23.0 * i, 105.0 + 22.0 * (i % 2))
			var e: Enemy = m.spawn_enemy(["goblin", "skeleton", "goblin_archer", "kobold"][i % 4], m.cell_pos(m.free_near(Vector2i((q / 16.0).floor()))))
			e.awake = true
			e.set_process(true)
		Sorprese.quando_scontro = 9999.0
		var t := 0.0
		while t < 5.0:
			await m.get_tree().process_frame
			if not _vivo(m, g):
				return false
			t += m.get_process_delta_time() if m.state == "play" else 0.0
		for i in 20:
			if Sorprese.nello_scontro(m, id):
				return true
			if not await _attendi(m, g, 15):
				return false
		return false
	return false


static func _sorpresa(m, g: int, id: String) -> void:
	if id.begins_with("scontro_"):
		await _scontro(m, g, "fermo_lotta" if id == "scontro_fermo" else id.trim_prefix("scontro_"))
		return
	var fuori: bool = m.area == "world" and m.player.position.distance_to(m.cell_pos(m.SEEDS[0])) > 40.0 * 16.0
	if not fuori:
		_atti(m, "a4_anziano")
		if not await _al_mondo(m, g):
			return
		await _accanto(m, g, m.cell_pos(m.SEEDS[0] + Vector2i(46, 10)), 1.0)
	if not await _attendi(m, g, 30):
		return
	if id == "armi":
		for i in 7:
			var e: Enemy = m.spawn_enemy(["goblin", "skeleton", "orc"][i % 3], m.player.position + Vector2.from_angle(TAU * i / 7.0) * 95.0, 1.0)
			e.awake = true
			e.set_process(true)
			e.arm_future() if i % 2 else e.arm_modern()
			e.inesperto = true
		return
	Sorprese.avvia(m, id, true)


static func _al_mondo(m, g: int) -> bool:
	if m.area != "world":
		m.state = "play"
		m.change_area("world")
		if not await _finche(m, g, func() -> bool: return m.area == "world" and m.state == "play"):
			return false
	if m.skin is W3DSkin:
		await _finche(m, g, func() -> bool: return (m.skin as W3DSkin).world_on, 30.0)
	m.last_fire = {"area": "world", "cell": (m.SEEDS[0] as Vector2i) + Vector2i(3, 0)}
	return _vivo(m, g)


static func _metti(m, px: Vector2) -> void:
	m.ensure_area(px, 2)
	m.player.position = px
	m.player.inv = maxf(m.player.inv, 2.0)
	m.player.cam.reset_smoothing()


## l'eroe a `celle` da un punto, dalla parte del villaggio, su terreno raggiungibile
static func _accanto(m, g: int, meta: Variant, celle: float) -> bool:
	if meta == null:
		_metti(m, m.cell_pos(m.free_near(m.SEEDS[0] + Vector2i(0, 6))))
		return await _attendi(m, g, 2)
	var tg: Vector2 = meta
	m.ensure_area(tg, 2)
	var via: Vector2 = m.cell_pos(m.SEEDS[0]) - tg
	var dir := via.normalized() if via.length() > 320.0 else Vector2(0, 1)
	var dove := m.cell_pos(m.free_near(Vector2i((tg / 16.0).floor()))) as Vector2
	for k: int in [0, 1, -1, 2, -2, 3, -3, 4]:
		var c: Vector2i = m.free_near(Vector2i((tg / 16.0 + dir.rotated(k * PI / 4.0) * celle).floor()))
		if m.inb(c) and m.is_floor(c) and m.reach[m.idx(c)] == 1:
			dove = m.cell_pos(c)
			break
	_metti(m, dove)
	if not await _attendi(m, g, 30):
		return false
	if m.state == "play" and m.player.position.distance_to(dove) < 24.0:
		m.player.position = m.safe_spot(m.player.position)      # ora ci sono anche i solidi del mondo 3D
	return true


## dentro un'altra area; `al_boss`: davanti al custode invece che all'ingresso
static func _dungeon(m, g: int, dest: String, al_boss := false, porta := "") -> bool:
	if porta == "":
		porta = dest
	if m.ENTR.has(porta):
		m.returns[dest] = m.ENTR[porta]
	m.state = "play"
	m.change_area(dest)
	if not await _finche(m, g, func() -> bool: return m.area == dest and m.state == "play"):
		return false
	if al_boss:
		var c := Vector2i((m.boss_pos / 16.0).floor())
		_metti(m, m.cell_pos(m.free_near(c + Vector2i(0, 7))))
	return true


# ------------------------------------------------------------------ corredo
## l'eroe torna com'era all'inizio, poi si rifa' quello che avrebbe a quel livello
static func _eroe(m, lv: int, arma: int, reliquie: int) -> void:
	var p: Player = m.player
	p.attr = {}
	p.rk = {}
	p.armor = {}
	p.brews = {}
	p.relics = {}
	p.relic_eq = []
	p.mats = {}
	p.buffs = {}
	p.lv = 1
	p.souls = 0
	Chrono.owned.erase(SealOne.MASK)
	p.set_class(p.cls)
	DebugKit.livello(m, lv)
	DebugKit.corredo(m, arma, reliquie)


## via ogni segno della storia (Atto I compreso): poi si rimettono quelli della fase scelta
static func _azzera(m) -> void:
	var f: Dictionary = Story.flags(m)
	for k: String in FLAG_STORIA + [Story.INV, Story.CHRONO, Story.SING, Story.WAVE, Story.FREEVILLAGE, Story.BARN_ASSAULT, Story.ESCAPE_INTRO,
			W3DCine.FLAG, Gancio.FLAG, RampinoCine.FLAG, BufereCine.FLAG, SvoltaCine.FLAG, TorreCine.FLAG, CaneAlleato.FLAG,
			BarnMission.BOSS_DEAD, BarnMission.FIRE, BarnMission.PAUSED, BarnMission.RETRY, BarnMission.STORES, BarnMission.STORES_MAX]:
		f.erase(k)
	for k: String in PERSIST_TAPPE + [Rewind.KEY, "pelle_di_pietra", Campaign.GRAPPLE, SealOne.VISOR, RampinoStoria.DOVUTO, Campaign.STEP,
			Campaign.PHASE_SHOWN, StoryBeats.DONE, StoryBeats.SITES, StoryBeats.PREP, StoryBeats.LAST,
			StoryClock.WAITING, StoryClock.WARNED, StoryClock.BARN_END, StoryClock.LIB_END, StoryClock.T0]:
		m.persist.erase(k)
	for b: String in CUSTODI:
		m.persist["bosses"].erase(b)
	m.guardians = 0
	m.persist["journey_v"] = Missions.VERSION


## dopo la caduta dell'ufo i resti hanno un posto: se la partita non l'ha ancora, eccolo
static func _relitto(m) -> void:
	var f: Dictionary = Story.flags(m)
	if not f.has("dev_x"):
		var c: Vector2i = m.free_near(m.SEEDS[0] + Vector2i(30, -18))
		f["dev_x"] = float(c.x) + 0.5
		f["dev_y"] = float(c.y) + 0.5


# ------------------------------------------------------------------ ATTO I
## fase -> [tappa di missions.gd, minuto dell'orologio, livello, arma]; tappa -1 = villaggio ancora invaso, -2 = nelle celle
const FASI1 := {
	"celle": [-2, 0.0, 1, 0], "carceriere": [-2, 0.0, 1, 0],
	"luci": [-1, 0.0, 2, 0], "rapimento": [-1, 1.0, 2, 0], "apparecchio": [-1, 3.0, 2, 0], "potere": [-1, 3.5, 2, 0],
	"ondata3": [-1, 7.0, 2, 0], "capo": [-1, 9.0, 3, 0], "liberato": [-1, 10.0, 3, 0],
	"anziano": [0, 11.0, 3, 0], "pagina": [1, 14.0, 3, 0], "dintorni": [2, 16.0, 3, 1], "livello4": [3, 20.0, 3, 1], "provviste": [4, 22.0, 4, 1],
	"contadino": [5, 27.0, 4, 1], "marcia": [5, 27.0, 4, 1], "fienile1": [5, 27.0, 4, 1], "fienile2": [5, 28.0, 4, 1], "fienile3": [5, 29.0, 4, 1],
	"fienile4": [5, 30.0, 4, 1], "rampino": [5, 30.0, 4, 1], "fienile5": [5, 31.0, 4, 1],
	"luci3": [6, 41.0, 5, 1], "traccia1": [6, 44.0, 5, 1], "traccia2": [6, 47.0, 5, 1], "traccia3": [6, 50.0, 5, 1], "luoghi": [6, 52.0, 5, 1],
	"pagine": [7, 54.0, 5, 1], "livello6": [8, 55.0, 5, 1], "radura": [9, 57.0, 6, 1], "ufo": [9, 57.0, 6, 1],
	"quadrante": [10, 62.0, 6, 2], "racconta": [10, 63.0, 6, 2], "relitto": [10, 64.0, 6, 2], "campana": [10, 65.0, 6, 2],
}


static func _atto1(m, g: int, fase: String) -> void:
	if fase == "voce":      # l'inizio del gioco: un'area sua (voce.gd)
		_azzera(m)
		m.persist["journey"] = 0
		_eroe(m, 1, 0, 0)
		m.persist["bosses"].erase("boss_jailer")
		await _dungeon(m, g, Voce.AREA)
		return
	var dati: Array = FASI1[fase]
	var tappa := int(dati[0])
	var f: Dictionary = Story.flags(m)
	_azzera(m)
	m.persist["journey"] = maxi(0, tappa)
	_eroe(m, int(dati[2]), int(dati[3]), 0 if tappa < 2 else 1)
	m.pages_found = 0 if tappa < 2 else 1
	if tappa == -2:
		m.persist["bosses"].erase("boss_jailer")
		await _dungeon(m, g, "d0", fase == "carceriere")
		return
	m.persist["bosses"]["boss_jailer"] = true
	if tappa >= 0:
		for k: String in [Story.INV, Story.CHRONO, Story.ESCAPE_INTRO, W3DCine.FLAG, "inv_shown"]:
			f[k] = true
		if tappa > Missions.BARN_STAGE:
			f[Story.BARN_ASSAULT] = "done"
			f[RampinoCine.FLAG] = true
	elif fase != "luci":
		f[Story.ESCAPE_INTRO] = true
		if fase != "rapimento":
			f[W3DCine.FLAG] = true
			if fase != "apparecchio":
				f[Story.CHRONO] = true
	StoryClock.jump(m, float(dati[1]) * 60.0)
	if tappa >= 0:      # il respiro dopo la liberazione e' gia' passato
		m.persist[StoryClock.LIB_END] = StoryClock.now(m) - 600.0
	if tappa > Missions.BARN_STAGE:
		m.persist[StoryClock.BARN_END] = StoryClock.now(m) - 900.0
	if not await _al_mondo(m, g):
		return
	if tappa >= 0 or f.has(W3DCine.FLAG):
		_relitto(m)
	m.pages_found = 0 if tappa < 2 else 1
	if tappa < 0:
		await _invasione(m, g, fase)
		return
	_togli_invasori(m)
	var paese: Vector2 = m.cell_pos(m.free_near(m.SEEDS[0] + Vector2i(0, 6)))
	_metti(m, paese)
	match fase:
		"anziano", "racconta":
			if fase == "racconta":
				_radura_fatta(m, 1)
			_accanto(m, g, Missions.target(m) if fase == "anziano" else Gancio.bersaglio(m), 9.0)
		"pagina":
			await _pagina(m, g)
		"dintorni", "luoghi":
			m.persist["poi_seen"] = []
			if fase == "luoghi":
				_tracce_fatte(m, 3)
		"livello4", "livello6":
			m.player.souls = Upgrades.cost(m.player.lv)
			await _accanto(m, g, Missions.target(m), 5.0)
		"contadino":
			pass      # finiti i requisiti arriva subito
		"marcia":
			f[Story.BARN_ASSAULT] = "march"
			BarnMission.prepare(m)
			await _accanto(m, g, m.barn_front() * 16.0, 34.0)
		"fienile1", "fienile2", "fienile3", "fienile4", "fienile5", "rampino":
			await _fienile(m, g, fase)
		"luci3":
			pass      # l'Anziano arriva da solo a parlarne
		"traccia1", "traccia2", "traccia3":
			var n := int(fase.right(1))
			_tracce_fatte(m, n - 1)
			var b := StoryBeats.beat("traccia%d" % n)
			var segni: Dictionary = m.persist.get(StoryBeats.DONE, {})
			segni[b["id"]] = StoryClock.now(m)
			m.persist[StoryBeats.DONE] = segni
			StoryBeats.deliver(m, b)
			await _accanto(m, g, StoryBeats.site_pos(m, b["id"]), 26.0)
		"radura", "ufo":
			_tracce_fatte(m, 3)
			var c := Missions.radura_cell(m)
			if c.x < 0:
				m.say("LA RADURA NON HA ANCORA UN POSTO")
				return
			if not await _accanto(m, g, m.cell_pos(c), 16.0):
				return
			if fase == "ufo" and m.state == "play":
				m.start_story_clearing(m.cell_pos(c))
		"quadrante", "relitto":
			_radura_fatta(m, 0 if fase == "quadrante" else 2)
			await _accanto(m, g, Gancio.bersaglio(m), 14.0)
		"campana":
			_radura_fatta(m, Gancio.FATTO)
			await _accanto(m, g, Missions.target(m), 18.0)
		_:      # provviste, pagine: dal villaggio si segue la freccia
			_tracce_fatte(m, 3)


static func _radura_fatta(m, passo: int) -> void:
	var f: Dictionary = Story.flags(m)
	_tracce_fatte(m, 3)
	f["radura_done"] = true
	f["radura_fine"] = StoryClock.now(m) - 60.0
	f["campana_suonata"] = true
	f[Gancio.FLAG] = passo


## l'Anziano ha gia' parlato delle luci e le prime n tracce sono seguite, coi loro premi
static func _tracce_fatte(m, n: int) -> void:
	var fatti: Dictionary = m.persist.get(StoryBeats.DONE, {})
	for id: String in ["anziano_luci", "ombre", "futuro"] + StoryBeats.TRACCE.slice(0, n):
		fatti[id] = StoryClock.now(m)
	m.persist[StoryBeats.DONE] = fatti
	for i in n:
		StoryBeats.give(m, ["cronotone", "fiala", "scudo"][i])


static func _pagina(m, g: int) -> void:
	var meta: Variant = null
	for p in m.props:
		if is_instance_valid(p) and p.kind == "page" and not m.in_barn(p.cell):
			if meta == null or p.position.distance_to(m.player.position) < (meta as Vector2).distance_to(m.player.position):
				meta = p.position
	if meta == null:      # gia' raccolte in questa partita: se ne lascia una
		var pr = m.add_prop("page", m.free_near(m.SEEDS[0] + Vector2i(5, 5)))
		if pr != null:
			meta = pr.position
	await _accanto(m, g, meta, 9.0)


static func _togli_invasori(m) -> void:
	for e in m.enemies.duplicate():
		if is_instance_valid(e) and str(e.sref.get("story", "")) == "invasione":
			m.enemies.erase(e)
			e.queue_free()
	m.spawns = m.spawns.filter(func(e): return e.get("story", "") != "invasione")
	for k in m.spawn_buckets:
		m.spawn_buckets[k] = (m.spawn_buckets[k] as Array).filter(func(e): return e.get("story", "") != "invasione")
	m.spawn_indexed = m.spawns.size()


## il villaggio ancora invaso, dall'uscita delle celle alla liberazione
static func _invasione(m, g: int, fase: String) -> void:
	var f: Dictionary = Story.flags(m)
	var onda: int = {"potere": 2, "ondata3": 3, "capo": 4, "liberato": 4}.get(fase, 1)
	var morti: Array = []
	for sid in 11:
		if Story.wave_of(sid) < onda:
			morti.append(sid)
	_togli_invasori(m)
	f["inv_dead"] = morti
	f[Story.WAVE] = onda
	f["inv_shown"] = true
	Story.world_setup(m)
	m.index_spawns()
	var paese: Vector2 = m.cell_pos(m.SEEDS[0])
	match fase:
		"luci":
			Story.on_prison_exit(m)
			_metti(m, m.cell_pos(m.free_near((m.ENTR["d0"] as Vector2i) + Vector2i(0, 2))))
		"rapimento":      # entro 70 celle dal villaggio l'ufo arriva dopo qualche secondo
			await _accanto(m, g, paese, 60.0)
			m.say("L'UFO ARRIVA FRA POCHI SECONDI")
		"apparecchio":
			_metti(m, m.cell_pos(m.free_near(m.SEEDS[0] + Vector2i(24, -12))))
			var sk := m.skin as W3DSkin
			if sk != null:
				await _finche(m, g, func() -> bool: return sk.wreck_cine != null and sk.wreck_cine.wreck_alive(), 10.0)
				if sk.wreck_cine != null:      # se era gia' stato preso torna a terra, col suo pilastro di luce
					for n: String in ["device", "pillar"]:
						if sk.wreck_cine.acts.has(n) and is_instance_valid(sk.wreck_cine.acts[n]):
							sk.wreck_cine.acts[n].visible = true
			if _vivo(m, g):
				await _accanto(m, g, (Story.device_cell(m) as Vector2) * 16.0, 12.0)
		"potere", "ondata3":
			await _accanto(m, g, paese, 14.0)
			if _vivo(m, g):
				if fase == "potere":
					Story.start_sing(m)
				else:
					Story.flags(m)["sing_da"] = StoryClock.now(m)
				Story.power_up(m)
		"capo":
			f["p80"] = true
			var capo := paese
			for e in m.spawns:
				if e.get("story", "") == "invasione" and int(e["sid"]) == 0:
					capo = e["pos"]
			await _accanto(m, g, capo, 11.0)
		"liberato":
			f["p80"] = true
			_togli_invasori(m)
			f["inv_dead"] = range(11)
			_metti(m, m.cell_pos(m.free_near(m.SEEDS[0] + Vector2i(0, 6))))
			if await _attendi(m, g, 30):
				Story.complete_invasion(m)


## l'assalto al fienile da un'ondata precisa
static func _fienile(m, g: int, fase: String) -> void:
	var f: Dictionary = Story.flags(m)
	f[Story.BARN_ASSAULT] = "march"
	BarnMission.prepare(m)
	if not await _accanto(m, g, m.barn_front() * 16.0, 4.0):
		return
	if fase != "rampino" and not fase in ["fienile1", "fienile2"]:
		f[RampinoCine.FLAG] = true
	var n := 4 if fase == "rampino" else int(fase.right(1))
	if n > 3:
		f[BarnMission.PAUSED] = true
	if n == 5:
		f[BarnMission.FIRE] = 2
	Story._begin_assault(m)
	var da: float = [0.0, BarnMission.v("ondata2"), BarnMission.v("pausa"), BarnMission.v("ondata3"), BarnMission.v("capobranco")][n - 1]
	if fase == "rampino":      # la scena arriva da sola appena la mischia si stringe attorno a Kilgore
		da = maxf(da, BarnMission.duration(m) * RampinoCine.TARDI)
	Story.barn_t = BarnMission.duration(m) - da


# ------------------------------------------------------------------ ATTI II-V
## la partita di chi arriva a quella tappa, col suo corredo; ritorna la tappa
static func _atti(m, id: String) -> Dictionary:
	var f: Dictionary = Story.flags(m)
	var list: Array = Campaign.list()
	var s := Campaign.find(id)
	var want := list.find(s)
	var prima := func(t: String) -> bool: return want > list.find(Campaign.find(t))      # quella tappa e' gia' alle spalle?
	_azzera(m)
	m.persist["bosses"]["boss_jailer"] = true
	m.persist["journey"] = m.JOURNEY_N
	for k: String in [Story.INV, Story.CHRONO, Story.ESCAPE_INTRO, W3DCine.FLAG, "inv_shown", RampinoCine.FLAG]:
		f[k] = true
	f[Story.BARN_ASSAULT] = "done"
	m.pages_found = maxi(6, m.pages_found)
	StoryClock.jump(m, 90.0 * 60.0)
	m.persist[StoryClock.LIB_END] = 600.0
	m.persist[StoryClock.BARN_END] = 1800.0
	_radura_fatta(m, Gancio.FATTO)
	m.persist[Campaign.STEP] = want
	if id != "a2_anziano":      # li' compare il titolo della fase 2
		m.persist[Campaign.PHASE_SHOWN] = true
	_eroe(m, 6, 2, 1)
	DebugKit.tappa(m, want)
	for coppia: Array in [["a2_carro", "rito_a2_carro"], ["a2_ruota", "duello_pioggia"], ["a2_motore", "tuono"], ["a3_via", "stormo"], ["a3_via", "casellante"]]:
		if prima.call(coppia[0]):
			m.persist[coppia[1]] = true
	if prima.call("a2_fulmine"):
		f[TorreCine.FLAG] = true
	if prima.call("a4_vetta"):
		f[CaneAlleato.FLAG] = "andato" if prima.call("a4_fratture") else "salvato"
	if prima.call("a4_fratture"):
		f["cosa_vista"] = true
		m.persist["bosses"]["boss_cosa"] = true
	if prima.call("a3_sanatorio"):
		m.persist[SealOne.FILES_READ] = [0, 1, 2]
	m.persist[W3DDream.SEEN] = 5 if want >= list.find(Campaign.find("a5_anziano")) else mini(4, 1 + int(want / 8.0))
	match str(s.get("tipo", "")):
		"esplora":      # i luoghi gia' scoperti di quella regione tornano da scoprire
			var visti: Array = m.persist.get("poi_seen", [])
			for po: Dictionary in m.pois:
				var c: Vector2i = po["cell"]
				if m.biome_at(c.x, c.y) == int(s["bioma"]):
					visti.erase(int(po["id"]))
					visti.erase(float(po["id"]))
			m.persist["poi_seen"] = visti
		"livello":      # un livello sotto quello chiesto, con gli istanti per salirlo
			_eroe(m, int(s["n"]) - 1, 2, 2)
			m.player.souls = Upgrades.cost(m.player.lv)
	return s


## Castel Malora (castello.gd): ogni parte con le chiavi, le porte e i fatti che si avrebbero li'
static func _malora(m, g: int, parte: String) -> void:
	m.persist.erase(CastelMalora.KEY)
	if m.area == CastelMalora.AREA:      # si rientra: il castello va rifatto da capo
		if not await _al_mondo(m, g):
			return
	if parte == "":
		if not await _al_mondo(m, g):
			return
		await _accanto(m, g, CastelloIngresso.posto(m), 5.0)
		return
	var st: Dictionary = CastelMalora.stato(m)
	var n := ["dentro", "fedele", "nobile", "sotto", "orologio", "boss"].find(parte)
	var dai := func(chiavi: Array, porte: Array, fatti: Array) -> void:
		for k: String in chiavi:
			st["ha"][k] = true
		for k: String in porte:
			st["aperte"][k] = true
		for k: String in fatti:
			st["fatti"][k] = true
	if n >= 1:
		dai.call(["minuti", "ch_biblioteca"], ["stanza_governante", "pranzo", "pranzo_corridoio", "cucina", "galleria", "galleria_cucina", "biblioteca"], ["entrato", "festa"])
	if n >= 2:
		dai.call(["ch_piano"], ["musica", "biblioteca_corridoio"], ["fedele"])
	if n >= 3:
		dai.call(["spartito", "ch_cantina", "ch_ottavia", "ore", "ch_cappella", "ch_cripta"],
				["finestre", "ospiti", "padronale", "studio", "stanza_ottavia", "torre", "cappella"], ["quadrante"])
	if n >= 4:
		dai.call(["carica"], ["cisterna", "cripta"], [])
	if not await _dungeon(m, g, CastelMalora.AREA):
		return
	if not await _finche(m, g, func() -> bool: return CastelMalora.istanza != null and CastelMalora.istanza.vista != null, 20.0):
		return
	var c := CastelMalora.istanza
	var dove := str({"fedele": "orologiaio", "nobile": "Pianerottolo", "sotto": "FondoBotola", "orologio": "Orologio", "boss": "Orologio"}.get(parte, ""))
	if dove != "":
		_metti(m, m.cell_pos(m.free_near(Vector2i((CastelMalora.punto(dove)["pos"] / 16.0).floor()) + Vector2i(0, 2))))
		await _attendi(m, g, 5)
	if parte == "boss" and _vivo(m, g):
		c._orologio()


static func _tappa(m, g: int, id: String, parte: String) -> void:
	var s := _atti(m, id)
	match id + ":" + parte:      # le aree a parte non passano dal mondo aperto
		"a3_falciatore:boss":
			await _dungeon(m, g, "d1", true)
			return
		"a4_fratture:impiccato":
			await _dungeon(m, g, "d4", true)
			return
		"a4_fratture:yeti":
			m.persist["bosses"]["boss_hanged"] = true
			await _dungeon(m, g, "d6", true)
			return
		"a5_signore:dentro", "a5_signore:boss", "a5_signore:debito":
			if parte == "debito":
				var morti: Array = []
				for i in 16:
					morti.append(["zombie", "skeleton", "ghoul", "knight_fallen"][i % 4])
				m.persist["debito_morti"] = morti
			await _dungeon(m, g, "dF", parte != "dentro")
			return
	if id == "a3_colosso" and parte != "":
		await _forge(m, g, parte)
		return
	if id == "a4_fratture" and parte.begins_with("cosa"):
		await _cosa(m, g, parte)
		return
	if not await _al_mondo(m, g):
		return
	_togli_invasori(m)
	_relitto(m)
	_metti(m, m.cell_pos(m.free_near(m.SEEDS[0] + Vector2i(0, 6))))
	match id + ":" + parte:
		"a2_anziano:", "a2_morti:":
			if id == "a2_anziano":
				await _accanto(m, g, Campaign.target(m), 9.0)
		"a2_carro:rito":
			m.persist["rito_a2_carro"] = true
			await _accanto(m, g, Campaign.target(m), 24.0)
		"a2_morti:orda":
			if await _attendi(m, g, 20):
				Campaign.foes_for = id
				Campaign._take_chainsaw(m, s)
		"a2_morti:ultima", "a2_morti:bastone":
			if not await _attendi(m, g, 20):
				return
			var qui: Vector2 = m.player.position
			m.persist[Campaign.DEFENCE] = {"id": id, "fase": "orda", "bastone": [qui.x, qui.y]}
			Campaign.foes_for = id
			Campaign.wave = (s["ondate"] as Array).size() - (1 if parte == "ultima" else 0)
			if parte == "bastone":
				Campaign._run_dry(m)
				_metti(m, m.cell_pos(m.free_near(Vector2i((qui / 16.0).floor()) + Vector2i(0, 8))))
		"a2_cimitero:bufere", "a3_anziano:svolta":
			var chi: String = BufereCine.FLAG if id == "a2_cimitero" else SvoltaCine.FLAG
			Story.flags(m).erase(chi)
			if m.skin is W3DSkin:
				await _accanto(m, g, (BufereCine.ORIGINE + (m.skin as W3DSkin).world_off) * 16.0, 4.0)
		"a2_fulmine:t0", "a2_fulmine:t1", "a2_fulmine:t2", "a2_fulmine:t3", "a2_fulmine:t4", "a2_fulmine:vetta":
			await _scalata(m, g, parte)
		"a2_ruota:pioggia", "a3_via:stormo", "a3_via:casellante", "a3_via:casellante2", "a3_via:casellante3", "a3_via:casellante_morte", \
		"a3_via:aracron", "a3_via:aracron2", "a3_via:aracron3":
			await _corsa(m, g, s, parte)
		"a2_motore:tuono", "a2_motore:consegna":
			if parte == "consegna":
				m.persist["tuono"] = true
				await _accanto(m, g, Cargo.goal_pos(m, s), 34.0)
			else:
				await _accanto(m, g, Campaign.site_pos(m, s), 3.0)
			if _vivo(m, g):
				Cargo.pick_up(m)      # con Tuono ancora in piedi il cuore parte da solo sul carretto
		"a3_visore:cristalli", "a3_visore:lenti", "a3_visore:forgia":
			Chrono.owned[SealOne.MASK] = 1
			if parte != "cristalli":
				m.player.mats["cristallo"] = SealOne.CRYSTALS
			if parte == "forgia":
				m.player.mats["lente"] = SealOne.LENSES
			await _accanto(m, g, Campaign.target(m), 5.0)
		"a3_visore:":
			m.player.chrono = Chrono.MAX_E
		"a3_sanatorio:", "a3_sanatorio:dentro", "a3_sanatorio:ultima":
			await _sanatorio(m, g, parte)
		"a3_fonderie:dente", "a3_fonderie:tetto", "a3_fonderie:rivelazione":
			if await _attendi(m, g, 20):
				RampinoStoria.avvia(m, ["dente", "tetto", "rivelazione"].find(parte))
		"a4_fratture:palude", "a4_fratture:gelo":
			m.persist["bosses"]["boss_hanged"] = true
			var porta := "d5" if parte == "palude" else "d6"
			if parte == "palude":      # con due fratture chiuse il cane se ne va e nella palude aspetta la Cosa
				m.persist["bosses"]["boss_yeti"] = true
				Story.flags(m)[CaneAlleato.FLAG] = "andato"
			await _accanto(m, g, m.cell_pos(m.ENTR[porta]), 9.0)
		"a4_vetta:":
			await _accanto(m, g, m.cell_pos(m.SEEDS[5]), 20.0)
		"a4_volo:":
			await _accanto(m, g, Campaign.target(m), 11.0)
		_:
			var vicino: float = {"parla": 9.0, "meta": 22.0, "rituale": 22.0, "carico": 24.0, "guida": 13.0, "scalata": 14.0, "scorrimento": 12.0,
				"attraversa": 12.0, "custode": 9.0, "livello": 5.0, "sogno": 5.0, "esplora": 22.0}.get(str(s["tipo"]), 12.0)
			await _accanto(m, g, Campaign.target(m), vicino)


## dentro il Sanatorio di Vetro, o fuori al cancello: la notte la fa partire la tappa stessa (sigillo_falciatore.gd)
static func _sanatorio(m, g: int, parte: String) -> void:
	var st := SealOne.site(m)
	if st.is_empty():
		m.say("IL SANATORIO NON HA ANCORA UN POSTO")
		return
	var porta: Vector2i = st["door"]
	if parte == "":
		await _accanto(m, g, m.cell_pos(porta + Vector2i(0, 21)), 1.0)
		return
	m.persist[SealOne.FILES_READ] = [0, 1] if parte == "ultima" else []
	for d: Dictionary in m.doors:
		if str(d["dest"]).begins_with("int|sanatorium|"):
			m.returns[d["dest"]] = d["cell"]
			await _dungeon(m, g, str(d["dest"]))
			return


## la scalata vera (chiude la tappa), dal tratto scelto o dalla soglia della vetta
static func _scalata(m, g: int, parte: String) -> void:
	Story.flags(m)[TorreCine.FLAG] = true
	Campaign.armed = false      # se no l'arrivo ai piedi fa partire la scena e una seconda scalata sopra a questa
	if not await _accanto(m, g, Campaign.target(m), 3.0):
		return
	var n := 0 if parte == "vetta" else int(parte.right(1))
	if n > 0:
		m.persist["torre"] = ClimbPuzzles.SECTION_STARTS[n - 1]
	var torre := ClimbTower.new()
	Campaign.armed = false
	if m.vehicle_mission_start(torre) and parte == "vetta":
		torre.jump_to_summit()


## le corse di lato, da un punto preciso
static func _corsa(m, g: int, s: Dictionary, parte: String) -> void:
	if not await _accanto(m, g, m.cell_pos(Campaign.side_start(m, s)), 3.0):
		return
	if parte.begins_with("aracron"):
		m.persist["casellante"] = true
	Campaign.armed = false
	if m.state == "dialog":      # le parole della tappa: restano nel diario, qui coprirebbero la corsa
		m.dialog_close()
	if not m.side_run_start(0.0, s):
		return
	var p: SidePlay = m.side_road.play
	match parte:
		"pioggia":
			p._restart_at(p.duello.start_x() - 22.0)
		"stormo":
			p._restart_at(p.stormo.start_x() - 8.0)
		"casellante":
			p._restart_at(p.casellante.at - 12.0)
		"casellante2", "casellante3", "casellante_morte":
			var c: Casellante = p.casellante
			p._restart_at(c.at - 9.0)
			c.visto = true      # senza rivedere la trasformazione
			c.tolti = [] if parte == "casellante_morte" else (["sl", "sr"] if parte == "casellante2" else ["sl", "sr", "mo"])
			c._comincia()
			c.tolti = []
			if parte == "casellante_morte":
				c.derby_vinto()
		"aracron", "aracron2", "aracron3":
			p._restart_at(p.length - 26.0)
			if not await _finche(m, g, func() -> bool: return m.side_road == null or p.custode != null, 10.0) or m.side_road == null:
				return
			if parte != "aracron":
				var a: GargoyleAnteprima = p.custode
				a.fase = int(parte.right(1)) - 1
				a.testa_pv = GargoyleAnteprima.TESTA_PV * (3 - a.fase) / 3.0
	p.checkpoint = p.x


## le Forge: un piano, il deposito, la fuga o il Debito
static func _forge(m, g: int, parte: String) -> void:
	if not await _dungeon(m, g, ForgeColpo.AREA, false, "d3"):
		return
	if not await _finche(m, g, func() -> bool: return is_instance_valid(ForgeColpo.istanza) and ForgeColpo.istanza.vista != null, 20.0):
		return
	var f: ForgeColpo = ForgeColpo.istanza
	if parte == "p0":
		return
	if parte == "esattore":
		load("res://scripts/esattore.gd").comincia(f)
		return
	var arrivo: Vector2 = {
		"p1": func() -> Vector2: return ForgeColpo.punto("Scala10")["pos"],
		"manometri": func() -> Vector2: return ForgeColpo.punto("Manometri")["pos"],
		"p2": func() -> Vector2: return ForgeColpo.punto("Scala21")["pos"],
	}.get(parte, func() -> Vector2: return ForgeColpo.punto("Deposito")["pos"]).call()
	var c := Vector2i((arrivo / 16.0).floor())
	if parte in ["p1", "p2", "manometri"]:      # accanto alla scala o al quadro, non sopra
		c = m.free_near(c + Vector2i(0, 2))
	else:
		c = m.free_near(c + Vector2i(0, 1))
	f.scala_via = {"p1": "Scala10", "p2": "Scala21"}.get(parte, "")
	if not parte in ["p1", "manometri"]:
		f.saracinesca = true
		f.tubo_fatto = parte != "p2"
		ForgeColpo._blocchi(m, true, false)
		f._salva()
	f.piano = ForgeColpo.piano_di(c)
	f.scia.clear()
	_metti(m, m.cell_pos(c))
	f.sicuro = m.player.position
	if parte == "fuga":
		f.ruba()
	elif parte == "debito_nuovo":
		f.deb = load("res://scripts/forge_debito_tempo.gd").new(f)
		f.deb.start()
	elif parte in ["debito", "cuore", "finale", "morte"]:
		f.deb = ForgeColpo.Debito.new(f)
		f.deb.start(parte == "finale")
		if parte in ["debito", "finale"]:
			return
		for i in 400:      # la salita dalla colata scorre veloce
			if f.deb.stato == "lotta":
				break
			f.deb.step(0.05)
		f.deb.aperte = [true, true, true]
		f.deb._secondo_tempo()
		if parte == "morte":
			while f.deb.stato == "cuore":
				f.deb.lancia_gancio(true)


## la Cosa: dall'arrivo, da una fase o dalla morte
static func _cosa(m, g: int, parte: String) -> void:
	var f: Dictionary = Story.flags(m)
	for b: String in ["boss_hanged", "boss_yeti"]:
		m.persist["bosses"][b] = true
	f[CaneAlleato.FLAG] = "andato"
	if parte != "cosa":
		f["cosa_vista"] = true
	if not await _dungeon(m, g, CosaBoss.AREA, false, "d5") or parte == "cosa":
		return
	if not await _finche(m, g, func() -> bool: return is_instance_valid(CosaBoss.istanza) and is_instance_valid(CosaBoss.istanza.body), 20.0):
		return
	var c: CosaBoss = CosaBoss.istanza
	_metti(m, c.nido + Vector2(-1.2, 13.0) * 16.0)
	if not await _finche(m, g, func() -> bool: return not is_instance_valid(c) or c.stato == "lotta", 25.0) or not is_instance_valid(c):
		return
	match parte:
		"cosa2":
			c.body.hp = c.body.max_hp * 0.64
		"cosa3":
			c.body.hp = c.body.max_hp * 0.31
		"cosa_morte":
			c._muori()


# ------------------------------------------------------------------ CUTSCENE da rivedere: la storia non avanza
static func _cutscene(m, g: int, id: String) -> void:
	if id == "vittoria":
		FinaliCine.ultimo = -1
		m.state = "win"
		m.over_t = 2.0
		return
	if id == "finale":
		m.demo_end()
		return
	if id == "domani" or id.begins_with("fin"):
		await _dungeon(m, g, "dF", false)
		if _vivo(m, g):
			if id == "domani":
				FinaliCine.play(m, "domani", ["domani"], func() -> void: m.state = "play")
			else:
				FinaliCine.parti(m, int(id.right(1)))
		return
	if not await _al_mondo(m, g):
		return
	var sk := m.skin as W3DSkin
	if sk == null or not sk.world_on:
		m.say("LE CUTSCENE SI VEDONO SOLO COL MONDO 3D")
		return
	if id == "titolo2":
		m.show_phase(1)
		return
	match id:      # le scene legate a un luogo partono da li', col mondo gia' costruito attorno
		"rampino":
			await _accanto(m, g, m.barn_front() * 16.0, 3.0)
			for i in 40:
				var e = m.spawn_enemy(["zombie", "skeleton", "goblin", "ghoul"][i % 4], m.player.position + Vector2.from_angle(i * 2.4) * (60.0 + i * 1.5))
				if e != null:
					e.horde = true
			await _finche(m, g, func() -> bool:
				RampinoCine.prepara(m)
				return RampinoCine._pronte.size() >= 2, 8.0)
		"cane":
			await _accanto(m, g, m.cell_pos(m.SEEDS[5]), 6.0)
		"torre":
			await _accanto(m, g, m.torre_centro() * 16.0, 8.0)
		"campana":
			CampanaCine.prepara(m)
			await _attendi(m, g, 60)
		"ufo_entrata", "ufo_uscita":
			var c := Missions.radura_cell(m)
			if c.x >= 0:
				await _accanto(m, g, m.cell_pos(c), 1.0)
		"ufo":
			await _accanto(m, g, m.cell_pos(m.SEEDS[0]), 60.0)
	if not _vivo(m, g):
		return
	m.state = "play"
	var ok := true
	match id:
		"luci":
			(load("res://scripts/luci_cine.gd") as GDScript).play(m, Callable())
		"cane":
			(load("res://scripts/cane_cine.gd") as GDScript).play(m, Callable())
		"rampino":
			RampinoCine.play(m)
		"campana":
			CampanaCine.play(m, Callable())
		"bufere":
			BufereCine.play(m)
		"torre":
			TorreCine.play(m, Callable())
		"svolta":
			SvoltaCine.play(m)
		"rituale":
			ok = W3DRitual.start(m, Callable())
		"ufo_entrata", "ufo_uscita":
			ok = sk.ufo_show_start(id)
		"ufo", "liberazione":
			ok = sk.start_cine(id)
		"loggia":
			ok = LoggiaCine.play(m, 3, Callable(), true) != null
		_:
			ok = LoggiaCine.play(m, int(id.right(1)), Callable()) != null
	if not ok:
		m.say("LA CUTSCENE NON E' PARTITA")


# ------------------------------------------------------------------ OGGETTI CHIAVE E CORREDO
const DONI := ["apparecchio", "rampino", "incantesimo", "visore", "riavvolgimento", "pietra", "cane"]


static func ha(m, cosa: String) -> bool:
	match cosa:
		"apparecchio":
			return Story.is_done(m, Story.CHRONO)
		"rampino":
			return Campaign.has_grapple(m)
		"incantesimo":
			return Necro.known(m)
		"visore":
			return SealOne.has_visor(m)
		"riavvolgimento":
			return m.persist.has(Rewind.KEY)
		"pietra":
			return m.persist.has("pelle_di_pietra")
		"minuto":
			return m.persist.has(MinutoOttavia.KEY)
		"cane":
			return CaneAlleato.stato(m) == "salvato"
		"maschera":
			return int(Chrono.owned.get(SealOne.MASK, 0)) > 0
		"cristalli":
			return int(m.player.mats.get("cristallo", 0)) >= SealOne.CRYSTALS and int(m.player.mats.get("lente", 0)) >= SealOne.LENSES
		"chiave":
			return (m.persist["opened"] as Dictionary).has("key:sigilli")
		"leva":
			return (m.persist["opened"] as Dictionary).has("lever:sanat")
	return false


## com'e' adesso, accanto al nome della voce
static func stato(m, cosa: String) -> String:
	if m.player == null:
		return ""
	match cosa:
		"arma":
			return str(Rpg.FAM[m.player.weapon()["f"]]["n"]).to_upper()
		"livello", "livello16":
			return "ORA %d" % m.player.lv
		"istanti":
			return "ORA %d" % m.player.souls
		"tutti", "reliquie", "materiali", "ricarica":
			return ""
	return "SI" if ha(m, cosa) else "NO"


static func _dono(m, cosa: String, si: bool) -> void:
	var f: Dictionary = Story.flags(m)
	var metti := func(d: Dictionary, k: String, v: Variant) -> void:
		if si:
			d[k] = v
		else:
			d.erase(k)
	match cosa:
		"apparecchio":
			metti.call(f, Story.CHRONO, true)
			if si:
				f[W3DCine.FLAG] = true
		"rampino":
			metti.call(m.persist, Campaign.GRAPPLE, true)
		"incantesimo":
			metti.call(f, SvoltaCine.FLAG, true)
		"visore":
			metti.call(m.persist, SealOne.VISOR, true)
			if Stealth.on:
				Stealth.visor = si
		"riavvolgimento":
			metti.call(m.persist, Rewind.KEY, true)
			Rewind.charge = 1.0
		"pietra":
			metti.call(m.persist, "pelle_di_pietra", true)
		"minuto":
			metti.call(m.persist, MinutoOttavia.KEY, true)
			m.persist.erase(MinutoOttavia.USATO)
		"cane":
			CaneAlleato.reset()
			metti.call(f, CaneAlleato.FLAG, "salvato")
		"maschera":
			metti.call(Chrono.owned, SealOne.MASK, 1)
		"cristalli":
			metti.call(m.player.mats, "cristallo", SealOne.CRYSTALS)
			metti.call(m.player.mats, "lente", SealOne.LENSES)
		"chiave":
			metti.call(m.persist["opened"], "key:sigilli", true)
		"leva":
			metti.call(m.persist["opened"], "lever:sanat", true)


static func oggetto(m, cosa: String) -> void:
	inizia_prova(m)
	var p: Player = m.player
	match cosa:
		"tutti":
			for d: String in DONI:
				if not ha(m, d):
					_dono(m, d, true)
		"arma":
			var fam: Array = Rpg.FAM.keys()
			p.force_weapon("")
			p.wslots[p.wcur] = Rpg.make_weapon(2, fam[(fam.find(p.weapon()["f"]) + 1) % fam.size()])
			p.refresh_weapon()
			p.update_wspr()
		"reliquie":
			DebugKit.corredo(m, 0, DebugKit.RELIQUIE.size())
		"livello", "livello16":
			DebugKit.livello(m, 16 if cosa == "livello16" else p.lv + 1)
			p.apply_stats()
			p.hp = p.max_hp
		"istanti":
			p.add_souls(5000)
		"materiali":
			for k: String in m.MAT_ORDER:
				p.mats[k] = int(p.mats.get(k, 0)) + 20
		"ricarica":
			p.hp = p.max_hp
			p.st = p.max_st
			p.mana = p.max_mana
			p.flasks = p.max_flasks
			p.chrono = Chrono.MAX_E
			Rewind.charge = 1.0
		_:
			_dono(m, cosa, not ha(m, cosa))


# ------------------------------------------------------------------ LUOGHI E PARTITA
## `dove`: "porta" (davanti a un portale), "regione", "arena" o "dentro" (l'area stessa). La storia resta com'e'
static func vai(m, dove: String, id: String) -> void:
	_giro += 1
	var g := _giro
	inizia_prova(m)
	_sgombra(m)
	m.state = "play"
	if dove == "dentro" and id != "world":
		await _dungeon(m, g, id)
		return
	if id != "d0":      # chi salta fuori dalle celle le ha superate
		m.persist["bosses"]["boss_jailer"] = true
	if not await _al_mondo(m, g):
		return
	match dove:
		"porta":
			await _accanto(m, g, m.cell_pos(m.ENTR[id]), 9.0)
		"regione":
			await _accanto(m, g, m.cell_pos(m.SEEDS[int(id)]), 6.0)
		"arena" when id == "pedaggio":      # il vecchio piazzale sulla Via della Cenere: all'ingresso ovest
			PiazzalePedaggio.leggi()
			await _accanto(m, g, (PiazzalePedaggio.centro + Vector2(-22, 17)) * Game.TS, 1.0)
		"arena":
			for a: Dictionary in m.arenas:
				if str(a["def"]["id"]) == id:
					await _accanto(m, g, a["pos"], 13.0)


## la tappa in corso risulta fatta: si passa alla successiva, dovunque si sia
static func chiudi_tappa(m) -> void:
	inizia_prova(m)
	m.state = "play"
	if Campaign.on(m):
		Campaign.complete(m)
		return
	if not m.persist["bosses"].has("boss_jailer"):
		m.say("PRIMA BISOGNA USCIRE DALLE CELLE")
	elif not Story.village_free(m):
		avvia(m, "a1_liberato")
	elif m.journey_step() < m.JOURNEY_N:
		var dopo: String = ["a1_pagina", "a1_dintorni", "a1_livello4", "a1_provviste", "a1_contadino", "a1_luci3", "a1_pagine", "a1_livello6",
				"a1_radura", "a1_quadrante", "a2_anziano"][m.journey_step()]
		avvia(m, dopo)
	else:
		m.say("LA STORIA E' FINITA")


## le tappe della storia che non hanno una voce nel menu (deve restare vuoto: lo controllano le prove)
static func tappe_mancanti() -> Array:
	var ids: Array = []
	for gruppo: Array in [ATTO1, ATTO2, ATTO3, ATTO4, ATTO5]:
		for v: Array in gruppo:
			ids.append(str(v[0]))
	var out: Array = []
	for s: Dictionary in Campaign.list():
		if not bool(s.get("salta", false)) and not ids.has(str(s["id"])):
			out.append(s["id"])
	var coperte: Array = []
	for k: String in FASI1:
		if not ids.has("a1_" + k):
			out.append("a1_" + k)
		coperte.append(int(FASI1[k][0]))
	for i in Missions.STAGES.size():
		if not coperte.has(i):
			out.append("tappa %d" % i)
	return out
